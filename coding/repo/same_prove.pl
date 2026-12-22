%% coding/repo/same_prove.pl -- A RULE IS PROVED BY THE REFERENCE (2.102.0).
%%
%% same_rules.pl says that one form of a program is another of the same
%% meaning. Whoever wrote the rule may be wrong, and most often is by a
%% condition that is too wide. So the reference compiler is asked: a rule's
%% own code (same_write.pl) over a program's plain words makes another text,
%% and both must build, run and print the same. No translator takes part,
%% so a rule refused here is wrong itself, not the program it goes into.
%%
%%   sp_ready(+Names)                  each rule's code, for itself, in this process
%%   sp_fires(+Name, +Lang, +Text)     the rule changes this program's words
%%   sp_said(+Name, +Text, -Text1)     ... and what it makes of them
%%       Name     a rule of same_rules.pl, or Name:I, its I-th condition
%%   same_prove(+Names, +Programs, +Opts, -Proofs)
%%       Programs  [p(Id, c|cpp, Flags, Dir, Text), ...]   Dir: where it stands,
%%                 for what it includes and reads
%%       Opts      work(Dir)     an empty directory
%%                 jobs(J)       programs at a time (2)
%%                 ref(C, Cxx)   the reference's commands
%%                 most(N)       programs a rule at most (all)
%%       Proofs    [proof(Name, Same, Skipped, Bad), ...], Bad [bad(Id, Verdict, File), ...],
%%                 Verdict differs or refused, File the changed text; the one before it
%%                 ends in a where this ends in b

:- use_module('coding/repo/c_forms.pl').
:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/review.pl').

%% the words as they are read here: w(Kind, Word, Line)
sp_rep(tok(w, 3, 2, 1, 3, [keyword-keyword, name-name, mark-mark, number-number], [])-true).
sp_prefix(N, P) :- ( N = R:I -> true ; R = N, I = 1 ), atomic_list_concat([sp, R, I, ''], '_', P).
:- dynamic(sp_loaded/1).
sp_ready(Ns) :-
    sp_rep(Rep),
    forall(( member(N, Ns), sp_prefix(N, P), \+ sp_loaded(P) ), ( assertz(sp_loaded(P)), sw_code([N], all, Rep, P, [pass/2], Cs), forall(member(c(_, C, _), Cs), assertz(C)) )).

