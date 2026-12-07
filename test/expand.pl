%% library(reasoning/expand) -- each action of a mined sentence handed to
%% every tool that takes it, each tool called, all results gathered (since
%% 1.219.0).
%%
%%     cocolog -s test/expand.pl        from this repository's root
%%
%% The knowledge base's store and proofs, the conditions that wait, the
%% agenda and the replies, an answer to the question before it, WordNet
%% (skipped where its files are not there), the model tool through a stub
%% (no call is made), a program's own tool, a result said to the letter,
%% the knowledge base kept in a file, and a Spanish text. Since 1.221.0:
%% what a fact says beside itself, the other readings kept apart, where,
%% when, how and why answered, and the number tool; library(reasoning/
%% explain) is loaded beside, as one namespace holds both (1.219.0's
%% ex_conj/2 was explain.pl's name too). Since 1.222.0: the clock (at a
%% stamp the test gives, in UTC) and WordNet's four parts of speech, its
%% instances, its parts and its senses by topic. Since 1.223.0: the do
%% tool and its handlers, a command an avoid forbids, a generic claim its
%% generic denial disproves, and the model's reply read back. Since
%% 1.224.0: integrity, sibling results merged, the knowledge base revised
%% where a new fact disagrees with a kept one, and earlier results asked
%% again.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/reason)).
:- use_module(library(reasoning/explain)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    typology_load(english),
    forall(member(S, [tools, kb, entailed, adjuncts, others, numbers, clock, doing, integrity, revision,
                      conditions, agenda, answers,
                      wordnet, wordnet_more,
                      model, program, said, files, languages]),
           ( expand_reset, once(S) )),
    checks_done.

%% The outcomes of one action of a text's last sentence, by tool.
last_outcomes(Text, I, Rs) :-
    expand_text(english, Text, Out),
    last(Out, _-sentence(_, _, _, Xs, _)),
    nth1(I, Xs, expanded(_, Rs)).

tools :-
    section('the tools'),
    expand_tools(T1), pairs_keys(T1, N1),
    check('the built-in tools, the model off', N1, [kb, number, clock, wordnet, agenda, do]),
    expand_set(model, on), expand_tools(T2), pairs_keys(T2, N2), expand_set(model, off),
    check('the model on', N2, [kb, number, clock, wordnet, agenda, do, model]),
    catch(expand_set(colour, red), E, true),
    ( nonvar(E), E = error(domain_error(expand_option, colour), _) -> R3 = refused ; R3 = E ),
    check('an option no tool has', R3, refused).

kb :-
    section('the knowledge base'),
    last_outcomes('A calculator is a device. Is a calculator a device?', 1, Rs1),
    ( memberchk(kb-found([proved(_, rule(_))]), Rs1) -> V1 = proved ; V1 = Rs1 ),
    check('a generic claim, proved for any individual of its rule', V1, proved),
    last_outcomes('The dog sees the cat. Who sees the cat?', 1, Rs2),
    check('a question word answered from a fact', Rs2,
          [kb-found([answer('see(the(dog), the(cat)).', 'The dog sees the cat.')])]),
    last_outcomes('The dog does not bark. Does the dog bark?', 1, Rs3),
    ( memberchk(kb-false([disproved('The dog barks.', fact('is_not(bark(the(dog))).'))]), Rs3) -> V3 = false ; V3 = Rs3 ),
    check('a denial disproves', V3, false),
    last_outcomes('The dog barks.', 2, Rs4),
    ( memberchk(kb-false([conflict(_, 'is_not(bark(the(dog))).')]), Rs4) -> V4 = conflict ; V4 = Rs4 ),
    check('a fact that disagrees with one kept', V4, conflict),
    last_outcomes('A cat barks. How many dogs bark?', 1, Rs5),
    ( memberchk(kb-found([count(N5, how_many)|_]), Rs5) -> true ; N5 = Rs5 ),
    check('how many: the dogs that bark, counted', N5, 1),
    last_outcomes('A calculator can draw graphs. Can a calculator draw graphs?', 1, Rs6),
    ( memberchk(kb-found([proved(_, fact(_))]), Rs6) -> V6 = feasible ; V6 = Rs6 ),
    check('feasible: some calculator can draw graphs', V6, feasible),
    last_outcomes('Does the cat sleep?', 1, Rs7),
    check('nothing known', Rs7, [kb-none(not_known)]),
    expand_kb(K),
    check('the clauses kept, each once', K,
          ['device(A) :- calculator(A).', 'see(the(dog), the(cat)).',
           'bark(the(dog)).', 'bark(A) :- cat(A).', 'calculator(a(calculator)).', 'graph(a(pl(graph))).',
           'can(draw(a(calculator), a(pl(graph)))).']).

%% A fact says the fact less its adjuncts, a perfect the past, one name what
%% another the knowledge base says is the same says, and a reason given
%% with because holds (since 1.221.0).
entailed :-
    section('what a fact says beside itself'),
    forall(member(N-T-Want,
                  [1-'The dog barked yesterday. Did the dog bark?'-past,
                   2-'The cat sleeps on the mat. Does the cat sleep?'-adjunct,
                   3-'The cat has slept. Did the cat sleep?'-perfect,
                   4-'John is the boy. John sees the cat. Does the boy see the cat?'-same,
                   5-'John is the boy. The boy sleeps in the garden. Does John sleep in the garden?'-same_deep,
                   6-'The dog barks because it is hungry. Is the dog hungry?'-reason,
                   7-'The dog barks because it is hungry. Does the dog bark?'-reason_main]),
           ( expand_reset, last_outcomes(T, 1, Rs),
             ( memberchk(kb-found([proved(_, _)]), Rs) -> V = Want ; V = Rs ),
             format(atom(L), 'proved: ~w (~w)', [T, N]), check(L, V, Want) )),
    expand_reset,
    last_outcomes('The dog barked yesterday. Did the cat bark?', 1, Rs8),
    check('a fact of another thing proves nothing', Rs8, [kb-none(not_known)]).

%% Where, when, how and why: the adjunct of the kind asked that holds the
%% question's clause, written as a phrase (since 1.221.0).
adjuncts :-
    section('where, when, how and why'),
    forall(member(T-Want,
                  ['The dog sleeps in the house. Where does the dog sleep?'-'in the house',
                   'The dog barked yesterday. When did the dog bark?'-yesterday,
                   'The cat sleeps on the mat at night. When does the cat sleep?'-'at night',
                   'The cat sleeps on the mat at night. Where does the cat sleep?'-'on the mat',
                   'The dog runs quickly. How does the dog run?'-quickly,
                   'The dog barks because it is hungry. Why does the dog bark?'-'because the dog is hungry',
                   'John is the boy. The boy sleeps in the garden. Where does John sleep?'-'in the garden']),
           ( expand_reset, last_outcomes(T, 1, Rs),
             ( Rs = [kb-found([answer(_, A)])] -> true ; A = Rs ),
             check(T, A, Want) )),
    expand_reset,
    last_outcomes('The dog runs quickly. Where does the dog run?', 1, Rs1),
    check('no adjunct of the kind asked', Rs1, [kb-none(not_known)]).

%% A statement's other readings, kept apart and tried where the first prove
%% nothing (since 1.221.0).
others :-
    section('the other readings'),
    last_outcomes('A cat purrs.', 1, Rs1),
    check('the rule kept, the individual''s facts apart', Rs1,
          [kb-done([stored('purr(A) :- cat(A).'), alternative('cat(a(cat)).'), alternative('purr(a(cat)).')])]),
    expand_kb(K1),
    check('the other readings are not the knowledge base', K1, ['purr(A) :- cat(A).']),
    last_outcomes('What purrs?', 1, Rs2),
    ( Rs2 = [kb-found([answer(C2, _)])] -> true ; C2 = Rs2 ),
    check('a question word answered by another reading', C2, 'purr(a(cat)).'),
    expand_reset,
    last_outcomes('What purrs?', 1, Rs3),
    check('the reset takes them', Rs3, [kb-none(not_known)]).

%% The number tool (since 1.221.0).
numbers :-
    section('the number tool'),
    last_outcomes('What is five minus two?', 1, Rs1),
    ( memberchk(number-X1, Rs1) -> true ; X1 = Rs1 ),
    check('a difference worked out', X1, found([answer(3, 'Five minus two is three.')])),
    last_outcomes('What is two plus three?', 1, Rs2),
    ( memberchk(number-found([answer(V2, _)]), Rs2) -> true ; V2 = Rs2 ),
    check('a sum worked out', V2, 5),
    last_outcomes('What is ten minus four plus two?', 1, R2b),
    ( memberchk(number-found([answer(V2b, T2b)]), R2b) -> true ; V2b = R2b, T2b = R2b ),
    check('a run of operators, from the left (since 1.225.0)', V2b-T2b, 8-'Ten minus four plus two is eight.'),
    last_outcomes('What is twelve plus thirty?', 1, R2c),
    ( memberchk(number-found([answer(_, T2c)]), R2c) -> true ; T2c = R2c ),
    check('an answer no noun of the template writes, a sentence still', T2c, 'Twelve plus thirty is forty-two.'),
    %% 1.226.0: times, divided by and the words of a decade and a unit
    forall(member(Q-Want, ['What is two times three?'-(6-'Two times three is six.'),
                           'What is two plus three times four?'-(14-'Two plus three times four is fourteen.'),
                           'What is seven plus thirty-five?'-(42-'Seven plus thirty-five is forty-two.'),
                           'What is ten divided by four?'-(2.5-'Ten divided by four is 2.5.')]),
           ( last_outcomes(Q, 1, Rq),
             ( memberchk(number-found([answer(Vq, Tq)]), Rq) -> true ; Vq = Rq, Tq = Rq ),
             atomic_list_concat(['worked out (since 1.226.0): ', Q], Lq),
             check(Lq, Vq-Tq, Want) )),
    last_outcomes('What is ten divided by zero?', 1, R2d),
    ( memberchk(number-O2d, R2d) -> true ; O2d = R2d ),
    check('a division by zero is no number', O2d, none(division_by_zero)),
    last_outcomes('What is ten divided by three?', 1, R2g),
    ( memberchk(number-found([answer(_, T2g)]), R2g) -> true ; T2g = R2g ),
    check('a quotient that is no whole number, six places at most', T2g, 'Ten divided by three is 3.333333.'),
    last_outcomes('Two plus two is four.', 2, Rs3),
    ( memberchk(number-found([proved(_, number(E3))]), Rs3) -> true ; E3 = Rs3 ),
    check('a sum that agrees', E3, '4 = 4'),
    last_outcomes('Two plus two is five.', 1, Rs4),
    ( Rs4 = [kb-false([disproved(_, number(E4))])] -> true ; E4 = Rs4 ),
    check('a false sum is not kept', E4, '4, not 5'),
    expand_kb(K5),
    check('the knowledge base keeps the true one alone', K5, ['four(plus(two, two)).']),
    last_outcomes('Nineteen times two is thirty-eight.', 2, R2e),
    ( memberchk(number-found([proved(_, number(E2e))]), R2e) -> true ; E2e = R2e ),
    check('a product that agrees, its number an adjective\'s word (since 1.226.0)', E2e, '38 = 38'),
    last_outcomes('Ten divided by two is four.', 1, R2f),
    ( R2f = [kb-false([disproved(_, number(E2f))])] -> true ; E2f = R2f ),
    check('a quotient that does not', E2f, '5, not 4'),
    %% 1.227.0: one, and a claim of equals
    last_outcomes('What is ninety-nine plus one?', 1, R2h),
    ( memberchk(number-found([answer(V2h, T2h)]), R2h) -> true ; V2h = R2h, T2h = R2h ),
    check('one, and a number past ninety-nine in digits (since 1.227.0)', V2h-T2h, 100-'Ninety-nine plus one is 100.'),
    last_outcomes('Four minus three equals one.', 2, R2i),
    ( memberchk(number-found([proved(_, number(E2i))]), R2i) -> true ; E2i = R2i ),
    check('a claim of equals that agrees', E2i, '1 = 1'),
    last_outcomes('Four minus three equals two.', 1, R2j),
    ( R2j = [kb-false([disproved(_, number(E2j))])] -> true ; E2j = R2j ),
    check('and one that does not', E2j, '1, not 2').

%% The clock (since 1.222.0), at 16:00 on Monday 7 December 2026, UTC (the
%% stamp and the zone the test sets).
clock :-
    section('the clock'),
    expand_set(clock, 1796659200.0), expand_set(zone, 'UTC'),
    forall(member(T-Want,
                  ['What is the date?'-'The date is 7 December 2026.',
                   'What is the time?'-'The time is 16:00.',
                   'What is the year?'-'The year is 2026.',
                   'What is the month?'-'The month is December.',
                   'What is the day?'-'The day is Monday.']),
           ( last_outcomes(T, 1, Rs),
             ( memberchk(clock-found([answer(_, A)]), Rs) -> true ; A = Rs ),
             check(T, A, Want) )),
    last_outcomes('What is today?', 1, Rs6),
    ( memberchk(clock-found([answer(C6, _)]), Rs6) -> true ; C6 = Rs6 ),
    check('today, its code', C6, today(monday, date(2026, 12, 7))),
    last_outcomes('Is it Monday?', 1, Rs7),
    ( memberchk(clock-found([proved(_, clock(D7))]), Rs7) -> true ; D7 = Rs7 ),
    check('is it Monday: the clock says so', D7, monday),
    last_outcomes('Is it Friday?', 1, Rs8),
    ( memberchk(clock-false([disproved(_, clock(D8))]), Rs8) -> true ; D8 = Rs8 ),
    check('is it Friday: the clock says Monday', D8, monday),
    expand_set(clock, now), expand_set(zone, local).

%% The do tool (since 1.223.0): a handler for a verb does its command, the
%% command is kept as done, an avoid forbids it, provide has its own.
doing :-
    section('the do tool'),
    expand_tools(T0), pairs_keys(T0, N0),
    check('a built-in tool', N0, [kb, number, clock, wordnet, agenda, do]),
    last_outcomes('Open the door.', 1, R1),
    check('no handler: it takes nothing', R1, [agenda-done([queued(perform, 'Open the door.')])]),
    expand_handle(open, test_open), expand_handle(provide, test_provide),
    last_outcomes('Open the door.', 1, R2),
    ( memberchk(do-X2, R2) -> true ; X2 = R2 ),
    check('done by the handler, then kept', X2,
          done([performed('Open the door.', 'The door is open.'), stored('past(open(you, the(door))).')])),
    last_outcomes('Did you open the door?', 1, R3),
    ( memberchk(kb-found([proved(_, _)]), R3) -> V3 = proved ; V3 = R3 ),
    check('what was done is known', V3, proved),
    last_outcomes('Do not open the window. Open the window.', 1, R4),
    ( memberchk(do-X4, R4) -> true ; X4 = R4 ),
    check('an avoid forbids it', X4, false([prohibited('Open the window.')])),
    last_outcomes('I want a coffee.', 1, R5),
    ( memberchk(do-X5, R5) -> true ; X5 = R5 ),
    check('provide, by its handler', X5, done([provided('a coffee', 'Here is a coffee.')])),
    expand_unhandle(open), expand_unhandle(provide),
    last_outcomes('Open the door.', 1, R6),
    ( memberchk(do-_, R6) -> V6 = R6 ; V6 = none ),
    check('the handlers taken away', V6, none),
    expand_reset,
    last_outcomes('A calculator is not a fish. Is a calculator a fish?', 1, R7),
    ( memberchk(kb-false([disproved(_, fact(D7))]), R7) -> true ; D7 = R7 ),
    check('a generic claim, its generic denial', D7, 'is_not(fish(A)) :- calculator(A).').

test_open(C, 'The door is open.') :- C = clause(open, _, _, _, np(door, _, _, _)), !.
test_open(_, 'It is open.').
test_provide(np(N, _, _, _), Said) :- format(atom(Said), 'Here is a ~w.', [N]).

%% Sibling results merged (since 1.224.0).
integrity :-
    section('integrity: sibling results merged'),
    last_outcomes('Two plus two is four.', 2, R1),
    ( memberchk(merged-M1, R1) -> true ; M1 = R1 ),
    check('a claim the tools agree on', M1, agreed(true, [kb, number], [])),
    expand_set(clock, 1796659200.0), expand_set(zone, 'UTC'),
    last_outcomes('What is the date?', 1, R2),
    ( memberchk(merged-M2, R2) -> true ; M2 = R2 ),
    check('an answer one tool gave, the others silent', M2, answers([answer('The date is 7 December 2026.', [clock])])),
    expand_register(almanac, [find_answer/2], test_almanac, 'a book of dates'),
    last_outcomes('What is the date?', 1, R3),
    ( memberchk(merged-M3, R3) -> true ; M3 = R3 ),
    check('an answer two tools gave, once, with both', M3,
          answers([answer('The date is 7 December 2026.', [clock, almanac])])),
    expand_unregister(almanac),
    expand_set(clock, now), expand_set(zone, local),
    expand_set(merge, off),
    last_outcomes('Two plus two is four.', 2, R4),
    ( memberchk(merged-_, R4) -> V4 = R4 ; V4 = none ),
    check('merge off', V4, none),
    expand_set(merge, on),
    expand_register(tally, [find_definition/1], test_tally, 'a second sum'),
    last_outcomes('What is two plus three?', 1, R4b),
    ( memberchk(merged-M4b, R4b) -> true ; M4b = R4b ),
    check('two tools, one number said two ways: one answer (since 1.225.0)', M4b,
          answers([answer('Two plus three is five.', [number, tally])])),
    expand_unregister(tally),
    expand_register(tally, [find_definition/1], test_tally_wrong, 'a wrong sum'),
    last_outcomes('What is two plus three?', 1, R4c),
    ( memberchk(merged-M4c, R4c) -> true ; M4c = R4c ),
    check('two numbers for one sum: disputed, the number tool trusted', M4c, disputed(5, [number], [tally])),
    expand_unregister(tally),
    expand_get(wordnet, Dir),
    (   atom_concat(Dir, '/index.noun', F), exists_file(F)
    ->  expand_reset,
        last_outcomes('Is a calculator a device?', 1, R5),
        ( memberchk(merged-M5, R5) -> true ; M5 = R5 ),
        check('true by one tool, the other silent', M5, agreed(true, [wordnet], [kb])),
        last_outcomes('A calculator is not a device. Is a calculator a device?', 1, R6),
        ( memberchk(merged-M6, R6) -> true ; M6 = R6 ),
        check('disputed: the knowledge base trusted over WordNet', M6, disputed(false, [kb], [wordnet]))
    ;   format("  SKIP integrity with WordNet: no index.noun in ~w~n", [Dir])
    ),
    expand_reset,
    expand_unregister(wordnet), expand_set(model, on),
    expand_register(glossary, [find_definition/1], test_glossary, 'a glossary'),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub(calculator, expand, 'A calculator is a fish.')),
    last_outcomes('A calculator is not a fish. What is a calculator?', 1, R7),
    ( memberchk(merged-M7, R7) -> true ; M7 = R7 ),
    retractall(reason_live_stub(_, _, _)),
    expand_unregister(glossary), expand_set(model, off), expand_enable(wordnet),
    check('a model reply the knowledge base disagrees with is no answer', M7,
          answers([answer('a small machine for calculations', [glossary]), refuted('A calculator is a fish.')])).

