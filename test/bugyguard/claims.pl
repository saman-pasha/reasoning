%% test/bugyguard/claims.pl -- what the documents and the tests claim is what
%% the recorded files, the semantic review and a changed tool show.
%%
%%     cocolog -s test/bugyguard/claims.pl      from this repository's root
%%
%% No model is asked. Everything is written under one scratch directory.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/semantic_review.pl').
:- use_module('coding/languages.pl').
:- use_module('coding/programs/calculator.pl').
:- use_module('coding/programs/shapes.pl').
:- use_module('coding/programs/texts.pl').
:- use_module('coding/programs/lists.pl').
:- use_module(library(json)).
:- use_module(library(text)).
:- use_module(library(process)).
:- use_module(library(stream)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']),
           unsetenv(V)),
    cm_scratch(Root),
    forall(member(S, [cm_oracle_repo, cm_oracle_prompt, cm_suite_sees,
                      cm_suite_constants, cm_untested, cm_bank_record,
                      cm_level_scores, cm_fair, cm_goal_a, cm_counts,
                      cm_open, cm_evidence, cm_run_dirs, cm_case_count, cm_names]),
           cm_section(S, Root)),
    cm_join(['rm -rf ''', Root, ''''], Rm), shell(Rm, _, _),
    checks_done.

%% A name of an earlier process that was killed can be taken: the next one is tried.
cm_scratch(Dir) :- between(1, 100, _), catch(scratch(Dir), _, fail), !.

%% A section that stops before its end is a red check with its name.
cm_section(S, Root) :-
    cm_join([Root, '/', S], Dir), make_directory(Dir),
    (   catch(call(S, Dir), E, true)
    ->  ( var(E) -> true ; print_message(error, E), check(S, raised, ended) )
    ;   check(S, failed, ended)
    ).

%% ---- help -------------------------------------------------------------

cm_join(Parts, A) :- atomic_list_concat(Parts, A).

cm_get(J, K, V) :- ( J = json(L), is_list(L), memberchk(K-V0, L) -> V = V0 ; V = none ).

cm_path(J, [], J) :- !.
cm_path(J, [K|Ks], V) :- cm_get(J, K, J1), cm_path(J1, Ks, V).

cm_text(File, Text) :- read_file_to_codes(File, Cs), atom_codes(Text, Cs).
cm_json(File, J) :- cm_text(File, T), json_parse(T, J).

cm_says(Text, Needle, YN) :- yes_no(sub_atom(Text, _, _, _, Needle), YN).

%% double(n) as a supplied sheet, no model asked; Formula may be wrong.
cm_sheet(Formula, Two, Minus3, Sheet) :-
    format(atom(T), '{"functions":[{"name":"double","params":[{"name":"n","type":"int","min":-1000,"max":1000}],"result":"int","computation":{"kind":"formula","value":"~w"},"examples":[{"args":[2],"value":~w},{"args":[-3],"value":~w}]}]}',
           [Formula, Two, Minus3]),
    json_parse(T, Sheet).

%% A repository with a test suite of its own, for add/2, and a second check
%% that calls double/1, which is not there yet.
cm_repo(Repo) :-
    cm_join(['mkdir -p ''', Repo, '/tests'' ''', Repo, '/pkg'''], Mk), shell(Mk, _, 0),
    cm_join([Repo, '/calc.py'], F1), fixture(F1, ['def add(a, b):', '    return a + b']),
    cm_join([Repo, '/tests/test_calc.py'], F2),
    fixture(F2, ['import unittest', 'from calc import add', '', 'class T(unittest.TestCase):',
                 '    def test_add(self):', '        self.assertEqual(add(2, 3), 5)']),
    cm_join([Repo, '/check_double.py'], F3),
    fixture(F3, ['import sys', 'sys.path[:0] = ["pkg", "."]',
                 'from double import double', 'sys.exit(0 if double(2) == 4 else 1)']),
    cm_join(['cd ''', Repo, ''' && git init -q && git add . && git -c user.name=t -c user.email=t@localhost -c commit.gpgsign=false commit -q -m initial'], C),
    shell(C, _, 0).

cm_task(Repo, Out, Sheet, More, Pass) :-
    append([id-'CM', objective-'Add double', repo-Repo,
            prompt-'double(n: int) -> int: twice n.', name-double, method-plan,
            repairs-0, targets-[python], sheets-Sheet,
            paths-json([python-'double.py'])], More, Spec),
    workflow_repo_task_run(json(Spec), [out(Out), history_file(off), cache(off)], R),
    R = wp_report(Pass, _, _, _, _, _).

cm_semantic(Out, Status, Oracle, Execution, Risks) :-
    workflow_semantic_review_run(Out, [probe_limit(4)], R), R = wp_report(_, Q, _, _, _, _),
    cm_get(Q, status, Status), cm_get(Q, independent_oracle, Oracle),
    cm_get(Q, independent_execution, Execution), cm_get(Q, unresolved_risks, Risks).

cm_risk(Risks, Part, YN) :-
    yes_no(( is_list(Risks), member(X, Risks), sub_atom(X, _, _, _, Part) ), YN).

%% ---- an external gate is an oracle only where it tests the change -------

cm_oracle_repo(Root) :-
    section('a repository gate is an oracle only where it tests the change'),
    cm_join([Root, '/repo'], Repo), cm_repo(Repo),
    Suite = 'python3 -B -m unittest discover -s tests -q 2>/dev/null',
    % the sheet says n * 3; the repository's suite never calls double
    cm_sheet('n * 3', 6, -9, Wrong), cm_join([Root, '/blind'], Out1),
    cm_task(Repo, Out1, Wrong, [test_cmd-Suite], Pass1),
    cm_semantic(Out1, Status1, Oracle1, Exec1, Risks1),
    cm_risk(Risks1, 'passes without the change too', Said1),
    check('a wrong function that the repository''s tests never call is not externally verified',
          Pass1-Status1-Oracle1-Exec1-Said1,
          true-not_verified-(@(false))-(@(true))-yes),
    % the same repository, and a gate of which one check calls double
    cm_sheet('n * 2', 4, -6, Right), cm_join([Root, '/sees'], Out2),
    cm_task(Repo, Out2, Right,
            [test_cmd-Suite, acceptance-['python3 -B check_double.py']], Pass2),
    cm_semantic(Out2, Status2, Oracle2, Exec2, Risks2),
    cm_risk(Risks2, 'without the change', Said2),
    check('a gate with one check that calls the function is still an oracle',
          Pass2-Status2-Oracle2-Exec2-Said2,
          true-externally_verified-(@(true))-(@(true))-no),
    % a workspace below the root, with nothing in it but the change, and checks
    % that use files above it
    cm_join(['cd .. && ', Suite], Suite3),
    findall(Name-Pass3-Status3-Oracle3,
            ( member(Name-Cmd3, [below_sees-'cd .. && python3 -B check_double.py', below_blind-Suite3]),
              cm_join([Root, '/', Name], Out3),
              cm_task(Repo, Out3, Right, [write_dir-pkg, test_cmd-Cmd3], Pass3),
              cm_semantic(Out3, Status3, Oracle3, _, _) ), Got3),
    check('and both answers are right for a workspace below the root, with a check that leaves it',
          Got3, [below_sees-true-externally_verified-(@(true)), below_blind-true-not_verified-(@(false))]),
    % a batch's patch is one of the whole repository, and its tests run in pkg,
    % which only the change makes
    cm_join([Root, '/below_sees'], Run4), cm_join([Root, '/batch'], Out4),
    workflow_patch_batch_run(json([runs-[Run4], repo-Repo, dry_run- @(true), test_cmd-Suite3]),
                             [out(Out4), history_file(off)], R4),
    R4 = wp_report(Pass4, _, _, _, _, _), cm_semantic(Out4, Status4, Oracle4, _, Risks4),
    cm_risk(Risks4, 'passes without the change too', Said4),
    check('and for a batch, whose tests run in a directory that the change makes',
          Pass4-Status4-Oracle4-Said4, true-not_verified-(@(false))-yes),
    tmp_file(bugyguard_gate, Tmp5),              % coco_bugyguard_gate_PID_N
    atomic_list_concat(Parts5, '_', Tmp5), append(Parts5a, [_], Parts5),
    atomic_list_concat(Parts5a, '_', Mine5),
    cm_join(['git -C ''', Repo, ''' status --porcelain; ls -d ''', Mine5, '''_* 2>/dev/null; cat ''',
             Out2, '/work/repo/double.py'' >/dev/null && echo kept'], C5),
    shell(C5, Left5, _),
    check('the question leaves the repository and the run''s workspace as they were, and no copy',
          Left5, kept).

