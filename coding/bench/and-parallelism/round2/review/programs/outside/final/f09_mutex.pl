%% a side takes a lock its caller holds already
:- use_module(library(andpar)).
:- use_module(library(thread)).
save(_) :- with_mutex(db, true).
main :- with_mutex(db, ( save(a) & save(b) )), write(saved), nl.
