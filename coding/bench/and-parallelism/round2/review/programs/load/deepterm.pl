:- use_module(library(andpar)).
% a term D levels deep in a goal, in an answer, in a ball
mk(0, z) :- !.
mk(D, T) :- mk(D, z, T).
mk(0, T, T) :- !.
mk(D, T0, T) :- D1 is D - 1, mk(D1, s(T0), T).
dep(T, D) :- dep(T, 0, D).
dep(z, D, D) :- !.
dep(s(T), D0, D) :- D1 is D0 + 1, dep(T, D1, D).
b_ans(D, N) :- ( true & mk(D, T) ), dep(T, N).
a_ans(D, N) :- ( mk(D, T) & true ), dep(T, N).
b_goal(D, N) :- mk(D, T), ( true & dep(T, N) ).
a_goal(D, N) :- mk(D, T), ( dep(T, N) & true ).
b_ball(D, N) :- catch(( true & ( mk(D, T), throw(T) ) ), B, true), dep(B, N).
b_second(D, N) :- ( true & ( mk(D, T) ; mk(D, T) ) ), dep(T, N), !.
b_more(D, L) :- findall(N, ( ( true & ( T = z ; mk(D, T) ; T = s(z) ) ), dep(T, N) ), L).
c(b_ans). c(a_ans). c(b_goal). c(a_goal). c(b_ball). c(b_second). c(b_more).
main :- forall(( member(D, [5000, 50000, 300000]), c(P) ), ( G =.. [P, D, _], G1 =.. [P, _, N], ( P == b_more -> W = [0, D, 1] ; W = D ),
   ( catch(async_run(G, G1), E, true) -> ( nonvar(E) -> ( E = error(F, _) -> R = F ; R = ball ) ; N == W -> R = right ; R = wrong ) ; R = failed ),
   G2 =.. [P, D, M], ( catch(G2, E2, true) -> ( nonvar(E2) -> ( E2 = error(F2, _) -> R2 = F2 ; R2 = ball ) ; M == W -> R2 = right ; R2 = wrong ) ; R2 = failed ),
   format("~w ~w: in ~q, out ~q~n", [P, D, R, R2]), flush_output )).