test_glossary(find_definition(_), found([definition(calculator, 1, 'a small machine for calculations')])).

test_almanac(find_answer(_, _), found([answer(date, 'The date is 7 December 2026.')])).
test_tally(find_definition(_), found([answer(5, 'Five.')])).
test_tally_wrong(find_definition(_), found([answer(6, 'Six.')])).

%% The knowledge base revised, and earlier results asked again (since
%% 1.224.0).
revision :-
    section('integrity: the knowledge base revised'),
    last_outcomes('The dog does not bark. The dog barks.', 2, R1),
    ( memberchk(revised-O1, R1) -> true ; O1 = R1 ),
    check('newest: the older fact withdrawn', O1, done([withdrawn('is_not(bark(the(dog))).', older)])),
    expand_kb(K1), check('the knowledge base keeps the new one', K1, ['bark(the(dog)).']),
    expand_reset, expand_set(revise, oldest),
    last_outcomes('The dog does not bark. The dog barks.', 2, R2),
    ( memberchk(revised-O2, R2) -> true ; O2 = R2 ),
    check('oldest: the new fact withdrawn', O2, done([withdrawn('bark(the(dog)).', newer)])),
    expand_kb(K2), check('the knowledge base keeps the old one', K2, ['is_not(bark(the(dog))).']),
    expand_reset, expand_set(revise, keep),
    last_outcomes('The dog does not bark. The dog barks.', 2, R3),
    ( memberchk(revised-O3, R3) -> true ; O3 = R3 ),
    check('keep: both kept', O3, none(kept_both)),
    expand_reset, expand_set(revise, newest),
    last_outcomes('The dog barked yesterday. The dog did not bark.', 2, R4),
    ( memberchk(revised-O4, R4) -> true ; O4 = R4 ),
    check('a conflict a fact entails: nothing withdrawn', O4, none(not_withdrawn)),
    expand_reset,
    expand_text(english, 'The dog does not bark. Does the dog bark?', Out5),
    expand_text(english, 'The dog barks.', _),
    expand_revise(Out5, Cs5),
    findall(S-W-N, member(changed(S, _, W, N), Cs5), V5),
    check('the earlier results asked again', V5,
          ['The dog does not bark.'-true-false, 'Does the dog bark?'-false-true,
           'Does the dog bark?'-false-['The dog barks.']]),
    expand_say_changes(Cs5, T5),
    check('the changes said', T5,
          'The dog does not bark. was true, now false\nDoes the dog bark? was false, now true\nDoes the dog bark? was false, now answered: The dog barks.').

