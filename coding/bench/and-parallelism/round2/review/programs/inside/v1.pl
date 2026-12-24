%% terms with many unbound variables, and terms that share their parts, crossing
:- use_module(library(andpar)).
w(L, G) :- write(L), write(': '), flush_output, get_time(T0), ( catch(G, E, (write('ERR '), (E = error(F,_) -> print(F) ; print(E)))) -> true ; write(failed) ), get_time(T1), D is round((T1 - T0) * 1000), write(' ms '), write(D), nl, flush_output.
va(N) :- ( true & length(L, N) ), length(L, M), write(M).
vg(N) :- length(L, N), ( true & length(L, M) ), write(M).
dag(0, x) :- !.
dag(N, d(T, T)) :- N1 is N - 1, dag(N1, T).
depth(T, D) :- depth(T, 0, D).
depth(T, D, D) :- atomic(T), !.
depth(T, D0, D) :- arg(1, T, A), D1 is D0 + 1, depth(A, D1, D).
da(N) :- ( true & dag(N, T) ), depth(T, D), write(D).
dg(N) :- dag(N, T), ( true & depth(T, D) ), write(D).
main :- current_prolog_flag(argv, [_, What, N0|_]), ( atom(N0) -> atom_number(N0, N) ; N = N0 ), G =.. [What, N], w(What-N, async_run(G)).
