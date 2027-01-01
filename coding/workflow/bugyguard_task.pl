%% coding/workflow/bugyguard_task.pl -- repository task charter runner CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_task.pl -- --file TASK.json [OPTION ...]
%%
%% TASK.json is the repository task spec read by workflow_repo_task_run/3:
%% id, objective, repo, prompt (or tasks), test_cmd, optional write_dir,
%% revision, select/notdone_file, paths, sheets/charter, commit_message,
%% replace/embed/rollback_on_failure and reasoning/edge budget fields. A field
%% of another kind than its name says is refused; null is `not given'.
%%
%% Options:
%%   --file FILE         task spec JSON (required)
%%   --out DIR           artifact/closure directory
%%   --history-file FILE history JSONL file
%%   --no-history        disable history
%%   --cache-dir DIR     cache directory
%%   --no-cache          disable verified knowledge cache
%%   --refresh-cache     bypass cached entries
%%
%% Exit 0 when the task bundle, acceptance test and requested commit pass.

:- use_module('coding/workflow/repo_task.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(btk_main(Args0), E, (btk_error(E), halt(1))).

btk_error(btk_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
btk_error(rt_error(Why)) :- !,
    format(user_error, "error: ~w~n", [Why]).
btk_error(E) :-
    format(user_error, "error: ~w~n", [E]).

btk_main(Args) :-
    btk_parse(Args, btk_opts(File, Out0, HistFile, CacheMode, CacheDir, Refresh)),
    ( File == '' -> throw(btk_usage('--file TASK.json is required')) ; true ),
    btk_read_spec(File, Spec),
    %% only what the command line says: an option here stands before the
    %% same field of the spec
    findall(O, ( member(O, [out(Out0), history_file(HistFile),
                            cache(CacheMode), cache_dir(CacheDir),
                            refresh_cache(Refresh)]),
                 \+ memberchk(O, [out(''), history_file(''), cache(auto),
                                  cache_dir(''), refresh_cache(false)]) ),
            Options),
    workflow_repo_task_run(Spec, Options, Report),
    Report = wp_report(Pass, Quality, Usage, _Source, TotalSec, Out1),
    ( Out1 == '' -> format(atom(Out), 'none, ~w stays as it was', [Out0]) ; Out = Out1 ),
    wp_json_get(Quality, task_id, '', TaskId),
    wp_json_get(Quality, objective, '', Objective),
    wp_json_get(Quality, tasks_completed, 0, Completed),
    wp_json_get(Quality, tasks_requested, 0, Count),
    wp_json_get(Quality, test_pass, @(false), TestPass),
    wp_json_get(Quality, rolled_back, @(false), RolledBack),
    wp_json_get(Quality, git_committed, @(false), GitCommitted),
    wp_json_get(Quality, revision_before, '', RevB),
    wp_json_get(Quality, revision_after, '', RevA),
    wp_json_get(Quality, patch, json([]), PatchJ),
    wp_json_get(PatchJ, path, '', PatchPath),
    wp_json_get(Quality, dry_run, @(false), DryRunJ),
    wp_json_get(Quality, target_unchanged, @(false), UnchangedJ),
    wp_json_get(Quality, repairs, json([]), RepairsJ),
    wp_json_get(RepairsJ, requested, 0, RepReq),
    wp_json_get(RepairsJ, used, 0, RepUsed),
    wp_json_get(RepairsJ, not_tried, '', NotTried),
    wp_json_get(Quality, regressions, json([]), RegJ),
    wp_json_get(RegJ, loaded, 0, RegLoaded),
    wp_json_get(RegJ, added, 0, RegAdded),
    wp_json_get(RegJ, recorded, 0, RegRecorded),
    wp_json_get(Quality, manifest, @(null), ManifestField),
    wp_json_get(Quality, review, none, ReviewField),
    (   ReviewField = json(_)
    ->  ReviewPresent = yes,
        wp_json_get(ReviewField, accepted, @(false), ReviewAccJ),
        wp_json_get(ReviewField, verdict, '', ReviewVerdict)
    ;   ReviewPresent = no, ReviewAccJ = @(false), ReviewVerdict = ''
    ),
    wp_json_get(Quality, error, '', Error),
    btk_bool(Pass, PassS),
    btk_bool(TestPass, TestS),
    btk_bool(RolledBack, RolledBackS),
    btk_bool(GitCommitted, GitCommittedS),
    btk_bool(DryRunJ, DryRunS),
    btk_bool(UnchangedJ, UnchangedS),
    btk_bool(ReviewAccJ, ReviewAccS),
    format("tool: bugyguard task~n"),
    format("task: ~w  ~w~n", [TaskId, Objective]),
    format("tasks: completed=~w requested=~w~n", [Completed, Count]),
    format("quality: pass=~w test=~w rolled_back=~w git_committed=~w dry_run=~w target_unchanged=~w~n",
           [PassS, TestS, RolledBackS, GitCommittedS, DryRunS, UnchangedS]),
    format("revision: ~w -> ~w~n", [RevB, RevA]),
    format("repairs: requested=~w used=~w~n", [RepReq, RepUsed]),
    ( NotTried \== '' -> format("no further repair: ~w~n", [NotTried]) ; true ),
    format("regressions: loaded=~w added=~w recorded=~w~n",
           [RegLoaded, RegAdded, RegRecorded]),
    (   ManifestField = json(_)
    ->  wp_json_get(ManifestField, file, '', ManFile),
        wp_json_get(ManifestField, file_count, 0, ManFiles),
        format("manifest: file=~w files=~w~n", [ManFile, ManFiles])
    ;   true
    ),
    ( ReviewPresent == yes ->
        format("review: accepted=~w verdict=~w~n", [ReviewAccS, ReviewVerdict])
    ; true ),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~npatch: ~w~n",
           [Usage, TotalSec, Out, PatchPath]),
    ( Pass == true -> halt(0) ; halt(1) ).

%% The task file is JSON in UTF-8; a byte order mark before it is passed.
btk_read_spec(File, Spec) :-
    (   catch(read_file_to_codes(File, Codes0), _, fail) -> true
    ;   format(atom(Why0), 'cannot read the task file ~w', [File]), throw(btk_usage(Why0))
    ),
    ( Codes0 = [0xFEFF|Codes] -> true ; Codes = Codes0 ),
    (   member(C, Codes), C >= 0xDC80, C =< 0xDCFF
    ->  format(atom(Why1), 'the task file ~w is not UTF-8', [File]), throw(btk_usage(Why1))
    ;   catch(( atom_codes(A, Codes), json_parse(A, Spec) ), _, fail) -> true
    ;   format(atom(Why2), 'the task file ~w is not valid JSON', [File]), throw(btk_usage(Why2))
    ).

btk_bool(@(true), true) :- !.
btk_bool(@(false), false) :- !.
btk_bool(X, X).

btk_parse(Args, Opts) :-
    btk_loop(Args, btk_opts('', '', '', auto, '', false), Opts).

btk_loop([], O, O).
btk_loop(['--file', F|As], btk_opts(_, Out, H, CM, CD, Ref), O) :- !,
    btk_loop(As, btk_opts(F, Out, H, CM, CD, Ref), O).
btk_loop(['--out', D|As], btk_opts(F, _, H, CM, CD, Ref), O) :- !,
    btk_loop(As, btk_opts(F, D, H, CM, CD, Ref), O).
btk_loop(['--history-file', H0|As], btk_opts(F, Out, _, CM, CD, Ref), O) :- !,
    btk_loop(As, btk_opts(F, Out, H0, CM, CD, Ref), O).
btk_loop(['--no-history'|As], btk_opts(F, Out, _, CM, CD, Ref), O) :- !,
    btk_loop(As, btk_opts(F, Out, off, CM, CD, Ref), O).
btk_loop(['--cache-dir', D|As], btk_opts(F, Out, H, CM, _, Ref), O) :- !,
    btk_loop(As, btk_opts(F, Out, H, CM, D, Ref), O).
btk_loop(['--no-cache'|As], btk_opts(F, Out, H, _, CD, Ref), O) :- !,
    btk_loop(As, btk_opts(F, Out, H, off, CD, Ref), O).
btk_loop(['--refresh-cache'|As], btk_opts(F, Out, H, CM, CD, _), O) :- !,
    btk_loop(As, btk_opts(F, Out, H, CM, CD, true), O).
btk_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(btk_usage(Why)).
