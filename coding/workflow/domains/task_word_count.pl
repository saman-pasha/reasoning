%% coding/workflow/domains/task_word_count.pl -- word_count task domain
%% (task from coding/plan/tasks.pl): how many words a string has, a word
%% being a run of characters none of which is a space (the character ' ').
%% Workflow state counts words incrementally, with the separator of the
%% acquired facts; the reference counts the stored character codes
%% independently, with the task's separator.

:- use_module(library(random)).

wc_k(K, Key, Default, Value) :-
    (   K = json(Pairs), memberchk(Key-Value0, Pairs)
    ->  Value = Value0
    ;   Value = Default
    ).

wc_sep_word(K, Sep) :-
    wc_k(K, separator, space, S0),
    ( memberchk(S0, [space, whitespace]) -> Sep = S0 ; Sep = space ).

wc_sep_codes(K, Sep) :-
    wc_sep_word(K, S),
    ( S == whitespace -> Sep = [32, 9, 10, 13] ; Sep = [32] ).

domain_id(word_count, word_count).

question(word_count, 'Count how many words a string has, a word being a run of characters none of which is a space.').

knowledge_schema(word_count, json([
    type-object,
    properties-json([
        separator-json([type-string, enum-[space]]),
        definition-json([type-string]),
        invariants-json([type-array, items-json([type-string])]),
        rules-json([type-object])
    ]),
    required-[separator, definition, invariants, rules]
])).

knowledge_prompt(word_count, 'Give the word_count task facts as JSON: separator, which must be "space" for this task (only the character space ends a word), a one-sentence definition, invariants as a list of sentences, and update rules as an object of sentences. Facts only, no code.').

seed_knowledge(word_count, json([
    separator-space,
    definition-'How many words the string has, a word being a run of characters none of which is a space.',
    invariants-[
        'The count is a non-negative integer.',
        'A word starts at the first non-space character and at every non-space character that follows a space.',
        'The count is at most the number of characters.'
    ],
    rules-json([
        push-'Read one character: on a space the current word ends; on a non-space with no word open a new word starts and the count rises by one.'
    ])
])).

validate_knowledge(word_count, K, Faults) :-
    findall(F, wc_fault(K, F), Faults).

wc_fault(K, 'knowledge must be a JSON object') :-
    \+ K = json(_).

wc_fault(K, 'separator must be "space" for this task (only the character space ends a word)') :-
    K = json(Pairs),
    \+ ( memberchk(separator-S, Pairs), S == space ).

wc_fault(K, 'definition must be a non-empty string') :-
    K = json(Pairs),
    \+ ( memberchk(definition-D, Pairs), atom(D), D \== '' ).

wc_fault(K, 'invariants must be a non-empty list of sentences') :-
    K = json(Pairs),
    \+ ( memberchk(invariants-Inv, Pairs), is_list(Inv), Inv \== [] ).

wc_fault(K, 'rules must be an object') :-
    K = json(Pairs),
    \+ ( memberchk(rules-R, Pairs), R = json(_) ).

obligation_docs(word_count, _K, [
    ob('counter_domain', 'word count is a non-negative integer and the in-word flag is 0 or 1'),
    ob('prefix_count', 'the counter equals the independent count of word starts in the stored characters')
]).

transition_docs(word_count, _K, [
    doc(push, 'read one character and update the word count and in-word flag', ['counter_domain', 'prefix_count'])
]).

operation_names(word_count, _K, [push]).

initial_state(word_count, _K, wc([], 0, 0)).

%% the space alone, as the task says it: not the acquired fact, which a wrong
%% answer of the model would put into both sides
reference_initial(word_count, _K, wref([32], [])).

serialize_state(word_count, wc(Chars, Count, InWord),
                json([chars-Chars, count-Count, in_word-InWord])).

observe(word_count, wc(_, Count, _), Count).

operation(word_count, push, wc(Chars, Count, InWord), Args, K,
          wc(Chars1, Count1, InWord1)) :- !,
    wc_char(Args, C),
    wc_sep_codes(K, Sep),
    append(Chars, [C], Chars1),
    (   memberchk(C, Sep)
    ->  Count1 = Count, InWord1 = 0
    ;   InWord =:= 0
    ->  Count1 is Count + 1, InWord1 = 1
    ;   Count1 = Count, InWord1 = 1
    ).

