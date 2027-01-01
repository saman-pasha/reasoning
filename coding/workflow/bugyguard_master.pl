%% coding/workflow/bugyguard_master.pl -- master task contract artifact CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_master.pl -- --action list|export|validate|run
%%             [--id TASK] [--out DIR]
%%
%% Generates and validates the master task contract artifacts (spec, invariants,
%% transformations, obligations, facts, IR, tests, report) and writes
%% summary.json. Exit 0 only when every selected contract validates; the list
%% action runs no reference (validated=0, reference=not_run) and exits 0 where
%% a contract matches.

:- use_module('coding/workflow/master_contract.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(mast_cli_main(Args0), E, (mast_cli_error(E), halt(1))).

mast_cli_error(mast_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
mast_cli_error(mc_error(Why)) :- !,
    format(user_error, "error: ~w~n", [Why]).
mast_cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

mast_cli_main(Args) :-
    mast_parse(Args, mast_opts(Action, Id, Out)),
    workflow_master_run([action(Action), id(Id), out(Out)], Report),
    Report = wp_report(Pass, Q, _, _, _, _),
    wp_json_get(Q, action, '', ActionOut),
    wp_json_get(Q, selected, 0, Selected),
    wp_json_get(Q, exported, 0, Exported),
    wp_json_get(Q, validated, 0, Validated),
    wp_json_get(Q, failed, -1, Failed),
    wp_json_get(Q, tasks, [], Rows),
    mast_bool(Pass, PassS),
    format("tool: bugyguard master~n"),
    format("action: ~w selected=~w exported=~w validated=~w failed=~w pass=~w~n",
           [ActionOut, Selected, Exported, Validated, Failed, PassS]),
    forall(member(R, Rows),
           ( wp_json_get(R, id, '', TaskId), wp_json_get(R, entry, '', Entry),
             wp_json_get(R, invariants, 0, NI),
             wp_json_get(R, transformations, 0, NT),
             wp_json_get(R, obligations, 0, NO),
             wp_json_get(R, facts, 0, NF),
             wp_json_get(R, tests, 0, NTest),
             wp_json_get(R, reference_validate, not_run, ValJ),
             mast_bool(ValJ, VS),
             format("task: ~w entry=~w invariants=~w transformations=~w obligations=~w facts=~w tests=~w reference=~w~n",
                    [TaskId, Entry, NI, NT, NO, NF, NTest, VS])
           )),
    ( Pass == true -> halt(0) ; halt(1) ).

mast_bool(@(true), true) :- !.
mast_bool(@(false), false) :- !.
mast_bool(X, X).

mast_parse(Args, Opts) :-
    mast_loop(Args, mast_opts(validate, '', ''), Opts).

mast_loop([], O, O).
mast_loop(['--action', A|As], mast_opts(_, Id, Out), O) :- !,
    mast_loop(As, mast_opts(A, Id, Out), O).
mast_loop(['--id', I|As], mast_opts(A, _, Out), O) :- !,
    mast_loop(As, mast_opts(A, I, Out), O).
mast_loop(['--out', D|As], mast_opts(A, I, _), O) :- !,
    mast_loop(As, mast_opts(A, I, D), O).
mast_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(mast_usage(Why)).
