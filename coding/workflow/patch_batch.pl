%% coding/workflow/patch_batch.pl -- apply a batch of bugyguard source runs atomically.
%%
%% workflow_patch_batch_run(+Spec, +Options, -Report)
%%
%% Spec is a JSON object:
%%   {"runs":["/path/run1","/path/run2", ...], "repo":"/path/target/repo",
%%    "test_cmd":"...", "acceptance":[...], "commit_message":"...",
%%    "rollback_on_failure":true, "dry_run":false, "review_gate":false,
%%    "timeout_ms":120000}
%% "test_cmd" or "acceptance" is required. The three switches have these
%% defaults: without "dry_run": true a batch writes to the target. A switch is
%% true or false, and a field of another type is refused.
%% Entries in "runs" may be strings or objects {"run":"...", "apply_dir":"..."};
%% absent per-run apply_dir is chosen as in patch_apply.pl, by the closure of
%% the source. Every source run is validated and independently reviewed
%% (review_source/require_review, default true) before touching the target.
%% Patches are applied sequentially in an isolated staging clone under
%% <out>/work/repo to prove they compose; a combined changes.patch/patch.json
%% is generated from the clone's base-to-final state. The combined patch is
%% then applied once to the clean target, snapshotted under backup/,
%% verified against staging files, tested/acceptance-checked and optionally
%% committed; on failure the rollback of patch_apply.pl follows. dry_run /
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
    pb_run_dirs(Spec, RunDirs),
    pa_spec_target(Spec, false, Target, DryRunJ),
    pa_take_out_dir(Options, batch, RunDirs, Target, DryRunJ, Out, NoOut),
    (   NoOut \== ''
    ->  Plan = error(NoOut)
    ;   catch(pb_build(Spec, Options, Out, Plan), E,
              ( pb_error_text(E, Msg), Plan = error(Msg) ))
    ->  true
    ;   Plan = error('patch batch preparation failed')
    ),
    (   Plan = error(Err)
    ->  pb_fail_report(Spec, [], Out, T0, Err, ReportIn)
    ;   pb_execute(Plan, Spec, Out, T0, ReportIn)
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    pb_history_append(Options, Report, Out).

%% The source runs that the spec names, for a report or a comparison; [] where
%% the list is refused.
pb_run_dirs(Spec, RunDirs) :-
    (   Spec = json(_), catch(pb_spec_runs(Spec, Entries), _, fail)
    ->  findall(D, ( member(pb_source(_, R, _), Entries), rt_abs_path(R, D) ),
                RunDirs)
    ;   RunDirs = []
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

pb_build(Spec, Options, Out, Plan) :-
    (   Spec = json(_)
    ->  true
    ;   throw(pb_error('patch batch spec must be a JSON object'))
    ),
    pb_spec_runs(Spec, RawEntries),
    pa_spec_repo(Spec, RepoRaw),
    pb_need(RepoRaw \== '', 'patch batch requires "repo"'),
    rt_canonical_path(RepoRaw, Repo),
    pb_need(exists_directory(Repo),
            'target repository directory does not exist'),
    pa_target_git(Repo, GitBefore),
    pa_spec_text(Spec, revision, Rev),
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
    pa_spec_guard(Spec, review_source, require_review, true, ReviewRequired),
    wp_bool_json(ReviewRequired, ReqJ),
    pa_spec_guard(Spec, review_gate, review, false, ReviewGate),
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
    catch(( rt_setup_run_workspace(true, Repo, Out, Repo,
                                  WorkRepo, _CloneOut, _CloneApplyDir) ),
          EClone, ( pb_error_text(EClone, CM),
                    throw(pb_error(CM)) )),
    pb_merged_base_states(Sources, WorkRepo, BaseStates, _MergedRows),
    pb_stage_sources(Sources, Repo, WorkRepo, []),
    %% after the staging: each row says that its patch was applied and verified
    wp_write_json_file(Out, 'sources.json',
        json([source_count-NCount, sources-SourceRows,
              review-json([required-ReqJ, verdict-CombinedVerdict,
                           skipped-CombinedSkipped,
                           pass-CombinedPassJ,
                           passed-CombinedPassed,
                           failed-CombinedFailed])])),
    pb_write_combined_patch(BaseStates, WorkRepo, Repo, Out,
                            CombinedPatchFile, CombinedPatchJson),
    pb_test_dir(Spec, Repo, WorkRepo, Sources, TestRel),
    pa_spec_text(Spec, test_cmd, TestCmd0), wp_test_cmd(TestCmd0, TestCmd),
    pa_spec_text(Spec, commit_message, CommitMsg),
    pa_spec_timeout(Spec, Timeout),
    pa_spec_bool(Spec, rollback_on_failure, true, Rollback),
    pa_spec_guard(Spec, dry_run, preview, false, DryRun),
    wp_bool_json(DryRun, DryRunJ),
    pa_spec_bool(Spec, manifest, false, _),          % workflow_manifest_attach/5 asks it
    catch(rt_acceptance_checks(Spec, Extra0), rt_error(AErr),
          throw(pb_error(AErr))),
    pb_task_id(Spec, TaskId),
    pb_test_exec_dir(Repo, TestRel, TestDir),
    catch(rg_setup(Spec, [target_workspace(TestDir)|Options], Repo, TaskId,
                   TestCmd, Extra0, Extra, RegInfo),
          rg_error(RMsg), throw(pb_error(RMsg))),
    pb_need(( TestCmd \== '' ; Extra \== [] ),
            'patch batch requires "test_cmd" or "acceptance"'),
    rt_setup_acceptance(Out, TestCmd, Extra, TestCmdBundle, AccInfo),
    rt_clear_checks(AccInfo),
    pb_workspace(DryRun, Repo, WorkRepo, Workspace),
    pa_prepare_files(CombinedPatchJson, Workspace, Out,
                     Before, FileRows, BackupRows),
    wp_write_json_file(Out, 'backup.json',
        json([enabled- @(true), snapshots-BackupRows])),
    wp_git_before(Workspace, WpGitBefore),
    Plan = pb_plan(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                   CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                   DryRunJ, TestCmd, TestCmdBundle, AccInfo, CommitMsg,
                   Timeout, Rollback, RegInfo, TaskId, GitBefore,
                   ReviewGateJ, Workspace, WpGitBefore, Before, FileRows).

%% Where the combined patch is applied: in the target, or, for a preview, in
%% the clone once the staged files are out of it, -x: one that git ignores too.
pb_workspace(false, Repo, _WorkRepo, Repo).
pb_workspace(true, _Repo, WorkRepo, WorkRepo) :-
    ignore(rt_git_run(WorkRepo, 'reset --hard HEAD', 0, _)),
    ignore(rt_git_run(WorkRepo, 'clean -fdx', 0, _)).

pb_spec_runs(Spec, Entries) :-
    (   member(Key, [runs, patches]), pa_given(Spec, Key, Runs0)
    ->  Runs = Runs0
    ;   Runs = []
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
        (   Run \== '' -> true
        ;   format(atom(Msg), 'patch batch run entry ~d is empty', [I]),
            throw(pb_error(Msg))
        ),
        ApplyOpt = none
    ;   X = json(_)
    ->  (   wp_json_get(X, run, '', R0), pb_atom(R0, R1), R1 \== ''
        ->  Run = R1
        ;   wp_json_get(X, run_dir, '', R2), pb_atom(R2, R3), R3 \== ''
        ->  Run = R3
        ;   throw(pb_error('patch batch run entry requires "run" or "run_dir"'))
        ),
        (   pa_given(X, apply_dir, _)
        ->  pa_spec_text(X, apply_dir, AD), ApplyOpt = some(AD)
        ;   ApplyOpt = none
        )
    ;   throw(pb_error('patch batch run entries must be strings or objects'))
    ).

pb_sources_loop([], _, _, _, _, [], []).
pb_sources_loop([Entry|Rest], I, Repo, Out, ReviewRequired,
                [Src|Srcs], [Review|Reviews]) :-
    Entry = pb_source(I, RunRaw, ApplyOpt),
    rt_abs_path(RunRaw, RunDir),
    (   exists_directory(RunDir) -> true
    ;   pa_refuse('source ~d: source run directory does not exist', [I])
    ),
    catch(pa_patch_metadata(RunDir, PatchJson, _MetaFile, _PatchCodes),
          pa_error(PM), pa_refuse('source ~d: ~w', [I, PM])),
    (   ApplyOpt = some(ApplyDir0)
    ->  true
    ;   catch(pa_apply_dir(json([]), RunDir, Repo, ApplyDir0),
              pa_error(ADer), throw(pb_error(ADer)))
    ),
    pb_real_dir(Repo, apply_dir, ApplyDir0, ApplyDir, _),
    wp_file(RunDir, 'changes.patch', PatchFile),
    pb_source_review_one(I, RunDir, Out, ReviewRequired, Review),
    Src = pb_source(I, RunDir, ApplyDir, PatchJson, PatchFile),
    I1 is I + 1,
    pb_sources_loop(Rest, I1, Repo, Out, ReviewRequired, Srcs, Reviews).

%% pb_real_dir(+Repo, +Key, +Dir0, -Dir, -Path)
%% The directory of the target that Key names, as it is once every link on its
%% way is followed: one that leaves the target is refused, and the staging
%% clone is never written to through a link to a place outside of it.
pb_real_dir(Repo, _, '', '', Repo) :- !.
pb_real_dir(Repo, Key, Dir0, Dir, Path) :-
    catch(pa_check_rel_dir(Key, Dir0), pa_error(M), throw(pb_error(M))),
    (   catch(rt_resolve_under(Repo, Dir0, Path), _, fail)
    ->  pa_not_in_git(Repo, Key, Dir0, Path),
        (   Path == Repo
        ->  Dir = ''
        ;   atom_concat(Repo, '/', Prefix), atom_concat(Prefix, Dir, Path)
        )
    ;   format(atom(Msg), 'batch ~w escapes target repository', [Key]),
        throw(pb_error(Msg))
    ).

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
            wp_write_json_file(Out, 'source-review.json',
                json([required- @(true), pass- @(false), verdict-rejected,
                      passed-Passed, failed-Failed, sources-[]])),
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

%% Seen holds the files that earlier sources changed. Such a file holds their
%% changes too, so it differs from this source's own copy: there the patch is
%% held to its run (pb_patch_is_own/3). That the patches compose is what git's
%% check says.
pb_stage_sources([], _Repo, _WorkRepo, _Seen).
pb_stage_sources([pb_source(I, RunDir, ApplyDir, PatchJson, PatchFile)|Rest],
                 Repo, WorkRepo, Seen) :-
    pb_staging_dir(WorkRepo, ApplyDir, StagingDir),
    %% an earlier source may have made it; an empty one of the target is not in
    %% the clone
    (   exists_directory(StagingDir) -> true
    ;   pb_staging_dir(Repo, ApplyDir, TargetDir), exists_directory(TargetDir)
    ->  wp_ensure_dir(StagingDir)
    ;   pa_refuse('source ~d: apply_dir does not exist in target repository: ~w', [I, ApplyDir])
    ),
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
        (   member(Row0, Files), wp_json_get(Row0, file, '', F0), pb_atom(F0, F1),
            pb_rel_join(ApplyDir, F1, Rel0), memberchk(Rel0, Seen)
        ->  pb_patch_is_own(I, Files, PatchFile)
        ;   true
        ),
        findall(json([file-File, task-Task, source-Source, target-Target]),
                ( member(Row, Files), Row = json(_),
                  wp_json_get(Row, file, '', File0), pb_atom(File0, File),
                  wp_json_get(Row, task, 1, Task),
                  wp_json_get(Row, path, '', Source0), pb_atom(Source0, Source1),
                  pb_rel_join(ApplyDir, File, Rel),
                  ( memberchk(Rel, Seen) -> Source = '' ; Source = Source1 ),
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
    findall(Rel, ( member(VRow, VerifyRows), wp_json_get(VRow, file, '', F),
                   pb_rel_join(ApplyDir, F, Rel) ), Rels),
    append(Rels, Seen, Seen1),
    pb_stage_sources(Rest, Repo, WorkRepo, Seen1).

%% The files that the source run made are what its patch makes: git can take
%% the patch back from copies of them. Else the patch was edited. Where such a
%% file is gone there is nothing to compare with, as in pa_source_match/5.
pb_patch_is_own(I, Files, PatchFile) :-
    findall(Path-File,
            ( member(Row, Files),
              wp_json_get(Row, file, '', F0), pb_atom(F0, File),
              wp_json_get(Row, path, '', P0), pb_atom(P0, Path)
            ),
            Made),
    (   member(Gone-_, Made), \+ exists_file(Gone)
    ->  true
    ;   c_temp_dir(bugyguard_source, Dir),
        call_cleanup(( forall(member(Path-File, Made),
                              ( wp_file(Dir, File, Copy), pa_copy(Path, Copy) )),
                       pa_git_apply(Dir, PatchFile, reverse_check, Exit, _) ),
                     c_clean_dir(Dir)),
        Exit =:= 0
    ->  true
    ;   format(atom(M), 'source ~d patch differs from the files of its run', [I]),
        throw(pb_error(M))
    ).

pb_staging_dir(WorkRepo, '', WorkRepo) :- !.
pb_staging_dir(WorkRepo, ApplyDir, Dir) :-
    format(atom(Dir), '~w/~w', [WorkRepo, ApplyDir]).

pb_write_combined_patch(BaseStates, WorkRepo, Repo, Out,
                        PatchFile, PatchJson) :-
    findall(entry(Row, Codes),
            ( member(RelState, BaseStates),
              pb_combined_entry(RelState, WorkRepo, Repo, Out,
                                entry(Row, Codes))
            ),
            Entries),
    findall(R, member(entry(R, _), Entries), Files),
    findall(C, member(entry(_, C), Entries), CodeLists),
    append(CodeLists, PatchCodes),
    wp_codes_bytes(PatchCodes, Bytes),
    pb_need(Files \== [], 'batch produced no patch files'),
    wp_file(Out, 'changes.patch', PatchFile),
    write_file_from_codes(PatchFile, PatchCodes),
    wp_file_sha256(PatchFile, PatchSha),
    PatchJson = json([enabled- @(true), path-PatchFile, bytes-Bytes,
                      sha256-PatchSha, files-Files, skipped-[]]),
    wp_write_json_file(Out, 'patch.json', PatchJson).

pb_combined_entry(rel(Rel, OldKind, OldCodes0, Task), WorkRepo, Repo, Out,
                  entry(Row, Codes)) :-
    wp_file(WorkRepo, Rel, SourceFinal),
    pb_need(exists_file(SourceFinal),
            'staged file missing while building combined patch'),
    (   catch(read_file_to_codes(SourceFinal, NewCodes), _, fail)
    ->  true
    ;   throw(pb_error('could not read staged file for combined patch'))
    ),
    %% a copy outside of the clone: a preview applies the combined patch in the
    %% clone, and a file that is compared with itself is always the same
    wp_file(Out, staged, StagedBase),
    wp_file(StagedBase, Rel, SourceCopy),
    wp_ensure_parent_dir(SourceCopy),
    (   write_file_from_codes(SourceCopy, NewCodes) -> true
    ;   pa_refuse('the copy of ~w under staged/ cannot be written', [Rel])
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
                path-SourceCopy, target-TargetPath, diff_chars-Chars]).

%% The staged patches are in the clone, so a directory that they make is there.
pb_test_dir(Spec, Repo, WorkRepo, Sources, TestRel) :-
    (   pa_given(Spec, test_dir, _)
    ->  pa_spec_text(Spec, test_dir, TR0),
        pb_real_dir(Repo, test_dir, TR0, TestRel, _),
        pb_test_exec_dir(WorkRepo, TestRel, TestDir),
        (   exists_directory(TestDir) -> true
        ;   pa_refuse('batch test_dir does not exist: ~w', [TR0])
        )
    ;   findall(AD, member(pb_source(_, _, AD, _, _), Sources), ADs0),
        sort(ADs0, ADs),
        ( ADs = [Only] -> TestRel = Only ; TestRel = '' )
    ).

pb_task_id(Spec, TaskId) :-
    pa_spec_id(Spec, task_id, T0),
    ( T0 \== '' -> TaskId = T0 ; TaskId = batch ).

%% As pa_execute/5 does it.
pb_execute(Plan, Spec, Out, T0, Report) :-
    Plan = pb_plan(Repo, _Sources, _SourceRows, _CombinedSourceReview, _ReqJ,
                   PatchFile, _CombinedPatchJson, _WorkRepo, _TestRel,
                   _DryRunJ, _TestCmd, _TestCmdBundle, _AccInfo, _CommitMsg,
                   _Timeout, Rollback, _RegInfo, _TaskId, GitBefore,
                   _ReviewGateJ, Workspace, _WpGitBefore, Before, FileRows),
    pa_apply_patch(PatchFile, Workspace, FileRows, Before, Done),
    pa_finished(pb_run_plan(Plan, Done, Out, T0, Report), Out, Stop),
    (   Stop == ''
    ->  true
    ;   pa_stopped(Workspace, Repo, GitBefore, Done, Rollback, Out, Stop,
                   Error, Facts),
        pb_fail_report(Spec, Facts, Out, T0, Error, Report)
    ).

pb_run_plan(Plan, Done, Out, T0, Report) :-
    Plan = pb_plan(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                   CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                   DryRunJ, TestCmd, TestCmdBundle, AccInfo, CommitMsg,
                   Timeout, Rollback, RegInfo, TaskId, GitBefore,
                   ReviewGateJ, Workspace, WpGitBefore, _Before0, _FileRows),
    Done = done(Applied, Verified, _ApplyError, FileRowsOut, Before),
    (   ( ReviewGateJ == @(true) ; DryRunJ == @(true) )
    ->  DeliveryCommitMsg = ''
    ;   DeliveryCommitMsg = CommitMsg
    ),
    pb_deliver(Done, Workspace, WpGitBefore, TestRel, TestCmd, TestCmdBundle,
               AccInfo, DeliveryCommitMsg, ReviewGateJ, Timeout, Rollback,
               Out, Error, TestJson, TestPass, AcceptanceJson, AccPassJ,
               GitJson, GitCommitted, RollbackRows, RolledBack, AllPass),
    pb_finalize(Repo, Sources, SourceRows, CombinedSourceReview, ReqJ,
                CombinedPatchFile, CombinedPatchJson, WorkRepo, TestRel,
                DryRunJ, TestCmd, AccInfo, RegInfo, TaskId, GitBefore,
                Out, T0, Applied, Verified, Error, FileRowsOut, TestJson,
                TestPass, AcceptanceJson, AccPassJ, GitJson, GitCommitted,
                RollbackRows, RolledBack, Before, Workspace, AllPass,
                Rollback, CommitMsg, ReviewGateJ, Report).

%% What follows the apply, in the target or in the clone of a preview, whose
%% CommitMsg is ''.
pb_deliver(Done, Workspace, WpGitBefore, TestRel, TestCmd, TestCmdBundle,
           AccInfo, CommitMsg, ReviewGateJ, Timeout, Rollback,
           Out, Error, TestJson, TestPass, AcceptanceJson, AccPassJ,
           GitJson, GitCommitted, RollbackRows, RolledBack, AllPass) :-
    Done = done(Applied, Verified, Error0, FileRowsOut, Before),
    pb_test_exec_dir(Workspace, TestRel, TestDir),
    pb_after_apply(Applied, Verified, Error0, FileRowsOut, TestCmd,
                   TestCmdBundle, AccInfo, TestDir, Timeout, Out,
                   TestJson, TestPass, AcceptanceJson, AccPassJ, ApplyOk),
    ( ApplyOk == true, TestPass == true, AccPassJ == @(true)
    -> TestsOk = true
    ;   TestsOk = false
    ),
    pa_still_verified(ApplyOk, TestsOk, ReviewGateJ, FileRowsOut, Error0,
                      BasePass, BaseError),
    ( ApplyOk == true -> pa_applied_rows(FileRowsOut, AppliedRows)
    ; AppliedRows = [] ),
    pa_settled(Before, Settled),
    wp_git_finish(Workspace, WpGitBefore, CommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    pa_commit_verdict(BasePass, GitPass, GitCommitted, GitJson, BaseError,
                      AllPass, Error),
    (   Rollback == true, AllPass == false, GitCommitted == false,
        Applied \== false
    ->  pa_after_commit(GitJson, Before, Settled, Back),
        pa_rollback(Workspace, Back, Out, RollbackRows, RolledBack)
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
            RollbackRows, RolledBack, Before, Workspace, AllPass,
            Rollback, CommitMsg, ReviewGate, Report) :-
    pb_test_exec_dir(Repo, TestRel, TargetTestDir),
    FakeRunInfo = json([regression-RegInfo, target_workspace-TargetTestDir]),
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
    pa_git_state(GitBefore, HeadB, BranchB, StatusB),
    pa_git_state(GitAfter, HeadA, BranchA, StatusA),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA,
        StatusB == StatusA
    ->  TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
    wp_bool_json(AllPass, PassJ),
    ( Applied == true -> AppliedJ = @(true) ; AppliedJ = @(false) ),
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
                 staged-'staged/',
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
    wp_bool_json(Rollback, RequestedJ),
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
                       Before, Report0, Report)
    ;   Report = Report0
    ).

%% ---- review-gated batch delivery --------------------------------------

pb_review_gate(Repo, Out, DryRunJ, CommitMsg, Rollback, Before,
               _Report0, Report) :-
    wp_file(Out, 'apply.json', ApplyFile),
    catch(pa_read_json_file(ApplyFile, AJ0), _, fail),
    AJ0 = json(_),
    workflow_review_run(Out, [], RV0),
    wrv_keep_gate_review(Out),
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
        ->  pb_gate_commit(Repo, CommitMsg, AJ0, Rollback, Before, Out,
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
        ->  %% the snapshots are the workspace's: in a preview the clone's
            wp_json_get(AJ0, workspace, Repo, GateDir),
            pa_rollback(GateDir, Before, Out, RollbackRowsF, RolledBackF)
        ;   RollbackRowsF = InitRollRows,
            ( InitRollJ == @(true) -> RolledBackF = true ; RolledBackF = false )
        ),
        GitJsonF = InitGitJ,
        rt_git_info(Repo, GitAfterF)
    ),
    pa_git_state(GitAfterF, HeadA, BranchA, StatusA),
    pa_target_unchanged(AJ0, HeadA, BranchA, StatusA, TargetUnchangedJ),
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
    wp_bool_json(Rollback, ReqFJ),
    wp_write_json_file(Out, 'apply.json', AJF),
    wp_write_json_file(Out, 'report.json', AJF),
    wp_write_json_file(Out, 'git.json', GitJsonF),
    wp_write_json_file(Out, 'rollback.json',
        json([requested-ReqFJ, rolled_back-RBJ, rows-RollbackRowsF])),
    workflow_review_run(Out, [], RVFinal),
    RVFinal = wp_report(FinalAccepted, RQFinal, _, _, _, _),
    pa_final_verdict(FinalPass, FinalAccepted, RQFinal, Rollback, Before,
                     Out, AJF, GatePass, AJG),
    wp_json_get(AJF, tokens, json([calls-0, prompt_tokens-0,
                                   completion_tokens-0, seconds-0]), Zero),
    wp_json_get(AJF, total_seconds, 0, TotalSec),
    Report = wp_report(GatePass, AJG, Zero, patch_batch, TotalSec, Out).

pb_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

pb_gate_commit(Repo, CommitMsg, AJ0, Rollback, Before, Out,
               FinalPass, FinalError, GitJsonF, GitCommittedF,
               RollbackRowsF, RolledBackF, GitAfterF) :-
    wp_json_get(AJ0, files, [], FileRows),
    pa_applied_rows(FileRows, AppliedRows),
    pa_settled(Before, Settled),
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
        ->  pa_after_commit(GitJson0, Before, Settled, Back),
            pa_rollback(Repo, Back, Out, RollbackRowsF, RolledBackF)
        ;   RollbackRowsF = [], RolledBackF = false
        ),
        rt_git_info(Repo, GitAfterF)
    ).

