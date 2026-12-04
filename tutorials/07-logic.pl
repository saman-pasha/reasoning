%% The reasoning tutorial 07 -- library(reasoning/logic): level 2 of the
%% translator, a logic form made from the typology IR (TRANSLATOR-PLAN.md).
%%
%% TIER 2: `use_module(library(reasoning/logic))', from logic.pl, over
%% library(reasoning/typology) and its templates. Clauses only: no model,
%% no store.
%%
%%     cocolog -s tutorials/07-logic.pl
%%
%% TWO LEVELS OF IR. The typology IR (lesson 06) keeps what a sentence
%% says: its roles, its tense, its definiteness, its words of meaning, the
%% same for every language. The logic form keeps what a program can hold:
%% facts, rules and queries over predicates and terms. Rules make the
%% second from the first, so every language the typology reads has its
%% logic form; what has none yet says why.
%%
%% COCOLOG IS A TEMPLATE TOO (templates/cocolog.pl): the logic form written
%% as Cocolog source and read back. A programming language connects to the
%% logic form alone, so a Spanish sentence gets its Cocolog by the same
%% rules as an English one.
%%
%% AND BACK. Cocolog is said in a natural language the other way: the logic
%% form to the typology IR, the typology IR to a sentence. A sentence is
%% kept only where it reads back to the same logic form; what none says is
%% a general sentence.

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/logic)).

main :-
    typology_load(english),
    typology_load(spanish),
    facts,
    rules,
    questions,
    why,
    cocolog,
    english_again,
    measured,
    tenses,
    adjuncts,
    pronouns,
    possessors,
    objects,
    plurals,
    terms,
    individuals,
    relations,
    whens,
    phrases,
    commands,
    noun_adpositions,
    prepositions,
    unsaid_subjects,
    noun_modifiers,
    adjective_phrases,
    text_individuals,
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
    complement_terms,
    pp_phrase,
    adjunct_first,
    perfect_passive,
    count_words,
    modals,
    negation,
    adjective_alone,
    operator_names,
    ones,
    article_names,
    two_objects,
    predeterminers,
    possessed_heads,
    comparatives,
    demonstratives,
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
    joined_terms,
    relatives,
    more_grammar_words,
    gerund_places,
    quantified_args,
    copula_names,
    relation_names,
    copula_tails,
    clause_objects,
    parts_and_equals,
    adverbs_and_articles,
    chance_nouns,
    quantified_possessors,
    joined_possessors,
    grades_and_denials,
    rule_objects,
    no_existences,
    adverbs_apart,
    participles_at_level2,
    phrases_at_level2,
    joined_at_level2,
    or_and_denied,
    fought_at_level2,
    asked_at_level2,
    known_at_level2,
    now_at_level2,
    front_at_level2,
    that_at_level2,
    how_at_level2,
    here_at_level2,
    never_at_level2,
    down_at_level2,
    than_at_level2,
    none_at_level2,
    though_at_level2,
    ones_at_level2,
    someone_at_level2,
    everyone_at_level2,
    the_at_level2,
    nothing_at_level2,
    what_at_level2,
    given_at_level2,
    mine_at_level2,
    format("~ndone~n", []).

%% 1. A FACT. A name, a definite noun phrase and a bare noun are constants,
%% and a statement of constants is its facts.
facts :-
    logic_readings(english, 'Socrates is human.', [U1]),
    must('a name is a constant', U1, utterance(assertion, [fact(pred(human, [const(socrates)]))])),
    logic_readings(english, 'John sees the dog.', [U2]),
    must('a verb with an object is a predicate of two', U2,
         utterance(assertion, [fact(pred(see, [const(john), const(the(dog))]))])).

%% 2. A RULE. `every' makes a variable whose noun is the rule's condition;
%% an if clause gives more conditions, its pronoun the main clause's
%% subject; an indefinite subject is generic, a rule first and one
%% individual's facts second.
rules :-
    logic_readings(english, 'Every human is mortal.', [U1]),
    must('every', U1, utterance(assertion, [rule(pred(mortal, [var(1)]), pred(human, [var(1)]))])),
    logic_readings(english, 'A person is happy if they are healthy and safe.', [U2]),
    must('an if clause', U2,
         utterance(assertion, [rule(pred(happy, [var(1)]),
                                    and([pred(person, [var(1)]), pred(healthy, [var(1)]), pred(safe, [var(1)])]))])),
    logic_readings(english, 'A person likes music.', Us3),
    length(Us3, N3),
    must('an indefinite subject has two readings', N3, 2),
    logic_readings(spanish, 'Cada perro duerme.', [U4|_]),
    must('Spanish, the same rules', U4, utterance(assertion, [rule(pred(sleep, [var(1)]), pred(dog, [var(1)]))])).

%% 3. A QUERY. A question word is the query's variable.
questions :-
    logic_readings(english, 'Who is human?', [U1]),
    must('who', U1, utterance(question, [query(pred(human, [var(1)]))])),
    logic_readings(english, 'Is Socrates human?', [U2]),
    must('a yes or no question', U2, utterance(question, [query(pred(human, [const(socrates)]))])).

%% 4. NO GUESS. What has no logic form yet says why, and is not made one.
why :-
    once(typology_read(english, 'The dog is not big and black.', IR1)),
    logic_why(IR1, W1),
    must('a negation of two atoms', W1, negation),
    once(typology_read(english, 'Every boy has a dog that he loves.', IR2)),
    logic_why(IR2, W2),
    must('an object that is no constant', W2, object(generic)).

%% 5. COCOLOG. The writer makes a fact, a rule or a query of each item; the
%% reader makes the logic form of a Cocolog text again. A predicate that
%% Cocolog defines already gets the template's prefix: sleep/1 is a
%% builtin, so `John sleeps.' is is_sleep(john), and the reader takes the
%% prefix off. The clause written from Spanish runs.
cocolog :-
    logic_translate(english, cocolog, 'Every human is mortal.', C1),
    must('a rule', C1, 'mortal(A) :-\n    human(A).\n'),
    logic_translate(english, cocolog, 'Who is human?', C2),
    must('a query', C2, '?- human(A).\n'),
    logic_translate(english, cocolog, 'John sleeps.', C3),
    must('a reserved name', C3, 'is_sleep(john).\n'),
    cocolog_read(C3, U4),
    must('read back', U4, utterance(assertion, [fact(pred(sleep, [const(john)]))])),
    logic_readings(english, 'A person is happy if they are healthy and safe.', [U5]),
    cocolog_write(U5, C5),
    cocolog_read(C5, U6),
    ( U6 =@= U5 -> R6 = same ; R6 = U6 ),
    must('English, Cocolog and back', R6, same),
    logic_translate(spanish, cocolog, 'Cada perro duerme.', C7),
    show('Spanish', C7),
    sub_atom(C7, 0, _, 2, S8),
    term_string(T8, S8),
    assertz(T8),
    assertz(dog(rex)),
    ( is_sleep(rex) -> R8 = proved ; R8 = failed ),
    must('a rule written runs', R8, proved).

%% 6. COCOLOG INTO ENGLISH. Each item is a sentence that reads back to it.
%% A word of two classes is said as its commoner use of one thing (`sleep'
%% a verb, `man' a noun); a predicate that is no word holds for its terms.
english_again :-
    logic_translate(cocolog, english, 'mortal(X) :- human(X).', E1),
    must('a rule', E1, 'Every human is mortal.'),
    logic_translate(cocolog, english, 'is_sleep(john). man(socrates).', E2),
    must('two facts', E2, 'John sleeps. Socrates is a man.'),
    logic_translate(cocolog, english, '?- see(X, the(dog)).', E3),
    must('a query', E3, 'Who sees the dog?'),
    logic_translate(cocolog, english, 'append(a, b, c).', E4),
    must('no word', E4, 'Append holds for a, b and c.'),
    logic_translate(cocolog, spanish, 'happy(X) :- person(X), healthy(X), safe(X).', E5),
    show('Spanish', E5),
    logic_readings(english, 'A person is happy if they are healthy and safe.', [U6]),
    cocolog_write(U6, C6),
    logic_translate(cocolog, english, C6, E6),
    logic_readings(english, E6, Us6),
    ( memberchk(U6, Us6) -> R6 = kept ; R6 = lost ),
    must('English, Cocolog, English', R6, kept).

%% 7. THE SECOND MEASURE. Sentences and the Cocolog each should give,
%% written by hand (lexicon/logic.txt has 208): how many the translator
%% gets right, and how many of the Cocolog texts come back as English that
%% reads to them. tools/logic/measure.pl prints the whole file's.
measured :-
    logic_measure(english, ['Socrates is human.'-'human(socrates).',
                            'Whom does Mary love?'-'?- love(mary, X).'],
                  measure(N, Right, _, Kept, _, Misses, _)),
    must('sentences', N, 2),
    must('right', Right, 1),
    must('kept', Kept, 1),
    must('why one is not', Misses, [miss('Whom does Mary love?', unread)]).

%% 8. A TENSE. The past, the future, the perfect and the pluperfect are said
%% of each atom of their clause, never of a subject's noun: a man is a man
%% at all times. Cocolog writes the tense round the atom.
tenses :-
    logic_translate(english, cocolog, 'John slept.', C1),
    must('the past', C1, 'past(is_sleep(john)).\n'),
    logic_translate(english, cocolog, 'Every man was happy.', C2),
    must('a rule in the past', C2, 'past(happy(A)) :-\n    man(A).\n'),
    logic_translate(cocolog, english, 'future(see(mary, the(dog))).', E3),
    must('the future, in English', E3, 'Mary will see the dog.'),
    logic_translate(cocolog, spanish, 'perfect(see(mary, the(dog))).', E4),
    show('the perfect, in Spanish', E4).

%% 9. AN ADJUNCT. An adposition phrase or an adverb of a clause is said of
%% each atom of the clause, inside its tense: Cocolog writes it round the
%% atom, the adposition of two arguments (the atom and the place) and the
%% adverb of one. An adposition phrase after `is' is a predicate of two.
adjuncts :-
    logic_translate(english, cocolog, 'John walked to the house.', C1),
    must('a place in the past', C1, 'past(to(walk(john), the(house))).\n'),
    logic_translate(english, cocolog, 'Mary runs quickly.', C2),
    must('an adverb', C2, 'quickly(run(mary)).\n'),
    logic_translate(english, cocolog, 'The book is on the table.', C3),
    must('a predicate of a place', C3, 'on(the(book), the(table)).\n'),
    logic_translate(cocolog, english, 'in(is_sleep(X), the(house)) :- dog(X).', E4),
    must('back into English', E4, 'Every dog sleeps in the house.').

