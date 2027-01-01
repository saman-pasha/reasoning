%% test/bugyguard/repo_task.pl -- a repository task: what it may write, what it runs, what it takes back and what it says
%%
%%     cocolog -s test/bugyguard/repo_task.pl      from this repository's root
%%     cocolog -s test/bugyguard/repo_task.pl -- rt_s_links      one section of it
%%
%% Every task here is given its sheets, or a stub answers for the model, so no
%% call leaves the machine. All files stand in one scratch directory, which is
%% HOME too: git reads no configuration of the user, and no state file of the
%% user is read or written.

:- use_module('test/prelude.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/semantic_review.pl').
:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/patch_batch.pl').
:- use_module('coding/workflow/campaign.pl').
:- use_module('coding/workflow/knowledge_loop.pl').
:- use_module('coding/workflow/counterexample.pl').
:- use_module(library(reasoning/live)).
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    once(( between(1, 50, _), catch(scratch(Root), _, fail) )),   % a name that an earlier process left is passed by
    rt_t_isolate(Root),
    current_prolog_flag(argv, [_|Named]),
    forall(( member(S, [rt_s_snapshots, rt_s_dry_run_values, rt_s_switches,
                        rt_s_links, rt_s_out_directory, rt_s_part_way,
                        rt_s_clone, rt_s_acceptance_items, rt_s_half_delivery,
                        rt_s_shell_text, rt_s_regression_store,
                        rt_s_semantic_review, rt_s_board, rt_s_plan_failure,
                        rt_s_refused_commit, rt_s_commit_evidence, rt_s_used_directory, rt_s_killed_run,
                        rt_s_users_edit, rt_s_edit_while_asked, rt_s_unchanged,
                        rt_s_patch_programs, rt_s_fields, rt_s_repo_spelling,
                        rt_s_default_store, rt_s_two_tasks_repair,
                        rt_s_odd_bytes, rt_s_stores, rt_s_loop_commands,
                        rt_s_git_says, rt_s_discovery, rt_s_odd_sources]),
             ( Named == [] -> true ; memberchk(S, Named) ) ),
           rt_t_section(S, Root)),
    rt_t_remove(Root),
    checks_done.

%% A section that fails or raises is a red check of its own; the next one runs.
rt_t_section(S, Root) :-
    retractall(reason_live_stub(_, _, _)),
    G =.. [S, Root],
    (   catch(G, E, true)
    ->  ( var(E) -> true ; check(S, raised(E), ended) )
    ;   check(S, failed, ended)
    ).

%% ---- the shared parts ----------------------------------------------------

rt_t_isolate(Root) :-
    rt_t_path([Root, '/home'], Home),
    rt_t_write(Home, '.gitconfig', '[user]\n\tname = tester\n\temail = tester@localhost\n'),
    setenv('HOME', Home),
    setenv('GIT_CONFIG_NOSYSTEM', '1'),
    rt_t_path([Home, '/no-templates'], NoTemplates), rt_t_mkdir(NoTemplates),
    setenv('GIT_TEMPLATE_DIR', NoTemplates),              % no sample hooks in each repository
    setenv('LC_ALL', 'C'),                                % git says `fatal:' in English
    forall(member(V, ['XDG_CONFIG_HOME', 'XDG_STATE_HOME', 'XDG_CACHE_HOME',
                      'GIT_CONFIG_GLOBAL', 'GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE',
                      'BUGYGUARD_HISTORY', 'BUGYGUARD_REGRESSIONS', 'BUGYGUARD_CACHE_DIR',
                      'REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']),
           unsetenv(V)).

rt_t_remove(Root) :-
    (   sub_atom(Root, _, _, _, 'cocolog_test')
    ->  format(atom(C), 'rm -rf -- ''~w''', [Root]), shell(C, _, _)
    ;   true
    ).

rt_t_path(Parts, Path) :- atomic_list_concat(Parts, '', Path).

rt_t_mkdir(D) :-
    (   exists_directory(D) -> true
    ;   file_directory_name(D, P), rt_t_mkdir(P), make_directory(D)
    ).

rt_t_write(Dir, Name, Text) :-
    rt_t_path([Dir, '/', Name], File),
    file_directory_name(File, D), rt_t_mkdir(D),
    atom_codes(Text, Cs), write_file_from_codes(File, Cs).

%% The text of a file, or `absent'.
rt_t_text(File, Text) :-
    (   exists_file(File), read_file_to_codes(File, Cs) -> atom_codes(Text, Cs)
    ;   Text = absent
    ).

%% Is the file the text that it was: `same', or its text now.
rt_t_kept(File, Was, Kept) :-
    rt_t_text(File, Now), ( Now == Was -> Kept = same ; Kept = Now ).

rt_t_names(Dir, Names) :-
    (   exists_directory(Dir)
    ->  directory_files(Dir, Fs0),
        findall(F, ( member(F, Fs0), \+ memberchk(F, ['.', '..']) ), Fs), sort(Fs, Names)
    ;   Names = absent
    ).

rt_t_json(Dir, Name, Json) :-
    rt_t_path([Dir, '/', Name], File),
    rt_t_text(File, Text),
    (   Text == absent -> Json = absent
    ;   catch(json_parse(Text, J), _, fail) -> Json = J
    ;   Json = unreadable
    ).

%% rt_t_get(+Json, +Keys, -Value): the field at the end of Keys, or `missing'.
rt_t_get(J, [], V) :- !, V = J.
rt_t_get(J, [K|Ks], V) :-
    (   J = json(Ps), memberchk(K-J1, Ps) -> rt_t_get(J1, Ks, V) ; V = missing ).

rt_t_has(Text, Part, YesNo) :-
    ( atom(Text), sub_atom(Text, _, _, _, Part) -> YesNo = yes ; YesNo = no(Text) ).

rt_t_git(Repo, Args, Text) :-
    format(atom(C), 'git -C ''~w'' ~w 2>&1', [Repo, Args]), shell(C, Text, _).

rt_t_commit(Repo, Message) :-
    format(atom(C), 'git -C ''~w'' add -A && git -C ''~w'' -c user.name=tester -c user.email=tester@localhost commit -q -m ''~w''', [Repo, Repo, Message]),
    shell(C, _, 0).

%% rt_t_repo(+Root, +Name, +Files, -Repo): a repository of one commit with
%% README.md, src/core.py and Files (Name-Text).
rt_t_repo(Root, Name, Files, Repo) :-
    rt_t_path([Root, '/', Name], Repo),
    format(atom(C), 'git init -q ''~w''', [Repo]), shell(C, _, 0),
    forall(member(F-T, ['README.md'-'readme\n', 'src/core.py'-'x = 1\n'|Files]),
           rt_t_write(Repo, F, T)),
    rt_t_commit(Repo, initial).

%% The commit and what git sees beside it.
rt_t_state(Repo, Head-Status) :-
    rt_t_git(Repo, 'rev-parse HEAD', Head),
    rt_t_git(Repo, 'status --porcelain --untracked-files=all', Status).

%% The repository as it was at the commit of a state.
rt_t_reset(Repo, Head-_) :-
    format(atom(C), 'git -C ''~w'' reset -q --hard ~w && git -C ''~w'' clean -fdq', [Repo, Head, Repo]),
    shell(C, _, 0).

%% The sheets of a function Name(n: int) -> Result with the formula.
rt_t_sheets(Name, Result, Formula, Examples,
            json([functions-[json([name-Name,
                                   params-[json([name-n, type-int, min- -1000000000, max-1000000000])],
                                   result-Result,
                                   computation-json([kind-formula, value-Formula]),
                                   examples-Ex])]])) :-
    findall(json([args-[A], value-V]), member(A-V, Examples), Ex).

%% rt_t_spec(+Repo, +Fields, -Spec): the task that writes double/1 as
%% src/double.py, with Fields in the place of its own (terms, or JSON text).
%% It has no review gate, which is half of the work of a run: where the gate
%% has a say, a field `default' leaves the key out, as most specs do.
rt_t_spec(Repo, Fields0, json(Pairs)) :-
    rt_t_fields(Fields0, Fields),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sheets),
    Base = [id-'T-1', objective-'Add double', repo-Repo,
            prompt-'double(n: int) -> int: twice n.', name-double,
            method-plan, repairs-0, targets-[python], sheets-Sheets,
            paths-json([python-'src/double.py']), test_cmd-true, review_gate- @(false)],
    findall(K-V, ( member(K-V, Base), \+ memberchk(K-_, Fields) ), Rest),
    append(Fields, Rest, Pairs0),
    findall(K-V, ( member(K-V, Pairs0), V \== default ), Pairs).

rt_t_fields(Fields, Pairs) :-
    (   atom(Fields), Fields \== []
    ->  rt_t_path(['{', Fields, '}'], A), json_parse(A, json(Pairs))
    ;   Pairs = Fields
    ).

%% rt_t_task(+Repo, +Out, +Fields, -Pass, -Quality): one task. A run that
%% ends with no report answers `no_report', or the ball that it raised.
rt_t_task(Repo, Out, Fields, Pass, Q) :-
    rt_t_task(Repo, Out, Fields, [history_file(off), cache(off)], Pass, Q).

rt_t_task(Repo, Out, Fields, Options, Pass, Q) :-
    rt_t_spec(Repo, Fields, Spec),
    (   catch(workflow_repo_task_run(Spec, [out(Out)|Options], R), E, true)
    ->  (   var(E) -> R = wp_report(Pass, Q, _, _, _, _)
        ;   Pass = raised(E), Q = json([])
        )
    ;   Pass = no_report, Q = json([])
    ).

%% The rows of the acceptance matrix.
rt_t_rows(Q, Rows) :-
    rt_t_get(Q, [acceptance, checks], Cs0),
    ( is_list(Cs0) -> Cs = Cs0 ; Cs = [] ),
    findall(row(N, W, X, P), ( member(C, Cs), rt_t_get(C, [name], N), rt_t_get(C, [expect_exit], W),
                               rt_t_get(C, [exit], X), rt_t_get(C, [pass], P) ), Rows).

