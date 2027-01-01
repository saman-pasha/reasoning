%% coding/workflow/bugyguard_counterexample.pl -- counterexample diagnosis CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_counterexample.pl -- --file SPEC.json [--out DIR]
%% Exit 0 when failure reproduces, reduction is minimal, invariants map and,
%% where repairs are configured, one of them passes its tests.

:- use_module('coding/workflow/counterexample.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(ce_cli_main(Args0), E, (format(user_error, "error: ~q~n", [E]), halt(1))).

ce_cli_main(Args) :-
    ce_cli_parse(Args, ce_cli_opts(File, Out0)),
    ( File == '' -> throw('--file SPEC.json is required') ; true ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes), json_parse(A, Spec) ), _, fail)
    ->  true ; throw('cannot read counterexample spec JSON') ),
    ( Out0 == '' -> Opts = [] ; Opts = [out(Out0)] ),
    workflow_counterexample_run(Spec, Opts, Report),
    Report = wp_report(Pass, Q, Usage, _, Sec, Out),
    wp_json_get(Q, minimal_length, 0, MinLen),
    wp_json_get(Q, trials, 0, Trials),
    wp_json_get(Q, mapped_invariants, 0, Mapped),
    wp_json_get(Q, repairs_passed, 0, Repairs),
    wp_json_get(Q, error, '', Err),
    ce_cli_bool(Pass, PassS),
    format("tool: bugyguard counterexample~n"),
    format("pass: ~w minimal_length=~w trials=~w invariants=~w repairs_passed=~w~n",
           [PassS, MinLen, Trials, Mapped, Repairs]),
    ( Err \== '' -> format("error: ~w~n", [Err]) ; true ),
    format("tokens: ~w~ntime: ~ws~nout: ~w~n", [Usage, Sec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

ce_cli_bool(@(true), true) :- !.
ce_cli_bool(@(false), false) :- !.
ce_cli_bool(X, X).

ce_cli_parse(Args, Opts) :- ce_cli_loop(Args, ce_cli_opts('', ''), Opts).
ce_cli_loop([], O, O).
ce_cli_loop(['--file', F|As], ce_cli_opts(_, Out), O) :- !, ce_cli_loop(As, ce_cli_opts(F, Out), O).
ce_cli_loop(['--out', D|As], ce_cli_opts(F, _), O) :- !, ce_cli_loop(As, ce_cli_opts(F, D), O).
ce_cli_loop([X|_], _, _) :- format(atom(M), 'unknown argument ~w', [X]), throw(M).
