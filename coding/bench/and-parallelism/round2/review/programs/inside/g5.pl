%% A fails; B never ends, its loop inside findall/3; the program does nothing else
:- use_module(library(andpar)).
loop :- loop.
main :- async_run(prog), write(world_over), nl.
prog :- ( ( fail & findall(x, loop, _) ) -> true ; write(failed), nl, flush_output ).