%% The state of a repository against an earlier one: `same', or the state.
rt_t_changed(Repo, S0, G) :- rt_t_state(Repo, S1), ( S1 == S0 -> G = same ; G = S1 ).

%% The digest of each file below a directory.
rt_t_tree(Dir, Text) :-
    format(atom(C), 'cd ''~w'' && find . -type f -exec cksum {} + | sort -k 3', [Dir]), shell(C, Text, _).

%% ---- a run takes back only its own files ----------------------------------

rt_s_snapshots(Root) :-
    section('a run that fails takes back only what it wrote itself'),
    rt_t_repo(Root, snap, [], R), rt_t_path([Root, '/out-snap'], Out),
    rt_t_path([R, '/src/double.py'], F),
    rt_t_task(R, Out, [dry_run- @(false), commit_message-'Add double', review_gate-default], P1, Q1),
    rt_t_get(Q1, [git_committed], C1), rt_t_git(R, 'show --format=%s --name-only HEAD', S1),
    check('a direct delivery passes and commits its file',
          P1-C1-S1, true-(@(true))-'Add double\n\nsrc/double.py'),
    rt_t_text(F, T1),
    Refused = [sheets-json([functions-[]]), paths-json([python-'src/triple.py'])],
    rt_t_task(R, Out, [id-'T-2'|Refused], P2, _),
    rt_t_kept(F, T1, K2), rt_t_json(Out, 'rollback.json', J2), rt_t_get(J2, [rows], B2),
    check('a refused dry run in a used directory leaves the file that the run before it made',
          P2-K2-B2, false-same-[]),
    atom_concat(T1, '\ndef mine():\n    return 1\n', T3),
    rt_t_write(R, 'src/double.py', T3),
    rt_t_task(R, Out, [id-'T-3', dry_run- @(false)|Refused], P3, _),
    rt_t_kept(F, T3, K3), rt_t_json(Out, 'rollback.json', J3), rt_t_get(J3, [rows], B3),
    check('a refused direct run leaves an edit of that file that nobody committed',
          P3-K3-B3, false-same-[]),
    rt_t_write(R, 'src/double.py', T3),
    rt_t_repo(Root, snap2, [], R4),
    rt_t_task(R4, Out, [id-'T-4'|Refused], P4, _),
    rt_t_kept(F, T3, K4),
    check('a refused run for another repository leaves that file too', P4-K4, false-same).

%% ---- the guards of a spec --------------------------------------------------

rt_s_dry_run_values(Root) :-
    section('only an explicit false writes in the target'),
    rt_t_repo(Root, values, [], R),
    findall(V, ( nth1(I, ['"dry_run":true,"patch_only":false', '"dry_run":null', '"dry_run":1',
                          '"dry_run":"TRUE"', '"dry_run":false,"patch_only":true'], V),
                 rt_t_wrote(Root, R, I, V, yes) ), Vs),
    check('each other value of dry_run and patch_only writes nothing', Vs, []),
    rt_t_wrote(Root, R, 9, '"dry_run":false', W2),
    check('"dry_run": false delivers', W2, yes),
    rt_t_wrote(Root, R, 10, '"patch_only":false', W4), rt_t_wrote(Root, R, 11, '"dry_run":"no"', W5),
    check('so do "patch_only": false alone, which is the same guard, and the text "no"', W4-W5, yes-yes),
    rt_t_path([Root, '/out-null'], Out3),
    rt_t_task(R, Out3, [dry_run- @(false), rollback_on_failure- @(null), review_gate- @(null),
                        test_cmd-false, paths-json([python-'src/null/double.py'])], P3, Q3),
    rt_t_get(Q3, [rolled_back], B3), rt_t_get(Q3, [review, gate], G3),
    rt_t_path([R, '/src/null/double.py'], F3), rt_t_text(F3, T3),
    check('null switches neither the rollback nor the review gate off',
          P3-B3-G3-T3, false-(@(true))-(@(true))-absent).

rt_t_wrote(Root, R, I, Text, Wrote) :-
    rt_t_state(R, S0),
    rt_t_path([Root, '/out-value-', I], Out),
    rt_t_path([Text, ',"commit_message":"Add double","paths":{"python":"src/v', I, '/double.py"}'], Fields),
    rt_t_task(R, Out, Fields, _, _),
    rt_t_state(R, S1),
    ( S0 == S1 -> Wrote = no ; Wrote = yes ).

%% ---- one rule for the switches, and null ------------------------------------

rt_s_switches(Root) :-
    section('a switch is true or false, null is not given, and another value is refused by name'),
    rt_t_repo(Root, switches, ['src/old.py'-'another text\n'], R), rt_t_path([Root, '/out-switches'], Out),
    findall(K-P-H,
            ( member(K, [dry_run, patch_only, review_gate, review, rollback_on_failure, replace, embed, infer, check_edges,
                         refresh_cache, acceptance_parallel, manifest, regressions, cache]),
              rt_t_path(['"', K, '":1'], F), rt_t_task(R, Out, F, P, Q), rt_t_get(Q, [error], E),
              rt_t_path(['"', K, '" must be '], Said), rt_t_has(E, Said, H), P-H \== false-yes ), Bad),
    check('1 is no value of any switch', Bad, []),
    rt_t_task(R, Out, '"paths":{"python":"src/old.py"},"replace":"yes"', P2, _),
    rt_t_task(R, Out, '"paths":{"python":"src/old.py"},"replace":"no"', P3, Q3), rt_t_get(Q3, [error], E3), rt_t_has(E3, 'differs', H3),
    check('"replace": "yes" replaces a file, "no" does not', P2-P3-H3, true-false-yes),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh),
    Task = [prompt-'double(n: int) -> int: twice n.', name-double, method-plan, repairs-0, sheets-Sh, targets-[python],
            paths-json([python-'src/old.py'])],
    rt_t_task(R, Out, [tasks-[json([replace-on|Task])]], P4, _),
    rt_t_task(R, Out, [tasks-[json(Task), json([replace-1|Task])]], P5, Q5), rt_t_get(Q5, [error], E5),
    check('a switch of one of the tasks is read by the same rule', P4-P5-E5,
          true-false-'task 2: "replace" must be true or false, not 1'),
    rt_t_task(R, Out, '"review":null,"embed":null,"context_checks":null,"acceptance":null,"select_index":null,"test_repairs":null,"tasks":null,"cache":null,"revision":null,"charter":null', P6, Q6),
    rt_t_get(Q6, [error], E6),
    check('a field that is null is not given', P6-E6, true-'').

%% ---- links and parent directories ------------------------------------------

rt_s_links(Root) :-
    section('no file is written outside of the repository'),
    User = 'a file of the user\n',
    rt_t_write(Root, 'outside/double.py', User),
    rt_t_path([Root, '/outside'], Outside), rt_t_path([Outside, '/double.py'], UserFile),
    rt_t_repo(Root, links, [], R),
    format(atom(Ln), 'cd ''~w'' && ln -s ''~w'' away.d && ln -s ''~w'' double.py && ln -s src near.d', [R, Outside, UserFile]),
    shell(Ln, _, 0), rt_t_commit(R, links),
    rt_t_path([Root, '/out-links'], Out),
    rt_t_task(R, Out, [paths-json([python-'away.d/new.py'])], P1, Q1),
    rt_t_get(Q1, [error], E1), rt_t_has(E1, escapes, H1), rt_t_names(Outside, N1),
    check('a path through a link that leads outside is refused, in a dry run too',
          P1-H1-N1, false-yes-['double.py']),
    rt_t_task(R, Out, [paths-json([]), replace- @(true)], P2, Q2),
    rt_t_get(Q2, [error], E2), rt_t_has(E2, escapes, H2), rt_t_kept(UserFile, User, K2),
    check('so is the target itself where it is such a link', P2-H2-K2, false-yes-same),
    rt_t_task(R, Out, [paths-json([python-'near.d/double.py'])], P3, Q3),
    rt_t_get(Q3, [error], E3), rt_t_has(E3, 'src/double.py', H3),
    check('a link that stays inside is refused with the path to name: git applies no patch through it', P3-H3, false-yes),
    findall(P7-H7-N7, ( member(W7-F7, ['.'-'.git/hooks/new.py', '.git/hooks'-'new.py']),
                        rt_t_task(R, Out, [dry_run- @(false), write_dir-W7, paths-json([python-F7])], P7, Q7),
                        rt_t_get(Q7, [error], E7), rt_t_has(E7, 'the directory of git', H7),
                        rt_t_path([R, '/.git/hooks/new.py'], Hook7), rt_t_text(Hook7, N7) ), Rs7),
    check('a target in the directory of git itself is refused: no change of git shows it', Rs7, [false-yes-absent, false-yes-absent]),
    rt_t_write(Root, 'ws/README', User),
    format(atom(Ln4), 'ln -s ''~w'' ''~w/ws/away.d''', [Outside, Root]), shell(Ln4, _, 0),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh4),
    rt_t_path([Root, '/out-ws'], Out4), rt_t_path([Root, '/ws'], Ws4),
    (   catch(workflow_prompt_run('double(n: int) -> int: twice n.',
              [out(Out4), write_dir(Ws4), method(plan), name(double), repairs(0), sheets(Sh4),
               targets([python]), paths(json([python-'away.d/new.py'])), history_file(off), cache(off)],
              wp_report(P4, _, _, _, _, _)), _, fail)
    ->  true ; P4 = no_report ),
    rt_t_names(Outside, N4),
    check('a prompt run writes through no such link', P4-N4, false-['double.py']),
    % a system whose realpath has no -m (macOS, BusyBox)
    rt_t_write(Root, 'bin/realpath', '#!/bin/sh\necho "realpath: illegal option -- m" >&2\nexit 1\n'),
    format(atom(Ch), 'chmod +x ''~w/bin/realpath''', [Root]), shell(Ch, _, 0),
    getenv('PATH', Path0), rt_t_path([Root, '/bin:', Path0], Path1), setenv('PATH', Path1),
    findall(D-P-H-N, ( member(D, ['../victim', 'src/../../victim', 'none/../../victim', 'a/./b/../../../victim']),
                       rt_t_task(R, Out, [dry_run- @(false), write_dir-D], P, Q),
                       rt_t_get(Q, [error], E), rt_t_has(E, escapes, H),
                       rt_t_path([Root, '/victim'], V), rt_t_names(V, N) ), Rs5),
    setenv('PATH', Path0),
    check('.. leads out by no way, where a directory on it does not exist too', Rs5,
          ['../victim'-false-yes-absent, 'src/../../victim'-false-yes-absent,
           'none/../../victim'-false-yes-absent, 'a/./b/../../../victim'-false-yes-absent]).

%% ---- the artifact directory ----------------------------------------------------

rt_s_out_directory(Root) :-
    section('in the artifact directory only files of this tool go, and only when a run begins'),
    rt_t_repo(Root, place, [], R), rt_t_state(R, S0), Mine = '{"name": "an app of the user"}\n',
    rt_t_path([Root, '/out-mine'], Out1), rt_t_path([Root, '/begun.json'], Begun), Kept = ['manifest.json', 'review.json', 'work/repo/notes.txt'],
    forall(member(N, Kept), rt_t_write(Out1, N, Mine)),
    format(atom(Cmd1), 'cp ''~w/task.json'' ''~w''', [Out1, Begun]),
    rt_t_task(R, Out1, [test_cmd-Cmd1], P1, _), rt_t_names(Out1, N0), rt_t_task(R, Out1, [], P2, _), rt_t_names(Out1, N1),
    findall(K, ( member(N2, Kept), rt_t_path([Out1, '/', N2], F1), rt_t_kept(F1, Mine, K) ), Ks1),
    check('a manifest, a review and a directory work/repo of the user stay as they are', P1-P2-Ks1, true-true-[same, same, same]),
    rt_t_path([Out1, '/work'], Work1), rt_t_names(Work1, W1), ( N1 == N0 -> Again1 = same_files ; Again1 = N0-N1 ),
    check('the clone of the run before goes, so a second run leaves no more than the first', W1-Again1, [repo, 'repo-1']-same_files),
    rt_t_json(Root, 'begun.json', J1), rt_t_get(J1, [pass], B1), rt_t_get(J1, [error], M1),
    check('while the run is at work its task.json says that it has not ended', B1-M1, (@(false))-'the run has not ended'),
    rt_t_path([Root, '/out-spec'], Out2), rt_t_write(Out2, 'task.json', Mine), rt_t_path([Out2, '/task.json'], F2),
    rt_t_task(R, Out2, [], P3, Q3), rt_t_get(Q3, [error], E3), rt_t_has(E3, 'task.json', H3), rt_t_kept(F2, Mine, K3),
    rt_t_task(R, Out2, [revision-'0000000'], P4, _), rt_t_kept(F2, Mine, K4), rt_t_names(Out2, N4),
    check('a task.json of the user is not written over, by a good task and by a refused one', P3-H3-K3-P4-K4-N4,
          false-yes-same-false-same-['task.json']),
    rt_t_repo(Root, 'out-in/work/repo', [], R5), rt_t_state(R5, S5), rt_t_path([Root, '/out-in'], Out5),
    rt_t_task(R5, Out5, [], P5, _), rt_t_changed(R5, S5, G5),
    check('a target that is work/repo of the artifact directory itself stays', P5-G5, true-same),
    rt_t_repo(Root, inside, ['.gitignore'-'made/\n'], R7), rt_t_state(R7, S7),
    rt_t_path([R7, '/out'], Out7), rt_t_task(R7, Out7, [], P7, Q7), rt_t_get(Q7, [error], E7), rt_t_has(E7, 'outside of it', H7), rt_t_changed(R7, S7, G7),
    check('a dry run puts no artifacts among the files of the repository', P7-H7-G7, false-yes-same),
    rt_t_path([R7, '/made/out'], Out8), rt_t_task(R7, Out8, [], P8, _), rt_t_changed(R7, S7, G8),
    check('where git ignores them it does', P8-G8, true-same),
    rt_t_task(R7, R7, [dry_run- @(false), paths-json([python-'src/new.py'])], P9, Q9), rt_t_get(Q9, [error], E9), rt_t_has(E9, 'is the workspace', H9), rt_t_changed(R7, S7, G9),
    check('the workspace is no artifact directory, and it stays as it was', P9-H9-G9, false-yes-same),
    rt_t_path([Root, '/out-stands'], Out10), rt_t_task(R, Out10, [review_gate-default, manifest- @(true)], P10, _),
    rt_t_path([Root, '/out-apply-mine'], Out6), rt_t_write(Out6, 'work/repo/notes.txt', Mine),
    rt_t_apply(one, Out10, R, Out6, '"dry_run":true', P6), rt_t_path([Out6, '/work/repo/notes.txt'], F6), rt_t_kept(F6, Mine, K6),
    check('the patch programs keep a directory work/repo of the user too', P6-K6, true-same),
    rt_t_tree(Out10, T10),
    rt_t_task(R, Out10, [revision-'0000000'], P11, Q11), rt_t_tree(Out10, T11), ( T11 == T10 -> G11 = same ; G11 = T10-T11 ),
    rt_t_get(Q11, [patch, bytes], B11), rt_t_get(Q11, [artifacts], A11), rt_t_get(Q11, [review], V11),
    check('a task that is refused leaves the run that stands there as it is, and shows nothing of it', P10-P11-G11-B11-A11-V11,
          true-false-same-0-''-missing),
    rt_t_default_directory(Root, R, Used),
    check('two runs with no directory named have two new ones', Used, [new, new]),
    rt_t_changed(R, S0, G12), check('and no run of these has changed the target', G12, same).

%% Two runs with no `out', from the scratch directory, where a directory of
%% the user stands by the name of each second that they can begin in.
rt_t_default_directory(Root, Repo, Used) :-
    get_time(T0), N0 is round(T0), rt_t_path([Root, '/coding/workflow/runs/task-'], Base),
    forall(between(0, 20, D), ( N is N0 + D, rt_t_path([Base, N], Dir), rt_t_mkdir(Dir) )),
    rt_t_spec(Repo, [], Spec), working_directory(Cwd, Root),
    findall(U, ( member(_, [1, 2]),
                 (   catch(workflow_repo_task_run(Spec, [history_file(off), cache(off)], wp_report(_, _, _, _, _, Out)), _, fail)
                 ->  atomic_list_concat(Parts, '-', Out), ( Parts = [_, _, _] -> U = new ; U = Out )
                 ;   U = no_report
                 ) ), Used),
    working_directory(_, Cwd).

%% ---- a run that stops part way ---------------------------------------------------

rt_s_part_way(Root) :-
    section('a run that stops part way gives the files back and has a report'),
    rt_t_repo(Root, partway, [], R), rt_t_state(R, S0),
    forall(member(File-Gate, ['report.json'-(@(false)), 'acceptance.json'-(@(false)), 'review.json'-(@(true))]),
           ( rt_t_path([Root, '/out-', File], Out), format(atom(Cmd), 'mkdir ''~w/~w''', [Out, File]),
             rt_t_task(R, Out, [dry_run- @(false), review_gate-Gate, test_cmd-Cmd], P, Q), rt_t_changed(R, S0, G),
             rt_t_get(Q, [rolled_back], B), rt_t_get(Q, [error], E), ( memberchk(E, ['', missing]) -> Said = E ; Said = reason ),
             rt_t_json(Out, 'task.json', J), rt_t_get(J, [pass], T),
             rt_t_path([File, ' cannot be written: no file of the run stays in the target'], L),
             check(L, P-G-B-Said-T, false-same-(@(true))-reason-(@(false))),
             rt_t_reset(R, S0) )),
    rt_t_path([Root, '/out-kept'], Out2), format(atom(Cmd2), 'mkdir ''~w/report.json''', [Out2]),
    rt_t_task(R, Out2, [dry_run- @(false), commit_message-'Add double', test_cmd-Cmd2], P2, Q2), rt_t_git(R, 'rev-parse HEAD', Head2),
    rt_t_get(Q2, [error], E2), rt_t_has(E2, Head2, H2), rt_t_git(R, 'status --porcelain', S2), ( S0 = Head2-_ -> New2 = no ; New2 = yes ),
    check('a commit that was made by then stays whole, and the error names it', P2-New2-H2-S2, false-yes-yes-''),
    rt_t_json(Out2, 'task.json', J2), rt_t_get(J2, [git_committed], C2), rt_t_get(J2, [git, head_after], A2), ( A2 == Head2 -> N2 = named ; N2 = A2 ),
    check('and the closure says that it was made', C2-N2, (@(true))-named),
    rt_t_state(R, S6), rt_t_path([Root, '/out-twice'], Out6), format(atom(Cmd6), 'mkdir ''~w/acceptance.json''; exit 3', [Out6]),
    rt_t_task(R, Out6, [dry_run- @(false), paths-json([python-'src/core.py']), embed- @(true), test_cmd-Cmd6], P6, Q6), rt_t_changed(R, S6, G6),
    rt_t_get(Q6, [rolled_back], B6), rt_t_path([Out6, '/backup'], D6), rt_t_names(D6, N6),
    check('a run that fails and then cannot write that down puts no text aside that nobody changed', P6-G6-B6-N6, false-same-(@(true))-absent),
    rt_t_repo(Root, lostgit, [], R4), rt_t_path([Root, '/out-lostgit'], Out4),
    rt_t_write(R4, '.git/hooks/post-commit', '#!/bin/sh\nrm -f "$LOST" && mkdir "$LOST"\n'), format(atom(Ch4), 'chmod +x ''~w/.git/hooks/post-commit''', [R4]), shell(Ch4, _, 0),
    rt_t_path([Out4, '/git.json'], Lost4), setenv('LOST', Lost4),
    rt_t_task(R4, Out4, [dry_run- @(false), commit_message-'Add double', review_gate-default], P4, Q4), unsetenv('LOST'),
    rt_t_get(Q4, [error], E4), rt_t_has(E4, 'git.json cannot be written', H4), rt_t_get(Q4, [git_committed], C4), rt_t_git(R4, 'log --format=%s -1', L4),
    check('where the gate cannot write down its commit, the error names the file and the closure the commit', P4-H4-C4-L4, false-yes-(@(true))-'Add double'),
    % a git that stands in for a user who saves the file between the gate's review and the last one
    rt_t_repo(Root, late, [], R5), rt_t_state(R5, S5), rt_t_path([Root, '/out-late-review'], Out5), shell('command -v git', Git0, _),
    ( atomic_list_concat([Git|_], '\n', Git0) -> true ; Git = Git0 ),
    format(atom(Wrapper5), '#!/bin/sh\nif [ -e "~w/gate_review.json" ] && [ ! -e "~w/saved" ]; then : > "~w/saved"; echo "# mine" >> "~w/src/double.py"; fi\nexec ~w "$@"\n', [Out5, Root, Root, R5, Git]),
    rt_t_write(Root, 'saves/git', Wrapper5), format(atom(Ch5), 'chmod +x ''~w/saves/git''', [Root]), shell(Ch5, _, 0),
    getenv('PATH', Path0), rt_t_path([Root, '/saves:', Path0], Path1), setenv('PATH', Path1),
    rt_t_task(R5, Out5, [dry_run- @(false), review_gate-default], P5, Q5), setenv('PATH', Path0),
    rt_t_get(Q5, [error], E5), rt_t_has(E5, 'the review after delivery rejected', H5), rt_t_get(Q5, [rolled_back], B5), rt_t_changed(R5, S5, G5),
    rt_t_path([Out5, '/backup/src/double.py.changed-1'], F5), rt_t_text(F5, T5), rt_t_has(T5, '# mine', M5),
    check('what the last review rejects goes back too where nothing was committed, and the other text is kept', P5-H5-B5-G5-M5, false-yes-(@(true))-same-yes),
    rt_t_json(Out5, 'task.json', J5), rt_t_get(J5, [rolled_back], JB5), rt_t_get(J5, [target_unchanged], JU5), rt_t_get(J5, [review, verdict], JV5), rt_t_get(J5, [pass], JP5),
    check('and its closure says so', JP5-JB5-JU5-JV5, (@(false))-(@(true))-(@(true))-rejected),
    findall([P8, H8, N8], ( member(File8, ['changes.patch', 'patch.json', 'git.json']), rt_t_reset(R, S0),
                            rt_t_path([Root, '/out-kept-', File8], Out8), format(atom(Cmd8), 'mkdir ''~w/~w''', [Out8, File8]),
                            rt_t_task(R, Out8, [dry_run- @(false), review_gate- @(false), commit_message-'Add double', test_cmd-Cmd8], P8, Q8),
                            rt_t_git(R, 'rev-parse HEAD', Head8), rt_t_get(Q8, [error], E8), rt_t_has(E8, Head8, H8), rt_t_has(E8, File8, N8) ), Rows8),
    check('so it is with a file that the bundle writes after its commit, and the error names the file', Rows8, [[false, yes, yes], [false, yes, yes], [false, yes, yes]]),
    rt_t_repo(Root, nogit, [], R3), rt_t_path([Root, '/out-nogit'], Out3),
    rt_t_task(R3, Out3, [dry_run- @(false), test_cmd-'mv .git gone.git'], P3, Q3), rt_t_path([R3, '/src/double.py'], F3), rt_t_text(F3, T3),
    rt_t_get(Q3, [error], E3), rt_t_has(E3, 'git cannot read the repository', H3),
    check('a repository that git cannot read after the tests: the same', P3-T3-H3, false-absent-yes).

