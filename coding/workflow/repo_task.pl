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

workflow_repo_task_run(Spec, Options, Report) :-
    get_time(TStart),
    rt_out_dir(Options, Out),
    wp_ensure_dir(Out),
    rt_prepare(Spec, Options, Out, Prep),
    (   Prep = prep_error(Id, Obj, Repo, DryJ, Error)
    ->  rt_fail_report(TStart, Out, Id, Obj, Repo, DryJ, Error, ReportIn)
    ;   Prep = prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                   BundleJson, BundleOpts, GitBefore, Selection, AccInfo,
                   RunInfo, RepairTotal),
        wp_json_get(RunInfo, target_workspace, WriteDir, TargetWorkspace),
        rt_discover_checked(Repo, TargetWorkspace, Spec, BundleJson,
                            DiscoveryJson, DiscoveryPass, DiscoveryError),
        wp_write_json_file(Out, 'discovery.json', DiscoveryJson),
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
                               RepairsAcc, RepairsUsed, _Error),
            reverse(RepairsAcc, Attempts),
            RepairsJson = json([requested-RepairTotal, used-RepairsUsed,
                                attempts-Attempts]),
            wp_write_json_file(Out, 'repairs.json', RepairsJson),
            catch(rg_finalize(Out, Repo, Id, GitBefore, AcceptanceJson, RunInfo),
                  _, true),
            rt_git_info(Repo, GitAfter),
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
        )
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    rt_repo_history_append(Options, Report, Out).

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
        wp_json_get(Q, dry_run, @(false), DryJ),
        wp_json_get(Q, test_pass, @(false), TestPass),
        wp_json_get(Q, acceptance_pass, @(false), AccPass),
        wp_json_get(Q, rolled_back, @(false), RolledBack),
        wp_json_get(Q, git_committed, @(false), GitCommitted),
        wp_json_get(Q, git, json([]), GitJ),
        wp_json_get(GitJ, head_after, '', HeadAfter),
        ( GitCommitted == @(true) -> CommitHash = HeadAfter ; CommitHash = '' ),
        wp_json_get(Q, review, @(null), ReviewOut),
        wp_json_get(Q, repairs, json([]), RepJ),
        wp_json_get(RepJ, requested, 0, RepReq),
        wp_json_get(RepJ, used, 0, RepUsed),
        wp_json_get(Q, regressions, json([]), RegJ),
        wp_json_get(RegJ, loaded, 0, RegLoaded),
        wp_json_get(RegJ, added, 0, RegAdded),
        wp_json_get(RegJ, recorded, 0, RegRecorded),
        wp_json_get(Q, error, '', Err),
        Entry = json([ts-Now, tool-bugyguard, kind-'repo-task',
                      version-Version, pass-PassJ, task_id-Id,
                      objective-Obj, dry_run-DryJ, test_pass-TestPass,
                      acceptance_pass-AccPass, rolled_back-RolledBack,
                      git_committed-GitCommitted,
                      commit_hash-CommitHash, review-ReviewOut,
                      repairs_requested-RepReq, repairs_used-RepUsed,
                      regressions_loaded-RegLoaded,
                      regressions_added-RegAdded,
                      regressions_recorded-RegRecorded,
                      tokens-Usage, seconds-TotalSec,
                      artifacts-Out, error-Err]),
        wp_ensure_parent_dir(File),
        json_codes(Entry, Codes),
        append(Codes, [10], Cs),
        catch(append_file_from_codes(File, Cs), _, true)
    ).

