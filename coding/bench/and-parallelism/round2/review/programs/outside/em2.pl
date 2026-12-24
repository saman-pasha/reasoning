:- use_module(library(andpar)).
:- dynamic(ca/1).
:- dynamic(cb/1).
:- dynamic(log/1).
%% a turn that ends in failure or an error keeps nothing
half(',') :- ( assertz(ca(1)), assertz(cb(2)) ), fail.
half('&') :- ( assertz(ca(1)) & assertz(cb(2)) ), fail.
fill :- forall(between(1, 5, I), assertz(log(I))).
%% a second process, over rows written by the first, writes the predicate itself first
mix(',') :- retract(log(1)), ( assertz(log(10)), assertz(log(11)) ), show.
mix('&') :- retract(log(1)), ( assertz(log(10)) & assertz(log(11)) ), show.
mix2(',') :- retract(log(1)), ( retract(log(2)), retract(log(3)) ), show.
mix2('&') :- retract(log(1)), ( retract(log(2)) & retract(log(3)) ), show.
mix3(',') :- findall(X, log(X), _), assertz(log(6)), ( log(X1), X1 > 5 ), ( retract(log(2)), retract(log(X1)) ), show.
mix3('&') :- findall(X, log(X), _), assertz(log(6)), ( log(X1), X1 > 5 ), ( retract(log(2)) & retract(log(X1)) ), show.
show :- findall(X, log(X), L), msort(L, M), writeq(M), nl.
