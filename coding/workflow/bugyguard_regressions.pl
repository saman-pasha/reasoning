%% coding/workflow/bugyguard_regressions.pl -- inspect/manage regression corpus.
%%
%%     cocolog -s coding/workflow/bugyguard_regressions.pl -- [OPTION ...]
%%
%% Reads the persistent regression JSONL store (default
%% ~/.local/state/bugyguard/regressions.jsonl, env BUGYGUARD_REGRESSIONS, or
%% --file) and reports, clears, replays, exports or imports stored failing
%% acceptance checks.
%%
%% Options:
%%   --file FILE         regression store JSONL
%%   --repo PATH         filter by repository path; replay target repository
%%   --task ID           filter by task id
%%   --action ACTION     stats (default), list, clear, replay, export or import
%%   --stats             same as --action stats
%%   --list              same as --action list
%%   --clear             same as --action clear; the store of before is kept in
%%                       <file>.bak, or the first free <file>.bak.N
%%   --replay            same as --action replay
%%   --export            same as --action export
%%   --import            same as --action import
%%   --export-file FILE  write matching records to JSONL (export)
%%   --import-file FILE  merge unique records from JSONL (import)
%%   --limit N           records shown for list (200; 2000 at most), or checks
%%                       replayed (all)
%%   --timeout-ms N      replay command timeout in ms (120000)
%%   --out DIR           summary artifact directory
%%
%% Exit 0 when the store was read/managed successfully or all replay checks
%% matched their expected exit codes. A replay needs a store that is there,
%% and does not pass where a line of it is no record (invalid).

