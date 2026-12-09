%% library(reasoning/typology) -- a language as a filled template, and one
%% grammar that reads it into the IR and writes it from the IR.
%%
%%     cocolog -s test/typology.pl        from this repository's root

:- use_module('test/prelude.pl').
:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/translate)).

%% Each section runs ONCE: a red check makes checks_done/0 fail, and a
%% main written as one conjunction then backtracked into the sections'
%% choice points and ran the later ones again over a changed state (the
%% free language's rows asserted twice), a second report that was not
%% true.
main :-
    forall(member(L, [english, spanish, italian, persian, french, german]), typology_load(L)),
    forall(member(S, [choices, complete, written, round_trips, refused, marks, sounds,
                      copulas, adjuncts, meanings, questions, repairs, relatives, gaps, possessors, complements, negation_places,
                      question_words, answers, pronouns, echoes, french, references, live_topics,
                      french_questions, tenses, polite, german, reference_sentences, copula_tenses, other_tenses, negative_article, predicate_and, months, german_possessives, german_v2, german_dessen, german_object_first, bridge, english_coverage, english_topics, english_nouns, english_verbs, english_modifiers, coordination, coordination_same, coordination_inside, names, quantifiers, mass, subordinate, phrases, commands, noun_adpositions, prepositions, unsaid_subjects, noun_modifiers, adjective_phrases, graded_adjectives, adjectives_after_noun, capital_adjectives, of_bare_nouns, phrasal_verbs, infinitives, infinitive_places, infinitive_languages, passive, passive_places, object_complement, passive_languages, progressive, adjunct_first, grammar_words, modals, short_forms, existential, modified_mass, more_phrases, as_words, ones, article_names, two_objects, predeterminers, possessed_heads, comparatives, linking_verbs, every_words, long_words, such_words, reflexives, numbers_and_groups, hyphen_words, dash_words, particles, grading_words, unsaid_copula, small_words, but_words, more_grammar_words, gerund_places, commands_and_times, do_and_bare, copula_tails, clause_objects, parts_and_equals, adverbs_and_articles, chance_nouns, split_particles, joined_possessors, grades_and_denials, much_and_backs, plurals_and_phrases, rather_and_subordinators, participles_and_relatives, phrases_and_tails, joined_and_said, said_twice_and_denied, fought_and_asked, asked_and_measured, known_and_inside, now_and_alone, front_and_forms, that_and_same, how_and_enough, here_and_made, never_and_names, down_and_commands, than_and_denials, no_and_capitals, though_and_names, particles_and_ones, of_kinds, leads_and_times, the_and_among, nothing_and_there, what_to_do_and_waits, given_and_travelled, mine_and_has, test_score, where_and_till, than_clauses, near_and_participles, unsaid_before_sub, have_got, tough_infinitives, strand_reset, even_and_linking, idioms_and_measures, counts_and_subjects, time_objects, pronouns_and_participles, particles_and_plurals, grading_runs, late_adpositions_and_phrase_nouns, other_than_and_cold_turkey, own_and_numbers, joined_and_rather, have_and_if, degree_and_joined_infinitives, recip_and_progressive_questions, operators_and_old_words, number_operators, number_one, last_lines, mining_forms, commands_five, commands_1220,
                      word_tables, class_topics, reproduced, free_order,
                      incomplete,
                      blank_template]),
           once(S)),
    checks_done.

%% ---- the choices ----------------------------------------------------------------

choices :-
    section('every order of a level'),
    typology_choices(clause, C1), length(C1, N1),
    check('the clause has six orders', N1, 6),
    typology_choices(np, C2), length(C2, N2),
    check('the noun phrase has six orders', N2, 6),
    typology_languages(Ls),
    check('the six templates are loaded', Ls, [english, french, german, italian, persian, spanish]).

complete :-
    section('the six templates are complete'),
    forall(member(L, [english, spanish, italian, persian, french, german]),
           ( typology_check(L, M), atom_concat(L, ' lacks nothing', Label),
             check(Label, M, []) )).

%% ---- one IR, four sentences ---------------------------------------------------------

written :-
    section('one IR written in each language'),
    IR = clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, [black])),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR, T) ), Ts),
    check('each language in its own order and forms', Ts,
          [ english-'The boy sees the black dog.',
            spanish-'El niño ve al perro negro.',
            italian-'Il ragazzo vede il cane nero.',
            persian-'پسر سگ سیاه را می‌بیند.' ]),
    typology_translate(spanish, persian, 'Las niñas no vieron un libro rojo.', P2),
    check('Spanish into Persian: the article, the plural, the past, the negative', P2,
          'دخترها یک کتاب قرمز ندیدند.'),
    typology_translate(persian, english, 'پسرها سگ سیاه را دیدند.', E3),
    check('Persian into English: را is read as the definite object', E3,
          'The boys saw the black dog.'),
    typology_translate(english, italian, 'A small girl does not sleep.', I4),
    check('English into Italian: an intransitive clause', I4, 'Una ragazza piccola non dorme.').

%% ---- every clause of a sample, written and read back ---------------------------

sample_np(Nouns, Adjs, np(N, Num, Def, A)) :-
    member(N, Nouns), member(Num, [sg, pl]), member(Def, [def, indef]), member(A, Adjs).

sample_ir(clause(see, T, P, S, O)) :-
    member(T, [present, past]), member(P, [pos, neg]),
    sample_np([boy, girl], [[], [small]], S),
    sample_np([dog, girl, book], [[], [red]], O).
sample_ir(clause(sleep, T, P, S, none)) :-
    member(T, [present, past]), member(P, [pos, neg]),
    sample_np([boy, girl, mouse], [[], [small, red]], S).

round_trips :-
    section('every clause of a sample: written, and read back'),
    aggregate_all(count, sample_ir(_), N),
    format("   ~w clauses a language~n", [N]),
    forall(member(L, [english, spanish, italian, persian]),
           ( aggregate_all(count, ( sample_ir(IR), \+ round_trip(L, IR) ), Bad),
             atom_concat(L, ': each reads back as its own IR', Label),
             check(Label, Bad, 0) )),
    findall(R, typology_read(persian, 'پسرها می‌خوابند.', R), Rs),
    check('a reading the forms leave open is two readings: Persian has no definite article',
          Rs, [ clause(sleep, present, pos, np(boy, pl, def, []), none),
                clause(sleep, present, pos, np(boy, pl, indef, []), none) ]).

round_trip(L, IR) :-
    typology_write(L, IR, Text),
    once(typology_read(L, Text, IR)).

%% ---- what the template does not allow ----------------------------------------------

refused :-
    section('a sentence the template does not allow is not read'),
    forall(member(L-T-Why,
                  [ spanish-'Perro el ve al gato.'-'the article after the noun',
                    spanish-'Los perro ven al gato.'-'an article that does not agree',
                    spanish-'La niño duerme.'-'a gender that does not agree',
                    spanish-'La niña pequeño duerme.'-'an adjective that does not agree',
                    spanish-'Los niños ve al gato.'-'a verb that does not agree',
                    spanish-'El niño ve el perro.'-'an animate object with no personal a',
                    english-'The dog happy sleeps.'-'an English adjective after its noun',
                    english-'Cat the sleeps.'-'an English article after its noun',
                    persian-'پسر می‌بیند سگ را.'-'a Persian verb before its object',
                    italian-'Il ragazzo vede la cane.'-'an Italian article that does not agree' ]),
           ( yes_no(typology_read(L, T, _), R),
             atomic_list_concat([L, ': ', Why], Label),
             check(Label, R, no) )).

marks :-
    section('marks and contractions'),
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), np(girl, sg, indef, [])), S1),
    check('Spanish: a before an animate singular object', S1, 'El niño ve a una niña.'),
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), np(dog, pl, indef, [])), S2),
    check('Spanish: none before an animate plural indefinite object', S2, 'El niño ve perros.'),
    typology_read(spanish, 'El niño ve al perro.', R3),
    check('Spanish: al is read as a el', R3,
          clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))),
    typology_write(persian, clause(see, present, pos, np(boy, sg, def, []), np(book, sg, indef, [])), S4),
    check('Persian: no را after an indefinite object', S4, 'پسر یک کتاب می‌بیند.').

%% ---- forms chosen by sound (Phase 3) -------------------------------------------

sounds :-
    section('forms chosen by the next word and by the word''s own ending'),
    forall(member(L-IR-Want,
                  [ english-clause(eat, present, pos, np(boy, sg, def, []), np(apple, sg, indef, []))-'The boy eats an apple.',
                    english-clause(see, present, pos, np(boy, sg, def, []), np(university, sg, indef, []))-'The boy sees a university.',
                    english-clause(see, present, pos, np(boy, sg, def, []), np(hour, sg, indef, []))-'The boy sees an hour.',
                    italian-clause(see, present, pos, np(lawyer, sg, def, []), np(student, pl, def, []))-'L\'avvocato vede gli studenti.',
                    italian-clause(see, past, neg, np(lawyer, pl, def, []), np(student, sg, indef, []))-'Gli avvocati non videro uno studente.',
                    spanish-clause(see, present, pos, np(boy, sg, def, []), np(water, sg, def, [cold]))-'El niño ve el agua fría.',
                    spanish-clause(see, present, pos, np(boy, pl, def, []), np(water, pl, def, [cold]))-'Los niños ven las aguas frías.',
                    persian-clause(see, present, pos, np(boy, sg, def, []), np(cat, sg, def, [black]))-'پسر گربه‌ی سیاه را می‌بیند.',
                    persian-clause(see, past, pos, np(boy, pl, def, []), np(dog, pl, def, [black, small]))-'پسرها سگ‌های سیاه کوچک را دیدند.',
                    persian-clause(see, present, pos, np(boy, sg, def, []), np(cat, sg, def, []))-'پسر گربه را می‌بیند.' ]),
           ( typology_write(L, IR, T),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( typology_read(L, T, IR) -> Back = read ; Back = not_read ),
             atomic_list_concat([L, ': and read back: ', Want], Label2),
             check(Label2, Back, read) )),
    ( typology_read(italian, 'Il ragazzo vede un\'amica.', _) -> R1 = read ; R1 = refused ),
    check('Italian: un\' joined to a feminine noun is read', R1, read),
    forall(member(L-T-Why,
                  [ english-'The boy eats a apple.'-'a before a vowel',
                    english-'The boy sees an university.'-'an before uni',
                    italian-'Il avvocato vede i studenti.'-'il before a vowel, i before s and a consonant',
                    italian-'Lo ragazzo vede il cane.'-'lo before a plain consonant',
                    spanish-'El niño ve la agua fría.'-'la before a stressed a',
                    persian-'پسر گربه سیاه را می‌بیند.'-'a silent h with no ezafe before its adjective',
                    persian-'پسر گربه‌ی را می‌بیند.'-'an ezafe with no adjective after it' ]),
           ( yes_no(typology_read(L, T, _), R),
             atomic_list_concat([L, ': not read: ', Why], Label),
             check(Label, R, no) )).

%% ---- the copula clause and the adjuncts (Phase 4) -------------------------------

%% Each IR written in each language, and read back: the IR is one of its
%% readings. A word of several meanings has a reading each, and with no
%% valency yet a verb's object can also read as an adjunct (`ve al perro':
%% sees the dog, or sees, to the dog), so the IR need not be the first.
written_each(Section, Rows) :-
    forall(member(IR-Wants, Rows),
           forall(member(L-Want, Wants),
                  ( typology_write(L, IR, T),
                    atomic_list_concat([L, ': ', Want], Label),
                    check(Label, T, Want),
                    ( typology_read(L, T, IR) -> R = read ; R = not_read ),
                    atomic_list_concat([L, ': read back, the IR among its readings: ', Want], Label2),
                    check(Label2, R, read) ))),
    format("   (~w)~n", [Section]).

copulas :-
    section('the copula clause: subject, copula and predicate in the template''s order'),
    written_each(copula, [
        copula(present, pos, np(dog, sg, def, []), adj([big]))-
            [english-'The dog is big.', spanish-'El perro es grande.',
             italian-'Il cane è grande.', persian-'سگ بزرگ است.'],
        copula(past, neg, np(dog, pl, def, []), adj([black]))-
            [english-'The dogs were not black.', spanish-'Los perros no eran negros.',
             italian-'I cani non erano neri.', persian-'سگ‌ها سیاه نبودند.'],
        copula(present, pos, np(girl, sg, def, []), adj([small]))-
            [spanish-'La niña es pequeña.', italian-'La ragazza è piccola.'],
        copula(present, pos, np(dog, sg, def, []), np(animal, sg, indef, []))-
            [english-'The dog is an animal.', spanish-'El perro es un animal.',
             italian-'Il cane è un animale.', persian-'سگ یک حیوان است.'],
        copula(present, pos, np(dog, sg, def, []), pp(in, np(house, sg, def, [])))-
            [english-'The dog is in the house.', spanish-'El perro está en la casa.',
             italian-'Il cane è nella casa.', persian-'سگ در خانه است.'] ]),
    forall(member(L-T-Why,
                  [ spanish-'El perro es en la casa.'-'ser before a place (estar is the template''s)',
                    english-'The dog are big.'-'a copula that does not agree',
                    spanish-'La niña es pequeño.'-'a predicate adjective that does not agree',
                    persian-'سگ است بزرگ.'-'a Persian copula before its predicate' ]),
           ( yes_no(typology_read(L, T, _), R),
             atomic_list_concat([L, ': not read: ', Why], Label),
             check(Label, R, no) )),
    aggregate_all(count, copula_sample(_), N),
    forall(member(L, [english, spanish, italian, persian]),
           ( aggregate_all(count, ( copula_sample(IR), \+ round_trip(L, IR) ), Bad),
             atomic_list_concat([L, ': each of ', N, ' copula clauses reads back as its own IR'], Label),
             check(Label, Bad, 0) )).

copula_sample(copula(T, P, S, Pred)) :-
    member(T, [present, past]), member(P, [pos, neg]),
    sample_np([boy, girl], [[], [small]], S),
    member(Pred, [adj([red]), np(animal, sg, indef, []), pp(in, np(house, sg, def, []))]).

adjuncts :-
    section('adjuncts: adposition phrases and adverbs, where the template puts them'),
    written_each(adjuncts, [
        clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []), [pp(in, np(house, sg, def, []))])-
            [english-'The boy sees the dog in the house.', spanish-'El niño ve al perro en la casa.',
             italian-'Il ragazzo vede il cane nella casa.', persian-'پسر سگ را در خانه می‌بیند.'],
        clause(sleep, present, pos, np(boy, sg, def, []), none, [adv(today)])-
            [english-'The boy sleeps today.', spanish-'El niño duerme hoy.',
             italian-'Il ragazzo dorme oggi.', persian-'پسر امروز می‌خوابد.'],
        clause(sleep, past, pos, np(boy, pl, def, []), none, [pp(with, np(dog, sg, def, [black])), adv(here)])-
            [english-'The boys slept with the black dog here.', spanish-'Los niños durmieron con el perro negro aquí.',
             italian-'I ragazzi dormirono con il cane nero qui.', persian-'پسرها با سگ سیاه اینجا خوابیدند.'],
        clause(sleep, present, pos, np(boy, sg, def, []), none, [pp(in, np(water, sg, def, []))])-
            [italian-'Il ragazzo dorme nell\'acqua.'],
        clause(sleep, present, pos, np(boy, sg, def, []), none, [pp(in, np(student, sg, def, []))])-
            [italian-'Il ragazzo dorme nello studente.'],
        clause(sleep, present, pos, np(boy, sg, def, []), none, [pp(in, np(student, pl, def, []))])-
            [italian-'Il ragazzo dorme negli studenti.'],
        clause(sleep, present, pos, np(boy, sg, def, []), none, [pp(from, np(book, sg, def, []))])-
            [spanish-'El niño duerme del libro.'] ]),
    %% Since 1.83.0 an adposition phrase after an English subject is the
    %% subject's own (noun_adpositions): `The boy in the house sees the
    %% dog.' is read; since 1.99.0 an adverb there is the clause's first
    %% adjunct (passive_places): `The boy quickly sees the dog.'.
    forall(member(L-T-Why,
                  [ italian-'Il cane dorme in la casa.'-'in la, which is nella',
                    spanish-'El niño duerme de el libro.'-'de el, which is del',
                    persian-'پسر سگ را می‌بیند در خانه.'-'a Persian adjunct after the verb' ]),
           ( yes_no(typology_read(L, T, _), R),
             atomic_list_concat([L, ': not read: ', Why], Label),
             check(Label, R, no) )).

%% ---- questions ------------------------------------------------------------------------

questions :-
    section('questions: yes or no, and a question word at the front or in place'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    written_each(questions, [
        question(clause(see, present, pos, B, D))-
            [english-'Does the boy see the dog?', spanish-'¿El niño ve al perro?',
             italian-'Il ragazzo vede il cane?', persian-'پسر سگ را می‌بیند؟'],
        question(clause(see, present, pos, B, wh(what)))-
            [english-'What does the boy see?', spanish-'¿Qué ve el niño?',
             italian-'Cosa vede il ragazzo?', persian-'پسر چه چیزی می‌بیند؟'],
        question(clause(see, present, pos, wh(who), D))-
            [english-'Who sees the dog?', spanish-'¿Quién ve al perro?',
             italian-'Chi vede il cane?', persian-'چه کسی سگ را می‌بیند؟'],
        question(clause(see, past, pos, G, wh(who)))-
            [english-'Who did the girl see?', spanish-'¿A quién vio la niña?',
             italian-'La ragazza chi vide?', persian-'دختر چه کسی را دید؟'],
        question(clause(sleep, present, pos, D, none, [wh(where)]))-
            [english-'Where does the dog sleep?', spanish-'¿Dónde duerme el perro?',
             italian-'Dove dorme il cane?', persian-'سگ کجا می‌خوابد؟'],
        question(clause(sleep, past, neg, np(boy, pl, def, []), none))-
            [english-'Did the boys not sleep?', spanish-'¿Los niños no durmieron?',
             italian-'I ragazzi non dormirono?', persian-'پسرها نخوابیدند؟'],
        question(clause(see, present, neg, B, wh(what)))-
            [english-'What does the boy not see?', spanish-'¿Qué no ve el niño?',
             italian-'Cosa non vede il ragazzo?', persian-'پسر چه چیزی نمی‌بیند؟'],
        question(copula(present, pos, D, adj([big])))-
            [english-'Is the dog big?', spanish-'¿El perro es grande?',
             italian-'Il cane è grande?', persian-'سگ بزرگ است؟'],
        question(copula(present, neg, D, adj([big])))-
            [english-'Is the dog not big?', spanish-'¿El perro no es grande?',
             italian-'Il cane non è grande?', persian-'سگ بزرگ نیست؟'],
        question(copula(present, pos, D, wh(where)))-
            [english-'Where is the dog?', spanish-'¿Dónde está el perro?',
             italian-'Dov\'è il cane?', persian-'سگ کجاست؟'] ]),
    %% The other orders a template keeps are read.
    once(typology_read(spanish, '¿Ve el niño al perro?', R1)),
    check('Spanish: the verb before the subject, the mark read past the subject', R1,
          question(clause(see, present, pos, B, D))),
    object_parts('¿Ve el niño al perro?', R1b),
    check('Spanish: and never `to the dog''', R1b, [np(dog, sg, def, [])-[]]),
    once(typology_read(persian, 'آیا پسر سگ را می‌بیند؟', R2)),
    check('Persian: the particle آیا first', R2, question(clause(see, present, pos, B, D))),
    wh_roles('Chi vede il ragazzo?', W3s),
    check('Italian: chi vede il ragazzo is who sees the boy, the order closest to the statement''s', W3s, [subject]),
    wh_roles('Cosa vede il ragazzo?', W3bs),
    check('Italian: cosa vede il ragazzo is what the boy sees, as a thing does not see', W3bs, [object]),
    ( typology_read(spanish, 'El libro ve al perro.', _) -> R3c = read ; R3c = refused ),
    check('Spanish: a book that sees is not read', R3c, refused),
    %% What the templates do not allow is not read.
    forall(member(L-T-Why,
                  [ english-'What the boy sees?'-'a question word at the front with no does',
                    english-'Sees the boy the dog?'-'an English verb before its subject',
                    spanish-'El niño ve al perro?'-'a Spanish question with no ¿',
                    spanish-'¿Qué el niño ve?'-'a Spanish subject before its verb after a question word',
                    spanish-'El niño ve qué.'-'a question word in a statement',
                    english-'The boy sees what.'-'a question word in an English statement',
                    english-'Does the boy see the dog.'-'a question with a full stop' ]),
           ( yes_no(typology_read(L, T, _), R),
             atomic_list_concat([L, ': ', Why], Label),
             check(Label, R, no) )),
    %% Across the languages, through the IR.
    typology_translate(spanish, english, '¿A quién vio la niña?', E4),
    check('Spanish into English: a quién, who did', E4, 'Who did the girl see?'),
    typology_translate(english, persian, 'Where does the dog sleep?', P5),
    check('English into Persian: the question word in place', P5, 'سگ کجا می‌خوابد؟'),
    %% Every intransitive clause of the sample as a question.
    aggregate_all(count, ( sample_ir(clause(sleep, T6, P6, S6, none)),
                           member(L6, [english, spanish, italian, persian]),
                           \+ round_trip(L6, question(clause(sleep, T6, P6, S6, none))) ), Bad6),
    check('every intransitive clause of the sample as a question, four languages, reads back', Bad6, 0).

%% ---- a word with several meanings ----------------------------------------------

meanings :-
    section('a word with several meanings: the words around it, the topics'),
    %% The lookback and the lookahead: Spanish `a' after a verb and before
    %% an animate noun is the mark; before a thing it is `to'.
    %% (niño and ve have several meanings of their own; only the object's
    %% part of each reading is compared.)
    object_parts('El niño ve al perro.', R1),
    check('Spanish: a before an animate noun after a verb is the mark', R1,
          [np(dog, sg, def, [])-[]]),
    object_parts('El niño ve a un libro.', R2),
    check('Spanish: a before a thing is to', R2,
          [none-[pp(to, np(book, sg, indef, []))]]),
    ( typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), none,
                                     [pp(to, np(dog, sg, def, []))]), _) -> R3 = yes ; R3 = no ),
    check('Spanish: `to the dog'' after a verb is not written (it reads as the mark)', R3, no),
    %% The topics of the sentence's other words.
    hoja_meanings('El niño ve la hoja.', M4),
    check('Spanish: hoja alone is a leaf, a sheet and a blade', M4, [blade, leaf, sheet]),
    hoja_meanings('El niño ve la hoja en el libro.', M5),
    check('Spanish: hoja beside a book is a sheet', M5, [sheet]),
    hoja_meanings('El niño ve la hoja en el árbol.', M6),
    check('Spanish: hoja beside a tree is a leaf', M6, [leaf]),
    once(typology_read(spanish, 'El hombre ve la carta en el restaurante.', IR7)),
    check('Spanish: carta in a restaurant is the menu', IR7,
          clause(see, present, pos, np(man, sg, def, []), np(menu, sg, def, []),
                 [pp(in, np(restaurant, sg, def, []))])),
    %% The topics of the sentences before.
    typology_translate_text(spanish, english, ['El hombre ve el cuchillo.', 'El hombre ve la hoja.'], T8),
    check('Spanish into English: hoja after a knife is a blade', T8,
          ['The man sees the knife.', 'The man sees the blade.']),
    typology_translate_text(spanish, english, ['El hombre ve el libro.', 'El hombre ve la hoja.'], T9),
    check('Spanish into English: hoja after a book is a sheet', T9,
          ['The man sees the book.', 'The man sees the sheet.']),
    typology_topics(clause(see, present, pos, np(man, sg, def, []), np(knife, sg, def, [])), T10),
    check('the topics of an IR: its meanings and their topics', T10, [knife, man, see, tool]),
    %% The writer writes a word only where its context gives the meaning.
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), np(blade, sg, def, []),
                                   [pp(in, np(book, sg, def, []))]), T11),
    check('Spanish: a blade beside a book is written cuchilla, not hoja', T11,
          'El niño ve la cuchilla en el libro.'),
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), np(sheet, sg, def, []),
                                   [pp(in, np(book, sg, def, []))]), T12),
    check('Spanish: a sheet beside a book is hoja', T12, 'El niño ve la hoja en el libro.'),
    %% A row the check refuses, in a small language of its own.
    assertz(ty_adposition(tiny, to, [ta])),
    assertz(ty_sense(tiny, ta, noun(dog), [], [])),
    assertz(ty_sense(tiny, ta, adposition(to), [klass(verb)], [])),
    assertz(ty_sense(tiny, ta, adposition(to), [class(verb)], [opt(class(noun, animate))])),
    typology_check(tiny, M13),
    retractall(ty_sense(tiny, _, _, _, _)),
    retractall(ty_adposition(tiny, _, _)),
    findall(B, ( member(B, M13), B = bad(ty_sense(_, _, _, _, _)) ), Bad13),
    check('typology_check/2 names a sense the word lacks and an item that is none', Bad13,
          [bad(ty_sense(tiny, ta, adposition(to), [klass(verb)], [])),
           bad(ty_sense(tiny, ta, noun(dog), [], []))]).

%% The role the question word has in every reading of an Italian question.
wh_roles(T, Ws) :-
    findall(W, ( typology_read(italian, T, question(clause(_, _, _, S, _))),
                 ( S = wh(_) -> W = subject ; W = object ) ), Ws0),
    sort(Ws0, Ws).

%% ---- repairs ----------------------------------------------------------------------------

repairs :-
    section('a sentence the template does not allow, repaired'),
    forall(member(L-T-Want-WantFs,
                  [ spanish-'Los perro ven al gato.'-'Los perros ven al gato.'-[agreement(noun, perro)],
                    spanish-'La niña pequeño duerme.'-'La niña pequeña duerme.'-[agreement(adjective)],
                    spanish-'El niño ve el perro.'-'El niño ve al perro.'-[mark(o, [], [a])],
                    spanish-'Los niños ve al gato.'-'Los niños ven al gato.'-[agreement(verb, [ve])],
                    spanish-'El perro es en la casa.'-'El perro está en la casa.'-[copula([es])],
                    spanish-'El niño ve al perro?'-'¿El niño ve al perro?'-[marks(question)],
                    spanish-'¿Qué el niño ve?'-'¿Qué ve el niño?'-[question(wh, clause, unchanged)],
                    english-'What the boy sees?'-'What does the boy see?'-[question(wh, clause, unchanged)],
                    english-'Sees the boy the dog?'-'Does the boy see the dog?'-[question_form([sees])],
                    english-'The dog happy sleeps.'-'The happy dog sleeps.'-[order(np, [d, n, a])],
                    english-'Does the boy see the dog.'-'Does the boy see the dog?'-[mood(question)],
                    italian-'Il ragazzo vede la cane.'-'Il ragazzo vede il cane.'-[agreement(article, la)],
                    persian-'پسر می‌بیند سگ را.'-'پسر سگ را می‌بیند.'-[order(clause, [s, v, o])] ]),
           ( ( once(typology_repair(L, T, _, Fs, F)) -> true ; F = none, Fs = none ),
             atomic_list_concat([L, ': ', T, ' is ', Want], Label),
             check(Label, F, Want),
             atomic_list_concat([L, ': the faults of ', T], Label2),
             check(Label2, Fs, WantFs) )),
    once(typology_repair(italian, 'Il avvocato vede i studenti.', _, [sound(_)], F2)),
    check('Italian: a form the next word chooses, il avvocato', F2, 'L\'avvocato vede gli studenti.'),
    once(typology_repair(spanish, 'El niño ve qué.', _, Fs3, F3)),
    %% 1.36.0: a question word in place keeps the statement's order, so the
    %% rule's order is no third fault.
    check('Spanish: a question word in a statement, two faults', F3-Fs3,
          '¿Qué ve el niño?'-[mood(question), wh_place(in_place)]),
    findall(F4, typology_repair(english, 'Boy sees the dog.', _, _, F4), F4s),
    check('English: an article missing, two repairs of one fault', F4s,
          ['The boy sees the dog.', 'A boy sees the dog.']),
    once(typology_repair(spanish, 'El niño ve al perro.', _, Fs5, F5)),
    check('a sentence the template allows needs no repair', F5-Fs5, 'El niño ve al perro.'-[]),
    ( typology_repair(spanish, 'El niño ve un zzz.', _, _, _) -> R6 = repaired ; R6 = not ),
    check('a word no table has is not repaired', R6, not).

%% ---- relative clauses ---------------------------------------------------------------

relatives :-
    section('relative clauses: the head, the marker, and the clause with its gap'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    Obj = rel(D, clause(see, present, pos, B, gap)),
    Subj = rel(B, clause(see, present, pos, gap, D)),
    written_each(relatives, [
        clause(sleep, present, pos, Obj, none)-
            [english-'The dog that the boy sees sleeps.', spanish-'El perro que el niño ve duerme.',
             italian-'Il cane che il ragazzo vede dorme.', persian-'سگی که پسر می‌بیند می‌خوابد.'],
        clause(sleep, present, pos, Subj, none)-
            [english-'The boy that sees the dog sleeps.', spanish-'El niño que ve al perro duerme.',
             italian-'Il ragazzo che vede il cane dorme.', persian-'پسری که سگ را می‌بیند می‌خوابد.'],
        clause(see, present, pos, np(girl, sg, def, []),
               rel(np(dog, sg, def, [black]), clause(sleep, present, pos, gap, none)))-
            [english-'The girl sees the black dog that sleeps.', spanish-'La niña ve al perro negro que duerme.',
             italian-'La ragazza vede il cane nero che dorme.', persian-'دختر سگ سیاهی را می‌بیند که می‌خوابد.'],
        clause(sleep, past, pos, rel(np(girl, pl, def, [small]),
                                     clause(see, past, pos, gap, np(cat, sg, indef, []))), none)-
            [english-'The small girls that saw a cat slept.',
             spanish-'Las niñas pequeñas que vieron a un gato durmieron.',
             italian-'Le ragazze piccole che videro un gatto dormirono.',
             persian-'دخترهای کوچکی که یک گربه دیدند خوابیدند.'],
        clause(see, present, pos, B, rel(np(girl, sg, def, []), copula(present, pos, gap, adj([small]))))-
            [english-'The boy sees the girl that is small.', spanish-'El niño ve a la niña que es pequeña.',
             italian-'Il ragazzo vede la ragazza che è piccola.', persian-'پسر دختری را می‌بیند که کوچک است.'],
        clause(sleep, present, pos, D, none, [pp(in, rel(np(house, sg, def, []), clause(see, present, pos, B, gap)))])-
            [english-'The dog sleeps in the house that the boy sees.',
             spanish-'El perro duerme en la casa que el niño ve.',
             italian-'Il cane dorme nella casa che il ragazzo vede.',
             persian-'سگ در خانه‌ای که پسر می‌بیند می‌خوابد.'],
        clause(sleep, present, pos, rel(B, clause(see, present, pos, gap,
                                                   rel(D, clause(see, present, pos, np(cat, sg, def, []), gap)))), none)-
            [english-'The boy that sees the dog that the cat sees sleeps.',
             spanish-'El niño que ve al perro que el gato ve duerme.',
             italian-'Il ragazzo che vede il cane che il gatto vede dorme.',
             persian-'پسری که سگی را می‌بیند که گربه می‌بیند می‌خوابد.'],
        question(clause(see, present, pos, wh(who), rel(D, clause(sleep, present, pos, gap, none))))-
            [english-'Who sees the dog that sleeps?', spanish-'¿Quién ve al perro que duerme?',
             italian-'Chi vede il cane che dorme?', persian-'چه کسی سگی را می‌بیند که می‌خوابد؟'],
        question(clause(see, present, pos, rel(B, clause(sleep, present, pos, gap, none)), D))-
            [english-'Does the boy that sleeps see the dog?', spanish-'¿El niño que duerme ve al perro?',
             italian-'Il ragazzo che dorme vede il cane?', persian-'پسری که می‌خوابد سگ را می‌بیند؟'] ]),
    %% The other markers are read; no marker where the gap is the object.
    forall(member(T-Want, [ 'The dog the boy sees sleeps.'-clause(sleep, present, pos, Obj, none),
                            'The dog which the boy sees sleeps.'-clause(sleep, present, pos, Obj, none),
                            'The boy who sees the dog sleeps.'-clause(sleep, present, pos, Subj, none) ]),
           ( ( typology_read(english, T, Want) -> R = read ; R = not_read ),
             atomic_list_concat(['English: ', T], Label),
             check(Label, R, read) )),
    %% Refused: a marker of no words where the gap is the subject, a verb
    %% that does not agree with its head, a head the verb does not take.
    forall(member(L-T, [ english-'The boy sees the dog swims.',
                         spanish-'Los niños que ve al perro duermen.',
                         english-'The book that sees the dog sleeps.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    %% A noun phrase with a relative clause is a sentence alone since
    %% 1.81.0, its relative clause with a marker.
    findall(IR7, typology_read(english, 'The boy who sleeps.', IR7), IRs7),
    check('English: The boy who sleeps., a phrase alone', IRs7, [phrase(rel(B, clause(sleep, present, pos, gap, none)))]),
    %% An adjunct after a relative clause may be the main clause's or the
    %% relative clause's: both are read.
    findall(At, ( typology_read(spanish, 'El niño ve al perro que duerme en la casa.', IR),
                  pp_owner(IR, At) ), At0),
    sort(At0, Ats),
    check('Spanish: en la casa, of the main clause or of the relative clause', Ats, [main, relative]),
    typology_translate(spanish, persian, 'El niño ve al perro que duerme.', P1),
    check('Spanish into Persian: the head takes ی, را stays with the head', P1,
          'پسر سگی را می‌بیند که می‌خوابد.'),
    typology_translate(persian, english, 'سگی که پسر می‌بیند می‌خوابد.', E1),
    check('Persian into English: the gap is the object', E1, 'The dog that the boy sees sleeps.'),
    once(typology_repair(spanish, 'Los niños que ve al perro duermen.', _, Fs2, F2)),
    check('Spanish: a relative clause''s verb repaired to agree with its head', F2-Fs2,
          'Los niños que ven al perro duermen.'-[agreement(verb, [ve])]),
    %% A language whose relative clause stands before its head, its marker
    %% after the clause (c m h), then with no marker (c h): the reader ends,
    %% a clause first starting no relative clause again at its own place.
    forall(( member(F, [ty_order(english, clause, _), ty_order(english, np, _),
                        ty_noun(english, _, _, _, _, _), ty_adjective(english, _, _, _, _),
                        ty_verb(english, _, _, _, _, _), ty_article(english, _, _, _, _),
                        ty_negation(english, _, _, _, _)]),
             call(F) ),
           ( F =.. [P, english|Args], G =.. [P, before|Args], assertz(G) )),
    assertz(ty_order(before, rel, [c, m, h])),
    assertz(ty_relative(before, any, [de], [[]])),
    IR3 = clause(sleep, present, pos, Obj, none),
    typology_write(before, IR3, W3),
    findall(R3, typology_read(before, W3, R3), R3s),
    check('the clause before its head, its marker after it', W3-R3s,
          'The boy sees de the dog sleeps.'-[IR3]),
    %% (cocolog 3.72.0: retractall/1 of a qualified head removes nothing.)
    retractall(ty_relative(before, _, _, _)),
    assertz(ty_relative(before, any, [], [[]])),
    typology_write(before, IR3, W4),
    findall(R4, typology_read(before, W4, R4), R4s),
    check('and with no marker', W4-R4s, 'The boy sees the dog sleeps.'-[IR3]).

%% Where the adjunct of a reading stands: in the main clause or in the
%% object's relative clause.
pp_owner(clause(_, _, _, _, _, [pp(_, _)]), main).
pp_owner(clause(_, _, _, _, rel(_, clause(_, _, _, _, _, [pp(_, _)]))), relative).

%% ---- the gap in an adposition phrase, the pronoun, the clause after the verb ----

gaps :-
    section('a gap in an adposition phrase, a resumptive pronoun, a relative clause after its verb'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    House = rel(np(house, sg, def, []), clause(sleep, present, pos, D, none, [pp(in, gap)])),
    written_each(gaps, [
        clause(see, present, pos, B, House)-
            [english-'The boy sees the house that the dog sleeps in.',
             spanish-'El niño ve la casa en la que el perro duerme.',
             italian-'Il ragazzo vede la casa in cui il cane dorme.',
             persian-'پسر خانه‌ای را می‌بیند که سگ در آن می‌خوابد.'],
        clause(see, present, pos, B, rel(np(house, pl, def, []),
                                         clause(sleep, present, pos, D, none, [pp(in, gap)])))-
            [spanish-'El niño ve las casas en las que el perro duerme.',
             persian-'پسر خانه‌هایی را می‌بیند که سگ در آنها می‌خوابد.'],
        clause(see, present, pos, D, rel(G, clause(think, present, pos, B, gap)))-
            [english-'The dog sees the girl that the boy thinks about.',
             spanish-'El perro ve a la niña en la que el niño piensa.',
             italian-'Il cane vede la ragazza a cui il ragazzo pensa.',
             persian-'سگ دختری را می‌بیند که پسر به او فکر می‌کند.'],
        copula(present, pos, D, rel(np(animal, sg, indef, []), clause(sleep, present, pos, gap, none)))-
            [english-'The dog is an animal that sleeps.', spanish-'El perro es un animal que duerme.',
             italian-'Il cane è un animale che dorme.', persian-'سگ حیوانی است که می‌خوابد.'],
        clause(think, present, pos, B, rel(G, clause(sleep, present, pos, gap, none)))-
            [english-'The boy thinks about the girl that sleeps.',
             spanish-'El niño piensa en la niña que duerme.',
             italian-'Il ragazzo pensa alla ragazza che dorme.',
             persian-'پسر به دختری فکر می‌کند که می‌خوابد.'],
        clause(sleep, present, pos, rel(np(dog, sg, indef, []), clause(see, present, pos, B, gap)), none)-
            [persian-'سگی که پسر می‌بیند می‌خوابد.'] ]),
    %% Read as well: the other way of each language, the clause in place,
    %% the article before a relative clause, the pronoun of an object.
    Comp = clause(see, present, pos, D, rel(G, clause(think, present, pos, B, gap))),
    Obj = clause(see, present, pos, G, rel(np(dog, sg, def, [black]), clause(sleep, present, pos, gap, none))),
    Pred = copula(present, pos, D, rel(np(animal, sg, indef, []), clause(sleep, present, pos, gap, none))),
    forall(member(L-T-Want, [ english-'The boy sees the house in which the dog sleeps.'-clause(see, present, pos, B, House),
                              english-'The boy sees the house the dog sleeps in.'-clause(see, present, pos, B, House),
                              english-'The dog sees the girl about whom the boy thinks.'-Comp,
                              spanish-'El niño ve la casa en que el perro duerme.'-clause(see, present, pos, B, House),
                              persian-'دختر سگ سیاهی را که می‌خوابد می‌بیند.'-Obj,
                              persian-'سگ یک حیوانی که می‌خوابد است.'-Pred,
                              persian-'سگی که پسر آن را می‌بیند می‌خوابد.'-
                                  clause(sleep, present, pos, rel(D, clause(see, present, pos, B, gap)), none) ]),
           ( ( typology_read(L, T, Want) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, read) )),
    %% Refused: `whom' of a thing, the article of another gender, an
    %% adposition with no pronoun where Persian needs one, a moved adposition
    %% in English where its own place still has it.
    forall(member(L-T, [ english-'The boy sees the house in whom the dog sleeps.',
                         spanish-'El niño ve la casa en el que el perro duerme.',
                         persian-'پسر خانه‌ای را می‌بیند که سگ در می‌خوابد.',
                         english-'The boy sees the house in which the dog sleeps in.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    typology_translate(spanish, persian, 'El niño ve la casa en la que el perro duerme.', P1),
    check('Spanish into Persian: en la que is a pronoun after در', P1,
          'پسر خانه‌ای را می‌بیند که سگ در آن می‌خوابد.'),
    typology_translate(persian, italian, 'سگ دختری را می‌بیند که پسر به او فکر می‌کند.', I2),
    check('Persian into Italian: the pronoun is cui after a', I2,
          'Il cane vede la ragazza a cui il ragazzo pensa.'),
    %% A template's gap rows are checked.
    assertz(ty_gap(tiny, o, moves)),
    assertz(ty_gap(tiny, pp, resumptive)),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms),
                 memberchk(M, [bad(ty_gap(tiny, o, moves)), resumptive_pronoun]) ), M3),
    retractall(ty_gap(tiny, _, _)),
    check('typology_check/2: moves is no object''s rule, and a resumptive gap needs a pronoun', M3,
          [resumptive_pronoun, bad(ty_gap(tiny, o, moves))]),
    more_gaps.

%% 1.31.0: an adjunct's gap beside other adjuncts, a subject's relative
%% clause after the verb (read), and a person apart from an animal.
more_gaps :-
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    Today = clause(see, present, pos, B, rel(np(house, sg, def, []),
                                           clause(sleep, present, pos, D, none, [pp(in, gap), adv(today)]))),
    written_each(more_gaps, [
        Today-
            [english-'The boy sees the house that the dog sleeps in today.',
             spanish-'El niño ve la casa en la que el perro duerme hoy.',
             italian-'Il ragazzo vede la casa in cui il cane dorme oggi.',
             persian-'پسر خانه‌ای را می‌بیند که سگ در آن امروز می‌خوابد.'],
        clause(sleep, present, pos, rel(D, clause(think, present, pos, B, gap)), none)-
            [persian-'سگی که پسر به آن فکر می‌کند می‌خوابد.'],
        clause(sleep, present, pos, rel(np(girl, pl, def, []), clause(think, present, pos, B, gap)), none)-
            [persian-'دخترهایی که پسر به آنها فکر می‌کند می‌خوابند.'] ]),
    %% A moved adposition's gap is the first adjunct: one reading.
    findall(Js, ( typology_read(spanish, 'El niño ve la casa en la que el perro duerme hoy.', IR1),
                  IR1 = clause(see, _, _, np(boy, _, _, _), rel(np(house, _, _, _), clause(_, _, _, _, _, Js))) ), Jss1),
    sort(Jss1, Jss1s),
    check('Spanish: hoy of the relative clause is read once, after its gap', Jss1s,
          [[pp(in, gap), adv(today)]]),
    ( typology_write(spanish, clause(see, present, pos, B, rel(np(house, sg, def, []),
             clause(sleep, present, pos, D, none, [adv(today), pp(in, gap)]))), _) -> R2 = written ; R2 = not_written ),
    check('Spanish: a moved gap after another adjunct is no IR of a sentence', R2, not_written),
    %% A subject's relative clause after the verb: Persian reads it and
    %% writes the clause in place.
    Subj = clause(sleep, present, pos, rel(D, clause(see, present, pos, B, gap)), none),
    ( typology_read(persian, 'سگی می‌خوابد که پسر می‌بیند.', Subj) -> R3 = read ; R3 = not_read ),
    check('Persian: a subject''s relative clause after the verb is read', R3, read),
    typology_write(persian, Subj, P4),
    check('Persian: and written in place', P4, 'سگی که پسر می‌بیند می‌خوابد.'),
    ( typology_read(persian, 'پسری بزرگ است که سگ را می‌بیند.',
                    copula(present, pos, rel(B, clause(see, present, pos, gap, D)), adj([big]))) -> R5 = read ; R5 = not_read ),
    check('Persian: a copula''s subject too', R5, read),
    %% A person is animate to every rule, and Persian's pronoun tells them.
    ( typology_read(persian, 'سگی که پسر به او فکر می‌کند می‌خوابد.', _) -> R6 = read ; R6 = refused ),
    check('Persian: او is no animal''s', R6, refused),
    findall(A, ( member(M, [boy, dog, book]), ty_noun(english, M, _, A, _, _) ), As7),
    check('English: a person, an animal, a thing', As7, [person, animate, inanimate]),
    typology_write(spanish, clause(see, present, pos, D, np(girl, sg, def, [])), S8),
    check('Spanish: a person takes the personal a', S8, 'El perro ve a la niña.'),
    assertz(ty_relative_after(tiny, s, third)),
    findall(M9, ( typology_check(tiny, Ms9), member(M9, Ms9), M9 = bad(ty_relative_after(_, _, _)) ), M9s),
    retractall(ty_relative_after(tiny, _, _)),
    check('typology_check/2: a rank is first or second', M9s, [bad(ty_relative_after(tiny, s, third))]).

%% ---- the possessor, and `whose' ---------------------------------------------------

possessors :-
    section('a possessor in a noun phrase, and a relative clause whose gap is the possessor'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    written_each(possessors, [
        clause(sleep, present, pos, of(B, D), none)-
            [english-'The boy\'s dog sleeps.', spanish-'El perro del niño duerme.',
             italian-'Il cane del ragazzo dorme.', persian-'سگ پسر می‌خوابد.'],
        clause(see, present, pos, G, of(np(boy, pl, def, []), np(house, sg, def, [black])))-
            [english-'The girl sees the boys\' black house.',
             spanish-'La niña ve la casa negra de los niños.',
             italian-'La ragazza vede la casa nera dei ragazzi.',
             persian-'دختر خانه‌ی سیاه پسرها را می‌بیند.'],
        copula(present, pos, of(G, np(house, sg, def, [])), adj([big]))-
            [english-'The girl\'s house is big.', spanish-'La casa de la niña es grande.',
             italian-'La casa della ragazza è grande.', persian-'خانه‌ی دختر بزرگ است.'],
        clause(sleep, present, pos, D, none, [pp(in, of(B, np(house, sg, def, [])))])-
            [english-'The dog sleeps in the boy\'s house.', spanish-'El perro duerme en la casa del niño.',
             italian-'Il cane dorme nella casa del ragazzo.', persian-'سگ در خانه‌ی پسر می‌خوابد.'],
        clause(sleep, present, pos, rel(B, clause(sleep, present, pos, of(gap, D), none)), none)-
            [english-'The boy whose dog sleeps sleeps.', spanish-'El niño cuyo perro duerme duerme.',
             italian-'Il ragazzo il cui cane dorme dorme.', persian-'پسری که سگش می‌خوابد می‌خوابد.'],
        clause(sleep, present, pos, rel(G, clause(see, present, pos, D, of(gap, np(house, sg, def, [])))), none)-
            [english-'The girl whose house the dog sees sleeps.', spanish-'La niña cuya casa el perro ve duerme.',
             italian-'La ragazza la cui casa il cane vede dorme.',
             persian-'دختری که سگ خانه‌اش را می‌بیند می‌خوابد.'],
        clause(see, present, pos, G, rel(B, clause(see, present, pos, np(cat, sg, def, []), of(gap, np(dog, pl, def, [])))))-
            [english-'The girl sees the boy whose dogs the cat sees.',
             spanish-'La niña ve al niño a cuyos perros el gato ve.',
             italian-'La ragazza vede il ragazzo i cui cani il gatto vede.',
             persian-'دختر پسری را می‌بیند که گربه سگ‌هایش را می‌بیند.'],
        clause(sleep, present, pos, rel(np(boy, pl, def, []), clause(sleep, present, pos, of(gap, D), none)), none)-
            [english-'The boys whose dog sleeps sleep.', spanish-'Los niños cuyo perro duerme duermen.',
             italian-'I ragazzi il cui cane dorme dormono.',
             persian-'پسرهایی که سگشان می‌خوابد می‌خوابند.'] ]),
    %% `de' is a possessor's word and an adposition: both are read.
    findall(O, ( typology_read(spanish, 'El niño ve al perro del niño.', IR1),
                 ( IR1 = clause(see, _, _, B, of(B, D)) -> O = possessor
                 ; IR1 = clause(see, _, _, B, D, [pp(from, B)]) -> O = adjunct ) ), Os0),
    sort(Os0, Os1),
    check('Spanish: del niño, a possessor or an adjunct', Os1, [adjunct, possessor]),
    ( typology_read(english, 'The boys\' dog sleeps.', clause(sleep, present, pos, of(np(boy, pl, def, []), D), none))
    -> R2 = read ; R2 = not_read ),
    check('English: the boys\' dog, s\' after s', R2, read),
    %% A Persian object that is neither definite nor indefinite is not read;
    %% the two nouns are a possessor, the ezafe unwritten after a consonant
    %% (the dog's boy sees).
    findall(IR5, typology_read(persian, 'پسر سگ می‌بیند.', IR5), IRs5),
    check('Persian: پسر سگ is the dog''s boy, never a bare object', IRs5,
          [clause(see, present, pos, of(D, B), none)]),
    %% Refused: an article before a possessor's head in English, `cuyo' that
    %% does not agree with the possessed.
    forall(member(L-T, [ english-'The the boy\'s dog sleeps.', english-'The boy\'s the dog sleeps.',
                         spanish-'El niño cuya perro duerme duerme.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    typology_translate(english, persian, 'The girl sees the boy whose dog sleeps.', P3),
    check('English into Persian: whose is a clitic on the possessed', P3, 'دختر پسری را می‌بیند که سگش می‌خوابد.'),
    assertz(ty_gap(tiny, poss, moves)),
    assertz(ty_possessive(tiny, [h, g], [x], maybe)),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms),
                 memberchk(M, [relative_possessive, bad(ty_possessive(tiny, [h, g], [x], maybe))]) ), M4),
    retractall(ty_gap(tiny, _, _)), retractall(ty_possessive(tiny, _, _, _)),
    check('typology_check/2: a moved possessor needs its pronoun, and a construction its three parts and keep or drop', M4,
          [relative_possessive, bad(ty_possessive(tiny, [h, g], [x], maybe))]),
    more_possessors.

%% 1.33.0: a possessor's possessor, a possessor with a relative clause,
%% `in whose house', and the possessive pronouns.
more_possessors :-
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    House = np(house, sg, def, []),
    written_each(more_possessors, [
        clause(see, present, pos, G, of(of(B, D), House))-
            [english-'The girl sees the boy\'s dog\'s house.', spanish-'La niña ve la casa del perro del niño.',
             italian-'La ragazza vede la casa del cane del ragazzo.',
             persian-'دختر خانه‌ی سگ پسر را می‌بیند.'],
        clause(sleep, present, pos, of(rel(B, clause(sleep, present, pos, gap, none)), D), none)-
            [english-'The dog of the boy that sleeps sleeps.', spanish-'El perro del niño que duerme duerme.',
             italian-'Il cane del ragazzo che dorme dorme.', persian-'سگ پسری که می‌خوابد می‌خوابد.'],
        clause(see, present, pos, G, rel(B, clause(sleep, present, pos, D, none, [pp(in, of(gap, House))])))-
            [english-'The girl sees the boy in whose house the dog sleeps.',
             spanish-'La niña ve al niño en cuya casa el perro duerme.',
             italian-'La ragazza vede il ragazzo nella cui casa il cane dorme.',
             persian-'دختر پسری را می‌بیند که سگ در خانه‌اش می‌خوابد.'],
        clause(sleep, present, pos, of(pron(3, sg, m), D), none)-
            [english-'His dog sleeps.', spanish-'Su perro duerme.',
             italian-'Il suo cane dorme.', persian-'سگش می‌خوابد.'],
        clause(see, present, pos, G, of(pron(3, pl, _), np(house, pl, def, [black])))-
            [english-'The girl sees their black houses.', spanish-'La niña ve sus casas negras.',
             italian-'La ragazza vede le loro case nere.', persian-'دختر خانه‌های سیاهشان را می‌بیند.'],
        clause(sleep, present, pos, D, none, [pp(in, of(pron(3, sg, f), House))])-
            [english-'The dog sleeps in her house.', spanish-'El perro duerme en su casa.',
             italian-'Il cane dorme nella sua casa.', persian-'سگ در خانه‌اش می‌خوابد.'] ]),
    ( typology_read(english, 'The dog of the boy sleeps.', clause(sleep, present, pos, of(B, D), none))
    -> R1 = read ; R1 = not_read ),
    check('English: the dog of the boy, the second construction, is read', R1, read),
    %% A pronoun's words tell what they tell, and leave the rest unbound.
    forall(member(L-T-Want, [ spanish-'Su perro duerme.'-[pron(3, _, _), pron(polite, _, _)],
                              english-'Its dog sleeps.'-[pron(3, sg, n)],
                              italian-'Il loro cane dorme.'-[pron(3, pl, _)],
                              persian-'سگش می‌خوابد.'-[pron(3, sg, _)] ]),
           ( findall(Pr, typology_read(L, T, clause(sleep, present, pos, of(Pr, D), none)), Prs0),
             sort(Prs0, Prs),
             atomic_list_concat([L, ': ', T, ' is the pronoun its words tell'], Label),
             ( Prs =@= Want -> R = told ; R = Prs ),
             check(Label, R, told) )),
    forall(member(L-T, [ english-'The his dog sleeps.', italian-'Il sua cane dorme.',
                         english-'The boy\'s that sleeps dog sleeps.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    typology_translate(spanish, english, 'La niña ve al niño en cuya casa el perro duerme.', E2),
    check('Spanish into English: en cuya casa is in whose house', E2,
          'The girl sees the boy in whose house the dog sleeps.'),
    %% 1.78.0: a name is a possessor anywhere, its last word linked (John's);
    %% through 1.77.0 only as a sentence's first word, read as a bare noun.
    written_each(name_possessors, [
        clause(see, present, pos, G, of(name('John'), D))-
            [english-'The girl sees John\'s dog.', spanish-'La niña ve al perro de John.',
             italian-'La ragazza vede il cane di John.', french-'La fille voit le chien de John.'],
        copula(present, pos, name('Bob'), of(name('Mary'), np(father, sg, def, [])))-
            [english-'Bob is Mary\'s father.', spanish-'Bob es el padre de Mary.',
             italian-'Bob è il padre di Mary.'],
        clause(sleep, present, pos, of(name('John Smith'), D), none)-
            [english-'John Smith\'s dog sleeps.', spanish-'El perro de John Smith duerme.'] ]),
    ( typology_read(english, 'Bob is the father of John.',
                    copula(present, pos, name('Bob'), of(name('John'), np(father, sg, def, []))))
    -> R3 = read ; R3 = not_read ),
    check('English: the father of John, a name after of', R3, read).

%% ---- a verb's complement ---------------------------------------------------------------

complements :-
    section('a verb''s complement: an adposition phrase the verb chooses'),
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), D = np(dog, sg, def, []),
    written_each(complements, [
        clause(think, present, pos, B, G)-
            [english-'The boy thinks about the girl.', spanish-'El niño piensa en la niña.',
             italian-'Il ragazzo pensa alla ragazza.', persian-'پسر به دختر فکر می‌کند.'],
        clause(look, past, pos, B, D)-
            [english-'The boy looked at the dog.', spanish-'El niño miró al perro.',
             italian-'Il ragazzo guardò il cane.', persian-'پسر به سگ نگاه کرد.'],
        clause(depend, present, neg, B, np(house, sg, def, []))-
            [english-'The boy does not depend on the house.', spanish-'El niño no depende de la casa.',
             italian-'Il ragazzo non dipende dalla casa.'],
        question(clause(think, present, pos, B, wh(what)))-
            [english-'What does the boy think about?', spanish-'¿En qué piensa el niño?',
             italian-'A cosa pensa il ragazzo?', persian-'پسر به چه چیزی فکر می‌کند؟'],
        question(clause(think, present, pos, B, wh(who)))-
            [english-'Who does the boy think about?', spanish-'¿En quién piensa el niño?',
             italian-'A chi pensa il ragazzo?', persian-'پسر به چه کسی فکر می‌کند؟'],
        question(clause(think, present, pos, B, G))-
            [english-'Does the boy think about the girl?', spanish-'¿El niño piensa en la niña?',
             italian-'Il ragazzo pensa alla ragazza?', persian-'پسر به دختر فکر می‌کند؟'],
        clause(sleep, present, pos, rel(G, clause(think, present, pos, B, gap)), none)-
            [english-'The girl that the boy thinks about sleeps.',
             spanish-'La niña en la que el niño piensa duerme.',
             italian-'La ragazza a cui il ragazzo pensa dorme.',
             persian-'دختری که پسر به او فکر می‌کند می‌خوابد.'] ]),
    %% The IR is the plain object, so a complement in one language is a
    %% plain object in another.
    typology_translate(english, spanish, 'The boy looks at the dog.', S1),
    check('English into Spanish: look at is mirar, and its object takes a', S1, 'El niño mira al perro.'),
    typology_translate(spanish, english, 'El niño mira al perro.', E1),
    check('and back', E1, 'The boy looks at the dog.'),
    %% With no object, the verb's own adposition is its complement, never
    %% an adjunct.
    findall(O2, typology_read(spanish, 'El niño piensa en la casa.', clause(think, _, _, _, O2)), O2s0),
    sort(O2s0, O2s),
    check('Spanish: piensa en la casa is about the house, never thinking in it', O2s,
          [np(home, sg, def, []), np(house, sg, def, []), np(household, sg, def, [])]),
    %% Refused: a plain object where the verb takes a complement, the
    %% adposition moved where it stays, a mark on a complement.
    forall(member(L-T, [ english-'The boy looks the dog.',
                         english-'About what does the boy think?',
                         spanish-'El niño piensa a la niña.',
                         persian-'پسر به دختر را فکر می‌کند.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    forall(member(L-T-Want-WantFs,
                  [ english-'The boy looks the dog.'-'The boy looks at the dog.'-[complement(missing, [at])],
                    english-'About what does the boy think?'-'What does the boy think about?'-[complement_wh(moves)],
                    spanish-'El niño piensa a la niña.'-'El niño piensa en la niña.'-[complement(missing, [en])] ]),
           ( ( once(typology_repair(L, T, _, Fs, F)) -> true ; F = none, Fs = none ),
             atomic_list_concat([L, ': ', T, ' is repaired to ', Want], Label),
             check(Label, F-Fs, Want-WantFs) )),
    %% A complement's gap where the adposition moves (above, Spanish and
    %% Italian) is written since 1.30.0; the section on gaps has the rest.
    true.

%% ---- the place of the negation ---------------------------------------------------------

negation_places :-
    section('the place of the negation: a part of the order'),
    %% Two languages of the English rows: `not' at the end (as German
    %% `nicht'), and `ne' and `pas' around the verb (as French).
    english_rows_as(nicht),
    assertz(ty_negation_place(nicht, [not], end)),
    retractall(ty_question(nicht, _, _, _)),
    assertz(ty_question(nicht, yes_no, clause, front(all))),
    assertz(ty_question(nicht, wh, clause, front(all))),
    english_rows_as(nepas),
    assertz(ty_negation_place(nepas, [ne], before(v))),
    assertz(ty_negation_place(nepas, [pas], after(v))),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    written_each(negation_places, [
        clause(see, present, neg, B, D)-
            [english-'The boy does not see the dog.', nicht-'The boy sees the dog not.',
             nepas-'The boy ne sees pas the dog.'],
        clause(see, past, neg, np(boy, pl, def, []), D)-
            [nicht-'The boys saw the dog not.', nepas-'The boys ne saw pas the dog.'],
        clause(sleep, present, neg, B, none, [pp(in, np(house, sg, def, []))])-
            [nicht-'The boy sleeps in the house not.', nepas-'The boy ne sleeps pas in the house.'],
        clause(see, present, pos, B, D)-
            [nicht-'The boy sees the dog.', nepas-'The boy sees the dog.'],
        question(clause(see, present, neg, B, D))-
            [nicht-'Sees the boy the dog not?', nepas-'Ne sees pas the boy the dog?'] ]),
    forall(member(L-T, [ nicht-'The boy does not see the dog.', nicht-'The boy sees not the dog.',
                         nepas-'The boy ne sees the dog.', nepas-'The boy does not see the dog.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    once(typology_repair(nicht, 'The boy sees not the dog.', _, Fs1, F1)),
    check('a negation in another place, repaired', F1-Fs1,
          'The boy sees the dog not.'-[negation_place([[not]-after(v)])]),
    typology_translate(spanish, nicht, 'El niño no ve al perro.', N2),
    check('Spanish into the language of the place: the verb positive, not at the end', N2,
          'The boy sees the dog not.'),
    maplist([L, M]>>typology_check(L, M), [nicht, nepas], Ms),
    check('both templates are complete', Ms, [[], []]).

%% ---- several question words, and `which' ----------------------------------------------

question_words :-
    section('several question words, and a question word inside a noun phrase'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    written_each(question_words, [
        question(clause(see, present, pos, wh(who), wh(what)))-
            [english-'Who sees what?', spanish-'¿Quién ve qué?',
             italian-'Chi vede cosa?', persian-'چه کسی چه چیزی می‌بیند؟'],
        question(clause(see, present, pos, wh(who), wh(who)))-
            [english-'Who sees who?', spanish-'¿Quién ve a quién?',
             italian-'Chi vede chi?', persian-'چه کسی چه کسی را می‌بیند؟'],
        question(clause(sleep, present, pos, wh(who), none, [wh(where)]))-
            [english-'Who sleeps where?', spanish-'¿Quién duerme dónde?',
             italian-'Chi dorme dove?', persian-'چه کسی کجا می‌خوابد؟'],
        question(clause(see, present, pos, B, np(dog, sg, which, [])))-
            [english-'Which dog does the boy see?', spanish-'¿A qué perro ve el niño?',
             italian-'Il ragazzo quale cane vede?', persian-'پسر کدام سگ را می‌بیند؟'],
        question(clause(see, past, pos, np(girl, pl, which, [small]), D))-
            [english-'Which small girls saw the dog?', spanish-'¿Qué niñas pequeñas vieron al perro?',
             italian-'Quali ragazze piccole videro il cane?', persian-'کدام دخترهای کوچک سگ را دیدند؟'],
        question(clause(sleep, present, pos, D, none, [pp(in, np(house, sg, which, []))]))-
            [english-'In which house does the dog sleep?', spanish-'¿En qué casa duerme el perro?',
             italian-'In quale casa dorme il cane?', persian-'سگ در کدام خانه می‌خوابد؟'],
        question(copula(present, pos, np(dog, sg, which, []), adj([big])))-
            [english-'Which dog is big?', spanish-'¿Qué perro es grande?',
             italian-'Quale cane è grande?', persian-'کدام سگ بزرگ است؟'],
        question(clause(see, present, pos, np(boy, sg, which, []), wh(what)))-
            [english-'Which boy sees what?', spanish-'¿Qué niño ve qué?',
             italian-'Quale ragazzo vede cosa?', persian-'کدام پسر چه چیزی می‌بیند؟'] ]),
    %% Refused: the object's question word moved over the subject's, a
    %% question word in a statement.
    forall(member(L-T, [ english-'What does who see?', english-'The boy sees which dog.',
                         spanish-'¿Qué ve quién?', spanish-'El niño ve qué perro.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    typology_translate(english, persian, 'Which dog does the boy see?', P1),
    check('English into Persian: the noun phrase of which stays in place, with را', P1,
          'پسر کدام سگ را می‌بیند؟').

%% ---- the yes or no answer -----------------------------------------------------------

answers :-
    section('the answer to a yes or no question'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    written_each(answers, [
        answer(pos, pos)-[english-'Yes.', spanish-'Sí.', italian-'Sì.', persian-'بله.'],
        answer(neg, pos)-[english-'No.', spanish-'No.', italian-'No.', persian-'نه.'],
        answer(pos, neg)-[persian-'چرا.'],
        answer(pos, pos, clause(see, present, pos, B, D))-
            [english-'Yes, the boy sees the dog.', spanish-'Sí, el niño ve al perro.',
             italian-'Sì, il ragazzo vede il cane.', persian-'بله، پسر سگ را می‌بیند.'],
        answer(neg, pos, clause(see, present, neg, B, D))-
            [english-'No, the boy does not see the dog.', spanish-'No, el niño no ve al perro.',
             italian-'No, il ragazzo non vede il cane.', persian-'نه، پسر سگ را نمی‌بیند.'],
        answer(pos, neg, copula(present, pos, D, adj([big])))-
            [english-'Yes, the dog is big.', persian-'چرا، سگ بزرگ است.'] ]),
    Q = question(clause(see, present, neg, B, D)),
    findall(L-A1-A2, ( member(L, [english, spanish, italian, persian]),
                       typology_answer(L, Q, pos, A1), typology_answer(L, Q, neg, A2) ), As),
    check('the answers to a negative question: Persian contradicts with چرا', As,
          [english-'Yes.'-'No.', spanish-'Sí.'-'No.', italian-'Sì.'-'No.', persian-'چرا.'-'نه.']),
    findall(R1, typology_read(english, 'Yes.', R1), R1s),
    check('English yes answers a positive or a negative question', R1s,
          [answer(pos, pos), answer(pos, neg)]),
    ( typology_read(english, 'Yes, the boy does not see the dog.', _) -> R2 = read ; R2 = refused ),
    check('a yes and a negative clause are refused', R2, refused),
    %% An agreement system (as Japanese): yes agrees with the question.
    english_rows_as(agree),
    assertz(ty_answer(agree, yes, [yes])),
    assertz(ty_answer(agree, no, [no])),
    assertz(ty_answer_system(agree, agreement)),
    findall(A3-A4, ( typology_answer(agree, Q, pos, A3), typology_answer(agree, Q, neg, A4) ), A34),
    check('in an agreement system, to a negative question, he does is no and he does not yes', A34,
          ['No.'-'Yes.']),
    typology_check(agree, M5),
    check('the agreement template is complete', M5, []).

%% ---- the personal pronoun -------------------------------------------------------

%% 1.34.0: a personal pronoun of every person as a subject, an object, an
%% adposition's and a possessor; the verb's person; a subject no word
%% says; an object clitic.
pronouns :-
    section('personal pronouns, the verb''s person, a subject the verb''s form tells, an object clitic'),
    D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    written_each(pronouns, [
        clause(see, present, pos, pron(1, sg, _), D)-
            [english-'I see the dog.', spanish-'Veo al perro.', italian-'Vedo il cane.',
             persian-'سگ را می‌بینم.'],
        clause(see, present, neg, pron(2, sg, _), D)-
            [english-'You do not see the dog.', spanish-'No ves al perro.', italian-'Non vedi il cane.',
             persian-'سگ را نمی‌بینی.'],
        clause(sleep, past, pos, pron(3, sg, f), none)-
            [english-'She slept.', spanish-'Ella durmió.', italian-'Lei dormì.', persian-'او خوابید.'],
        clause(see, present, pos, G, pron(3, sg, m))-
            [english-'The girl sees him.', spanish-'La niña lo ve.', italian-'La ragazza lo vede.',
             persian-'دختر او را می‌بیند.'],
        clause(see, present, neg, pron(1, pl, _), pron(3, pl, f))-
            [english-'We do not see them.', spanish-'No las vemos.', italian-'Non le vediamo.',
             persian-'آنها را نمی‌بینیم.'],
        clause(see, past, pos, pron(2, pl, _), D)-
            [english-'You saw the dog.', spanish-'Visteis al perro.', italian-'Vedeste il cane.',
             persian-'سگ را دیدید.'],
        clause(sleep, present, pos, of(pron(1, sg, _), D), none)-
            [english-'My dog sleeps.', spanish-'Mi perro duerme.', italian-'Il mio cane dorme.',
             persian-'سگم می‌خوابد.'],
        clause(see, present, pos, pron(2, pl, _), of(pron(1, pl, _), np(house, sg, def, [])))-
            [english-'You see our house.', spanish-'Veis nuestra casa.', italian-'Vedete la nostra casa.',
             persian-'خانه‌مان را می‌بینید.'],
        copula(present, pos, pron(1, sg, _), adj([small]))-
            [english-'I am small.', spanish-'Soy pequeño.', italian-'Sono piccolo.', persian-'کوچک هستم.'],
        copula(past, neg, pron(2, pl, f), adj([small]))-
            [english-'You were not small.', spanish-'No erais pequeñas.', italian-'Non eravate piccole.',
             persian-'کوچک نبودید.'],
        clause(sleep, present, pos, D, none, [pp(with, pron(1, sg, _))])-
            [english-'The dog sleeps with me.', spanish-'El perro duerme conmigo.',
             italian-'Il cane dorme con me.', persian-'سگ با من می‌خوابد.'],
        clause(think, present, pos, pron(3, sg, m), pron(3, sg, f))-
            [english-'He thinks about her.', spanish-'Él piensa en ella.', italian-'Lui pensa a lei.',
             persian-'او به او فکر می‌کند.'],
        clause(sleep, present, pos, pron(3, sg, _), none)-
            [english-'He sleeps.', spanish-'Duerme.', italian-'Dorme.', persian-'می‌خوابد.'],
        question(clause(see, present, pos, pron(2, sg, _), D))-
            [english-'Do you see the dog?', spanish-'¿Ves al perro?', italian-'Vedi il cane?',
             persian-'سگ را می‌بینی؟'],
        question(clause(see, present, pos, G, pron(3, sg, m)))-
            [english-'Does the girl see him?', spanish-'¿La niña lo ve?', italian-'La ragazza lo vede?',
             persian-'دختر او را می‌بیند؟'] ]),
    %% A reading binds what its words tell.
    forall(member(L-T-Want, [ english-'I see the dog.'-[clause(see, present, pos, pron(1, sg, _), D)],
                              english-'Do you see the dog?'-[question(clause(see, present, pos, pron(2, sg, _), D)),
                                                             question(clause(see, present, pos, pron(2, pl, _), D)),
                                                             question(clause(see, present, pos, pron(polite, sg, _), D)),
                                                             question(clause(see, present, pos, pron(polite, pl, _), D))],
                              spanish-'Duerme.'-[clause(sleep, present, pos, pron(3, sg, _), none),
                                                 clause(sleep, imperative, pos, pron(2, sg, _), none)],
                              spanish-'Soy pequeña.'-[copula(present, pos, pron(1, sg, f), adj([small]))],
                              spanish-'No las vemos.'-[clause(see, present, neg, pron(1, pl, _), pron(3, pl, f)),
                                                       clause(see, present, neg, pron(1, pl, _), pron(polite, pl, f))],
                              persian-'کوچک نیستید.'-[copula(present, neg, pron(2, pl, _), adj([small]))],
                              italian-'Lo vedi.'-[clause(see, present, pos, pron(2, sg, _), pron(3, sg, m)),
                                                  clause(see, present, pos, pron(2, sg, _), pron(3, sg, n))] ]),
           ( findall(IR, ( typology_read(L, T, IR), \+ ty_meanings_other(IR) ), IRs),
             atomic_list_concat([L, ': ', T, ' is what its words tell'], Label),
             ( IRs =@= Want -> R = told ; R = IRs ),
             check(Label, R, told) )),
    typology_translate(spanish, english, 'La niña la ve.', E1),
    check('Spanish into English: the clitic la is her', E1, 'The girl sees her.'),
    typology_translate(english, spanish, 'She does not see me.', S1),
    check('English into Spanish: ella and the clitic after no', S1, 'Ella no me ve.'),
    typology_translate(persian, italian, 'کتاب‌هایمان را دیدی.', I1),
    check('Persian into Italian: two clitics, our and the verb''s you', I1, 'Vedesti i nostri libri.'),
    typology_translate(italian, persian, 'Non sei piccolo.', P1),
    check('Italian into Persian: the copula of you', P1, 'کوچک نیستی.'),
    %% `sleep' takes no object, so a subject no word says is no reading of
    %% a question in the verb's order.
    findall(Q, typology_read(spanish, '¿Duerme el perro?', Q), Qs),
    check('Spanish: ¿Duerme el perro? is the dog sleeping, not his sleeping of a dog', Qs,
          [question(clause(sleep, present, pos, D, none))]),
    %% Refused: a verb of another person, an object pronoun as a subject, a
    %% clitic before the negation.
    forall(member(L-T, [ english-'I sees the dog.', english-'Me see the dog.', english-'Him sleeps.',
                         spanish-'Yo ve al perro.', spanish-'Lo no veo.', italian-'Io dorme.',
                         persian-'من می‌خوابد.' ]),
           ( ( typology_read(L, T, _) -> R = read ; R = refused ),
             atomic_list_concat([L, ': ', T], Label),
             check(Label, R, refused) )),
    %% The import gives the persons of a verb the hand template has not.
    ( ty_verb(spanish, think, present, sg(1), pos, [pienso]) -> R2 = imported ; R2 = missing ),
    check('Spanish: pienso, the first person of think, is imported', R2, imported),
    assertz(ty_pronoun(tiny, x, [w], [[4]])),
    assertz(ty_pro_drop(tiny, [3, 5])),
    assertz(ty_clitic(tiny, o)),
    assertz(ty_verb_person(tiny, any, sg(7), pl, '', '')),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms),
                 memberchk(M, [bad(ty_pronoun(tiny, x, [w], [[4]])), bad(ty_pro_drop(tiny, [3, 5])),
                               clitic_pronoun, bad(ty_verb_person(tiny, any, sg(7), pl, '', ''))]) ), M3),
    retractall(ty_pronoun(tiny, _, _, _)), retractall(ty_pro_drop(tiny, _)),
    retractall(ty_clitic(tiny, _)), retractall(ty_verb_person(tiny, _, _, _, _, _)),
    check('typology_check/2: a pronoun''s role and condition, the persons, a clitic''s rows, a rule''s key', M3,
          [clitic_pronoun, bad(ty_pro_drop(tiny, [3, 5])), bad(ty_pronoun(tiny, x, [w], [[4]])),
           bad(ty_verb_person(tiny, any, sg(7), pl, '', ''))]).

%% ---- the echo, and every question word at the front --------------------------

%% 1.35.0: the answer that repeats its clause short (English `Yes, he
%% does.', Persian `بله، می‌بینم.'), and every question word at the front.
echoes :-
    section('the answer that repeats its clause, and every question word at the front'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    forall(member(L-Q-Pol-Want,
                  [ english-question(clause(see, present, pos, B, D))-pos-'Yes, he does.',
                    english-question(clause(see, present, neg, G, D))-neg-'No, she does not.',
                    english-question(clause(see, present, pos, pron(2, sg, _), D))-pos-'Yes, I do.',
                    english-question(clause(sleep, past, pos, pron(2, pl, _), none))-neg-'No, we did not.',
                    english-question(copula(present, pos, G, adj([small])))-pos-'Yes, she is.',
                    english-question(copula(present, pos, pron(2, sg, _), adj([small])))-neg-'No, I am not.',
                    english-question(copula(past, pos, D, adj([big])))-pos-'Yes, it was.',
                    persian-question(clause(see, present, pos, pron(2, sg, _), D))-pos-'بله، می‌بینم.',
                    persian-question(clause(see, present, neg, pron(2, sg, _), D))-pos-'چرا، می‌بینم.',
                    persian-question(clause(sleep, past, pos, pron(2, pl, _), none))-neg-'نه، نخوابیدیم.',
                    persian-question(copula(present, pos, pron(2, sg, _), adj([small])))-pos-'بله، هستم.' ]),
           ( ( typology_answer(L, Q, Pol, echo, T) -> true ; T = none ),
             atomic_list_concat([L, ': the echo ', Want], Label),
             check(Label, T, Want) )),
    findall(R1, typology_read(english, 'Yes, he does.', R1), R1s),
    ( R1s =@= [answer(pos, pos, echo(clause(_, present, pos, pron(3, sg, m), none))),
               answer(pos, neg, echo(clause(_, present, pos, pron(3, sg, m), none)))] -> X1 = told ; X1 = R1s ),
    check('English: Yes, he does. says no verb, and answers a positive or a negative question', X1, told),
    ( typology_read(english, 'Yes, he do.', _) -> X2 = read ; X2 = refused ),
    check('English: an auxiliary of another person is refused', X2, refused),
    Q3 = question(clause(see, present, pos, B, D)),
    typology_answer(english, Q3, pos, word, A3), typology_answer(english, Q3, pos, A3b),
    check('the word form is typology_answer/4''s', A3, A3b),
    typology_answer(english, Q3, neg, clause, A4),
    check('the clause form, of the answer''s polarity', A4, 'No, the boy does not see the dog.'),
    ( typology_answer(spanish, Q3, pos, echo, _) -> X5 = written ; X5 = none ),
    check('Spanish has no echo row, and no echo', X5, none),
    retract(ty_answer_echo(persian, verb, keep)), assertz(ty_answer_echo(persian, verb, drop)),
    typology_answer(persian, question(clause(see, present, pos, pron(2, sg, _), D)), pos, echo, A6),
    retract(ty_answer_echo(persian, verb, drop)), assertz(ty_answer_echo(persian, verb, keep)),
    check('Word drop: the verb alone, as Portuguese Vejo.', A6, 'می‌بینم.'),
    %% Every question word at the front, on English's rows under another
    %% name (Bulgarian `Кой какво вижда?', who what sees).
    english_rows_as(front_all),
    forall(( member(F, [ty_question_form(english, _, _, _, _), ty_adverb(english, _, _)]), call(F) ),
           ( F =.. [P, english|Args], F2 =.. [P, front_all|Args], assertz(F2) )),
    retractall(ty_wh(front_all, _)), assertz(ty_wh(front_all, all_front)),
    forall(member(Q-Want, [ question(clause(see, present, pos, wh(who), wh(what)))-'Who what sees?',
                            question(clause(see, past, pos, B, wh(what), [wh(where)]))-'What where did the boy see?',
                            question(clause(see, past, pos, B, wh(what)))-'What did the boy see?' ]),
           ( typology_write(front_all, Q, T),
             atomic_list_concat(['every question word at the front: ', Want], Label),
             check(Label, T, Want),
             findall(R, typology_read(front_all, T, R), Rs),
             atomic_list_concat(['read back, one reading: ', Want], Label2),
             check(Label2, Rs, [Q]) )),
    ( typology_read(front_all, 'Who sees what?', _) -> X7 = read ; X7 = refused ),
    check('a question word in place is refused where every one is at the front', X7, refused),
    typology_write(english, question(clause(see, present, pos, wh(who), wh(what))), E8),
    check('English keeps the second in place', E8, 'Who sees what?'),
    typology_check(front_all, M9),
    check('the template of every question word at the front is complete', M9, []),
    assertz(ty_answer_echo(tiny, x, y)),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms), M = bad(ty_answer_echo(_, _, _)) ), M10),
    retractall(ty_answer_echo(tiny, _, _)),
    check('typology_check/2: an echo''s rule and word', M10, [bad(ty_answer_echo(tiny, x, y))]).

%% ---- French ------------------------------------------------------------------

%% 1.36.0: a French template: elision, contractions, the negation around
%% the verb, adjectives before the noun, `est-ce que', `dont', `qui' and
%% `que', `lequel', clitics inside the negation.
french :-
    section('French: elision, ne ... pas, adjectives before the noun, est-ce que, dont'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    H = np(house, sg, def, []),
    Rows = [ clause(see, present, pos, B, np(dog, sg, def, [black]))-'Le garçon voit le chien noir.',
             clause(see, present, neg, B, D)-'Le garçon ne voit pas le chien.',
             clause(see, past, pos, np(girl, pl, def, [small]), np(book, pl, indef, [red]))-
                 'Les petites filles virent des livres rouges.',
             clause(sleep, present, pos, np(man, sg, def, []), none)-'L\'homme dort.',
             clause(sleep, present, neg, D, none, [pp(in, H)])-'Le chien ne dort pas dans la maison.',
             clause(think, present, pos, B, D)-'Le garçon pense au chien.',
             clause(see, present, pos, G, pron(3, sg, m))-'La fille le voit.',
             clause(see, present, neg, pron(1, sg, _), pron(3, sg, f))-'Je ne la vois pas.',
             copula(present, neg, pron(2, pl, _), adj([small]))-'Vous n\'êtes pas petits.',
             clause(sleep, present, pos, of(B, D), none)-'Le chien du garçon dort.',
             clause(see, present, pos, G, of(pron(3, pl, _), np(house, pl, def, [])))-'La fille voit leurs maisons.',
             clause(sleep, present, pos, rel(D, clause(see, present, pos, B, gap)), none)-
                 'Le chien que le garçon voit dort.',
             clause(sleep, present, pos, rel(D, clause(sleep, present, pos, gap, none)), none)-'Le chien qui dort dort.',
             clause(sleep, present, pos, rel(B, clause(sleep, present, pos, of(gap, D), none)), none)-
                 'Le garçon dont le chien dort dort.',
             clause(sleep, present, pos, D, none,
                    [pp(in, rel(H, clause(sleep, present, pos, np(cat, sg, def, []), none, [pp(in, gap)])))])-
                 'Le chien dort dans la maison dans laquelle le chat dort.',
             clause(sleep, present, pos, rel(G, clause(think, present, pos, B, gap)), none)-
                 'La fille à qui le garçon pense dort.',
             question(clause(see, present, pos, B, D))-'Est-ce que le garçon voit le chien?',
             question(clause(see, present, pos, B, wh(what)))-'Que voit le garçon?',
             question(clause(see, past, pos, G, wh(who)))-'Qui est-ce que la fille vit?',
             question(copula(present, pos, D, wh(where)))-'Où est le chien?',
             answer(pos, neg)-'Si.' ],
    forall(member(IR-Want, Rows),
           ( typology_write(french, IR, T),
             atomic_list_concat(['French: ', Want], Label),
             check(Label, T, Want),
             ( typology_read(french, T, IR) -> R = read ; R = not_read ),
             atomic_list_concat(['French: read back: ', Want], Label2),
             check(Label2, R, read) )),
    ( typology_read(french, 'Le chien petit dort.', clause(sleep, present, pos, np(dog, sg, def, [small]), none))
    -> R1 = read ; R1 = refused ),
    check('French: an adjective written before is read after too', R1, read),
    forall(member(T, [ 'Le homme dort.', 'La garçon dort.', 'Le garçon voit pas le chien.',
                       'Le garçon ne voit le chien.', 'Le garçon ne le voit le chien pas.' ]),
           ( ( typology_read(french, T, _) -> R = read ; R = refused ),
             atomic_list_concat(['French: ', T], Label),
             check(Label, R, refused) )),
    forall(member(From-T-Want, [ spanish-'No lo veo.'-'Je ne le vois pas.',
                                 english-'The girl sees the boy whose dog sleeps.'-'La fille voit le garçon dont le chien dort.',
                                 italian-'Il ragazzo pensa al cane.'-'Le garçon pense au chien.',
                                 persian-'دختر خانه‌مان را می‌بیند.'-'La fille voit notre maison.',
                                 english-'Who did the girl see?'-'Qui est-ce que la fille vit?' ]),
           ( typology_translate(From, french, T, F),
             atomic_list_concat([From, ' into French: ', Want], Label),
             check(Label, F, Want) )),
    typology_translate(french, spanish, 'La fille à qui le garçon pense dort.', S2),
    check('French into Spanish: à qui is en la que', S2, 'La niña en la que el niño piensa duerme.').

%% ---- the pronoun of the text ---------------------------------------------------

%% 1.37.0: a pronoun that refers back to a noun of the text,
%% pron(3, Number, ref(Meaning)), and each language's kind for it.
references :-
    section('a pronoun that refers back to a noun of the text'),
    typology_read_text(spanish, ['El niño ve la casa.', 'La ve.'], IRs1),
    ( IRs1 =@= [clause(see, present, pos, np(boy, sg, def, []), np(house, sg, def, [])),
                clause(see, present, pos, pron(3, sg, ref(boy)), pron(3, sg, ref(house)))] -> X1 = told ; X1 = IRs1 ),
    check('Spanish: the subject no word says is the boy, la the house', X1, told),
    forall(member(F-To-Ts-Want,
                  [ spanish-english-['El niño ve la casa.', 'La ve.']-['The boy sees the house.', 'He sees it.'],
                    english-spanish-['The girl sees the house.', 'She sees it.']-['La niña ve la casa.', 'La ve.'],
                    english-italian-['The boy sees the book.', 'He sees it.']-['Il ragazzo vede il libro.', 'Lo vede.'],
                    english-french-['The girl sees the house.', 'She sees it.']-['La fille voit la maison.', 'Elle la voit.'],
                    spanish-english-['La niña ve al perro.', 'Lo ve.']-['The girl sees the dog.', 'She sees it.'],
                    english-spanish-['The boy sees the girl.', 'She sleeps.', 'He sees her.']-
                        ['El niño ve a la niña.', 'Duerme.', 'La ve.'],
                    english-french-['The houses are big.', 'The boy sees them.']-
                        ['Les maisons sont grandes.', 'Le garçon les voit.'],
                    persian-english-['پسر سگ را می‌بیند.', 'آن را می‌بیند.']-['The boy sees the dog.', 'He sees it.'],
                    persian-english-['دختر می‌خوابد.', 'او سگ را می‌بیند.']-['The girl sleeps.', 'She sees the dog.'],
                    spanish-english-['El niño ve a su perro.']-['The boy sees his dog.'],
                    english-spanish-['He sleeps.']-['Él duerme.'] ]),
           ( typology_translate_text(F, To, Ts, Out),
             atomic_list_concat(Ts, ' ', Tx),
             atomic_list_concat([F, ' into ', To, ': ', Tx], Label),
             check(Label, Out, Want) )),
    IR2 = clause(see, present, pos, pron(3, sg, ref(girl)), pron(3, sg, ref(house))),
    findall(L-T, ( member(L, [english, spanish, italian, french, persian]), typology_write(L, IR2, T) ), Ts2),
    check('each language''s kind for the girl and the house', Ts2,
          [english-'She sees it.', spanish-'La ve.', italian-'La vede.', french-'Elle la voit.',
           persian-'آن را می‌بیند.']),
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), of(pron(3, sg, m), np(dog, sg, def, []))), S3),
    check('Spanish: a before a possessive pronoun and an animate noun is the mark', S3, 'El niño ve a su perro.'),
    assertz(ty_pronoun_gender(tiny, both)),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms), M = bad(ty_pronoun_gender(_, _)) ), M4),
    retractall(ty_pronoun_gender(tiny, _)),
    check('typology_check/2: a pronoun''s gender system', M4, [bad(ty_pronoun_gender(tiny, both))]).

%% ---- the topics a model gives ---------------------------------------------------

%% 1.38.0: in live mode the model gives the meanings the tables give no
%% topic their topics, once (reason_live_topics/2); a stub is the model.
%% The mode, the stubs and what was saved are put back whatever happens.
live_topics :-
    section('the topics a model gives a meaning in live mode'),
    setup_call_cleanup(true, live_topic_checks,
                       ( reason_set_mode(static), retractall(reason_live_stub(_, _, _)),
                         retractall(reason_live_topics(_, _)) )).

live_topic_checks :-
    use_module(library(reasoning/live)),
    T = 'El niño ve la lima.',
    lima_objects(T, O1),
    check('static: lima is the file and the lime, as neither has a topic', O1, [file, lime]),
    reason_set_mode(live),
    assertz(reason_live_stub('la lima', topics,
        '{"topics": [{"meaning": "lime", "topics": ["food", "plant"]}, {"meaning": "file", "topics": ["tool", "tool"]}, {"meaning": "see", "topics": ["nonsense"]}]}')),
    reason_live_stats_reset,
    lima_objects(T, O2),
    check('live: the model makes the lime food, and the food given keeps it', O2, [lime]),
    findall(M-Ts, reason_live_topics(M, Ts), Saved),
    check('each meaning asked is kept: known topics once, [] for the rest', Saved,
          [boy-[], child-[], file-[tool], infant-[], kid-[], lime-[food, plant], see-[], view-[]]),
    lima_objects(T, _),
    reason_live_stats(St3), memberchk(calls-C3, St3), memberchk(topics-N3, St3),
    check('one call, two meanings given topics: a meaning asked is not asked again', C3-N3, 1-2),
    typology_read(english, 'The dog sees the cat.', _),
    reason_live_stats(St4), memberchk(calls-C4, St4),
    check('a sentence with no word of several meanings asks nothing', C4, 1),
    assertz(reason_live_stub('la cometa', topics, 'Not JSON.')),
    findall(O, ( typology_read(spanish, 'El niño ve la cometa.', IR5), IR5 = clause(_, _, _, _, np(O, _, _, _)) ), O5a),
    sort(O5a, O5),
    reason_live_stats(St5), memberchk(calls-C5, St5),
    ( reason_live_topics(comet, _) -> K5 = kept ; K5 = none ),
    check('a reply that does not parse keeps nothing, and the reading is static''s', C5-K5-O5, 2-none-[comet, kite]),
    reason_set_mode(static),
    typology_read_text(spanish, ['El niño come la manzana.', T], [_, IR6]),
    check('static, after: the apple before it makes lima the lime', IR6,
          clause(see, present, pos, np(boy, sg, def, []), np(lime, sg, def, []))),
    reason_live_stats(St7), memberchk(calls-C7, St7),
    check('static mode asks nothing', C7, 2),
    reason_live_forget,
    findall(M, reason_live_topics(M, _), Left),
    check('reason_live_forget/0 takes the topics back', Left, []).

%% The meanings of the object in every reading of T, with food given.
lima_objects(T, Os) :-
    findall(O, ( typology_read(spanish, T, IR, [food]), IR = clause(_, _, _, _, np(O, _, _, _)) ), Os0),
    sort(Os0, Os).

%% ---- French questions ------------------------------------------------------------

%% 1.39.0: the inversion (ty_inversion/3, invert(pronoun)), `est-ce que'
%% after a question word, and `quoi' after a preposition and in place
%% (ty_wh_tonic/3).
french_questions :-
    section('French questions: the inversion, qu''est-ce que, quoi'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    Rows = [ 'Le garçon voit-il le chien?'-question(clause(see, present, pos, B, D)),
             'La fille dort-elle?'-question(clause(sleep, present, pos, G, none)),
             'Les filles voient-elles le chien?'-question(clause(see, present, pos, np(girl, pl, def, []), D)),
             'Le garçon ne voit-il pas le chien?'-question(clause(see, present, neg, B, D)),
             'Le garçon le voit-il?'-question(clause(see, present, pos, B, pron(3, sg, m))),
             'Vois-tu le chien?'-question(clause(see, present, pos, pron(2, sg, _), D)),
             'Pense-t-il à la fille?'-question(clause(think, present, pos, pron(3, sg, m), G)),
             'La maison est-elle grande?'-question(copula(present, pos, np(house, sg, def, []), adj([big]))),
             'Est-elle grande?'-question(copula(present, pos, pron(3, sg, f), adj([big]))),
             'Qu\'est-ce que le garçon voit?'-question(clause(see, present, pos, B, wh(what))),
             'Qui est-ce que la fille voit?'-question(clause(see, present, pos, G, wh(who))),
             'Que voit-il?'-question(clause(see, present, pos, pron(3, sg, m), wh(what))),
             'À quoi pense le garçon?'-question(clause(think, present, pos, B, wh(what))),
             'La fille voit quoi?'-question(clause(see, present, pos, G, wh(what))) ],
    forall(member(T-Want, Rows),
           ( findall(IR, typology_read(french, T, IR), IRs),
             ( member(IR1, IRs), IR1 =@= Want -> X = read ; X = IRs ),
             atomic_list_concat(['French: read ', T], Label),
             check(Label, X, read) )),
    forall(member(T-Why, [ 'Le garçon voit il le chien?'-'a pronoun after the verb is joined to it',
                           'Pense-il à la fille?'-'between two vowels the join is -t-',
                           'Voit-t-il le chien?'-'-t- only between two vowels',
                           'Le garçon voit-elle le chien?'-'the pronoun agrees with the subject',
                           'Il voit-il le chien?'-'a pronoun subject has one place',
                           'À que pense le garçon?'-'after a preposition what is quoi',
                           'Quoi voit le garçon?'-'what that opens the question is que' ]),
           ( ( typology_read(french, T, _) -> X = read ; X = refused ),
             atomic_list_concat(['French: not read: ', T, ' (', Why, ')'], Label),
             check(Label, X, refused) )),
    forall(member(IR-Want, [ question(clause(see, present, pos, pron(3, sg, m), D))-'Est-ce qu\'il voit le chien?',
                             question(clause(think, present, pos, B, wh(what)))-'À quoi pense le garçon?',
                             question(clause(see, present, pos, pron(3, sg, f), wh(what)))-'Que voit-elle?' ]),
           ( typology_write(french, IR, T),
             atomic_list_concat(['French: write ', Want], Label),
             check(Label, T, Want) )),
    typology_translate(english, french, 'What does the boy think about?', F1),
    check('English into French: quoi after the preposition', F1, 'À quoi pense le garçon?'),
    typology_translate(french, english, 'Le garçon voit-il le chien?', E2),
    check('French into English: the inversion is a yes or no question', E2, 'Does the boy see the dog?'),
    findall(M, ( typology_check(french, Ms), member(M, Ms) ), M3),
    check('typology_check/2: the French template lacks nothing', M3, []),
    assertz(ty_question(tiny, yes_no, clause, invert(pronoun))),
    findall(M, ( typology_check(tiny, Ms4), member(M, Ms4), M == inversion ), M4),
    retractall(ty_question(tiny, _, _, _)),
    check('typology_check/2: invert(pronoun) wants ty_inversion/3', M4, [inversion]).

%% ---- the future and the perfect -------------------------------------------------

%% 1.40.0: the tenses future and perfect: rows, ty_tense_form/5 patterns of
%% words and another form, the participle (ty_participle/3), its agreement
%% with an object clitic (Italian, French) and, in the patterns of a class
%% of verbs (essere, être), with the subject; the French verb split at its
%% auxiliary; and the import's participles and futures.
tenses :-
    section('the future and the perfect'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    Bs = np(boy, pl, def, []), Gs = np(girl, pl, def, []),
    Rows = [ english-clause(see, future, pos, B, D)-'The boy will see the dog.',
             english-clause(see, future, neg, B, D)-'The boy will not see the dog.',
             english-clause(see, perfect, pos, B, D)-'The boy has seen the dog.',
             english-clause(see, perfect, neg, Bs, D)-'The boys have not seen the dog.',
             english-clause(see, perfect, pos, pron(1, sg, _), D)-'I have seen the dog.',
             english-clause(walk, perfect, pos, B, none)-'The boy has walked.',
             english-clause(speak, perfect, pos, G, none)-'The girl has spoken.',
             english-question(clause(see, future, pos, B, D))-'Will the boy see the dog?',
             english-question(clause(see, perfect, neg, B, D))-'Has the boy not seen the dog?',
             spanish-clause(see, future, pos, B, D)-'El niño verá al perro.',
             spanish-clause(see, perfect, neg, Bs, D)-'Los niños no han visto al perro.',
             spanish-clause(see, perfect, pos, B, pron(3, sg, f))-'El niño la ha visto.',
             italian-clause(see, future, pos, B, D)-'Il ragazzo vedrà il cane.',
             italian-clause(see, perfect, pos, B, pron(3, sg, f))-'Il ragazzo l\'ha vista.',
             italian-clause(see, perfect, neg, B, pron(3, pl, m))-'Il ragazzo non li ha visti.',
             italian-clause(go, perfect, pos, Gs, none)-'Le ragazze sono andate.',
             italian-clause(go, perfect, pos, pron(1, sg, f), none)-'Sono andata.',
             french-clause(see, future, neg, B, D)-'Le garçon ne verra pas le chien.',
             french-clause(see, perfect, neg, B, D)-'Le garçon n\'a pas vu le chien.',
             french-clause(see, perfect, neg, B, pron(3, sg, f))-'Le garçon ne l\'a pas vue.',
             french-clause(go, perfect, pos, G, none)-'La fille est allée.',
             french-clause(go, perfect, neg, B, none)-'Le garçon n\'est pas allé.',
             french-question(clause(see, perfect, pos, pron(3, sg, m), wh(what)))-'Qu\'a-t-il vu?',
             persian-clause(see, future, pos, B, D)-'پسر سگ را خواهد دید.',
             persian-clause(see, perfect, neg, Bs, D)-'پسرها سگ را ندیده\x200C\اند.',
             persian-clause(think, future, pos, B, G)-'پسر به دختر فکر خواهد کرد.' ],
    forall(member(L-IR-Want, Rows),
           ( typology_write(L, IR, T),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), I1 =@= IR -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    forall(member(L-T-Why, [ english-'The boy has saw the dog.'-'the participle, not the past',
                             english-'He will sees the dog.'-'will before the base',
                             spanish-'El niño ha vio al perro.'-'haber before the participle',
                             italian-'Il ragazzo l\'ha visti.'-'the participle agrees with the clitic',
                             italian-'La ragazza ha andata.'-'andare takes essere',
                             french-'Le garçon n\'a vu pas le chien.'-'pas after the auxiliary',
                             french-'La fille est allé.'-'the participle agrees with the subject',
                             french-'Le garçon a allé.'-'aller takes être' ]),
           ( ( typology_read(L, T, _) -> X = read ; X = refused ),
             atomic_list_concat([L, ': not read: ', T, ' (', Why, ')'], Label),
             check(Label, X, refused) )),
    forall(member(L-T-Want, [ french-'N\'a-t-il pas vu le chien?'-question(clause(see, perfect, neg, pron(3, sg, m), D)),
                              french-'Le garçon a-t-il vu le chien?'-question(clause(see, perfect, pos, B, D)),
                              english-'Has he seen the dog?'-question(clause(see, perfect, pos, pron(3, sg, m), D)) ]),
           ( findall(I, typology_read(L, T, I), Is),
             ( member(I1, Is), I1 =@= Want -> X = read ; X = Is ),
             atomic_list_concat([L, ': read ', T], Label),
             check(Label, X, read) )),
    typology_answer(english, question(clause(see, future, pos, B, D)), pos, echo, A1),
    check('English: the echo of a future', A1, 'Yes, he will.'),
    typology_answer(english, question(clause(see, perfect, pos, B, D)), neg, echo, A2),
    check('English: the echo of a perfect', A2, 'No, he has not.'),
    forall(member(F-To-S-Want, [ spanish-english-'La niña ha hablado.'-'The girl has spoken.',
                                 english-italian-'The girls have gone.'-'Le ragazze sono andate.',
                                 english-spanish-'The boy will speak.'-'El niño hablará.',
                                 italian-english-'Il ragazzo parlerà.'-'The boy will speak.',
                                 french-italian-'Le garçon l\'a vue.'-'Il ragazzo l\'ha vista.' ]),
           ( typology_translate(F, To, S, Out),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, Out, Want) )),
    ( ty_participle(spanish, err, equivocado) -> P1 = yes ; P1 = no ),
    check('the import: a participle the vocabulary states', P1, yes),
    ( ty_verb(spanish, have, future, sg(1), pos, ['tendré']) -> P2 = yes ; P2 = no ),
    check('the import: a future on the stem of the infinitive (tener)', P2, yes),
    ( ty_verb(spanish, make, future, sg, pos, ['hará']), ty_verb(spanish, make, future, sg(1), pos, ['haré']) -> P3 = yes ; P3 = no ),
    check('the import: a future the vocabulary states, and its stem', P3, yes),
    assertz(ty_verb_class(tiny, see, odd)),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms), M = verb_class(_, _) ), M4),
    retractall(ty_verb_class(tiny, _, _)),
    check('typology_check/2: a verb class with no pattern', M4, [verb_class(see, odd)]).

%% ---- the polite you -------------------------------------------------------------

%% 1.41.0: the polite `you', pron(polite, Number, Kind): its own agreement
%% key, polite(Number), which ty_polite/3 maps to the form it takes (Spanish
%% and Italian one person the third person's, French and Persian the
%% second plural's), its own pronouns, never a dropped subject.
polite :-
    section('the polite you'),
    D = np(dog, sg, def, []),
    IR1 = clause(see, present, pos, pron(polite, sg, _), D),
    findall(L-T, ( member(L, [english, spanish, italian, persian, french]), typology_write(L, IR1, T) ), Ts1),
    check('the polite you sees the dog, five times', Ts1,
          [english-'You see the dog.', spanish-'Usted ve al perro.', italian-'Lei vede il cane.',
           persian-'شما سگ را می\x200C\بینید.', french-'Vous voyez le chien.']),
    Rows = [ spanish-clause(see, present, pos, pron(polite, pl, _), D)-'Ustedes ven al perro.',
             spanish-copula(present, pos, pron(polite, sg, m), adj([small]))-'Usted es pequeño.',
             spanish-clause(see, present, pos, pron(1, sg, _), pron(polite, sg, f))-'La veo.',
             spanish-clause(sleep, present, pos, of(pron(polite, sg, _), D), none)-'Su perro duerme.',
             italian-clause(see, present, pos, pron(polite, pl, _), D)-'Voi vedete il cane.',
             italian-clause(see, present, pos, pron(1, sg, _), pron(polite, sg, _))-'La vedo.',
             french-copula(present, pos, pron(polite, sg, m), adj([small]))-'Vous êtes petit.',
             french-clause(sleep, present, pos, of(pron(polite, sg, _), D), none)-'Votre chien dort.',
             french-question(clause(see, present, pos, pron(polite, sg, _), D))-'Est-ce que vous voyez le chien?',
             persian-clause(sleep, present, pos, of(pron(polite, sg, _), D), none)-'سگتان می\x200C\خوابد.' ],
    forall(member(L-IR-Want, Rows),
           ( typology_write(L, IR, T),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    forall(member(L-T-IR, [ spanish-'Duerme.'-clause(sleep, present, pos, pron(polite, _, _), none),
                            persian-'کوچک نیستید.'-copula(present, neg, pron(polite, _, _), adj([small])) ]),
           ( ( typology_read(L, T, IR) -> X = read ; X = refused ),
             atomic_list_concat([L, ': ', T, ' has no polite subject: it is never dropped'], Label),
             check(Label, X, refused) )),
    forall(member(F-To-S-Want, [ spanish-english-'Usted ve al perro.'-'You see the dog.',
                                 spanish-french-'Usted ve al perro.'-'Vous voyez le chien.',
                                 spanish-italian-'Ustedes ven al perro.'-'Voi vedete il cane.',
                                 english-spanish-'You see the dog.'-'Ves al perro.' ]),
           ( typology_translate(F, To, S, Out),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, Out, Want) )),
    typology_answer(english, question(IR1), pos, echo, A1),
    check('English: the polite you answers I', A1, 'Yes, I do.'),
    assertz(ty_pronoun(tiny, s, [thou], [[polite, sg]])),
    findall(M, ( typology_check(tiny, Ms), member(M, Ms), M = polite(_) ), M2),
    retractall(ty_pronoun(tiny, _, _, _)),
    check('typology_check/2: a polite pronoun wants ty_polite/3', M2, [polite(pl), polite(sg)]).

%% A reading of a verb's other sense (`view' for `see', `little' for
%% `small'): the checks above want the first sense's.
ty_meanings_other(IR) :-
    ( IR = question(C) -> true ; C = IR ),
    ( C = clause(V, _, _, _, _) ; C = clause(V, _, _, _, _, _) ; C = copula(_, _, _, adj([V])) ),
    memberchk(V, [view, little]), !.

%% The English rows a test language is made of, under another name.
english_rows_as(L) :-
    forall(( member(F, [ty_order(english, clause, _), ty_order(english, np, _), ty_order(english, pp, _),
                        ty_noun(english, _, _, _, _, _), ty_adjective(english, _, _, _, _),
                        ty_verb(english, _, _, _, _, _), ty_article(english, _, _, _, _),
                        ty_negation(english, _, _, _, _), ty_adposition(english, _, _),
                        ty_adjunct(english, _), ty_question(english, _, _, _), ty_wh(english, _),
                        ty_wh_word(english, _, _)]),
             call(F) ),
           ( F =.. [P, english|Args], G =.. [P, L|Args], assertz(G) )).

%% The object and the adjuncts of every reading of a Spanish sentence.
object_parts(T, Ps) :-
    findall(O-Js, ( typology_read(spanish, T, IR0),
                    ( IR0 = question(IR) -> true ; IR = IR0 ),
                    ( IR = clause(_, _, _, _, O), Js = []
                    ; IR = clause(_, _, _, _, O, Js) ) ), Ps0),
    sort(Ps0, Ps).

%% The meanings of hoja, the object, in every reading of a sentence.
hoja_meanings(T, Ms) :-
    findall(M, ( typology_read(spanish, T, IR), ir_object_noun(IR, M) ), Ms0),
    sort(Ms0, Ms).

ir_object_noun(clause(_, _, _, _, np(M, _, _, _)), M).
ir_object_noun(clause(_, _, _, _, np(M, _, _, _), _), M).

%% ---- the copula's future and perfect ------------------------------------------------

%% 1.44.0: ty_copula/6 rows of the future and the perfect in the six
%% templates; Italian `agree(stato)'; the German copula of two words split
%% as a verb is.
copula_tenses :-
    section('the copula\'s future and perfect'),
    D = np(dog, sg, def, []), H = np(house, sg, def, []),
    Rows = [ english-copula(future, pos, D, adj([small]))-'The dog will be small.',
             spanish-copula(future, pos, D, adj([small]))-'El perro será pequeño.',
             italian-copula(future, pos, D, adj([small]))-'Il cane sarà piccolo.',
             persian-copula(future, pos, D, adj([small]))-'سگ کوچک خواهد بود.',
             french-copula(future, pos, D, adj([small]))-'Le chien sera petit.',
             german-copula(future, pos, D, adj([small]))-'Der Hund wird klein sein.',
             english-copula(perfect, neg, D, adj([small]))-'The dog has not been small.',
             spanish-copula(perfect, neg, D, adj([small]))-'El perro no ha sido pequeño.',
             italian-copula(perfect, neg, D, adj([small]))-'Il cane non è stato piccolo.',
             persian-copula(perfect, neg, D, adj([small]))-'سگ کوچک نبوده است.',
             french-copula(perfect, neg, D, adj([small]))-'Le chien n\'a pas été petit.',
             german-copula(perfect, neg, D, adj([small]))-'Der Hund ist nicht klein gewesen.',
             italian-copula(perfect, pos, H, adj([big]))-'La casa è stata grande.',
             italian-copula(perfect, pos, np(house, pl, def, []), adj([big]))-'Le case sono state grandi.',
             persian-copula(perfect, pos, np(house, pl, def, []), adj([big]))-'خانه\x200C\ها بزرگ بوده\x200C\اند.',
             spanish-copula(future, neg, D, pp(in, H))-'El perro no estará en la casa.',
             german-copula(future, neg, D, pp(in, H))-'Der Hund wird nicht im Haus sein.',
             italian-copula(perfect, pos, pron(1, sg, f), adj([small]))-'Sono stata piccola.',
             french-copula(future, neg, pron(1, pl, m), adj([small]))-'Nous ne serons pas petits.',
             english-question(copula(future, pos, D, adj([small])))-'Will the dog be small?',
             german-question(copula(future, pos, D, adj([small])))-'Wird der Hund klein sein?',
             german-question(copula(perfect, pos, D, adj([small])))-'Ist der Hund klein gewesen?',
             german-question(copula(future, pos, D, wh(where)))-'Wo wird der Hund sein?',
             german-question(copula(present, pos, D, wh(where)))-'Wo ist der Hund?',
             italian-question(copula(perfect, neg, pron(2, sg, m), adj([small])))-'Non sei stato piccolo?',
             german-clause(sleep, present, pos, rel(D, copula(future, pos, gap, adj([small]))), none)-'Der Hund, der klein sein wird, schläft.',
             german-clause(sleep, present, pos, rel(D, copula(perfect, neg, gap, adj([small]))), none)-'Der Hund, der nicht klein gewesen ist, schläft.' ],
    forall(member(L-IR-Want, Rows),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    forall(member(T-P-Want, [future-pos-'Yes, it will.', perfect-neg-'No, it has not.',
                             present-pos-'Yes, it is.', present-neg-'No, it is not.']),
           ( typology_answer(english, question(copula(T, pos, D, adj([small]))), P, echo, A),
             atomic_list_concat(['English echo: ', Want], Label),
             check(Label, A, Want) )).

%% ---- the imperfect, the conditional and the pluperfect -------------------------------

%% 1.45.0: hand rows and the import's rows of the imperfect and the
%% conditional, patterns of the pluperfect, and a tense written as another
%% (ty_tense_like/4: English and German imperfect the past, the copula's
%% imperfect its past, Persian conditional the imperfect).
other_tenses :-
    section('the imperfect, the conditional and the pluperfect'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []), G = np(girl, sg, def, []),
    H = np(house, sg, def, []),
    Rows = [ spanish-clause(see, imperfect, pos, B, D)-'El niño veía al perro.',
             italian-clause(see, imperfect, neg, B, D)-'Il ragazzo non vedeva il cane.',
             french-clause(see, imperfect, neg, B, D)-'Le garçon ne voyait pas le chien.',
             persian-clause(see, imperfect, pos, B, D)-'پسر سگ را می‌دید.',
             english-clause(see, conditional, pos, B, D)-'The boy would see the dog.',
             spanish-clause(see, conditional, neg, B, D)-'El niño no vería al perro.',
             italian-clause(see, conditional, pos, B, D)-'Il ragazzo vedrebbe il cane.',
             french-clause(see, conditional, pos, B, D)-'Le garçon verrait le chien.',
             german-clause(see, conditional, neg, B, D)-'Der Junge würde den Hund nicht sehen.',
             english-clause(see, pluperfect, neg, B, D)-'The boy had not seen the dog.',
             spanish-clause(see, pluperfect, pos, B, D)-'El niño había visto al perro.',
             italian-clause(see, pluperfect, pos, B, D)-'Il ragazzo aveva visto il cane.',
             french-clause(see, pluperfect, neg, B, D)-'Le garçon n\'avait pas vu le chien.',
             german-clause(see, pluperfect, pos, B, D)-'Der Junge hatte den Hund gesehen.',
             persian-clause(see, pluperfect, neg, B, D)-'پسر سگ را ندیده بود.',
             italian-clause(go, pluperfect, pos, G, none)-'La ragazza era andata.',
             french-clause(go, pluperfect, pos, G, none)-'La fille était allée.',
             german-clause(go, pluperfect, pos, G, none)-'Das Mädchen war gegangen.',
             spanish-clause(see, imperfect, pos, pron(1, pl, m), D)-'Veíamos al perro.',
             french-clause(see, pluperfect, pos, pron(1, sg, m), D)-'J\'avais vu le chien.',
             persian-clause(see, pluperfect, pos, pron(1, sg, m), D)-'سگ را دیده بودم.',
             english-question(clause(see, pluperfect, neg, B, D))-'Had the boy not seen the dog?',
             german-question(clause(see, conditional, pos, B, D))-'Würde der Junge den Hund sehen?',
             english-copula(conditional, neg, D, adj([small]))-'The dog would not be small.',
             spanish-copula(conditional, pos, D, pp(in, H))-'El perro estaría en la casa.',
             italian-copula(pluperfect, neg, H, adj([big]))-'La casa non era stata grande.',
             french-copula(pluperfect, pos, D, adj([small]))-'Le chien avait été petit.',
             german-copula(pluperfect, neg, H, adj([big]))-'Das Haus war nicht groß gewesen.',
             persian-copula(pluperfect, pos, D, adj([small]))-'سگ کوچک بوده بود.',
             german-clause(sleep, present, pos, rel(D, copula(conditional, pos, gap, adj([small]))), none)-'Der Hund, der klein sein würde, schläft.',
             german-clause(sleep, present, pos, rel(D, clause(see, pluperfect, pos, B, gap)), none)-'Der Hund, den der Junge gesehen hatte, schläft.' ],
    forall(member(L-IR-Want, Rows),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    %% A tense written as another, read back as that tense.
    Likes = [ english-clause(see, imperfect, pos, B, D)-'The boy saw the dog.'-past,
              german-clause(see, imperfect, neg, B, D)-'Der Junge sah den Hund nicht.'-past,
              spanish-copula(imperfect, pos, D, adj([small]))-'El perro era pequeño.'-past,
              persian-clause(see, conditional, pos, B, D)-'پسر سگ را می‌دید.'-imperfect,
              persian-copula(conditional, pos, D, adj([small]))-'سگ کوچک بود.'-past ],
    forall(member(L-IR-Want-As, Likes),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': written as another tense: ', Want], Label),
             check(Label, T, Want),
             ( once(typology_read(L, T, I)), ( I = clause(_, TR, _, _, _) ; I = clause(_, TR, _, _, _, _) ; I = copula(TR, _, _, _) ) -> true ; TR = none ),
             atomic_list_concat([L, ': read back in the tense it is written as: ', Want], Label2),
             check(Label2, TR, As) )),
    forall(member(F-To-S-Want, [ spanish-english-'El niño veía al perro.'-'The boy saw the dog.',
                                 spanish-german-'El niño había visto al perro.'-'Der Junge hatte den Hund gesehen.',
                                 italian-french-'La ragazza era andata.'-'La fille était allée.',
                                 english-spanish-'The boy would see the dog.'-'El niño vería al perro.',
                                 italian-spanish-'I medici mangerebbero le mele.'-'Los médicos comerían las manzanas.',
                                 english-italian-'The house had been big.'-'La casa era stata grande.',
                                 french-german-'Les filles étaient allées.'-'Die Mädchen waren gegangen.' ]),
           ( ( typology_translate(F, To, S, X) -> true ; X = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, X, Want) )),
    forall(member(Q-P-Want, [ clause(see, conditional, pos, B, D)-pos-'Yes, he would.',
                              clause(see, pluperfect, pos, B, D)-neg-'No, he had not.',
                              copula(conditional, pos, D, adj([small]))-pos-'Yes, it would.' ]),
           ( typology_answer(english, question(Q), P, echo, A),
             atomic_list_concat(['English echo: ', Want], Label),
             check(Label, A, Want) )),
    findall(V-W, ( member(V, [eat, make, say]), once(ty_verb(spanish, V, conditional, sg, pos, [W])) ), Cs),
    check('the import\'s Spanish conditional on the future\'s stem', Cs, [eat-'comería', make-'haría', say-'diría']),
    findall(V-W, ( member(V, [eat, make, drink]), once(ty_verb(italian, V, imperfect, sg(1), pos, [W])) ), Is2),
    check('the import\'s Italian imperfect of the infinitive and its person', Is2, [eat-mangiavo, make-facevo, drink-bevevo]).

%% ---- the negative article: a subject's, and French pas de ----------------------------

%% 1.46.0: ty_negative_article_roles/2 (German [s, o, p]: `Kein Hund
%% schläft.') and ty_negative_article_keeps/1 (French: the negation stays
%% beside `de', `ne ... pas de').
negative_article :-
    section('the negative article: a subject\'s, and French pas de'),
    Di = np(dog, sg, indef, []), Dp = np(dog, pl, indef, []), D = np(dog, sg, def, []),
    B = np(boy, sg, def, []), Bi = np(boy, sg, indef, []),
    Rows = [ german-clause(sleep, present, neg, Di, none)-'Kein Hund schläft.',
             german-clause(sleep, present, neg, Dp, none)-'Keine Hunde schlafen.',
             german-clause(see, present, neg, Bi, Di)-'Kein Junge sieht einen Hund.',
             german-clause(see, present, neg, B, Di)-'Der Junge sieht keinen Hund.',
             german-copula(present, neg, Di, adj([small]))-'Kein Hund ist klein.',
             german-question(clause(sleep, present, neg, Di, none))-'Schläft kein Hund?',
             german-clause(sleep, present, pos, rel(D, clause(see, present, neg, gap, Di)), none)-'Der Hund, der keinen Hund sieht, schläft.',
             french-clause(see, present, neg, B, Di)-'Le garçon ne voit pas de chien.',
             french-clause(see, present, neg, B, Dp)-'Le garçon ne voit pas de chiens.',
             french-clause(see, present, neg, B, np(animal, pl, indef, []))-'Le garçon ne voit pas d\'animaux.',
             french-clause(see, perfect, neg, B, Di)-'Le garçon n\'a pas vu de chien.',
             french-clause(see, present, neg, pron(1, sg, m), Di)-'Je ne vois pas de chien.',
             french-clause(sleep, present, neg, Di, none)-'Un chien ne dort pas.',
             french-copula(present, neg, D, np(animal, sg, indef, []))-'Le chien n\'est pas un animal.',
             french-clause(see, present, neg, B, D)-'Le garçon ne voit pas le chien.',
             french-clause(see, present, pos, B, Di)-'Le garçon voit un chien.' ],
    forall(member(L-IR-Want, Rows),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    ( typology_read(french, 'Le garçon ne voit pas un chien.', _) -> R1 = read ; R1 = refused ),
    check('French: after a negation an indefinite object takes de, not un', R1, refused),
    forall(member(F-To-S-Want, [ german-english-'Kein Hund schläft.'-'A dog does not sleep.',
                                 english-french-'The boy does not see a dog.'-'Le garçon ne voit pas de chien.',
                                 french-german-'Je ne vois pas d\'animaux.'-'Ich sehe keine Tiere.',
                                 german-french-'Der Junge sieht keinen Hund.'-'Le garçon ne voit pas de chien.' ]),
           ( ( typology_translate(F, To, S, X) -> true ; X = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, X, Want) )).

%% ---- the predicate's adjectives joined by `and' --------------------------------------

%% 1.47.0: ty_and/2.
predicate_and :-
    section('the predicate\'s adjectives joined by and'),
    D = np(dog, sg, def, []), H = np(house, pl, def, []),
    Rows = [ english-copula(present, pos, D, adj([small, black]))-'The dog is small and black.',
             spanish-copula(present, pos, D, adj([small, black, big]))-'El perro es pequeño, negro y grande.',
             spanish-copula(present, pos, D, adj([small, important]))-'El perro es pequeño e importante.',
             italian-copula(past, neg, H, adj([big, red]))-'Le case non erano grandi e rosse.',
             french-copula(present, pos, D, adj([small, black]))-'Le chien est petit et noir.',
             german-copula(present, pos, D, adj([small, black]))-'Der Hund ist klein und schwarz.',
             german-clause(sleep, present, pos, rel(D, copula(present, pos, gap, adj([small, black]))), none)-'Der Hund, der klein und schwarz ist, schläft.',
             persian-copula(present, pos, D, adj([small, black]))-'سگ کوچک و سیاه است.',
             persian-copula(present, pos, D, adj([small, black, big]))-'سگ کوچک، سیاه و بزرگ است.',
             english-question(copula(present, pos, D, adj([small, black])))-'Is the dog small and black?',
             english-clause(sleep, present, pos, np(dog, sg, def, [small, black]), none)-'The small black dog sleeps.' ],
    forall(member(L-IR-Want, Rows),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    ( typology_read(english, 'The dog is small black.', _) -> R1 = read ; R1 = refused ),
    check('a predicate\'s two adjectives take and', R1, refused),
    typology_answer(english, question(copula(present, pos, D, adj([small, black]))), pos, echo, A),
    check('an answer keeps its comma', A, 'Yes, it is.'),
    typology_translate(spanish, german, 'El perro es pequeño, negro y grande.', G),
    check('Spanish into German, three adjectives', G, 'Der Hund ist klein, schwarz und groß.').

%% ---- the months: no article, and French en ----------------------------------------

%% 1.48.0: ty_bare_topic/2 and ty_adposition_topic/4.
months :-
    section('the months: no article, and French en'),
    B = np(boy, sg, def, []), M = np(march_month, sg, def, []),
    Rows = [ english-clause(sleep, present, pos, B, none, [pp(in, M)])-'The boy sleeps in March.',
             english-clause(sleep, present, pos, B, none, [pp(in, np(january, sg, def, []))])-'The boy sleeps in January.',
             spanish-clause(sleep, present, pos, B, none, [pp(in, M)])-'El niño duerme en marzo.',
             spanish-clause(sleep, present, pos, B, none, [pp(in, np(house, sg, def, []))])-'El niño duerme en la casa.',
             italian-clause(sleep, present, pos, B, none, [pp(in, np(january, sg, def, []))])-'Il ragazzo dorme in gennaio.',
             french-clause(sleep, present, pos, B, none, [pp(in, M)])-'Le garçon dort en mars.',
             french-clause(sleep, present, pos, B, none, [pp(in, np(house, sg, def, []))])-'Le garçon dort dans la maison.',
             german-clause(sleep, present, pos, B, none, [pp(in, M)])-'Der Junge schläft im März.',
             persian-clause(sleep, present, pos, B, none, [pp(in, M)])-'پسر در مارس می‌خوابد.',
             spanish-clause(see, present, pos, B, M)-'El niño ve marzo.' ],
    forall(member(L-IR-Want, Rows),
           ( ( typology_write(L, IR, T) -> true ; T = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(L, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat([L, ': read back: ', Want], Label2),
             check(Label2, R, read) )),
    ( typology_read(french, 'Le garçon dort dans mars.', _) -> R1 = read ; R1 = refused ),
    check('French: a month takes en, not dans', R1, refused),
    ( typology_read(spanish, 'El niño duerme en el marzo.', _) -> R2 = read ; R2 = refused ),
    check('Spanish: a month is still read with its article', R2, read),
    forall(member(F-To-S-Want, [ spanish-french-'El niño duerme en marzo.'-'Le garçon dort en mars.',
                                 german-english-'Der Junge schläft im März.'-'The boy sleeps in March.' ]),
           ( ( typology_translate(F, To, S, X) -> true ; X = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, X, Want) )).

%% ---- German: the possessive pronouns, and ans ----------------------------------

%% 1.49.0: the German possessive pronouns, their endings by the possessed's
%% case, the mixed declension after them, and `ans'.
german_possessives :-
    section('German: the possessive pronouns, and ans'),
    B = np(boy, sg, def, []), D = np(dog, sg, def, []),
    Rows = [ clause(sleep, present, pos, of(pron(1, sg, _), D), none)-'Mein Hund schläft.',
             clause(see, present, pos, B, of(pron(1, sg, _), np(dog, sg, def, [small])))-'Der Junge sieht meinen kleinen Hund.',
             clause(sleep, present, pos, of(pron(1, sg, _), np(dog, sg, def, [small])), none)-'Mein kleiner Hund schläft.',
             clause(sleep, present, pos, B, none, [pp(with, of(pron(1, sg, _), np(dog, sg, def, [small])))])-'Der Junge schläft mit meinem kleinen Hund.',
             clause(sleep, present, pos, of(pron(3, sg, m), np(cat, sg, def, [])), none)-'Seine Katze schläft.',
             clause(see, present, pos, B, of(pron(1, pl, _), np(house, sg, def, [])))-'Der Junge sieht unser Haus.',
             clause(see, present, pos, B, of(pron(2, pl, _), np(dog, sg, def, [])))-'Der Junge sieht euren Hund.',
             clause(see, present, pos, of(pron(2, sg, _), np(girl, pl, def, [small])), B)-'Deine kleinen Mädchen sehen den Jungen.',
             copula(present, pos, D, of(pron(1, sg, _), np(animal, sg, def, [])))-'Der Hund ist mein Tier.',
             clause(think, present, pos, B, np(girl, sg, def, []))-'Der Junge denkt ans Mädchen.' ],
    forall(member(IR-Want, Rows),
           ( ( typology_write(german, IR, T) -> true ; T = none ),
             atomic_list_concat(['German: ', Want], Label),
             check(Label, T, Want),
             ( findall(I, typology_read(german, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat(['German: read back: ', Want], Label2),
             check(Label2, R, read) )),
    ( typology_read(german, 'Der Junge sieht mein Hund.', _) -> R1 = read ; R1 = refused ),
    check('German: an accusative masculine takes meinen', R1, refused),
    forall(member(F-To-S-Want, [ spanish-german-'Mi perro duerme.'-'Mein Hund schläft.',
                                 english-german-'The boy sleeps with my small dog.'-'Der Junge schläft mit meinem kleinen Hund.',
                                 german-spanish-'Unser Haus ist groß.'-'Nuestra casa es grande.' ]),
           ( ( typology_translate(F, To, S, X) -> true ; X = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, X, Want) )).

%% ---- German: an adjunct first, the verb second ---------------------------------

%% 1.50.0: ty_adjunct_front(german, v2).
german_v2 :-
    section('German: an adjunct first, the verb second'),
    Rows = [ 'Heute schläft der Hund.'-clause(sleep, present, pos, np(dog, sg, def, []), none, [adv(today)])-'Der Hund schläft heute.',
             'Im Haus schläft der Hund.'-clause(sleep, present, pos, np(dog, sg, def, []), none, [pp(in, np(house, sg, def, []))])-'Der Hund schläft im Haus.',
             'Heute hat der Junge den Hund gesehen.'-clause(see, perfect, pos, np(boy, sg, def, []), np(dog, sg, def, []), [adv(today)])-'Der Junge hat den Hund heute gesehen.',
             'Heute sieht der Junge den Hund nicht.'-clause(see, present, neg, np(boy, sg, def, []), np(dog, sg, def, []), [adv(today)])-'Der Junge sieht den Hund heute nicht.',
             'Heute schläft kein Hund.'-clause(sleep, present, neg, np(dog, sg, indef, []), none, [adv(today)])-'Kein Hund schläft heute.' ],
    forall(member(S-IR-Want, Rows),
           ( findall(I, typology_read(german, S, I), Is),
             atomic_list_concat(['German: read: ', S], Label),
             check(Label, Is, [IR]),
             ( typology_write(german, IR, T) -> true ; T = none ),
             atomic_list_concat(['German: written at the end: ', Want], Label2),
             check(Label2, T, Want) )),
    ( typology_read(german, 'Heute der Hund schläft.', _) -> R1 = read ; R1 = refused ),
    check('German: an adjunct first takes the verb second', R1, refused),
    ( typology_read(german, 'Der Hund, der heute schläft, ist klein.', R2) -> true ; R2 = none ),
    check('German: a relative clause keeps its verb last', R2,
          copula(present, pos, rel(np(dog, sg, def, []), clause(sleep, present, pos, gap, none, [adv(today)])), adj([small]))),
    typology_translate(german, english, 'Heute schläft der Hund.', E),
    check('German into English', E, 'The dog sleeps today.').

%% 1.51.0: German `dessen' and `deren', a possessive relative pronoun that
%% agrees with the head (ty_relative_possessive/3's head(Features)); the
%% possessed after it takes no article, its adjectives strong, in the case
%% of its role or of the adposition.
german_dessen :-
    section('German: dessen and deren'),
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), C = np(cat, sg, def, []),
    D = np(dog, sg, def, []), H = np(house, sg, def, []),
    Rows = [ 'Der Junge, dessen Hund schläft, schläft.'-
                 clause(sleep, present, pos, rel(B, clause(sleep, present, pos, of(gap, D), none)), none),
             'Die Katze, deren Hund schläft, schläft.'-
                 clause(sleep, present, pos, rel(C, clause(sleep, present, pos, of(gap, D), none)), none),
             'Die Jungen, deren Hund schläft, schlafen.'-
                 clause(sleep, present, pos, rel(np(boy, pl, def, []), clause(sleep, present, pos, of(gap, D), none)), none),
             'Das Mädchen, dessen Haus der Hund sieht, schläft.'-
                 clause(sleep, present, pos, rel(G, clause(see, present, pos, D, of(gap, H))), none),
             'Der Junge, dessen kleiner Hund schläft, schläft.'-
                 clause(sleep, present, pos, rel(B, clause(sleep, present, pos, of(gap, np(dog, sg, def, [small])), none)), none),
             'Die Katze, deren kleinen Hund der Junge sieht, schläft.'-
                 clause(sleep, present, pos, rel(C, clause(see, present, pos, B, of(gap, np(dog, sg, def, [small])))), none),
             'Das Mädchen sieht den Jungen, in dessen kleinem Haus der Hund schläft.'-
                 clause(see, present, pos, G, rel(B, clause(sleep, present, pos, D, none, [pp(in, of(gap, np(house, sg, def, [small])))]))) ],
    forall(member(S-IR, Rows),
           ( findall(I, typology_read(german, S, I), Is),
             atomic_list_concat(['German: read: ', S], Label),
             check(Label, Is, [IR]),
             ( typology_write(german, IR, T) -> true ; T = none ),
             atomic_list_concat(['German: written: ', S], Label2),
             check(Label2, T, S) )),
    forall(member(S3, [ 'Der Junge, deren Hund schläft, schläft.',
                        'Die Katze, dessen Hund schläft, schläft.',
                        'Der Junge, dessen der Hund schläft, schläft.',
                        'Die Katze, deren kleinen Hund schläft, schläft.' ]),
           ( ( typology_read(german, S3, _) -> R3 = read ; R3 = refused ),
             atomic_list_concat(['German: refused: ', S3], Label3),
             check(Label3, R3, refused) )),
    typology_translate(english, german, 'The girl sees the boy whose dog sleeps.', G4),
    check('English into German: whose is dessen', G4, 'Das Mädchen sieht den Jungen, dessen Hund schläft.'),
    typology_translate(german, spanish, 'Die Katze, deren Hund schläft, schläft.', S5),
    check('German into Spanish: deren is cuyo', S5, 'El gato cuyo perro duerme duerme.').

%% 1.52.0: a German statement's object first and the verb second
%% (ty_object_front/2), where the first word cannot begin a subject.
german_object_first :-
    section('German: an object first, the verb second'),
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), D = np(dog, sg, def, []),
    Rows = [ 'Den Hund sieht der Junge.'-clause(see, present, pos, B, D)-'Der Junge sieht den Hund.',
             'Einen Hund sieht das Mädchen.'-clause(see, present, pos, G, np(dog, sg, indef, []))-'Das Mädchen sieht einen Hund.',
             'Den Hund hat der Junge gesehen.'-clause(see, perfect, pos, B, D)-'Der Junge hat den Hund gesehen.',
             'Den kleinen Hund sieht der Junge nicht.'-clause(see, present, neg, B, np(dog, sg, def, [small]))-'Der Junge sieht den kleinen Hund nicht.',
             'Keinen Hund sieht der Junge.'-clause(see, present, neg, B, np(dog, sg, indef, []))-'Der Junge sieht keinen Hund.',
             'Ihn sieht das Mädchen.'-clause(see, present, pos, G, pron(3, sg, m))-'Das Mädchen sieht ihn.',
             'Den Hund sieht der Junge heute.'-clause(see, present, pos, B, D, [adv(today)])-'Der Junge sieht den Hund heute.' ],
    forall(member(S-IR-Want, Rows),
           ( findall(I, typology_read(german, S, I), Is),
             atomic_list_concat(['German: read: ', S], Label),
             check(Label, Is, [IR]),
             ( typology_write(german, IR, T) -> true ; T = none ),
             atomic_list_concat(['German: written with the subject first: ', Want], Label2),
             check(Label2, T, Want) )),
    findall(I3, typology_read(german, 'Die Katze sieht das Mädchen.', I3), Is3),
    check('German: die and das may begin a subject, so the cat sees', Is3,
          [clause(see, present, pos, np(cat, sg, def, []), G)]),
    forall(member(S4, [ 'Den Hund der Junge sieht.', 'Den Hund sieht den Jungen.',
                        'Der Hund, den sieht der Junge, schläft.', 'Welchen Hund sieht der Junge.' ]),
           ( ( typology_read(german, S4, _) -> R4 = read ; R4 = refused ),
             atomic_list_concat(['German: refused: ', S4], Label4),
             check(Label4, R4, refused) )),
    typology_translate(german, english, 'Den Hund sieht der Junge.', E),
    check('German into English', E, 'The boy sees the dog.').

%% 1.57.0: the English verbs in the class design. A class of the
%% conjugation is one fact (ty_conjugation/3), a verb of a class one fact
%% (ty_verb_in/4, templates/english-verbs.pl), an irregular verb one fact
%% with the parts its class does not make (ty_irregular_verb/5); the import
%% picks a class by a pattern of letters (ty_class_when/4).
english_verbs :-
    section('the English verbs: the classes of the conjugation, then the verbs'),
    findall(V-Ws-P, ( member(V, [walk, study, play, like, watch, fix, stop, admit, panic, go, buy, have, see]),
                      findall(W, ( member(T-N, [present-sg, present-pl, past-sg]), ty_verb(english, V, T, N, pos, [W]) ), Ws),
                      ( ty_participle(english, V, P) -> true ; P = none ) ), Fs),
    check('the forms a class makes, and an irregular verb''s own', Fs,
          [walk-[walks, walk, walked]-walked, study-[studies, study, studied]-studied,
           play-[plays, play, played]-played, like-[likes, like, liked]-liked,
           watch-[watches, watch, watched]-watched, fix-[fixes, fix, fixed]-fixed,
           stop-[stops, stop, stopped]-stopped, admit-[admits, admit, admitted]-admitted,
           panic-[panics, panic, panicked]-panicked, go-[goes, go, went]-gone,
           buy-[buys, buy, bought]-bought, have-[has, have, had]-had, see-[sees, see, saw]-seen]),
    findall(C2, ( member(V2, [stop, plan, visit, rain]), ty_verb_in(english, V2, _, C2) ), Cs2),
    check('the import''s class: one vowel before a consonant that doubles, else the first', Cs2,
          [double, double, regular, regular]),
    aggregate_all(count, ty_verb_in(english, _, _, _), NI),
    ( NI >= 3800 -> R3 = enough ; R3 = NI ),
    check('3 800 English verbs or more, each in its class', R3, enough),
    findall(N4, ( typology_load(english), aggregate_all(count, ty_verb(english, _, _, _, _, _), N4) ), [N4a]),
    aggregate_all(count, ty_verb(english, _, _, _, _, _), N4b),
    check('a reload makes each form once', N4a, N4b),
    assertz(ty_conjugation(tiny, regular, [present(sg)-[x-xs], past(sg)-present(sg)])),
    assertz(ty_verb_in(tiny, run, run, regular)),
    assertz(ty_verb_in(tiny, hop, hop, odd)),
    findall(X5, ( typology_check(tiny, M5), member(X5, M5), ( X5 = verb_part(_, _) ; X5 = conjugation(_) ) ), Xs5),
    retractall(ty_conjugation(tiny, _, _)), retractall(ty_verb_in(tiny, _, _, _)),
    check('a part its class makes no form of, and a class no row defines', Xs5,
          [conjugation(odd), verb_part(run, past(sg)), verb_part(run, present(sg))]),
    findall(IR6, typology_read(english, 'The girl has studied the book.', IR6), IRs6),
    check('read', IRs6, [clause(study, perfect, pos, np(girl, sg, def, []), np(book, sg, def, []))]).

%% 1.65.0: the subordinate clause. sub(Kind, Main, Clause): a statement and
%% a clause of if, when or because, after it or, where the language allows,
%% before it; German's verb last in it.
subordinate :-
    section('the subordinate clause'),
    B = np(boy, sg, def, []), Dg = np(dog, sg, def, []),
    S1 = clause(sleep, present, pos, B, none), S2 = clause(sleep, present, pos, Dg, none),
    forall(member(T-Want, [
               'Something is mortal if it is human.'-[sub(if, copula(present, pos, qp(some, thing), adj([mortal])),
                                                          copula(present, pos, pron(3, sg, n), adj([human])))],
               'The boy sleeps because the dog sleeps.'-[sub(because, S1, S2)],
               'If the dog sleeps, the boy sleeps.'-[sub(if, S1, S2)],
               'If the dog sleeps the boy sleeps.'-[sub(if, S1, S2)],
               'The boy sleeps if.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    findall(K2, typology_read(german, 'Der Junge schläft, wenn der Hund schläft.', sub(K2, _, _)), Ks2),
    check('German: wenn is if and when', Ks2, [if, when]),
    ( typology_read(german, 'Der Junge schläft, wenn der Hund schläft nicht.', _) -> R3 = read ; R3 = refused ),
    check('German: the verb last', R3, refused),
    IR4 = sub(because, S1, clause(see, present, pos, np(girl, sg, def, []), Dg)),
    forall(member(L5-Want5, [english-'The boy sleeps because the girl sees the dog.',
                             spanish-'El niño duerme porque la niña ve al perro.',
                             italian-'Il ragazzo dorme perché la ragazza vede il cane.',
                             french-'Le garçon dort parce que la fille voit le chien.',
                             german-'Der Junge schläft, weil das Mädchen den Hund sieht.',
                             persian-'پسر می‌خوابد چون دختر سگ را می‌بیند.']),
           ( ( typology_write(L5, IR4, W5) -> true ; W5 = none ),
             atomic_list_concat([L5, ': ', Want5], Label5),
             check(Label5, W5, Want5) )),
    ( typology_write(french, sub(if, S1, clause(see, present, pos, pron(3, sg, m), Dg)), W6) -> true ; W6 = none ),
    check('French: si is s\' before il', W6, 'Le garçon dort s\'il voit le chien.'),
    findall(M7, ty_ir_meaning(IR4, M7), Ms7),
    check('the meanings of both clauses', Ms7, [sleep, boy, see, girl, dog]).

%% 1.81.0: A NOUN PHRASE ALONE is a sentence, phrase(NP), read after every
%% other reading (a clause reads as a clause), written in every language;
%% a pronoun of the next sentence may stand for its noun.
phrases :-
    section('a noun phrase alone'),
    forall(member(T-Want, [
               'A heavy coat.'-[phrase(np(coat, sg, indef, [heavy]))],
               'Good taste.'-[phrase(np(taste, sg, mass, [good]))],
               'The portals of the cathedral.'-[phrase(of(np(cathedral, sg, def, []), np(portal, pl, def, [])))],
               'The dog sleeps.'-[clause(sleep, present, pos, np(dog, sg, def, []), none)],
               'Vital signs.'-[phrase(np(sign, pl, indef, [vital])), clause(sign, present, pos, name('Vital'), none)],
               'This time he succeeded.'-[clause(succeed, past, pos, pron(3, sg, m), none, [time(np(time, sg, this, []))])],
               'A heavy coat?'-[],
               'Which dog.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    findall(R1, typology_read(english, 'Dry sobs.', R1), [R1a, R1b|_]),
    check('English: Dry sobs., the phrase first', R1a, phrase(np(sob, pl, indef, [dry]))),
    ( R1b = clause(dry, imperative, _, _, _) -> V1 = command ; V1 = R1b ),
    check('... and the command after it (since 1.82.0)', V1, command),
    IR2 = phrase(np(dog, sg, def, [big])),
    forall(member(L2-Want2, [english-'The big dog.', spanish-'El perro grande.', italian-'Il cane grande.',
                             french-'Le grand chien.', german-'Der große Hund.', persian-'سگ بزرگ.']),
           ( ( typology_write(L2, IR2, W2), typology_read(L2, W2, IR2b), IR2b == IR2 -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2, ', and read back'], Label2),
             check(Label2, W2, Want2) )),
    ( typology_write(english, phrase(and([np(mine, pl, indef, []), np(trap, pl, indef, [])])), W3) -> true ; W3 = none ),
    check('a coordination alone', W3, 'Mines and traps.'),
    typology_read_text(english, ['A big dog.', 'It sleeps.'], IRs4),
    check('a pronoun of the next sentence stands for its noun', IRs4,
          [phrase(np(dog, sg, indef, [big])), clause(sleep, present, pos, pron(3, sg, ref(dog)), none)]),
    findall(M5, ty_ir_meaning(phrase(of(np(cathedral, sg, def, []), np(portal, pl, def, [old]))), M5), Ms5),
    check('the meanings of a phrase', Ms5, [cathedral, portal, old]),
    %% 1.104.0: an adposition phrase alone, phrase(pp(Prep, NP)).
    forall(member(T6-Want6, [
               'In direct sunlight.'-[phrase(pp(in, np(sunlight, sg, mass, [direct])))],
               'With dry eyes.'-[phrase(pp(with, np(eye, pl, indef, [dry])))],
               'In which house?'-[] ]),
           ( findall(R6, typology_read(english, T6, R6), Rs6),
             atomic_list_concat(['English: ', T6], Label6),
             check(Label6, Rs6, Want6) )),
    IR7 = phrase(pp(in, np(house, sg, def, [big]))),
    forall(member(L7-Want7, [english-'In the big house.', french-'Dans la grande maison.', german-'Im großen Haus.']),
           ( ( typology_write(L7, IR7, W7), typology_read(L7, W7, IR7b), IR7b == IR7 -> true ; W7 = none ),
             atomic_list_concat([L7, ': ', Want7, ', and read back'], Label7),
             check(Label7, W7, Want7) )).

%% 1.82.0: A COMMAND is a clause in the imperative, its subject you said by
%% no words; English's verb is the present's plural form, `do not' before
%% it. A clause inside it is no command, a phrase alone is read first, and
%% a command with no object takes no verb that is an adjective's word.
commands :-
    section('a command'),
    Y = pron(2, sg, _),
    forall(member(T-Want, [
               'Construct a proof.'-[clause(construct, imperative, pos, Y, np(proof, sg, indef, []))],
               'Do not open the door.'-[clause(open, imperative, neg, Y, np(door, sg, def, []))],
               'Look at the dog.'-[clause(look, imperative, pos, Y, np(dog, sg, def, []))],
               'Choose a goal that you see.'-[clause(choose, imperative, pos, Y, rel(np(goal, sg, indef, []), clause(see, present, pos, pron(2, sg, _), gap)))],
               'Dry sobs.'-[phrase(np(sob, pl, indef, [dry]))],
               %% no command; since 1.113.0 an adjective phrase alone
               'Close to noon.'-[phrase(adj([ap(close, pp(to, np(noon, sg, mass, [])))]))],
               'You construct a proof.'-[clause(construct, present, pos, Y, np(proof, sg, indef, []))] ]),
           ( ( typology_read(english, T, R) -> Rs = [R] ; Rs = [] ),
             atomic_list_concat(['English: ', T], Label),
             ( Rs = [R0] -> copy_term(R0, R1), numbervars(R1, 0, _) ; R1 = none ),
             ( Want = [W0] -> copy_term(W0, W1), numbervars(W1, 0, _) ; W1 = none ),
             check(Label, R1, W1) )),
    findall(T2, typology_read(english, 'Construct a proof.', clause(_, T2, _, _, _)), Ts2),
    check('no reading of a command is in another tense', Ts2, [imperative, imperative]),
    forall(member(IR3-Want3, [clause(construct, imperative, pos, pron(2, _, _), np(proof, sg, indef, []))-'Construct a proof.',
                              clause(open, imperative, neg, pron(2, _, _), np(door, sg, def, []))-'Do not open the door.',
                              clause(sleep, imperative, pos, pron(2, _, _), none)-'Sleep.']),
           ( ( typology_write(english, IR3, W3) -> true ; W3 = none ),
             atomic_list_concat(['written: ', Want3], Label3),
             check(Label3, W3, Want3) )),
    ( typology_write(spanish, clause(sleep, imperative, pos, pron(2, _, _), none), W4) -> true ; W4 = none ),
    check('Spanish writes a command in the second person\'s present (since 1.218.0)', W4, 'Duerme.'),
    ( typology_write(persian, clause(eat, imperative, pos, pron(2, _, _), none), W4b) -> true ; W4b = none ),
    check('a command of a verb the template lacks is none (Persian: eat)', W4b, none),
    ( typology_write(english, clause(construct, imperative, pos, np(boy, sg, def, []), none), W5) -> true ; W5 = none ),
    check('a command\'s subject is you', W5, none),
    %% 1.189.0: a command of the copula, its rows `be', `do not be',
    %% `don't be'; no other clause takes the copula's imperative.
    forall(member(T6-Want6-Back6, [
               'Be quiet.'-copula(imperative, pos, Y, adj([quiet]))-'Be quiet.',
               'Don\'t be late for church.'-copula(imperative, neg, Y, adj([ap(late, pp(for, np(church, sg, mass, [])))]))-'Do not be late for church.',
               'Be a man.'-copula(imperative, pos, Y, np(man, sg, indef, []))-'Be a man.' ]),
           ( ( typology_read(english, T6, R6) -> copy_term(R6, R6c), numbervars(R6c, 0, _) ; R6 = none, R6c = none ),
             copy_term(Want6, W6c), numbervars(W6c, 0, _),
             atomic_list_concat(['a command of the copula: ', T6], Label6),
             check(Label6, R6c, W6c),
             ( R6 \== none, typology_write(english, R6, B6) -> true ; B6 = none ),
             atomic_list_concat(['and written: ', T6], Label6b),
             check(Label6b, B6, Back6) )),
    ( typology_read(english, 'The dog be quiet.', R7) -> true ; R7 = none ),
    check('no statement takes the copula\'s imperative', R7, none).

%% 1.83.0: A NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT, np_pp(NP,
%% pp(Prep, X)), in a language whose template keeps the phrase after its
%% noun phrase (ty_noun_adposition(L, after)): a tail of the head's own
%% clause, tried after no tail, so a phrase after an object is the
%% clause's adjunct first. A phrase whose head has no article is a command
%% where its words read as one.
noun_adpositions :-
    section('a noun phrase with an adposition phrase after it'),
    D = np(dog, sg, def, []),
    forall(member(T-Want, [
               'A dip in prices.'-phrase(np_pp(np(dip, sg, indef, []), pp(in, np(price, pl, indef, [])))),
               'The man with the hat sleeps.'-clause(sleep, present, pos, np_pp(np(man, sg, def, []), pp(with, np(hat, sg, def, []))), none),
               'The house on the hill is old.'-copula(present, pos, np_pp(np(house, sg, def, []), pp(on, np(hill, sg, def, []))), adj([old])),
               'His place in history was foreordained.'-copula(past, pos, np_pp(of(pron(3, sg, m), np(place, sg, def, [])), pp(in, np(history, sg, mass, []))), adj([foreordained])),
               'The dog in the house with the garden sleeps.'-clause(sleep, present, pos, np_pp(D, pp(in, np_pp(np(house, sg, def, []), pp(with, np(garden, sg, def, []))))), none),
               'People in high places.'-phrase(np_pp(np(person, pl, indef, []), pp(in, np(place, pl, indef, [high])))),
               'Knock on the door.'-command ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             ( R = clause(_, imperative, _, _, _, _) -> V = command ; V = R ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, V, Want) )),
    findall(R2, typology_read(english, 'He sees a dog with a telescope.', R2), Rs2),
    check('after an object: the clause\'s adjunct, then the object\'s phrase', Rs2,
          [clause(see, present, pos, pron(3, sg, m), np(dog, sg, indef, []), [pp(with, np(telescope, sg, indef, []))]),
           clause(see, present, pos, pron(3, sg, m), np_pp(np(dog, sg, indef, []), pp(with, np(telescope, sg, indef, []))))]),
    IR3 = clause(sleep, present, pos, np_pp(D, pp(in, np(house, sg, def, []))), none),
    forall(member(L3-Want3, [english-'The dog in the house sleeps.', spanish-'El perro en la casa duerme.',
                             italian-'Il cane nella casa dorme.', french-'Le chien dans la maison dort.',
                             german-'Der Hund im Haus schläft.', persian-none]),
           ( ( typology_write(L3, IR3, W3), once(typology_read(L3, W3, IR3b)), IR3b == IR3 -> true ; W3 = none ),
             atomic_list_concat([L3, ': ', Want3, ', and read back first'], Label3),
             check(Label3, W3, Want3) )),
    findall(M4, ty_ir_meaning(IR3, M4), Ms4),
    check('the meanings of the phrase', Ms4, [sleep, dog, house]).

%% 1.84.0: THE OTHER ENGLISH PREPOSITIONS, a row each (`for', `at',
%% `into', `by', ...; `towards' a second word of `toward', `out of' and
%% `instead of' two words). No row for the particles `up', `down', `off'
%% (since 1.94.0 they are a phrasal verb's: `Fold up the newspaper.' is
%% fold_up, section phrasal_verbs). The other languages have no rows for
%% the new meanings yet.
prepositions :-
    section('the other English prepositions'),
    B = np(boy, sg, def, []),
    forall(member(T-Want, [
               'A gift for the boy.'-phrase(np_pp(np(gift, sg, indef, []), pp(for, B))),
               'The book is at the station.'-copula(present, pos, np(book, sg, def, []), pp(at, np(station, sg, def, []))),
               'He fell into a trap.'-clause(fall, past, pos, pron(3, sg, m), none, [pp(into, np(trap, sg, indef, []))]),
               'She looked out of her tent.'-clause(look, past, pos, pron(3, sg, f), none, [pp(out_of, of(pron(3, sg, f), np(tent, sg, def, [])))]),
               'A poem by an unknown author.'-phrase(np_pp(np(poem, sg, indef, []), pp(by, np(author, sg, indef, [unknown])))),
               'The dog walked towards the house.'-clause(walk, past, pos, np(dog, sg, def, []), none, [pp(toward, np(house, sg, def, []))]),
               'He slept during the storm.'-clause(sleep, past, pos, pron(3, sg, m), none, [pp(during, np(storm, sg, def, []))]),
               'He waited for the bus.'-clause(wait, past, pos, pron(3, sg, m), np(bus, sg, def, [])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = clause(walk, past, pos, np(dog, sg, def, []), none, [pp(toward, np(house, sg, def, []))]),
    ( typology_write(english, IR2, W2) -> true ; W2 = none ),
    check('toward is written with its first word', W2, 'The dog walked toward the house.'),
    ( typology_write(spanish, IR2, W3) -> true ; W3 = none ),
    check('a language with no row for the meaning writes none', W3, none).

%% 1.86.0: A CLAUSE WITH NO SUBJECT, where the template has
%% ty_subject_unsaid(L, 3): its subject pron(3, sg, zero), someone the text
%% does not name; tried after the command; with no object no past verb
%% whose word is an adjective's, unless the verb may take no object
%% (ty_verb_list(english, no_object, vi)).
unsaid_subjects :-
    section('a clause with no subject'),
    Z = pron(3, sg, zero),
    forall(member(T-Want, [
               'Took the joke well.'-clause(take, past, pos, Z, np(joke, sg, def, []), [adv(well)]),
               'Ate a light supper.'-clause(eat, past, pos, Z, np(supper, sg, indef, [light])),
               'Has eaten a cake.'-clause(eat, perfect, pos, Z, np(cake, sg, indef, [])),
               'Fell into a profound sleep.'-clause(fall, past, pos, Z, none, [pp(into, np(sleep, sg, indef, [profound]))]),
               %% no clause; since 1.113.0 an adjective phrase alone
               'Interested in sports.'-phrase(adj([ap(interested, pp(in, np(sport, pl, indef, [])))])),
               'Take the joke well.'-command ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             ( R = clause(_, imperative, _, _, _, _) -> V = command ; V = R ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, V, Want) )),
    IR2 = clause(sleep, past, pos, Z, none),
    forall(member(L2-Want2, [english-'Slept.', spanish-'Durmió.', italian-'Dormì.', french-none, german-none]),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    ( typology_read(spanish, 'Durmió.', R3) -> true ; R3 = none ),
    ( R3 = clause(sleep, past, pos, pron(3, sg, K3), none), var(K3) -> V3 = dropped ; V3 = R3 ),
    check('Spanish reads its own dropped subject, of no kind', V3, dropped).

%% 1.87.0: a noun before a noun. n(M) last in the IR's adjectives, read
%% only where the words have no reading without one, so no reading of
%% 1.86.0 changes; written by each template's ty_noun_modifier/2 row.
noun_modifiers :-
    section('a noun before a noun'),
    forall(member(T-Want, [
               'Black leather jackets.'-phrase(np(jacket, pl, indef, [black, n(leather)])),
               'The patient is on life support.'-copula(present, pos, np(patient, sg, def, []), pp(on, np(support, sg, mass, [n(life)]))),
               'The boy sees the leather jacket.'-clause(see, present, pos, np(boy, sg, def, []), np(jacket, sg, def, [n(leather)])),
               'Plant fish.'-command,
               'Grind designs into the glass bowl.'-command,
               'When liberty becomes license dictatorship is near.'-sub(when, copula(present, pos, np(dictatorship, sg, mass, []), adj([near])), clause(become, present, pos, np(liberty, sg, mass, []), np(license, sg, mass, []))),
               %% read since 1.96.0, the noun's infinitive and no noun before a noun
               'He made a bid to gain attention.'-clause(make, past, pos, pron(3, sg, m), np_pp(np(bid, sg, indef, []), inf(gain, np(attention, sg, mass, [])))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             ( compound(R), R =.. [clause, _, imperative|_] -> V = command ; V = R ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, V, Want) )),
    IR2 = phrase(np(house, sg, indef, [big, n(dog)])),
    forall(member(L2-Want2, [english-'A big dog house.', spanish-'Una casa grande de perro.',
                             italian-'Una casa grande di cane.', french-'Une grande maison de chien.',
                             german-'Ein großes Hundhaus.', persian-'یک خانه‌ی بزرگ سگ.']),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    forall(member(L3-T3, [spanish-'Una casa grande de perro.', italian-'Una casa grande di cane.', french-'Une grande maison de chien.']),
           ( ( typology_read(L3, T3, R3) -> true ; R3 = none ),
             atomic_list_concat([L3, ' reads it back: ', T3], Label3),
             check(Label3, R3, IR2) )),
    forall(member(L4, [english, spanish, italian, persian, french, german]),
           ( typology_check(L4, M4), atomic_list_concat([L4, ': its row is one the check takes'], Label4), check(Label4, M4, []) )).

%% 1.88.0: an adjective with an adposition phrase, ap(A, pp(Prep, NP)), an
%% item of a copula's predicate's adjectives, the phrase where
%% ty_adjective_complement/2 puts it; read where the plain predicate is
%% not. `of' is an adposition in that phrase alone: a possessor keeps it.
adjective_phrases :-
    section('an adjective with an adposition phrase'),
    forall(member(T-Want, [
               'The movie is unsuitable for children.'-copula(present, pos, np(movie, sg, def, []), adj([ap(unsuitable, pp(for, np(child, pl, indef, [])))])),
               'He was aware of the danger.'-copula(past, pos, pron(3, sg, m), adj([ap(aware, pp(of, np(danger, sg, def, [])))])),
               'He is small and proud of his son.'-copula(present, pos, pron(3, sg, m), adj([small, ap(proud, pp(of, of(pron(3, sg, m), np(son, sg, def, []))))])),
               'The dog is big.'-copula(present, pos, np(dog, sg, def, []), adj([big])),
               'The edge of the bed is red.'-copula(present, pos, of(np(bed, sg, def, []), np(edge, sg, def, [])), adj([red])),
               'The boy sees the edge of the bed.'-clause(see, present, pos, np(boy, sg, def, []), of(np(bed, sg, def, []), np(edge, sg, def, []))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = copula(present, pos, np(dog, sg, def, []), adj([ap(big, pp(in, np(house, sg, def, [])))])),
    Ws2 = [english-'The dog is big in the house.', spanish-'El perro es grande en la casa.',
           italian-'Il cane è grande nella casa.', french-'Le chien est grand dans la maison.',
           german-'Der Hund ist im Haus groß.', persian-'سگ در خانه بزرگ است.'],
    forall(member(L2-Want2, Ws2),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    forall(member(L3-T3, Ws2),
           ( ( typology_read(L3, T3, R3) -> true ; R3 = none ),
             atomic_list_concat([L3, ' reads it back: ', T3], Label3),
             check(Label3, R3, IR2) )),
    IR4 = copula(past, pos, pron(3, sg, m), adj([ap(aware, pp(of, np(danger, sg, def, [])))])),
    forall(member(L4-Want4, [spanish-'Él era consciente del peligro.', italian-'Lui era consapevole del pericolo.']),
           ( ( typology_write(L4, IR4, W4) -> true ; W4 = none ),
             atomic_list_concat([L4, ', `of\': ', Want4], Label4),
             check(Label4, W4, Want4) )),
    ( typology_write(english, phrase(np(dog, sg, indef, [ap(big, pp(in, np(house, sg, def, [])))])), W5) -> true ; W5 = none ),
    check('a noun phrase\'s adjective with a phrase (since 1.91.0), after the noun', W5, 'A dog big in the house.'),
    forall(member(L6, [english, spanish, italian, persian, french, german]),
           ( typology_check(L6, M6), atomic_list_concat([L6, ': its row is one the check takes'], Label6), check(Label6, M6, []) )).

%% 1.90.0: an adverb that grades an adjective, adv(M, A), an item of a noun
%% phrase's or a copula's predicate's adjectives, the adverb where
%% ty_adjective_adverb/2 puts it; its word no adjective's and no verb's, so
%% `small red' stays two adjectives.
graded_adjectives :-
    section('an adverb that grades an adjective'),
    forall(member(T-Want, [
               'She was incurably optimistic.'-copula(past, pos, pron(3, sg, f), adj([adv(incurably, optimistic)])),
               'A perfectly natural explanation.'-phrase(np(explanation, sg, indef, [adv(perfectly, natural)])),
               'The very big dog sleeps.'-clause(sleep, present, pos, np(dog, sg, def, [adv(very, big)]), none),
               'The small red dog sleeps.'-clause(sleep, present, pos, np(dog, sg, def, [small, red]), none),
               'He was blissfully unaware of the danger.'-copula(past, pos, pron(3, sg, m), adj([ap(adv(blissfully, unaware), pp(of, np(danger, sg, def, [])))])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = clause(sleep, present, pos, np(dog, sg, def, [adv(very, big)]), none),
    Ws2 = [english-'The very big dog sleeps.', spanish-'El perro muy grande duerme.',
           italian-'Il cane molto grande dorme.', french-'Le chien très grand dort.',
           german-'Der sehr große Hund schläft.', persian-'سگ خیلی بزرگ می‌خوابد.'],
    forall(member(L2-Want2, Ws2),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    forall(member(L3-T3, Ws2),
           ( ( typology_read(L3, T3, R3) -> true ; R3 = none ),
             atomic_list_concat([L3, ' reads it back: ', T3], Label3),
             check(Label3, R3, IR2) )),
    IR4 = copula(present, pos, np(dog, sg, def, []), adj([adv(very, big)])),
    forall(member(L4-Want4, [french-'Le chien est très grand.', german-'Der Hund ist sehr groß.', persian-'سگ خیلی بزرگ است.']),
           ( ( typology_write(L4, IR4, W4) -> true ; W4 = none ),
             atomic_list_concat([L4, ', a predicate: ', Want4], Label4),
             check(Label4, W4, Want4) )),
    forall(member(L6, [english, spanish, italian, persian, french, german]),
           ( typology_check(L6, M6), atomic_list_concat([L6, ': its row is one the check takes'], Label6), check(Label6, M6, []) )).

%% 1.91.0: AN ADJECTIVE WITH AN ADPOSITION PHRASE IN A NOUN PHRASE,
%% ap(A, pp(Prep, NP)) the last item of its adjectives: after the noun in
%% English (ty_adjective_phrase_noun(english, after)), where the
%% adjectives stand in the other five (with), declined in German.
adjectives_after_noun :-
    section('an adjective with an adposition phrase in a noun phrase'),
    forall(member(T-Want, [
               'A calyx adnate to the ovary.'-phrase(np(calyx, sg, indef, [ap(adnate, pp(to, np(ovary, sg, def, [])))])),
               'The man proud of his son sleeps.'-clause(sleep, present, pos, np(man, sg, def, [ap(proud, pp(of, of(pron(3, sg, m), np(son, sg, def, []))))]), none),
               'An abandoned sadness born of grief.'-phrase(np(sadness, sg, indef, [abandoned, ap(born, pp(of, np(grief, sg, mass, [])))])),
               'He is a man proud of his son.'-copula(present, pos, pron(3, sg, m), np(man, sg, indef, [ap(proud, pp(of, of(pron(3, sg, m), np(son, sg, def, []))))])),
               'The boy\'s dog sleeps.'-clause(sleep, present, pos, of(np(boy, sg, def, []), np(dog, sg, def, [])), none) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = clause(sleep, present, pos, np(dog, sg, def, [small, ap(big, pp(in, np(house, sg, def, [])))]), none),
    Ws2 = [english-'The small dog big in the house sleeps.',spanish-'El perro pequeño grande en la casa duerme.',italian-'Il cane piccolo grande nella casa dorme.',french-'Le petit chien grand dans la maison dort.',german-'Der kleine im Haus große Hund schläft.',persian-'سگ کوچک در خانه بزرگ می\x200C\خوابد.'],
    forall(member(L2-Want2, Ws2),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    %% Spanish, Italian and French read the words first as the plain
    %% adjective and the noun's own adposition phrase (np_pp): the first
    %% pass finds that reading, and the item is read only where it finds
    %% none (ty_nn_passes/3).
    IR3 = clause(sleep, present, pos, np_pp(np(dog, sg, def, [small, big]), pp(in, np(house, sg, def, []))), none),
    forall(member(L3-T3, Ws2),
           ( ( typology_read(L3, T3, R3) -> true ; R3 = none ),
             ( memberchk(L3, [spanish, italian, french]) -> Want3 = IR3 ; Want3 = IR2 ),
             atomic_list_concat([L3, ' reads it back: ', T3], Label3),
             check(Label3, R3, Want3) )),
    ( typology_read(english, 'A special kind of paint.', R5) -> true ; R5 = none ),
    check('English: a special kind of paint keeps its adjective and its noun', R5, phrase(of(np(paint, sg, mass, []), np(kind, sg, indef, [special])))),
    IR4 = clause(see, present, pos, name('John'), np(dog, sg, indef, [ap(big, pp(in, np(house, sg, def, [])))])),
    ( typology_write(german, IR4, W4) -> true ; W4 = none ),
    check('German, an object declined: John sieht einen im Haus großen Hund.', W4, 'John sieht einen im Haus großen Hund.'),
    ( typology_read(german, W4, R4) -> true ; R4 = none ),
    check('German reads it back', R4, IR4),
    forall(member(L6, [english, spanish, italian, persian, french, german]),
           ( typology_check(L6, M6), atomic_list_concat([L6, ': its row is one the check takes'], Label6), check(Label6, M6, []) )).

%% 1.92.0: A WORD WRITTEN ONLY WITH A CAPITAL, lexicon/capital.txt's
%% (WordNet's adjectives of a capital alone), is a ty_capital/3 row of
%% the English import: read from its capital, wherever it stands, and
%% written with it; never a word that is a name too.
capital_adjectives :-
    section('an adjective written with a capital'),
    forall(member(T-Want, [
               'The Guyanese capital.'-phrase(np(capital, sg, def, [guyanese])),
               'American cars are big.'-copula(present, pos, np(car, pl, indef, [american]), adj([big])),
               'The boy sees the Chinese dog.'-clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, [chinese])),
               'An American sees the dog.'-clause(see, present, pos, np(american, sg, indef, []), np(dog, sg, def, [])),
               'Mary sees Julian.'-clause(see, present, pos, name('Mary'), name('Julian')) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = phrase(np(capital, sg, def, [guyanese])),
    forall(member(L2-Want2, [english-'The Guyanese capital.', spanish-'La capital guyanesa.']),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )),
    ( ty_capital(english, guyanese, 'Guyanese') -> G = row ; G = none ),
    check('a capital row of the import: guyanese', G, row),
    ( ty_capital(english, julian, _) -> J = row ; J = none ),
    check('a name keeps its reading: no capital row of julian', J, none),
    ( ty_capital(english, polish, _) -> P = row ; P = none ),
    check('a word small elsewhere has none: polish is a verb', P, none),
    typology_check(english, M6), check('English: its rows are ones the check takes', M6, []).

%% 1.93.0: A BARE NOUN AFTER A POSSESSOR'S WORD may be one whose word is an
%% adjective's too (`evil', `quality', `air'), in a pass after the plain
%% one: a sentence with a plain reading keeps it, and a predicate's
%% adjective stays an adjective.
of_bare_nouns :-
    section('a bare noun after of'),
    forall(member(T-Want, [
               'The incarnation of evil.'-phrase(of(np(evil, sg, mass, []), np(incarnation, sg, def, []))),
               'A man of quality.'-phrase(of(np(quality, sg, mass, []), np(man, sg, indef, []))),
               'He felt a stream of air.'-clause(feel, past, pos, pron(3, sg, m), of(np(air, sg, mass, []), np(stream, sg, indef, []))),
               'A room of smiling faces.'-phrase(of(np(face, pl, indef, [smiling]), np(room, sg, indef, []))),
               'The big dog is red.'-copula(present, pos, np(dog, sg, def, [big]), adj([red])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = phrase(of(np(evil, sg, mass, []), np(incarnation, sg, def, []))),
    forall(member(L2-Want2, [english-'The incarnation of evil.', spanish-'La encarnación de mal.', italian-'L\'incarnazione di male.']),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ': ', Want2], Label2),
             check(Label2, W2, Want2) )).

%% 1.94.0: A PHRASAL VERB (ty_phrasal/5, WordNet's throw_out) is its verb's
%% words and its particle after them, before the object, read where the
%% plain verb is no reading: a preposition after a verb stays one.
phrasal_verbs :-
    section('a verb with a particle'),
    forall(member(T-Want, [
               'The mayor threw out the first ball.'-clause(throw_out, past, pos, np(mayor, sg, def, []), np(ball, sg, def, [first])),
               'An opportunity opened up.'-clause(open_up, past, pos, np(opportunity, sg, indef, []), none),
               'The plane touched down at noon.'-clause(touch_down, past, pos, np(plane, sg, def, []), none, [pp(at, np(noon, sg, mass, []))]),
               'The dog sat on the mat.'-clause(sit, past, pos, np(dog, sg, def, []), none, [pp(on, np(mat, sg, def, []))]),
               'He threw it out.'-clause(throw_out, past, pos, pron(3, sg, m), pron(3, sg, n)) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    B = np(ball, sg, def, []), He = pron(3, sg, m),
    forall(member(IR-Want2, [
               clause(throw_out, past, pos, He, B)-'He threw out the ball.',
               clause(throw_out, future, neg, He, B)-'He will not throw out the ball.',
               clause(throw_out, perfect, pos, He, B)-'He has thrown out the ball.',
               clause(throw_out, past, pos, He, pron(3, sg, n))-'He threw it out.',
               clause(touch_down, past, pos, np(plane, sg, def, []), np(dog, sg, def, []))-none ]),
           ( ( typology_write(english, IR, W2) -> true ; W2 = none ),
             format(atom(Label2), 'English writes ~q', [IR]),
             check(Label2, W2, Want2) )),
    ( typology_read(english, 'Fold up the newspaper.', R5) -> true ; R5 = none ),
    ( subsumes_term(clause(fold_up, imperative, pos, pron(2, sg, _), np(newspaper, sg, def, [])), R5) -> F5 = fold_up ; F5 = R5 ),
    check('a command with a particle: Fold up the newspaper.', F5, fold_up),
    ( typology_read(english, 'The boy sees the house in which the dog sleeps in.', R6) -> true ; R6 = refused ),
    check('no particle where the gap\'s adposition moved: in which ... sleeps in', R6, refused),
    ( ty_phrasal(english, throw_out, V3, P3, K3) -> R3 = row(V3, P3, K3) ; R3 = none ),
    check('the row of throw_out, from lexicon/phrasal.txt', R3, row(throw, out, any)),
    ( typology_meaning(english, verb, throw_out) -> R4 = yes ; R4 = no ),
    check('a phrasal verb is a verb meaning', R4, yes).

%% 1.95.0: AN INFINITIVE AS A VERB'S OBJECT, inf(Verb, Object[, Adjuncts]),
%% of a verb whose object may be one (ty_verb_list(L, infinitive, Base):
%% English WordNet's lexicon/vinf.txt and a list), its subject said by no
%% words, its tense only an infinitive's own. An infinitive alone is a
%% phrase since 1.132.0.
infinitives :-
    section('an infinitive as a verb\'s object'),
    forall(member(T-Want, [
               'He tried to catch her eye.'-clause(try, past, pos, pron(3, sg, m), inf(catch, of(pron(3, sg, f), np(eye, sg, def, [])))),
               'The boy wants to see the dog.'-clause(want, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))),
               'He tried to find out by indirection.'-clause(try, past, pos, pron(3, sg, m), inf(find_out, none, [pp(by, np(indirection, sg, mass, []))])),
               'He slept to see the dog.'-clause(sleep, past, pos, pron(3, sg, m), none, [inf(see, np(dog, sg, def, []))]),
               'He to see the dog.'-none,
               'To see the dog.'-phrase(inf(see, np(dog, sg, def, []))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    IR2 = clause(want, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))),
    forall(member(L2-Want2, [english-'The boy wants to see the dog.', spanish-'El niño quiere ver al perro.', persian-none]),
           ( ( typology_write(L2, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat([L2, ' writes the infinitive: ', Want2], Label2),
             check(Label2, W2, Want2) )),
    findall(V3, ( member(V3, [try, have, sleep]), ty_verb_of(english, infinitive, V3) ), Vs3),
    check('the verbs that take an infinitive: WordNet\'s and the list', Vs3, [try, have]).

%% 1.96.0: AN INFINITIVE AFTER A NOUN, AN ADJECTIVE AND AN OBJECT, AND OF
%% PURPOSE. A noun's is its phrase's tail, np_pp(NP, inf(...)); an
%% adjective's is ap(A, inf(...)); after a verb ty_verb_list(L,
%% object_infinitive, Base) names, the object is the infinitive's subject,
%% clause(V, infinitive, pos, NP, O); else an infinitive after the verb's
%% object, or after `in order', is an adjunct of purpose, but after a noun
%% ty_noun_list(L, infinitive, Base) names the noun's. `to' and a bare noun
%% that is a verb too are the infinitive after a verb, an adjective or a
%% noun an infinitive may follow, and an infinitive takes the adjuncts
%% after it.
infinitive_places :-
    section('an infinitive after a noun, an adjective and an object, and of purpose'),
    forall(member(T-Want, [
               'A knowing attempt to defraud.'-phrase(np_pp(np(attempt, sg, indef, [knowing]), inf(defraud, none))),
               'He made a bid to gain attention.'-clause(make, past, pos, pron(3, sg, m), np_pp(np(bid, sg, indef, []), inf(gain, np(attention, sg, mass, [])))),
               'He has the right to vote.'-clause(have, present, pos, pron(3, sg, m), np_pp(np(right, sg, def, []), inf(vote, none))),
               'He is glad to help.'-copula(present, pos, pron(3, sg, m), adj([ap(glad, inf(help, none))])),
               'He is sure to win.'-copula(present, pos, pron(3, sg, m), adj([ap(sure, inf(win, none))])),
               'Pressure causes plantar warts to develop a painful callus.'-clause(cause, present, pos, np(pressure, sg, mass, []), clause(develop, infinitive, pos, np(wart, pl, indef, [plantar]), np(callus, sg, indef, [painful]))),
               'He wanted a stone to mark the site.'-clause(want, past, pos, pron(3, sg, m), clause(mark, infinitive, pos, np(stone, sg, indef, []), np(site, sg, def, []))),
               'He used pressure to stop the bleeding.'-clause(use, past, pos, pron(3, sg, m), np(pressure, sg, mass, []), [inf(stop, np(bleeding, sg, def, []))]),
               'He saved money in order to buy a house.'-clause(save, past, pos, pron(3, sg, m), np(money, sg, mass, []), [inf(buy, np(house, sg, indef, []))]),
               'The culprit started to run.'-clause(start, past, pos, np(culprit, sg, def, []), inf(run, none)),
               'The ball came to rest.'-clause(come, past, pos, np(ball, sg, def, []), none, [pp(to, np(rest, sg, mass, []))]),
               'He went to work.'-clause(go, past, pos, pron(3, sg, m), none, [pp(to, np(work, sg, mass, []))]),
               'He had to sell his car at a considerable sacrifice.'-clause(have, past, pos, pron(3, sg, m), inf(sell, of(pron(3, sg, m), np(car, sg, def, [])), [pp(at, np(sacrifice, sg, indef, [considerable]))])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English: ', T, ', the first reading'], Label),
             check(Label, R, Want) )),
    forall(member(IR2-Want2, [
               phrase(np_pp(np(attempt, sg, indef, [knowing]), inf(defraud, none)))-'A knowing attempt to defraud.',
               copula(present, pos, pron(3, sg, m), adj([ap(glad, inf(help, none))]))-'He is glad to help.',
               clause(want, past, pos, pron(3, sg, m), clause(mark, infinitive, pos, np(stone, sg, indef, []), np(site, sg, def, [])))-'He wanted a stone to mark the site.',
               clause(use, past, pos, pron(3, sg, m), np(pressure, sg, mass, []), [inf(stop, np(bleeding, sg, def, []))])-'He used pressure to stop the bleeding.' ]),
           ( ( typology_write(english, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat(['English writes ', Want2], Label2),
             check(Label2, W2, Want2) )),
    findall(V3-K3, ( member(V3, [cause, want, use, make, eat]),
                     ( ty_object_infinitive(english, V3) -> K3 = object ; ty_verb_of(english, object_infinitive, V3) -> K3 = purpose ; K3 = none ) ), Ks3),
    check('the verbs whose object an infinitive follows', Ks3, [cause-object, want-object, use-purpose, make-purpose, eat-none]),
    findall(A4, ( member(A4, [glad, able, red]), ty_adjective_of(english, infinitive, A4) ), As4),
    check('the adjectives an infinitive follows', As4, [glad, able]),
    findall(N5, ( member(N5, [bid, right, pressure]), ty_noun_of(english, infinitive, N5) ), Ns5),
    check('the nouns an infinitive follows', Ns5, [bid, right]).

%% 1.97.0: THE INFINITIVE IN THE OTHER LANGUAGES. With no mark before it
%% (no ty_infinitive_mark/2 row), the infinitive is a row of the tense
%% infinitive (Spanish and Italian: the import's, from the vocabulary) or a
%% ty_tense_form/5 row (German [zu, form(present, pl)], the verb last as in
%% a subordinate clause); a verb says its own words before it
%% (ty_infinitive_after/3: Spanish `tener que', Italian `tentare di',
%% French `essayer de'), and one of purpose says ty_purpose_mark/2's words
%% (`para', `per', `pour', `um'), as a language with no ty_purpose_bare/1
%% row always does. Persian has none: it says a subjunctive.
infinitive_languages :-
    section('the infinitive in the other languages'),
    IR1 = clause(want, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))),
    IR2 = clause(try, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))),
    IR3 = clause(sleep, present, pos, np(boy, sg, def, []), none, [inf(see, np(dog, sg, def, []))]),
    forall(member(L-IR-Want, [
               spanish-IR1-'El niño quiere ver al perro.',
               italian-IR1-'Il ragazzo vuole vedere il cane.',
               french-IR1-'Le garçon veut voir le chien.',
               german-IR1-none,
               persian-IR1-none,
               spanish-IR2-'El niño intenta ver al perro.',
               italian-IR2-'Il ragazzo tenta di vedere il cane.',
               french-IR2-'Le garçon essaie de voir le chien.',
               german-IR2-'Der Junge versucht den Hund zu sehen.',
               spanish-clause(have, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, [])))-'El niño tiene que ver al perro.',
               spanish-clause(begin, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, [])))-'El niño empieza a ver al perro.',
               spanish-IR3-'El niño duerme para ver al perro.',
               italian-IR3-'Il ragazzo dorme per vedere il cane.',
               french-IR3-'Le garçon dort pour voir le chien.',
               german-IR3-'Der Junge schläft um den Hund zu sehen.' ]),
           ( ( typology_write(L, IR, W) -> true ; W = none ),
             ( W \== none, typology_read(L, W, R), R =@= IR -> Back = back ; Back = none ),
             ( Want == none -> WantB = none ; WantB = back ),
             atomic_list_concat([L, ' writes and reads back: ', Want], Label),
             check(Label, W-Back, Want-WantB) )),
    ( typology_read(german, 'Der Junge versuchte zu schlafen.', R4) -> true ; R4 = none ),
    check('German: an infinitive with no object', R4, clause(try, past, pos, np(boy, sg, def, []), inf(sleep, none))),
    ( typology_read(english, 'The boy wants to see the dog.', R5), typology_write(spanish, R5, W5) -> true ; W5 = none ),
    check('English into Spanish', W5, 'El niño quiere ver al perro.'),
    ( ty_verb(spanish, want, infinitive, sg, pos, W6) -> true ; W6 = none ),
    check('Spanish: the import\'s infinitive of a verb', W6, [querer]).

%% 1.98.0: the passive. A clause in a tense pass(T), its subject the verb's
%% patient, its words a ty_tense_form/5 row of pass(T) (English [was,
%% participle]); an agent is an adjunct pp(by, NP). Read after every other
%% reading: `He was killed.' is the copula and the adjective first. After a
%% verb whose object may take an infinitive, the infinitive is the object.
%% No other template has a passive's row yet.
passive :-
    section('the passive'),
    forall(member(T-Want, [
               'The pass was fumbled.'-[clause(fumble, pass(past), pos, np(pass, sg, def, []), none)],
               'The passes were fumbled.'-[clause(fumble, pass(past), pos, np(pass, pl, def, []), none)],
               'The game was interrupted by a brief shower.'-[clause(interrupt, pass(past), pos, np(game, sg, def, []), none, [pp(by, np(shower, sg, indef, [brief]))])],
               'He was killed.'-[copula(past, pos, pron(3, sg, m), adj([killed])), clause(kill, pass(past), pos, pron(3, sg, m), none)],
               'He was asked to leave the room.'-[clause(ask, pass(past), pos, pron(3, sg, m), inf(leave, np(room, sg, def, []))),
                                                  clause(ask, pass(past), pos, pron(3, sg, m), none, [inf(leave, np(room, sg, def, []))])] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    forall(member(T2-P2-W2, [present-pos-'The pass is fumbled.', past-neg-'The pass was not fumbled.',
                             future-pos-'The pass will be fumbled.', perfect-neg-'The pass has not been fumbled.',
                             pluperfect-pos-'The pass had been fumbled.', conditional-pos-'The pass would be fumbled.']),
           ( ( typology_write(english, clause(fumble, pass(T2), P2, np(pass, sg, def, []), none), W3) -> true ; W3 = none ),
             atomic_list_concat(['written in the tense ', T2, ', ', P2], Label2),
             check(Label2, W3, W2) )),
    forall(member(L4, [persian]),
           ( ( typology_write(L4, clause(fumble, pass(past), pos, np(pass, sg, def, []), none), W4) -> true ; W4 = none ),
             atomic_list_concat([L4, ' has no passive row yet'], Label4),
             check(Label4, W4, none) )).

%% 1.99.0: the passive in a relative clause, with no subject and in an
%% infinitive; an adverb inside a verb's words or before them
%% (ty_adverb_inside/1), the clause's first adjunct, never in an
%% infinitive's words nor before a past verb of a clause with no subject.
passive_places :-
    section('the passive in more places, and an adverb inside the verb'),
    forall(member(T-Want, [
               'The dog that was fed sleeps.'-[clause(sleep, present, pos, rel(np(dog, sg, def, []), clause(feed, pass(past), pos, gap, none)), none)],
               'Was praised by the critics.'-[clause(praise, pass(past), pos, pron(3, sg, zero), none, [pp(by, np(critic, pl, def, []))])],
               'The machine needs to be serviced.'-[clause(need, present, pos, np(machine, sg, def, []), clause(service, pass(infinitive), pos, pron(3, sg, zero), none))],
               'The area is well populated.'-[clause(populate, pass(present), pos, np(area, sg, def, []), none, [adv(well)])],
               'He promptly forgot the address.'-[clause(forget, past, pos, pron(3, sg, m), np(address, sg, def, []), [adv(promptly)])],
               %% read since 1.113.0, an adjective phrase alone, never a clause
               'Chemically related.'-[phrase(adj([adv(chemically, related)]))],
               %% read since 1.112.0, `second base' a bare noun after its modifier
               'The catcher made a good throw to second base.'-[clause(make, past, pos, np(catcher, sg, def, []), np(throw, sg, indef, [good]), [pp(to, np(base, sg, mass, [second]))]),
                                                                  clause(make, past, pos, np(catcher, sg, def, []), np_pp(np(throw, sg, indef, [good]), pp(to, np(base, sg, mass, [second]))))] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    ( typology_write(english, clause(populate, pass(present), pos, np(area, sg, def, []), none, [adv(well)]), W1) -> true ; W1 = none ),
    check('an adverb read inside is written after the verb', W1, 'The area is populated well.'),
    ( typology_write(english, clause(need, present, pos, np(machine, sg, def, []), clause(service, pass(infinitive), pos, pron(3, sg, zero), none)), W2) -> true ; W2 = none ),
    check('a passive infinitive written', W2, 'The machine needs to be serviced.').

%% 1.100.0: an object and its complement, oc(Object, Predicate), after a
%% verb ty_verb_list(L, complement, Base) names, and a passive's,
%% oc(Predicate); after an object that is no pronoun, a complement of one
%% word that is a noun's too is a common adjective (`red'), else the two
%% words are the compound noun a later pass reads.
object_complement :-
    section('an object and its complement'),
    forall(member(T-Want, [
               'He considered the dog small.'-[clause(consider, past, pos, pron(3, sg, m), oc(np(dog, sg, def, []), adj([small])))],
               'The boy called the dog a hero.'-[clause(call, past, pos, np(boy, sg, def, []), oc(np(dog, sg, def, []), np(hero, sg, indef, [])))],
               'The dog was considered small.'-[clause(consider, pass(past), pos, np(dog, sg, def, []), oc(adj([small])))],
               'He painted the house red.'-[clause(paint, past, pos, pron(3, sg, m), oc(np(house, sg, def, []), adj([red])))],
               'The accident left her badly shaken.'-[clause(leave, past, pos, np(accident, sg, def, []), oc(pron(3, sg, f), adj([adv(badly, shaken)])))],
               'She made a copy of the designer dress.'-[clause(make, past, pos, pron(3, sg, f), of(np(dress, sg, def, [n(designer)]), np(copy, sg, indef, [])))] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    ( typology_write(english, clause(consider, past, pos, pron(3, sg, m), oc(np(dog, sg, def, []), adj([small]))), W1) -> true ; W1 = none ),
    check('an object and its complement written', W1, 'He considered the dog small.'),
    ( typology_write(english, clause(consider, pass(past), pos, np(dog, sg, def, []), oc(adj([small]))), W2) -> true ; W2 = none ),
    check('a passive with a complement written', W2, 'The dog was considered small.'),
    ( typology_write(spanish, clause(consider, past, pos, pron(3, sg, m), oc(np(dog, sg, def, []), adj([small]))), W3) -> true ; W3 = none ),
    check('Spanish has no complement row yet', W3, none).

%% 1.101.0: the passive in Spanish, Italian, French and German: the
%% auxiliary and the participle (ty_tense_form/5 of pass(T)), which agrees
%% with the subject in the three that say participle(subject), German's at
%% the clause's end; the agent pp(by, NP), Italian da and German von read
%% as by in a passive.
passive_languages :-
    section('the passive in four more languages'),
    forall(member(L-IR-Want, [
               spanish-clause(see, pass(past), pos, np(dog, sg, def, []), none)-'El perro fue visto.',
               spanish-clause(see, pass(present), neg, np(dog, pl, def, []), none)-'Los perros no son vistos.',
               italian-clause(see, pass(past), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'La ragazza fu vista dal ragazzo.',
               french-clause(see, pass(perfect), pos, np(girl, pl, def, []), none)-'Les filles ont été vues.',
               french-clause(see, pass(past), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'La fille fut vue par le garçon.',
               german-clause(see, pass(past), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'Das Mädchen wurde vom Jungen gesehen.',
               german-clause(see, pass(present), neg, np(dog, pl, def, []), none)-'Die Hunde werden nicht gesehen.',
               italian-clause(see, pass(perfect), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'La ragazza è stata vista dal ragazzo.',
               italian-clause(see, pass(perfect), pos, np(boy, pl, def, []), none, [pp(by, np(girl, sg, def, []))])-'I ragazzi sono stati visti dalla ragazza.',
               german-clause(see, pass(perfect), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'Das Mädchen ist vom Jungen gesehen worden.',
               german-clause(see, pass(perfect), pos, np(girl, pl, def, []), none)-'Die Mädchen sind gesehen worden.',
               german-clause(see, present, pos, np(girl, sg, def, []), rel(np(dog, sg, def, []), clause(see, pass(perfect), pos, gap, none)))-'Das Mädchen sieht den Hund, der gesehen worden ist.' ]),
           ( ( typology_write(L, IR, W) -> true ; W = none ),
             atomic_list_concat([L, ': ', Want], Label),
             check(Label, W, Want),
             ( typology_read(L, Want, R1) -> true ; R1 = none ),
             atomic_list_concat([L, ': read back, the first reading: ', Want], Label1),
             check(Label1, R1, IR) )).

%% 1.102.0: the progressive, a clause in a tense prog(T), its words a row of
%% prog(T) with ing, the verb's form in -ing; read after every other
%% reading, so a word in -ing that is an adjective too is the copula's
%% first (`The boy is walking.').
progressive :-
    section('the progressive'),
    forall(member(T-Want, [
               'Pigs were wallowing in the mud.'-[clause(wallow, prog(past), pos, np(pig, pl, indef, []), none, [pp(in, np(mud, sg, def, []))])],
               'The engine is idling.'-[clause(idle, prog(present), pos, np(engine, sg, def, []), none)],
               'The boy is walking.'-[copula(present, pos, np(boy, sg, def, []), adj([walking])), clause(walk, prog(present), pos, np(boy, sg, def, []), none)] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    ( once(typology_read(english, 'She was staring vacantly into the room.', clause(V5, _, _, _, _, _))) -> true ; V5 = none ),
    check('staring is stare, not star (starring)', V5, stare),
    forall(member(IR2-Want2, [
               clause(begin, prog(past), pos, pron(3, sg, m), none)-'He was beginning.',
               clause(run, prog(perfect), neg, np(dog, pl, def, []), none)-'The dogs have not been running.',
               clause(die, prog(present), pos, np(dog, sg, def, []), none)-'The dog is dying.',
               clause(see, prog(future), pos, np(boy, sg, def, []), np(dog, sg, def, []))-'The boy will be seeing the dog.' ]),
           ( ( typology_write(english, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat(['written: ', Want2], Label2),
             check(Label2, W2, Want2) )),
    %% 1.103.0: the progressive passive, pass(prog(T)) [is, being, participle].
    forall(member(T3-Want3, [
               'The house is being built.'-[clause(build, pass(prog(present)), pos, np(house, sg, def, []), none)],
               'He is being watched.'-[clause(watch, pass(prog(present)), pos, pron(3, sg, m), none)],
               'The door was not being opened.'-[clause(open, pass(prog(past)), neg, np(door, sg, def, []), none)] ]),
           ( findall(R3, typology_read(english, T3, R3), Rs3),
             atomic_list_concat(['English: ', T3], Label3),
             check(Label3, Rs3, Want3) )),
    forall(member(IR4-Want4, [
               clause(build, pass(prog(present)), pos, np(house, pl, def, []), none)-'The houses are being built.',
               clause(open, pass(prog(past)), neg, np(door, sg, def, []), none, [pp(by, np(boy, sg, def, []))])-'The door was not being opened by the boy.' ]),
           ( ( typology_write(english, IR4, W4) -> true ; W4 = none ),
             atomic_list_concat(['written: ', Want4], Label4),
             check(Label4, W4, Want4) )).

%% 1.105.0: an adjunct before the subject (ty_adjunct_front(english,
%% first)): an adposition phrase or an adverb first, a comma after it or
%% none, the last of the clause's adjuncts; only in the clause that begins
%% the sentence; written at the clause's end.
adjunct_first :-
    section('an adjunct before the subject'),
    forall(member(T-Want, [
               'In England the boys call a fender a wing.'-[clause(call, present, pos, np(boy, pl, def, []), oc(np(fender, sg, indef, []), np(wing, sg, indef, [])), [pp(in, name('England'))])],
               'Suddenly the dog barked.'-[clause(bark, past, pos, np(dog, sg, def, []), none, [adv(suddenly)])],
               'After the game the dog slept in the house.'-[clause(sleep, past, pos, np(dog, sg, def, []), none, [pp(in, np(house, sg, def, [])), pp(after, np(game, sg, def, []))])],
               'In the morning, the boy sees the dog.'-[clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []), [pp(in, np(morning, sg, def, []))])],
               'The boy wants to see the dog.'-[clause(want, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, [])))] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    ( typology_write(english, clause(sleep, past, pos, np(dog, sg, def, []), none, [pp(in, np(house, sg, def, [])), pp(after, np(game, sg, def, []))]), W1) -> true ; W1 = none ),
    check('written at the end, the first one last', W1, 'The dog slept in the house after the game.'),
    ( typology_read(german, 'Im Haus schläft der Hund.', IR2) -> true ; IR2 = none ),
    check('German still puts the verb second', IR2, clause(sleep, present, pos, np(dog, sg, def, []), none, [pp(in, np(house, sg, def, []))])).

%% 1.107.0: the words of grammar ty_closed/2 keeps from the import, as
%% table rows: the adverbs (never, always, often ...) where an adverb
%% stands, and the numbers and the quantifiers as determiners.
grammar_words :-
    section('adverbs and determiners of grammar'),
    forall(member(T-Want, [
               'The dog always sleeps.'-[clause(sleep, present, pos, np(dog, sg, def, []), none, [adv(always)])],
               'The dog was rather big.'-[copula(past, pos, np(dog, sg, def, []), adj([adv(rather, big)]))],
               'The board has seven members.'-[clause(have, present, pos, np(board, sg, def, []), np(member, pl, seven, []))],
               'Most dogs sleep.'-[clause(sleep, present, pos, np(dog, pl, most, []), none)],
               'He consulted several mediums.'-[clause(consult, past, pos, pron(3, sg, m), np(medium, pl, indef, [several]))] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, Rs, Want) )),
    forall(member(IR2-Want2, [
               clause(see, past, pos, np(boy, pl, two, []), np(dog, sg, one, []))-'Two boys saw one dog.',
               %% since 1.166.0 never is written inside the verb's words
               clause(sleep, present, pos, np(dog, sg, def, []), none, [adv(never)])-'The dog never sleeps.' ]),
           ( ( typology_write(english, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat(['written: ', Want2], Label2),
             check(Label2, W2, Want2) )).

%% 1.108.0: the modals, the tense modal(M), and the short forms of `not'
%% (`doesn't', `couldn't'), read and never written; the tense patterns read
%% by their first word, in the order a walk of them gives.
modals :-
    section('the modals and the short forms of not'),
    forall(member(T-Want, [
               'He can hear the snap of a twig.'-[clause(hear, modal(can), pos, pron(3, sg, m), of(np(twig, sg, indef, []), np(snap, sg, def, [])))],
               'Cluster bombs cannot be targeted precisely.'-[clause(target, pass(modal(can)), neg, np(bomb, pl, indef, [n(cluster)]), none, [adv(precisely)])],
               'Guards must be good blockers.'-[copula(modal(must), pos, np(guard, pl, indef, []), np(blocker, pl, indef, [good]))],
               'The punishment ought to be proportional to the crime.'-[copula(modal(ought), pos, np(punishment, sg, def, []), adj([ap(proportional, pp(to, np(crime, sg, def, [])))]))],
               'Can the dog sleep?'-[question(clause(sleep, modal(can), pos, np(dog, sg, def, []), none))],
               'He doesn\'t sleep.'-[clause(sleep, present, neg, pron(3, sg, m), none)],
               'He couldn\'t see the dog.'-[clause(see, modal(could), neg, pron(3, sg, m), np(dog, sg, def, []))],
               'He isn\'t happy.'-[copula(present, neg, pron(3, sg, m), adj([happy]))],
               'The dog won\'t sleep.'-[clause(sleep, future, neg, np(dog, sg, def, []), none)] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, Rs, Want) )),
    forall(member(IR2-Want2, [
               clause(sleep, modal(can), neg, np(dog, sg, def, []), none)-'The dog cannot sleep.',
               copula(modal(should), pos, np(dog, sg, def, []), adj([happy]))-'The dog should be happy.',
               clause(see, pass(modal(might)), pos, np(dog, sg, def, []), none)-'The dog might be seen.',
               clause(sleep, present, neg, pron(3, sg, m), none)-'He does not sleep.' ]),
           ( ( typology_write(english, IR2, W2) -> true ; W2 = none ),
             atomic_list_concat(['written: ', Want2], Label2),
             check(Label2, W2, Want2) )),
    findall(W3, ( ty_tense_pattern(english, _, _, _, [W3|_], _), atom(W3) ), Ws30), sort(Ws30, Ws3),
    findall(W4, ( member(W4, [sees|Ws3]),
                  findall(T4-N4-P4-Pt4, ty_tense_pattern_at(english, [W4, x], T4, N4, P4, Pt4, _), A4),
                  findall(T5-N5-P5-Pt5, ( ty_tense_pattern_now(english, T5, N5, P5, Pt5, _),
                                          ( Pt5 = [F5|_], ty_pattern_word(F5) -> F5 == W4 ; true ) ), A5),
                  A4 \== A5 ), Bad4),
    check('the patterns by their first word are the walk\'s, in its order', Bad4, []),
    findall(T6, '$ty_tcheck'(T6, english), Ts6),
    check('the completeness check asks no tense a verb cannot lack', Ts6, [present, past, perfect, imperative]).

%% 1.110.0: the short forms of a pronoun and a verb, read as their words
%% and never written; `'s' is is, never has.
short_forms :-
    section('the short forms of a pronoun and a verb'),
    forall(member(T-Want, [
               'He\'s family.'-[copula(present, pos, pron(3, sg, m), adj([family]))],
               'It\'s a shambolic system.'-[copula(present, pos, pron(3, sg, n), np(system, sg, indef, [shambolic]))],
               'I\'m happy.'-[copula(present, pos, pron(1, sg, _), adj([happy]))],
               'When I\'m afraid I sleep.'-[sub(when, clause(sleep, present, pos, pron(1, sg, _), none), copula(present, pos, pron(1, sg, _), adj([afraid])))],
               'If it\'s cold we\'ll stay.'-[sub(if, clause(stay, future, pos, pron(1, pl, _), none), copula(present, pos, pron(3, sg, n), adj([cold])))],
               'We\'ll adjourn here for lunch.'-[clause(adjourn, future, pos, pron(1, pl, _), none, [adv(here), pp(for, np(lunch, sg, mass, []))])] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             ( Rs = [G], Want = [W], G =@= W -> V = ok ; V = Rs ),
             check(Label, V, ok) )),
    findall(T3, typology_read(english, 'He\'s a principal actor.', clause(_, T3, _, _, _)), Ts3),
    check('he\'s is never he has: no clause of have', Ts3, []),
    ( typology_write(english, copula(present, pos, pron(3, sg, m), adj([happy])), W4) -> true ; W4 = none ),
    check('written in full', W4, 'He is happy.').

%% 1.111.0: a noun phrase's existence, exist(T, P, NP): the language's
%% words of existence and the copula that agrees with the noun phrase.
existential :-
    section('a noun phrase\'s existence'),
    forall(member(T-Want, [
               'There were millions of flies.'-[exist(past, pos, of(np(fly, pl, indef, []), np(million, pl, indef, [])))],
               'There is a narrow line between sanity and insanity.'-[exist(present, pos, np_pp(np(line, sg, indef, [narrow]), pp(between, and([np(sanity, sg, mass, []), np(insanity, sg, mass, [])]))))],
               'There\'s a dog.'-[exist(present, pos, np(dog, sg, indef, []))],
               'There is not a dog.'-[exist(present, neg, np(dog, sg, indef, []))],
               'There may be a dog.'-[exist(modal(may), pos, np(dog, sg, indef, []))] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, Rs, Want) )),
    findall(R2, typology_read(english, 'There are a dog.', R2), Rs2),
    check('the copula agrees with the noun phrase', Rs2, []),
    forall(member(IR3-Want3, [
               exist(present, pos, np(dog, pl, indef, []))-'There are dogs.',
               exist(future, pos, np(dog, sg, indef, []))-'There will be a dog.' ]),
           ( ( typology_write(english, IR3, W3) -> true ; W3 = none ),
             atomic_list_concat(['written: ', Want3], Label3),
             check(Label3, W3, Want3) )),
    ( typology_write(spanish, exist(present, pos, np(dog, sg, indef, [])), W4) -> true ; W4 = none ),
    check('a language with no words of existence writes none', W4, none).

%% 1.112.0: a bare noun with a modifier before it, its word an adjective's
%% too, in a pass of its own after every other.
modified_mass :-
    section('a bare noun with a modifier before it'),
    forall(member(T-Want, [
               'Humid air.'-[phrase(np(air, sg, mass, [humid]))],
               'Gin game.'-[phrase(np(game, sg, mass, [n(gin)]))],
               'Artists like north light.'-[clause(like, present, pos, np(artist, pl, indef, []), np(light, sg, mass, [north]))],
               'Cast anxious glances behind her.'-[phrase(np_pp(np(glance, pl, indef, [cast, anxious]), pp(behind, pron(3, sg, f))))] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, Rs, Want) )),
    findall(R2, typology_read(english, 'Light.', phrase(np(R2, _, _, _))), Rs2),
    check('with no modifier a bare noun is no adjective\'s word', Rs2, []),
    findall(R3, typology_read(english, 'The air is cold.', copula(_, _, _, R3)), Rs3),
    check('no such noun is a copula\'s predicate', Rs3, [adj([cold])]).

%% 1.116.0: a name with its article, `the Rhone', name('the Rhone').
article_names :-
    section('a name with its article'),
    forall(member(T-Want, [
               'The Earth is an ellipsoid.'-copula(present, pos, name('the Earth'), np(ellipsoid, sg, indef, [])),
               'The valley of the Rhone.'-phrase(of(name('the Rhone'), np(valley, sg, def, []))),
               'The Missouri feeds into the Mississippi.'-clause(feed, present, pos, name('the Missouri'), none, [pp(into, name('the Mississippi'))]) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, copula(present, pos, name('the Earth'), np(ellipsoid, sg, indef, [])), W1) -> true ; W1 = none ),
    check('written, its article capital where the sentence begins', W1, 'The Earth is an ellipsoid.'),
    ( typology_write(english, clause(see, past, pos, pron(3, sg, m), name('the Pope')), W2) -> true ; W2 = none ),
    check('and small after it', W2, 'He saw the Pope.'),
    findall(R3, typology_read(english, 'The dog sleeps.', R3), Rs3),
    check('no article before a small word is a name\'s', Rs3, [clause(sleep, present, pos, np(dog, sg, def, []), none)]).

%% 1.128.0: WordNet's hyphenated lemmas, a word of the every_* files.
%% 1.129.0: a dash between two sentences (dash(IR1, IR2)), a hyphenated
%% word no table has (the class of its last part), a group after an
%% adposition and as an object, its adjectives joined, an emphatic subject
%% of a verb that asks an animate one, `of' after a verb of the
%% of_adjunct list (with no object) or of the of_object list.
%% 1.134.0: `but' joins two adjectives or two adverbs, as `and' joins
%% them, and `Don't' begins a command.
but_words :-
    section('but joining two adjectives or adverbs, and Don\'t before a command'),
    forall(member(T-Want, [
               'An intelligent but argumentative child.'-phrase(np(child, sg, indef, [but([intelligent, argumentative])])),
               'A roomy but sparsely furnished apartment.'-phrase(np(apartment, sg, indef, [but([roomy, adv(sparsely, furnished)])])),
               'His shooting was slow but accurate.'-copula(past, pos, of(pron(3, sg, m), np(shooting, sg, def, [])), adj([but([slow, accurate])])),
               'His shooting was slow or accurate.'-copula(past, pos, of(pron(3, sg, m), np(shooting, sg, def, [])), adj([or([slow, accurate])])),
               'The power increased gradually but imperceptibly.'-clause(increase, past, pos, np(power, sg, def, []), none, [adv(but([gradually, imperceptibly]))]),
               'Her feelings are dormant but easily awakened.'-copula(present, pos, of(pron(3, sg, f), np(feeling, pl, def, [])), adj([but([dormant, adv(easily, awakened)])])),
               'Don\'t overload the car.'-clause(overload, imperative, neg, pron(2, sg, _), np(car, sg, def, [])),
               'The dog is small and black.'-copula(present, pos, np(dog, sg, def, []), adj([small, black])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    ( once(typology_read(english, 'The dog is small, black but old.', R2)) -> true ; R2 = none ),
    check('but joins two, no list', R2, none),
    ( typology_write(english, clause(overload, imperative, neg, pron(2, sg, _), np(car, sg, def, [])), W) -> true ; W = none ),
    check('Don\'t is written Do not', W, 'Do not overload the car.'),
    forall(member(L-IR-Want3, [
               spanish-copula(present, pos, np(dog, sg, def, []), adj([but([small, black])]))-'El perro es pequeño pero negro.',
               italian-copula(present, pos, np(dog, sg, def, []), adj([but([small, black])]))-'Il cane è piccolo ma nero.',
               french-clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, indef, [but([small, black])]))-'Le garçon voit un chien petit mais noir.',
               german-clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, indef, [but([small, black])]))-'Der Junge sieht einen kleinen aber schwarzen Hund.',
               persian-copula(present, pos, np(dog, sg, def, []), adj([but([small, black])]))-'سگ کوچک اما سیاه است.' ]),
           ( typology_load(L),
             ( typology_write(L, IR, W3) -> true ; W3 = none ),
             atomic_list_concat([L, ', written: ', Want3], Label3),
             check(Label3, W3, Want3),
             ( W3 \== none, once(typology_read(L, W3, IR3)) -> true ; IR3 = none ),
             ( IR3 =@= IR -> V3 = yes ; V3 = IR3 ),
             atomic_list_concat([L, ', read back: ', Want3], Label4),
             check(Label4, V3, yes) )).

%% 1.137.0: `there' as an adverb; though, since, until, while, unless,
%% before and after as subordinators (sub(K, Main, Clause)); the copula's
%% infinitive `to be' (inf(be, Predicate)); `less' grading an adjective;
%% and the gerund (ger(V, O, Js)) as a subject at the start of a sentence
%% and as a sentence alone, read only where the words read nothing without
%% one (the fourth chance), so a noun phrase stays one.
more_grammar_words :-
    section('there, the other subordinators, to be, less, and the gerund'),
    forall(member(T-Want-W0, [
               'The smart set goes there.'-clause(go, present, pos, np(set, sg, def, [smart]), none, [adv(there)])-same,
               'Though his associates were dishonest, he remained uncorrupted.'-sub(though, clause(remain, past, pos, pron(3, sg, m), sc(adj([uncorrupted]))), copula(past, pos, of(pron(3, sg, m), np(associate, pl, def, [])), adj([dishonest])))-'He remained uncorrupted though his associates were dishonest.',
               'A bird will not learn its song unless it hears it at an early age.'-sub(unless, clause(learn, future, neg, np(bird, sg, indef, []), of(pron(3, sg, n), np(song, sg, def, []))), clause(hear, present, pos, pron(3, sg, n), pron(3, sg, n), [pp(at, np(age, sg, indef, [early]))]))-same,
               'Combustion grew until revolt was unavoidable.'-sub(until, clause(grow, past, pos, np(combustion, sg, mass, []), none), copula(past, pos, np(revolt, sg, mass, []), adj([unavoidable])))-same,
               'Someone stole his wallet while he was in a drunken stupor.'-sub(while, clause(steal, past, pos, qp(some, person), of(pron(3, sg, m), np(wallet, sg, def, []))), copula(past, pos, pron(3, sg, m), pp(in, np(stupor, sg, indef, [drunken]))))-same,
               'We had the last laugh after the votes were counted.'-sub(after, clause(have, past, pos, pron(1, pl, _), np(laugh, sg, def, [last])), clause(count, pass(past), pos, np(vote, pl, def, []), none))-same,
               'She has been able to live comfortably since her husband died.'-sub(since, copula(perfect, pos, pron(3, sg, f), adj([ap(able, inf(live, none, [adv(comfortably)]))])), clause(die, past, pos, of(pron(3, sg, f), np(husband, sg, def, [])), none))-same,
               'Her performance proved to be unsatisfactory.'-clause(prove, past, pos, of(pron(3, sg, f), np(performance, sg, def, [])), inf(be, adj([unsatisfactory])))-same,
               'The patient appeared to be in distress.'-clause(appear, past, pos, np(patient, sg, def, []), inf(be, pp(in, np(distress, sg, mass, []))))-same,
               'They snobbishly excluded their less wealthy friends from the party.'-clause(exclude, past, pos, pron(3, pl, _), of(pron(3, pl, _), np(friend, pl, def, [adv(less, wealthy)])), [adv(snobbishly), pp(from, np(party, sg, def, []))])-'They excluded their less wealthy friends snobbishly from the party.',
               'Swimming is fun.'-copula(present, pos, ger(swim, none, []), adj([fun]))-same,
               'Jogging works off my excess energy.'-clause(work_off, present, pos, ger(jog, none, []), of(pron(1, sg, _), np(energy, sg, def, [excess])))-same,
               'Editing a prolix manuscript.'-phrase(ger(edit, np(manuscript, sg, indef, [prolix]), []))-same,
               'Appalling conditions.'-phrase(np(condition, pl, indef, [appalling]))-same,
               'Sputtering engines.'-phrase(np(engine, pl, indef, [n(sputtering)]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( W0 == same -> Want2 = T ; Want2 = W0 ),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', Want2], Label2),
             check(Label2, W, Want2) )),
    ( once(typology_read(english, 'They moved forward from a period of fence mending to substantive changes in the country.', R3)) -> true ; R3 = none ),
    ( t_has_ger(R3) -> V3 = R3 ; V3 = no ),
    check('a gerund subject begins the sentence: none inside a relative clause', V3, no).

%% 1.138.0: a gerund after an adposition (its own adjuncts first), after
%% `of' as a possessor, and as the object of a verb of ty_verb_list(L,
%% gerund, Base); adpositions of several words and `like'; an adjective
%% `too' grades with an infinitive.
gerund_places :-
    section('the gerund after an adposition, of and a verb; because of, like; too ADJ to INF'),
    forall(member(T-Want, [
               'Incapable of carrying a tune.'-phrase(adj([ap(incapable, pp(of, ger(carry, np(tune, sg, indef, []), [])))])),
               'He was fined for littering.'-clause(fine, pass(past), pos, pron(3, sg, m), none, [pp(for, ger(litter, none, []))]),
               'He had a special knack for getting into trouble.'-clause(have, past, pos, pron(3, sg, m), np(knack, sg, indef, [special]), [pp(for, ger(get, none, [pp(into, np(trouble, sg, mass, []))]))]),
               'He hated painting the ceiling.'-clause(hate, past, pos, pron(3, sg, m), ger(paint, np(ceiling, sg, def, []), [])),
               'He learned drawing from his father.'-clause(learn, past, pos, pron(3, sg, m), ger(draw, none, []), [pp(from, of(pron(3, sg, m), np(father, sg, def, [])))]),
               'The job of repairing the engine took several hours.'-clause(take, past, pos, of(ger(repair, np(engine, sg, def, []), []), np(job, sg, def, [])), np(hour, pl, indef, [several])),
               'He left because of the rain.'-clause(leave, past, pos, pron(3, sg, m), none, [pp(because_of, np(rain, sg, def, []))]),
               'He sat in front of the house.'-clause(sit, past, pos, pron(3, sg, m), none, [pp(in_front_of, np(house, sg, def, []))]),
               'He worked like a demon.'-clause(work, past, pos, pron(3, sg, m), none, [pp(like, np(demon, sg, indef, []))]),
               'They like music.'-clause(like, present, pos, pron(3, pl, _), np(music, sg, mass, [])),
               'The dog is too old to run.'-copula(present, pos, np(dog, sg, def, []), adj([ap(adv(too, old), inf(run, none))])),
               'Too heartsick to fight back.'-phrase(adj([ap(adv(too, heartsick), inf(fight, none, [adv(back)]))])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    forall(member(T3, ['He wrote a note expressing his regret.', 'Stone containing many embedded fossils.']),
           ( ( once(typology_read(english, T3, R3)) -> true ; R3 = none ),
             ( t_has_ger(R3) -> V3 = R3 ; V3 = no ),
             atomic_list_concat(['a gerund object of a verb the list has not: ', T3], Label3),
             check(Label3, V3, no) )).

%% 1.140.0: a command whose verb no row has (the template's command list,
%% the fifth chance) and a noun phrase of time as an adjunct (the sixth),
%% each read and written; an object of time read first as before.
commands_and_times :-
    section('a command of a verb no row has; a noun phrase of time as an adjunct'),
    forall(member(T-Want, [
               'Tar the roads.'-clause(tar, imperative, pos, pron(2, sg, _), np(road, pl, def, [])),
               'Button the dress.'-clause(button, imperative, pos, pron(2, sg, _), np(dress, sg, def, [])),
               'Toe a nail.'-clause(toe, imperative, pos, pron(2, sg, _), np(nail, sg, indef, [])),
               'He painted all day in the garden.'-clause(paint, past, pos, pron(3, sg, m), none, [time(np(day, sg, all, [])), pp(in, np(garden, sg, def, []))]),
               'She topped her class every year.'-clause(top, past, pos, pron(3, sg, f), of(pron(3, sg, f), np(class, sg, def, [])), [time(np(year, sg, every, []))]),
               'The plant sprouted early this year.'-clause(sprout, past, pos, np(plant, sg, def, []), none, [adv(early), time(np(year, sg, this, []))]),
               'We sat up all night.'-clause(sit_up, past, pos, pron(1, pl, _), none, [time(np(night, sg, all, []))]),
               'He loves every day.'-clause(love, present, pos, pron(3, sg, m), np(day, sg, every, [])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    %% Since 1.167.0 `Even firing at close range he missed.' reads, an
    %% adverb before a gerund, but as a phrase with a relative clause of no
    %% marker after `range' (a wrong reading, as 1.166.0's of `Firing at
    %% close range he missed.'); never a command.
    forall(member(T3, ['Even firing at close range he missed.', 'Out to win every event.']),
           ( ( once(typology_read(english, T3, R3)) -> true ; R3 = none ),
             ( compound(R3), functor(R3, clause, _), arg(2, R3, imperative) -> VC3 = R3 ; VC3 = no_command ),
             atomic_list_concat(['no command of a word with an adverb row: ', T3], Label3),
             check(Label3, VC3, no_command) )).

%% 1.142.0: `do' as a main verb, with an object always (none in the
%% passive); an object and an infinitive with no `to' after `let', `help'
%% and `make' (a known object after `make'); a quantifier pronoun as a
%% relative clause's head; a bare noun whose word is an adjective's too, in
%% a seventh chance.
do_and_bare :-
    section('do as a main verb, a bare infinitive, a quantifier pronoun as a head, a bare noun of an adjective'),
    forall(member(T-Want, [
               'He did the work.'-clause(do, past, pos, pron(3, sg, m), np(work, sg, def, [])),
               'He did me a good turn.'-clause(do, past, pos, pron(3, sg, m), io(pron(1, sg, _), np(turn, sg, indef, [good]))),
               'This work was done rather sloppily.'-clause(do, pass(past), pos, np(work, sg, this, []), none, [adv(rather), adv(sloppily)]),
               'Let us proceed methodologically.'-clause(let, imperative, pos, pron(2, sg, _), clause(proceed, infinitive, pos, pron(1, pl, _), none, [adv(methodologically)])),
               'He helped her carry the box.'-clause(help, past, pos, pron(3, sg, m), clause(carry, infinitive, pos, pron(3, sg, f), np(box, sg, def, []))),
               'Angular momentum makes the world go round.'-clause(make, present, pos, np(momentum, sg, mass, [angular]), clause(go, infinitive, pos, np(world, sg, def, []), none, [adv(round)])),
               'He saw everything that moved.'-clause(see, past, pos, pron(3, sg, m), rel(qp(every, thing), clause(move, past, pos, gap, none))),
               'Everything that comes is good.'-copula(present, pos, rel(qp(every, thing), clause(come, present, pos, gap, none)), adj([good])),
               'He liked color.'-clause(like, past, pos, pron(3, sg, m), np(color, sg, mass, [])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'Yes, he does.', R2)) -> true ; R2 = none ),
    ( R2 = answer(pos, pos, echo(clause(V2, present, pos, pron(3, sg, m), none))), var(V2) -> A2 = yes ; A2 = R2 ),
    check('Yes, he does. stays an answer, do with no object no clause', A2, yes),
    %% since 1.197.0 `He fell short of our expectations.' reads, fall_short_of
    %% (idioms_and_measures)
    forall(member(T3, ['He does.']),
           ( ( once(typology_read(english, T3, R3)) -> true ; R3 = none ),
             atomic_list_concat(['no reading: ', T3], Label3),
             check(Label3, R3, none) )),
    %% since 1.163.0 `that' after `puzzled' is the adjective's clause, still
    %% no relative clause of `that' alone
    ( once(typology_read(english, 'Puzzled that she left without saying goodbye.', R3b)) -> true ; R3b = none ),
    ( R3b = phrase(adj([ap(puzzled, that(clause(leave, past, pos, pron(3, sg, f), none, _)))])) -> V3b = yes ; V3b = R3b ),
    check('an adjective\'s clause, no relative clause of that alone', V3b, yes),
    %% since 1.147.0 `save' is a noun of the WordNet noun's chance
    ( once(typology_read(english, 'The goalie made a brilliant save.', R4)) -> true ; R4 = none ),
    check('a WordNet noun after an adjective', R4, clause(make, past, pos, np(goalie, sg, def, []), np(save, sg, indef, [brilliant]))).

%% 1.143.0: a copula's noun phrase with an adposition phrase after it, a
%% verb's form in -ing as a noun (the eighth chance), the passive of a
%% verb with a particle, `an' before `honor'.
copula_tails :-
    section('a copula noun phrase with a tail, a gerund noun, a particle verb passive, an honor'),
    forall(member(T-Want, [
               'He is a man with a hat.'-copula(present, pos, pron(3, sg, m), np_pp(np(man, sg, indef, []), pp(with, np(hat, sg, indef, [])))),
               'He was the hero in the war.'-copula(past, pos, pron(3, sg, m), np_pp(np(hero, sg, def, []), pp(in, np(war, sg, def, [])))),
               'It was a leviathan among redwoods.'-copula(past, pos, pron(3, sg, n), np_pp(np(leviathan, sg, indef, []), pp(among, np(redwood, pl, indef, [])))),
               'The harvesting was complete.'-copula(past, pos, np(harvesting, sg, def, []), adj([complete])),
               'He gave the brat a good spanking.'-clause(give, past, pos, pron(3, sg, m), io(np(brat, sg, def, []), np(spanking, sg, indef, [good]))),
               'A balking.'-phrase(np(balking, sg, indef, [])),
               'The supernatant fat was skimmed off.'-clause(skim_off, pass(past), pos, np(fat, sg, def, [supernatant]), none),
               'An honorable man.'-phrase(np(man, sg, indef, [honorable])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'Carpenter bees are boring holes into the wall.', R2)) -> true ; R2 = none ),
    ( R2 = clause(bore, prog(present), pos, _, _, _) -> A2 = yes ; A2 = R2 ),
    check('a progressive stays a progressive, not a noun phrase of an -ing adjective', A2, yes),
    forall(member(T3, ['He was bent double with pain.']),
           ( ( once(typology_read(english, T3, R3)) -> true ; R3 = none ),
             atomic_list_concat(['no reading: ', T3], Label3),
             check(Label3, R3, none) )),
    %% 1.164.0: enough after its adjective, an infinitive after it.
    ( once(typology_read(english, 'The device is small enough to wear on your wrist.', R6)) -> true ; R6 = none ),
    ( R6 = copula(present, pos, np(device, sg, def, []), adj([ap(adv(enough, small), inf(wear, none, _))])) -> A6 = yes ; A6 = R6 ),
    check('small enough and an infinitive', A6, yes),
    ( typology_ing_noun(english, harvesting) -> A4 = yes ; A4 = no ),
    check('harvesting is a verb\'s form in -ing no noun row has', A4, yes),
    ( typology_ing_noun(english, meeting) -> A5 = yes ; A5 = no ),
    check('meeting has a noun row', A5, no).

%% 1.144.0: a clause as a verb's object, an adverb before a copula's noun
%% phrase, `all over'.
clause_objects :-
    section('a clause as a verb object, an adverb before a copula noun phrase, all over'),
    forall(member(T-Want, [
               'He claimed that the evidence was a plant.'-clause(claim, past, pos, pron(3, sg, m), that(copula(past, pos, np(evidence, sg, def, []), np(plant, sg, indef, [])))),
               'He thinks that she has a soul.'-clause(think, present, pos, pron(3, sg, m), that(clause(have, present, pos, pron(3, sg, f), np(soul, sg, indef, []), []))),
               'He is still a child.'-copula(present, pos, pron(3, sg, m), adv(still, np(child, sg, indef, []))),
               'The holding company was just a blind.'-copula(past, pos, np(company, sg, def, [n(holding)]), adv(just, np(blind, sg, indef, []))),
               'Spill the beans all over the table.'-clause(spill, imperative, pos, pron(2, sg, _), np(bean, pl, def, []), [pp(all_over, np(table, sg, def, []))]) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'He knew he was right.', R2)) -> true ; R2 = none ),
    check('a clause with no that before a pronoun', R2, clause(know, past, pos, pron(3, sg, m), that(copula(past, pos, pron(3, sg, m), adj([right]))))),
    ( R2 \== none, typology_write(english, R2, W2) -> true ; W2 = none ),
    check('and written with that', W2, 'He knew that he was right.'),
    ( once(typology_read(english, 'Recall the defective auto tires.', R3)) -> true ; R3 = none ),
    ( R3 = clause(recall, imperative, pos, _, np(tire, pl, def, [defective, n(auto)])) -> A3 = yes ; A3 = R3 ),
    check('no clause with no that before a noun phrase', A3, yes),
    ( once(typology_read(english, 'He goes south every winter for the golfing.', R4)) -> true ; R4 = none ),
    ( R4 = clause(go, present, pos, _, none, [adv(south)|_]) -> A4 = yes ; A4 = R4 ),
    check('no adverb before a linking verb complement', A4, yes).

%% 1.145.0: an adverb before a phrasal verb, a floating all, as to and so as
%% to, an equative, the very N, a part of a noun phrase, rather than.
parts_and_equals :-
    section('an adverb before a phrasal verb, a floating all, an equative, the very, a part, rather than'),
    forall(member(T-Want-Back, [
               'He suddenly gave up.'-clause(give_up, past, pos, pron(3, sg, m), none, [adv(suddenly)])-'He gave up suddenly.',
               'He quickly threw out the ball.'-clause(throw_out, past, pos, pron(3, sg, m), np(ball, sg, def, []), [adv(quickly)])-'He threw out the ball quickly.',
               'The reviews were all positive.'-copula(past, pos, all(np(review, pl, def, [])), adj([positive]))-'All the reviews were positive.',
               'The various reports all agreed.'-clause(agree, past, pos, all(np(report, pl, def, [various])), none)-'All the various reports agreed.',
               'A lay opinion as to the cause.'-phrase(np_pp(np(opinion, sg, indef, [lay]), pp(as_to, np(cause, sg, def, []))))-same,
               'Her face was as hard as stone.'-copula(past, pos, of(pron(3, sg, f), np(face, sg, def, [])), adj([ap(adv(as, hard), pp(as, np(stone, sg, mass, [])))]))-same,
               'Suspense is the very stuff of narrative.'-copula(present, pos, np(suspense, sg, mass, []), of(np(narrative, sg, mass, []), np(stuff, sg, def, [very])))-same,
               'One of the boys came.'-clause(come, past, pos, part(one, np(boy, pl, def, [])), none)-same,
               'Each of them came.'-clause(come, past, pos, part(each, pron(3, pl, _)), none)-same,
               'Much of the land is dry.'-copula(present, pos, part(much, np(land, sg, def, [])), adj([dry]))-same,
               'He saw one of the boys.'-clause(see, past, pos, pron(3, sg, m), part(one, np(boy, pl, def, [])))-same,
               'Totem poles are modern rather than prehistoric.'-copula(present, pos, np(pole, pl, indef, [n(totem)]), adj([rather([modern, prehistoric])]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He is a very good man.', R2)) -> true ; R2 = none ),
    check('very before another adjective grades it', R2, copula(present, pos, pron(3, sg, m), np(man, sg, indef, [adv(very, good)]))),
    ( once(typology_read(english, 'Each of them come.', R3)) -> true ; R3 = none ),
    check('a part of each is singular', R3, none),
    ( once(typology_read(english, 'One of boys came.', R4)) -> true ; R4 = none ),
    check('no part of a bare plural', R4, none),
    ( once(typology_read(english, 'He painted all day.', R5)) -> true ; R5 = none ),
    check('all before a noun of time stays the time', R5, clause(paint, past, pos, pron(3, sg, m), none, [time(np(day, sg, all, []))])).

%% 1.146.0: so and so that, a command with a subordinate clause, those who,
%% adjectives joined by or, a few and too many, a possessed head with a
%% possessor of its own, an adverb of two words, an adverb before a command
%% or after it and a comma.
adverbs_and_articles :-
    section('so, a command with a subordinate clause, those who, a few, a possessor in a possessed head, no longer, please'),
    forall(member(T-Want-Back, [
               'Treat the water so it can be drunk.'-sub(so, clause(treat, imperative, pos, pron(2, sg, _), np(water, sg, def, [])), copula(modal(can), pos, pron(3, sg, n), adj([drunk])))-same,
               'Close the door if it rains.'-sub(if, clause(close, imperative, pos, pron(2, sg, _), np(door, sg, def, [])), clause(rain, present, pos, pron(3, sg, n), none))-same,
               'If you are cold, turn up the heat.'-sub(if, clause(turn_up, imperative, pos, pron(2, sg, _), np(heat, sg, def, [])), copula(present, pos, pron(2, sg, _), adj([cold])))-'Turn up the heat if you are cold.',
               'He forgave those who had harmed him.'-clause(forgive, past, pos, pron(3, sg, m), rel(qp(those, person), clause(harm, pluperfect, pos, gap, pron(3, sg, m))))-'He forgave those that had harmed him.',
               'His hair was red or brown.'-copula(past, pos, of(pron(3, sg, m), np(hair, sg, def, [])), adj([or([red, brown])]))-same,
               'He made a few remarks.'-clause(make, past, pos, pron(3, sg, m), np(remark, pl, a_few, []))-same,
               'He missed too many rehearsals.'-clause(miss, past, pos, pron(3, sg, m), np(rehearsal, pl, too_many, []))-same,
               'Too much sun is harmful to the skin.'-copula(present, pos, np(sun, sg, too_much, []), adj([ap(harmful, pp(to, np(skin, sg, def, [])))]))-same,
               'The world\'s heritage of knowledge.'-phrase(of(np(knowledge, sg, mass, []), of(np(world, sg, def, []), np(heritage, sg, def, []))))-same,
               'A nation\'s balance of trade is favorable.'-copula(present, pos, of(np(trade, sg, mass, []), of(np(nation, sg, indef, []), np(balance, sg, def, []))), adj([favorable]))-same,
               'He could no longer contain his hostility.'-clause(contain, modal(could), pos, pron(3, sg, m), of(pron(3, sg, m), np(hostility, sg, def, [])), [adv(no_longer)])-'He could contain his hostility no longer.',
               'Refill my glass, please.'-clause(refill, imperative, pos, pron(2, sg, _), of(pron(1, sg, _), np(glass, sg, def, [])), [adv(please)])-'Refill my glass please.',
               'Please read the passage aloud.'-clause(read, imperative, pos, pron(2, sg, _), np(passage, sg, def, []), [adv(aloud), adv(please)])-'Read the passage aloud please.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'As he called the role he put a check mark.', R2)) -> true ; R2 = none ),
    ( R2 = sub(as, clause(put, past, _, _, _), _) -> A2 = yes ; A2 = R2 ),
    check('a command after a subordinate clause only past a comma', A2, yes),
    ( once(typology_read(english, 'If you are cold turn up the heat.', R3)) -> true ; R3 = none ),
    check('no comma, no command after the subordinate clause', R3, none),
    ( once(typology_read(english, 'He saw a few.', R4)) -> true ; R4 = none ),
    check('a few before a noun alone', R4, none),
    ( once(typology_read(english, 'Those sleep.', R5)) -> true ; R5 = none ),
    check('those alone is no subject', R5, none).

%% 1.147.0: the WordNet noun's chance, a noun phrase of time first, other
%% and another, a quantifier pronoun with adjectives, a part as a copula's
%% predicate, a reciprocal that no text reads.
chance_nouns :-
    section('a WordNet noun, a time first, other and another, something with adjectives, a part as a predicate'),
    forall(member(T-Want-Back, [
               'A deep gash.'-phrase(np(gash, sg, indef, [deep]))-same,
               'He had a fierce wrestle.'-clause(have, past, pos, pron(3, sg, m), np(wrestle, sg, indef, [fierce]))-same,
               'The cool of early morning.'-phrase(of(np(morning, sg, mass, [early]), np(cool, sg, def, [])))-same,
               'Let him have his say.'-clause(let, imperative, pos, pron(2, sg, _), clause(have, infinitive, pos, pron(3, sg, m), of(pron(3, sg, m), np(say, sg, def, []))))-same,
               'His economics textbook is in its tenth edition.'-copula(present, pos, of(pron(3, sg, m), np(textbook, sg, def, [n(economics)])), pp(in, of(pron(3, sg, n), np(edition, sg, def, [tenth]))))-same,
               'This time he succeeded.'-clause(succeed, past, pos, pron(3, sg, m), none, [time(np(time, sg, this, []))])-'He succeeded this time.',
               'Every year she visits her aunt.'-clause(visit, present, pos, pron(3, sg, f), of(pron(3, sg, f), np(aunt, sg, def, [])), [time(np(year, sg, every, []))])-'She visits her aunt every year.',
               'He saw others.'-clause(see, past, pos, pron(3, sg, m), np(other, pl, indef, []))-same,
               'A true virus cannot spread to another computer without human assistance.'-clause(spread, modal(can), neg, np(virus, sg, indef, [true]), none, [pp(to, np(computer, sg, another, [])), pp(without, np(assistance, sg, mass, [human]))])-same,
               'Everyone involved in the bribery case has been identified.'-copula(perfect, pos, rel(qp(every, person), copula(present, pos, gap, adj([ap(involved, pp(in, np(case, sg, def, [n(bribery)])))]))), adj([identified]))-same,
               'This weight of evidence is something mystical and unanalyzable.'-copula(present, pos, of(np(evidence, sg, mass, []), np(weight, sg, this, [])), rel(qp(some, thing), copula(present, pos, gap, adj([mystical, unanalyzable]))))-'This weight of evidence is something that is mystical and unanalyzable.',
               'A limousine is one of the fringe benefits of the job.'-copula(present, pos, np(limousine, sg, indef, []), part(one, of(np(job, sg, def, []), np(benefit, pl, def, [fringe]))))-'A limousine is one of the job\'s fringe benefits.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( typology_wn_noun(english, gash) -> A1 = yes ; A1 = no ),
    check('gash is a WordNet noun of the chance', A1, yes),
    ( once(typology:ty_noun(english, gash, _, _, _, _)) -> A2 = left ; A2 = none ),
    check('the chance leaves no row behind', A2, none),
    ( typology_wn_noun(english, the) -> A3 = yes ; A3 = no ),
    check('a word of grammar is no WordNet noun of the chance', A3, no),
    ( once(typology_read(english, 'The two sofas face each other.', R4)) -> true ; R4 = none ),
    check('a reciprocal is read as one (since 1.158.0)', R4, clause(face, present, pos, np(sofa, pl, def, [two]), recip(each_other))),
    ( once(typology_read(english, 'The British like to keep a stiff upper lip.', R5)) -> true ; R5 = none ),
    check('no chance noun before an infinitive', R5, none),
    ( once(typology_read(english, 'He saw something strange.', R6)) -> true ; R6 = none ),
    check('something with an adjective as an object', R6, clause(see, past, pos, pron(3, sg, m), rel(qp(some, thing), copula(present, pos, gap, adj([strange]))))).

%% 1.148.0: a particle verb's chance, a particle after its object, the
%% denial's chance, an adjective before a name, even and more than, more
%% and less as articles, a WordNet noun's plural and a first adjective.
split_particles :-
    section('a particle verb, a particle after its object, not before an adjective, an adjective before a name, even, more and less'),
    forall(member(T-Want-Back, [
               'The ship sails on.'-clause(sail_on, present, pos, np(ship, sg, def, []), none)-same,
               'He emptied out a shoeful of water.'-clause(empty_out, past, pos, pron(3, sg, m), of(np(water, sg, mass, []), np(shoeful, sg, indef, [])))-same,
               'He picked them up.'-clause(pick_up, past, pos, pron(3, sg, m), pron(3, pl, _))-same,
               'Stack the books up.'-clause(stack_up, imperative, pos, pron(2, sg, _), np(book, pl, def, []))-'Stack up the books.',
               'The decree is nisi and not absolute.'-copula(present, pos, np(decree, sg, def, []), adj([nisi, adv(not, absolute)]))-same,
               'The fens of eastern England.'-phrase(of(adjs([eastern], name('England')), np(fen, pl, def, [])))-same,
               'He lived in rural Tennessee.'-clause(live, past, pos, pron(3, sg, m), none, [pp(in, adjs([rural], name('Tennessee')))])-same,
               'Even atheists can be eschatologically minded.'-copula(modal(can), pos, even(np(atheist, pl, indef, [])), adj([adv(eschatologically, minded)]))-same,
               'His contention contains more than an echo of Rousseau.'-clause(contain, present, pos, of(pron(3, sg, m), np(contention, sg, def, [])), more_than(of(name('Rousseau'), np(echo, sg, indef, []))))-same,
               'Came out flat for less work and more pay.'-clause(come_out, past, pos, pron(3, sg, zero), none, [adv(flat), pp(for, and([np(work, sg, less, []), np(pay, sg, more, [])]))])-same,
               'The caramels.'-phrase(np(caramel, pl, def, []))-same,
               'Chewy caramels.'-phrase(np(caramel, pl, indef, [chewy]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'The walls came tumbling down.', R1)) -> true ; R1 = none ),
    check('a bare singular noun is no object before a particle', R1, none),
    ( once(typology_read(english, 'The amount was paid in full.', R2)) -> true ; R2 = none ),
    check('no particle verb before an adjective alone (since 1.152.0 in_full, the phrase word)', R2, clause(pay, pass(past), pos, np(amount, sg, def, []), none, [adv(in_full)])),
    ( once(typology:ty_phrasal(english, sail_on, _, _, _)) -> A1 = left ; A1 = none ),
    check('the particle verb chance leaves no row behind', A1, none),
    ( once(typology:ty_noun(english, caramel, _, _, _, _)) -> A2 = left ; A2 = none ),
    check('the plural chance leaves no row behind', A2, none).

%% 1.149.0: all before a possessor, a determiner joined nouns share (since
%% 1.231.0 a person's or an animal's noun after any first item), bare
%% noun phrases joined as a possessor, the participle adjective's chance,
%% the chance of an adverb before a copula clause, win with two objects.
joined_possessors :-
    section('all before a possessor, a shared determiner, bare nouns joined as a possessor, a participle as an adjective, an adverb before a copula clause, win'),
    forall(member(T-Want-Back, [
               'His evasion of all his creditors.'-phrase(of(all(of(pron(3, sg, m), np(creditor, pl, def, []))), of(pron(3, sg, m), np(evasion, sg, def, []))))-same,
               'He saw the dog and cat.'-clause(see, past, pos, pron(3, sg, m), and([np(dog, sg, def, []), np(cat, sg, def, [])]))-'He saw the dog and the cat.',
               'A wing is attached to an aircraft or bird.'-copula(present, pos, np(wing, sg, indef, []), adj([ap(attached, pp(to, or([np(aircraft, sg, indef, []), np(bird, sg, indef, [])])))]))-'A wing is attached to an aircraft or a bird.',
               'The title and author were printed on the spine of the book.'-copula(past, pos, and([np(title, sg, def, []), np(author, sg, def, [])]), adj([ap(printed, pp(on, of(np(book, sg, def, []), np(spine, sg, def, []))))]))-'The title and the author were printed on the book''s spine.',
               'The room had only a bed and chair.'-clause(have, past, pos, np(room, sg, def, []), only(and([np(bed, sg, indef, []), np(chair, sg, indef, [])])))-'The room had only a bed and a chair.',
               'Her husband and mother-in-law tyrannize her.'-clause(tyrannize, present, pos, and([of(pron(3, sg, f), np(husband, sg, def, [])), of(pron(3, sg, f), np('mother-in-law', sg, def, []))]), pron(3, sg, f))-'Her husband and her mother-in-law tyrannize her.',
               'The interaction of yin and yang.'-phrase(of(and([np(yin, sg, mass, []), np(yang, sg, mass, [])]), np(interaction, sg, def, [])))-same,
               'A crowd of sitters and standers.'-phrase(of(and([np(sitter, pl, indef, []), np(stander, pl, indef, [])]), np(crowd, sg, indef, [])))-same,
               'Rejection of the transplanted liver.'-phrase(of(np(liver, sg, def, [transplanted]), np(rejection, sg, mass, [])))-same,
               'Colossal crumbling ruins of an ancient temple.'-phrase(of(np(temple, sg, indef, [ancient]), np(ruin, pl, indef, [colossal, crumbling])))-same,
               'A confessed murderer.'-phrase(np(murderer, sg, indef, [confessed]))-same,
               'Fortunately the pain was mild.'-copula(past, pos, np(pain, sg, def, []), adj([adv(fortunately, mild)]))-'The pain was fortunately mild.',
               'Unfortunately, the house was small.'-copula(past, pos, np(house, sg, def, []), adj([adv(unfortunately, small)]))-'The house was unfortunately small.',
               'His diligence won him quick promotions.'-clause(win, past, pos, of(pron(3, sg, m), np(diligence, sg, def, [])), io(pron(3, sg, m), np(promotion, pl, indef, [quick])))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'A cup of tea and a biscuit.', R1)) -> true ; R1 = none ),
    check('an item with an article is no bare noun phrase of a joined possessor', R1, phrase(and([of(np(tea, sg, mass, []), np(cup, sg, indef, [])), np(biscuit, sg, indef, [])]))),
    ( once(typology_read(english, 'An impressive array of food ready and waiting for the guests.', R2)) -> true ; R2 = none ),
    check('no bare noun of an adjective\'s word after a noun\'s word read as an adjective (since 1.152.0 ready_and_waiting, the phrase word)', R2, phrase(of(np(food, sg, mass, [ap(ready_and_waiting, pp(for, np(guest, pl, def, [])))]), np(array, sg, indef, [impressive])))),
    ( once(typology_read(english, 'Often drugs and crime are not dissociable.', R3)) -> true ; R3 = none ),
    check('a front adverb before a copula clause denied (none through 1.167.0; since 1.168.0 it grades the denial and its adjective)', R3, copula(present, pos, and([np(drug, pl, indef, []), np(crime, sg, mass, [])]), adj([adv(often, adv(not, dissociable))]))),
    ( once(typology_read(english, 'Subdued lights and soft music.', R4)) -> true ; R4 = none ),
    check('a bare plural shares no determiner', R4, phrase(and([np(light, pl, indef, [subdued]), np(music, sg, mass, [soft])]))),
    ( once(typology:ty_adjective(english, transplanted, _, _, _)) -> A1 = left ; A1 = none ),
    check('the participle adjective\'s chance leaves no row behind', A1, none),
    ( typology_part_adjective(english, transplanted) -> A2 = yes ; A2 = no ),
    check('a verb\'s participle is a participle adjective', A2, yes),
    ( typology_part_adjective(english, broken) -> A3 = yes ; A3 = no ),
    check('an adjective\'s word is none', A3, no).

grades_and_denials :-
    section('a grade of a graded adjective, an adverb before a copula\'s adposition phrase, an adjective\'s word as an adverb, a phrase denied'),
    forall(member(T-Want-Back, [
               'She was rather indecently dressed.'-copula(past, pos, pron(3, sg, f), adj([adv(rather, adv(indecently, dressed))]))-same,
               'This building is aesthetically very pleasing.'-copula(present, pos, np(building, sg, this, []), adj([adv(aesthetically, adv(very, pleasing))]))-same,
               'They had a most twirlingly magnificent time.'-clause(have, past, pos, pron(3, pl, _), np(time, sg, indef, [adv(most, adv(twirlingly, magnificent))]))-same,
               'She was madly in love.'-copula(past, pos, pron(3, sg, f), adv(madly, pp(in, np(love, sg, mass, []))))-same,
               'He is always in the know.'-copula(present, pos, pron(3, sg, m), adv(always, pp(in, np(know, sg, def, []))))-same,
               'They meet monthly.'-clause(meet, present, pos, pron(3, pl, _), none, [adv(monthly)])-same,
               'He repeated her remarks verbatim.'-clause(repeat, past, pos, pron(3, sg, m), of(pron(3, sg, f), np(remark, pl, def, [])), [adv(verbatim)])-same,
               'She stood there akimbo.'-clause(stand, past, pos, pron(3, sg, f), none, [adv(there), adv(akimbo)])-same,
               'Not a blessed dime.'-phrase(not(np(dime, sg, indef, [blessed])))-same,
               'Not the most salubrious campsite.'-phrase(not(np(campsite, sg, def, [adv(most, salubrious)])))-same,
               'Not quite finished.'-phrase(not(adj([adv(quite, finished)])))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'As the wedding day drew near.', R1)) -> true ; R1 = none ),
    check('an adposition\'s word is no adjective-adverb of the chance', R1, none),
    ( once(typology_read(english, 'Not not a dime.', R2)) -> true ; R2 = none ),
    check('a phrase is denied once', R2, none),
    ( once(typology_read(english, 'He is small.', R3)) -> true ; R3 = none ),
    check('an adjective\'s word that reads as one is no adverb', R3, copula(present, pos, pron(3, sg, m), adj([small]))),
    ( once(typology:ty_adverb(english, _, monthly)) -> A1 = left ; A1 = none ),
    check('the adjective-adverb\'s chance leaves no row behind', A1, none),
    ( typology_chance_adverb(english, monthly) -> A2 = yes ; A2 = no ),
    check('an adjective\'s word WordNet gives as an adverb is a chance adverb', A2, yes),
    ( typology_chance_adverb(english, near) -> A3 = yes ; A3 = no ),
    check('an adposition\'s word is none', A3, no),
    ( typology_chance_adverb(english, very) -> A4 = yes ; A4 = no ),
    check('an adverb\'s word is none', A4, no).

much_and_backs :-
    section('much as a grade, a graded comparative, an adverb after a copula\'s adjective, a last -ly word no compound noun'),
    forall(member(T-Want-Back, [
               'The volcano is very much alive.'-copula(present, pos, np(volcano, sg, def, []), adj([adv(very, adv(much, alive))]))-same,
               'The male fur seal is much larger than the female.'-copula(present, pos, np(seal, sg, def, [male, n(fur)]), adj([ap(adv(much, adv(more, large)), pp(than, np(female, sg, def, [])))]))-same,
               'The seal is slightly larger than the female.'-copula(present, pos, np(seal, sg, def, []), adj([ap(adv(slightly, adv(more, large)), pp(than, np(female, sg, def, [])))]))-same,
               'A much larger dog.'-phrase(np(dog, sg, indef, [adv(much, adv(more, large))]))-same,
               'Much too dear for my pocketbook.'-phrase(adj([ap(adv(much, adv(too, dear)), pp(for, of(pron(1, sg, _), np(pocketbook, sg, def, []))))]))-same,
               'The royal couple\'s much heralded world tour.'-phrase(of(np(couple, sg, def, [royal]), np(tour, sg, def, [adv(much, heralded), world])))-same,
               'They were much in evidence.'-copula(past, pos, pron(3, pl, _), adv(much, pp(in, np(evidence, sg, mass, []))))-same,
               'The people are friendly hereabouts.'-copula(present, pos, np(person, pl, def, []), adj([adv(hereabouts, friendly)]))-'The people are hereabouts friendly.',
               'Closely related taxonomically.'-phrase(adj([adv(taxonomically, adv(closely, related))]))-'Taxonomically closely related.',
               'We pay the rent monthly.'-clause(pay, present, pos, pron(1, pl, _), np(rent, sg, def, []), [adv(monthly)])-same,
               'They visit their mother weekly.'-clause(visit, present, pos, pron(3, pl, _), of(pron(3, pl, _), np(mother, sg, def, [])), [adv(weekly)])-same,
               'The tree is much taller.'-copula(present, pos, np(tree, sg, def, []), adj([adv(much, adv(more, tall))]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'So little republican and so much aristocratic sentiment.', R1)) -> true ; R1 = none ),
    check('in a noun phrase much grades no plain adjective', R1, phrase(and([np(republican, sg, mass, [adv(so, little)]), np(sentiment, sg, so_much, [aristocratic])]))),
    ( once(typology_read(english, 'Much water.', R2)) -> true ; R2 = none ),
    check('much before a noun stays the article', R2, phrase(np(water, sg, much, []))),
    ( once(typology_read(english, 'He had a drop too much to drink.', R3)) -> true ; R3 = none ),
    check('much is no clause\'s adverb', R3, none),
    ( once(typology_read(english, 'He was manifestly too important to leave off the guest list.', R4)) -> true ; R4 = none ),
    check('a grade of a grade takes no phrase of to', R4, none),
    ( typology_write(english, copula(present, pos, np(seal, sg, def, []), adj([adv(much, adv(more, large))])), W5) -> true ; W5 = none ),
    check('a graded comparative is written in one word', W5, 'The seal is much larger.').

%% 1.152.0: a noun of a word and man, a group noun's plural, astride, and
%% the phrase word's chance.
plurals_and_phrases :-
    section('the plural of a noun of man, a group noun with no -s, astride, a phrase word of WordNet'),
    forall(member(T-Want-Back, [
               'The firemen sleep.'-clause(sleep, present, pos, np(fireman, pl, def, []), none)-same,
               'The policewomen sleep.'-clause(sleep, present, pos, np(policewoman, pl, def, []), none)-same,
               'The craftsmen sleep.'-clause(sleep, present, pos, np(craftsman, pl, def, []), none)-same,
               'The henchmen sleep.'-clause(sleep, present, pos, np(henchman, pl, def, []), none)-same,
               'The humans sleep.'-clause(sleep, present, pos, np(human, pl, def, []), none)-same,
               'The caymans sleep.'-clause(sleep, present, pos, np(cayman, pl, def, []), none)-same,
               'Stout seamen.'-phrase(np(seaman, pl, indef, [stout]))-same,
               'The police were hungry.'-copula(past, pos, np(police, pl, def, []), adj([hungry]))-same,
               'Fresh fruit are railed from Italy to Belgium.'-clause(rail, pass(present), pos, np(fruit, pl, indef, [fresh]), none, [pp(from, name('Italy')), pp(to, name('Belgium'))])-'Fresh fruits are railed from Italy to Belgium.',
               'He sat astride the horse.'-clause(sit, past, pos, pron(3, sg, m), none, [pp(astride, np(horse, sg, def, []))])-same,
               'He looked for her in vain.'-clause(look, past, pos, pron(3, sg, m), none, [pp(for, pron(3, sg, f)), adv(in_vain)])-same,
               'They performed a cappella.'-clause(perform, past, pos, pron(3, pl, _), none, [adv(a_cappella)])-same,
               'The house was completed ahead of time.'-clause(complete, pass(past), pos, np(house, sg, def, []), none, [adv(ahead_of_time)])-same,
               'A bona fide offer.'-phrase(np(offer, sg, indef, [bona_fide]))-same,
               'Constant revision keeps the book au courant.'-clause(keep, present, pos, np(revision, sg, mass, [constant]), oc(np(book, sg, def, []), adj([au_courant])))-same,
               'Found himself loaded down with responsibilities.'-clause(find, past, pos, pron(3, sg, zero), oc(refl(pron(3, sg, m)), adj([loaded_down])), [pp(with, np(responsibility, pl, indef, []))])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    findall(M-P, ( member(M, [fireman, alderman, policewoman, henchman, human, cayman]), typology_plural(english, M, P) ), Ps),
    check('the plurals of nouns of man', Ps, [fireman-firemen, alderman-aldermen, policewoman-policewomen, henchman-henchmen, human-humans, cayman-caymans]),
    findall(K-M2-Y, ( member(K-M2, [adverb-in_vain, adjective-bona_fide, adverb-quickly, adverb-no_longer, adverb-quite_a, adverb-too_much]),
                      ( typology_phrase_word(english, K, M2) -> Y = yes ; Y = no ) ), Ys),
    check('the phrase words: WordNet\'s, of no row, no article last; too first (since 1.176.0, at the end of the words)', Ys,
          [adverb-in_vain-yes, adjective-bona_fide-yes, adverb-quickly-no, adverb-no_longer-no, adverb-quite_a-no, adverb-too_much-yes]),
    ( once(typology_read(english, 'Quite a walk.', R1)) -> true ; R1 = none ),
    check('a phrase word with an article last is none', R1, none).

%% 1.153.0: rather than between noun phrases, the adposition said again,
%% the subordinators of several words and every row of a kind, a phrase
%% word before a comma.
rather_and_subordinators :-
    section('rather than between noun phrases, the adposition said again, as if, as soon as, as long as, although, a phrase word before a comma'),
    forall(member(T-Want-Back, [
               'The dog rather than the cat sleeps.'-clause(sleep, present, pos, rather([np(dog, sg, def, []), np(cat, sg, def, [])]), none)-same,
               'An adscititious habit rather than an inherent taste.'-phrase(rather([np(habit, sg, indef, [adscititious]), np(taste, sg, indef, [inherent])]))-same,
               'The dog, the cat or the bird rather than the horse sleeps.'-clause(sleep, present, pos, or([np(dog, sg, def, []), np(cat, sg, def, []), rather([np(bird, sg, def, []), np(horse, sg, def, [])])]), none)-same,
               'Irrigation by gravitation rather than by pumps.'-phrase(np_pp(np(irrigation, sg, mass, []), pp(by, rather([np(gravitation, sg, mass, []), np(pump, pl, indef, [])]))))-'Irrigation by gravitation rather than pumps.',
               'He walked to the park and to the river.'-clause(walk, past, pos, pron(3, sg, m), none, [pp(to, and([np(park, sg, def, []), np(river, sg, def, [])]))])-'He walked to the park and the river.',
               'The dog sleeps as if it is tired.'-sub(as_if, clause(sleep, present, pos, np(dog, sg, def, []), none), copula(present, pos, pron(3, sg, n), adj([tired])))-same,
               'The dog sleeps as though it is tired.'-sub(as_if, clause(sleep, present, pos, np(dog, sg, def, []), none), copula(present, pos, pron(3, sg, n), adj([tired])))-'The dog sleeps as if it is tired.',
               'The dog sleeps as long as the cat sleeps.'-sub(as_long_as, clause(sleep, present, pos, np(dog, sg, def, []), none), clause(sleep, present, pos, np(cat, sg, def, []), none))-same,
               'The channel will be open to navigation as soon as the ice melts.'-sub(as_soon_as, copula(future, pos, np(channel, sg, def, []), adj([ap(open, pp(to, np(navigation, sg, mass, [])))])), clause(melt, present, pos, np(ice, sg, def, []), none))-same,
               'The dog sleeps although the cat sleeps.'-sub(though, clause(sleep, present, pos, np(dog, sg, def, []), none), clause(sleep, present, pos, np(cat, sg, def, []), none))-'The dog sleeps though the cat sleeps.',
               'The dog sleeps even though the cat sleeps.'-sub(though, clause(sleep, present, pos, np(dog, sg, def, []), none), clause(sleep, present, pos, np(cat, sg, def, []), none))-'The dog sleeps though the cat sleeps.',
               'Of course, she arrived late.'-clause(arrive, past, pos, pron(3, sg, f), none, [adv(late), adv(of_course)])-'She arrived late of course.',
               'As usual, she arrived late.'-clause(arrive, past, pos, pron(3, sg, f), none, [adv(late), adv(as_usual)])-'She arrived late as usual.',
               'Then again, she might not go.'-clause(go, modal(might), neg, pron(3, sg, f), none, [adv(then_again)])-'She might not go then again.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( typology_write(english, clause(sleep, present, pos, rather([np(dog, sg, def, []), np(cat, sg, def, []), np(bird, sg, def, [])]), none), W1) -> true ; W1 = none ),
    check('rather between noun phrases joins two alone', W1, none),
    ( once(typology_read(english, 'A palace guardsman stiff as a poker.', R2)) -> R2 =.. [F2|_] ; F2 = none ),
    check('a word of a subordinator alone is no subordinator of several words', F2, phrase).

%% 1.154.0: a participle after a noun, a gerund after a subordinator, a
%% relative clause of no marker in a phrase, an infinitive after it.
participles_and_relatives :-
    section('a participle after a noun, a gerund after a subordinator, a relative clause of no marker in a phrase, an infinitive after it'),
    forall(member(T-Want-Back, [
               'The balcony overlooking the ballroom.'-phrase(rel(np(balcony, sg, def, []), clause(overlook, gerund, pos, gap, np(ballroom, sg, def, []))))-same,
               'He wrote a note expressing his regret.'-clause(write, past, pos, pron(3, sg, m), rel(np(note, sg, indef, []), clause(express, gerund, pos, gap, of(pron(3, sg, m), np(regret, sg, def, [])))))-same,
               'The dog eating the bone sleeps.'-clause(sleep, present, pos, rel(np(dog, sg, def, []), clause(eat, gerund, pos, gap, np(bone, sg, def, []))), none)-same,
               'A succession of stalls offering soft drinks.'-phrase(of(rel(np(stall, pl, indef, []), clause(offer, gerund, pos, gap, np(drink, pl, indef, [soft]))), np(succession, sg, indef, [])))-same,
               'He died while undergoing surgery.'-sub(while, clause(die, past, pos, pron(3, sg, m), none), ger(undergo, np(surgery, sg, mass, []), []))-same,
               'He sang while eating the apple.'-sub(while, clause(sing, past, pos, pron(3, sg, m), none), ger(eat, np(apple, sg, def, []), []))-same,
               'The problem he faced.'-phrase(rel(np(problem, sg, def, []), clause(face, past, pos, pron(3, sg, m), gap)))-'The problem that he faced.',
               'It is ludicrous to call a cottage a mansion.'-copula(present, pos, pron(3, sg, n), adj([ap(ludicrous, inf(call, oc(np(cottage, sg, indef, []), np(mansion, sg, indef, []))))]))-same,
               'It was not possible to complete the computation in a single pass.'-copula(past, neg, pron(3, sg, n), adj([ap(possible, inf(complete, np(computation, sg, def, []), [pp(in, np(pass, sg, indef, [single]))]))]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    forall(member(T2, ['The city fathers tried vainly to find a solution.', 'The army was in the field awaiting action.', 'Score the SAT essays.']),
           ( ( once(typology_read(english, T2, R2)) -> true ; R2 = none ),
             atomic_list_concat(['English, no reading of no marker or of a participle: ', T2], Label3),
             check(Label3, R2, none) )),
    ( once(typology_read(english, 'It is close to home.', R4)) -> true ; R4 = none ),
    check('an adjective after it keeps its adposition phrase', R4, copula(present, pos, pron(3, sg, n), adj([ap(close, pp(to, np(home, sg, mass, [])))]))).

%% 1.155.0: a possessed predicate with a tail, adjectives joined by a
%% comma, a phrase before or after a statement, two statements joined by a
%% comma, an infinitive as a copula's predicate.
phrases_and_tails :-
    section('a possessed predicate with a tail, adjectives joined by a comma, a phrase before or after a statement, statements joined by a comma, an infinitive as a predicate'),
    forall(member(T-Want-Back, [
               'Hard work was his escape from worry.'-copula(past, pos, np(work, sg, mass, [hard]), np_pp(of(pron(3, sg, m), np(escape, sg, def, [])), pp(from, np(worry, sg, mass, []))))-same,
               'It is their practice to give raises.'-copula(present, pos, pron(3, sg, n), np_pp(of(pron(3, pl, _), np(practice, sg, def, [])), inf(give, np(raise, pl, indef, []))))-same,
               'The big, red dog sleeps.'-clause(sleep, present, pos, np(dog, sg, def, [big, red]), none)-'The big red dog sleeps.',
               'Tired, he left.'-dep(adj([tired]), clause(leave, past, pos, pron(3, sg, m), none))-same,
               'Opening the door, he left.'-dep(ger(open, np(door, sg, def, []), []), clause(leave, past, pos, pron(3, sg, m), none))-same,
               'He was a good man, decent and sincere.'-dep(adj([decent, sincere]), copula(past, pos, pron(3, sg, m), np(man, sg, indef, [good])))-'Decent and sincere, he was a good man.',
               'He\'s not a friend, he\'s an infliction.'-and([copula(present, neg, pron(3, sg, m), np(friend, sg, indef, [])), copula(present, pos, pron(3, sg, m), np(infliction, sg, indef, []))])-'He is not a friend and he is an infliction.',
               'Their answer was to sue me.'-copula(past, pos, of(pron(3, pl, _), np(answer, sg, def, [])), inf(sue, pron(1, sg, _)))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    forall(member(T2, ['Sat completely still, sick with envy.', 'We\'ve just finished painting the walls, so don\'t touch them.']),
           ( ( once(typology_read(english, T2, R2)) -> true ; R2 = none ),
             atomic_list_concat(['English, no reading of a comma joined: ', T2], Label3),
             check(Label3, R2, none) )),
    %% Since 1.167.0 an adverb may stand before a gerund: `Geologically
    %% speaking' is a phrase before the statement, never a statement joined
    %% by a comma.
    ( once(typology_read(english, 'Geologically speaking, this area is extremely interesting.', R5)) -> true ; R5 = none ),
    check('English, a gerund phrase first with its adverb before it, no statements joined', R5,
          dep(ger(speak, none, [adv(geologically)]), copula(present, pos, np(area, sg, this, []), adj([adv(extremely, interesting)])))),
    ( once(typology_read(english, 'He is to blame.', R4)) -> true ; R4 = none ),
    check('a pronoun\'s copula takes no infinitive as its predicate', R4, copula(present, pos, pron(3, sg, m), pp(to, np(blame, sg, mass, [])))).

%% 1.156.0: an adjunct first in the second of two statements joined by a
%% comma, two commands joined, a copula's two predicates joined (not X but
%% Y among them), a phrase word grading an adjective, the WordNet verbs a
%% regular form of an uncounted verb gave.
joined_and_said :-
    section('an adjunct first after a comma, two commands joined, a copula\'s predicates joined, not X but Y, more and more, weed'),
    forall(member(T-Want-Back, [
               'He came home, then he ate.'-and([clause(come, past, pos, pron(3, sg, m), none, [adv(home)]), clause(eat, past, pos, pron(3, sg, m), none, [adv(then)])])-'He came home and he ate then.',
               'Upend the box and empty the contents.'-and([clause(upend, imperative, pos, pron(2, sg, Y), np(box, sg, def, [])), clause(empty, imperative, pos, pron(2, sg, Y), np(content, pl, def, []))])-same,
               'Sit down or go home.'-or([clause(sit_down, imperative, pos, pron(2, sg, Y2), none), clause(go, imperative, pos, pron(2, sg, Y2), none, [adv(home)])])-same,
               'The nomination was brief and to the point.'-copula(past, pos, np(nomination, sg, def, []), and([adj([brief]), pp(to, np(point, sg, def, []))]))-same,
               'He is a friend and an enemy.'-copula(present, pos, pron(3, sg, m), and([np(friend, sg, indef, []), np(enemy, sg, indef, [])]))-same,
               'The factor is not nitrate but phosphate.'-copula(present, pos, np(factor, sg, def, []), but([not(np(nitrate, sg, mass, [])), np(phosphate, sg, mass, [])]))-same,
               'The action is no longer in technology stocks but in municipal bonds.'-copula(present, pos, np(action, sg, def, []), but([adv(no_longer, pp(in, np(stock, pl, indef, [n(technology)]))), pp(in, np(bond, pl, indef, [municipal]))]))-same,
               'Grew more and more disgusted.'-clause(grow, past, pos, pron(3, sg, zero), sc(adj([adv(more_and_more, disgusted)])))-same,
               'Weed the garden.'-clause(weed, imperative, pos, pron(2, sg, _), np(garden, sg, def, []))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    forall(member(T2-Want2, [
               'She was gullible and in love.'-copula(past, pos, pron(3, sg, f), adj([gullible, in_love])),
               'The dog is big and small.'-copula(present, pos, np(dog, sg, def, []), adj([big, small])),
               'Open the door.'-clause(open, imperative, pos, pron(2, sg, _), np(door, sg, def, [])) ]),
           ( ( once(typology_read(english, T2, R2)) -> true ; R2 = none ),
             ( R2 = Want2 -> V2 = yes ; V2 = R2 ),
             atomic_list_concat(['English, the plain reading first: ', T2], Label3),
             check(Label3, V2, yes) )),
    ( typology_read(english, 'The factor is not nitrate but phosphate.', R4), R4 = copula(_, neg, _, _) -> V4 = R4 ; V4 = none ),
    check('a copula denied has no predicate of but', V4, none),
    %% since 1.203.0 `the meat and potatoes' is one phrase noun of WordNet's
    ( once(typology_read(english, 'Successful negotiation is the meat and potatoes of arbitration.', R5)) -> true ; R5 = none ),
    ( R5 = copula(present, pos, np(negotiation, sg, mass, [successful]), of(np(arbitration, sg, mass, []), np(meat_and_potatoes, sg, def, []))) -> V5 = yes ; V5 = R5 ),
    check('a noun phrase with no article after one with an article is no second predicate', V5, yes).

%% 1.158.0: a reciprocal, the copula's gerund, a command's gerund, a
%% question as a verb's object, `'s' before `been', `except for'.
fought_and_asked :-
    section('a reciprocal, the copula\'s gerund, a command\'s gerund, a question as an object, \'s been, except for'),
    forall(member(T-Want-Back, [
               'The tribesmen fought each other.'-clause(fight, past, pos, np(tribesman, pl, def, []), recip(each_other))-same,
               'They grappled with each other.'-clause(grapple, past, pos, pron(3, pl, _), none, [pp(with, recip(each_other))])-same,
               'Love one another.'-clause(love, imperative, pos, pron(2, sg, _), recip(one_another))-same,
               'He left without being angry.'-clause(leave, past, pos, pron(3, sg, m), none, [pp(without, ger(be, adj([angry]), []))])-same,
               'He denied being a teacher.'-clause(deny, past, pos, pron(3, sg, m), ger(be, np(teacher, sg, indef, []), []))-same,
               'Bone the turkey before roasting it.'-clause(bone, imperative, pos, pron(2, sg, _), np(turkey, sg, def, []), [pp(before, ger(roast, pron(3, sg, n), []))])-same,
               'He wondered who had made the booking.'-clause(wonder, past, pos, pron(3, sg, m), q(clause(make, pluperfect, pos, wh(who), np(booking, sg, def, []), [])))-same,
               'I wonder whether he came.'-clause(wonder, present, pos, pron(1, sg, _), q(clause(come, past, pos, pron(3, sg, m), none, [])))-same,
               'He\'s been dry for ten years.'-copula(perfect, pos, pron(3, sg, m), adj([ap(dry, pp(for, np(year, pl, ten, [])))]))-'He has been dry for ten years.',
               'Cars identical except for their license plates.'-phrase(np(car, pl, indef, [ap(identical, pp(except_for, of(pron(3, pl, _), np(plate, pl, def, [n(license)]))))]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He fought each other.', R2)) -> true ; R2 = none ),
    check('a reciprocal wants a plural subject', R2, none),
    ( once(typology_read(english, 'The two sofas face each other.', R3)) -> true ; R3 = none ),
    ( R3 = clause(face, present, pos, np(sofa, pl, def, [two]), recip(each_other)) -> V3 = yes ; V3 = R3 ),
    check('each other is no noun phrase of each and other', V3, yes),
    ( once(typology_read(english, 'I know if he came.', R4)) -> true ; R4 = none ),
    ( R4 = sub(if, _, _) -> V4 = yes ; V4 = R4 ),
    check('if after a verb of no question_only list stays the subordinator (since 1.159.0)', V4, yes).

%% 1.159.0: if after a verb that asks, a question word as the object, the
%% passive gerund, a noun phrase of measure before an adverb, sales, the
%% reciprocal's words.
asked_and_measured :-
    section('if after ask, a question word as the object, the passive gerund, a measure before away, sales'),
    forall(member(T-Want-Back, [
               'He asked if she came.'-clause(ask, past, pos, pron(3, sg, m), q(clause(come, past, pos, pron(3, sg, f), none, [])))-'He asked whether she came.',
               'I wonder what he saw.'-clause(wonder, present, pos, pron(1, sg, _), q(clause(see, past, pos, pron(3, sg, m), wh(what), [])))-same,
               'I wonder who he saw.'-clause(wonder, present, pos, pron(1, sg, _), q(clause(see, past, pos, pron(3, sg, m), wh(who), [])))-same,
               'He hates being left out.'-clause(hate, present, pos, pron(3, sg, m), ger(pass(leave_out), none, []))-same,
               'He hates being seen by the guard.'-clause(hate, present, pos, pron(3, sg, m), ger(pass(see), none, [pp(by, np(guard, sg, def, []))]))-same,
               'Suffered the ignominy of being sent to prison.'-clause(suffer, past, pos, pron(3, sg, zero), of(ger(pass(send), none, [pp(to, np(prison, sg, mass, []))]), np(ignominy, sg, def, [])))-same,
               'The explosion was heard a mile away.'-clause(hear, pass(past), pos, np(explosion, sg, def, []), none, [meas(away, np(mile, sg, indef, []))])-same,
               'He lives a mile away.'-clause(live, present, pos, pron(3, sg, m), none, [meas(away, np(mile, sg, indef, []))])-same,
               'Three nights later he collapsed.'-clause(collapse, past, pos, pron(3, sg, m), none, [meas(later, np(night, pl, three, []))])-'He collapsed three nights later.',
               'The senator proposed to abolish the sales tax.'-clause(propose, past, pos, np(senator, sg, def, []), inf(abolish, np(tax, sg, def, [n(sales)])))-same,
               'They grappled with one another.'-clause(grapple, past, pos, pron(3, pl, _), none, [pp(with, recip(one_another))])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He hates being seen.', R2)) -> true ; R2 = none ),
    check('being and a bare participle stays the copula and the adjective', R2, clause(hate, present, pos, pron(3, sg, m), ger(be, adj([seen]), []))),
    ( once(typology_read(english, 'He put a book away.', R3)) -> true ; R3 = none ),
    check('a noun of no measure before away stays the object', R3, clause(put, past, pos, pron(3, sg, m), np(book, sg, indef, []), [adv(away)])),
    ( once(typology_read(english, 'A human being.', R5)) -> true ; R5 = none ),
    check('being after an article stays a noun', R5, phrase(np(being, sg, indef, [human]))).

%% 1.160.0: a copula's question word as its predicate, a clause after `it
%% is ADJ', an adverb inside a copula of two words, a phrase adverb, an
%% adposition left after a passive, an interjection, a measure as a
%% copula's predicate, an absolute phrase, `much' alone, `since', sales.
known_and_inside :-
    section('who the knocker is, it is not known who, will never be, hardly ever, dealt with, oh, a million miles away, much, since, sales'),
    forall(member(T-Want-Back, [
               'I know who the knocker is.'-clause(know, present, pos, pron(1, sg, _), q(copula(present, pos, np(knocker, sg, def, []), wh(who))))-same,
               'It is not known who created this piece.'-copula(present, neg, pron(3, sg, n), adj([ap(known, q(clause(create, past, pos, wh(who), np(piece, sg, this, []), [])))]))-same,
               'It is clear that he came.'-copula(present, pos, pron(3, sg, n), adj([ap(clear, that(clause(come, past, pos, pron(3, sg, m), none, [])))]))-same,
               'She will never be late.'-copula(future, pos, pron(3, sg, f), adj([adv(never, late)]))-same,
               'He has always been a friend.'-copula(perfect, pos, pron(3, sg, m), adv(always, np(friend, sg, indef, [])))-same,
               'He hardly ever goes fishing.'-clause(go, present, pos, pron(3, sg, m), np(fishing, sg, mass, []), [adv(hardly_ever)])-'He goes fishing hardly ever.',
               'The problem was dealt with.'-clause(deal, pass(past), pos, np(problem, sg, def, []), none, [pp(with, strand)])-same,
               'Oh, that happened eons ago.'-intj(oh, clause(happen, past, pos, qp(that, thing), none, [meas(ago, np(eon, pl, indef, []))]))-same,
               'His mind was a million miles away.'-copula(past, pos, of(pron(3, sg, m), np(mind, sg, def, [])), meas(away, np(mile, pl, a_million, [])))-same,
               'Replied offhand, his mind a million miles away.'-dep(abs(copula(present, pos, of(pron(3, sg, m), np(mind, sg, def, [])), meas(away, np(mile, pl, a_million, [])))), clause(reply, past, pos, pron(3, sg, zero), none, [adv(offhand)]))-same,
               'Much is clear.'-copula(present, pos, qp(much, thing), adj([clear]))-same,
               'He has lived here since the war.'-clause(live, perfect, pos, pron(3, sg, m), none, [adv(here), pp(since, np(war, sg, def, []))])-same,
               'He made two sales.'-clause(make, past, pos, pron(3, sg, m), np(sale, pl, two, []))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'Impossibility should never be confused with improbability.', R2)) -> true ; R2 = none ),
    check('an adverb inside a passive stays the passive\'s', R2, clause(confuse, pass(modal(should)), pos, np(impossibility, sg, mass, []), none, [adv(never), pp(with, np(improbability, sg, mass, []))])),
    ( once(typology_read(english, 'He tried to wait until the end.', R3)) -> true ; R3 = none ),
    check('an adposition after an infinitive stays its adjunct', R3, clause(try, past, pos, pron(3, sg, m), inf(wait, none, [pp(until, np(end, sg, def, []))]))),
    ( once(typology_read(english, 'Ah, the boy sees the dog.', R4)) -> true ; R4 = none ),
    check('an interjection before a sentence that reads', R4, intj(ah, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, [])))),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R5)) -> true ; R5 = none ),
    check('Italian keeps its plain reading', R5, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.163.0: an adverb before or after a copula's noun phrase or
%% adposition phrase, a subordinate clause first with no comma, one alone
%% of a general subject, the same, neither ... nor and either ... or, an
%% adjective's clause and so ... that, a noun's clause, a clause as a
%% copula's predicate, an equative or a comparative alone.
that_and_same :-
    section('perhaps at stake, out there, when the tide came in, when lovers, the same, as ever, one and the same, neither nor, either or, glad that, so dirty that, an idea that, the truth is that, as unperceptive as, taller than'),
    forall(member(T-Want-Back, [
               'Perhaps a million dollars are at stake.'-copula(present, pos, np(dollar, pl, a_million, []), adv(perhaps, pp(at, np(stake, sg, mass, []))))-'A million dollars are perhaps at stake.',
               'When the tide came in I was a maroon out there.'-sub(when, copula(past, pos, pron(1, sg, _), adv(out_there, np(maroon, sg, indef, []))), clause(come_in, past, pos, np(tide, sg, def, []), none))-'I was out there a maroon when the tide came in.',
               'When lovers prove untrue.'-sub(when, none, clause(prove, present, pos, np(lover, pl, indef, []), sc(adj([untrue]))))-same,
               'His attitude is the same.'-copula(present, pos, of(pron(3, sg, m), np(attitude, sg, def, [])), adj([same]))-same,
               'His attitude is the same as ever.'-copula(present, pos, of(pron(3, sg, m), np(attitude, sg, def, [])), adj([adv(as_ever, same)]))-'His attitude is as ever the same.',
               'His attitude is always the same.'-copula(present, pos, of(pron(3, sg, m), np(attitude, sg, def, [])), adj([adv(always, same)]))-same,
               'The themes of his stories are one and the same.'-copula(present, pos, of(of(pron(3, sg, m), np(story, pl, def, [])), np(theme, pl, def, [])), adj([one_and_the_same]))-'His stories\' themes are one and the same.',
               'The dog is neither big nor black.'-copula(present, pos, np(dog, sg, def, []), adj([nor([big, black])]))-same,
               'The dog is either big or black.'-copula(present, pos, np(dog, sg, def, []), adj([either([big, black])]))-same,
               'He sang either loudly or softly.'-clause(sing, past, pos, pron(3, sg, m), none, [adv(either([loudly, softly]))])-same,
               'Glad that they succeeded.'-phrase(adj([ap(glad, that(clause(succeed, past, pos, pron(3, pl, _), none, [])))]))-same,
               'She was afraid that he left.'-copula(past, pos, pron(3, sg, f), adj([ap(afraid, that(clause(leave, past, pos, pron(3, sg, m), none, [])))]))-same,
               'So dirty that it smells.'-phrase(adj([ap(adv(so, dirty), that(clause(smell, present, pos, pron(3, sg, n), none, [])))]))-same,
               'He has an idea that we don\'t like him.'-clause(have, present, pos, pron(3, sg, m), np_pp(np(idea, sg, indef, []), that(clause(like, present, neg, pron(1, pl, _), pron(3, sg, m), []))))-'He has an idea that we do not like him.',
               'The truth is that she left.'-copula(present, pos, np(truth, sg, def, []), that(clause(leave, past, pos, pron(3, sg, f), none, [])))-same,
               'The saving grace for both developments is that they are creating jobs.'-copula(present, pos, np_pp(np(grace, sg, def, [saving]), pp(for, np(development, pl, both, []))), that(clause(create, prog(present), pos, pron(3, pl, _), np(job, pl, indef, []), [])))-same,
               'As unperceptive as a boulder.'-phrase(adj([ap(adv(as, unperceptive), pp(as, np(boulder, sg, indef, [])))]))-same,
               'Taller than his brother.'-phrase(adj([ap(adv(more, tall), pp(than, of(pron(3, sg, m), np(brother, sg, def, []))))]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He feels that you are in the wrong.', R2)) -> true ; R2 = none ),
    ( R2 = clause(feel, present, pos, pron(3, sg, m), that(copula(present, pos, pron(2, _, _), pp(in, np(wrong, sg, def, []))))) -> V2 = yes ; V2 = R2 ),
    check('a linking verb\'s clause is its object, no complement', V2, yes),
    ( once(typology_read(english, 'The amount was paid in full.', R3)) -> true ; R3 = none ),
    check('a phrase adverb after a copula is the template\'s', R3, clause(pay, pass(past), pos, np(amount, sg, def, []), none, [adv(in_full)])),
    ( once(typology_read(english, 'The dog is that big.', R4)) -> true ; R4 = none ),
    ( R4 = copula(_, _, _, that(_)) -> V4 = R4 ; V4 = no ),
    check('that before an adjective is no clause', V4, no),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R5)) -> true ; R5 = none ),
    check('Italian keeps its plain reading', R5, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.165.0: an adverb as a copula's predicate, an adverb made of an
%% adjective, a quantifier pronoun as a possessor, a quantifier pronoun's
%% short form, a front adverb before the future, an adverb before a clause
%% object.
here_and_made :-
    section('is here, was out, is down, off to a good start, hollowly, neurobiologically, someone\'s, nobody\'s, everything\'s, then you\'ll be, hoped secretly, stated further'),
    forall(member(T-Want-Back, [
               'The book is here.'-copula(present, pos, np(book, sg, def, []), adj([here]))-same,
               'He was out.'-copula(past, pos, pron(3, sg, m), adj([out]))-same,
               'The stock market is down.'-copula(present, pos, np(market, sg, def, [stock]), adj([down]))-same,
               'It was off to a good start.'-copula(past, pos, pron(3, sg, n), adj([ap(off, pp(to, np(start, sg, indef, [good])))]))-same,
               'The ballroom echoed hollowly.'-clause(echo, past, pos, np(ballroom, sg, def, []), none, [adv(hollowly)])-same,
               'Explain the phenomenon neurobiologically.'-clause(explain, imperative, pos, pron(2, sg, _), np(phenomenon, sg, def, []), [adv(neurobiologically)])-same,
               'This memo was circulated interdepartmentally.'-clause(circulate, pass(past), pos, np(memo, sg, this, []), none, [adv(interdepartmentally)])-same,
               'Excuse someone\'s behavior.'-clause(excuse, imperative, pos, pron(2, sg, _), of(qp(some, person), np(behavior, sg, def, [])))-same,
               'Nobody\'s fault.'-phrase(of(qp(no, person), np(fault, sg, def, [])))-same,
               'Everything\'s fine.'-copula(present, pos, qp(every, thing), adj([fine]))-'Everything is fine.',
               'Then you\'ll be rich.'-copula(future, pos, pron(2, sg, _), adj([adv(then, rich)]))-'You will then be rich.',
               'He hoped secretly she would change her mind.'-clause(hope, past, pos, pron(3, sg, m), that(clause(change, conditional, pos, pron(3, sg, f), of(pron(3, sg, f), np(mind, sg, def, [])), [])), [adv(secretly)])-'He secretly hoped that she would change her mind.',
               'Stated further that he would not cooperate with them.'-clause(state, past, pos, pron(3, sg, zero), that(clause(cooperate, conditional, neg, pron(3, sg, m), none, [pp(with, pron(3, pl, _))])), [adv(further)])-'Further stated that he would not cooperate with them.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    findall(W2, ( member(W2, [hollowly, decoratively, happily, jocularly, quickly, monthly, apply]), typology_made_adverb(english, W2) ), Ws2),
    check('an adverb made of an adjective is a word no row has', Ws2, [hollowly, jocularly]),
    findall(W3, ( member(W3, [here, there, out, away, home, quickly]), typology_place_adjective(english, W3) ), Ws3),
    check('an adverb that may be a copula\'s predicate is no adjective of the lexicon', Ws3, [here, there, out]),
    ( once(typology_read(english, 'The dog is quickly.', R4)) -> true ; R4 = none ),
    check('an adverb of no list is no predicate', R4, none),
    ( typology_made_adverb(spanish, 'rápidamente') -> A5 = yes ; A5 = no ),
    check('a language with no ending row makes no adverb', A5, no),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R6)) -> true ; R6 = none ),
    check('Italian keeps its plain reading', R6, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.172.0: a particle verb of a command verb no row has, a phrasal row's
%% other object, `one' after an adjective, a floating `all' after a
%% pronoun, `all' before a singular object, an indefinite noun phrase
%% joined by `or', a quantifier pronoun with an adposition phrase.
particles_and_ones :-
    section('crank up, souped up, rolled out, punched out, a new one, they all left, all feeling, an accident or fortuity, everyone in the office'),
    forall(member(T-Want-Back, [
               'Crank up the engine.'-clause(crank_up, imperative, pos, pron(2, sg, _), np(engine, sg, def, []))-same,
               'He souped up the old cars.'-clause(soup_up, past, pos, pron(3, sg, m), np(car, pl, def, [old]))-same,
               'The carpet rolled out.'-clause(roll_out, past, pos, np(carpet, sg, def, []), none)-same,
               'The machine punched out metal circles.'-clause(punch_out, past, pos, np(machine, sg, def, []), np(circle, pl, indef, [metal]))-same,
               'Trade in an old car for a new one.'-clause(trade_in, imperative, pos, pron(2, sg, _), np(car, sg, indef, [old]), [pp(for, np(one, sg, indef, [new]))])-same,
               'He is the best one.'-copula(present, pos, pron(3, sg, m), np(one, sg, def, [best]))-same,
               'They all left.'-clause(leave, past, pos, part(all, pron(3, pl, _)), none)-'All of them left.',
               'It is all nonsense.'-copula(present, pos, part(all, pron(3, sg, n)), adj([nonsense]))-'All of it is nonsense.',
               'We will all be dead.'-copula(future, pos, part(all, pron(1, pl, _)), adj([dead]))-'All of us will be dead.',
               'He lost all feeling in his arm.'-clause(lose, past, pos, pron(3, sg, m), np(feeling, sg, all, []), [pp(in, of(pron(3, sg, m), np(arm, sg, def, [])))])-same,
               'It was due to an accident or fortuity.'-copula(past, pos, pron(3, sg, n), adj([ap(due, pp(to, or([np(accident, sg, indef, []), np(fortuity, sg, indef, [])])))]))-'It was due to an accident or a fortuity.',
               'Everyone in the office laughed.'-clause(laugh, past, pos, np_pp(qp(every, person), pp(in, np(office, sg, def, []))), none)-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( typology:ty_noun_list(english, pro_form, Ps) -> true ; Ps = none ),
    check('the words that stand for a noun said before them', Ps, [one]),
    %% the chances come after the readings that were there
    ( once(typology_read(english, 'The big ship wharfed in the evening.', R1)) -> true ; R1 = none ),
    check('a verb\'s form of the command list before an adposition phrase', R1,
          clause(wharf, past, pos, np(ship, sg, def, [big]), none, [pp(in, np(evening, sg, def, []))])),
    ( once(typology_read(english, 'Knocked out by doped wine.', R2)) -> true ; R2 = none ),
    check('a participle adjective before a phrasal row\'s other object', R2,
          phrase(adj([ap(knocked_out, pp(by, np(wine, sg, mass, [doped])))]))),
    %% since 1.197.0 it reads, `all too' grading the adjective of the
    %% infinitive (ty_adjective_inf/2), and still no floating all
    ( once(typology_read(english, 'She is all too ready to accept the job.', R3)) -> true ; R3 = none ),
    check('no floating all of a singular person', R3,
          copula(present, pos, pron(3, sg, f), adj([ap(adv(all_too, ready), inf(accept, np(job, sg, def, [])))]))).

%% 1.173.0: a person's or an animal's bare noun after `of', the kind it
%% names; not as a clause's subject.
of_kinds :-
    section('a breed of dog, a man of character, the nature of man; not boy sees the dog; not all organisms, not everyone'),
    forall(member(T-Want, [
               'A breed of dog.'-phrase(of(np(dog, sg, mass, []), np(breed, sg, indef, []))),
               'He is a man of character.'-copula(present, pos, pron(3, sg, m), of(np(character, sg, mass, []), np(man, sg, indef, []))),
               'The nature of man.'-phrase(of(np(man, sg, mass, []), np(nature, sg, def, []))),
               'Boy sees the dog.'-none,
               'Not all organisms are utilizers of oxygen.'-copula(present, pos, not(np(organism, pl, all, [])), of(np(oxygen, sg, mass, []), np(utilizer, pl, indef, []))),
               'Not everyone agrees.'-clause(agree, present, pos, not(qp(every, person)), none),
               'Not every dog barks.'-clause(bark, present, pos, not(np(dog, sg, every, [])), none) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Want == none -> Back = none ; Back = T ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back) )).

%% 1.174.0: a conjunction first (lead/2), a pronoun as the first of two
%% objects where no row names the verb, a time phrase of `every' that is no
%% second object and no complement, a gerund after it in the time's chance.
leads_and_times :-
    section('But there is no choice; And the dog barked; she e-mailed me the good news; riddle me a riddle; read the book every night; held a meeting every week'),
    forall(member(T-Want, [
               'But there is no choice.'-lead(but, exist(present, pos, np(choice, sg, no, []))),
               'And the dog barked.'-lead(and, clause(bark, past, pos, np(dog, sg, def, []), none)),
               'She e-mailed me the good news.'-clause('e-mail', past, pos, pron(3, sg, f), io(pron(1, sg, _), np(news, sg, def, [good]))),
               'Riddle me a riddle.'-clause(riddle, imperative, pos, pron(2, sg, _), io(pron(1, sg, _), np(riddle, sg, indef, []))),
               'He read the book every night.'-clause(read, past, pos, pron(3, sg, m), np(book, sg, def, []), [time(np(night, sg, every, []))]),
               'They held a meeting every week.'-clause(hold, past, pos, pron(3, pl, _), np(meeting, sg, indef, []), [time(np(week, sg, every, []))]),
               'He read a chapter every night before falling asleep.'-clause(read, past, pos, pron(3, sg, m), np(chapter, sg, indef, []), [time(np(night, sg, every, [])), pp(before, ger(fall, none, [adv(asleep)]))]),
               'He gave the customer a demonstration.'-clause(give, past, pos, pron(3, sg, m), io(np(customer, sg, def, []), np(demonstration, sg, indef, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    %% the two-objects chance: a verb's word before an object pronoun, never
    %% one that is a possessive's word too
    ( typology:ty_ioc_chance(english, [drop, me, a, line], Vs1) -> true ; Vs1 = none ),
    check('the two-objects chance before me', Vs1, [drop]),
    ( typology:ty_ioc_chance(english, [her, love, of, music, remains, her, one, saving, grace], Vs2) -> true ; Vs2 = none ),
    check('no two-objects chance before her', Vs2, none).

%% 1.181.0: a noun's and an adjective's word after a noun before a noun,
%% the last modifier; never after an -ing word, a participle, an adverb's
%% word, or before another modifier.
test_score :-
    section('the achievement test score; a village school teacher'),
    forall(member(T-Want, [
               'The achievement test score was high.'-copula(past, pos, np(score, sg, def, [n(achievement), test]), adj([high])),
               'The actual attained achievement test score.'-phrase(np(score, sg, def, [actual, attained, n(achievement), test])),
               'He lived out his life as a village school teacher.'-clause(live_out, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(life, sg, def, [])), [pp(as, np(teacher, sg, indef, [n(village), school]))]),
               'They achieved his debarment from holding public office.'-clause(achieve, past, pos, pron(3, pl, _), of(pron(3, sg, m), np(debarment, sg, def, [])), [pp(from, ger(hold, np(office, sg, mass, [public]), []))]),
               'They call life insurance life assurance in England.'-clause(call, present, pos, pron(3, pl, _), oc(np(life, sg, mass, []), np(assurance, sg, mass, [insurance, n(life)])), [pp(in, name('England'))]),
               'He had leftovers for dinner last night.'-clause(have, past, pos, pron(3, sg, m), np(leftover, pl, indef, []), [pp(for, np(dinner, sg, mass, [])), time(np(night, sg, mass, [last]))]),
               'A bus stop sign.'-phrase(np(sign, sg, indef, [n(bus), n(stop)])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_write(english, phrase(np(score, sg, def, [n(launching), test])), W1)) -> true ; W1 = none ),
    check('no such word after an -ing noun', W1, none).

%% 1.179.0: a possessive pronoun alone, `these' and `those' alone,
%% `half', `'s' before a participle as `has', a kept object after a verb
%% of two objects, a noun's infinitive as a kept object, a verb whose base
%% is another's past, `devilled', `medicine' no person's, `his' before a
%% noun phrase.
mine_and_has :-
    section('the book is mine; these are good; half an hour; he\'s gotten; they were given orders; found an answer'),
    forall(member(T-Want-Back, [
               'The book is mine.'-copula(present, pos, np(book, sg, def, []), of(pron(1, sg, _), np(one, _, def, [])))-same,
               'Mine is red.'-copula(present, pos, of(pron(1, sg, _), np(one, sg, def, [])), adj([red]))-same,
               'My opinion differs from yours.'-clause(differ, present, pos, of(pron(1, sg, _), np(opinion, sg, def, [])), none, [pp(from, of(pron(2, _, _), np(one, _, def, [])))])-same,
               'The book is his.'-copula(present, pos, np(book, sg, def, []), of(pron(3, sg, m), np(one, _, def, [])))-same,
               'His professed intentions.'-phrase(of(pron(3, sg, m), np(intention, pl, def, [professed])))-same,
               'These are good.'-copula(present, pos, qp(these, thing), adj([good]))-same,
               'Half an hour.'-phrase(half(np(hour, sg, indef, [])))-same,
               'He\'s always gotten a long leash.'-clause(get, perfect, pos, pron(3, sg, m), np(leash, sg, indef, [long]), [adv(always)])-'He has always gotten a long leash.',
               'It\'s done.'-copula(present, pos, pron(3, sg, n), adj([done]))-'It is done.',
               'They were given orders.'-clause(give, pass(past), pos, pron(3, pl, _), np(order, pl, indef, []))-same,
               'The dog that was given food sleeps.'-clause(sleep, present, pos, rel(np(dog, sg, def, []), clause(give, pass(past), pos, gap, np(food, sg, mass, []))), none)-same,
               'The plane was given clearance to land.'-clause(give, pass(past), pos, np(plane, sg, def, []), np_pp(np(clearance, sg, mass, []), inf(land, none)))-same,
               'Found an answer straightaway.'-clause(find, past, pos, pron(3, sg, zero), np(answer, sg, indef, []), [adv(straightaway)])-same,
               'Devilled eggs.'-phrase(np(egg, pl, indef, [devilled]))-same,
               'Deviled eggs.'-phrase(np(egg, pl, indef, [devilled]))-'Devilled eggs.',
               'He likes medicine.'-clause(like, present, pos, pron(3, sg, m), np(medicine, sg, mass, []))-same,
               'A truck carries coal from a coal mine.'-clause(carry, present, pos, np(truck, sg, indef, []), np(coal, sg, mass, []), [pp(from, np(mine, sg, indef, [n(coal)]))])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% the participle before a noun stays an adjective where a noun stands
    %% before the noun; a command of `found' is never read
    ( once(typology_read(english, 'Lay the books on the table.', R1)) -> true ; R1 = none ),
    ( R1 = clause(lay, imperative, pos, pron(2, sg, _), np(book, pl, def, []), [pp(on, np(table, sg, def, []))]) -> V1 = yes ; V1 = R1 ),
    check('a command of lay stays a command', V1, yes),
    ( typology:ty_verb_of(english, past_first, found) -> R2 = yes ; R2 = no ),
    check('found is a past first', R2, yes),
    findall(W3-P3, typology:'$ty_pabs'(W3, english, P3), Ps0), msort(Ps0, Ps),
    check('the possessive pronouns alone', Ps, [hers-[[3, sg, f]], his-[[3, sg, m]], mine-[[1, sg]], ours-[[1, pl]], theirs-[[3, pl]], yours-[[2], [polite]]]).

%% 1.178.0: a passive that keeps an object, nouns WordNet's filter kept
%% out (a noun whose plural is a lemma), a verb's form with its l doubled,
%% place words as a copula's predicate, `just' before a noun phrase; the
%% marks skipped for a role no row names.
given_and_travelled :-
    section('was given a book; her sunglasses; travelled; must be somewhere; just a scratch'),
    forall(member(T-Want-Back, [
               'He was given a book.'-clause(give, pass(past), pos, pron(3, sg, m), np(book, sg, indef, []))-same,
               'He was given a month to pay the bill.'-clause(give, pass(past), pos, pron(3, sg, m), np(month, sg, indef, []), [inf(pay, np(bill, sg, def, []))])-same,
               'He was given credit for his work.'-clause(give, pass(past), pos, pron(3, sg, m), np(credit, sg, mass, []), [pp(for, of(pron(3, sg, m), np(work, sg, def, [])))])-same,
               'Her sunglasses reflected his image.'-clause(reflect, past, pos, of(pron(3, sg, f), np(sunglass, pl, def, [])), of(pron(3, sg, m), np(image, sg, def, [])))-same,
               'The sunglasses are dark.'-copula(present, pos, np(sunglass, pl, def, []), adj([dark]))-same,
               'He travelled.'-clause(travel, past, pos, pron(3, sg, m), none)-'He traveled.',
               'She must be somewhere.'-copula(modal(must), pos, pron(3, sg, f), adj([somewhere]))-same,
               'Just a scratch.'-phrase(only(np(scratch, sg, indef, [])))-'Only a scratch.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% the passive keeps no object of a verb of one object, nor where no
    %% participle of two objects is ahead
    ( once(typology_read(english, 'The book was given to him.', R1)) -> true ; R1 = none ),
    check('a passive of the thing stays the copula', R1, copula(past, pos, np(book, sg, def, []), adj([ap(given, pp(to, pron(3, sg, m)))]))),
    ( typology:ty_pass_kept_slot(english, clause(_, _, _, _, _, _), [shown, tonight]) -> R2 = yes ; R2 = no ),
    check('no kept object before an adverb', R2, no),
    %% the roles of no mark row
    typology_load(spanish), typology_load(persian),
    findall(L-Rl, ( member(L, [english, spanish, persian]), typology:'$ty_munmarked'(L, Rl) ), Us0), msort(Us0, Us),
    check('the roles no mark row names', Us, [english-o, english-s, persian-s, spanish-s]).

%% 1.177.0: a question word and an infinitive as a verb's object (and the
%% writer's second try with the adverb after the subject), a time after an
%% existence's noun phrase (and before the existence), an adjunct between
%% two commas, a length of time, an adverb first beside another; the
%% marks searched only where a row names one.
what_to_do_and_waits :-
    section('knew what to do; never told her to go; there was a dog last year; the case, then, is closed; waited an hour; then he still came'),
    forall(member(T-Want-Back, [
               'He knew what to do.'-clause(know, past, pos, pron(3, sg, m), q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what), [])))-same,
               'He knew where to go.'-clause(know, past, pos, pron(3, sg, m), q(clause(go, infinitive, pos, pron(3, sg, zero), none, [wh(where)])))-same,
               'He never knew what to do.'-clause(know, past, pos, pron(3, sg, m), q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what), [])), [adv(never)])-same,
               'He never told her to go.'-clause(tell, past, pos, pron(3, sg, m), clause(go, infinitive, pos, pron(3, sg, f), none), [adv(never)])-same,
               'There was a dog last year.'-exist(past, pos, np_pp(np(dog, sg, indef, []), time(np(year, sg, mass, [last]))))-same,
               'Last year there was a serious budgetary deficit.'-exist(past, pos, np_pp(np(deficit, sg, indef, [serious, budgetary]), time(np(year, sg, mass, [last]))))-'There was a serious budgetary deficit last year.',
               'The case, then, is closed.'-clause(close, pass(present), pos, np(case, sg, def, []), none, [adv(then)])-'The case is closed then.',
               'He believed, naively, that she would leave.'-clause(believe, past, pos, pron(3, sg, m), that(clause(leave, conditional, pos, pron(3, sg, f), none, [])), [adv(naively)])-'He naively believed that she would leave.',
               'He waited an hour.'-clause(wait, past, pos, pron(3, sg, m), none, [time(np(hour, sg, indef, []))])-same,
               'Wait a moment.'-clause(wait, imperative, pos, pron(2, sg, _), none, [time(np(moment, sg, indef, []))])-same,
               'Then he still came.'-clause(come, past, pos, pron(3, sg, m), none, [adv(still), adv(then)])-'He still came then.',
               'Indeed, the rain may still come.'-clause(come, modal(may), pos, np(rain, sg, def, []), none, [adv(still), adv(indeed)])-'The rain may still come indeed.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% a verb that takes an object keeps it; a list is no adjunct between
    %% commas
    ( once(typology_read(english, 'He took a moment.', R1)) -> true ; R1 = none ),
    check('an object of time stays an object', R1, clause(take, past, pos, pron(3, sg, m), np(moment, sg, indef, []))),
    ( typology:ty_paren_chance(english, [onions, 'leeks,', 'garlic,', chives, are, plants], M2) -> true ; M2 = none ),
    check('nouns between commas are no adjunct', M2, none),
    %% the marks: only Spanish's and Persian's objects are searched
    typology_load(spanish), typology_load(persian),
    findall(L-R-Pl, typology:'$ty_marked'(L, R, Pl), Ms0), msort(Ms0, Ms),
    check('the roles and places a mark row names', Ms, [persian-o-after, spanish-o-before]).

%% 1.176.0: an infinitive of `do' with no object, a quantifier pronoun
%% with an adposition phrase or an infinitive where a phrase stands, `too
%% much' at the end, an adjunct before an existence.
nothing_and_there :-
    section('nothing to do; there was nothing to read; something in the room; teach too much; in the living room there was'),
    forall(member(T-Want-Back, [
               'He has nothing to do.'-clause(have, present, pos, pron(3, sg, m), qp(no, thing), [inf(do, none)])-same,
               'It is the thing to do.'-copula(present, pos, pron(3, sg, n), np_pp(np(thing, sg, def, []), inf(do, none)))-same,
               'There was nothing to read.'-exist(past, pos, np_pp(qp(no, thing), inf(read, none, [])))-same,
               'There was something in the room.'-exist(past, pos, np_pp(qp(some, thing), pp(in, np(room, sg, def, []))))-same,
               'Something to do.'-phrase(np_pp(qp(some, thing), inf(do, none)))-same,
               'The professors teach too much.'-clause(teach, present, pos, np(professor, pl, def, []), none, [adv(too_much)])-same,
               'In the living room there was a tank of colorful fish.'-exist(past, pos, np_pp(of(np(fish, sg, mass, [colorful]), np(tank, sg, indef, [])), pp(in, np(room, sg, def, [living]))))-'There was a tank of colorful fish in the living room.',
               'Then there was a break in her voice.'-exist(past, pos, adv(then, np_pp(np(break, sg, indef, []), pp(in, of(pron(3, sg, f), np(voice, sg, def, []))))))-'There was then a break in her voice.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% `too' first is a phrase word only at the end; `do' with no object
    %% takes no adverb
    ( once(typology_read(english, 'He had a drop too much to drink.', R1)) -> true ; R1 = none ),
    check('too much before more words is no phrase word', R1, none),
    ( once(typology_read(english, 'They have the power to do good.', R2)) -> true ; R2 = none ),
    check('do with no object and an adverb is refused', R2, none).

%% 1.175.0: the article before a comparative or a superlative, a copula
%% after an adposition phrase, a second plural, `no' with a comma, `to
%% school' with a time phrase, `may' with an adverb after it.
the_and_among :-
    section('the smartest; the largest in the world; among his gifts is; persons; No, you are wrong; to school every morning; may still come'),
    forall(member(T-Want-Back, [
               'She is the smartest.'-copula(present, pos, pron(3, sg, f), adj([the(adv(most, smart))]))-same,
               'She is smartest.'-copula(present, pos, pron(3, sg, f), adj([adv(most, smart)]))-same,
               'He is the most honest.'-copula(present, pos, pron(3, sg, m), adj([the(adv(most, honest))]))-same,
               'The Eurasian landmass is the largest in the world.'-copula(present, pos, np(landmass, sg, def, [eurasian]), adj([ap(the(adv(most, large)), pp(in, np(world, sg, def, [])))]))-same,
               'Among his gifts is his capacity for true altruism.'-copula(present, pos, np_pp(of(pron(3, sg, m), np(capacity, sg, def, [])), pp(for, np(altruism, sg, mass, [true]))), pp(among, of(pron(3, sg, m), np(gift, pl, def, []))))-'His capacity for true altruism is among his gifts.',
               'Among her many admirable qualities are generosity and graciousness.'-copula(present, pos, and([np(generosity, sg, mass, []), np(graciousness, sg, mass, [])]), pp(among, of(pron(3, sg, f), np(quality, pl, def, [many, admirable]))))-'Generosity and graciousness are among her many admirable qualities.',
               'Stateless persons.'-phrase(np(person, pl, indef, [stateless]))-'Stateless people.',
               'No, you are wrong.'-intj(no, copula(present, pos, pron(2, sg, _), adj([wrong])))-same,
               'He walked to school every morning.'-clause(walk, past, pos, pron(3, sg, m), none, [pp(to, np(school, sg, mass, [])), time(np(morning, sg, every, []))])-same,
               'He went to bed every night.'-clause(go, past, pos, pron(3, sg, m), none, [pp(to, np(bed, sg, mass, [])), time(np(night, sg, every, []))])-same,
               'The rain may still come.'-clause(come, modal(may), pos, np(rain, sg, def, []), none, [adv(still)])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% `no' without a comma is the determiner still
    ( once(typology_read(english, 'No dog barks.', R1)) -> true ; R1 = none ),
    check('no without a comma is a determiner', R1, clause(bark, present, pos, np(dog, sg, no, []), none)),
    %% a word of May the month keeps its capital
    ( typology_write(english, clause(come, past, pos, pron(3, sg, m), none, [pp(in, np(may, sg, def, []))]), W2) -> true ; W2 = none ),
    check('May the month keeps its capital', W2, 'He came in May.').

%% 1.170.0: `, though' at the end, a participle's phrase first with no
%% comma, for + a noun phrase + an infinitive, those + a participle, a name
%% before a noun, an adposition with no object at a relative clause's end,
%% butter as a bare noun.
though_and_names :-
    section('unpleasant, though; even firing at close range he missed; for us to leave; those qualified by; a TV series; could think of; avoid butter'),
    forall(member(T-Want-Back, [
               'It might be unpleasant, though.'-copula(modal(might), pos, pron(3, sg, n), adj([adv(though, unpleasant)]))-'It might be unpleasant though.',
               'Even firing at close range he missed.'-dep(ger(fire, none, [adv(even), pp(at, np(range, sg, mass, [close]))]), clause(miss, past, pos, pron(3, sg, m), none))-'Firing even at close range, he missed.',
               'The obliging waiter was in no hurry for us to leave.'-copula(past, pos, np(waiter, sg, def, [obliging]), pp(in, np_pp(np(hurry, sg, no, []), pp(for, clause(leave, infinitive, pos, pron(1, pl, _), none)))))-same,
               'It was time for her to go onstage.'-copula(past, pos, pron(3, sg, n), adj([ap(time, pp(for, clause(go, infinitive, pos, pron(3, sg, f), sc(adj([onstage])))))]))-same,
               'The pope must speak ex cathedra for an encyclical to be infallible.'-clause(speak, modal(must), pos, np(pope, sg, def, []), np(cathedra, sg, mass, [ex]), [pp(for, clause(be, infinitive, pos, np(encyclical, sg, indef, []), adj([infallible])))])-same,
               'Unrestricted verbs are usually stronger than those qualified by adverbs.'-copula(present, pos, np(verb, pl, indef, [unrestricted]), adj([ap(adv(usually, adv(more, strong)), pp(than, rel(qp(those, person), copula(present, pos, gap, adj([ap(qualified, pp(by, np(adverb, pl, indef, [])))])))))]))-same,
               'A glossy TV series.'-phrase(np(series, sg, indef, [glossy, n('TV')]))-same,
               'Extend the TV antenna.'-clause(extend, imperative, pos, pron(2, sg, _), np(antenna, sg, def, [n('TV')]))-same,
               'They explored every avenue they could think of.'-clause(explore, past, pos, pron(3, pl, _), rel(np(avenue, sg, every, []), clause(think, modal(could), pos, pron(3, pl, _), none, [pp(of, gap)])))-'They explored every avenue that they could think of.',
               'She can drink skimmed milk but should avoid butter.'-but([clause(drink, modal(can), pos, pron(3, sg, f), np(milk, sg, mass, [skimmed])), clause(avoid, modal(should), pos, same, np(butter, sg, mass, []))])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( typology:ty_adjective_list(english, infinitive_subject, Ps) -> true ; Ps = none ),
    check('the words before an infinitive\'s own subject', Ps, [for]),
    ( typology:ty_adjective_list(english, after_grade, Gs) -> true ; Gs = none ),
    check('the words that grade an adjective after it', Gs, [enough, though]),
    %% an infinitive with no object has no noun phrase for its subject
    ( once(typology_read(english, 'An insatiable demand for old buildings to restore.', R1)) -> true ; R1 = none ),
    check('for + a noun phrase + an infinitive with no object is no clause', R1,
          phrase(np_pp(np(demand, sg, indef, [insatiable]), pp(for, np_pp(np(building, pl, indef, [old]), inf(restore, none)))))),
    %% a capital word that is a word of the language is that word
    ( once(typology_read(english, 'The Missouri river.', R2)) -> true ; R2 = none ),
    check('a capital word of a noun before a noun is the noun', R2, phrase(np(river, sg, def, [n(missouri)]))),
    ( once(typology_read(english, 'He was rich enough.', R3)) -> true ; R3 = none ),
    check('enough after its adjective still', R3, copula(past, pos, pron(3, sg, m), adj([adv(enough, rich)]))).

%% 1.168.0: less ... than, more N than, a comparative adverb and than, more
%% than after there, an infinitive or a gerund denied, a front adverb before
%% a denied copula, a noun of a quantity, gerunds joined.
no_and_capitals :-
    section('no heavier than, no less skillful, an extensive Roman settlement, an airing, an inhibiting discipline, a unique dining experience'),
    forall(member(T-Want-Back, [
               'He was no heavier than a child.'-copula(past, pos, pron(3, sg, m), adj([ap(adv(no, adv(more, heavy)), pp(than, np(child, sg, indef, [])))]))-same,
               'He was no taller.'-copula(past, pos, pron(3, sg, m), adj([adv(no, adv(more, tall))]))-same,
               'A lesser-known but no less skillful composer.'-phrase(np(composer, sg, indef, [but(['lesser-known', adv(no, adv(less, skillful))])]))-same,
               %% a capital word after an adjective's word, and in small
               %% letters before a name with an adjective
               'A stiff-necked old Boston brahmin.'-phrase(np(brahmin, sg, indef, ['stiff-necked', old, n(boston)]))-'A stiff-necked old boston brahmin.',
               'An extensive Roman settlement in northwest England.'-phrase(np_pp(np(settlement, sg, indef, [extensive, roman]), pp(in, adjs([northwest], name('England')))))-'An extensive roman settlement in northwest England.',
               %% `an' before a chance's noun, and a chance's noun before a
               %% noun written
               'He took the dogs for an airing.'-clause(take, past, pos, pron(3, sg, m), np(dog, pl, def, []), [pp(for, np(airing, sg, indef, []))])-same,
               'An inhibiting discipline.'-phrase(np(discipline, sg, indef, [n(inhibiting)]))-same,
               'A unique dining experience.'-phrase(np(experience, sg, indef, [unique, n(dining)]))-same,
               'None of the boys left.'-clause(leave, past, pos, part(none, np(boy, pl, def, [])), none)-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% `no' before a word that is no comparative stays the article
    ( once(typology_read(english, 'There is no good reason.', R1)) -> true ; R1 = none ),
    check('no before a plain adjective is the article', R1, exist(present, pos, np(reason, sg, no, [good]))),
    findall(R2, typology_read(english, 'Mary is no tall.', R2), Rs2),
    ( member(copula(_, _, _, adj([adv(no, _)])), Rs2) -> V2 = graded ; V2 = none ),
    check('no grades a comparative alone (`no tall'' is the article and a noun)', V2, none).

than_and_denials :-
    section('less important than, more money than, came earlier than, there are more than, tried not to, for not going, often not, a handful of responses were, cheating and stealing'),
    forall(member(T-Want-Back, [
               'Her education was less important than his education.'-copula(past, pos, of(pron(3, sg, f), np(education, sg, def, [])), adj([ap(adv(less, important), pp(than, of(pron(3, sg, m), np(education, sg, def, []))))]))-same,
               'He has more money than his brother.'-clause(have, present, pos, pron(3, sg, m), np_pp(np(money, sg, more, []), pp(than, of(pron(3, sg, m), np(brother, sg, def, [])))))-same,
               'They gave him more money than he deserved.'-clause(give, past, pos, pron(3, pl, _), io(pron(3, sg, m), np_pp(np(money, sg, more, []), pp(than, cl(clause(deserve, past, pos, pron(3, sg, m), none, []))))))-same,
               'He came earlier than we expected.'-clause(come, past, pos, pron(3, sg, m), none, [adv(earlier), pp(than, cl(clause(expect, past, pos, pron(1, pl, _), none, [])))])-same,
               'He ran faster than his brother.'-clause(run, past, pos, pron(3, sg, m), none, [adv(faster), pp(than, of(pron(3, sg, m), np(brother, sg, def, [])))])-same,
               %% `more' before `than' stays the object's
               'They offer more than one hundred channels.'-clause(offer, present, pos, pron(3, pl, _), more_than(np(channel, pl, one_hundred, [])))-same,
               'There are more than ten lawyers.'-exist(present, pos, more_than(np(lawyer, pl, ten, [])))-same,
               'He tried not to laugh.'-clause(try, past, pos, pron(3, sg, m), inf(laugh, none, [neg]))-same,
               'A convenient excuse for not going.'-phrase(np_pp(np(excuse, sg, indef, [convenient]), pp(for, ger(go, none, [neg]))))-same,
               'It is inconvenient not to have a telephone in the kitchen.'-copula(present, pos, pron(3, sg, n), adj([ap(inconvenient, inf(have, np(telephone, sg, indef, []), [neg, pp(in, np(kitchen, sg, def, []))]))]))-same,
               'Often drugs are not dissociable.'-copula(present, pos, np(drug, pl, indef, []), adj([adv(often, adv(not, dissociable))]))-'Drugs are often not dissociable.',
               %% written with `was' through 1.169.0
               'Only a handful of responses were received.'-copula(past, pos, only(of(np(response, pl, indef, []), np(handful, sg, indef, []))), adj([received]))-same,
               'Found himself saddled with more responsibility than power.'-clause(find, past, pos, pron(3, sg, zero), oc(refl(pron(3, sg, m)), adj([saddled])), [pp(with, np_pp(np(responsibility, sg, more, []), pp(than, np(power, sg, mass, []))))])-same,
               'She was accused of cheating and stealing.'-clause(accuse, pass(past), pos, pron(3, sg, f), none, [pp(of, and([ger(cheat, none, []), ger(steal, none, [])]))])-same,
               %% a gerund is joined to gerunds alone, inside an adposition phrase
               'Enjoying exterritorial privileges and rights.'-phrase(ger(enjoy, and([np(privilege, pl, indef, [exterritorial]), np(right, pl, indef, [])]), []))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He tried to laugh.', R1)) -> true ; R1 = none ),
    check('an infinitive not denied keeps its two arguments', R1, clause(try, past, pos, pron(3, sg, m), inf(laugh, none))),
    ( once(typology_read(english, 'The law itself was unclear.', R2)) -> true ; R2 = none ),
    check('an emphatic reflexive after a noun phrase with its article', R2, copula(past, pos, emph(np(law, sg, def, []), pron(3, sg, n)), adj([unclear]))),
    ( once(typology_read(english, 'He came earlier.', R3)) -> true ; R3 = none ),
    check('a comparative adverb with no than', R3, clause(come, past, pos, pron(3, sg, m), none, [adv(earlier)])).

%% 1.167.0: a place's or a time's adverb after a word of the predicate list,
%% a zillion, an adverb before a gerund, a command first, a joined
%% existence of its first item's number, a noun of no singular.
down_and_commands :-
    section('down today, up here, up there, a zillion people, for allegedly murdering, a command first, there was anger and fear, the clothes were'),
    forall(member(T-Want-Back, [
               'The stock market is down today.'-copula(present, pos, np(market, sg, def, [stock]), adj([adv(today, down)]))-same,
               'You shouldn\'t be up here.'-copula(modal(should), neg, pron(2, sg, _), adj([adv(here, up)]))-'You should not be up here.',
               'He is up there.'-copula(present, pos, pron(3, sg, m), adj([adv(there, up)]))-same,
               'The book is here now.'-copula(present, pos, np(book, sg, def, []), adj([adv(now, here)]))-same,
               'A zillion people were there.'-copula(past, pos, np(person, pl, a_zillion, []), adj([there]))-same,
               'He was on trial for allegedly murdering his wife.'-copula(past, pos, pron(3, sg, m), pp(on, np_pp(np(trial, sg, mass, []), pp(for, ger(murder, of(pron(3, sg, m), np(wife, sg, def, [])), [adv(allegedly)])))))-'He was on trial for murdering his wife allegedly.',
               'Graft the cherry tree branch onto the plum tree.'-clause(graft, imperative, pos, pron(2, sg, _), np(branch, sg, def, [cherry, n(tree)]), [pp(onto, np(tree, sg, def, [n(plum)]))])-same,
               'There was anger and fear.'-exist(past, pos, and([np(anger, sg, mass, []), np(fear, sg, mass, [])]))-same,
               'There is a cat and a dog.'-exist(present, pos, and([np(cat, sg, indef, []), np(dog, sg, indef, [])]))-same,
               'There were a cat and a dog.'-exist(past, pos, and([np(cat, sg, indef, []), np(dog, sg, indef, [])]))-'There was a cat and a dog.',
               'The clothes were dry.'-copula(past, pos, np(clothes, pl, def, []), adj([dry]))-same,
               'He washed the clothes.'-clause(wash, past, pos, pron(3, sg, m), np(clothes, sg, def, []))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    %% only a word of the predicate list takes its adverb after it
    ( once(typology_read(english, 'He is happy now.', R1)) -> true ; R1 = none ),
    ( R1 \== none, typology_write(english, R1, W1) -> true ; W1 = none ),
    check('an adjective keeps its adverb before it', W1, 'He is now happy.'),
    %% the command first: a first word that is a noun's too
    statistics(inferences, I0),
    ( once(typology_read(english, 'Graft the cherry tree branch onto the plum tree.', _)) -> true ; true ),
    statistics(inferences, I1), I2 is I1 - I0,
    ( I2 < 4000000 -> V2 = yes ; V2 = I2 ),
    check('a command whose verb is a noun too reads within 4 000 000 inferences', V2, yes),
    ( once(typology_read(english, 'Quickly solving problems is fun.', R3)) -> true ; R3 = none ),
    ( R3 = copula(present, pos, ger(solve, np(problem, pl, indef, []), [adv(quickly)]), adj([fun])) -> V3 = yes ; V3 = R3 ),
    check('an adverb before a gerund subject', V3, yes).

%% 1.166.0: an adverb of a verb written inside its words, a superlative of
%% one word, an adverb before a past verb with no subject, a last adverb
%% after a comma, a name as a copula's predicate and as a complement, have
%% and a participle, the days of the week.
never_and_names :-
    section('never refused, have never coexisted, could never refuse, the deepest values, the rarest stones, highly influenced, took the joke well, further stated, sat down again, restively, is John, called him John, have left, every Sunday, Black Friday'),
    forall(member(T-Want-Back, [
               'He never refused a dare.'-clause(refuse, past, pos, pron(3, sg, m), np(dare, sg, indef, []), [adv(never)])-same,
               'They have never coexisted.'-clause(coexist, perfect, pos, pron(3, pl, _), none, [adv(never)])-same,
               'He could never refuse a dare.'-clause(refuse, modal(could), pos, pron(3, sg, m), np(dare, sg, indef, []), [adv(never)])-same,
               'The boy has just left the room.'-clause(leave, perfect, pos, np(boy, sg, def, []), np(room, sg, def, []), [adv(just)])-same,
               'She will probably come tomorrow.'-clause(come, future, pos, pron(3, sg, f), none, [adv(probably), adv(tomorrow)])-same,
               'The deepest values fell.'-clause(fall, past, pos, np(value, pl, def, [adv(most, deep)]), none)-same,
               'The rarest stones fell.'-clause(fall, past, pos, np(stone, pl, def, [adv(most, rare)]), none)-same,
               'The happiest man smiled.'-clause(smile, past, pos, np(man, sg, def, [adv(most, happy)]), none)-same,
               %% the IR does not say where the adverb stood: with no subject it
               %% is written after the verb, as `Took the joke well.' wants
               'Highly influenced by his teacher.'-clause(influence, past, pos, pron(3, sg, zero), none, [adv(highly), pp(by, of(pron(3, sg, m), np(teacher, sg, def, [])))])-'Influenced highly by his teacher.',
               'Linearly polarized radiation.'-phrase(np(radiation, sg, mass, [adv(linearly, polarized)]))-same,
               'Took the joke well.'-clause(take, past, pos, pron(3, sg, zero), np(joke, sg, def, []), [adv(well)])-same,
               'Glanced away.'-clause(glance, past, pos, pron(3, sg, zero), none, [adv(away)])-same,
               'Further stated that he would not cooperate with them.'-clause(state, past, pos, pron(3, sg, zero), that(clause(cooperate, conditional, neg, pron(3, sg, m), none, [pp(with, pron(3, pl, _))])), [adv(further)])-same,
               'He sat down again, restively.'-clause(sit_down, past, pos, pron(3, sg, m), none, [adv(again), adv(restively)])-'He sat down again restively.',
               'His home is New Jersey.'-copula(present, pos, of(pron(3, sg, m), np(home, sg, def, [])), name('New Jersey'))-same,
               'They called him John.'-clause(call, past, pos, pron(3, pl, _), oc(pron(3, sg, m), name('John')))-same,
               'The dog was named Rex.'-clause(name, pass(past), pos, np(dog, sg, def, []), oc(name('Rex')))-same,
               'They have left.'-clause(leave, perfect, pos, pron(3, pl, _), none)-same,
               'He visited his mother every Sunday.'-clause(visit, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(mother, sg, def, [])), [time(np(sunday, sg, every, []))])-same,
               'The stock market crashed on Black Friday.'-clause(crash, past, pos, np(market, sg, def, [stock]), none, [pp(on, name('Black Friday'))])-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'The biggest dog barked.', R1)) -> true ; R1 = none ),
    check('an adjective of the lexicon\'s own word is read so first', R1, clause(bark, past, pos, np(dog, sg, def, [biggest]), none)),
    ( once(typology_read(english, 'John is better than Mary.', R2)) -> true ; R2 = none ),
    check('an irregular comparative is the first row\'s', R2, copula(present, pos, name('John'), adj([ap(better, pp(than, name('Mary')))]))),
    ( once(typology_read(english, 'Regularly gives short weight.', R3)) -> true ; R3 = none ),
    check('the chance of an adverb before a past verb keeps only such a clause', R3, clause(give, present, pos, pron(3, sg, zero), np(weight, sg, mass, [short]), [adv(regularly)])),
    ( once(typology_read(english, 'They have enough.', R5)) -> true ; R5 = none ),
    ( R5 = clause(have, present, pos, pron(3, pl, _), none, [adv(enough)]) -> V5 = yes ; V5 = R5 ),
    check('an adverb of have that is no participle', V5, yes),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R6)) -> true ; R6 = none ),
    check('Italian keeps its plain reading', R6, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.164.0: than with a clause, more than as a predicate, a noun's clause,
%% a gap in an infinitive, via and per, an exclamation of how, why and how
%% as question words, a quantifier pronoun's adjective, enough after an
%% adjective, from under.
how_and_enough :-
    section('taller than he is, faster than we expected, more than a game, the feeling that, a gap in an infinitive, via, how dull, how quickly, why, how, everything bad, something good, small enough, from under, a chance that'),
    forall(member(T-Want-Back, [
               'His boy is taller than he is.'-copula(present, pos, of(pron(3, sg, m), np(boy, sg, def, [])), adj([ap(adv(more, tall), pp(than, cl(echo(copula(present, pos, pron(3, sg, m), _)))))]))-same,
               'The car was faster than we expected.'-copula(past, pos, np(car, sg, def, []), adj([ap(adv(more, fast), pp(than, cl(clause(expect, past, pos, pron(1, pl, _), none, []))))]))-same,
               'Life is more than a game.'-copula(present, pos, np(life, sg, mass, []), more_than(np(game, sg, indef, [])))-same,
               'He has the feeling that she won.'-clause(have, present, pos, pron(3, sg, m), np_pp(np(feeling, sg, def, []), that(clause(win, past, pos, pron(3, sg, f), none, []))))-same,
               'The belief that he left.'-phrase(np_pp(np(belief, sg, def, []), that(clause(leave, past, pos, pron(3, sg, m), none, []))))-same,
               'The gizmo that you will want to use is new.'-copula(present, pos, rel(np(gizmo, sg, def, []), clause(want, future, pos, pron(2, sg, _), inf(use, gap))), adj([new]))-same,
               'They negotiated via a back channel.'-clause(negotiate, past, pos, pron(3, pl, _), none, [pp(via, np(channel, sg, indef, [back]))])-same,
               'How dull and dreary the world is.'-excl(copula(present, pos, np(world, sg, def, []), adj([dull, dreary])))-same,
               'How quickly the dog ran.'-excl(clause(run, past, pos, np(dog, sg, def, []), none, [adv(quickly)]))-same,
               'How happy she had been.'-excl(copula(pluperfect, pos, pron(3, sg, f), adj([happy])))-same,
               'He wondered why it happened.'-clause(wonder, past, pos, pron(3, sg, m), q(clause(happen, past, pos, pron(3, sg, n), none, [wh(why)])))-same,
               'I know how she won.'-clause(know, present, pos, pron(1, sg, _), q(clause(win, past, pos, pron(3, sg, f), none, [wh(how)])))-same,
               'Why did he leave?'-question(clause(leave, past, pos, pron(3, sg, m), none, [wh(why)]))-same,
               'Everything bad happened to him.'-clause(happen, past, pos, rel(qp(every, thing), copula(present, pos, gap, adj([bad]))), none, [pp(to, pron(3, sg, m))])-same,
               'Something good happened.'-clause(happen, past, pos, rel(qp(some, thing), copula(present, pos, gap, adj([good]))), none)-same,
               'The box is small enough to carry.'-copula(present, pos, np(box, sg, def, []), adj([ap(adv(enough, small), inf(carry, none))]))-same,
               'Alert enough.'-phrase(adj([adv(enough, alert)]))-same,
               'The cat came out from under the bed.'-clause(come_out, past, pos, np(cat, sg, def, []), none, [pp(from_under, np(bed, sg, def, []))])-same,
               'There\'s slight chance that it will work.'-exist(present, pos, np_pp(np(chance, sg, mass, [slight]), that(clause(work, future, pos, pron(3, sg, n), none, []))))-'There is slight chance that it will work.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'He said that she left quietly.', R2)) -> true ; R2 = none ),
    check('an adverb after a clause of that is the clause\'s', R2, clause(say, past, pos, pron(3, sg, m), that(clause(leave, past, pos, pron(3, sg, f), none, [adv(quietly)])))),
    ( once(typology_read(english, 'A big enough box.', R3)) -> true ; R3 = none ),
    check('enough before a noun is an adjective', R3, phrase(np(box, sg, indef, [big, enough]))),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R5)) -> true ; R5 = none ),
    check('Italian keeps its plain reading', R5, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.162.0: an adposition phrase before a copula's clause, a verb's form no
%% row has, `than' after a noun of a comparative adjective, a modal before
%% the perfect, an adjective after a linking verb, `may' small.
front_and_forms :-
    section('after the war he was, jotted, kayaked, etiolates, convoyed, a gentler disposition than, should have used, would have found, seemed new, looked sad, whenever'),
    forall(member(T-Want-Back, [
               'After the Civil War he was a free man.'-copula(past, pos, pron(3, sg, m), np_pp(np(man, sg, indef, [free]), pp(after, name('the Civil War'))))-'He was a free man after the Civil War.',
               'In the morning he was happy.'-copula(past, pos, pron(3, sg, m), adj([ap(happy, pp(in, np(morning, sg, def, [])))]))-'He was happy in the morning.',
               'He jotted a note in the margin.'-clause(jot, past, pos, pron(3, sg, m), np(note, sg, indef, []), [pp(in, np(margin, sg, def, []))])-same,
               'We kayaked down the river.'-clause(kayak, past, pos, pron(1, pl, _), none, [pp(down, np(river, sg, def, []))])-same,
               'Alcohol etiolates your skin.'-clause(etiolate, present, pos, np(alcohol, sg, mass, []), of(pron(2, _, _), np(skin, sg, def, [])))-same,
               'The ship was convoyed.'-clause(convoy, pass(past), pos, np(ship, sg, def, []), none)-same,
               'A hinny has a gentler disposition than a mule.'-clause(have, present, pos, np(hinny, sg, indef, []), np_pp(np(disposition, sg, indef, [adv(more, gentle)]), pp(than, np(mule, sg, indef, []))))-same,
               'The carpenter should have used his tape measure.'-clause(use, modal_perfect(should), pos, np(carpenter, sg, def, []), of(pron(3, sg, m), np(measure, sg, def, [n(tape)])))-same,
               'She would have found some excuse.'-clause(find, conditional_perfect, pos, pron(3, sg, f), np(excuse, sg, some, []))-same,
               'The movie must have been new.'-copula(modal_perfect(must), pos, np(movie, sg, def, []), adj([new]))-same,
               'The book may be lost.'-copula(modal(may), pos, np(book, sg, def, []), adj([lost]))-same,
               'The movie seemed new.'-clause(seem, past, pos, np(movie, sg, def, []), sc(adj([new])))-same,
               'The dog looked sad.'-clause(look, past, pos, np(dog, sg, def, []), sc(adj([sad])))-same,
               'Whenever he won we were exposed to his gasconade.'-sub(when, copula(past, pos, pron(1, pl, _), adj([ap(exposed, pp(to, of(pron(3, sg, m), np(gasconade, sg, def, []))))])), clause(win, past, pos, pron(3, sg, m), none))-'We were exposed to his gasconade when he won.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'Stuccoed ceilings.', R2)) -> true ; R2 = none ),
    %% since 1.200.0 a phrase, the participle of a verb only WordNet has
    ( R2 = phrase(np(ceiling, pl, indef, [stuccoed])) -> V2 = yes ; V2 = R2 ),
    check('a verb\'s form no row has makes no clause of no subject: a phrase', V2, yes),
    ( once(typology_read(english, 'In the circumstances it was expedient to express loyalty.', R3)) -> true ; R3 = none ),
    check('a front phrase read deeper than the clause\'s is none', R3, none),
    ( once(typology_read(english, 'She felt right at home.', R4)) -> true ; R4 = none ),
    check('an adjective\'s word before an adposition stays an adverb', R4, clause(feel, past, pos, pron(3, sg, f), none, [adv(right), pp(at, np(home, sg, mass, []))])),
    ( typology_write(english, clause(come, past, pos, pron(3, sg, m), none, [pp(in, np(may, sg, mass, []))]), W5) -> true ; W5 = none ),
    check('the month keeps its capital', W5, 'He came in May.'),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R6)) -> true ; R6 = none ),
    check('Italian keeps its plain reading', R6, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.161.0: an existential's adverb, two adverbs after a copula's
%% adjective, `much that', an adverb before a noun's adposition phrase, a
%% stranded adposition with adjuncts after it, a subordinate clause alone,
%% `now that', a number of two words, a present verb no row has.
now_and_alone :-
    section('there is now, right again now, much that, now in process, dealt with by, being dealt with, now that, because alone, two hundred, pedal'),
    forall(member(T-Want-Back, [
               'There is now a dog.'-exist(present, pos, adv(now, np(dog, sg, indef, [])))-same,
               'Things are right again now.'-copula(present, pos, np(thing, pl, indef, []), adj([adv(now, adv(again, right))]))-'Things are now again right.',
               'Much that was dark is now quite clear to me.'-copula(present, pos, rel(qp(much, thing), copula(past, pos, gap, adj([dark]))), adj([ap(adv(now, adv(quite, clear)), pp(to, pron(1, sg, _)))]))-same,
               'Events now in process.'-phrase(np_pp(np(event, pl, indef, []), adv(now, pp(in, np(process, sg, mass, [])))))-same,
               'The problem was dealt with by the board.'-clause(deal, pass(past), pos, np(problem, sg, def, []), none, [pp(with, strand), pp(by, np(board, sg, def, []))])-same,
               'Angry at being dealt with so unequally.'-phrase(adj([ap(angry, pp(at, ger(pass(deal), none, [pp(with, strand), adv(so), adv(unequally)])))]))-same,
               'Now that my children are self-supporting.'-sub(now_that, none, copula(present, pos, of(pron(1, sg, _), np(child, pl, def, [])), adj(['self-supporting'])))-same,
               'Because he came.'-sub(because, none, clause(come, past, pos, pron(3, sg, m), none))-same,
               'He left now that she came.'-sub(now_that, clause(leave, past, pos, pron(3, sg, m), none), clause(come, past, pos, pron(3, sg, f), none))-same,
               'Two hundred men came.'-clause(come, past, pos, np(man, pl, two_hundred, []), none)-same,
               'Boys who once pulled rickshaws now pedal pedicabs.'-clause(pedal, present, pos, rel(np(boy, pl, indef, []), clause(pull, past, pos, gap, np(rickshaw, pl, indef, []), [adv(once)])), np(pedicab, pl, indef, []), [adv(now)])-'Boys that pulled rickshaws once pedal pedicabs now.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'There is a dog now.', R2)) -> true ; R2 = none ),
    check('`now\' is no head of a noun before it', R2, none),
    ( once(typology_read(english, 'The unknown word turned up over and over again in the text.', R3)) -> true ; R3 = none ),
    check('an adverb before an adposition after no noun stays the clause\'s', R3, clause(turn_up, past, pos, np(word, sg, def, [unknown]), none, [adv(over_and_over_again), pp(in, np(text, sg, def, []))])),
    ( once(typology_read(italian, 'Il ragazzo vede il cane.', R4)) -> true ; R4 = none ),
    check('Italian keeps its plain reading', R4, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))).

%% 1.157.0: an adverb whose word is an adjective's before a copula's
%% adjectives, a word said twice around `and', a copula denied with
%% adjectives of `but', `to' before a verb's noun after `it', not X but Y
%% where a noun phrase stands, `at least' and `fewer and fewer'.
said_twice_and_denied :-
    section('first before a copula, more and more first, not big but small, to before a verb\'s noun, not X but Y in an object, at least, fewer and fewer'),
    forall(member(T-Want-Back, [
               'First she was suspicious, then she became confiding.'-and([copula(past, pos, pron(3, sg, f), adv(first, adj([suspicious]))), clause(become, past, pos, pron(3, sg, f), sc(adj([confiding])), [adv(then)])])-'She was first suspicious and she became confiding then.',
               'He is pretty good.'-copula(present, pos, pron(3, sg, m), adv(pretty, adj([good])))-same,
               'He grew more and more disgusted.'-clause(grow, past, pos, pron(3, sg, m), sc(adj([adv(more_and_more, disgusted)])))-same,
               'He works more and more.'-clause(work, present, pos, pron(3, sg, m), none, [adv(more_and_more)])-same,
               'It is a mistake to wait.'-copula(present, pos, pron(3, sg, n), np_pp(np(mistake, sg, indef, []), inf(wait, none)))-same,
               'Scientists found not one but three viruses.'-clause(find, past, pos, np(scientist, pl, indef, []), but([not(np(virus, sg, one, [])), np(virus, pl, three, [])]))-same,
               'He found not a cat but a dog.'-clause(find, past, pos, pron(3, sg, m), but([not(np(cat, sg, indef, [])), np(dog, sg, indef, [])]))-same,
               'A successful musical must have at least three good songs.'-clause(have, modal(must), pos, np(musical, sg, indef, [successful]), np(song, pl, at_least_three, [good]))-same,
               'Workers are finding fewer and fewer job opportunities.'-clause(find, prog(present), pos, np(worker, pl, indef, []), np(opportunity, pl, fewer_and_fewer, [n(job)]))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( typology_read(english, 'The dog is not big but small.', R2), R2 = copula(_, neg, _, adj([B2])), nonvar(B2), B2 = but(_) -> V2 = R2 ; V2 = none ),
    check('a copula denied takes no adjectives of but', V2, none),
    ( typology_read(english, 'He grew more and more disgusted.', R3), R3 = and(_) -> V3 = R3 ; V3 = none ),
    check('more and more is no two verbs of one subject', V3, none).

t_has_ger(T) :-
    compound(T),
    (   T = ger(_, _, _) -> true ; T =.. [_|As], member(A, As), t_has_ger(A) ), !.

%% 1.133.0: a capital word inside a sentence is read in small letters
%% where nothing else reads.
small_words :-
    section('a capital word inside a sentence in small letters, the third chance'),
    forall(member(T-Want, [
               'A Pyrrhic victory.'-phrase(np(victory, sg, indef, [pyrrhic])),
               'The Fabian society.'-phrase(np(society, sg, def, [fabian])),
               'The Julian calendar.'-phrase(np(calendar, sg, def, [julian])),
               'A Stoic achieves happiness.'-clause(achieve, present, pos, np(stoic, sg, indef, []), np(happiness, sg, mass, [])),
               'He met Frank.'-clause(meet, past, pos, pron(3, sg, m), name('Frank')),
               'The Moroccan guestworker slept.'-clause(sleep, past, pos, np(guestworker, sg, def, [moroccan]), none) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    ( once(typology_read(english, 'A COD parcel.', R2)) -> true ; R2 = none ),
    check('a word of capitals alone is no small word', R2, none),
    ( once(typology_read(english, 'The John sleeps.', R3)) -> true ; R3 = none ),
    check('a name after an article before a verb is none', R3, none),
    ( typology_write(english, phrase(np(victory, sg, indef, [pyrrhic])), W) -> true ; W = none ),
    check('written in small letters', W, 'A pyrrhic victory.').

%% 1.132.0: a copula with no subject, `of' first in an adposition phrase
%% alone and in a copula's predicate, an infinitive alone.
unsaid_copula :-
    section('a copula with no subject, of first, an infinitive alone'),
    forall(member(T-Want, [
               'Was quick to make friends.'-copula(past, pos, pron(3, sg, zero), adj([ap(quick, inf(make, np(friend, pl, indef, [])))])),
               'Was a big tipper.'-copula(past, pos, pron(3, sg, zero), np(tipper, sg, indef, [big])),
               'Of noble birth.'-phrase(pp(of, np(birth, sg, mass, [noble]))),
               'The ceremony was of short duration.'-copula(past, pos, np(ceremony, sg, def, []), pp(of, np(duration, sg, mass, [short]))),
               'To face a problem squarely.'-phrase(inf(face, np(problem, sg, indef, []), [adv(squarely)])),
               'He is proud of his son.'-copula(present, pos, pron(3, sg, m), adj([ap(proud, pp(of, of(pron(3, sg, m), np(son, sg, def, []))))])),
               'The book of the boy.'-phrase(of(np(boy, sg, def, []), np(book, sg, def, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    forall(member(IR-Want2, [ copula(past, pos, pron(3, sg, zero), adj([ap(quick, inf(make, np(friend, pl, indef, [])))]))-'Was quick to make friends.',
                              phrase(pp(of, np(birth, sg, mass, [noble])))-'Of noble birth.',
                              copula(past, pos, np(ceremony, sg, def, []), pp(of, np(duration, sg, mass, [short])))-'The ceremony was of short duration.',
                              phrase(inf(face, np(problem, sg, indef, []), [adv(squarely)]))-'To face a problem squarely.' ]),
           ( ( typology_write(english, IR, W) -> true ; W = none ),
             check('written', W, Want2) )).

%% 1.131.0: an adjective's word of the grading list grades an adjective
%% (`still', `only'), `most' grades one, and `only' stands before a noun
%% phrase.
grading_words :-
    section('adjectives that grade an adjective, most, only before a noun phrase'),
    forall(member(T-Want, [
               'The building is still unfinished.'-copula(present, pos, np(building, sg, def, []), adj([adv(still, unfinished)])),
               'Her beauty is only skin-deep.'-copula(present, pos, of(pron(3, sg, f), np(beauty, sg, def, [])), adj([adv(only, 'skin-deep')])),
               'A most persuasive speaker.'-phrase(np(speaker, sg, indef, [adv(most, persuasive)])),
               'Performed the most challenging task.'-clause(perform, past, pos, pron(3, sg, zero), np(task, sg, def, [adv(most, challenging)])),
               'He gave only a crumb.'-clause(give, past, pos, pron(3, sg, m), only(np(crumb, sg, indef, []))),
               'He saw only his mother.'-clause(see, past, pos, pron(3, sg, m), only(of(pron(3, sg, m), np(mother, sg, def, [])))),
               'Only the crude vital statistics.'-phrase(only(np(statistic, pl, def, [crude, vital]))),
               'The only child slept.'-clause(sleep, past, pos, np(child, sg, def, [only]), none) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    ( once(typology_read(english, 'He is red good.', R2)) -> true ; R2 = none ),
    check('an adjective of no grading list grades none', R2, none),
    forall(member(IR-Want2, [ copula(present, pos, np(building, sg, def, []), adj([adv(still, unfinished)]))-'The building is still unfinished.',
                              clause(give, past, pos, pron(3, sg, m), only(np(crumb, sg, indef, [])))-'He gave only a crumb.',
                              phrase(np(speaker, sg, indef, [adv(most, persuasive)]))-'A most persuasive speaker.' ]),
           ( ( typology_write(english, IR, W) -> true ; W = none ),
             check('written', W, Want2) )).

%% 1.130.0: up, down, out and off as an adverb or an adposition where the
%% verb has no phrasal row with them; all before a singular noun; a word
%% that is also another noun's plural read as the plural first.
particles :-
    section('particles as adverbs and adpositions, all before a singular noun, plurals first'),
    forall(member(T-Want, [
               'The music surged up.'-clause(surge, past, pos, np(music, sg, def, []), none, [adv(up)]),
               'The engine chugged down the street.'-clause(chug, past, pos, np(engine, sg, def, []), none, [pp(down, np(street, sg, def, []))]),
               'He banked the shot off the backboard.'-clause(bank, past, pos, pron(3, sg, m), np(shot, sg, def, []), [pp(off, np(backboard, sg, def, []))]),
               'He gave up.'-clause(give_up, past, pos, pron(3, sg, m), none),
               'All due respect.'-phrase(np(respect, sg, all, [due])),
               'All hands on deck.'-phrase(np_pp(np(hand, pl, all, []), pp(on, np(deck, sg, mass, [])))),
               'The means of production.'-phrase(of(np(production, sg, mass, []), np(means, sg, def, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    %% `He painted all day in the garden.' reads since 1.140.0, `all day' a
    %% time's adjunct (commands_and_times), never the object; `The reviews
    %% were all positive.' since 1.145.0, a floating `all' read as before
    %% its subject (parts_and_equals), never np(positive, sg, all, []).
    %% `Found himself loaded down with responsibilities.' reads since
    %% 1.152.0, loaded_down a phrase word (plurals_and_phrases). `The stock
    %% market is down today.' reads since 1.167.0, `today' grading `down'
    %% (down_and_commands).
    forall(member(IR-Want2, [ clause(surge, past, pos, np(music, sg, def, []), none, [adv(up)])-'The music surged up.',
                              phrase(np(respect, sg, all, [due]))-'All due respect.',
                              phrase(np_pp(np(hand, pl, all, []), pp(on, np(deck, sg, mass, []))))-'All hands on deck.' ]),
           ( ( typology_write(english, IR, W) -> true ; W = none ),
             check('written', W, Want2) )).

dash_words :-
    section('a dash, unknown hyphenated words, more groups, of after a verb'),
    forall(member(T-Want, [
               'That intangible thing--the soul.'-dash(phrase(np(thing, sg, that, [intangible])), phrase(np(soul, sg, def, []))),
               'A well-wired house.'-phrase(np(house, sg, indef, ['well-wired'])),
               'A fortune-teller.'-phrase(np('fortune-teller', sg, indef, [])),
               'An Atlanta-based company.'-phrase(np(company, sg, indef, ['atlanta-based'])),
               'A five-speed gearbox.'-phrase(np(gearbox, sg, indef, [n('five-speed')])),
               'The zakat is earmarked for the poor and disabled.'-clause(earmark, pass(present), pos, np(zakat, sg, def, []), none, [pp(for, group(and([poor, disabled])))]),
               'The living knew themselves.'-clause(know, past, pos, group(living), refl(pron(3, pl, _))),
               'They helped the poor.'-clause(help, past, pos, pron(3, pl, _), group(poor)),
               'The boy himself saw the dog.'-clause(see, past, pos, emph(np(boy, sg, def, []), pron(3, sg, m)), np(dog, sg, def, [])),
               'The letter consisted of three short lines.'-clause(consist, past, pos, np(letter, sg, def, []), none, [pp(of, np(line, pl, three, [short]))]),
               'Their neighbors spoke well of them.'-clause(speak, past, pos, of(pron(3, pl, _), np(neighbor, pl, def, [])), none, [adv(well), pp(of, pron(3, pl, _))]),
               'They accused the paper of biased coverage.'-clause(accuse, past, pos, pron(3, pl, _), np(paper, sg, def, []), [pp(of, np(coverage, sg, mass, [biased]))]),
               'He can hear the snap of a twig.'-clause(hear, modal(can), pos, pron(3, sg, m), of(np(twig, sg, indef, []), np(snap, sg, def, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    ( typology_read(english, 'The dog slept of the house.', clause(sleep, _, _, _, _, [pp(of, _)])) -> V2 = read ; V2 = none ),
    check('of after a verb of no list', V2, none),
    forall(member(IR-Want2, [ dash(phrase(np(thing, sg, that, [intangible])), phrase(np(soul, sg, def, [])))-'That intangible thing--the soul.',
                              phrase(np(pen, sg, indef, ['broad-nibbed']))-'A broad-nibbed pen.',
                              clause(know, past, pos, group(and([poor, disabled])), refl(pron(3, pl, _)))-'The poor and disabled knew themselves.' ]),
           ( ( typology_write(english, IR, W) -> true ; W = none ),
             check('written', W, Want2) )).

hyphen_words :-
    section('hyphenated words'),
    forall(member(T-Want, [
               'A low-level job.'-phrase(np(job, sg, indef, ['low-level'])),
               'He is self-conscious.'-copula(present, pos, pron(3, sg, m), adj(['self-conscious'])),
               'Substitute regular milk with fat-free milk.'-clause(substitute, imperative, pos, pron(2, sg, _), np(milk, sg, mass, [regular]), [pp(with, np(milk, sg, mass, ['fat-free']))]) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    ( typology_write(english, phrase(np(child, pl, indef, ['empty-bellied'])), W) -> true ; W = none ),
    check('a hyphenated adjective written', W, 'Empty-bellied children.').

%% 1.127.0: `oneself', an emphatic reflexive (emph(NP, Pronoun)), `of'
%% before a pronoun, a number after a definite determiner, an adjective as
%% a group (group(A)).
numbers_and_groups :-
    section('numbers after the article, groups, more reflexives'),
    forall(member(T-Want, [
               'Exert oneself.'-clause(exert, imperative, pos, pron(2, sg, _), refl(pron(3, sg, one))),
               'The law itself was unclear.'-copula(past, pos, emph(np(law, sg, def, []), pron(3, sg, n)), adj([unclear])),
               'She lost control of herself.'-clause(lose, past, pos, pron(3, sg, f), np_pp(np(control, sg, mass, []), pp(of, refl(pron(3, sg, f))))),
               'She lost control of the car.'-clause(lose, past, pos, pron(3, sg, f), of(np(car, sg, def, []), np(control, sg, mass, []))),
               'The two lovers killed themselves.'-clause(kill, past, pos, np(lover, pl, def, [two]), refl(pron(3, pl, _))),
               'His two sons sleep.'-clause(sleep, present, pos, of(pron(3, sg, m), np(son, pl, def, [two])), none),
               'These three books are red.'-copula(present, pos, np(book, pl, this, [three]), adj([red])),
               'The poor knew themselves.'-clause(know, past, pos, group(poor), refl(pron(3, pl, _))),
               'The poor man sleeps.'-clause(sleep, present, pos, np(man, sg, def, [poor]), none) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes) )),
    forall(member(IR-Want2, [ phrase(np(boy, pl, def, [two]))-'The two boys.',
                              clause(know, past, pos, group(poor), refl(pron(3, pl, _)))-'The poor knew themselves.',
                              clause(make, present, pos, emph(np(president, sg, def, []), pron(3, sg, m)), np(decision, pl, def, []))-'The president himself makes the decisions.' ]),
           ( ( typology_write(english, IR, W) -> true ; W = none ),
             check('written', W, Want2) )).

%% 1.126.0: a reflexive pronoun, refl(Pronoun), where an object or an
%% adposition's object stands, agreeing with its clause's subject.
reflexives :-
    section('reflexive pronouns'),
    forall(member(T-Want, [
               'She expressed herself pithily.'-clause(express, past, pos, pron(3, sg, f), refl(pron(3, sg, f)), [adv(pithily)]),
               'The boy threw himself into his work.'-clause(throw, past, pos, np(boy, sg, def, []), refl(pron(3, sg, m)), [pp(into, of(pron(3, sg, m), np(work, sg, def, [])))]),
               'The act is good in itself.'-copula(present, pos, np(act, sg, def, []), adj([ap(good, pp(in, refl(pron(3, sg, n))))])),
               'He sees herself.'-none,
               'The boys threw himself into the work.'-none,
               'Himself sees the dog.'-none ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( once(typology_read(english, 'Found themselves on the wrong road.', R2)) -> true ; R2 = none ),
    ( R2 = clause(find, past, pos, pron(3, sg, zero), refl(pron(3, pl, _)), [pp(on, np(road, sg, def, [wrong]))]) -> V2 = yes ; V2 = R2 ),
    check('a reflexive of a subject no words say is no command', V2, yes),
    ( typology_write(english, clause(see, present, pos, pron(1, pl, _), refl(pron(1, pl, _))), W3) -> true ; W3 = none ),
    check('a reflexive written', W3, 'We see ourselves.').

%% 1.125.0: such before an indefinite noun phrase, such(NP), and the
%% adposition such_as.
such_words :-
    section('such and such as'),
    forall(member(T-Want, [
               'He is such a baby.'-copula(present, pos, pron(3, sg, m), such(np(baby, sg, indef, []))),
               'Graduates well equipped to handle such problems.'-clause(equip, past, pos, np(graduate, pl, indef, []), none, [adv(well), inf(handle, such(np(problem, pl, indef, [])))]),
               'A professional field such as law.'-phrase(np_pp(np(field, sg, indef, [professional]), pp(such_as, np(law, sg, mass, [])))),
               'Such the dog sleeps.'-none ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, clause(see, present, pos, np(dog, sg, def, []), such(np(cat, sg, indef, [big]))), W2) -> true ; W2 = none ),
    check('such written', W2, 'The dog sees such a big cat.'),
    typology_check(english, M3),
    findall(B3, ( member(B3, M3), B3 = bad(ty_predeterminer(_, _, _)) ), Bs3),
    check('the English predeterminer rows are good ones', Bs3, []).

%% 1.124.0: every adjective WordNet's index names too, and words of any
%% length (lexicon/build.pl's word filter stops at twelve letters).
long_words :-
    section('every adjective, and words of any length'),
    forall(member(T-Want, [
               'Uncompromising honesty.'-phrase(np(honesty, sg, mass, [uncompromising])),
               'It grew geometrically.'-clause(grow, past, pos, pron(3, sg, n), none, [adv(geometrically)]),
               'A mammoth multinational corporation.'-phrase(np(corporation, sg, indef, [mammoth, multinational])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    forall(member(C-W-Want2, [adjective-unsympathetic-yes, adverb-unfortunately-yes, noun-professionalization-yes]),
           ( ( typology_meaning(english, C, W) -> R2 = yes ; R2 = no ),
             atomic_list_concat(['a ', C, ' ', W], Label2),
             check(Label2, R2, Want2) )).

%% 1.123.0: every noun, verb and adverb WordNet's index names is an English
%% word where no other file and no vocabulary has the word (lexicon/every_*.txt),
%% never a name the data files write only with a capital (socrates), and
%% every verb with an intransitive frame may take no object.
every_words :-
    section('every word WordNet knows'),
    forall(member(T-Want, [
               'The cancer had metastasized.'-clause(metastasize, pluperfect, pos, np(cancer, sg, def, []), none),
               'He used the knife as a spreader.'-clause(use, past, pos, pron(3, sg, m), np(knife, sg, def, []), [pp(as, np(spreader, sg, indef, []))]),
               'The vagaries of the weather.'-phrase(of(np(weather, sg, def, []), np(vagary, pl, def, []))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    forall(member(C-W-Want2, [noun-soapiness-yes, verb-metastasize-yes, noun-see-no, adverb-small-no, verb-mouse-no, noun-socrates-no]),
           ( ( typology_meaning(english, C, W) -> R2 = yes ; R2 = no ),
             atomic_list_concat(['a ', C, ' ', W], Label2),
             check(Label2, R2, Want2) )).

%% 1.122.0: a linking verb's complement, sc(Predicate), a copula's
%% predicate said of the subject, read where no plain object reads.
linking_verbs :-
    section('a linking verb and its complement'),
    forall(member(T-Want, [
               'The situation became ugly.'-clause(become, past, pos, np(situation, sg, def, []), sc(adj([ugly]))),
               'He remained faithful to his wife.'-clause(remain, past, pos, pron(3, sg, m), sc(adj([faithful])), [pp(to, of(pron(3, sg, m), np(wife, sg, def, [])))]),
               'The leaves turned red.'-clause(turn, past, pos, np(leaf, pl, def, []), sc(adj([red]))),
               'He turned the page.'-clause(turn, past, pos, pron(3, sg, m), np(page, sg, def, [])) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, clause(seem, present, pos, np(dog, sg, def, []), sc(adj([old]))), W2) -> true ; W2 = none ),
    check('a linking verb written', W2, 'The dog seems old.'),
    findall(R3, ( typology_read(english, 'The dog sleeps old.', R3), sub_term_sc(R3) ), Rs3),
    check('no complement after a verb no linking list names', Rs3, []).

sub_term_sc(X) :- compound(X), ( X = sc(_) -> true ; X =.. [_|As], member(A, As), sub_term_sc(A) ), !.

%% 1.120.0: the comparative, adv(more, A), one word where A is short, and
%% `than' the adposition of a comparative's phrase alone.
comparatives :-
    section('the comparative'),
    forall(member(A-W, [tall-taller, happy-happier, large-larger, big-bigger, good-better, gentle-gentler, hot-hotter, cool-cooler, approachable-none]),
           ( ( ty_cmp_word(english, more, A, W1) -> true ; W1 = none ),
             atomic_list_concat(['the comparative of ', A], Label0),
             check(Label0, W1, W) )),
    forall(member(T-Want, [
               'John is taller than Mary.'-copula(present, pos, name('John'), adj([ap(adv(more, tall), pp(than, name('Mary')))])),
               'The water is colder.'-copula(present, pos, np(water, sg, def, []), adj([adv(more, cold)])),
               'A more clement judge reduced the sentence.'-clause(reduce, past, pos, np(judge, sg, indef, [adv(more, clement)]), np(sentence, sg, def, [])),
               'After full moon comes the waning moon.'-none,
               'Life is more than the pursuance of fame.'-copula(present, pos, np(life, sg, mass, []), more_than(of(np(fame, sg, mass, []), np(pursuance, sg, def, [])))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, copula(present, pos, np(tale, pl, def, []), adj([ap(adv(more, approachable), pp(than, np(novel, pl, def, [])))])), W2) -> true ; W2 = none ),
    check('a long adjective with more', W2, 'The tales are more approachable than the novels.'),
    findall(R3, typology_read(english, 'Mary is more tall than John.', R3), Rs3),
    check('no more before a short adjective', Rs3, []),
    typology_check(english, M4),
    findall(B4, ( member(B4, M4), B4 = bad(ty_comparative(_, _, _, _)) ), Bs4),
    check('the English comparative row is a good one', Bs4, []).

%% 1.119.0: a possessed head with its own possessive pronoun where the
%% possessed keeps its article (`of'), of(Possessor, of(Pronoun, NP)).
possessed_heads :-
    section('a possessed head with its own possessive pronoun'),
    forall(member(T-Want, [
               'His love of music.'-phrase(of(np(music, sg, mass, []), of(pron(3, sg, m), np(love, sg, def, [])))),
               'His evasion of his creditors.'-phrase(of(of(pron(3, sg, m), np(creditor, pl, def, [])), of(pron(3, sg, m), np(evasion, sg, def, [])))),
               'The evasion of his creditors.'-phrase(of(of(pron(3, sg, m), np(creditor, pl, def, [])), np(evasion, sg, def, []))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, clause(describe, past, pos, pron(3, sg, m), of(np(music, sg, mass, []), of(pron(3, sg, m), np(love, sg, def, [])))), W1) -> true ; W1 = none ),
    check('written', W1, 'He described his love of music.'),
    findall(R2, ( typology_read(english, 'She denied being an egghead.', R2), R2 = clause(_, _, _, _, io(_, _)) ), Rs2),
    check('no bare noun is a first object (1.119.0)', Rs2, []).

%% 1.118.0: all before a definite noun phrase, all(NP), wherever a noun
%% phrase stands; before a bare noun the determiner all.
predeterminers :-
    section('all before a definite noun phrase'),
    forall(member(T-Want, [
               'He made all the obligatory apologies.'-clause(make, past, pos, pron(3, sg, m), all(np(apology, pl, def, [obligatory]))),
               'All the dogs bark.'-clause(bark, present, pos, all(np(dog, pl, def, [])), none),
               'She took all his criticism in stride.'-clause(take, past, pos, pron(3, sg, f), all(of(pron(3, sg, m), np(criticism, sg, def, []))), [pp(in, np(stride, sg, mass, []))]),
               'All dogs bark.'-clause(bark, present, pos, np(dog, pl, all, []), none) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, R, Want) )),
    ( typology_write(english, clause(see, past, pos, pron(3, sg, m), all(np(dog, pl, def, []))), W1) -> true ; W1 = none ),
    check('written', W1, 'He saw all the dogs.'),
    findall(R2, typology_read(english, 'He saw all a dog.', R2), Rs2),
    check('no all before an indefinite noun phrase', Rs2, []),
    typology_check(english, M3),
    findall(B3, ( member(B3, M3), B3 = bad(ty_predeterminer(_, _, _)) ), Bs3),
    check('the English row is a good one', Bs3, []).

%% 1.117.0: a verb with two objects, io(Indirect, Direct), after a verb of
%% the two_objects list; the second no bare noun after a noun, no `a' with
%% a unit, and the first no noun with a relative clause.
two_objects :-
    section('a verb with two objects'),
    forall(member(T-Want, [
               'He gave the customer a demonstration.'-clause(give, past, pos, pron(3, sg, m), io(np(customer, sg, def, []), np(demonstration, sg, indef, []))),
               'She gave him a level look.'-clause(give, past, pos, pron(3, sg, f), io(pron(3, sg, m), np(look, sg, indef, [level]))),
               'He gave the book to Mary.'-clause(give, past, pos, pron(3, sg, m), np(book, sg, def, []), [pp(to, name('Mary'))]),
               'He got an estimate from the car repair shop.'-clause(get, past, pos, pron(3, sg, m), np(estimate, sg, indef, []), [pp(from, np(shop, sg, def, [car, n(repair)]))]),
               'The holiday gave us the opportunity to visit Washington.'-clause(give, past, pos, np(holiday, sg, def, []), io(pron(1, pl, _), np_pp(np(opportunity, sg, def, []), inf(visit, name('Washington'))))) ]),
           ( ( typology_read(english, T, R) -> true ; R = none ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             ( R = Want -> R1 = Want ; R1 = R ),
             check(Label, R1, Want) )),
    forall(member(T2, ['He saw the man a dog.', 'He seldom got three square meals a day.', 'The professor wrote the text that he assigned students to buy.']),
           ( findall(R2, typology_read(english, T2, R2), Rs2),
             ( member(R3, Rs2), R3 =.. [clause, _, _, _, _, O3|_], nonvar(O3), O3 = io(_, _) -> V2 = R3 ; V2 = none ),
             atomic_list_concat(['no two objects: ', T2], Label2),
             check(Label2, V2, none) )),
    ( typology_write(english, clause(give, present, pos, name('John'), io(name('Mary'), np(book, sg, def, []))), W1) -> true ; W1 = none ),
    check('written, the one the thing goes to first', W1, 'John gives Mary the book.').

%% 1.115.0: `one's', the possessive of the person no words name.
ones :-
    section('one\'s'),
    ( typology_read(english, 'Catch one\'s breath.', clause(catch, imperative, pos, _, O1)) -> true ; O1 = none ),
    check('read', O1, of(pron(3, sg, zero), np(breath, sg, def, []))),
    ( typology_write(english, phrase(of(pron(3, sg, zero), np(language, sg, def, [native]))), W2) -> true ; W2 = none ),
    check('written', W2, 'One\'s native language.').

%% 1.114.0: `as' before a noun phrase (an adposition) and before a clause
%% (a subordinator).
as_words :-
    section('as'),
    ( typology_read(english, 'They used umbrellas as shades.', clause(use, past, pos, _, _, Js)) -> Js1 = Js ; Js1 = none ),
    check('a role a noun phrase is in, the first reading', Js1, [pp(as, np(shade, pl, indef, []))]),
    ( typology_read(english, 'Meek as a mouse.', R2) -> true ; R2 = none ),
    check('after an adjective', R2, phrase(adj([ap(meek, pp(as, np(mouse, sg, indef, [])))]))),
    ( typology_read(english, 'She felt no discomfort as the dentist drilled her deadened tooth.', R3) -> functor(R3, F3, _), arg(1, R3, K3) ; F3 = none, K3 = none ),
    check('before a clause', F3-K3, sub-as),
    ( typology_write(english, phrase(adj([ap(meek, pp(as, np(mouse, sg, indef, [])))])), W4) -> true ; W4 = none ),
    check('written', W4, 'Meek as a mouse.').

%% 1.113.0: an adjective phrase alone, after every other reading; a
%% person's or an animal's bare noun with a modifier, in a phrase alone.
more_phrases :-
    section('an adjective phrase alone, and a person\'s bare noun'),
    forall(member(T-Want, [
               'Potentially useful.'-[phrase(adj([adv(potentially, useful)]))],
               'Short in stature.'-[phrase(adj([ap(short, pp(in, np(stature, sg, mass, [])))]))],
               'Tragic hero.'-[phrase(np(hero, sg, mass, [tragic]))],
               'Sacrificial lamb.'-[phrase(np(lamb, sg, mass, [sacrificial]))],
               'Fell into a profound sleep.'-[clause(fall, past, pos, pron(3, sg, zero), none, [pp(into, np(sleep, sg, indef, [profound]))])] ]),
           ( findall(R, typology_read(english, T, R), Rs0), ( Rs0 = [R0|_] -> Rs = [R0] ; Rs = [] ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, Rs, Want) )),
    findall(R2, typology_read(english, 'Hero.', R2), Rs2),
    check('a person\'s bare noun alone is none', Rs2, []),
    findall(R3, typology_read(english, 'Tragic hero sees the dog.', clause(_, _, _, R3, _)), Rs3),
    check('nor in a clause', Rs3, []),
    ( typology_write(english, phrase(adj([adv(potentially, useful)])), W4) -> true ; W4 = none ),
    check('an adjective phrase alone written', W4, 'Potentially useful.').

%% 1.64.0: the bare singular noun. np(M, sg, mass, []): a singular noun
%% with no article, read after the other readings, written with none;
%% Persian, whose definite noun has none either, writes it as def.
mass :-
    section('the bare singular noun'),
    forall(member(T-Want, [
               'Helium is monatomic.'-[copula(present, pos, np(helium, sg, mass, []), adj([monatomic]))],
               'A person likes music.'-[clause(like, present, pos, np(person, sg, indef, []), np(music, sg, mass, []))],
               'The boy drinks water.'-[clause(drink, present, pos, np(boy, sg, def, []), np(water, sg, mass, []))],
               'Dogs sleep.'-[clause(sleep, present, pos, np(dog, pl, indef, []), none)],
               'The boy sees the dog.'-[clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, []))] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    findall(D2, typology_read(persian, 'سگ می‌خوابد.', clause(_, _, _, np(_, _, D2, _), _)), Ds2),
    check('Persian: a bare noun is def, never mass', Ds2, [def]),
    IR3 = clause(drink, present, pos, np(boy, sg, def, []), np(water, sg, mass, [])),
    forall(member(L4-Want4, [spanish-'El niño bebe agua.', italian-'Il ragazzo beve acqua.']),
           ( ( typology_write(L4, IR3, W4) -> true ; W4 = none ),
             atomic_list_concat([L4, ': ', Want4], Label4),
             check(Label4, W4, Want4) )),
    ( typology_write(persian, clause(sleep, present, pos, np(dog, sg, mass, []), none), W5) -> true ; W5 = none ),
    check('Persian writes mass as def', W5, 'سگ می‌خوابد.'),
    %% Since 1.87.0 two bare nouns are a noun before a noun.
    ( typology_read(english, 'The boy sees dog water.', R6) -> true ; R6 = refused ),
    check('two bare nouns are a noun compound', R6, clause(see, present, pos, np(boy, sg, def, []), np(water, sg, mass, [n(dog)]))).

%% 1.63.0: the determiners and the quantifiers. A determiner is a
%% definiteness of its own (np(dog, sg, every, [])), with its words in
%% each language; a quantifier pronoun qp(Quantifier, Kind) stands where a
%% noun phrase stands, singular.
quantifiers :-
    section('determiners and quantifiers'),
    B = np(boy, sg, def, []), Dg = np(dog, sg, def, []),
    forall(member(T-Want, [
               'Every human is mortal.'-[copula(present, pos, np(human, sg, every, []), adj([mortal]))],
               'All dogs sleep.'-[clause(sleep, present, pos, np(dog, pl, all, []), none)],
               'Some dogs sleep.'-[clause(sleep, present, pos, np(dog, pl, some, []), none)],
               'No dog sleeps.'-[clause(sleep, present, pos, np(dog, sg, no, []), none)],
               'Each girl sees a dog.'-[clause(see, present, pos, np(girl, sg, each, []), np(dog, sg, indef, []))],
               'The boy sees these dogs.'-[clause(see, present, pos, B, np(dog, pl, this, []))],
               'That boy sees those dogs.'-[clause(see, present, pos, np(boy, sg, that, []), np(dog, pl, that, []))],
               'Something is mortal.'-[copula(present, pos, qp(some, thing), adj([mortal]))],
               'Someone sees the dog.'-[clause(see, present, pos, qp(some, person), Dg)],
               'The boy sees nothing.'-[clause(see, present, pos, B, qp(no, thing))],
               'No one sleeps.'-[clause(sleep, present, pos, qp(no, person), none)],
               'This is a dog.'-[copula(present, pos, qp(this, thing), np(dog, sg, indef, []))],
               'Everyone sleeps.'-[clause(sleep, present, pos, qp(every, person), none)],
               'Every dogs sleep.'-[], 'All dog swims.'-[], 'Someone sleep.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    findall(D2, typology_read(spanish, 'Cada perro duerme.', clause(_, _, _, np(_, _, D2, _), _)), Ds2),
    check('Spanish: cada is every and each', Ds2, [every, each]),
    IR3 = clause(sleep, present, pos, np(dog, sg, every, []), none),
    IR4 = clause(sleep, present, pos, np(friend, pl, all, []), none),
    IR5 = clause(see, present, pos, B, np(dog, pl, this, [])),
    IR6 = clause(sleep, present, pos, qp(every, person), none),
    IR7 = clause(see, present, pos, Dg, qp(some, person)),
    forall(member(IR-Ws, [
               IR3-[spanish-'Cada perro duerme.', italian-'Ogni cane dorme.', french-'Chaque chien dort.',
                    german-'Jeder Hund schläft.', persian-'هر سگ می‌خوابد.'],
               IR4-[spanish-'Todos los amigos duermen.', italian-'Tutti gli amici dormono.'],
               clause(sleep, present, pos, np(dog, pl, all, []), none)-[french-'Tous les chiens dorment.', german-'Alle Hunde schlafen.'],
               IR5-[german-'Der Junge sieht diese Hunde.', persian-'پسر این سگ‌ها را می‌بیند.',
                    italian-'Il ragazzo vede questi cani.'],
               IR6-[spanish-'Todo el mundo duerme.', italian-'Ognuno dorme.', french-'Tout le monde dort.',
                    german-'Jeder schläft.', persian-'هر کس می‌خوابد.'],
               IR7-[spanish-'El perro ve a alguien.', french-'Le chien voit quelqu\'un.', italian-'Il cane vede qualcuno.'] ]),
           forall(member(L8-Want8, Ws),
                  ( ( typology_write(L8, IR, W8) -> true ; W8 = none ),
                    atomic_list_concat([L8, ': ', Want8], Label8),
                    check(Label8, W8, Want8) ))),
    ( typology_write(german, clause(see, present, pos, B, np(dog, sg, every, [small])), W9) -> true ; W9 = none ),
    check('German: an adjective after jeder is weak', W9, 'Der Junge sieht jeden kleinen Hund.'),
    ( typology_write(spanish, clause(sleep, present, pos, np(dog, sg, no, []), none), W10) -> true ; W10 = none ),
    check('Spanish: a negative determiner is not written yet', W10, none),
    ( typology_read(italian, 'Tutti gli amici dormono.', IR11) -> true ; IR11 = none ),
    check('Italian: an article of two words, its second word by its sound', IR11, IR4),
    %% `Cat', which is no verb: since 1.82.0 `Dog sleeps.' is the command to
    %% dog (follow) the sleeps; and `swims', no noun's word: since 1.87.0
    %% `Cat sleeps.' is the noun compound cat sleeps.
    ( typology_read(english, 'Cat swims.', _) -> R12 = read ; R12 = refused ),
    check('a determiner always has its words: no noun reads bare as every', R12, refused).

%% 1.62.0: names. name(Name) where a noun phrase stands: a word written
%% with a capital that no table has, the words of a row, a sentence's first
%% word as written; of the third person and singular, its gender and
%% animacy its row's.
names :-
    section('names'),
    Dg = np(dog, sg, def, []), B = np(boy, sg, def, []),
    forall(member(T-Want, [
               'Socrates is human.'-[copula(present, pos, name('Socrates'), adj([human]))],
               'Is Socrates human?'-[question(copula(present, pos, name('Socrates'), adj([human])))],
               'The dog sees John.'-[clause(see, present, pos, Dg, name('John'))],
               'John Smith sleeps.'-[clause(sleep, present, pos, name('John Smith'), none)],
               'The boy sleeps with Mary.'-[clause(sleep, present, pos, B, none, [pp(with, name('Mary'))])],
               'Who sees Mary?'-[question(clause(see, present, pos, wh(who), name('Mary')))],
               'John swim.'-[], 'The John sleeps.'-[],
               %% no name: since 1.166.0 an adverb before a past verb with no subject
               'Intellectually influenced.'-[clause(influence, past, pos, pron(3, sg, zero), none, [adv(intellectually)])],
               'Zorblax is a short crumbly cookie.'-[],
               %% shortbread is no name: since 1.123.0 a noun (lexicon/every_noun.txt)
               'Shortbread is a short crumbly cookie.'-[copula(present, pos, np(shortbread, sg, mass, []), np(cookie, sg, indef, [short, crumbly]))] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    %% A first name is the name first (1.64.0: a bare noun reads too, so
    %% the noun john is a second reading, and a john with no capital the
    %% noun's).
    forall(member(T16-Want16, [
               'John sees the dog.'-clause(see, present, pos, name('John'), Dg),
               'John and Mary sleep.'-clause(sleep, present, pos, and([name('John'), name('Mary')]), none),
               'The dog sees john.'-clause(see, present, pos, Dg, np(john, sg, mass, [])) ]),
           ( ( once(typology_read(english, T16, R16)) -> true ; R16 = none ),
             atomic_list_concat(['English, the first reading: ', T16], Label16),
             check(Label16, R16, Want16) )),
    forall(member(L-T2-Want2, [
               spanish-'El perro ve a Juan.'-[name('Juan')],
               german-'Der Hund sieht Hans.'-[name('Hans')],
               persian-'سگ مریم را می‌بیند.'-[name('Maryam')] ]),
           ( findall(O, typology_read(L, T2, clause(_, _, _, _, O)), Os0), sort(Os0, Os),
             atomic_list_concat([L, ': the object of ', T2], Label2),
             check(Label2, Os, Want2) )),
    ( typology_translate(italian, english, 'Socrate è umano.', T15) -> true ; T15 = none ),
    check('a name''s meaning is the English name', T15, 'Socrates is human.'),
    ( typology_read(german, 'Hans sieht den Hund.', IR3) -> true ; IR3 = none ),
    check('German: a name first, which no table has as written', IR3, clause(see, present, pos, name('Hans'), Dg)),
    ( typology_read(spanish, 'El perro ve Juan.', _) -> R4 = read ; R4 = refused ),
    check('Spanish: a person''s name takes the object''s mark', R4, refused),
    IR5 = clause(see, present, pos, Dg, name('John')),
    IR6 = copula(present, pos, name('Mary'), adj([small])),
    IR7 = copula(present, pos, name('James'), adj([small])),
    forall(member(IR-Ws, [
               IR5-[english-'The dog sees John.', spanish-'El perro ve a John.', italian-'Il cane vede John.',
                    french-'Le chien voit John.', german-'Der Hund sieht John.', persian-'سگ John را می‌بیند.'],
               IR6-[english-'Mary is small.', spanish-'Mary es pequeña.', italian-'Mary è piccola.',
                    french-'Mary est petite.', german-'Mary ist klein.'],
               IR7-[spanish-'James es pequeño.', italian-'James è piccolo.'] ]),
           forall(member(L8-Want8, Ws),
                  ( ( typology_write(L8, IR, W8) -> true ; W8 = none ),
                    atomic_list_concat([L8, ': ', Want8], Label8),
                    check(Label8, W8, Want8) ))),
    typology_read_text(english, ['John sees the dog.', 'He sleeps.'], [_, IR9]),
    check('a pronoun of the text stands for a name', IR9, clause(sleep, present, pos, pron(3, sg, ref(name('John'))), none)),
    ( typology_answer(english, question(clause(sleep, present, pos, name('Mary'), none)), pos, echo, T10) -> true ; T10 = none ),
    check('the echo answer gives a name its pronoun', T10, 'Yes, she does.'),
    findall(M11, ty_ir_meaning(IR5, M11), Ms11),
    check('a name has no meaning of the tables', Ms11, [see, dog]),
    aggregate_all(count, ty_name(english, _, _, _, _), N12),
    check('the English names of lexicon/ and corpus/raw/', N12, 10568),
    findall(G13-A13, ( member(N13, ['Mary', 'James', 'Jordan', 'London']), once(ty_name(english, N13, _, G13, A13)) ), GA13),
    check('a name''s gender is its list''s, the higher one where it is in both; a place is inanimate', GA13,
          [f-person, m-person, m-person, none-inanimate]),
    typology_coverage(english, ['The dog sees Jupp.', 'The dog sees qwzx.'], _, U14),
    check('a name is no unknown word of the measure', U14, [qwzx-1]).

%% 1.61.0: adjectives and adverbs joined inside a phrase: and(As) or or(As)
%% as one adjective of a noun phrase, adv(and(Ms)) as one adjunct.
coordination_inside :-
    section('coordination: adjectives and adverbs inside a phrase'),
    B = np(boy, sg, def, []),
    forall(member(T-Want, [
               'The boy sees a small and black dog.'-[clause(see, present, pos, B, np(dog, sg, indef, [and([small, black])]))],
               'The boy sees a small, black and big dog.'-[clause(see, present, pos, B, np(dog, sg, indef, [and([small, black, big])]))],
               'The boy sees a small or black dog.'-[clause(see, present, pos, B, np(dog, sg, indef, [or([small, black])]))],
               'We live in vexed and troubled times.'-[clause(live, present, pos, pron(1, pl, _), none, [pp(in, np(time, pl, indef, [and([vexed, troubled])]))])],
               'The boy sleeps slowly and quietly.'-[clause(sleep, present, pos, B, none, [adv(and([slowly, quietly]))])],
               'The boy sees a small and dog.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             ( Rs =@= Want -> R2 = Want ; R2 = Rs ),
             check(Label, R2, Want) )),
    IR1 = clause(see, present, pos, B, np(girl, sg, def, [and([small, black])])),
    IR2 = clause(sleep, present, pos, np(girl, sg, def, []), none, [adv(and([slowly, quickly]))]),
    forall(member(IR-Ws, [
               IR1-[english-'The boy sees the small and black girl.', spanish-'El niño ve a la niña pequeña y negra.',
                    italian-'Il ragazzo vede la ragazza piccola e nera.', french-'Le garçon voit la fille petite et noire.',
                    german-'Der Junge sieht das kleine und schwarze Mädchen.', persian-'پسر دختر کوچک و سیاه را می‌بیند.'],
               IR2-[english-'The girl sleeps slowly and quickly.', german-'Das Mädchen schläft langsam und schnell.'] ]),
           forall(member(L-Want2, Ws),
                  ( ( typology_write(L, IR, W) -> true ; W = none ),
                    atomic_list_concat([L, ': ', Want2], Label2),
                    check(Label2, W, Want2) ))),
    findall(M3, ty_ir_meaning(IR1, M3), Ms3),
    check('the meanings of a joined adjective are its items', Ms3, [see, boy, girl, small, black]).

%% 1.60.0: the verbs of one subject. The second clause of a coordination
%% says no subject, same in the IR, the first clause's, and its verb agrees
%% with that subject.
coordination_same :-
    section('coordination: the verbs of one subject'),
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), Dg = np(dog, sg, def, []),
    forall(member(T-Want, [
               'The boy sleeps and sees the dog.'-[and([clause(sleep, present, pos, B, none), clause(see, present, pos, same, Dg)])],
               'The boys sleep and see the dog.'-[and([clause(sleep, present, pos, np(boy, pl, def, []), none), clause(see, present, pos, same, Dg)])],
               'The boy and the girl sleep and see the dog.'-[and([clause(sleep, present, pos, and([B, G]), none), clause(see, present, pos, same, Dg)])],
               'The boy sees the dog and is small.'-[and([clause(see, present, pos, B, Dg), copula(present, pos, same, adj([small]))])],
               'The boy sleeps but sees the dog.'-[but([clause(sleep, present, pos, B, none), clause(see, present, pos, same, Dg)])],
               'The boys sleep and sees the dog.'-[], 'The boy sleeps and see the dog.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    findall(S2, ( typology_read(spanish, 'El niño duerme y ve al perro.', and([_, C2])), C2 = clause(_, _, _, S2, _) ), Ss2),
    sort(Ss2, Ss2u),
    check('Spanish: the second clause''s subject is same, never a dropped pronoun', Ss2u, [same]),
    IR1 = and([clause(sleep, present, pos, B, none), clause(see, present, pos, same, Dg)]),
    IR2 = and([clause(sleep, present, pos, G, none), copula(present, pos, same, adj([small]))]),
    forall(member(IR-Ws, [
               IR1-[english-'The boy sleeps and sees the dog.', spanish-'El niño duerme y ve al perro.',
                    italian-'Il ragazzo dorme e vede il cane.', french-'Le garçon dort et voit le chien.',
                    german-'Der Junge schläft und sieht den Hund.', persian-'پسر می‌خوابد و سگ را می‌بیند.'],
               IR2-[english-'The girl sleeps and is small.', spanish-'La niña duerme y es pequeña.',
                    italian-'La ragazza dorme ed è piccola.', french-'La fille dort et est petite.',
                    german-'Das Mädchen schläft und ist klein.', persian-'دختر می‌خوابد و کوچک است.'] ]),
           forall(member(L-Want2, Ws),
                  ( ( typology_write(L, IR, W) -> true ; W = none ),
                    atomic_list_concat([L, ': ', Want2], Label2),
                    check(Label2, W, Want2) ))),
    ( typology_translate(english, german, 'The boy sleeps and sees the dog.', T3) -> true ; T3 = none ),
    check('one subject translates', T3, 'Der Junge schläft und sieht den Hund.').

%% 1.59.0: coordination. and(Xs) and or(Xs) where a noun phrase stands,
%% and(Cs), or(Cs) and but(Cs) of two clauses, written in each language.
coordination :-
    section('coordination: noun phrases and clauses joined'),
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), Dg = np(dog, sg, def, []), C = np(cat, sg, def, []),
    forall(member(T-Want, [
               'The boy and the girl see the dog.'-[clause(see, present, pos, and([B, G]), Dg)],
               'The boy sees the dog and the cat.'-[clause(see, present, pos, B, and([Dg, C]))],
               'A cat or a dog sleeps.'-[clause(sleep, present, pos, or([np(cat, sg, indef, []), np(dog, sg, indef, [])]), none)],
               'The dog, the cat and the boy sleep.'-[clause(sleep, present, pos, and([Dg, C, B]), none)],
               'The dog, the cat, and the boy sleep.'-[clause(sleep, present, pos, and([Dg, C, B]), none)],
               'The dog and the cat and the boy sleep.'-[clause(sleep, present, pos, and([Dg, and([C, B])]), none)],
               'The boy sleeps with the dog and the cat.'-[clause(sleep, present, pos, B, none, [pp(with, and([Dg, C]))])],
               'The boy and the girl are small.'-[copula(present, pos, and([B, G]), adj([small]))],
               'The boy sleeps but the girl sees the dog.'-[but([clause(sleep, present, pos, B, none), clause(see, present, pos, G, Dg)])],
               'The boy sleeps, but the girl sees the dog.'-[but([clause(sleep, present, pos, B, none), clause(see, present, pos, G, Dg)])],
               'The dog is small and the cat sleeps.'-[and([copula(present, pos, Dg, adj([small])), clause(sleep, present, pos, C, none)])],
               'The boy and the girl sees the dog.'-[], 'A cat or a dog swim.'-[], 'The boy sees the dog, and.'-[] ]),
           ( findall(R, typology_read(english, T, R), Rs),
             atomic_list_concat(['English: ', T], Label),
             check(Label, Rs, Want) )),
    forall(member(IR-Ws, [
               clause(see, present, pos, and([B, G]), Dg)-
                   [english-'The boy and the girl see the dog.', spanish-'El niño y la niña ven al perro.',
                    italian-'Il ragazzo e la ragazza vedono il cane.', french-'Le garçon et la fille voient le chien.',
                    german-'Der Junge und das Mädchen sehen den Hund.', persian-'پسر و دختر سگ را می‌بینند.'],
               clause(see, present, pos, B, and([Dg, G]))-
                   [english-'The boy sees the dog and the girl.', spanish-'El niño ve al perro y a la niña.',
                    persian-'پسر سگ و دختر را می‌بیند.'],
               clause(sleep, present, pos, and([Dg, C, B]), none)-
                   [english-'The dog, the cat and the boy sleep.', spanish-'El perro, el gato y el niño duermen.'],
               copula(present, pos, and([B, G]), adj([small]))-
                   [spanish-'El niño y la niña son pequeños.', italian-'Il ragazzo e la ragazza sono piccoli.'],
               but([clause(sleep, present, pos, B, none), clause(see, present, pos, G, Dg)])-
                   [english-'The boy sleeps but the girl sees the dog.', german-'Der Junge schläft, aber das Mädchen sieht den Hund.',
                    spanish-'El niño duerme pero la niña ve al perro.', persian-'پسر می‌خوابد اما دختر سگ را می‌بیند.'] ]),
           forall(member(L-Want2, Ws),
                  ( ( typology_write(L, IR, W) -> true ; W = none ),
                    atomic_list_concat([L, ': ', Want2], Label2),
                    check(Label2, W, Want2) ))),
    ( typology_translate(english, spanish, 'The boy and the girl see the dog.', T3) -> true ; T3 = none ),
    check('a coordination translates', T3, 'El niño y la niña ven al perro.'),
    ty_write_tokens(spanish, [perro, o, oso], T4),
    check('Spanish o is u before the sound o', T4, [perro, u, oso]),
    assertz(ty_conjunction(tiny2, plus, [plus])), assertz(ty_clause_comma(tiny2, also)),
    findall(X5, ( typology_check(tiny2, M5), member(X5, M5), X5 = bad(_) ), Xs5),
    retractall(ty_conjunction(tiny2, _, _)), retractall(ty_clause_comma(tiny2, _)),
    check('a conjunction no kind has, and a comma of none, are bad rows', Xs5,
          [bad(ty_clause_comma(tiny2, also)), bad(ty_conjunction(tiny2, plus, [plus]))]).

%% 1.58.0: the English adjectives and adverbs, one fact each in a file of
%% its kind (templates/english-adjectives.pl, -adverbs.pl), from the
%% vocabularies and lexicon/.
english_modifiers :-
    section('the English adjectives and adverbs: one fact each'),
    aggregate_all(count, ty_adjective(english, _, _, _, _), NA),
    ( NA >= 17000 -> R1 = enough ; R1 = NA ),
    check('17 000 English adjectives or more', R1, enough),
    aggregate_all(count, ty_adverb(english, _, _), NV),
    ( NV >= 1000 -> R2 = enough ; R2 = NV ),
    check('1 000 English adverbs or more', R2, enough),
    findall(M3, ( member(M3, [unclouded, gravel, poorly, eagerly, the, very, not]),
                  once(( ty_adjective(english, M3, _, _, _) ; ty_adverb(english, M3, _) )) ), Ms3),
    check('an imported adjective and adverb, and no word of grammar but very, the template\'s own row since 1.90.0', Ms3, [unclouded, gravel, poorly, eagerly, very]),
    ( ty_closed(english, Ws3b), memberchk(very, Ws3b) -> R3b = closed ; R3b = open ),
    check('very is still a word of grammar, imported from no file', R3b, closed),
    findall(IR4, typology_read(english, 'The team played poorly.', IR4), IRs4),
    check('an imported adverb is an adjunct', IRs4,
          [clause(play, past, pos, np(team, sg, def, []), none, [adv(poorly)])]),
    findall(IR5, typology_read(english, 'The wine was unclouded.', IR5), IRs5),
    check('an imported adjective is a predicate', IRs5,
          [copula(past, pos, np(wine, sg, def, []), adj([unclouded]))]),
    typology_write(english, clause(play, past, pos, np(team, sg, def, [unclouded]), none, [adv(eagerly)]), W6),
    check('and both are written', W6, 'The unclouded team played eagerly.').

%% 1.56.0: the English nouns in the class design. A class of the plural is
%% one fact (ty_noun_class/3), a noun of a class one fact (ty_noun_in/6,
%% templates/english-nouns.pl, from the vocabularies and lexicon/), an
%% irregular noun one ty_noun/6 fact; typology_load/1 makes the forms.
english_nouns :-
    section('the English nouns: the classes of the plural, then the nouns'),
    findall(M-P, ( member(M, [house, city, day, box, church, wife, sheep, potato, crisis, cactus,
                              phenomenon, matrix, child, march_month]),
                   ty_noun(english, M, _, _, _, P) ), Ps),
    check('a plural its class makes, and an irregular one', Ps,
          [house-houses, city-cities, day-days, box-boxes, church-churches, wife-wives,
           sheep-sheep, potato-potatoes, crisis-crises, cactus-cacti, phenomenon-phenomena,
           matrix-matrices, child-children, march_month-'Marches']),
    aggregate_all(count, ty_noun_in(english, _, _, _, _, _), NI),
    ( NI >= 20000 -> R2 = enough ; R2 = NI ),
    check('20 000 English nouns or more, each in its class', R2, enough),
    ( ty_noun(english, table, _, _, table, tables), \+ ty_noun_in(english, and, _, _, _, _) -> R3 = yes ; R3 = no ),
    check('a noun of lexicon/ is read, a word of grammar is none (ty_closed/2)', R3, yes),
    findall(N4, ( typology_load(english), aggregate_all(count, ty_noun(english, _, _, _, _, _), N4) ), [N4a]),
    aggregate_all(count, ty_noun(english, _, _, _, _, _), N4b),
    check('a reload makes each form once', N4a, N4b),
    assertz(ty_noun_class(tiny, regular, [x-xs])),
    assertz(ty_noun_in(tiny, cup, none, inanimate, cup, regular)),
    assertz(ty_noun_in(tiny, pot, none, inanimate, pot, odd)),
    findall(X5, ( typology_check(tiny, M5), member(X5, M5), ( X5 = noun_form(_) ; X5 = noun_class(_) ) ), Xs5),
    retractall(ty_noun_class(tiny, _, _)), retractall(ty_noun_in(tiny, _, _, _, _, _)),
    check('a noun its class makes no form of, and a class no row defines', Xs5, [noun_class(odd), noun_form(cup)]),
    typology_read(english, 'The farmers watched the crises.', IR6),
    check('a plural of a class read', IR6, clause(watch, past, pos, np(farmer, pl, def, []), np(crisis, pl, def, []))).

%% 1.55.0: the measure. typology_coverage/4 over lexicon/prose.txt, WordNet's
%% 8 000 example sentences: the count of the sentences read may grow and
%% never fall below the count STATUS.md records last.
english_coverage :-
    section('the measure: how much of lexicon/prose.txt the English template reads'),
    read_file_to_codes('lexicon/prose.txt', Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text), exclude(==(''), Lines0, Lines),
    length(Lines, N),
    check('the measure has its 8 000 sentences', N, 8000),
    typology_coverage(english, Lines, Read, Unknown),
    length(Read, K),
    ( K >= 7209 -> R1 = yes ; R1 = only(K) ),
    check('at least the 7 209 sentences read at 1.179.0 within 2 000 000 inferences each are read', R1, yes),
    ( Unknown = [_-C2|_], integer(C2) -> R2 = counted ; R2 = Unknown ),
    check('the words no table has, counted', R2, counted).

%% 1.171.0: the goal's second set, lexicon/prose16k.txt: 16 000 more of
%% WordNet's example sentences, over its 45 topics, none of prose.txt's.
%% The first 2 000 (the file is in hash order, so they are a sample of
%% every topic) are held to a floor; tools/logic/prose.pl measures all.
english_topics :-
    section('the second set: lexicon/prose16k.txt, 16 000 sentences of every topic'),
    read_file_to_codes('lexicon/prose16k.txt', Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text), exclude(==(''), Lines0, Lines),
    length(Lines, N),
    check('the second set has its 16 000 sentences', N, 16000),
    sort(Lines, Unique), length(Unique, NU),
    check('each once', NU, 16000),
    read_file_to_codes('lexicon/prose.txt', Codes8), atom_codes(Text8, Codes8),
    atomic_list_concat(Lines8, '\n', Text8), exclude(==(''), Lines8, First),
    sort(First, First8), ord_intersection(Unique, First8, Both),
    check('none of them is one of prose.txt\'s', Both, []),
    length(Slice, 2000), append(Slice, _, Lines),
    typology_coverage(english, Slice, Read, _),
    length(Read, K),
    ( K >= 1780 -> R1 = yes ; R1 = only(K) ),
    check('of its first 2 000, at least the 1 780 read at 1.179.0 within 2 000 000 inferences each are read', R1, yes).

%% 1.53.0: Phase 6, the bridge to translate.pl. typology_reason_ir/2 maps
%% the typology IR to translate.pl's ir(S, Stop) and back, for the shapes
%% both have. Over a shared set of English sentences: translate.pl's
%% reading, brought back over the bridge, is the typology's own reading;
%% translate.pl writes the typology's reading, brought over, back as the
%% same English; and the two translators write the same Spanish (a lesson
%% gives translate.pl the words the Spanish template has).
bridge :-
    section('Phase 6: the bridge to translate.pl, and a shared set of sentences'),
    reason_learn('Spanish is a language. The noun "perro" means "dog". The noun "niño" means "boy". The noun "casa" means "house". The noun "gato" means "cat". The verb "ve" means "sees". The verb "duerme" means "sleeps". The adjective "pequeño" means "small". The adjective "grande" means "big". The adjective "negro" means "black". The verb "es" means "is". The masculine article "el" means "the". The feminine article "la" means "the". The masculine article "un" means "a". The feminine article "una" means "a". Every noun that ends in "a" is feminine. Every noun that does not end in "a" is masculine. Every adjective follows the noun. Every noun that ends in a vowel takes "s" in the plural. Every adjective that ends in a vowel takes "s" in the plural. "los" is the plural of "el". "las" is the plural of "la". "son" is the plural of "es". "ven" is the plural of "ve". "duermen" is the plural of "duerme". "vio" is the past of "ve". "durmió" is the past of "duerme". "era" is the past of "es". The word "no" means "not". The preposition "en" means "in". The adverb "hoy" means "today". The word "quién" means "who". The word "qué" means "what". The mark "¿" begins the question. The word "a" precedes the person. "niño" is a person. "al" is the contraction of "a el". "verá" is the future of "ve". "dormirá" is the future of "duerme". "visto" is the participle of "ve". The auxiliary "ha" means "has". "han" is the plural of "ha". "seen" is the participle of "sees". "vieron" is the past of "ven". "dormido" is the participle of "duerme". "slept" is the participle of "sleeps". "vería" is the conditional of "ve". "dormiría" is the conditional of "duerme". The conjunction "que" means "that". "que" is a relative. "había" is the past of "ha". "sido" is the participle of "es".', spanish, _),
    Shared = [ 'The dog sees the boy.', 'The dog does not see the boy.', 'The dog sleeps.',
               'The dog will see the boy.', 'The dog would see the boy.', 'The dog had seen the boy.',
               'The small dog sleeps.', 'The dog is small.', 'The dog was not big.', 'The dog is not a cat.',
               'The dog has been small.', 'The dog sleeps in the house.', 'The dogs sleep in the houses.',
               'The dog sleeps today.', 'The dog sees a boy.', 'Does the dog see the boy?', 'Is the dog small?',
               'Who sleeps?', 'What does the boy see?', 'The dog that the boy sees sleeps.',
               'The dog that sleeps sees the boy.', 'The dog that is small sleeps.' ],
    forall(member(S, Shared),
           ( ( typology_read(english, S, IR) -> true ; IR = none ),
             ( reason_ir(S, english, [R2]), typology_reason_ir(IR2, R2) -> true ; IR2 = none ),
             atomic_list_concat(['the two readers agree: ', S], Label1),
             check(Label1, IR2, IR),
             ( typology_reason_ir(IR, R), reason_ir_text([R], english, E) -> true ; E = none ),
             atomic_list_concat(['translate.pl writes the bridged reading back: ', S], Label2),
             check(Label2, E, S),
             ( reason_ir_text([R], spanish, Sp1) -> true ; Sp1 = none ),
             ( typology_write(spanish, IR, Sp2) -> true ; Sp2 = none ),
             atomic_list_concat(['the same Spanish: ', S], Label3),
             check(Label3, Sp1, Sp2) )),
    %% The shared set's two differences, each the description's and not the
    %% bridge's: translate.pl writes two adjectives the other way round, in
    %% English too; and its lesson puts `a' before a person, where the
    %% Spanish template puts it before every animate object.
    typology_read(english, 'The small black dogs sleep.', IR3),
    typology_reason_ir(IR3, R3),
    reason_ir_text([R3], english, E3), reason_ir_text([R3], spanish, S3),
    typology_write(spanish, IR3, T3),
    check('two adjectives: translate.pl writes them the other way round', E3-S3-T3,
          'The black small dogs sleep.'-'Los perros negros pequeños duermen.'-'Los perros pequeños negros duermen.'),
    typology_read(english, 'Who sees the dog?', IR4),
    typology_reason_ir(IR4, R4),
    reason_ir_text([R4], spanish, S4), typology_write(spanish, IR4, T4),
    check('a: before a person in the lesson, before an animate object in the template', S4-T4,
          '¿Quién ve el perro?'-'¿Quién ve al perro?'),
    %% The shape itself, and what has no shape on the other side.
    typology_reason_ir(clause(see, past, neg, np(dog, pl, def, [small]), np(boy, sg, indef, [])), R5),
    check('the typology IR over the bridge', R5,
          ir(s(none, np(det(article, the, w(the, lower)), none, [w(small, lower)], w(dog, lower), plural),
               g(sees, past, simple, yes),
               [obj(np(det(article, a, w(a, lower)), none, [], w(boy, lower), singular))]), 46)),
    forall(member(X, [ clause(see, present, pos, pron(1, sg, _), np(dog, sg, def, [])),
                       clause(sleep, present, pos, of(np(boy, sg, def, []), np(dog, sg, def, [])), none),
                       clause(see, imperfect, pos, np(dog, sg, def, []), np(boy, sg, def, [])) ]),
           ( ( typology_reason_ir(X, _) -> R6 = bridged ; R6 = no_shape ),
             format(atom(Label6), 'no shape on the other side: ~q', [X]),
             check(Label6, R6, no_shape) )),
    reason_unlearn(spanish).

%% ---- the reference sentences and the senses -------------------------------------------

%% 1.43.0: templates/references.pl's sentences hold a model's topics, and a
%% hand row gives one sense of an English word a meaning of its own
%% (march_month, ty_meaning_sense/2).
reference_sentences :-
    section('the reference sentences hold the topics a model gives, and a sense of its own'),
    forall(member(L, [spanish, italian]),
           ( typology_references(L, F),
             atomic_list_concat([L, ': every reference sentence holds'], Label),
             check(Label, F, []) )),
    setup_call_cleanup(true, reference_checks,
                       ( reason_set_mode(static), retractall(reason_live_stub(_, _, _)),
                         retractall(reason_live_topics(_, _)) )),
    forall(member(F-To-S-Want, [ spanish-italian-'El niño duerme en marzo.'-'Il ragazzo dorme in marzo.',
                                 spanish-italian-'El niño ve la marcha.'-'Il ragazzo vede la marcia.',
                                 spanish-english-'El niño duerme en marzo.'-'The boy sleeps in March.',
                                 english-spanish-'The boy sees the march.'-'El niño ve la marcha.',
                                 italian-spanish-'Il ragazzo dorme in marzo.'-'El niño duerme en marzo.' ]),
           ( ( typology_translate(F, To, S, Out) -> true ; Out = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, Out, Want) )),
    findall(M-Ts, ( member(M, [march, march_month]), findall(T, ty_topic(M, T), Ts) ), Topics),
    check('marzo\'s class line gives its topics to march_month, not to march', Topics,
          [march-[], march_month-[month, time]]),
    assertz(ty_meaning_sense(nail_finger, nail)),
    findall(X, ( typology_check(english, Ms), member(X, Ms), X = sense_word(_) ), Ws),
    retractall(ty_meaning_sense(nail_finger, nail)),
    check('a sense of its own with no English row is missing', Ws, [sense_word(nail_finger)]).

reference_checks :-
    use_module(library(reasoning/live)),
    reason_live_forget,
    reason_set_mode(live),
    assertz(reason_live_stub('la lima', topics,
        '{"topics": [{"meaning": "lime", "topics": ["tool"]}, {"meaning": "file", "topics": ["food"]}]}')),
    reason_live_stats_reset,
    lima_objects('El niño ve la lima.', O1),
    check('topics the wrong way round take nothing away', O1, [file, lime]),
    findall(M-Ts, ( member(M, [lime, file]), reason_live_topics(M, Ts) ), Saved),
    check('each is refused: a reference sentence would lose its reading', Saved, [lime-[], file-[]]),
    reason_live_stats(St), memberchk(topics-N1, St), memberchk(topics_refused-N2, St),
    check('none kept, two refused', N1-N2, 0-2),
    reason_live_forget,
    retractall(reason_live_stub(_, _, _)),
    assertz(reason_live_stub('la lima', topics,
        '{"topics": [{"meaning": "lime", "topics": ["food"]}, {"meaning": "file", "topics": ["tool"]}]}')),
    reason_live_stats_reset,
    lima_objects('El niño ve la lima.', O2),
    check('the right topics are kept, and food makes it the lime', O2, [lime]),
    reason_live_stats(St2), memberchk(topics-N3, St2), memberchk(topics_refused-N4, St2),
    check('two kept, none refused', N3-N4, 2-0).

%% ---- German -------------------------------------------------------------------------

german :-
    section('German: the cases, the verb second, nicht and kein'),
    B = np(boy, sg, def, []), Dg = np(dog, sg, def, []), G = np(girl, sg, def, []),
    Rows = [ clause(see, present, pos, B, Dg)-'Der Junge sieht den Hund.',
             clause(see, present, neg, B, Dg)-'Der Junge sieht den Hund nicht.',
             clause(see, perfect, pos, B, Dg)-'Der Junge hat den Hund gesehen.',
             clause(see, perfect, neg, B, np(dog, sg, def, [small]))-'Der Junge hat den kleinen Hund nicht gesehen.',
             clause(see, future, pos, G, np(cat, pl, indef, [black]))-'Das Mädchen wird schwarze Katzen sehen.',
             clause(sleep, present, pos, np(dog, sg, indef, [small]), none)-'Ein kleiner Hund schläft.',
             clause(sleep, past, neg, np(dog, pl, def, [big]), none)-'Die großen Hunde schliefen nicht.',
             clause(sleep, present, pos, Dg, none, [pp(in, np(house, sg, def, []))])-'Der Hund schläft im Haus.',
             clause(sleep, present, pos, Dg, none, [pp(with, np(dog, pl, def, []))])-'Der Hund schläft mit den Hunden.',
             clause(sleep, present, pos, np(cat, sg, def, []), none, [pp(with, np(cat, sg, def, [black]))])-'Die Katze schläft mit der schwarzen Katze.',
             clause(think, present, pos, B, G)-'Der Junge denkt ans Mädchen.',
             clause(go, perfect, pos, B, none)-'Der Junge ist gegangen.',
             clause(sleep, perfect, neg, B, none, [pp(in, np(house, sg, def, []))])-'Der Junge hat im Haus nicht geschlafen.',
             clause(sleep, present, neg, B, none, [adv(today)])-'Der Junge schläft heute nicht.',
             clause(sleep, present, pos, np(dog, pl, indef, []), none)-'Hunde schlafen.',
             clause(see, present, pos, of(G, np(cat, sg, def, [])), Dg)-'Die Katze des Mädchens sieht den Hund.',
             clause(sleep, present, pos, of(of(np(man, sg, def, []), B), Dg), none)-'Der Hund des Jungen des Mannes schläft.',
             copula(present, pos, Dg, adj([small]))-'Der Hund ist klein.',
             copula(present, neg, Dg, adj([small]))-'Der Hund ist nicht klein.',
             copula(present, pos, Dg, np(animal, sg, indef, []))-'Der Hund ist ein Tier.',
             copula(present, pos, Dg, pp(in, np(house, sg, def, [])))-'Der Hund ist im Haus.',
             clause(see, present, neg, B, np(dog, sg, indef, []))-'Der Junge sieht keinen Hund.',
             clause(see, present, neg, B, np(dog, pl, indef, [small]))-'Der Junge sieht keine kleinen Hunde.',
             clause(see, perfect, neg, B, np(cat, sg, indef, []))-'Der Junge hat keine Katze gesehen.',
             copula(present, neg, Dg, np(animal, sg, indef, []))-'Der Hund ist kein Tier.',
             clause(see, present, neg, B, pron(3, sg, m))-'Der Junge sieht ihn nicht.',
             question(clause(see, present, pos, B, Dg))-'Sieht der Junge den Hund?',
             question(clause(see, perfect, neg, B, Dg))-'Hat der Junge den Hund nicht gesehen?',
             question(clause(see, present, pos, B, wh(who)))-'Wen sieht der Junge?',
             question(clause(see, present, pos, wh(who), Dg))-'Wer sieht den Hund?',
             question(clause(see, perfect, pos, B, wh(what)))-'Was hat der Junge gesehen?',
             question(clause(sleep, perfect, pos, Dg, none, [wh(where)]))-'Wo hat der Hund geschlafen?',
             question(clause(think, present, pos, B, wh(who)))-'An wen denkt der Junge?',
             question(clause(see, present, pos, B, np(dog, sg, which, [])))-'Welchen Hund sieht der Junge?',
             question(copula(present, neg, Dg, adj([small])))-'Ist der Hund nicht klein?',
             question(clause(see, present, neg, B, np(dog, sg, indef, [])))-'Sieht der Junge keinen Hund?',
             clause(see, present, pos, rel(B, clause(sleep, present, pos, gap, none)), Dg)-'Der Junge, der schläft, sieht den Hund.',
             clause(see, present, pos, B, rel(Dg, clause(see, present, pos, G, gap)))-'Der Junge sieht den Hund, den das Mädchen sieht.',
             clause(see, present, pos, B, rel(Dg, clause(see, perfect, neg, G, gap)))-'Der Junge sieht den Hund, den das Mädchen nicht gesehen hat.',
             clause(see, present, pos, B, rel(Dg, clause(see, future, neg, G, gap)))-'Der Junge sieht den Hund, den das Mädchen nicht sehen wird.',
             clause(sleep, present, pos, rel(Dg, copula(present, neg, gap, adj([small]))), none)-'Der Hund, der nicht klein ist, schläft.',
             clause(sleep, present, pos, rel(Dg, copula(present, neg, gap, np(animal, sg, indef, []))), none)-'Der Hund, der kein Tier ist, schläft.',
             clause(sleep, present, pos, rel(np(dog, pl, def, []), clause(see, present, pos, gap, np(cat, sg, def, []))), none)-'Die Hunde, die die Katze sehen, schlafen.',
             clause(sleep, present, pos, Dg, none, [pp(in, rel(np(house, sg, def, []), clause(sleep, present, pos, B, none, [pp(in, gap)])))])-'Der Hund schläft im Haus, in dem der Junge schläft.',
             clause(see, present, pos, B, rel(G, clause(think, present, pos, np(man, sg, def, []), gap)))-'Der Junge sieht das Mädchen, an das der Mann denkt.',
             question(clause(see, present, pos, pron(2, sg, _), rel(Dg, clause(sleep, present, pos, gap, none))))-'Siehst du den Hund, der schläft?',
             clause(see, present, pos, pron(1, sg, _), pron(3, sg, m))-'Ich sehe ihn.',
             clause(think, present, pos, B, pron(3, sg, m))-'Der Junge denkt an ihn.',
             clause(sleep, present, pos, pron(3, pl, _), none, [pp(with, pron(1, sg, _))])-'Sie schlafen mit mir.',
             clause(see, present, pos, pron(polite, sg, _), Dg)-'Sie sehen den Hund.',
             answer(pos, neg, clause(see, present, pos, B, Dg))-'Doch, der Junge sieht den Hund.' ],
    forall(member(IR-Want, Rows),
           ( ( typology_write(german, IR, T) -> true ; T = none ),
             check(Want, T, Want),
             ( findall(I, typology_read(german, T, I), Is), member(I1, Is), subsumes_term(I1, IR) -> R = read ; R = not_read ),
             atomic_list_concat(['read back: ', Want], Label2),
             check(Label2, R, read) )),
    forall(member(T-Want, [ 'Sie sehen den Hund.'-3,
                            'Der Junge sieht sie.'-2,
                            'Sie schläft.'-1 ]),
           ( findall(I, typology_read(german, T, I), Is), length(Is, N),
             atomic_list_concat([T, ': its readings'], Label),
             check(Label, N, Want) )),
    forall(member(T, [ 'Der Junge sieht keinen Hund nicht.', 'Der Junge sieht kein Hund.',
                       'Der Hund schläft in dem Haus.', 'Der Junge sieht der Hund.',
                       'Der Junge hat gesehen den Hund.', 'Der Hund, den der Junge sieht schläft.' ]),
           ( ( typology_read(german, T, _) -> X = read ; X = refused ),
             atomic_list_concat([T, ' is refused'], Label),
             check(Label, X, refused) )),
    forall(member(F-To-S-Want, [ english-german-'The boy does not see the small dog.'-'Der Junge sieht den kleinen Hund nicht.',
                                 english-german-'The dog that the girl saw sleeps.'-'Der Hund, den das Mädchen sah, schläft.',
                                 english-german-'The girl\'s cat sleeps in the house.'-'Die Katze des Mädchens schläft im Haus.',
                                 german-spanish-'Wen hat das Mädchen gesehen?'-'¿A quién ha visto la niña?',
                                 german-french-'Der Junge sieht den Hund nicht.'-'Le garçon ne voit pas le chien.',
                                 german-italian-'Der Hund, den der Junge sieht, schläft.'-'Il cane che il ragazzo vede dorme.' ]),
           ( ( typology_translate(F, To, S, Out) -> true ; Out = none ),
             atomic_list_concat([F, ' into ', To, ': ', S], Label),
             check(Label, Out, Want) )),
    assertz(ty_case(tiny2, s, nom)),
    assertz(ty_adjective_ending(tiny2, weak, nom, any, sg, e)),
    assertz(ty_declension(tiny2, def, weak)),
    findall(M, ( typology_check(tiny2, Ms), member(M, Ms), M = declension(_) ), M2),
    retractall(ty_case(tiny2, _, _)), retractall(ty_adjective_ending(tiny2, _, _, _, _, _)),
    retractall(ty_declension(tiny2, _, _)),
    check('endings with no declension for an article are missing rows', M2,
          [declension(indef), declension(none)]).

%% ---- the word tables from corpus/vocabulary --------------------------------------

word_tables :-
    section('the word tables from corpus/vocabulary'),
    forall(member(L-Want, [spanish-36000, italian-25000, english-25000]),
           ( aggregate_all(count, ty_noun(L, _, _, _, _, _), Nn),
             aggregate_all(count, ty_adjective(L, _, _, _, _), Na),
             aggregate_all(count, ty_verb(L, _, _, _, _, _), Nv),
             N is Nn + Na + Nv,
             ( N >= Want -> R = enough ; R = N ),
             atomic_list_concat([L, ' has its word tables: ', Want, ' rows or more'], Label),
             check(Label, R, enough) )),
    typology_translate(spanish, english, 'El abogado vio una casa roja.', E1),
    check('Spanish into English with the vocabulary: the hand template''s casa (house) before the vocabulary''s first meaning (home)', E1,
          'The lawyer saw a red house.'),
    typology_translate(spanish, italian, 'Los médicos no comieron las manzanas verdes.', I2),
    check('Spanish into Italian: the plural, the past, the negation rule, agreement', I2,
          'I medici non mangiarono le mele verdi.'),
    typology_translate(english, spanish, 'The farmers carried the heavy boxes.', S3),
    check('English into Spanish: a plural and a past the English endings made', S3,
          'Los labradores llevaron las cajas pesadas.'),
    findall(W, ( member(M-F, [city-plural, day-plural, carry-past, like-past, play-past, eat-past]),
                 ( F == plural -> ty_noun(english, M, _, _, _, W)
                 ; ty_verb(english, M, past, sg, pos, [W]) ) ), Ws),
    check('the English endings, and a past the vocabulary states', Ws,
          [cities, days, carried, liked, played, ate]),
    typology_write(english, clause(eat, present, neg, np(lawyer, pl, def, []), none), E5),
    check('an imported English verb takes the negation rule', E5, 'The lawyers do not eat.'),
    %% The ceiling was 20 000 from 1.20.0; 1.141.0 read the sentence at
    %% 19 997, and 1.142.0 at 20 051 (the checks of a verb that always takes
    %% an object and of a bare infinitive's verbs, asked of every clause).
    statistics(inferences, I0),
    findall(x, typology_read(spanish, 'Los médicos no comieron las manzanas verdes.', _), Rs),
    statistics(inferences, I1),
    Cost is I1 - I0,
    length(Rs, NR),
    ( Cost < 20500 -> Cheap = cheap ; Cheap = Cost ),
    format("   every reading of a sentence over 36 000 rows: ~w readings, ~w inferences~n", [NR, Cost]),
    check('every reading over the full tables costs under 20 500 inferences', Cheap, cheap).

%% The import run again reproduces the committed files byte for byte.
class_topics :-
    section('the topics the vocabularies'' class lines give'),
    typology_topics(np(january, sg, def, []), T1),
    check('a month is about the month and the time', T1, [january, month, time]),
    typology_topics(np(avenue, sg, def, []), T2),
    check('an avenue is about a street and a place', T2, [avenue, place, street]),
    findall(T3, ty_topic(fly, T3), Ts3),
    check('a class word that is also a name gives nothing (mosca, Moscow and a fly)', Ts3, []),
    findall(M4-T4, ( member(M4, [metre, subway]), ty_topic(M4, T4) ), Ts4),
    check('a word of two meanings no other word of its class gives gives none (metro)', Ts4, []),
    findall(T5, ty_topic(time, T5), Ts5),
    check('a meaning is no row of its own topic', Ts5, []),
    typology_translate_text(spanish, english, ['El hombre ve la madrugada.'], E6),
    check('Spanish into English: madrugada alone is the dawn, its first meaning', E6,
          ['The man sees the dawn.']),
    typology_translate_text(spanish, english, ['El hombre ve la hora.', 'El hombre ve la madrugada.'], E7),
    check('Spanish into English: madrugada after an hour is the morning', E7,
          ['The man sees the hour.', 'The man sees the morning.']),
    typology_translate_text(italian, english, ['Il ragazzo vede la piazza.', 'Il ragazzo vede la via.'], E8),
    check('Italian into English: via after a square is the road', E8,
          ['The boy sees the square.', 'The boy sees the road.']),
    typology_translate_text(spanish, english, ['El hombre ve la madrugada en la semana.'], E9),
    check('Spanish into English: madrugada in a week is the morning', E9,
          ['The man sees the morning in the week.']).

reproduced :-
    section('the word tables are what the import writes'),
    scratch(Dir),
    forall(member(L-Base-Files, [spanish-'spanish-words'-['spanish-words'], italian-'italian-words'-['italian-words'],
                                 english-'english-words'-['english-nouns', 'english-verbs', 'english-adjectives',
                                                          'english-adverbs', 'english-names'],
                                 topics-'topics-words'-['topics-words'], template-template-[template]]),
           ( atomic_list_concat([Dir, '/', Base, '.pl'], Fresh),
             with_output_to(string(_), typology_import(L, Fresh)),
             forall(member(B, Files),
                    ( atomic_list_concat([Dir, '/', B, '.pl'], FreshB),
                      read_file_to_codes(FreshB, New),
                      atomic_list_concat(['templates/', B, '.pl'], Committed),
                      read_file_to_codes(Committed, Old),
                      ( New == Old -> R = same ; R = differs ),
                      atomic_list_concat(['templates/', B, '.pl is what typology_import(', L, ') writes'], Label),
                      check(Label, R, same) )) )),
    atomic_list_concat([Dir, '/english-words.pl'], NoWords),
    ( exists_file(NoWords) -> R2 = written ; R2 = none ),
    ( exists_file('templates/english-words.pl') -> R3 = there ; R3 = none ),
    check('every English row has a file of its kind, so no English words file is written', R2-R3, none-none).

%% ---- a language with two orders ---------------------------------------------------

free_order :-
    section('a language that keeps two orders'),
    forall(( member(F, [ty_order(english, clause, _), ty_noun(english, _, _, _, _, _),
                        ty_adjective(english, _, _, _, _), ty_verb(english, _, _, _, _, _),
                        ty_article(english, _, _, _, _), ty_negation(english, _, _, _, _)]),
             call(F) ),
           ( F =.. [P, english|Args], G =.. [P, free|Args], assertz(G) )),
    retractall(ty_order(free, clause, _)),
    assertz(ty_order(free, clause, [s, v, o])),
    assertz(ty_order(free, clause, [o, v, s])),
    assertz(ty_order(free, np, [d, a, n])),
    findall(R, typology_read(free, 'The cat sees the dog.', R), Rs),
    length(Rs, N),
    check('either order is read, so one sentence is two readings', N, 2),
    typology_write(free, clause(see, present, pos, np(cat, sg, def, []), np(dog, sg, def, [])), W),
    check('the first order is the one written', W, 'The cat sees the dog.').

%% ---- what typology_check/2 reports ---------------------------------------------

incomplete :-
    section('typology_check/2 names what a template lacks'),
    retract(ty_verb(free, sleep, past, pl, pos, _)),
    retractall(ty_adjective(free, red, _, _, _)),
    assertz(ty_adjective(free, red, any, sg, red)),
    assertz(ty_order(free, np, [d, n])),
    retractall(ty_noun(free, book, _, _, _, _)),
    assertz(ty_noun(free, book, none, thing, book, books)),
    assertz(ty_before(free, a, [[nonclass]], an, space)),
    typology_check(free, M),
    check('a missing verb form (its negative is still the rule''s), a missing adjective form, an order of the wrong parts, a value no slot takes, a class no row names', M,
          [ bad(ty_before(free, a, [[nonclass]], an, space)),
            bad(ty_noun(free, book, none, thing, book, books)),
            not_an_order(np, [d, n]),
            adjective_form(red, none, pl),
            verb_form(sleep, past, pl, pos) ]).

blank_template :-
    section('the blank template'),
    with_output_to(string(S), typology_template(klingon)),
    split_string(S, "\n", "", Lines),
    include([Line]>>sub_string(Line, 0, _, _, 'ty_order(klingon'), Lines, Orders),
    length(Orders, N),
    check('every order of every level is offered: 6 + 6 + 6 + 2 + 6', N, 26),
    include([Line]>>sub_string(Line, 0, _, _, '%% ty_possessive(klingon'), Lines, Constructions),
    length(Constructions, N2),
    check('and the six orders of a possessor, each a construction''s row', N2, 6),
    %% 1.54.0: every slot the header describes is in one group of the blank
    %% template, once, and every row shape has a description; every row of
    %% code of templates/template.pl, a choice, is a row the check takes.
    ty_template_docs(Docs),
    findall(S1, member(S1-_, Docs), Described0),
    msort(Described0, Described), sort(Described0, DescribedSet),
    check('the header describes each slot once', Described, DescribedSet),
    findall(S2, ( ty_template_group(_, Slots), member(S2, Slots) ), Grouped0),
    msort(Grouped0, Grouped),
    check('the groups hold every slot the header describes, once', Grouped, DescribedSet),
    findall(S3, ( ty_row_shape(Sh), once(sub_atom(Sh, B3, 1, _, '(')), sub_atom(Sh, 0, B3, _, S3) ), Shapes0),
    sort(Shapes0, Shapes), subtract(Shapes, DescribedSet, NoDoc),
    check('every row shape has its description', NoDoc, []),
    ty_hand_rows(template, Rows),
    forall(member(R4, Rows), assertz(R4)),
    typology_check(xx, M4),
    forall(member(R4, Rows), retract(R4)),
    include([X4]>>( X4 = bad(_) ), M4, Bad4),
    check('every row of code of templates/template.pl is a row the check takes', Bad4, []),
    length(Rows, NR4),
    check('the rows of code of the choices', NR4, 99).

%% 1.192.0: `where' and `till' before a clause (`til' read as `till').
where_and_till :-
    section('where, till and til before a clause'),
    forall(member(T-Want-Back, [
               'Leave off where you started.'-sub(where, clause(leave_off, imperative, pos, pron(2, sg, _), none), clause(start, past, pos, pron(2, sg, _), none))-same,
               'Where there\'s a will there\'s a way.'-sub(where, exist(present, pos, np(way, sg, indef, [])), exist(present, pos, np(will, sg, indef, [])))-'There is a way where there is a will.',
               'Wait till I get my hooks on him.'-sub(till, clause(wait, imperative, pos, pron(2, sg, _), none), clause(get, present, pos, pron(1, sg, _), of(pron(1, sg, _), np(hook, pl, def, [])), [pp(on, pron(3, sg, m))]))-same,
               'Shop til you drop.'-sub(till, clause(shop, imperative, pos, pron(2, sg, _), none), clause(drop, present, pos, pron(2, sg, _), none))-'Shop till you drop.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> Back1 = T ; Back1 = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back1) )),
    ( once(typology_read(english, 'Where is she heading.', R2)) -> true ; R2 = none ),
    check('a question of where is no subordinate clause', R2, none).

%% 1.193.0: `more' and `less' before `than' and a clause, `less than' before
%% a noun phrase, `one hundred' an article.
than_clauses :-
    section('more and less than a clause, and than a noun phrase'),
    forall(member(T-Want, [
               'He drank more than she did.'-clause(drink, past, pos, pron(3, sg, m), none, [adv(more), pp(than, cl(echo(clause(_, past, pos, pron(3, sg, f), none, []))))]),
               'We export less than we import.'-clause(export, present, pos, pron(1, pl, _), none, [adv(less), pp(than, cl(clause(import, present, pos, pron(1, pl, _), none, [])))]),
               'They offer more than one hundred channels.'-clause(offer, present, pos, pron(3, pl, _), more_than(np(channel, pl, one_hundred, []))),
               'The strike lasted more than a month before it was settled.'-sub(before, clause(last, past, pos, np(strike, sg, def, []), more_than(np(month, sg, indef, []))), copula(past, pos, pron(3, sg, n), adj([settled]))),
               'The course was less than a mile.'-copula(past, pos, np(course, sg, def, []), less_than(np(mile, sg, indef, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).

near_and_participles :-
    section('near as an adverb and a verb, a front as before a noun, a participle after an adverb'),
    forall(member(T-Want, [
               'Do not shoot until they come near.'-sub(until, clause(shoot, imperative, neg, pron(2, sg, _), none), clause(come, present, pos, pron(3, pl, _), none, [adv(near)])),
               'The ship sailed near.'-clause(sail, past, pos, np(ship, sg, def, []), none, [adv(near)]),
               'They neared the town.'-clause(near, past, pos, pron(3, pl, _), np(town, sg, def, [])),
               'A heavily constructed car.'-phrase(np(car, sg, indef, [adv(heavily, constructed)])),
               'Glacially deposited material.'-phrase(np(material, sg, mass, [adv(glacially, deposited)])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'As the wedding day drew near.', R2)) -> true ; R2 = none ),
    ( once(typology_read(english, 'As the day drew near she grew nervous.', R4)) -> true ; R4 = none ),
    ( R4 = sub(as, clause(grow, past, pos, pron(3, sg, f), sc(adj([nervous]))), clause(draw, past, pos, np(day, sg, def, []), none, [adv(near)])) -> V4 = yes ; V4 = R4 ),
    check('English, the first reading: As the day drew near she grew nervous.', V4, yes),
    ( R4 \== none, typology_write(english, R4, W4) -> true ; W4 = none ),
    check('written with the main clause first', W4, 'She grew nervous as the day drew near.'),
    check('a front as before a noun is no front: As the wedding day drew near.', R2, none),
    ( typology_write(english, sub(as, none, clause(draw, past, pos, np(day, sg, def, [n(wedding)]), none, [adv(near)])), W3) -> true ; W3 = none ),
    check('a subordinate clause alone, written', W3, 'As the wedding day drew near.').

unsaid_before_sub :-
    section('a clause with no subject before a subordinate clause'),
    forall(member(T-Want, [
               'Tripped when he stepped backward.'-sub(when, clause(trip, past, pos, pron(3, sg, zero), none), clause(step, past, pos, pron(3, sg, m), none, [adv(backward)])),
               'Arrived long before he was expected.'-sub(before, clause(arrive, past, pos, pron(3, sg, zero), none, [adv(long)]), copula(past, pos, pron(3, sg, m), adj([expected]))),
               'Left before he came.'-sub(before, clause(leave, past, pos, pron(3, sg, zero), none), clause(come, past, pos, pron(3, sg, m), none)) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'Wondered if she could ever be untidy.', R2)) -> true ; R2 = none ),
    ( R2 = clause(wonder, past, pos, pron(3, sg, zero), q(_)) -> V2 = yes ; V2 = R2 ),
    check('a verb that takes a question keeps it as its object', V2, yes),
    ( once(typology_read(english, 'Let\'s stock coffee as long as prices are low.', R3)) -> true ; R3 = none ),
    check('no past of let with no subject', R3, none).

%% Since 1.195.0 `have got' is read as `have' (ty_read_as/3), and written so.
have_got :-
    section('have got read as have'),
    forall(member(T-Want-Back, [
               'He\'s got the fidgets.'-clause(have, present, pos, pron(3, sg, m), np(fidget, pl, def, []))-'He has the fidgets.',
               'He has got the fidgets.'-clause(have, present, pos, pron(3, sg, m), np(fidget, pl, def, []))-'He has the fidgets.',
               'This thing has got to end.'-clause(have, present, pos, np(thing, sg, this, []), inf(end, none))-'This thing has to end.',
               'You haven\'t got the heart for baseball.'-clause(have, present, neg, pron(2, sg, _), np(heart, sg, def, []), [pp(for, np(baseball, sg, mass, []))])-'You do not have the heart for baseball.',
               'They have not got a car.'-clause(have, present, neg, pron(3, pl, _), np(car, sg, indef, []))-'They do not have a car.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Back) )),
    ( once(typology_read(english, 'He\'s been dry for ten years.', R2)) -> true ; R2 = none ),
    ( R2 = copula(perfect, pos, pron(3, sg, m), _) -> V2 = yes ; V2 = R2 ),
    ( once(typology_read(english, 'He\'s not a friend, he\'s an infliction.', R3)) -> true ; R3 = none ),
    ( R3 = and([copula(present, neg, pron(3, sg, m), _), _]) -> V3 = yes ; V3 = R3 ),
    check('a short form before not and no got is still the copula', V3, yes),
    check('a short form before been is still the perfect', V2, yes).

%% Since 1.195.0 an adjective of ty_adjective_list(english, tough, _) takes
%% an infinitive whose object is the copula's subject, inf(V, gap), and an
%% adjective an adverb grades takes an infinitive after `it'.
tough_infinitives :-
    section('an adjective whose infinitive\'s object is the subject, a graded adjective after it, either before or, debate and a question'),
    forall(member(T-Want, [
               'Problems are difficult to solve.'-copula(present, pos, np(problem, pl, indef, []), adj([ap(difficult, inf(solve, gap))])),
               'A common remedy is uncommonly difficult to find.'-copula(present, pos, np(remedy, sg, indef, [common]), adj([ap(adv(uncommonly, difficult), inf(find, gap))])),
               'The book is easy to read.'-copula(present, pos, np(book, sg, def, []), adj([ap(easy, inf(read, gap))])),
               'It is very difficult to solve problems.'-copula(present, pos, pron(3, sg, n), adj([ap(adv(very, difficult), inf(solve, np(problem, pl, indef, [])))])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'He is glad to help.', R2)) -> true ; R2 = none ),
    check('an adjective of no such row keeps its subject\'s infinitive', R2, copula(present, pos, pron(3, sg, m), adj([ap(glad, inf(help, none))]))),
    ( once(typology_read(english, 'She wanted either favor or despite.', R3)) -> true ; R3 = none ),
    check('either before noun phrases joined by or', R3, clause(want, past, pos, pron(3, sg, f), or([np(favor, sg, mass, []), np(despite, sg, mass, [])]))),
    ( R3 \== none, typology_write(english, R3, W3) -> true ; W3 = none ),
    check('either is not written', W3, 'She wanted favor or despite.'),
    ( once(typology_read(english, 'They debated whether nature was more important.', R4)) -> true ; R4 = none ),
    ( R4 = clause(debate, past, pos, _, q(_)) -> V4 = yes ; V4 = R4 ),
    check('debate takes a question', V4, yes).

%% Since 1.195.0 a read begins with no adposition left after a passive: a
%% write of pp(Prep, strand) set '$ty_strand' on, and every read after it
%% in the same process read a passive only with an adposition left after
%% it.
strand_reset :-
    section('a read after a written passive with an adposition left after it'),
    ( once(typology_read(english, 'This money had been queerly come by.', R1)) -> true ; R1 = none ),
    ( R1 \== none, once(typology_write(english, R1, W1)) -> true ; W1 = none ),
    check('a passive with an adposition left after it, written', W1, 'This money had been come queerly by.'),
    ( once(typology_read(english, 'The pass was fumbled.', R2)) -> true ; R2 = none ),
    check('a passive read after it', R2, clause(fumble, pass(past), pos, np(pass, sg, def, []), none)),
    ( once(typology_read(english, W1, R3)) -> true ; R3 = none ),
    check('the written words read back', R3, R1).

%% Since 1.196.0 `even' is an adjective between a determiner and a noun
%% (in the participle adjective's chance), `act', `continue', `lie' and
%% `sit' are linking verbs, `doubtful' takes a clause of `that', `raring'
%% an infinitive, and a silent `e' before `ly' is no syllable of a short
%% adjective (`the loneliest night').
even_and_linking :-
    section('even after a determiner, four linking verbs, doubtful, raring, loneliest, under as a particle, a person and a clause, a plural noun first, a modal word, a gerund after continue'),
    forall(member(T-Want, [
               'An even floor.'-phrase(np(floor, sg, indef, [even])),
               'Nothing disturbed her ways\' even tenor.'-clause(disturb, past, pos, qp(no, thing), of(of(pron(3, sg, f), np(way, pl, def, [])), np(tenor, sg, def, [even]))),
               'Even children know this.'-clause(know, present, pos, even(np(child, pl, indef, [])), qp(this, thing)),
               'He acted believably sincere.'-clause(act, past, pos, pron(3, sg, m), sc(adj([adv(believably, sincere)]))),
               'The popularity continued unabated.'-clause(continue, past, pos, np(popularity, sg, def, []), sc(adj([unabated]))),
               'He sat upright.'-clause(sit, past, pos, pron(3, sg, m), sc(adj([upright]))),
               'He acted quickly.'-clause(act, past, pos, pron(3, sg, m), none, [adv(quickly)]),
               'They were doubtful that the cord would hold.'-copula(past, pos, pron(3, pl, _), adj([ap(doubtful, that(clause(hold, conditional, pos, np(cord, sg, def, []), none, [])))])),
               'Raring to go.'-phrase(adj([ap(raring, inf(go, none))])),
               'The loneliest night.'-phrase(np(night, sg, def, [adv(most, lonely)])),
               'Their competitors went under.'-clause(go_under, past, pos, of(pron(3, pl, _), np(competitor, pl, def, [])), none),
               'The boat went under the bridge.'-clause(go, past, pos, np(boat, sg, def, []), none, [pp(under, np(bridge, sg, def, []))]),
               'He told me that she was here.'-clause(tell, past, pos, pron(3, sg, m), io(pron(1, sg, _), that(copula(past, pos, pron(3, sg, f), adj([here]))))),
               'He told me whether she came.'-clause(tell, past, pos, pron(3, sg, m), io(pron(1, sg, _), q(clause(come, past, pos, pron(3, sg, f), none, [])))),
               'He told her the truth.'-clause(tell, past, pos, pron(3, sg, m), io(pron(3, sg, f), np(truth, sg, def, []))),
               'Acts contrary to our code.'-phrase(np(act, pl, indef, [ap(contrary, pp(to, of(pron(1, pl, _), np(code, sg, def, []))))])),
               'Experiences new to him.'-phrase(np(experience, pl, indef, [ap(new, pp(to, pron(3, sg, m)))])),
               'Thanks heaps.'-clause(thank, present, pos, pron(3, sg, zero), np(heap, pl, indef, [])),
               'Likes a drink before dinner.'-clause(like, present, pos, pron(3, sg, zero), np(drink, sg, indef, []), [pp(before, np(dinner, sg, mass, []))]),
               'This will hurt the patient.'-clause(hurt, future, pos, qp(this, thing), np(patient, sg, def, [])),
               'The sea may displace the ship.'-clause(displace, modal(may), pos, np(sea, sg, def, []), np(ship, sg, def, [])),
               'He can roam the neighborhood at will.'-clause(roam, modal(can), pos, pron(3, sg, m), np(neighborhood, sg, def, []), [pp(at, np(will, sg, mass, []))]),
               'They continued living.'-clause(continue, past, pos, pron(3, pl, _), ger(live, none, [])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).

counts_and_subjects :-
    section('an ordinal and every before a number, an infinitive as a subject, do with an adverb, neither and nor, a graded adjective with a clause'),
    forall(member(T-Want, [
               'The last few days.'-phrase(np(day, pl, def, [last, few])),
               'The first two chapters were dull.'-copula(past, pos, np(chapter, pl, def, [first, two]), adj([dull])),
               'Every two weeks.'-phrase(np(week, pl, every, [two])),
               'We rehearsed frenziedly the last few days before the premiere.'-clause(rehearse, past, pos, pron(1, pl, _), none, [adv(frenziedly), time(np(day, pl, def, [last, few])), pp(before, np(premiere, sg, def, []))]),
               'To err is human.'-copula(present, pos, inf(err, none), adj([human])),
               'To ask at that time was rude.'-copula(past, pos, inf(ask, none, [pp(at, np(time, sg, that, []))]), adj([rude])),
               'She does well.'-clause(do, present, pos, pron(3, sg, f), none, [adv(well)]),
               'She did okay.'-clause(do, past, pos, pron(3, sg, f), none, [adv(okay)]),
               'Children should do well by their parents.'-clause(do_well_by, modal(should), pos, np(child, pl, indef, []), of(pron(3, pl, _), np(parent, pl, def, []))),
               'She wanted neither favor nor despite.'-clause(want, past, pos, pron(3, sg, f), nor([np(favor, sg, mass, []), np(despite, sg, mass, [])])),
               'He spoke neither loudly nor softly.'-clause(speak, past, pos, pron(3, sg, m), none, [adv(nor([loudly, softly]))]),
               'He is neither tall nor short.'-copula(present, pos, pron(3, sg, m), adj([nor([tall, short])])),
               'It was clearly apparent that I had interrupted a scene.'-copula(past, pos, pron(3, sg, n), adj([ap(adv(clearly, apparent), that(clause(interrupt, pluperfect, pos, pron(1, sg, _), np(scene, sg, indef, []), [])))])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    forall(member(T3, ['Every weeks.', 'He does.']),
           ( ( once(typology_read(english, T3, R3)) -> true ; R3 = none ),
             atomic_list_concat(['no reading: ', T3], Label3),
             check(Label3, R3, none) )).

pronouns_and_participles :-
    section('a quantifier pronoun after of, an adverb before an existence\'s copula, drive with a complement, do with an adverb in -ly, a participle of a verb only WordNet has'),
    forall(member(T-Want, [
               'He wanted to feel a part of something bigger than himself.'-clause(want, past, pos, pron(3, sg, m), inf(feel, oc(of(qp(some, thing), np(part, sg, indef, [])), adj([ap(adv(more, big), pp(than, refl(pron(3, sg, m))))])))),
               'His constant moralizing drove me mad.'-clause(drive, past, pos, of(pron(3, sg, m), np(moralizing, sg, def, [constant])), oc(pron(1, sg, _), adj([mad]))),
               'He did splendidly in the exam.'-clause(do, past, pos, pron(3, sg, m), none, [adv(splendidly), pp(in, np(exam, sg, def, []))]),
               'A dizzying pace.'-phrase(np(pace, sg, indef, [dizzying])),
               'Gently pattering rain.'-phrase(np(rain, sg, mass, [adv(gently, pattering)])),
               'Embargoed publications.'-phrase(np(publication, pl, indef, [embargoed])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'The end of everything.', R0)) -> true ; R0 = none ),
    ( R0 = phrase(of(qp(every, thing), np(end, sg, def, []))) -> V0 = yes ; V0 = R0 ),
    check('English, a quantifier pronoun after of: The end of everything.', V0, yes),
    ( R0 \== none, typology_write(english, R0, W0) -> true ; W0 = none ),
    check('English, written with the possessor\'s suffix: The end of everything.', W0, 'Everything\'s end.'),
    ( once(typology_read(english, 'There never was such a time.', R1)) -> true ; R1 = none ),
    ( R1 = exist(past, pos, adv(never, such(np(time, sg, indef, [])))) -> V1 = yes ; V1 = R1 ),
    check('English, an adverb before an existence\'s copula: There never was such a time.', V1, yes),
    ( once(typology_read(english, 'The interplay of these conjoined yet opposed factors.', R2)) -> true ; R2 = none ),
    ( R2 = phrase(_) -> V2 = yes ; V2 = R2 ),
    check('English, `of these\' is no quantifier pronoun\'s possessor: The interplay of these conjoined yet opposed factors.', V2, yes),
    ( once(typology_read(english, 'Keep food for a week in the pantry.', R3)) -> true ; R3 = none ),
    ( R3 = clause(keep, imperative, pos, _, np(food, sg, mass, []), _) -> V3 = yes ; V3 = R3 ),
    check('English, keep is no linking verb: Keep food for a week in the pantry.', V3, yes).

particles_and_plurals :-
    section('a time phrase of a length, bolt before an adjective, a particle an adposition after an object, a door of measure, no time a measure takes before a measure word, a compound plural in -ves, cattle, a verb with its e, the number of you in a refusal, no WordNet noun of an adverb after a noun'),
    forall(member(T-Want, [
               'He waited a long time.'-clause(wait, past, pos, pron(3, sg, m), none, [time(np(time, sg, indef, [long]))]),
               'He waited two hours.'-clause(wait, past, pos, pron(3, sg, m), none, [time(np(hour, pl, two, []))]),
               'He sat bolt upright.'-clause(sit, past, pos, pron(3, sg, m), sc(adj([adv(bolt, upright)]))),
               'An incautious step sent her headlong down the stairs.'-clause(send, past, pos, np(step, sg, indef, [incautious]), pron(3, sg, f), [adv(headlong), pp(down, np(stairs, sg, def, []))]),
               'She lives two doors away.'-clause(live, present, pos, pron(3, sg, f), none, [meas(away, np(door, pl, two, []))]),
               'Her parents had died four years earlier.'-clause(die, pluperfect, pos, of(pron(3, sg, f), np(parent, pl, def, [])), none, [meas(earlier, np(year, pl, four, []))]),
               'He worked all day long.'-clause(work, past, pos, pron(3, sg, m), none, [time(np(day, sg, all, [])), adv(long)]),
               'They chipped off bark to mark the trail with blazes.'-clause(chip_off, past, pos, pron(3, pl, _), np(bark, sg, mass, []), [inf(mark, np(trail, sg, def, []), [pp(with, np(blaze, pl, indef, []))])]),
               'They used to drive the cattle across the open range every spring.'-clause(use, past, pos, pron(3, pl, _), inf(drive, np(cattle, sg, def, []), [pp(across, np(range, sg, def, [open]))]), [time(np(spring, sg, every, []))]),
               'He gave up the fight.'-clause(give_up, past, pos, pron(3, sg, m), np(fight, sg, def, [])),
               'The bookshelves were full.'-copula(past, pos, np(bookshelf, pl, def, []), adj([full])),
               'He realized his mistake.'-clause(realize, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(mistake, sg, def, []))) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( typology_write(english, phrase(np(cattle, pl, so_many, [])), W1) -> true ; W1 = none ),
    check('English, cattle is its own plural: So many cattle.', W1, 'So many cattle.'),
    ( typology_write(english, phrase(np(housewife, pl, indef, [])), W2) -> true ; W2 = none ),
    check('English, a compound of wife takes -ves: Housewives.', W2, 'Housewives.'),
    ( once(typology:ty_verb_in(english, graz, _, _)) -> A3 = left ; A3 = none ),
    check('English, no verb graz beside graze', A3, none),
    typology:ty_you_fold(clause(bracket, imperative, pos, pron(2, sg, _), np(bookshelf, pl, indef, [])), F1),
    typology:ty_you_fold(clause(bracket, imperative, pos, pron(2, pl, _), np(bookshelf, pl, indef, [])), F2),
    ( F1 =@= F2 -> V4 = yes ; V4 = no ),
    check('a refused command of you singular refuses the plural: the number of you folded', V4, yes),
    ( once(typology_read(english, 'The ball far is red.', R5)) -> true ; R5 = none ),
    check('English, an adverb\'s word is no WordNet noun after a noun\'s word: The ball far is red.', R5, none).

%% 1.202.0: a grading run of two words before an adjective, one adverb for
%% every chance of the read; an adjective a noun's row has too only where
%% SemCor ranks it higher as an adjective; two phrase adverbs WordNet has
%% none of.
grading_runs :-
    section('more than, less than, far from and anything but before an adjective, far from home, straight out'),
    forall(member(T-Want, [
               'It was more than dubitable.'-copula(past, pos, pron(3, sg, n), adj([adv(more_than, dubitable)])),
               'He was less than happy.'-copula(past, pos, pron(3, sg, m), adj([adv(less_than, happy)])),
               'The room was far from clean.'-copula(past, pos, np(room, sg, def, []), adj([adv(far_from, clean)])),
               'The room was anything but tidy.'-copula(past, pos, np(room, sg, def, []), adj([adv(anything_but, tidy)])),
               'He was far from home.'-copula(past, pos, pron(3, sg, m), adj([ap(far, pp(from, np(home, sg, mass, [])))])),
               'A far from peaceful evening.'-phrase(np(evening, sg, indef, [adv(far_from, peaceful)])),
               'He was more than happy to help.'-copula(past, pos, pron(3, sg, m), adj([ap(adv(more_than, happy), inf(help, none))])),
               'It was more than doubtful whether the friend was influential.'-copula(past, pos, pron(3, sg, n), adj([ap(adv(more_than, doubtful), q(copula(past, pos, np(friend, sg, def, []), adj([influential]))))])),
               'Hot summer pavements are anything but kind to the feet.'-copula(present, pos, np(pavement, pl, indef, [hot, n(summer)]), adj([ap(adv(anything_but, kind), pp(to, np(foot, pl, def, [])))])),
               'There is more than an echo of Rousseau.'-exist(present, pos, more_than(of(name('Rousseau'), np(echo, sg, indef, [])))),
               'He told me straight out.'-clause(tell, past, pos, pron(3, sg, m), pron(1, sg, _), [adv(straight_out)]),
               'He wore his socks wrong side out.'-clause(wear, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(sock, pl, def, [])), [adv(wrong_side_out)]) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).

other_than_and_cold_turkey :-
    section('other than as an adposition, cold turkey as a phrase adverb, a phrase adverb first, out and tenacious before an infinitive'),
    forall(member(T-Want, [
               'There is no way out other than the fire escape.'-exist(present, pos, np_pp(np(way_out, sg, no, []), pp(other_than, np(escape, sg, def, [n(fire)])))),
               'Nothing other than money matters.'-clause(matter, present, pos, np_pp(qp(no, thing), pp(other_than, np(money, sg, mass, []))), none),
               'He stopped cold turkey.'-clause(stop, past, pos, pron(3, sg, m), none, [adv(cold_turkey)]),
               'He is out to win.'-copula(present, pos, pron(3, sg, m), adj([ap(out, inf(win, none))])),
               'He was tenacious to hold it.'-copula(past, pos, pron(3, sg, m), adj([ap(tenacious, inf(hold, pron(3, sg, n)))])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'Of course, he was late.', R1)) -> true ; R1 = none ),
    check('English, a phrase adverb first: Of course, he was late.', R1, copula(past, pos, pron(3, sg, m), adj([adv(of_course, late)]))),
    ( R1 \== none, typology_write(english, R1, W1) -> true ; W1 = none ),
    check('English, written: Of course, he was late.', W1, 'He was of course late.').

own_and_numbers :-
    section('on her own, a passive with an adjective of eat, most and whatever before a noun, an adjective with its infinitive after a noun, a question after of, a number alone, no as a noun'),
    forall(member(T-Want, [
               'She lives on her own.'-clause(live, present, pos, pron(3, sg, f), none, [adv(on_her_own)]),
               'The meat is eaten raw.'-clause(eat, pass(present), pos, np(meat, sg, def, []), oc(adj([raw]))),
               'Most water is clean.'-copula(present, pos, np(water, sg, most, []), adj([clean])),
               'A mind tenacious to hold it.'-phrase(np(mind, sg, indef, [ap(tenacious, inf(hold, pron(3, sg, n)))])),
               'Say what comes uppermost.'-clause(say, imperative, pos, pron(2, sg, _), q(clause(come, present, pos, wh(what), none, [adv(uppermost)]))),
               'Only indistinct notions of what to do.'-phrase(np_pp(np(notion, pl, indef, [only, indistinct]), pp(of, q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what), []))))),
               'The binary number system has two as its base.'-clause(have, present, pos, np(system, sg, def, [binary, n(number)]), np(two, sg, mass, []), [pp(as, of(pron(3, sg, n), np(base, sg, def, [])))]),
               'He retired at fifty.'-clause(retire, past, pos, pron(3, sg, m), none, [pp(at, np(fifty, sg, mass, []))]),
               'Tee two pipes.'-clause(tee, imperative, pos, pron(2, sg, _), np(pipe, pl, two, [])),
               'He is one hell of a jumper.'-copula(present, pos, pron(3, sg, m), np(jumper, sg, one_hell_of_a, [])),
               'His no was loud and clear.'-copula(past, pos, of(pron(3, sg, m), np(no, sg, def, [])), adj([loud, clear])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( typology_write(english, phrase(but([np(dog, sg, indef, []), np(cat, sg, indef, [])])), W1) -> true ; W1 = none ),
    check('English, noun phrases joined by but, written', W1, 'A dog but a cat.'),
    ( once(typology_read(english, 'She is no more.', R2)) -> true ; R2 = none ),
    check('English, no is no noun before more: She is no more.', R2, none).

joined_and_rather :-
    section('verbs joined before a subordinate clause, rather than between predicates, as and an adjective, joined adjectives before an infinitive, a denied adjective after a noun, number words kept apart'),
    forall(member(T-Want, [
               'He huffed and puffed as he made his way up the mountain.'-sub(as, and([clause(huff, past, pos, pron(3, sg, m), none), clause(puff, past, pos, same, none)]), clause(make, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(way, sg, def, [])), [pp(up, np(mountain, sg, def, []))])),
               'The chair was a symbol rather than an article.'-copula(past, pos, np(chair, sg, def, []), rather([np(symbol, sg, indef, []), np(article, sg, indef, [])])),
               'He was regarded as unfit for service.'-clause(regard, pass(past), pos, pron(3, sg, m), none, [pp(as, adj([ap(unfit, pp(for, np(service, sg, mass, [])))]))]),
               'Either too old or too young to work.'-phrase(adj([ap(either([adv(too, old), adv(too, young)]), inf(work, none))])),
               'He got down on all fours.'-clause(get_down, past, pos, pron(3, sg, m), none, [adv(on_all_fours)]),
               'The umpire called it a no ball.'-clause(call, past, pos, np(umpire, sg, def, []), oc(pron(3, sg, n), np(no_ball, sg, indef, []))),
               'He has a two and a three.'-clause(have, present, pos, pron(3, sg, m), and([np(two, sg, indef, []), np(three, sg, indef, [])])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( typology_write(english, phrase(np(mind, sg, indef, [ap(adv(not, gifted), inf(discover, np(truth, sg, mass, [])))])), W1) -> true ; W1 = none ),
    check('English, an adjective denied with its infinitive after a noun, written', W1, 'A mind not gifted to discover truth.'),
    ( once(typology_read(english, 'We had a word or two about it.', R2)) -> true ; R2 = none ),
    check('English, a number word takes no article shared with another noun: We had a word or two about it.', R2, none).

have_and_if :-
    section('have with an object complement, an adverb as that complement, adjectives joined by if, as long as kept, hereof, one day as a time'),
    forall(member(T-Want, [
               'She has the door open.'-clause(have, present, pos, pron(3, sg, f), oc(np(door, sg, def, []), adj([open]))),
               'Having one\'s hackles up.'-phrase(ger(have, oc(of(pron(3, sg, zero), np(hackle, pl, def, [])), adj([up])), [])),
               'Pretty if not actually beautiful.'-phrase(adj([if([pretty, adv(not, adv(actually, beautiful))])])),
               'They played as long as it was light.'-sub(as_long_as, clause(play, past, pos, pron(3, pl, _), none), copula(past, pos, pron(3, sg, n), adj([light]))),
               'Breathing air fouled and darkened with factory soot.'-and([clause(foul, past, pos, np(air, sg, mass, [breathing]), none), clause(darken, past, pos, same, none, [pp(with, np(soot, sg, mass, [n(factory)]))])]) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'The solution hereof is easy.', R1)) -> true ; R1 = none ),
    check('English, hereof read as of it', R1, copula(present, pos, np_pp(np(solution, sg, def, []), pp(of, pron(3, sg, n))), adj([easy]))),
    ( typology_write(english, clause(decide, past, pos, pron(1, sg, _), inf(see, pron(3, sg, m)), [time(np(day, sg, one, []))]), W2) -> true ; W2 = none ),
    check('English, one day as a time, written', W2, 'I decided to see him one day.').

degree_and_joined_infinitives :-
    section('a question of degree, how much of a subject, two questions joined, two infinitives joined, lock up, see as a chance noun'),
    forall(member(T-Want, [
               'I wonder how tall he is.'-clause(wonder, present, pos, pron(1, sg, _), q(copula(present, pos, pron(3, sg, m), adj([adv(how, tall)])))),
               'I know how much of the money went.'-clause(know, present, pos, pron(1, sg, _), q(clause(go, past, pos, part(wh(how_much), np(money, sg, def, [])), none, []))),
               'I know what is fact and what is fiction.'-clause(know, present, pos, pron(1, sg, _), and([q(copula(present, pos, wh(what), np(fact, sg, mass, []))), q(copula(present, pos, wh(what), np(fiction, sg, mass, [])))])),
               'He has to eat and sleep.'-clause(have, present, pos, pron(3, sg, m), and([inf(eat, none), inf(sleep, none)])),
               'He has to lock up.'-clause(have, present, pos, pron(3, sg, m), inf(lock_up, none)),
               'An archiepiscopal see.'-phrase(np(see, sg, indef, [archiepiscopal])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).

operators_and_old_words :-
    section('minus and plus between two numbers, a number before equals, thou, thee, shalt, a word without its space, an interjection alone, fair play and turn about'),
    forall(member(T-Want-Said, [
               'Four minus three.'-phrase(np_pp(np(four, sg, mass, []), pp(minus, np(three, sg, mass, []))))-'Four minus three.',
               'Four plus three equals seven.'-clause(equal, present, pos, np_pp(np(four, sg, mass, []), pp(plus, np(three, sg, mass, []))), np(seven, sg, mass, []))-'Four plus three equals seven.',
               'The price minus the tax is high.'-copula(present, pos, np_pp(np(price, sg, def, []), pp(minus, np(tax, sg, def, []))), adj([high]))-'The price minus the tax is high.',
               'Thou shalt not kill.'-clause(kill, modal(shall), neg, pron(2, sg, _), none)-'You shall not kill.',
               'The boat wasset adrift.'-clause(set, pass(past), pos, np(boat, sg, def, []), oc(adj([adrift])))-'The boat was set adrift.',
               'What the devil.'-intj(what_the_devil, none)-'What the devil.',
               'Alas.'-intj(alas, none)-'Alas.',
               'Turn about is fair play.'-copula(present, pos, np(turn_about, sg, mass, []), np(fair_play, sg, mass, []))-'Turn about is fair play.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Said) )),
    %% `four times' is no phrase adverb before a number's word (since
    %% 1.226.0 `times' is the number adposition there: number_operators/0)
    ( once(typology_read(english, 'Four times three equals twelve.', R2)) -> true ; R2 = none ),
    check('English, no reading of four_times before a number: Four times three equals twelve.', R2,
          clause(equal, present, pos, np_pp(np(four, sg, mass, []), pp(times, np(three, sg, mass, []))), np(twelve, sg, mass, []))),
    %% a number's word written before `minus' and `equals' (since 1.227.0
    %% `one' reads there too: number_one/0)
    ( typology_write(english, clause(equal, present, pos, np_pp(np(four, sg, mass, []), pp(minus, np(three, sg, mass, []))), np(one, sg, mass, [])), W3) -> true ; W3 = none ),
    check('English, written: Four minus three equals one.', W3, 'Four minus three equals one.').

%% Since 1.226.0: `times' and `divided by' between two number's words, the
%% teens, the decades past fifty, zero and a decade and a unit joined by a
%% hyphen; `three times a day' and `divided by the river' as they read.
number_operators :-
    section('times and divided by between two numbers, the teens, the decades, zero, thirty-five'),
    forall(member(T-Want-Said, [
               'Two times three is six.'-copula(present, pos, np_pp(np(two, sg, mass, []), pp(times, np(three, sg, mass, []))), np(six, sg, mass, []))-'Two times three is six.',
               'Ten divided by two is five.'-copula(present, pos, np_pp(np(ten, sg, mass, []), pp(divided_by, np(two, sg, mass, []))), np(five, sg, mass, []))-'Ten divided by two is five.',
               'What is two plus three times four?'-question(copula(present, pos, np_pp(np(two, sg, mass, []), pp(plus, np_pp(np(three, sg, mass, []), pp(times, np(four, sg, mass, []))))), wh(what)))-'What is two plus three times four?',
               'What is ten times thirteen?'-question(copula(present, pos, np_pp(np(ten, sg, mass, []), pp(times, np(thirteen, sg, mass, []))), wh(what)))-'What is ten times thirteen?',
               'What is ten divided by zero?'-question(copula(present, pos, np_pp(np(ten, sg, mass, []), pp(divided_by, np(zero, sg, mass, []))), wh(what)))-'What is ten divided by zero?',
               'What is seven plus thirty-five?'-question(copula(present, pos, np_pp(np(seven, sg, mass, []), pp(plus, np('thirty-five', sg, mass, []))), wh(what)))-'What is seven plus thirty-five?',
               'What is nineteen plus nineteen?'-question(copula(present, pos, np_pp(np(nineteen, sg, mass, []), pp(plus, np(nineteen, sg, mass, []))), wh(what)))-'What is nineteen plus nineteen?',
               'What is seventy-eight minus two?'-question(copula(present, pos, np_pp(np('seventy-eight', sg, mass, []), pp(minus, np(two, sg, mass, []))), wh(what)))-'What is seventy-eight minus two?',
               'What is ninety minus ten?'-question(copula(present, pos, np_pp(np(ninety, sg, mass, []), pp(minus, np(ten, sg, mass, []))), wh(what)))-'What is ninety minus ten?',
               'He eats three times a day.'-clause(eat, present, pos, pron(3, sg, m), none, [time(np(time, pl, three, [])), time(np(day, sg, indef, []))])-'He eats three times a day.',
               'The land was divided by the river.'-clause(divide, pass(past), pos, np(land, sg, def, []), none, [pp(by, np(river, sg, def, []))])-'The land was divided by the river.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Said) )),
    yes_no(typology_meaning(english, adposition, divided_by), M1),
    check('English, divided_by is an adposition\'s meaning (level 2 asks it)', M1, yes).

%% Since 1.227.0: `one' a number next to an arithmetic word; its other
%% readings as they were.
number_one :-
    section('one as a number next to minus, plus, equals, times or divided by'),
    forall(member(T-Want-Said, [
               'What is one plus two?'-question(copula(present, pos, np_pp(np(one, sg, mass, []), pp(plus, np(two, sg, mass, []))), wh(what)))-'What is one plus two?',
               'Four minus three equals one.'-clause(equal, present, pos, np_pp(np(four, sg, mass, []), pp(minus, np(three, sg, mass, []))), np(one, sg, mass, []))-'Four minus three equals one.',
               'One plus one is two.'-copula(present, pos, np_pp(np(one, sg, mass, []), pp(plus, np(one, sg, mass, []))), np(two, sg, mass, []))-'One plus one is two.',
               'What is ninety-nine plus one?'-question(copula(present, pos, np_pp(np('ninety-nine', sg, mass, []), pp(plus, np(one, sg, mass, []))), wh(what)))-'What is ninety-nine plus one?',
               'What is ten divided by one?'-question(copula(present, pos, np_pp(np(ten, sg, mass, []), pp(divided_by, np(one, sg, mass, []))), wh(what)))-'What is ten divided by one?',
               'One times one is one.'-copula(present, pos, np_pp(np(one, sg, mass, []), pp(times, np(one, sg, mass, []))), np(one, sg, mass, []))-'One times one is one.',
               'One of the boys left.'-clause(leave, past, pos, part(one, np(boy, pl, def, [])), none)-'One of the boys left.',
               'They left one by one.'-clause(leave, past, pos, pron(3, pl, _), none, [adv(one_by_one)])-'They left one by one.',
               'He is the one.'-copula(present, pos, pron(3, sg, m), np(one, sg, def, []))-'He is the one.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Said) )).

last_lines :-
    section('more and less alone, get and strike with an adjective, a word\'s own -ing base, ever before a verb, a noun\'s word before than, a gap in a copula\'s adposition phrase, before at the end, a phrasal participle after a noun, anyway you can, a little no object, whatever'),
    forall(member(T-Want-Said, [
               'The architect has a theory that more is less.'-clause(have, present, pos, np(architect, sg, def, []), np_pp(np(theory, sg, indef, []), that(copula(present, pos, qp(more, thing), qp(less, thing)))))-'The architect has a theory that more is less.',
               'More beautiful.'-phrase(adj([adv(more, beautiful)]))-'More beautiful.',
               'The antihistamine made her feel more comfortable.'-clause(make, past, pos, np(antihistamine, sg, def, []), clause(feel, infinitive, pos, pron(3, sg, f), sc(adj([adv(more, comfortable)]))))-'The antihistamine made her feel more comfortable.',
               'Get it done anyway you can.'-clause(get, imperative, pos, pron(2, sg, _), oc(pron(3, sg, n), adj([done])), [adv(anyway_you_can)])-'Get it done anyway you can.',
               'The lightning struck him dead.'-clause(strike, past, pos, np(lightning, sg, def, []), oc(pron(3, sg, m), adj([dead])))-'The lightning struck him dead.',
               'Hoping to win.'-phrase(ger(hope, inf(win, none, []), []))-'Hoping to win.',
               'He ever hopes.'-clause(hope, present, pos, pron(3, sg, m), none, [adv(ever)])-'He ever hopes.',
               'The house that we are in.'-phrase(rel(np(house, sg, def, []), copula(present, pos, pron(1, pl, _), pp(in, gap))))-'The house that we are in.',
               'With the army marching on before.'-phrase(pp(with, rel(np(army, sg, def, []), clause(march_on, gerund, pos, gap, none, [adv(before)]))))-'With the army marching on before.',
               'I had seen it before.'-clause(see, pluperfect, pos, pron(1, sg, _), pron(3, sg, n), [adv(before)])-'I had seen it before.',
               'He left before the war.'-clause(leave, past, pos, pron(3, sg, m), none, [pp(before, np(war, sg, def, []))])-'He left before the war.',
               'You want whatever.'-clause(want, present, pos, pron(2, sg, _), qp(whatever, thing))-'You want whatever.',
               'He was getting a little uppity.'-clause(get, prog(past), pos, pron(3, sg, m), sc(adj([adv(a_little, uppity)])))-'He was getting a little uppity.',
               'It made him a bit angry.'-clause(make, past, pos, pron(3, sg, n), oc(pron(3, sg, m), adj([adv(a_bit, angry)])))-'It made him a bit angry.' ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, Said) )),
    %% read, and not written back yet: an adverb before a gerund that has
    %% an infinitive, and a relative clause of no marker after `than'
    forall(member(T2-Want2, [
               'Ever hoping to strike it rich.'-phrase(ger(hope, inf(strike, oc(pron(3, sg, n), adj([rich])), []), [adv(ever)])),
               'The other side of the hill is right smart steeper than the side we are on.'-copula(present, pos, of(np(hill, sg, def, []), np(side, sg, def, [other])), adj([ap(adv(right_smart, adv(more, steep)), pp(than, rel(np(side, sg, def, []), copula(present, pos, pron(1, pl, _), pp(on, gap)))))])) ]),
           ( ( once(typology_read(english, T2, R2)) -> true ; R2 = none ),
             ( R2 = Want2 -> V2 = yes ; V2 = R2 ),
             atomic_list_concat(['English, the first reading: ', T2], Label3),
             check(Label3, V2, yes) )).

recip_and_progressive_questions :-
    section('each other after we, a question in the progressive, unto, along with, face down, before then, bloody, firm up'),
    forall(member(T-Want, [
               'We fought each other.'-clause(fight, past, pos, pron(1, pl, _), recip(each_other)),
               'Where is she heading?'-question(clause(head, prog(present), pos, pron(3, sg, f), none, [wh(where)])),
               'What is she doing?'-question(clause(do, prog(present), pos, pron(3, sg, f), wh(what))),
               'Loyal unto death.'-phrase(adj([ap(loyal, pp(unto, np(death, sg, mass, [])))])),
               'Working along with his father.'-phrase(adj([ap(working, pp(along_with, of(pron(3, sg, m), np(father, sg, def, []))))])),
               'He dealt the cards face down.'-clause(deal, past, pos, pron(3, sg, m), np(card, pl, def, []), [adv(face_down)]),
               'We will arrive before then.'-clause(arrive, future, pos, pron(1, pl, _), none, [adv(before_then)]),
               'You are bloody right.'-copula(present, pos, pron(2, sg, _), adv(bloody, adj([right]))),
               'Bloody your hands.'-clause(bloody, imperative, pos, pron(2, sg, _), of(pron(2, _, _), np(hand, pl, def, []))),
               'Firm up the plans.'-clause(firm_up, imperative, pos, pron(2, sg, _), np(plan, pl, def, [])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).


late_adpositions_and_phrase_nouns :-
    section('up, past and round as late adpositions, phrase nouns, an animal noun of one form as a mass noun'),
    forall(member(T-Want, [
               'He lives high up the river.'-clause(live, present, pos, pron(3, sg, m), none, [adv(high), pp(up, np(river, sg, def, []))]),
               'The haul up the hill went very slowly.'-clause(go, past, pos, np_pp(np(haul, sg, def, []), pp(up, np(hill, sg, def, []))), none, [adv(very), adv(slowly)]),
               'He made his way up the mountain.'-clause(make, past, pos, pron(3, sg, m), of(pron(3, sg, m), np(way, sg, def, [])), [pp(up, np(mountain, sg, def, []))]),
               'The shot buzzed past his ear.'-clause(buzz, past, pos, np(shot, sg, def, []), none, [pp(past, of(pron(3, sg, m), np(ear, sg, def, [])))]),
               'She placed her arms round him.'-clause(place, past, pos, pron(3, sg, f), of(pron(3, sg, f), np(arm, pl, def, [])), [pp(round, pron(3, sg, m))]),
               'The past week was long.'-copula(past, pos, np(week, sg, def, [past]), adj([long])),
               'He came round.'-clause(come, past, pos, pron(3, sg, m), none, [adv(round)]),
               'It was hell on earth.'-copula(past, pos, pron(3, sg, n), np(hell_on_earth, sg, mass, [])),
               'There is no way out.'-exist(present, pos, np(way_out, sg, no, [])),
               'Fish is good.'-copula(present, pos, np(fish, sg, mass, []), adj([good])),
               'Fish usually goes with white wine.'-clause(go, present, pos, np(fish, sg, mass, []), none, [adv(usually), pp(with, np(wine, sg, mass, [white]))]),
               'He caught fish.'-clause(catch, past, pos, pron(3, sg, m), np(fish, pl, indef, [])),
               'Sheep graze.'-clause(graze, present, pos, np(sheep, pl, indef, []), none) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).

time_objects :-
    section('a time phrase of every where an object stands, a capital noun of time, noun phrases joined inside an item'),
    forall(member(T-Want, [
               'She reads every day.'-clause(read, present, pos, pron(3, sg, f), none, [time(np(day, sg, every, []))]),
               'The workers spell every four hours.'-clause(spell, present, pos, np(worker, pl, def, []), none, [time(np(hour, pl, every, [four]))]),
               'The ghost manifests each year on the same day.'-clause(manifest, present, pos, np(ghost, sg, def, []), none, [time(np(year, sg, each, [])), pp(on, np(day, sg, def, [same]))]),
               'A president is elected every four years.'-clause(elect, pass(present), pos, np(president, sg, indef, []), none, [time(np(year, pl, every, [four]))]),
               'He loves every day.'-clause(love, present, pos, pron(3, sg, m), np(day, sg, every, [])),
               'They spent every day in the garden.'-clause(spend, past, pos, pron(3, pl, _), np(day, sg, every, []), [pp(in, np(garden, sg, def, []))]),
               'They sell bread and milk and eggs.'-clause(sell, present, pos, pron(3, pl, _), and([np(bread, sg, mass, []), and([np(milk, sg, mass, []), np(egg, pl, indef, [])])])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )),
    ( once(typology_read(english, 'Our dog sheds every Spring.', R4)) -> true ; R4 = none ),
    ( R4 = clause(shed, present, pos, _, none, [time(np(spring, sg, every, []))]) -> V4 = yes ; V4 = R4 ),
    check('English, a capital noun of time: Our dog sheds every Spring.', V4, yes).

%% The forms the IR miner asked for (since 1.218.0): an article that asks,
%% an existential question, `Is it true that', choices in a question, an
%% interjection alone, `What does X mean?'.
mining_forms :-
    section('how many, is there, is it true that, choices, interjections, what does X mean'),
    forall(member(T-Want-Back, [
               'How many dogs bark?'-question(clause(bark, present, pos, np(dog, pl, how_many, []), none))-same,
               'How much water does the boy drink?'-question(clause(drink, present, pos, np(boy, sg, def, []), np(water, sg, how_much, [])))-same,
               'Is there a doctor?'-question(exist(present, pos, np(doctor, sg, indef, [])))-same,
               'Is there not a way?'-question(exist(present, neg, np(way, sg, indef, [])))-'Isn\'t there a way?',
               'Is it true that the dog barks?'-question(copula(present, pos, pron(3, sg, n), adj([ap(true, that(clause(bark, present, pos, np(dog, sg, def, []), none, [])))])))-same,
               'Is a calculator a device or a tool?'-question(copula(present, pos, np(calculator, sg, indef, []), or([np(device, sg, indef, []), np(tool, sg, indef, [])])))-same,
               'Is the dog small and a pet?'-question(copula(present, pos, np(dog, sg, def, []), and([adj([small]), np(pet, sg, indef, [])])))-same,
               'Hi.'-intj(hi, none)-same,
               'Many thanks.'-intj(many_thanks, none)-same,
               'Thank you so much.'-intj(thank_you_so_much, none)-same,
               'What does calculator mean?'-question(clause(mean, present, pos, np(calculator, sg, mass, []), wh(what)))-same,
               'What does the job?'-question(clause(do, present, pos, wh(what), np(job, sg, def, [])))-same ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             ( Back == same -> B = T ; B = Back ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, B) )).

%% A command in five more languages (since 1.218.0): Spanish and Italian
%% the second person's present, French and German their own forms, the
%% Persian rows; read, and written back.
commands_five :-
    section('commands in Spanish, Italian, French, German and Persian'),
    forall(member(L-T-Want, [
               spanish-'Abre la puerta.'-clause(open, imperative, pos, pron(2, sg, _), np(door, sg, def, [])),
               italian-'Apri la porta.'-clause(open, imperative, pos, pron(2, sg, _), np(door, sg, def, [])),
               italian-'Non aprire la porta.'-clause(open, imperative, neg, pron(2, sg, _), np(door, sg, def, [])),
               french-'Regarde le chien.'-clause(look, imperative, pos, pron(2, sg, _), np(dog, sg, def, [])),
               french-'Ne regarde pas le chien.'-clause(look, imperative, neg, pron(2, sg, _), np(dog, sg, def, [])),
               french-'Regardez le chien.'-clause(look, imperative, pos, pron(2, pl, _), np(dog, sg, def, [])),
               german-'Betrachte den Hund nicht.'-clause(look, imperative, neg, pron(2, sg, _), np(dog, sg, def, [])),
               german-'Schlafe.'-clause(sleep, imperative, pos, pron(2, sg, _), none),
               persian-'سگ را ببین.'-clause(see, imperative, pos, pron(2, sg, _), np(dog, sg, def, [])),
               persian-'نخواب.'-clause(sleep, imperative, neg, pron(2, sg, _), none),
               persian-'ببینید.'-clause(see, imperative, pos, pron(2, pl, _), none) ]),
           ( ( once(typology_read(L, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat([L, ', the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(L, R, W) -> true ; W = none ),
             atomic_list_concat([L, ', written: ', T], Label2),
             check(Label2, W, T) )),
    findall(IR, typology_read(persian, 'ببین.', IR), Ps),
    length(Ps, NP),
    check('Persian: ببین. is one command, no statement of a dropped subject', NP, 1),
    findall(IR, typology_read(italian, 'Lo vedi.', IR), Is),
    ( member(clause(_, imperative, _, _, _), Is) -> VI = command ; VI = statement ),
    check('Italian: Lo vedi. is no command (a command\'s clitic is after its verb)', VI, statement).

%% The 1.218.0 not-done list (since 1.220.0): a Spanish denied command's
%% subjunctive and an Italian -are command (ty_form_rule/7), French and
%% German verbs by class, a German strong command, a positive command's
%% clitic after its verb (ty_clitic_after/3), and `Thank you very much.'
%% a clause.
commands_1220 :-
    section('subjunctive and -are commands, French and German verbs, a clitic after a command'),
    forall(member(L, [spanish, italian, french, german]), typology_load(L)),
    forall(member(L-T-Want, [
               spanish-'No abras la puerta.'-clause(open, imperative, neg, pron(2, sg, _), np(door, sg, def, [])),
               spanish-'No busques el libro.'-clause(search, imperative, neg, pron(2, sg, _), np(book, sg, def, [])),
               italian-'Guarda il cane.'-clause(look, imperative, pos, pron(2, sg, _), np(dog, sg, def, [])),
               italian-'Leggi il libro.'-clause(read, imperative, pos, pron(2, sg, _), np(book, sg, def, [])),
               french-'Ouvre la porte.'-clause(open, imperative, pos, pron(2, sg, _), np(door, sg, def, [])),
               french-'Ne mange pas la pomme.'-clause(eat, imperative, neg, pron(2, sg, _), np(apple, sg, def, [])),
               french-'Prends le livre.'-clause(take, imperative, pos, pron(2, sg, _), np(book, sg, def, [])),
               german-'Sieh den Hund.'-clause(see, imperative, pos, pron(2, sg, _), np(dog, sg, def, [])),
               german-'Nimm den Apfel.'-clause(take, imperative, pos, pron(2, sg, _), np(apple, sg, def, [])),
               german-'Öffne die Tür.'-clause(open, imperative, pos, pron(2, sg, _), np(door, sg, def, [])),
               german-'Lies den Brief nicht.'-clause(read, imperative, neg, pron(2, sg, _), np(letter, sg, def, [])),
               spanish-'Míralo.'-clause(look, imperative, pos, pron(2, sg, _), pron(3, sg, m)),
               spanish-'Ábrela.'-clause(open, imperative, pos, pron(2, sg, _), pron(3, sg, f)),
               italian-'Vedilo.'-clause(see, imperative, pos, pron(2, sg, _), pron(3, sg, m)),
               french-'Regarde-moi.'-clause(look, imperative, pos, pron(2, sg, _), pron(1, sg, _)),
               french-'Prends-la.'-clause(take, imperative, pos, pron(2, sg, _), pron(3, sg, f)),
               english-'Thank you very much.'-clause(thank, imperative, pos, pron(2, sg, _), pron(2, _, _), [adv(very_much)]),
               english-'I thank you very much.'-clause(thank, present, pos, pron(1, sg, _), pron(2, _, _), [adv(very_much)]) ]),
           ( ( once(typology_read(L, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat([L, ', the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(L, R, W) -> true ; W = none ),
             atomic_list_concat([L, ', written: ', T], Label2),
             check(Label2, W, T) )),
    forall(member(L-IR-T, [
               spanish-clause(play, imperative, neg, pron(2, sg, _), none)-'No juegues.',
               spanish-clause(go, imperative, neg, pron(2, sg, _), none)-'No vayas.',
               spanish-clause(begin, imperative, neg, pron(2, sg, _), none)-'No empieces.',
               spanish-clause(eat, imperative, pos, pron(2, sg, _), pron(3, pl, m))-'Cómelos.',
               italian-clause(speak, imperative, pos, pron(2, sg, _), none)-'Parla.',
               italian-clause(look, imperative, pos, pron(2, sg, _), pron(1, sg, _))-'Guardami.',
               french-clause(open, perfect, pos, np(girl, sg, def, []), np(window, sg, def, []))-'La fille a ouvert la fenêtre.',
               french-clause(eat, imperfect, pos, pron(1, pl, _), np(apple, pl, def, []))-'Nous mangions les pommes.',
               german-clause(read, past, pos, np(boy, sg, def, []), np(letter, sg, def, []))-'Der Junge las den Brief.',
               german-clause(take, perfect, pos, np(boy, sg, def, []), np(apple, pl, def, []))-'Der Junge hat die Äpfel genommen.',
               german-clause(eat, imperative, pos, pron(2, sg, _), np(bread, sg, def, []))-'Iss das Brot.' ]),
           ( ( typology_write(L, IR, W) -> true ; W = none ),
             atomic_list_concat([L, ', written: ', T], Label),
             check(Label, W, T) )),
    findall(IR, typology_read(italian, 'Guardi il cane.', IR), Gs),
    ( member(clause(_, imperative, _, _, _), Gs) -> VG = command ; VG = statement ),
    check('Italian: Guardi il cane. is a statement (the command is Guarda)', VG, statement),
    findall(IR, typology_read(spanish, 'No toces la puerta.', IR), Ts),
    check('Spanish: No toces la puerta. reads nothing (the subjunctive of toco is toques)', Ts, []),
    findall(IR, typology_read(spanish, 'Miralo.', IR), Ms),
    check('Spanish: Miralo. reads nothing (the stress is written: Míralo)', Ms, []),
    forall(member(L, [french, german]),
           ( typology_check(L, M), atomic_list_concat([L, ': the template check finds nothing missing'], LbC), check(LbC, M, []) )).

idioms_and_measures :-
    section('a graded infinitive adjective, an equative with a clause or a grade, verbs of three words, a measure before an adjective'),
    forall(member(T-Want, [
               'Clearly indisposed to grant their request.'-phrase(adj([ap(adv(clearly, indisposed), inf(grant, of(pron(3, pl, _), np(request, sg, def, []))))])),
               'He was clearly eager to help.'-copula(past, pos, pron(3, sg, m), adj([ap(adv(clearly, eager), inf(help, none))])),
               'He is as mean as she is.'-copula(present, pos, pron(3, sg, m), adj([ap(adv(as, mean), pp(as, cl(echo(copula(present, pos, pron(3, sg, f), _)))))])),
               'He is as tall as his brother.'-copula(present, pos, pron(3, sg, m), adj([ap(adv(as, tall), pp(as, of(pron(3, sg, m), np(brother, sg, def, []))))])),
               'He is every bit as mean as she is.'-copula(present, pos, pron(3, sg, m), adj([ap(adv(every_bit, adv(as, mean)), pp(as, cl(echo(copula(present, pos, pron(3, sg, f), _)))))])),
               'The figure is twice as long as it is wide.'-copula(present, pos, np(figure, sg, def, []), adj([ap(adv(twice, adv(as, long)), pp(as, cl(copula(present, pos, pron(3, sg, n), adj([wide])))))])),
               'Every bit as stylish as his brother.'-phrase(adj([ap(adv(every_bit, adv(as, stylish)), pp(as, of(pron(3, sg, m), np(brother, sg, def, []))))])),
               'They got rid of the ideas.'-clause(get_rid_of, past, pos, pron(3, pl, _), np(idea, pl, def, [])),
               'He fell short of our expectations.'-clause(fall_short_of, past, pos, pron(3, sg, m), of(pron(1, pl, _), np(expectation, pl, def, []))),
               'They took it for granted.'-clause(take_for_granted, past, pos, pron(3, pl, _), pron(3, sg, n)),
               'Mummified ideas should be gotten rid of.'-clause(get_rid_of, pass(modal(should)), pos, np(idea, pl, indef, [mummified]), none),
               'He caught up with her.'-clause(catch_up, past, pos, pron(3, sg, m), none, [pp(with, pron(3, sg, f))]),
               'He is six feet tall.'-copula(present, pos, pron(3, sg, m), meas(tall, np(foot, pl, six, []))),
               'The child is five years old.'-copula(present, pos, np(child, sg, def, []), meas(old, np(year, pl, five, []))),
               'Five feet tall.'-phrase(meas(tall, np(foot, pl, five, []))),
               'A mile away.'-phrase(meas(away, np(mile, sg, indef, []))),
               'He lives a mile away.'-clause(live, present, pos, pron(3, sg, m), none, [meas(away, np(mile, sg, indef, []))]),
               'He is tall.'-copula(present, pos, pron(3, sg, m), adj([tall])) ]),
           ( ( once(typology_read(english, T, R)) -> true ; R = none ),
             ( R = Want -> V = yes ; V = R ),
             atomic_list_concat(['English, the first reading: ', T], Label),
             check(Label, V, yes),
             ( R \== none, typology_write(english, R, W) -> true ; W = none ),
             atomic_list_concat(['English, written: ', T], Label2),
             check(Label2, W, T) )).