cm_oracle_prompt(Root) :-
    section('the same for a run with no repository'),
    cm_sheet('n * 2', 4, -6, Sheet),
    Calls = 'python3 -B -c "import double; assert double.double(2) == 4"',
    cm_join(['cd ''', Root, '/ws-whole'' && ', Calls], Whole),
    cm_join(['ls ../ws-blind >/dev/null && ', Calls], Outside),
    forall(member(Name-Cmd, [blind-true, sees-Calls, beside-Calls, whole-Whole, outside-Outside]),
           ( cm_join([Root, '/', Name], Out), cm_join([Root, '/ws-', Name], Ws),
             ( Name == beside -> More = [] ; More = [write_dir(Ws)] ),
             workflow_prompt_run('double(n: int) -> int: twice n.',
                 [out(Out), sheets(Sheet), name(double), targets([python]), repairs(0),
                  history_file(off), cache(off), test_cmd(Cmd)|More], _) )),
    cm_join([Root, '/blind'], Out1), cm_semantic(Out1, Status1, Oracle1, _, Risks1),
    cm_risk(Risks1, 'passes without the change too', Said1),
    check('a command that passes without the change too is no better than no command',
          Status1-Oracle1-Said1, consistent_only-(@(false))-yes),
    cm_join([Root, '/sees'], Out2), cm_semantic(Out2, Status2, Oracle2, _, Risks2),
    check('a command that calls the function is an oracle',
          Status2-Oracle2-Risks2, adversarially_reviewed-(@(true))-[]),
    cm_join([Root, '/beside'], Out3), cm_semantic(Out3, Status3, Oracle3, _, _),
    check('so it is where the run has no workspace and the test runs beside its artifacts',
          Status3-Oracle3, adversarially_reviewed-(@(true))),
    % in the copy the first would test the workspace itself, and the second
    % finds no file of the workspace's neighbour
    findall(Name-Status5-Oracle5-Said5,
            ( member(Name, [whole, outside]), cm_join([Root, '/', Name], Out5),
              cm_semantic(Out5, Status5, Oracle5, _, Risks5),
              cm_risk(Risks5, 'could not be run without the change', Said5) ), Got5),
    check('a command that a copy cannot answer is not known to be one',
          Got5, [whole-consistent_only-(@(false))-yes, outside-consistent_only-(@(false))-yes]),
    % what the run says of itself: that a command passed, and no more
    cm_join([Out2, '/report.json'], F4), cm_json(F4, J4),
    cm_path(J4, [quality, verification, external_test_pass], Ext4),
    cm_path(J4, [quality, verification, independently_verified], Ind4),
    workflow_review_run(Out2, [], R4), R4 = wp_report(Acc4, _, _, _, _, _),
    check('a run''s own report says that the command passed, and not that the result is verified',
          Ext4-Ind4-Acc4, (@(true))-(@(false))-true).

