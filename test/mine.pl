%% library(reasoning/mine) -- what a sentence does, read from its IR, and
%% the actions it asks for (since 1.217.0).
%%
%%     cocolog -s test/mine.pl        from this repository's root
%%
%% tools/mine/measure.pl mines every IR of the two sets (23 335, a few
%% seconds); this case holds each rule to a sentence, a result said to the
%% letter, the shapes an IR can take, a text of several sentences, the
%% other languages, and every 25th line of the corpus.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).

main :-
    typology_load(english),
    forall(member(S, [tables, statements, questions, commands, social, forms_1218, said, shapes,
                      sentences, context, windows, languages, corpus]), once(S)),
    checks_done.

%% Every act is of a family the table has, every action of the table has a
%% sentence of its own.
tables :-
    section('the tables'),
    mine_families(Fs), mine_acts(As), mine_actions(Xs),
    findall(A, ( member(A-F-_, As), \+ memberchk(F-_, Fs) ), Bad),
    check('every act has a family', Bad, []),
    length(Fs, NF), length(As, NA), length(Xs, NX),
    check('families, acts, actions', NF-NA-NX, 10-45-28),
    ( mine_family(ask_feasibility, F1) -> true ; F1 = none ),
    check('the family of ask_feasibility', F1, question).

%% A row: the text, then the form, the family, the act and the first
%% action's name.
row(T, Form, Fam, Act, First) :-
    (   mine_text(english, T, R)
    ->  (   R = mined(Form0, Fam0, Act0, As, _)
        ->  ( As = [A|_] -> ( A = when(_, B) -> functor(B, N, _), First0 = when(N) ; functor(A, First0, _) ) ; First0 = none ),
            check(T, Form0-Fam0-Act0-First0, Form-Fam-Act-First)
        ;   check(T, R, mined)
        )
    ;   check(T, unread, Form-Fam-Act-First)
    ).

statements :-
    section('statements'),
    row('The dog sees the cat.', statement, tell, tell, store_fact),
    row('The dog does not see the cat.', statement, tell, deny, store_fact),
    row('A calculator is a device.', statement, tell, define, store_definition),
    row('Calculators are devices.', statement, tell, define, store_definition),
    row('Cooking is his forte.', statement, tell, tell, store_fact),
    row('Every man is mortal.', statement, tell, rule, store_rule),
    row('There is a doctor.', statement, tell, existence, store_fact),
    row('The dog barks because it is hungry.', statement, tell, reason, store_fact),
    row('A calculator can draw graphs.', statement, tell, ability, store_fact),
    row('It may rain.', statement, tell, possibility, store_fact),
    row('It can be physical or digital.', statement, tell, possibility, store_fact),
    row('The dog must bark.', statement, tell, obligation, store_fact),
    row('I need to go.', statement, tell, obligation, store_fact),
    row('You may go.', statement, tell, permit, store_fact),
    row('I want to go.', statement, tell, wish, record_wish),
    row('I will open the door.', statement, offer, commit, record_commitment),
    row('You should see a doctor.', statement, suggest, advise, consider),
    row('We should go.', statement, suggest, suggest, evaluate),
    row('You must open the door.', statement, order, order, perform),
    row('I want a coffee.', statement, request, ask_for, provide),
    row('I would like a room.', statement, request, ask_for, provide),
    row('I do not want a coffee.', statement, tell, deny, store_fact),
    row('I want you to open the door.', statement, request, request, perform).

