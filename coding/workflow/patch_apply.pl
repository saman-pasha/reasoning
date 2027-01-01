%% coding/workflow/patch_apply.pl -- apply a bugyguard changes.patch safely.
%%
%% workflow_patch_apply(+Spec, +Options, -Report)
%%
%% Spec is a JSON object:
%%   {"run":"/path/to/bugyguard/run", "repo":"/path/to/target/repo",
%%    "apply_dir":"optional/relative", "test_cmd":"...",
%%    "acceptance":[...], "commit_message":"...",
%%    "rollback_on_failure":true, "dry_run":true,
%%    "review_source":true, "review_gate":true,
%%    "timeout_ms":120000}
%% "test_cmd" or "acceptance" is required. The four switches have these
%% defaults; a switch is true or false, and a field of another type is refused.
%% The source run must contain changes.patch and patch.json (enabled, with
%% files). Patch paths apply under apply_dir, which defaults to the source
%% repo-task closure's patch_apply_dir, to the apply_dir of a source that is an
%% apply itself, or to the repo root. The target must be
%% a clean git repository. Files touched by the patch are snapshotted under
%% backup/; the patch is checked with git apply --check, applied, verified
%% against source files when available, tested/acceptance-checked, optionally
%% committed, and rolled back on failure when requested, also where the run
%% stops before its closure is written. A rollback leaves a file that somebody
%% changed after the patch was applied. Closure artifacts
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
    pa_spec_run(Spec, Run),
    pa_spec_target(Spec, true, Target, DryRunJ),
    pa_take_out_dir(Options, apply, [Run], Target, DryRunJ, Out, NoOut),
    (   NoOut \== ''
    ->  Plan = error(NoOut)
    ;   catch(pa_build_plan(Spec, Options, Out, Plan), E0,
              ( pa_error_text(E0, Msg), Plan = error(Msg) ))
    ->  true
    ;   Plan = error('patch apply preparation failed')
    ),
    (   Plan = error(Err)
    ->  pa_fail_report(Spec, [], Out, T0, Err, ReportIn)
    ;   pa_execute(Plan, Spec, Out, T0, ReportIn)
    ),
    workflow_manifest_attach(Spec, Options, Out, ReportIn, Report),
    pa_history_append(Options, Report, Out).

%% pa_take_out_dir(+Options, +Kind, +Runs, +Repo, +DryRunJ, -Out, -Why)
%% The directory of the artifacts is made, and those of an earlier apply in it
%% go: what this run does not write must not read as its own. Where it cannot
%% be used, Out is '', nothing is written there, and Why has the reason.
pa_take_out_dir(Options, Kind, Runs, Repo, DryRunJ, Out, Why) :-
    catch(( pa_out_dir(Options, Kind, Out0),
            pa_out_is_free(Out0, Runs, Repo, DryRunJ),
            wp_ensure_dir(Out0),
            (   exists_directory(Out0), access_file(Out0, write) -> true
            ;   pa_refuse('the artifact directory cannot be written: ~w', [Out0])
            ),
            wp_keep_backups(Out0), pa_forget_last_apply(Out0),
            wp_forget_manifest(Out0), wp_forget_reviews(Out0) ), E, true),
    (   var(E) -> Out = Out0, Why = ''
    ;   Out = '', pa_error_text(E, Why)
    ).

