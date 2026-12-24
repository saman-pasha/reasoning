%% coding/repo/same_prove.pl -- A RULE IS PROVED BY THE REFERENCE (2.102.0).
%%
%% same_rules.pl says that one form of a program is another of the same
%% meaning. Whoever wrote the rule may be wrong, and most often is by a
%% condition that is too wide. So the reference compiler is asked: a rule's
%% own code (same_write.pl) over a program's plain words makes another text,
%% and both must build, run and print the same, and another file must see
%% the same names in both objects; a program that the reference refuses must
%% be refused after it too (2.104.0). No translator takes part,
%% so a rule refused here is wrong itself, not the program it goes into.
%%
%%   sp_ready(+Names)                  each rule's code, for itself, in this process
%%   sp_fires(+Name, +Lang, +Text)     the rule changes this program's words
%%   sp_said(+Name, +Text, -Text1)     ... and what it makes of them
%%   sp_pass_all(+Names, +Lang, +Words, -Words1)     what these rules make of words together
%%       Name     a rule of same_rules.pl, or Name:I, its I-th condition
%%   sp_likes(+Names, +Lang, +Words, -Words1, -Features)     ... and what the change is like
%%   same_prove(+Names, +Programs, +Opts, -Proofs)
%%       Programs  [p(Id, c|cpp, Flags, Dir, Text), ...]   Dir: where it stands,
%%                 for what it includes and reads
%%       Opts      work(Dir)     an empty directory
%%                 jobs(J)       programs at a time (2)
%%                 ref(C, Cxx)   the reference's commands
%%                 most(N)       programs a rule at most (all)
%%       Proofs    [proof(Name, Same, Skipped, Bad), ...], Bad [bad(Id, Verdict, File), ...],
%%                 Verdict differs, refused, outside or accepted, File the changed text; the one before it
%%                 ends in a where this ends in b
%%       A C++ program is asked about a second time (Id-seen) with a function for each type of the file, which takes one:
%%       another file knows a type by the name in such a symbol
%%   same_cases(-Programs)             [p(Id, Lang, Flags, Text), ...]: those that were found against a rule once (same_cases.pl)
%%   same_texts(+Pairs, +Opts, -Verdicts)
%%       Pairs     [x(Lang, Flags, Dir, Before, After), ...]   whoever made After of Before
%%       Verdicts  [Number-Verdict, ...]   same, both (refused both ways), skip, or one of the above (same_bad/1)

:- use_module('coding/repo/c_forms.pl').
:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/review.pl').

%% the words as they are read here: w(Kind, Word, Line)
sp_rep(tok(w, 3, 2, 1, 3, [keyword-keyword, name-name, mark-mark, number-number], [])-nb_current('$sp_lang', cpp)).
sp_prefix(N, P) :- ( N = R:I -> true ; R = N, I = 1 ), sw_generation(R, K), ( K =:= 0 -> atomic_list_concat([sp, R, I, ''], '_', P) ; atomic_list_concat([sp, R, I, K, ''], '_', P) ).
:- dynamic(sp_loaded/1).
sp_ready(Ns) :-
    sp_rep(Rep),
    forall(( member(N, Ns), sp_prefix(N, P), \+ sp_loaded(P) ), ( assertz(sp_loaded(P)), sw_code([N], all, Rep, P, [by/3], Cs), forall(member(c(_, C, _), Cs), assertz(C)) )).

