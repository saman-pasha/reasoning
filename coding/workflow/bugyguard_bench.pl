%% coding/workflow/bugyguard_bench.pl -- bugyguard benchmark campaign CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_bench.pl -- --file SUITE.json [OPTION ...]
%%
%% SUITE.json is read by workflow_campaign_run/3: name, repeat, review,
%% cache, optional baseline (previous campaign.json), optional resume
%% (previous campaign.json whose accepted matching rows are reused when its
%% sibling manifest.json verifies or is absent) and tasks
%% (prompt or repo-task specs). Writes campaign.json, campaign.md, rows.jsonl
%% and per-run artifacts under runs/; prints aggregate quality, tokens, time
%% and review metrics.
%%
%% Options:
%%   --file FILE         campaign suite JSON (required)
%%   --out DIR           campaign artifact directory
%%   --repeat N          override repeat count
%%   --baseline FILE     compare against a previous campaign.json
%%   --resume FILE       reuse accepted rows from a previous campaign.json
%%   --only NAMES        comma-separated task names to run
%%   --skip NAMES        comma-separated task names to skip
%%   --fail-fast         stop after the first rejected task row
%%   --min-pass-rate R   campaign pass threshold 0..1 (default 1)
%%   --no-review         skip per-task independent review
%%   --review            force per-task review on
%%   --history-file FILE history JSONL file
%%   --no-history        disable history
%%
%% Exit 0 when the campaign passes (all rows accepted by default, or the
%% complete-row pass rate meets --min-pass-rate/spec min_pass_rate).

