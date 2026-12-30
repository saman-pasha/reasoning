%% coding/workflow/patch_batch.pl -- apply a batch of bugyguard source runs atomically.
%%
%% workflow_patch_batch_run(+Spec, +Options, -Report)
%%
%% Spec is a JSON object:
%%   {"runs":["/path/run1","/path/run2", ...], "repo":"/path/target/repo",
%%    "test_cmd":"...", "acceptance":[...], "commit_message":"...",
%%    "rollback_on_failure":true, "dry_run":true, "timeout_ms":120000}
%% Entries in "runs" may be strings or objects {"run":"...", "apply_dir":"..."};
%% absent per-run apply_dir inherits the source repo-task closure's
%% patch_apply_dir. Every source run is validated and independently reviewed
%% (review_source/require_review, default true) before touching the target.
%% Patches are applied sequentially in an isolated staging clone under
%% <out>/work/repo to prove they compose; a combined changes.patch/patch.json
%% is generated from the clone's base-to-final state. The combined patch is
%% then applied once to the clean target, snapshotted under backup/,
%% verified against staging files, tested/acceptance-checked and optionally
%% committed; on failure rollback restores every touched file. dry_run /
%% preview applies and checks only inside the clone and leaves the target
%% untouched. review_gate / review defers the combined commit until the
%% initial batch closure passes independent review; accepted runs commit and
%% refresh closure/git/revision evidence, rejected runs fail, skip the commit
%% and roll back when rollback_on_failure is set. Artifacts mirror patch-apply (apply.json, report.json,
%% source-review.json, source-review-N.json, sources.json, regressions.json,
%% tests.json/tests.log, acceptance.json, git.json, rollback.json,
%% backup.json, patch.json, changes.patch, work/) plus source summaries.

:- use_module('coding/workflow/patch_apply.pl').
:- use_module('coding/workflow/repo_task.pl').
:- use_module('coding/workflow/review.pl').
:- use_module('coding/workflow/regression.pl').
:- use_module('coding/workflow/manifest.pl').
:- use_module(library(json)).
:- use_module(library(os)).
:- use_module(library(process)).

