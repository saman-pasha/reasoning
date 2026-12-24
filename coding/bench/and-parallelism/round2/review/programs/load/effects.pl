:- use_module(library(andpar)).
:- dynamic(t/1).
note(X) :- assertz(t(X)).
seen(L) :- findall(X, t(X), L).
clr :- retractall(t(_)).
% every answer is asked for; how often was each goal begun
c(b_two_answers, ( note(a), true ) & ( note(b), member(_, [1, 2]) )).
c(a_two_answers, ( note(a), member(_, [1, 2]) ) & ( note(b), true )).
c(a_three_b_three, ( note(a), member(_, [1, 2, 3]) ) & ( note(b), member(_, [1, 2, 3]) )).
c(b_leaves_choice, ( note(a), true ) & ( note(b) ; fail )).
c(b_string, ( note(a), true ) & ( note(b), atom_string(abc, _) )).
c(a_string, ( note(a), atom_string(abc, _) ) & ( note(b), true )).
c(b_cyclic, ( note(a), true ) & ( note(b), X = f(X) )).
c(b_throws_string, catch(( note(a), true ) & ( note(b), atom_string(abc, S), throw(S) ), _, true)).
c(a_throws_string, catch(( note(a), atom_string(abc, S), throw(S) ) & ( note(b), true ), _, true)).
all(G) :- ( call(G), fail ; true ).
main :- forall(c(N, G), ( clr, all(G), seen(L1), clr, async_run(all(G)), seen(L2), format("~w: out ~w in ~w~n", [N, L1, L2]) )), clr.
