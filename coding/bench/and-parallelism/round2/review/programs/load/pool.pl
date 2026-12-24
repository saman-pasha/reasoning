:- use_module(library(andpar)).
% a pool of T tasks over two of the program's channels; each job is computed with `&' inside a findall/3; the main collects inside a findall/3
fib(N, F) :- N < 2, !, F = N.
fib(N, F) :- A is N - 1, B is N - 2, fib(A, X), fib(B, Y), F is X + Y.
worker(In, Out) :- ( channel_recv(In, J) -> findall(S, ( ( fib(J, X) & fib(J, Y) ), S is X + Y ), [R]), channel_send(Out, J-R), worker(In, Out) ; true ).
feeder(In, N) :- forall(between(1, N, I), ( J is 5 + I mod 10, channel_send(In, J) )), channel_close(In).
run(T, N, Rs) :- channel(2, In), channel(2, Out), findall(F, ( between(1, T, _), go(worker(In, Out), F) ), Fs), go(feeder(In, N), G),
   findall(J-R, ( between(1, N, _), channel_recv(Out, J-R) ), Rs), await(G), await_all(Fs).
check(N, Rs, V) :- length(Rs, L), ( L =:= N, \+ ( member(J-R, Rs), fib(J, F), R =\= 2 * F ) -> V = right ; V = wrong(L) ).
main :- forall(member(T-N, [1-20, 4-60, 9-200]), ( get_time(T0), ( catch(async_run(run(T, N, _), run(_, _, Rs)), E, true) -> ( nonvar(E) -> V = E ; check(N, Rs, V) ) ; V = failed ), get_time(T1), M is round((T1 - T0) * 1000),
   format("~w tasks, ~w jobs: ~q ~w ms~n", [T, N, V, M]), flush_output )).
