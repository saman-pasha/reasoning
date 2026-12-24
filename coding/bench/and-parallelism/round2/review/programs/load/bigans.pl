:- use_module(library(andpar)).
% K conjunctions one after the other, the answer of each B a list of 50 000 integers, used and dropped
loop(0) :- !.
loop(K) :- ( X = 1 & numlist(1, 50000, L) ), X = 1, last(L, 50000), K1 is K - 1, loop(K1).
main :- current_prolog_flag(argv, [_, Where, Ks|_]), atom_number(Ks, K), get_time(T0), ( Where == in -> async_run(loop(K)) ; loop(K) ), get_time(T1), T is (T1 - T0) * 1000 / K,
   format("~w ~w: done, ~2f ms each~n", [Where, K, T]).
