%% the same with an atom in place of the string
:- use_module(library(andpar)).
main :- async_run(( ( ( repeat & atom_length(abc, 4) ) -> write(yes) ; write(no) ), nl )).