%% ---- the clone of a dry run and its patch -----------------------------------

rt_t_triple(json([prompt-'triple(n: int) -> int: three times n.', name-triple, method-plan, repairs-0,
                  targets-[python], sheets-S, paths-json([python-'src/core.py']), embed- @(true)])) :-
    rt_t_sheets(triple, int, 'n * 3', [2-6, -3 - -9], S).

rt_s_clone(Root) :-
    section('a dry run stands for the delivery'),
    rt_t_repo(Root, clone, [], R), rt_t_state(R, S0),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh), rt_t_triple(Triple),
    Double = json([prompt-'double(n: int) -> int: twice n.', name-double, method-plan, repairs-0,
                   targets-[python], sheets-Sh, paths-json([python-'src/core.py']), embed- @(true)]),
    findall(L-P-A,
            ( member(L-Fields, ['a new file'-[], 'a block in a file'-[paths-json([python-'src/core.py']), embed- @(true)],
                                'two blocks of two tasks'-[tasks-[Double, Triple]],
                                'a write_dir'-[write_dir-src, paths-json([python-'made/double.py'])]]),
              rt_t_path([Root, '/out-clone'], Out), rt_t_task(R, Out, Fields, P, Q),
              rt_t_get(Q, [patch_apply_dir], D), rt_t_path([Root, '/applied'], Ap),
              format(atom(C), 'rm -rf ''~w'' && git clone -q ''~w'' ''~w'' && cd ''~w/~w'' && git apply ''~w/changes.patch'' && diff -r -x .git ''~w'' ''~w/work/repo'' > /dev/null && echo same',
                     [Ap, R, Ap, Ap, D, Out, Ap, Out]),
              shell(C, A, _) ), Rs),
    check('its patch gives a fresh clone what the run tested', Rs,
          ['a new file'-true-same, 'a block in a file'-true-same, 'two blocks of two tasks'-true-same, 'a write_dir'-true-same]),
    rt_t_state(R, S1), ( S1 == S0 -> G1 = same ; G1 = S1 ),
    check('the target is as it was', G1, same),
    % a submodule whose own submodule is checked out too
    rt_t_repo(Root, inner, ['i.txt'-'inner\n'], Inner), rt_t_repo(Root, outer, ['o.txt'-'outer\n'], Outer),
    format(atom(Sub), 'set -e; G="git -c protocol.file.allow=always -c user.name=tester -c user.email=tester@localhost"; cd ''~w''; $G submodule add -q ''~w'' in.d; $G commit -q -m sub; cd ''~w''; $G submodule add -q ''~w'' lib/out.d; $G submodule update -q --init --recursive; $G commit -q -m sub',
           [Outer, Inner, R, Outer]),
    shell(Sub, _, X3),
    rt_t_path([Root, '/out-sub'], Out3),
    rt_t_task(R, Out3, [test_cmd-'cat lib/out.d/o.txt lib/out.d/in.d/i.txt'], P3, Q3), rt_t_get(Q3, [test, log_tail], L3),
    check('the submodules of the target stand in the clone', X3-P3-L3, 0-true-'outer\ninner\n'),
    rt_t_state(R, S5), rt_t_path([Root, '/out-sub5'], Out5),
    findall(P5-H5-G5, ( member(Gate5, [@(true), @(false)]),
                        rt_t_task(R, Out5, [dry_run- @(false), commit_message-'Add double', review_gate-Gate5, paths-json([python-'lib/out.d/double.py'])], P5, Q5),
                        rt_t_get(Q5, [error], E5), rt_t_has(E5, submodule, H5), rt_t_changed(R, S5, G5) ), Rs5),
    check('a file in a submodule is in no commit of this repository: a run that was asked for one fails, and takes the file back', Rs5,
          [false-yes-same, false-yes-same]),
    findall(P6-H6, ( member(Dry6, [@(true), @(false)]),
                     rt_t_task(R, Out5, [dry_run-Dry6, write_dir-'lib/out.d/new', paths-json([python-'double.py'])], P6, Q6),
                     rt_t_get(Q6, [error], E6), rt_t_has(E6, 'name that one as "repo"', H6) ), Rs6),
    check('a write_dir in a submodule is refused with the way to name it', Rs6, [false-yes, false-yes]),
    rt_t_path([Root, '/out-noclone'], Out4), rt_t_write(Out4, work, 'a file where the clone goes\n'),
    rt_t_task(R, Out4, [], P4, Q4), rt_t_get(Q4, [error], E4), rt_t_has(E4, 'fatal:', H4),
    check('a clone that cannot be made says why', P4-H4, false-yes).

%% ---- the items of the acceptance matrix ------------------------------------

rt_s_acceptance_items(Root) :-
    section('an acceptance or context check runs as it is written, or the task is refused'),
    rt_t_repo(Root, items, [], R), rt_t_path([Root, '/out-items'], Out),
    rt_t_task(R, Out, '"acceptance":[{"name":"lint","cmd":["sh","-c","exit 1"]}]', P1, Q1),
    rt_t_get(Q1, [error], E1), rt_t_has(E1, '"cmd"', H1),
    check('a command that is a list is refused by name', P1-H1, false-yes),
    rt_t_task(R, Out, '"context_checks":[{"name":"limits","cmd":["sh","-c","exit 1"]}]', P2, Q2),
    rt_t_get(Q2, [error], E2), rt_t_has(E2, '"cmd"', H2),
    check('in context_checks too', P2-H2, false-yes),
    rt_t_task(R, Out, '"acceptance":[{"name":"gone","cmd":"grep -q x src/core.py","expect_exit":"1"}]', P3, Q3),
    rt_t_rows(Q3, W3),
    check('"expect_exit": "1" expects 1', P3-W3,
          false-[row(test_cmd, 0, 0, @(true)), row(gone, 1, 0, @(false))]),
    rt_t_get(Q3, [error], E3),
    check('the error says which check came out wrong', E3, 'exit 0 where 1 was expected: grep -q x src/core.py'),
    rt_t_task(R, Out, '"acceptance":[{"cmd":"true","expect_exit":"one"}]', P4, Q4),
    rt_t_get(Q4, [error], E4), rt_t_has(E4, '"expect_exit"', H4),
    check('an expect_exit that is no exit status is refused by name', P4-H4, false-yes),
    rt_t_task(R, Out, '"acceptance":["test -f src/double.py",{"name":"three","cmd":"exit 3","expect_exit":3}],"context_checks":[{"name":"near","cmd":"grep -q def src/double.py"}]', P5, Q5),
    rt_t_rows(Q5, W5), rt_t_get(Q5, [context_pass], C5),
    check('good checks of each shape pass', P5-W5-C5,
          true-[row(test_cmd, 0, 0, @(true)), row(check, 0, 0, @(true)),
                row(three, 3, 3, @(true)), row(context_near, 0, 0, @(true))]-(@(true))).

%% ---- rollback ---------------------------------------------------------------

rt_s_half_delivery(Root) :-
    section('a delivery that cannot end is taken back and has a report'),
    User = 'the user wrote this, and has not committed it\n',
    rt_t_repo(Root, half, [], R), rt_t_path([Root, '/out-half'], Out),
    rt_t_write(R, 'src/double.py', User), rt_t_path([R, '/src/double.py'], F),
    rt_t_state(R, S0),
    rt_t_task(R, Out, [targets-[python, c], replace- @(true), dry_run- @(false), review_gate- @(true),
                       paths-json([python-'src/double.py', c-'README.md/double.c'])], P1, Q1),
    rt_t_kept(F, User, K1), rt_t_state(R, S1), ( S1 == S0 -> G1 = same ; G1 = S1 ),
    rt_t_get(Q1, [rolled_back], B1), rt_t_json(Out, 'task.json', J1), rt_t_get(J1, [pass], T1),
    check('the second file cannot be written: the first has its old text again',
          P1-K1-G1-B1-T1, false-same-same-(@(true))-(@(false))),
    rt_t_write(R, 'src/double.py', User),
    rt_t_task(R, Out, [replace- @(true), dry_run- @(false), test_cmd-'grep -q def src/double.py && exit 5'], P2, Q2),
    rt_t_kept(F, User, K2), rt_t_get(Q2, [rolled_back], B2), rt_t_get(Q2, [test, exit], X2),
    check('so has a replaced file after a failed test', P2-K2-B2-X2, false-same-(@(true))-5),
    rt_t_task(R, Out, [dry_run- @(false), test_cmd-'test -f src/new.py && exit 5',
                       paths-json([python-'src/new.py'])], P3, Q3),
    rt_t_path([R, '/src/new.py'], F3), rt_t_text(F3, T3), rt_t_get(Q3, [rolled_back], B3),
    check('a new file is gone after a failed test', P3-T3-B3, false-absent-(@(true))),
    rt_t_task(R, Out, [dry_run- @(false), rollback_on_failure- @(false),
                       test_cmd-false, paths-json([python-'src/stays.py'])], P4, Q4),
    rt_t_path([R, '/src/stays.py'], F4), rt_t_text(F4, T4), rt_t_has(T4, 'def double', H4),
    rt_t_get(Q4, [rolled_back], B4),
    check('"rollback_on_failure": false leaves it', P4-H4-B4, false-yes-(@(false))).

%% ---- the text of a test command ----------------------------------------------

rt_s_shell_text(Root) :-
    section('a test command may end in a comment, a here-document or a wrong quote'),
    rt_t_repo(Root, text, [], R), rt_t_path([Root, '/out-text'], Out),
    % first the two that hang: what they started has its time while the rest runs
    rt_t_path([Root, '/late'], Late),
    format(atom(Slow), '(sleep 5; echo late >> ''~w'') & sleep 60', [Late]),
    get_time(T0), rt_t_task(R, Out, [test_cmd-Slow, test_timeout-700], P9, Q9), get_time(T1),
    rt_t_get(Q9, [test, exit], X9), ( T1 - T0 < 40 -> In9 = in_time ; In9 = late ),
    check('a command that hangs is stopped at its time limit', P9-X9-In9, false-124-in_time),
    rt_t_task(R, Out, [acceptance-[Slow, 'exit 3'], acceptance_parallel- @(true), test_timeout-3000], P10, Q10), get_time(T2),
    rt_t_rows(Q10, W10),
    check('side by side too: the checks that ended have their exits', P10-W10,
          false-[row(test_cmd, 0, 0, @(true)), row(check, 0, not_run, @(false)), row(check, 0, 3, @(false))]),
    rt_t_task(R, Out, [test_cmd-'true # note'], P1, _),
    check('a test command with a comment at its end', P1, true),
    Here = 'cat <<''EOF'' | grep -q ''a b''\na b\nEOF',
    Matrix = [acceptance-['true # smoke', Here, 'test "$(printf ''%s'' ''x y'')" = "x y"']],
    rt_t_task(R, Out, [test_cmd-'true # note'|Matrix], P2, Q2), rt_t_rows(Q2, W2),
    Good = [row(test_cmd, 0, 0, @(true)), row(check, 0, 0, @(true)), row(check, 0, 0, @(true)), row(check, 0, 0, @(true))],
    check('a comment, a here-document and quotes in the matrix', P2-W2, true-Good),
    rt_t_task(R, Out, [acceptance_parallel- @(true)|Matrix], P3, Q3), rt_t_rows(Q3, W3),
    check('the same side by side', P3-W3, true-Good),
    rt_t_state(R, S4), rt_t_path([Root, '/out-quote'], Out4),
    rt_t_task(R, Out4, [test_cmd-'echo it''s broken', dry_run- @(false)], P4, Q4),
    rt_t_state(R, S5), ( S5 == S4 -> G4 = same ; G4 = S5 ),
    rt_t_json(Out4, 'task.json', J4), rt_t_get(J4, [pass], T4), rt_t_get(Q4, [rolled_back], B4),
    rt_t_git(R, 'clean -fdq', _),
    check('an open quote is a failed test with a report, and the file is taken back',
          P4-G4-T4-B4, false-same-(@(false))-(@(true))),
    forall(member(Par-L, [(@(false))-'an open quote in one check of the matrix fails that check alone',
                          (@(true))-'the same side by side']),
           ( rt_t_task(R, Out, [acceptance-['echo it''s broken', 'exit 3', true], acceptance_parallel-Par], P6, Q6),
             rt_t_rows(Q6, W6), findall(X-Y, member(row(_, _, X, Y), W6), Xs),
             ( Xs = [0-_, N-_, 3-_, 0-_], integer(N), N > 0 -> G6 = own_exits ; G6 = W6 ),
             check(L, P6-G6, false-own_exits) )),
    rt_t_task(R, Out, [test_cmd-'x=''a b''\n[ "$x" = "a b" ] || exit 9\nprintf ''%s\\n'' "said \\"$x\\""\nexit 7'], P7, Q7),
    rt_t_get(Q7, [test, exit], X7), rt_t_get(Q7, [test, log_tail], L7),
    check('a command of several lines with quotes: its exit status and its output', P7-X7-L7, false-7-'said "a b"\n'),
    setenv('CODING_ENDPOINT_TOKEN', 'not-a-secret'),
    rt_t_task(R, Out, [test_cmd-'test -z "$CODING_ENDPOINT_TOKEN"', acceptance-['test -z "$CODING_ENDPOINT_TOKEN"']], P8, _),
    unsetenv('CODING_ENDPOINT_TOKEN'),
    check('a test command sees no token of the endpoint', P8, true),
    get_time(T3), Wait is max(0, 3 - (T3 - T2)), sleep(Wait), rt_t_text(Late, L10),
    check('what the two that hung have started is stopped with them', L10, absent).

%% ---- the store of failing checks -------------------------------------------

rt_t_even(wrong, S) :- rt_t_sheets(positive_even, bool, 'n > 0', [2- @(true), 4- @(true), -3- @(false), 0- @(false)], S).
rt_t_even(right, S) :- rt_t_sheets(positive_even, bool, '(n > 0) and ((n rem 2) == 0)',
                                   [2- @(true), 4- @(true), -3- @(false), 0- @(false), 3- @(false)], S).

rt_t_stub(Sheets) :-
    json_codes(Sheets, Cs), atom_codes(A, Cs),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, A)).

rt_s_regression_store(Root) :-
    section('a repaired check goes to the store as it was expected'),
    rt_t_repo(Root, store, [], R), rt_t_path([Root, '/store.jsonl'], Store),
    Odd = 'python3 -B -c "import sys; sys.path.insert(0, ''src''); import positive_even; sys.exit(0 if positive_even.positive_even(3) else 1)"',
    Common = [id-'RG-1', prompt-'positive_even(n: int) -> bool: true when n is positive and even.',
              name-positive_even, paths-json([python-'src/positive_even.py']), test_repairs-1,
              acceptance-[json([name-'odd is refused', cmd-Odd, expect_exit-1])],
              regressions- @(true), regression_file-Store],
    rt_t_even(right, Right), rt_t_even(wrong, Wrong), rt_t_stub(Right),
    rt_t_path([Root, '/live.log'], Log), setenv('REASON_LIVE_LOG', Log),
    rt_t_path([Root, '/out-store-1'], Out1),
    rt_t_task(R, Out1, [sheets-Wrong|Common], P1, Q1),
    unsetenv('REASON_LIVE_LOG'),
    rt_t_get(Q1, [repairs, used], U1),
    check('a check that expects 1 and gets 0 is repaired', P1-U1, true-1),
    rt_t_text(Log, L1), rt_t_has(L1, 'EXPECTED EXIT: 1', H1), rt_t_has(L1, '\nEXIT: 0', H2),
    check('the repair is asked with the exit that was expected', H1-H2, yes-yes),
    rt_t_text(Store, S1), ( catch(json_parse(S1, Rec), _, fail) -> true ; Rec = S1 ),
    rt_t_get(Rec, [expect_exit], X1), rt_t_get(Rec, [exit], Y1),
    check('the store says what was expected and what came', X1-Y1, 1-0),
    retractall(reason_live_stub(_, _, _)),
    rt_t_path([Root, '/out-store-2'], Out2),
    rt_t_task(R, Out2, [sheets-Right|Common], P3, Q3), rt_t_rows(Q3, W3),
    rt_t_get(Q3, [regressions, loaded], N3),
    check('the right program passes the same task with the store', P3-N3-W3,
          true-1-[row(test_cmd, 0, 0, @(true)), row('odd is refused', 1, 1, @(true))]),
    % the time is over before a check has an exit
    rt_t_path([Root, '/store-late.jsonl'], Late), rt_t_path([Root, '/out-late'], Out4),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh4), rt_t_stub(Sh4),
    Limited = [test_repairs-1, acceptance-[true], regressions- @(true), regression_file-Late],
    rt_t_task(R, Out4, [test_cmd-'sleep 30', test_timeout-700|Limited], P4, Q4), retractall(reason_live_stub(_, _, _)),
    rt_t_get(Q4, [repairs, attempts], As4), findall(C4-X4, ( is_list(As4), member(A4, As4), rt_t_get(A4, [test, command], C4), rt_t_get(A4, [test, exit], X4) ), Asked4),
    check('where the time is over the repair is asked about the check that was at work', P4-Asked4, false-['sleep 30'-124]),
    rt_t_task(R, Out4, [test_timeout-4000|Limited], P5, Q5), rt_t_rows(Q5, W5),
    check('and the next good run is held to no script of that run', P5-W5, true-[row(test_cmd, 0, 0, @(true)), row(check, 0, 0, @(true))]).

