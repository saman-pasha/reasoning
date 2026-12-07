%% The reasoning tutorial 10 -- library(reasoning/mine): what a sentence
%% does, and the actions it asks for.
%%
%% TIER 2: `use_module(library(reasoning/mine))', from mine.pl, over
%% library(reasoning/typology) (lesson 06) and library(reasoning/logic)
%% (lesson 07). Clauses only: no model, no store.
%%
%%     cocolog -s tutorials/10-mine.pl
%%
%% A SENTENCE HAS A FORM AND A FUNCTION. The form is its shape: a
%% statement, a question, a command. The function is what the speaker
%% wants: to tell, to ask, to order, to request, to suggest, to offer.
%% `Can you open the door?' has the form of a question and the function of
%% a request. The miner reads both from the sentence's IR, and gives the
%% actions a program can take: find a definition, check whether an action
%% is feasible, check whether a thing is available, find whether a claim
%% is true, do what the command says.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).

main :-
    typology_load(english),
    form_and_function,
    questions,
    commands,
    statements,
    a_text,
    context,
    other_languages,
    said,
    format("~ndone~n", []).

%% 1. FORM AND FUNCTION. A result is mined(Form, Family, Act, Actions,
%% Notes): the family is what the sentence does in a word, the act the
%% finer kind.
form_and_function :-
    mine_text(english, 'Can you open the door?', mined(F1, Fam1, Act1, _, Ns1)),
    must('the form', F1, question(yes_no)),
    must('the family and the act', Fam1-Act1, request-request),
    must('the note: the form is not the function', Ns1, [indirect]),
    mine_text(english, 'Does the dog see the cat?', mined(F2, Fam2, _, _, _)),
    must('a question that asks', F2-Fam2, question(yes_no)-question).

%% 2. A QUESTION'S ACTIONS. The modal verb, the subject's person and the
%% predicate's adjective say what to check; a question word says what to
%% find. Each action's argument is an IR.
questions :-
    first_action('What is a calculator?', A1),
    must('a definition', A1, find_definition(np(calculator, sg, indef, []))),
    first_action('Can a calculator draw graphs?', A2),
    must('a feasibility', A2,
         check_feasibility(clause(draw, modal(can), pos, np(calculator, sg, indef, []),
                                  np(graph, pl, indef, [])))),
    first_action('Is the room available?', A3),
    must('an availability', A3, check_availability(np(room, sg, def, []))),
    first_action('Is it possible?', A4),
    must('a possibility', A4, check_possibility(copula(present, pos, pron(3, sg, n), adj([possible])))),
    mine_text(english, 'Does the dog see the cat?', mined(_, _, _, As5, _)),
    must('the truth: verify it, and level 2\'s query finds it', As5,
         [verify(clause(see, present, pos, np(dog, sg, def, []), np(cat, sg, def, []))),
          query('?- see(the(dog), the(cat)).')]),
    mine_text(english, 'May I go?', mined(_, _, Act6, _, _)),
    must('permission', Act6, ask_permission).

%% 3. COMMANDS AND REQUESTS. `please' makes an order a request; `not' an
%% order to avoid; `Let us' a suggestion.
commands :-
    mine_text(english, 'Please open the door.', mined(_, Fam1, _, _, Ns1)),
    must('please', Fam1-Ns1, request-[polite]),
    mine_text(english, 'Do not open the door.', mined(_, _, Act2, [avoid(C2)], _)),
    must('not', Act2, prohibit),
    C2 = clause(V2, T2, P2, _, O2),
    must('the action to avoid, a command of its own', V2-T2-P2-O2,
         open-imperative-pos-np(door, sg, def, [])),
    mine_text(english, 'Let us go.', mined(_, Fam3, _, _, _)),
    must('let us', Fam3, suggest).

%% 4. STATEMENTS tell, and the actions keep what they tell and check it
%% against what is known.
statements :-
    mine_text(english, 'A calculator is a device.', mined(_, _, Act1, [A1|_], _)),
    must('a definition told', Act1, define),
    must('kept as a definition', A1,
         store_definition(copula(present, pos, np(calculator, sg, indef, []), np(device, sg, indef, [])))),
    mine_text(english, 'Every man is mortal.', mined(_, _, Act2, _, _)),
    must('a rule', Act2, rule),
    mine_text(english, 'I would like a room.', mined(_, Fam3, Act3, _, _)),
    must('a statement that asks for a thing', Fam3-Act3, request-ask_for).

%% 5. A TEXT of several sentences is cut after `.', `?' and `!', and each
%% sentence is mined; one the reader cannot read is unread.
a_text :-
    mine_sentences(english, 'A calculator is a device. Can a calculator draw graphs?', Rs),
    findall(A, member(_-mined(_, _, A, _, _), Rs), Acts),
    must('two sentences, two acts', Acts, [define, ask_feasibility]).

%% 6. CONTEXT (since 1.218.0): the sentences of a text are read together,
%% so `It' after `A calculator is a device.' is the calculator, an agent
%% (an ability, where `It can draw graphs.' alone is a possibility), and
%% an answer names the question it answers.
context :-
    mine_sentences(english, 'A calculator is a device. It can draw graphs. Does it draw maps? Yes.', Rs),
    findall(A-Ns, member(_-mined(_, _, A, _, Ns), Rs), Got),
    must('four sentences in their context', Got,
         [define-[], ability-[tense(modal(can))], ask_truth-[], answer-[answers('Does it draw maps?')]]),
    mine_text(english, 'How many dogs bark?', mined(_, _, Act2, _, _)),
    must('how many asks for a quantity', Act2, ask(quantity)),
    mine_text(english, 'Is a calculator a device or a tool?', mined(_, _, Act3, As3, _)),
    length(As3, N3),
    must('choices: find the one that is true, and verify each', Act3-N3, ask_alternative-3),
    mine_text(english, 'It will rain.', mined(_, _, Act4, _, _)),
    must('will with no speaker predicts', Act4, predict).

%% 7. OTHER LANGUAGES (since 1.220.0): the IR is the same for every
%% language, so a command of each is mined by the same rules: a Spanish
%% denied command in the subjunctive, an Italian command of a verb in -are,
%% a clitic after a command's verb, a German strong command.
other_languages :-
    forall(member(L, [spanish, italian, french, german]), typology_load(L)),
    findall(L-T-A, ( member(L-T, [spanish-'No abras la puerta.', italian-'Guarda il cane.',
                                   italian-'Vedilo.', french-'Regarde-le.', german-'Nimm den Apfel.']),
                     mine_text(L, T, mined(_, _, A, _, _)) ), Got),
    must('five commands', Got,
         [spanish-'No abras la puerta.'-prohibit, italian-'Guarda il cane.'-order,
          italian-'Vedilo.'-order, french-'Regarde-le.'-order, german-'Nimm den Apfel.'-order]).

%% 8. SAID: a result in English, the IRs in it written by the writer.
said :-
    mine_text(english, 'Can a calculator draw graphs?', R),
    mine_say(R, Text),
    must('said', Text,
         'Form: a yes/no question.\nFunction: It asks a question. It asks whether an action can be done.\nActions:\n  1. Check whether this is feasible: A calculator can draw graphs.').

first_action(Text, A) :- mine_text(english, Text, mined(_, _, _, [A|_], _)).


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
