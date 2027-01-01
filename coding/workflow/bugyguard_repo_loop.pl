%% coding/workflow/bugyguard_repo_loop.pl -- Bugyguard repository-loop CLI.
%%
%%     cocolog -s coding/workflow/bugyguard_repo_loop.pl -- \
%%         --file SPEC.json [--out DIR]
%%
%% Runs coding/repo/loop.pl through the Bugyguard autonomous wrapper and writes
%% summary.json, rows.pl and report.md. Exit 0 only when the loop reached
%% accepted + documented + finalized + lessons.

:- use_module('coding/workflow/autonomous_repo_loop.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(rl_cli_main(Args0), E,
          ( format(user_error, "error: ~q~n", [E]), halt(1) )).

rl_cli_main(Args) :-
    rl_cli_parse(Args, rl_cli_opts(File, Out)),
    ( File == '' -> throw('--file SPEC.json is required') ; true ),
    (   catch(( read_file_to_codes(File, Codes), atom_codes(A, Codes),
                json_parse(A, Spec) ), _, fail)
    ->  true
    ;   throw('cannot read repository loop spec JSON')
    ),
    ( Out == '' -> Opts = [] ; Opts = [out(Out)] ),
    workflow_autonomous_repo_loop_run(Spec, Opts, Report),
    Report = wp_report(Pass, Summary, Usage, _, Sec, OutDir),
    wp_json_get(Summary, error, '', Err),
    wp_json_get(Summary, step_count, 0, Steps),
    wp_json_get(Summary, worktree_head, '', Head),
    wp_json_get(Summary, model_calls, 0, Calls),
    wp_json_get(Summary, model_tokens, 0, Tokens),
    rl_cli_bool(Pass, PassS),
    format("tool: bugyguard repo-loop~n"),
    format("pass: ~w steps=~w worktree_head=~w calls=~w tokens=~w~n",
           [PassS, Steps, Head, Calls, Tokens]),
    ( Err \== '' -> format("error: ~w~n", [Err]) ; true ),
    format("tokens: ~w~ntime: ~ws~nout: ~w~n", [Usage, Sec, OutDir]),
    ( Pass == true -> halt(0) ; halt(1) ).

rl_cli_bool(@(true), true) :- !.
rl_cli_bool(@(false), false) :- !.
rl_cli_bool(X, X).

rl_cli_parse(Args, Opts) :- rl_cli_loop(Args, rl_cli_opts('', ''), Opts).
rl_cli_loop([], O, O).
rl_cli_loop(['--file', F|As], rl_cli_opts(_, Out), O) :- !,
    rl_cli_loop(As, rl_cli_opts(F, Out), O).
rl_cli_loop(['--out', D|As], rl_cli_opts(F, _), O) :- !,
    rl_cli_loop(As, rl_cli_opts(F, D), O).
rl_cli_loop([X|_], _, _) :-
    format(atom(M), 'unknown argument ~w', [X]),
    throw(M).
