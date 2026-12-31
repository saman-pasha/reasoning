%% coding/workflow/bugyguard_knowledge.pl -- typed knowledge ledger CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_knowledge.pl -- --file SPEC.json [--out DIR]
%% Exit 0 when candidates were evaluated and persisted in the ledger.

:- use_module('coding/workflow/knowledge_loop.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(kn_cli_main(Args0), E, (format(user_error, "error: ~q~n", [E]), halt(1))).

kn_cli_main(Args) :-
    kn_cli_parse(Args, kn_cli_opts(File, Out0)),
    File \== '',
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes), json_parse(A, Spec) ), _, fail)
    ->  true ; throw('cannot read knowledge spec JSON') ),
    ( Out0 == '' -> get_time(T), Ti is round(T), format(atom(Out), 'coding/workflow/runs/knowledge-~d', [Ti])
    ; Out = Out0 ),
    workflow_knowledge_run(Spec, [out(Out)], Report),
    Report = wp_report(Pass, Q, Usage, _, Sec, _),
    wp_json_get(Q, verified_count, 0, NV), wp_json_get(Q, rejected_count, 0, NR),
    wp_json_get(Q, ledger_file, '', Ledger), wp_json_get(Q, error, '', Err),
    kn_cli_bool(Pass, PassS),
    format("tool: bugyguard knowledge~n"),
    format("pass: ~w verified=~w rejected=~w ledger=~w~n", [PassS, NV, NR, Ledger]),
    ( Err \== '' -> format("error: ~w~n", [Err]) ; true ),
    format("tokens: ~w~ntime: ~ws~nout: ~w~n", [Usage, Sec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

kn_cli_bool(@(true), true) :- !.
kn_cli_bool(@(false), false) :- !.
kn_cli_bool(X, X).

kn_cli_parse(Args, Opts) :- kn_cli_loop(Args, kn_cli_opts('', ''), Opts).
kn_cli_loop([], O, O).
kn_cli_loop(['--file', F|As], kn_cli_opts(_, Out), O) :- !, kn_cli_loop(As, kn_cli_opts(F, Out), O).
kn_cli_loop(['--out', D|As], kn_cli_opts(F, _), O) :- !, kn_cli_loop(As, kn_cli_opts(F, D), O).
kn_cli_loop([X|_], _, _) :- format(atom(M), 'unknown argument ~w', [X]), throw(M).
