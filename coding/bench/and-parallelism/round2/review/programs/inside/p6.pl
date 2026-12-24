%% big, deep and shared terms
:- use_module(library(andpar)).
main :- forall(clause(t(N, _), true), one(N)).
one(N) :- write(N), write(': '), flush_output, get_time(T0), ( catch(async_run(r(N)), E, (write('ERR '), pe(E))) -> true ; write(failed) ), get_time(T1), D is T1 - T0, ( D > 2 -> write(' SLOW ') ; true ), nl.
pe(E) :- ( E = error(F, _) -> print(F) ; print(E) ).
r(N) :- t(N, G), ( catch(G, E, (write('err '), pe(E))) -> true ; write(fail) ).
deep(0, z) :- !.
deep(N, f(T)) :- N1 is N - 1, deep(N1, T).
deepl(0, z) :- !.
deepl(N, g(T, a)) :- N1 is N - 1, deepl(N1, T).
deepop(0, 1) :- !.
deepop(N, T + 1) :- N1 is N - 1, deepop(N1, T).
deepopr(0, 1) :- !.
deepopr(N, 1 + T) :- N1 is N - 1, deepopr(N1, T).
deepcomma(0, true) :- !.
deepcomma(N, (true, T)) :- N1 is N - 1, deepcomma(N1, T).
deepneg(0, a) :- !.
deepneg(N, \+ T) :- N1 is N - 1, deepneg(N1, T).
dag(0, x) :- !.
dag(N, d(T, T)) :- N1 is N - 1, dag(N1, T).
depth(T, D) :- depth(T, 0, D).
depth(T, D, D) :- atomic(T), !.
depth(T, D0, D) :- arg(1, T, A), D1 is D0 + 1, depth(A, D1, D).
%% B's first answer is a deep term
t(deep_1k, ( true & deep(1000, T), depth(T, D), write(D) )).
t(deep_10k, ( true & deep(10000, T), depth(T, D), write(D) )).
t(deep_30k, ( true & deep(30000, T), depth(T, D), write(D) )).
t(deep_100k, ( true & deep(100000, T), depth(T, D), write(D) )).
t(deepl_100k, ( true & deepl(100000, T), depth(T, D), write(D) )).
t(deepop_100k, ( true & deepop(100000, T), depth(T, D), write(D) )).
t(deepopr_100k, ( true & deepopr(100000, T), T = 1 + _, write(ok) )).
t(deepcomma_100k, ( true & deepcomma(100000, T), T = (true, _), write(ok) )).
t(deepneg_100k, ( true & deepneg(100000, T), depth(T, D), write(D) )).
%% a later answer

t(deep_2nd, ( findall(D, ( ( true & ( member(N, [10, 100000, 20]), deep(N, T) ) ), depth(T, D) ), L), write(L) )).
deep2(N, D) :- deep(N, T), depth(T, D).
%% in B's goal
t(deep_goal, ( deep(100000, T), ( true & depth(T, D) ), write(D) )).
%% in B's ball
t(deep_ball, ( catch(( true & ( deep(100000, T), throw(T) ) ), B, true), depth(B, D), write(D) )).
%% A's answer deep, B by its side
t(deep_A, ( ( deep(100000, T) & true ), depth(T, D), write(D) )).
%% long lists
t(long_goal, ( numlist(1, 200000, L), ( true & sum_list(L, S) ), write(S) )).
t(long_answer, ( ( true & numlist(1, 200000, L) ), sum_list(L, S), write(S) )).
t(long_vars, ( ( true & length(L, 50000) ), length(L, N), term_variables(L, Vs), length(Vs, M), write(N-M) )).
t(long_atom, ( numlist(1, 100000, L), atomic_list_concat(L, ',', A), ( true & atom_length(A, N) ), write(N) )).
%% a term that shares its parts
t(dag_16, ( ( true & dag(16, T) ), depth(T, D), write(D) )).
t(dag_18, ( ( true & dag(18, T) ), depth(T, D), write(D) )).
