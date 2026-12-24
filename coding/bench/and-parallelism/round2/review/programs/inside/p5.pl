%% a counter term written inside B itself
:- use_module(library(andpar)).
:- include('h.pl').
main :- run_all.
p(1). p(2). p(3).
t(i1, N, (true & (S = c(0), (member(_, [a,b,c]), arg(1,S,N0), N1 is N0+1, nb_setarg(1,S,N1), fail ; arg(1,S,N))))).
t(i2, X, (true & (S = s(0), nb_setarg(1, S, 5), arg(1, S, X)))).
t(i3, X, (true & (S = s(0), setarg(1, S, 5), arg(1, S, X)))).
t(i4, X-Y, (p(X) & (S = s(0), nb_setarg(1, S, 5), arg(1, S, Y)))).
t(i5, X, (true & (S = s(a), member(X, [1,2,3]), setarg(1, S, X)))).
t(i6, N, ((S = c(0), (member(_, [a,b,c]), arg(1,S,N0), N1 is N0+1, nb_setarg(1,S,N1), fail ; arg(1,S,N))) & true)).
t(i7, L, (findall(X-N, (p(X) & (S = c(0), (member(_, [a,b,c]), arg(1,S,N0), N1 is N0+1, nb_setarg(1,S,N1), fail ; arg(1,S,N)))), L))).
%% the same through a predicate: the literal is the predicate's own
cnt(N) :- S = c(0), (member(_, [a,b,c]), arg(1,S,N0), N1 is N0+1, nb_setarg(1,S,N1), fail ; arg(1,S,N)).
t(i8, N, (true & cnt(N))).
t(i9, N, (true & aggregate_all(count, member(_, [a,b,c]), N))).
t(i10, N, (true & aggregate_all(max(X), member(X, [1,9,3]), N))).
t(i11, N-L, (aggregate_all(count, p(_), N) & findall(Y, limit(2, p(Y)), L))).
limit(N, G) :- S = l(0), call(G), arg(1, S, C0), C is C0 + 1, nb_setarg(1, S, C), ( C >= N -> ! ; true ).