questions :-
    section('questions'),
    row('Does the dog see the cat?', question(yes_no), question, ask_truth, verify),
    row('Is the claim true?', question(yes_no), question, ask_truth, check_truth),
    row('Is it possible?', question(yes_no), question, ask_possibility, check_possibility),
    row('Can it rain?', question(yes_no), question, ask_possibility, check_possibility),
    row('Can a calculator draw graphs?', question(yes_no), question, ask_feasibility, check_feasibility),
    row('Can we build a bridge?', question(yes_no), question, ask_feasibility, check_feasibility),
    row('Is the room available?', question(yes_no), question, ask_availability, check_availability),
    row('Do you have a room?', question(yes_no), question, ask_availability, check_availability),
    row('Should I go?', question(yes_no), question, ask_advice, evaluate),
    row('What is a calculator?', question(what), question, ask_definition, find_definition),
    row('Who sees the cat?', question(who), question, ask(person), find_answer),
    row('Where is the station?', question(where), question, ask(place), find_answer),
    row('When does the train leave?', question(when), question, ask(time), find_answer),
    row('Why does the dog bark?', question(why), question, ask(reason), find_answer),
    row('How does the dog bark?', question(how), question, ask(manner), find_answer),
    row('Which dog barks?', question(which), question, ask(choice), find_answer),
    row('Can you open the door?', question(yes_no), request, request, perform),
    row('Would you open the door?', question(yes_no), request, request, perform),
    row('May I go?', question(yes_no), request, ask_permission, check_permission),
    row('Can I go?', question(yes_no), request, ask_permission, check_permission),
    row('Shall I open the door?', question(yes_no), offer, offer, decide_offer),
    row('Shall we go?', question(yes_no), suggest, suggest, evaluate).

commands :-
    section('commands and requests'),
    row('Open the door.', command, order, order, perform),
    row('Open the door!', command, order, order, perform),
    row('Do not open the door.', command, order, prohibit, avoid),
    row('Please open the door.', command, request, request, perform),
    row('Help me.', command, request, request, perform),
    row('Let us go.', command, suggest, suggest, evaluate),
    row('Define calculator.', command, request, ask_explanation, find_definition),
    row('Explain the rule.', command, request, ask_explanation, find_explanation),
    row('Tell me what a calculator is.', command, request, ask_definition, find_definition),
    row('If it rains, take an umbrella.', command, order, order, when(perform)),
    mine_text(english, 'Open the door!', mined(_, _, _, _, Ns1)),
    check('`!\' is a note', Ns1, [exclaimed]),
    mine_text(english, 'Do not open the door, please.', mined(_, _, _, _, Ns2)),
    check('please and not', Ns2, [polite, neg]).

social :-
    section('greetings, thanks, phrases, exclamations'),
    row('Hello.', phrase, social, greet, reply),
    row('Good morning.', phrase, social, greet, reply),
    row('Thanks.', phrase, social, thank, reply),
    row('Thank you.', command, social, thank, reply),
    row('Sorry.', phrase, social, apologize, reply),
    row('I am sorry.', statement, social, apologize, reply),
    row('A musical evening.', phrase, mention, mention, note_topic),
    row('A clumsy apology.', phrase, mention, mention, note_topic),
    row('In direct sunlight.', phrase, mention, mention, note_topic),
    row('How dull the world is!', exclamation, exclaim, exclaim, note_feeling).

%% The forms the reader reads since 1.218.0 (the 1.217.0 not-done list),
%% and the acts that came with them.
forms_1218 :-
    section('the 1.218.0 forms'),
    row('How many dogs bark?', question(how_many), question, ask(quantity), find_answer),
    row('How much water does the boy drink?', question(how_much), question, ask(quantity), find_answer),
    row('Is there a doctor?', question(yes_no), question, ask_availability, check_availability),
    row('Will there be signage?', question(yes_no), question, ask_availability, check_availability),
    row('Is it true that the dog barks?', question(yes_no), question, ask_truth, verify),
    row('Is a calculator a device or a tool?', question(alternative), question, ask_alternative, find_answer),
    row('Is the dog small and a pet?', question(yes_no), question, ask_truth, verify),
    row('What does calculator mean?', question(what), question, ask_definition, find_definition),
    row('Hi.', interjection, social, greet, reply),
    row('Many thanks.', interjection, social, thank, reply),
    row('Thank you very much.', command, social, thank, reply),
    row('Oh.', interjection, exclaim, exclaim, note_feeling),
    row('The train should be late.', statement, tell, expect, store_fact),
    row('He should know the answer.', statement, tell, expect, store_fact),
    row('The dog ought to be quiet.', statement, tell, expect, store_fact),
    row('The train will leave.', statement, tell, predict, store_fact),
    row('It will rain.', statement, tell, predict, store_fact),
    row('I will open the door.', statement, offer, commit, record_commitment),
    mine_text(english, 'Is a calculator a device or a tool?', R1), mine_say(R1, T1),
    check('the choices said', T1,
          'Form: a question with choices.\nFunction: It asks a question. It asks which of the choices it names is true.\nActions:\n  1. Find the choice that answers: Is a calculator a device or a tool?\n  2. Find whether this is true: A calculator is a device.\n  3. Find whether this is true: A calculator is a tool.').

