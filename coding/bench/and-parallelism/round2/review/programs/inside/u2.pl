%% B has one answer and leaves no choice point; the answer holds a string (or a cyclic term, or is deep)
:- use_module(library(andpar)).
:- dynamic(job/1).
:- dynamic(n/1).
set :- retractall(job(_)), assertz(job(j1)), assertz(job(j2)), assertz(job(j3)), retractall(n(_)), assertz(n(0)).
next(N) :- retract(n(N0)), !, N is N0 + 1, assertz(n(N)).
take(S) :- once(retract(job(J))), atom_string(J, S).
ticket(T) :- next(N), format(string(T), "ticket-~d", [N]).
cyc(f(X, N)) :- next(N), X = g(X).
bad(_) :- next(N), format(string(S), "failed at ~d", [N]), throw(oops(S)).
left(L, N) :- findall(J, job(J), L), n(N).
pr(W, X) :- left(L, N), print(W), write(': '), ( cyclic_term(X) -> X = f(_, K), print(cyclic(K)) ; print(X) ), write(' jobs left '), print(L), write(' counter '), print(N), nl.
main :-
    set, async_run(( ( true & take(S) ), pr(take, S) )),
    set, async_run(( ( true & ticket(T) ), pr(ticket, T) )),
    set, async_run(( ( true & cyc(C) ), pr(cyclic, C) )),
    set, async_run(( catch(( true & bad(_) ), oops(E), true), pr(ball, E) )),
    set, async_run(( ( true & next(N) ), pr(plain, N) )).
