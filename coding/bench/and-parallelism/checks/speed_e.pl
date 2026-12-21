:- use_module(library(andpar)).
main :- forall(between(1, 3, _), ( secs((fib(29, A1), fib(29, B1), fib(29, C1), fib(29, D1)), S1), secs(par((fib(29, A2), fib(29, B2), fib(29, C2), fib(29, D2))), S2), ( [A1,B1,C1,D1] == [A2,B2,C2,D2] -> Ok = same ; Ok = differ ), R is round(S1/S2*100)/100, format("4 x fib(29): in order ~ws, parallel ~ws, x~w, answers ~w~n", [S1, S2, R, Ok]) )).
fib(0, 0).
fib(1, 1).
fib(N, F) :- N > 1, N1 is N-1, N2 is N-2, fib(N1, F1), fib(N2, F2), F is F1+F2.

secs(G, S) :- get_time(T0), call(G), get_time(T1), S is round((T1-T0)*1000)/1000.

same(Name, Par, Seq, T) :-
    findall(T, Seq, L1),
    catch(findall(T, Par, L2), E, L2 = raised(E)),
    ( L1 == L2 -> R = same ; R = differ(L1, L2) ),
    format("~w: ~w~n", [Name, R]).
