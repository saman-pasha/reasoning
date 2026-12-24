%% the base alone, by go/2 and await/2: a changed term, a cyclic ball, a deep answer, a b_setval/2 value, a halt beside a failing caller
bump(C) :- arg(1, C, N0), N is N0 + 1, nb_setarg(1, C, N).
peano(0, z) :- !.
peano(N, s(T)) :- M is N - 1, peano(M, T).
spin(0) :- !.
spin(N) :- N1 is N - 1, spin(N1).
main :- current_prolog_flag(argv, [_, W|_]), async_run(t(W)).
t(setarg) :- C = count(0), go(bump(C), F), ( await(F, bump(C)) -> R = C ; R = await_failed(C) ), format("setarg in a task: ~w~n", [R]).
t(ball) :- go(( Y = f(Y), throw(my(Y)) ), F), ( catch(catch(await(F), my(_), ( format("my(_) caught~n", []) )), O, ( write_term(O, [max_depth(6)]), nl )) -> true ; true ).
t(deep) :- go(peano(20000, _), F), catch(( await(F, peano(_, T)), T = s(_), R = ok ), error(E, _), R = E), format("a deep answer: ~w~n", [R]).
t(bset) :- b_setval(v, 10), go(( nb_current(v, X) -> true ; X = none ), F), await(F, G), format("b_setval in a task: ~w~n", [G]).
t(halt) :- ( go(halt(6), _), spin(3000000), fail ; format("went on~n", []) ).