%% The caller's directory, or a new one that no other run has. Absolute,
%% because `git -C TARGET' reads the patch of this directory.
pa_out_dir(Options, Kind, Out) :-
    wp_opt(Options, out, '', Out0),
    (   Out0 == ''
    ->  wp_ensure_dir('coding/workflow/runs'),
        get_time(T), Ti is round(T),
        format(atom(Base), 'coding/workflow/runs/~w-~d', [Kind, Ti]),
        wp_fresh_dir(Base, 0, Out1)
    ;   Out1 = Out0
    ),
    absolute_file_name(Out1, Out).

%% The artifacts would write over the evidence of a source run or of another
%% run, over files of the target, or over a file of the user that has the name
%% of an artifact: the spec itself may be an apply.json. Those of a preview,
%% which leaves the target as it is, do not lie in it where git sees them.
pa_out_is_free(Out, Runs, Repo, DryRunJ) :-
    (   member(Run, Runs), wp_same_dir(Run, Out)
    ->  pa_refuse('the artifact directory is the directory of a source run', [])
    ;   Repo \== '', exists_directory(Repo), exists_directory(Out),
        rt_canonical_path(Out, Real), codegen_shell_quote(Real, QOut),
        format(atom(Args), 'ls-files -- ~w', [QOut]),
        wp_git_run(Repo, Args, 0, Tracked), Tracked \== ''
    ->  pa_refuse('the artifact directory has files of the target repository: ~w', [Out])
    ;   member(Name, ['apply.json', 'report.json']),
        wp_file(Out, Name, File), exists_file(File),
        \+ pa_is_closure(File)
    ->  pa_refuse('no apply wrote ~w: name another artifact directory', [File])
    ;   \+ pa_own_dir(Out), findall(N, pa_in_the_way(Out, N), Names), Names \== []
    ->  atomic_list_concat(Names, ', ', Text),
        pa_refuse('the artifact directory has files that this tool did not write: ~w: name another one', [Text])
    ;   DryRunJ == @(true), exists_directory(Repo), rt_out_in_repo(Out, Repo)
    ->  pa_refuse('a preview leaves the target as it is: name an artifact directory outside of it, or one that git ignores', [])
    ;   true
    ).

%% A run of this tool was in the directory: its closure is there (an apply.json
%% or a report.json that is none was refused before this, and an empty one is
%% what a full disk left), or, of one that was stopped, its backup.json or the
%% source review that it began with.
pa_own_dir(Out) :-
    member(N, ['apply.json', 'report.json']), wp_file(Out, N, File),
    exists_file(File), !.
pa_own_dir(Out) :- rt_own_closure(Out), !.
pa_own_dir(Out) :-
    wp_file(Out, 'source-review.json', File), wp_read_json_file(File, J),
    \+ wp_json_get(J, pass, none, none).

pa_in_the_way(Out, N) :-
    pa_artifact_names(Ns), member(N, Ns),
    \+ memberchk(N, ['apply.json', 'report.json']),  % asked before this
    wp_file(Out, N, File), exists_file(File), \+ rt_own_json(File).
pa_in_the_way(Out, backup) :-
    wp_file(Out, backup, Dir), exists_directory(Dir).

%% An empty file is what a full disk leaves of one.
pa_is_closure(File) :-
    (   size_file(File, 0)
    ->  true
    ;   catch(pa_read_json_file(File, J), _, fail), J = json(_),
        wp_json_get(J, kind, '', Kind),
        memberchk(Kind, ['patch-apply', 'patch-batch'])
    ).

pa_refuse(Format, Args) :-
    format(atom(Msg), Format, Args), throw(pa_error(Msg)).

%% With no apply.json the directory is new, or a run was killed in it. Its
%% changes.patch can still take its patch out and stays; its review would read
%% as one of this run. So it is where the apply.json has no patch: it is of a
%% run that was refused there since.
pa_forget_last_apply(Out) :-
    wp_file(Out, 'apply.json', ApplyFile),
    (   exists_file(ApplyFile)
    ->  (   wp_read_json_file(ApplyFile, J), wp_json_get(J, patch, none, none)
        ->  Kept = ['changes.patch', 'patch.json', 'backup.json']
        ;   Kept = []
        ),
        directory_files(Out, Names0),
        findall(N, ( member(N, Names0), pa_apply_artifact(N), \+ memberchk(N, Kept) ), Names)
    ;   Names = ['source-review.json']
    ),
    findall(F, ( member(N, Names), wp_file(Out, N, F) ), Files),
    rt_delete_files(Files).

pa_artifact_names(['apply.json', 'report.json', 'sources.json',
                   'source-review.json', 'regressions.json', 'tests.json',
                   'tests.log', 'acceptance.json', 'git.json',
                   'rollback.json', 'backup.json', 'patch.json',
                   'changes.patch', 'review.json', 'gate_review.json']).

pa_apply_artifact(N) :- pa_artifact_names(Ns), memberchk(N, Ns), !.
pa_apply_artifact(N) :-
    sub_atom(N, 0, _, _, 'source-review-'), !.

pa_error_text(pa_error(Msg), Msg) :- !.
pa_error_text(rt_error(Msg), Msg) :- !.
pa_error_text(wp_bad_paths(Msg), Msg) :- !.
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

%% The source run and the target as the spec names them; '' for none.
pa_spec_run(Spec, Run) :- pa_spec_first(Spec, run, run_dir, Run).

pa_spec_repo(Spec, Repo) :- pa_spec_first(Spec, repo, repository, Repo).

pa_spec_first(json(Pairs), Key1, Key2, A) :- !,
    pa_spec_atom(json(Pairs), Key1, '', A1),
    ( A1 == '' -> pa_spec_atom(json(Pairs), Key2, '', A) ; A = A1 ).
pa_spec_first(_, _, _, '').

pa_build_plan(Spec, Options, Out, Plan) :-
    ( Spec = json(_) -> true
    ; throw(pa_error('patch apply spec must be a JSON object')) ),
    pa_spec_run(Spec, RunRaw),
    pa_need(RunRaw \== '', 'patch apply requires "run"'),
    rt_abs_path(RunRaw, RunDir),
    pa_need(exists_directory(RunDir), 'source run directory does not exist'),
    pa_spec_repo(Spec, RepoRaw),
    pa_need(RepoRaw \== '', 'patch apply requires "repo"'),
    rt_canonical_path(RepoRaw, Repo),
    pa_need(exists_directory(Repo), 'target repository directory does not exist'),
    pa_patch_metadata(RunDir, PatchJson, _PatchMetaFile, PatchCodes),
    pa_apply_dir(Spec, RunDir, Repo, ApplyDir),
    pa_check_rel_dir(apply_dir, ApplyDir),
    (   ApplyDir == ''
    ->  TargetDir = Repo
    ;   catch(rt_resolve_under(Repo, ApplyDir, TargetDir), _,
              throw(pa_error('apply_dir escapes target repository')))
    ),
    pa_not_in_git(Repo, apply_dir, ApplyDir, TargetDir),
    (   exists_directory(TargetDir) -> true          % the source run may have named it
    ;   pa_refuse('apply_dir does not exist in target repository: ~w', [ApplyDir])
    ),
    pa_target_git(Repo, GitBefore),
    pa_spec_text(Spec, revision, Rev),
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
    pa_spec_text(Spec, test_cmd, TestCmd0), wp_test_cmd(TestCmd0, TestCmd),
    pa_spec_text(Spec, commit_message, CommitMsg),
    pa_spec_timeout(Spec, Timeout),
    pa_spec_bool(Spec, rollback_on_failure, true, Rollback),
    pa_spec_guard(Spec, dry_run, preview, true, DryRun),
    wp_bool_json(DryRun, DryRunJ),
    pa_spec_bool(Spec, manifest, false, _),          % workflow_manifest_attach/5 asks it
    catch(rt_acceptance_checks(Spec, ExtraChecks0), rt_error(EMsg),
          throw(pa_error(EMsg))),
    pa_task_id(Spec, RunDir, TaskId),
    catch(rg_setup(Spec, [target_workspace(TargetDir)|Options], Repo, TaskId,
                   TestCmd, ExtraChecks0, ExtraChecks, RegInfo),
          rg_error(RMsg), throw(pa_error(RMsg))),
    pa_need(( TestCmd \== '' ; ExtraChecks \== [] ),
            'patch apply requires "test_cmd" or "acceptance"'),
    rt_setup_acceptance(Out, TestCmd, ExtraChecks, TestCmdBundle, AccInfo),
    rt_clear_checks(AccInfo),
    pa_spec_guard(Spec, review_source, require_review, true, ReviewRequired),
    pa_source_review(RunDir, Out, ReviewRequired,
                     SourceReviewJson, ReqJ),
    pa_spec_guard(Spec, review_gate, review, true, ReviewGate),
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
                     Before, FileRows, BackupRows),
    BackupJson = json([enabled- @(true), snapshots-BackupRows]),
    wp_write_json_file(Out, 'backup.json', BackupJson),
    wp_git_before(ApplyTargetDir, WpGitBefore),
    Plan = pa_plan(RunDir, Repo, ApplyDir, ApplyTargetDir, PatchJson,
                   PatchFileOut, GitBefore, WpGitBefore, Before, FileRows,
                   TestCmd, TestCmdBundle, AccInfo, CommitMsg, Timeout,
                   Rollback, SourceReviewJson, ReqJ, RegInfo, TaskId,
                   ReviewGateJ, DryRunJ, WorkRepo, TargetWorkspace).

%% The state of the target in git, or git's own words why it has none: no
%% commit yet, a repository of another user.
pa_target_git(Repo, Git) :-
    (   catch(rt_git_info(Repo, Git0), _, fail)
    ->  Git = Git0
    ;   rt_git_why(Repo, Why),
        pa_refuse('target is not a git repository with a commit: ~w', [Why])
    ).

%% In git's own directory git shows no change, and it runs what stands there.
%% Path is Dir with every link followed.
pa_not_in_git(Repo, Key, Dir, Path) :-
    (   atom_concat(Repo, Rel0, Path), atom_concat(Rel0, '/', Rel1),
        downcase_atom(Rel1, Rel), sub_atom(Rel, _, _, _, '/.git/')
    ->  pa_refuse('~w is in the directory of git itself: ~w', [Key, Dir])
    ;   true
    ).

pa_task_id(Spec, RunDir, TaskId) :-
    pa_spec_id(Spec, task_id, T0),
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

%% A switch of the spec; null is `not given'. A value that is neither true nor
%% false is refused: read as false, "dry_run": 1 would write to the target.
pa_spec_bool(Spec, Key, Default, B) :-
    (   pa_given(Spec, Key, V)
    ->  (   memberchk(V, [@(true), true, on, yes]) -> B = true
        ;   memberchk(V, [@(false), false, off, no]) -> B = false
        ;   format(atom(Msg), '"~w" must be true or false, not ~w', [Key, V]),
            throw(pa_error(Msg))
        )
    ;   B = Default
    ).

