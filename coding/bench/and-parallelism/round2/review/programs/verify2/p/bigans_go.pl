%% the base alone: a task a turn whose answer is a list of 50 000 integers, awaited and dropped
turns(0) :- !.
turns(K) :- go(numlist(1, 50000, _), F), await(F, numlist(_, _, L)), last(L, 50000), K1 is K - 1, turns(K1).
main :- current_prolog_flag(argv, [_, Ks|_]), atom_number(Ks, K), async_run(turns(K)), format("done~n").