conditions :-
    section('a condition that waits'),
    expand_text(english, 'If it rains, take an umbrella.', [_-sentence(_, _, _, [expanded(_, R1)], _)]),
    check('the condition is not known: the action waits', R1, [expander-waiting('It rains.')]),
    expand_agenda(A1),
    check('nothing on the agenda yet', A1, []),
    expand_text(english, 'It rains.', [_-sentence(_, _, _, [expanded(_, R2)|_], _)]),
    ( memberchk(kb-done([stored('rain(it).'), fired(expanded(perform(_), [agenda-done([queued(perform, T2)])]))]), R2) -> V2 = T2 ; V2 = R2 ),
    check('the fact that makes it true fires the action', V2, 'Take an umbrella.'),
    expand_agenda(A3),
    check('the agenda', A3, [item(3, perform, 'Take an umbrella.')]),
    expand_text(english, 'It rains.', [_-sentence(_, _, _, [expanded(_, R4)|_], _)]),
    check('a fact kept once, and a condition fired once', R4, [kb-done([known('rain(it).')])]).

agenda :-
    section('the agenda and the replies'),
    last_outcomes('Hello.', 1, R1),
    check('a greeting answered', R1, [agenda-done([reply('Hello.')])]),
    last_outcomes('Thanks.', 1, R2),
    check('a thanks answered', R2, [agenda-done([reply('You are welcome.')])]),
    last_outcomes('I want a coffee.', 1, R3),
    check('a thing asked for', R3, [agenda-done([queued(provide, 'a coffee')])]),
    last_outcomes('Do not open the door.', 1, R4),
    check('a prohibition: the action to avoid', R4, [agenda-done([queued(avoid, 'Open the door.')])]),
    last_outcomes('You should see a doctor.', 1, R5),
    check('advice to consider', R5, [agenda-done([queued(consider, 'You should see a doctor.')])]).

