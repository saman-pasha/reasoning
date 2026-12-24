:- use_module(library(andpar)).
% two goals that each hold a list of N integers; the best of five
ms(G, B) :- findall(T, ( between(1, 5, _), get_time(T0), ( call(G) -> true ; throw(failed) ), get_time(T1), T is (T1 - T0) * 1000 ), Ts), min_list(Ts, B).
two(L1, L2) :- sum_list(L1, S1) & sum_list(L2, S2), S1 =:= S2.
after(L) :- amps(1023), ms(two(L, L), T), nb_setval(t, T).
amps(0) :- !.
amps(K) :- ( true & true ), K1 is K - 1, amps(K1).
in(L) :- ms(two(L, L), T), nb_setval(t, T).
main :- forall(member(N, [100, 10000, 100000]), ( numlist(1, N, L), ms(two(L, L), T1), async_run(in(L)), nb_getval(t, T2), async_run(after(L)), nb_getval(t, T3),
    format("~w integers: out ~2f ms, in ~2f ms, in a world out of tasks ~2f ms~n", [N, T1, T2, T3]), flush_output )).
