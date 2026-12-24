%% B walks a list the caller holds, one answer an element
:- use_module(library(andpar)).
main :- current_prolog_flag(argv, Av), last(Av, A), ( atom(A) -> atom_number(A, N) ; N = A ), async_run(walk(N)).
walk(N) :- numlist(1, N, L), get_time(T0),
    St = s(0), ( ( X = 1 & member(Y, L) ), arg(1, St, S0), S1 is S0 + X * Y, nb_setarg(1, St, S1), fail ; true ),
    arg(1, St, S), get_time(T1), D is round((T1 - T0) * 1000), print(N-S), write(' ms '), write(D), nl.
