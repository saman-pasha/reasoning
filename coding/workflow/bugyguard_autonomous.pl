%% coding/workflow/bugyguard_autonomous.pl -- Bugyguard autonomous loop CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_autonomous.pl -- \
%%         --repo PATH [--out DIR] [--rounds N] [--jobs N]
%%         [--review-secs N] [--rules-file FILE] [--no-commit]
%%
%% Runs the reasoning-owned repository loop over a checkout with no
%% uncommitted change and writes summary.json, rounds.jsonl, report.md and
%% test.log. Exit 0 only when at least one bounded task became a tested
%% repository step and test/run.sh passed. With --no-commit the step is a
%% commit of its clone alone, and test/run.sh runs there.

:- use_module('coding/workflow/autonomous.pl').
:- use_module(library(json)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(aut_cli_main(Args0), E, (format(user_error, "error: ~q~n", [E]), halt(1))).

aut_cli_main(Args) :-
    aut_cli_parse(Args, aut_opts(Repo, Out0, Rounds, Jobs, Review, Rules, Commit)),
    ( Repo == '' -> throw('--repo PATH is required') ; true ),
    Spec = json([repo-Repo, out-Out0, rounds-Rounds, jobs-Jobs,
                 review_secs-Review, rules_file-Rules,
                 commit-Commit]),
    workflow_autonomous_run(Spec, [], Report),
    Report = wp_report(Pass, Quality, Usage, _, Sec, Out),
    wp_json_get(Quality, error, '', Err),
    wp_json_get(Quality, completed_rounds, 0, Done),
    wp_json_get(Quality, fallback_rounds, 0, Fall),
    wp_json_get(Quality, final_revision, '', Rev),
    wp_json_get(Quality, test, json([]), Test),
    wp_json_get(Test, status, '', TestStatus),
    aut_cli_bool(Pass, PassS),
    format("tool: bugyguard autonomous~n"),
    format("pass: ~w completed_rounds=~w fallback_rounds=~w final=~w test=~w~n",
           [PassS, Done, Fall, Rev, TestStatus]),
    ( Err \== '' -> format("error: ~w~n", [Err]) ; true ),
    format("tokens: ~w~ntime: ~ws~nout: ~w~n", [Usage, Sec, Out]),
    ( Pass == true -> halt(0) ; halt(1) ).

aut_cli_bool(@(true), true) :- !.
aut_cli_bool(@(false), false) :- !.
aut_cli_bool(X, X).

aut_cli_parse(Args, Opts) :-
    aut_cli_loop(Args, aut_opts('', '', 2, 2, 0, '', @(true)), Opts).

aut_cli_loop([], O, O).
aut_cli_loop(['--repo', R|As], aut_opts(_, Out, N, J, Rv, Rf, C), O) :- !,
    aut_cli_loop(As, aut_opts(R, Out, N, J, Rv, Rf, C), O).
aut_cli_loop(['--out', D|As], aut_opts(R, _, N, J, Rv, Rf, C), O) :- !,
    aut_cli_loop(As, aut_opts(R, D, N, J, Rv, Rf, C), O).
aut_cli_loop(['--rounds', N|As], aut_opts(R, O0, _, J, Rv, Rf, C), O) :- !,
    aut_cli_int(N, V),
    aut_cli_loop(As, aut_opts(R, O0, V, J, Rv, Rf, C), O).
aut_cli_loop(['--jobs', N|As], aut_opts(R, O0, Rr, _, Rv, Rf, C), O) :- !,
    aut_cli_int(N, V),
    aut_cli_loop(As, aut_opts(R, O0, Rr, V, Rv, Rf, C), O).
aut_cli_loop(['--review-secs', N|As], aut_opts(R, O0, Rr, J, _, Rf, C), O) :- !,
    aut_cli_int(N, V),
    aut_cli_loop(As, aut_opts(R, O0, Rr, J, V, Rf, C), O).
aut_cli_loop(['--rules-file', F|As], aut_opts(R, O0, Rr, J, Rv, _, C), O) :- !,
    aut_cli_loop(As, aut_opts(R, O0, Rr, J, Rv, F, C), O).
aut_cli_loop(['--no-commit'|As], aut_opts(R, O0, Rr, J, Rv, Rf, _), O) :- !,
    aut_cli_loop(As, aut_opts(R, O0, Rr, J, Rv, Rf, @(false)), O).
aut_cli_loop([X|_], _, _) :-
    format(atom(M), 'unknown argument ~w', [X]),
    throw(M).

aut_cli_int(A, V) :-
    ( atom_number(A, V0), integer(V0), V0 >= 0 -> V = V0
    ; throw('argument must be a non-negative integer') ).
