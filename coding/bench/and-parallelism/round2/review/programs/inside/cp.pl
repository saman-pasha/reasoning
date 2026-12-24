%% the pairs of a list with itself, summed by a failure-driven loop
:- use_module(library(andpar)).
main :- current_prolog_flag(argv, Av), last(Av, A), atom_number(A, N), async_run(walk(N)).
walk(N) :- numlist(1, N, L), get_time(T0),
    St = s(0), ( catch(( member(X, L) & member(Y, L) ), error(E, _), ( print(raised(E)), nl, fail )), arg(1, St, S0), S1 is S0 + X * Y, nb_setarg(1, St, S1), fail ; true ),
    arg(1, St, S), get_time(T1), D is round((T1 - T0) * 1000), print(N-S), write(' ms '), write(D), nl.