%% ---- the workflow suite sees a changed tool ------------------------------

%% A child process loads test/workflow.pl over a tool that is changed while it
%% is loaded, and runs four of the suite's sections. A row: the change, in
%% words, and the check of the suite that has to see it.
cm_change(sum, 'the manifest hashes with SHA-1',
          'manifest list rows sorted with hashes').
cm_change(size, 'verify of a manifest does not read the sums',
          'manifest detects a change that keeps the size').
cm_change(ledger, 'the ledger stores every claim as verified',
          'knowledge ledger persists verified and rejected rows').
cm_change(faults, 'a refused repair is stored with no faults',
          'rejected repo repair reports faults').
cm_change(guards, 'patch apply has its guards off by default',
          'patch apply by default: the review gate is on, and a change whose test fails is taken back').
cm_change(task_guards, 'a repository task has its guards off by default',
          'repository task by default: the review gate is on, and a change whose test fails is taken back').

cm_suite_sees(Root) :-
    section('the workflow suite sees a changed tool'),
    cm_join([Root, '/as_it_is.pl'], F0), cm_join([Root, '/changed.pl'], F1),
    cm_child_lines(Ls0), fixture(F0, Ls0),
    cm_change_lines(Cs1), append(Cs1, Ls0, Ls1), fixture(F1, Ls1),
    cocolog(Bin),
    findall(Run, ( member(F, [F0, F1]),
                   cm_join(['TMPDIR=''', Root, ''' ''', Bin, ''' -s ''', F, ''' > ''', F, '.log'' 2>&1 &'], Run) ),
            Runs),
    append(Runs, [wait], Runs1), atomic_list_concat(Runs1, ' ', Cmd), shell(Cmd, _, _),
    cm_join([F0, '.log'], G0), cm_text(G0, T0), cm_join([F1, '.log'], G1), cm_text(G1, T1),
    cm_fails(T0, Fails0), cm_says(T0, 'ok   the section after it runs', After0),
    check('a section that stops is a red check with its name, and the one after it runs',
          Fails0-After0, [cm_stops_early]-yes),
    cm_fails(T1, Fails1),
    forall(cm_change(Id, What, Label),
           ( cm_join(['CHANGED ', Id, '\n'], Made),
             (   \+ sub_atom(T1, _, _, _, Made) -> Got = 'the tool has no place for this change any more'
             ;   memberchk(Label, Fails1) -> Got = seen
             ;   Got = 'that check stays green'
             ),
             cm_join(['the suite sees it where ', What], L), check(L, Got, seen) )).

%% the labels of a log's FAIL lines
cm_fails(Text, Labels) :-
    atomic_list_concat(Lines, '\n', Text),
    findall(L, ( member(X, Lines), atom_concat('FAIL ', L, X) ), Labels).

%% The suite's own main/0 over four of its sections and two sections of this file.
cm_child_lines([
    'term_expansion((main :- forall(member(S, L), G), R), (main :- forall(member(S, L1), G), R)) :-',
    '    is_list(L), memberchk(btree_workflow, L),',
    '    findall(X, ( member(X, L), memberchk(X, [artifact_manifest, apply_defaults, repo_repair, knowledge_loop_tests]) ), L0),',
    '    append(L0, [cm_stops_early, cm_runs_after], L1).',
    ':- use_module(''test/workflow.pl'').',
    'cm_stops_early :- fail.',
    'cm_runs_after :- check(''the section after it runs'', yes, yes).']).

cm_change_lines([
    'goal_expansion(wp_file_sha256(F, H), sha_file(sha1, F, H)) :- cm_manifest, cm_made(sum).',
    'goal_expansion(wp_json_get(R, sha256, D, V), wp_json_get(R, cm_no_sum, D, V)) :- cm_manifest, cm_made(size).',
    'goal_expansion(X = json(L), X = json(L1)) :- cm_put(L, request_kind, status, verified, L1), cm_made(ledger).',
    'goal_expansion(kn_ledger_has(F, R, C, S), kn_ledger_has(F, R, C, verified)) :- var(S).',
    'goal_expansion(X = json(L), X = json(L1)) :- cm_put(L, attempt, faults, [], L1), cm_made(faults).',
    'goal_expansion(pa_spec_bool(S, K, true, B), pa_spec_bool(S, K, false, B)) :- cm_guard(K), cm_made(guards).',
    'goal_expansion(rt_spec_bool(S, K, true, B), rt_spec_bool(S, K, false, B)) :- cm_guard(K), cm_made(task_guards).',
    'goal_expansion(rt_spec_guard(S, K, B), rt_spec_bool(S, K, false, B)) :- cm_guard(K), cm_made(task_guards).',
    'cm_made(Id) :- format("CHANGED ~w~n", [Id]).',
    'cm_manifest :- prolog_load_context(source, F), atom_concat(_, ''/workflow/manifest.pl'', F).',
    'cm_guard(K) :- atom(K), memberchk(K, [review_gate, rollback_on_failure]).',
    '%% a JSON row that has the key Mark, with V for its key K',
    'cm_put(L, Mark, K, V, L1) :-',
    '    is_list(L), memberchk(Mark-_, L), append(A, [K0-V0|B], L), K0 == K, !,',
    '    V0 \\== V, append(A, [K-V|B], L1).']).

