%% coding/workflow/repo_task.pl -- repository task charter runner.
%%
%% workflow_repo_task_run(+Spec, +Options, -Report)
%%
%% Spec is a JSON object describing a bounded repository task:
%%   {"id":"B-1", "objective":"...", "repo":"/path/to/repo",
%%    "write_dir":"optional/relative", "test_cmd":"...",
%%    "revision":"optional full HEAD", "select":"NOTDONE item text",
%%    "notdone_file":"NOTDONE.md",
%%    "prompt":"...", "name":"func", "paths":{...}, "sheets":{...},
%%    "commit_message":"...", "targets":["python"], ...}
%% or a non-empty "tasks" list in the same shape as workflow_bundle_run.
%% rt_field/3 says what each field may be: another kind of value is refused.
%% The runner records repository/charter/selection evidence, executes the
%% task bundle with shared test command and optional commit/rollback, and
%% writes charter.json, selection.json and task.json closure evidence.

:- use_module('coding/workflow/prompt_workflow.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/regression.pl').
:- use_module('coding/workflow/notdone.pl').
:- use_module('coding/workflow/repo_intel.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_repo_task_run(Spec0, Options, Report) :-
    get_time(TStart),
    wp_stats(Stats),
    rt_given(Spec0, Spec),
    rt_out_dir(Options, Out),
    rt_prepare(Spec, Options, Out, Prep),
    (   Prep = prep_error(Id, Obj, Repo, DryJ, Error)
    ->  rt_refused_out(Out, Repo, OutR),
        once(( member(Dir, [OutR, '']),
               catch(rt_fail_report(TStart, Dir, Id, Obj, Repo, DryJ, Error, ReportIn), rt_error(_), fail) ))
    ;   (   catch(rt_run_prepared(Spec, Prep, Out, TStart, Report0), E,
                  ( rt_why(E, Why0),
                    format(atom(Why), 'the run stopped part way: ~w', [Why0]),
                    Report0 = stopped(Why) ))
        ->  true
        ;   Report0 = stopped('the run stopped part way: a step of it gave no answer')
        ),
        (   Report0 = stopped(Why1)
        ->  rt_stopped_report(TStart, Stats, Out, Prep, Why1, ReportIn)
        ;   ReportIn = Report0
        )
    ),
    ReportIn = wp_report(_, _, _, _, _, OutIn),
    (   catch(workflow_manifest_attach(Spec, Options, OutIn, ReportIn, Report), _, fail)
    ->  true
    ;   Report = ReportIn,
        format(user_error, "warning: the manifest could not be written in ~w~n", [OutIn])
    ),
    rt_history_options(Spec, Options, HistOptions),
    rt_repo_history_append(HistOptions, Report, OutIn).

rt_run_prepared(Spec, Prep, Out, TStart, ReportIn) :-
    Prep = prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                BundleJson, BundleOpts, GitBefore, Selection, AccInfo,
                RunInfo, RepairTotal),
    wp_json_get(RunInfo, target_workspace, WriteDir, TargetWorkspace),
    rt_discover_checked(Repo, TargetWorkspace, Spec, BundleJson,
                        DiscoveryJson, DiscoveryPass, DiscoveryError),
    rt_put_json(Out, 'discovery.json', DiscoveryJson),
    (   DiscoveryPass == false
    ->  wp_json_get(RunInfo, dry_run, @(false), DryFailJ),
        rt_fail_report_with_discovery(TStart, Out, Id, Obj, Repo,
                                      DryFailJ, DiscoveryError,
                                      DiscoveryJson, ReportIn)
    ;   Ctx = rt_ctx(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, BundleOpts, GitBefore, Selection,
                     AccInfo, RunInfo, DiscoveryJson),
        Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
        rt_run_attempt(Ctx, Out, 1, RepairTotal, [], 0, Zero, Result),
        Result = rt_result(Pass, BQ, AcceptanceJson, TotalUsage,
                           RepairsAcc, RepairsUsed, NotTried),
        reverse(RepairsAcc, Attempts),
        ( NotTried == '' -> WhyNot = [] ; WhyNot = [not_tried-NotTried] ),
        RepairsJson = json([requested-RepairTotal, used-RepairsUsed,
                            attempts-Attempts|WhyNot]),
        rt_put_json(Out, 'repairs.json', RepairsJson),
        (   rg_finalize(Out, Repo, Id, GitBefore, AcceptanceJson, RunInfo) -> true
        ;   throw(rt_error('regressions.json cannot be written'))
        ),
        rt_git_after(Repo, GitAfter),
        rt_build_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                         BundleJson, Selection, DiscoveryJson,
                         AcceptanceJson, GitBefore, GitAfter, Pass, BQ,
                         TotalUsage, RunInfo, TStart, Report0),
        wp_json_get(RunInfo, review_gate, @(false), ReviewGateJ),
        (   ReviewGateJ == @(true)
        ->  rt_review_gate(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                           BundleJson, Selection, DiscoveryJson,
                           AcceptanceJson, GitBefore, BQ, TotalUsage,
                           RunInfo, TStart, Pass, ReportIn)
        ;   ReportIn = Report0
        )
    ).

%% The caller's history file, or the one that the spec names.
rt_history_options(Spec, Options, HistOptions) :-
    (   wp_opt(Options, history_file, '', HF0), HF0 == '',
        Spec = json(_), rt_optional_one(Spec, history_file(HF))
    ->  HistOptions = [history_file(HF)]
    ;   HistOptions = Options
    ).

%% ---- the artifact directory ---------------------------------------------
%%
%% A run writes its files by fixed names, and a directory that is used again
%% holds those of the run before. No file goes and none is written over but
%% those of this tool, and a task that is refused leaves an earlier run whole.

rt_closure_files(['task.json', 'charter.json', 'selection.json',
                  'discovery.json', 'acceptance.json', 'context.json',
                  'repairs.json', 'regressions.json', 'patch.json',
                  'changes.patch']).

%% What a run with these switches writes, or reads as its own.
rt_run_files(ReviewGate, Manifest, Files) :-
    rt_closure_files(Closure),
    Bundle = ['report.json', 'tests.json', 'tests.log', 'git.json',
              'rollback.json', 'acceptance/run.sh', 'tasks/task-1'],
    ( ReviewGate == true -> Review = ['review.json', 'gate_review.json'] ; Review = [] ),
    (   memberchk(true, [ReviewGate, Manifest]) -> Sealed = ['manifest.json']
    ;   Sealed = []
    ),
    append([Closure, Bundle, Review, Sealed], Files).

%% rt_out_state(+Out, +Names, -State): others(Files) where files with Names
%% stand there that are not this tool's; else `run' where a run of it stands,
%% `again' where its task was refused or did not end, and `new'. Beside a run
%% the Names are the run's own; a review and a manifest say whose they are.
rt_out_state(Out, Names, State) :-
    (   rt_own_closure(Out)
    ->  wp_file(Out, 'report.json', Report),
        ( exists_file(Report) -> State0 = run ; State0 = again ),
        findall(N, ( member(N, ['review.json', 'gate_review.json', 'manifest.json']),
                     memberchk(N, Names) ), Ask)
    ;   State0 = new, Ask = Names
    ),
    findall(N, ( member(N, Ask), wp_file(Out, N, F),
                 access_file(F, exist), \+ rt_own_json(F),
                 \+ ( N == 'manifest.json', wp_own_manifest(F) ) ), Others),
    ( Others == [] -> State = State0 ; State = others(Others) ).

rt_own_closure(Out) :-
    member(N, ['task.json', 'report.json', 'apply.json']),
    wp_file(Out, N, F), rt_own_json(F), !.
rt_own_closure(Out) :-                          % a prompt run
    wp_file(Out, 'backup.json', F), wp_read_json_file(F, J), J = json(_),
    \+ wp_json_get(J, snapshots, none, none).

rt_own_json(File) :-
    exists_file(File), wp_read_json_file(File, J), J = json(_),
    wp_json_get(J, tool, '', bugyguard).

%% Where a refused task writes its closure: '' for nowhere, as a run, files
%% of the user and the repository itself stay as they are.
rt_refused_out(Out, Repo, OutR) :-
    rt_closure_files(Names),
    (   rt_out_state(Out, Names, State), memberchk(State, [new, again]),
        \+ rt_out_in_repo(Out, Repo)
    ->  rt_take_out_dir(Out, [pass- @(false)]), OutR = Out
    ;   OutR = ''
    ).

%% The directory lies in the repository, where git does not ignore it.
rt_out_in_repo(Out, Repo) :-
    Repo \== '', rt_canonical_path(Out, Real), rt_path_inside(Repo, Real),
    wp_file(Real, 'task.json', F), codegen_shell_quote(F, QF),
    atom_concat('check-ignore -q -- ', QF, Args),
    \+ rt_git_run(Repo, Args, 0, _).

%% The directory is this task's from here on. task.json says so first: a run
%% that is killed has no other word.
rt_take_out_dir(Out, Fields) :-
    (   catch(( wp_ensure_dir(Out),
                wp_write_json_file(Out, 'task.json',
                                   json([tool-bugyguard, kind-'repo-task'|Fields])) ),
              _, fail)
    ->  true
    ;   rt_no_out_dir(Out)
    ).

%% What this run does not write must not read as its own. Only files by name,
%% those of the run before and of its tasks; a review and a manifest say
%% themselves whose they are.
rt_forget_last_run(Out) :-
    rt_task_dirs(Out, TaskDirs),
    Both = ['report.json', 'charter.json', 'repairs.json', 'patch.json',
            'changes.patch', 'rollback.json', 'git.json', 'tests.json',
            'tests.log'],
    Own = ['selection.json', 'discovery.json', 'acceptance.json',
           'context.json', 'regressions.json', 'apply.json'],
    Tasks = ['knowledge.json', 'formal_representation.json',
             'transformations.json', 'proof.json', 'execution.json',
             'workspace_verification.json', 'counterexample_analysis.json',
             'cache.json', 'evidence.json'],
    %% the directory of a task says that it is this tool's (wp_run_dir/1) by a
    %% backup.json with no file in it, the one that a run begins with
    forall(member(Dir, TaskDirs),
           wp_kept(wp_renew_json_file(Dir, 'backup.json', json([enabled- @(false), snapshots-[]])))),
    findall(F, ( ( Dir = Out, member(Names, [Both, Own])
                 ; member(Dir, TaskDirs), member(Names, [Both, Tasks]) ),
                 member(N, Names), wp_file(Dir, N, F) ), Files),
    findall(F, ( member(N, ['review.json', 'gate_review.json',
                            'semantic_review.json', 'manifest.json']),
                 wp_file(Out, N, F), rt_own_json(F) ), Marked),
    append(Files, Marked, All),
    rt_delete_files(All),
    wp_forget_campaign(Out).

%% The directories of the tasks, in their order.
rt_task_dirs(Out, Dirs) :-
    wp_file(Out, 'tasks', TasksDir),
    ( catch(directory_files(TasksDir, Subs), _, fail) -> true ; Subs = [] ),
    findall(I-D, ( member(S, Subs), atom_concat('task-', A, S),
                   catch(atom_number(A, I), _, fail), integer(I),
                   wp_file(TasksDir, S, D) ), Ps0),
    keysort(Ps0, Ps),
    findall(D, member(_-D, Ps), Dirs).

rt_clear_checks(acceptance_bundle).
rt_clear_checks(acceptance_script(Checks)) :-
    findall(F, ( member(check(_, _, _, _, Log, Rc), Checks),
                 member(F, [Log, Rc]) ), Files),
    rt_delete_files(Files).

rt_delete_files(Files) :-
    forall(( member(F, Files), exists_file(F) ),
           ( catch(delete_file(F), _, fail) -> true
           ; format(atom(M), 'a file of an earlier run cannot be removed: ~w', [F]),
             throw(error(io_error(delete, F), M))
           )).

rt_repo_history_append(Options, Report, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, Usage, _Src, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_bool_json(Pass, PassJ),
        wp_json_get(Q, task_id, '', Id),
        wp_json_get(Q, objective, '', Obj),
        wp_json_get(Q, repository, '', Repo),
        wp_json_get(Q, dry_run, @(false), DryJ),
        wp_json_get(Q, test_pass, @(false), TestPass),
        wp_json_get(Q, acceptance_pass, @(false), AccPass),
        wp_json_get(Q, rolled_back, @(false), RolledBack),
        wp_json_get(Q, git_committed, @(false), GitCommitted),
        wp_json_get(Q, git, json([]), GitJ),
        wp_commit_hash(GitCommitted, GitJ, CommitHash),
        wp_json_get(Q, review, @(null), ReviewOut),
        wp_json_get(Q, repairs, json([]), RepJ),
        wp_json_get(RepJ, requested, 0, RepReq),
        wp_json_get(RepJ, used, 0, RepUsed),
        wp_json_get(Q, regressions, json([]), RegJ),
        wp_json_get(RegJ, loaded, 0, RegLoaded),
        wp_json_get(RegJ, added, 0, RegAdded),
        wp_json_get(RegJ, recorded, 0, RegRecorded),
        wp_json_get(Q, error, '', Err),
        % the tasks' own records carry their calls: this one has the calls
        % that no other has, the repairs' questions
        wp_json_get(RepJ, attempts, [], RepRows),
        wp_bundle_sum_usage(RepRows, OwnUsage),
        rt_usage_rest(Usage, OwnUsage, TasksUsage),
        Entry = json([ts-Now, tool-bugyguard, kind-'repo-task',
                      version-Version, pass-PassJ, task_id-Id,
                      objective-Obj, repo-Repo,
                      dry_run-DryJ, test_pass-TestPass,
                      acceptance_pass-AccPass, rolled_back-RolledBack,
                      git_committed-GitCommitted,
                      commit_hash-CommitHash, review-ReviewOut,
                      repairs_requested-RepReq, repairs_used-RepUsed,
                      regressions_loaded-RegLoaded,
                      regressions_added-RegAdded,
                      regressions_recorded-RegRecorded,
                      tokens-OwnUsage, tokens_of_tasks-TasksUsage,
                      seconds-TotalSec,
                      artifacts-Out, error-Err]),
        wp_history_put(File, Entry)
    ).

