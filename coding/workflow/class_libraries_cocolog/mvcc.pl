%% coding/workflow/class_libraries_cocolog/mvcc.pl
%%
%% MVCCStore class contract implemented in Cocolog: snapshot-isolation reads,
%% staged transaction writes/deletes, write-write conflict detection, atomic
%% commits, rollback and closed-transaction rules.
%%
%% State is held in dynamic predicates:
%%   mv_store(StoreId, Version, History)
%%     History is a list of kh(Key, [v(Ver, Present, Value), ...]) oldest first.
%%   mv_tx(TxId, StoreId, SnapshotVersion, Writes, Closed)
%%     Writes is a list of w(Key, Present, Value), latest staged value per key.
%% Keys and values are uninterpreted Cocolog terms; the persistent-process
%% adapter gives a number for a key and a hex pickle string for a value,
%% while native tests may pass ordinary atoms/integers.
%%
%% Public predicates:
%%   mv_reset
%%   mv_new(+InitialPairs, -Id)
%%   mv_version(+Id, -Version)
%%   mv_get(+Id, +Key, -Present, -Value)
%%   mv_snapshot(+Id, -Pairs)
%%   mv_begin(+Id, -TxId)
%%   mv_tx_get(+TxId, +Key, -Present, -Value)
%%   mv_tx_put(+TxId, +Key, +Value)
%%   mv_tx_delete(+TxId, +Key)
%%   mv_tx_commit(+TxId, -Bool)
%%   mv_tx_rollback(+TxId)
%%   mv_tx_free(+TxId), mv_free(+Id)
%%     the transaction's or the store's fact is gone; free a store after
%%     its transactions

:- dynamic mv_store/3.
:- dynamic mv_tx/5.
:- dynamic mv_next_store/1.
:- dynamic mv_next_tx/1.

mv_reset :-
    retractall(mv_store(_, _, _)),
    retractall(mv_tx(_, _, _, _, _)),
    retractall(mv_next_store(_)),
    retractall(mv_next_tx(_)),
    assertz(mv_next_store(0)),
    assertz(mv_next_tx(0)).

%% ---- history ---------------------------------------------------------
mv_hist_lookup([], _, _, none) :- !.
mv_hist_lookup([kh(K, Vers)|_], Key, Upto, Result) :-
    K == Key, !,
    mv_latest(Vers, Upto, Result).
mv_hist_lookup([_|Rest], Key, Upto, Result) :-
    mv_hist_lookup(Rest, Key, Upto, Result).

mv_latest(Vers, Upto, Result) :-
    mv_latest_acc(Vers, Upto, none, Result).

mv_latest_acc([], _, Acc, Acc).
mv_latest_acc([v(Ver, Present, Value)|Vers], Upto, Acc, Result) :-
    ( Ver =< Upto ->
        mv_latest_acc(Vers, Upto, val(Present, Value), Result)
    ; Result = Acc
    ).

mv_hist_put([], Key, Present, Value, Ver, [kh(Key, [v(Ver, Present, Value)])]).
mv_hist_put([kh(K, Vers)|Rest], Key, Present, Value, Ver, Out) :-
    ( K == Key ->
        append(Vers, [v(Ver, Present, Value)], NewVers),
        Out = [kh(K, NewVers)|Rest]
    ; mv_hist_put(Rest, Key, Present, Value, Ver, NewRest),
      Out = [kh(K, Vers)|NewRest]
    ).

mv_hist_last_ver([], _, none).
mv_hist_last_ver([kh(K, Vers)|Rest], Key, Result) :-
    ( K == Key ->
        mv_vers_last(Vers, Result)
    ; mv_hist_last_ver(Rest, Key, Result)
    ).

mv_vers_last([], none) :- !.
mv_vers_last([v(Ver, _, _)|Vers], Result) :-
    ( Vers == [] ->
        Result = Ver
    ; mv_vers_last(Vers, Result)
    ).

%% ---- writes map ------------------------------------------------------
mv_writes_remove([], _, []).
mv_writes_remove([w(K, P, V)|Rest], Key, Out) :-
    ( K == Key ->
        Out = Rest
    ; Out = [w(K, P, V)|NewRest],
      mv_writes_remove(Rest, Key, NewRest)
    ).

mv_writes_put(Writes, Key, Present, Value, NewWrites) :-
    mv_writes_remove(Writes, Key, W1),
    append(W1, [w(Key, Present, Value)], NewWrites).

mv_writes_get([], _, none).
mv_writes_get([w(K, P, V)|_], Key, val(P, V)) :-
    K == Key, !.
mv_writes_get([_|Rest], Key, Result) :-
    mv_writes_get(Rest, Key, Result).

