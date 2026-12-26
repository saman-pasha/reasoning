%% library(reasoning/answer) -- a question answered by a loop of mining,
%% expanding and integrating, the model asked where the local tools give no
%% answer of their own (since 1.228.0; the not-done lists since 1.229.0 and
%% 1.230.0).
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
                      repeats, order, memory, failure, verbs, reversed, terms, pronouns, topic, store,
                      subject_topic, refers, deeper, join, run_first, core, noun_round, refers_kind,
                      object_example, object_core, left_senses, best_two, pronoun_mods,
                      second_hand, more_support, noun_before, plain_reading, third_sample,
                      second_opinion, fourth_sample, second_wider, named_sense,
                      own_words, plain_question, numbers, two_verbs, not_read_second, new_words,
                      named_before, heads, stray, or_parts, more_rows, more_numbers, units_exact]),
           ( aw_fresh, aw_defaults, once(S) )),
    checks_done.

aw_defaults :-
    forall(member(O-V, [model-enrich, calls-3, depth-2, terms-3, unread-second, store-off, order-flow, memory-on, pronouns-on, join-on, term_sentences-2,
                        second-on, heads-on, stray-keep]),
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
        check('the answer: one subject''s sentences, then the definitions they brought (1.232.0), It for a subject said again', T,
              'A calculator is a small machine that is used for mathematical calculations. It is a machine and has keys. A machine is a device and does work. A key is a button.'),
        R = answer(_, Items, Dropped, stats(Calls, Rounds)),
        findall(K, member(item(_, _, K), Items), Ks),
        check('WordNet''s sense that fits the reply leads, then the reply''s sentences: checked or the model''s', Ks,
              [definition, checked, model, checked, model, model]),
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
              'A calculator is a small machine that is used for mathematical calculations. It is a machine and has keys. It is a toy.'),
        check('one call, one round', C1-R1, 1-1),
        answer_forget, answer_set(depth, 2), answer_set(calls, 1),
        answer_question(english, 'What is a calculator?', _, answer(_, _, D2, stats(C2, _))),
        check('calls 1: the nouns get no call', C2, 1),
        findall(N, member(dropped(N, no_sense), D2), Ns2),
        check('and none is left', Ns2, []),
        answer_question(english, 'What is a calculator?', _, _),
        answer_forget,
        answer_question(english, 'What is a calculator?', _, answer(_, I2b, _, _)),
        findall(T-K, ( member(item(T, [wordnet], K), I2b), K \== definition ), Ts2b),
        check('no word chooses their senses: each its first by rank, a sense in common use; since 1.233.0 the key a calculator has is a part of a device (a lever of a keyboard)', Ts2b,
              ['A machine is any mechanical or electrical device that transmits or modifies energy to perform or assist in the performance of human tasks.'-ranked,
               'A key is a lever that actuates a mechanism when depressed.'-part(calculator),
               'A toy is an artifact designed to be played with.'-ranked]),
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
        answer_forget, answer_set(unread, second), answer_set(store, on),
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
        check('the answer', T7, 'A calculator is a small machine that is used for mathematical calculations. It does arithmetic. Arithmetic is the branch of pure mathematics dealing with the theory of numerical calculations.')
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
              'Question: A calculator is not a toy. What is a calculator?\nAnswer: A calculator is a small machine that is used for mathematical calculations. It is a machine and has keys.\nSources:\n  - A calculator is a small machine that is used for mathematical calculations. (WordNet)\n  - A calculator is a machine. (the model, checked by WordNet)\n  - A calculator has keys. (the model, not checked)\nDropped:\n  - A calculator is a toy. (the knowledge base says otherwise)\n  - Calculators are wonderful, aren''t they? (the reader cannot read it)\nModel calls: 1. Rounds: 1.')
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
        aw_stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs. A whale is a mammal of the north. A whale is a kind of mammal.'),
        answer_question(english, 'What is a whale?', _, R1),
        R1 = answer(_, I1, _, _),
        findall(K, member(item(_, _, K), I1), Ks1),
        check('supported, the model''s, the kind of a mammal of the north, a kind of mammal', Ks1, [definition, supported, model, kind, checked]),
        answer_say(R1, S1),
        atomic_list_concat(L1, '\n', S1),
        nth1(5, L1, A1), nth1(7, L1, B1),
        check('said: supported', A1, '  - A whale breathes air through a blowhole. (the model, as WordNet''s definition says)'),
        check('said: its kind', B1, '  - A whale is a mammal of the north. (the model; WordNet checks only its kind)'),
        aw_fresh,
        aw_stub('What is a calculator?', 'A calculator is a toy for children. A calculator is a machine for arithmetic.'),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, answer(_, I2, D2, _)),
        findall(K, member(item(_, _, K), I2), Ks2),
        check('a machine for arithmetic: WordNet''s definition holds it (arithmetic is a kind of mathematics)', Ks2, [definition, supported]),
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
              'Food is any substance that can be metabolized by an animal to give energy and build tissue. It is material that an animal eats and gives energy to an animal.'),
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
    findall(T, member(item(T, [model|_], _), I1), Ts1),
    check('the first kept', Ts1, ['A bird flies to escape danger.']),
    check('the others: a determiner and a number aside, the same', D1,
          [dropped('A bird flies to escape the danger.', repeats('A bird flies to escape danger.')),
           dropped('Birds fly to escape danger.', repeats('A bird flies to escape danger.'))]),
    aw_fresh,
    aw_stub('What is a vent?', 'A vent lets hot gas escape. A vent lets gas escape. A vent lets cold gas escape.'),
    answer_question(english, 'What is a vent?', _, answer(_, I2, D2, _)),
    findall(T, member(item(T, [model|_], _), I2), Ts2),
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
              'A calculator is a small machine that is used for mathematical calculations. It is a machine and has keys. A machine is a device and does work. A key is a button.')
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
        check('what the model said of it', T2, 'A machine is a device and does work.'),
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

