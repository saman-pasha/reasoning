:- use_module(library(andpar)).
:- set_prolog_flag(double_quotes, string).
:- dynamic(t/1).
a(X) :- member(X, [1,2,3]), assertz(t(X)).
tried(G) :- retractall(t(_)), ( G -> true ; true ), findall(X, t(X), L), print(L), nl.
main :- X = "abd", ( string(X) -> write(string) ; write(codes) ), nl,
    async_run(m2).
m2 :- X = "abd", ( string(X) -> write(string) ; write(codes) ), nl,
    tried(( a(_) & atom_string(abc, "abd") )),
    tried(( a(_) & atom_string(abc, X) )),
    tried(( a(_) & string_concat(X, X, X) )).