answers :-
    section('an answer to the question before it'),
    last_outcomes('Does the dog bark? Yes.', 1, R1),
    check('yes keeps the question''s claim', R1, [kb-done([stored('bark(the(dog)).')])]),
    last_outcomes('Is the room available? No.', 1, R2),
    check('no keeps its denial', R2, [kb-done([stored('is_not(available(the(room))).')])]),
    expand_reset,
    last_outcomes('Yes.', 1, R3),
    check('yes with no question before it', R3, [kb-none(no_question)]).

wordnet :-
    section('WordNet'),
    expand_get(wordnet, Dir),
    (   atom_concat(Dir, '/index.noun', F), exists_file(F)
    ->  last_outcomes('What is a calculator?', 1, R1),
        ( memberchk(wordnet-found(Ds), R1), memberchk(definition(calculator, 2, G), Ds) -> true ; G = R1 ),
        check('a noun''s senses, the second', G, 'a small machine that is used for mathematical calculations'),
        last_outcomes('Is a calculator a device?', 1, R2),
        ( memberchk(wordnet-found([is_a(calculator, device, P)]), R2) -> true ; P = R2 ),
        check('a kind of a kind, up the hypernyms', P, [calculator, machine, device]),
        last_outcomes('Is a calculator an animal?', 1, R3),
        ( memberchk(wordnet-O3, R3) -> true ; O3 = R3 ),
        check('no path up to it', O3, none(not_a_kind))
    ;   format("  SKIP WordNet: no index.noun in ~w~n", [Dir])
    ).

