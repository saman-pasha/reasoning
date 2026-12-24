%% a run that ends in an error keeps nothing of what it wrote
:- use_module(library(andpar)).
:- dynamic(debit/1).
:- dynamic(credit/1).
main :- ( assertz(debit(100)) & assertz(credit(100)) ), throw(changed_my_mind).
