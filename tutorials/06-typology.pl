%% reasoning tutorial 06 -- library(reasoning/typology): a language as a
%% filled template.
%%
%% TIER 2: `use_module(library(reasoning/typology))', from typology.pl, and
%% the templates in templates/ with their word tables. Clauses only: no
%% model (section 25's is a stub), no store. TYPOLOGY-PLAN.md says what
%% comes next.
%%
%%     cocolog -s tutorials/06-typology.pl
%%
%% A LANGUAGE IS A CHOICE AMONG ALL THE ORDERS. A clause has three parts
%% (the subject, the verb, the object) and a noun phrase three (the
%% article, the adjectives, the noun), so each can stand in six orders and
%% no other. A language keeps the orders it uses and gives its words and
%% forms; the grammar knows the roles and the levels and no language. The
%% same clauses read a sentence into the IR and write the IR into a
%% sentence, so four templates are four languages and twelve directions.

:- use_module(library(reasoning/typology)).

main :-
    %% 1. Every order of a level. There are no others to choose from.
    typology_choices(clause, Cs),
    length(Cs, N1),
    must('the clause can stand in six orders', N1, 6),
    show('they are', Cs),

    %% 2. A template per language, in templates/. Each is complete: an
    %% order for each level, and every form the grammar may ask for.
    forall(member(L, [english, spanish, italian, persian]), typology_load(L)),
    findall(L-M, ( member(L, [english, spanish, italian, persian]), typology_check(L, M) ), Ms),
    must('nothing is missing from the four', Ms,
         [english-[], spanish-[], italian-[], persian-[]]),

    %% 3. One IR, four sentences: each language's order, agreement and marks.
    IR = clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, def, [black])),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR, T) ), Ts),
    must('the boy sees the black dog, four times', Ts,
         [ english-'The boy sees the black dog.',
           spanish-'El niño ve al perro negro.',
           italian-'Il ragazzo vede il cane nero.',
           persian-'پسر سگ سیاه را می‌بیند.' ]),

    %% 4. Any language into any other, through the IR: Spanish into Persian.
    typology_read(spanish, 'Las niñas no vieron un libro rojo.', IR4),
    show('the IR of the Spanish', IR4),
    typology_write(persian, IR4, P4),
    must('and the IR in Persian', P4, 'دخترها یک کتاب قرمز ندیدند.'),

    %% 5. What the template does not allow is not read: an adjective that
    %% does not agree with its noun, a verb before a Persian object.
    ( typology_read(spanish, 'La niña pequeño duerme.', _) -> R5a = read ; R5a = refused ),
    must('a Spanish adjective that does not agree', R5a, refused),
    ( typology_read(persian, 'پسر می‌بیند سگ را.', _) -> R5b = read ; R5b = refused ),
    must('a Persian verb before its object', R5b, refused),

    %% 6. A new language is a filled template, nothing more: here an
    %% invented one whose verb comes first and whose article follows the
    %% noun and its adjective. typology_template/1 prints the blank
    %% template to fill (templates/template.pl is it, section 41).
    new_language,
    typology_write(verbish, IR, V6),
    must('the boy sees the black dog, in a fifth order', V6, 'Seo kalo ba pito noro ba.'),
    typology_read(verbish, 'Seo kalo ba pito noro ba.', IR6),
    must('and read back', IR6, IR),

    %% 7. A template with a gap says what it lacks.
    retract(ty_verb(verbish, see, past, pl, neg, _)),
    typology_check(verbish, M7),
    must('typology_check/2 names the missing form', M7, [verb_form(see, past, pl, neg)]),

    %% 8. THE WORD TABLES. templates/<name>-words.pl holds the rows
    %% typology_import/1 wrote from corpus/vocabulary: some twelve thousand
    %% Spanish nouns with their gender and plural, the adjectives' forms,
    %% the verbs' present and past. A negative no table lists is the
    %% template's negation rule (`no', `non', `does not'), and the English
    %% plurals and pasts are its ending rules. Round the three languages
    %% and back, with no word of the sentence in a hand template:
    typology_translate(spanish, english, 'Los médicos no comieron las manzanas verdes.', E8),
    must('Spanish into English', E8, 'The doctors did not eat the green apples.'),
    typology_translate(english, italian, E8, I8),
    must('English into Italian', I8, 'I medici non mangiarono le mele verdi.'),
    typology_translate(italian, spanish, I8, S8),
    must('and Italian into Spanish, the sentence it began as', S8,
         'Los médicos no comieron las manzanas verdes.'),

    %% 9. FORMS CHOSEN BY SOUND. ty_before/5 writes a word in another form
    %% when the next word begins with a pattern, the longest pattern of the
    %% word's rows winning: `an apple' but `a university', Italian `lo',
    %% `gli' and `l'' joined to its noun. ty_linked/5 writes a word in
    %% another form when a word of a class follows it, by the word's own
    %% ending: the Persian ezafe, written after a silent h. Reading keeps
    %% only what the writer would write.
    findall(T, ( member(L-IR9, [ english-clause(eat, present, pos, np(boy, sg, def, []), np(apple, sg, indef, [])),
                                 italian-clause(see, present, pos, np(lawyer, sg, def, []), np(student, pl, def, [])),
                                 persian-clause(see, present, pos, np(boy, sg, def, []), np(cat, sg, def, [black])) ]),
                 typology_write(L, IR9, T) ), Ts9),
    must('an apple, l''avvocato and gli studenti, the ezafe', Ts9,
         [ 'The boy eats an apple.',
           'L\'avvocato vede gli studenti.',
           'پسر گربه‌ی سیاه را می‌بیند.' ]),
    ( typology_read(italian, 'Il avvocato vede i studenti.', _) -> R9 = read ; R9 = refused ),
    must('what the writer would not write is not read', R9, refused),
    %% Each section below is a search of its own (since 1.170.0): the
    %% choice points a section leaves, and the memory they hold, are given
    %% back before the next section begins.
    forall(member(Section, [
               meanings,
               questions,
               repairs,
               relatives,
               complements,
               negation_place,
               asking_and_answering,
               class_topics,
               gaps,
               possessors,
               more_possessors,
               pronouns,
               echoes,
               french,
               references,
               live_topics,
               french_questions,
               tenses,
               polite,
               german,
               senses,
               copula_tenses,
               other_tenses,
               negative_article,
               predicate_and,
               months,
               german_possessives,
               german_v2,
               german_dessen,
               german_object_first,
               bridge,
               blank_template,
               english_noun_classes,
               english_verb_classes,
               english_modifiers,
               coordination,
               coordination_same,
               coordination_inside,
               names,
               quantifiers,
               mass,
               subordinate,
               phrases,
               commands,
               noun_adpositions,
               prepositions,
               unsaid_subjects,
               noun_modifiers,
               adjective_phrases,
               graded_adjectives,
               adjectives_after_noun,
               capital_adjectives,
               of_bare_nouns,
               phrasal_verbs,
               infinitives,
               infinitive_places,
               infinitive_languages,
               passive,
               passive_places,
               object_complement,
               passive_languages,
               progressive,
               progressive_passive,
               pp_phrase,
               adjunct_first,
               perfect_passive,
               grammar_words,
               modals,
               short_forms,
               existential,
               modified_mass,
               more_phrases,
               as_words,
               ones,
               article_names,
               two_objects,
               predeterminers,
               possessed_heads,
               comparatives,
               linking_verbs,
               every_words,
               long_words,
               such_words,
               reflexives,
               numbers_and_groups,
               hyphen_words,
               dash_words,
               particles,
               grading_words,
               unsaid_copula,
               small_words,
               but_words,
               more_grammar_words,
               gerund_places,
               commands_and_times,
               do_and_bare,
               copula_tails,
               clause_objects,
               parts_and_equals,
               adverbs_and_articles,
               chance_nouns,
               split_particles,
               joined_possessors,
               grades_and_denials,
               much_and_backs,
               plurals_and_phrases,
               rather_and_subordinators,
               participles_and_relatives,
               phrases_and_tails,
               joined_and_said,
               said_twice_and_denied,
               fought_and_asked,
               asked_and_measured,
               known_and_inside,
               now_and_alone,
               front_and_forms,
               that_and_same,
               how_and_enough,
               here_and_made,
               never_and_names,
               down_and_commands,
               than_and_denials,
               no_and_capitals,
               though_and_names,
               particles_and_ones,
               of_kinds,
               leads_and_times,
               the_and_among,
               nothing_and_there,
               what_to_do_and_waits,
               given_and_travelled,
               mine_and_has ]),
           once(Section)),
    format("~ndone~n", []).


%% 10. A WORD WITH SEVERAL MEANINGS IN ONE PLACE. First the words around it
%% choose, a lookback and a lookahead: ty_sense/5 makes Spanish `a' the
%% object's mark after a verb and before an animate noun, and `to'
%% anywhere else. Then the topics of the context (templates/topics.pl, one
%% table for every language): `hoja' is a leaf, a sheet and a blade; beside
%% `árbol' it is a leaf, and after a sentence about a knife a blade. The
%% writer writes a word only where its context gives it the meaning meant.
meanings :-
    once(typology_read(spanish, 'El niño ve a un libro.', IR1)),
    must('a before a thing is to', IR1,
         clause(see, present, pos, np(boy, sg, def, []), none, [pp(to, np(book, sg, indef, []))])),
    once(typology_read(spanish, 'El niño ve la hoja en el árbol.', IR2)),
    must('hoja beside a tree is a leaf', IR2,
         clause(see, present, pos, np(boy, sg, def, []), np(leaf, sg, def, []), [pp(in, np(tree, sg, def, []))])),
    typology_translate_text(spanish, english, ['El hombre ve el cuchillo.', 'El hombre ve la hoja.'], E3),
    must('after a sentence about a knife, a blade', E3, ['The man sees the knife.', 'The man sees the blade.']),
    typology_write(spanish, clause(see, present, pos, np(boy, sg, def, []), np(blade, sg, def, []),
                                   [pp(in, np(book, sg, def, []))]), S4),
    must('a blade beside a book is cuchilla: hoja there would be a sheet', S4,
         'El niño ve la cuchilla en el libro.').

new_language :-
    assertz(ty_order(verbish, clause, [v, s, o])),
    assertz(ty_order(verbish, np, [n, a, d])),
    assertz(ty_noun(verbish, boy, none, animate, kalo, kaloi)),
    assertz(ty_noun(verbish, dog, none, animate, pito, pitoi)),
    assertz(ty_adjective(verbish, black, any, any, noro)),
    assertz(ty_article(verbish, def, any, any, ba)),
    forall(( member(T-Tn, [present-'', past-'k']), member(N-Nn, [sg-'', pl-'i']),
             member(P-Pn, [pos-'', neg-'na']) ),
           ( atomic_list_concat([Pn, se, Tn, o, Nn], W), assertz(ty_verb(verbish, see, T, N, P, [W])) )).

%% 11. QUESTIONS. ty_question/4 says how a question changes a level's
%% order, a choice among five: unchanged, a particle at the start or the
%% end, the verb before the subject (front(all)), or its first word only
%% (front(first), with English `does' from ty_question_form/5). ty_wh/2
%% puts a question word at the front or leaves it in place. The IR is
%% question(Clause), a question word wh(M) where its role stands.
questions :-
    IR1 = question(clause(see, past, pos, np(girl, sg, def, []), wh(who))),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('whom did the girl see, four times', Ts1,
         [ english-'Who did the girl see?',
           spanish-'¿A quién vio la niña?',
           italian-'La ragazza chi vide?',
           persian-'دختر چه کسی را دید؟' ]),
    typology_translate(english, spanish, 'Is the dog not big?', S2),
    must('a yes or no question, into Spanish', S2, '¿El perro no es grande?'),
    typology_translate(spanish, persian, '¿Dónde está el perro?', P3),
    must('a question word at the front, into Persian, where it stays in place', P3, 'سگ کجاست؟').

%% 12. REPAIRS. Of several readings of a question the reader keeps the one
%% whose order is closest to the statement's: `Chi vede il ragazzo?' is
%% who sees the boy, so the writer puts whom the girl saw as `La ragazza
%% chi vide?' (above). A sentence the template does not allow is read with
%% the fewest faults -- each check of the template a second road that
%% notes one -- and written as the template has it.
repairs :-
    once(typology_repair(spanish, 'Los perro ven al gato.', _, Fs1, T1)),
    must('one fault, the noun: not the article and the verb, two', T1-Fs1,
         'Los perros ven al gato.'-[agreement(noun, perro)]),
    once(typology_repair(english, 'What the boy sees?', _, Fs2, T2)),
    must('an English question with no does', T2-Fs2,
         'What does the boy see?'-[question(wh, clause, unchanged)]),
    once(typology_repair(persian, 'پسر می‌بیند سگ را.', _, Fs3, T3)),
    must('a Persian verb before its object', T3-Fs3, 'پسر سگ را می‌بیند.'-[order(clause, [s, v, o])]).

%% 13. RELATIVE CLAUSES. A noun phrase with a relative clause is a level of
%% its own, rel: the head (h), the marker (m, ty_relative/4) and the clause
%% (c), six orders like the others. The clause has a GAP where the head
%% stands in it, and the gap is the head to every check: the verb agrees
%% with it, and its role asks its animacy. Persian puts ی on the head's
%% last word, and its object's mark stays with the head.
relatives :-
    IR1 = clause(see, present, pos, np(girl, sg, def, []),
                 rel(np(dog, sg, def, [black]), clause(see, present, pos, np(boy, sg, def, []), gap))),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('the black dog that the boy sees, four times', Ts1,
         [ english-'The girl sees the black dog that the boy sees.',
           spanish-'La niña ve al perro negro que el niño ve.',
           italian-'La ragazza vede il cane nero che il ragazzo vede.',
           persian-'دختر سگ سیاهی را می‌بیند که پسر می‌بیند.' ]),
    once(typology_read(english, 'The boys who see the dog sleep.', IR2)),
    must('the gap is the subject, and the verb agrees with the head', IR2,
         clause(sleep, present, pos, rel(np(boy, pl, def, []), clause(see, present, pos, gap, np(dog, sg, def, []))), none)),
    ( typology_read(english, 'The book that sees the dog sleeps.', _) -> R3 = read ; R3 = refused ),
    must('a book does not see', R3, refused).

%% 14. A VERB'S COMPLEMENT. ty_complement/3 says that a verb's object is an
%% adposition phrase the verb chooses: English `think about', `look at';
%% Spanish `pensar en'; Italian `pensare a'; Persian `به ... فکر کردن'. The
%% IR keeps the plain object, so a complement in one language is a plain
%% object in another. ty_complement_wh/2 says whether the adposition moves
%% with a question word or stays.
complements :-
    IR1 = question(clause(think, present, pos, np(boy, sg, def, []), wh(what))),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('what does the boy think about, four times', Ts1,
         [ english-'What does the boy think about?',
           spanish-'¿En qué piensa el niño?',
           italian-'A cosa pensa il ragazzo?',
           persian-'پسر به چه چیزی فکر می‌کند؟' ]),
    typology_translate(english, spanish, 'The boy looks at the dog.', S2),
    must('look at is mirar, with a plain object', S2, 'El niño mira al perro.'),
    once(typology_repair(english, 'The boy looks the dog.', _, Fs3, T3)),
    must('a complement missing, repaired', T3-Fs3, 'The boy looks at the dog.'-[complement(missing, [at])]).

%% 15. THE PLACE OF THE NEGATION. A language with ty_negation_place/3 rows
%% puts its negation's words as a part of the order -- at the end (German
%% `Der Junge sieht den Hund nicht'), or in parts around the verb (French
%% `ne ... pas') -- and the verb takes its positive form. The four
%% templates have none: their negation is a part of the verb's form. Here
%% a language made of the English rows puts `not' at the end.
negation_place :-
    forall(( member(F, [ty_order(english, clause, _), ty_order(english, np, _),
                        ty_noun(english, _, _, _, _, _), ty_verb(english, _, _, _, _, _),
                        ty_article(english, _, _, _, _), ty_negation(english, _, _, _, _)]),
             call(F) ),
           ( F =.. [P, english|Args], G =.. [P, nicht|Args], assertz(G) )),
    assertz(ty_negation_place(nicht, [not], end)),
    typology_translate(spanish, nicht, 'El niño no ve al perro.', T1),
    must('no ve, with the negation at the end', T1, 'The boy sees the dog not.'),
    once(typology_read(nicht, 'The boys saw the dog not.', IR2)),
    must('and read back', IR2, clause(see, past, neg, np(boy, pl, def, []), np(dog, sg, def, []))).

%% 16. ASKING AND ANSWERING. Several question words: the subject's moves,
%% else the object's, else the adjunct's, and the others stay in place. A
%% question word inside a noun phrase is its article `which' (np(dog, sg,
%% which, [])), definite to the marks. The answer to a yes or no question
%% is answer(Polarity, Asked): ty_answer/3 gives its words by the
%% language's system, and Persian contradicts a negative question with چرا.
asking_and_answering :-
    IR1 = question(clause(see, present, pos, wh(who), wh(what))),
    findall(L-T, ( member(L, [english, spanish, persian]), typology_write(L, IR1, T) ), Ts1),
    must('who sees what: one question word moves', Ts1,
         [english-'Who sees what?', spanish-'¿Quién ve qué?', persian-'چه کسی چه چیزی می‌بیند؟']),
    typology_translate(spanish, english, '¿A qué perro ve el niño?', E2),
    must('which dog, from Spanish', E2, 'Which dog does the boy see?'),
    Q = question(clause(see, present, neg, np(boy, sg, def, []), np(dog, sg, def, []))),
    findall(L-A, ( member(L, [english, persian]), typology_answer(L, Q, pos, A) ), As3),
    must('yes, he does, to a negative question', As3, [english-'Yes.', persian-'چرا.']).

