%% The reasoning tutorial 13 -- a question answered by a loop of mining,
%% expanding and integrating, with a language model asked for what the
%% local tools do not know.
%%
%% TIER 2: `use_module(library(reasoning/answer))' (since 1.228.0), over
%% library(reasoning/expand) (lesson 11), library(reasoning/mine) (lesson
%% 10) and library(reasoning/typology) (lesson 06). The model is a STUB
%% here: no call is made and no credit is spent.
%%
%%     cocolog -s tutorials/13-answer.pl
%%
%% THE LOOP. A question goes in. The miner says what it asks for, and the
%% expander hands that action to its tools: a worked-out sum, a proof of
%% the knowledge base, WordNet's gloss. Where no tool gives an answer of its
%% own, the model is asked. Each sentence of its reply is read back, mined
%% and checked by the same tools: a sentence a tool proves is CHECKED, one
%% no tool knows is the MODEL's, and one a tool disproves is DROPPED, with
%% the sentences the reader cannot read. The nouns new in what is kept are
%% asked about in the next round. What is kept is the answer, each sentence
%% with its source, each noun's definition after the sentences of one
%% subject that brought the noun.
%%
%% Since 1.229.0: WordNet's sense where no word chooses one (part 6), two
%% more checks (7), a sentence about a word said of the thing (8), each
%% meaning once (9), a memory of the session (10), and a failed call said
%% (11). Since 1.230.0: what a thing does checked through WordNet's links
%% and parts, and a kind the wrong way round dropped (12), the nouns a
%% round defines (13), and a sentence about another subject dropped, with
%% `It' for a subject said again (14). Under `cocolog --embed DIR' the
%% memory of part 10 is the store's, and a later process takes it. Since
%% 1.231.0: `the N' that refers back (15), the glosses of the definition's
%% words (16) and two sentences of one subject joined (17). Since 1.232.0:
%% one subject's sentences before the definitions they bring (part 3), the
%% core of a clause (18), two sentences a noun's round (19), and `the N'
%% for the round's noun where it is a kind of N (20). Since 1.233.0: what a
%% thing does to another thing, held by the object's definition or by an
%% example of the verb (21), the core without its object (22), the sense of
%% a noun left that its sentence chooses (23), a noun's best two sentences
%% (19), and a subject with an adjective said whole (24). Since 1.234.0:
%% the faults a second hand's sample found, mended (25), more of what
%% WordNet says of two things (26), and the noun before a noun, its
%% adjective and its material as what chooses its sense (27). Since
%% 1.235.0: a plain sentence the reader misses read as its clause (28),
%% and a core with its object's modifiers off, `N is ADJ', and a person's
%% or a kind's sense for a noun left (29). Since 1.236.0: the model's
%% SECOND OPINION on the sentences no tool holds (30). Since 1.237.0: the
%% second opinion of every sentence but a proved one, a sentence a tool
%% and the model disagree on said as DISPUTED, and another model's second
%% opinion (31). Since 1.238.0: a sentence said in the MODEL'S OWN WORDS,
%% a reading that is not the sentence's not read, and a question the
%% reader does not read asked as it stands (32). Since 1.239.0: a number
%% in digits read as its words, a number held only where a definition
%% says it, and two verbs of one subject as two sentences (33). Since
%% 1.240.0: a sentence the reader cannot read kept where the second
%% opinion says true, the topic by `the N' that the reply named, and a
%% number in a definition's other words (34). Since 1.241.0: a word that
%% no table has gets a noun's row for the question, the first sentence
%% of an answer is on the topic, and the words are split at `and' (35).
%% Since 1.242.0: a sentence the reader cannot read whole is read by its
%% head, and a sentence about another subject is kept in the question's
%% own round (36). Since 1.243.0: two verbs that `or' joins are one
%% sentence that a check of one part holds, a list with no comma is
%% read, and more words get a noun's row (37). Since 1.244.0: a number
%% that the reader reads in no words is one word with hyphens, the
%% plain reading takes a plural subject, a subject with `of' and two
%% objects that `or' joins, and a determiner that counts is no article
%% (38). Since 1.245.0: UNITS checked by their definitions, a check that
%% is EXACT about the words it did not prove, and a clause of TWO
%% OBJECTS held by the objects that hold (39).
%%
%% WordNet's parts show `not_there' where its files are not there
%% (wordnet/ in this repository, or expand_set(wordnet, Dir)).
%%
%% A REAL MODEL. Set REASON_LIVE_KEY (and REASON_LIVE_MODEL, if not the
%% default) and leave out the stubs: the same loop asks it, no more than
%% `calls' times a question (answer_set(calls, N)). This lesson unsets the
%% keys in its own process first, so a stub that does not match is no call.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/answer)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    typology_load(english),
    local_tools_first,
    nothing_known,
    the_loop,
    the_report,
    the_options,
    no_word_chooses,
    more_checks,
    the_word_and_the_thing,
    each_meaning_once,
    the_memory,
    a_failed_call,
    what_a_thing_does,
    the_nouns_a_round_defines,
    refers_back,
    the_glosses_of_the_glosses,
    joined,
    the_core,
    a_nouns_round,
    a_kind_of_it,
    what_it_does_to_a_thing,
    the_core_without_its_object,
    the_sense_of_a_noun_left,
    a_subject_with_an_adjective,
    a_second_hand,
    more_of_two_things,
    the_noun_before_the_noun,
    a_plain_sentence,
    modifiers_off,
    the_second_opinion,
    every_sentence,
    the_models_own_words,
    numbers_and_two_verbs,
    not_read_and_named,
    words_no_table_has,
    read_by_its_head,
    another_subject,
    two_parts_with_or,
    numbers_of_one_word,
    units_and_exact_words,
    format("~ndone~n", []).

%% A question as if none was asked before: the knowledge base, the
%% session's memory (part 10) and the stubs cleared.
fresh :-
    expand_reset, answer_forget, retractall(reason_live_stub(_, _, _)).

stub(Key, Reply) :- assertz(reason_live_stub(Key, answer, Reply)).

%% The stub model: a key is a part of the prompt, the reply what the model
%% would say. The loop's prompt for the question holds `What is a
%% calculator?', and its prompts for the nouns `What is a machine?' and
%% `What is a key?'.
stubs :-
    fresh,
    stub('What is a calculator?', 'A calculator is a machine. A calculator has keys. A calculator is a toy. Calculators are wonderful, aren''t they?'),
    stub('What is a machine?', 'A machine is a device. A machine does work.'),
    stub('What is a key?', 'A key is a button.').

wordnet_here :- expand_get(wordnet, Dir), atom_concat(Dir, '/index.noun', F), exists_file(F).

%% 1. THE LOCAL TOOLS FIRST. A sum is worked out, and a question the
%% knowledge base proves is proved: the model is not asked.
local_tools_first :-
    stubs,
    answer_question(english, 'What is two plus three?', T1, answer(_, _, _, stats(C1, _))),
    must('a sum', T1, 'Two plus three is five.'),
    must('model calls', C1, 0),
    answer_question(english, 'A dog is not a cat. Is a dog a cat?', T2, answer(_, _, _, stats(C2, _))),
    must('a question the knowledge base answers', T2, 'No. A dog is not a cat.'),
    must('model calls', C2, 0).

%% 2. NOTHING KNOWN. With no model ready and nothing known, the answer
%% says so. It never makes an answer up.
nothing_known :-
    fresh,
    answer_question(english, 'Who invented the abacus?', T, _),
    must('nothing known, no model', T, 'I do not know.').

%% 3. THE LOOP. The text tells a fact first; the knowledge base keeps it.
%% The model's reply has four sentences: one WordNet proves (a calculator
%% is a machine: its hypernyms say so), one no tool knows (keys), one the
%% knowledge base denies (a toy) and one the reader cannot read. The
%% second round asks about the new nouns, machine and key, and each
%% definition comes after the sentence that brought its noun. Of WordNet's
%% senses of `calculator', the one whose gloss shares the most words with
%% the answer leads. A sentence whose subject is the subject of the one
%% before says `It' (the report keeps each sentence whole).
the_loop :-
    stubs,
    (   wordnet_here
    ->  answer_question(english, 'A calculator is not a toy. What is a calculator?', T, R),
        must('the answer', T,
             'A calculator is a small machine that is used for mathematical calculations. It is a machine and has keys. A machine is a device and does work. A key is a button.'),
        R = answer(_, Items, Dropped, stats(Calls, Rounds)),
        findall(S-K, member(item(S, _, K), Items), SKs),
        show('each sentence and its kind', SKs),
        findall(S-W, member(dropped(S, W), Dropped), SWs),
        must('dropped, and why', SWs,
             ['A calculator is a toy.'-disagrees([kb]), 'Calculators are wonderful, aren''t they?'-unread]),
        must('model calls and rounds', Calls-Rounds, 3-2)
    ;   show('WordNet', not_there)
    ).

%% 4. THE REPORT. answer_say/2 says the answer and where each sentence
%% came from. One round here (depth 1): the question's alone.
the_report :-
    stubs,
    (   wordnet_here
    ->  answer_set(depth, 1),
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, R),
        answer_say(R, S),
        format("~n~w~n~n", [S]),
        atomic_list_concat(Lines, '\n', S),
        nth1(5, Lines, L5),
        must('a sentence WordNet proves', L5, '  - A calculator is a machine. (the model, checked by WordNet)'),
        last(Lines, LL),
        must('the report''s last line', LL, 'Model calls: 1. Rounds: 1.'),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 5. THE OPTIONS. model needed asks the model only where WordNet has no
%% gloss either; model off never asks it.
the_options :-
    stubs,
    answer_set(model, needed),
    answer_question(english, 'What is a calculator?', T1, answer(_, _, _, stats(C1, _))),
    (   wordnet_here
    ->  must('needed: WordNet''s gloss is the answer', T1, 'A calculator is a small machine that is used for mathematical calculations.'),
        must('model calls', C1, 0)
    ;   show('WordNet', not_there)
    ),
    answer_set(model, off),
    answer_question(english, 'What is a calculator?', _, answer(_, _, _, stats(C2, _))),
    must('off: model calls', C2, 0),
    answer_set(model, enrich).

%% 6. WHERE NO WORD CHOOSES A SENSE. With no model, nothing but the
%% question chooses among WordNet's senses. A sense of the file of another
%% noun of the text comes first (a computer is an artifact, so is the
%% mouse that points), then one SemCor tagged three times or more, then
%% one whose synset names the word first (`whale' is the last word of
%% WordNet's first sense, `giant, hulk, heavyweight, whale'), then one
%% with more hyponyms.
no_word_chooses :-
    (   wordnet_here
    ->  fresh,
        answer_question(english, 'What is a whale?', T1, _),
        must('a whale, with no model', T1,
             'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head.'),
        fresh,
        answer_question(english, 'A computer has a mouse. What is a mouse?', T2, _),
        must('a mouse beside a computer', T2,
             'A mouse is a hand-operated electronic device that controls the coordinates of a cursor on your computer screen as you move it around on a pad.')
    ;   show('WordNet', not_there)
    ).

