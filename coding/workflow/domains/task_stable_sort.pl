%% coding/workflow/domains/task_stable_sort.pl -- stable_sort task domain
%% (task from coding/plan/tasks.pl): names sorted by score greatest to
%% least, equal scores keeping input order. Facts about direction and ties
%% come from stage 1 knowledge; the reasoning rules own the insertion
%% transformation, the independent selection-sort reference, the
%% obligations and the task cases.

:- use_module(library(random)).

ss_k(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

ss_mode(K, Dir, Tie) :-
    ss_k(K, direction, descending, D0),
    ( memberchk(D0, [descending, ascending]) -> Dir = D0 ; Dir = descending ),
    ss_k(K, ties, preserve, T0),
    ( memberchk(T0, [preserve, reverse]) -> Tie = T0 ; Tie = preserve ).

domain_id(stable_sort, stable_sort).

question(stable_sort, 'Sort names by their scores from greatest to least; names with equal scores keep their input order.').

knowledge_schema(stable_sort, json([
    type-object,
    properties-json([
        direction-json([type-string, enum-[descending, ascending]]),
        ties-json([type-string, enum-[preserve, reverse]]),
        definition-json([type-string]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[direction, ties, definition, invariants, rules]
])).

knowledge_prompt(stable_sort, 'For this stable_sort task, direction must be "descending" (scores greatest to least) and ties must be "preserve" (equal scores keep input order). Reply with JSON having those fields, a one-sentence definition, invariants as a list of sentences, and rules as an object of sentences. Facts only, no code.').

seed_knowledge(stable_sort, json([
    direction-descending,
    ties-preserve,
    definition-'The names in the order of their scores from greatest to least; names whose scores are equal keep the order they have in the input.',
    invariants-[
        'Every score appears in the order direction says.',
        'Names whose scores are equal keep their input order when ties is preserve.',
        'Every input record appears exactly once in the output.'
    ],
    rules-json([
        push-'Read the next name and score and place it in the sorted order, before the first record that must follow it according to direction and ties.'
    ])
])).

validate_knowledge(stable_sort, K, Faults) :-
    findall(F, ss_fault(K, F), Faults).

ss_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

ss_fault(K, 'direction must be "descending" for this task (scores greatest to least)') :-
    K = json(Pairs),
    \+ ( memberchk(direction-D, Pairs), D == descending ).

ss_fault(K, 'ties must be "preserve" for this task (equal scores keep input order)') :-
    K = json(Pairs),
    \+ ( memberchk(ties-T, Pairs), T == preserve ).

ss_fault(K, 'definition must be a non-empty string') :-
    K = json(Pairs),
    \+ ( memberchk(definition-D, Pairs), atom(D), D \== '' ).

ss_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

ss_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

obligation_docs(stable_sort, _, [
    ob('sorted_order', 'the records satisfy the acquired direction and tie order'),
    ob('length_consistency', 'the record count equals the next sequence number'),
    ob('sequence_numbers', 'sequence numbers are exactly 0..next-1')
]).

transition_docs(stable_sort, _, [
    doc(push, 'read a name and score and insert the record in sorted order', ['sorted_order', 'length_consistency', 'sequence_numbers'])
]).

operation_names(stable_sort, _, [push]).

initial_state(stable_sort, K, ss(0, [])) :- ss_mode(K, _, _).

reference_initial(stable_sort, K, []) :- ss_mode(K, _, _).

serialize_state(stable_sort, ss(Next, Items), json([next-Next, items-ItemsJson])) :-
    ss_items_json(Items, ItemsJson).

ss_items_json([], []).
ss_items_json([it(S, N, Sc)|Rest], [json([seq-S, name-N, score-Sc])|Js]) :-
    ss_items_json(Rest, Js).

observe(stable_sort, ss(_, Items), Names) :-
    ss_names(Items, Names).

ss_names([], []).
ss_names([it(_, N, _)|Rest], [N|Ns]) :-
    ss_names(Rest, Ns).

operation(stable_sort, push, ss(Next, Items), Args, K, ss(Next1, Items1)) :- !,
    ss_k(Args, name, unknown, Name),
    ss_k(Args, score, 0, Score),
    ss_mode(K, Dir, Tie),
    Next1 is Next + 1,
    ss_insert(Items, it(Next, Name, Score), Dir, Tie, Items1).

operation(stable_sort, Name, _, _, _, _) :-
    format(atom(M), 'unknown stable_sort operation ~w', [Name]),
    throw(M).

ss_before(it(S1, _, Sc1), it(S2, _, Sc2), Dir, Tie) :-
    (   Sc1 =:= Sc2
    ->  ( Tie == preserve -> S1 < S2 ; S1 > S2 )
    ;   Dir == descending -> Sc1 > Sc2
    ;   Sc1 < Sc2
    ).

ss_insert([], Item, _, _, [Item]).
ss_insert([H|T], Item, Dir, Tie, Out) :-
    (   ss_before(Item, H, Dir, Tie)
    ->  Out = [Item, H|T]
    ;   Out = [H|Rest],
        ss_insert(T, Item, Dir, Tie, Rest)
    ).

reference_operation(stable_sort, push, Ref, Args, K, Sorted) :- !,
    ss_k(Args, name, unknown, Name),
    ss_k(Args, score, 0, Score),
    length(Ref, Seq),
    append(Ref, [it(Seq, Name, Score)], Raw),
    ss_ref_sort(Raw, K, Sorted).

reference_operation(stable_sort, Name, _, _, _, _) :-
    format(atom(M), 'unknown stable_sort reference operation ~w', [Name]),
    throw(M).

reference_observe(stable_sort, Ref, Names) :-
    ss_names(Ref, Names).

%% Independent reference sort: selection sort, not the workflow insertion.
ss_ref_sort([], _, []).
ss_ref_sort(List, K, [Best|Sorted]) :-
    ss_mode(K, Dir, Tie),
    ss_pick_best(List, Dir, Tie, Best, Rest),
    ss_ref_sort(Rest, K, Sorted).

ss_pick_best([X|Xs], Dir, Tie, Best, Rest) :-
    ss_pick_loop(Xs, X, [], Dir, Tie, Best, Rest).

ss_pick_loop([], Best, AccRev, _, _, Best, Rest) :- !,
    reverse(AccRev, Rest).
ss_pick_loop([Y|Ys], Best, Acc, Dir, Tie, Out, Rest) :-
    (   ss_before(Y, Best, Dir, Tie)
    ->  ss_pick_loop(Ys, Y, [Best|Acc], Dir, Tie, Out, Rest)
    ;   ss_pick_loop(Ys, Best, [Y|Acc], Dir, Tie, Out, Rest)
    ).

generate_trace(stable_sort, Seed, Steps, _K, Ops) :-
    set_random(seed(Seed)),
    findall(op(push, json([name-Name, score-Score])),
            ( between(1, Steps, I),
              format(atom(Name), 'r~w', [I]),
              Score is random(11) - 5
            ),
            Ops).

scripted_traces(stable_sort, K, Traces) :-
    ss_mode(K, _, _),
    bench_cases(stable_sort, Cases),
    findall(trace(Name, Ops),
            member(case(Name, Ops, _), Cases),
            Traces).

violations(stable_sort, ss(Next, Items), K, Vs) :-
    ss_mode(K, Dir, Tie),
    findall(V, ss_violation(Next, Items, Dir, Tie, V), Vs).

ss_violation(Next, Items, _, _, v('length_consistency', M)) :-
    length(Items, Len),
    Len =\= Next,
    format(atom(M), '~w records for next sequence number ~w', [Len, Next]).

ss_violation(_, Items, Dir, Tie, v('sorted_order', M)) :-
    \+ ss_order_ok(Items, Dir, Tie),
    format(atom(M), 'records are not in the required direction/tie order', []).

ss_violation(Next, Items, _, _, v('sequence_numbers', M)) :-
    ss_seqs(Items, Seqs),
    \+ ( length(Seqs, Next),
         sort(Seqs, Sorted),
         length(Sorted, Next),
         ss_in_range(Sorted, Next)
       ),
    format(atom(M), 'sequence numbers ~w do not cover 0..~w', [Seqs, Next]).

ss_order_ok([], _, _).
ss_order_ok([_], _, _).
ss_order_ok([A, B|Rest], Dir, Tie) :-
    ss_before(A, B, Dir, Tie),
    ss_order_ok([B|Rest], Dir, Tie).

ss_seqs([], []).
ss_seqs([it(S, _, _)|Rest], [S|Ss]) :-
    ss_seqs(Rest, Ss).

ss_in_range([], _).
ss_in_range([S|Ss], N) :-
    integer(S), S >= 0, S < N,
    ss_in_range(Ss, N).

bench_cases(stable_sort, [
    case('stable-sort-case-1',
         [op(push, json([name-bob, score-10])),
          op(push, json([name-alice, score-10])),
          op(push, json([name-carol, score-5])),
          op(push, json([name-dave, score-20]))],
         [dave, bob, alice, carol]),
    case('stable-sort-case-2',
         [op(push, json([name-a, score-1])),
          op(push, json([name-b, score-1])),
          op(push, json([name-c, score-1])),
          op(push, json([name-d, score-1]))],
         [a, b, c, d]),
    case('stable-sort-case-3',
         [op(push, json([name-z, score-0])),
          op(push, json([name-a, score-0])),
          op(push, json([name-m, score-0]))],
         [z, a, m]),
    case('stable-sort-case-4',
         [op(push, json([name-x, score- -5])),
          op(push, json([name-y, score- -10]))],
         [x, y]),
    case('stable-sort-case-5',
         [op(push, json([name-a, score-2])),
          op(push, json([name-b, score-3])),
          op(push, json([name-c, score-2])),
          op(push, json([name-d, score-3])),
          op(push, json([name-e, score-2]))],
         [b, d, a, c, e]),
    case('stable-sort-case-6',
         [op(push, json([name-only, score-0]))],
         [only]),
    case('stable-sort-case-7',
         [op(push, json([name-a, score-1])),
          op(push, json([name-b, score-2])),
          op(push, json([name-c, score-1])),
          op(push, json([name-d, score-2])),
          op(push, json([name-e, score-1])),
          op(push, json([name-f, score-2]))],
         [b, d, f, a, c, e])
]).

repair(stable_sort, _, _, _) :- fail.