rt_run_attempt(Ctx, Out, AttemptNo, Left, AccRev, Used, PriorUsage, Result) :-
    Ctx = rt_ctx(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                 BundleJson, BundleOpts, GitBefore, Selection,
                 AccInfo, RunInfo, DiscoveryJson),
    catch(workflow_bundle_run(BundleJson, BundleOpts, BR), E,
          ( format(atom(Msg), 'bundle raised ~q', [E]),
            BR = wp_report(false,
                           json([pass- @(false), faults-[Msg]]),
                           json([calls-0, prompt_tokens-0,
                                 completion_tokens-0, seconds-0]),
                           bundle, 0, Out) )),
    BR = wp_report(BPass, BQ, BUsage, _BSrc, _BSec, _BOut),
    rt_build_acceptance(Out, AccInfo, BQ, AcceptanceJson),
    wp_write_json_file(Out, 'acceptance.json', AcceptanceJson),
    wp_json_get(AcceptanceJson, pass, @(false), AccPassJ),
    ( BPass == true, AccPassJ == @(true) -> Pass = true ; Pass = false ),
    (   Pass == false, Left > 0,
        catch(rt_repair_plan(BQ, AcceptanceJson, TaskIdx, TaskRow,
                             FailingTest), _, fail)
    ->  rt_repair_attempt(AttemptNo, TaskIdx, TaskRow, FailingTest,
                          Outcome, RepairUsage, RepairJson),
        Acc1 = [RepairJson|AccRev],
        Used1 is Used + 1,
        rt_usage_add(PriorUsage, BUsage, U1),
        rt_usage_add(U1, RepairUsage, UsageSoFar),
        (   Outcome = repaired(ReplyJ, _Faults)
        ->  rt_task_artifacts(BQ, TaskDirs),
            wp_bundle_collect_snapshots(TaskDirs, Snaps),
            wp_rollback_workspace(Snaps, Out, _RollRows, _Rolled),
            rt_update_bundle_sheets(BundleJson, TaskIdx, ReplyJ,
                                    BundleJson2),
            Ctx2 = rt_ctx(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                          BundleJson2, BundleOpts, GitBefore, Selection,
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
                           AccRev, Used, '')
    ).

rt_repair_plan(BQ, AcceptanceJson, TaskIdx, TaskRow, FailingTest) :-
    wp_json_get(BQ, tasks, [], Rows),
    Rows \== [],
    wp_json_get(BQ, task_count, 0, Req),
    wp_json_get(BQ, tasks_completed, 0, Comp),
    Req =:= Comp,
    length(Rows, Comp),
    forall(member(R, Rows),
           wp_json_get(R, pass, @(false), @(true))),
    rt_failing_check(AcceptanceJson, BQ, Cmd, Exit, Log, Tail, Chars),
    FailingTest = json([configured- @(true), pass- @(false),
                        command-Cmd, dir-'', exit-Exit, log-Log,
                        log_chars-Chars, log_tail-Tail, timeout_ms-0]),
    (   Rows = [RowOnly]
    ->  TaskRow = RowOnly,
        wp_json_get(TaskRow, index, 1, TaskIdx)
    ;   format(atom(Search), '~w ~w', [Cmd, Tail]),
        findall(I-R,
                ( nth1(I, Rows, R),
                  rt_task_row_matches(R, Search)
                ),
                Matches),
        Matches = [TaskIdx-TaskRow]
    ).

rt_failing_check(AcceptanceJson, _BQ, Cmd, Exit, Log, Tail, Chars) :-
    wp_json_get(AcceptanceJson, checks, [], Checks),
    member(C, Checks),
    wp_json_get(C, pass, @(false), @(false)),
    !,
    wp_json_get(C, command, '', Cmd0), rt_atom(Cmd0, Cmd),
    wp_json_get(C, exit, 0, Exit),
    wp_json_get(C, log, '', Log0), rt_atom(Log0, Log),
    wp_json_get(C, log_tail, '', Tail0), rt_atom(Tail0, Tail),
    wp_json_get(C, log_chars, 0, Chars).
rt_failing_check(_AcceptanceJson, BQ, Cmd, Exit, Log, Tail, Chars) :-
    wp_json_get(BQ, test, json([]), Test),
    wp_json_get(Test, pass, @(false), @(false)),
    wp_json_get(Test, command, '', Cmd0), rt_atom(Cmd0, Cmd),
    wp_json_get(Test, exit, 0, Exit),
    wp_json_get(Test, log, '', Log0), rt_atom(Log0, Log),
    wp_json_get(Test, log_tail, '', Tail0), rt_atom(Tail0, Tail),
    wp_json_get(Test, log_chars, 0, Chars).

rt_task_row_matches(Row, Search) :-
    wp_json_get(Row, name, '', Name0),
    rt_atom(Name0, Name),
    Name \== '',
    sub_atom(Search, _, _, _, Name).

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
                       reply-ReplyVal, test-FailingTest]).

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
    workflow_review_run(Out, [], RV0),
    RV0 = wp_report(Accepted0, RQ0, _, _, _, _),
    rt_review_summary(RQ0, Accepted0, Summary),
    wp_json_get(RunInfo, dry_run, @(false), DryJ),
    wp_json_get(RunInfo, rollback_on_failure, @(false), RollJ),
    (   Pass0 == true, Accepted0 == true
    ->  rt_gate_commit(DryJ, WriteDir, CommitMsg, BQ, Out,
                       CommitOk, CommitError, BQ1),
        (   CommitOk == true
        ->  FinalPass = true, FinalError = '', BQ2 = BQ1
        ;   FinalPass = false, FinalError = CommitError, BQ2 = BQ
        )
    ;   FinalPass = false,
        wp_json_get(Summary, failed, 0, RQFailed),
        (   Pass0 == true
        ->  format(atom(FinalError),
                   'review gate rejected: ~w failed check(s)', [RQFailed])
        ;   FinalError = ''
        ),
        (   Pass0 == true, RollJ == @(true)
        ->  rt_gate_rollback(Out, BQ, BQ2)
        ;   BQ2 = BQ
        )
    ),
    rt_git_info(Repo, GitAfter),
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                     GitBefore, GitAfter, FinalPass, BQ2, Usage, TotalSec,
                     FinalError, RunInfo, Quality1),
    rt_add_review_closure(Out, Summary, Quality1, Quality2),
    workflow_review_run(Out, [], RVFinal),
    RVFinal = wp_report(FinalAccepted, _, _, _, _, _),
    ( FinalPass == true, FinalAccepted == true -> GatePass = true ; GatePass = false ),
    Report = wp_report(GatePass, Quality2, Usage, repo_task, TotalSec, Out).

rt_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

rt_gate_commit(@(true), _WriteDir, _CommitMsg, BQ, _Out, true, '', BQ) :- !.
rt_gate_commit(_, _WriteDir, '', BQ, _Out, true, '', BQ) :- !.
rt_gate_commit(_, WriteDir, CommitMsg, BQ, Out, Ok, Error, BQOut) :-
    rt_bq_applied_files(BQ, Files),
    (   Files == []
    ->  Ok = true, Error = '', BQOut = BQ
    ;   wp_git_before(WriteDir, WpGB),
        findall(json([file-F, status-written]), member(F, Files), AppliedRows),
        wp_git_finish(WriteDir, WpGB, CommitMsg, true, AppliedRows,
                      GitJson, GitCommitted, GitPass),
        (   GitPass == true
        ->  Ok = true, Error = '',
            wp_bool_json(GitCommitted, GCJ),
            wp_json_replace(BQ, git, GitJson, B1),
            wp_json_replace(B1, git_committed, GCJ, BQOut),
            rt_json_replace_file(Out, 'report.json',
                                 [git-GitJson, git_committed-GCJ]),
            wp_write_json_file(Out, 'git.json', GitJson)
        ;   Ok = false,
            wp_json_get(GitJson, error, '', GErr),
            (   GErr == ''
            ->  Error = 'deferred commit failed'
            ;   format(atom(Error), 'deferred commit failed: ~w', [GErr])
            ),
            BQOut = BQ
        )
    ).

