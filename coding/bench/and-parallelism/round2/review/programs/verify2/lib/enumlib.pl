%% a library of my own whose nondeterministic predicate has a helper
:- module(enumlib, [enum/2]).
enum(N, X) :- helper_rest(1, N, X).
helper_rest(I, N, I) :- I =< N.
helper_rest(I, N, X) :- I < N, J is I + 1, spin3(300), helper_rest(J, N, X).
spin3(0) :- !.
spin3(N) :- N1 is N - 1, spin3(N1).
