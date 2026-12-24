%% the textbook fib/2 (no cut: a choice point stays), every answer asked for: how many leaves are computed
:- use_module(library(andpar)).
fib(0, 0) :- leaf.
fib(1, 1) :- leaf.
fib(N, F) :- N > 1, N1 is N-1, N2 is N-2, ( fib(N1, F1) & fib(N2, F2) ), F is F1+F2.
leaf :- flag(leaves, X, X + 1).
run(N) :- flag(leaves, _, 0), get_time(T0), async_run(findall(F, fib(N, F), _), findall(_, _, L)), get_time(T1),
    flag(leaves, C, C), T is round((T1 - T0) * 1000), write(fib(N)), write(' = '), write(L), write(' leaves '), write(C), ( T > 300 -> write(' ms '), write(T) ; true ), nl, flush_output.
main :- forall(member(N, [6, 8, 10, 12, 14]), run(N)).
