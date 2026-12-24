:- use_module(library(andpar)).
% K conjunctions whose A fails and whose B has no end; then work of the program's own
loop :- loop.
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
kloop(0) :- !.
kloop(K) :- ( fail & loop -> true ; true ), K1 is K - 1, kloop(K1).
work(K, Ms) :- kloop(K), get_time(T0), spin(5000000), get_time(T1), Ms is round((T1 - T0) * 1000).
wall(G) :- get_time(T0), call(G), get_time(T1), T is round((T1 - T0) * 1000), format(" (all of it ~w ms)~n", [T]), flush_output.
main :- forall(member(K, [0, 1, 4, 12, 40]),
          ( wall(( async_run(work(K, _), work(_, M)), format("in: after ~w given up, the work takes ~w ms", [K, M]) )),
            wall(( work(K, M2), format("out: after ~w given up, the work takes ~w ms", [K, M2]) )) )).