:- use_module('coding/workflow/regression.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(rr_main(Args0), E, (rr_error(E), halt(1))).

rr_error(rr_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
rr_error(E) :-
    format(user_error, "error: ~w~n", [E]).

rr_main(Args) :-
    rr_parse(Args, rr_opts(File, Repo, Task, Action, Limit, Timeout, Out0,
                           ExportFile, ImportFile)),
    (   Out0 == ''
    ->  wp_runs_dir(regressions, Out)
    ;   Out = Out0
    ),
    wp_ensure_dir(Out),
    ( File == '' -> FOpts = [] ; FOpts = [regression_file(File)] ),
    Options = [out(Out), repo(Repo), task_id(Task), action(Action),
               limit(Limit), timeout_ms(Timeout),
               export_file(ExportFile), import_file(ImportFile)|FOpts],
    catch(workflow_regressions_run(Options, Report), rg_error(Msg),
          throw(rr_usage(Msg))),
    Report = wp_report(Pass, Q, _, _, _, _),
    wp_json_get(Q, action, '', ActOut),
    wp_json_get(Q, file, '', FileOut),
    (   wp_json_get(Q, file_exists, @(false), @(true)) -> ExistsS = yes
    ;   ExistsS = no
    ),
    wp_json_get(Q, entries, 0, Entries),
    wp_json_get(Q, invalid, 0, Invalid),
    wp_json_get(Q, matched, 0, Matched),
    wp_json_get(Q, removed, 0, Removed),
    wp_json_get(Q, remaining, 0, Remaining),
    wp_json_get(Q, repos, [], RepoRows),
    wp_json_get(Q, tasks, [], TaskRows),
    wp_json_get(Q, records, [], Records),
    wp_json_get(Q, replayed, 0, Replayed),
    wp_json_get(Q, replay_passed, 0, ReplayPassed),
    wp_json_get(Q, replay_failed, 0, ReplayFailed),
    wp_json_get(Q, replay, [], ReplayRows),
    wp_json_get(Q, backup_path, '', BackupPath),
    wp_json_get(Q, export_file, '', ExportFileOut),
    (   wp_json_get(Q, export_exists, @(false), @(true))
    ->  ExportExistsS = yes
    ;   ExportExistsS = no
    ),
    wp_json_get(Q, exported, 0, Exported),
    wp_json_get(Q, import_file, '', ImportFileOut),
    (   wp_json_get(Q, import_exists, @(false), @(true))
    ->  ImportExistsS = yes
    ;   ImportExistsS = no
    ),
    wp_json_get(Q, import_scanned, 0, ImportScanned),
    wp_json_get(Q, imported, 0, Imported),
    wp_json_get(Q, import_duplicates, 0, ImportDuplicates),
    rr_bool(Pass, PassS),
    format("tool: bugyguard regressions  pass=~w~n", [PassS]),
    format("file: ~w  exists=~w  action=~w  entries=~w invalid=~w  matched=~w~n",
           [FileOut, ExistsS, ActOut, Entries, Invalid, Matched]),
    format("clear: removed=~w remaining=~w backup=~w~n",
           [Removed, Remaining, BackupPath]),
    format("export: file=~w exists=~w exported=~w~n",
           [ExportFileOut, ExportExistsS, Exported]),
    format("import: file=~w exists=~w scanned=~w imported=~w duplicates=~w~n",
           [ImportFileOut, ImportExistsS, ImportScanned, Imported,
            ImportDuplicates]),
    format("replay: replayed=~w passed=~w failed=~w timeout_ms=~w~n",
           [Replayed, ReplayPassed, ReplayFailed, Timeout]),
    forall(member(R, RepoRows),
           ( wp_json_get(R, repo, '', RN),
             wp_json_get(R, entries, 0, RE),
             format("repo: ~w entries=~w~n", [RN, RE])
           )),
    forall(member(T, TaskRows),
           ( wp_json_get(T, repo, '', TR),
             wp_json_get(T, task_id, '', TI),
             wp_json_get(T, entries, 0, TE),
             format("task: ~w ~w entries=~w~n", [TR, TI, TE])
           )),
    forall(member(RR, ReplayRows),
           ( wp_json_get(RR, repo, '', RPRepo),
             wp_json_get(RR, dir, '', RPDir),
             wp_json_get(RR, task_id, '', RPTask),
             wp_json_get(RR, command, '', RPCmd),
             wp_json_get(RR, expect_exit, 0, RPExpect),
             wp_json_get(RR, exit, 0, RPExit),
             wp_json_get(RR, pass, @(false), RPPassJ),
             ( RPPassJ == @(true) -> RPPassS = true ; RPPassS = false ),
             wp_json_get(RR, log_tail, '', RPTail),
             format("replay_row: ~w ~w expect=~w exit=~w pass=~w dir=~w command=~w tail=~w~n",
                    [RPRepo, RPTask, RPExpect, RPExit, RPPassS, RPDir,
                     RPCmd, RPTail])
           )),
    forall(member(Rec, Records),
           ( wp_json_get(Rec, repo, '', RR),
             wp_json_get(Rec, dir, '', RD),
             wp_json_get(Rec, task_id, '', RT),
             wp_json_get(Rec, command, '', RC),
             wp_json_get(Rec, expect_exit, 0, RX),
             wp_json_get(Rec, exit, 0, RE),
             wp_json_get(Rec, revision, '', RRv),
             wp_json_get(Rec, source_run, '', RSu),
             format("record: ~w ~w expect=~w exit=~w dir=~w rev=~w source=~w command=~w~n",
                    [RR, RT, RX, RE, RD, RRv, RSu, RC])
           )),
    format("artifacts: ~w~n", [Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

rr_bool(@(true), true) :- !.
rr_bool(@(false), false) :- !.
rr_bool(X, X).

rr_parse(Args, Opts) :-
    rr_loop(Args, rr_opts('', '', '', stats, none, 120000, '', '', ''), Opts).

rr_loop([], O, O).
rr_loop(['--file', F|As], rr_opts(_, R, T, A, L, TM, Out, EF, IF), O) :- !,
    rr_named('--file', F),
    rr_loop(As, rr_opts(F, R, T, A, L, TM, Out, EF, IF), O).
rr_loop(['--repo', R0|As], rr_opts(F, _, T, A, L, TM, Out, EF, IF), O) :- !,
    rr_named('--repo', R0),
    rr_loop(As, rr_opts(F, R0, T, A, L, TM, Out, EF, IF), O).
rr_loop(['--task', T0|As], rr_opts(F, R, _, A, L, TM, Out, EF, IF), O) :- !,
    rr_named('--task', T0),
    rr_loop(As, rr_opts(F, R, T0, A, L, TM, Out, EF, IF), O).
rr_loop(['--action', A0|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    ( memberchk(A0, [stats, list, clear, replay, export, import]) -> true
    ; throw(rr_usage('--action: stats, list, clear, replay, export or import'))
    ),
    rr_loop(As, rr_opts(F, R, T, A0, L, TM, Out, EF, IF), O).
rr_loop(['--stats'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, stats, L, TM, Out, EF, IF), O).
rr_loop(['--list'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, list, L, TM, Out, EF, IF), O).
rr_loop(['--clear'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, clear, L, TM, Out, EF, IF), O).
rr_loop(['--replay'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, replay, L, TM, Out, EF, IF), O).
rr_loop(['--export'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, export, L, TM, Out, EF, IF), O).
rr_loop(['--import'|As], rr_opts(F, R, T, _, L, TM, Out, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, import, L, TM, Out, EF, IF), O).
rr_loop(['--export-file', E0|As], rr_opts(F, R, T, A, L, TM, Out, _, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, A, L, TM, Out, E0, IF), O).
rr_loop(['--import-file', I0|As], rr_opts(F, R, T, A, L, TM, Out, EF, _), O) :- !,
    rr_loop(As, rr_opts(F, R, T, A, L, TM, Out, EF, I0), O).
rr_loop(['--limit', N0|As], rr_opts(F, R, T, A, _, TM, Out, EF, IF), O) :- !,
    ( atom_number(N0, N), integer(N), N >= 0 -> true
    ; throw(rr_usage('--limit: a non-negative integer'))
    ),
    rr_loop(As, rr_opts(F, R, T, A, N, TM, Out, EF, IF), O).
rr_loop(['--timeout-ms', N0|As], rr_opts(F, R, T, A, L, _, Out, EF, IF), O) :- !,
    ( atom_number(N0, N), integer(N), N > 0 -> true
    ; throw(rr_usage('--timeout-ms: a positive integer'))
    ),
    rr_loop(As, rr_opts(F, R, T, A, L, N, Out, EF, IF), O).
rr_loop(['--out', D|As], rr_opts(F, R, T, A, L, TM, _, EF, IF), O) :- !,
    rr_loop(As, rr_opts(F, R, T, A, L, TM, D, EF, IF), O).
rr_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(rr_usage(Why)).

%% An empty value is a shell variable that is not set. Read as no filter, or
%% as the default store, it would make a clear remove what nobody named.
rr_named(Opt, Value) :-
    (   Value \== '' -> true
    ;   format(atom(Why), '~w: an empty value', [Opt]),
        throw(rr_usage(Why))
    ).