%% As pa_fail_report/6.
pb_fail_report(Spec, Facts, Out, T0, Msg, Report) :-
    pa_spec_target(Spec, false, Repo, DryRunJ),
    pb_run_dirs(Spec, RunDirs), length(RunDirs, NRuns),
    get_time(T1),
    Total0 is T1 - T0,
    TotalSec is round(Total0 * 1000) / 1000,
    Zero = json([calls-0, prompt_tokens-0, completion_tokens-0, seconds-0]),
    pa_fail_test(Spec, Repo, TestJson),
    AcceptanceJson = json([configured- @(false), checks-[], count-0,
                           passed-0, failed-0, pass- @(false)]),
    RegDefault = json([enabled- @(false), file-'', loaded-0,
                       added-0, checks-[], recorded-0,
                       recorded_commands-[]]),
    pa_fail_source_review(Spec, Out, SourceReview, ReqJ),
    ApplyJson0 = json([tool-bugyguard, kind-'patch-batch',
                      pass- @(false), error-Msg,
                      source_runs-RunDirs, source_count-NRuns, sources-[],
                      repo-Repo, apply_dir-'', test_dir-'', workspace-'',
                      dry_run-DryRunJ, work_repo-'',
                      target_workspace-'', target_unchanged- @(true),
                      revision_before-'', revision_after-'',
                      applied- @(false), verified- @(false),
                      files-[], test-TestJson, test_pass- @(false),
                      acceptance-AcceptanceJson,
                      acceptance_pass- @(false),
                      rolled_back- @(false), rollback-[],
                      git-json([]), git_committed- @(false),
                      source_review-SourceReview,
                      source_review_required-ReqJ,
                      regressions-RegDefault, tokens-Zero,
                      total_seconds-TotalSec,
                      artifacts-json([apply-'apply.json',
                                      report-'report.json',
                                      source_review-'source-review.json',
                                      regressions-'regressions.json'])]),
    foldl(wp_put_field, Facts, ApplyJson0, ApplyJson),
    pa_fail_files(Out, ['apply.json'-ApplyJson, 'report.json'-ApplyJson,
                        'source-review.json'-SourceReview,
                        'regressions.json'-RegDefault]),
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
        wp_commit_hash(GC, GJ, CommitHash),
        wp_json_get(Q, regressions, json([]), RegJ),
        wp_json_get(RegJ, loaded, 0, RegLoaded),
        wp_json_get(RegJ, added, 0, RegAdded),
        wp_json_get(RegJ, recorded, 0, RegRecorded),
        wp_bool_json(Pass, PJ),
        ZeroT = json([calls-0, prompt_tokens-0, completion_tokens-0,
                      seconds-0]),
        Entry = json([ts-Now, tool-bugyguard, kind-'patch-batch',
                         version-Version, pass-PJ, source_count-SourceCount,
                         repo-Repo, test_pass-TP, rolled_back-RB,
                         git_committed-GC, dry_run-DR,
                         target_unchanged-TU, commit_hash-CommitHash,
                         regressions_loaded-RegLoaded,
                         regressions_added-RegAdded,
                         regressions_recorded-RegRecorded,
                         tokens-ZeroT, seconds-TotalSec,
                         artifacts-Out]),
        wp_history_put(File, Entry)
    ).
