%% coding/workflow/class_libraries_cocolog/mvcc_server.pl
%%
%% Persistent-process adapter for the Cocolog MVCCStore backend.  Reads one
%% JSON request per input line and writes one JSON response per output line.
%% Keys and values in the wire protocol are strings chosen by the Python
%% adapter; Cocolog stores and compares them as opaque atoms. A store and a
%% transaction stay until the operations free and tx_free name them.
%%
%%   cocolog -s mvcc_server.pl      in the directory that holds mvcc.pl

:- set_prolog_flag(double_quotes, string).
:- use_module(library(json)).
:- consult('mvcc.pl').

main :-
    mv_reset,
    mv_server_loop.

mv_server_loop :-
    read_line_to_string(user_input, Line),
    ( Line == end_of_file ->
        true
    ; mv_process_line(Line),
      mv_server_loop
    ).

mv_process_line(Line) :-
    catch(
        ( mv_handle_line(Line) -> true
        ; mv_send_error('request failed')
        ),
        E,
        mv_send_error(E)
    ).

mv_handle_line(Line) :-
    string_codes(Line, Codes),              % no atom of the line: an atom is never freed
    json_parse(Codes, json(Pairs)),
    mv_dispatch(json(Pairs), Response),
    mv_send(Response).

mv_field(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

mv_jbool(true, @(true)) :- !.
mv_jbool(false, @(false)) :- !.
mv_jbool(X, X).

mv_send(Response) :-
    json_codes(Response, Codes),
    format("~s~n", [Codes]),
    flush_output(user_output).

mv_send_error(E) :-
    term_to_atom(E, Msg),
    mv_send(json([ok- @(false), error-Msg])).

mv_reply_get(Present, Value, json([ok- @(true), present-JPresent, value-Value])) :-
    mv_jbool(Present, JPresent).

mv_dispatch(Req, Response) :-
    mv_field(Req, op, none, Op),
    ( Op == new ->
        mv_field(Req, initial, [], Initial),
        mv_new(Initial, Id),
        Response = json([ok- @(true), id-Id])
    ; Op == version ->
        mv_field(Req, id, none, Id),
        mv_version(Id, Version),
        Response = json([ok- @(true), value-Version])
    ; Op == get ->
        mv_field(Req, id, none, Id),
        mv_field(Req, key, none, Key),
        mv_get(Id, Key, Present, Value),
        mv_reply_get(Present, Value, Response)
    ; Op == snapshot ->
        mv_field(Req, id, none, Id),
        mv_snapshot(Id, Pairs),
        Response = json([ok- @(true), value-Pairs])
    ; Op == begin ->
        mv_field(Req, id, none, Id),
        mv_begin(Id, TxId),
        Response = json([ok- @(true), id-TxId])
    ; Op == tx_get ->
        mv_field(Req, tx, none, TxId),
        mv_field(Req, key, none, Key),
        mv_tx_get(TxId, Key, Present, Value),
        mv_reply_get(Present, Value, Response)
    ; Op == tx_put ->
        mv_field(Req, tx, none, TxId),
        mv_field(Req, key, none, Key),
        mv_field(Req, value, none, Value),
        mv_tx_put(TxId, Key, Value),
        Response = json([ok- @(true)])
    ; Op == tx_delete ->
        mv_field(Req, tx, none, TxId),
        mv_field(Req, key, none, Key),
        mv_tx_delete(TxId, Key),
        Response = json([ok- @(true)])
    ; Op == tx_commit ->
        mv_field(Req, tx, none, TxId),
        mv_tx_commit(TxId, Bool),
        mv_jbool(Bool, JBool),
        Response = json([ok- @(true), value-JBool])
    ; Op == tx_rollback ->
        mv_field(Req, tx, none, TxId),
        mv_tx_rollback(TxId),
        Response = json([ok- @(true)])
    ; Op == tx_free ->
        mv_field(Req, tx, none, TxId),
        mv_tx_free(TxId),
        Response = json([ok- @(true)])
    ; Op == free ->
        mv_field(Req, id, none, Id),
        mv_free(Id),
        Response = json([ok- @(true)])
    ; throw(error(unknown_operation(Op), mv_dispatch/2))
    ).
