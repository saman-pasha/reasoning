%% f12 with the levels as an argument, outside a world (out) or inside one (in)
:- use_module(library(andpar)).
dag(0, x) :- !.
dag(N, f(T, T)) :- N1 is N - 1, dag(N1, T).
top(f(_, _)).
ga(N) :- dag(N, T), get_time(T0), ( top(T) & true ), get_time(T1), D is round((T1 - T0) * 1000), format("A looks at the term: ~d levels ~d ms~n", [N, D]).
gob(N) :- dag(N, T), get_time(T0), ( true & top(T) ), get_time(T1), D is round((T1 - T0) * 1000), format("B looks at the term: ~d levels ~d ms~n", [N, D]).
main :- current_prolog_flag(argv, [_, W, S, N0|_]), ( atom(N0) -> atom_number(N0, N) ; N = N0 ), ( S == a -> G = ga(N) ; G = gob(N) ), ( W == in -> async_run(G) ; call(G) ).
