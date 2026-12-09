%% library(reasoning/answer) -- a question answered by a loop of mining,
%% expanding and integrating, the model asked where the local tools give no
%% answer of their own (since 1.228.0; the not-done list since 1.229.0).
%%
%%     cocolog -s test/answer.pl        from this repository's root
%%
%% The model is a stub throughout (reason_live_stub(Key, answer, Reply)):
%% no call is made and no credit is spent. The keys are unset first, so a
%% stub that does not match is no call either. WordNet's sections are
%% skipped where its files are not there.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/live)).
:- use_module(library(reasoning/answer)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    typology_load(english),
    forall(member(S, [local_only, no_model, the_loop, options, said, senses, checks, about_word,
                      repeats, order, memory, failure]),
           ( aw_fresh, aw_defaults, once(S) )),
    checks_done.

aw_defaults :-
    forall(member(O-V, [model-enrich, calls-3, depth-2, terms-3, unread-drop, store-off, order-flow, memory-on]),
           answer_set(O, V)).

%% A question as if none was asked before: the knowledge base, the memory
%% and the stubs cleared.
aw_fresh :- expand_reset, answer_forget, retractall(reason_live_stub(_, _, _)).

aw_stub(K, R) :- assertz(reason_live_stub(K, answer, R)).

wordnet_here :- expand_get(wordnet, Dir), atom_concat(Dir, '/index.noun', F), exists_file(F).

%% The stubs of the loop's model: the question's, then two nouns'.
calculator_stubs :-
    aw_stub('What is a calculator?',
            'A calculator is a machine. A calculator has keys. A calculator is a toy. Calculators are wonderful, aren''t they?'),
    aw_stub('What is a machine?', 'A machine is a device. A machine does work.'),
    aw_stub('What is a key?', 'A key is a button.').

%% A worked-out answer and a proof need no model.
local_only :-
    section('the local tools first'),
    calculator_stubs,
    answer_question(english, 'What is two plus three?', T1, answer(_, _, _, stats(C1, _))),
    check('a worked-out answer', T1, 'Two plus three is five.'),
    check('no model is asked for it', C1, 0),
    answer_question(english, 'A dog is an animal. Is a dog an animal?', T2, answer(_, I2, _, stats(C2, _))),
    check('a proof of the knowledge base', T2, 'Yes. A dog is an animal.'),
    ( I2 = [item(_, S2, proved)] -> true ; S2 = I2 ),
    check('its sources: the knowledge base, and WordNet''s hypernyms', S2, [kb, wordnet]),
    check('and no model', C2, 0),
    answer_question(english, 'A dog is not a cat. Is a dog a cat?', T3, _),
    check('a disproof', T3, 'No. A dog is not a cat.').

%% With no model ready (no key, no stub), the local answer alone.
no_model :-
    section('no model ready'),
    (   wordnet_here
    ->  answer_question(english, 'What is a calculator?', T1, answer(_, _, _, stats(C1, R1))),
        check('WordNet''s sense where no word chooses one: the head word, more hyponyms', T1,
              'A calculator is a small machine that is used for mathematical calculations.'),
        check('no call', C1-R1, 0-1)
    ;   skip('WordNet''s files are not there')
    ),
    answer_question(english, 'Who invented the abacus?', T2, _),
    check('nothing known, nothing asked', T2, 'I do not know.').

the_loop :-
    section('the loop: the model asked, its sentences checked, its nouns defined'),
    (   wordnet_here
    ->  calculator_stubs,
        answer_question(english, 'A calculator is not a toy. What is a calculator?', T, R),
        check('the answer, each noun''s definition after the sentence that brought it', T,
              'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A machine is a device. A machine does work. A calculator has keys. A key is a button.'),
        R = answer(_, Items, Dropped, stats(Calls, Rounds)),
        findall(K, member(item(_, _, K), Items), Ks),
        check('WordNet''s sense that fits the reply leads, then the reply''s sentences: checked or the model''s', Ks,
              [definition, checked, checked, model, model, model]),
        ( Items = [_, item(_, S2, _)|_] -> true ; S2 = Items ),
        check('a sentence WordNet proves: checked by it', S2, [model, wordnet]),
        findall(W, member(dropped(_, W), Dropped), Ws),
        check('dropped: what the knowledge base denies, and what the reader cannot read', Ws, [disagrees([kb]), unread]),
        check('three calls, two rounds (the nouns machine and key in the second)', Calls-Rounds, 3-2)
    ;   skip('WordNet''s files are not there')
    ).

options :-
    section('the options'),
    (   wordnet_here
    ->  calculator_stubs,
        answer_set(depth, 1),
        answer_question(english, 'What is a calculator?', T1, answer(_, _, _, stats(C1, R1))),
        check('depth 1: the question''s round alone (nothing denies the toy here)', T1,
              'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys. A calculator is a toy.'),
        check('one call, one round', C1-R1, 1-1),
        answer_forget, answer_set(depth, 2), answer_set(calls, 1),
        answer_question(english, 'What is a calculator?', _, answer(_, _, D2, stats(C2, _))),
        check('calls 1: the nouns get no call', C2, 1),
        findall(N, member(dropped(N, no_sense), D2), Ns2),
        check('and no WordNet sense fits them: left', Ns2, [machine, key, toy]),
        answer_forget, answer_set(calls, 3), answer_set(model, needed),
        answer_question(english, 'What is a calculator?', T3, answer(_, _, _, stats(C3, _))),
        check('needed: WordNet''s gloss is an answer, no call', C3, 0),
        check('its ranked sense', T3, 'A calculator is a small machine that is used for mathematical calculations.'),
        answer_set(model, off),
        answer_question(english, 'Who invented the abacus?', _, answer(_, _, _, stats(C4, _))),
        check('off: no call', C4, 0),
        answer_forget, answer_set(model, enrich), answer_set(unread, keep), answer_set(depth, 1),
        answer_question(english, 'What is a calculator?', _, answer(_, I5, _, _)),
        ( member(item(U5, [model], unread), I5) -> true ; U5 = none ),
        check('unread keep: the sentence the reader cannot read is kept, marked', U5, 'Calculators are wonderful, aren''t they?'),
        answer_forget, answer_set(unread, drop), answer_set(store, on),
        expand_reset,
        answer_question(english, 'What is a calculator?', _, _),
        expand_kb(K6),
        check('store on: the kept sentences are in the knowledge base, as a statement stores them', K6,
              ['machine(A) :- calculator(A).', 'calculator(a(calculator)).', 'key(a(pl(key))).', 'have(a(calculator), a(pl(key))).', 'toy(A) :- calculator(A).']),
        aw_fresh,
        aw_stub('What is a calculator?', 'A calculator does arithmetic.'),
        answer_set(store, off), answer_set(depth, 2),
        answer_question(english, 'What is a calculator?', T7, answer(_, I7, _, stats(C7, _))),
        check('a noun''s WordNet sense that shares a word with the answer: no call for it', C7, 1),
        ( last(I7, item(_, S7, K7)) -> true ; S7 = I7, K7 = I7 ),
        check('its source', S7-K7, [wordnet]-definition),
        check('the answer', T7, 'A calculator is a small machine that is used for mathematical calculations. A calculator does arithmetic. Arithmetic is the branch of pure mathematics dealing with the theory of numerical calculations.')
    ;   skip('WordNet''s files are not there')
    ),
    catch(answer_set(colour, red), E, true),
    ( nonvar(E), E = error(domain_error(answer_option, colour), _) -> V8 = refused ; V8 = E ),
    check('an option that is none', V8, refused).

said :-
    section('said'),
    (   wordnet_here
    ->  calculator_stubs,
        answer_set(depth, 1),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, R),
        answer_say(R, S),
        check('the report', S,
              'Question: A calculator is not a toy. What is a calculator?\nAnswer: A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys.\nSources:\n  - A calculator is a small machine that is used for mathematical calculations. (WordNet)\n  - A calculator is a machine. (the model, checked by WordNet)\n  - A calculator has keys. (the model, not checked)\nDropped:\n  - A calculator is a toy. (the knowledge base says otherwise)\n  - Calculators are wonderful, aren''t they? (the reader cannot read it)\nModel calls: 1. Rounds: 1.')
    ;   skip('WordNet''s files are not there')
    ).

