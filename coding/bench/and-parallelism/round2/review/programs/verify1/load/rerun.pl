:- use_module(library(andpar)).
:- dynamic(q/1).
% a B that takes something from the world and has a second answer
fill :- retractall(q(_)), assertz(q(1)), assertz(q(2)), assertz(q(3)), assertz(q(4)).
c(b_retracts, ( fill, findall(X, ( true & retract(q(X)) ), L) ), L).
c(b_receives, ( channel(2, C), channel_send(C, m1), channel_send(C, m2), findall(Y, ( true & ( channel_recv(C, M), member(Y, [M-1, M-2]) ) ), L) ), L).
c(b_receives_one, ( channel(2, C), channel_send(C, m1), findall(Y, ( true & ( channel_recv(C, M), member(Y, [M-1, M-2]) ) ), L) ), L).
c(b_counts, ( nb_setval(n, 0), findall(Y, ( true & ( nb_getval(n, N0), N is N0 + 1, nb_setval(n, N), member(Y, [N-a, N-b]) ) ), L) ), L).
c(b_random, ( set_random(seed(7)), findall(Y, ( true & ( R is random(1000000), member(Y, [R, R]) ) ), [Y1, Y2]), ( Y1 =:= Y2 -> L = same ; L = differ ) ), L).
main :- forall(c(N, G, L), ( catch(( async_run(run(G, L, _), run(_, _, R)) -> true ; R = failed ), error(E, _), R = E), format("~w: ~q~n", [N, R]), flush_output )),
   forall(( member(N, [b_retracts, b_counts, b_random]), c(N, G, L) ), ( catch(( G -> R = L ; R = failed ), error(E, _), R = E), format("outside, ~w: ~q~n", [N, R]) )).
run(G, L, L) :- call(G).