%% ---- the semantic review ------------------------------------------------------

rt_s_semantic_review(Root) :-
    section('the semantic review of a repository task'),
    Own = 'python3 -B -c "import sys; sys.path.insert(0, ''src''); import core; assert core.x == 1"',
    rt_t_repo(Root, sem, [], R), rt_t_path([Root, '/out-sem'], Out),
    rt_t_task(R, Out, [sheets-json([functions-[]]), test_cmd-Own], P1, _),
    workflow_semantic_review_run(Out, [], wp_report(V1, Q1, _, _, _, _)),
    rt_t_get(Q1, [status], S1), rt_t_get(Q1, [independent_oracle], O1), rt_t_get(Q1, [external_acceptance], A1),
    check('a run that delivered nothing is rejected, though the tests of the repository pass',
          P1-V1-S1-O1-A1, false-false-rejected-(@(false))-failed),
    % a test that calls the new function: one that passes without it is no oracle
    New = 'PYTHONPATH=src python3 -B -c "import core, double; assert core.x == 1 and double.double(4) == 8"',
    rt_t_path([Root, '/out-sem2'], Out2),
    rt_t_task(R, Out2, [test_cmd-New, review_gate-default], P2, _),
    workflow_semantic_review_run(Out2, [], wp_report(V2, Q2, _, _, _, _)),
    rt_t_get(Q2, [status], S2), rt_t_get(Q2, [independent_oracle], O2),
    check('an accepted run is verified by running its tests again', P2-V2-S2-O2,
          true-true-externally_verified-(@(true))).

%% ---- the board of open items --------------------------------------------------

rt_s_board(Root) :-
    section('an item of the board is its whole text'),
    Board = '---\ntitle: open work\n---\n\n**Read this first.** The items are in order of weight.\n\n- Add double to the library\n\n  It must raise an error for a negative number.\n\n  - and accept zero\n- Fix the parser. The command that shows it:\n\n  ```sh\n  - this line is inside a code block\n  ```\n\n  It prints nothing.\n\nA paragraph of its own.\n\n```\n- no item\n```\n\n* The last one\n',
    rt_t_write(Root, 'board/NOTDONE.md', Board), rt_t_path([Root, '/board/NOTDONE.md'], F),
    rt_t_items(F, Is1),
    check('the items, their places and their texts', Is1,
          [item(1, 7, 5, 'Add double to the library', '- Add double to the library\n\n  It must raise an error for a negative number.\n\n  - and accept zero'),
           item(2, 12, 7, 'Fix the parser. The command that shows it:', '- Fix the parser. The command that shows it:\n\n  ```sh\n  - this line is inside a code block\n  ```\n\n  It prints nothing.'),
           item(3, 26, 1, 'The last one', '* The last one')]),
    % a bullet in the first column ends the item above, whatever block of it stands open
    rt_t_write(Root, 'board/code.md', '- one\n  ```f(X)``` and see\n- two\n  ```\n  code\n- three\n```g(X)``` in a paragraph\n- four\n~~~~\n- no item\n```\n~~~\n~~~~\n- five\n* * *\n- - -\n'),
    rt_t_path([Root, '/board/code.md'], FC), rt_t_items(FC, IsC), findall(T-N, member(item(_, _, N, T, _), IsC), TsC),
    check('code inside a line opens no block, a block ends at its own mark, and a rule is no item', TsC,
          [one-2, two-3, three-2, four-1, five-1]),
    rt_t_write(Root, 'board/lazy.md', '- Add double\nto the library,\n**with a test**\n- Next\n\n  ```\n  code\n  ```\nA paragraph of its own.\n- Third\n# Heading\n- Fourth\n1. a number\n- Fifth\n***\n- Sixth\n\nAnother paragraph.\n'),
    rt_t_path([Root, '/board/lazy.md'], FL), rt_t_items(FL, IsL), findall(N-X, member(item(_, _, N, _, X), IsL), XsL),
    check('a line that goes on with the paragraph of an item is its text, a block of its own is not', XsL,
          [3-'- Add double\nto the library,\n**with a test**', 5-'- Next\n\n  ```\n  code\n  ```', 1-'- Third', 1-'- Fourth', 1-'- Fifth', 1-'- Sixth']),
    rt_t_path(['\xFEFF\', '- First\n- Second\n'], Marked),
    rt_t_write(Root, 'board/marked.md', Marked), rt_t_path([Root, '/board/marked.md'], F2),
    rt_t_items(F2, Is2),
    check('a byte order mark hides no item', Is2, [item(1, 1, 1, 'First', '- First'), item(2, 2, 1, 'Second', '- Second')]),
    rt_t_repo(Root, boardrepo, ['NOTDONE.md'-Board], R), rt_t_path([Root, '/out-board'], Out),
    rt_t_task(R, Out, [objective-'', prompt-'', select-'add double'], P3, Q3),
    rt_t_get(Q3, [tasks], Ts3), ( Ts3 = [T3|_] -> rt_t_get(T3, [prompt], Pr3) ; Pr3 = Ts3 ),
    check('the whole item is the prompt of its task', P3-Pr3,
          true-'Add double to the library\n\n  It must raise an error for a negative number.\n\n  - and accept zero'),
    rt_t_repo(Root, boardtext, ['NOTDONE.md'-'- Something else\n- double(n: int) -> int: twice n.\n'], R12), rt_t_path([Root, '/out-boardtext'], Out12),
    rt_t_task(R12, Out12, [objective-'Do the second one', prompt-default, select_index-2], P12, Q12), rt_t_get(Q12, [tasks], Ts12),
    ( Ts12 = [T12|_] -> rt_t_get(T12, [prompt], Pr12) ; Pr12 = Ts12 ), rt_t_get(Q12, [objective], O12),
    check('so it is where the spec has an objective of its own', P12-Pr12-O12, true-'double(n: int) -> int: twice n.'-'Do the second one'),
    rt_t_sheets(triple, int, 'n * 3', [2-6, -3 - -9], Sh13),
    rt_t_task(R12, Out12, [objective-default, prompt-default, name-default, paths-default, select_index-2, sheets-Sh13], P13, Q13), rt_t_get(Q13, [error], E13), rt_t_has(E13, 'no function double', H13),
    check('an item that names its function passes with that function alone', P13-H13, false-yes),
    rt_t_board([file(F2), action(select), query(second), index(1)], S4), rt_t_board([file(F2), action(select), query(second), index(2)], S5),
    rt_t_board([file(F2), action(select), index(2), id(none)], S6),
    check('selectors that stand together name one item or none', S4-S5-S6, no('NOTDONE selection was not found')-'Second'-no('NOTDONE selection was not found')),
    rt_t_board([file(F2), action(select), index('2')], S7), rt_t_board([file(F2), action(select), index(-1)], S8),
    check('an index that is no number of an item is refused', S7-S8, no('index must be an integer of 1 or more')-no('index must be an integer of 1 or more')),
    numlist(1, 3000, Ns), findall(Line, ( member(_, Ns), Line = '  a line of the log of the build\n' ), Log), rt_t_path(['- one\n- big\n'|Log], Big0), rt_t_path([Big0, '- three\n'], Big),
    rt_t_write(Root, 'board/big.md', Big), rt_t_path([Root, '/board/big.md'], FB), rt_t_board([file(FB), action(select), query(three)], S9),
    check('an item of 100 KB is an item', S9, three),
    write_file_from_codes(FB, [0xFF, 0xFE, 0'-, 0, 0'\s, 0, 0'a, 0, 0'\n, 0]), rt_t_board([file(FB), action(list)], S10),
    check('a board that is no UTF-8 text is not read as an empty one', S10, no('NOTDONE file is not a UTF-8 text')),
    rt_t_path([Root, '/out-noboard'], Out11), rt_t_path([Out11, '/summary.json'], Sum11), rt_t_mkdir(Sum11),
    rt_t_board([file(F2), action(select), index(1), out(Out11)], S11), ( S11 = no(E11) -> rt_t_has(E11, 'summary.json cannot be written', H11) ; H11 = S11 ),
    check('a summary that cannot be written is a report with the reason', H11, yes).

%% The title of the item that the board selects, or no(Error).
rt_t_board(Options, Title) :-
    (   catch(workflow_notdone_run(Options, wp_report(P, Q, _, _, _, _)), E, true)
    ->  (   nonvar(E) -> Title = raised(E)
        ;   P == true -> rt_t_get(Q, [selected, title], Title)
        ;   rt_t_get(Q, [error], Why), Title = no(Why)
        )
    ;   Title = no_report
    ).

rt_t_items(File, Items) :-
    workflow_notdone_run([file(File), action(list)], wp_report(_, Q, _, _, _, _)),
    rt_t_get(Q, [items], Js),
    findall(item(I, L, N, T, X), ( member(J, Js), rt_t_get(J, [index], I), rt_t_get(J, [line], L),
                                   rt_t_get(J, [lines], N), rt_t_get(J, [title], T), rt_t_get(J, [text], X) ), Items).

%% ---- a task that fails before it writes -----------------------------------------

rt_s_plan_failure(Root) :-
    section('a task whose knowledge is refused has a report with the reason'),
    rt_t_repo(Root, plan, [], R), rt_t_path([Root, '/plan-history.jsonl'], Hist),
    forall(nth1(I, ['sheets with no function'-[sheets-json([functions-[]])]-functions,
                    'a task with no prompt'-[prompt-'', tasks-[json([name-double])]]-prompt,
                    'paths that are no object'-[paths-'src/double.py']-path,
                    'a path with ..'-[paths-json([python-'../double.py'])]-path,
                    'a file that is there with another text'-[paths-json([python-'src/core.py'])]-'src/core.py'], L-Fields-Why),
           ( rt_t_path([Root, '/out-plan-', I], Out),
             rt_t_task(R, Out, Fields, [history_file(Hist), cache(off)], P, Q),
             rt_t_get(Q, [error], E), rt_t_has(E, Why, H), rt_t_json(Out, 'task.json', J),
             rt_t_get(J, [error], E1), ( E1 == E -> Same = same ; Same = E1 ),
             check(L, P-H-Same, false-yes-same) )),
    rt_t_path([Root, '/out-plan2'], Out2),
    rt_t_task(R, Out2, [sheets-json([functions-[]]), review_gate-default], [history_file(Hist), cache(off)], P2, Q2),
    rt_t_json(Out2, 'review.json', V2), rt_t_get(V2, [pass], VP2), rt_t_get(Q2, [review, verdict], RV2),
    rt_t_get(Q2, [tasks_completed], N2), rt_t_get(Q2, [tasks_requested], M2), rt_t_get(Q2, [error], E2), rt_t_has(E2, functions, H2),
    check('the review gate rejects it with the same reason, and it is not counted as completed', P2-VP2-RV2-N2-M2-H2,
          false-(@(false))-rejected-0-1-yes),
    rt_t_task(R, Out2, [sheets-json([functions-[]])], P3, Q3),
    rt_t_get(Q3, [tasks_completed], N3), rt_t_get(Q3, [tasks_requested], M3),
    check('without the gate it is not counted either', P3-N3-M3, false-0-1),
    rt_t_text(Hist, HT), atomic_list_concat(HLines, '\n', HT),
    findall(HL, ( member(HL, HLines), HL \== '', json_parse(HL, HJ), rt_t_get(HJ, [kind], 'repo-task') ), HRows),
    length(HRows, HN),
    check('each of the six has its record in the history', HN, 6).

%% ---- a commit that the repository refuses --------------------------------------------

rt_t_hook(Repo, Text) :-
    rt_t_write(Repo, '.git/hooks/pre-commit', Text),
    format(atom(C), 'chmod +x ''~w/.git/hooks/pre-commit''', [Repo]), shell(C, _, 0).

rt_s_refused_commit(Root) :-
    section('a commit that the hooks of the repository refuse or change'),
    rt_t_repo(Root, hook, [], R), rt_t_path([Root, '/out-hook'], Out),
    rt_t_hook(R, '#!/bin/sh\necho "policy: no commits here"\nexit 1\n'),
    rt_t_state(R, S0), Deliver = [dry_run- @(false), commit_message-'Add double'], Gated = [review_gate- @(true)|Deliver],
    forall(member(Gate-L-L1, [(@(true))-'a refused commit is taken back: no file and no change of the index'-'the error is what the hook said',
                              (@(false))-'the same without the review gate'-'and so is its error']),
           ( rt_t_task(R, Out, [review_gate-Gate|Deliver], P, Q),
             rt_t_state(R, S1), ( S1 == S0 -> G = same ; G = S1 ), rt_t_get(Q, [rolled_back], B),
             check(L, P-G-B, false-same-(@(true))),
             rt_t_get(Q, [error], E), rt_t_has(E, 'policy: no commits here', H), check(L1, H, yes),
             rt_t_reset(R, S0) )),
    rt_t_repo(Root, hook2, [], R2), rt_t_state(R2, S2),
    rt_t_hook(R2, '#!/bin/sh\necho "# formatted" >> src/core.py\necho "files were modified by this hook"\nexit 1\n'),
    findall(P2-G2, ( member(Gate2, [@(true), @(false)]),
                     rt_t_task(R2, Out, [review_gate-Gate2, paths-json([python-'src/core.py']), embed- @(true)|Deliver], P2, _),
                     rt_t_state(R2, S22), ( S22 == S2 -> G2 = same ; G2 = S22 ), rt_t_reset(R2, S2) ), Rs2),
    check('so is one into a tracked file, by a hook that changes the file first', Rs2, [false-same, false-same]),
    rt_t_repo(Root, hook3, [], R3), rt_t_path([Root, '/out-hook3'], Out3),
    rt_t_hook(R3, '#!/bin/sh\nfor f in $(git diff --cached --name-only); do echo "# formatted" >> "$f"; git add "$f"; done\n'),
    rt_t_task(R3, Out3, Gated, P3, Q3), rt_t_get(Q3, [error], E3), ( E3 == '' -> Said3 = nothing ; Said3 = reason ),
    rt_t_json(Out3, 'task.json', J3), rt_t_get(J3, [pass], JP3), rt_t_get(J3, [error], JE3),
    rt_t_get(J3, [review, verdict], V3), ( JE3 == E3 -> Same3 = same ; Same3 = JE3 ),
    check('a hook that changes the file: the report and the closure say the same, with the reason',
          P3-Said3-JP3-Same3-V3, false-reason-(@(false))-same-rejected),
    rt_t_repo(Root, hook4, [], R4), rt_t_path([Root, '/out-hook4'], Out4),
    rt_t_hook(R4, '#!/bin/sh\nexit 0\n'),
    rt_t_task(R4, Out4, Gated, P4, Q4), rt_t_get(Q4, [git_committed], C4), rt_t_get(Q4, [review, accepted], A4),
    rt_t_git(R4, 'status --porcelain', S4),
    check('a hook that agrees: committed and accepted', P4-C4-A4-S4, true-(@(true))-(@(true))-'').

rt_s_commit_evidence(Root) :-
    section('the evidence says what became of a commit that was asked for, with the gate as without it'),
    rt_t_repo(Root, evidence, ['.gitignore'-'made/\n'], R), rt_t_state(R, S0), rt_t_path([Root, '/out-evidence'], Out),
    rt_t_repo(Root, evidence2, [], R2), rt_t_hook(R2, '#!/bin/sh\necho "policy: no commits here"\nexit 1\n'), rt_t_state(R2, S2),
    rt_t_repo(Root, evidence3, [], R3), rt_t_task(R3, Out, [dry_run- @(false)], P3, _), rt_t_commit(R3, double), rt_t_state(R3, S3),
    Made = [paths-json([python-'made/double.py'])], rt_t_task(R, Out, [dry_run- @(false)|Made], P0, _),
    check('the runs before', P3-P0, true-true),
    forall(member(c(L, Repo, State, Fields, Pass, Status), [c('the tests fail: it is not tried', R, S0, [test_cmd-false], false, not_attempted),
                                                            c('a hook refuses it', R2, S2, [], false, commit_failed),
                                                            c('git ignores the file, which was there already', R, S0, Made, false, commit_failed),
                                                            c('it is made', R, S0, [], true, committed),
                                                            c('the file is in the last commit already', R3, S3, [], true, no_changes)]),
           ( findall([P, Asked, Said, N], ( member(Gate, [@(true), @(false)]),
                                            rt_t_task(Repo, Out, [review_gate-Gate, dry_run- @(false), commit_message-'Add double'|Fields], P, _), rt_t_reset(Repo, State),
                                            rt_t_json(Out, 'git.json', J), rt_t_get(J, [requested], Asked), rt_t_get(J, [status], Said),
                                            findall(F, ( member(F, ['report.json', 'task.json']), rt_t_json(Out, F, JF), rt_t_get(JF, [git], J) ), N) ), Got),
             check(L, Got, [[Pass, @(true), Status, ['report.json', 'task.json']], [Pass, @(true), Status, ['report.json', 'task.json']]]) )).

%% ---- a directory used again ----------------------------------------------------------------

rt_s_used_directory(Root) :-
    section('a directory used again shows nothing of the run before'),
    rt_t_repo(Root, used, [], R), rt_t_path([Root, '/out-used'], Out),
    rt_t_path([Root, '/used-history.jsonl'], Hist), rt_t_path([Root, '/used-store.jsonl'], Store),
    Two = [acceptance-[json([name-unit, cmd-true]), json([name-lint, cmd-true])]],
    rt_t_task(R, Out, Two, P1, Q1), rt_t_get(Q1, [acceptance_pass], A1),
    check('a run with two checks passes', P1-A1, true-(@(true))),
    rt_t_task(R, Out, [test_cmd-'sleep 30', test_timeout-700, regressions- @(true), regression_file-Store|Two],
              [history_file(Hist), cache(off)], P2, Q2),
    rt_t_get(Q2, [acceptance_pass], A2), rt_t_rows(Q2, W2),
    rt_t_text(Hist, HT), rt_t_has(HT, '"acceptance_pass":true', H2), rt_t_text(Store, S2),
    check('a check that did not run has not passed, and is no failing check for the store',
          P2-A2-W2-H2-S2,
          false-(@(false))-[row(test_cmd, 0, not_run, @(false)), row(unit, 0, not_run, @(false)), row(lint, 0, not_run, @(false))]-no(HT)-absent),
    rt_t_task(R, Out, [review_gate-default], P3, _),
    workflow_semantic_review_run(Out, [], _),
    rt_t_task(R, Out, [sheets-json([functions-[]])], P4, Q4), rt_t_get(Q4, [patch, bytes], B4),
    findall(N, ( member(N, ['review.json', 'gate_review.json', 'semantic_review.json',
                            'tasks/task-1/workspace_verification.json']),
                 rt_t_json(Out, N, J4), J4 \== absent ), Old4),
    check('a task that begins and fails has no review, patch and verification of the run before', P3-P4-B4-Old4, true-false-0-[]),
    rt_t_path([Root, '/out-manifest'], OutM),
    Manifest = [manifest- @(true), review_gate-default],
    rt_t_task(R, OutM, Manifest, P5, _), rt_t_task(R, OutM, Manifest, P6, Q6),
    rt_t_get(Q6, [manifest, created], M6),
    check('a good task with a manifest passes twice', P5-P6-M6, true-true-(@(true))),
    % what a refused task leaves, one that is killed as it begins, and one that has fewer tasks than the one before
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh8), rt_t_sheets(triple, int, 'n * 3', [2-6, -3 - -9], Sh9), Core = [paths-json([python-'src/core.py']), embed- @(true)],
    D8 = [prompt-'double(n: int) -> int: twice n.', name-double, method-plan, sheets-Sh8, targets-[python]],
    T8 = [prompt-'triple(n: int) -> int: three times n.', name-triple, method-plan, sheets-Sh9, targets-[python]], append(T8, Core, C8),
    findall(W8-P8, ( member(W8, [refused, begun, fewer]), rt_t_path([Root, '/out-other-', W8], Out8),
                     (   W8 == refused
                     ->  rt_t_write(R, 'src/core.py', 'x = 3\n'), rt_t_task(R, Out8, [], _, _), rt_t_git(R, 'checkout -q -- .', _)
                     ;   W8 == begun
                     ->  rt_t_task(R, Out8, Core, _, _), rt_take_out_dir(Out8, [pass- @(false), error-'the run has not ended']), rt_forget_last_run(Out8)
                     ;   rt_t_task(R, Out8, [tasks-[json(D8), json(C8)]], _, _), rt_t_task(R, Out8, [], _, _)
                     ),
                     rt_t_path([Out8, '-ws'], Ws8), rt_t_mkdir(Ws8),
                     catch(workflow_bundle_run(json([tasks-[json(D8), json(T8)]]), [out(Out8), write_dir(Ws8), history_file(off), cache(off)], wp_report(P8, _, _, _, _, _)), wp_bad_paths(P8), true) ), Bs8),
    check('a bundle takes the directory of a task that was refused, of one that was killed as it began, and of one that had fewer tasks than the one before', Bs8,
          [refused-true, begun-true, fewer-true]),
    % a campaign names the directories of its tasks itself, and is run again into them
    rt_t_spec(R, [], Spec7), rt_t_path([Root, '/out-campaign'], Out7), rt_t_path([Out7, '/runs/run-1/task-1'], D7),
    findall(P7-E7-V7, ( member(Text7, ['x = 1\n', 'x = 2\n']), rt_t_write(R, 'src/core.py', Text7),
                        workflow_campaign_run(json([tasks-[Spec7], review- @(true)]), [out(Out7), history_file(off)], wp_report(_, Q7, _, _, _, _)),
                        rt_t_get(Q7, [rows], [Row7]), rt_t_get(Row7, [pass], P7), rt_t_get(Row7, [review_pass], V7),
                        rt_t_json(D7, 'task.json', J7), rt_t_get(J7, [error], E7) ), Rs7),
    check('the directory of a campaign shows the refusal of its task, and not the run before', Rs7,
          [(@(true))-''-(@(true)), (@(false))-'dry_run requires a clean repository working tree'-(@(false))]).

%% ---- a run that was killed --------------------------------------------------------------------------

rt_s_killed_run(Root) :-
    section('a run that was killed has the only copy of what it replaced'),
    User = 'the user wrote this, and has not committed it\n',
    rt_t_repo(Root, killed, [], R), rt_t_write(R, 'src/double.py', User), rt_t_path([R, '/src/double.py'], F),
    rt_t_path([Root, '/out-killed'], Out), rt_t_path([Root, '/killed.pid'], Pid), cocolog(Exe),
    Replace = [dry_run- @(false), replace- @(true)], format(atom(Kill), 'kill -9 $(cat ''~w'')', [Pid]),
    rt_t_spec(R, [test_cmd-Kill|Replace], Spec), json_codes(Spec, SpecCs), atom_codes(SpecA, SpecCs), rt_t_write(Root, 'killed.json', SpecA),
    format(atom(Run), 'echo $$ > ''~w''; exec ''~w'' -s coding/workflow/bugyguard_task.pl -- --file ''~w/killed.json'' --out ''~w'' --no-history --no-cache > /dev/null 2>&1',
           [Pid, Exe, Root, Out]),
    shell(Run, _, X1), ( X1 >= 128 -> Y1 = killed ; Y1 = X1 ), rt_t_text(F, T1), rt_t_has(T1, 'def double', H1),
    check('it is killed while its test is at work', Y1-H1, killed-yes),
    % the same, killed after its tests: the report of the bundle is there then
    rt_t_path([Root, '/out-killed-late'], Late), format(atom(Copy), 'cp -a ''~w'' ''~w''', [Out, Late]), shell(Copy, _, 0),
    rt_t_write(Late, 'report.json', '{"tool":"bugyguard","kind":"bundle","pass":true}\n'),
    rt_t_path([Root, '/out-killed-bundle'], Late2), format(atom(Copy2), 'cp -a ''~w'' ''~w''', [Late, Late2]), shell(Copy2, _, 0),
    rt_t_path([Root, '/out-killed-campaign'], Late3), format(atom(Copy3), 'cp -a ''~w'' ''~w''', [Late, Late3]), shell(Copy3, _, 0),
    forall(member(Dir-L, [Out-'the next run into its directory keeps that copy', Late-'so it does where the tests were over']),
           ( rt_t_task(R, Dir, Replace, P, _), rt_t_path([Dir, '/tasks/task-1/backup.bak/src/double.py'], Kept), rt_t_kept(Kept, User, K),
             check(L, P-K, true-same) )),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sheets2),
    workflow_bundle_run(json([tasks-[json([prompt-'double(n: int) -> int: twice n.', name-double, method-plan, sheets-Sheets2, targets-[python],
                                           paths-json([python-'src/double.py']), replace- @(true)])]]),
                        [out(Late2), write_dir(R), history_file(off), cache(off)], wp_report(P2, _, _, _, _, _)),
    rt_t_path([Late2, '/tasks/task-1/backup.bak/src/double.py'], Kept2), rt_t_kept(Kept2, User, K2),
    check('and so does a bundle that comes next', P2-K2, true-same),
    workflow_campaign_run(json([name-between, review- @(false), tasks-[json([kind-prompt, name-double, prompt-'double(n: int) -> int: twice n.', method-plan, repairs-0, targets-[python], sheets-Sheets2])]]),
                          [out(Late3), history_file(off)], wp_report(P3m, _, _, _, _, _)),
    rt_t_task(R, Late3, Replace, P4m, _), rt_t_path([Late3, '/tasks/task-1/backup.bak/src/double.py'], Kept3m), rt_t_kept(Kept3m, User, K3m),
    check('a campaign that runs there before the next task loses it no more', P3m-P4m-K3m, true-true-same),
    % while the gate is at work the closure is there, and has no review yet
    rt_t_path([Root, '/out-killed-gate'], Gate), rt_t_write(R, 'src/double.py', User), rt_t_task(R, Gate, [review_gate-default|Replace], P3, _),
    rt_t_json(Gate, 'task.json', json(Ps3)), findall(K3-V3, ( member(K3-V3, Ps3), K3 \== review ), Qs3), json_codes(json(Qs3), Cs3), atom_codes(A3, Cs3),
    rt_t_write(Gate, 'task.json', A3),
    rt_t_task(R, Gate, Replace, P4, _), rt_t_path([Gate, '/tasks/task-1/backup.bak/src/double.py'], Kept4), rt_t_kept(Kept4, User, K4),
    check('so does a task after one that was killed in its review gate', P3-P4-K4, true-true-same),
    rt_t_write(R, 'src/double.py', User), rt_t_task(R, Gate, [review_gate-default|Replace], P5, _), rt_t_task(R, Gate, Replace, P6, _),
    rt_t_path([Gate, '/tasks/task-1'], Names6), rt_t_names(Names6, Ns6), findall(N6, ( member(N6, Ns6), sub_atom(N6, 0, _, _, backup) ), Bs6),
    check('a task whose gate has ended has nothing to keep', P5-P6-Bs6, true-true-[backup, 'backup.bak', 'backup.json']).

