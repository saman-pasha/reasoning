%% coding/workflow/domains/counter_common.pl -- shared predicates for the
%% bounded-counter example domains (counter and counter-faulty).

:- use_module(library(random)).

ck(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

counter_bounds(K, Lo, Hi) :-
    ck(K, min, 0, L0),
    ck(K, max, 5, H0),
    ( integer(L0) -> Lo = L0 ; Lo = 0 ),
    ( integer(H0) -> Hi = H0 ; Hi = 5 ),
    ( Lo > Hi -> Hi = Lo ; true ).

counter_by(Args, By) :-
    ck(Args, by, 1, B0),
    ( integer(B0) -> By = B0 ; By = 1 ).

counter_add(State, By, K, Out) :-
    counter_bounds(K, _, Hi),
    S1 is State + By,
    ( S1 > Hi -> Out = Hi ; Out = S1 ).

counter_remove(State, By, K, Out) :-
    counter_bounds(K, Lo, _),
    S1 is State - By,
    ( S1 < Lo -> Out = Lo ; Out = S1 ).

counter_violations(State, K, Vs) :-
    (   integer(State)
    ->  counter_bounds(K, Lo, Hi),
        (   State < Lo
        ->  format(atom(M), 'state ~w is below min ~w', [State, Lo])
        ;   State > Hi
        ->  format(atom(M), 'state ~w is above max ~w', [State, Hi])
        ;   M = none
        ),
        ( M == none -> Vs = [] ; Vs = [v(bounds, M)] )
    ;   Vs = [v(type, 'counter state is not an integer')]
    ).

counter_schema(json([
    type-object,
    properties-json([
        min-json([type-integer]),
        max-json([type-integer]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[min, max, invariants, rules]
])).

counter_seed(json([
    min-0,
    max-5,
    invariants-['the value is an integer between min and max'],
    rules-json([
        add-'increase by k and clamp at max',
        remove-'decrease by k and clamp at min'
    ])
])).

counter_validate(K, Faults) :-
    findall(F, counter_fault(K, F), Faults).

counter_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

counter_fault(K, 'min and max must be integers with min <= max') :-
    K = json(Pairs),
    \+ ( memberchk(min-Lo, Pairs), integer(Lo),
         memberchk(max-Hi, Pairs), integer(Hi),
         Lo =< Hi ).

counter_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

counter_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

counter_obligation_docs(K, [
    ob(bounds, 'the value is an integer between min and max')
]) :-
    counter_bounds(K, _, _).

counter_transition_docs(K, [
    doc(add, 'add by k and clamp at max', ['bounds']),
    doc(remove, 'subtract by k and clamp at min', ['bounds'])
]) :-
    counter_bounds(K, _, _).

counter_generate_trace(Seed, Steps, _K, Ops) :-
    set_random(seed(Seed)),
    findall(op(Name, json([by-By])),
            ( between(1, Steps, _),
              By is random(3) + 1,
              R is random(100),
              ( R < 60 -> Name = add ; Name = remove )
            ),
            Ops).

counter_scripted_traces(K, [trace('clamp-high', High), trace('clamp-low', Low)]) :-
    counter_bounds(K, Lo, Hi),
    D is Hi - Lo,
    ( D < 1 -> By = 1 ; By = D ),
    findall(op(add, json([by-By])), between(1, 4, _), High),
    Low = [op(remove, json([by-By])), op(add, json([by-By]))].

counter_repair(Ce, repair(Name, Explanation)) :-
    Ce = ce(_, _, OpsJson, Step, _, _, _, _),
    integer(Step),
    Step > 0,
    nth1(Step, OpsJson, Op),
    ck(Op, op, none, Name),
    Name \== none,
    (   Name == add
    ->  Explanation = 'add clamps at max as the bounds invariant requires'
    ;   Name == remove
    ->  Explanation = 'remove clamps at min as the bounds invariant requires'
    ;   fail
    ).
