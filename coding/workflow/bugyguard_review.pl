%% coding/workflow/bugyguard_review.pl -- independent artifact review CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_review.pl -- --run DIR [--out FILE]
%%
%% Reviews a completed bugyguard run directory (prompt, bundle or repo task)
%% purely from its artifacts and repository evidence. Writes review.json
%% (or --out FILE) and exits 0 only when the run is accepted: every
%% consistency check passes and the run's own verdict is pass.

:- use_module('coding/workflow/review.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(rv_cli_main(Args0), E, (rv_cli_error(E), halt(1))).

rv_cli_error(rv_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
rv_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

rv_cli_main(Args) :-
    rv_cli_parse(Args, rv_cli_opts(Run, OutFile)),
    Run \== '',
    workflow_review_run(Run, [out_file(OutFile)], Report),
    Report = wp_report(Pass, Quality, _, _, _, _),
    wp_json_get(Quality, mode, '', Mode),
    wp_json_get(Quality, verdict, rejected, Verdict),
    wp_json_get(Quality, passed, 0, Passed),
    wp_json_get(Quality, failed, 0, Failed),
    wp_json_get(Quality, findings, [], Findings),
    wp_json_get(Quality, review_file, '', ReviewFile),
    rv_cli_bool(Pass, PassS),
    format("tool: bugyguard review~n"),
    format("run: ~w~nmode: ~w~nverdict: ~w~n", [Run, Mode, Verdict]),
    format("checks: pass=~w passed=~w failed=~w~n",
           [PassS, Passed, Failed]),
    forall(member(F, Findings),
           format("finding: ~w~n", [F])),
    format("review: ~w~n", [ReviewFile]),
    ( Pass == true -> halt(0) ; halt(1) ).

rv_cli_bool(@(true), true) :- !.
rv_cli_bool(@(false), false) :- !.
rv_cli_bool(X, X).

rv_cli_parse(Args, Opts) :-
    rv_cli_loop(Args, rv_cli_opts('', ''), Opts).

rv_cli_loop([], O, O).
rv_cli_loop(['--run', R|As], rv_cli_opts(_, Out), O) :- !,
    rv_cli_loop(As, rv_cli_opts(R, Out), O).
rv_cli_loop(['--out', F|As], rv_cli_opts(Run, _), O) :- !,
    rv_cli_loop(As, rv_cli_opts(Run, F), O).
rv_cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(rv_usage(Why)).
