%% no library(andpar) here: what a green world costs a program that uses async alone
main :- between(1, 4, R), N = 1000, get_time(T0), forall(between(1, N, _), async_run(true)), get_time(T1),
    D is (T1 - T0) * 1000000 / N, format("round ~w: async_run(true) ~1f us each~n", [R, D]), R >= 4.
