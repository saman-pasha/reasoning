:- use_module(library(andpar)).
main :-
    same(answers, par((member(X,[1,2,3]), member(Y,[a,b]))), (member(X,[1,2,3]), member(Y,[a,b])), X-Y),
    same(shared, par((member(X,[1,2]), Y = X)), (member(X,[1,2]), Y = X), X-Y),
    same(fails, par((member(X,[1]), fail)), (member(X,[1]), fail), X),
    ( catch(par((fail, throw(x))), E, (format("fail-then-error: raised ~w~n", [E]), fail)) -> true ; format("fail-then-error: failed~n") ),
    ( catch(par((true, _ is foo + 1, throw(x))), E2, true) -> format("first error: ~q~n", [E2]) ; true ),
    secs((fib(23, A1), fib(23, B1), fib(23, C1), fib(23, D1)), S1),
    secs(par((fib(23, A2), fib(23, B2), fib(23, C2), fib(23, D2))), S2),
    ( [A1,B1,C1,D1] == [A2,B2,C2,D2] -> Ok = same ; Ok = differ ),
    format("4 x fib(23): in order ~ws, par ~ws, answers ~w~n", [S1, S2, Ok]).
fib(0, 0).
fib(1, 1).
fib(N, F) :- N > 1, N1 is N-1, N2 is N-2, fib(N1, F1), fib(N2, F2), F is F1+F2.

secs(G, S) :- get_time(T0), call(G), get_time(T1), S is round((T1-T0)*1000)/1000.

same(Name, Par, Seq, T) :-
    findall(T, Seq, L1),
    catch(findall(T, Par, L2), E, L2 = raised(E)),
    ( L1 == L2 -> R = same ; R = differ(L1, L2) ),
    format("~w: ~w~n", [Name, R]).
