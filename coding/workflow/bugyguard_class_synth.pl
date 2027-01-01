%% coding/workflow/bugyguard_class_synth.pl -- CLI for class-sheet synthesis.
%%
%%     cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
%%         --sheet-file SHEET.json [--cases-file CASES.json] [--out DIR]
%%         [--languages python,c,cocolog] [--action run|validate|list]
%%     cocolog -s coding/workflow/bugyguard_class_synth.pl -- \
%%         --prompt "class task text" [--repairs N] [--out DIR]
%%
%% Offline --sheet-file mode makes no model call. --prompt asks the live
%% model for a class sheet (facts only) and validates it before synthesis.
%% With no --cases-file each language compiles or loads its implementation and
%% calls no method.

:- use_module('coding/workflow/class_synth.pl').
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(cli_main(Args0), E, (cli_error(E), halt(1))).

cli_error(cli_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
cli_error(E) :- format(user_error, "error: ~w~n", [E]).

cli_main(Args) :-
    cli_parse(Args, Opts),
    Opts = cgs_opts(Action, SheetFile, CasesFile, Prompt, PromptFile, Out,
                    Languages, Repairs, Timeout),
    (   Action == list
    ->  cli_list
    ;   Options = [action(Action), sheet_file(SheetFile), cases_file(CasesFile),
                 prompt(Prompt), prompt_file(PromptFile), out(Out),
                 languages(Languages), repairs(Repairs), timeout(Timeout)],
        workflow_class_synth_run(Options, Report),
        Report = cgs_report(Pass, Q, Usage, Source, Sec, OutPath),
        cli_print(Pass, Action, Source, Q, Usage, Sec, OutPath),
        ( Pass == true -> halt(0) ; halt(1) )
    ).

cli_list :-
    cgs_features(Features),
    cgs_limits(Limits),
    format("tool: bugyguard class-synth~n"),
    forall(member(F, Features),
           ( format(atom(A), 'feature: ~w~n', [F]), write(A) )),
    forall(member(L, Limits),
           ( format(atom(A2), 'limit: ~w~n', [L]), write(A2) )),
    halt(0).

cli_print(Pass, Action, Source, Q, Usage, Sec, OutPath) :-
    cgs_bool_text(Pass, PassText),
    cgs_json_rf(Q, classes, [], ClassNames),
    cgs_json_rf(Q, method_count, 0, MethodCount),
    cgs_json_rf(Q, languages, [], Targets),
    cgs_json_rf(Q, total, 0, Total),
    cgs_json_rf(Q, passed, 0, Passed),
    cgs_json_rf(Q, test, json([]), Tests),
    cgs_json_rf(Tests, scenarios, 0, NScen),
    cgs_json_rf(Tests, cases, 0, NCases),
    cgs_json_rf(Q, errors, [], Errors),
    cgs_json_rf(Q, rows, [], Rows),
    cgs_json_rf(Usage, calls, 0, Calls),
    cgs_json_rf(Usage, prompt_tokens, 0, PT),
    cgs_json_rf(Usage, completion_tokens, 0, CT),
    format("tool: bugyguard class-synth~n"),
    format("action: ~w source=~w classes=~w methods=~w languages=~w pass=~w~n",
           [Action, Source, ClassNames, MethodCount, Targets, PassText]),
    format("tests: scenarios=~w cases=~w languages_passed=~w/~w seconds=~w~n",
           [NScen, NCases, Passed, Total, Sec]),
    forall(member(Row, Rows),
           ( cgs_json_rf(Row, language, '', Lang),
             cgs_json_rf(Row, pass, @(false), RowPass), cgs_bool_text(RowPass, RowPassText),
             cgs_json_rf(Row, cases, 0, RowCases),
             cgs_json_rf(Row, mismatches, [], Bad),
             length(Bad, NBad),
             cgs_json_rf(Row, missing, [], Miss),
             length(Miss, NMiss),
             cgs_json_rf(Row, cross_language_agree, @(false), CrossJ),
             cgs_bool_text(CrossJ, CrossText),
             cgs_json_rf(Row, exit, 0, Exit),
             cgs_json_rf(Row, implementation, '', Impl),
             Matched is RowCases - NBad - NMiss,
             format("language: ~w pass=~w matched=~w/~w cross=~w exit=~w implementation=~w~n",
                    [Lang, RowPassText, Matched, RowCases, CrossText, Exit, Impl])
           )),
    format("usage: calls=~w prompt_tokens=~w completion_tokens=~w~n", [Calls, PT, CT]),
    format("out: ~w~n", [OutPath]),
    ( Errors == [] -> true
    ; format("errors: ~q~n", [Errors])
    ).

cli_parse(Args, Opts) :-
    cli_loop(Args, cgs_opts(run, '', '', '', '', '', 'python,c,cocolog', 2, 120000), Opts).

cli_loop([], O, O).
cli_loop(['--action', A|As], cgs_opts(_, SF, CF, P, PF, Out, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, R, T), O).
cli_loop(['--sheet-file', F|As], cgs_opts(A, _, CF, P, PF, Out, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, F, CF, P, PF, Out, L, R, T), O).
cli_loop(['--cases-file', F|As], cgs_opts(A, SF, _, P, PF, Out, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, F, P, PF, Out, L, R, T), O).
cli_loop(['--prompt', P|As], cgs_opts(A, SF, CF, _, PF, Out, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, R, T), O).
cli_loop(['--prompt-file', F|As], cgs_opts(A, SF, CF, P, _, Out, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, F, Out, L, R, T), O).
cli_loop(['--out', D|As], cgs_opts(A, SF, CF, P, PF, _, L, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, D, L, R, T), O).
cli_loop(['--languages', L|As], cgs_opts(A, SF, CF, P, PF, Out, _, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, R, T), O).
cli_loop(['--targets', L|As], cgs_opts(A, SF, CF, P, PF, Out, _, R, T), O) :- !,
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, R, T), O).
cli_loop(['--repairs', R|As], cgs_opts(A, SF, CF, P, PF, Out, L, _, T), O) :- !,
    cli_number('--repairs', R, RN),
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, RN, T), O).
cli_loop(['--timeout', T|As], cgs_opts(A, SF, CF, P, PF, Out, L, R, _), O) :- !,
    cli_number('--timeout', T, TN),
    cli_loop(As, cgs_opts(A, SF, CF, P, PF, Out, L, R, TN), O).
cli_loop(['--help'|_], _, _) :-
    format("usage: bugyguard_class_synth -- --sheet-file FILE [--cases-file FILE] [--out DIR] [--languages python,c,cocolog] | --prompt TEXT~n"),
    halt(0).
cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(cli_usage(Why)).

cli_number(Flag, X, N) :-
    cgs_atom(X, A),
    (   catch(atom_number(A, N), _, fail), integer(N) -> true
    ;   format(atom(Why), '~w takes a whole number, not ~w', [Flag, X]),
        throw(cli_usage(Why))
    ).
