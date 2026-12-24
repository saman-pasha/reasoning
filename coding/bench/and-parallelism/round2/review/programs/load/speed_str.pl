:- use_module(library(andpar)).
% equal goals of about 0.6 s that hold, or answer, a string
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
g(S, L) :- spin(18000000), atom_length(S, L).
h(N, S) :- spin(18000000), atom_string(N, S).
hold(L) :- atom_string(abc, S), ( g(S, A) & g(S, B) ), L = [A, B].
ans(L) :- ( h(abc, A) & h(def, B) ), atom_length(A, X), atom_length(B, Y), L = [X, Y].
ms(G, T) :- get_time(T0), ( call(G) -> true ; throw(failed(G)) ), get_time(T1), T is (T1 - T0) * 1000.
main :- ms(spin(18000000), T1), ms(async_run(hold(_)), H1), ms(hold(_), H2), ms(async_run(ans(_)), A1), ms(ans(_), A2),
   format("one ~0f | goals that hold a string: in ~0f out ~0f | answers that hold one: in ~0f out ~0f ms~n", [T1, H1, H2, A1, A2]).
