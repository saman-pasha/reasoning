%% a counter the caller holds, bumped in a side
:- use_module(library(andpar)).
bump(C) :- arg(1, C, N0), N is N0 + 1, nb_setarg(1, C, N).
main :- C = count(0), ( ( bump(C) & true ) -> true ; write(the_conjunction_failed), nl ), write(C), nl.