%% WordNet's other parts of speech, instances, parts and senses by topic
%% (since 1.222.0).
wordnet_more :-
    section('WordNet, its other parts'),
    expand_get(wordnet, Dir),
    (   atom_concat(Dir, '/index.verb', F), exists_file(F)
    ->  last_outcomes('What does run mean?', 1, R1),
        ( memberchk(wordnet-found(Ds1), R1) -> findall(S, member(definition(run, S, _), Ds1), Ss1) ; Ss1 = R1 ),
        check('a bare word: its noun and its verb senses', Ss1, [1, 2, 3, verb(1), verb(2), verb(3)]),
        last_outcomes('Is Paris a city?', 1, R2),
        ( memberchk(wordnet-found([instance_of(W2, city, P2)]), R2) -> true ; W2 = R2, P2 = R2 ),
        check('an instance, up its instance hypernym', W2-P2, 'Paris'-[paris, national_capital, city]),
        last_outcomes('Is a wheel a part of a car?', 1, R3),
        ( memberchk(wordnet-found([part_of(wheel, car, P3, M3)]), R3) -> true ; P3 = R3, M3 = R3 ),
        check('a part of a kind of the whole', P3-M3, [car, motor_vehicle]-car_wheel),
        last_outcomes('Does a car have a wheel?', 1, R4),
        ( memberchk(wordnet-found([part_of(wheel, car, _, _)]), R4) -> V4 = part ; V4 = R4 ),
        check('have: the same part', V4, part),
        last_outcomes('Is a wheel a part of a dog?', 1, R5),
        ( memberchk(wordnet-O5, R5) -> true ; O5 = R5 ),
        check('no part of a dog', O5, none(not_a_part)),
        last_outcomes('What is a mouse?', 1, R6),
        ( memberchk(wordnet-found([definition(mouse, S6, _)|_]), R6) -> true ; S6 = R6 ),
        check('alone: the first sense first', S6, 1),
        expand_reset,
        last_outcomes('The computer has a keyboard. What is a mouse?', 1, R7),
        ( memberchk(wordnet-found([definition(mouse, S7, _)|_]), R7) -> true ; S7 = R7 ),
        check('beside a computer: the device first', S7, 4)
    ;   format("  SKIP WordNet's other parts: no index.verb in ~w~n", [Dir])
    ).

