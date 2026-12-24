:- use_module(library(andpar)).
% 8 conjunctions in a row, each of two goals of about 150 ms: the time of each
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
one(T) :- get_time(T0), ( spin(5000000) & spin(5000000) ), get_time(T1), T is round((T1 - T0) * 1000).
eight(Ts, S) :- findall(I, between(1, 8, I), Is), each(Is, Ts), sum_list(Ts, S).
each([], []).
each([_|Is], [T|Ts]) :- one(T), each(Is, Ts).
main :- eight(L1, S1), format("out: ~w all ~w ms~n", [L1, S1]), async_run(eight(_, _), eight(L2, S2)), format("in:  ~w all ~w ms~n", [L2, S2]).
