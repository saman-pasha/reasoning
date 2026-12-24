:- use_module(library(andpar)).
% the parallel map: f(X, Y) & pmap(Xs, Ys)
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
f(X, Y) :- spin(300), Y is X * X.
pmap([], []).
pmap([X|Xs], [Y|Ys]) :- ( f(X, Y) & pmap(Xs, Ys) ).
sum(N, S) :- numlist(1, N, L), pmap(L, M), !, sum_list(M, S).
t(Name, G, V, W) :- get_time(T0), catch(( G -> R0 = yes ; R0 = no ), E, R0 = E), get_time(T1), T is (T1 - T0) * 1000,
    ( R0 == yes, V == W -> R = right ; R = wrong(R0, V) ), format("~w: ~q ~0f ms~n", [Name, R, T]), flush_output.
main :- current_prolog_flag(argv, [_, Wh, Ns|_]), atom_number(Ns, N), W is N * (N + 1) * (2 * N + 1) // 6,
   ( Wh == in -> t(in(N), async_run(sum(N, _), sum(_, S)), S, W) ; t(out(N), sum(N, S), S, W) ).