model :-
    section('the model, through a stub'),
    last_outcomes('What is a calculator?', 1, R1),
    ( memberchk(model-_, R1) -> V1 = called ; V1 = not_called ),
    check('off: no model tool', V1, not_called),
    expand_set(model, on),
    retractall(reason_live_stub(_, _, _)),
    expand_unregister(wordnet),
    last_outcomes('What is a calculator?', 1, R2),
    check('on, with no key and no stub: nothing spent', R2, [model-none(no_model)]),
    assertz(reason_live_stub(calculator, expand, 'A calculator is a machine that does arithmetic.')),
    last_outcomes('What is a calculator?', 1, R3),
    ( R3 = [model-found([M3|C3])] -> true ; M3 = R3, C3 = R3 ),
    check('on, with a stub: its reply', M3, model('A calculator is a machine that does arithmetic.')),
    check('its sentence read back: not known', C3, [checked(not_known, 'A calculator is a machine that does arithmetic.')]),
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub(calculator, expand, 'A calculator is a fish. Hello.')),
    expand_unregister(model),
    last_outcomes('A calculator is not a fish.', 1, _),
    expand_enable(model),
    last_outcomes('What is a calculator?', 1, R4),
    ( R4 = [model-found([_|C4])] -> true ; C4 = R4 ),
    check('a reply the knowledge base denies', C4,
          [checked(disagrees, 'A calculator is a fish.'), checked(other, 'Hello.')]),
    retractall(reason_live_stub(_, _, _)),
    expand_set(model, off),
    expand_enable(wordnet).

