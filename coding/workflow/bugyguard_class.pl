%% coding/workflow/bugyguard_class.pl -- class-kernel CLI for bugyguard.
%%
%%     cocolog -s coding/workflow/bugyguard_class.pl -- --action run|list
%%             [--id TASK] [--out DIR] [--bank-file FILE]
%%
%% Carries reasoning-owned Python class libraries (BTree, MVCCStore) and runs
%% the master task bank tests with zero model calls.

:- use_module('coding/workflow/class_kernel.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(cli_main(Args0), E, (cli_error(E), halt(1))).

cli_error(cli_usage(Why)) :- !, format(user_error, "usage error: ~w~n", [Why]).
cli_error(ck_error(Why)) :- !, format(user_error, "error: ~w~n", [Why]).
cli_error(E) :- format(user_error, "error: ~w~n", [E]).

cli_main(Args) :-
    cli_parse(Args, cli_opts(Action, Id, Out, Bank)),
    workflow_class_kernel_run([action(Action), id(Id), out(Out), bank_file(Bank)], Report),
    Report = wp_report(Pass, Q, _, _, _, _),
    wp_json_get(Q, total, 0, Total),
    wp_json_get(Q, passed, 0, Passed),
    wp_json_get(Q, rows, [], Rows),
    cli_bool(Pass, PassS),
    format("tool: bugyguard class-kernel~n"),
    format("action: ~w source=class_library languages=python total=~w passed=~w pass=~w~n",
           [Action, Total, Passed, PassS]),
    forall(member(R, Rows),
           ( wp_json_get(R, id, '', TaskId),
             wp_json_get(R, entry, '', Entry),
             wp_json_get(R, pass, @(false), PassJ),
             wp_json_get(R, tests, 0, NTests),
             cli_bool(PassJ, PS),
             format("task: ~w entry=~w tests=~w pass=~w~n", [TaskId, Entry, NTests, PS])
           )),
    ( Pass == true -> halt(0) ; halt(1) ).

cli_bool(@(true), true) :- !.
cli_bool(@(false), false) :- !.
cli_bool(X, X).

cli_parse(Args, Opts) :-
    cli_loop(Args, cli_opts(run, '', '', 'coding/workflow/suites/evm_tasks.json'), Opts).

cli_loop([], O, O).
cli_loop(['--action', A|As], cli_opts(_, Id, Out, Bank), O) :- !,
    cli_loop(As, cli_opts(A, Id, Out, Bank), O).
cli_loop(['--id', I|As], cli_opts(A, _, Out, Bank), O) :- !,
    cli_loop(As, cli_opts(A, I, Out, Bank), O).
cli_loop(['--out', D|As], cli_opts(A, I, _, Bank), O) :- !,
    cli_loop(As, cli_opts(A, I, D, Bank), O).
cli_loop(['--bank-file', B|As], cli_opts(A, I, Out, _), O) :- !,
    cli_loop(As, cli_opts(A, I, Out, B), O).
cli_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(cli_usage(Why)).
