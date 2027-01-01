%% coding/repo/mend_step.pl -- THE LOOP'S REPAIR MADE A STEP OF ITS REPOSITORY (2.104.0).
%%
%% mend.pl leaves a patch, a changed copy and what it found (Dir/mended.pl). A step of the repository is more: the
%% programs in its tests with a check that says what they hold, each rule shown to be needed, the version and the counters
%% raised, the entry, the row, the rules and what is left written where the repository has them, its gates run, one commit.
%% How a step looks is step.pl's: it is read from the last commits. What this one says is said here, from what was run:
%% every number, program and message below stands for a run of this process, and none is anybody's word. No model.
%%
%% Where the repository has a pass of the loop's own already, the change stands in that one's place (ms_revision/0): the step is
%% about what the last version has wrong, programs that are right without its pass and not with it among them.
%%
%%   mend_step(+Repo, +Dir, +Opts, -Report)
%%       Repo   the checkout that mend.pl was given, with nothing changed since
%%       Dir    mend.pl's work(Dir); the step is made in Dir/step, a clone
%%       Opts   jobs(J) (4)     gates(Gs) test scripts to run beside the usual ones ([]); none: no gate runs, and the texts say so
%%              commit(true)    the clone's commit goes into Repo, a fast forward (true)
%%              review(Secs)    how long the loop's own review of the change makes programs (120)
%%              title(T)        the commit's title after the version (made here)
%%       Report step(Version, Commit, Verdicts, Notes)

:- use_module('coding/repo/mend.pl').
:- use_module('coding/repo/step.pl').
:- use_module('coding/repo/todo.pl').

mend_step(Repo0, W0, Opts, step(VA, Commit, Verdicts, Notes)) :-
    absolute_file_name(Repo0, Repo), absolute_file_name(W0, W), mend_opt(jobs(4), Opts, jobs(J)), mend_opt(gates([]), Opts, gates(More)), mend_opt(commit(true), Opts, commit(Do)), mend_opt(review(120), Opts, review(Secs)),
    ms_facts(W), ms_fact(base, Base0), ms_last(W, Base0, Base), ms_fact(target, T), ms_fact(commit, At), ms_fact(lost, Lost), ( Lost == [] -> true ; ms_stop('the change loses programs of the repository: ~w', [Lost]) ),
    step_git(Repo, 'rev-parse HEAD', [], [Now|_]), ( Now == At -> true ; ms_stop('the repository''s last commit is no longer the one that was mended', []) ),
    step_git(Repo, 'status --porcelain', [], St), ( St == [] -> true ; ms_stop('the repository has changes of its own', []) ),
    nb_setval('$md', md(W, Base0, T, J)), nb_setval('$md_n', 1000), nb_setval('$md_class', done), nb_setval('$md_fixed', []), nb_setval('$rv_seen', []), nb_setval('$rv_counts', []), nb_setval('$rv_signs', []), nb_setval('$rv_exact', yes), nb_setval('$ms_notes', []), nb_setval('$ms_v', []), nb_setval('$ms_nocheck', []),
    ms_fact(rules, Rs0), ms_fact(place, Plan), Plan = plan(_, _, _, _, _, _, _, Pre9), upcase_atom(Pre9, Up9), atom_concat(Up9, 'ALL', All9), nb_setval('$md_all', All9), ms_fact(out, Out), nb_setval('$md_out', Out), ms_fact(programs, Ps), findall(L, member(p(_, L, _, _), Ps), Ls0), sort(Ls0, Ls), ms_fact(langs, Langs), nb_setval('$md_langs', Langs), Ls = Ls, sp_ready(Rs0),
    ( step_form(Repo, 5, Form) -> true ; ms_stop('the last commits have no form in common that is read here', []) ), Form = form(V, V1, Places, Tail), step_dotted(V, V0A), step_dotted(V1, VA), mend_say('the step after ~w: ~w; its places ~w', [V0A, VA, Places-short]),
    %% what an earlier step over the same work kept is of another library: a translator would find it again
    review_sh('cd ''~w'' && rm -rf hs hb hq gates review', [W], 60000, _, _),
    %% the clone, with what a build left in the checkout, and the change
    format(atom(S), '~w/step', [W]), review_sh('test ! -e ''~w'' && git clone -q ''~w'' ''~w'' && cd ''~w'' && git ls-files -z -o -i --exclude-standard | tar cf - --null -T - | (cd ''~w'' && tar xf -) && cd ''~w'' && patch -s -p1 < ''~w/mend.patch'' && git add -A', [S, Repo, S, Repo, S, S, W], 300000, O1, E1), ( E1 =:= 0 -> true ; ms_stop('the clone is not made: ~w', [O1]) ),
    %% which programs need which rule
    nb_setval('$ms_last', V0A), ms_part('each rule needed', ms_needed(Rs0, Plan, Ps, Rs, Broken, RPs0)), length(Rs, NR), mend_say('~w rules, each needed: ~w', [NR, Rs]), ms_part('what is new', ms_new(RPs0, Ps, RPs)),
    %% from here on the version before is the repository as it stands, with the loop's own pass of an earlier step where it has one
    nb_setval('$md', md(W, Base, T, J)),
    ms_part('the programs'' files', ( memberchk(group(G0), Places), step_dir_of_(G0, V, V1, G), ms_named(RPs, Named), ms_write_programs(S, G, Named) )),
    ms_part('the checks', ms_checks(Places, S, V, V1, VA, G, Named, T, Kept, Lines)), ms_part('the checks of the steps before', ms_old_checks(Places, S, VA)), ms_part('the versions', ms_versions(Places, S, VA)),
    ms_part('the lists', ms_lists(Repo, S, Plan)),
    review_sh('cd ''~w'' && if [ -f module/build.sh ]; then sh module/build.sh > ''~w/build.log'' 2>&1; fi', [S, W], 900000, _, E2), ( E2 =:= 0 -> true ; ms_stop('the build fails: ~w/build.log', [W]) ),
    ms_part('the proof', ms_prove(Places, S, W, V0A, VA, Kept, Lines, Broken)),
    ms_green, ms_part('the review', ms_review(S, W, Base, Secs, Rs, Beside, Shown)), ms_green, ms_part('what the programs were', ( ms_was(Base, S, Kept, Ps, Beside, Was1), findall(P-P, member(P, Shown), SPs0), findall(I-P, ( member(P-_, SPs0), P = p(I, _, _, _) ), SPs), ms_was_by(S, SPs, Was2), append(Was1, Was2, Was) )), ms_part('what was left', ms_claims(S, Places, Rs, VA, Claims)),
    ms_part('the gates', ms_gates(S, W, More, Places)), ms_part('the cost', ms_cost(Base, S, Cost)),
    ms_green, nb_getval('$ms_v', Vs0), reverse(Vs0, Verdicts),
    ms_part('the words', ms_words(Repo, Places, S, V0A, VA, G, Rs, Kept, Was, Beside-Shown, Claims, Cost, Verdicts, Opts, Title, Body)),
    ms_part('the commit', ms_commit(Repo, S, W, VA, G, Kept, Title, Body, Tail, Do, Commit)), nb_getval('$ms_notes', Ns0), reverse(Ns0, Notes).

ms_stop(F, As) :- mend_say(F, As), throw(step_stopped).
%% a proof that is red ends the step where it stands
ms_green :- nb_getval('$ms_v', Vs), ( member(v(N, red, X), Vs) -> ms_stop('no step: ~w is red: ~w', [N, X]) ; true ).
%% a part that fails says which one it is
ms_part(What, G) :- ( call(G) -> true ; ms_stop('no step: ~w fails', [What]) ).
ms_note(F, As) :- format(atom(A), F, As), nb_getval('$ms_notes', L), nb_setval('$ms_notes', [A|L]), mend_say('~w', [A]).
ms_verdict(Name, V, What) :- nb_getval('$ms_v', L), nb_setval('$ms_v', [v(Name, V, What)|L]), mend_say('~w: ~w ~w', [Name, V, What]).
ms_facts(W) :- format(atom(F), '~w/mended.pl', [W]), open(F, read, S), mend_terms(S, Ts), close(S), nb_setval('$ms_facts', Ts), ( memberchk(fact(made, Ms), Ts) -> sw_made(Ms) ; true ).
%% the repository before this step: W/now, where the run took a pass of the loop's own out of its copy
ms_last(W, Base0, Base) :- ( ms_fact(own, own(_, _)) -> format(atom(Base), '~w/now', [W]) ; Base = Base0 ).
ms_fact(K, V) :- nb_getval('$ms_facts', Ts), memberchk(fact(K, V), Ts).
%% a fact of the rules that act before the parse and of those that act after a refusal, together: a number, a pair of them
ms_fact_sum(K, V) :- findall(X, ( member(C, [first, after]), ms_fact(C+K, X) ), Xs), ms_sum(Xs, V).
ms_sum([], 0).
ms_sum([X], X) :- !.
ms_sum([X, Y|Xs], V) :- ( X = A/B, Y = C/D -> E is A + C, F is max(B, D), Z = E/F ; is_list(X) -> append(X, Y, Z) ; Z is X + Y ), ms_sum([Z|Xs], V).
step_dir_of_(G0, V, V1, G) :- last(V1, N1), step_dir_of(G0, V, N1, G).

%% ---- a revision ------------------------------------------------------------------------------------------------------------------

%% The repository has a pass of the loop's own already, and this change stands in its place. The step is about what the last
%% version has wrong: the programs that are right without its pass and not with it (was_wrong, was_refused), and those that a
%% rule mends now and none did. Their checks stand beside those of the step before, which stay
ms_revision :- ms_fact(own, own(_, _)).
%% ... that pass had done harm: a program is right again that is right without it and was not with it. Else the step adds to it
ms_harm :- ms_fact(programs, Ps), member(K, [was_wrong, was_refused]), ms_held(K, Ps, [_|_]), !.
%% ... and its rules acted before the parse, where these act after a refusal
ms_door_new :- \+ ms_fact(own_door, yes), ms_fact(out, out(door(_, _), _)).
ms_now(Id, V) :- ms_fact(now, Now), memberchk(Id-V0, Now), V = V0.
ms_at_end(Id, V) :- ms_fact(end, End), memberchk(Id-V0, End), V = V0.
ms_new(RPs0, _, RPs) :- nb_setval('$ms_had', []), \+ ms_revision, !, ms_few_each(RPs0, RPs).
ms_new(RPs0, Ps, RPs) :-
    ms_fact(base, Base0), nb_getval('$md', md(W, _, _, _)), ms_last(W, Base0, Base),
    findall(K-Qs, ( member(K, [was_wrong, was_refused]), ms_held(K, Ps, Qs0), Qs0 \== [], ms_shortest(60, Qs0, Qs1), ms_red_by(Base, Qs1, Qs2), Qs2 \== [], ms_shortest(20, Qs2, Qs), length(Qs0, N0), length(Qs, N), mend_say('~w: ~w programs, ~w of them in the tests', [K, N0, N]) ), RPs1),
    findall(N-Qs, ( member(N-Qs0, RPs0), findall(Q, ( member(Q, Qs0), Q = p(Id, _, _, _), \+ ms_now(Id, ok) ), Qs1), Qs1 \== [], ms_red_by(Base, Qs1, Qs), Qs \== [] ), RPs2), ( RPs1 == [], RPs2 == [] -> ms_stop('the last version has all of them right', []) ; true ),
    %% a rule that is there for programs alone which the last version has right too: one of them is its check, where none is in the tests
    findall(N-[Q], ( member(N-Qs0, RPs0), \+ memberchk(N-_, RPs2), \+ ( member(p(Id, _, _, _), Qs0), ms_tested(Id) ), ms_shortest(1, Qs0, [Q]) ), RPs3), findall(Id, member(_-[p(Id, _, _, _)], RPs3), Had), nb_setval('$ms_had', Had), ms_few_each(RPs2, RPs4), append([RPs1, RPs4, RPs3], RPs).
%% those of the programs that this compiler has not right in one command, as a check of a test script asks: what is wrong in the object
%% alone, such as a name that another file cannot find, is no check there
ms_red_by(Tree, Ps, Qs) :-
    findall(Id-P, ( member(P, Ps), P = p(Id, _, _, _) ), As), setenv('STEP_ONE', 1), ( ms_fact(aside, Av) -> setenv('STEP_ASIDE', Av) ; true ), ( catch(ms_was_by(Tree, As, Was), E, true) -> true ; Was = [] ), unsetenv('STEP_ONE'), unsetenv('STEP_ASIDE'), ( nonvar(E) -> throw(E) ; true ),
    findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(w(Id, V), Was), \+ V = says(X, X) ), Qs).
%% of each rule's programs twelve: those that are not right without the rule first, and the short ones
ms_few_each(RPs0, RPs) :- nb_getval('$ms_needs', Ns), findall(N-Qs, ( member(N-Qs0, RPs0), ( memberchk(N-Lost, Ns) -> true ; Lost = [] ), findall(k(Y, K)-P, ( member(P, Qs0), P = p(Id, _, _, A), ( memberchk(Id, Lost) -> Y = 0 ; Y = 1 ), atom_length(A, K) ), KPs0), keysort(KPs0, KPs), pairs_values(KPs, Ps1), ms_first(12, Ps1, Qs), length(Qs0, N0), length(Qs, N1), ( N1 < N0 -> mend_say('~w: ~w programs, ~w of them in the tests', [N, N0, N1]) ; true ) ), RPs).
%% a check of a step before has the program
ms_tested(Id) :- ms_fact(tests, Ts), member(t(_, _, _, Id0), Ts), Id0 == Id, !.
%% the files of the step that the last version has right
ms_had_files(Kept, Fs) :- nb_getval('$ms_had', Had), findall(F, ( member(n(_, F, p(Id, _, _, _)), Kept), memberchk(Id, Had) ), Fs).
%% right without the last version's pass, wrong or refused with it, and right again
ms_held(K, Ps, Qs) :- ( K == was_wrong -> V = wrong ; V = refused ), ms_fact(right, Rs), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id, Rs), ms_now(Id, V), ms_at_end(Id, ok) ), Qs).
ms_shortest(M, Ps, Qs) :- findall(K-P, ( member(P, Ps), P = p(_, _, _, A), atom_length(A, K) ), KPs0), keysort(KPs0, KPs), pairs_values(KPs, Ps1), ( length(Qs, M), append(Qs, _, Ps1) -> true ; Qs = Ps1 ).
%% a rule under the name it was first written with: `using_b' and `using_first' are forms of `using'
ms_base(N, B) :- ( atom_concat(N1, '_first', N) -> true ; N1 = N ), ( atomic_list_concat(Ws, '_', N1), append(Ws1, [X], Ws), Ws1 = [_|_], atom_length(X, 1), X @>= b, X @=< z -> atomic_list_concat(Ws1, '_', B) ; B = N1 ).

%% ---- each rule needed ------------------------------------------------------------------------------------------------------------