%% 1.229.0's item 1: a sense where no word chooses one.
senses :-
    section('WordNet''s sense with no model'),
    (   wordnet_here
    ->  forall(member(Q-Want-Why,
                      [ 'What is a whale?'-'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head.'-'the head word (the first sense is giant, hulk, heavyweight, whale)',
                        'A computer has a mouse. What is a mouse?'-'A mouse is a hand-operated electronic device that controls the coordinates of a cursor on your computer screen as you move it around on a pad.'-'the topic: a computer is an artifact',
                        'What is a mouse?'-'A mouse is any of numerous small rodents typically resembling diminutive rats having pointed snouts and small ears on elongated bodies with slender usually hairless tails.'-'no topic: SemCor''s tags',
                        'What is a volcano?'-'A volcano is a mountain formed by volcanic material.'-'one tag is too few; the head word',
                        'What is a key?'-'A key is metal device shaped in such a way that when it is inserted into the appropriate lock the lock''s mechanism can be rotated.'-'SemCor''s 14 tags',
                        'What is food?'-'Food is any substance that can be metabolized by an animal to give energy and build tissue.'-'food read as an adjective asks for the noun' ]),
               ( aw_fresh, answer_question(english, Q, T, _), check(Why, T, Want) ))
    ;   skip('WordNet''s files are not there')
    ).

