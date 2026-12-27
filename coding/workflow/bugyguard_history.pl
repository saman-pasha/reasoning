%% coding/workflow/bugyguard_history.pl -- summarize bugyguard run history.
%%
%%     cocolog -s coding/workflow/bugyguard_history.pl -- [OPTION ...]
%%
%% Reads the bugyguard history JSONL file (default
%% ~/.local/state/bugyguard/history.jsonl, env BUGYGUARD_HISTORY, or --file)
%% and prints entries, pass/fail, token/time metrics, cache/source counts,
%% per-kind aggregates, review/repair/regression totals and recent runs.
%% Writes <out>/history.json.
%%
%% Options:
%%   --file FILE         history JSONL file (default via wp_history_file)
%%   --out DIR           summary artifact directory
%%   --limit N           recent rows to include (10)
%%
%% Exit 0 when the history file was read (a missing file is an empty history).

:- use_module('coding/workflow/history.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bh_main(Args0), E, (bh_error(E), halt(1))).

bh_error(bh_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bh_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bh_main(Args) :-
    bh_parse(Args, bh_opts(File, Out0, Limit)),
    (   Out0 == ''
    ->  wp_mkdir_p('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/status-~d', [Ti])
    ;   Out = Out0
    ),
    wp_ensure_dir(Out),
    (   File == '' -> FO = []
    ;   FO = [history_file(File)]
    ),
    append([out(Out), limit(Limit)], FO, Options),
    workflow_history_run(Options, Report),
    Report = wp_report(Pass, Q, _, _, TotalSec, _Out),
    wp_json_get(Q, file, '', FileOut),
    (   wp_json_get(Q, file_exists, @(false), @(true)) -> ExistsS = yes
    ;   ExistsS = no
    ),
    wp_json_get(Q, entries, 0, Entries),
    wp_json_get(Q, invalid, 0, Invalid),
    wp_json_get(Q, passed, 0, Passed),
    wp_json_get(Q, failed, 0, Failed),
    wp_json_get(Q, metrics, json([]), M),
    wp_json_get(M, calls, 0, Calls),
    wp_json_get(M, prompt_tokens, 0, Prompt),
    wp_json_get(M, completion_tokens, 0, Completion),
    wp_json_get(M, model_seconds, 0, ModelSec),
    wp_json_get(M, total_seconds, 0, TotalRowSec),
    wp_json_get(Q, kinds, [], Kinds),
    wp_json_get(Q, cache, [], CacheRows),
    wp_json_get(Q, sources, [], SourceRows),
    wp_json_get(Q, review, json([]), ReviewJ),
    wp_json_get(ReviewJ, requested, 0, RevReq),
    wp_json_get(ReviewJ, accepted, 0, RevAcc),
    wp_json_get(ReviewJ, rejected, 0, RevRej),
    wp_json_get(Q, repairs, json([]), RepairsJ),
    wp_json_get(RepairsJ, used, 0, RepUsed),
    wp_json_get(Q, regressions, json([]), RegJ),
    wp_json_get(RegJ, loaded, 0, RegLoaded),
    wp_json_get(RegJ, added, 0, RegAdded),
    wp_json_get(RegJ, recorded, 0, RegRecorded),
    wp_json_get(Q, recent, [], Recent),
    bh_bool(Pass, PassS),
    format("tool: bugyguard history  pass=~w~n", [PassS]),
    format("file: ~w  exists=~w  entries=~w invalid=~w  passed=~w failed=~w~n",
           [FileOut, ExistsS, Entries, Invalid, Passed, Failed]),
    format("metrics: calls=~w prompt_tokens=~w completion_tokens=~w model_seconds=~ws total_seconds=~ws~n",
           [Calls, Prompt, Completion, ModelSec, TotalRowSec]),
    format("review: requested=~w accepted=~w rejected=~w  repairs_used=~w  regressions loaded=~w added=~w recorded=~w~n",
           [RevReq, RevAcc, RevRej, RepUsed, RegLoaded, RegAdded, RegRecorded]),
    forall(member(K, Kinds),
           ( wp_json_get(K, kind, '', KN),
             wp_json_get(K, entries, 0, KE),
             wp_json_get(K, passed, 0, KP),
             wp_json_get(K, failed, 0, KF),
             wp_json_get(K, calls, 0, KC),
             wp_json_get(K, total_seconds, 0, KS),
             format("kind: ~w entries=~w passed=~w failed=~w calls=~w total_seconds=~ws~n",
                    [KN, KE, KP, KF, KC, KS])
           )),
    forall(member(C, CacheRows),
           ( wp_json_get(C, status, '', CS),
             wp_json_get(C, count, 0, CN),
             format("cache: ~w=~w~n", [CS, CN])
           )),
    forall(member(S, SourceRows),
           ( wp_json_get(S, status, '', SS),
             wp_json_get(S, count, 0, SN),
             format("source: ~w=~w~n", [SS, SN])
           )),
    forall(member(R, Recent),
           ( wp_json_get(R, ts, 0, RT),
             wp_json_get(R, kind, '', RK),
             wp_json_get(R, pass, @(false), RP),
             ( RP == @(true) -> RPS = true ; RPS = false ),
             wp_json_get(R, task, '', RTask),
             wp_json_get(R, total_seconds, 0, RS),
             wp_json_get(R, artifacts, '', RA),
             format("recent: ~w ~w pass=~w task=~w seconds=~ws artifacts=~w~n",
                    [RT, RK, RPS, RTask, RS, RA])
           )),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

bh_bool(@(true), true) :- !.
bh_bool(@(false), false) :- !.
bh_bool(X, X).

bh_parse(Args, Opts) :-
    bh_loop(Args, bh_opts('', '', 10), Opts).

bh_loop([], O, O).
bh_loop(['--file', F|As], bh_opts(_, Out, L), O) :- !,
    bh_loop(As, bh_opts(F, Out, L), O).
bh_loop(['--out', D|As], bh_opts(F, _, L), O) :- !,
    bh_loop(As, bh_opts(F, D, L), O).
bh_loop(['--limit', N0|As], bh_opts(F, Out, _), O) :- !,
    ( atom_number(N0, N), integer(N), N >= 0 -> true
    ; throw(bh_usage('--limit: a non-negative integer'))
    ),
    bh_loop(As, bh_opts(F, Out, N), O).
bh_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bh_usage(Why)).
