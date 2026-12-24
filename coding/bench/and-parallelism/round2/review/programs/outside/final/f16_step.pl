:- use_module(library(andpar)).
p(1). p(2). p(3).
q(a). q(b).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
la(X, Y) :- use_module(library(andpar)), ( p(X), spin(300) ) & ( q(Y), spin(300) ).
