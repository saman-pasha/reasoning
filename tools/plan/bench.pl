%% tools/plan/bench.pl -- the tasks of coding/plan/tasks.pl, each made a
%% program from the facts a language model gives, and each program held
%% to the task's own cases, which the model never saw.
%%
%%     cocolog -s tools/plan/bench.pl -- [--method derive|plan] [--repairs R] [ID ...]
%%
%% --method derive, the default since 2.15.0, makes each task by
%% coding/plan/derive.pl's method B, the reasoning asking about one
%% concept at a time; plan (the default through 2.14.0) by
%% coding/plan/ask.pl's method A, one question for every sheet.
%%
%% A line a task: the rounds it took and the faults of each, then the
%% task's cases right by the IR's reference and by the program written in
%% Cocolog, Python and C; under it, each case that is wrong. The totals
%% and library(reasoning/live)'s counts (calls, tokens, the cache's hits)
%% after them. The model is library(reasoning/live)'s; a run asked again
%% is answered from the cache, with no call.

:- use_module('coding/plan/ask.pl').
:- use_module('coding/plan/derive.pl').
:- use_module('coding/plan/tasks.pl').
:- use_module('coding/compiler/run.pl').
:- use_module(library(reasoning/reason)).

main :-
    current_prolog_flag(argv, [_|Args0]),
    (   append(B, ['--method', M|A], Args0), memberchk(M, [plan, derive])
    ->  append(B, A, Args)
    ;   M = derive, Args = Args0
    ),
    nb_setval('$pb_method', M),
    (   Args = ['--repairs', R0|Ids0], atom_number(R0, R) -> true ; R = 2, Ids0 = Args ),
    (   member(Word, Ids0), \+ plan_task(Word, _, _, _)
    ->  format(user_error, "~w: no task~nusage: cocolog -s tools/plan/bench.pl -- [--method derive|plan] [--repairs R] [ID ...]~n", [Word]),
        halt(1)
    ;   true
    ),
    (   Ids0 == [] -> findall(Id, plan_task(Id, _, _, _), Ids) ; Ids = Ids0 ),
    reason_live_stats_reset,
    findall(Id-Row, ( member(Id, Ids), pb_task(Id, R, Row) ), Rows),
    pb_totals(Rows),
    reason_live_stats(Stats),
    findall(K-V, ( member(K-V, Stats), memberchk(K, [calls, prompt_tokens, completion_tokens,
                                                     cache_read_tokens, cache_write_tokens, cache_hits, cost_nanodollars]) ), Shown),
    format("live: ~w~n", [Shown]).

pb_task(Id, R, Row) :-
    plan_task(Id, F, Text, Cases),
    length(Cases, N),
    nb_getval('$pb_method', M),
    (   M == derive
    ->  program_derive(Text, [name(Id), repairs(R)], Result)
    ;   program_plan(Text, [name(Id), repairs(R)], Result)
    ),
    (   Result = planned(P, _, Log)
    ->  pb_rounds(Log, RT),
        plan_task_check(P, Id, Wrong),
        length(Wrong, NW), Ref is N - NW,
        findall(T-K, ( member(T, [cocolog, python, c]), pb_written(T, P, F, Cases, K) ), Ws),
        format("~w~t~20|made, ~w  reference ~d/~d", [Id, RT, Ref, N]),
        forall(member(T-K, Ws), format("  ~w ~w/~d", [T, K, N])),
        nl,
        forall(member(W, Wrong), format("    wrong: ~q~n", [W])),
        Row = made(Ref, N, Ws)
    ;   Result = failed(Fs, Log),
        pb_rounds(Log, RT),
        format("~w~t~20|NOT MADE, ~w~n", [Id, RT]),
        forall(member(X, Fs), format("    fault: ~w~n", [X])),
        Row = failed(N)
    ).

pb_rounds(Log, Text) :-
    findall(K, ( member(round(_, Fs), Log), length(Fs, K) ), Ks),
    length(Ks, NR),
    atomic_list_concat(Ks, ',', KT),
    format(atom(Text), '~d round(s), faults ~w', [NR, KT]).

%% The task's cases by the program written in T: how many give the
%% reference's outcome for the case (a float within a billionth), or the
%% reason the program did not run.
pb_written(T, P, F, Cases, K) :-
    findall(I-call(F, A), nth1(I, Cases, A-_), Calls),
    program_run(T, P, Calls, R),
    (   R = outcomes(Pairs)
    ->  aggregate_all(count, ( member(I-call(F, A), Calls), nth1(I, Cases, A-Said),
                               memberchk(I-O, Pairs), pb_same(Said, O) ), K)
    ;   K = did_not_run
    ).

pb_same(raised(K), raised(K)).
pb_same(value(A), value(B)) :-
    (   A == B -> true
    ;   number(A), number(B), ( float(A) -> true ; float(B) ),
        catch(abs(A - B) =< 1.0e-9 * max(1.0, max(abs(A), abs(B))), error(evaluation_error(_), _), fail)
    ).

pb_totals(Rows) :-
    length(Rows, N),
    aggregate_all(count, member(_-made(_, _, _), Rows), Made),
    aggregate_all(count, ( member(_-made(C, C, _), Rows) ), Whole),
    aggregate_all(sum(C), member(_-made(C, _, _), Rows), Right),
    aggregate_all(sum(C), ( member(_-X, Rows), ( X = made(_, C, _) ; X = failed(C) ) ), Of),
    aggregate_all(count, ( member(_-made(C, C, Ws), Rows), forall(member(_-K, Ws), K == C) ), Same),
    format("~nmade ~d of ~d; every case right ~d; cases right ~d of ~d; every case right in all three written programs ~d~n",
           [Made, N, Whole, Right, Of, Same]).
