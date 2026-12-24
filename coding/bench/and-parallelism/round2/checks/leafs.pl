%% leafs.pl -- the plain conjunction alone, with a choice point left at each leaf (the base's own limit)
main :- forall(between(1, 2, I), one(outside, I)), async_run(forall(between(1, 2, I), one(inside, I))).
one(W, I) :- catch(( (fib(29,_), fib(29,_), fib(29,_), fib(29,_)), (fib(29,_), fib(29,_), fib(29,_), fib(29,_)), R = done ), error(E, _), R = E), format("~w ~w: ~w~n", [W, I, R]).
fib(0, 0).
fib(1, 1).
fib(N, F) :- N > 1, N1 is N-1, N2 is N-2, fib(N1, F1), fib(N2, F2), F is F1+F2.
