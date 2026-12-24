%% neither A nor B has an effect; the code AFTER the conjunction changes what B reads.
%% (A, B) goes on seeing the clauses that stood when B's call began
:- use_module(library(andpar)).
:- dynamic(todo/1).
:- dynamic(done/1).
set(L) :- retractall(todo(_)), retractall(done(_)), forall(member(X, L), assertz(todo(X))).
out(W) :- findall(X, done(X), D), findall(X, todo(X), T), print(W), write(': done '), print(D), write(' left '), print(T), nl.
drain :- ( ( true & todo(X) ), retract(todo(X)), assertz(done(X)), fail ; true ).
grow :- ( ( true & todo(X) ), asserta(todo(new(X))), assertz(done(X)), fail ; true ).
other :- ( ( N = 1 & todo(X) ), assertz(done(N-X)), retractall(todo(X)), fail ; true ).
many :- ( ( member(N, [1,2,3]) & todo(X) ), assertz(done(N-X)), retractall(todo(X)), fail ; true ).
%% the same drain, A the reader
drain_a :- ( ( todo(X) & true ), retract(todo(X)), assertz(done(X)), fail ; true ).
%% forall/2, aggregate_all/3 over the same
fa :- forall(( true & todo(X) ), ( retract(todo(X)), assertz(done(X)) )).
main :-
    set([a,b,c,d]), async_run(drain), out(drain),
    set([a,b,c,d]), async_run(drain_a), out(drain_a),
    set([a,b,c]), async_run(grow), out(grow),
    set([a,b,c]), async_run(other), out(other),
    set([a,b,c]), async_run(many), out(many),
    set([a,b,c,d]), async_run(fa), out(fa).
