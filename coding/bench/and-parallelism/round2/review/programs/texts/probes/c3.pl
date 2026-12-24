%% "B fails: A & B fails at once" (Q's header); P's: "seen when A has its first answer: a running A is not interrupted"
:- use_module(library(andpar)).
busy(S) :- get_time(T0), T1 is T0 + S, wait_till(T1).
wait_till(T1) :- get_time(T), ( T >= T1 -> true ; wait_till(T1) ).
t(G, R-S) :- get_time(T0), ( call(G) -> R = yes ; R = no ), get_time(T1), S is round((T1 - T0) * 10) / 10.
main :-
    async_run(t(busy(1.0) & fail, _), t(_, R1)), print(b_fails_while_a_is_busy_for_1_s(R1)), nl,
    async_run(t(( busy(1.0), fail ) & busy(0.1), _), t(_, R2)), print(a_fails_after_1_s(R2)), nl.
