:- use_module(library(andpar)).
% a producer whose work is a findall/3 over `&', and consumers that receive inside a
% findall/3 of their own: with the comma every one of them ends
fib(N, F) :- N < 2, !, F = N.
fib(N, F) :- A is N - 1, B is N - 2, fib(A, X), fib(B, Y), F is X + Y.
producer(C, X) :- findall(P-Q, ( go(fib(13, _), F9), fib(12, P), await(F9, fib(_, Q)) ), [R]), channel_send(C, R-X).
consumer(C, L) :- findall(X, channel_recv(C, X), L).
run(K, Ls) :- findall(I, between(1, K, I), Is), chans(Is, Cs), prods(Cs, Is, Ps), cons(Cs, Qs), await_all(Ps), waits(Qs, Ls).
chans([], []).
chans([_|Is], [C|Cs]) :- channel(1, C), chans(Is, Cs).
prods([], [], []).
prods([C|Cs], [I|Is], [P|Ps]) :- go(producer(C, I), P), prods(Cs, Is, Ps).
cons([], []).
cons([C|Cs], [Q|Qs]) :- go(consumer(C, _), Q), cons(Cs, Qs).
waits([], []).
waits([Q|Qs], [L|Ls]) :- await(Q, consumer(_, L)), waits(Qs, Ls).
main :- forall(member(K, [1, 2, 8, 30]), (
          catch(( async_run(run(K, _), run(_, Ls)) -> true ; Ls = failed ), E, true),
          ( nonvar(E) -> R = E ; findall([144-233-I], between(1, K, I), Ls) -> R = right ; R = wrong(Ls) ),
          format("~w pairs: ~q~n", [K, R]), flush_output )).
