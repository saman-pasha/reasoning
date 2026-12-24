:- use_module(library(andpar)).
p(1). p(2).
q(a). q(b).
main :- trace, ( p(X) & q(Y) ), notrace, write(X-Y), nl.