operation(word_count, Name, _, _, _, _) :-
    format(atom(M), 'unknown word_count operation ~w', [Name]),
    throw(M).

wc_char(Args, C) :-
    wc_k(Args, char, 32, C0),
    ( integer(C0) -> C = C0 ; C = 32 ).

reference_operation(word_count, push, wref(Sep, Chars), Args, _K,
                    wref(Sep, Chars1)) :- !,
    wc_char(Args, C),
    append(Chars, [C], Chars1).

reference_operation(word_count, Name, _, _, _, _) :-
    format(atom(M), 'unknown word_count reference operation ~w', [Name]),
    throw(M).

reference_observe(word_count, wref(Sep, Chars), Count) :-
    wc_ref_count(Chars, Sep, Count).

wc_ref_count(Chars, Sep, Count) :-
    wc_ref_count_from(Chars, Sep, 0, 0, Count).

wc_ref_count_from([], _, _, Count, Count).
wc_ref_count_from([C|Cs], Sep, InWord, Acc, Count) :-
    (   memberchk(C, Sep)
    ->  wc_ref_count_from(Cs, Sep, 0, Acc, Count)
    ;   InWord =:= 0
    ->  Acc1 is Acc + 1,
        wc_ref_count_from(Cs, Sep, 1, Acc1, Count)
    ;   wc_ref_count_from(Cs, Sep, 1, Acc, Count)
    ).

generate_trace(word_count, Seed, Steps, _K, Ops) :-
    set_random(seed(Seed)),
    findall(op(push, json([char-C])),
            ( between(1, Steps, _),
              R is random(32),
              ( R < 4 -> C = 32 ; R =:= 4 -> C = 9 ; R =:= 5 -> C = 10 ; C is 91 + R )
            ),
            Ops).

scripted_traces(word_count, _K, Traces) :-
    bench_cases(word_count, Cases),
    findall(trace(Name, Ops),
            member(case(Name, Ops, _), Cases),
            Traces).

violations(word_count, wc(Chars, Count, InWord), K, Vs) :-
    wc_sep_codes(K, Sep),
    findall(V, wc_violation(Chars, Count, InWord, Sep, V), Vs).

wc_violation(_, Count, _, _, v('counter_domain', M)) :-
    \+ ( integer(Count), Count >= 0 ),
    format(atom(M), 'word count ~w is not a non-negative integer', [Count]).

wc_violation(_, _, InWord, _, v('counter_domain', M)) :-
    \+ memberchk(InWord, [0, 1]),
    format(atom(M), 'in-word flag ~w is not 0 or 1', [InWord]).

wc_violation(Chars, Count, _, Sep, v('prefix_count', M)) :-
    wc_ref_count(Chars, Sep, Want),
    Count =\= Want,
    format(atom(M), 'counter ~w differs from prefix count ~w of ~w', [Count, Want, Chars]).

bench_cases(word_count, [
    case('word-count-case-1', [op(push, json([char-104])),
                               op(push, json([char-101])),
                               op(push, json([char-108])),
                               op(push, json([char-108])),
                               op(push, json([char-111])),
                               op(push, json([char-32])),
                               op(push, json([char-119])),
                               op(push, json([char-111])),
                               op(push, json([char-114])),
                               op(push, json([char-108])),
                               op(push, json([char-100]))], 2),
    case('word-count-case-2', [], 0),
    case('word-count-case-3', [op(push, json([char-32])),
                               op(push, json([char-32])),
                               op(push, json([char-97])),
                               op(push, json([char-32])),
                               op(push, json([char-32])),
                               op(push, json([char-98])),
                               op(push, json([char-32])),
                               op(push, json([char-32]))], 2),
    case('word-count-case-4', [op(push, json([char-111])),
                               op(push, json([char-110])),
                               op(push, json([char-101]))], 1),
    case('word-count-case-5', [op(push, json([char-32]))], 0),
    %% a tab and a newline are characters of a word
    case('word-count-case-6', [op(push, json([char-97])),
                               op(push, json([char-9])),
                               op(push, json([char-98])),
                               op(push, json([char-10])),
                               op(push, json([char-99]))], 1)
]).

repair(word_count, _, _, _) :- fail.
