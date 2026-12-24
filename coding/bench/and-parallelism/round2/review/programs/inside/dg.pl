%% a B whose own text is deep (the term is the caller's, ground): only measured by B
:- use_module(library(andpar)).
peano(0, z) :- !.
peano(N, s(T)) :- M is N - 1, peano(M, T).
size(T, N) :- size(T, 0, N).
size(T, N, N) :- atomic(T), !.
size(T, N0, N) :- arg(1, T, U), N1 is N0 + 1, size(U, N1, N).
one(N) :- peano(N, T), ( catch(( ( true & size(T, S) ), R = S ), error(E, _), R = E) -> true ; R = failed ), print(N-R), nl.
two(N) :- peano(N, T), ( catch(( ( size(T, S1) & size(T, S) ), R = S1/S ), error(E, _), R = E) -> true ; R = failed ), print(N-R), nl.
main :- async_run(( member(N, [8000, 12000, 14000, 16000, 20000, 25000, 30000, 40000, 60000, 80000, 100000]), one(N), two(N), fail ; true )).