%% 10. A PRONOUN. In a text a pronoun is the noun phrase it refers to, from
%% an earlier sentence; alone it is a constant of its own, its word, which
%% every sentence that says it shares.
pronouns :-
    logic_translate(english, cocolog, 'John sleeps. He dreams.', C1),
    must('a referent', C1, 'is_sleep(john).\ndream(john).\n'),
    logic_translate(english, cocolog, 'She sees him.', C2),
    must('no referent', C2, 'see(she, he).\n'),
    logic_translate(cocolog, english, 'dog(a(dog)). past(bark(a(dog))). past(hungry(a(dog))).', E3),
    must('an individual said again', E3, 'A dog barked. It was hungry.').

%% 11. A POSSESSOR. The possessed and its possessor are one constant,
%% of(Possessed, Possessor). `the edge of the bed' and `the bed's edge' are
%% one constant, of(edge, the(bed)), as they say one thing.
possessors :-
    logic_translate(english, cocolog, 'His dog sleeps.', C1),
    must('a possessive pronoun', C1, 'is_sleep(of(dog, he)).\n'),
    logic_translate(english, cocolog, 'She sat on the edge of the bed.', C2),
    must('an adposition\'s possessor', C2, 'past(on(sit(she), of(edge, the(bed)))).\n'),
    logic_translate(cocolog, english, 'big(of(house, of(dog, the(boy)))).', E3),
    must('a possessor\'s possessor, back', E3, 'The boy\'s dog\'s house is big.').

%% 12. AN INDEFINITE OBJECT. In a statement it is an individual and its
%% noun a fact of it; in a question or a condition a variable, as `a dog'
%% there means some dog; in a rule's conclusion (since 1.151.0) an
%% individual, its facts first: `Every boy sees a dog.' says a(dog) of
%% each boy, and does not say whether each boy sees another dog.
objects :-
    logic_translate(english, cocolog, 'He received a letter.', C1),
    must('in a statement', C1, 'letter(a(letter)).\npast(receive(he, a(letter))).\n'),
    logic_translate(english, cocolog, 'Who sees a dog?', C2),
    must('in a question', C2, '?- see(A, B), dog(B).\n'),
    logic_translate(cocolog, english, 'happy(X) :- person(X), own(X, Y), dog(Y).', E3),
    must('in a condition, back', E3, 'A person is happy if they own a dog.'),
    logic_translate(english, cocolog, 'Every boy sees a dog.', C4),
    must('in a rule\'s conclusion', C4, 'dog(a(dog)).\nsee(A, a(dog)) :-\n    boy(A).\n').

%% 13. A PLURAL DEFINITE NOUN PHRASE. `the rebels' is one constant, the
%% group: the(pl(rebel)), the meaning and its number, the same in every
%% language (Spanish `los perros' is the(pl(dog)) too).
plurals :-
    logic_translate(english, cocolog, 'The rebels salted the fields.', C1),
    must('a group', C1, 'past(salt(the(pl(rebel)), the(pl(field)))).\n'),
    logic_translate(spanish, cocolog, 'Los perros duermen.', C2),
    must('from Spanish', C2, 'is_sleep(the(pl(dog))).\n'),
    logic_translate(cocolog, english, 'cold(of(pl(hand), he)).', E3),
    must('a plural possessed, back', E3, 'His hands are cold.').

%% 14. A CONSTANT IS A TERM. A noun phrase with a determiner keeps its
%% structure in Cocolog: the(dog), the(pl(rebel)), the(big(dog)), a(dog),
%% of(dog, john). So a program can ask by the structure: is_sleep(the(X))
%% finds every definite thing that sleeps, and a name is no definite thing.
terms :-
    logic_translate(english, cocolog, 'The big old dog sleeps.', C1),
    must('adjectives', C1, 'is_sleep(the(big(old(dog)))).\n'),
    logic_translate(english, cocolog, 'His hands are cold.', C2),
    must('a plural possessed', C2, 'cold(of(pl(hand), he)).\n'),
    assertz(lesson_sleeps(the(dog))), assertz(lesson_sleeps(john)), assertz(lesson_sleeps(the(cat))),
    findall(X, lesson_sleeps(the(X)), Xs),
    must('every definite thing that sleeps', Xs, [dog, cat]).

:- dynamic lesson_sleeps/1.

%% 15. AN INDEFINITE NOUN PHRASE IS AN INDIVIDUAL wherever a statement says
%% it: an object, an adjunct's, a possessor and a possessed. Its term is
%% a(T), T as in the(T), so it keeps its adjectives and its number, and its
%% facts say its noun and its adjectives. In a question it is a variable.
individuals :-
    logic_translate(english, cocolog, 'He sat on a chair.', C1),
    must('an adjunct\'s individual', C1, 'chair(a(chair)).\npast(on(sit(he), a(chair))).\n'),
    logic_translate(english, cocolog, 'She bought books.', C2),
    must('a plural individual', C2, 'book(a(pl(book))).\npast(buy(she, a(pl(book)))).\n'),
    logic_translate(english, cocolog, 'He bought a book of stamps.', C3),
    must('a possessed and its possessor',
         C3, 'book(a(of(book, a(pl(stamp))))).\nstamp(a(pl(stamp))).\npast(buy(he, a(of(book, a(pl(stamp)))))).\n'),
    logic_translate(cocolog, english, 'woman(a(good(woman))). good(a(good(woman))). woman(a(bad(woman))). bad(a(bad(woman))). past(meet(a(good(woman)), a(bad(woman)))).', E4),
    must('two individuals of one noun', E4, 'A good woman met a bad woman.'),
    logic_translate(english, cocolog, 'Who knows the father of a student?', C5),
    must('a variable inside a constant', C5, '?- know(A, of(father, B)), student(B).\n').

%% 16. A NOUN OF RELATION is a predicate of two: `John is Mary's father.'
%% and `John is the father of Mary.' are father(john, mary). So a program
%% can reason over the relation: a father's father is a grandfather.
relations :-
    logic_translate(english, cocolog, 'John is Mary\'s father.', C1),
    must('a possessive', C1, 'father(john, mary).\n'),
    logic_translate(english, cocolog, 'Bob is the father of John.', C2),
    must('of', C2, 'father(bob, john).\n'),
    logic_translate(english, cocolog, 'Who is the father of John?', C3),
    must('a question', C3, '?- father(A, john).\n'),
    logic_translate(cocolog, english, 'father(john, mary).', E4),
    must('back into English', E4, 'John is Mary\'s father.'),
    assertz(lesson_father(john, mary)), assertz(lesson_father(bob, john)),
    findall(G-C, ( lesson_father(G, F), lesson_father(F, C) ), GCs),
    must('a grandfather', GCs, [bob-mary]).

:- dynamic lesson_father/2.

