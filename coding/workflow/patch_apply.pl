%% coding/workflow/patch_apply.pl -- apply a bugyguard changes.patch safely.
%%
%% workflow_patch_apply(+Spec, +Options, -Report)
%%
%% Spec is a JSON object:
%%   {"run":"/path/to/bugyguard/run", "repo":"/path/to/target/repo",
%%    "apply_dir":"optional/relative", "test_cmd":"...",
%%    "acceptance":[...], "commit_message":"...",
%%    "rollback_on_failure":true, "dry_run":true,
%%    "timeout_ms":120000}
%% The source run must contain changes.patch and patch.json (enabled, with
%% files). Patch paths apply under apply_dir, which defaults to the source
%% repo-task closure's patch_apply_dir or the repo root. The target must be
%% a clean git repository. Files touched by the patch are snapshotted under
%% backup/; the patch is checked with git apply --check, applied, verified
%% against source files when available, tested/acceptance-checked, optionally
%% committed, and rolled back on failure when requested. Closure artifacts
%% are apply.json/report.json, tests.json, acceptance.json, git.json,
%% rollback.json, backup.json, patch.json and changes.patch. With dry_run /
%% preview true the patch is applied and checked inside an isolated clone
%% under <out>/work/repo without committing, and the target repository stays
%% untouched; closure fields dry_run, work_repo, target_workspace and
%% target_unchanged record the preview evidence.

:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/regression.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_patch_apply(Spec, Options, Report) :-
    get_time(T0),
    pa_out_dir(Options, Out),
    wp_ensure_dir(Out),
    (   catch(pa_build_plan(Spec, Options, Out, Plan), pa_error(Msg),
              Plan = error(Msg))
    ->  true
    ;   Plan = error('patch apply preparation failed')
    ),
    (   Plan = error(Err)
    ->  pa_fail_report(Out, T0, Err, ReportIn)
    ;   catch(pa_run_plan(Plan, Out, T0, ReportIn), E,
              ( pa_error_text(E, Err2),
                pa_fail_report(Out, T0, Err2, ReportIn) ))
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    pa_history_append(Options, Report, Out).

pa_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(T), Ti is round(T),
        format(atom(Out), 'coding/workflow/runs/apply-~d', [Ti])
    ;   Out = Out0
    ).

pa_error_text(pa_error(Msg), Msg) :- !.
pa_error_text(rt_error(Msg), Msg) :- !.
pa_error_text(E, Msg) :- format(atom(Msg), '~q', [E]).

pa_spec_atom(Spec, Key, Default, A) :-
    wp_json_get(Spec, Key, Default, V),
    pa_atom_value(V, A).

pa_atom_value(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   A = ''
    ).

pa_need(Goal, Msg) :-
    ( catch(Goal, _, fail) -> true ; throw(pa_error(Msg)) ).