cm_suite_constants(_) :-
    section('the workflow suite compares values of the run'),
    open('test/workflow.pl', read, S),
    findall(L, cm_constant_check(S, L), Labels), close(S),
    check('no check of the suite compares a constant with itself', Labels, []).

%% A check of two equal constants in a clause's own conjunction. In a branch of
%% an if-then-else it says which branch ran.
cm_constant_check(S, L) :-
    repeat, read_term(S, T, []),
    (   T == end_of_file -> !, fail
    ;   T = (_ :- B), cm_goal(B, check(L, G, W)), ground(G-W), G == W
    ).

cm_goal(B, G) :- nonvar(B), ( B = (A, C) -> ( cm_goal(A, G) ; cm_goal(C, G) ) ; G = B ).

%% ---- the modules that no test reaches ------------------------------------

cm_untested(_) :-
    section('a module with no test stands in the README'),
    shell('ls coding/workflow/*.pl test/*.pl test/bugyguard/*.pl coding/test.pl coding/repo/test.pl', Ls, _),
    atomic_list_concat(Files, '\n', Ls),
    findall(M, ( member(F, Files), cm_module(F, M) ), Ms),
    findall(M, ( member(F, Files), \+ cm_module(F, _), F \== 'test/bugyguard/claims.pl',
                 cm_names(F, Ns), member(M, Ns) ), Named0),
    sort(Named0, Named), cm_reach(Named, Named, Reached),
    cm_text('coding/workflow/README.md', Readme),
    cm_between(Readme, '### Modules with no test', '\n##', List), cm_spans(List, Spans),
    findall(N, ( member(X, Spans), \+ sub_atom(X, _, _, _, '/'), atom_concat(N, '.pl', X) ), Listed),
    findall(M, ( member(M, Ms), \+ memberchk(M, Reached), \+ memberchk(M, Listed) ), Silent),
    check('each module that no case of run-tests.sh names or loads is in the README''s list', Silent, []),
    findall(N, ( member(N, Listed), \+ memberchk(N, Ms) ), Gone),
    check('and the list names only modules that are there', Gone, []),
    findall(N, ( member(N, Listed), memberchk(N, Reached) ), Tested),
    check('and none that a case names or loads', Tested, []).

%% A directory that is named by the second is the one of every run that begins
%% in that second. wp_fresh_dir/3 makes one of its own, and so does the
%% process's number in the name.
cm_run_dirs(_) :-
    section('the directory of a run that is given none'),
    shell('grep -lE "workflow/runs/([^ ]*[^~][a-z]|~w)-~d.," coding/workflow/*.pl', Ls, _),
    atomic_list_concat(Fs, '\n', Ls),
    findall(F, ( member(F, Fs), F \== '', cm_text(F, T), cm_says(T, 'wp_fresh_dir(', no) ), Bad),
    check('no program names it by the second alone', Bad, []).

cm_case_count(_) :-
    section('README.md counts the cases of run-tests.sh'),
    cm_text('run-tests.sh', T1), cm_between(T1, 'all) ', '\n', Line1), cm_between(Line1, 'CASES="', '"', Names1),
    atomic_list_concat(Cases1, ' ', Names1), length(Cases1, N1),
    nth1(I1, [fifteen, sixteen, seventeen, eighteen, nineteen, twenty, 'twenty-one', 'twenty-two', 'twenty-three'], Word1), I1 =:= N1 - 14,
    cm_text('README.md', T2), cm_flat(T2, Readme2),
    cm_matches('runs the ([a-z-]+) cases', '\\1', Readme2, Said2), sort(Said2, Words2),
    check('README.md gives the number of cases that run-tests.sh runs', Words2, [Word1]).

