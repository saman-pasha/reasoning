:- use_module(library(andpar)).
% B has failed long before A has an answer
loop :- loop.
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
c(a_takes_long, ( spin(30000000) & fail )).
c(a_has_no_answer, ( loop & fail )).
c(a_searches, ( ( between(1, 30000000, X), X < 0 ) & fail )).
main :- current_prolog_flag(argv, [_, Wh, N|_]), c(N, G), get_time(T0), ( Wh == in -> ( async_run(G) -> R = yes ; R = no ) ; ( call(G) -> R = yes ; R = no ) ), get_time(T1), T is round((T1 - T0) * 1000), format("~w ~w: ~w after ~w ms~n", [Wh, N, R, T]).
