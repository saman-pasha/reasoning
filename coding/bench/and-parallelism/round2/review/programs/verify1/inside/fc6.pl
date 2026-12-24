%% A has answers without end, B fails and its text holds a string (made at run time)
:- use_module(library(andpar)).
main :- async_run(go).
go :- atom_string(abd, S), ( ( repeat & atom_string(abc, S) ) -> write(yes) ; write(no) ), nl.
