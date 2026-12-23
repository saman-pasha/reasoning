%% coding/repo/toy -- the reader of the small translator: its words and its one unit

toy_unit(Words, unit(Out)) :- toy_refuses(Words), toy_names(Words, Out).

%% the first fault: a typedef of an unnamed struct. A throw is refused too, with its word's name
toy_refuses(Ts) :- ( append(_, [w(_, throw, _), w(_, T, word)|_], Ts) -> atom_concat('a throw is not known: ', T, M), throw(toy(M)) ; true ), ( append(_, [w(_, typedef, key), w(_, struct, key), w(_, '{', _)|_], Ts) -> throw(toy('a typedef of an unnamed struct is not known')) ; true ).

%% the second: n::t is the t that was declared with a number before it
toy_names([], []).
toy_names([w(_, _, word), w(_, ':', sign), w(_, ':', sign), w(L, T, word)|Ts], [w(L, T, word)|Us]) :- nb_getval('$toy_own', T1), T1 == T, !, toy_names(Ts, Us).
toy_names([w(L, int, key), w(L1, T, word), w(L2, '=', sign)|Ts], [w(L, int, key), w(L1, T, word), w(L2, '=', sign)|Us]) :- !, nb_setval('$toy_own', T), toy_names(Ts, Us).
toy_names([T|Ts], [T|Us]) :- toy_names(Ts, Us).

%% ---- the words: w(Line, Word, Kind) ---------------------------------------

toy_words([], _, []).
toy_words([0'\n|Cs], L, Ts) :- !, L1 is L + 1, toy_words(Cs, L1, Ts).
toy_words([C|Cs], L, Ts) :- C =< 32, !, toy_words(Cs, L, Ts).
toy_words([0'#|Cs], L, [w(L, D, dir)|Ts]) :- !, ( append(A, [0'\n|R], Cs) -> true ; A = Cs, R = [] ), atom_codes(D, [0'#|A]), L1 is L + 1, toy_words(R, L1, Ts).
toy_words([0'"|Cs], L, [w(L, S, text)|Ts]) :- !, append(A, [0'"|R], Cs), \+ last(A, 0'\\), !, append([0'"|A], [0'"], B), atom_codes(S, B), toy_words(R, L, Ts).
toy_words([C|Cs], L, [w(L, W, K)|Ts]) :- toy_letter(C), !, toy_more(Cs, D, R), atom_codes(W0, [C|D]),
    ( C >= 0'0, C =< 0'9 -> atom_number(W0, W), K = number ; W = W0, ( toy_key(W) -> K = key ; K = word ) ), toy_words(R, L, Ts).
toy_words([A, B|Cs], L, [w(L, W, sign)|Ts]) :- atom_codes(W, [A, B]), memberchk(W, ['->', '++', '--', '+=', '-=', '==', '!=', '<=', '>=', '&&', '||', '<<', '>>']), !, toy_words(Cs, L, Ts).
toy_words([C|Cs], L, [w(L, W, sign)|Ts]) :- atom_codes(W, [C]), toy_words(Cs, L, Ts).

toy_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C >= 0'0, C =< 0'9 ; C == 0'_ ), !.
toy_more([C|Cs], [C|D], R) :- toy_letter(C), !, toy_more(Cs, D, R).
toy_more(R, [], R).
toy_key(W) :- memberchk(W, [int, char, long, unsigned, void, const, extern, inline, static, struct, class, union, enum, typedef, using, namespace, return, if, else, for, while, break, sizeof, auto]).
