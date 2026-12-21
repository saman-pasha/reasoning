main :- forall(between(1, 4, I), ( secs(fib(29, _), S), format("fib(29) run ~w: ~ws~n", [I, S]) )).
fib(0, 0).
fib(1, 1).
fib(N, F) :- N > 1, N1 is N-1, N2 is N-2, fib(N1, F1), fib(N2, F2), F is F1+F2.

secs(G, S) :- get_time(T0), call(G), get_time(T1), S is round((T1-T0)*1000)/1000.

same(Name, Par, Seq, T) :-
    findall(T, Seq, L1),
    catch(findall(T, Par, L2), E, L2 = raised(E)),
    ( L1 == L2 -> R = same ; R = differ(L1, L2) ),
    format("~w: ~w~n", [Name, R]).
