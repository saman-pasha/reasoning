%% coding/workflow/domains/task_running_max.pl -- running_max task domain
%% (task from coding/plan/tasks.pl): the list whose element at index i is
%% the greatest of xs from index 0 to i. Workflow state keeps the input
%% and the running maxima; the reference keeps only the input and computes
%% the running maxima independently.

:- use_module(library(random)).

rm_k(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

domain_id(running_max, running_max).

question(running_max, 'For a list of integers xs, compute the list whose element at index i is the greatest of xs from index 0 to index i.').

knowledge_schema(running_max, json([
    type-object,
    properties-json([
        definition-json([type-string]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[definition, invariants, rules]
])).

knowledge_prompt(running_max, 'Give the running_max task facts as JSON: a one-sentence definition, invariants as a list of sentences, and update rules as an object of sentences. Facts only, no code.').

seed_knowledge(running_max, json([
    definition-'The list whose element at index i is the greatest of the elements of xs from index 0 to index i.',
    invariants-[
        'The result has the same length as the input.',
        'The result is non-decreasing.',
        'Every element is the maximum of the corresponding input prefix.'
    ],
    rules-json([
        push-'For the first element the running maximum is that element; for each later element it is the greater of the previous running maximum and the new element.'
    ])
])).

validate_knowledge(running_max, K, Faults) :-
    findall(F, rm_fault(K, F), Faults).

rm_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

rm_fault(K, 'definition must be a non-empty string') :-
    K = json(Pairs),
    \+ ( memberchk(definition-D, Pairs), atom(D), D \== '' ).

rm_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

rm_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

obligation_docs(running_max, _, [
    ob('length_match', 'input and running-maximum lists have the same length'),
    ob('non_decreasing', 'the running-maximum list is non-decreasing'),
    ob('prefix_maximum', 'each running maximum equals the maximum of its input prefix')
]).

transition_docs(running_max, _, [
    doc(push, 'read one integer and append it and its running maximum', ['length_match', 'non_decreasing', 'prefix_maximum'])
]).

operation_names(running_max, _, [push]).

initial_state(running_max, _, rm([], [])).

reference_initial(running_max, _, []).

serialize_state(running_max, rm(Input, Running), json([input-Input, running-Running])).

observe(running_max, rm(_, Running), Running).

operation(running_max, push, rm(Input, Running), Args, _K, rm(Input1, Running1)) :- !,
    rm_value(Args, X),
    append(Input, [X], Input1),
    rm_push_running(Running, X, Running1).

operation(running_max, Name, _, _, _, _) :-
    format(atom(M), 'unknown running_max operation ~w', [Name]),
    throw(M).

rm_value(Args, X) :-
    rm_k(Args, value, 0, X0),
    ( integer(X0) -> X = X0 ; X = 0 ).

rm_push_running([], X, [X]) :- !.
rm_push_running(Running, X, Running1) :-
    last(Running, Prev),
    M is max(Prev, X),
    append(Running, [M], Running1).

reference_operation(running_max, push, Ref, Args, _K, Ref1) :- !,
    rm_value(Args, X),
    append(Ref, [X], Ref1).

reference_operation(running_max, Name, _, _, _, _) :-
    format(atom(M), 'unknown running_max reference operation ~w', [Name]),
    throw(M).

reference_observe(running_max, Input, Running) :-
    rm_ref_running(Input, Running).

rm_ref_running([], []).
rm_ref_running([X|Xs], [X|Rs]) :-
    rm_ref_running_from(X, Xs, Rs).

rm_ref_running_from(_, [], []).
rm_ref_running_from(Prev, [X|Xs], [M|Rs]) :-
    M is max(Prev, X),
    rm_ref_running_from(M, Xs, Rs).

generate_trace(running_max, Seed, Steps, _K, Ops) :-
    set_random(seed(Seed)),
    findall(op(push, json([value-X])),
            ( between(1, Steps, _),
              X is random(21) - 10
            ),
            Ops).

scripted_traces(running_max, _K, Traces) :-
    bench_cases(running_max, Cases),
    findall(trace(Name, Ops),
            member(case(Name, Ops, _), Cases),
            Traces).

violations(running_max, rm(Input, Running), _K, Vs) :-
    findall(V, rm_violation(Input, Running, V), Vs).

rm_violation(Input, Running, v('length_match', M)) :-
    length(Input, NI),
    length(Running, NR),
    NI =\= NR,
    format(atom(M), 'input has ~w elements and running maxima ~w', [NI, NR]).

rm_violation(_, Running, v('non_decreasing', M)) :-
    \+ rm_nondecreasing(Running),
    format(atom(M), 'running maxima ~w are not non-decreasing', [Running]).

rm_violation(Input, Running, v('prefix_maximum', M)) :-
    \+ rm_prefix_ok(Input, Running, none),
    format(atom(M), 'running maxima ~w do not match input prefixes ~w', [Running, Input]).

rm_nondecreasing([]).
rm_nondecreasing([_]).
rm_nondecreasing([A, B|Rest]) :-
    A =< B,
    rm_nondecreasing([B|Rest]).

rm_prefix_ok([], [], _) :- !.
rm_prefix_ok([X|Xs], [R|Rs], none) :- !,
    R =:= X,
    rm_prefix_ok(Xs, Rs, R).
rm_prefix_ok([X|Xs], [R|Rs], Prev) :-
    M is max(Prev, X),
    R =:= M,
    rm_prefix_ok(Xs, Rs, R).

bench_cases(running_max, [
    case('running-max-case-1', [], []),
    case('running-max-case-2',
         [op(push, json([value-3])),
          op(push, json([value-1])),
          op(push, json([value-4])),
          op(push, json([value-1])),
          op(push, json([value-5]))],
         [3, 3, 4, 4, 5]),
    case('running-max-case-3',
         [op(push, json([value- -2])),
          op(push, json([value- -5]))],
         [-2, -2]),
    case('running-max-case-4',
         [op(push, json([value-7]))],
         [7])
]).

repair(running_max, _, _, _) :- fail.
