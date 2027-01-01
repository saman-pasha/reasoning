%% coding/workflow/bugyguard_history.pl -- summarize bugyguard run history.
%%
%%     cocolog -s coding/workflow/bugyguard_history.pl -- [OPTION ...]
%%
%% Reads the bugyguard history JSONL file (default
%% ~/.local/state/bugyguard/history.jsonl, env BUGYGUARD_HISTORY, or --file)
%% and prints entries, pass/fail, token/time metrics, cache/source counts,
%% per-kind aggregates, dry-run totals, review/repair/regression totals,
%% recent runs, or filtered raw records for list. Optional filters narrow the
%% ledger before aggregation. action export writes matching valid records as
%% JSONL. Writes <out>/history.json. passed, failed, pass_rate and metrics
%% count a run once: the entries of a repository task's bundle and prompts
%% are left out of them where the task's own entry matches too (runs).
%%
%% Options:
%%   --file FILE         history JSONL file (default via wp_history_file)
%%   --out DIR           summary artifact directory
%%   --limit N           recent rows, or records for list (10; 1000 at most)
%%   --kind KIND         only entries of this kind (prompt, repo-task, ...)
%%   --repo PATH         only entries for this repository
%%   --task ID           only entries with this task_id/name/task label
%%   --dry-run           only dry-run entries
%%   --not-dry-run       only non-dry-run entries
%%   --pass              only passed entries
%%   --fail              only failed entries
%%   --since TS          only entries with ts >= TS
%%   --until TS          only entries with ts <= TS
%%   --action ACTION     stats (default), clear, list or export
%%   --stats             same as --action stats
%%   --clear             same as --action clear; the history of before is kept
%%                       in <file>.bak, or the first free <file>.bak.N
%%   --list              same as --action list (matching raw records)
%%   --export            same as --action export
%%   --export-file FILE  write matching valid records as JSONL (export)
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
bh_error(hist_error(Why)) :- !,
    format(user_error, "error: ~w~n", [Why]).
bh_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bh_main(Args) :-
    bh_parse(Args, bh_opts(File, Out0, Limit, Kind, Repo, Task,
                            Dry, PassFilter, Since, Until, Action,
                            ExportFile)),
    (   Out0 == ''
    ->  wp_runs_dir(status, Out)
    ;   Out = Out0
    ),
    wp_ensure_dir(Out),
    findall(O, bh_one_opt(Kind, Repo, Task, Dry, PassFilter,
                          Since, Until, O), FOpts0),
    ( File == '' -> FOpts = FOpts0
    ; FOpts = [history_file(File)|FOpts0]
    ),
    append([out(Out), limit(Limit), action(Action),
            export_file(ExportFile)], FOpts, Options),
    workflow_history_run(Options, Report),
    Report = wp_report(Pass, Q, _, _, TotalSec, _Out),
    wp_json_get(Q, file, '', FileOut),
    (   wp_json_get(Q, file_exists, @(false), @(true)) -> ExistsS = yes
    ;   ExistsS = no
    ),
    wp_json_get(Q, scanned, 0, Scanned),
    wp_json_get(Q, entries, 0, Entries),
    wp_json_get(Q, filtered_out, 0, FilteredOut),
    wp_json_get(Q, runs, 0, Runs),
    wp_json_get(Q, invalid, 0, Invalid),
    wp_json_get(Q, action, '', ActionOut),
    wp_json_get(Q, removed, 0, Removed),
    wp_json_get(Q, remaining, 0, Remaining),
    wp_json_get(Q, remaining_lines, 0, RemainingLines),
    wp_json_get(Q, backup_path, '', BackupPath),
    wp_json_get(Q, passed, 0, Passed),
    wp_json_get(Q, failed, 0, Failed),
    wp_json_get(Q, pass_rate, 0, PassRate),
    wp_json_get(Q, metrics, json([]), M),
    wp_json_get(M, calls, 0, Calls),
    wp_json_get(M, prompt_tokens, 0, Prompt),
    wp_json_get(M, completion_tokens, 0, Completion),
    wp_json_get(M, model_seconds, 0, ModelSec),
    wp_json_get(M, total_seconds, 0, TotalRowSec),
    wp_json_get(Q, kinds, [], Kinds),
    wp_json_get(Q, cache, [], CacheRows),
    wp_json_get(Q, sources, [], SourceRows),
    wp_json_get(Q, dry_runs, json([]), DryJ),
    wp_json_get(DryJ, total, 0, DryTotal),
    wp_json_get(DryJ, passed, 0, DryPassed),
    wp_json_get(DryJ, failed, 0, DryFailed),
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
    wp_json_get(Q, records, [], RecRows),
    wp_json_get(Q, export_file, '', ExportFileOut),
    (   wp_json_get(Q, export_exists, @(false), @(true))
    ->  ExportExistsS = yes
    ;   ExportExistsS = no
    ),
    wp_json_get(Q, exported, 0, Exported),
    wp_json_get(Q, recent, [], Recent),
    bh_bool(Pass, PassS),
    format("tool: bugyguard history  pass=~w~n", [PassS]),
    format("file: ~w  exists=~w  entries=~w invalid=~w  passed=~w failed=~w~n",
           [FileOut, ExistsS, Entries, Invalid, Passed, Failed]),
    format("action: ~w  removed=~w remaining=~w remaining_lines=~w backup=~w~n",
           [ActionOut, Removed, Remaining, RemainingLines, BackupPath]),
    format("export: file=~w exists=~w exported=~w~n",
           [ExportFileOut, ExportExistsS, Exported]),
    forall(member(Rec, RecRows),
           ( json_codes(Rec, RecCodes),
             atom_codes(RecText, RecCodes),
             format("record: ~w~n", [RecText])
           )),
    format("filters: kind=~w repo=~w task=~w dry_run=~w pass=~w since=~w until=~w~n",
           [Kind, Repo, Task, Dry, PassFilter, Since, Until]),
    format("scope: scanned=~w matched=~w filtered_out=~w runs=~w pass_rate=~w~n",
           [Scanned, Entries, FilteredOut, Runs, PassRate]),
    format("metrics: calls=~w prompt_tokens=~w completion_tokens=~w model_seconds=~ws total_seconds=~ws~n",
           [Calls, Prompt, Completion, ModelSec, TotalRowSec]),
    format("dry_runs: total=~w passed=~w failed=~w~n",
           [DryTotal, DryPassed, DryFailed]),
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

