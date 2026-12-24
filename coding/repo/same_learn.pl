%% coding/repo/same_learn.pl -- A RULE'S CONDITION FOUND BY EXPERIMENT (2.105.0).
%%
%% same_rules.pl has equivalences of C and C++, each with conditions that
%% whoever wrote it thought of. A condition may be too weak, and then the
%% rule is wrong somewhere; or too strong, and then the rule leaves alone
%% what it could say rightly. Both are found here by programs whose answer
%% is known, with no model:
%%
%%   weaker      a rule without one of its tests. It is right where the
%%               reference says so of the programs that the test had kept
%%               out (pick.pl asks about those that it has)
%%   stronger    a rule with a test more, of those that the rules' own code
%%               has for things of the kinds that stand in its pattern: one
%%               that leaves the counterexamples alone and keeps each place
%%               in the programs that need the rule; or, where there is
%%               none, a place in each of them
%%
%% What a test may be asked of is read from the pattern: s(X), r(X), e(X)
%% are words, x(X) a node, bg(X) a group, n(X) a name, a scope's two arguments
%% the names around and the units after. Nothing here is about one rule.
%%
%%   sl_variants(+Names, -Vs)     Vs [v(V, N, Dropped), ...]: V is the rule N, one of its forms without one test
%%   sl_fixed(+N, +I, -V)         N with its I-th condition alone, under a name of its own
%%   sl_stronger(+V, +Keep, +Not, +Most, -W, -Added)
%%       Keep, Not    [p(Id, Lang, Flags, Text), ...]   it must change the programs of Keep still, and none of Not
%%       Most         tests to add at most
%%       W            the rule with them; Added [Test, ...] in words of the rules' file; fails where it finds no tests of the library that do it
%%   sl_named(+W, +N, -N1)        W under a name made of N, for code that is kept

:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/same_prove.pl').

%% ---- a rule by another name ---------------------------------------------------------------------------------

%% the forms of a rule: [t(same(...), VariableNames), ...]
sl_forms(N, Fs) :- sw_data(Ts), findall(T, ( member(T, Ts), T = t(same(N, _, _, _, _, _, _), _) ), Fs), Fs \== [].
sl_put(V, Fs0) :- findall(t(same(V, Ls, K, F, T, Cs, W), Vs), member(t(same(_, Ls, K, F, T, Cs, W), Vs), Fs0), Fs), sw_data(Ts), append(Fs, Ts, Ts1), nb_setval('$sw_data', Ts1), sp_ready([V:1]).
sl_new(N, V) :- ( nb_current('$sl_n', K0) -> true ; K0 = 0 ), K is K0 + 1, nb_setval('$sl_n', K), atomic_list_concat([N, w, K], '_', V).
sl_fixed(N, I, V) :- sl_forms(N, Fs0), findall(t(same(N, Ls, K, F, T, Cs, W), Vs), ( member(t(same(N, Ls, K, F, T, Cs0, W), Vs), Fs0), sw_fixed(Cs0, I, Cs) ), Fs), sl_new(N, V), sl_put(V, Fs).
sl_named(W, N0, N) :-
    ( atom_length(N0, L0), L is L0 - 2, L > 0, sub_atom(N0, L, 1, _, '_'), sub_atom(N0, 0, L, _, B) -> true ; B = N0 ),
    member(X, [b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x, y, z]), atomic_list_concat([B, X], '_', N), \+ sl_forms(N, _), !, sl_forms(W, Fs), sl_put(N, Fs).

%% each form of each rule without one test. A condition that gives a variable its value is no test: what comes after it, or
%% what the rule writes, needs it
sl_variants(Ns, Vs) :-
    findall(x(N, E, K), ( member(N, Ns), sl_forms(N, Fs), nth1(E, Fs, t(R, _)), R = same(_, _, _, _, _, Cs, _), nth1(K, Cs, _), sl_is_test(R, K) ), Xs),
    findall(v(V, N, C1), ( member(x(N, E, K), Xs), sl_forms(N, Fs), nth1(E, Fs, t(same(_, Ls, Kd, F, T, Cs, Wy), Vs0), Rest), nth1(K, Cs, C1, Cs2), sl_new(N, V), sl_put(V, [t(same(N, Ls, Kd, F, T, Cs2, Wy), Vs0)|Rest]) ), Vs).
