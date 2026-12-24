%% the same, the loop in B itself and not inside findall/3
:- use_module(library(andpar)).
loop :- loop.
main :- async_run(prog), write(world_over), nl.
prog :-
    ( ( fail & loop ) -> true ; write(failed), nl, flush_output ),
    ( ( X = 1 & Y = 2 ) -> write(X-Y), nl ; true ).
