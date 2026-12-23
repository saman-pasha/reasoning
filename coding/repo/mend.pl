%% coding/repo/mend.pl -- THE LOOP MENDS A TRANSLATOR BY ITSELF (2.102.0 to 2.104.0).
%%
%% Given a repository whose program translates C or C++ and is written in
%% Prolog, and programs it gets wrong, this file makes the change that mends
%% them and tests it. No model is called: not for the diagnosis, not for the
%% place, not for the code.
%%
%% What it stands on: a construct that a translator has wrong is often one
%% that the language itself says by another construct, which the translator
%% has right. same_rules.pl holds such rules, same_write.pl writes them as
%% the repository's own code. The steps:
%%
%%   the faults     each program by the reference compiler and by the
%%                  repository's; what is right already is no fault
%%   the place      a program of marks goes through the repository's own
%%                  command, and the clauses that are given it whole say
%%                  where its words stand and in what form (pipeline.pl); of
%%                  these, the one at which the rules mend the most
%%   the conditions a global that has one value while the program's own file
%%                  is read and another for a header; one that tells C++
%%                  from C: both seen in such runs
%%   the rules      each alone, over the faults whose words it changes, with
%%                  the narrowest of its conditions; the fewest, together;
%%                  then each of the others with those
%%   the proof      the reference is asked about each rule: forms beside the
%%                  faults, texts that are no program, the repository's own;
%%                  then about what the rules together make of every one of
%%                  the repository's programs. The answer, the names that
%%                  another file sees and the refusal must be the same
%%   the damage     the repository's own programs, before and after: those
%%                  whose words the rules change; the forms; the texts that
%%                  were refused; and the test script that its last steps
%%                  have their checks in, once in full. A rule that loses one
%%                  goes back to a narrower condition, or out, and what is
%%                  left is measured again. Where one is lost the reference is asked
%%                  whether the rule is wrong there or the translator has
%%                  another fault, which is then kept in Dir/found; the other
%%                  rules are tried on such a program before one is taken
%%                  back
%%   what is left   a fault that stays open is tried in the wider set of forms
%%                  that c_same.pl has: a form that is right names the rule
%%                  that the writer's data lacks
%%
%%   mend(+Repo, +Programs, +Opts, -Mended)
%%       Programs  [p(Id, c|cpp, Flags, Text), ...]
%%       Opts      work(Dir)   an empty directory for this run
%%                 jobs(J)     programs at a time (2)
%%                 rules(Rs)   only these (all)
%%                 pool(N)     how many of the repository's programs at most (all)
%%       Mended    mended(Faults, Ids, Rules, Plan, Lost, Tree)
%%                 Faults   [f(Id, Verdict), ...]     Ids  those now right
%%                 Rules    [Name:I, ...]             Lost [File, ...]
%%                 Tree     the changed copy; Dir/mend.patch is the change
%%   mend_left(+Programs, +Tree, -Hints)     after mend/4: [h(Id, Names), ...]

:- use_module('coding/repo/review.pl').
:- use_module('coding/repo/step.pl').
:- use_module('coding/repo/c_forms.pl').
:- use_module('coding/repo/same_write.pl').
:- use_module('coding/repo/pipeline.pl').
:- use_module('coding/repo/c_same.pl').
:- use_module('coding/repo/same_prove.pl').

mend(Repo0, Ps, Opts, mended(Faults, Ids, Rules, Plan, Lost, Tree)) :-
    absolute_file_name(Repo0, Repo), mend_opt(work('.'), Opts, work(W0)), absolute_file_name(W0, W), mend_opt(jobs(2), Opts, jobs(J)), mend_opt(rules(all), Opts, rules(Only)), mend_opt(pool(100000), Opts, pool(Max)),
    review_target(Repo, T), format(atom(Base), '~w/base', [W]), format(atom(Tree), '~w/tree', [W]),
    review_sh('mkdir -p ''~w'' && cd ''~w'' && tar cf - --exclude=./.git . | (mkdir -p ''~w'' && cd ''~w'' && tar xf -)', [W, Repo, Base, Base], 300000, _, 0),
    nb_setval('$md', md(W, Base, T, J)), nb_setval('$md_n', 0), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', yes),
    mend_say('the faults', []),
    mend_judge(Base, Ps, V0), findall(f(Id, V), ( member(Id-V, V0), V \== ok, V \== invalid ), Faults), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(f(Id, _), Faults) ), Fs),
    length(Ps, NP), length(Fs, NF), mend_say('~w programs, ~w of them wrong or refused', [NP, NF]),
    mend_names(Only, Names), sp_ready(Names), nb_setval('$md_names', Names), nb_setval('$md_wider', 0), nb_setval('$md_repo', Repo), nb_setval('$md_script', new), nb_setval('$md_out', out(none, none)), nb_setval('$md_before', []), findall(L, member(p(_, L, _, _), Fs), Ls0), sort(Ls0, Ls), nb_setval('$md_langs', Ls), mend_fact(langs, Ls),
    ( review_sh('cd ''~w'' && git rev-parse HEAD 2>/dev/null', [Repo], 20000, HA, 0), atom_concat(At, '\n', HA) -> true ; At = none ), mend_fact(commit, At), ( review_sh('cd ''~w'' && test -z "$(git status --porcelain 2>/dev/null)"', [Repo], 20000, _, 0) -> mend_fact(clean, yes) ; mend_fact(clean, no) ),
    mend_plan(Fs, Names, Plan), Plan = plan(PI, Arg, HF, HL, Rep, Own, Lang, Prefix), mend_say('the place: ~w, argument ~w, ~w:~w~n   a word: ~q~n   the program''s own file: ~q; C++: ~q~n   the code''s names: ~w...', [PI, Arg, HF, HL, Rep, Own, Lang, Prefix]),
    mend_rules(Fs, Names, Plan, Rules1, Ids1), length(Ids1, N1), mend_say('the rules ~w: ~w mended', [Rules1, N1]),
    %% the change is one of the languages of what it mends, and touches no program of the other
    findall(L, ( member(Id, Ids1), memberchk(p(Id, L, _, _), Fs) ), Ms0), sort(Ms0, Ms), ( ( Ms == [] ; Ms == Ls ) -> true ; nb_setval('$md_langs', Ms), mend_fact(langs, Ms), mend_say('it mends programs in ~w alone, so no other is changed', [Ms]) ),
    mend_outside(Fs, Rules1, Ids1, Plan),
    mend_checked(Fs, Rules1, Plan, Max, Tree, Rules, Ids, Lost),
    review_sh('cd ''~w'' && diff -ruN base/ tree/ > mend.patch; wc -l < mend.patch', [W], 60000, _, _), mend_keep_facts(Ps, Faults, Ids, Rules, Plan, Lost).

%% what the run found, for the step that is made of it (mend_step.pl): Dir/mended.pl
mend_fact(K, V) :- ( nb_current('$md_facts', L0) -> true ; L0 = [] ), findall(X, ( member(X, L0), X \= (K-_) ), L1), nb_setval('$md_facts', [K-V|L1]).
mend_keep_facts(Ps, Faults, Ids, Rules, Plan, Lost) :-
    nb_getval('$md', md(W, Base, T, _)), nb_getval('$md_out', Out), nb_getval('$md_facts', L), format(atom(F), '~w/mended.pl', [W]), open(F, write, S),
    forall(member(X, [programs-Ps, faults-Faults, mended-Ids, rules-Rules, place-Plan, out-Out, lost-Lost, base-Base, target-T|L]), ( X = K-V, format(S, '~q.~n', [fact(K, V)]) )), close(S).

mend_opt(D, Opts, V) :- functor(D, N, 1), functor(G, N, 1), ( member(G, Opts) -> V = G ; V = D ).
mend_say(F, As) :- get_time(T), ( nb_current('$md_t0', T0) -> true ; T0 = T, nb_setval('$md_t0', T) ), D is T - T0, format(user_error, '[~0f s] ', [D]), format(user_error, F, As), nl(user_error).

%% ---- programs judged -----------------------------------------------------------------------------

%% Id-Verdict of each: ok, invalid (the reference refuses it), refused, wrong. What is not right is run again: a run
%% that a busy machine cut short is no fault. Each tree has a home of its own: a translator may keep what it read
mend_judge(_, [], []) :- !.
mend_judge(Tree, Ps, Vs) :-
    mend_run(Tree, Ps, V1), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id-suspect, V1) ), Again),
    ( Again == [] -> V2 = [] ; mend_run(Tree, Again, V2) ),
    findall(Id-V, ( member(Id-V0, V1), ( V0 == suspect, memberchk(Id-V3, V2) -> true ; V3 = V0 ), ( V3 == suspect -> V = wrong ; V = V3 ) ), Vs).
mend_run(Tree, Ps, Vs) :-
    nb_getval('$md', md(W, _, T, J)), atomic_list_concat(TPs, '/', Tree), last(TPs, TN), format(atom(D), '~w/run_~w', [W, TN]), review_sh('mkdir -p ''~w/p''', [D], 5000, _, 0),
    nb_setval('$rv', rv(D, Tree, none, T, J)), findall(try(Id, itself, Id, L, Fl, [], A), member(p(Id, L, Fl, A), Ps), Ts),
    ( nb_current('$md_id', I0) -> true ; I0 = 0 ), review_write(Ts, D, I0, I1, Its), nb_setval('$md_id', I1), review_fast(Its, Tree, Rs),
    findall(Id-V, ( member(it(N, try(Id, _, _, _, _, _, _)), Its), atom_number(NA, N), ( member([NA, V|_], Rs) -> true ; V = suspect ) ), Vs).