%% 17. THE TOPICS THE VOCABULARIES GIVE. typology_import(topics) writes
%% templates/topics-words.pl from their class lines (`"sábado" is a
%% time.'), so a word with a time's meaning and another takes the time
%% after a sentence about one: `madrugada' alone is the dawn, its first
%% meaning, and after an hour the morning.
class_topics :-
    typology_topics(np(january, sg, def, []), T1),
    must('january is about the month and the time', T1, [january, month, time]),
    typology_translate_text(spanish, english, ['El hombre ve la madrugada.'], E2),
    must('madrugada alone', E2, ['The man sees the dawn.']),
    typology_translate_text(spanish, english, ['El hombre ve la hora.', 'El hombre ve la madrugada.'], E3),
    must('madrugada after an hour', E3, ['The man sees the hour.', 'The man sees the morning.']).

%% 18. A GAP IN AN ADPOSITION PHRASE, A PRONOUN, A CLAUSE AFTER ITS VERB.
%% ty_gap/3 says how a gap is written: in an adposition phrase the
%% adposition stays (English `sleeps in'), moves into the marker with a
%% relative pronoun of the head (ty_relative_pronoun/3: Spanish `en la
%% que', Italian `in cui'), or stays with a pronoun (ty_resumptive/3:
%% Persian `در آن'). ty_relative_after/3 puts the relative clause of an
%% object or a predicate after the verb, as Persian does, and
%% ty_relative_bare/2 drops Persian یک before it. A person is an animacy
%% of its own, animate to every rule, so Persian tells `او' from `آن'.
gaps :-
    IR1 = clause(see, present, pos, np(boy, sg, def, []),
                 rel(np(house, sg, def, []),
                     clause(sleep, present, pos, np(dog, sg, def, []), none, [pp(in, gap)]))),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('the house the dog sleeps in, four times', Ts1,
         [ english-'The boy sees the house that the dog sleeps in.',
           spanish-'El niño ve la casa en la que el perro duerme.',
           italian-'Il ragazzo vede la casa in cui il cane dorme.',
           persian-'پسر خانه‌ای را می‌بیند که سگ در آن می‌خوابد.' ]),
    typology_translate(spanish, persian, 'El perro es un animal que duerme.', P2),
    must('a predicate''s relative clause after the copula', P2, 'سگ حیوانی است که می‌خوابد.'),
    typology_translate(spanish, persian, 'El perro en el que el niño piensa duerme.', P3),
    must('an animal''s pronoun is آن, a person''s او', P3, 'سگی که پسر به آن فکر می‌کند می‌خوابد.').

%% 19. A POSSESSOR, AND WHOSE. of(Possessor, NP) is a level of its own,
%% poss: the possessed (h), the possessive word (p, ty_possessive/3) and
%% the possessor (g). English writes the possessor first, its last word
%% with `'s' and the possessed with no article; Spanish and Italian `de' and
%% `di'; Persian the ezafe. A relative clause's gap may be a possessor:
%% English `whose', Spanish `cuyo' and Italian `il cui' move into the marker
%% with the possessed (ty_relative_possessive/3), Persian puts a clitic on
%% the possessed, which stays (`سگش').
possessors :-
    IR1 = clause(sleep, present, pos, of(np(boy, sg, def, []), np(dog, sg, def, [])), none),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('the boy''s dog, four times', Ts1,
         [ english-'The boy\'s dog sleeps.', spanish-'El perro del niño duerme.',
           italian-'Il cane del ragazzo dorme.', persian-'سگ پسر می‌خوابد.' ]),
    IR2 = clause(sleep, present, pos, rel(np(boy, sg, def, []),
                                          clause(sleep, present, pos, of(gap, np(dog, sg, def, [])), none)), none),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR2, T) ), Ts2),
    must('the boy whose dog sleeps, four times', Ts2,
         [ english-'The boy whose dog sleeps sleeps.', spanish-'El niño cuyo perro duerme duerme.',
           italian-'Il ragazzo il cui cane dorme dorme.', persian-'پسری که سگش می‌خوابد می‌خوابد.' ]).


%% 20. MORE OF THE POSSESSOR. ty_possessive(L, Order, Words, Article) is a
%% construction, and a language may have several, the first written:
%% English writes `of' where the 's cannot stand. A possessor may be a
%% possessor's phrase, or have a relative clause; a possessor's gap may be
%% in an adjunct (`in whose house'). A possessive pronoun is
%% of(pron(Person, Number, Kind), NP) (ty_possessive_pronoun/4, Persian's
%% clitic; section 21 has the personal pronoun).
more_possessors :-
    IR1 = clause(see, present, pos, np(girl, sg, def, []),
                 of(of(np(boy, sg, def, []), np(dog, sg, def, [])), np(house, sg, def, []))),
    typology_write(english, IR1, E1),
    must('a possessor''s possessor', E1, 'The girl sees the boy\'s dog\'s house.'),
    typology_translate(english, spanish, 'The girl sees the boy in whose house the dog sleeps.', S2),
    must('in whose house, into Spanish', S2, 'La niña ve al niño en cuya casa el perro duerme.'),
    findall(L-T, ( member(L, [english, spanish, italian, persian]),
                   typology_write(L, clause(sleep, present, pos, of(pron(3, sg, f), np(dog, sg, def, [])), none), T) ), Ts3),
    must('her dog, four times', Ts3,
         [ english-'Her dog sleeps.', spanish-'Su perro duerme.',
           italian-'Il suo cane dorme.', persian-'سگش می‌خوابد.' ]).