%% the change with one rule taken out, for each (of a change of one rule the compiler without it): the programs that are not right
%% without it are its. A rule that none needs ends
%% the step. Broken [N-Tree, ...]; RPs [N-[Program, ...], ...]: each rule has one that needs it, so its check is red without it;
%% of the others each goes by the first rule that it needs, or, where any of two rules is enough, by the first that changes it
ms_needed(Rs0, Plan, Ps, Rs, Broken, RPs) :-
    ms_fact(mended, Ids), findall(P, ( member(P, Ps), P = p(Id, _, _, _), memberchk(Id, Ids) ), Ms),
    findall(R-(Tr-Lost), ( member(R, Rs0), findall(Q, ( member(Q, Rs0), Q \== R ), Qs), ( Qs == [] -> ms_fact(base, Tr) ; mend_tree(Qs, Plan, Tr) ), mend_judge_sure(Tr, Ms, Vs), findall(Id, ( member(Id-V, Vs), V \== ok ), Lost), length(Lost, NL), mend_say('without ~w ~w programs are not right', [R, NL]) ), RTs),
    findall(R, member(R-(_-[_|_]), RTs), Rs), findall(R, member(R-(_-[]), RTs), No),
    ( No == [] -> true ; ms_stop('no program needs ~w: mend again without them', [No]) ),
    findall(N-Tr, member((N:_)-(Tr-_), RTs), Broken), findall(N-Lo, member((N:_)-(_-Lo), RTs), Needs), nb_setval('$ms_needs', Needs),
    findall(K-(R-Lost), ( member(R-(_-Lost), RTs), length(Lost, K) ), KRs0), keysort(KRs0, KRs), pairs_values(KRs, RLs), ms_witness(RLs, [], Ws),
    ms_shared(Ms, Ws, RTs, Rs, IRs), findall(N-Qs, ( member(N:I, Rs), findall(P, ( member(P, Ms), P = p(Id, _, _, _), ( memberchk((N:I)-Id, Ws) ; memberchk(Id-(N:I), IRs) ) ), Qs0), ms_uniq(Qs0, [], Qs), Qs \== [] ), RPs).
%% a program of its own for each rule, the rule with the fewest first; one that another has where there is none left
ms_witness([], _, []).
ms_witness([R-Lost|RLs], Used, [R-Id|Ws]) :- ( member(Id, Lost), \+ memberchk(Id, Used) -> true ; Lost = [Id|_] ), ms_witness(RLs, [Id|Used], Ws).
ms_shared([], _, _, _, []).
ms_shared([p(Id, L, _, A)|Ps], Ws, RTs, Rs, IRs) :-
    (   member(_-Id0, Ws), Id0 == Id -> IRs = IRs1
    ;   ( member(R-(_-Lost), RTs), memberchk(Id, Lost) -> true ; member(R, Rs), sp_fires(R, L, A) -> true ; Rs = [R|_] ), IRs = [Id-R|IRs1] ),
    ms_shared(Ps, Ws, RTs, Rs, IRs1).

%% ---- the programs' files ---------------------------------------------------------------------------------------------------------