%% Results said to the letter: the IRs in them written by the writer, and
%% level 2's query where it has one.
said :-
    section('said'),
    mine_text(english, 'Can you open the door?', R1), mine_say(R1, T1),
    check('a request in the form of a question', T1,
          'Form: a yes/no question.\nFunction: It makes a request. It asks the listener to do something.\nActions:\n  1. Do this: Open the door.\n  2. Check whether this is feasible: You can open the door.\nNotes: its function is not the function of its form.'),
    mine_text(english, 'Who sees the cat?', R2), mine_say(R2, T2),
    check('a question word, and the query that answers it', T2,
          'Form: a question with `who\'.\nFunction: It asks a question. It asks for a person.\nActions:\n  1. Find the person that answers: Who sees the cat?\n  2. Run this Cocolog query: ?- see(A, the(cat)).'),
    mine_text(english, 'What is a calculator?', R3), mine_say(R3, T3),
    check('a definition asked', T3,
          'Form: a question with `what\'.\nFunction: It asks a question. It asks what something is.\nActions:\n  1. Find the definition of a calculator.'),
    mine_text(english, 'If it rains, take an umbrella.', R4), mine_say(R4, T4),
    check('a command under a condition', T4,
          'Form: a command.\nFunction: It gives an order. It tells the listener to do something.\nActions:\n  1. When this is true: It rains. -- then: Do this: Take an umbrella.\nNotes: under a condition.').

%% The shapes an IR can take: several parts, a subordinate clause alone, a
%% conjunction first, an interjection, a variable, a shape no rule knows.
shapes :-
    section('the shapes'),
    S = clause(see, present, pos, np(dog, sg, def, []), np(cat, sg, def, [])),
    Q = question(S),
    mine_ir(and([S, Q]), R1),
    (   R1 = several(and, [mined(_, tell, tell, _, _), mined(_, question, ask_truth, _, _)])
    ->  check('and: each part its own', ok, ok) ; check('and: each part its own', R1, several) ),
    mine_ir(text([S, S]), R2),
    ( R2 = several(text, [_, _]) -> check('a text of two', ok, ok) ; check('a text of two', R2, several) ),
    mine_ir(sub(if, none, S), R3),
    ( R3 = mined(statement, tell, tell, _, [sub(if)]) -> check('a subordinate clause alone', ok, ok)
    ; check('a subordinate clause alone', R3, mined) ),
    mine_ir(lead(but, Q), R4),
    ( R4 = mined(question(yes_no), question, ask_truth, _, _) -> check('a conjunction first', ok, ok)
    ; check('a conjunction first', R4, mined) ),
    mine_ir(intj(oh, S), R5),
    ( R5 = mined(_, tell, tell, _, [interjection(oh)]) -> check('an interjection', ok, ok)
    ; check('an interjection', R5, mined) ),
    mine_ir(_, R6), check('a variable', R6, mined(unknown, unknown, unknown, [], [])),
    mine_ir(foo(bar), R7), check('a shape no rule knows', R7, mined(unknown, unknown, unknown, [], [])),
    mine_counts([S, S, Q, and([S, Q])], C), check('the counts', C, [tell-tell-3, question-ask_truth-2]).

%% A text cut into its sentences, each mined; one the reader cannot read is
%% unread.
sentences :-
    section('a text of several sentences'),
    mine_sentences(english, 'A calculator is a device. Can a calculator draw graphs? Hello. It holds for Frobnicate, A and B, quux!', Rs),
    findall(S-A, ( member(S-R, Rs), ( R = mined(_, _, A, _, _) -> true ; A = R ) ), Got),
    check('four sentences', Got,
          ['A calculator is a device.'-define, 'Can a calculator draw graphs?'-ask_feasibility,
           'Hello.'-greet, 'It holds for Frobnicate, A and B, quux!'-unread]).