mend_new(W, P, D) :- nb_getval('$md_n', N0), N is N0 + 1, nb_setval('$md_n', N), format(atom(D), '~w/~w~w', [W, P, N]).

%% ---- the rules on this side --------------------------------------------------------------------------

%% (one that holds for a whole program alone changes no compiler: it builds one file of several)
mend_names(Only, Ns) :- sw_names_all(As0), sw_data(Ts), findall(N, ( member(N, As0), \+ member(t(whole(N), _), Ts) ), As), ( Only == all -> Ns = As ; findall(N, ( member(N, As), memberchk(N, Only) ), Ns) ).

%% a program's words with their lines, as the place's are
mend_lined(A, Ws) :- atomic_list_concat(Ls, '\n', A), findall(w(K, T, N), ( nth1(N, Ls, L), atom_codes(L, Cs), c_tokens(Cs, Ts), member(T, Ts), sp_kind(T, K) ), Ws).

%% ---- the place ------------------------------------------------------------------------------------------

mend_mark(cpp, 'namespace qa1 { int qa2 = 3; }\nstruct qa3 { int qa4; };\ntypedef struct { int qa5; } qa6;\nint main() { int qa7 = qa1::qa2; qa3 v, *p = &v; p->qa4 = 1;\n  for (;;) { qa7 += 2; break; } if (qa7 == 5) return 0; return qa7; }\n').
mend_mark(c, 'extern int qa1;\nstruct qa2 { int qa3; };\ntypedef struct { int qa4; } qa5;\nint qa6 = 3;\nint main(void) { int qa7 = 1; struct qa2 v, *p = &v; p->qa3 = 1;\n  for (;;) { qa7 += 2; break; } return qa7; }\n').

mend_plan(Fs, Names, Plan) :-
    nb_getval('$md', md(W, Base, T, _)), format(atom(D), '~w/marks', [W]), absolute_file_name('coding/repo/mend_marks.sh', Marks), review_sh('mkdir -p ''~w/cc'' && printf ''#!/bin/sh\\nexec sh ~w "$@"\\n'' > ''~w/cc/cocolog'' && chmod +x ''~w/cc/cocolog'' && printf ''inline int qz1(int x) { return x + 1; }\\n'' > ''~w/qz.h''', [D, Marks, D, D, D], 5000, _, 0),
    mend_mark(cpp, A), mend_mark(c, C), atom_concat('#include "qz.h"\n', A, B),
    mend_marks_run(D, T, Base, one, cpp, A, [], N1),
    mend_lined(A, Ws), findall(cand(I, PI, Arg, F, L, Rep), ( member(seen(I, PI, Arg, F, L, Ts), N1), once(pipeline_rep(Ts, Ws, Rep)), mend_single(PI, Arg, F, L) ), Cs0), Cs0 = [_|_],
    findall(PI-Arg, member(cand(_, PI, Arg, _, _, _), Cs0), Watch),
    mend_marks_run(D, T, Base, two, cpp, B, Watch, N2), mend_marks_run(D, T, Base, three, c, C, Watch, N3),
    findall(plan(PI, Arg, F, L, Rep, Own, Lang, Pre), ( member(cand(_, PI, Arg, F, L, Rep), Cs0), mend_owns(PI, N2, N3, Own), mend_lang(PI, N2, N3, Lang), mend_prefix(PI, F, Pre) ), Plans),
    length(Plans, NPl), mend_say('~w places are given a whole program', [NPl]),
    ( length(Few, 12), append(Few, _, Fs) -> true ; Few = Fs ), mend_first(Plans, Few, Names, Plan).

%% the place at which the rules mend the most of the faults: the first, where three places after it mend no more; there,
%% of the globals that may say that the program's own file is read, the one under which they mend the most
mend_first(Ps, Fs, Names, Plan) :-
    findall(N:K, ( member(N, Names), sw_wide(N, K) ), Rs), length(Fs, NF), mend_places(Ps, Rs, Fs, NF, 3, 0-none, N1-P1), N1 > 0, P1 = plan(PI, Arg, F, L, Rep, Owns, Lang, Pre),
    (   Owns == [] -> Plan = plan(PI, Arg, F, L, Rep, true, Lang, Pre)
    ;   findall(M-O, ( nth1(I, Owns, O), I =< 10, mend_count(Rs, plan(PI, Arg, F, L, Rep, O, Lang, Pre), Fs, N2), M is -N2 ), MOs0), keysort(MOs0, [M1-O1|_]),
        N3 is -M1, length(Owns, NO), mend_say('~w globals may tell the program''s own file; by ~q: ~w of ~w', [NO, O1, N3, NF]), Plan = plan(PI, Arg, F, L, Rep, O1, Lang, Pre) ).
mend_places([], _, _, _, _, B, B).
mend_places([P|Ps], Rs, Fs, NF, More, N0-P0, B) :-
    (   N0 > 0, ( More =:= 0 ; N0 =:= NF ) -> B = N0-P0
    ;   P = plan(PI, Arg, F, L, Rep, _, Lang, Pre), ( mend_count(Rs, plan(PI, Arg, F, L, Rep, true, Lang, Pre), Fs, N1) -> true ; N1 = 0 ), mend_say('at ~w: ~w of ~w', [PI, N1, NF]),
        ( N0 > 0 -> M1 is More - 1 ; M1 = More ), ( N1 > N0 -> mend_places(Ps, Rs, Fs, NF, M1, N1-P, B) ; mend_places(Ps, Rs, Fs, NF, M1, N0-P0, B) ) ).
mend_count(Rs, P, Fs, N) :- ( mend_tree(Rs, P, Tree) -> true ; P = plan(PI, _, _, _, _, _, _, _), mend_say('the change cannot be put at ~w', [PI]), fail ), mend_judge(Tree, Fs, Vs), findall(x, member(_-ok, Vs), Xs), length(Xs, N).

%% the repository's own command over a program of marks, cocolog's place taken by mend_marks.sh
mend_marks_run(D, T, Base, Nm, L, Text, Watch, Notes) :- mend_marks_run(D, T, Base, Nm, L, Text, '', Watch, [], Notes).
mend_marks_run(D, target(cc(CC, CXX), _, _), Base, Nm, L, Text, Flags, Watch, Names, Notes) :-
    findall(QN, ( member(N1, Names), format(atom(QN), '~q', [N1]) ), QNs), atomic_list_concat(QNs, ',', NsA),
    ( L == cpp -> X = cpp, B = CXX ; X = c, B = CC ), format(atom(F), '~w/~w.~w', [D, Nm, X]), atom_codes(Text, Cs), write_file_from_codes(F, Cs),
    findall(M, ( between(1, 7, I), atom_concat(qa, I, M) ), Ms), atomic_list_concat(Ms, ',', MA), findall(A, ( member(PI-Arg, Watch), format(atom(A), '~q-~w', [PI, Arg]) ), As), atomic_list_concat(As, ',', WA),
    current_prolog_flag(executable, Coco), absolute_file_name('coding/repo', Here),
    review_sh('cd ''~w'' && rm -f ~w.notes && HOME=''~w/h_~w'' MEND_COCOLOG="${COCOLOG:-/nonexistent}/cocolog" && { [ -x "$MEND_COCOLOG" ] || MEND_COCOLOG=''~w''; } && export HOME MEND_COCOLOG && mkdir -p "$HOME" && MEND_HERE=''~w'' MEND_NOTES=''~w/~w.notes'' MEND_MARKS=''~w'' MEND_WATCH="~w" MEND_NAMES="~w" COCOLOG=''~w/cc'' PATH=''~w/cc'':"$PATH" timeout 100 ''~w/~w'' ~w -c ~w.~w -o ~w.o 2>&1 | head -5', [D, Nm, D, Nm, Coco, Here, D, Nm, MA, WA, NsA, D, D, Base, B, Flags, Nm, X, Nm], 110000, O, _),
    format(atom(NF), '~w/~w.notes', [D, Nm]), ( exists_file(NF) -> open(NF, read, S), mend_terms(S, Notes), close(S) ; mend_say('no notes of ~w: ~w', [Nm, O]), Notes = [] ).
%% a written file reads as the clauses it was written from: a clause that does not read is dropped at each load, with no word where
%% the load is another program's
mend_reads_back(F, Cs) :-
    open(F, read, S), catch(mend_terms(S, Ts0), E, ( close(S), mend_say('the written file does not read: ~w', [E]), throw(E) )), close(S), findall(T, ( member(T, Ts0), T \= (:- _) ), Ts), findall(C, member(c(_, C, _), Cs), Es),
    ( Ts =@= Es -> true ; ( nth1(I, Es, X), \+ ( nth1(I, Ts, Y), X =@= Y ) -> true ; X = Ts ), mend_say('the written file reads as other clauses, the first where ~q stands', [X]), throw(error(system_error(written_otherwise(F)), _)) ).

mend_terms(S, Ts) :- read_term(S, T, []), ( T == end_of_file -> Ts = [] ; Ts = [T|R], mend_terms(S, R) ).

%% the predicate has one clause, and that argument is a plain variable in its head
mend_single(N/A, Arg, F, L) :-
    atom_concat(N, '(', NP), review_sh('grep -c -F -- ''~w'' /dev/null; awk -v p=''~w'' ''index($0, p) == 1'' ''~w'' | wc -l', [NP, NP, F], 20000, O, _), atomic_list_concat([_, CA|_], '\n', O), atomic_list_concat(CP, ' ', CA), last(CP, C1), atom_number(C1, 1),
    mend_clause(F, L, T, _), T = (H :- _), functor(H, N, A), arg(Arg, H, V), var(V).
mend_clause(F, L, T, Vs) :- open(F, read, S), mend_skip(L, S), catch(read_term(S, T, [variable_names(Vs)]), _, T = none), close(S).
mend_skip(1, _) :- !.
mend_skip(L, S) :- read_line_to_string(S, _), L1 is L - 1, mend_skip(L1, S).

