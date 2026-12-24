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
%%                  gets a test more that keeps it from there (same_learn.pl),
%%                  or a narrower condition, or goes out, and what is left is
%%                  measured again. Where one is lost the reference is asked
%%                  whether the rule is wrong there or the translator has
%%                  another fault, which is then kept in Dir/found. A rule
%%                  that only uncovers such a fault stays, and the program is
%%                  told of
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
%%                 asked(N)    to how many programs a rule every piece that asks about a name is added for the reference (14)
%%                 pieces(N)   ... and for the repository's compiler, before and after (8)
%%                 beside(N)   forms beside the faults, and texts with a word taken out: N of each at most, taken evenly (1500)
%%                 cases(yes|no)   the programs of same_cases.pl too, by both (yes)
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
:- use_module('coding/repo/same_watch.pl').
:- use_module('coding/repo/same_learn.pl').

mend(Repo0, Ps9, Opts, mended(Faults, Ids, Rules, Plan, Lost, Tree)) :-
    nb_setval('$md_roots', []), nb_setval('$md_ban', []), nb_setval('$md_memo', none), nb_setval('$md_first', none), retractall(mend_seen(_, _, _, _, _)), absolute_file_name(Repo0, Repo), mend_opt(work('.'), Opts, work(W0)), absolute_file_name(W0, W), mend_opt(jobs(2), Opts, jobs(J)), mend_opt(rules(all), Opts, rules(Only)), mend_opt(pool(100000), Opts, pool(Max)), mend_opt(asked(14), Opts, asked(Asked)), mend_opt(pieces(8), Opts, pieces(Pieces)), nb_setval('$md_asked', Asked), nb_setval('$md_pieces', Pieces), mend_opt(beside(1500), Opts, beside(Bm)), nb_setval('$md_beside', Bm), mend_opt(cases(yes), Opts, cases(Cy)), ( Cy == yes -> same_cases(Cases) ; Cases = [] ), nb_setval('$md_cases', Cases),
    review_target(Repo, T), format(atom(Base), '~w/base', [W]), format(atom(Tree), '~w/tree', [W]),
    review_sh('mkdir -p ''~w'' && cd ''~w'' && tar cf - --exclude=./.git . | (mkdir -p ''~w'' && cd ''~w'' && tar xf -)', [W, Repo, Base, Base], 300000, _, 0),
    nb_setval('$md', md(W, Base, T, J)), nb_setval('$md_n', 0), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', yes),
    nb_setval('$md_facts', []), nb_setval('$md_class', first), nb_setval('$md_mends', []), nb_setval('$md_fixed', []), nb_setval('$md_shown', []), nb_setval('$md_all', none), nb_setval('$md_out', out(none, none)), mend_unknown,
    ( review_sh('cd ''~w'' && git rev-parse HEAD 2>/dev/null', [Repo], 20000, HA, 0), atom_concat(At, '\n', HA) -> true ; At = none ), mend_fact(commit, At), ( review_sh('cd ''~w'' && test -z "$(git status --porcelain 2>/dev/null)"', [Repo], 20000, _, 0) -> mend_fact(clean, yes) ; mend_fact(clean, no) ),
    mend_own_out(W, Base, Own), nb_setval('$md_own', Own), mend_fact(own, Own), mend_own_given(Own, Repo, Ps9, Ps), mend_say('the faults', []),
    mend_judge_given(Base, base, Ps, V0), findall(f(Id, V), ( member(Id-V, V0), V \== ok, V \== invalid ), Faults), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(f(Id, _), Faults) ), Fs),
    %% those that are right without the loop's pass stay so: they are asked about after each change
    findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id-ok, V0) ), Right), nb_setval('$md_right', Right), findall(Id, member(p(Id, _, _, _), Right), RIds), mend_fact(right, RIds),
    ( Own == none -> true ; format(atom(NowT), '~w/now', [W]), mend_judge_given(NowT, now, Ps, V9), findall(Id-V, ( member(Id-V, V9), V \== invalid ), Now), mend_fact(now, Now), findall(Id, ( member(Id, RIds), memberchk(Id-V, Now), V \== ok ), Gone), length(Gone, NGo), mend_say('the loop''s own pass of before is taken out: ~w of the programs are right without it and wrong or refused with it', [NGo]) ),
    length(Ps, NP), length(Fs, NF), length(Right, NR), findall(P, ( member(P, Fs), P = p(Id, _, _, _), memberchk(f(Id, wrong), Faults) ), Fw), findall(P, ( member(P, Fs), P = p(Id, _, _, _), \+ memberchk(f(Id, wrong), Faults) ), Fr), length(Fw, NW), length(Fr, NRf),
    mend_say('~w programs, ~w of them right; ~w wrong with no word, ~w refused', [NP, NR, NW, NRf]), NF > 0,
    mend_names(Only, Names), sp_ready(Names), nb_setval('$md_names', Names), nb_setval('$md_repo', Repo), nb_setval('$md_script', new), nb_setval('$md_before', []), findall(L, member(p(_, L, _, _), Fs), Ls0), sort(Ls0, Ls), nb_setval('$md_langs', Ls), mend_fact(langs, Ls),
    mend_plan(Fs, Names, Plan), Plan = plan(PI, Arg, HF, HL, Rep, Own1, Lang, Prefix), mend_say('the place: ~w, argument ~w, ~w:~w~n   a word: ~q~n   the program''s own file: ~q; C++: ~q~n   the code''s names: ~w...', [PI, Arg, HF, HL, Rep, Own1, Lang, Prefix]),
    %% a silent wrong answer needs a rule that acts first; a refusal says itself that the program may be asked for again, where
    %% the command's own predicate is known
    mend_door(Plan, Door), nb_setval('$md_out', out(Door, none)), upcase_atom(Prefix, PU), atomic_list_concat([PU, 'ALL'], All), nb_setval('$md_all', All),
    ( Door == none -> Cls = [first-Fs] ; Cls = [first-Fw, after-Fr] ), findall(C-Fc, ( member(C-Fc, Cls), Fc \== [] ), Cls1),
    mend_scripted(Cls1, Names, Plan, Max, Rules, Lost0),
    %% the end has the last word: each program once more, in a call of its own
    nb_setval('$md_class', done), mend_put(Rules, Plan, Tree), mend_judge_alone(Tree, Ps, VE), mend_fact(end, VE), findall(Id, ( member(Id-ok, VE), \+ memberchk(Id, RIds) ), Ids), length(Ids, N9), mend_say('at the end ~w of the ~w faults are right', [N9, NF]), findall(Id-V, ( member(Id, RIds), memberchk(Id-V, VE), V \== ok ), Off), ( Off == [] -> true ; mend_say('not right any more: ~w', [Off]) ),
    findall(Id, ( member(Id-_, Off), \+ memberchk(Id, Lost0) ), Off1), append(Lost0, Off1, Lost),
    review_sh('cd ''~w'' && if [ -d now ]; then diff -ruN now/ tree/; else diff -ruN base/ tree/; fi > mend.patch; wc -l < mend.patch', [W], 60000, _, _), mend_keep_facts(Ps, Faults, Ids, Rules, Plan, Lost).

%% all the classes, then the repository's own test script over what they have made, once. Where a check is red the rules at fault
%% are taken back to a narrower condition, or out, and the classes are done again; the first one only where its own rule was at
%% fault
mend_scripted(Cls, Names, Plan, Max, Rules, Lost) :-
    nb_setval('$md_state', none), mend_classes(Cls, Names, Plan, Max, [], R1, [], Ids1, [], L1), R1 \== [], mend_spared(3, Cls, Plan, R1, Ids1, L1, R2, L2), mend_scripted(Cls, Names, Plan, Max, R2, L2, Rules, Lost).
mend_scripted(Cls, Names, Plan, Max, R1, L1, Rules, Lost) :-
    nb_setval('$md_class', done), mend_tree(R1, Plan, Tree), mend_script(R1, Plan, Tree, Out),
    (   Out == [] -> Rules = R1, Lost = L1
    ;   mend_say('taken back: ~w', [Out]), mend_ban(Out),
        ( mend_narrowed(Out, Plan, R2, L2) -> mend_scripted(Cls, Names, Plan, Max, R2, L2, Rules, Lost) ; mend_say('the rules are chosen again', []), mend_scripted(Cls, Names, Plan, Max, Rules, Lost) ) ).
%% A rule that acts first may be needed by no program once the others act after a refusal: what the first ones leave is refused then,
%% and those mend it. Such a rule goes out, as it changes programs that are taken, and the two classes say their facts anew
mend_spared(K, Cls, Plan, R1, Ids, L1, Rs, L) :-
    findall(F, ( member(F, R1), F = (N:_), sub_atom(N, _, _, 0, '_first') ), Fs1),
    (   K > 0, Fs1 \== [], Fs1 \== R1, nb_getval('$md_first', st(first, _, Rf, Was, Fs, List, B, Bs, BB)), nb_getval('$md_state', st(after, _, Ra, Was2, Fr, List2, B2, Bs2, BB2)),
        nb_setval('$md_class', done), findall(P, ( member(_-Ps, Cls), member(P, Ps), P = p(Id, _, _, _), memberchk(Id, Ids) ), Ms0), mend_tree(R1, Plan, T1), mend_judge_sure(T1, Ms0, V1), findall(P, ( member(P, Ms0), P = p(Id, _, _, _), memberchk(Id-ok, V1) ), Ms), mend_spare(Fs1, R1, Ms, Plan, Rn), Rn \== R1
    ->  nb_getval('$md_memo', memo(_, _, _, Mn)), nb_setval('$md_class', first), nb_setval('$md_fixed', []), nb_setval('$md_mends', Was), findall(N:I, ( member(N:I, Rf), atom_concat(N, '_first', NF), memberchk(NF:_, Rn) ), Rf1),
        ( Rf1 == [] -> As = [], Idf = [], Lf = [], mend_forget(first), nb_setval('$md_memo', memo([], [], [], Mn)) ; sp_ready(Rf1), mend_rounds(Fs, Rf1, Plan, List, B, Bs, BB, Rf2, Idf, Lf), nb_setval('$md_first', st(first, [], Rf2, Was, Fs, List, B, Bs, BB)), mend_acting(first, Rf2, As), mend_only(As, Mn), nb_setval('$md_memo', memo(As, Idf, Lf, Mn)) ),
        nb_setval('$md_class', after), nb_setval('$md_fixed', As), nb_setval('$md_mends', Was2), sp_ready(Ra), mend_rounds(Fr, Ra, Plan, List2, B2, Bs2, BB2, Ra2, Ida, La), nb_setval('$md_state', st(after, As, Ra2, Was2, Fr, List2, B2, Bs2, BB2)),
        append(As, Ra2, R2), findall(Id, member(p(Id, _, _, _), Ms), Idm), append([Idf, Ida, Idm], Id2), append(Lf, La, L2), K1 is K - 1, mend_spared(K1, Cls, Plan, R2, Id2, L2, Rs, L)
    ;   Rs = R1, L = L1 ).
mend_spare([], Rs, _, _, Rs).
mend_spare([F|Fs], Rs0, Ps, Plan, Rs) :-
    findall(Q, ( member(Q, Rs0), Q \== F ), Qs), mend_tree(Qs, Plan, T), mend_judge_sure(T, Ps, Vs),
    ( member(_-V, Vs), V \== ok -> Rs1 = Rs0 ; mend_say('no program needs ~w beside the rules that act after a refusal: it goes out', [F]), Rs1 = Qs ), mend_spare(Fs, Rs1, Ps, Plan, Rs).

%% where all the rules at fault are of the last class, and act after a refusal: what these were asked about is there still, and holds
%% for a narrower condition too
mend_narrowed(Out, Plan, Rs, L) :-
    nb_getval('$md_state', st(after, Fx, Ra, Was, Fs, List, B, Bs, BB)), \+ ( member(R, Out), \+ memberchk(R, Ra) ), mend_less(Ra, Out, R0), mend_one_each(R0, R1), R1 \== [], sp_ready(R1), mend_say('left of this class: ~w', [R1]),
    nb_setval('$md_class', after), nb_setval('$md_fixed', Fx), mend_rounds(Fs, R1, Plan, List, B, Bs, BB, R2, Ids, L), mend_langs_of(Ids, Fs, Was, Mn), ( Mn == [] -> true ; nb_setval('$md_mends', Mn), nb_setval('$md_langs', Mn), mend_fact(langs, Mn) ), nb_setval('$md_state', st(after, Fx, R2, Was, Fs, List, B, Bs, BB)), append(Fx, R2, Rs).
%% a rule at fault may come again with a narrower condition alone: that of the rule which it was made of
mend_ban(Out) :-
    nb_getval('$md_ban', B0), findall(N-I, ( member(R, Out), mend_root(R, N:I) ), Bs), append(Bs, B0, B), nb_setval('$md_ban', B), ( member(N1:_, Out), sub_atom(N1, _, _, 0, '_first') -> nb_setval('$md_memo', none) ; true ).
mend_root(N:I, R) :- ( nb_current('$md_roots', L), memberchk(N-R0, L) -> R = R0 ; R = N:I ).
%% how many conditions of a rule may be tried
mend_wide(N, K) :- sw_wide(N, K0), ( nb_current('$md_ban', B) -> true ; B = [] ), findall(J, ( member(N-I, B), J is I - 1 ), Js), min_list([K0|Js], K), K >= 1.

%% one class of faults after the other: the rules of the first act before the parse and stay as they are for the second, which has
%% only what they leave
mend_classes([], _, _, _, Rs, Rs, Ids, Ids, L, L).
mend_classes([first-_|Cls], Names, Plan, Max, _, Rules, _, Ids, _, L) :-
    nb_getval('$md_memo', memo(As, Ids1, Lost1, Mn)), !, nb_setval('$md_mends', Mn), nb_setval('$md_langs', Mn), mend_fact(langs, Mn), mend_say('the rules that act first stay: ~w', [As]), mend_classes(Cls, Names, Plan, Max, As, Rules, Ids1, Ids, Lost1, L).
