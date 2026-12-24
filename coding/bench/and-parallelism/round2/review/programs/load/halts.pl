:- use_module(library(andpar)).
c(b_halts, ( true & halt(3) )).
c(a_halts, ( halt(4) & true )).
c(b_halts_a_fails, ( fail & halt(5) )).
c(a_fails_late_b_halts, ( ( spin(3000000), fail ) & halt(6) )).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- current_prolog_flag(argv, [_, Wh, N|_]), c(N, G), ( Wh == in -> ( async_run(G) -> R = yes ; R = no ) ; ( call(G) -> R = yes ; R = no ) ), format("~w ~w: went on, ~w~n", [Wh, N, R]).
