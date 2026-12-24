%% A fails at once; B is in a findall/3 that does not end
:- use_module(library(andpar)).
main :- ( ( fail & findall(x, ( repeat, fail ), _) ) -> true ; write(failed_as_the_comma) ), nl.