mend_classes([C-Fs0|Cls], Names, Plan, Max, Rs0, Rules, Ids0, Ids, L0, L) :-
    nb_setval('$md_class', C), nb_setval('$md_fixed', Rs0), nb_setval('$md_chosen', []), mend_mode(M0), mend_kinds_of(M0, _, Ko), nb_setval('$md_kinds', Ko), mend_kept('$md_unlike', M0, []), mend_kept('$md_right_likes', M0, []),
    ( Rs0 == [] -> Fs = Fs0, Idf = [] ; mend_tree([], Plan, Tf), mend_judge(Tf, Fs0, Vf), findall(Id, member(Id-ok, Vf), Idf), findall(P, ( member(P, Fs0), P = p(Id, _, _, _), \+ memberchk(Id, Idf) ), Fs) ), length(Fs, N), length(Idf, Nf),
    ( C == first -> mend_say('~w faults need a rule that acts before the parse', [N]) ; mend_say('~w faults are refusals: their rules act after one, and change no program that is taken', [N]), ( Nf =:= 0 -> true ; mend_say('   ... ~w more are right by the rules that act first', [Nf]) ) ),
    nb_getval('$md_mends', Was), mend_langs_of(Idf, Fs0, Was, Was1), nb_setval('$md_mends', Was1),
    mend_may(C, Names, Names1),
    (   Fs \== [], Names1 \== [], mend_class(Fs, Names1, Plan, Max, Rs1, Ids1, Lost1) -> true
    ;   nb_getval('$md_chosen', Ch), ( Ch == [] -> mend_say('no rule mends one of them', []) ; mend_say('no rule of these stands the proof: ~w', [Ch]) ), Rs1 = [], Ids1 = [], Lost1 = [], mend_forget(C) ),
    %% the change is one of the languages of what it mends, and touches no program of the other: a rule that acts first keeps to
    %% those of its own class
    mend_langs_of(Ids1, Fs, Was1, Mn), nb_setval('$md_mends', Mn), ( Mn == [] -> true ; nb_setval('$md_langs', Mn), mend_fact(langs, Mn) ),
    mend_acting(C, Rs1, As), ( C == first -> mend_only(As, Mn), nb_setval('$md_memo', memo(As, Ids1, Lost1, Mn)) ; true ), append(Rs0, As, Rs2), append([Ids0, Idf, Ids1], Ids2), append(L0, Lost1, L2), mend_classes(Cls, Names, Plan, Max, Rs2, Rules, Ids2, Ids, L2, L).
%% Where a refused program may be asked for again, a program that is taken is changed by those rules alone whose own mistake is refused
%% (first/1 in the rules' file): the program is built as it stands then. A rule that was found by experiment is none of these
mend_may(C, Names, Ns) :-
    (   C == first, nb_current('$md_out', out(Door, _)), Door \== none -> sw_data(Ts), findall(N, ( member(N, Names), memberchk(t(first(N), _), Ts) ), Ns), mend_say('of the rules these alone may change a program that is taken: ~w', [Ns])
    ;   Ns = Names ).
mend_langs_of(Ids, Fs, Was, Ls) :- findall(L, ( member(Id, Ids), memberchk(p(Id, L, _, _), Fs) ), Ls0), append(Was, Ls0, Ls1), sort(Ls1, Ls).
%% the facts of a class whose rules are not in the change are none
mend_forget(C) :- nb_getval('$md_facts', L0), findall(X, ( member(X, L0), \+ X = (C+_)-_ ), L), nb_setval('$md_facts', L).
mend_only(As, Ls) :-
    sw_data(Ts0), findall(T, ( member(T0, Ts0), ( T0 = t(same(N, L0, K, F, To, Cs, W), Vs), memberchk(N:_, As) -> findall(L, ( member(L, L0), memberchk(L, Ls) ), L1), T = t(same(N, L1, K, F, To, Cs, W), Vs) ; T = T0 ) ), Ts), nb_setval('$sw_data', Ts), sw_renamed(Ts0, Ts).
mend_class(Fs, Names, Plan, Max, Rules, Ids, Lost) :-
    nb_getval('$md_mends', Was), findall(L, member(p(_, L, _, _), Fs), Ls0), append(Was, Ls0, Ls1), sort(Ls1, Ls), nb_setval('$md_langs', Ls), mend_rules(Fs, Names, Plan, Rules1, Ids1), length(Ids1, N1), nb_setval('$md_chosen', Rules1), mend_say('the rules ~w: ~w mended', [Rules1, N1]),
    mend_langs_of(Ids1, Fs, Was, Ms), nb_setval('$md_langs', Ms), mend_fact(langs, Ms), ( Ms == [c, cpp] -> true ; mend_say('it mends programs in ~w alone, so no other is changed', [Ms]) ),
    mend_shown(Fs, Rules1, Ids1, Plan), mend_checked(Fs, Ids1, Rules1, Plan, Max, Rules, Ids, Lost).
%% a class's rules as the code has them
mend_acting(C, Rs, As) :- ( C == first -> findall(F:1, ( member(N:I, Rs), sw_first(N, I, F), mend_root(N:I, R), mend_rooted(F, R) ), As) ; As = Rs ).
mend_rooted(N, R) :- ( nb_current('$md_roots', L0) -> true ; L0 = [] ), findall(X, ( member(X, L0), X \= (N-_) ), L), nb_setval('$md_roots', [N-R|L]).
%% the rules as they act together: after a refusal those that act first are there too, but where the rule itself is
mend_together(Rs, All) :- ( mend_after_refusal, nb_current('$md_fixed', Fx) -> true ; Fx = [] ), findall(F:I, ( member(F:I, Fx), \+ ( atom_concat(N, '_first', F), memberchk(N:_, Rs) ) ), Fs), append(Fs, Rs, All), sp_ready(All).
mend_after_refusal :- nb_current('$md_class', C), memberchk(C, [after, done]).

%% A pass that this loop has written before comes out of the copy, and W/now is the repository as it stands: what is made now
%% goes in its place, under its names. Own: none, or own(Library, Prefix)
mend_own_out(W, Base, Own) :-
    review_sh('cd ''~w'' && find . -name ''*.pl'' | xargs grep -l ''Written by the reasoning loop (coding/repo/mend.pl)'' 2>/dev/null | head -1', [Base], 60000, O, _),
    (   atomic_list_concat([F|_], '\n', O), F \== '', atom_concat('./', F1, F), step_split(F1, Dir, FN), atom_concat(Mod, '.pl', FN)
    ->  atom_concat(Mod, '_', Pre), review_sh('cp -al ''~w'' ''~w/now'' && cd ''~w/~w'' && grep -l -F ''library(~w)'' *.pl | grep -v ''^~w$''', [Base, W, Base, Dir, Mod, FN], 60000, Gs, _), atomic_list_concat(Fs, '\n', Gs),
        %% did its rules act after a refusal? then it asks for the variable that says so
        upcase_atom(Pre, Up), atom_concat(Up, 'ALL', UA), atomic_list_concat([Base, '/', F1], OF), read_file_to_codes(OF, OCs), atom_codes(OA, OCs), ( sub_atom(OA, _, _, _, UA) -> OD = yes ; OD = no ), mend_fact(own_door, OD),
        forall(( member(G, Fs), G \== '' ), ( atomic_list_concat([Dir, '/', G], GP), step_read(Base, GP, Ls), mend_own_lines(Ls, Mod, Pre, Ls1), atomic_list_concat(Ls1, '\n', A), atom_codes(A, Cs), atomic_list_concat([Base, '/', GP], P), review_sh('rm -f ''~w''', [P], 5000, _, 0), write_file_from_codes(P, Cs) )),
        review_sh('rm -f ''~w/~w''', [Base, F1], 5000, _, 0), Own = own(Mod, Pre)
    ;   Own = none ).
%% ... and the programs for which the earlier steps made it are asked about again, beside those that are given: each check of the
%% test script that names the library says its step's version and its files
mend_own_given(none, _, Ps, Ps) :- !.
mend_own_given(own(Mod, _), Repo, Ps0, Ps) :-
    nb_setval('$md_repo', Repo), mend_script_of(S), format(atom(K), '; library/~w.pl', [Mod]),
    (   S = script(Sc, _, _), step_read(Repo, Sc, Ls), findall(V-L, ( member(L, Ls), \+ sub_atom(L, 0, 1, _, '#'), sub_atom(L, B, _, _, K), sub_atom(L, 0, B, _, H), atomic_list_concat(Hs, '(', H), last(Hs, V) ), VLs), VLs \== []
    ->  step_git(Repo, 'log --format=''%H %s''', [], Cs), findall(V, member(V-_, VLs), Vs0), sort(Vs0, Vs), findall(V-F, ( member(V, Vs), atom_concat(V, ':', V1), once(( member(C, Cs), atomic_list_concat([Hh, T|_], ' ', C), T == V1 )), step_git(Repo, 'show --name-only --diff-filter=A --format= ~w', [Hh], Fs), member(F, Fs), F \== '' ), VFs),
        findall(p(F, La, Fl, A), ( member(V-L, VLs), findall(B, ( member(V-F0, VFs), step_split(F0, _, B) ), Bs), step_names(L, Bs, Ns), member(N, Ns), member(V-F, VFs), step_split(F, _, N), atomic_list_concat([Repo, '/', F], P), catch(read_file_to_codes(P, Co), _, fail), atom_codes(A, Co), ( atom_concat(FB, '.c', F) -> La = c ; atom_concat(FB, '.cpp', F), La = cpp ), mend_flags(Repo, FB, A, Fl) ), Qs0), sort(Qs0, Qs1),
        findall(T-Id, ( member(p(Id, _, _, A), Ps0), mend_trimmed(A, T) ), Ts), findall(Q, ( member(Q, Qs1), Q = p(_, _, _, A), mend_trimmed(A, T), \+ memberchk(T-_, Ts) ), Qs),
        %% t(Version, Name, File, Id): each of them, by the name that its check has, and which program it is here
        findall(t(V, N, F, Id), ( member(V-F, VFs), member(p(F, _, _, A), Qs1), step_split(F, _, N), mend_trimmed(A, T), ( memberchk(T-Id, Ts) -> true ; Id = F ) ), Tds), mend_fact(tests, Tds), length(Qs1, N1), length(Qs, N2), append(Ps0, Qs, Ps), mend_say('the loop''s own pass of before was made for ~w programs of the repository; ~w of them are not among those given', [N1, N2])
    ;   Ps = Ps0 ).
%% a program's words with one space between them, its line of flags aside
mend_trimmed(A, T) :- atomic_list_concat(Ls0, '\n', A), findall(L, ( member(L, Ls0), \+ sub_atom(L, 0, _, _, '// FLAGS: ') ), Ls), atomic_list_concat(Ls, ' ', B), atomic_list_concat(Ws0, ' ', B), findall(W, ( member(W, Ws0), W \== '' ), Ws), atomic_list_concat(Ws, ' ', T).
%% the lines that mend_put/3 puts in: the library's own, the calls of its pass, of its door and of the names shown
mend_own_lines([], _, _, []).
mend_own_lines([L|Ls], Mod, Pre, R) :-
    (   format(atom(U), ':- use_module(library(~w)).', [Mod]), L == U -> R = R1, Ls1 = Ls
    ;   member(X, [door, shown]), atomic_list_concat([Pre, X, '('], C), sub_atom(L, _, _, _, C) -> R = R1, Ls1 = Ls
    ;   Ls = [N|Ls1], atom_concat(Pre, 'pass(', C), sub_atom(N, B, K, _, C) -> E is B + K, sub_atom(N, E, _, 0, N1), sub_atom(N1, B1, _, _, ', '), !, sub_atom(N1, 0, B1, _, V1), B2 is B1 + 2, sub_atom(N1, B2, _, 0, N2), sub_atom(N2, B3, _, _, ')'), !, sub_atom(N2, 0, B3, _, V), atomic_list_concat(Ps, V1, L), atomic_list_concat(Ps, V, L1), R = [L1|R1]
    ;   R = [L|R1], Ls1 = Ls ),
    mend_own_lines(Ls1, Mod, Pre, R1).

%% what the run found, for the step that is made of it (mend_step.pl): Dir/mended.pl
mend_fact(K, V) :- ( nb_current('$md_facts', L0) -> true ; L0 = [] ), findall(X, ( member(X, L0), X \= (K-_) ), L1), nb_setval('$md_facts', [K-V|L1]).
%% ... of one of the two classes of rules: fact(first+K, V), fact(after+K, V)
mend_fact_of(K, V) :- nb_getval('$md_class', C), mend_fact(C+K, V).
mend_keep_facts(Ps, Faults, Ids, Rules, Plan, Lost) :-
    nb_getval('$md', md(W, Base, T, _)), nb_getval('$md_out', Out), nb_getval('$md_facts', L), format(atom(F), '~w/mended.pl', [W]), open(F, write, S),
    sw_data(Ts), findall(R, member(R:_, Rules), Ns), findall(t(R, Vs), ( member(t(R, Vs), Ts), R = same(N, _, _, _, _, _, _), memberchk(N, Ns) ), Made), ( nb_current('$md_wider', Wd) -> true ; Wd = [] ),
    forall(member(X, [programs-Ps, faults-Faults, mended-Ids, rules-Rules, made-Made, wider-Wd, place-Plan, out-Out, lost-Lost, base-Base, target-T|L]), ( X = K-V, format(S, '~q.~n', [fact(K, V)]) )), close(S).

mend_opt(D, Opts, V) :- functor(D, N, 1), functor(G, N, 1), ( member(G, Opts) -> V = G ; V = D ).
mend_say(F, As) :- get_time(T), ( nb_current('$md_t0', T0) -> true ; T0 = T, nb_setval('$md_t0', T) ), D is T - T0, format(user_error, '[~0f s] ', [D]), format(user_error, F, As), nl(user_error).

%% ---- programs judged -----------------------------------------------------------------------------

%% Id-Verdict of each: ok, invalid (the reference refuses it), refused, wrong. What is not right is run again: a run
%% that a busy machine cut short is no fault. Each tree has a home of its own: a translator may keep what it read
mend_judge(_, [], []) :- !.
mend_judge(Tree, Ps, Vs) :-
    mend_asks_again(Tree), mend_run(Tree, Ps, V1), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id-suspect, V1) ), Again),
    ( Again == [] -> V2 = [] ; mend_run(Tree, Again, V2) ),
    findall(Id-V, ( member(Id-V0, V1), ( V0 == suspect, memberchk(Id-V3, V2) -> true ; V3 = V0 ), ( V3 == suspect -> V = wrong ; V = V3 ) ), Vs), setenv('REVIEW_AGAIN', '').