rt_gate_rollback(Out, BQ, BQOut) :-
    rt_task_artifacts(BQ, Dirs),
    wp_bundle_collect_snapshots(Dirs, Snaps),
    wp_rollback_workspace(Snaps, Out, RollbackRows, RolledBack),
    wp_bool_json(RolledBack, RBJ),
    wp_json_replace(BQ, rolled_back, RBJ, B1),
    wp_json_replace(B1, rollback, RollbackRows, BQOut),
    rt_json_replace_file(Out, 'report.json',
                         [rolled_back-RBJ, rollback-RollbackRows]),
    wp_write_json_file(Out, 'rollback.json',
                       json([requested- @(true), rolled_back-RBJ,
                             rows-RollbackRows])).

rt_bq_applied_files(BQ, Files) :-
    wp_json_get(BQ, tasks, [], Rows),
    findall(F,
            ( member(Row, Rows),
              wp_json_get(Row, quality, json([]), Q),
              wp_json_get(Q, applied, [], Applied),
              member(A, Applied),
              wp_json_get(A, file, '', F), F \== ''
            ),
            Fs),
    sort(Fs, Files).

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
        json_codes(J, JCodes),
        append(JCodes, [10], Cs),
        write_file_from_codes(File, Cs)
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
    NoDiscovery = json([tracked_count-0, pass- @(false),
                        analysis-not_run, symbols-[], target_files-[],
                        related_files-[], test_files-[], manifests-[],
                        confidence-0, completeness-json([]), limitations-[]]),
    rt_fail_report_with_discovery(TStart, Out, Id, Obj, Repo, DryJ, Error,
                                  NoDiscovery, Report).

rt_fail_report_with_discovery(TStart, Out, Id, Obj, Repo, DryJ, Error,
                              DiscoveryJson, Report) :-
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    BQ = json([pass- @(false)]),
    GitEmpty = json([root-'', head-'', branch-'', status-[], dirty- @(false)]),
    NoAcceptance = json([configured- @(false), checks-[], count-0,
                         passed-0, failed-0, pass- @(false)]),
    NoRun = json([dry_run-DryJ, work_repo-'', target_workspace-'',
                  workspace-'', patch_apply_dir-'']),
    wp_write_json_file(Out, 'discovery.json', DiscoveryJson),
    wp_write_json_file(Out, 'acceptance.json', NoAcceptance),
    rt_write_closure(Out, Id, Obj, Repo, '', '', '', json([]), @(null),
                     DiscoveryJson, NoAcceptance, GitEmpty, GitEmpty, false,
                     BQ, Zero, TotalSec, Error, NoRun, QualityJson),
    Report = wp_report(false, QualityJson, Zero, repo_task, TotalSec, Out).

