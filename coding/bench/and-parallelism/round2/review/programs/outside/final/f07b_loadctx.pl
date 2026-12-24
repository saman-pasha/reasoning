:- use_module(library(andpar)).
:- dynamic(dir/2).
:- ( prolog_load_context(source, D), true ), assertz(dir(comma, D)).
:- ( prolog_load_context(source, D) & true ), assertz(dir(and, D)).
:- ( source_location(_, L), true ), assertz(dir(comma, L)).
:- ( source_location(_, L) & true ), assertz(dir(and, L)).
main :- forall(dir(K, D), ( writeq(K-D), nl )).
