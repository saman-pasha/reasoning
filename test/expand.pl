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
%% the knowledge base kept in a file, and a Spanish text.

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/expand)).
:- use_module(library(reasoning/reason)).

main :-
    forall(member(V, ['REASON_LIVE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY']), unsetenv(V)),
    typology_load(english),
    forall(member(S, [tools, kb, conditions, agenda, answers, wordnet, model, program, said, files, languages]),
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
    check('the built-in tools, the model off', N1, [kb, wordnet, agenda]),
    expand_set(model, on), expand_tools(T2), pairs_keys(T2, N2), expand_set(model, off),
    check('the model on', N2, [kb, wordnet, agenda, model]),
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
          ['device(A) :- calculator(A).', 'see(the(dog), the(cat)).', 'is_not(bark(the(dog))).',
           'bark(the(dog)).', 'bark(A) :- cat(A).', 'calculator(a(calculator)).', 'graph(a(pl(graph))).',
           'can(draw(a(calculator), a(pl(graph)))).']).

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
    check('on, with a stub: its reply', R3, [model-found([model('A calculator is a machine that does arithmetic.')])]),
    retractall(reason_live_stub(_, _, _)),
    expand_set(model, off),
    expand_enable(wordnet).

program :-
    section('a program''s own tool'),
    expand_register(clock, [find_answer/2], test_clock, 'the time of day'),
    expand_tools(T1), pairs_keys(T1, N1),
    check('registered after the built-in tools', N1, [kb, wordnet, agenda, clock]),
    last_outcomes('When does the train leave?', 1, R1),
    check('called beside the others, its results gathered', R1,
          [kb-none(no_logic), clock-found([answer(noon, 'It leaves at noon.')])]),
    expand_register(broken, test_broken_takes, test_broken, 'a tool that raises'),
    last_outcomes('When does the train leave?', 1, R2),
    ( memberchk(broken-error(boom), R2) -> V2 = kept ; V2 = R2 ),
    check('a tool that raises is in the results', V2, kept),
    expand_unregister(broken), expand_unregister(clock),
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
