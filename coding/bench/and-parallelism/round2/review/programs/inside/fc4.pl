%% how many answers of A are tried for a failing B, before and after the tasks are spent, and with a string in B
:- use_module(library(andpar)).
:- set_prolog_flag(double_quotes, string).
:- dynamic(t/1).
many(0) :- !.
many(N) :- ( true & true ), M is N - 1, many(M).
a(X) :- member(X, [1,2,3]), assertz(t(X)).
tried(G) :- retractall(t(_)), ( G -> true ; true ), findall(X, t(X), L), print(L), nl.
main :- async_run(( tried(( a(_) & fail )), tried(( a(_) & atom_length(abc, 4) )), tried(( a(_) & atom_string(abc, "abd") )),
                    many(1100), tried(( a(_) & fail )) )).
