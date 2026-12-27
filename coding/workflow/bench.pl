%% coding/workflow/bench.pl -- benchmark the general reasoning workflow as
%% E (reasoning-owned loop + model as knowledge base only) on task domains
%% with their own hidden cases.
%%
%%     cocolog -s coding/workflow/bench.pl -- [OPTION ...]
%%
%% Options:
%%   --out DIR              artifact directory
%%   --tasks A,B,...        task domains (stable_sort, running_max, word_count, mvccs)
%%   --steps N              steps in each random trace (60)
%%   --proof-seeds A,B      random seeds for proof traces (101,102)
%%   --exec-seeds A,B       random seeds for execution traces (201,202,203,204)
%%   --repairs N            repair attempts per failing trace (2)
%%   --knowledge-attempts N model knowledge rounds at most (3)
%%
%% Stage 1 asks the model for facts only (library(reasoning/live)'s
%% REASON_LIVE_* environment). Every task's cases are checked against the
%% workflow implementation after the run; quality is the workflow proof
%% and reference pass plus cases right. The model writes no code.
%% Writes <out>/<task>/ (the workflow artifacts) and <out>/summary.json.

:- use_module('coding/workflow/workflow.pl').
:- use_module('coding/workflow/cases.pl').
:- use_module('coding/workflow/domains/task_stable_sort.pl').
:- use_module('coding/workflow/domains/task_running_max.pl').
:- use_module('coding/workflow/domains/task_word_count.pl').
:- use_module('coding/workflow/domains/task_mvccs.pl').
:- use_module(library(json)).
:- use_module(library(os)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    catch(wb_main(Args0), E, (wb_error(E), halt(1))).

wb_error(wb_usage(Why)) :- !,
    format(user_error, "usage error: ~w~n", [Why]).
wb_error(E) :-
    format(user_error, "error: ~w~n", [E]).

wb_main(Args) :-
    wb_parse(Args, wb_opts(Out0, Tasks, Steps, ProofSeeds, ExecSeeds,
                           Repairs, Attempts)),
    (   Out0 == ''
    ->  ensure_dir('coding/workflow/runs'),
        get_time(T0),
        Ti is round(T0),
        format(atom(Out), 'coding/workflow/runs/bench-~d', [Ti])
    ;   Out = Out0
    ),
    ensure_dir(Out),
    nb_setval('$wb_rows', []),
    forall(member(Task, Tasks),
           wb_task(Out, Task, Steps, ProofSeeds, ExecSeeds, Repairs,
                   Attempts)),
    nb_getval('$wb_rows', RowsRev),
    reverse(RowsRev, Rows),
    wb_print_totals(Rows),
    wb_write_summary(Out, Rows),
    wb_all_pass(Rows, Pass),
    (   Pass == yes
    ->  format("summary: ~w/summary.json~n", [Out]),
        halt(0)
    ;   format("summary: ~w/summary.json~n", [Out]),
        halt(1)
    ).

ensure_dir(Dir) :-
    (   catch(make_directory(Dir), _, fail) -> true ; true ).

wb_parse(Args, Opts) :-
    wb_loop(Args, wb_opts('', [stable_sort, running_max, word_count, mvccs],
                          60, [101,102], [201,202,203,204], 2, 3), Opts).

wb_loop([], O, O).
wb_loop(['--out', D|As], wb_opts(_, T, S, P, E, R, A), O) :- !,
    wb_loop(As, wb_opts(D, T, S, P, E, R, A), O).
wb_loop(['--tasks', L0|As], wb_opts(Out, _, S, P, E, R, A), O) :- !,
    wb_parse_tasks(L0, L),
    wb_loop(As, wb_opts(Out, L, S, P, E, R, A), O).
wb_loop(['--steps', N0|As], wb_opts(Out, T, _, P, E, R, A), O) :- !,
    (   atom_number(N0, N), integer(N), N >= 0 -> true
    ;   throw(wb_usage('--steps: a non-negative integer'))
    ),
    wb_loop(As, wb_opts(Out, T, N, P, E, R, A), O).
wb_loop(['--proof-seeds', L0|As], wb_opts(Out, T, S, _, E, R, A), O) :- !,
    (   wb_parse_ints(L0, L), L \== [] -> true
    ;   throw(wb_usage('--proof-seeds: comma-separated integers'))
    ),
    wb_loop(As, wb_opts(Out, T, S, L, E, R, A), O).
wb_loop(['--exec-seeds', L0|As], wb_opts(Out, T, S, P, _, R, A), O) :- !,
    (   wb_parse_ints(L0, L), L \== [] -> true
    ;   throw(wb_usage('--exec-seeds: comma-separated integers'))
    ),
    wb_loop(As, wb_opts(Out, T, S, P, L, R, A), O).
wb_loop(['--repairs', R0|As], wb_opts(Out, T, S, P, E, _, A), O) :- !,
    (   atom_number(R0, R), integer(R), R >= 0 -> true
    ;   throw(wb_usage('--repairs: a non-negative integer'))
    ),
    wb_loop(As, wb_opts(Out, T, S, P, E, R, A), O).
wb_loop(['--knowledge-attempts', A0|As], wb_opts(Out, T, S, P, E, R, _), O) :- !,
    (   atom_number(A0, A), integer(A), A >= 1 -> true
    ;   throw(wb_usage('--knowledge-attempts: an integer at least 1'))
    ),
    wb_loop(As, wb_opts(Out, T, S, P, E, R, A), O).
wb_loop([X|_], _, _) :-
    format(atom(Why), 'unknown argument ~w', [X]),
    throw(wb_usage(Why)).

wb_parse_ints(Atom, Ints) :-
    atomic_list_concat(Parts, ',', Atom),
    findall(N, ( member(P, Parts), atom_number(P, N), integer(N) ), Ints).

wb_parse_tasks(Atom, Tasks) :-
    atomic_list_concat(Parts, ',', Atom),
    findall(T, ( member(P, Parts), wb_task_key(P, T) ), Tasks),
    Tasks \== [].

wb_task_key('stable_sort', stable_sort) :- !.
wb_task_key('running_max', running_max) :- !.
wb_task_key('word_count', word_count) :- !.
wb_task_key('mvccs', mvccs) :- !.
wb_task_key(P, _) :-
    format(atom(Why), 'unknown task ~w (stable_sort, running_max, word_count, mvccs)', [P]),
    throw(wb_usage(Why)).

wb_task(Out, Task, Steps, ProofSeeds, ExecSeeds, Repairs, Attempts) :-
    atom_concat(Out, '/', O1),
    atom_concat(O1, Task, TaskOut),
    ensure_dir(TaskOut),
    Options = [out(TaskOut), steps(Steps), proof_seeds(ProofSeeds),
               exec_seeds(ExecSeeds), repairs(Repairs),
               knowledge_attempts(Attempts)],
    workflow_run(Task, Options, Report),
    Report = wf_report(Pass, Q, Usage, Source, TotalSec, _),
    wb_read_knowledge(TaskOut, K),
    bench_cases(Task, Cases),
    wf_cases_check(Task, K, Cases, wf_cases(CasePass, Right, TotalCases, Wrong)),
    wf_json_get(Q, proof_pass, no, ProofPass),
    wf_json_get(Q, execution_pass, no, ExecPass),
    wf_json_get(Q, obligations_checked, 0, Obligations),
    wf_json_get(Q, proof_traces, 0, ProofTraces),
    wf_json_get(Q, execution_traces, 0, ExecTraces),
    wf_json_get(Q, counterexamples, 0, Counterexamples),
    wf_json_get(Q, repairs_succeeded, 0, Repaired),
    wf_json_get(Usage, calls, 0, Calls),
    wf_json_get(Usage, prompt_tokens, 0, Prompt),
    wf_json_get(Usage, completion_tokens, 0, Completion),
    wf_json_get(Usage, seconds, 0, ModelSec),
    (   Pass == true, CasePass == yes -> Overall = true ; Overall = false ),
    wb_json_bool(Overall, OverallJ),
    ( CasePass == yes -> CasePassJ = @(true) ; CasePassJ = @(false) ),
    wb_wrong_json(Wrong, WrongJson),
    Row = json([task-Task, pass-OverallJ, proof_pass-ProofPass,
                execution_pass-ExecPass, cases_pass-CasePassJ,
                cases_right-Right, cases_total-TotalCases,
                wrong_cases-WrongJson,
                obligations_checked-Obligations,
                proof_traces-ProofTraces,
                execution_traces-ExecTraces,
                counterexamples-Counterexamples,
                repairs_succeeded-Repaired,
                knowledge_source-Source,
                calls-Calls, prompt_tokens-Prompt,
                completion_tokens-Completion,
                model_seconds-ModelSec, total_seconds-TotalSec]),
    wb_display_bool(ProofPass, ProofShow),
    wb_display_bool(ExecPass, ExecShow),
    format("~w pass=~w proof=~w execution=~w cases=~d/~d obligations=~d calls=~w prompt=~d completion=~d model=~ws total=~ws source=~w~n",
           [Task, Overall, ProofShow, ExecShow, Right, TotalCases,
            Obligations, Calls, Prompt, Completion, ModelSec, TotalSec,
            Source]),
    forall(member(Id-Said-Got, Wrong),
           format("  wrong case ~w: want ~q got ~q~n", [Id, Said, Got])),
    nb_getval('$wb_rows', Rows),
    nb_setval('$wb_rows', [Row|Rows]).

wb_wrong_json([], []).
wb_wrong_json([Id-Said-Got|Rest], [A|Js]) :-
    format(atom(A), '~w: want ~q got ~q', [Id, Said, Got]),
    wb_wrong_json(Rest, Js).

wb_json_bool(true, @(true)) :- !.
wb_json_bool(false, @(false)) :- !.
wb_json_bool(_, @(false)).

wb_display_bool(@(true), true) :- !.
wb_display_bool(@(false), false) :- !.
wb_display_bool(X, X).

wb_read_knowledge(TaskOut, K) :-
    atom_concat(TaskOut, '/knowledge.json', KF),
    read_file_to_codes(KF, Codes),
    atom_codes(Atom, Codes),
    json_parse(Atom, J),
    wf_json_get(J, knowledge, no, K).

wb_print_totals(Rows) :-
    length(Rows, N),
    wb_count_pass(Rows, TasksPassed),
    findall(V, ( member(R, Rows), wf_json_get(R, cases_right, 0, V), integer(V) ), Rights),
    sum_list(Rights, Right),
    findall(V, ( member(R, Rows), wf_json_get(R, cases_total, 0, V), integer(V) ), Totals),
    sum_list(Totals, TotalCases),
    findall(V, ( member(R, Rows), wf_json_get(R, calls, 0, V), integer(V) ), CallsL),
    sum_list(CallsL, Calls),
    findall(V, ( member(R, Rows), wf_json_get(R, prompt_tokens, 0, V), integer(V) ), PromptL),
    sum_list(PromptL, Prompt),
    findall(V, ( member(R, Rows), wf_json_get(R, completion_tokens, 0, V), integer(V) ), CompletionL),
    sum_list(CompletionL, Completion),
    findall(V, ( member(R, Rows), wf_json_get(R, total_seconds, 0, V), number(V) ), TotalL),
    sum_list(TotalL, Total0), Total is round(Total0 * 1000) / 1000,
    findall(V, ( member(R, Rows), wf_json_get(R, model_seconds, 0, V), number(V) ), ModelL),
    sum_list(ModelL, Model0), Model is round(Model0 * 1000) / 1000,
    format("totals: tasks ~d/~d cases ~d/~d calls ~d prompt ~d completion ~d model ~ws total ~ws~n",
           [TasksPassed, N, Right, TotalCases, Calls, Prompt, Completion,
            Model, Total]).

wb_count_pass(Rows, N) :-
    findall(1, ( member(R, Rows), wf_json_get(R, pass, @(false), @(true)) ), Ps),
    length(Ps, N).

wb_write_summary(Out, Rows) :-
    length(Rows, N),
    wb_count_pass(Rows, TasksPassed),
    findall(V, ( member(R, Rows), wf_json_get(R, cases_right, 0, V), integer(V) ), Rights),
    sum_list(Rights, Right),
    findall(V, ( member(R, Rows), wf_json_get(R, cases_total, 0, V), integer(V) ), Totals),
    sum_list(Totals, TotalCases),
    findall(V, ( member(R, Rows), wf_json_get(R, calls, 0, V), integer(V) ), CallsL),
    sum_list(CallsL, Calls),
    findall(V, ( member(R, Rows), wf_json_get(R, prompt_tokens, 0, V), integer(V) ), PromptL),
    sum_list(PromptL, Prompt),
    findall(V, ( member(R, Rows), wf_json_get(R, completion_tokens, 0, V), integer(V) ), CompletionL),
    sum_list(CompletionL, Completion),
    findall(V, ( member(R, Rows), wf_json_get(R, total_seconds, 0, V), number(V) ), TotalL),
    sum_list(TotalL, Total0), Total is round(Total0 * 1000) / 1000,
    findall(V, ( member(R, Rows), wf_json_get(R, model_seconds, 0, V), number(V) ), ModelL),
    sum_list(ModelL, Model0), Model is round(Model0 * 1000) / 1000,
    Json = json([
        tasks-Rows,
        totals-json([
            tasks-N, tasks_passed-TasksPassed,
            cases_right-Right, cases_total-TotalCases,
            calls-Calls, prompt_tokens-Prompt,
            completion_tokens-Completion,
            model_seconds-Model, total_seconds-Total
        ])
    ]),
    atom_concat(Out, '/summary.json', File),
    wf_write_json(File, Json).

wb_all_pass(Rows, Pass) :-
    wb_count_pass(Rows, K),
    length(Rows, N),
    ( K =:= N -> Pass = yes ; Pass = no ).