rt_run_attempt(Ctx, Out, AttemptNo, Left, AccRev, Used, PriorUsage, Result) :-
    Ctx = rt_ctx(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                 BundleJson, BundleOpts, GitBefore, Selection,
                 AccInfo, RunInfo, DiscoveryJson),
    rt_clear_checks(AccInfo),
    wp_stats(Sb),
    (   catch(workflow_bundle_run(BundleJson, [in_task(true)|BundleOpts], BR0), E,
              ( ( E = wp_stopped(Msg) -> true ; format(atom(Msg), 'bundle raised ~q', [E]) ),
                BR0 = failed(Msg) ))
    ->  true
    ;   BR0 = failed('the bundle ended without a result')
    ),
    (   BR0 = failed(Why)
    ->  % its tasks may have written: what it did not take back goes back here
        rt_take_back(Out, Repo, GitBefore, RunInfo, Why, Why1, Back),
        BPass = false, BQ = json([pass- @(false), faults-[Why1]|Back]),
        wp_stats(Sa), wp_usage(Sb, Sa, 0, 0, BUsage, _)
    ;   BR0 = wp_report(BPass, BQ, BUsage, _BSrc, _BSec, _BOut)
    ),
    rt_build_acceptance(Out, AccInfo, BQ, AcceptanceJson),
    rt_put_json(Out, 'acceptance.json', AcceptanceJson),
    wp_json_get(AcceptanceJson, pass, @(false), AccPassJ),
    ( BPass == true, AccPassJ == @(true) -> Pass = true ; Pass = false ),
    (   Pass == false, Left > 0
    ->  (   catch(rt_repair_plan(BQ, AcceptanceJson, TaskIdx, TaskRow, FailingTest),
                  E1, ( E1 = rt_no_repair(NotTried) -> true ; rt_why(E1, NotTried) ))
        ->  true
        ;   NotTried = 'no task to repair was found'
        )
    ;   NotTried = ''
    ),
    (   var(NotTried)
    ->  rt_repair_attempt(AttemptNo, TaskIdx, TaskRow, FailingTest,
                          Outcome, RepairUsage, RepairJson),
        Acc1 = [RepairJson|AccRev],
        Used1 is Used + 1,
        rt_usage_add(PriorUsage, BUsage, U1),
        rt_usage_add(U1, RepairUsage, UsageSoFar),
        (   Outcome = repaired(ReplyJ, _Faults)
        ->  (   % the bundle gave the files back: they are the user's since
                wp_json_get(BQ, rolled_back, @(false), @(true)) -> true
            ;   rt_task_artifacts(BQ, TaskDirs),
                wp_bundle_collect_snapshots(TaskDirs, Snaps),
                wp_rollback_workspace(Snaps, Out, _RollRows, _Rolled)
            ),
            rt_update_bundle_sheets(BundleJson, TaskIdx, ReplyJ,
                                    BundleJson2),
            wp_opt(BundleOpts, repaired, [], Repaired),
            wp_json_get(TaskRow, source, model, Source),
            Ctx2 = rt_ctx(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                          BundleJson2, [repaired([TaskIdx-Source|Repaired])|BundleOpts],
                          GitBefore, Selection,
                          AccInfo, RunInfo, DiscoveryJson),
            Left1 is Left - 1,
            AttemptNo1 is AttemptNo + 1,
            rt_run_attempt(Ctx2, Out, AttemptNo1, Left1, Acc1, Used1,
                           UsageSoFar, Result)
        ;   Result = rt_result(false, BQ, AcceptanceJson, UsageSoFar,
                               Acc1, Used1, '')
        )
    ;   rt_usage_add(PriorUsage, BUsage, TotalUsage),
        Result = rt_result(Pass, BQ, AcceptanceJson, TotalUsage,
                           AccRev, Used, NotTried)
    ).

%% rt_take_back(+Out, +Repo, +GitBefore, +RunInfo, +Why0, -Why, -Fields): the
%% files that the tasks of a run wrote go back, where that was asked for.
%% Where a commit was made they stay, as without them it would read as
%% undone, and the reason names it. Fields has the run's own commit, as git
%% answered it.
rt_take_back(Out, Repo, GitBefore, RunInfo, Why0, Why, [rolled_back-RB, rollback-Rows|Own]) :-
    (   rt_git_run(Repo, 'rev-parse HEAD', 0, Now),
        \+ wp_json_get(GitBefore, head, '', Now)
    ->  RB = @(false), Rows = [],
        format(atom(Why), '~w; the repository has a new commit: ~w', [Why0, Now]),
        (   catch(nb_getval('$bugyguard_git', Git), _, fail), Git = json(_),
            wp_json_get(Git, committed, @(false), @(true)), wp_json_get(Git, head_after, '', Now)
        ->  Own = [git-Git, git_committed- @(true)]
        ;   Own = []
        )
    ;   Why = Why0, Own = [],
        (   wp_json_get(RunInfo, rollback_on_failure, @(false), @(true))
        ->  rt_task_dirs(Out, TaskDirs),
            wp_bundle_collect_snapshots(TaskDirs, Snaps),
            wp_rollback_workspace(Snaps, Out, Rows, RolledBack),
            wp_bool_json(RolledBack, RB)
        ;   RB = @(false), Rows = []
        )
    ).

%% The task to repair and the check that failed, or rt_no_repair(Why).
rt_repair_plan(BQ, AcceptanceJson, TaskIdx, TaskRow, FailingTest) :-
    wp_json_get(BQ, tasks, [], Rows),
    wp_json_get(BQ, task_count, 0, Req),
    wp_json_get(BQ, tasks_completed, 0, Comp),
    (   Rows \== [], Req =:= Comp, length(Rows, Comp),
        forall(member(R, Rows),
               wp_json_get(R, pass, @(false), @(true)))
    ->  true
    ;   throw(rt_no_repair('a task did not pass itself: no test of it has run'))
    ),
    (   rt_failing_check(AcceptanceJson, BQ, Cmd, Expect, Exit, Log, Tail, Chars)
    ->  true
    ;   throw(rt_no_repair('no check came out wrong'))
    ),
    FailingTest = json([configured- @(true), pass- @(false),
                        command-Cmd, dir-'', expect_exit-Expect,
                        exit-Exit, log-Log,
                        log_chars-Chars, log_tail-Tail, timeout_ms-0]),
    (   Rows = [RowOnly]
    ->  TaskRow = RowOnly,
        wp_json_get(TaskRow, index, 1, TaskIdx)
    ;   rt_rows_named(Rows, Tail, InOutput),
        (   InOutput == [] -> rt_rows_named(Rows, Cmd, Matches)
        ;   Matches = InOutput
        ),
        (   Matches = [TaskIdx-TaskRow] -> true
        ;   Matches == []
        ->  throw(rt_no_repair('the output of the failing check names no task'))
        ;   throw(rt_no_repair('the output of the failing check names more than one task'))
        )
    ).

%% The tasks that a failing check names: its output says which one failed,
%% its command may name them all.
rt_rows_named(Rows, Text, Matches) :-
    findall(I-R, ( nth1(I, Rows, R), rt_task_row_matches(R, Text) ), Matches).

rt_failing_check(AcceptanceJson, _BQ, Cmd, Expect, Exit, Log, Tail, Chars) :-
    wp_json_get(AcceptanceJson, checks, [], Checks),
    member(C, Checks),
    wp_json_get(C, pass, @(false), @(false)),
    wp_json_get(C, exit, not_run, Exit), integer(Exit),
    !,
    rt_check_fields(C, Cmd, Expect, Log, Tail, Chars).
%% No check has an exit where the time was over: the one that was at work then
%% is the first with none. (The script that runs the checks is none of them:
%% a stored one would run itself.)
rt_failing_check(AcceptanceJson, BQ, Cmd, Expect, Exit, Log, Tail, Chars) :-
    wp_json_get(BQ, test, json([]), Test),
    wp_json_get(Test, pass, @(false), @(false)),
    wp_json_get(Test, exit, not_run, Exit), integer(Exit),
    wp_json_get(AcceptanceJson, checks, [], Checks),
    member(C, Checks),
    wp_json_get(C, exit, not_run, not_run),
    !,
    rt_check_fields(C, Cmd, Expect, Log, Tail, Chars).

rt_check_fields(C, Cmd, Expect, Log, Tail, Chars) :-
    wp_json_get(C, command, '', Cmd0), rt_atom(Cmd0, Cmd),
    wp_json_get(C, expect_exit, 0, Expect),
    wp_json_get(C, log, '', Log0), rt_atom(Log0, Log),
    wp_json_get(C, log_tail, '', Tail0), rt_atom(Tail0, Tail),
    wp_json_get(C, log_chars, 0, Chars).

rt_task_row_matches(Row, Search) :-
    wp_json_get(Row, name, '', Name0),
    rt_atom(Name0, Name),
    Name \== '',
    once(( sub_atom(Search, B, _, A, Name),
           rt_word_edges(Search, B, A) )).

%% NAME stands at B with A characters after it as a word of its own: `add'
%% is no match in `add_two'.
rt_word_edges(Text, B, A) :-
    (   B =:= 0 -> true
    ;   B1 is B - 1, sub_atom(Text, B1, 1, _, C0), \+ rt_word_char(C0)
    ),
    (   A =:= 0 -> true
    ;   atom_length(Text, L), E is L - A,
        sub_atom(Text, E, 1, _, C1), \+ rt_word_char(C1)
    ).

rt_word_char(C) :- ( C == '_' ; char_type(C, alnum) ), !.

rt_repair_attempt(AttemptNo, TaskIdx, TaskRow, FailingTest,
                  Outcome, RepairUsage, RepairJson) :-
    wp_json_get(TaskRow, prompt, '', Prompt0), rt_atom(Prompt0, Prompt),
    wp_json_get(TaskRow, name, '', Name0), rt_atom(Name0, Name),
    wp_json_get(TaskRow, artifacts, '', TaskOut0), rt_atom(TaskOut0, TaskOut),
    wp_stats(Sb),
    get_time(Tb),
    (   catch(wp_repair_ask(Prompt, [name(Name)], TaskOut, FailingTest, O),
              E, ( format(atom(Msg), 'repair raised ~w', [E]),
                   O = rejected([Msg], none) ))
    ->  Outcome = O
    ;   Outcome = rejected(['repair call failed'], none)
    ),
    wp_stats(Sa),
    get_time(Ta),
    wp_usage(Sb, Sa, Tb, Ta, RepairUsage, _Sec),
    (   Outcome = repaired(ReplyJ, Faults)
    ->  AccJ = @(true), ReplyVal = ReplyJ
    ;   Outcome = rejected(Faults, ReplyVal),
        AccJ = @(false)
    ),
    RepairJson = json([attempt-AttemptNo, accepted-AccJ,
                       task-TaskIdx, name-Name, faults-Faults,
                       reply-ReplyVal, test-FailingTest,
                       tokens-RepairUsage]).

rt_update_bundle_sheets(BundleJson, TaskIdx, ReplyJ, BundleJson2) :-
    wp_json_get(BundleJson, tasks, [], Tasks),
    nth1(TaskIdx, Tasks, Task0),
    wp_json_replace(Task0, sheets, ReplyJ, Task1),
    wp_json_replace(Task1, method, plan, Task2),
    rt_replace_at(TaskIdx, Tasks, Task2, Tasks2),
    wp_json_replace(BundleJson, tasks, Tasks2, BundleJson2).

rt_replace_at(1, [_|Xs], X, [X|Xs]) :- !.
rt_replace_at(I, [H|Xs], X, [H|Ys]) :-
    I > 1, I1 is I - 1,
    rt_replace_at(I1, Xs, X, Ys).

rt_task_artifacts(BQ, Dirs) :-
    wp_json_get(BQ, tasks, [], Rows),
    findall(D,
            ( member(Row, Rows),
              wp_json_get(Row, artifacts, '', D0),
              rt_atom(D0, D), D \== ''
            ),
            Dirs).

%% The usage without a part of it.
rt_usage_rest(Usage, Part, json(Rest)) :-
    findall(K-V,
            ( member(K, [calls, prompt_tokens, completion_tokens, seconds]),
              wp_json_get(Usage, K, 0, V1),
              wp_json_get(Part, K, 0, V2),
              V is V1 - V2
            ),
            Rest).

rt_usage_add(A, B, C) :-
    wp_json_get(A, calls, 0, C1),
    wp_json_get(B, calls, 0, C2),
    wp_json_get(A, prompt_tokens, 0, P1),
    wp_json_get(B, prompt_tokens, 0, P2),
    wp_json_get(A, completion_tokens, 0, Q1),
    wp_json_get(B, completion_tokens, 0, Q2),
    wp_json_get(A, seconds, 0, S1),
    wp_json_get(B, seconds, 0, S2),
    Calls is C1 + C2, Prompt is P1 + P2,
    Completion is Q1 + Q2, Sec is S1 + S2,
    C = json([calls-Calls, prompt_tokens-Prompt,
              completion_tokens-Completion, seconds-Sec]).

%% ---- review-gated delivery ---------------------------------------------
%%
%% With review_gate/review true the bundle defers its commit; closure is
%% written and independently reviewed first. Accepted runs may then commit the
%% applied files and update closure git/revision evidence; rejected runs fail
%% the task, skip the commit and restore task snapshots when rollback was
%% requested.

rt_review_gate(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
               BundleJson, Selection, DiscoveryJson, AcceptanceJson,
               GitBefore, BQ, Usage, RunInfo, TStart, Pass0, Report) :-
    rt_review(Out, RV0),
    (   catch(wrv_keep_gate_review(Out), _, fail) -> true
    ;   throw(rt_error('gate_review.json cannot be written'))
    ),
    RV0 = wp_report(Accepted0, RQ0, _, _, _, _),
    rt_review_summary(RQ0, Accepted0, Summary),
    wp_json_get(RunInfo, dry_run, @(false), DryJ),
    wp_json_get(RunInfo, rollback_on_failure, @(false), RollJ),
    rt_task_artifacts(BQ, TaskDirs),
    wp_bundle_collect_snapshots(TaskDirs, Snaps0),
    wp_settled_snapshots(Snaps0, Snaps),            % as they are before the commit
    ( Pass0 == true, Accepted0 == true -> Commits = true ; Commits = false ),
    rt_gate_commit(DryJ, WriteDir, CommitMsg, Commits, BQ, TaskDirs, Out,
                   CommitOk, CommitError, BQ1),
    (   Commits == true
    ->  (   CommitOk == true
        ->  FinalPass = true, FinalError = '', BQ2 = BQ1
        ;   FinalPass = false, FinalError = CommitError,
            ( RollJ == @(true) -> rt_gate_rollback(Snaps, Out, BQ1, BQ2) ; BQ2 = BQ1 )
        )
    ;   FinalPass = false,
        wp_json_get(Summary, failed, 0, RQFailed),
        wp_json_get(Summary, findings, [], Found),
        (   Pass0 == true
        ->  format(atom(FinalError),
                   'review gate rejected: ~w failed check(s): ~w', [RQFailed, Found])
        ;   rt_run_error(Pass0, BQ, AcceptanceJson, FinalError)
        ),
        (   Pass0 == true, RollJ == @(true)
        ->  rt_gate_rollback(Snaps, Out, BQ1, BQ2)
        ;   BQ2 = BQ1
        )
    ),
    rt_git_after(Repo, GitAfter),
    rt_seconds(TStart, TotalSec),
    rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                     GitBefore, GitAfter, FinalPass, BQ2, Usage, TotalSec,
                     FinalError, RunInfo, Quality1),
    rt_add_review_closure(Out, Summary, Quality1, Quality2),
    rt_review(Out, RVFinal),
    RVFinal = wp_report(FinalAccepted, RQFinal, _, _, _, _),
    (   FinalPass == true, FinalAccepted \== true
    ->  GatePass = false,
        rt_review_summary(RQFinal, FinalAccepted, LateSummary),
        wp_json_get(LateSummary, findings, [], Late),
        format(atom(LateError),
               'the review after delivery rejected the run: ~w', [Late]),
        % a commit stays; with none the files go back, where that was asked for
        (   RollJ == @(true), wp_json_get(BQ2, git_committed, @(false), @(false))
        ->  rt_gate_rollback(Snaps0, Out, BQ2, BQ3), rt_git_after(Repo, GitEnd)
        ;   BQ3 = BQ2, GitEnd = GitAfter
        ),
        rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                         BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                         GitBefore, GitEnd, false, BQ3, Usage, TotalSec,
                         LateError, RunInfo, QualityL),
        % the gate's last word, in every file that quotes its review
        rt_add_review_closure(Out, LateSummary, QualityL, Quality3),
        wrv_keep_gate_review(Out)
    ;   GatePass = FinalPass, Quality3 = Quality2
    ),
    Report = wp_report(GatePass, Quality3, Usage, repo_task, TotalSec, Out).