sl_is_test(same(_, _, Kd, F, _, Cs, _), K) :-
    K1 is K - 1, length(P, K1), append(P, [C|_], Cs), \+ sl_kept(C), ( C = (\+ _) -> true ; \+ C = either(_), ( Kd = scope(Ks, Out, Us, _) -> Given = Ks/Out/Us ; Given = none ), term_variables(Given/F/P, Bound), term_variables(C, Cv), \+ ( member(X, Cv), \+ sl_in(X, Bound) ) ).
sl_in(X, [Y|Ys]) :- ( X == Y -> true ; sl_in(X, Ys) ).

%% a condition that says whether the program can be read stays (kept/1 in the rules' file)
sl_kept(C) :- ( C = (\+ [C1]) -> true ; C1 = C ), callable(C1), functor(C1, N, A), sw_data(Ts), memberchk(t(kept(N/A), _), Ts), !.

%% ---- what may be asked of what -----------------------------------------------------------------------------

%% the library: a predicate of the rules' code and the kinds of its arguments; a sort is what a name is
sl_asks(a_thing, [name]).            sl_asks(an_enumerator, [name]).      sl_asks(said_twice, [name]).       sl_asks(lost_path, [name]).       sl_asks(inner, [name]).
sl_asks(once_here, [units, name, out]).  sl_asks(names_outer, [words, name]).  sl_asks(two_kinds, [words, units, name]).  sl_asks(hides, [units, name, out]).
sl_asks(new_inside, [units, sort, name]).  sl_asks(in_derived, [units, name]).  sl_asks(opens_space, [units]).
sl_asks(shared, [words, out]).       sl_asks(shared_type, [sort, out]).   sl_asks(in_symbols, [units, out]).  sl_asks(includes, [out]).        sl_asks(told, [sort]).
sl_asks(no_typedef, [words]).        sl_asks(plain_type, [words]).        sl_asks(type_last, [words]).        sl_asks(a_value, [node, out]).   sl_asks(same_type, [words, words]).
sl_asks(torn, [group]).              sl_asks(thrown, [group]).            sl_asks(complete, [group]).         sl_asks(functions, [group]).
sl_asks(says, [units, word]).        sl_asks(says_here, [words, word]).
sl_sort(type).
sl_sort(object).
sl_word(W) :- member(W, [decltype, sizeof, template, typename, static, extern, using, typedef, operator, this, virtual, struct, class, union, enum, case, goto, catch, const, auto, '[', '::', '->', '&', '&&']).

%% the kinds of a form's variables
sl_kinds(same(_, _, Kd, F, _, Cs, _), Ks) :-
    ( Kd = scope(_, Out, Us, _) -> K0 = [Out-out, Us-units] ; K0 = [] ), sl_kinds_of(F, K1), sl_kinds_given(Cs, K2), append([K0, K1, K2], Ks0), sl_uniq(Ks0, [], Ks).
sl_kinds_of([], []).
sl_kinds_of([X|Xs], Ks) :- ( X = s(V), var(V) -> Ks = [V-words|Ks1] ; X = r(V), var(V) -> Ks = [V-words|Ks1] ; X = e(V), var(V) -> Ks = [V-words|Ks1] ; X = x(V), var(V) -> Ks = [V-node|Ks1] ; X = n(V), var(V) -> Ks = [V-name|Ks1] ; X = bg(V), var(V) -> Ks = [V-group|Ks1]
    ; compound(X), X =.. [G, Is], memberchk(G, [b, p, k]), is_list(Is) -> sl_kinds_of(Is, Ks0), append(Ks0, Ks1, Ks) ; Ks = Ks1 ), sl_kinds_of(Xs, Ks1).
%% a name that a condition gives: member(N, Ds) of the names that a unit declares
sl_kinds_given([], []).
sl_kinds_given([C|Cs], Ks) :- ( C = member(N, _), var(N) -> Ks = [N-name|Ks1] ; ( C = defines(_, N) ; C = enum_tag(_, N) ; C = path_of_file(_, N) ; C = path_of_space(_, _, N) ), var(N) -> Ks = [N-name|Ks1] ; Ks = Ks1 ), sl_kinds_given(Cs, Ks1).
sl_uniq([], _, []).
sl_uniq([V-K|Vs], Seen, R) :- ( sl_in(V, Seen) -> R = R1 ; R = [V-K|R1] ), sl_uniq(Vs, [V|Seen], R1).

%% every test that the library can ask of a form's variables: q(P, As), As a list of their places in the list of the kinds or
%% of words
sl_tests(Ks, Qs) :- findall(q(P, As), ( sl_asks(P, Ss), sl_args(Ss, Ks, As) ), Q0), ( nth1(I, Ks, _-out) -> Qs = [q(memberchk, [vague(yes), I])|Q0] ; Qs = Q0 ).
sl_args([], _, []).
sl_args([S|Ss], Ks, [A|As]) :- ( S == word -> sl_word(W), A = word(W) ; S == sort -> sl_sort(W), A = word(W) ; nth1(A, Ks, _-S) ), sl_args(Ss, Ks, As).
sl_goal(q(P, As), Vs, G) :- findall(X, ( member(A, As), ( A = word(W) -> X = W ; integer(A) -> X = '$at'(A) ; X = A ) ), Ys0), sl_at(Ys0, Vs, Ys), G =.. [P|Ys].
sl_at([], _, []).
sl_at([Y|Ys], Vs, [X|Xs]) :- ( Y = '$at'(I) -> nth1(I, Vs, X) ; X = Y ), sl_at(Ys, Vs, Xs).

%% ---- stronger --------------------------------------------------------------------------------------------------

%% The rule runs once over each program, and at each place where it would act every test is asked, as the rule's own conditions are:
%% of the program as it is then (sl_table/4). A program is left alone when each of its places has a test that does not hold. The
%% tests are chosen one after the other, each time one that keeps the rule from the most of the places in Not that are left; first
%% only such as keep all the places in Keep, for one of these may be what mends the program. Then the rule with them is run
sl_stronger(V, Keep, Not, Most, W, Added) :-
    sl_read(Keep, K0), sl_read(Not, N0), sl_noting(V, Pre, Fs), nb_setval('$sl_fs', Fs), sl_table(K0, V, Pre, KT0), sl_table(N0, V, Pre, NT0), findall(T, ( member(T, KT0), T \== [] ), KT), KT \== [], findall(T, ( member(T, NT0), T \== [] ), NT),
    member(Md, [each, some]), sl_choose(Md, KT, NT, Most, [], Cs), Cs \== [], sl_with(V, Fs, Cs, W, Added),
    \+ ( member(P, N0), sl_changes(W, P) ), \+ ( member(P, K0), sl_makes(V, P, X), \+ ( Md == each -> sl_makes(W, P, X) ; sl_changes(W, P) ) ), !.
sl_makes(V, w(L, Ws), Ws1) :- sl_pass(V, L, Ws, Ws1), Ws1 \== Ws, !.
sl_read(Ps, Rs) :- findall(w(L, Ws), ( member(p(_, L, _, A), Ps), sp_words(A, _, Ws) ), Rs).
sl_changes(V, w(L, Ws)) :- sl_pass(V, L, Ws, Ws1), Ws1 \== Ws, !.

%% the rule with a note as the last condition of each form, its code with that of all the tests. Fs: f(Kinds, Tests) a form. The
%% note asks the tests there and then
sl_noting(V, Pre, Fs) :-
    sl_forms(V, Es), findall(f(Ks, Qs), ( member(t(R, _), Es), sl_kinds(R, Ks), sl_tests(Ks, Qs) ), Fs),
    sl_new(V, V1), findall(t(same(V, Ls, Kd, F, T, Cs1, Wy), Vs), ( nth1(E, Es, t(R, Vs)), R = same(_, Ls, Kd, F, T, Cs, Wy), sl_kinds(R, Ks), pairs_keys(Ks, Xs), append(Cs, [note(E, Xs)], Cs1) ), Es1),
    findall(t(same(V1, Ls, K, F, T, Cs, W), Vs), member(t(same(_, Ls, K, F, T, Cs, W), Vs), Es1), Es2), sw_data(Ts), append(Es2, Ts, Ts1), nb_setval('$sw_data', Ts1),
    atomic_list_concat([sl, V1, ''], '_', Pre), sp_rep(Rep), findall(P/A, ( sl_asks(P, Ss), length(Ss, A) ), PIs), sw_code([V1:1], all, Rep, Pre, [by/3|PIs], Cs9), atom_concat(Pre, note, Nt), functor(NH, Nt, 2), arg(1, NH, E9), arg(2, NH, X9), forall(( member(c(_, C, _), Cs9), \+ C = (NH :- _) ), assertz(C)), assertz((NH :- sl_noted(Pre, E9, X9))).
sl_noted(Pre, E, Xs) :-
    nb_getval('$sl_at', L0), length(L0, K), ( K >= 12 -> throw(sl_enough) ; member(at(E, _, Ys), L0), Ys == Xs -> true ; nb_getval('$sl_fs', Fs), nth1(E, Fs, f(_, Qs)), findall(I, ( nth1(I, Qs, Q), sl_goal(Q, Xs, G0), G0 =.. [P|Bs], ( P == memberchk -> G = G0 ; atom_concat(Pre, P, P1), G =.. [P1|Bs] ), catch(\+ \+ call(G), _, fail) ), Hs), nb_setval('$sl_at', [at(E, Hs, Xs)|L0]) ).
%% for each program its places, twelve at most: [at(Form, Holds), ...], Holds the numbers of the tests that hold there
sl_table([], _, _, []).
sl_table([w(L, Ws)|Ps], V, Pre, [As|Ts]) :-
    nb_setval('$sp_lang', L), nb_setval('$sl_at', []), atom_concat(Pre, by, By), Run =.. [By, all, Ws, _], length(Ws, N), M is 5000000 + 900 * N,
    ( sp_lang(V:1, L), catch(call_with_inference_limit(Run, M, _), _, fail) -> true ; true ), nb_getval('$sl_at', Ns0), reverse(Ns0, Ns), findall(at(E, Hs), member(at(E, Hs, _), Ns), As), sl_table(Ps, V, Pre, Ts).

%% Cs: [c(Form, Test, holds|fails), ...], or c(Form, 0, out) for a form that goes. A test for a word says less of the cause than one
%% about a name: it must keep the rule from three places more; and one that says what must not be is taken before one that says
%% what must. The three best are tried
sl_choose(_, _, NT, _, Cs, Cs) :- \+ ( member(As, NT), sl_left(As, Cs) ), !.
sl_choose(Md, KT, NT, Most, Cs0, Cs) :-
    length(Cs0, K0), K0 < Most, findall(A, ( member(As, NT), member(A, As), sl_stays(A, Cs0) ), Bad), length(Bad, NB), findall(E-I, ( member(at(E, Hs), Bad), member(I, Hs) ), EIs0), sort(EIs0, EIs), findall(E, member(at(E, _), Bad), Es0), sort(Es0, Es),
    findall(S-c(E, I, Y), ( ( member(E-I, EIs), Y = fails ; member(E, Es), sl_all(E, KT, Hall), member(I, Hall), Y = holds ; member(E, Es), I = 0, Y = out ), C1 = [c(E, I, Y)|Cs0], sl_keeps(Md, KT, C1), findall(x, ( member(A, Bad), sl_stays(A, C1) ), Xs), length(Xs, L), L < NB, sl_cost(E, I, Y, P), S is L * 2 + P ), Ss0),
    msort(Ss0, Ss1), ( length(Ss, 3), append(Ss, _, Ss1) -> true ; Ss = Ss1 ), member(_-C, Ss), sl_choose(Md, KT, NT, Most, [C|Cs0], Cs).
sl_keeps(each, KT, Cs) :- \+ ( member(As, KT), member(A, As), \+ sl_stays(A, Cs) ).
sl_keeps(some, KT, Cs) :- \+ ( member(As, KT), \+ sl_left(As, Cs) ).
sl_cost(_, 0, out, 1) :- !.
sl_cost(E, I, Y, P) :- nb_getval('$sl_fs', Fs), nth1(E, Fs, f(_, Qs)), nth1(I, Qs, q(F, _)), ( memberchk(F, [says, says_here]) -> P0 = 6 ; P0 = 0 ), ( Y == fails -> P = P0 ; P is P0 + 1 ).
%% the rule still has a place in a program with these places; ... this place
sl_left(As, Cs) :- member(A, As), sl_stays(A, Cs), !.
sl_stays(at(E, Hs), Cs) :- \+ ( member(c(E, I, Y), Cs), \+ ( Y \== out, ( memberchk(I, Hs) -> Y == holds ; Y == fails ) ) ).
%% the tests that hold at some place of each program to keep
sl_all(E, KT, Is) :- findall(I, ( member(As, KT), member(at(E, Hs), As), member(I, Hs) ), I0), sort(I0, Is).
sl_with(V, Fs, Cs, W, Added) :-
    sl_forms(V, Es), findall(t(same(V, Ls, Kd, F, T, Cs2, Wy), Vs), ( nth1(E, Es, t(R, Vs)), \+ memberchk(c(E, 0, out), Cs), R = same(_, Ls, Kd, F, T, C0, Wy), sl_kinds(R, Ks), pairs_keys(Ks, Xs), nth1(E, Fs, f(_, Qs)), sl_goals(Cs, E, Qs, Xs, Gs), append(C0, Gs, Cs2) ), Es1),
    sl_new(V, W), sl_put(W, Es1), findall(A, ( nth1(E, Es, t(R, Vs)), sl_kinds(R, Ks), pairs_keys(Ks, Xs), nth1(E, Fs, f(_, Qs)), sl_goals(Cs, E, Qs, Xs, Gs), ( memberchk(c(E, 0, out), Cs) -> format(atom(A), 'not its form ~w', [E]) ; member(G, Gs), sl_named_goal(G, Vs, Ks, A) ) ), Added).
sl_goals([], _, _, _, []).
sl_goals([c(E1, I, Y)|Cs], E, Qs, Xs, Gs) :- ( E1 == E, Y \== out -> nth1(I, Qs, Q), sl_goal(Q, Xs, G), ( Y == holds -> Gs = [G|Gs1] ; Gs = [\+ [G]|Gs1] ) ; Gs = Gs1 ), sl_goals(Cs, E, Qs, Xs, Gs1).
%% a test as the rules' file has it: a variable that has no name there gets that of its kind
sl_named_goal(G, Vs, Ks, A) :- \+ \+ ( sl_names(Vs), sl_kind_names(Ks), term_variables(G, Xs), sl_kind_names_(Xs, '_'), ( G = (\+ [G1]) -> format(atom(A0), '\\+ [~W]', [G1, [quoted(true), numbervars(true), spacing(next_argument)]]) ; format(atom(A0), '~W', [G, [quoted(true), numbervars(true), spacing(next_argument)]]) ), nb_setval('$sl_text', A0) ), nb_getval('$sl_text', A).
sl_kind_names([]).
sl_kind_names([V-K|Ks]) :- ( nonvar(V) -> true ; K == out -> V = '$VAR'('Out') ; K == units -> V = '$VAR'('Us') ; true ), sl_kind_names(Ks).
sl_kind_names_([], _).
sl_kind_names_([X|Xs], N) :- X = '$VAR'(N), sl_kind_names_(Xs, N).

%% what a variant makes of words. One without its stop has no end, and its text grows with each round: it gets a limit (two times
%% what the rules need for a program's words at most), and after the first time that it reaches it, it is asked no more
:- dynamic(sl_endless/1).
sl_pass(V, L, Ws, Ws1) :-
    \+ sl_endless(V), sp_lang(V:1, L), length(Ws, N), M is 40000 + 600 * N, statistics(inferences, I0),
    (   call_with_inference_limit(sp_pass(V:1, L, Ws, Ws0), M, R), R \== inference_limit_exceeded -> Ws1 = Ws0
    ;   statistics(inferences, I1), ( I1 - I0 >= M -> assertz(sl_endless(V)) ; true ), fail ).

sl_names([]).
sl_names([N = V|Vs]) :- ( var(V) -> V = '$VAR'(N) ; true ), sl_names(Vs).
