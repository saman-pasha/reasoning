%% coding/workflow/bugyguard_semantic.pl -- semantic adversarial reviewer CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_semantic.pl -- --run DIR [--out FILE]
%%             [--probe-limit N]
%%
%% Reads a completed run directory and exercises new deterministic inputs
%% against generated targets (or checks configured external tests/acceptance
%% for repository runs). Writes semantic_review.json (or --out FILE) and exits
%% 0 only for the statuses adversarially_reviewed, externally_verified and
%% consistent_only.

:- use_module('coding/workflow/semantic_review.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(sem_cli_main(Args0), E, (sem_cli_error(E), halt(1))).

sem_cli_error(sem_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
sem_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

sem_cli_main(Args) :-
    sem_cli_parse(Args, sem_cli_opts(Run, OutFile, Limit)),
    ( Run \== '' -> true ; wp_is_program(['bugyguard_semantic.pl']), throw(sem_usage('--run RUN_DIR is required')) ),
    workflow_semantic_review_run(Run, [out_file(OutFile), probe_limit(Limit)], Report),
    Report = wp_report(Pass, Quality, _, _, _, _),
    wp_json_get(Quality, status, rejected, Status),
    wp_json_get(Quality, target_kind, '', Kind),
    wp_json_get(Quality, independent_execution, @(false), IndExec),
    wp_json_get(Quality, independent_oracle, @(false), IndOracle),
    wp_json_get(Quality, external_acceptance, not_configured, ExtAcc),
    wp_json_get(Quality, checks, [], Checks),
    wp_json_get(Quality, unresolved_risks, [], Risks),
    wp_json_get(Quality, review_file, '', ReviewFile),
    wp_json_get(Quality, probes, json([]), Probes),
    wp_json_get(Probes, call_count, 0, Calls),
    sem_cli_bool(Pass, PassS),
    format("tool: bugyguard semantic review~n"),
    format("run: ~w~nkind: ~w~nstatus: ~w~n", [Run, Kind, Status]),
    sem_cli_bool(IndExec, IndExecS),
    sem_cli_bool(IndOracle, IndOracleS),
    format("pass: ~w calls: ~w~n", [PassS, Calls]),
    format("trust: independent_execution=~w independent_oracle=~w external_acceptance=~w~n",
           [IndExecS, IndOracleS, ExtAcc]),
    forall(member(C, Checks),
           ( wp_json_get(C, name, '', N), wp_json_get(C, pass, @(false), PJ),
             sem_cli_bool(PJ, PS), wp_json_get(C, detail, '', D),
             format("check: ~w pass=~w ~w~n", [N, PS, D]) )),
    forall(member(R, Risks), format("risk: ~w~n", [R])),
    format("review: ~w~n", [ReviewFile]),
    ( Pass == true -> halt(0) ; halt(1) ).

sem_cli_bool(@(true), true) :- !.
sem_cli_bool(@(false), false) :- !.
sem_cli_bool(X, X).

sem_cli_parse(Args, Opts) :-
    sem_cli_loop(Args, sem_cli_opts('', '', 24), Opts).

sem_cli_loop([], O, O).
sem_cli_loop(['--run', R|As], sem_cli_opts(_, Out, L), O) :- !,
    sem_cli_loop(As, sem_cli_opts(R, Out, L), O).
sem_cli_loop(['--out', F|As], sem_cli_opts(Run, _, L), O) :- !,
    sem_cli_loop(As, sem_cli_opts(Run, F, L), O).
sem_cli_loop(['--probe-limit', N|As], sem_cli_opts(Run, Out, _), O) :- !,
    ( atom_number(N, V), integer(V), V > 0 -> true
    ; throw(sem_usage('probe-limit must be a positive integer')) ),
    sem_cli_loop(As, sem_cli_opts(Run, Out, V), O).
sem_cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(sem_usage(Why)).
