:- use_module(library(andpar)).
:- dynamic(t/1).
nat(0).
nat(N) :- nat(M), N is M + 1.
ms(T0, T) :- get_time(T1), T is round((T1 - T0) * 1000).
% after a conjunction whose A failed at once and whose B is one long (or endless) findall/3: when is the program's next write made
long(3000000).
go1(T1, T2) :- ( fail & true -> true ; true ), ( true & true ), get_time(T0), ( fail & ( long(N), findall(X, between(1, N, X), _) ) -> true ; true ), ms(T0, T1), assertz(t(1)), ms(T0, T2).
go2 :- ( fail & true -> true ; true ), ( true & true ), ( fail & findall(X, nat(X), _) -> true ; true ), write('the conjunction has failed'), nl, flush_output, sleep(0.2), assertz(t(2)), write('written'), nl, flush_output.
main :- current_prolog_flag(argv, [_, W|_]), ( W == long -> async_run(go1(_, _), go1(A, B)), format("the conjunction failed after ~w ms, the next assertz/1 was made after ~w ms~n", [A, B]) ; async_run(go2), write('the world has ended'), nl ).