rt_build_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                 BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                 GitBefore, GitAfter, Pass, BQ, Usage, RunInfo, TStart, Report) :-
    get_time(TEnd),
    Total0 is TEnd - TStart,
    TotalSec is round(Total0 * 1000) / 1000,
    rt_write_closure(Out, Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
                     BundleJson, Selection, DiscoveryJson, AcceptanceJson,
                     GitBefore, GitAfter, Pass, BQ, Usage, TotalSec, '',
                     RunInfo, QualityJson),
    Report = wp_report(Pass, QualityJson, Usage, repo_task, TotalSec, Out).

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
    rt_context_read(Out, ContextJson, ContextPassJ),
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
    wp_write_json_file(Out, 'charter.json', Charter),
    wp_write_json_file(Out, 'selection.json', Selection),
    rt_closure_artifacts(DryJ, Out, ArtifactsJson),
    TaskJson = json([tool-bugyguard, kind-'repo-task', task_id-Id,
                     objective-Obj, repository-Repo,
                     revision_before-HeadB, revision_after-HeadA,
                     branch_before-BranchB, branch_after-BranchA,
                     status_before-StatusB, status_after-StatusA,
                     dry_run-DryJ, work_repo-WorkRepo,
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
    wp_write_json_file(Out, 'task.json', TaskJson).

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
    rt_patch_json(Out, PatchOut),
    rt_repairs_json(Out, RepairsOut),
    rt_regressions_json(Out, RegOut),
    ( HeadA \== '', HeadB == HeadA, BranchB == BranchA, StatusB == StatusA
    -> TargetUnchanged = true
    ; TargetUnchanged = false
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

rt_patch_json(Out, PatchJson) :-
    wp_file(Out, 'patch.json', PF),
    (   catch(( exists_file(PF), read_file_to_codes(PF, Codes),
                atom_codes(A, Codes), json_parse(A, J),
                J = json(_) ), _, fail)
    ->  PatchJson = J
    ;   wp_bool_json(false, FJ),
        wp_file(Out, 'changes.patch', CF),
        write_file_from_codes(CF, []),
        PatchJson = json([enabled-FJ, path-CF, bytes-0,
                          files-[], skipped-[]]),
        wp_write_json_file(Out, 'patch.json', PatchJson)
    ).

rt_repairs_json(Out, RepairsJson) :-
    wp_file(Out, 'repairs.json', RF),
    (   catch(( exists_file(RF), read_file_to_codes(RF, Codes),
                atom_codes(A, Codes), json_parse(A, J),
                J = json(_) ), _, fail)
    ->  RepairsJson = J
    ;   RepairsJson = json([requested-0, used-0, attempts-[]]),
        wp_write_json_file(Out, 'repairs.json', RepairsJson)
    ).

rt_regressions_json(Out, RegJson) :-
    wp_file(Out, 'regressions.json', RF),
    (   catch(( exists_file(RF), read_file_to_codes(RF, Codes),
                atom_codes(A, Codes), json_parse(A, J),
                J = json(_) ), _, fail)
    ->  RegJson = J
    ;   RegJson = json([enabled- @(false), file-'', loaded-0,
                      added-0, checks-[], recorded-0,
                      recorded_commands-[]]),
        wp_write_json_file(Out, 'regressions.json', RegJson)
    ).

rt_closure_artifacts(DryJ, Out, json(ArtRows)) :-
    Base = [charter-'charter.json',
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
            patch_metadata-'patch.json'],
    ArtRows0 = [repairs-'repairs.json', regressions-'regressions.json'|Base],
    wp_file(Out, 'review.json', ReviewFile),
    (   exists_file(ReviewFile)
    ->  ArtRows1 = [review-'review.json'|ArtRows0]
    ;   ArtRows1 = ArtRows0
    ),
    ( DryJ == @(true) -> ArtRows = [work-'work/'|ArtRows1] ; ArtRows = ArtRows1 ).

%% ---- preparation -------------------------------------------------------

rt_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(T), Ti is round(T),
        format(atom(Out), 'coding/workflow/runs/task-~d', [Ti])
    ;   Out = Out0
    ).

rt_prepare(Spec, Options, Out, Prep) :-
    (   Spec = json(_)
    ->  rt_spec_atom(Spec, id, task, Id),
        rt_spec_atom(Spec, objective, '', Obj0),
        rt_spec_atom(Spec, prompt, '', Prompt),
        rt_spec_atom(Spec, repo, '', R1),
        rt_spec_atom(Spec, repository, '', R2),
        ( R1 == '' -> RepoRaw = R2 ; RepoRaw = R1 ),
        ( RepoRaw == '' -> Repo = '' ; rt_abs_path(RepoRaw, Repo) ),
        rt_objective(Obj0, Prompt, Spec, Obj),
        rt_request_dry_run(Spec, Options, DryRun),
        wp_bool_json(DryRun, DryJ),
        catch(rt_build(Spec, Options, Out, Id, Obj, Repo, DryRun, Prep),
              rt_error(Msg),
              Prep = prep_error(Id, Obj, Repo, DryJ, Msg))
    ;   Prep = prep_error(task, '', '', @(false), 'task must be a JSON object')
    ).

rt_request_dry_run(Spec, Options, DryRun) :-
    rt_spec_bool(Spec, dry_run, true, Dry0),
    rt_spec_bool(Spec, patch_only, Dry0, Dry1),
    wp_opt(Options, dry_run, none, DryOpt),
    ( DryOpt == none -> DryRun = Dry1 ; rt_bool(DryOpt, DryRun) ).

rt_build(Spec, Options, Out, Id, ObjIn, Repo, DryRun,
         prep(Id, Obj, Repo, WriteDir, TestCmd, CommitMsg,
              BundleJson, BundleOpts, GitBefore, Selection, AccInfo,
              RunInfo, RepairTotal)) :-
    rt_need(Repo \== '', 'task requires "repo"'),
    rt_need(exists_directory(Repo), 'repository directory does not exist'),
    rt_need(rt_git_info(Repo, GitBefore),
            'repository is not a git repository'),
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
                'dry_run requires a clean repository working tree')
    ;   true
    ),
    rt_spec_atom(Spec, select, '', Sel0),
    rt_spec_atom(Spec, notdone_select, '', Sel1),
    ( Sel0 == '' -> SelQ = Sel1 ; SelQ = Sel0 ),
    rt_spec_atom(Spec, select_id, '', SelId),
    wp_json_get(Spec, select_index, 0, SelIdxRaw),
    ( integer(SelIdxRaw), SelIdxRaw > 0 -> SelIdx = SelIdxRaw ; SelIdx = 0 ),
    (   SelQ == '', SelId == '', SelIdx =:= 0
    ->  Selection = @(null)
    ;   rt_spec_atom(Spec, notdone_file, 'NOTDONE.md', NDF0),
        rt_resolve_under(Repo, NDF0, NDFile),
        (   SelId \== ''
        ->  rt_need(rt_select_notdone_selector(NDFile,
                                               sel(SelQ, SelId, 0),
                                               Selection),
                    'NOTDONE selection was not found')
        ;   SelIdx > 0
        ->  rt_need(rt_select_notdone_selector(NDFile,
                                               sel(SelQ, '', SelIdx),
                                               Selection),
                    'NOTDONE selection was not found')
        ;   rt_need(rt_select_notdone(NDFile, SelQ, Selection),
                    'NOTDONE selection was not found')
        )
    ),
    rt_effective_objective(ObjIn, Selection, Obj),
    rt_need(Obj \== '', 'task requires "objective" or a prompt'),
    rt_spec_atom(Spec, test_cmd, '', TestCmd),
    rt_need(TestCmd \== '', 'task requires "test_cmd"'),
    rt_spec_atom(Spec, write_dir, '', WD0),
    (   WD0 == ''
    ->  TargetWriteDir = Repo
    ;   rt_resolve_under(Repo, WD0, TargetWriteDir)
    ),
    rt_setup_run_workspace(DryRun, Repo, Out, TargetWriteDir,
                           WriteDir, WorkRepo, ApplyDir),
    rt_spec_atom(Spec, commit_message, '', CommitMsg),
    rt_bundle_json(Spec, Obj, Selection, BundleJson),
    rt_spec_timeout(Spec, Timeout),
    rt_acceptance_checks(Spec, ExtraChecks0),
    catch(rg_setup(Spec, Options, Repo, Id, TestCmd, ExtraChecks0,
                   ExtraChecks1, RegInfo),
          rg_error(RMsg), throw(rt_error(RMsg))),
    rt_context_items(Spec, ContextItems),
    append(ExtraChecks1, ContextItems, ExtraChecks),
    rt_spec_bool(Spec, acceptance_parallel, false, AccPar),
    rt_setup_acceptance(Out, TestCmd, ExtraChecks, AccPar,
                        TestCmdBundle, AccInfo),
    rt_optional_opts(Spec, Extra),
    rt_spec_bool(Spec, review_gate, true, RG0),
    rt_spec_bool(Spec, review, RG0, ReviewGate),
    rt_spec_bool(Spec, rollback_on_failure, true, RollbackB),
    (   ( DryRun == true ; ReviewGate == true )
    ->  Base = [out(Out), write_dir(WriteDir), test_cmd(TestCmdBundle),
                test_timeout(Timeout), name(Id), commit_message(''),
                rollback_on_failure(RollbackB)|Extra]
    ;   Base = [out(Out), write_dir(WriteDir), test_cmd(TestCmdBundle),
              test_timeout(Timeout), name(Id),
              rollback_on_failure(RollbackB)|Extra]
    ),
    append(Options, Base, BundleOpts),
    wp_bool_json(DryRun, DryJ),
    wp_bool_json(ReviewGate, ReviewGateJ),
    wp_bool_json(RollbackB, RollbackBJ),
    RunInfo = json([dry_run-DryJ, work_repo-WorkRepo,
                    target_workspace-TargetWriteDir,
                    workspace-WriteDir, patch_apply_dir-ApplyDir,
                    review_gate-ReviewGateJ,
                    rollback_on_failure-RollbackBJ,
                    regression-RegInfo]),
    wp_json_get(Spec, test_repairs, 0, TR0),
    ( integer(TR0), TR0 > 0 -> RepairTotal = TR0 ; RepairTotal = 0 ).

