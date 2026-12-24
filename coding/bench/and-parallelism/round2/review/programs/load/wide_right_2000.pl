:- use_module(library(andpar)).
% a conjunction of N goals built at run time: A1 & (A2 & (... & An)), and to the left
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
g(I, X) :- spin(200), X is I * I.
wide(N, Dir, Sum) :- findall(I, between(1, N, I), Is), goals(Is, Gs, Xs), conj(Dir, Gs, G), call(G), sum_list(Xs, Sum).
goals([], [], []).
goals([I|Is], [g(I, X)|Gs], [X|Xs]) :- goals(Is, Gs, Xs).
conj(right, [G], G) :- !.
conj(right, [G|Gs], (G & R)) :- conj(right, Gs, R).
conj(left, [G|Gs], R) :- fl(Gs, G, R).
fl([], R, R).
fl([G|Gs], A, R) :- fl(Gs, (A & G), R).

t(Name, G, S, W) :- get_time(T0), catch(( G -> R0 = yes ; R0 = no ), E, R0 = E), get_time(T1), T is (T1 - T0) * 1000,
    ( R0 == yes, S =:= W -> R = right ; R = wrong(R0, S) ), format("~w: ~q ~1f ms~n", [Name, R, T]), flush_output.
main :- forall(( member(N, [2000]), member(D, [right]) ), (
           W is N * (N + 1) * (2 * N + 1) // 6,
           t(in(D, N), async_run(wide(N, D, _), wide(_, _, S1)), S1, W),
           t(out(D, N), wide(N, D, S2), S2, W) )).
