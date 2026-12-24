%% A is a test that fails, B is a search that is long only where the test fails; all inside findall/3 of the caller
:- use_module(library(andpar)).
ok(N) :- N < 25.
steps(0, 0) :- !.
steps(N, S) :- M is N - 1, steps(M, S0), S is S0 + 1.
cost(N, S) :- ( N < 25 -> K = 10 ; K = 3000000 ), findall(X, ( between(1, 3, _), steps(K, X) ), L), length(L, S).
main :- get_time(T0), async_run(all(_), all(R)), get_time(T1), D is round((T1 - T0) * 10) / 10, print(R), ( D > 0.5 -> write(' after '), write(D), write(' s') ; true ), nl.
all(R) :- findall(N-S, ( member(N, [1, 30, 2, 40, 3, 50, 4]), ( ok(N) & cost(N, S) ) ), R).