%% 21. THE PERSONAL PRONOUN AND THE PERSON. pron(Person, Number, Kind) stands
%% where a noun phrase stands: Person 1, 2, 3, Number sg, pl, Kind m, f, n.
%% A reading binds what its words tell and leaves the rest unbound (`you'
%% is pron(2, _, _)). The verb agrees with a person and a number, a key
%% (sg(1) for `I'), its form a row of the template or the template's rule
%% (ty_verb_person/6: English `I see', Persian `می‌بینم'). Spanish, Italian
%% and Persian write no subject pronoun of the first and the second person
%% (ty_pro_drop/2: `Veo al perro.'), and Spanish and Italian an object
%% pronoun as a clitic in the verb's words (ty_clitic/2: `no lo veo').
pronouns :-
    IR1 = clause(see, present, neg, pron(1, sg, _), pron(3, sg, m)),
    findall(L-T, ( member(L, [english, spanish, italian, persian]), typology_write(L, IR1, T) ), Ts1),
    must('I do not see him, four times', Ts1,
         [ english-'I do not see him.', spanish-'No lo veo.',
           italian-'Non lo vedo.', persian-'او را نمی‌بینم.' ]),
    typology_translate(spanish, english, 'Ves nuestra casa.', E2),
    must('the verb tells the subject: you see our house', E2, 'You see our house.'),
    findall(IR, typology_read(english, 'You sleep.', IR), IRs3),
    length(IRs3, N3),
    must('you is one or several, familiar or polite: four readings', N3, 4),
    typology_translate(persian, italian, 'کوچک هستیم.', I4),
    must('we are small, the Persian ending into Italian', I4, 'Siamo piccoli.').


%% 22. THE ECHO, AND EVERY QUESTION WORD AT THE FRONT. typology_answer/5's
%% echo repeats the question's clause short, as ty_answer_echo/3 says:
%% English the subject and its auxiliary, Persian the verb; the subject is
%% as the one who answers says it (you is I). ty_wh(L, all_front) puts
%% every question word at the front, as Bulgarian and Russian do (`Кой
%% какво вижда?', who what sees), here on English's words.
echoes :-
    Q1 = question(clause(see, present, pos, pron(2, sg, _), np(dog, sg, def, []))),
    findall(L-T, ( member(L, [english, persian]), typology_answer(L, Q1, pos, echo, T) ), Ts1),
    must('do you see the dog? yes, I do', Ts1, [english-'Yes, I do.', persian-'بله، می‌بینم.']),
    Q2 = question(clause(see, present, neg, np(girl, sg, def, []), np(dog, sg, def, []))),
    typology_answer(english, Q2, neg, echo, E2),
    must('the girl is she', E2, 'No, she does not.'),
    forall(( member(F, [ty_order(english, _, _), ty_noun(english, _, _, _, _, _),
                        ty_verb(english, _, _, _, _, _), ty_article(english, _, _, _, _),
                        ty_question(english, _, _, _), ty_question_form(english, _, _, _, _),
                        ty_wh_word(english, _, _), ty_adjunct(english, _)]),
             call(F) ),
           ( F =.. [P, english|As], F2 =.. [P, front_all|As], assertz(F2) )),
    assertz(ty_wh(front_all, all_front)),
    IR3 = question(clause(see, past, pos, np(boy, sg, def, []), wh(what), [wh(where)])),
    typology_write(front_all, IR3, F3),
    must('every question word at the front', F3, 'What where did the boy see?').


%% 23. A FIFTH LANGUAGE, FRENCH, FROM ITS TEMPLATE ALONE. The grammar did
%% not change for it but by three slots any language may use: the
%% adjectives that stand before the noun (ty_adjective_before/2: `le petit
%% chien'), a particle of two words (`est-ce que') and `dont', a
%% possessor's gap whose possessed stays (ty_gap(french, poss, stays)).
%% The negation is two words around the verb (ty_negation_place/3), and an
%% object clitic stands inside them.
french :-
    typology_load(french),
    typology_check(french, M1),
    must('the French template lacks nothing', M1, []),
    typology_translate(spanish, french, 'No lo veo.', F2),
    must('I do not see him', F2, 'Je ne le vois pas.'),
    typology_translate(english, french, 'The small girls saw the black dog.', F3),
    must('an adjective before the noun, an adjective after it', F3, 'Les petites filles virent le chien noir.'),
    typology_translate(english, french, 'The girl sees the boy whose dog sleeps.', F4),
    must('dont', F4, 'La fille voit le garçon dont le chien dort.'),
    typology_translate(french, english, 'Est-ce que l\'homme dort?', E5),
    must('est-ce que, and l\'homme, into English', E5, 'Does the man sleep?').


%% 24. A PRONOUN THAT REFERS BACK. typology_read_text/3 gives each pronoun of
%% the third person the noun before it that it stands for, its kind
%% ref(Meaning): the noun of its own role in the latest sentence first,
%% one whose number and kind fit. Each language then takes its own kind
%% for that noun: Spanish, Italian and French the noun's gender
%% (ty_pronoun_gender/2: a house is `la'), English and Persian the
%% meaning's (`it'); and a language that drops a subject drops one whose
%% noun was said.
references :-
    typology_translate_text(spanish, english, ['El niño ve la casa.', 'La ve.'], E1),
    must('la is the house, and the subject no word says the boy', E1,
         ['The boy sees the house.', 'He sees it.']),
    typology_translate_text(english, french, ['The girl sees the house.', 'She sees it.'], F2),
    must('it is the house, so la', F2, ['La fille voit la maison.', 'Elle la voit.']),
    typology_translate_text(english, italian, ['The boy sees the book.', 'He sees it.'], I3),
    must('he is said, so no word; it is the book, so lo', I3, ['Il ragazzo vede il libro.', 'Lo vede.']).

%% 25. TOPICS A MODEL GIVES. Of a word with several meanings the context
%% keeps those whose topics it has (section 10), so a meaning the tables
%% give no topic is never chosen that way. In LIVE mode (reason_set_mode/1)
%% the reader asks a model, once, for the topics of such meanings, from the
%% topics the tables know, and keeps the answer as
%% reason_live_topics(Meaning, Topics), which static mode then uses too.
%% Here a stub stands for the model (reason_live_stub/3): a prompt with
%% `la lima' in it gets the stub's reply.
live_topics :-
    T = 'El niño ve la lima.',
    lima_objects(T, O1),
    must('static: with food given, lima is still the file and the lime', O1, [file, lime]),
    reason_set_mode(live),
    assertz(reason_live_stub('la lima', topics,
        '{"topics": [{"meaning": "lime", "topics": ["food", "plant"]}, {"meaning": "file", "topics": ["tool"]}]}')),
    lima_objects(T, O2),
    reason_set_mode(static),
    retractall(reason_live_stub(_, _, _)),
    must('live: the model says a lime is food, so lima is the lime', O2, [lime]),
    findall(M-Ts, ( member(M, [file, lime]), reason_live_topics(M, Ts) ), Saved),
    must('what is kept', Saved, [file-[tool], lime-[food, plant]]),
    reason_live_forget.

%% The meanings of the object in every reading of T, with food given.
lima_objects(T, Os) :-
    findall(O, ( typology_read(spanish, T, IR, [food]), IR = clause(_, _, _, _, np(O, _, _, _)) ), Os0),
    sort(Os0, Os).

%% 26. FRENCH QUESTIONS. A yes or no question may put a pronoun of the
%% subject after the verb, joined to it (ty_inversion/3, the rule
%% invert(pronoun)): `voit-il', and `-t-' between two vowels, `pense-t-il';
%% a noun subject keeps its place, a pronoun subject has no other. A
%% question word may take `est-ce que' after it, and `what' is `quoi'
%% after a preposition and in place (ty_wh_tonic/3), where `que' opens
%% the question.
french_questions :-
    typology_load(french),
    typology_translate(french, english, 'Le garçon voit-il le chien?', E1),
    must('the inversion is a yes or no question', E1, 'Does the boy see the dog?'),
    typology_translate(french, english, 'Pense-t-il à la fille?', E2),
    must('-t- between two vowels, and the pronoun the subject', E2, 'Does he think about the girl?'),
    typology_translate(french, english, 'Qu\'est-ce que le garçon voit?', E3),
    must('qu\'est-ce que', E3, 'What does the boy see?'),
    typology_translate(english, french, 'What does the boy think about?', F4),
    must('after a preposition, quoi', F4, 'À quoi pense le garçon?').

%% 27. THE FUTURE AND THE PERFECT. A tense is a row (Spanish `verá', the
%% import's futures of the vocabulary's verbs) or a pattern of words and
%% another form (ty_tense_form/5: English [will, form(present, pl)], [has,
%% participle]). A participle agrees with an object clitic before it
%% (Italian `l'ha vista'), and a class of verbs has patterns of its own
%% whose participle agrees with the subject (ty_class_tense_form/6:
%% `essere', `La ragazza è andata'). French puts the negation and an
%% inverted pronoun after the auxiliary (`n'a pas vu', `a-t-il vu').
tenses :-
    IR1 = clause(see, perfect, pos, np(boy, sg, def, []), pron(3, sg, f)),
    findall(L-T, ( member(L, [english, spanish, italian, french]), typology_write(L, IR1, T) ), Ts1),
    must('the boy has seen her, four times', Ts1,
         [english-'The boy has seen her.', spanish-'El niño la ha visto.',
          italian-'Il ragazzo l\'ha vista.', french-'Le garçon l\'a vue.']),
    typology_translate(english, italian, 'The girls have gone.', I2),
    must('essere, and the participle agrees with the subject', I2, 'Le ragazze sono andate.'),
    typology_translate(english, french, 'The boy will not see the dog.', F3),
    must('the future', F3, 'Le garçon ne verra pas le chien.'),
    typology_translate(french, english, 'N\'a-t-il pas vu le chien?', E4),
    must('the negation and the pronoun after the auxiliary', E4, 'Has he not seen the dog?').

%% 28. THE POLITE YOU. pron(polite, Number, Kind) is the polite `you': its
%% verb takes the form ty_polite/3 maps it to (Spanish and Italian one
%% person the third person's, `usted ve', `Lei vede'; French and Persian
%% the second plural's, `vous voyez', `شما می‌بینید'), and it is never a
%% dropped subject. English `you' is both, the familiar reading first.
polite :-
    IR1 = clause(see, present, pos, pron(polite, sg, _), np(dog, sg, def, [])),
    findall(L-T, ( member(L, [spanish, italian, french]), typology_write(L, IR1, T) ), Ts1),
    must('the polite you sees the dog', Ts1,
         [spanish-'Usted ve al perro.', italian-'Lei vede il cane.', french-'Vous voyez le chien.']),
    typology_translate(spanish, french, 'Ustedes no vieron al perro.', F2),
    must('ustedes is vous', F2, 'Vous ne vîtes pas le chien.'),
    typology_translate(english, spanish, 'You see the dog.', S3),
    must('English you is the familiar first', S3, 'Ves al perro.').

%% 29. GERMAN. A template with cases: a role or an adposition gives its
%% noun phrase a case (ty_case/3, ty_case_after/3), which the article, the
%% noun and an adjective's ending take (`den kleinen Hund', `mit den
%% Hunden'). The verb stands second, and the last part of a verb of two
%% at the end (`hat ... gesehen'); a relative clause has its verb last and
%% commas round it. `nicht' stands at the end, and an indefinite object
%% takes `kein' in its place.
german :-
    typology_load(german),
    typology_translate(english, german, 'The boy has not seen the small dog.', G1),
    must('the verb second, nicht before the participle', G1, 'Der Junge hat den kleinen Hund nicht gesehen.'),
    typology_translate(english, german, 'The dog that the girl saw sleeps in the house.', G2),
    must('a relative clause, its verb last, between commas', G2, 'Der Hund, den das Mädchen sah, schläft im Haus.'),
    typology_write(german, clause(see, present, neg, np(boy, sg, def, []), np(dog, sg, indef, [])), G3),
    must('kein for an indefinite object', G3, 'Der Junge sieht keinen Hund.'),
    typology_translate(german, spanish, 'Wen hat das Mädchen gesehen?', S4),
    must('a question word in its case', S4, '¿A quién ha visto la niña?').

%% 30. A SENSE OF ITS OWN, AND THE REFERENCE SENTENCES. A hand row gives one
%% sense of an English word a meaning of its own (ty_meaning_sense/2):
%% Spanish and Italian `marzo', the month, is march_month, so it no longer
%% becomes `marcha' or `marcia', the walk, and its class line gives the
%% month's topics to it alone. templates/references.pl's sentences keep
%% their readings: typology_references/2 names any that does not, and in
%% live mode the topics a model gives that would take one away are refused.
senses :-
    typology_translate(spanish, italian, 'El niño duerme en marzo.', I1),
    must('marzo is the month', I1, 'Il ragazzo dorme in marzo.'),
    typology_translate(spanish, italian, 'El niño ve la marcha.', I2),
    must('marcha is the walk', I2, 'Il ragazzo vede la marcia.'),
    typology_references(spanish, F),
    must('every Spanish reference sentence holds', F, []).

%% 31. THE COPULA'S FUTURE AND PERFECT. A template's copula rows name the
%% future and the perfect too (`will be', `ha sido', `wird ... sein'). An
%% Italian participle agrees with the subject (`agree(stato)': `è stata',
%% `sono state'), and German splits a copula of two words as it splits a
%% verb: the second word at the end, or before the verb in a relative
%% clause. An English echo keeps the first word alone (`Yes, it will.').
copula_tenses :-
    typology_translate(english, german, 'The dog will be small.', G1),
    must('wird at the second place, sein at the end', G1, 'Der Hund wird klein sein.'),
    typology_translate(english, italian, 'The house has been big.', I2),
    must('the participle agrees with the subject', I2, 'La casa è stata grande.'),
    typology_translate(english, french, 'The dog has not been small.', F3),
    must('ne ... pas round the first word', F3, 'Le chien n\'a pas été petit.'),
    typology_write(german, clause(sleep, present, pos, rel(np(dog, sg, def, []), copula(future, pos, gap, adj([small]))), none), G4),
    must('a relative clause, both copula words last', G4, 'Der Hund, der klein sein wird, schläft.'),
    typology_answer(english, question(copula(future, pos, np(dog, sg, def, []), adj([small]))), pos, echo, A5),
    must('the echo keeps the first word', A5, 'Yes, it will.').

%% 32. THE IMPERFECT, THE CONDITIONAL AND THE PLUPERFECT. Rows of the hand
%% verbs and of the import (`veía', `vedrebbe'), and the pluperfect a
%% pattern as the perfect is (`había visto', `hatte ... gesehen', `era
%% andata'). A tense a language has no form of is written as another
%% (ty_tense_like/4): English and German write the imperfect as the past.
other_tenses :-
    typology_translate(spanish, english, 'El niño veía al perro.', E1),
    must('the imperfect written as the past', E1, 'The boy saw the dog.'),
    typology_translate(english, italian, 'The boy would see the dog.', I2),
    must('the conditional', I2, 'Il ragazzo vedrebbe il cane.'),
    typology_translate(spanish, german, 'El niño había visto al perro.', G3),
    must('the pluperfect, its participle at the end', G3, 'Der Junge hatte den Hund gesehen.'),
    typology_translate(italian, french, 'La ragazza era andata.', F4),
    must('the pluperfect of a verb of the class essere and être', F4, 'La fille était allée.'),
    typology_translate(italian, spanish, 'I medici mangerebbero le mele.', S5),
    must('an imported verb\'s conditional', S5, 'Los médicos comerían las manzanas.').

%% 33. THE NEGATIVE ARTICLE OF A SUBJECT, AND FRENCH PAS DE. The roles
%% whose indefinite phrase takes the negative article in a negative clause
%% are the template's (ty_negative_article_roles/2): German's subject too
%% (`Kein Hund schläft.'). French keeps its negation beside the article
%% (ty_negative_article_keeps/1): `ne ... pas de'.
negative_article :-
    typology_translate(english, german, 'A dog does not sleep.', G1),
    must('kein for a subject', G1, 'Kein Hund schläft.'),
    typology_translate(english, french, 'The boy does not see a dog.', F2),
    must('pas de for an object', F2, 'Le garçon ne voit pas de chien.'),
    typology_translate(german, french, 'Der Junge sieht keine Tiere.', F3),
    must('de before a vowel', F3, 'Le garçon ne voit pas d\'animaux.'),
    typology_write(french, copula(present, neg, np(dog, sg, def, []), np(animal, sg, indef, [])), F4),
    must('a predicate keeps its article', F4, 'Le chien n\'est pas un animal.').

%% 34. A PREDICATE'S ADJECTIVES JOINED BY AND. ty_and/2 gives the words
%% before a copula's last predicate adjective, a comma before each of the
%% others; a noun phrase's adjectives stay as they are.
predicate_and :-
    typology_translate(english, german, 'The dog is small and black.', G1),
    must('und before the last', G1, 'Der Hund ist klein und schwarz.'),
    typology_translate(german, spanish, 'Der Hund ist klein, schwarz und groß.', S2),
    must('a comma before the others', S2, 'El perro es pequeño, negro y grande.'),
    typology_write(spanish, copula(present, pos, np(dog, sg, def, []), adj([small, important])), S3),
    must('y is e before the sound i', S3, 'El perro es pequeño e importante.'),
    typology_translate(english, persian, 'The dog is small and black.', P4),
    must('and in Persian', P4, 'سگ کوچک و سیاه است.').

%% 35. THE MONTHS. A noun of a topic ty_bare_topic/2 names takes no
%% definite article (`in March', `en marzo', `in gennaio'), where German
%% keeps it (`im März'); ty_adposition_topic/4 gives an adposition its
%% words before a noun of a topic (French `en mars', where `in' is `dans').
months :-
    typology_translate(spanish, english, 'El niño duerme en marzo.', E1),
    must('no article, and the capital', E1, 'The boy sleeps in March.'),
    typology_translate(english, french, 'The boy sleeps in March.', F2),
    must('en before a month', F2, 'Le garçon dort en mars.'),
    typology_translate(english, german, 'The boy sleeps in March.', G3),
    must('German keeps the article', G3, 'Der Junge schläft im März.').

%% 36. THE GERMAN POSSESSIVE PRONOUNS. A stem of the possessor and the
%% ending of the possessed's gender, number and case (`mein', `meinen',
%% `meinem'), the case asked of the phrase where a condition names one; an
%% adjective after one takes the mixed declension, as after `ein'.
german_possessives :-
    typology_translate(english, german, 'The boy sees my small dog.', G1),
    must('the accusative, the mixed declension', G1, 'Der Junge sieht meinen kleinen Hund.'),
    typology_translate(english, german, 'The boy sleeps with my small dog.', G2),
    must('the dative after mit', G2, 'Der Junge schläft mit meinem kleinen Hund.'),
    typology_translate(german, spanish, 'Unser Haus ist groß.', S3),
    must('unser, read', S3, 'Nuestra casa es grande.').

%% 37. GERMAN: AN ADJUNCT FIRST, THE VERB SECOND. ty_adjunct_front(L, v2)
%% reads a statement with an adjunct first and the verb before the subject
%% (`Heute schläft der Hund.'), in a main clause; the writer keeps the
%% template's own place, at the end.
german_v2 :-
    typology_translate(german, english, 'Heute schläft der Hund.', E1),
    must('read with the verb second', E1, 'The dog sleeps today.'),
    typology_translate(english, german, 'The dog sleeps today.', G2),
    must('written at the end', G2, 'Der Hund schläft heute.'),
    ( typology_read(german, 'Heute der Hund schläft.', _) -> R3 = read ; R3 = refused ),
    must('the verb third is no German', R3, refused).

%% 38. GERMAN DESSEN AND DEREN. A possessive relative pronoun's row may
%% name the head's features, head(Features), where Spanish `cuyo' names
%% the possessed's: German `dessen' after a masculine or a neuter head,
%% `deren' after a feminine or a plural one. The possessed after it takes
%% no article, its adjectives strong.
german_dessen :-
    typology_translate(english, german, 'The boy whose dog sleeps sleeps.', G1),
    must('dessen after a masculine head', G1, 'Der Junge, dessen Hund schläft, schläft.'),
    typology_translate(german, english, 'Die Katze, deren kleinen Hund der Junge sieht, schläft.', E2),
    must('deren after a feminine head', E2, 'The cat whose small dog the boy sees sleeps.'),
    ( typology_read(german, 'Der Junge, deren Hund schläft, schläft.', _) -> R3 = read ; R3 = refused ),
    must('deren after a masculine head is no German', R3, refused).

%% 39. GERMAN: AN OBJECT FIRST, THE VERB SECOND. ty_object_front(L, v2)
%% reads a statement with its object first, where the first word cannot
%% begin a subject (`den', `einen', `keinen', `ihn'); `die' and `das' may,
%% so `Die Katze sieht das Mädchen.' keeps its one reading. The writer puts
%% the subject first.
german_object_first :-
    typology_translate(german, english, 'Den Hund sieht der Junge.', E1),
    must('the object first', E1, 'The boy sees the dog.'),
    typology_translate(english, german, 'The boy sees the dog.', G2),
    must('written with the subject first', G2, 'Der Junge sieht den Hund.'),
    typology_translate(german, english, 'Die Katze sieht das Mädchen.', E3),
    must('die may begin a subject', E3, 'The cat sees the girl.').

%% 40. THE BRIDGE TO TRANSLATE.PL (Phase 6). typology_reason_ir/2 maps the
%% typology IR to the term translate.pl reads and writes, ir(S, Stop), and
%% back, for the shapes the two have alike, in the English template's
%% words; test/typology.pl holds the two translators to the same Spanish
%% over a shared set of sentences. A shape the other has not fails.
bridge :-
    typology_read(english, 'The dog does not see the boy.', IR),
    typology_reason_ir(IR, R),
    must('over the bridge', R,
         ir(s(none, np(det(article, the, w(the, lower)), none, [], w(dog, lower), singular),
              g(sees, present, simple, yes),
              [obj(np(det(article, the, w(the, lower)), none, [], w(boy, lower), singular))]), 46)),
    typology_reason_ir(IR2, ir(s(none, np(det(article, the, w(the, lower)), none, [], w(dogs, lower), plural),
                                 g(sleeps, past, simple, no), [adv(w(today, lower))]), 46)),
    must('and back, a noun read in its plural', IR2,
         clause(sleep, past, pos, np(dog, pl, def, []), none, [adv(today)])),
    typology_write(spanish, IR2, S),
    must('written by the template', S, 'Los perros durmieron hoy.'),
    ( typology_reason_ir(clause(see, present, pos, pron(1, sg, _), np(dog, sg, def, [])), _) -> R3 = bridged ; R3 = no_shape ),
    must('a pronoun has no shape on the other side yet', R3, no_shape).

%% 41. THE BLANK TEMPLATE. templates/template.pl is every slot of the
%% template with every choice (typology_template/1 writes it for a name,
%% typology_import(template) the file): a choice is a row of code, which a
%% new language keeps or deletes, and a slot of words is its shape in a
%% comment with another language's row as an example.
blank_template :-
    with_output_to(string(S), typology_template(klingon)),
    split_string(S, "\n", "", Lines),
    include([L]>>sub_string(L, 0, _, _, 'ty_'), Lines, Choices),
    length(Choices, N1),
    must('the choices, each a row of code', N1, 99),
    ( member(L2, Lines), sub_string(L2, 0, _, _, '%% ty_noun(klingon, Meaning, Gender') -> R2 = shape ; R2 = none ),
    must('a slot of words, its shape', R2, shape),
    ( member(L3, Lines), sub_string(L3, 0, _, _, '%%   e.g. ty_noun_in(english, dog,') -> R3 = example ; R3 = none ),
    must('and an example', R3, example).

%% 42. THE CLASSES FIRST, THEN THE ITEMS: the English nouns. A class of the
%% plural is one fact of endings (ty_noun_class/3), a noun of a class one
%% fact (ty_noun_in/6; templates/english-nouns.pl holds some 20 000, from
%% the vocabularies and lexicon/), and an irregular noun one ty_noun/6 fact
%% with its plural; typology_load/1 makes each plural from its class.
english_noun_classes :-
    ( ty_noun(english, city, _, _, _, P1) -> true ; P1 = none ),
    must('a regular noun: the class''s y-ies', P1, cities),
    ( ty_noun(english, crisis, _, _, _, P2) -> true ; P2 = none ),
    must('a noun of the class is-es', P2, crises),
    ( ty_noun(english, child, _, _, _, P3) -> true ; P3 = none ),
    must('an irregular noun, its one fact', P3, children),
    typology_read(english, 'The farmers watched the crises.', IR4),
    must('read', IR4, clause(watch, past, pos, np(farmer, pl, def, []), np(crisis, pl, def, []))).

%% 43. THE ENGLISH VERBS: the classes of the conjugation, then the verbs.
%% A class is one fact of parts and rules (ty_conjugation/3), a verb of a
%% class one fact (ty_verb_in/4; templates/english-verbs.pl holds some
%% 3 800), an irregular verb one fact with the parts its class does not
%% make (ty_irregular_verb/5: see, [past(sg)-saw, participle-seen]); the
%% import puts a verb of one vowel before a consonant that doubles in the
%% class double (ty_class_when/4: stop, stopped).
english_verb_classes :-
    ( ty_verb(english, study, past, sg, pos, [W1]) -> true ; W1 = none ),
    must('a regular verb: the class''s y-ied', W1, studied),
    ( ty_verb(english, stop, past, sg, pos, [W2]) -> true ; W2 = none ),
    must('the class double', W2, stopped),
    ( ty_participle(english, write, W3) -> true ; W3 = none ),
    must('an irregular verb''s own participle', W3, written),
    ( ty_verb(english, write, present, sg, pos, [W4]) -> true ; W4 = none ),
    must('and its class''s present', W4, writes),
    typology_read(english, 'The girl has studied the book.', IR5),
    must('read', IR5, clause(study, perfect, pos, np(girl, sg, def, []), np(book, sg, def, []))).

%% 44. THE ENGLISH ADJECTIVES AND ADVERBS: one fact each. An English
%% adjective has one form, so it is one ty_adjective/5 fact, its word its
%% meaning (templates/english-adjectives.pl, some 17 700), and an adverb one
%% ty_adverb/3 fact (-adverbs.pl, some 1 080), both from lexicon/ and the
%% vocabularies; ty_closed/2's words of grammar are neither. Every English
%% row now has a file of its kind, so there is no English words file.
english_modifiers :-
    typology_read(english, 'The team played poorly.', IR1),
    must('an imported adverb', IR1, clause(play, past, pos, np(team, sg, def, []), none, [adv(poorly)])),
    typology_read(english, 'The wine was unclouded.', IR2),
    must('an imported adjective', IR2, copula(past, pos, np(wine, sg, def, []), adj([unclouded]))),
    ( ty_adverb(english, very, _) -> W3 = adverb ; W3 = grammar ),
    must('very has its grammar since 1.90.0, a row of the template\'s own', W3, adverb).

%% 45. COORDINATION (step 3 of the English goal, 1.59.0): and(Xs) and or(Xs)
%% where a noun phrase stands, and(Cs), or(Cs) and but(Cs) of two clauses.
%% The words are ty_and/2's and ty_conjunction/3's; an and of noun phrases
%% is plural, an or its last item's number; a list is written `A, B and C',
%% and English reads `A, B, and C' too (ty_serial_comma/1).
coordination :-
    B = np(boy, sg, def, []), G = np(girl, sg, def, []), D = np(dog, sg, def, []),
    typology_read(english, 'The boy and the girl see the dog.', IR1),
    must('two subjects, a plural verb', IR1, clause(see, present, pos, and([B, G]), D)),
    ( typology_read(english, 'The boy and the girl sees the dog.', _) -> R2 = read ; R2 = refused ),
    must('a singular verb is refused', R2, refused),
    typology_write(spanish, clause(see, present, pos, B, and([D, G])), W3),
    must('Spanish puts the mark before each object', W3, 'El niño ve al perro y a la niña.'),
    typology_read(english, 'The boy sleeps but the girl sees the dog.', IR4),
    must('two clauses', IR4, but([clause(sleep, present, pos, B, none), clause(see, present, pos, G, D)])),
    typology_write(german, IR4, W5),
    must('German writes a comma before aber', W5, 'Der Junge schläft, aber das Mädchen sieht den Hund.').

%% 46. THE VERBS OF ONE SUBJECT (1.60.0): the second clause of a coordination
%% may say no subject, same in the IR, the first clause's; its verb agrees
%% with that subject, and each language writes no subject there.
coordination_same :-
    typology_read(english, 'The boys sleep and see the dog.', IR1),
    must('same is the first clause''s subject', IR1,
         and([clause(sleep, present, pos, np(boy, pl, def, []), none),
              clause(see, present, pos, same, np(dog, sg, def, []))])),
    ( typology_read(english, 'The boys sleep and sees the dog.', _) -> R2 = read ; R2 = refused ),
    must('and its verb agrees with it', R2, refused),
    typology_write(italian, and([clause(sleep, present, pos, np(girl, sg, def, []), none),
                                 copula(present, pos, same, adj([small]))]), W3),
    must('Italian, its adjective agreeing with the girl', W3, 'La ragazza dorme ed è piccola.').

%% 47. ADJECTIVES AND ADVERBS JOINED INSIDE A PHRASE (1.61.0): and(As) as one
%% adjective of a noun phrase, each item in its own form (German endings,
%% Spanish agreement), and adv(and(Ms)) as one adjunct.
coordination_inside :-
    typology_read(english, 'The boy lives in vexed and troubled times.', IR1),
    must('two adjectives of one noun', IR1,
         clause(live, present, pos, np(boy, sg, def, []), none, [pp(in, np(time, pl, indef, [and([vexed, troubled])]))])),
    typology_write(german, clause(see, present, pos, np(boy, sg, def, []), np(dog, sg, indef, [and([small, black])])), W2),
    must('German declines each', W2, 'Der Junge sieht einen kleinen und schwarzen Hund.'),
    typology_read(english, 'The boy sleeps slowly and quietly.', IR3),
    must('two adverbs', IR3, clause(sleep, present, pos, np(boy, sg, def, []), none, [adv(and([slowly, quietly]))])).

%% 48. NAMES (1.62.0, the translator's first step, TRANSLATOR-PLAN.md):
%% name(Meaning) where a noun phrase stands. A name's words are written
%% with a capital that no table has, or a row's (ty_name/5, from the census
%% names and WordNet's places in lexicon/ and Apertium's proper nouns in
%% corpus/raw/); its meaning is the English name, so Italian `Socrate' is
%% name('Socrates'). At a sentence's start a capital says nothing: only a
%% row, or a name's word after it, makes the first word a name.
names :-
    typology_read(english, 'Socrates is human.', IR1),
    must('a name of a row', IR1, copula(present, pos, name('Socrates'), adj([human]))),
    typology_write(italian, IR1, W2),
    must('written in Italian', W2, 'Socrate è umano.'),
    typology_read(english, 'The dog sees John Smith.', IR3),
    must('two words with a capital', IR3, clause(see, present, pos, np(dog, sg, def, []), name('John Smith'))),
    typology_write(spanish, IR3, W4),
    must('Spanish marks a person''s name', W4, 'El perro ve a John Smith.'),
    typology_write(spanish, copula(present, pos, name('Mary'), adj([small])), W5),
    must('and its adjective agrees with the name''s gender', W5, 'Mary es pequeña.'),
    ( typology_read(english, 'Zorblax is a short crumbly cookie.', _) -> R6 = read ; R6 = refused ),
    must('an unknown first word is no name', R6, refused).

%% 49. DETERMINERS AND QUANTIFIERS (1.63.0, the translator's second step):
%% a determiner is a definiteness of its own, np(human, sg, every, []),
%% with its article's words in each language (an article of two words too:
%% Spanish `todos los'); a quantifier pronoun is qp(Quantifier, Kind)
%% where a noun phrase stands, singular in every language.
quantifiers :-
    typology_read(english, 'Every human is mortal.', IR1),
    must('every', IR1, copula(present, pos, np(human, sg, every, []), adj([mortal]))),
    typology_write(italian, IR1, W2),
    must('Italian ogni', W2, 'Ogni umano è mortale.'),
    typology_read(english, 'Something is mortal.', IR3),
    must('a quantifier pronoun', IR3, copula(present, pos, qp(some, thing), adj([mortal]))),
    typology_write(french, clause(sleep, present, pos, qp(every, person), none), W4),
    must('French everyone, in its singular form', W4, 'Tout le monde dort.'),
    typology_write(italian, clause(sleep, present, pos, np(friend, pl, all, []), none), W5),
    must('Italian all, its second word by its sound', W5, 'Tutti gli amici dormono.').

%% 50. THE BARE SINGULAR NOUN (1.64.0, the translator's third step):
%% np(music, sg, mass, []), a singular noun with no article, read after the
%% other readings. No table says which nouns are mass nouns, so a bare
%% noun is no person and no animal, and its word is no adjective and no
%% other noun's plural. Persian, whose definite noun has no article either,
%% writes it as def (ty_definite_like/3).
mass :-
    typology_read(english, 'A person likes music.', IR1),
    must('a bare noun', IR1, clause(like, present, pos, np(person, sg, indef, []), np(music, sg, mass, []))),
    typology_write(italian, clause(drink, present, pos, np(boy, sg, def, []), np(water, sg, mass, [])), W2),
    must('Italian', W2, 'Il ragazzo beve acqua.'),
    %% (`swims', no noun's word: `Cat sleeps.' is a noun compound since 1.87.0)
    ( typology_read(english, 'Cat swims.', _) -> R3 = read ; R3 = refused ),
    must('an animal is no bare noun', R3, refused).

%% 51. THE SUBORDINATE CLAUSE (1.65.0, the translator's fourth step):
%% sub(Kind, Main, Clause), a statement and a clause of if, when or
%% because (ty_subordinator/3), after it, or before it where the language
%% allows (ty_subordinate_first/1); German's verb stands last in it.
subordinate :-
    typology_read(english, 'Something is mortal if it is human.', IR1),
    must('an if clause', IR1, sub(if, copula(present, pos, qp(some, thing), adj([mortal])),
                                  copula(present, pos, pron(3, sg, n), adj([human])))),
    typology_read(english, 'If the dog sleeps, the boy sleeps.', IR2),
    typology_write(german, IR2, W3),
    must('German, the clause after, its verb last', W3, 'Der Junge schläft, wenn der Hund schläft.').

%% 52. A NOUN PHRASE ALONE (1.81.0): phrase(NP), a sentence that says no
%% clause, read after every other reading and written in every language.
phrases :-
    typology_read(english, 'The portals of the cathedral.', IR1),
    must('a phrase alone', IR1, phrase(of(np(cathedral, sg, def, []), np(portal, pl, def, [])))),
    typology_write(spanish, IR1, W2),
    must('in Spanish', W2, 'Los portales de la catedral.'),
    findall(IR3, typology_read(english, 'The dog sleeps.', IR3), IRs3),
    must('a clause is no phrase', IRs3, [clause(sleep, present, pos, np(dog, sg, def, []), none)]).

%% 53. A COMMAND (1.82.0): a clause in the imperative, a tense whose verb
%% forms are ty_tense_form/5 rows (English: the present's plural form, `do
%% not' before it), its subject you said by no words.
commands :-
    once(typology_read(english, 'Construct a proof.', IR1)),
    IR1 = clause(V1, T1, _, S1, O1),
    must('a command', V1-T1-O1, construct-imperative-np(proof, sg, indef, [])),
    S1 = pron(P1, N1, _),
    must('its subject you, of the second person', P1-N1, 2-sg),
    typology_write(english, clause(open, imperative, neg, pron(2, _, _), np(door, sg, def, [])), W2),
    must('not to', W2, 'Do not open the door.').

%% 54. A NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT (1.83.0): np_pp(NP,
%% pp(Prep, X)), where the template keeps the phrase after its noun phrase
%% (ty_noun_adposition(L, after)); a phrase after an object is the clause's
%% adjunct first.
noun_adpositions :-
    typology_read(english, 'The man with the hat sleeps.', IR1),
    must('a subject with its phrase', IR1,
         clause(sleep, present, pos, np_pp(np(man, sg, def, []), pp(with, np(hat, sg, def, []))), none)),
    typology_write(german, clause(sleep, present, pos, np_pp(np(dog, sg, def, []), pp(in, np(house, sg, def, []))), none), W2),
    must('in German', W2, 'Der Hund im Haus schläft.'),
    once(typology_read(english, 'He sees a dog with a telescope.', IR3)),
    must('after an object, the clause\'s adjunct first', IR3,
         clause(see, present, pos, pron(3, sg, m), np(dog, sg, indef, []), [pp(with, np(telescope, sg, indef, []))])).

%% 55. THE OTHER PREPOSITIONS (1.84.0): a ty_adposition/3 row each in the
%% English template, of one word or two (`out of'); a row is all a new
%% adposition needs.
prepositions :-
    typology_read(english, 'He fell into a trap.', IR1),
    must('into', IR1, clause(fall, past, pos, pron(3, sg, m), none, [pp(into, np(trap, sg, indef, []))])),
    once(typology_read(english, 'She looked out of her tent.', IR2)),
    IR2 = clause(_, _, _, _, _, [pp(P2, _)]),
    must('a preposition of two words', P2, out_of).

%% 56. A CLAUSE WITH NO SUBJECT (1.86.0), where the template has
%% ty_subject_unsaid(L, 3): its subject pron(3, sg, zero), someone the text
%% does not name. A language that drops a subject writes it so.
unsaid_subjects :-
    typology_read(english, 'Took the joke well.', IR1),
    must('no subject', IR1, clause(take, past, pos, pron(3, sg, zero), np(joke, sg, def, []), [adv(well)])),
    typology_write(spanish, clause(sleep, past, pos, pron(3, sg, zero), none), W2),
    must('in Spanish', W2, 'Durmió.').

%% 57. A NOUN BEFORE A NOUN (1.87.0): n(M), last among the IR's
%% adjectives, written where the template's ty_noun_modifier/2 row says:
%% before the noun, joined to it, or after it with words.
noun_modifiers :-
    typology_read(english, 'Black leather jackets.', IR1),
    must('read', IR1, phrase(np(jacket, pl, indef, [black, n(leather)]))),
    typology_write(spanish, IR1, W2),
    must('in Spanish', W2, 'Chaquetas negras de pellejo.'),
    typology_write(german, phrase(np(house, sg, indef, [big, n(dog)])), W3),
    must('in German, one word', W3, 'Ein großes Hundhaus.').

%% 58. AN ADJECTIVE WITH AN ADPOSITION PHRASE (1.88.0): ap(A, pp(Prep, NP)),
%% an item of a copula's predicate's adjectives, the phrase after the
%% adjective or before it as the template's ty_adjective_complement/2 row
%% says; `of' begins such a phrase and no other.
adjective_phrases :-
    typology_read(english, 'He was aware of the danger.', IR1),
    must('read', IR1, copula(past, pos, pron(3, sg, m), adj([ap(aware, pp(of, np(danger, sg, def, [])))]))),
    typology_write(spanish, IR1, W2),
    must('in Spanish', W2, 'Él era consciente del peligro.'),
    typology_write(german, copula(present, pos, np(dog, sg, def, []), adj([ap(big, pp(in, np(house, sg, def, [])))])), W3),
    must('in German, the phrase first', W3, 'Der Hund ist im Haus groß.').

%% 59. AN ADVERB THAT GRADES AN ADJECTIVE (1.90.0): adv(M, A), an item of
%% a noun phrase's or a copula's predicate's adjectives, the adverb where
%% the template's ty_adjective_adverb/2 row says (before it in all six);
%% the adjective agrees and declines as a plain one does.
graded_adjectives :-
    typology_read(english, 'The very big dog sleeps.', IR1),
    must('read', IR1, clause(sleep, present, pos, np(dog, sg, def, [adv(very, big)]), none)),
    typology_write(german, IR1, W2),
    must('in German, declined', W2, 'Der sehr große Hund schläft.').

%% 60. AN ADJECTIVE WITH AN ADPOSITION PHRASE IN A NOUN PHRASE (1.91.0):
%% ap(A, pp(Prep, NP)), the last item of the noun phrase's adjectives,
%% after the noun where the template's ty_adjective_phrase_noun/2 says
%% after (English), where the adjectives stand where it says with (the
%% other five), declined as they are. It is read only where the words have
%% no reading without it: `a special kind of paint' keeps its adjective.
adjectives_after_noun :-
    typology_read(english, 'A calyx adnate to the ovary.', IR1),
    must('read', IR1, phrase(np(calyx, sg, indef, [ap(adnate, pp(to, np(ovary, sg, def, [])))]))),
    IR2 = clause(sleep, present, pos, np(dog, sg, def, [ap(big, pp(in, np(house, sg, def, [])))]), none),
    typology_write(spanish, IR2, W2),
    must('in Spanish, after the noun', W2, 'El perro grande en la casa duerme.'),
    typology_write(german, IR2, W3),
    must('in German, before the noun, declined', W3, 'Der im Haus große Hund schläft.'),
    typology_read(english, 'A special kind of paint.', IR4),
    must('a special kind', IR4, phrase(of(np(paint, sg, mass, []), np(kind, sg, indef, [special])))).

%% 61. A WORD WRITTEN ONLY WITH A CAPITAL (1.92.0): lexicon/capital.txt,
%% WordNet's adjectives that have a capital alone, makes a ty_capital/3
%% row of the English import for each, so the word is read from its
%% capital and written with it; its meaning is the small word.
capital_adjectives :-
    typology_read(english, 'The Guyanese capital.', IR1),
    must('read', IR1, phrase(np(capital, sg, def, [guyanese]))),
    typology_write(english, IR1, W2),
    must('written with its capital', W2, 'The Guyanese capital.'),
    typology_write(spanish, IR1, W3),
    must('and in Spanish with none', W3, 'La capital guyanesa.').

%% 62. A BARE NOUN AFTER A POSSESSOR'S WORD (1.93.0) may be one whose word
%% is an adjective's too, where the words have no reading without it: no
%% adjective stands alone after `of'.
of_bare_nouns :-
    typology_read(english, 'The incarnation of evil.', IR1),
    must('read', IR1, phrase(of(np(evil, sg, mass, []), np(incarnation, sg, def, [])))),
    typology_read(english, 'The big dog is red.', IR2),
    must('a predicate adjective stays one', IR2, copula(present, pos, np(dog, sg, def, [big]), adj([red]))).

%% 63. A PHRASAL VERB (1.94.0) is its verb's words and a particle after
%% them, one meaning of WordNet's (throw_out), before the object; read
%% where the plain verb is no reading.
phrasal_verbs :-
    typology_read(english, 'The mayor threw out the first ball.', IR1),
    must('read', IR1, clause(throw_out, past, pos, np(mayor, sg, def, []), np(ball, sg, def, [first]))),
    typology_write(english, clause(throw_out, future, neg, pron(3, sg, m), np(ball, sg, def, [])), W2),
    must('written in any tense', W2, 'He will not throw out the ball.'),
    typology_read(english, 'The dog sat on the mat.', IR3),
    must('a preposition stays one', IR3, clause(sit, past, pos, np(dog, sg, def, []), none, [pp(on, np(mat, sg, def, []))])).

%% 64. AN INFINITIVE AS A VERB'S OBJECT (1.95.0): `to' and the verb, its
%% object and adjuncts, after a verb that may take one (WordNet's frame
%% `Somebody ----s to INFINITIVE'); no words say its subject.
infinitives :-
    typology_read(english, 'He tried to catch her eye.', IR1),
    must('read', IR1, clause(try, past, pos, pron(3, sg, m), inf(catch, of(pron(3, sg, f), np(eye, sg, def, []))))),
    typology_write(english, clause(want, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))), W2),
    must('written', W2, 'The boy wants to see the dog.').

%% 65. AN INFINITIVE AFTER A NOUN, AN ADJECTIVE AND AN OBJECT, AND OF
%% PURPOSE (1.96.0): after a noun, the noun phrase's tail; after an
%% adjective an infinitive may follow, ap(A, inf(...)); after an object of a
%% verb like `cause' (WordNet's `Somebody ----s somebody to INFINITIVE'),
%% the infinitive's clause, whose subject the object is; else, after the
%% object or `in order', an adjunct of purpose.
infinitive_places :-
    typology_read(english, 'A knowing attempt to defraud.', IR1),
    must('after a noun', IR1, phrase(np_pp(np(attempt, sg, indef, [knowing]), inf(defraud, none)))),
    typology_read(english, 'He is glad to help.', IR2),
    must('after an adjective', IR2, copula(present, pos, pron(3, sg, m), adj([ap(glad, inf(help, none))]))),
    typology_read(english, 'He asked her to leave the room.', IR3),
    must('after an object, its subject', IR3, clause(ask, past, pos, pron(3, sg, m), clause(leave, infinitive, pos, pron(3, sg, f), np(room, sg, def, [])))),
    typology_read(english, 'He used pressure to stop the bleeding.', IR4),
    must('of purpose', IR4, clause(use, past, pos, pron(3, sg, m), np(pressure, sg, mass, []), [inf(stop, np(bleeding, sg, def, []))])),
    typology_write(english, IR4, W5),
    must('written', W5, 'He used pressure to stop the bleeding.').

%% 66. THE INFINITIVE IN THE OTHER LANGUAGES (1.97.0): no word before it in
%% Spanish, Italian and French, its form a row of the tense infinitive; a
%% verb says its own words before it (`tener que', `essayer de'); German
%% says `zu' and puts the verb last; one of purpose says `para', `per',
%% `pour' or `um'. The IR is English's.
infinitive_languages :-
    typology_read(english, 'The boy wants to see the dog.', IR1),
    typology_write(spanish, IR1, W1),
    must('English into Spanish', W1, 'El niño quiere ver al perro.'),
    IR2 = clause(try, present, pos, np(boy, sg, def, []), inf(see, np(dog, sg, def, []))),
    typology_write(french, IR2, W2),
    must('French, the verb\'s own word', W2, 'Le garçon essaie de voir le chien.'),
    typology_write(german, IR2, W3),
    must('German, zu and the verb last', W3, 'Der Junge versucht den Hund zu sehen.'),
    typology_write(italian, clause(sleep, present, pos, np(boy, sg, def, []), none, [inf(see, np(dog, sg, def, []))]), W4),
    must('Italian, of purpose', W4, 'Il ragazzo dorme per vedere il cane.').

%% 67. THE PASSIVE (1.98.0): a clause in a tense pass(T), its subject the
%% verb's patient and its words a ty_tense_form/5 row of pass(T) (English
%% [was, participle], [will, be, participle], [has, been, participle]); an
%% agent `by NP' is an adjunct. It is read after every other reading, so
%% `He was killed.' stays the copula and the adjective first.
passive :-
    typology_read(english, 'The pass was fumbled.', IR1),
    must('the passive', IR1, clause(fumble, pass(past), pos, np(pass, sg, def, []), none)),
    typology_read(english, 'The game was interrupted by a brief shower.', IR2),
    must('with its agent', IR2, clause(interrupt, pass(past), pos, np(game, sg, def, []), none, [pp(by, np(shower, sg, indef, [brief]))])),
    typology_write(english, clause(fumble, pass(perfect), neg, np(pass, pl, def, []), none), W3),
    must('written in another tense', W3, 'The passes have not been fumbled.'),
    typology_read(english, 'He was killed.', IR4),
    must('the copula first', IR4, copula(past, pos, pron(3, sg, m), adj([killed]))).

%% 68. THE PASSIVE IN MORE PLACES, AND AN ADVERB INSIDE THE VERB (1.99.0):
%% a relative clause's passive, a passive infinitive (the tense
%% pass(infinitive), English [to, be, participle]) and a passive with no
%% subject; and, where the template has ty_adverb_inside/1, an adverb inside
%% a verb's words or before them, the clause's first adjunct, which the
%% writer puts after the verb.
passive_places :-
    typology_read(english, 'The dog that was fed sleeps.', IR1),
    must('in a relative clause', IR1, clause(sleep, present, pos, rel(np(dog, sg, def, []), clause(feed, pass(past), pos, gap, none)), none)),
    typology_read(english, 'The machine needs to be serviced.', IR2),
    must('a passive infinitive', IR2, clause(need, present, pos, np(machine, sg, def, []), clause(service, pass(infinitive), pos, pron(3, sg, zero), none))),
    typology_read(english, 'The area is well populated.', IR3),
    must('an adverb inside the verb', IR3, clause(populate, pass(present), pos, np(area, sg, def, []), none, [adv(well)])),
    typology_write(english, IR3, W3),
    must('written after it', W3, 'The area is populated well.').

%% 69. AN OBJECT AND ITS COMPLEMENT (1.100.0): after a verb of the
%% template's ty_verb_list(L, complement, Base) row, the object and a
%% predicate said of it, an adjective's or a noun phrase's,
%% oc(Object, Predicate); a passive's is the predicate alone, oc(Predicate).
object_complement :-
    typology_read(english, 'He considered the dog small.', IR1),
    must('an object and its complement', IR1, clause(consider, past, pos, pron(3, sg, m), oc(np(dog, sg, def, []), adj([small])))),
    typology_read(english, 'The boy called the dog a hero.', IR2),
    must('a noun phrase as the complement', IR2, clause(call, past, pos, np(boy, sg, def, []), oc(np(dog, sg, def, []), np(hero, sg, indef, [])))),
    typology_read(english, 'The dog was considered small.', IR3),
    must('a passive with a complement', IR3, clause(consider, pass(past), pos, np(dog, sg, def, []), oc(adj([small])))),
    typology_write(english, IR3, W3),
    must('written back', W3, 'The dog was considered small.').

%% 70. THE PASSIVE IN FOUR MORE LANGUAGES (1.101.0): the auxiliary and the
%% participle, rows of pass(T); in Spanish, Italian and French the
%% participle agrees with the subject (participle(subject)), in German it
%% goes to the clause's end.
passive_languages :-
    typology_write(spanish, clause(see, pass(past), pos, np(girl, sg, def, []), none), W1),
    must('Spanish, the participle agreeing', W1, 'La niña fue vista.'),
    typology_load(french),
    typology_write(french, clause(see, pass(perfect), pos, np(girl, pl, def, []), none), W2),
    must('French', W2, 'Les filles ont été vues.'),
    typology_load(german),
    typology_write(german, clause(see, pass(past), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))]), W3),
    must('German, the participle last', W3, 'Das Mädchen wurde vom Jungen gesehen.'),
    typology_read(german, W3, IR3),
    must('read back, von its agent', IR3, clause(see, pass(past), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))])).

%% 71. THE PROGRESSIVE (1.102.0): a clause in a tense prog(T), a form of be
%% and ing, the verb's form in -ing, which the template makes from the
%% verb's base (`die' dying, `run' running, `begin' beginning, a verb of
%% its ing_double list); read after every other reading.
progressive :-
    typology_read(english, 'Pigs were wallowing in the mud.', IR1),
    must('the past progressive', IR1, clause(wallow, prog(past), pos, np(pig, pl, indef, []), none, [pp(in, np(mud, sg, def, []))])),
    typology_write(english, clause(die, prog(present), pos, np(dog, sg, def, []), none), W2),
    must('written', W2, 'The dog is dying.'),
    typology_write(english, clause(begin, prog(past), pos, pron(3, sg, m), none), W3),
    must('a consonant that doubles', W3, 'He was beginning.').

%% 72. THE PROGRESSIVE PASSIVE (1.103.0): a passive in a tense
%% pass(prog(T)), its rows a form of be, `being' and the participle.
progressive_passive :-
    typology_read(english, 'The house is being built.', IR1),
    must('read', IR1, clause(build, pass(prog(present)), pos, np(house, sg, def, []), none)),
    typology_write(english, clause(open, pass(prog(past)), neg, np(door, pl, def, []), none), W2),
    must('written', W2, 'The doors were not being opened.').

%% 73. AN ADPOSITION PHRASE ALONE (1.104.0): phrase(pp(Prep, NP)), a
%% sentence that says no clause, read after the noun phrase alone where
%% the first word may begin an adposition phrase; written in every
%% language as its adposition phrase.
pp_phrase :-
    typology_read(english, 'In direct sunlight.', IR1),
    must('read', IR1, phrase(pp(in, np(sunlight, sg, mass, [direct])))),
    typology_load(german),
    typology_write(german, phrase(pp(in, np(house, sg, def, [big]))), W2),
    must('in German, the contraction', W2, 'Im großen Haus.').

%% 74. AN ADJUNCT BEFORE THE SUBJECT (1.105.0): ty_adjunct_front(english,
%% first), one adposition phrase or adverb first in the clause that begins
%% the sentence, the order otherwise the template's; it is the last of the
%% clause's adjuncts, so the writer puts it at the end. German's v2 puts
%% the verb second after it.
adjunct_first :-
    typology_read(english, 'After the game the dog slept in the house.', IR1),
    must('read', IR1, clause(sleep, past, pos, np(dog, sg, def, []), none, [pp(in, np(house, sg, def, [])), pp(after, np(game, sg, def, []))])),
    typology_write(english, IR1, W1),
    must('written at the end', W1, 'The dog slept in the house after the game.').

%% 75. THE PERFECT PASSIVE IN ITALIAN AND GERMAN (1.106.0): Italian's rows
%% have a word that agrees with the subject as a participle does,
%% agree(stato); German's verb of three puts its two last words at the
%% clause's end, or before the auxiliary where the verb is last.
perfect_passive :-
    typology_load(italian),
    typology_write(italian, clause(see, pass(perfect), pos, np(girl, pl, def, []), none), W1),
    must('Italian, stato agreeing', W1, 'Le ragazze sono state viste.'),
    typology_load(german),
    typology_write(german, clause(see, pass(perfect), pos, np(girl, sg, def, []), none, [pp(by, np(boy, sg, def, []))]), W2),
    must('German, the two last words at the end', W2, 'Das Mädchen ist vom Jungen gesehen worden.'),
    typology_write(german, clause(see, present, pos, np(girl, sg, def, []), rel(np(dog, sg, def, []), clause(see, pass(perfect), pos, gap, none))), W3),
    must('and in a relative clause', W3, 'Das Mädchen sieht den Hund, der gesehen worden ist.').

%% 76. WORDS OF GRAMMAR AS TABLE ROWS (1.107.0): adverbs the import never
%% takes (`always', `rather') read where any adverb stands, and a number
%% or a quantifier is a noun phrase's determiner, as `some' is.
grammar_words :-
    typology_load(english),
    typology_read(english, 'The dog always sleeps.', IR1),
    must('an adverb of grammar', IR1, clause(sleep, present, pos, np(dog, sg, def, []), none, [adv(always)])),
    typology_read(english, 'The board has seven members.', IR2),
    must('a number', IR2, clause(have, present, pos, np(board, sg, def, []), np(member, pl, seven, []))).

%% 77. THE MODALS (1.108.0) are tenses, modal(M), words before the base as
%% `will' is; the short forms of `not' (`doesn't', `couldn't') are rows
%% read after the long forms' and never written.
modals :-
    typology_load(english),
    typology_read(english, 'He can hear the snap of a twig.', IR1),
    must('a modal', IR1, clause(hear, modal(can), pos, pron(3, sg, m), of(np(twig, sg, indef, []), np(snap, sg, def, [])))),
    typology_read(english, 'He couldn\'t see the dog.', IR2),
    must('a short form of not', IR2, clause(see, modal(could), neg, pron(3, sg, m), np(dog, sg, def, []))),
    typology_write(english, IR2, W2),
    must('written in full', W2, 'He could not see the dog.').

%% 78. THE SHORT FORMS OF A PRONOUN AND A VERB (1.110.0): ty_short_form/3
%% rows, each read as its words before anything and never written (`he's'
%% is [he, is]).
short_forms :-
    typology_load(english),
    typology_read(english, 'He\'s family.', IR1),
    must('a short form', IR1, copula(present, pos, pron(3, sg, m), adj([family]))),
    typology_write(english, IR1, W1),
    must('written in full', W1, 'He is family.').

%% 79. A NOUN PHRASE'S EXISTENCE (1.111.0): exist(T, P, NP), the words of
%% ty_existential/2 (English [there]) and the copula that agrees with the
%% noun phrase.
existential :-
    typology_load(english),
    typology_read(english, 'There were millions of flies.', IR1),
    must('there is', IR1, exist(past, pos, of(np(fly, pl, indef, []), np(million, pl, indef, [])))),
    typology_write(english, exist(future, pos, np(dog, sg, indef, [])), W2),
    must('written in a tense', W2, 'There will be a dog.').

%% 80. A BARE NOUN WITH A MODIFIER BEFORE IT (1.112.0) may be a word that
%% is an adjective's too, in a pass of its own after every other.
modified_mass :-
    typology_load(english),
    typology_read(english, 'Humid air.', IR1),
    must('a bare noun after an adjective', IR1, phrase(np(air, sg, mass, [humid]))).

%% 81. AN ADJECTIVE PHRASE ALONE (1.113.0) is phrase(adj(As)), read after
%% every other reading; a person's or an animal's bare noun with a
%% modifier is read in a phrase alone.
more_phrases :-
    typology_load(english),
    typology_read(english, 'Potentially useful.', IR1),
    must('an adjective phrase alone', IR1, phrase(adj([adv(potentially, useful)]))),
    typology_read(english, 'Tragic hero.', IR2),
    must('a person\'s bare noun in a phrase alone', IR2, phrase(np(hero, sg, mass, [tragic]))).

%% 82. `AS' (1.114.0) is an adposition (`Meek as a mouse.') and a word
%% before a clause, sub(as, Main, Clause).
as_words :-
    typology_load(english),
    typology_read(english, 'Meek as a mouse.', IR1),
    must('as before a noun phrase', IR1, phrase(adj([ap(meek, pp(as, np(mouse, sg, indef, [])))]))).

%% 83. `ONE'S' (1.115.0) is the possessive of pron(3, sg, zero), the person
%% no words name.
ones :-
    typology_load(english),
    typology_read(english, 'One\'s native language.', IR1),
    must('one\'s', IR1, phrase(of(pron(3, sg, zero), np(language, sg, def, [native])))).

%% 84. A NAME WITH ITS ARTICLE (1.116.0): the article of no gender before a
%% name's words is the name's.
article_names :-
    typology_load(english),
    typology_read(english, 'The Earth is an ellipsoid.', IR1),
    must('the Earth', IR1, copula(present, pos, name('the Earth'), np(ellipsoid, sg, indef, []))).

%% 85. A VERB WITH TWO OBJECTS (1.117.0): after a verb of the template's
%% ty_verb_list(L, two_objects, Base), io(Indirect, Direct), the one a thing
%% goes to first.
two_objects :-
    typology_load(english),
    typology_read(english, 'He gave the customer a demonstration.', IR1),
    must('two objects', IR1, clause(give, past, pos, pron(3, sg, m), io(np(customer, sg, def, []), np(demonstration, sg, indef, [])))),
    typology_write(english, clause(give, present, pos, name('John'), io(name('Mary'), np(book, sg, def, []))), W2),
    must('written', W2, 'John gives Mary the book.').

%% 86. ALL BEFORE A DEFINITE NOUN PHRASE (1.118.0): all(NP), the words of the
%% template's ty_predeterminer(L, all, Words) row before the noun phrase;
%% before a bare noun `all' is still the determiner.
predeterminers :-
    typology_load(english),
    typology_read(english, 'All the dogs bark.', IR1),
    must('all the dogs', IR1, clause(bark, present, pos, all(np(dog, pl, def, [])), none)),
    typology_read(english, 'All dogs bark.', IR2),
    must('all dogs', IR2, clause(bark, present, pos, np(dog, pl, all, []), none)).

%% 87. A POSSESSED HEAD WITH ITS OWN POSSESSIVE PRONOUN (1.119.0): where the
%% possessed keeps its article (English `of'), it may be a possessive
%% pronoun's phrase, of(Possessor, of(Pronoun, NP)).
possessed_heads :-
    typology_load(english),
    typology_read(english, 'His love of music.', IR1),
    must('his love of music', IR1, phrase(of(np(music, sg, mass, []), of(pron(3, sg, m), np(love, sg, def, []))))).

%% 88. A COMPARATIVE (1.120.0): adv(more, A), the adverb of the template's
%% ty_comparative/4 row grading an adjective, one word where the adjective
%% is short (`taller', `happier', `bigger'); `than' the adposition of what
%% it compares.
comparatives :-
    typology_load(english),
    typology_read(english, 'John is taller than Mary.', IR1),
    must('taller than Mary', IR1, copula(present, pos, name('John'), adj([ap(adv(more, tall), pp(than, name('Mary')))]))),
    typology_write(english, copula(present, pos, name('John'), adj([adv(more, approachable)])), W2),
    must('a long adjective', W2, 'John is more approachable.').

%% 89. A LINKING VERB (1.122.0): after a verb of the template's
%% ty_verb_list(L, linking, Base) row, a predicate said of the subject as a
%% copula's is, sc(Predicate), read where no plain object reads.
linking_verbs :-
    typology_load(english),
    typology_read(english, 'The witness remained silent.', IR1),
    must('remained silent', IR1, clause(remain, past, pos, np(witness, sg, def, []), sc(adj([silent])))),
    typology_write(english, clause(seem, present, pos, np(dog, sg, def, []), sc(adj([old]))), W2),
    must('and written', W2, 'The dog seems old.').

%% 90. EVERY WORD WORDNET KNOWS (1.123.0) is an English word where no other
%% table has the word: lexicon/every_noun.txt, every_verb.txt,
%% every_adverb.txt, and every_vi.txt for the verbs that may take no object.
every_words :-
    typology_load(english),
    typology_read(english, 'The cancer had metastasized.', IR1),
    must('metastasize, a verb SemCor never counted', IR1, clause(metastasize, pluperfect, pos, np(cancer, sg, def, []), none)).

%% 91. EVERY ADJECTIVE, AND WORDS OF ANY LENGTH (1.124.0): lexicon/
%% every_adjective.txt, and no cap of twelve letters on the every_* files.
long_words :-
    typology_load(english),
    typology_read(english, 'Uncompromising honesty.', IR1),
    must('an adjective of fourteen letters', IR1, phrase(np(honesty, sg, mass, [uncompromising]))).

%% 92. SUCH (1.125.0): such(NP) before an indefinite noun phrase, the
%% template's ty_predeterminer(english, such, [such]) row; `such as' an
%% adposition of two words.
such_words :-
    typology_load(english),
    typology_read(english, 'He is such a baby.', IR1),
    must('such a baby', IR1, copula(present, pos, pron(3, sg, m), such(np(baby, sg, indef, [])))).

%% 93. A REFLEXIVE PRONOUN (1.126.0): refl(Pronoun), the template's
%% ty_pronoun(L, r, Words, Conditions) rows, where an object or an
%% adposition's object stands, agreeing with its clause's subject.
reflexives :-
    typology_load(english),
    typology_read(english, 'She expressed herself pithily.', IR1),
    must('herself', IR1, clause(express, past, pos, pron(3, sg, f), refl(pron(3, sg, f)), [adv(pithily)])),
    ( typology_read(english, 'He sees herself.', _) -> R2 = read ; R2 = refused ),
    must('and agreeing with its subject', R2, refused).

%% 94. A NUMBER AFTER A DEFINITE DETERMINER AND AN ADJECTIVE AS A GROUP
%% (1.127.0): `the two', `these three', `his two' put the number first in
%% the noun phrase's list of adjectives (np(son, pl, def, [two])); an
%% adjective alone after `the' is a group, group(A), by the template's
%% ty_adjective_group(L, Def) row, as a subject; a reflexive right after a
%% noun phrase is emphatic, emph(NP, Pronoun).
numbers_and_groups :-
    typology_load(english),
    typology_read(english, 'His two sons sleep.', IR1),
    must('his two sons', IR1, clause(sleep, present, pos, of(pron(3, sg, m), np(son, pl, def, [two])), none)),
    typology_write(english, clause(know, past, pos, group(poor), refl(pron(3, pl, _))), W2),
    must('the poor', W2, 'The poor knew themselves.'),
    typology_read(english, 'The law itself was unclear.', IR3),
    must('the law itself', IR3, copula(past, pos, emph(np(law, sg, def, []), pron(3, sg, n)), adj([unclear]))).

%% 95. A HYPHENATED WORD (1.128.0): WordNet's hyphenated lemmas are words
%% of the every_* files (lexicon/build.pl -- --every), a word of its class
%% like any other, its meaning the word itself.
hyphen_words :-
    typology_load(english),
    typology_read(english, 'A low-level job.', IR1),
    must('low-level', IR1, phrase(np(job, sg, indef, ['low-level']))).


%% 96. A DASH (1.129.0) joins two sentences, dash(IR1, IR2): the words
%% before it a statement, the words after it a sentence; written with no
%% space either side and no capital after it.
%% 97. A HYPHENATED WORD NO TABLE HAS (1.129.0) has the class of its last
%% part, by the template's ty_hyphen_word(L, last) row: an adjective after
%% an adjective's, a participle's or a word of -ed (`well-wired'), a noun
%% after a noun's (`fortune-teller').
%% 98. A GROUP (1.129.0) may join its adjectives (group(and(As))), and an
%% adjective of the ty_adjective_list(L, group, Base) row is one after an
%% adposition and as an object too (`for the poor and disabled'). A verb
%% of the ty_verb_list(L, of_adjunct, Base) row takes `of' where it has no
%% object (`consist of'), one of the of_object row after its object too
%% (`accuse the paper of').
dash_words :-
    typology_load(english),
    typology_read(english, 'That intangible thing--the soul.', IR1),
    must('a dash', IR1, dash(phrase(np(thing, sg, that, [intangible])), phrase(np(soul, sg, def, [])))),
    typology_read(english, 'A well-wired house.', IR2),
    must('well-wired', IR2, phrase(np(house, sg, indef, ['well-wired']))),
    typology_read(english, 'The zakat is earmarked for the poor and disabled.', IR3),
    must('the poor and disabled', IR3, clause(earmark, pass(present), pos, np(zakat, sg, def, []), none, [pp(for, group(and([poor, disabled])))])),
    typology_read(english, 'The letter consisted of three short lines.', IR4),
    must('consist of', IR4, clause(consist, past, pos, np(letter, sg, def, []), none, [pp(of, np(line, pl, three, [short]))])).


%% 99. A PARTICLE AS AN ADVERB OR AN ADPOSITION (1.130.0): English `up',
%% `down', `out' and `off' are a clause's adverb or adposition where its
%% verb has no phrasal row with them (`He gave up.' stays give_up), an
%% adverb only in a clause with no object, an adposition only before a
%% phrase with an article. `All' stands before a singular noun too (`All
%% due respect.'), but not as a verb's object or a copula's predicate. A
%% word that is a noun and another noun's plural is read as the plural
%% first (`hands'), but for the words of the template's
%% ty_noun_list(L, singular_first, Base) row (`means', `stairs').
particles :-
    typology_load(english),
    typology_read(english, 'The music surged up.', IR1),
    must('surged up', IR1, clause(surge, past, pos, np(music, sg, def, []), none, [adv(up)])),
    typology_read(english, 'The engine chugged down the street.', IR2),
    must('down the street', IR2, clause(chug, past, pos, np(engine, sg, def, []), none, [pp(down, np(street, sg, def, []))])),
    typology_read(english, 'All due respect.', IR3),
    must('all due respect', IR3, phrase(np(respect, sg, all, [due]))),
    typology_read(english, 'All hands on deck.', IR4),
    must('all hands', IR4, phrase(np_pp(np(hand, pl, all, []), pp(on, np(deck, sg, mass, []))))),
    typology_read(english, 'The means of production.', IR5),
    must('the means', IR5, phrase(of(np(production, sg, mass, []), np(means, sg, def, [])))).


%% 100. AN ADJECTIVE'S WORD THAT GRADES AN ADJECTIVE (1.131.0): an
%% adverb's word that is an adjective's too grades no adjective (`pretty
%% good' is two adjectives), but for the words of the template's
%% ty_adjective_list(L, grading, Base) row (`still', `only'). `most' is an
%% adverb that grades one (`a most persuasive speaker', `the most common
%% type'). `only' stands before any noun phrase, only(NP), by a
%% ty_predeterminer(L, only, Words) row; `the only child' stays an
%% adjective.
grading_words :-
    typology_load(english),
    typology_read(english, 'The building is still unfinished.', IR1),
    must('still unfinished', IR1, copula(present, pos, np(building, sg, def, []), adj([adv(still, unfinished)]))),
    typology_read(english, 'A most persuasive speaker.', IR2),
    must('a most persuasive speaker', IR2, phrase(np(speaker, sg, indef, [adv(most, persuasive)]))),
    typology_read(english, 'He gave only a crumb.', IR3),
    must('only a crumb', IR3, clause(give, past, pos, pron(3, sg, m), only(np(crumb, sg, indef, [])))),
    typology_read(english, 'The only child slept.', IR4),
    must('the only child', IR4, clause(sleep, past, pos, np(child, sg, def, [only]), none)).


%% 101. A COPULA WITH NO SUBJECT (1.132.0) is a clause's with none, its
%% subject pron(3, sg, zero) (`Was quick to make friends.'). `Of' first in
%% an adposition phrase alone or in a copula's predicate is the adposition
%% (`Of noble birth.', `The ceremony was of short duration.'), where it is
%% the possessor's word elsewhere. An infinitive alone is phrase(inf(V, O,
%% Js)) (`To face a problem squarely.').
unsaid_copula :-
    typology_load(english),
    typology_read(english, 'Was quick to make friends.', IR1),
    must('was quick', IR1, copula(past, pos, pron(3, sg, zero), adj([ap(quick, inf(make, np(friend, pl, indef, [])))]))),
    typology_read(english, 'Of noble birth.', IR2),
    must('of noble birth', IR2, phrase(pp(of, np(birth, sg, mass, [noble])))),
    typology_read(english, 'The ceremony was of short duration.', IR3),
    must('was of short duration', IR3, copula(past, pos, np(ceremony, sg, def, []), pp(of, np(duration, sg, mass, [short])))),
    typology_read(english, 'To face a problem squarely.', IR4),
    must('to face a problem', IR4, phrase(inf(face, np(problem, sg, indef, []), [adv(squarely)]))).


%% 102. A CAPITAL WORD INSIDE A SENTENCE (1.133.0) is a noun's or an
%% adjective's word in small letters, where the words read nothing as
%% written: a third chance, after the capital rows kept. Not a word of
%% capitals alone, nor a name's word but after an article. The IR has the
%% word in small letters, so it is written back so.
small_words :-
    typology_load(english),
    typology_read(english, 'A Pyrrhic victory.', IR1),
    must('a pyrrhic victory', IR1, phrase(np(victory, sg, indef, [pyrrhic]))),
    typology_read(english, 'The Julian calendar.', IR2),
    must('the julian calendar', IR2, phrase(np(calendar, sg, def, [julian]))),
    typology_write(english, IR1, W1),
    must('written', W1, 'A pyrrhic victory.').


%% 103. BUT JOINS TWO ADJECTIVES OR TWO ADVERBS (1.134.0), as `and' joins
%% them: but([A, B]) where an adjective or an adverb stands, before a noun
%% and in a copula's predicate. `Don't' begins a command, written `Do not'.
but_words :-
    typology_load(english),
    typology_read(english, 'An intelligent but argumentative child.', IR1),
    must('intelligent but argumentative', IR1, phrase(np(child, sg, indef, [but([intelligent, argumentative])]))),
    typology_read(english, 'His shooting was slow but accurate.', IR2),
    must('slow but accurate', IR2, copula(past, pos, of(pron(3, sg, m), np(shooting, sg, def, [])), adj([but([slow, accurate])]))),
    typology_read(english, 'Don\'t overload the car.', IR3),
    typology_write(english, IR3, W3),
    must('don\'t, written', W3, 'Do not overload the car.').


%% 104. MORE GRAMMAR WORDS (1.137.0): `there' an adverb; though, since,
%% until, while, unless, before and after subordinators, sub(K, Main,
%% Clause), as `when' and `if'; the copula's infinitive, inf(be,
%% Predicate); `less' grading an adjective; and the gerund, ger(V, O, Js),
%% a subject where it begins the sentence or a sentence alone. A gerund is
%% read only where the words read nothing without one, so `Appalling
%% conditions.' stays a noun phrase.
more_grammar_words :-
    typology_load(english),
    typology_read(english, 'Combustion grew until revolt was unavoidable.', IR1),
    must('until', IR1, sub(until, clause(grow, past, pos, np(combustion, sg, mass, []), none), copula(past, pos, np(revolt, sg, mass, []), adj([unavoidable])))),
    typology_read(english, 'Her performance proved to be unsatisfactory.', IR2),
    must('to be', IR2, clause(prove, past, pos, of(pron(3, sg, f), np(performance, sg, def, [])), inf(be, adj([unsatisfactory])))),
    typology_read(english, 'Swimming is fun.', IR3),
    must('a gerund subject', IR3, copula(present, pos, ger(swim, none, []), adj([fun]))),
    typology_write(english, IR3, W3),
    must('and written', W3, 'Swimming is fun.'),
    typology_read(english, 'Appalling conditions.', IR4),
    must('a noun phrase still', IR4, phrase(np(condition, pl, indef, [appalling]))).


%% 105. THE GERUND IN MORE PLACES (1.138.0): after an adposition, where it
%% takes its own words first (`for getting into trouble'), after `of' as a
%% possessor, and as the object of a verb of ty_verb_list(L, gerund, Base)
%% (`He hated painting the ceiling.'). Adpositions of several words
%% (`because of', `according to', `in front of') and `like'; an adjective
%% `too' grades takes an infinitive (`too old to run').
gerund_places :-
    typology_load(english),
    typology_read(english, 'He had a special knack for getting into trouble.', IR1),
    must('for getting into trouble', IR1, clause(have, past, pos, pron(3, sg, m), np(knack, sg, indef, [special]), [pp(for, ger(get, none, [pp(into, np(trouble, sg, mass, []))]))])),
    typology_read(english, 'He hated painting the ceiling.', IR2),
    must('a gerund object', IR2, clause(hate, past, pos, pron(3, sg, m), ger(paint, np(ceiling, sg, def, []), []))),
    typology_read(english, 'He left because of the rain.', IR3),
    must('because of', IR3, clause(leave, past, pos, pron(3, sg, m), none, [pp(because_of, np(rain, sg, def, []))])),
    typology_read(english, 'The dog is too old to run.', IR4),
    must('too old to run', IR4, copula(present, pos, np(dog, sg, def, []), adj([ap(adv(too, old), inf(run, none))]))).


%% 106. A COMMAND OF A VERB NO ROW HAS, A NOUN PHRASE OF TIME (1.140.0). In
%% a fifth chance, where nothing else reads, a command's first word may be
%% a verb of the template's command list (ty_verb_list(L, command, Base))
%% that no row has: English takes no rare verb sense of a known noun, so
%% `Tar the roads.' read nothing. In a sixth, a noun phrase of a noun of
%% ty_noun_list(L, time, Nouns) is an adjunct, time(NP): `all day', `every
%% year', `this year'. Both are written back.
commands_and_times :-
    typology_load(english),
    typology_read(english, 'Tar the roads.', IR1),
    IR1 = clause(V1, T1, _, _, O1),
    must('a command of tar', V1-T1-O1, tar-imperative-np(road, pl, def, [])),
    typology_write(english, IR1, W1),
    must('and written', W1, 'Tar the roads.'),
    typology_read(english, 'She topped her class every year.', IR2),
    must('every year', IR2, clause(top, past, pos, pron(3, sg, f), of(pron(3, sg, f), np(class, sg, def, [])), [time(np(year, sg, every, []))])),
    typology_write(english, IR2, W2),
    must('and written', W2, 'She topped her class every year.').

%% 107. DO AS A MAIN VERB, A BARE INFINITIVE, A QUANTIFIER PRONOUN AS A
%% HEAD, A BARE NOUN OF AN ADJECTIVE'S WORD (1.142.0). `do' is a verb of
%% its own with an object always (templates/roles.pl: ty_role_animacy(do,
%% o, some)), so `Yes, he does.' stays an answer. After `let', `help' and
%% `make' (ty_verb_list(L, object_bare, Base)) an object's infinitive has
%% no `to'. `everything', `anyone' head a relative clause. A seventh chance
%% reads a bare noun whose word is an adjective's too (`color', `white').
do_and_bare :-
    typology_load(english),
    typology_read(english, 'He did the work.', IR1),
    must('do as a main verb', IR1, clause(do, past, pos, pron(3, sg, m), np(work, sg, def, []))),
    typology_read(english, 'He helped her carry the box.', IR2),
    must('help and a bare infinitive', IR2, clause(help, past, pos, pron(3, sg, m), clause(carry, infinitive, pos, pron(3, sg, f), np(box, sg, def, [])))),
    typology_write(english, IR2, W2),
    must('and written with no to', W2, 'He helped her carry the box.'),
    typology_read(english, 'He saw everything that moved.', IR3),
    must('everything as a head', IR3, clause(see, past, pos, pron(3, sg, m), rel(qp(every, thing), clause(move, past, pos, gap, none)))),
    typology_read(english, 'He liked color.', IR4),
    must('a bare noun of an adjective''s word', IR4, clause(like, past, pos, pron(3, sg, m), np(color, sg, mass, []))),
    typology_write(english, IR4, W4),
    must('and written', W4, 'He liked color.').

%% 108. A COPULA'S NOUN PHRASE WITH AN ADPOSITION PHRASE, A GERUND NOUN, A
%% PARTICLE VERB'S PASSIVE (1.143.0). A copula's noun phrase takes a tail
%% as a role's does, np_pp(NP, pp(Prep, X)); an eighth chance makes a
%% verb's form in -ing after an article or a possessive a noun of its own
%% word for one read; a phrasal row of an object has none in the passive.
copula_tails :-
    typology_load(english),
    typology_read(english, 'He is a man with a hat.', IR1),
    must('a copula noun phrase with a tail', IR1, copula(present, pos, pron(3, sg, m), np_pp(np(man, sg, indef, []), pp(with, np(hat, sg, indef, []))))),
    typology_write(english, IR1, W1),
    must('and written', W1, 'He is a man with a hat.'),
    typology_read(english, 'The harvesting was complete.', IR2),
    must('a gerund noun', IR2, copula(past, pos, np(harvesting, sg, def, []), adj([complete]))),
    typology_write(english, IR2, W2),
    must('and written', W2, 'The harvesting was complete.'),
    typology_read(english, 'The supernatant fat was skimmed off.', IR3),
    must('a particle verb in the passive', IR3, clause(skim_off, pass(past), pos, np(fat, sg, def, [supernatant]), none)).

%% 109. A CLAUSE AS A VERB'S OBJECT, AN ADVERB BEFORE A COPULA'S NOUN
%% PHRASE (1.144.0). After a verb ty_verb_list(L, clause, Base) names
%% (English: WordNet's frame `Somebody ----s that CLAUSE'), the object may
%% be that(Clause), the ty_clause_mark(L, Words) row's words before it,
%% left out only before a subject's pronoun; a copula's noun phrase may
%% have an adverb before it, adv(Adverb, NP).
clause_objects :-
    typology_load(english),
    typology_read(english, 'He claimed that the evidence was a plant.', IR1),
    must('a clause as the object', IR1, clause(claim, past, pos, pron(3, sg, m), that(copula(past, pos, np(evidence, sg, def, []), np(plant, sg, indef, []))))),
    typology_read(english, 'He knew he was right.', IR2),
    typology_write(english, IR2, W2),
    must('with no that, written with it', W2, 'He knew that he was right.'),
    typology_read(english, 'He is still a child.', IR3),
    must('an adverb before a copula noun phrase', IR3, copula(present, pos, pron(3, sg, m), adv(still, np(child, sg, indef, [])))).

%% 110. A PART OF A NOUN PHRASE, AN EQUATIVE, A FLOATING ALL (1.145.0). A
%% ty_partitive(L, Quantity, Words, Number) row's words and `of' before a
%% definite noun phrase or a pronoun are part(Quantity, NP); a
%% ty_equative(L, Words, Prep) row's words before an adjective whose phrase
%% is of Prep are ap(adv(Prep, A), pp(Prep, NP)); a predeterminer of a
%% ty_floating(L, Kind) row after its subject is read as before it.
parts_and_equals :-
    typology_load(english),
    typology_read(english, 'One of the boys came.', IR1),
    must('a part of a noun phrase', IR1, clause(come, past, pos, part(one, np(boy, pl, def, [])), none)),
    typology_read(english, 'Her face was as hard as stone.', IR2),
    must('an equative', IR2, copula(past, pos, of(pron(3, sg, f), np(face, sg, def, [])), adj([ap(adv(as, hard), pp(as, np(stone, sg, mass, [])))]))),
    typology_read(english, 'The reviews were all positive.', IR3),
    typology_write(english, IR3, W3),
    must('a floating all, written before the subject', W3, 'All the reviews were positive.').

%% 111. AN ADVERB OF TWO WORDS, AN ARTICLE OF TWO WORDS, A COMMAND WITH A
%% SUBORDINATE CLAUSE (1.146.0). A ty_adverb/3 row whose word has a space
%% (`no longer') is one token where its words stand together; a
%% ty_article/5 row of two words (`a few', `too many') is a determiner as
%% `todos los' is; a command may be a subordinate clause's main clause,
%% and may have an adverb before it or after it and a comma (`please').
adverbs_and_articles :-
    typology_load(english),
    typology_read(english, 'He could no longer contain his hostility.', IR1),
    must('an adverb of two words', IR1, clause(contain, modal(could), pos, pron(3, sg, m), of(pron(3, sg, m), np(hostility, sg, def, [])), [adv(no_longer)])),
    typology_read(english, 'He made a few remarks.', IR2),
    must('an article of two words', IR2, clause(make, past, pos, pron(3, sg, m), np(remark, pl, a_few, []))),
    once(typology_read(english, 'Close the door if it rains.', IR3)),
    IR3 = sub(K3, clause(V3, T3, _, _, _), _),
    must('a command under if', K3-V3-T3, if-close-imperative),
    once(typology_read(english, 'Refill my glass, please.', IR4)),
    typology_write(english, IR4, W4),
    must('please after a comma, written at the end', W4, 'Refill my glass please.').

%% 112. A WORDNET NOUN, A NOUN PHRASE OF TIME FIRST, A PRONOUN WITH
%% ADJECTIVES, A RECIPROCAL (1.147.0). Where the words read nothing else,
%% a word of the ty_noun_list(L, chance, Base) nouns that no noun's row has
%% is a noun after an article for that read alone (`A deep gash.'); a noun
%% phrase of time may stand first (`This time he succeeded.'); a
%% quantifier pronoun takes adjectives after it, the relative clause of a
%% copula they would say; a ty_reciprocal/2 row's words are read as one
%% reciprocal since 1.158.0 (through 1.157.0 a text that held them was
%% none).
chance_nouns :-
    typology_load(english),
    once(typology_read(english, 'A deep gash.', IR1)),
    must('a WordNet noun after an article', IR1, phrase(np(gash, sg, indef, [deep]))),
    once(typology_read(english, 'This time he succeeded.', IR2)),
    typology_write(english, IR2, W2),
    must('a noun phrase of time first, written last', W2, 'He succeeded this time.'),
    once(typology_read(english, 'He saw something strange.', IR3)),
    must('something with an adjective', IR3,
         clause(see, past, pos, pron(3, sg, m), rel(qp(some, thing), copula(present, pos, gap, adj([strange]))))),
    once(typology_read(english, 'The two sofas face each other.', IR4)),
    IR4 = clause(_, _, _, _, O4),
    must('a reciprocal, read since 1.158.0', O4, recip(each_other)).

%% 113. A PARTICLE AFTER ITS OBJECT, A PARTICLE VERB'S CHANCE, AN ADJECTIVE
%% BEFORE A NAME, EVEN AND MORE THAN (1.148.0). A phrasal verb's object may
%% stand before its particle (`He picked them up.'), which the writer
%% writes so for a pronoun alone; where the words read nothing else, a
%% verb's word and a particle's word that no row joins are a particle verb
%% for that read (`The ship sails on.'), and an adjective before a name its
%% adjective (`the fens of eastern England'); `even' and `more than' stand
%% before a noun phrase as `only' does.
split_particles :-
    typology_load(english),
    once(typology_read(english, 'He picked them up.', IR1)),
    typology_write(english, IR1, W1),
    must('a pronoun before its particle', W1, 'He picked them up.'),
    once(typology_read(english, 'Stack the books up.', IR2)),
    typology_write(english, IR2, W2),
    must('a noun phrase before its particle, written after it', W2, 'Stack up the books.'),
    once(typology_read(english, 'The ship sails on.', IR3)),
    must('a particle verb of the chance', IR3, clause(sail_on, present, pos, np(ship, sg, def, []), none)),
    once(typology_read(english, 'He lived in rural Tennessee.', IR4)),
    must('an adjective before a name', IR4, clause(live, past, pos, pron(3, sg, m), none, [pp(in, adjs([rural], name('Tennessee')))])),
    once(typology_read(english, 'Even atheists can be eschatologically minded.', IR5)),
    IR5 = copula(_, _, S5, _),
    must('even before a noun phrase', S5, even(np(atheist, pl, indef, []))).

%% 114. ALL BEFORE A POSSESSOR, A SHARED DETERMINER, BARE NOUNS JOINED AS A
%% POSSESSOR, A PARTICIPLE AS AN ADJECTIVE, AN ADVERB BEFORE A COPULA
%% CLAUSE (1.149.0). `all' stands before a possessor as before any noun
%% phrase (`His evasion of all his creditors.'); a bare singular noun after
%% `and' takes the first item's article or possessive pronoun (`the dog
%% and cat' is written `the dog and the cat'); bare noun phrases joined
%% after `of' are one possessor (`the interaction of yin and yang'), never
%% the possessed's phrase joined to the last of them; and where the words
%% read nothing else, a verb's participle before a noun is an adjective
%% (`the transplanted liver'), and an adverb before a copula clause grades
%% its adjective (`Fortunately the pain was mild.').
joined_possessors :-
    typology_load(english),
    once(typology_read(english, 'His evasion of all his creditors.', IR1)),
    IR1 = phrase(of(P1, _)),
    must('all before a possessor', P1, all(of(pron(3, sg, m), np(creditor, pl, def, [])))),
    once(typology_read(english, 'He saw the dog and cat.', IR2)),
    typology_write(english, IR2, W2),
    must('a determiner the items share', W2, 'He saw the dog and the cat.'),
    once(typology_read(english, 'The interaction of yin and yang.', IR3)),
    must('bare nouns joined as a possessor', IR3, phrase(of(and([np(yin, sg, mass, []), np(yang, sg, mass, [])]), np(interaction, sg, def, [])))),
    once(typology_read(english, 'Rejection of the transplanted liver.', IR4)),
    must('a participle as an adjective', IR4, phrase(of(np(liver, sg, def, [transplanted]), np(rejection, sg, mass, [])))),
    once(typology_read(english, 'Fortunately the pain was mild.', IR5)),
    typology_write(english, IR5, W5),
    must('an adverb before a copula clause', W5, 'The pain was fortunately mild.').

%% 115. A GRADE OF A GRADED ADJECTIVE, AN ADVERB BEFORE A COPULA'S
%% ADPOSITION PHRASE, AN ADJECTIVE'S WORD AS AN ADVERB, A PHRASE DENIED
%% (1.150.0). An adverb grades an adjective an adverb grades already
%% (`rather indecently dressed', adv(rather, adv(indecently, dressed)));
%% an adverb stands before a copula's adposition phrase as before its noun
%% phrase (`She was madly in love.'); where the words read nothing else,
%% the last word, an adjective's word that WordNet gives as an adverb too,
%% is an adverb (`They meet monthly.'); and `not' before a phrase alone
%% denies it (`Not a blessed dime.').
grades_and_denials :-
    typology_load(english),
    once(typology_read(english, 'She was rather indecently dressed.', IR1)),
    must('a grade of a graded adjective', IR1, copula(past, pos, pron(3, sg, f), adj([adv(rather, adv(indecently, dressed))]))),
    once(typology_read(english, 'She was madly in love.', IR2)),
    must('an adverb before a copula\'s adposition phrase', IR2, copula(past, pos, pron(3, sg, f), adv(madly, pp(in, np(love, sg, mass, []))))),
    once(typology_read(english, 'He repeated her remarks verbatim.', IR3)),
    IR3 = clause(_, _, _, _, _, Js3),
    must('an adjective\'s word as an adverb', Js3, [adv(verbatim)]),
    typology_write(english, IR3, W3),
    must('and written', W3, 'He repeated her remarks verbatim.'),
    once(typology_read(english, 'Not a blessed dime.', IR4)),
    must('a phrase denied', IR4, phrase(not(np(dime, sg, indef, [blessed])))).

%% 116. MUCH AS A GRADE, A GRADED COMPARATIVE, AN ADVERB AFTER A COPULA'S
%% ADJECTIVE, A LAST -LY WORD NO COMPOUND NOUN (1.151.0). `much' grades an
%% adjective in a predicate, a participle or a comparative in a noun
%% phrase, and an adverb that grades (`very much alive', `much heralded',
%% `much too dear'), and before a noun it stays the article (`much
%% water'); a comparative graded keeps its one word (`much larger than
%% the female'); where the words read nothing else, an adverb last after a
%% copula's adjective grades it, written before it (`The people are
%% friendly hereabouts.'); and an adjective-adverb in -ly last is no
%% compound noun's head (`We pay the rent monthly.').
much_and_backs :-
    typology_load(english),
    once(typology_read(english, 'The volcano is very much alive.', IR1)),
    must('much grades an adjective in a predicate', IR1, copula(present, pos, np(volcano, sg, def, []), adj([adv(very, adv(much, alive))]))),
    once(typology_read(english, 'Much water.', IR2)),
    must('much before a noun stays the article', IR2, phrase(np(water, sg, much, []))),
    once(typology_read(english, 'The male fur seal is much larger than the female.', IR3)),
    typology_write(english, IR3, W3),
    must('a graded comparative, one word', W3, 'The male fur seal is much larger than the female.'),
    once(typology_read(english, 'The people are friendly hereabouts.', IR4)),
    typology_write(english, IR4, W4),
    must('an adverb after the adjective, written before it', W4, 'The people are hereabouts friendly.'),
    once(typology_read(english, 'We pay the rent monthly.', IR5)),
    IR5 = clause(_, _, _, _, _, Js5),
    must('a last -ly word no compound noun', Js5, [adv(monthly)]).

%% 117. A NOUN OF A WORD AND MAN, A GROUP NOUN WITH NO -S, A PHRASE WORD OF
%% WORDNET (1.152.0). The import puts a noun of a word and `man' or
%% `woman' in the class men, its plural in -men (`fireman', `policewoman',
%% `craftsman'), where `human' and `talisman' keep -s; a group noun of the
%% class same takes a plural verb with no -s (`The police were hungry.');
%% and where the words read nothing else, a run of words WordNet has as
%% one adverb or one adjective is that word for the read alone (`He looked
%% for her in vain.', `A bona fide offer.'), written back as its words.
plurals_and_phrases :-
    typology_load(english),
    typology_plural(english, fireman, P1),
    must('the plural of fireman', P1, firemen),
    typology_plural(english, human, P2),
    must('the plural of human', P2, humans),
    once(typology_read(english, 'The police were hungry.', IR3)),
    must('a group noun with a plural verb', IR3, copula(past, pos, np(police, pl, def, []), adj([hungry]))),
    once(typology_read(english, 'He looked for her in vain.', IR4)),
    IR4 = clause(_, _, _, _, _, Js4),
    must('a phrase word as one adverb', Js4, [pp(for, pron(3, sg, f)), adv(in_vain)]),
    typology_write(english, IR4, W4),
    must('and written as its words', W4, 'He looked for her in vain.'),
    once(typology_read(english, 'A bona fide offer.', IR5)),
    must('a phrase word as one adjective', IR5, phrase(np(offer, sg, indef, [bona_fide]))).

%% 118. RATHER THAN, THE ADPOSITION SAID AGAIN, SUBORDINATORS OF SEVERAL
%% WORDS, A PHRASE WORD BEFORE A COMMA (1.153.0). `rather than' joins two
%% noun phrases, rather([X, Y]), of the first's number; after an
%% adposition the last noun phrase joined may say the adposition again
%% (`by gravitation rather than by pumps'), which the writer leaves out;
%% `as if', `as soon as' and `as long as' are subordinators, and every row
%% of a kind reads (`although', `even though', `as though'); and a phrase
%% word may carry the comma after it at the front (`Of course, she arrived
%% late.').
rather_and_subordinators :-
    typology_load(english),
    once(typology_read(english, 'The dog rather than the cat sleeps.', IR1)),
    must('rather than between noun phrases', IR1, clause(sleep, present, pos, rather([np(dog, sg, def, []), np(cat, sg, def, [])]), none)),
    once(typology_read(english, 'He walked to the park and to the river.', IR2)),
    IR2 = clause(_, _, _, _, _, Js2),
    must('the adposition said again', Js2, [pp(to, and([np(park, sg, def, []), np(river, sg, def, [])]))]),
    typology_write(english, IR2, W2),
    must('and written once', W2, 'He walked to the park and the river.'),
    once(typology_read(english, 'The dog sleeps as if it is tired.', IR3)),
    IR3 =.. [sub, K3|_],
    must('a subordinator of two words', K3, as_if),
    once(typology_read(english, 'The dog sleeps although the cat sleeps.', IR4)),
    IR4 =.. [sub, K4|_],
    must('a second row of a kind', K4, though),
    once(typology_read(english, 'Of course, she arrived late.', IR5)),
    IR5 = clause(_, _, _, _, _, Js5),
    must('a phrase word before a comma', Js5, [adv(late), adv(of_course)]).

%% 119. A PARTICIPLE AFTER A NOUN, A GERUND AFTER A SUBORDINATOR, A RELATIVE
%% CLAUSE OF NO MARKER IN A PHRASE, AN INFINITIVE AFTER IT (1.154.0). Where
%% the words read nothing else: a participle with an object after a noun is
%% a relative clause in the tense gerund, its gap the subject and no marker
%% (`The balcony overlooking the ballroom.'); a subordinator may stand
%% before a gerund (`He died while undergoing surgery.'); a phrase alone may
%% hold a relative clause of no marker whose subject is a pronoun (`The
%% problem he faced.'); and after `it is' any adjective may take an
%% infinitive (`It is ludicrous to call a cottage a mansion.').
participles_and_relatives :-
    typology_load(english),
    once(typology_read(english, 'The balcony overlooking the ballroom.', IR1)),
    must('a participle after a noun', IR1, phrase(rel(np(balcony, sg, def, []), clause(overlook, gerund, pos, gap, np(ballroom, sg, def, []))))),
    typology_write(english, IR1, W1),
    must('and written with no marker', W1, 'The balcony overlooking the ballroom.'),
    once(typology_read(english, 'He died while undergoing surgery.', IR2)),
    IR2 = sub(K2, _, G2),
    must('a gerund after a subordinator', K2-G2, while-ger(undergo, np(surgery, sg, mass, []), [])),
    once(typology_read(english, 'The problem he faced.', IR3)),
    must('a relative clause of no marker in a phrase', IR3, phrase(rel(np(problem, sg, def, []), clause(face, past, pos, pron(3, sg, m), gap)))),
    once(typology_read(english, 'It is ludicrous to call a cottage a mansion.', IR4)),
    IR4 = copula(_, _, _, adj([ap(A4, _)])),
    must('an infinitive after it', A4, ludicrous).

%% 120. A POSSESSED PREDICATE WITH A TAIL, ADJECTIVES JOINED BY A COMMA, A
%% PHRASE BEFORE OR AFTER A STATEMENT, STATEMENTS JOINED BY A COMMA, AN
%% INFINITIVE AS A PREDICATE (1.155.0). A copula's possessed noun phrase may
%% take an adposition phrase or an infinitive (`Hard work was his escape
%% from worry.'). Where the words read nothing else: a comma may stand
%% between two adjectives before a noun (`The big, red dog sleeps.'); an
%% adjective phrase or a participle's phrase may stand before a statement,
%% or after it, a comma between (`Tired, he left.', dep(Phrase, Main));
%% two statements may be joined by a comma alone; and a copula whose
%% subject is no pronoun may take an infinitive (`Their answer was to sue
%% me.').
phrases_and_tails :-
    typology_load(english),
    once(typology_read(english, 'Hard work was his escape from worry.', IR1)),
    IR1 = copula(_, _, _, P1),
    must('a possessed predicate with a tail', P1, np_pp(of(pron(3, sg, m), np(escape, sg, def, [])), pp(from, np(worry, sg, mass, [])))),
    once(typology_read(english, 'The big, red dog sleeps.', IR2)),
    typology_write(english, IR2, W2),
    must('adjectives joined by a comma, written with none', W2, 'The big red dog sleeps.'),
    once(typology_read(english, 'Tired, he left.', IR3)),
    must('a phrase before a statement', IR3, dep(adj([tired]), clause(leave, past, pos, pron(3, sg, m), none))),
    once(typology_read(english, 'He was a good man, decent and sincere.', IR4)),
    IR4 = dep(P4, _),
    must('and after it', P4, adj([decent, sincere])),
    once(typology_read(english, 'He\'s not a friend, he\'s an infliction.', IR5)),
    typology_write(english, IR5, W5),
    must('statements joined by a comma, written with and', W5, 'He is not a friend and he is an infliction.'),
    once(typology_read(english, 'Their answer was to sue me.', IR6)),
    IR6 = copula(_, _, _, inf(V6, _)),
    must('an infinitive as a predicate', V6, sue).

%% 121. AN ADJUNCT FIRST AFTER A COMMA, TWO COMMANDS JOINED, A COPULA'S
%% PREDICATES JOINED, NOT X BUT Y, MORE AND MORE (1.156.0). Of two
%% statements joined by a comma, the second may begin with an adjunct, as a
%% sentence may (`He came home, then he ate.'). Where the words read
%% nothing else and hold a conjunction: two commands may be joined (`Upend
%% the box and empty the contents.'), and a copula may take two
%% predicates joined, not both adjectives (`The nomination was brief and to
%% the point.'), the first of `but' denied, not(P) (`The factor is not
%% nitrate but phosphate.'). A phrase word may grade an adjective (`Grew
%% more and more disgusted.').
joined_and_said :-
    typology_load(english),
    once(typology_read(english, 'He came home, then he ate.', IR1)),
    IR1 = and([_, clause(_, _, _, _, _, J1)]),
    must('an adjunct first after a comma', J1, [adv(then)]),
    once(typology_read(english, 'Upend the box and empty the contents.', IR2)),
    IR2 = and([clause(V2a, T2, _, _, _), clause(V2b, _, _, _, _)]),
    must('two commands joined', V2a-V2b-T2, upend-empty-imperative),
    once(typology_read(english, 'The nomination was brief and to the point.', IR3)),
    IR3 = copula(_, _, _, P3),
    must('a copula\'s predicates joined', P3, and([adj([brief]), pp(to, np(point, sg, def, []))])),
    once(typology_read(english, 'The factor is not nitrate but phosphate.', IR4)),
    IR4 = copula(_, Pol4, _, P4),
    must('not X but Y', Pol4-P4, pos-but([not(np(nitrate, sg, mass, [])), np(phosphate, sg, mass, [])])),
    typology_write(english, IR4, W4),
    must('and written', W4, 'The factor is not nitrate but phosphate.'),
    once(typology_read(english, 'Grew more and more disgusted.', IR5)),
    IR5 = clause(_, _, _, _, sc(adj([A5]))),
    must('more and more grading an adjective', A5, adv(more_and_more, disgusted)).

%% 122. AN ADVERB OF AN ADJECTIVE'S WORD, A WORD SAID TWICE, NOT X BUT Y
%% WHERE A NOUN PHRASE STANDS, AT LEAST (1.157.0). An adverb whose word is an
%% adjective's stands before a copula's adjectives, adv(M, adj(As)), where no
%% grading adverb's word may (`He is pretty good.', `First she was
%% suspicious.'). A word said twice around `and' that the phrase word lists
%% name is one word before any other reading (`He grew more and more
%% disgusted.'). Where the words read nothing else, not X but Y stands
%% where a noun phrase stands, the first an article's word alone where its
%% noun is the second's (`Scientists found not one but three viruses.').
%% `At least' before a number and `fewer and fewer' are articles.
said_twice_and_denied :-
    typology_load(english),
    once(typology_read(english, 'He is pretty good.', IR1)),
    IR1 = copula(_, _, _, P1),
    must('an adverb of an adjective\'s word', P1, adv(pretty, adj([good]))),
    once(typology_read(english, 'He grew more and more disgusted.', IR2)),
    IR2 = clause(V2, _, _, _, sc(adj([A2]))),
    must('a word said twice', V2-A2, grow-adv(more_and_more, disgusted)),
    once(typology_read(english, 'Scientists found not one but three viruses.', IR3)),
    IR3 = clause(_, _, _, _, O3),
    must('not X but Y in an object', O3, but([not(np(virus, sg, one, [])), np(virus, pl, three, [])])),
    once(typology_read(english, 'A successful musical must have at least three good songs.', IR4)),
    IR4 = clause(_, _, _, _, np(_, _, D4, _)),
    must('at least', D4, at_least_three).

%% 123. A RECIPROCAL, THE COPULA'S GERUND, A QUESTION AS A VERB'S OBJECT
%% (1.158.0). `each other' stands where an object or an adposition's noun
%% phrase stands, recip(each_other), its clause's subject plural (`The tribesmen fought
%% each other.'). The copula has a gerund, ger(be, Predicate, []), where a
%% gerund stands (`He left without being angry.'). After a verb of the
%% question list, a statement whose subject is a question word, or `whether'
%% and a statement, is a question, q(Clause) (`He wondered who had made the
%% booking.', `I wonder whether he came.').
fought_and_asked :-
    typology_load(english),
    once(typology_read(english, 'The tribesmen fought each other.', IR1)),
    IR1 = clause(_, _, _, _, O1),
    must('a reciprocal', O1, recip(each_other)),
    once(typology_read(english, 'He left without being angry.', IR2)),
    IR2 = clause(_, _, _, _, _, [pp(_, G2)]),
    must('the copula\'s gerund', G2, ger(be, adj([angry]), [])),
    once(typology_read(english, 'He wondered who had made the booking.', IR3)),
    IR3 = clause(_, _, _, _, q(clause(V3, _, _, S3, _, _))),
    must('a question word as the subject', V3-S3, make-wh(who)),
    once(typology_read(english, 'I wonder whether he came.', IR4)),
    IR4 = clause(_, _, _, _, q(clause(V4, _, _, S4, _, _))),
    must('a yes or no question', V4-S4, come-pron(3, sg, m)).

%% 124. IF AFTER ASK, A QUESTION WORD AS THE OBJECT, THE PASSIVE GERUND, A
%% MEASURE BEFORE AN ADVERB (1.159.0). After a verb of ty_verb_list(L,
%% question_only, Base) `if' begins a question (`He asked if she came.'),
%% written `whether'; elsewhere it stays the subordinator. A question word
%% that is the statement's object comes first, its place a gap (`I wonder
%% what he saw.' q(clause(see, ..., wh(what), []))). `being' and a
%% participle is the passive gerund ger(pass(Verb), none, Adjuncts) where
%% an adposition phrase or an agent follows (`He hates being seen by the
%% guard.'), never the noun `being'. A noun phrase of distance or time
%% before an adverb of ty_measure_adverb/2 is meas(Adverb, NP) (`The
%% explosion was heard a mile away.').
asked_and_measured :-
    typology_load(english),
    once(typology_read(english, 'He asked if she came.', IR1)),
    IR1 = clause(_, _, _, _, O1),
    must('if after ask is a question', O1, q(clause(come, past, pos, pron(3, sg, f), none, []))),
    once(typology_read(english, 'I wonder what he saw.', IR2)),
    IR2 = clause(_, _, _, _, q(clause(_, _, _, _, O2, _))),
    must('a question word as the object', O2, wh(what)),
    once(typology_read(english, 'He hates being seen by the guard.', IR3)),
    IR3 = clause(_, _, _, _, G3),
    must('the passive gerund', G3, ger(pass(see), none, [pp(by, np(guard, sg, def, []))])),
    once(typology_read(english, 'The explosion was heard a mile away.', IR4)),
    IR4 = clause(_, _, _, _, _, [J4]),
    must('a measure before away', J4, meas(away, np(mile, sg, indef, []))),
    typology_write(english, clause(love, imperative, pos, pron(2, sg, _), recip(one_another)), W5),
    must('a reciprocal keeps its words', W5, 'Love one another.').

%% 125. A COPULA'S QUESTION WORD, A CLAUSE AFTER IT IS ADJ, AN ADVERB INSIDE
%% A COPULA, A STRANDED ADPOSITION, AN INTERJECTION (1.160.0). A copula's
%% question word may be its predicate, wh(Word) (`I know who the knocker
%% is.'). After `it is ADJ' a clause is the adjective's, ap(A, that(C)) or
%% ap(A, q(C)) (`It is not known who created this piece.'). An adverb of
%% ty_adjective_list(L, inside, Base) between the two words of a copula is
%% the predicate's (`She will never be late.'). An adposition left after a
%% passive is pp(Prep, strand) (`The problem was dealt with.'). A word of
%% ty_interjection(L, Meaning, Word) and a comma before a sentence is
%% intj(Meaning, IR).
known_and_inside :-
    typology_load(english),
    once(typology_read(english, 'I know who the knocker is.', IR1)),
    IR1 = clause(_, _, _, _, O1),
    must('a copula\'s question word', O1, q(copula(present, pos, np(knocker, sg, def, []), wh(who)))),
    once(typology_read(english, 'It is not known who created this piece.', IR2)),
    IR2 = copula(_, neg, _, adj([ap(A2, q(_))])),
    must('a clause after it is ADJ', A2, known),
    once(typology_read(english, 'She will never be late.', IR3)),
    must('an adverb inside a copula', IR3, copula(future, pos, pron(3, sg, f), adj([adv(never, late)]))),
    typology_write(english, IR3, W3),
    must('and written inside it', W3, 'She will never be late.'),
    once(typology_read(english, 'The problem was dealt with.', IR4)),
    IR4 = clause(_, _, _, _, _, [J4]),
    must('a stranded adposition', J4, pp(with, strand)),
    once(typology_read(english, 'Oh, that happened eons ago.', IR5)),
    IR5 = intj(M5, _),
    must('an interjection', M5, oh).

%% 126. AN EXISTENTIAL'S ADVERB, AN ADVERB BEFORE A NOUN'S ADPOSITION
%% PHRASE, A SUBORDINATE CLAUSE ALONE (1.161.0). An adverb after the
%% existential's copula is round its noun phrase, adv(M, NP) (`There is now
%% a dog.'). An adverb between a noun and its adposition phrase is round
%% the phrase, adv(M, pp(...)) (`Events now in process.'). A subordinator
%% and a statement alone are sub(Kind, none, Clause) (`Because he came.').
%% A stranded adposition may have adverbs and the agent after it.
now_and_alone :-
    typology_load(english),
    once(typology_read(english, 'There is now a dog.', IR1)),
    IR1 = exist(_, _, NP1),
    must('an existential\'s adverb', NP1, adv(now, np(dog, sg, indef, []))),
    once(typology_read(english, 'Events now in process.', IR2)),
    IR2 = phrase(np_pp(_, P2)),
    must('an adverb before a noun\'s adposition phrase', P2, adv(now, pp(in, np(process, sg, mass, [])))),
    once(typology_read(english, 'Because he came.', IR3)),
    must('a subordinate clause alone', IR3, sub(because, none, clause(come, past, pos, pron(3, sg, m), none))),
    typology_write(english, IR3, W3),
    must('and written so', W3, 'Because he came.'),
    once(typology_read(english, 'The problem was dealt with by the board.', IR4)),
    IR4 = clause(_, _, _, _, _, Js4),
    must('a stranded adposition and the agent', Js4, [pp(with, strand), pp(by, np(board, sg, def, []))]).

%% 127. AN ADPOSITION PHRASE FIRST, A VERB'S FORM NO ROW HAS, A MODAL
%% BEFORE THE PERFECT (1.162.0). An adposition phrase before a copula's
%% clause is read as the phrase after the clause, and written there
%% (`After the Civil War he was a free man.'). A verb of the command list
%% that no row has is read in every form its class makes (`jotted',
%% `etiolates', `convoyed'). A modal before the perfect is the tense
%% modal_perfect(M) (`should have used'). After a linking verb, an
%% adjective's word that is an adverb's too is the complement's (`The movie
%% seemed new.').
front_and_forms :-
    typology_load(english),
    once(typology_read(english, 'After the Civil War he was a free man.', IR1)),
    typology_write(english, IR1, W1),
    must('an adposition phrase first, written last', W1, 'He was a free man after the Civil War.'),
    once(typology_read(english, 'He jotted a note in the margin.', IR2)),
    IR2 = clause(V2, T2, _, _, _, _),
    must('a verb\'s form no row has', V2-T2, jot-past),
    once(typology_read(english, 'The carpenter should have used his tape measure.', IR3)),
    IR3 = clause(_, T3, _, _, _),
    must('a modal before the perfect', T3, modal_perfect(should)),
    once(typology_read(english, 'The movie seemed new.', IR4)),
    IR4 = clause(_, _, _, _, O4),
    must('a linking verb\'s adjective', O4, sc(adj([new]))).

%% 128. A CLAUSE OF THAT, THE SAME, NEITHER ... NOR (1.163.0). An adjective
%% of the template's clause list takes a clause after it (`Glad that they
%% succeeded.'), and so does one that `so' grades (`So dirty that it
%% smells.'); a noun of the noun clause list does too, in its chance (`He
%% has an idea that we don't like him.'); a copula's predicate may be a
%% clause (`The truth is that she left.'). An adjective of the definite
%% list is written with the article (`His attitude is the same.'), an
%% adverb before it. `Neither' and `either' stand before two adjectives or
%% adverbs joined by `nor' and `or'.
that_and_same :-
    typology_load(english),
    once(typology_read(english, 'Glad that they succeeded.', IR1)),
    IR1 = phrase(adj([ap(A1, that(C1))])), C1 = clause(V1, _, _, _, _, _),
    must('an adjective\'s clause', A1-V1, glad-succeed),
    once(typology_read(english, 'The truth is that she left.', IR2)),
    IR2 = copula(_, _, _, that(C2)), C2 = clause(V2, _, _, _, _, _),
    must('a clause as a copula\'s predicate', V2, leave),
    once(typology_read(english, 'His attitude is always the same.', IR3)),
    IR3 = copula(_, _, _, P3),
    must('the same, an adverb before it', P3, adj([adv(always, same)])),
    typology_write(english, IR3, W3),
    must('and written', W3, 'His attitude is always the same.'),
    once(typology_read(english, 'The dog is neither big nor black.', IR4)),
    IR4 = copula(_, _, _, P4),
    must('neither ... nor', P4, adj([nor([big, black])])).

%% 129. HOW, WHY, ENOUGH, THAN WITH A CLAUSE (1.164.0). The template's
%% ty_exclamation(L, Words) begins an exclamation: an adjective and the
%% copula's echo (`How dull the world is.' excl(copula(...))), or an adverb
%% and its statement. `Why' and `how' are question words of an adjunct,
%% after a verb that takes a question too (`He wondered why it happened.').
%% An adverb of the after_grade list grades after its adjective (`small
%% enough to carry'), and `than' takes a clause (`taller than he is').
how_and_enough :-
    typology_load(english),
    once(typology_read(english, 'How dull the world is.', IR1)),
    IR1 = excl(copula(_, _, _, P1)),
    must('an exclamation of how', P1, adj([dull])),
    typology_write(english, IR1, W1),
    must('and written', W1, 'How dull the world is.'),
    once(typology_read(english, 'He wondered why it happened.', IR2)),
    IR2 = clause(_, _, _, _, q(clause(V2, _, _, _, _, [J2]))),
    must('why, an adjunct\'s question word', V2-J2, happen-wh(why)),
    once(typology_read(english, 'The box is small enough to carry.', IR3)),
    IR3 = copula(_, _, _, adj([ap(A3, _)])),
    must('enough after its adjective', A3, adv(enough, small)),
    once(typology_read(english, 'His boy is taller than he is.', IR4)),
    IR4 = copula(_, _, _, adj([ap(_, pp(than, X4))])),
    ( X4 = cl(echo(_)) -> K4 = echo ; K4 = X4 ),
    must('than and a clause', K4, echo).

%% 130. HERE, HOLLOWLY, SOMEONE'S (1.165.0). Where nothing else reads, an
%% adverb of the template's predicate list is a copula's predicate, read as
%% an adjective of its own word (`The book is here.' adj([here])); a word no
%% row has whose ending is an adverb's of the template's ty_adverb_ending/2
%% row, an adjective with that ending in its place, is an adverb
%% (`hollowly'); a quantifier pronoun of one word is a possessor
%% (`someone's behavior'); and an adverb right after a verb before its
%% clause is the main clause's (`He hoped secretly she would change her
%% mind.').
here_and_made :-
    typology_load(english),
    once(typology_read(english, 'The book is here.', IR1)),
    IR1 = copula(_, _, _, P1),
    must('an adverb as a copula\'s predicate', P1, adj([here])),
    typology_write(english, IR1, W1),
    must('and written', W1, 'The book is here.'),
    once(typology_read(english, 'The ballroom echoed hollowly.', IR2)),
    IR2 = clause(_, _, _, _, _, J2),
    must('an adverb made of an adjective', J2, [adv(hollowly)]),
    once(typology_read(english, 'Excuse someone\'s behavior.', IR3)),
    IR3 = clause(_, _, _, _, of(G3, _)),
    must('a quantifier pronoun as a possessor', G3, qp(some, person)),
    once(typology_read(english, 'He hoped secretly she would change her mind.', IR4)),
    IR4 = clause(V4, _, _, _, _, J4),
    must('an adverb before a clause object', V4-J4, hope-[adv(secretly)]).

%% 131. NEVER, THE DEEPEST, IS JOHN (1.166.0). An adverb of the template's
%% inside list that is a clause's first adjunct is written before a verb of
%% one word or after the first of two (`He never refused a dare.', `They
%% have never coexisted.'), and so is any adverb of a clause whose object
%% is a clause; a second ty_comparative/4 row is the superlative
%% (`the deepest values' adv(most, deep)); where nothing else reads, an
%% adverb before a past verb with no subject is its first adjunct (`Highly
%% influenced by his teacher.'); a name is a copula's predicate (`His home
%% is New Jersey.') and an object's complement (`They called him John.').
never_and_names :-
    typology_load(english),
    IR1 = clause(refuse, modal(could), pos, pron(3, sg, m), np(dare, sg, indef, []), [adv(never)]),
    typology_write(english, IR1, W1),
    must('never written inside the verb\'s words', W1, 'He could never refuse a dare.'),
    once(typology_read(english, 'The deepest values fell.', IR2)),
    IR2 = clause(_, _, _, np(_, _, _, A2), _),
    must('a superlative of one word', A2, [adv(most, deep)]),
    once(typology_read(english, 'Highly influenced by his teacher.', IR3)),
    IR3 = clause(V3, T3, _, _, _, [J3|_]),
    must('an adverb before a past verb with no subject', V3-T3-J3, influence-past-adv(highly)),
    once(typology_read(english, 'His home is New Jersey.', IR4)),
    IR4 = copula(_, _, _, P4),
    must('a name as a copula\'s predicate', P4, name('New Jersey')),
    once(typology_read(english, 'They called him John.', IR5)),
    IR5 = clause(_, _, _, _, oc(_, C5)),
    must('a name as an object\'s complement', C5, name('John')).

%% 132. DOWN TODAY, A ZILLION, GRAFT (1.167.0). A place's or a time's adverb
%% after a word of the predicate list grades it and is written after it
%% (`The stock market is down today.' adj([adv(today, down)])); `a zillion'
%% is an article of two words, as `a million' is; an adverb may stand
%% before a gerund (`for allegedly murdering his wife'); where a verb's
%% word and an article's begin the words, the command is read first;
%% noun phrases joined after `there' take their first item's number
%% (`There was anger and fear.'); `clothes' is plural too.
down_and_commands :-
    typology_load(english),
    once(typology_read(english, 'The stock market is down today.', IR1)),
    IR1 = copula(_, _, _, P1),
    must('a time\'s adverb after a word of the predicate list', P1, adj([adv(today, down)])),
    typology_write(english, IR1, W1),
    must('and written after it', W1, 'The stock market is down today.'),
    once(typology_read(english, 'A zillion people were there.', IR2)),
    IR2 = copula(_, _, np(_, _, D2, _), _),
    must('a zillion', D2, a_zillion),
    once(typology_read(english, 'Graft the cherry tree branch onto the plum tree.', IR3)),
    IR3 = clause(V3, T3, _, _, _, _),
    must('a command read first', V3-T3, graft-imperative),
    once(typology_read(english, 'There was anger and fear.', IR4)),
    IR4 = exist(T4, _, and(Xs4)), length(Xs4, N4),
    must('a joined existence of its first item\'s number', T4-N4, past-2),
    once(typology_read(english, 'The clothes were dry.', IR5)),
    IR5 = copula(_, _, np(_, Num5, _, _), _),
    must('a noun of no singular', Num5, pl).

%% 133. LESS THAN, NOT TO, OFTEN NOT (1.168.0). `less' is a third
%% comparative row, never one word (`less important than his education');
%% a noun phrase of `more' or `less' takes `than' after it, a clause too
%% (`more money than he deserved'); a comparative adverb takes `than' as an
%% adjunct of its own (`He came earlier than we expected.'); `not' before
%% an infinitive or a gerund is its adjuncts' first item neg (`He tried
%% not to laugh.'); a front adverb before a denied copula grades the
%% denial (`Often drugs are not dissociable.'); gerunds are joined inside
%% an adposition phrase (`accused of cheating and stealing').
than_and_denials :-
    typology_load(english),
    once(typology_read(english, 'Her education was less important than his education.', IR1)),
    IR1 = copula(_, _, _, adj([ap(A1, _)])),
    must('less before an adjective with than', A1, adv(less, important)),
    once(typology_read(english, 'He came earlier than we expected.', IR2)),
    IR2 = clause(_, _, _, _, _, [J2a, pp(P2, _)]),
    must('a comparative adverb and than', J2a-P2, adv(earlier)-than),
    once(typology_read(english, 'He tried not to laugh.', IR3)),
    IR3 = clause(_, _, _, _, inf(V3, _, Js3)),
    must('an infinitive denied', V3-Js3, laugh-[neg]),
    typology_write(english, IR3, W3),
    must('and written', W3, 'He tried not to laugh.'),
    once(typology_read(english, 'Often drugs are not dissociable.', IR4)),
    typology_write(english, IR4, W4),
    must('a grade of a denial', W4, 'Drugs are often not dissociable.'),
    once(typology_read(english, 'She was accused of cheating and stealing.', IR5)),
    IR5 = clause(_, _, _, _, _, [pp(of, and(Xs5))]), length(Xs5, N5),
    must('gerunds joined', N5, 2).

%% 134. NO HEAVIER, A ROMAN SETTLEMENT (1.169.0). A word of the template's
%% ty_adjective_list(L, comparative_denial, Words) (English `no') grades a
%% comparative alone (`He was no heavier than a child.' adv(no, adv(more,
%% heavy))); a capital word after an adjective's word is read in small
%% letters as after an article (`An extensive Roman settlement.'); `an'
%% stands before a chance's noun as `a' does (`He took the dogs for an
%% airing.').
no_and_capitals :-
    typology_load(english),
    once(typology_read(english, 'He was no heavier than a child.', IR1)),
    IR1 = copula(_, _, _, adj([ap(A1, _)])),
    must('no before a comparative', A1, adv(no, adv(more, heavy))),
    typology_write(english, IR1, W1),
    must('and written', W1, 'He was no heavier than a child.'),
    once(typology_read(english, 'An extensive Roman settlement.', IR2)),
    IR2 = phrase(np(_, _, _, As2)),
    must('a capital word after an adjective', As2, [extensive, roman]),
    once(typology_read(english, 'He took the dogs for an airing.', IR3)),
    IR3 = clause(_, _, _, _, _, [pp(for, NP3)]),
    must('an before a chance noun', NP3, np(airing, sg, indef, [])).

%% 135. THOUGH, FOR US TO LEAVE, A TV SERIES (1.170.0). `though' is in the
%% template's list ty_adjective_list(L, after_grade, Words) beside
%% `enough': after a comma at the end it grades the copula's adjective
%% (`It might be unpleasant, though.' adv(though, unpleasant)). A word of
%% ty_adjective_list(L, infinitive_subject, Words) (English `for') takes a
%% noun phrase and an infinitive as a clause with its own subject (`The
%% obliging waiter was in no hurry for us to leave.' clause(leave,
%% infinitive, pos, pron(1, pl, _), none)). A capital word that is no word
%% of the language, in small letters either, is a name before a noun, n(W)
%% (`A glossy TV series.').
though_and_names :-
    typology_load(english),
    once(typology_read(english, 'It might be unpleasant, though.', IR1)),
    IR1 = copula(_, _, _, adj([A1])),
    must('though after the adjective', A1, adv(though, unpleasant)),
    once(typology_read(english, 'The obliging waiter was in no hurry for us to leave.', IR2)),
    IR2 = copula(_, _, _, pp(in, np_pp(_, pp(for, C2)))),
    C2 = clause(V2, F2, _, pron(P2, N2, _), _),
    must('for + a noun phrase + an infinitive', V2-F2-P2-N2, leave-infinitive-1-pl),
    typology_write(english, IR2, W2),
    must('and written', W2, 'The obliging waiter was in no hurry for us to leave.'),
    once(typology_read(english, 'A glossy TV series.', IR3)),
    IR3 = phrase(np(_, _, _, As3)),
    must('a name before a noun', As3, [glossy, n('TV')]),
    typology_write(english, IR3, W3),
    must('and written', W3, 'A glossy TV series.').

%% 136. CRANK UP, A NEW ONE, THEY ALL LEFT (1.172.0). A verb of the command
%% list no row has takes a particle after it in a chance of its own (`Crank
%% up the engine.' clause(crank_up, ...)). A word of the template's list
%% ty_noun_list(L, pro_form, Words) (English `one') is a noun of its own
%% word after an adjective or an article (`Trade in an old car for a new
%% one.' np(one, sg, indef, [new])). A floating `all' after a subject
%% pronoun is read as `all of' the pronoun (`They all left.'
%% part(all, pron(3, pl, _)), written `All of them left.').
particles_and_ones :-
    typology_load(english),
    once(typology_read(english, 'Crank up the engine.', IR1)),
    IR1 = clause(V1, _, _, _, _),
    must('a particle verb of a command verb', V1, crank_up),
    once(typology_read(english, 'Trade in an old car for a new one.', IR2)),
    IR2 = clause(_, _, _, _, _, [pp(for, NP2)]),
    must('one after an adjective', NP2, np(one, sg, indef, [new])),
    typology_write(english, IR2, W2),
    must('and written', W2, 'Trade in an old car for a new one.'),
    once(typology_read(english, 'They all left.', IR3)),
    IR3 = clause(_, _, _, part(Q3, pron(P3, N3, _)), _),
    must('all after a pronoun', Q3-P3-N3, all-3-pl),
    typology_write(english, IR3, W3),
    must('and written', W3, 'All of them left.').

%% 137. A BREED OF DOG (1.173.0). After `of' a bare noun of a person or an
%% animal is the kind it names, as a bare noun of a thing is there (`A
%% breed of dog.' of(np(dog, sg, mass, []), np(breed, sg, indef, []))); as
%% a clause's subject it is still none (`Boy sees the dog.'). `Not' before
%% a subject of all or every is not(NP), and the clause is positive (`Not
%% all organisms are utilizers of oxygen.', `Not everyone agrees.').
of_kinds :-
    typology_load(english),
    once(typology_read(english, 'A breed of dog.', IR1)),
    IR1 = phrase(of(NP1, _)),
    must('a bare animal noun after of', NP1, np(dog, sg, mass, [])),
    typology_write(english, IR1, W1),
    must('and written', W1, 'A breed of dog.'),
    ( once(typology_read(english, 'Boy sees the dog.', IR2)) -> true ; IR2 = none ),
    must('not as a subject', IR2, none),
    once(typology_read(english, 'Not everyone agrees.', IR3)),
    IR3 = clause(_, _, P3, S3, _),
    must('not before everyone', P3-S3, pos-not(qp(every, person))),
    typology_write(english, IR3, W3),
    must('and written', W3, 'Not everyone agrees.').

%% 138. BUT THERE IS NO CHOICE (1.174.0). A sentence that begins with a
%% conjunction's word is lead(Kind, IR), read where nothing else reads
%% (`But there is no choice.' lead(but, exist(...))); a personal pronoun
%% and a noun phrase after a verb no row names with two objects are the two
%% objects, where nothing else reads (`She e-mailed me the good news.'); a
%% time phrase of `every' is no second object and no complement (`He read
%% the book every night.' [time(np(night, sg, every, []))]).
leads_and_times :-
    typology_load(english),
    once(typology_read(english, 'But there is no choice.', IR1)),
    IR1 = lead(K1, _),
    must('a conjunction first', K1, but),
    typology_write(english, IR1, W1),
    must('and written', W1, 'But there is no choice.'),
    once(typology_read(english, 'She e-mailed me the good news.', IR2)),
    IR2 = clause(_, _, _, _, io(pron(Pe2, Nu2, _), _)),
    must('a pronoun as the first of two objects', Pe2-Nu2, 1-sg),
    typology_write(english, IR2, W2),
    must('and written', W2, 'She e-mailed me the good news.'),
    once(typology_read(english, 'He read the book every night.', IR3)),
    IR3 = clause(_, _, _, _, O3, J3),
    must('the object and the time', O3-J3, np(book, sg, def, [])-[time(np(night, sg, every, []))]),
    typology_write(english, IR3, W3),
    must('and written', W3, 'He read the book every night.').

%% 139. SHE IS THE SMARTEST (1.175.0). The article before a comparative or
%% a superlative in a copula's predicate is a mark on it, the(adv(M, A)),
%% so `She is smartest.' and `She is the smartest.' are each written back
%% as they were; a copula after an adposition phrase is read with its
%% subject first (`Among his gifts is his capacity for true altruism.');
%% `persons' is a second plural of person, written `people'.
the_and_among :-
    typology_load(english),
    once(typology_read(english, 'She is the smartest.', IR1)),
    IR1 = copula(_, _, _, adj([A1])),
    must('the article before a superlative', A1, the(adv(most, smart))),
    typology_write(english, IR1, W1),
    must('and written', W1, 'She is the smartest.'),
    once(typology_read(english, 'Among his gifts is his capacity for true altruism.', IR2)),
    IR2 = copula(_, _, _, P2),
    P2 = pp(Prep2, _),
    must('the phrase is the predicate', Prep2, among),
    typology_write(english, IR2, W2),
    must('written with its subject first', W2, 'His capacity for true altruism is among his gifts.'),
    once(typology_read(english, 'Stateless persons.', IR3)),
    must('persons is person', IR3, phrase(np(person, pl, indef, [stateless]))),
    typology_write(english, IR3, W3),
    must('written with person\'s plural', W3, 'Stateless people.').


%% 140. NOTHING TO DO, THERE WAS (1.176.0). An infinitive of `do' may have
%% no object, the noun phrase before it its object; a quantifier pronoun
%% takes an adposition phrase or an infinitive where a phrase stands; an
%% adposition phrase before `there was' is read after its noun phrase.
nothing_and_there :-
    typology_load(english),
    once(typology_read(english, 'He has nothing to do.', IR1)),
    must('nothing to do', IR1, clause(have, present, pos, pron(3, sg, m), qp(no, thing), [inf(do, none)])),
    once(typology_read(english, 'There was nothing to read.', IR2)),
    must('a pronoun and its infinitive', IR2, exist(past, pos, np_pp(qp(no, thing), inf(read, none, [])))),
    once(typology_read(english, 'In the room there was a dog.', IR3)),
    must('the adjunct after the noun phrase', IR3, exist(past, pos, np_pp(np(dog, sg, indef, []), pp(in, np(room, sg, def, []))))),
    typology_write(english, IR3, W3),
    must('and written so', W3, 'There was a dog in the room.').


%% 141. WHAT TO DO, A YEAR, A MOMENT (1.177.0). A question word and an
%% infinitive are a verb's object, a question of no subject; a time may
%% follow an existence's noun phrase; an indefinite noun of time is a
%% length of time; an adverb between two commas, or first beside another,
%% is read last.
what_to_do_and_waits :-
    typology_load(english),
    once(typology_read(english, 'He knew what to do.', IR1)),
    must('what to do', IR1, clause(know, past, pos, pron(3, sg, m), q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what), [])))),
    once(typology_read(english, 'There was a dog last year.', IR2)),
    must('a time after the noun phrase', IR2, exist(past, pos, np_pp(np(dog, sg, indef, []), time(np(year, sg, mass, [last]))))),
    once(typology_read(english, 'He waited an hour.', IR3)),
    must('a length of time', IR3, clause(wait, past, pos, pron(3, sg, m), none, [time(np(hour, sg, indef, []))])),
    once(typology_read(english, 'The case, then, is closed.', IR4)),
    typology_write(english, IR4, W4),
    must('an adverb between commas, written last', W4, 'The case is closed then.').


%% 142. GIVEN A BOOK, TRAVELLED, SOMEWHERE (1.178.0). A passive whose
%% subject was the active's indirect object keeps the direct object; a verb
%% that ends in one l doubles it before -ed and -ing in British spelling,
%% and is written as the American; somewhere, home and the like are a
%% copula's predicate.
given_and_travelled :-
    typology_load(english),
    once(typology_read(english, 'He was given a book.', IR1)),
    must('a passive that keeps its object', IR1, clause(give, pass(past), pos, pron(3, sg, m), np(book, sg, indef, []))),
    once(typology_read(english, 'He travelled.', IR2)),
    must('travelled', IR2, clause(travel, past, pos, pron(3, sg, m), none)),
    typology_write(english, IR2, W2),
    must('and written so', W2, 'He traveled.'),
    once(typology_read(english, 'She must be somewhere.', IR3)),
    must('somewhere as a predicate', IR3, copula(modal(must), pos, pron(3, sg, f), adj([somewhere]))).

%% 143. MINE, HE'S GOTTEN, FOUND (1.179.0). A possessive pronoun alone is
%% the possessed noun phrase whose noun the text leaves unsaid, of(Pronoun,
%% np(one, N, def, [])); `'s' before a verb's participle that is no past
%% is `has'; `found' first in a sentence is the past of find with no
%% subject, never a command.
mine_and_has :-
    typology_load(english),
    once(typology_read(english, 'Mine is red.', IR1)),
    IR1 = copula(_, _, of(pron(P1, N1, _), One), _),
    must('a possessive pronoun alone', P1-N1-One, 1-sg-np(one, sg, def, [])),
    once(typology_read(english, 'He\'s always gotten a long leash.', IR2)),
    must('has before a participle', IR2, clause(get, perfect, pos, pron(3, sg, m), np(leash, sg, indef, [long]), [adv(always)])),
    typology_write(english, IR2, W2),
    must('and written so', W2, 'He has always gotten a long leash.'),
    once(typology_read(english, 'Found an answer straightaway.', IR3)),
    must('found, the past of find', IR3, clause(find, past, pos, pron(3, sg, zero), np(answer, sg, indef, []), [adv(straightaway)])).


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
