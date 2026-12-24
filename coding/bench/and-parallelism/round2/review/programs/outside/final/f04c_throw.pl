:- use_module(library(andpar)).
main :- catch(( throw(z) & forall(repeat, true) ), E, true), write(caught(E)), nl.
