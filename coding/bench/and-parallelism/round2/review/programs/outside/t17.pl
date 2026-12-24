%% each side writes into an atom of its own; the program goes on after
:- use_module(library(andpar)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
render(X, S) :- with_output_to(atom(S), ( write(X), spin(20000), write(X) )).
main :- write(before), nl,
    ( render(a, S1) & render(b, S2) ),
    write(S1-S2), nl,
    write(after), nl.
