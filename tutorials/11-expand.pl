%% The reasoning tutorial 11 -- library(reasoning/expand): each action a
%% sentence asks for, handed to the tools that take it.
%%
%% TIER 2: `use_module(library(reasoning/expand))', from expand.pl, over
%% library(reasoning/mine) (lesson 10), library(reasoning/logic) (lesson
%% 07) and library(reasoning/typology) (lesson 06). No model is called: the
%% model tool is off unless a program turns it on.
%%
%%     cocolog -s tutorials/11-expand.pl
%%
%% THE MINER SAYS WHAT TO DO; THE EXPANDER DOES IT. Lesson 10 gave each
%% sentence its actions: keep a fact, find whether a claim is true, find the
%% definition of a noun, do what a command says. The expander hands each
%% action to EVERY TOOL THAT TAKES IT, calls each of them, and gathers all
%% their results: a knowledge base that keeps level 2's clauses and proves
%% claims against them, WordNet's nouns, an agenda of what is asked to be
%% done, a model (when a program turns it on), and any tool a program
%% registers. Since 1.221.0 a fact also says what it holds inside (`The
%% dog barked yesterday.' says that the dog barked), `where', `when', `how'
%% and `why' are answered from the adjuncts kept, and a number tool works
%% out sums said in words. Since 1.222.0 a clock tool tells the date and
%% the time, and WordNet's verbs, adjectives, adverbs, instances and parts
%% are asked too. Since 1.223.0 a do tool does a command through a
%% program's handler for its verb, and a model's reply is read back and
%% checked against the knowledge base. Since 1.224.0 the results of one
%% action are merged into one (the tools agree, or the more trusted wins
%% a dispute), a new fact that disagrees with a kept one revises the
%% knowledge base, and the questions of an earlier text can be asked
%% again.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).

main :-
    typology_load(english),
    keep_and_prove,
    answers,
    conditions,
    wordnet,
    own_tool,
    said,
    beside_itself,
    numbers,
    clock,
    wordnet_more,
    doing,
    integrity,
    format("~ndone~n", []).

%% The outcomes of one action of a text's last sentence, by tool.
outcomes(Text, I, Rs) :-
    expand_text(english, Text, Out),
    last(Out, _-sentence(_, _, _, Xs, _)),
    nth1(I, Xs, expanded(_, Rs)).

%% 1. KEEP, THEN PROVE. A statement's clauses go into the knowledge base
%% (level 2's Cocolog); a question after it is proved against them. A
%% generic claim is a rule, and a question of it is proved for a new
%% individual that has the rule's body.
keep_and_prove :-
    expand_reset,
    outcomes('A calculator is a device.', 1, R1),
    must('the definition kept as a rule, its other readings apart', R1,
         [kb-done([stored('device(A) :- calculator(A).'), alternative('calculator(a(calculator)).'),
                   alternative('device(a(calculator)).')])]),
    outcomes('Is a calculator a device?', 1, R2),
    (   memberchk(kb-found([proved(T2, rule(_))]), R2) -> true ; T2 = R2 ),
    must('proved for any calculator', T2, 'A calculator is a device.'),
    outcomes('The dog does not bark. Does the dog bark?', 1, R3),
    (   memberchk(kb-false([disproved(T3, _)]), R3) -> true ; T3 = R3 ),
    must('a denial kept makes the claim false', T3, 'The dog barks.').

%% 2. ANSWERS. A question word's query (level 2) runs against the
%% knowledge base, each answer written in English; `how many' counts them.
answers :-
    expand_reset,
    outcomes('The dog sees the cat. Who sees the cat?', 1, R1),
    must('who', R1, [kb-found([answer('see(the(dog), the(cat)).', 'The dog sees the cat.')])]),
    outcomes('The dog barks. How many dogs bark?', 1, R2),
    (   memberchk(kb-found([count(N2, _)|_]), R2) -> true ; N2 = R2 ),
    must('how many', N2, 1).