%% A text's sentences read together (since 1.218.0): a pronoun is the noun
%% it refers back to, an answer names its question.
context :-
    section('a text read together'),
    mine_sentences(english, 'A calculator is a device. It can draw graphs. Does the dog bark? Yes. Who sees the cat? The dog sees the cat. Open the door!', Rs),
    findall(S-A-N, ( member(S-R, Rs), R = mined(_, _, A, _, N) ), Got),
    check('seven sentences', Got,
          ['A calculator is a device.'-define-[],
           'It can draw graphs.'-ability-[tense(modal(can))],
           'Does the dog bark?'-ask_truth-[],
           'Yes.'-answer-[answers('Does the dog bark?')],
           'Who sees the cat?'-ask(person)-[],
           'The dog sees the cat.'-tell-[answers('Who sees the cat?')],
           'Open the door!'-order-[exclaimed]]),
    mine_text(english, 'It can draw graphs.', mined(_, _, A1, _, _)),
    check('`it\' alone is no agent', A1, possibility).

%% Where the whole text does not read within its budget, each sentence is
%% read with the two before it, else the one before it (since 1.220.0).
windows :-
    section('a text read in windows'),
    T = 'A calculator is a device. The dog barks. It can draw graphs.',
    b_setval('$mn_text_budget', 1000),
    mine_sentences(english, T, Rs1),
    findall(A, member(_-mined(_, _, A, _, _), Rs1), As1),
    check('the whole text over its budget: the third with the two before it', As1, [define, tell, ability]),
    b_setval('$mn_window_budget', 1000),
    mine_sentences(english, T, Rs2),
    findall(A, member(_-mined(_, _, A, _, _), Rs2), As2),
    check('every window over its budget: each sentence alone', As2, [define, tell, possibility]),
    nb_delete('$mn_text_budget'), nb_delete('$mn_window_budget').

%% The IR is the same for every language, so a question or a statement of
%% another language is mined by the same rules.
languages :-
    section('the other languages'),
    forall(member(L, [spanish, italian, french, german, persian]), typology_load(L)),
    forall(member(L-T-Act, [spanish-'¿Quién ve al perro?'-ask(person),
                            spanish-'¿Ve el niño al perro?'-ask_truth,
                            italian-'Chi vede il cane?'-ask(person),
                            french-'Est-ce que le garçon voit le chien?'-ask_truth,
                            german-'Wer sieht den Hund?'-ask(person),
                            italian-'Apri la porta.'-order,
                            italian-'Non aprire la porta.'-prohibit,
                            spanish-'Abre la puerta.'-order,
                            french-'Regarde le chien.'-order,
                            german-'Betrachte den Hund nicht.'-prohibit,
                            persian-'سگ را ببین.'-order,
                            persian-'پسر سگ را می‌بیند.'-tell,
                            spanish-'No abras la puerta.'-prohibit,
                            italian-'Guarda il cane.'-order,
                            italian-'Vedilo.'-order,
                            french-'Regarde-le.'-order,
                            german-'Sieh den Hund.'-order]),
           (   ( mine_text(L, T, mined(_, _, A, _, _)) -> true ; A = unread ),
               format(atom(Lb), '~w: ~w', [L, T]), check(Lb, A, Act) )).

%% Every 25th line of the corpus: a family that is known, and actions of
%% the table.
corpus :-
    section('the corpus, every 25th line'),
    read_file_to_codes('lexicon/prose-read.tsv', Cs), atom_codes(Text, Cs),
    atomic_list_concat(Ls, '\n', Text),
    findall(IR, ( nth1(I, Ls, L), I mod 25 =:= 1, L \== '',
                  atomic_list_concat([_, A|_], '\t', L), catch(term_to_atom(IR, A), _, fail) ), IRs),
    length(IRs, N),
    mine_actions(Xs),
    findall(IR, ( member(IR, IRs), mine_ir(IR, R), \+ known(R, Xs) ), Bad),
    length(Bad, NB),
    format(atom(Lb), '~d lines: a known family, actions of the table', [N]),
    check(Lb, NB, 0).

known(several(_, Rs), Xs) :- !, forall(member(R, Rs), known(R, Xs)).
known(mined(_, F, _, As, _), Xs) :-
    F \== unknown,
    forall(member(A, As), ( ( A = when(_, B) -> functor(B, N, Ar) ; functor(A, N, Ar) ), memberchk(N/Ar-_, Xs) )).
