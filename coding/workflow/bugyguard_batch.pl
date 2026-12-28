%% coding/workflow/bugyguard_batch.pl -- apply a batch of bugyguard source runs.
%%
%%     cocolog -s coding/workflow/bugyguard_batch.pl -- --file SPEC.json [OPTION ...]
%%
%% SPEC.json is read by workflow_patch_batch_run/3: runs (non-empty list of
%% source artifact directories or {"run":...,"apply_dir":...} objects), repo
%% (clean target git repository), and optional test_cmd, test_dir, acceptance,
%% commit_message, rollback_on_failure, dry_run/preview, review_source,
%% require_review, review_gate/review, timeout_ms, revision,
%% regressions/regression and regression_file.
%%
%% Options:
%%   --file FILE         batch apply spec JSON (required)
%%   --out DIR           artifact/closure directory
%%   --history-file FILE history JSONL file
%%   --no-history        disable history
%%
%% Exit 0 when every source is accepted, the combined patch applies, verifies,
%% tests/acceptance pass and any requested commit succeeds.

:- use_module('coding/workflow/patch_batch.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(pbt_main(Args0), E, (pbt_error(E), halt(1))).

pbt_error(pbt_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
pbt_error(E) :-
    format(user_error, "error: ~w~n", [E]).

pbt_main(Args) :-
    pbt_parse(Args, pbt_opts(File, Out0, HistFile)),
    File \== '',
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Spec) ), _, fail)
    ->  true
    ;   format(atom(Why), 'cannot read batch JSON ~w', [File]),
        throw(pbt_usage(Why))
    ),
    (   Out0 == ''
    ->  pbt_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/batch-~d', [Ti])
    ;   Out = Out0
    ),
    pbt_ensure_dir(Out),
    workflow_patch_batch_run(Spec, [out(Out), history_file(HistFile)],
                             Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, _Out),
    wp_json_get(Q, source_count, 0, SourceCount),
    wp_json_get(Q, repo, '', Repo),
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
    wp_json_get(Q, files, [], Files),
    length(Files, NFiles),
    wp_json_get(Q, error, '', Error),
    pbt_bool(Pass, PassS),
    pbt_bool(TestPass, TestS),
    pbt_bool(AccPass, AccS),
    pbt_bool(RolledBack, RolledBackS),
    pbt_bool(GitCommitted, GitCommittedS),
    pbt_bool(DryRun, DryRunS),
    pbt_bool(TargetUnchanged, TargetUnchangedS),
    pbt_bool(SrcReqJ, SrcReqS),
    pbt_bool(ReviewAccJ, ReviewAccS),
    format("tool: bugyguard batch~n"),
    format("target: ~w~nsources: ~w  files: ~w~n",
           [Repo, SourceCount, NFiles]),
    format("workspace: ~w~n", [Workspace]),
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
    (   ReviewPresent == yes
    ->  format("review: accepted=~w verdict=~w~n",
               [ReviewAccS, ReviewVerdict])
    ;   true
    ),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~n",
           [Usage, TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

pbt_bool(@(true), true) :- !.
pbt_bool(@(false), false) :- !.
pbt_bool(X, X).

pbt_parse(Args, Opts) :-
    pbt_loop(Args, pbt_opts('', '', auto), Opts).

pbt_loop([], O, O).
pbt_loop(['--file', F|As], pbt_opts(_, Out, H), O) :- !,
    pbt_loop(As, pbt_opts(F, Out, H), O).
pbt_loop(['--out', D|As], pbt_opts(F, _, H), O) :- !,
    pbt_loop(As, pbt_opts(F, D, H), O).
pbt_loop(['--history-file', H0|As], pbt_opts(F, Out, _), O) :- !,
    pbt_loop(As, pbt_opts(F, Out, H0), O).
pbt_loop(['--no-history'|As], pbt_opts(F, Out, _), O) :- !,
    pbt_loop(As, pbt_opts(F, Out, off), O).
pbt_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(pbt_usage(Why)).

pbt_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   catch(make_directory(Dir), _, true)
    ).
