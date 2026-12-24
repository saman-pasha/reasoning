%% the same after the world's tasks are spent
:- use_module(library(andpar)).
many(0) :- !.
many(N) :- ( true & true ), M is N - 1, many(M).
main :- async_run(( many(1100), ( ( repeat & atom_length(abc, 4) ) -> write(yes) ; write(no) ), nl )).
