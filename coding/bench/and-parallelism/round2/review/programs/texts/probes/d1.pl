%% an answer nested deeper than the text a task's answer crosses as can be read: (A, B) gives it
:- use_module(library(andpar)).
nest(0, z) :- !.
nest(N, f(T)) :- N1 is N - 1, nest(N1, T).
depth(z, N, N) :- !.
depth(f(T), N0, N) :- N1 is N0 + 1, depth(T, N1, N).
got(G, T, R) :- catch(( G -> depth(T, 0, R) ; R = failed ), E, ( E = error(F, _) -> R = ball(F) ; R = ball(E) )).
amp(N, R) :- got(( true & nest(N, T) ), T, R).
comma(N, R) :- got(( true, nest(N, T) ), T, R).
goal(N, R) :- nest(N, T), catch(( ( true & depth(T, 0, D) ) -> R = D ; R = failed ), error(F, _), R = ball(F)).
main :- forall(member(N, [1000, 20000, 100000]), ( comma(N, R0), amp(N, R1), async_run(amp(N, _), amp(_, R2)), async_run(goal(N, _), goal(_, R3)),
          format("~w levels: comma ~q; & outside a world ~q, inside ~q; as deep a goal inside ~q~n", [N, R0, R1, R2, R3]) )).