%% Item 2: a predicate's head, and WordNet's definition.
checks :-
    section('more checks: the kind of a predicate, WordNet''s definition'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs. A whale is a mammal of the sea. A whale is a kind of mammal.'),
        answer_question(english, 'What is a whale?', _, R1),
        R1 = answer(_, I1, _, _),
        findall(K, member(item(_, _, K), I1), Ks1),
        check('supported, the model''s, the kind of a mammal of the sea, a kind of mammal', Ks1, [definition, supported, model, kind, checked]),
        answer_say(R1, S1),
        atomic_list_concat(L1, '\n', S1),
        nth1(5, L1, A1), nth1(7, L1, B1),
        check('said: supported', A1, '  - A whale breathes air through a blowhole. (the model, as WordNet''s definition says)'),
        check('said: its kind', B1, '  - A whale is a mammal of the sea. (the model; WordNet checks only its kind)'),
        aw_fresh,
        aw_stub('What is a calculator?', 'A calculator is a toy for children. A calculator is a machine for arithmetic.'),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, answer(_, I2, D2, _)),
        findall(K, member(item(_, _, K), I2), Ks2),
        check('a machine for arithmetic: its kind checked', Ks2, [definition, kind]),
        check('a toy for children: the knowledge base denies its kind', D2, [dropped('A calculator is a toy for children.', disagrees([kb]))])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 4: a sentence about the word.