%% the globals that have one value when a program's own file is read, C or C++, and that no header's read has
mend_owns(PI, Ns, Ns3, Owns) :-
    findall(Gs, member(call(PI, own, Gs), Ns), Os1), findall(Gs, member(call(PI, own, Gs), Ns3), Os2), append(Os1, Os2, [O1|Os]), findall(Gs, member(call(PI, other, Gs), Ns), Xs),
    (   Xs == [] -> Owns = []
    ;   findall(R-nb_current(K, V), ( member(K-V, O1), \+ ( member(G, Os), \+ memberchk(K-V, G) ), \+ ( member(G, Xs), memberchk(K-V, G) ), \+ ( V \== [], sub_atom(V, _, _, _, 'two.') ), ( V == [] -> R = 0 ; R = 1 ) ), Cs), keysort(Cs, Cs1), pairs_values(Cs1, Owns) ).
%% ... and one that tells a C++ program from a C one
mend_lang(PI, N2, N3, Lang) :-
    ( member(call(PI, own, G2), N2), member(call(PI, own, G3), N3), findall(R-(K-V), ( member(K-V, G2), memberchk(K-V3, G3), V \== V3, V \== [], V3 \== [], \+ sub_atom(V, _, _, _, 'two'), ( memberchk(V, [cpp, 'c++', cxx]) -> R = 0 ; R = 1 ) ), Cs), msort(Cs, [_-(K1-V1)|_]) -> Lang = nb_current(K1, V1) ; Lang = true ), !.

%% new names begin as the place's do, with a word that no name there has
mend_prefix(N/_, F, Pre) :-
    ( sub_atom(N, B, _, _, '_') -> B1 is B + 1, sub_atom(N, 0, B1, _, P0) ; P0 = '' ), mend_dir(F, D),
    member(Wd, [alike, same, form, kin, said]), atomic_list_concat([P0, Wd, '_'], Pre), review_sh('grep -l -F -- ''~w'' ''~w''/*.pl | head -1', [Pre, D], 20000, O, _), O == '', !.
mend_dir(F, D) :- atomic_list_concat(Ps, '/', F), append(Ds, [_], Ps), atomic_list_concat(Ds, '/', D).

%% ---- what leaves the compiler beside a program's result -------------------------------------------------------

%% The pass gives some words other names, and a compiler has more readers than its program: a person reads its messages,
%% a debugger the names in the object, another file its symbols. The symbols are the rules' own matter (same_prove.pl). For
%% the messages the command's own predicate gets a door, through which a refused program is told of as it stands and
%% any other in the program's names (same_rules.pl, command/1). The names that go to a debugger are followed through the
%% compiler's calls, and of the predicates that are given such a name by itself the last at which the program's name can be put
%% back, no name made here being left in the object, does so.
mend_outside(Fs, Rs, Ids, Plan) :-
    nb_getval('$md', md(W, _, _, _)), Plan = plan(_, _, F0, _, _, _, _, _), mend_dir(F0, Dir), format(atom(GF), '~w/marks/one.notes.goal', [W]),
    (   catch(read_file_to_codes(GF, Cs), _, fail), atom_codes(GA, Cs), catch(term_to_atom(G, GA), _, fail), mend_conjunct(G, C), arg(I, C, X), ( is_list(X) -> How = list, member(M, X) ; M = X, How = one ), atom(M), sub_atom(M, _, _, 0, 'one.cpp'), functor(C, N, A), mend_first_of(N/A, Dir, _, _)
    ->  Door = door(N/A, I-How), mend_say('the command''s own predicate: ~w, the program its argument ~w', [N/A, I]) ; Door = none, mend_say('the command''s own predicate is not found: a message may say a name made here', []) ),
    nb_setval('$md_out', out(Door, none)),
    (   findall(K-m(P, Os), ( member(P, Fs), P = p(Id, _, _, T), memberchk(Id, Ids), mend_made(Rs, P, Os), Os = [_|_], atom_length(T, K) ), KMs0), keysort(KMs0, KMs1), ( length(KMs, 12), append(KMs, _, KMs1) -> true ; KMs = KMs1 ), findall(P, member(_-m(P, _), KMs), Ps),
        mend_tree(Rs, Plan, Tree), mend_told(Tree, Ps, Rs, Told), member(_-m(P1, Os1), KMs), P1 = p(Id1, _, _, _), member(Id1-M1, Told), memberchk(M1-_, Os1)
    ->  ( mend_exit(P1, Os1, Tree, Rs, Plan, Exit) -> true ; Exit = none, mend_say('no place is found where ~w goes to a debugger as the program''s', [M1]) ), nb_setval('$md_out', out(Door, Exit))
    ;   true ).
mend_conjunct(G, C) :- nonvar(G), ( G = (X, Y) -> ( mend_conjunct(X, C) ; mend_conjunct(Y, C) ) ; G = catch(X, _, _) -> mend_conjunct(X, C) ; compound(G), C = G ).

%% the names that the rules give for the program's own in P, as they come with each run: [Made-Own, ...]
mend_made(Rs, p(_, L, _, T), Os) :-
    sp_words(T, _, Ws), mend_after(Rs, L, Ws, Vs), findall(N, member(w(name, N, _), Ws), Ns0), sort(Ns0, Ns), findall(M, ( member(w(name, M, _), Vs), \+ memberchk(M, Ns) ), Ms0), sort(Ms0, Ms),
    findall(M-N, ( member(M, Ms), member(N, Ns), atom_concat(N, R, M), atom_concat('__', K, R), atom_number(K, _) ), Os).

