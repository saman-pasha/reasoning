%% a B (or an A) whose answers are each found once: retract/1 drains a queue, a counter gives its next number
:- use_module(library(andpar)).
:- dynamic(item/1).
fill :- retractall(item(_)), forall(member(X, [1, 2, 3, 4]), assertz(item(X))).
b(L) :- fill, findall(X-Y, ( member(X, [p]) & retract(item(Y)) ), L).
a(L) :- fill, findall(X-Y, ( retract(item(X)) & member(Y, [p]) ), L).
b0(L) :- fill, findall(X-Y, ( member(X, [p]), retract(item(Y)) ), L).
a0(L) :- fill, findall(X-Y, ( retract(item(X)), member(Y, [p]) ), L).
main :-
    b0(L1), print(comma_b(L1)), nl, b(L2), print(outside_b(L2)), nl, async_run(b(_), b(L3)), print(inside_b(L3)), nl,
    a0(L4), print(comma_a(L4)), nl, a(L5), print(outside_a(L5)), nl, async_run(a(_), a(L6)), print(inside_a(L6)), nl.
