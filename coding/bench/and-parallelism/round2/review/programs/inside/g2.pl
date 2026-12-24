%% A fails; B never ends, its loop inside findall/3. (A, B) fails at once
:- use_module(library(andpar)).
loop :- loop.
main :- async_run(prog), write(world_over), nl.
prog :-
    ( ( fail & findall(x, loop, _) ) -> true ; write(failed), nl, flush_output ),
    ( ( X = 1 & Y = 2 ) -> write(X-Y), nl ; true ).