%% ---- an edit while the model is asked ------------------------------------------------------------

rt_s_edit_while_asked(Root) :-
    section('a repair gives the files back once, and they are the user''s while the model is asked'),
    rt_t_repo(Root, asked, [], R), rt_t_state(R, S0), rt_t_path([R, '/src/core.py'], F), rt_t_path([Root, '/out-asked'], Out),
    rt_t_sheets(double, int, 'n * 3', [2-6, -3 - -9], Wrong), rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Right),
    Fields = [sheets-Wrong, paths-json([python-'src/core.py']), embed- @(true), test_repairs-1, dry_run- @(false), commit_message-'Add double',
              test_cmd-'python3 -B -c "import sys; sys.path.insert(0, ''src''); import core; assert core.double(4) == 8"'],
    rt_t_stub(Right), rt_t_task(R, Out, Fields, P1, Q1), rt_t_get(Q1, [repairs, used], U1), rt_t_path([Out, '/backup'], Kept), rt_t_names(Kept, K1),
    check('a repair puts no text aside that nobody changed', P1-U1-K1, true-1-absent),
    rt_t_reset(R, S0), Edited = 'x = 1\ny = 2   # unfinished\n', json_codes(Right, RightCs), atom_codes(RightA, RightCs),
    retractall(reason_live_stub(_, _, _)),
    assertz((reason_live_stub('TEST REPAIR REQUEST', workflow_test_repair, RightA) :- rt_t_write(R, 'src/core.py', Edited))),
    findall(P2-K2-H2, ( member(Gate, [@(true), @(false)]), rt_t_task(R, Out, [review_gate-Gate|Fields], P2, Q2), rt_t_kept(F, Edited, K2),
                        rt_t_get(Q2, [error], E2), rt_t_has(E2, 'changes of your own', H2), rt_t_reset(R, S0) ), Rs2),
    retractall(reason_live_stub(_, _, _)),
    check('an edit that is saved meanwhile stays in its file, and the commit that would hold it is refused', Rs2, [false-same-yes, false-same-yes]).

%% ---- what has changed in the target --------------------------------------------------------------

rt_s_unchanged(Root) :-
    section('a target where a file of the run stands has changed, whatever git shows of it'),
    rt_t_repo(Root, unchanged, ['.gitignore'-'made/\n'], R), rt_t_path([Root, '/out-unchanged'], Out),
    rt_t_write(R, 'src/core.py', 'x = 1   # an edit\n'), rt_t_write(R, 'new/note.txt', 'a note\n'),
    forall(member(L-Path, ['a file that has an edit of the user'-'src/core.py', 'a file in a directory that git does not know'-'new/double.py',
                           'a file that git ignores'-'made/double.py']),
           ( Fields = [dry_run- @(false), embed- @(true), paths-json([python-Path])],
             findall(P-U, ( member(Cmd, [false, true, true]), rt_t_task(R, Out, [test_cmd-Cmd|Fields], P, Q), rt_t_get(Q, [target_unchanged], U) ), Us),
             check(L, Us, [false-(@(true)), true-(@(false)), true-(@(true))]) )).

%% ---- the user's own edit ------------------------------------------------------------------------

rt_s_users_edit(Root) :-
    section('an edit of the user is never committed for him'),
    rt_t_repo(Root, edit, [], R), rt_t_path([Root, '/out-edit'], Out),
    Embed = [paths-json([python-'src/core.py']), embed- @(true), dry_run- @(false), commit_message-'Add double', review_gate- @(true)],
    rt_t_path([R, '/src/core.py'], F), Edited = 'x = 1\ny = 2   # unfinished\n',
    rt_t_write(R, 'src/core.py', Edited), rt_t_state(R, S0),
    rt_t_task(R, Out, Embed, P1, Q1), rt_t_kept(F, Edited, K1), rt_t_state(R, S1), ( S1 == S0 -> G1 = same ; G1 = S1 ),
    rt_t_get(Q1, [error], E1), rt_t_has(E1, 'src/core.py', H1),
    check('a commit into a file with an edit is refused, and the edit stays', P1-K1-G1-H1, false-same-same-yes),
    rt_t_reset(R, S0), rt_t_write(R, 'src/core.py', Edited),
    rt_t_task(R, Out, [paths-json([python-'src/new.py']), dry_run- @(false)], P2, Q2), rt_t_get(Q2, [status_before], B2),
    check('status_before says that the edit is not staged', P2-B2, true-[' M src/core.py']),
    rt_t_reset(R, S0),
    rt_t_task(R, Out, Embed, P3, Q3), rt_t_get(Q3, [git_committed], C3), rt_t_text(F, T3),
    rt_t_has(T3, 'x = 1\n', H3), rt_t_has(T3, '# bugyguard:begin double\n', M3), rt_t_git(R, 'status --porcelain', S3),
    rt_t_git(R, 'show --format= --name-only HEAD', N3),
    check('an ordinary embed keeps the text of the file and commits it alone', P3-C3-H3-M3-S3-N3,
          true-(@(true))-yes-yes-''-'src/core.py'),
    rt_t_reset(R, S0), rt_t_write(R, 'src/mine.py', 'z = 3\n'), rt_t_git(R, 'add src/mine.py', _),
    rt_t_task(R, Out, Embed, P4, _), rt_t_git(R, 'status --porcelain', S4), rt_t_git(R, 'show --format= --name-only HEAD', N4),
    check('another file that the user has staged stays staged, and out of the commit', P4-S4-N4, true-'A  src/mine.py'-'src/core.py').

