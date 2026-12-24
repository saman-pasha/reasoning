%% coding/repo/same_write.pl -- A RULE OF THE LANGUAGE WRITTEN AS A COMPILER'S CODE (2.102.0).
%%
%% same_rules.pl says as data which form of a C or C++ program is another
%% one of the same meaning. This file writes such rules as Prolog clauses
%% over a program's words in the form the compiler itself has them in: the
%% clauses of the rules, and of the code they need, no other. No model
%% writes any of it.
%%
%%   sw_code(+Rules, +Languages, +Rep, +Prefix, +Roots, -Clauses)
%%       Languages  all, or those the code is for: a rule of C and C++ is then one of C++ alone for [cpp]
%%       Rules    names of same_rules.pl, Name:I for the I-th of a rule's
%%                either/1 conditions, or all. They act when a program is asked for again after a refusal; one whose
%%                name ends in _first acts before the first parse, and again then where the rule is not among the others
%%       Rep      tok(F, Size, W, K, L, Kinds, Joins)-Lang: a word is a term F of
%%                Size arguments, the word argument W, its kind K, its line L;
%%                Kinds: [keyword-kw, name-id, mark-p]; Joins: ['::'-':']
%%                where the compiler has the mark as two
%%                Lang: a goal that holds for a C++ program, in the
%%                compiler's own words, for a rule of C++ alone; true
%%       Roots    what is called from outside: [pass/2] for a compiler
%%       Clauses  [c(Name/Arity, Clause, VariableNames), ...]
%%   sw_text(+Clauses, -Codes)       their text
%%   sw_why(+Rule, -Whys)            what each of its rules says
%%   sw_first(+Rule, +I, -Name)      the rule with its I-th condition, as one that acts first
%%   sw_fresh                        the file's rules alone, without those that a run has made
%%   sw_made(+Terms)                 rules, [t(Rule, Variables), ...], in place of what the data has under their names

%% ---- the data, read with its variables' names ---------------------------------------------

%% ('$sw_file': another file of rules, for a test)
sw_file(F) :- ( nb_current('$sw_file', F0), F0 \== none -> F = F0 ; absolute_file_name('coding/repo/same_rules.pl', F) ).

sw_data(Ts) :- nb_current('$sw_data', Ts), !.
sw_data(Ts) :- sw_file(F), open(F, read, S), sw_read(S, Ts), close(S), nb_setval('$sw_data', Ts).
%% the file's rules alone, without those that a run has made
sw_fresh :- sw_data(Ts0), nb_setval('$sw_data', none), sw_file(F), open(F, read, S), sw_read(S, Ts), close(S), nb_setval('$sw_data', Ts), sw_renamed(Ts0, Ts).
%% A name that has another rule than before: code that was made for the one before it is not this one's (same_prove.pl)
sw_renamed(Ts0, Ts) :- findall(N, ( member(t(same(N, _, _, _, _, _, _), _), Ts0) ), Ns0), sort(Ns0, Ns), forall(( member(N, Ns), sw_forms_of(N, Ts0, A), sw_forms_of(N, Ts, B), \+ A =@= B ), sw_renew(N)).
sw_forms_of(N, Ts, Fs) :- findall(X, ( member(t(X, _), Ts), X = same(N, _, _, _, _, _, _) ), Fs).
sw_generation(N, K) :- ( nb_current('$sw_gen', L), memberchk(N-K0, L) -> K = K0 ; K = 0 ).
sw_renew(N) :- sw_generation(N, K0), K is K0 + 1, ( nb_current('$sw_gen', L0) -> true ; L0 = [] ), findall(X, ( member(X, L0), X \= (N-_) ), L1), nb_setval('$sw_gen', [N-K|L1]).
sw_read(S, Ts) :- read_term(S, T, [variable_names(Vs)]), ( T == end_of_file -> Ts = [] ; Ts = [t(T, Vs)|R], sw_read(S, R) ).

sw_rule(Names, Langs, same(N, Ls, K, F, T, C, W), Vs) :-
    sw_data(Ts), member(t(same(N, Ls, K, F, T, C, W), Vs), Ts), ( Names == all -> true ; memberchk(N, Names) ), ( Langs == all -> true ; member(L, Langs), memberchk(L, Ls) -> true ).
sw_why(N, Ws) :- sw_data(Ts), findall(W, member(t(same(N, _, _, _, _, _, W), _), Ts), Ws).

%% ---- the code of the rules ---------------------------------------------------------------------

