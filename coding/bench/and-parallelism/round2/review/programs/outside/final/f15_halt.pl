%% B ends the process, A fails: the comma never reaches B
:- use_module(library(andpar)).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- ( ( spin(300000), fail ) & halt(6) ) -> true ; write(a_failed), nl.
