:- use_module(library(andpar)).
deep(0) :- !.
deep(N) :- N1 is N - 1, deep(N1), true.
c(depth_a, call_with_depth_limit(( deep(100) & true ), 50, R), R).
c(depth_b, call_with_depth_limit(( true & deep(100) ), 50, R), R).
c(depth_ok, call_with_depth_limit(( deep(10) & deep(20) ), 500, R), R).
main :- forall(c(N, G, R), ( copy_term(G-R, G1-R1), ( catch(G, E, R = E) -> V = R ; V = failed ), ( catch(async_run(run(G1, R1, _), run(_, _, W)), E2, W = E2) -> true ; W = failed ), format("~w: out ~q in ~q~n", [N, V, W]) )).
run(G, R, R) :- call(G).