rt_review(Out, RV) :-
    (   catch(workflow_review_run(Out, [], RV), E,
              ( rt_why(E, Why), format(atom(M), 'the review raised ~w', [Why]), throw(rt_error(M)) ))
    ->  true
    ;   throw(rt_error('the review gave no answer, as where review.json cannot be written'))
    ).

rt_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

%% The commit that the bundle was told nothing of, with the files and the
%% evidence of one that it makes itself: also where it is not tried (Commits
%% is false), and where git refuses it.
rt_gate_commit(@(true), _WriteDir, _CommitMsg, _, BQ, _, _Out, true, '', BQ) :- !.
rt_gate_commit(_, _WriteDir, '', _, BQ, _, _Out, true, '', BQ) :- !.
rt_gate_commit(_, WriteDir, CommitMsg, Commits, BQ, TaskDirs, Out, Ok, Error, BQOut) :-
    wp_json_get(BQ, tasks, [], TaskRows),
    wp_bundle_applied_rows(TaskRows, AppliedRows),
    wp_bundle_same_rows(TaskDirs, SameRows),
    wp_commit_rows(WriteDir, CommitMsg, AppliedRows, SameRows, Rows),
    wp_git_before(WriteDir, WpGB),
    wp_git_finish(WriteDir, WpGB, CommitMsg, Commits, Rows,
                  GitJson, GitCommitted, Ok),
    nb_setval('$bugyguard_git', GitJson),             % for rt_take_back/7
    wp_bool_json(GitCommitted, GCJ),
    wp_json_replace(BQ, git, GitJson, B1),
    wp_json_replace(B1, git_committed, GCJ, BQOut),
    rt_json_replace_file(Out, 'report.json',
                         [git-GitJson, git_committed-GCJ]),
    rt_put_json(Out, 'git.json', GitJson),
    (   Ok == true
    ->  Error = ''
    ;   wp_json_get(GitJson, error, '', GErr),
        (   GErr == ''
        ->  Error = 'deferred commit failed'
        ;   format(atom(Error), 'deferred commit failed: ~w', [GErr])
        )
    ).

rt_gate_rollback(Snaps, Out, BQ, BQOut) :-
    wp_rollback_workspace(Snaps, Out, RollbackRows, RolledBack),
    wp_bool_json(RolledBack, RBJ),
    wp_json_replace(BQ, rolled_back, RBJ, B1),
    wp_json_replace(B1, rollback, RollbackRows, BQOut),
    rt_json_replace_file(Out, 'report.json',
                         [rolled_back-RBJ, rollback-RollbackRows]),
    rt_put_json(Out, 'rollback.json',
                json([requested- @(true), rolled_back-RBJ,
                      rows-RollbackRows])).

rt_add_review_closure(Out, Summary, Quality1, Quality2) :-
    wp_json_replace(Quality1, review, Summary, Quality2),
    rt_json_replace_file(Out, 'task.json', [review-Summary]),
    rt_json_replace_file(Out, 'charter.json', [review-Summary]),
    rt_json_replace_file(Out, 'report.json', [review-Summary]).

rt_json_replace_file(Out, Name, Updates) :-
    wp_file(Out, Name, File),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, J0), J0 = json(_) ), _, fail)
    ->  rt_apply_json_updates(Updates, J0, J),
        rt_put_json(Out, Name, J)
    ;   true
    ).

rt_apply_json_updates([], J, J).
rt_apply_json_updates([K-V|Rest], J0, J) :-
    wp_json_replace(J0, K, V, J1),
    rt_apply_json_updates(Rest, J1, J).

rt_discover_checked(Repo, WriteDir, Spec, BundleJson, DiscoveryJson,
                    Pass, Error) :-
    (   catch(rt_discover(Repo, WriteDir, Spec, BundleJson, DiscoveryJson),
              E,
              ( format(atom(Msg), 'repository discovery failed: ~q', [E]),
                Pass = false, Error = Msg,
                DiscoveryJson = json([tracked_count-0, pass- @(false),
                                      analysis-failed, error-Msg,
                                      symbols-[], target_files-[],
                                      related_files-[], test_files-[],
                                      manifests-[], confidence-0,
                                      completeness-json([]),
                                      limitations-[Msg]])
              ))
    ->  true
    ;   format(atom(Msg), 'repository discovery failed: no result', []),
        Pass = false, Error = Msg,
        DiscoveryJson = json([tracked_count-0, pass- @(false),
                              analysis-failed, error-Msg,
                              symbols-[], target_files-[], related_files-[],
                              test_files-[], manifests-[], confidence-0,
                              completeness-json([]), limitations-[Msg]])
    ).

rt_fail_report(TStart, Out, Id, Obj, Repo, DryJ, Error, Report) :-
    rt_no_discovery(NoDiscovery),
    rt_fail_report_with_discovery(TStart, Out, Id, Obj, Repo, DryJ, Error,
                                  NoDiscovery, Report).

rt_fail_report_with_discovery(TStart, Out, Id, Obj, Repo, DryJ, Error,
                              DiscoveryJson, Report) :-
    rt_seconds(TStart, TotalSec),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    BQ = json([pass- @(false)]),
    %% nothing was written: the target is the one of before, where it is one
    rt_git_info_or_none(Repo, Git),
    rt_no_acceptance(NoAcceptance),
    NoRun = json([started- @(false), dry_run-DryJ, work_repo-'',
                  target_workspace-'', workspace-'', patch_apply_dir-'']),
    rt_put_json(Out, 'discovery.json', DiscoveryJson),
    rt_put_json(Out, 'acceptance.json', NoAcceptance),
    rt_write_closure(Out, Id, Obj, Repo, '', '', '', json([]), @(null),
                     DiscoveryJson, NoAcceptance, Git, Git, false,
                     BQ, Zero, TotalSec, Error, NoRun, QualityJson),
    Report = wp_report(false, QualityJson, Zero, repo_task, TotalSec, Out).

%% A run that stopped before its closure was whole (a file of it that cannot
%% be written, a repository that git cannot read any more): its files go back
%% and it has a report. Out is '' in it where not even that can be written.
rt_stopped_report(TStart, Stats, Out, Prep, Why, Report) :-
    Prep = prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg, BundleJson, _,
                GitBefore, Selection, _, RunInfo, _),
    rt_take_back(Out, Repo, GitBefore, RunInfo, Why, Error, Back),
    rt_git_info_or_none(Repo, GitAfter),
    ignore(catch(rt_take_out_dir(Out, [task_id-Id, repository-Repo,
                                       pass- @(false), error-Error]), _, true)),
    rt_seconds(TStart, TotalSec),
    wp_stats(Stats1), wp_usage(Stats, Stats1, 0, 0, Usage, _),
    rt_no_acceptance(NoAcceptance),
    rt_no_discovery(NoDiscovery),
    member(Dir, [Out, '']),
    catch(rt_write_closure(Dir, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                           BundleJson, Selection, NoDiscovery, NoAcceptance,
                           GitBefore, GitAfter, false,
                           json([pass- @(false)|Back]), Usage, TotalSec,
                           Error, RunInfo, QualityJson), _, fail),
    !,
    Report = wp_report(false, QualityJson, Usage, repo_task, TotalSec, Dir).

rt_seconds(TStart, TotalSec) :-
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000.

rt_git_after(Repo, Git) :-
    (   catch(rt_git_info(Repo, Git), _, fail) -> true
    ;   rt_git_why(Repo, Why),
        format(atom(Msg), 'git cannot read the repository any more: ~w', [Why]),
        throw(rt_error(Msg))
    ).

rt_git_info_or_none(Repo, Git) :-
    (   Repo \== '', exists_directory(Repo), catch(rt_git_info(Repo, Git), _, fail)
    ->  true
    ;   Git = json([root-'', head-'', branch-'', status-[], dirty- @(false)])
    ).

rt_no_acceptance(json([configured- @(false), checks-[], count-0,
                       passed-0, failed-0, pass- @(false)])).

rt_no_discovery(json([tracked_count-0, pass- @(false),
                      analysis-not_run, symbols-[], target_files-[],
                      related_files-[], test_files-[], manifests-[],
                      confidence-0, completeness-json([]), limitations-[]])).

rt_build_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                 BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                 GitBefore, GitAfter, Pass, BQ, Usage, RunInfo, TStart, Report) :-
    rt_seconds(TStart, TotalSec),
    rt_run_error(Pass, BQ, AcceptanceJson, Error),
    rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                     GitBefore, GitAfter, Pass, BQ, Usage, TotalSec, Error,
                     RunInfo, QualityJson),
    Report = wp_report(Pass, QualityJson, Usage, repo_task, TotalSec, Out).

%% Why a run did not pass: the task that failed and its faults, the commit
%% that git refused, or the first check that came out wrong.
rt_run_error(true, _, _, '') :- !.
rt_run_error(_, BQ, AcceptanceJson, Error) :-
    (   wp_json_get(BQ, error, '', E0), E0 \== ''
    ->  Error = E0
    ;   wp_json_get(BQ, faults, [], [F|_])
    ->  Error = F
    ;   wp_json_get(BQ, git, json([]), Git),
        wp_json_get(Git, status, '', commit_failed)
    ->  wp_json_get(Git, error, '', GErr),
        format(atom(Error), 'commit failed: ~w', [GErr])
    ;   rt_failing_check(AcceptanceJson, BQ, Cmd, Expect, Exit, _, _, _)
    ->  format(atom(Error), 'exit ~w where ~w was expected: ~w', [Exit, Expect, Cmd])
    ;   Error = ''
    ).

rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg, BundleJson,
                 Selection, DiscoveryJson, AcceptanceJson, GitBefore, GitAfter,
                 Pass, BQ, Usage, TotalSec, Error, RunInfo, QualityJson) :-
    wp_bool_json(Pass, PassJ),
    rt_quality(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg, BundleJson,
               Selection, DiscoveryJson, AcceptanceJson, GitBefore, GitAfter,
               PassJ, BQ, Usage, TotalSec, Error, RunInfo, QualityJson),
    wp_json_get(QualityJson, revision_before, '', HeadB),
    wp_json_get(QualityJson, revision_after, '', HeadA),
    wp_json_get(QualityJson, branch_before, '', BranchB),
    wp_json_get(QualityJson, branch_after, '', BranchA),
    wp_json_get(QualityJson, status_before, [], StatusB),
    wp_json_get(QualityJson, status_after, [], StatusA),
    wp_json_get(QualityJson, git, json([]), GitOut),
    wp_json_get(QualityJson, git_committed, @(false), GitCommitted),
    wp_json_get(QualityJson, patch, json([]), PatchJson),
    wp_json_get(QualityJson, repairs, json([]), RepairsJson),
    wp_json_get(QualityJson, regressions, json([]), RegJson),
    wp_json_get(QualityJson, test_pass, @(false), TestPass),
    wp_json_get(QualityJson, rolled_back, @(false), RolledBack),
    wp_json_get(QualityJson, tasks_requested, 0, Req),
    wp_json_get(QualityJson, tasks_completed, 0, Comp),
    wp_json_get(QualityJson, dry_run, @(false), DryJ),
    wp_json_get(QualityJson, work_repo, '', WorkRepo),
    wp_json_get(QualityJson, target_workspace, '', TargetWorkspace),
    wp_json_get(QualityJson, patch_apply_dir, '', ApplyDir),
    wp_json_get(QualityJson, target_unchanged, @(false), TargetUnchangedJ),
    wp_json_get(QualityJson, context, json([]), ContextJson),
    wp_json_get(ContextJson, pass, @(false), ContextPassJ),
    wp_json_get(RunInfo, review_gate, @(false), GateJ),          % wp_run_over/1 reads it
    Charter = json([tool-bugyguard, kind-'repo-task', task_id-Id,
                    objective-Obj, repository-Repo,
                    revision_before-HeadB, branch_before-BranchB,
                    status_before-StatusB, workspace-WriteDir,
                    dry_run-DryJ, work_repo-WorkRepo,
                    target_workspace-TargetWorkspace,
                    patch_apply_dir-ApplyDir,
                    target_unchanged-TargetUnchangedJ,
                    test_cmd-TestCmd, commit_message-CommitMsg,
                    selection-Selection, discovery-DiscoveryJson,
                    acceptance-AcceptanceJson, context-ContextJson,
                    patch-PatchJson, repairs-RepairsJson,
                    regressions-RegJson,
                    tasks_requested-Req, tasks_completed-Comp]),
    rt_put_json(Out, 'charter.json', Charter),
    rt_put_json(Out, 'selection.json', Selection),
    rt_closure_artifacts(Out, WorkRepo, ArtifactsJson),
    TaskJson = json([tool-bugyguard, kind-'repo-task', task_id-Id,
                     objective-Obj, repository-Repo,
                     revision_before-HeadB, revision_after-HeadA,
                     branch_before-BranchB, branch_after-BranchA,
                     status_before-StatusB, status_after-StatusA,
                     workspace-WriteDir,
                     dry_run-DryJ, review_gate-GateJ, work_repo-WorkRepo,
                     target_workspace-TargetWorkspace,
                     patch_apply_dir-ApplyDir,
                     target_unchanged-TargetUnchangedJ,
                     selection-Selection, discovery-DiscoveryJson,
                     acceptance-AcceptanceJson, context-ContextJson,
                     context_pass-ContextPassJ, pass-PassJ,
                     bundle_pass-PassJ, test_pass-TestPass,
                     rolled_back-RolledBack, git_committed-GitCommitted,
                     commit_message-CommitMsg, git-GitOut,
                     patch-PatchJson, repairs-RepairsJson,
                     regressions-RegJson,
                     tokens-Usage, total_seconds-TotalSec, error-Error,
                     artifacts-ArtifactsJson]),
    rt_put_json(Out, 'task.json', TaskJson).