pa_given(Spec, Key, V) :- rt_present(Spec, Key, V), V \== @(null).

%% A text of the spec, '' for none. A value that is no text is refused: read
%% as '', "test_cmd": ["pytest"] would be no test, "revision": 1234567 no
%% guard and "apply_dir": 5 the root.
pa_spec_text(Spec, Key, A) :-
    (   pa_given(Spec, Key, V)
    ->  (   ( atom(V) ; string(V) ) -> pa_atom_value(V, A)
        ;   pa_refuse('"~w" must be a text, not ~w', [Key, V])
        )
    ;   A = ''
    ).

%% A number is an id, as the history's filter reads it.
pa_spec_id(Spec, Key, Id) :-
    (   pa_given(Spec, Key, V), number(V) -> rg_spec_id(Spec, Key, '', Id)
    ;   pa_spec_text(Spec, Key, Id)
    ).

%% The limit of the tests. A value that is none is refused: read as not given,
%% it would be the default.
pa_spec_timeout(Spec, Timeout) :-
    (   member(Key, [timeout_ms, test_timeout]), pa_given(Spec, Key, V),
        \+ ( integer(V), V > 0 )
    ->  pa_refuse('"~w" must be a whole number of ms above 0, not ~w', [Key, V])
    ;   rt_spec_timeout(Spec, Timeout)
    ).

%% A guard of the target that has two names, as dry_run and preview. It is on
%% where one of them says so, off where one says so and the other does not
%% say the contrary, and with neither it is the default.
pa_spec_guard(Spec, Name1, Name2, Default, B) :-
    pa_spec_bool(Spec, Name1, none, B1),
    pa_spec_bool(Spec, Name2, none, B2),
    (   memberchk(true, [B1, B2]) -> B = true
    ;   memberchk(false, [B1, B2]) -> B = false
    ;   B = Default
    ).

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
    (   EnabledJ == @(true), Skipped == [],
        is_list(Files), Files \== [],
        forall(member(Row, Files),
               ( Row = json(_),
                 wp_json_get(Row, file, '', File),
                 atom(File), File \== ''
               )),
        wp_patch_bytes_ok(PatchJson, PatchCodes),
        wp_json_get(PatchJson, sha256, '', Sha),
        ( Sha == '' -> true ; wp_codes_sha256(PatchCodes, Sha) ),
        pa_patch_paths_ok(PatchFile, Files)
    ->  true
    ;   throw(pa_error('source patch is disabled, empty or malformed'))
    ).

%% The files that git will touch, as git itself reads the patch, are the files
%% of patch.json, and each section writes a regular file: a deletion, a
%% rename, a mode change, a link and a header with another prefix than b/ are
%% sections too, and the tool writes none of them.
pa_patch_paths_ok(PatchFile, Files) :-
    findall(File, ( member(Row, Files), Row = json(_),
                    wp_json_get(Row, file, '', File) ), Meta0),
    sort(Meta0, Meta),
    codegen_shell_quote(PatchFile, QPatch),
    format(atom(NumCmd), 'git -C / apply --numstat -z ~w 2>/dev/null',
           [QPatch]),
    proc_run(NumCmd, 60000, NumCodes, 0),
    wrv_nul_names(NumCodes, Entries),                % ADDED tab DELETED tab FILE
    findall(File, ( member(Entry, Entries),
                    atomic_list_concat([_, _|Parts], '\t', Entry),
                    atomic_list_concat(Parts, '\t', File) ), Touched0),
    sort(Touched0, Touched),
    Meta == Touched,
    format(atom(SumCmd), 'git -C / apply --summary ~w 2>/dev/null', [QPatch]),
    proc_run(SumCmd, 60000, SumCodes, 0),
    atom_codes(SumText, SumCodes),
    rt_lines(SumText, SumLines),
    forall(member(L, SumLines),
           ( sub_atom(L, 0, _, _, ' create '),
             \+ sub_atom(L, 0, _, _, ' create mode 12'),
             \+ sub_atom(L, 0, _, _, ' create mode 16') )).

pa_read_json_file(File, Json) :-
    read_file_to_codes(File, Codes),
    atom_codes(Atom, Codes),
    json_parse(Atom, Json).

