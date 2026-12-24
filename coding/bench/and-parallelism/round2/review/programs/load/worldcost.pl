% no library(andpar): what one async_run(true) costs, the first two worlds of the process and 1000 after them
one(Us) :- get_time(T0), async_run(true), get_time(T1), Us is (T1 - T0) * 1.0e6.
loop(0) :- !.
loop(N) :- async_run(true), N1 is N - 1, loop(N1).
main :- one(A), one(B), get_time(T0), loop(1000), get_time(T1), C is (T1 - T0) * 1000, format("first ~0f, second ~0f, then ~1f us each~n", [A, B, C]).