%% A file of the closure; a refused task may have none (Out is ''). One that
%% cannot be written stops the run and is named.
rt_put_json('', _, _) :- !.
rt_put_json(Out, Name, Json) :-
    (   catch(wp_write_json_file(Out, Name, Json), _, fail)
    ->  true
    ;   format(atom(Msg), '~w cannot be written in ~w', [Name, Out]),
        throw(rt_error(Msg))
    ).

%% The evidence that the run wrote as Name, or None, which is written then. A
%% task that did not start has none, whatever stands there.
rt_evidence(Out, RunInfo, Name, None, Json) :-
    (   Out \== '', \+ wp_json_get(RunInfo, started, @(true), @(false)),
        wp_file(Out, Name, File), exists_file(File),
        wp_read_json_file(File, J), J = json([_|_])
    ->  Json = J
    ;   Json = None, rt_put_json(Out, Name, None)
    ).

rt_quality(Out, Id, Obj, Repo, WriteDir, _TestCmd, _CommitMsg, _BundleJson,
           Selection, DiscoveryJson, AcceptanceJson, GitBefore, GitAfter,
           PassJ, BQ, Usage, TotalSec, Error, RunInfo, QualityJson) :-
    wp_json_get(GitBefore, head, '', HeadB),
    wp_json_get(GitBefore, branch, '', BranchB),
    wp_json_get(GitBefore, status, [], StatusB),
    wp_json_get(GitAfter, head, '', HeadA),
    wp_json_get(GitAfter, branch, '', BranchA),
    wp_json_get(GitAfter, status, [], StatusA),
    wp_json_get(BQ, task_count, 0, Req),
    wp_json_get(BQ, tasks_completed, 0, Comp),
    wp_json_get(BQ, tasks, [], TaskRows),
    wp_json_get(BQ, test_pass, @(false), TestPass),
    wp_json_get(BQ, test, json([]), TestOut),
    wp_json_get(BQ, rolled_back, @(false), RolledBack),
    wp_json_get(BQ, rollback, [], RollbackRows),
    wp_json_get(BQ, git, json([]), GitOut),
    wp_json_get(BQ, git_committed, @(false), GitCommitted),
    wp_json_get(BQ, limits, json([]), LimitsOut),
    wp_json_get(AcceptanceJson, pass, @(false), AccPassJ),
    wp_json_get(AcceptanceJson, count, 0, AccCount),
    wp_json_get(AcceptanceJson, failed, 0, AccFailed),
    rt_patch_json(Out, RunInfo, PatchOut),
    rt_evidence(Out, RunInfo, 'repairs.json',
                json([requested-0, used-0, attempts-[]]), RepairsOut),
    rt_evidence(Out, RunInfo, 'regressions.json',
                json([enabled- @(false), file-'', loaded-0, added-0,
                      checks-[], recorded-0, recorded_commands-[]]), RegOut),
    (   (   wp_json_get(RunInfo, started, @(true), @(false))
        ;   HeadA \== '', HeadB == HeadA, BranchB == BranchA, StatusB == StatusA,
            ( wp_json_get(RunInfo, dry_run, @(false), @(true)) -> true ; rt_files_as_before(Out, BQ) )
        )
    ->  TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
    wp_json_get(RunInfo, dry_run, @(false), DryJ),
    wp_json_get(RunInfo, work_repo, '', WorkRepo),
    wp_json_get(RunInfo, target_workspace, '', TargetWorkspace),
    wp_json_get(RunInfo, patch_apply_dir, '', ApplyDir),
    ( BQ = json(_) -> BundlePass = PassJ ; BundlePass = @(false) ),
    rt_build_context(Out, AcceptanceJson, ContextJson),
    wp_json_get(ContextJson, pass, @(false), CtxPassJ),
    wp_json_get(ContextJson, configured, @(false), CtxConfJ),
    wp_json_get(ContextJson, count, 0, CtxCount),
    wp_json_get(ContextJson, failed, 0, CtxFailed),
    QualityJson = json([pass-PassJ, kind-'repo-task', task_id-Id,
                        objective-Obj, repository-Repo, workspace-WriteDir,
                        dry_run-DryJ, work_repo-WorkRepo,
                        target_workspace-TargetWorkspace,
                        patch_apply_dir-ApplyDir,
                        target_unchanged-TargetUnchangedJ,
                        revision_before-HeadB, revision_after-HeadA,
                        branch_before-BranchB, branch_after-BranchA,
                        status_before-StatusB, status_after-StatusA,
                        selection-Selection, discovery-DiscoveryJson,
                        acceptance-AcceptanceJson, acceptance_pass-AccPassJ,
                        acceptance_count-AccCount, acceptance_failed-AccFailed,
                        context-ContextJson, context_pass-CtxPassJ,
                        context_configured-CtxConfJ, context_count-CtxCount,
                        context_failed-CtxFailed,
                        tasks_requested-Req, tasks_completed-Comp,
                        tasks-TaskRows, test_pass-TestPass,
                        test-TestOut, rolled_back-RolledBack,
                        rollback-RollbackRows, git-GitOut,
                        git_committed-GitCommitted, limits-LimitsOut,
                        patch-PatchOut, repairs-RepairsOut,
                        regressions-RegOut,
                        bundle_pass-BundlePass, error-Error,
                        tokens-Usage, total_seconds-TotalSec,
                        artifacts-Out]).

%% Git says nothing of a file that it ignores, and nothing new of one that had
%% a change before the run: the snapshots know what stood in each.
rt_files_as_before(_, BQ) :-
    wp_json_get(BQ, rolled_back, @(false), @(true)), !.
rt_files_as_before(Out, _) :-
    Out \== '', rt_task_dirs(Out, Dirs), wp_bundle_collect_snapshots(Dirs, Snaps),
    \+ ( member(S, Snaps), ( S = own(Snap, _) -> true ; Snap = S ),
         Snap = snap(Path, Before, _, _), \+ wp_file_is(Path, Before) ).

rt_patch_json(Out, RunInfo, PatchJson) :-
    wp_codes_sha256([], EmptySha),
    ( Out == '' -> CF = '' ; wp_file(Out, 'changes.patch', CF) ),
    None = json([enabled- @(false), path-CF, bytes-0, sha256-EmptySha,
                 files-[], skipped-[]]),
    rt_evidence(Out, RunInfo, 'patch.json', None, PatchJson),
    (   PatchJson == None, CF \== '', \+ catch(write_file_from_codes(CF, []), _, fail)
    ->  format(atom(Msg), 'changes.patch cannot be written in ~w', [Out]), throw(rt_error(Msg))
    ;   true
    ).

%% With no clone of this run, one in work/ is that of an earlier dry run.
rt_closure_artifacts('', _, json([])) :- !.
rt_closure_artifacts(Out, WorkRepo, ArtifactsJson) :-
    ( WorkRepo == '' -> Work = [] ; Work = [work-'work/'] ),
    append(Work,
           [review-'review.json',
            repairs-'repairs.json',
            regressions-'regressions.json',
            charter-'charter.json',
            selection-'selection.json',
            discovery-'discovery.json',
            acceptance-'acceptance.json',
            context-'context.json',
            bundle_report-'report.json',
            tests-'tests.json',
            tests_log-'tests.log',
            tasks-'tasks/',
            git-'git.json',
            rollback-'rollback.json',
            patch-'changes.patch',
            patch_metadata-'patch.json'], Names),
    wp_artifacts_there(Out, Names, ArtifactsJson).

%% ---- preparation -------------------------------------------------------

%% The default directory is a new one: two runs of one second have two.
rt_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  wp_ensure_dir('coding/workflow/runs'),
        get_time(T), Ti is round(T),
        format(atom(Base), 'coding/workflow/runs/task-~d', [Ti]),
        catch(wp_fresh_dir(Base, 0, Out), wp_bad_paths(M), throw(rt_error(M)))
    ;   exists_file(Out0)
    ->  rt_no_out_dir(Out0)
    ;   Out = Out0
    ).

rt_no_out_dir(Out) :-
    format(atom(Msg), 'the artifact directory cannot be written: ~w', [Out]),
    throw(rt_error(Msg)).

rt_prepare(Spec, Options, Out, Prep) :-
    (   Spec = json(_)
    ->  rt_spec_atom(Spec, id, '', Id0),
        ( Id0 == '' -> Id = task ; Id = Id0 ),
        rt_spec_atom(Spec, objective, '', Obj0),
        rt_spec_atom(Spec, prompt, '', Prompt),
        rt_spec_atom(Spec, repo, '', R1),
        rt_spec_atom(Spec, repository, '', R2),
        ( R1 == '' -> RepoRaw = R2 ; RepoRaw = R1 ),
        (   RepoRaw == '' -> Repo = '', NoPath = none
        ;   catch(( rt_canonical_path(RepoRaw, Repo), NoPath = none ),
                  rt_error(NoPath), Repo = RepoRaw)
        ),
        rt_objective(Obj0, Prompt, Spec, Obj),
        ( catch(rt_request_dry_run(Spec, Options, DryRun), _, fail) -> true ; DryRun = true ),
        wp_bool_json(DryRun, DryJ),
        (   catch(( rt_check_spec(Spec),
                    ( NoPath == none -> true ; throw(rt_error(NoPath)) ),
                    rt_build(Spec, Options, Out, Id, Obj, Repo, Prep) ),
                  E,
                  ( rt_why(E, Why),
                    ( E = rt_error(_) -> Msg = Why
                    ; format(atom(Msg), 'the task could not be prepared: ~w', [Why]) ),
                    Prep = prep_error(Id, Obj, Repo, DryJ, Msg) ))
        ->  true
        ;   Prep = prep_error(Id, Obj, Repo, DryJ, 'the task could not be prepared')
        )
    ;   Prep = prep_error(task, '', '', @(false), 'task must be a JSON object')
    ).

%% The words of an error; one that carries a whole text is cut.
rt_why(rt_error(Msg), Msg) :- !.
rt_why(error(io_error(delete, _), Msg), Msg) :- atom(Msg), !.
rt_why(E, Msg) :-
    format(atom(Msg0), '~q', [E]),
    ( sub_atom(Msg0, 0, 600, _, Msg1) -> atom_concat(Msg1, ' ...', Msg) ; Msg = Msg0 ).

%% A dry run, unless an option or the spec says an explicit false.
rt_request_dry_run(Spec, Options, DryRun) :-
    wp_opt(Options, dry_run, none, DryOpt),
    (   DryOpt \== none
    ->  rt_spec_bool(json([dry_run-DryOpt]), dry_run, true, DryRun)
    ;   rt_spec_guard(Spec, dry_run, patch_only, true, DryRun)
    ).

%% rt_build/7 reads and checks everything first and writes nothing: a task
%% that is refused leaves each file as it was. It writes from
%% rt_take_out_dir/2 on, which stands after the last check.
rt_build(Spec, Options, Out, Id, ObjIn, Repo,
         prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
              BundleJson, BundleOpts, GitBefore, Selection, AccInfo,
              RunInfo, RepairTotal)) :-
    rt_request_dry_run(Spec, Options, DryRun),
    rt_need(Repo \== '', 'task requires "repo"'),
    rt_need(exists_directory(Repo), 'repository directory does not exist'),
    (   catch(rt_git_info(Repo, GitBefore), _, fail)
    ->  true
    ;   rt_git_why(Repo, Why),
        format(atom(NoGit), 'repository is not a git repository with a commit: ~w', [Why]),
        throw(rt_error(NoGit))
    ),
    rt_spec_atom(Spec, revision, '', Rev),
    (   Rev == ''
    ->  true
    ;   wp_json_get(GitBefore, head, '', Head),
        ( Head == Rev -> true
        ; sub_atom(Head, 0, _, _, Rev) -> true
        ; throw(rt_error('repository revision does not match'))
        )
    ),
    (   DryRun == true
    ->  rt_need(wp_json_get(GitBefore, dirty, @(false), @(false)),
                'dry_run requires a clean repository working tree'),
        wp_json_get(GitBefore, root, '', Root),
        rt_is_root(Repo, Root)
    ;   true
    ),
    rt_spec_atom(Spec, select, '', Sel0),
    rt_spec_atom(Spec, notdone_select, '', Sel1),
    ( Sel0 == '' -> SelQ = Sel1 ; SelQ = Sel0 ),
    rt_spec_atom(Spec, select_id, '', SelId),
    wp_json_get(Spec, select_index, 0, SelIdx),
    (   SelQ == '', SelId == '', SelIdx =:= 0
    ->  Selection = @(null)
    ;   rt_spec_atom(Spec, notdone_file, 'NOTDONE.md', NDF0),
        rt_resolve_under(Repo, NDF0, NDFile),
        ndr_read_file(NDFile, _, BoardRead, _, BoardError),
        (   BoardRead == true -> true
        ;   format(atom(NoBoard), '~w: ~w', [BoardError, NDFile]), throw(rt_error(NoBoard))
        ),
        rt_need(rt_select_notdone_selector(NDFile, sel(SelQ, SelId, SelIdx),
                                           Selection),
                'NOTDONE selection was not found')
    ),
    rt_effective_objective(ObjIn, Selection, Obj),
    rt_need(Obj \== '', 'task requires "objective" or a prompt'),
    rt_spec_atom(Spec, test_cmd, '', TestCmd),
    rt_need(\+ rt_trim(TestCmd, ''), 'task requires "test_cmd"'),
    rt_spec_atom(Spec, write_dir, '', WD0),
    (   WD0 == ''
    ->  TargetWriteDir = Repo
    ;   rt_resolve_under(Repo, WD0, TargetWriteDir),
        rt_own_tree(Repo, WD0, TargetWriteDir)
    ),
    rt_spec_atom(Spec, commit_message, '', CommitMsg),
    rt_bundle_json(Spec, Selection, BundleJson),
    rt_spec_timeout(Spec, Timeout),
    rt_acceptance_checks(Spec, ExtraChecks0),
    catch(rg_setup(Spec, [target_workspace(TargetWriteDir)|Options], Repo, Id,
                   TestCmd, ExtraChecks0, ExtraChecks1, RegInfo),
          rg_error(RMsg), throw(rt_error(RMsg))),
    rt_context_items(Spec, ContextItems),
    append(ExtraChecks1, ContextItems, ExtraChecks),
    rt_spec_bool(Spec, acceptance_parallel, false, AccPar),
    rt_optional_opts(Spec, Extra),
    rt_spec_guard(Spec, review_gate, review, true, ReviewGate),
    rt_spec_bool(Spec, rollback_on_failure, true, RollbackB),
    Parent = json([kind-'repo-task', artifacts-Out]),
    append([history_parent(Parent)|Options], Extra, Given),
    rt_task_files(BundleJson, Given, TargetFiles),
    rt_check_targets(DryRun, CommitMsg, Repo, TargetWriteDir, TargetFiles),
    rt_check_out_place(DryRun, Out, Repo, TargetWriteDir),
    workflow_manifest_requested(Spec, Options, Manifest),
    rt_run_files(ReviewGate, Manifest, RunFiles),
    rt_out_state(Out, RunFiles, State),
    (   State = others(Others)
    ->  atomic_list_concat(Others, ', ', OthersText),
        format(atom(NotOurs), 'the artifact directory ~w holds files that are not of this tool, and this task would write over them: ~w; name another one', [Out, OthersText]),
        throw(rt_error(NotOurs))
    ;   true
    ),
    %% ---- the task is not refused: it begins
    ( State == new -> true ; wp_keep_backups(Out) ),      % while task.json is still that run's
    rt_take_out_dir(Out, [task_id-Id, objective-Obj, repository-Repo,
                          pass- @(false), error-'the run has not ended']),
    ( State == new -> true ; rt_forget_last_run(Out) ),
    rt_setup_run_workspace(DryRun, Repo, Out, TargetWriteDir,
                           WriteDir, WorkRepo, ApplyDir),
    rt_setup_acceptance(Out, TestCmd, ExtraChecks, AccPar,
                        TestCmdBundle, AccInfo),
    (   ( DryRun == true ; ReviewGate == true )
    ->  Deferred = [commit_message('')]
    ;   Deferred = []
    ),
    append([[history_parent(Parent)|Options],
            [out(Out), write_dir(WriteDir), test_cmd(TestCmdBundle),
             test_timeout(Timeout), name(Id)], Deferred,
            [rollback_on_failure(RollbackB)], Extra], BundleOpts),
    wp_bool_json(DryRun, DryJ),
    wp_bool_json(ReviewGate, ReviewGateJ),
    wp_bool_json(RollbackB, RollbackBJ),
    RunInfo = json([dry_run-DryJ, work_repo-WorkRepo,
                    target_workspace-TargetWriteDir,
                    workspace-WriteDir, patch_apply_dir-ApplyDir,
                    review_gate-ReviewGateJ,
                    rollback_on_failure-RollbackBJ,
                    regression-RegInfo]),
    wp_json_get(Spec, test_repairs, 0, RepairTotal).