%% A command line that lost a quote wrote a file named
%% `rv_check_quality_consistency(Q, C0, C1) p' at the root, and a commit of
%% everything took it in.
cm_names(_) :-
    section('the names of the repository''s files'),
    shell('git ls-files 2>/dev/null | head -1', First3, _),
    (   First3 == '' -> writeln('  SKIP no git directory here: git names the files')
    ;   shell('git ls-files | grep -vE "^[A-Za-z0-9._/+-]+$"', Ls3, _), atomic_list_concat(Fs3, '\n', Ls3),
        exclude(==(''), Fs3, Bad3), check('each is of letters, digits and . _ - + alone', Bad3, [])
    ).

cm_module(F, M) :- atom_concat('coding/workflow/', A, F), atom_concat(M, '.pl', A).

%% the modules of coding/workflow that a file names outside its comments
cm_names(F, Ns) :-
    read_file_to_codes(F, Cs), codes_lines(Cs, Lines),
    findall(N, ( member(L, Lines), \+ re_match('^ *%', L), re_match('coding/workflow/', L),
                 cm_matches('coding/workflow/([a-z_0-9]+)\\.pl', '\\1', L, Xs), member(N, Xs) ), Ns0),
    sort(Ns0, Ns).

cm_reach([], Seen, Seen).
cm_reach([M|Ms], Seen, Reached) :-
    cm_join(['coding/workflow/', M, '.pl'], F),
    ( exists_file(F) -> cm_names(F, Ns) ; Ns = [] ),
    findall(N, ( member(N, Ns), \+ memberchk(N, Seen) ), New),
    append(New, Seen, Seen1), append(Ms, New, Ms1), cm_reach(Ms1, Seen1, Reached).

%% ---- documents -----------------------------------------------------------

%% library(text) fails of an atom of 64 KB, and not of codes
cm_sub(Pat, With, Text, Out) :-
    ( atom(Text) -> atom_codes(Text, Cs) ; Cs = Text ), re_replace_atom(Pat, With, Cs, Out).

%% each match of Pat in Text, written as With says
cm_matches(Pat, With, Text, Atoms) :-
    cm_join(['\n@', With, '\n'], W), cm_sub(Pat, W, Text, Out),
    atomic_list_concat(Lines, '\n', Out),
    findall(A, ( member(L, Lines), atom_concat('@', A, L) ), Atoms).

%% what stands after From, up to To
cm_between(Text, From, To, Part) :-
    (   sub_atom(Text, B, N, _, From)
    ->  S is B + N, sub_atom(Text, S, _, 0, Rest),
        ( sub_atom(Rest, E, _, _, To) -> sub_atom(Rest, 0, E, _, Part) ; Part = Rest )
    ;   Part = ''
    ).

%% the texts in backquotes
cm_spans(Text, Spans) :-
    atomic_list_concat(Ps, '`', Text),
    findall(P, ( nth0(I, Ps, P), I mod 2 =:= 1, P \== '' ), Spans).

cm_flat(Text, Flat) :- cm_sub('[[:space:]]+', ' ', Text, Flat).

%% the same with the marks of bold text taken out
cm_plain(Text, Plain) :- cm_sub('[*]', '', Text, A), cm_flat(A, Plain).

%% a document's paragraphs, list items and table rows, each on one line
cm_parts(File, Parts) :-
    cm_text(File, T), atomic_list_concat(As, '\n\n', T),
    findall(P, ( member(A, As), atomic_list_concat(Bs, '\n- ', A), member(B, Bs),
                 atomic_list_concat(Cs, '\n|', B), member(C, Cs), cm_flat(C, P) ), Parts).

cm_amd('coding/workflow/goals-amd/').
cm_bonsai('coding/workflow/goals-amd/autonomous/local-backend/real-bonsai-gpu/').

%% the documents that give the results
cm_documents(['PROGRAM.md', 'AUTONOMOUS.md', 'GOALS.md', 'coding/workflow/LOCAL_MODEL.md',
              'coding/workflow/goals-amd/FINAL.md', 'coding/workflow/goals-amd/README.md',
              'coding/workflow/goals-amd/class-synth/README.md',
              'coding/workflow/goals-amd/m-all/comparison.md'|Ds]) :-
    shell('find coding/workflow/goals-amd/autonomous -name ''*.md'' | sort', T, _),
    atomic_list_concat(Ds, '\n', T).

%% ---- the task banks ------------------------------------------------------