%% 1.230.0's item 1: what a thing does, supported through WordNet's links
%% and the subject's parts.
verbs :-
    section('what a thing does: WordNet''s links and parts'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a whale?', 'A whale swims with flippers and a tail. A whale breathes water through gills.'),
        answer_question(english, 'What is a whale?', _, answer(_, I1, _, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('flippers and a tail are a whale''s parts, and a flipper is for swimming; gills are not (since 1.234.0 not its core either: the definition says `breathing through a blowhole'')', TKs1,
              ['A whale swims with flippers and a tail.'-supported, 'A whale breathes water through gills.'-model]),
        aw_fresh,
        aw_stub('What is a calculator?', 'A calculator performs arithmetic calculations.'),
        answer_question(english, 'What is a calculator?', _, answer(_, I2, _, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        check('perform is a light verb; arithmetic is a kind of mathematics, the gloss''s mathematical', Ks2, [supported])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 2: a kind the wrong way round.
reversed :-
    section('a kind the wrong way round'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a calculator?', 'A device is a machine. A calculator is a machine.'),
        answer_question(english, 'What is a calculator?', _, R),
        R = answer(_, _, D, _),
        check('dropped', D, [dropped('A device is a machine.', reversed(device, machine))]),
        answer_say(R, S), atomic_list_concat(L, '\n', S),
        ( member(L6, L), sub_atom(L6, 0, _, _, '  - A device') -> true ; L6 = none ),
        check('said', L6, '  - A device is a machine. (WordNet says that a machine is a kind of device, not the reverse)')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 3: the nouns a round defines.
terms :-
    section('the nouns a later round defines'),
    (   wordnet_here
    ->  answer_set(terms, 4),
        aw_stub('What is a bird?', 'A bird flies to search for food. A bird is a thing with feathers. The wings produce lift.'),
        answer_question(english, 'What is a bird?', _, answer(_, I1, D1, _)),
        findall(Q, member(dropped(Q, no_reply(none)), D1), Qs1),
        check('asked: food and lift (the 3 calls spent); not search (a verb after to), not thing (too general), not feather (WordNet''s gloss names birds), not wing (since 1.234.0 its definition fits: an organ for flying, and a bird flies)', Qs1,
              ['What is food?', 'What is lift?']),
        findall(T, ( member(item(T, [wordnet], definition), I1), sub_atom(T, 0, _, _, 'A wing') ), Tw0),
        check('the wing that fits', Tw0, ['A wing is a movable organ for flying.']),
        findall(T-K, ( member(item(T, [wordnet], K), I1), sub_atom(T, 0, _, _, 'A feather') ), Ts0),
        check('the feather that fits (since 1.237.0 its way is named: the definition names birds)', Ts0,
              ['A feather is the light horny waterproof structure forming the external covering of birds.'-named]),
        findall(T, member(item(T, [wordnet], ranked), I1), Ts1),
        check('no model answered: its sense in common use', Ts1,
              ['Food is any substance that can be metabolized by an animal to give energy and build tissue.']),
        findall(T, member(item(T, [wordnet], related), I1), Ts2),
        check('lift: one tag on its first sense, so a word near the answer''s chose it (a wing is an airfoil, 1.231.0)', Ts2,
              ['Lift is the component of the aerodynamic forces acting on an airfoil that opposes gravity.'])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 4: It and They.
pronouns :-
    section('a subject said again'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a pilot?', 'A pilot flies a plane. A pilot works for an airline.'),
        answer_question(english, 'What is a pilot?', T1, _),
        yes_no(sub_atom(T1, _, _, _, ' It '), P1),
        check('a person keeps the noun', P1, no),
        aw_fresh, answer_set(join, off),
        aw_stub('What is a whale?', 'Whales live in the ocean. Whales eat fish.'),
        answer_question(english, 'What is a whale?', T2, answer(_, I2, _, _)),
        check('They for a plural subject', T2,
              'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. Whales live in the ocean. They eat fish.'),
        findall(T, member(item(T, _, _), I2), Ts2), last(Ts2, Last2),
        check('the item keeps its sentence whole', Last2, 'Whales eat fish.'),
        answer_forget, answer_set(pronouns, off),
        answer_question(english, 'What is a whale?', T3, _),
        check('pronouns off', T3,
              'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. Whales live in the ocean. Whales eat fish.'),
        aw_fresh, answer_set(pronouns, on), answer_set(model, off),
        answer_question(english, 'What is a bird?', T4, _),
        check('the gloss''s number: a plural noun first', T4,
              'Birds are warm-blooded egg-laying vertebrates characterized by feathers and forelimbs modified as wings.')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 6: another subject.
topic :-
    section('a sentence about another subject'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(stray, drop),
        aw_stub('What is a whale?', 'A whale lives in the ocean. A calculator is a machine for arithmetic.'),
        answer_question(english, 'What is a whale?', _, answer(_, _, D1, _)),
        check('dropped', D1, [dropped('A calculator is a machine for arithmetic.', off_topic)]),
        aw_fresh,
        aw_stub('Why do birds fly?', 'A bird flies to search for food. The wings produce lift. A display shows the result.'),
        answer_question(english, 'Why do birds fly?', T2, answer(_, _, D2, _)),
        check('kept: wings are a bird''s parts', T2, 'A bird flies to search for food. The wings produce lift.'),
        check('dropped: a display', D2, [dropped('A display shows the result.', off_topic)])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 7: the memory in a store, across processes.
store :-
    section('the memory in a store, across processes'),
    (   wordnet_here
    ->  scratch(Dir),
        atomic_list_concat([Dir, '/memory.pl'], F),
        atomic_list_concat([Dir, '/kb'], KB),
        setup_call_cleanup(open(F, write, S),
            format(S, "~w~n~w~n~w~n~w~n~w~n~w~n",
                   [':- use_module(library(reasoning/typology)).',
                    ':- use_module(library(reasoning/reason)).',
                    ':- use_module(library(reasoning/answer)).',
                    'main :- forall(member(V, [''REASON_LIVE_KEY'', ''ANTHROPIC_API_KEY'', ''OPENAI_API_KEY'']), unsetenv(V)), typology_load(english),',
                    '    assertz(reason_live_stub(''What is a machine?'', answer, ''A machine is a device. A machine does work.'')), answer_set(depth, 1),',
                    '    answer_question(english, ''What is a machine?'', _, answer(_, _, _, stats(C, _))), format("calls ~w~n", [C]).']),
            close(S)),
        findall(O, ( member(_, [1, 2]),
                     atomic_list_concat(['--embed ', KB, ' -s ', F], Args),
                     cocolog_out(Args, Cs), atom_codes(O0, Cs),
                     ( sub_atom(O0, B, _, _, 'calls ') -> sub_atom(O0, B, 7, _, O) ; O = O0 ) ), Os),
        (   Os = [O1|_], atom(O1), sub_atom(O1, _, _, _, 'carries no embedded engine')
        ->  format("     SKIP: this Cocolog has no embedded store (it was built with EMBED=0)~n")
        ;   check('the second process takes the first one''s answer from the store', Os, ['calls 1', 'calls 0'])
        )
    ;   skip('WordNet''s files are not there')
    ).

%% 1.231.0's item 1: the subject and the round's own nouns decide the topic.
subject_topic :-
    section('the topic: the subject, and the round''s own nouns'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(stray, drop),
        aw_stub('What is a calculator?',
                'A calculator is a small electronic device. A calculator works with numbers. A user enters numbers with a keypad. A display shows the result.'),
        answer_question(english, 'What is a calculator?', _, answer(_, _, D1, _)),
        check('a user and a display: their subjects are new, and no noun is a calculator''s (numbers pass no more)', D1,
              [dropped('A user enters numbers with a keypad.', off_topic), dropped('A display shows the result.', off_topic)])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 2: `the N' after `X is a ... N' is X.
refers :-
    section('a noun phrase that refers back'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a volcano?', 'A volcano is an opening in Earth''s crust. The opening allows molten rock to rise.'),
        answer_question(english, 'What is a volcano?', T1, answer(_, I1, _, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        check('the opening is the volcano', Ts1, ['A volcano is an opening in Earth''s crust.', 'A volcano allows molten rock to rise.']),
        check('said', T1, 'A volcano is a fissure in the earth''s crust through which molten lava and gases erupt. It is an opening in Earth''s crust and allows molten rock to rise.')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 4: the glosses of the definition's words.
deeper :-
    section('the glosses of the definition''s words'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a whale?', 'A whale lives in the ocean. A whale lives in the desert. A whale lives in trees.'),
        answer_question(english, 'What is a whale?', _, answer(_, I1, _, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('the ocean: the cetacean is aquatic, living in water (an ocean is a body of water); not the desert, not trees', TKs1,
              ['A whale lives in the ocean.'-supported, 'A whale lives in the desert.'-model, 'A whale lives in trees.'-model]),
        aw_fresh,
        aw_stub('What is food?', 'Food provides energy to living things. Food plays music.'),
        answer_question(english, 'What is food?', _, answer(_, I2, _, _)),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        check('energy is in food''s gloss, and an animal is a living organism', TKs2,
              ['Food provides energy to living things.'-supported, 'Food plays music.'-model])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 5: two sentences of one subject said as one.
join :-
    section('two sentences of one subject joined'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a whale?', 'A whale is a large mammal. A whale lives in the ocean. A whale breathes air through a blowhole. A whale swims with flippers and a tail.'),
        answer_question(english, 'What is a whale?', T1, R1),
        check('two at a time, the pronoun before each', T1,
              'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. It is a large mammal and lives in the ocean. It breathes air through a blowhole and swims with flippers and a tail.'),
        R1 = answer(_, I1, _, _), length(I1, N1),
        check('the items keep their sentences', N1, 5),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1), nth1(2, Ls1, A1),
        check('answer_say/2 says the same paragraph', A1, 'Answer: A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. It is a large mammal and lives in the ocean. It breathes air through a blowhole and swims with flippers and a tail.'),
        answer_set(join, off), answer_forget,
        answer_question(english, 'What is a whale?', T2, _),
        check('join off', T2,
              'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. It is a large mammal. It lives in the ocean. It breathes air through a blowhole. It swims with flippers and a tail.')
    ;   skip('WordNet''s files are not there')
    ).

%% 1.232.0's item 1: the definitions after a run of one subject's sentences.
run_first :-
    section('one subject''s sentences first, then the definitions'),
    (   wordnet_here
    ->  answer_set(depth, 2),
        aw_stub('What is a whale?', 'A whale is a large mammal. A whale lives in the ocean. A whale breathes air through a blowhole.'),
        answer_question(english, 'What is a whale?', T1, _),
        check('the run joined, the pronoun across it; the mammal, the ocean and the air after it', T1,
              'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. It is a large mammal and lives in the ocean. It breathes air through a blowhole. A mammal is any warm-blooded vertebrate having the skin more or less covered with hair. An ocean is a large body of water constituting a principal part of the hydrosphere. Air is a mixture of gases required for breathing.')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 2: the core of a clause.
core :-
    section('the core of a clause'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(join, off),
        aw_stub('Why do birds fly?', 'A bird flies to search for food. A bird swims under the sea.'),
        answer_question(english, 'Why do birds fly?', _, R1),
        R1 = answer(_, I1, _, _),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('a bird flies (to fly is to wing, and a bird has wings); not a bird swims', TKs1,
              ['A bird flies to search for food.'-core('A bird flies.'), 'A bird swims under the sea.'-model]),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(L1, Ls1), sub_atom(L1, 0, _, _, '  - A bird flies') -> true ; L1 = none ),
        check('said', L1, '  - A bird flies to search for food. (the model; WordNet''s definition holds `A bird flies.'', not the rest)')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 3: a noun's round says two sentences.
noun_round :-
    section('a noun''s round: two of the model''s sentences'),
    (   wordnet_here
    ->  answer_set(terms, 1),
        aw_stub('Why do birds fly?', 'A bird flies to search for food.'),
        aw_stub('What is food?', 'Food provides energy to living things. Food supports growth. Food comes from plants.'),
        answer_question(english, 'Why do birds fly?', _, answer(_, I1, D1, _)),
        findall(T, ( member(item(T, [model|_], _), I1), sub_atom(T, 0, 4, _, 'Food') ), Ts1),
        check('two kept', Ts1, ['Food provides energy to living things.', 'Food supports growth.']),
        check('the third dropped', D1, [dropped('Food comes from plants.', enough)]),
        answer_say(answer('Why do birds fly?', I1, D1, stats(2, 2)), S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(Lst1, Ls1), sub_atom(Lst1, 0, _, _, '  - Food comes') -> true ; Lst1 = none ),
        check('said', Lst1, '  - Food comes from plants. (a noun''s round keeps 2 of the model''s sentences)')
    ;   skip('WordNet''s files are not there')
    ).

%% Item 5: `the N' for the round's own noun, a kind of N in WordNet.
refers_kind :-
    section('the N: the round''s noun where it is a kind of N'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a whale?', 'A whale lives in the ocean. The animal breathes air.'),
        answer_question(english, 'What is a whale?', _, answer(_, I1, _, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        check('the animal is the whale (a whale is an animal)', Ts1, ['A whale lives in the ocean.', 'A whale breathes air.']),
        aw_fresh, answer_set(depth, 1), answer_set(stray, drop),
        aw_stub('What is a whale?', 'A whale lives in the ocean. The ship carries cargo.'),
        answer_question(english, 'What is a whale?', _, answer(_, _, D2, _)),
        check('the ship is no whale: another subject', D2, [dropped('The ship carries cargo.', off_topic)])
    ;   skip('WordNet''s files are not there')
    ).

%% 1.233.0's item 1: what a thing does to another thing, held by the
%% object's definition or by an example of the verb.
object_example :-
    section('the object''s definition and the verb''s example'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a bee?', 'A bee makes honey. A bee gives milk.'),
        answer_question(english, 'What is a bee?', _, R1),
        R1 = answer(_, I1, _, _),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('honey is produced by bees; milk is secreted by mammals, and a bee is none', TKs1,
              ['A bee makes honey.'-object(honey), 'A bee gives milk.'-model]),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(L1, Ls1), sub_atom(L1, 0, _, _, '  - A bee makes') -> true ; L1 = none ),
        check('said', L1, '  - A bee makes honey. (the model, as WordNet''s definition of `honey'' says)'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a robin?', 'A robin lays eggs.'),
        answer_question(english, 'What is a robin?', _, answer(_, I2, _, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        check('an egg is laid by female birds: laid is lay (verb.exc), and a robin is a bird', Ks2, [object(egg)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a hen?', 'A hen lays eggs.'),
        answer_question(english, 'What is a hen?', _, answer(_, I2b, _, _)),
        findall(K, member(item(_, [model|_], K), I2b), Ks2b),
        check('a hen is an adult female bird, and a bird is egg-laying: its own definition holds it (egg is a content word since 1.234.0)', Ks2b, [supported]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a dog?', 'A dog barks at strangers. A dog flies through the air.'),
        answer_question(english, 'What is a dog?', _, answer(_, I3, _, _)),
        findall(T-K, member(item(T, [model|_], K), I3), TKs3),
        check('bark''s example: The dogs barked at the stranger; no example of fly has a dog', TKs3,
              ['A dog barks at strangers.'-example(bark), 'A dog flies through the air.'-model]),
        aw_fresh, answer_set(depth, 1),
        aw_stub('What is a flower?', 'A flower flies through the air.'),
        answer_question(english, 'What is a flower?', _, answer(_, I4, _, _)),
        findall(K, member(item(_, [model|_], K), I4), Ks4),
        check('fly''s We fly flowers: the flower after the verb is no subject', Ks4, [model])
    ;   skip('WordNet''s files are not there')
    ).

%% Items 1 and 3: the core without the object, and a core of one word.
object_core :-
    section('the core without its object; a core of one word'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is a knife?', 'A knife cuts food.'),
        answer_question(english, 'What is a knife?', _, answer(_, I1, _, _)),
        findall(K, member(item(_, [model|_], K), I1), Ks1),
        check('a knife is a cutting instrument: `A knife cuts.''', Ks1, [core('A knife cuts.')]),
        ( answer:aq_word_matches(arithmetic, [mathematical]) -> M1 = yes ; M1 = no ),
        ( answer:aq_close_match(arithmetic, [mathematical]) -> M2 = yes ; M2 = no ),
        check('arithmetic is a kind of mathematics: a match for two words, not for a core of one', M1-M2, yes-no),
        ( answer:aq_close_match(fly, [wings]) -> M3 = yes ; M3 = no ),
        check('to fly is to wing: a word of its own synset', M3, yes)
    ;   skip('WordNet''s files are not there')
    ).

%% Item 2: the sense of a noun the calls left.
left_senses :-
    section('the sense of a noun the calls left'),
    (   wordnet_here
    ->  answer_set(depth, 2), answer_set(terms, 1),
        aw_stub('What is a plane?', 'A plane has wings.'),
        answer_question(english, 'What is a plane?', _, R1),
        R1 = answer(_, I1, _, _),
        findall(T-K, ( member(item(T, [wordnet], K), I1), sub_atom(T, 0, 6, _, 'A wing') ), TKs1),
        check('a wing that is a part of an airplane (WordNet''s holonym)', TKs1,
              ['A wing is one of the horizontal airfoils on either side of the fuselage of an airplane.'-part(plane)]),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(L1, Ls1), sub_atom(L1, 0, _, _, '  - A wing') -> true ; L1 = none ),
        check('said', L1, '  - A wing is one of the horizontal airfoils on either side of the fuselage of an airplane. (WordNet, the sense that is a part of a plane)'),
        aw_fresh, answer_set(depth, 2), answer_set(terms, 1),
        aw_stub('What is a calculator?', 'A calculator has keys.'),
        answer_question(english, 'What is a calculator?', _, answer(_, I2, _, _)),
        findall(T, ( member(item(T, [wordnet], part(_)), I2) ), Ts2),
        check('a key that is a lever of a keyboard: a keyboard and a calculator are devices', Ts2,
              ['A key is a lever that actuates a mechanism when depressed.']),
        aw_fresh, answer_set(depth, 2), answer_set(terms, 1),
        aw_stub('What is an ocean?', 'A seal swims in the ocean.'),
        answer_question(english, 'What is an ocean?', _, answer(_, I3, _, _)),
        findall(T-K, ( member(item(T, [wordnet], K), I3), sub_atom(T, 0, 6, _, 'A seal') ), TKs3),
        check('a seal that swims is the mammal, not the wax (swim is a verb of motion)', TKs3,
              ['A seal is any of numerous marine mammals that come on shore to breed.'-living])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 4: a noun's round keeps its best two sentences.
best_two :-
    section('a noun''s round: its best two sentences'),
    (   wordnet_here
    ->  answer_set(terms, 1),
        aw_stub('Why do birds fly?', 'A bird flies to search for food.'),
        aw_stub('What is food?', 'Food comes from plants. Food supports growth. Food provides energy to living things.'),
        answer_question(english, 'Why do birds fly?', _, answer(_, I1, D1, _)),
        findall(T, ( member(item(T, [model|_], _), I1), sub_atom(T, 0, 4, _, 'Food') ), Ts1),
        check('the one WordNet holds and the first of the model''s, in their order', Ts1,
              ['Food comes from plants.', 'Food provides energy to living things.']),
        check('the other dropped', D1, [dropped('Food supports growth.', enough)])
    ;   skip('WordNet''s files are not there')
    ).

%% Item 5: no pronoun for a subject with words its antecedent has not.
pronoun_mods :-
    section('a subject with an adjective keeps its words'),
    (   wordnet_here
    ->  answer_set(depth, 1),
        aw_stub('What is rock?', 'The molten rock becomes lava at the surface.'),
        answer_question(english, 'What is rock?', T1, _),
        ( sub_atom(T1, _, _, _, 'The molten rock becomes lava') -> P1 = kept ; P1 = T1 ),
        check('after `Rock is ...'', `The molten rock'' and not `It''', P1, kept)
    ;   skip('WordNet''s files are not there')
    ).

%% ---- 1.234.0: a second hand's sample --------------------------------------

%% A sentence's verdict as the loop checks it (answer:aq_check/4): the
%% functor of the verdict, not_known for the model's alone.
verdict(S, V) :-
    (   catch(answer:aq_read(english, S, C), _, fail),
        catch(answer:aq_check(store_fact, C, S, V0), _, fail)
    ->  V = V0
    ;   V = none
    ).

%% A noun's sense as the loop chooses one for a noun the calls left
%% (tools/answer/support.pl's sp_sense/2).
left(N, S, How, G) :-
    answer:aq_senses(N, Ss),
    findall(definition(N, I, G0), member(sense(I, _, _, _, G0, _), Ss), Defs0),
    answer:aq_rank_defs(Defs0, [], All),
    findall(D, ( member(D, Defs0), D = definition(_, I, _), I =< 3 ), Defs3), answer:aq_rank_defs(Defs3, [], Defs),
    answer:aq_words(S, Ctx),
    format(atom(Q), 'What is ~w?', [N]),
    typology_read(english, S, C),
    (   answer:aq_left_sense(Defs, All, Q, Ctx, s(S, C), How, G) -> true ; How = none, G = '' ).

%% The four false sentences of the model's sample that 1.233.0 held whole,
%% and what mended each.
second_hand :-
    section('a second hand''s sample: four false sentences 1.233.0 held'),
    (   wordnet_here
    ->  maplist(verdict, ['A dog reads a book.', 'A horse builds a nest.', 'A butterfly builds a house.', 'A river wears a coat.'], Vs),
        check('the model''s alone, each', Vs, [not_known, not_known, not_known, not_known]),
        answer:aq_words('A dog has an egg and a man.', Ws1),
        check('a word of three letters is a content word (egg, man, dog); has and and are not', Ws1, [dog, egg, man]),
        answer:aq_neighbours(nest, noun, Nn), answer:aq_neighbours(nest, verb, Nv),
        ( memberchk(necking, Nn) -> P2 = in ; P2 = out ), ( memberchk(nestle, Nv) -> P3 = in ; P3 = out ),
        check('a noun''s neighbours are a noun''s: no `necking'' (the verb nest derives it); the verb''s have `nestle''', P2-P3, out-in),
        ( answer:aq_same(eggs, egg), answer:aq_same(living, lives), \+ answer:aq_same(publication, public) -> P4 = yes ; P4 = no ),
        check('the same word: eggs and egg, living and lives, not publication and public', P4, yes),
        answer:aq_roles(clause(lay, present, pos, np(hen, sg, indef, []), np(egg, pl, indef, [])), Roles),
        check('the parts of speech of a sentence''s words', Roles, roles(lay, [egg, hen])),
        verdict('A whale is a mammal of the sea.', V5),
        check('since 1.235.0 no dolphin''s `warm seas'' holds the sea: a definition''s list of members after its colon is not read', V5, kind([wordnet]))
    ;   skip('WordNet''s files are not there')
    ).

%% Items 1, 2 and 4: more of what WordNet says of two things.
more_support :-
    section('one word after a light verb, a part of a part, the object''s entry, the holder'),
    (   wordnet_here
    ->  maplist(verdict, ['A river carries water.', 'A camera takes a picture.', 'A river carries a creek.', 'A dog has a man.', 'A plant has locomotion.'], Vs1),
        check('a stream of water, photographs; not `larger than a creek'', `domesticated by man'', `lacking the power of locomotion''', Vs1,
              [supported, supported, not_known, not_known, not_known]),
        verdict('A flower has petals.', V2),
        check('a petal, a part of a corolla, of a perianth, of a flower', V2, chain([corolla, perianth, flower])),
        maplist(verdict, ['A horse pulls a cart.', 'A fish pulls a cart.', 'A bird builds a nest.', 'A bird sells a nest.'], Vs3),
        check('horse_cart is `drawn by a horse'' (to pull is to draw); bird''s_nest, and to build is to make; no fish and no selling', Vs3,
              [object(cart), not_known, object(nest), not_known]),
        maplist(verdict, ['A car carries passengers.', 'A hammer hits a nail.'], Vs4),
        check('a passenger rides `in a vehicle (a boat or bus or car ...)''; a nail is `hammered'', and a hammer strikes', Vs4,
              [object(passenger), object(nail)]),
        maplist(verdict, ['A fish swims in water.', 'A boat floats on water.'], Vs5),
        check('swim''s `a big fish was swimming in the tank'' (to swim is to travel through water); float''s `the boat drifted on the lake''', Vs5,
              [example(swim), example(float)]),
        maplist(verdict, ['A shovel digs a hole.', 'A spider spins silk.', 'A spider spins wool.', 'A knife cuts bread.'], Vs6),
        check('to shovel is to dig with a shovel; a spider spins silk, so no core holds wool; a cutting instrument says no object', Vs6,
              [core('A shovel digs.'), supported, not_known, core('A knife cuts.')]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a flower?', 'A flower has petals.'),
        answer_question(english, 'What is a flower?', _, R7),
        answer_say(R7, S7), atomic_list_concat(Ls7, '\n', S7),
        ( member(L7, Ls7), sub_atom(L7, 0, _, _, '  - A flower has') -> true ; L7 = none ),
        check('said', L7, '  - A flower has petals. (the model, as WordNet''s parts say, through corolla, perianth, flower)')
    ;   skip('WordNet''s files are not there')
    ).

%% The noun's own modifiers choose its sense.
noun_before :-
    section('the noun before the noun, its adjective, its material'),
    (   wordnet_here
    ->  left(bat, 'A baseball bat leans against the wall.', H1, G1),
        check('baseball_bat, a kind of the club that hits a ball', H1-G1, joined(baseball)-'a club used for hitting a ball in various games'),
        left(club, 'A golf club leans against the bag.', H2, G2),
        check('golf_club: the sense the entry is a word of, not the club of people it is a kind of', H2-G2,
              joined(golf)-'golf equipment used by a golfer to hit a golf ball'),
        left(key, 'A piano key sticks near the middle.', H3, G3),
        check('a piano''s key: a lever of its keyboard', H3-G3, part(piano)-'a lever that actuates a mechanism when depressed'),
        left(chest, 'A wooden chest holds old letters.', H4, G4),
        check('wooden is `made of wood'': the box, not the body''s chest', H4-G4, made-'box with a lid'),
        left(pitcher, 'A glass pitcher holds lemonade.', H5, _),
        check('glass is a substance: the vessel, not the player', H5, made),
        left(bark, 'A loud bark startles the cat.', H6, G6),
        check('loud is of `sound'': the sound made by a dog', H6-G6, said-'the sound made by a dog'),
        aw_fresh, answer_set(depth, 2), answer_set(terms, 1),
        aw_stub('What is a wall?', 'A baseball bat leans against the wall.'),
        answer_question(english, 'What is a wall?', _, R7),
        answer_say(R7, S7), atomic_list_concat(Ls7, '\n', S7),
        ( member(L7, Ls7), sub_atom(L7, 0, _, _, '  - A bat') -> true ; L7 = none ),
        check('said', L7, '  - A bat is a club used for hitting a ball in various games. (WordNet, the sense of its entry with `baseball'')')
    ;   skip('WordNet''s files are not there')
    ).

%% ---- 1.235.0 ---------------------------------------------------------------

%% Item 2: a plain sentence the reader misses.
plain_reading :-
    section('a plain sentence the reader misses'),
    (   wordnet_here
    ->  ( answer:aq_plain_read(english, 'The sun gives light.', C1) -> true ; C1 = none ),
        check('the sun gives light: a clause, not `the sun gives'' that lights', C1,
              clause(give, present, pos, np(sun, sg, def, []), np(light, sg, mass, []))),
        ( answer:aq_read(english, 'A heart pumps blood.', C2) -> true ; C2 = none ),
        check('a heart pumps blood: the reader read a noun phrase', C2,
              clause(pump, present, pos, np(heart, sg, indef, []), np(blood, sg, mass, []))),
        ( answer:aq_read(english, 'A piano key sticks near the middle.', C3), typology_read(english, 'A piano key sticks near the middle.', C3) -> P3 = same ; P3 = other ),
        check('the reader''s reading stands where its subject is the plain one''s', P3, same),
        ( answer:aq_plain_read(english, 'A vent lets hot gas escape.', _) -> P4 = read ; P4 = none ),
        check('no plain reading of words after the object', P4, none),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is the sun?', 'The sun gives light. The sun warms the air.'),
        answer_question(english, 'What is the sun?', _, answer(_, I5, _, _)),
        findall(T-K, member(item(T, [model|_], K), I5), TKs5),
        check('in the loop: the sun is `the source of light and heat''', TKs5,
              ['The sun gives light.'-supported, 'The sun warms the air.'-model])
    ;   skip('WordNet''s files are not there')
    ).

%% Items 1, 3 and 4 over the third sample.
third_sample :-
    section('the third sample''s sentences and nouns'),
    (   wordnet_here
    ->  maplist(verdict, ['A bird has two wings.', 'A shark has sharp teeth.', 'A wrench turns a bolt.'], Vs1),
        check('a core is the clause with its object''s modifiers off (a number stands where the article does)', Vs1,
              [core('A bird has wings.'), core('A shark has teeth.'), core('A wrench turns.')]),
        maplist(verdict, ['A pine has needles.', 'An ox pulls a cart.', 'A daisy has petals.'], Vs2),
        check('a needle is `the leaf of a conifer''; oxcart is one word; a petal is four steps from a flowering plant', Vs2,
              [object(needle), object(cart), chain([corolla, perianth, flower, angiosperm])]),
        maplist(verdict, ['A rock is hard.', 'A cat is thick.', 'A dog is common.', 'A donkey carries a load.'], Vs3),
        check('an adjective of the definition''s first part, not one after `having'' or in a bracket; a donkey''s second sense is the beast of burden', Vs3,
              [supported, not_known, not_known, supported]),
        left(crab, 'A crab walks sideways.', H4, _),
        left(fan, 'A fan cheers at the game.', H5, _),
        left(battery, 'A battery is a crime.', H6, G6),
        check('a crab that walks is the animal, its first sense; a fan that cheers is a person; a battery that is a crime is the assault',
              [H4, H5, H6-G6], [living, person, kind_of(crime)-'an assault in which the assailant makes physical contact']),
        ( answer:aq_exc(teeth, tooth) -> P7 = yes ; P7 = no ),
        check('teeth is tooth (WordNet''s noun.exc)', P7, yes)
    ;   skip('WordNet''s files are not there')
    ).

%% ---- 1.236.0 ---------------------------------------------------------------

%% The model's second opinion (the stub's round `judge').
second_opinion :-
    section('the second opinion'),
    (   wordnet_here
    ->  answer_set(join, off),
        aw_stub('What is a rooster?', 'A rooster lays eggs. A rooster crows at dawn. A rooster guards a flock.'),
        assertz(reason_live_stub('A rooster crows at dawn.', judge, '1 true\n2 unsure\n3 false')),
        answer_question(english, 'What is a rooster?', _, R1),
        R1 = answer(_, I1, D1, stats(Calls1, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('true: said twice; unsure: as it was; false: gone', TKs1,
              ['A rooster crows at dawn.'-twice, 'A rooster guards a flock.'-model]),
        findall(W, member(dropped('A rooster lays eggs.', W), D1), Ws1),
        check('the denied sentence', Ws1, [denied]),
        findall(T, member(dropped(T, under('A rooster lays eggs.')), D1), Us1),
        ( Us1 = [U1], sub_atom(U1, 0, _, _, 'An egg is') -> P1 = egg ; P1 = Us1 ),
        check('the definition it brought goes with it', P1, egg),
        check('the call is counted', Calls1, 2),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(La, Ls1), sub_atom(La, 0, _, _, '  - A rooster crows') -> true ; La = none ),
        ( member(Lb, Ls1), sub_atom(Lb, 0, _, _, '  - A rooster lays') -> true ; Lb = none ),
        check('said: twice', La, '  - A rooster crows at dawn. (the model, and the model asked again; no tool checks it)'),
        check('said: denied', Lb, '  - A rooster lays eggs. (the model, asked again, says that it is false)'),
        aw_fresh, answer_set(join, off),
        aw_stub('What is a rooster?', 'A rooster lays eggs. A rooster crows at dawn.'),
        answer_question(english, 'What is a rooster?', _, answer(_, I2, _, stats(Calls2, _))),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        check('no reply of the judge: nothing changes', Ks2-Calls2, [model, model]-1),
        aw_fresh, answer_set(join, off), answer_set(second, off),
        aw_stub('What is a rooster?', 'A rooster lays eggs. A rooster crows at dawn.'),
        assertz(reason_live_stub('A rooster crows at dawn.', judge, '1 true\n2 false')),
        answer_question(english, 'What is a rooster?', _, answer(_, I3, _, _)),
        findall(K, member(item(_, [model|_], K), I3), Ks3),
        check('option second off: not asked', Ks3, [model, model]),
        answer_set(second, on),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs.'),
        assertz(reason_live_stub('A whale sings songs.', judge, '1 true\n2 false')),
        answer_question(english, 'What is a whale?', _, answer(_, I4, D4, _)),
        findall(T-K, member(item(T, [model|_], K), I4), TKs4),
        check('since 1.237.0 a sentence WordNet holds is sent too; called true, it keeps its kind', TKs4-D4,
              ['A whale breathes air through a blowhole.'-supported]-[dropped('A whale sings songs.', denied)]),
        ( answer:aq_judge_line(' 12. FALSE', N5, V5) -> true ; N5-V5 = none-none ),
        check('a line of the judge: a number, a word', N5-V5, 12-false)
    ;   skip('WordNet''s files are not there')
    ).

%% The faults the fourth sample found, and the two left at 1.235.0.
fourth_sample :-
    section('the fourth sample''s rooster, the clamp and the rake'),
    (   wordnet_here
    ->  maplist(verdict, ['A rooster lays eggs.', 'A robin lays eggs.', 'A hen lays eggs.'], Vs1),
        check('an egg is laid by FEMALE birds, and a rooster is an adult male chicken', Vs1,
              [not_known, object(egg), supported]),
        ( answer:aq_antonym(female, male) -> P2 = yes ; P2 = no ),
        check('WordNet''s antonym', P2, yes),
        maplist(verdict, ['A clamp holds wood.', 'A rake gathers leaves.'], Vs3),
        check('`holds things'' names no other thing; to rake is to gather with a rake, as in `rake leaves''', Vs3,
              [core('A clamp holds.'), example(rake)])
    ;   skip('WordNet''s files are not there')
    ).

%% ---- 1.237.0 ---------------------------------------------------------------

%% Every sentence but a proved one goes to the second opinion; another
%% model's (REASON_LIVE_JUDGE_MODEL; a stub answers here, so no call is
%% made and the name is never sent).
second_wider :-
    section('the second opinion of a sentence a tool holds, and another model''s'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs. A whale swims in rivers.'),
        assertz(reason_live_stub('A whale sings songs.', judge, '1 false\n2 true\n3 false')),
        answer_question(english, 'What is a whale?', _, R1),
        R1 = answer(_, I1, D1, _),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('a sentence a tool holds, called false: disputed, not dropped', TKs1,
              ['A whale breathes air through a blowhole.'-disputed(supported), 'A whale sings songs.'-twice]),
        check('the model''s alone, called false: dropped', D1, [dropped('A whale swims in rivers.', denied)]),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(La, Ls1), sub_atom(La, 0, _, _, '  - A whale breathes') -> true ; La = none ),
        check('said: the tool''s reading and the model''s',  La,
              '  - A whale breathes air through a blowhole. (the model, as WordNet''s definition says; the model, asked again, says that it is false)'),
        ( answer:aq_judge_who(W1) -> true ; W1 = none ),
        check('no other model is named: the same model''s word', W1, same),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        setenv('REASON_LIVE_JUDGE_MODEL', another),
        aw_stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs. A whale swims in rivers.'),
        assertz(reason_live_stub('A whale sings songs.', judge, '1 false\n2 true\n3 false')),
        answer_question(english, 'What is a whale?', _, R2),
        R2 = answer(_, I2, D2, _),
        answer_say(R2, S2),
        unsetenv('REASON_LIVE_JUDGE_MODEL'),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        check('another model: agreed', TKs2,
              ['A whale breathes air through a blowhole.'-disputed(supported), 'A whale sings songs.'-agreed]),
        check('another model: its denial', D2, [dropped('A whale swims in rivers.', denied(other))]),
        atomic_list_concat(Ls2, '\n', S2),
        findall(L, ( member(L, Ls2), sub_atom(L, 0, _, _, '  - A whale s') ), Lb),
        check('said: another model', Lb,
              ['  - A whale sings songs. (the model, and another model asked; no tool checks it)',
               '  - A whale swims in rivers. (another model, asked, says that it is false)'])
    ;   skip('WordNet''s files are not there')
    ).

%% A noun's sense by the other noun its definition names; `has' and an
%% irregular plural in the plain reading.
named_sense :-
    section('a definition that names the other noun; has and hooves'),
    (   wordnet_here
    ->  left(egg, 'A rooster lays eggs.', H1, G1),
        check('the egg a bird lays, not the male gland that the rooster''s own definition chose', H1-G1,
              named-'animal reproductive body consisting of an ovum or embryo together with nutritive and protective envelopes'),
        left(wing, 'A plane has wings.', H2, _),
        check('a whole in the sentence: the part rule''s ground stands', H2, part(plane)),
        ( answer:aq_read(english, 'A pony has hooves.', C3) -> true ; C3 = none ),
        check('has is have, and hooves is hoof (noun.exc) where the writer says hoofs', C3,
              clause(have, present, pos, np(pony, sg, indef, []), np(hoof, pl, indef, []))),
        maplist(verdict, ['A pony has hooves.', 'A wolf has sharp teeth.'], Vs4),
        check('a hoof is a part of an ungulate; a wolf''s teeth without `sharp''', Vs4,
              [agrees([wordnet]), core('A wolf has teeth.')]),
        ( answer:aq_plain_read(english, 'A centipede has 30 to 382 legs.', C5) -> true ; C5 = none ),
        check('a number in digits is no token: the clause `has to legs'' is not the sentence', C5, none)
    ;   skip('WordNet''s files are not there')
    ).

%% ---- 1.238.0 ---------------------------------------------------------------

%% The reading says the words of the sentence, or the sentence is not read;
%% `the N' that the reply named before is not the round's noun.
own_words :-
    section('the model''s own words'),
    (   wordnet_here
    ->  findall(H, ( member(S-T, ['A loom holds long threads under tension.'-'A loom that holds long threads under tension.',
                                 'The third heart sends blood to the rest of the body.'-'The third heart sends blood to the body''s rest.',
                                 'A snake doesn''t have legs.'-'A snake does not have legs.',
                                 'A pony has hooves.'-'A pony has hoofs.']),
                     answer:aq_faithful(S, T, H) ), Hs1),
        check('a word the sentence has not: other; the writer''s possessive and its long form of a short one: words; a plural of noun.exc: same', Hs1,
              [other, words, words, same]),
        ( answer:aq_read(english, 'A loom holds long threads under tension.', C2) -> true ; C2 = none ),
        check('the plain reading tries the plural of thread too (WordNet has `threads'', clothing)', C2,
              clause(hold, present, pos, np(loom, sg, indef, []), np(thread, pl, indef, [long]), [pp(under, np(tension, sg, mass, []))])),
        ( answer:aq_read(english, 'A sewing machine makes clothes.', C3), C3 =.. [clause, make, _, _, Sb3|_] -> true ; Sb3 = none ),
        check('two nouns that are one entry of WordNet: sewing_machine', Sb3, np(machine, sg, indef, [n(sewing)])),
        ( answer:aq_read(english, 'The front pair of legs carries claws.', C4) -> true ; C4 = none ),
        check('the reader''s `the front THAT pair of legs carries'' is not the sentence; the plain reading with `of'' in the subject is (since 1.244.0)', C4,
              clause(carry, present, pos, of(np(leg, pl, indef, []), np(pair, sg, def, [front])), np(claw, pl, indef, []))),
        ( answer:aq_plain_noun(gas, N5, Nm5) -> true ; N5-Nm5 = none-none ),
        check('gas is gas, not the plural of Ga (SemCor''s tags)', N5-Nm5, gas-sg),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a notary?', 'A notary certifies the identity of a signer. The gluten network traps gas bubbles.'),
        answer_question(english, 'What is a notary?', _, answer(_, I6, D6, _)),
        findall(T, member(item(T, [model|_], _), I6), Ts6),
        check('said in the model''s words, not as `a signer''s identity''', Ts6, ['A notary certifies the identity of a signer.']),
        check('a reading that is not the sentence''s: the sentence is not read', D6, [dropped('The gluten network traps gas bubbles.', unread)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a lichen?', 'A lichen is a living partnership of a fungus and an alga. The fungus provides shelter.'),
        answer_question(english, 'What is a lichen?', _, answer(_, I7, _, _)),
        findall(T, ( member(item(T, [model|_], _), I7), sub_atom(T, 0, _, _, 'A lichen provides') ), Ts7),
        check('`the fungus'' after `a fungus'' is not the lichen (WordNet has a lichen a kind of fungus)', Ts7, []),
        ( answer:aq_said_before(organism, [said([a, lichen, is, a, composite, organism])]) -> P8 = said ; P8 = head ),
        ( answer:aq_said_before(fungus, [said([a, lichen, is, a, partnership, of, a, fungus])]) -> P9 = said ; P9 = head ),
        check('a predicate''s head noun is not `said before'': `the organism'' after it is still the lichen', P8-P9, head-said)
    ;   skip('WordNet''s files are not there')
    ).

%% A question the reader does not read is asked as it stands, where a
%% model can be asked; and a second opinion with no reply is said.
plain_question :-
    section('a question the reader does not read'),
    (   wordnet_here
    ->  answer_set(depth, 1), answer_set(join, off),
        answer_question(english, 'Why is the sky blue?', T0, answer(_, _, D0, stats(C0, _))),
        check('no model: not read, as before', T0-D0-C0, 'I do not know.'-[dropped('Why is the sky blue?', unread)]-0),
        aw_stub('Why is the sky blue', 'The sky looks blue. The air scatters blue light.'),
        answer_question(english, 'Why is the sky blue?', _, answer(_, I1, D1, stats(C1, _))),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('asked as it stands; a sentence of another subject is of the answer (since 1.242.0)', TKs1-C1,
              ['The sky looks blue.'-model, 'The air scatters blue light.'-model]-1),
        check('nothing dropped', D1, []),
        answer:aq_second_placed([], [x-y], P2, D2),
        aw_fresh,
        answer:aq_second_placed([], [x-y], P3, D3),
        check('a second opinion with no reply: said, but not under a test''s stub', [P2-D2, P3-D3],
              [[x-y]-[], [x-y]-[dropped('The second opinion', no_second)]]),
        answer_say(answer(q, [], D3, stats(1, 1)), S4), atomic_list_concat(Ls4, '\n', S4),
        ( member(L4, Ls4), sub_atom(L4, 0, _, _, '  - The second') -> true ; L4 = none ),
        check('said', L4, '  - The second opinion (it was asked and gave no reply: no sentence was judged)')
    ;   skip('WordNet''s files are not there')
    ).

%% A number in digits is read as its words; a number is held only where
%% a definition says it (since 1.239.0).
numbers :-
    section('numbers'),
    (   wordnet_here
    ->  findall(W, ( member(S, ['A piano has 88 keys.', 'A year has 365 days.', 'A chessboard has 204 squares.',
                                'A kilometer has 1000 meters.', 'The war ended in 1945.', '8 legs carry a spider.',
                                'A day has 1,440 minutes.', 'A day has 1440 minutes.']),
                     answer:aq_number_words(S, W) ), Ws1),
        check('digits as number words; one word with hyphens where the reader reads no words (since 1.244.0); a year stays', Ws1,
              ['A piano has eighty-eight keys.', 'A year has three hundred sixty-five days.',
               'A chessboard has two-hundred-four squares.', 'A kilometer has one thousand meters.',
               'The war ended in 1945.', 'Eight legs carry a spider.',
               'A day has one-thousand-four-hundred-forty minutes.', 'A day has one-thousand-four-hundred-forty minutes.']),
        ( answer:aq_read(english, 'A piano has 88 keys.', C2) -> true ; C2 = none ),
        check('read through its number words', C2,
              clause(have, present, pos, np(piano, sg, indef, []), np(key, pl, indef, ['eighty-eight']))),
        ( answer:aq_read(english, 'A centipede has 30 to 382 legs.', C3) -> true ; C3 = none ),
        check('a number as a noun''s head (it has thirty, to legs) is no reading', C3, none),
        findall(V, ( member(S, ['A deck has 52 cards.', 'A deck has 53 cards.', 'A spider has eight legs.',
                                'A spider has 6 legs.', 'A spider has eight fangs.', 'A year has 365 days.',
                                'A year has 364 days.', 'A cube has six faces.', 'A bird has two wings.',
                                'A shark has zero bones.']),
                     verdict(S, V) ), Vs4),
        check('a number is held where a definition says it (a pack of 52 playing cards, eight legs, 365 days, six equal squares as faces); any other by its core, or denied where the unit''s definition says another number (since 1.245.0: 364 days); zero by nothing', Vs4,
              [agrees([wordnet]), core('A deck has cards.'), supported,
               core('A spider has legs.'), core('A spider has fangs.'), supported,
               disagrees([units]), supported, core('A bird has wings.'),
               not_known]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('How many keys does a piano have?', 'A piano has 88 keys. A piano has 52 white keys and 36 black keys.'),
        answer_question(english, 'How many keys does a piano have?', _, answer(_, I5, _, _)),
        findall(T-K, member(item(T, [model|_], K), I5), TKs5),
        check('said with the model''s digits; the tools hold the core, the number is the model''s', TKs5,
              ['A piano has 88 keys.'-core('A piano has keys.'), 'A piano has 52 white keys and 36 black keys.'-model])
    ;   skip('WordNet''s files are not there')
    ).

%% Two verbs of one subject are two sentences; a changed subject keeps
%% the model's other words; the plain reading stands where the reader's
%% is not the sentence (since 1.239.0).
two_verbs :-
    section('two verbs of one subject, and the model''s words'),
    (   wordnet_here
    ->  aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a glacier?', 'A glacier is a mass of ice. A glacier carves and shapes the land.'),
        answer_question(english, 'What is a glacier?', _, answer(_, I1, D1, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        check('each verb a sentence of its own, the subject said again; the object is both verbs'' (carve takes one in every frame)', Ts1-D1,
              ['A glacier is a mass of ice.', 'A glacier carves the land.', 'A glacier shapes the land.']-[]),
        findall(V0, ( member(V0, [carve, shape, vibrate, contract, swim]), answer:aq_transitive_only(V0) ), TVs),
        check('the verbs whose every frame of WordNet takes an object', TVs, [carve, shape]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a reed?', 'A reed is a thin strip of cane. The reeds vibrate and produce sound.'),
        answer_question(english, 'What is a reed?', _, answer(_, I1b, _, _)),
        findall(T, ( member(item(T, [model|_], _), I1b), sub_atom(T, 0, _, _, 'The reeds') ), Ts1b),
        check('a verb with a frame of no object keeps none', Ts1b, ['The reeds vibrate.', 'The reeds produce sound.']),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a seed?', 'A seed is a small plant part. A seed contains a tiny plant and stored food.'),
        answer_question(english, 'What is a seed?', _, answer(_, I1c, D1c, _)),
        findall(T, member(item(T, [model|_], _), I1c), Ts1c),
        check('a second part in another tense is no part (not `A seed stored food.''): the plain reading, a participle before a noun', Ts1c-D1c,
              ['A seed is a small plant part.', 'A seed contains a tiny plant and stored food.']-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a wing?', 'A wing is a limb. A wing deflects air downward and produces lift.'),
        answer_question(english, 'What is a wing?', _, answer(_, I1d, D1d, _)),
        findall(T, member(item(T, [model|_], _), I1d), Ts1d),
        check('a second part whose subject is a verb''s -s form (not `Produces lift.''): the words split at `and''', Ts1d-D1d,
              ['A wing is a limb.', 'A wing deflects air downward.', 'A wing produces lift.']-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, on),
        aw_stub('What is a glacier?', 'A glacier is a mass of ice. A glacier carves and shapes the land.'),
        answer_question(english, 'What is a glacier?', A2, _),
        check('the paragraph joins the two parts again, and not the first of them with the sentence before', A2,
              'A glacier is a slowly moving mass of ice. It is a mass of ice. It carves and shapes the land.'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is an astrolabe?', 'An astrolabe is an instrument. The instrument shows the positions of stars on a flat plate.'),
        answer_question(english, 'What is an astrolabe?', _, answer(_, I3, _, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        check('the subject changed, the model''s other words kept (not `stars'' positions'')', Ts3,
              ['An astrolabe is an instrument.', 'An astrolabe shows the positions of stars on a flat plate.']),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a narwhal?', 'A narwhal is a toothed whale. A narwhal lives in cold Arctic waters.'),
        answer_question(english, 'What is a narwhal?', _, answer(_, I4, D4, _)),
        findall(T, member(item(T, [model|_], _), I4), Ts4),
        check('the plain reading where the reader''s is not the sentence; the capital kept', Ts4-D4,
              ['A narwhal is a toothed whale.', 'A narwhal lives in cold Arctic waters.']-[]),
        ( answer:aq_join_words('A liver filters the blood from the rest of the body.', 'A liver makes bile.', 'A liver', J5) -> true ; J5 = none ),
        check('two sentences joined in their own words', J5, 'A liver filters the blood from the rest of the body and makes bile.'),
        ( answer:aq_read(english, 'A cow eats grass and hay.', C6) -> true ; C6 = none ),
        check('the plain reading takes two objects joined', C6,
              clause(eat, present, pos, np(cow, sg, indef, []), and([np(grass, sg, mass, []), np(hay, sg, mass, [])])))
    ;   skip('WordNet''s files are not there')
    ).

%% A sentence the reader cannot read is kept where the second opinion
%% says true (since 1.240.0).
not_read_second :-
    section('a sentence the reader cannot read, under the second opinion'),
    (   wordnet_here
    ->  One = 'The number one counts the handles on one trowel.',
        Reply = 'The number one counts the handles on one trowel. The number two counts the edges on one trowel. Calculators are wonderful, are they not?',
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 false\n2 true\n3 false')),
        answer_question(english, 'What is a trowel?', _, R1), R1 = answer(_, I1, D1, _),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1), msort(D1, Ds1),
        check('true: kept, not read; false: dropped', TKs1-Ds1,
              [One-unread(twice)]
              -[dropped('Calculators are wonderful, are they not?', unread), dropped('The number two counts the edges on one trowel.', unread)]),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(L1, Ls1), sub_atom(L1, 0, _, _, '  - The number one') -> true ; L1 = none ),
        check('said', L1, '  - The number one counts the handles on one trowel. (the model, and the model asked again; the reader cannot read it, and no tool checks it)'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 true\n2 true\n3 true')),
        answer_question(english, 'What is a trowel?', _, answer(_, I1b, _, _)),
        findall(T, member(item(T, [model|_], _), I1b), Ts1b),
        check('the question''s own round asks of a sentence with no word of the topic too (since 1.242.0)', Ts1b,
              [One, 'The number two counts the edges on one trowel.',
               'Calculators are wonderful, are they not?']),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, drop),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 true\n2 true\n3 true')),
        answer_question(english, 'What is a trowel?', _, answer(_, I1c, D1c, _)),
        findall(T, member(item(T, [model|_], _), I1c), Ts1c),
        check('stray drop: no word of the topic, never asked', Ts1c-D1c,
              [One, 'The number two counts the edges on one trowel.']
              -[dropped('Calculators are wonderful, are they not?', unread)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, keep),
        aw_stub('What is a trowel?', Reply),
        answer_question(english, 'What is a trowel?', _, answer(_, I2, D2, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2), msort(D2, Ds2),
        check('no line of the second opinion: dropped, as before', Ts2-Ds2,
              []-[dropped('Calculators are wonderful, are they not?', unread), dropped(One, unread),
                  dropped('The number two counts the edges on one trowel.', unread)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 true\n2 true\n3 true')),
        answer_question(english, 'What is a trowel?', _, answer(_, I3, _, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        check('second off: no second opinion, dropped', Ts3, []),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, on), answer_set(unread, drop),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 true\n2 true\n3 true')),
        answer_question(english, 'What is a trowel?', _, answer(_, I4, _, _)),
        findall(T, member(item(T, [model|_], _), I4), Ts4),
        check('unread drop: dropped unasked', Ts4, []),
        answer_set(unread, second),
        setenv('REASON_LIVE_JUDGE_MODEL', another),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a trowel?', Reply),
        assertz(reason_live_stub(One, judge, '1 true\n2 true\n3 false')),
        answer_question(english, 'What is a trowel?', _, answer(_, I5, _, _)),
        unsetenv('REASON_LIVE_JUDGE_MODEL'),
        findall(K, member(item(_, [model|_], K), I5), Ks5),
        check('another model''s second opinion', Ks5, [unread(agreed), unread(agreed)])
    ;   skip('WordNet''s files are not there')
    ).

%% Words that no table has, the first sentence of an answer, and the
%% words split at `and' (since 1.241.0).
new_words :-
    section('words that no table has'),
    (   wordnet_here
    ->  aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a quokka?', 'A quokka is a small marsupial. Quokkas live in Australia. The quokka has a short tail.'),
        answer_question(english, 'What is a quokka?', _, answer(_, I1, D1, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('a question about a word of no table: asked, and each sentence read', TKs1-D1,
              ['A quokka is a small marsupial.'-model, 'Quokkas live in Australia.'-model, 'The quokka has a short tail.'-model]-[]),
        findall(N, answer:'$aq_row'(_, N, _), Rows1),
        ( catch(typology_read(english, 'A quokka is a small marsupial.', _), _, fail) -> Read1 = read ; Read1 = not_read ),
        check('the rows are taken back at the question''s end', Rows1-Read1, []-not_read),
        findall(S-NPs, ( member(S, ['What are quokkas?', 'Why do volcanoes erupt?', 'A millipede eats dead leaves.',
                                    'A cooper is a craftsperson.', 'A zither is a stringed musical instrument.',
                                    'A delta is a low flat landform at the mouth of a river.',
                                    'A spider pulls silk from spinnerets on the abdomen.',
                                    'A stalactite is a mineral formation hanging from a cave ceiling.']),
                         ( sub_atom(S, _, 1, 0, '?') -> W = question ; W = reply ),
                         answer:aq_tokens(S, Toks),
                         findall(N-P, answer:aq_new_word(english, W, Toks, N, P), NPs) ), Taught),
        check('the rows: a plural in the question, WordNet''s noun, a noun''s place, an adjective in -ed, and no verb''s form', Taught,
              ['What are quokkas?'-[quokka-quokkas], 'Why do volcanoes erupt?'-[volcano-volcanoes],
               'A millipede eats dead leaves.'-[millipede-millipedes],
               'A cooper is a craftsperson.'-[craftsperson-craftspersons],
               'A zither is a stringed musical instrument.'-[stringed-adjective],
               'A delta is a low flat landform at the mouth of a river.'-[landform-landforms],
               'A spider pulls silk from spinnerets on the abdomen.'-[spinneret-spinnerets],
               'A stalactite is a mineral formation hanging from a cave ceiling.'-[]]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('What is a zither?', 'A zither is a stringed musical instrument. A zither is a mineral formation hanging from a cave ceiling.'),
        answer_question(english, 'What is a zither?', _, answer(_, I2, D2, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2),
        check('read with an adjective''s row; a verb''s form in -ing is no noun (its sentence is read by its head since 1.242.0)', Ts2-D2,
              ['A zither is a stringed musical instrument.', 'A zither is a mineral formation hanging from a cave ceiling.']-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(heads, off), answer_set(second, off),
        aw_stub('What is a zither?', 'A zither is a stringed musical instrument. A zither is a mineral formation hanging from a cave ceiling.'),
        answer_question(english, 'What is a zither?', _, answer(_, I2b, D2b, _)),
        findall(T, member(item(T, [model|_], _), I2b), Ts2b),
        check('heads off: not read, as before', Ts2b-D2b,
              ['A zither is a stringed musical instrument.']
              -[dropped('A zither is a mineral formation hanging from a cave ceiling.', unread)]),
        answer_set(heads, on), answer_set(second, on),
        aw_fresh, answer_set(depth, 1), answer_set(join, off),
        aw_stub('Why do volcanoes erupt?', 'The magma rises under a volcano. The magma carries hot gas. A volcano releases the gas.'),
        answer_question(english, 'Why do volcanoes erupt?', _, answer(_, I3, D3, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        check('a plural the reader''s row has not; the first sentence''s subject is on the topic', Ts3-D3,
              ['The magma rises under a volcano.', 'The magma carries hot gas.', 'A volcano releases the gas.']-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, drop),
        aw_stub('What is a volcano?', 'The magma carries hot gas. A volcano releases the gas.'),
        answer_question(english, 'What is a volcano?', _, answer(_, I4, D4, _)),
        findall(T, member(item(T, [model|_], _), I4), Ts4),
        check('a definition''s first sentence about another thing is another subject, as before', Ts4-D4,
              ['A volcano releases the gas.']-[dropped('The magma carries hot gas.', off_topic)]),
        ( answer:aq_read(english, 'A ukulele has four strings.', C5) -> true ; C5 = none ),
        check('`a'' before uk-', C5, clause(have, present, pos, np(ukulele, sg, indef, []), np(string, pl, four, [])))
    ;   skip('WordNet''s files are not there')
    ).

%% The topic by a definite noun phrase that the reply named before; a
%% number in a definition's other words, and the knowledge base's
%% (since 1.240.0).
named_before :-
    section('named before, and a number in other words'),
    (   wordnet_here
    ->  aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, drop),
        aw_stub('What is a geode?', 'A geode contains a cavity lined with crystals. A hard outer shell surrounds the cavity. A bank lends money.'),
        answer_question(english, 'What is a geode?', _, answer(_, I1, D1, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        check('`the cavity'' is the geode''s: on the topic; a bank is another subject', Ts1-D1,
              ['A geode contains a cavity lined with crystals.', 'A hard outer shell surrounds the cavity.']
              -[dropped('A bank lends money.', off_topic)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, drop),
        aw_stub('Why is the grass green', 'The grass contains a pigment called chlorophyll. The chlorophyll reflects green light.'),
        answer_question(english, 'Why is the grass green?', _, answer(_, I2, D2, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2),
        check('named in a sentence read by its head (its claim has no chlorophyll)', Ts2-D2,
              ['The grass contains a pigment called chlorophyll.', 'The chlorophyll reflects green light.']-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(stray, drop), answer_set(heads, off), answer_set(second, off),
        aw_stub('Why is the grass green', 'The grass contains a pigment called chlorophyll. The chlorophyll reflects green light.'),
        answer_question(english, 'Why is the grass green?', _, answer(_, I2b, D2b, _)),
        findall(T, member(item(T, [model|_], _), I2b), Ts2b),
        check('named in a sentence the reader did not read (heads off)', Ts2b-D2b,
              ['The chlorophyll reflects green light.']-[dropped('The grass contains a pigment called chlorophyll.', unread)]),
        answer_set(heads, on), answer_set(second, on),
        maplist(verdict, ['A unicycle has one wheel.', 'A unicycle has 2 wheels.', 'A lizard has four legs.', 'A lizard has six legs.'], Vs3),
        check('a single wheel is one wheel, two pairs of legs are four legs', Vs3,
              [agrees([wordnet]), core('A unicycle has wheels.'), supported, core('A lizard has legs.')]),
        aw_fresh, expand_text(english, 'A robot has seven arms.', _),
        maplist(verdict, ['A robot has seven arms.', 'A robot has eight arms.'], Vs4),
        check('the knowledge base holds a number as it was told', Vs4, [agrees([kb]), core('A robot has arms.')])
    ;   skip('WordNet''s files are not there')
    ).

%% A sentence read by its head, and a reading that takes the verb for a
%% noun (since 1.242.0).
heads :-
    section('a sentence read by its head'),
    (   wordnet_here
    ->  findall(S-Hs, ( member(S, ['A pangolin rolls into a ball when threatened.',
                                   'A spider uses legs to catch prey.',
                                   'The ocean absorbs red light more strongly than blue light.',
                                   'A stalactite is a mineral formation hanging from a cave ceiling.',
                                   'A wheelwright is a craftsperson who builds wooden wheels.',
                                   'A tuba has three to six valves.',
                                   'An enzyme called luciferase speeds the reaction.',
                                   'A tendon helps move a joint.',
                                   'The planet Mars has two moons.',
                                   'A bat does not fly when cold.',
                                   'A deck has thirteen cards in each suit.',
                                   'The cheetah is the fastest animal on land.',
                                   'Heat causes ice to melt.',
                                   'The episodes focus on a topic or tell a story.']),
                        ( answer:aq_heads(S, Hs0) -> findall(H, member(h(H, _, _, _), Hs0), Hs) ; Hs = none ) ), SHs),
        check('the heads: a tail cut, words out, words in; none where a cut can change what the sentence says', SHs,
              ['A pangolin rolls into a ball when threatened.'-['A pangolin rolls into a ball.', 'A pangolin rolls.'],
               'A spider uses legs to catch prey.'-['A spider uses legs.'],
               'The ocean absorbs red light more strongly than blue light.'-['The ocean absorbs red light.'],
               'A stalactite is a mineral formation hanging from a cave ceiling.'
                   -['A stalactite is a mineral formation hanging.', 'A stalactite is a mineral formation.'],
               'A wheelwright is a craftsperson who builds wooden wheels.'-['A wheelwright is a craftsperson.'],
               'A tuba has three to six valves.'-['A tuba has valves.'],
               'An enzyme called luciferase speeds the reaction.'-['An enzyme speeds the reaction.'],
               'A tendon helps move a joint.'-['A tendon helps to move a joint.'],
               'The planet Mars has two moons.'-['Mars has two moons.'],
               'A bat does not fly when cold.'-none,
               'A deck has thirteen cards in each suit.'-[],
               'The cheetah is the fastest animal on land.'-[],
               'Heat causes ice to melt.'-[],
               'The episodes focus on a topic or tell a story.'-[]]),
        ( answer:aq_head_read(english, 'A lentil is rich in protein.', H1, _, _, _, _, _) -> true ; H1 = none ),
        check('no head `X is ADJECTIVE'' before a preposition', H1, none),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a pangolin?', 'A pangolin is a mammal. A pangolin rolls into a ball when threatened. The animal uses claws to dig for ants.'),
        answer_question(english, 'What is a pangolin?', T2, answer(_, I2, D2, _)),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        check('the model''s whole sentence is kept; the head no check holds leaves it the model''s', TKs2-D2,
              ['A pangolin is a mammal.'-checked, 'A pangolin rolls into a ball when threatened.'-model,
               'A pangolin uses claws to dig for ants.'-model]-[]),
        ( sub_atom(T2, _, _, 0, 'It is a mammal. It rolls into a ball when threatened. It uses claws to dig for ants.') -> Said2 = yes ; Said2 = T2 ),
        check('said with its cut words, the subject said again as a pronoun', Said2, yes),
        ( answer:'$aq_claim'('A pangolin rolls into a ball when threatened.', C2) -> true ; C2 = none ),
        check('its claim is the head''s', C2,
              clause(roll, present, pos, np(pangolin, sg, indef, []), none, [pp(into, np(ball, sg, indef, []))])),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a tuba?', 'A tuba is a brass instrument. A tuba has three to six valves.'),
        answer_question(english, 'What is a tuba?', _, R3), R3 = answer(_, I3, _, _),
        findall(T-S-K, member(item(T, [model|S], K), I3), TKs3),
        check('a head that a check holds: the kind says the part', TKs3,
              ['A tuba is a brass instrument.'-[wordnet]-checked,
               'A tuba has three to six valves.'-[wordnet]-head(checked, 'A tuba has valves.')]),
        answer_say(R3, S3), atomic_list_concat(Ls3, '\n', S3),
        ( member(L3, Ls3), sub_atom(L3, 0, _, _, '  - A tuba has three') -> true ; L3 = none ),
        check('said', L3, '  - A tuba has three to six valves. (the model, checked by WordNet, for its part `A tuba has valves.'' only; no tool checks the rest)'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a calculator?', 'A calculator is a machine. A calculator is a toy hanging from a cave ceiling.'),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, answer(_, _, D4, _)),
        check('a head that a check denies drops the sentence', D4,
              [dropped('A calculator is a toy hanging from a cave ceiling.', disagrees([kb]))]),
        aw_fresh, answer_set(depth, 1), answer_set(second, off),
        aw_stub('What is a pangolin?', 'A pangolin eats ants. A pangolin rolls into a ball when threatened.'),
        answer_question(english, 'What is a pangolin?', T5, _),
        ( sub_atom(T5, _, _, 0, 'It eats ants. It rolls into a ball when threatened.') -> Join5 = apart ; Join5 = T5 ),
        check('a sentence read by its head joins with no other (the join would lose its cut words)', Join5, apart),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, on),
        aw_stub('What is a pangolin?', 'A pangolin rolls into a ball when threatened. A pangolin sleeps in a burrow when tired.'),
        assertz(reason_live_stub('A pangolin rolls into a ball when threatened.', judge, '1 true\n2 false')),
        answer_question(english, 'What is a pangolin?', _, answer(_, I6, D6, _)),
        findall(T-K, member(item(T, [model|_], K), I6), TKs6),
        check('the second opinion judges the whole sentence', TKs6-D6,
              ['A pangolin rolls into a ball when threatened.'-twice]
              -[dropped('A pangolin sleeps in a burrow when tired.', denied)]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a carburetor?', 'A carburetor is a mechanical device. The device mixes fuel with air for an engine.'),
        answer_question(english, 'What is a carburetor?', _, answer(_, I7, _, _)),
        findall(T-K, member(item(T, [model|_], K), I7), TKs7),
        check('`the device mixes'' is no noun phrase: read by its head, the device is the carburetor', TKs7,
              ['A carburetor is a mechanical device.'-checked,
               'A carburetor mixes fuel with air for an engine.'-head(supported, 'A carburetor mixes fuel with air.')]),
        ( catch(typology_read(english, 'The two hard wing covers protect the body.', C8), _, fail), answer:aq_misread(C8, 'The two hard wing covers protect the body.')
        ->  Mis8 = misread ; Mis8 = read ),
        check('`the wing covers protect'' has one reading', Mis8, read),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('How many moons does Mars have', 'The planet Mars has two moons. The moon Phobos orbits Mars.'),
        answer_question(english, 'How many moons does Mars have?', _, answer(_, I9, _, _)),
        findall(T, member(item(T, [model|_], _), I9), Ts9),
        ( answer:'$aq_claim'('The moon Phobos orbits Mars.', C9) -> true ; C9 = none ),
        check('a noun before a name: the name alone is read, and the row of the name is taken back', Ts9-C9,
              ['The planet Mars has two moons.', 'The moon Phobos orbits Mars.']
              -clause(orbit, present, pos, name('Phobos'), name('Mars'))),
        ( catch(typology:ty_name(english, _, 'Phobos', _, _), _, fail) -> Row9 = left ; Row9 = none ),
        check('no row left', Row9, none)
    ;   skip('WordNet''s files are not there')
    ).

%% A sentence about another subject in the question's own round (since
%% 1.242.0).
stray :-
    section('another subject in the question''s own round'),
    (   wordnet_here
    ->  aw_fresh, answer_set(depth, 2), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a smartphone?', 'A smartphone is a portable telephone. A touchscreen displays information.'),
        aw_stub('What is a touchscreen?', 'A touchscreen is a display of glass.'),
        aw_stub('What is a telephone?', 'A telephone is a device.'),
        answer_question(english, 'What is a smartphone?', _, answer(_, I1, D1, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        ( memberchk('A touchscreen displays information.', Ts1) -> Kept1 = kept ; Kept1 = Ts1 ),
        ( memberchk('A touchscreen is a display of glass.', Ts1) -> Round1 = asked ; Round1 = not_asked ),
        check('kept as any other sentence, and nothing dropped as another subject', Kept1-D1, kept-[]),
        check('it brings no noun to a next round', Round1, not_asked),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off), answer_set(stray, drop),
        aw_stub('What is a smartphone?', 'A smartphone is a portable telephone. A touchscreen displays information.'),
        answer_question(english, 'What is a smartphone?', _, answer(_, _, D2, _)),
        check('stray drop: dropped, as through 1.241.0', D2, [dropped('A touchscreen displays information.', off_topic)]),
        aw_fresh, answer_set(depth, 2), answer_set(terms, 1), answer_set(join, off), answer_set(second, off), answer_set(stray, keep),
        aw_stub('What is a calculator?', 'A calculator is a machine.'),
        aw_stub('What is a machine?', 'A machine is a device. A bank lends money.'),
        answer_question(english, 'What is a calculator?', _, answer(_, _, D3, _)),
        check('a noun''s round drops another subject, as before', D3, [dropped('A bank lends money.', off_topic)])
    ;   skip('WordNet''s files are not there')
    ).

%% Two verbs that `or' joins: one sentence, held where a check holds one
%% of its parts (since 1.243.0).
or_parts :-
    section('two parts that `or'' joins'),
    (   wordnet_here
    ->  Whisk = 'A whisk mixes ingredients or beats air into food.',
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a whisk?', Whisk),
        answer_question(english, 'What is a whisk?', T1, R1), R1 = answer(_, I1, D1, _),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        check('a check holds one part: the sentence is held, in the model''s own words', TKs1-D1,
              [Whisk-either(supported, 'A whisk mixes ingredients.')]-[]),
        ( sub_atom(T1, _, _, 0, 'It mixes ingredients or beats air into food.') -> Said1 = yes ; Said1 = T1 ),
        check('said whole', Said1, yes),
        answer_say(R1, S1), atomic_list_concat(Ls1, '\n', S1),
        ( member(L1, Ls1), sub_atom(L1, 0, _, _, '  - A whisk mixes') -> true ; L1 = none ),
        check('its source names the part', L1,
              '  - A whisk mixes ingredients or beats air into food. (the model, as WordNet''s definition says, by its part `A whisk mixes ingredients.'', one of two that `or'' joins)'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a whisk?', Whisk),
        answer_question(english, 'A whisk does not mix ingredients. What is a whisk?', _, answer(_, I2, D2, _)),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        check('a part the knowledge base denies: the other part holds the sentence', TKs2-D2,
              [Whisk-either(supported, 'A whisk beats air into food.')]-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a whisk?', Whisk),
        answer_question(english, 'A whisk does not mix ingredients. A whisk does not beat air into food. What is a whisk?', _,
                        answer(_, I3, D3, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        check('every part denied: dropped', Ts3-D3, []-[dropped(Whisk, disagrees([kb]))]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a trowel?', 'A trowel is a tool. The tool spreads mortar or digs small holes.'),
        answer_question(english, 'What is a trowel?', _, answer(_, I4, D4, _)),
        findall(T-K, member(item(T, [model|_], K), I4), TKs4),
        check('no check holds a part: the model''s alone; the subject the loop names, the rest the model''s words', TKs4-D4,
              ['A trowel is a tool.'-checked, 'A trowel spreads mortar or digs small holes.'-model]-[]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a podcast?', 'A podcast is a series of episodes. The episodes focus on a topic or tell a story.'),
        answer_question(english, 'What is a podcast?', _, answer(_, I5, _, _)),
        findall(T, member(item(T, [model|_], _), I5), Ts5),
        ( memberchk('The episodes focus on a topic or tell a story.', Ts5) -> Kept5 = kept ; Kept5 = Ts5 ),
        check('a plural subject and two base verbs', Kept5, kept),
        ( answer:aq_read(english, Whisk, C6) -> true ; C6 = none ),
        check('the second verb is no plural noun of a list', C6, none),
        ( answer:aq_read_either(english, Whisk, TCs7) -> findall(T, member(T-_, TCs7), Ts7) ; Ts7 = none ),
        check('the measure''s two parts', Ts7, ['A whisk mixes ingredients.', 'A whisk beats air into food.']),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a handle?', 'A handle holds the blade and guides the cut.'),
        answer_question(english, 'What is a handle?', _, answer(_, I8, _, _)),
        findall(T, member(item(T, [model|_], _), I8), Ts8),
        check('with `and'' the two parts are two sentences', Ts8, ['A handle holds the blade.', 'A handle guides the cut.']),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('What is a cat?', 'A cat eats mice or birds.'),
        answer_question(english, 'What is a cat?', _, answer(_, I9, _, _)),
        findall(T-K, member(item(T, [model|_], K), I9), TKs9),
        check('two nouns that `or'' joins are one claim, as before', TKs9, ['A cat eats mice or birds.'-model])
    ;   skip('WordNet''s files are not there')
    ).

%% A list with no comma, more words with a row, a noun before a noun in
%% the plain reading, and the new cuts (since 1.243.0).
more_rows :-
    section('a list with no comma, and more words with a row'),
    (   wordnet_here
    ->  aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        Tam = 'A tamarin eats insects fruit and tree sap.',
        aw_stub('What is a tamarin?', Tam),
        answer_question(english, 'What is a tamarin?', _, answer(_, I1, _, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        ( answer:'$aq_claim'(Tam, C1) -> true ; C1 = none ),
        check('a list with no comma: read as with its comma, said in the model''s words', TKs1-C1,
              [Tam-model]-clause(eat, present, pos, np(tamarin, sg, indef, []),
                                 and([np(insect, pl, indef, []), np(fruit, sg, mass, []), np(sap, sg, mass, [n(tree)])]))),
        findall(S-Hs, ( member(S, ['The tundra supports mosses lichens and low shrubs.',
                                   'The plant gives animals food and shelter.',
                                   'A periscope lets a viewer see objects above or around a barrier.',
                                   'A bird flies in the sky or walks on the ground.',
                                   'The moving air makes the starlight flicker and change brightness.',
                                   'A bat uses the returning echoes to locate and catch prey.']),
                        ( answer:aq_heads(S, Hs0) -> findall(H, member(h(H, _, _, _), Hs0), Hs) ; Hs = none ) ), SHs),
        check('the new heads: a comma in a list, a cut before `and'' and a verb, a cut with `or'' before a preposition', SHs,
              ['The tundra supports mosses lichens and low shrubs.'-['The tundra supports mosses, lichens and low shrubs.'],
               'The plant gives animals food and shelter.'-[],
               'A periscope lets a viewer see objects above or around a barrier.'-['A periscope lets a viewer see objects.'],
               'A bird flies in the sky or walks on the ground.'-['A bird flies in the sky or walks.'],
               'The moving air makes the starlight flicker and change brightness.'-['The moving air makes the starlight flicker.'],
               'A bat uses the returning echoes to locate and catch prey.'-['A bat uses the returning echoes.']]),
        findall(S-Rows, ( member(Q-S, ['What is an owl?'-'The owl hunts nocturnal prey.',
                                       'What is a narwhal?'-'The narwhal eats fish and squid.',
                                       'What is a whisk?'-'A whisk mixes ingredients.',
                                       'What is a deck?'-'A tarot deck contains major arcana cards.',
                                       'What is a bouzouki?'-'A trichordo bouzouki has six strings.',
                                       'What is an earwig?'-'The hindwings are membranous.',
                                       'What is a wave?'-'A blue light wave has a shorter wavelength.']),
                          answer:aq_teach(english, question, Q), answer:aq_teach(english, reply, S),
                          findall(N-P, answer:'$aq_row'(_, N, P), Rows0), msort(Rows0, Rows),
                          answer:aq_untaught(english) ), SRs),
        check('the rows: a bare animal noun, a verb''s word after `a'', a plural of noun.exc before a noun, a word no table has before a noun and after `the''; no row for a comparative', SRs,
              ['The owl hunts nocturnal prey.'-[prey-bare],
               'The narwhal eats fish and squid.'-[squid-bare],
               'A whisk mixes ingredients.'-[whisk-whisks],
               'A tarot deck contains major arcana cards.'-[arcana-arcanas, arcanum-arcana],
               'A trichordo bouzouki has six strings.'-[bouzouki-bouzoukis, trichordo-trichordos],
               'The hindwings are membranous.'-[hindwing-hindwings],
               'A blue light wave has a shorter wavelength.'-[]]),
        findall(S-C, ( member(S, ['The owl hunts nocturnal prey.', 'A spider uses legs to catch prey.',
                                  'The layer weakens the leaf stalk.', 'A major arcana group has 22 cards.']),
                       ( answer:aq_read(english, S, C0) -> C = C0 ; C = none ) ), SCs),
        check('read with the rows; a noun before a noun in the plain reading', SCs,
              ['The owl hunts nocturnal prey.'-clause(hunt, present, pos, np(owl, sg, def, []), np(prey, sg, mass, [nocturnal])),
               'A spider uses legs to catch prey.'
                   -clause(use, present, pos, np(spider, sg, indef, []), np(leg, pl, indef, []), [inf(catch, np(prey, sg, mass, []))]),
               'The layer weakens the leaf stalk.'-clause(weaken, present, pos, np(layer, sg, def, []), np(stalk, sg, def, [n(leaf)])),
               'A major arcana group has 22 cards.'
                   -clause(have, present, pos, np(group, sg, indef, [major, n(arcana)]), np(card, pl, indef, ['twenty-two']))]),
        ( answer:aq_read(english, 'The closed vocal cords produce the hic sound.', C4) -> true ; C4 = none ),
        check('the noun after a new noun is no adverb: such a reading is none; the plain reading with a plural subject stands (since 1.244.0)', C4,
              clause(produce, present, pos, np(cord, pl, def, [closed, vocal]), np(sound, sg, def, [n(hic)]))),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        Bel = 'A bellows supplies air to a fire or a musical instrument.',
        aw_stub('What is a bellows?', Bel),
        answer_question(english, 'What is a bellows?', _, answer(_, I5, D5, _)),
        findall(T-K, member(item(T, [model|_], K), I5), TKs5),
        check('a statement the reader took for a phrase is read by its head', TKs5-D5, [Bel-model]-[]),
        ( answer:'$aq_claim'(Bel, C5) -> true ; C5 = none ),
        check('its claim', C5, clause(supply, present, pos, np(bellows, sg, indef, []), np(air, sg, mass, [])))
    ;   skip('WordNet''s files are not there')
    ).

%% Numbers the reader reads in no words, a plural subject, `of' in a
%% subject, an object of two nouns that `or' joins, and a determiner
%% that counts (since 1.244.0).
more_numbers :-
    section('numbers of one word, and more plain readings'),
    (   wordnet_here
    ->  findall(S-C, ( member(S, ['A chessboard contains 204 squares of all sizes.', 'A mackerel has ten finlets.',
                                  'A ladle scoops soup or stew from a pot.', 'A few starfish have more arms.',
                                  'A trowel has 204 uses.']),
                       ( answer:aq_read(english, S, C0) -> C = C0 ; C = none ) ), SCs),
        check('read: a number of one word, a new plural after a number, two objects that `or'' joins, a plural the same as its singular', SCs,
              ['A chessboard contains 204 squares of all sizes.'
                   -clause(contain, present, pos, np(chessboard, sg, indef, []),
                           of(np(size, pl, all, []), np(square, pl, indef, ['two-hundred-four']))),
               'A mackerel has ten finlets.'-clause(have, present, pos, np(mackerel, sg, indef, []), np(finlet, pl, ten, [])),
               'A ladle scoops soup or stew from a pot.'
                   -clause(scoop, present, pos, np(ladle, sg, indef, []), or([np(soup, sg, mass, []), np(stew, sg, mass, [])]),
                           [pp(from, np(pot, sg, indef, []))]),
               'A few starfish have more arms.'-clause(have, present, pos, np(starfish, pl, a_few, []), np(arm, pl, more, [])),
               'A trowel has 204 uses.'-clause(have, present, pos, np(trowel, sg, indef, []), np(use, pl, indef, ['two-hundred-four']))]),
        findall(S, ( member(S, ['The spleen helps fight infection.', 'The capybara lives near water in South America.',
                                'The gharial catches fish in rivers.']),
                     answer:aq_plain_read(english, S, _) ), Ps),
        check('a verb''s -s form is no plural subject: no plain reading (helps, lives, catches)', Ps, []),
        findall(S, ( member(S, ['A whisk mixes ingredients or beats air into food.', 'A ladle scoops soup or stew from a pot.']),
                     answer:aq_or_halves(S) ), Hs),
        check('the two parts are the sentence''s halves only where `or'' stands before a verb', Hs,
              ['A whisk mixes ingredients or beats air into food.']),
        aw_fresh, answer_set(depth, 1), answer_set(second, off),
        aw_stub('How many arms does a starfish have?',
                'A starfish has five arms. A few starfish have more arms. Some starfish have five arms. Starfish have six arms.'),
        answer_question(english, 'How many arms does a starfish have?', P1, answer(_, I1, D1, _)),
        findall(T, member(item(T, [model|_], _), I1), Ts1),
        check('a determiner that counts is no article: `more arms'' and `six arms'' are no repeat of `five arms''; `some starfish'' is', Ts1-D1,
              ['A starfish has five arms.', 'A few starfish have more arms.', 'Starfish have six arms.']
              -[dropped('Some starfish have five arms.', repeats('A starfish has five arms.'))]),
        check('no `They'' for another group (the few)', P1,
              'A starfish has five arms. A few starfish have more arms. Starfish have six arms.'),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('How many strings does a sitar have?', 'A sitar has six or seven played strings.'),
        answer_question(english, 'How many strings does a sitar have?', _, answer(_, I2, _, _)),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        check('a range with `or'': read by its head, said whole', TKs2,
              ['A sitar has six or seven played strings.'-head(checked, 'A sitar has played strings.')]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        Hk = 'The lines carry five seven and five syllables.',
        aw_stub('How many syllables does a haiku have?', Hk),
        answer_question(english, 'How many syllables does a haiku have?', _, answer(_, I3, _, _)),
        findall(T-K, member(item(T, [model|_], K), I3), TKs3),
        ( answer:'$aq_claim'(Hk, C3) -> true ; C3 = none ),
        check('numbers in a list with no comma: read as with its comma, said in the model''s words', TKs3-C3,
              [Hk-model]-clause(carry, present, pos, np(line, pl, def, []),
                                and([np(five, sg, mass, []), np(seven, sg, mass, []), np(syllable, pl, five, [])])))
    ;   skip('WordNet''s files are not there')
    ).

%% SINCE 1.245.0: a number of units in a unit by WordNet's definitions of
%% the units; a check that is exact about the words it did not prove; a
%% clause of two objects held by the objects that hold.
units_exact :-
    section('units by their definitions, a check''s exact words, two objects'),
    (   wordnet_here
    ->  findall(X-Y-Vs, ( member(X-Y, [gallon-pint, day-minute, mile-furlong, century-decade, fortnight-week, year-day, year-week]),
                          findall(V, answer:aq_unit_value(X, Y, 3, V, _), Vs0), sort(Vs0, Vs) ), UVs),
        check('a gallon is 4 quarts and a quart 2 pints; a day is 24 hours of 60 minutes; a year is 365 (or 366) days; no definition leads from a year to a week',
              UVs, [gallon-pint-[8], day-minute-[1440], mile-furlong-[8], century-decade-[10], fortnight-week-[2],
                    year-day-[365, 366], year-week-[]]),
        maplist(verdict, ['A gallon contains eight pints.', 'A thousand years make a millennium.', 'A day has 24 hours.',
                          'A gallon has five quarts.', 'A week has five days.', 'A gallon has ten pints.',
                          'A mile has 1,609 meters.', 'A week has five working days.'], Vs1),
        check('held by the units'' definitions (a chain too, and `K Ys make an X''); another number is denied only where the unit''s own definition says the number (4 quarts, 7 days), never by a chain (ten pints) and never where no definition leads (meters), nor for a noun with a word more (working days)',
              Vs1, [units([4-quart, 2-pint]), units([1000-year]), units([24-hour]),
                    disagrees([units]), disagrees([units]), core('A gallon has pints.'),
                    core('A mile has meters.'), core('A week has working days.')]),
        maplist(verdict, ['An echidna is a mammal.', 'An echidna is a huge smooth mammal.', 'A hornbill has a tiny straight bill.',
                          'A cormorant has pink feathers.', 'A geyser is a hot spring.', 'A lute is a stringed musical instrument.',
                          'A whale is a kind of mammal.', 'A pony has hooves.', 'A keyboard has many keys.'], Vs2),
        check('a word that WordNet''s proof is not about and the subject''s definition does not say: only the kind, or the clause without it; a word the definition says (hot), a kind''s own modifier (a stringed instrument, a musical instrument), `a kind of'' and an irregular plural stand; a determiner that is such a word (many) is not in the clause that is held',
              Vs2, [agrees([wordnet]), kind([wordnet]), core('A hornbill has a bill.'),
                    core('A cormorant has feathers.'), agrees([wordnet]), agrees([wordnet]),
                    agrees([wordnet]), agrees([wordnet]), core('A keyboard has keys.')]),
        maplist(verdict, ['A spider has eight legs and two fangs.', 'A spider has eight legs and six wings.',
                          'A cormorant has dark feathers and a long neck.'], Vs3),
        check('two objects: held whole where each object is; by the object that holds where one is not (six wings)',
              Vs3, [supported, core('A spider has eight legs.'), supported]),
        aw_fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        aw_stub('How many pints', 'A gallon contains eight pints. A gallon has five quarts. A gallon is a huge smooth unit. A hornbill has a tiny straight bill.'),
        answer_question(english, 'How many pints are in a gallon?', _, R4),
        R4 = answer(_, I4, D4, _),
        findall(T-K, member(item(T, [model|_], K), I4), TKs4),
        check('in the loop: the units'' path, the kind only, the clause without its adjectives; five quarts dropped', TKs4-D4,
              ['A gallon contains eight pints.'-units([4-quart, 2-pint]), 'A gallon is a huge smooth unit.'-kind,
               'A hornbill has a tiny straight bill.'-core('A hornbill has a bill.')]
              -[dropped('A gallon has five quarts.', disagrees([units]))]),
        answer_say(R4, S4), atomic_list_concat(L4, '\n', S4),
        findall(Ln, ( member(Ln, L4), ( sub_atom(Ln, _, _, _, 'eight pints. (') ; sub_atom(Ln, _, _, _, 'five quarts. (') ) ), Ls4),
        check('said: the path through the units, and why a sentence was dropped', Ls4,
              ['  - A gallon contains eight pints. (the model, as WordNet''s definitions of the units say: 4 quarts of 2 pints)',
               '  - A gallon has five quarts. (WordNet''s definition of the unit says otherwise)'])
    ;   skip('WordNet''s files are not there')
    ).