sp_words(A, Pre, Ws) :- atom_codes(A, Cs), c_tokens(Cs, Ts), sp_lead(Ts, Pre0, Ts2), ( member(pp(I), Pre0), sub_atom(I, _, _, _, include) -> Pre = [], Ts1 = Ts ; Pre = Pre0, Ts1 = Ts2 ), findall(w(K, T, 1), ( member(T0, Ts1), ( T0 = pp(T) -> K = line ; T = T0, sp_kind(T, K) ) ), Ws).
%% the directives a file begins with are no part of its first declaration; where one reads another file they are among the words, as a
%% compiler has them: a rule may ask whether there is one
sp_lead([pp(A)|Ts], [pp(A)|Ps], R) :- !, sp_lead(Ts, Ps, R).
sp_lead(Ts, [], Ts).
sp_kind(T, K) :- ( \+ atom(T) -> K = literal ; c_keyword(T) -> K = keyword ; c_name(T) -> K = name ; atom_codes(T, [C|_]), ( c_digit(C) -> K = number ; memberchk(C, [0'", 0'']) -> K = literal ; K = mark ) ).

%% ... of a C++ program, or of one in L: a rule may have a part for each
sp_pass(N, Ws, Vs) :- sp_pass(N, cpp, Ws, Vs).
sp_pass(N, L, Ws, Vs) :- nb_setval('$sp_lang', L), sp_prefix(N, P), atom_concat(P, by, G), Call =.. [G, all, Ws, Vs], catch(call(Call), _, fail), !.
sp_lang(N, L) :- ( N = R:_ -> true ; R = N ), sw_langs(R, Ls), memberchk(L, Ls).
%% What several rules, [Name:I, ...], make of words together. The pass that a compiler gets tries them all at each unit and goes over
%% the words again while one changes something, so one rule's pass after the other's may make another text: their code is
%% loaded as that one pass
sp_pass_all([], _, Ws, Ws) :- !.
sp_pass_all([R], L, Ws, Us) :- !, sp_ready([R]), ( sp_lang(R, L), sp_pass(R, L, Ws, Vs) -> Us = Vs ; Us = Ws ).
sp_pass_all(Rs, L, Ws, Us) :- sp_set(Rs, P), nb_setval('$sp_lang', L), atom_concat(P, by, G), Call =.. [G, all, Ws, Vs], ( catch(call(Call), _, fail) -> Us = Vs ; Us = Ws ).
%% ... and what that change is like (same_rules.pl, likes/3)
sp_likes(Rs, L, Ws, Us, Fs) :- sp_set(Rs, P), nb_setval('$sp_lang', L), atom_concat(P, liked, G), Call =.. [G, all, Ws, Us, Fs], catch(call(Call), _, fail), !.
sp_set(Rs, P) :-
    findall(R-K, ( member(R, Rs), R = N:_, sw_generation(N, K) ), Ks0), sort(Ks0, Ks), ( nb_current('$sp_sets', L0) -> true ; L0 = [] ),
    (   memberchk(set(Ks, P0), L0) -> P = P0
    ;   length(L0, M), atomic_list_concat([spset, M, ''], '_', P), sp_rep(Rep), sw_code(Rs, all, Rep, P, [by/3, liked/4], Cs), forall(member(c(_, C, _), Cs), assertz(C)), nb_setval('$sp_sets', [set(Ks, P)|L0]) ).
sp_changes(N, L, Ws) :- sp_lang(N, L), sp_pass(N, L, Ws, Vs), Vs \== Ws, !.
sp_fires(N, L, A) :- sp_words(A, _, Ws), sp_changes(N, L, Ws), !.
sp_said(N, A0, A) :- sp_words(A0, Pre, Ws), sp_pass(N, Ws, Vs), sp_text(Pre, Vs, A), !.
sp_text(Pre, Ws, A) :- findall(V, ( member(w(K, V0, _), Ws), ( K == line -> V = pp(V0) ; V = V0 ) ), Ts), append(Pre, Ts, Ts1), c_tree(Ts1, Ns), c_text(Ns, A).

%% ---- the proof ---------------------------------------------------------------------------------------------

same_prove(Ns, Ps, Opts, Proofs) :-
    ( member(work(W), Opts) -> true ; W = '.' ), ( member(most(M), Opts) -> true ; M = 1000000 ), sp_ready(Ns),
    findall(Q, ( member(p(Id, L, Fl, Dir, A), Ps), \+ sp_apart(A), sp_words(A, Pre, Ws), ( Q = q(Id, L, Fl, Dir, Pre, Ws) ; L == cpp, sp_seen(Ws, Ws1), Q = q(Id-seen, L, Fl, Dir, Pre, Ws1) ) ), Qs),
    findall(t(N, Id, L, Fl, Dir, A0, A1), ( member(N, Ns), sp_most(M, Qs, N, Id, L, Fl, Dir, Pre, Ws, Vs), sp_text(Pre, Ws, A0), sp_text(Pre, Vs, A1) ), Ts),
    findall(x(L, Fl, Dir, A0, A1), member(t(_, _, L, Fl, Dir, A0, A1), Ts), Xs), same_texts(Xs, Opts, Vs1),
    findall(proof(N, NS, NK, Bad), ( member(N, Ns), findall(I-V, ( nth1(I, Ts, t(N1, _, _, _, _, _, _)), N1 == N, memberchk(I-V, Vs1) ), IVs), findall(x, ( member(_-V0, IVs), memberchk(V0, [same, both]) ), Ss), length(Ss, NS), findall(x, member(_-skip, IVs), Ks), length(Ks, NK),
        findall(bad(Id, V, F), ( member(I-V, IVs), same_bad(V), nth1(I, Ts, t(_, Id, L, _, _, _, _)), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/p/~wb.~w', [W, I, X]) ), Bad) ), Proofs).

same_cases(Ps) :- nb_current('$sp_cases', Ps), !.
same_cases(Ps) :- absolute_file_name('coding/repo/same_cases.pl', F), open(F, read, S), sw_read(S, Ts), close(S), findall(p(Id, L, Fl, A), member(t(case(Id, _, L, Fl, A), _), Ts), Ps), nb_setval('$sp_cases', Ps).

%% two texts of a program each, x(Lang, Flags, Dir, Before, After): what the reference says of the pair, [Number-Verdict, ...],
%% the texts in Work/p/Numbera and b. Verdict same, both (refused both ways), skip, or one of a proof's bad ones
same_texts(Xs, Opts, Vs) :-
    ( member(work(W), Opts) -> true ; W = '.' ), ( member(jobs(J), Opts) -> true ; J = 2 ), memberchk(ref(C, Cxx), Opts), review_sh('mkdir -p ''~w/p''', [W], 5000, _, 0),
    findall(Ln, ( nth1(I, Xs, x(L, Fl, Dir, A0, A1)), ( L == c -> X = c, R = C ; X = cpp, atom_concat(Cxx, ' -stdlib=libc++', R) ), format(atom(F0), '~w/p/~wa.~w', [W, I, X]), format(atom(F1), '~w/p/~wb.~w', [W, I, X]),
        atom_codes(A0, C0), write_file_from_codes(F0, C0), atom_codes(A1, C1), write_file_from_codes(F1, C1), atomic_list_concat(Fl, ' ', FlA), format(atom(Ln), '~w\t~w\t~w\t~w\t~w\t~w\n', [I, F0, F1, Dir, R, FlA]) ), Lns),
    atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/list', [W]), write_file_from_codes(LF, LCs), absolute_file_name('coding/repo/same_prove.sh', Sh),
    ( Lns == [] -> O = '' ; review_sh('sh ~w ''~w'' ''~w'' ~w', [Sh, W, LF, J], 3600000, O, _) ), atomic_list_concat(OLs, '\n', O), findall(I-V, ( member(OL, OLs), atomic_list_concat([IA, V], '\t', OL), atom_number(IA, I) ), Vs0), sort(Vs0, Vs1), same_all(Xs, 1, Vs1, Vs).
%% a pair with no answer is one that was not asked
same_all([], _, _, []).
same_all([_|Xs], I, Vs0, [I-V|Vs]) :- ( Vs0 = [I-V|Vs1] -> true ; V = skip, Vs1 = Vs0 ), I1 is I + 1, same_all(Xs, I1, Vs1, Vs).
same_bad(V) :- memberchk(V, [differs, refused, outside, accepted]).

%% ANOTHER FILE MAY KNOW A TYPE BY ITS NAME, and says it only in the symbol of a function that takes one. So a C++ program is
%% asked about twice: as it is, and with such a function for each class and enumeration that the file or a namespace of it
%% defines. A rule that gives the type another name changes that symbol
sp_seen(Ws, Ws1) :-
    findall(t(K, P), sp_defined(Ws, [], [], K, P), Ts0), sort(Ts0, Ts), Ts \== [],
    findall(X, ( nth1(I, Ts, t(K, P)), atomic_list_concat([seen, I], '_', F), sp_path(P, Ps), append([w(keyword, int, 1), w(name, F, 1), w(mark, '(', 1), w(keyword, K, 1)|Ps], [w(mark, '*', 1), w(mark, ')', 1), w(mark, '{', 1), w(keyword, return, 1), w(number, '0', 1), w(mark, ';', 1), w(mark, '}', 1)], Xs), member(X, Xs) ), Ys), append(Ws, Ys, Ws1).
sp_path([N], [w(name, N, 1)]) :- !.
sp_path([N|Ns], [w(name, N, 1), w(mark, '::', 1)|Ps]) :- sp_path(Ns, Ps).
%% H: the words since the last end of a unit, the nearest first; S: the braces that are open here, in(Name) a namespace's, in an
%% extern "C", and no for any other
sp_defined([w(_, K, _)|Ws], H, S, K1, P) :-
    memberchk(K, [struct, class, union, enum]), \+ memberchk(no, S), \+ memberchk(template, H), \+ H = [enum|_], ( K == enum, Ws = [w(_, C, _)|W1], memberchk(C, [class, struct]) -> true ; W1 = Ws ), W1 = [w(name, N, _), w(_, X, _)|_], memberchk(X, ['{', ':', final]),
    K1 = K, findall(M, member(in(M), S), Ms), reverse([N|Ms], P).
sp_defined([w(_, W, _)|Ws], H, S, K, P) :-
    (   memberchk(W, ['(', '[']) -> H1 = [W|H], S1 = [no|S]
    ;   memberchk(W, [')', ']']) -> H1 = [W|H], ( S = [_|S1] -> true ; S1 = [] )
    ;   W == '{' -> H1 = [], ( H = [M, namespace|_], M \== namespace -> S1 = [in(M)|S] ; H = [_, extern|_] -> S1 = [in|S] ; S1 = [no|S] )
    ;   W == '}' -> H1 = [], ( S = [_|S1] -> true ; S1 = [] )
    ;   W == ';' -> H1 = [], S1 = S
    ;   H1 = [W|H], S1 = S ),
    sp_defined(Ws, H1, S1, K, P).

%% the programs that N changes, M at most
sp_most(M, Qs, N, Id, L, Fl, Dir, Pre, Ws, Vs) :-
    findall(k(Id, L, Fl, Dir, Pre, Ws, Vs), ( nb_setval('$sp_n', 0), member(q(Id, L, Fl, Dir, Pre, Ws), Qs), nb_getval('$sp_n', K), ( K >= M -> !, fail ; true ), sp_lang(N, L), sp_pass(N, L, Ws, Vs), Vs \== Ws, K1 is K + 1, nb_setval('$sp_n', K1) ), Ks),
    member(k(Id, L, Fl, Dir, Pre, Ws, Vs), Ks).

%% a program that prints where a word stands, or what a name is, says something else after any change; a macro's words are
%% not seen here, nor those of a file beside it
sp_apart(A) :- member(W, ['#include "', '__builtin_COLUMN', '__LINE__', '__builtin_LINE', '__FILE__', '__COUNTER__', source_location, typeid, '__PRETTY_FUNCTION__', '#define', '# define', '#if', '#else', '#embed', '__asm', 'asm(', 'import ', '#pragma', '_Pragma']), sub_atom(A, _, _, _, W), !.