cm_bank_record(_) :-
    section('FINAL.md says what the recorded runs of the task banks say'),
    cm_amd(D), cm_join([D, 'FINAL.md'], F), cm_text(F, Final),
    cm_between(Final, '\n## ', '\n## ', Suites0), cm_flat(Suites0, Suites),
    % a plan task passes where a run log says so
    findall(T, ( member(R, ['plan-all', 'coco-retry', 'plan-retry-tokens', 'plan-slow-retry', 'plan-final-retry']),
                 cm_join([D, R, '/run.log'], G), cm_text(G, Log),
                 cm_matches('DONE ([a-z_0-9]+) pass=(True|@\\(true\\))', '\\1', Log, Ts), member(T, Ts) ), Ts1),
    sort(Ts1, Done1), length(Done1, N1),
    cm_join([D, 'plan-all/summary.json'], G1), cm_json(G1, J1), cm_get(J1, total, A1),
    cm_join([N1, '/', A1], Score1), cm_says(Suites, Score1, Has1),
    cm_join(['it gives the plan tasks that a run log passes, ', Score1], L1), check(L1, Has1, yes),
    % a function task passes where its own run ended well
    findall(T-Own, ( member(R, [phase1b, phase2, phase2b]), cm_join([D, R, '/summary.json'], G),
                     cm_json(G, J), cm_get(J, rows, Rows), member(Row, Rows), cm_get(Row, id, T),
                     cm_get(Row, exit_code, Exit), cm_get(Row, external_test_status, St),
                     ( Exit == 0, St == passed -> Own = yes ; Own = no ) ), Fs),
    findall(T, member(T-_, Fs), All2), sort(All2, All3), length(All3, A2),
    findall(T, member(T-yes, Fs), Done2), sort(Done2, Done3), length(Done3, N2),
    cm_join([N2, '/', A2], Score2), cm_says(Suites, Score2, Has2),
    cm_join(['and the function tasks with a passing run of arm E, ', Score2], L2), check(L2, Has2, yes),
    cm_join([D, 'm-all/summary.json'], G3), cm_json(G3, J3), cm_get(J3, rows, Rows3),
    cm_join([D, 'master-all/summary.json'], G4), cm_json(G4, J4),
    findall(S, ( member(Lang-Name, [python-'Python', c-'C', cocolog-'Cocolog']),
                 findall(X, ( member(Row, Rows3), cm_get(Row, lang, Lang), cm_get(Row, pass, X) ), Xs),
                 findall(y, member(@(true), Xs), Ys), length(Xs, A), length(Ys, N), cm_join([N, '/', A, ' ', Name], S)
               ; cm_get(J4, passed, N), cm_get(J4, total, A), cm_join([N, '/', A, ' by stored class libraries'], S)
               ), Scores4),
    findall(S, ( member(S, Scores4), \+ sub_atom(Suites, _, _, _, S) ), Other4),
    check('and the recorded passes of arm M and of the class tasks', Other4, []),
    % arm M was not told what Cocolog is
    findall(P, ( member(Row, Rows3), cm_get(Row, lang, cocolog), cm_get(Row, prompt, P) ), Ps3),
    findall(P, ( member(P, Ps3), re_match('[Pp]rolog', P) ), Told3), cm_says(Suites, 'not comparable', Marked3),
    ( Ps3 = [_|_], Told3 == [], Marked3 == no -> Got3 = 'it stands with no mark' ; Got3 = right ),
    check('arm M''s Cocolog column is marked while no prompt says that Cocolog is a Prolog', Got3, right),
    cm_says(Suites, 'no result of the reasoning', Stored5),
    check('the stored class libraries count as no result of the reasoning', Stored5, yes),
    % README.md beside it
    cm_join([D, 'README.md'], F6), cm_text(F6, T6), cm_plain(T6, Readme6),
    cm_join([N1, ' of the ', A1, ' have a run log that says pass'], Plan6),
    cm_join([N2, ' of the ', A2, ' tasks have a passing run of their own'], Bank6),
    cm_says(Readme6, Plan6, Has6), cm_says(Readme6, Bank6, Has7),
    check('goals-amd/README.md gives the same two numbers', Has6-Has7, yes-yes),
    findall(s(C8, I8, O8), ( member(R8, [phase1b, phase2]), cm_join([D, R8, '/summary.json'], G8), cm_json(G8, J8),
                             cm_path(J8, [tokens, calls], C8), cm_path(J8, [tokens, prompt_tokens], I8),
                             cm_path(J8, [tokens, completion_tokens], O8) ), Used8),
    foldl(cm_add, Used8, s(0, 0, 0), s(CE8, IE8, OE8)),
    cm_path(J3, [tokens, prompt_tokens], IM8), cm_path(J3, [tokens, completion_tokens], OM8), length(Rows3, CM8),
    format(atom(E8), 'E: ~w calls, ~D prompt + ~D completion tokens', [CE8, IE8, OE8]),
    format(atom(M8), 'M: ~w calls, ~D prompt + ~D completion tokens', [CM8, IM8, OM8]),
    findall(X8, ( member(X8, [E8, M8]), \+ sub_atom(Readme6, _, _, _, X8) ), Other8),
    check('and the calls and tokens of the two arms are the sums of the records', Other8, []).

%% ---- the scores of the local model ---------------------------------------

%% s(Runs, Passed, E passed, E runs, M passed, M runs, Seconds, Calls, Prompt, Completion)
cm_level(Level, s(N, P, EP, EN, MP, MN, Wall, Calls, In, Out)) :-
    member(Level-Dir, [easy-'easy-full-vram', medium-'medium-fixed-full-vram', hard-'hard-full-vram',
                       expert-'expert-full-vram', master-'master-full-vram']),
    cm_bonsai(B), cm_join([B, 'evm-suite/', Dir, '/campaign/campaign.json'], F), cm_json(F, J),
    cm_get(J, rows, Rows), cm_get(J, wall_seconds, Wall), length(Rows, N),
    cm_arm(Rows, e, EP, EN), cm_arm(Rows, m, MP, MN), P is EP + MP,
    cm_total(Rows, calls, Calls), cm_total(Rows, prompt_tokens, In),
    cm_total(Rows, completion_tokens, Out).

cm_arm(Rows, Arm, P, N) :-
    findall(X, ( member(R, Rows), cm_get(R, arm, Arm), cm_get(R, pass, X) ), Xs), length(Xs, N),
    findall(y, member(@(true), Xs), Ys), length(Ys, P).

cm_total(Rows, K, Sum) :- findall(V, ( member(R, Rows), cm_get(R, K, V) ), Vs), sum_list(Vs, Sum).

cm_add(S1, S2, S) :- S1 =.. [s|As], S2 =.. [s|Bs], maplist(cm_plus, As, Bs, Cs), S =.. [s|Cs].
cm_plus(A, B, C) :- C is A + B.