program :-
    section('a program''s own tool'),
    expand_register(timetable, [find_answer/2], test_clock, 'the trains'' times'),
    expand_tools(T1), pairs_keys(T1, N1),
    check('registered after the built-in tools', N1, [kb, number, clock, wordnet, agenda, do, timetable]),
    last_outcomes('When does the train leave?', 1, R1),
    check('called beside the others, its results gathered', R1,
          [kb-none(not_known), timetable-found([answer(noon, 'It leaves at noon.')]),
           merged-answers([answer('It leaves at noon.', [timetable])])]),
    expand_register(broken, test_broken_takes, test_broken, 'a tool that raises'),
    last_outcomes('When does the train leave?', 1, R2),
    ( memberchk(broken-error(boom), R2) -> V2 = kept ; V2 = R2 ),
    check('a tool that raises is in the results', V2, kept),
    expand_unregister(broken), expand_unregister(timetable),
    expand_unregister(kb),
    last_outcomes('Who sees the cat?', 1, R3),
    check('a built-in tool turned off', R3, []),
    expand_enable(kb),
    catch(expand_register(kb, [verify/1], test_clock), E, true),
    ( nonvar(E), E = error(permission_error(register, expand_tool, kb), _) -> V4 = refused ; V4 = E ),
    check('a built-in tool''s name is not a program''s', V4, refused).

