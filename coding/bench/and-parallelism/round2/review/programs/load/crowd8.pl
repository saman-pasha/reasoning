:- use_module(library(andpar)).
% T tasks at once, each with conjunctions of its own: plain, inside findall/3, nested, given up, with a store write on both sides
:- dynamic(w/2).
fib(N, F) :- N < 2, !, F = N.
fib(N, F) :- A is N - 1, B is N - 2, fib(A, X), fib(B, Y), F is X + Y.
one(I, R) :- ( fib(8, A) & fib(9, B) ), findall(X-Y, ( member(X, [1, 2]) & member(Y, [a, b]) ), L), length(L, N), ( ( fib(5, C) & ( fib(6, D) & fib(7, E) ) ), true ),
   ( ( true & fail ) -> G = 1 ; G = 0 ), catch(( true & throw(b(I)) ), b(J), true), ( assertz(w(I, a)) & assertz(w(I, b)) ), R is A + B + N + C + D + E + G + J - I.
starts([], []).
starts([I|Is], [F|Fs]) :- go(one(I, _), F), starts(Is, Fs).
waits([], []).
waits([F|Fs], [R|Rs]) :- await(F, one(_, R)), waits(Fs, Rs).
run(T, S) :- numlist(1, T, Is), starts(Is, Fs), waits(Fs, Rs), sum_list(Rs, S).
main :- forall(member(T, [800, 800, 800]), ( retractall(w(_, _)), W is T * ( 21 + 34 + 4 + 5 + 8 + 13 ), get_time(T0), ( catch(async_run(run(T, _), run(_, S)), E, S = E) -> true ; S = failed ), get_time(T1), aggregate_all(count, w(_, _), C), M is round((T1 - T0) * 1000),
   ( S == W, C =:= 2 * T -> R = right ; R = wrong(S, W, C) ), format("~w tasks: ~q ~w ms~n", [T, R, M]), flush_output )).