%% Names: all, or a list of Name or Name:I, the I-th of each either/1 in its conditions (the first without it)
sw_code(Names, Langs, Rep-Lang, Prefix, Roots, Cs) :-
    nb_setval('$sw_prefix', Prefix),
    findall(r(R, Vs, I), sw_picked(Names, Langs, R, Vs, I), Rs), Rs = [_|_],
    findall(c(PI, C, Vs1), ( member(r(R, Vs, I), Rs), sw_clause(R, I, Vs, PI, C0, Vs1), sw_for(R, Lang, C0, C) ), Rules),
    %% which rules act when, and the words without which none of them has a place
    findall(N, member(r(same(N, _, _, _, _, _, _), _, _), Rs), Ns0), sw_uniq(Ns0, [], Ns), findall(M-N, ( member(M, [first, all]), member(N, Ns), sw_acts(M, N, Ns) ), Acts), findall(c(x_rule/2, x_rule(M, N), []), member(M-N, Acts), When),
    findall(M-W, ( member(M-N, Acts), member(r(same(N, _, _, F, _, _, _), _, _), Rs), sw_word(F, W) ), Ws0), sort(Ws0, Ws), findall(c(x_key/2, x_key(M, W), []), member(M-W, Ws), Keys),
    findall(G, ( member(c(_, (_ :- B), _), Rules), sw_goal(B, G) ), Gs),
    append(Roots, Gs, Needs0), sw_needed(Needs0, [], Needs1), sw_data(Ts), sw_before(Needs1, Needs, Before),
    findall(c(XN/A, C1, Vs2), ( member(t(code(N/A, Cl), Vs2), Ts), memberchk(N/A, Needs), atom_concat(x_, N, XN), member(C0, Cl), ( N/A \== cpp/0 -> C1 = C0 ; Lang == true -> C1 = x_cpp ; C1 = (x_cpp :- Lang) ) ), Code),
    append([Code, Before, When, Rules, Keys], C2),
    %% a kind of rule that no rule here has
    findall(c(P, (H :- fail), []), ( member(H, [x_tail(_, _, _), x_inner(_, _, _, _), x_unit(_, _, _, _, _, _, _)]), functor(H, HN, HA), P = HN/HA, \+ memberchk(c(P, _, _), C2) ), None),
    append(C2, None, C3),
    findall(c(PI, C5, V5), ( member(c(PI, C4, V5), C3), sw_leaves(Rep, C4, C5) ), C6), sw_joined(Rep, C6, C7),
    findall(c(N3/A3, C9, V9), ( member(c(N2/A3, C8, V9), C7), sw_prefixed(Prefix, C8, C9), sw_with(Prefix, N2, N3) ), C10), sw_together(C10, Cs).

sw_picked(Names, Langs, R, Vs, I) :- sw_rule(all, Langs, R, Vs), R = same(N, _, _, _, _, _, _), ( Names == all -> I = 1 ; memberchk(N:I, Names) -> true ; memberchk(N, Names) -> I = 1 ).
sw_acts(M, N, Ns) :- ( atom_concat(N0, '_first', N) -> ( M == first -> true ; \+ memberchk(N0, Ns) ) ; M == all ).
sw_first(N, I, F) :-
    atom_concat(N, '_first', F), sw_data(Ts0), findall(T, ( member(T, Ts0), T \= t(same(F, _, _, _, _, _, _), _) ), Ts1),
    findall(t(same(F, Ls, K, Fr, To, Cs, W), Vs), ( member(t(same(N, Ls, K, Fr, To, Cs0, W), Vs), Ts1), sw_fixed(Cs0, I, Cs) ), New), append(New, Ts1, Ts), nb_setval('$sw_data', Ts), sw_renamed(Ts0, Ts).
sw_fixed([], _, []).
sw_fixed([C|Cs], I, [D|Ds]) :- ( C = either(Es) -> ( nth1(I, Es, D) -> true ; last(Es, D) ) ; D = C ), sw_fixed(Cs, I, Ds).
sw_made(Ms) :-
    findall(N, member(t(same(N, _, _, _, _, _, _), _), Ms), Ns), sw_data(Ts0), findall(T, ( member(T, Ts0), \+ ( T = t(same(N1, _, _, _, _, _, _), _), memberchk(N1, Ns) ) ), Ts1), append(Ms, Ts1, Ts), nb_setval('$sw_data', Ts), sw_renamed(Ts0, Ts).

%% a rule of one of the two languages asks which one the program is in: Lang holds in C++
sw_for(same(_, Ls, _, _, _, _, _), Lang, C0, C) :-
    (   ( Lang == true ; Ls = [_, _|_] ; C0 = (_ :- B0), B0 = (x_inner_at(_, _, _, _), _) ) -> C = C0
    ;   ( Ls == [cpp] -> G = Lang ; G = (\+ Lang) ), ( C0 = (H :- B) -> C = (H :- G, B) ; C = (C0 :- G) ) ).

