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
%% with its source.
%%
%% WordNet's parts show `not_there' where its files are not there
%% (/usr/share/wordnet, or expand_set(wordnet, Dir)).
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
    format("~ndone~n", []).

%% The stub model: a key is a part of the prompt, the reply what the model
%% would say. The loop's prompt for the question holds `What is a
%% calculator?', and its prompts for the nouns `What is a machine?' and
%% `What is a key?'.
stubs :-
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('What is a calculator?', answer,
                             'A calculator is a machine. A calculator has keys. A calculator is a toy. Calculators are wonderful, aren''t they?')),
    assertz(reason_live_stub('What is a machine?', answer, 'A machine is a device. A machine does work.')),
    assertz(reason_live_stub('What is a key?', answer, 'A key is a button.')).

wordnet_here :- expand_get(wordnet, Dir), atom_concat(Dir, '/index.noun', F), exists_file(F).

%% 1. THE LOCAL TOOLS FIRST. A sum is worked out, and a question the
%% knowledge base proves is proved: the model is not asked.
local_tools_first :-
    expand_reset, stubs,
    answer_question(english, 'What is two plus three?', T1, answer(_, _, _, stats(C1, _))),
    must('a sum', T1, 'Two plus three is five.'),
    must('model calls', C1, 0),
    answer_question(english, 'A dog is not a cat. Is a dog a cat?', T2, answer(_, _, _, stats(C2, _))),
    must('a question the knowledge base answers', T2, 'No. A dog is not a cat.'),
    must('model calls', C2, 0).

%% 2. NOTHING KNOWN. With no model ready and nothing known, the answer
%% says so. It never makes an answer up.
nothing_known :-
    expand_reset, retractall(reason_live_stub(_, _, _)),
    answer_question(english, 'Who invented the abacus?', T, _),
    must('nothing known, no model', T, 'I do not know.').

%% 3. THE LOOP. The text tells a fact first; the knowledge base keeps it.
%% The model's reply has four sentences: one WordNet proves (a calculator
%% is a machine: its hypernyms say so), one no tool knows (keys), one the
%% knowledge base denies (a toy) and one the reader cannot read. The
%% second round asks about the new nouns, machine and key. WordNet's
%% first sense of `calculator' is `an expert at calculation'; the sense
%% whose gloss shares the most words with the answer leads.
the_loop :-
    expand_reset, stubs,
    (   wordnet_here
    ->  answer_question(english, 'A calculator is not a toy. What is a calculator?', T, R),
        must('the answer', T,
             'A calculator is a small machine that is used for mathematical calculations. A calculator is a machine. A calculator has keys. A machine is a device. A machine does work. A key is a button.'),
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
    expand_reset, stubs,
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
    expand_reset, stubs,
    answer_set(model, needed),
    answer_question(english, 'What is a calculator?', T1, answer(_, _, _, stats(C1, _))),
    (   wordnet_here
    ->  must('needed: WordNet''s gloss is the answer', T1, 'A calculator is an expert at calculation.'),
        must('model calls', C1, 0)
    ;   show('WordNet', not_there)
    ),
    answer_set(model, off),
    answer_question(english, 'What is a calculator?', _, answer(_, _, _, stats(C2, _))),
    must('off: model calls', C2, 0),
    answer_set(model, enrich).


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
