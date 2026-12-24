:- use_module(library(andpar)).
:- dynamic(item/1).
:- dynamic(log/1).

res(G, T, R) :- catch(( findall(T, G, R0), R = R0 ), E, (R = threw(E))).

%% the same program text with the comma and with &
a1(',', X) :- C = c(0), ( nb_setarg(1, C, 5), true ), arg(1, C, X).
a1('&', X) :- C = c(0), ( nb_setarg(1, C, 5) & true ), arg(1, C, X).
a2(',', X) :- C = c(0), ( true, nb_setarg(1, C, 5) ), arg(1, C, X).
a2('&', X) :- C = c(0), ( true & nb_setarg(1, C, 5) ), arg(1, C, X).
a3(',', X) :- C = c(0), ( setarg(1, C, 5), true ), arg(1, C, X).
a3('&', X) :- C = c(0), ( setarg(1, C, 5) & true ), arg(1, C, X).
a4(',', X) :- C = c(0), ( bump(C), bump(C) ), arg(1, C, X).
a4('&', X) :- C = c(0), ( bump(C) & bump(C) ), arg(1, C, X).
bump(C) :- arg(1, C, N0), N is N0 + 1, nb_setarg(1, C, N).
%% a counting accumulator in a side only, its own term: must be fine
own(N) :- C = c(0), ( member(_, [a,b,c]), arg(1, C, N0), N1 is N0+1, nb_setarg(1, C, N1), fail ; arg(1, C, N) ).
a5(',', X-Y) :- own(X), own(Y).
a5('&', X-Y) :- own(X) & own(Y).
%% nb_setval/b_setval
a6(',', X) :- nb_setval(k, 0), ( nb_setval(k, 1), true ), nb_getval(k, X).
a6('&', X) :- nb_setval(k, 0), ( nb_setval(k, 1) & true ), nb_getval(k, X).
%% b_setval made in a side, read after
a7(',', X) :- nb_setval(kk, 0), ( b_setval(kk, 1), true ), b_getval(kk, X).
a7('&', X) :- nb_setval(kk, 0), ( b_setval(kk, 1) & true ), b_getval(kk, X).
%% retract as the generator
a8(',', X-Y) :- retractall(item(_)), forall(member(I, [1,2,3]), assertz(item(I))), ( retract(item(X)), member(Y, [u]) ).
a8('&', X-Y) :- retractall(item(_)), forall(member(I, [1,2,3]), assertz(item(I))), ( retract(item(X)) & member(Y, [u]) ).

main :-
    forall(member(P, [a1, a2, a3, a4, a5, a6, a7, a8]),
           ( G1 =.. [P, ',', X1], res(G1, X1, R1),
             G2 =.. [P, '&', X2], res(G2, X2, R2),
             ( R1 == R2 -> V = same ; V = 'DIFFER' ),
             format("~w: comma ~q  and ~q  ~w~n", [P, R1, R2, V]) )).