%% each predicate's clauses together, in the order each was first met
sw_together([], []).
sw_together([c(PI, C, V)|Cs], [c(PI, C, V)|R]) :- sw_same(Cs, PI, Same0, Rest), sw_new(Same0, [C], Same), append(Same, R1, R), sw_together(Rest, R1).
%% ... and each once
sw_new([], _, []).
sw_new([c(PI, C, V)|Cs], Seen, R) :- ( member(D, Seen), D =@= C -> R = R1 ; R = [c(PI, C, V)|R1] ), sw_new(Cs, [C|Seen], R1).
sw_same([], _, [], []).
sw_same([c(P, C, V)|Cs], PI, Ss, Rs) :- ( P == PI -> Ss = [c(P, C, V)|S1], Rs = R1 ; Ss = S1, Rs = [c(P, C, V)|R1] ), sw_same(Cs, PI, S1, R1).

sw_word([F|Fs], W) :- ( atom(F) -> W = F ; F = o(_, Ws) -> member(W, Ws) ; F = r(_) -> W = '{' ; sw_word(Fs, W) ).

%% the predicates a body calls, x_ taken off
sw_goal(B, G) :- nonvar(B), ( ( B = (X, Y) ; B = (X ; Y) ; B = (X -> Y) ) -> ( sw_goal(X, G) ; sw_goal(Y, G) ) ; B = (\+ X) -> sw_goal(X, G) ; B = findall(_, X, _) -> sw_goal(X, G) ; ( B = with_output_to(_, X) ; B = catch(X, _, _) ; B = call_with_inference_limit(X, _, _) ; B = once(X) ) -> sw_goal(X, G) ; B = forall(X, Y) -> ( sw_goal(X, G) ; sw_goal(Y, G) ) ; functor(B, N, A), atom_concat(x_, M, N), G = M/A ).
sw_needed([], Seen, Seen).
sw_needed([P|Ps], Seen, Needs) :-
    (   memberchk(P, Seen) -> sw_needed(Ps, Seen, Needs)
    ;   sw_data(Ts), member(t(code(P, Cl), _), Ts) -> findall(G, ( member((_ :- B), Cl), sw_goal(B, G) ), Gs), append(Gs, Ps, Ps1), sw_needed(Ps1, [P|Seen], Needs)
    ;   sw_needed(Ps, Seen, Needs) ).

%% what the pass does first over the whole program: only what the code here asks for
sw_before(Needs0, Needs, [c(x_before/1, C, ['Ns' = Ns])]) :-
    sw_data(Ts), sw_befores(Needs0, Ts, Needs), findall(P, ( member(t(pass_first(P, Ws), _), Ts), member(W, Ws), memberchk(W, Needs) ), Ps0), sw_uniq(Ps0, [], Ps),
    findall(G, ( member(P, Ps), atom_concat(x_, P, XP), G =.. [XP, _] ), Gs), sw_over(Gs, Ns), ( Gs == [] -> C = x_before(_) ; sw_and(Gs, B), C = (x_before(Ns) :- B) ).
sw_over([], _).
sw_over([G|Gs], Ns) :- arg(1, G, Ns), sw_over(Gs, Ns).
sw_befores(Needs0, Ts, Needs) :-
    (   member(t(pass_first(P, Ws), _), Ts), \+ memberchk(P/1, Needs0), member(W, Ws), memberchk(W, Needs0) -> sw_needed([P/1], Needs0, Needs1), sw_befores(Needs1, Ts, Needs) ; Needs = Needs0 ).

%% ---- one rule as its clauses ----------------------------------------------------------------------------

%% S = st(Env, L, Seen): the names of the variables made here, an open list; the line of the rule's first word, which
%% every word it writes has; Seen is bound once that word is met
sw_clause(same(N, _, Kind, F, T, Conds, _), I, Vs, PI, C, Vs1) :-
    S = st(Env, L, Seen), memberchk('L' = L, Env), sw_from(F, S, L0, G0, []), sw_conds(Conds, I, G2),
    %% a pattern with no word of its own: what the rule writes has the line of what it takes
    ( var(Seen), sw_writes(Kind, T) -> append(G0, [x_first_line(L0, L)], G1) ; G1 = G0 ),
    (   Kind == tail -> sw_to(T, S, L1, G3, []), append([G1, G2, G3], Gs), sw_body(x_tail(N, L0, L1), Gs, C), PI = x_tail/3
    ;   Kind = inner(Us) -> (   sw_to(T, S, L1, G3, G4), sw_units_before(Us, S, Bs, G4, []), append([G1, G2, G3], Gs), sw_body(x_inner(N, L0, L1, Bs), Gs, C), PI = x_inner/4
                            ;   C = (x_unit(N, _, _, U, Us2, V, Us2) :- x_inner_at(N, U, U1, Bs1), append(Bs1, [U1], V)), memberchk('U' = U, Env), memberchk('Us' = Us2, Env), memberchk('V' = V, Env), memberchk('U1' = U1, Env), memberchk('Bs' = Bs1, Env), PI = x_unit/7 )
    ;   Kind = scope(Ks, Out, Us3, Us5) -> member(K, Ks), ( nonvar(Us5), Us5 = [U2|Us6] -> sw_to(T, S, L1, G3, G4), sw_to(U2, S, L2, G4, []), Us4 = [L2|Us6] ; Us4 = Us5, sw_to(T, S, L1, G3, []) ), append([G1, G2, G3], Gs), sw_body(x_unit(N, K, Out, L0, Us3, [L1], Us4), Gs, C), PI = x_unit/7
    ),
    sw_closed(Env, Vs9), append(Vs, Vs9, Vs1).