%% The patch of a source that is an apply itself is of the directory where that
%% one was applied. Its closure stands before a task.json, as for the review.
%% A target can be a directory of its repository itself: in another clone of
%% the source's repository, one that knows its revision, the patch goes to the
%% same place, and in any other one as far below `repo' as the source had it.
pa_apply_dir(Spec, RunDir, Repo, ApplyDir) :-
    (   pa_given(Spec, apply_dir, _)
    ->  pa_spec_text(Spec, apply_dir, ApplyDir)
    ;   member(Name, ['apply.json', 'task.json']),
        wp_file(RunDir, Name, File), exists_file(File),
        catch(pa_read_json_file(File, J), _, fail), J = json(_)
    ->  pa_patch_dir(Name, J, Below, FromRoot),
        pa_way_to(Repo, Way), atom_concat(FromRoot, '/', F),
        (   Way == '' -> ApplyDir = FromRoot
        ;   atom_concat(Way, D, F), pa_knows_revision(Repo, J)
        ->  ( atom_concat(ApplyDir, '/', D) -> true ; ApplyDir = '' )
        ;   ApplyDir = Below
        )
    ;   ApplyDir = ''
    ).

%% pa_patch_dir(+Name, +Closure, -Below, -FromRoot): the directory of a run's
%% patch, from the `repo' that the run had and from git's root.
pa_patch_dir('apply.json', J, Below, FromRoot) :-
    pa_spec_atom(J, apply_dir, '', Below), pa_spec_atom(J, repo, '', Repo),
    pa_way_to(Repo, Way), atom_concat(Way, Below, F),
    ( atom_concat(FromRoot, '/', F) -> true ; FromRoot = F ).
pa_patch_dir('task.json', J, Below, FromRoot) :-
    pa_spec_atom(J, patch_apply_dir, '', FromRoot),
    pa_spec_atom(J, repository, '', Repo), pa_spec_atom(J, target_workspace, '', Dir),
    (   ( FromRoot == '' ; Dir == Repo ) -> Below = ''
    ;   atom_concat(Repo, '/', Repo1), atom_concat(Repo1, Below, Dir) -> true
    ;   Below = FromRoot
    ).