%% the made names in the object that Tree's compiler makes of each of Ps, with debug information
mend_told(Tree, Ps, Rs, Told) :-
    nb_getval('$md', md(W, _, target(cc(C, CX), _, _), J)), mend_new(W, 'g', D), review_sh('mkdir -p ''~w/p''', [D], 5000, _, 0),
    findall(Ln, ( nth1(I, Ps, P), P = p(_, L, Fl, T), mend_any_made(Rs, P, Ms), Ms \== [], ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/p/~w.~w', [D, I, X]), atom_codes(T, TCs), write_file_from_codes(F, TCs), atomic_list_concat(Fl, ' ', FlA), atomic_list_concat(Ms, ',', MA), format(atom(Ln), '~w\t~w\t~w\t~w\n', [I, F, MA, FlA]) ), Lns),
    (   Lns == [] -> Told = []
    ;   atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/list', [D]), write_file_from_codes(LF, LCs), absolute_file_name('coding/repo/mend_out.sh', Sh), review_sh('sh ~w ''~w'' ~w ~w ''~w'' ''~w'' ~w; rm -rf ''~w''', [Sh, Tree, C, CX, D, LF, J, D], 1800000, O, _),
        atomic_list_concat(OLs, '\n', O), findall(Id-N, ( member(OL, OLs), atomic_list_concat([IA, N], '\t', OL), atom_number(IA, I), nth1(I, Ps, p(Id, _, _, _)) ), Told) ).
mend_any_made(Rs, p(_, L, _, T), Ms) :- sp_words(T, _, Ws), mend_after(Rs, L, Ws, Vs), findall(N, member(w(name, N, _), Ws), Ns0), sort(Ns0, Ns), findall(M, ( member(w(name, M, _), Vs), \+ memberchk(M, Ns) ), Ms0), sort(Ms0, Ms).

%% P's made names, Os, under debug information: the last predicate at which the program's name can be put back
mend_exit(P, Os, Tree, Rs, Plan, Exit) :-
    P = p(_, L, Fl, T), nb_getval('$md', md(W, _, Tg, _)), findall(M, member(M-_, Os), Ms), format(atom(D), '~w/marks', [W]), atomic_list_concat(['-g'|Fl], ' ', FlA), mend_marks_run(D, Tg, Tree, out, L, T, FlA, [], Ms, Notes),
    findall(K-(PI-I), ( member(named(N, PI, I), Notes), K is -N ), Cs0), keysort(Cs0, Cs), Plan = plan(_, _, F0, _, _, _, _, _), mend_dir(F0, Dir), length(Cs, NC), mend_say('~w goes into the object by one of ~w places', [Ms, NC]), nb_getval('$md_out', out(Door, _)),
    nth1(Nth, Cs, _-(PI1-I1)), Nth =< 60, mend_first_of(PI1, Dir, _, _), Exit = shown(PI1, I1), nb_setval('$md_out', out(Door, Exit)), mend_tree(Rs, Plan, T1), nb_setval('$md_out', out(Door, none)), mend_told(T1, [P], Rs, Told1), \+ ( member(_-M1, Told1), ( M1 == none ; memberchk(M1, Ms) ) ), mend_judge(T1, [P], [_-ok]), !,
    mend_say('the program''s name goes back in at ~w, argument ~w', [PI1, I1]).

%% the first clause of a predicate of the place's directory
mend_first_of(N/A, Dir, F, L) :-
    review_sh('cd ''~w'' && grep -n -F -- ''~w('' *.pl /dev/null | awk -v p=''~w('' ''{ t = $0; sub(/^[^:]*:[0-9]*:/, "", t); if (index(t, p) == 1) print }'' | cut -d: -f1,2', [Dir, N, N], 20000, O, _), atomic_list_concat(Ls, '\n', O),
    member(Ln, Ls), atomic_list_concat([FN, LA], ':', Ln), atom_number(LA, L), atomic_list_concat([Dir, '/', FN], F), mend_clause(F, L, T, _), ( T = (H :- _) -> true ; H = T ), callable(H), functor(H, N, A), !.

%% a clause before the predicate's first
mend_put_out(none, _, _, _).
mend_put_out(Out, Pre, Mod, Dir) :-
    ( Out = door(PI, I-How) ; Out = shown(PI, I) ), PI = N/A, mend_first_of(PI, Dir, F, L), findall(V, ( between(1, A, K), C is 0'A + K - 1, atom_codes(V, [C]) ), Vs), atomic_list_concat(Vs, ', ', VA), nth1(I, Vs, VI),
    (   Out = door(_, _) -> ( How == list -> format(atom(One), '~w = [_], ', [VI]) ; One = '' ), format(atom(Cl), '~w(~w) :- ~w~wdoor(~w), !, ~wcommand(~w(~w)).   % one file: refused with other words than its own, it is told of as it stands (library(~w))~n', [N, VA, One, Pre, N, Pre, N, VA, Mod])
    ;   findall(U, ( nth1(K, Vs, V), ( K =:= I -> U = 'Name' ; U = V ) ), Us), atomic_list_concat(Us, ', ', UA), format(atom(Cl), '~w(~w) :- ~wshown(~w, Name), !, ~w(~w).   % the program''s name for one of library(~w)''s~n', [N, VA, Pre, VI, N, UA, Mod]) ),
    format(atom(Tmp), '~w.line', [F]), atom_codes(Cl, NCs), write_file_from_codes(Tmp, NCs),
    review_sh('awk -v n=~w -v f=''~w'' ''NR == n { while ((getline l < f) > 0) print l } { print }'' ''~w'' > ''~w.new'' && rm -f ''~w'' ''~w'' && mv ''~w.new'' ''~w''', [L, Tmp, F, F, F, Tmp, F, F], 30000, _, 0), !.

%% ---- the change put into a copy --------------------------------------------------------------------------------

mend_tree(Rs, Plan, Tree) :- nb_getval('$md', md(W, _, _, _)), mend_new(W, 't', Tree), mend_put(Rs, Plan, Tree).
mend_put(Rs, plan(_, Arg, F0, L, Rep, Own0, Lang, Pre), Tree) :-
    nb_getval('$md', md(_, Base, _, _)), review_sh('rm -rf ''~w'' && cp -al ''~w'' ''~w''', [Tree, Base, Tree], 120000, _, 0),
    atom_concat(Base, Rel, F0), atom_concat(Tree, Rel, F), mend_dir(F, D), sub_atom(Pre, 0, _, 1, Mod),
    %% the rules' file
    nb_getval('$md_out', out(Door, Exit)), ( Door == none -> Ro1 = [] ; Ro1 = [door/1, command/1] ), ( Exit == none -> Ro2 = Ro1 ; Ro2 = [shown/2|Ro1] ),
    %% no fault of C, no change to C; none of C++, none to C++
    nb_getval('$md_langs', Langs), ( Langs = [La], Lang \== true -> ( La == cpp -> G9 = Lang ; G9 = (\+ Lang) ), ( Own0 == true -> Own = G9 ; Own = (Own0, G9) ) ; Own = Own0 ),
    sw_code(Rs, Langs, Rep-Lang, Pre, [pass/2|Ro2], Cs), sw_text(Cs, Code), mend_head(Rs, Mod, Head0), ( Door == none -> Head = Head0 ; atom_codes(':- use_module(library(process)).   % proc_run/4, for the command that runs again\n', DCs), append(Head0, DCs, Head) ), append(Head, Code, All), format(atom(NewF), '~w/~w.pl', [D, Mod]), write_file_from_codes(NewF, All), mend_reads_back(NewF, Cs),
    %% the place's clause: its words are the pass's
    mend_clause(F, L, (H :- _), Vs), arg(Arg, H, V), member(Nm = V1, Vs), V1 == V, !, atom_concat(Nm, 'R', Nm1), \+ memberchk(Nm1 = _, Vs),
    review_sh('sed -n ''~wp'' ''~w''', [L, F], 10000, Line0, _), ( sub_atom(Line0, Line1, '\n') -> Line = Line1 ; Line = Line0 ),
    sub_atom(Line, B, Len, _, Nm), \+ ( B > 0, B0 is B - 1, sub_atom(Line, B0, 1, _, C0), mend_word(C0) ), E is B + Len, \+ ( sub_atom(Line, E, 1, _, C1), mend_word(C1) ), !,
    sub_atom(Line, 0, B, _, L1), sub_atom(Line, E, _, 0, L2), sub_atom(L2, NB, 2, _, ':-'), !, NE is NB + 2, sub_atom(L2, 0, NE, _, L3), sub_atom(L2, NE, _, 0, L4),
    ( Own == true -> format(atom(G), '~wpass(~w, ~w)', [Pre, Nm1, Nm]) ; format(atom(G), '( ~q -> ~wpass(~w, ~w) ; ~w = ~w )', [Own, Pre, Nm1, Nm, Nm, Nm1]) ),
    ( sub_atom(L4, _, 1, _, C4), C4 \== ' ' -> atom_concat('\n   ', L4, Rest) ; Rest = '' ),
    format(atom(New), '~w~w~w~n    ~w,   % a form that the language says by another is that one (library(~w))~w~n', [L1, Nm1, L3, G, Mod, Rest]), format(atom(Tmp), '~w.line', [F]), atom_codes(New, NCs), write_file_from_codes(Tmp, NCs),
    review_sh('awk -v n=~w -v f=''~w'' ''NR == n { while ((getline l < f) > 0) print l; next } { print }'' ''~w'' > ''~w.new'' && rm -f ''~w'' ''~w'' && mv ''~w.new'' ''~w''', [L, Tmp, F, F, F, Tmp, F, F], 30000, _, 0),
    %% ... and its file is loaded where the place's own is, or by the place's own
    atomic_list_concat(FPs, '/', F), last(FPs, FN), atom_concat(FB, '.pl', FN),
    review_sh('grep -n -F -- ''use_module(library(~w))'' ''~w''/*.pl /dev/null | grep '':[0-9]*:[[:space:]]*:-'' | head -1', [FB, D], 20000, O, _),
    ( atomic_list_concat([UF, UL|_], ':', O), UF \== '' -> true ; UF = F, UL = 0 ),
    review_sh('awk -v n=~w ''n == 0 && NR == 1 { print ":- use_module(library(~w))." } { print } NR == n { print ":- use_module(library(~w))." }'' ''~w'' > ''~w.new'' && rm -f ''~w'' && mv ''~w.new'' ''~w''', [UL, Mod, Mod, UF, UF, UF, UF, UF], 30000, _, 0),
    mend_put_out(Door, Pre, Mod, D), mend_put_out(Exit, Pre, Mod, D), !.
sub_atom(A, B, E) :- atom_concat(B, E, A), !.
mend_word(C) :- char_code(C, K), ( c_word_start(K) ; c_digit(K) ), !.

%% what the file says of itself: each rule in the language's words
mend_head(Rs, Mod, Cs) :-
    findall(L, ( member(N:_, Rs), sw_why(N, Ws), nth1(I, Ws, Wy), ( I =:= 1 -> format(atom(L), '%%   ~w~t~18|~w~n', [N, Wy]) ; format(atom(L), '%%~t~18|~w~n', [Wy]) ) ), Ls), atomic_list_concat(Ls, LA),
    nb_getval('$md_out', out(Door, Exit)), ( Door == none -> DA = '' ; DA = '%% A program that is refused after its words were changed is told of as it stands: the same command runs again without this\n%% file''s rules, and that is the answer (door/1, command/1). Any other answer says the program''s names, not those made here.\n' ), ( Exit == none -> EA = '' ; EA = '%% A debugger is told the program''s names (shown/2).\n' ),
    format(codes(Cs), '%% ~w.pl -- FORMS THAT THE LANGUAGE SAYS BY OTHERS: each rule writes one form of a program''s words as another of the~n%% same meaning, before the words are parsed. Written by the reasoning loop (coding/repo/mend.pl); no word of a rule''s~n%% clause is a program''s: a form is known by its shape.~n~w~w~w~n', [Mod, LA, DA, EA]).

%% ---- the rules chosen --------------------------------------------------------------------------------------------

%% each alone, over the faults whose words it changes, with the narrowest of its conditions that mends the most; then
%% the fewest that mend what all do, together
mend_rules(Fs, Names, Plan, Rules, Ids) :-
    findall(p(Id, L, Fl, A)-Ws, ( member(p(Id, L, Fl, A), Fs), sp_words(A, _, Ws) ), FWs),
    findall(R-Ok, ( member(N, Names), sw_wide(N, K), findall(M-(I-Oks), ( between(1, K, I), mend_alone(N:I, FWs, Plan, Oks), length(Oks, L0), M is -L0 ), MIs), keysort(MIs, [M1-(I1-Ok)|_]), M1 < 0, R = N:I1 ), ROs),
    ROs \== [], mend_cover(ROs, [], Cs), findall(N:I, ( member(N, Names), member(N:I, Cs) ), R1), mend_again(Fs, R1, Plan, I1),
    findall(N:I, ( member(N, Names), \+ memberchk(N:_, R1), sw_wide(N, K), between(1, K, I) ), Rest), sp_ready(Rest), mend_more(Rest, Fs, FWs, Names, Plan, R1, I1, Rules, Ids).
mend_alone(R, FWs, Plan, Ok) :-
    sp_ready([R]), findall(P, ( member(P-Ws, FWs), P = p(_, L, _, _), sp_changes(R, L, Ws) ), Hit), Hit \== [], mend_tree([R], Plan, Tree), mend_judge(Tree, Hit, Vs),
    findall(Id, member(Id-ok, Vs), Ok), length(Hit, NH), length(Ok, NO), mend_say('~w alone: ~w of the ~w it changes', [R, NO, NH]).

%% a rule that mends nothing alone may do so after another: each of the rest with those taken, over what is still open
mend_more([], _, _, _, _, Rs, Ids, Rs, Ids).
mend_more([R|Rest], Fs, FWs, Names, Plan, Rs9, Ids0, Rs, Ids) :-
    R = N:_, findall(M0:J0, ( member(M0:J0, Rs9), M0 \== N ), Rs0), findall(P, ( member(P-Ws, FWs), P = p(Id, L, _, _), \+ memberchk(Id, Ids0), mend_after(Rs0, L, Ws, Ws1), sp_changes(R, L, Ws1) ), Hit),
    (   Hit \== [], findall(M:J, ( member(M, Names), member(M:J, [R|Rs0]) ), R1), mend_tree(R1, Plan, Tree), mend_judge(Tree, Hit, Vs), findall(Id, member(Id-ok, Vs), New), New \== []
    ->  length(New, NN), mend_say('~w with them: ~w more', [R, NN]), append(Ids0, New, Ids1), findall(S, ( member(S, Rest), S \= (N:_) ), Rest1), mend_more(Rest1, Fs, FWs, Names, Plan, R1, Ids1, Rs, Ids)
    ;   mend_more(Rest, Fs, FWs, Names, Plan, Rs9, Ids0, Rs, Ids) ).

%% a program's words as those taken leave them: a rule may have a place only then
mend_after([], _, Ws, Ws).
mend_after([R|Rs], L, Ws0, Ws) :- ( sp_lang(R, L), sp_pass(R, L, Ws0, Ws1) -> true ; Ws1 = Ws0 ), mend_after(Rs, L, Ws1, Ws).

%% the fewest rules that mend what all of them mend: each time the one that adds the most
mend_cover(NOs, Done, Ns) :-
    findall(M-N, ( member(N-Ok, NOs), subtract(Ok, Done, New), length(New, K), M is -K ), KNs), keysort(KNs, [M1-N1|_]),
    ( M1 =:= 0 -> Ns = [] ; memberchk(N1-Ok1, NOs), append(Ok1, Done, D1), Ns = [N1|R], mend_cover(NOs, D1, R) ).

%% ---- the damage ---------------------------------------------------------------------------------------------------

%% first the rules themselves, by the reference alone, over the programs they change and the forms beside the faults;
%% then the repository's programs, before and after, and the forms beside the faults, before and after
mend_checked(Fs, Rs0, Plan, Max, Tree, Rules, Ids, Lost) :-
    sp_ready(Rs0), nb_getval('$md', md(W, Base, _, _)), format(atom(Tree), '~w/tree', [W]),
    mend_pool(Base, Rs0, Max, List, NAll), length(List, NL), mend_say('~w of the repository''s ~w programs have words that the rules change', [NL, NAll]), mend_fact(pool, NL/NAll),
    mend_beside(Fs, Rs0, Bs0), length(Bs0, NB), mend_broken(Fs, Rs0, Xs), length(Xs, NX), mend_say('~w forms beside the faults have such words too, and ~w programs that are one of them with a word taken out', [NB, NX]), append(Bs0, Xs, Bs),
    mend_proved(Rs0, List, Bs0, Xs, Rs1), Rs1 \== [],
    mend_put(Rs1, Plan, Tree), mend_judge(Tree, Fs, V1), findall(Id, member(Id-ok, V1), Ids2), mend_before(List, B), findall(E, ( member(E, List), E = l(F, _, _, _), \+ ( memberchk(F-X, B), memberchk(X, [late, link]) ) ), List1), mend_pool_run(Tree, List1, A), mend_judge_all(Base, Bs, BB), mend_judge_all(Tree, Bs, BA),
    mend_compared(Fs, Rs1, Ids2, Plan, Max, Tree, List1, B, A, Bs, BB, BA, Rules, Ids, Lost).

%% what the repository's compiler makes of its programs, each run once; with MEND_CACHE, a directory, once for a commit
mend_before(List, B) :-
    nb_getval('$md_before', B9), nb_getval('$md', md(_, Base, _, _)), ( B9 == [], mend_cache(CF), exists_file(CF) -> open(CF, read, S), mend_terms(S, B0), close(S) ; B0 = B9 ), findall(E, ( member(E, List), E = l(F, _, _, _), \+ memberchk(F-_, B0) ), New),
    mend_pool_run(Base, New, B1), append(B0, B1, B2), nb_setval('$md_before', B2), ( New \== [], mend_cache(CF1) -> open(CF1, write, S1), forall(member(X, B2), format(S1, '~q.~n', [X])), close(S1) ; true ), findall(F-V, ( member(l(F, _, _, _), List), memberchk(F-V, B2) ), B).

mend_cache(F) :- getenv('MEND_CACHE', D), D \== '', nb_getval('$md_facts', L), memberchk(commit-At, L), At \== none, memberchk(clean-yes, L), format(atom(F), '~w/before-~w.pl', [D, At]).

mend_again(Fs, Rs, Plan, Ids) :- mend_tree(Rs, Plan, T), mend_judge(T, Fs, Vs), findall(Id, member(Id-ok, Vs), Ids), length(Ids, L), mend_say('with ~w ~w are mended', [Rs, L]).

%% what a rule has lost: it goes back to its next narrower condition, or out where it has none, and only the programs it
%% had changed are run again
mend_compared(Fs, Rs, Ids0, Plan, Max, Tree, List, B0, A0, Bs, BB, BA, Rules, Ids, Lost) :-
    mend_sure(Tree, List, B0, A0, B, A), mend_changed(B, A, Ds0), mend_not_better(Ds0, List, B, A, Ds), length(Ds, ND), length(Ds0, N0), NG is N0 - ND,
    mend_say('of the repository''s programs ~w are the reference''s now and were not, ~w are not as they were: ~w', [NG, ND, Ds]), mend_fact(pool_better, NG),
    mend_both(BB, BA, Zs), findall(Id, ( member(z(Id, V, ok), Zs), V \== ok ), Gb), findall(Id, ( member(z(Id, ok, V), Zs), V \== ok ), Lb), length(Gb, NGb), length(Lb, NLb),
    findall(x, ( member(z(_, V, _), Zs), \+ memberchk(V, [invalid, told, taken]) ), Vx), length(Vx, NV), length(Zs, NZ), NI is NZ - NV, findall(Id-V, ( member(z(Id, V, taken), Zs), memberchk(V, [invalid, told]) ), Lt0), length(Lt0, NL0),
    mend_refusals(Lt0, Bs, Rs, Lt), length(Lt, NLt), NLu is NL0 - NLt, mend_fact(let_pass, NLu),
    mend_say('of ~w forms beside the faults ~w are right now and were not, ~w were and are not: ~w', [NV, NGb, NLb, Lb]), mend_fact(forms, NGb/NV), mend_fact(forms_lost, Lb),
    mend_say('of ~w texts that the reference refuses ~w lose their refusal: ~w; ~w that were refused for another reason than the reference''s are built now', [NI, NLt, Lt, NLu]), mend_fact(refused, NI),
    findall(Id, member(z(Id, refused, wrong), Zs), Wb), length(Wb, NWb), mend_say('of the forms that were refused ~w are built wrong now: ~w', [NWb, Wb]), mend_fact(forms_worse, Wb),
    mend_blame(Ds, List, Lb, Bs, Rs, Lb1, Theirs),
    (   Ds == [], Lb1 == [], Lt == [], NLb =< NGb -> mend_script(Rs, Plan, Tree, Out)
    ;   Lt == [], mend_wider(Theirs, Rs, Plan, R2) -> Out = wider(R2)
    ;   append(Lb, Lt, Lo), findall(Ns, ( member(F, Ds), memberchk(l(F, _, _, Ns), List) ; member(Id, Lo), memberchk(p(Id, L, _, T), Bs), findall(N, ( member(N:I, Rs), sp_fires(N:I, L, T) ), Ns) ), Nss),
        ( mend_alone(Ds, List, Lb1-Lt, Bs, Rs, Plan, B, Out), Out \== [] -> true ; mend_culprits(Nss, Rs, Out) ) ),
    (   Out == [] -> Rules = Rs, Ids = Ids0, Lost = []
    ;   Out = wider(R2) -> mend_checked(Fs, R2, Plan, Max, Tree, Rules, Ids, Lost)
    ;   mend_less(Rs, Out, R1), mend_say('taken back: ~w; left: ~w', [Out, R1]), R1 \== [],
        mend_again(Fs, R1, Plan, Ids1), Ids1 \== [], mend_put(R1, Plan, Tree),
        findall(l(F, Fl, L, Ns1), ( member(l(F, Fl, L, Ns), List), member(N:_, Out), memberchk(N, Ns), findall(M, ( member(M, Ns), memberchk(M:_, R1) ), Ns1) ), Some0), sort(Some0, Some),
        mend_pool_run(Tree, Some, A1), mend_newer(A, A1, A2), mend_judge_all(Tree, Bs, BA1),
        mend_compared(Fs, R1, Ids1, Plan, Max, Tree, List, B, A2, Bs, BB, BA1, Rules, Ids, Lost) ).
%% the verdicts before and after, by program
mend_both([], _, []).
mend_both([Id-V|BB], BA, [z(Id, V, W)|Zs]) :- ( BA = [Id-W|BA1] -> true ; BA1 = BA, ( memberchk(Id-W, BA) -> true ; W = suspect ) ), mend_both(BB, BA1, Zs).
%% of texts that the reference refuses and that are built now those that lose something: the refusal was in the reference's own
%% words, or a rule has made a program of the text. The others were refused for a fault that is mended now, and the compiler has
%% no word for what is wrong in them in any form
mend_refusals([], _, _, []) :- !.
mend_refusals(Lt0, Bs, Rs, Lt) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'e', D), review_sh('mkdir -p ''~w''', [D], 5000, _, 0),
    forall(( nth1(I, Lt0, Id-_), memberchk(p(Id, L, _, A), Bs) ), ( sp_words(A, Pre, Ws), mend_after(Rs, L, Ws, Ws1), sp_text(Pre, Ws1, T), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/~w.~w', [D, I, X]), atom_codes(T, Cs), write_file_from_codes(F, Cs) )),
    review_sh('cd ''~w'' && ls | xargs -P ~w -I{} sh -c ''case {} in (*.c) c="~w" ;; (*) c="~w" ;; esac; timeout 30 $c -w -fsyntax-only {} > /dev/null 2>&1 && basename {} | cut -d. -f1''; rm -rf ''~w''', [D, J, C, Cxx, D], 600000, O, _),
    atomic_list_concat(Ls, '\n', O), findall(Id, ( nth1(I, Lt0, Id-V), ( V == told -> true ; member(L, Ls), atom_number(L, I) -> true ) ), Lt).
%% ... with what the compiler makes of those that the reference refuses: told or invalid where it refuses them too, in the
%% reference's words or for another reason, or taken
mend_judge_all(Tree, Ps, Vs) :- setenv('REVIEW_REFUSED', 1), mend_judge(Tree, Ps, Vs), setenv('REVIEW_REFUSED', 0).

%% ---- the repository's own test script -----------------------------------------------------------------------------

%% where the steps of the repository have one (step.pl): all of its checks over Tree once, in parts; one that is red alone too,
%% and green over the repository's own compiler, is lost. The rules at fault: those without which it is green. A script may
%% write into the tree it stands in, so it runs in copies
mend_script(Rs, Plan, Tree, Out) :-
    nb_getval('$md_script', S0), ( S0 == new -> mend_script_of(S) ; S = S0 ), nb_getval('$md', md(W, Base, _, J)),
    (   S == none -> Out = []
    ;   S = script(Sc, Ck, Todo),
        (   Todo == all
        ->  mend_new(W, 'h', H0), mend_new(W, 'c', D), mend_copy(Tree, Q), findall(run(Q, H, I, J, ''), ( between(1, J, I), format(atom(H), '~w/~w', [H0, I]) ), Cs), step_run(D, Sc, Ck, Cs, J, Os), review_sh('rm -rf ''~w''', [Q], 60000, _, _), findall(T, ( member(O, Os), step_failed(O, Ts), member(T, Ts) ), Fl0),
            findall(x, ( member(O, Os), atomic_list_concat(Ls, '\n', O), member(L, Ls), sub_atom(L, 0, 3, _, 'ok ') ), Oks), length(Oks, NOk), length(Fl0, NF0), mend_say('~w: ~w checks green, ~w red in parts', [Sc, NOk, NF0]),
            mend_script_red(Fl0, Tree, Sc, Ck, Fl1), mend_script_red(Fl1, Base, Sc, Ck, Fb), findall(T, ( member(T, Fl1), \+ memberchk(T, Fb) ), Fl)
        ;   mend_script_red(Todo, Tree, Sc, Ck, Fl) ),
        length(Fl, NF), mend_say('~w of its checks are red now and were green: ~w', [NF, Fl]), nb_setval('$md_script', script(Sc, Ck, Fl)), ( Fl == [] -> Out = [] ; mend_script_rules(Fl, Rs, Plan, Sc, Ck, Out) ) ).
mend_script_of(S) :-
    nb_getval('$md_repo', Repo),
    ( step_form(Repo, 5, form(_, _, Ps, _)), member(checks(Sc, _, Ls, Fs), Ps), member(L, Ls), \+ sub_atom(L, 0, 1, _, '#'), step_names(L, Fs, [_|_]) -> atomic_list_concat([Ck|_], ' ', L), S = script(Sc, Ck, all) ; S = none ), nb_setval('$md_script', S).
%% of these checks those that are red alone over Tree
mend_script_red([], _, _, _, []) :- !.
mend_script_red(Ts, Tree, Sc, Ck, Red) :-
    nb_getval('$md', md(W, _, _, J)), mend_new(W, 'h', H0), mend_new(W, 'c', D), mend_copy(Tree, Qt), findall(run(Qt, H, 1, 1, Wd), ( nth1(I, Ts, T), step_check_word(T, Wd), format(atom(H), '~w/~w', [H0, I]) ), Cs), step_run(D, Sc, Ck, Cs, J, Os),
    findall(T, ( nth1(I, Ts, T), nth1(I, Os, O), step_failed(O, Fs), memberchk(T, Fs) ), Red), review_sh('rm -rf ''~w'' ''~w''', [H0, Qt], 60000, _, _).
mend_copy(Tree, Q) :- nb_getval('$md', md(W, _, _, _)), mend_new(W, 'q', Q), review_sh('cp -a ''~w'' ''~w''', [Tree, Q], 120000, _, 0).
mend_script_rules(Fl, Rs, Plan, Sc, Ck, Out) :-
    nb_getval('$md', md(W, _, _, J)), mend_new(W, 'h', H0), mend_new(W, 'c', D),
    findall(R-Tr, ( member(R, Rs), findall(Q, ( member(Q, Rs), Q \== R ), Qs), Qs \== [], mend_tree(Qs, Plan, Tr0), mend_copy(Tr0, Tr) ), RTs), findall(r(R, T, Tr), ( member(R-Tr, RTs), member(T, Fl) ), Ks),
    findall(run(Tr, H, 1, 1, Wd), ( nth1(I, Ks, r(_, T, Tr)), step_check_word(T, Wd), format(atom(H), '~w/~w', [H0, I]) ), Cs), step_run(D, Sc, Ck, Cs, J, Os), review_sh('rm -rf ''~w''', [H0], 60000, _, _), forall(member(_-Tr, RTs), review_sh('rm -rf ''~w''', [Tr], 60000, _, _)),
    findall(R, ( member(R, Rs), once(( nth1(I, Ks, r(R, T, _)), nth1(I, Os, O), step_failed(O, Fs), \+ memberchk(T, Fs), sub_atom(O, _, _, _, T) )) ), Out0), ( Out0 == [] -> Out = Rs ; Out = Out0 ).

%% who is at fault where a program is lost: the reference is asked of the rules' own text there. Where that is another
%% program the rule is (Ours). Where it is the same and the translator, without the rules, gets that text wrong too, the
%% rules have only uncovered a fault it had (Theirs): the text is kept in Dir/found, a fault for the next run. A program of
%% the repository is lost all the same, a form that nobody wrote is not
mend_blame(Ds, List, Lb, Bs, Rs, Ours, Theirs) :-
    nb_getval('$md', md(W, Base, _, _)),
    findall(p(F, L, Fl, Dir, A), ( member(F, Ds), memberchk(l(F, Fl, L, _), List), atomic_list_concat([Base, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), mend_dir(P, Dir) ), Ps1),
    findall(p(Id, L, Fl, W, A), ( member(Id, Lb), memberchk(p(Id, L, Fl, A), Bs) ), Ps2), append(Ps2, Ps1, Ps0), length(Ps0, NP), ( NP > 40 -> length(Ps, 40), append(Ps, _, Ps0) ; Ps = Ps0 ),
    findall(p(Id, L, Fl, T), ( member(P, Ps), P = p(Id, L, Fl, _, A), mend_right(P, Rs), sp_words(A, Pre, Ws), mend_after(Rs, L, Ws, Ws1), sp_text(Pre, Ws1, T) ), Qs),
    mend_judge(Base, Qs, Vs), findall(Id, ( member(p(Id, L, _, T), Qs), memberchk(Id-V, Vs), memberchk(V, [wrong, refused]), mend_keep(W, L, T, K), mend_say('   ~w: right by the language, and the translator has a fault of its own there (~w): ~w', [Id, V, K]) ), Ids),
    findall(p(Id, L, Fl, A), ( member(p(Id, L, Fl, _, A), Ps), memberchk(Id, Ids) ), Theirs), findall(Id, ( member(Id, Lb), \+ memberchk(Id, Ids) ), Ours).
%% such a fault may have its own sentence of the language: the rules not yet taken, and the wider conditions of those taken,
%% are tried after the others over what those lost, before one of them is taken back. Twice in a run at most, as the whole check begins again
mend_wider(Theirs, Rs, Plan, R2) :-
    Theirs \== [], nb_getval('$md_wider', K), K < 2, K1 is K + 1, nb_setval('$md_wider', K1), nb_getval('$md_names', Names),
    findall(P-Ws, ( member(P, Theirs), P = p(_, _, _, A), sp_words(A, _, Ws) ), TWs),
    findall(N:I, ( member(N, Names), sw_wide(N, W), between(1, W, I), \+ ( member(N:J, Rs), I =< J ) ), Rest), sp_ready(Rest),
    mend_back(Rest, TWs, Names, Plan, Rs, R2, Back), Back \== [], length(Back, NB), length(Theirs, NT), mend_say('with ~w ~w of the ~w are right again: the check begins anew', [R2, NB, NT]).
%% each time the rule that gives back the most; of those that give as much, the one that changes the fewest of the
%% repository's programs
mend_back(Rest, TWs, Names, Plan, Rs0, Rs, Back) :-
    findall(M-t(R, R1, New), ( member(R, Rest), mend_gives(R, TWs, Names, Plan, Rs0, R1, New), length(New, K), M is -K ), Ts0), keysort(Ts0, Ts),
    (   Ts = [M1-_|_] -> findall(T, member(M1-T, Ts), Bs0), mend_narrow(Bs0, [], Bs), mend_smallest(Bs, t(R, R1, New)), mend_say('~w gives ~w back', [R, New]),
        findall(P-Ws, ( member(P-Ws, TWs), P = p(Id, _, _, _), \+ memberchk(Id, New) ), TW1), findall(S, ( member(S, Rest), S \== R ), Rest1),
        ( TW1 == [] -> Rs = R1, Back = New ; mend_back(Rest1, TW1, Names, Plan, R1, Rs, Back1), append(New, Back1, Back) )
    ;   Rs = Rs0, Back = [] ).
mend_gives(R, TWs, Names, Plan, Rs0, R1, New) :-
    R = N:_, findall(M:J, ( member(M:J, Rs0), M \== N ), Rs9), findall(P, ( member(P-Ws, TWs), P = p(_, L, _, _), mend_after(Rs9, L, Ws, Ws1), sp_changes(R, L, Ws1) ), Hit), Hit \== [],
    findall(M:J, ( member(M, Names), member(M:J, [R|Rs9]) ), R1), mend_tree(R1, Plan, Tree), mend_judge(Tree, Hit, Vs), findall(Id, member(Id-ok, Vs), New), New \== [].
%% of one rule's conditions the narrowest
mend_narrow([], _, []).
mend_narrow([T|Ts], Seen, Ns) :- T = t(N:_, _, _), ( memberchk(N, Seen) -> Ns = Ns1 ; Ns = [T|Ns1] ), mend_narrow(Ts, [N|Seen], Ns1).
mend_smallest([T], T) :- !.
mend_smallest(Ts, T) :-
    findall(R, member(t(R, _, _), Ts), Rs), nb_getval('$md', md(_, Base, _, _)), mend_pool(Base, Rs, 1000000, List, _),
    findall(K-I, ( nth1(I, Ts, t(N:_, _, _)), findall(x, ( member(l(_, _, _, Ns), List), memberchk(N, Ns) ), Xs), length(Xs, K) ), KIs), keysort(KIs, [K1-I1|_]), nth1(I1, Ts, T), T = t(R1, _, _),
    length(Ts, NT), mend_say('of ~w rules that give as much ~w is the smallest: ~w programs', [NT, R1, K1]).
%% each rule that changes the program makes the same one of it, by the reference
mend_right(P, Rs) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), _)), P = p(Id, _, _, _, _), mend_new(W, 'b', D), same_prove(Rs, [P], [work(D), jobs(1), ref(C, Cxx)], Prs),
    forall(( member(proof(R, _, _, Bad), Prs), member(bad(_, V, F), Bad) ), mend_say('   ~w: ~w is not the language''s there (~w: ~w)', [Id, R, V, F])),
    \+ ( member(proof(_, _, K, Bad), Prs), ( K > 0 ; Bad \== [] ) ), member(proof(_, S, _, _), Prs), S > 0, !.
mend_keep(W, L, T, F) :-
    review_sh('mkdir -p ''~w/found'' && ls ''~w/found'' | wc -l', [W, W], 5000, O, _), atomic_list_concat([NA|_], '\n', O), atomic_list_concat(Xs, ' ', NA), member(X, Xs), atom_number(X, N0), !, N is N0 + 1,
    ( L == c -> E = c ; E = cpp ), format(atom(F), '~w/found/~w.~w', [W, N, E]), atom_codes(T, Cs), write_file_from_codes(F, Cs).

mend_changed(B, A, Ds) :- findall(F, ( member(F-X, B), \+ memberchk(X, [link, late]), memberchk(F-Y, A), Y \== X ), Ds).

%% each that seems changed is run again alone, in both: what a call of sixteen says of one may be another's doing
mend_sure(Tree, List, B0, A0, B, A) :-
    mend_changed(B0, A0, Ds), findall(E, ( member(E, List), E = l(F, _, _, _), memberchk(F, Ds) ), Es), length(Es, N), mend_say('~w seem changed: each again, alone', [N]),
    nb_getval('$md', md(_, Base, _, _)), setenv('MEND_ALONE', 1), mend_pool_run(Base, Es, B1), mend_pool_run(Tree, Es, A1), setenv('MEND_ALONE', 0),
    mend_newer(B0, B1, B), mend_newer(A0, A1, A).
mend_newer(Rs, Ns, Us) :- findall(F-V, ( member(F-V0, Rs), ( memberchk(F-V1, Ns) -> V = V1 ; V = V0 ) ), Us).

mend_less([], _, []).
mend_less([N:I|Rs], Out, R1) :- ( \+ memberchk(N:I, Out) -> R1 = [N:I|R2] ; I > 1 -> J is I - 1, R1 = [N:J|R2] ; R1 = R2 ), mend_less(Rs, Out, R2).

%% the rules that lose one of those programs when they are alone, by running them
mend_alone(Ds, List, Lb-Lt, Bs, Rs, Plan, B, Out) :- findall(R, ( member(R, Rs), mend_loses(R, Ds, List, Lb-Lt, Bs, Plan, B) ), Out).
mend_loses(R, Ds, List, Lb-Lt, Bs, Plan, B) :-
    R = N:_, findall(l(F, Fl, L, Ns), ( member(F, Ds), member(l(F, Fl, L, Ns), List), memberchk(N, Ns) ), Es), findall(P, ( member(Id, Lb), member(P, Bs), P = p(Id, L, _, T), sp_fires(R, L, T) ), Ps), findall(P, ( member(Id, Lt), member(P, Bs), P = p(Id, L, _, T), sp_fires(R, L, T) ), Qs),
    ( Es == [], Ps == [], Qs == [] -> fail ; mend_tree([R], Plan, Tree) ),
    setenv('MEND_ALONE', 1), mend_pool_run(Tree, Es, A), setenv('MEND_ALONE', 0), mend_changed(B, A, Cs), ( Cs \== [] -> true ; mend_judge(Tree, Ps, Vs), member(_-V, Vs), V \== ok -> true ; mend_judge_all(Tree, Qs, Ws), member(_-taken, Ws) -> true ).
%% the rules that alone changed a lost program; where none did, the one that changed the most of them
mend_culprits(Nss, Rs, Out) :-
    findall(N:I, ( member([N], Nss), memberchk(N:I, Rs) ), Os0), sort(Os0, Os1),
    (   Os1 \== [] -> Out = Os1
    ;   findall(M-(N:I), ( member(N:I, Rs), findall(x, ( member(Ns, Nss), memberchk(N, Ns) ), Xs), length(Xs, K), M is -K ), Ks), keysort(Ks, [_-R|_]), Out = [R] ).

%% the review's forms beside each fault that a rule changes: programs nobody wrote, where a condition may be too wide
mend_beside(Fs, Rs, Bs) :-
    findall(p(Id-K, L, Fl, T), ( member(p(Id, L, Fl, A), Fs), mend_speaks(L), c_program(A, Ns), findall(X, ( c_rule(R), findall(Y, c_form(R, L, Ns, _, Y), Ys), length(Ys, NY), NY > 0, atom_length(A, Z), member(I, [1, 2]), J is (I * 7919 + Z * 31) mod NY, nth0(J, Ys, X) ), Xs0), sort(Xs0, Xs),
        nth1(K, Xs, X1), c_text(X1, T), once(( member(R1, Rs), sp_fires(R1, L, T) )) ), Bs).

%% each fault's program with one word taken out, where a rule changes it still: most are no program, and the language refuses
%% such a one as before. The declaration of printf at the beginning stays
mend_broken(Fs, Rs, Xs) :-
    findall(T-p(Id-out(J), L, Fl, T), ( member(p(Id, L, Fl, A), Fs), mend_speaks(L), sp_words(A, Pre, Ws), length(Ws, N), N =< 150, ( append(H, [w(_, ';', _)|_], Ws), member(w(_, printf, _), H), \+ member(w(_, '{', _), H) -> length(H, K), J0 is K + 2 ; J0 = 1 ),
        between(J0, N, J), nth1(J, Ws, w(_, W, _)), \+ memberchk(W, ['(', ')', '[', ']']), I is J - 1, length(P, I), append(P, [_|R], Ws), append(P, R, Ws1), once(( member(Q, Rs), sp_changes(Q, L, Ws1) )), sp_text(Pre, Ws1, T) ), TPs0), sort(TPs0, TPs1), mend_first_text(TPs1, Xs).
mend_first_text([], []).
mend_first_text([T-P|TPs], [P|Ps]) :- mend_past_text(T, TPs, R), mend_first_text(R, Ps).
mend_past_text(T, [T1-_|TPs], R) :- T1 == T, !, mend_past_text(T, TPs, R).
mend_past_text(_, R, R).

%% the rules that the reference says are the language's, over eighty at most of the programs they change, and eighty of those
%% with a word taken out
mend_proved(Rs, List, Bs, Xs, Rs1) :- nb_setval('$md_proved', 0), mend_proved(Rs, Rs, List, Bs, Xs, Rs1), nb_getval('$md_proved', N), mend_fact(proved, N).
%% Todo: the rules that are not asked about yet. One that is wrong somewhere goes to its narrower condition, or out
mend_proved(Rs, Todo, List, Bs, Xs, Rs1) :-
    findall(E, ( member(E, List), E = l(_, _, _, Ns), once(( member(N:_, Todo), memberchk(N, Ns) )) ), Some),
    mend_sampled(Todo, Some, Bs, Xs, Out1), mend_texts(Rs, Some, Out2), append(Out1, Out2, Out0), sort(Out0, Out),
    (   Out == [] -> Rs1 = Rs
    ;   mend_less(Rs, Out, R2), mend_say('not the language''s everywhere: ~w; left: ~w', [Out, R2]), R2 \== [], sp_ready(R2),
        findall(R, ( member(R, R2), \+ memberchk(R, Rs) ), Td2), ( Td2 == [] -> Rs1 = R2 ; mend_proved(R2, Td2, List, Bs, Xs, Rs1) ) ).
mend_count_proved(N) :- nb_getval('$md_proved', N0), N1 is N0 + N, nb_setval('$md_proved', N1).
%% each rule alone, over the forms beside the faults, the texts that are none and the repository's programs
mend_sampled(Rs, List, Bs, Xs, Out) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'proof', D), mend_programs(List, Ps1), findall(p(Id, L, Fl, W, A), member(p(Id, L, Fl, A), Bs), Ps2), append(Ps2, Ps1, Ps),
    findall(p(Id, L, Fl, W, A), member(p(Id, L, Fl, A), Xs), Ps3), format(atom(D3), '~w/broken', [D]), same_prove(Rs, Ps, [work(D), jobs(J), ref(C, Cxx), most(120)], Pr1), same_prove(Rs, Ps3, [work(D3), jobs(J), ref(C, Cxx), most(120)], Pr3),
    findall(proof(R, S, K, Bad), ( member(proof(R, S1, K1, Ba1), Pr1), memberchk(proof(R, S3, K3, Ba3), Pr3), S is S1 + S3, K is K1 + K3, append(Ba1, Ba3, Bad) ), Prs), findall(S, member(proof(_, S, _, _), Prs), Ss), sum_list(Ss, NSs), mend_count_proved(NSs),
    findall(R, ( member(proof(R, S, K, Bad), Prs), length(Bad, NB), mend_say('~w by the reference: ~w programs the same, ~w not, ~w not asked', [R, S, NB, K]), Bad = [bad(Id, V, F)|_], mend_say('   it is not the language''s: ~w ~w (~w)', [Id, V, F]) ), Out).