%% 7. MORE CHECKS. A sentence that no tool proves is asked two more
%% things: the kind its predicate names (`a mammal of the north' is a
%% mammal, which WordNet proves), and whether WordNet's definition of its
%% subject holds every content word of it (`breathes', `blowhole').
more_checks :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs. A whale is a mammal of the north.'),
        answer_question(english, 'What is a whale?', _, answer(_, Items, _, _)),
        findall(S-K, ( member(item(S, Src, K), Items), Src = [model|_] ), SKs),
        must('the model''s sentences and their kinds', SKs,
             ['A whale breathes air through a blowhole.'-supported, 'A whale sings songs.'-model,
              'A whale is a mammal of the north.'-kind]),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 8. THE WORD AND THE THING. A model can answer about the word (`The word
%% food means ...'). The loop says it of the thing, and drops a sentence
%% that is about the word alone.
the_word_and_the_thing :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is food?', 'The word food means material that an animal eats. The word comes from an old language.'),
        answer_question(english, 'What is food?', _, answer(_, Items, Dropped, _)),
        findall(S, member(item(S, [model|_], _), Items), Ss),
        must('said of the thing', Ss, ['Food is material that an animal eats.']),
        findall(K, member(item(_, [model|_], K), Items), Ks),
        show('its kind', Ks),
        must('about the word alone', Dropped, [dropped('The word comes from an old language.', about_word)]),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 9. EACH MEANING ONCE. A sentence that says nothing an earlier one does
%% not say is dropped: a determiner and a number aside, and with no
%% adjective the earlier one does not have.
each_meaning_once :-
    fresh, answer_set(depth, 1),
    stub('What is a bird?', 'A bird flies to escape danger. Birds fly to escape the danger.'),
    answer_question(english, 'What is a bird?', _, answer(_, _, Dropped, _)),
    must('said again', Dropped, [dropped('Birds fly to escape the danger.', repeats('A bird flies to escape danger.'))]),
    answer_set(depth, 2).

%% 10. THE MEMORY. A round that asked the model is remembered for the
%% session: a later question about the same noun takes it with no call.
%% answer_forget/0 clears it.
the_memory :-
    (   wordnet_here
    ->  stubs,
        answer_question(english, 'A calculator is not a toy. What is a calculator?', _, _),
        answer_set(depth, 1),
        answer_question(english, 'What is a machine?', T, answer(_, _, _, stats(C, _))),
        must('a noun defined before', T, 'A machine is a device and does work.'),
        must('model calls', C, 0),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 11. A FAILED CALL. A call with no reply is no call of the count, and the
%% report says it. (The live layer then rests 300 seconds, and a question
%% in that time says that it was not asked.)
a_failed_call :-
    fresh, answer_set(depth, 1),
    stub('What is a key?', 'A key is a button.'),
    answer_question(english, 'What is a lamp?', _, R),
    R = answer(_, _, Dropped, stats(C, _)),
    must('model calls', C, 0),
    must('said', Dropped, [dropped('What is a lamp?', no_reply(none))]),
    answer_say(R, S),
    atomic_list_concat(Lines, '\n', S),
    once(( member(L, Lines), sub_atom(L, 0, _, _, '  - What is a lamp?') )),
    must('in the report', L, '  - What is a lamp? (the model did not answer)'),
    answer_set(depth, 2).


%% 12. WHAT A THING DOES. A word of the sentence matches WordNet's
%% definition through WordNet's own links too (`arithmetic' is a kind of
%% mathematics, the gloss says `mathematical'), and a noun WordNet has as a
%% part of the subject brings its gloss (a whale's flippers, `the limb of
%% aquatic animals specialized for swimming'). A kind the wrong way round
%% is dropped: WordNet has a machine as a kind of device, not a device as a
%% kind of machine.
what_a_thing_does :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a whale?', 'A whale swims with flippers and a tail.'),
        answer_question(english, 'What is a whale?', _, answer(_, I1, _, _)),
        findall(K, member(item(_, [model|_], K), I1), Ks1),
        must('a whale swims with flippers', Ks1, [supported]),
        fresh, answer_set(depth, 1),
        stub('What is a calculator?', 'A device is a machine. A calculator performs arithmetic calculations.'),
        answer_question(english, 'What is a calculator?', _, answer(_, I2, D2, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        must('arithmetic calculations', Ks2, [supported]),
        must('the kinds the wrong way round', D2, [dropped('A device is a machine.', reversed(device, machine))]),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 13. THE NOUNS A ROUND DEFINES. Not a noun too general to define
%% (`thing'), and not a verb the reader took for a noun after `to' (`flies
%% to search'). A noun no word fits and no model defines takes WordNet's
%% sense in common use (tagged three times or more in SemCor), else (since
%% 1.231.0) the sense whose gloss has a WordNet neighbour of a word of the
%% answer (a wing is an airfoil: lift is `the component of the aerodynamic
%% forces acting on an airfoil that opposes gravity'), else it is left and
%% said. Since 1.234.0 the wing's definition FITS: a word of a definition
%% that is a word of the answer, or of its base, counts two (`flying', and
%% a bird flies), so the wing is a definition as a feather is.
the_nouns_a_round_defines :-
    (   wordnet_here
    ->  fresh, answer_set(calls, 1),
        stub('What is a bird?', 'A bird flies to search for food. A bird is a thing with wings.'),
        answer_question(english, 'What is a bird?', _, answer(_, Items, _, _)),
        findall(T-K, ( member(item(T, [wordnet], K), Items), \+ sub_atom(T, 0, _, _, 'Birds') ), TKs),
        must('food by rank, the wing that fits', TKs,
             ['Food is any substance that can be metabolized by an animal to give energy and build tissue.'-ranked,
              'A wing is a movable organ for flying.'-definition]),
        answer_set(calls, 3)
    ;   show('WordNet', not_there)
    ).

%% 14. ANOTHER SUBJECT. A sentence is on the topic where its subject is a
%% noun of the answer so far, or one of its nouns is the question's own,
%% or a WordNet part, whole or kind of one (since 1.231.0; through 1.230.0
%% any noun of the answer so far would do); wings are a bird's parts.
%% Through 1.241.0 a sentence off the topic was dropped in every round.
%% Since 1.242.0 only a NOUN'S round drops it (part 36): option stray:
%% drop gives the older rule back for the question's own round.
another_subject :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(stray, drop),
        stub('Why do birds fly?', 'A bird flies to search for food. The wings produce lift. A display shows the result.'),
        answer_question(english, 'Why do birds fly?', T, answer(_, _, D, _)),
        must('kept', T, 'A bird flies to search for food. The wings produce lift.'),
        must('dropped', D, [dropped('A display shows the result.', off_topic)]),
        answer_set(depth, 2), answer_set(stray, keep)
    ;   show('WordNet', not_there)
    ).

%% 36. READ BY ITS HEAD, AND ANOTHER SUBJECT IN THE QUESTION'S OWN ROUND
%% (since 1.242.0). The reader reads no `A pangolin rolls into a ball
%% when threatened.', but it reads `A pangolin rolls into a ball.', and
%% that is a thing the sentence says. So the loop reads such a sentence
%% by its HEAD: the sentence with a tail cut (before `when', `because',
%% `to' and a verb, `than', a participle after a noun, `who', a
%% preposition), with words out (`called X', the noun before a name, a
%% range's numbers) or with `to' in after `helps'. The head's claim goes
%% to the checks; the loop says the model's WHOLE sentence. A check that
%% holds the head holds that part only, and the source says so; a head no
%% check holds leaves the sentence the model's alone; a head that a check
%% denies drops the sentence. No head is made where a cut can change what
%% the sentence says (a negation, `only', `in each', a superlative).
%% And a sentence about ANOTHER SUBJECT in the question's own round is
%% kept as any other (`A touchscreen displays information.' in an answer
%% about a smartphone): the model wrote it as an answer to the question.
%% It brings no noun to a next round. A noun's round drops such a
%% sentence as before.
read_by_its_head :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        findall(H, ( answer:aq_heads('A pangolin rolls into a ball when threatened.', Hs), member(h(H, _, _, _), Hs) ), Heads),
        must('the heads, the longest first', Heads, ['A pangolin rolls into a ball.', 'A pangolin rolls.']),
        stub('What is a pangolin?', 'A pangolin is a mammal. A pangolin rolls into a ball when threatened.'),
        answer_question(english, 'What is a pangolin?', A, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the whole sentence, the model''s', TKs,
             ['A pangolin is a mammal.'-checked, 'A pangolin rolls into a ball when threatened.'-model]),
        show('the answer', A),
        fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        stub('What is a tuba?', 'A tuba has three to six valves. A player buzzes lips into a mouthpiece.'),
        answer_question(english, 'What is a tuba?', _, R2), R2 = answer(_, I2, D2, _),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        must('a head that a check holds; another subject kept', TKs2-D2,
             ['A tuba has three to six valves.'-head(checked, 'A tuba has valves.'),
              'A player buzzes lips into a mouthpiece.'-model]-[]),
        answer_say(R2, Said2), atomic_list_concat(Ls2, '\n', Said2),
        ( member(L2, Ls2), sub_atom(L2, 0, _, _, '  - A tuba has three') -> true ; L2 = none ),
        must('said', L2, '  - A tuba has three to six valves. (the model, checked by WordNet, for its part `A tuba has valves.'' only; no tool checks the rest)'),
        findall(S-Hs3, ( member(S, ['A bat does not fly when cold.', 'A deck has thirteen cards in each suit.']),
                         ( answer:aq_heads(S, Hs3) -> true ; Hs3 = none ) ), NoHeads),
        must('no head', NoHeads, ['A bat does not fly when cold.'-none, 'A deck has thirteen cards in each suit.'-[]]),
        answer_set(depth, 2), answer_set(join, on), answer_set(second, on)
    ;   show('WordNet', not_there)
    ).


%% 37. TWO PARTS THAT `or' JOINS, A LIST WITH NO COMMA, AND MORE WORDS
%% WITH A ROW (since 1.243.0). `A whisk mixes ingredients or beats air
%% into food.' says neither `A whisk mixes ingredients.' nor `A whisk
%% beats air into food.': the model said one OR the other. So the
%% sentence stays one sentence, in the model's words, and each part goes
%% to the checks alone. A check that holds ONE part holds the sentence
%% (`P or Q' is true where P is), and the source names the part; the
%% sentence is dropped only where a check denies EVERY part; in any
%% other case it is the model's alone. A list with no comma (`A tamarin
%% eats insects fruit and tree sap.') is read as with its comma, and
%% said as the model wrote it. And more words get a noun's row for the
%% question: a word that the reader has only as a verb, after `a' (`a
%% whisk'); an animal's noun that stands bare (`The owl hunts prey.');
%% a plural of WordNet's noun.exc before a noun (`major arcana cards');
%% a word no table has before a noun (`a trichordo bouzouki'), but no
%% form of a known word (`a shorter wavelength').
two_parts_with_or :-
    (   wordnet_here
    ->  Whisk = 'A whisk mixes ingredients or beats air into food.',
        fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        stub('What is a whisk?', Whisk),
        answer_question(english, 'What is a whisk?', A, R), R = answer(_, I, _, _),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('one part held: the sentence held', TKs, [Whisk-either(supported, 'A whisk mixes ingredients.')]),
        show('the answer', A),
        answer_say(R, Said), atomic_list_concat(Ls, '\n', Said),
        ( member(L, Ls), sub_atom(L, 0, _, _, '  - A whisk mixes') -> true ; L = none ),
        must('said', L, '  - A whisk mixes ingredients or beats air into food. (the model, as WordNet''s definition says, by its part `A whisk mixes ingredients.'', one of two that `or'' joins)'),
        fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        stub('What is a whisk?', Whisk),
        answer_question(english, 'A whisk does not mix ingredients. A whisk does not beat air into food. What is a whisk?', _,
                        answer(_, _, D2, _)),
        must('every part denied: dropped', D2, [dropped(Whisk, disagrees([kb]))]),
        fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        stub('What is a tamarin?', 'A tamarin eats insects fruit and tree sap. A tamarin catches nocturnal prey.'),
        answer_question(english, 'What is a tamarin?', _, answer(_, I3, D3, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        must('a list with no comma, and a bare animal noun', Ts3-D3,
             ['A tamarin eats insects fruit and tree sap.', 'A tamarin catches nocturnal prey.']-[]),
        ( answer:'$aq_claim'('A tamarin eats insects fruit and tree sap.', C3) -> true ; C3 = none ),
        must('the list''s claim', C3,
             clause(eat, present, pos, np(tamarin, sg, indef, []),
                    and([np(insect, pl, indef, []), np(fruit, sg, mass, []), np(sap, sg, mass, [n(tree)])]))),
        answer_set(depth, 2), answer_set(join, on), answer_set(second, on)
    ;   show('WordNet', not_there)
    ).

%% 38. A NUMBER OF ONE WORD, AND MORE PLAIN READINGS (since 1.244.0). The
%% reader reads `three hundred sixty-five days' and no `two hundred four
%% squares'. So a number that it reads in no words is ONE WORD with
%% hyphens for the reading (`two-hundred-four'; 1,440 is
%% `one-thousand-four-hundred-forty'), with an adjective's row for the
%% question. The sentence is said with the model's digits, and the tools
%% hold its core (the number is the model's). A year stays (`in 1945').
%% A word that no table has gets a noun's row after a number too (`ten
%% finlets'), and a noun that the reader has only in the singular gets a
%% plural the same as it (`A few starfish have more arms.'). The plain
%% reading takes a plural subject (`The closed vocal cords produce the
%% hic sound.'), a subject with `of' (`The front pair of legs carries
%% claws.') and two objects that `or' joins (`A ladle scoops soup or
%% stew from a pot.': one claim, where the reader gave two parts of
%% which the first said less than the sentence). And a determiner that
%% counts is no article: `A few starfish have more arms.' is no repeat
%% of `A starfish has five arms.', and `Starfish' after it is not
%% `They'.
numbers_of_one_word :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        Chess = 'A chessboard contains 204 squares of all sizes.',
        stub('How many squares does a chessboard have?', Chess),
        answer_question(english, 'How many squares does a chessboard have?', A, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('read, and held by its core', TKs, [Chess-core('A chessboard contains squares of all sizes.')]),
        show('the answer', A),
        ( answer:'$aq_claim'(Chess, C) -> true ; C = none ),
        must('its claim', C,
             clause(contain, present, pos, np(chessboard, sg, indef, []),
                    of(np(size, pl, all, []), np(square, pl, indef, ['two-hundred-four'])))),
        fresh, answer_set(depth, 1), answer_set(second, off),
        stub('How many arms does a starfish have?',
             'A starfish has five arms. A few starfish have more arms. Starfish have six arms.'),
        answer_question(english, 'How many arms does a starfish have?', A2, answer(_, _, D2, _)),
        must('no repeat, and no `They'' for the few', A2-D2,
             'A starfish has five arms. A few starfish have more arms. Starfish have six arms.'-[]),
        fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        Ladle = 'A ladle scoops soup or stew from a pot.',
        stub('What is a ladle?', Ladle),
        answer_question(english, 'What is a ladle?', _, answer(_, I3, _, _)),
        findall(T-K, member(item(T, [model|_], K), I3), TKs3),
        must('one claim with two objects: the model''s alone', TKs3, [Ladle-model]),
        ( answer:'$aq_claim'(Ladle, C3) -> true ; C3 = none ),
        must('its claim', C3,
             clause(scoop, present, pos, np(ladle, sg, indef, []), or([np(soup, sg, mass, []), np(stew, sg, mass, [])]),
                    [pp(from, np(pot, sg, indef, []))])),
        answer_set(depth, 2), answer_set(join, on), answer_set(second, on)
    ;   show('WordNet', not_there)
    ).

%% 39. UNITS, A CHECK'S EXACT WORDS, TWO OBJECTS (since 1.245.0). A
%% sentence that says how many of one unit make another (`A gallon
%% contains eight pints.') is checked by WordNet's definitions of the
%% units: a gallon is `equal to 4 quarts' and a quart `equal to 2
%% pints'. The source line says the path. Another number is denied only
%% where the unit's OWN definition says the number (`A gallon has five
%% quarts.': dropped), never by a chain. Through 1.244.0 `checked by
%% WordNet' was said of a sentence with words that WordNet did not
%% check: its kinds prove `X is a Y' and its parts `X has Ys', and
%% neither reads an adjective. Such a sentence is now held for what was
%% proved: `WordNet checks only its kind' (`A gallon is a huge smooth
%% unit.'), or the clause without the word (`A hornbill has a bill.',
%% not `tiny straight'), unless the subject's definition has the word.
%% And a clause of two objects is held by the objects that hold (`A
%% spider has eight legs and six wings.': `A spider has eight legs.').
units_and_exact_words :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off), answer_set(second, off),
        stub('How many pints',
             'A gallon contains eight pints. A gallon has five quarts. A gallon is a huge smooth unit. A hornbill has a tiny straight bill. A spider has eight legs and six wings.'),
        answer_question(english, 'How many pints are in a gallon?', A, R),
        R = answer(_, I, D, _),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the units'' path, the kind only, the clause without its adjectives, the object that holds', TKs,
             ['A gallon contains eight pints.'-units([4-quart, 2-pint]), 'A gallon is a huge smooth unit.'-kind,
              'A hornbill has a tiny straight bill.'-core('A hornbill has a bill.'),
              'A spider has eight legs and six wings.'-core('A spider has eight legs.')]),
        must('five quarts: the gallon''s definition says four', D, [dropped('A gallon has five quarts.', disagrees([units]))]),
        show('the answer', A),
        answer_say(R, S), atomic_list_concat(Ls, '\n', S),
        ( member(L, Ls), sub_atom(L, _, _, _, 'eight pints. (') -> true ; L = none ),
        must('said with its path', L,
             '  - A gallon contains eight pints. (the model, as WordNet''s definitions of the units say: 4 quarts of 2 pints)'),
        answer_set(depth, 2), answer_set(join, on), answer_set(second, on)
    ;   show('WordNet', not_there)
    ).

%% 15. A NOUN PHRASE THAT REFERS BACK. The model says `A volcano is an
%% opening ...', then `The opening ...': the second is about the volcano,
%% and the answer says so.
refers_back :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a volcano?', 'A volcano is an opening in Earth''s crust. The opening allows molten rock to rise.'),
        answer_question(english, 'What is a volcano?', _, answer(_, I, _, _)),
        findall(T, member(item(T, [model|_], _), I), Ts),
        must('the opening is the volcano', Ts, ['A volcano is an opening in Earth''s crust.', 'A volcano allows molten rock to rise.']),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 16. THE GLOSSES OF THE DEFINITION'S WORDS. Where WordNet's definition
%% does not hold every word of a sentence, the words left may all be words
%% of the gloss of one word of the definition: the cetacean is `aquatic',
%% and aquatic is `operating or living or growing in water' (an ocean is a
%% body of water). The desert is no such word.
the_glosses_of_the_glosses :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a whale?', 'A whale lives in the ocean. A whale lives in the desert.'),
        answer_question(english, 'What is a whale?', _, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the ocean, not the desert', TKs, ['A whale lives in the ocean.'-supported, 'A whale lives in the desert.'-model]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 17. JOINED. Two sentences next to each other of one subject are said as
%% one, two at a time; the items keep their own sentences (answer_set(join,
%% off) keeps every sentence apart).
joined :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a whale?', 'A whale is a large mammal. A whale lives in the ocean.'),
        answer_question(english, 'What is a whale?', T, answer(_, I, _, _)),
        must('the answer', T, 'A whale is any of the larger cetacean mammals having a streamlined body and breathing through a blowhole on the head. It is a large mammal and lives in the ocean.'),
        length(I, N),
        must('items', N, 3),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 18. THE CORE OF A CLAUSE. A sentence whose whole WordNet does not hold
%% may be held without its adjuncts: `A bird flies.' is (to fly is to
%% wing, and a bird's gloss has wings), the purpose `to search for food'
%% is not; the item says which part.
the_core :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('Why do birds fly?', 'A bird flies to search for food.'),
        answer_question(english, 'Why do birds fly?', _, answer(_, I, _, _)),
        findall(K, member(item(_, [model|_], K), I), Ks),
        must('held in part', Ks, [core('A bird flies.')]),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 19. A NOUN'S ROUND says two of the model's sentences
%% (answer_set(term_sentences, N)); the rest are dropped and said. Since
%% 1.233.0 the two are its BEST two: one that a check holds before one
%% that is the model's alone, each kept in its place.
a_nouns_round :-
    (   wordnet_here
    ->  fresh, answer_set(terms, 1),
        stub('Why do birds fly?', 'A bird flies to search for food.'),
        stub('What is food?', 'Food provides energy to living things. Food supports growth. Food comes from plants.'),
        answer_question(english, 'Why do birds fly?', _, answer(_, _, D, _)),
        must('the third', D, [dropped('Food comes from plants.', enough)]),
        answer_set(terms, 3)
    ;   show('WordNet', not_there)
    ).

%% 20. A KIND OF IT. `The animal' in a whale's round is the whale: WordNet
%% has a whale a kind of animal.
a_kind_of_it :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a whale?', 'A whale lives in the ocean. The animal breathes air.'),
        answer_question(english, 'What is a whale?', _, answer(_, I, _, _)),
        findall(T, member(item(T, [model|_], _), I), Ts),
        must('the animal is the whale', Ts, ['A whale lives in the ocean.', 'A whale breathes air.']),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 21. WHAT A THING DOES TO ANOTHER THING. The object's definition can
%% name the subject as the one it comes from (`honey: a sweet yellow
%% liquid produced by bees'), and an example of the verb can say the
%% sentence (bark's `The dogs barked at the stranger').
what_it_does_to_a_thing :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a bee?', 'A bee makes honey. A bee gives milk.'),
        answer_question(english, 'What is a bee?', _, answer(_, I1, _, _)),
        findall(K, member(item(_, [model|_], K), I1), Ks1),
        must('honey yes, milk no (secreted by mammals)', Ks1, [object(honey), model]),
        fresh, answer_set(depth, 1),
        stub('What is a dog?', 'A dog barks at strangers.'),
        answer_question(english, 'What is a dog?', _, answer(_, I2, _, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        must('an example of bark', Ks2, [example(bark)]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 22. THE CORE WITHOUT ITS OBJECT. `A knife cuts food.': WordNet's knife
%% is a cutting instrument, so `A knife cuts.' holds, and the food is the
%% model's.
the_core_without_its_object :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is a knife?', 'A knife cuts food.'),
        answer_question(english, 'What is a knife?', _, answer(_, I, _, _)),
        findall(K, member(item(_, [model|_], K), I), Ks),
        must('held in part', Ks, [core('A knife cuts.')]),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 23. THE SENSE OF A NOUN LEFT. A noun no model defined takes the sense
%% its sentence chooses: a plane's wing is a part of an airplane (WordNet's
%% holonym), and a seal that swims is the animal, not the wax.
the_sense_of_a_noun_left :-
    (   wordnet_here
    ->  fresh, answer_set(terms, 1),
        stub('What is a plane?', 'A plane has wings.'),
        answer_question(english, 'What is a plane?', _, answer(_, I1, _, _)),
        findall(T, member(item(T, [wordnet], part(_)), I1), Ts1),
        must('the wing', Ts1, ['A wing is one of the horizontal airfoils on either side of the fuselage of an airplane.']),
        fresh, answer_set(terms, 1),
        stub('What is an ocean?', 'A seal swims in the ocean.'),
        answer_question(english, 'What is an ocean?', _, answer(_, I2, _, _)),
        findall(T, member(item(T, [wordnet], living), I2), Ts2),
        must('the seal', Ts2, ['A seal is any of numerous marine mammals that come on shore to breed.']),
        answer_set(terms, 3)
    ;   show('WordNet', not_there)
    ).

%% 24. A SUBJECT WITH AN ADJECTIVE keeps its words: after `Rock is ...',
%% `The molten rock' is not `It'.
a_subject_with_an_adjective :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1),
        stub('What is rock?', 'The molten rock becomes lava at the surface.'),
        answer_question(english, 'What is rock?', T, _),
        ( sub_atom(T, _, _, _, 'The molten rock becomes lava') -> W = kept ; W = T ),
        must('the molten rock', W, kept),
        answer_set(depth, 2)
    ;   show('WordNet', not_there)
    ).

%% 25. A SECOND HAND. A language model wrote a second sample of true and
%% false sentences (tools/answer/sample.pl, tools/answer/support2.txt),
%% and 1.233.0 held four of its fifty false ones whole. Each rested on a
%% loose match: a word of three letters was never asked (`A dog reads a
%% book.' went by `reads' alone ...), a noun went through its verb senses
%% (`nest', to cuddle, so the neck of a horse), two words rested on one
%% word of a definition, and a word was like another by its first six
%% letters. Now a word is matched as the part of speech it is in the
%% sentence, and the last step asks one definition word for each word.
a_second_hand :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a horse?', 'A horse builds a nest. A horse eats hay.'),
        answer_question(english, 'What is a horse?', _, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the model''s alone', TKs, ['A horse builds a nest.'-model, 'A horse eats hay.'-model]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 26. MORE OF TWO THINGS. One word after a verb of having, making, giving
%% or showing is held where the subject's definition names it (a river is
%% `a large natural stream of water'), but not a word the definition only
%% compares with (`larger than a creek'). A part of a part is a part (a
%% petal, of a corolla, of a perianth, of a flower). WordNet's entry of
%% the two nouns is read (`horse_cart': `drawn by a horse', and to pull is
%% to draw). A core is no support where the definition says the verb with
%% another thing: a spider spins silk, so `A spider spins wool.' is the
%% model's alone.
more_of_two_things :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a river?', 'A river carries water. A river carries a creek.'),
        answer_question(english, 'What is a river?', _, answer(_, I1, _, _)),
        findall(T-K, member(item(T, [model|_], K), I1), TKs1),
        must('water, and no creek', TKs1, ['A river carries water.'-supported, 'A river carries a creek.'-model]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a flower?', 'A flower has petals.'),
        answer_question(english, 'What is a flower?', _, answer(_, I2, _, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        must('a part of a part', Ks2, [chain([corolla, perianth, flower])]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a horse?', 'A horse pulls a cart.'),
        answer_question(english, 'What is a horse?', _, answer(_, I3, _, _)),
        findall(K, member(item(_, [model|_], K), I3), Ks3),
        must('the entry horse_cart', Ks3, [object(cart)]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a spider?', 'A spider spins wool.'),
        answer_question(english, 'What is a spider?', _, answer(_, I4, _, _)),
        findall(K, member(item(_, [model|_], K), I4), Ks4),
        must('silk, not wool', Ks4, [model]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 27. THE NOUN BEFORE THE NOUN. A noun the calls left takes the sense its
%% own words choose: the entry WordNet has of the two nouns (`baseball
%% bat': baseball_bat, a kind of the club that hits a ball), the sense
%% that is a part of the noun before it (`a piano key'), the made thing
%% where its material is said (`a wooden chest': the box).
the_noun_before_the_noun :-
    (   wordnet_here
    ->  fresh, answer_set(terms, 1),
        stub('What is a wall?', 'A baseball bat leans against the wall.'),
        answer_question(english, 'What is a wall?', _, answer(_, I1, _, _)),
        findall(T-K, ( member(item(T, [wordnet], K), I1), sub_atom(T, 0, _, _, 'A bat') ), TKs1),
        must('the bat', TKs1, ['A bat is a club used for hitting a ball in various games.'-joined(baseball)]),
        fresh, answer_set(terms, 1),
        stub('What is a letter?', 'A wooden chest holds old letters.'),
        answer_question(english, 'What is a letter?', _, answer(_, I2, _, _)),
        findall(T-K, ( member(item(T, [wordnet], K), I2), sub_atom(T, 0, _, _, 'A chest') ), TKs2),
        must('the chest', TKs2, ['A chest is box with a lid.'-made]),
        answer_set(terms, 3)
    ;   show('WordNet', not_there)
    ).

%% 28. A PLAIN SENTENCE THE READER MISSES. The reader takes `The sun gives
%% light.' as the noun phrase `the sun gives' with the verb `light'. A
%% sentence of the plain shape (a subject, a verb in -s, an object or
%% none, an adposition phrase or none) is read as that clause where the
%% writer writes it back as the very words, and the check then holds it:
%% the sun is `the source of light and heat'.
a_plain_sentence :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is the sun?', 'The sun gives light.'),
        answer_question(english, 'What is the sun?', _, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the sun gives light', TKs, ['The sun gives light.'-supported]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 29. THE MODIFIERS OFF. A core is also the clause with its object's
%% adjectives and its number off: `A bird has two wings.' is held as `A
%% bird has wings.', and the number is the model's (a lizard's four legs
%% are its definition's `two pairs of legs' since 1.240.0, part 34). `A
%% rock is hard.' is its definition's word (`a
%% lump or mass of hard consolidated mineral matter'). And a noun left
%% takes a person's sense under a verb of speech or feeling (`A fan cheers
%% at the game.').
modifiers_off :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a bird?', 'A bird has two wings.'),
        answer_question(english, 'What is a bird?', _, answer(_, I1, _, _)),
        findall(K, member(item(_, [model|_], K), I1), Ks1),
        must('two wings', Ks1, [core('A bird has wings.')]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a rock?', 'A rock is hard.'),
        answer_question(english, 'What is a rock?', _, answer(_, I2, _, _)),
        findall(K, member(item(_, [model|_], K), I2), Ks2),
        must('hard', Ks2, [supported]),
        fresh, answer_set(depth, 2), answer_set(terms, 1), answer_set(join, off),
        stub('What is a game?', 'A fan cheers at the game.'),
        answer_question(english, 'What is a game?', _, answer(_, I3, _, _)),
        findall(K, ( member(item(T, [wordnet], K), I3), sub_atom(T, 0, _, _, 'A fan') ), Ks3),
        must('the fan', Ks3, [person]),
        answer_set(terms, 3), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 30. THE SECOND OPINION. WordNet's definitions say little of what things
%% do, so most of a model's true sentences stay `not checked'. At the
%% question's end the sentences no tool holds whole go back to the model
%% once, in a new conversation, each with a number, and it says true,
%% false or unsure of each (a stub answers the round `judge' here). A
%% true one is said `twice'; a false one is dropped, and the definitions
%% of the nouns it brought go with it. It is the model's word twice, not a
%% tool's, and the source says so. answer_set(second, off) asks nothing.
the_second_opinion :-
    (   wordnet_here
    ->  fresh, answer_set(join, off),
        stub('What is a rooster?', 'A rooster lays eggs. A rooster crows at dawn.'),
        assertz(reason_live_stub('A rooster crows at dawn.', judge, '1 true\n2 false')),
        answer_question(english, 'What is a rooster?', _, R),
        R = answer(_, I, D, _),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('twice', TKs, ['A rooster crows at dawn.'-twice]),
        findall(W, member(dropped('A rooster lays eggs.', W), D), Ws),
        must('denied', Ws, [denied]),
        answer_say(R, S), atomic_list_concat(Ls, '\n', S),
        ( member(L1, Ls), sub_atom(L1, 0, _, _, '  - A rooster crows') -> true ; L1 = none ),
        must('said', L1, '  - A rooster crows at dawn. (the model, and the model asked again; no tool checks it)'),
        answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 31. EVERY SENTENCE BUT A PROVED ONE. Since 1.237.0 the second opinion
%% is asked of the sentences WordNet's definitions hold too: a loose rule
%% can hold a false sentence. The model's `false' does not drop such a
%% sentence. A tool's reading and the model's disagree and neither is a
%% proof, so the sentence is marked disputed and its source says both.
%% With REASON_LIVE_JUDGE_MODEL in the environment the second opinion is
%% ANOTHER model's (the same API, key and address), and the sources say
%% so: `agreed', and `another model, asked, says that it is false'. A stub
%% answers here, so no call is made and the name goes nowhere.
every_sentence :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs.'),
        assertz(reason_live_stub('A whale sings songs.', judge, '1 false\n2 true')),
        answer_question(english, 'What is a whale?', _, R),
        R = answer(_, I, _, _),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('disputed', TKs, ['A whale breathes air through a blowhole.'-disputed(supported), 'A whale sings songs.'-twice]),
        answer_say(R, S), atomic_list_concat(Ls, '\n', S),
        ( member(L1, Ls), sub_atom(L1, 0, _, _, '  - A whale breathes') -> true ; L1 = none ),
        must('said', L1, '  - A whale breathes air through a blowhole. (the model, as WordNet''s definition says; the model, asked again, says that it is false)'),
        fresh, answer_set(depth, 1), answer_set(join, off),
        setenv('REASON_LIVE_JUDGE_MODEL', another),
        stub('What is a whale?', 'A whale breathes air through a blowhole. A whale sings songs.'),
        assertz(reason_live_stub('A whale sings songs.', judge, '1 true\n2 true')),
        answer_question(english, 'What is a whale?', _, answer(_, I2, _, _)),
        unsetenv('REASON_LIVE_JUDGE_MODEL'),
        findall(T-K, member(item(T, [model|_], K), I2), TKs2),
        must('another model', TKs2, ['A whale breathes air through a blowhole.'-supported, 'A whale sings songs.'-agreed]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 32. THE MODEL'S OWN WORDS. The loop says a model's sentence as the
%% writer writes its claim back. Since 1.238.0 the claim's text is held to
%% the sentence. Where the writer only moved the words (`the identity of
%% a signer', `a signer's identity') the sentence is said in the model's
%% own words. Where the text has a word the sentence has not (the reader
%% reads `The gluten network traps gas bubbles.' as the gluten THAT
%% network traps gas, which bubbles) the reading is not the sentence's,
%% and the sentence is not read (through 1.243.0 the lesson's sentence
%% was `The front pair of legs carries claws.', which part 38 reads).
%% And a question the reader does not read
%% (`Why is the sky blue?') is asked as it stands where a model can be
%% asked: its nouns are the topic.
the_models_own_words :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a notary?', 'A notary certifies the identity of a signer. The gluten network traps gas bubbles.'),
        answer_question(english, 'What is a notary?', _, answer(_, I, D, _)),
        findall(T, member(item(T, [model|_], _), I), Ts),
        must('the model''s words', Ts, ['A notary certifies the identity of a signer.']),
        must('not read', D, [dropped('The gluten network traps gas bubbles.', unread)]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('Why is the sky blue', 'The sky looks blue.'),
        answer_question(english, 'Why is the sky blue?', T2, _),
        must('a question the reader does not read', T2, 'The sky looks blue.'),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 33. A NUMBER, AND TWO VERBS. The reader reads number words and no
%% digits. Since 1.239.0 a sentence with digits is read as its number
%% words say it (`A piano has 88 keys.' as `eighty-eight keys'), and said
%% with the model's digits. No tool sees a number: WordNet has the card
%% as a part of the deck, and that held `A deck has 53 cards.' as it held
%% the true sentence. So a number is held only where a definition of the
%% subject says it (a deck is `a pack of 52 playing cards'); any other
%% number is the model's, and the tools hold the core (`A piano has
%% keys.'). And `A glacier carves and shapes the land.', two verbs of one
%% subject, is two sentences, each checked alone; the paragraph joins
%% them again.
numbers_and_two_verbs :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('How many keys does a piano have?', 'A piano has 88 keys.'),
        answer_question(english, 'How many keys does a piano have?', _, answer(_, I, _, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('the digits said, the core held', TKs, ['A piano has 88 keys.'-core('A piano has keys.')]),
        findall(V, ( member(S, ['A deck has 52 cards.', 'A deck has 53 cards.']),
                     answer:aq_read(english, S, C), answer:aq_check(store_fact, C, S, V) ), Vs),
        must('a number a definition says, and one it does not', Vs, [agrees([wordnet]), core('A deck has cards.')]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a glacier?', 'A glacier is a mass of ice. A glacier carves and shapes the land.'),
        answer_question(english, 'What is a glacier?', _, answer(_, I2, _, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2),
        must('two verbs, two sentences', Ts2, ['A glacier is a mass of ice.', 'A glacier carves the land.', 'A glacier shapes the land.']),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 34. NOT READ, AND NAMED BEFORE. The reader cannot read every sentence
%% (`The number one counts the handles on one trowel.'; through 1.242.0
%% the lesson's sentence was `A trowel spreads mortar or digs small
%% holes.', which part 37 reads, and in 1.243.0 `A trowel has 204
%% uses.', which part 38 reads). Through 1.239.0 the loop dropped each
%% such sentence.
%% Since 1.240.0 one that has a word of the round's topic goes to the
%% SECOND OPINION with the sentences no tool holds: `true' keeps it, in
%% the model's words and said as not read; any other verdict, or no
%% second opinion, drops it as before (option unread: second, drop,
%% keep). A sentence is on the topic too where its `the N' names a thing
%% that the reply said before (`A hard outer shell surrounds the
%% cavity.' after the geode's cavity). A number is held where a
%% definition says it in other words (`a single wheel': one wheel; `two
%% pairs of legs': four legs). And of two verbs with one object, a verb
%% that takes an object in every frame of WordNet has it too (part 33's
%% glacier carves the land).
not_read_and_named :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a trowel?', 'The number one counts the handles on one trowel. The number two counts the edges on one trowel.'),
        assertz(reason_live_stub('The number one counts the handles on one trowel.', judge, '1 true\n2 false')),
        answer_question(english, 'What is a trowel?', _, answer(_, I, D, _)),
        findall(T-K, member(item(T, [model|_], K), I), TKs),
        must('not read, and true', TKs, ['The number one counts the handles on one trowel.'-unread(twice)]),
        must('not read, and false', D, [dropped('The number two counts the edges on one trowel.', unread)]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a geode?', 'A geode contains a cavity lined with crystals. A hard outer shell surrounds the cavity.'),
        answer_question(english, 'What is a geode?', _, answer(_, I2, D2, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2),
        must('the cavity', Ts2-D2, ['A geode contains a cavity lined with crystals.', 'A hard outer shell surrounds the cavity.']-[]),
        findall(V, ( member(S, ['A unicycle has one wheel.', 'A lizard has four legs.']),
                     answer:aq_read(english, S, C), answer:aq_check(store_fact, C, S, V) ), Vs),
        must('a single wheel, two pairs of legs', Vs, [agrees([wordnet]), supported]),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% 35. WORDS THAT NO TABLE HAS. The reader reads no sentence with a word
%% that its tables have not, and through 1.240.0 `What is a quokka?' was
%% no question at all. Since 1.241.0 the loop gives the reader a noun's
%% row for such a word, for the time of the question: the question's own
%% word (`a quokka', `quokkas'), a noun or a plural that WordNet has and
%% the reader has not (`millipede', `volcanoes'), and a word of no table
%% where a noun stands (`A cooper is a craftsperson.'). The rows are
%% taken back at the question's end. The subject of the FIRST sentence
%% of an answer to a why or a how question is on the topic (`The magma
%% rises ...'). And where the reader takes the second of two verbs for a
%% noun, the sentence's words are split at `and' (`A wing deflects air
%% downward and produces lift.').
words_no_table_has :-
    (   wordnet_here
    ->  fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a quokka?', 'A quokka is a small marsupial. Quokkas live in Australia.'),
        answer_question(english, 'What is a quokka?', A, answer(_, I, D, _)),
        findall(T, member(item(T, [model|_], _), I), Ts),
        must('a quokka', Ts-D, ['A quokka is a small marsupial.', 'Quokkas live in Australia.']-[]),
        show('the answer', A),
        ( catch(typology_read(english, 'A quokka is a small marsupial.', _), _, fail) -> After = read ; After = not_read ),
        must('after the question, the reader has no quokka', After, not_read),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('Why do volcanoes erupt?', 'The magma rises under a volcano. A volcano releases the gas.'),
        answer_question(english, 'Why do volcanoes erupt?', _, answer(_, I2, D2, _)),
        findall(T, member(item(T, [model|_], _), I2), Ts2),
        must('volcanoes, and the magma', Ts2-D2, ['The magma rises under a volcano.', 'A volcano releases the gas.']-[]),
        fresh, answer_set(depth, 1), answer_set(join, off),
        stub('What is a wing?', 'A wing is a limb. A wing deflects air downward and produces lift.'),
        answer_question(english, 'What is a wing?', _, answer(_, I3, _, _)),
        findall(T, member(item(T, [model|_], _), I3), Ts3),
        must('the words split at and', Ts3, ['A wing is a limb.', 'A wing deflects air downward.', 'A wing produces lift.']),
        answer_set(depth, 2), answer_set(join, on)
    ;   show('WordNet', not_there)
    ).

%% Duplicated at the foot of every tutorial on purpose: one you can copy
%% anywhere and run is worth six repeated lines, and one that needs a support
%% file beside it stops working the moment it moves.

show(Label, Value) :- format("   ~w = ~q~n", [Label, Value]).

must(Label, Got, Want) :-
    (   Got == Want
    ->  format("   ~w = ~q~n", [Label, Got])
    ;   format("   ~w = ~q  BUT THIS LESSON SAYS ~q~n", [Label, Got, Want]),
        fail
    ).