:- use_module('coding/workflow/campaign.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(cb_cli_main(Args0), E, (cb_cli_error(E), halt(1))).

cb_cli_error(cb_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
cb_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

cb_cli_main(Args) :-
    cb_parse(Args, Opts),
    Opts = cb_opts(File, Out0, Repeat, Baseline, Resume, Review, HistFile,
                   Only, Skip, FailFast, MinPassRate),
    File \== '',
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Suite) ), _, fail)
    ->  true
    ;   format(atom(Why), 'cannot read campaign JSON ~w', [File]),
        throw(cb_usage(Why))
    ),
    (   Out0 == ''
    ->  cb_ensure_dir('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/campaign-~d', [Ti])
    ;   Out = Out0
    ),
    cb_ensure_dir(Out),
    cb_build_options(Out, Repeat, Baseline, Resume, Review, HistFile,
                     Only, Skip, FailFast, MinPassRate, Options),
    workflow_campaign_run(Suite, Options, Report),
    Report = wp_report(Pass, Q, Usage, _Source, TotalSec, _Out),
    wp_json_get(Q, name, '', Name),
    wp_json_get(Q, repeat, 0, RepeatOut),
    wp_json_get(Q, total_tasks, 0, Total),
    wp_json_get(Q, passed, 0, Passed),
    wp_json_get(Q, failed, 0, Failed),
    wp_json_get(Q, pass_rate, 0, PassRateOut),
    wp_json_get(Q, min_pass_rate, 1, MinPassRateOut),
    wp_json_get(Q, tasks, [], Summaries),
    wp_json_get(Q, totals, json([]), Totals),
    wp_json_get(Q, pairs, [], Pairs),
    wp_json_get(Q, resume, @(null), ResumeOut),
    wp_json_get(Q, manifest, @(null), ManifestField),
    wp_json_get(Q, fail_fast, @(false), FFJ),
    wp_json_get(Q, stopped_early, @(false), StopJ),
    wp_json_get(Q, review_metrics, json([]), RevMetrics),
    wp_json_get(RevMetrics, passed, 0, RevPassed),
    wp_json_get(RevMetrics, failed, 0, RevFailed),
    wp_json_get(RevMetrics, total, 0, RevTotal),
    wp_json_get(RevMetrics, findings, [], RevFindings),
    length(RevFindings, NRevFindings),
    wp_json_get(Totals, calls, 0, Calls),
    wp_json_get(Totals, prompt_tokens, 0, Prompt),
    wp_json_get(Totals, completion_tokens, 0, Completion),
    wp_json_get(Totals, model_seconds, 0, ModelSec),
    wp_json_get(Q, error, '', Error),
    cb_bool(Pass, PassS),
    format("tool: bugyguard campaign~n"),
    format("campaign: ~w  pass=~w  repeat=~w~n", [Name, PassS, RepeatOut]),
    format("gate: pass_rate=~w  min_pass_rate=~w~n",
           [PassRateOut, MinPassRateOut]),
    (   Only == [], Skip == []
    ->  true
    ;   format("filters: only=~w skip=~w~n", [Only, Skip])
    ),
    (   FFJ == @(true)
    ->  ( StopJ == @(true) -> StopS = true ; StopS = false ),
        format("fail_fast: true  stopped_early=~w~n", [StopS])
    ;   true
    ),
    forall(member(S, Summaries),
           ( wp_json_get(S, name, '', SN),
             wp_json_get(S, kind, '', SK),
             wp_json_get(S, runs, 0, SRuns),
             wp_json_get(S, passed_runs, 0, SPass),
             wp_json_get(S, calls, 0, SCalls),
             wp_json_get(S, total_seconds, 0, STotal),
             format("task: ~w (~w) passed=~w/~w calls=~w time=~ws~n",
                    [SN, SK, SPass, SRuns, SCalls, STotal])
           )),
    forall(member(PR, Pairs),
           ( wp_json_get(PR, name, '', PN),
             wp_json_get(PR, e_pass_at_1, @(false), PEP),
             ( PEP == @(true) -> PEPS = true ; PEPS = false ),
             wp_json_get(PR, m_pass_at_1, @(false), PMP),
             ( PMP == @(true) -> PMPS = true ; PMPS = false ),
             wp_json_get(PR, passed_runs_delta, 0, PPD),
             wp_json_get(PR, calls_delta, 0, PCD),
             format("pair: ~w E=~w M=~w passed_delta=~w calls_delta=~w~n",
                    [PN, PEPS, PMPS, PPD, PCD])
           )),
    (   ManifestField = json(_)
    ->  wp_json_get(ManifestField, file, '', ManFile),
        wp_json_get(ManifestField, file_count, 0, ManFiles),
        format("manifest: file=~w files=~w~n", [ManFile, ManFiles])
    ;   true
    ),
    (   ResumeOut == @(null)
    ->  true
    ;   wp_json_get(ResumeOut, file, '', ResumeFile),
        wp_json_get(ResumeOut, previous_rows, 0, PrevRowsN),
        wp_json_get(ResumeOut, reused, 0, ReusedN),
        wp_json_get(ResumeOut, rerun, 0, RerunN),
        wp_json_get(ResumeOut, manifest_status, missing, ResManStatus),
        format("resume: file=~w previous_rows=~w reused=~w rerun=~w manifest_status=~w~n",
               [ResumeFile, PrevRowsN, ReusedN, RerunN, ResManStatus]),
        wp_json_get(ResumeOut, manifest_error, '', ResManError),
        ( ResManError \== '' ->
            format("resume_manifest_error: ~w~n", [ResManError])
        ; true
        )
    ),
    format("review: passed=~w failed=~w total=~w findings=~w~n",
           [RevPassed, RevFailed, RevTotal, NRevFindings]),
    format("totals: tasks=~w passed=~w failed=~w calls=~w prompt_tokens=~w completion_tokens=~w model_seconds=~ws~n",
           [Total, Passed, Failed, Calls, Prompt, Completion, ModelSec]),
    ( Error \== '' -> format("error: ~w~n", [Error]) ; true ),
    format("tokens: ~w~ntime: ~ws~nartifacts: ~w~n",
           [Usage, TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

cb_build_options(Out, Repeat, Baseline, Resume, Review, HistFile,
                 Only, Skip, FailFast, MinPassRate, Options) :-
    Base = [out(Out), history_file(HistFile)],
    ( integer(Repeat), Repeat >= 1 -> R = [repeat(Repeat)] ; R = [] ),
    ( atom(Baseline), Baseline \== '' -> B = [baseline(Baseline)] ; B = [] ),
    ( atom(Resume), Resume \== '' -> RSM = [resume(Resume)] ; RSM = [] ),
    ( Only == [] -> OO = [] ; OO = [only(Only)] ),
    ( Skip == [] -> SS = [] ; SS = [skip(Skip)] ),
    ( FailFast == true -> FF = [fail_fast(true)] ; FF = [] ),
    ( number(MinPassRate) -> MPR = [min_pass_rate(MinPassRate)] ; MPR = [] ),
    ( Review == on -> V = [review(true)]
    ; Review == off -> V = [review(false)]
    ; V = []
    ),
    append(Base, R, A),
    append(A, B, C0),
    append(C0, RSM, C1),
    append(C1, OO, C2),
    append(C2, SS, C3),
    append(C3, FF, C4),
    append(C4, MPR, C5),
    append(C5, V, Options).

cb_bool(@(true), true) :- !.
cb_bool(@(false), false) :- !.
cb_bool(X, X).

cb_parse(Args, Opts) :-
    cb_loop(Args, cb_opts('', '', 0, '', '', default, auto, [], [], false,
                          none),
            Opts).

cb_loop([], O, O).
cb_loop(['--file', F|As],
        cb_opts(_, Out, R, B, S, V, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H, O1, S1, FF, MP), O).
cb_loop(['--out', D|As],
        cb_opts(F, _, R, B, S, V, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, D, R, B, S, V, H, O1, S1, FF, MP), O).
cb_loop(['--repeat', N0|As],
        cb_opts(F, Out, _, B, S, V, H, O1, S1, FF, MP), O) :- !,
    ( atom_number(N0, N), integer(N), N >= 1 -> true
    ; throw(cb_usage('--repeat: an integer at least 1'))
    ),
    cb_loop(As, cb_opts(F, Out, N, B, S, V, H, O1, S1, FF, MP), O).
cb_loop(['--baseline', B0|As],
        cb_opts(F, Out, R, _, S, V, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B0, S, V, H, O1, S1, FF, MP), O).
cb_loop(['--resume', S0|As],
        cb_opts(F, Out, R, B, _, V, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S0, V, H, O1, S1, FF, MP), O).
cb_loop(['--only', N0|As],
        cb_opts(F, Out, R, B, S, V, H, _, S1, FF, MP), O) :- !,
    cb_cli_name_list(N0, Only),
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H, Only, S1, FF, MP), O).
cb_loop(['--skip', N0|As],
        cb_opts(F, Out, R, B, S, V, H, O1, _, FF, MP), O) :- !,
    cb_cli_name_list(N0, Skip),
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H, O1, Skip, FF, MP), O).
cb_loop(['--fail-fast'|As],
        cb_opts(F, Out, R, B, S, V, H, O1, S1, _, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H, O1, S1, true, MP), O).
