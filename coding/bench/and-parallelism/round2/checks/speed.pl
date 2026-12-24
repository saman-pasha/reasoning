%% speed.pl -- 4 x fib(29), the same goals in order and under `&', outside a world and inside one;
%% each three times in one process (the first is cold)
:- use_module(library(andpar)).
main :- forall(between(1, 3, I), one(outside, I)), async_run(forall(between(1, 3, I), one(inside, I))).
one(W, I) :-
    secs((fib(29, A1), fib(29, B1), fib(29, C1), fib(29, D1)), S1),
    secs((fib(29, A2) & fib(29, B2) & fib(29, C2) & fib(29, D2)), S2),
    ( [A1,B1,C1,D1] == [A2,B2,C2,D2] -> Ok = same ; Ok = differ ), R is round(S1/S2*100)/100,
    format("~w async_run, round ~w: in order ~ws, & ~ws, x~w, answers ~w~n", [W, I, S1, S2, R, Ok]).
%% no choice point is left at a leaf: with fib(0, 0). fib(1, 1). 4 x fib(29) in order keep a million each,
%% and the plain conjunction alone passes the 1 GB stack limit
fib(N, F) :- ( N < 2 -> F = N ; N1 is N-1, N2 is N-2, fib(N1, F1), fib(N2, F2), F is F1+F2 ).
secs(G, S) :- get_time(T0), call(G), get_time(T1), S is round((T1-T0)*1000)/1000.