sw_writes(Kind, T) :- ( T = [r(_)] -> Kind = scope(_, _, _, Us), nonvar(Us), Us = [U|_], nonvar(U), U \= [r(_)] ; true ).
sw_closed(E, []) :- var(E), !.
sw_closed([X|E], [X|R]) :- sw_closed(E, R).
sw_body(H, [], H) :- !.
sw_body(H, Gs, (H :- B)) :- sw_and(Gs, B).
sw_and([G], G) :- !.
sw_and([G|Gs], (G, B)) :- sw_and(Gs, B).
sw_conds([], _, []).
sw_conds([\+ [C]|Cs], I, [\+ G|Gs]) :- !, sw_conds([C], I, [G]), sw_conds(Cs, I, Gs).
sw_conds([C|Cs], I, [G|Gs]) :- ( C = either(Es) -> ( nth1(I, Es, C1) -> true ; last(Es, C1) ) ; C1 = C ), ( memberchk(C1, [true, (_ = _), (_ \== _), member(_, _), memberchk(_, _)]) -> G = C1 ; C1 =.. [N|As], atom_concat(x_, N, M), G =.. [M|As] ), sw_conds(Cs, I, Gs).
sw_units_before([], _, [], G, G).
sw_units_before([U|Us], S, [V|Vs], G0, G) :- sw_to(U, S, V, G0, G1), sw_units_before(Us, S, Vs, G1, G).

%% From: the term of the list, and the goals that take it apart
sw_from([], _, [], G, G).
sw_from([r(X)], _, X, G, G) :- !.
sw_from([s(X)|Ps], S, L, [append(X, R, L)|G0], G) :- !, sw_var(S, 'Ns', L), sw_from(Ps, S, R, G0, G).
sw_from([e(X)|Ps], S, L, [x_element(L, X, R)|G0], G) :- !, sw_var(S, 'Ns', L), sw_from(Ps, S, R, G0, G).
sw_from([st(X)|Ps], S, L, [x_statement(L, X, R)|G0], G) :- !, sw_var(S, 'Ns', L), sw_from(Ps, S, R, G0, G).
sw_from([o(X, Ws)|Ps], S, [leaf(keyword, X, Ln)|R], [memberchk(X, Ws)|G0], G) :- !, sw_line(S, Ln), sw_from(Ps, S, R, G0, G).
sw_from([a(X, Ws)|Ps], S, [leaf(name, X, Ln)|R], [memberchk(X, Ws)|G0], G) :- !, sw_line(S, Ln), sw_from(Ps, S, R, G0, G).
sw_from([n(X)|Ps], S, [leaf(name, X, Ln)|R], G0, G) :- !, sw_line(S, Ln), sw_from(Ps, S, R, G0, G).
sw_from([x(X)|Ps], S, [X|R], G0, G) :- !, sw_from(Ps, S, R, G0, G).
sw_from([P|Ps], S, [g(leaf(mark, O, Ln), Is, leaf(mark, C, _))|R], G0, G) :- sw_group(P, O, C, Ps1), !, sw_line(S, Ln), sw_from(Ps1, S, Is, G0, G1), sw_from(Ps, S, R, G1, G).
sw_from([P|Ps], S, [X|R], [X = g(leaf(mark, O, _), _, _)|G0], G) :- sw_whole(P, X, O), !, sw_from(Ps, S, R, G0, G).
%% a word is itself whatever its kind is there: what is a keyword to one reader is a name to another
sw_from([W|Ps], S, [leaf(K, W, Ln)|R], G0, G) :- atom(W), ( sw_kind(W, keyword), \+ c_keyword_plain(W) -> true ; sw_kind(W, K) ), sw_line(S, Ln), sw_from(Ps, S, R, G0, G).

