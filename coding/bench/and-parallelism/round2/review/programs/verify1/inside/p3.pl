%% side effects and how often B runs
:- use_module(library(andpar)).
:- include('h.pl').
:- dynamic(q/1).
:- dynamic(log/1).
:- dynamic(cnt/1).
main :- run_all.
reset :- retractall(q(_)), assertz(q(1)), assertz(q(2)), assertz(q(3)), retractall(log(_)), retractall(cnt(_)), assertz(cnt(0)).
p(1). p(2). p(3).
note(X) :- assertz(log(X)).
logs(L) :- findall(X, log(X), L).
bump(N) :- retract(cnt(N0)), N is N0 + 1, assertz(cnt(N)).
gen(X) :- note(start), member(X, [a,b,c]), note(X).
%% B reads what it changes itself: one goal, no partner touches q/1
t(r1, X, (reset, true & retract(q(X)))).
t(r2, X-L, (reset, true & retract(q(X)), findall(Y, q(Y), L))).
t(r3, L-Q, (reset, findall(X, (true & retract(q(X))), L), findall(Y, q(Y), Q))).
t(r4, L-Q, (reset, findall(X, ((q(X), retract(q(X))) & true), L), findall(Y, q(Y), Q))).
%% a counter: each answer of B takes the next number
t(c1, L, (reset, findall(N, (true & (member(_, [a,b,c]), bump(N))), L))).
t(c2, L, (reset, findall(X-N, (true & (member(X, [a,b,c]), bump(N))), L))).
t(c3, N, (reset, findall(X, (true & (member(X, [a,b,c]), bump(_))), _), cnt(N))).
%% how often B starts, one A
t(n1, L-G, (reset, findall(X, (true & gen(X)), L), logs(G))).
%% a B with one answer and a choice point left
t(n2, G, (reset, findall(X, (true & ((note(b), X = 1) ; fail)), _), logs(G))).
%% once: B's first answer only
t(n3, G, (reset, once((true & gen(_))), logs(G))).
%% A with three answers, B deterministic
t(n4, G, (reset, findall(X, (p(X) & note(b)), _), logs(G))).
%% A with three answers, B with three
t(n5, G, (reset, findall(X-Y, (p(X) & gen(Y)), _), logs(G))).
%% B's effect though A fails
t(n6, G, (reset, ignore((fail & note(b))), logs(G))).
%% B fails after an effect
t(n7, G, (reset, ignore((p(_) & (note(b), fail))), logs(G))).
%% A's effect with a failing B: A's other answers are not tried
t(n8, G, (reset, ignore(((p(X), note(X)) & fail)), logs(G))).
%% cleanup of B
t(k1, L-G, (reset, findall(X, (true & setup_call_cleanup(note(open), member(X, [a,b,c]), note(close))), L), logs(G))).
t(k2, X-G, (reset, once((true & setup_call_cleanup(note(open), member(X, [a,b,c]), note(close)))), logs(G))).
t(k3, X-G, (reset, once((setup_call_cleanup(note(open), member(X, [a,b,c]), note(close)) & true)), logs(G))).
%% retract as a queue: take each job once
t(j1, L-Q, (reset, findall(X, (true & (repeat, (retract(q(X)) -> true ; !, fail))), L), findall(Y, q(Y), Q))).
%% nb_setval counter in B
t(g1, L, (nb_setval(k, 0), findall(N, (true & (member(_, [a,b,c]), nb_getval(k, N0), N is N0 + 1, nb_setval(k, N))), L))).
