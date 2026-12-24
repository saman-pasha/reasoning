:- use_module(library(andpar)).
% when does a conjunction whose A fails after a while come back, B being one long findall/3; six in a row
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
a :- spin(50000), fail.
b :- findall(X, between(1, 3000000, X), L), L = [_|_].
one(T) :- get_time(T0), ( a & b -> true ; true ), get_time(T1), T is round((T1 - T0) * 1000).
six([T1, T2, T3, T4, T5, T6]) :- one(T1), one(T2), one(T3), one(T4), one(T5), one(T6).
main :- get_time(S0), async_run(six(_), six(L)), get_time(S1), S is round((S1 - S0) * 1000), format("in a world: ~w ms, and the world took ~w ms~n", [L, S]), flush_output,
   six(M), get_time(S2), O is round((S2 - S1) * 1000), format("outside: ~w ms, all ~w ms~n", [M, O]).