%% `src/' for the directory src of a repository, '' for its root and for none.
pa_way_to(Dir, Way) :-
    ( exists_directory(Dir), wp_git_rev(Dir, '--show-prefix', Way) -> true ; Way = '' ).

pa_knows_revision(Repo, J) :-
    pa_spec_atom(J, revision_before, '', Rev),
    atom_concat(Rev, '^{commit}', Commit), codegen_shell_quote(Commit, Q),
    atom_concat('cat-file -e ', Q, Args), wp_git_run(Repo, Args, 0, _).

pa_check_rel_dir(_, '') :- !.
pa_check_rel_dir(_, Rel) :-
    atom(Rel), Rel \== '',
    \+ sub_atom(Rel, 0, 1, _, '/'),
    atomic_list_concat(Parts, '/', Rel),
    Parts \== [],
    forall(member(Part, Parts),
           ( Part \== '', Part \== '.', Part \== '..' )),
    \+ sub_atom(Rel, _, 1, _, '\\'),
    !.
pa_check_rel_dir(Key, Rel) :-
    pa_refuse('~w must be a safe relative path: ~w', [Key, Rel]).

%% before(Snapshots, NewDirs) is what a rollback needs: each file that the
%% patch writes as it is now, and the directories that it will have to make.
pa_prepare_files(PatchJson, TargetDir, Out, before(Snapshots, NewDirs),
                 FileRows, BackupRows) :-
    wp_json_get(PatchJson, files, [], Files),
    findall(snap(Snap, FileRow, BackupRow),
            ( member(Row, Files),
              pa_prepare_file(Row, TargetDir, Out, Snap, FileRow, BackupRow)
            ),
            Rows0),
    findall(S, ( member(snap(S, _, _), Rows0) ), Snapshots),
    findall(D, ( member(snap(Path, missing, _, _), Snapshots),
                 pa_missing_dir(Path, D) ), Dirs),
    sort(0, @>=, Dirs, NewDirs),                     % a/b before a
    findall(F, ( member(snap(_, F, _), Rows0) ), FileRows),
    findall(B, ( member(snap(_, _, B), Rows0) ), BackupRows).

pa_missing_dir(Path, D) :-
    file_directory_name(Path, Parent), \+ exists_directory(Parent),
    ( D = Parent ; pa_missing_dir(Parent, D) ).

%% The bytes of a file, its mode and its times.
pa_copy(From, To) :-
    exists_file(From), \+ exists_directory(To),
    wp_ensure_parent_dir(To),
    codegen_shell_quote(From, QFrom), codegen_shell_quote(To, QTo),
    format(atom(Cmd), 'cp -pf -- ~w ~w 2>&1', [QFrom, QTo]),
    catch(proc_run(Cmd, 60000, _, 0), _, fail).

pa_prepare_file(Row, TargetDir, Out, Snap, FileRow, BackupRow) :-
    wp_json_get(Row, file, '', File),
    wp_json_get(Row, task, 1, Task),
    wp_json_get(Row, path, '', Source0),
    pa_atom_value(Source0, Source),
    catch(rt_resolve_under(TargetDir, File, Target), _,
          throw(pa_error('patch file escapes target repository'))),
    (   exists_file(Target)
    ->  (   catch(read_file_to_codes(Target, OldCodes), _, fail)
        ->  pa_backup_path(Out, File, BackupPath),
            (   pa_copy(Target, BackupPath) -> true
            ;   pa_refuse('the copy of ~w under backup/ cannot be written', [File])
            ),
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
        %% the patch may have a second section for a file that it adds
        wp_json_get(Row, old, added, Old),
        ( Old == modified -> Action = modified ; Action = added ),
        BackupRow = json([file-File, target-Target, action-Action,
                          status-missing, backup-''])
    ),
    FileRow = json([task-Task, file-File, target-Target,
                    source-Source, action-Action]).

pa_backup_path(Out, File, Path) :-
    wp_file(Out, 'backup', Base), wp_file(Base, File, Path).

%% The patch is applied before anything that can stop: what ends the rest of
%% the run then finds Done, which has what a rollback needs.
pa_execute(Plan, Spec, Out, T0, Report) :-
    Plan = pa_plan(_RunDir, Repo, _ApplyDir, TargetDir, _PatchJson,
                   PatchFile, GitBefore, _WpGitBefore, Before, FileRows,
                   _TestCmd, _TestCmdBundle, _AccInfo, _CommitMsg, _Timeout,
                   Rollback, _SourceReviewJson, _ReqJ, _RegInfo, _TaskId,
                   _ReviewGateJ, _DryRunJ, _WorkRepo, _TargetWorkspace),
    pa_apply_patch(PatchFile, TargetDir, FileRows, Before, Done),
    pa_finished(pa_run_plan(Plan, Done, Out, T0, Report), Out, Stop),
    (   Stop == ''
    ->  true
    ;   pa_stopped(TargetDir, Repo, GitBefore, Done, Rollback, Out, Stop,
                   Error, Facts),
        pa_fail_report(Spec, Facts, Out, T0, Error, Report)
    ).

%% pa_finished(:Goal, +Out, -Stop): '' where Goal comes to its end, else what
%% is known of the reason. A file that cannot be written is a goal that fails.
pa_finished(Goal, Out, Stop) :-
    (   catch(Goal, E, true)
    ->  ( var(E) -> Stop = '' ; pa_error_text(E, Stop) )
    ;   format(atom(Stop), 'can ~w be written?', [Out])
    ).

%% pa_stopped(+Dir, +Repo, +GitBefore, +Done, +Rollback, +Out, +Stop, -Error, -Facts)
%% The run stopped after the patch was applied and before its closure was
%% written: a full disk, an artifact directory that is gone. The files go back
%% where that was asked for, unless a new commit holds them, and Facts are
%% what the report then says of the target.
pa_stopped(Dir, Repo, GitBefore, Done, Rollback, Out, Stop, Error, Facts) :-
    Done = done(Applied, Verified, _, FileRows, Before),
    findall(F, ( member(Row, FileRows), wp_json_get(Row, file, '', F) ), Files),
    pa_git_state(GitBefore, HeadB, BranchB, StatusB),
    pa_git_now(Repo, Git1),
    pa_git_state(Git1, Head1, _, _),
    (   Head1 \== '', Head1 \== HeadB, wp_git_unchanged(Dir, Files)
    ->  Committed = true, After = '; the commit was made'
    ;   Committed = false, After = ''
    ),
    (   Rollback == true, Applied \== false, Committed == false,
        catch(pa_rollback(Dir, Before, Out, Rows, RolledBack), _, fail)
    ->  true
    ;   Rows = [], RolledBack = false
    ),
    pa_git_now(Repo, Git2),
    pa_git_state(Git2, HeadA, BranchA, StatusA),
    format(atom(Error), 'the run stopped before its closure was complete: ~w~w',
           [Stop, After]),
    ( Applied == true -> AppliedJ = @(true) ; AppliedJ = @(false) ),
    wp_bool_json(Verified, VerifiedJ),
    wp_bool_json(RolledBack, RolledBackJ),
    wp_bool_json(Committed, CommittedJ),
    Facts0 = json([applied-AppliedJ, verified-VerifiedJ, files-FileRows,
                   workspace-Dir, rolled_back-RolledBackJ, rollback-Rows,
                   git_committed-CommittedJ,
                   git-json([committed-CommittedJ, head_before-HeadB,
                             head_after-HeadA]),
                   test-json([status-unknown, pass- @(false)]),
                   revision_before-HeadB, revision_after-HeadA,
                   branch_before-BranchB, branch_after-BranchA,
                   status_before-StatusB, status_after-StatusA]),
    pa_target_unchanged(Facts0, HeadA, BranchA, StatusA, UnchangedJ),
    Facts0 = json(Pairs),
    Facts = [target_unchanged-UnchangedJ|Pairs].

pa_git_state(Git, Head, Branch, Status) :-
    wp_json_get(Git, head, '', Head),
    wp_json_get(Git, branch, '', Branch),
    wp_json_get(Git, status, [], Status).

pa_git_now(Repo, Git) :-
    ( catch(rt_git_info(Repo, Git0), _, fail) -> Git = Git0 ; Git = json([]) ).

pa_run_plan(Plan, Done, Out, T0, Report) :-
    Plan = pa_plan(RunDir, Repo, ApplyDir, TargetDir, PatchJson,
                   _PatchFile, GitBefore, WpGitBefore, _Before0, _FileRows,
                   TestCmd, TestCmdBundle, AccInfo, CommitMsg, Timeout,
                   Rollback, SourceReviewJson, ReqJ, RegInfo, TaskId,
                   ReviewGateJ, DryRunJ, WorkRepo, TargetWorkspace),
    Done = done(Applied, Verified, ApplyError, FileRowsOut, Before),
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
        ApplyOk = true
    ;   pa_skipped_results(TestCmd, Timeout, TargetDir,
                           TestJson, AcceptanceJson),
        TestPass = false,
        AccPassJ = @(false),
        TestsOk = false,
        ApplyOk = false
    ),
    FakeRunInfo = json([regression-RegInfo, target_workspace-TargetWorkspace]),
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
    (   ( ReviewGateJ == @(true) ; DryRunJ == @(true) )
    ->  GitCommitMsg = ''
    ;   GitCommitMsg = CommitMsg
    ),
    pa_still_verified(ApplyOk, TestsOk, ReviewGateJ, FileRowsOut, ApplyError,
                      BasePass, BaseError),
    (   ApplyOk == true
    ->  pa_applied_rows(FileRowsOut, AppliedRows)
    ;   AppliedRows = []
    ),
    pa_settled(Before, Settled),
    wp_git_finish(TargetDir, WpGitBefore, GitCommitMsg, BasePass,
                  AppliedRows, GitJson, GitCommitted, GitPass),
    pa_commit_verdict(BasePass, GitPass, GitCommitted, GitJson, BaseError,
                      AllPass, Error),
    (   Rollback == true, AllPass == false, GitCommitted == false,
        Applied \== false
    ->  pa_after_commit(GitJson, Before, Settled, Back),
        pa_rollback(TargetDir, Back, Out, RollbackRows, RolledBack)
    ;   RollbackRows = [], RolledBack = false
    ),
    rt_git_info(Repo, GitAfter),
    pa_git_state(GitBefore, HeadB, BranchB, StatusB),
    pa_git_state(GitAfter, HeadA, BranchA, StatusA),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA, StatusB == StatusA
    -> TargetUnchanged = true
    ;   TargetUnchanged = false
    ),
    wp_bool_json(TargetUnchanged, TargetUnchangedJ),
    wp_bool_json(AllPass, PassJ),
    ( Applied == true -> AppliedJ = @(true) ; AppliedJ = @(false) ),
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
    wp_bool_json(Rollback, RequestedJ),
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
    ->  pa_review_gate(Plan, Before, Out, Report0, Report)
    ;   Report = Report0
    ).

%% The tests have run since the files were verified. What the run hands over,
%% with a commit or without one, must still be the verified files. With a
%% review gate the review makes this comparison.
pa_still_verified(true, true, GateJ, FileRows, Error0, Pass, Error) :- !,
    (   GateJ == @(false), pa_changed_files(FileRows, Changed), Changed \== []
    ->  Pass = false,
        atomic_list_concat(Changed, ', ', Text),
        format(atom(Error),
               'an applied file was changed while the tests ran: ~w', [Text])
    ;   Pass = true, Error = Error0
    ).
pa_still_verified(_, _, _, _, Error, false, Error).

pa_changed_files(FileRows, Changed) :-
    findall(File, ( member(Row, FileRows),
                    wp_json_get(Row, sha256, '', Sha), Sha \== '',
                    wp_json_get(Row, target, '', Target),
                    \+ wp_file_sha256(Target, Sha),
                    wp_json_get(Row, file, '', File) ), Files),
    sort(Files, Changed).

%% pa_commit_verdict(+Base, +GitPass, +Committed, +GitJson, +Error0, -Pass, -Error)
%% The reason of a commit that was refused is the run's. A hook may refuse one
%% without a word. A commit that was made and holds a text that a hook put
%% into it stays, and the run does not pass: nobody tested that text.
pa_commit_verdict(Base, GitPass, Committed, GitJson, Error0, Pass, Error) :-
    wp_json_get(GitJson, error, '', GErr),
    (   GitPass == true, Committed == true, GErr \== ''
    ->  Pass = false, Error = GErr
    ;   GitPass == true
    ->  Pass = Base, Error = Error0
    ;   Pass = false,
        (   GErr == ''
        ->  Error = 'commit failed: git gave no reason'
        ;   format(atom(Error), 'commit failed: ~w', [GErr])
        )
    ).

%% The target as it was before the patch: each file with its bytes, its mode
%% and its times, no new file, no new directory unless something else is in it
%% now, and nothing of them staged. A file that somebody changed after the
%% patch was applied is his: it is left, and its row says so. RolledBack is
%% true where every file is as it was.
pa_rollback(Dir, Before0, Out, Rows, RolledBack) :-
    pa_settled(Before0, before(Snapshots, NewDirs)),
    findall(Row-Status,
            ( member(Snap, Snapshots),
              pa_give_back(Snap, Out, Row, Status)
            ),
            Pairs),
    findall(R, member(R-_, Pairs), Rows),
    forall(member(D, NewDirs), catch(delete_directory(D), _, true)),
    findall(File,
            ( member(R-S, Pairs), memberchk(S, [restored, removed, absent]),
              wp_json_get(R, file, '', File)
            ),
            Files),
    pa_unstage(Dir, Files),
    ( length(Pairs, N), length(Files, N) -> RolledBack = true ; RolledBack = false ).

%% Before with the files that are the run's to take back, as they are now:
%% own(Snapshot, Sha) stays where the file is neither as it was before the
%% patch nor as the patch left it. Asked before a commit: what a hook makes of
%% a file and then refuses to commit is the run's.
pa_settled(before(Snaps0, NewDirs), before(Snaps, NewDirs)) :-
    findall(S, ( member(S0, Snaps0),
                 (   S0 = own(S1, _), S1 = snap(Path, Old, _, _),
                     wp_file_is(Path, Old)
                 ->  S = S1 ; S = S0
                 ) ), Snaps1),
    wp_settled_snapshots(Snaps1, Snaps).

%% pa_after_commit(+GitJson, +Before, +Settled, -Back): what a rollback goes by
%% where no commit was made. A git that was asked for one and made none (its
%% head_after is '') may have run a hook: Settled. Else no hook has touched a
%% file, and one that is not as the run left it is somebody's: Before.
pa_after_commit(GitJson, _, Settled, Settled) :-
    wp_json_get(GitJson, status, '', commit_failed),
    wp_json_get(GitJson, head_after, none, ''), !.
pa_after_commit(_, Before, _, Before).

%% A directory in the place of a file goes where it is empty: what is in it
%% is not the run's. The copy under backup/ has the mode and the times, and
%% the snapshot the bytes, should the copy be gone.
pa_give_back(own(Snap, Sha), _, Row, Status) :-
    wp_changed_since(own(Snap, Sha)), !,
    wp_left_as_is(Snap, Row, Status).
pa_give_back(snap(Path, existed(Codes), T, File), Out, Row, Status) :-
    catch(delete_directory(Path), _, true),
    pa_backup_path(Out, File, Copy),
    pa_copy(Copy, Path), wp_file_is(Path, existed(Codes)), !,
    Status = restored,
    Row = json([target-T, file-File, path-Path, status-Status,
                restored- @(true), detail-'']).
pa_give_back(Snap, Out, Row, Status) :-
    wp_restore_snapshot(Snap, Out, Row, Status).

%% The target was clean: what is staged of these files now, the tests staged.
pa_unstage(Dir, Files) :-
    (   wp_git_files_args(Files, QFiles),
        format(atom(DiffArgs), 'diff --cached --quiet -- ~w', [QFiles]),
        wp_git_run(Dir, DiffArgs, 1, _)
    ->  format(atom(ResetArgs), 'reset -q -- ~w', [QFiles]),
        wp_git_run(Dir, ResetArgs, _, _)
    ;   true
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

pa_review_gate(Plan, Before, Out, Report0, Report) :-
    Plan = pa_plan(_RunDir, Repo, _ApplyDir, TargetDir, _PatchJson,
                   _PatchFile, _GitBefore, WpGitBefore, _Before0, _FileRows,
                   _TestCmd, _TestCmdBundle, _AccInfo, CommitMsg, _Timeout,
                   Rollback, _SourceReviewJson, _ReqJ, _RegInfo, _TaskId,
                   _ReviewGateJ, DryRunJ, _WorkRepo, _TargetWorkspace),
    wp_file(Out, 'apply.json', ApplyFile),
    catch(pa_read_json_file(ApplyFile, AJ0), _, fail),
    AJ0 = json(_),
    workflow_review_run(Out, [], RV0),
    wrv_keep_gate_review(Out),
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
                           AJ0, AppliedB, Rollback, Before, Out,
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
        ->  pa_rollback(TargetDir, Before, Out, RollbackRowsF, RolledBackF)
        ;   RollbackRowsF = InitRollRows,
            ( InitRollJ == @(true) -> RolledBackF = true ; RolledBackF = false )
        ),
        GitJsonF = InitGitJ,
        rt_git_info(Repo, GitAfterF)                 % after the rollback
    ),
    pa_git_state(GitAfterF, HeadA, BranchA, StatusA),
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
    pa_target_unchanged(AJ0, HeadA, BranchA, StatusA, TargetUnchangedJ),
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
    Report0 = wp_report(_, _, Zero, _, TotalSec, _),
    Report = wp_report(GatePass, AJG, Zero, patch_apply, TotalSec, Out).

%% The target now against what the closure has of it from before the patch.
pa_target_unchanged(AJ, HeadA, BranchA, StatusA, UnchangedJ) :-
    wp_json_get(AJ, revision_before, '', HeadB),
    wp_json_get(AJ, branch_before, '', BranchB),
    wp_json_get(AJ, status_before, [], StatusB),
    (   HeadA \== '', HeadB == HeadA, BranchB == BranchA, StatusB == StatusA
    ->  UnchangedJ = @(true)
    ;   UnchangedJ = @(false)
    ).

%% A closure that the last review rejects does not say that it passed, and its
%% `review' is the one that decided: gate_review.json then holds this one. A
%% commit stays. With none the files go back, where that was asked for.
pa_final_verdict(true, Accepted, RQ, Rollback, Before, Out, AJ0, false, AJ) :-
    Accepted \== true, !,
    wp_json_get(RQ, findings, [], Findings),
    wp_json_get(AJ0, files, [], FileRows),
    pa_changed_files(FileRows, Changed),
    findall(C, ( member(F, Changed),
                 format(atom(C), 'changed since the tests: ~w', [F]) ), Cs),
    append(Findings, Cs, Reasons),
    atomic_list_concat(Reasons, '; ', Text),
    format(atom(Error), 'final review rejected: ~w', [Text]),
    pa_review_summary(RQ, Accepted, Summary),
    wp_json_replace(AJ0, pass, @(false), AJ1),
    wp_json_replace(AJ1, error, Error, AJ2),
    wp_json_replace(AJ2, review, Summary, AJ3),
    (   Rollback == true, wp_json_get(AJ0, git_committed, @(false), @(false))
    ->  pa_late_rollback(Before, Out, AJ3, AJ)
    ;   AJ = AJ3
    ),
    wrv_keep_gate_review(Out),
    wp_write_json_file(Out, 'apply.json', AJ),
    wp_write_json_file(Out, 'report.json', AJ).
