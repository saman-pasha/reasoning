%% neither side has an effect; the program changes the predicate AFTER the
%% conjunction, as every update loop does
:- use_module(library(andpar)).
:- dynamic(item/1).
:- dynamic(ok/1).
ok(yes).

fill :- retractall(item(_)), forall(member(I, [1,2,3,4]), assertz(item(I))).
left(L) :- findall(X, item(X), L).

drain(',', L) :- fill, ( ( item(X), ok(_) ), retract(item(X)), fail ; true ), left(L).
drain('&', L) :- fill, ( ( item(X) & ok(_) ), retract(item(X)), fail ; true ), left(L).

drainb(',', L) :- fill, ( ( ok(_), item(X) ), retract(item(X)), fail ; true ), left(L).
drainb('&', L) :- fill, ( ( ok(_) & item(X) ), retract(item(X)), fail ; true ), left(L).

all(',', L) :- fill, forall(( item(X), ok(_) ), retract(item(X))), left(L).
all('&', L) :- fill, forall(( item(X) & ok(_) ), retract(item(X))), left(L).

grow(',', L) :- fill, ( ( item(X), ok(_) ), Y is X * 10, assertz(item(Y)), fail ; true ), left(L).
grow('&', L) :- fill, ( ( item(X) & ok(_) ), Y is X * 10, assertz(item(Y)), Y < 100000, fail ; true ), left(L).

front(',', L) :- fill, nb_setval(seen, []), ( ( item(X), ok(_) ), Y is X * 10, asserta(item(Y)), nb_getval(seen, S), nb_setval(seen, [X|S]), fail ; true ), nb_getval(seen, L0), reverse(L0, L).
front('&', L) :- fill, nb_setval(seen, []), ( ( item(X) & ok(_) ), Y is X * 10, asserta(item(Y)), nb_getval(seen, S), nb_setval(seen, [X|S]), fail ; true ), nb_getval(seen, L0), reverse(L0, L).

main :-
    forall(member(P, [drain, drainb, all, grow, front]),
           ( G1 =.. [P, ',', X1], call(G1), G2 =.. [P, '&', X2], call(G2),
             ( X1 == X2 -> V = same ; V = 'DIFFER' ),
             format("~w: comma ~q  and ~q  ~w~n", [P, X1, X2, V]) )).
