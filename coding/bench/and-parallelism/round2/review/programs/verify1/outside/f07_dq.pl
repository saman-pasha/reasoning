%% cocolog run: the program's flag is atom
:- use_module(library(andpar)).
:- set_prolog_flag(double_quotes, atom).
parse(Text, T) :- term_to_atom(T, Text).
main :- ( parse('say("hello")', T) & true ), print(T), nl.