pa_final_verdict(Pass, _, _, _, _, _, AJ, Pass, AJ).

pa_late_rollback(Before, Out, AJ0, AJ) :-
    wp_json_get(AJ0, workspace, '', Dir),
    wp_json_get(AJ0, repo, '', Repo),
    pa_rollback(Dir, Before, Out, Rows, RolledBack),
    wp_bool_json(RolledBack, RolledBackJ),
    rt_git_info(Repo, GitAfter),
    pa_git_state(GitAfter, HeadA, BranchA, StatusA),
    pa_target_unchanged(AJ0, HeadA, BranchA, StatusA, UnchangedJ),
    foldl(wp_put_field,
          [rolled_back-RolledBackJ, rollback-Rows, revision_after-HeadA,
           branch_after-BranchA, status_after-StatusA,
           target_unchanged-UnchangedJ], AJ0, AJ),
    wp_write_json_file(Out, 'rollback.json',
        json([requested- @(true), rolled_back-RolledBackJ, rows-Rows])).

pa_review_summary(RQ, Accepted, Summary) :-
    wp_json_get(RQ, verdict, rejected, Verdict),
    wp_json_get(RQ, passed, 0, Passed),
    wp_json_get(RQ, failed, 0, Failed),
    wp_json_get(RQ, findings, [], Findings),
    wp_bool_json(Accepted, AccJ),
    Summary = json([gate- @(true), accepted-AccJ, verdict-Verdict,
                    passed-Passed, failed-Failed, findings-Findings]).