%% The artifacts do not lie among the files that they speak of: not in the
%% workspace itself, and for a dry run, which leaves the repository as it is,
%% not in the repository, or where git ignores them.
rt_check_out_place(DryRun, Out, Repo, TargetWriteDir) :-
    rt_canonical_path(Out, Real),
    (   Real == TargetWriteDir
    ->  throw(rt_error('the artifact directory is the workspace: name another one'))
    ;   DryRun == true, rt_out_in_repo(Out, Repo)
    ->  throw(rt_error('a dry run leaves the repository as it is: name an artifact directory outside of it, or one that git ignores'))
    ;   true
    ).

%% rt_task_files(+BundleJson, +BundleOpts, -Files): what the bundle will
%% write, relative to the workspace, the default names among them.
rt_task_files(BundleJson, BundleOpts, Files) :-
    wp_json_get(BundleJson, tasks, [], Tasks),
    findall(F,
            ( nth1(I, Tasks, Task),
              wp_bundle_task_options(Task, I, BundleOpts, '', _, Name, Opts, TaskError),
              (   TaskError == '' -> true
              ;   format(atom(TaskMsg), 'task ~d: ~w', [I, TaskError]),
                  throw(rt_error(TaskMsg))
              ),
              wp_opt(Opts, targets, [], Targets),
              catch(wp_target_paths(Opts, Paths), wp_bad_paths(M),
                    throw(rt_error(M))),
              member(T, Targets),
              wp_target_file_for(T, Name, Paths, F)
            ),
            Fs),
    sort(Fs, Files).

%% Every target is inside the workspace by where it leads, links followed
%% (rt_resolve_under/3 throws for one that is not), and is named by its own
%% path: git applies no patch and makes no commit through a link. None is in
%% the directory of git itself, where git shows no change. A delivery that
%% commits never takes the user's own uncommitted edit of a target along.
rt_check_targets(DryRun, CommitMsg, Repo, WriteDir, Files) :-
    rt_canonical_path(WriteDir, Base),
    forall(member(F, Files),
           (   rt_resolve_under(WriteDir, F, Real),
               atom_concat(Repo, Rel0, Real), atom_concat(Rel0, '/', Rel1),
               downcase_atom(Rel1, Rel),
               (   sub_atom(Rel, _, _, _, '/.git/')
               ->  format(atom(GitMsg), 'the target ~w is in the directory of git itself: ~w', [F, Real]),
                   throw(rt_error(GitMsg))
               ;   wp_file(Base, F, Real) -> true
               ;   ( wp_file(Base, Own, Real) -> true ; Own = Real ),
                   format(atom(LinkMsg), 'the target ~w goes through a link: name ~w', [F, Own]),
                   throw(rt_error(LinkMsg))
               )
           )),
    (   DryRun == false, CommitMsg \== '', Files \== [], exists_directory(WriteDir)
    ->  (   wp_git_status(WriteDir, Files, '')
        ->  true
        ;   atomic_list_concat(Files, ', ', FL),
            format(atom(Msg),
                   'a target file has uncommitted changes: ~w', [FL]),
            throw(rt_error(Msg))
        )
    ;   true
    ).

%% A submodule, or a repository that lies in this one, has revisions and
%% commits of its own, of which the closure of a task in Repo cannot speak.
rt_own_tree(Repo, Name, Dir) :-
    (   exists_directory(Dir)
    ->  (   wp_git_rev(Dir, '--show-toplevel', Top), wp_git_rev(Repo, '--show-toplevel', Root),
            \+ wp_same_dir(Top, Root)
        ->  format(atom(Msg), 'the write_dir ~w is in a repository of its own: name that one as "repo", ~w', [Name, Top]),
            throw(rt_error(Msg))
        ;   true
        )
    ;   file_directory_name(Dir, Up), rt_own_tree(Repo, Name, Up)
    ).

rt_is_root(Repo, Root) :-
    (   wp_same_dir(Root, Repo) -> true
    ;   format(atom(Msg), 'a dry run clones a whole repository: "repo" must be ~w; a directory of it is the "write_dir" of a task or the "apply_dir" of a patch', [Root]),
        throw(rt_error(Msg))
    ).

rt_setup_run_workspace(false, Repo, _Out, TargetWriteDir,
                       WriteDir, '', ApplyDir) :-
    !,
    WriteDir = TargetWriteDir,
    %% where the patch of this run goes in another clone: from git's own root
    (   catch(( wp_git_rev(Repo, '--show-toplevel', Root0), rt_canonical_path(Root0, Root),
                rt_work_write_dir(Root, Root, TargetWriteDir, _, ApplyDir) ), _, fail)
    ->  true
    ;   ApplyDir = ''
    ),
    wp_ensure_dir(WriteDir).
rt_setup_run_workspace(true, Repo, Out, TargetWriteDir,
                       WriteDir, WorkRepo, ApplyDir) :-
    ( wp_git_rev(Repo, '--show-toplevel', Root) -> rt_is_root(Repo, Root) ; true ),
    wp_file(Out, 'work', WorkBase),
    wp_ensure_dir(WorkBase),
    rt_clone_dir(Repo, WorkBase, WorkRepo),
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(WorkRepo, QWork),
    format(atom(Cmd), 'git clone -q ~w ~w 2>&1', [QRepo, QWork]),
    rt_clone_run(Cmd),
    rt_clone_mark(WorkRepo, Mark),
    ignore(catch(wp_write_atom(Mark, Repo), _, fail)),
    rt_clone_submodules(Repo, WorkRepo),
    ignore(rt_git_run(WorkRepo, 'remote remove origin', 0, _)),
    rt_work_write_dir(Repo, WorkRepo, TargetWriteDir, WriteDir, ApplyDir),
    wp_ensure_dir(WriteDir).

%% The clones that earlier runs made in WorkBase go, and nothing else: each
%% has a mark in its .git directory. The target itself stays, where it is such
%% a clone, and so does a directory of the user: the new clone then has the
%% next free name.
rt_clone_dir(Repo, WorkBase, WorkRepo) :-
    ( catch(directory_files(WorkBase, Names), _, fail) -> true ; Names = [] ),
    forall(( member(N, Names), \+ memberchk(N, ['.', '..']),
             wp_file(WorkBase, N, Old), rt_clone_mark(Old, Mark), exists_file(Mark),
             rt_canonical_path(Old, Real), \+ rt_path_inside(Real, Repo) ),
           rt_rm_rf(Old)),
    wp_file(WorkBase, 'repo', Base),
    (   \+ access_file(Base, exist) -> WorkRepo = Base
    ;   between(1, inf, I), format(atom(WorkRepo), '~w-~d', [Base, I]),
        \+ access_file(WorkRepo, exist)
    ->  true
    ).

rt_clone_mark(Dir, Mark) :- wp_file(Dir, '.git/bugyguard-clone', Mark).

rt_clone_run(Cmd) :-
    catch(proc_run(Cmd, 60000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  true
    ;   wp_tail_codes(Codes, 600, Tail), atom_codes(Log0, Tail), rt_trim(Log0, Log1),
        ( Exit == 124 -> atom_concat('it takes more than 60 seconds ', Log1, Log) ; Log = Log1 ),
        format(atom(Msg), 'dry_run clone failed: ~w', [Log]),
        throw(rt_error(Msg))
    ).

%% `git clone' leaves the directory of a submodule empty: each one that the
%% target has checked out, nested ones too, is cloned at its commit.
rt_clone_submodules(Repo, WorkRepo) :-
    wp_file(Repo, '.gitmodules', Modules),
    (   exists_file(Modules)
    ->  rt_abs_path(WorkRepo, Work),
        codegen_shell_quote(Repo, QRepo),
        codegen_shell_quote(Work, QWork),
        format(atom(Cmd),
               'cd ~w && W=~w && export W && git submodule foreach -q --recursive ''git -c protocol.file.allow=always clone -q . "$W/$displaypath" && git -C "$W/$displaypath" checkout -q --detach "$sha1"'' 2>&1',
               [QRepo, QWork]),
        rt_clone_run(Cmd)
    ;   true
    ).

rt_work_write_dir(Repo, WorkRepo, TargetWriteDir, WriteDir, ApplyDir) :-
    (   TargetWriteDir == Repo
    ->  WriteDir = WorkRepo, ApplyDir = ''
    ;   atom_concat(Repo, Suffix, TargetWriteDir),
        atom_concat('/', Rel, Suffix),
        Rel \== ''
    ->  ApplyDir = Rel,
        atom_concat(WorkRepo, Suffix, WriteDir)
    ;   throw(rt_error('dry_run requires write_dir inside the repository'))
    ).

rt_rm_rf(Path) :-
    (   ( exists_directory(Path) ; exists_file(Path) )
    ->  codegen_shell_quote(Path, QPath),
        format(atom(Cmd), 'rm -rf ~w', [QPath]),
        catch(proc_run(Cmd, 30000, _, _), _, true)
    ;   true
    ).

rt_need(Goal, Msg) :-
    ( catch(Goal, _, fail) -> true ; throw(rt_error(Msg)) ).

rt_objective(Obj0, Prompt, Spec, Obj) :-
    (   Obj0 \== ''
    ->  Obj = Obj0
    ;   Prompt \== ''
    ->  Obj = Prompt
    ;   wp_json_get(Spec, tasks, [], Tasks),
        is_list(Tasks),
        member(T, Tasks), T = json(_),
        wp_json_get(T, prompt, '', P2),
        rt_atom(P2, Obj),
        Obj \== ''
    ->  true
    ;   Obj = ''
    ).

rt_effective_objective(ObjIn, _Selection, Obj) :-
    ObjIn \== '', !,
    Obj = ObjIn.
rt_effective_objective('', Selection, Obj) :-
    Selection = json(_),
    wp_json_get(Selection, text, '', T0),
    rt_atom(T0, Obj),
    Obj \== ''.
rt_effective_objective('', _, '').

rt_bundle_json(Spec, Selection, BundleJson) :-
    wp_json_get(Spec, tasks, [], Tasks),
    (   Tasks \== []
    ->  BundleJson = json([tasks-Tasks])
    ;   rt_spec_atom(Spec, prompt, '', Prompt),
        Prompt \== ''
    ->  rt_own_task(Spec, Task), BundleJson = json([tasks-[Task]])
    ;   Selection = json(_)
    ->  %% the item without its mark: behind it nobody finds `name(p: T) -> T'
        wp_json_get(Selection, text, '', Text), sub_atom(Text, 1, _, 0, Text1), rt_trim(Text1, Item),
        wp_json_replace(Spec, prompt, Item, Spec1), rt_own_task(Spec1, Task),
        BundleJson = json([tasks-[Task]])
    ;   throw(rt_error('task needs "prompt" or a non-empty "tasks" list'))
    ).

%% The one task of a spec that has the prompt itself: the spec less what is
%% the bundle's.
rt_own_task(json(Ps0), json(Ps)) :-
    findall(K-V, ( member(K-V, Ps0),
                   \+ memberchk(K, [test_cmd, test_timeout, commit_message,
                                    rollback_on_failure, write_dir]) ), Ps).

%% "test_timeout", or "timeout_ms" as the apply and the batch name it.
rt_spec_timeout(Spec, Timeout) :-
    (   member(Key, [test_timeout, timeout_ms]),
        wp_json_get(Spec, Key, @(null), T), T \== @(null)
    ->  rt_check_field('', Key, T), Timeout = T
    ;   Timeout = 120000
    ).