%% two letters for a rule and a number, the shortest program first: n(Rule, File, Id, p(...))
ms_named(RPs, Ns) :- ms_letters(RPs, [], NLs), findall(n(N, F, P), ( member(N-Ps, RPs), memberchk(N-Le, NLs), findall(K-P, ( member(P, Ps), P = p(_, _, _, A), atom_length(A, K) ), KPs0), keysort(KPs0, KPs), nth1(I, KPs, _-P), P = p(_, L, _, _), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w~w.~w', [Le, I, X]) ), Ns).
ms_letters([], _, []).
ms_letters([N-_|Rs], Seen, [N-Le|Ls]) :- atomic_list_concat(Ws, '_', N), ( Ws = [A, B|_], sub_atom(A, 0, 1, _, X), sub_atom(B, 0, 1, _, Y), atom_concat(X, Y, Le) ; atom_length(N, K), between(2, K, I), I1 is I - 1, sub_atom(N, 0, 1, _, X), sub_atom(N, I1, 1, _, Y), Y \== '_', atom_concat(X, Y, Le) ), \+ memberchk(Le, Seen), !, ms_letters(Rs, [Le|Seen], Ls).
ms_write_programs(S, G, Ns) :- review_sh('mkdir -p ''~w/~w''', [S, G], 5000, _, 0), forall(member(n(_, F, P), Ns), ms_write_program(S, G, F, P, '')).
ms_write_program(S, G, F, p(_, _, Fl, A), More) :-
    findall(X, ( member(X, Fl) ; More \== '', X = More ), Fl1), ( ( Fl1 == [] ; sub_atom(A, 0, _, _, '// FLAGS: '), More == '' ) -> A1 = A ; ( sub_atom(A, 0, _, _, '// FLAGS: '), sub_atom(A, B, _, _, '\n') -> B1 is B + 1, sub_atom(A, B1, _, 0, A0) ; A0 = A ), atomic_list_concat(Fl1, ' ', FlA), atomic_list_concat(['// FLAGS: ', FlA, '\n', A0], A1) ),
    ( sub_atom(A1, _, 1, 0, '\n') -> A2 = A1 ; atom_concat(A1, '\n', A2) ), atom_codes(A2, Cs), format(atom(Q), '~w/~w/~w', [S, G, F]), write_file_from_codes(Q, Cs).

%% ---- the checks --------------------------------------------------------------------------------------------------------------------

%% the last step's lines are the model: what they define is defined for this step's files, and a line like theirs asks about
%% each rule's. First a line a file, in a copy: a file whose check is red with the messages is asked without them, and one that
%% is red still stays out; so does one that the last version had built wrong, where the script's way of asking does not show it
ms_checks(Places, S, V, V1, VA, G, Named, T, Kept, Lines) :-
    memberchk(checks(Script, After, Model, Files), Places), member(ML, Model), step_names(ML, Files, [_|_]), \+ sub_atom(ML, 0, 1, _, '#'), !,
    memberchk(group(G0), Places), step_stems(Model, G0, V, Stems), findall(L1, ( member(L, Model), \+ sub_atom(L, 0, 1, _, '#'), step_names(L, Files, []), step_renumber(L, V, V1, Stems, L1) ), Defs), nb_setval('$ms_model', m(Script, After, ML, Files, V, V1, Stems, Defs)), atomic_list_concat([Ck|_], ' ', ML), nb_setval('$ms_check', Ck),
    findall(F, member(n(_, F, _), Named), Fs), ms_red(S, S, Fs, Red0),
    forall(( member(F, Red0), member(n(_, F, P), Named) ), ms_write_program(S, G, F, P, '-w')), ( Red0 == [] -> Red1 = [] ; ms_red(S, S, Red0, Red1) ),
    nb_getval('$md', md(_, Last, _, _)), findall(F, ( member(n(K9, F, _), Named), memberchk(K9, [was_wrong, was_refused]), \+ memberchk(F, Red1) ), Wf), ( Wf == [] -> Gr = [] ; ms_red(S, Last, Wf, Wr), findall(F, ( member(F, Wf), \+ memberchk(F, Wr) ), Gr) ), append(Red1, Gr, Red),
    length(Red0, N0), length(Red1, N1), N2 is N0 - N1, ( N2 > 0 -> ms_note('~w programs are asked without the compiler''s warnings: its words there are others than the reference''s', [N2]) ; true ),
    ( Red1 == [] -> true ; ms_note('left out of the tests, their check being red: ~w', [Red1]) ), ( Gr == [] -> true ; ms_note('left out of the tests, as the script''s way of asking has the last version right in them: ~w', [Gr]) ), forall(member(F, Red), review_sh('rm -f ''~w/~w/~w''', [S, G, F], 5000, _, _)),
    findall(n(N, F, P), ( member(n(N, F, P), Named), \+ memberchk(F, Red) ), Kept), ms_had_files(Kept, HFs), ( member(n(_, F9, _), Kept), \+ memberchk(F9, HFs) -> true ; ms_stop('none of the step''s programs has a check that is green: ~w', [Red]) ), T = target(_, ref(_, RX), _), ms_major(RX, RV),
    %% a rule without one is said to have none
    ms_fact(rules, Rs9), findall(N, ( member(N:_, Rs9), \+ ms_revision, \+ member(n(N, _, _), Kept) ), Nc), nb_setval('$ms_nocheck', Nc),
    findall(N, member(n(N, _, _), Kept), Ns0), ms_uniq(Ns0, [], Ns), nb_setval('$ms_ref', RV),
    findall(N-Ln, ( member(N, Ns), findall(F, member(n(N, F, _), Kept), NFs), ms_mod(Mod, _), ms_says(N, Sy0), ms_shell(Sy0, Sy), format(atom(Ti), 'C++: ~w (~w; library/~w.pl, ~w)', [Sy, VA, Mod, N]), step_check(ML, Files, V, V1, Stems, Ti, NFs, Ln) ), Lines),
    ms_mod(Mod1, _), step_dotted(V, V0A), ( member(n(N8, F8, _), Kept), \+ memberchk(N8, [was_wrong, was_refused]), \+ memberchk(F8, HFs) -> New8 = yes ; New8 = no ),
    (   \+ ms_revision -> format(atom(C0), 'a check for each rule of library(~w)', [Mod1]) ; \+ ms_harm -> format(atom(C0), 'a check for each rule of library(~w) that mends a program more', [Mod1])
    ;   New8 == yes -> format(atom(C0), 'programs that the rules of library(~w) had built wrong or refused, and what a rule mends now', [Mod1]) ; format(atom(C0), 'programs that the rules of library(~w) had built wrong or refused', [Mod1]) ),
    ( HFs == [] -> C1 = '' ; ms_code_list(HFs, C10), ms_plain_ticks(C10, C11), format(atom(C1), ' (~w was right by it, and is there for its rule alone)', [C11]) ), format(atom(C2), '# ~w (~w): ~w, by the compiler and by ~w; each was refused or built wrong by ~w~w', [VA, G, C0, RV, V0A, C1]),
    findall(Ln, member(_-Ln, Lines), Lns), append([C2|Defs], Lns, New), step_put(S, checks(Script, After, _, _), New).
%% In a revision each file of a check that the loop's pass had before is asked alone over the new tree, and one that is red over the last
%% version's too. One that is red here and green there is a program that the last version had right by a form that no rule writes
%% now, and is as it was before that pass. It goes out of its check; the file stays, and the entry tells of it. Where the
%% run had the program right it is another fault, of the messages it may be, and ends the step
ms_old_checks(_, _, _) :- nb_setval('$ms_gone', []), \+ ms_revision, !.
ms_old_checks(Places, S, VA) :-
    memberchk(checks(Script, _, _, _), Places), ms_mod(Mod, _), format(atom(K), '; library/~w.pl, ', [Mod]), format(atom(N), '(~w~w', [VA, K]), step_read(S, Script, Ls),
    findall(o(L, Fs), ( member(L, Ls), \+ sub_atom(L, 0, 1, _, '#'), sub_atom(L, _, _, _, K), \+ sub_atom(L, _, _, _, N), ms_line_files(L, Fs), Fs \== [] ), Os),
    findall(I-F, ( nth1(I, Os, o(_, Fs)), member(F, Fs) ), IFs), ms_old_red(S, S, Script, Os, IFs, R0), ms_old_red(S, S, Script, Os, R0, R1), nb_getval('$md', md(_, Base, _, _)), ms_old_red(S, Base, Script, Os, R1, R2), findall(X, ( member(X, R1), \+ memberchk(X, R2) ), Red),
    ( R2 == [] -> true ; ms_note('red alone over the last version too, so left as they are: ~w', [R2]) ), findall(I-F-Pa, ( member(I-F, Red), nth1(I, Os, o(L, _)), ms_old_path(L, K, F, Pa, _) ), RPa),
    findall(Pa, ( member(I-F, Red), nth1(I, Os, o(L, _)), ms_old_path(L, K, F, Pa, Id), ms_at_end(Id, ok) ), Wr), ( Wr == [] -> true ; ms_stop('a check of a step before is red though its program is right: ~w', [Wr]) ), findall(Pa, member(_-Pa, RPa), Gone), nb_setval('$ms_gone', Gone),
    (   Red == [] -> true
    ;   ms_note('right in the last version by a form that no rule writes now, so out of their checks: ~w', [Gone]),
        forall(( nth1(I, Os, o(L, Fs)), memberchk(I-_, Red) ), ( findall(F, ( member(F, Fs), \+ memberchk(I-F, Red) ), Keep), ms_old_line(S, Script, L, Fs, Keep) )) ).
%% the file by its path, and the program that it is in the run: a check says its version, and the version's step its files
ms_old_path(L, K, F, Pa, Id) :- ( sub_atom(L, B, _, _, K), sub_atom(L, 0, B, _, H), atomic_list_concat(Hs, '(', H), last(Hs, V), ms_fact(tests, Ts), memberchk(t(V, F, Pa0, Id0), Ts) -> Pa = Pa0, Id = Id0 ; Pa = F, Id = none ).
%% the files that a check's line names, each once
ms_line_files(L, Fs) :- atomic_list_concat(Ws, ' ', L), findall(F, ( member(W, Ws), ms_bare_word(W, F), ( atom_concat(_, '.c', F) ; atom_concat(_, '.cpp', F) ) ), Fs0), ms_uniq(Fs0, [], Fs).
ms_bare_word(W, F) :- ( sub_atom(W, K, 1, 0, C), memberchk(C, [')', '"', ',', ';']) -> sub_atom(W, 0, K, _, W1), ms_bare_word(W1, F) ; F = W ).
ms_old_red(_, _, _, _, [], []) :- !.
ms_old_red(S, Tree, Script, Os, IFs, Red) :-
    findall(Ln, ( member(I-F, IFs), nth1(I, Os, o(L, Fs)), format(atom(Ti), 'step-old ~w/~w ', [I, F]), step_check(L, Fs, [0], [0], [], Ti, [F], Ln) ), Lns), last(Os, o(La, _)),
    nb_getval('$md', md(W, _, _, J)), mend_new(W, 'q', Q), ms_like(S, Tree, Q), step_put(Q, checks(Script, La, _, _), Lns), ( S == Tree -> Hm = hs ; Hm = hb ), ms_run_checks(Q, Hm, Script, 'step-old ', J, O), atomic_list_concat(OLs, '\n', O),
    findall(I-F, ( member(I-F, IFs), format(atom(X), 'step-old ~w/~w ', [I, F]), \+ ( member(OL, OLs), sub_atom(OL, 0, 2, _, ok), sub_atom(OL, _, _, _, X) ) ), Red), review_sh('rm -rf ''~w''', [Q], 60000, _, _).
%% the line with the files that are left, or none; the place where this step's lines are put in a copy may be this very line
ms_old_line(S, Script, L, Fs, Keep) :-
    step_read(S, Script, Ls), step_once(L, Ls, P, R), nb_getval('$ms_model', m(Sc, After, ML, Fi, V, V1, St, Ds)),
    (   Keep == [] -> append(P, R, Ms), last(P, A1)
    ;   sub_atom(L, B, 1, _, '"'), !, B1 is B + 1, sub_atom(L, B1, _, 0, R0), step_closing(R0, E), sub_atom(R0, 0, E, _, T), step_check(L, Fs, [0], [0], [], T, Keep, A1), append(P, [A1|R], Ms) ),
    step_save(S, Script, Ms), ( After == L -> nb_setval('$ms_model', m(Sc, A1, ML, Fi, V, V1, St, Ds)) ; true ).
ms_mod(Mod, Pre) :- ms_fact(place, plan(_, _, _, _, _, _, _, Pre)), sub_atom(Pre, 0, _, 1, Mod).
ms_uniq([], _, []).
ms_uniq([X|Xs], Seen, R) :- ( memberchk(X, Seen) -> R = R1 ; R = [X|R1] ), ms_uniq(Xs, [X|Seen], R1).
ms_major(RX, A) :- file_base_name(RX, B0), ( atom_concat(B, '++', B0) -> true ; B = B0 ), ( review_sh('~w --version | head -1 | grep -o ''version [0-9]*'' | cut -d'' '' -f2', [RX], 20000, O, 0), atom_concat(N, '\n', O), N \== '' -> atomic_list_concat([B, ' ', N], A) ; A = B ).
%% in a shell's double quotes
ms_shell(A, B) :- atomic_list_concat(P1, '`', A), atomic_list_concat(P1, '''', A1), atomic_list_concat(P2, '"', A1), atomic_list_concat(P2, '''''', A2), atomic_list_concat(P3, '$', A2), atomic_list_concat(P3, '\\$', B).

%% of Fs those whose check is red when Tree's own command is asked and the script and the files are S's
ms_red(S, Tree, Fs, Red) :-
    nb_getval('$ms_model', m(Script, After, ML, Files, V, V1, Stems, Defs)), nb_getval('$md', md(W, _, _, J)), mend_new(W, 'q', Q), ms_like(S, Tree, Q),
    findall(Ln, ( member(F, Fs), format(atom(Ti), 'step-file ~w ', [F]), step_check(ML, Files, V, V1, Stems, Ti, [F], Ln) ), Lns), append(Defs, Lns, New), step_put(Q, checks(Script, After, _, _), New),
    ( S == Tree -> Hm = hs ; Hm = hb ), ms_run_checks(Q, Hm, Script, 'step-file ', J, O), atomic_list_concat(OLs, '\n', O), findall(F, ( member(F, Fs), format(atom(X), 'step-file ~w ', [F]), \+ ( member(OL, OLs), sub_atom(OL, 0, 2, _, ok), sub_atom(OL, _, _, _, X) ) ), Red), review_sh('rm -rf ''~w''', [Q], 60000, _, _).
%% a copy of S with Tree's library
ms_like(S, Tree, Q) :- ( S == Tree -> review_sh('cp -al ''~w'' ''~w''', [S, Q], 60000, _, 0) ; ms_fact(place, plan(_, _, F0, _, _, _, _, _)), ms_fact(base, Base), mend_dir(F0, D0), atom_concat(Base, Rel, D0), review_sh('cp -al ''~w'' ''~w'' && rm -rf ''~w~w'' && cp -a ''~w~w'' ''~w~w''', [S, Q, Q, Rel, Tree, Rel, Q, Rel], 60000, _, 0) ).
%% all the script's checks that have the word, in parts
ms_run_checks(Q, Home, Script, Word, J, O) :- nb_getval('$md', md(W, _, _, _)), findall(run(Q, H, I, J, Word), ( between(1, J, I), format(atom(H), '~w/~w/~w', [W, Home, I]) ), Rs), ms_run(Rs, Script, J, Os), atomic_list_concat(Os, O).
ms_run(Rs, Script, J, Os) :- nb_getval('$ms_check', Ck), nb_getval('$md', md(W, _, _, _)), mend_new(W, 'c', D), step_run(D, Script, Ck, Rs, J, Os).

%% ---- versions, lists ---------------------------------------------------------------------------------------------------------------------

ms_versions(Places, S, _) :-
    ms_mod(Mod, Pre), forall(( member(P, Places), P = raise(_, _, _) ), step_put(S, P, _)),
    ms_fact(rules, Rs), ( member(N:_, Rs), sub_atom(N, _, _, 0, '_first') -> Fi = yes ; Fi = no ), ( ms_fact(out, out(door(_, _), _)) -> Do = yes ; Do = no ),
    (   ms_revision, \+ ( Do == yes, ms_door_new ) -> format(atom(Why), 'the rules of library(~w) are others (~wpass/2), so what an older version kept of a program''s words is other', [Mod, Pre])
    ;   Do == no -> format(atom(Why), 'the words of a program''s own file come to the parse in another form of the same meaning where a rule of library(~w) has one (~wpass/2), so what an older version kept of them is other', [Mod, Pre])
    ;   Fi == yes -> format(atom(Why), 'the words of a program that is taken come to the parse as they stand, but where a rule of library(~w) acts on every program (~wrule/2), so what an older version kept of them is other', [Mod, Pre])
    ;   ms_revision -> format(atom(Why), 'the words of a program that is taken come to the parse as they stand, and no rule of library(~w) acts on them (~wrule/2), so what an older version kept of them is other', [Mod, Pre])
    ;   format(atom(Why), 'a program that is refused is asked for once more in another form of the same meaning where a rule of library(~w) has one (~wpass/2), so what an older version kept of it is other', [Mod, Pre]) ),
    forall(( member(P, Places), P = reason(_, _, _, _, _) ), step_put(S, P, Why)).
%% the new file in the lists of its neighbours
ms_lists(_, _, _) :- ms_fact(own, own(_, _)), !, nb_setval('$ms_lists', []).
ms_lists(Repo, S, Plan) :-
    Plan = plan(_, _, F0, _, _, _, _, _), ms_fact(base, Base), atom_concat(Base, Rel0, F0), atom_concat('/', Host, Rel0), step_split(Host, Dir, _), ms_mod(Mod, _), format(atom(New), '~w/~w.pl', [Dir, Mod]), step_lists(Repo, New, Host, Es), nb_setval('$ms_lists', []),
    forall(member(E, Es), ( E = words(F, _, L, N) -> step_put(S, raise(F, L, N), _), ms_listed(F) ; E = line(F, End, P) -> step_read(S, F, Ls), step_width(Ls, End, W), atom_length(P, K), findall(' ', between(1, K, _), Sp), atomic_list_concat(Sp, Rest), step_wrap('forms that the language says by others, written as those before the words are parsed', P, Rest, W, New1), step_put(S, after(F, End), New1), ms_listed(F) ; true )),
    ( member(line(F, _, _), Es), step_read(S, F, _) -> true ; true ).
ms_listed(F) :- nb_getval('$ms_lists', L), nb_setval('$ms_lists', [F|L]).
step_width(Ls, End, W) :- A is max(1, End - 30), B is End + 30, findall(K, ( between(A, B, I), nth1(I, Ls, L), atom_length(L, K) ), Ks), max_list(Ks, W0), W is max(80, min(W0, 120)).

%% ---- the proof ------------------------------------------------------------------------------------------------------------------------------

ms_prove(Places, S, W, V0A, VA, Kept, Lines, Broken) :-
    memberchk(checks(Script, _, _, _), Places), nb_getval('$md', md(_, Base, _, J)), length(Lines, NL),
    format(atom(Word), '(~w; ', [VA]), ms_run_checks(S, hs, Script, Word, J, O), ms_count(O, ok, N1), ms_count(O, 'FAIL', N2), ( N1 =:= NL, N2 =:= 0 -> ms_verdict(checks, green, NL) ; ms_verdict(checks, red, O) ),
    %% ... red over the last version, file by file
    ms_had_files(Kept, Had), findall(F, ( member(n(_, F, _), Kept), \+ memberchk(F, Had) ), Fs), length(Fs, NF), ms_red(S, Base, Fs, Red), length(Red, NR), ( NR =:= NF -> ms_verdict(old, green, V0A-NF) ; findall(F, ( member(F, Fs), \+ memberchk(F, Red) ), Gr), ms_verdict(old, red, Gr) ),
    %% ... and over the change with one rule taken out, for each
    ms_caught(S, W, VA, Script, J, Lines, Broken, Caught, NB), length(Caught, NC), ( NC =:= NB -> ms_verdict(broken, green, NB) ; findall(N, ( member(N-_, Broken), \+ memberchk(N, Caught) ), Unc), ms_verdict(broken, red, no_check_is_red_without(Unc)) ).
%% a rule's own check is red without it; in a revision one that has its name in any step, or the name that it was first written with, or
%% else any of the pass's
ms_caught(S, W, VA, Script, J, Lines, Broken, Caught, NB) :-
    ms_mod(Mod, _), ms_fact(place, plan(_, _, F0, _, _, _, _, _)), mend_dir(F0, D0), ms_fact(base, Base0), atom_concat(Base0, Rel, D0),
    findall(N-Q, ( member(N-Tr, Broken), ( ms_revision -> true ; memberchk(N-_, Lines) ), mend_new(W, 'q', Q), ( review_sh('test -f ''~w~w/~w.pl''', [Tr, Rel, Mod], 5000, _, 0) -> review_sh('cp -al ''~w'' ''~w'' && rm -f ''~w~w/~w.pl'' && cp ''~w~w/~w.pl'' ''~w~w/''', [S, Q, Q, Rel, Mod, Tr, Rel, Mod, Q, Rel], 60000, _, 0) ; ms_like(S, Tr, Q) ) ), NQs), length(NQs, NB),
    ( ms_revision -> findall(N-Wd, ( member(N-_, NQs), format(atom(Wd), 'library/~w.pl, ~w)', [Mod, N]) ), Ws1) ; findall(N-Wd, ( member(N-_, NQs), format(atom(Wd), '(~w; library/~w.pl, ~w)', [VA, Mod, N]) ), Ws1) ), ms_caught_by(NQs, Ws1, 1, W, Script, J, C1, Left1),
    (   ( Left1 == [] ; \+ ms_revision ) -> Caught = C1
    ;   findall(N-Wd, ( member(N-_, Left1), ms_base(N, B), B \== N, format(atom(Wd), 'library/~w.pl, ~w)', [Mod, B]) ), Ws2), ms_caught_by(Left1, Ws2, 1, W, Script, J, C2, Left2),
        format(atom(Wa), 'library/~w.pl, ', [Mod]), findall(N-Wa, member(N-_, Left2), Ws3), ms_caught_by(Left2, Ws3, 4, W, Script, J, C3, _), append([C1, C2, C3], Caught) ),
    forall(member(_-Q, NQs), review_sh('rm -rf ''~w''', [Q], 60000, _, _)).
%% those of the copies that a check with the word is red over, asked in so many parts
ms_caught_by(NQs, Ws, Of, W, Script, J, Caught, Left) :-
    findall(c(N, run(Q, H, I, Of, Wd)), ( member(N-Q, NQs), memberchk(N-Wd, Ws), between(1, Of, I), format(atom(H), '~w/hq/~w_~w', [W, N, I]) ), Cs), findall(R, member(c(_, R), Cs), Rs), ( Rs == [] -> Os = [] ; ms_run(Rs, Script, J, Os) ),
    findall(N, ( nth1(K, Cs, c(N, _)), nth1(K, Os, O), ms_count(O, 'FAIL', F), F > 0 ), Cn0), sort(Cn0, Caught), findall(N-Q, ( member(N-Q, NQs), \+ memberchk(N, Caught) ), Left).
ms_count(O, W, N) :- atomic_list_concat(Ls, '\n', O), findall(x, ( member(L, Ls), sub_atom(L, 0, _, _, W) ), Xs), length(Xs, N).

%% the repository's gates: those that the last step's own words name, to their end, as that is what a step is proved by here;
%% where they name none, those that the instructions name and that end in four minutes. Then the script of the checks whole, in
%% parts, and those that are asked for. A gate that is red over the last version too is none of this step's
ms_gates(_, _, none, _) :- !.
ms_gates(S, W, More, Places) :-
    nb_getval('$md', md(_, Base, _, J)), memberchk(checks(Script, _, _, _), Places), review_gates_named(S, Gs0), findall(G, ( member(G, Gs0), G \== Script, \+ memberchk(G, More) ), Gs1), ms_last_words(Base, S, Places, Ws), findall(G, ( member(G, Gs1), file_base_name(G, B9), atom_concat(B8, '.sh', B9), memberchk(B8, Ws) ), Gs2), ( Gs2 == [] -> Gs = Gs1, Most = 240 ; Gs = Gs2, Most = 3000, mend_say('the last step names its gates: ~w', [Gs]) ), J2 is max(1, J // 2),
    atomic_list_concat(Gs, ' ', GA), review_sh('mkdir -p ''~w/gates'' && cd ''~w'' && printf ''%s\\n'' ~w | nice -n 5 xargs -P ~w -I{} sh -c ''b=$(basename {}); s=$(date +%s); mkdir -p "~w/gates/h_$b"; HOME="~w/gates/h_$b" timeout ~w sh {} > "~w/gates/$b.log" 2>&1 < /dev/null; e=$?; echo "{} $e $(($(date +%s) - s))"''', [W, S, GA, J2, W, W, Most, W], 7200000, O, _),
    atomic_list_concat(Ls, '\n', O), forall(( member(L, Ls), atomic_list_concat([G, EA, SA], ' ', L) ), ( EA == '0' -> ( ms_skipped(W, G) -> mend_say('~w skips itself here', [G]) ; ms_verdict(gate(G), green, SA) ) ; EA == '124' -> mend_say('~w does not end in time: not counted', [G]) ; ms_before(W, Base, G, Most) -> ms_note('~w is red over the last version too', [G]) ; ms_verdict(gate(G), red, SA) )),
    get_time(T0), ms_run_checks(S, hs, Script, '', J, O2), get_time(T1), T is round(T1 - T0), ms_count(O2, ok, N1), step_failed(O2, Fl0), nb_getval('$ms_check', Ck),
    %% a check that is red in its part is asked alone, and over the last version: one that is red there too needs what stands before it
    mend_script_red(Fl0, S, Script, Ck, Fl1), mend_script_red(Fl1, Base, Script, Ck, Fb), findall(X, ( member(X, Fl1), \+ memberchk(X, Fb) ), Fl), ( Fb == [] -> true ; ms_note('red alone over the last version too, so not this step''s: ~w', [Fb]) ), length(Fl0, NF0), length(Fb, NFb), N3 is N1 + NF0 - NFb,
    ( Fl == [], N1 > 0 -> ms_verdict(gate(Script), green, N3/T) ; ms_verdict(gate(Script), red, Fl) ),
    forall(member(G, More), ( file_base_name(G, B), get_time(T2), review_sh('mkdir -p ''~w/gates/h_~w'' && cd ''~w'' && HOME=''~w/gates/h_~w'' sh ~w > ''~w/gates/~w.log'' 2>&1 < /dev/null', [W, B, S, W, B, G, W, B], 7200000, _, E), get_time(T3), Tn is round(T3 - T2), ( E =:= 0 -> ms_verdict(gate(G), green, Tn) ; ms_verdict(gate(G), red, Tn) ) )).
%% the words of the last step's message, its row and its entry
ms_last_words(Base, S, Places, Ws) :-
    step_git(S, 'log -1 --format=%B', [], Ls1), ( memberchk(row(_, R, _), Places) -> Ls2 = [R] ; Ls2 = [] ), ( memberchk(entry(F, P, _), Places), step_read(Base, F, Ls), findall(I, ( nth1(I, Ls, L), sub_atom(L, 0, _, _, P) ), Is), last(Is, I0) -> findall(L, ( nth1(I, Ls, L), I > I0 ), Ls3) ; Ls3 = [] ),
    append([Ls1, Ls2, Ls3], All), atomic_list_concat(All, ' ', A0), downcase_atom(A0, A), atom_codes(A, Cs), ms_word_list(Cs, Ws0), sort(Ws0, Ws).
ms_word_list([], []).
ms_word_list([C|Cs], Ws) :- ( ms_letter(C) -> ms_word_of([C|Cs], Ds, R), atom_codes(W0, Ds), ( atom_concat(W, '.', W0) -> true ; W = W0 ), Ws = [W|Ws1], ms_word_list(R, Ws1) ; ms_word_list(Cs, Ws) ).
ms_word_of([C|Cs], [C|Ds], R) :- ms_letter(C), !, ms_word_of(Cs, Ds, R).
ms_word_of(R, [], R).
%% a file's name is one word: `a.cpp' names no gate cpp.sh
ms_letter(C) :- ( C >= 0'a, C =< 0'z ; C >= 0'0, C =< 0'9 ; memberchk(C, [0'_, 0'., 0'/, 0'-]) ), !.
%% red over the last version as well
ms_before(W, Base, G, Most) :- file_base_name(G, B), review_sh('mkdir -p ''~w/gates/b_~w'' && cd ''~w'' && HOME=''~w/gates/b_~w'' timeout ~w sh ~w > ''~w/gates/~w.before'' 2>&1 < /dev/null', [W, B, Base, W, B, Most, G, W, B], 600000, _, E), E =\= 0, E =\= 124.
ms_skipped(W, G) :- file_base_name(G, B), format(atom(F), '~w/gates/~w.log', [W, B]), catch(read_file_to_codes(F, Cs), _, fail), atom_codes(A, Cs), sub_atom(A, _, _, _, 'SKIP ('), \+ sub_atom(A, _, _, _, 'GREEN'), !.

%% ---- the loop's own review of it -------------------------------------------------------------------

%% review.pl over the clone: the step's programs, and the forms of them and beside them that the reference takes, by this version
%% and the last one. What the last one had right may not be wrong. What it refused and this one builds wrong with no word is the
%% change's fault, unless the compiler without a pass builds the text that the rules make of it wrong too: then it had the fault, and the
%% change uncovers it (Shown), which the notes say. Beside: b(Program, Now) of what both have wrong, a fault that is left
ms_review(S, W, Base, Secs, Rs, Beside, Shown) :-
    nb_getval('$md', md(_, _, _, J)), nb_getval('$rv', Rv0), format(atom(V), '~w/review', [W]),
    %% a refused program of a call of sixteen is asked for again with the rules that act then, as the command does with one
    nb_getval('$md_all', All), ( ms_fact(out, out(none, _)) -> true ; atom_concat(All, '=1', Ag), setenv('REVIEW_AGAIN', Ag) ),
    ( Secs > 0, mend_freely(review([repo(S), base('HEAD'), old(Base), seconds(Secs), jobs(J), work(V), gates(false), most(20)], R)) -> true ; R = review([], [], []) ), setenv('REVIEW_AGAIN', ''),
    R = review(Cs, _, Fs), ( Cs == [] -> true ; review_text(R, Tx), atom_codes(Tx, TCs), format(atom(TF), '~w/review.txt', [W]), write_file_from_codes(TF, TCs) ),
    findall(N, ( member(C-N, Cs), memberchk(C, [ok, wrong, crash, refused, hang]) ), Ns), sum_list(Ns, Valid), ( memberchk(ok-NOk, Cs) -> true ; NOk = 0 ),
    %% in a revision the last version may have a program right by a form that it should not have written: only what the compiler has
    %% right without a pass is broken. The others are faults that are left, and are told of as such
    findall(p(K9-I9, L9, Fl9, A9), ( member(f(broken, try(_, _, _, L9, Fl9, _, A9), _, _, I9), Fs), K9 = lost ), Br9), ( ms_revision, Br9 \== [] -> ms_fact(base, Bs9), mend_judge_alone(Bs9, Br9, Vs9) ; findall(I8-ok, member(p(I8, _, _, _), Br9), Vs9) ), findall(A, ( member(p(I8, _, _, A), Br9), memberchk(I8-ok, Vs9) ), Broken), findall(b(P8, lost), ( member(P8, Br9), P8 = p(I8, _, _, _), \+ memberchk(I8-ok, Vs9) ), Lost9), length(Lost9, NL9),
    findall(p(Id, L, Fl, A), ( member(f(K, try(_, _, _, L, Fl, _, A), C, refused, Id0), Fs), K \== broken, C \== refused, format(atom(Id), 'shown-~w', [Id0]) ), Ps), findall(b(p(K-Id, L, Fl, A), C), ( member(f(K, try(_, _, _, L, Fl, _, A), C, O, Id), Fs), K \== broken, \+ ( C \== refused, O == refused ) ), Bes9), append(Bes9, Lost9, Beside),
    nb_setval('$rv', Rv0), findall(Id, member(p(Id, _, _, _), Ps), Ids), ( Ps == [] -> Ours = [], Shown = [] ; sp_ready(Rs), nb_getval('$md', Md0), Md0 = md(Mw, _, Mt, Mj), ms_fact(base, Base0), nb_setval('$md', md(Mw, Base0, Mt, Mj)), mend_uncovered(Ids, Ps, Rs, Own), nb_setval('$md', Md0), mend_the_programs(Own, Ps, Shown), findall(Id, ( member(Id, Ids), \+ memberchk(Id, Own) ), Ours) ), findall(A, ( member(Id, Ours), member(p(Id, _, _, A), Ps) ), Made), append(Broken, Made, Bad),
    length(Shown, NS), ( Valid =:= 0 -> true ; Bad == [] -> ms_verdict(review, green, r(NOk, Valid, NS, NL9)) ; ms_verdict(review, red, Bad) ).

%% ---- what the programs were ---------------------------------------------------------------------------------------------------------------------

%% w(Key, refused(Words) | says(Got, Want)): by the last version, of each file that is kept, Key its name, and of each program
%% that is still wrong, Key its id; and of each of the last now(Id, Words), by this one
ms_was(Base, S, Kept, Ps, Beside, Was) :-
    ms_fact(mended, Ids), ms_fact(faults, Fts), findall(F-P, member(n(_, F, P), Kept), A1), findall(Id-P, ( member(f(Id, _), Fts), \+ memberchk(Id, Ids), \+ ( ms_revision, ms_now(Id, ok) ), member(P, Ps), P = p(Id, _, _, _) ), A2), findall(Id-P, ( member(b(P, _), Beside), P = p(Id, _, _, _) ), A3), append(A2, A3, A4), append(A1, A4, As), ms_was_by(Base, As, Was0), ms_was_by(S, A4, Now), findall(now(I, W), member(w(I, W), Now), Was1), append(Was0, Was1, Was).
ms_was_by(_, [], []) :- !.
ms_was_by(Tree, As, Was) :-
    nb_getval('$md', md(W, _, target(cc(C, CX), ref(R, RX), _), J)), format(atom(D), '~w/was', [W]), review_sh('rm -rf ''~w'' && mkdir -p ''~w/p''', [D, D], 20000, _, 0),   % one place for all versions: a name that a compiler makes of the file's path is the same
    findall(Ln, ( nth1(I, As, _-p(_, L, Fl, A)), ( L == c -> X = c ; X = cpp ), format(atom(F), '~w/p/~w.~w', [D, I, X]), atom_codes(A, Cs), write_file_from_codes(F, Cs), atomic_list_concat(Fl, ' ', FlA), format(atom(Ln), '~w\t~w\t~w\n', [I, F, FlA]) ), Lns), atomic_list_concat(Lns, LA), atom_codes(LA, LCs), format(atom(LF), '~w/list', [D]), write_file_from_codes(LF, LCs),
    absolute_file_name('coding/repo/step_was.sh', Sh), review_sh('sh ~w ''~w'' ~w ~w ~w ~w ''~w'' ''~w'' ~w 2>/dev/null', [Sh, Tree, C, CX, R, RX, D, LF, J], 1800000, O, _), atomic_list_concat(OLs, '\n', O),
    findall(w(K, V), ( member(OL, OLs), atomic_list_concat([IA|Ws], '\t', OL), atom_number(IA, I), nth1(I, As, K-_), ( Ws = [refused|M] -> atomic_list_concat(M, ' ', M1), V = refused(M1) ; Ws = [says, G0, W0|_], ms_trim(G0, G), ms_trim(W0, W1), V = says(G, W1) ) ), Was).
ms_trim(A, B) :- atomic_list_concat(Ws0, ' ', A), findall(W, ( member(W, Ws0), W \== '' ), Ws), atomic_list_concat(Ws, ' ', B).

%% ---- what the repository says it cannot do and can ----------------------------------------------------------------------------------------------------

%% the code that stands in the items of what is left, made programs as the selection makes them (todo_program/3). Where one of these
%% was not right in the last version and is now, and none of all is wrong still, the item is no longer true of that code
ms_claims(S, Places, Rs, _, Claims) :-
    (   memberchk(leaves(F, _), Places), step_read(S, F, Ls), ms_section(Ls, From, To)
    ->  ms_items(Ls, From, To, Is), findall(I-C, ( member(i(I, _, T), Is), ms_plain(T, T1), atomic_list_concat(Ps, '`', T1), ms_odd(Ps, Cs), member(C, Cs), todo_code(C) ), ICs0), sort(ICs0, ICs), ms_fact(langs, Las),
        findall(p(N/K, L, [], A), ( nth1(N, ICs, _-C), findall(L-A, ( member(L, Las), todo_program(C, L, A) ), LAs0), sort(LAs0, LAs), once(( member(L9-A9, LAs), member(R, Rs), sp_fires(R, L9, A9) )), nth1(K, LAs, L-A) ), Ps1), length(ICs, NI), findall(N, member(p(N/_, _, _, _), Ps1), Ns0), sort(Ns0, Ns), length(Ns, NP),
        nb_getval('$md', md(_, Base, _, _)), mend_judge_alone(Base, Ps1, V0), mend_judge_alone(S, Ps1, V1), findall(I-C, ( member(N, Ns), once(( member((N/K)-V, V0), memberchk(V, [refused, wrong]), memberchk((N/K)-ok, V1) )), \+ ( member((N/_)-V2, V1), memberchk(V2, [refused, wrong]) ), nth1(N, ICs, I-C) ), Cl0), sort(Cl0, Claims), length(Claims, NC), mend_say('~w pieces of code in ~w''s items of what is left, ~w of them have words that the rules change; ~w are right now: ~w', [NI, F, NP, NC, Claims])
    ;   Claims = [] ).
%% the section whose heading says so
ms_section(Ls, From, To) :- nth1(I, Ls, L), sub_atom(L, 0, 3, _, '## '), downcase_atom(L, D), sub_atom(D, _, _, _, 'not done'), !, From is I + 1, ( nth1(J, Ls, L2), J > I, sub_atom(L2, 0, 3, _, '## ') -> To is J - 1 ; length(Ls, To) ).
%% i(Line, Last, Text), Text with its lines' ends
ms_items(Ls, From, To, Is) :- findall(i(I, E, T), ( nth1(I, Ls, L), I >= From, I =< To, sub_atom(L, 0, 2, _, '- '), step_item_end(Ls, I, E), findall(X, ( between(I, E, K), nth1(K, Ls, X) ), Xs), atomic_list_concat(Xs, '\n', T) ), Is).
ms_plain(T, P) :- atomic_list_concat(Xs, '\n  ', T), atomic_list_concat(Xs, ' ', P).
ms_odd([_, X|R], [X|Xs]) :- !, ms_odd(R, Xs).
ms_odd(_, []).
%% ---- what the change costs ------------------------------------------------------------------------------------------------------------------------------------

%% the longest of the repository's C++ programs that reads no library header, by both, one after the other, the least of seven
ms_cost(Base, S, cost(Rel, N, A, B)) :-
    review_sh('cd ''~w'' && git ls-files ''*.cpp'' | xargs grep -L ''^# *include *<'' | xargs grep -l ''main *('' | xargs wc -c | sort -rn | awk ''$2 != "total" && $1 < 20000 { print $2; exit }''', [S], 60000, O, _), atom_concat(Rel, '\n', O), Rel \== '',
    review_sh('cd ''~w'' && wc -w < ''~w'' | tr -d '' \\n''', [S, Rel], 5000, NA, _), atom_number(NA, N), nb_getval('$md', md(W, _, target(cc(_, CX), _, _), _)),
    findall(X, member(X, [Base, S]), [T1, T2]), review_sh('mkdir -p ''~w/cost'' && cd ''~w/cost'' && bash -c ''TIMEFORMAT=%U; for i in 1 2 3 4 5 6 7 8; do for t in "~w" "~w"; do { time HOME="~w/cost" "$t/~w" -w -fsyntax-only "~w/~w" > /dev/null 2>&1; } 2>&1 | sed "s|^|$t |"; done; done''', [W, W, T1, T2, W, CX, S, Rel], 300000, O2, _), atomic_list_concat(Ls, '\n', O2),
    ms_least(Ls, T1, A), ms_least(Ls, T2, B), !.
ms_cost(_, _, none).
ms_least(Ls, T, X) :- findall(U, ( member(L, Ls), atomic_list_concat([T, UA], ' ', L), atom_number(UA, U) ), Us), min_list(Us, X).

%% ---- the words -----------------------------------------------------------------------------------

%% A text is a pattern: {key} is what ms_values/9 found. A name that a text gives in the written file's own names must be a
%% predicate there, so no text speaks of what is not (ms_names_there/2)
ms_fill(T, A) :- nb_getval('$ms_vs', Vs), atomic_list_concat([P|Ps], '{', T), ms_filled(Ps, Vs, Xs), atomic_list_concat([P|Xs], A).
ms_filled([], _, []).
ms_filled([Q|Qs], Vs, [V, R|Xs]) :- ( sub_atom(Q, B, 1, _, '}'), sub_atom(Q, 0, B, _, K), memberchk(K-V0, Vs) -> ( atomic(V0) -> V = V0 ; format(atom(V), '~w', [V0]) ), C is B + 1, sub_atom(Q, C, _, 0, R) ; ms_stop('a text asks for a value that is not there: ~w', [Q]) ), ms_filled(Qs, Vs, Xs).
ms_value(K, V) :- nb_getval('$ms_vs', Vs), nb_setval('$ms_vs', [K-V|Vs]).

ms_number(N, A) :- ( nth0(N, [no, one, two, three, four, five, six, seven, eight, nine, ten, eleven, twelve], A) -> true ; A = N ).
ms_n(N, One, Many, A) :- ms_number(N, W), ( N =:= 1 -> X = One ; X = Many ), atomic_list_concat([W, ' ', X], A).
ms_capital(A, B) :- ( sub_atom(A, 0, 1, _, C) -> sub_atom(A, 1, _, 0, R), upcase_atom(C, D), atom_concat(D, R, B) ; B = A ).
%% in capitals, but not what stands between ` ` and the letters of a clause of the standard
ms_upcase(A, B) :- atomic_list_concat(Ps, '`', A), ms_up(Ps, up, Qs), atomic_list_concat(Qs, '`', B).
ms_up([], _, []).
ms_up([P|Ps], up, [Q|Qs]) :- atomic_list_concat(Xs, '[', P), ms_up_refs(Xs, Ys), atomic_list_concat(Ys, '[', Q), ms_up(Ps, no, Qs).
ms_up([P|Ps], no, [P|Qs]) :- ms_up(Ps, up, Qs).
ms_up_refs([X|Xs], [Y|Ys]) :- upcase_atom(X, Y), findall(Z, ( member(R, Xs), ( sub_atom(R, B, 1, _, ']') -> sub_atom(R, 0, B, _, R1), sub_atom(R, B, _, 0, R2), upcase_atom(R2, R3), atom_concat(R1, R3, Z) ; Z = R ) ), Ys).

%% a rule's sentences as one; `X' is code
ms_says(was_wrong, A) :- !, nb_getval('$ms_last', V), format(atom(A), 'a program that the rules of ~w had built wrong is right again', [V]).
ms_says(was_refused, A) :- !, nb_getval('$ms_last', V), format(atom(A), 'a program that the rules of ~w had refused is taken again', [V]).
ms_says(N, A) :- sw_why(N, Ws), findall(X, ( member(W, Ws), ( atom_concat('... ', X, W) -> true ; X = W ) ), Xs), atomic_list_concat(Xs, ', ', A).
ms_code(A, B) :- atomic_list_concat(Ps, '`', A), Ps = [P|Qs], findall(X, ( member(Q, Qs), ( sub_atom(Q, I, 1, _, '''') -> sub_atom(Q, 0, I, _, Q1), J is I + 1, sub_atom(Q, J, _, 0, Q2), atomic_list_concat(['`', Q1, '`', Q2], X) ; atom_concat('`', Q, X) ) ), Xs), atomic_list_concat([P|Xs], B).
%% a program as one line of code, without the declaration of printf; none, where it is long
ms_shown(P, C) :- ms_shown(P, 420, C).
ms_shown(p(_, _, _, A), Most, C) :-
    atomic_list_concat(Ls0, '\n', A), findall(L, ( member(L, Ls0), \+ sub_atom(L, 0, _, _, '// FLAGS: '), \+ ( sub_atom(L, 0, _, _, 'extern "C" int printf('), sub_atom(L, _, 2, 0, ');') ) ), Ls), atomic_list_concat(Ls, ' ', B), ms_trim(B, B1),
    ( sub_atom(B1, 0, X, _, 'extern "C" int printf('), sub_atom(B1, Y, 2, _, ');'), Y > X -> Z is Y + 2, sub_atom(B1, Z, _, 0, B2), ms_trim(B2, C0) ; C0 = B1 ), atom_length(C0, K), ( K =< Most, \+ sub_atom(C0, _, _, _, '`') -> C = C0 ; C = none ).
ms_told(refused(M), T) :- ( M == '' -> T = 'was refused' ; ms_ticks(M, M1), format(atom(T), 'was refused, `~w`', [M1]) ).
ms_told(says(G, W), T) :- ms_out(G, G1), ms_out(W, W1), ms_fill('{rv}', RV), format(atom(T), 'was built and ~w where ~w''s ~w, with no word', [G1, RV, W1]).
ms_told_now(refused(M), T) :- ( M == '' -> T = 'is refused' ; ms_ticks(M, M1), format(atom(T), 'is refused, `~w`', [M1]) ).
ms_told_now(says(G, W), T) :- ms_out(G, G1), ms_out(W, W1), ms_fill('{rv}', RV), format(atom(T), '~w where ~w''s ~w, with no word', [G1, RV, W1]).
ms_ticks(M, M1) :- atomic_list_concat(Ps, '`', M), atomic_list_concat(Ps, '''', M1).
ms_out(A, T) :- ( A == '' -> T = 'ends with 0' ; atom_concat('exit ', N, A) -> format(atom(T), 'ends with ~w', [N]) ; atomic_list_concat(Ps, ' exit ', A), append(Qs, [N], Ps), Qs \== [], catch(atom_number(N, _), _, fail) -> atomic_list_concat(Qs, ' exit ', B), format(atom(T), 'prints `~w` and ends with ~w', [B, N]) ; format(atom(T), 'prints `~w`', [A]) ).
%% the files of a rule: `tg1.cpp` to `tg7.cpp`
ms_files(Kept, N, G, T) :- findall(F, member(n(N, F, _), Kept), Fs), Fs = [F1|_], last(Fs, Fn), ( Fs = [_] -> format(atom(T), '`~w/~w`', [G, F1]) ; Fs = [_, F2] -> format(atom(T), '`~w/~w`, `~w`', [G, F1, F2]) ; format(atom(T), '`~w/~w` to `~w`', [G, F1, Fn]) ).
%% of a rule's programs the shortest that can be shown, and what it was
ms_example(Kept, Was, N, T) :- ( member(n(N, F, P), Kept), ms_shown(P, C), C \== none, memberchk(w(F, W), Was) -> ms_told(W, TW), format(atom(T), ' `~w` ~w.', [C, TW]) ; T = '' ).

%% a standing sentence names what did not run, before its `not': a gate that ran takes it away
ms_was_run(A, Vs) :- upcase_atom(A, U0), ( sub_atom(U0, I, _, _, ' NOT') -> sub_atom(U0, 0, I, _, U) ; U = U0 ), atomic_list_concat(Ws, ' ', U), member(v(gate(G), _, _), Vs), file_base_name(G, B0), atom_concat(B, '.sh', B0), upcase_atom(B, B1), memberchk(B1, Ws), !.
%% every value a text may ask for, each from what was run
ms_values(Repo, Places, G, Rs, Kept, Was, Cost, Verdicts, V0A-VA) :-
    ms_mod(Mod, Pre), nb_getval('$ms_ref', RV), length(Rs, NR), findall(F, member(n(_, F, _), Kept), Fs), length(Fs, NFl),
    %% the programs, each once: one may be the check of two rules, and one that the last version has right is there for its rule alone
    ms_had_files(Kept, Had), findall(Id-F, ( member(n(_, F, p(Id, _, _, _)), Kept), \+ memberchk(F, Had) ), IFs0), ms_once(IFs0, [], IFs), length(IFs, NF), findall(F, ( member(_-F, IFs), memberchk(w(F, says(_, _)), Was) ), Wr), length(Wr, NW), NRf is NF - NW,
    ms_fact(faults, Fts), length(Fts, NFt), ms_fact(programs, Pgs), length(Pgs, NPg), ms_fact(mended, Ids), length(Ids, NM), ms_fact_sum(proved, NPr), ms_fact(langs, Langs), ms_fact(place, plan(PN/PAr, _, _, _, _, _, _, _)), ms_fact(out, out(Door, Exit)), nb_getval('$md_all', All), ( memberchk(v(broken, green, NB), Verdicts) -> true ; NB = NR ),
    ms_number(NM, MN), ms_n(NFt, program, programs, GN), ms_n(NPg, program, programs, GA), nb_setval('$ms_vs', [va-VA, v0-V0A, g-G, mod-Mod, pre-Pre, rv-RV, own-PN/PAr, given-GN, given_all-GA, mendedn-MN, proved-NPr, all-All]),
    ( Langs == [cpp] -> ms_value(lang, 'C++'), ms_value(only, ' A C program''s words, and those of a header, are not changed.') ; ( Langs == [c] -> ms_value(lang, 'C') ; ms_value(lang, 'C and C++') ), ms_value(only, ' A header''s words are not changed.') ),
    ms_n(NR, rule, rules, V1), ms_value(rules, V1), ms_n(NM, program, programs, V3), ms_value(programs, V3), ms_n(NFl, file, files, V4), ms_value(files, V4), ms_is(NM, Am), ms_value(mare, Am),
    findall(x, ( member(Id, Ids), memberchk(f(Id, wrong), Fts) ), Mw), length(Mw, NMw), NMr is NM - NMw, ms_did(NMr, NMw, Does, _), ms_value(does, Does), ms_did(NRf, NW, _, Did), ms_value(did, Did), ( NFl > 1, ( NRf =:= 0 ; NW =:= 0 ) -> ms_value(each, 'each ') ; ms_value(each, '') ),
    ( Had == [] -> ms_value(butred, ''), ms_value(hadnote, '') ; ms_code_list(Had, HT), ( Had = [_] -> Hi = 'is there for its rule' ; Hi = 'are there for their rules' ), format(atom(Hb), ' but ~w, which ~w alone,', [HT, Hi]), ms_value(butred, Hb), ( Had = [_] -> Hw = was ; Hw = were ), format(atom(Hn), '; ~w ~w right before and ~w alone', [HT, Hw, Hi]), ms_value(hadnote, Hn) ),
    nb_getval('$ms_nocheck', Nc), ( Nc == [] -> ms_value(each_rule, 'the check of each rule'), ms_value(a_rule, 'a check for each rule') ; ms_code_list(Nc, NcT), format(atom(Ne), 'the check of each rule but ~w', [NcT]), format(atom(Na), 'a check for each rule but ~w', [NcT]), ms_value(each_rule, Ne), ms_value(a_rule, Na) ),
    ( NM =:= NF -> format(atom(V7), 'all in `~w`', [G]) ; ms_number(NF, V8), format(atom(V7), '~w of these in `~w`', [V8, G]) ), ms_value(kept, V7),
    ms_n(NB, 'broken copy, one rule taken out of it, is', 'broken copies, one rule taken out of each, are each', V9), ( sub_atom(V9, I, _, _, ',') -> sub_atom(V9, 0, I, _, VA1), sub_atom(V9, I, _, 0, VA2), upcase_atom(VA1, VA3), atom_concat(VA3, VA2, V10) ; V10 = V9 ), ms_value(copies, V10), ms_value(nr, NB),
    %% a later stage of the command may refuse what the compiler has written: then a refused program can have other messages
    ( member(now(I9, refused(Ma)), Was), memberchk(w(I9, refused(Mb)), Was), Ma \== Mb -> ms_value(messages, '') ; ms_value(messages, ', so a refused program has the messages it had') ),
    ms_acting(Rs, Door, Exit), ms_sees(Rs, Sees), ms_value(sees, Sees), ms_pool_words(V11), ms_value(pool, V11), ms_form_words(V15), ms_value(forms, V15), ms_refused_words(V16r), ms_value(refusals, V16r), ms_revised(Ids),
    ms_gate_words(Verdicts, V16), ms_value(gates, V16), ( memberchk(v(review, green, r(RO, RN, RS, RL)), Verdicts) -> ( RS =:= 0 -> VS = '' ; ms_n(RS, 'kind of them that it refused is built wrong now with no word, by a fault that it has in the form that the rules write', 'kinds of them that it refused are built wrong now with no word, by faults that it has in the forms that the rules write', VS1), ( RS =:= 1 -> Sd = stands ; Sd = stand ), format(atom(VS), '; ~w, and ~w in what is left', [VS1, Sd]) ),
        ( RL =:= 0 -> format(atom(Hr), 'none that ~w had right is wrong', [V0A]) ; ms_n(RL, 'program that', 'programs that', RLw), ( RL =:= 1 -> Rst = 'is' ; Rst = 'are' ), format(atom(Hr), 'none that the compiler has right without a pass is wrong; ~w ~w had right by a form that no rule writes now ~w wrong again, and in what is left', [RLw, V0A, Rst]) ),
        format(atom(VR), 'The loop''s own review of it: ~w programs, these and forms of them and beside them, ~w right, and ~w~w.', [RN, RO, Hr, VS]) ; VR = '' ), ms_value(review, VR), ms_cost_words(Cost, V0A, V17), ms_value(cost, V17), ms_counters(Places, V18), ms_value(counters, V18),
    ( step_standing(Repo, Places, SR, SE), \+ ms_was_run(SE, Verdicts) -> true ; SR = '', SE = '' ), ( SR == '' -> SR1 = '' ; atom_concat('; ', SR, SR1) ), ( SE == '' -> SE1 = '' ; format(atom(SE1), ' ~w.', [SE]) ), ms_value(standing, SE1), ms_value(standing_row, SR1),
    ( Exit = shown(XN/XA, _) -> ms_value(exit, XN/XA), ms_fill(' A debugger is told them too (`{exit}`, `{pre}shown/2`).', XW) ; XW = '' ), ms_value(debugger, XW),
    ( memberchk(leaves(LF, _), Places) -> format(atom(LW), ' What is left is in ~w.', [LF]) ; LW = '' ), ms_value(left, LW).

ms_is(N, W) :- ( N =:= 1 -> W = is ; W = are ).
%% each program with its first file
ms_once([], _, []).
ms_once([Id-F|Xs], Seen, R) :- ( memberchk(Id, Seen) -> R = R1 ; R = [Id-F|R1] ), ms_once(Xs, [Id|Seen], R1).
%% what another file sees, by those of the rules that give a name to something
ms_sees(Rs, T) :-
    findall(B, ( member(N:_, Rs), ms_base(N, B) ), Bs), ( memberchk(tag, Bs) -> T1 = [': `tag` gives a class a name only in a function or an unnamed class, and in no function that other units may have too ([basic.def.odr]/15)'] ; T1 = [] ),
    ( memberchk(alias, Bs) -> ( T1 == [] -> T2 = [': `alias` calls a namespace by an alias of it'] ; T2 = ['; `alias` calls a namespace by an alias of it'] ) ; T2 = [] ), append(T1, T2, Ts), atomic_list_concat(Ts, T).

%% NRf programs refused and NW wrong with no word: what the last version does with them, and did
ms_did(NRf, NW, Does, Did) :-
    ( NW =:= 0 -> Does = refuses, Did = 'refused before' ; NRf =:= 0 -> Does = 'builds wrong with no word', Did = 'built wrong with no word before'
    ; ms_number(NRf, V5), ms_number(NW, V6), format(atom(Does), 'refuses (~w) or builds wrong with no word (~w)', [V5, V6]), format(atom(Did), '~w refused before and ~w built wrong with no word', [V5, V6]) ).

%% which rules act when: those of `first' on every program, as the compiler has their form wrong with no word; the others after
%% a refusal alone, by the command's door
ms_acting(Rs, Door, Exit) :-
    findall(N, ( member(N:_, Rs), atom_concat(_, '_first', N) ), Fs), findall(N, ( member(N:_, Rs), \+ atom_concat(_, '_first', N) ), As), ms_code_list(Fs, FT), ms_value(firsts, FT), length(Fs, NFi), length(As, NAf), ms_number(NFi, NFw),
    ( Door = door(DN/DA, _) -> ms_value(door, DN/DA), ms_fill('where a command''s one file is refused, and they change its words, the same command runs once more with them (`{door}` asks first, `{pre}door/1`; `{all}=1` in its environment), and where that takes the program its answer is the answer; where it does not, the program is told of as it stands{messages}', DW) ; DW = '' ),
    (   As == [] -> W = ' Each rule acts on every program.', T = ''
    ;   Fs == [] -> atomic_list_concat([' The rules act after a refusal alone: ', DW, '. A program that is taken is changed by none.'], W), T = 'after a refusal'
    ;   ( NFi =:= 1 -> A1 = 'One rule acts', A2 = 'its form', A3 = 'that one' ; ms_capital(NFw, NFc), atom_concat(NFc, ' rules act', A1), A2 = 'their forms', A3 = 'these' ),
        ( NAf =:= 1 -> A4 = 'The other acts' ; A4 = 'The others act' ),
        atomic_list_concat([' ', A1, ' on every program, as the compiler has ', A2, ' wrong with no word: ', FT, '. ', A4, ' after a refusal alone: ', DW, '. A program that is taken is changed by none but ', A3, '.'], W), format(atom(T), 'after a refusal, ~w alone before one', [FT]) ),
    ms_guard_words(Door, Wg), atom_concat(W, Wg, W9), ms_value(when, W9), ms_value(when_short, T),
    %% who is told a name made here: a debugger, where the run saw one in an object and found no place for the program's
    ( Door == none -> ms_value(inside, '') ; Exit = shown(_, _) -> ms_value(inside, ' A name made here is told to nobody: an answer says the program''s own names.') ; ms_fact(debug, seen) -> ms_value(inside, ' An answer says the program''s own names; a debugger may be told a name made here.') ; ms_value(inside, ' An answer says the program''s own names.') ).
%% where a program is changed at all: what is around the change has been right before, and there is a way back
ms_guard_words(Door, T) :-
    findall(K-(N/P), ( member(K, [first, after]), ms_fact(K+kinds, N/P), P > 0 ), Ks), ( Ks == [] -> T1 = '' ; ( Ks = [_-(N1/P1)] -> format(atom(Kt), '~w kinds of places in ~w programs', [N1, P1]) ; Ks = [_-(N1/P1), _-(N2/P2)], format(atom(Kt), '~w kinds of places in ~w programs for the rules that act on every program, ~w in ~w for the others', [N1, P1, N2, P2]) ),
        format(atom(T0), ' What stands around a change, and around every other place of the names in it, is asked too (`{pre}surely/3`): it has to be of kinds that stood so in a program that the change has made right, ~w (`{pre}seen/2`), and no two or three of them may be such as stood together in a wrong one alone (`{pre}unlike/2`). Any other program stays as it is.', [Kt]), ms_fill(T0, T1) ),
    ( Door = door(_, _) -> ms_fill(' So does each file of a command that has several, as that has no way back (`{pre}way_back/0`).', T2) ; T2 = '' ), atom_concat(T1, T2, T).
ms_code_list(Ns, T) :- findall(X, ( member(N, Ns), format(atom(X), '`~w`', [N]) ), Xs), ( Xs = [] -> T = none ; Xs = [T] -> true ; append(Ys, [Z], Xs), atomic_list_concat(Ys, ', ', Y), format(atom(T), '~w and ~w', [Y, Z]) ).

%% what the rules do to the repository's own programs, to forms beside those of the list, and to texts that are no program
ms_pool_words(T) :-
    ms_fill('{rv}', RV), ( ms_revision -> Be = 'as by the compiler without a pass', Rf = ' by the compiler without a pass' ; Be = 'as before', Rf = '' ),
    (   ms_fact(first+pool, PC/PA), ms_fact(first+pool_better, PB)
    ->  ( PC =:= 0 -> format(atom(T1), 'None of the repository''s ~w programs with a main has words that the rules that act on every program change.', [PA]) ; ( PB > 0 -> format(atom(V12), ', or as ~w does', [RV]) ; V12 = '' ), ms_have(PC, Hv), format(atom(T1), '~w of the repository''s ~w programs with a main ~w words that the rules that act on every program change: each answers ~w, and another file sees in it what it saw~w.', [PC, PA, Hv, Be, V12]) ) ; T1 = '' ),
    (   ms_fact(after+pool, QC/QA), ms_fact(after+pool_asked, QR)
    ->  ( T1 == '' -> format(atom(Of), 'the repository''s ~w programs with a main', [QA]) ; format(atom(Of), 'the ~w', [QA]) ), ms_have(QC, Hw), ms_is(QR, Ar), ( QC =:= 0 -> format(atom(T2), 'None of ~w has words for the rules that act after a refusal.', [Of]) ; QR =:= 0 -> format(atom(T2), '~w of ~w ~w words for the rules that act after a refusal, and none of these is refused~w.', [QC, Of, Hw, Rf]) ; format(atom(T2), '~w of ~w ~w words for the rules that act after a refusal: ~w of these ~w refused~w, and each is ~w with the rules, or as ~w has it.', [QC, Of, Hw, QR, Ar, Rf, Be, RV]) ) ; T2 = '' ),
    ( T1 \== '', T2 \== '' -> atomic_list_concat([T1, ' ', T2], T) ; atom_concat(T1, T2, T) ).
ms_have(N, H) :- ( N =:= 1 -> H = has ; H = have ).
ms_form_words(T) :-
    ( ms_revision -> R1 = 'are right that are not without a pass, and none that is right without one is wrong', Wo = ' without a pass' ; R1 = 'are right that were not, and none that was right is wrong', Wo = '' ),
    ( ms_fact(first+forms, FG/FA) -> ( ms_fact(first+worse, NV), NV > 0 -> ms_worse(NV, U1), atom_concat('; ', U1, U0) ; U0 = '' ), format(atom(T1), 'Of ~w forms beside the programs of the list, and programs with a piece that asks about a name, that the rules that act on every program change, ~w ~w~w.', [FA, FG, R1, U0]) ; T1 = '' ),
    ( ms_fact(after+forms, AG/AA) -> ( ms_fact(after+worse, NU), NU > 0 -> ms_worse(NU, U) ; U = 'none that was refused is built wrong' ), ( T1 == '' -> format(atom(Wh), 'forms beside the programs of the list, and programs with a piece that asks about a name, that are refused or wrong~w and that the rules change', [Wo]) ; format(atom(Wh), 'such that are refused or wrong~w and that the others change', [Wo]) ), format(atom(T2), 'Of ~w ~w, ~w are right, and ~w.', [AA, Wh, AG, U]) ; T2 = '' ),
    ( T1 \== '', T2 \== '' -> atomic_list_concat([T1, ' ', T2], T) ; atom_concat(T1, T2, T) ).
ms_worse(N, U) :- ms_n(N, 'that was refused is built wrong now with no word, by a fault that the compiler has in the text that the rules write too', 'that were refused are built wrong now with no word, by faults that the compiler has in the texts that the rules write too', U).
ms_refused_words(T) :-
    ms_fact_sum(refused, NRe), ( NRe =:= 0 -> T = '' ; ms_fact_sum(let_pass, NLp), ms_fill('{rv}', RV), ms_fill('{v0}', V0A), ( NLp =:= 0 -> V20 = '' ; format(atom(V20), '; ~w that were refused for another reason, a fault that is mended now, are built, as ~w has no word for what is wrong in them in any form', [NLp, V0A]) ),
        format(atom(T), 'Of ~w texts that ~w refuses, most of them one of these with a word taken out, none loses a refusal in ~w''s own words, and none is made a program by a rule~w.', [NRe, RV, RV, V20]) ).

%% ... and in a revision what the last version's own rules had done
ms_revised(_) :- \+ ms_revision, !, ms_value(gone, '').
ms_revised(Ids) :-
    ms_fact(programs, Ps), ms_held(was_wrong, Ps, Hw), ms_held(was_refused, Ps, Hr), length(Hw, NHw), length(Hr, NHr), NH is NHw + NHr, ms_n(NH, program, programs, HN), ms_value(heldn, HN), ms_is(NH, Ah), ms_value(hare, Ah),
    ms_did(NHr, NHw, Does, _), ms_value(hdoes, Does), findall(Id, ( member(Id, Ids), \+ ms_now(Id, ok) ), New), length(New, NN), ms_number(NN, NW), ms_value(newn, NW),
    ms_n(NN, program, programs, NwP), ms_value(newp, NwP), ms_is(NN, An), ms_value(nare, An), findall(x, ( member(Id, New), ms_now(Id, refused) ), Nr), length(Nr, NNr), NNw is NN - NNr, ms_did(NNr, NNw, NDoes, _), ms_value(ndoes, NDoes),
    ( NN =:= 0 -> M1 = '' ; format(atom(M1), ', and ~w that neither had right', [NW]) ), ms_value(more, M1),
    %% what the last version had right and this one has not: as it is without the loop's pass, or another way
    findall(P-V, ms_lost(P, V), Gs), ( Gs == [] -> ms_value(still, ' still') ; ms_value(still, ' still but for what is said here') ), findall(P, ( member(P-V, Gs), ms_as_before(P, V) ), G1), findall(P, ( member(P-V, Gs), \+ ms_as_before(P, V) ), G2),
    ( G1 == [] -> T1 = '' ; ms_lost_words(G1, W1), ms_had_by(G1, B1), length(G1, N1), ms_is(N1, A1), format(atom(T1), ' ~w~w ~w as before it.', [W1, B1, A1]) ), ( G2 == [] -> T2 = '' ; ms_lost_words(G2, W2), ms_had_by(G2, B2), length(G2, N2), ( N2 =:= 1 -> X2 = 'is wrong in another way than without that pass' ; X2 = 'are wrong in another way than without that pass' ), format(atom(T2), ' ~w~w ~w.', [W2, B2, X2]) ),
    ( nb_getval('$ms_gone', Go), Go \== [] -> ms_code_list(Go, GxT), ( Go = [_] -> Ws1 = 'is in no check any more: its program is one of these' ; Ws1 = 'are in no check any more: their programs are among these' ), ( Gs == [] -> Ws2 = '' ; atom_concat(' ', GxT, Y1), atomic_list_concat([Y1, ' ', Ws1, '.'], Ws2) ) ; Ws2 = '' ), atomic_list_concat([T1, T2, Ws2], M2), ms_value(gone, M2).
%% a program that the last version has right and the change has not, with what it is now
ms_lost(P, V) :- ms_revision, ms_fact(programs, Ps), member(P, Ps), P = p(Id, _, _, _), ms_now(Id, ok), \+ ms_at_end(Id, ok), ( ms_at_end(Id, V) -> true ; V = refused ).
ms_as_before(p(Id, _, _, _), V) :- ms_fact(faults, Fs), memberchk(f(Id, V), Fs).
ms_lost_words(Ps, T) :- length(Ps, N), ms_number(N, W0), ms_capital(W0, W), ms_fill('{v0}', V), format(atom(T), '~w that ~w had right', [W, V]).
%% no rule of this change writes one of them
ms_had_by(Ps, T) :- ( member(P, Ps), ms_written_now(P) -> T = '' ; T = ' by a form that no rule writes any more' ).
ms_written_now(p(_, L, _, A)) :- ms_fact(rules, Rs), member(R, Rs), sp_fires(R, L, A), !.

ms_subject('forms that the language says by others, written as those before the words are parsed').

ms_words(Repo, Places, S, V0A, VA, G, Rs, Kept, Was, Beside, Claims, Cost, Verdicts, Opts, Title, Body) :-
    ms_part('the values of the texts', ms_values(Repo, Places, G, Rs, Kept, Was, Cost, Verdicts, V0A-VA)), findall(N, member(N:_, Rs), RNs),
    ( member(title(Title), Opts) -> true ; ms_title(Title) ),
    ms_part('what the written file asks', ( ms_whole(S, Wh), ms_value(whole, Wh) )), ms_part('the row', ms_row(Places, S)), ms_part('the entry', ms_entry(Places, S, VA, G, RNs, Kept, Was)), ms_part('the rules'' items', ms_rules(Places, S, G, RNs, Kept, Was)),
    ms_part('the item of what is left', ms_left(Places, S, Was, Beside)), ms_part('the items that are done', ms_claimed(Places, S, VA, Claims)), ms_part('the names in the texts', ms_names_there(S, Places)),
    ( ms_revision -> ( ms_harm -> Hm = '{v0}''s `library/{mod}.pl` changed programs that the compiler had right. Written anew' ; Hm = 'The loop''s own pass, `library/{mod}.pl`, written anew' ), atom_concat(Hm, ', with each rule''s condition asked of {rv} first: {proved} programs and forms the same as they stand and as a rule writes them, in what another file sees and in what is refused too.{when} {files} in {g} GREEN, each{butred} RED over {v0}''s library; {nr} of {nr} broken copies caught.', HmT), ms_fill(HmT, M00)
    ; ms_fill('Each a sentence of the standard with its condition (library/{mod}.pl), asked of {rv} first: {proved} programs and forms the same as they stand and as a rule writes them, in what another file sees and in what is refused too.{when} {files} in {g} and {each_rule}, GREEN, each file{butred} RED over {v0}''s library; {nr} of {nr} broken copies caught.', M00) ),
    ms_fill(' {pool} {forms} {refusals}{gone} {review} {gates} {counters}{standing}{left}', M01), atom_concat(M00, M01, M0), ms_plain_ticks(M0, M1), ms_sentences(M1, M8), ms_trim(M8, M), ms_capital(M, M2), step_wrap(M2, '', '', 128, Body).
%% a commit's words have no code marks
ms_plain_ticks(A, B) :- atomic_list_concat(Ps, '`', A), atomic_list_concat(Ps, B).
ms_title(T) :- ms_revision, ms_harm, !, ( ms_door_new, \+ ms_fill('{when_short}', '') -> A = 'the rules of library({mod}) act {when_short}' ; A = 'library({mod}) is written anew' ), atom_concat(A, ', so {heldn} that {v0} {hdoes} {hare} {rv}''s again{more}; found, written and tested by the reasoning loop, no model asked', B), ms_fill(B, T0), ms_plain_ticks(T0, T).
ms_title(T) :- ms_revision, !, ms_fill('more forms that {lang} says by others are written as those before the words are parsed, so {newp} that {v0} {ndoes} {nare} {rv}''s now; found, written and tested by the reasoning loop, no model asked', T).
ms_title(T) :- ms_fill('forms that {lang} says by others are written as those before the words are parsed, so {programs} that {v0} {does} {mare} {rv}''s now; found, written and tested by the reasoning loop, no model asked', T).

ms_row(Places, S) :-
    (   memberchk(row(F, L, N), Places)
    ->  ms_subject(Sj), ms_value(subject, Sj),
        ( ms_revision -> ( ms_door_new, \+ ms_fill('{when_short}', '') -> Ra = 'the loop''s own pass (`library/{mod}.pl`), written anew: its {rules} act {when_short}; ' ; Ra = 'the loop''s own pass (`library/{mod}.pl`), written anew with {rules}; ' ), ( ms_harm -> Rb = '{heldn} that {v0} {hdoes} {hare} {rv}''s again{more}' ; Rb = '{newp} that {v0} {ndoes} {nare} {rv}''s now' ), atomic_list_concat([Ra, Rb, '; found, written and tested by the reasoning loop, no model asked'], Rc), ms_fill(Rc, R1), ms_fill('each of the {files}{butred} RED over {v0}''s library and as {rv} here; {nr} of {nr} broken copies caught; {gates_row}{standing_row}', R4)
        ; ms_fill('{subject} (`library/{mod}.pl`): {rules} of {lang}, each a sentence of the standard; {programs} that {v0} {does} {mare} {rv}''s now; found, written and tested by the reasoning loop, no model asked', R1), ms_fill('{a_rule} against {rv}, GREEN, each of their {files}{butred} RED over {v0}''s library; {nr} of {nr} broken copies caught; {gates_row}{standing_row}', R4) ),
        ms_fill('{va}', V), step_put(S, row(F, L, N), [V, R1, R4])
    ;   true ).

ms_entry(Places, S, VA, G, RNs, Kept, Was) :-
    (   memberchk(entry(F, P, D), Places)
    ->  (   ms_revision
        ->  Ea = '**{va}: THE REASONING LOOP''S OWN PASS, WRITTEN ANEW BY IT, NO MODEL ASKED** (github.com/saman-pasha/reasoning: `coding/repo/mend.pl` made the change, `coding/repo/mend_step.pl` this step, its notes too). It chose from the rules of `coding/repo/same_rules.pl` there, each a sentence of the standard with its conditions: those had been written by a language model before. ', ( ms_harm -> Eb = '{v0}''s `library/{mod}.pl` wrote some forms of a program''s words as others, in programs too that the compiler had right, and some of these came out wrong: of the programs that the loop was given now {heldn} are right without that pass, and {v0} {hdoes}. The pass was taken out of a copy, the rules were asked of {rv} again, and what stood the proof is in its place: {heldn} {hare} {rv}''s again{more}.{gone}' ; Eb = 'The loop was given {given_all} of a few lines, those among them that {v0}''s pass was made for. That pass was taken out of a copy, the rules were chosen again for all of them and asked of {rv}, and what stood the proof is in its place: {newp} that {v0} {ndoes} {nare} {rv}''s now, and what {v0} had right is right{still}.{gone}' ),
            atomic_list_concat([Ea, Eb, ' {files} in `{g}`, {each}{did}{hadnote}.{only}{when}'], Ec), ms_fill(Ec, E10), ms_sentences(E10, E1), ms_subject_of_revision(Sj)
        ;   ms_fill('**{va}: A CHANGE THAT THE REASONING LOOP FOUND, WROTE AND TESTED, NO MODEL ASKED** (github.com/saman-pasha/reasoning: `coding/repo/mend.pl` made the change, `coding/repo/mend_step.pl` this step, its notes too). It chose from the rules of `coding/repo/same_rules.pl` there, each a sentence of the standard with its conditions: those had been written by a language model before. The loop was given {given} of a few lines that {v0} refuses or builds wrong and {rv} takes; {mendedn} of them {mare} {rv}''s now, {kept}, {did}. The clauses that had these forms wrong are as they were. A form that the compiler has wrong is often one that the language itself says by another, which the compiler has right, so `library/{mod}.pl` writes the one as the other, over the words of the program''s own {lang} file, before `{own}` parses them (`{pre}pass/2`).{only}{when}', E1), ms_subject(Sj) ),
        findall(Ls, ( nth1(I, RNs, N), ms_says(N, Sy0), ms_code(Sy0, Sy), ms_item_files(Kept, N, G, FT), ms_example(Kept, Was, N, Ex), ms_more_asked(N, Mo), format(atom(A), '`~w`: ~w~w.~w~w', [N, Sy, Mo, Ex, FT]), format(atom(H), '~w. ', [I]), atom_length(H, HK), findall(' ', between(1, HK, _), Sp), atomic_list_concat(Sp, Hs), step_wrap(A, H, Hs, 125, Ls) ), Items), append(Items, ItemLines),
        ms_fill('**WHAT ANOTHER FILE SEES.** A program may be one file of several, so no rule changes a symbol that {rv}''s object has{sees}.{inside}{debugger}', E3),
        ms_held_words(Kept, G, Was, Eh), ms_fill('**PROOF.** {rv} was asked of the rules before the compiler was: {proved} programs and forms of them give the same answer and the same symbols as they stand and as a rule writes them, or are refused both ways, and none another. The checks of the step GREEN, and each of their {files}{butred} is RED over {v0}''s library. {copies} caught. {pool} {forms} {refusals} {review} {gates}{cost} {counters}{standing}', E40), ms_sentences(E40, E41), ms_trim(E41, E4),
        step_wrap(E1, '', '', 125, L1), step_wrap(E3, '', '', 125, L3), step_wrap(E4, '', '', 125, L4), ( Eh == [] -> Ls9 = [L1, ItemLines, L3, L4] ; append(Eh, HLines), Ls9 = [L1, HLines, ItemLines, L3, L4] ), step_put(S, entry(F, P, D), entry(VA, Sj, Ls9))
    ;   true ).
ms_subject_of_revision(T) :- ms_fill('{when_short}', W), ( ms_door_new, W \== '' -> ms_plain_ticks(W, W1), atom_concat('the loop''s own pass, written anew: its rules act ', W1, T) ; T = 'the loop''s own pass, written anew' ).
%% the files of a rule that has some in this step
ms_item_files(Kept, N, G, T) :- ( member(n(N, _, _), Kept) -> ms_files(Kept, N, G, F), format(atom(T), ' ~w.', [F]) ; T = '' ).
%% a rule that has a test more than its first form says which, in the written file's words; and one that has a test less, whose
%% it is
ms_more_asked(N0, T) :-
    ( atom_concat(N, '_first', N0) -> true ; N = N0 ), ( ms_fact(learnt, Ls), memberchk(N-As, Ls), As \== [] -> atomic_list_concat(As, ', ', A), format(atom(T1), ' (it asks more here, as without that it changes programs that it should not: ~w)', [A]) ; T1 = '' ),
    ( ms_fact(wider, Wd), memberchk(N-w(M, F/K, Bs), Wd) -> ms_fill('{rv}', RV), ( Bs == [] -> B = '' ; atomic_list_concat(Bs, ', ', B0), format(atom(B), ', with `~w` instead', [B0]) ), ( T1 == '' -> format(atom(B9), ': ~w has what it writes then as the same program too, wherever it was asked', [RV]) ; B9 = '' ), format(atom(T2), ' (the loop''s `~w` without its test `~w/~w`~w~w)', [M, F, K, B, B9]) ; T2 = '' ), atom_concat(T2, T1, T).
%% in a revision: what the last version had done to right programs, an example of each kind
ms_held_words(_, _, _, []) :- \+ ms_revision, !.
ms_held_words(Kept, G, Was, Ls) :- findall(L, ( member(K, [was_wrong, was_refused]), memberchk(n(K, _, _), Kept), ms_says(K, Sy), ms_files(Kept, K, G, FT), ms_example(Kept, Was, K, Ex), ms_capital(Sy, Sy1), format(atom(A), '~w.~w ~w.', [Sy1, Ex, FT]), step_wrap(A, '- ', '  ', 125, L) ), Ls).
%% a number's word after a full stop has a capital
ms_sentences(A, B) :- atomic_list_concat(Ps, '. ', A), Ps = [P|Qs], findall(X, ( member(Q, Qs), ( atomic_list_concat([W|_], ' ', Q), between(0, 12, K), ms_number(K, W) -> ms_capital(Q, X) ; X = Q ) ), Xs), atomic_list_concat([P|Xs], '. ', B).

%% the gates as they ended
ms_gate_words(Vs, GW) :-
    findall(T, ( member(v(gate(G), green, X), Vs), file_base_name(G, B0), atom_concat(B, '.sh', B0), ( X = N/S -> format(atom(T), 'the ~w gate whole (~w checks, ~w s in parts)', [B, N, S]) ; format(atom(T), 'the ~w gate (~w s)', [B, X]) ) ), Ts), ( Ts == [] -> GW = 'NO GATE RAN.', ms_value(gates_row, 'NO GATE RAN') ; atomic_list_concat(Ts, ', ', A), ms_capital(A, A1), format(atom(GW), '~w GREEN.', [A1]), format(atom(GR), '~w GREEN', [A]), ms_value(gates_row, GR) ).
ms_cost_words(cost(F, N, A, B), V0A, T) :- !, format(atom(T), ' THE COST: ~w s for the ~w words of `~w`, the longest of the C++ fixtures that read no library header, where ~w takes ~w s.', [B, N, F, V0A, A]).
ms_cost_words(_, _, '').
ms_counters(Places, T) :- findall(X, ( member(reason(_, _, P, _, _), Places), step_numbers(P, Ps), member(v(N, _), Ps), Ps = [t(H)|_], ( sub_atom(H, I, 1, 0, '(') -> sub_atom(H, 0, I, _, H1) ; H1 = H ), format(atom(X), '`~w/1` is ~w', [H1, N]) ), Xs), ( Xs == [] -> T = '' ; atomic_list_concat(Xs, ', ', A), format(atom(T), '~w, so what an older version kept is made again.', [A]) ).

%% an item for the whole and one for each rule, after the last item that names the place
ms_rules(Places, S, G, RNs, Kept, Was) :-
    (   memberchk(bullets(F, W0), Places)
    ->  W is max(80, min(W0, 128)), step_read(S, F, Ls0), ms_mod(Mod, _), ms_old_items(Ls0, Mod, Ls, Old, At), step_save(S, F, Ls), ms_value(subject, 'FORMS THAT THE LANGUAGE SAYS BY OTHERS ARE WRITTEN AS THOSE BEFORE THE WORDS ARE PARSED'),
        ( At > 0 -> End = At ; ms_fill('`{own}`', Wd), step_topic(Ls, Wd, _, End) -> true ; length(Ls, End) ),
        ms_fill('{subject} ({va}; `library/{mod}.pl`, `{pre}pass/2`, which `{own}` calls for the words of a {lang} program''s own file, no header''s): a form that the compiler has wrong is often one that the language says by another, which it has right. A rule is a sentence of the standard with its condition, a clause of `{pre}unit/7`, `{pre}inner/4` or `{pre}tail/3`, and the pass goes over the words again while one changes something, three times at most.{when} (`{pre}rule/2`.) A program that asks how a type or a function is spelled keeps every word (`{pre}spelled/1`). NO RULE MAY CHANGE WHAT ANOTHER FILE SEES, the symbols that {rv}''s object has{sees}. A TEXT THAT THE LANGUAGE REFUSES STAYS REFUSED{whole}.{inside}{debugger} The clauses that had the forms wrong are as they were: a form that no rule takes away is as in a compiler without the pass. The rules, an item each. ({va})', A1), step_wrap(A1, '- ', '  ', W, I0),
        findall(Is, ( ms_item_of_rules(RNs, Old, Ns, Tail0), Ns = [N|_], ms_says(N, Sy0), ms_code(Sy0, Sy), ms_upcase(Sy, SU), ms_code_list(Ns, NsA), ( Ns = [_] -> Wo = rule ; Wo = rules ), ms_fill('`library/{mod}.pl`', Lb), ms_fill('{va}', V),
            ( Tail0 == none -> Tail1 = none ; ms_tail_gone(Tail0, Tail1) ), ( Tail1 == none -> ms_item_files(Kept, N, G, FT), ms_example(Kept, Was, N, Ex), format(atom(B), '~w (~w ~w of ~w).~w~w (~w)', [SU, Wo, NsA, Lb, Ex, FT, V]) ; format(atom(B), '~w (~w ~w of ~w; ~w)~w', [SU, Wo, NsA, Lb, V, Tail1]) ), step_wrap(B, '- ', '  ', W, Is) ), Iss),
        ms_held_items(Kept, G, Was, W, His), append([[I0|Iss], His], New0), append(New0, New), step_put(S, after(F, End), New)
    ;   true ).
ms_held_items(_, _, _, _, []) :- \+ ms_revision, !.
ms_held_items(Kept, G, Was, W, Iss) :- findall(Is, ( member(K, [was_wrong, was_refused]), memberchk(n(K, _, _), Kept), ms_says(K, Sy), ms_upcase(Sy, SU), ms_files(Kept, K, G, FT), ms_example(Kept, Was, K, Ex), ms_fill('{va}', V), format(atom(B), '~w.~w ~w. (~w)', [SU, Ex, FT, V]), step_wrap(B, '- ', '  ', W, Is) ), Iss).
%% ... `g/ap1.cpp` to `ap25.cpp`. (V)': one of them that is in no check any more is named
ms_tail_gone(T0, T) :-
    ( nb_getval('$ms_gone', Go), findall(B, ( member(F, Go), file_base_name(F, B), atom_concat(D0, B, F), atom_codes(B, BCs), ms_stem(BCs, Cs), atom_codes(St, Cs), St \== '', atomic_list_concat(['`', D0, St], X), sub_atom(T0, _, _, _, X) ), Bs), Bs \== [], findall(I, sub_atom(T0, I, 3, _, '. ('), Is), Is \== [] -> last(Is, I1), sub_atom(T0, 0, I1, _, H), sub_atom(T0, I1, _, 0, R), ms_code_list(Bs, BT), ( Bs = [_] -> V = is ; V = are ), format(atom(T), '~w, of which ~w ~w in no check any more~w', [H, BT, V, R]) ; T = T0 ).
ms_stem([C|Cs], [C|Ds]) :- \+ ( C >= 0'0, C =< 0'9 ), !, ms_stem(Cs, Ds).
ms_stem(_, []).
%% the rules by the name each was first written with: Ns the ones of a name here, Tail what the old item of it says behind the rule
ms_item_of_rules(RNs, Old, Ns, Tail) :-
    findall(B, ( member(N, RNs), ms_base(N, B) ), Bs0), ms_uniq(Bs0, [], Bs), member(B, Bs), findall(N, ( member(N, RNs), ms_base(N, B) ), Ns), ( memberchk(B-T, Old) -> Tail = T ; Tail = none ).
%% the items that an earlier step of the loop's wrote of its pass go out, for new ones in their place: Old [Rule-Tail, ...], At
%% the line before the first of them, 0 where there is none
ms_old_items(Ls0, _, Ls0, [], 0) :- \+ ms_revision, !.
ms_old_items(Ls0, Mod, Ls, Old, At) :-
    length(Ls0, N), ms_items(Ls0, 1, N, Is), format(atom(Q1), '`library/~w.pl`, `~w_pass/2`', [Mod, Mod]), format(atom(Q2), ' of `library/~w.pl`', [Mod]),
    findall(o(I, E, R-Tl), ( member(i(I, E, T0), Is), ms_plain(T0, T), ( sub_atom(T, _, _, _, Q1) -> R = whole, Tl = '' ; ms_old_rule(T, Q2, R, Tl) ) ), Os),
    ( Os = [o(I1, _, _)|_] -> At is I1 - 1 ; At = 0 ), findall(R-Tl, ( member(o(_, _, R-Tl), Os), R \== whole ), Old), findall(L, ( nth1(K, Ls0, L), \+ ( member(o(I, E, _), Os), K >= I, K =< E ) ), Ls).
%% `... (rule `tag` of `library/x.pl`). `struct ...'
ms_old_rule(T, Q2, B, Tail) :-
    sub_atom(T, P, K, _, Q2), sub_atom(T, 0, P, _, H), ( sub_atom(H, P1, 8, _, '(rules `') ; sub_atom(H, P1, 7, _, '(rule `') ), \+ ( sub_atom(H, P2, _, _, '(rule'), P2 > P1 ), !, sub_atom(H, P1, _, 0, H1), atomic_list_concat([_, R|_], '`', H1), ms_base(R, B),
    P3 is P + K, sub_atom(T, P3, _, 0, T1), sub_atom(T1, P4, 1, _, ')'), !, P5 is P4 + 1, sub_atom(T1, P5, _, 0, Tail).

%% what is still wrong, by the program, in what this version makes of it, and the last one where that is something else; of the long
%% ones the number. One that an item of the file shows already is not said again
ms_left(Places, S, Was, Beside-Shown) :-
    ms_fact(mended, Ids), ms_fact(faults, Fts), ms_fact(programs, Ps), ms_fill('{v0}', V0A), ms_fill('{va}', VA),
    ( memberchk(leaves(F, P0-P1), Places) -> step_read(S, F, Ls), atomic_list_concat(Ls, '\n', FA0), ms_plain(FA0, FA) ; F = none, FA = '' ),
    findall(C-W/O, ( ( member(f(Id, _), Fts), \+ memberchk(Id, Ids), \+ ( ms_revision, ms_now(Id, ok) ), member(P, Ps) ; member(b(P, _), Beside) ), P = p(Id, _, _, A9), memberchk(now(Id, W), Was), \+ W = says(X, X), ( memberchk(w(Id, W0), Was), W0 \== W -> O = W0 ; O = same ), ( ms_shown(P, 800, C), C \== none -> true ; C = long(A9) ), \+ ( atom(C), sub_atom(FA, _, _, _, C) ) ), CWs0), ms_firsts(CWs0, [], CWs),
    ms_kinds(CWs, Kds, NMo), findall(T, ( member(k(C, W/O, N), Kds), ms_told_now(W, TW), ( O == same -> TO = '' ; O = says(Y9, Y9) -> format(atom(TO), ' (~w had it right)', [V0A]) ; ms_told_now(O, TO0), format(atom(TO), ' (in ~w it ~w)', [V0A, TO0]) ), ( N =:= 1 -> NT = '' ; format(atom(NT), ' (one of ~w such)', [N]) ), format(atom(T), '`~w` ~w~w~w', [C, TW, TO, NT]) ), Ts1),
    findall(T, ( member(P, Shown), P = p(Id, _, _, _), ms_shown(P, 800, C), C \== none, memberchk(w(Id, W), Was), ms_told_now(W, TW), format(atom(T), '`~w`, which ~w refused, ~w, by a fault that the compiler has in the form that the rules write', [C, V0A, TW]) ), Ts2),
    %% what the last version had right and this one has not
    findall(T, ( ms_lost(P, V), ms_shown(P, 800, C), C \== none, ms_had_by([P], By), ( ms_as_before(P, V) -> Ag = ' again', Wi = '' ; Ag = '', format(atom(Wi), ', where it is ~w without the loop''s pass', [An]), P = p(Id, _, _, _), ( memberchk(f(Id, refused), Fts) -> An = refused ; An = 'built wrong' ) ), ( V == refused -> TW = 'is refused' ; TW = 'is built wrong with no word' ), format(atom(T), '`~w`, which ~w had right~w, ~w~w~w', [C, V0A, By, TW, Ag, Wi]) ), Ts3),
    append([Ts1, Ts2, Ts3], Ts0), findall(x, ( ms_lost(P, _), ms_shown(P, 800, none) ), Xs), length(Xs, NX0), NX is NX0 + NMo,
    ( NX =:= 0 -> Ts = Ts0 ; ms_number(NX, NXw), atom_concat(NXw, ' more', XW), append(Ts0, [XW], Ts) ),
    (   F \== none, Ts \== [], step_dotted_last(Ls, P0, V0A, I)
    ->  ( memberchk(bullets(F, W0), Places) -> true ; W0 = 100 ), Wd is max(80, min(W0, 128)), step_item_end(Ls, I, End), atomic_list_concat(Ts, '; ', TA), ms_fill('{rv}', RV), format(atom(A), '~w~w ~w, each against ~w and each so in ~w too where nothing else is said: ~w. (~w)', [P0, VA, P1, RV, V0A, TA, VA]), step_wrap(A, '- ', '  ', Wd, New), step_put(S, after(F, End), New)
    ;   true ).
%% a text once, with the first words that it has
ms_firsts([], _, []).
ms_firsts([C-W|Xs], Seen, R) :- ( memberchk(C, Seen) -> R = R1 ; R = [C-W|R1] ), ms_firsts(Xs, [C|Seen], R1).
%% of many programs the shortest of each kind: refusals are one kind where the message is the same but for its names and numbers,
%% the kinds with the most programs first, twenty-four at most; of those that are built wrong the twelve shortest. More: how
%% many are in no kind that is told, the long ones among them
ms_kinds(CWs, Ks, More) :-
    findall(S-(K-(C-(W/O))), ( member(C-(W/O), CWs), atom(C), ( W = refused(M) -> review_plain(M, S0), S = r(S0) ; S = wrong ), atom_length(C, K) ), SKs0), msort(SKs0, SKs), findall(S, member(S-_, SKs), Ss0), ms_uniq(Ss0, [], Ss),
    findall(Neg-k(C, W, N), ( member(S, Ss), S = r(_), findall(X, member(S-X, SKs), Xs), length(Xs, N), Xs = [_-(C-W)|_], Neg is -N ), Rs0), keysort(Rs0, Rs1), ms_first(24, Rs1, Rs2), findall(k(C, W, 1), member(wrong-(_-(C-W)), SKs), Ws0), ms_first(12, Ws0, Ws),
    findall(K, member(_-K, Rs2), Rs), append(Ws, Rs, Ks), length(CWs, NA), findall(N, member(k(_, _, N), Ks), Ns), sum_list(Ns, NT), More is NA - NT.
ms_first(N, Xs, Ys) :- ( length(Ys0, N), append(Ys0, _, Xs) -> Ys = Ys0 ; Ys = Xs ).
step_dotted_last(Ls, P0, V0A, I) :- atomic_list_concat(['- ', P0, V0A], X), findall(J, ( nth1(J, Ls, L), sub_atom(L, 0, _, _, X) ), Js), last(Js, I).

%% an item of what is left whose code is right now says so after the code; the items stand where they stood, as the new ones
%% are behind them
ms_claimed(Places, S, VA, Claims) :-
    (   memberchk(leaves(F, _), Places), Claims \== [] -> step_read(S, F, Ls0), ms_claims_put(Claims, VA, Ls0, Ls), step_save(S, F, Ls), length(Claims, NC), ms_n(NC, 'piece of code', 'pieces of code', NCw), ms_note('~w in ~w''s items of what is left marked done: ~w', [NCw, F, Claims]) ; true ).
ms_claims_put([], _, Ls, Ls).
ms_claims_put([I-C|Cs], VA, Ls0, Ls) :-
    ms_item_of(Ls0, I, C, VA, I1), step_item_end(Ls0, I1, E), K is I1 - 1, length(P, K), append(P, R0, Ls0), N is E - K, length(Is, N), append(Is, R, R0), atomic_list_concat(Is, '\n', T), atomic_list_concat(Ps, '`', T), findall(W, ( member(X0, Is), atom_length(X0, W) ), Ws), max_list(Ws, Wd),
    (   append(A, [X|B], Ps), length(A, NA), NA mod 2 =:= 1, ms_plain(X, C) -> ( B = [Y|B1] -> true ; Y = '', B1 = [] ), atomic_list_concat([' (done, ', VA, ')', Y], Y1), append(A, [X, Y1|B1], Ps1), atomic_list_concat(Ps1, '`', T1), atomic_list_concat(Js0, '\n', T1), findall(J, ( member(J0, Js0), ms_broken(J0, Wd, Jx), member(J, Jx) ), Js), append(P, Js, L1), append(L1, R, Ls1)
    ;   Ls1 = Ls0 ),
    ms_claims_put(Cs, VA, Ls1, Ls).
%% the item that has the code and no mark behind it, from the line where it was on, or before it: what the step wrote and what it
%% took out has moved it. The items of the pass's rules show programs too
ms_item_of(Ls, I0, C, VA, I) :- ( nth1(I, Ls, L), I >= I0 ; nth1(I, Ls, L), I < I0 ), sub_atom(L, 0, 2, _, '- '), step_item_end(Ls, I, E), findall(X, ( between(I, E, K), nth1(K, Ls, X) ), Xs), atomic_list_concat(Xs, '\n', T), ms_plain(T, T1), format(atom(Q), '`~w`', [C]), format(atom(Q2), '`~w` (done, ~w)', [C, VA]), sub_atom(T1, _, _, _, Q), \+ sub_atom(T1, _, _, _, Q2), ms_mod(Mod, _), format(atom(Qm), '`library/~w.pl`', [Mod]), \+ sub_atom(T1, _, _, _, Qm), !.
%% a line that has become longer than the item's others goes on in the next
ms_broken(L, W, Ls) :- atom_length(L, N), ( N =< W -> Ls = [L] ; findall(B, ( sub_atom(L, B, 1, _, ' '), B =< W, B > 2 ), Bs), Bs \== [] -> last(Bs, B), sub_atom(L, 0, B, _, L1), B1 is B + 1, sub_atom(L, B1, _, 0, L2), Ls = [L1, L3], atom_concat('  ', L2, L3) ; Ls = [L] ).

%% the written file's predicates
ms_written(S, Hs) :-
    ms_fact(place, plan(_, _, F0, _, _, _, _, _)), ms_fact(base, Base), mend_dir(F0, D0), atom_concat(Base, Rel, D0), ms_mod(Mod, _), format(atom(F), '~w~w/~w.pl', [S, Rel, Mod]), open(F, read, St), mend_terms(St, Ts), close(St),
    findall(N/A, ( member(T, Ts), ( T = (H :- _) -> true ; H = T ), callable(H), functor(H, N, A) ), Hs0), sort(Hs0, Hs).
%% ... and what those of them ask that keep a text refused
ms_whole(S, T) :-
    ms_written(S, Hs), ms_mod(_, Pre), findall(X, ( member(N/A-X, [objects/2-'a class has its objects behind it, up to a `;`', torn/1-'no class has one name for an object and a function', lost_path/1-'each path to the name it changes names something']), atom_concat(Pre, N, PN), memberchk(PN/A, Hs) ), Xs),
    ( Xs == [] -> T = '' ; atomic_list_concat(Xs, ', ', A1), atom_concat(': a rule asks that ', A1, T) ).
%% a name of the written file's that a text of this step gives is a predicate there: the lines that it has put into the file
ms_names_there(S, Places) :-
    ms_mod(_, Pre), ms_written(S, Hs),
    findall(X, ( member(P, Places), ( P = entry(Fi, _, _) ; P = bullets(Fi, _) ), step_git(S, 'diff -U0 HEAD -- ''~w''', [Fi], Ls), member(L, Ls), sub_atom(L, 0, 1, _, '+'), atomic_list_concat(Qs, '`', L), member(Q, Qs), atom_concat(Pre, _, Q), \+ sub_atom(Q, _, _, _, ' '), sub_atom(Q, _, _, _, '/'), atomic_list_concat([N, AA|_], '/', Q), atom_number(AA, A), \+ memberchk(N/A, Hs), X = N/A ), Xs0), sort(Xs0, Xs),
    ( Xs == [] -> true ; ms_stop('the texts name what is not there: ~w', [Xs]) ).

ms_place_file(P, F) :- ( P = raise(F, _, _) ; P = reason(F, _, _, _, _) ; P = row(F, _, _) ; P = entry(F, _, _) ; P = checks(F, _, _, _) ; P = bullets(F, _) ).

%% ---- the commit --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

%% what the change, the places, the lists and the programs are, and nothing that a run has left in the tree
ms_commit(Repo, S, W, VA, G, Kept, Title, Body, Tail, Do, Commit) :-
    step_form(Repo, 5, form(_, _, Places, _)), nb_getval('$ms_lists', Li), findall(F, ( member(F, Li) ; member(P, Places), ( ms_place_file(P, F) ; P = leaves(F, _) ) ; member(n(_, F0, _), Kept), format(atom(F), '~w/~w', [G, F0]) ), Mine0), sort(Mine0, Mine), findall(Q, ( member(F, Mine), format(atom(Q), '''~w''', [F]) ), Qs), atomic_list_concat(Qs, ' ', QA), step_git(S, 'add -- ~w', [QA], _),
    step_git(S, 'status --porcelain', [], St), findall(F, ( member(L, St), sub_atom(L, 1, 1, _, X), X \== ' ', sub_atom(L, 3, _, 0, F) ), Str), ( Str == [] -> true ; ms_note('left in the tree by a run, in no commit: ~w', [Str]) ),
    step_git(S, 'diff --cached --name-status', [], Ns), findall(F, ( member(N, Ns), atomic_list_concat([_, F], '\t', N) ), Fs), findall(F, ( member(N, Ns), atomic_list_concat(['A', F], '\t', N) ), New),
    %% a new file has an extension that the repository knows; every place of a step is in the commit
    step_git(S, 'ls-tree -r --name-only HEAD', [], Olds), findall(F, ( member(F, New), file_name_extension(_, X, F), \+ ( member(O, Olds), file_name_extension(_, X, O) ) ), Odd), ( Odd == [] -> true ; ms_stop('files of a kind that the repository has not: ~w', [Odd]) ),
    findall(F, ( member(P, Places), ms_place_file(P, F), \+ memberchk(F, Fs) ), Un), ( Un == [] -> true ; ms_stop('the step has not changed ~w', [Un]) ),
    append([[], Body, Tail], Bs0), ( Bs0 = [''|_] -> Bs = Bs0 ; Bs = [''|Bs0] ), format(atom(T1), '~w: ~w', [VA, Title]), atomic_list_concat([T1|Bs], '\n', MA), atom_codes(MA, MCs), format(atom(MF), '~w/message.txt', [W]), write_file_from_codes(MF, MCs),
    step_git(Repo, 'log -1 --format=%an%n%ae', [], [An, Ae|_]), review_sh('cd ''~w'' && git -c user.name=''~w'' -c user.email=''~w'' commit -q -F ''~w'' && git rev-parse HEAD', [S, An, Ae, MF], 60000, O, E), ( E =:= 0 -> true ; ms_stop('the commit fails: ~w', [O]) ), atom_concat(Commit, '\n', O),
    %% ... and with it the files that git ignores, as a build made them in the clone; one that is newer in the checkout stays
    (   Do == true -> review_sh('cd ''~w'' && git fetch -q ''~w'' HEAD && git merge -q --ff-only FETCH_HEAD && cd ''~w'' && git ls-files -z -o -i --exclude-standard | tar cf - --null -T - | (cd ''~w'' && tar xf - --keep-newer-files)', [Repo, S, S, Repo], 120000, O2, E2), ( E2 =:= 0 -> mend_say('~w is the repository''s last commit', [Commit]) ; ms_stop('the checkout does not take it: ~w', [O2]) )
    ;   true ).