%% To: the term of the list, and the goals that make it
sw_to([], _, [], G, G).
sw_to([r(X)], _, X, G, G) :- !.
sw_to([P|Ps], S, L, G0, G) :- memberchk(P, [s(X), e(X), st(X)]), !, ( Ps == [] -> L = X, G0 = G ; sw_var(S, 'Ms', L), sw_to(Ps, S, R, G0, [append(X, R, L)|G]) ).
sw_to([o(X)|Ps], S, [leaf(keyword, X, Ln)|R], G0, G) :- !, S = st(_, Ln, _), sw_to(Ps, S, R, G0, G).
sw_to([n(X)|Ps], S, [leaf(name, X, Ln)|R], G0, G) :- !, S = st(_, Ln, _), sw_to(Ps, S, R, G0, G).
sw_to([f(X, P)|Ps], S, [leaf(name, X, Ln)|R], [x_fresh(P, X)|G0], G) :- !, S = st(_, Ln, _), sw_to(Ps, S, R, G0, G).
sw_to([x(X)|Ps], S, [X|R], G0, G) :- !, sw_to(Ps, S, R, G0, G).
sw_to([P|Ps], S, [g(leaf(mark, O, Ln), Is, leaf(mark, C, Ln))|R], G0, G) :- sw_group(P, O, C, Ps1), !, S = st(_, Ln, _), sw_to(Ps1, S, Is, G0, G1), sw_to(Ps, S, R, G1, G).
sw_to([P|Ps], S, [X|R], G0, G) :- sw_whole(P, X, _), !, sw_to(Ps, S, R, G0, G).
sw_to([W|Ps], S, [leaf(K, W, Ln)|R], G0, G) :- atom(W), sw_kind(W, K), S = st(_, Ln, _), sw_to(Ps, S, R, G0, G).