about_word :-
    section('a sentence about the word'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is food?', 'The word food means material that an animal eats. The word comes from an old language. Food gives energy to an animal.'),
        answer_question(english, 'What is food?', T1, answer(_, _, D1, _)),
        check('said of the thing', T1,
              'Food is any substance that can be metabolized by an animal to give energy and build tissue. Food is material that an animal eats. Food gives energy to an animal.'),
        check('a sentence about the word alone: dropped', D1, [dropped('The word comes from an old language.', about_word)]),
        aw_fresh,
        aw_stub('What is a volcano?', 'The term volcano refers to a mountain with a vent.'),
        answer_question(english, 'What is a volcano?', _, answer(_, I2, _, _)),
        ( last(I2, item(T2, _, _)) -> true ; T2 = I2 ),
        check('refers to', T2, 'A volcano is a mountain with a vent.')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 3: each meaning once.
repeats :-
    section('each meaning once'),
    answer_set(depth, 1),
    aw_stub('What is a bird?', 'A bird flies to escape danger. A bird flies to escape the danger. Birds fly to escape danger.'),
    answer_question(english, 'What is a bird?', _, answer(_, I1, D1, _)),
    findall(T, member(item(T, [model], model), I1), Ts1),
    check('the first kept', Ts1, ['A bird flies to escape danger.']),
    check('the others: a determiner and a number aside, the same', D1,
          [dropped('A bird flies to escape the danger.', repeats('A bird flies to escape danger.')),
           dropped('Birds fly to escape danger.', repeats('A bird flies to escape danger.'))]),
    aw_fresh,
    aw_stub('What is a vent?', 'A vent lets hot gas escape. A vent lets gas escape. A vent lets cold gas escape.'),
    answer_question(english, 'What is a vent?', _, answer(_, I2, D2, _)),
    findall(T, member(item(T, [model], model), I2), Ts2),
    check('an adjective more is something more', Ts2, ['A vent lets hot gas escape.', 'A vent lets cold gas escape.']),
    check('an adjective less is nothing more', D2, [dropped('A vent lets gas escape.', repeats('A vent lets hot gas escape.'))]).

%% Item 5: the order.
order :-
    section('the order'),
    (   wordnet_here
    ->  calculator_stubs,
        answer_set(order, rounds),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', T, _),
        check('rounds: the question''s round first (1.228.0''s)', T,
              'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys. A machine is a device. A machine does work. A key is a button.')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 6: the memory.
memory :-
    section('the memory'),
    (   wordnet_here
    ->  calculator_stubs,
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, answer(_, _, _, stats(C1, _))),
        check('the first question: three calls', C1, 3),
        answer_set(depth, 1),
        answer_question(english, 'What is a machine?', T2, answer(_, I2, _, stats(C2, _))),
        check('a noun defined before: no call', C2, 0),
        check('what the model said of it', T2, 'A machine is a device. A machine does work.'),
        findall(S, member(item(_, S, _), I2), Ss2),
        check('remembered', Ss2, [[memory, model, wordnet], [memory, model]]),
        answer_say(answer(q, I2, [], stats(0, 1)), Say2),
        atomic_list_concat(L2, '\n', Say2), nth1(4, L2, A2),
        check('said', A2, '  - A machine is a device. (the model, checked by WordNet; remembered from an earlier question)'),
        answer_forget,
        answer_question(english, 'What is a machine?', _, answer(_, _, _, stats(C3, _))),
        check('forgotten: asked again', C3, 1),
        answer_set(memory, off), answer_set(depth, 2),
        answer_question(english, 'What is a calculator?', _, _),
        answer_question(english, 'What is a calculator?', _, answer(_, _, _, stats(C4, _))),
        check('memory off: asked again', C4, 3)
    ;   skip('WordNet''s files are not there')
    ).

%% Item 7: a failed call, and the rest after one.
failure :-
    section('a failed call and the rest'),
    answer_set(depth, 1),
    aw_stub('What is a key?', 'A key is a button.'),
    answer_question(english, 'What is a lamp?', _, answer(_, _, D1, stats(C1, _))),
    check('a call with no reply is no call', C1, 0),
    check('and is said', D1, [dropped('What is a lamp?', no_reply(none))]),
    answer_say(answer('Q?', [], [dropped('Q?', no_reply(401))], stats(0, 1)), S2),
    check('its status said', S2, 'Question: Q?\nAnswer: I do not know.\nSources:\nDropped:\n  - Q? (the model did not answer (status 401))\nModel calls: 0. Rounds: 1.'),
    aw_fresh,
    setenv('REASON_LIVE_KEY', 'test-no-key'),
    get_time(Now), nb_setval('$reason_live_rest', Now),
    (   reason_live_ready
    ->  V3 = ready
    ;   answer_question(english, 'What is a lamp?', _, answer(_, _, D3, stats(C3, _))),
        ( D3 = [dropped('What is a lamp?', resting(S))], integer(S), S >= 290, S =< 300 -> V3 = C3-resting ; V3 = C3-D3 )
    ),
    nb_setval('$reason_live_rest', 0), unsetenv('REASON_LIVE_KEY'),
    check('a model that rests is not asked, and that is said', V3, 0-resting).
