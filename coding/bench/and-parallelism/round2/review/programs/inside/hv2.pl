:- use_module(library(andpar)).
busy(0) :- !.
busy(N) :- M is N - 1, busy(M).
work1(X) :- flag(runs, R, R + 1), get_time(T0), busy(6000000), get_time(T1), D is round((T1 - T0) * 1000), print(piece(D)), write(' '), ( X = 1 ; fail ).
ms(L, G) :- flag(runs, _, 0), get_time(T0), ( G -> true ; true ), get_time(T1), D is round((T1 - T0) * 1000), flag(runs, R, R), print(L), write(' ms '), write(D), write(' runs '), write(R), nl, flush_output.
main :-
   ms(comma, async_run(findall(Y, ( true, work1(Y) ), _))),
   ms(and, async_run(findall(Y, ( true & work1(Y) ), _))),
   ms(comma, async_run(findall(Y, ( true, work1(Y) ), _))),
   ms(and, async_run(findall(Y, ( true & work1(Y) ), _))).
