%% coding/workflow/domains/counter_faulty.pl -- the bounded counter with a
%% deliberately faulty add transition (it forgets the upper bound), used
%% to exercise stage 6: counterexample preservation, repair and replay.
:- use_module('coding/workflow/domains/counter_common.pl').

domain_id(counter_faulty, 'counter-faulty').

question(counter_faulty, 'Maintain an integer counter in [min, max] under add and remove operations; every state must respect the bounds. The add rule was implemented without checking the upper bound; find and repair any violation.').

knowledge_schema(counter_faulty, S) :- counter_schema(S).

knowledge_prompt(counter_faulty, 'Give the counter bounds min and max, its invariants as sentences, and the add/remove rules as an object of sentences. Facts only, no code.').

seed_knowledge(counter_faulty, K) :- counter_seed(K).

validate_knowledge(counter_faulty, K, Faults) :- counter_validate(K, Faults).

obligation_docs(counter_faulty, K, Docs) :- counter_obligation_docs(K, Docs).

transition_docs(counter_faulty, K, Docs) :- counter_transition_docs(K, Docs).

operation_names(counter_faulty, K, [add, remove]) :- counter_bounds(K, _, _).

initial_state(counter_faulty, K, Lo) :- counter_bounds(K, Lo, _).

reference_initial(counter_faulty, K, Lo) :- counter_bounds(K, Lo, _).

serialize_state(counter_faulty, S, S).

observe(counter_faulty, S, S).

reference_observe(counter_faulty, R, R).

%% Fault: add does not clamp at max.
operation(counter_faulty, add, S, Args, _K, Next) :- !,
    counter_by(Args, By),
    Next is S + By.

operation(counter_faulty, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_remove(S, By, K, Next).

operation(counter_faulty, Name, _, _, _, _) :-
    format(atom(M), 'unknown counter operation ~w', [Name]),
    throw(M).

% The reference says the rule by min and max, apart from counter_common.pl's
% counter_add/4 and counter_remove/4, which are the implementation.
reference_operation(counter_faulty, add, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_bounds(K, Lo, Hi),
    Next is max(Lo, min(Hi, S + By)).

reference_operation(counter_faulty, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_bounds(K, Lo, Hi),
    Next is max(Lo, min(Hi, S - By)).

reference_operation(counter_faulty, Name, _, _, _, _) :-
    format(atom(M), 'unknown reference operation ~w', [Name]),
    throw(M).

generate_trace(counter_faulty, Seed, Steps, K, Ops) :- counter_generate_trace(Seed, Steps, K, Ops).

scripted_traces(counter_faulty, K, Traces) :- counter_scripted_traces(K, Traces).

violations(counter_faulty, S, K, Vs) :- counter_violations(S, K, Vs).

repair(counter_faulty, Ce, _K, R) :- counter_repair(Ce, R).

repaired_operation(counter_faulty, add, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_add(S, By, K, Next).

repaired_operation(counter_faulty, remove, S, Args, K, Next) :- !,
    counter_by(Args, By),
    counter_remove(S, By, K, Next).
