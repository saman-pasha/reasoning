%% library(reasoning/answer) -- a question answered by a loop of mining,
%% expanding and integrating, the model asked where the local tools give no
%% answer of their own (since 1.228.0).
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
:- use_module(library(reasoning/answer)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    typology_load(english),
    forall(member(S, [local_only, no_model, the_loop, options, said]),
           ( expand_reset, retractall(reason_live_stub(_, _, _)), aw_defaults, once(S) )),
    checks_done.

aw_defaults :-
    forall(member(O-V, [model-enrich, calls-3, depth-2, terms-3, unread-drop, store-off]), answer_set(O, V)).

wordnet_here :- expand_get(wordnet, Dir), atom_concat(Dir, '/index.noun', F), exists_file(F).

%% The stubs of the loop's model: the question's, then two nouns'.
calculator_stubs :-
    assertz(reason_live_stub('What is a calculator?', answer,
                             'A calculator is a machine. A calculator has keys. A calculator is a toy. Calculators are wonderful, aren''t they?')),
    assertz(reason_live_stub('What is a machine?', answer, 'A machine is a device. A machine does work.')),
    assertz(reason_live_stub('What is a key?', answer, 'A key is a button.')).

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
        check('WordNet''s first sense, where nothing else chooses one', T1, 'A calculator is an expert at calculation.'),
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
        check('the answer', T,
              'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys. A machine is a device. A machine does work. A key is a button.'),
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
              'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys. A calculator is a toy.'),
        check('one call, one round', C1-R1, 1-1),
        answer_set(depth, 2), answer_set(calls, 1),
        answer_question(english, 'What is a calculator?', _, answer(_, _, D2, stats(C2, _))),
        check('calls 1: the nouns get no call', C2, 1),
        findall(N, member(dropped(N, no_sense), D2), Ns2),
        check('and no WordNet sense fits them: left', Ns2, [machine, key, toy]),
        answer_set(calls, 3), answer_set(model, needed),
        answer_question(english, 'What is a calculator?', T3, answer(_, _, _, stats(C3, _))),
        check('needed: WordNet''s gloss is an answer, no call', C3, 0),
        check('its first sense', T3, 'A calculator is an expert at calculation.'),
        answer_set(model, off),
        answer_question(english, 'Who invented the abacus?', _, answer(_, _, _, stats(C4, _))),
        check('off: no call', C4, 0),
        answer_set(model, enrich), answer_set(unread, keep), answer_set(depth, 1),
        answer_question(english, 'What is a calculator?', _, answer(_, I5, _, _)),
        ( member(item(U5, [model], unread), I5) -> true ; U5 = none ),
        check('unread keep: the sentence the reader cannot read is kept, marked', U5, 'Calculators are wonderful, aren''t they?'),
        answer_set(unread, drop), answer_set(store, on),
        expand_reset,
        answer_question(english, 'What is a calculator?', _, _),
        expand_kb(K6),
        check('store on: the kept sentences are in the knowledge base, as a statement stores them', K6,
              ['machine(A) :- calculator(A).', 'calculator(a(calculator)).', 'key(a(pl(key))).', 'have(a(calculator), a(pl(key))).', 'toy(A) :- calculator(A).']),
        retractall(reason_live_stub(_, _, _)),
        assertz(reason_live_stub('What is a calculator?', answer, 'A calculator does arithmetic.')),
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