pa_gate_commit(TargetDir, Repo, WpGitBefore, CommitMsg, AJ0, AppliedB,
               Rollback, Before, Out, FinalPass, FinalError,
               GitJsonF, GitCommittedF, RollbackRowsF, RolledBackF,
               GitAfterF) :-
    wp_json_get(AJ0, files, [], FileRows),
    pa_applied_rows(FileRows, AppliedRows),
    pa_settled(Before, Settled),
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
        ->  pa_after_commit(GitJson0, Before, Settled, Back),
            pa_rollback(TargetDir, Back, Out, RollbackRowsF, RolledBackF)
        ;   RollbackRowsF = [], RolledBackF = false
        ),
        rt_git_info(Repo, GitAfterF)
    ).

%% pa_apply_patch(+PatchFile, +Dir, +FileRows0, +Before0, -Done)
%% Done is done(Applied, Verified, Error, FileRows, Before), and Before knows
%% of each file what the patch made of it: own(Snapshot, Sha). It always
%% answers.
pa_apply_patch(PatchFile, Dir, FileRows0, before(Snaps0, NewDirs),
               done(Applied, Verified, Error, FileRows, before(Snaps, NewDirs))) :-
    pa_do_apply(PatchFile, Dir, FileRows0, Applied, Verified, Error, FileRows),
    findall(S, ( member(S0, Snaps0), S0 = snap(Path, _, _, _),
                 (   member(Row, FileRows), wp_json_get(Row, target, '', Path)
                 ->  wp_json_get(Row, sha256, '', Sha)
                 ;   Sha = ''
                 ),
                 wp_own_snapshot(S0, Sha, S) ), Snaps).

%% Applied is true, false (nothing was written) or partly: git removes every
%% file that the patch modifies before it writes the new ones, so an apply
%% that fails after its check leaves files missing. The caller rolls back for
%% partly as it does for true.
pa_do_apply(PatchFile, TargetDir, FileRows,
            Applied, Verified, Error, FileRowsOut) :-
    pa_git_apply(TargetDir, PatchFile, check, CheckExit, CheckLog),
    (   CheckExit =:= 0
    ->  pa_git_apply(TargetDir, PatchFile, apply, ApplyExit, ApplyLog),
        (   ApplyExit =:= 0
        ->  Applied = true,
            catch(pa_verify_applied(FileRows, FileRowsOut, Problems), E,
                  ( pa_error_text(E, EText), Problems = [EText],
                    FileRowsOut = FileRows )),
            (   Problems == []
            ->  Verified = true, Error = ''
            ;   Verified = false,
                atomic_list_concat(Problems, '; ', Error)
            )
        ;   Applied = partly, Verified = false,
            FileRowsOut = FileRows,
            format(atom(Error), 'git apply failed: ~w', [ApplyLog])
        )
    ;   Applied = false, Verified = false,
        FileRowsOut = FileRows,
        format(atom(Error), 'patch does not apply cleanly: ~w', [CheckLog])
    ).