mend_programs(List, Ps) :- nb_getval('$md', md(_, Base, _, _)), findall(p(F, L, Fl, Dir, A), ( member(l(F, Fl, L, _), List), atomic_list_concat([Base, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), mend_dir(P, Dir) ), Ps).
%% THE DOOR HIDES A WRONG TEXT: where the translator refuses it the program is built as it stands, and nobody sees what the rule
%% did. So the reference is asked about the text that the rules together make of every program of the repository; the rules at
%% fault are those that are wrong there alone, or where none is, all that change it
mend_texts(Rs, List, Out) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'texts', D), mend_programs(List, Ps),
    findall(P-x(L, Fl, Dir, A0, A1), ( member(P, Ps), P = p(_, L, Fl, Dir, A), \+ sp_apart(A), sp_words(A, Pre, Ws), mend_after(Rs, L, Ws, Ws1), Ws1 \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, Ws1, A1) ), PXs), pairs_values(PXs, Txs), same_texts(Txs, [work(D), jobs(J), ref(C, Cxx)], Vs),
    findall(x, ( member(_-V, Vs), memberchk(V, [same, both]) ), Oks), length(Oks, NOk), mend_count_proved(NOk), findall(P, ( member(I-V, Vs), same_bad(V), nth1(I, PXs, P-_) ), Bad), length(PXs, N), length(Bad, NB), findall(F, member(p(F, _, _, _, _), Bad), BFs),
    mend_say('of ~w of the repository''s programs as the rules write them ~w are the same by the reference, ~w not: ~w', [N, NOk, NB, BFs]),
    (   Bad == [] -> Out = []
    ;   format(atom(D2), '~w/one', [D]), same_prove(Rs, Bad, [work(D2), jobs(J), ref(C, Cxx)], Prs), findall(R, member(proof(R, _, _, [_|_]), Prs), Out0),
        ( Out0 \== [] -> Out = Out0 ; findall(R, ( member(R, Rs), member(p(_, L, _, _, A), Bad), sp_fires(R, L, A) ), Out9), sort(Out9, Out) ) ).