%% ... each in a call of its own, as its user asks: what a file leaves behind in a translator may be the next one's answer. That
%% takes three times as long, so it is for what a decision hangs on
mend_judge_alone(Tree, Ps, Vs) :- setenv('REVIEW_ALONE', 1), ( mend_judge(Tree, Ps, Vs) -> R = yes ; R = no ), setenv('REVIEW_ALONE', 0), R == yes.
%% ... many in one call, and those alone that are not right there
mend_judge_sure(Tree, Ps, Vs) :-
    mend_judge(Tree, Ps, V0), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id-V, V0), V \== ok ), Qs),
    ( Qs == [] -> Vs = V0 ; mend_judge_alone(Tree, Qs, V1), findall(Id-V, ( member(Id-Va, V0), ( memberchk(Id-Vb, V1) -> V = Vb ; V = Va ) ), Vs) ).
%% The rules act only where a refused program can be asked for again as it stands: in a command of one file. Whoever judges many
%% in one call asks for them by a variable (same_rules.pl, way_back/0), and nothing else that is run here is given it
mend_freely(G) :-
    ( nb_current('$md_all', All), All \== none, \+ getenv('REVIEW_ALONE', '1'), atom_concat(PU, 'ALL', All) -> atom_concat(PU, 'FREE', V), setenv(V, 1) ; V = none ),
    ( catch(G, E, true) -> R = yes ; R = no ), ( V == none -> true ; unsetenv(V) ), ( nonvar(E) -> throw(E) ; R == yes ).
%% a changed tree whose rules act after a refusal is asked for the refused ones once more, as its command does by itself
mend_asks_again(Tree) :- nb_getval('$md', md(_, Base, _, _)), ( nb_current('$md_all', All) -> true ; All = none ), ( mend_after_refusal, Tree \== Base, All \== none -> atom_concat(All, '=1', V) ; V = '' ), setenv('REVIEW_AGAIN', V).
mend_run(Tree, Ps, Vs) :-
    nb_getval('$md', md(W, _, T, J)), atomic_list_concat(TPs, '/', Tree), last(TPs, TN), format(atom(D), '~w/run_~w', [W, TN]), review_sh('mkdir -p ''~w/p''', [D], 5000, _, 0),
    nb_setval('$rv', rv(D, Tree, none, T, J)), findall(try(Id, itself, Id, L, Fl, [], A), member(p(Id, L, Fl, A), Ps), Ts),
    ( nb_current('$md_id', I0) -> true ; I0 = 0 ), review_write(Ts, D, I0, I1, Its), nb_setval('$md_id', I1), mend_freely(review_fast(Its, Tree, Rs)),
    findall(Id-V, ( member(it(N, try(Id, _, _, _, _, _, _)), Its), atom_number(NA, N), ( member([NA, V|_], Rs) -> true ; V = suspect ) ), Vs).
%% ... of the programs that the caller gives, by the repository as it stands (Which: now) and without the loop's own pass (base): with
%% MEND_CACHE, a directory, what they are is kept there for a commit
mend_judge_given(Tree, Which, Ps, Vs) :- mend_judge_kept(Which, alone(Tree), Ps, Vs).
%% How: alone(Tree) or all(Tree) (mend_judge_all/3). Only those are asked that no run of this commit has asked
:- dynamic(mend_kept/5).
mend_judge_kept(Which, How, Ps, Vs) :-
    (   mend_cache_of(Which, F)
    ->  retractall(mend_kept(_, F, _, _, _)), ( exists_file(F) -> open(F, read, S), mend_terms(S, Ks), close(S), forall(member(kept(L, Fl, A, V), Ks), assertz(mend_kept(A, F, L, Fl, V))) ; true ),
        findall(P, ( member(P, Ps), P = p(_, L, Fl, A), \+ mend_kept(A, F, L, Fl, _) ), New), mend_judge_how(How, New, Vn), findall(kept(L, Fl, A, V), ( member(p(Id, L, Fl, A), New), memberchk(Id-V, Vn) ), Kn), forall(member(kept(L, Fl, A, V), Kn), assertz(mend_kept(A, F, L, Fl, V))),
        ( Kn == [] -> true ; open(F, append, S1), forall(member(K, Kn), format(S1, '~q.~n', [K])), close(S1) ), findall(Id-V, ( member(p(Id, L, Fl, A), Ps), once(mend_kept(A, F, L, Fl, V)) ), Vs)
    ;   mend_judge_how(How, Ps, Vs) ).
mend_judge_how(alone(Tree), Ps, Vs) :- mend_judge_alone(Tree, Ps, Vs).
mend_judge_how(all(Tree), Ps, Vs) :- mend_judge_all(Tree, Ps, Vs).
mend_cache_of(Which, F) :- getenv('MEND_CACHE', D), D \== '', nb_getval('$md_facts', L), memberchk(commit-At, L), At \== none, memberchk(clean-yes, L), mend_ref_key(Kr), format(atom(F), '~w/given-~w-~w-~w.pl', [D, At, Which, Kr]).
%% the reference's version, as a number
mend_ref_key(K) :- nb_getval('$md', md(_, _, target(_, ref(_, Cxx), _), _)), ( review_sh('~w --version 2>/dev/null | head -1 | cksum | cut -d'' '' -f1', [Cxx], 20000, O, 0), atom_concat(K0, '\n', O) -> K = K0 ; K = 0 ).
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
mend_prefix(_, _, Pre) :- nb_getval('$md_own', own(_, Pre)), !.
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
mend_door(Plan, Door) :-
    nb_getval('$md', md(W, _, _, _)), Plan = plan(_, _, F0, _, _, _, _, _), mend_dir(F0, Dir), format(atom(GF), '~w/marks/one.notes.goal', [W]),
    (   catch(read_file_to_codes(GF, Cs), _, fail), atom_codes(GA, Cs), catch(term_to_atom(G, GA), _, fail), mend_conjunct(G, C), arg(I, C, X), ( is_list(X) -> How = list, member(M, X) ; M = X, How = one ), atom(M), sub_atom(M, _, _, 0, 'one.cpp'), functor(C, N, A), mend_first_of(N/A, Dir, _, _)
    ->  Door = door(N/A, I-How), mend_say('the command''s own predicate: ~w, the program its argument ~w', [N/A, I]) ; Door = none, mend_say('the command''s own predicate is not found: every rule acts before the parse, and a message may say a name made here', []) ).
mend_shown(Fs, Rs, Ids, Plan) :-
    nb_getval('$md_out', out(Door, E0)),
    (   E0 == none, findall(K-m(P, Os), ( member(P, Fs), P = p(Id, _, _, T), memberchk(Id, Ids), mend_made(Rs, P, Os), Os = [_|_], atom_length(T, K) ), KMs0), keysort(KMs0, KMs1), ( length(KMs, 12), append(KMs, _, KMs1) -> true ; KMs = KMs1 ), findall(P, member(_-m(P, _), KMs), Ps),
        mend_tree(Rs, Plan, Tree), mend_told(Tree, Ps, Rs, Told), member(_-m(P1, Os1), KMs), P1 = p(Id1, _, _, _), member(Id1-M1, Told), memberchk(M1-_, Os1)
    ->  ( mend_exit(P1, Os1, Tree, Rs, Plan, Exit) -> mend_fact(debug, shown) ; Exit = none, mend_fact(debug, seen), mend_say('no place is found where ~w goes to a debugger as the program''s', [M1]) ), nb_setval('$md_out', out(Door, Exit))
    ;   ( E0 == none, nb_getval('$md_facts', Fcs), \+ memberchk(debug-_, Fcs) -> mend_fact(debug, none) ; true ) ).
%% a program whose rules act after a refusal is asked for with them at once
mend_with(G) :- nb_getval('$md_all', All), ( mend_after_refusal, All \== none -> setenv(All, 1), ( call(G) -> R = yes ; R = no ), unsetenv(All), R == yes ; call(G) ).
mend_conjunct(G, C) :- nonvar(G), ( G = (X, Y) -> ( mend_conjunct(X, C) ; mend_conjunct(Y, C) ) ; G = catch(X, _, _) -> mend_conjunct(X, C) ; compound(G), C = G ).

%% the names that the rules give for the program's own in P, as they come with each run: [Made-Own, ...]
mend_made(Rs, p(_, L, _, T), Os) :-
    sp_words(T, _, Ws), mend_after(Rs, L, Ws, Vs), findall(N, member(w(name, N, _), Ws), Ns0), sort(Ns0, Ns), findall(M, ( member(w(name, M, _), Vs), \+ memberchk(M, Ns) ), Ms0), sort(Ms0, Ms),
    findall(M-N, ( member(M, Ms), member(N, Ns), atom_concat(N, R, M), atom_concat('__', K, R), atomic_list_concat([K1|_], '_', K), atom_number(K1, _) ), Os).