%% 17. WHEN. In the present it is a rule, as `if' is; in a tense it links
%% the main clause's atom to the when clause's, when(A, B), each in its own
%% tense, so a program can ask what happened when something happened.
whens :-
    logic_translate(english, cocolog, 'John sleeps when Mary sings.', C1),
    must('the present, a rule', C1, 'is_sleep(john) :-\n    sing(mary).\n'),
    logic_translate(english, cocolog, 'John slept when Mary sang.', C2),
    must('a tense, a link', C2, 'when(past(is_sleep(john)), past(sing(mary))).\n'),
    logic_translate(cocolog, english, 'when(past(bark(the(dog))), past(sing(mary))).', E3),
    must('back into English', E3, 'The dog barked when Mary sang.'),
    assertz(lesson_when(past(sleep(john)), past(sing(mary)))),
    assertz(lesson_when(past(bark(the(dog))), past(sing(mary)))),
    findall(A, lesson_when(A, past(sing(mary))), As),
    must('what happened when Mary sang', As, [past(sleep(john)), past(bark(the(dog)))]).

:- dynamic lesson_when/2.

%% 18. A NOUN PHRASE ALONE is a sentence too (most of WordNet's example
%% sentences are one): it says its noun and its adjectives of its term,
%% an indefinite one's individual, and comes back as the phrase.
phrases :-
    logic_translate(english, cocolog, 'A heavy coat.', C1),
    must('an individual', C1, 'coat(a(heavy(coat))).\nheavy(a(heavy(coat))).\n'),
    logic_translate(english, cocolog, 'The portals of the cathedral.', C2),
    must('a possessed', C2, 'portal(of(pl(portal), the(cathedral))).\n'),
    logic_translate(cocolog, english, 'year(the(past(year))). past(the(past(year))).', E3),
    must('back into English', E3, 'The past year.').

%% 19. A COMMAND is its atoms in the imperative, a tense, its subject you:
%% Cocolog writes imperative(Atom).
commands :-
    logic_translate(english, cocolog, 'Mince the garlic.', C1),
    must('a command', C1, 'imperative(mince(you, the(garlic))).\n'),
    logic_translate(cocolog, english, 'cake(a(cake)). imperative(make(you, a(cake))).', E2),
    must('back into English', E2, 'Make a cake.').

%% 20. A NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT is one constant, the
%% adposition's term inside the(...) or a(...), Prep(Head, X), as of/2 is
%% for a possessor; a program asks by its structure.
noun_adpositions :-
    logic_translate(english, cocolog, 'The house on the hill is old.', C1),
    must('one constant', C1, 'old(the(on(house, the(hill)))).\n'),
    logic_translate(cocolog, english, 'is_sleep(the(with(man, the(hat)))).', E2),
    must('back into English', E2, 'The man with the hat sleeps.').

%% 21. EVERY PREPOSITION is a predicate of two, as in/2 is: round the atom
%% it modifies, or between a copula's subject and its noun phrase.
prepositions :-
    logic_translate(english, cocolog, 'He slept during the storm.', C1),
    must('round the atom', C1, 'past(during(is_sleep(he), the(storm))).\n'),
    logic_translate(english, cocolog, 'The book is at the station.', C2),
    must('after is', C2, 'at(the(book), the(station)).\n').

%% 22. A CLAUSE WITH NO SUBJECT says its atoms of someone, and is said back
%% with `Someone'.
unsaid_subjects :-
    logic_translate(english, cocolog, 'Took the joke well.', C1),
    must('of someone', C1, 'past(well(take(someone, the(joke)))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'Someone took the joke well.').

%% 23. A NOUN BEFORE A NOUN is no atom of one argument (a glove
%% compartment is no glove): nn(Modifier, Thing), in a constant's term and
%% as a predicate of two.
noun_modifiers :-
    logic_translate(english, cocolog, 'Every leather jacket is expensive.', C1),
    must('a rule', C1, 'expensive(A) :-\n    jacket(A),\n    nn(leather, A).\n'),
    logic_translate(english, cocolog, 'The patient is on life support.', C2),
    must('a constant', C2, 'on(the(patient), nn(life, support)).\n').

%% 24. AN ADJECTIVE WITH AN ADPOSITION PHRASE is the adjective's atom
%% inside the phrase, as a clause's adjunct is round its verb's.
adjective_phrases :-
    logic_translate(english, cocolog, 'He was aware of the danger.', C1),
    must('in the past', C1, 'past(of(aware(he), the(danger))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'He was aware of the danger.').

%% 25. A TEXT'S INDIVIDUALS are each its own: a second `something' or `a
%% dog' is another one (something_2, a(dog, 2)), and a pronoun after a
%% generic sentence is generic too.
text_individuals :-
    logic_translate(english, cocolog, 'Something is red. Something is blue.', C1),
    must('two things', C1, 'red(something).\nblue(something_2).\n'),
    logic_translate(english, cocolog, 'A dog barks. It sleeps.', C2),
    must('every dog, twice', C2, 'bark(A) :-\n    dog(A).\nis_sleep(A) :-\n    dog(A).\n').

%% 26. AN ADVERB THAT GRADES AN ADJECTIVE is round the adjective's atom, as
%% a clause's adverb is round its verb's.
graded_adjectives :-
    logic_translate(english, cocolog, 'She was incurably optimistic.', C1),
    must('in the past', C1, 'past(incurably(optimistic(she))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'She was incurably optimistic.').

%% 27. AN ADJECTIVE WITH AN ADPOSITION PHRASE IN A NOUN PHRASE is in the
%% noun phrase's term, A(T, Prep, X), and said of it as a copula's phrase
%% is: the adjective's atom inside the phrase.
adjectives_after_noun :-
    logic_translate(english, cocolog, 'A book full of errors.', C1),
    must('an individual and its phrase', C1, 'book(a(full(book, of, a(pl(error))))).\nof(full(a(full(book, of, a(pl(error))))), a(pl(error))).\nerror(a(pl(error))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'A book full of errors.').

%% 28. AN ADJECTIVE WRITTEN WITH A CAPITAL is its meaning's atom, and the
%% English template puts the capital back.
capital_adjectives :-
    logic_translate(english, cocolog, 'The Guyanese capital.', C1),
    must('the small atom', C1, 'capital(the(guyanese(capital))).\nguyanese(the(guyanese(capital))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English, the capital', E2, 'The Guyanese capital.').

%% 29. A BARE NOUN AFTER `of' is a constant of its own, inside the
%% possessed's term.
of_bare_nouns :-
    logic_translate(english, cocolog, 'He felt a stream of air.', C1),
    must('the air a constant', C1, 'stream(a(of(stream, air))).\npast(feel(he, a(of(stream, air)))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'He felt a stream of air.').

%% 30. A PHRASAL VERB is one predicate, named by its meaning.
phrasal_verbs :-
    logic_translate(english, cocolog, 'The mayor threw out the first ball.', C1),
    must('the predicate throw_out', C1, 'past(throw_out(the(mayor), the(first(ball)))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English, the particle after the verb', E2, 'The mayor threw out the first ball.').

%% 31. AN INFINITIVE AS A VERB'S OBJECT is the term to(Atom), said of the
%% clause's own subject.
infinitives :-
    logic_translate(english, cocolog, 'He tried to catch her eye.', C1),
    must('the term to(...)', C1, 'past(try(he, to(catch(he, of(eye, she))))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('back into English', E2, 'He tried to catch her eye.').

%% 32. AN INFINITIVE AFTER AN ADJECTIVE is its second argument, to(Atom);
%% after an object of a verb like `ask', to(Atom) said of the object; ONE
%% OF PURPOSE is the term to(Atom, Atom2), said of the subject.
infinitive_places :-
    logic_translate(english, cocolog, 'He is glad to help.', C1),
    must('the adjective\'s second argument', C1, 'glad(he, to(help(he))).\n'),
    logic_translate(english, cocolog, 'He asked her to leave the room.', C2),
    must('said of the object', C2, 'past(ask(he, to(leave(she, the(room))))).\n'),
    logic_translate(english, cocolog, 'He used pressure to stop the bleeding.', C3),
    must('of purpose', C3, 'past(to(use(he, pressure), stop(he, the(bleeding)))).\n'),
    logic_translate(cocolog, english, C3, E4),
    must('back into English', E4, 'He used pressure to stop the bleeding.').

%% 33. THE INFINITIVE OF ANOTHER LANGUAGE has English's logic form, so the
%% same Cocolog.
infinitive_languages :-
    typology_load(spanish),
    logic_translate(spanish, cocolog, 'El niño quiere ver al perro.', C1),
    must('Spanish into Cocolog', C1, 'want(the(boy), to(see(the(boy), the(dog)))).\n'),
    logic_translate(cocolog, english, C1, E2),
    must('and into English', E2, 'The boy wants to see the dog.').

%% 34. THE PASSIVE (1.98.0) is its active: the agent `by NP' its subject,
%% else someone the text does not name, and an object's infinitive the
%% patient's. Back into English it is the active.
passive :-
    typology_load(english),
    logic_translate(english, cocolog, 'The pass was fumbled.', C1),
    must('the passive into Cocolog', C1, 'past(fumble(someone, the(pass))).\n'),
    logic_translate(english, cocolog, 'The house was built by the workers.', C2),
    must('with its agent', C2, 'past(build(the(pl(worker)), the(house))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and into English', E2, 'The workers built the house.'),
    logic_translate(english, cocolog, 'He was asked to leave the room.', C3),
    must('an object\'s infinitive', C3, 'past(ask(someone, to(leave(he, the(room))))).\n').

%% 35. A PASSIVE INFINITIVE (1.99.0) is the active's, its patient the
%% clause's own subject, and back into English the passive infinitive; an
%% adverb inside the verb's words is round the atom, as any adverb is.
passive_places :-
    typology_load(english),
    logic_translate(english, cocolog, 'The machine needs to be serviced.', C1),
    must('a passive infinitive', C1, 'need(the(machine), to(service(someone, the(machine)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'The machine needs to be serviced.'),
    logic_translate(english, cocolog, 'He promptly forgot the address.', C2),
    must('an adverb before the verb', C2, 'past(promptly(forget(he, the(address)))).\n').

%% 36. AN OBJECT'S COMPLEMENT (1.100.0) is the verb's third argument: the
%% atom a copula would make of the object, the object its first argument;
%% a passive's is its active's, and back into English the complement after
%% the object.
object_complement :-
    typology_load(english),
    logic_translate(english, cocolog, 'He considered the dog small.', C1),
    must('the complement an atom of the object', C1, 'past(consider(he, the(dog), small(the(dog)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'He considered the dog small.'),
    logic_translate(english, cocolog, 'The dog was considered small.', C2),
    must('a passive with a complement', C2, 'past(consider(someone, the(dog), small(the(dog)))).\n').

%% 37. A PASSIVE IN ANOTHER LANGUAGE (1.101.0) is its active at level 2, as
%% English's is: a Spanish passive into Cocolog and out as German.
passive_languages :-
    typology_load(spanish),
    typology_load(german),
    logic_translate(spanish, cocolog, 'El perro fue visto por el niño.', C1),
    must('a Spanish passive, its active', C1, 'past(see(the(boy), the(dog))).\n'),
    logic_translate(cocolog, german, C1, G1),
    must('and into German', G1, 'Der Junge sah den Hund.').

%% 38. THE PROGRESSIVE (1.102.0) is a tense of its own in Cocolog: the
%% template's name round the atom, progressive, past_progressive,
%% perfect_progressive ...; and back into English.
progressive :-
    typology_load(english),
    logic_translate(english, cocolog, 'The engine is idling.', C1),
    must('the present progressive', C1, 'progressive(idle(the(engine))).\n'),
    logic_translate(cocolog, english, 'past_progressive(purl(the(water))).\n', E2),
    must('back into English', E2, 'The water was purling.').

%% 39. A COMPLEMENT OF SEVERAL ATOMS (1.103.0) is the noun phrase's term,
%% an indefinite one a(Shape) and no fact; a progressive passive is the
%% progressive of its active.
complement_terms :-
    typology_load(english),
    logic_translate(english, cocolog, 'They considered him a good man.', C1),
    must('a noun phrase of two atoms', C1, 'past(consider(they, he, a(good(man)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'They considered him a good man.'),
    logic_translate(english, cocolog, 'The house is being built.', C2),
    must('a progressive passive', C2, 'progressive(build(someone, the(house))).\n').

%% 40. AN ADPOSITION PHRASE ALONE (1.104.0) is said of something, as a
%% copula's adposition phrase is said of its subject; back into English
%% it is that copula.
pp_phrase :-
    typology_load(english),
    logic_translate(english, cocolog, 'In direct sunlight.', C1),
    must('the phrase said of something', C1, 'in(something, direct(sunlight)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Something is in direct sunlight.').

%% 41. AN ADJUNCT BEFORE THE SUBJECT (1.105.0) is the clause's adjunct as
%% any is, round its atom; back into English it stands at the end.
adjunct_first :-
    typology_load(english),
    logic_translate(english, cocolog, 'Suddenly the dog barked.', C1),
    must('the adverb round the atom', C1, 'past(suddenly(bark(the(dog)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'The dog barked suddenly.').

%% 42. THE PERFECT PASSIVE OF GERMAN (1.106.0) is the active's perfect, as
%% English's is.
perfect_passive :-
    typology_load(german),
    logic_translate(german, cocolog, 'Das Mädchen ist vom Jungen gesehen worden.', C1),
    must('the active perfect', C1, 'perfect(see(the(boy), the(girl))).\n').

%% 43. A NUMBER OR A QUANTIFIER (1.107.0) is an indefinite noun phrase
%% with the word its first modifier, as an adjective is; back into
%% English the word is the determiner again.
count_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'Two dogs slept.', C1),
    must('the group', C1, 'dog(a(pl(two(dog)))).\ntwo(a(pl(two(dog)))).\npast(is_sleep(a(pl(two(dog))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Two dogs slept.').

%% 44. THE CONDITIONAL AND THE MODALS (1.108.0) are tenses, each its own
%% name in Cocolog, as past is.
modals :-
    typology_load(english),
    logic_translate(english, cocolog, 'In bridge you must follow suit.', C1),
    must('a modal', C1, 'must(in(follow(you, suit), bridge)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'You must follow suit in bridge.'),
    logic_translate(english, cocolog, 'The dog would sleep.', C2),
    must('the conditional', C2, 'conditional(is_sleep(the(dog))).\n').

%% 45. A NEGATION (1.109.0) is said round the clause's one atom, outside
%% its tense; not/1 is Cocolog's, so its name is is_not.
negation :-
    typology_load(english),
    logic_translate(english, cocolog, 'John did not sleep.', C1),
    must('a negation', C1, 'is_not(past(is_sleep(john))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'John did not sleep.').

%% 46. AN ADJECTIVE PHRASE ALONE (1.113.0) is said of something, as an
%% adposition phrase alone is.
adjective_alone :-
    typology_load(english),
    logic_translate(english, cocolog, 'Potentially useful.', C1),
    must('an adjective phrase alone', C1, 'potentially(useful(something)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Something is potentially useful.').

%% 47. AN OPERATOR'S NAME (1.114.0) is reserved, as a builtin's is: as/2
%% is written is_as/2, and read back without its prefix.
operator_names :-
    typology_load(english),
    logic_translate(english, cocolog, 'Meek as a mouse.', C1),
    must('as/2 written is_as/2', C1, 'mouse(a(mouse)).\nis_as(meek(something), a(mouse)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Something is meek as a mouse.').

%% 48. `ONE'S' (1.115.0) is someone's: a possessor someone is `one's' in
%% English.
ones :-
    typology_load(english),
    logic_translate(english, cocolog, 'Catch one\'s breath.', C1),
    must('one\'s', C1, 'imperative(catch(you, of(breath, someone))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Catch one\'s breath.').

%% 49. A NAME WITH ITS ARTICLE (1.116.0) is a constant the_Name, and back
%% in English its article is small.
article_names :-
    typology_load(english),
    logic_translate(english, cocolog, 'The Missouri feeds into the Mississippi.', C1),
    must('the_missouri, the_mississippi', C1, 'into(feed(the_missouri), the_mississippi).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'The Missouri feeds into the Mississippi.').

%% 50. A VERB WITH TWO OBJECTS (1.117.0) is a predicate of three: the
%% subject, the one the thing goes to and the thing.
two_objects :-
    typology_load(english),
    logic_translate(english, cocolog, 'John gives Mary the book.', C1),
    must('give/3', C1, 'give(john, mary, the(book)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'John gives Mary the book.').

%% 51. ALL BEFORE A DEFINITE NOUN PHRASE (1.118.0) is the whole group the
%% noun phrase names, a constant all(T); before a bare noun, a rule.
predeterminers :-
    typology_load(english),
    logic_translate(english, cocolog, 'All the dogs bark.', C1),
    must('the whole group', C1, 'bark(all(the(pl(dog)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'All the dogs bark.'),
    logic_translate(english, cocolog, 'All dogs bark.', C2),
    must('every dog', C2, 'bark(A) :-\n    dog(A).\n').

%% 52. A POSSESSED HEAD WITH ITS OWN POSSESSIVE PRONOUN (1.119.0) is the
%% inner possessive's term inside the outer one.
possessed_heads :-
    typology_load(english),
    logic_translate(english, cocolog, 'Her acceptance of the gift encouraged him.', C1),
    must('of(of(acceptance, she), the(gift))', C1, 'past(encourage(of(of(acceptance, she), the(gift)), he)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Her acceptance of the gift encouraged him.').

%% 53. A COMPARATIVE (1.120.0) is a predicate named by its word: of two
%% with what `than' names, of one alone.
comparatives :-
    typology_load(english),
    logic_translate(english, cocolog, 'John is taller than Mary.', C1),
    must('taller/2', C1, 'taller(john, mary).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'John is taller than Mary.'),
    logic_translate(english, cocolog, 'The tales are more approachable than the novels.', C2),
    must('a long adjective', C2, 'more_approachable(the(pl(tale)), the(pl(novel))).\n').

%% 54. A NOUN PHRASE WITH A DEMONSTRATIVE (1.121.0) is a constant, the
%% determiner round its term as `the' is.
demonstratives :-
    typology_load(english),
    logic_translate(english, cocolog, 'Park your bag in this locker.', C1),
    must('this(locker)', C1, 'imperative(in(park(you, of(bag, you)), this(locker))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Park your bag in this locker.').

%% 55. A LINKING VERB'S COMPLEMENT (1.122.0) is the verb's second argument,
%% the atom a copula would make of the subject.
linking_verbs :-
    typology_load(english),
    logic_translate(english, cocolog, 'The witness remained silent.', C1),
    must('remain(W, silent(W))', C1, 'past(remain(the(witness), silent(the(witness)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'The witness remained silent.').

%% 56. A WORD ONLY WORDNET'S INDEX HAS (1.123.0) is a word of Cocolog as any
%% is: `scald' is no SemCor-counted verb.
every_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'Scald the milk.', C1),
    must('scald(you, the(milk))', C1, 'imperative(scald(you, the(milk))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'Scald the milk.').

%% 57. A LONG WORD (1.124.0) is a word of Cocolog as any is.
long_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'It grew geometrically.', C1),
    must('geometrically(grow(it))', C1, 'past(geometrically(grow(it))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and into English', E1, 'It grew geometrically.').

%% 58. SUCH AS (1.125.0) is an adposition's predicate, such_as(T, X).
such_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'A professional field such as law.', C1),
    must('such_as(professional(field), law)', C1, 'field(a(such_as(professional(field), law))).\nprofessional(a(such_as(professional(field), law))).\n').

%% 59. A REFLEXIVE PRONOUN (1.126.0), refl(Pronoun) in the IR, is since
%% 1.127.0 its clause's subject where that is a constant, and back from
%% Cocolog a reflexive again; with no subject it has no form
%% (pronoun(reflexive)).
reflexives :-
    typology_load(english),
    logic_translate(english, cocolog, 'She expressed herself pithily.', C1),
    must('express(she, she)', C1, 'past(pithily(express(she, she))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'She expressed herself pithily.').

%% 60. A NUMBER AFTER `THE' AND A GROUP (1.127.0): `the two lovers' is the
%% constant the(pl(two(lover))), `the poor' the(group(poor)).
numbers_and_groups :-
    typology_load(english),
    logic_translate(english, cocolog, 'The poor knew themselves.', C1),
    must('the(group(poor))', C1, 'past(know(the(group(poor)), the(group(poor)))).\n').

%% 61. A HYPHENATED WORD (1.128.0) is a quoted atom in Cocolog.
hyphen_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'He is self-conscious.', C1),
    must('\'self-conscious\'(he)', C1, '\'self-conscious\'(he).\n').


%% 62. A DASH (1.129.0) is its two sentences' items, back in English as two
%% sentences; `of' after a verb is an adposition's predicate.
dash_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'That intangible thing--the soul.', C1),
    must('a dash', C1, 'thing(that(intangible(thing))).\nintangible(that(intangible(thing))).\nsoul(the(soul)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'That intangible thing. The soul.'),
    logic_translate(english, cocolog, 'This passage smells of plagiarism.', C2),
    must('smells of', C2, 'of(smell(this(passage)), plagiarism).\n').


%% 63. A PARTICLE (1.130.0) as an adverb is a predicate around the verb's
%% atom, as an adposition the adposition's; a plural is pl(...) where the
%% word is also another noun.
particles :-
    typology_load(english),
    logic_translate(english, cocolog, 'Smoke billowed up into the sky.', C1),
    must('billowed up into', C1, 'past(into(up(billow(smoke)), the(sky))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Smoke billowed up into the sky.'),
    logic_translate(english, cocolog, 'His story brought tears to her eyes.', C2),
    must('tears to her eyes', C2, 'tear(a(pl(tear))).\npast(to(bring(of(story, he), a(pl(tear))), of(pl(eye), she))).\n').


%% 64. AN ADJECTIVE'S WORD THAT GRADES ONE (1.131.0) is round the
%% adjective's atom, as any adverb that grades one is (`still', `most');
%% `only' before a definite noun phrase is the constant only(T) round its
%% term, as `all' is.
grading_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'The building is still unfinished.', C1),
    must('still unfinished', C1, 'still(unfinished(the(building))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The building is still unfinished.'),
    logic_translate(english, cocolog, 'He saw only his mother.', C2),
    must('only his mother', C2, 'past(see(he, only(of(mother, he)))).\n').


%% 65. A COPULA WITH NO SUBJECT (1.132.0) is said of someone, as a clause
%% with none is; `of' first is the adposition's predicate.
unsaid_copula :-
    typology_load(english),
    logic_translate(english, cocolog, 'Was stupid from fatigue.', C1),
    must('was stupid from fatigue', C1, 'past(from(stupid(someone), fatigue)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Someone was stupid from fatigue.'),
    logic_translate(english, cocolog, 'The ceremony was of short duration.', C2),
    must('of short duration', C2, 'past(of(the(ceremony), short(duration))).\n').


%% 66. A CAPITAL WORD READ IN SMALL LETTERS (1.133.0) is its word's
%% predicate, as any noun's or adjective's.
small_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'The economic growth overjoyed the German industry.', C1),
    must('the german industry', C1, 'past(overjoy(the(economic(growth)), the(german(industry)))).\n').


%% 67. TWO ADJECTIVES BUT JOINS (1.134.0) are each a predicate, as two
%% `and' joins are: the `but' says a contrast, which no fact keeps.
but_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'His shooting was slow but accurate.', C1),
    must('slow but accurate', C1, 'past(slow(of(shooting, he))).\npast(accurate(of(shooting, he))).\n'),
    logic_translate(english, cocolog, 'Don\'t overload the car.', C2),
    must('don\'t', C2, 'is_not(imperative(overload(you, the(car)))).\n').


%% 68. NOUN PHRASES JOINED WHERE A TERM STANDS (1.135.0) are one constant,
%% and(T1, ..., Tn): the group, a pair `between' needs whole. A joined
%% subject or object is a clause of each item still. `or' makes or(T1, ...,
%% Tn) of constants, never of an indefinite one, which `or' never says is
%% there.
joined_terms :-
    typology_load(english),
    logic_translate(english, cocolog, 'The city pulsated with music and excitement.', C1),
    must('with music and excitement', C1, 'past(with(pulsate(the(city)), and(music, excitement))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The city pulsated with music and excitement.'),
    logic_translate(english, cocolog, 'John or Mary sleeps.', C2),
    must('john or mary', C2, 'is_sleep(or(john, mary)).\n').


%% 69. A NOUN PHRASE WITH A RELATIVE CLAUSE (1.136.0) is its head's entity,
%% and the relative clause's atoms are said of the head's term, the gap
%% that term: a constant's facts, an individual's, or a rule's conditions.
relatives :-
    typology_load(english),
    logic_translate(english, cocolog, 'The horse that won the race is a good stayer.', C1),
    must('the horse that won the race', C1, 'past(win(the(horse), the(race))).\nstayer(the(horse)).\ngood(the(horse)).\n'),
    logic_translate(english, cocolog, 'Every man who is wise is happy.', C2),
    must('every man who is wise', C2, 'happy(A) :-\n    man(A),\n    wise(A).\n').


%% 70. MORE GRAMMAR WORDS (1.137.0): a subordinate clause of though,
%% since, until, while, unless, before or after is its kind's atom over
%% the main clause's and its own, K(Main, Clause); the copula's
%% infinitive is to(P(Subject)); a gerund is the constant ing(Atom), its
%% atom said of someone.
more_grammar_words :-
    typology_load(english),
    logic_translate(english, cocolog, 'Combustion grew until revolt was unavoidable.', C1),
    must('until', C1, 'until(past(grow(combustion)), past(unavoidable(revolt))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Combustion grew until revolt was unavoidable.'),
    logic_translate(english, cocolog, 'The patient appeared to be in distress.', C2),
    must('to be in distress', C2, 'past(appear(the(patient), to(in(the(patient), distress)))).\n'),
    logic_translate(english, cocolog, 'Swimming is fun.', C3),
    must('swimming', C3, 'fun(ing(swim(someone))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Swimming is fun.').


%% 71. THE GERUND IN MORE PLACES (1.138.0) is the constant ing(Atom) where
%% its term stands, after an adposition, after `of' and as an object; an
%% adposition of several words is one predicate; an adjective `too' grades
%% with its infinitive is the adverb round the adjective's predicate.
gerund_places :-
    typology_load(english),
    logic_translate(english, cocolog, 'He hated painting the ceiling.', C1),
    must('a gerund object', C1, 'past(hate(he, ing(paint(someone, the(ceiling))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'He hated painting the ceiling.'),
    logic_translate(english, cocolog, 'He left because of the rain.', C2),
    must('because of', C2, 'past(because_of(leave(he), the(rain))).\n'),
    logic_translate(english, cocolog, 'The dog is too old to run.', C3),
    must('too old to run', C3, 'too(old(the(dog), to(run(the(dog))))).\n').


%% 72. NO, EVERY, ANY AND SOME THAT ARE NO SUBJECT (1.139.0). `This' and
%% `that' alone are constants. `No' is `every' and the clause denied. A
%% noun phrase of `every', `no' or `any' that is a constant's object, an
%% adposition's or an adjunct's makes a rule over its variable; `some'
%% before such a noun is its first modifier, as a number is.
quantified_args :-
    typology_load(english),
    logic_translate(english, cocolog, 'That is cool.', C1),
    must('that alone', C1, 'cool(that).\n'),
    logic_translate(english, cocolog, 'No dog barks.', C2),
    must('no as a subject', C2, 'is_not(bark(A)) :-\n    dog(A).\n'),
    logic_translate(english, cocolog, 'We have no bananas.', C3),
    must('no as an object', C3, 'is_not(have(we, A)) :-\n    banana(A).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'We have no banana.'),
    logic_translate(english, cocolog, 'He explored every nook.', C4),
    must('every as an object', C4, 'past(explore(he, A)) :-\n    nook(A).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'He explored every nook.'),
    logic_translate(english, cocolog, 'He had made some money on the side.', C5),
    must('some as an object', C5, 'money(a(some(money))).\nsome(a(some(money))).\npluperfect(on(make(he, a(some(money))), the(side))).\n').


%% 73. THE SAME THING, A PREDICATE WITH A RELATIVE CLAUSE, A TIME (1.140.0).
%% A copula's definite noun phrase is the same thing as the subject,
%% same(Subject, Term); a copula's noun phrase with a relative clause is
%% the noun phrase's atoms and the clause's, said of the subject; a noun
%% phrase of time is at_time(Atom, Term).
copula_names :-
    typology_load(english),
    logic_translate(english, cocolog, 'Leather is the latest vogue.', C1),
    must('the same thing', C1, 'same(leather, the(latest(vogue))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Leather is the latest vogue.'),
    logic_translate(english, cocolog, 'He is a man who enjoys his comfort.', C2),
    must('a predicate with a relative clause', C2, 'enjoy(he, of(comfort, he)).\nman(he).\n'),
    logic_translate(english, cocolog, 'She topped her class every year.', C3),
    must('every year', C3, 'past(at_time(top(she, of(class, she)), A)) :-\n    year(A).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'She topped her class every year.').


%% 74. A NOUN OF RELATION WITH ADJECTIVES, AS, A COMPLEMENT OF ADJECTIVES
%% (1.141.0). A noun of relation's adjectives are in its name, the words
%% joined as a comparative's are; `as' is a subordinator; a linking verb's
%% complement of adjectives joined is and(F1, ..., Fn).
relation_names :-
    typology_load(english),
    logic_translate(english, cocolog, 'Gossip was the main business of the evening.', C1),
    must('main business', C1, 'past(main_business(gossip, the(evening))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Gossip was the evening\'s main business.'),
    logic_translate(english, cocolog, 'Their closeness grew as the night wore on.', C2),
    must('as', C2, 'is_as(past(grow(of(closeness, they))), past(wear_on(the(night)))).\n'),
    logic_translate(english, cocolog, 'His arguments seemed shallow and tedious.', C3),
    must('shallow and tedious', C3, 'past(seem(of(pl(argument), he), and(shallow(of(pl(argument), he)), tedious(of(pl(argument), he))))).\n').

%% 75. A COPULA'S NOUN PHRASE WITH AN ADPOSITION PHRASE, A GERUND NOUN
%% (1.143.0). The noun phrase's atoms and the adposition's are each said of
%% the subject; a gerund noun is a noun's predicate, and back.
copula_tails :-
    typology_load(english),
    logic_translate(english, cocolog, 'He was a hero in the war.', C1),
    must('a hero in the war', C1, 'past(hero(he)).\npast(in(he, the(war))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'He was a hero. He was in the war.'),
    logic_translate(english, cocolog, 'The harvesting was complete.', C2),
    must('a gerund noun', C2, 'past(complete(the(harvesting))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'The harvesting was complete.').

%% 76. A CLAUSE AS A VERB'S OBJECT, AN ADVERB BEFORE A COPULA'S NOUN PHRASE
%% (1.144.0). The clause is a term, that(Atom), its one atom in its own
%% tense; the adverb is round each atom the copula says of the subject.
clause_objects :-
    typology_load(english),
    logic_translate(english, cocolog, 'He claimed that the evidence was a plant.', C1),
    must('a clause object', C1, 'past(claim(he, that(past(plant(the(evidence)))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'He claimed that the evidence was a plant.'),
    logic_translate(english, cocolog, 'He is still a child.', C2),
    must('an adverb before a copula noun phrase', C2, 'still(child(he)).\n').

%% 77. A PART OF A NOUN PHRASE, AN EQUATIVE, RATHER THAN (1.145.0). A part
%% is the constant Q_of(T) round its noun phrase's term; an equative a
%% predicate of two named by its adverb and its adjective; `rather than'
%% says its first adjective and denies its second.
parts_and_equals :-
    typology_load(english),
    logic_translate(english, cocolog, 'One of the boys came.', C1),
    must('a part', C1, 'past(come(one_of(the(pl(boy))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'One of the boys came.'),
    logic_translate(english, cocolog, 'He is as tall as his father.', C2),
    must('an equative', C2, 'as_tall(he, of(father, he)).\n'),
    logic_translate(english, cocolog, 'The house is big rather than small.', C3),
    must('rather than', C3, 'big(the(house)).\nis_not(small(the(house))).\n').

%% 78. SO, THOSE WHO, A POSSESSOR IN A POSSESSED HEAD (1.146.0). `so'
%% joins two clauses, so(A, B), a command among them; `those who' is
%% everyone the relative clause says; a possessed head with a possessor of
%% its own is the inner term inside the outer one.
adverbs_and_articles :-
    typology_load(english),
    logic_translate(english, cocolog, 'Treat the water so it can be drunk.', C1),
    must('so after a command', C1, 'so(imperative(treat(you, the(water))), can(drunk(it))).\n'),
    logic_translate(english, cocolog, 'He forgave those who had harmed him.', C2),
    must('those who', C2, 'past(forgive(he, A)) :-\n    pluperfect(harm(A, he)).\n'),
    logic_translate(english, cocolog, 'The world\'s heritage of knowledge.', C3),
    must('a possessor in a possessed head', C3, 'heritage(of(of(heritage, the(world)), knowledge)).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'The world\'s heritage of knowledge.').

%% 79. A WORDNET NOUN, A PART AS A PREDICATE, A COMMAND UNDER IF (1.147.0).
%% A noun the reader's chance gives is a noun's predicate as any noun is;
%% `one of' after a copula is the part's predicate, one_of(X, Group); a
%% command's condition keeps its own pronoun, and a pronoun of an if
%% clause stands for the main subject only where it agrees with it.
chance_nouns :-
    typology_load(english),
    logic_translate(english, cocolog, 'A deep gash.', C1),
    must('a WordNet noun', C1, 'gash(a(deep(gash))).\ndeep(a(deep(gash))).\n'),
    logic_translate(english, cocolog, 'A limousine is one of the fringe benefits of the job.', C2),
    must('a part as a predicate', C2, 'one_of(A, of(pl(fringe(benefit)), the(job))) :-\n    limousine(A).\n'),
    logic_translate(english, cocolog, 'Close the door if he sleeps.', C3),
    must('a command under if', C3, 'imperative(is_close(you, the(door))) :-\n    is_sleep(he).\n'),
    logic_translate(english, cocolog, 'If she sings, he sleeps.', C4),
    must('a pronoun that does not agree keeps its own', C4, 'is_sleep(he) :-\n    sing(she).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'He sleeps if she sings.').

%% 80. A POSSESSOR OF EVERY OR ALL, A PASSIVE'S PURPOSE, NO SLOUCH
%% (1.148.0). A possessor of `every' or `each' is a rule's variable, as an
%% object of theirs is; one of `all' is the group all(T); a passive's
%% infinitive of purpose is said of the passive's subject, never of its
%% agent; `no' before a copula's noun denies the noun's atom.
quantified_possessors :-
    typology_load(english),
    logic_translate(english, cocolog, 'He saw the cover of every book.', C1),
    must('a possessor of every', C1, 'past(see(he, of(cover, A))) :-\n    book(A).\n'),
    logic_translate(english, cocolog, 'The appellate court demanded the production of all documents.', C2),
    must('a possessor of all', C2, 'past(demand(the(appellate(court)), of(production, all(pl(document))))).\n'),
    logic_translate(english, cocolog, 'An umpire was appointed to settle the tax case.', C3),
    must('a passive purpose', C3, 'umpire(a(umpire)).\npast(to(appoint(someone, a(umpire)), settle(a(umpire), the(nn(tax, case))))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back, a passive', E3, 'An umpire was appointed to settle the tax case.'),
    logic_translate(english, cocolog, 'He is no slouch.', C4),
    must('no before a copula noun', C4, 'is_not(slouch(he)).\n').

%% 81. BARE NOUNS JOINED AS A POSSESSOR, A SHARED DETERMINER, A PARTICIPLE
%% AS AN ADJECTIVE, WIN WITH TWO OBJECTS (1.149.0). A possessor of bare
%% noun phrases joined is one term, and(T1, ..., Tn), each individual's
%% facts after the possessed's, and it comes back as one possessor; a
%% shared possessive pronoun is each item's; a participle the chance read
%% as an adjective is an adjective's predicate; `win' takes two objects
%% as `give' does.
joined_possessors :-
    typology_load(english),
    logic_translate(english, cocolog, 'A crowd of sitters and standers.', C1),
    must('bare nouns joined as a possessor', C1, 'crowd(a(of(crowd, and(a(pl(sitter)), a(pl(stander)))))).\nsitter(a(pl(sitter))).\nstander(a(pl(stander))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'A crowd of sitters and standers.'),
    logic_translate(english, cocolog, 'He is remembered for his generosity and civilization.', C2),
    must('a shared possessive pronoun', C2, 'for(remembered(he), and(of(generosity, he), of(civilization, he))).\n'),
    logic_translate(english, cocolog, 'We live in a cybernated age.', C3),
    must('a participle as an adjective', C3, 'age(a(cybernated(age))).\ncybernated(a(cybernated(age))).\nin(live(we), a(cybernated(age))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back, a participle', E3, 'We live in a cybernated age.'),
    logic_translate(english, cocolog, 'His diligence won him quick promotions.', C4),
    must('win with two objects', C4, 'promotion(a(pl(quick(promotion)))).\nquick(a(pl(quick(promotion)))).\npast(win(of(diligence, he), he, a(pl(quick(promotion))))).\n').

%% 82. A GRADE OF A GRADED ADJECTIVE, AN ADVERB BEFORE A COPULA'S
%% ADPOSITION PHRASE, AN ADJECTIVE'S WORD AS AN ADVERB, A PHRASE DENIED
%% (1.150.0). Each grade is its adverb's predicate round the adjective's
%% (rather(indecently(dressed(she)))); an adverb before a copula's
%% adposition phrase is its predicate round the adposition's
%% (madly(in(she, love))); an adjective's word read as an adverb is an
%% adverb's predicate, and back; a phrase denied is a denied existence of
%% an indefinite (`Not a blessed dime.' is_not(exist(A)) :- dime(A),
%% blessed(A)) and else is denied of something.
grades_and_denials :-
    typology_load(english),
    logic_translate(english, cocolog, 'She was rather indecently dressed.', C1),
    must('a grade of a graded adjective', C1, 'past(rather(indecently(dressed(she)))).\n'),
    logic_translate(english, cocolog, 'She was madly in love.', C2),
    must('an adverb before a copula\'s adposition phrase', C2, 'past(madly(in(she, love))).\n'),
    logic_translate(english, cocolog, 'They meet monthly.', C3),
    must('an adjective\'s word as an adverb', C3, 'monthly(meet(they)).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'They meet monthly.'),
    logic_translate(english, cocolog, 'Not a blessed dime.', C4),
    must('a phrase denied', C4, 'is_not(exist(A)) :-\n    dime(A),\n    blessed(A).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back, a denied existence', E4, 'No blessed dime exists.').

%% 83. AN INDEFINITE OBJECT IN A RULE'S CONCLUSION, A DENIED EXISTENCE WITH
%% AN ADPOSITION PHRASE, MUCH (1.151.0). A rule's indefinite object is its
%% individual a(T), as a statement's is, its facts first: one term for
%% every X of the rule, and the rule does not say whether each X has
%% another. A denied existence's adposition phrase is a condition of its
%% variable. `much' is its predicate round what it grades, a comparative's
%% predicate of two too.
rule_objects :-
    typology_load(english),
    logic_translate(english, cocolog, 'Every child needs a role model.', C1),
    must('an indefinite object in a rule', C1, 'model(a(nn(role, model))).\nnn(role, a(nn(role, model))).\nneed(A, a(nn(role, model))) :-\n    child(A).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Every child needs a role model.'),
    logic_translate(english, cocolog, 'Not a policeman in sight.', C2),
    must('a denied existence with an adposition phrase', C2, 'is_not(exist(A)) :-\n    policeman(A),\n    in(A, sight).\n'),
    logic_translate(english, cocolog, 'The male fur seal is much larger than the female.', C3),
    must('a graded comparative', C3, 'much(larger(the(male(nn(fur, seal))), the(female))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back, the comparative', E3, 'The male fur seal is much larger than the female.'),
    ( logic_translate(english, cocolog, 'Every boy has a dog that he loves.', C4) -> true ; C4 = none ),
    must('no rule where a pronoun may stand for its variable', C4, none).

%% 84. THE EXISTENCE OF A NOUN PHRASE OF NO, A DENIED INDIVIDUAL, A PHRASE
%% WORD (1.152.0). `There is no dog.' is `There is not a dog.', a rule of
%% the denied existence; a denied existence whose noun phrase would be an
%% individual has no Cocolog, as its facts would say the individual exists
%% (`There was not a meeting of minds.'); and a phrase word of WordNet is
%% its predicate round what it says (in_vain).
no_existences :-
    typology_load(english),
    logic_translate(english, cocolog, 'There is no dog.', C1),
    must('the existence of a noun phrase of no', C1, 'is_not(exist(A)) :-\n    dog(A).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'No dog exists.'),
    ( logic_translate(english, cocolog, 'There was not a meeting of minds.', C2) -> true ; C2 = none ),
    must('no denied existence of an individual', C2, none),
    logic_translate(english, cocolog, 'He looked for her in vain.', C3),
    must('a phrase word', C3, 'past(in_vain(for(look(he), she))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back, the phrase word', E3, 'He looked for her in vain.').

%% 85. RATHER THAN, A SUBORDINATOR OF SEVERAL WORDS, TWO ADVERBS APART
%% (1.153.0). Noun phrases joined by `rather than' are one constant,
%% rather(X, Y); `as if', `as soon as' and `as long as' are the predicate
%% round the two clauses, as `if' is; and two adverbs come back as two
%% (`She arrived late usually.'), where two of -ly come back joined
%% (`slowly and quietly').
adverbs_apart :-
    typology_load(english),
    logic_translate(english, cocolog, 'The dog rather than the cat sleeps.', C1),
    must('rather than, one constant', C1, 'is_sleep(rather(the(dog), the(cat))).\n'),
    logic_translate(english, cocolog, 'The dog sleeps as long as the cat sleeps.', C2),
    must('a subordinator of three words', C2, 'as_long_as(is_sleep(the(dog)), is_sleep(the(cat))).\n'),
    logic_translate(cocolog, english, 'past(usually(late(arrive(she)))).', E3),
    must('two adverbs apart', E3, 'She arrived late usually.'),
    logic_translate(cocolog, english, 'quietly(slowly(sing(mary))).', E4),
    must('two adverbs of -ly joined', E4, 'Mary sings slowly and quietly.').

%% 86. A PARTICIPLE, A GERUND AFTER A SUBORDINATOR, AN INFINITIVE AFTER IT
%% (1.154.0). A participle's relative clause is the present's, as `that
%% eats' is; a gerund after a subordinator is its atom said of the main
%% clause's subject; and `It is A to V' is the adjective said of the
%% infinitive, whose atom someone does.
participles_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The dog eating the bone sleeps.', C1),
    must('a participle\'s relative clause', C1, 'eat(the(dog), the(bone)).\nis_sleep(the(dog)).\n'),
    logic_translate(english, cocolog, 'The boy smiled while watching the dog.', C2),
    must('a gerund after while', C2, 'while(past(smile(the(boy))), watch(the(boy), the(dog))).\n'),
    logic_translate(english, cocolog, 'It is ludicrous to call a cottage a mansion.', C3),
    must('an infinitive after it', C3, 'ludicrous(to(is_call(someone, a(cottage), mansion(a(cottage))))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'It is ludicrous to call a cottage a mansion.').

%% 87. A PHRASE SAID OF THE SUBJECT, AN INFINITIVE AS A PREDICATE (1.155.0).
%% A phrase before or after a statement (dep(Phrase, Main)) is two
%% statements: the phrase said of the main clause's subject, in the past
%% where the main clause is in one of the past's tenses; an infinitive as a
%% copula's predicate is the same thing as the subject, to(Atom), its atom
%% said of someone; a noun of relation with an adposition phrase is the
%% relation's atom and the adposition's, each said of the subject.
phrases_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'Tired, he left.', C1),
    must('a phrase before a statement', C1, 'past(tired(he)).\npast(leave(he)).\n'),
    logic_translate(english, cocolog, 'The men were walking slowly, carrying the boxes.', C2),
    must('a participle after a statement', C2, 'past(carry(the(pl(man)), the(pl(box)))).\npast_progressive(slowly(walk(the(pl(man))))).\n'),
    logic_translate(english, cocolog, 'Their answer was to sue me.', C3),
    must('an infinitive as a predicate', C3, 'past(same(of(answer, they), to(sue(someone, i)))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Their answer was to sue me.'),
    logic_translate(english, cocolog, 'The dog is his friend from school.', C4),
    must('a noun of relation with a tail', C4, 'friend(the(dog), he).\nfrom(the(dog), school).\n').

%% 88. THINGS JOINED, AN INFINITIVE AFTER A COPULA'S NOUN PHRASE (1.156.0).
%% Two commands joined are two commands; a copula's two predicates joined
%% are the atoms of each, said of the subject, and the denied first one of
%% `but' its atom denied; an infinitive after a copula's noun phrase, where
%% the subject is `it', is what the noun phrase is said of, to(Atom).
joined_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'Upend the box and empty the contents.', C1),
    must('two commands joined', C1, 'imperative(upend(you, the(box))).\nimperative(empty(you, the(pl(content)))).\n'),
    logic_translate(english, cocolog, 'The nomination was brief and to the point.', C2),
    must('a copula\'s predicates joined', C2, 'past(brief(the(nomination))).\npast(to(the(nomination), the(point))).\n'),
    logic_translate(english, cocolog, 'The factor is not nitrate but phosphate.', C3),
    must('not X but Y', C3, 'is_not(nitrate(the(factor))).\nphosphate(the(factor)).\n'),
    logic_translate(english, cocolog, 'It is a crime to commit suicide.', C4),
    must('an infinitive after it', C4, 'crime(to(commit(someone, suicide))).\n').

%% 89. OR, NOT X BUT Y, A CLEFT (1.157.0). Statements joined by `or' are
%% the atom or(A, B); not X but Y where a noun phrase stands is two
%% statements, the second denied; and `it', a copula and not X but Y with a
%% relative clause say the relative clause's atoms of Y and its atom of X
%% denied. An adverb that is an adjective's word too stands round a
%% copula's adjective, and comes back into English as it was.
or_and_denied :-
    typology_load(english),
    logic_translate(english, cocolog, 'The dog sleeps or the cat sleeps.', C1),
    must('or', C1, 'or(is_sleep(the(dog)), is_sleep(the(cat))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The dog sleeps or the cat sleeps.'),
    logic_translate(english, cocolog, 'He found not a cat but a dog.', C2),
    must('not X but Y', C2, 'dog(a(dog)).\npast(find(he, a(dog))).\ncat(a(cat)).\nis_not(past(find(he, a(cat)))).\n'),
    logic_translate(english, cocolog, 'It is not work but worry that kills.', C3),
    must('a cleft', C3, 'kill(worry).\nis_not(kill(work)).\n'),
    logic_translate(english, cocolog, 'He is pretty tall.', C4),
    must('an adjective\'s word as an adverb', C4, 'pretty(tall(he)).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'He is pretty tall.').

%% 90. A RECIPROCAL, A QUESTION, AN INFINITIVE ALONE (1.158.0). A reciprocal
%% is the constant each_other; the copula's gerund ing(Atom), its atom said
%% of someone; a question as a verb's object whether(Atom), or who(Atom) with
%% the question word the atom's subject; an infinitive alone the fact
%% to(Atom), back into English the infinitive alone.
fought_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The tribesmen fought each other.', C1),
    must('a reciprocal', C1, 'past(fight(the(pl(tribesman)), each_other)).\n'),
    logic_translate(english, cocolog, 'He wondered who had made the booking.', C2),
    must('a question word', C2, 'past(wonder(he, who(pluperfect(make(who, the(booking)))))).\n'),
    logic_translate(english, cocolog, 'I wonder whether he came.', C3),
    must('whether', C3, 'wonder(i, whether(past(come(he)))).\n'),
    logic_translate(english, cocolog, 'To face a problem squarely.', C4),
    must('an infinitive alone', C4, 'to(squarely(face(someone, a(problem)))).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'To face a problem squarely.').

%% 91. A QUESTION WORD AS THE OBJECT, THE PASSIVE GERUND, A MEASURE (1.159.0).
%% A question word that is its statement's object is what(Atom) or
%% who(Atom), the word the atom's object; a passive gerund is the active's
%% ing(Atom), said by someone of someone, and read back so; a noun phrase
%% of measure before an adverb is the adverb's predicate of two, as an
%% adposition's.
asked_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'I know what he saw.', C1),
    must('a question word as the object', C1, 'know(i, what(past(see(he, what)))).\n'),
    logic_translate(english, cocolog, 'He hates being left out.', C2),
    must('the passive gerund', C2, 'hate(he, ing(leave_out(someone, someone))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'He hates being left out.'),
    logic_translate(english, cocolog, 'He lives a mile away.', C3),
    must('a measure before away', C3, 'mile(a(mile)).\naway(live(he), a(mile)).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'He lives a mile away.').

%% 92. A COPULA'S QUESTION WORD, A CLAUSE AFTER IT IS ADJ, A STRANDED
%% ADPOSITION (1.160.0). A copula's question word is the constant
%% same/2 says its subject is (who(same(the(knocker), who))); a clause
%% after `it is ADJ' is the adjective's term (clear(that(...)),
%% is_not(known(who(...)))); an adposition left after a passive takes the
%% subject for its noun phrase, and the way back is the active.
known_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'I know who the knocker is.', C1),
    must('a copula\'s question word', C1, 'know(i, who(same(the(knocker), who))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'I know who the knocker is.'),
    logic_translate(english, cocolog, 'It is clear who took the key.', C2),
    must('a clause after it is ADJ', C2, 'clear(who(past(take(who, the(key))))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'It is clear who took the key.'),
    logic_translate(english, cocolog, 'The problem was dealt with.', C3),
    must('a stranded adposition', C3, 'past(with(deal(someone), the(problem))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back, the active', E3, 'Someone dealt with the problem.').

%% 93. AN EXISTENCE'S ADVERB, THE INTERJECTION, A SUBORDINATE CLAUSE
%% ALONE (1.161.0). A statement of existence with an adverb says one
%% individual's facts (dog(a(dog)). now(exist(a(dog)))). An interjection is
%% the fact intj(M) first, said again before the first sentence. A
%% subordinate clause alone is the fact Kind(something, Term), and
%% `because' links two clauses as `though' does.
now_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'There is now a dog.', C1),
    must('an existence\'s adverb', C1, 'dog(a(dog)).\nnow(exist(a(dog))).\n'),
    logic_translate(english, cocolog, 'Oh, he came.', C2),
    must('the interjection kept', C2, 'intj(oh).\npast(come(he)).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and said again', E2, 'Oh, he came.'),
    logic_translate(english, cocolog, 'Because he came.', C3),
    must('a subordinate clause alone', C3, 'because(something, past(come(he))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Because he came.'),
    logic_translate(english, cocolog, 'He left because he came.', C4),
    must('because', C4, 'because(past(leave(he)), past(come(he))).\n').

%% 94. A VERB'S FORM NO ROW HAS, A MODAL BEFORE THE PERFECT, A QUANTIFIED
%% OBJECT OF A RULE (1.162.0). A verb of the command list that no row has
%% is a verb on the way back too (`Boys pedal pedicabs.'). A modal before
%% the perfect is its own name, M_have (must_have(see(she, he))). Where a
%% rule's subject is generic or of every, a quantified object's conditions
%% join the subject's (see(A, B) :- truck(A), dog(B)).
front_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'Boys pedal pedicabs.', C1),
    logic_translate(cocolog, english, C1, E1),
    must('a verb no row has, back', E1, 'Boys pedal pedicabs.'),
    logic_translate(english, cocolog, 'She must have seen him.', C2),
    must('a modal before the perfect', C2, 'must_have(see(she, he)).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'She must have seen him.'),
    logic_translate(english, cocolog, 'A truck sees every dog.', C3),
    must('a quantified object of a rule', C3, 'see(A, B) :-\n    truck(A),\n    dog(B).\n').

%% 95. A CLAUSE OF THAT, THE SAME, A RULE SAID BACK (1.163.0). An
%% adjective's clause is its second argument, that(Atom): `She was afraid
%% that he left.' is past(afraid(she, that(past(leave(he))))); a clause as
%% a copula's predicate is same(X, that(Atom)). `Neither A nor B' says that
%% neither holds. A rule of two variables comes back as its sentence of
%% every and no (`Every boy sees no dog.').
that_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'She was afraid that he left.', C1),
    must('an adjective\'s clause', C1, 'past(afraid(she, that(past(leave(he))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'She was afraid that he left.'),
    logic_translate(english, cocolog, 'The truth is that she left.', C2),
    must('a clause as a copula\'s predicate', C2, 'same(the(truth), that(past(leave(she)))).\n'),
    logic_translate(english, cocolog, 'The dog is neither big nor black.', C3),
    must('neither ... nor', C3, 'is_not(big(the(dog))).\nis_not(black(the(dog))).\n'),
    logic_translate(english, cocolog, 'Every boy sees no dog.', C4),
    logic_translate(cocolog, english, C4, E4),
    must('a rule of two variables, back', E4, 'Every boy sees no dog.').

%% 96. HOW, WHY, ENOUGH, THAN WITH A CLAUSE (1.164.0). An exclamation's
%% atom has how round it, inside its tense (`How dull the world was.'
%% past(how(dull(the(world))))); a question of why or how after a verb is
%% the term why(Atom) or how(Atom); enough grades as very does; `than'
%% before a clause compares with the clause's subject or with the clause.
how_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'How dull the world was.', C1),
    must('an exclamation', C1, 'past(how(dull(the(world)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'How dull the world was.'),
    logic_translate(english, cocolog, 'He wondered why it happened.', C2),
    must('why after a verb', C2, 'past(wonder(he, why(past(happen(it))))).\n'),
    logic_translate(english, cocolog, 'The box is small enough to carry.', C3),
    must('enough', C3, 'enough(small(the(box), to(carry(the(box))))).\n'),
    logic_translate(english, cocolog, 'The car was faster than we expected.', C4),
    must('than and a clause', C4, 'past(faster(the(car), that(past(expect(we))))).\n').

%% 97. HERE, HOLLOWLY (1.165.0). An adverb as a copula's predicate is a
%% predicate of the subject, as an adjective is (`The book is here.'
%% here(the(book))), said back where level 2 asks typology_place_adjective/2;
%% an adverb made of an adjective modifies its atom as any adverb does
%% (`The ballroom echoed hollowly.' past(hollowly(echo(the(ballroom))))),
%% said back where level 2 asks typology_made_adverb/2.
here_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The book is here.', C1),
    must('an adverb as a predicate', C1, 'here(the(book)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The book is here.'),
    logic_translate(english, cocolog, 'The ballroom echoed hollowly.', C2),
    must('an adverb made of an adjective', C2, 'past(hollowly(echo(the(ballroom)))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'The ballroom echoed hollowly.').

%% 98. NEVER, IS NEW JERSEY (1.166.0). An adverb inside a verb's words is
%% its atom's adverb as any is, and said back inside them (`They have never
%% coexisted.' perfect(never(coexist(they)))); a name as a copula's
%% predicate is the same thing as the subject (`His home is New Jersey.'
%% same(of(home, he), new_jersey)); a superlative's predicate is named as a
%% comparative's (tallest, most_unattractive).
never_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'They have never coexisted.', C1),
    must('an adverb inside the verb\'s words', C1, 'perfect(never(coexist(they))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'They have never coexisted.'),
    logic_translate(english, cocolog, 'His home is New Jersey.', C2),
    must('a name as a copula\'s predicate', C2, 'same(of(home, he), new_jersey).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'His home is New Jersey.'),
    logic_translate(cocolog, english, 'tallest(the(boy)).\n', E3),
    must('a superlative\'s predicate', E3, 'The boy is tallest.').

%% 99. DOWN TODAY, A ZILLION (1.167.0). A word of the predicate list graded
%% by a time's adverb is that adverb's atom (`The stock market is down
%% today.' today(down(the(stock(market))))), said back with the adverb
%% after it; `a zillion' counts its individual as `a million' does.
down_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The stock market is down today.', C1),
    must('a time\'s adverb after a predicate word', C1, 'today(down(the(stock(market)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The stock market is down today.'),
    logic_translate(english, cocolog, 'A zillion people were there.', C2),
    must('a zillion', C2, 'person(a(pl(a_zillion(person)))).\na_zillion(a(pl(a_zillion(person)))).\npast(there(a(pl(a_zillion(person))))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'A zillion people were there.').

%% 100. THAN AND NOT TO (1.168.0). A comparative adverb's `than' is an
%% adposition round the clause's atom (`He came earlier than we
%% expected.' past(than(earlier(come(he)), that(past(expect(we)))))); an
%% infinitive or a gerund denied is is_not round its atom's term (`He tried
%% not to laugh.' past(try(he, to(is_not(laugh(he)))))); each said back.
than_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'He came earlier than we expected.', C1),
    must('than after a comparative adverb', C1, 'past(than(earlier(come(he)), that(past(expect(we))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'He came earlier than we expected.'),
    logic_translate(english, cocolog, 'He tried not to laugh.', C2),
    must('an infinitive denied', C2, 'past(try(he, to(is_not(laugh(he))))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'He tried not to laugh.').

%% 101. NONE OF, MEN OF THE TYPE (1.169.0). `none of' is `no' over the
%% group's members, the clause denied of each one_of the group (`None of
%% the boys left.' is_not(past(leave(A))) :- one_of(A, the(pl(boy)))); a
%% generic subject's possessor is a condition of the rule's variable
%% (`Lilies of the valley are racemose.' racemose(A) :- lily(A), of(A,
%% the(valley))); each said back.
none_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'None of the boys left.', C1),
    must('none of', C1, 'is_not(past(leave(A))) :-\n    one_of(A, the(pl(boy))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'None of the boys left.'),
    logic_translate(english, cocolog, 'Lilies of the valley are racemose.', C2),
    must('a generic possessed', C2, 'racemose(A) :-\n    lily(A),\n    of(A, the(valley)).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'Lilies of the valley are racemose.').

%% 102. FOR AN ENCYCLICAL TO BE INFALLIBLE, AN AGREEABLE ROOMMATE (1.170.0).
%% A clause of an infinitive with its own subject is to(Atom) of that
%% subject (`The pope must speak ex cathedra for an encyclical to be
%% infallible.' for(speak(...), to(infallible(a(encyclical))))); `to be' and
%% an indefinite noun phrase with adjectives in an infinitive are the
%% noun's atom and the adjectives' joined by and(...); each said back.
though_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The pope must speak ex cathedra for an encyclical to be infallible.', C1),
    must('an infinitive with its own subject', C1, 'encyclical(a(encyclical)).\nmust(for(speak(the(pope), ex(cathedra)), to(infallible(a(encyclical))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The pope must speak ex cathedra for an encyclical to be infallible.'),
    logic_translate(english, cocolog, 'She was too disorganized to be an agreeable roommate.', C2),
    must('to be a noun phrase with an adjective', C2, 'past(too(disorganized(she, to(and(roommate(she), agreeable(she)))))).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'She was too disorganized to be an agreeable roommate.').

%% 103. A TECHNICAL ONE, THE CATHOLIC CHURCH, IMPALED AND LEFT (1.172.0).
%% `One' with adjectives as a copula's noun says the adjectives alone
%% (`The argument was essentially a technical one.' technical(...)); a name
%% alone says that what it names exists (exist(the_catholic_church)); after
%% a passive, an active past of the same subject with no object is the
%% passive's second participle (`The enemies were impaled and left to
%% die.' leave(someone, the(pl(enemy)))); each said back.
ones_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The argument was essentially a technical one.', C1),
    must('one with an adjective', C1, 'past(essentially(technical(the(argument)))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The argument was essentially technical.'),
    logic_translate(english, cocolog, 'The Catholic Church.', C2),
    must('a name alone', C2, 'exist(the_catholic_church).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'The Catholic Church exists.'),
    logic_translate(english, cocolog, 'The enemies were impaled and left to die.', C3),
    must('a passive\'s second participle', C3, 'past(impale(someone, the(pl(enemy)))).\npast(to(leave(someone, the(pl(enemy))), die)).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Someone impaled the enemies. Someone left the enemies to die.').

%% 104. SOMEONE IN THE AUDIENCE, NOT A GOOD SWIMMER, LOVES HIMSELF, NOT
%% ALL (1.173.0). `Someone' with an adposition phrase is the one individual,
%% the phrase a fact of it (`Someone in the audience coughed.'
%% cough(someone), in(someone, the(audience))); a denied noun phrase with
%% adjectives is one atom named by its words (`He is not a good swimmer.'
%% is_not(good_swimmer(he))); a reflexive object is the subject's term, a
%% rule's variable too (`Every man loves himself.' love(A, A) :- man(A));
%% `not' before a subject of all or every denies the statement of them
%% all, the subject the constant all(T) (`Not all dogs barked.'
%% is_not(past(bark(all(pl(dog)))))); each said back.
someone_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'Someone in the audience coughed.', C1),
    must('someone with an adposition phrase', C1, 'past(cough(someone)).\nin(someone, the(audience)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Someone coughed. Someone is in the audience.'),
    logic_translate(english, cocolog, 'He is not a good swimmer.', C2),
    must('a denied noun phrase with an adjective', C2, 'is_not(good_swimmer(he)).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'He is not a good swimmer.'),
    logic_translate(english, cocolog, 'Every man loves himself.', C3),
    must('a reflexive of a rule\'s variable', C3, 'love(A, A) :-\n    man(A).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Every man loves himself.'),
    logic_translate(english, cocolog, 'Not all dogs barked.', C4),
    must('not before all', C4, 'is_not(past(bark(all(pl(dog))))).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'Not all dogs barked.').

%% 105. EVERYONE IN THE OFFICE, HERSELF, BUT, SUCH (1.174.0). A quantifier
%% pronoun of a person has its kind as a condition (`Everyone in the office
%% laughed.' laugh(A) :- person(A), in(A, the(office))), and the rule is
%% said back with `everyone' or `nobody'; a noun of a woman says
%% `herself' (`Every woman admires herself.'); a conjunction first is the
%% fact conj(K) (`But there is no choice.'); `such' before a mass noun is
%% the constant such(T) (`He was taken aback by such inhospitality.').
everyone_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'Everyone in the office laughed.', C1),
    must('everyone with an adposition phrase', C1, 'past(laugh(A)) :-\n    person(A),\n    in(A, the(office)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Everyone in the office laughed.'),
    logic_translate(english, cocolog, 'Every woman admires herself.', C2),
    must('herself of a woman', C2, 'admire(A, A) :-\n    woman(A).\n'),
    logic_translate(cocolog, english, C2, E2),
    must('and back', E2, 'Every woman admires herself.'),
    logic_translate(english, cocolog, 'But there is no choice.', C3),
    must('a conjunction first', C3, 'conj(but).\nis_not(exist(A)) :-\n    choice(A).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'But no choice exists.'),
    logic_translate(english, cocolog, 'He was taken aback by such inhospitality.', C4),
    must('such before a mass noun', C4, 'past(aback(take(such(inhospitality), he))).\n'),
    logic_translate(cocolog, english, C4, E4),
    must('and back', E4, 'Such inhospitality took him aback.').

%% 106. THE SMARTEST, AMONG, NO (1.175.0). The article's mark before a
%% superlative is looked through (`She is the smartest.' smartest(she));
%% a copula after an adposition phrase is that phrase's predicate of its
%% subject; `No,' first is the fact intj(no).
the_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'She is the smartest.', C1),
    must('the superlative looked through', C1, 'smartest(she).\n'),
    logic_translate(english, cocolog, 'Among her many admirable qualities are generosity and graciousness.', C2),
    must('among her qualities', C2, 'among(generosity, of(pl(many(admirable(quality))), she)).\namong(graciousness, of(pl(many(admirable(quality))), she)).\n'),
    logic_translate(english, cocolog, 'No, you are wrong.', C3),
    must('no with a comma', C3, 'intj(no).\nwrong(you).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'No, you are wrong.').


%% 107. NOTHING, SOMETHING, TOO MUCH (1.176.0). A quantifier pronoun's
%% existence in the present is its clause (`There is nothing.'
%% is_not(exist(_))); `too much' at the end of a text is one adverb.
nothing_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'There is nothing.', C1),
    must('nothing exists', C1, 'is_not(exist(_)).\n'),
    logic_translate(english, cocolog, 'There is something in the room.', C2),
    must('something in the room', C2, 'exist(something).\nin(something, the(room)).\n'),
    logic_translate(english, cocolog, 'The professors teach too much.', C3),
    must('too much', C3, 'too_much(teach(the(pl(professor)))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'The professors teach too much.').


%% 108. WHAT TO DO, A YEAR, AN HOUR (1.177.0). A question word and an
%% infinitive are the verb's object, the question word's function of the
%% infinitive's (`He knew what to do.' know(he, what(to(do(someone,
%% what))))); a time after an existence's noun phrase, and a length of
%% time, are at_time/2's.
what_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'He knew what to do.', C1),
    must('what to do', C1, 'past(know(he, what(to(do(someone, what))))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'He knew what to do.'),
    logic_translate(english, cocolog, 'There was a dog last year.', C2),
    must('a dog last year', C2, 'dog(a(dog)).\npast(at_time(exist(a(dog)), last(year))).\n'),
    logic_translate(english, cocolog, 'He waited an hour.', C3),
    must('an hour', C3, 'hour(a(hour)).\npast(at_time(wait(he), a(hour))).\n').


%% 109. GIVEN A BOOK (1.178.0). A passive that keeps an object is the
%% active's two objects, someone the subject (`He was given a book.'
%% give(someone, he, a(book))), and back as the active.
given_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'He was given a book.', C1),
    must('given a book', C1, 'book(a(book)).\npast(give(someone, he, a(book))).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'Someone gave him a book.'),
    logic_translate(english, cocolog, 'Paw prints were everywhere.', C2),
    must('everywhere', C2, 'is_print(a(pl(nn(paw, print)))).\nnn(paw, a(pl(nn(paw, print)))).\npast(everywhere(a(pl(nn(paw, print))))).\n').

%% 110. MINE, HALF, CLEARANCE TO LAND (1.179.0). A possessive pronoun
%% alone is the constant of(one, P), the possessed whose noun the text
%% leaves unsaid; `half' and `just' before a noun phrase alone stand round
%% its constant; a passive that keeps a noun and its infinitive is the
%% active's two objects, the second to(N, Atom).
mine_at_level2 :-
    typology_load(english),
    logic_translate(english, cocolog, 'The book is mine.', C1),
    must('mine', C1, 'same(the(book), of(one, i)).\n'),
    logic_translate(cocolog, english, C1, E1),
    must('and back', E1, 'The book is mine.'),
    logic_translate(english, cocolog, 'Half an hour.', C2),
    must('half an hour', C2, 'hour(half(a(hour))).\n'),
    logic_translate(english, cocolog, 'The plane was given clearance to land.', C3),
    must('clearance to land', C3, 'past(give(someone, the(plane), to(clearance, land(someone)))).\n'),
    logic_translate(cocolog, english, C3, E3),
    must('and back', E3, 'Someone gave the plane clearance to land.').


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
