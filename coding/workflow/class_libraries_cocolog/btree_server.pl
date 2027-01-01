%% coding/workflow/class_libraries_cocolog/btree_server.pl
%%
%% Persistent-process adapter for the Cocolog BTree backend.  Reads one JSON
%% request per input line and writes one JSON response per output line. A
%% tree stays until the operation free names it.
%% Run from the directory containing btree.pl:
%%   cocolog -s btree_server.pl

:- set_prolog_flag(double_quotes, string).
:- use_module(library(json)).
:- consult('btree.pl').

main :-
    bt_reset,
    bt_server_loop.

bt_server_loop :-
    read_line_to_string(user_input, Line),
    ( Line == end_of_file ->
        true
    ; bt_process_line(Line),
      bt_server_loop
    ).

bt_process_line(Line) :-
    catch(
        ( bt_handle_line(Line) -> true
        ; bt_send_error('request failed')
        ),
        E,
        bt_send_error(E)
    ).

bt_handle_line(Line) :-
    string_codes(Line, Codes),              % no atom of the line: an atom is never freed
    json_parse(Codes, json(Pairs)),
    bt_dispatch(json(Pairs), Response),
    bt_send(Response).

bt_get(json(Pairs), Key, Default, Value) :-
    ( memberchk(Key-V, Pairs) -> Value = V ; Value = Default ).

bt_jbool(true, @(true)) :- !.
bt_jbool(false, @(false)) :- !.
bt_jbool(X, X).

bt_send(Response) :-
    json_codes(Response, Codes),
    format("~s~n", [Codes]),
    flush_output(user_output).

bt_send_error(E) :-
    term_to_atom(E, Msg),
    bt_send(json([ok- @(false), error-Msg])).

bt_dispatch(Req, Response) :-
    bt_get(Req, op, none, Op),
    ( Op == new ->
        bt_get(Req, t, 2, T),
        bt_new(T, Id),
        Response = json([ok- @(true), id-Id])
    ; Op == insert ->
        bt_get(Req, id, none, Id),
        bt_get(Req, key, none, Key),
        bt_insert(Id, Key),
        Response = json([ok- @(true)])
    ; Op == contains ->
        bt_get(Req, id, none, Id),
        bt_get(Req, key, none, Key),
        bt_contains(Id, Key, Bool),
        bt_jbool(Bool, JBool),
        Response = json([ok- @(true), value-JBool])
    ; Op == delete ->
        bt_get(Req, id, none, Id),
        bt_get(Req, key, none, Key),
        bt_delete(Id, Key),
        Response = json([ok- @(true)])
    ; Op == keys ->
        bt_get(Req, id, none, Id),
        bt_keys(Id, Keys),
        Response = json([ok- @(true), value-Keys])
    ; Op == height ->
        bt_get(Req, id, none, Id),
        bt_height(Id, H),
        Response = json([ok- @(true), value-H])
    ; Op == to_levels ->
        bt_get(Req, id, none, Id),
        bt_to_levels(Id, Levels),
        Response = json([ok- @(true), value-Levels])
    ; Op == validate ->
        bt_get(Req, id, none, Id),
        bt_validate(Id, Bool),
        bt_jbool(Bool, JBool),
        Response = json([ok- @(true), value-JBool])
    ; Op == free ->
        bt_get(Req, id, none, Id),
        bt_free(Id),
        Response = json([ok- @(true)])
    ; throw(error(unknown_operation(Op), bt_dispatch/2))
    ).