cm_level_scores(_) :-
    section('the scores of the local model are the recorded rows'),
    findall(L-S, cm_level(L, S), Ls), findall(S, member(_-S, Ls), Ss),
    foldl(cm_add, Ss, s(0, 0, 0, 0, 0, 0, 0, 0, 0, 0), s(N, P, EP, EN, MP, MN, W, C, I, O)),
    cm_bonsai(B), cm_join([B, 'evm-suite/ALL_LEVELS.md'], F1), cm_text(F1, All1),
    findall(Row, ( member(L-s(N1, P1, A1, B1, C1, D1, W1, E1, I1, O1), Ls),
                   format(atom(Row), '| ~w | ~w | ~w | ~w/~w | ~w/~w | ~1f | ~w | ~w | ~w |',
                          [L, N1, P1, A1, B1, C1, D1, W1, E1, I1, O1]) ), Rows1),
    format(atom(Sum1), '| **all** | **~w** | **~w** | **~w/~w** | **~w/~w** | **~1f** | **~w** | **~w** | **~w** |',
           [N, P, EP, EN, MP, MN, W, C, I, O]),
    findall(R, ( member(R, [Sum1|Rows1]), \+ sub_atom(All1, _, _, _, R) ), Wrong1),
    check('the table of ALL_LEVELS.md is the sum of the rows', Wrong1, []),
    cm_text('AUTONOMOUS.md', Auto2),
    findall(Row, ( member(L-s(N2, P2, A2, B2, C2, D2, _, _, _, _), Ls),
                   format(atom(Row), '| ~w | ~w/~w | ~w/~w | ~w/~w |', [L, P2, N2, A2, B2, C2, D2]) ), Rows2),
    format(atom(Sum2), '| **all** | **~w/~w** | **~w/~w** | **~w/~w** |', [P, N, EP, EN, MP, MN]),
    findall(R, ( member(R, [Sum2|Rows2]), \+ sub_atom(Auto2, _, _, _, R) ), Wrong2),
    check('the status of AUTONOMOUS.md gives the same scores', Wrong2, []),
    % `LEVEL P/N (Ee/Mm)' in any document
    findall(X, ( member(L-s(N3, P3, A3, _, C3, _, _, _, _, _), Ls),
                 cm_join([L, ' ', P3, '/', N3, ' E', A3, ' M', C3], X) ), Right3),
    cm_documents(Ds),
    findall(D-X, ( member(D, Ds), cm_text(D, T0), cm_plain(T0, T),
                   cm_matches('(easy|medium|hard|expert|master) ([0-9]+/[0-9]+) \\(E *([0-9]+)(/[0-9]+)?[/,]? *M *([0-9]+)',
                              '\\1 \\2 E\\3 M\\5', T, Xs),
                   member(X, Xs), \+ memberchk(X, Right3) ), Other3),
    check('no document gives a level another score', Other3, []),
    findall(D, ( member(D, Ds), cm_parts(D, Ps), member(Part, Ps), sub_atom(Part, _, _, _, '49/60'),
                 \+ sub_atom(Part, _, _, _, 'a merge') ), Runs4),
    check('49/60 stands nowhere as the score of a run', Runs4, []),
    cm_text('coding/workflow/LOCAL_MODEL.md', T5), cm_plain(T5, Local5),
    findall(X, ( member(L-s(N5, P5, A5, _, C5, _, W5, K5, _, _), Ls),
                 format(atom(X), '~w ~w/~w (E~w/M~w), ~1fs, ~w calls', [L, P5, N5, A5, C5, W5, K5]),
                 \+ sub_atom(Local5, _, _, _, X) ), Other5),
    check('LOCAL_MODEL.md gives each level its passes, its seconds and its calls', Other5, []).

%% ---- what was unequal -----------------------------------------------------

%% A document with a score of the two arms says that it is no fair comparison.
cm_fair(_) :-
    section('a score of arm E against arm M stands with its mark'),
    cm_documents(Ds1),
    findall(D, ( member(D, Ds1), cm_text(D, T), cm_plain(T, P), cm_score(P),
                 downcase_atom(P, Low), \+ sub_atom(Low, _, _, _, 'fair comparison') ), Bare1),
    check('no document gives such a score without it', Bare1, []),
    % two entries of PROGRAM.md, each with its own
    cm_text('PROGRAM.md', T2), atomic_list_concat(Items2, '\n- ', T2),
    findall(V, ( member(V, ['VP-62', 'VP-67']), member(I, Items2), cm_flat(I, I1),
                 cm_join(['(', V, ', 2026-'], H), sub_atom(I1, _, _, _, H),
                 \+ sub_atom(I1, _, _, _, 'NO FAIR COMPARISON') ), Bare2),
    check('nor does an entry of PROGRAM.md that gives one', Bare2, []).

cm_score(P) :-
    member(S, ['46/60', '49/60', '28/28 | 27/28 | 3/28', 'E 6/6, M 6/6', 'M 7/7']),
    sub_atom(P, _, _, _, S), !.

%% ---- Goal A ---------------------------------------------------------------

cm_goal_a(_) :-
    section('the tokens and the seconds of Goal A are the recorded sums'),
    cm_amd(D1), cm_join([D1, 'goal_a/evidence/full3x2/summary.json'], F1), cm_json(F1, J1), cm_get(J1, by_arm, As1),
    findall(Arm-u(I, O, W), ( member(A, As1), cm_get(A, arm, Arm), cm_get(A, prompt_tokens, I),
                              cm_get(A, completion_tokens, O), cm_get(A, wall_seconds, W) ), Us1),
    memberchk('E'-u(IE, OE, WE), Us1), memberchk('M'-u(IM, OM, WM), Us1),
    SE is IE + OE, SM is IM + OM,
    cm_text('GOALS.md', T1), cm_plain(T1, Goals1), cm_join([D1, 'FINAL.md'], F2), cm_text(F2, T2), cm_plain(T2, Final2),
    format(atom(X1), '~D tokens and ~1f s, the model alone ~D tokens and ~1f s', [SE, WE, SM, WM]),
    format(atom(X2), 'E used ~D prompt + ~D completion tokens / ~1f s; M used ~D prompt + ~D completion tokens / ~1f s',
           [IE, OE, WE, IM, OM, WM]),
    cm_says(Goals1, X1, Has1), cm_says(Final2, X2, Has2),
    check('GOALS.md and FINAL.md give the same run', Has1-Has2, yes-yes).

%% ---- counts ---------------------------------------------------------------

cm_counts(_) :-
    section('coding/README.md counts what is there'),
    cm_text('coding/README.md', T1), cm_plain(T1, Readme1),
    cm_text('coding/plan/tasks.pl', T2), atomic_list_concat(Lines2, '\n', T2),
    findall(x, ( member(L, Lines2), sub_atom(L, 0, _, _, 'plan_task(') ), Xs2), length(Xs2, N2),
    cm_join(['`plan/tasks.pl`: ', N2, ' tasks'], S2), cm_says(Readme1, S2, Has2),
    cm_join(['the tasks of coding/plan/tasks.pl, ', N2], What2), check(What2, Has2, yes),
    findall(P-F-C, ( member(P, [calculator, shapes, texts, lists]), cm_program(P, F, C) ), Want3),
    findall(P-F-C, ( member(P, [calculator, shapes, texts, lists]),
                     cm_join(['programs/', P, '[.]pl` .([0-9]+) functions[a-z ]*, ([0-9]+) (stated )?cases'], Pat),
                     cm_matches(Pat, '\\1 \\2', Readme1, [A|_]), atomic_list_concat([FA, CA], ' ', A),
                     atom_number(FA, F), atom_number(CA, C) ), Got3),
    check('the functions and the cases of the programs of the IR', Got3, Want3),
    codegen_language_models(Ms4), length(Ms4, N4), nth1(N4, [one, two, three, four, five, six], Word4),
    cm_matches('the ([a-z]+) models', '\\1', Readme1, Said4), sort(Said4, Words4),
    check('the models that the endpoint lists', Words4, [Word4]).