rt_spec_bool(Spec, Key, Default, B) :-
    ( rt_present(Spec, Key, V) -> rt_bool(V, B) ; B = Default ).

rt_setup_run_workspace(false, _Repo, _Out, TargetWriteDir,
                       WriteDir, '', '') :-
    !,
    WriteDir = TargetWriteDir,
    wp_ensure_dir(WriteDir).
rt_setup_run_workspace(true, Repo, Out, TargetWriteDir,
                       WriteDir, WorkRepo, ApplyDir) :-
    wp_file(Out, 'work', WorkBase),
    wp_ensure_dir(WorkBase),
    wp_file(WorkBase, 'repo', WorkRepo),
    rt_rm_rf(WorkRepo),
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(WorkRepo, QWork),
    format(atom(Cmd), 'git clone -q ~w ~w', [QRepo, QWork]),
    catch(proc_run(Cmd, 60000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  true
    ;   atom_codes(Log0, Codes), rt_trim(Log0, Log),
        format(atom(Msg), 'dry_run clone failed: ~w', [Log]),
        throw(rt_error(Msg))
    ),
    ignore(rt_git_run(WorkRepo, 'remote remove origin', 0, _)),
    rt_work_write_dir(Repo, WorkRepo, TargetWriteDir, WriteDir, ApplyDir),
    wp_ensure_dir(WriteDir).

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

rt_bundle_json(Spec, Obj, Selection, BundleJson) :-
    wp_json_get(Spec, tasks, [], Tasks),
    (   is_list(Tasks), Tasks \== [],
        forall(member(T, Tasks), T = json(_))
    ->  BundleJson = json([tasks-Tasks])
    ;   wp_json_get(Spec, prompt, '', P0),
        rt_atom(P0, Prompt),
        Prompt \== ''
    ->  BundleJson = json([tasks-[Spec]])
    ;   Selection = json(_), Obj \== ''
    ->  wp_json_replace(Spec, prompt, Obj, Spec1),
        BundleJson = json([tasks-[Spec1]])
    ;   throw(rt_error('task needs "prompt" or a non-empty "tasks" list'))
    ).

rt_spec_timeout(Spec, Timeout) :-
    wp_json_get(Spec, test_timeout, 120000, T0),
    ( integer(T0), T0 > 0 -> Timeout = T0 ; Timeout = 120000 ).

%% ---- spec options ------------------------------------------------------

rt_optional_opts(Spec, Opts) :-
    findall(O, rt_optional_one(Spec, O), Opts).

rt_optional_one(Spec, commit_message(A)) :-
    rt_present(Spec, commit_message, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, targets(Ts)) :-
    rt_present(Spec, targets, V), rt_targets_value(V, Ts).
rt_optional_one(Spec, method(M)) :-
    rt_present(Spec, method, V), rt_atom(V, M), memberchk(M, [plan, derive]).
rt_optional_one(Spec, repairs(N)) :-
    rt_present(Spec, repairs, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, questions(N)) :-
    rt_present(Spec, questions, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, probes(N)) :-
    rt_present(Spec, probes, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, edge_limit(N)) :-
    rt_present(Spec, edge_limit, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, test_repairs(N)) :-
    rt_present(Spec, test_repairs, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, random_cases(N)) :-
    rt_present(Spec, random_cases, V), integer(V), V >= 0, N = V.
rt_optional_one(Spec, random_seed(N)) :-
    rt_present(Spec, random_seed, V), integer(V), N = V.
rt_optional_one(Spec, infer_seconds(N)) :-
    rt_present(Spec, infer_seconds, V), number(V), V > 0, N = V.
rt_optional_one(Spec, infer(B)) :-
    rt_present(Spec, infer, V), rt_bool(V, B).
rt_optional_one(Spec, check_edges(B)) :-
    rt_present(Spec, check_edges, V), rt_bool(V, B).
rt_optional_one(Spec, replace(B)) :-
    rt_present(Spec, replace, V), rt_bool(V, B).
rt_optional_one(Spec, embed(B)) :-
    rt_present(Spec, embed, V), rt_bool(V, B).
rt_optional_one(Spec, rollback_on_failure(B)) :-
    rt_present(Spec, rollback_on_failure, V), rt_bool(V, B).
rt_optional_one(Spec, refresh_cache(B)) :-
    rt_present(Spec, refresh_cache, V), rt_bool(V, B).
rt_optional_one(Spec, cache(Mode)) :-
    rt_present(Spec, cache, V),
    (   memberchk(V, [off, false, no, @(false)])
    ->  Mode = off
    ;   Mode = auto
    ).
rt_optional_one(Spec, cache_dir(A)) :-
    rt_present(Spec, cache_dir, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, history_file(A)) :-
    rt_present(Spec, history_file, V), rt_atom(V, A), A \== ''.
rt_optional_one(Spec, paths(V)) :-
    rt_present(Spec, paths, V), V = json(_).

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

rt_spec_atom(Spec, Key, Default, A) :-
    wp_json_get(Spec, Key, Default, V),
    (   atom(V) -> A = V
    ;   string(V) -> atom_string(A, V)
    ;   A = Default
    ).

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
    catch(rt_abs_path(Path, Abs), _, fail),
    codegen_shell_quote(Abs, Q),
    format(atom(Cmd), 'realpath -m -- ~w 2>/dev/null', [Q]),
    catch(proc_run(Cmd, 5000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0, Codes \== []
    ->  atom_codes(A0, Codes), rt_trim(A0, Canon)
    ;   Canon = Abs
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

rt_context_read(Out, ContextJson, PassJ) :-
    wp_file(Out, 'context.json', F),
    (   catch(( read_file_to_codes(F, Codes), atom_codes(A, Codes),
                json_parse(A, J0), J0 = json(_) ), _, fail)
    ->  ContextJson = J0,
        wp_json_get(ContextJson, pass, @(false), PassJ)
    ;   ContextJson = json([configured- @(false), checks-[], count-0,
                           passed-0, failed-0, pass- @(false)]),
        PassJ = @(false)
    ).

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
    wp_write_json_file(Out, 'context.json', ContextJson).

rt_acceptance_checks(Spec, Items) :-
    (   rt_present(Spec, acceptance, V)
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
        rt_atom(C1, Cmd),
        wp_json_get(X, name, 'check', N0),
        ( rt_atom(N0, Name0), Name0 \== '' -> Name = Name0 ; Name = check ),
        wp_json_get(X, expect_exit, 0, E0),
        ( integer(E0) -> Expect = E0 ; Expect = 0 )
    ;   throw(rt_error('acceptance item must be a command string or {"cmd":...}'))
    ),
    ( Cmd == '' -> throw(rt_error('acceptance command must not be empty')) ; true ).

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
    Items = [item(test_cmd, BaseCmd, 0)|Extra],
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
    format(atom(Launch),
           '( ( ~w ) > ~w 2>&1; echo $? > ~w ) &~n',
           [Cmd, QLog, QRc]),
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
    format(atom(Snip),
           '( ~w ) > ~w 2>&1~nrc=$?~necho "$rc" > ~w~nif [ "$rc" -ne ~w ]; then status=1; fi~n',
           [Cmd, QLog, QRc, Expect]),
    I1 is I + 1,
    rt_number_checks(Rest, I1, AccDir, Checks, Snips).

rt_build_acceptance(_Out, acceptance_bundle, BQ, AcceptanceJson) :- !,
    wp_json_get(BQ, test, json([]), Test),
    wp_json_get(Test, command, '', Cmd),
    wp_json_get(Test, exit, 0, Exit),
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
              ( Exit =:= Expect -> PassJ = @(true) ; PassJ = @(false) ),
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
    ;   N = 127
    ).

rt_read_tail(File, Tail, Chars) :-
    (   catch(read_file_to_codes(File, Codes), _, fail)
    ->  length(Codes, Chars),
        wp_tail_codes(Codes, 600, TailCodes),
        atom_codes(Tail, TailCodes)
    ;   Chars = 0, Tail = ''
    ).

%% ---- repository discovery ----------------------------------------------

rt_discover(Repo, WriteDir, Spec, BundleJson, DiscoveryJson) :-
    rt_need(rt_git_run(Repo, 'ls-files', 0, LsOut),
            'repository discovery git ls-files failed'),
    rt_lines(LsOut, Tracked),
    length(Tracked, TrackedCount),
    rt_discover_languages(Tracked, Languages),
    rt_discover_symbols(BundleJson, Spec, Symbols),
    rt_discover_targets(Spec, BundleJson, WriteDir, TargetRows),
    rt_discover_symbol_intel(Repo, Tracked, Symbols,
                             DefRows, RefRows, RefCounts, TestRefFiles),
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
    DiscoveryJson = json([pass- @(true), tracked_count-TrackedCount,
                          analysis-AnalysisKind,
                          semantic_analysis-SemAnalysis,
                          confidence-SemConf,
                          completeness-SemComp,
                          limitations-SemLimits,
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

rt_discover_targets(Spec, BundleJson, WriteDir, Rows) :-
    findall(Path,
            ( rt_spec_paths(Spec, Ps0),
              member(Path, Ps0)
            ),
            Paths0),
    findall(Path,
            ( wp_json_get(BundleJson, tasks, [], Tasks),
              member(T, Tasks), T = json(_),
              rt_spec_paths(T, Ps1),
              member(Path, Ps1)
            ),
            Paths1),
    append(Paths0, Paths1, All),
    sort(All, Paths),
    findall(Row,
            ( member(Path, Paths),
              catch(rt_resolve_under(WriteDir, Path, Full), _, fail),
              ( exists_file(Full) -> Exists = @(true) ; Exists = @(false) ),
              Row = json([path-Path, exists-Exists])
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
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(Symbol, QSym),
    format(atom(Cmd), 'git -C ~w grep -l -F -- ~w 2>/dev/null', [QRepo, QSym]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  atom_codes(Out0, Codes),
        rt_lines(Out0, Files)
    ;   Files = []
    ).

rt_is_test_file(File) :-
    downcase_atom(File, Lower),
    (   sub_atom(Lower, _, _, _, 'test')
    ;   sub_atom(Lower, _, _, _, 'spec')
    ).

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

rt_file_language(File, py) :- rt_file_ext(File, Ext), memberchk(Ext, [py, pyi]), !.
rt_file_language(File, js) :- rt_file_ext(File, Ext), memberchk(Ext, [js, jsx, mjs, cjs]), !.
rt_file_language(File, ts) :- rt_file_ext(File, Ext), Ext == ts, !.
rt_file_language(File, go) :- rt_file_ext(File, Ext), Ext == go, !.
rt_file_language(File, c) :- rt_file_ext(File, Ext), Ext == c, !.
rt_file_language(File, cpp) :- rt_file_ext(File, Ext), memberchk(Ext, [cc, cpp, hpp, hh, h]), !.
rt_file_language(File, rust) :- rt_file_ext(File, Ext), Ext == rs, !.
rt_file_language(File, java) :- rt_file_ext(File, Ext), Ext == java, !.
rt_file_language(File, ruby) :- rt_file_ext(File, Ext), Ext == rb, !.
rt_file_language(File, shell) :- rt_file_ext(File, Ext), memberchk(Ext, [sh, bash]), !.
rt_file_language(_File, other).

rt_file_ext(File, Ext) :-
    atomic_list_concat(Parts, '.', File),
    Parts = [_|_],
    length(Parts, N), N >= 2,
    last(Parts, E0),
    downcase_atom(E0, Ext).

rt_source_file(File) :-
    rt_file_language(File, L),
    L \== other.

rt_discover_symbol_intel(Repo, Tracked, Symbols, DefRows, RefRows, RefCounts,
                         TestRefFiles) :-
    SourceSet = Tracked,
    findall(S-Defs-Refs,
            ( member(S, Symbols),
              rt_symbol_lines(Repo, S, Rows),
              findall(json([symbol-S, file-F, line-Line, language-Lang,
                            text-Text]),
                      ( member(row(F, Line, Text), Rows),
                        memberchk(F, SourceSet),
                        rt_file_language(F, Lang), Lang \== other,
                        rt_is_definition_text(Text, S, Lang)
                      ),
                      Defs0),
              rt_cap_list(Defs0, 40, Defs),
              findall(json([symbol-S, file-F, line-Line, language-Lang,
                            text-Text]),
                      ( member(row(F, Line, Text), Rows),
                        memberchk(F, SourceSet),
                        rt_file_language(F, Lang), Lang \== other,
                        \+ rt_is_definition_text(Text, S, Lang)
                      ),
                      Refs0),
              rt_cap_list(Refs0, 120, Refs)
            ),
            Intel),
    findall(D, ( member(_-Ds-_, Intel), member(D, Ds) ), DefsA),
    findall(R, ( member(_-_-Rs, Intel), member(R, Rs) ), RefsA),
    rt_cap_list(DefsA, 120, DefRows),
    rt_cap_list(RefsA, 240, RefRows),
    findall(json([symbol-S, mentions-N]),
            ( member(S, Symbols),
              rt_count_refs(RefsA, S, N)
            ),
            RefCounts),
    findall(F,
            ( member(R, RefsA), wp_json_get(R, file, '', F),
              rt_is_test_file(F)
            ),
            TestRefFiles0),
    sort(TestRefFiles0, TestRefFiles).

rt_count_refs(Refs, S, N) :-
    findall(1, ( member(R, Refs), wp_json_get(R, symbol, '', S) ), Ones),
    length(Ones, N).

rt_symbol_lines(Repo, Symbol, Rows) :-
    rt_git_grep_n(Repo, Symbol, Lines),
    findall(row(File, Line, Text),
            ( member(LineText, Lines),
              rt_parse_grep_line(LineText, File, Line, Text)
            ),
            Rows).

rt_git_grep_n(Repo, Symbol, Lines) :-
    codegen_shell_quote(Repo, QRepo),
    codegen_shell_quote(Symbol, QSym),
    format(atom(Cmd), 'git -C ~w grep -n -F -- ~w 2>/dev/null', [QRepo, QSym]),
    catch(proc_run(Cmd, 30000, Codes, Exit), _, (Codes = [], Exit = 127)),
    (   integer(Exit), Exit =:= 0
    ->  atom_codes(Out0, Codes), rt_lines(Out0, Lines)
    ;   Lines = []
    ).

rt_parse_grep_line(LineText, File, LineNo, Text) :-
    sub_atom(LineText, B1, 1, _, ':'),
    sub_atom(LineText, 0, B1, _, File),
    B1a is B1 + 1,
    sub_atom(LineText, B1a, _, 0, Rest1),
    sub_atom(Rest1, B2, 1, _, ':'),
    sub_atom(Rest1, 0, B2, _, Num0),
    atom_number(Num0, LineNo), integer(LineNo),
    B2a is B2 + 1,
    sub_atom(Rest1, B2a, _, 0, Text).

rt_is_definition_text(Text0, Symbol, Lang) :-
    rt_trim(Text0, Text),
    rt_definition_patterns(Symbol, Lang, Patterns),
    member(P, Patterns),
    sub_atom(Text, _, _, _, P).

rt_definition_patterns(Symbol, _Lang, Patterns) :-
    format(atom(P1), 'def ~w(', [Symbol]),
    format(atom(P2), 'class ~w', [Symbol]),
    format(atom(P3), 'function ~w', [Symbol]),
    format(atom(P4), 'func ~w', [Symbol]),
    findall(P,
            ( member(Kind, ['fn ', 'type ', 'struct ', 'interface ',
                            'const ', 'let ', 'var ']),
              format(atom(P), '~w~w', [Kind, Symbol])
            ),
            Rest),
    Patterns = [P1, P2, P3, P4|Rest].

rt_discover_imports(Repo, Tracked, Imports) :-
    rt_cap_list(Tracked, 300, Files),
    findall(Row,
            ( member(F, Files),
              rt_source_file(F),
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
    ->  atom_codes(Atom, Codes), rt_lines(Atom, Lines),
        findall(T,
                ( member(Line, Lines),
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
        rt_token_rest(Rest, Rest1),
        rt_python_module(Rest1, Target)
    ;   sub_atom(Line, 0, 5, _, 'from ')
    ->  sub_atom(Line, 5, _, 0, Rest),
        rt_find_space(Rest, Mod0),
        rt_python_module(Mod0, Target)
    ).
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
    rt_quoted_after(Line, '#include "', Target).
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
    rt_quoted_whole(Rest, Target).

rt_quoted_whole(Text0, Target) :-
    rt_trim(Text0, Text),
    atom_codes(Text, Cs),
    Cs = [Q|Rest], memberchk(Q, [39, 34]),
    reverse(Rest, Rev), Rev = [Q|InsideRev], !,
    reverse(InsideRev, Inside),
    atom_codes(Target, Inside), Target \== ''.

rt_python_module(Text, Target) :-
    rt_trim(Text, T0),
    rt_before_any(T0, [',', ' '], T1),
    rt_trim(T1, Target), Target \== ''.

rt_token_rest(Text0, Token) :-
    rt_trim(Text0, Text),
    rt_before_any(Text, [',', ' '], T),
    rt_trim(T, Token).

rt_find_space(Text, T) :- rt_before_char(Text, 32, T).
rt_find_semicolon(Text, T) :- rt_before_char(Text, 59, T).

rt_before_any(Text, Delims, T) :-
    (   member(D, Delims), atom_codes(D, [C]),
        rt_before_char(Text, C, T0)
    ->  T = T0
    ;   T = Text
    ).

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
    ;   Lang == c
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
    rt_git_run(Repo, 'status --porcelain', 0, Status0),
    rt_lines(Status0, StatusLines),
    ( StatusLines == [] -> DirtyJ = @(false) ; DirtyJ = @(true) ).

rt_git_run(Dir, Args, Expect, OutAtom) :-
    codegen_shell_quote(Dir, QDir),
    format(atom(Cmd), 'git -C ~w ~w 2>&1', [QDir, Args]),
    catch(proc_run(Cmd, 30000, Codes, Exit0), E,
          ( Codes = [], Exit0 = error(E) )),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    Exit =:= Expect,
    atom_codes(Out0, Codes),
    rt_trim(Out0, OutAtom).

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

rt_select_notdone(File, Needle0, Selection) :-
    rt_atom(Needle0, Needle),
    rt_select_notdone_selector(File, sel(Needle, '', 0), Selection).

rt_collect_item([Line|Rest], Acc, Taken) :-
    rt_cont_line(Line), !,
    append(Acc, [Line], Acc1),
    rt_collect_item(Rest, Acc1, Taken).
rt_collect_item(_, Acc, Acc).

rt_cont_line(Line) :-
    atom(Line),
    Line \== '',
    sub_atom(Line, 0, 1, _, C),
    ( C == ' ' ; C == '\t' ).
