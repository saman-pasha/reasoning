%% what starting and ending a world costs, with no `&' anywhere
worlds(0) :- !.
worlds(K) :- async_run(true), K1 is K - 1, worlds(K1).
best(G, T) :- findall(D, ( member(_, [1, 2, 3, 4, 5, 6, 7]), get_time(T0), ( call(G) -> true ; true ), get_time(T1), D is T1 - T0 ), Ds), min_list(Ds, T).
main :- best(worlds(200), T), U is T / 200 * 1.0e6, format("async_run(true): ~0f us~n", [U]).