%% -p1, for git guesses else: below the root it takes the name of its own
%% directory off too, where a file of the patch begins with it (src/src/a.py).
pa_git_apply(TargetDir, PatchFile, Mode, Exit, Log) :-
    codegen_shell_quote(TargetDir, QDir),
    codegen_shell_quote(PatchFile, QPatch),
    memberchk(Mode-Args, [check-'apply -p1 --check', apply-'apply -p1',
                          reverse_check-'apply -p1 -R --check']),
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
        wp_codes_sha256(TargetCodes, Sha),
        wp_json_replace(R2, sha256, Sha, R3),
        wp_json_replace(R3, chars, Chars, RowOut)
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
                       'applied file differs from source: ~w is not as ~w', [Target, Source])
            )
        ;   Match = unknown, Problem = none
        )
    ;   Match = unknown, Problem = none
    ).

pa_skipped_results(TestCmd, Timeout, TargetDir, TestJson, AcceptanceJson) :-
    wp_test_skipped(TestCmd, Timeout, TargetDir, '', TestJson),
    AcceptanceJson = json([configured- @(false), checks-[], count-0,
                           passed-0, failed-0, pass- @(false)]).

%% The rows for a commit: with the path and the digest of each file the commit
%% is refused where somebody changed one since (wp_git_changed_files/3).
pa_applied_rows(Rows, AppliedRows) :-
    findall(json([file-F, status-Status, path-Target, sha256-Sha]),
            ( member(Row, Rows),
              wp_json_get(Row, file, '', F),
              wp_json_get(Row, action, '', A),
              memberchk(A, [added, modified]),
              ( A == added -> Status = written ; Status = replaced ),
              wp_json_get(Row, target, '', Target),
              wp_json_get(Row, sha256, '', Sha)
            ),
            AppliedRows).

%% What a failure report can say of a run that wrote no closure: the source
%% run and the target that the spec names, and whether it was a preview.
pa_spec_target(Spec, DryDefault, Repo, DryRunJ) :-
    pa_spec_repo(Spec, RepoRaw),
    (   RepoRaw \== '', catch(rt_canonical_path(RepoRaw, Repo0), _, fail)
    ->  Repo = Repo0
    ;   Repo = RepoRaw
    ),
    (   Spec = json(_),
        catch(pa_spec_guard(Spec, dry_run, preview, DryDefault, DryRun0), _, fail)
    ->  DryRun = DryRun0
    ;   DryRun = DryDefault
    ),
    wp_bool_json(DryRun, DryRunJ).

%% The test of a run that was refused, given or not: it did not run in Repo.
pa_fail_test(Spec, Repo, TestJson) :-
    (   Spec = json(_), catch(pa_spec_text(Spec, test_cmd, Cmd0), _, fail)
    ->  wp_test_cmd(Cmd0, Cmd)
    ;   Cmd = ''
    ),
    wp_test_skipped(Cmd, 0, Repo, '', TestJson).

%% The source review that was made before the failure; where none was, whether
%% the spec asks for one.
pa_fail_source_review(Spec, Out, Review, ReqJ) :-
    (   Out \== '', wp_file(Out, 'source-review.json', File),
        catch(pa_read_json_file(File, Review0), _, fail), Review0 = json(_)
    ->  Review = Review0
    ;   Spec = json(_),
        catch(pa_spec_guard(Spec, review_source, require_review, true, false),
              _, fail)
    ->  Review = json([required- @(false), skipped- @(true), pass- @(false),
                       verdict-skipped, failed-0, sources-[]])
    ;   Review = json([required- @(true), pass- @(false), verdict-not_run,
                       failed-0, sources-[]])
    ),
    (   wp_json_get(Review, skipped, @(false), @(true))
    ->  ReqJ = @(false)
    ;   ReqJ = @(true)
    ).

%% The files of a failure report, where they can be written. The report itself
%% goes back to the caller in any case.
pa_fail_files(Out, Files) :-
    (   Out == ''
    ->  true
    ;   wp_ensure_dir(Out),
        forall(member(Name-Json, Files),
               ignore(catch(wp_write_json_file(Out, Name, Json), _, true)))
    ).

%% pa_fail_report(+Spec, +Facts, +Out, +T0, +Msg, -Report): the target was not
%% written to, but for what Facts (pa_stopped/9) say.
pa_fail_report(Spec, Facts, Out, T0, Msg, Report) :-
    pa_spec_run(Spec, RunRaw),
    ( RunRaw == '' -> RunDir = '' ; rt_abs_path(RunRaw, RunDir) ),
    pa_spec_target(Spec, true, Repo, DryRunJ),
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
    ApplyJson0 = json([tool-bugyguard, kind-'patch-apply',
                      pass- @(false), error-Msg,
                      source_run-RunDir, repo-Repo, apply_dir-'',
                      workspace-'', applied- @(false), verified- @(false),
                      files-[], test-TestJson, test_pass- @(false),
                      acceptance-AcceptanceJson,
                      acceptance_pass- @(false),
                      rolled_back- @(false), rollback-[],
                      git-json([]), git_committed- @(false),
                      source_review-SourceReview,
                      source_review_required-ReqJ,
                      regressions-RegDefault,
                      dry_run-DryRunJ, work_repo-'',
                      target_workspace-'', target_unchanged- @(true),
                      tokens-Zero, total_seconds-TotalSec,
                      artifacts-json([apply-'apply.json',
                                      report-'report.json',
                                      regressions-'regressions.json'])]),
    foldl(wp_put_field, Facts, ApplyJson0, ApplyJson),
    pa_fail_files(Out, ['apply.json'-ApplyJson, 'report.json'-ApplyJson,
                        'regressions.json'-RegDefault]),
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
        wp_commit_hash(GC, GJ, CommitHash),
        wp_json_get(Q, regressions, json([]), RegJ),
        wp_json_get(RegJ, loaded, 0, RegLoaded),
        wp_json_get(RegJ, added, 0, RegAdded),
        wp_json_get(RegJ, recorded, 0, RegRecorded),
        wp_bool_json(Pass, PJ),
        ZeroT = json([calls-0, prompt_tokens-0, completion_tokens-0,
                      seconds-0]),
        Entry = json([ts-Now, tool-bugyguard, kind-'patch-apply',
                         version-Version, pass-PJ, source_run-RunDir,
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