pa_build_plan(Spec, Options, Out, Plan) :-
    ( Spec = json(_) -> true
    ; throw(pa_error('patch apply spec must be a JSON object')) ),
    pa_spec_atom(Spec, run, '', Run0),
    pa_spec_atom(Spec, run_dir, '', Run1),
    ( Run0 == '' -> RunRaw = Run1 ; RunRaw = Run0 ),
    pa_need(RunRaw \== '', 'patch apply requires "run"'),
    rt_abs_path(RunRaw, RunDir),
    pa_need(exists_directory(RunDir), 'source run directory does not exist'),
    pa_spec_atom(Spec, repo, '', Repo0),
    pa_spec_atom(Spec, repository, '', Repo1),
    ( Repo0 == '' -> RepoRaw = Repo1 ; RepoRaw = Repo0 ),
    pa_need(RepoRaw \== '', 'patch apply requires "repo"'),
    rt_abs_path(RepoRaw, Repo),
    pa_need(exists_directory(Repo), 'target repository directory does not exist'),
    pa_patch_metadata(RunDir, PatchJson, _PatchMetaFile, PatchCodes),
    pa_apply_dir(Spec, RunDir, ApplyDir),
    pa_check_rel_dir(ApplyDir),
    (   ApplyDir == ''
    ->  TargetDir = Repo
    ;   catch(rt_resolve_under(Repo, ApplyDir, TargetDir), _,
              throw(pa_error('apply_dir escapes target repository')))
    ),
    pa_need(exists_directory(TargetDir),
            'apply_dir does not exist in target repository'),
    pa_need(rt_git_info(Repo, GitBefore),
            'target is not a git repository'),
    pa_spec_atom(Spec, revision, '', Rev),
    (   Rev == ''
    ->  true
    ;   wp_json_get(GitBefore, head, '', Head),
        ( Head == Rev -> true
        ; sub_atom(Head, 0, _, _, Rev) -> true
        ; throw(pa_error('target repository revision does not match'))
        )
    ),
    wp_json_get(GitBefore, dirty, @(false), DirtyJ),
    wp_json_get(GitBefore, status, [], StatusBefore),
    (   DirtyJ == @(false), StatusBefore == []
    ->  true
    ;   throw(pa_error('patch apply requires a clean repository working tree'))
    ),
    pa_spec_atom(Spec, test_cmd, '', TestCmd),
    pa_spec_atom(Spec, commit_message, '', CommitMsg),
    rt_spec_timeout(Spec, Timeout),
    pa_spec_bool(Spec, rollback_on_failure, true, Rollback),
    pa_spec_bool(Spec, dry_run, true, DR0),
    pa_spec_bool(Spec, preview, DR0, DryRun),
    wp_bool_json(DryRun, DryRunJ),
    catch(rt_acceptance_checks(Spec, ExtraChecks0), rt_error(EMsg),
          throw(pa_error(EMsg))),
    pa_task_id(Spec, RunDir, TaskId),
    catch(rg_setup(Spec, Options, Repo, TaskId, TestCmd, ExtraChecks0,
                   ExtraChecks, RegInfo),
          rg_error(RMsg), throw(pa_error(RMsg))),
    rt_setup_acceptance(Out, TestCmd, ExtraChecks, TestCmdBundle, AccInfo),
    pa_spec_bool(Spec, review_source, true, Review0),
    pa_spec_bool(Spec, require_review, Review0, ReviewRequired),
    pa_source_review(RunDir, Out, ReviewRequired,
                     SourceReviewJson, ReqJ),
    pa_spec_bool(Spec, review_gate, true, RG0),
    pa_spec_bool(Spec, review, RG0, ReviewGate),
    wp_bool_json(ReviewGate, ReviewGateJ),
    (   DryRun == true
    ->  rt_setup_run_workspace(true, Repo, Out, TargetDir,
                               WorkDir, WorkRepo, _ApplyRel),
        ApplyTargetDir = WorkDir,
        TargetWorkspace = TargetDir
    ;   ApplyTargetDir = TargetDir,
        WorkRepo = '',
        TargetWorkspace = TargetDir
    ),
    %% Keep patch copies and metadata with the apply closure.
    wp_file(Out, 'changes.patch', PatchFileOut),
    write_file_from_codes(PatchFileOut, PatchCodes),
    wp_write_json_file(Out, 'patch.json', PatchJson),
    pa_prepare_files(PatchJson, ApplyTargetDir, Out,
                     Snapshots, FileRows, BackupRows),
    BackupJson = json([enabled- @(true), snapshots-BackupRows]),
    wp_write_json_file(Out, 'backup.json', BackupJson),
    wp_git_before(ApplyTargetDir, WpGitBefore),
    Plan = pa_plan(RunDir, Repo, ApplyDir, ApplyTargetDir, PatchJson,
                   PatchFileOut, GitBefore, WpGitBefore, Snapshots, FileRows,
                   TestCmd, TestCmdBundle, AccInfo, CommitMsg, Timeout,
                   Rollback, SourceReviewJson, ReqJ, RegInfo, TaskId,
                   ReviewGateJ, DryRunJ, WorkRepo, TargetWorkspace).

pa_task_id(Spec, RunDir, TaskId) :-
    pa_spec_atom(Spec, task_id, '', T0),
    (   T0 \== ''
    ->  TaskId = T0
    ;   wp_file(RunDir, 'task.json', TaskFile),
        (   exists_file(TaskFile),
            catch(pa_read_json_file(TaskFile, TaskJ), _, fail),
            TaskJ = json(_),
            wp_json_get(TaskJ, task_id, '', T1),
            pa_atom_value(T1, T2),
            T2 \== ''
        ->  TaskId = T2
        ;   TaskId = apply
        )
    ).

pa_spec_bool(Spec, Key, Default, B) :-
    ( rt_present(Spec, Key, V) -> rt_bool(V, B) ; B = Default ).

