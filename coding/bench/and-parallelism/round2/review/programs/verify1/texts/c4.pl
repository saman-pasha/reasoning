%% the ball `&' throws beside the ball the comma throws: a plain one, one after answers, a cyclic one, a string, one with variables
:- use_module(library(andpar)).
kind(E, K) :- ( cyclic_term(E) -> K = cyclic ; string(E) -> K = string ; E = f(S), string(S) -> K = f(string) ; K = E ).
got(G, T, R) :- S = s([]), catch(( call(G), arg(1, S, L), nb_setarg(1, S, [T|L]), fail ; arg(1, S, L1), reverse(L1, L2), R = L2-end ), E, ( kind(E, K), arg(1, S, L3), reverse(L3, L4), R = L4-ball(K) )).
cyc(X) :- X = f(X).
str(S) :- atom_string(abc, S).
c(1, true, throw(b)).
c(2, member(_, [1, 2]), ( _ = u ; throw(z) )).
c(3, ( _ = 1 ; throw(a) ), true).
c(4, true, ( cyc(X), throw(X) )).
c(5, true, ( str(S), throw(S) )).
c(6, true, ( str(S), throw(f(S)) )).
c(7, ( cyc(X), throw(X) ), true).
c(8, ( str(S), throw(S) ), true).
c(9, true, atom_length(_, _)).
c(10, true, undefined_xyz(1)).
c(11, true, 7).
c(12, 7, true).
c(13, fail, 7).
c(14, true, ( _ = 1 ; cyc(X), throw(X) )).
c(15, true, throw(error(type_error(integer, a), context(foo/1, _)))).
one(N, How, R) :- c(N, A, B), ( How == comma -> got(( A, B ), x, R) ; got(A & B, x, R) ).
main :-
    forall(between(1, 15, N), ( one(N, comma, R0), one(N, amp, R1), async_run(one(N, amp, _), one(_, _, R2)),
        ( R0 =@= R1 -> V1 = same ; V1 = R1 ), ( R0 =@= R2 -> V2 = same ; V2 = R2 ),
        ( V1 == same, V2 == same -> format("~w: same (~w)~n", [N, R0]) ; c(N, A, B), format("~w: ~q & ~q~n   comma   ~q~n   outside ~q~n   inside  ~q~n", [N, A, B, R0, V1, V2]) ) )).