%% another answer that is the reference's is no damage, where another file sees the names it saw; a program that was refused
%% and is taken now is one, where the reference refuses it too: its answer there is no answer
mend_not_better([], _, _, _, []).
mend_not_better([F|Fs], List, B, A, Ds) :-
    nb_getval('$md', md(W, Base, target(_, ref(R, RX), _), _)), memberchk(l(F, Fl, L, _), List), memberchk(F-Y0, A), memberchk(F-X0, B), ( atomic_list_concat([Y, NA], '/', Y0) -> true ; Y = Y0, NA = none ), atomic_list_concat(Fl, ' ', FlA), ( L == c -> C = R, Lb = '' ; C = RX, Lb = '-stdlib=libc++' ), mend_dir(F, Dr),
    review_sh('cd ''~w/~w'' && timeout 60 ~w ~w ~w -w ''~w/~w'' -o ''~w/ref.x'' -lm -lpthread 2>/dev/null && ( timeout 10 ''~w/ref.x'' < /dev/null 2>/dev/null; echo "exit $?" ) | cksum | tr '' '' - ', [Base, Dr, C, Lb, FlA, Base, F, W, W], 90000, O, _),
    ( atom_concat(Y, '\n', O), \+ ( atomic_list_concat([_, NB], '/', X0), NB \== NA ) -> Ds = Ds1 ; Ds = [F|Ds1] ), mend_not_better(Fs, List, B, A, Ds1).

