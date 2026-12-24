%% & beside the program's own tasks and channels
:- use_module(library(andpar)).
:- include('<scratch>/blind/w/inside/h.pl').
main :- run_all.
p(1). p(2). p(3).
sq(X, Y) :- Y is X * X.
await_list([], []).
await_list([F|Fs], [X|Xs]) :- await(F, sq(_, X)), await_list(Fs, Xs).
q(a). q(b).
prod(C, 0) :- !, channel_close(C).
prod(C, N) :- channel_send(C, N), M is N - 1, prod(C, M).
cons(C, S0, S) :- ( channel_recv(C, X) -> S1 is S0 + X, cons(C, S1, S) ; S = S0 ).
pipe(C, D) :- ( channel_recv(C, X) -> Y is X * 2, channel_send(D, Y), pipe(C, D) ; channel_close(D) ).
t(g1, X-Y, (go((p(_) & q(_)), F), await(F, (p(X) & q(Y))))).
t(g2, L, (findall(X-Y, (go((p(_) & q(_)), F), await(F, (p(X) & q(Y)))), L))).
t(g3, S, (channel(C), (prod(C, 50) & cons(C, 0, S)))).
t(g4, S, (channel(C), (cons(C, 0, S) & prod(C, 50)))).
t(g5, S, (channel(3, C), channel(D), (prod(C, 20) & pipe(C, D) & cons(D, 0, S)))).
t(g6, S, (channel(C), channel(3, D), ((prod(C, 20) & pipe(C, D)) & cons(D, 0, S)))).
t(g7, L, (channel(C), findall(S, (cons(C, 0, S) & prod(C, 9)), L))).
t(g8, X, (findall(F, (member(K, [1,2,3,4]), go(sq(K, _), F)), Fs), (await_list(Fs, X) & true))).
t(g9, X, (findall(F, (member(K, [1,2,3,4]), go(sq(K, _), F)), Fs), (true & await_list(Fs, X)))).
t(g10, X-Y, (go(sq(3, _), F), (await(F, sq(_, X)) & await(F, sq(_, Y))))).
t(g11, X, (channel(C), (yield, yield, channel_send(C, 1)) & channel_recv(C, X))).
t(g12, X, (channel(C), go(channel_send(C, m)), (channel_recv(C, X) & true))).
t(g13, X, (channel(C), go(channel_send(C, m)), (true & channel_recv(C, X)))).
t(g14, X, (channel(1, C), channel_send(C, 1), (true & (channel_recv(C, X) ; X = none)))).
t(g15, R, (go(throw(ouch), F), catch(true & await(F, _), R, true))).
t(g16, R, (go(fail, F), (true & await(F, _) -> R = yes ; R = no))).
t(g17, W, (async_workers(W0), (true & async_workers(W1)), (W0 == W1 -> W = same ; W = W0/W1))).