pa_source_review(RunDir, Out, ReviewRequired, SourceReviewJson, ReqJ) :-
    wp_bool_json(ReviewRequired, ReqJ),
    wp_file(Out, 'source-review.json', SRFile),
    (   ReviewRequired == true
    ->  workflow_review_run(RunDir, [out_file(SRFile)], SR),
        SR = wp_report(Accepted, RQ, _, _, _, _),
        wp_json_get(RQ, failed, 0, Failed),
        wp_json_get(RQ, findings, [], Findings),
        (   Accepted == true
        ->  (   catch(pa_read_json_file(SRFile, ParsedReview), _, fail)
            ->  SourceReviewJson = ParsedReview
            ;   SourceReviewJson = RQ
            )
        ;   ( Findings == [] -> FText = 'no details' ;
              atomic_list_concat(Findings, '; ', FText) ),
            format(atom(Msg),
                   'source review rejected (~w failed): ~w',
                   [Failed, FText]),
            throw(pa_error(Msg))
        )
    ;   SourceReviewJson = json([required- @(false), skipped- @(true),
                               pass- @(false)]),
        wp_write_json_file(Out, 'source-review.json', SourceReviewJson)
    ).

pa_patch_metadata(RunDir, PatchJson, PatchMetaFile, PatchCodes) :-
    wp_file(RunDir, 'changes.patch', PatchFile),
    pa_need(exists_file(PatchFile), 'source run has no changes.patch'),
    catch(read_file_to_codes(PatchFile, PatchCodes0), _, fail),
    pa_need(nonvar(PatchCodes0), 'source changes.patch could not be read'),
    PatchCodes = PatchCodes0,
    wp_file(RunDir, 'patch.json', PatchMetaFile),
    pa_need(exists_file(PatchMetaFile), 'source run has no patch.json'),
    catch(pa_read_json_file(PatchMetaFile, PatchJson0), _, fail),
    pa_need(PatchJson0 = json(_), 'source patch.json is not readable'),
    PatchJson = PatchJson0,
    wp_json_get(PatchJson, enabled, @(false), EnabledJ),
    wp_json_get(PatchJson, skipped, [], Skipped),
    wp_json_get(PatchJson, files, [], Files),
    wp_json_get(PatchJson, bytes, -1, Bytes),
    length(PatchCodes, Len),
    (   EnabledJ == @(true), Skipped == [],
        is_list(Files), Files \== [],
        forall(member(Row, Files),
               ( Row = json(_),
                 wp_json_get(Row, file, '', File),
                 atom(File), File \== ''
               )),
        Bytes =:= Len,
        pa_patch_paths_ok(PatchCodes, Files)
    ->  true
    ;   throw(pa_error('source patch is disabled, empty or malformed'))
    ).

pa_patch_paths_ok(PatchCodes, Files) :-
    findall(File, ( member(Row, Files), Row = json(_),
                   wp_json_get(Row, file, '', File) ), Meta0),
    sort(Meta0, Meta),
    atom_codes(PatchAtom, PatchCodes),
    atom_string(PatchText, PatchAtom),
    split_string(PatchText, "\n", "", Lines),
    findall(Path, ( member(Line, Lines),
                    atom_string(LineAtom, Line),
                    sub_atom(LineAtom, 0, 6, _, '+++ b/'),
                    sub_atom(LineAtom, 6, _, 0, Suffix),
                    atom_string(Path, Suffix) ), Patch0),
    sort(Patch0, Patch),
    Meta == Patch.

pa_read_json_file(File, Json) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes),
    json_parse(Atom, Json).

pa_apply_dir(Spec, RunDir, ApplyDir) :-
    (   rt_present(Spec, apply_dir, V)
    ->  pa_atom_value(V, ApplyDir0)
    ;   wp_file(RunDir, 'task.json', TaskFile),
        (   exists_file(TaskFile),
            catch(pa_read_json_file(TaskFile, TaskJ), _, fail),
            TaskJ = json(_),
            wp_json_get(TaskJ, patch_apply_dir, '', AD0),
            pa_atom_value(AD0, ApplyDir0)
        ->  true
        ;   ApplyDir0 = ''
        )
    ),
    ApplyDir = ApplyDir0.