sw_group(b(Ps), '{', '}', Ps).
sw_group(p(Ps), '(', ')', Ps).
sw_group(k(Ps), '[', ']', Ps).
sw_whole(bg(X), X, '{').
sw_whole(pg(X), X, '(').
sw_whole(kg(X), X, '[').
sw_kind(W, K) :- atom_codes(W, [C|_]), ( ( C >= 0'a, C =< 0'z ; C >= 0'A, C =< 0'Z ; C == 0'_ ) -> K = keyword ; K = mark ).
sw_line(st(_, L, Seen), Ln) :- ( var(Seen) -> Seen = yes, Ln = L ; true ).
sw_var(st(Env, _, _), Base, V) :- ( var(V) -> between(0, 99, I), ( I =:= 0 -> N = Base ; atomic_list_concat([Base, I], N) ), \+ ( sw_closed(Env, E), memberchk(N = _, E) ), !, memberchk(N = V, Env) ; true ).

%% ---- the words as the compiler has them -------------------------------------------------------------------

sw_leaves(Rep, T0, T) :- ( var(T0) -> T = T0 ; T0 = leaf(K, W, L) -> sw_leaf(Rep, K, W, L, T) ; T0 = kind(K) -> sw_leaf(Rep, K, x, x, T1), Rep = tok(_, _, _, Ki, _, _, _), arg(Ki, T1, T) ; compound(T0) -> T0 =.. [F|As0], sw_leaves_(As0, Rep, As), T =.. [F|As] ; T = T0 ).
sw_leaves_([], _, []).
sw_leaves_([A|As], Rep, [B|Bs]) :- sw_leaves(Rep, A, B), sw_leaves_(As, Rep, Bs).
sw_leaf(tok(F, Size, Wi, Ki, Li, Kinds, _), K0, W, L, T) :-
    functor(T, F, Size), arg(Wi, T, W), ( Ki > 0 -> arg(Ki, T, K1), ( atom(K0), memberchk(K0-K2, Kinds) -> K1 = K2 ; K1 = K0 ) ; true ), ( Li > 0 -> arg(Li, T, L) ; true ).

%% a mark the compiler has as two words is one in the tree
sw_joined(tok(_, _, _, _, _, _, []), Cs, Cs) :- !.
sw_joined(Rep, Cs0, Cs) :- Rep = tok(_, _, _, _, _, _, Joins),
    findall(c(PI, C, Vs), ( member(c(PI, C0, Vs0), Cs0), ( member(Two-One, Joins), sw_join(PI, C0, Rep, Two, One, C, Vs) ; C = C0, Vs = Vs0 ) ), Cs).
sw_join(x_nodes/5, (x_nodes([_|_], _, _, _, _) :- _), Rep, Two, One, C, Vs) :-
    sw_leaf(Rep, mark, One, L, T1), sw_leaf(Rep, mark, One, _, T2), sw_leaf(Rep, mark, Two, L, T3), sw_leaf(Rep, mark, One, _, T4),
    C = (x_nodes([T1, T2|Ts], C1, [T3|Ns], E, R) :- \+ Ts = [T4|_], !, x_nodes(Ts, C1, Ns, E, R)), Vs = ['L' = L, 'Ts' = Ts, 'C' = C1, 'Ns' = Ns, 'E' = E, 'R' = R].
sw_join(x_flat/2, (x_flat([V|_], _) :- _), Rep, Two, One, C, Vs) :- var(V),
    sw_leaf(Rep, mark, Two, L, T3), sw_leaf(Rep, mark, One, L, T1), C = (x_flat([T3|Ns], [T1, T1|Ts]) :- !, x_flat(Ns, Ts)), Vs = ['L' = L, 'Ns' = Ns, 'Ts' = Ts].

%% x_ is the compiler's own prefix
sw_prefixed(P, T0, T) :- ( var(T0) -> T = T0 ; atom(T0) -> ( sub_atom(T0, 0, _, _, '$x_') -> sub_atom(T0, 3, _, 0, R), atomic_list_concat(['$', P, R], T) ; member(E, ['X_OFF', 'X_ALL', 'X_FREE', 'X_AGAIN']), sub_atom(T0, 0, _, _, E) -> upcase_atom(P, U), sub_atom(T0, 2, _, 0, R), atom_concat(U, R, T) ; sw_with(P, T0, T) ) ; compound(T0) -> T0 =.. [F0|As0], sw_with(P, F0, F), sw_prefixed_(As0, P, As), T =.. [F|As] ; T = T0 ).
sw_prefixed_([], _, []).
sw_prefixed_([A|As], P, [B|Bs]) :- sw_prefixed(P, A, B), sw_prefixed_(As, P, Bs).
sw_with(P, F0, F) :- ( atom(F0), sub_atom(F0, 0, 2, _, x_) -> sub_atom(F0, 2, _, 0, R), atom_concat(P, R, F) ; F = F0 ).

%% ---- the text ------------------------------------------------------------------------------------------------

sw_text(Cs, Codes) :- sw_texts(Cs, none, Ts), atomic_list_concat(Ts, A), atom_codes(A, Codes).
sw_texts([], _, []).
sw_texts([c(PI, C, Vs)|Cs], P0, Ts) :- sw_clause_text(C, Vs, T), ( PI \== P0, sw_note(PI, N) -> Ts = [N, T|R] ; Ts = [T|R] ), sw_texts(Cs, PI, R).

%% what the data says of a predicate, in the lines before its code; x_ is the prefix there too
sw_note(N/A, Note) :-
    nb_current('$sw_prefix', P), atom_concat(P, M, N), sw_notes(Ns), memberchk(n(M/A, Ls), Ns), Ls \== [],
    findall(L1, ( member(L, Ls), atomic_list_concat(Ps, x_, L), atomic_list_concat(Ps, P, L0), atom_concat(L0, '\n', L1) ), Ls1), atomic_list_concat(Ls1, Note), !.
sw_notes(Ns) :- nb_current('$sw_notes', Ns), !.
sw_notes(Ns) :- sw_file(F), read_file_to_codes(F, Cs), atom_codes(A, Cs), atomic_list_concat(Ls, '\n', A), sw_noted(Ls, [], Ns), nb_setval('$sw_notes', Ns).
sw_noted([], _, []).
sw_noted([L|Ls], Seen, Ns) :-
    (   sub_atom(L, 0, _, _, '%% '), \+ sub_atom(L, 0, _, _, '%% ----') -> sw_noted(Ls, [L|Seen], Ns)
    ;   sub_atom(L, 0, _, _, 'code('), sub_atom(L, B, _, _, ', ['), !, K is B - 5, sub_atom(L, 5, K, _, PA), atomic_list_concat([M, AA], '/', PA), atom_number(AA, Ar) -> reverse(Seen, Ss), Ns = [n(M/Ar, Ss)|R], sw_noted(Ls, [], R)
    ;   sw_noted(Ls, [], Ns) ).
sw_clause_text(C, Vs0, A) :-
    term_variables(C, All), sw_names(All, C, Vs0, [], Vs),
    (   C = (H :- B) -> sw_t(H, Vs, HA), sw_pp(B, Vs, BA), atom_length(HA, H1), atom_length(BA, B1),
        ( H1 + B1 =< 116 -> atomic_list_concat([HA, ' :- ', BA, '.\n'], A) ; sw_laid(B, Vs, 4, BB), atomic_list_concat([HA, ' :-\n    ', BB, '.\n'], A) )
    ;   sw_t(C, Vs, HA), atom_concat(HA, '.\n', A) ).

%% a body past a line: its goals fill lines of 120 columns that begin at In; a choice too long for one has a line for
%% each of its ways
sw_laid(B, Vs, In, A) :- sw_goals(B, Gs), findall(T-N, ( member(G, Gs), sw_laid_goal(G, Vs, In, T), sw_width(T, N) ), Ts), sw_fill(Ts, In, In, As), atomic_list_concat(As, A).
sw_goals(B, Gs) :- ( nonvar(B), B = (X, Y) -> sw_goals(X, G1), sw_goals(Y, G2), append(G1, G2, Gs) ; Gs = [B] ).
sw_laid_goal(G, Vs, In, T) :-
    sw_pp(G, Vs, T0), atom_length(T0, N),
    (   N + In =< 116 -> T = T0
    ;   nonvar(G), ( G = (_ ; _) ; G = (_ -> _) ) -> sw_ways(G, Ws), In1 is In + 4, sw_indent(In, I0),
        findall(P, ( nth1(K, Ws, W), ( K =:= 1 -> P0 = '(   ' ; atomic_list_concat(['\n', I0, ';   '], P0) ), sw_way(W, Vs, In1, WT), ( P = P0 ; P = WT ) ), Ps), atomic_list_concat(Ps, T1), atom_concat(T1, ' )', T)
    ;   T = T0 ).
sw_ways(B, Ws) :- ( nonvar(B), B = (X ; Y) -> Ws = [X|W1], sw_ways(Y, W1) ; Ws = [B] ).
sw_way(W, Vs, In, T) :-
    (   nonvar(W), W = (X -> Y) -> sw_laid(X, Vs, In, XT), sw_laid(Y, Vs, In, YT), sw_width(XT, N1), sw_width(YT, N2), sw_indent(In, I0),
        ( N1 + N2 + In =< 112, \+ sub_atom(YT, _, _, _, '\n') -> atomic_list_concat([XT, ' -> ', YT], T) ; atomic_list_concat([XT, ' ->\n', I0, YT], T) )
    ;   sw_laid(W, Vs, In, T) ).
%% the columns of a text's last line
sw_width(T, N) :- atomic_list_concat(Ls, '\n', T), last(Ls, L), atom_length(L, N).
sw_indent(N, A) :- findall(' ', between(1, N, _), Ss), atomic_list_concat(Ss, A).
sw_fill([T-_], _, _, [T]) :- !.
sw_fill([T-N|Ts], In, C0, [T|R]) :-
    ( sub_atom(T, _, _, _, '\n') -> C is N + 2 ; C is C0 + N + 2 ), Ts = [T1-N1|_],
    ( ( C + N1 > 118 ; sub_atom(T1, _, _, _, '\n') ) -> sw_indent(In, I0), atomic_list_concat([',\n', I0], S), C1 = In ; S = ', ', C1 = C ), R = [S|R1], sw_fill(Ts, In, C1, R1).
%% a term: its operators with a space on each side, a mark in quotes
sw_t(T, Vs, A) :- sw_w(T, Vs, 999, Ps, []), atomic_list_concat(Ps, A).
sw_w(T, Vs, _, [N|R], R) :- var(T), !, ( member(N = V, Vs), V == T -> true ; N = '_' ).
sw_w(T, _, _, [A|R], R) :- atom(T), !, sw_atom(T, A).
sw_w(T, _, _, [A|R], R) :- \+ compound(T), !, format(atom(A), '~q', [T]).
sw_w([X|Xs], Vs, _, ['['|R0], R) :- !, sw_w(X, Vs, 999, R0, R1), sw_ws(Xs, Vs, R1, [']'|R]).
sw_w(T, Vs, P, Ps, R) :- T =.. [Op, X, Y], memberchk(Op-P0, [(=)-699, (==)-699, (\==)-699, (\=)-699, is-699, (=:=)-699, (=\=)-699, (<)-699, (>)-699, (=<)-699, (>=)-699, (=..)-699, (@<)-699, (@>)-699, (@=<)-699, (@>=)-699, (+)-500, (-)-500, (->)-1050, (;)-1100, (:-)-1200]), !,
    ( P0 > P -> Ps = ['('|Q0], Q1 = [')'|R] ; Ps = Q0, Q1 = R ), sw_w(X, Vs, P0, Q0, [' ', Op, ' '|Q2]), P1 is P0 - 1, sw_w(Y, Vs, P1, Q2, Q1).
sw_w(T, Vs, P, Ps, R) :- T = (\+ X), !, ( P < 900 -> Ps = ['(\\+ '|Q], sw_w(X, Vs, 900, Q, [')'|R]) ; Ps = ['\\+ '|Q], sw_w(X, Vs, 900, Q, R) ).
sw_w(T, Vs, _, [A, '('|R0], R) :- T =.. [F, X|Xs], sw_atom(F, A), sw_w(X, Vs, 999, R0, R1), sw_ws(Xs, Vs, R1, [')'|R]).
sw_ws(Xs, _, R, R) :- Xs == [], !.
sw_ws(Xs, Vs, ['|'|R0], R) :- var(Xs), !, sw_w(Xs, Vs, 999, R0, R).
sw_ws([X|Xs], Vs, [', '|R0], R) :- !, sw_w(X, Vs, 999, R0, R1), sw_ws(Xs, Vs, R1, R).
sw_ws(X, Vs, ['|'|R0], R) :- sw_w(X, Vs, 999, R0, R).
sw_atom(A, T) :- ( A == [] -> T = '[]' ; A == ! -> T = '!' ; atom_codes(A, [C|Cs]), C >= 0'a, C =< 0'z, \+ ( member(D, Cs), \+ sw_word_code(D) ) -> T = A ; format(atom(T0), '~q', [A]), ( sub_atom(T0, 0, 1, _, '''') -> T = T0 ; atomic_list_concat(Bs, '\\', T0), atomic_list_concat(Bs, '\\\\', T1), atomic_list_concat(['''', T1, ''''], T) ) ).
sw_word_code(D) :- ( D >= 0'a, D =< 0'z ; D >= 0'A, D =< 0'Z ; D >= 0'0, D =< 0'9 ; D == 0'_ ), !.
%% each variable by its name, one that stands once as `_', one with no name of its own by a letter and a number
sw_names([], _, _, _, []).
sw_names([V|Vs], C, Ns, Used, [N = V|R]) :-
    (   sw_occurs(C, V, 0, 1) -> N = '_'
    ;   member(N = X, Ns), X == V, \+ memberchk(N, Used), \+ sub_atom(N, 0, _, _, '_') -> true
    ;   between(1, 999, I), atom_concat('X', I, N), \+ memberchk(N, Used), \+ ( member(N = _, Ns) ) -> true ), sw_names(Vs, C, Ns, [N|Used], R).
sw_occurs(T, V, N0, N) :- ( T == V -> N1 is N0 + 1 ; compound(T) -> T =.. [_|As], sw_occurs_(As, V, N0, N1) ; N1 = N0 ), N = N1.
sw_occurs_([], _, N, N).
sw_occurs_([A|As], V, N0, N) :- sw_occurs(A, V, N0, N1), sw_occurs_(As, V, N1, N).

sw_pp(B, Vs, A) :-
    (   var(B) -> sw_t(B, Vs, A)
    ;   B = (X, Y) -> sw_pp(X, Vs, XA), sw_pp(Y, Vs, YA), atomic_list_concat([XA, ', ', YA], A)
    ;   ( B = (_ ; _) ; B = (_ -> _) ) -> sw_alt(B, Vs, AA), atomic_list_concat(['( ', AA, ' )'], A)
    ;   B = (\+ X) -> sw_pp(X, Vs, XA), ( X = (_, _) -> atomic_list_concat(['\\+ ( ', XA, ' )'], A) ; atom_concat('\\+ ', XA, A) )
    ;   B = findall(T, G, L) -> sw_t(T, Vs, TA), sw_pp(G, Vs, GA), sw_t(L, Vs, LA), ( G = (_, _) -> atomic_list_concat(['findall(', TA, ', ( ', GA, ' ), ', LA, ')'], A) ; atomic_list_concat(['findall(', TA, ', ', GA, ', ', LA, ')'], A) )
    ;   sw_t(B, Vs, A) ).
sw_alt(B, Vs, A) :-
    (   nonvar(B), B = (X ; Y) -> sw_alt(X, Vs, XA), sw_alt(Y, Vs, YA), atomic_list_concat([XA, ' ; ', YA], A)
    ;   nonvar(B), B = (X -> Y) -> sw_pp(X, Vs, XA), sw_pp(Y, Vs, YA), atomic_list_concat([XA, ' -> ', YA], A)
    ;   sw_pp(B, Vs, A) ).

%% ---- what mend.pl asks of the rules ----------------------------------------------------------------------------

%% the names, each once, in the data's order; a rule's languages; the number of its widest condition; its own words
sw_names_all(Ns) :- sw_data(Ts), findall(N, member(t(same(N, _, _, _, _, _, _), _), Ts), Ns0), sw_uniq(Ns0, [], Ns).
sw_uniq([], _, []).
sw_uniq([N|Ns], Seen, R) :- ( memberchk(N, Seen) -> R = R1 ; R = [N|R1] ), sw_uniq(Ns, [N|Seen], R1).
sw_langs(N, Ls) :- sw_data(Ts), findall(L, ( member(t(same(N, L0, _, _, _, _, _), _), Ts), member(L, L0) ), Ls0), sort(Ls0, Ls).
sw_wide(N, K) :- sw_data(Ts), findall(L, ( member(t(same(N, _, _, _, _, Cs, _), _), Ts), ( member(either(Es), Cs) -> length(Es, L) ; L = 1 ) ), Ks), max_list(Ks, K).
sw_words(N, Ws) :- sw_data(Ts), findall(W, ( member(t(same(N, _, _, F, _, _, _), _), Ts), member(W, F), atom(W), W \== ';', W \== ',' ), Ws0), sort(Ws0, Ws1), ( Ws1 = [W1|_] -> Ws = [W1] ; Ws = [] ).
%% the words that every reader of C has as keywords
c_keyword_plain(W) :- memberchk(W, [int, char, short, long, double, float, unsigned, signed, void, const, volatile, static, extern, struct, union, enum, typedef, class, using, namespace, if, else, for, while, do, switch, case, default, break, continue, return, goto, sizeof]).
