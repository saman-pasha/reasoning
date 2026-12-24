%% a term of 25 cells whose parts are shared
:- use_module(library(andpar)).
dag(0, x) :- !.
dag(N, f(T, T)) :- N1 is N - 1, dag(N1, T).
top(f(_, _)).
main :- dag(25, T), ( top(T) & true ), write(done), nl.
