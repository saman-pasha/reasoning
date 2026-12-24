:- use_module(library(andpar)).
main :- ( predsort([O, A, B]>>compare(O, A, B), [c, a, b], L) & true ), write(L), nl.