workflow_patch_batch_run(Spec, Options, Report) :-
    get_time(T0),
    pb_out_dir(Options, Out),
    wp_ensure_dir(Out),
    (   catch(pb_build(Spec, Options, Out, Plan), E,
              ( pb_error_text(E, Msg), Plan = error(Msg) ))
    ->  true
    ;   Plan = error('patch batch preparation failed')
    ),
    (   Plan = error(Err)
    ->  pb_fail_report(Out, T0, Err, ReportIn)
    ;   catch(pb_execute(Plan, Out, T0, ReportIn), E2,
              ( pb_error_text(E2, Err2),
                pb_fail_report(Out, T0, Err2, ReportIn) ))
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    pb_history_append(Options, Report, Out).

pb_out_dir(Options, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  get_time(T), Ti is round(T),
        format(atom(Out), 'coding/workflow/runs/batch-~d', [Ti])
    ;   Out = Out0
    ).

pb_error_text(pb_error(Msg), Msg) :- !.
pb_error_text(pa_error(Msg), Msg) :- !.
pb_error_text(rt_error(Msg), Msg) :- !.
pb_error_text(rg_error(Msg), Msg) :- !.
pb_error_text(E, Msg) :- format(atom(Msg), '~q', [E]).

pb_need(Goal, Msg) :-
    ( catch(Goal, _, fail) -> true ; throw(pb_error(Msg)) ).

pb_atom(X, A) :-
    (   atom(X) -> A = X
    ;   string(X) -> atom_string(A, X)
    ;   A = ''
    ).

pb_spec_atom(Spec, Key, Default, A) :-
    wp_json_get(Spec, Key, Default, V),
    pb_atom(V, A).

pb_spec_bool(Spec, Key, Default, B) :-
    ( rt_present(Spec, Key, V) -> rt_bool(V, B) ; B = Default ).

pb_build(Spec, Options, Out, Plan) :-
    (   Spec = json(_)
    ->  true
    ;   throw(pb_error('patch batch spec must be a JSON object'))
    ),
    pb_spec_runs(Spec, RawEntries),
    pb_spec_atom(Spec, repo, '', Repo0),
    pb_spec_atom(Spec, repository, '', Repo1),
    ( Repo0 == '' -> RepoRaw = Repo1 ; RepoRaw = Repo0 ),
    pb_need(RepoRaw \== '', 'patch batch requires "repo"'),
    rt_abs_path(RepoRaw, Repo),
    pb_need(exists_directory(Repo),
            'target repository directory does not exist'),
    pb_need(rt_git_info(Repo, GitBefore),
            'target is not a git repository'),
    pb_spec_atom(Spec, revision, '', Rev),
    (   Rev == ''
    ->  true
    ;   wp_json_get(GitBefore, head, '', Head),
        ( Head == Rev -> true
        ; sub_atom(Head, 0, _, _, Rev) -> true
        ; throw(pb_error('target repository revision does not match'))
        )
    ),
    wp_json_get(GitBefore, dirty, @(false), DirtyJ),
    wp_json_get(GitBefore, status, [], StatusBefore),
    (   DirtyJ == @(false), StatusBefore == []
    ->  true
    ;   throw(pb_error('patch batch requires a clean repository working tree'))
    ),
    pb_spec_bool(Spec, review_source, true, Review0),
    pb_spec_bool(Spec, require_review, Review0, ReviewRequired),
    wp_bool_json(ReviewRequired, ReqJ),
    pb_spec_bool(Spec, review_gate, false, RG0),
    pb_spec_bool(Spec, review, RG0, ReviewGate),
    wp_bool_json(ReviewGate, ReviewGateJ),
    pb_sources_loop(RawEntries, 1, Repo, Out, ReviewRequired,
                    Sources, Reviews),
    length(Sources, NCount),
    pb_zip_source_rows(Sources, Reviews, SourceRows),
    pb_combined_source_review(ReviewRequired, Reviews, CombinedSourceReview),
    wp_write_json_file(Out, 'source-review.json', CombinedSourceReview),
    wp_json_get(CombinedSourceReview, passed, 0, CombinedPassed),
    wp_json_get(CombinedSourceReview, failed, 0, CombinedFailed),
    wp_json_get(CombinedSourceReview, verdict, skipped, CombinedVerdict),
    wp_json_get(CombinedSourceReview, skipped, @(false), CombinedSkipped),
    wp_json_get(CombinedSourceReview, pass, @(false), CombinedPassJ),
    wp_write_json_file(Out, 'sources.json',
        json([source_count-NCount, sources-SourceRows,
              review-json([required-ReqJ, verdict-CombinedVerdict,
                           skipped-CombinedSkipped,
                           pass-CombinedPassJ,
                           passed-CombinedPassed,
                           failed-CombinedFailed])])),
    catch(( rt_setup_run_workspace(true, Repo, Out, Repo,
                                  WorkRepo, _CloneOut, _CloneApplyDir) ),
          EClone, ( pb_error_text(EClone, CM),
                    throw(pb_error(CM)) )),
    pb_merged_base_states(Sources, WorkRepo, BaseStates, _MergedRows),
    pb_stage_sources(Sources, WorkRepo),
    pb_write_combined_patch(BaseStates, WorkRepo, Repo, Out,
                            CombinedPatchFile, CombinedPatchJson),
    pb_test_dir(Spec, Sources, TestRel),
    pb_spec_atom(Spec, test_cmd, '', TestCmd),
    pb_spec_atom(Spec, commit_message, '', CommitMsg),
    rt_spec_timeout(Spec, Timeout),
    pb_spec_bool(Spec, rollback_on_failure, false, Rollback),
    pb_spec_bool(Spec, dry_run, false, DR0),
    pb_spec_bool(Spec, preview, DR0, DryRun),
    wp_bool_json(DryRun, DryRunJ),
    catch(rt_acceptance_checks(Spec, Extra0), rt_error(AErr),
          throw(pb_error(AErr))),
    pb_task_id(Spec, TaskId),
    catch(rg_setup(Spec, Options, Repo, TaskId, TestCmd, Extra0,
                   Extra, RegInfo),
          rg_error(RMsg), throw(pb_error(RMsg))),
    rt_setup_acceptance(Out, TestCmd, Extra, TestCmdBundle, AccInfo),
    Plan = pb_plan(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                   CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                   DryRunJ, TestCmd, TestCmdBundle, AccInfo, CommitMsg,
                   Timeout, Rollback, RegInfo, TaskId, GitBefore,
                   ReviewGateJ).

pb_spec_runs(Spec, Entries) :-
    (   wp_json_get(Spec, runs, no_runs, R0), R0 \== no_runs
    ->  Runs = R0
    ;   wp_json_get(Spec, patches, no_runs, R1), R1 \== no_runs
    ->  Runs = R1
    ;   throw(pb_error('patch batch requires a non-empty "runs" list'))
    ),
    (   is_list(Runs), Runs \== []
    ->  true
    ;   throw(pb_error('patch batch requires a non-empty "runs" list'))
    ),
    findall(Entry,
            ( nth1(I, Runs, X),
              pb_source_entry(X, I, Entry)
            ),
            Entries).

pb_source_entry(X, I, pb_source(I, Run, ApplyOpt)) :-
    (   ( atom(X) ; string(X) )
    ->  pb_atom(X, Run),
        Run \== '',
        ApplyOpt = none
    ;   X = json(_)
    ->  (   wp_json_get(X, run, '', R0), pb_atom(R0, R1), R1 \== ''
        ->  Run = R1
        ;   wp_json_get(X, run_dir, '', R2), pb_atom(R2, R3), R3 \== ''
        ->  Run = R3
        ;   throw(pb_error('patch batch run entry requires "run" or "run_dir"'))
        ),
        (   wp_json_get(X, apply_dir, none, AV), AV \== none
        ->  pb_atom(AV, AD), ApplyOpt = some(AD)
        ;   ApplyOpt = none
        )
    ;   throw(pb_error('patch batch run entries must be strings or objects'))
    ).

pb_sources_loop([], _, _, _, _, [], []).
pb_sources_loop([Entry|Rest], I, Repo, Out, ReviewRequired,
                [Src|Srcs], [Review|Reviews]) :-
    Entry = pb_source(I, RunRaw, ApplyOpt),
    rt_abs_path(RunRaw, RunDir),
    pb_need(exists_directory(RunDir),
            'source run directory does not exist'),
    catch(pa_patch_metadata(RunDir, PatchJson, _MetaFile, _PatchCodes),
          pa_error(PM), throw(pb_error(PM))),
    (   ApplyOpt = some(AD0)
    ->  catch(pa_check_rel_dir(AD0), pa_error(ADErr),
              throw(pb_error(ADErr))),
        ApplyDir = AD0
    ;   catch(pa_apply_dir(json([]), RunDir, ApplyDir0),
              pa_error(ADer), throw(pb_error(ADer))),
        catch(pa_check_rel_dir(ApplyDir0), pa_error(ADErr2),
              throw(pb_error(ADErr2))),
        ApplyDir = ApplyDir0
    ),
    (   ApplyDir == ''
    ->  TargetDir = Repo
    ;   format(atom(TargetDir), '~w/~w', [Repo, ApplyDir])
    ),
    pb_need(exists_directory(TargetDir),
            'batch apply_dir does not exist in target repository'),
    wp_file(RunDir, 'changes.patch', PatchFile),
    pb_source_review_one(I, RunDir, Out, ReviewRequired, Review),
    Src = pb_source(I, RunDir, ApplyDir, PatchJson, PatchFile),
    I1 is I + 1,
    pb_sources_loop(Rest, I1, Repo, Out, ReviewRequired, Srcs, Reviews).

pb_source_review_one(I, RunDir, Out, ReviewRequired, Summary) :-
    format(atom(Name), 'source-review-~d.json', [I]),
    wp_file(Out, Name, ReviewFile),
    (   ReviewRequired == true
    ->  workflow_review_run(RunDir, [out_file(ReviewFile)], SR),
        SR = wp_report(Accepted, RQ, _, _, _, _),
        wp_json_get(RQ, verdict, rejected, Verdict),
        wp_json_get(RQ, passed, 0, Passed),
        wp_json_get(RQ, failed, 0, Failed),
        wp_json_get(RQ, findings, [], Findings),
        (   Accepted == true
        ->  true
        ;   ( Findings == [] -> FText = 'no details' ;
              atomic_list_concat(Findings, '; ', FText) ),
            format(atom(Msg),
                   'source review rejected for run ~d (~w failed): ~w',
                   [I, Failed, FText]),
            throw(pb_error(Msg))
        ),
        Summary = json([required- @(true), pass- @(true),
                        verdict-Verdict, passed-Passed, failed-Failed])
    ;   Summary = json([required- @(false), skipped- @(true),
                       pass- @(false), verdict-skipped,
                       passed-0, failed-0]),
        wp_write_json_file(Out, Name, Summary)
    ).

pb_combined_source_review(false, Reviews, Combined) :- !,
    Combined = json([required- @(false), skipped- @(true),
                     pass- @(false), verdict-skipped,
                     passed-0, failed-0, sources-Reviews]).
pb_combined_source_review(true, Reviews, Combined) :-
    findall(P,
            ( member(R, Reviews),
              wp_json_get(R, passed, 0, P)
            ),
            Ps),
    pb_sum_list(Ps, 0, Passed),
    Combined = json([required- @(true), pass- @(true),
                     verdict-accepted, passed-Passed, failed-0,
                     sources-Reviews]).

pb_sum_list([], Acc, Acc).
pb_sum_list([V|Vs], Acc, Total) :-
    ( number(V) -> Acc1 is Acc + V ; Acc1 = Acc ),
    pb_sum_list(Vs, Acc1, Total).

pb_zip_source_rows([], [], []).
pb_zip_source_rows([pb_source(I, RunDir, ApplyDir, PatchJson, _PatchFile)|Ss],
                   [Review|Rs],
                   [Row|Rows]) :-
    wp_json_get(PatchJson, files, [], Files),
    length(Files, NFiles),
    Row = json([index-I, run-RunDir, apply_dir-ApplyDir,
                patch_files-NFiles, applied- @(true),
                verified- @(true), review-Review]),
    pb_zip_source_rows(Ss, Rs, Rows).

pb_merged_base_states(Sources, WorkRepo, BaseStates, Rows) :-
    findall(Index-AD-File,
            ( member(pb_source(Index, _Run, AD, PatchJson, _PF), Sources),
              wp_json_get(PatchJson, files, [], Files),
              member(Row, Files), Row = json(_),
              wp_json_get(Row, file, '', File0), pb_atom(File0, File),
              File \== ''
            ),
            Rows),
    findall(Rel,
            ( member(_-AD-File, Rows),
              pb_rel_join(AD, File, Rel)
            ),
            Rels0),
    sort(Rels0, Rels),
    findall(rel(Rel, OldKind, OldCodes, TaskIndex),
            ( member(Rel, Rels),
              once(( member(TaskIndex-AD2-File2, Rows),
                     pb_rel_join(AD2, File2, Rel) )),
              pb_base_state(WorkRepo, Rel, OldKind, OldCodes)
            ),
            BaseStates).

pb_rel_join('', File, Rel) :- !, Rel = File.
pb_rel_join(Dir, File, Rel) :-
    format(atom(Rel), '~w/~w', [Dir, File]).

pb_base_state(WorkRepo, Rel, OldKind, OldCodes) :-
    wp_file(WorkRepo, Rel, Path),
    (   exists_file(Path)
    ->  (   catch(read_file_to_codes(Path, Codes), _, fail)
        ->  OldKind = modified, OldCodes = Codes
        ;   throw(pb_error('could not read base file in staging clone'))
        )
    ;   OldKind = added, OldCodes = []
    ).

pb_stage_sources([], _WorkRepo).
pb_stage_sources([pb_source(I, RunDir, ApplyDir, PatchJson, PatchFile)|Rest],
                 WorkRepo) :-
    pb_staging_dir(WorkRepo, ApplyDir, StagingDir),
    catch(wp_ensure_dir(StagingDir), E, ( pb_error_text(E, M),
                                          throw(pb_error(M)) )),
    pa_git_apply(StagingDir, PatchFile, check, CheckExit, CheckLog),
    (   CheckExit =:= 0
    ->  pa_git_apply(StagingDir, PatchFile, apply, ApplyExit, ApplyLog),
        (   ApplyExit =:= 0
        ->  true
        ;   format(atom(Msg),
                   'source ~d patch failed to apply in staging (~w): ~w',
                   [I, RunDir, ApplyLog]),
            throw(pb_error(Msg))
        ),
        wp_json_get(PatchJson, files, [], Files),
        findall(json([file-File, task-Task, source-Source, target-Target]),
                ( member(Row, Files), Row = json(_),
                  wp_json_get(Row, file, '', File0), pb_atom(File0, File),
                  wp_json_get(Row, task, 1, Task),
                  wp_json_get(Row, path, '', Source0), pb_atom(Source0, Source),
                  wp_file(StagingDir, File, Target)
                ),
                VerifyRows),
        pa_verify_applied(VerifyRows, _RowsOut, Problems),
        (   Problems == []
        ->  true
        ;   atomic_list_concat(Problems, '; ', PText),
            format(atom(Msg2),
                   'source ~d applied files failed verification: ~w',
                   [I, PText]),
            throw(pb_error(Msg2))
        )
    ;   format(atom(Msg),
               'source ~d patch does not apply cleanly in staging (~w): ~w',
               [I, RunDir, CheckLog]),
        throw(pb_error(Msg))
    ),
    pb_stage_sources(Rest, WorkRepo).

pb_staging_dir(WorkRepo, '', WorkRepo) :- !.
pb_staging_dir(WorkRepo, ApplyDir, Dir) :-
    format(atom(Dir), '~w/~w', [WorkRepo, ApplyDir]).

pb_write_combined_patch(BaseStates, WorkRepo, Repo, Out,
                        PatchFile, PatchJson) :-
    findall(entry(Row, Codes),
            ( member(RelState, BaseStates),
              pb_combined_entry(RelState, WorkRepo, Repo,
                                entry(Row, Codes))
            ),
            Entries),
    findall(R, member(entry(R, _), Entries), Files),
    findall(C, member(entry(_, C), Entries), CodeLists),
    append(CodeLists, PatchCodes),
    length(PatchCodes, Bytes),
    pb_need(Files \== [], 'batch produced no patch files'),
    wp_file(Out, 'changes.patch', PatchFile),
    write_file_from_codes(PatchFile, PatchCodes),
    PatchJson = json([enabled- @(true), path-PatchFile, bytes-Bytes,
                      files-Files, skipped-[]]),
    wp_write_json_file(Out, 'patch.json', PatchJson).

pb_combined_entry(rel(Rel, OldKind, OldCodes0, Task), WorkRepo, Repo,
                  entry(Row, Codes)) :-
    wp_file(WorkRepo, Rel, SourceFinal),
    pb_need(exists_file(SourceFinal),
            'staged file missing while building combined patch'),
    (   catch(read_file_to_codes(SourceFinal, NewCodes), _, fail)
    ->  true
    ;   throw(pb_error('could not read staged file for combined patch'))
    ),
    (   OldKind == added
    ->  OldCodes = [],
        OldLabel = '/dev/null',
        Status = written
    ;   OldCodes = OldCodes0,
        format(atom(OldLabel), 'a/~w', [Rel]),
        Status = replaced
    ),
    format(atom(NewLabel), 'b/~w', [Rel]),
    wp_unified_diff(OldCodes, NewCodes, OldLabel, NewLabel, Codes),
    length(Codes, Chars),
    wp_file(Repo, Rel, TargetPath),
    Row = json([file-Rel, task-Task, old-OldKind, status-Status,
                path-SourceFinal, target-TargetPath, diff_chars-Chars]).

pb_test_dir(Spec, Sources, TestRel) :-
    (   wp_json_get(Spec, test_dir, none, TD), TD \== none
    ->  pb_atom(TD, TR0),
        catch(pa_check_rel_dir(TR0), pa_error(M), throw(pb_error(M))),
        TestRel = TR0
    ;   findall(AD, member(pb_source(_, _, AD, _, _), Sources), ADs0),
        sort(ADs0, ADs),
        ( ADs = [Only] -> TestRel = Only ; TestRel = '' )
    ).

pb_task_id(Spec, TaskId) :-
    pb_spec_atom(Spec, task_id, '', T0),
    ( T0 \== '' -> TaskId = T0 ; TaskId = batch ).

pb_execute(Plan, Out, T0, Report) :-
    Plan = pb_plan(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                   CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                   DryRunJ, TestCmd, TestCmdBundle, AccInfo, CommitMsg,
                   Timeout, Rollback, RegInfo, TaskId, GitBefore,
                   ReviewGateJ),
    (   DryRunJ == @(true)
    ->  Arm = true
    ;   Arm = false
    ),
    (   ReviewGateJ == @(true)
    ->  DeliveryCommitMsg = ''
    ;   DeliveryCommitMsg = CommitMsg
    ),
    pb_deliver(Arm, Repo, WorkRepo, CombinedPatchFile, CombinedPatchJson,
               TestRel, TestCmd, TestCmdBundle, AccInfo, DeliveryCommitMsg,
               Timeout, Rollback, Out,
               Applied, Verified, Error, FileRowsOut, TestJson, TestPass,
               AcceptanceJson, AccPassJ, GitJson, GitCommitted,
               RollbackRows, RolledBack, Snapshots, Workspace, AllPass),
    pb_finalize(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                DryRunJ, TestCmd, AccInfo, RegInfo, TaskId, GitBefore,
                Out, T0, Applied, Verified, Error, FileRowsOut, TestJson,
                TestPass, AcceptanceJson, AccPassJ, GitJson, GitCommitted,
                RollbackRows, RolledBack, Snapshots, Workspace, AllPass,
                Rollback, CommitMsg, ReviewGateJ, Report).

pb_deliver(true, _Repo, WorkRepo, PatchFile, PatchJson,
           TestRel, TestCmd, TestCmdBundle, AccInfo, _CommitMsg,
           Timeout, Rollback, Out,
           Applied, Verified, Error, FileRowsOut, TestJson, TestPass,
           AcceptanceJson, AccPassJ, GitJson, GitCommitted,
           RollbackRows, RolledBack, Snapshots, WorkRepo, AllPass) :-
    ignore(rt_git_run(WorkRepo, 'reset --hard HEAD', 0, _)),
    ignore(rt_git_run(WorkRepo, 'clean -fd', 0, _)),
    pa_prepare_files(PatchJson, WorkRepo, Out,
                     Snapshots, FileRows0, BackupRows),
    wp_write_json_file(Out, 'backup.json',
        json([enabled- @(true), snapshots-BackupRows])),
    wp_git_before(WorkRepo, WpGitBefore),
    pa_do_apply(PatchFile, WorkRepo, FileRows0,
                Applied, Verified, Error, FileRowsOut),
    pb_test_exec_dir(WorkRepo, TestRel, TestDir),
    pb_after_apply(Applied, Verified, Error, FileRowsOut, TestCmd,
                   TestCmdBundle, AccInfo, TestDir, Timeout, Out,
                   TestJson, TestPass, AcceptanceJson, AccPassJ, ApplyOk),
    ( ApplyOk == true, TestPass == true, AccPassJ == @(true)
    -> TestsOk = true
    ;   TestsOk = false
    ),
    ( ApplyOk == true, TestsOk == true -> BasePass = true ; BasePass = false ),
    ( ApplyOk == true -> pa_applied_rows(FileRowsOut, AppliedRows)
    ; AppliedRows = [] ),
    wp_git_finish(WorkRepo, WpGitBefore, '', BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    ( BasePass == true, GitPass == true -> AllPass = true ; AllPass = false ),
    (   Rollback == true, AllPass == false, Applied == true
    ->  wp_rollback_workspace(Snapshots, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ).
pb_deliver(false, Repo, _WorkRepo, PatchFile, PatchJson,
           TestRel, TestCmd, TestCmdBundle, AccInfo, CommitMsg,
           Timeout, Rollback, Out,
           Applied, Verified, Error, FileRowsOut, TestJson, TestPass,
           AcceptanceJson, AccPassJ, GitJson, GitCommitted,
           RollbackRows, RolledBack, Snapshots, Workspace, AllPass) :-
    Workspace = Repo,
    pa_prepare_files(PatchJson, Repo, Out,
                     Snapshots, FileRows0, BackupRows),
    wp_write_json_file(Out, 'backup.json',
        json([enabled- @(true), snapshots-BackupRows])),
    wp_git_before(Repo, WpGitBefore),
    pa_do_apply(PatchFile, Repo, FileRows0,
                Applied, Verified, Error0, FileRowsOut),
    pb_test_exec_dir(Repo, TestRel, TestDir),
    pb_after_apply(Applied, Verified, Error0, FileRowsOut, TestCmd,
                   TestCmdBundle, AccInfo, TestDir, Timeout, Out,
                   TestJson, TestPass, AcceptanceJson, AccPassJ, ApplyOk),
    ( ApplyOk == true, TestPass == true, AccPassJ == @(true)
    -> TestsOk = true
    ;   TestsOk = false
    ),
    ( ApplyOk == true, TestsOk == true -> BasePass = true ; BasePass = false ),
    ( ApplyOk == true -> pa_applied_rows(FileRowsOut, AppliedRows)
    ; AppliedRows = [] ),
    wp_git_finish(Repo, WpGitBefore, CommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    ( BasePass == true, GitPass == true -> AllPass = true ; AllPass = false ),
    (   BasePass == false, GitPass == false,
        wp_json_get(GitJson, error, '', GErr), GErr \== ''
    ->  Error = GErr
    ;   Error = Error0
    ),
    (   Rollback == true, AllPass == false, Applied == true
    ->  wp_rollback_workspace(Snapshots, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ).

pb_test_exec_dir(Root, '', Root) :- !.
pb_test_exec_dir(Root, Rel, Dir) :-
    format(atom(Dir), '~w/~w', [Root, Rel]).

pb_after_apply(Applied, Verified, _Error, _FileRowsOut, TestCmd,
               TestCmdBundle, AccInfo, TestDir, Timeout, Out,
               TestJson, TestPass, AcceptanceJson, AccPassJ, ApplyOk) :-
    (   Applied == true, Verified == true
    ->  wp_run_test_cmd(TestCmdBundle, Timeout, TestDir, Out,
                        TestJson, TestPass, _Wrongs),
        wp_bool_json(TestPass, TPJ),
        BQ = json([pass-TPJ, test-TestJson, test_pass-TPJ]),
        rt_build_acceptance(Out, AccInfo, BQ, AcceptanceJson),
        wp_json_get(AcceptanceJson, pass, @(false), AccPassJ),
        ApplyOk = true
    ;   pa_skipped_results(TestCmd, Timeout, TestDir,
                           TestJson, AcceptanceJson),
        TestPass = false,
        AccPassJ = @(false),
        ApplyOk = false
    ).

pb_finalize(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
            _CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
            DryRunJ, _TestCmd, _AccInfo, RegInfo, TaskId, GitBefore,
            Out, T0, Applied, Verified, Error, FileRowsOut, TestJson,
            TestPass, AcceptanceJson, AccPassJ, GitJson, GitCommitted,
            RollbackRows, RolledBack, Snapshots, Workspace, AllPass,
            Rollback, CommitMsg, ReviewGate, Report) :-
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
    rt_git_info(Repo, GitAfter),
    wp_json_get(GitBefore, head, '', HeadB),
    wp_json_get(GitBefore, branch, '', BranchB),
    wp_json_get(GitBefore, status, [], StatusB),
    wp_json_get(GitAfter, head, '', HeadA),
    wp_json_get(GitAfter, branch, '', BranchA),
    wp_json_get(GitAfter, status, [], StatusA),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA,
        StatusB == StatusA
    ->  TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
    wp_bool_json(AllPass, PassJ),
    wp_bool_json(Applied, AppliedJ),
    wp_bool_json(Verified, VerifiedJ),
    wp_bool_json(TestPass, TestPassJ),
    wp_bool_json(RolledBack, RolledBackJ),
    wp_bool_json(GitCommitted, GitCommittedJ),
    findall(RunDir,
            ( member(pb_source(_, RunDir, _, _, _), Sources) ),
            RunDirs),
    length(Sources, NCount),
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    ArtJ = json([work-'work/',
                 apply-'apply.json',
                 report-'report.json',
                 source_review-'source-review.json',
                 sources-'sources.json',
                 regressions-'regressions.json',
                 tests-'tests.json',
                 tests_log-'tests.log',
                 acceptance-'acceptance.json',
                 git-'git.json',
                 rollback-'rollback.json',
                 backup-'backup.json',
                 patch-'changes.patch',
                 patch_metadata-'patch.json']),
    ApplyJson = json([tool-bugyguard, kind-'patch-batch', pass-PassJ,
                      source_runs-RunDirs, source_count-NCount,
                      sources-SourceRows,
                      repo-Repo, apply_dir-'', test_dir-TestRel,
                      workspace-Workspace, dry_run-DryRunJ,
                      work_repo-WorkRepo, target_workspace-Repo,
                      target_unchanged-TargetUnchangedJ,
                      revision_before-HeadB, revision_after-HeadA,
                      branch_before-BranchB, branch_after-BranchA,
                      status_before-StatusB, status_after-StatusA,
                      applied-AppliedJ, verified-VerifiedJ, error-Error,
                      patch-CombinedPatchJson, files-FileRowsOut, test-TestJson,
                      test_pass-TestPassJ, acceptance-AcceptanceJson,
                      acceptance_pass-AccPassJ, rolled_back-RolledBackJ,
                      rollback-RollbackRows, git-GitJson,
                      git_committed-GitCommittedJ,
                      source_review-CombinedSourceReview,
                      source_review_required-ReqJ,
                      regressions-RegOut,
                      tokens-Zero, total_seconds-TotalSec,
                      artifacts-ArtJ]),
    wp_json_get(GitJson, requested, @(false), RequestedJ),
    wp_write_json_file(Out, 'apply.json', ApplyJson),
    wp_write_json_file(Out, 'report.json', ApplyJson),
    wp_write_json_file(Out, 'tests.json', TestJson),
    wp_write_json_file(Out, 'acceptance.json', AcceptanceJson),
    wp_write_json_file(Out, 'git.json', GitJson),
    wp_write_json_file(Out, 'rollback.json',
        json([requested-RequestedJ, rolled_back-RolledBackJ,
              rows-RollbackRows])),
    Report0 = wp_report(AllPass, ApplyJson, Zero, patch_batch, TotalSec, Out),
    (   ReviewGate == @(true)
    ->  pb_review_gate(Repo, Out, DryRunJ, CommitMsg, Rollback,
                       Snapshots, Report0, Report)
    ;   Report = Report0
    ).

%% ---- review-gated batch delivery --------------------------------------

pb_review_gate(Repo, Out, DryRunJ, CommitMsg, Rollback, Snapshots,
               _Report0, Report) :-
    wp_file(Out, 'apply.json', ApplyFile),
    catch(pa_read_json_file(ApplyFile, AJ0), _, fail),
    AJ0 = json(_),
    workflow_review_run(Out, [], RV0),
    RV0 = wp_report(Accepted0, RQ0, _, _, _, _),
    pb_review_summary(RQ0, Accepted0, Summary),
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
        ->  pb_gate_commit(Repo, CommitMsg, AJ0, Rollback, Snapshots, Out,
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
        GitJsonF = InitGitJ,
        rt_git_info(Repo, GitAfterF)
    ),
    wp_json_get(GitAfterF, head, '', HeadA),
    wp_json_get(GitAfterF, branch, '', BranchA),
    wp_json_get(GitAfterF, status, [], StatusA),
    wp_json_get(AJ0, revision_before, '', HeadB),
    wp_json_get(AJ0, branch_before, '', BranchB),
    wp_json_get(AJ0, status_before, [], StatusB),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA,
        StatusB == StatusA
    -> TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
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
    wp_json_replace(A9, target_unchanged, TargetUnchangedJ, A10),
    wp_json_replace(A10, review, Summary, A11),
    wp_json_get(A11, artifacts, json([]), ArtJ0),
    wp_json_replace(ArtJ0, review, 'review.json', ArtJ1),
    wp_json_replace(A11, artifacts, ArtJ1, AJF),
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
    wp_json_get(AJF, tokens, json([calls-0, prompt_tokens-0,
                                   completion_tokens-0, seconds-0]), Zero),
    wp_json_get(AJF, total_seconds, 0, TotalSec),
    Report = wp_report(GatePass, AJF, Zero, patch_batch, TotalSec, Out).

pb_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

pb_gate_commit(Repo, CommitMsg, AJ0, Rollback, Snapshots, Out,
               FinalPass, FinalError, GitJsonF, GitCommittedF,
               RollbackRowsF, RolledBackF, GitAfterF) :-
    wp_json_get(AJ0, files, [], FileRows),
    pa_applied_rows(FileRows, AppliedRows),
    wp_git_before(Repo, WpGitBefore),
    wp_git_finish(Repo, WpGitBefore, CommitMsg, true,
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
        ->  FinalError = 'deferred batch commit failed'
        ;   format(atom(FinalError),
                   'deferred batch commit failed: ~w', [GErr])
        ),
        GitJsonF = GitJson0, GitCommittedF = false,
        (   Rollback == true
        ->  wp_rollback_workspace(Snapshots, Out, RollbackRowsF,
                                  RolledBack0),
            ( RolledBack0 == true -> RolledBackF = true ; RolledBackF = false )
        ;   RollbackRowsF = [], RolledBackF = false
        ),
        rt_git_info(Repo, GitAfterF)
    ).

pb_fail_report(Out, T0, Msg, Report) :-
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
    SourceReview = json([required- @(false), skipped- @(true),
                         pass- @(false), verdict-skipped,
                         failed-0, sources-[]]),
    ApplyJson = json([tool-bugyguard, kind-'patch-batch',
                      pass- @(false), error-Msg,
                      source_runs-[], source_count-0, sources-[],
                      repo-'', apply_dir-'', test_dir-'', workspace-'',
                      dry_run- @(false), work_repo-'',
                      target_workspace-'', target_unchanged- @(false),
                      revision_before-'', revision_after-'',
                      applied- @(false), verified- @(false),
                      files-[], test-TestJson, test_pass- @(false),
                      acceptance-AcceptanceJson,
                      acceptance_pass- @(false),
                      rolled_back- @(false), rollback-[],
                      git-json([]), git_committed- @(false),
                      source_review-SourceReview,
                      source_review_required- @(false),
                      regressions-RegDefault, tokens-Zero,
                      total_seconds-TotalSec,
                      artifacts-json([apply-'apply.json',
                                      report-'report.json',
                                      source_review-'source-review.json',
                                      regressions-'regressions.json'])]),
    wp_write_json_file(Out, 'apply.json', ApplyJson),
    wp_write_json_file(Out, 'report.json', ApplyJson),
    wp_write_json_file(Out, 'source-review.json', SourceReview),
    wp_write_json_file(Out, 'regressions.json', RegDefault),
    Report = wp_report(false, ApplyJson, Zero, patch_batch, TotalSec, Out).

pb_history_append(Options, Report, _Out) :-
    wp_history_file(Options, File),
    (   memberchk(File, [off, no, false])
    ->  true
    ;   Report = wp_report(Pass, Q, _, _, TotalSec, Out),
        get_time(Now),
        wp_tool_version(Version),
        wp_json_get(Q, source_count, 0, SourceCount),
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
        json_codes(json([ts-Now, tool-bugyguard, kind-'patch-batch',
                         version-Version, pass-PJ, source_count-SourceCount,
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