sp_words(A, Pre, Ws) :- atom_codes(A, Cs), c_tokens(Cs, Ts), sp_lead(Ts, Pre, Ts1), findall(w(K, T, 1), ( member(T, Ts1), sp_kind(T, K) ), Ws).
%% the directives a file begins with are no part of its first declaration
sp_lead([pp(A)|Ts], [pp(A)|Ps], R) :- !, sp_lead(Ts, Ps, R).
sp_lead(Ts, [], Ts).
sp_kind(T, K) :- ( \+ atom(T) -> K = literal ; c_keyword(T) -> K = keyword ; c_name(T) -> K = name ; atom_codes(T, [C|_]), ( c_digit(C) -> K = number ; memberchk(C, [0'", 0'']) -> K = literal ; K = mark ) ).

sp_pass(N, Ws, Vs) :- sp_prefix(N, P), atom_concat(P, pass, G), Call =.. [G, Ws, Vs], catch(call(Call), _, fail), !.
sp_lang(N, L) :- ( N = R:_ -> true ; R = N ), sw_langs(R, Ls), memberchk(L, Ls).
sp_changes(N, L, Ws) :- sp_lang(N, L), sp_pass(N, Ws, Vs), Vs \== Ws, !.
sp_fires(N, L, A) :- sp_words(A, _, Ws), sp_changes(N, L, Ws), !.
sp_said(N, A0, A) :- sp_words(A0, Pre, Ws), sp_pass(N, Ws, Vs), sp_text(Pre, Vs, A), !.
sp_text(Pre, Ws, A) :- findall(V, member(w(_, V, _), Ws), Ts), append(Pre, Ts, Ts1), c_tree(Ts1, Ns), c_text(Ns, A).

%% ---- the proof ---------------------------------------------------------------------------------------------

same_prove(Ns, Ps, Opts, Proofs) :-
    ( member(work(W), Opts) -> true ; W = '.' ), ( member(jobs(J), Opts) -> true ; J = 2 ), memberchk(ref(C, Cxx), Opts), ( member(most(M), Opts) -> true ; M = 1000000 ),
    sp_ready(Ns), review_sh('mkdir -p ''~w/p''', [W], 5000, _, 0),
    findall(q(Id, L, Fl, Dir, Pre, Ws), ( member(p(Id, L, Fl, Dir, A), Ps), \+ sp_apart(A), sp_words(A, Pre, Ws) ), Qs),
    findall(t(N, Id, L, Fl, Dir, A0, A1), ( member(N, Ns), sp_most(M, Qs, N, Id, L, Fl, Dir, Pre, Ws, Vs), sp_text(Pre, Ws, A0), sp_text(Pre, Vs, A1) ), Ts),
    findall(Ln, ( nth1(I, Ts, t(_, _, L, Fl, Dir, A0, A1)), ( L == c -> X = c, R = C ; X = cpp, atom_concat(Cxx, ' -stdlib=libc++', R) ), format(atom(F0), '~w/p/~wa.~w', [W, I, X]), format(atom(F1), '~w/p/~wb.~w', [W, I, X]),
        atom_codes(A0, C0), write_file_from_codes(F0, C0), atom_codes(A1, C1), write_file_from_codes(F1, C1), atomic_list_concat(Fl, ' ', FlA), format(atom(Ln), '~w\t~w\t~w\t~w\t~w\t~w\n', [I, F0, F1, Dir, R, FlA]) ), Lns),
    atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/list', [W]), write_file_from_codes(LF, LCs), absolute_file_name('coding/repo/same_prove.sh', Sh),
    ( Lns == [] -> O = '' ; review_sh('sh ~w ''~w'' ''~w'' ~w', [Sh, W, LF, J], 3600000, O, _) ), atomic_list_concat(OLs, '\n', O), findall(I-V, ( member(OL, OLs), atomic_list_concat([IA, V], '\t', OL), atom_number(IA, I) ), Vs1),
    findall(proof(N, NS, NK, Bad), ( member(N, Ns), findall(I-V, ( nth1(I, Ts, t(N1, _, _, _, _, _, _)), N1 == N, memberchk(I-V, Vs1) ), IVs), findall(x, member(_-same, IVs), Ss), length(Ss, NS), findall(x, member(_-skip, IVs), Ks), length(Ks, NK),
        findall(bad(Id, V, F), ( member(I-V, IVs), memberchk(V, [differs, refused]), nth1(I, Ts, t(_, Id, L, _, _, _, _)), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/p/~wb.~w', [W, I, X]) ), Bad) ), Proofs).

%% the programs that N changes, M at most
sp_most(M, Qs, N, Id, L, Fl, Dir, Pre, Ws, Vs) :-
    findall(k(Id, L, Fl, Dir, Pre, Ws, Vs), ( nb_setval('$sp_n', 0), member(q(Id, L, Fl, Dir, Pre, Ws), Qs), nb_getval('$sp_n', K), ( K >= M -> !, fail ; true ), sp_lang(N, L), sp_pass(N, Ws, Vs), Vs \== Ws, K1 is K + 1, nb_setval('$sp_n', K1) ), Ks),
    member(k(Id, L, Fl, Dir, Pre, Ws, Vs), Ks).

%% a program that prints where a word stands, or what a name is, says something else after any change; a macro's words are
%% not seen here
sp_apart(A) :- member(W, ['__LINE__', '__FILE__', '__COUNTER__', source_location, typeid, '__PRETTY_FUNCTION__', '#define', '# define', '#if', '#else', '#embed', '__asm', 'asm(', 'import ', '#pragma', '_Pragma']), sub_atom(A, _, _, _, W), !.
