:- use_module(library(andpar)).
% a B of 50 000 answers, all taken by backtracking: the time an answer costs
drain(N) :- S = s(0), ( ( true & between(1, N, _) ), arg(1, S, K), K1 is K + 1, nb_setarg(1, S, K1), fail ; arg(1, S, N) ).
t(N, Us) :- get_time(T0), drain(N), get_time(T1), Us is (T1 - T0) * 1.0e6 / N.
main :- async_run(t(50000, _), t(_, U1)), async_run(t(50000, _), t(_, U2)), t(50000, U3), format("in ~2f and ~2f us an answer, out ~2f~n", [U1, U2, U3]).
