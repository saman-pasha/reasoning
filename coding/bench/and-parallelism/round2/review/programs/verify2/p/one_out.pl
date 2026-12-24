%% one.pl outside a world, the string in B's and in A's answer
:- use_module(library(andpar)).
:- dynamic(job/1).
take(S) :- retract(job(J)), atom_string(J, S).
t(W, G, X) :- retractall(job(_)), assertz(job(report)), ( G -> R = took(X) ; R = nothing_taken ), findall(J, job(J), L), format("~w: ~w left ~w~n", [W, R, L]).
main :- t('outside, B', ( X1 = 1 & take(S1) ), X1-S1), t('outside, A', ( take(S2) & X2 = 1 ), S2-X2).