%% ---- the fields of a spec -----------------------------------------------
%%
%% rt_field(Kind, Must, Keys): what a field of the spec, and of a task in
%% "tasks", may be. A value of another kind is refused by the name of its
%% field: read as the default, it would change with no word what the task
%% does. Every field may be null, which is `not given'.

rt_field(text, 'a text',
         [prompt, name, repo, repository, notdone_file, test_cmd, write_dir,
          cache_dir, regression_file]).
rt_field(label, 'a text or a number',
         [id, objective, revision, select, notdone_select, select_id,
          commit_message]).
rt_field(switch, 'true or false',
         [dry_run, patch_only, review_gate, review, rollback_on_failure,
          replace, embed, infer, check_edges, refresh_cache,
          acceptance_parallel, manifest, regressions, regression]).
rt_field(count, 'an integer of 0 or more',
         [repairs, questions, probes, edge_limit, test_repairs, random_cases]).
rt_field(above_0, 'an integer of 1 or more',
         [test_timeout, timeout_ms, select_index]).
rt_field(seconds, 'a number above 0', [infer_seconds]).
rt_field(integer, 'an integer', [random_seed]).
rt_field(method, 'plan or derive', [method]).
rt_field(targets, 'a list of cocolog, python, c, cicilang', [targets]).
rt_field(paths, 'an object that gives files to cocolog, python, c, cicilang',
         [paths]).
rt_field(tasks, 'a list of objects', [tasks]).
rt_field(cache, 'auto, true or false', [cache]).
rt_field(file, 'a file, or false', [history_file]).

rt_field_is(text, V) :- ( atom(V) ; string(V) ), !.
rt_field_is(label, V) :- ( atom(V) ; string(V) ; number(V) ), !.
rt_field_is(switch, V) :- rt_switch(V, _), !.
rt_field_is(count, V) :- integer(V), V >= 0.
rt_field_is(above_0, V) :- integer(V), V > 0.
rt_field_is(seconds, V) :- number(V), V > 0.
rt_field_is(integer, V) :- integer(V).
rt_field_is(method, V) :- rt_atom(V, M), memberchk(M, [plan, derive]).
rt_field_is(targets, V) :- rt_targets_value(V, Ts), same_length(V, Ts).
rt_field_is(paths, json(Ps)) :-
    \+ ( member(T-P, Ps), \+ ( rt_target_atom(T, T), rt_field_is(text, P) ) ).
rt_field_is(tasks, V) :- is_list(V), \+ ( member(T, V), T \= json(_) ).
rt_field_is(cache, V) :- ( V == auto ; rt_switch(V, _) ), !.
rt_field_is(file, V) :- ( rt_field_is(text, V) ; rt_switch(V, _) ), !.

%% The fields of the spec and of its tasks.
rt_check_spec(Spec) :-
    rt_check_object('', Spec),
    wp_json_get(Spec, tasks, [], Tasks),
    forall(nth1(I, Tasks, Task),
           ( format(atom(Where), 'task ~d: ', [I]), rt_check_object(Where, Task) )).

rt_check_object(Where, json(Pairs)) :-
    forall(member(K-V, Pairs), rt_check_field(Where, K, V)).

rt_check_field(Where, K, V) :-
    (   rt_field(Kind, Must, Keys), memberchk(K, Keys), \+ rt_field_is(Kind, V)
    ->  json_codes(V, Cs0), rt_cap_list(Cs0, 80, Cs),
        format(atom(Msg), '~w"~w" must be ~w, not ~s', [Where, K, Must, Cs]),
        throw(rt_error(Msg))
    ;   true
    ).

%% rt_given(+Spec0, -Spec): the spec without its null fields, in it and in its
%% tasks, each switch as true or false, and an "id" or another label that is
%% a number as its text.
rt_given(json(Ps0), json(Ps)) :- !,
    findall(K-V, ( member(K-V0, Ps0), V0 \== @(null), rt_given_value(K, V0, V) ), Ps).
rt_given(Spec, Spec).

rt_given_value(tasks, Ts0, Ts) :- is_list(Ts0), !,
    findall(T, ( member(T0, Ts0), rt_given(T0, T) ), Ts).
rt_given_value(K, V0, V) :-
    rt_field(switch, _, Keys), memberchk(K, Keys), rt_switch(V0, B), !,
    wp_bool_json(B, V).
rt_given_value(K, V0, V) :-
    number(V0), rt_field(label, _, Keys), memberchk(K, Keys), !,
    rt_atom(V0, V).
rt_given_value(_, V, V).

%% One rule for the switches: true or false, and the texts of the two.
rt_switch(V, true) :- memberchk(V, [@(true), true, on, yes]), !.
rt_switch(V, false) :- memberchk(V, [@(false), false, off, no]).

rt_spec_bool(Spec, Key, Default, B) :-
    (   rt_present(Spec, Key, V)
    ->  rt_check_field('', Key, V), rt_switch(V, B)
    ;   B = Default
    ).

%% A guard of the target that has two names, as dry_run and patch_only. It is
%% on where one of them says so, off where one says so and the other does not
%% say the contrary, and with neither it is the default.
rt_spec_guard(Spec, Name1, Name2, Default, B) :-
    rt_spec_bool(Spec, Name1, none, B1),
    rt_spec_bool(Spec, Name2, none, B2),
    (   memberchk(true, [B1, B2]) -> B = true
    ;   memberchk(false, [B1, B2]) -> B = false
    ;   B = Default
    ).

%% The options of the bundle that the spec has a field for; rt_check_spec/1
%% has seen each value.
rt_optional_opts(Spec, Opts) :-
    findall(O, rt_optional_one(Spec, O), Opts).

rt_optional_one(Spec, Opt) :-
    (   member(K, [infer, check_edges, replace, embed, rollback_on_failure,
                   refresh_cache]),
        rt_present(Spec, K, V0), rt_switch(V0, V)
    ;   member(K, [repairs, questions, probes, edge_limit, test_repairs,
                   random_cases, random_seed, infer_seconds, paths]),
        rt_present(Spec, K, V)
    ;   member(K, [commit_message, method, cache_dir]),
        rt_present(Spec, K, V0), rt_atom(V0, V), V \== ''
    ;   K = targets, rt_present(Spec, K, V0), rt_targets_value(V0, V)
    ;   K = cache, rt_present(Spec, K, V0),
        ( rt_switch(V0, false) -> V = off ; V = auto )
    ;   K = history_file, rt_present(Spec, K, V0), rt_field_is(file, V0),
        (   rt_switch(V0, B) -> ( B == false -> V = off ; V = auto )
        ;   rt_atom(V0, V), V \== ''
        )
    ),
    Opt =.. [K, V].

rt_present(Spec, Key, Value) :-
    Spec = json(Pairs),
    memberchk(Key-Value, Pairs).

rt_targets_value(V, Ts) :-
    is_list(V),
    findall(T, ( member(X, V), rt_target_atom(X, T) ), Ts),
    Ts \== [].

rt_target_atom(X, T) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; fail ),
    downcase_atom(A, T),
    memberchk(T, [cocolog, python, c, cicilang]).

rt_bool(V, B) :-
    ( memberchk(V, [@(true), true, on, yes]) -> B = true ; B = false ).

%% The text of a field, a number's too: an id is often one in JSON.
rt_spec_atom(Spec, Key, Default, A) :-
    wp_json_get(Spec, Key, Default, V),
    ( rt_atom(V, A0) -> A = A0 ; A = Default ).

rt_atom(X, A) :-
    ( atom(X) -> A = X ; string(X) -> atom_string(A, X) ; number(X) -> format(atom(A), '~w', [X]) ; fail ).

rt_abs_path(Path, Abs) :-
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Abs = Path
    ;   working_directory(Cwd, Cwd),
        (   Cwd == '/'
        ->  atom_concat('/', Path, Abs)
        ;   atom_concat(Cwd, '/', C1), atom_concat(C1, Path, Abs)
        )
    ).

rt_resolve_under(Base, Path, Abs) :-
    atom(Path), Path \== '',
    (   sub_atom(Path, 0, 1, _, '/')
    ->  Candidate = Path
    ;   atom_concat(Base, '/', B1), atom_concat(B1, Path, Candidate)
    ),
    rt_canonical_path(Base, CanonBase),
    rt_canonical_path(Candidate, Canon),
    rt_path_inside(CanonBase, Canon),
    !,
    Abs = Canon.
rt_resolve_under(_Base, Path, _Abs) :-
    format(atom(Msg), 'path escapes repository: ~w', [Path]),
    throw(rt_error(Msg)).

rt_canonical_path(Path, Canon) :-
    rt_abs_path(Path, Abs),
    (   wp_real_path(Abs, Canon)
    ->  true
    ;   format(atom(Msg), 'the path cannot be resolved: ~w', [Path]),
        throw(rt_error(Msg))
    ).

rt_path_inside(Base, Base) :- !.
rt_path_inside(Base, Path) :-
    atom_concat(Base, '/', Prefix),
    sub_atom(Path, 0, _, _, Prefix).

%% ---- acceptance checks -------------------------------------------------

%% Optional context_checks are adversarial boundary probes (changed data,
%% captured output, limits, nesting, lazy imports, large arguments, ...).
%% They run inside the same acceptance bundle as repository tests so failures
%% block success/commit and are visible to the repair loop, and are also
%% reported separately in context.json.
rt_context_items(Spec, Items) :-
    wp_json_get(Spec, context_checks, [], Raw),
    (   is_list(Raw)
    ->  true
    ;   throw(rt_error('context_checks must be a list'))
    ),
    findall(item(FullName, Cmd, Expect),
            ( member(X, Raw),
              rt_acceptance_item(X, item(Name, Cmd, Expect)),
              format(atom(FullName), 'context_~w', [Name])
            ), Items).

rt_build_context(Out, AcceptanceJson, ContextJson) :-
    wp_json_get(AcceptanceJson, checks, [], Checks),
    findall(Row,
            ( member(C, Checks), C = json(_),
              wp_json_get(C, name, '', N0), rt_atom(N0, N),
              atom_concat('context_', Short, N),
              wp_json_get(C, command, '', Cmd0), rt_atom(Cmd0, Cmd),
              wp_json_get(C, expect_exit, 0, Expect),
              wp_json_get(C, exit, 0, Exit),
              wp_json_get(C, pass, @(false), PassJ),
              wp_json_get(C, log, '', Log0), rt_atom(Log0, Log),
              wp_json_get(C, log_tail, '', Tail0), rt_atom(Tail0, Tail),
              Row = json([name-Short, command-Cmd, expect_exit-Expect,
                          exit-Exit, pass-PassJ, log-Log, log_tail-Tail])
            ), Rows),
    length(Rows, N),
    findall(1, ( member(R, Rows), wp_json_get(R, pass, @(false), @(true)) ), OkL),
    length(OkL, Passed),
    Failed is N - Passed,
    (   N > 0, Failed =:= 0 -> CtxPassJ = @(true)
    ;   CtxPassJ = @(false)
    ),
    ( N > 0 -> CtxConfJ = @(true) ; CtxConfJ = @(false) ),
    ContextJson = json([configured-CtxConfJ, checks-Rows,
                        count-N, passed-Passed, failed-Failed,
                        pass-CtxPassJ]),
    rt_put_json(Out, 'context.json', ContextJson).

rt_acceptance_checks(Spec, Items) :-
    (   rt_present(Spec, acceptance, V), V \== @(null)     % the apply and the batch ask it too
    ->  (   is_list(V)
        ->  findall(Item, ( member(X, V), rt_acceptance_item(X, Item) ), Items)
        ;   throw(rt_error('acceptance must be a list'))
        )
    ;   Items = []
    ).

rt_acceptance_item(X, item(Name, Cmd, Expect)) :-
    (   atom(X) -> Cmd = X, Name = check, Expect = 0
    ;   string(X) -> atom_string(Cmd, X), Name = check, Expect = 0
    ;   X = json(_) ->
        wp_json_get(X, cmd, '', C0),
        ( C0 == '' -> wp_json_get(X, command, '', C1) ; C1 = C0 ),
        (   ( atom(C1) ; string(C1) ), rt_atom(C1, Cmd)
        ->  true
        ;   throw(rt_error('acceptance "cmd" must be a command string'))
        ),
        wp_json_get(X, name, 'check', N0),
        ( rt_atom(N0, Name0), Name0 \== '' -> Name = Name0 ; Name = check ),
        wp_json_get(X, expect_exit, 0, E0),
        (   rt_exit_code(E0, Expect)
        ->  true
        ;   throw(rt_error('acceptance "expect_exit" must be an integer from 0 to 255'))
        )
    ;   throw(rt_error('acceptance item must be a command string or {"cmd":...}'))
    ),
    ( rt_trim(Cmd, '') -> throw(rt_error('acceptance command must not be empty')) ; true ).

rt_exit_code(E0, E) :-
    (   integer(E0) -> E = E0
    ;   ( atom(E0) ; string(E0) ), rt_atom(E0, A),
        catch(atom_number(A, E), _, fail), integer(E)
    ),
    E >= 0, E =< 255.

rt_setup_acceptance(Out, BaseCmd, Extra, TestCmdBundle, AccInfo) :-
    rt_setup_acceptance(Out, BaseCmd, Extra, false, TestCmdBundle, AccInfo).

rt_setup_acceptance(_Out, BaseCmd, [], _Par, BaseCmd, acceptance_bundle) :- !.
rt_setup_acceptance(Out, BaseCmd, Extra, Par, TestCmdBundle,
                    acceptance_script(Checks)) :-
    rt_abs_path(Out, AbsOut),
    wp_ensure_dir(AbsOut),
    atom_concat(AbsOut, '/acceptance', AccDir),
    wp_ensure_dir(AccDir),
    atom_concat(AccDir, '/run.sh', ScriptPath),
    %% `( )' would be a syntax error, at which sh stops the whole script
    ( BaseCmd == '' -> Items = Extra ; Items = [item(test_cmd, BaseCmd, 0)|Extra] ),
    ( Par == true ->
        rt_number_checks_parallel(Items, 1, AccDir, Checks, Launch, After),
        atomic_list_concat(Launch, '', LaunchBody),
        atomic_list_concat(After, '', AfterBody),
        format(atom(ScriptText), '#!/bin/sh~nstatus=0~n~wwait~n~wexit $status~n',
               [LaunchBody, AfterBody])
    ; rt_number_checks(Items, 1, AccDir, Checks, Snips),
      atomic_list_concat(Snips, '', Body),
      format(atom(ScriptText), '#!/bin/sh~nstatus=0~n~wexit $status~n', [Body])
    ),
    atom_codes(ScriptText, ScriptCodes),
    write_file_from_codes(ScriptPath, ScriptCodes),
    codegen_shell_quote(ScriptPath, QScript),
    format(atom(TestCmdBundle), 'sh ~w', [QScript]).


rt_number_checks_parallel([], _, _, [], [], []).
rt_number_checks_parallel([item(Name, Cmd, Expect)|Rest], I, AccDir,
                          [check(I, Name, Cmd, Expect, Log, Rc)|Checks],
                          [Launch|LaunchRest], [After|AfterRest]) :-
    format(atom(Log), '~w/check-~d.log', [AccDir, I]),
    format(atom(Rc), '~w/check-~d.rc', [AccDir, I]),
    codegen_shell_quote(Log, QLog),
    codegen_shell_quote(Rc, QRc),
    codegen_shell_quote(Cmd, QCmd),
    format(atom(Launch),
           '( sh -c ~w > ~w 2>&1; echo $? > ~w ) &~n',
           [QCmd, QLog, QRc]),
    format(atom(After),
           'rc=$(cat ~w 2>/dev/null || echo 127); if [ "$rc" -ne ~w ]; then status=1; fi~n',
           [QRc, Expect]),
    I1 is I + 1,
    rt_number_checks_parallel(Rest, I1, AccDir, Checks, LaunchRest, AfterRest).