%% 3. A CONDITION WAITS. `If it rains, take an umbrella.' puts its action
%% aside; the fact that makes the condition true fires it, and the agenda
%% keeps what is to be done.
conditions :-
    expand_reset,
    outcomes('If it rains, take an umbrella.', 1, R1),
    must('waiting', R1, [expander-waiting('It rains.')]),
    outcomes('It rains.', 1, _),
    expand_agenda(A),
    must('fired: on the agenda', A, [item(3, perform, 'Take an umbrella.')]).

%% 4. WORDNET. The senses of a noun, and a kind found up its hypernyms
%% (where WordNet's files are there: wordnet/ in this repository, or
%% expand_set(wordnet, Dir)).
wordnet :-
    expand_reset,
    expand_get(wordnet, Dir),
    (   atom_concat(Dir, '/index.noun', F), exists_file(F)
    ->  outcomes('Is a calculator a device?', 1, R),
        (   memberchk(wordnet-found([is_a(calculator, device, P)]), R) -> true ; P = R ),
        must('a calculator is a machine, a machine a device', P, [calculator, machine, device])
    ;   show('WordNet', not_there)
    ).

%% 5. A PROGRAM'S OWN TOOL. It says which actions it takes (a list of
%% Name/Arity, or a test) and is called with each of them; its results are
%% gathered with the others'.
own_tool :-
    expand_reset,
    expand_register(timetable, [find_answer/2], timetable, 'the trains'' times'),
    outcomes('When does the train leave?', 1, R),
    expand_unregister(timetable),
    must('the knowledge base and the timetable both asked', R,
         [kb-none(not_known), timetable-found([answer(noon, 'It leaves at noon.')]),
          merged-answers([answer('It leaves at noon.', [timetable])])]).

timetable(find_answer(time, _), found([answer(noon, 'It leaves at noon.')])).

%% 6. SAID. expand_say/2 says every result in English.
said :-
    expand_reset,
    expand_unregister(wordnet),
    expand_text(english, 'Hello. I want a coffee.', Out),
    expand_enable(wordnet),
    expand_say(Out, T),
    must('said', T,
         'Hello.\n  greet: It greets.\n  1. Answer politely (greeting).\n     agenda: the reply: Hello.\nI want a coffee.\n  ask_for: It asks for a thing.\n  1. Give the speaker a coffee.\n     agenda: on the agenda (provide): a coffee\n  2. Check the availability of a coffee.\n     kb: nothing known proves it or its denial').


%% 7. WHAT A FACT SAYS BESIDE ITSELF (since 1.221.0). A fact with an adjunct
%% says the fact without it, a perfect says the past, and one name stands
%% for another the knowledge base says is the same. A question of where,
%% when, how or why is answered by the adjunct of that kind, written as a
%% phrase.
beside_itself :-
    expand_reset,
    outcomes('The dog barked yesterday. Did the dog bark?', 1, R1),
    (   memberchk(kb-found([proved(T1, _)]), R1) -> true ; T1 = R1 ),
    must('the fact without its adverb', T1, 'The dog barked.'),
    outcomes('When did the dog bark?', 1, R2),
    must('when', R2, [kb-found([answer('yesterday', yesterday)])]),
    expand_reset,
    outcomes('John is the boy. The boy sleeps in the garden. Where does John sleep?', 1, R3),
    (   R3 = [kb-found([answer(_, A3)])] -> true ; A3 = R3 ),
    must('where, John being the boy', A3, 'in the garden').

%% 8. NUMBERS (since 1.221.0). The number tool works out a sum, a
%% difference or a product of number words, and a statement of a false sum
%% is not kept.
numbers :-
    expand_reset,
    outcomes('What is five minus two?', 1, R1),
    (   memberchk(number-found([answer(_, T1)]), R1) -> true ; T1 = R1 ),
    must('worked out', T1, 'Five minus two is three.'),
    outcomes('Two plus two is five.', 1, R2),
    (   R2 = [kb-false([disproved(_, number(E2))])] -> true ; E2 = R2 ),
    must('a false sum, refused', E2, '4, not 5').


%% 9. THE CLOCK (since 1.222.0). The date and the time of day, from the
%% system's clock; here from a stamp the lesson gives, in the UTC zone, so
%% the answer is the same whenever the lesson runs.
clock :-
    expand_reset,
    expand_set(clock, 1796659200.0), expand_set(zone, 'UTC'),
    outcomes('What is the date?', 1, R1),
    (   memberchk(clock-found([answer(_, T1)]), R1) -> true ; T1 = R1 ),
    must('the date', T1, 'The date is 7 December 2026.'),
    outcomes('Is it Friday?', 1, R2),
    (   memberchk(clock-false([disproved(_, clock(D2))]), R2) -> true ; D2 = R2 ),
    must('not Friday: the clock says', D2, monday),
    expand_set(clock, now), expand_set(zone, local).

%% 10. MORE OF WORDNET (since 1.222.0). A name is an instance of a kind,
%% and a thing is a part of another where a kind of the whole has it as a
%% part.
wordnet_more :-
    expand_reset,
    expand_get(wordnet, Dir),
    (   atom_concat(Dir, '/index.noun', F), exists_file(F)
    ->  outcomes('Is Paris a city?', 1, R1),
        (   memberchk(wordnet-found([instance_of(_, _, P1)]), R1) -> true ; P1 = R1 ),
        must('Paris, an instance of a capital, a capital a city', P1, [paris, national_capital, city]),
        outcomes('Is a wheel a part of a car?', 1, R2),
        (   memberchk(wordnet-found([part_of(_, _, P2, M2)]), R2) -> true ; P2 = R2, M2 = R2 ),
        must('a car is a motor vehicle, which has car wheels', P2-M2, [car, motor_vehicle]-car_wheel)
    ;   show('WordNet', not_there)
    ).

%% 11. DOING (since 1.223.0). A program gives a handler for a verb; a
%% command of that verb is done by it and kept as done, and a command an
%% earlier sentence forbids is not done.
doing :-
    expand_reset,
    expand_handle(open, opener),
    outcomes('Open the door.', 1, R1),
    (   memberchk(do-done([performed(_, S1)|_]), R1) -> true ; S1 = R1 ),
    must('done by the handler', S1, 'The door is open.'),
    outcomes('Did you open the door?', 1, R2),
    (   memberchk(kb-found([proved(T2, _)]), R2) -> true ; T2 = R2 ),
    must('and known as done', T2, 'You opened the door.'),
    outcomes('Do not open the window. Open the window.', 1, R3),
    (   memberchk(do-X3, R3) -> true ; X3 = R3 ),
    must('forbidden, so not done', X3, false([prohibited('Open the window.')])),
    expand_unhandle(open).

opener(_, 'The door is open.').

%% 12. INTEGRITY (since 1.224.0). Where two tools or more take one action,
%% their results are merged into one more result, `merged'. A new fact
%% that disagrees with a kept one withdraws the older (`revised'), and
%% expand_revise/2 asks an earlier text's questions again.
integrity :-
    expand_reset,
    outcomes('Two plus two is four.', 2, R1),
    (   memberchk(merged-M1, R1) -> true ; M1 = R1 ),
    must('the knowledge base and the number tool agree', M1, agreed(true, [kb, number], [])),
    expand_text(english, 'The dog does not bark. Does the dog bark?', Out),
    outcomes('The dog barks.', 2, R2),
    (   memberchk(revised-O2, R2) -> true ; O2 = R2 ),
    must('the older fact withdrawn', O2, done([withdrawn('is_not(bark(the(dog))).', older)])),
    expand_revise(Out, Cs),
    findall(S-W-N, ( member(changed(S, A, W, N), Cs), A = verify(_) ), V3),
    must('the earlier question, asked again', V3, ['Does the dog bark?'-false-true]).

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
