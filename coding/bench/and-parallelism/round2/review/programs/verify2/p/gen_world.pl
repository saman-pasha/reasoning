%% f14 inside a world, the generator in A and then in B
:- use_module(library(andpar)).
:- dynamic(job/1).
fill :- retractall(job(_)), forall(member(I, [1,2,3]), assertz(job(I))).
a(L) :- fill, findall(X, ( retract(job(X)) & true ), L).
b(L) :- fill, findall(X, ( true & retract(job(X)) ), L).
main :- async_run(a(_), a(L1)), async_run(b(_), b(L2)), a(L3), b(L4), format("in a world: A ~w, B ~w; outside: A ~w, B ~w~n", [L1, L2, L3, L4]).