cb_loop(['--min-pass-rate', R0|As],
        cb_opts(F, Out, R, B, S, V, H, O1, S1, FF, _), O) :- !,
    ( atom_number(R0, RN), number(RN), RN >= 0, RN =< 1 -> true
    ; throw(cb_usage('--min-pass-rate: a number between 0 and 1'))
    ),
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H, O1, S1, FF, RN), O).
cb_loop(['--no-review'|As],
        cb_opts(F, Out, R, B, S, _, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, off, H, O1, S1, FF, MP), O).
cb_loop(['--review'|As],
        cb_opts(F, Out, R, B, S, _, H, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, on, H, O1, S1, FF, MP), O).
cb_loop(['--history-file', H0|As],
        cb_opts(F, Out, R, B, S, V, _, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, V, H0, O1, S1, FF, MP), O).
cb_loop(['--no-history'|As],
        cb_opts(F, Out, R, B, S, V, _, O1, S1, FF, MP), O) :- !,
    cb_loop(As, cb_opts(F, Out, R, B, S, V, off, O1, S1, FF, MP), O).
cb_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(cb_usage(Why)).

cb_cli_name_list(N0, Names) :-
    cb_atom(N0, A),
    atom_string(A, Str),
    split_string(Str, ",", " \t", Parts0),
    findall(P,
            ( member(X, Parts0),
              atom_string(P, X),
              P \== ''
            ),
            Names).

cb_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ), !.

cb_ensure_dir(Dir) :-
    (   exists_directory(Dir)
    ->  true
    ;   catch(make_directory(Dir), _, true)
    ).