pa_check_rel_dir('') :- !.
pa_check_rel_dir(Rel) :-
    atom(Rel), Rel \== '',
    \+ sub_atom(Rel, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', Rel),
    Parts \== [],
    forall(member(Part, Parts),
           ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(Rel, _, 1, _, '\\'),
    !.
pa_check_rel_dir(Rel) :-
    format(atom(Msg), 'apply_dir must be a safe relative path: ~w', [Rel]),
    throw(pa_error(Msg)).

pa_prepare_files(PatchJson, TargetDir, Out, Snapshots, FileRows, BackupRows) :-
    wp_json_get(PatchJson, files, [], Files),
    findall(snap(Snap, FileRow, BackupRow),
            ( member(Row, Files),
              pa_prepare_file(Row, TargetDir, Out, Snap, FileRow, BackupRow)
            ),
            Rows0),
    findall(S, ( member(snap(S, _, _), Rows0) ), Snapshots),
    findall(F, ( member(snap(_, F, _), Rows0) ), FileRows),
    findall(B, ( member(snap(_, _, B), Rows0) ), BackupRows).

pa_prepare_file(Row, TargetDir, Out, Snap, FileRow, BackupRow) :-
    wp_json_get(Row, file, '', File),
    wp_json_get(Row, task, 1, Task),
    wp_json_get(Row, path, '', Source0),
    pa_atom_value(Source0, Source),
    catch(rt_resolve_under(TargetDir, File, Target), _,
          throw(pa_error('patch file escapes target repository'))),
    (   exists_file(Target)
    ->  (   catch(read_file_to_codes(Target, OldCodes), _, fail)
        ->  wp_file(Out, 'backup', BackupBase),
            wp_file(BackupBase, File, BackupPath),
            wp_ensure_parent_dir(BackupPath),
            write_file_from_codes(BackupPath, OldCodes),
            Snap = snap(Target, existed(OldCodes), patch_apply, File),
            Action = modified,
            BackupRow = json([file-File, target-Target, action-Action,
                              status-snapshotted, backup-BackupPath])
        ;   Snap = snap(Target, unreadable, patch_apply, File),
            Action = modified,
            BackupRow = json([file-File, target-Target, action-Action,
                              status-unreadable, backup-''])
        )
    ;   Snap = snap(Target, missing, patch_apply, File),
        Action = added,
        BackupRow = json([file-File, target-Target, action-Action,
                          status-missing, backup-''])
    ),
    FileRow = json([task-Task, file-File, target-Target,
                    source-Source, action-Action]).

pa_run_plan(Plan, Out, T0, Report) :-
    Plan = pa_plan(RunDir, Repo, ApplyDir, TargetDir, PatchJson,
                   PatchFile, GitBefore, WpGitBefore, Snapshots, FileRows,
                   TestCmd, TestCmdBundle, AccInfo, CommitMsg, Timeout,
                   Rollback, SourceReviewJson, ReqJ, RegInfo, TaskId,
                   ReviewGateJ, DryRunJ, WorkRepo, TargetWorkspace),
    pa_do_apply(PatchFile, TargetDir, FileRows,
                Applied, Verified, ApplyError, FileRowsOut),
    (   Applied == true, Verified == true
    ->  wp_run_test_cmd(TestCmdBundle, Timeout, TargetDir, Out,
                        TestJson, TestPass, _Wrongs),
        wp_bool_json(TestPass, TPJ),
        BQ = json([pass-TPJ, test-TestJson, test_pass-TPJ]),
        rt_build_acceptance(Out, AccInfo, BQ, AcceptanceJson),
        wp_json_get(AcceptanceJson, pass, @(false), AccPassJ),
        ( TestPass == true, AccPassJ == @(true) -> TestsOk = true
        ; TestsOk = false
        ),
        ApplyOk = true,
        Error = ApplyError
    ;   pa_skipped_results(TestCmd, Timeout, TargetDir,
                           TestJson, AcceptanceJson),
        TestPass = false,
        AccPassJ = @(false),
        TestsOk = false,
        ApplyOk = false,
        Error = ApplyError
    ),
    FakeRunInfo = json([regression-RegInfo]),
    catch(rg_finalize(Out, Repo, TaskId, GitBefore, AcceptanceJson,
                      FakeRunInfo), _, true),
    wp_file(Out, 'regressions.json', RegFile),
    (   catch(( read_file_to_codes(RegFile, RegCodes),
                atom_codes(RegAtom, RegCodes),
                json_parse(RegAtom, RegOut0),
                RegOut0 = json(_) ), _, fail)
    ->  RegOut = RegOut0
    ;   RegOut = json([enabled- @(false), file-'', loaded-0,
                      added-0, checks-[], recorded-0,
                      recorded_commands-[]])
    ),
    ( ApplyOk == true, TestsOk == true -> BasePass = true
    ; BasePass = false
    ),
    (   ApplyOk == true
    ->  pa_applied_rows(FileRowsOut, AppliedRows)
    ;   AppliedRows = []
    ),
    (   ( ReviewGateJ == @(true) ; DryRunJ == @(true) )
    ->  GitCommitMsg = ''
    ;   GitCommitMsg = CommitMsg
    ),
    wp_git_finish(TargetDir, WpGitBefore, GitCommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    ( BasePass == true, GitPass == true -> AllPass = true
    ; AllPass = false
    ),
    (   Rollback == true, AllPass == false, Applied == true
    ->  wp_rollback_workspace(Snapshots, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ),
    rt_git_info(Repo, GitAfter),
    wp_json_get(GitBefore, head, '', HeadB),
    wp_json_get(GitBefore, branch, '', BranchB),
    wp_json_get(GitBefore, status, [], StatusB),
    wp_json_get(GitAfter, head, '', HeadA),
    wp_json_get(GitAfter, branch, '', BranchA),
    wp_json_get(GitAfter, status, [], StatusA),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA, StatusB == StatusA
    -> TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
    wp_bool_json(AllPass, PassJ),
    wp_bool_json(Applied, AppliedJ),
    wp_bool_json(Verified, VerifiedJ),
    wp_bool_json(TestPass, TestPassJ),
    wp_bool_json(RolledBack, RolledBackJ),
    wp_bool_json(GitCommitted, GitCommittedJ),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    pa_apply_artifacts(DryRunJ, ArtJ),
    ApplyJson = json([tool-bugyguard, kind-'patch-apply', pass-PassJ,
                      source_run-RunDir, patch-PatchJson, repo-Repo,
                      apply_dir-ApplyDir, workspace-TargetDir,
                      revision_before-HeadB, revision_after-HeadA,
                      branch_before-BranchB, branch_after-BranchA,
                      status_before-StatusB, status_after-StatusA,
                      applied-AppliedJ, verified-VerifiedJ, error-Error,
                      dry_run-DryRunJ, work_repo-WorkRepo,
                      target_workspace-TargetWorkspace,
                      target_unchanged-TargetUnchangedJ,
                      files-FileRowsOut, test-TestJson,
                      test_pass-TestPassJ, acceptance-AcceptanceJson,
                      acceptance_pass-AccPassJ, rolled_back-RolledBackJ,
                      rollback-RollbackRows, git-GitJson,
                      git_committed-GitCommittedJ,
                      source_review-SourceReviewJson,
                      source_review_required-ReqJ,
                      regressions-RegOut,
                      tokens-Zero, total_seconds-TotalSec,
                      artifacts-ArtJ]),
    ( GitCommitMsg == '' -> Requested = false ; Requested = true ),
    wp_bool_json(Requested, RequestedJ),
    wp_write_json_file(Out, 'apply.json', ApplyJson),
    wp_write_json_file(Out, 'report.json', ApplyJson),
    wp_write_json_file(Out, 'tests.json', TestJson),
    wp_write_json_file(Out, 'acceptance.json', AcceptanceJson),
    wp_write_json_file(Out, 'git.json', GitJson),
    wp_write_json_file(Out, 'rollback.json',
        json([requested-RequestedJ, rolled_back-RolledBackJ,
              rows-RollbackRows])),
    Report0 = wp_report(AllPass, ApplyJson, Zero, patch_apply, TotalSec, Out),
    (   ReviewGateJ == @(true)
    ->  pa_review_gate(Plan, Out, Report0, Report)
    ;   Report = Report0
    ).

pa_apply_artifacts(DryRunJ, json(ArtRows)) :-
    Base = [apply-'apply.json',
            report-'report.json',
            source_review-'source-review.json',
            regressions-'regressions.json',
            tests-'tests.json',
            tests_log-'tests.log',
            acceptance-'acceptance.json',
            git-'git.json',
            rollback-'rollback.json',
            backup-'backup.json',
            patch-'changes.patch',
            patch_metadata-'patch.json'],
    ( DryRunJ == @(true) -> ArtRows = [work-'work/'|Base] ; ArtRows = Base ).

%% ---- review-gated apply delivery --------------------------------------
%%
%% With review_gate/review true the initial commit is deferred until the
%% apply closure passes independent review. Accepted runs may then commit
%% applied files and refresh closure/git/revision evidence; rejected runs
%% fail, skip the commit and restore snapshots when rollback was requested.

pa_review_gate(Plan, Out, Report0, Report) :-
    Plan = pa_plan(_RunDir, Repo, _ApplyDir, TargetDir, _PatchJson,
                   _PatchFile, _GitBefore, WpGitBefore, Snapshots, _FileRows,
                   _TestCmd, _TestCmdBundle, _AccInfo, CommitMsg, _Timeout,
                   Rollback, _SourceReviewJson, _ReqJ, _RegInfo, _TaskId,
                   _ReviewGateJ, DryRunJ, _WorkRepo, _TargetWorkspace),
    wp_file(Out, 'apply.json', ApplyFile),
    catch(pa_read_json_file(ApplyFile, AJ0), _, fail),
    AJ0 = json(_),
    workflow_review_run(Out, [], RV0),
    RV0 = wp_report(Accepted0, RQ0, _, _, _, _),
    pa_review_summary(RQ0, Accepted0, Summary),
    wp_json_get(AJ0, pass, @(false), InitPassJ),
    wp_json_get(AJ0, error, '', InitError),
    wp_json_get(AJ0, applied, @(false), AppliedJ),
    wp_json_get(AJ0, git, json([]), InitGitJ),
    wp_json_get(AJ0, rolled_back, @(false), InitRollJ),
    wp_json_get(AJ0, rollback, [], InitRollRows),
    wp_bool_norm(AppliedJ, AppliedB),
    wp_json_get(Summary, failed, 0, GateFailed),
    (   InitPassJ == @(true), Accepted0 == true
    ->  (   CommitMsg \== '', AppliedB == true, DryRunJ == @(false)
        ->  pa_gate_commit(TargetDir, Repo, WpGitBefore, CommitMsg,
                           AJ0, AppliedB, Rollback, Snapshots, Out,
                           FinalPass, FinalError, GitJsonF, GitCommittedF,
                           RollbackRowsF, RolledBackF, GitAfterF)
        ;   FinalPass = true, FinalError = '',
            GitJsonF = InitGitJ, GitCommittedF = false,
            ( InitRollJ == @(true) -> RolledBackF = true ; RolledBackF = false ),
            RollbackRowsF = InitRollRows,
            rt_git_info(Repo, GitAfterF)
        )
    ;   FinalPass = false,
        GitCommittedF = false,
        rt_git_info(Repo, GitAfterF),
        (   InitPassJ == @(true)
        ->  format(atom(FinalError),
                   'review gate rejected: ~w failed check(s)',
                   [GateFailed])
        ;   FinalError = InitError
        ),
        (   InitPassJ == @(true), AppliedB == true, Rollback == true
        ->  wp_rollback_workspace(Snapshots, Out, RollbackRowsF,
                                  RolledBackF0),
            ( RolledBackF0 == true -> RolledBackF = true ; RolledBackF = false )
        ;   RollbackRowsF = InitRollRows,
            ( InitRollJ == @(true) -> RolledBackF = true ; RolledBackF = false )
        ),
        GitJsonF = InitGitJ
    ),
    wp_json_get(GitAfterF, head, '', HeadA),
    wp_json_get(GitAfterF, branch, '', BranchA),
    wp_json_get(GitAfterF, status, [], StatusA),
    wp_bool_json(FinalPass, FinalPassJ),
    wp_bool_json(GitCommittedF, GCJ),
    wp_bool_json(RolledBackF, RBJ),
    wp_json_replace(AJ0, pass, FinalPassJ, A1),
    wp_json_replace(A1, error, FinalError, A2),
    wp_json_replace(A2, git, GitJsonF, A3),
    wp_json_replace(A3, git_committed, GCJ, A4),
    wp_json_replace(A4, rolled_back, RBJ, A5),
    wp_json_replace(A5, rollback, RollbackRowsF, A6),
    wp_json_replace(A6, revision_after, HeadA, A7),
    wp_json_replace(A7, branch_after, BranchA, A8),
    wp_json_replace(A8, status_after, StatusA, A9),
    wp_json_replace(A9, review, Summary, A10),
    wp_json_get(A10, artifacts, json([]), ArtJ0),
    wp_json_replace(ArtJ0, review, 'review.json', ArtJ1),
    wp_json_replace(A10, artifacts, ArtJ1, AJF),
    ( ( CommitMsg == '' ; DryRunJ == @(true) ) -> ReqF = false ; ReqF = true ),
    wp_bool_json(ReqF, ReqFJ),
    wp_write_json_file(Out, 'apply.json', AJF),
    wp_write_json_file(Out, 'report.json', AJF),
    wp_write_json_file(Out, 'git.json', GitJsonF),
    wp_write_json_file(Out, 'rollback.json',
        json([requested-ReqFJ, rolled_back-RBJ, rows-RollbackRowsF])),
    workflow_review_run(Out, [], RVFinal),
    RVFinal = wp_report(FinalAccepted, _, _, _, _, _),
    ( FinalPass == true, FinalAccepted == true -> GatePass = true ; GatePass = false ),
    Report0 = wp_report(_, _, Zero, _, TotalSec, _),
    Report = wp_report(GatePass, AJF, Zero, patch_apply, TotalSec, Out).

pa_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

pa_gate_commit(TargetDir, Repo, WpGitBefore, CommitMsg, AJ0, AppliedB,
               Rollback, Snapshots, Out, FinalPass, FinalError,
               GitJsonF, GitCommittedF, RollbackRowsF, RolledBackF,
               GitAfterF) :-
    wp_json_get(AJ0, files, [], FileRows),
    pa_applied_rows(FileRows, AppliedRows),
    wp_git_finish(TargetDir, WpGitBefore, CommitMsg, true,
                  AppliedRows, GitJson0, GitCommitted0, GitPass0),
    (   GitPass0 == true
    ->  FinalPass = true, FinalError = '',
        GitJsonF = GitJson0,
        GitCommittedF = GitCommitted0,
        RollbackRowsF = [], RolledBackF = false,
        rt_git_info(Repo, GitAfterF)
    ;   FinalPass = false,
        wp_json_get(GitJson0, error, '', GErr),
        (   GErr == ''
        ->  FinalError = 'deferred apply commit failed'
        ;   format(atom(FinalError),
                   'deferred apply commit failed: ~w', [GErr])
        ),
        GitJsonF = GitJson0, GitCommittedF = false,
        (   Rollback == true, AppliedB == true
        ->  wp_rollback_workspace(Snapshots, Out, RollbackRowsF,
                                  RolledBack0),
            ( RolledBack0 == true -> RolledBackF = true ; RolledBackF = false )
        ;   RollbackRowsF = [], RolledBackF = false
        ),
        rt_git_info(Repo, GitAfterF)
    ).

pa_do_apply(PatchFile, TargetDir, FileRows,
            Applied, Verified, Error, FileRowsOut) :-
    pa_git_apply(TargetDir, PatchFile, check, CheckExit, CheckLog),
    (   CheckExit =:= 0
    ->  pa_git_apply(TargetDir, PatchFile, apply, ApplyExit, ApplyLog),
        (   ApplyExit =:= 0
        ->  Applied = true,
            pa_verify_applied(FileRows, FileRowsOut, Problems),
            (   Problems == []
            ->  Verified = true, Error = ''
            ;   Verified = false,
                atomic_list_concat(Problems, '; ', Error)
            )
        ;   Applied = false, Verified = false,
            FileRowsOut = FileRows,
            format(atom(Error), 'git apply failed: ~w', [ApplyLog])
        )
    ;   Applied = false, Verified = false,
        FileRowsOut = FileRows,
        format(atom(Error), 'patch does not apply cleanly: ~w', [CheckLog])
    ).

pa_git_apply(TargetDir, PatchFile, Mode, Exit, Log) :-
    codegen_shell_quote(TargetDir, QDir),
    codegen_shell_quote(PatchFile, QPatch),
    ( Mode == check -> Args = 'apply --check' ; Args = 'apply' ),
    format(atom(Cmd), 'git -C ~w ~w ~w 2>&1', [QDir, Args, QPatch]),
    catch(proc_run(Cmd, 60000, Codes, Exit0), _, (Codes = [], Exit0 = 127)),
    ( integer(Exit0) -> Exit = Exit0 ; Exit = 127 ),
    atom_codes(Log0, Codes),
    ( catch(rt_trim(Log0, Log), _, fail) -> true ; Log = Log0 ).

pa_verify_applied(FileRows, RowsOut, Problems) :-
    findall(RowOut-Problem,
            ( member(Row, FileRows),
              pa_verify_row(Row, RowOut, Problem)
            ),
            Pairs),
    findall(R, member(R-_, Pairs), RowsOut),
    findall(P, ( member(_-P, Pairs), P \== none ), Problems).

pa_verify_row(Row, RowOut, Problem) :-
    wp_json_get(Row, target, '', Target),
    wp_json_get(Row, source, '', Source),
    (   exists_file(Target),
        catch(read_file_to_codes(Target, TargetCodes), _, fail)
    ->  length(TargetCodes, Chars),
        pa_source_match(Source, Target, TargetCodes, Match, Problem),
        wp_bool_json(true, AJ),
        wp_json_replace(Row, applied, AJ, R1),
        wp_json_replace(R1, match_source, Match, R2),
        wp_json_replace(R2, chars, Chars, RowOut)
    ;   wp_bool_json(false, AJ),
        wp_json_replace(Row, applied, AJ, R1),
        wp_json_replace(R1, match_source, unknown, R2),
        wp_json_replace(R2, chars, 0, RowOut),
        format(atom(Problem), 'applied file missing: ~w', [Target])
    ).

pa_source_match(Source, Target, TargetCodes, Match, Problem) :-
    (   atom(Source), Source \== '', exists_file(Source)
    ->  (   Source == Target
        ->  Match = @(true), Problem = none
        ;   catch(read_file_to_codes(Source, SourceCodes), _, fail)
        ->  (   SourceCodes == TargetCodes
            ->  Match = @(true), Problem = none
            ;   Match = @(false),
                format(atom(Problem),
                       'applied file differs from source: ~w', [Target])
            )
        ;   Match = unknown, Problem = none
        )
    ;   Match = unknown, Problem = none
    ).

pa_skipped_results(TestCmd, Timeout, TargetDir, TestJson, AcceptanceJson) :-
    (   TestCmd == ''
    ->  TestJson = json([configured- @(false), skipped- @(true),
                         pass- @(false), command-'', dir-TargetDir,
                         exit-0, log-'', timeout_ms-Timeout])
    ;   TestJson = json([configured- @(true), skipped- @(true),
                         pass- @(false), command-TestCmd, dir-TargetDir,
                         exit-0, log-'', timeout_ms-Timeout])
    ),
    AcceptanceJson = json([configured- @(false), checks-[], count-0,
                           passed-0, failed-0, pass- @(false)]).

pa_applied_rows(Rows, AppliedRows) :-
    findall(json([file-F, status-Status]),
            ( member(Row, Rows),
              wp_json_get(Row, file, '', F),
              wp_json_get(Row, action, '', A),
              memberchk(A, [added, modified]),
              ( A == added -> Status = written ; Status = replaced )
            ),
            AppliedRows).

pa_fail_report(Out, T0, Msg, Report) :-
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    TestJson = json([configured- @(false), skipped- @(true),
                     pass- @(false), command-'', dir-'', exit-0,
                     log-'', timeout_ms-0]),
    AcceptanceJson = json([configured- @(false), checks-[], count-0,
                           passed-0, failed-0, pass- @(false)]),
    RegDefault = json([enabled- @(false), file-'', loaded-0,
                       added-0, checks-[], recorded-0,
                       recorded_commands-[]]),
    ApplyJson = json([tool-bugyguard, kind-'patch-apply',
                      pass- @(false), error-Msg,
                      source_run-'', repo-'', apply_dir-'', workspace-'',
                      files-[], test-TestJson, test_pass- @(false),
                      acceptance-AcceptanceJson,
                      acceptance_pass- @(false),
                      rolled_back- @(false), rollback-[],
                      git-json([]), git_committed- @(false),
                      source_review-json([required- @(false),
                                          skipped- @(true),
                                          pass- @(false)]),
                      source_review_required- @(false),
                      regressions-RegDefault,
                      dry_run- @(false), work_repo-'',
                      target_workspace-'', target_unchanged- @(false),
                      tokens-Zero, total_seconds-TotalSec,
                      artifacts-json([apply-'apply.json',
                                      report-'report.json',
                                      regressions-'regressions.json'])]),
    wp_write_json_file(Out, 'apply.json', ApplyJson),
    wp_write_json_file(Out, 'report.json', ApplyJson),
    wp_write_json_file(Out, 'regressions.json', RegDefault),
    Report = wp_report(false, ApplyJson, Zero, patch_apply, TotalSec, Out).

pa_history_append(Options, Report, Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, _, _, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Q, source_run, '', RunDir),
        wp_json_get(Q, repo, '', Repo),
        wp_json_get(Q, test_pass, @(false), TP),
        wp_json_get(Q, rolled_back, @(false), RB),
        wp_json_get(Q, git_committed, @(false), GC),
        wp_json_get(Q, dry_run, @(false), DR),
        wp_json_get(Q, target_unchanged, @(false), TU),
        wp_json_get(Q, git, json([]), GJ),
        wp_json_get(GJ, head_after, '', CommitHash),
        wp_json_get(Q, regressions, json([]), RegJ),
        wp_json_get(RegJ, loaded, 0, RegLoaded),
        wp_json_get(RegJ, added, 0, RegAdded),
        wp_json_get(RegJ, recorded, 0, RegRecorded),
        wp_bool_json(Pass, PJ),
        ZeroT = json([calls-0, prompt_tokens-0, completion_tokens-0,
                      seconds-0]),
        json_codes(json([ts-Now, tool-bugyguard, kind-'patch-apply',
                         version-Version, pass-PJ, source_run-RunDir,
                         repo-Repo, test_pass-TP, rolled_back-RB,
                         git_committed-GC, dry_run-DR,
                         target_unchanged-TU, commit_hash-CommitHash,
                         regressions_loaded-RegLoaded,
                         regressions_added-RegAdded,
                         regressions_recorded-RegRecorded,
                         tokens-ZeroT, seconds-TotalSec,
                         artifacts-Out]), Codes),
        append(Codes, [10], Cs),
        wp_ensure_parent_dir(File),
        catch(append_file_from_codes(File, Cs), _, true)
    ).