bh_one_opt(Kind, _, _, _, _, _, _, kind(Kind)) :- Kind \== ''.
bh_one_opt(_, Repo, _, _, _, _, _, repo(Repo)) :- Repo \== ''.
bh_one_opt(_, _, Task, _, _, _, _, task_id(Task)) :- Task \== ''.
bh_one_opt(_, _, _, Dry, _, _, _, dry_run(Dry)) :- Dry \== none.
bh_one_opt(_, _, _, _, Pass, _, _, pass(Pass)) :- Pass \== none.
bh_one_opt(_, _, _, _, _, Since, _, since(Since)) :- Since \== none.
bh_one_opt(_, _, _, _, _, _, Until, until(Until)) :- Until \== none.

bh_bool(@(true), true) :- !.
bh_bool(@(false), false) :- !.
bh_bool(X, X).

bh_parse(Args, Opts) :-
    bh_loop(Args, bh_opts('', '', 10, '', '', '',
                           none, none, none, none, stats, ''), Opts).

bh_loop([], O, O).
bh_loop(['--file', F|As],
        bh_opts(_, Out, L, K, R, T, D, P, S, U, A, EF), O) :- !,
    bh_named('--file', F),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--out', D|As],
        bh_opts(F, _, L, K, R, T, D2, P, S, U, A, EF), O) :- !,
    bh_loop(As, bh_opts(F, D, L, K, R, T, D2, P, S, U, A, EF), O).
bh_loop(['--limit', N0|As],
        bh_opts(F, Out, _, K, R, T, D, P, S, U, A, EF), O) :- !,
    ( atom_number(N0, N), integer(N), N >= 0 -> true
    ; throw(bh_usage('--limit: a non-negative integer'))
    ),
    bh_loop(As, bh_opts(F, Out, N, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--kind', K0|As],
        bh_opts(F, Out, L, _, R, T, D, P, S, U, A, EF), O) :- !,
    bh_atom_arg(K0, K), bh_named('--kind', K),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--repo', R0|As],
        bh_opts(F, Out, L, K, _, T, D, P, S, U, A, EF), O) :- !,
    bh_atom_arg(R0, R), bh_named('--repo', R),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--task', T0|As],
        bh_opts(F, Out, L, K, R, _, D, P, S, U, A, EF), O) :- !,
    bh_atom_arg(T0, T), bh_named('--task', T),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--task-id', T0|As],
        bh_opts(F, Out, L, K, R, _, D, P, S, U, A, EF), O) :- !,
    bh_atom_arg(T0, T), bh_named('--task-id', T),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--dry-run'|As],
        bh_opts(F, Out, L, K, R, T, _, P, S, U, A, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, true, P, S, U, A, EF), O).
bh_loop(['--not-dry-run'|As],
        bh_opts(F, Out, L, K, R, T, _, P, S, U, A, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, false, P, S, U, A, EF), O).
bh_loop(['--pass'|As],
        bh_opts(F, Out, L, K, R, T, D, _, S, U, A, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, true, S, U, A, EF), O).
bh_loop(['--fail'|As],
        bh_opts(F, Out, L, K, R, T, D, _, S, U, A, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, false, S, U, A, EF), O).
bh_loop(['--since', N0|As],
        bh_opts(F, Out, L, K, R, T, D, P, _, U, A, EF), O) :- !,
    ( atom_number(N0, N), number(N) -> true
    ; throw(bh_usage('--since: a number'))
    ),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, N, U, A, EF), O).
bh_loop(['--until', N0|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, _, A, EF), O) :- !,
    ( atom_number(N0, N), number(N) -> true
    ; throw(bh_usage('--until: a number'))
    ),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, N, A, EF), O).
bh_loop(['--export-file', E0|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, A, _), O) :- !,
    bh_atom_arg(E0, EF),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--action', A0|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, _, EF), O) :- !,
    ( memberchk(A0, [stats, clear, list, export]) -> A = A0
    ; throw(bh_usage('--action: stats, clear, list or export'))
    ),
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, A, EF), O).
bh_loop(['--stats'|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, _, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, stats, EF), O).
bh_loop(['--clear'|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, _, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, clear, EF), O).
bh_loop(['--list'|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, _, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, list, EF), O).
bh_loop(['--export'|As],
        bh_opts(F, Out, L, K, R, T, D, P, S, U, _, EF), O) :- !,
    bh_loop(As, bh_opts(F, Out, L, K, R, T, D, P, S, U, export, EF), O).
bh_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bh_usage(Why)).

%% An empty value is a shell variable that is not set. Read as no filter, or
%% as the default history, it would make a clear remove what nobody named.
bh_named(Opt, Value) :-
    (   Value \== '' -> true
    ;   format(atom(Why), '~w: an empty value', [Opt]),
        throw(bh_usage(Why))
    ).

bh_atom_arg(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).