%% ---- the patch programs ----------------------------------------------------------------------------

rt_s_patch_programs(Root) :-
    section('the programs that apply a patch read the same guards and names'),
    rt_t_repo(Root, patch, [], R), rt_t_state(R, S0), rt_t_path([Root, '/out-patch'], Run),
    rt_t_task(R, Run, [write_dir-src, paths-json([python-'double.py'])], P1, Q1),
    rt_t_json(Run, 'task.json', T1), rt_t_json(Run, 'charter.json', C1),
    findall(W1-K1, ( member(W1-J1, [closure-T1, charter-C1, quality-Q1]),
                     member(K1, [dry_run, target_unchanged, work_repo, workspace, target_workspace, patch_apply_dir, git_committed]),
                     rt_t_get(J1, [K1], missing) ), Missing1),
    check('closure, charter and quality have the fields that the document names', Missing1, [charter-git_committed]),
    rt_t_path([Root, '/out-apply'], Out), rt_t_path([R, '/'], Slash),
    findall(W-V, ( member(W-Vs, [one-['"dry_run":true,"preview":false', '"dry_run":null', '"dry_run":"TRUE"',
                                      '"dry_run":false,"preview":true'],
                                 batch-['"dry_run":true,"preview":false', '"dry_run":1']]),
                   member(V, Vs),
                   rt_t_apply(W, Run, R, Out, V, Pass2), rt_t_state(R, S2),
                   ( memberchk(V, ['"dry_run":"TRUE"', '"dry_run":1']) -> Want2 = false ; Want2 = true ),
                   \+ ( Pass2 == Want2, S2 == S0 ), rt_t_reset(R, S0) ), Bad2),
    check('a dry_run that is no explicit false writes nothing in the target, and one that is no switch is refused', P1-Bad2, true-[]),
    findall(W-Pass3-G3, ( member(W, [one, batch]), rt_t_apply(W, Run, Slash, Out, '"dry_run":false', Pass3),
                          rt_t_git(R, 'status --porcelain --untracked-files=all', G3), rt_t_reset(R, S0) ), Rs3),
    check('"dry_run": false applies it, the repository written with a slash at its end', Rs3,
          [one-true-'?? src/double.py', batch-true-'?? src/double.py']),
    rt_t_apply(one, Run, Slash, Out, '"dry_run":true', Pass4),
    check('and a dry run of a repository written so passes', Pass4, true),
    findall(W5-Pass5, ( member(W5, [one, batch]), rt_t_apply(W5, Run, R, Out, '"dry_run":true,"timeout_ms":"1500"', Pass5) ), Rs5),
    check('a time limit that is no number is refused by both', Rs5, [one-false, batch-false]),
    % the patch of a delivery, whose workspace was a directory of the repository, in another clone of it
    rt_t_path([Root, '/out-direct'], Run6), rt_t_path([R, '/src'], Src6), rt_t_path([Root, '/other'], R6),
    format(atom(Clone6), 'git clone -q ''~w'' ''~w''', [R, R6]), shell(Clone6, _, 0),
    findall(L6-D6-Pass6-G6, ( member(L6-Fields6, [write_dir-[write_dir-src], repo-[repo-Src6]]),
                              rt_t_task(R, Run6, [dry_run- @(false), paths-json([python-'double.py'])|Fields6], _, Q6), rt_t_get(Q6, [patch_apply_dir], D6),
                              rt_t_apply(one, Run6, R6, Out, '"dry_run":false', Pass6), rt_t_git(R6, 'status --porcelain --untracked-files=all', G6),
                              rt_t_reset(R, S0), rt_t_reset(R6, S0) ), Rs6),
    check('the patch of a delivery goes where its run wrote, also from a directory of the repository', Rs6,
          [write_dir-src-true-'?? src/double.py', repo-src-true-'?? src/double.py']),
    % to the root of the clone and to its directory src, which holds another src, as a project its package
    rt_t_write(R, 'src/src/core.py', 'y = 1\n'), rt_t_commit(R, inner), rt_t_state(R, S7),
    format(atom(Pull7), 'git -C ''~w'' pull -q', [R6]), shell(Pull7, _, 0), rt_t_state(R6, S8),
    findall(F7-Row7, ( member(Fields7-F7, [[write_dir-src, paths-json([python-'double.py'])]-'src/double.py', [repo-Src6, paths-json([python-'double.py'])]-'src/double.py',
                                           [write_dir-src]-'src/src/double.py', [repo-Src6]-'src/src/double.py']),
                       rt_t_task(R, Run6, [dry_run- @(false)|Fields7], _, _), atom_concat('?? ', F7, Want7),
                       ( member(To7, ['', '/src']), atom_concat(R6, To7, Target7),
                         rt_t_apply(one, Run6, Target7, Out, '"dry_run":false', Pass7), rt_t_git(R6, 'status --porcelain --untracked-files=all', G7),
                         rt_t_reset(R6, S8), \+ Pass7-G7 == true-Want7, Row7 = To7-Pass7-G7
                       ; rt_t_reset(R, S7), fail ) ), Bad7),
    check('and to the same place where the target is itself that directory of its repository', Bad7, []),
    rt_t_repo(Root, 'no-clone', ['src/src/core.py'-'y = 1\n'], R9), rt_t_state(R9, S9), atom_concat(R9, '/src', Src9),
    findall(L9-Pass9-G9, ( member(L9-Fields9, [write_dir-[write_dir-src], repo-[repo-Src6]]),
                           rt_t_task(R, Run6, [dry_run- @(false), paths-json([python-'double.py'])|Fields9], _, _),
                           rt_t_apply(one, Run6, Src9, Out, '"dry_run":false', Pass9), rt_t_git(R9, 'status --porcelain --untracked-files=all', G9),
                           rt_t_reset(R, S7), rt_t_reset(R9, S9) ), Rs9),
    check('a target that is no clone of the repository: as far below it as the source had it', Rs9,
          [write_dir-true-'?? src/src/double.py', repo-true-'?? src/double.py']).

rt_t_apply(How, Run, Repo, Out, Text, Pass) :-
    rt_t_fields(Text, Fields), Options = [out(Out), history_file(off)],
    (   How == one -> G = workflow_patch_apply(json([run-Run, repo-Repo, test_cmd-true|Fields]), Options, R)
    ;   G = workflow_patch_batch_run(json([runs-[Run], repo-Repo, test_cmd-true|Fields]), Options, R)
    ),
    ( catch(G, _, fail) -> R = wp_report(Pass, _, _, _, _, _) ; Pass = no_report ).

%% ---- the fields of a spec ------------------------------------------------------------------------------

rt_s_fields(Root) :-
    section('the fields of a spec are used, or refused by name'),
    rt_t_repo(Root, fields, ['NOTDONE.md'-'- Login page: the help text. See also: session timeout.\n- Session timeout is ignored\n'], R),
    rt_t_path([Root, '/out-fields'], Out),
    rt_t_path([R, '/NOTDONE.md'], NF), rt_t_ids(NF, [Id1, Id2]),
    forall(member(L-Fields, ['select and select_index that name two items'-[select-'Session timeout is ignored', select_index-1],
                             'select and select_id that name two items'-[select-'Session timeout is ignored', select_id-Id1],
                             'select_id and select_index that name two items'-[select_id-Id2, select_index-1]]),
           ( rt_t_task(R, Out, Fields, P1, Q1), rt_t_get(Q1, [error], E1), rt_t_has(E1, 'selection', H1),
             check(L, P1-H1, false-yes) )),
    rt_t_task(R, Out, [select-'session timeout is', select_index-2, select_id-Id2], P2, Q2), rt_t_get(Q2, [selection, index], I2),
    check('three selectors that name one item', P2-I2, true-2),
    forall(member(V, ['"select_index":"2"', '"select_index":-1', '"select_index":0']),
           ( rt_t_task(R, Out, V, P3, Q3), rt_t_get(Q3, [error], E3), rt_t_has(E3, 'select_index', H3),
             check(V, P3-H3, false-yes) )),
    rt_t_sheets(double, int, 'n * 2', [2-4, -3 - -6], Sh),
    Task = [prompt-'double(n: int) -> int: twice n.', name-double, method-plan, repairs-0, sheets-Sh],
    rt_t_state(R, S0),
    forall(member(L4-Fields4, ['"targets": "python"'-[targets-python],
                               '"targets": ["rust"]'-[targets-[rust]],
                               '"targets": ["python", "rust"]'-[targets-[python, rust]],
                               '"targets": "python" of one of the tasks'-[tasks-[json([targets-python|Task])]],
                               '"targets": ["rust"] of one of the tasks'-[tasks-[json([targets-[rust]|Task])]]]),
           ( rt_t_task(R, Out, [paths-json([]), dry_run- @(false), commit_message-'Add double'|Fields4], P4, Q4),
             rt_t_get(Q4, [error], E4), rt_t_has(E4, '"targets"', H4), rt_t_state(R, S4), ( S4 == S0 -> G4 = same ; G4 = S4 ),
             check(L4, P4-H4-G4, false-yes-same),
             rt_t_reset(R, S0) )),
    findall(K8-V8-P8-H8,
            ( member(K8-V8, [id-'["T"]', revision-'["0"]', commit_message-'["Add"]', write_dir-'["src"]', test_cmd-'["true"]', test_cmd-'"  "',
                             name-'5', repairs-'"3"', test_repairs-'"1"', random_cases-'-1', infer_seconds-'0', test_timeout-'"1500"',
                             method-'"plann"', paths-'{"pyton":"src/double.py"}', paths-'{"python":["src/double.py"]}',
                             tasks-'{"prompt":"x"}', tasks-'["x"]', regression_file-'5', history_file-'5']),
              rt_t_path(['"dry_run":false,"', K8, '":', V8], Text8), rt_t_task(R, Out, Text8, P8, Q8), rt_t_get(Q8, [error], E8),
              rt_t_path(['"', K8, '"'], Name8), rt_t_has(E8, Name8, H8), P8-H8 \== false-yes, rt_t_reset(R, S0) ), Bad8),
    rt_t_changed(R, S0, G8),
    check('a field of another kind is refused by its name, and nothing is written', Bad8-G8, []-same),
    rt_t_path([Root, '/ids.jsonl'], Ids),
    rt_t_task(R, Out, [id-5, regressions- @(true), regression_file-Ids, acceptance-['test -f five.txt']], P9, Q9), rt_t_get(Q9, [task_id], I9),
    rt_t_text(Ids, IdsT), ( catch(json_parse(IdsT, Rec9), _, fail) -> true ; Rec9 = IdsT ), rt_t_get(Rec9, [task_id], S9),
    rt_t_task(R, Out, [id-7, regressions- @(true), regression_file-Ids], P10, Q10), rt_t_get(Q10, [regressions, loaded], N10),
    check('an id may be a number: a failing check of task 5 is none of task 7', P9-I9-S9-P10-N10, false-'5'-'5'-true-0),
    rt_t_task(R, Out, [revision-12345], P11, Q11), rt_t_get(Q11, [error], E11),
    check('a revision that is a number is compared too', P11-E11, false-'repository revision does not match'),
    rt_t_path([Root, '/mine.jsonl'], Mine), rt_t_path([Root, '/default.jsonl'], Default), setenv('BUGYGUARD_HISTORY', Default),
    rt_t_spec(R, [history_file-Mine], Spec5), json_codes(Spec5, SpecCs5), atom_codes(SpecA5, SpecCs5),
    rt_t_write(Root, 'spec5.json', SpecA5),
    format(atom(Run5), '-s coding/workflow/bugyguard_task.pl -- --file ''~w/spec5.json'' --out ''~w'' --no-cache 2>&1', [Root, Out]),
    cocolog_run(Run5, Text5, X5), rt_t_lines(Mine, N5), rt_t_lines(Default, M5), rt_t_has(Text5, 'quality: pass=true', H5),
    unsetenv('BUGYGUARD_HISTORY'),
    check('the history file that the spec names gets the records, and no other file', X5-H5-N5-M5, 0-yes-3-0),
    cocolog_run('-s coding/workflow/bugyguard_task.pl 2>&1', Text6, X6), rt_t_has(Text6, '--file', H6),
    check('the command line with no --file says so', X6-H6, 1-yes),
    rt_t_spec(R, [revision-'0000000'], Spec12), json_codes(Spec12, SpecCs12), rt_t_path([Root, '/marked.json'], Marked12),
    write_file_from_codes(Marked12, [0xFEFF|SpecCs12]),
    format(atom(Run12), '-s coding/workflow/bugyguard_task.pl -- --file ''~w'' --out ''~w'' --no-history 2>&1', [Marked12, Out]),
    cocolog_run(Run12, Text12, X12), rt_t_has(Text12, 'error: repository revision does not match', H12), rt_t_has(Text12, 'artifacts: none', N12),
    check('a task file may have a byte order mark', X12-H12, 1-yes),
    check('and a refused task where a run stands says that it has no artifacts', N12, yes),
    % the command line with a stub for the model, and the caches that the spec names
    json_codes(Sh, ShCs), atom_codes(ShA, ShCs), rt_t_path([Root, '/mycache'], Cache),
    format(atom(Stub7), ':- use_module(''coding/workflow/bugyguard_task.pl'').~n:- assertz(reason_live_stub(''double(n: int)'', plan, ~q)).~n', [ShA]),
    rt_t_write(Root, 'stub7.pl', Stub7),
    rt_t_spec(R, [cache_dir-Cache, history_file-off], json(Pairs7)), select(sheets-_, Pairs7, Pairs70),
    json_codes(json(Pairs70), SpecCs7), atom_codes(SpecA7, SpecCs7), rt_t_write(Root, 'spec7.json', SpecA7),
    format(atom(Run7), '-s ''~w/stub7.pl'' -- --file ''~w/spec7.json'' --out ''~w'' 2>&1', [Root, Root, Out]),
    cocolog_run(Run7, _, X7), rt_t_names(Cache, N7), ( is_list(N7) -> length(N7, C7) ; C7 = N7 ),
    rt_t_path([Root, '/home/.local/state/bugyguard/cache'], HomeCache), rt_t_names(HomeCache, D7),
    check('the cache directory that the spec names is the one used', X7-C7-D7, 0-1-absent).

rt_t_ids(File, Ids) :-
    workflow_notdone_run([file(File), action(list)], wp_report(_, Q, _, _, _, _)), rt_t_get(Q, [items], Js),
    findall(I, ( member(J, Js), rt_t_get(J, [id], I) ), Ids).

rt_t_lines(File, N) :-
    rt_t_text(File, T), ( T == absent -> N = 0 ; atomic_list_concat(Ls, '\n', T), length(Ls, N0), N is N0 - 1 ).

%% ---- the repository's name ------------------------------------------------------------------------------------