rt_number_checks([], _, _, [], []).
rt_number_checks([item(Name, Cmd, Expect)|Rest], I, AccDir,
                 [check(I, Name, Cmd, Expect, Log, Rc)|Checks],
                 [Snip|Snips]) :-
    format(atom(Log), '~w/check-~d.log', [AccDir, I]),
    format(atom(Rc), '~w/check-~d.rc', [AccDir, I]),
    codegen_shell_quote(Log, QLog),
    codegen_shell_quote(Rc, QRc),
    codegen_shell_quote(Cmd, QCmd),
    format(atom(Snip),
           'sh -c ~w > ~w 2>&1~nrc=$?~necho "$rc" > ~w~nif [ "$rc" -ne ~w ]; then status=1; fi~n',
           [QCmd, QLog, QRc, Expect]),
    I1 is I + 1,
    rt_number_checks(Rest, I1, AccDir, Checks, Snips).

rt_build_acceptance(_Out, acceptance_bundle, BQ, AcceptanceJson) :- !,
    wp_json_get(BQ, test, json([]), Test),
    wp_json_get(Test, command, '', Cmd),
    wp_json_get(Test, exit, not_run, Exit),
    wp_json_get(Test, pass, @(false), PassJ),
    wp_json_get(Test, log, '', Log),
    wp_json_get(Test, log_chars, 0, Chars),
    wp_json_get(Test, log_tail, '', Tail),
    Check = json([index-1, name-test_cmd, command-Cmd,
                  expect_exit-0, exit-Exit, pass-PassJ,
                  log-Log, log_chars-Chars, log_tail-Tail]),
    (   PassJ == @(true)
    ->  Passed = 1, Failed = 0, AllPass = @(true)
    ;   Passed = 0, Failed = 1, AllPass = @(false)
    ),
    AcceptanceJson = json([configured- @(false), checks-[Check],
                           count-1, passed-Passed, failed-Failed,
                           pass-AllPass]).
rt_build_acceptance(_Out, acceptance_script(Checks), _BQ, AcceptanceJson) :-
    findall(CJ,
            ( member(check(I, Name, Cmd, Expect, Log, Rc), Checks),
              rt_read_int(Rc, Exit),
              rt_read_tail(Log, Tail, Chars),
              ( Exit == Expect -> PassJ = @(true) ; PassJ = @(false) ),
              CJ = json([index-I, name-Name, command-Cmd,
                         expect_exit-Expect, exit-Exit, pass-PassJ,
                         log-Log, log_chars-Chars, log_tail-Tail])
            ),
            CheckJs),
    length(CheckJs, N),
    findall(1, ( member(CJ, CheckJs), wp_json_get(CJ, pass, @(false), @(true)) ), PassedL),
    length(PassedL, Passed),
    Failed is N - Passed,
    ( Failed =:= 0, N > 0 -> AllPass = @(true) ; AllPass = @(false) ),
    AcceptanceJson = json([configured- @(true), checks-CheckJs,
                           count-N, passed-Passed, failed-Failed,
                           pass-AllPass]).

rt_read_int(File, N) :-
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                rt_trim(A, T), atom_number(T, N0), integer(N0) ), _, fail)
    ->  N = N0
    ;   N = not_run
    ).

rt_read_tail(File, Tail, Chars) :-
    (   catch(wp_file_end(File, 600, Chars, TailCodes), _, fail)
    ->  atom_codes(Tail, TailCodes)
    ;   Chars = 0, Tail = ''
    ).

%% ---- repository discovery ----------------------------------------------

rt_discover(Repo, WriteDir, Spec, BundleJson, DiscoveryJson) :-
    rt_need(rt_git_names(Repo, 'ls-files -z', Tracked),
            'repository discovery git ls-files failed'),
    length(Tracked, TrackedCount),
    rt_discover_languages(Tracked, Languages),
    rt_discover_symbols(BundleJson, Spec, Symbols),
    rt_discover_targets(Repo, Spec, BundleJson, WriteDir, TargetRows),
    rt_discover_symbol_intel(Repo, Symbols,
                             DefRows, RefRows, RefCounts, TestRefFiles, Notes),
    rt_discover_imports(Repo, Tracked, Imports),
    rt_discover_related(Repo, Tracked, Symbols, Related0),
    findall(F, ( member(F, Tracked), rt_is_test_file(F) ), TestFilesA),
    append(TestFilesA, TestRefFiles, TestFilesB),
    sort(TestFilesB, TestFiles0),
    rt_cap_list(TestFiles0, 60, TestFiles),
    rt_discover_impact(Tracked, TargetRows, Related0, RefRows, Imports,
                       ImpactRows),
    rt_discover_manifests(Tracked, Manifests),
    rt_semantic_intel(Repo, Tracked, Spec, Symbols, SemanticJson,
                      SemAnalysis, SemConf, SemComp, SemLimits,
                      AnalysisKind, SemDefs, SemCalls, SemTests,
                      SemImpact),
    append(SemLimits, Notes, Limits),
    DiscoveryJson = json([pass- @(true), tracked_count-TrackedCount,
                          analysis-AnalysisKind,
                          semantic_analysis-SemAnalysis,
                          confidence-SemConf,
                          completeness-SemComp,
                          limitations-Limits,
                          languages-Languages,
                          symbols-Symbols,
                          symbol_definitions-DefRows,
                          semantic_definitions-SemDefs,
                          references-RefRows,
                          reference_counts-RefCounts,
                          imports-Imports,
                          call_edges-SemCalls,
                          test_to_code-SemTests,
                          semantic_impact-SemImpact,
                          impacted_files-ImpactRows,
                          target_files-TargetRows,
                          related_files-Related0,
                          test_files-TestFiles,
                          manifests-Manifests,
                          semantic-SemanticJson]).

%% Cocolog-native repository analyzer (repo_intel.pl), with lexical fallback
%% reported honestly by confidence/completeness. An analyzer failure aborts
%% discovery instead of continuing with empty data.
rt_semantic_intel(Repo, Tracked, _Spec, Symbols, SemanticJson,
                  SemAnalysis, SemConf, SemComp, SemLimits,
                  AnalysisKind, SemDefs, SemCalls, SemTests,
                  SemImpact) :-
    (   catch(repository_intel_analyze(Repo, Tracked, Symbols,
                                       SemanticJson), E,
              ( format(atom(Msg),
                       'semantic repository analyzer failed: ~q', [E]),
                throw(rt_error(Msg)) ))
    ->  true
    ;   throw(rt_error('semantic repository analyzer failed'))
    ),
    SemanticJson = json(_),
    wp_json_get(SemanticJson, pass, @(false), @(true)),
    wp_json_get(SemanticJson, analysis, lexical_only, SemAnalysis0),
    rt_atom(SemAnalysis0, SemAnalysis),
    wp_json_get(SemanticJson, confidence, 0.0, SemConf0),
    ( number(SemConf0) -> SemConf = SemConf0 ; SemConf = 0.0 ),
    wp_json_get(SemanticJson, completeness, json([]), SemComp),
    wp_json_get(SemanticJson, limitations, [], SemLimitsL),
    rt_atom_list(SemLimitsL, SemLimits),
    ( SemAnalysis == cocolog_clause_graph
    -> AnalysisKind = cocolog_clause_graph_plus_lexical
    ; AnalysisKind = lexical_symbol_import_graph
    ),
    wp_json_get(SemanticJson, definitions, [], SemDefs0),
    findall(json([symbol-N, qualname-Q, kind-K, file-F, line-L,
                  end_line-E, signature-Sig]),
            ( member(D, SemDefs0), D = json(_),
              wp_json_get(D, symbol, '', N),
              wp_json_get(D, qualname, '', Q),
              wp_json_get(D, kind, '', K),
              wp_json_get(D, file, '', F),
              wp_json_get(D, line, 0, L),
              wp_json_get(D, end_line, 0, E),
              wp_json_get(D, signature, '', Sig)
            ),
            SemDefs),
    wp_json_get(SemanticJson, call_edges, [], SemCalls),
    wp_json_get(SemanticJson, test_to_code, [], SemTests),
    wp_json_get(SemanticJson, impact, [], SemImpact).

rt_atom_list([], []).
rt_atom_list([X|Xs], [A|As]) :- rt_atom(X, A), rt_atom_list(Xs, As).

rt_discover_symbols(BundleJson, Spec, Symbols) :-
    wp_json_get(BundleJson, tasks, [], Tasks),
    findall(N,
            ( member(T, Tasks), T = json(_),
              (   wp_json_get(T, name, '', N0), rt_atom(N0, N), N \== ''
              ;   wp_json_get(T, prompt, '', P0), rt_atom(P0, P),
                  catch(dv_task_signature(P, sig(N, _, _)), _, fail),
                  N \== ''
              )
            ),
            Syms0),
    (   Syms0 == []
    ->  wp_json_get(Spec, name, '', N1), rt_atom(N1, N2),
        ( N2 == '' -> Symbols = [] ; Symbols = [N2] )
    ;   sort(Syms0, Symbols)
    ).

%% The files that the tasks will write, default names too, each by its name in
%% the repository, as git has those that it tracks.
rt_discover_targets(Repo, Spec, BundleJson, WriteDir, Rows) :-
    (   wp_json_get(BundleJson, tasks, [], []) -> rt_spec_paths(Spec, Files)
    ;   rt_optional_opts(Spec, Opts), rt_task_files(BundleJson, Opts, Files)
    ),
    rt_canonical_path(Repo, Root), atom_concat(Root, '/', Prefix),
    findall(json([path-Path, exists-Exists]),
            ( member(F, Files),
              catch(rt_resolve_under(WriteDir, F, Full), _, fail),
              atom_concat(Prefix, Path, Full),
              ( exists_file(Full) -> Exists = @(true) ; Exists = @(false) )
            ),
            Rows).

rt_spec_paths(Spec, Paths) :-
    (   rt_present(Spec, paths, json(Pairs))
    ->  findall(P, ( member(_-V, Pairs), rt_atom(V, P), P \== '' ), Paths)
    ;   Paths = []
    ).

rt_discover_related(Repo, Tracked, Symbols, Related) :-
    findall(F,
            ( member(S, Symbols),
              (   rt_git_grep(Repo, S, Files) -> true ; Files = [] ),
              member(F, Files)
            ),
            Hits),
    findall(F,
            ( member(F, Tracked),
              member(S, Symbols),
              downcase_atom(F, LF), downcase_atom(S, LS),
              sub_atom(LF, _, _, _, LS)
            ),
            NameHits),
    append(Hits, NameHits, All),
    sort(All, Related0),
    rt_cap_list(Related0, 60, Related).

rt_git_grep(Repo, Symbol, Files) :-
    codegen_shell_quote(Symbol, QSym),
    format(atom(Args), 'grep -l -z -F -e ~w', [QSym]),
    ( rt_git_names(Repo, Args, Files0) -> Files = Files0 ; Files = [] ).

%% A test by its name: a word of the path is `test' or `spec' or one that is
%% made of it (tests/a.py, test_core.py, core.spec.js, test2.c, testsuite/a.c),
%% or a name has it with a capital (CoreTest.java). Nothing in `latest.py' or
%% `inspect_it.py' is.
rt_is_test_file(File) :-
    split_string(File, "/_-. ", "0123456789", Words),
    member(S, Words), atom_string(W, S), downcase_atom(W, L),
    (   memberchk(L, [test, tests, testing, spec, specs, unittest, unittests, conftest,
                      testcase, testcases, testsuite, testsuites, selftest, selftests])
    ;   member(T, ['Test', 'Tests', 'TestCase', 'TestCases', 'TestSuite', 'Spec', 'Specs']),
        (   atom_concat(_, T, W)
        ;   atom_concat(T, Rest, W), sub_atom(Rest, 0, 1, _, C), char_type(C, upper)
        )
    ), !.

rt_discover_manifests(Tracked, Manifests) :-
    Known = ['requirements.txt', 'pyproject.toml', 'setup.py', 'setup.cfg',
             'package.json', 'Cargo.toml', 'go.mod', 'Makefile',
             'CMakeLists.txt', 'pytest.ini', 'tox.ini'],
    findall(F,
            ( member(F, Tracked),
              (   member(K, Known), ( F == K ; sub_atom(F, _, _, 0, K) )
              ;   sub_atom(F, 0, _, _, '.github/workflows/')
              )
            ),
            Ms0),
    sort(Ms0, Manifests).

rt_cap_list(L, Max, Out) :-
    length(L, N),
    (   N =< Max -> Out = L
    ;   length(Out, Max), append(Out, _, L)
    ).

%% ---- repository intelligence (bounded lexical symbol/import graph) ------

rt_discover_languages(Tracked, Rows) :-
    findall(Lang, ( member(F, Tracked), rt_file_language(F, Lang) ), Ls),
    sort(Ls, Sorted),
    findall(json([language-L, count-N]),
            ( member(L, Sorted),
              findall(1, member(L, Ls), Ones), length(Ones, N)
            ),
            Rows).

rt_file_language(File, Lang) :-
    (   rt_file_ext(File, Ext), rt_language_exts(L, Exts), memberchk(Ext, Exts)
    ->  Lang = L
    ;   Lang = other
    ).

rt_language_exts(py, [py, pyi]).
rt_language_exts(js, [js, jsx, mjs, cjs]).
rt_language_exts(ts, [ts]).
rt_language_exts(go, [go]).
rt_language_exts(c, [c]).
rt_language_exts(cpp, [cc, cpp, hpp, hh, h]).
rt_language_exts(rust, [rs]).
rt_language_exts(java, [java]).
rt_language_exts(ruby, [rb]).
rt_language_exts(shell, [sh, bash]).

rt_file_ext(File, Ext) :-
    atomic_list_concat(Parts, '.', File),
    Parts = [_|_],
    length(Parts, N), N >= 2,
    last(Parts, E0),
    downcase_atom(E0, Ext).

rt_source_file(File) :-
    rt_file_language(File, L),
    L \== other.

rt_discover_symbol_intel(Repo, Symbols, DefRows, RefRows, RefCounts,
                         TestRefFiles, Notes) :-
    findall(S-Defs-Refs-NRefs-Note,
            ( member(S, Symbols),
              rt_symbol_lines(Repo, S, Rows, Note),
              findall(Kind-json([symbol-S, file-F, line-Line, language-Lang,
                                 text-Text]),
                      ( member(row(F, Line, Text), Rows),
                        rt_file_language(F, Lang), Lang \== other,
                        ( rt_is_definition_text(Text, S, Lang) -> Kind = def ; Kind = ref )
                      ),
                      All),
              findall(D, member(def-D, All), Defs0), rt_cap_list(Defs0, 40, Defs),
              findall(R, member(ref-R, All), Refs0), rt_cap_list(Refs0, 120, Refs),
              length(Refs0, NRefs)
            ),
            Intel),
    findall(D, ( member(_-Ds-_-_-_, Intel), member(D, Ds) ), DefsA),
    findall(R, ( member(_-_-Rs-_-_, Intel), member(R, Rs) ), RefsA),
    rt_cap_list(DefsA, 120, DefRows),
    rt_cap_list(RefsA, 240, RefRows),
    findall(json([symbol-S, mentions-N]), member(S-_-_-N-_, Intel), RefCounts),
    findall(Note, ( member(_-_-_-_-Note, Intel), Note \== '' ), Notes),
    findall(F,
            ( member(R, RefsA), wp_json_get(R, file, '', F),
              rt_is_test_file(F)
            ),
            TestRefFiles0),
    sort(TestRefFiles0, TestRefFiles).