%% the repository's own programs with a main, l(File, Flags, Lang, RulesThatChangeIt); one with a macro may be changed
%% by any rule
mend_pool(Base, Rs, Max, List, NAll) :-
    review_sh('cd ''~w'' && find . -name ''*.c'' -o -name ''*.cpp'' | sed ''s|^\\./||'' | grep -v -E ''^(module|third_party|vendor)/'' | sort | xargs grep -l ''main *('' 2>/dev/null', [Base], 60000, O, _), atomic_list_concat(Fs0, '\n', O),
    findall(l(F, Fl, L, Ns), ( member(F, Fs0), F \== '', atomic_list_concat([Base, '/', F], P), catch(read_file_to_codes(P, Cs), _, fail), length(Cs, Len), Len < 20000, atom_codes(A, Cs),
        ( atom_concat(FB, '.c', F) -> L = c ; atom_concat(FB, '.cpp', F), L = cpp ), sp_words(A, _, Ws), findall(N, ( mend_speaks(L), member(N:I, Rs), ( sp_changes(N:I, L, Ws) ; sub_atom(A, _, _, _, '#define'), sp_lang(N, L), mend_may(N, A) ) ), Ns0), sort(Ns0, Ns), mend_flags(Base, FB, A, Fl) ), All),
    length(All, NAll), findall(X, ( member(X, All), X = l(_, _, _, [_|_]) ), L1), ( length(L2, Max), append(L2, [_|_], L1) -> List = L2 ; List = L1 ).
