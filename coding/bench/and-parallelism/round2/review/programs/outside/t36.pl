%% one side captures, the other writes a line of its own
:- use_module(library(andpar)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
render(X, S) :- with_output_to(atom(S), ( write(X), spin(30000), write(X) )).
log_line :- spin(8000), write(log), nl.
main :- ( render(a, S) & log_line ), writeq(S), nl.