rt_symbol_lines(Repo, Symbol, Rows, Note) :-
    rt_git_grep_n(Repo, Symbol, Lines),
    length(Lines, N),
    (   N < 5000 -> Note = ''
    ;   format(atom(Note), 'the first 5000 lines of source that name ~w are read', [Symbol])
    ),
    findall(row(File, Line, Text),
            ( member(LineText, Lines),
              rt_parse_grep_line(LineText, File, Line, Text)
            ),
            Rows).

%% The lines of the source files alone (a data file can hold megabytes of the
%% name), 5000 of them at most and the first 400 bytes of each.
rt_git_grep_n(Repo, Symbol, Lines) :-
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(Symbol, QSym),
    findall(Q, ( rt_language_exts(_, Exts), member(E, Exts),
                 format(atom(Q), '\':(icase)*.~w\'', [E]) ), Qs),
    atomic_list_concat(Qs, ' ', Specs),
    format(atom(Cmd), 'git -C ~w -c core.quotePath=false grep -n -F -e ~w -- ~w 2>/dev/null | cut -b1-400 | head -n 5000',
           [QRepo, QSym, Specs]),
    catch(proc_run(Cmd, 30000, Codes0, Exit), _, (Codes0 = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  wp_text_codes(Codes0, Codes), atom_codes(Out0, Codes), rt_lines(Out0, Lines)
    ;   Lines = []
    ).

%% FILE:NUMBER:TEXT, at the first place where a number stands between two
%% colons: a line is walked once, however many colons it has.
rt_parse_grep_line(LineText, File, LineNo, Text) :-
    atom_codes(LineText, Cs),
    append(FileCs, [0':, D|Rest0], Cs), D >= 0'0, D =< 0'9,
    rt_line_digits([D|Rest0], Ds, [0':|TextCs]),
    !,
    number_codes(LineNo, Ds),
    atom_codes(File, FileCs), atom_codes(Text, TextCs).

rt_line_digits([C|Cs], [C|Ds], Rest) :- C >= 0'0, C =< 0'9, !, rt_line_digits(Cs, Ds, Rest).
rt_line_digits(Cs, [], Cs).

rt_is_definition_text(Text0, Symbol, Lang) :-
    rt_trim(Text0, Text),
    rt_definition_patterns(Symbol, Lang, Patterns),
    member(P, Patterns),
    sub_atom(Text, B, _, A, P),
    rt_word_edges(Text, B, A),
    !.

rt_definition_patterns(Symbol, _Lang, Patterns) :-
    findall(P,
            ( member(Kind, ['def ', 'class ', 'function ', 'func ', 'fn ',
                            'type ', 'struct ', 'interface ', 'const ',
                            'let ', 'var ']),
              format(atom(P), '~w~w', [Kind, Symbol])
            ),
            Patterns).

rt_discover_imports(Repo, Tracked, Imports) :-
    findall(F, ( member(F, Tracked), rt_source_file(F) ), Sources),
    rt_cap_list(Sources, 300, Files),
    findall(Row,
            ( member(F, Files),
              rt_file_language(F, Lang),
              rt_file_import_targets(Repo, F, Lang, Targets),
              member(Target, Targets),
              rt_resolve_import_target(F, Lang, Target, Tracked, Resolved),
              Row = json([file-F, language-Lang, import-Target,
                          resolved-Resolved])
            ),
            Rows0),
    rt_cap_list(Rows0, 400, Imports).

rt_file_import_targets(Repo, File, Lang, Targets) :-
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(File, QFile),
    format(atom(Cmd), 'git -C ~w show HEAD:~w 2>/dev/null', [QRepo, QFile]),
    catch(proc_run(Cmd, 15000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  wp_text_codes(Codes, Codes1),
        atom_codes(Atom, Codes1), rt_lines(Atom, Lines),
        findall(T,
                ( member(Line, Lines),
                  atom_length(Line, N), N =< 400,      % a longer line is minified code
                  rt_import_line_target(Line, Lang, T)
                ),
                Ts0),
        sort(Ts0, Targets)
    ;   Targets = []
    ).

rt_import_line_target(Line0, py, Target) :-
    rt_trim(Line0, Line),
    (   sub_atom(Line, 0, 7, _, 'import ')
    ->  sub_atom(Line, 7, _, 0, Rest),
        atomic_list_concat(Names, ',', Rest), member(Name, Names)
    ;   sub_atom(Line, 0, 5, _, 'from ')
    ->  sub_atom(Line, 5, _, 0, Name)
    ),
    rt_trim(Name, Name1),
    rt_before_char(Name1, 32, Target), Target \== ''.      % `core as c' is core
rt_import_line_target(Line0, js, Target) :- rt_js_import_target(Line0, Target).
rt_import_line_target(Line0, ts, Target) :- rt_js_import_target(Line0, Target).
rt_import_line_target(Line0, c, Target) :- rt_c_include_target(Line0, Target).
rt_import_line_target(Line0, cpp, Target) :- rt_c_include_target(Line0, Target).
rt_import_line_target(Line0, go, Target) :- rt_go_import_target(Line0, Target).
rt_import_line_target(Line0, ruby, Target) :- rt_ruby_require_target(Line0, Target).
rt_import_line_target(Line0, rust, Target) :- rt_rust_use_target(Line0, Target).

rt_js_import_target(Line, Target) :-
    (   rt_quoted_after(Line, ' from ', Target)
    ;   rt_quoted_after(Line, 'require(', Target)
    ;   rt_quoted_after(Line, 'import(', Target)
    ).
rt_c_include_target(Line, Target) :-
    rt_quoted_after(Line, '#include', Target).
rt_go_import_target(Line, Target) :-
    (   rt_trim(Line, L), sub_atom(L, 0, 1, _, '"'),
        rt_quoted_whole(L, Target)
    ;   rt_quoted_after(Line, 'import ', Target)
    ).
rt_ruby_require_target(Line, Target) :-
    rt_quoted_after(Line, 'require ', Target).
rt_rust_use_target(Line, Target) :-
    rt_trim(Line, L),
    sub_atom(L, 0, 4, _, 'use '),
    sub_atom(L, 4, _, 0, R0),
    rt_find_semicolon(R0, T0),
    rt_trim(T0, Target), Target \== ''.

rt_quoted_after(Line, Prefix, Target) :-
    sub_atom(Line, B, _, _, Prefix),
    atom_length(Prefix, PL),
    B2 is B + PL,
    sub_atom(Line, B2, _, 0, Rest),
    rt_quoted_first(Rest, Target).

%% The text in the quotes that Text begins with: a `;', a `)' or a comment may
%% stand after them.
rt_quoted_first(Text0, Target) :-
    rt_trim(Text0, Text),
    atom_codes(Text, [Q|Rest]), memberchk(Q, [39, 34]),
    append(Inside, [Q|_], Rest), !,
    atom_codes(Target, Inside), Target \== ''.

rt_quoted_whole(Text0, Target) :-
    rt_trim(Text0, Text),
    atom_codes(Text, Cs),
    Cs = [Q|Rest], memberchk(Q, [39, 34]),
    reverse(Rest, Rev), Rev = [Q|InsideRev], !,
    reverse(InsideRev, Inside),
    atom_codes(Target, Inside), Target \== ''.

rt_find_semicolon(Text, T) :- rt_before_char(Text, 59, T).

rt_before_char(Text, C, T) :-
    (   sub_atom(Text, B, 1, _, Ch), char_code(Ch, C),
        sub_atom(Text, 0, B, _, T0)
    ->  T = T0
    ;   T = Text
    ).

rt_resolve_import_target(File, Lang, Target, Tracked, Resolved) :-
    (   memberchk(Target, Tracked)
    ->  Resolved = Target
    ;   Lang == py
    ->  rt_python_target_path(Target, Path),
        (   memberchk(Path, Tracked) -> Resolved = Path
        ;   atom_concat('src/', Path, Path2), memberchk(Path2, Tracked) -> Resolved = Path2
        ;   Resolved = ''
        )
    ;   memberchk(Lang, [c, cpp])                      % a header is cpp
    ->  rt_c_target_path(File, Target, Path),
        ( memberchk(Path, Tracked) -> Resolved = Path ; Resolved = '' )
    ;   Resolved = ''
    ).

rt_python_target_path(Target, Path) :-
    atom_string(Target, S),
    split_string(S, '.', '', Parts),
    atomic_list_concat(Parts, '/', Slash),
    atom_string(SlashA, Slash),
    atom_concat(SlashA, '.py', Path).

rt_c_target_path(File, Target, Path) :-
    rt_file_dir(File, Dir),
    ( Dir == '' -> Path = Target ; atom_concat(Dir, '/', D1), atom_concat(D1, Target, Path) ).

rt_file_dir(File, Dir) :-
    findall(B, ( sub_atom(File, B, 1, _, '/') ), Bs),
    ( Bs == [] -> Dir = ''
    ; last(Bs, Last), sub_atom(File, 0, Last, _, Dir)
    ).

rt_discover_impact(Tracked, TargetRows, Related, Refs, Imports, Rows) :-
    findall(Path, ( member(R, TargetRows), wp_json_get(R, path, '', Path) ), Targets),
    findall(json([file-F, reasons-Reasons]),
            ( member(F, Tracked),
              findall(Reason,
                      rt_impact_reason(F, Targets, Related, Refs, Imports, Reason),
                      Reasons0),
              sort(Reasons0, Reasons),
              Reasons \== []
            ),
            Rows0),
    rt_cap_list(Rows0, 80, Rows).

rt_impact_reason(F, Targets, _Related, _Refs, _Imports, target_path) :-
    memberchk(F, Targets).
rt_impact_reason(F, _Targets, Related, _Refs, _Imports, related_reference) :-
    memberchk(F, Related).
rt_impact_reason(F, _Targets, _Related, Refs, _Imports, Reason) :-
    member(R, Refs), wp_json_get(R, file, '', F),
    wp_json_get(R, symbol, '', Sym),
    format(atom(Reason), 'references:~w', [Sym]).
rt_impact_reason(F, Targets, _Related, _Refs, Imports, Reason) :-
    member(I, Imports), wp_json_get(I, file, '', F),
    wp_json_get(I, resolved, '', R2), R2 \== '',
    memberchk(R2, Targets),
    format(atom(Reason), 'imports_changed:~w', [R2]).

%% ---- git evidence ------------------------------------------------------

rt_git_info(Repo, json([root-Root, head-Head, branch-Branch,
                        status-StatusLines, dirty-DirtyJ])) :-
    rt_git_run(Repo, 'rev-parse --show-toplevel', 0, Root),
    Root \== '',
    rt_git_run(Repo, 'rev-parse HEAD', 0, Head),
    Head \== '',
    (   rt_git_run(Repo, 'branch --show-current', 0, Branch0) -> true
    ;   Branch0 = '', Branch = ''
    ),
    ( var(Branch) -> Branch = Branch0 ; true ),
    wp_git_status(Repo, [], Status0),       % ` M f' and `M f' are two things to say
    rt_lines(Status0, StatusLines),
    ( StatusLines == [] -> DirtyJ = @(false) ; DirtyJ = @(true) ).

%% What git answers on stdout: a warning that it prints beside it is no part
%% of a revision or of a name.
rt_git_run(Dir, Args, Expect, OutAtom) :-
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'git -C ~w ~w 2>/dev/null', [QDir, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit0), E,
          ( Codes = [], Exit0 = error(E) )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    Exit =:= Expect,
    atom_codes(Out0, Codes),
    rt_trim(Out0, OutAtom).

%% The names that git lists with -z, each as it is: without -z a name with an
%% accent or a quote comes in quotes. A name that is no UTF-8 has U+FFFD for
%% its odd bytes, as the artifacts are UTF-8.
rt_git_names(Repo, Args, Names) :-
    codegen_shell_quote(Repo, QRepo),
    format(atom(Cmd), 'git -C ~w ~w 2>/dev/null', [QRepo, Args]),
    proc_run(Cmd, 30000, Codes, 0),
    wrv_nul_names(Codes, Names0),
    findall(N, ( member(N0, Names0), atom_codes(N0, Cs0), wp_text_codes(Cs0, Cs),
                 atom_codes(N, Cs) ), Names).

%% Why Repo is none that a task can work in, in git's words.
rt_git_why(Repo, Why) :-
    codegen_shell_quote(Repo, QRepo),
    format(atom(Cmd), 'git -C ~w log -1 --format=%h 2>&1', [QRepo]),
    catch(proc_run(Cmd, 30000, Codes0, Exit), _, ( Codes0 = [], Exit = 127 )),
    wp_text_codes(Codes0, Codes), atom_codes(Out, Codes), rt_lines(Out, Lines),
    (   Exit == 0 -> Why = 'it has no working tree'
    ;   member(Why, Lines), sub_atom(Why, 0, _, _, 'fatal:') -> true
    ;   Lines = [Why|_] -> true
    ;   Why = 'git gives no answer'
    ).

rt_trim(A, T) :-
    (   catch(( atom_string(A, S),
                split_string(S, "", " \t\r\n", [T0]),
                atom_string(T, T0) ), _, fail)
    ->  true
    ;   T = A
    ).

rt_lines(Atom, Lines) :-
    atom_string(Atom, S),
    split_string(S, "\n", "\r", Raw),
    findall(A, ( member(X, Raw), atom_string(A, X), A \== '' ), Lines).

%% ---- NOTDONE selection ------------------------------------------------

rt_select_notdone_selector(File, sel(Query, Id, Idx), Selection) :-
    ndr_select_item(File, sel(Query, Id, Idx), Item),
    wp_json_get(Item, index, 0, Index),
    wp_json_get(Item, id, '', ItemId),
    wp_json_get(Item, line, 0, Line),
    wp_json_get(Item, lines, 0, Count),
    wp_json_get(Item, title, '', Title0), rt_atom(Title0, Title),
    wp_json_get(Item, text, '', Text0), rt_atom(Text0, Text),
    (   Query \== ''
    ->  QueryOut = Query
    ;   Id \== ''
    ->  format(atom(QueryOut), 'id:~w', [Id])
    ;   format(atom(QueryOut), 'index:~w', [Idx])
    ),
    Selection = json([file-File, query-QueryOut, matched- @(true),
                      line-Line, lines-Count, text-Text,
                      id-ItemId, index-Index, title-Title]).
