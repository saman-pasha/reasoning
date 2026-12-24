%% B fails at once while A is still at work before its first answer
:- use_module(library(andpar)).
busy(0) :- !.
busy(N) :- M is N - 1, busy(M).
ms(L, G) :- get_time(T0), ( G -> R = yes ; R = no ), get_time(T1), D is round((T1 - T0) * 10) / 10, print(L-R), write(' s '), write(D), nl, flush_output.
main :- async_run(( ms(a_alone, busy(30000000)), ms(a_and_fail, ( busy(30000000) & fail )), ms(fail_and_a, ( fail & busy(30000000) )), ms(a_and_throw, catch(( busy(30000000) & throw(x) ), x, fail)) )).