mv_result(val(true, Value), true, Value) :- !.
mv_result(_, false, none).

%% ---- stores ----------------------------------------------------------
mv_initial_history([], []).
mv_initial_history([[K, V]|Pairs], [kh(K, [v(0, true, V)])|History]) :-
    mv_initial_history(Pairs, History).

mv_new(InitialPairs, Id) :-
    mv_initial_history(InitialPairs, History),
    retract(mv_next_store(N)),
    Id is N + 1,
    assertz(mv_next_store(Id)),
    assertz(mv_store(Id, 0, History)).

mv_version(Id, Version) :-
    mv_store(Id, Version, _).

mv_get(Id, Key, Present, Value) :-
    mv_store(Id, Version, History),
    mv_hist_lookup(History, Key, Version, Result),
    mv_result(Result, Present, Value).

mv_snapshot_pairs([], _, []).
mv_snapshot_pairs([kh(K, Vers)|Rest], Upto, Pairs) :-
    mv_latest(Vers, Upto, Result),
    mv_snapshot_pairs(Rest, Upto, RestPairs),
    ( Result = val(true, V) ->
        Pairs = [[K, V]|RestPairs]
    ; Pairs = RestPairs
    ).

mv_snapshot(Id, Pairs) :-
    mv_store(Id, Version, History),
    mv_snapshot_pairs(History, Version, Pairs).

%% ---- transactions ----------------------------------------------------
mv_begin(StoreId, TxId) :-
    mv_store(StoreId, Snapshot, _),
    retract(mv_next_tx(N)),
    TxId is N + 1,
    assertz(mv_next_tx(TxId)),
    assertz(mv_tx(TxId, StoreId, Snapshot, [], false)).

mv_update_tx(TxId, StoreId, Snap, Writes, Closed) :-
    retract(mv_tx(TxId, _, _, _, _)),
    assertz(mv_tx(TxId, StoreId, Snap, Writes, Closed)).

mv_tx_get(TxId, Key, Present, Value) :-
    mv_tx(TxId, StoreId, Snap, Writes, _Closed),
    mv_writes_get(Writes, Key, WResult),
    ( WResult \== none ->
        mv_result(WResult, Present, Value)
    ; mv_store(StoreId, _, History),
      mv_hist_lookup(History, Key, Snap, Result),
      mv_result(Result, Present, Value)
    ).

mv_tx_put(TxId, Key, Value) :-
    mv_tx(TxId, StoreId, Snap, Writes, Closed),
    ( Closed == true ->
        true
    ; mv_writes_put(Writes, Key, true, Value, NewWrites),
      mv_update_tx(TxId, StoreId, Snap, NewWrites, false)
    ).

mv_tx_delete(TxId, Key) :-
    mv_tx(TxId, StoreId, Snap, Writes, Closed),
    ( Closed == true ->
        true
    ; mv_writes_put(Writes, Key, false, none, NewWrites),
      mv_update_tx(TxId, StoreId, Snap, NewWrites, false)
    ).

mv_conflict(StoreId, Snap, Writes) :-
    mv_store(StoreId, _, History),
    member(w(Key, _, _), Writes),
    mv_hist_last_ver(History, Key, LastVer),
    LastVer \== none,
    LastVer > Snap.

mv_apply_writes([], _, History, History).
mv_apply_writes([w(Key, Present, Value)|Writes], Ver, History, Out) :-
    mv_hist_put(History, Key, Present, Value, Ver, History1),
    mv_apply_writes(Writes, Ver, History1, Out).

mv_tx_commit(TxId, Bool) :-
    mv_tx(TxId, StoreId, Snap, Writes, Closed),
    ( Closed == true ->
        Bool = false
    ; mv_conflict(StoreId, Snap, Writes) ->
        mv_update_tx(TxId, StoreId, Snap, [], true),
        Bool = false
    ; mv_store(StoreId, Ver, History),
      NewVer is Ver + 1,
      mv_apply_writes(Writes, NewVer, History, NewHistory),
      retract(mv_store(StoreId, _, _)),
      assertz(mv_store(StoreId, NewVer, NewHistory)),
      mv_update_tx(TxId, StoreId, Snap, [], true),
      Bool = true
    ).

mv_tx_rollback(TxId) :-
    mv_tx(TxId, StoreId, Snap, _Writes, Closed),
    ( Closed == true ->
        true
    ; mv_update_tx(TxId, StoreId, Snap, [], true)
    ).

mv_tx_free(TxId) :- retractall(mv_tx(TxId, _, _, _, _)).
mv_free(Id) :- retractall(mv_store(Id, _, _)).
