%% a seeded stream of random numbers
:- use_module(library(andpar)).
main :- set_random(seed(42)), ( X is random(1000) & true ), write(X), nl.
