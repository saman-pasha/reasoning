:- use_module(library(andpar)).
p(1). p(2).
r(X) :- s(X).
s(X) :- atom_length(X, _).
main :- p(X) & r(foo(1)), write(X), nl.
