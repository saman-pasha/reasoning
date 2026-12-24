%% the same counter, bumped by B, inside a world
:- use_module(library(andpar)).
bump(C) :- arg(1, C, N0), N is N0 + 1, nb_setarg(1, C, N).
main :- async_run(t(_), t(R)), write(R), nl.
t(R) :- C = count(0), ( ( true & bump(C) ) -> R = C ; R = the_conjunction_failed(C) ).
