%% contexts: modules, captured output, cleanups, limits, streams
:- use_module(library(andpar)).
:- use_module(library(stream)).
:- use_module('<scratch>/blind/w/inside/mymod.pl').
:- include('<scratch>/blind/w/inside/h.pl').
:- dynamic(log/1).
main :- run_all.
p(1). p(2). p(3).
q(a). q(b).
note(X) :- assertz(log(X)).
logs(L) :- findall(X, retract(log(X)), L).
words('<scratch>/blind/w/inside/words.txt').
t(m1, X-Y, both(X, Y)).
t(m2, X-Y, mymod:both(X, Y)).
t(m3, X-Y, (mymod:colour(X) & mymod:hidden(Y))).
t(m4, X-Y, (mymod:(colour(X) & hidden(Y)))).
t(m5, X, (localb(T, Y), T =.. L, X = L-Y)).
t(w1, L, (with_output_to(atom(A), (write(a) & write(b))), atom_length(A, L))).
t(w2, A, (with_output_to(atom(A), (write(a) & true)))).
t(w3, A, (with_output_to(atom(A), (true & write(b))))).
t(w4, A, (true & with_output_to(atom(A), write(b)))).
t(w5, A, (format(atom(A), '~@', [(true & write(b))]))).
t(c1, X-G, (once((setup_call_cleanup(true, p(X), note(c)) & true)), logs(G))).
t(c2, X-D, (call_cleanup((p(X) & true), D = yes), X >= 3)).
t(c3, D, (call_cleanup((true & true), D = yes))).
t(c4, D, (call_cleanup((true & q(_)), D = yes))).
t(c5, D, (call_cleanup((true & (Y = 1 ; Y = 2)), D = yes), Y == 2)).
t(c6, D, (call_cleanup((X = 1 & (Y = 1 ; fail)), D = yes), X == Y)).
t(c7, D, (call_cleanup((true & member(_, [a])), D = yes))).
t(c8, D, (call_cleanup((member(_, [a]) & member(_, [a])), D = yes))).
t(c9, D, (call_cleanup((true & (member(Y, [a,b]), Y == b)), D = yes))).
t(l1, R-X, (call_with_inference_limit((p(X) & q(_)), 100000, R))).
t(l2, R, (call_with_inference_limit((spin(1000000) & true), 5000, R))).
t(l3, R, (call_with_depth_limit((p(_) & q(_)), 100, R0), (integer(R0) -> R = int ; R = R0))).
t(l4, R, (true & call_with_inference_limit(spin(1000000), 5000, R))).
t(l5, R, (true & call_with_depth_limit(spin(1000), 50, R))).
t(st1, L, (words(F), open(F, read, S), findall(T, (true & (repeat, read(S, T), (T == end_of_file -> !, fail ; true))), L), close(S))).
t(st2, L, (words(F), open(F, read, S), findall(T, ((repeat, read(S, T), (T == end_of_file -> !, fail ; true)) & true), L), close(S))).
t(st3, T-U, (words(F), open(F, read, S), (read(S, T) & true), read(S, U), close(S))).
t(st4, T-U, (words(F), open(F, read, S), (true & read(S, T)), read(S, U), close(S))).
t(ch1, L, (channel(10, C), channel_send(C, 1), channel_send(C, 2), channel_send(C, 3), channel_close(C), findall(X, (true & (repeat, (channel_recv(C, X) -> true ; !, fail))), L))).
t(ch2, X-Y, (channel(C), (channel_recv(C, X) & channel_send(C, hi)), Y = ok)).
t(ch3, X-Y, (channel(C), channel(D), ((channel_send(C, 1), channel_recv(D, X)) & (channel_recv(C, Y), channel_send(D, 2))))).
t(ch4, X, (go(p(X0), F), (true & await(F, p(X))), X0 = X0)).
t(ch5, X, (go(p(_), F), (await(F, p(X)) & true))).
t(ch6, X, ((go(p(_), F), await(F, p(X))) & true)).
t(ch7, X, (true & (go(p(_), F), await(F, p(X))))).
t(ar, X, (true & (async_run(p(_), p(X))))).
t(by1, X, (bagof(A-B, (p(A) & q(B)), X))).
t(by2, X, (setof(B, A^(p(A) & q(B)), X))).
t(by3, B-X, (bagof(A, (p(A) & q(B)), X))).
t(by4, X, (aggregate_all(count, (p(_) & q(_)), X))).
t(by5, X, (aggregate_all(bag(A), (p(A) & q(_)), X))).
t(by6, X, (findall(A-B, limit3((p(A) & q(B))), X))).

limit3(G) :- S = s(0), call(G), arg(1, S, N0), N is N0 + 1, nb_setarg(1, S, N), ( N >= 3 -> ! ; true ).