rt_s_repo_spelling(Root) :-
    section('a repository may be written as the shell writes it'),
    rt_t_repo(Root, spell, [], R),
    format(atom(Ln), 'ln -s ''~w'' ''~w/spelled'' && ln -s ''~w/ring'' ''~w/ring''', [R, Root, Root, Root]), shell(Ln, _, 0),
    rt_t_relative(R, Rel),
    findall(L-P-D, ( member(L-Parts, ['a slash at its end'-[R, '/'], 'a link'-[Root, '/spelled'], 'a part ..'-[R, '/../spell'],
                                      'a relative path'-[Rel]]),
                     rt_t_path(Parts, Repo), rt_t_path([Root, '/out-spell'], Out),
                     rt_t_task(Repo, Out, [write_dir-src, paths-json([python-'double.py']), test_cmd-'test -f double.py'], P, Q),
                     rt_t_get(Q, [patch_apply_dir], D) ), Rs),
    check('each way to write it, with "write_dir": "src" and a dry run', Rs,
          ['a slash at its end'-true-src, 'a link'-true-src, 'a part ..'-true-src, 'a relative path'-true-src]),
    rt_t_path([Root, '/ring'], Ring), rt_t_path([Root, '/out-ring'], OutR),
    rt_t_task(Ring, OutR, [], P2, _), rt_t_json(OutR, 'task.json', J2), rt_t_get(J2, [pass], JP2),
    rt_t_get(J2, [error], E2), ( atom(E2), E2 \== '', E2 \== missing -> Said2 = reason ; Said2 = E2 ),
    check('a link that leads to itself is a refused task with a report', P2-JP2-Said2, false-(@(false))-reason),
    rt_t_path([Root, '/tmp $x dir'], Tmp3), rt_t_mkdir(Tmp3),
    ( getenv('TMPDIR', Tmp0) -> Back = setenv('TMPDIR', Tmp0) ; Back = unsetenv('TMPDIR') ), setenv('TMPDIR', Tmp3),
    rt_t_path([Root, '/out-tmp'], Out3), rt_t_task(R, Out3, [], P3, _), call(Back),
    check('a directory for temporary files with a blank in its name', P3, true).

%% Path from the working directory by way of its parents.
rt_t_relative(Path, Rel) :-
    working_directory(Cwd, Cwd), atomic_list_concat(Parts0, '/', Cwd),
    findall('../', ( member(P, Parts0), P \== '' ), Ups), atomic_list_concat(Ups, '', Up),
    atom_concat('/', Path1, Path), atom_concat(Up, Path1, Rel).

%% ---- the default store of failing checks ---------------------------------------------------------------------------

rt_s_default_store(Root) :-
    section('the default store of failing checks'),
    rt_t_repo(Root, defstore, [], R), rt_t_path([Root, '/out-defstore'], Out),
    rt_t_path([Root, '/home/.local/state/bugyguard/regressions.jsonl'], Store),
    rt_t_task(R, Out, [regressions- @(true)], P1, Q1), rt_t_get(Q1, [regressions, enabled], E1),
    check('a task with "regressions": true and no file passes', P1-E1, true-(@(true))),
    rt_t_task(R, Out, [regressions- @(true), acceptance-['exit 4']], P2, Q2), rt_t_get(Q2, [regressions, recorded], N2),
    rt_t_lines(Store, L2),
    check('a failing check goes to the store below HOME', P2-N2-L2, false-1-1),
    % a check that was recorded in one directory, and runs of its task in others
    rt_t_path([Root, '/dirs.jsonl'], Dirs), In = [id-'D-1', regressions- @(true), regression_file-Dirs], Gone = 'test ! -f double.py',
    rt_t_task(R, Out, [write_dir-src, paths-json([python-'double.py']), acceptance-[Gone]|In], P6, _),
    findall(P7-X7, ( member(Place7, [[], [write_dir-src, paths-json([python-'double.py'])], [write_dir-'made/new', paths-json([python-'double.py'])]]),
                     append(Place7, In, Fields7), rt_t_task(R, Out, Fields7, P7, Q7), rt_t_rows(Q7, W7),
                     ( member(row('regression-1', _, X7, _), W7) -> true ; X7 = none ) ), Rs7),
    rt_t_lines(Dirs, L7),
    check('a stored check runs in the directory where it was recorded, and is recorded once', P6-Rs7-L7, false-[false-1, false-1, true-0]-1),
    rt_t_path([Root, '/out-dirs'], Run8), rt_t_path([Root, '/out-dirs-apply'], Out8), rt_t_task(R, Run8, [], P8, _),
    format(atom(Stored), '"dry_run":true,"task_id":"D-1","regressions":true,"regression_file":"~w"', [Dirs]),
    findall(How-P9-Xs9, ( member(How, [one, batch]), rt_t_apply(How, Run8, R, Out8, Stored, P9), rt_t_json(Out8, 'acceptance.json', J9),
                          rt_t_rows(json([acceptance-J9]), W9), findall(N9-X9, member(row(N9, _, X9, _), W9), Xs9) ), Rs9),
    check('so it does for the single apply and for the batch, whose checks run in the root here', P8-Rs9,
          true-[one-false-[test_cmd-0, 'regression-1'-1], batch-false-[test_cmd-0, 'regression-1'-1]]),
    rt_t_path([R, '/'], Slash3),
    (   catch(workflow_regressions_run([action(stats), repo(Slash3)], wp_report(P3, Q3, _, _, _, _)), E3, true)
    ->  ( var(E3) -> true ; P3 = raised(E3), Q3 = json([]) ) ; P3 = no_report, Q3 = json([]) ),
    rt_t_get(Q3, [matched], N3),
    check('the store program finds it, the repository written with a slash at its end', P3-N3, true-1),
    rt_t_path([Root, '/home'], Home), unsetenv('HOME'),
    rt_t_task(R, Out, [regressions- @(true)], P4, Q4), setenv('HOME', Home),
    rt_t_get(Q4, [error], E4), rt_t_has(E4, 'BUGYGUARD_REGRESSIONS', H4),
    check('with no HOME the task is refused by name', P4-H4, false-yes).

%% ---- a repair in a bundle ---------------------------------------------------------------------------------------------

rt_s_two_tasks_repair(Root) :-
    section('the repair of one task of two'),
    rt_t_repo(Root, two, ['check.py'-'import sys\nsys.path.insert(0, ''src'')\nimport add, add_two\nassert add.add(1) == 2\nassert add_two.add_two(1) == 3, ''add_two is wrong: add_two(1)''\n'], R),
    rt_t_path([Root, '/out-two'], Out),
    findall(json([name-N, prompt-Pr, method-plan, repairs-0, targets-[python], paths-json([python-F]), sheets-S]),
            ( member(N-Fo-Ex, [add-'n + 1'-[1-2, 2-3], add_two-'n + 1'-[1-2, 2-3]]),
              rt_t_path([N, '(n: int) -> int: as the name says.'], Pr), rt_t_path(['src/', N, '.py'], F),
              rt_t_sheets(N, int, Fo, Ex, S) ), Tasks),
    rt_t_sheets(add_two, int, 'n + 2', [1-3, 2-4], Right), rt_t_stub(Right),
    forall(member(L-Cmd, ['the task that the output names several times is the one repaired'-'python3 -B check.py',
                          'so it is where the command names them both'-'python3 -B check.py add add_two']),
           ( rt_t_task(R, Out, [tasks-Tasks, test_repairs-1, test_cmd-Cmd], P1, Q1),
             rt_t_get(Q1, [repairs, used], U1), rt_t_get(Q1, [repairs, attempts], A1),
             findall(T, ( is_list(A1), member(A, A1), rt_t_get(A, [task], T) ), Ts1),
             check(L, P1-U1-Ts1, true-1-[2]) )),
    findall(V3, ( member(F3, ['tasks/task-1/evidence.json', 'tasks/task-2/evidence.json']), rt_t_json(Out, F3, J3), rt_t_get(J3, [provenance], V3) ), Vs3),
    check('the facts of a repair are the model''s, as the evidence of its task says', Vs3, [caller, model]),
    rt_t_spec(R, [tasks-Tasks, test_repairs-1, test_cmd-'echo no name here; exit 3'], Spec2), json_codes(Spec2, SpecCs2), atom_codes(SpecA2, SpecCs2),
    rt_t_write(Root, 'two.json', SpecA2), Why2 = 'the output of the failing check names no task',
    format(atom(Run2), '-s coding/workflow/bugyguard_task.pl -- --file ''~w/two.json'' --out ''~w'' --no-history 2>&1', [Root, Out]),
    cocolog_run(Run2, Text2, X2), rt_t_has(Text2, 'repairs: requested=1 used=0', U2), rt_t_has(Text2, Why2, H2),
    rt_t_path([Out, '/repairs.json'], RF2), rt_t_text(RF2, RT2), rt_t_has(RT2, Why2, W2),
    check('where the output names no task the run says why no repair was tried, and so does repairs.json', X2-U2-H2-W2, 1-yes-yes-yes).

%% ---- bytes that are no text ----------------------------------------------------------------------------------------------

rt_s_odd_bytes(Root) :-
    section('the output of a program is any bytes, the artifacts are UTF-8'),
    rt_t_repo(Root, bytes, [], R), rt_t_path([Root, '/out-bytes'], Out),
    rt_t_hook(R, '#!/bin/sh\nprintf ''no: \\377 end\\n''\nexit 1\n'),
    rt_t_task(R, Out, [dry_run- @(false), commit_message-'Add double', acceptance-[true], review_gate- @(true),
                       test_cmd-'printf ''a \\377 b \\000 c \\303\\251 \\355\\240\\200 \\033[1m'''], P1, Q1),
    rt_t_rows(Q1, W1), rt_t_get(Q1, [acceptance, checks], Cs1), ( Cs1 = [C1|_] -> rt_t_get(C1, [log_tail], L1) ; L1 = none ),
    check('the tail of a log is text to its end', P1-W1-L1,
          false-[row(test_cmd, 0, 0, @(true)), row(check, 0, 0, @(true))]-'a \xFFFD\ b \xFFFD\ c \xE9\ \xFFFD\ \e[1m'),
    findall(N, ( member(N, ['task.json', 'report.json', 'charter.json', 'acceptance.json', 'tests.json', 'review.json']),
                 rt_t_path([Out, '/', N], F), read_file_to_codes(F, Cs),
                 once(( member(C, Cs), C >= 0xD800, C =< 0xDFFF ; rt_t_json(Out, N, unreadable) )) ), Bad),
    rt_t_get(Q1, [error], E1), rt_t_has(E1, 'no: \xFFFD\ end', H1),
    check('no artifact has a byte that is no UTF-8, and a hook is said with the same rule', Bad-H1, []-yes).

%% ---- stores that cannot be written --------------------------------------------------------------------------------------

rt_s_stores(Root) :-
    section('a file beside the run that cannot be written'),
    rt_t_repo(Root, stores, [], R), rt_t_path([Root, '/out-stores'], Out),
    rt_t_path([R, '/README.md/history.jsonl'], NoFile),
    rt_t_task(R, Out, [], [history_file(NoFile), cache(off)], P1, _),
    check('the history: the run has its report', P1, true),
    rt_t_task(R, Out, [regressions- @(true), regression_file-NoFile, acceptance-['exit 4']], P2, Q2), rt_t_rows(Q2, W2),
    check('the store of failing checks: so has this one', P2-W2, false-[row(test_cmd, 0, 0, @(true)), row(check, 0, 4, @(false))]),
    rt_t_path([R, '/README.md'], NoDir), rt_t_task(R, NoDir, [], P3, _),
    ( P3 = raised(rt_error(M3)) -> rt_t_has(M3, NoDir, H3) ; H3 = P3 ),
    check('a directory for the artifacts that is a file is refused by name', H3, yes),
    rt_t_git(R, 'rev-parse HEAD', Head4),
    rt_t_task(R, Out, [test_cmd-''], P4, Q4), rt_t_get(Q4, [target_unchanged], U4), rt_t_get(Q4, [revision_before], V4),
    check('a task that is refused says that the target is unchanged', P4-U4-V4, false-(@(true))-Head4),
    findall(P6-Gone6-Some6, ( member(Cmd6, ['', true]), rt_t_path([Root, '/out-names-', Cmd6], Out6), rt_t_task(R, Out6, [test_cmd-Cmd6, review_gate-default], P6, _),
                              rt_t_json(Out6, 'task.json', J6), rt_t_get(J6, [artifacts], A6), ( A6 = json(Ps6) -> true ; Ps6 = [] ),
                              findall(N6, ( member(_-N6, Ps6), rt_t_path([Out6, '/', N6], F6), \+ access_file(F6, exist) ), Gone6),
                              findall(N6, ( member(N6, ['charter.json', 'report.json', 'review.json', 'work/']), memberchk(_-N6, Ps6) ), Some6) ), Rs6),
    check('a closure names the artifacts that are there, after a refusal too', Rs6,
          [false-[]-['charter.json'], true-[]-['charter.json', 'report.json', 'review.json', 'work/']]),
    rt_t_path([Root, '/out-names-true'], Out7), rt_t_task(R, Out7, [dry_run- @(false)], P7, _), rt_t_json(Out7, 'task.json', J7), rt_t_get(J7, [artifacts, work], W7), rt_t_git(R, 'clean -fdq', _),
    check('and not the clone that an earlier preview left there', P7-W7, true-missing),
    rt_t_text('.gitignore', I5), rt_t_repo(Root, ignore, ['.gitignore'-I5, 'coding/workflow/runs/task-1/report.json'-'{}'], R5),
    rt_t_git(R5, 'ls-files coding', L5),
    check('the default directory of the artifacts is no change of this repository', L5, '').

%% ---- the commands of the loops ------------------------------------------------------------------------------------------

rt_s_loop_commands(Root) :-
    section('a command of the knowledge loop, the reduction and the transformation'),
    rt_t_claim(Root, 'true # a note', 0, R1), rt_t_claim(Root, 'exit 3', 3, R2), rt_t_claim(Root, 'exit 3', 0, R3),
    check('an experiment may end in a comment, and its exit decides', R1-R2-R3, verified-verified-rejected),
    rt_t_claim(Root, 'exit 3', '3', R4a), rt_t_claim(Root, 'exit 3', three, R4),
    ( R4 = no(E4) -> rt_t_has(E4, 'expect_exit', H4) ; H4 = R4 ),
    check('an "expect_exit" may be the text of a number, and another text is refused by name', R4a-H4, verified-yes),
    rt_t_path([Root, '/out-reduce'], Out5),
    workflow_counterexample_run(json([id-'CE', runner-'sh -c ''if grep -q bad "$BUGYGUARD_INPUT_FILE"; then echo bad; exit 1; fi'' # a note',
                                      input-[ok1, bad, ok2], invariants-[json([id-'I', statement-'no bad word', symptom-bad])]]),
                                [out(Out5)], wp_report(P5, Q5, _, _, _, _)), rt_t_get(Q5, [counterexample, minimal_input], M5),
    check('the runner of a reduction may end in a comment', P5-M5, true-[bad]),
    rt_t_path([Root, '/out-transform'], Out6), rt_t_repo(Root, 'out-transform/work/repo', [], R6), rt_t_state(R6, S6),
    Spec6 = json([repo-R6, operations-[json([kind-replace_range, file-'src/core.py', start_line-1, end_line-1,
                                             expected_text-'x = 1', replacement-'x = 2'])],
                  test_cmd-'grep -q "x = 2" src/core.py # a note']),
    rt_t_path([Root, '/out-transform2'], Out7), rt_t_transform(Spec6, Out7, P7),
    check('so may the test of a transformation', P7, true),
    rt_t_transform(Spec6, Out6, P6), rt_t_changed(R6, S6, G6),
    check('and its target stays, also where it is work/repo of the artifact directory', P6-G6, true-same).

rt_t_transform(Spec, Out, Pass) :-
    (   catch(workflow_repo_transform_run(Spec, [out(Out)], wp_report(Pass0, _, _, _, _, _)), _, fail) -> Pass = Pass0
    ;   Pass = no_report
    ).

%% What the knowledge loop makes of one claim with one experiment.
rt_t_claim(Root, Command, Expect, Result) :-
    rt_t_path([Root, '/out-claim'], Out),
    workflow_knowledge_run(json([request-json([id-'K', kind-fact, question-'Is it so?']),
                                 candidates-[json([id-'H', claim-'it is so', provenance-doc, source-none, source_version-'1',
                                                   experiments-[json([name-one, command-Command, expect_exit-Expect])]])]]),
                           [out(Out)], wp_report(_, Q, _, _, _, _)),
    rt_t_get(Q, [verified_count], V), rt_t_get(Q, [rejected_count], J), rt_t_get(Q, [error], E),
    (   V-J == 1-0 -> Result = verified
    ;   V-J == 0-1 -> Result = rejected
    ;   Result = no(E)
    ).

%% ---- what git says ----------------------------------------------------------------------------------------------------------

