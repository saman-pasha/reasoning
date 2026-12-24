:- use_module(library(andpar)).
p(1).
q(2).
in(X, Y) :- p(X) & q(Y).
sh(X) :- p(X) & q(X).
out :- in(X, Y), write(X-Y), nl.
ins :- async_run(in(_, _), in(X, Y)), write(X-Y), nl.
shr :- ( sh(_) -> true ; write(no), nl ).
