%% a B whose answer is deep: s(s(...)), a sum, a long conjunction, an unbalanced tree
:- use_module(library(andpar)).
peano(0, z) :- !.
peano(N, s(T)) :- M is N - 1, peano(M, T).
sum(1, x) :- !.
sum(N, T + x) :- M is N - 1, sum(M, T).
conj(1, true) :- !.
conj(N, (true, T)) :- M is N - 1, conj(M, T).
tree(0, nil) :- !.
tree(N, t(nil, N, R)) :- M is N - 1, tree(M, R).
size(T, N) :- size(T, 0, N).
size(T, N, N) :- atomic(T), !.
size(T, N0, N) :- functor(T, _, A), ( A =:= 3 -> arg(3, T, U) ; T = (true, U) -> true ; arg(1, T, U) ), N1 is N0 + 1, size(U, N1, N).
one(K, N) :- G =.. [K, N, T], ( catch(( ( true & G ), size(T, S), R = S ), error(E, _), R = E) -> true ; R = failed ), print(K-N-R), nl.
main :- async_run(( member(K, [peano, sum, conj, tree]), member(N, [8000, 12000, 14000, 16000, 20000]), one(K, N), fail ; true )).