%% the made names in the object that Tree's compiler makes of each of Ps, with debug information
mend_told(Tree, Ps, Rs, Told) :-
    nb_getval('$md', md(W, _, target(cc(C, CX), _, _), J)), mend_new(W, 'g', D), review_sh('mkdir -p ''~w/p''', [D], 5000, _, 0),
    findall(Ln, ( nth1(I, Ps, P), P = p(_, L, Fl, T), mend_any_made(Rs, P, Ms), Ms \== [], ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/p/~w.~w', [D, I, X]), atom_codes(T, TCs), write_file_from_codes(F, TCs), atomic_list_concat(Fl, ' ', FlA), atomic_list_concat(Ms, ',', MA), format(atom(Ln), '~w\t~w\t~w\t~w\n', [I, F, MA, FlA]) ), Lns),
    (   Lns == [] -> Told = []
    ;   atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/list', [D]), write_file_from_codes(LF, LCs), absolute_file_name('coding/repo/mend_out.sh', Sh), mend_with(review_sh('sh ~w ''~w'' ~w ~w ''~w'' ''~w'' ~w; rm -rf ''~w''', [Sh, Tree, C, CX, D, LF, J, D], 1800000, O, _)),
        atomic_list_concat(OLs, '\n', O), findall(Id-N, ( member(OL, OLs), atomic_list_concat([IA, N], '\t', OL), atom_number(IA, I), nth1(I, Ps, p(Id, _, _, _)) ), Told) ).
mend_any_made(Rs, p(_, L, _, T), Ms) :- sp_words(T, _, Ws), mend_after(Rs, L, Ws, Vs), findall(N, member(w(name, N, _), Ws), Ns0), sort(Ns0, Ns), findall(M, ( member(w(name, M, _), Vs), \+ memberchk(M, Ns) ), Ms0), sort(Ms0, Ms).

%% P's made names, Os, under debug information: the last predicate at which the program's name can be put back
mend_exit(P, Os, Tree, Rs, Plan, Exit) :-
    P = p(_, L, Fl, T), nb_getval('$md', md(W, _, Tg, _)), findall(M, member(M-_, Os), Ms), format(atom(D), '~w/marks', [W]), atomic_list_concat(['-g'|Fl], ' ', FlA), mend_with(mend_marks_run(D, Tg, Tree, out, L, T, FlA, [], Ms, Notes)),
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
    (   Out = door(_, _) -> ( How == list -> format(atom(One), '~wone(~w), ', [Pre, VI]) ; One = '' ), format(atom(Cl), '~w(~w) :- ~w~wdoor(~w), !, ~wcommand(~w(~w)).   % one program, refused: it is asked for again in the forms of library(~w)~n', [N, VA, One, Pre, N, Pre, N, VA, Mod])
    ;   findall(U, ( nth1(K, Vs, V), ( K =:= I -> U = 'Name' ; U = V ) ), Us), atomic_list_concat(Us, ', ', UA), format(atom(Cl), '~w(~w) :- ~wshown(~w, Name), !, ~w(~w).   % the program''s name for one of library(~w)''s~n', [N, VA, Pre, VI, N, UA, Mod]) ),
    format(atom(Tmp), '~w.line', [F]), atom_codes(Cl, NCs), write_file_from_codes(Tmp, NCs),
    review_sh('awk -v n=~w -v f=''~w'' ''NR == n { while ((getline l < f) > 0) print l } { print }'' ''~w'' > ''~w.new'' && rm -f ''~w'' ''~w'' && mv ''~w.new'' ''~w''', [L, Tmp, F, F, F, Tmp, F, F], 30000, _, 0), !.

%% ---- the change put into a copy --------------------------------------------------------------------------------

mend_tree(Rs, Plan, Tree) :- nb_getval('$md', md(W, _, _, _)), mend_new(W, 't', Tree), mend_put(Rs, Plan, Tree).
mend_put(Rs9, plan(_, Arg, F0, L, Rep, Own0, Lang, Pre), Tree) :-
    nb_getval('$md', md(_, Base, _, _)), review_sh('rm -rf ''~w'' && cp -al ''~w'' ''~w''', [Tree, Base, Tree], 120000, _, 0),
    atom_concat(Base, Rel, F0), atom_concat(Tree, Rel, F), mend_dir(F, D), sub_atom(Pre, 0, _, 1, Mod),
    %% the rules' file
    nb_getval('$md_out', out(Door, Exit)), ( Door = door(_, _-How) -> ( How == list -> Ro1 = [one/1, door/1, command/1] ; Ro1 = [door/1, command/1] ) ; Ro1 = [] ), ( Exit == none -> Ro2 = Ro1 ; Ro2 = [shown/2|Ro1] ),
    nb_getval('$md_class', Class), nb_getval('$md_fixed', Fx), mend_acting(Class, Rs9, As), ( Class == done -> Rs = As ; append(Fx, As, Rs) ),
    %% no fault of C, no change to C; none of C++, none to C++
    nb_getval('$md_langs', Langs), ( Langs = [La], Lang \== true -> ( La == cpp -> G9 = Lang ; G9 = (\+ Lang) ), ( Own0 == true -> Own = G9 ; Own = (Own0, G9) ) ; Own = Own0 ),
    sw_code(Rs, Langs, Rep-Lang, Pre, [pass/2|Ro2], Cs0), mend_facts_in(Rs, Pre, Door, Rep, Cs0, Cs), sw_text(Cs, Code), mend_head(Rs, Mod, Head), append(Head, Code, All), format(atom(NewF), '~w/~w.pl', [D, Mod]), write_file_from_codes(NewF, All), mend_reads_back(NewF, Cs),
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
%% what the code has as facts of this translator: the kinds of places that a change was right at, all of them while none is known;
%% the variable that keeps a run from what another has kept; and a command with no door has no way back to ask for
mend_facts_in(Rs, Pre, Door, Rep, Cs0, Cs) :-
    atom_concat(Pre, seen, Se), findall(c(Se/2, C, Vs), ( member(M, [first, all]), once(( M == all ; member(N:_, Rs), sub_atom(N, _, _, 0, '_first') )), mend_kinds_of(M, Ks, _), ( Ks == any -> C =.. [Se, M, any], Vs = [] ; mend_kind_clause(Ks, Se, M, C, Vs) ) ), Ss),
    atom_concat(Pre, way_back, Wb), atom_concat(Pre, aside, As), ( nb_current('$md_aside', Av) -> true ; Av = none ), atom_concat(Pre, always, Al), ( nb_current('$md_always', Aw) -> true ; Aw = [] ), atom_concat(Pre, unlike, Un), ( nb_current('$md_unlike', Ul) -> true ; Ul = [] ), findall(c(Un/2, C3, []), ( member(M3-Cs3, Ul), member(C4, Cs3), C3 =.. [Un, M3, C4] ), Uc), findall(c(Al/2, C2, []), ( member(M2-Wa, Aw), member(W1, Wa), ( Rep = tok(_, _, _, _, _, _, Joins), memberchk(W1-W2, Joins) -> true ; W2 = W1 ), C2 =.. [Al, M2, W2] ), Ac),
    findall(X, ( member(X0, Cs0), ( X0 = c(Wb/0, _, _), Door == none -> X = c(Wb/0, Wb, []) ; X0 = c(As/1, _, _), Av \== none -> C1 =.. [As, Av], X = c(As/1, C1, []) ; X0 = c(Al/2, _, _), Ac \== [] -> member(X, Ac) ; X0 = c(Un/2, _, _), Uc \== [] -> member(X, Uc) ; X = X0 ) ), Cs1), append(Cs1, Ss, Cs).
%% those of one sort in one clause
mend_kind_clause(Ks, Se, M, C, Vs) :-
    findall(F-H-A, ( member(K, Ks), functor(K, F, N), ( N =:= 1 -> arg(1, K, X), ( memberchk(F, [put, out, around]) -> H = none, A = X ; H = X, A = none ) ; arg(1, K, H), ( N =:= 2 -> arg(2, K, A) ; arg(2, K, A1), arg(3, K, A2), A = A1-A2 ) ) ), Es), sort(Es, Es1), findall(F-H, member(F-H-_, Es1), Gs0), sort(Gs0, Gs), member(F-H, Gs), findall(A, member(F-H-A, Es1), As),
    (   As == [none] -> K1 =.. [F, H], C =.. [Se, M, K1], Vs = []
    ;   ( H == none -> K1 =.. [F, V], T = V, Vs = ['W' = V] ; As = [_-_|_], memberchk(F, [bb, ba]) -> K1 =.. [F, H, V1, V2], T = V1-V2, Vs = ['A' = V1, 'B' = V2] ; K1 =.. [F, H, V], T = V, Vs = ['W' = V] ), H1 =.. [Se, M, K1], C = (H1 :- memberchk(T, As)) ).
mend_word(C) :- char_code(C, K), ( c_word_start(K) ; c_digit(K) ), !.

%% what the file says of itself: each rule in the language's words, and when it acts
mend_head(Rs, Mod, Cs) :-
    findall(N, ( member(N:_, Rs), sub_atom(N, _, _, 0, '_first') ), F), findall(N, ( member(N:_, Rs), \+ memberchk(N, F) ), A), mend_head_rules(F, FA), mend_head_rules(A, AA),
    nb_getval('$md_out', out(Door, Exit)), ( Exit == none -> EA = '' ; EA = '%% A debugger is told the program''s names (shown/2).\n' ),
    ( F == [] -> F1 = '' ; Door == none -> format(atom(F1), '%% These act before the words are parsed.~n~w', [FA]) ; format(atom(F1), '%% These act before the words are parsed: without them the answer is another one, and no message says so.~n~w', [FA]) ),
    ( Door == none -> NA = '' ; NA = '%% Any answer says the program''s names, not those made here.\n' ),
    (   A == [] -> A1 = ''
    ;   Door == none -> format(atom(A1), '%% These act before the words are parsed.~n~w', [AA])
    ;   format(atom(A1), '%% These act when the program has been refused: the same command runs again with them, and where it is taken that is the~n%% answer; else the program is told of as it stands (command/1). A program that is taken is never changed by them.~n~w', [AA]) ),
    ( nb_current('$md_kinds', KL), member(_-Ks9, KL), Ks9 \== none -> KA = '%% A program is changed only where all that stands around the change, and around every other place of its names, is of a kind that\n%% stood so in a program that the change has made right (seen/2, unlike/2; surely/3 asks). Any other program stays as it is.\n' ; KA = '' ),
    ( Door == none -> WA = '' ; WA = '%% In a command of several files nothing is changed: it has no way back to the words as they stand (way_back/0).\n' ),
    format(codes(Cs), '%% ~w.pl -- FORMS THAT THE LANGUAGE SAYS BY OTHERS: each rule writes one form of a program''s words as another of the~n%% same meaning. Written by the reasoning loop (coding/repo/mend.pl); no word of a rule''s clause is a program''s: a form is~n%% known by its shape.~n~w~w~w~w~w~w~n', [Mod, F1, A1, KA, WA, NA, EA]).
mend_head_rules(Ns, A) :-
    findall(Ls, ( member(N, Ns), sw_why(N, Ws), nth1(I, Ws, Wy), format(atom(Re), '%%~t~24|', []), ( I =:= 1 -> format(atom(Fi), '%%   ~w~t~24|', [N]) ; Fi = Re ), step_wrap(Wy, Fi, Re, 124, Ls) ), Lss), append(Lss, Ls1), findall(L, ( member(L0, Ls1), atom_concat(L0, '\n', L) ), Ls2), atomic_list_concat(Ls2, A).

%% ---- the rules chosen --------------------------------------------------------------------------------------------

%% each alone, over the faults whose words it changes, with the narrowest of its conditions that mends the most; then
%% the fewest that mend what all do, together. A rule that is to act before the parse changes programs that are right too:
%% each that it changes and does not mend counts against its condition
mend_rules(Fs, Names, Plan, Rules, Ids) :-
    findall(p(Id, L, Fl, A)-Ws, ( member(p(Id, L, Fl, A), Fs), sp_words(A, _, Ws) ), FWs),
    findall(R-Ok, ( member(N, Names), mend_wide(N, K), findall(M-(I-Oks), ( between(1, K, I), mend_alone(N:I, FWs, Plan, Oks, NH), length(Oks, L0), L0 > 0, ( mend_after_refusal -> M is -L0 ; M is NH - 2 * L0 ) ), MIs), keysort(MIs, [_-(I1-Ok)|_]), R = N:I1 ), ROs),
    ROs \== [], mend_cover(ROs, [], Cs), findall(N:I, ( member(N, Names), member(N:I, Cs) ), R1), mend_again(Fs, R1, Plan, I1),
    findall(N:I, ( member(N, Names), \+ memberchk(N:_, R1), mend_wide(N, K0), ( mend_after_refusal -> K = K0 ; K = 1 ), between(1, K, I) ), Rest), sp_ready(Rest), mend_more(Rest, Fs, FWs, Names, Plan, R1, I1, Rules, Ids).
mend_alone(R, FWs, Plan, Ok, NH) :-
    sp_ready([R]), findall(P, ( member(P-Ws, FWs), P = p(_, L, _, _), sp_changes(R, L, Ws) ), Hit), Hit \== [], mend_tree([R], Plan, Tree), mend_judge(Tree, Hit, Vs),
    findall(Id, member(Id-ok, Vs), Ok), length(Hit, NH), length(Ok, NO), mend_say('~w alone: ~w of the ~w it changes', [R, NO, NH]).

%% a rule that mends nothing alone may do so after another: each of the rest with those taken, over what is still open
mend_more([], _, _, _, _, Rs, Ids, Rs, Ids).
mend_more([R|Rest], Fs, FWs, Names, Plan, Rs9, Ids0, Rs, Ids) :-
    R = N:_, findall(M0:J0, ( member(M0:J0, Rs9), M0 \== N ), Rs0), findall(P, ( member(P-Ws, FWs), P = p(Id, L, _, _), \+ memberchk(Id, Ids0), mend_after(Rs0, L, Ws, Ws1), sp_changes(R, L, Ws1) ), Hit),
    (   Hit \== [], findall(M:J, ( member(M, Names), member(M:J, [R|Rs0]) ), R1), mend_tree(R1, Plan, Tree), mend_judge(Tree, Hit, Vs), findall(Id, member(Id-ok, Vs), New), New \== []
    ->  length(New, NN), mend_say('~w with them: ~w more', [R, NN]), append(Ids0, New, Ids1), findall(S, ( member(S, Rest), S \= (N:_) ), Rest1), mend_more(Rest1, Fs, FWs, Names, Plan, R1, Ids1, Rs, Ids)
    ;   mend_more(Rest, Fs, FWs, Names, Plan, Rs9, Ids0, Rs, Ids) ).

%% a program's words as those taken leave them: a rule may have a place only then. Where the kinds of places are known that the
%% change keeps to, one with another kind is left as it is, or as the rules that act first leave it
mend_after(Rs, L, Ws0, Ws) :-
    mend_mode(M), mend_kinds_of(M, Ks, _),
    (   Ks == any -> sp_pass_all(Rs, L, Ws0, Ws)
    ;   mend_surely(M, Rs, L, Ws0, Ws1, _) -> Ws = Ws1
    ;   M == all, nb_current('$md_fixed', Fx), Fx \== [], sp_ready(Fx), mend_surely(first, Fx, L, Ws0, Ws2, _) -> Ws = Ws2
    ;   Ws = Ws0 ).
%% ... by a change of the kinds that are known
mend_surely(M, Rs, L, Ws0, Ws, Fs) :-
    mend_kept('$md_always', M, Wa, []), \+ ( member(W, Wa), \+ memberchk(w(_, W, _), Ws0) ), sp_likes(Rs, L, Ws0, Ws, Fs), mend_kinds_of(M, Ks, _), ( Ks == any -> true ; ord_subset(Fs, Ks) ), mend_kept('$md_unlike', M, Cs, []), \+ ( member(C, Cs), ord_subset(C, Fs) ), !.
%% a list for each mode
mend_kept(G, M, V, D) :- ( nb_current(G, L), memberchk(M-V0, L) -> V = V0 ; V = D ).
mend_kept(G, M, V) :- ( nb_current(G, L0) -> true ; L0 = [] ), findall(X, ( member(X, L0), X \= (M-_) ), L), nb_setval(G, [M-V|L]).
%% the change makes another text of this program
mend_acts(Rs, P) :- ( P = p(_, L, _, A) -> true ; P = p(_, L, _, _, A) ), mend_together(Rs, All), sp_words(A, _, Ws), mend_after(All, L, Ws, Us), Us \== Ws, !.

%% the fewest rules that mend what all of them mend: each time the one that adds the most
mend_cover(NOs, Done, Ns) :-
    findall(M-N, ( member(N-Ok, NOs), subtract(Ok, Done, New), length(New, K), M is -K ), KNs), keysort(KNs, [M1-N1|_]),
    ( M1 =:= 0 -> Ns = [] ; memberchk(N1-Ok1, NOs), append(Ok1, Done, D1), Ns = [N1|R], mend_cover(NOs, D1, R) ).

%% ---- the damage ---------------------------------------------------------------------------------------------------

%% first the rules themselves, by the reference alone, over the programs they change, the forms beside the faults and every way
%% in which these can ask about a name (same_watch.pl); then the repository's programs, before and after, and all those forms,
%% before and after
mend_checked(Fs, Ids0, Rs0, Plan, Max, Rules, Ids, Lost) :-
    sp_ready(Rs0), nb_getval('$md', md(_, Base, _, _)), findall(P, ( member(P, Fs), P = p(Id, _, _, _), memberchk(Id, Ids0) ), Ms),
    mend_pool(Base, Rs0, Max, List, NAll), nb_setval('$md_pool', List-NAll), length(List, NL), mend_say('~w of the repository''s ~w programs have words that the rules change', [NL, NAll]), mend_fact_of(pool, NL/NAll),
    nb_getval('$md_beside', Most), mend_beside(Fs, Rs0, Bs9), length(Bs9, NB), mend_spread(Most, Bs9, Bs0), mend_broken(Fs, Rs0, Xs9), length(Xs9, NX), mend_spread(Most, Xs9, Xs), mend_say('~w forms beside the faults have such words too, and ~w programs that are one of them with a word taken out', [NB, NX]),
    ( ( NB > Most ; NX > Most ) -> mend_say('   ... of each of the two ~w at most are asked about, taken evenly', [Most]) ; true ),
    nb_getval('$md_cases', Cs9), findall(P, ( member(P, Cs9), P = p(_, L, _, A), once(( member(R, Rs0), sp_fires(R, L, A) )) ), Cs8), append(Bs0, Cs8, Bs8), mend_first_kinds(Rs0, Plan, Ms, Bs8, List),
    mend_proved(Rs0, Fs, Ms, List, Bs0, Xs, Rs1), Rs1 \== [],
    mend_pieces(Fs, Rs1, List, Ys), length(Ys, NY), nb_getval('$md_right', Right), length(Right, NR), mend_say('~w programs are one of these with a piece that asks about a name; ~w were given that are right', [NY, NR]), nb_getval('$md_cases', Cs0), findall(P, ( member(P, Cs0), P = p(Id, L, _, A), \+ memberchk(p(Id, _, _, _), Right), once(( member(R, Rs1), sp_fires(R, L, A) )) ), Cs), length(Cs, NC), ( NC =:= 0 -> true ; mend_say('~w that were found against a rule once have words that these change', [NC]) ), append([Bs0, Xs, Ys, Right, Cs], Bs),
    mend_judge_kept(forms, all(Base), Bs, BB), mend_before(List, B), findall(E, ( member(E, List), E = l(F, _, _, _), memberchk(F-X, B), ( mend_after_refusal -> X == refused ; \+ memberchk(X, [late, link]) ) ), List1), length(List1, NL1), mend_fact_of(pool_asked, NL1), ( mend_after_refusal -> mend_say('~w of those programs of the repository are refused: the others stay as they are', [NL1]) ; true ),
    mend_rounds(Fs, Rs1, Plan, List1, B, Bs, BB, Rules, Ids, Lost),
    nb_getval('$md_class', C9), nb_getval('$md_fixed', Fx9), nb_getval('$md_mends', Was9), nb_setval('$md_state', st(C9, Fx9, Rules, Was9, Fs, List1, B, Bs, BB)),
    ( C9 == first -> nb_setval('$md_first', st(C9, Fx9, Rules, Was9, Fs, List1, B, Bs, BB)) ; true ).

%% all the rounds; then the change keeps to what it was right in
mend_rounds(Fs, Rs, Plan, List, B, Bs, BB, Rules, Ids, Lost) :-
    mend_round(Fs, Rs, Plan, List, B, Bs, BB, 0, Rules, Ids0, Lost), mend_mode(M), mend_kinds(M, Rules, Plan, Fs, Bs, List, Ids0, Ids).
%% nothing is known yet of where a change is right
mend_unknown :- nb_setval('$md_kinds', []), nb_setval('$md_always', []), nb_setval('$md_aside', none), nb_setval('$md_unlike', []), nb_setval('$md_right_likes', []).
mend_mode(M) :- ( mend_after_refusal -> M = all ; M = first ).
mend_kinds_of(M, Ks, L) :- ( nb_current('$md_kinds', L0) -> true ; L0 = [] ), ( select(M-Ks, L0, L) -> true ; Ks = any, L = L0 ).

%% A rule's conditions say where it is wrong, as far as anybody thought of it. What nobody asked about may stand in a form that no
%% condition was ever made for. So the programs that the change has made right say where it acts: what is around each word that
%% it touches in them (same_rules.pl, likes/3) goes with it as its facts, and a program with anything else stays as it is.
%% One that was right before says nothing: there was no need.
%% The first of these are known before the proof: the faults that the rules mend, the forms beside them, the programs that were
%% found against a rule once and the repository's own, those that are right by the change alone. Whatever the change keeps
%% away from needs no condition more
mend_first_kinds(Rs, Plan, Ms, Bs0, List) :-
    nb_getval('$md', md(_, Base, _, _)), mend_mode(M), mend_together(Rs, All), mend_tree(Rs, Plan, Tree), mend_judge_kept(forms, all(Base), Bs0, V0),
    findall(P, ( member(P, Bs0), P = p(Id, L, _, A), memberchk(Id-V, V0), ( M == all -> V == refused ; memberchk(V, [refused, wrong]) ), sp_words(A, _, Ws), sp_pass_all(All, L, Ws, Us), Us \== Ws ), Ps1), mend_judge_again(Tree, Rs, Ps1, V1), findall(P, ( member(P, Ps1), P = p(Id, _, _, _), memberchk(Id-ok, V1) ), P2),
    mend_before(List, B0), findall(E, ( member(E, List), E = l(F, _, _, _), memberchk(F-X, B0), ( M == all -> X == refused ; \+ memberchk(X, [late, link]) ) ), L1), mend_pool_run(Tree, L1, A0), mend_changed(B0, A0, Ds0), mend_not_better(Ds0, L1, B0, A0, Ds), findall(F, ( member(F, Ds0), \+ memberchk(F, Ds) ), Gp), mend_programs(L1, Ps9), mend_the_programs(Gp, Ps9, P3),
    append([Ms, P2, P3], P4), mend_kinds_from(P4, All, NP, Ks, Wa), length(Ks, NK), length(Ps1, N1), length(P2, N2), mend_say('~w of ~w forms beside the faults are right by the change', [N2, N1]),
    ( NP =:= 0 -> true ; mend_kinds_of(M, _, L0), nb_setval('$md_kinds', [M-Ks|L0]), mend_always(M, Wa), mend_say('it acts where all around it is as in one of the ~w programs that it has made right: ~w kinds of places', [NP, NK]),
      findall(P, ( member(P, Ps1), P = p(Id, _, _, _), memberchk(Id-V, V0), V == refused, memberchk(Id-wrong, V1) ), Pw), mend_keep_away(Rs, Pw, _) ).
%% ... and the marks and keywords, but the most common, that stand at a place of the change in all of them: a program without one of
%% these is asked nothing
mend_kinds_from(Ps, All, NP, Ks, Wa) :-
    findall(Xs-Vs, ( member(p(_, L, _, A), Ps), sp_words(A, _, Ws), sp_likes(All, L, Ws, Us, Xs), Us \== Ws, Xs \== [far], findall(W, ( member(X, Xs), mend_kind_word(X, W), \+ memberchk(W, ['{', '}', '(', ')', ';', ',']), once(( member(w(K, W, _), Ws), memberchk(K, [mark, keyword]) )) ), Vs0), sort(Vs0, Vs) ), XVs),
    length(XVs, NP), pairs_keys_values(XVs, Xss, Vss), mend_mode(M), mend_kept('$md_right_likes', M, Xss), append(Xss, Ys), sort(Ys, Ks), ( Vss = [V1|Vr] -> foldl([V, A0, A1]>>ord_intersection(A0, V, A1), Vr, V1, Wa) ; Wa = [] ).
mend_always(M, Wa) :- mend_kept('$md_always', M, Wa).
mend_kind_word(K, W) :- functor(K, F, N), memberchk(F, [a, b, ba, bb, w, put, out]), ( N =:= 1 -> I = 1 ; between(2, N, I) ), arg(I, K, W), atom(W).
%% Where the change is wrong though each kind of place is known: two kinds, or three, that are together there and in no program
%% that it has made right. It keeps away from these; the fewest that do for all. Left: those for which there are none
mend_keep_away(Rs, Ps, Left) :-
    mend_mode(M), mend_together(Rs, All), mend_kept('$md_right_likes', M, Gs, []),
    findall(P-Fs, ( member(P, Ps), P = p(_, L, _, A), sp_words(A, _, Ws), mend_surely(M, All, L, Ws, Us, Fs), Us \== Ws ), PFs),
    (   ( PFs == [] ; Gs == [] ) -> findall(P, member(P-_, PFs), Left)
    ;   findall(F, ( member(_-Fs, PFs), member(F, Fs) ), Fa0), sort(Fa0, Fa), findall(F-Is, ( member(F, Fa), findall(I, ( nth1(I, Gs, G), ord_memberchk(F, G) ), Is) ), Ix), list_to_assoc(Ix, As),
        findall(N-C, ( nth1(N, PFs, _-Fs), mend_never_together(Fs, As, C) ), NCs0), sort(NCs0, NCs), findall(N, nth1(N, PFs, _), Ns), mend_fewest(Ns, NCs, Cs), mend_kept('$md_unlike', M, C0, []), append(C0, Cs, C1), sort(C1, C2), mend_kept('$md_unlike', M, C2),
        findall(P, ( nth1(N, PFs, P-_), \+ memberchk(N-_, NCs) ), Left), length(PFs, NP), length(Left, NL), NK is NP - NL, length(Cs, NC), ( NC =:= 0 -> true ; mend_say('   ... from ~w of ~w it keeps away by ~w pairs of kinds that no right one has together', [NK, NP, NC]) ) ).
%% (three only where no two do)
mend_never_together(Fs, As, C) :- findall([A, B], ( append(_, [A|R], Fs), get_assoc(A, As, IA), member(B, R), get_assoc(B, As, IB), mend_apart(IA, IB) ), Cs), Cs \== [], !, member(C, Cs).
mend_never_together(Fs, As, C) :- findall([A, B, D], ( append(_, [A|R], Fs), get_assoc(A, As, IA), append(_, [B|R1], R), get_assoc(B, As, IB), ord_intersection(IA, IB, I2), member(D, R1), get_assoc(D, As, ID), mend_apart(I2, ID) ), Cs), member(C, Cs).
mend_apart([], _) :- !.
mend_apart(_, []) :- !.
mend_apart([A|As], [B|Bs]) :- ( A < B -> mend_apart(As, [B|Bs]) ; A > B -> mend_apart([A|As], Bs) ).
%% each time the one that most of those have that are left
mend_fewest(Ns, NCs, Cs) :-
    findall(C-N, ( member(N-C, NCs), memberchk(N, Ns) ), CNs0), msort(CNs0, CNs), mend_most(CNs, none, 0, C1, K1), ( K1 =:= 0 -> Cs = [] ; findall(N, ( member(N, Ns), \+ memberchk(N-C1, NCs) ), Ns1), Cs = [C1|Cs1], mend_fewest(Ns1, NCs, Cs1) ).
mend_most([], C, K, C, K).
mend_most([C-_|R], C0, K0, C1, K1) :- mend_most_of(R, C, 1, K, R1), ( K > K0 -> mend_most(R1, C, K, C1, K1) ; mend_most(R1, C0, K0, C1, K1) ).
mend_most_of([D-_|R], C, K0, K, R1) :- D == C, !, K2 is K0 + 1, mend_most_of(R, C, K2, K, R1).
mend_most_of(R, _, K, K, R).
%% ... and those that are right at the end say it anew; then each of them once more, by the compiler with these facts, and what was
%% built wrong or let pass before
mend_kinds(M, Rs, Plan, Fs, Bs, List, Ids0, Ids) :-
    nb_getval('$md_good', good(Zs, Gp)), mend_together(Rs, All), findall(P, ( member(P, Fs), P = p(Id, _, _, _), memberchk(Id, Ids0) ), P1), findall(Id, ( member(z(Id, V, ok), Zs), V \== ok ), Gb), mend_the_programs(Gb, Bs, P2), mend_programs(List, Ps9), mend_the_programs(Gp, Ps9, P3),
    append([P1, P2, P3], P4), mend_kinds_from(P4, All, NP, Ks, Wa), length(Ks, NK),
    mend_kinds_of(M, _, L0), nb_setval('$md_kinds', [M-Ks|L0]), mend_always(M, Wa), mend_fact_of(kinds, NK/NP), mend_say('it acts where all around it has been seen in one of the ~w programs that it made right: ~w kinds of places', [NP, NK]),
    findall(Id, ( member(z(Id, V, W), Zs), once(( V == refused, W == wrong ; W == taken, memberchk(V, [invalid, told]) )) ), Was), mend_the_programs(Was, Bs, P5), mend_tree(Rs, Plan, Tree),
    mend_judge(Tree, P1, V1), findall(Id, member(Id-ok, V1), Ids), Ids \== [], append(P2, P5, P6), mend_judge_all(Tree, P6, V6), findall(E, ( member(E, List), E = l(F, _, _, _), memberchk(F, Gp) ), L3), mend_pool_run(Tree, L3, V3), mend_pool_same(L3, V3, Gn),
    findall(x, ( member(Id, Gb), memberchk(Id-ok, V6) ), X1), length(X1, N1), findall(x, ( member(z(Id, refused, wrong), Zs), memberchk(Id-wrong, V6) ), X2), length(X2, N2), findall(x, ( member(z(Id, V, taken), Zs), memberchk(V, [invalid, told]), memberchk(Id-taken, V6) ), X3), length(X3, N3),
    length(Ids0, N0), length(Ids, N9), length(Gb, NG), length(Gp, NGp), length(Gn, NGn), findall(x, member(z(_, refused, wrong), Zs), Y2), length(Y2, NW), findall(x, ( member(z(_, V, taken), Zs), memberchk(V, [invalid, told]) ), Y3), length(Y3, NT),
    mend_say('   ... ~w of the ~w mended ones are right so, ~w of the ~w forms, ~w of the ~w programs of the repository; of ~w that were refused and wrong then ~w are, of ~w that the reference refuses and it took ~w', [N9, N0, N1, NG, NGn, NGp, NW, N2, NT, N3]),
    nb_getval('$md_class', C), nb_getval('$md_facts', Fcs), ( memberchk((C+forms)-(_/NV), Fcs) -> mend_fact_of(forms, N1/NV) ; true ), mend_fact_of(worse, N2), mend_fact_of(let_pass, N3), mend_fact_of(pool_better, NGn),
    ( M == first, nb_getval('$md_aside', none) -> mend_find_aside(P1, Tree) ; true ).
%% those of the repository's programs that are the reference's
mend_pool_same([], _, []).
mend_pool_same([E|Es], V, Gs) :- E = l(F, _, _, _), ( mend_not_better([F], [E], [F-'?'], V, []) -> Gs = [F|G1] ; Gs = G1 ), mend_pool_same(Es, V, G1).

%% A TRANSLATOR MAY KEEP WHAT IT MADE OF A FILE, under the file's name and text; and the run without the rules, or with all of them,
%% would be given what the first one kept. One of the mended programs is built, then built without the rules in the same
%% home: that is to be what such a run makes in a home of its own. Where it is not, the variable is looked for by which
%% the translator itself can be told to keep nothing
mend_find_aside(Ps, Tree) :-
    nb_getval('$md', md(W, _, target(cc(C, CX), _, _), _)), nb_getval('$md_all', All), All \== none, atom_concat(PU, 'ALL', All), atom_concat(PU, 'OFF', Off), Ps = [p(_, L, Fl, A)|_], !,
    mend_new(W, 'k', D), ( L == c -> X = c, Cc = C ; X = cpp, Cc = CX ), atomic_list_concat(Fl, ' ', FlA), review_sh('mkdir -p ''~w/a'' ''~w/b''', [D, D], 5000, _, 0), format(atom(F), '~w/p.~w', [D, X]), atom_codes(A, Cs), write_file_from_codes(F, Cs),
    review_sh('cd ''~w/~w'' && grep -rhoE ''[A-Z][A-Z0-9_]*CACHE[A-Z0-9_]*'' --include=''*.pl'' --include=''*.sh'' . 2>/dev/null | sort | uniq -c | sort -rn | awk ''{ print $2 }'' | grep NO', [Tree, '.'], 30000, O, _), atomic_list_concat(Vs0, '\n', O), findall(V1, ( member(V, Vs0), V \== '', atom_concat(V, '=1', V1) ), Vs),
    format(atom(Cm), 'cd ''~w''; n() { HOME=''~w''/$1 timeout 100 env $2 ''~w/~w'' ~w -w -c p.~w > /dev/null 2>&1; cksum < p.o 2>/dev/null; rm -f p.o; }; n b ~w=1; n b ~w=1; ', [D, D, Tree, Cc, FlA, X, Off, Off]),
    review_sh('~w n a; n a ~w=1', [Cm, Off], 500000, O1, _), atomic_list_concat([B1, B2, _, S1|_], '\n', O1),
    (   B1 \== B2 -> mend_say('what the translator makes of a program is another each time: whether it keeps something is not asked', [])
    ;   S1 == B1 -> mend_say('a run without the rules is given nothing that one with them has kept', [])
    ;   member(V, Vs), review_sh('cd ''~w''; HOME=''~w/a'' ~w=1 ~w timeout 100 ''~w/~w'' ~w -w -c p.~w > /dev/null 2>&1; cksum < p.o', [D, D, Off, V, Tree, Cc, FlA, X], 200000, O2, _), atomic_list_concat([B1|_], '\n', O2)
    ->  nb_setval('$md_aside', V), mend_fact(aside, V), mend_say('a run without the rules is given what one with them has kept: the other runs have ~w', [V])
    ;   mend_say('a run without the rules is given what one with them has kept, and no variable of the translator''s keeps it from that', []) ).
mend_find_aside(_, _).

%% a round: the rules' tree, what it does to all of them, and what is lost. A rule that loses a program gets a test more, one
%% that leaves the lost ones alone and still takes those that it mends; where no test does it, its narrower condition; else it
%% goes out. Then again, until nothing is lost
mend_round(Fs, Rs, Plan, List, B0, Bs, BB, K, Rules, Ids, Lost) :-
    mend_tree(Rs, Plan, Tree), mend_judge(Tree, Fs, V1), findall(Id, member(Id-ok, V1), Ids1), length(Ids1, NI), mend_say('with ~w: ~w mended', [Rs, NI]), Ids1 \== [],
    mend_pool_run(Tree, List, A0), mend_sure(Tree, List, B0, A0, B, A), mend_changed(B, A, Ds0), mend_not_better(Ds0, List, B, A, Ds), length(Ds, ND), length(Ds0, N0), NG is N0 - ND, mend_say('of the repository''s programs ~w are the reference''s now and were not, ~w are not as they were: ~w', [NG, ND, Ds]), mend_fact_of(pool_better, NG),
    findall(P-V, ( member(P, Bs), P = p(Id, _, _, _), memberchk(Id-V, BB), ( mend_after_refusal -> V \== ok ; true ), once(( member(R, Rs), P = p(_, L, _, T), sp_fires(R, L, T) )), mend_acts(Rs, P) ), PVs), findall(P, member(P-_, PVs), Bs1), mend_judge_again(Tree, Rs, Bs1, BA),
    findall(z(Id, V, W), ( member(p(Id, _, _, _)-V, PVs), ( memberchk(Id-W, BA) -> true ; W = suspect ) ), Zs0), mend_lost_alone(Tree, Bs, Zs0, Zs), findall(Id-V, ( member(Id-Vb, BB), ( memberchk(z(Id, Va, _), Zs) -> V = Va ; V = Vb ) ), BB1), findall(Id, ( member(z(Id, V, ok), Zs), V \== ok ), Gb), findall(Id, ( member(z(Id, ok, V), Zs), V \== ok ), Lb), findall(Id, member(z(Id, refused, wrong), Zs), Wb0), nb_getval('$md_shown', Sh), findall(Id, ( member(Id, Wb0), \+ memberchk(Id, Sh) ), Wb),
    findall(x, ( member(z(_, V, _), Zs), \+ memberchk(V, [invalid, told, taken, noanswer]) ), Vx), length(Vx, NV), findall(x, ( member(z(_, V, _), Zs), memberchk(V, [invalid, told, taken]) ), Vi), length(Vi, NIv), length(Gb, NGb), length(Lb, NLb), length(Wb0, NWb),
    findall(Id-V, ( member(z(Id, V, taken), Zs), memberchk(V, [invalid, told]) ), Lt0), length(Lt0, NL0), mend_refusals(Lt0, Bs, Rs, Lt), length(Lt, NLt), NLu is NL0 - NLt,
    mend_say('of ~w forms that are programs ~w are right now and were not, ~w were and are not, ~w were refused and are wrong with no word; of ~w texts that the reference refuses ~w lose their refusal, ~w that were refused for another reason than the reference''s are built', [NV, NGb, NLb, NWb, NIv, NLt, NLu]),
    mend_fact_of(forms, NGb/NV), mend_fact_of(refused, NIv), mend_fact_of(let_pass, NLu), mend_fact_of(worse, NWb),
    findall(F9, ( member(F9, Ds0), \+ memberchk(F9, Ds) ), Gp), nb_setval('$md_good', good(Zs, Gp)),
    %% what two kinds of places together keep the change from needs no rule to change
    findall(Id, member(Id-_, Lt0), Lp), append([Lb, Wb0, Lp], Ba0), mend_the_programs(Ba0, Bs, Ba1), mend_programs(List, Ps8), mend_the_programs(Ds, Ps8, Ba2), append(Ba1, Ba2, Ba), length(Ba, NBa), mend_keep_away(Rs, Ba, _), findall(P, ( member(P, Ba), \+ mend_acts(Rs, P) ), Ka), length(Ka, NKa),
    (   NBa > 0, NKa > 0, K < 12 -> K2 is K + 1, mend_round(Fs, Rs, Plan, List, B, Bs, BB1, K2, Rules, Ids, Lost)
    ;   mend_round_on(Fs, Rs, Plan, List, B, Bs, BB1, K, Ids1, Ds, Lb, Lt, Wb, Bs1, Rules, Ids, Lost) ).
mend_round_on(Fs, Rs, Plan, List, B, Bs, BB1, K, Ids1, Ds, Lb, Lt, Wb, _, Rules, Ids, Lost) :-
    mend_blame(Ds, List, Lb, Bs, Rs), mend_uncovered(Wb, Bs, Rs, Own), append([Lb, Lt, Wb], Bad0), mend_the_programs(Bad0, Bs, Bad1), mend_programs(List, Ps9), mend_the_programs(Ds, Ps9, Bad2), append(Bad1, Bad2, Bad), length(Bad0, NB0), length(Bad1, NB0),
    (   Bad == [], mend_needed(Rs, Rs, Fs, Ids1, Plan, Rn), Rn \== Rs -> mend_round(Fs, Rn, Plan, List, B, Bs, BB1, K, Rules, Ids, Lost)
    ;   Bad == [] -> mend_round_ends(Rs, B), Rules = Rs, Ids = Ids1, Lost = []
    ;   K >= 12 -> Rules = Rs, Ids = Ids1, append(Ds, Bad0, Lost), mend_fact_of(forms_lost, Lb), mend_fact_of(forms_worse, Wb), mend_say('no more rounds: ~w stay lost', [Lost])
    ;   findall(P, ( member(P, Fs), P = p(Id, _, _, _), memberchk(Id, Ids1) ), Keep), mend_stricter(Rs, Bad, Keep, Own, R1),
        %% no rule is another one now: a round more would say the same. What the compiler's own fault is behind is told of
        %% (mend_uncovered/4); the rest is lost by no rule that anybody here can name
        (   R1 == Rs -> nb_getval('$md_shown', Sh2), findall(Id, ( member(Id, Bad0), \+ memberchk(Id, Sh2) ), Bad3), append(Ds, Bad3, Lost1),
            ( Lost1 == [] -> mend_round_ends(Rs, B), Rules = Rs, Ids = Ids1, Lost = [] ; Rules = Rs, Ids = Ids1, Lost = Lost1, mend_fact_of(forms_lost, Lb), mend_fact_of(forms_worse, Wb), mend_say('no rule is at fault in them: ~w stay lost', [Lost]) )
        ;   mend_say('the rules for the next round: ~w', [R1]), R1 \== [], K1 is K + 1, mend_round(Fs, R1, Plan, List, B, Bs, BB1, K1, Rules, Ids, Lost) ) ).
%% What a program is by the change hangs on what the rules make of its words. So a round asks only about those that its rules write
%% otherwise than the rules of a round before did; the others are what they were: mend_seen(Text, Id, Class, Verdict, How), How alone
%% where it had a call of its own
:- dynamic(mend_seen/5).
mend_judge_again(Tree, Rs, Ps, Vs) :-
    nb_getval('$md_class', C), mend_together(Rs, All), findall(P-T, ( member(P, Ps), P = p(_, L, _, A), sp_words(A, Pre, Ws), mend_after(All, L, Ws, Us), sp_text(Pre, Us, T) ), PTs), nb_setval('$md_texts', PTs),
    findall(P, ( member(P-T, PTs), P = p(Id, _, _, _), \+ mend_seen(T, Id, C, _, _) ), New), length(Ps, N), length(New, NN), ( NN < N -> mend_say('of ~w forms ~w are written otherwise than in a round before', [N, NN]) ; true ),
    mend_judge_all(Tree, New, Vn), forall(( member(p(Id, _, _, _)-T, PTs), memberchk(Id-V, Vn) ), assertz(mend_seen(T, Id, C, V, batch))),
    findall(Id-V, ( member(p(Id, _, _, _)-T, PTs), once(mend_seen(T, Id, C, V, _)) ), Vs).
%% what seems lost, or worse, is asked about again, each program in a call of its own, over both
mend_lost_alone(Tree, Bs, Zs0, Zs) :-
    nb_getval('$md_class', C), nb_getval('$md_texts', PTs),
    findall(Id, ( member(z(Id, V, W), Zs0), once(( V == ok, W \== ok ; V == refused, W == wrong ; W == taken, memberchk(V, [invalid, told]) )), \+ ( memberchk(p(Id, _, _, _)-T, PTs), mend_seen(T, Id, C, _, alone) ) ), Ids),
    (   Ids == [] -> Zs = Zs0
    ;   nb_getval('$md', md(_, Base, _, _)), mend_the_programs(Ids, Bs, Ps), setenv('REVIEW_ALONE', 1), ( mend_judge_kept(lone, all(Base), Ps, V0), mend_judge_all(Tree, Ps, V1) -> true ; V0 = [], V1 = [] ), setenv('REVIEW_ALONE', 0),
        forall(( member(Id-Wb, V1), memberchk(p(Id, _, _, _)-T, PTs) ), ( retractall(mend_seen(T, Id, C, _, _)), assertz(mend_seen(T, Id, C, Wb, alone)) )),
        findall(z(Id, Va, Wa), ( member(z(Id, V, W), Zs0), ( memberchk(Id-Vb, V0) -> Va = Vb ; Va = V ), ( memberchk(Id-Wb, V1) -> Wa = Wb ; Wa = W ) ), Zs) ).
%% a rule that none of the mended programs needs any more goes out, one after the other: only those are asked about of which the others
%% make another text without it
mend_needed([], Rs, _, _, _, Rs).
mend_needed([R|Todo], Rs0, Fs, Ids, Plan, Rs) :-
    findall(Q, ( member(Q, Rs0), Q \== R ), Qs),
    (   Qs \== [], mend_together(Rs0, All), mend_together(Qs, Some), findall(P, ( member(P, Fs), P = p(Id, L, _, A), memberchk(Id, Ids), sp_words(A, _, Ws), mend_after(All, L, Ws, Us), mend_after(Some, L, Ws, Vs), Us \== Vs ), Ms),
        ( Ms == [] -> true ; mend_tree(Qs, Plan, T), mend_judge_sure(T, Ms, Js), \+ ( member(_-V, Js), V \== ok ) )
    ->  mend_say('no program needs ~w any more', [R]), Rs1 = Qs ; Rs1 = Rs0 ), mend_needed(Todo, Rs1, Fs, Ids, Plan, Rs).

%% nothing is lost. How many of the repository's programs have words for the rules is said of those that are left
mend_round_ends(Rs, B) :-
    mend_fact_of(forms_lost, []), mend_fact_of(forms_worse, []), nb_getval('$md_pool', List-NAll), nb_getval('$md', md(_, Base, _, _)),
    findall(F, ( member(l(F, _, L, _), List), atomic_list_concat([Base, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), sp_words(A, _, Ws), mend_in_pool(L, A, Ws, Rs, [_|_]) ), Fs), length(Fs, NL), mend_fact_of(pool, NL/NAll),
    findall(F, ( member(F, Fs), memberchk(F-X, B), ( mend_after_refusal -> X == refused ; \+ memberchk(X, [late, link]) ) ), Fa), length(Fa, NA), mend_fact_of(pool_asked, NA).
%% the programs of these names, from a list of p/4 or p/5
mend_the_programs([], _, []).
mend_the_programs([Id|Ids], Ps, Qs) :- ( memberchk(p(Id, L, Fl, T), Ps) -> Qs = [p(Id, L, Fl, T)|Qs1] ; memberchk(p(Id, L1, Fl1, _, T1), Ps) -> Qs = [p(Id, L1, Fl1, T1)|Qs1] ; Qs = Qs1 ), mend_the_programs(Ids, Ps, Qs1).
%% Each rule that changes one of the lost programs gets a test more, or its narrower condition, or goes out. Own: those that the
%% compiler builds wrong by a fault that it has in the rule's text too. Where no test keeps only such ones from the rule it stays,
%% and they are told of (mend_uncovered/4)
mend_stricter(Rs0, Bad, Keep, Own, Rs) :- mend_stricter_(Rs0, Rs0, Bad, Keep, Own, Rs1), mend_one_each(Rs1, Rs).
mend_stricter_([], _, _, _, _, []).
mend_stricter_([R|Rs], All, Bad, Keep, Own, Rs1) :-
    mend_at_fault(R, Bad, Not), findall(P, ( member(P, Not), P = p(Id, _, _, _), \+ memberchk(Id, Own) ), Not1), mend_needed_by(R, All, Keep, Ke),
    length(Not, NN), length(Ke, NK),
    (   Not == [] -> Rs1 = [R|Rs2]
    ;   mend_learnt(R, Ke, Not, R1, As) -> mend_say('~w loses ~w and is needed by ~w: with ~w it leaves those alone', [R, NN, NK, As]), Rs1 = [R1|Rs2]
    ;   Not1 == [] -> mend_say('~w uncovers a fault that the compiler has in the rule''s text too, in ~w programs: it stays', [R, NN]), mend_show(Not), Rs1 = [R|Rs2]
    ;   Not1 \== Not, mend_learnt(R, Ke, Not1, R1, As) -> length(Not1, N1), mend_say('~w loses ~w and is needed by ~w: with ~w it leaves those alone', [R, N1, NK, As]), Rs1 = [R1|Rs2]
    ;   mend_less([R], [R], L1), mend_say('~w loses ~w, and no test keeps them from the ~w that need it: ~w', [R, NN, NK, L1]), sp_ready(L1), append(L1, Rs2, Rs1) ),
    mend_stricter_(Rs, All, Bad, Keep, Own, Rs2).
%% the programs that a rule is there for; where it has a place in none, the programs as the other rules leave them
mend_needed_by(R, All, Keep, Ke) :-
    findall(P, ( member(P, Keep), P = p(_, L, _, A), sp_fires(R, L, A) ), Ke0),
    (   Ke0 \== [] -> Ke = Ke0
    ;   findall(M, ( member(M, All), M \== R ), Ms), findall(p(Id, L, Fl, A1), ( member(p(Id, L, Fl, A), Keep), sp_words(A, Pre, Ws), mend_after(Ms, L, Ws, Ws1), Ws1 \== Ws, sp_changes(R, L, Ws1), sp_text(Pre, Ws1, A1) ), Ke) ).
%% the programs that a rule is at fault in: those that the proof says it of (Rule-Program), or where only the program is known
%% those that it changes
mend_at_fault(R, Bad, Not) :- findall(P, ( member(B, Bad), ( B = (R1-P) -> R1 == R ; P = B, P = p(_, L, _, A), sp_fires(R, L, A) ) ), Not0), sort(Not0, Not).
%% a rule that came back beside itself: the narrower one of the two
mend_one_each([], []).
mend_one_each([N:I|Rs], Qs) :- mend_one_each(Rs, Qs1), ( select(N:J, Qs1, Qs2) -> K is min(I, J), Qs = [N:K|Qs2] ; Qs = [N:I|Qs1] ).
mend_show(Ps) :- nb_getval('$md_shown', S0), findall(Id, ( member(p(Id, _, _, _), Ps), \+ memberchk(Id, S0) ), Ids), append(S0, Ids, S), nb_setval('$md_shown', S), mend_fact(uncovered, S).
%% of programs that were refused and are built wrong now those in which the rules are right by the reference and the compiler, with
%% no rule, has their text wrong with no word: a fault that it had before. The first of these texts are kept, for a later run
mend_uncovered([], _, _, []) :- !.
mend_uncovered(Ids0, Bs, Rs, Own) :-
    nb_getval('$md', md(W, Base, target(_, ref(C, Cxx), _), J)), mend_new(W, 'u', D), mend_together(Rs, All),
    findall(u(Id, L, Fl, A0, A1), ( member(Id, Ids0), memberchk(p(Id, L, Fl, A), Bs), sp_words(A, Pre, Ws), mend_after(All, L, Ws, Ws1), sp_text(Pre, Ws, A0), sp_text(Pre, Ws1, A1) ), Us),
    findall(x(L, Fl, W, A0, A1), member(u(_, L, Fl, A0, A1), Us), Xs), same_texts(Xs, [work(D), jobs(J), ref(C, Cxx)], Vs), findall(p(Id, L, Fl, A1), ( member(I-same, Vs), nth1(I, Us, u(Id, L, Fl, _, A1)) ), Qs),
    nb_getval('$md_class', K), nb_setval('$md_class', first), mend_judge(Base, Qs, Js), nb_setval('$md_class', K), findall(Id, member(Id-wrong, Js), Own),
    ( length(Few, 5), append(Few, _, Own) -> true ; Few = Own ), forall(( member(Id, Few), member(p(Id, L, _, T), Qs) ), ( mend_keep(W, L, T, F), mend_say('   ~w: the compiler builds the rule''s text wrong too: ~w', [Id, F]) )).

%% the rule under its own name, with the tests that were found
mend_learnt(R, Keep, Not, N1:1, As) :-
    R = N:I, Keep \== [], sl_fixed(N, I, V), sl_stronger(V, Keep, Not, 3, W, As), sl_named(W, N, N1),
    %% the tests that its first form has been given already, and these
    ( nb_getval('$md_facts', Fs), memberchk(learnt-L0, Fs) -> true ; L0 = [] ), ( memberchk(N-A0, L0) -> true ; A0 = [] ), append(A0, As, A1), mend_fact(learnt, [N1-A1|L0]), mend_root(R, R0), mend_rooted(N1, R0),
    ( nb_current('$md_wider', F0), memberchk(N-W0, F0) -> nb_setval('$md_wider', [N1-W0|F0]) ; true ).

%% programs with a piece of same_watch.pl in them: for each rule the shortest that it changes and that read no header, each with
%% each group of pieces behind every declaration, where the rule still has its place
mend_pieces(Fs, Rs, List, Ys) :-
    nb_getval('$md_pieces', M),
    mend_others(Fs, List, Ps9), findall(p(F, L, Fl, A), ( member(p(F, L, Fl, _, A), Ps9), \+ sub_atom(A, _, _, _, 'include') ), Ps1), findall(P, ( member(P, Fs), P = p(_, L, _, _), mend_speaks(L) ), Fs1), append(Fs1, Ps1, Ps), findall(K-P, ( member(P, Ps), P = p(_, _, _, A), \+ sp_apart(A), atom_length(A, K), K < 1500 ), KPs0), msort(KPs0, KPs1), pairs_values(KPs1, Ps2),
    findall(k(L, Fl, T)-p(Id+G, L, Fl, T), ( member(R, Rs), mend_firing(R, M, Ps2, p(Id, L, Fl, A)), sp_words(A, Pre, Ws), sa_groups(L, Gs), member(G, Gs), sa_watched(L, G, Ws, Vs), sp_changes(R, L, Vs), sp_text(Pre, Vs, T) ), TPs0), msort(TPs0, TPs), mend_first_text(TPs, Ys).
%% the repository's programs of the list but those that stand among Fs already
mend_others(Fs, List, Ps) :- mend_programs(List, Ps0), findall(T, ( member(p(_, _, _, A), Fs), mend_trimmed(A, T) ), Ts0), sort(Ts0, Ts), findall(P, ( member(P, Ps0), P = p(_, _, _, _, A), mend_trimmed(A, T), \+ memberchk(T, Ts) ), Ps).
mend_firing(R, M, Ps, P) :- findall(Q, ( nb_setval('$md_k', 0), member(Q, Ps), nb_getval('$md_k', K), ( K >= M -> !, fail ; true ), Q = p(_, L, _, A), sp_fires(R, L, A), K1 is K + 1, nb_setval('$md_k', K1) ), Qs), member(P, Qs).

%% what the repository's compiler makes of its programs, each run once; with MEND_CACHE, a directory, once for a commit
mend_before(List, B) :-
    nb_getval('$md_before', B9), nb_getval('$md', md(_, Base, _, _)), ( B9 == [], mend_cache(CF), exists_file(CF) -> open(CF, read, S), mend_terms(S, B0), close(S) ; B0 = B9 ), findall(E, ( member(E, List), E = l(F, _, _, _), \+ memberchk(F-_, B0) ), New),
    mend_pool_run(Base, New, B1), append(B0, B1, B2), nb_setval('$md_before', B2), ( New \== [], mend_cache(CF1) -> open(CF1, write, S1), forall(member(X, B2), format(S1, '~q.~n', [X])), close(S1) ; true ), findall(F-V, ( member(l(F, _, _, _), List), memberchk(F-V, B2) ), B).

mend_cache(F) :- getenv('MEND_CACHE', D), D \== '', nb_getval('$md_facts', L), memberchk(commit-At, L), At \== none, memberchk(clean-yes, L), nb_getval('$md_own', Own), ( Own == none -> X = '' ; X = '-out' ), mend_ref_key(Kr), format(atom(F), '~w/before-~w~w-~w.pl', [D, At, X, Kr]).

mend_again(Fs, Rs, Plan, Ids) :- mend_tree(Rs, Plan, T), mend_judge_sure(T, Fs, Vs), findall(Id, member(Id-ok, Vs), Ids), length(Ids, L), mend_say('with ~w ~w are mended', [Rs, L]).

%% of texts that the reference refuses and that are built now those that lose something: the refusal was in the reference's own
%% words, or a rule has made a program of the text. The others were refused for a fault that is mended now, and the compiler has
%% no word for what is wrong in them in any form
mend_refusals([], _, _, []) :- !.
mend_refusals(Lt0, Bs, Rs, Lt) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'e', D), review_sh('mkdir -p ''~w''', [D], 5000, _, 0),
    mend_together(Rs, All),
    forall(( nth1(I, Lt0, Id-_), memberchk(p(Id, L, Fl, A), Bs) ), ( sp_words(A, Pre, Ws), mend_after(All, L, Ws, Ws1), sp_text(Pre, Ws1, T), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/~w.~w', [D, I, X]), atom_codes(T, Cs), write_file_from_codes(F, Cs), atomic_list_concat(Fl, ' ', FA), atom_concat(F, '.fl', FF), atom_codes(FA, FCs), write_file_from_codes(FF, FCs) )),
    review_sh('cd ''~w'' && ls | grep -v ''[.]fl$'' | xargs -P ~w -I{} sh -c ''case {} in (*.c) c="~w" ;; (*) c="~w" ;; esac; timeout 30 $c $(cat {}.fl) -w -fsyntax-only {} > /dev/null 2>&1 && basename {} | cut -d. -f1''; rm -rf ''~w''', [D, J, C, Cxx, D], 600000, O, _),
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
            mend_script_red(Fl0, Tree, Sc, Ck, Fl1), mend_script_red(Fl1, Base, Sc, Ck, Fb), findall(T, ( member(T, Fl1), \+ memberchk(T, Fb) ), Fl), mend_script_gone(Fb, W, Sc, Ck)
        ;   mend_script_red(Todo, Tree, Sc, Ck, Fl) ),
        length(Fl, NF), mend_say('~w of its checks are red now and were green: ~w', [NF, Fl]), nb_setval('$md_script', script(Sc, Ck, Fl)), ( Fl == [] -> Out = [] ; mend_script_rules(Fl, Rs, Plan, Sc, Ck, Out) ) ).
%% in a revision: what is red without a pass of the loop's and was green with the last version's
mend_script_gone(Fb, W, Sc, Ck) :-
    (   Fb \== [], nb_getval('$md_own', own(_, _)) -> format(atom(Now), '~w/now', [W]), mend_script_red(Fb, Now, Sc, Ck, Fn), findall(T, ( member(T, Fb), \+ memberchk(T, Fn) ), Gs), ( Gs == [] -> true ; length(Gs, NG), mend_say('~w checks are green with the last version''s pass and red with this one and with none, as no rule writes now what it had right: ~w', [NG, Gs]) ), mend_fact(script_gone, Gs)
    ;   true ).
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
%% program the rule is. Where it is the same and the translator, without the rules, gets that text wrong too, the rules have
%% only uncovered a fault it had: the text is kept in Dir/found, a fault for a later run. The program is lost all the same
mend_blame([], _, [], _, _) :- !.
mend_blame(Ds, List, Lb, Bs, Rs) :-
    nb_getval('$md', md(W, Base, _, _)),
    findall(p(F, L, Fl, Dir, A), ( member(F, Ds), memberchk(l(F, Fl, L, _), List), atomic_list_concat([Base, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), mend_dir(P, Dir) ), Ps1),
    findall(p(Id, L, Fl, W, A), ( member(Id, Lb), memberchk(p(Id, L, Fl, A), Bs) ), Ps2), append(Ps1, Ps2, Ps0), ( length(Ps, 12), append(Ps, _, Ps0) -> true ; Ps = Ps0 ),
    mend_together(Rs, All), findall(p(Id, L, Fl, T), ( member(P, Ps), P = p(Id, L, Fl, _, A), mend_right(P, Rs), sp_words(A, Pre, Ws), mend_after(All, L, Ws, Ws1), sp_text(Pre, Ws1, T) ), Qs),
    nb_getval('$md_class', C), nb_setval('$md_class', first), mend_judge(Base, Qs, Vs), nb_setval('$md_class', C),
    forall(( member(p(Id, L, _, T), Qs), memberchk(Id-V, Vs), memberchk(V, [wrong, refused]) ), ( mend_keep(W, L, T, K), mend_say('   ~w: right by the language, and the translator has a fault of its own there (~w): ~w', [Id, V, K]) )).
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
mend_less([N:I|Rs], Out, R1) :- ( \+ memberchk(N:I, Out) -> R1 = [N:I|R2] ; I > 1 -> J is I - 1, R1 = [N:J|R2] ; mend_root(N:I, N0:I0), N0 \== N, I0 > 1 -> J is I0 - 1, R1 = [N0:J|R2] ; mend_from(N, M) -> R1 = [M:1|R2] ; R1 = R2 ), mend_less(Rs, Out, R2).
%% the rule that a wider one was made of (pick.pl): where that goes out this one takes its place, with its first condition, as it
%% changes a part of what the other one did
mend_from(N, M) :- nb_current('$md_wider', L), memberchk(N-w(M, _, _), L).

%% of a long list M, taken evenly
mend_spread(M, Xs, Ys) :- length(Xs, N), ( N =< M -> Ys = Xs ; findall(X, ( nth1(I, Xs, X), I * M // N =\= (I - 1) * M // N ), Ys) ).
%% the review's forms beside each fault that a rule changes: programs nobody wrote, where a condition may be too wide
mend_beside(Fs, Rs, Bs) :-
    findall(p(Id-K, L, Fl, T), ( member(p(Id, L, Fl, A), Fs), mend_speaks(L), mend_beside_forms(A, L, Ts), nth1(K, Ts, T), once(( member(R1, Rs), sp_fires(R1, L, T) )) ), Bs).
%% (a long program has as many forms as it has words by as many names)
mend_beside_forms(A, _, []) :- atom_length(A, N), N > 4000, !.
mend_beside_forms(A, L, Ts) :-
    c_program(A, Ns), findall(X, ( c_rule(R), findall(Y, c_form(R, L, Ns, _, Y), Ys), length(Ys, NY), NY > 0, atom_length(A, Z), member(I, [1, 2]), J is (I * 7919 + Z * 31) mod NY, nth0(J, Ys, X) ), Xs0), sort(Xs0, Xs), findall(T, ( member(X1, Xs), c_text(X1, T) ), Ts).

%% each fault's program with one word taken out, where a rule changes it still: most are no program, and the language refuses
%% such a one as before. The declaration of printf at the beginning stays
mend_broken(Fs, Rs, Xs) :-
    findall(k(L, Fl, T)-p(Id-out(J), L, Fl, T), ( member(p(Id, L, Fl, A), Fs), mend_speaks(L), sp_words(A, Pre, Ws), length(Ws, N), N =< 150, ( append(H, [w(_, ';', _)|_], Ws), member(w(_, printf, _), H), \+ member(w(_, '{', _), H) -> length(H, K), J0 is K + 2 ; J0 = 1 ),
        between(J0, N, J), nth1(J, Ws, w(_, W, _)), \+ memberchk(W, ['(', ')', '[', ']']), I is J - 1, length(P, I), append(P, [_|R], Ws), append(P, R, Ws1), once(( member(Q, Rs), sp_changes(Q, L, Ws1) )), sp_text(Pre, Ws1, T) ), TPs0), sort(TPs0, TPs1), mend_first_text(TPs1, Xs).
mend_first_text([], []).
mend_first_text([T-P|TPs], [P|Ps]) :- mend_past_text(T, TPs, R), mend_first_text(R, Ps).
mend_past_text(T, [T1-_|TPs], R) :- T1 == T, !, mend_past_text(T, TPs, R).
mend_past_text(_, R, R).

%% the rules that the reference says are the language's: over a hundred and sixty at most of the programs they change, the
%% repository's own among them, and a hundred and twenty texts with a word taken out; over programs with each piece that asks
%% about a name; and what the rules together make of all of the repository's
mend_proved(Rs, Fs, Ms, List, Bs, Xs, Rs1) :- nb_setval('$md_proved', 0), mend_proved(Rs, Rs, Fs, Ms, List, Bs, Xs, Rs1), nb_getval('$md_proved', N), mend_fact_of(proved, N).
%% Todo: the rules that are not asked about yet. One that is wrong somewhere gets a test more that keeps it from there, or its
%% narrower condition, or goes out
mend_proved(Rs, Todo, Fs, Ms, List, Bs, Xs, Rs1) :-
    mend_sampled(Todo, List, Bs, Xs, Out1), mend_asked(Todo, Fs, List, Out2), mend_texts(Rs, List, Out3), append([Out1, Out2, Out3], Out0), findall(X, ( member(X, Out0), X = (_-P), mend_acts(Rs, P) ), Out), length(Out0, NO0), length(Out, NO1), NK is NO0 - NO1, ( NK =:= 0 -> true ; mend_say('   ... ~w of these are of a kind that the change keeps away from', [NK]) ),
    ( Out == [] -> true ; findall(P, member(_-P, Out), Pb0), sort(Pb0, Pb), mend_keep_away(Rs, Pb, _) ), findall(X, ( member(X, Out), X = (_-P), mend_acts(Rs, P) ), Outk),
    (   Outk == [] -> Rs1 = Rs
    ;   findall(P, member(_-P, Outk), Bad0), sort(Bad0, Bad), length(Bad, NBd), mend_say('not the language''s everywhere: ~w programs', [NBd]), mend_stricter(Rs, Outk, Ms, [], R2), mend_say('left: ~w', [R2]), R2 \== [], sp_ready(R2),
        findall(R, ( member(R, R2), \+ memberchk(R, Rs) ), Td2), ( Td2 == [] -> Rs1 = R2 ; mend_proved(R2, Td2, Fs, Ms, List, Bs, Xs, Rs1) ) ).
%% each rule over the programs with their pieces: [Rule-Program, ...] of those that it makes another program of
mend_asked(Rs, Fs, List, Out) :-
    nb_getval('$md_asked', M), nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'asked', D), mend_others(Fs, List, Ps1), findall(p(Id, L, Fl, W, A), ( member(p(Id, L, Fl, A), Fs), mend_speaks(L) ), Ps2), append(Ps2, Ps1, Ps), sa_prove(Rs, Ps, [work(D), jobs(J), ref(C, Cxx), programs(M)], Prs),
    findall(S, member(proof(_, S, _, _), Prs), Ss), sum_list(Ss, NSs), mend_count_proved(NSs),
    findall(R-p(Id, L, Fl, A), ( member(proof(R, S, K, Bad), Prs), length(Bad, NB), mend_say('~w asked about every name: ~w programs the same, ~w not, ~w not asked', [R, S, NB, K]), member(bad(Id, V, b(L, Fl, A, _)), Bad), mend_say('   it is not the language''s: ~w ~w', [Id, V]) ), Out).
mend_count_proved(N) :- nb_getval('$md_proved', N0), N1 is N0 + N, nb_setval('$md_proved', N1).
%% each rule alone, over the forms beside the faults, the texts that are none and the repository's programs
mend_sampled(Rs, List, Bs, Xs, Out) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'proof', D), mend_programs(List, Ps1), nb_getval('$md_cases', Cs), append(Cs, Bs, Bs1), findall(p(Id, L, Fl, W, A), member(p(Id, L, Fl, A), Bs1), Ps2), append(Ps2, Ps1, Ps),
    findall(p(Id, L, Fl, W, A), member(p(Id, L, Fl, A), Xs), Ps3), format(atom(D3), '~w/broken', [D]), same_prove(Rs, Ps, [work(D), jobs(J), ref(C, Cxx), most(160)], Pr1), same_prove(Rs, Ps3, [work(D3), jobs(J), ref(C, Cxx), most(120)], Pr3),
    findall(proof(R, S, K, Bad), ( member(proof(R, S1, K1, Ba1), Pr1), memberchk(proof(R, S3, K3, Ba3), Pr3), S is S1 + S3, K is K1 + K3, append(Ba1, Ba3, Bad) ), Prs), findall(S, member(proof(_, S, _, _), Prs), Ss), sum_list(Ss, NSs), mend_count_proved(NSs),
    findall(R-P, ( member(proof(R, S, K, Bad), Prs), length(Bad, NB), mend_say('~w by the reference: ~w programs the same, ~w not, ~w not asked', [R, S, NB, K]), member(bad(Id, V, F), Bad), mend_say('   it is not the language''s: ~w ~w (~w)', [Id, V, F]), mend_the_program(Id, Ps, Ps3, P) ), Out).
%% the program itself, or the one with a function for each type that same_prove.pl made of it (its text before the change
%% stands beside the changed one)
mend_the_program(Id, Ps, Ps3, p(Id, L, Fl, A)) :- ( Id = Id0-seen -> true ; Id0 = Id ), ( member(p(Id0, L, Fl, _, A), Ps) ; member(p(Id0, L, Fl, _, A), Ps3) ), !.
mend_programs(List, Ps) :- nb_getval('$md', md(_, Base, _, _)), findall(p(F, L, Fl, Dir, A), ( member(l(F, Fl, L, _), List), atomic_list_concat([Base, '/', F], P), read_file_to_codes(P, Cs), atom_codes(A, Cs), mend_dir(P, Dir) ), Ps).
%% THE DOOR HIDES A WRONG TEXT: where the translator refuses it the program is built as it stands, and nobody sees what the rule
%% did. So the reference is asked about the text that the rules together make of every program of the repository; the rules at
%% fault are those that are wrong there alone, or where none is, all that change it
mend_texts(Rs, List, Out) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'texts', D), mend_programs(List, Ps), mend_together(Rs, All),
    findall(P-x(L, Fl, Dir, A0, A1), ( member(P, Ps), P = p(_, L, Fl, Dir, A), \+ sp_apart(A), sp_words(A, Pre, Ws), once(( member(R9, Rs), sp_changes(R9, L, Ws) )), mend_after(All, L, Ws, Ws1), Ws1 \== Ws, sp_text(Pre, Ws, A0), sp_text(Pre, Ws1, A1) ), PXs), pairs_values(PXs, Txs), same_texts(Txs, [work(D), jobs(J), ref(C, Cxx)], Vs),
    findall(x, ( member(_-V, Vs), memberchk(V, [same, both]) ), Oks), length(Oks, NOk), mend_count_proved(NOk), findall(P, ( member(I-V, Vs), same_bad(V), nth1(I, PXs, P-_) ), Bad), length(PXs, N), length(Bad, NB), findall(F, member(p(F, _, _, _, _), Bad), BFs),
    mend_say('of ~w of the repository''s programs as the rules write them ~w are the same by the reference, ~w not: ~w', [N, NOk, NB, BFs]),
    (   Bad == [] -> Out = []
    ;   format(atom(D2), '~w/one', [D]), same_prove(Rs, Bad, [work(D2), jobs(J), ref(C, Cxx)], Prs), findall(R-p(Id, L, Fl, A), ( member(proof(R, _, _, Bs), Prs), member(bad(Id, _, _), Bs), memberchk(p(Id, L, Fl, _, A), Bad) ), Out0),
        ( Out0 \== [] -> Out = Out0 ; findall(R-p(Id, L, Fl, A), ( member(R, Rs), member(p(Id, L, Fl, _, A), Bad), sp_fires(R, L, A) ), Out) ) ).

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
        ( atom_concat(FB, '.c', F) -> L = c ; atom_concat(FB, '.cpp', F), L = cpp ), sp_words(A, _, Ws), mend_in_pool(L, A, Ws, Rs, Ns), mend_flags(Base, FB, A, Fl) ), All),
    length(All, NAll), findall(X, ( member(X, All), X = l(_, _, _, [_|_]) ), L1), ( length(L2, Max), append(L2, [_|_], L1) -> List = L2 ; List = L1 ).
mend_in_pool(L, A, Ws, Rs, Ns) :- findall(N, ( mend_speaks(L), member(N:I, Rs), ( sp_changes(N:I, L, Ws) ; sub_atom(A, _, _, _, '#define'), sp_lang(N, L), mend_may(N, A) ) ), Ns0), sort(Ns0, Ns).
mend_speaks(L) :- ( nb_current('$md_langs', Ls) -> memberchk(L, Ls) ; true ).
%% a macro's words can make a rule's form only where the rule's own words are in the text
mend_may(N, A) :- sw_words(N, Ws), \+ ( member(W, Ws), \+ sub_atom(A, _, _, _, W) ).
mend_flags(Base, FB, A, Fl) :-
    findall(W, ( member(E, ['.std', '.flags']), atomic_list_concat([Base, '/', FB, E], P), catch(read_file_to_codes(P, Cs), _, fail), atom_codes(T, Cs), atomic_list_concat(Ls, '\n', T), atomic_list_concat(Ls, ' ', T1), atomic_list_concat(Ws, ' ', T1), member(W, Ws), W \== '' ), F1),
    ( sub_atom(A, 0, _, _, '// FLAGS: '), sub_atom(A, B, _, _, '\n'), !, N is B - 10, sub_atom(A, 10, N, _, T2), atomic_list_concat(W2, ' ', T2), findall(W, ( member(W, W2), W \== '' ), F2) ; F2 = [] ), append(F1, F2, Fl), !.

mend_pool_run(_, [], []) :- !.
mend_pool_run(Tree, List, Rs) :-
    mend_asks_again(Tree),
    nb_getval('$md', md(W, Base, target(cc(C, CX), ref(R, RX), _), J)), mend_new(W, 'o', D), format(atom(LF), '~w.list', [D]),
    findall(A, ( member(l(F, Fl, _, _), List), atomic_list_concat(Fl, ' ', FlA), format(atom(A), '~w\t~w\n', [F, FlA]) ), As), atomic_list_concat(As, LA), atom_codes(LA, LCs), write_file_from_codes(LF, LCs),
    absolute_file_name('coding/repo/mend_pool.sh', Pool), mend_freely(review_sh('MEND_SRC=''~w'' sh ~w ''~w'' ''~w'' ~w ~w ~w ~w ''~w'' ~w; rm -rf ''~w''', [Base, Pool, D, Tree, C, CX, R, RX, LF, J, D], 3600000, O, _)), setenv('REVIEW_AGAIN', ''),
    atomic_list_concat(Ls, '\n', O), findall(F-V, ( member(L, Ls), atomic_list_concat([F, V], '\t', L) ), Rs).

%% ---- what is left ----------------------------------------------------------------------------------------------

%% each program still wrong in Tree, in every form that c_same.pl has for it (sixty a program at most) and that the reference says is
%% the same program: Id and the rules whose form is right there
mend_left(Ps, Tree, Hs) :-
    nb_getval('$md', md(W, _, target(_, ref(C, Cxx), _), J)), mend_new(W, 'left', D),
    findall(p(Id+R+I, L, Fl, A, A1), ( member(p(Id, L, Fl, A), Ps), c_program(A, Ns), findall(R0-X, ( c_same_rule(R0), findall(X0, c_same(R0, L, Ns, _, X0), Xs0), sort(Xs0, Xs1), member(X, Xs1), X \== Ns ), RXs0), ( length(RXs, 60), append(RXs, _, RXs0) -> true ; RXs = RXs0 ), nth1(I, RXs, R-X1), c_text(X1, A1) ), Fs0),
    findall(x(L, Fl, D, A, A1), member(p(_, L, Fl, A, A1), Fs0), Xs), ( Xs == [] -> Vs0 = [] ; same_texts(Xs, [work(D), jobs(J), ref(C, Cxx)], Vs0) ), findall(p(K, L, Fl, A1), ( member(N-same, Vs0), nth1(N, Fs0, p(K, L, Fl, _, A1)) ), Fs),
    mend_judge(Tree, Fs, Vs),
    findall(h(Id, Rs), ( member(p(Id, _, _, _), Ps), findall(R, member((Id+R+_)-ok, Vs), Rs0), sort(Rs0, Rs) ), Hs).