rt_s_git_says(Root) :-
    section('what git prints beside its answer is no answer'),
    rt_t_repo(Root, says, [], R), rt_t_git(R, 'rev-parse HEAD', Head), rt_t_path([Root, '/out-says'], Out),
    shell('command -v git', Git0, _), ( atomic_list_concat([Git|_], '\n', Git0) -> true ; Git = Git0 ),
    format(atom(Wrapper), '#!/bin/sh\necho "warning: unable to access the attributes: Permission denied" >&2\nexec ~w "$@"\n', [Git]),
    rt_t_write(Root, 'warns/git', Wrapper), format(atom(Ch), 'chmod +x ''~w/warns/git''', [Root]), shell(Ch, _, 0),
    getenv('PATH', Path0), rt_t_path([Root, '/warns:', Path0], Path1), setenv('PATH', Path1),
    rt_t_task(R, Out, [review_gate-default, revision-Head], P1, Q1), setenv('PATH', Path0),
    rt_t_get(Q1, [revision_before], V1), rt_t_get(Q1, [error], E1),
    check('a git that warns with each command: a good task passes the gate', P1-V1-E1, true-Head-''),
    rt_t_path([Root, '/empty'], Empty), format(atom(C2), 'git init -q ''~w''', [Empty]), shell(C2, _, 0),
    rt_t_task(Empty, Out, [], P2, Q2), rt_t_get(Q2, [error], E2), rt_t_has(E2, 'any commits', H2),
    check('a repository with no commit is refused with what git says', P2-H2, false-yes),
    rt_t_path([R, '/src'], Inner), rt_t_task(Inner, Out, [], P3, Q3), rt_t_get(Q3, [error], E3), rt_t_has(E3, '"write_dir"', H3),
    check('a dry run of a directory inside a repository is refused with the name for it', P3-H3, false-yes).

%% ---- discovery ------------------------------------------------------------------------------------------------------------

rt_s_discovery(Root) :-
    section('discovery in an ordinary repository'),
    findall(F0, ( member(F0, ['tests/a.py', 'test_core.py', 'core.spec.js', 'test2.c', 'CoreTest.java', 'src/TestCore.java', 'run-tests.sh', 'conftest.py',
                              'testsuite/a.c', 'testcases/a.py', 'selftest.sh', 'CoreTestCase.java',
                              'latest.py', 'src/inspect_it.py', 'contest/a.c', 'SpecialCase.java', 'specific.txt', 'attestation.md']), rt_is_test_file(F0) ), Tests0),
    check('a test has the word in its path, and not only the letters', Tests0,
          ['tests/a.py', 'test_core.py', 'core.spec.js', 'test2.c', 'CoreTest.java', 'src/TestCore.java', 'run-tests.sh', 'conftest.py',
           'testsuite/a.c', 'testcases/a.py', 'selftest.sh', 'CoreTestCase.java']),
    Files = ['Makefile'-'all:\n\ttrue\n', 'LICENSE'-'free\n',
             'src/fact.pl'-'q(1).\nq(2).\n',
             'src/lines.pl'-'p(X) :-\n    q(X),\n    r(X).\n\nr(_).\n',
             'src/mod.pl'-':- module(mod, [m/1]).\n:- dynamic s/1.\nm(X) :- s(X), !.\nm(_) :- nl.\n',
             'src/load.pl'-':- use_module(mod).\n:- use_module(''src/fact.pl'').\n:- use_module(library(lists)).\n:- ensure_loaded(''../src/fact'').\n:- dynamic t/1.\n',
             'tests/test_p.pl'-'test_p :- p(1).\n'],
    rt_t_repo(Root, disc, Files, R), rt_t_path([Root, '/out-disc'], Out),
    rt_t_task(R, Out, [], P1, Q1), rt_t_get(Q1, [error], E1),
    check('a repository with a Makefile and ordinary Prolog files', P1-E1, true-''),
    rt_t_get(Q1, [discovery, completeness, cocolog_files_total], N1),
    rt_t_get(Q1, [discovery, completeness, cocolog_files_parsed], M1),
    rt_t_get(Q1, [discovery, completeness, parse_errors], Es1),
    check('each Prolog file is read', N1-M1-Es1, 5-5-[]),
    rt_t_get(Q1, [discovery, semantic, imports], Im1), findall(G1, ( is_list(Im1), member(X1, Im1), rt_t_get(X1, [resolved], G1) ), Gs1),
    check('an import names its file of the repository, and a library none', Gs1, ['src/mod.pl', 'src/fact.pl', '', 'src/fact.pl']),
    rt_t_get(Q1, [discovery, semantic_definitions], Ds),
    findall(S-F-L-X, ( is_list(Ds), member(D, Ds), rt_t_get(D, [symbol], S), rt_t_get(D, [file], F),
                       rt_t_get(D, [line], L), rt_t_get(D, [end_line], X) ), Rows),
    check('its clauses and their lines', Rows,
          [q-'src/fact.pl'-1-1, q-'src/fact.pl'-2-2, p-'src/lines.pl'-1-3, r-'src/lines.pl'-5-5,
           m-'src/mod.pl'-3-3, m-'src/mod.pl'-4-4, test_p-'tests/test_p.pl'-1-1]),
    Own = ['coding/workflow/repo_task.pl', 'coding/workflow/repo_intel.pl', 'coding/workflow/notdone.pl', 'test/prelude.pl'],
    (   catch(repository_intel_analyze('.', Own, [rt_build], J5), E5, true)
    ->  ( var(E5) -> true ; J5 = raised(E5) ) ; J5 = failed ),
    rt_t_get(J5, [completeness, cocolog_files_parsed], M5),
    check('the analyzer reads the files of this repository', M5, 4),
    rt_t_many(Root, 80, I6, _), rt_t_many(Root, 160, I7, J7), ( I7 < 2.5 * I6 -> G7 = in_proportion ; G7 = I6-I7 ),
    check('twice as many files are twice the work', G7, in_proportion),
    rt_t_get(J7, [completeness, calls_total], N7), rt_t_get(J7, [call_edges], Es7), ( is_list(Es7) -> length(Es7, M7) ; M7 = Es7 ),
    rt_t_get(J7, [limitations], Ls7), ( is_list(Ls7), member(L7, Ls7), sub_atom(L7, _, _, _, 'call edges are listed') -> Said7 = yes ; Said7 = Ls7 ),
    check('a long list of call edges is cut, and that is said', N7-M7-Said7, 4800-2000-yes),
    findall(F7, ( is_list(Es7), member(X7, Es7), rt_t_get(X7, [callee], p1_1), rt_t_get(X7, [caller_file], F7) ), Callers7),
    check('but no call of the symbol of the task is cut, in the last file neither', Callers7, ['f160.pl', 'f160.pl']),
    % last: streams that stay open are missing from then on
    (   catch(forall(between(1, 300, _), repository_intel_analyze(R, ['src/mod.pl'], [m], _)), E4, true)
    ->  ( var(E4) -> G4 = done ; G4 = raised(E4) ) ; G4 = failed ),
    check('three hundred reads leave no stream open', G4, done).

%% N files of ten clauses, each clause with two calls of the next file and one
%% that is nowhere. The work is counted in inferences, so a busy machine does
%% not change it.
rt_t_many(Root, N, Inferences, Json) :-
    rt_t_path([Root, '/many-', N], Dir),
    findall(F, ( between(1, N, I), rt_t_path(['f', I, '.pl'], F),
                 findall(C, ( between(1, 10, K), I1 is I mod N + 1, K1 is K mod 10 + 1,
                              rt_t_path(['p', I, '_', K, '(X) :- p', I1, '_', K1, '(X), p', I1, '_', K, '(X), q', K, '(X).\n'], C) ), Cs),
                 rt_t_path(Cs, Text), rt_t_write(Dir, F, Text) ), Fs),
    statistics(inferences, I0),
    ( catch(repository_intel_analyze(Dir, Fs, [p1_1], J), _, fail) -> Json = J ; Json = none ),
    statistics(inferences, I9), Inferences is I9 - I0.

%% What ordinary repositories have: names and texts that are not ASCII, rules of
%% each kind; then a link that leads nowhere, a data file of one long line, and
%% three hundred files before the first source.
rt_s_odd_sources(Root) :-
    section('discovery reads each source as it is, and one odd file ends nothing'),
    rt_t_repo(Root, kinds, ['src/caf\xE9\.pl'-'double(X, Y) :- Y is X * 2.\n', 'lib/d.py'-'def double(n):\n    return n\n',
                            'src/z.py'-'import os, core as c\ny = double(4)\nclass doubler: pass\n',
                            'src/a.cpp'-'#include <stdio.h>\n#include "b.h"  // ours\n', 'src/b.h'-'#include "c.h"\n', 'src/c.h'-'int c;\n',
                            'src/m.js'-'const a = require("./a");\nimport b from "./b";\n',
                            'src/rules.pl'-'digits([D|Ds]) -->\n    [D], digits(Ds).\nmax(X, Y, Z), X >= Y => Z = X.\n',
                            'src/own.pl'-':- op(700, xfx, ===>).\nfirst(1).\na ===> b.\nsecond(X) :-\n    first(X).\n',
                            'src/lib.pl'-':- use_module(library(rules)).\nfirst(1).\na <==> b.\nsecond(X) :-\n    first(X).\n'], R0),
    rt_t_path([R0, '/src/latin.py'], Latin), atom_codes('# double ', Cs0), append(Cs0, [0xDCE9, 0'\n], Cs1), write_file_from_codes(Latin, Cs1),
    rt_t_commit(R0, latin), rt_t_path([Root, '/out-kinds'], Out0), rt_t_task(R0, Out0, [], P0, Q0),
    rt_t_get(Q0, [discovery, semantic_definitions], Ds),
    findall(S-F-L, ( is_list(Ds), member(D, Ds), rt_t_get(D, [signature], S), rt_t_get(D, [file], F), rt_t_get(D, [line], L) ), Rows),
    findall(S8-L8, member(S8-'src/own.pl'-L8, Rows), Own8), findall(S9-L9, member(S9-'src/lib.pl'-L9, Rows), Lib9),
    findall(Row0, ( member(Row0, Rows), Row0 \= _-'src/own.pl'-_, Row0 \= _-'src/lib.pl'-_ ), Rows0),
    check('each kind of rule is a predicate of its name, in a file of any name', P0-Rows0,
          true-['double/2'-'src/caf\xE9\.pl'-1, 'digits/3'-'src/rules.pl'-1, 'max/3'-'src/rules.pl'-3]),
    rt_t_get(Q0, [discovery, completeness, parse_errors], Es8), findall(F8, ( is_list(Es8), member(E8, Es8), rt_t_get(E8, [file], F8) ), Fs8),
    check('a clause with an operator of the file''s own is a clause', Own8, ['first/1'-2, '===>/2'-3, 'second/1'-4]),
    check('one with an operator of a library is passed over, which is said, and those behind it are read', Lib9-Fs8,
          ['first/1'-2, 'second/1'-4]-['src/lib.pl']),
    findall(K3-F3-L3, ( member(K3, [symbol_definitions, references]), rt_t_get(Q0, [discovery, K3], Rf), is_list(Rf), member(X3, Rf),
                        rt_t_get(X3, [file], F3), rt_t_get(X3, [line], L3) ), Refs3),
    subtract([symbol_definitions-'lib/d.py'-1, references-'src/latin.py'-1, references-'src/z.py'-2], Refs3, None3),
    ( memberchk(symbol_definitions-'src/z.py'-3, Refs3) -> Class3 = definition ; Class3 = none ),
    check('the lines that define and name the function are found, and `class doubler'' defines no `double''', None3-Class3, []-none),
    rt_t_get(Q0, [discovery, imports], Im0),
    findall(F0-I0-V0, ( is_list(Im0), member(X0, Im0), rt_t_get(X0, [file], F0), rt_t_get(X0, [import], I0), rt_t_get(X0, [resolved], V0) ), Ims0),
    check('an include, a require and an import with a second name are imports, each resolved as far as its file is known', Ims0,
          ['src/a.cpp'-'b.h'-'src/b.h', 'src/b.h'-'c.h'-'src/c.h', 'src/m.js'-'./a'-'', 'src/m.js'-'./b'-'', 'src/z.py'-core-'src/core.py', 'src/z.py'-os-'']),
    forall(member(L7-Fields7-Ts7, ['the files of a task are named from the root, where it has a write_dir too'-[write_dir-src, paths-json([python-'core.py']), embed- @(true)]-['src/core.py'-(@(true))],
                                   'so are the default names of a task with no paths'-[paths-default, targets-[python, c]]-['double.c'-(@(false)), 'double.py'-(@(false))]]),
           ( rt_t_task(R0, Out0, Fields7, P7, Q7), rt_t_get(Q7, [discovery, target_files], Rs7),
             findall(F7-X7, ( is_list(Rs7), member(T7, Rs7), rt_t_get(T7, [path], F7), rt_t_get(T7, [exists], X7) ), Fs7), check(L7, P7-Fs7, true-Ts7) )),
    rt_t_task(R0, Out0, [write_dir-src, paths-json([python-'core.py']), embed- @(true)], _, Q9), rt_t_get(Q9, [discovery, impacted_files], Im9),
    findall(F9-R9, ( is_list(Im9), member(X9, Im9), rt_t_get(X9, [file], F9), rt_t_get(X9, [reasons], Rs9), member(R9, [target_path, 'imports_changed:src/core.py']), memberchk(R9, Rs9) ), Fs9),
    check('and the files that the change reaches are found from there', Fs9, ['src/core.py'-target_path, 'src/z.py'-'imports_changed:src/core.py']),
    findall(N, ( member(N, ['discovery.json', 'charter.json', 'task.json']), rt_t_path([Out0, '/', N], JF), read_file_to_codes(JF, JCs),
                 once(( member(C, JCs), C >= 0xD800, C =< 0xDFFF )) ), Bad),
    check('the evidence is UTF-8, where a source is not', Bad, []),
    findall(N1-'text\n', ( between(1, 300, I), rt_t_path(['a/', I, '.txt'], N1) ), Texts),
    findall(X, ( between(1, 300, I), rt_t_path(['{"id":', I, ',"double":', I, ',"at":"10:20:30"}'], X) ), Xs), atomic_list_concat(Xs, ',', Line),
    rt_t_repo(Root, odd, ['src/data.json'-Line, 'src/z.py'-'import core\n', 'src/h.pl'-'h() :- k(1).\nk(_).\n'|Texts], R),
    format(atom(Ln), 'ln -s nowhere.pl ''~w/src/gone.pl''', [R]), shell(Ln, _, 0), rt_t_commit(R, odd),
    rt_t_path([Root, '/out-odd'], Out), statistics(inferences, I0),
    rt_t_task(R, Out, [review_gate-default], P1, Q1), statistics(inferences, I1), rt_t_get(Q1, [error], E1),
    check('a default task passes', P1-E1, true-''),
    rt_t_get(Q1, [discovery, completeness, parse_errors], Es), findall(F2, ( is_list(Es), member(E2, Es), rt_t_get(E2, [file], F2) ), Fs2),
    check('a link that leads nowhere is the one file that cannot be read', Fs2, ['src/gone.pl']),
    rt_t_get(Q1, [discovery, imports], Im), findall(F4-V4, ( is_list(Im), member(X4, Im), rt_t_get(X4, [file], F4), rt_t_get(X4, [resolved], V4) ), Ims4),
    check('the imports of the sources are found behind three hundred other files', Ims4, ['src/z.py'-'src/core.py']),
    rt_t_git(R, 'rm -q src/data.json', _), rt_t_commit(R, 'no data'), statistics(inferences, I2),
    rt_t_task(R, Out, [review_gate-default], P5, _), statistics(inferences, I3), ( I1 - I0 < 1.3 * (I3 - I2) -> Cost5 = none ; Cost5 = (I1 - I0)-(I3 - I2) ),
    check('a data file of one long line that names the function costs nothing', P5-Cost5, true-none),
    (   catch(repository_intel_analyze(R, ['src/none.pl', 'src/h.pl'], [h], J6), E6, true) -> ( var(E6) -> true ; J6 = raised(E6) ) ; J6 = failed ),
    rt_t_get(J6, [completeness, cocolog_files_parsed], N6), rt_t_get(J6, [completeness, parse_errors], Es6), ( is_list(Es6) -> length(Es6, M6) ; M6 = Es6 ),
    check('a file that is deleted in the working tree is one too', N6-M6, 1-1).
