%% coding/workflow/domains/counter.pl -- bounded counter example domain
%% (the second non-B-Tree problem, showing the engine is general).
%% State: an integer. Operations add/remove by k, clamped to [min, max].
:- use_module('coding/workflow/domains/counter_common.pl').

domain_id(counter, counter).

question(counter, 'Maintain an integer counter in [min, max] under add and remove operations; every state must respect the bounds.').

knowledge_schema(counter, S) :- counter_schema(S).

knowledge_prompt(counter, 'Give the counter bounds min and max, its invariants as sentences, and the add/remove rules as an object of sentences. Facts only, no code.').

seed_knowledge(counter, K) :- counter_seed(K).

validate_knowledge(counter, K, Faults) :- counter_validate(K, Faults).

obligation_docs(counter, K, Docs) :- counter_obligation_docs(K, Docs).

transition_docs(counter, K, Docs) :- counter_transition_docs(K, Docs).

operation_names(counter, K, [add, remove]) :- counter_bounds(K, _, _).

initial_state(counter, K, Lo) :- counter_bounds(K, Lo, _).

reference_initial(counter, K, Lo) :- counter_bounds(K, Lo, _).

serialize_state(counter, S, S).

observe(counter, S, S).

reference_observe(counter, R, R).

operation(counter, add, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_add(S, By, K, Next).

operation(counter, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_remove(S, By, K, Next).

operation(counter, Name, _, _, _, _) :-
    format(atom(M), 'unknown counter operation ~w', [Name]),
    throw(M).

% The reference says the rule by min and max, apart from counter_common.pl's
% counter_add/4 and counter_remove/4, which are the implementation.
reference_operation(counter, add, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_bounds(K, Lo, Hi),
    Next is max(Lo, min(Hi, S + By)).

reference_operation(counter, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_bounds(K, Lo, Hi),
    Next is max(Lo, min(Hi, S - By)).

reference_operation(counter, Name, _, _, _, _) :-
    format(atom(M), 'unknown reference operation ~w', [Name]),
    throw(M).

generate_trace(counter, Seed, Steps, K, Ops) :- counter_generate_trace(Seed, Steps, K, Ops).

scripted_traces(counter, K, Traces) :- counter_scripted_traces(K, Traces).

violations(counter, S, K, Vs) :- counter_violations(S, K, Vs).

repair(counter, Ce, _K, R) :- counter_repair(Ce, R).

repaired_operation(counter, add, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_add(S, By, K, Next).

repaired_operation(counter, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_remove(S, By, K, Next).