test_clock(find_answer(time, _), found([answer(noon, 'It leaves at noon.')])).
test_broken_takes(find_answer(_, _)).
test_broken(_, _) :- throw(boom).

said :-
    section('said'),
    expand_unregister(wordnet),
    expand_text(english, 'The dog sees the cat. Who sees the cat?', Out),
    expand_say(Out, T),
    expand_enable(wordnet),
    check('a text, said to the letter', T,
          'The dog sees the cat.\n  tell: It says that something is so.\n  1. Keep this as a fact: The dog sees the cat.\n     kb: kept: see(the(dog), the(cat)).\n  2. Check that this agrees with the known facts: The dog sees the cat.\n     kb: it agrees with the known facts\nWho sees the cat?\n  ask(person): It asks for a person.\n  1. Find the person that answers: Who sees the cat?\n     kb: an answer: The dog sees the cat.\n  2. Run this Cocolog query: ?- see(A, the(cat)).\n     kb: an answer: The dog sees the cat.').

files :-
    section('the knowledge base in a file'),
    scratch(Dir), atom_concat(Dir, '/kb.pl', F),
    expand_text(english, 'A calculator is a device. The dog sees the cat.', _),
    expand_kb_save(F),
    expand_reset,
    expand_kb(K0),
    check('empty after the reset', K0, []),
    expand_kb_load(F),
    expand_kb(K1),
    check('read back', K1, ['device(A) :- calculator(A).', 'see(the(dog), the(cat)).']),
    last_outcomes('Is a calculator a device?', 1, R2),
    ( memberchk(kb-found([proved(_, _)]), R2) -> V2 = proved ; V2 = R2 ),
    check('a rule read back proves', V2, proved),
    delete_file(F), delete_directory(Dir).

languages :-
    section('a Spanish text'),
    typology_load(spanish),
    expand_set(lang, spanish),
    expand_text(spanish, 'El perro ve al gato. ¿Quién ve al gato?', Out),
    expand_set(lang, english),
    last(Out, _-sentence(_, _, _, [expanded(_, R1)|_], _)),
    check('the answer written in Spanish', R1,
          [kb-found([answer('see(the(dog), the(cat)).', 'El perro ve al gato.')])]).
