:- use_module(library(andpar)).
% 3000 conjunctions one after the other, each of two goals of about a millisecond
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
loop(0) :- !.
loop(K) :- ( spin(33000) & spin(33000) ), K1 is K - 1, loop(K1).
t(Name, G) :- get_time(T0), call(G), get_time(T1), T is (T1 - T0) * 1000, format("~w: ~0f ms~n", [Name, T]), flush_output.
part(K) :- t(first(K), loop(K)), t(next(K), loop(K)), t(next(K), loop(K)).
main :- t(in, async_run(part(1000))), t(out, loop(3000)).
