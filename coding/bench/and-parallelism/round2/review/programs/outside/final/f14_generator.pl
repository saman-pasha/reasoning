%% take the jobs one by one
:- use_module(library(andpar)).
:- dynamic(job/1).
job(1). job(2). job(3).
main :- forall(( retract(job(X)) & true ), ( write(did(X)), write(' ') )), nl.