%% cm_program(+Name, -Functions, -Cases)
cm_program(P, F, C) :-
    cm_join([P, '_program'], G1), T1 =.. [G1, program(_, Fs)], once(call(T1)), length(Fs, F),
    cm_join([P, '_case'], G2), T2 =.. [G2, _, _, _, _], findall(x, call(T2), Xs), length(Xs, C).

%% ---- what is open --------------------------------------------------------

cm_open(_) :-
    section('what is open stands as open'),
    % the bytes of the scored service: the first server of the list
    cm_bonsai(B), cm_join([B, 'service-status.txt'], F1), cm_text(F1, T1),
    cm_matches('llama-server[[:space:]]+[0-9]+[[:space:]]+([0-9]+)', '\\1', T1, [Bytes1|_]),
    atom_number(Bytes1, Vram1), yes_no(Vram1 > 4294967296, More1),
    cm_parts('AUTONOMOUS.md', Ps1),
    once(( member(Status1, Ps1), sub_atom(Status1, 0, _, _, '**Status:') )),
    cm_says(Status1, achieved, Achieved1),
    ( More1 == yes, Achieved1 == yes -> Got1 = 'the status says achieved' ; Got1 = right ),
    check('the goal of a 4 GB card is not achieved by a service that takes more', Got1, right),
    cm_text('PROGRAM.md', T2), cm_flat(T2, Program2),
    cm_says(Program2, 'All items from this assessment are therefore addressed', All2),
    cm_says(Program2, 'still open: a real repository task', Open2),
    check('the task in a real repository is open', All2-Open2, no-yes),
    cm_text('coding/workflow/README.md', T3), cm_flat(T3, Readme3),
    findall(X, ( member(Text, [Program2, Readme3]),
                 member(X, ['real multi-file Python', 'real-repository hardening proof', 'real Python `calc`']),
                 cm_says(Text, X, yes) ), Real3),
    check('the package that the suite makes is not called a real one', Real3, []).

%% ---- evidence ------------------------------------------------------------

cm_evidence(_) :-
    section('the evidence that a document names is here, or is marked'),
    cm_documents(Ds), cm_amd(A), cm_bonsai(B), cm_join([A, 'autonomous/'], U), cm_join([U, 'local-backend/'], L),
    findall(D-X, ( member(D, Ds), D \== 'PROGRAM.md', re_replace_atom('[^/]*$', '', D, Here),
                   cm_parts(D, Ps), member(P, Ps),
                   \+ re_match('not in this repository|only in (its|this repository.s) history', P),
                   cm_spans(P, Xs), member(X, Xs), cm_evidence_path(X),
                   \+ ( member(Base, ['', Here, 'coding/workflow/', A, U, L, B]), cm_join([Base, X], F),
                        ( exists_directory(F) -> true ; exists_file(F) ) ) ), Gone1),
    check('each directory of a run is here, or is marked as not in this repository', Gone1, []),
    cm_text('PROGRAM.md', T2), cm_between(T2, '\n## Program status snapshot', '\n- ', Head0), cm_flat(Head0, Head2),
    cm_says(Head2, 'cocolog-bench', Bench2), cm_says(Head2, 'not in this repository', Marked2),
    check('the status part of PROGRAM.md begins with where its records are', Bench2-Marked2, yes-yes).

%% a directory, or a file below coding/workflow/
cm_evidence_path(X) :-
    re_match('^([A-Za-z0-9_.-]+/)+$|^coding/workflow/[A-Za-z0-9_./-]+$', X).
