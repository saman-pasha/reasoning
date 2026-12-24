:- use_module(library(andpar)).
% an A with another answer beside a B without end, cut at B's N-th answer
upto(N, X) :- ( member(_, [1, 2]) & between(1, inf, X) ), X >= N, !.
upto1(N, X) :- ( true & between(1, inf, X) ), X >= N, !.
t(Name, G, V, W) :- get_time(T0), catch(( G -> R0 = yes ; R0 = no ), E, R0 = E), get_time(T1), T is (T1 - T0) * 1000,
    ( R0 == yes, V == W -> R = right ; R = wrong(R0, V) ), format("~w: ~q ~0f ms~n", [Name, R, T]), flush_output.
main :- current_prolog_flag(argv, [_, P, Ns|_]), atom_number(Ns, N), G =.. [P, N, _], G1 =.. [P, _, X], t(P-N, async_run(G, G1), X, N).