mend_speaks(L) :- ( nb_current('$md_langs', Ls) -> memberchk(L, Ls) ; true ).
%% a macro's words can make a rule's form only where the rule's own words are in the text
mend_may(N, A) :- sw_words(N, Ws), \+ ( member(W, Ws), \+ sub_atom(A, _, _, _, W) ).
mend_flags(Base, FB, A, Fl) :-
    findall(W, ( member(E, ['.std', '.flags']), atomic_list_concat([Base, '/', FB, E], P), catch(read_file_to_codes(P, Cs), _, fail), atom_codes(T, Cs), atomic_list_concat(Ls, '\n', T), atomic_list_concat(Ls, ' ', T1), atomic_list_concat(Ws, ' ', T1), member(W, Ws), W \== '' ), F1),
    ( sub_atom(A, 0, _, _, '// FLAGS: '), sub_atom(A, B, _, _, '\n'), !, N is B - 10, sub_atom(A, 10, N, _, T2), atomic_list_concat(W2, ' ', T2), findall(W, ( member(W, W2), W \== '' ), F2) ; F2 = [] ), append(F1, F2, Fl), !.

mend_pool_run(_, [], []) :- !.
mend_pool_run(Tree, List, Rs) :-
    nb_getval('$md', md(W, Base, target(cc(C, CX), ref(R, RX), _), J)), mend_new(W, 'o', D), format(atom(LF), '~w.list', [D]),
    findall(A, ( member(l(F, Fl, _, _), List), atomic_list_concat(Fl, ' ', FlA), format(atom(A), '~w\t~w\n', [F, FlA]) ), As), atomic_list_concat(As, LA), atom_codes(LA, LCs), write_file_from_codes(LF, LCs),
    absolute_file_name('coding/repo/mend_pool.sh', Pool), review_sh('MEND_SRC=''~w'' sh ~w ''~w'' ''~w'' ~w ~w ~w ~w ''~w'' ~w; rm -rf ''~w''', [Base, Pool, D, Tree, C, CX, R, RX, LF, J, D], 3600000, O, _),
    atomic_list_concat(Ls, '\n', O), findall(F-V, ( member(L, Ls), atomic_list_concat([F, V], '\t', L) ), Rs).

%% ---- what is left ----------------------------------------------------------------------------------------------

%% each program still wrong in Tree, in every form of the same meaning: Id and the rules whose form is right there
mend_left(Ps, Tree, Hs) :-
    findall(p(Id+R+I, L, Fl, A1), ( member(p(Id, L, Fl, A), Ps), c_program(A, Ns), c_same_rule(R), findall(X, c_same(R, L, Ns, _, X), Xs0), sort(Xs0, Xs), nth1(I, Xs, X1), I =< 6, X1 \== Ns, c_text(X1, A1) ), Fs),
    mend_judge(Tree, Fs, Vs),
    findall(h(Id, Rs), ( member(p(Id, _, _, _), Ps), findall(R, member((Id+R+_)-ok, Vs), Rs0), sort(Rs0, Rs) ), Hs).
