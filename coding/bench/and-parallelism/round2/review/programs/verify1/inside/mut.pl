%% a counter term made inside B, and one the caller made: B counts with nb_setarg/3
:- use_module(library(andpar)).
main :- async_run(go).
go :- L = [a, b, c],
    ( ( M = 1 & ( S = count(0), forall(member(_, L), ( arg(1, S, N0), N1 is N0 + 1, nb_setarg(1, S, N1) )), arg(1, S, N) ) )
    -> print(inside(M, N)) ; print(inside_failed) ), nl,
    C = count(0),
    ( ( K = 1 & forall(member(_, L), ( arg(1, C, P0), P1 is P0 + 1, nb_setarg(1, C, P1) )) )
    -> print(callers(K, C)) ; print(callers_failed) ), nl,
    ( ( forall(member(_, L), ( arg(1, C, Q0), Q1 is Q0 + 1, nb_setarg(1, C, Q1) )) & J = 1 )
    -> print(in_a(J, C)) ; print(in_a_failed) ), nl.
