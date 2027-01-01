%% coding/workflow/run.pl -- command line for the general reasoning workflow.
%%
%%     cocolog -s coding/workflow/run.pl -- [OPTION ...]
%%
%% Runs the six-stage reasoning workflow on a registered problem and writes
%% JSON artifacts to the output directory. Exit 0 when both proof
%% obligations and reference execution pass, 1 otherwise.
%%
%% Options:
%%   --problem P        btree (default), counter, counter-faulty,
%%                      stable_sort, running_max, word_count, mvccs
%%   --out DIR          artifact directory
%%                      (default coding/workflow/runs/<problem>)
%%   --steps N          steps in each random trace (60)
%%   --proof-seeds A,B  random seeds for proof traces (101,102)
%%   --exec-seeds A,B   random seeds for execution traces (201,202,203,204)
%%   --repairs N        repair attempts per failing trace (2)
%%   --knowledge-attempts N  model knowledge rounds at most (3)
%%
%% The model (stage 1) is library(reasoning/live)'s: with no model ready
%% (no key and no stub) the domain's seed facts are used and
%% knowledge_source is seed. REASON_LIVE_KEY / REASON_LIVE_URL /
%% REASON_LIVE_MODEL configure a model, e.g. the local bonsai-9b-q2
%% OpenAI-compatible server.

:- use_module('coding/workflow/workflow.pl').
:- use_module('coding/workflow/domains/btree.pl').
:- use_module('coding/workflow/domains/counter.pl').
:- use_module('coding/workflow/domains/counter_faulty.pl').
:- use_module('coding/workflow/domains/task_stable_sort.pl').
:- use_module('coding/workflow/domains/task_running_max.pl').
:- use_module('coding/workflow/domains/task_word_count.pl').
:- use_module('coding/workflow/domains/task_mvccs.pl').

:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    (   catch(run_cli(Args0), E, (cli_error(E), halt(1)))
    ->  true
    ;   cli_error('the run gave no report'), halt(1)
    ).

cli_error(pa_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
cli_error(E) :-
    format(user_error, "error: ~w~n", [E]).

run_cli(Args) :-
    parse_args(Args, opts(ProblemName, Out0, Steps, ProofSeeds, ExecSeeds,
                          Repairs, Attempts)),
    problem_key(ProblemName, Domain),
    (   Out0 == ''
    ->  ensure_dir('coding/workflow/runs'),
        format(atom(Out), 'coding/workflow/runs/~w', [ProblemName])
    ;   Out = Out0
    ),
    domain_id(Domain, Id),
    Options = [out(Out), steps(Steps), proof_seeds(ProofSeeds),
               exec_seeds(ExecSeeds), repairs(Repairs),
               knowledge_attempts(Attempts)],
    workflow_run(Domain, Options, Report),
    Report = wf_report(Pass, Quality, Usage, Source, Total, OutPath),
    wf_json_get(Quality, proof_pass, no, ProofPass),
    wf_json_get(Quality, execution_pass, no, ExecPass),
    wf_json_get(Quality, obligations_checked, 0, Obligations),
    wf_json_get(Quality, proof_traces, 0, ProofTraces),
    wf_json_get(Quality, execution_traces, 0, ExecTraces),
    wf_json_get(Quality, counterexamples, 0, Ces),
    wf_json_get(Quality, repairs_succeeded, 0, Repaired),
    display_bool(Pass, PassS),
    display_bool(ProofPass, ProofS),
    display_bool(ExecPass, ExecS),
    format("problem: ~w~n", [Id]),
    format("quality: pass=~w proof=~w execution=~w obligations=~w traces=~w/~w counterexamples=~w repairs=~w~n",
           [PassS, ProofS, ExecS, Obligations, ProofTraces,
            ExecTraces, Ces, Repaired]),
    format("knowledge: source=~w tokens=~w~n", [Source, Usage]),
    format("time: ~ws~n", [Total]),
    format("artifacts: ~w~n", [OutPath]),
    (   Pass == true
    ->  halt(0)
    ;   halt(1)
    ).

display_bool(@(true), true) :- !.
display_bool(@(false), false) :- !.
display_bool(X, X).

parse_args(Args, Opts) :-
    pa_loop(Args, opts(btree, '', 60, [101,102],
                       [201,202,203,204], 2, 3), Opts).

pa_loop([], O, O).
pa_loop(['--problem', P|As], opts(_, Out, S, PS, ES, R, A), O) :- !,
    pa_loop(As, opts(P, Out, S, PS, ES, R, A), O).
pa_loop(['--out', D|As], opts(P, _, S, PS, ES, R, A), O) :- !,
    pa_loop(As, opts(P, D, S, PS, ES, R, A), O).
pa_loop(['--steps', N0|As], opts(P, Out, _, PS, ES, R, A), O) :- !,
    (   atom_number(N0, N), integer(N), N >= 0
    ->  true
    ;   throw(pa_usage('--steps: a non-negative integer'))
    ),
    pa_loop(As, opts(P, Out, N, PS, ES, R, A), O).
pa_loop(['--proof-seeds', L0|As], opts(P, Out, S, _, ES, R, A), O) :- !,
    (   parse_ints(L0, L), L \== []
    ->  true
    ;   throw(pa_usage('--proof-seeds: comma-separated integers'))
    ),
    pa_loop(As, opts(P, Out, S, L, ES, R, A), O).
pa_loop(['--exec-seeds', L0|As], opts(P, Out, S, PS, _, R, A), O) :- !,
    (   parse_ints(L0, L), L \== []
    ->  true
    ;   throw(pa_usage('--exec-seeds: comma-separated integers'))
    ),
    pa_loop(As, opts(P, Out, S, PS, L, R, A), O).
pa_loop(['--repairs', R0|As], opts(P, Out, S, PS, ES, _, A), O) :- !,
    (   atom_number(R0, R), integer(R), R >= 0
    ->  true
    ;   throw(pa_usage('--repairs: a non-negative integer'))
    ),
    pa_loop(As, opts(P, Out, S, PS, ES, R, A), O).
pa_loop(['--knowledge-attempts', A0|As], opts(P, Out, S, PS, ES, R, _), O) :- !,
    (   atom_number(A0, A), integer(A), A >= 1
    ->  true
    ;   throw(pa_usage('--knowledge-attempts: an integer at least 1'))
    ),
    pa_loop(As, opts(P, Out, S, PS, ES, R, A), O).
pa_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument, or no value after it: ~w', [X]),
    throw(pa_usage(Why)).

%% fails where a part is no integer: a seed left out is a trace not run
parse_ints(Atom, Ints) :-
    atomic_list_concat(Parts, ',', Atom),
    findall(N, ( member(P, Parts), atom_number(P, N), integer(N) ), Ints),
    same_length(Parts, Ints).

problem_key('btree', btree) :- !.
problem_key('counter', counter) :- !.
problem_key('counter-faulty', counter_faulty) :- !.
problem_key('counter_faulty', counter_faulty) :- !.
problem_key('stable_sort', stable_sort) :- !.
problem_key('running_max', running_max) :- !.
problem_key('word_count', word_count) :- !.
problem_key('mvccs', mvccs) :- !.
problem_key(P, _) :-
    format(atom(Why), 'unknown problem ~w (btree, counter, counter-faulty, stable_sort, running_max, word_count, mvccs)', [P]),
    throw(pa_usage(Why)).

ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).
