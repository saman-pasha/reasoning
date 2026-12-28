%% coding/workflow/bugyguard_suite.pl -- built-in E-vs-M programming task bank CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_suite.pl -- [OPTION ...]
%%
%% Lists, exports or validates the curated E-vs-M programming benchmark
%% tasks. Export writes suite.json, tests/<id>.py and summary.json; run the
%% exported suite with coding/workflow/bugyguard_bench.pl -- --file suite.json.
%%
%% Options:
%%   --action ACTION      list (default), export or validate
%%   --difficulty D       all (default), easy, medium, hard or expert
%%   --category CAT       exact category filter
%%   --id TASK            exact task id filter
%%   --limit N            limit selected tasks (0 = no limit)
%%   --name NAME          exported campaign name
%%   --repeat N           exported campaign repeat (1)
%%   --repairs N          E-arm fact repair budget (2)
%%   --suite-file FILE    task bank JSON (default coding/workflow/suites/evm_tasks.json)
%%   --out DIR            output directory
%%
%% Exit 0 when the action succeeds (including all validated references).

:- use_module('coding/workflow/bench_suite.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(bs_cli_main(Args0), E, (bs_cli_error(E), halt(1))).

bs_cli_error(bs_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
bs_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

bs_cli_main(Args) :-
    bs_cli_parse(Args, bs_opts(Action, Difficulty, Category, Id, Limit,
                              Name, Repeat, Repairs, SuiteFile, Out0)),
    (   Out0 == ''
    ->  wp_mkdir_p('coding/workflow/runs'),
        get_time(T0), Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/suite-~d', [Ti])
    ;   Out = Out0
    ),
    wp_ensure_dir(Out),
    Options = [action(Action), difficulty(Difficulty),
               category(Category), id(Id), limit(Limit),
               name(Name), repeat(Repeat), repairs(Repairs),
               suite_file(SuiteFile), out(Out)],
    catch(workflow_bench_suite_run(Options, Report), bs_error(Msg),
          throw(bs_usage(Msg))),
    Report = wp_report(Pass, Q, _, _, TotalSec, _Out),
    wp_json_get(Q, action, '', ActOut),
    wp_json_get(Q, bank_file, '', Bank),
    wp_json_get(Q, total, 0, Total),
    wp_json_get(Q, matched, 0, Matched),
    wp_json_get(Q, selected, 0, Selected),
    wp_json_get(Q, suite_file, '', SuiteFileOut),
    wp_json_get(Q, tests_dir, '', TestsDir),
    wp_json_get(Q, exported, 0, Exported),
    wp_json_get(Q, validated, 0, Validated),
    wp_json_get(Q, failed, -1, Failed),
    wp_json_get(Q, validation, [], ValidationRows),
    wp_json_get(Q, tasks, [], TaskRows),
    bs_cli_bool(Pass, PassS),
    format("tool: bugyguard suite  pass=~w~n", [PassS]),
    format("action: ~w  bank=~w~n", [ActOut, Bank]),
    format("filters: difficulty=~w category=~w id=~w limit=~w~n",
           [Difficulty, Category, Id, Limit]),
    format("scope: total=~w matched=~w selected=~w~n",
           [Total, Matched, Selected]),
    format("export: exported=~w suite=~w tests=~w~n",
           [Exported, SuiteFileOut, TestsDir]),
    format("validate: validated=~w failed=~w~n", [Validated, Failed]),
    forall(member(Row, ValidationRows),
           ( wp_json_get(Row, id, '', RId),
             wp_json_get(Row, difficulty, '', RDiff),
             wp_json_get(Row, pass, @(false), RPassJ),
             ( RPassJ == @(true) -> RPassS = true ; RPassS = false ),
             wp_json_get(Row, exit, 0, RExit),
             format("validation: ~w (~w) pass=~w exit=~w~n",
                    [RId, RDiff, RPassS, RExit])
           )),
    forall(member(Row, TaskRows),
           ( wp_json_get(Row, id, '', TId),
             wp_json_get(Row, difficulty, '', TDiff),
             wp_json_get(Row, category, '', TCat),
             wp_json_get(Row, test_count, 0, TCount),
             format("task: ~w (~w/~w) tests=~w~n",
                    [TId, TDiff, TCat, TCount])
           )),
    format("time: ~ws~nartifacts: ~w~n", [TotalSec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

bs_cli_bool(@(true), true) :- !.
bs_cli_bool(@(false), false) :- !.
bs_cli_bool(X, X).

bs_cli_parse(Args, Opts) :-
    bs_cli_loop(Args,
        bs_opts(list, all, '', '', 0, 'bugyguard-evm-suite', 1, 2,
                'coding/workflow/suites/evm_tasks.json', ''), Opts).

bs_cli_loop([], O, O).
bs_cli_loop(['--action', A0|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O), Res) :- !,
    ( memberchk(A0, [list, export, validate]) -> true
    ; throw(bs_usage('--action: list, export or validate'))
    ),
    bs_cli_loop(As, bs_opts(A0, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--list'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O), Res) :- !,
    bs_cli_loop(As, bs_opts(list, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--export'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O), Res) :- !,
    bs_cli_loop(As, bs_opts(export, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--validate'|As],
            bs_opts(_, D, C, I, L, N, R, P, F, O), Res) :- !,
    bs_cli_loop(As, bs_opts(validate, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--difficulty', D0|As],
            bs_opts(A, _, C, I, L, N, R, P, F, O), Res) :- !,
    bs_cli_atom(D0, D),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--category', C0|As],
            bs_opts(A, D, _, I, L, N, R, P, F, O), Res) :- !,
    bs_cli_atom(C0, C),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--id', I0|As],
            bs_opts(A, D, C, _, L, N, R, P, F, O), Res) :- !,
    bs_cli_atom(I0, I),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--limit', L0|As],
            bs_opts(A, D, C, I, _, N, R, P, F, O), Res) :- !,
    ( atom_number(L0, Lx), integer(Lx), Lx >= 0 -> true
    ; throw(bs_usage('--limit: a non-negative integer'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, Lx, N, R, P, F, O), Res).
bs_cli_loop(['--name', N0|As],
            bs_opts(A, D, C, I, L, _, R, P, F, O), Res) :- !,
    bs_cli_atom(N0, N),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--repeat', R0|As],
            bs_opts(A, D, C, I, L, N, _, P, F, O), Res) :- !,
    ( atom_number(R0, Rx), integer(Rx), Rx >= 1 -> true
    ; throw(bs_usage('--repeat: an integer at least 1'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, Rx, P, F, O), Res).
bs_cli_loop(['--repairs', P0|As],
            bs_opts(A, D, C, I, L, N, R, _, F, O), Res) :- !,
    ( atom_number(P0, Px), integer(Px), Px >= 0 -> true
    ; throw(bs_usage('--repairs: a non-negative integer'))
    ),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, Px, F, O), Res).
bs_cli_loop(['--suite-file', F0|As],
            bs_opts(A, D, C, I, L, N, R, P, _, O), Res) :- !,
    bs_cli_atom(F0, F),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--file', F0|As],
            bs_opts(A, D, C, I, L, N, R, P, _, O), Res) :- !,
    bs_cli_atom(F0, F),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop(['--out', O0|As],
            bs_opts(A, D, C, I, L, N, R, P, F, _), Res) :- !,
    bs_cli_atom(O0, O),
    bs_cli_loop(As, bs_opts(A, D, C, I, L, N, R, P, F, O), Res).
bs_cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(bs_usage(Why)).

bs_cli_atom(X, A) :-
    ( atom(X) -> A = X
    ; string(X) -> atom_string(A, X)
    ; A = ''
    ).
