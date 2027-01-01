%% coding/workflow/bugyguard_apply.pl -- apply a bugyguard patch safely.
%%
%%     cocolog -s coding/workflow/bugyguard_apply.pl -- --file SPEC.json [OPTION ...]
%%
%% SPEC.json is read by workflow_patch_apply/3: run (artifact dir with
%% changes.patch and patch.json), repo (clean target git repository),
%% test_cmd or acceptance, and optional apply_dir, commit_message,
%% rollback_on_failure, dry_run/preview, review_source, review_gate/review
%% (these four are true by default), timeout_ms, revision. Writes
%% apply.json, report.json, tests.json, acceptance.json, git.json,
%% rollback.json, backup.json.
%%
%% Options:
%%   --file FILE         apply spec JSON (required)
%%   --out DIR           artifact/closure directory
%%   --history-file FILE history JSONL file
%%   --no-history        disable history
%%
%% Exit 0 when the patch applies, verifies, tests/acceptance pass and any
%% requested commit succeeds.

:- use_module('coding/workflow/patch_apply.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(pau_main(Args0), E, (pau_error(E), halt(1))).

pau_error(pau_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
pau_error(E) :-
    format(user_error, "error: ~w~n", [E]).

pau_main(Args) :-
    pau_parse(Args, pau_opts(File, Out, HistFile)),
    (   File \== ''
    ->  true
    ;   wp_is_program(['bugyguard_apply.pl']),
        throw(pau_usage('--file SPEC.json is required'))
    ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Spec) ), _, fail)
    ->  true
    ;   format(atom(Why), 'cannot read apply JSON ~w', [File]),
        throw(pau_usage(Why))
    ),
    workflow_patch_apply(Spec, [out(Out), history_file(HistFile)], Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, MadeOut),
    (   Out == '' -> ShownOut = MadeOut
    ;   MadeOut == '' -> format(atom(ShownOut), 'none, ~w stays as it was', [Out])
    ;   ShownOut = Out
    ),
    wp_json_get(Q, source_run, '', SourceRun),
    wp_json_get(Q, repo, '', Repo),
    wp_json_get(Q, apply_dir, '', ApplyDir),
    wp_json_get(Q, workspace, '', Workspace),
    wp_json_get(Q, dry_run, @(false), DryRun),
    wp_json_get(Q, target_unchanged, @(false), TargetUnchanged),
    wp_json_get(Q, work_repo, '', WorkRepo),
    wp_json_get(Q, target_workspace, '', TargetWorkspace),
    wp_json_get(Q, test_pass, @(false), TestPass),
    wp_json_get(Q, acceptance_pass, @(false), AccPass),
    wp_json_get(Q, rolled_back, @(false), RolledBack),
    wp_json_get(Q, git_committed, @(false), GitCommitted),
    wp_json_get(Q, revision_before, '', RevB),
    wp_json_get(Q, revision_after, '', RevA),
    wp_json_get(Q, regressions, json([]), RegJ),
    wp_json_get(RegJ, loaded, 0, RegLoaded),
    wp_json_get(RegJ, added, 0, RegAdded),
    wp_json_get(RegJ, recorded, 0, RegRecorded),
    wp_json_get(Q, manifest, @(null), ManifestField),
    wp_json_get(Q, source_review, json([]), SrcRevJ),
    wp_json_get(Q, source_review_required, @(false), SrcReqJ),
    wp_json_get(SrcRevJ, verdict, skipped, SrcVerdict),
    wp_json_get(Q, review, none, ReviewField),
    (   ReviewField = json(_)
    ->  ReviewPresent = yes,
        wp_json_get(ReviewField, accepted, @(false), ReviewAccJ),
        wp_json_get(ReviewField, verdict, '', ReviewVerdict)
    ;   ReviewPresent = no, ReviewAccJ = @(false), ReviewVerdict = ''
    ),
    wp_json_get(Q, error, '', Error),
    wp_json_get(Q, files, [], Files),
    length(Files, NFiles),
    pau_bool(Pass, PassS),
    pau_bool(TestPass, TestS),
    pau_bool(AccPass, AccS),
    pau_bool(RolledBack, RolledBackS),
    pau_bool(GitCommitted, GitCommittedS),
    pau_bool(DryRun, DryRunS),
    pau_bool(TargetUnchanged, TargetUnchangedS),
    pau_bool(SrcReqJ, SrcReqS),
    pau_bool(ReviewAccJ, ReviewAccS),
    format("tool: bugyguard apply~n"),
    format("source: ~w~ntarget: ~w~n", [SourceRun, Repo]),
    format("apply_dir: ~w  workspace: ~w  files: ~w~n",
           [ApplyDir, Workspace, NFiles]),
    format("dry_run: ~w  target_unchanged=~w  work_repo=~w  target_workspace=~w~n",
           [DryRunS, TargetUnchangedS, WorkRepo, TargetWorkspace]),
    format("quality: pass=~w test=~w acceptance=~w rolled_back=~w git_committed=~w~n",
           [PassS, TestS, AccS, RolledBackS, GitCommittedS]),
    format("revision: ~w -> ~w~n", [RevB, RevA]),
    format("source_review: required=~w verdict=~w~n",
           [SrcReqS, SrcVerdict]),
    format("regressions: loaded=~w added=~w recorded=~w~n",
           [RegLoaded, RegAdded, RegRecorded]),
    (   ManifestField = json(_)
    ->  wp_json_get(ManifestField, file, '', ManFile),
        wp_json_get(ManifestField, file_count, 0, ManFiles),
        format("manifest: file=~w files=~w~n", [ManFile, ManFiles])
    ;   true
    ),
    ( ReviewPresent == yes ->
        format("review: accepted=~w verdict=~w~n",
               [ReviewAccS, ReviewVerdict])
    ; true ),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~n",
           [Usage, TotalSec, ShownOut]),
    ( Pass == true -> halt(0) ; halt(1) ).

pau_bool(@(true), true) :- !.
pau_bool(@(false), false) :- !.
pau_bool(X, X).

pau_parse(Args, Opts) :-
    pau_loop(Args, pau_opts('', '', auto), Opts).

pau_loop([], O, O).
pau_loop(['--file', F|As], pau_opts(_, Out, H), O) :- !,
    pau_loop(As, pau_opts(F, Out, H), O).
pau_loop(['--out', D|As], pau_opts(F, _, H), O) :- !,
    pau_loop(As, pau_opts(F, D, H), O).
pau_loop(['--history-file', H0|As], pau_opts(F, Out, _), O) :- !,
    pau_loop(As, pau_opts(F, Out, H0), O).
pau_loop(['--no-history'|As], pau_opts(F, Out, _), O) :- !,
    pau_loop(As, pau_opts(F, Out, off), O).
pau_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(pau_usage(Why)).
