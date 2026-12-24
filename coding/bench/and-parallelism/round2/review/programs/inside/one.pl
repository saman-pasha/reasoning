%% one job in the queue, taken by B, answered as a string
:- use_module(library(andpar)).
:- dynamic(job/1).
job(report).
main :- async_run(run).
run :- ( ( X = 1 & ( retract(job(J)), atom_string(J, S) ) ) -> print(took(X, S)) ; print(nothing_taken) ), nl,
    findall(J2, job(J2), Left), print(left(Left)), nl.
