%% cocolog -- library(reasoning/typology): a language as a filled template,
%% and one grammar that reads every language into the IR and writes the IR
%% into every language.
%%
%%     :- use_module(library(reasoning/typology)).
%%
%%     ?- typology_load(spanish), typology_load(persian),
%%        typology_read(spanish, 'El niño ve al perro negro.', IR),
%%        typology_write(persian, IR, P).
%%     IR = clause(see, present, pos, np(boy, sg, def, []),
%%                 np(dog, sg, def, [black])),
%%     P = 'پسر سگ سیاه را می‌بیند.'
%%
%% A LANGUAGE IS A CHOICE AMONG ALL THE ORDERS, NOT A LIST OF SENTENCES. The
%% grammar here knows ROLES and LEVELS and no word and no order of any
%% language. A level is a head and the parts around it, and its parts can
%% stand in a fixed number of orders, all of them listed:
%%
%%     clause   s the subject, v the verb, o the object     6 orders
%%     np       d the article, a the adjectives, n the noun  6 orders
%%     copula   s the subject, c the copula, p the predicate  6 orders
%%     pp       p the adposition, x its noun phrase          2 orders
%%     rel      h the head, m the marker, c the clause       6 orders
%%              (a noun phrase with a relative clause)
%%
%% A language keeps the orders it uses (typology_choices/2 lists all of
%% them; templates/template.pl, which typology_template/1 writes, is the
%% blank template: every slot and every choice), and the reader takes any order the language keeps; the writer
%% writes the first. Two levels, not one flat order of every word: an
%% adjective belongs to its noun and not to the verb, two nouns are told
%% apart by their ROLE and not by their class, and the count of choices
%% ADDS across levels (6 + 6) where one flat order would multiply them.
%%
%% THE TEMPLATE. A language file is facts, the language's name first in
%% each, one file a language in templates/ beside this file
%% (templates/english.pl, templates/persian.pl, ...; typology_load/1 reads
%% one):
%%
%%     ty_order(L, Level, Order)       an order of a level's parts the
%%                                     language uses; the first is written
%%     ty_noun(L, Meaning, Gender, Animacy, Singular, Plural)
%%                                     Gender: the language's own (m, f,
%%                                     ...), or none; Animacy: person,
%%                                     animate, inanimate, or unknown (an
%%                                     imported noun the vocabulary says
%%                                     nothing of: no mark asks for it); a
%%                                     person is animate to every row and
%%                                     role that asks animate (Spanish `a'),
%%                                     and a row may ask person (Persian
%%                                     `او')
%%     ty_noun_class(L, Class, Endings) a class of nouns and its plural:
%%                                     Endings are From-To, the longest
%%                                     From that ends the singular giving
%%                                     the plural (English regular [''-s,
%%                                     y-ies, ay-ays, ...]); the first class
%%                                     is the one the import puts a noun in
%%     ty_noun_in(L, Meaning, Gender, Animacy, Singular, Class)
%%                                     a noun of a class, its plural the
%%                                     class's (typology_load/1 makes its
%%                                     ty_noun/6 row); an irregular noun is
%%                                     a ty_noun/6 fact of its own
%%     ty_closed(L, Words)             the words of grammar the import never
%%                                     takes as a noun, a verb, an adjective
%%                                     or an adverb (English `and', `this')
%%     ty_adjective(L, Meaning, Gender, Number, Word)
%%                                     a form for a gender and a number;
%%                                     any for a form that does not change
%%     ty_adjective_before(L, Meaning) the adjective stands before the noun
%%                                     where the others stand after it
%%                                     (French `le petit chien noir')
%%     ty_verb(L, Meaning, Tense, Number, Polarity, Words)
%%                                     Tense present, past, future or
%%                                     perfect (every verb has the first
%%                                     two), Number the subject's person and
%%                                     number (sg and pl the third person;
%%                                     sg(1), sg(2), pl(1), pl(2) the first
%%                                     and second),
%%                                     Polarity pos or neg; Words a LIST, so
%%                                     `does not see', `no ve' and
%%                                     `نمی‌بیند' are all forms
%%     ty_conjugation(L, Class, Parts) a class of verbs and its forms: each
%%                                     part (present(sg), past(sg), ...,
%%                                     participle) and its rule: base, the
%%                                     endings From-To on the base, or
%%                                     another part (English regular
%%                                     past(sg)-[''-ed, e-ed, y-ied, ...])
%%     ty_class_when(L, Kind, Class, Pattern)
%%                                     the import puts an item of Kind (noun
%%                                     or verb) whose word fits Pattern, a
%%                                     list of ty_letters/3 classes and
%%                                     star(C), in Class (English verb
%%                                     double: [star(consonant), vowel,
%%                                     doubling], `stop')
%%     ty_verb_in(L, Meaning, Base, Class)
%%                                     a verb of a class (typology_load/1
%%                                     makes its ty_verb/6 and its
%%                                     ty_participle/3 rows)
%%     ty_irregular_verb(L, Meaning, Base, Class, Parts)
%%                                     an irregular verb, one fact: the
%%                                     parts its class does not make
%%                                     (English see [past(sg)-saw,
%%                                     participle-seen])
%%     ty_verb_list(L, Kind, Base)     the verbs of lexicon/Base.txt are of
%%                                     Kind (no_object: one that may take
%%                                     no object; since 1.86.0; infinitive:
%%                                     one whose object may be an infinitive,
%%                                     since 1.95.0; object_infinitive: one
%%                                     whose object may be followed by an
%%                                     infinitive whose subject it is, since
%%                                     1.96.0; object_purpose: one an
%%                                     object_infinitive Base names whose
%%                                     object's infinitive is one of purpose
%%                                     or the object's own, since 1.96.0;
%%                                     to_noun: one whose `to' with a bare
%%                                     noun that is a verb too may be an
%%                                     adposition phrase, since 1.96.0;
%%                                     complement: one whose object may be
%%                                     followed by a predicate said of it,
%%                                     since 1.100.0; ing_double: one whose
%%                                     last consonant doubles before -ing
%%                                     though it has two syllables, since
%%                                     1.102.0; two_objects: one that may
%%                                     take two objects, the one a thing
%%                                     goes to and the thing, since
%%                                     1.117.0; linking: one whose
%%                                     complement is a predicate said of
%%                                     its subject, since 1.122.0; gerund:
%%                                     one whose object may be a gerund,
%%                                     since 1.138.0; command: one a
%%                                     command may begin with though no row
%%                                     of the tables has it, read in the
%%                                     fifth chance alone, since 1.140.0;
%%                                     object_bare: one whose object's
%%                                     infinitive has no infinitive mark,
%%                                     since 1.142.0; object_bare_known: of
%%                                     those, one whose object is then a
%%                                     pronoun, a name or a definite noun
%%                                     phrase, since 1.142.0; clause: one
%%                                     whose object may be a clause, since
%%                                     1.144.0; question_only: one after
%%                                     which a question mark that is also a
%%                                     subordinator's word begins a
%%                                     question, since 1.159.0: English
%%                                     ask, `He asked if she came.';
%%                                     person_clause: one whose objects
%%                                     may be a person and a clause of
%%                                     `that' or a question, since
%%                                     1.196.0: English tell, `He told me
%%                                     that she was here.';
%%                                     linking_adjective: a linking verb
%%                                     after which an adjective's word that
%%                                     is an adverb's too is its
%%                                     complement's, since 1.162.0: English
%%                                     seem, `The movie seemed new.';
%%                                     past_first: one whose base is
%%                                     another verb's past, which no
%%                                     command reads, since 1.179.0:
%%                                     English found, `Found an answer.'),
%%                                     or Base is a list of verbs (since
%%                                     1.95.0)
%%     ty_clause_mark(L, Words)        the words before a clause that is a
%%                                     verb's object (since 1.144.0:
%%                                     English [that], `He claimed that the
%%                                     evidence was a plant.'), which
%%                                     reading may find left out
%%     ty_question_clause_mark(L, Words) the words before a yes or no
%%                                     question that is a verb's object
%%                                     (since 1.158.0: English [whether],
%%                                     since 1.159.0 [if] after a verb of
%%                                     ty_verb_list(L, question_only, Base),
%%                                     `I wonder whether he came.'), the
%%                                     first row's written
%%     ty_adjective_list(L, Kind, Base)
%%                                     the adjectives of lexicon/Base.txt,
%%                                     or of the list Base, are of Kind
%%                                     (since 1.96.0; infinitive: one an
%%                                     infinitive may follow, `able to walk';
%%                                     since 1.131.0 grading: an
%%                                     adjective's word that grades an
%%                                     adjective as an adverb too, `still
%%                                     unfinished'; since 1.145.0 last: one
%%                                     that stands right before its noun
%%                                     alone, after any other, `the very
%%                                     image', a list; since 1.150.0
%%                                     adverb: an adjective's word that is
%%                                     an adverb too where the words read
%%                                     nothing else, `They meet monthly.';
%%                                     since 1.152.0 phrase_adverb and
%%                                     phrase_adjective: an adverb or an
%%                                     adjective of several words, its
%%                                     words joined by _, read as one word
%%                                     where the words read nothing else,
%%                                     `He looked for her in vain.'; since
%%                                     1.160.0 inside: an adverb a copula
%%                                     of two words is written with
%%                                     between them, `She will never be
%%                                     late.', a list; since 1.163.0
%%                                     definite: one the definite article
%%                                     stands before as a copula's
%%                                     predicate, `is the same', and
%%                                     clause: one a clause of the clause
%%                                     mark may follow, `glad that they
%%                                     succeeded', lists; since 1.164.0
%%                                     after_grade: an adverb that grades
%%                                     the adjective before it, `big
%%                                     enough', a list; since 1.165.0
%%                                     predicate: an adverb that may be a
%%                                     copula's predicate, read as an
%%                                     adjective of its own word, `The
%%                                     book is here.', a list; since
%%                                     1.167.0 after_place: an adverb of
%%                                     time written after such a word
%%                                     when it grades it, as a word of
%%                                     the predicate list is, `The stock
%%                                     market is down today.', a list;
%%                                     since 1.169.0 comparative_denial: a
%%                                     word that grades a comparative
%%                                     alone, `no heavier than a child',
%%                                     a list; since 1.170.0
%%                                     infinitive_subject: an adposition
%%                                     whose object may be a noun phrase
%%                                     and the infinitive whose subject it
%%                                     is, `for us to leave', a list, and
%%                                     after_grade's `though' grades the
%%                                     copula's adjective after a comma
%%                                     too, `It might be unpleasant,
%%                                     though.'); since 1.202.0
%%                                     grade_adverb: an adverb of two
%%                                     words, read as one word where it
%%                                     grades the adjective after it,
%%                                     `more than likely', `far from
%%                                     clean', `anything but kind', a
%%                                     list, and rank: the
%%                                     adjectives of lexicon/Base.txt in
%%                                     their rank order, the most frequent
%%                                     first, which such a run asks of a
%%                                     word a noun's row has too, `far
%%                                     from clean' but `far from home');
%%                                     since 1.203.0 late_adposition: an
%%                                     adverb's word read as an adposition
%%                                     only where the words read nothing
%%                                     else, `The haul up the hill went
%%                                     very slowly.', a list; since
%%                                     1.226.0 number_adposition: a late
%%                                     adposition read only between two
%%                                     number's words, `Two times three
%%                                     is six.', a list)
%%     ty_noun_list(L, Kind, Base)     the nouns of lexicon/Base.txt, or of
%%                                     the list Base, are of Kind (since
%%                                     1.96.0; infinitive: one an infinitive
%%                                     may follow, `a bid to gain attention';
%%                                     since 1.130.0 singular_first: a
%%                                     noun's own word read as itself
%%                                     before it is read as another noun's
%%                                     plural, `means', `stairs'; a
%%                                     language with the row reads every
%%                                     other such word as the plural
%%                                     first; since 1.140.0 time: a noun a
%%                                     noun phrase of which is an adjunct,
%%                                     `all day', `every year'; since
%%                                     1.159.0 measure: a noun of distance
%%                                     or of time a ty_measure_adverb/2 row
%%                                     may follow, `a mile away'; since
%%                                     1.160.0 not_bare: a noun read with
%%                                     a determiner alone, its word an
%%                                     adverb's too, `the here and now';
%%                                     since 1.168.0 quantity: a noun of
%%                                     a quantity, `a handful of'; since
%%                                     1.172.0 pro_form: a word that
%%                                     stands for a noun said before it,
%%                                     an article's word too, `a new one';
%%                                     since 1.202.0 rank: the nouns of
%%                                     lexicon/Base.txt in their rank
%%                                     order, the most frequent first,
%%                                     which a grading run asks; since
%%                                     1.203.0 phrase_noun: a noun of
%%                                     several words, its words joined by
%%                                     _, read as one word where the words
%%                                     read nothing else, `It was hell on
%%                                     earth.')
%%     ty_purpose_mark(L, Words)       the words that may stand before an
%%                                     infinitive of purpose (since 1.96.0:
%%                                     English `in order'; since 1.97.0
%%                                     Spanish `para', which a language
%%                                     with no ty_purpose_bare/1 row always
%%                                     says)
%%     ty_purpose_bare(L)              an infinitive of purpose may stand
%%                                     with no ty_purpose_mark/2 words before
%%                                     it (since 1.97.0: English `He used
%%                                     pressure to stop the bleeding.')
%%     ty_adverb_inside(L)             reading, an adverb may stand inside a
%%                                     verb's words or before them, the
%%                                     clause's first adjunct (since 1.99.0:
%%                                     English `The area is well
%%                                     populated.', `The detective
%%                                     carefully lifted the prints.')
%%     ty_infinitive_after(L, Meaning, Words)
%%                                     the words between a verb and its
%%                                     infinitive object (since 1.97.0:
%%                                     Spanish `empezar a', French `essayer
%%                                     de'); none where no row says
%%     ty_phrasal(L, Meaning, Verb, Particle, Object)
%%                                     Meaning is Verb's words and Particle
%%                                     after them, before the object (since
%%                                     1.94.0: English throw_out, `threw out
%%                                     the ball'); Object says what it
%%                                     takes: object, none or any
%%     ty_tense_form(L, Tense, Number, Polarity, Pattern)
%%                                     a verb in Tense with no row of its
%%                                     own is Pattern: words, and form(T, N)
%%                                     (the verb's own positive form) or
%%                                     participle: English future [will,
%%                                     form(present, pl)], perfect [has,
%%                                     participle], Spanish [ha, participle];
%%                                     since 1.82.0 the imperative's rows
%%                                     are the language's commands (English
%%                                     [form(present, pl)], [do, not,
%%                                     form(present, pl)]), and since 1.95.0
%%                                     the infinitive's, read as a verb's
%%                                     object (English [to, form(present,
%%                                     pl)]), and since 1.98.0 the
%%                                     passive's, Tense pass(T) of a tense
%%                                     T, its subject the verb's patient
%%                                     (English pass(past) [was,
%%                                     participle]), and since 1.102.0 the
%%                                     progressive's, Tense prog(T), ing
%%                                     the verb's form in -ing (English
%%                                     prog(past) [was, ing]), and since
%%                                     1.103.0 the progressive passive's,
%%                                     Tense pass(prog(T)) (English
%%                                     pass(prog(present)) [is, being,
%%                                     participle]), and since 1.108.0 a
%%                                     modal's, Tense modal(M) of a modal M
%%                                     of the tense values (English
%%                                     modal(can) [can, form(present, pl)],
%%                                     pass(modal(can)) [can, be,
%%                                     participle]); a row after another of
%%                                     the same tense is read and never
%%                                     written (English [can, not, ...]
%%                                     after [cannot, ...], `couldn't');
%%                                     since 1.220.0 the item made(T, N)
%%                                     is the form ty_form_rule/7 makes
%%                                     (Spanish imperative neg [no,
%%                                     made(subjunctive, sg(2))])
%%     ty_form_rule(L, Tense, Number, Base, From, To, Test)
%%                                     a verb's form Tense/Number that a
%%                                     pattern's item made(Tense, Number)
%%                                     names (since 1.220.0): its form Base,
%%                                     form(T, N), with To where From ends
%%                                     it, where Test holds -- none, or
%%                                     form(T2, N2)-E: the verb's form
%%                                     T2/N2 is the stem (Base less From)
%%                                     and E; the rows in their order, the
%%                                     first that fits and holds (Spanish
%%                                     subjunctive sg(2), form(present,
%%                                     sg(1)): co ques where the present sg
%%                                     is the stem and ca, `busco' `busques';
%%                                     o as, `abro' `abras'; voy vayas)
%%     ty_definite_like(L, Def, As)    the language writes the definiteness
%%                                     Def as As, and never reads Def
%%                                     (since 1.64.0: Persian writes mass
%%                                     as def, which has no article either)
%%     ty_tense_like(L, Level, Tense, As)
%%                                     the language has no form of Tense
%%                                     at Level (clause, copula or any):
%%                                     its writer writes Tense as the
%%                                     tense As, its reader never reads
%%                                     Tense (English imperfect past:
%%                                     Spanish `veía' is `saw')
%%     ty_participle(L, Meaning, Word) a verb's participle (`seen', `visto')
%%     ty_participle_like(L, Tense, Number)
%%                                     a verb with no participle row has
%%                                     that form as its participle (English
%%                                     past, sg: `walked')
%%     ty_participle_ending(L, Gender, Number, From, To)
%%                                     a participle that agrees takes this
%%                                     ending (Italian f, sg, o, a: `vista')
%%     ty_participle_agrees(L, clitic) a participle agrees with an object
%%                                     clitic of the third person before it
%%                                     (`l'ha vista', `il l'a vue')
%%     ty_verb_class(L, Meaning, Class) a verb of a class whose tenses have
%%                                     patterns of their own (Italian go
%%                                     essere, French go `être')
%%     ty_class_tense_form(L, Class, Tense, Number, Polarity, Pattern)
%%                                     such a pattern, its item
%%                                     participle(subject) a participle that
%%                                     agrees with the subject (`è andata',
%%                                     `sont allées'), and since 1.106.0
%%                                     agree(Word) a word that agrees as a
%%                                     participle does (Italian agree(stato):
%%                                     `è stata vista')
%%     ty_article(L, Definiteness, Gender, Number, Word)
%%                                     def or indef, or which (the article
%%                                     of a question: `which dog'); a
%%                                     combination with no
%%                                     row has NO article (an English plural
%%                                     indefinite: `dogs')
%%     ty_mark(L, Role, Place, Word, Conditions)
%%                                     a word before or after a role's
%%                                     phrase, written when the phrase has
%%                                     every feature of one of the
%%                                     Conditions (a list of lists of def,
%%                                     indef, sg, pl, animate, inanimate):
%%                                     Persian `را' after a definite object,
%%                                     Spanish `a' before an animate one
%%     ty_contraction(L, Words, Word)  two words written as one (`a el' is
%%                                     `al'), and read back as two
%%     ty_short_form(L, Words, Word)   a word read as Words and never
%%                                     written (since 1.110.0: English
%%                                     `he's' is [he, is],
%%                                     `I'm' [i, am]); the words are
%%                                     written
%%     ty_read_as(L, Words, As)        words read as the words As, which
%%                                     are written (since 1.195.0: English
%%                                     `has got' is [has], `hasn't got'
%%                                     `doesn't have')
%%     ty_negation(L, Tense, Number, Words, Form)
%%                                     a negative the template does not list
%%                                     is Words before a positive form: the
%%                                     same one (Form `same': `no ve') or
%%                                     another (`form(T, N)': English `does
%%                                     not' before the present plural, `see');
%%                                     Tense and Number may be any
%%     ty_phrase_negation(L, Words)    a phrase alone is denied by Words
%%                                     before it (since 1.150.0: English
%%                                     [not]; `Not a blessed dime.' is
%%                                     phrase(not(np(dime, sg, indef,
%%                                     [blessed]))))
%%     ty_letters(L, Class, Letters)   a class of letters a pattern names
%%                                     (vowel, consonant)
%%     ty_before(L, Word, Patterns, Form, Join)
%%                                     Word is written Form before a word
%%                                     that begins with a pattern, the
%%                                     longest pattern winning: English `an'
%%                                     before a vowel and `a' before `uni',
%%                                     Italian `lo', `gli', `uno', and `l''
%%                                     and `un'' written joined to the noun
%%                                     (Join `joined', else `space'),
%%                                     Spanish `el' before `agua'. A pattern
%%                                     is a list of letters, classes and
%%                                     `end' (the word ends there)
%%     ty_linked(L, Class, NextClass, From, To)
%%                                     a word of Class right before a word of
%%                                     NextClass in its phrase ends in To in
%%                                     place of From, the longest From
%%                                     winning: the written Persian ezafe
%%                                     (`گربه' before an adjective is
%%                                     `گربه‌ی'); NextClass r is a relative
%%                                     clause after the phrase, and the
%%                                     phrase's last word takes the form
%%                                     (Persian `سگی که'); a word no row
%%                                     fits is unchanged
%%     ty_ending(L, Feature, From, To) a form a rule makes: a word ending in
%%                                     From takes To in its place, the
%%                                     longest From that fits winning
%%                                     (English plural: `y' to `ies', `ay' to
%%                                     `ays', `' to `s'); the import uses it
%%                                     where the vocabulary states no form
%%     ty_copula(L, Kind, Tense, Number, Polarity, Words)
%%                                     the copula for a predicate of Kind
%%                                     (adj, np, pp, or any: Spanish `es'
%%                                     and `está'); Words [] drops it;
%%                                     Number a person's key, as ty_verb/6's
%%     ty_existential(L, Words)        a noun phrase's existence is Words,
%%                                     the copula that agrees with it and
%%                                     the noun phrase (since 1.111.0:
%%                                     English [there]; `There were
%%                                     millions of flies.' is exist(past,
%%                                     pos, of(np(fly, pl, indef, []),
%%                                     np(million, pl, indef, []))))
%%     ty_noun_adposition(L, Place)    a noun phrase's adposition phrase
%%                                     stands after it (Place after; since
%%                                     1.83.0): `a dip in prices'
%%     ty_noun_modifier(L, Place)      a noun before a noun, n(M) in the
%%                                     IR's adjectives (since 1.87.0): its
%%                                     word before the noun (before:
%%                                     `leather jackets'), joined to the
%%                                     noun's (compound: `Lederjacken'), or
%%                                     after the noun and its adjectives
%%                                     with Words before it (after(Words):
%%                                     `chaquetas negras de cuero')
%%     ty_infinitive_mark(L, Words)    the words that begin an infinitive
%%                                     (since 1.87.0: `to'; a language with
%%                                     no row has none, its infinitive a
%%                                     ty_verb/6 row of the tense infinitive,
%%                                     Spanish `ver', or a ty_tense_form/5
%%                                     row, German [zu, form(present,
%%                                     pl)], since 1.97.0): no noun before
%%                                     a noun begins a phrase with no
%%                                     article after them (`to raise money'
%%                                     is no money of raising)
%%     ty_adjective_complement(L, Place)
%%                                     an adjective's adposition phrase,
%%                                     ap(A, pp(Prep, NP)) in the IR's
%%                                     adjectives (since 1.88.0): after the
%%                                     adjective (after: `unsuitable for
%%                                     children') or before it (before:
%%                                     `im Haus groß')
%%     ty_adjective_adverb(L, Place)   an adverb that grades an adjective,
%%                                     adv(M, A) in the IR's adjectives
%%                                     (since 1.90.0): before the adjective
%%                                     (before: `perfectly natural') or
%%                                     after it (after)
%%     ty_comparative(L, Adverb, Short, Endings)
%%                                     the adverb (ty_adverb/3's meaning)
%%                                     that grades an adjective as its
%%                                     comparative, adv(Adverb, A) (since
%%                                     1.120.0: English more); an adjective
%%                                     Short says (Syllables-Endings pairs,
%%                                     any or the base's last letters:
%%                                     English [1-any, 2-[y, le, ow]]) is
%%                                     then one word, its base's last
%%                                     letters replaced by the first of
%%                                     Endings that fits (English [y-ier,
%%                                     e-er, double-er, ''-er]; double: a
%%                                     last consonant doubled after one
%%                                     vowel, `bigger'); a second row is
%%                                     the superlative (since 1.166.0:
%%                                     English most, [y-iest, e-est,
%%                                     double-est, ''-est]: `deepest')
%%     ty_irregular_comparative(L, Adjective, Word)
%%                                     an adjective's comparative of a
%%                                     word of its own (English good:
%%                                     better)
%%     ty_equative(L, Words, Prep)     the words before an adjective whose
%%                                     adposition phrase of Prep says what
%%                                     it is equal to, ap(adv(Prep, A),
%%                                     pp(Prep, NP)) (since 1.145.0:
%%                                     English `as hard as stone')
%%     ty_reciprocal(L, Words)         the words of a reciprocal pronoun,
%%                                     which no text reads yet: a text
%%                                     that holds them is none (since
%%                                     1.147.0: English `each other')
%%     ty_adjective_phrase_noun(L, Place)
%%                                     where a noun phrase's adjective with
%%                                     an adposition phrase stands, the last
%%                                     item of its adjectives (since
%%                                     1.91.0): after the noun (after: `a
%%                                     calyx adnate to the ovary'), or where
%%                                     the adjectives stand, the last of
%%                                     them (with: `un cáliz adnato al
%%                                     ovario', `ein am Fruchtknoten
%%                                     angewachsener Kelch')
%%     ty_adposition(L, Meaning, Words)
%%                                     a preposition or a postposition, by
%%                                     the pp level's order
%%     ty_adverb(L, Meaning, Word)     an adverb, an adjunct of the clause
%%     ty_measure_adverb(L, Meanings)  the adverbs a noun phrase of measure
%%                                     may stand before (since 1.159.0:
%%                                     English away, later, ago, `The
%%                                     explosion was heard a mile away.')
%%     ty_interjection(L, Meaning, Word)
%%                                     an interjection, its word first in
%%                                     a text with a comma after it (since
%%                                     1.160.0: English oh, `Oh, that
%%                                     happened eons ago.' intj(oh, IR))
%%     ty_adjunct(L, Place)            where a clause's adjuncts stand:
%%                                     start, end, before(v), after(s)
%%     ty_question(L, Kind, Level, Rule)
%%                                     how a question of Kind (yes_no, or
%%                                     wh: with a question word) changes a
%%                                     Level's order (clause, copula): Rule
%%                                     unchanged, particle(Word, start|end)
%%                                     (Word a word or a list: French
%%                                     `est-ce que'),
%%                                     front(all) (the verb before the
%%                                     subject: `¿Ve el niño al perro?') or
%%                                     front(first) (its first word only:
%%                                     `Is the dog not big?') or
%%                                     invert(pronoun) (a pronoun of the
%%                                     subject after the verb, joined to it,
%%                                     the subject in its place: French `Le
%%                                     garçon voit-il le chien?'; a pronoun
%%                                     subject itself: `Voit-il le
%%                                     chien?'); the first row is written,
%%                                     every row read
%%     ty_inversion(L, Join, VowelJoin)
%%                                     a subject pronoun right after the
%%                                     verb is written joined to it by Join,
%%                                     by VowelJoin between two vowels
%%                                     (French `voit-il', `pense-t-il')
%%     ty_question_form(L, Tense, Number, Words, Form)
%%                                     a verb a question's rule moves is, if
%%                                     positive, Words before its form Form
%%                                     (English `does' before the base:
%%                                     `Does the boy see the dog?')
%%     ty_wh(L, Place)                 a question word stands at the front,
%%                                     in place (in_place: Persian), or
%%                                     right after the subject (after(s):
%%                                     Italian `La ragazza chi vide?'), or
%%                                     every one at the front (all_front:
%%                                     Bulgarian `Кой какво вижда?')
%%     ty_wh_word(L, Meaning, Words)   who, what, where, when
%%     ty_wh_tonic(L, Meaning, Words)  a question word's form where it does
%%                                     not open the clause: after an
%%                                     adposition, and in place (French
%%                                     `quoi', where `que' opens it)
%%     ty_question_mark(L, Open, Close)
%%                                     the marks of a question (Spanish `¿'
%%                                     and `?'); with no row, `' and `?'
%%     ty_sense(L, Word, Sense, Back, Ahead)
%%                                     Word has Sense where the words before
%%                                     it fit the pattern Back and the words
%%                                     after it fit Ahead (below: a word
%%                                     with several meanings)
%%     ty_relative(L, Role, Words, Conditions)
%%                                     a relative clause's marker where the
%%                                     gap is Role (s, o, or any), written
%%                                     when the head has every feature of
%%                                     one of the Conditions (as a mark's);
%%                                     the first that fits is written, and
%%                                     Words [] is no marker (English `the
%%                                     dog the boy sees')
%%     ty_gap(L, Place, Rule)          how a relative clause's gap is
%%                                     written at Place o (an object: gap,
%%                                     the default, or resumptive) or pp (in
%%                                     an adposition phrase: stays, moves or
%%                                     resumptive) or poss (a possessor:
%%                                     moves, resumptive, or stays: French
%%                                     `dont'); the first row written,
%%                                     every row read (below: the gap)
%%     ty_relative_pronoun(L, Words, Conditions)
%%                                     the pronoun after a moved adposition
%%                                     in the marker (Spanish `en la que',
%%                                     Italian `in cui'), as a marker's
%%                                     Conditions
%%     ty_resumptive(L, Words, Conditions)
%%                                     the pronoun where a resumptive gap
%%                                     stands (Persian `آن', `او')
%%     ty_relative_after(L, Part, Rank) the relative clause of a subject (s),
%%                                     an object (o) or a copula's predicate
%%                                     (p) stands after the verb, at the
%%                                     clause's end (Persian); Rank first:
%%                                     written, and in place read too;
%%                                     second: in place written, this read
%%     ty_relative_bare(L, Definiteness)
%%                                     a head of this definiteness takes no
%%                                     article before its relative clause
%%                                     (Persian `حیوانی که', not `یک حیوانی
%%                                     که')
%%     ty_possessive(L, Order, Words, Article)
%%                                     a possessor's construction: its order
%%                                     of h p g, its word (p: Spanish `de',
%%                                     English `of', none), and whether the
%%                                     possessed keeps its article (keep) or
%%                                     loses it to the possessor (drop:
%%                                     English `the boy's dog'); the first
%%                                     row written, every row read
%%     ty_possessive_pronoun(L, Words, Possessor, Possessed)
%%                                     a possessive pronoun's words before
%%                                     the bare possessed, where the pronoun
%%                                     fits a Possessor condition and the
%%                                     possessed a Possessed one (`his',
%%                                     `sus', `la sua')
%%     ty_possessive_alone(L, Words, Possessor)
%%                                     a possessive pronoun's words that
%%                                     stand for a possessed noun phrase,
%%                                     where the pronoun fits a Possessor
%%                                     condition (`mine', `hers': of(pron,
%%                                     np(one, N, def, [])), since 1.179.0)
%%     ty_possessive_clitic(L)         the pronoun is a clitic on the
%%                                     possessed (Persian `سگش')
%%     ty_pronoun(L, Role, Words, Conditions)
%%                                     a personal pronoun's words in Role s
%%                                     (a subject), o (an object) or j
%%                                     (after an adposition), or r (since
%%                                     1.126.0: a reflexive one, where an
%%                                     object or an adposition's object
%%                                     stands, refl(Pronoun)), where the
%%                                     pronoun fits one of the Conditions,
%%                                     each its person, number and kind
%%                                     (`he' [[3, sg, m]]; the kind one, since
%%                                     1.127.0, a reflexive of any subject:
%%                                     `oneself' [[3, sg, one]]); a role with
%%                                     no row takes o's (j) or s's rows
%%     ty_polite(L, Number, Key)       the agreement key a polite `you' of
%%                                     Number takes (Spanish sg, sg: `usted
%%                                     ve'; French sg, pl(2): `vous voyez')
%%     ty_pro_drop(L, Persons)         a subject pronoun may be no word (the
%%                                     verb's form tells it): written so of
%%                                     the Persons listed, read so of every
%%                                     person (Spanish `Veo al perro.')
%%     ty_subject_unsaid(L, 3)         a clause of the third person may say
%%                                     no subject (since 1.86.0): its
%%                                     subject pron(3, sg, zero), someone
%%                                     the text does not name (`Took the
%%                                     joke well.')
%%     ty_clitic(L, o)                 an object pronoun is a clitic in the
%%                                     verb's words, after the negation's
%%                                     (Spanish `no lo ve')
%%     ty_clitic_after(L, Join, Swaps) a positive command's clitic stands
%%                                     after its verb, in one word (since
%%                                     1.220.0): Join joined (Italian
%%                                     `Vedilo'), stress (joined, and the
%%                                     verb's stressed vowel written with
%%                                     its mark where the word's stress
%%                                     then needs one: Spanish `Míralo')
%%                                     or hyphen (French `Regarde-le');
%%                                     Swaps the clitic's words From-To
%%                                     there (French [me-moi, te-toi])
%%     ty_verb_person(L, Tense, Key, Base, From, To)
%%                                     a verb or copula of the person and
%%                                     number Key no row gives is Base's,
%%                                     its last word's ending From made To
%%                                     (English: every key but sg is pl's;
%%                                     Persian ند made م: `می‌بینم')
%%     ty_capital(L, Word, Written)    a word always written with its
%%                                     capital (English `I')
%%     ty_subordinator(L, Kind, Words) the words that begin a subordinate
%%                                     clause of Kind if, when, because or
%%                                     as (since 1.65.0: `if', `si',
%%                                     `wenn', `parce que'; as since
%%                                     1.114.0, English `as'), and since
%%                                     1.137.0 though, since, until,
%%                                     while, unless, before or after
%%                                     (English `though', `although')
%%     ty_predeterminer(L, Kind, Words)
%%                                     the words before a definite noun
%%                                     phrase of Kind all (since 1.118.0:
%%                                     English `all the wildlife'), or
%%                                     before an indefinite one of Kind
%%                                     such (since 1.125.0: `such a
%%                                     baby', `such problems'), or before
%%                                     any of Kind only (since 1.131.0:
%%                                     `only a crumb'), even or more_than
%%                                     (since 1.148.0: `even atheists',
%%                                     `more than an echo') or less_than
%%                                     (since 1.193.0: `less than a
%%                                     mile'), or before a
%%                                     subject of all or every of Kind
%%                                     not (since 1.173.0: `not all
%%                                     organisms', `not everyone')
%%     ty_partitive(L, Quantity, Words, Number)
%%                                     the words of a part of a definite
%%                                     noun phrase or a pronoun, before the
%%                                     adposition of's words, part(Quantity,
%%                                     NP) (since 1.145.0: English `one of
%%                                     the boys', `much of the land', `each
%%                                     of them'), of Number sg, pl or any
%%                                     (the noun phrase's)
%%     ty_floating(L, Kind)            a predeterminer of Kind may stand
%%                                     after its subject or after the
%%                                     copula's words (since 1.145.0:
%%                                     English `The reviews were all
%%                                     positive.', read as `All the
%%                                     reviews were positive.')
%%     ty_adjective_group(L, Definiteness)
%%                                     an article of Definiteness and an
%%                                     adjective alone stand for the people
%%                                     or things the adjective describes,
%%                                     plural, as a subject (since 1.127.0:
%%                                     English `The poor knew themselves.'),
%%                                     group(A)
%%     ty_hyphen_word(L, Part)         a hyphenated word no table has takes
%%                                     its class from its Part, last (since
%%                                     1.129.0: English `well-wired' an
%%                                     adjective, `fortune-teller' a noun of
%%                                     a person), rows made for it as a text
%%                                     or an IR first has it
%%     ty_subordinate_first(L)         a subordinate clause may stand before
%%                                     its main clause, a comma after it
%%                                     (`If it sleeps, the dog is small.');
%%                                     written after it
%%     ty_subordinate_comma(L)         a comma before a subordinate clause
%%                                     after its main clause too (German
%%                                     `, wenn'); read with or without one
%%     ty_quantifier_pronoun(L, Quantifier, Kind, Words)
%%                                     a word of a quantifier and a kind
%%                                     where a noun phrase stands (since
%%                                     1.63.0): Quantifier some, every,
%%                                     no, any, this, that, those (since
%%                                     1.146.0) or much (since 1.160.0),
%%                                     Kind thing
%%                                     or person (`someone', `nothing',
%%                                     `todo el mundo', `this' alone), one
%%                                     word or several; singular, so a
%%                                     language gives its singular form
%%                                     (Italian `ognuno', not `tutti')
%%     ty_name(L, Meaning, Written, Gender, Animacy)
%%                                     a name: its meaning, the English
%%                                     name (Italian `Socrate' is
%%                                     `Socrates'), as written, its words
%%                                     joined by one space (`New York'),
%%                                     its gender m, f or none (not known)
%%                                     and its animacy person, animate or
%%                                     inanimate; a word written with a
%%                                     capital that no table has is a name
%%                                     with no row, its meaning as written
%%                                     (the rows are templates/<name>-
%%                                     names.pl's, from lexicon/ and
%%                                     corpus/raw/)
%%     ty_pronoun_gender(L, System)    a third person's pronoun of the text
%%                                     takes the noun's gender (grammatical:
%%                                     Spanish `la' for `la casa') or the
%%                                     meaning's kind (natural, the default:
%%                                     English `it')
%%     ty_relative_possessive(L, Words, Conditions)
%%                                     the pronoun of a moved possessor gap
%%                                     (`whose', `cuyo', `il cui'), its
%%                                     Conditions the possessed's features,
%%                                     or head(Features) the head's (German
%%                                     `dessen' after a masculine or a neuter
%%                                     head, `deren' after a feminine or a
%%                                     plural one)
%%     ty_complement(L, Verb, Words)   the object of Verb is an adposition
%%                                     phrase with the adposition Words, in
%%                                     the pp level's order and with no role
%%                                     marks (English `think about', Spanish
%%                                     `pensar en'); the IR keeps the plain
%%                                     object
%%     ty_complement_wh(L, Rule)       whether a complement's adposition
%%                                     moves to the front with its question
%%                                     word (`¿En qué piensa el niño?') or
%%                                     stays (`What does the boy think
%%                                     about?'); moves where no row says
%%     ty_negation_place(L, Words, Place)
%%                                     a negative verb clause has Words as a
%%                                     part of its order at Place (start,
%%                                     end, before(X), after(X), X one of s,
%%                                     v, o), the verb positive: German
%%                                     `nicht' at the end, French `ne' and
%%                                     `pas' around the verb; with no row the
%%                                     negation is the verb's form
%%     ty_answer(L, Kind, Words)       the words of an answer: yes, no, and
%%                                     contradict (a positive answer to a
%%                                     negative question: Persian `چرا')
%%     ty_answer_system(L, System)     polarity (the default: yes for a
%%                                     positive answer) or agreement (yes
%%                                     where the answer agrees with the
%%                                     question, as Japanese)
%%     ty_answer_mark(L, Mark)         the comma after an answer's word
%%                                     before its clause (`,' with no row)
%%     ty_answer_echo(L, Rule, Word)   the answer that repeats its clause
%%                                     short: Rule aux (the subject and the
%%                                     auxiliary: `Yes, he does.') or verb
%%                                     (the clause with no object: Persian
%%                                     `بله، می‌بینم.'), Word keep or drop
%%                                     the yes or no word before it
%%     ty_case(L, Role, Case)          the case of a role's noun phrase (s,
%%                                     o, p a copula's predicate, g a
%%                                     possessor): German s nom, o acc;
%%                                     a language with these rows has cases
%%     ty_case_after(L, Words, Case)   the case of the noun phrase after the
%%                                     adposition Words (German [mit] dat,
%%                                     [an] acc)
%%     ty_article_case(L, Definiteness, Gender, Number, Case, Word)
%%                                     an article of a case (German `den':
%%                                     def, m, sg, acc); each is a
%%                                     ty_article/5 row too
%%     ty_noun_case(L, Meaning, Case, Number, Word)
%%                                     a noun's form in a case where it is
%%                                     not the nominative's (`Hunden', dat,
%%                                     pl)
%%     ty_declension(L, Definiteness, Declension)
%%                                     the declension of the adjectives
%%                                     after an article of Definiteness
%%                                     (none: no article)
%%     ty_adjective_ending(L, Declension, Case, Gender, Number, Ending)
%%                                     an adjective before a noun is its
%%                                     row's word and Ending (German
%%                                     `kleinen': weak, acc, m, sg, en)
%%     ty_wh_case(L, Meaning, Case, Words)
%%                                     a question word of a case (German
%%                                     who acc [wen])
%%     ty_comma(L, Mark)               the language's comma (Persian `،'),
%%                                     `,' where it names none
%%     ty_adjunct_front(L, Kind)       a statement read with an adjunct first:
%%                                     v2, the verb before the subject
%%                                     (German `Heute schläft der Hund.'),
%%                                     or first (since 1.105.0), the order
%%                                     otherwise the template's (English
%%                                     `In England they call a fender a
%%                                     wing.')
%%     ty_object_front(L, v2)          a statement read with its object first
%%                                     and the verb before the subject, where
%%                                     the first word cannot begin a subject
%%                                     (German `Den Hund sieht der Junge.')
%%     ty_adposition_topic(L, Meaning, Topic, Words)
%%                                     the adposition's words before a noun
%%                                     of the topic (French `en mars')
%%     ty_bare_topic(L, Topic)         a noun of the topic takes no definite
%%                                     article (the months: `in March')
%%     ty_and(L, Words)                the words that join the last item of
%%                                     a list: a predicate's adjectives, noun
%%                                     phrases, clauses (`and', `y', `und',
%%                                     `و')
%%     ty_conjunction(L, Kind, Words)  the words of another conjunction,
%%                                     Kind or or but (`or', `o', `but',
%%                                     `aber'), or since 1.145.0 rather, of
%%                                     two adjectives (`rather than'), or
%%                                     since 1.163.0 nor and either, of two
%%                                     adjectives or adverbs
%%     ty_correlative(L, Kind, Words)  the words before the first item of a
%%                                     conjunction of two (since 1.163.0:
%%                                     `neither' before nor's, `either'
%%                                     before either's `or')
%%     ty_serial_comma(L)              a comma may stand before the last
%%                                     item's conjunction of a list of three
%%                                     or more (`red, blue, and yellow'):
%%                                     read, not written
%%     ty_exclamation(L, Words)        the words before an exclamation's
%%                                     adjectives or adverb (since 1.164.0:
%%                                     `how', `How dull the world is.')
%%     ty_adverb_ending(L, Pairs)      an adverb made of an adjective
%%                                     (since 1.165.0): the adjective's
%%                                     last letters and the adverb's, the
%%                                     first pair that fits (English
%%                                     [y-ily, ic-ically, le-ly, ''-ly]:
%%                                     `hollowly', `jocularly'), read
%%                                     where no row has the word
%%     ty_conjunct_marks(L)            each item of a coordinated role takes
%%                                     the role's marks (Spanish `al niño y
%%                                     a la niña'); else the whole takes them
%%     ty_clause_comma(L, Kind)        a comma before the conjunction Kind
%%                                     that joins two clauses (German `,
%%                                     aber'); read with or without one
%%     ty_negative_article_roles(L, Roles)
%%                                     the roles (s, o, p) whose indefinite
%%                                     phrase takes the negative article
%%                                     in a negative clause (German
%%                                     [s, o, p]; [o, p] where no row says)
%%     ty_negative_article_keeps(L)    the clause keeps its own negation
%%                                     beside the negative article (French
%%                                     `ne ... pas de')
%%     ty_negative_article(L, Gender, Number, Case, Word)
%%                                     the article that says a negation
%%                                     (German `kein'): a negative clause's
%%                                     indefinite object, or a negative
%%                                     copula's indefinite predicate, takes
%%                                     it and the clause no other negation
%%     ty_split_place(L, end)          the last part of a verb of two (an
%%                                     auxiliary and a participle or an
%%                                     infinitive) stands at the clause's
%%                                     end (German `Der Junge hat den Hund
%%                                     nicht gesehen.')
%%     ty_verb_last(L, rel)            a relative clause's (and since 1.65.0
%%                                     a subordinate clause's) verb stands
%%                                     after
%%                                     its other parts (German `der Hund,
%%                                     den der Junge sieht')
%%     ty_copula_negation(L, Words, Place)
%%                                     ty_negation_place/3 for a copula
%%                                     clause, X one of s, c, p (German
%%                                     [nicht] before(p))
%%     ty_relative_comma(L)            a comma before a relative clause's
%%                                     marker and after the clause where
%%                                     the sentence goes on (German)
%%     ty_capital_nouns(L)             the nouns keep their capital, so a
%%                                     sentence's first word is read as
%%                                     written too (German `Hunde schlafen.')
%%
%% THE WORD TABLES. templates/<name>-words.pl holds the rows
%% typology_import/1 writes from corpus/vocabulary/<name>.txt (and, for
%% English, from every vocabulary's English meanings); typology_load/1 reads
%% it after the hand template, whose rows come first and win. Edit the hand
%% template, never the words file, and import again.
%%
%% THE IR is the meaning with English words in it, the same for every
%% language:
%%
%%     clause(Predicate, Tense, Polarity, Subject, Object)  Object none
%%                                     for a clause with no object; Tense
%%                                     imperative a command (since 1.82.0),
%%                                     its Subject pron(2, _, _) and said by
%%                                     no words (`Construct a proof.')
%%     clause(Predicate, Tense, Polarity, Subject, Object, Adjuncts)
%%                                     Adjuncts a list of pp(Meaning, NP)
%%                                     and adv(Meaning)
%%     copula(Tense, Polarity, Subject, Predicate)  Predicate adj(As),
%%                                     an np/4 or a pp/2; Tense imperative
%%                                     a command of the copula (since
%%                                     1.189.0: `Be quiet.'), its Subject
%%                                     pron(2, _, _) said by no words
%%     question(Clause)                a question: Clause a clause or a
%%                                     copula clause, with no wh(M) (yes or
%%                                     no) or one, where a subject, an
%%                                     object, the one adjunct or a copula's
%%                                     predicate stands (wh(who), wh(what),
%%                                     wh(where), wh(when)), or a
%%                                     noun phrase of `which'; of several, the
%%                                     subject's moves, then the object's
%%     answer(Polarity, Asked)         the answer to a yes or no question of
%%                                     the polarity Asked (pos, neg)
%%     answer(Polarity, Asked, Clause) with its clause, of that polarity
%%     answer(Polarity, Asked, echo(Clause))
%%                                     the answer that repeats its clause
%%                                     short: Clause with no object (none)
%%                                     and no adjuncts, its verb unbound
%%                                     where the words say none
%%     np(Noun, Number, Definiteness, Adjectives)
%%                                     Definiteness def, indef or which, or
%%                                     since 1.63.0 a determiner: every,
%%                                     each, all, some, no, any, this, that
%%                                     (`these' is this's plural); a
%%                                     determiner always has its words, and
%%                                     only def and indef may have none;
%%                                     since 1.64.0 mass, a singular noun
%%                                     with no article (`likes music',
%%                                     `Helium is monatomic.'), read after
%%                                     the others: no table says which
%%                                     nouns are mass nouns
%%     rel(NP, Clause)                 a noun phrase with a relative clause,
%%                                     where a noun phrase stands: Clause a
%%                                     clause or a copula clause with `gap'
%%                                     where the head stands in it (its
%%                                     subject or object, or the noun
%%                                     phrase of an adposition phrase:
%%                                     pp(in, gap))
%%     of(Possessor, NP)               a noun phrase of a possessor, where a
%%                                     noun phrase stands (`the boy's dog'):
%%                                     NP an np/4, Possessor an np/4, an
%%                                     of/2, a rel/2, a pronoun pron/3, or
%%                                     in a relative clause `gap' (`whose
%%                                     dog')
%%     pron(Person, Number, Kind)      a personal pronoun where a noun
%%                                     phrase stands: Person 1, 2, 3 or
%%                                     polite (the polite `you'), Number
%%                                     sg, pl, Kind m, f, n (a thing); a
%%                                     reading leaves unbound what its words
%%                                     do not tell (`you' is pron(2, _, _));
%%                                     Kind ref(Meaning) in a text's IR, the
%%                                     noun the pronoun stands for
%%     sub(Kind, Main, Clause)         a statement and a subordinate clause
%%                                     of Kind if, when or because (since
%%                                     1.65.0): `Something is mortal if it
%%                                     is human.' is sub(if, copula(...,
%%                                     qp(some, thing), adj([mortal])),
%%                                     copula(..., pron(3, sg, n),
%%                                     adj([human])))
%%     qp(Quantifier, Kind)            a quantifier pronoun where a noun
%%                                     phrase stands (since 1.63.0):
%%                                     qp(some, person) `someone',
%%                                     qp(no, thing) `nothing', qp(this,
%%                                     thing) `this' alone; of the third
%%                                     person and singular
%%     name(Meaning)                   a name where a noun phrase stands
%%                                     (since 1.62.0): Meaning its row's,
%%                                     the English name, or the name as
%%                                     written where no row has it, its
%%                                     words joined by one space
%%                                     (name('Socrates'), name('John
%%                                     Smith')); a pronoun of the text that
%%                                     stands for it is pron(3, sg,
%%                                     ref(name(Meaning)))
%%     np_pp(NP, pp(Prep, X))          a noun phrase and the adposition
%%                                     phrase after it (since 1.83.0), where
%%                                     a noun phrase stands: `a dip in
%%                                     prices' is np_pp(np(dip, sg, indef,
%%                                     []), pp(in, np(price, pl, indef,
%%                                     []))); NP an np/4 or an of/2, X any
%%                                     noun phrase, one with a phrase too
%%     phrase(NP)                      a noun phrase alone, a sentence that
%%                                     says no clause (since 1.81.0): `A
%%                                     heavy coat.' is phrase(np(coat, sg,
%%                                     indef, [heavy])); NP anything a noun
%%                                     phrase is where no role's marks
%%                                     stand (ty_np_phrase//3); since
%%                                     1.104.0 an adposition phrase alone
%%                                     is phrase(pp(Prep, NP)) (`In direct
%%                                     sunlight.')
%%     lead(Kind, IR)                  a sentence that begins with a
%%                                     conjunction's word (since 1.174.0):
%%                                     Kind and (ty_and/2's word), or but or
%%                                     or (ty_conjunction/3's), the
%%                                     sentence after it IR (`But there is
%%                                     no choice.' is lead(but, exist(...)))
%%
%% WHAT IS PUBLIC:
%%
%%     typology_load(+Name)            load templates/Name.pl, then
%%                                     templates/Name-words.pl if it exists,
%%                                     and templates/topics.pl (with
%%                                     topics-words.pl) and
%%                                     templates/roles.pl once; since
%%                                     1.180.0 as this machine's own
%%                                     clauses (a store keeps none of
%%                                     them), the rows live mode saved
%%                                     for Name (reason_live_row/2)
%%                                     added
%%     typology_import(+Name)          write templates/Name-words.pl;
%%                                     topics writes topics-words.pl
%%     typology_import(+Name, +File)   or File, and report the counts
%%     typology_languages(-Names)      the languages loaded
%%     typology_choices(+Level, -Orders)  every order of a level's parts
%%     typology_template(+Name)        a blank template on the output:
%%                                     every order, and the shape of each
%%                                     row
%%     typology_check(+Name, -Missing) what the template lacks: a level
%%                                     with no order, an order that is no
%%                                     order of its parts, a verb form or
%%                                     an adjective form the grammar may
%%                                     need, a row with a value no slot
%%                                     takes. [] is a complete template
%%     typology_read(+Name, +Text, -IR)   a sentence into the IR: the IR
%%                                     live mode saved for it
%%                                     (reason_live_ir/3; since 1.186.0
%%                                     first, since 1.180.0 where the
%%                                     grammar read none), else each
%%                                     reading on backtracking (one a
%%                                     reader of meaning refused for the
%%                                     text passed by, reason_live_
%%                                     refused/4; since 1.190.0); where the
%%                                     grammar reads none, in live mode
%%                                     the model's, asked once
%%                                     (library(reasoning/live))
%%     typology_read(+Name, +Text, -IR, +Topics)
%%                                     and Topics the context's topics
%%                                     (the sentences before)
%%     typology_write(+Name, +IR, -Text)  the IR into a sentence
%%     typology_write(+Name, +IR, -Text, +Topics)
%%     typology_translate(+From, +To, +Text, -Text2)
%%     typology_topics(+IR, -Topics)   the topics of an IR's meanings
%%     typology_read_text(+Name, +Texts, -IRs)
%%                                     sentences in order, each read with
%%                                     the topics of the sentences before it
%%                                     and each pronoun of the third person
%%                                     given the noun before it that it
%%                                     stands for, pron(3, N, ref(Meaning))
%%     typology_translate_text(+From, +To, +Texts, -Texts2)
%%     typology_repair(+Name, +Text, -IR, -Faults, -Fixed)
%%                                     a sentence the template does not
%%                                     allow, read with the fewest faults
%%                                     (an order, an agreement, a mark, a
%%                                     form, a question's order or marks),
%%                                     and written as the template has it;
%%                                     Faults [] for one it allows
%%     typology_answer(+Name, +Question, +Polarity, -Text)
%%                                     the short answer to a yes or no
%%                                     question, its word chosen by the
%%                                     question's polarity
%%     typology_answer(+Name, +Question, +Polarity, +Form, -Text)
%%                                     the answer in Form word, clause or
%%                                     echo (`Yes, he does.': the subject
%%                                     as the one who answers says it, a
%%                                     noun its pronoun by templates/
%%                                     roles.pl's ty_kind/2)
%%     typology_meaning(+Name, ?Class, +Meaning)
%%                                     the language has a word of Class
%%                                     (noun, adjective, verb, name,
%%                                     person, animate, adposition,
%%                                     adverb) of that meaning
%%     typology_plural(+Name, ?Meaning, ?Plural)
%%                                     a noun's plural word
%%
%% A WORD WITH SEVERAL MEANINGS IN ONE PLACE of the grammar -- Spanish `a',
%% the object's mark and `to', both after a verb and before a noun phrase;
%% `hoja', a leaf, a sheet and a blade -- takes the meaning two things
%% give, the first that decides:
%%
%%   1. THE WORDS AROUND IT, a lookback and a lookahead: the first
%%      ty_sense/5 row of the word whose Back fits the words before it
%%      (read backwards, the nearest first) and whose Ahead fits the words
%%      after it gives the meaning. A pattern is a list of items: a word;
%%      class(C), a word of class C (noun, adjective, verb, article, mark,
%%      adposition, adverb, copula); class(noun, F), a noun of gender or
%%      animacy F; class(name, F), a name's token of gender or animacy F
%%      (a name with no row is a person's); opt(Item), the item or no
%%      word; a variable, any word.
%%      [] fits anything.
%%   2. THE TOPICS OF THE CONTEXT: ty_topic(Meaning, Topic) in
%%      templates/topics.pl, one table for every language (a meaning is
%%      the IR's), and a meaning is its own topic too. The vocabularies'
%%      class lines give more (templates/topics-words.pl, written by
%%      typology_import(topics)): `"sábado" is a time.' makes saturday
%%      about time, a month about the month and the time, a street's
%%      word about the street and a place. The context's
%%      topics are those given (the sentences before) and those of the
%%      sentence's words that have one meaning. Of a word's meanings in
%%      the class the grammar takes there, the ones whose topics the
%%      context has the most of are kept; where the context has none of
%%      any, every meaning is kept.
%%      In live mode a model gives a meaning the tables give no topic its
%%      topics, once (reason_live_topics/2; ty_live_topics/3 below).
%%
%% OF SEVERAL READINGS OF A QUESTION THE READER KEEPS THE LEAST COSTLY of
%% the same meanings: a question's cost is the pairs of the statement's
%% parts its order puts the other way round, so the noun after an SVO verb
%% is its object (`Chi vede il ragazzo?' is who sees the boy); a tie keeps
%% every one. And a role is what its verb takes (templates/roles.pl:
%% `Cosa vede il ragazzo?' is what the boy sees, as a thing does not see).
%%
%% A Sense is noun(M), adjective(M), verb(M), adverb(M), adposition(M),
%% mark(Role) or copula(Kind). The writer writes the first way whose
%% words, read in their context, give the IR back: `blade' in a sentence
%% about a book is `cuchilla', not `hoja' (the book makes it a sheet).
%%
%% THE GRAMMAR IS ONE DCG THAT RUNS BOTH WAYS. Each slot offers what may
%% stand there, and a check at the end of its level keeps what the
%% template allows -- agreement of the adjectives and the article with the
%% noun, the article a combination has or lacks, the marks a role's
%% phrase needs -- so the same clauses read (the words given) and write
%% (the IR given), and no order is written into them.
%%
%% TYPOLOGY-PLAN.md says what comes next. NOT YET (each is a slot to add,
%% not a change to the grammar): persons other than the third, more
%% tenses, a relative clause moved after its verb (Persian `حیوانی است که
%% می‌خوابد'); a language written without spaces.

:- module(typology, [ typology_load/1, typology_languages/1, typology_choices/2,
                      typology_template/1, typology_check/2, typology_read/3,
                      typology_read/4, typology_write/3, typology_write/4,
                      typology_translate/4, typology_topics/2,
                      typology_read_text/3, typology_translate_text/4, typology_repair/5,
                      typology_answer/4, typology_answer/5,
                      typology_import/1, typology_import/2,
                      typology_references/2, typology_reason_ir/2,
                      typology_coverage/4, typology_meaning/3, typology_plural/3,
                      typology_command_verb/2, typology_ing_noun/2, typology_wn_noun/2,
                      typology_noun_add/3, typology_noun_del/3, typology_name_add/2, typology_name_del/2,
                      typology_noun_bare_add/2, typology_noun_bare_del/2,
                      typology_noun_same_add/2, typology_noun_same_del/2,
                      typology_adjective_add/2, typology_adjective_del/2,
                      typology_phrasal_chance/2, typology_part_adjective/2, typology_chance_adverb/2, typology_phrase_word/3, typology_made_adverb/2, typology_place_adjective/2 ]).

:- use_module(library(reasoning/reason), [ reason_base/2 ]).

:- dynamic ty_order/3, ty_noun/6, ty_noun_class/3, ty_noun_in/6, ty_closed/2,
           ty_conjugation/3, ty_class_when/4, ty_verb_in/4, ty_irregular_verb/5,
           ty_adjective/5, ty_verb/6, ty_article/5,
           ty_mark/5, ty_contraction/3, ty_short_form/3, ty_read_as/3, ty_negation/5, ty_ending/4,
           ty_letters/3, ty_before/5, ty_linked/5, ty_copula/6, ty_adposition/3,
           ty_adverb/3, ty_adjunct/2, ty_noun_adposition/2, ty_sense/5, ty_topic/2, ty_question/4,
           ty_question_form/5, ty_wh/2, ty_wh_word/3, ty_question_mark/3,
           ty_role_animacy/3, ty_relative/4, ty_complement/3, ty_complement_wh/2, ty_negation_place/3,
           ty_answer/3, ty_answer_system/2, ty_answer_mark/2, ty_gap/3,
           ty_relative_pronoun/3, ty_resumptive/3, ty_relative_after/3,
           ty_relative_bare/2, ty_possessive/4, ty_relative_possessive/3,
           ty_possessive_pronoun/4, ty_possessive_alone/3, ty_possessive_clitic/1, ty_pronoun/4,
           ty_pro_drop/2, ty_subject_unsaid/2, ty_verb_list/3, ty_clause_mark/2, ty_question_clause_mark/2, ty_adjective_list/3, ty_noun_list/3, ty_purpose_mark/2, ty_purpose_bare/1, ty_adverb_inside/1, ty_infinitive_after/3, ty_phrasal/5, ty_noun_modifier/2, ty_infinitive_mark/2, ty_adjective_complement/2, ty_adjective_adverb/2, ty_adjective_phrase_noun/2, ty_clitic/2, ty_clitic_after/3, ty_verb_person/6, ty_capital/3, ty_name/5, ty_quantifier_pronoun/4, ty_subordinator/3, ty_predeterminer/3, ty_floating/2, ty_partitive/4, ty_adjective_group/2, ty_hyphen_word/2, ty_comparative/4, ty_irregular_comparative/3, ty_equative/3, ty_reciprocal/2, ty_measure_adverb/2, ty_interjection/3, ty_subordinate_first/1, ty_subordinate_comma/1, ty_phrase_negation/2,
           ty_answer_echo/3, ty_kind/2, ty_adjective_before/2, ty_pronoun_gender/2,
           ty_inversion/3, ty_wh_tonic/3,
           ty_tense_form/5, ty_form_rule/7, ty_participle/3, ty_participle_like/3, ty_existential/2,
           ty_participle_ending/5, ty_participle_agrees/2,
           ty_verb_class/3, ty_class_tense_form/6, ty_polite/3,
           ty_case/3, ty_case_after/3, ty_article_case/6, ty_noun_case/5,
           ty_declension/3, ty_adjective_ending/6, ty_wh_case/4,
           ty_verb_last/2, ty_split_place/2, ty_copula_negation/3,
           ty_relative_comma/1, ty_negative_article/5, ty_negative_article_roles/2,
           ty_negative_article_keeps/1, ty_and/2, ty_conjunction/3, ty_correlative/3, ty_serial_comma/1, ty_exclamation/2, ty_adverb_ending/2,
           ty_conjunct_marks/1, ty_clause_comma/2, ty_comma/2, ty_bare_topic/2, ty_adposition_topic/4, ty_adjunct_front/2, ty_object_front/2, ty_capital_nouns/1,
           ty_reference/4, ty_meaning_sense/2, ty_tense_like/4, ty_definite_like/3.
:- discontiguous ty_order/3, ty_noun/6, ty_noun_class/3, ty_noun_in/6, ty_closed/2,
                 ty_conjugation/3, ty_class_when/4, ty_verb_in/4, ty_irregular_verb/5,
                 ty_adjective/5, ty_verb/6,
                 ty_article/5, ty_mark/5, ty_contraction/3, ty_short_form/3, ty_read_as/3, ty_negation/5,
                 ty_ending/4, ty_letters/3, ty_before/5, ty_linked/5, ty_copula/6,
                 ty_adposition/3, ty_adverb/3, ty_adjunct/2, ty_noun_adposition/2, ty_sense/5,
                 ty_question/4, ty_question_form/5, ty_wh/2, ty_wh_word/3,
                 ty_question_mark/3, ty_relative/4, ty_complement/3,
                 ty_complement_wh/2, ty_negation_place/3, ty_answer/3,
                 ty_answer_system/2, ty_answer_mark/2, ty_gap/3,
                 ty_relative_pronoun/3, ty_resumptive/3, ty_relative_after/3,
                 ty_relative_bare/2, ty_possessive/4, ty_relative_possessive/3,
                 ty_possessive_pronoun/4, ty_possessive_alone/3, ty_possessive_clitic/1, ty_pronoun/4,
                 ty_pro_drop/2, ty_subject_unsaid/2, ty_verb_list/3, ty_clause_mark/2, ty_question_clause_mark/2, ty_adjective_list/3, ty_noun_list/3, ty_purpose_mark/2, ty_purpose_bare/1, ty_adverb_inside/1, ty_infinitive_after/3, ty_phrasal/5, ty_noun_modifier/2, ty_infinitive_mark/2, ty_adjective_complement/2, ty_adjective_adverb/2, ty_adjective_phrase_noun/2, ty_clitic/2, ty_clitic_after/3, ty_verb_person/6, ty_capital/3, ty_name/5, ty_quantifier_pronoun/4, ty_subordinator/3, ty_predeterminer/3, ty_floating/2, ty_partitive/4, ty_adjective_group/2, ty_hyphen_word/2, ty_comparative/4, ty_irregular_comparative/3, ty_equative/3, ty_reciprocal/2, ty_measure_adverb/2, ty_interjection/3, ty_subordinate_first/1, ty_subordinate_comma/1, ty_phrase_negation/2,
                 ty_answer_echo/3, ty_adjective_before/2, ty_pronoun_gender/2,
                 ty_inversion/3, ty_wh_tonic/3,
                 ty_tense_form/5, ty_form_rule/7, ty_participle/3, ty_participle_like/3,
                 ty_participle_ending/5, ty_participle_agrees/2,
                 ty_verb_class/3, ty_class_tense_form/6, ty_polite/3,
                 ty_case/3, ty_case_after/3, ty_article_case/6, ty_noun_case/5,
                 ty_declension/3, ty_adjective_ending/6, ty_wh_case/4,
                 ty_verb_last/2, ty_split_place/2, ty_copula_negation/3,
                 ty_relative_comma/1, ty_negative_article/5, ty_negative_article_roles/2,
                 ty_negative_article_keeps/1, ty_and/2, ty_conjunction/3, ty_correlative/3, ty_serial_comma/1, ty_exclamation/2, ty_adverb_ending/2,
           ty_conjunct_marks/1, ty_clause_comma/2, ty_comma/2, ty_bare_topic/2, ty_adposition_topic/4, ty_adjunct_front/2, ty_object_front/2, ty_capital_nouns/1,
                 ty_tense_like/4, ty_definite_like/3.

%% The next token, read and left (unbound writing).
ty_peek(W, S, S) :- ( nonvar(S), S = [W0|_] -> W = W0 ; true ).
%% The next token and the words from it (since 1.105.0, for a clause that
%% may begin with its adjunct: ty_clause_adjuncts/5).
ty_peek_at(W, S, S, S) :- ( nonvar(S), S = [W0|_] -> W = W0 ; true ).

%% ---- the levels and the values a slot takes -----------------------------------

ty_level(clause, [s, v, o]).
ty_level(np, [d, a, n]).
ty_level(copula, [s, c, p]).
ty_level(pp, [p, x]).
ty_level(rel, [h, m, c]).
ty_level(poss, [h, p, g]).

%% Since 1.108.0 the modals, each modal(M), M its English word (a tense of
%% English's alone yet: `can see', `ought to see').
%% Since 1.162.0 a modal before the perfect, modal_perfect(M), and the
%% conditional's, conditional_perfect (English's alone yet: `should have
%% seen', `would have seen').
ty_values(tense, [present, past, future, perfect, imperfect, conditional, pluperfect, imperative, infinitive, modal(can), modal(could), modal(may), modal(might), modal(must), modal(ought), modal(shall), modal(should), modal_perfect(could), modal_perfect(may), modal_perfect(might), modal_perfect(must), modal_perfect(should), conditional_perfect]).
%% The tenses every verb and every copula has; a template gives the others
%% where it has them, or writes one as another (ty_tense_like/4);
%% typology_check/2 asks the whole of a tense where a verb or the copula
%% has one form of it.
ty_values(core_tense, [present, past]).
ty_values(number, [sg, pl]).
ty_values(agreement, [sg, pl, sg(1), sg(2), pl(1), pl(2)]).
ty_values(pronoun_role, [s, o, j, r]).
ty_values(person, [1, 2, 3]).
ty_values(polarity, [pos, neg]).
%% Since 1.107.0 a number and a quantifier of English are determiners too
%% (`seven members' np(member, pl, seven, []), `most people').
ty_values(definiteness, [def, indef, which, how_many, how_much, every, each, all, some, no, any, this, that, mass,
                         one, two, three, four, five, six, seven, eight, nine, ten, eleven, twelve,
                         twenty, thirty, forty, fifty, hundred, thousand,
                         many, much, few, most, both, a_few, too_many, too_much, so_many, so_much, another,
                         more, less, fewer]).
%% A quantifier pronoun's quantifier and kind (since 1.63.0).
%% `those' since 1.146.0, before a relative clause alone (`those who'), and
%% since 1.179.0 `these' and `those' alone, things and plural (`These are
%% good.').
ty_values(quantifier, [some, every, no, any, this, that, those, much, these, each, more, less, whatever]).
ty_values(quantifier_kind, [thing, person]).
%% A subordinate clause's kind (since 1.65.0).
ty_values(subordinator, [if, when, because, as, though, since, until, while, unless, before, after, so_that, so, as_if, as_soon_as, as_long_as, now_that, till, where]).
ty_values(predeterminer, [all, such, only, even, more_than, less_than, not, half]).
ty_values(animacy, [person, animate, inanimate, unknown]).
ty_values(place, [before, after]).
ty_values(role, [s, o]).
ty_values(adjunct_place, [start, end, before(v), after(s)]).
ty_values(predicate, [adj, np, pp]).
ty_values(question_kind, [yes_no, wh]).
ty_values(hyphen_part, [last]).
ty_values(question_level, [clause, copula]).
ty_values(wh_place, [front, in_place, after(s), all_front]).
ty_values(wh, [who, what, where, when]).
ty_values(relative_role, [s, o, any]).
ty_values(complement_wh, [moves, stays]).
ty_values(gap_place, [o, pp, poss]).
ty_values(gap, [gap, stays, moves, resumptive]).
ty_values(relative_after, [s, o, p]).
ty_values(answer, [yes, no, contradict]).
ty_values(answer_system, [polarity, agreement]).
ty_values(negation_place, [start, end, before(s), after(s), before(v), after(v),
                          before(o), after(o)]).

%% ---- loading --------------------------------------------------------------------

%% THE TABLES ARE THIS MACHINE'S (since 1.180.0). A knowledge base keeps
%% what a program learns, not the template: under `cocolog --embed' a
%% consult wrote every row of the template files into the store, 42 MB at
%% each load, and a second process's load read the stored rows and added
%% its own (ty_noun_in/6 twice). The files are read as modules, which the
%% store does not keep, and every row the load makes is made with the
%% store muted (with_local_clauses/1). A file is read once a process; a
%% second load makes the derived rows again from the rows it has.
%% THE SAVED ROWS ARE READ BEFORE THE STORE IS MUTED: a stored predicate
%% first read with the store muted comes in as this machine's clauses, and
%% the next write of the predicate writes those of the process alone -- the
%% rows earlier processes saved were lost (cocolog 3.78.21).
typology_load(Name) :-
    must_be(atom, Name),
    findall(Row, reason_live_row(Name, Row), Rows),
    with_local_clauses(ty_load_local(Name, Rows)).

ty_load_local(Name, Rows) :-
    ty_unexpand(Name),
    use_module(library(reasoning/templates/Name)),
    forall(( member(Kind, ['-words', '-nouns', '-verbs', '-adjectives', '-adverbs', '-names']), atom_concat(Name, Kind, Base), ty_file(Base, File) ),
           use_module(File)),
    ty_live_rows_add(Rows),
    ty_expand(Name),
    (   \+ ty_topic(_, _), ty_file(topics, Topics)
    ->  use_module(Topics),
        (   ty_file('topics-words', TopicWords) -> use_module(TopicWords) ; true )
    ;   true
    ),
    (   \+ ty_role_animacy(_, _, _), ty_file(roles, Roles)
    ->  use_module(Roles)
    ;   true
    ),
    (   \+ ty_reference(_, _, _, _), ty_file(references, Refs)
    ->  use_module(Refs)
    ;   true
    ),
    ty_vfirst_make(Name),
    ty_feats_make(Name),
    ty_marked_make(Name).

%% THE ROWS LIVE MODE SAVED (since 1.180.0; library(reasoning/live)'s
%% reason_live_typology/2): each reason_live_row(Name, Row) a fact of the
%% template's own kinds, added to this machine's tables where it is not
%% there yet, before the load makes the rows the classes make and the
%% derived tables. The facts are the store's, the rows the machine's.
ty_live_rows_add(Rows) :-
    forall(member(Row, Rows), ( call(Row) -> true ; assertz(Row) )).

%% templates/Base.pl, found on the library path.
ty_file(Base, File) :-
    atomic_list_concat(['templates/', Base, '.pl'], Rel),
    catch(absolute_file_name(library(reasoning/Rel), File, [access(read)]), _, fail).

%% THE CLASSES MAKE THE FORMS. typology_load/1 makes the ty_noun/6 row of
%% each ty_noun_in/6 row, its plural the class's (ty_expand/1), and before
%% it reads the files again it takes back the rows it made, by the rows
%% that made them (ty_unexpand/1). A noun its class makes no plural of is
%% typology_check/2's noun_form(Meaning).
ty_expand(L) :-
    forall(( ty_noun_in(L, M, G, A, Sg, C), ty_noun_class(L, C, Es), ty_class_form(Es, Sg, Pl) ),
           assertz(ty_noun(L, M, G, A, Sg, Pl))),
    forall(ty_class_verb(L, M, B, C, Over), ty_expand_verb(L, M, B, C, Over)).

%% The rows the classes made go while a call on their predicate stays open
%% (forall/2's own walk of the rows, since 1.59.0): taken one key at a time
%% by retractall/1, 20 010 nouns took 10 s on cocolog 3.73.2 and 53 s on
%% 3.78.14, and the verbs 4.6 s and 48 s; this way each kind takes 0.1 s.
%% A noun two class rows make (a row live mode added beside the table's)
%% is taken once a row made, not once a class row (since 1.180.0).
ty_unexpand(L) :-
    (   once(ty_noun_in(L, _, _, _, _, _))
    ->  forall(( ty_noun(L, M, G, A, Sg, P), once(ty_noun_in(L, M, G, A, Sg, _)) ),
               retract(ty_noun(L, M, G, A, Sg, P)))
    ;   true
    ),
    (   once(ty_class_verb(L, _, _, _, _))
    ->  forall(( ty_verb(L, M1, T, N, pos, Ws), once(ty_class_verb(L, M1, _, _, _)) ),
               retract(ty_verb(L, M1, T, N, pos, Ws))),
        forall(( ty_participle(L, M2, P2), once(ty_class_verb(L, M2, _, _, _)) ),
               retract(ty_participle(L, M2, P2)))
    ;   true
    ).


%% A verb's forms (ty_expand/1): each part of its class, the form its rule
%% makes from the base, or the irregular verb's own form of the part; a
%% present or a past part is a ty_verb/6 row, the participle a
%% ty_participle/3 row. A part's rule that names another part is followed
%% at most five deep.
ty_expand_verb(L, M, B, C, Over) :-
    (   ty_conjugation(L, C, Parts)
    ->  forall(( member(Part-_, Parts), ty_verb_part(Part, Parts, Over, B, F, 0) ),
               ty_verb_row(L, M, Part, F))
    ;   true
    ).

ty_verb_part(Part, Parts, Over, B, F, D) :-
    D < 6,
    (   memberchk(Part-F0, Over)
    ->  F = F0
    ;   memberchk(Part-Rule, Parts),
        (   Rule == base -> F = B
        ;   is_list(Rule) -> ty_class_form(Rule, B, F)
        ;   D1 is D + 1, ty_verb_part(Rule, Parts, Over, B, F, D1)
        )
    ).

ty_verb_row(L, M, participle, F) :- !, assertz(ty_participle(L, M, F)).
ty_verb_row(L, M, Part, F) :-
    Part =.. [T, N],
    assertz(ty_verb(L, M, T, N, pos, [F])).

%% An irregular verb, and a verb of a class: the irregular verbs' rows
%% first, so a form two verbs share is read as the irregular verb's first
%% (`found': find before found, `saw': see before saw).
ty_class_verb(L, M, B, C, Over) :- ty_irregular_verb(L, M, B, C, Over).
ty_class_verb(L, M, B, C, []) :- ty_verb_in(L, M, B, C).

%% A class's form of Word: the longest From of its endings that ends Word,
%% its To in From's place.
ty_class_form(Endings, Word, Form) :-
    findall(Len-(From-To), ( member(From-To, Endings), atom_concat(_, From, Word),
                             atom_length(From, Len) ), Fits),
    Fits \== [],
    keysort(Fits, Sorted),
    last(Sorted, _-(From-To)),
    atom_concat(Stem, From, Word),
    atom_concat(Stem, To, Form).

typology_languages(Names) :-
    (   setof(L, O^ty_order(L, clause, O), Names) -> true ; Names = [] ).

%% ---- the choices and the blank template -------------------------------------------

typology_choices(Level, Orders) :-
    ty_level(Level, Parts),
    findall(O, permutation(Parts, O), Orders).

%% THE BLANK TEMPLATE (typology_template/1): every slot, in groups
%% (ty_template_group/2), each with its description from this file's
%% header (THE TEMPLATE, read at the call: one text, in one place) and
%% then its rows. A slot of a closed set of choices (ty_template_choice/4)
%% is every choice as a row of code, which a language keeps or deletes; any
%% other slot is its shape in a comment, with an example, the first row of
%% the slot in the hand templates of english, spanish, italian, french,
%% german and persian. templates/template.pl is the template of `xx',
%% written by typology_import(template).
typology_template(Name) :-
    must_be(atom, Name),
    ty_template_docs(Docs),
    findall(R, ( member(L, [english, spanish, italian, french, german, persian]),
                 catch(ty_hand_rows(L, Rs), _, Rs = []),
                 member(R, Rs) ), Hand),
    ty_template_head(Name),
    forall(ty_template_group(Title, Slots),
           ( format("~n%% ==== ~w ====~n", [Title]),
             forall(member(Slot, Slots), ty_template_slot(Name, Docs, Hand, Slot)) )).

ty_template_head(Name) :-
    format("%% The blank template of the language `~w': every slot of~n", [Name]),
    format("%% library(reasoning/typology), and every choice. typology_template/1~n", []),
    format("%% writes it from typology.pl; templates/template.pl is the one of `xx',~n", []),
    format("%% written by typology_import(template). Do not edit that file: change~n", []),
    format("%% typology.pl and import again.~n%%~n", []),
    format("%% TO MAKE A LANGUAGE: copy it to templates/<name>.pl, with the name for~n", []),
    format("%% each `xx' (or ask typology_template(<name>) for the same text in the~n", []),
    format("%% name). Then, slot by slot:~n%%~n", []),
    format("%%   - a row of code is a choice: keep it where the language uses it,~n", []),
    format("%%     delete it where the language does not;~n", []),
    format("%%   - a row in a comment is a shape: write a row of it for each word or~n", []),
    format("%%     form the language has, as the example after it (another~n", []),
    format("%%     language's row) shows. A slot the language does not need gets~n", []),
    format("%%     no row.~n%%~n", []),
    format("%% typology_import(<name>) writes the word tables from~n", []),
    format("%% corpus/vocabulary/<name>.txt, typology_load(<name>) reads the~n", []),
    format("%% template, and typology_check(<name>, Missing) names what is still~n", []),
    format("%% missing.~n", []).

ty_template_slot(Name, Docs, Hand, Slot) :-
    nl,
    ( memberchk(Slot-Lines, Docs) -> forall(member(Line, Lines), format("~w~n", [Line])) ; true ),
    (   ty_template_choice(Slot, Name, Note, Rows)
    ->  format("%%   (~w)~n", [Note]),
        forall(member(R, Rows), ty_template_row(R))
    ;   atom_length(Slot, SL), ty_row_shape(Shape),
        sub_atom(Shape, 0, SL, _, Slot), sub_atom(Shape, SL, 2, _, '(L'),
        Start is SL + 2, sub_atom(Shape, Start, _, 0, Tail)
    ->  format("%% ~w(~q~w~n", [Slot, Name, Tail]),
        (   ty_template_example(Slot, Hand, Ex)
        ->  with_output_to(string(ExS), write_term(Ex, [quoted(true), spacing(next_argument)])),
            format("%%   e.g. ~s.~n", [ExS])
        ;   true
        )
    ;   true
    ).

ty_template_row(row(T)) :- write_term(T, [quoted(true), spacing(next_argument)]), format(".~n", []).
ty_template_row(text(Fmt, Args)) :- format("%% ", []), format(Fmt, Args), nl.

ty_template_example(Slot, Hand, Ex) :-
    member(Ex0, Hand), compound(Ex0), functor(Ex0, Slot, _), !,
    ty_template_short(Ex0, Ex).

%% An example's list of more than eight is its first eight and `...'.
ty_template_short(T, S) :-
    (   is_list(T)
    ->  (   length(T, N), N > 8
        ->  length(F, 8), append(F, _, T), maplist(ty_template_short, F, F1), append(F1, ['...'], S)
        ;   maplist(ty_template_short, T, S)
        )
    ;   compound(T), T \= [_|_]
    ->  T =.. [Fn|As], maplist(ty_template_short, As, As1), S =.. [Fn|As1]
    ;   S = T
    ).

%% The description of each slot in this file's header: an entry starts at
%% a line `%%     ty_...' and goes on over the lines indented more, as
%% Name-Lines.
ty_template_docs(Docs) :-
    ty_dir(Dir),
    atom_concat(Dir, '/typology.pl', File),
    read_file_to_codes(File, Codes),
    atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    append(_, ['%% THE TEMPLATE. A language file is facts, the language\'s name first in'|Rest], Lines), !,
    ty_tdoc_entries(Rest, Docs).

ty_tdoc_entries([], []).
ty_tdoc_entries([L|Ls], Docs) :-
    (   sub_atom(L, 0, _, _, '%%     ty_')
    ->  sub_atom(L, 7, _, _, After), sub_atom(After, BP, _, _, '('), !,
        sub_atom(After, 0, BP, _, Name),
        ty_tdoc_more(Ls, More, Ls1),
        Docs = [Name-[L|More]|Docs1],
        ty_tdoc_entries(Ls1, Docs1)
    ;   L == '%% THE WORD TABLES. templates/<name>-words.pl holds the rows'
    ->  Docs = []
    ;   ty_tdoc_entries(Ls, Docs)
    ).

ty_tdoc_more([L|Ls], [L|More], Rest) :-
    sub_atom(L, 0, _, _, '%%      '), !,
    ty_tdoc_more(Ls, More, Rest).
ty_tdoc_more(Ls, [], Ls).

%% The groups of the blank template, every slot once (test/typology.pl's
%% section blank_template holds them to the header's slots).
ty_template_group('the orders of the levels', [ty_order]).
ty_template_group('words', [ty_noun_class, ty_class_when, ty_noun_in, ty_noun, ty_adjective, ty_adjective_before, ty_article, ty_adposition,
                            ty_adverb, ty_capital, ty_capital_nouns, ty_name, ty_quantifier_pronoun, ty_predeterminer, ty_floating, ty_partitive, ty_adjective_group, ty_hyphen_word, ty_comparative, ty_irregular_comparative, ty_equative, ty_reciprocal, ty_measure_adverb, ty_interjection, ty_definite_like, ty_subordinator, ty_subordinate_first, ty_subordinate_comma, ty_and, ty_conjunction, ty_correlative, ty_serial_comma, ty_exclamation, ty_adverb_ending,
                            ty_conjunct_marks, ty_clause_comma, ty_comma, ty_sense, ty_closed]).
ty_template_group('verbs and tenses', [ty_conjugation, ty_verb_in, ty_irregular_verb, ty_verb, ty_verb_list, ty_clause_mark, ty_question_clause_mark, ty_adjective_list, ty_noun_list, ty_purpose_mark, ty_purpose_bare, ty_adverb_inside, ty_infinitive_after, ty_phrasal, ty_tense_form, ty_form_rule, ty_tense_like, ty_participle,
                                       ty_participle_like, ty_participle_ending, ty_participle_agrees,
                                       ty_verb_class, ty_class_tense_form, ty_verb_person, ty_copula, ty_existential,
                                       ty_split_place, ty_verb_last]).
ty_template_group('the negation', [ty_negation, ty_negation_place, ty_copula_negation, ty_phrase_negation,
                                   ty_negative_article, ty_negative_article_roles,
                                   ty_negative_article_keeps]).
ty_template_group('forms chosen by sound, and contractions', [ty_ending, ty_letters, ty_before,
                                                               ty_linked, ty_contraction, ty_short_form, ty_read_as]).
ty_template_group('roles, marks and cases', [ty_mark, ty_case, ty_case_after, ty_article_case,
                                             ty_noun_case, ty_declension, ty_adjective_ending]).
ty_template_group('adjuncts and complements', [ty_adjunct, ty_noun_adposition, ty_noun_modifier, ty_infinitive_mark, ty_adjective_complement, ty_adjective_adverb, ty_adjective_phrase_noun, ty_adjunct_front, ty_object_front,
                                               ty_bare_topic, ty_adposition_topic, ty_complement]).
ty_template_group('questions and answers', [ty_question, ty_inversion, ty_question_form,
                                            ty_question_mark, ty_wh, ty_wh_word, ty_wh_tonic, ty_wh_case,
                                            ty_complement_wh, ty_answer, ty_answer_system,
                                            ty_answer_mark, ty_answer_echo]).
ty_template_group('relative clauses', [ty_relative, ty_relative_comma, ty_gap, ty_relative_pronoun,
                                       ty_resumptive, ty_relative_after, ty_relative_bare,
                                       ty_relative_possessive]).
ty_template_group('possessors and pronouns', [ty_possessive, ty_possessive_pronoun, ty_possessive_alone,
                                              ty_possessive_clitic, ty_pronoun, ty_pronoun_gender,
                                              ty_polite, ty_pro_drop, ty_subject_unsaid, ty_clitic, ty_clitic_after]).

%% A slot of a closed set of choices: a note, and every choice as a row of
%% code (row(Term)), or as a comment where it needs words or other rows
%% first (text(Format, Args)).
ty_template_choice(ty_order, Name, 'keep the orders it uses; the first kept is the one written', Rows) :-
    findall(R, ( ty_level(Level, Parts), Level \== poss,
                 (   atomic_list_concat(Parts, ', ', PT), R = text("~w: ~w", [Level, PT])
                 ;   typology_choices(Level, Os), member(O, Os), R = row(ty_order(Name, Level, O))
                 ) ), Rows).
ty_template_choice(ty_possessive, Name, 'keep the ones it uses, with their words, and keep or drop', Rows) :-
    typology_choices(poss, Os),
    findall(text("ty_possessive(~q, [~w], Words, keep_or_drop).", [Name, OT]),
            ( member(O, Os), atomic_list_concat(O, ', ', OT) ), Rows).
ty_template_choice(ty_adjunct, Name, 'keep one', Rows) :-
    ty_values(adjunct_place, Ps), findall(row(ty_adjunct(Name, P)), member(P, Ps), Rows).
ty_template_choice(ty_noun_adposition, Name, 'keep it where a noun phrase\'s adposition phrase stands after it, or delete it', [row(ty_noun_adposition(Name, after))]).
ty_template_choice(ty_noun_modifier, Name, 'keep one, or none: a noun before a noun before it, joined to it, or after it with words', [row(ty_noun_modifier(Name, before)), row(ty_noun_modifier(Name, compound)), text("ty_noun_modifier(~q, after([of])).", [Name])]).
ty_template_choice(ty_infinitive_mark, Name, 'keep it with the words that begin an infinitive, or delete it', [text("ty_infinitive_mark(~q, [to]).", [Name])]).
ty_template_choice(ty_adjective_adverb, Name, 'keep one, or none: an adverb that grades an adjective before it or after it', [row(ty_adjective_adverb(Name, before)), row(ty_adjective_adverb(Name, after))]).
ty_template_choice(ty_adjective_phrase_noun, Name, 'keep one, or none: an adjective with an adposition phrase after the noun or where the adjectives stand', [row(ty_adjective_phrase_noun(Name, after)), row(ty_adjective_phrase_noun(Name, with))]).
ty_template_choice(ty_adjective_complement, Name, 'keep one, or none: an adjective\'s adposition phrase after it or before it', [row(ty_adjective_complement(Name, after)), row(ty_adjective_complement(Name, before))]).
ty_template_choice(ty_question, Name, 'one row or more a kind and level; a particle needs its words', Rows) :-
    findall(R, ( ty_values(question_kind, Ks), member(K, Ks),
                 ty_values(question_level, Ls), member(Lv, Ls),
                 (   member(Rule, [unchanged, front(all), front(first), invert(pronoun)]),
                     R = row(ty_question(Name, K, Lv, Rule))
                 ;   member(P, [start, end]),
                     R = text("ty_question(~q, ~q, ~q, particle(Words, ~q)).", [Name, K, Lv, P])
                 ) ), Rows).
ty_template_choice(ty_wh, Name, 'keep one', Rows) :-
    ty_values(wh_place, Ps), findall(row(ty_wh(Name, P)), member(P, Ps), Rows).
ty_template_choice(ty_complement_wh, Name, 'keep one', Rows) :-
    ty_values(complement_wh, Rs), findall(row(ty_complement_wh(Name, R)), member(R, Rs), Rows).
ty_template_choice(ty_answer_system, Name, 'keep one', Rows) :-
    ty_values(answer_system, Ss), findall(row(ty_answer_system(Name, S)), member(S, Ss), Rows).
ty_template_choice(ty_gap, Name, 'keep the rules it uses, one or more a place', Rows) :-
    findall(row(ty_gap(Name, Pl, R)),
            ( ty_values(gap_place, Ps), member(Pl, Ps), ty_values(gap, Rs), member(R, Rs),
              ( Pl == o -> memberchk(R, [gap, resumptive]) ; R \== gap ) ), Rows).
ty_template_choice(ty_relative_after, Name, 'keep the ones the language uses, or none', Rows) :-
    findall(row(ty_relative_after(Name, P, R)),
            ( ty_values(relative_after, Ps), member(P, Ps), member(R, [first, second]) ), Rows).
ty_template_choice(ty_relative_bare, Name, 'keep the ones the language uses, or none', Rows) :-
    findall(row(ty_relative_bare(Name, D)), member(D, [def, indef]), Rows).
ty_template_choice(ty_pronoun_gender, Name, 'keep one, or none: natural is the default', Rows) :-
    findall(row(ty_pronoun_gender(Name, S)), member(S, [grammatical, natural]), Rows).
ty_template_choice(ty_pro_drop, Name, 'keep the persons whose subject may be no word, or delete it', [row(ty_pro_drop(Name, [1, 2, 3]))]).
ty_template_choice(ty_subject_unsaid, Name, 'keep it where a clause may say no subject, or delete it', [row(ty_subject_unsaid(Name, 3))]).
ty_template_choice(ty_negative_article_roles, Name, 'only with ty_negative_article/5 rows; keep the roles that take it', [text("ty_negative_article_roles(~q, [s, o, p]).", [Name])]).
ty_template_choice(ty_negative_article_keeps, Name, 'only with ty_negative_article/5 rows', [text("ty_negative_article_keeps(~q).", [Name])]).
ty_template_choice(ty_adjunct_front, Name, 'keep one where a statement may begin with an adjunct, or none', Rows) :-
    findall(row(ty_adjunct_front(Name, K)), member(K, [v2, first]), Rows).
ty_template_choice(Slot, Name, 'keep it where the language does this, else delete it', [row(T)]) :-
    ty_template_flag(Slot, Name, T).

ty_template_flag(ty_possessive_clitic, Name, ty_possessive_clitic(Name)).
ty_template_flag(ty_clitic, Name, ty_clitic(Name, o)).
ty_template_flag(ty_participle_agrees, Name, ty_participle_agrees(Name, clitic)).
ty_template_flag(ty_split_place, Name, ty_split_place(Name, end)).
ty_template_flag(ty_purpose_bare, Name, ty_purpose_bare(Name)).
ty_template_flag(ty_adverb_inside, Name, ty_adverb_inside(Name)).
ty_template_flag(ty_verb_last, Name, ty_verb_last(Name, rel)).
ty_template_flag(ty_subordinate_first, Name, ty_subordinate_first(Name)).
ty_template_flag(ty_subordinate_comma, Name, ty_subordinate_comma(Name)).
ty_template_flag(ty_relative_comma, Name, ty_relative_comma(Name)).
ty_template_flag(ty_capital_nouns, Name, ty_capital_nouns(Name)).
ty_template_flag(ty_object_front, Name, ty_object_front(Name, v2)).
ty_template_flag(ty_serial_comma, Name, ty_serial_comma(Name)).
ty_template_flag(ty_conjunct_marks, Name, ty_conjunct_marks(Name)).

ty_row_shape('ty_noun(L, Meaning, Gender, Animacy, Singular, Plural).').
ty_row_shape('ty_noun_class(L, Class, Endings).').
ty_row_shape('ty_noun_in(L, Meaning, Gender, Animacy, Singular, Class).').
ty_row_shape('ty_closed(L, Words).').
ty_row_shape('ty_adjective(L, Meaning, Gender, Number, Word).').
ty_row_shape('ty_verb(L, Meaning, Tense, Number, Polarity, Words).').
ty_row_shape('ty_conjugation(L, Class, Parts).').
ty_row_shape('ty_class_when(L, Kind, Class, Pattern).').
ty_row_shape('ty_verb_in(L, Meaning, Base, Class).').
ty_row_shape('ty_irregular_verb(L, Meaning, Base, Class, Parts).').
ty_row_shape('ty_article(L, Definiteness, Gender, Number, Word).').
ty_row_shape('ty_mark(L, Role, Place, Word, Conditions).').
ty_row_shape('ty_contraction(L, Words, Word).').
ty_row_shape('ty_short_form(L, Words, Word).').
ty_row_shape('ty_read_as(L, Words, As).').
ty_row_shape('ty_existential(L, Words).').
ty_row_shape('ty_negation(L, Tense, Number, Words, Form).').
ty_row_shape('ty_phrase_negation(L, Words).').
ty_row_shape('ty_ending(L, Feature, From, To).').
ty_row_shape('ty_letters(L, Class, Letters).').
ty_row_shape('ty_before(L, Word, Patterns, Form, Join).').
ty_row_shape('ty_linked(L, Class, NextClass, From, To).').
ty_row_shape('ty_copula(L, Kind, Tense, Number, Polarity, Words).').
ty_row_shape('ty_adposition(L, Meaning, Words).').
ty_row_shape('ty_adverb(L, Meaning, Word).').
ty_row_shape('ty_sense(L, Word, Sense, Back, Ahead).').
ty_row_shape('ty_question_form(L, Tense, Number, Words, Form).').
ty_row_shape('ty_wh_word(L, Meaning, Words).').
ty_row_shape('ty_question_mark(L, Open, Close).').
ty_row_shape('ty_relative(L, Role, Words, Conditions).').
ty_row_shape('ty_complement(L, Verb, Words).').
ty_row_shape('ty_negation_place(L, Words, Place).').
ty_row_shape('ty_answer(L, Kind, Words).').
ty_row_shape('ty_answer_mark(L, Mark).').
ty_row_shape('ty_gap(L, Place, Rule).').
ty_row_shape('ty_relative_pronoun(L, Words, Conditions).').
ty_row_shape('ty_resumptive(L, Words, Conditions).').
ty_row_shape('ty_relative_after(L, Part, Rank).').
ty_row_shape('ty_relative_bare(L, Definiteness).').
ty_row_shape('ty_possessive(L, Order, Words, Article).').
ty_row_shape('ty_relative_possessive(L, Words, Conditions).').
ty_row_shape('ty_possessive_pronoun(L, Words, Possessor, Possessed).').
ty_row_shape('ty_possessive_alone(L, Words, Possessor).').
ty_row_shape('ty_possessive_clitic(L).').
ty_row_shape('ty_pronoun(L, Role, Words, Conditions).').
ty_row_shape('ty_pro_drop(L, Persons).').
ty_row_shape('ty_clitic(L, Role).').
ty_row_shape('ty_clitic_after(L, Join, Swaps).').
ty_row_shape('ty_verb_person(L, Tense, Person, Base, From, To).').
ty_row_shape('ty_capital(L, Word, Written).').
ty_row_shape('ty_name(L, Meaning, Written, Gender, Animacy).').
ty_row_shape('ty_quantifier_pronoun(L, Quantifier, Kind, Words).').
ty_row_shape('ty_predeterminer(L, Kind, Words).').
ty_row_shape('ty_floating(L, Kind).').
ty_row_shape('ty_partitive(L, Quantity, Words, Number).').
ty_row_shape('ty_adjective_group(L, Definiteness).').
ty_row_shape('ty_hyphen_word(L, Part).').
ty_row_shape('ty_comparative(L, Adverb, Short, Endings).').
ty_row_shape('ty_irregular_comparative(L, Adjective, Word).').
ty_row_shape('ty_equative(L, Words, Prep).').
ty_row_shape('ty_reciprocal(L, Words).').
ty_row_shape('ty_subordinator(L, Kind, Words).').
ty_row_shape('ty_subordinate_first(L).').
ty_row_shape('ty_subordinate_comma(L).').
ty_row_shape('ty_answer_echo(L, Rule, Word).').
ty_row_shape('ty_adjective_before(L, Meaning).').
ty_row_shape('ty_pronoun_gender(L, System).').
ty_row_shape('ty_inversion(L, Join, VowelJoin).').
ty_row_shape('ty_wh_tonic(L, Meaning, Words).').
ty_row_shape('ty_verb_list(L, Kind, Base).').
ty_row_shape('ty_clause_mark(L, Words).').
ty_row_shape('ty_question_clause_mark(L, Words).').
ty_row_shape('ty_measure_adverb(L, Meanings).').
ty_row_shape('ty_interjection(L, Meaning, Word).').
ty_row_shape('ty_adjective_list(L, Kind, Base).').
ty_row_shape('ty_noun_list(L, Kind, Base).').
ty_row_shape('ty_purpose_mark(L, Words).').
ty_row_shape('ty_purpose_bare(L).').
ty_row_shape('ty_adverb_inside(L).').
ty_row_shape('ty_infinitive_after(L, Meaning, Words).').
ty_row_shape('ty_phrasal(L, Meaning, Verb, Particle, Object).').
ty_row_shape('ty_tense_form(L, Tense, Number, Polarity, Pattern).').
ty_row_shape('ty_form_rule(L, Tense, Number, Base, From, To, Test).').
ty_row_shape('ty_tense_like(L, Level, Tense, As).').
ty_row_shape('ty_definite_like(L, Def, As).').
ty_row_shape('ty_participle(L, Meaning, Word).').
ty_row_shape('ty_participle_like(L, Tense, Number).').
ty_row_shape('ty_participle_ending(L, Gender, Number, From, To).').
ty_row_shape('ty_participle_agrees(L, With).').
ty_row_shape('ty_verb_class(L, Meaning, Class).').
ty_row_shape('ty_class_tense_form(L, Class, Tense, Number, Polarity, Pattern).').
ty_row_shape('ty_polite(L, Number, Key).').
ty_row_shape('ty_case(L, Role, Case).').
ty_row_shape('ty_case_after(L, Words, Case).').
ty_row_shape('ty_article_case(L, Definiteness, Gender, Number, Case, Word).').
ty_row_shape('ty_noun_case(L, Meaning, Case, Number, Word).').
ty_row_shape('ty_declension(L, Definiteness, Declension).').
ty_row_shape('ty_adjective_ending(L, Declension, Case, Gender, Number, Ending).').
ty_row_shape('ty_wh_case(L, Meaning, Case, Words).').
ty_row_shape('ty_negative_article(L, Gender, Number, Case, Word).').
ty_row_shape('ty_negative_article_roles(L, Roles).').
ty_row_shape('ty_negative_article_keeps(L).').
ty_row_shape('ty_and(L, Words).').
ty_row_shape('ty_conjunction(L, Kind, Words).').
ty_row_shape('ty_correlative(L, Kind, Words).').
ty_row_shape('ty_exclamation(L, Words).').
ty_row_shape('ty_adverb_ending(L, Pairs).').
ty_row_shape('ty_clause_comma(L, Kind).').
ty_row_shape('ty_bare_topic(L, Topic).').
ty_row_shape('ty_adjunct_front(L, Kind).').
ty_row_shape('ty_object_front(L, Kind).').
ty_row_shape('ty_adposition_topic(L, Meaning, Topic, Words).').
ty_row_shape('ty_comma(L, Mark).').
ty_row_shape('ty_split_place(L, end).').
ty_row_shape('ty_verb_last(L, rel).').
ty_row_shape('ty_copula_negation(L, Words, Place).').
ty_row_shape('ty_relative_comma(L).').
ty_row_shape('ty_capital_nouns(L).').

%% ---- the check ----------------------------------------------------------------------

typology_check(L, Missing) :-
    must_be(atom, L),
    findall(M, ty_missing(L, M), Missing0),
    sort(Missing0, Missing).

%% THE REFERENCE SENTENCES (templates/references.pl): the rows of L whose
%% text, read with their topics, has not their IR among its readings, as
%% Text-Topics. Live mode holds a model's topics to them.
typology_references(L, Failed) :-
    must_be(atom, L),
    findall(Text-Topics, ( ty_reference(L, Text, Topics, IR),
                           \+ ty_reference_holds(L, Text, Topics, IR) ), Failed).

ty_reference_holds(L, Text, Topics, IR) :-
    \+ \+ ( typology_read(L, Text, R, Topics), R =@= IR ).

%% ---- the bridge to translate.pl (Phase 6) -----------------------------------------
%%
%% typology_reason_ir(?IR, ?Sentence): IR, the typology's term, and
%% Sentence, translate.pl's ir(S, Stop) (reason_ir/3 reads it,
%% reason_ir_text/3 writes it), for the shapes the two have alike: a
%% clause with its subject, its object or none and its adjuncts (an
%% adposition phrase, an adverb), in the present, the past, the future,
%% the conditional, the perfect or the pluperfect, denied or not; a copula
%% clause with its adjectives or a noun phrase; a yes or no question, and
%% a question whose subject or object is `who' or `what'; a noun phrase
%% with `the' or `a', its adjectives and its number; and a relative clause
%% whose gap is its subject or its object. Either side may be given, and
%% the answer is the first. The words are the English template's
%% (typology_load(english) first): a meaning is its English word, a verb
%% its present third person (`sees'), the copula `is', and a noun's word
%% may be its plural, as translate.pl's English reader leaves it (`dogs').
%% Any other shape fails: a pronoun, a possessor, the imperfect, a
%% question word in an adjunct.
typology_reason_ir(IR, ir(S, Stop)) :-
    once(ty_br_top(IR, S, Stop)).

ty_br_top(question(C), S, 63) :- ty_br_ask(C, S).
ty_br_top(C, S, 46) :- ty_br_s(C, S).

ty_br_s(copula(T, P, S, Pred), s(none, RS, G, [C])) :-
    ty_br_np(S, RS), ty_br_copula(T, P, G), ty_br_pred(Pred, C).
ty_br_s(clause(V, T, P, S, O), s(none, RS, G, Cs)) :-
    ty_br_np(S, RS), ty_br_group(V, T, P, G), ty_br_object(O, Cs, []).
ty_br_s(clause(V, T, P, S, O, Js), s(none, RS, G, Cs)) :-
    ty_br_np(S, RS), ty_br_group(V, T, P, G), ty_br_object(O, Cs, Cs1),
    ty_br_adjuncts(Js, Cs1), Js \== [].

%% A question word: the subject's (s(subject(Q), asked(Q), ...)) or the
%% object's (s(object(Q), Subject, ...)); else a yes or no question, its
%% statement.
ty_br_ask(clause(V, T, P, wh(Q), O), s(subject(w(Q, lower)), asked(w(Q, lower)), G, Cs)) :-
    ty_br_wh(Q), ty_br_group(V, T, P, G), ty_br_object(O, Cs, []).
ty_br_ask(copula(T, P, wh(Q), Pred), s(subject(w(Q, lower)), asked(w(Q, lower)), G, [C])) :-
    ty_br_wh(Q), ty_br_copula(T, P, G), ty_br_pred(Pred, C).
ty_br_ask(clause(V, T, P, S, wh(Q)), s(object(w(Q, lower)), RS, G, [])) :-
    ty_br_wh(Q), ty_br_np(S, RS), ty_br_group(V, T, P, G).
ty_br_ask(C, S) :- ty_br_s(C, S).

ty_br_wh(who).
ty_br_wh(what).

%% The verb group: the verb's present third person, the tense as a tense
%% and an aspect, and the denial.
ty_br_group(V, T, P, g(Lex, Tn, Asp, Den)) :-
    ty_br_tense(T, Tn, Asp), ty_br_polarity(P, Den),
    ty_verb(english, V, present, sg, pos, [Lex]).
ty_br_copula(T, P, g(is, Tn, Asp, Den)) :-
    ty_br_tense(T, Tn, Asp), ty_br_polarity(P, Den).

ty_br_tense(present, present, simple).
ty_br_tense(past, past, simple).
ty_br_tense(future, future, simple).
ty_br_tense(conditional, conditional, simple).
ty_br_tense(perfect, present, perfect).
ty_br_tense(pluperfect, past, perfect).

ty_br_polarity(pos, no).
ty_br_polarity(neg, yes).

ty_br_object(none, Cs, Cs).
ty_br_object(NP, [obj(R)|Cs], Cs) :- NP \== none, ty_br_np(NP, R).

ty_br_pred(adj(As), adj(Ws)) :- ty_br_adjs(As, Ws).
ty_br_pred(NP, obj(R)) :- NP = np(_, _, _, _), ty_br_np(NP, R).

ty_br_adjuncts([], []).
ty_br_adjuncts([J|Js], [C|Cs]) :- ty_br_adjunct(J, C), ty_br_adjuncts(Js, Cs).

ty_br_adjunct(pp(M, NP), pp(w(W, lower), R)) :-
    ty_adposition(english, M, [W]), ty_br_np(NP, R).
ty_br_adjunct(adv(M), adv(w(W, lower))) :- ty_adverb(english, M, W).

%% A noun phrase: the article, the adjectives, the noun and its number; a
%% relative clause, its gap the subject (gap(third, Number), the head's
%% number) or the object (no object among the complements).
ty_br_np(np(M, N, Def, As), np(Det, none, Ws, w(W, lower), RN)) :-
    ty_br_det(Def, Det), ty_br_number(N, RN),
    ty_br_noun(M, W), ty_br_adjs(As, Ws).
ty_br_np(rel(NP, C), rc(R, Role, S)) :- ty_br_rel(NP, C, R, Role, S).

ty_br_rel(NP, clause(V, T, P, gap, O), R, subject, s(none, gap(third, RN), G, Cs)) :-
    ty_br_np(NP, R), NP = np(_, N, _, _), ty_br_number(N, RN),
    ty_br_group(V, T, P, G), ty_br_object(O, Cs, []).
ty_br_rel(NP, copula(T, P, gap, Pred), R, subject, s(none, gap(third, RN), G, [C])) :-
    ty_br_np(NP, R), NP = np(_, N, _, _), ty_br_number(N, RN),
    ty_br_copula(T, P, G), ty_br_pred(Pred, C).
ty_br_rel(NP, clause(V, T, P, S, gap), R, object, s(none, RS, G, [])) :-
    ty_br_np(NP, R), ty_br_np(S, RS), ty_br_group(V, T, P, G).

%% `the' and `a' (read, translate.pl's word may be `an').
ty_br_det(Def, det(article, A, W)) :-
    ty_br_def(Def, A),
    ( var(W) -> W = w(A, lower) ; true ).

ty_br_def(def, the).
ty_br_def(indef, a).

ty_br_number(sg, singular).
ty_br_number(pl, plural).

%% A noun's meaning and its English word, the singular written and either
%% form read.
ty_br_noun(M, W) :-
    (   atom(W)
    ->  ( ty_noun(english, M, _, _, W, _) ; ty_noun(english, M, _, _, _, W) )
    ;   ty_noun(english, M, _, _, W, _)
    ).

ty_br_adjs([], []).
ty_br_adjs([A|As], [w(W, lower)|Ws]) :-
    ty_adjective(english, A, _, _, W), ty_br_adjs(As, Ws).

%% ---- a meaning's class --------------------------------------------------------------
%%
%% typology_meaning(+L, ?Class, +Meaning): L has a word of Class whose
%% meaning is Meaning: noun, adjective, verb, name (ty_name/5's meaning,
%% `Socrates'), person (a noun of a person), animate (a noun or a name of a
%% person or an animal), adposition, adverb (since 1.71.0). library(reasoning/logic) asks
%% it to say a logic form (since 1.68.0).
typology_meaning(L, noun, M) :- once(ty_noun(L, M, _, _, _, _)).
typology_meaning(L, adjective, M) :- once(ty_adjective(L, M, _, _, _)).
typology_meaning(L, verb, M) :- once(( ty_verb(L, M, _, _, _, _) ; ty_phrasal(L, M, _, _, _) )).
typology_meaning(L, name, M) :- once(ty_name(L, M, _, _, _)).
typology_meaning(L, person, M) :- once(ty_noun(L, M, _, person, _, _)).
typology_meaning(L, adposition, M) :- ( once(ty_adposition(L, M, _)) -> true ; ty_late_adp(L, M) ).
typology_meaning(L, adverb, M) :- once(ty_adverb(L, M, _)).
typology_meaning(L, interjection, M) :- once(ty_interjection(L, M, _)).

%% typology_plural(+L, ?Meaning, ?Plural): a noun of L of that meaning and
%% its plural word (since 1.75.0; library(reasoning/logic) named a plural
%% definite noun phrase by it in 1.75.0, the_rebels, and keeps the meaning
%% and the number since 1.76.0, the(pl(rebel))).
typology_plural(L, M, P) :- once(ty_noun(L, M, _, _, _, P)).
typology_meaning(L, animate, M) :-
    once(( ( ty_noun(L, M, _, A, _, _) ; ty_name(L, M, _, _, A) ), memberchk(A, [person, animate]) )).

%% ---- the measure: how much of a text the template reads ----------------------------
%%
%% typology_coverage(+L, +Sentences, -Read, -Unknown): of Sentences (atoms),
%% Read are the ones typology_read/3 reads into an IR, and Unknown the
%% words of all of them no table of L has, as Word-Count, the commonest
%% first (the words the reader's own split gives, ty_surface/5, its commas
%% off). A
%% sentence is given 2 000 000 inferences. tools/typology/coverage.pl
%% prints it over lexicon/prose.txt, WordNet's 8 000 example sentences.
typology_coverage(L, Sentences, Read, Unknown) :-
    must_be(atom, L),
    must_be(list, Sentences),
    findall(S, ( member(S, Sentences),
                 catch(call_with_inference_limit(once(typology_read(L, S, _)), 2000000, R), _, fail),
                 R \== inference_limit_exceeded ), Read),
    findall(W, ( member(S, Sentences),
                 catch(( ty_surface(S, _, _, _, Ws), ty_uncomma(L, Ws, Ws2) ), _, fail),
                 member(W, Ws2), W \== ',', \+ ty_known_token(L, W), \+ ty_name_token(L, W) ), Ws0),
    msort(Ws0, Ws1),
    ty_count_runs(Ws1, Counts),
    findall(N-W, member(W-N, Counts), NWs),
    keysort(NWs, Up), reverse(Up, Down),
    findall(W-N, member(N-W, Down), Unknown).

ty_count_runs([], []).
ty_count_runs([X|Xs], [X-N|Rest]) :-
    ty_count_same(X, Xs, 1, N, Xs1),
    ty_count_runs(Xs1, Rest).

ty_count_same(X, [Y|Ys], N0, N, Rest) :- X == Y, !, N1 is N0 + 1, ty_count_same(X, Ys, N1, N, Rest).
ty_count_same(_, Rest, N, N, Rest).

ty_missing(L, order(Level)) :-
    ty_level(Level, _),
    ty_level_used(L, Level),
    \+ ty_order(L, Level, _).
ty_missing(L, copula_form(K, T, N, P)) :-
    ty_copula(L, _, _, _, _, _),
    ty_values(predicate, Ks), member(K, Ks),
    ty_values(tense, Ts), member(T, Ts),
    ( ty_values(core_tense, Cs), memberchk(T, Cs) -> true ; once(ty_copula(L, _, T, _, _, _)) ),
    ty_values(number, Ns), member(N, Ns),
    ty_values(polarity, Ps), member(P, Ps),
    \+ ( P == neg, once(ty_copula_negation(L, _, _)) ),
    \+ ( ty_copula_n(L, K1, T, P, N, _), ty_fits(K1, K) ).
ty_missing(L, adjunct_place) :-
    once(( ty_adposition(L, _, _) ; ty_adverb(L, _, _) )),
    \+ ty_adjunct(L, _).
ty_missing(L, bad(ty_noun_adposition(L, P))) :-
    ty_noun_adposition(L, P),
    P \== after.
ty_missing(L, bad(ty_adjunct(L, P))) :-
    ty_adjunct(L, P),
    \+ ( ty_values(adjunct_place, Ps), memberchk(P, Ps) ).
ty_missing(L, not_an_order(Level, Order)) :-
    ty_order(L, Level, Order),
    \+ ( ty_level(Level, Parts), permutation(Parts, Order) ).
%% An infinitive's one form, which its subject's number never changes, is
%% not asked of each number (since 1.97.0: Spanish `ver').
%% The tenses asked ('$ty_tcheck'/2, made with the verb tables, in the
%% values' order): a core tense, and one the language has a row or a
%% pattern of, unless its every pattern is of any agreement, both
%% polarities, and made of words and a core tense's form or the participle,
%% no verb's to lack (English's future, conditional, pluperfect and
%% modals). Each tense asked of each verb, the modals of 1.108.0 doubled
%% English's check of 15 million inferences and cost the others' 15 %.
ty_missing(L, verb_form(V, T, N, P)) :-
    ty_verb_meaning(L, V),
    (   '$ty_vfirst_made'(L) -> '$ty_tcheck'(T, L)
    ;   ty_values(tense, Ts), member(T, Ts), T \== infinitive
    ),
    ty_tense_asked(L, V, T),
    ty_values(number, Ns), member(N, Ns),
    ty_values(polarity, Ps), member(P, Ps),
    \+ ( P == neg, ty_neg_placed(L) ),
    \+ ty_verb_form(L, V, T, N, P, _),
    \+ ( T == imperative, ty_listener_key(N, N2), ty_verb_form(L, V, T, N2, P, _) ).

%% A command is said to the listener: its forms are the second person's
%% (Persian `ببین', `ببینید', since 1.218.0).
ty_listener_key(sg, sg(2)).
ty_listener_key(pl, pl(2)).
%% The genders once (ty_gender/2 walks every noun): asked for each
%% adjective, the check of English's 17 703 made 358 million inferences
%% (1.58.0's first cut).
ty_missing(L, adjective_form(A, G, N)) :-
    findall(G0, ty_gender(L, G0), Gs),
    ty_adjective_meaning(L, A),
    member(G, Gs),
    ty_values(number, Ns), member(N, Ns),
    \+ ( ty_adjective(L, A, RG, RN, _), ty_fits(RG, G), ty_fits(RN, N) ).
ty_missing(L, bad(ty_verb(L, V, T, N, P, Ws))) :-
    ty_verb(L, V, T, N, P, Ws),
    \+ ( ty_values(tense, Ts), memberchk(T, Ts),
         ty_values(agreement, Ns), memberchk(N, Ns),
         ty_values(polarity, Ps), memberchk(P, Ps),
         is_list(Ws), Ws \== [] ).
ty_missing(L, bad(ty_noun(L, M, G, A, S, P))) :-
    ty_noun(L, M, G, A, S, P),
    \+ ( ty_values(animacy, As), memberchk(A, As) ).
ty_missing(L, bad(ty_noun_class(L, C, Es))) :-
    ty_noun_class(L, C, Es),
    \+ ( atom(C), is_list(Es), Es \== [],
         forall(member(E, Es), ( nonvar(E), E = F-T, atom(F), atom(T) )) ).
ty_missing(L, bad(ty_noun_in(L, M, G, A, S, C))) :-
    ty_noun_in(L, M, G, A, S, C),
    \+ ( atom(M), atom(S), atom(C), ty_values(animacy, As), memberchk(A, As) ).
ty_missing(L, bad(ty_closed(L, Ws))) :-
    ty_closed(L, Ws),
    \+ ( is_list(Ws), forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_conjugation(L, C, Ps))) :-
    ty_conjugation(L, C, Ps),
    \+ ( atom(C), is_list(Ps), Ps \== [],
         forall(member(P, Ps), ( nonvar(P), P = Part-R, ty_part_ok(Part), ty_rule_ok(R, Ps) )) ).
ty_missing(L, bad(ty_class_when(L, K, C, Pat))) :-
    ty_class_when(L, K, C, Pat),
    \+ ( memberchk(K, [noun, verb]), atom(C), is_list(Pat),
         forall(member(I, Pat), ( atom(I) ; nonvar(I), I = star(A), atom(A) )) ).
ty_missing(L, bad(ty_verb_in(L, M, B, C))) :-
    ty_verb_in(L, M, B, C),
    \+ ( atom(M), atom(B), atom(C) ).
ty_missing(L, bad(ty_irregular_verb(L, M, B, C, Ps))) :-
    ty_irregular_verb(L, M, B, C, Ps),
    \+ ( atom(M), atom(B), atom(C), is_list(Ps),
         forall(member(P, Ps), ( nonvar(P), P = Part-W, ty_part_ok(Part), atom(W) )) ).
ty_missing(L, conjugation(C)) :-
    ty_class_verb(L, _, _, C, _),
    \+ ty_conjugation(L, C, _).
ty_missing(L, verb_part(M, Part)) :-
    ty_class_verb(L, M, B, C, Over),
    ty_conjugation(L, C, Ps),
    member(Part-_, Ps),
    \+ ty_verb_part(Part, Ps, Over, B, _, 0).
ty_missing(L, noun_class(C)) :-
    ty_noun_in(L, _, _, _, _, C),
    \+ ty_noun_class(L, C, _).
ty_missing(L, noun_form(M)) :-
    ty_noun_in(L, M, _, _, Sg, C),
    ty_noun_class(L, C, Es),
    \+ ty_class_form(Es, Sg, _).

%% A part of a conjugation: participle, or Tense(Number); a rule: base, a
%% list of endings, or a part the class has.
ty_part_ok(participle) :- !.
ty_part_ok(P) :-
    compound(P), P =.. [T, N],
    ty_values(tense, Ts), memberchk(T, Ts),
    ty_values(agreement, As), memberchk(N, As).

ty_rule_ok(base, _) :- !.
ty_rule_ok(Es, _) :- is_list(Es), !, forall(member(E, Es), ( nonvar(E), E = F-T, atom(F), atom(T) )).
ty_rule_ok(P, Ps) :- compound(P), memberchk(P-_, Ps).
ty_missing(L, bad(ty_before(L, W, Ps, F, J))) :-
    ty_before(L, W, Ps, F, J),
    \+ ( memberchk(J, [space, joined]), is_list(Ps),
         forall(( member(P, Ps), member(E, P) ),
                ( E == end ; atom_length(E, 1) ; ty_letters(L, E, _) )) ).
ty_missing(L, question(Kind, Level)) :-
    once(ty_question(L, _, _, _)),
    ty_values(question_kind, Ks), member(Kind, Ks),
    ty_values(question_level, Ls), member(Level, Ls),
    ( Level == copula -> ty_level_used(L, copula) ; true ),
    \+ ty_question(L, Kind, Level, _).
ty_missing(L, wh_place) :-
    once(ty_question(L, wh, _, _)),
    \+ ty_wh(L, _).
ty_missing(L, wh_word(M)) :-
    once(ty_question(L, wh, _, _)),
    ty_values(wh, Ms), member(M, Ms),
    \+ ty_wh_word(L, M, _).
ty_missing(L, bad(ty_question(L, K, Lv, R))) :-
    ty_question(L, K, Lv, R),
    \+ ( ty_values(question_kind, Ks), memberchk(K, Ks),
         ty_values(question_level, Ls), memberchk(Lv, Ls),
         ty_question_rule(R) ).
ty_missing(L, bad(ty_wh(L, P))) :-
    ty_wh(L, P),
    \+ ( ty_values(wh_place, Ps), memberchk(P, Ps) ).
ty_missing(L, bad(ty_sense(L, W, S, B, A))) :-
    ty_sense(L, W, S, B, A),
    \+ ( ty_has_sense(L, W, S),
         ty_pattern_items(B), ty_pattern_items(A) ).
ty_missing(L, bad(ty_complement(L, V, Ws))) :-
    ty_complement(L, V, Ws),
    \+ ( is_list(Ws), Ws \== [], ty_verb_meaning(L, V) ).
ty_missing(L, answer(K)) :-
    once(ty_answer(L, _, _)),
    member(K, [yes, no]),
    \+ ty_answer(L, K, _).
ty_missing(L, bad(ty_answer(L, K, Ws))) :-
    ty_answer(L, K, Ws),
    \+ ( ty_values(answer, Ks), memberchk(K, Ks), is_list(Ws), Ws \== [] ).
ty_missing(L, bad(ty_answer_system(L, S))) :-
    ty_answer_system(L, S),
    \+ ( ty_values(answer_system, Ss), memberchk(S, Ss) ).
ty_missing(L, bad(ty_negation_place(L, Ws, Pl))) :-
    ty_negation_place(L, Ws, Pl),
    \+ ( is_list(Ws), Ws \== [], ty_values(negation_place, Ps), memberchk(Pl, Ps) ).
ty_missing(L, bad(ty_complement_wh(L, R))) :-
    ty_complement_wh(L, R),
    \+ ( ty_values(complement_wh, Rs), memberchk(R, Rs) ).
ty_missing(L, relative_marker) :-
    once(ty_order(L, rel, _)),
    \+ ty_relative(L, _, _, _).
ty_missing(L, bad(ty_relative(L, R, Ws, Cs))) :-
    ty_relative(L, R, Ws, Cs),
    \+ ( ty_values(relative_role, Rs), memberchk(R, Rs),
         is_list(Ws), is_list(Cs) ).
ty_missing(L, bad(ty_gap(L, Pl, R))) :-
    ty_gap(L, Pl, R),
    \+ ( ty_values(gap_place, Ps), memberchk(Pl, Ps),
         ty_values(gap, Rs), memberchk(R, Rs),
         ( Pl == o -> memberchk(R, [gap, resumptive]) ; R \== gap ) ).
ty_missing(L, bad(ty_relative_pronoun(L, Ws, Cs))) :-
    ty_relative_pronoun(L, Ws, Cs),
    \+ ( is_list(Ws), Ws \== [], is_list(Cs) ).
ty_missing(L, bad(ty_resumptive(L, Ws, Cs))) :-
    ty_resumptive(L, Ws, Cs),
    \+ ( is_list(Ws), Ws \== [], is_list(Cs) ).
ty_missing(L, bad(ty_relative_after(L, P, R))) :-
    ty_relative_after(L, P, R),
    \+ ( ty_values(relative_after, Ps), memberchk(P, Ps), memberchk(R, [first, second]) ).
ty_missing(L, bad(ty_possessive(L, O, Ws, A))) :-
    ty_possessive(L, O, Ws, A),
    \+ ( typology_choices(poss, Os), memberchk(O, Os), is_list(Ws), memberchk(A, [keep, drop]) ).
ty_missing(L, bad(ty_relative_possessive(L, Ws, Cs))) :-
    ty_relative_possessive(L, Ws, Cs),
    \+ ( is_list(Ws), Ws \== [], is_list(Cs),
         forall(member(C, Cs), ( is_list(C) ; nonvar(C), C = head(H), is_list(H) )) ).
ty_missing(L, bad(ty_possessive_pronoun(L, Ws, A, B))) :-
    ty_possessive_pronoun(L, Ws, A, B),
    \+ ( is_list(Ws), Ws \== [], is_list(A), is_list(B) ).
ty_missing(L, bad(ty_pronoun(L, R, Ws, Cs))) :-
    ty_pronoun(L, R, Ws, Cs),
    \+ ( ty_values(pronoun_role, Rs), memberchk(R, Rs), is_list(Ws), Ws \== [],
         is_list(Cs), forall(member(C, Cs), ty_pron_condition(C)) ).
ty_missing(L, bad(ty_possessive_pronoun(L, Ws, A, B))) :-
    ty_possessive_pronoun(L, Ws, A, B),
    is_list(A), \+ forall(member(C, A), ty_pron_condition(C)).
ty_missing(L, bad(ty_possessive_alone(L, Ws, A))) :-
    ty_possessive_alone(L, Ws, A),
    \+ ( is_list(Ws), Ws = [_], is_list(A), forall(member(C, A), ty_pron_condition(C)) ).
ty_missing(L, bad(ty_pro_drop(L, Ps))) :-
    ty_pro_drop(L, Ps),
    \+ ( is_list(Ps), ty_values(person, Ks), forall(member(P, Ps), memberchk(P, Ks)) ).
ty_missing(L, bad(ty_subject_unsaid(L, P))) :-
    ty_subject_unsaid(L, P),
    P \== 3.
ty_missing(L, bad(ty_noun_modifier(L, P))) :-
    ty_noun_modifier(L, P),
    \+ ( P == before ; P == compound ; nonvar(P), P = after(Ws), is_list(Ws) ).
ty_missing(L, bad(ty_infinitive_mark(L, Ws))) :-
    ty_infinitive_mark(L, Ws),
    \+ ( is_list(Ws), Ws = [_|_] ).
ty_missing(L, bad(ty_adjective_adverb(L, P))) :-
    ty_adjective_adverb(L, P),
    \+ ( P == before ; P == after ).
ty_missing(L, bad(ty_adjective_phrase_noun(L, P))) :-
    ty_adjective_phrase_noun(L, P),
    \+ ( P == after ; P == with ).
ty_missing(L, bad(ty_adjective_complement(L, P))) :-
    ty_adjective_complement(L, P),
    \+ ( P == after ; P == before ).
ty_missing(L, bad(ty_clitic(L, R))) :-
    ty_clitic(L, R),
    R \== o.
ty_missing(L, bad(ty_verb_person(L, T, K, B, F, To))) :-
    ty_verb_person(L, T, K, B, F, To),
    \+ ( ( T == any ; ty_values(tense, Ts), memberchk(T, Ts) ),
         ty_values(agreement, As), memberchk(K, As), memberchk(B, As),
         atom(F), atom(To) ).
ty_missing(L, bad(ty_phrasal(L, M, V, P, O))) :-
    ty_phrasal(L, M, V, P, O),
    \+ ( atom(M), atom(V), atom(P), memberchk(O, [object, none, any]) ).
ty_missing(L, bad(ty_capital(L, W, C))) :-
    ty_capital(L, W, C),
    \+ ( atom(W), atom(C), downcase_atom(C, W) ).
ty_missing(L, bad(ty_subordinator(L, K, Ws))) :-
    ty_subordinator(L, K, Ws),
    \+ ( ty_values(subordinator, Ks), memberchk(K, Ks), is_list(Ws), Ws \== [],
         forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_comparative(L, M, Sh, Es))) :-
    ty_comparative(L, M, Sh, Es),
    \+ ( atom(M),
         (   Sh == [], Es == []
         ->  true
         ;   is_list(Sh), Sh \== [],
             forall(member(S, Sh), ( S = N-Ls, integer(N), N > 0, ( Ls == any -> true ; is_list(Ls), forall(member(X, Ls), atom(X)) ) )),
             is_list(Es), Es \== [], forall(member(E, Es), ( E = B-W, atom(B), atom(W) ))
         ) ).
ty_missing(L, bad(ty_irregular_comparative(L, A, W))) :-
    ty_irregular_comparative(L, A, W),
    \+ ( atom(A), atom(W) ).
ty_missing(L, bad(ty_hyphen_word(L, P))) :-
    ty_hyphen_word(L, P),
    \+ ( ty_values(hyphen_part, Ps), memberchk(P, Ps) ).
ty_missing(L, bad(ty_adjective_group(L, D))) :-
    ty_adjective_group(L, D),
    \+ ( ty_values(definiteness, Ds), memberchk(D, Ds) ).
ty_missing(L, bad(ty_predeterminer(L, K, Ws))) :-
    ty_predeterminer(L, K, Ws),
    \+ ( ty_values(predeterminer, Ks), memberchk(K, Ks), is_list(Ws), Ws \== [],
         forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_definite_like(L, D, As))) :-
    ty_definite_like(L, D, As),
    \+ ( ty_values(definiteness, Ds), memberchk(D, Ds), memberchk(As, Ds), D \== As ).
ty_missing(L, bad(ty_quantifier_pronoun(L, Q, K, Ws))) :-
    ty_quantifier_pronoun(L, Q, K, Ws),
    \+ ( ty_values(quantifier, Qs), memberchk(Q, Qs), ty_values(quantifier_kind, Ks), memberchk(K, Ks),
         is_list(Ws), Ws \== [], forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_name(L, M, W, G, A))) :-
    ty_name(L, M, W, G, A),
    \+ ( atom(M), M \== '', atom(W), W \== '', memberchk(G, [m, f, none]),
         memberchk(A, [person, animate, inanimate]) ).
ty_missing(L, bad(ty_answer_echo(L, R, W))) :-
    ty_answer_echo(L, R, W),
    \+ ( memberchk(R, [aux, verb]), memberchk(W, [keep, drop]) ).
ty_missing(L, bad(ty_adjective_before(L, A))) :-
    ty_adjective_before(L, A),
    \+ ty_adjective(L, A, _, _, _).
ty_missing(L, bad(ty_pronoun_gender(L, S))) :-
    ty_pronoun_gender(L, S),
    \+ memberchk(S, [grammatical, natural]).
ty_missing(L, bad(ty_inversion(L, J, JV))) :-
    ty_inversion(L, J, JV),
    \+ ( atom(J), atom(JV) ).
ty_missing(L, inversion) :-
    ty_question(L, _, _, invert(pronoun)),
    \+ ty_inversion(L, _, _).
ty_missing(L, bad(ty_wh_tonic(L, M, Ws))) :-
    ty_wh_tonic(L, M, Ws),
    \+ ( is_list(Ws), Ws \== [], ty_wh_word(L, M, _) ).
%% The gerund's row (since 1.137.0) is a tense form of no tense the
%% template's other rows ask for: ty_tense_form(L, gerund, any, pos, [ing]).
ty_missing(L, bad(ty_tense_form(L, T, N, P, Ws))) :-
    ty_tense_form(L, T, N, P, Ws),
    \+ ( ty_values(tense, Ts),
         (   nonvar(T), ( T = pass(T1) ; T = prog(T1) )
         ->  ( nonvar(T1), T = pass(_), T1 = prog(T0) -> true ; T0 = T1 ), ( T0 == gerund -> true ; memberchk(T0, Ts) )
         ;   T == gerund -> true
         ;   memberchk(T, Ts)
         ),
         ( N == any ; ty_values(agreement, As), memberchk(N, As) ),
         memberchk(P, [pos, neg]), is_list(Ws), Ws \== [] ).
%% A form rule (since 1.220.0): a tense and a number of the values, a
%% base form(T, N), its endings words, its test none or form(T2, N2)-E.
ty_missing(L, bad(ty_form_rule(L, T, N, B, From, To, Test))) :-
    ty_form_rule(L, T, N, B, From, To, Test),
    \+ ( atom(T), ty_values(agreement, As), memberchk(N, As),
         nonvar(B), B = form(BT, BN), atom(BT), memberchk(BN, As),
         atom(From), atom(To),
         (   Test == none -> true
         ;   nonvar(Test), Test = form(TT, TN)-E, atom(TT), memberchk(TN, As), atom(E)
         ) ).
ty_missing(L, bad(ty_clitic_after(L, J, Sw))) :-
    ty_clitic_after(L, J, Sw),
    \+ ( memberchk(J, [joined, stress, hyphen]), is_list(Sw),
         forall(member(X, Sw), ( nonvar(X), X = F-T, atom(F), atom(T) )), ty_clitic(L, o) ).
ty_missing(L, bad(ty_negative_article_roles(L, Rs))) :-
    ty_negative_article_roles(L, Rs),
    \+ ( is_list(Rs), Rs \== [], forall(member(R, Rs), memberchk(R, [s, o, p])),
         once(ty_negative_article(L, _, _, _, _)) ).
ty_missing(L, bad(ty_adjunct_front(L, K))) :-
    ty_adjunct_front(L, K), \+ memberchk(K, [v2, first]).
ty_missing(L, bad(ty_object_front(L, K))) :-
    ty_object_front(L, K), K \== v2.
ty_missing(L, bad(ty_and(L, Ws))) :-
    ty_and(L, Ws),
    \+ ( is_list(Ws), Ws \== [], forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_conjunction(L, K, Ws))) :-
    ty_conjunction(L, K, Ws),
    \+ ( memberchk(K, [or, but, rather, nor, either, if]), is_list(Ws), Ws \== [], forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_correlative(L, K, Ws))) :-
    ty_correlative(L, K, Ws),
    \+ ( memberchk(K, [nor, either]), ty_conjunction(L, K, _), is_list(Ws), Ws \== [], forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_exclamation(L, Ws))) :-
    ty_exclamation(L, Ws),
    \+ ( is_list(Ws), Ws \== [], forall(member(W, Ws), atom(W)) ).
ty_missing(L, bad(ty_adverb_ending(L, Ps))) :-
    ty_adverb_ending(L, Ps),
    \+ ( is_list(Ps), Ps \== [], forall(member(P, Ps), ( P = B-A, atom(B), atom(A), A \== '' )) ).
ty_missing(L, bad(ty_clause_comma(L, K))) :-
    ty_clause_comma(L, K),
    \+ memberchk(K, [and, or, but]).
ty_missing(L, bad(ty_negative_article_keeps(L))) :-
    ty_negative_article_keeps(L),
    \+ once(ty_negative_article(L, _, _, _, _)).
ty_missing(L, bad(ty_tense_like(L, Lv, T, T1))) :-
    ty_tense_like(L, Lv, T, T1),
    \+ ( memberchk(Lv, [clause, copula, any]),
         ty_values(tense, Ts), memberchk(T, Ts), memberchk(T1, Ts), T \== T1,
         \+ ( ty_tense_like(L, Lv2, T1, _), ( Lv2 == any ; Lv == any ; Lv2 == Lv ) ) ).
ty_missing(L, bad(ty_participle_ending(L, G, N, F, T))) :-
    ty_participle_ending(L, G, N, F, T),
    \+ ( atom(F), atom(T), memberchk(N, [sg, pl]) ).
ty_missing(L, bad(ty_participle_agrees(L, W))) :-
    ty_participle_agrees(L, W),
    W \== clitic.
ty_missing(L, bad(ty_class_tense_form(L, C, T, N, P, Ws))) :-
    ty_class_tense_form(L, C, T, N, P, Ws),
    \+ ( atom(C), ty_values(tense, Ts), memberchk(T, Ts),
         ( N == any ; ty_values(agreement, As), memberchk(N, As) ),
         memberchk(P, [pos, neg]), is_list(Ws), Ws \== [] ).
ty_missing(L, bad(ty_polite(L, N, K))) :-
    ty_polite(L, N, K),
    \+ ( memberchk(N, [sg, pl]),
         memberchk(K, [sg, pl, sg(1), sg(2), pl(1), pl(2)]) ).
ty_missing(L, bad(ty_split_place(L, P))) :-
    ty_split_place(L, P), P \== end.
ty_missing(L, bad(ty_verb_last(L, P))) :-
    ty_verb_last(L, P), P \== rel.
ty_missing(L, bad(ty_copula_negation(L, Ws, Pl))) :-
    ty_copula_negation(L, Ws, Pl),
    \+ ( is_list(Ws), Ws \== [],
         ( memberchk(Pl, [start, end]) ; Pl = before(X), memberchk(X, [s, c, p])
         ; Pl = after(X), memberchk(X, [s, c, p]) ) ).
ty_missing(L, bad(ty_case_after(L, Ws, C))) :-
    ty_case_after(L, Ws, C),
    \+ ( is_list(Ws), Ws \== [], atom(C), ty_adposition_words(L, Ws) ).
ty_missing(L, bad(ty_article_case(L, D, G, N, C, W))) :-
    ty_article_case(L, D, G, N, C, W),
    \+ ( ty_values(definiteness, Ds), memberchk(D, Ds), memberchk(N, [sg, pl, any]),
         ty_case_known(L, C), atom(W) ).
ty_missing(L, bad(ty_noun_case(L, M, C, N, W))) :-
    ty_noun_case(L, M, C, N, W),
    \+ ( ty_noun(L, M, _, _, _, _), memberchk(N, [sg, pl]), ty_case_known(L, C), atom(W) ).
ty_missing(L, bad(ty_adjective_ending(L, D, C, G, N, E))) :-
    ty_adjective_ending(L, D, C, G, N, E),
    \+ ( ty_declension(L, _, D), ( C == any ; ty_case_known(L, C) ),
         memberchk(N, [sg, pl, any]), atom(E) ).
ty_missing(L, declension(Def)) :-
    once(ty_adjective_ending(L, _, _, _, _, _)),
    member(Def, [def, indef, which, none]),
    ( Def == which -> once(ty_article(L, which, _, _, _)) ; true ),
    \+ ty_declension(L, Def, _).
ty_missing(L, case_article(Def, C)) :-
    once(ty_case(L, _, _)),
    member(Def, [def, indef]),
    once(ty_article_case(L, Def, _, _, _, _)),
    ty_case(L, _, C),
    \+ ty_article_case(L, Def, _, _, C, _).

%% A case some row of the language names.
ty_case_known(L, C) :- ( ty_case(L, _, C) ; ty_case_after(L, _, C) ), !.

ty_adposition_words(L, Ws) :- ( ty_adposition(L, _, Ws) ; ty_complement(L, _, Ws) ), !.

%% A sense of its own (ty_meaning_sense/2) English has a row to write.
ty_missing(english, sense_word(S)) :-
    ty_meaning_sense(S, _),
    \+ ty_noun(english, S, _, _, _, _).
ty_missing(L, polite(N)) :-
    once(( ty_pronoun(L, _, _, Cs), member(C, Cs), memberchk(polite, C) )),
    member(N, [sg, pl]),
    \+ ty_polite(L, N, _).
ty_missing(L, verb_class(V, C)) :-
    ty_verb_class(L, V, C),
    \+ ty_class_tense_form(L, C, _, _, _, _).
ty_missing(L, clitic_pronoun) :-
    ty_clitic(L, o),
    \+ ty_pronoun(L, o, _, _).
ty_missing(L, relative_possessive) :-
    ty_gap(L, poss, moves),
    \+ ty_relative_possessive(L, _, _).
ty_missing(L, relative_pronoun) :-
    ty_gap(L, pp, moves),
    \+ ty_relative_pronoun(L, _, _).
ty_missing(L, resumptive_pronoun) :-
    ty_gap(L, _, resumptive),
    \+ ty_resumptive(L, _, _).
ty_missing(L, bad(ty_mark(L, R, Pl, W, Cs))) :-
    ty_mark(L, R, Pl, W, Cs),
    \+ ( ty_values(role, Rs), memberchk(R, Rs),
         ty_values(place, Ps), memberchk(Pl, Ps),
         is_list(Cs) ).

%% A core tense of every verb; a further one of a verb that has a form of it.
ty_tense_asked(L, V, T) :-
    (   ty_values(core_tense, Cs), memberchk(T, Cs) -> true
    ;   once(ty_verb_form(L, V, T, _, pos, _))
    ).

%% A pronoun's condition: a list of its person, number and kind.
%% zero is the kind of the person no words name (pron(3, sg, zero), since
%% 1.86.0), whose possessive is a row since 1.115.0 (`one's'); one (since
%% 1.127.0) the kind of `oneself', a reflexive of any subject.
ty_pron_condition(C) :-
    is_list(C),
    forall(member(X, C), memberchk(X, [1, 2, 3, polite, sg, pl, m, f, n, zero, one])).

ty_question_rule(R) :- memberchk(R, [unchanged, front(all), front(first), invert(pronoun)]), !.
ty_question_rule(particle(W, P)) :- ( atom(W) ; is_list(W), W \== [] ), memberchk(P, [start, end]).

%% The clause and the noun phrase are every language's; the copula clause
%% and the adposition phrase only a language that has their words.
ty_level_used(_, clause).
ty_level_used(_, np).
ty_level_used(L, copula) :- once(ty_copula(L, _, _, _, _, _)).
ty_level_used(L, pp) :- once(ty_adposition(L, _, _)).
ty_level_used(L, rel) :- once(ty_relative(L, _, _, _)).

ty_verb_meaning(L, V) :- setof(V0, T^N^P^W^ty_verb(L, V0, T, N, P, W), Vs), member(V, Vs).
ty_adjective_meaning(L, A) :- setof(A0, G^N^W^ty_adjective(L, A0, G, N, W), As), member(A, As).
ty_gender(L, G) :- setof(G0, M^A^S^P^ty_noun(L, M, G0, A, S, P), Gs), member(G, Gs).

%% ---- reading and writing -------------------------------------------------------------

%% Reading undoes the writer's steps, each word back to the words it may
%% stand for -- a joined word split (`nell'acqua'), a contraction opened
%% (`nell'' is `in l''), a form taken back to its word (`l'' is `il' or
%% `la') -- parses those, and keeps a reading only where the writer writes
%% the very words read: `il avvocato', `a apple' and `in la casa' are not
%% read.
typology_read(L, Text, IR) :-
    typology_read(L, Text, IR, []).

%% WHERE THE GRAMMAR READS NOTHING (since 1.180.0) the answer is the IR
%% live mode saved for the text, reason_live_ir(L, Text, IR), in either
%% mode, and in live mode the model's, asked once (ty_live_answer/3).
%% A SAVED IR IS ASKED FIRST (since 1.186.0): live mode saves one only
%% for a text the grammar did not read, and the grammar can spend more
%% than 60 000 000 inferences before it fails on such a text (34 of the
%% 2 883 unread lines did, so their saved IRs were never reached). The
%% question costs a language with no saved IR one inference a read
%% (reason_live_ir(L, _, _)); the type checks are tests in place, cheaper
%% than must_be/2, and raise its errors.
%% A READ BEGINS WITH NO ADPOSITION LEFT AFTER A PASSIVE (since 1.195.0):
%% the writer sets '$ty_strand' on for the words it writes to read back
%% (ty_pass_body/4), and nothing set it off, so every read after a write
%% of pp(Prep, strand) in the same process read a passive only with an
%% adposition left after it (`The pass was fumbled.' read nothing after
%% `This money had been queerly come by.' was written). A read finds the
%% adposition by its own chance (ty_strand_chance/2).
typology_read(L, Text, IR, Topics) :-
    ( atom(L) -> true ; must_be(atom, L) ),
    ( is_list(Topics) -> true ; must_be(list, Topics) ),
    b_setval('$ty_strand', off),
    ty_cgap_text(L, Text),
    (   reason_live_ir(L, _, _), ty_live_key(Text, S), reason_live_ir(L, S, IR0)
    ->  IR = IR0
    ;   reason_live_refused(L, _, _, _)
    ->  (   ty_read_static(L, Text, IR, Topics), \+ ty_live_refused(L, Text, IR)
        *-> true
        ;   ty_live_answer(L, Text, IR)
        )
    ;   ty_read_static(L, Text, IR, Topics)
    *-> true
    ;   ty_live_answer(L, Text, IR)
    ).

%% A READING A READER OF MEANING REFUSED IS NONE (since 1.190.0): a
%% reading of the grammar that is a variant of an IR refused for the text
%% (reason_live_refused/4, tools/logic/meaning.pl's verdict) is passed by,
%% and the grammar's next reading, if any, is the text's. Asked only in a
%% language with a refused IR: a language with none pays one inference a
%% read, as for a saved IR. Since 1.201.0 a second person's number is no
%% part of the reading (ty_you_fold/2): the text does not say it, so a
%% refused command of `you' singular refuses the command of `you' plural,
%% which the grammar's next reading was (`Bracket bookshelves.').
ty_live_refused(L, Text, IR) :-
    ty_live_key(Text, S),
    reason_live_refused(L, S, R, _),
    (   R =@= IR -> true
    ;   ty_you_fold(R, R1), ty_you_fold(IR, IR1), R1 =@= IR1
    ), !.

ty_you_fold(T, T) :- var(T), !.
ty_you_fold(pron(2, _, _), pron(2, _, _)) :- !.
ty_you_fold(T, T1) :-
    compound(T), !,
    T =.. [F|As], maplist(ty_you_fold, As, As1), T1 =.. [F|As1].
ty_you_fold(T, T).

ty_read_static(L, Text, IR, Topics) :-
    ty_dash_split(Text, T1, T2), !,
    ty_read_static(L, T1, IR1, Topics),
    ty_read_static(L, T2, IR2, Topics),
    IR = dash(IR1, IR2).
ty_read_static(L, Text, IR, Topics) :-
    ty_read_one(L, Text, IR, Topics).

%% The saved IR of a text, or in live mode the model's (library(reasoning/
%% live)'s reason_live_typology/2, which saves it, or saves that it gave
%% none, so a text is asked once); where the rows the model gave made the
%% grammar read the text, the grammar's reading. The text is its atom,
%% trimmed.
ty_live_answer(L, Text, IR) :-
    ty_live_key(Text, S),
    (   reason_live_ir(L, S, IR0)
    ->  IR = IR0
    ;   rv_live([]),
        \+ reason_live_asked(L, S, _),
        use_module(library(reasoning/live)),
        reason_live_typology(L, [S]),
        (   reason_live_ir(L, S, IR0)
        ->  IR = IR0
        ;   reason_live_asked(L, S, live(rows, _, _, _)),
            ty_read_static(L, S, IR, [])
        )
    ).

ty_live_key(Text, S) :-
    catch(text_to_string(Text, S0), _, fail),
    split_string(S0, "", " \t\n", [S1]),
    atom_string(S, S1).

%% AN INTERJECTION (since 1.160.0), the word of a ty_interjection(L,
%% Meaning, Word) row first and a comma after it, before a sentence that
%% reads on its own: intj(Meaning, IR) (`Oh, that happened eons ago.').
%% Writing, the sentence after it has no capital the writer gave it.
%% Reading, the last chance of a text that reads nothing else
%% (ty_read_one/4), a table by the text's first letter ('$ty_intj'/4, the
%% row's word, its comma and a space, with a capital and without): the
%% table asked of every text cost Italian's round trips 11 424 inferences
%% more, seven a read, and a test of a comma first 4 896, three a round
%% trip.
ty_intj_split(L, Text, M, T2) :-
    sub_atom(Text, _, 2, _, ', '),
    sub_atom(Text, 0, 1, _, C), '$ty_intj'(L, C, P, M),
    atom_concat(P, T2, Text), T2 \== ''.

%% AN INTERJECTION ALONE (since 1.210.0), a row's words and the end mark
%% alone, intj(Meaning, none) (`What the devil.'), written so.
ty_intj_alone(L, Text, M) :-
    sub_atom(Text, _, 1, 0, E), memberchk(E, ['.', '!']),
    sub_atom(Text, 0, _, 1, W0), downcase_atom(W0, W),
    ty_interjection(L, M, W), !.

%% A CONJUNCTION FIRST (since 1.174.0), the one word of ty_and(L, Words)
%% or of a ty_conjunction(L, Kind, Words) row of but or or, then a space,
%% before a sentence that reads on its own: lead(Kind, IR) (`But there is
%% no choice.', `And in softness almost beyond hearing.'), the sentence
%% given a capital where the language writes one. The chance after the
%% interjection's, the last of a text that reads nothing else, so a text
%% that reads with the word inside it reads so. Writing, the conjunction's
%% word with a capital, then the sentence with none the writer gave it.
ty_lead_split(L, Text, K, T2) :-
    sub_atom(Text, B, 1, _, ' '), !,
    sub_atom(Text, 0, B, _, W0), downcase_atom(W0, W),
    (   ty_and(L, [W]) -> K = and
    ;   ty_conjunction(L, K, [W]), memberchk(K, [but, or])
    ), !,
    B1 is B + 1, sub_atom(Text, B1, _, 0, R),
    sub_atom(R, 0, 1, _, C0), upcase_atom(C0, C), sub_atom(R, 1, _, 0, RR),
    atom_concat(C, RR, T2), T2 \== ''.

%% The last chances of ty_read_one/4, a predicate of their own (since
%% 1.174.0: in the clause, the conjunction's passed a row's page): an
%% interjection first, then a conjunction first.
ty_read_first_word(L, Text, Topics, IR1) :-
    (   ty_intj_split(L, Text, M, T2),
        typology_read(L, T2, IR2, Topics),
        IR1 = '$ty_out'(intj(M, IR2))
    *-> true
    ;   ty_intj_alone(L, Text, M)
    ->  IR1 = '$ty_out'(intj(M, none))
    ;   ty_lead_split(L, Text, K, T2),
        typology_read(L, T2, IR2, Topics),
        IR1 = '$ty_out'(lead(K, IR2))
    ).

ty_lead_word(L, K, W) :-
    (   K == and -> once(ty_and(L, Ws)) ; once(ty_conjunction(L, K, Ws)) ),
    atomic_list_concat(Ws, ' ', W).

%% TWO HYPHENS, A DASH (since 1.129.0), join two sentences of one text: the
%% words before the dash a sentence of their own, a statement, and the
%% words after it a sentence with the text's end mark, dash(IR1, IR2)
%% (`Stay a bit longer--the day is still young.', `That intangible
%% thing--the soul.'). Each part reads as it would alone; writing, the
%% first part has no full stop and the second no capital the writer gave
%% it, the dash with no space either side.
ty_dash_split(Text, T1, T2) :-
    sub_atom(Text, _, 2, _, '--'), !,
    atom_string(A, Text),
    sub_atom(A, B, 2, After, '--'), !,
    sub_atom(A, 0, B, _, P10),
    B2 is B + 2,
    sub_atom(A, B2, After, 0, P20),
    split_string(P10, "", " ", [S1]), atom_string(P1, S1),
    split_string(P20, "", " ", [S2]), atom_string(P2, S2),
    P1 \== '', P2 \== '',
    \+ sub_atom(P2, 0, 1, _, '-'),
    atom_concat(P1, '.', T1),
    T2 = P2.

%% A HYPHENATED WORD NO TABLE HAS (since 1.129.0), in a language with the
%% row ty_hyphen_word(L, last), has the class of its last part, and rows
%% made for it the first time a text has it or an IR has its meaning
%% ('$ty_hyph_done'/2), so that it reads and writes as a word of the
%% tables: an adjective, its meaning the word, where the last part is an
%% adjective's word (`non-violent'), a participle (`well-wired',
%% `lesser-known'), a word of -ed or -d after a noun's or a verb's
%% (`short-necked', `broad-nibbed', `rough-edged') or a verb's word of
%% -ing (`current-carrying', `Severe-looking'); a noun where the last part
%% is a noun's word, its forms the last part's after the parts before it,
%% its gender and animacy the last part's (`fortune-teller', plural
%% `fortune-tellers', a person; `five-speed', `income-tax'); both where
%% both hold, and a word of -ing is a noun too, a gerund's (`story-telling',
%% `heel-clicking'). Each part is letters; a part with a capital first
%% (`Atlanta-based', `African-American') makes the rows of the word
%% lowered and a ty_capital/3 row, so that the word reads as the lowered
%% one and is written with its capitals, as `American' is.
ty_hyph_each([], _, []).
ty_hyph_each([W0|Ws0], L, [W|Ws]) :-
    (   atom(W0), sub_atom(W0, _, 1, _, '-')
    ->  (   ty_az_word(W0) -> ty_hyph_word(L, W0), W = W0
        ;   ty_capital(L, W1, W0) -> W = W1
        ;   ty_hyph_capital(W0), downcase_atom(W0, Wl), ty_az_word(Wl),
            \+ '$ty_hyph_done'(L, Wl), \+ ty_hyph_known(L, Wl),
            ty_hyph_word(L, Wl), ty_hyph_known(L, Wl)
        ->  ty_local(assertz(ty_capital(L, Wl, W0))), W = Wl
        ;   W = W0
        )
    ;   W = W0
    ),
    ty_hyph_each(Ws0, L, Ws).

%% Each part a letter, a capital or not, and letters after it.
ty_hyph_capital(W) :-
    atomic_list_concat(Ps, '-', W),
    forall(member(P, Ps), ( atom_codes(P, [C|Cs]), ( ty_az_code(C) ; C >= 0'A, C =< 0'Z ), atom_codes(R, Cs), ( R == '' -> true ; ty_az_word(R) ) )).

ty_hyph_word(L, W) :-
    (   '$ty_hyph_done'(L, W) -> true
    ;   ty_local(ty_hyph_add(L, W))
    ).

ty_hyph_add(L, W) :-
    assertz('$ty_hyph_done'(L, W)),
    (   ty_az_word(W),
        atomic_list_concat(Ps, '-', W), Ps = [_, _|_],
        \+ memberchk('', Ps),
        \+ ty_hyph_known(L, W)
    ->  append(Hs, [Last], Ps),
        atomic_list_concat(Hs, '-', Head),
        (   ty_hyph_adjective(L, Last) -> assertz(ty_adjective(L, W, any, any, W)), nb_setval('$ty_hyph_new', yes) ; true ),
        (   once(( ty_noun(L, _, G, A, Last, LP), LS = Last
                 ; ty_noun(L, _, G, A, LS, Last), atom(LS), LP = Last )),
            atom(LS), atom(LP)
        ->  atomic_list_concat([Head, '-', LS], Sg),
            atomic_list_concat([Head, '-', LP], Pl),
            (   ty_noun(L, Sg, _, _, _, _) -> true ; assertz(ty_noun(L, Sg, G, A, Sg, Pl)), nb_setval('$ty_hyph_new', yes) )
        ;   atom_concat(_, ing, Last), once(ty_ing_word(L, _, Last))
        ->  atom_concat(W, s, Pl),
            assertz(ty_noun(L, W, none, unknown, W, Pl)), nb_setval('$ty_hyph_new', yes)
        ;   true
        )
    ;   true
    ).

ty_hyph_known(L, W) :-
    (   member(C, [noun, adjective, verb, adverb, adposition]), ty_word_class(L, C, W) -> true
    ;   ty_noun(L, W, _, _, _, _) -> true
    ;   once(ty_adjective(L, W, _, _, _))
    ).

ty_hyph_adjective(L, Last) :-
    (   once(ty_adjective(L, _, _, _, Last)) -> true
    ;   once(ty_participle_word(L, _, Last)) -> true
    ;   atom_concat(S, ed, Last), ty_hyph_ed_stem(L, S) -> true
    ;   atom_concat(S, d, Last), atom_concat(_, e, S), ty_hyph_stem(L, S) -> true
    ;   atom_concat(_, ing, Last), once(ty_ing_word(L, _, Last))
    ).

ty_hyph_ed_stem(L, S) :-
    (   ty_hyph_stem(L, S) -> true
    ;   atom_codes(S, Cs), append(F, [C, C], Cs), F \== [], append(F, [C], Bs), atom_codes(B, Bs), ty_hyph_stem(L, B)
    ).

ty_hyph_stem(L, S) :- ( ty_word_class(L, noun, S) -> true ; ty_word_class(L, verb, S) ).

%% The hyphenated meanings of an IR, writing: each atom with a hyphen.
ty_hyph_ir(L, X) :-
    (   atom(X) -> ( sub_atom(X, _, 1, _, '-') -> ty_hyph_word(L, X) ; true )
    ;   compound(X) -> X =.. [_|As], ty_hyph_ir_args(As, L)
    ;   true
    ).

ty_hyph_ir_args([], _).
ty_hyph_ir_args([X|Xs], L) :- ty_hyph_ir(L, X), ty_hyph_ir_args(Xs, L).

ty_read_one(L, Text, IR, Topics) :-
    ty_surface_written(Text, Mood, Open, Close, Written),
    ty_marks_fit(L, Mood, Open, Close),
    ty_surface_lower(Written, Lowered0),
    (   '$ty_hyph_made'(L), sub_atom(Text, _, 1, _, '-') -> ty_hyph_each(Lowered0, L, Lowered) ; Lowered = Lowered0 ),
    (   '$ty_gradey'(L, Y), memberchk(Y, Lowered),
        once(ty_grade_join(L, Lowered, Written, LoweredG, WrittenG, M, J))
    ->  (   ty_pw_rows(L, [adverb-M-J], ty_read_one_words(L, Text, Mood, WrittenG, LoweredG, Topics, IR)),
            ty_pw_used([adverb-M-J], IR)
        *-> true
        ;   ty_read_one_words(L, Text, Mood, Written, Lowered, Topics, IR)
        )
    ;   ty_read_one_words(L, Text, Mood, Written, Lowered, Topics, IR)
    ).

%% The words of a sentence read, each chance in its turn.
ty_read_one_words(L, Text, Mood, Written, Lowered, Topics, IR) :-
    ( ty_recip_in(L, Lowered) -> Rc = yes ; Rc = no ),
    (   ty_redup_chance(L, Written, Lowered, Written0, Lowered0b, Js0),
        ty_pw_rows(L, Js0, ty_read_words(L, Text, Written0, Lowered0b, Topics, Mood, IR1)),
        ty_pw_used(Js0, IR1)
    *-> true
    ;   ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        ty_meas_ok(IR1, L)
    *-> true
    ;   ty_nadp_chance(L, Lowered, NMs, One),
        ty_nadp_read(L, NMs, One, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_nadp_used(NMs, One, IR1)
    *-> true
    ;   ty_dbl_text(L, Text, Lowered, Text1),
        ty_read_one(L, Text1, IR2, Topics),
        IR1 = '$ty_out'(IR2)
    *-> true
    ;   ty_fpp_chance(L, Mood, Written, Lowered, Pl, WrittenM, LoweredM),
        once(ty_fpp_read(L, Text, WrittenM, LoweredM, Topics, Mood, IR1)),
        ty_fpp_fits(L, Pl, IR1)
    *-> true
    ;   ty_surface_kept(Written, Kept), Kept \== Lowered,
        ty_read_words(L, Text, Written, Kept, Topics, Mood, IR1)
    *-> true
    ;   ty_surface_small(L, Lowered, Small), Small \== Lowered,
        ty_read_words(L, Text, Written, Small, Topics, Mood, IR1)
    *-> true
    ;   ty_cins_chance(L, Written, Lowered, WrittenI, LoweredI),
        ty_read_words(L, Text, WrittenI, LoweredI, Topics, Mood, IR1)
    *-> true
    ;   ty_ger_chance(L, Lowered),
        b_setval('$ty_ger', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_ger', off)
    *-> true
    ;   ty_cmd_chance(L, Mood, Lowered, W),
        ty_cmd_rows(L, W, ty_cmd_read(L, Text, Written, Lowered, Topics, Mood, IR1))
    *-> true
    ;   ty_time_lower(L, Lowered, LoweredT),
        ty_time_chance(L, LoweredT),
        b_setval('$ty_time', on),
        ( member(MW, LoweredT), atom(MW), '$ty_measw'(MW, L, _) -> b_setval('$ty_meas', on) ; b_setval('$ty_meas', off) ),
        ty_time_read(L, Text, Written, LoweredT, Topics, Mood, IR1),
        b_setval('$ty_time', off), b_setval('$ty_meas', off), b_setval('$ty_ger', off)
    *-> true
    ;   ty_massa_read(L, Text, Written, Lowered, Topics, Mood, IR1)
    *-> true
    ;   ty_ingn_chance(L, Lowered, Ns),
        ty_ingn_rows(L, Ns, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        \+ ty_ingn_stray(Ns, IR1)
    *-> true
    ;   ty_float_chance(L, Lowered, I, K, Moved),
        ty_read_words(L, Text, Moved, Moved, Topics, Mood, IR1),
        ty_float_fits(L, Lowered, I, K, IR1)
    *-> true
    ;   ty_moved_read(L, Text, Lowered, Topics, Mood, IR1)
    *-> true
    ;   ty_wnn_chance(L, Lowered, Ns),
        %% an infinitive as a subject here too (since 1.198.0: `To ask at
        %% that particular time was the ultimate in bad taste.')
        ( Lowered = [IW|_], atom(IW), '$ty_infm1'(IW, L, _) -> b_setval('$ty_ger', on) ; true ),
        ty_ingn_rows(L, Ns, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        b_setval('$ty_ger', off),
        \+ ty_ingn_stray(Ns, IR1)
    *-> true
    ;   ty_pvc_read(row, L, Text, Written, Lowered, Topics, Mood, IR1)
    *-> true
    ;   ty_deny_chance(L, Lowered),
        ty_deny_on(ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_ir_denies(L, IR1)
    *-> true
    ;   ty_adjname_chance(L, Written),
        ty_adjname_on(( ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)
                      *-> true
                      ;   ty_surface_small(L, Lowered, Small1), Small1 \== Lowered,
                          ty_read_words(L, Text, Written, Small1, Topics, Mood, IR1) )),
        ty_ir_adjname(IR1)
    *-> true
    ;   ty_padj_chance(L, Lowered, As),
        ty_padj_rows(L, As, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_padj_used(As, IR1)
    *-> true
    ;   ty_cfront_chance(L, Written, Lowered, W, Written1, Lowered1),
        ty_read_massa_too(L, Text, Written1, Lowered1, Topics, Mood, IR0),
        ty_cfront_grade(L, W, IR0, IR1)
    *-> true
    ;   ty_cfront_pw_chance(L, Written, Lowered, Wp, Jp, Written1, Lowered1),
        ty_pw_rows(L, [adverb-Wp-Jp], ( ty_read_massa_too(L, Text, Written1, Lowered1, Topics, Mood, IR0),
                                         ty_cfront_grade(L, Wp, IR0, IR1) ))
    *-> true
    ;   ty_aadv_chance(L, Lowered, W),
        ty_aadv_rows(L, W, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_aadv_used(W, IR1)
    *-> true
    ;   ty_cback_chance(L, Written, Lowered, M, Written1, Lowered1),
        ty_cback_read(L, Text, Written1, Lowered1, Topics, Mood, IR0),
        ty_cback_grade(M, IR0, IR1)
    *-> true
    ;   ty_ppadv_chance(L, Written, Lowered, M, A, Written1, Lowered1),
        ty_read_words(L, Text, Written1, Lowered1, Topics, Mood, IR0),
        ty_ppadv_put(L, M, A, IR0, IR1)
    *-> true
    ;   ty_pw_chance_again(L, Written, Lowered, Written2, Lowered2, Js),
        ty_pw_rows(L, Js, ty_read_words(L, Text, Written2, Lowered2, Topics, Mood, IR1)),
        ty_pw_used(Js, IR1)
    *-> true
    ;   ty_ingrel_chance(L, Lowered),
        b_setval('$ty_ingrel', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        \+ ty_ingrel_bad(IR1),
        b_setval('$ty_ingrel', off)
    *-> true
    ;   ty_zrel_chance(L, Lowered),
        b_setval('$ty_zrel', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_zrel', off)
    *-> true
    ;   ty_itinf_chance(L, Lowered),
        b_setval('$ty_itinf', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_itinf', off)
    *-> true
    ;   ty_acomma_chance(L, Lowered, Lowered1),
        ty_read_words(L, Text, Written, Lowered1, Topics, Mood, IR1)
    *-> true
    ;   ty_dep_chance(L, Lowered),
        b_setval('$ty_dep', on),
        ( ty_ger_chance(L, Lowered) -> b_setval('$ty_ger', on) ; true ),
        (   ty_dep_aadv(L, Lowered, AW)
        ->  ty_aadv_rows(L, AW, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1))
        ;   ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)
        ),
        b_setval('$ty_dep', off), b_setval('$ty_ger', off)
    *-> true
    ;   ty_gcomma_chance(L, Written, Lowered, WrittenG, LoweredG),
        b_setval('$ty_dep', on), b_setval('$ty_ger', on),
        ty_read_words(L, Text, WrittenG, LoweredG, Topics, Mood, IR1),
        b_setval('$ty_dep', off), b_setval('$ty_ger', off),
        IR1 = dep(_, _)
    *-> true
    ;   ty_binf_chance(L, Lowered),
        b_setval('$ty_binf', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_binf', off)
    *-> true
    ;   ty_cand_chance(L, Lowered),
        b_setval('$ty_cand', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        \+ ty_neg_jpred(IR1),
        b_setval('$ty_cand', off)
    *-> true
    ;   ty_strand_chance(L, Lowered),
        b_setval('$ty_strand', on),
        ( ty_ger_chance(L, Lowered) -> b_setval('$ty_ger', on) ; true ),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_strand', off), b_setval('$ty_ger', off)
    *-> true
    ;   ty_cmdv_chance(L, Lowered, CW),
        ty_cmd_rows(L, CW, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        nonvar(IR1), ( IR1 = clause(CW, present, _, _, _) ; IR1 = clause(CW, present, _, _, _, _) )
    *-> true
    ;   ty_rvf_chance(L, Lowered, RB),
        ty_rvf_rows(L, RB, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_ir_verb_in(RB, IR1),
        \+ ty_rvf_stray(L, IR1)
    *-> true
    ;   ty_late_phrasal(L, Text, Written, Lowered, Topics, Mood, IR1)
    *-> true
    ;   ty_suba_chance(L, Lowered),
        b_setval('$ty_suba', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_suba', off),
        nonvar(IR1), IR1 = sub(_, none, _)
    *-> true
    ;   ty_ncl_chance(L, Lowered),
        b_setval('$ty_ncl', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_ncl', off)
    *-> true
    ;   ty_zadv_chance(L, Lowered, ZM),
        b_setval('$ty_zadv', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1),
        b_setval('$ty_zadv', off),
        ty_zadv_used(IR1, ZM)
    *-> true
    ;   ty_cadv_chance(L, Written, Lowered, Written1, Lowered1),
        ty_read_words(L, Text, Written1, Lowered1, Topics, Mood, IR1)
    *-> true
    ;   ty_ocadv_chance(L, Written, Lowered, M, Written1, Lowered1),
        ty_read_words(L, Text, Written1, Lowered1, Topics, Mood, IR0),
        ty_ocadv_put(M, IR0, IR1)
    *-> true
    ;   \+ nb_current('$ty_madv', on),
        ty_madv_read(L, Text, Lowered, Topics, IR2),
        IR1 = '$ty_out'(IR2)
    *-> true
    ;   ty_fadv_chance(L, Lowered, M4, A4),
        ty_read_words(L, Text, M4, M4, Topics, Mood, IR1),
        ty_term_has(IR1, adv(A4))
    *-> true
    ;   ty_ladp_chance(L, Lowered, LMs),
        ty_ladp_rows(L, LMs, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1)),
        ty_ladp_used(LMs, IR1)
    *-> true
    ;   ty_read_first_word(L, Text, Topics, IR1)
    ),
    ( Rc == yes -> ty_ir_has_recip(IR1) ; true ),
    ty_ir_out(IR1, IR).

%% THE CHANCE OF A LATE ADPOSITION (since 1.203.0), the last: an adverb's
%% word the template's ty_adjective_list(L, late_adposition, Words) names
%% (English `up', `past' and `round') is an adposition of its own meaning
%% where the words read nothing else, and the reading is kept only where
%% it holds the adposition phrase: `The haul up the hill went very
%% slowly.' np_pp(np(haul, sg, def, []), pp(up, np(hill, sg, def, []))),
%% `Worked their arduous way up the mining valley.', `He lives high up the
%% river.', `The shot buzzed past his ear.', `She placed her arms round
%% him.' (`the past week', `in the past', `He came round.' read as they
%% did). A row of `up' read
%% everywhere doubled the inferences of `The unknown word turned up over
%% and over again in the text.' and read phrasal verbs wrong (1.201.0). Not
%% where the word before it is the text's first (`Dummy up the books.' is
%% a command of the verb dummy_up), a noun of measure (`two doors up the
%% street' read `two doors' as live's object), or a verb's word with a
%% phrasal row of the adposition's word, unless an article stands before
%% it (`put up the circus', `points up the horror', `keeping up the
%% production'; but `The pull up the hill'), or before a word in -ing
%% (`he ended up losing money' read `losing' as money's adjective). The writer writes an IR with
%% such a phrase with the same rows (ty_ir_ladp/3), and level 2 asks
%% typology_meaning/3, which answers for it.
%% Since 1.226.0 a late adposition of several words is its meaning's parts
%% (divided_by is `divided by'), and one of the template's
%% ty_adjective_list(L, number_adposition, Ms) stands only between two
%% number's words, the text's first word too (`Two times three is six.'
%% copula(present, pos, np_pp(np(two, sg, mass, []), pp(times, np(three,
%% sg, mass, []))), np(six, sg, mass, [])), `Ten divided by two is
%% five.'): `three times a day' and `divided by the river' read as they
%% did. Under its rows a number's word is a noun before its first word
%% ('$ty_nadpf'/2, ty_number_noun_ok//2).
ty_late_adp(L, M) :-
    ty_adjective_list(L, late_adposition, Ms), is_list(Ms), memberchk(M, Ms).

ty_ladp_chance(L, Lowered, Ms) :-
    ty_adjective_list(L, late_adposition, Ms0), is_list(Ms0),
    findall(M, ( member(M, Ms0), \+ ty_number_adp(L, M), once(ty_ladp_at(L, Lowered, M)) ), Ms),
    Ms \== [].

%% The number adpositions' chance (since 1.226.0) is the first after the
%% plain read: their words between two number's words read nothing else,
%% and as the last chance `What is two plus three times four?' cost 4.2
%% million inferences.
%% Since 1.227.0 `one' is a number's word there too: where it stands next
%% to an arithmetic word (minus, plus, equals, times, divided by), the
%% chance gives `one' a noun's row for the read (ty_ingn_rows/3, the
%% WordNet noun's chance's) and makes it a number's noun ('$ty_num_one'):
%% `What is one plus two?', `Four minus three equals one.'. `One of the
%% boys left.', `They left one by one.' and `He is the one.' read as they
%% did. A reading is kept where it holds a number adposition's phrase or
%% one as a number, np(one, sg, mass, []).
ty_nadp_chance(L, Lowered, Ms, One) :-
    ty_adjective_list(L, number_adposition, Ms0), is_list(Ms0),
    findall(M, ( member(M, Ms0), once(ty_ladp_at(L, Lowered, M)) ), Ms),
    ( ty_number_one_at(Lowered) -> One = yes ; One = no ),
    ( Ms \== [] -> true ; One == yes ).

ty_number_one_at(Ws) :-
    append(_, [W1, W2|R], Ws),
    (   W1 == one -> memberchk(W2, [minus, plus, equals, times, divided])
    ;   W2 == one -> memberchk(W1, [minus, plus, equals, times])
    ;   W1 == divided, W2 == by, R = [one|_]
    ), !.

%% A number's word, `one' too (the number chance's).
ty_number_word(W) :- ( ty_number_noun(W) -> true ; W == one ).

ty_nadp_read(L, Ms, One, G) :-
    (   One == yes
    ->  b_setval('$ty_num_one', on),
        ty_ladp_rows(L, Ms, ty_ingn_rows(L, [one], G)),
        b_setval('$ty_num_one', off)
    ;   ty_ladp_rows(L, Ms, G)
    ).

ty_nadp_used(Ms, One, IR) :-
    (   Ms \== [], ty_ladp_used(Ms, IR) -> true
    ;   One == yes, ty_term_has(IR, np(one, sg, mass, []))
    ).

%% Writing, the number adpositions an IR holds where no row has them, and
%% `one' as a number.
ty_ir_nadp(L, IR, Ms, One) :-
    ty_adjective_list(L, number_adposition, Ms0), is_list(Ms0),
    findall(M, ( member(M, Ms0), \+ ty_adposition(L, M, _), ty_ladp_in(IR, M) ), Ms),
    ( ty_term_has(IR, np(one, sg, mass, [])) -> One = yes ; One = no ),
    ( Ms \== [] -> true ; One == yes ).

ty_ladp_at(L, Lowered, M) :-
    ty_ladp_words(M, Ws),
    append(Pre, [B|Rest], Lowered), atom(B), append(Ws, Post, Rest),
    (   ty_number_adp(L, M)
    ->  ty_number_word(B), Post = [N1|_], atom(N1), ty_number_word(N1)
    ;   Pre = [_|_],
        \+ ( Post = [N1|_], atom(N1), atom_concat(_, ing, N1) ),
        \+ ty_ladp_measure(L, B),
        \+ ty_ladp_phrasal(L, Pre, B, M)
    ).

ty_ladp_words(M, Ws) :- atomic_list_concat(Ws, '_', M).

ty_number_adp(L, M) :-
    ty_adjective_list(L, number_adposition, Ms), is_list(Ms), memberchk(M, Ms).

ty_ladp_measure(L, B) :-
    ty_noun_list(L, measure, Ns), is_list(Ns),
    ty_class_meaning(L, noun, B, N), memberchk(N, Ns), !.

ty_ladp_phrasal(L, Pre, B, M) :-
    last(Pre, P0), \+ ( atom(P0), once(ty_article(L, _, _, _, P0)) ),
    ( ty_class_meaning(L, verb, B, V) ; ty_ing_word(L, V, B) ),
    ty_phrasal(L, _, V, M, _), !.

ty_ladp_rows(L, Ms, G) :-
    setup_call_cleanup(ty_local(forall(member(M, Ms), ty_ladp_row(L, M, assertz))), G,
                       ty_local(forall(member(M, Ms), ty_ladp_row(L, M, retract)))).

ty_ladp_row(L, M, assertz) :-
    ty_ladp_words(M, Ws), Ws = [F|_],
    assertz(ty_adposition(L, M, Ws)),
    forall(member(W, Ws), assertz('$ty_adpw'(W, L, M))),
    ( '$ty_adpf'(F, L) -> true ; assertz('$ty_adpf'(F, L)), assertz('$ty_ladpf'(F, L)) ),
    ( ty_number_adp(L, M) -> assertz('$ty_nadpf'(F, L)) ; true ).
ty_ladp_row(L, M, retract) :-
    ty_ladp_words(M, Ws), Ws = [F|_],
    ignore(retract(ty_adposition(L, M, Ws))),
    forall(member(W, Ws), ignore(retract('$ty_adpw'(W, L, M)))),
    ( retract('$ty_ladpf'(F, L)) -> ignore(retract('$ty_adpf'(F, L))) ; true ),
    ignore(retract('$ty_nadpf'(F, L))).

ty_ladp_used(Ms, IR) :- member(M, Ms), ty_ladp_in(IR, M), !.

ty_ladp_in(T, M) :-
    compound(T),
    (   T = pp(P, _), P == M -> true
    ;   arg(_, T, A), ty_ladp_in(A, M)
    ), !.

%% The late adpositions of an IR (the writer's), where no row has them.
ty_ir_ladp(L, IR, Ms) :-
    ty_adjective_list(L, late_adposition, Ms0), is_list(Ms0),
    findall(M, ( member(M, Ms0), \+ ty_adposition(L, M, _), ty_ladp_in(IR, M) ), Ms),
    Ms \== [].

%% THE CHANCE OF AN ADPOSITION PHRASE FIRST (since 1.162.0), the first: in
%% a language that reads an adjunct before the subject (ty_adjunct_front(L,
%% first)), where a statement's words read nothing else and its first
%% words read as an adposition phrase (a comma after it or not), the words
%% after it are read with the phrase put after them, the longest phrase
%% first, and the reading is kept only where the clause has a subject and
%% the phrase is its last adjunct, or the top of a copula's predicate:
%% one adjective's phrase, a noun phrase's, or one an adverb grades (`After
%% the Civil War he was a free man.' is copula(past, pos, pron(3, sg, m),
%% np_pp(np(man, sg, indef, [free]), pp(after, name('the Civil War')))),
%% written `He was a free man after the Civil War.'; `After that day she
%% never trusted him again.'). Anywhere deeper the phrase is no front
%% adjunct (`In the circumstances it was expedient to express loyalty.'
%% stays unread, the phrase read as a noun's in the infinitive). The words
%% moved are read plainly, and with the gerund's chance (`In the ninth
%% century the Vikings began raiding the Anglo-Saxons in Britain.'), the
%% first reading alone, as the words written are read back: each reading
%% asked, `With an hour's start he will be hard to catch.' took 1.7
%% billion inferences. Tried
%% first, right after the plain read: last, a line of a name (`After the
%% Civil War ...') had cost the other chances 3.6 million inferences before
%% it, and passed typology_coverage/4's limit.
ty_fpp_chance(L, Mood, Written, Lowered, Pl, WrittenM, LoweredM) :-
    Mood == statement,
    ty_adjunct_front(L, first),
    Lowered = [W1|_], atom(W1), once(ty_adposition(L, _, [W1|_])),
    length(Lowered, N), Max is N - 2, Max >= 2,
    between(2, Max, K0), K is Max + 2 - K0,
    length(Pl0, K), append(Pl0, RestL, Lowered),
    length(Pw0, K), append(Pw0, RestW, Written),
    \+ ( append(_, [X, _|_], Pl0), atom(X), sub_atom(X, _, 1, 0, ',') ),
    ty_fpp_comma(Pl0, Pl),
    Pw0 = [_|PwT0], ty_fpp_comma(PwT0, PwT),
    last(Pl, E), last(Pw0, EW0), ty_fpp_end(L, E, EW0),
    RestL = [R1|_], RestW = [RW1|_], ty_fpp_start(L, R1, RW1),
    append(RestL, Pl, LoweredM),
    append(RestW, [W1|PwT], WrittenM).

%% Where the phrase may end: a noun's or a pronoun's word, or a word with a
%% capital (a name's); and where the clause after it may begin: a subject
%% pronoun's word, an article's, a possessive pronoun's, or a capital's.
%% A word test, as an adposition phrase read outside a parse may not end
%% (`with an hour's' read as one did not in 20 million inferences).
ty_fpp_end(L, E, EW0) :-
    atom(E),
    (   ty_table_word(L, E) -> true
    ;   ( atom_concat(EW, ',', EW0) -> true ; EW = EW0 ), ty_fpp_capital(EW)
    ).

ty_fpp_start(L, R, RW) :-
    atom(R),
    (   ty_pronoun(L, s, [R], _) -> true
    ;   ty_word_class(L, article, R) -> true
    ;   ty_possessive_pronoun(L, [R], _, _) -> true
    ;   ty_fpp_capital(RW)
    ).

ty_fpp_capital(W) :- atom(W), sub_atom(W, 0, 1, _, C), C \== '', upcase_atom(C, C), downcase_atom(C, D), D \== C.

ty_fpp_read(L, Text, Written, Lowered, Topics, Mood, IR) :-
    (   ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)
    ;   ty_ger_chance(L, Lowered),
        b_setval('$ty_ger', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR),
        b_setval('$ty_ger', off)
    ).

ty_fpp_comma(Ws0, Ws) :-
    (   append(A, [X0], Ws0), atom(X0), atom_concat(X, ',', X0) -> append(A, [X], Ws) ; Ws = Ws0 ).

%% The phrase in the IR is the words moved: its adposition's words begin
%% them, and its first word is not among them again (the phrase read at
%% the end begins where they do).
ty_fpp_fits(L, Pl, IR) :-
    ty_fpp_place(IR, X), nonvar(X), X = pp(P, _), atom(P),
    ty_adposition(L, P, Ws), Ws = [W1|_], append(Ws, After, Pl),
    \+ memberchk(W1, After), !.

ty_fpp_place(clause(_, _, _, S, _, Js), X) :- ty_fpp_subject(S), is_list(Js), last(Js, X).
ty_fpp_place(copula(_, _, S, Pred), X) :- ty_fpp_subject(S), ty_fpp_pred(Pred, X).

ty_fpp_subject(S) :- nonvar(S), \+ ( S = pron(_, _, K), K == zero ), S \== same.

ty_fpp_pred(P, X) :-
    nonvar(P),
    (   P = adj([A]), nonvar(A), A = ap(_, X)
    ;   P = np_pp(_, X)
    ;   P = adv(_, P1), ty_fpp_pred(P1, X)
    ).

%% The command's chance reads a gerund too (since 1.158.0), where the
%% words read nothing without one: `Disjoint the chicken before cooking
%% it.', `disjoint' a verb of the command list no row has.
ty_cmd_read(L, Text, Written, Lowered, Topics, Mood, IR) :-
    (   ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)
    *-> true
    ;   ty_ger_chance(L, Lowered),
        b_setval('$ty_ger', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR),
        b_setval('$ty_ger', off)
    ).

%% A RECIPROCAL (since 1.147.0), the words of a ty_reciprocal(L, Words)
%% row (English `each other'), is read only as one (since 1.158.0): a
%% text that holds them is read only where its IR holds recip(_), where
%% its words would read as a noun phrase of `each' and the noun `other'
%% too (`The two sofas face each other.' np(other, sg, each, []) says
%% every other thing; through 1.157.0 such a text was none). Each row is
%% asked of a text only where its last word is there (memberchk/2, one
%% step): walking the words cost the English round trips 0.2 % more
%% inferences.
%% THE CHANCE OF AN ADPOSITION LEFT AFTER A PASSIVE (since 1.160.0), the
%% last: where the words read nothing else and end with an adposition's
%% last word, a passive's clause is read without the adposition's words at
%% its end, and the adposition is its last adjunct, pp(Prep, strand), the
%% subject its noun phrase ('$ty_strand' on, ty_pass_body//2): `The
%% problem was dealt with.' clause(deal, pass(past), pos, np(problem, sg,
%% def, []), none, [pp(with, strand)]). The writer writes the adposition
%% after the clause.
%% THE CHANCE OF A PRESENT VERB NO ROW HAS (since 1.161.0): where the
%% words read nothing else, a word after the first that the command's
%% chance would take (a verb of the command list no row has) is read with
%% its base the present plural's row, and kept where the reading's verb is
%% that word in the present (`Boys who once pulled rickshaws now pedal
%% pedicabs.'); the writer writes such a present clause with the same row.
ty_cmdv_chance(L, [_|Ws], W) :-
    '$ty_cmd_made'(L),
    member(W, Ws), atom(W), '$ty_cmdv'(W, L), \+ '$ty_vfirst'(W, L, _), !.

%% THE CHANCE OF A SUBORDINATE CLAUSE ALONE (since 1.161.0): where the
%% words read nothing else and begin with a subordinator's words and more.
%% A subordinator whose words are an adposition's too only before a
%% subject pronoun's word (since 1.162.0: `As I said before.'; `After full
%% moon comes the waning moon.' is no clause after `after'). Before an
%% article's word too, the first cut read `After the Civil War he was a
%% free man.' for 1.9 million inferences more.
ty_suba_chance(L, Ws) :-
    once(( ty_subordinator(L, _, Ks), is_list(Ks), append(Ks, [N|_], Ws),
           (   \+ ty_adposition(L, _, Ks) -> true
           ;   atom(N), ty_pronoun(L, s, [N], _)
           ) )).

%% Since 1.161.0 adverbs and the agent may follow the adposition (`The
%% problem was dealt with by the board.', `Angry at being dealt with so
%% unequally.'; `referred to as a passing away' is none: `away' would be
%% the clause's),
%% pp(Prep, strand) then theirs, and the gerund's chance is on with it: an
%% adposition's last word is last, or before an adverb's or an
%% adposition's first word.
ty_strand_chance(L, Ws) :-
    '$ty_pass_made'(L),
    append(_, [W|R], Ws), atom(W),
    once(( ty_adposition(L, _, AWs), last(AWs, W) )),
    (   R == [] -> true
    ;   R = [N|_], atom(N), ( once(ty_adverb(L, _, N)) -> true ; once(ty_adposition(L, _, [N|_])) )
    ), !.

ty_recip_in(L, Ws) :-
    '$ty_recip_made'(L),
    ty_reciprocal(L, Rs), last(Rs, K), memberchk(K, Ws),
    append(_, T, Ws), append(Rs, _, T), !.

ty_ir_has_recip(X) :- nonvar(X), X = recip(_), !.
ty_ir_has_recip(X) :- compound(X), X =.. [_|As], member(A, As), ty_ir_has_recip(A), !.

%% A reciprocal's words, recip(Words) its row's words joined (since
%% 1.159.0: each_other, one_another), and writing the first row's where
%% the language has none of that name; its clause's subject is plural
%% (`They fought each other.', `The two sofas face each other.'), a joined
%% one, or a command's (`Love one another.'), the first person's too (since
%% 1.209.0: `We've known each other for ages.'; its number is pl(1)).
ty_recip_words(L, M) -->
    {   var(M) -> ty_reciprocal(L, Ws), atomic_list_concat(Ws, '_', M)
    ;   ty_reciprocal(L, Ws), atomic_list_concat(Ws, '_', M) -> true
    ;   once(ty_reciprocal(L, Ws))
    },
    ty_tokens(Ws).

ty_recip_agrees :-
    (   nb_current('$ty_csubj', S), nonvar(S)
    ->  ( S = pron(2, _, _) -> true ; ty_subject_number(S, N) -> memberchk(N, [pl, pl(1), pl(2)]) )
    ;   true
    ).

%% THE FLOATING QUANTIFIER'S CHANCE (since 1.145.0), the ninth: where the
%% words read nothing else, a predeterminer of a ty_floating(L, Kind) row
%% that stands after the first word is put before the words (`The reviews
%% were all positive.' is read as `All the reviews were positive.'), and
%% the reading is kept only where the subject is that predeterminer's
%% noun phrase, all(NP) or a bare plural of `all', and NP is the words
%% before the predeterminer, or those words less the copula's or an
%% auxiliary's one or two words after it (ty_float_fits/5). The IR is the
%% IR of the words with the predeterminer before the subject, and the
%% writer writes them so. Since 1.172.0 the subject may be a subject
%% pronoun, the first word: the words are read with the predeterminer, the
%% adposition `of' (ty_adposition(L, of, Words)) and the pronoun's object
%% form before the rest, `They all left.' as `All of them left.'
%% clause(leave, past, pos, part(all, pron(3, pl, _)), none), and the
%% reading is kept only where the subject is that part of that pronoun
%% (`It is all nonsense.', `We will all be dead.'): a plural pronoun or the
%% third person's neuter, with no adverb's word and an adjective's word
%% right after the predeterminer (`She is all too ready to accept the
%% job.' is no part).
ty_float_chance(L, Ws, I, K, Moved) :-
    '$ty_float_made'(L),
    ty_floating(L, K), ty_predeterminer(L, K, [W]),
    nth1(I, Ws, W, Rest), I > 1,
    (   Rest = [P|Rest1], atom(P), I =< 4, ty_pronoun(L, s, [P], Fs),
        ( member([_, pl|_], Fs) -> true ; memberchk([3, sg, n], Fs) ),
        \+ ( nth1(I, Rest, X), atom(X), ty_word_class(L, adverb, X),
             I1 is I + 1, nth1(I1, Rest, Y), atom(Y), ty_word_class(L, adjective, Y) ),
        ty_pronoun(L, o, [O], Fs), ty_adposition(L, of, Of), is_list(Of)
    ->  ( append([W|Of], [O|Rest1], Moved) ; Moved = [W|Rest] )
    ;   Moved = [W|Rest]
    ).

%% A VERB'S FORM THAT DOUBLES ITS L (since 1.178.0): a text with a word
%% that is the past or the -ing form of a verb of the template's
%% ty_verb_list(L, double_l, Bases) row written with its last l twice
%% (English British `travelled', `signalled', `marvelling') is read as
%% the text with the form of one l (`traveled'), where the words read
%% nothing as they are; the writer writes the form of one l.
ty_dbl_text(L, Text, Lowered, Text1) :-
    once(ty_verb_list(L, double_l, _)),
    once(( member(W, Lowered), atom(W), ty_dbl_word(L, W, _) )),
    atomic_list_concat(Parts, ' ', Text),
    maplist(ty_dbl_part(L), Parts, Parts1),
    atomic_list_concat(Parts1, ' ', Text1), Text1 \== Text.

ty_dbl_word(L, W0, W1) :-
    ( sub_atom(W0, B, 1, 0, C), memberchk(C, [',', '.', ';', ':', '!', '?']) -> sub_atom(W0, 0, B, 1, W) ; W = W0 ),
    (   atom_concat(V, led, W), S = ed
    ;   atom_concat(V, ling, W), S = ing
    ),
    atom_concat(_, l, V), ty_verb_of(L, double_l, V), !,
    atom_concat(V, S, W1).

ty_dbl_part(L, P, P1) :-
    (   downcase_atom(P, Low), ty_dbl_word(L, Low, W1)
    ->  ( sub_atom(P, B, 1, 0, C), memberchk(C, [',', '.', ';', ':', '!', '?']) -> sub_atom(P, B, 1, 0, Tail) ; Tail = '' ),
        (   sub_atom(P, 0, 1, _, F), upcase_atom(F, F), downcase_atom(F, Fl), F \== Fl
        ->  sub_atom(W1, 0, 1, _, F1), sub_atom(W1, 1, _, 0, R1), upcase_atom(F1, F2), atom_concat(F2, R1, W2)
        ;   W2 = W1
        ),
        atom_concat(W2, Tail, P1)
    ;   P1 = P
    ).

%% A COPULA AFTER AN ADPOSITION PHRASE (since 1.175.0): a text whose first
%% word is an adposition's of one word, and a copula's word of one word
%% later, with words before it and after it, is read with the words after
%% the copula first, then the copula, then the phrase, and the reading is
%% kept only where it is a copula whose predicate is that adposition's
%% phrase: `Among his gifts is his capacity for true altruism.'
%% copula(present, pos, np_pp(...capacity...), pp(among, ...)), written in
%% that order (`His capacity for true altruism is among his gifts.').
ty_pinv_chance(L, [P|Ws], Moved, Prep) :-
    atom(P), ty_adposition(L, Prep, [P]),
    append(Before, [C|After], Ws), Before = [_|_], After = [_|_],
    atom(C), once(ty_copula(L, _, _, _, _, [C])), !,
    append(After, [C, P|Before], Moved).

ty_pinv_fits(IR, Prep) :- nonvar(IR), IR = copula(_, pos, _, X), nonvar(X), X = pp(Prep, _).

%% The two chances of words moved before they are read, a copula's after
%% an adposition phrase and (since 1.176.0) an existence's after its
%% adjunct, one goal of ty_read_one/4's chain (in the chain, the second
%% passed the page a clause may fill).
ty_moved_read(L, Text, Lowered, Topics, Mood, IR) :-
    (   ty_pinv_chance(L, Lowered, M, Prep),
        ty_read_words(L, Text, M, M, Topics, Mood, IR),
        ty_pinv_fits(IR, Prep)
    *-> true
    ;   ty_xfront_chance(L, Lowered, M2, Fit),
        ( Fit == time -> b_setval('$ty_time', on) ; true ),
        ty_read_words(L, Text, M2, M2, Topics, Mood, IR),
        ty_xfront_fits(IR, Fit)
    *-> true
    ;   ty_paren_chance(L, Lowered, M3),
        ty_read_words(L, Text, M3, M3, Topics, Mood, IR)
    ).

%% AN ADVERB FIRST BESIDE ANOTHER (since 1.177.0), the chain's last chance
%% before the first word's: a text whose first word is an adverb's word (a
%% comma after it or not) is read with it last, where the words read
%% nothing else (`Indeed, the rain may still come.'
%% read as `The rain may still come indeed.'; `Then he still came.'): one
%% adverb first reads in the clause itself, but not beside an adverb
%% before the verb. Only in a language that reads an adjunct first
%% (ty_adjunct_front(L, first)): German's verb comes second; not before an
%% adposition (`Deep in her breast lives the silent wound.', the adverb
%% the phrase's), and kept only where the reading holds the adverb (`Half
%% an hour.' is no compound `hour half').
ty_fadv_chance(L, [A0|Rest], Moved, A) :-
    ty_adjunct_front(L, first), atom(A0), ( atom_concat(A, ',', A0), A \== '' -> true ; A = A0 ),
    ty_word_class(L, adverb, A), Rest = [R1, _|_],
    \+ ( atom(R1), once(ty_adposition(L, _, [R1|_])) ),
    append(Rest, [A], Moved).

%% A term holds X (==) somewhere in it.
ty_term_has(T, X) :- T == X, !.
ty_term_has(T, X) :- compound(T), arg(_, T, A), ty_term_has(A, X), !.

%% AN ADJUNCT BETWEEN TWO COMMAS (since 1.177.0): a text whose words after
%% the first comma, up to the next, are an adverb's word, or an adposition
%% phrase of three words at most, is read with them first and a comma
%% after them, as a front adjunct is (`The case, then, is closed.' read as
%% `Then, the case is closed.', written `The case is closed then.'; `He
%% believed, naively, that she would leave him her money.'); in a
%% language that reads an adjunct first, as the next chance.
ty_paren_chance(L, Lowered, Moved) :-
    ty_adjunct_front(L, first),
    append(Pre, [X0|Rest], Lowered), Rest = [_|_], atom(X0), atom_concat(X, ',', X0), X \== '', !,
    append(Adv, [Z0|Post], Rest), Post = [_|_], atom(Z0), atom_concat(Z, ',', Z0), Z \== '', !,
    append(Adv, [Z], Ws), Ws = [A|_], atom(A), length(Ws, N), N =< 3,
    (   Ws = [A], ty_word_class(L, adverb, A) -> true
    ;   ty_adposition(L, _, [A]), N >= 2
    ;   atomic_list_concat(Ws, '_', AW), ty_word_class(L, adverb, AW)
    ),
    append(Adv, [Z0|Pre], M1), append(M1, [X|Post], Moved).

%% AN ADJUNCT BEFORE AN EXISTENCE (since 1.176.0): a text whose words
%% before the existence's word and a copula's (English `there was') are an
%% adposition phrase, or an adverb's word and one, is read with them after
%% the noun phrase, kept only where the existence's noun phrase takes them
%% (`In the living room there was a tank of colorful fish.' exist(past,
%% pos, np_pp(np(tank, ...), pp(in, ...))), written `There was a tank of
%% colorful fish in the living room.'); an adverb's word alone is read
%% after the copula (`Then there was a break in her voice.' exist(past,
%% pos, adv(then, ...))).
ty_xfront_chance(L, [F|Ws], Moved, Fit) :-
    atom(F), ty_existential(L, [T]),
    append(Before0, [T, C|After], [F|Ws]), Before0 = [_|_], After = [_|_],
    atom(C), once(ty_copula(L, _, _, _, _, [C])), !,
    append(Front, [Z0], Before0), ( atom_concat(Z, ',', Z0), Z \== '' -> true ; Z = Z0 ),
    append(Front, [Z], Before),
    (   Before = [A], ty_word_class(L, adverb, A)
    ->  Moved = [T, C, A|After], Fit = adv
    ;   (   ty_adposition(L, Prep, [F]) -> Fit = pp(Prep)
        ;   ty_word_class(L, adverb, F), Before = [_, P2, _|_], atom(P2), ty_adposition(L, Prep, [P2]) -> Fit = pp(Prep)
        ;   '$ty_time_made'(L), Fit = time
        ),
        append([T, C|After], Before, Moved)
    ).

ty_xfront_fits(IR, Fit) :-
    nonvar(IR), IR = exist(_, _, NP), nonvar(NP),
    (   Fit == adv -> NP = adv(_, _)
    ;   Fit == time -> NP = np_pp(_, X), nonvar(X), X = time(_)
    ;   Fit = pp(Prep), NP = np_pp(_, X), nonvar(X),
        ( X = pp(Prep, _) -> true ; X = adv(_, Y), nonvar(Y), Y = pp(Prep, _) )
    ).

ty_float_fits(L, Ws, I, K, IR) :-
    Ws = [P|_], atom(P), ty_pronoun(L, s, [P], Fs),
    ty_float_subject(IR, S), nonvar(S), S = part(K, Pr), nonvar(Pr), Pr = pron(Pe, Nu, _),
    \+ \+ member([Pe, Nu|_], Fs), !,
    ( I =:= 2 -> true ; IR = copula(_, _, _, _) ).
ty_float_fits(L, Ws, I, K, IR) :-
    ty_float_subject(IR, S), ty_float_inner(K, S, NP0),
    I0 is I - 1, length(Ws0, I0), append(Ws0, _, Ws),
    between(0, 2, Aux), J is I0 - Aux, J >= 1,
    length(P, J), append(P, Between, Ws0),
    ( Aux == 0 -> true ; IR = copula(_, _, _, _), \+ ( member(X, Between), ty_word_class(L, noun, X) ) ),
    catch(phrase(ty_role(L, s, NP1, _), P), _, fail),
    NP1 =@= NP0, !.

ty_float_subject(copula(_, pos, S, _), S).
ty_float_subject(clause(_, _, pos, S, _), S).
ty_float_subject(clause(_, _, pos, S, _, _), S).

ty_float_inner(all, S, NP) :-
    nonvar(S),
    (   S = all(NP) -> true
    ;   S = np(M, pl, all, As), NP = np(M, pl, indef, As)
    ;   S = np_pp(np(M, pl, all, As), T), NP = np_pp(np(M, pl, indef, As), T)
    ).

%% THE GERUND NOUN'S CHANCE (since 1.143.0), the eighth: where the words
%% read nothing else, a verb's form in -ing that no noun's row has, after
%% an article or a possessive (an adjective's word between them or not), is
%% a noun of its own word for the read alone (ty_ingn_rows/3): `The
%% harvesting was complete.' copula(past, pos, np(harvesting, sg, def,
%% []), adj([complete])), `He gave the brat a good spanking.', `the
%% quelling of the rebellion'. The writer writes such an IR the same way
%% (ty_write_any/5), and level 2 asks typology_ing_noun/2.
ty_ingn_chance(L, Ws, Ns) :-
    '$ty_ger_made'(L),
    findall(N, ty_ingn_at(L, Ws, N), Ns0), sort(Ns0, Ns), Ns \== [].

ty_ingn_at(L, Ws, N) :-
    append(_, [P, N|_], Ws), atom(N), atom_concat(_, ing, N),
    (   ty_ingn_det(L, P) -> true
    ;   ty_word_class(L, adjective, P), append(_, [D, P, N|_], Ws), ty_ingn_det(L, D)
    ),
    typology_ing_noun(L, N).

%% Such a noun takes no adjective after it (`the spawning instinct in
%% salmon', `the purchasing side of the business': the noun after it is
%% the head).
ty_ingn_stray(Ns, IR) :-
    ty_ir_np(IR, np(N, _, _, As)), memberchk(N, Ns), is_list(As),
    member(A, As), nonvar(A), A = ap(_, _), !.
%% A word of the pro_form row (since 1.172.0) stands for a noun only with
%% an adjective or `the' (`a new one', `the one I ordered'): no noun
%% before a noun (`Just one remove from madness.'), and no bare or
%% demonstrative one (`that one should identify').
ty_ingn_stray(Ns, IR) :-
    member(N, Ns), ty_noun_list(_, pro_form, Ps), memberchk(N, Ps),
    (   ty_ir_nmod(IR, N) -> true
    ;   ty_ir_np(IR, np(N, _, D, As)), As == [], D \== def
    ), !.

ty_ir_np(T, NP) :-
    compound(T),
    (   T = np(_, _, _, _), NP = T
    ;   T =.. [_|As], member(A, As), ty_ir_np(A, NP)
    ).

%% An article's word, an article's form before a sound (since 1.169.0:
%% `an', ty_before/5: `An inhibiting discipline.'), or a possessive's.
ty_ingn_det(L, W) :-
    atom(W),
    (   ty_word_class(L, article, W) -> true
    ;   ty_word_class(L, possessive, W) -> true
    ;   ty_before(L, B, _, W, _), ty_word_class(L, article, B) -> true
    ).

%% A verb's form in -ing that no noun's row has (since 1.143.0).
typology_ing_noun(L, N) :-
    atom(N), atom_concat(_, ing, N), \+ once(ty_noun(L, N, _, _, _, _)), once(ty_ing_word(L, _, N)).

%% ROWS A READ ADDS FOR A MOMENT ARE THIS MACHINE'S (since 1.180.0): the
%% chances below add template rows around a read and take them back, and
%% under a store each change marked the whole predicate written, so one
%% sentence that read nothing wrote 18 MB (ty_noun/6's 42 870 rows, again
%% and again). ty_local/1 makes the change with the store muted, and
%% gives the store back whether the change succeeds or fails; so do the
%% caches a read makes once and keeps (a hyphenated word's rows, a word
%% list of lexicon/).
ty_local(G) :- '$store_mute', ( call(G) -> R = true ; R = false ), '$store_unmute', R == true.

ty_ingn_rows(L, Ns, G) :-
    setup_call_cleanup(ty_local(forall(member(N, Ns), ty_ingn_add(L, N))), G, ty_local(forall(member(N, Ns), ty_ingn_del(L, N)))).

ty_ingn_add(L, N) :- ty_chance_plural(N, P), assertz(ty_noun(L, N, none, unknown, N, P)).

%% A NOUN'S ROW FOR A CALLER (since 1.241.0). The answer loop meets a
%% noun that no table has (a question's `quokka', WordNet's `millipede',
%% the plural `volcanoes' of a noun whose row says `volcanos') and gives
%% the reader and the writer a row for the time of its question:
%% typology_noun_add(L, Noun, Plural), taken back with
%% typology_noun_del/3. The row is this machine's, as a chance's rows are.
typology_noun_add(L, N, P) :-
    atom(N), atom(P), ty_local(assertz(ty_noun(L, N, none, unknown, N, P))).
typology_noun_del(L, N, P) :-
    ty_local(ignore(retract(ty_noun(L, N, none, unknown, N, P)))).
typology_adjective_add(L, A) :-
    atom(A), ty_local(assertz(ty_adjective(L, A, any, any, A))).
typology_adjective_del(L, A) :-
    ty_local(ignore(retract(ty_adjective(L, A, any, any, A)))).
%% A name's row the same way (since 1.242.0): a word with a capital that
%% begins a sentence (`Phobos orbits Mars.') is a name only where a table
%% has it.
typology_name_add(L, W) :-
    atom(W), ty_local(assertz(ty_name(L, W, W, none, inanimate))).
typology_name_del(L, W) :-
    ty_local(ignore(retract(ty_name(L, W, W, none, inanimate)))).
%% A noun that may stand bare (since 1.243.0). An animal's noun whose
%% plural is another word is no bare noun to the reader (ty_mass_ok/3:
%% `The narwhal eats squid.', `The owl catches prey.' read none). A copy
%% of the noun's row with no animacy, BEFORE its rows, lets it stand
%% bare for a caller's time; typology_noun_bare_del/2 takes the copy
%% back.
typology_noun_bare_add(L, N) :-
    atom(N), once(ty_noun(L, N, G, A, Sg, Pl)), A \== unknown,
    ty_local(( asserta(ty_noun(L, N, G, unknown, Sg, Pl)), assertz('$ty_bare_row'(L, N, G, Sg, Pl)) )).
%% The copy that typology_noun_bare_add/2 made, and no other row (since
%% 1.244.0 by a note of the copy: a noun can have a `same' row too).
typology_noun_bare_del(L, N) :-
    ty_local(ignore(( retract('$ty_bare_row'(L, N, G, Sg, Pl)), retract(ty_noun(L, N, G, unknown, Sg, Pl)) ))).
%% A noun whose plural is its own word (since 1.244.0). The rows give
%% `starfish' the plural `starfishes', and `A few starfish have more
%% arms.' read none. A copy of the noun's row with its own word as the
%% plural, BEFORE its rows (the writer writes it so too), for a caller's
%% time; typology_noun_same_del/2 takes that copy back, by its note.
%% Only for a noun that has no such row.
typology_noun_same_add(L, N) :-
    atom(N), once(ty_noun(L, N, G, A, N, _)), \+ ty_noun(L, N, _, _, N, N),
    ty_local(( asserta(ty_noun(L, N, G, A, N, N)), assertz('$ty_same_row'(L, N, G, A)) )).
typology_noun_same_del(L, N) :-
    ty_local(ignore(( retract('$ty_same_row'(L, N, G, A)), retract(ty_noun(L, N, G, A, N, N)) ))).
ty_ingn_del(L, N) :- ty_chance_plural(N, P), ignore(retract(ty_noun(L, N, none, unknown, N, P))).

%% A plural for a noun a chance gives: English's spelling (s, es after a
%% sibilant, ies after a consonant and y), which no read of a singular asks.
ty_chance_plural(N, P) :-
    (   ( sub_atom(N, _, 1, 0, E), memberchk(E, [s, x, z]) ; sub_atom(N, _, 2, 0, E2), memberchk(E2, [ch, sh]) )
    ->  atom_concat(N, es, P)
    ;   sub_atom(N, B, 1, 0, y), B > 0, B1 is B - 1, sub_atom(N, B1, 1, _, C), \+ memberchk(C, [a, e, i, o, u])
    ->  sub_atom(N, 0, B, _, St), atom_concat(St, ies, P)
    ;   atom_concat(N, s, P)
    ).

%% An IR's nouns of such a word, writing: a head's, and since 1.169.0 a
%% noun's before a noun (`A unique dining experience.' n(dining), `An
%% inhibiting discipline.', which no English was written for).
ty_ir_ingn(L, IR, Ns) :-
    findall(N, ( ( ty_ir_np_head(IR, N) ; ty_ir_nmod(IR, N) ), ty_chance_noun(L, N) ), Ns0), sort(Ns0, Ns), Ns \== [].

ty_ir_nmod(T, N) :-
    compound(T),
    (   T = n(N0), atom(N0) -> N = N0
    ;   T =.. [_|As], member(A, As), ty_ir_nmod(A, N)
    ).

ty_chance_noun(L, N) :-
    (   '$ty_ger_made'(L), typology_ing_noun(L, N) -> true
    ;   typology_wn_noun(L, N)
    ).

%% THE WORDNET NOUN'S CHANCE (since 1.147.0), the tenth: where the words
%% read nothing else, a word of the language's ty_noun_list(L, chance,
%% Base) nouns (English's lexicon/every_noun.txt, WordNet's) that no
%% noun's row has, whose word is of no class but an adjective's or a
%% verb's and no word of a tense's form (`Some have intimated ...': `have'
%% is the perfect's), is a noun of its own word for the read alone, as a
%% gerund noun is, where it stands
%%   - after an article, a possessive or a possessor's word of a linking
%%     suffix (`the evening's cool'), an adjective's word between them or
%%     not, or a noun's word where it is no verb's and (since 1.201.0) no
%%     adverb's (`His economics textbook is in its tenth edition.'; `Drive
%%     the ball far out into the field.' read `the ball far' a compound of
%%     the WordNet noun `far': ty_word_class/3 stops at a word's first
%%     class, so typology_wn_noun/2 sees `far' an adjective's word alone),
%%   - before no noun's word, and no infinitive's mark before a verb's
%%     word (`The British like to keep a stiff upper lip.').
%% `A deep gash.' phrase(np(gash, sg, indef, [deep])), `Let him have his
%% say.'. Since 1.172.0 a word of the template's ty_noun_list(L,
%% pro_form, Words) row (English `one') is such a noun though it is an
%% article's word too: `Trade in an old car for a new one.' np(one, sg,
%% indef, [new]). The writer writes such an IR the same way, and level 2
%% asks typology_wn_noun/2.
ty_wnn_chance(L, Ws, Ns) :-
    once(ty_noun_list(L, chance, _)),
    findall(N, ty_wnn_at(L, Ws, N), Ns0), sort(Ns0, Ns), Ns \== [].

ty_wnn_at(L, Ws, N) :-
    append(Pre, [P, W|After], Ws), atom(W),
    (   ty_ingn_det(L, P) -> true
    ;   Pre == [], ty_word_class(L, adjective, P) -> true
    ;   ty_wnn_possessor(L, P) -> true
    ;   ty_word_class(L, adjective, P), append(_, [D, P, W|_], Ws), ty_ingn_det(L, D) -> true
    ;   ty_word_class(L, noun, P), append(_, [D, P, W|_], Ws), ty_ingn_det(L, D),
        \+ ty_word_class(L, verb, W), \+ ty_word_class(L, adverb, W)
    ),
    \+ ( After = [X|_], atom(X), ty_word_class(L, noun, X) ),
    \+ ( After = [X, V|_], atom(X), atom(V), ty_infinitive_mark(L, [X]), ty_word_class(L, verb, V) ),
    \+ ( ty_tense_form(L, _, _, _, Fs), memberchk(W, Fs) ),
    \+ ( After == [], ty_nn_adverb_last(L, W) ),
    ty_wnn_word(L, W, N).

%% A word of the chance's list, or (since 1.148.0) the plural
%% ty_chance_plural/2 spells of one (`The caramels.').
ty_wnn_word(L, W, N) :-
    (   typology_wn_noun(L, W) -> N = W
    ;   member(E-R, [ies-y, es-'', s-'']), atom_concat(St, E, W), St \== '',
        atom_concat(St, R, N), typology_wn_noun(L, N), ty_chance_plural(N, W)
    ->  true
    ).

%% THE PARTICLE VERB'S CHANCE (since 1.148.0), the eleventh: where the
%% words read nothing else, a verb's word and a particle's word right
%% after it ('$ty_vfirst'/3, '$ty_particle'/2) that no ty_phrasal/5 row
%% joins, and no adjective's word alone after the particle (`The amount
%% was paid in full.' is no pay_in), are a verb of the two, its meaning
%% Verb_Particle, for the read
%% alone (ty_pvc_rows/3, a row of `any' object): `He emptied out a shoeful
%% of water.' clause(empty_out, past, pos, pron(3, sg, m), ...), `Winch up
%% the slack line.', `He scraped away the accretions of paint.' (a noun's
%% word alone is no verb of the chance, nor is a passive with no subject,
%% `Knocked out by doped wine.'). Since 1.172.0 the verb's word may be a
%% form of a verb of the command list no row has (ty_pvc_base/4, as the
%% chance of a verb's form takes one), whose forms the rows add for the
%% read alone (ty_pvc_rows/3), in a chance of its own after the chance of
%% a verb's form (`The big ship wharfed in the evening.' is no wharf_in):
%% `Crank up the engine.' clause(crank_up, imperative, ...), `Scoop out a
%% melon.', `He souped up the old cars.'.
%% The reading is kept only where
%% it says such a verb (ty_pvc_used/2). The writer writes such an IR the
%% same way, and level 2 asks typology_phrasal_chance/2.
ty_pvc_chance(L, Ws, K, Ps) :-
    '$ty_phrasal_made'(L),
    findall(B-Pt, ty_pvc_at(L, Ws, K, B, Pt), Ps0), sort(Ps0, Ps), Ps \== [].

ty_pvc_at(L, Ws, K, B, Pt) :-
    append(_, [W, Pt|After], Ws), atom(W), atom(Pt),
    '$ty_particle'(Pt, L), ty_pvc_base(K, L, W, B),
    \+ ( After = [A|_], atom(A), ty_word_class(L, adjective, A),
         \+ ty_word_class(L, noun, A), \+ ty_word_class(L, article, A) ),
    ty_pvc_new(L, B, Pt).

ty_pvc_new(L, B, Pt) :-
    \+ ty_phrasal(L, _, B, Pt, _),
    atomic_list_concat([B, Pt], '_', M),
    \+ typology_meaning(L, _, M).

ty_pvc_base(row, L, W, B) :- '$ty_vfirst'(W, L, B), atom(B).
ty_pvc_base(command, L, W, B) :-
    '$ty_cmd_made'(L), \+ '$ty_vfirst'(W, L, _),
    (   '$ty_cmdv'(W, L) -> B = W ; ty_rvf_base(L, W, B, _) ).

%% A particle verb's chance of a kind (row or command, ty_pvc_base/4): its
%% rows for the read alone, kept where the reading says such a verb.
ty_pvc_read(K, L, Text, Written, Lowered, Topics, Mood, IR) :-
    ty_pvc_chance(L, Lowered, K, Ps),
    ty_pvc_rows(L, Ps, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)),
    ty_pvc_used(Ps, IR).

%% The two particle verb chances after the chance of a verb's form (since
%% 1.172.0): a command verb's particle, then a phrasal row's other object;
%% a clause of their own, so ty_read_one/4 stays on a page. Then (since
%% 1.174.0) the chance of two objects (ty_ioc_read/7).
%% THE THREE CHANCES OF AN ADVERB READ AGAIN (since 1.178.0 a predicate of
%% their own, which keeps ty_read_one/4 in a page): the adverbs a row may
%% take, the participle adjectives read as adverbs, and the same with the
%% graded word put back. Each reads the whole sentence again, once.
ty_madv_read(L, Text, Lowered, Topics, IR) :-
    (   ty_madv_chance(L, Lowered, Js),
        b_setval('$ty_madv', on),
        ty_pw_rows(L, Js, ty_read_one(L, Text, IR, Topics)),
        b_setval('$ty_madv', off),
        ty_pw_used(Js, IR)
    *-> true
    ;   ty_padv_chance(L, Lowered, As),
        b_setval('$ty_madv', on),
        ty_padj_rows(L, As, ty_read_one(L, Text, IR, Topics)),
        b_setval('$ty_madv', off),
        ty_padv_used(As, IR)
    *-> true
    ;   ty_padv_chance(L, Lowered, As),
        ty_padv_back(L, Text, Lowered, M, Text1),
        b_setval('$ty_madv', on),
        ty_padj_rows(L, As, ty_read_one(L, Text1, IR3, Topics)),
        b_setval('$ty_madv', off),
        ty_padv_used(As, IR3), ty_cback_grade(M, IR3, IR)
    ).

ty_late_phrasal(L, Text, Written, Lowered, Topics, Mood, IR) :-
    (   '$ty_phrasal_made'(L),
        (   ty_pvc_read(command, L, Text, Written, Lowered, Topics, Mood, IR)
        *-> true
        ;   ty_pvk_chance(L, Lowered, Ks),
            ty_pvk_rows(L, Ks, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)),
            ty_pvk_used(Ks, IR)
        )
    *-> true
    ;   ty_ioc_read(L, Text, Written, Lowered, Topics, Mood, IR)
    ).

%% THE CHANCE OF TWO OBJECTS (since 1.174.0): where the words read nothing
%% else, a form of a verb with an object pronoun right after it (one that
%% is no subject's: English `me', `him', `us', `them') and a word after the
%% pronoun may take two objects, io(Pronoun, Object), as a verb of the
%% ty_verb_list(L, two_objects, Base) row does ('$ty_iov'/2 rows for the
%% read alone, ty_ioc_rows/3), and the reading is kept only where such a
%% verb takes such a pronoun first: `She e-mailed me the good news.',
%% `Reserve me a seat on a flight.', `She shot him an impatient
%% side-glance.'. A pronoun's word that is a possessive's word too is no
%% such pronoun (`Her love of music remains her one saving grace.'). The
%% writer writes such an IR the same way (ty_write_any/5).
ty_ioc_read(L, Text, Written, Lowered, Topics, Mood, IR) :-
    ty_ioc_chance(L, Lowered, Vs),
    ty_ioc_rows(L, Vs, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)),
    ty_ir_io_verb(IR, V), memberchk(V, Vs), !.

ty_ioc_chance(L, Ws, Vs) :-
    findall(B, ty_ioc_at(L, Ws, B), Vs0), sort(Vs0, Vs), Vs \== [].

ty_ioc_at(L, Ws, B) :-
    append(_, [W, P, _|_], Ws), atom(W), atom(P),
    ty_pronoun(L, o, [P], _), \+ ty_pronoun(L, s, [P], _), \+ ty_possessive_pronoun(L, [P], _, _),
    '$ty_vfirst'(W, L, B), atom(B), \+ '$ty_iov'(B, L).

ty_ioc_rows(L, Vs, G) :-
    setup_call_cleanup(ty_local(forall(member(V, Vs), assertz('$ty_iov'(V, L)))), G,
                       ty_local(forall(member(V, Vs), ignore(retract('$ty_iov'(V, L)))))).

%% A verb of the IR whose two objects' first is a personal pronoun.
ty_ir_io_verb(T, V) :-
    compound(T),
    (   ( T = clause(V, _, _, _, O) ; T = clause(V, _, _, _, O, _) ), atom(V),
        nonvar(O), O = io(P, _), nonvar(P), P = pron(_, _, _)
    ;   T =.. [_|As], member(A, As), ty_ir_io_verb(A, V)
    ).

%% Writing, the IR's verbs of two objects no row names.
ty_ir_ioc(L, IR, Vs) :-
    findall(V, ( ty_ir_io_verb(IR, V), \+ '$ty_iov'(V, L) ), Vs0), sort(Vs0, Vs), Vs \== [].

ty_pvc_rows(L, Ps, G) :-
    findall(B, ( member(B-_, Ps), typology_command_verb(L, B) ), Bs0), sort(Bs0, Bs),
    ty_pvc_cmd_rows(Bs, L, setup_call_cleanup(ty_local(forall(member(P, Ps), ty_pvc_add(L, P))), G, ty_local(forall(member(P, Ps), ty_pvc_del(L, P))))).

ty_pvc_cmd_rows([], _, G) :- call(G).
ty_pvc_cmd_rows([B|Bs], L, G) :- ty_rvf_rows(L, B, ty_pvc_cmd_rows(Bs, L, G)).

ty_pvc_add(L, B-Pt) :- atomic_list_concat([B, Pt], '_', M), assertz(ty_phrasal(L, M, B, Pt, any)).
ty_pvc_del(L, B-Pt) :- atomic_list_concat([B, Pt], '_', M), ignore(retract(ty_phrasal(L, M, B, Pt, any))).

ty_pvc_used(Ps, IR) :-
    member(B-Pt, Ps), atomic_list_concat([B, Pt], '_', M), ty_ir_verb(IR, M), !.

%% THE CHANCE OF A PHRASAL VERB'S OTHER OBJECT (since 1.172.0): where the
%% words read nothing else, a form of a verb with a particle's word right
%% after it whose ty_phrasal/5 row says `object' or `none' (WordNet's
%% frames: roll_out of an object, punch_out of none) has a row of the
%% other kind for the read alone (ty_pvk_rows/3), and the reading is kept
%% only where it says such a verb: `The carpet rolled out.'
%% clause(roll_out, past, pos, np(carpet, ...), none), `The machine punched
%% out metal circles.'. The row is added beside the template's, never put
%% in its place, so no row's order moves; the chance comes after the
%% participle adjective's (`Knocked out by doped wine.' stays one). The writer writes such an IR the
%% same way (ty_write_any/5).
ty_pvk_chance(L, Ws, Ks) :-
    '$ty_phrasal_made'(L),
    findall(M-B-Pt-K, ty_pvk_at(L, Ws, M, B, Pt, K), Ks0), sort(Ks0, Ks), Ks \== [].

ty_pvk_at(L, Ws, M, B, Pt, K) :-
    append(_, [W, Pt|_], Ws), atom(W), atom(Pt),
    '$ty_particle'(Pt, L), '$ty_vfirst'(W, L, B), atom(B),
    ty_phrasal(L, M, B, Pt, K0), ty_pvk_other(K0, K).

ty_pvk_back(L, IR, Mood, Tokens) :-
    ty_text(L, Mood, Tokens, Text), once(typology_read(L, Text, R)), \+ \+ R = IR.

ty_pvk_other(object, none).
ty_pvk_other(none, object).

ty_pvk_rows(L, Ks, G) :-
    setup_call_cleanup(ty_local(forall(member(M-B-Pt-K, Ks), assertz(ty_phrasal(L, M, B, Pt, K)))), G,
                       ty_local(forall(member(M-B-Pt-K, Ks), ignore(retract(ty_phrasal(L, M, B, Pt, K)))))).

%% No infinitive's own clause (`He wanted some acreage to build on.' is
%% no clause of build_on whose subject is the acreage).
ty_pvk_used(Ks, IR) :-
    member(M-_-_-_, Ks), ty_ir_verb(IR, M), \+ ty_ir_clause_in(IR, M, infinitive), !.

ty_ir_clause_in(T, V, Tn) :-
    compound(T),
    (   ( T = clause(V0, T0, _, _, _) ; T = clause(V0, T0, _, _, _, _) ), V0 == V, T0 == Tn -> true
    ;   T =.. [_|As], member(A, As), ty_ir_clause_in(A, V, Tn)
    ), !.

%% An IR's verbs of a phrasal row of an object or none, writing. The words
%% written are kept only where they read back as the IR (ty_pvk_back/4):
%% the reader takes the other row only where the words read nothing else,
%% and `The plane touched down the dog.' reads as a phrase.
ty_ir_pvk(L, IR, Ks) :-
    '$ty_phrasal_made'(L),
    findall(M-B-Pt-K, ( ty_ir_verb_any(IR, M), ty_phrasal(L, M, B, Pt, K0), ty_pvk_other(K0, K) ), Ks0),
    sort(Ks0, Ks), Ks \== [].

%% THE DENIAL'S CHANCE (since 1.148.0), the twelfth: where the words read
%% nothing else, a word of the ty_adjective_list(L, denial, Words) row
%% grades the adjective after it ('$ty_deny' on: ty_av_word//2), adv(not,
%% A), and the reading is kept only where it says one (ty_ir_denies/2): `The
%% decree is nisi and not absolute.', `Not used to a city.'. Read first
%% everywhere, `not' after a copula took the copula's own negation (8
%% readings changed). The writer writes such an IR the same way.
ty_deny_chance(L, Ws) :- member(W, Ws), atom(W), ty_adjective_of(L, denial, W), !.

ty_deny_on(G) :- setup_call_cleanup(nb_setval('$ty_deny', on), G, nb_setval('$ty_deny', off)).

ty_ir_denies(L, T) :-
    compound(T),
    (   T = adv(W, _), atom(W), ty_adjective_of(L, denial, W) -> true
    ;   T =.. [_|As], member(A, As), ty_ir_denies(L, A) -> true
    ).

%% THE CHANCE OF AN ADJECTIVE BEFORE A NAME (since 1.148.0), the
%% thirteenth: where the words read nothing else and an adjective's word
%% stands right before a name's token, a name may have adjectives before it
%% (ty_name_words//3), and the reading is kept only where it says one.
%% Where the words read nothing so, they are read with the capital words
%% in small letters too (since 1.169.0, ty_surface_small/3: `An extensive
%% Roman settlement in northwest England.').
ty_adjname_chance(L, Ws) :-
    append(_, [A, N|_], Ws), atom(A), atom(N),
    ty_name_token(L, N), ty_word_class(L, adjective, A), !.

ty_adjname_on(G) :- setup_call_cleanup(nb_setval('$ty_adjname', on), G, nb_setval('$ty_adjname', off)).

ty_ir_adjname(T) :-
    compound(T),
    (   T = adjs(_, Nm), nonvar(Nm), Nm = name(_) -> true
    ;   T =.. [_|As], member(A, As), ty_ir_adjname(A) -> true
    ).

%% THE PARTICIPLE ADJECTIVE'S CHANCE (since 1.149.0), the fourteenth: where
%% the words read nothing else, a verb's participle or its form in -ing
%% (typology_part_adjective/2) whose word is no adjective's and no noun's,
%% standing before a noun's or an adjective's word (or a noun's of a
%% possessor's suffix, `the transplanted liver's'), after an article, a
%% possessive, an adjective's word or an adverb's, or first, is an
%% adjective of its own word for the read alone (a ty_adjective/5 row of
%% any gender and number): `Rejection of the transplanted liver.'
%% phrase(of(np(liver, sg, def, [transplanted]), ...)), `Colossal crumbling
%% ruins of an ancient temple.', `Glacially deposited material.'. The
%% reading is kept only where a noun phrase holds one of the chance's
%% adjectives (ty_padj_used/2; the rows stand while the read leaves a
%% choice, so it asks the words, never their class). The writer writes such an IR the same way, and level 2
%% asks typology_part_adjective/2.
ty_padj_chance(L, Ws, As) :-
    findall(W, ty_padj_at(L, Ws, W), As0), sort(As0, As), As \== [].

ty_padj_at(L, Ws, W) :-
    append(Pre, [W, X|_], Ws), atom(W), atom(X),
    (   ty_word_class(L, noun, X) -> true
    ;   ty_word_class(L, adjective, X) -> true
    ;   ( atom_concat(X0, '\'s', X) -> true ; atom_concat(X0, '\'', X) ), ty_word_class(L, noun, X0)
    ),
    (   Pre == [] -> true
    ;   last(Pre, P), atom(P),
        ( ty_ingn_det(L, P) -> true ; ty_word_class(L, adjective, P) -> true ; ty_word_class(L, adverb, P) )
    ),
    typology_part_adjective(L, W).
%% A word of grammar of ty_adjective_list(L, after_determiner, Words)
%% (since 1.196.0: `even') between a determiner (or a possessor's word with
%% its suffix, as the writer writes `her ways' even tenor') and a noun's or an
%% adjective's word.
ty_padj_at(L, Ws, W) :-
    ty_adjective_list(L, after_determiner, Ds), is_list(Ds),
    append(Pre, [W, X|_], Ws), atom(W), memberchk(W, Ds), atom(X),
    ( ty_word_class(L, noun, X) -> true ; ty_word_class(L, adjective, X) ),
    last(Pre, P), atom(P), ( ty_ingn_det(L, P) -> true ; atom_concat(_, '\'s', P) -> true ; atom_concat(_, '\'', P) ).

%% THE CHANCE OF AN ADVERB BEFORE A COPULA CLAUSE (since 1.149.0), the
%% fifteenth: where the words read nothing else, an adverb's word first
%% (a comma after it or not) before words that read as a copula clause of
%% the present or the past (since 1.165.0 the future or a modal's too,
%% ty_cfront_tense/1), not denied, whose predicate is one adjective,
%% grades that adjective (`Fortunately the pain was mild.' is copula(past,
%% pos, np(pain, sg, def, []), adj([adv(fortunately, mild)])), written `The
%% pain was fortunately mild.'). Before a verb clause such an adverb is an
%% adjunct in every read (`Unfortunately he went home.').
ty_cfront_chance(L, [_|Written1], [W0|Lowered1], W, Written1, Lowered1) :-
    atom(W0), ( atom_concat(W, ',', W0) -> true ; W = W0 ),
    ty_word_class(L, adverb, W),
    Lowered1 = [_, _|_].

%% Since 1.204.0 a phrase adverb's words first, two to four, the last
%% with its comma or not (`Of course, he was late.', `To be sure, he is no
%% Einstein.'), a word of the phrase word's lists (ty_pw_lists/2), read
%% with its rows (ty_pw_rows/3) as the one word's: the rows of the phrase
%% word's chance come too late for it, as that chance reads the words
%% with no front adverb's chance. Since 1.226.0 not a run whose last word
%% is `times' before a number's word (`Two times three is six.' was
%% `three is two_times six').
ty_cfront_pw_chance(L, Written, Lowered, M, J, Written1, Lowered1) :-
    ty_pw_lists(L, Ks), Ks \== [],
    member(N, [4, 3, 2]), length(Run0, N), append(Run0, Lowered1, Lowered), maplist(atom, Run0),
    Lowered1 = [_, _|_],
    ty_pw_comma(Run0, Run, _),
    last(Run, Z), ty_pw_times_ok(Z, Lowered1),
    atomic_list_concat(Run, '_', M),
    member(adverb-B, Ks), ty_lex_base_read(B), '$ty_lexw'(B, M), !,
    length(Written0, N), append(Written0, Written1, Written),
    atomic_list_concat(Run, ' ', J).

ty_cfront_grade(L, W, copula(T, pos, S, adj([A])), copula(T, pos, S, P)) :-
    atom(A), ty_cfront_tense(T),
    ty_cfront_pred(L, W, A, P).
%% Since 1.168.0 a denied copula's one adjective takes the adverb round
%% its denial, as the denial's chance reads `not' before an adjective
%% (`Often drugs are not dissociable.' adj([adv(often, adv(not,
%% dissociable))]), written `Drugs are often not dissociable.'): the
%% adverb says how often the denial holds.
ty_cfront_grade(L, W, copula(T, neg, S, adj([A])), copula(T, pos, S, adj([adv(W, adv(D, A))]))) :-
    atom(A), ty_cfront_tense(T),
    \+ ( ty_word_class(L, adjective, W), ty_adverb(L, W, W) ),
    once(ty_adjective_of(L, denial, D)).
%% Since 1.163.0 a predicate that is an adposition phrase or a noun phrase
%% takes the adverb too, as the adverb before it is read (`Perhaps a
%% million dollars are at stake.' copula(present, pos, np(dollar, pl,
%% a_million, []), adv(perhaps, pp(at, np(stake, sg, mass, [])))), written
%% `A million dollars are perhaps at stake.').
ty_cfront_grade(_, W, copula(T, pos, S, X), copula(T, pos, S, adv(W, X))) :-
    ty_cfront_tense(T), ty_cback_np(X).

%% The present and the past, and since 1.165.0 the future and a modal's
%% (`Then you'll be rich.' copula(future, pos, pron(2, sg, _),
%% adj([adv(then, rich)])), written `You will be then rich.').
ty_cfront_tense(T) :- ( memberchk(T, [present, past, future]) -> true ; nonvar(T), T = modal(_) ).

%% An adverb whose word is an adjective's stands before the adjectives
%% (since 1.157.0: `First she was suspicious.' adv(first, adj([suspicious]))),
%% as no grading adverb's word may.
ty_cfront_pred(L, W, A, P) :-
    (   ty_word_class(L, adjective, W), ty_adverb(L, W, W)
    ->  P = adv(W, adj([A]))
    ;   P = adj([adv(W, A)])
    ).

%% THE BACK ADVERB'S CHANCE (since 1.151.0), the seventeenth: where the
%% words read nothing else, an adverb last whose word is no adjective's,
%% after a copula's one adjective or an adjective phrase alone, grades that
%% adjective (`He is pretty good.' is none, `good' an adjective; `The people are
%% friendly hereabouts.', `Closely related taxonomically.'), read as the
%% words before it are and written before the adjective (`The people are
%% hereabouts friendly.'), as the front adverb's chance writes its adverb.
ty_cback_chance(L, Written, Lowered, M, Written1, Lowered1) :-
    append(Lowered1, [W1, W2], Lowered), Lowered1 = [_, _|_], atom(W1), atom(W2),
    atomic_list_concat([W1, W2], '_', M),
    ty_adjective_list(L, phrase_adverb, B), is_list(B), memberchk(M, B), !,
    append(Written1, [_, _], Written).
ty_cback_chance(L, Written, Lowered, M, Written1, Lowered1) :-
    append(Lowered1, [W], Lowered), Lowered1 = [_, _|_], atom(W),
    ty_adverb(L, M, W), \+ ty_word_class(L, adjective, W),
    append(Written1, [_], Written).
%% Since 1.170.0 an adverb that grades after its adjective
%% ('$ty_avlast'/2) is taken off with a comma before it (`It might be
%% unpleasant, though.').
ty_cback_chance(L, Written, Lowered, M, Written1, Lowered1) :-
    append(Lowered1, [C, W], Lowered), C == ',', Lowered1 = [_, _|_], atom(W),
    '$ty_avlast'(L, Ws), memberchk(W, Ws), ty_adverb(L, M, W),
    append(Written1, [_, _], Written).

%% THE CHANCE OF AN ADVERB BEFORE A NOUN'S ADPOSITION PHRASE (since
%% 1.161.0), the seventeenth's next: where the words read nothing else, an
%% adverb whose word is no adjective's or adposition's, after a word and
%% before an adposition's first word, a noun's word before it, is taken
%% out (a test of the words before reading: the reading cost a sentence of
%% `over and over again in the text' 4.3 million inferences), and a noun
%% phrase alone
%% read so with its adposition phrase there has the adverb on the phrase,
%% np_pp(NP, adv(Adverb, pp(Prep, X))) (`Events now in process.'); the
%% writer writes the adverb before the phrase.
ty_ppadv_chance(L, Written, Lowered, M, A, Written1, Lowered1) :-
    '$ty_noun_pp'(L), '$ty_adp_made'(L),
    append(B, [W, A|R], Lowered), B = [_|_], atom(W), atom(A),
    '$ty_adpf'(A, L), \+ '$ty_adpf'(W, L),
    last(B, N), atom(N), ty_word_class(L, noun, N),
    ty_adverb(L, M, W), \+ ty_word_class(L, adjective, W),
    append(B, [A|R], Lowered1),
    same_length(B, BW), append(BW, [_|RW], Written), append(BW, RW, Written1).

ty_ppadv_put(L, M, A, phrase(np_pp(H, pp(P, X))), phrase(np_pp(H, adv(M, pp(P, X))))) :-
    atom(P), once(( ty_adposition(L, P, [A0|_]), A0 == A )).

%% The words before the last adverb, read plainly or since 1.161.0 with
%% their own last adverb taken off in the same way, once (`Things are right
%% again now.' adj([adv(now, adv(again, right))]), written `Things are now
%% again right.').
ty_cback_read(L, Text, Written, Lowered, Topics, Mood, IR) :-
    (   ty_read_massa_too(L, Text, Written, Lowered, Topics, Mood, IR)
    *-> true
    ;   ty_cback_chance(L, Written, Lowered, M, Written1, Lowered1),
        ty_read_words(L, Text, Written1, Lowered1, Topics, Mood, IR0),
        ty_cback_grade(M, IR0, IR)
    ).

ty_cback_grade(M, copula(T, P, S, adj([A])), copula(T, P, S, adj([adv(M, A)]))) :- ty_cback_adj(A).
%% Since 1.163.0 a copula's noun phrase or adposition phrase takes the
%% adverb after it, as the adverb before it is read (`I was a maroon out
%% there.' adv(out_there, np(maroon, sg, indef, [])), written `I was out
%% there a maroon.').
ty_cback_grade(M, copula(T, P, S, X), copula(T, P, S, adv(M, X))) :- ty_cback_np(X).
ty_cback_grade(M, phrase(adj([A])), phrase(adj([adv(M, A)]))) :- ty_cback_adj(A).
%% Since 1.163.0 the main clause after a subordinate clause first takes
%% it, and a phrase adverb of two words is one adverb (`When the tide came
%% in I was a maroon out there.').
ty_cback_grade(M, sub(K, Main, S), sub(K, Main1, S)) :- nonvar(Main), Main = copula(_, _, _, _), ty_cback_grade(M, Main, Main1).

%% A read of the words, and where it reads nothing, the read of a bare
%% noun whose word is an adjective's too, then of a WordNet noun's chance
%% (since 1.163.0, the front and the back adverb's chances: `Perhaps the
%% dog is at home.', `I was a maroon out there.').
ty_read_massa_too(L, Text, Written, Lowered, Topics, Mood, IR) :-
    (   ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)
    *-> true
    ;   ty_massa_ahead(L, Lowered),
        b_setval('$ty_massa_go', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR),
        b_setval('$ty_massa_go', off),
        \+ ty_massa_stray(L, IR)
    *-> true
    ;   ty_wnn_chance(L, Lowered, Ns),
        ty_ingn_rows(L, Ns, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR)),
        \+ ty_ingn_stray(Ns, IR)
    ).

ty_cback_np(X) :- nonvar(X), ( X = np(_, _, _, _) -> true ; X = np_pp(_, _) -> true ; X = pp(_, _) ).

ty_cback_adj(A) :- atom(A), !.
ty_cback_adj(A) :- nonvar(A), A = adv(_, A1), ( atom(A1) -> true ; nonvar(A1), A1 = adv(_, A2), atom(A2) ).

%% THE PHRASE WORD'S CHANCE (since 1.152.0), the eighteenth: where the
%% words read nothing else, each run of two to four words that the
%% template's ty_adjective_list(L, phrase_adverb, Base) or (L,
%% phrase_adjective, Base) names, its words joined by _ (English:
%% lexicon/phrase_adverb.txt and phrase_adjective.txt, WordNet's in_vain,
%% a_cappella, bona_fide), is one word of that class for the read alone,
%% its word the run's words (`He looked for her in vain.' clause(look,
%% past, pos, pron(3, sg, m), none, [pp(for, pron(3, sg, f)),
%% adv(in_vain)]), `A bona fide offer.', `Constant revision keeps the book
%% au courant.'), the longest run first; since 1.203.0 a noun of the
%% template's ty_noun_list(L, phrase_noun, Base) too (English:
%% lexicon/phrase_noun.txt, WordNet's hell_on_earth, house_of_cards,
%% way_out: `It was hell on earth.' copula(past, pos, pron(3, sg, n),
%% np(hell_on_earth, sg, mass, [])), a noun row of its words and a
%% plural no text has (ty_chance_plural/2), after the adverbs and the
%% adjectives. The reading is kept only where it says each word joined. A run whose first word is `too' or whose last
%% is an article or a word of an adposition's kind is none
%% (ty_pw_words_ok/2). The writer writes such an IR with the same rows,
%% and level 2 asks typology_phrase_word/3.
ty_pw_chance(L, Written, Lowered, Written1, Lowered1, Js) :-
    same_length(Written, Lowered),
    ty_pw_lists(L, Ks), Ks \== [],
    ty_pw_join(Lowered, Written, Ks, Lowered1, Written1, Js), Js \== [].

%% THE CHANCE AGAIN WITH NO NOUN JOINED (since 1.220.0): the runs are
%% joined the longest first, left to right, and a noun's run can take a
%% verb's word: `I thank you very much.' joined WordNet's thank_you and
%% read nothing. Where the words with every run joined read nothing, they
%% are read with the adverbs' and the adjectives' runs alone (a second
%% answer, asked only where the first read none, and only where a noun's
%% run was joined).
ty_pw_chance_again(L, Written, Lowered, Written1, Lowered1, Js) :-
    ty_pw_chance(L, Written, Lowered, Written0, Lowered0, Js0),
    (   Written1 = Written0, Lowered1 = Lowered0, Js = Js0
    ;   memberchk(noun-_-_, Js0),
        same_length(Written, Lowered),
        ty_pw_lists(L, Ks0), exclude([K-_]>>(K == noun), Ks0, Ks), Ks \== [],
        ty_pw_join(Lowered, Written, Ks, Lowered1, Written1, Js), Js \== []
    ).

ty_pw_lists(L, Ks) :-
    findall(K-B, ( member(K-Kind, [adverb-phrase_adverb, adjective-phrase_adjective]), ty_adjective_list(L, Kind, B)
                 ; K = noun, ty_noun_list(L, phrase_noun, B) ), Ks).

ty_pw_join([], [], _, [], [], []).
ty_pw_join([W|Ws], [V|Vs], Ks, [J|Out], [JW|OutW], [K-M-J0|Js]) :-
    ty_pw_at([W|Ws], [V|Vs], Ks, K, M, J0, J, JW, Rest, RestW), !,
    ty_pw_join(Rest, RestW, Ks, Out, OutW, Js).
ty_pw_join([W|Ws], [V|Vs], Ks, [W|Out], [V|OutW], Js) :-
    ty_pw_join(Ws, Vs, Ks, Out, OutW, Js).

ty_pw_at(Ws, Vs, Ks, K, M, J0, J, JW, Rest, RestW) :-
    member(N, [4, 3, 2]), length(Run0, N), append(Run0, Rest, Ws), maplist(atom, Run0),
    ty_pw_comma(Run0, Run, C),
    ty_pw_words_ok(Run, Rest),
    atomic_list_concat(Run, '_', M),
    member(K-B, Ks), ty_lex_base_read(B), '$ty_lexw'(B, M), !,
    length(RunW0, N), append(RunW0, RestW, Vs), ty_pw_comma(RunW0, RunW, _),
    atomic_list_concat(Run, ' ', J0), atomic_list_concat(RunW, ' ', JW0),
    atom_concat(J0, C, J), atom_concat(JW0, C, JW).

%% A WORD SAID TWICE AROUND `AND' (since 1.157.0): where the words hold
%% a run X and X that the phrase word lists name (more_and_more,
%% again_and_again, over_and_over), the phrase word's chance is tried
%% before any other reading: `He grew more and more disgusted.' read
%% `grew more' and `disgusted more', two verbs of one subject, and `He
%% works more and more.' adv(and([more, more])).
%% A PHRASE ADVERB OF TWO ADVERBS' WORDS (since 1.160.0), of a list the
%% template's ty_adjective_list(L, phrase_adverb, List) gives, is tried
%% here too: `He hardly ever goes.' read hardly and ever, two adverbs,
%% where the words are one, adv(hardly_ever). Each way is asked where the
%% words hold its word, one table of the two ('$ty_redupw'/3: `and', and
%% such a phrase's second word): a clause of each asked at every read
%% cost Italian's round trips 1 634 inferences more.
ty_redup_chance(L, Written, Lowered, Written1, Lowered1, Js) :-
    '$ty_redupw'(L, W, K), memberchk(W, Lowered), !,
    ty_redup_way(K, W, L, Written, Lowered, Written1, Lowered1, Js).

ty_redup_way(pw2, _, L, Written, Lowered, Written1, Lowered1, Js) :-
    ty_pw_chance(L, Written, Lowered, Written1, Lowered1, Js),
    once(( member(_-Mj-_, Js), '$ty_pw2'(Mj, L) )).
ty_redup_way(and, A, L, Written, Lowered, Written1, Lowered1, Js) :-
    once(( append(_, [X, A, X|_], Lowered), atom(X),
           atomic_list_concat([X, A, X], '_', M),
           ty_pw_lists(L, Ks), member(_-B, Ks), ty_lex_base_read(B), '$ty_lexw'(B, M) )),
    ty_pw_chance(L, Written, Lowered, Written1, Lowered1, Js),
    once(( member(_-Mj-_, Js), atomic_list_concat([X, A, X], '_', Mj) )).

%% A GRADING RUN (since 1.202.0): a run of the template's
%% ty_adjective_list(L, grade_adverb, List) row before an adjective's word
%% (ty_grade_adj/3) is one adverb that grades it, for every chance of the
%% read (ty_read_one/4), the words read as written where it reads nothing:
%% `It was more than dubitable.' read none, and `The room was far from
%% clean.' ap(far, pp(from, np(clean, sg, mass, []))), where the words are
%% adj([adv(far_from, clean)]); `It was more than dubitable whether the
%% friend was as influential as she thought.' An adposition's word is no
%% phrase word's last (ty_pw_words_ok/2), so `more than an echo' and `far
%% from home' read as they did ('$ty_gradey'/2, the runs' last words,
%% asked first).
ty_grade_join(L, Lo, Wr, Lo1, Wr1, M, J) :-
    append(F, [X, Y, A0|R], Lo), '$ty_gradew'(L, Y, X, M), atom(A0),
    ( atom_concat(A, ',', A0) -> true ; A = A0 ),
    ( ty_word_class(L, adjective, A) -> true ; A == A0, R = [than|_], ty_grade_cmp(L, A) ),
    ty_grade_adj(L, Y, A), !,
    length(F, N), length(FW, N), append(FW, [VX, VY|RW], Wr),
    atomic_list_concat([X, Y], ' ', J), atomic_list_concat([VX, VY], ' ', JW),
    append(F, [J, A0|R], Lo1), append(FW, [JW|RW], Wr1).

%% A comparative's word of one word right before `than' that a noun's row
%% has too (since 1.211.0: `right smart steeper than', WordNet's noun
%% `steeper' a vessel), as ty_cmp_word/4 reads it there.
ty_grade_cmp(L, W) :-
    ty_comparative(L, _, Short, Endings),
    member(BE-WE, Endings), ty_cmp_base(BE, WE, W, B),
    once(ty_adjective(L, _, _, _, B)),
    ty_cmp_short(Short, B), ty_cmp_form(Endings, B, W1), W1 == W, !.

%% The adjective a grading run grades: after a run whose last word is no
%% adposition's, any (`anything but kind'); else a word no noun's row has,
%% or one the template's rank lists (ty_adjective_list(L, rank, Base) and
%% ty_noun_list(L, rank, Base), English: SemCor's lexicon/known_adj.txt and
%% known_noun.txt) rank higher as an adjective than as a noun: `far from
%% clean', `far from tidy', but `far from home' (a noun of rank 77, an
%% adjective of 609) an adposition phrase.
ty_grade_adj(L, Y, _) :- \+ ty_adposition(L, _, [Y]), !.
ty_grade_adj(L, _, A) :- \+ ty_word_class(L, noun, A), !.
ty_grade_adj(L, _, A) :-
    ty_adjective_list(L, rank, AB), ty_noun_list(L, rank, NB), !,
    ty_lex_rank(AB, A, RA), ty_lex_rank(NB, A, RN), RA @< RN.

%% A word's rank in lexicon/Base.txt, its line (none: inf), the file read
%% once, at its first ask.
ty_lex_rank(Base, W, R) :-
    (   '$ty_lexr_read'(Base) -> true ; ty_local(ty_lex_rank_add(Base)) ),
    ( '$ty_lexr'(Base, W, R0) -> R = R0 ; R = inf ).

ty_lex_rank_add(Base) :-
    assertz('$ty_lexr_read'(Base)),
    (   ty_lexicon_file(Base, File)
    ->  read_file_to_codes(File, Codes), atom_codes(Text, Codes),
        atomic_list_concat(Lines, '\n', Text),
        forall(( nth1(I, Lines, W), W \== '' ), ( '$ty_lexr'(Base, W, _) -> true ; assertz('$ty_lexr'(Base, W, I)) ))
    ;   true
    ).

%% A run's last word may carry the comma after it (since 1.153.0: `Of
%% course, she arrived late.'): the run is its words, the joined word
%% keeps the comma, and the row is the words alone.
ty_pw_comma(Run0, Run, C) :-
    append(Front, [Z0], Run0),
    (   atom_concat(Z, ',', Z0), Z \== '' -> C = ',' ; Z = Z0, C = '' ),
    append(Front, [Z], Run).

%% A phrase word's words: none first `too' but the last words (`He had a
%% drop too much to drink.'; since 1.176.0 `The professors teach too
%% much.' adv(too_much)), none last an article or a word of an
%% adposition's kind (`Quite a walk.' would be a command, out_of an
%% adposition already), and since 1.210.0 none that ends in `times' before a
%% number's word (`Four times three equals twelve.' is no four_times).
ty_pw_words_ok(Run, Rest) :-
    Run = [F|_], ( F == too -> Rest == [] ; true ),
    last(Run, Z), \+ memberchk(Z, [a, an, the, of, to, for, with, by, from, at, into, than, as, that]),
    ty_pw_times_ok(Z, Rest).

%% A last word `times' before a number's word (since 1.210.0), asked of the
%% phrase adverb first too (since 1.226.0, ty_cfront_pw_chance/7).
ty_pw_times_ok(Z, Rest) :-
    \+ ( Z == times, nonvar(Rest), Rest = [N|_], atom(N), ( ty_number_noun(N) -> true ; N == one ) ).

ty_pw_rows(L, Js, G) :-
    setup_call_cleanup(ty_local(forall(member(J, Js), ty_pw_row(L, J, assertz))), G,
                       ty_local(forall(member(J, Js), ty_pw_row(L, J, retract)))).

ty_pw_row(L, adverb-M-W, Do) :-
    ignore(call(Do, ty_adverb(L, M, W))),
    ignore(( ty_adjunct_front(L, Kj), ty_pw_jfirst(Do, L, W, Kj) )),
    ty_pw_avw(Do, L, W).
ty_pw_row(L, adjective-M-W, Do) :- ignore(call(Do, ty_adjective(L, M, any, any, W))).
ty_pw_row(L, noun-M-W, Do) :- ty_chance_plural(W, P), ignore(call(Do, ty_noun(L, M, none, unknown, W, P))).

%% And grade an adjective (since 1.156.0: `Grew more and more
%% disgusted.'), an adverb's word before one ('$ty_avw'/2), for the read
%% alone.
ty_pw_avw(assertz, L, W) :-
    (   \+ '$ty_avw'(W, L), ty_av_word_ok(L, W)
    ->  assertz('$ty_avw'(W, L)), assertz('$ty_pw_avw'(L, W))
    ;   true
    ).
ty_pw_avw(retract, L, W) :-
    ( retract('$ty_pw_avw'(L, W)) -> retract('$ty_avw'(W, L)) ; true ).

%% An adverb's phrase word may begin a front adjunct (since 1.153.0: `Of
%% course, she arrived late.'), as the load's adverbs may ('$ty_jfirst'/3),
%% for the read alone.
ty_pw_jfirst(assertz, L, W, Kj) :-
    \+ '$ty_jfirst'(L, W, _),
    assertz('$ty_jfirst'(L, W, Kj)), assertz('$ty_pw_jf'(L, W)).
ty_pw_jfirst(retract, L, W, Kj) :-
    retract('$ty_pw_jf'(L, W)), retract('$ty_jfirst'(L, W, Kj)).

ty_pw_used(Js, IR) :- forall(member(_-M-_, Js), ty_pw_in(M, IR)).

ty_pw_in(M, T) :- T == M, !.
ty_pw_in(M, T) :- compound(T), T =.. [_|As], member(A, As), ty_pw_in(M, A), !.

%% The phrase words of an IR (the writer's), a row of each kind whose list
%% has it: written as its words, where the words read back as the IR
%% (`She was in love.' reads in(she, love) first, so the writer finds no
%% words for adj([in_love]) alone).
ty_ir_pw(L, IR, Js) :-
    findall(K-M-W, ( ty_pw_atom(IR, M), typology_phrase_word(L, K, M),
                     atomic_list_concat(Ps, '_', M), atomic_list_concat(Ps, ' ', W) ), Js0),
    sort(Js0, Js), Js \== [].

ty_pw_atom(T, M) :- atom(T), !, sub_atom(T, _, 1, _, '_'), M = T.
ty_pw_atom(T, M) :- compound(T), T =.. [_|As], member(A, As), ty_pw_atom(A, M).

%% A word of several words that the phrase word's chance reads as one, of
%% Kind adverb or adjective (WordNet's in_vain, bona_fide), where no row
%% of the kind has it.
typology_phrase_word(L, K, M) :-
    atom(M),
    (   member(K-Kind, [adverb-phrase_adverb, adjective-phrase_adjective]),
        ty_adjective_list(L, Kind, B), ty_lex_base_read(B), '$ty_lexw'(B, M),
        atomic_list_concat(Run, '_', M), ty_pw_words_ok(Run, [])
    ;   K = noun, ty_noun_list(L, phrase_noun, B), ty_lex_base_read(B), '$ty_lexw'(B, M),
        atomic_list_concat(Run, '_', M), ty_pw_words_ok(Run, [])
    ;   K = adverb, ty_adjective_list(L, grade_adverb, Gs), memberchk(M, Gs)
    ),
    \+ typology_meaning(L, K, M).

%% THE PARTICIPLE'S CHANCE (since 1.154.0), the nineteenth: where the
%% words read nothing else and hold a word in -ing after their first, a
%% relative clause whose gap is its subject may have a marker of no words
%% where its clause is in the tense gerund ('$ty_ingrel' on): `The balcony
%% overlooking the ballroom.' is phrase(rel(np(balcony, sg, def, []),
%% clause(overlook, gerund, pos, gap, np(ballroom, sg, def, [])))), `He
%% wrote a note expressing his regret.' The writer writes such a clause
%% with no marker (ty_rel_part//7, ty_ing_rel/2), whatever the chance.
ty_ingrel_chance(L, [_|Ws]) :-
    '$ty_ger_made'(L),
    once(( member(W, Ws), atom(W), atom_concat(_, ing, W) )).

%% THE CHANCE OF A RELATIVE CLAUSE OF NO MARKER IN A PHRASE (since 1.154.0),
%% the twentieth: where the words read nothing else, a phrase alone or a
%% copula's predicate may hold a relative clause of no marker ('$ty_zrel'
%% on: `The problem he faced.' is phrase(rel(np(problem, sg, def, []),
%% clause(face, past, pos, pron(3, sg, m), gap)))), which ty_rel//4 refuses
%% in every other read: `The boy drinks water.' would be the boy that
%% drinks water. Only in a language whose relative clause of an object
%% takes a marker of no words (ty_relative/4 with []).
ty_zrel_chance(L, [_, _, _|_]) :-
    once(ty_relative(L, _, [], _)).

%% Such a clause's subject is a personal pronoun other than `it', and its
%% head no bare mass noun: `The city fathers tried vainly to find a
%% solution.' was the city that fathers tried, `There's a slight chance it
%% will work.' the chance that it will work, `Even firing at close range he
%% missed.' the close range that he missed.
ty_zrel_ok(NP, C) :-
    nonvar(NP), NP = np(_, _, D, _), D \== mass,
    nonvar(C), C = clause(_, _, _, S, _, _), nonvar(S),
    S = pron(_, _, G), G \== n.

%% THE CHANCE OF AN INFINITIVE AFTER IT (since 1.154.0), the twenty-first:
%% where the words read nothing else, begin with `it' and hold `to', any
%% adjective may take an infinitive where the copula's subject is pron(3,
%% sg, n) ('$ty_itinf' on, ty_it_inf//2): `It is dangerous to tailgate
%% another vehicle.' is copula(present, pos, pron(3, sg, n),
%% adj([ap(dangerous, inf(tailgate, np(vehicle, sg, another, [])))])),
%% where the adjective is said of the infinitive (logic.pl). The writer
%% writes it whatever the chance. Only as a chance: in every read, `It is
%% close to home.' would lose its adposition phrase (ty_to_verb_noun/3).
%% The same chance reads a clause after such an adjective (since 1.160.0,
%% ty_adjs//3), where the words hold a clause mark's, a question mark's or
%% a question word's word: `It is not known who created this piece.'
ty_itinf_chance(L, Ws0) :-
    '$ty_inf_made'(L),
    %% `it' first, or second after the copula of a question (since 1.218.0:
    %% `Is it true that the dog barks?')
    ( Ws0 = [W|Ws], memberchk(W, [it, 'it''s']) -> true ; Ws0 = [_, it|Ws] ),
    ( memberchk(to, Ws) -> true ; ty_itcl_word(L, Ws) ).

ty_itcl_word(L, Ws) :-
    member(W, Ws), atom(W),
    ( ty_clause_mark(L, [W|_]) ; ty_question_clause_mark(L, [W|_]) ; ty_wh_word(L, _, [W|_]) ), !.

%% An IR of such an adjective (the writer reads its words back so): a
%% copula, or a subordinate clause's two. Not a walk of the whole IR: asked
%% of every IR written, one cost each language's bench 0.6 % more
%% inferences.
ty_ir_itinf(copula(_, _, S, adj(As))) :-
    S == pron(3, sg, n),
    member(X, As), nonvar(X), X = ap(_, I), nonvar(I), ( functor(I, inf, _) ; I = that(_) ; I = q(_) ), !.
ty_ir_itinf(sub(_, A, B)) :- ( ty_ir_itinf(A) -> true ; ty_ir_itinf(B) ).
ty_ir_itinf(question(C)) :- ty_ir_itinf(C).

%% THE CHANCE OF ADJECTIVES JOINED BY A COMMA (since 1.155.0), the
%% twenty-second: where the words read nothing else, the comma is taken
%% off a word of an adjective that stands before another adjective's word,
%% and the words are read so: `The big, red dog sleeps.' is the IR of `The
%% big red dog sleeps.', np(dog, sg, def, [big, red]), which the writer
%% writes with no comma. Only as a chance, and before the read: a comma
%% read after each adjective of every text cost Spanish's round trips 0.4 %
%% more inferences (the first cut, in ty_adjs//5).
ty_acomma_chance(L, Ws, Ws1) :-
    ty_comma_mark(L, M),
    ty_acomma_drop(Ws, L, M, Ws1, F), F == yes.

%% The adjectives stand before a noun: the word after them is there and
%% begins no adposition phrase (`Sat completely still, sick with envy.' is
%% no noun phrase of `sick').
ty_acomma_noun_after([W|Ws], L, M) :-
    atom(W), ( atom_concat(A, M, W) -> true ; A = W ),
    (   ty_adjective(L, _, _, _, A), Ws = [_|_], ty_acomma_noun_after(Ws, L, M) -> true
    ;   \+ ty_adjective(L, _, _, _, A), \+ ty_adposition(L, _, [A|_])
    ).

ty_acomma_drop([], _, _, [], no).
ty_acomma_drop([W|Ws], L, M, [W1|Ws1], F) :-
    (   Ws = [W2|_], atom(W), atom_concat(A1, M, W), A1 \== '', atom(W2),
        ( atom_concat(A2, M, W2) -> true ; A2 = W2 ),
        ty_adjective(L, _, _, _, A2), ty_adjective(L, _, _, _, A1),
        \+ ty_adposition(L, _, [A2|_]), ty_acomma_noun_after(Ws, L, M)
    ->  W1 = A1, F = yes, ty_acomma_drop(Ws, L, M, Ws1, _)
    ;   W1 = W, ty_acomma_drop(Ws, L, M, Ws1, F)
    ).

%% THE CHANCE OF A PHRASE BEFORE THE SUBJECT (since 1.155.0), the
%% twenty-third: where the words read nothing else and a comma stands
%% after a word, a sentence may be dep(P, Main) or two statements joined
%% by the comma
%% ('$ty_dep' on, ty_sentence//2), and a gerund be read where its own
%% chance would read one ('$ty_ger': `Stiffening his shoulders, he
%% prepared to advance.', `Observant and thoughtful, he was given to
%% asking sagacious questions.').
ty_dep_chance(L, Ws) :-
    ty_comma_mark(L, M),
    once(( member(W, Ws), atom(W), atom_concat(_, M, W) )).

%% In that chance, a word right before the comma that the adjective-
%% adverb's chance would take (typology_chance_adverb/2) is an adverb too
%% (since 1.160.0: `Replied offhand, his mind a million miles away.').
ty_dep_aadv(L, Ws, W) :-
    ty_comma_mark(L, M),
    member(W1, Ws), atom(W1), atom_concat(W, M, W1), W \== '',
    typology_chance_adverb(L, W), !.

%% A gerund alone's last adjunct whose object is a relative clause of no
%% marker with a personal pronoun's subject (since 1.170.0, ty_sentence//2).
ty_ger_zrel(L, Js, Ws) :-
    nonvar(Js), last(Js, J), nonvar(J), J = pp(_, R), nonvar(R), R = rel(_, C),
    compound(C), arg(4, C, Sb), nonvar(Sb), Sb = pron(_, _, G), G \== n,
    append(_, [B, P|_], Ws), atom(P), ty_pronoun(L, s, [P], _), atom(B),
    \+ ty_relative(L, _, [B], _), !.

%% THE CHANCE OF A PARTICIPLE'S PHRASE BEFORE THE SUBJECT WITH NO COMMA
%% (since 1.170.0), the twenty-third's next: where the words read nothing
%% else, the first or the second is in -ing and a subject's personal
%% pronoun stands after a word later, the comma is put after that word and
%% the words read as the twenty-third's chance reads them, a dep(P, Main)
%% only (`Even firing at close range he missed.' dep(ger(fire, none,
%% [adv(even), pp(at, np(range, sg, mass, [close]))]), clause(miss, past,
%% pos, pron(3, sg, m), none))).
ty_gcomma_chance(L, Written, Lowered, Written1, Lowered1) :-
    '$ty_ger_made'(L),
    Lowered = [W1, W2|_], atom(W1), atom(W2),
    ( atom_concat(_, ing, W1) -> true ; atom_concat(_, ing, W2) ),
    ty_comma_mark(L, M),
    append(F, [B, P|R], Lowered), F = [_|_], atom(B), atom(P),
    ty_pronoun(L, s, [P], _), \+ atom_concat(_, M, B),
    atom_concat(B, M, BM),
    append(F, [BM, P|R], Lowered1),
    length(F, N), length(FW, N), append(FW, [BW, PW|RW], Written),
    atom_concat(BW, M, BWM), append(FW, [BWM, PW|RW], Written1).

%% THE CHANCE OF AN INFINITIVE AS A COPULA'S PREDICATE (since 1.155.0),
%% the twenty-fourth: where the words read nothing else and a copula's
%% word stands before the infinitive's mark, a copula's predicate may be
%% an infinitive ('$ty_binf' on, ty_predicate_in//3): `Their answer was to
%% sue me.' is copula(past, pos, of(pron(3, pl, _), np(answer, sg, def, [])),
%% inf(sue, pron(1, sg, _))). Only as a chance: `He is to blame.' and `The
%% meeting is to start at noon.' say no such thing.
ty_binf_chance(L, Ws) :-
    '$ty_inf_made'(L),
    ty_infinitive_mark(L, [M]),
    append(_, [W, M|_], Ws), memberchk(W, [is, was, are, were, be, 'it''s']), !.

%% THE CHANCE OF THINGS JOINED (since 1.156.0), the twenty-fifth: where
%% the words read nothing else and hold a conjunction's first word, a
%% sentence may be two commands joined ('$ty_cand' on, ty_sentence//2:
%% `Upend the box and empty the contents.') and a copula's predicate two
%% predicates joined (ty_predicate_in//3: `The nomination was brief and to
%% the point.', `The factor is not nitrate but phosphate.'). A copula
%% denied is never a predicate of `but' there (ty_neg_jpred/1): `is not
%% nitrate but phosphate' says not(nitrate) but phosphate.
ty_cand_chance(L, Ws) :-
    '$ty_commands'(L),
    ty_cand_words(L, Ws).

ty_cand_words(L, Ws) :-
    \+ \+ ( member(K, [and, or, but, nor, rather]), ty_conjunction_first(L, K, W), memberchk(W, Ws) ).

ty_it_inf(S0, S0) :-
    (   var(S0) -> true ; nb_current('$ty_itinf', on) ),
    nb_current('$ty_csubj', S), S == pron(3, sg, n).

%% A participle after a copula's adposition phrase is its subject's, not the
%% phrase's noun's (`The army was in the field awaiting action.'): no such
%% reading.
ty_ingrel_bad(T) :-
    compound(T),
    (   T = copula(_, _, _, P), nonvar(P), P = pp(_, R), nonvar(R), R = rel(_, C),
        nonvar(C), C =.. [clause, _, Tn|_], Tn == gerund
    ->  true
    ;   T =.. [_|Xs], member(X, Xs), ty_ingrel_bad(X)
    ), !.

%% A relative clause of the participle: no marker, its gap the subject (and
%% its head no subordinator's first word: `He died while undergoing
%% surgery.' read `while' as a noun),
%% its clause in the tense gerund, with an object (`A succession of stalls
%% offering soft drinks.' read `stalls offering', then `offering soft', and
%% the verb `drinks'; `a period of fence mending to substantive changes'
%% was the fence that mends), and its head no bare mass noun (`He had
%% trouble expressing the affection he felt.').
ty_ing_rel(C, Ws) :-
    Ws == [], nonvar(C), C = clause(V, T, _, S, O, _), T == gerund,
    nonvar(S), S = gap(_, _, r(s, _)),
    ty_ing_rel_object(V, O).

%% An object, or none after a phrasal verb (since 1.211.0: `With the cross
%% of Jesus marching on before.').
ty_ing_rel_object(V, O) :-
    (   O \== none -> true
    ;   atom(V), sub_atom(V, _, 1, _, '_')
    ).

%% THE ADJECTIVE-ADVERB'S CHANCE (since 1.150.0), the sixteenth: where the
%% words read nothing else, the last word, an adjective's word that no
%% adverb's row has and that the template's ty_adjective_list(L, adverb,
%% Base) names (English: lexicon/every_adverb.txt, WordNet's adverbs, which
%% the import keeps no row of where the word is an adjective's), is an
%% adverb of its own word for the read alone (a ty_adverb/3 row): `He
%% repeated her remarks verbatim.' clause(repeat, ..., [adv(verbatim)]),
%% `They meet monthly.', `He pointed heavenward.'. The reading is kept only
%% where it says adv(W). The writer writes such an IR the same way, and
%% level 2 asks typology_chance_adverb/2.
ty_aadv_chance(L, Ws, W) :-
    last(Ws, W), atom(W),
    typology_chance_adverb(L, W).

typology_chance_adverb(L, W) :-
    atom(W), ty_word_class(L, adjective, W), \+ ty_adverb(L, _, W),
    \+ ty_word_class(L, adposition, W),
    ty_adjective_of(L, adverb, W).

ty_aadv_rows(L, W, G) :-
    setup_call_cleanup(ty_local(assertz(ty_adverb(L, W, W))), G, ty_local(ignore(retract(ty_adverb(L, W, W))))).

ty_aadv_used(W, T) :-
    compound(T),
    (   T = adv(X), X == W -> true
    ;   T =.. [_|Args], member(A, Args), ty_aadv_used(W, A) -> true
    ).

ty_ir_aadv(L, T, W) :-
    compound(T),
    (   T = adv(W), atom(W), typology_chance_adverb(L, W) -> true
    ;   T =.. [_|Args], member(A, Args), ty_ir_aadv(L, A, W) -> true
    ).

%% THE CHANCE OF AN ADVERB BEFORE A CLAUSE OBJECT (since 1.165.0): where the
%% words read nothing else, an adverb whose word is no adposition's (an
%% adjective's too: `further'), right after a verb's form ('$ty_vfirst'/3) that is not the
%% first word but one, is taken out, and a clause read so whose object is a
%% clause (that(C)) has the adverb as its own adjunct, first: `He hoped
%% secretly she would change her mind.' clause(hope, past, pos, pron(3, sg,
%% m), that(...), [adv(secretly)]), `Stated further that he would not
%% cooperate with them.'. A test of the words before reading; asked of
%% every clause object as a reading of its own (1.164.0's first cut), the
%% adverb cost English's bench 18 500 inferences for two lines. The writer
%% writes the adverb last, which reads as the inner clause's; such an IR
%% is written where the words read back.
ty_ocadv_chance(L, Written, Lowered, M, Written1, Lowered1) :-
    append(B, [W|R], Lowered), B = [_|_], R = [_, _|_], atom(W),
    last(B, V), atom(V), '$ty_vfirst'(V, L, _),
    ty_adverb(L, M, W), \+ ty_word_class(L, adposition, W),
    append(B, R, Lowered1),
    same_length(B, BW), append(BW, [_|RW], Written), append(BW, RW, Written1).

ty_ocadv_put(M, clause(V, T, P, S, O), clause(V, T, P, S, O, [adv(M)])) :- ty_ocadv_obj(O), !.
ty_ocadv_put(M, clause(V, T, P, S, O, Js), clause(V, T, P, S, O, [adv(M)|Js])) :- ty_ocadv_obj(O).

ty_ocadv_obj(O) :- nonvar(O), O = that(_).

%% THE CHANCE OF AN ADVERB MADE OF AN ADJECTIVE (since 1.165.0), the last
%% but one: where the words read nothing else, a word no row of any class
%% has whose last letters are an adverb's ending of the template's
%% ty_adverb_ending(L, Pairs) row, an adjective's word with the pair's
%% ending in their place (English [y-ily, ic-ically, le-ly, ''-ly]), is an
%% adverb of its own word for the read alone, as a phrase word's chance
%% makes one (ty_pw_rows/3: an adverb's row, a front adjunct's first word,
%% an adverb that grades an adjective), and the words are read again with
%% every chance before it (once: '$ty_madv'): `The ballroom echoed
%% hollowly.' clause(echo, past, pos, np(ballroom, sg, def, []), none,
%% [adv(hollowly)]), `They tried to deal with this painful subject
%% jocularly.', `Explain the phenomenon neurobiologically.'. WordNet's
%% adverbs have none of these words. The reading is kept only where it
%% says each such word. The
%% writer writes such an IR with the same rows, and level 2 asks
%% typology_made_adverb/2.
ty_madv_chance(L, Ws, Js) :-
    ty_adverb_ending(L, _),
    findall(adverb-W-W, ( member(W0, Ws), atom(W0), ( atom_concat(W, ',', W0) -> true ; W = W0 ),
                          typology_made_adverb(L, W) ), Js0),
    sort(Js0, Js), Js \== [].

typology_made_adverb(L, W) :-
    atom(W), ty_adverb_ending(L, Pairs),
    once(( member(BE-AE, Pairs), atom_concat(Stem, AE, W), atom_length(Stem, N), N >= 2,
           atom_concat(Stem, BE, B), ty_word_class(L, adjective, B) )),
    \+ ty_word_class(L, adverb, W), \+ ty_word_class(L, adjective, W),
    \+ ty_word_class(L, noun, W), \+ ty_word_class(L, verb, W),
    \+ ty_word_class(L, adposition, W).

ty_ir_madv(L, IR, Js) :-
    ty_adverb_ending(L, _),
    findall(adverb-W-W, ( ty_madv_atom(IR, W), typology_made_adverb(L, W) ), Js0),
    sort(Js0, Js), Js \== [].

ty_madv_atom(T, W) :- atom(T), !, W = T.
ty_madv_atom(T, W) :- compound(T), T =.. [_|As], member(A, As), ty_madv_atom(A, W).

%% THE CHANCE OF AN ADVERB AS A COPULA'S PREDICATE (since 1.165.0), the
%% last: where the words read nothing else, a word of the template's
%% ty_adjective_list(L, predicate, Bases) whose word is no adjective's
%% (English here, there, out, up, down, ...) is an adjective of its own
%% word for the read alone, as `away' and `home' are adjectives of the
%% lexicon, and the words are read again with every chance before it
%% (once: '$ty_madv'); the reading is kept only where a copula's predicate
%% holds one: `The book is here.' copula(present, pos, np(book, sg, def,
%% []), adj([here])), `A zillion people were there.', `The runner was out on
%% a play by the shortstop.' adj([ap(out, pp(on, ...))]). The writer writes
%% such an IR with the same rows, and level 2 asks
%% typology_place_adjective/2.
ty_padv_chance(L, Ws, As) :-
    ty_adjective_list(L, predicate, Bs), is_list(Bs),
    findall(W, ( member(W0, Ws), atom(W0), ( atom_concat(W, ',', W0) -> true ; W = W0 ),
                 memberchk(W, Bs), \+ ty_word_class(L, adjective, W) ), As0),
    sort(As0, As), As \== [].

typology_place_adjective(L, W) :-
    atom(W), ty_adjective_list(L, predicate, Bs), is_list(Bs), memberchk(W, Bs),
    \+ ty_word_class(L, adjective, W).

%% (since 1.206.0 an object's complement too: `Having one's hackles up.'
%% ger(have, oc(..., adj([up])), []))
ty_padv_used(Ws, T) :-
    compound(T),
    (   ty_padv_adjs(T, Xs), is_list(Xs), member(X, Xs), ty_padv_head(X, A), memberchk(A, Ws) -> true
    ;   T =.. [_|Args], member(X, Args), ty_padv_used(Ws, X) -> true
    ).

%% Since 1.167.0 the chance reads the words with their last adverb taken
%% off where they read nothing so, and that adverb grades the predicate as
%% the back adverb's chance's does (`The stock market is down today.'
%% adj([adv(today, down)]), `You shouldn't be up here.'): under the rows
%% the words with it read a wrong reading first (`down today' a noun
%% phrase) and the back adverb's chance is never asked.
ty_padv_back(L, Text, Lowered, M, Text1) :-
    atom(Text), last(Lowered, W), atom(W),
    ty_adverb(L, M, W), \+ ty_word_class(L, adjective, W),
    atom_length(W, N), sub_atom(Text, Bf, N, Af, W), Af =< 2,
    sub_atom(Text, _, Af, 0, P), \+ sub_atom(P, _, _, _, ' '),
    Bf1 is Bf - 1, Bf1 > 0, sub_atom(Text, Bf1, 1, _, ' '), !,
    sub_atom(Text, 0, Bf1, _, Pre), atom_concat(Pre, P, Text1).

%% The predicate's word, under the adverbs that grade it (since 1.167.0:
%% `The stock market is down today.' adj([adv(today, down)])).
ty_padv_head(X, A) :- atom(X), !, A = X.
ty_padv_head(X, A) :- nonvar(X), ( X = ap(A0, _) -> ty_padv_head(A0, A) ; X = adv(_, Y), ty_padv_head(Y, A) ).

ty_ir_padv(L, T, As) :- findall(A, ty_ir_padv_one(L, T, A), As0), sort(As0, As), As \== [].

ty_padv_adjs(copula(_, _, _, adj(Xs)), Xs).
ty_padv_adjs(oc(_, adj(Xs)), Xs).

ty_ir_padv_one(L, T, A) :-
    compound(T),
    (   ty_padv_adjs(T, Xs), is_list(Xs), member(X, Xs), ty_padv_head(X, A), typology_place_adjective(L, A)
    ;   T =.. [_|Args], member(X, Args), ty_ir_padv_one(L, X, A)
    ).

%% A verb's participle (in -ed or -en) or its form in -ing whose word is no
%% adjective's and no noun's.
typology_part_adjective(L, W) :-
    atom(W),
    ( sub_atom(W, _, 2, 0, ed) -> true ; sub_atom(W, _, 2, 0, en) -> true ; sub_atom(W, _, 3, 0, ing) ),
    \+ ty_word_class(L, adjective, W), \+ ty_word_class(L, noun, W),
    (   (   sub_atom(W, _, 3, 0, ing) -> once(ty_ing_word(L, _, W))
        ;   once(ty_participle_word(L, _, W))
        )
    ->  true
    ;   ty_wn_participle(L, W)
    ).
%% A PARTICIPLE OF A VERB NO ROW HAS (since 1.200.0): a word in -ing or -ed
%% whose verb is of the template's command list, WordNet's verbs that no
%% row has ('$ty_cmdv'/2: the import takes no rare verb sense of a known
%% word), its base the word less -ing or -ed, less -d, with an e before
%% -ing, with a doubled last letter or y for -ied: `A dizzying pace.',
%% `Embargoed publications.', `Gently pattering rain.', `Archaized
%% craftwork.'.
ty_wn_participle(L, W) :-
    '$ty_cmd_made'(L),
    (   atom_concat(B0, ing, W) -> ( B = B0 ; atom_concat(B0, e, B) ; ty_undouble(B0, B) )
    ;   atom_concat(B0, ed, W) -> ( B = B0 ; atom_concat(B0, e, B) ; ty_undouble(B0, B) ; atom_concat(B1, i, B0), atom_concat(B1, y, B) )
    ),
    atom_length(B, N), N >= 3,
    '$ty_cmdv'(B, L), !.

ty_undouble(B0, B) :-
    atom_length(B0, N), N >= 3,
    sub_atom(B0, _, 1, 0, C), N1 is N - 2, sub_atom(B0, N1, 1, _, C),
    sub_atom(B0, 0, _, 1, B).
%% Or (since 1.196.0) a word of grammar that is an adjective after a
%% determiner, ty_adjective_list(L, after_determiner, Words).
typology_part_adjective(L, W) :-
    atom(W), ty_adjective_list(L, after_determiner, Ds), is_list(Ds), memberchk(W, Ds).

ty_padj_rows(L, As, G) :-
    setup_call_cleanup(ty_local(forall(member(A, As), assertz(ty_adjective(L, A, any, any, A)))), G,
                       ty_local(forall(member(A, As), ignore(retract(ty_adjective(L, A, any, any, A)))))).

ty_padj_used(Ws, T) :-
    compound(T),
    (   T = np(_, _, _, As), is_list(As), member(A, As), ty_padj_mod(A, A1), memberchk(A1, Ws) -> true
    ;   T =.. [_|Args], member(X, Args), ty_padj_used(Ws, X) -> true
    ).

ty_ir_padj(L, T, As) :- findall(A, ty_ir_padj_one(L, T, A), As0), sort(As0, As), As \== [].

ty_ir_padj_one(L, T, A) :-
    compound(T),
    (   T = np(_, _, _, As), is_list(As), member(A0, As), ty_padj_mod(A0, A), typology_part_adjective(L, A)
    ;   T =.. [_|Args], member(X, Args), ty_ir_padj_one(L, X, A)
    ).

%% A noun phrase's modifier that is the chance's adjective: the adjective
%% itself, or since 1.194.0 graded by an adverb (`A heavily constructed
%% car.' np(car, sg, indef, [adv(heavily, constructed)])).
ty_padj_mod(A, A) :- atom(A), !.
ty_padj_mod(adv(_, A), A) :- atom(A).

%% A clause's verb in an IR, at any depth.
ty_ir_verb(T, V) :-
    compound(T),
    (   ( T = clause(V0, _, _, _, _) ; T = clause(V0, _, _, _, _, _) ), V0 == V -> true
    ;   T =.. [_|As], member(A, As), ty_ir_verb(A, V) -> true
    ).

%% A verb's meaning of a verb and a particle that no row has (since
%% 1.148.0), Verb_Particle; since 1.172.0 the verb may be one of the
%% command list no row has.
typology_phrasal_chance(L, M) :-
    atom(M), '$ty_phrasal_made'(L),
    atomic_list_concat([B, Pt], '_', M),
    '$ty_particle'(Pt, L),
    ( typology_meaning(L, verb, B) -> true ; typology_command_verb(L, B) ),
    \+ ty_phrasal(L, M, _, _, _).

%% An IR's verbs of such a meaning, writing.
ty_ir_pvc(L, IR, Ps) :-
    '$ty_phrasal_made'(L),
    findall(B-Pt, ( ty_ir_verb_any(IR, M), typology_phrasal_chance(L, M), atomic_list_concat([B, Pt], '_', M) ), Ps0),
    sort(Ps0, Ps), Ps \== [].

ty_ir_verb_any(T, V) :-
    compound(T),
    (   ( T = clause(V, _, _, _, _) ; T = clause(V, _, _, _, _, _) ), atom(V)
    ;   T =.. [_|As], member(A, As), ty_ir_verb_any(A, V)
    ).

%% A possessor's word of a linking suffix (`the evening's cool', which the
%% writer writes for phrase(of(np(evening, ...), np(cool, ...)))).
ty_wnn_possessor(L, P) :-
    atom(P), ty_linked(L, _, _, _, Suf), Suf \== '', atom_concat(B, Suf, P), B \== '', !.

%% A noun of the language's chance list whose word no noun's row has and
%% whose word is of no class but an adjective's or a verb's (since
%% 1.147.0).
typology_wn_noun(L, N) :-
    atom(N),
    (   ty_noun_of(L, chance, N),
        \+ ( ty_word_class(L, C, N), \+ memberchk(C, [adjective, verb]) )
    ->  true
    ;   ty_noun_of(L, pro_form, N)
    ).

ty_ir_np_head(T, N) :-
    compound(T),
    (   T = np(N, _, _, _), atom(N)
    ;   T =.. [_|As], member(A, As), ty_ir_np_head(A, N)
    ).

%% THE TIME'S CHANCE (since 1.140.0), the sixth: a noun phrase of time is
%% an adjunct ('$ty_time' on, ty_adjunct_item//2) only where the words read
%% nothing else, so `He loves every day.' keeps its object.
ty_time_chance(L, Ws) :-
    '$ty_time_made'(L),
    once(( member(W, Ws), atom(W), ( ty_time_word(L, W) -> true ; ty_measure_word(L, W), ty_meas_chance(L, W, Ws) ) )).

%% A measure's adverb opens the chance; a measure's adjective (since
%% 1.197.0) only right after a noun of time or of measure (ty_meas_ahead/2):
%% `ranged as high as a million dollars' is no measure, and the chance's
%% read of it cost 2.1 million inferences.
ty_meas_chance(L, W, Ws) :-
    '$ty_measw'(W, L, M),
    (   ty_measure_adverb(L, Ms), memberchk(M, Ms) -> true
    ;   ty_meas_ahead(L, Ws)
    ).

%% A noun phrase of measure first (since 1.159.0): in the time's chance a
%% number's word ('$ty_count_word'/4) may begin a front adjunct, for the
%% read alone (`Three nights later he collapsed.'; written last).
ty_time_front(L, [W|_], G) :-
    nb_current('$ty_meas', on),
    ty_adjunct_front(L, Kj), atom(W), '$ty_count_word'(L, W, _, _), \+ '$ty_jfirst'(L, W, _), !,
    setup_call_cleanup(ty_local(ty_pw_jfirst(assertz, L, W, Kj)), G, ty_local(ty_pw_jfirst(retract, L, W, Kj))).
ty_time_front(_, _, G) :- call(G).

%% An adverb of the template's ty_measure_adverb/2 row (since 1.159.0), or
%% since 1.197.0 an adjective of its ty_adjective_list(L, measure,
%% Adjectives) row (`He is six feet tall.' copula(present, pos, pron(3,
%% sg, m), meas(tall, np(foot, pl, six, []))), read and written as the
%% adverb's).
ty_measure_word(L, W) :- '$ty_measw'(W, L, _), !.
ty_measure_meaning(L, M) :- ty_measure_adverb(L, Ms), memberchk(M, Ms), !.
ty_measure_meaning(L, M) :- ty_adjective_of(L, measure, M), !.

%% The time's chance's reads: the words, then with the gerund's flag too
%% where they read nothing without it and hold a time phrase of every or
%% each (since 1.174.0: `He read a chapter every night before falling
%% asleep.', whose time phrase is no second object now; with the gerund's
%% flag at every time phrase, `After fishing for an hour he still had not
%% had a bite.' took 4.9 million inferences).
ty_time_read(L, Text, Written, Lowered, Topics, Mood, IR1) :-
    (   ty_time_front(L, Lowered, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1))
    *-> true
    ;   ty_time_each(L, Lowered), ty_ger_chance(L, Lowered), b_setval('$ty_ger', on),
        ty_time_front(L, Lowered, ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR1))
    ).

%% A noun of time with a capital letter after a time phrase's first word
%% is read in small letters in the time's chance (since 1.199.0): `Our dog
%% sheds every Spring.'.
ty_time_lower(L, Ws0, Ws) :-
    (   append(A, [D, N0|B], Ws0), atom(D), atom(N0), ty_time_first(L, D),
        atom_codes(N0, [C|_]), C >= 0'A, C =< 0'Z,
        downcase_atom(N0, N), ty_time_word(L, N)
    ->  append(A, [D, N|B], Ws1), ty_time_lower(L, Ws1, Ws)
    ;   Ws = Ws0
    ).

%% A time phrase of every or each in the words (since 1.174.0).
ty_time_each(L, Ws) :-
    append(_, [D, N|_], Ws), atom(D), atom(N),
    ( ty_article(L, every, _, _, D) -> true ; ty_article(L, each, _, _, D) ),
    ty_time_word(L, N), !.

ty_time_word(L, W) :-
    (   ty_noun_of(L, time, W) -> true
    ;   once(ty_noun(L, N, _, _, _, W)), ty_noun_of(L, time, N)
    ).

%% THE COMMAND'S CHANCE (since 1.140.0), the fifth: where the words read
%% nothing else, a statement whose first word is a verb of the template's
%% command list (ty_verb_list(L, command, Base)) that no row of the tables
%% has -- the English import takes no rare verb sense of a known noun
%% (`tar', `button', `toe') -- is read with that verb's base a row of the
%% present's plural, the imperative's form, for the read alone
%% (ty_cmd_rows/3): `Tar the roads.' is clause(tar, imperative, pos,
%% pron(2, _, _), np(road, pl, def, [])). The writer writes such an IR the
%% same way (ty_write_any/5). A word with an adverb's row is none (`Even
%% firing at close range he missed.', `Out to win every event.'), and so
%% is a noun of a person or an animal (`Cat the sleeps.').
ty_cmd_chance(L, statement, [W|_], W) :-
    '$ty_cmd_made'(L), atom(W), '$ty_cmdv'(W, L), \+ '$ty_vfirst'(W, L, _).

ty_cmd_rows(L, W, G) :-
    setup_call_cleanup(ty_local(ty_cmd_add(L, W)), G, ty_local(ty_cmd_del(L, W))).

ty_cmd_add(L, W) :-
    assertz(ty_verb(L, W, present, pl, pos, [W])),
    assertz('$ty_vrow'(W, L, W, present, pl, pos)),
    assertz('$ty_vfirst'(W, L, W)).

ty_cmd_del(L, W) :-
    ignore(retract(ty_verb(L, W, present, pl, pos, [W]))),
    ignore(retract('$ty_vrow'(W, L, W, present, pl, pos))),
    ignore(retract('$ty_vfirst'(W, L, W))).

%% THE CHANCE OF A VERB'S FORM NO ROW HAS (since 1.162.0): where the words
%% read nothing else, a word that is no verb's form of the tables and is a
%% form of a verb of the command list no row has, as the template's own
%% conjugation makes it (the class ty_class_when/4 picks for the base, else
%% the first; ty_conjugation/3's endings), is read with every form of that
%% class for the read alone (ty_rvf_rows/3), and kept where the reading's
%% IR has that verb: `He jotted a note in the margin.' is clause(jot, past,
%% pos, pron(3, sg, m), np(note, sg, indef, []), [pp(in, np(margin, sg,
%% def, []))]), `jot' of the class double. The writer writes such a verb
%% the same way (ty_write_any/5), in any tense. The verb's clause has a
%% subject (`Stuccoed ceilings.' is no clause of no subject), and a form of
%% the present's singular stands before an article's, a possessive
%% pronoun's or an object pronoun's word (`Alcohol etiolates your skin.';
%% `Outre and affected stage antics.' is no clause of `antic').
ty_rvf_chance(L, Ws, B) :-
    '$ty_cmd_made'(L),
    append(_, [W|R], Ws), atom(W), \+ '$ty_vfirst'(W, L, _),
    ty_rvf_base(L, W, B, P),
    (   P = present(_)
    ->  R = [N|_], atom(N),
        ( ty_word_class(L, article, N) -> true ; ty_possessive_pronoun(L, [N], _, _) -> true ; ty_pronoun(L, o, [N], _) )
    ;   true
    ), !.

ty_rvf_base(L, W, B, P) :-
    ty_conjugation(L, _, Parts), member(_-Es, Parts), is_list(Es),
    member(From-To, Es), To \== '', atom_concat(Stem, To, W), atom_concat(Stem, From, B),
    '$ty_cmdv'(B, L), \+ '$ty_vfirst'(B, L, _),
    ty_rvf_forms(L, B, Fs), memberchk(P-W, Fs), !.

%% A base's forms by its class: the class whose letters' pattern the base
%% fits (as the import picks it, ty_class_pick/4, over the loaded rows).
ty_rvf_forms(L, B, Fs) :-
    atom_chars(B, Cs),
    (   ty_class_when(L, verb, C0, Pat), ty_rvf_fit(L, Pat, Cs) -> C = C0
    ;   once(ty_conjugation(L, C, _))
    ),
    ty_conjugation(L, C, Parts),
    findall(Part-F, ( member(Part-_, Parts), ty_verb_part(Part, Parts, [], B, F, 0) ), Fs).

ty_rvf_fit(_, [], []).
ty_rvf_fit(L, [star(K)|Ps], Cs) :- !,
    (   ty_rvf_fit(L, Ps, Cs)
    ;   Cs = [C|Cs1], ty_letters(L, K, Ls), memberchk(C, Ls), ty_rvf_fit(L, [star(K)|Ps], Cs1)
    ).
ty_rvf_fit(L, [K|Ps], [C|Cs]) :-
    ty_letters(L, K, Ls), memberchk(C, Ls),
    ty_rvf_fit(L, Ps, Cs).

ty_rvf_rows(L, B, G) :-
    ty_rvf_forms(L, B, Fs),
    setup_call_cleanup(ty_local(ty_rvf_each(Fs, assertz, L, B)), G, ty_local(ty_rvf_each(Fs, retract, L, B))).

ty_rvf_each([], _, _, _).
ty_rvf_each([P-F|Fs], Do, L, B) :- ty_rvf_row(Do, L, B, P, F), ty_rvf_each(Fs, Do, L, B).

ty_rvf_row(Do, L, B, participle, F) :- !, ty_rvf_do(Do, ty_participle(L, B, F)).
ty_rvf_row(Do, L, B, Part, F) :-
    Part =.. [T, N],
    ty_rvf_do(Do, ty_verb(L, B, T, N, pos, [F])),
    ty_rvf_do(Do, '$ty_vrow'(F, L, B, T, N, pos)),
    ty_rvf_do(Do, '$ty_vfirst'(F, L, B)).

ty_rvf_do(assertz, X) :- assertz(X).
ty_rvf_do(retract, X) :- ignore(retract(X)).

%% The IR holds the verb V: a clause's of a subject, a gerund's or an
%% infinitive's.
ty_ir_verb_in(V, IR) :-
    compound(IR),
    (   (   ( IR = clause(V0, _, _, S, _) ; IR = clause(V0, _, _, S, _, _) ), \+ ( nonvar(S), S = pron(_, _, K), K == zero )
        ;   IR = ger(V0, _, _) ; IR = inf(V0, _, _)
        ),
        V0 == V
    ->  true
    ;   arg(_, IR, X), ty_ir_verb_in(V, X)
    ), !.

%% A reading of `to' and a bare noun that is a verb too (ty_to_verb_noun/3)
%% is no such verb's: `The old product was reincarnated to appeal to a
%% younger market.' is an infinitive of purpose.
ty_rvf_stray(L, IR) :-
    compound(IR),
    (   IR = pp(P, NP), ty_to_verb_noun(L, P, NP) -> true
    ;   arg(_, IR, X), ty_rvf_stray(L, X)
    ), !.

%% An IR's verb of the command list no row has, writing.
ty_ir_rvf(L, IR, V) :-
    '$ty_cmd_made'(L), compound(IR),
    (   ( IR = clause(V0, _, _, _, _) ; IR = clause(V0, _, _, _, _, _) ; IR = ger(V0, _, _) ; IR = inf(V0, _, _) ),
        atom(V0), '$ty_cmdv'(V0, L), \+ '$ty_vfirst'(V0, L, _)
    ->  V = V0
    ;   arg(_, IR, X), ty_ir_rvf(L, X, V)
    ), !.

%% A verb of the command list no row has (since 1.140.0): level 2 asks it
%% of a predicate of two or more, so `imperative(tar(you, the(pl(road))))'
%% is a command again.
typology_command_verb(L, V) :-
    '$ty_cmd_made'(L), atom(V), '$ty_cmdv'(V, L), \+ '$ty_vfirst'(V, L, _).

%% An IR's command of such a verb, writing.
ty_ir_cmdv(L, IR, W) :-
    '$ty_cmd_made'(L), nonvar(IR),
    ( IR = clause(W, T, _, _, _) ; IR = clause(W, T, _, _, _, _) ), ( T == imperative -> true ; T == present ),
    atom(W), '$ty_cmdv'(W, L), \+ '$ty_vfirst'(W, L, _).

%% THE GERUND'S CHANCE (since 1.137.0), the fourth: a gerund is read only
%% where the words read nothing without one ('$ty_ger' on), so `Appalling
%% conditions.' stays a noun phrase, `Teaching history gave him a special
%% point of view.' a noun before a noun.
ty_ger_chance(L, Ws) :-
    '$ty_ger_made'(L),
    once(( member(W, Ws), atom(W), atom_concat(_, ing, W) )).
%% Since 1.198.0 the chance of an infinitive as a subject too, where its
%% mark is the first word (`To err is human.').
ty_ger_chance(L, [W|_]) :-
    '$ty_ger_made'(L), atom(W), '$ty_infm1'(W, L, _), !.

ty_read_words(L, Text, Written, Surface0, Topics, Mood, IR1) :-
    ty_first_written(L, Written, Surface0, Surface),
    %% Live mode's topics (the comment before ty_open_meanings/3), written
    %% in place (since 1.173.0): a call less a read pays for the test of a
    %% relative clause of no marker after a possessor's bare noun.
    (   rv_live([]),
        ty_open_meanings(L, Surface, LtMs),
        LtMs \== [],
        setof(LtT, LtM^ty_topic(LtM, LtT), LtKnown)
    ->  use_module(library(reasoning/live)),
        text_to_string(Text, LtS),
        reason_live_topics(L, LtS, LtMs, LtKnown)
    ;   true
    ),
    (   Mood == question
    ->  findall(C-IR0, ( ty_unshort(L, Surface, Surface1), ty_read_bases(L, Surface1, Topics, Mood, IR0, C), ty_all_sg_fits(L, Surface1, IR0), ty_adj_last_fits(L, Surface1, IR0), ty_modal_noun_fits(L, Surface1, IR0) ), All),
        ty_least(All, IRs),
        member(IR1, IRs)
    ;   ty_unshort(L, Surface, Surface1),
        ty_read_bases(L, Surface1, Topics, Mood, IR1, _),
        ty_all_sg_fits(L, Surface1, IR1),
        ty_adj_last_fits(L, Surface1, IR1),
        ty_modal_noun_fits(L, Surface1, IR1)
    ).

%% A MODAL'S WORD BEFORE A VERB'S PLAIN FORM IS NO NOUN (since 1.196.0):
%% where the words hold a word of '$ty_modalw'/2 (English `will', `may')
%% right before a verb's present plural word, no reading has a noun of
%% that word: `This will put the patient under.' is no will that put the
%% patient under, `Wind and sea may displace the ship's center of gravity.'
%% no sea may; `the will of God' and `at will.' keep their noun.
ty_modal_noun_fits(L, Words, IR) :-
    \+ ( append(_, [W, V|_], Words), atom(W), '$ty_modalw'(W, L), atom(V),
         once(ty_verb_row(L, _, present, pl, pos, [V])), ty_np_of_word(W, IR) ).

ty_np_of_word(W, T) :-
    compound(T),
    (   T = np(N, _, _, _), N == W -> true ; arg(_, T, A), ty_np_of_word(W, A) ).

%% AN ADJECTIVE THAT STANDS RIGHT BEFORE ITS NOUN (since 1.145.0, the
%% template's ty_adjective_list(L, last, Words): English `very') is no
%% adjective before another: `a very good man' is np(man, sg, indef,
%% [adv(very, good)]), not [very, good], nor graded (since 1.150.0: `a
%% rather very large dog' is adv(rather, adv(very, large)), not
%% [adv(rather, very), large]). Asked of the reading where the
%% words hold such a word: asked at each adjective read, the check cost
%% Spanish's and Italian's round trips 1.15 % more inferences.
ty_adj_last_fits(L, Words, IR) :-
    (   '$ty_adj_last'(W, L), memberchk(W, Words) -> \+ ty_adj_last_bad(L, IR) ; true ).

ty_adj_last_bad(L, T) :-
    compound(T),
    (   T = np(_, _, _, As), is_list(As), append(_, [X, _|_], As),
        ( atom(X) -> A = X ; nonvar(X), X = adv(_, A), atom(A) ), '$ty_adj_last'(A, L)
    ->  true
    ;   arg(_, T, X), ty_adj_last_bad(L, X)
    ).

%% `ALL' BEFORE A SINGULAR NOUN (since 1.130.0, English's ty_article(english,
%% all, any, sg, all) row: `All due respect.', `at all cost') is no
%% verb's object and no copula's predicate: `He painted all day.' and
%% `The reviews were all positive.' are none; and no noun of a person or
%% an animal (`All dog swims.'). Asked of the reading where the words hold
%% `all'. Since 1.172.0 the object is refused only of a noun of the time
%% list or a word an adjective's meaning has (ty_all_sg_out/2): `They
%% avoided all recreational activity.' reads; the predicate is refused
%% still (`The water in the ocean is all saltwater.' is all the water).
ty_all_sg_fits(L, Words, IR) :-
    (   memberchk(all, Words) -> \+ ty_all_sg_bad(L, IR) ; true ).

ty_all_sg_bad(L, T) :-
    compound(T),
    (   ty_all_sg_at(L, T) -> true ; arg(_, T, A), ty_all_sg_bad(L, A) ).

ty_all_sg_at(L, clause(_, _, _, _, O)) :- ty_all_sg_np(L, O).
ty_all_sg_at(L, clause(_, _, _, _, O, _)) :- ty_all_sg_np(L, O).
ty_all_sg_at(_, copula(_, _, _, P)) :- ty_all_sg_any(P).
ty_all_sg_at(L, np(M, sg, all, _)) :-
    atom(M), once(ty_noun(L, M, _, A, _, _)), memberchk(A, [person, animate]).

ty_all_sg_np(L, NP) :-
    nonvar(NP),
    (   NP = np(M, sg, all, _) -> ty_all_sg_out(L, M)
    ;   NP = np_pp(H, _), ty_all_sg_np(L, H)
    ).

ty_all_sg_any(NP) :-
    nonvar(NP),
    (   NP = np(_, sg, all, _) -> true
    ;   NP = np_pp(H, _), ty_all_sg_any(H)
    ).

ty_all_sg_out(L, M) :-
    (   \+ atom(M) -> true
    ;   ty_noun_list(L, time, Ts), memberchk(M, Ts) -> true
    ;   typology_meaning(L, adjective, M)
    ).

%% A WORD A CAPITAL ROW LOWERS (since 1.92.0) that is an adjective's is
%% read as written, a name, where the words lowered read nothing: `He
%% speaks French after a fashion.' (name('French')), where `French
%% history' is the adjective's.
ty_surface_kept([FirstA|Rest1], [First|Rest]) :-
    downcase_atom(FirstA, First),
    maplist(ty_kept_capital, Rest1, Rest).

%% A CAPITAL WORD INSIDE A SENTENCE (since 1.133.0) is a noun's or an
%% adjective's word in small letters, where the words as written read
%% nothing and nor do they with the capital rows kept: `A Pyrrhic
%% victory.', `A gorgeous Victorian gown.' (a word WordNet writes with a
%% capital and in small letters too, which no capital row lowers). Not a word of capitals alone (`A COD parcel.'),
%% nor one a name's row has, but after an article and before a noun's or
%% an adjective's word that is no verb's, where no name stands (`The
%% Julian calendar.'; `The John sleeps.' and `The Princess was gorgeously
%% dressed.' stay none). Since 1.169.0 also after an adjective's word
%% (`An extensive Roman settlement.', `A stiff-necked old Boston
%% brahmin.'). A third chance, so it reads nothing that read before, and
%% costs a text that reads nothing.
ty_surface_small(L, [First|Rest0], [First|Rest]) :-
    ty_small_words(Rest0, First, L, Rest).

ty_small_words([], _, _, []).
ty_small_words([W0|Ws0], Prev, L, [W|Ws]) :-
    ty_small_word(L, Prev, W0, Ws0, W),
    ty_small_words(Ws0, W0, L, Ws).

ty_small_word(L, Prev, W0, Next, W) :-
    (   atom(W0), sub_atom(W0, 0, 1, _, C), char_type(C, upper),
        sub_atom(W0, 1, _, 0, T), T \== '', \+ ( sub_atom(T, _, 1, _, C2), char_type(C2, upper) ),
        (   \+ ty_name(L, _, W0, _, _) -> true
        ;   atom(Prev),
            (   once(ty_article(L, _, _, _, Prev)) -> true
            ;   downcase_atom(Prev, PrevL), ty_word_class(L, adjective, PrevL)
            ),
            Next = [N1|_], atom(N1), \+ ty_word_class(L, verb, N1),
            ( ty_word_class(L, noun, N1) -> true ; ty_word_class(L, adjective, N1) )
        ),
        downcase_atom(W0, Wl),
        ( ty_word_class(L, noun, Wl) -> true ; ty_word_class(L, adjective, Wl) )
    ->  W = Wl
    ;   W = W0
    ).

ty_kept_capital(W, W0) :-
    (   atom(W), ty_capital(_, W1, W), once(ty_adjective(_, _, _, _, W1)) -> W0 = W
    ;   ty_lower_capital(W, W0)
    ).

%% The words as the tables have them, parsed in their context; C is the
%% reading's cost, how far its order is from the statement's (0 for a
%% statement).
ty_read_bases(L, Surface, Topics, Mood, IR0, C) :-
    ty_uncomma(L, Surface, T0),
    ty_unjoin(L, T0, T1),
    ty_uncontract(L, T1, T2),
    ty_unsound(L, T2, Bases),
    %% The writer writes the very words read; in a repair, a fault. Written
    %% in place, as ty_new_context/3's body after it (since 1.172.0): two
    %% calls less a read.
    ty_write_tokens(L, Bases, Again),
    (   Again == Surface -> true ; ty_fault(sound(Again)) ),
    (   nb_current('$ty_context_n', CxN0) -> true ; CxN0 = 0 ),
    CxId is CxN0 + 1,
    nb_setval('$ty_context_n', CxId),
    length(Bases, CxNF),
    Context = ctx(CxId, Bases, Topics, CxNF),
    b_setval('$ty_context', Context),
    b_setval('$ty_words', Bases),
    b_setval('$ty_rel_open', f([])),
    ty_poss_flag(L, Bases),
    %% ty_coord_flag/2 written in place (since 1.169.0; the writer's check
    %% calls it still), as ty_cmp_flag's body is below: two calls less a
    %% read.
    findall(CfK, ( '$ty_conjw'(L, CfK, CfW), memberchk(CfW, Bases) ), CfKs),
    b_setval('$ty_coord', f(CfKs)),
    %% ty_name_flag/2 and ty_qp_flag/2 written in place (since 1.167.0):
    %% two calls less a read pay for the command first's article test
    %% (ty_mood_read/6).
    ( member(NfW, Bases), ty_name_token(L, NfW) -> NfF = yes ; NfF = no ),
    b_setval('$ty_name', f(NfF)),
    ( member(QfW, Bases), '$ty_qp_first'(L, QfW, _, _, _) -> QfF = yes ; QfF = no ),
    b_setval('$ty_qp', f(QfF)),
    %% ty_subord_flag/2 written in place (since 1.170.0; the writer's check
    %% calls it still): a call less a read.
    findall(SfK, ( ty_subordinator(L, SfK, [SfW|SfWs]), memberchk(SfW, Bases), ty_subord_words_in([SfW|SfWs], Bases) ), SfKs0),
    sort(SfKs0, SfKs),
    b_setval('$ty_subord', f(SfKs)),
    ty_adp_flag(L, Bases),
    %% A TEXT'S COMPARATIVES OF ONE WORD: '$ty_cmp' on where the language
    %% has the row and a word of the text is one; a word with an
    %% adposition's right after it then counts as an adjective's for
    %% '$ty_ap' (ty_cmp_text_word/2: `taller than Mary').
    (   '$ty_cmp_made'(L), ty_cmp_in_text(L, Bases),
        member(CmW, Bases), atom(CmW), ty_cmp_maybe(L, CmW),
        once(ty_cmp_word(L, _, _, CmW))
    ->  b_setval('$ty_cmp', on)
    ;   b_setval('$ty_cmp', off)
    ),
    %% A TEXT'S ADJECTIVE PHRASES: '$ty_ap' on where the language has the
    %% row and the text an adjective's word and an adposition's
    %% ('$ty_adp'), with the adposition's right after an adjective's where
    %% the phrase stands after it. Written in place, as the graded
    %% adjectives' flag and ty_parse_reset/1's body after it (since
    %% 1.173.0): three calls less a read pay for the mass noun's test of a
    %% possessor's word (ty_mass_ok/3).
    (   '$ty_apc'(L, ApPlace),
        nb_current('$ty_adp', f(ApPs0)),
        findall(ApO, ( ty_adposition(L, of, [ApO|_]), memberchk(ApO, Bases) ), ApOs),
        append(ApPs0, ApOs, ApPs), ApPs = [_|_],
        (   ApPlace == after
        ->  append(_, [ApW, ApP|_], Bases), atom(ApW), memberchk(ApP, ApPs),
            ( once(ty_adjective(L, _, _, _, ApW)) -> true ; ty_cmp_text_word(L, ApW) )
        ;   member(ApW, Bases), atom(ApW), ty_ap_adj_word(L, ApW)
        )
    ->  b_setval('$ty_ap', on)
    ;   b_setval('$ty_ap', off)
    ),
    %% A TEXT'S GRADED ADJECTIVES: '$ty_av' on where the language has the
    %% row and the text an adverb's word right before (or, after: after) an
    %% adjective's, or, in a language that declines its adjectives, any
    %% adverb's word. One walk over the words by '$ty_avw'(Word, L), the
    %% adverbs' words that are no adjective's, which ty_feats_make/1 keeps
    %% by the word: a walk of append/3's pairs, each asking the adverb
    %% rows, cost the round trips 1 % more inferences.
    (   nb_current('$ty_deny', on) -> b_setval('$ty_av', on)
    ;   '$ty_avp'(L, AvPlace),
        (   '$ty_declines'(L) -> ty_av_any(Bases, L)
        ;   AvPlace == before -> ty_av_before(Bases, L)
        ;   ty_av_after(Bases, L)
        )
    ->  b_setval('$ty_av', on)
    ;   b_setval('$ty_av', off)
    ),
    b_setval('$ty_vadv', none),
    (   '$ty_cased'(L)
    ->  b_setval('$ty_case', any), b_setval('$ty_sub', no),
        b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   '$ty_kein_lang'(L)
    ->  b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   true
    ),
    ty_mood_read(Mood, L, IR0, C, Bases, Goal),
    ty_nn_passes(L, Bases, Goal).

%% A NOUN BEFORE A NOUN is read only where the words have no reading
%% without one (since 1.87.0): a first pass with none ('$ty_nn' off), and
%% a second with them where the first found nothing and two words in a row
%% are nouns, the first a singular's. So no reading of 1.86.0 changes
%% (`Plant fish.' stays a command, `When liberty becomes license
%% dictatorship is near.' keeps its object).
%% A NOUN PHRASE'S ADJECTIVE WITH AN ADPOSITION PHRASE (since 1.91.0) has
%% a pass of its own between the two ('$ty_apnp' on), where the text has
%% an adjective's phrase ('$ty_ap'): `a special kind of paint' keeps its
%% adjective and its noun, never the noun special and kind of paint, and
%% `a diet high in protein' is the diet's phrase, never a noun diet high.
%% A BARE NOUN AFTER A POSSESSOR'S WORD whose word is an adjective's too
%% (since 1.93.0: `The incarnation of evil.') has the first pass after the
%% plain one ('$ty_massp' on, where the text has such a word), and the
%% later passes keep it: in the plain pass `A room of smiling faces.' was a
%% clause, smiling a noun and faces its verb.
ty_nn_passes(_, Bases, Goal) :-
    nb_current('$ty_massa_go', on), !,
    b_setval('$ty_massa', on), b_setval('$ty_massr', on), b_setval('$ty_massp', on), b_setval('$ty_nn', on),
    b_setval('$ty_apnp', on),
    phrase(Goal, Bases).
ty_nn_passes(L, Bases, Goal) :-
    (   b_setval('$ty_nn', off), b_setval('$ty_apnp', off), b_setval('$ty_massp', off), b_setval('$ty_massr', off),
        b_setval('$ty_massa', off),
        phrase(Goal, Bases)
    *-> true
    ;   ty_massp_ahead(L, Bases),
        b_setval('$ty_massp', on), phrase(Goal, Bases)
    *-> true
    ;   nb_current('$ty_ap', on), '$ty_apn'(L, _),
        b_setval('$ty_massp', on), b_setval('$ty_apnp', on), phrase(Goal, Bases)
    *-> true
    ;   ty_nn_ahead(L, Bases),
        b_setval('$ty_massp', on), b_setval('$ty_nn', on), b_setval('$ty_apnp', on), phrase(Goal, Bases)
    *-> true
    ;   ty_massr_ahead(L, Bases),
        b_setval('$ty_massr', on), b_setval('$ty_massp', on), b_setval('$ty_nn', on), b_setval('$ty_apnp', on),
        phrase(Goal, Bases)
    ).

%% A BARE NOUN WHOSE WORD IS AN ADJECTIVE'S TOO WITH NO MODIFIER (since
%% 1.142.0: `Nurses clad in white.', `He liked color.') is read in a
%% chance of its own, the seventh and last, where the text has such a word
%% ('$ty_massa_go', then '$ty_massa'), with every pass's flags on, and
%% written so only where the IR holds such a noun (ty_ir_massa/2): in the
%% first chance it took `smoking' and `French', which the gerund's chance
%% and the capitals' read.
%% The chance's reads (ty_read_one/6's): the words, then with the time's
%% flag too where they read nothing without it and the time's chance
%% holds (since 1.175.0: `He walked to school every morning.', `school'
%% an adjective's word too).
ty_massa_read(L, Text, Written, Lowered, Topics, Mood, IR) :-
    ty_massa_ahead(L, Lowered),
    (   b_setval('$ty_massa_go', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR),
        b_setval('$ty_massa_go', off),
        \+ ty_massa_stray(L, IR)
    *-> true
    ;   ty_time_chance(L, Lowered),
        b_setval('$ty_massa_go', on), b_setval('$ty_time', on),
        ty_read_words(L, Text, Written, Lowered, Topics, Mood, IR),
        b_setval('$ty_massa_go', off), b_setval('$ty_time', off),
        \+ ty_massa_stray(L, IR)
    ).

ty_massa_ahead(L, Bases) :-
    append(_, [W|Rest], Bases), atom(W),
    (   ty_word_class(L, adjective, W), once(ty_noun(L, _, _, _, W, _)),
        \+ ( Rest == [], ty_nn_adverb_last(L, W) )
    ->  true
    ;   once(ty_noun(L, _, _, animate, W, W))
    ), !.

%% In that chance a bare noun whose word is an adverb's too stands only as
%% an adposition's noun (`from home', `at home'), and one whose word is a
%% subordinator's nowhere: `He fell short of our expectations.' and `for
%% teaching while still in college' are none.
ty_massa_stray(L, T) :- ty_massa_bad(L, T, out).
%% Nor is it a copula's noun phrase, nor its subject where the
%% predicate's adjective is a noun's word too (`Red is color.', which a
%% program's color(red) was said as).
ty_massa_stray(L, T) :- ty_massa_copula(L, T).

ty_massa_copula(L, T) :-
    compound(T),
    (   T = copula(_, _, S, P), nonvar(P),
        (   P = np(M, sg, mass, _), atom(M), ty_mass_relaxed(L, M)
        ->  true
        ;   nonvar(S), S = np(M2, sg, mass, _), atom(M2), ty_mass_relaxed(L, M2),
            P = adj(As), is_list(As), member(A, As), atom(A),
            once(ty_adjective(L, A, _, _, W)), once(ty_noun(L, _, _, _, W, _))
        )
    ->  true
    ;   T =.. [_|Args], member(X, Args), ty_massa_copula(L, X)
    ), !.

ty_massa_bad(L, T, Where) :-
    compound(T),
    (   T = np(M, sg, mass, _), atom(M), once(ty_noun(L, M, _, _, W, _)),
        ( ty_subordinator(L, _, [W|_]) -> true ; Where == out, ty_word_class(L, adverb, W) )
    ->  true
    ;   T = pp(_, NP), nonvar(NP)
    ->  ty_massa_bad(L, NP, in)
    ;   T =.. [_|Args], member(A, Args), ty_massa_bad(L, A, out)
    ), !.

%% The writer tries without it first, and with it only where the IR holds
%% such a noun (since 1.203.0 an animal's of one form too, `Fish is
%% good.'): asked of every IR written, the walk cost the English round
%% trips 0.6 % more inferences.
ty_write_massa(_, _, off).
ty_write_massa(L, IR, on) :- ty_ir_massa(L, IR), \+ ty_massa_stray(L, IR).

ty_ir_massa(L, T) :-
    compound(T),
    (   T = np(M, N, D, As), N == sg, D == mass, As == [], nonvar(M),
        ( ty_mass_relaxed(L, M) -> true ; once(ty_noun(L, M, _, animate, W, W)) )
    ->  true
    ;   T =.. [_|Args], member(A, Args), ty_ir_massa(L, A)
    ), !.

%% A word that is a noun's and an adjective's after a word that is an
%% adjective's or a noun's: the last pass's bare noun (ty_mass_ok/3), in a
%% language whose adjective stands before its noun (ty_order/3 of np: in
%% Spanish `perro rojo' asked the pass of every round trip that read no
%% other way at first, 7.6 % more inferences).
ty_massr_ahead(L, Bases) :-
    ty_order(L, np, O), append(_, [a|T], O), memberchk(n, T),
    append(_, [W1, W2|Rest], Bases), atom(W1), atom(W2),
    ty_word_class(L, adjective, W2), once(ty_noun(L, _, _, _, W2, _)),
    \+ ( Rest == [], ty_nn_adverb_last(L, W2) ),
    ( ty_word_class(L, adjective, W1) -> true ; once(ty_noun(L, _, _, _, W1, _)) ), !.

ty_massp_ahead(L, Bases) :-
    once(( ty_possessive(L, _, [P|_], _), memberchk(P, Bases) )).

ty_nn_ahead(L, Bases) :-
    '$ty_nmod'(L, P),
    (   P == before
    ->  append(_, [W1, W2|Rest], Bases), atom(W1), atom(W2),
        (   once(ty_noun(L, _, _, _, W1, _)) -> b_setval('$ty_nmn', off)
        ;   ty_name_mod(L, W1), b_setval('$ty_nmn', on)
        ),
        once(( ty_noun(L, _, _, _, W2, _) ; ty_noun(L, _, _, _, _, W2) )),
        \+ ( Rest == [], ty_nn_adverb_last(L, W2) )
    ;   P = after(Ws)
    ->  append(Ws, [W2|_], Tail), append(_, Tail, Bases), atom(W2),
        once(ty_noun(L, _, _, _, W2, _))
    ), !.

%% A noun's word last in -ly that is an adjective-adverb (since 1.151.0:
%% `monthly', `weekly', `daily') is no compound noun's head and no noun of
%% the WordNet noun's chance (ty_wnn_at/3): `We pay the rent monthly.' was
%% the rent's monthly, nn(rent, monthly); neither pass that reads one is
%% tried for it (nor ty_massr_ahead/2's and ty_massa_ahead/2's: `They
%% visit their mother weekly.'), and the adjective-adverb's chance reads it.
ty_nn_adverb_last(L, W) :- sub_atom(W, _, 2, 0, ly), typology_chance_adverb(L, W).

%% Of the readings Cost-IR, each that no reading of the same meanings
%% (`ty_ir_senses/2': `vede' as see and as view are two) is under, once.
ty_least(Pairs, Xs) :-
    Pairs \== [],
    findall(X, ( member(C-X, Pairs),
                 ty_ir_senses(X, Ms),
                 \+ ( member(C2-X2, Pairs), C2 < C, ty_ir_senses(X2, Ms) ) ), Xs0),
    list_to_set(Xs0, Xs).

ty_ir_senses(IR, Ms) :-
    findall(M, ty_ir_meaning(IR, M), Ms0),
    msort(Ms0, Ms).

typology_write(L, IR, Text) :-
    ty_cgap_switch(maybe),
    b_setval('$ty_qpend', yes),
    typology_write(L, IR, Text, []).

%% A GAP IN A COPULA'S ADPOSITION PHRASE is asked (ty_cgap_ahead/2) only
%% in a text that has a relative clause's or a comparison's word (`than',
%% `that', `which', `whom', `who') and a form of `be' right before an
%% adposition's word at the end of a clause (since 1.211.0): the text is
%% looked at once a read, and the clause of ty_gap_place/7 that asks it is
%% there only while such a text is read (ty_cgap_switch/1). Asked of every
%% text with `be' and an adposition, it read `the winter was over' as a
%% relative clause after `At long last' and cost that line 6 000 000
%% inferences where it cost 3 900 000, and two other lines of the second
%% set went past the measure's limit. A write and its read back ask it
%% always.
%% And A QUANTIFIER PRONOUN AS A COPULA'S PREDICATE ('$ty_qpend', since
%% 1.211.0) only where one's word is the text's last (`More is less.',
%% `It is nothing.'): asked in every text with a quantifier pronoun's
%% first word, `that' among them, it cost a line 18 000 inferences.
ty_cgap_text(L, Text) :-
    (   ( atom(Text) ; string(Text) ),
        ( sub_atom(Text, _, _, _, ' is ') -> true ; sub_atom(Text, _, _, _, ' are ') -> true
        ; sub_atom(Text, _, _, _, ' was ') -> true ; sub_atom(Text, _, _, _, ' were ') -> true
        ; sub_atom(Text, _, _, _, ' be') -> true ; sub_atom(Text, _, _, _, ' am ') -> true
        ; ty_cgap_qp_last(L, Text) ),
        split_string(Text, " ", " .?!", Ps0),
        maplist([PS, PA]>>atom_string(PA, PS), Ps0, Ps)
    ->  (   last(Ps, Lw0), downcase_atom(Lw0, Lw), '$ty_qp_first'(L, Lw, _, _, Lr), ( Lr == [] ; Lr == '$qp_tail' )
        ->  b_setval('$ty_qpend', yes)
        ;   b_setval('$ty_qpend', no)
        ),
        ty_cgap_words(L, Ps)
    ;   b_setval('$ty_qpend', no),
        ty_cgap_switch(no)
    ).

%% Whether the text's last word may be a quantifier pronoun's: the word
%% after the last space, the end mark off.
ty_cgap_qp_last(L, Text) :-
    (   sub_atom(Text, B, 1, _, ' '), \+ ( sub_atom(Text, B2, 1, _, ' '), B2 > B )
    ->  B1 is B + 1, sub_atom(Text, B1, _, 0, W0)
    ;   W0 = Text
    ),
    split_string(W0, "", " .?!", [W1]), atom_string(W2, W1), downcase_atom(W2, W),
    '$ty_qp_first'(L, W, _, _, R), ( R == [] ; R == '$qp_tail' ), !.

ty_cgap_words(L, Ps) :-
    (   once(( member(M, [than, that, which, whom, who]), memberchk(M, Ps) )),
        append(_, [B, P0|Rest], Ps), memberchk(B, [is, are, was, were, am, be, been]),
        ( sub_atom(P0, _, 1, 0, ',') -> sub_atom(P0, 0, _, 1, P), Rest1 = [] ; P = P0, Rest1 = Rest ),
        ( Rest1 == [] -> true ; Rest1 = [X|_], memberchk(X, [than, and, but, or, is, are, was, were]) ),
        ty_word_class(L, adposition, P)
    ->  F = maybe
    ;   F = no
    ),
    ty_cgap_switch(F).

%% The first way to write the IR whose words, read in their context, give
%% the IR back.
typology_write(L, dash(A, B), Text, Topics) :- !,
    must_be(atom, L),
    must_be(list, Topics),
    ty_write_any(L, A, Topics, statement, Ts1),
    ty_text(L, statement, Ts1, Text1),
    sub_atom(Text1, 0, _, 1, P1),
    ty_write_any(L, B, Topics, Mood2, Ts2),
    ty_text_on(L, Mood2, Ts2, Text2),
    atomic_list_concat([P1, '--', Text2], Text).
%% A TEXT OF SEVERAL SENTENCES (since 1.181.0), text(IRs): one sentence's
%% meaning said in several, live mode's rewrite read sentence by sentence
%% where no IR writes it as one; written as each sentence is, with the
%% topics of those before it (ty_write_text/4), a space between.
typology_write(L, text(IRs), Text, Topics) :- !,
    must_be(atom, L),
    must_be(list, Topics),
    is_list(IRs), IRs = [_, _|_],
    ty_write_text(IRs, L, Topics, Ts),
    atomic_list_concat(Ts, ' ', Text).
typology_write(L, lead(K, B), Text, Topics) :- !,
    must_be(atom, L),
    must_be(list, Topics),
    ty_lead_word(L, K, W),
    ty_write_any(L, B, Topics, Mood, Ts),
    ty_text_on(L, Mood, Ts, T2),
    sub_atom(W, 0, 1, _, C0), upcase_atom(C0, C), sub_atom(W, 1, _, 0, WR),
    atomic_list_concat([C, WR, ' ', T2], Text).
typology_write(L, intj(M, none), Text, Topics) :- !,
    must_be(atom, L),
    must_be(list, Topics),
    once(ty_interjection(L, M, W)),
    sub_atom(W, 0, 1, _, C0), upcase_atom(C0, C), sub_atom(W, 1, _, 0, WR),
    atomic_list_concat([C, WR, '.'], Text).
typology_write(L, intj(M, B), Text, Topics) :- !,
    must_be(atom, L),
    must_be(list, Topics),
    once(ty_interjection(L, M, W)),
    ty_write_any(L, B, Topics, Mood, Ts),
    ty_text_on(L, Mood, Ts, T2),
    sub_atom(W, 0, 1, _, C0), upcase_atom(C0, C), sub_atom(W, 1, _, 0, WR),
    atomic_list_concat([C, WR, ', ', T2], Text).
typology_write(L, IR, Text, Topics) :-
    must_be(atom, L),
    must_be(list, Topics),
    ty_write_any(L, IR, Topics, Mood, Tokens),
    ty_text(L, Mood, Tokens, Text).

%% Under the rows of a noun no table has, a phrase word's rows too where
%% the IR needs them (since 1.163.0: `I was a maroon out there.').
ty_write_pw_too(L, IR, Topics, Mood, Tokens) :-
    (   ty_write_parts(L, IR, Topics, Mood, Tokens) -> true
    ;   ty_ir_pw(L, IR, Js),
        once(ty_pw_rows(L, Js, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ).

%% The tokens of an IR written; where none are, and the IR has a
%% hyphenated meaning no table had, again with the rows made for it.
ty_write_any(L, IR, Topics, Mood, Tokens) :-
    (   ty_write_parts(L, IR, Topics, Mood, Tokens) -> true
    ;   ty_ir_nadp(L, IR, NMs, One)
    ->  once(ty_nadp_read(L, NMs, One, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_ladp(L, IR, LMs)
    ->  once(ty_ladp_rows(L, LMs, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_cmdv(L, IR, W)
    ->  once(( ty_cmd_rows(L, W, ty_write_parts(L, IR, Topics, Mood, Tokens))
             ; ty_rvf_rows(L, W, ty_write_parts(L, IR, Topics, Mood, Tokens)) ))
    ;   ty_ir_rvf(L, IR, RW)
    ->  once(ty_rvf_rows(L, RW, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_ingn(L, IR, Ns)
    ->  once(ty_ingn_rows(L, Ns, ty_write_pw_too(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_pvc(L, IR, Ps)
    ->  once(ty_pvc_rows(L, Ps, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_pvk(L, IR, Ks), once(ty_pvk_rows(L, Ks, ty_write_parts(L, IR, Topics, Mood, Tokens))),
        ty_pvk_back(L, IR, Mood, Tokens)
    ->  true
    ;   ty_ir_ioc(L, IR, Vs), once(ty_ioc_rows(L, Vs, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ->  true
    ;   ty_ir_denies(L, IR)
    ->  once(ty_deny_on(ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_adjname(IR)
    ->  once(ty_adjname_on(ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_padj(L, IR, As)
    ->  once(ty_padj_rows(L, As, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_adjective_list(L, adverb, _), ty_ir_aadv(L, IR, AW)
    ->  once(ty_aadv_rows(L, AW, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_madv(L, IR, MJs)
    ->  once(ty_pw_rows(L, MJs, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_adjective_list(L, predicate, _), ty_ir_padv(L, IR, PAs)
    ->  once(ty_padj_rows(L, PAs, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   ty_ir_pw(L, IR, Js)
    ->  once(ty_pw_rows(L, Js, ty_write_parts(L, IR, Topics, Mood, Tokens)))
    ;   '$ty_hyph_made'(L),
        nb_setval('$ty_hyph_new', no),
        ty_hyph_ir(L, IR),
        nb_current('$ty_hyph_new', yes),
        ty_write_parts(L, IR, Topics, Mood, Tokens)
    ).

%% The tokens of the first way to write the IR whose words, read in their
%% context, give the IR back, and its mood. ty_parse_reset/1's body is
%% written in place (since 1.179.0), as the reader's is: a call less each
%% sentence written.
ty_write_parts(L, IR, Topics, Mood, Tokens) :-
    ty_ir_in(IR, IR00),
    ty_ir_tenses(L, IR00, IR0),
    ( IR0 = question(_) -> Mood = question ; Mood = statement ),
    ty_mood(Mood, L, IR0, _, Goal),
    b_setval('$ty_context', none),
    b_setval('$ty_nn', on),
    b_setval('$ty_ap', on),
    b_setval('$ty_apnp', off),
    b_setval('$ty_massp', on),
    b_setval('$ty_av', on),
    b_setval('$ty_cmp', on),
    b_setval('$ty_cand_w', off),
    b_setval('$ty_cins_w', none),
    b_setval('$ty_vadv', none),
    (   '$ty_cased'(L)
    ->  b_setval('$ty_case', any), b_setval('$ty_sub', no),
        b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   '$ty_kein_lang'(L)
    ->  b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   true
    ),
    ty_write_massr(L, IR0, Massr),
    b_setval('$ty_massr', Massr),
    ty_write_massa(L, IR0, Massa),
    b_setval('$ty_massa', Massa),
    ( '$ty_time_made'(L), ty_ir_time(IR0) -> b_setval('$ty_time', on), b_setval('$ty_meas', on) ; b_setval('$ty_time', off) ),
    ( ty_ir_itinf(IR0) -> b_setval('$ty_itinf', on) ; b_setval('$ty_itinf', off) ),
    phrase(Goal, Tokens0),
    ty_reads_as(Mood, L, IR0, Tokens0, Topics, Massr), !,
    ( nb_current('$ty_cins_w', m(A, B, X)) -> ty_cins_move(A, B, X, Tokens0, Tokens1, w(Mood, L, IR0, Topics, Massr)) ; Tokens1 = Tokens0 ),
    ty_write_tokens(L, Tokens1, Tokens).
%% Since 1.177.0, where no way to write the IR reads back, a way whose
%% clause's first adjunct is an adverb of the verb reads back with the
%% adverb moved inside the verb's words (ty_cins_move/6: `He never wanted
%% to go.', where `He wanted to go never.' gives the adverb to the
%% infinitive and no way was written). A clause of its own, which a text
%% that reads back never reaches (in the first clause, the test cost each
%% sentence written an inference).
ty_write_parts(L, IR, Topics, Mood, Tokens) :-
    ty_write_setup(L, IR, Mood, IR0, Goal, Massr),
    phrase(Goal, Tokens0),
    nb_current('$ty_cins_w', m('$v', B, X)),
    ty_cins_move('$v', B, X, Tokens0, Tokens1, w(Mood, L, IR0, Topics, Massr)),
    Tokens1 \== Tokens0, !,
    ty_write_tokens(L, Tokens1, Tokens).

%% The first clause's setting up, for the second (the first keeps its own
%% copy: a call costs each sentence written an inference).
ty_write_setup(L, IR, Mood, IR0, Goal, Massr) :-
    ty_ir_in(IR, IR00),
    ty_ir_tenses(L, IR00, IR0),
    ( IR0 = question(_) -> Mood = question ; Mood = statement ),
    ty_mood(Mood, L, IR0, _, Goal),
    b_setval('$ty_context', none),
    b_setval('$ty_nn', on),
    b_setval('$ty_ap', on),
    b_setval('$ty_apnp', off),
    b_setval('$ty_massp', on),
    b_setval('$ty_av', on),
    b_setval('$ty_cmp', on),
    b_setval('$ty_cand_w', off),
    b_setval('$ty_cins_w', none),
    ty_parse_reset(L),
    ty_write_massr(L, IR0, Massr),
    b_setval('$ty_massr', Massr),
    ty_write_massa(L, IR0, Massa),
    b_setval('$ty_massa', Massa),
    ( '$ty_time_made'(L), ty_ir_time(IR0) -> b_setval('$ty_time', on), b_setval('$ty_meas', on) ; b_setval('$ty_time', off) ),
    ( ty_ir_itinf(IR0) -> b_setval('$ty_itinf', on) ; b_setval('$ty_itinf', off) ).

%% A TENSE WRITTEN AS ANOTHER (ty_tense_like/4): each clause's and each
%% copula's tense the language has no form of becomes the tense it is
%% written as (English imperfect past: Spanish `El niño veía al perro.' is
%% `The boy saw the dog.'), a clause's by its clause row, a copula's by its
%% copula row, else by its any row.
ty_ir_tenses(L, IR0, IR) :-
    (   '$ty_tlikes'(L) -> ty_ir_tw(IR0, L, IR) ; IR = IR0 ).

ty_ir_tw(X, L, Y) :- ( var(X) -> Y = X ; ty_ir_tw_(X, L, Y) ).

ty_ir_tw_(clause(V, T, P, S, O, Js), L, clause(V, T1, P, S1, O1, Js1)) :- !,
    ty_tense_as(L, clause, T, T1),
    ty_ir_tw(S, L, S1), ty_ir_tw(O, L, O1), ty_ir_tw_list(Js, L, Js1).
ty_ir_tw_(copula(T, P, S, Pr), L, copula(T1, P, S1, Pr1)) :- !,
    ty_tense_as(L, copula, T, T1),
    ty_ir_tw(S, L, S1), ty_ir_tw(Pr, L, Pr1).
ty_ir_tw_(question(C), L, question(C1)) :- !, ty_ir_tw(C, L, C1).
ty_ir_tw_(rel(NP, C), L, rel(NP1, C1)) :- !, ty_ir_tw(NP, L, NP1), ty_ir_tw(C, L, C1).
ty_ir_tw_(of(G, NP), L, of(G1, NP1)) :- !, ty_ir_tw(G, L, G1), ty_ir_tw(NP, L, NP1).
ty_ir_tw_(pp(M, NP), L, pp(M, NP1)) :- !, ty_ir_tw(NP, L, NP1).
ty_ir_tw_(answer(P, A, C), L, answer(P, A, C1)) :- !, ty_ir_tw(C, L, C1).
ty_ir_tw_(sub(K, M, C), L, sub(K, M1, C1)) :- !, ty_ir_tw(M, L, M1), ty_ir_tw(C, L, C1).
ty_ir_tw_(dep(P, M), L, dep(P1, M1)) :- !, ty_ir_tw(P, L, P1), ty_ir_tw(M, L, M1).
ty_ir_tw_(echo(C), L, echo(C1)) :- !, ty_ir_tw(C, L, C1).
ty_ir_tw_(phrase(X), L, phrase(X1)) :- !, ty_ir_tw(X, L, X1).
ty_ir_tw_(np_pp(X, P), L, np_pp(X1, P1)) :- !, ty_ir_tw(X, L, X1), ty_ir_tw(P, L, P1).
ty_ir_tw_(C, L, C1) :- ty_coord_any(C, K, Xs), !, ty_ir_tw_items(Xs, L, Ys), C1 =.. [K, Ys].
ty_ir_tw_(X, _, X).

ty_ir_tw_items([], _, []).
ty_ir_tw_items([X|Xs], L, [Y|Ys]) :- ty_ir_tw(X, L, Y), ty_ir_tw_items(Xs, L, Ys).

ty_ir_tw_list(Js, L, Js1) :-
    (   var(Js) -> Js1 = Js
    ;   Js = [J|Js0] -> Js1 = [J1|Js2], ty_ir_tw(J, L, J1), ty_ir_tw_list(Js0, L, Js2)
    ;   Js1 = Js
    ).

%% The tense a clause's or a copula's tense is written as: the rows
%% typology_load/1 keeps (`$ty_tlike'/4: a level's own row, else the any
%% row).
ty_tense_as(L, Level, T, T1) :-
    (   atom(T), '$ty_tlike'(L, Level, T, T2) -> T1 = T2 ; T1 = T ).

%% As the reader does (since 1.112.0), the writer writes a bare noun whose
%% word is an adjective's too after a modifier before it ('$ty_massr' on)
%% only where the IR holds such a noun (ty_ir_massr/2) and no wording reads
%% back without it, and reads the words back the same way: `The benign
%% influence of pure air.' stays written so, not `Pure air's benign
%% influence.'.
ty_write_massr(L, IR, M) :-
    (   M = off
    ;   ty_ir_massr(L, IR), M = on
    ).

%% An IR holds a bare noun only a modifier before it lets be read.
ty_ir_massr(L, T) :-
    compound(T),
    (   T = np(M, N, D, As), N == sg, D == mass, nonvar(M), is_list(As), As \== [],
        ty_mass_relaxed(L, M)
    ->  true
    ;   T =.. [_|Args], member(A, Args), ty_ir_massr(L, A)
    ), !.

%% The words give the IR back, at a cost no other reading of them is under
%% (`Chi vide la ragazza?' is who saw the girl, so whom the girl saw is
%% written another way), with the flags of the reader's pass the writer
%% wrote under (a bare noun's modifier before it, '$ty_massr', with that
%% pass's '$ty_apnp').
ty_reads_as(Mood, L, IR0, Tokens, Topics, Massr) :-
    %% The context's making, written in place (since 1.174.0, when
    %% ty_new_context/3 went): a call less a write.
    (   nb_current('$ty_context_n', CxN0) -> true ; CxN0 = 0 ),
    CxId is CxN0 + 1,
    nb_setval('$ty_context_n', CxId),
    length(Tokens, CxNF),
    Context = ctx(CxId, Tokens, Topics, CxNF),
    ( Massr == on -> APNP = on ; APNP = off ),
    \+ \+ ( b_setval('$ty_context', Context),
           b_setval('$ty_nn', on),
           b_setval('$ty_ap', on),
           b_setval('$ty_apnp', APNP),
           b_setval('$ty_massp', on),
           b_setval('$ty_massr', Massr),
           b_setval('$ty_av', on),
           b_setval('$ty_cmp', on),
           ( ( ty_ir_ger(IR0) -> true ; ty_ir_inf_subject(IR0) ) -> b_setval('$ty_ger', on), b_setval('$ty_words', Tokens) ; b_setval('$ty_ger', off) ),
           ( IR0 = dep(_, _) -> b_setval('$ty_dep', on) ; true ),
           ( nb_current('$ty_cand_w', on) -> b_setval('$ty_cand', on) ; true ),
           ty_parse_reset(L),
           b_setval('$ty_rel_open', f([])),
           ty_poss_flag(L, Tokens),
           ty_coord_flag(L, Tokens),
           ( member(NfW, Tokens), ty_name_token(L, NfW) -> NfF = yes, b_setval('$ty_nmn', on) ; NfF = no ),
           b_setval('$ty_name', f(NfF)),
           ( member(QfW, Tokens), '$ty_qp_first'(L, QfW, _, _, _) -> QfF = yes ; QfF = no ),
           b_setval('$ty_qp', f(QfF)),
           ty_subord_flag(L, Tokens),
           ty_adp_flag(L, Tokens),
           aggregate_all(min(C), ( ty_mood(Mood, L, IR0, C, G), phrase(G, Tokens) ), C1),
           \+ ( C1 > 0,
                ty_ir_senses(IR0, Ms),
                ty_mood(Mood, L, IR2, C2, G2), phrase(G2, Tokens), C2 < C1,
                ty_ir_senses(IR2, Ms) ) ).

%% Two commands joined, or a copula's predicates joined (since 1.156.0),
%% are read back in their chance: the writer marks that it wrote one
%% ('$ty_cand_w', set by the rule, ty_write_parts/5 clearing it), which
%% the read back asks. Asked of the IR, a walk of every IR read back cost
%% the round trips 0.6 % more inferences, and 0.2 % where only an IR whose
%% words hold a conjunction was walked.
%%
%% A copula denied with a predicate of `but', which the chance refuses
%% (ty_read_one/7), and the shape of two predicates joined.
ty_neg_jpred(T) :-
    compound(T),
    (   T = copula(_, P, _, J), P == neg, nonvar(J), J = but([_, _]) -> true
    ;   T =.. [_|As], member(A, As), ty_neg_jpred(A)
    ), !.

ty_jp_shape(J) :- compound(J), J =.. [K, [_, _]], memberchk(K, [and, or, but, rather]).

%% An IR holds a gerund (since 1.137.0): its words are read back with the
%% gerund's chance on ('$ty_ger', ty_read_one/7's fourth chance), as the
%% reader read them.
ty_ir_ger(T) :-
    compound(T),
    (   T = ger(_, _, _) -> true
    ;   T =.. [_|As], member(A, As), ty_ir_ger(A)
    ), !.

%% An IR whose subject is an infinitive (since 1.198.0): its words are read
%% back with the gerund's chance on too, where the reader reads such a
%% subject (ty_role_verbal/5). Asked of the IR's top alone: the subject
%% begins the sentence.
ty_ir_inf_subject(clause(_, _, _, S, _, _)) :- nonvar(S), S = inf(_, _, _).
ty_ir_inf_subject(copula(_, _, S, _)) :- nonvar(S), S = inf(_, _, _).

%% An IR holds a noun phrase of time as an adjunct (since 1.140.0), or
%% (since 1.159.0) one of measure, meas(Adverb, NP): its words are read back
%% with the time's chance on, as the reader read them, and the measure's
%% flag ('$ty_meas'): one walk of each IR written for both (a walk of its
%% own cost each language's bench 0.7 % more inferences).
ty_ir_time(T) :-
    compound(T),
    (   T = time(_) -> true
    ;   T =.. [_|As], member(A, As), ty_ir_time(A)
    ), !.

%% A statement is ty_sentence//2, at cost 0; a question ty_ask//3.
ty_mood(statement, L, IR, 0, ty_sentence(L, IR)).
ty_mood(question, L, IR, C, ty_ask(L, IR, C)).

%% A question's marks are the language's (ty_question_mark/3), a
%% statement has none at its front.
ty_marks_fit(L, question, Open, Close) :-
    ty_question_marks(L, Open, Close).
ty_marks_fit(_, statement, '', _).

ty_question_marks(L, Open, Close) :-
    (   ty_question_mark(L, O, C) -> Open = O, Close = C ; Open = '', Close = '?' ).

%% The writer's steps after the grammar: the forms the next word chooses
%% (a joined one marked j(Form)), the contractions (`in' and a joined `l''
%% are a joined `nell''), then each joined form written as one word with
%% the word after it.
ty_write_tokens(L, Tokens0, Tokens) :-
    ty_sound(L, Tokens0, T1),
    ty_contract(L, T1, T2),
    ty_join(T2, T3),
    (   ty_inversion(L, _, _) -> ty_join_inverted(T3, T4) ; T4 = T3 ),
    (   ( ty_relative_comma(L) ; memberchk(',', T4) )
    ->  ty_comma_mark(L, M), ty_comma_join(T4, M, Tokens)
    ;   Tokens = T4
    ).

%% A comma is written joined to the word before it, once; one at the end
%% is dropped (the full stop stands there).
ty_comma_join([], _, []).
ty_comma_join([','|Ws], M, Out) :- !, ty_comma_join(Ws, M, Out).
ty_comma_join([W, ','|Ws], M, Out) :- !,
    ty_commas_off(Ws, Ws1),
    (   Ws1 == [] -> Out = [W] ; atom_concat(W, M, WC), Out = [WC|Rest], ty_comma_join(Ws1, M, Rest) ).
ty_comma_join([W|Ws], M, [W|Rest]) :- ty_comma_join(Ws, M, Rest).

%% The language's comma (ty_comma/2: Persian `،'), `,' where it names none.
ty_comma_mark(L, M) :- ( ty_comma(L, M0) -> M = M0 ; M = ',' ).

ty_commas_off([','|Ws], Rest) :- !, ty_commas_off(Ws, Rest).
ty_commas_off(Ws, Ws).

%% Reading, a comma after a word is a word of its own, where the language
%% puts commas round a relative clause or the text has one and the
%% language joins adjectives (ty_and/2); an answer's word keeps its own
%% (`Ja, der Hund schläft.').
ty_uncomma(L, Ws, Out) :-
    (   ty_relative_comma(L) -> ty_comma_mark(L, M), ty_uncomma_words(L, M, Ws, Out)
    ;   ty_and(L, _), ty_comma_mark(L, M), ty_comma_in(Ws, M) -> ty_uncomma_words(L, M, Ws, Out)
    ;   Out = Ws
    ).

%% A word of the text ends in the comma M.
ty_comma_in(Ws, M) :- member(W, Ws), atom(W), W \== M, atom_concat(_, M, W), !.

ty_uncomma_words(_, _, [], []).
ty_uncomma_words(L, M, [W|Ws], Out) :-
    (   atom(W), atom_concat(W0, M, W), W0 \== '',
        \+ ( ty_answer(L, _, AWs), last(AWs, W0) )
    ->  Out = [W0, ','|Rest]
    ;   Out = [W|Rest]
    ),
    ty_uncomma_words(L, M, Ws, Rest).

%% clause/5 is a clause with no adjuncts: the grammar's clause/6 with [],
%% at every depth (a relative clause is a clause inside a noun phrase).
ty_ir_in(IR, IR1) :- ty_ir_map(in, IR, IR1).

ty_ir_out(IR, IR1) :- ty_ir_map(out, IR, IR1).

ty_ir_map(_, X, Y) :- var(X), !, Y = X.
ty_ir_map(out, '$ty_out'(X), X) :- !.
ty_ir_map(in, clause(V, T, P, S, O), clause(V, T, P, S1, O1, [])) :- !,
    ty_ir_map(in, S, S1), ty_ir_map(in, O, O1).
ty_ir_map(out, clause(V, T, P, S, O, []), clause(V, T, P, S1, O1)) :- !,
    ty_ir_map(out, S, S1), ty_ir_map(out, O, O1).
ty_ir_map(D, clause(V, T, P, S, O, Js), clause(V, T, P, S1, O1, Js1)) :- !,
    ty_ir_map(D, S, S1), ty_ir_map(D, O, O1),
    maplist(ty_ir_map(D), Js, Js1).
ty_ir_map(in, inf(V, O), inf(V, O1, [])) :- !, ty_ir_map(in, O, O1).
ty_ir_map(out, inf(V, O, []), inf(V, O1)) :- !, ty_ir_map(out, O, O1).
ty_ir_map(D, inf(V, O, Js), inf(V, O1, Js1)) :- !,
    ty_ir_map(D, O, O1), maplist(ty_ir_map(D), Js, Js1).
ty_ir_map(D, question(C), question(C1)) :- !, ty_ir_map(D, C, C1).
ty_ir_map(D, adj(As), adj(As1)) :- !, maplist(ty_ir_map_ap(D), As, As1).
ty_ir_map(D, copula(T, P, S, Pred), copula(T, P, S1, Pred1)) :- !,
    ty_ir_map(D, S, S1), ty_ir_map(D, Pred, Pred1).
ty_ir_map(D, rel(NP, C), rel(NP1, C1)) :- !,
    ty_ir_map(D, NP, NP1), ty_ir_map(D, C, C1).
ty_ir_map(D, of(G, NP), of(G1, NP1)) :- !, ty_ir_map(D, G, G1), ty_ir_map(D, NP, NP1).
ty_ir_map(D, pp(M, NP), pp(M, NP1)) :- !, ty_ir_map(D, NP, NP1).
ty_ir_map(D, answer(P, A, C), answer(P, A, C1)) :- !, ty_ir_map(D, C, C1).
ty_ir_map(D, sub(K, M, C), sub(K, M1, C1)) :- !, ty_ir_map(D, M, M1), ty_ir_map(D, C, C1).
ty_ir_map(D, dep(P, M), dep(P1, M1)) :- !, ty_ir_map(D, P, P1), ty_ir_map(D, M, M1).
ty_ir_map(D, abs(C), abs(C1)) :- !, ty_ir_map(D, C, C1).
ty_ir_map(D, echo(C), echo(C1)) :- !, ty_ir_map(D, C, C1).
ty_ir_map(in, meas(M, NP), time(meas(M, NP))) :- !.
ty_ir_map(out, time(meas(M, NP)), meas(M, NP)) :- !.
ty_ir_map(D, phrase(X), phrase(X1)) :- !, ty_ir_map(D, X, X1).
ty_ir_map(D, np_pp(X, P), np_pp(X1, P1)) :- !, ty_ir_map(D, X, X1), ty_ir_map(D, P, P1).
ty_ir_map(D, io(X, Y), io(X1, Y1)) :- !, ty_ir_map(D, X, X1), ty_ir_map(D, Y, Y1).
%% A noun phrase's adjectives (since 1.205.0: an adjective's infinitive
%% after the noun, np(mind, sg, indef, [ap(tenacious, inf(hold, pron(3, sg,
%% n)))])).
ty_ir_map(D, np(M, N, Def, As), np(M, N, Def, As1)) :- is_list(As), !, maplist(ty_ir_map_ap(D), As, As1).
ty_ir_map(D, C, C1) :- ty_coord_any(C, K, Xs), !, maplist(ty_ir_map(D), Xs, Ys), C1 =.. [K, Ys].
ty_ir_map(_, X, X).

%% An adjective's phrase (since 1.96.0 an infinitive: ap(able, inf(walk,
%% none))), the rest as they are.
ty_ir_map_ap(D, A, A1) :- nonvar(A), A = ap(M, X), !, ty_ir_map(D, X, X1), A1 = ap(M, X1).
ty_ir_map_ap(_, A, A).

typology_translate(From, To, Text, Text2) :-
    once(typology_read(From, Text, IR)),
    typology_write(To, IR, Text2).

%% A text: each sentence read, and written, with the topics of the
%% sentences before it.
typology_read_text(L, Texts, IRs) :-
    must_be(list, Texts),
    ty_read_text(Texts, L, [], [], IRs).

ty_read_text([], _, _, _, []).
ty_read_text([T|Ts], L, Topics0, Prev, [IR|IRs]) :-
    once(findnsols(8, IR0, typology_read(L, T, IR0, Topics0), IRs0)),
    IRs0 = [_|_],
    ty_refer_best(IRs0, L, Prev, IR),
    ty_add_topics(IR, Topics0, Topics),
    ty_read_text(Ts, L, Topics, [IR|Prev], IRs).

%% THE NOUN A PRONOUN STANDS FOR. Of a sentence's first eight readings,
%% the one whose pronouns of the third person find the most nouns before
%% them (Persian `او' is he and she, two readings: the one the text's
%% girl fits), the first of a tie; each pronoun found takes the kind
%% ref(Meaning). A noun fits where its number is the pronoun's and the
%% kind the language's pronouns give it (ty_ref_kind/3) the pronoun's:
%% Spanish `la' is a feminine noun's, a house's too; English `it' a
%% thing's or an animal's. A pronoun looks in the sentences before it, the
%% latest first, the noun of its own role first (the subject's for a
%% subject); a possessive pronoun in its own sentence first (`El niño ve
%% a su perro.', his dog). A pronoun of the text stands for its noun to
%% the pronouns after it.
ty_refer_best(IRs0, L, Prev, IR) :-
    findall(C-I-R, ( nth1(I, IRs0, R0), ty_refer(L, R0, Prev, R, C) ), Scored),
    findall(K-R, ( member(C-I-R, Scored), K is -C * 100 + I ), Keyed),
    keysort(Keyed, [_-IR|_]).

ty_refer(L, IR0, Prev, IR, Count) :-
    nb_setval('$ty_refs', 0),
    ty_rf(IR0, x, L, IR0, Prev, IR),
    nb_getval('$ty_refs', Count).

ty_rf(X, _, _, _, _, X) :- var(X), !.
ty_rf(pron(3, N, K), Role, L, Whole, Prev, Out) :- !,
    (   \+ ( nonvar(K), K = ref(_) ),
        ty_antecedent(L, Role, N, K, Whole, Prev, M, N1)
    ->  Out = pron(3, N1, ref(M)),
        nb_getval('$ty_refs', C0), C1 is C0 + 1, nb_setval('$ty_refs', C1)
    ;   Out = pron(3, N, K)
    ).
ty_rf(clause(V, T, P, S, O), _, L, W, Pv, clause(V, T, P, S1, O1)) :- !,
    ty_rf(S, s, L, W, Pv, S1), ty_rf(O, o, L, W, Pv, O1).
ty_rf(clause(V, T, P, S, O, Js), _, L, W, Pv, clause(V, T, P, S1, O1, Js1)) :- !,
    ty_rf(S, s, L, W, Pv, S1), ty_rf(O, o, L, W, Pv, O1),
    maplist([J, J1]>>ty_rf(J, x, L, W, Pv, J1), Js, Js1).
ty_rf(copula(T, P, S, Pr), _, L, W, Pv, copula(T, P, S1, Pr1)) :- !,
    ty_rf(S, s, L, W, Pv, S1), ty_rf(Pr, x, L, W, Pv, Pr1).
ty_rf(of(G, NP), Role, L, W, Pv, of(G1, NP1)) :- !,
    ty_rf(G, poss(Role), L, W, Pv, G1), ty_rf(NP, Role, L, W, Pv, NP1).
ty_rf(X, _, L, W, Pv, X1) :-
    compound(X), !,
    X =.. [F|As],
    maplist([A, A1]>>ty_rf(A, x, L, W, Pv, A1), As, As1),
    X1 =.. [F|As1].
ty_rf(X, _, _, _, _, X).

ty_antecedent(L, Role, N, K, Whole, Prev, M, N1) :-
    ty_candidates(Role, Whole, Prev, Lists),
    member(Ms, Lists),
    member(_-M-N1, Ms),
    ( var(N) -> true ; N == N1 ),
    ( var(K) -> true ; ty_ref_kind(L, M, K0), K0 == K ), !.

%% The nouns a pronoun may stand for, a list a sentence: a possessive
%% pronoun's own sentence first, but for the phrase it stands in (`its
%% house' is no house's), the subject's first; then the sentences before,
%% the latest first, each with the noun of the pronoun's role first.
ty_candidates(poss(R0), Whole, Prev, [Here|Before]) :- !,
    findall(R-M-N, ( ty_mention(Whole, R, M, N), R \== R0 ), Here0),
    ty_role_first(Here0, s, Here),
    ty_candidates(s, Whole, Prev, Before).
ty_candidates(Role, _, Prev, Lists) :-
    findall(Ms, ( member(S, Prev),
                  findall(R-M-N, ty_mention(S, R, M, N), Ms0),
                  ty_role_first(Ms0, Role, Ms) ), Lists).

%% The nouns a sentence says, with their roles: the subject's, the
%% object's, then the others (x); a phrase's head before the nouns inside
%% it, and a pronoun of the text its noun.
ty_mention(clause(V, T, P, S, O), R, M, N) :- !, ty_mention(clause(V, T, P, S, O, []), R, M, N).
ty_mention(clause(_, _, _, S, O, Js), R, M, N) :- !,
    (   R = s, ty_np_mention(S, M, N)
    ;   R = o, ty_np_mention(O, M, N)
    ;   R = x, nonvar(Js), member(J, Js), ty_np_mention(J, M, N)
    ).
ty_mention(copula(_, _, S, Pr), R, M, N) :- !,
    (   R = s, ty_np_mention(S, M, N)
    ;   R = x, ty_np_mention(Pr, M, N)
    ).
ty_mention(C, R, M, N) :- ty_coord_any(C, _, Cs), Cs = [X|_], X \= np(_, _, _, _), !, member(X1, Cs), ty_mention(X1, R, M, N).
ty_mention(question(C), R, M, N) :- !, ty_mention(C, R, M, N).
ty_mention(answer(_, _, C), R, M, N) :- !, ty_mention(C, R, M, N).
ty_mention(sub(_, Main, C), R, M, N) :- !, ( ty_mention(Main, R, M, N) ; ty_mention(C, R, M, N) ).
ty_mention(phrase(X), s, M, N) :- !, ty_np_mention(X, M, N).

ty_np_mention(X, _, _) :- var(X), !, fail.
ty_np_mention(np(M, N, _, _), M, N).
ty_np_mention(name(Nm), name(Nm), sg).
ty_np_mention(pron(3, N, K), M, N) :- nonvar(K), K = ref(M).
ty_np_mention(rel(NP, C), M, N) :- ( ty_np_mention(NP, M, N) ; ty_mention(C, _, M, N) ).
ty_np_mention(of(G, NP), M, N) :- ( ty_np_mention(NP, M, N) ; ty_np_mention(G, M, N) ).
ty_np_mention(pp(_, NP), M, N) :- ty_np_mention(NP, M, N).
ty_np_mention(np_pp(NP, P), M, N) :- ( ty_np_mention(NP, M, N) ; ty_np_mention(P, M, N) ).
ty_np_mention(C, M, N) :- ty_coord_np(C, _, Xs), member(X, Xs), ty_np_mention(X, M, N).

%% The mentions of Role first, the others after, each in its order.
ty_role_first(Ms, Role, Ordered) :-
    findall(X, ( member(X, Ms), X = Role-_-_ ), Same),
    findall(X, ( member(X, Ms), X \= Role-_-_ ), Others),
    append(Same, Others, Ordered).

typology_translate_text(From, To, Texts, Texts2) :-
    typology_read_text(From, Texts, IRs),
    ty_write_text(IRs, To, [], Texts2).

ty_write_text([], _, _, []).
ty_write_text([IR|IRs], L, Topics0, [T|Ts]) :-
    typology_write(L, IR, T, Topics0),
    ty_add_topics(IR, Topics0, Topics),
    ty_write_text(IRs, L, Topics, Ts).

ty_add_topics(IR, Topics0, Topics) :-
    typology_topics(IR, Ts),
    append(Topics0, Ts, Topics1),
    sort(Topics1, Topics).

%% The topics of the meanings in an IR: each noun, adjective, verb and
%% adverb, and the topics ty_topic/2 gives each.
typology_topics(IR, Topics) :-
    findall(T, ( ty_ir_meaning(IR, M), ty_meaning_topic(M, T) ), Ts),
    sort(Ts, Topics).

ty_ir_meaning(question(C), M) :- ty_ir_meaning(C, M).
ty_ir_meaning(answer(_, _, C), M) :- ty_ir_meaning(C, M).
ty_ir_meaning(sub(_, Main, C), M) :- ( ty_ir_meaning(Main, M) ; ty_ir_meaning(C, M) ).
ty_ir_meaning(echo(C), M) :- ty_ir_meaning(C, M).
ty_ir_meaning(phrase(X), M) :- ty_ir_meaning(X, M).
ty_ir_meaning(clause(V, T, P, S, O), M) :-
    ty_ir_meaning(clause(V, T, P, S, O, []), M).
ty_ir_meaning(clause(V, _, _, S, O, Js), M) :-
    (   atom(V), M = V
    ;   ty_ir_meaning(S, M)
    ;   ty_ir_meaning(O, M)
    ;   member(J, Js), ty_ir_meaning(J, M)
    ).
ty_ir_meaning(copula(_, _, S, Pred), M) :-
    (   ty_ir_meaning(S, M)
    ;   ty_ir_meaning(Pred, M)
    ).
ty_ir_meaning(np(N, _, _, As), M) :-
    (   M = N
    ;   member(A, As), ty_item_meaning(A, M)
    ).
ty_ir_meaning(adj(As), M) :- member(M, As).
ty_ir_meaning(pp(_, NP), M) :- ty_ir_meaning(NP, M).
ty_ir_meaning(rel(NP, C), M) :-
    (   ty_ir_meaning(NP, M)
    ;   ty_ir_meaning(C, M)
    ).
ty_ir_meaning(of(G, NP), M) :-
    (   ty_ir_meaning(G, M)
    ;   ty_ir_meaning(NP, M)
    ).
ty_ir_meaning(inf(V, O), M) :- ty_ir_meaning(inf(V, O, []), M).
ty_ir_meaning(inf(V, O, Js), M) :-
    (   atom(V), M = V
    ;   ty_ir_meaning(O, M)
    ;   member(J, Js), ty_ir_meaning(J, M)
    ).
ty_ir_meaning(np_pp(NP, P), M) :-
    (   ty_ir_meaning(NP, M)
    ;   ty_ir_meaning(P, M)
    ).
ty_ir_meaning(adv(A), M) :- ty_item_meaning(A, M).

%% A meaning of an adjective's or an adverb's place: its own, or each of
%% a joined one's (since 1.61.0).
ty_item_meaning(A, M) :- ( ty_coord_any(A, _, Ms) -> member(M, Ms) ; M = A ).
ty_ir_meaning(C, M) :- ty_coord_any(C, _, Xs), member(X, Xs), ty_ir_meaning(X, M).

ty_meaning_topic(M, M).
ty_meaning_topic(M, T) :- ty_topic(M, T).
ty_meaning_topic(M, T) :- reason_live_topics(M, Ts), member(T, Ts).

%% LIVE MODE GIVES A MEANING THE TABLES GIVE NO TOPIC ITS TOPICS (reason.pl's
%% mode, library(reasoning/live)'s reason_live_topics/4): where a word of
%% the sentence has several meanings in one class, each meaning of the
%% sentence's words that has no topic and was never asked goes to the
%% model in ONE call, and the answer is kept as reason_live_topics(Meaning,
%% Topics), which a meaning's topics then include. Static mode, and live
%% mode's own reads, ask nothing. Asked in ty_read_words/7 (since 1.173.0
%% written in place there).

%% Of the sentence's words, the meanings with no topic and never asked
%% (forty at most), where one of the words has several in one class; else
%% none.
ty_open_meanings(L, Surface, Ms) :-
    findall(W, ( ty_unjoin(L, Surface, T1), ty_uncontract(L, T1, T2),
                 ty_unsound(L, T2, Bases), member(W, Bases) ),
            Ws0),
    sort(Ws0, Ws),
    findall(Cs, ( member(W, Ws), member(C, [noun, adjective, verb, adverb]),
                  setof(M, ty_class_meaning(L, C, W, M), Cs) ),
            Groups),
    (   memberchk([_, _|_], Groups)
    ->  findall(M, ( member(Cs, Groups), member(M, Cs),
                     \+ ty_topic(M, _), \+ reason_live_topics(M, _) ),
                Ms0),
        sort(Ms0, Ms1),
        (   length(Ms1, N), N > 40 -> length(Ms, 40), append(Ms, _, Ms1) ; Ms = Ms1 )
    ;   Ms = []
    ).

%% The words of a sentence as written: the full stop off, the first word
%% lowered (a script with no capitals is unchanged).
ty_surface(Text, Mood, Open, Close, Words) :-
    ty_surface_written(Text, Mood, Open, Close, Written),
    ty_surface_lower(Written, Words).

ty_surface_lower([FirstA|Rest1], [First|Rest]) :-
    downcase_atom(FirstA, First),
    maplist(ty_lower_capital, Rest1, Rest).

%% The words as written, the marks off.
ty_surface_written(Text, Mood, Open, Close, Words) :-
    atom_string(A0, Text),
    ty_end_mark(A0, A1, Mood, Close),
    ty_open_mark(A1, A, Open),
    split_string(A, " ", " ", Parts0),
    exclude(==(""), Parts0, Parts),
    maplist([P, W]>>atom_string(W, P), Parts, Words).

%% THE FIRST WORD AS WRITTEN is read too, in a language whose nouns keep
%% their capital (ty_capital_nouns/1), where its tables hold it so: a noun
%% German writes with its capital (`Hunde schlafen.'), the
%% polite `Sie' (`Sie sehen den Hund.' is you or they).
%% So is a NAME (since 1.62.0): the first word as written, after the word
%% lowered, where a row of the language has the written one (`Socrates is
%% human.', `John', after the noun `john'), or no table of the language
%% has the lowered word and a row of another language has the written one
%% (German `Hans sieht den Hund.'; Italian `Chi vede il ragazzo?' asks, as
%% chi is Italian's, though an English row has `Chi') or the next word is
%% a name's (`Ahmet Bey'). A first name, a row with
%% a gender, is read as the name first, the word after (since 1.64.0: a
%% bare noun reads, so `John sees the dog.' was the noun john first).
ty_first_written(L, [FirstA|_], [First|Rest], Words) :-
    (   FirstA \== First
    ->  (   ty_capital_nouns(L), ty_table_word(L, FirstA)
        ->  ( Words = [FirstA|Rest] ; Words = [First|Rest] )
        ;   ty_cap_word(FirstA),
            (   once(ty_name(L, _, FirstA, _, _)) -> true
            ;   \+ ty_known_token(L, First),
                (   once(ty_name(_, _, FirstA, _, _)) -> true
                ;   Rest = [W2|_], ty_name_token(L, W2)
                )
            )
        ->  (   once(( ty_name(L, _, FirstA, G1, _), memberchk(G1, [m, f]) ))
            ->  ( Words = [FirstA|Rest] ; Words = [First|Rest] )
            ;   ( Words = [First|Rest] ; Words = [FirstA|Rest] )
            )
        ;   Words = [First|Rest]
        )
    ;   Words = [First|Rest]
    ).

ty_table_word(L, W) :-
    once(( ty_noun(L, _, _, _, W, _) ; ty_noun(L, _, _, _, _, W)
         ; ty_noun_case(L, _, _, _, W)
         ; '$ty_pron_word'(L, W) )).

%% A word a template always writes with its capital (ty_capital/3: English
%% `I') is its table's word, read and written.
ty_lower_capital(W, W0) :- ( ty_capital(_, W1, W) -> W0 = W1 ; W0 = W ).

ty_capital_word(L, W, C) :- ( atom(W), ty_capital(L, W, C0) -> C = C0 ; C = W ).

%% The mark at the end: a full stop (or none) a statement, `?' or `؟' a
%% question; and the mark a question may open with (Spanish `¿').
ty_end_mark(A0, A, Mood, Close) :-
    (   sub_atom(A0, B, 1, 0, C), ty_end_mood(C, Mood0)
    ->  sub_atom(A0, 0, B, _, A), Mood = Mood0, Close = C
    ;   A = A0, Mood = statement, Close = ''
    ).

ty_end_mood('.', statement).
ty_end_mood('?', question).
ty_end_mood('؟', question).

ty_open_mark(A0, A, Open) :-
    (   sub_atom(A0, 0, 1, _, '¿') -> sub_atom(A0, 1, _, 0, A), Open = '¿' ; A = A0, Open = '' ).

%% ---- forms chosen by the next word's sound -----------------------------------
%%
%% ty_before(L, Word, Patterns, Form, Join): Word is written Form when the
%% next word begins with one of Patterns, the longest pattern of all the
%% word's rows winning (so `a uni...' keeps `a' where `a' + a vowel is
%% `an'). A pattern is a list of letters, ty_letters/3 classes and `end'
%% (the word ends there: `agua' and not `aguacate'). Join `joined' writes
%% the form and the next word as one (`l'avvocato').

ty_sound(_, [], []).
ty_sound(L, [W, N|Ws], [Out|Rest]) :-
    atom(W), atom(N),
    ty_sound_form(L, W, N, F, J), !,
    ( J == joined -> Out = j(F) ; Out = F ),
    ty_sound(L, [N|Ws], Rest).
ty_sound(L, [W|Ws], [W|Rest]) :-
    ty_sound(L, Ws, Rest).

ty_sound_form(L, W, Next, Form, Join) :-
    atom_chars(Next, Cs),
    findall(Len-(F-J), ( ty_before(L, W, Patterns, F, J),
                         member(P, Patterns),
                         ty_pattern(L, P, Cs),
                         length(P, Len) ), Fits),
    Fits \== [],
    keysort(Fits, Sorted),
    last(Sorted, _-(Form-Join)),
    Form \== W.

ty_pattern(_, [], _).
ty_pattern(_, [end], []) :- !.
ty_pattern(L, [E|Es], [C|Cs]) :-
    E \== end,
    (   atom_length(E, 1) -> E == C ; ty_letters(L, E, Ls), memberchk(C, Ls) ),
    ty_pattern(L, Es, Cs).

%% Each word as the word of the table it may stand for: itself, or the
%% word whose form it is.
ty_unsound(_, [], []).
ty_unsound(L, [T|Ts], [B|Bs]) :-
    (   B = T
    ;   setof(B0, P^J^ty_before(L, B0, P, T, J), B0s),
        member(B, B0s), B \== T
    ),
    ty_unsound(L, Ts, Bs).

%% A written word split where it begins with a joined form, or a contraction
%% of one (`nell'acqua': `nell'' and `acqua'), and a verb from the
%% pronoun joined after it (`n'a-t-il': `n'', `a' and `-t-il').
ty_unjoin(_, [], []).
ty_unjoin(L, [T|Ts], Out) :-
    (   Out = [T|Rest]
    ;   ty_joinable(L, F), atom_concat(F, W, T), W \== '',
        (   Out = [F, W|Rest]
        ;   ty_inverted_split(L, W, V, P),
            Out = [F, V, P|Rest]
        )
    ;   ty_inverted_split(L, T, V, P),
        Out = [V, P|Rest]
    ),
    ty_unjoin(L, Ts, Rest).

%% A verb and the subject pronoun joined to it (`voit-il': `voit' and
%% `-il'; `pense-t-il': `pense' and `-t-il'), in a language with
%% ty_inversion/3.
ty_inverted_split(L, T, V, P) :-
    ty_inversion(L, J, JV),
    sub_atom(T, B, 1, _, '-'), B > 0,
    sub_atom(T, 0, B, _, V),
    sub_atom(T, B, _, 0, P),
    ( atom_concat(J, W, P) ; atom_concat(JV, W, P) ),
    ty_pronoun(L, s, [W], _).

ty_joinable(L, F) :-
    setof(F0, ty_joinable0(L, F0), Fs),
    member(F, Fs).

ty_joinable0(L, F) :- ty_before(L, _, _, F, joined).
ty_joinable0(L, C) :-
    ty_contraction(L, Parts, C),
    last(Parts, P),
    ty_before(L, _, _, P, joined).

%% A SHORT FORM (since 1.110.0, ty_short_form/3) opened before anything,
%% each of its rows a reading, so the sound is checked against the words it
%% stands for, which the writer writes (`He's family.' is read as `He is
%% family.'); a word of no row as it is.
%% The language and its words are tables made with the verb tables
%% ('$ty_short_made'/1, '$ty_shortw'/2 keyed by the word): asked of
%% ty_short_form/3, whose rows are all one language's, each read walked
%% them, 80 inferences in German, which has none.
ty_unshort(L, Ws, Out) :-
    (   '$ty_short_made'(L) -> ty_unshort_(Ws, L, Out0) ; Out0 = Ws ),
    (   '$ty_avj_made'(L), once(( '$ty_avj'(AW, L, _, _), memberchk(AW, Out0) ))
    ->  ty_avjoin(Out0, L, Out1)
    ;   Out1 = Out0
    ),
    (   '$ty_readas_made'(L), once(( '$ty_readas'(RW, L, _, _), memberchk(RW, Out1) ))
    ->  ty_readas(Out1, L, Out)
    ;   Out = Out1
    ).

%% WORDS READ AS OTHER WORDS (since 1.195.0, ty_read_as/3: English `has
%% got' is `has', `hasn't got' `doesn't have') once the short forms are
%% opened and an adverb's words joined, so `He's got the fidgets.' reads
%% as `He has the fidgets.' and `This thing has got to end.' as `This
%% thing has to end.', written so. The first words are a table made with
%% the verb tables ('$ty_readas'/4, '$ty_readas_made'/1), walked only
%% where one of them stands among the words.
ty_readas([], _, []).
ty_readas([W|Ws], L, Out) :-
    (   atom(W), '$ty_readas'(W, L, More, As), append(More, Rest0, Ws)
    ->  append(As, Rest, Out), ty_readas(Rest0, L, Rest)
    ;   Out = [W|Rest], ty_readas(Ws, L, Rest)
    ).

%% AN ADVERB OF SEVERAL WORDS (since 1.146.0: English `no longer', its
%% row's word 'no longer') is one token once the short forms are opened,
%% its words joined where they stand together, so it reads where an adverb
%% of one word reads (`He could no longer contain his hostility.') and is
%% written as its row's word. The language's first words are a table made
%% with the verb tables ('$ty_avj'/4, '$ty_avj_made'/1), and the words are
%% walked only where one of them stands among them: walked each time, the
%% English bench cost 0.4 % more inferences.
ty_avjoin([], _, []).
ty_avjoin([W|Ws], L, Out) :-
    (   atom(W), '$ty_avj'(W, L, More, J), append(More, Rest0, Ws)
    ->  Out = [J|Rest], ty_avjoin(Rest0, L, Rest)
    ;   Out = [W|Rest], ty_avjoin(Ws, L, Rest)
    ).

ty_unshort_([], _, []).
ty_unshort_([W|Ws], L, Out) :-
    (   atom(W), '$ty_shortw'(W, L)
    ->  ty_unshort_parts(L, W, Ws, Parts), append(Parts, Rest, Out)
    ;   Out = [W|Rest]
    ),
    ty_unshort_(Ws, L, Rest).

%% A short form of the copula's present before the perfect's last word
%% (since 1.158.0) stands for the perfect's first word: `He's been dry for
%% ten years.' is `He has been dry ...' (English `'s' is or has).
ty_unshort_parts(L, W, [B|_], Parts) :-
    atom(B), once(ty_copula(L, _, perfect, sg, pos, [Has, B])),
    ty_short_form(L, [P, Is], W), once(ty_copula(L, _, present, sg, pos, [Is])), !,
    Parts = [P, Has].
%% Before a word that is a verb's participle and no verb's past form (since
%% 1.179.0: `gotten', `taken', `done'), the short form stands for the
%% perfect's first word first and for the copula's present after it: `He's
%% always gotten a long leash.' is `He has always gotten ...', where the
%% passive `is gotten' read first. A word must stand after the participle
%% (`It's known.' is `It is known.'), and an adverb may stand before it.
ty_unshort_parts(L, W, Ws, Parts) :-
    ty_short_form(L, [P, Is], W), once(ty_copula(L, _, present, sg, pos, [Is])),
    ( Ws = [B, X|_] ; Ws = [M, B, X|_], atom(M), ty_adverb(L, _, M) ),
    atom(B), atom(X), \+ memberchk(X, ['.', '!', '?', ',', ';']), once(ty_participle_word(L, _, B)), \+ ty_verb_row(L, _, past, _, pos, [B]),
    once(ty_tense_form(L, perfect, sg, pos, [Has, participle])), !,
    ( Parts = [P, Has] ; Parts = [P, Is] ).
%% Before a word a row of ty_read_as/3 reads after the perfect's first
%% word (since 1.195.0: English `got' after `has'), all of the row's words
%% after it standing there, the short form stands
%% for that word: `He's got the fidgets.' is `He has got ...'.
ty_unshort_parts(L, W, Ws, Parts) :-
    Ws = [B|_], atom(B), '$ty_readas_made'(L),
    once(ty_tense_form(L, perfect, sg, pos, [Has, participle])),
    '$ty_readas'(Has, L, More, _), More = [B|_], append(More, _, Ws),
    ty_short_form(L, [P, Is], W), once(ty_copula(L, _, present, sg, pos, [Is])), !,
    Parts = [P, Has].
ty_unshort_parts(L, W, _, Parts) :- ty_short_form(L, Parts, W).

%% A contraction opened, or the word as it is.
ty_uncontract(_, [], []).
ty_uncontract(L, [T|Ts], Out) :-
    (   Out = [T|Rest]
    ;   ty_contraction(L, Parts, T), append(Parts, Rest, Out)
    ),
    ty_uncontract(L, Ts, Rest).

%% Two words written as one; a joined second word makes a joined one.
ty_contract(_, [], []).
%% A comma that opens a relative clause stops a contraction after it
%% (German `das Haus, in dem', where `in dem Haus' is `im Haus').
ty_contract(L, [',', A|Ws], [',', A|Rest]) :-
    ty_relative_comma(L), !,
    ty_contract(L, Ws, Rest).
ty_contract(L, [A, B|Ws], [C|Rest]) :-
    atom(A),
    ( B = j(B0) -> Joined = yes ; B0 = B, Joined = no ),
    atom(B0),
    ty_contraction(L, [A, B0], C0), !,
    ( Joined == yes -> C = j(C0) ; C = C0 ),
    ty_contract(L, Ws, Rest).
ty_contract(L, [W|Ws], [W|Rest]) :-
    ty_contract(L, Ws, Rest).

ty_join([], []).
%% A compound's word and the word after it, which loses its capital (since
%% 1.87.0: German `Leder' `Jacken', `Lederjacken').
ty_join([jc(F), N|Ws], Out) :- !,
    ( N = jc(N0) -> Joined = jc(FN) ; N0 = N, Joined = FN ),
    sub_atom(N0, 0, 1, _, C), sub_atom(N0, 1, _, 0, R), downcase_atom(C, C1),
    atomic_list_concat([F, C1, R], FN),
    ty_join([Joined|Ws], Out).
ty_join([jc(F)], [F]) :- !.
ty_join([j(F), N|Ws], [FN|Rest]) :- !,
    atom_concat(F, N, FN),
    ty_join(Ws, Rest).
ty_join([j(F)], [F]) :- !.
ty_join([W|Ws], [W|Rest]) :-
    ty_join(Ws, Rest).

%% A token that begins with a hyphen (a subject pronoun after the verb,
%% `-il') is written joined to the word before it.
ty_join_inverted([], []).
ty_join_inverted([W, H|Ws], Out) :-
    ty_inverted_token(H), !,
    atom_concat(W, H, WH),
    ty_join_inverted([WH|Ws], Out).
ty_join_inverted([W|Ws], [W|Out]) :-
    ty_join_inverted(Ws, Out).

ty_inverted_token(H) :-
    atom(H), sub_atom(H, 0, 1, _, '-'), atom_length(H, N), N > 1.

ty_text(L, Mood, Tokens, Text) :-
    ty_capital_words(Tokens, L, Tokens1),
    atomic_list_concat(Tokens1, ' ', Body),
    sub_atom(Body, 0, 1, _, F),
    sub_atom(Body, 1, _, 0, R),
    upcase_atom(F, U),
    (   Mood == question
    ->  ty_question_marks(L, Open, Close)
    ;   Open = '', Close = '.'
    ),
    atomic_list_concat([Open, U, R, Close], Text).

%% The tokens with their capitals (ty_capital/3), but a word that begins a
%% tense's words before the next of them stays small (since 1.162.0: `The
%% book may be lost.', where `may' is the month's `May' in `in May'), and
%% since 1.175.0 with an adverb's word between (`The rain may still
%% come.', written `May' through 1.174.0).
ty_capital_words([], _, []).
ty_capital_words([W|Ws], L, [C|Cs]) :-
    (   atom(W), ty_capital(L, W, C0), \+ ty_tense_ahead(L, W, Ws) -> C = C0 ; C = W ),
    ty_capital_words(Ws, L, Cs).

ty_tense_ahead(L, W, [N|Ns]) :-
    (   ty_tense_next(L, W, N) -> true
    ;   atom(N), ty_word_class(L, adverb, N), Ns = [N2|_], ty_tense_next(L, W, N2)
    ).

ty_tense_next(L, W, N) :-
    atom(N), \+ '$ty_pron_word'(L, W),
    (   ty_tense_form(L, _, _, _, [W, X|_]), ( X == N -> true ; X = form(_, _), '$ty_vfirst'(N, L, _) ) -> true
    ;   ty_copula(L, _, _, _, _, [W, N|_]) -> true
    ).

%% A sentence after a dash: its first word as the tables write it, no
%% capital the sentence's first place gives it.
ty_text_on(L, Mood, Tokens, Text) :-
    ty_capital_words(Tokens, L, Tokens1),
    atomic_list_concat(Tokens1, ' ', Body),
    (   Mood == question
    ->  ty_question_marks(L, Open, Close)
    ;   Open = '', Close = '.'
    ),
    atomic_list_concat([Open, Body, Close], Text).

%% ---- the meaning of a word with several -----------------------------------------
%%
%% The context of a read, ctx(Id, Words, Given, N): the words read, the
%% topics given and the number of the words (since 1.174.0: ty_meant/5
%% counted them at each word taken, a length/2 of the sentence each
%% time). A writer's first parse has none, and its check the words it
%% wrote; ty_meant//3 asks it after each word the grammar takes. What a
%% check works out for a word is kept under the context's Id (the memo
%% '$ty_memo', a global, not the knowledge base: ty_meant_each/8), so a
%% parse that takes the same word many times as it backtracks works it out
%% once.

%% A context is made in the two places that read (ty_read_words/7) and
%% check a write (ty_reads_as/6), each its body in place: ty_new_context/3
%% is gone since 1.174.0, when its last caller wrote it in place.


%% The meanings of a word in one class, looked up by the word (a linked
%% Persian form by the word it is a form of: before an adjective, or as
%% the last word of a relative clause's head).
ty_class_meaning(L, noun, W, M) :-
    ty_base_word(L, n, W, W0),
    ( ty_noun(L, M, _, _, W0, _) ; ty_noun(L, M, _, _, _, W0) ; ty_noun_case(L, M, _, _, W0) ).
ty_class_meaning(L, adjective, W, M) :-
    ty_base_word(L, a, W, W0),
    ty_adjective(L, M, _, _, W0).
ty_class_meaning(L, adjective, W, M) :-
    ty_adjective_ending(L, _, _, _, _, E), E \== '',
    atom_concat(W0, E, W),
    ty_adjective(L, M, _, _, W0).
ty_class_meaning(L, verb, W, M) :-
    (   atom(W), '$ty_vfirst_made'(L) -> '$ty_vfirst'(W, L, M) ; ty_verb(L, M, _, _, _, [W|_]) ).
ty_class_meaning(L, adverb, W, M) :- ty_adverb(L, M, W).
ty_class_meaning(L, adposition, W, M) :-
    (   atom(W), '$ty_adp_made'(L) -> '$ty_adpw'(W, L, M) ; ty_adposition(L, M, Ws), memberchk(W, Ws) ).

%% Ws, just taken (the words S follow), in the meaning Sense.
ty_meant(L, Sense, Ws, S, S) :-
    (   nb_current('$ty_context', Ctx), Ctx = ctx(Id, Full, _, NF)
    ->  length(Ws, NW), length(S, NS),
        Pos is NF - NW - NS,
        ty_meant_each(Ws, Pos, S, L, Sense, Id, Full, Ctx)
    ;   true
    ).

%% The first row of the word that fits the words around it decides; with
%% none, the topics. What is worked out is kept in the context's memo
%% ('$ty_memo'), the word at a position by p(Pos, W): the
%% words before it (Back, reversed) and after it (Ahead) are made only
%% where the memo has no answer. Through 1.164.0 they were made for every
%% word taken, its position counted from them, and the memo asked through
%% a predicate of its own (ty_memo/4) twice a word: 546 452 inferences of
%% English's round trips, 1 081 640 of Spanish's. The memo is a list of
%% Key-Value pairs since 1.174.0, asked by memberchk/2, one inference: an
%% AVL tree (library(assoc)) cost some sixteen steps a put and two a look,
%% 640 000 of English's round trips, and the list of one sentence's words
%% is short.
ty_meant_each([], _, _, _, _, _, _, _).
ty_meant_each([W|Ws], Pos, S, L, Sense, Id, Full, Ctx) :-
    (   nb_current('$ty_memo', memo(Id, A0)) -> true ; A0 = [] ),
    (   memberchk(p(Pos, W)-Fit, A0)
    ->  A1 = A0
    ;   length(Prefix, Pos), append(Prefix, _, Full), reverse(Prefix, Back),
        append(Ws, S, Ahead),
        ty_sense_fit(L, W, Back, Ahead, Fit),
        A1 = [p(Pos, W)-Fit|A0], nb_setval('$ty_memo', memo(Id, A1))
    ),
    (   Fit = sense(Sense1)
    ->  Sense1 = Sense
    ;   Sense =.. [C, M],
        (   memberchk(t(W, C)-Best, A1)
        ->  true
        ;   ty_topic_best(L, W, C, Ctx, Best),
            nb_setval('$ty_memo', memo(Id, [t(W, C)-Best|A1]))
        ),
        ( Best == all -> true ; memberchk(M, Best) )
    ),
    Pos1 is Pos + 1,
    ty_meant_each(Ws, Pos1, S, L, Sense, Id, Full, Ctx).

ty_sense_fit(L, W, Back, Ahead, Fit) :-
    (   ty_sense(L, W, Sense, B, A),
        ty_pattern_fits(L, B, Back),
        ty_pattern_fits(L, A, Ahead)
    ->  Fit = sense(Sense)
    ;   Fit = none
    ).

ty_pattern_fits(_, [], _).
ty_pattern_fits(L, [I|Is], Ws) :-
    (   nonvar(I), I = opt(I1)
    ->  (   Ws = [W|Ws1], ty_item_fits(L, I1, W), ty_pattern_fits(L, Is, Ws1)
        ;   ty_pattern_fits(L, Is, Ws)
        )
    ;   Ws = [W|Ws1],
        ty_item_fits(L, I, W),
        ty_pattern_fits(L, Is, Ws1)
    ).

ty_item_fits(_, I, _) :- var(I), !.
ty_item_fits(_, I, W) :- atom(I), !, I == W.
ty_item_fits(L, class(C), W) :- !, ty_word_class(L, C, W).
ty_item_fits(L, class(noun, F), W) :-
    ( ty_noun(L, _, G, A, W, _) ; ty_noun(L, _, G, A, _, W) ),
    ( F == G ; F == A ; F == animate, A == person ), !.
ty_item_fits(L, class(name, F), W) :-
    ty_name_token(L, W),
    ( once(ty_name(L, M, W, _, _)) -> true ; M = W ),
    (   ty_name_row(L, M, G, A)
    ->  ( F == G ; F == A ; F == animate, A == person )
    ;   memberchk(F, [animate, person])
    ), !.

ty_word_class(L, noun, W) :- ty_class_meaning(L, noun, W, _), !.
ty_word_class(L, adjective, W) :- ty_class_meaning(L, adjective, W, _), !.
ty_word_class(L, verb, W) :-
    (   ty_class_meaning(L, verb, W, _)
    ;   ty_negation(L, _, _, Ws, _), memberchk(W, Ws)
    ), !.
ty_word_class(L, article, W) :- ( ty_article(L, _, _, _, W) ; '$ty_art_multi'(L, W, _, _) ), !.
ty_word_class(L, mark, W) :- ty_mark(L, _, _, W, _), !.
ty_word_class(L, adposition, W) :- ty_class_meaning(L, adposition, W, _), !.
ty_word_class(L, adverb, W) :- ty_adverb(L, _, W), !.
ty_word_class(L, copula, W) :- '$ty_cword'(L, W, _), !.
ty_word_class(L, relative, W) :- ty_relative(L, _, Ws, _), memberchk(W, Ws), !.
ty_word_class(L, possessive, W) :- ty_possessive_pronoun(L, Ws, _, _), memberchk(W, Ws), !.

%% Of the word's meanings in class C, the ones whose topics the context
%% has the most of; all when the context has none of any.
ty_topic_best(L, W, C, Ctx, Best) :-
    (   setof(M1, ty_class_meaning(L, C, W, M1), Ms),
        Ms = [_, _|_],
        findall(N-M1, ( member(M1, Ms), ty_topic_count(L, W, M1, Ctx, N) ), Pairs),
        max_member(Max-_, Pairs),
        Max > 0
    ->  findall(M1, member(Max-M1, Pairs), Best)
    ;   Best = all
    ).

ty_topic_count(L, W, M, Ctx, N) :-
    findall(T, ( ty_meaning_topic(M, T), ty_context_has(L, W, T, Ctx) ), Ts),
    length(Ts, N).

%% The context has a topic when it was given, or when another word of the
%% sentence, with one meaning in its class, has it (`saw' is no context of
%% its own: the noun, a tool, would choose the verb `to saw'). The words
%% are found from the topic, by meaning, and not each word of the sentence
%% by its form: a table of thousands of verbs is not walked for every word
%% read.
ty_context_has(_, _, T, ctx(_, _, Given, _)) :- memberchk(T, Given), !.
ty_context_has(L, W, T, ctx(_, Words, _, _)) :-
    ty_topic_meaning(T, M),
    ty_meaning_word(L, M, C, W1),
    W1 \== W,
    memberchk(W1, Words),
    setof(M1, ty_class_meaning(L, C, W1, M1), [M]), !.

ty_topic_meaning(T, T).
ty_topic_meaning(T, M) :- ty_topic(M, T).
ty_topic_meaning(T, M) :- reason_live_topics(M, Ts), memberchk(T, Ts).

ty_meaning_word(L, M, noun, W) :- ty_noun(L, M, _, _, S, P), ( W = S ; W = P ).
ty_meaning_word(L, M, adjective, W) :- ty_adjective(L, M, _, _, W).
ty_meaning_word(L, M, verb, W) :- ty_verb(L, M, _, _, _, [W|_]).
ty_meaning_word(L, M, adverb, W) :- ty_adverb(L, M, W).

%% The check's view of a ty_sense/5 row: the word has the sense, and each
%% pattern is a list of items.
ty_has_sense(L, W, mark(R)) :- !, ty_mark(L, R, _, W, _), !.
ty_has_sense(L, W, copula(K)) :- !, '$ty_cword'(L, W, K), !.
ty_has_sense(L, W, S) :-
    compound(S), S =.. [C, M],
    memberchk(C, [noun, adjective, verb, adverb, adposition]),
    ty_class_meaning(L, C, W, M), !.

ty_pattern_items(P) :-
    is_list(P),
    forall(member(I, P), ty_pattern_item(I)).

ty_pattern_item(I) :- var(I), !.
ty_pattern_item(I) :- atom(I), !.
ty_pattern_item(opt(I)) :- !, ty_pattern_item(I).
ty_pattern_item(class(C)) :- !,
    memberchk(C, [noun, adjective, verb, article, mark, adposition, adverb, copula,
                  relative, possessive]).
ty_pattern_item(class(noun, F)) :- atom(F).
ty_pattern_item(class(name, F)) :- atom(F).

%% ---- the grammar ---------------------------------------------------------------------

%% ---- repair: a sentence the template does not allow --------------------------------
%%
%% The template's checks are where the reader refuses a sentence: an
%% order, an agreement, a mark, a form the next word chooses, a question's
%% order or its marks. In a repair each of them has a second road, taken
%% only where the first fails, that reads on and notes a FAULT; the reader
%% allows one fault, then two, then three (`$ty_fault_max'), keeps the
%% readings with the fewest (and of those the least costly), and the
%% writer writes each IR as the template has it:
%%
%%     ?- typology_repair(spanish, 'Los perro ven al gato.', IR, Fs, T).
%%     Fs = [agreement(noun, perro)], T = 'Los perros ven al gato.'
%%
%% One fault rather than two (the article and the verb, `El perro ve al
%% gato.') is the repair that changes the least. A word no table has is
%% not repaired: the repair fails at once.

typology_repair(L, Text, IR, Repairs, Fixed) :-
    must_be(atom, L),
    (   typology_read(L, Text, _)
    ->  typology_read(L, Text, IR), Repairs = [], Fixed = Text
    ;   ty_surface(Text, _, _, _, Surface),
        ty_known_words(L, Surface),
        ty_repairs(L, Text, Surface, Best),
        member(Fixed-(IR-Repairs), Best)
    ).

%% The readings of the fewest faults, written, and ranked: the faults
%% weighed (a clause's order and a mood are 2: `What the boy sees?' is
%% `What does the boy see?', a question's order, not `What sees the boy?',
%% the clause's), then the question's cost, then the most words of the
%% sentence kept (`La niña pequeña duerme.', not `El niño pequeño
%% duerme.', where `niña' is a child); one repair a text.
ty_repairs(L, Text, Surface, Best) :-
    ty_surface(Text, Mood0, Open, Close, _),
    between(1, 3, Max),
    findall(C-(IR-Fs), ty_lenient_read(L, Surface, Mood0, Open, Close, Max, IR, Fs, _, C), All),
    All \== [], !,
    findall(k(W, C, NK)-(Fixed-(IR-Fs)),
            ( member(C-(IR-Fs), All),
              typology_write(L, IR, Fixed),
              ty_faults_weight(Fs, W),
              ty_surface(Fixed, _, _, _, FixedWords),
              ty_kept(FixedWords, Surface, 0, K), NK is -K ), Keyed),
    keysort(Keyed, [Key-_|_]),
    findall(X, member(Key-X, Keyed), Xs),
    ty_one_a_text(Xs, [], Best).

ty_faults_weight(Fs, W) :-
    foldl([F, W0, W1]>>( ty_fault_weight(F, X), W1 is W0 + X ), Fs, 0, W).

ty_fault_weight(order(clause, _), 2) :- !.
ty_fault_weight(mood(_), 2) :- !.
ty_fault_weight(_, 1).

%% The words of Fixed that the sentence has (each once).
ty_kept([], _, K, K).
ty_kept([W|Ws], Have, K0, K) :-
    (   selectchk(W, Have, Rest) -> K1 is K0 + 1 ; Rest = Have, K1 = K0 ),
    ty_kept(Ws, Rest, K1, K).

ty_one_a_text([], _, []).
ty_one_a_text([F-X|Xs], Seen, Best) :-
    (   memberchk(F, Seen)
    ->  Best = Rest
    ;   Best = [F-X|Rest]
    ),
    ty_one_a_text(Xs, [F|Seen], Rest).

%% Every word is one the tables have, as some reading of it takes it apart
%% (`nell'acqua' is `in', `l'' and `acqua'): a word no table has is no
%% repair to search for.
ty_known_words(L, Surface) :-
    forall(member(W, Surface), ty_known_token(L, W)).

ty_known_token(L, W) :-
    ty_unshort(L, [W], T0),
    ty_unjoin(L, T0, T1),
    ty_uncontract(L, T1, T2),
    ty_unsound(L, T2, Bs),
    forall(member(B, Bs), ty_known_base(L, B)), !.

ty_known_base(L, B) :-
    (   member(C, [noun, adjective, verb, article, mark, adposition, adverb, copula]),
        ty_word_class(L, C, B)
    ;   ty_wh_word(L, _, Ws), memberchk(B, Ws)
    ;   ty_question_form(L, _, _, Ws, _), memberchk(B, Ws)
    ;   ty_question(L, _, _, particle(B, _))
    ;   ty_question(L, _, _, particle(Ws, _)), is_list(Ws), memberchk(B, Ws)
    ;   ty_wh_tonic(L, _, Ws), memberchk(B, Ws)
    ;   ty_inversion(L, J, JV), ( atom_concat(J, W, B) ; atom_concat(JV, W, B) ),
        ty_pronoun(L, s, [W], _)
    ;   ty_and(L, Ws), memberchk(B, Ws)
    ;   ty_conjunction(L, _, Ws), memberchk(B, Ws)
    ;   ty_subordinator(L, _, Ws), memberchk(B, Ws)
    ;   ty_relative(L, _, Ws, _), memberchk(B, Ws)
    ;   ty_relative_pronoun(L, Ws, _), memberchk(B, Ws)
    ;   ty_resumptive(L, Ws, _), memberchk(B, Ws)
    ;   ty_possessive(L, _, Ws, _), memberchk(B, Ws)
    ;   ty_relative_possessive(L, Ws, _), memberchk(B, Ws)
    ;   ty_possessive_pronoun(L, Ws, _, _), memberchk(B, Ws)
    ;   atom(B), '$ty_cmp_made'(L), once(ty_cmp_word(L, _, _, B))
    ;   '$ty_pron_word'(L, B)
    ;   ty_complement(L, _, Ws), memberchk(B, Ws)
    ;   ty_phrasal(L, _, _, B, _)
    ;   ty_negation_place(L, Ws, _), memberchk(B, Ws)
    ;   ty_answer(L, _, Ws), ( memberchk(B, Ws) ; last(Ws, W), ty_answer_comma(L, M), atom_concat(W, M, B) )
    ;   ty_verb(L, _, _, _, _, Ws), memberchk(B, Ws)
    ), !.

ty_lenient_read(L, Surface, Mood0, Open, Close, Max, IR, Fs, N, C) :-
    b_setval('$ty_lenient', yes),
    b_setval('$ty_fault_max', Max),
    b_setval('$ty_faults', f([])),
    ty_lenient_mood(L, Mood0, Open, Close, Mood),
    ty_read_bases(L, Surface, [], Mood, IR0, C),
    b_getval('$ty_faults', f(Fs0)),
    reverse(Fs0, Fs),
    length(Fs, N),
    ty_ir_out(IR0, IR).

%% The mood the marks say, its marks a fault where they are not the
%% language's (`El niño ve al perro?'); or the other mood, a fault
%% (`El niño ve qué.', `Does the boy see the dog.').
ty_lenient_mood(L, Mood0, Open, Close, Mood) :-
    (   Mood = Mood0,
        (   ty_marks_fit(L, Mood, Open, Close) -> true ; ty_fault(marks(Mood)) )
    ;   ty_other_mood(Mood0, Mood),
        ty_fault(mood(Mood))
    ).

ty_other_mood(statement, question).
ty_other_mood(question, statement).

%% The hot paths ask the global themselves (since 1.164.0: a call of
%% ty_lenient/0 was one inference more each time, 95 448 of them in the
%% English bench's round trips).
ty_lenient :- nb_current('$ty_lenient', yes).

%% A fault noted, while the budget lasts. The list is kept inside f/1:
%% cocolog 3.72.0's b_getval/2 of an atomic value (`[]') hands back the
%% global's own cell, and a b_setval/2 of [F|Fs] over it made a cycle.
ty_fault(F) :-
    nb_current('$ty_lenient', yes),
    b_getval('$ty_faults', f(Fs)),
    b_getval('$ty_fault_max', Max),
    length(Fs, K), K < Max,
    b_setval('$ty_faults', f([F|Fs])).

%% An order the template keeps, or in a repair any other, a fault.
ty_order_at(L, Level, Order) :-
    (   ty_order(L, Level, Order)
    ;   nb_current('$ty_lenient', yes),
        typology_choices(Level, Os), member(Order, Os),
        \+ ty_order(L, Level, Order),
        ty_fault(order(Level, Order))
    ).

ty_question_at(L, Kind, Level, Rule) :-
    (   ty_question(L, Kind, Level, Rule)
    ;   nb_current('$ty_lenient', yes),
        member(Rule, [unchanged, front(all), front(first)]),
        \+ ty_question(L, Kind, Level, Rule),
        ty_fault(question(Kind, Level, Rule))
    ).

ty_wh_at(L, Place) :-
    (   ty_wh(L, Place)
    ;   nb_current('$ty_lenient', yes),
        ty_values(wh_place, Ps), member(Place, Ps),
        Place \== all_front,
        \+ ty_wh(L, Place),
        ty_fault(wh_place(Place))
    ).

%% ---- questions ---------------------------------------------------------------------
%%
%% A question is a clause or a copula clause in an order its kind's rule
%% makes from the statement's (ty_question/4): a yes or no question as the
%% rule says; a question word moved to the front (ty_wh/2) and the rule on
%% the rest, unless it is the subject (`Who sees the dog?'). The parts are
%% the statement's, and f (front(first): the verb's first word) and q (a
%% particle). The kind and the place of the question word are chosen
%% first, and the IR is checked last: a yes or no question has no question
%% word, a question with one has one.

ty_ask(L, question(C), Cost) --> ty_ask_clause(L, C, Cost).
ty_ask(L, question(C), Cost) --> ty_ask_copula(L, C, Cost).
%% A NOUN PHRASE'S EXISTENCE ASKED (since 1.218.0): question(exist(T, P,
%% NP)), `Is there a doctor?', `Will there be signage?', `Is there not a
%% way?'. Where the language's existence is one word and its yes or no
%% question puts the copula's first word first (English), the question is
%% the statement with its first two words the other way round.
ty_ask(L, question(C), 0, S0, S) :-
    ty_question(L, yes_no, copula, front(first)),
    ty_existential(L, [E]),
    (   nonvar(S0)
    ->  S0 = [W, E|R], atom(W),
        ty_exist_clause(L, C, [E, W|R], S)
    ;   ty_exist_clause(L, C, [E, W|R], S),
        S0 = [W, E|R]
    ).
%% A QUESTION IN THE PROGRESSIVE (since 1.209.0: `Where is she heading?'
%% question(clause(head, prog(present), pos, pron(3, sg, f), none,
%% [wh(where)]))): the clause's question with '$ty_prog' on, as the
%% statement's progressive (ty_progressive//2); reading, only where a word
%% the rows put before ing and, later, a word in -ing stand in the words.
ty_ask(L, question(C), Cost) -->
    { C = clause(_, T, _, _, _, _), ( var(T) -> true ; T = prog(_) ), '$ty_prog_made'(L) },
    ty_prog_q_ahead(L),
    { T = prog(_),
      ( nb_current('$ty_prog', Old) -> true ; Old = off ),
      b_setval('$ty_prog', on) },
    ty_ask_clause(L, C, Cost),
    { b_setval('$ty_prog', Old) }.

ty_prog_q_ahead(L, S0, S0) :-
    (   var(S0) -> true
    ;   append(_, [A|R], S0), atom(A), '$ty_ingw'(A, L),
        member(X, R), atom(X), atom_concat(_, ing, X)
    ->  true
    ).

ty_ask_clause(L, C, Cost) -->
    { C = clause(_, _, _, _, O, Js),
      b_setval('$ty_front', f(none)),
      ty_order_at(L, clause, Order0),
      ty_valency(Order0, O, Order1),
      ty_adjunct_order(L, Order1, Js, Order2),
      ty_ask_kind(C, Kind, Part),
      Q = q(_, _, _, _, _),
      ty_ask_order(L, Kind, Part, clause, Order2, Order, Q),
      ty_order_cost(Order, Order2, Cost),
      C = clause(_, _, P, _, _, _),
      ty_neg_clause(L, C, Order, Order3a),
      Q = q(QRule, _, _, _, _),
      ty_verb_split(L, C, QRule, Order3a, Order3) },
    ty_extraposed(L, o, O, Order3, Order4),
    { C = clause(_, _, _, S, _, _) },
    ty_extraposed(L, s, S, Order4, Order5),
    { ty_lead(Order5) },
    ty_ask_parts(Order5, L, C, Q, How),
    { ty_wh_count(C, Kind),
      ty_wh_first(C, Part),
      ty_roles_ok(L, C),
      \+ ty_do_adverb(L, C),
      ty_object_ok(L, C, How),
      ty_comp_wh_ok(L, Order, C, How),
      ty_front_ok(C),
      ty_split_kept(L, C, QRule, Order5),
      ty_kein_ok(L) }.

ty_ask_copula(L, C, Cost) -->
    { C = copula(_, _, _, Pred),
      b_setval('$ty_front', f(none)),
      ty_order_at(L, copula, Order0),
      ty_ask_kind(C, Kind, Part),
      Q = q(_, _, _, Features, Rows),
      ty_ask_order(L, Kind, Part, copula, Order0, OrderA, Q),
      ty_order_cost(OrderA, Order0, Cost),
      C = copula(_, P, _, _),
      ty_copula_neg_order(L, C, OrderA, OrderB0),
      ty_copula_split(L, C, OrderB0, OrderB) },
    ty_extraposed(L, p, Pred, OrderB, Order1),
    { C = copula(_, _, S, _) },
    ty_extraposed(L, s, S, Order1, Order2),
    { ty_lead(Order2) },
    ty_ask_parts(Order2, L, C, Q, _),
    { Features = [_, N, _, G],
      ty_predicate_ok(Pred, Rows, G, N),
      ty_wh_count(C, Kind),
      ty_wh_first(C, Part),
      ty_front_ok(C),
      ty_kein_ok(L) }.

%% A question's cost: the pairs of the statement's parts it puts the other
%% way round. Of several readings the reader keeps the least costly, so
%% the part after an SVO verb is its object (`Chi vede il ragazzo?' is who
%% sees the boy, at 0, not whom the boy sees, at 3); a tie keeps both.
ty_order_cost(Order, Base, Cost) :-
    ty_shared_parts(Order, Base, Shared),
    ty_inversions(Shared, Base, 0, Cost).

ty_shared_parts([], _, []).
ty_shared_parts([P|Ps], Base, Shared) :-
    (   memberchk(P, Base) -> Shared = [P|Rest] ; Shared = Rest ),
    ty_shared_parts(Ps, Base, Rest).

ty_inversions([], _, C, C).
ty_inversions([P|Ps], Base, C0, C) :-
    nth0(I, Base, P), !,
    findall(x, ( member(Q, Ps), nth0(J, Base, Q), J < I ), Xs),
    length(Xs, K),
    C1 is C0 + K,
    ty_inversions(Ps, Base, C1, C).

%% The kind, and the part whose question word moves. A question word is
%% wh(M); a noun phrase whose article is `which' (np(dog, sg, which, []):
%% `Which dog does the boy see?'); or the one adjunct, a wh(M) or an
%% adposition phrase of such a noun phrase (`In which house does the dog
%% sleep?'). Of several, the subject's moves, else the object's, else the
%% adjunct's, and the others stay in place (`Who sees what?'); reading,
%% an object or an adjunct after the one that moves may be a question word
%% too, and ty_wh_first/2 holds the order at the end.
ty_ask_kind(clause(_, _, _, S, O, Js), Kind, Part) :-
    (   Kind = yes_no, Part = none
    ;   Kind = wh, Part = s, ty_asked(S), ty_maybe_wh(O), ty_maybe_wh_js(Js)
    ;   Kind = wh, Part = o, ty_asked(O), ty_maybe_wh_js(Js)
    ;   Kind = wh, Part = j, ty_asked_js(Js)
    ).
ty_ask_kind(copula(_, _, S, P), Kind, Part) :-
    (   Kind = yes_no, Part = none
    ;   Kind = wh, Part = s, ty_asked(S), ty_maybe_wh(P)
    ;   Kind = wh, Part = p, P = wh(_)
    ).

ty_asked(X) :- ( X = wh(_) ; X = np(_, _, D, _), ty_asking_det(D) ).

ty_asked_js([J]) :- ( J = wh(_) ; J = pp(_, np(_, _, D, _)), ty_asking_det(D) ).

%% The articles that ask (since 1.218.0): `which', and `how many' and `how
%% much' (`How many dogs bark?' np(dog, pl, how_many, [])).
ty_asking_det(which).
ty_asking_det(how_many).
ty_asking_det(how_much).

%% Reading, a question word in place is bound before it is read; a noun
%% phrase of `which' needs nothing (its article says it).
ty_maybe_wh(X) :- ( var(X) -> ( X = wh(_) ; true ) ; true ).

ty_maybe_wh_js(Js) :- ( var(Js) -> ( Js = [wh(_)] ; true ) ; true ).

ty_wh_count(C, Kind) :-
    findall(x, ty_wh_in(C), Xs),
    length(Xs, N),
    ( Kind == yes_no -> N =:= 0 ; N >= 1 ).

ty_wh_in(clause(_, _, _, S, O, Js)) :-
    ( ty_is_asked(S) ; ty_is_asked(O) ; member(J, Js), ty_is_asked_j(J) ).
ty_wh_in(copula(_, _, S, P)) :- ( ty_is_asked(S) ; ty_is_asked(P) ).

ty_is_asked(X) :- nonvar(X), ( X = wh(_) ; X = np(_, _, D, _), nonvar(D), ty_asking_det(D) ).

ty_is_asked_j(J) :- nonvar(J), ( J = wh(_) ; J = pp(_, NP), ty_is_asked(NP) ).

%% The question word that moved is the first of the subject, the object
%% and the adjunct that holds one.
ty_wh_first(clause(_, _, _, S, O, _), Part) :-
    (   Part == o -> \+ ty_is_asked(S)
    ;   Part == j -> \+ ty_is_asked(S), \+ ty_is_asked(O)
    ;   true
    ).
ty_wh_first(copula(_, _, S, _), Part) :-
    (   Part == p -> \+ ty_is_asked(S) ; true ).

%% The order of a question; Q = q(Rule, Moved, VerbWords, Features, Rows),
%% Moved yes where the rule moved the verb.
%% EVERY QUESTION WORD AT THE FRONT (ty_wh(L, all_front): Bulgarian `Кой
%% какво вижда?', who what sees): the first part holding one, then each
%% part after it in the order s, o, j (s, p of a copula) that holds one, and
%% the rule on the rest (none where the subject is asked). Reading, any of
%% the later parts may stand there; the parts at the front are kept
%% (`$ty_front') and held to the IR at the end (ty_front_ok/1).
ty_ask_order(L, wh, Part, Level, Order0, Order, q(Rule, Moved, _, _, _)) :-
    ty_wh(L, all_front), !,
    ty_later_parts(Part, Level, Order0, Later),
    ty_some(Later, More),
    Front = [Part|More],
    b_setval('$ty_front', f(Front)),
    subtract(Order0, Front, Rest),
    (   Part == s
    ->  Rule = unchanged, Moved = no, Rest1 = Rest
    ;   ty_question_at(L, wh, Level, Rule),
        ty_ask_rule(Rule, Level, Rest, Rest1, Moved)
    ),
    append(Front, Rest1, Order).
ty_ask_order(L, wh, s, _, Order0, Order, q(unchanged, no, _, _, _)) :- !,
    (   ty_wh(L, front) -> ty_put_first(s, Order0, Order) ; Order = Order0 ).
%% A question word that is a complement's noun phrase goes to the front
%% without its adposition where the adposition stays (ty_complement_wh/2):
%% the front takes ow, the object's place keeps op (`What does the boy
%% think about?'). It is tried first, and op reads only a complement.
ty_ask_order(L, wh, o, clause, Order0, Order, q(Rule, Moved, _, _, _)) :-
    ty_strand_at(L),
    ty_wh_at(L, front),
    once(append(A, [o|B], Order0)),
    append(A, [ow, op|B], Order1),
    ty_wh_order(front, L, ow, clause, Order1, Order, Rule, Moved).
ty_ask_order(L, wh, Part, Level, Order0, Order, q(Rule, Moved, _, _, _)) :- !,
    ty_wh_at(L, Place),
    ty_wh_order(Place, L, Part, Level, Order0, Order, Rule, Moved).
ty_ask_order(L, yes_no, _, Level, Order0, Order, q(Rule, Moved, _, _, _)) :-
    ty_question_at(L, yes_no, Level, Rule),
    ty_ask_rule(Rule, Level, Order0, Order, Moved).

%% The adposition stays where the template says so; in a repair, where it
%% says it moves, a fault.
ty_strand_at(L) :-
    (   ty_comp_rule(L, stays)
    ->  true
    ;   nb_current('$ty_lenient', yes), ty_fault(complement_wh(stays))
    ).

%% A complement moved to the front with its question word (`¿En qué piensa
%% el niño?') is the template's only where its adposition moves; in a
%% repair, a fault (`About what does the boy think?' is `What does the boy
%% think about?').
ty_comp_wh_ok(L, Order, clause(_, _, _, _, O, _), How) :-
    (   nonvar(How), How = comp(_), nonvar(O), O = wh(_), Order = [o|_],
        \+ ty_comp_rule(L, moves)
    ->  nb_current('$ty_lenient', yes), ty_fault(complement_wh(moves))
    ;   true
    ).

%% Where a question word stands: at the front, the rule on the rest; in
%% place, the statement's order kept (French `La fille vit qui ?', Persian;
%% 1.36.0: through 1.35.0 the rule moved the verb there too); or right after the subject, nothing else moved (Italian `La
%% ragazza chi vide?', whom the girl saw, where `Chi vide la ragazza?'
%% would be who saw her).
ty_wh_order(front, L, Part, Level, Order0, [Part|Rest1], Rule, Moved) :-
    ty_question_at(L, wh, Level, Rule),
    once(select(Part, Order0, Rest)),
    ty_ask_rule(Rule, Level, Rest, Rest1, Moved).
ty_wh_order(in_place, _, _, _, Order, Order, unchanged, no).
ty_wh_order(after(s), _, Part, _, Order0, Order, unchanged, no) :-
    once(select(Part, Order0, Rest)),
    once(append(A, [s|B], Rest)),
    append(A, [s, Part|B], Order).

ty_put_first(P, Order0, [P|Rest]) :- select(P, Order0, Rest), !.

%% The parts after Part that a question word may stand in, of those the
%% order has.
ty_later_parts(Part, Level, Order0, Later) :-
    ( Level == clause -> All = [s, o, j] ; All = [s, p] ),
    append(_, [Part|After], All), !,
    include([P]>>memberchk(P, Order0), After, Later).

ty_some([], []).
ty_some([X|Xs], [X|Ys]) :- ty_some(Xs, Ys).
ty_some([_|Xs], Ys) :- ty_some(Xs, Ys).

%% The parts at the front are the parts that hold a question word.
ty_front_ok(C) :-
    b_getval('$ty_front', f(Front)),
    (   Front == none
    ->  true
    ;   forall(ty_wh_part(C, P, Asked), ( memberchk(P, Front) -> Asked == yes ; Asked == no ))
    ).

ty_wh_part(clause(_, _, _, S, O, Js), P, A) :-
    (   P = s, ty_yes(ty_is_asked(S), A)
    ;   P = o, ty_yes(ty_is_asked(O), A)
    ;   P = j, ty_yes(( nonvar(Js), member(J, Js), ty_is_asked_j(J) ), A)
    ).
ty_wh_part(copula(_, _, S, Pr), P, A) :-
    (   P = s, ty_yes(ty_is_asked(S), A)
    ;   P = p, ty_yes(ty_is_asked(Pr), A)
    ).

ty_yes(G, A) :- ( call(G) -> A = yes ; A = no ).

ty_ask_rule(unchanged, _, O, O, no).
ty_ask_rule(particle(_, start), _, O, [q|O], no).
ty_ask_rule(particle(_, end), _, O, O1, no) :- append(O, [q], O1).
ty_ask_rule(front(all), Level, O, O1, yes) :-
    ty_head(Level, H),
    select(H, O, O2), !,
    ty_before_subject(H, O2, O1).
ty_ask_rule(front(first), _, O, O1, yes) :-
    ty_before_subject(f, O, O1).
ty_ask_rule(invert(pronoun), _, O, O, no).

ty_head(clause, v).
ty_head(copula, c).

ty_before_subject(X, O, O1) :-
    append(A, [s|B], O), !,
    append(A, [X, s|B], O1).

ty_ask_parts([], _, _, _, _) --> [].
ty_ask_parts([P|Ps], L, C, Q, How) --> ty_ask_part(P, L, C, Q, How), ty_ask_parts(Ps, L, C, Q, How).

ty_ask_part(s, L, clause(_, _, _, S, _, _), q(R, _, _, _, _), _) -->
    { ty_inv_on(L, R) }, !,
    ty_inv_subject(R, L, S, _).
ty_ask_part(s, L, copula(_, _, S, _), q(R, _, _, F, _), _) -->
    { ty_inv_on(L, R) }, !,
    ty_inv_subject(R, L, S, F).
ty_ask_part(s, L, clause(_, _, _, S, _, _), _, _) --> ty_role(L, s, S).
ty_ask_part(s, L, copula(_, _, S, _), q(_, _, _, F, _), _) --> ty_role(L, s, S, F).
ty_ask_part(o, L, clause(V, _, _, _, O, _), _, How) --> ty_object(L, V, O, How).
%% A question word moved without its complement's adposition (ow), and the
%% adposition left in the object's place (op): `What does the boy think
%% about?'.
ty_ask_part(ow, L, clause(_, _, _, _, O, _), _, _) --> { nonvar(O), O = wh(M) }, ty_wh_words(L, M, clitic).
ty_ask_part(op, L, clause(V, _, _, _, _, _), _, comp(Ws)) -->
    { ty_complement_words(L, V, Ws) },
    ty_tokens(Ws).
ty_ask_part(j, L, clause(V, _, _, _, O, Js), _, _) --> { b_setval('$ty_jv', V/O) }, ty_adjuncts(L, Js).
ty_ask_part(p, L, copula(_, _, _, Pred), q(_, _, _, _, R), _) --> ty_predicate(L, Pred, R).
ty_ask_part(v, L, C, Q, _) --> ty_ask_verb(L, C, Q), { Q = q(_, _, VW, _, _) }, ty_ask_inv(L, C, Q, VW).
ty_ask_part(c, L, C, Q, _) --> ty_ask_verb(L, C, Q), { Q = q(_, _, VW, _, _) }, ty_ask_inv(L, C, Q, VW).
ty_ask_part(vf(R), L, C, Q, _) --> ty_split_first(R, L, C, Q).
ty_ask_part(vr(R), L, C, Q, _) --> ty_split_rest(R, L, C, Q).
ty_ask_part(f, L, C, Q, _) --> ty_ask_first(L, C, Q).
ty_ask_part(q, _, _, q(particle(W, _), _, _, _, _), _) --> { atom(W) -> Ws = [W] ; Ws = W }, ty_tokens(Ws).
ty_ask_part(n(Ws), _, _, _, _) --> ty_tokens(Ws).
ty_ask_part(oh(X), L, clause(V, _, _, _, O, _), _, How) --> ty_object_head(L, V, O, How, X).
ty_ask_part(ot(X), L, _, _, _) --> ty_rel_tail(L, X).
ty_ask_part(ph(X), L, copula(_, _, _, Pred), q(_, _, _, _, []), _) --> ty_predicate_head(L, Pred, X).
ty_ask_part(pt(X), L, _, _, _) --> ty_rel_tail(L, X).
ty_ask_part(sh(X), L, clause(_, _, _, S, _, _), _, _) --> ty_subject_head(L, S, X).
ty_ask_part(sh(X), L, copula(_, _, S, _), q(_, _, _, F, _), _) -->
    { X = x(_, F, _) }, ty_subject_head(L, S, X).
ty_ask_part(st(X), L, _, _, _) --> ty_rel_tail(L, X).

%% The verb (or the copula). Under front(first) part f, before the
%% subject, is its first word and this part the rest: writing, f looks the
%% words up; reading, this part does, once it has the rest.
ty_ask_verb(L, C, q(Rule, Moved, VW, _, _), S0, S) :-
    ty_ask_subject(C, Subj),
    b_setval('$ty_csubj', Subj),
    (   Rule == front(first)
    ->  (   var(S0)
        ->  VW = [_|Rest], append(Rest, S, S0)
        ;   between(0, 3, K), length(Rest, K), append(Rest, S, S0),
            VW = [_|Rest],
            ty_ask_words(L, C, Moved, VW)
        )
    ;   (   var(S0)
        ->  ty_ask_words(L, C, Moved, Ws), append(Ws, S, S0)
        ;   ty_ask_min(C, Min), between(Min, 4, K), length(Ws, K), append(Ws, S, S0),
            ty_ask_words(L, C, Moved, Ws)
        ),
        VW = Ws,
        ty_ask_meant(L, C, Ws, S)
    ).

ty_ask_first(L, C, q(_, Moved, VW, _, _), S0, S) :-
    (   var(S0)
    ->  ty_ask_words(L, C, Moved, VW), VW = [W1|_], S0 = [W1|S]
    ;   S0 = [W1|S], VW = [W1|_]
    ).

ty_ask_min(clause(_, _, _, _, _, _), 1).
ty_ask_min(copula(_, _, _, _), 0).

ty_ask_meant(L, clause(V, _, _, _, _, _), Ws, S) :- !, ty_meant(L, verb(V), Ws, S, S).
ty_ask_meant(_, _, _, _).

%% INVERSION (ty_inversion/3: French). Under the rule invert(pronoun) a
%% pronoun of the subject follows the verb, joined to it: a copy of a noun
%% phrase subject, which keeps its place (`Le garçon voit-il le chien?'),
%% or a pronoun subject itself, which then stands nowhere else (`Voit-il
%% le chien?'). Under front(all), the verb before the subject, a pronoun
%% subject is so joined (`Que voit-il?'), a noun phrase is not (`Que voit
%% le garçon?'). The pronoun is part of the verb's part, so the negation
%% stands round both (`Ne voit-il pas le chien?') and an object clitic
%% before them (`Le garçon le voit-il?').
ty_inv_on(L, R) :- ( R == invert(pronoun) ; R == front(all) ), ty_inversion(L, _, _), !.

%% The subject's part: nothing for a pronoun the verb took; else a noun
%% phrase. Reading under invert(pronoun) the part may be empty, and the
%% pronoun after the verb is then the subject.
ty_inv_subject(_, _, S, _) --> { ty_is_pron(S) }, !.
ty_inv_subject(R, _, S, _) --> { R == invert(pronoun), var(S), S = pron(_, _, _) }.
ty_inv_subject(_, L, S, F) --> ty_role(L, s, S, F), { \+ ty_is_pron(S) }.

ty_is_pron(S) :- nonvar(S), S = pron(_, _, _).

%% After the verb's words, the joined pronoun the rule asks for; a copula
%% whose subject is that pronoun takes the pronoun's features.
ty_ask_inv(L, C, q(R, _, _, F, _), VW) -->
    (   { ty_inv_on(L, R) }
    ->  { ty_ask_subject(C, S) },
        ty_inv_tail(R, L, S, VW),
        { (   C = copula(_, _, _, _), ty_is_pron(S)
          ->  ty_pron_np_features(L, S, F)
          ;   true
          ) }
    ;   []
    ).

ty_ask_subject(clause(_, _, _, S, _, _), S).
ty_ask_subject(copula(_, _, S, _), S).

ty_inv_tail(invert(pronoun), L, S, VW) --> ty_inv_token(L, S, VW).
ty_inv_tail(front(all), L, S, VW) -->
    (   { var(S) } -> ( ty_inv_token(L, S, VW) ; [] )
    ;   { ty_is_pron(S) } -> ty_inv_token(L, S, VW)
    ;   []
    ).

ty_inv_token(L, S, VW) --> [T], { ty_inv_word(L, S, VW, T) }.

%% The token: the join (ty_inv_join/6) and the subject pronoun's word, for
%% a pronoun subject its own, for a noun phrase the one of its number and
%% the kind the language's pronouns give its noun (`la maison' is `elle').
ty_inv_word(L, S, VW, T) :-
    ty_inversion(L, J, JV),
    (   atom(T)
    ->  atom_concat(J0, W, T), memberchk(J0, [J, JV]),
        ty_inv_pron(L, S, W),
        ty_inv_join(L, J, JV, VW, W, J1), J1 == J0
    ;   ty_inv_pron(L, S, W),
        ty_inv_join(L, J, JV, VW, W, J0),
        atom_concat(J0, W, T)
    ).

ty_inv_pron(L, S, W) :-
    (   var(S) -> S = pron(_, _, _) ; true ),
    (   S = pron(_, _, _)
    ->  ty_pron_words(L, s, S, [W])
    ;   ty_head_np(S, np(M, N, _, _)),
        ty_ref_kind(L, M, K),
        ty_pron_words(L, s, pron(3, N, K), [W])
    ).

ty_head_np(NP, NP) :- NP = np(_, _, _, _).
ty_head_np(rel(NP, _), H) :- ty_head_np(NP, H).
ty_head_np(of(_, NP), H) :- ty_head_np(NP, H).

%% VowelJoin where the verb's last word ends in a vowel and the pronoun
%% begins with one (`pense-t-il'), else Join (`voit-il', `pense-je').
ty_inv_join(L, J, JV, VW, W, J0) :-
    (   is_list(VW), last(VW, V), atom(V),
        ty_letters(L, vowel, Vs),
        sub_atom(V, _, 1, 0, E), memberchk(E, Vs),
        sub_atom(W, 0, 1, _, B), memberchk(B, Vs)
    ->  J0 = JV
    ;   J0 = J
    ).

ty_ask_words(L, clause(V, T, P, Subj, O, _), Moved, Ws) :-
    ty_subject_number(Subj, N),
    ty_verb_polarity(L, P, VP),
    (   \+ ty_clitic_pron(L, V, O),
        ty_ask_verb_form(L, V, T, N, VP, Moved, Ws)
    ;   ty_clitic_slot(L, O),
        ty_clitic_verb(L, V, T, N, VP, O, _, Ws, [])
    ).
ty_ask_words(L, copula(T, P, Subj, Pred), _, Ws) :-
    ty_subject_number(Subj, N),
    ty_ask_pred_kind(Pred, K),
    ty_copula_polarity(L, P, CP),
    ty_copula_lookup(L, K, _, T, N, CP, Ws).

%% The kind of a question's copula predicate. Two predicates joined (since
%% 1.218.0: `Is a calculator a device or a tool?'), reading, in their
%% chance alone ('$ty_cand'), as ty_copula_kind/3 reads a statement's: the
%% copula's words are read before the predicate is, so its kind is the
%% form's.
ty_ask_pred_kind(Pred, K) :- ty_predicate_kind(Pred, K).
ty_ask_pred_kind(Pred, _) :-
    var(Pred), nb_current('$ty_cand', on), ( ty_coord_clauses(Pred, _, _, _) ; Pred = rather([_, _]) ).

%% The key a verb agrees with: a noun phrase's number, a question word's
%% (sg), a relative clause's head's, a gap's head's, a pronoun's person and
%% number (ty_agreement/3). A gap and a question word are only where
%% something put them.
ty_subject_number(np(_, N, _, _), N).
ty_subject_number(Nm, sg) :- nonvar(Nm), Nm = name(_).
ty_subject_number(Qp, N) :- nonvar(Qp), Qp = qp(Q, _), ty_qp_number(Q, N).
ty_subject_number(W, sg) :- nonvar(W), W = wh(_).
ty_subject_number(G, sg) :- nonvar(G), G = ger(_, _, _).
ty_subject_number(G, sg) :- nonvar(G), G = inf(_, _, _).
ty_subject_number(G, N) :- nonvar(G), G = gap(H, _, _), ty_subject_number(H, N).
ty_subject_number(rel(np(_, N, _, _), _), N).
ty_subject_number(rel(Qp, _), N) :- nonvar(Qp), Qp = qp(Q, _), ty_qp_number(Q, N).
%% A noun of a quantity (ty_noun_list(L, quantity, Nouns), '$ty_qnoun'/2,
%% since 1.168.0) with a plural possessor is plural and singular (`Only a
%% handful of responses were received.'), the plural first (since 1.170.0)
%% so the writer writes it: after the singular, `was received'.
ty_subject_number(of(P, np(H, sg, indef, _)), pl) :-
    nonvar(P), P = np(_, pl, _, _), atom(H), '$ty_qnoun'(H, _).
ty_subject_number(of(_, np(_, N, _, _)), N).
ty_subject_number(np_pp(NP, _), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_number(pron(P, N0, _), N) :- ty_agreement(P, N0, N).
%% A coordination (since 1.59.0): and's is plural, of the least person of
%% its items (`you and I' are pl(1)), or's its last item's (`a cat or a
%% dog sleeps').
ty_subject_number(C, N) :- ty_coord_np(C, K, Xs), ty_coord_number(K, Xs, N).
ty_subject_number(S, N) :- S == same, ty_same_subject(S1), ty_subject_number(S1, N).
ty_subject_number(A, N) :- nonvar(A), ty_subject_wrapped(A, N).

%% A noun phrase in another's: all(NP), such(NP), emph(NP, Pronoun) its
%% noun phrase's number; group(A) (since 1.127.0) plural.
ty_subject_wrapped(all(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(such(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(only(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(even(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(more_than(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(less_than(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(not(NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(emph(NP, _), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(adjs(_, NP), N) :- nonvar(NP), ty_subject_number(NP, N).
ty_subject_wrapped(group(_), pl).
ty_subject_wrapped(part(Q, NP), N) :- nonvar(Q), nonvar(NP), ty_part_number(Q, NP, N).
ty_subject_number(of(_, P), N) :- nonvar(P), P = of(_, _), ty_subject_number(P, N).

%% A quantifier pronoun's number: plural `those', and since 1.179.0
%% `these'.
ty_qp_number(those, pl) :- !.
ty_qp_number(these, pl) :- !.
ty_qp_number(_, sg).

ty_coord_number(and, Xs, N) :-
    findall(P, ( member(X, Xs), ( X = pron(P0, _, _), integer(P0) -> P = P0 ; P = 3 ) ), Ps),
    min_list(Ps, P1),
    ty_agreement(P1, pl, N).
ty_coord_number(or, Xs, N) :- last(Xs, X), ty_subject_number(X, N).
ty_coord_number(rather, [X|_], N) :- ty_subject_number(X, N).
ty_coord_number(nor, Xs, N) :- last(Xs, X), ty_subject_number(X, N).

%% A verb the rule moved, in a language with question forms, is the
%% question form if positive (`does see') and its negative if negative
%% (`does not see', of which f takes `does'); a tense made of words is its
%% own form, whose first word moves (`Will the boy see the dog?').
ty_ask_verb_form(L, V, T, N, P, Moved, Ws) :-
    (   ty_ask_verb_strict(L, V, T, N, P, Moved, Ws)
    *-> true
    ;   nb_current('$ty_lenient', yes),
        (   nonvar(N), ty_other_number(N, N1),
            ty_ask_verb_strict(L, V, T, N1, P, Moved, Ws),
            ty_fault(agreement(verb, Ws))
        ;   Moved == yes, once(ty_question_form(L, _, _, _, _)),
            P = pos, ty_verb_form(L, V, T, N, pos, Ws),
            ty_fault(question_form(Ws))
        )
    ).

ty_ask_verb_strict(L, V, T, N, P, Moved, Ws) :-
    (   Moved == yes, once(ty_question_form(L, _, _, _, _))
    ->  (   P = pos, ty_question_verb(L, V, T, N, Ws)
        ;   P = neg, ty_verb_form(L, V, T, N, neg, Ws), \+ ty_tense_made(L, T)
        ;   ty_verb_form(L, V, T, N, P, Ws), ty_tense_made(L, T)
        )
    ;   ty_verb_form(L, V, T, N, P, Ws)
    ).

ty_question_verb(L, V, T, N, Words) :-
    ty_person_form(L, T, N, ty_question_verb_n(L, V, T), Words).

ty_question_verb_n(L, V, T, N, Words) :-
    ty_question_form(L, T0, N0, Aux, form(T1, N1)),
    append(Aux, Pos, Words),
    ty_verb_row(L, V, T1, N1, pos, Pos),
    ty_tense_fit(T0, T),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N).

%% A question word's words, and the features its marks ask for.
ty_wh_words(L, M) --> ty_wh_words(L, M, clitic).

%% Form clitic: the question word as it opens the clause (French `que');
%% tonic: after an adposition and in place, the language's ty_wh_tonic/3
%% form where it has one (`quoi').
ty_wh_words(L, M, Form) --> ty_words(1, 3, Ws, ty_wh_form(L, M, Form, Ws)).

%% In a language with cases a question word of ty_wh_case/4 rows takes the
%% phrase's case (German `wer', `wen', `wem').
ty_wh_form(L, M, Form, Ws) :-
    (   '$ty_cased'(L)
    ->  ty_case_now(L, C),
        (   ty_wh_case(L, M, C1, Ws), ty_case_fits(C1, C)
        ;   ty_wh_plain(L, M, Form, Ws), \+ ty_wh_case(L, M, _, _)
        )
    ;   ty_wh_plain(L, M, Form, Ws)
    ).

ty_wh_plain(L, M, clitic, Ws) :- ty_wh_word(L, M, Ws).
ty_wh_plain(L, M, tonic, Ws) :-
    (   ty_wh_tonic(L, M, Ws)
    ;   ty_wh_word(L, M, Ws), \+ ty_wh_tonic(L, M, _)
    ).

%% The part a question opens with (`$ty_lead'): a question word in the
%% role that opens it takes the clitic form, elsewhere the tonic.
ty_lead(Order) :- ( Order = [P|_] -> b_setval('$ty_lead', P) ; b_setval('$ty_lead', none) ).

ty_wh_role_form(Role, Form) :-
    (   nb_current('$ty_lead', P), P == Role -> Form = clitic ; Form = tonic ).


ty_wh_features(who, [def, sg, person]).
ty_wh_features(what, [indef, sg, inanimate]).

%% ---- statements ---------------------------------------------------------------------

%% A COMMAND FIRST (since 1.167.0): where a read's first word is a verb's
%% and the second an article's ('$ty_cmdart'/2, the template's def and
%% indef articles in a language with commands, made at load), its
%% statement's goal is ty_sentence_cf//2 (ty_mood_read/6, once a read): the
%% command, and only where it reads nothing every other reading. A first
%% word that is a noun's too was read as a subject first, with a relative
%% clause of no marker after it, at every statement's and phrase's turn:
%% `Graft the cherry tree branch onto the plum tree.' took 5.2 million
%% inferences (`Attach ...' 0.3 million), past the measure's limit, 2.0
%% now. The writer's check reads with ty_sentence//2 as before; asked at
%% each ty_sentence//2 call, the test cost each language's bench 26 112
%% inferences, and as a call of its own after ty_mood/5 4 896.
ty_mood_read(statement, L, IR, 0, [W1, W2|_], ty_sentence_cf(L, IR)) :-
    atom(W2), '$ty_cmdart'(W2, L), atom(W1), ty_word_class(L, verb, W1), !.
%% So is one whose first word begins a denied command's row and whose second
%% is a verb's (since 1.218.0: Italian `Non aprire la porta.', which reads
%% as an infinitive alone too); the words are the load's ('$ty_cmdneg'/2).
%% Not in a language with a table of the verbs of commands (English's
%% '$ty_cmd_made'): `Don't look back while you walk.' was a command of
%% look_back with a relative clause, not the command under `while'.
ty_mood_read(statement, L, IR, 0, [W1, W2|_], ty_sentence_cf(L, IR)) :-
    atom(W1), '$ty_cmdneg'(W1, L), \+ '$ty_cmd_made'(L), atom(W2), ty_word_class(L, verb, W2), !.
ty_mood_read(statement, L, IR, 0, _, ty_sentence(L, IR)).
ty_mood_read(question, L, IR, C, _, ty_ask(L, IR, C)).

ty_sentence_cf(L, C, S0, S) :- ( ty_command(L, C, S0, S) *-> true ; ty_sentence(L, C, S0, S) ).

%% A statement has no question word. A clause read as a statement is in no
%% imperative (since 1.218.0): a command is ty_command//2's, and a
%% language's command row (Persian `ببین') read with a dropped subject
%% made `ببین.' a command and a statement too, the same IR twice. Asked of
%% each row the verb tables give, the test cost an English reading 716
%% inferences (`There was footprint evidence ...', past the measure's
%% limit); here it is asked once a statement.
ty_sentence(L, IR) --> ty_clause(L, IR), { ty_wh_count(IR, yes_no), \+ arg(2, IR, imperative) }.
ty_sentence(L, IR) --> ty_copula_clause(L, IR), { ty_wh_count(IR, yes_no) }.
ty_sentence(L, IR) --> ty_exist_clause(L, IR).
ty_sentence(L, IR) --> ty_answer(L, IR).

%% CLAUSES JOINED (since 1.59.0): and([C1, C2]), or([C1, C2]) and
%% but([C1, C2]), two statements with the language's word between them
%% (ty_and/2, ty_conjunction/3: `The spirit is willing but the flesh is
%% weak.'), a comma before the word where ty_clause_comma/2 says (German
%% `, aber'), and read with or without one in any language.
ty_sentence(L, IR) -->
    ty_coord_here,
    { ty_coord_clauses(IR, K, C1, C2) },
    ty_coord_ahead(L, K),
    ty_statement(L, C1),
    ty_clause_comma_mark(L, K),
    ty_conjunction_words(L, K),
    { ty_ir_subject(C1, S1), b_setval('$ty_same', s(S1)) },
    ty_statement(L, C2),
    { b_setval('$ty_same', none) }.

%% SUBORDINATE CLAUSES (since 1.65.0): sub(Kind, Main, Clause), a statement
%% and a clause its kind's words begin (ty_subordinator/3: `if', `si',
%% `wenn'). Written after the main clause, with a comma before it where
%% ty_subordinate_comma/1 says (German); read before it too where
%% ty_subordinate_first/1 says, a comma after it (`If it sleeps, the dog is
%% small.'). The clause is read as a relative clause is (ty_sub//1), so
%% German's verb stands last (`, wenn der Hund schläft'). Since 1.146.0 the
%% main clause may be a command (`Close the door if it rains.', `Treat the
%% water so it can be drunk.'), tried after the statement; after the
%% subordinate clause only past a comma (`If you are cold, turn up the
%% heat.'), or `As he called the role he put a check mark' is a command to
%% mark.
%% Since 1.195.0 the main clause may be a clause with no subject
%% (ty_unsaid_clause//2: `Tripped when he stepped backward.' sub(when,
%% clause(trip, past, pos, pron(3, sg, zero), none), ...)), tried after the
%% command, of no verb `let' (`Let's stock coffee as long as prices are
%% low.' is a command's) and of no verb of no object that takes a question
%% (`Wondered if she could ever be untidy ...' reads the question as the
%% verb's object, after this rule).
%% Since 1.206.0 the main clause may be verbs of one subject joined
%% (and([C1, C2]), C2's subject `same', as ty_sentence//2 reads them: `He
%% huffed and puffed as he made his way up the mountain.'), tried after the
%% statement.
ty_sentence(L, sub(K, Main, C)) -->
    ty_subord_here,
    { ty_subord_kind(K) },
    ty_subord_ahead(L, K),
    (   { ty_subw_set(L, K, W0) },
        ty_statement(L, Main),
        { b_setval('$ty_subw', W0) },
        ty_subord_comma_mark(L),
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C)
    ;   ty_coord_here,
        { ty_coord_clauses(Main, K2, C1, C2),
          ( var(C2) -> true ; C2 = clause(_, _, _, same, _, _) ) },
        ty_coord_ahead(L, K2),
        { ty_subw_set(L, K, W0) },
        ty_statement(L, C1),
        ty_clause_comma_mark(L, K2),
        ty_conjunction_words(L, K2),
        { ty_ir_subject(C1, S1), b_setval('$ty_same', s(S1)) },
        ty_statement(L, C2),
        { b_setval('$ty_same', none), b_setval('$ty_subw', W0),
          C2 = clause(_, _, _, same, _, _) },
        ty_subord_comma_mark(L),
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C)
    ;   { ty_subordinate_first(L) },
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C),
        ( [','] ; [] ),
        ty_statement(L, Main)
    ;   ty_command(L, Main),
        ty_subord_comma_mark(L),
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C)
    ;   { ty_subordinate_first(L) },
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C),
        [','],
        ty_command(L, Main)
    ;   { '$ty_unsaid'(L), ty_subw_set(L, K, W0) },
        ty_unsaid_clause(L, Main),
        { b_setval('$ty_subw', W0),
          Main = clause(V, _, _, _, O, _), V \== let,
          \+ ( O == none, ty_verb_of(L, question, V) ) },
        ty_subord_comma_mark(L),
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C)
    ;   { Main == none -> true ; var(Main), nb_current('$ty_suba', on), Main = none },
        ty_subordinator_words(L, K),
        ty_subord_statement(L, C)
    ).
%% A SUBORDINATE CLAUSE ALONE (since 1.161.0): sub(Kind, none, Clause),
%% the kind's words and a statement (`Now that my children are
%% self-supporting.', `Because he came.'), read in its chance alone
%% ('$ty_suba', ty_suba_chance/2) and written always.

%% A PHRASE BEFORE THE SUBJECT (since 1.155.0): dep(P, Main), an adjective
%% phrase (`Mindful of these criticisms, I shall attempt to justify my
%% action.' dep(adj([ap(mindful, pp(of, ...))]), Main)) or a participle's
%% phrase (`Stiffening his shoulders, he prepared to advance.' dep(ger(stiffen,
%% of(pron(3, sg, m), np(shoulder, pl, def, [])), []), Main)), a comma after it
%% and a statement, the phrase said of the statement's subject (logic.pl);
%% read after the statement too, a comma before it (`He was a good man,
%% decent and sincere.', `Messengers were moving unobtrusively over the
%% jet-black mountain ranges, bearing confidential tidings from sheikhdom
%% to sheikhdom.'), and written first; after a copula, an adjective phrase
%% only after a noun phrase (`The dog is small, black but old.' is none:
%% a copula's adjectives are the predicate's list, and `but' joins two;
%% `She had been ill for months, unbeknownst to the family.' read `ill'
%% an adverb before `for months'). Read in its chance alone ('$ty_dep',
%% ty_dep_chance/2), and by the writer's read-back where the IR is one
%% (ty_reads_as/6): `Ironically, he lost money.' is an adverb's front
%% adjunct, read before. `Geologically speaking' is no
%% adjective phrase of `speaking'.
ty_sentence(L, dep(P, Main)) -->
    ty_here(S0),
    { ( var(S0) -> true ; nb_current('$ty_dep', on) ), ty_comma_mark(L, M) },
    (   ty_dep_phrase(L, P),
        [M],
        ty_statement(L, Main)
    ;   ty_here(S0),
        { nonvar(S0) -> true ; ty_unsaid_ir(Main) },
        ty_dep_main(L, Main),
        [M],
        ty_dep_phrase(L, P),
        { \+ ( P = adj(_), Main = copula(_, _, _, Pr), \+ ty_dep_np_pred(Pr) ),
          ( ty_unsaid_ir(Main) -> P = abs(_) ; true ) }
    ).
%% TWO STATEMENTS JOINED BY A COMMA ALONE (since 1.155.0), in the same
%% chance: and([C1, C2]), as two joined by `and' (`He's not a friend, he's
%% an infliction.', `First she was suspicious, then she became
%% confiding.'), which the writer writes with `and'. Each says its own
%% subject (`We've just finished painting the walls, so don't touch them.'
%% is no statement that we do not touch them), and the first begins with
%% no `however', a clause of its own (`However he did it, it was very
%% clever.'). The second begins a sentence of its own (since 1.156.0): its
%% words are the parse's ('$ty_words') while it is read, so an adjunct
%% may stand before its subject (`then she became confiding').
ty_sentence(L, and([C1, C2])) -->
    ty_here(S0),
    { nonvar(S0), nb_current('$ty_dep', on), S0 = [W0|_], W0 \== however, ty_comma_mark(L, M) },
    ty_comma_part(L, C1),
    [M],
    ty_here(S1),
    { ( nb_current('$ty_words', W1) -> true ; W1 = [] ), b_setval('$ty_words', S1) },
    ty_comma_part(L, C2),
    { b_setval('$ty_words', W1) }.


%% A NOUN PHRASE ALONE (since 1.81.0): phrase(NP), a sentence that says no
%% clause (`A heavy coat.', `The portals of the cathedral.': some 2 100 of
%% lexicon/prose.txt's 8 000), NP whatever ty_np_phrase//3 reads, in the
%% case a subject has (German) and with no role's marks. Tried last, so a
%% sentence that reads as a clause reads so; a phrase of `which' is a
%% question's. A relative clause in it has its marker ('$ty_phrase', asked
%% by ty_rel//4): with none, a clause read as a phrase, `The boy drinks
%% water.' the boy that drinks (a plural noun) water (a verb), and `This
%% time he succeeded.' the time that he succeeded.
%% A phrase whose head has no article and an adposition phrase after it
%% is a command where the words read as one (since 1.83.0): `Knock on the
%% door.', `Play water from a hose.': the 8 such sentences of
%% lexicon/prose.txt that read as both stay 1.82.0's commands (`Murder in
%% the second degree.', a phrase, among them); `People in high places.',
%% with a plural head, is a phrase.
ty_sentence(L, phrase(NP)) -->
    ty_here(S0),
    { ty_role_case(L, s), b_setval('$ty_phrase', yes) },
    ty_np_phrase(L, NP, _),
    ty_here(S),
    { b_setval('$ty_phrase', no), \+ ty_is_asked(NP),
      \+ ty_phrase_command(L, NP, S0, S) }.

%% AN ADPOSITION PHRASE ALONE (since 1.104.0): phrase(pp(Prep, NP)), a
%% sentence that says no clause (`In direct sunlight.', `At the height of
%% her career.': some 50 of lexicon/prose.txt's 8 000), read after the
%% noun phrase alone, and only where the first word may begin an
%% adposition phrase (an adposition's first word or a contraction).
ty_sentence(L, phrase(pp(Prep, NP))) -->
    ty_here(S0),
    { ty_pp_first(L, S0), b_setval('$ty_phrase', yes), ty_of_first(L, Prep, S0) },
    ty_pp(L, Prep, NP),
    { b_setval('$ty_phrase', no), \+ ty_is_asked(NP) }.

%% AN INFINITIVE ALONE (since 1.132.0): phrase(inf(V, O, Js)), a sentence
%% that says only an infinitive's clause (`To face a problem squarely.',
%% WordNet's examples of a verb), read after the adposition phrase alone,
%% and only where the first words are the infinitive's mark.
ty_sentence(L, phrase(inf(V, O, Js))) -->
    ty_here(S0),
    { nonvar(S0) -> ty_infinitive_mark(L, Ws), append(Ws, _, S0) ; true },
    ty_infinitive(L, V, O, Js),
    { ty_inf_not_noun(L, V, O, Js) }.
%% A GERUND ALONE (since 1.137.0): phrase(ger(V, O, Js)), read after the
%% infinitive alone (`Doing a brisk business.', `Editing a prolix
%% manuscript.').
%% Reading (since 1.170.0), its last adjunct's object is no relative clause
%% of no marker whose subject is a personal pronoun (ty_ger_zrel/3): `Even
%% firing at close range he missed.' is the participle's phrase before the
%% subject (ty_gcomma_chance/5), not the close range that he missed.
ty_sentence(L, phrase(ger(V, O, Js))) -->
    { '$ty_ger_made'(L) },
    ty_ger_ahead(L),
    ty_here(S0),
    ty_gerund(L, V, O, Js),
    { var(S0) -> true ; \+ ty_ger_zrel(L, Js, S0) }.

%% A COMMAND (since 1.82.0): a clause in the imperative, a tense whose verb
%% forms the language's ty_tense_form/5 rows give (English: the present's
%% plural form, `Construct a proof.', `do not' before it), its subject
%% `you', pron(2, _, _), said by no words. '$ty_command' names the command's
%% own clause while it is read or written: its subject is the one no words
%% say (ty_command_subject/1), and no other clause is in the imperative
%% (ty_verb_plain/6, ty_command_inner_ok/1). Tried after the phrase alone:
%% `Dry sobs.' is a phrase, not the command to dry sobs. A command with no
%% object takes no verb whose word is an adjective's too: those are
%% adjectives with an adposition phrase (`Close to noon.', `Alert to the
%% problems.', `Secure from harm.': 7 of the 9 false commands with no
%% object of lexicon/prose.txt, and none of the 13 true ones).
ty_sentence(L, C, S0, S) :- ty_command_may(L, S0), ty_command(L, C, S0, S).
%% A COMMAND OF THE COPULA (since 1.189.0): copula(imperative, P,
%% pron(2, _, _), Predicate), its subject `you' said by no words as a
%% command's is, the copula the template's imperative rows (English `be',
%% `do not be', `don't be'): `Be quiet.', `Don't be late for church.'.
%% Reading, only where the words begin with a word of those rows
%% ('$ty_cbe'/2, made at load), writing only a copula in the imperative:
%% the clause is asked at every reading's every chance, and its first
%% form, which asked the rows, cost a line of the second set its 4 000 000
%% inferences.
ty_sentence(L, copula(T, P, Sb, Pr), S0, S) :-
    nonvar(S0), S0 = [W|_], '$ty_cbe'(W, L), T = imperative,
    ty_copula_command(L, copula(T, P, Sb, Pr), S0, S).
ty_sentence(L, copula(T, P, Sb, Pr), S0, S) :-
    T == imperative, var(S0),
    ty_copula_command(L, copula(T, P, Sb, Pr), S0, S).

%% AN EXCLAMATION (since 1.164.0): excl(C), the template's
%% ty_exclamation(L, Words) first, then a copula's adjectives and the
%% copula's subject and words as an echo says them (`How dull and dreary
%% the world is.' excl(copula(present, pos, np(world, sg, def, []),
%% adj([dull, dreary])))), or an adverb and the statement it is the first
%% adjunct of (`How cunningly the dress fitted her figure.'
%% excl(clause(fit, past, pos, np(dress, sg, def, []), ..., [adv(cunningly)]))).
%% Positive only, and only where the first words are the row's.
ty_sentence(L, excl(C)) -->
    ty_here(S0),
    { ty_exclamation(L, Ws), ( var(S0) -> true ; append(Ws, _, S0) ) },
    ty_tokens(Ws),
    ty_excl_body(L, C).
%% TWO COMMANDS JOINED (since 1.156.0): and([C1, C2]), or([C1, C2]) and
%% but([C1, C2]), each a command and the subject of both `you' (`Upend
%% the box and empty the contents.'), read in their chance alone
%% ('$ty_cand', ty_read_one/7's twenty-fifth), written always.
ty_sentence(L, IR) -->
    ty_here(S0),
    { ( var(S0) -> b_setval('$ty_cand_w', on) ; nb_current('$ty_cand', on) ),
      ty_coord_clauses(IR, K, C1, C2) },
    ty_coord_ahead(L, K),
    ty_command(L, C1),
    { C1 = clause(_, _, _, S, _, _), C2 = clause(_, imperative, _, S, _, _) },
    ty_clause_comma_mark(L, K),
    ty_conjunction_words(L, K),
    ty_command(L, C2).

%% A CLAUSE WITH NO SUBJECT (since 1.86.0): a statement of the third
%% person whose subject no words say, where the template has
%% ty_subject_unsaid(L, 3) -- WordNet's examples of a verb (`Took the joke
%% well.', `Ate a light supper.'). Its subject is pron(3, sg, zero),
%% someone the text does not name; '$ty_command' holds z(Clause) while it
%% is read or written, so ty_command_subject/1 finds its subject as it
%% finds a command's. Tried after the command: `Take the joke well.' is a
%% command. One with no object takes no past verb whose word is an
%% adjective's too, unless the verb may take no object (ty_verb_of/3):
%% those are participles, a passive (`Interested in sports.', `Depressed by
%% the loss of his job.'), which an active clause of someone says wrong.
ty_sentence(L, C) --> { '$ty_unsaid'(L) }, ty_unsaid_clause(L, C).

%% A passive (since 1.98.0, ty_passive//2), after every other reading.
ty_sentence(L, C) --> ty_passive(L, C).
%% A progressive (since 1.102.0, ty_progressive//2), after the passive.
ty_sentence(L, C) --> ty_progressive(L, C).
%% A passive with no subject (since 1.99.0: `Was transferred up to
%% headquarters.'), its patient someone the text does not name, as a
%% clause's with no subject: after the passive with one, and not where the
%% words are one.
ty_sentence(L, C) -->
    ty_here(S0),
    { C = clause(_, pass(_), _, pron(3, sg, zero), _, _),
      '$ty_unsaid'(L), '$ty_pass_made'(L),
      ( nonvar(S0) -> Rd = read ; Rd = write ),
      b_setval('$ty_command', z(C)) },
    ty_passive(L, C),
    ty_here(S),
    { b_setval('$ty_command', none),
      \+ ty_said_passive(Rd, L, S0, S) }.
%% A COPULA WITH NO SUBJECT (since 1.132.0: `Was quick to make friends.',
%% `Was red-faced with anger.'), its subject someone the text does not
%% name, as a clause's with no subject: after the passive with none.
ty_sentence(L, C) -->
    { '$ty_unsaid'(L), C = copula(T, _, pron(3, sg, zero), _),
      b_setval('$ty_command', z(C)) },
    ty_copula_clause(L, C),
    { b_setval('$ty_command', none), T \== imperative }.
%% AN ADJECTIVE PHRASE ALONE (since 1.113.0): phrase(adj(As)), a sentence
%% that says no clause and no noun (`Potentially useful.', `Short in
%% stature.', `Unaware of the newborn hope.'), the adjectives a copula's
%% predicate has, read after every other reading, and only where the first
%% word is an adjective's or an adverb's: before the clause with no subject
%% it took 11 of that clause's readings (`Fell into a profound sleep.', `fell'
%% an adjective too).
ty_sentence(L, phrase(adj(As))) -->
    ty_here(S0),
    { ty_adj_first(L, S0), b_setval('$ty_phrase', yes) },
    ty_predicate_in(L, adj(As), _),
    { b_setval('$ty_phrase', no) }.

%% A NOUN PHRASE OF MEASURE ALONE (since 1.197.0): phrase(meas(M, NP)), in
%% the reader and the writer phrase(time(meas(M, NP))) (ty_ir_map/3), read
%% in the time's chance alone ('$ty_meas' on): `Five feet tall.'
%% phrase(meas(tall, np(foot, pl, five, []))), `A mile away.'.
ty_sentence(L, phrase(time(meas(M, NP)))) -->
    { nb_current('$ty_meas', on) },
    ty_meas_item(L, M, NP).

%% A PHRASE ALONE DENIED (since 1.150.0): phrase(not(X)), the template's
%% ty_phrase_negation(L, Words) before a phrase alone that is a noun phrase
%% or an adjective phrase (`Not a blessed dime.', `Not a policeman in
%% sight.', `Not the most salubrious campsite.', `Not quite finished.'),
%% read after every other reading.
ty_sentence(L, phrase(not(X))) -->
    ty_here(S0),
    { ty_phrase_negation(L, Ws), ( nonvar(S0) -> append(Ws, S1, S0), S1 = [W1|_], \+ memberchk(W1, Ws) ; true ) },
    ty_tokens(Ws),
    ty_sentence(L, phrase(X)),
    { nonvar(X), ( X = adj(_) -> true ; ty_phrase_denied_np(X) ) }.

ty_phrase_denied_np(np(_, _, _, _)).
ty_phrase_denied_np(np_pp(_, _)).

%% The copula's command, read and written (since 1.189.0): its subject `you'
%% said by no words, as a command's clause's is.
ty_copula_command(L, C) -->
    { '$ty_commands'(L), C = copula(imperative, _, Sb, _), Sb = pron(2, _, _),
      b_setval('$ty_command', c(C)) },
    ty_copula_clause(L, C),
    { b_setval('$ty_command', none) }.

ty_excl_body(L, C) -->
    { C = copula(T, pos, S, adj(As)) },
    ty_predicate_in(L, adj(As), _),
    ty_echo(copula, L, pos, copula(T, pos, S, adj(As))).
ty_excl_body(L, C) -->
    { C = clause(V, T, P, S, O, [adv(M)|Js]), C0 = clause(V, T, P, S, O, Js) },
    ty_adv_one(L, M),
    ty_statement(L, C0),
    { P == pos }.

%% While the statement before a subordinate clause is read, its
%% subordinator's first word ('$ty_subw', since 1.160.0), where an
%% infinitive may end (ty_infinitive_end/3).
ty_subw_set(L, K, W0) :-
    ( nb_current('$ty_subw', W0) -> true ; W0 = none ),
    ( once(ty_subordinator(L, K, [W|_])) -> b_setval('$ty_subw', W) ; true ).

%% The main clause after which a phrase stands: a statement, or (since
%% 1.160.0) a clause with no subject before an absolute phrase alone,
%% written first (`Replied offhand, his mind a million miles away.'; `Sat
%% completely still, sick with envy.' is none).
ty_dep_main(L, C) --> ty_statement(L, C).
ty_dep_main(L, C) --> { '$ty_unsaid'(L) }, ty_unsaid_clause(L, C).

ty_unsaid_ir(C) :- nonvar(C), C = clause(_, _, _, S, _, _), S == pron(3, sg, zero).

%% A clause with no subject, of a language whose ty_subject_unsaid/2 row
%% says so ('$ty_unsaid'/1, asked by each caller: asked here, the call cost
%% every other language's round trips an inference each).
ty_unsaid_clause(L, C) -->
    ty_here(S0),
    { ( nonvar(S0) -> Rd = read ; Rd = write ),
      C = clause(_, T, _, pron(3, sg, zero), _, _),
      b_setval('$ty_command', z(C)) },
    ty_clause(L, C),
    ty_here(S),
    { b_setval('$ty_command', none), T \== imperative,
      \+ ty_unsaid_participle(L, C),
      \+ ty_said_subject(Rd, L, S0, S),
      \+ ty_said_phrase(Rd, L, T, S0, S) }.

%% Reading, no clause in the present with no subject where its first word
%% is the plural of the noun that heads a noun phrase alone of the same
%% words (since 1.196.0): `Acts contrary to our code of ethics.' is acts
%% that are contrary, `Stars shining faintly through the overcast.' stars
%% that shine; `Thanks heaps.' keeps its clause (the phrase's head is
%% heap), and so does `Likes a drink before dinner.' (no phrase). Asked only
%% where the second word is an adjective's, an adverb's or an -ing word
%% (the phrase's read cost `Holds a firm position as the country's leading
%% poet.' 1.4 million inferences, past the measure's limit).
ty_said_phrase(read, L, T, S0, S) :-
    T == present, S0 = [W, X|_], atom(W), atom(X),
    ( ty_word_class(L, adjective, X) -> true ; ty_word_class(L, adverb, X) -> true ; atom_concat(_, ing, X) ),
    ty_noun(L, N, _, _, _, W),
    b_setval('$ty_apnp', on), b_setval('$ty_massp', on),
    ty_sentence(L, phrase(NP), S0, S),
    ty_phrase_head(NP, N), !.

ty_phrase_head(NP, N) :- nonvar(NP), ty_phrase_head_(NP, N).
ty_phrase_head_(np(N0, pl, _, _), N) :- N0 == N.
ty_phrase_head_(np_pp(X, _), N) :- ty_phrase_head(X, N).
ty_phrase_head_(rel(X, _), N) :- ty_phrase_head(X, N).

%% Each statement joined by a comma alone, or (since 1.157.0) an adverb
%% before a copula clause, as the front adverb's chance reads one (`First
%% she was suspicious, then she became confiding.').
ty_comma_part(L, C) --> ty_statement(L, C).
ty_comma_part(L, copula(T, pos, S, P)) -->
    [W], { atom(W), ty_word_class(L, adverb, W) },
    ty_copula_clause(L, copula(T, pos, S, P0)),
    { nonvar(P0), P0 = adj([A]), atom(A), memberchk(T, [present, past]),
      ty_cfront_pred(L, W, A, P) }.

%% The phrase before a statement's subject (since 1.155.0, dep(P, Main)):
%% an adjective phrase or a participle's.
ty_dep_np_pred(Pr) :- nonvar(Pr), ( Pr = np(_, _, _, _) ; Pr = of(_, _) ; Pr = np_pp(_, _) ; Pr = rel(_, _) ), !.
ty_dep_phrase(L, adj(As)) -->
    ty_here(S0),
    { ty_adj_first(L, S0), b_setval('$ty_phrase', yes) },
    ty_predicate_in(L, adj(As), _),
    { b_setval('$ty_phrase', no), \+ memberchk(adv(_, speaking), As) }.
ty_dep_phrase(L, ger(V, O, Js)) -->
    { '$ty_ger_made'(L) },
    ty_ger_ahead(L),
    ty_gerund(L, V, O, Js).
%% AN ABSOLUTE PHRASE (since 1.160.0): abs(copula(present, pos, NP,
%% Pred)), a noun phrase and a copula's predicate with no copula's words,
%% the copula's parts in the template's order less the copula (`Replied
%% offhand, his mind a million miles away.'), a noun phrase's subject, no
%% pronoun's and no bare singular noun's (`Despite of some mishaps,
%% everything went swimmingly.' reads no noun `despite').
ty_dep_phrase(L, abs(C)) -->
    { C = copula(present, pos, S, _),
      ty_order_at(L, copula, O0), once(select(c, O0, Order)) },
    ty_copula_parts(Order, L, C, _, _),
    { nonvar(S), S \= pron(_, _, _), S \= np(_, sg, mass, _) }.

%% Since 1.163.0 an equative's first word or a comparative's may begin it too
%% (`As unperceptive as a boulder.', `Taller than his brother.'), and since
%% 1.197.0 an equative's grade (`Every bit as stylish as his brother.').
ty_adj_first(L, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], atom(W),
        ( ty_word_class(L, adjective, W) ; ty_word_class(L, adverb, W) ; ty_equative(L, [W|_], _) ; ty_cmp_maybe(L, W) ; '$ty_eqgrade'(W, L, _, _) ), !
    ).

ty_said_passive(read, L, S0, S) :-
    ty_passive(L, C2, S0, S),
    arg(4, C2, Sub), Sub \== pron(3, sg, zero), !.

%% Reading (the words given before the rule began, not made by it), no
%% clause with no subject where the words are a clause with one: `Dogs
%% sleep.' is no clause of someone who dogs sleep.
ty_said_subject(read, L, S0, S) :-
    ty_clause(L, C2, S0, S),
    arg(4, C2, Sub), Sub \== pron(3, sg, zero), !.

%% Reading, a first word that may begin an adposition phrase: an
%% adposition's first word or a contraction (an adposition phrase alone).
ty_pp_first(L, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], atom(W), ( ty_adposition(L, _, [W|_]) ; ty_contraction(L, _, W) ) -> true
    ).

ty_unsaid_participle(L, clause(V, past, _, _, O, _)) :-
    O == none,
    ty_verb_row(L, V, past, sg, pos, [W]),
    ty_word_class(L, adjective, W),
    \+ ty_verb_of(L, no_object, V).

%% A verb of a kind: of the list ty_verb_list(L, Kind, Base) names, read
%% from lexicon/Base.txt the first time it is asked (English no_object is
%% WordNet's vi.txt: `Fell into a profound sleep.' and `Held hard to the
%% railing.' are clauses, fall and hold verbs that may take no object,
%% where `Interested in sports.' is a participle).
ty_verb_of(L, Kind, V) :-
    ty_verb_list(L, Kind, Base),
    (   is_list(Base) -> memberchk(V, Base)
    ;   ty_lex_base_read(Base), '$ty_lexw'(Base, V)
    ), !.

%% An adjective of a kind (since 1.96.0), as a verb's.
ty_adjective_of(L, Kind, A) :-
    ty_adjective_list(L, Kind, Base),
    (   is_list(Base) -> memberchk(A, Base)
    ;   ty_lex_base_read(Base), '$ty_lexw'(Base, A)
    ), !.

%% A noun of a kind (since 1.96.0), as a verb's.
ty_noun_of(L, Kind, N) :-
    ty_noun_list(L, Kind, Base),
    (   is_list(Base) -> memberchk(N, Base)
    ;   ty_lex_base_read(Base), '$ty_lexw'(Base, N)
    ), !.

ty_lex_base_read(Base) :-
    (   '$ty_lexw_read'(Base) -> true
    ;   ty_local(ty_lex_base_add(Base))
    ).

ty_lex_base_add(Base) :-
    assertz('$ty_lexw_read'(Base)),
    (   is_list(Base) -> forall(member(W, Base), assertz('$ty_lexw'(Base, W)))
    ;   ty_lexicon_file(Base, File)
    ->  read_file_to_codes(File, Codes), atom_codes(Text, Codes),
        atomic_list_concat(Lines, '\n', Text),
        forall(( member(W, Lines), W \== '' ), assertz('$ty_lexw'(Base, W)))
    ;   true
    ).

%% The words a phrase read (ty_sentence//2 above), and the command they
%% read as.
ty_here(S, S, S).

ty_phrase_command(L, np_pp(H, _), S0, S) :-
    nonvar(S0), nonvar(H), H = np(_, sg, mass, _),
    '$ty_commands'(L),
    ty_command(L, _, S0, S).
%% In the second pass, a phrase with no article that begins with a noun
%% before a noun is a command where the words read as one (since 1.87.0:
%% `Grind designs into the glass bowl.').
ty_phrase_command(L, NP, S0, S) :-
    nonvar(S0), nb_current('$ty_nn', on), ty_bare_nmod_head(NP),
    '$ty_commands'(L),
    ty_command(L, _, S0, S).

ty_command(L, C) -->
    { '$ty_commands'(L),
      C = clause(V, imperative, P, Sb, O, Js),
      Sb = pron(2, _, _) },
    (   { nonvar(V) }
    ->  { b_setval('$ty_command', c(C)) },
        ty_clause(L, C)
    ;   ty_command_lead(L, F),
        { C1 = clause(V, imperative, P, Sb, O, Js1), b_setval('$ty_command', c(C1)) },
        ty_clause(L, C1),
        ty_command_tail(L, B),
        { append([Js1, F, B], Js) }
    ),
    { b_setval('$ty_command', none),
      ty_command_inner_ok(C),
      \+ ty_command_adjective(L, C) },
    ty_here(S),
    { var(S) -> true ; \+ ty_verb_of(L, past_first, V) }.

%% AN ADVERB BEFORE A COMMAND, OR AFTER IT AND A COMMA (since 1.146.0:
%% `Please read the passage aloud.', `Refill my glass, please.', `Then
%% read the book.'), read as the command's last adjunct and written at its
%% end with the others (`Read the passage aloud please.'). Before it, an
%% adverb's word that is no verb's of the language's commands (so `Still'
%% in `Still the waters.' is no adverb here), no adjective's and no noun's
%% (`Good taste.' is no command `taste'), and a comma after it or none.
ty_command_lead(L, F) -->
    (   [W], { atom(W), ty_adverb(L, M, W), \+ '$ty_cmdv'(W, L), \+ ty_word_class(L, adjective, W), \+ ty_word_class(L, noun, W) },
        ( [','] ; [] ), { F = [adv(M)] }
    ;   { F = [] }
    ).

ty_command_tail(L, B) -->
    (   [',', W], { atom(W), ty_adverb(L, M, W) }, { B = [adv(M)] }
    ;   { B = [] }
    ).

%% A COMMAND'S FIRST WORD (since 1.218.0): in a language whose verb stands
%% before its object, and that has no table of the verbs of commands
%% (English's '$ty_cmdv', '$ty_cmd_made'), a command read begins with a
%% verb's word, a denied command's first word ('$ty_cmdneg') or an
%% adverb's, or a negation's first word. Asked where a statement's turn
%% tries a command (ty_sentence//2), not in ty_command//2 itself. Tried at every sentence, Spanish's command row cost a
%% statement's reading 17 % more inferences (`Los médicos no comieron las
%% manzanas verdes.', 19 170 to 22 405).
ty_command_may(L, S0) :-
    (   var(S0) -> true
    ;   '$ty_cmd_made'(L) -> true
    ;   \+ ty_order(L, clause, [_, v, o]) -> true
    ;   S0 = [W|_], atom(W)
    ->  ( ty_word_class(L, verb, W) ; '$ty_cmdneg'(W, L) ; ty_negation(L, _, _, [W|_], _)
        ; ty_negation_place(L, [W|_], _) ; ty_adverb(L, _, W) ; ty_enclitic_word(L, W) ), !
    ;   true
    ).

%% A word that may be a command's verb and its clitic after it (since
%% 1.220.0, ty_clitic_after/3): it ends in an object clitic's word, after
%% a hyphen where the language writes one, and what stands before the
%% clitic is a verb's word (`míra' `mira'; never `médic' of `médicos').
ty_enclitic_word(L, W) :-
    ty_clitic_after(L, J, Sw),
    ty_enclitic_cut(J, W, VW0, Cl),
    ( memberchk(Cl0-Cl, Sw) -> true ; Cl0 = Cl ),
    once(ty_pronoun(L, o, [Cl0], _)),
    ty_enclitic_base(J, VW0, VW),
    ty_word_class(L, verb, VW), !.

ty_command_adjective(L, clause(V, _, _, _, O, _)) :-
    O == none,
    ty_verb_row(L, V, present, pl, pos, [W]),
    ty_word_class(L, adjective, W).

ty_command_subject(Pr) :-
    nb_current('$ty_command', X), ( X = c(C) -> true ; X = z(C) -> true ; X = i(C) -> true ; X = g(C) ),
    ( C = copula(_, _, S, _) -> true ; arg(4, C, S) ), S == Pr.

%% Only a command's own clause is in the imperative (a clause inside it,
%% `the goal that you see', is not). Asked of the command once it is read:
%% asked at the end of every clause, the check cost every reading 0.3 %.
ty_command_inner_ok(C) :-
    C =.. [_|As],
    \+ ( member(A, As), ty_has_imperative(A) ).

ty_has_imperative(X) :-
    compound(X),
    (   X =.. [clause, _, T|_], T == imperative -> true
    ;   X =.. [_|As], member(A, As), ty_has_imperative(A)
    ), !.

ty_imperative_ok(T) :-
    (   T == imperative -> nb_current('$ty_command', c(_))
    ;   T == infinitive -> nb_current('$ty_command', i(_))
    ;   T == gerund -> nb_current('$ty_command', g(_))
    ;   T = pass(T0) -> nb_current('$ty_pass', on), ( T0 == infinitive -> nb_current('$ty_command', i(_)) ; T0 == gerund -> nb_current('$ty_command', g(_)) ; true )
    ;   T = prog(_) -> nb_current('$ty_prog', on)
    ;   true
    ).

ty_subord_kind(K) :- ( var(K) -> ty_values(subordinator, Ks), member(K, Ks) ; true ).

ty_subord_statement(L, C) -->
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_statement(L, C)) ; ty_statement(L, C) ).
%% A SUBORDINATOR BEFORE A GERUND (since 1.154.0): the subordinate clause
%% may be a gerund, whose subject is the main clause's (`He died while
%% undergoing surgery.' is sub(while, clause(die, past, pos, pron(3, sg,
%% m), none), ger(undergo, np(surgery, sg, mass, []), [])), `Use care when
%% going down the stairs.'); reading, in the participle's chance alone.
ty_subord_statement(L, G) -->
    { '$ty_ger_made'(L),
      ( var(G) -> nb_current('$ty_ingrel', on) ; G = ger(_, _, _) ) },
    ty_ger_word_first,
    { G = ger(V, O, Js) },
    ty_gerund(L, V, O, Js).

ty_ger_word_first(S0, S0) :-
    (   var(S0) -> true ; S0 = [W|_], atom(W), atom_concat(_, ing, W) ).

ty_subord_comma_mark(L) --> ( { ty_subordinate_comma(L) } -> ( [','] ; [] ) ; ( [] ; [','] ) ).

%% Writing, a kind's first row; reading, any of its rows (since 1.153.0:
%% through 1.152.0 the first alone, and `although', `as though' never read).
ty_subordinator_words(L, K, S0, S) :-
    (   nonvar(K), var(S0) -> once(ty_subordinator(L, K, Ws))
    ;   ty_subordinator(L, K, Ws)
    ),
    ty_tokens(Ws, S0, S).

%% THE SUBORDINATORS OF A TEXT: the kinds whose first word its words hold
%% ('$ty_subord'), as the conjunctions', and since 1.153.0 whose later
%% words follow it there (ty_subord_words_in/2): `as' begins four kinds, and
%% each kind the table held read the main clause again (`A palace
%% guardsman stiff as a poker.' 2.4 times the inferences).
ty_subord_flag(L, Words) :-
    findall(K, ( ty_subordinator(L, K, [W|Ws]), memberchk(W, Words), ty_subord_words_in([W|Ws], Words) ), Ks0),
    sort(Ks0, Ks),
    b_setval('$ty_subord', f(Ks)).

ty_subord_words_in([_], _) :- !.
ty_subord_words_in(Ws, Words) :- append(_, Rest, Words), append(Ws, _, Rest), !.

ty_subord_here(S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_subord', f(Ks)) -> Ks \== []
    ;   true
    ).

ty_subord_ahead(L, K, S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_subord', f(Ks)) -> memberchk(K, Ks)
    ;   \+ \+ ( ty_subordinator(L, K, [W|_]), memberchk(W, S) )
    ).

%% THE VERBS OF ONE SUBJECT (since 1.60.0): the second clause says no
%% subject, same in the IR, the first clause's (`They stood on high and
%% observed the countryside.' is and([clause(stand, ...), clause(observe,
%% past, pos, same, np(countryside, sg, def, []))])). Its verb agrees with
%% that subject, '$ty_same' while it is read or written, and a dropped
%% pronoun is no reading there (Spanish `El niño duerme y ve al perro.' is
%% same, not he or she).
ty_ir_subject(clause(_, _, _, S, _, _), S).
ty_ir_subject(copula(_, _, S, _), S).

ty_same_subject(S1) :- nb_current('$ty_same', s(S1)).

%% The features of a phrase of the IR, as its reading gives them.
ty_ir_features(L, np(M, N, D0, _), [D, N, A, G]) :- !,
    ty_def_feature(D0, D),
    ( once(ty_noun(L, M, G, A, _, _)) -> true ; A = unknown ).
ty_ir_features(L, Pr, F) :- Pr = pron(_, _, _), !, ty_pron_np_features(L, Pr, F).
ty_ir_features(L, name(Nm), F) :- !, ty_name_features(L, Nm, F).
ty_ir_features(L, adjs(_, NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(_, qp(Q, K), F) :- !, ty_qp_features(Q, K, F).
ty_ir_features(L, of(_, NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, rel(NP, _), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, np_pp(NP, _), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, all(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, part(Q, NP), [D, N, A, G]) :- !, ty_ir_features(L, NP, [D, _, A, G]), ( ty_part_number(Q, NP, N) -> true ; true ).
ty_ir_features(L, such(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, only(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, even(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, more_than(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, less_than(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, not(NP), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(L, refl(Pr), F) :- !, ty_ir_features(L, Pr, F).
ty_ir_features(_, recip(_), [def, pl, _, _]) :- !.
ty_ir_features(L, emph(NP, _), F) :- !, ty_ir_features(L, NP, F).
ty_ir_features(_, group(_), [D, pl, unknown, _]) :- !, ty_def_feature(def, D).
ty_ir_features(_, ger(_, _, _), [D, sg, unknown, _]) :- !, ty_def_feature(def, D).
ty_ir_features(_, inf(_, _, _), [D, sg, unknown, _]) :- !, ty_def_feature(def, D).
ty_ir_features(L, C, F) :-
    ty_coord_np(C, K, Xs), !,
    findall(F1, ( member(X, Xs), ty_ir_features(L, X, F1) ), Fs),
    ty_coord_features(K, Fs, F).
ty_ir_features(_, _, [_, _, _, _]).

ty_statement(L, C) --> ty_clause(L, C), { ty_wh_count(C, yes_no) }.
ty_statement(L, C) --> ty_copula_clause(L, C), { ty_wh_count(C, yes_no) }.
ty_statement(L, C) --> ty_exist_clause(L, C).
ty_statement(L, C) --> ty_passive(L, C).
ty_statement(L, C) --> ty_progressive(L, C).

%% THE PROGRESSIVE (since 1.102.0): a clause in a tense prog(T), the verb's
%% words a ty_tense_form/5 row of prog(T) (English prog(past) [was, ing]:
%% `Pigs were wallowing in the mud.' is clause(wallow, prog(past), pos,
%% np(pig, pl, indef, []), none, [pp(in, np(mud, sg, def, []))])), ing the
%% verb's form in -ing (ty_ing_word/3). As the passive, it is read after
%% every other reading: '$ty_prog' is on only while its clause is read or
%% written, the only time a prog(T) pattern is tried (ty_imperative_ok/1)
%% and its first words (`is', `was') are a tense's first words; reading,
%% only where a word in -ing stands right after a word the rows put before
%% ing ('$ty_ingw'/2: `is', `was', `been', `be'), or one word after it (an
%% adverb inside the verb's words): any word in -ing ahead, `washing' and
%% `building' among them, cost `The washing machine needs to be serviced.'
%% a third more inferences to read.
ty_progressive(L, C) -->
    { C = clause(_, prog(_), _, _, _, _), '$ty_prog_made'(L) },
    ty_prog_ahead(L),
    { ( nb_current('$ty_prog', Old) -> true ; Old = off ),
      b_setval('$ty_prog', on) },
    ty_clause(L, C),
    { b_setval('$ty_prog', Old), ty_wh_count(C, yes_no) }.

ty_prog_ahead(L, S0, S0) :-
    (   var(S0) -> true
    ;   append(_, [A|R], S0), atom(A), '$ty_ingw'(A, L),
        ( R = [X|_] ; R = [M, X|_], atom(M), ( M == not ; ty_adverb(L, _, M) ) ),
        atom(X), atom_concat(_, ing, X)
    ->  true
    ).

%% A verb's form in -ing (since 1.102.0), made from its base (its present
%% plural form): `wallow' wallowing, `make' making, `die' dying, `run'
%% running (one vowel before one last consonant, the word of one syllable);
%% reading, the bases the word's spelling may come from, first one whose
%% own form in -ing it is (`staring' is stare's, never star's, which is
%% `starring'), and only where none is, the others (`beginning', whose
%% doubling the rule does not make). Since 1.211.0 never both: `hoping' is
%% hope's alone, where hop's (`hopping') read `Hoping to win.' as hop with
%% an adposition phrase.
ty_ing_word(L, V, W) :-
    (   atom(W)
    ->  atom_concat(B0, ing, W),
        findall(B, ( ty_ing_base(B0, B), once(ty_verb_row(L, _, present, pl, pos, [B])) ), Bs),
        (   member(B1, Bs), ty_ing_of(B1, W)
        ->  member(B, Bs), ty_ing_of(B, W)
        ;   member(B, Bs)
        ),
        ty_verb_row(L, V, present, pl, pos, [B])
    ;   ty_verb_row(L, V, present, pl, pos, [B]),
        (   ty_verb_of(L, ing_double, V), atom_codes(B, Cs), last(Cs, C)
        ->  append(Cs, [C], Ds), atom_codes(B2, Ds), atom_concat(B2, ing, W)
        ;   ty_ing_of(B, W)
        )
    ).

ty_ing_base(B0, B0).
ty_ing_base(B0, B) :- atom_concat(B0, e, B).
ty_ing_base(B0, B) :- atom_concat(S, y, B0), atom_concat(S, ie, B).
ty_ing_base(B0, B) :-
    atom_codes(B0, Cs), append(F, [C, C], Cs), ty_ing_doubles(C),
    append(F, [C], Bs), atom_codes(B, Bs).

ty_ing_of(B, W) :-
    (   atom_concat(S, ie, B) -> atomic_list_concat([S, ying], W)
    ;   atom_concat(S, e, B), \+ atom_concat(_, ee, B), \+ atom_concat(_, ye, B), \+ atom_concat(_, oe, B), S \== ''
    ->  atom_concat(S, ing, W)
    ;   atom_codes(B, Cs), append(F, [V, C], Cs),
        ty_ing_vowel(V), ty_ing_doubles(C),
        F \== [], \+ ( member(X, F), ty_ing_vowel(X) )
    ->  append(Cs, [C], Ds), atom_codes(B2, Ds), atom_concat(B2, ing, W)
    ;   atom_concat(B, ing, W)
    ).

ty_ing_vowel(C) :- memberchk(C, [0'a, 0'e, 0'i, 0'o, 0'u]).
%% A last consonant that doubles before -ing (`running'; not `showing',
%% `fixing', `playing').
ty_ing_doubles(C) :- C >= 0'a, C =< 0'z, \+ ty_ing_vowel(C), \+ memberchk(C, [0'w, 0'x, 0'y]).

%% THE PASSIVE (since 1.98.0): a clause in a tense pass(T) (since 1.103.0 T
%% may be prog(T0), `The house is being built.'), its subject the
%% verb's patient and its object none, the verb's words a ty_tense_form/5
%% row of pass(T) (English pass(past) [was, participle]: `The pass was
%% fumbled.' is clause(fumble, pass(past), pos, np(pass, sg, def, []),
%% none)); an agent `by NP' is an adjunct, pp(by, NP), which level 2 makes
%% the active's subject. After a verb whose object may take an infinitive
%% (ty_object_infinitive/2) the infinitive is the object, the patient's
%% own (`The auditor was required to produce his working papers.' is
%% clause(require, pass(past), pos, np(auditor, ...), inf(produce, ...))),
%% read before an infinitive of purpose. '$ty_pass' is on while the
%% clause is read or written, the only time a pass(T) pattern is tried
%% (ty_imperative_ok/1, and its first words, `was', `is', are a tense's
%% first words only then: ty_vfirst_make/1), so a passive is read after
%% every other reading of a sentence and of a statement: `He was killed.'
%% stays the copula and the adjective `killed'.
ty_passive(L, C) -->
    { C = clause(V, pass(_), _, _, O, _), '$ty_pass_made'(L) },
    ty_pass_ahead(L),
    ty_here(S0),
    { ( O = inf(_, _, _), Kp = no ; O = none, Kp = no ; O = oc(_), ty_ocp_ahead(L, S0), Kp = no ; ty_pass_kept_slot(L, C, S0), Kp = yes ),
      ( nb_current('$ty_pass', Old) -> true ; Old = off ),
      b_setval('$ty_pass', on),
      ( nb_current('$ty_pprog', OldP) -> true ; OldP = on ),
      ty_pprog_ahead(L, S0) },
    ty_pass_body(L, C),
    ty_here(S1),
    { b_setval('$ty_pass', Old), b_setval('$ty_pprog', OldP), ty_wh_count(C, yes_no),
      ( Kp == yes -> ty_pass_kept(L, V, O), \+ ty_pass_kept_verb(L, C, S0, S1) ; O == none -> true ; O = oc(_) -> true ; ty_pass_kept(L, V, O) -> true ; ty_object_infinitive(L, V) ),
      ty_agent_first(L, S0, C) }.

%% A PASSIVE THAT KEEPS AN OBJECT (since 1.178.0): a verb of two objects
%% (ty_verb_list(L, two_objects, Base), '$ty_iov'/2), its subject the one
%% the thing goes to and its object the thing, a noun phrase (`He was
%% given a book.' clause(give, pass(past), pos, pron(3, sg, m), np(book,
%% sg, indef, []))). Tried after the passive's other objects. Reading,
%% the object is tried only where the words hold a participle of such a
%% verb ('$ty_iovp'/2, made at load) and the word after it is no adverb
%% and begins no adposition (`is being shown tonight' has no object):
%% with the object open at every passive, a long line's passive cost 1.5
%% million inferences more. The reading is kept only where the branch's
%% object is one (Kp: never none, which would read no object a second
%% time), and not where a relative clause's passive (its subject the gap)
%% ends the words with a bare plural whose word is a finite verb's form
%% (ty_pass_kept_verb/4: `The dog that was fed sleeps.', the main clause's
%% verb). Writing, only for such an object (ty_pass_kept/3).
ty_pass_kept_slot(L, clause(V, _, _, _, O, _), S0) :-
    (   var(O) ->
        nonvar(S0), append(_, [W, X|_], S0), atom(W), '$ty_iovp'(W, L), atom(X),
        \+ ty_word_class(L, adverb, X), \+ once(ty_adposition(L, _, [X|_])), !
    ;   ty_pass_kept(L, V, O)
    ).

ty_pass_kept_verb(L, clause(_, _, _, S, O, _), S0, S1) :-
    S1 == [], nonvar(S), functor(S, gap, _), nonvar(O), O = np(_, pl, indef, _),
    last(S0, W), atom(W), '$ty_vfirst'(W, L, B), B \== W.

ty_pass_kept(L, V, O) :-
    nonvar(V), '$ty_iov'(V, L), nonvar(O), functor(O, F, A),
    memberchk(F/A, [np/4, of/2, np_pp/2, name/1, qp/2, rel/2, and/1, pron/3]).

%% A passive's clause; in the chance of an adposition left after it
%% (ty_strand_chance/2), the clause of the words before the adposition's
%% at the end, pp(Prep, strand) its last adjunct; writing, that adjunct is
%% the adposition's words after the clause, and the flag is set for the
%% words to read back (a test of every IR the writer writes cost
%% Italian's round trips 8 162 inferences more).
ty_pass_body(L, C, S0, S) :-
    (   nonvar(S0)
    ->  (   nb_current('$ty_strand', on)
        ->  ty_strand_split(L, S0, Front, Prep, S1),
            C = clause(V, T, P, Sj, O, Js), C1 = clause(V, T, P, Sj, O, Js1),
            b_setval('$ty_strand', off),
            ( ty_clause(L, C1, Front, []) -> b_setval('$ty_strand', on) ; b_setval('$ty_strand', on), fail ),
            ty_adjuncts(L, Tail, S1, S), ( S == [] -> true ; S = [','|_] ),
            forall(member(TJ, Tail), ( TJ = adv(_) -> true ; TJ = pp(by, _) )),
            append(Js1, [pp(Prep, strand)|Tail], Js)
        ;   ty_clause(L, C, S0, S)
        )
    ;   ty_strand_last(C, C1, Prep, Tail)
    ->  b_setval('$ty_strand', on),
        ty_clause(L, C1, S0, S1),
        once(ty_adposition(L, Prep, Ws)), append(Ws, S2, S1),
        ty_adjuncts(L, Tail, S2, S)
    ;   ty_clause(L, C, S0, S)
    ).

ty_strand_split(L, S0, Front, Prep, S) :-
    append(Front, Rest, S0), Front = [_|_],
    Rest = [W|_], atom(W),
    ty_adposition(L, Prep, Ws), append(Ws, S, Rest).

ty_strand_last(C, clause(V, T, P, S, O, Js1), Prep, Tail) :-
    nonvar(C), C = clause(V, T, P, S, O, Js), nonvar(Js),
    append(Js1, [X|Tail], Js), nonvar(X), X = pp(Prep, G), G == strand, !.

%% Reading, a passive tries a progressive passive's rows only where one of
%% their own words is ahead ('$ty_pprw'/2, English `being'; '$ty_pprog'),
%% a word no other row holds but a passive gerund's (since 1.159.0: the
%% rows of pass(gerund) hold `being' too).
ty_pprog_ahead(L, S0) :-
    (   '$ty_pprog_made'(L), nonvar(S0), \+ ( member(X, S0), atom(X), '$ty_pprw'(X, L) )
    ->  b_setval('$ty_pprog', off)
    ;   b_setval('$ty_pprog', on)
    ).

%% Reading, a passive's adjunct whose words are an agent's too is its
%% agent (since 1.101.0: Italian da, German von, which are from and of
%% before by): the reading with another meaning there is passed by.
ty_agent_first(L, S0, clause(_, _, _, _, _, Js)) :-
    (   var(S0) -> true
    ;   \+ is_list(Js) -> true
    ;   \+ ( member(J, Js), nonvar(J), J = pp(P, _), P \== by,
             ty_adposition(L, P, Ws), ty_adposition(L, by, Ws) )
    ).

%% Reading, a passive with a complement (since 1.100.0, oc(Predicate)) is
%% tried only where a complement verb's participle is among the words
%% ('$ty_ocpw'/2: `considered', `deemed'): tried in every passive, its
%% clause read a third time, the long passives cost a fifth more. Not
%% `had' (since 1.207.0): `have' takes a complement, and its participle,
%% which every perfect says, made each passive near a perfect read a
%% third time (`After fishing for an hour he still had not had a bite.'
%% 4.4 million inferences, past the limit of a line).
ty_ocp_ahead(L, S0) :-
    (   var(S0) -> true
    ;   member(X, S0), atom(X), '$ty_ocpw'(X, L) -> true
    ).

%% Reading, a passive is tried only where a word ahead is one its
%% participle follows ('$ty_pword'/2: English `was', `been'). Asked here,
%% not of every text read (ty_poss_flag/2): the writer reads each text back
%% with its IR, which a passive's reading of another IR never is; and so
%% asked once a text and kept with its words, each ask cost more than the
%% scan (1.99.0).
ty_pass_ahead(L, S0, S0) :-
    (   var(S0) -> true
    ;   member(X, S0), atom(X), '$ty_pword'(X, L) -> true
    ).

%% No copula's adjective with an agent's phrase where the adjective is a
%% verb's participle, in a language with a passive (since 1.98.0): `She
%% was afflicted by the death of her parents.' is the passive of afflict,
%% not afflicted(she) by the death.
ty_passive_ap(L, adj(As)) :-
    '$ty_pass_made'(L),
    member(A, As), nonvar(A), A = ap(M, X), nonvar(X), X = pp(by, _),
    ty_adjective(L, M, _, _, W), ty_participle_word(L, _, W), !.
%% Nor a noun phrase of no article whose first adjective is the participle
%% of a verb of two objects, and no noun before its noun (`groundwork that
%% was done ten years ago' keeps its reading) (since 1.179.0: `They were given orders.' is
%% the passive with its object kept, clause(give, pass(past), ...), not
%% they are orders that were given).
ty_passive_ap(L, np(_, N, D, [A|As])) :-
    '$ty_pass_made'(L),
    ( D == mass -> true ; D == indef, N == pl ),
    \+ ( member(X, As), compound(X), X = n(_) ),
    atom(A), ty_adjective(L, A, _, _, W), ty_participle_word(L, V, W),
    '$ty_iov'(V, L), !.

ty_coord_clauses(IR, K, C1, C2) :-
    (   var(IR) -> member(K, [and, or, but]), IR =.. [K, [C1, C2]]
    ;   IR =.. [K, [C1, C2]], memberchk(K, [and, or, but])
    ).

ty_clause_comma_mark(L, K) -->
    (   { ty_clause_comma(L, K) } -> ( [','] ; [] ) ; ( [] ; [','] ) ).

%% THE WORDS OF A CONJUNCTION: and's are ty_and/2's, the others
%% ty_conjunction/3's.
ty_conjunction_words(L, and) --> ty_and_words(L).
ty_conjunction_words(L, K) --> { K \== and, ty_conjunction(L, K, Ws) }, ty_tokens(Ws).

%% Reading, the words still to read hold the conjunction K's first word:
%% no coordination is tried where none is. Writing, always.
ty_coord_ahead(L, K, S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_coord', f(Ks)), \+ memberchk(K, Ks) -> fail
    ;   \+ \+ ( ty_conjunction_first(L, K, W), memberchk(W, S) )
    ).

%% THE CONJUNCTIONS OF A TEXT: the kinds whose first word its words hold,
%% set once a reading ('$ty_coord'), so that a text with none tries no
%% coordination at a role (ty_coord_here//0): asked at each, the tries
%% cost the benchmark's sentences, which have none, 0.9 % to 3.2 % more
%% inferences (1.59.0's first cut). Each kind's first word is a load's
%% table ('$ty_conjw'/3, since 1.163.0): asked of the template at each
%% text, the six kinds cost every round trip ten inferences more than the
%% four had.
ty_coord_flag(L, Words) :-
    findall(K, ( '$ty_conjw'(L, K, W), memberchk(W, Words) ), Ks),
    b_setval('$ty_coord', f(Ks)).

ty_coord_here(S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_coord', f(Ks)) -> Ks \== []
    ;   true
    ).

ty_conjunction_first(L, and, W) :- ty_and(L, [W|_]).
ty_conjunction_first(L, K, W) :- K \== and, ty_conjunction(L, K, [W|_]).

%% ---- the answer to a yes or no question -----------------------------------------
%%
%% answer(Polarity, Asked): the answer `yes' (pos) or `no' (neg) to a
%% question of the polarity Asked; answer(Polarity, Asked, Clause) is the
%% answer with its clause after it, the clause of that polarity (`Yes, the
%% boy sees the dog.', `No, the boy does not see the dog.'). Its word is a
%% ty_answer/3 row chosen by the language's system (ty_answer_system/2):
%%   polarity (the default) -- `yes' for pos, `no' for neg; after a
%%     negative question a positive answer takes the `contradict' row
%%     where there is one (Persian `چرا', as French `si', German `doch');
%%   agreement -- `yes' where the answer agrees with the question, `no'
%%     where it does not (Japanese `hai' to `Doesn't he see the dog?' is
%%     he does not).
%% The word before a clause takes the language's comma (ty_answer_mark/2;
%% `,' where no row says).
ty_answer(L, answer(Pol, Asked)) -->
    { ty_answer_words(L, Pol, Asked, Ws) },
    ty_tokens(Ws).
ty_answer(L, answer(Pol, Asked, C)) -->
    { ty_answer_words(L, Pol, Asked, Ws0),
      append(Ws1, [W], Ws0),
      ty_answer_comma(L, M), atom_concat(W, M, WM),
      append(Ws1, [WM], Ws) },
    ty_tokens(Ws),
    ty_answer_clause(L, Pol, C).

%% THE ECHO: answer(Polarity, Asked, echo(Clause)) repeats the question's
%% clause short, as ty_answer_echo(L, Rule, Word) says: Rule aux, the
%% subject and the auxiliary of the clause's tense and person or the
%% copula (English `Yes, he does.', `No, I am not.'), or verb, the clause
%% with no object and no adjunct (Persian `بله، می‌بینم.', Portuguese
%% `Vejo.'); Word keep, the yes or no word before it, or drop. A copula
%% clause's echo is its subject and its copula by either rule (`Yes, she
%% is.', `بله، هستم.'). The echo's
%% object is none and its adjuncts []; reading an aux echo leaves its verb
%% unbound (`Yes, he does.' says no verb).
ty_answer(L, answer(Pol, Asked, echo(C))) -->
    { ty_answer_echo(L, Rule, Word),
      ty_answer_words(L, Pol, Asked, Ws0) },
    ty_echo_word(Word, L, Ws0),
    ty_echo(Rule, L, Pol, C).

ty_echo_word(drop, _, _) --> [].
ty_echo_word(keep, L, Ws0) -->
    { append(Ws1, [W], Ws0),
      ty_answer_comma(L, M), atom_concat(W, M, WM),
      append(Ws1, [WM], Ws) },
    ty_tokens(Ws).

ty_echo(aux, L, Pol, clause(_, T, Pol, S, none, [])) -->
    ty_role(L, s, S),
    { ty_subject_number(S, N) },
    ty_words(1, 3, Ws, ty_echo_aux(L, T, N, Pol, Ws)).
ty_echo(Rule, L, Pol, copula(T, Pol, S, Pred)) -->
    ty_role(L, s, S, _),
    { ty_subject_number(S, N),
      ( nonvar(Pred) -> ty_predicate_kind(Pred, K) ; true ) },
    ty_words(1, 4, Ws, ty_echo_copula(Rule, L, K, T, N, Pol, Ws)).

%% By the rule aux a copula of two words is its words but the last (`Yes, it
%% will.', `No, it has not.'); else the whole copula.
ty_echo_copula(Rule, L, K, T, N, P, Ws) :-
    ty_copula_lookup(L, K, _, T, N, P, Full),
    (   Rule == aux, ty_copula_two(L, T)
    ->  append(Ws, [_], Full), Ws \== []
    ;   Ws = Full
    ).
ty_echo(verb, L, Pol, C) -->
    { C = clause(_, _, Pol, _, none, []) },
    ty_clause(L, C).

%% The auxiliary of a tense and a person: the question form's words if
%% positive (`does'), the negation's if negative (`does not'); of a tense
%% made of words, the words before its verb (`will', `has not').
ty_echo_aux(L, T, N, P, Ws) :-
    ty_person_form(L, T, N, ty_echo_aux_n(L, T, P), Ws).

ty_echo_aux_n(L, T, pos, N, Ws) :-
    ty_question_form(L, T0, N0, Ws, _),
    ty_tense_fit(T0, T),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N).
ty_echo_aux_n(L, T, neg, N, Ws) :-
    ty_negation(L, T0, N0, Ws, form(_, _)),
    ty_tense_fit(T0, T),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N).
ty_echo_aux_n(L, T, P, N, Ws) :-
    ty_tense_form(L, T, N0, P, Pattern),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N),
    once(( append(Ws, [I|_], Pattern), ( I = form(_, _) ; I == participle ) )),
    Ws \== [].

ty_answer_clause(L, Pol, C) -->
    { C = clause(_, _, Pol, _, _, _) }, ty_clause(L, C), { ty_wh_count(C, yes_no) }.
ty_answer_clause(L, Pol, C) -->
    { C = copula(_, Pol, _, _) }, ty_copula_clause(L, C), { ty_wh_count(C, yes_no) }.

ty_answer_words(L, Pol, Asked, Ws) :-
    ty_values(polarity, Ps),
    member(Pol, Ps), member(Asked, Ps),
    ty_answer_kind(L, Pol, Asked, Kind),
    ty_answer(L, Kind, Ws).

ty_answer_kind(L, Pol, Asked, Kind) :-
    (   ty_answer_system(L, agreement)
    ->  ( Pol == Asked -> Kind = yes ; Kind = no )
    ;   Pol == neg
    ->  Kind = no
    ;   Asked == neg, once(ty_answer(L, contradict, _))
    ->  Kind = contradict
    ;   Kind = yes
    ).

ty_answer_comma(L, M) :-
    (   ty_answer_mark(L, M0) -> M = M0 ; M = ',' ).

%% The short answer to a yes or no question, in its polarity.
typology_answer(L, Question, Pol, Text) :-
    must_be(atom, L),
    ty_ir_in(Question, question(C)),
    ( C = clause(_, _, Asked, _, _, _) -> true ; C = copula(_, Asked, _, _) ),
    ty_wh_count(C, yes_no),
    typology_write(L, answer(Pol, Asked), Text).

%% The answer in a Form: word (`Yes.'), clause (`Yes, the boy sees the
%% dog.') or echo (`Yes, he does.': the clause short, its subject as the
%% one who answers says it).
typology_answer(L, Question, Pol, Form, Text) :-
    must_be(atom, L),
    ty_ir_in(Question, question(C)),
    ( C = clause(_, _, Asked, _, _, _) -> true ; C = copula(_, Asked, _, _) ),
    ty_wh_count(C, yes_no),
    ty_values(polarity, Ps), memberchk(Pol, Ps),
    ty_answer_ir(Form, Pol, Asked, C, IR),
    typology_write(L, IR, Text).

ty_answer_ir(word, Pol, Asked, _, answer(Pol, Asked)).
ty_answer_ir(clause, Pol, Asked, C, answer(Pol, Asked, C1)) :- ty_with_polarity(C, Pol, C1).
ty_answer_ir(echo, Pol, Asked, C, answer(Pol, Asked, echo(E))) :- ty_echo_of(C, Pol, E).

ty_with_polarity(clause(V, T, _, S, O, Js), P, clause(V, T, P, S, O, Js)).
ty_with_polarity(copula(T, _, S, Pr), P, copula(T, P, S, Pr)).

ty_echo_of(clause(V, T, _, S, _, _), P, clause(V, T, P, S1, none, [])) :- ty_answerer(S, S1).
ty_echo_of(copula(T, _, S, Pr), P, copula(T, P, S1, Pr)) :- ty_answerer(S, S1).

%% The subject as the one who answers says it: you is I, I is you, a noun
%% phrase its pronoun, of the kind its meaning has (ty_meaning_kind/2).
ty_answerer(pron(1, N, K), pron(2, N, K)) :- !.
ty_answerer(pron(2, N, K), pron(1, N, K)) :- !.
ty_answerer(pron(polite, N, K), pron(1, N, K)) :- !.
ty_answerer(pron(3, N, K), pron(3, N, K)) :- !.
ty_answerer(X, pron(3, N, K)) :-
    ty_np_head(X, M, N),
    ty_meaning_kind(M, K).

%% The noun phrase that heads a phrase: itself, a relative clause's head,
%% the possessed.
ty_np_head(np(M, N, _, _), M, N).
ty_np_head(name(Nm), name(Nm), sg).
ty_np_head(rel(NP, _), M, N) :- ty_np_head(NP, M, N).
ty_np_head(of(_, NP), M, N) :- ty_np_head(NP, M, N).

%% THE KIND OF A MEANING, a pronoun's that stands for it: templates/roles.pl's
%% ty_kind/2 (`girl' f, `boy' m); a person of no row m, any other n (`it').
%% A name's kind is its row's gender, n for a thing (a place), and else a
%% person's, m or f (since 1.62.0).
ty_meaning_kind(name(Nm), K) :- !,
    (   ty_name_row(_, Nm, G, A)
    ->  (   memberchk(G, [m, f]) -> K = G
        ;   A == inanimate -> K = n
        ;   member(K, [m, f])
        )
    ;   member(K, [m, f, n])
    ).
ty_meaning_kind(M, K) :-
    (   ty_kind(M, K0) -> K = K0
    ;   once(ty_noun(_, M, _, person, _, _)) -> K = m
    ;   K = n
    ).

%% A verb clause: its order of s, v and o, with the adjuncts (j) put where
%% the template says (ty_adjunct/2); a language with no such row has none.
ty_clause(L, C) -->
    ty_peek_at(First, S0),
    { C = clause(_, _, P, S, O, Js),
      ty_order_at(L, clause, Order0),
      ty_valency(Order0, O, Order1),
      ty_clause_adjuncts(L, f(First, S0), Order1, Js, Order2),
      ty_clause_object_front(L, First, Order2, Order2o),
      ty_neg_clause(L, C, Order2o, Order3a),
      ty_verb_final(L, v, Order3a, Order3b),
      ty_verb_split(L, C, none, Order3b, Order3) },
    ty_extraposed(L, o, O, Order3, Order4),
    ty_extraposed(L, s, S, Order4, Order),
    ty_clause_parts(Order, L, C, How),
    ty_mass_fragment_ok(L, C),
    { ty_roles_ok(L, C),
      ty_object_ok(L, C, How),
      ty_split_kept(L, C, none, Order),
      ty_kein_ok(L) }.

%% Reading, a bare singular subject (mass, since 1.64.0) of a present verb
%% with no object and no adjunct, whose word is a noun's plural too, is no
%% clause: it is a phrase of nouns (`Disposable paper cups.', `Recess
%% lights.' were the verbs cup and light). Writing, any.
ty_mass_fragment_ok(L, C, S, S) :-
    (   var(S) -> true
    ;   C = clause(V, present, _, Subj, O, Js), nonvar(Subj), Subj = np(_, sg, mass, _),
        O == none, Js == []
    ->  \+ ( ty_verb(L, V, present, sg, pos, [W]), once(ty_noun(L, _, _, _, _, W)) )
    ;   true
    ).

%% ---- the place of the negation ------------------------------------------------------
%%
%% ty_negation_place(L, Words, Place): in a negative verb clause the
%% negation's Words stand as a part of the order, n(Words), at Place --
%% start, end, before(X) or after(X), X one of s, v, o (end where X is not
%% in the clause) -- and the verb takes its positive form. Several rows are
%% a negation of several parts (French `ne ... pas': [ne] before(v), [pas]
%% after(v)); one at the end is German `Der Junge sieht den Hund nicht'. A
%% language with no row keeps the negation in the verb's form
%% (ty_negation/5, or a negative ty_verb/6 row): English, Spanish, Italian
%% and Persian. Reading, a clause with the parts is negative and one
%% without positive. In a repair, a negation whose parts stand elsewhere
%% is a fault.
%% A question that moves the verb's first word (f) puts the parts placed
%% by the verb around that word: `Ne sees pas the boy the dog?', as French
%% `Ne voit-il pas le chien?'.
ty_negation_order(L, P, Order0, Order) :-
    (   ty_neg_placed(L)
    ->  ( memberchk(f, Order0) -> VA = f ; VA = v ),
        findall(Ws-Pl, ( ty_negation_place(L, Ws, Pl0), ty_verb_anchor(Pl0, VA, Pl) ), Rows),
        (   P = pos, Order = Order0
        ;   P = neg, foldl(ty_place_n, Rows, Order0, Order)
        ;   P = neg, nb_current('$ty_lenient', yes),
            ty_values(negation_place, Places),
            ty_other_places(Rows, Places, Rows2),
            ty_fault(negation_place(Rows2)),
            foldl(ty_place_n, Rows2, Order0, Order)
        )
    ;   Order = Order0
    ).

%% The rows with their places chosen again, one place at least another.
ty_other_places(Rows, Places, Rows2) :-
    maplist([Ws-_, Ws-Pl]>>member(Pl, Places), Rows, Rows2),
    Rows2 \== Rows.

ty_verb_anchor(before(v), VA, before(VA)) :- !.
ty_verb_anchor(after(v), VA, after(VA)) :- !.
ty_verb_anchor(Pl, _, Pl).

ty_place_n(Ws-Place, O0, O) :- ty_place_part(Place, n(Ws), O0, O).

ty_place_part(start, X, O, [X|O]).
ty_place_part(end, X, O, Os) :- append(O, [X], Os).
ty_place_part(before(P), X, O, Os) :-
    (   append(A, [P|B], O) -> append(A, [X, P|B], Os) ; append(O, [X], Os) ).
ty_place_part(after(P), X, O, Os) :-
    (   append(A, [P|B], O) -> append(A, [P, X|B], Os) ; append(O, [X], Os) ).

ty_neg_placed(L) :- once(ty_negation_place(L, _, _)).

%% THE NEGATIVE ARTICLE (ty_negative_article(L, Gender, Number, Case, Word):
%% German `kein'): a negative clause whose subject or object, or a negative
%% copula clause whose subject or predicate, is an indefinite noun phrase
%% says its negation in that phrase's article and nowhere else (`Der Junge
%% sieht keinen Hund.', `Kein Hund schläft.', `Der Hund ist kein Tier.');
%% it is tried first, the subject before the object. `$ty_kein' names the role whose phrase takes it,
%% `$ty_kein_np' says the phrase being read is it, and ty_kein_ok holds a
%% clause read so to a phrase that took one (`$ty_kein_used'). Since
%% 1.176.0 a loaded language has a clause of its own of ty_neg_clause/4
%% and ty_kein_ok/1 before these, made at load (ty_feats_links/1, a cut
%% first): the negation's order alone, and true, where the language has no
%% negative article, else ty_neg_clause_k/4 and ty_kein_ok_k/1 (a test of
%% the language's flag at each call cost 2 inferences a call, the cut one).
%% These stay for a language of rows asserted with no load (lesson 06's
%% invented one).
ty_neg_clause(L, C, O0, O) :-
    C = clause(_, _, P, _, _, _),
    (   '$ty_kein_lang'(L) -> ty_neg_clause_k(L, C, O0, O) ; ty_negation_order(L, P, O0, O) ).

ty_neg_clause_k(L, C, O0, O) :-
    C = clause(_, _, P, Subj, Obj, _),
    b_setval('$ty_kein', none),
    (   ty_negative_article_keeps(L)
    ->  ty_negation_order(L, P, O0, O),
        (   P == neg, ty_kein_role(L, s), ty_kein_phrase(Subj) -> ty_kein_here(L, s, Subj)
        ;   P == neg, ty_kein_role(L, o), ty_kein_phrase(Obj) -> ty_kein_here(L, o, Obj)
        ;   true
        )
    ;   P = neg, ty_kein_role(L, s), ty_kein_here(L, s, Subj), O = O0
    ;   P = neg, ty_kein_role(L, o), ty_kein_here(L, o, Obj), O = O0
    ;   ty_negation_order(L, P, O0, O)
    ).

%% The roles whose phrase takes the negative article
%% (ty_negative_article_roles/2; the object and the predicate where the
%% template names none), and the clause's own negation, which the article
%% replaces (German `Der Junge sieht keinen Hund.') or, where the template
%% says ty_negative_article_keeps/1, keeps (French `Le garçon ne voit pas
%% de chien.'): there the role is the clause's
%% once its negation is placed, and its phrase's article the negative one
%% where the phrase is indefinite, else its own (`ne voit pas le chien').
ty_kein_role(L, R) :-
    (   ty_negative_article_roles(L, Rs) -> memberchk(R, Rs) ; memberchk(R, [o, p]) ).



ty_kein_here(L, Role, X) :-
    '$ty_kein_lang'(L),
    ty_kein_phrase(X),
    b_setval('$ty_kein', Role),
    b_setval('$ty_kein_used', no).

ty_kein_phrase(X) :- var(X), !.
ty_kein_phrase(np(_, _, D, _)) :- ( var(D) -> true ; D == indef ).
ty_kein_phrase(rel(NP, _)) :- ty_kein_phrase(NP).

ty_kein_ok(L) :- ( '$ty_kein_lang'(L) -> ty_kein_ok_k(L) ; true ).

ty_kein_ok_k(L) :-
    (   \+ ty_negative_article_keeps(L), nb_current('$ty_kein', K), K \== none
    ->  nb_current('$ty_kein_used', yes)
    ;   true
    ).

ty_kein_np :- nb_current('$ty_kein_np', yes).

%% THE VERB SPLIT AT ITS AUXILIARY. Where a tense is an auxiliary and a
%% participle (ty_tense_form/5) and the negation has places round the verb,
%% or a pronoun is joined after it (the inversion), the verb's part is two:
%% vf(R), the words up to the auxiliary (an object clitic, the auxiliary,
%% and the pronoun an inversion joins to it), and vr(R), the participle,
%% after the negation's words that follow the verb: French `Le garçon n'a
%% pas vu le chien.', `A-t-il vu le chien?', `Ne l'a-t-il pas vue?'.
%% Reading, both orders are tried, and the whole one is kept only for a
%% tense with no auxiliary (ty_split_kept/4).
ty_verb_split(L, C, Rule, O0, O) :-
    (   C = clause(_, T, P, _, _, _), T \== infinitive,
        ty_split_wanted(L, P, Rule),
        once(append(A, [v|B], O0))
    ->  (   nonvar(T)
        ->  ( \+ \+ ty_tense_participle(L, T) -> ty_split_at(L, A, B, O) ; O = O0 )
        ;   ( O = O0 ; ty_split_at(L, A, B, O) )
        )
    ;   O = O0
    ).

%% Where the template puts the verb's last part at the end
%% (ty_split_place(L, end): German `Der Junge hat den Hund nicht
%% gesehen.'), it goes after every part, and before the first part where
%% the verb is last (`der Hund, den der Junge gesehen hat').
ty_split_at(L, A, B, O) :-
    (   ty_split_place(L, end)
    ->  (   B == []
        ->  append(A, [vr(R), vf(R)], O)
        ;   append(A, [vf(R)|B], O1), append(O1, [vr(R)], O)
        )
    ;   ty_n_parts(B, Ns, B1),
        append(Ns, [vr(R)|B1], B2),
        append(A, [vf(R)|B2], O)
    ).

ty_split_wanted(L, P, Rule) :-
    (   ty_split_place(L, end) -> true
    ;   P == neg, ty_neg_placed(L) -> true
    ;   ty_inv_on(L, Rule)
    ),
    once(ty_tense_participle(L, _)).

ty_n_parts([N|Ps], [N|Ns], Rest) :- nonvar(N), N = n(_), !, ty_n_parts(Ps, Ns, Rest).
ty_n_parts(Ps, [], Ps).

ty_split_kept(L, C, Rule, Order) :-
    (   memberchk(vf(_), Order)
    ->  true
    ;   C = clause(_, T, P, _, _, _), T \== infinitive, ty_split_wanted(L, P, Rule)
    ->  \+ ty_tense_participle(L, T)
    ;   true
    ).

%% The two parts share R = sp(First, Rest). Writing, the first finds the
%% whole verb and writes all but its last word; reading, it takes up to
%% three words, and the second, its one word, holds the two to a verb
%% (ty_split_verb/4: the statement's verb group, or the question's verb).
ty_split_first(sp(First, Rest), L, C, Q) -->
    ty_split_take(First, Rest, L, C, Q),
    (   { Q == none } -> [] ; ty_ask_inv(L, C, Q, First) ).

ty_split_take(First, Rest, L, C, Q, S0, S) :-
    (   var(S0)
    ->  ty_split_verb(L, C, Q, Full),
        ty_split_parts(L, Full, First, Rest),
        append(First, S, S0)
    ;   between(1, 3, K), length(First, K), append(First, S, S0),
        (   nonvar(Rest)
        ->  append(First, Rest, Full), ty_split_verb(L, C, Q, Full)
        ;   true
        )
    ).

%% The second part may come first (the verb last): reading, the part read
%% second holds the two to a verb.
ty_split_rest(sp(First, Rest), L, C, Q, S0, S) :-
    (   var(S0)
    ->  (   nonvar(Rest) -> true
        ;   '$ty_rest2'(L, _) -> ( Rest = [_] ; Rest = [_, _] )
        ;   Rest = [_]
        ),
        append(Rest, S, S0)
    ;   S0 = [W|S1],
        (   Rest = [W], S = S1
        ;   S1 = [W2|S], '$ty_rest2'(L, W2), Rest = [W, W2]
        ),
        (   var(First)
        ->  true
        ;   append(First, Rest, Full),
            ty_split_verb(L, C, Q, Full),
            (   First = [_, _|_], Rest = [_] -> \+ '$ty_rest2'(L, _) ; true )
        )
    ).
%% Reading, a verb of three is split as the writer splits it: `ist' and
%% `gesehen worden', never `ist gesehen' and `worden' (each reading came
%% twice). The tests on the words' shape cost no step where they fail;
%% asked of every split, the check cost English 0.07 % and German 1.8 %
%% more (1.106.0's first cut).

%% A passive row's word a text with a passive has ahead: the word after the
%% participle where the row has one (since 1.106.0: German `worden', as
%% `ist' is no passive's word alone), else the word before it.
ty_pword_of(Ws, W) :-
    append(_, [P, W0|_], Ws), ty_pattern_participle(P), atom(W0), !, W = W0.
ty_pword_of(Ws, W) :-
    append(_, [W, P|_], Ws), ty_pattern_participle(P), atom(W).

ty_pattern_participle(P) :- ( P == participle ; P == participle(subject) ).

%% Writing, the words a split puts last: the verb's last word; where the
%% template puts the last part at the clause's end, every word after the
%% first of a verb of three (since 1.106.0: German `ist ... gesehen
%% worden').
ty_split_parts(L, Full, First, Rest) :-
    (   ty_split_place(L, end), Full = [F1, _, _|_]
    ->  First = [F1], Full = [_|Rest]
    ;   append(First, Rest, Full), Rest = [_]
    ).

ty_split_verb(L, copula(T, P, Subj, Pred), Q, Full) :- !,
    b_setval('$ty_csubj', Subj),
    (   Q == none
    ->  ty_subject_number(Subj, N),
        ty_predicate_kind(Pred, K),
        ty_copula_polarity(L, P, CP),
        ty_copula_lookup(L, K, _, T, N, CP, Full)
    ;   phrase(ty_ask_verb(L, copula(T, P, Subj, Pred), Q), Full)
    ),
    Full = [_, _|_].
ty_split_verb(L, C, Q, Full) :-
    C = clause(V, T, P, Subj, O, Js),
    b_setval('$ty_csubj', Subj),
    (   Q == none
    ->  ty_subject_number(Subj, N),
        ty_verb_polarity(L, P, VP),
        phrase(ty_verb_group(L, V, T, N, VP, O, Js, _), Full)
    ;   phrase(ty_ask_verb(L, C, Q), Full)
    ),
    ty_tense_participle(L, T).

%% THE COPULA SPLIT, where the template puts a verb's last part at the end
%% (ty_split_place(L, end)): a copula of two words is two parts as a verb
%% of two is (German `Der Hund wird klein sein.', `Ist der Hund klein
%% gewesen?', `der Hund, der klein gewesen ist'); reading, both orders.
ty_copula_split(L, C, O0, O) :-
    (   ty_split_place(L, end),
        C = copula(T, _, _, _),
        once(append(A, [c|B], O0))
    ->  (   nonvar(T)
        ->  ( ty_copula_two(L, T) -> ty_split_at(L, A, B, O) ; O = O0 )
        ;   ( O = O0 ; ty_split_at(L, A, B, O) )
        )
    ;   O = O0
    ).

ty_copula_two(L, T) :- once(ty_copula(L, _, T, _, pos, [_, _|_])).

%% The polarity of the verb's own form: positive where the negation has a
%% place of its own.
ty_verb_polarity(L, P, VP) :-
    (   ty_neg_placed(L) -> VP = pos ; VP = P ).

%% The subject is what its verb takes (templates/roles.pl: the subject of
%% `see' is animate), and a verb whose object is none takes none (`sleep':
%% Spanish `Duerme el perro.' is no sleeping of a dog), and one whose
%% object is some takes one (since 1.142.0: `He does.' is no clause of
%% `do'), and in the passive none (`The work was done ten years ago.' has
%% no object `ten years'), asked of the IR once the clause is read. Since
%% 1.176.0 an infinitive's may be none, its object the noun phrase before
%% it (`He has nothing to do.', `It is the thing to do.'), where no adverb
%% is among its adjuncts (`little power to do good' is no doing well): a
%% clause of its own, whose head no other tense matches (a test of the
%% tense in the one clause cost each language's bench 1 680 inferences).
ty_roles_ok(L, clause(V, infinitive, _, S, O, Js)) :- !,
    (   ty_role_animacy(V, s, A) -> ty_np_animacy(L, S, A) ; true ),
    (   ty_role_animacy(V, o, none) -> O == none ; true ),
    (   O == none, nonvar(V), ty_role_animacy(V, o, some)
    ->  \+ ( is_list(Js), member(J, Js), nonvar(J), J = adv(_) )
    ;   true
    ).
ty_roles_ok(L, clause(V, T, _, S, O, Js)) :-
    (   ty_role_animacy(V, s, A) -> ty_np_animacy(L, S, A) ; true ),
    (   ty_role_animacy(V, o, none) -> O == none ; true ),
    \+ ty_time_object(O, L, V),
    (   nonvar(V), ty_role_animacy(V, o, some)
    ->  ( nonvar(T), T = pass(_) -> O == none ; O \== none -> true ; ty_do_manner(L, Js) )
    ;   true
    ).

%% A noun phrase of time with `every', `each' or `all' is no object
%% complement, and no object of a verb that may have none, alone or with
%% an adposition phrase after it (since 1.199.0): `She reads every day.',
%% `The ghost manifests each year on the same day.' and `A President is
%% elected every four years.' read it as a time, where through 1.198.0 it
%% was what is read or what the president is elected. A verb that needs
%% an object keeps it, and so does a verb of the template's
%% ty_verb_list(L, time_object, Verbs), which takes a time as its object:
%% `He loves every day.', `He spent every day in the garden.'.
%% The object first, for its index: an object of no noun phrase (none, a
%% pronoun, a clause) fails at once; the test is asked at each clause a
%% read tries, and a walk of every object cost each language's bench 0.2 %
%% to 0.6 % more inferences. A free object fails each clause at its first
%% test (atom/1, nonvar/1), so no guard asks for one.
ty_time_object(np(N, Nb, D, As), L, V) :-
    atom(D), ty_time_det(D),
    \+ ( atom(V), ( ty_role_animacy(V, o, some) -> true ; ty_verb_list(L, time_object, Vs), memberchk(V, Vs) ) ),
    ty_time_np(L, np(N, Nb, D, As)).
ty_time_object(np_pp(NP, _), L, V) :-
    nonvar(NP), NP = np(_, _, _, _),
    ty_time_object(NP, L, V).
ty_time_object(oc(NP), L, _) :-
    nonvar(NP), NP = np(_, _, D, _), ty_time_det(D),
    ty_time_np(L, NP).

ty_time_det(every).
ty_time_det(each).
ty_time_det(all).

%% A clause of such a verb with no object, an adverb of the template's
%% ty_adjective_list(L, do_manner, Adverbs) among its adjuncts (since
%% 1.198.0): `She does well.'.
ty_do_manner(L, Js) :-
    is_list(Js), member(J, Js), nonvar(J), J = adv(M), atom(M),
    ( ty_adjective_list(L, do_manner, Ms), memberchk(M, Ms) -> true ; ty_do_manner_ly(L, M) ), !.

%% Since 1.200.0 an adverb of manner in -ly too, one whose adjective the
%% tables have (`He did splendidly in the exam.': splendid).
ty_do_manner_ly(L, M) :-
    atom_concat(A, ly, M), atom_length(A, N), N >= 3,
    once(ty_adjective(L, A, _, _, _)).

%% A question of `do' as the main verb has no adverb whose word begins a
%% verb's form (since 1.142.0): `What did the boy see?' is no doing with
%% `see' an adverb's row; a statement may (`He did it well.').
ty_do_adverb(L, clause(V, _, _, _, _, Js)) :-
    atom(V), ty_role_animacy(V, o, some),
    is_list(Js), member(J, Js), nonvar(J), J = adv(W), atom(W), once(ty_verb_row(L, _, _, _, _, [W])), !.
%% Nor an object with words before its noun whose noun is a verb's word, the
%% question word its subject (since 1.218.0): `What does the word freedom
%% mean?' and `What does calculator mean?' ask what a word means, the
%% auxiliary's reading (mean(np(...), wh(what))), not what does a `mean'.
ty_do_adverb(L, clause(V, _, _, S, O, _)) :-
    V == do, nonvar(S), S = wh(_), nonvar(O), O = np(N, sg, _, Ms), Ms \== [], atom(N),
    once(ty_verb_row(L, _, _, _, _, [N])), !.

ty_np_animacy(L, np(M, _, _, _), A) :-
    once(( ty_noun(L, M, _, A1, _, _), ty_animacy_fits(A, A1) )).
ty_np_animacy(_, wh(M), A) :-
    ty_wh_features(M, [_, _, A1]),
    ty_animacy_fits(A, A1).
ty_np_animacy(L, rel(NP, _), A) :- NP = np(_, _, _, _), ty_np_animacy(L, NP, A).
ty_np_animacy(L, rel(Qp, _), A) :- nonvar(Qp), Qp = qp(_, _), ty_np_animacy(L, Qp, A).
ty_np_animacy(L, gap(NP, _, _), A) :- ty_np_animacy(L, NP, A).
ty_np_animacy(L, of(_, NP), A) :- NP = np(_, _, _, _), ty_np_animacy(L, NP, A).
ty_np_animacy(L, np_pp(NP, _), A) :- nonvar(NP), ty_np_animacy(L, NP, A).
%% An emphatic reflexive's noun phrase's (since 1.129.0: `The boy himself
%% saw the dog.'); a group's is unknown, which fits (`The poor slept.').
ty_np_animacy(L, emph(NP, _), A) :- nonvar(NP), ty_np_animacy(L, NP, A).
ty_np_animacy(_, group(_), _).
ty_np_animacy(L, C, A) :- ty_coord_np(C, _, Xs), forall(member(X, Xs), ty_np_animacy(L, X, A)).
ty_np_animacy(L, S, A) :- S == same, ty_same_subject(S1), ty_np_animacy(L, S1, A).
ty_np_animacy(L, pron(_, _, K), A) :-
    nonvar(K), K = ref(M), !,
    (   nonvar(M), M = name(_) -> ty_np_animacy(L, M, A) ; ty_np_animacy(L, np(M, _, _, _), A) ).
%% A name's animacy is its row's; a name with no row takes the one asked.
%% A quantifier pronoun's is its kind's: a person, or a thing (inanimate).
ty_np_animacy(_, qp(_, K), A) :-
    ( K == person -> A1 = person ; A1 = inanimate ),
    ty_animacy_fits(A, A1).
ty_np_animacy(L, name(Nm), A) :-
    ( ty_name_row(L, Nm, _, A1) -> ty_animacy_fits(A, A1) ; true ).
ty_np_animacy(_, pron(P, _, K), A) :-
    ty_pron_animacy(P, K, A1),
    ( var(A1) -> true ; ty_animacy_fits(A, A1) ).

%% A role asks an animacy, and a noun of it fits, or one the vocabulary
%% says nothing of; a person is animate.
ty_animacy_fits(A, A1) :- A1 == A, !.
ty_animacy_fits(animate, A1) :- A1 == person, !.
ty_animacy_fits(_, unknown).

ty_adjunct_order(L, Order0, Js, Order) :-
    (   ty_adjunct(L, Place)
    ->  (   ty_place_j(Place, Order0, Order)
        ;   nb_current('$ty_lenient', yes),
            ty_values(adjunct_place, Ps), member(P2, Ps), P2 \== Place,
            ty_place_j(P2, Order0, Order),
            ty_fault(adjunct_place(P2))
        )
    ;   Js = [], Order = Order0
    ).

%% A STATEMENT'S ADJUNCT FIRST, THE VERB SECOND (ty_adjunct_front(L, v2):
%% German `Heute schläft der Hund.', `Im Haus schläft der Hund.'): read
%% beside the template's own place, which the writer keeps (`Der Hund
%% schläft heute.'), in a main clause only, and where the clause's first word may
%% begin an adjunct (`$ty_jfirst'/2, made at load: an adverb, an
%% adposition's first word, a contraction). AN ADJUNCT BEFORE THE SUBJECT
%% (ty_adjunct_front(L, first), since 1.105.0: English `In England they
%% call a fender a wing.'): one adjunct first (jf(F)), a comma after it or
%% not, the order otherwise the template's, the others at the template's
%% place (jl(F)), and the first one the LAST of the clause's adjuncts, so
%% the writer puts it at the end: `They call a fender a wing in England.'
%% It is tried only in the clause that begins the sentence (its words are
%% the parse's own, '$ty_words'): asked of every clause whose first word
%% is an adposition's, `to' among them, an infinitive's clause read its
%% own infinitive as its first adjunct for ever, and the round trips cost
%% 5 % more (1.105.0's first cut). Nor in a command or a clause with no
%% subject ('$ty_command' set): 7 of lexicon/prose.txt's sentences read so
%% were false, an adverb before a participle (`Chemically related.') or a
%% clause read as its object (`Before a woman gives birth her waters
%% break.').
ty_clause_adjuncts(L, _, O1, Js, O2) :- ty_adjunct_order(L, O1, Js, O2).
ty_clause_adjuncts(L, f(First, S0), O1, Js, O2) :-
    atom(First), '$ty_jfirst'(L, First, K),
    ty_front_ok(K, S0),
    var(Js), Js = [_|_],
    ty_front_order(K, L, O1, O2).

ty_front_ok(v2, _) :- \+ nb_current('$ty_sub', yes).
ty_front_ok(first, S0) :-
    nb_current('$ty_words', W), S0 == W,
    \+ ( nb_current('$ty_command', X), X \== none ).

ty_front_order(v2, _, O1, [j, v|R]) :- selectchk(v, O1, R).
ty_front_order(first, L, O1, [jf(F)|O3]) :-
    ty_adjunct(L, Place), ty_place_j(Place, O1, O2),
    append(A, [j|B], O2), !,
    append(A, [jl(F)|B], O3).

%% A STATEMENT'S OBJECT FIRST, THE VERB SECOND (ty_object_front(L, v2):
%% German `Den Hund sieht der Junge.'), in a main clause only, where the
%% clause's first word may begin an object and not a subject (`$ty_ofirst'/2,
%% made at load: `den', `einen', `keinen', `meinen', `ihn'). A first word
%% that may begin either (`die', `das') keeps the template's order, so
%% `Die Katze sieht das Mädchen.' has one reading, the cat that sees. The
%% writer keeps the template's order.
ty_clause_object_front(L, First, O1, O2) :-
    (   atom(First), '$ty_ofirst'(L, First),
        \+ nb_current('$ty_sub', yes),
        selectchk(o, O1, R1), selectchk(v, R1, R2)
    ->  O2 = [o, v|R2]
    ;   O2 = O1
    ).

%% A word that may begin a noun phrase of case C: an article's (not a
%% question's `welchen'), a negative
%% article's or a possessive pronoun's of C (a possessive pronoun's
%% condition that names no case is of any), or a pronoun of the role
%% (o for acc, s for nom).
ty_front_word(L, W, C) :- ty_article_case(L, Def, _, _, C1, W), Def \== which, ty_fits(C1, C).
ty_front_word(L, W, C) :- ty_negative_article(L, _, _, C1, W), ty_fits(C1, C).
ty_front_word(L, W, C) :-
    ty_possessive_pronoun(L, [W], _, Pd), member(Fs, Pd),
    (   member(C1, Fs), ty_case_known(L, C1) -> C1 == C ; true ).
ty_front_word(L, W, acc) :- ty_pronoun(L, o, [W], _).
ty_front_word(L, W, nom) :- ty_pronoun(L, s, [W], _).

ty_place_j(start, O, [j|O]).
ty_place_j(end, O, Os) :- append(O, [j], Os).
ty_place_j(before(P), O, Os) :- append(A, [P|B], O), !, append(A, [j, P|B], Os).
ty_place_j(after(P), O, Os) :- append(A, [P|B], O), !, append(A, [P, j|B], Os).

%% A clause with no object leaves o out of the order; it is tried first.
ty_valency(Order0, none, Order) :- exclude(==(o), Order0, Order).
ty_valency(Order, O, Order) :- O \== none.

%% How: how the object was read (ty_object//4).
ty_clause_parts([], _, _, _) --> [].
ty_clause_parts([P|Ps], L, C, How) --> ty_clause_part(P, L, C, How), ty_clause_parts(Ps, L, C, How).

ty_clause_part(s, L, clause(_, _, _, S, _, _), _) --> ty_role(L, s, S).
ty_clause_part(o, L, clause(V, _, _, _, O, _), How) --> ty_object(L, V, O, How).
ty_clause_part(v, L, clause(V, T, P, Sb, O, Js), _, W0, W) :-
    ty_subject_number(Sb, N),
    b_setval('$ty_csubj', Sb),
    ty_verb_polarity(L, P, VP),
    ty_verb_group(L, V, T, N, VP, O, Js, Ws, W0, W1),
    (   atom(V), ty_role_animacy(V, o, some)
    ->  ( O == none, var(W1), ty_do_manner(L, Js) -> true ; ty_object_needed(L, T, O, Ws, W1) )
    ;   true
    ),
    ty_meant(L, verb(V), Ws, W1, W).
%% An adverb ty_vg_adverb/10 read inside the verb's words is the first of
%% the clause's adjuncts (`$ty_vadv' holds it with the list's variable,
%% set back as each parse starts, ty_parse_reset/1). Asked with ty_here//1
%% and nonvar/1 before the global, the part cost Spanish's round trips
%% 0.14 % more inferences, the global alone 0.07 %.
%% A phrasal verb's particle after its object (since 1.148.0, pt(Pt) in
%% `$ty_vadv', ty_vg_phrasal/10) is read first, right after the object.
ty_clause_part(j, L, clause(V, _, _, _, O, Js), _) -->
    { nb_current('$ty_vadv', v(J0, A)), J0 == Js }, !,
    { b_setval('$ty_vadv', none), b_setval('$ty_jv', V/O) },
    (   { A = pt(Pt) }
    ->  { ty_pt_seq(L, Pt, PtWs) }, ty_tokens(PtWs), { ty_split_object(O) }, ty_verb_adjuncts(L, V, O, Js)
    ;   { Js = [A|Js1] }, ty_verb_adjuncts(L, V, O, Js1)
    ).
ty_clause_part(j, L, clause(V, _, _, _, O, Js), _) --> { atom(V), '$ty_ofv'(V, L, K), ty_of_fits(K, O) }, !, { b_setval('$ty_jv', V/O) }, ty_of_adjuncts(L, Js).
ty_clause_part(j, L, clause(V, _, _, _, O, Js), _) --> { b_setval('$ty_jv', V/O) }, ty_adjuncts(L, Js).
%% An adjunct before the subject (since 1.105.0, ty_front_order/4): jf(F)
%% reads it and a comma after it or none, jl(F) the others, F the last.
ty_clause_part(jf(F), L, _, _) -->
    ty_front_item(L, F),
    { ty_comma_mark(L, M) },
    ( [M] ; ty_here(S), { \+ ty_front_noun_next(L, F, S) } ).

%% With no comma, a phrase of `as' with an article takes no subject that
%% begins with a singular noun right after the phrase's noun (since
%% 1.194.0): `As the wedding day drew near.' is no `as the wedding' and a
%% subject `day' (`as' before a clause is the subordinator); after another
%% adposition the noun is a subject (`In a static system oil cannot be
%% replaced by water on a surface.').
ty_front_noun_next(L, pp(as, NP), [W|_]) :-
    nonvar(NP), NP = np(_, Num, D, _),
    ( memberchk(D, [def, this, that, these, those]) -> true ; D == indef, Num == sg ),
    atom(W), once(ty_noun(L, _, _, _, W, _)).
ty_clause_part(jl(F), L, clause(V, _, _, _, O, Js), _) -->
    { nb_current('$ty_vadv', v(J0, A)), J0 == Js }, !,
    { b_setval('$ty_vadv', none), b_setval('$ty_jv', V/O) },
    (   { A = pt(Pt) }
    ->  { ty_pt_seq(L, Pt, PtWs) }, ty_tokens(PtWs), { ty_split_object(O) }, ty_adjuncts(L, R), { append(R, [F], Js) }
    ;   { Js = [A|Js1] }, ty_adjuncts(L, R), { append(R, [F], Js1) }
    ).
ty_clause_part(jl(F), L, clause(V, _, _, _, O, Js), _) -->
    { b_setval('$ty_jv', V/O) },
    ty_adjuncts(L, R),
    { append(R, [F], Js) }.
ty_clause_part(n(Ws), _, _, _) --> ty_tokens(Ws).
ty_clause_part(vf(R), L, C, _) --> ty_split_first(R, L, C, none).
ty_clause_part(vr(R), L, C, _) --> ty_split_rest(R, L, C, none).
ty_clause_part(oh(X), L, clause(V, _, _, _, O, _), How) --> ty_object_head(L, V, O, How, X).
ty_clause_part(ot(X), L, _, _) --> ty_rel_tail(L, X).
ty_clause_part(sh(X), L, clause(_, _, _, S, _, _), _) --> ty_subject_head(L, S, X).
ty_clause_part(st(X), L, _, _) --> ty_rel_tail(L, X).


%% The object a particle after it stands after: no bare singular noun.
ty_split_object(O) :- \+ ( nonvar(O), O = np(_, sg, mass, _) ).

%% A verb that always takes an object (ty_role_animacy(V, o, some), since
%% 1.142.0: `do') is refused with none as soon as it is read, not at the
%% clause's end, and before the next word of a negation row it begins
%% (`does not'), which makes it the negation's: read to the end, each
%% negative clause of the bench (`The boy does not see the dog.') read
%% `does' as the main verb first, and the English round trips cost 8 % more
%% inferences. Since 1.176.0 an infinitive's object may be none (its
%% clause of ty_roles_ok/2), a clause of its own here too.
ty_object_needed(_, infinitive, _, _, _) :- !.
ty_object_needed(L, T, O, Ws, S) :-
    (   nonvar(T), T = pass(_) -> true
    ;   O == none, nonvar(S), S = [X|R], atom(X),
        ( ty_adjective_list(L, do_manner, Ms), memberchk(X, Ms) -> true ; ty_do_manner_ly(L, X) ),
        \+ ( '$ty_pmulti'(X, L, _, More), append(More, _, R) ) -> true
    ;   O \== none,
        \+ ( Ws = [W], nonvar(S), S = [X|_], atom(X), ty_negation(L, _, _, [W, X], _) )
    ).

%% `OF' AFTER A VERB (since 1.129.0): a verb of the language's
%% ty_verb_list(L, of_adjunct, Base) row takes an adposition phrase of
%% `of' among its adjuncts where it has no object (`The letter consisted
%% of three short lines.', `My aunt doesn't approve of my miniskirts.',
%% `Their neighbors spoke well of them.'), and one of its ty_verb_list(L,
%% of_object, Base) row with an object or none (`The sleekness of his
%% appearance reminded me of his financial successes.', `They accused the
%% paper of biased coverage.'): the first adposition phrase read
%% ('$ty_of_ok', as an adjective's phrase takes it). Of an object, `of' is
%% the object's (`He can hear the snap of a twig.').
ty_verb_adjuncts(L, V, O, Js) -->
    (   { atom(V), '$ty_ofv'(V, L, K), ty_of_fits(K, O) } -> ty_of_adjuncts(L, Js) ; ty_adjuncts(L, Js) ).

ty_of_fits(object, _).
ty_of_fits(adjunct, O) :- O == none.

ty_of_adjuncts(L, Js) -->
    { ( nb_current('$ty_of_ok', Old) -> true ; Old = no ), b_setval('$ty_of_ok', yes) },
    ty_adjuncts(L, Js),
    { b_setval('$ty_of_ok', Old) }.

%% An adjunct before the subject is an adposition phrase or an adverb, and
%% since 1.147.0 in the time's chance a noun phrase of time (`This time he
%% succeeded.', `Every year she visits her aunt.').
ty_front_item(L, pp(Prep, NP)) --> ty_pp(L, Prep, NP).
ty_front_item(L, time(NP)) --> { '$ty_time_made'(L), nb_current('$ty_time', on) }, ty_time_item(L, NP).
ty_front_item(L, adv(M)) --> [W], { ty_adverb(L, M, W) }, ty_meant(L, adverb(M), [W]).

%% ---- a verb's complement --------------------------------------------------------
%%
%% ty_complement(L, Verb, Words): the object of Verb is an adposition
%% phrase whose adposition is Words, in the pp level's order (English
%% `think about', `look at'; Spanish `pensar en'; Italian `pensare a';
%% Persian `به ... فکر کردن'), and it takes no role marks (Spanish `piensa
%% en la niña', not `a la niña'; Persian `به دختر', no `را'). The IR is the
%% plain object, clause(think, present, pos, np(boy, ...), np(girl, ...)),
%% so `The boy looks at the dog.' is `El niño mira al perro.'.
%%
%% How the object was read is How: plain (a role with its marks) or
%% comp(Words), checked against the verb once the clause is read
%% (ty_object_ok/3): a verb with a complement row takes no plain object,
%% and one with none no complement. Reading, a verb read before its object
%% decides at once; after it (Persian), at the clause's end.
%% AN OBJECT AND AN INFINITIVE WHOSE SUBJECT IT IS (since 1.96.0), after a
%% verb ty_verb_list(L, object_infinitive, Base) names (English WordNet's
%% `Somebody ----s somebody to INFINITIVE', lexicon/vtinf.txt): the
%% object is the infinitive's clause, its subject the noun phrase read
%% where an object stands (`Pressure causes plantar warts to develop a
%% painful callus.' is clause(cause, ..., clause(develop, infinitive, pos,
%% np(wart, pl, indef, [plantar]), np(callus, ...)))). Tried first, in a
%% text with an infinitive's word, the last reading tried (a clause of
%% such a verb takes no infinitive of purpose after its object,
%% ty_purpose_ok/4): `He wanted a special stone to mark the site.' is the
%% stone's marking, not his wanting it for the purpose, nor a stone to mark
%% the site as a noun with its infinitive. Not after a verb
%% ty_verb_list(L, object_purpose, Base) names: `He used pressure to stop
%% the bleeding.' is the purpose. After a noun ty_noun_list(L, infinitive,
%% Base) names, the infinitive is the noun's, never one of purpose: `He made
%% a bid to gain attention.'
ty_object(L, V, O, plain) -->
    { \+ ( nonvar(V), ty_complement(L, V, _), \+ nb_current('$ty_lenient', yes) ) },
    ty_role(L, o, O).
ty_object(L, V, O, comp(Ws)) -->
    { ty_complement_words(L, V, Ws) },
    ty_comp_phrase(L, Ws, O).
ty_object(L, V, inf(V2, O2, Js2), inf) -->
    ty_infinitive_ahead(L),
    { nonvar(V), ty_verb_of(L, infinitive, V) },
    ty_infinitive_words(L, V),
    ty_infinitive(L, V2, O2, Js2).
%% Two infinitives joined by `and' (since 1.207.0), the second with no
%% mark: and([inf(V1, O1, Js1), inf(V2, O2, Js2)]) (`He has to turn out the
%% lights and lock up.'); reading, the last reading of the infinitives, only
%% where the text holds `and'.
ty_object(L, V, and([inf(V1, O1, Js1), inf(V2, O2, Js2)]), inf) -->
    ty_infinitive_ahead(L),
    ty_and_ahead(L),
    { nonvar(V), ty_verb_of(L, infinitive, V) },
    ty_infinitive_words(L, V),
    ty_infinitive(L, V1, O1, Js1),
    ty_and_words(L),
    ty_bare_infinitive(L, V2, O2, Js2).
%% Reading, a word of `and' among the words ahead (since 1.207.0, asked
%% after the infinitive's mark: asked first, the scan cost every object
%% read).
ty_and_ahead(L, S0, S0) :-
    (   var(S0) -> true
    ;   ty_and(L, [AW]), memberchk(AW, S0) -> true
    ).
%% A GERUND AS A VERB'S OBJECT (since 1.138.0: `He hated painting the
%% ceiling.'), of a verb ty_verb_list(L, gerund, Base) names, in the
%% gerund's chance alone: of any verb, `He wrote a note expressing his
%% regret.' read two objects and `Stone containing many embedded fossils.'
%% a command.
ty_object(L, V, G, ger) -->
    { '$ty_ger_made'(L), nonvar(V), ty_verb_of(L, gerund, V) },
    ty_ger_ahead(L),
    { var(G) -> true ; G = ger(_, _, _) },
    { G = ger(V2, O2, Js2) },
    ty_gerund(L, V2, O2, Js2).
%% A BARE INFINITIVE (since 1.142.0), after a verb ty_verb_list(L,
%% object_bare, Base) names (English `let', `help'): the object and its
%% infinitive with no infinitive mark, the IR an object's infinitive's
%% (`Let them match their best athletes.' is clause(let, imperative, pos,
%% pron(2, _, _), clause(match, infinitive, pos, pron(3, pl, _), ...))).
%% The infinitive is read with its mark put before the words, and written
%% with the mark taken off (ty_bare_infinitive//4): a flag the verb's form
%% asked cost every verb form read a clause, and a Spanish reading of the
%% suite 0.4 % more inferences. After a verb
%% ty_verb_list(L, object_bare_known, Base) names the object is a known
%% one (ty_known_np/1).
ty_object(L, V, clause(V2, infinitive, pos, NP, O2, Js2), bare) -->
    { nonvar(V), '$ty_barev'(V, L) },
    ty_role(L, o, NP),
    { \+ ( ty_verb_of(L, object_bare_known, V), \+ ty_known_np(NP) ) },
    ty_bare_infinitive(L, V2, O2, Js2).
ty_object(L, V, clause(V2, infinitive, pos, NP, O2, Js2), oinf) -->
    { '$ty_inf_made'(L) },
    ty_flag_allows('$ty_pinf'),
    { nonvar(V), ty_object_infinitive(L, V) },
    ty_role(L, o, NP),
    ty_infinitive_ahead(L),
    ty_infinitive(L, V2, O2, Js2).
%% A PASSIVE INFINITIVE as a verb's object (since 1.99.0: `The machine
%% needs to be serviced.' is clause(need, present, pos, np(machine, ...),
%% clause(service, pass(infinitive), pos, pron(3, sg, zero), none))): of a
%% verb that may take an infinitive, the clause in the tense
%% pass(infinitive) (English [to, be, participle]), its patient the
%% clause's own subject, which level 2 says.
ty_object(L, V, clause(V2, pass(infinitive), pos, pron(3, sg, zero), none, Js2), ipass) -->
    { '$ty_pass_made'(L) },
    ty_infinitive_ahead(L),
    { nonvar(V), ty_verb_of(L, infinitive, V) },
    ty_pass_ahead(L),
    { C = clause(V2, pass(infinitive), pos, pron(3, sg, zero), none, Js2),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      ( nb_current('$ty_pass', P0) -> true ; P0 = off ),
      b_setval('$ty_command', i(C)), b_setval('$ty_pass', on) },
    ty_clause(L, C),
    ty_infinitive_end(L),
    { b_setval('$ty_command', X0), b_setval('$ty_pass', P0) }.
%% A passive's infinitive object (since 1.98.0, ty_passive//2), of a verb
%% whose object may take one.
ty_object(L, V, inf(V2, O2, Js2), pinf) -->
    { nb_current('$ty_pass', on), nonvar(V), ty_object_infinitive(L, V),
      \+ ty_verb_of(L, infinitive, V) },
    ty_infinitive_ahead(L),
    ty_infinitive(L, V2, O2, Js2).
%% AN OBJECT AND ITS COMPLEMENT (since 1.100.0: `They considered
%% colonialism immoral.' is clause(consider, past, pos, pron(3, pl, _),
%% oc(np(colonialism, sg, mass, []), adj([immoral])))): after a verb
%% ty_verb_list(L, complement, Base) names, the object and a predicate
%% said of it, an adjective's or a noun phrase's as a copula's predicate
%% is (ty_ocomp_pred//3), oc(Object, Predicate); a passive's is the
%% predicate alone, oc(Predicate), said of the patient (`His landscapes
%% were deemed the acme of beauty.'). The last readings of an object,
%% tried where the plain object's do not read the clause, one clause for
%% the two asking a fact a verb made with the verb tables
%% ('$ty_ocv'/2): two clauses asking ty_verb_of/3 each cost `The steady
%% state theory has been abandoned in favor of the big bang theory.' a
%% fifth more inferences to read, past typology_coverage/4's 2 000 000.
%% The passive's is the one ty_passive//2 (or the IR written) gave before
%% the object is read: asked by '$ty_pass' alone, an infinitive inside a
%% passive read its own object as a complement (`He was asked to leave the
%% room.').
ty_object(L, V, O, How) -->
    { nonvar(V), '$ty_ocv'(V, L) },
    (   { nonvar(O), O = oc(Pred) }
    ->  { How = pcomp },
        ty_ocomp_pred(L, none, Pred),
        { ty_ocomp_fits(L, V, Pred) }
    ;   { O = oc(NP, Pred), How = ocomp },
        ty_ocomp_no_perfect(L, V),
        ty_role(L, o, NP),
        { \+ ty_ocomp_grade_np(L, NP) },
        ty_ocomp_word_here(L, V),
        ty_ocomp_pred(L, NP, Pred),
        { \+ ty_time_pred(Pred, L), ty_ocomp_fits(L, V, Pred) }
    ).

%% Reading, the complement of a verb whose complement is an adjective alone
%% begins with an adjective's, an adverb's or a participle's word (since
%% 1.207.0, a test before the predicate is read: `have' with a complement
%% cost `Every day he had a new alibi for not getting a job.' 6.6 million
%% inferences, 4.0 without it).
%% An object of `have' begins with no participle's word: `have made' is
%% the perfect (since 1.207.0: `Should have made reservations beforehand.'
%% read `have' with the object `made reservations' and its complement).
ty_ocomp_no_perfect(L, V) -->
    ty_here(S),
    { V \== have -> true
    ; var(S) -> true
    ; S = [W|_], atom(W), \+ once(ty_participle_word(L, _, W)),
      \+ sub_atom(W, _, 2, 0, ed), \+ sub_atom(W, _, 2, 0, en),
      ty_have_comp_ahead(L, S)
    }.

%% Reading, `have' with an object and its complement wants a word of the
%% complement after the object's first word: an adjective's, an adverb's
%% or a participle's word with the clause's end, a mark, `to' or an
%% adposition after it (since 1.207.0, a scan before the object is read:
%% the readings of the object cost `Every day he had a new alibi for not
%% getting a job.' 5.6 million inferences, past the limit of a line).
ty_have_comp_ahead(L, [_|S]) :-
    ty_have_comp_scan(L, S).

ty_have_comp_scan(L, [W|R]) :-
    (   atom(W), ty_have_comp_after(L, R), ty_have_comp_word(L, W)
    ->  true
    ;   ty_have_comp_scan(L, R)
    ).

ty_have_comp_word(L, W) :-
    (   ty_word_class(L, adjective, W) -> true
    ;   ty_word_class(L, adverb, W) -> true
    ;   sub_atom(W, _, 2, 0, ed) -> true
    ;   sub_atom(W, _, 2, 0, en) -> true
    ;   once(ty_participle_word(L, _, W))
    ).

ty_have_comp_after(_, []) :- !.
ty_have_comp_after(L, [N|_]) :-
    atom(N),
    (   N == to -> true
    ;   sub_atom(N, 0, 1, _, C), \+ char_type(C, alpha) -> true
    ;   ty_word_class(L, adposition, N)
    ).

ty_ocomp_word_here(L, V) -->
    ty_here(S),
    { var(S) -> true
    ; \+ ( ty_verb_list(L, complement_adjective, Vs), is_list(Vs), memberchk(V, Vs) ) -> true
    ; S = [W|_], atom(W),
      (   ty_word_class(L, adjective, W) -> true
      ;   ty_word_class(L, adverb, W) -> true
      ;   sub_atom(W, _, 2, 0, ed) -> true
      ;   sub_atom(W, _, 2, 0, en)
      )
    }.

%% An object of the indefinite article and one word that are together a
%% phrase adverb of the template's (`a little', `a bit', `a lot') is no
%% object of a complement: it grades the adjective after it (since
%% 1.211.0: once `get' took an object and an adjective, `He was getting a
%% little uppity.' read `a little' as the object).
ty_ocomp_grade_np(L, np(W, sg, indef, [])) :-
    atom(W), ty_article(L, indef, _, sg, A), atom(A),
    atomic_list_concat([A, W], '_', M),
    ty_adjective_list(L, phrase_adverb, B), atom(B), ty_lex_base_read(B), '$ty_lexw'(B, M), !.

%% A VERB WHOSE COMPLEMENT IS AN ADJECTIVE ALONE (since 1.200.0), of the
%% template's ty_verb_list(L, complement_adjective, Verbs): its complement
%% is adjectives, none of them an adverb's, an adposition's or a particle's
%% word too (`His constant moralizing drove me mad.'; `Someone had to drive
%% me home last night.' keeps `home' an adverb and the night a time, and
%% `Drive the ball far out into the field.' takes no `out' as one). Since
%% 1.206.0 `have' too (`He had his eyes open.', `She has the door open.'),
%% whose adjective may be an adverb's or a particle's word of the
%% template's predicate list (`Having one's hackles up.'), no other
%% adverb's (since 1.207.0: `Should have made reservations beforehand.' read
%% `have' with the reservations beforehand), never an adposition's (a
%% phrasal verb of `have' is read first: `He had his coat on.' is have_on).
ty_ocomp_fits(L, V, Pred) :-
    (   ty_verb_list(L, complement_adjective, Vs), is_list(Vs), memberchk(V, Vs)
    ->  nonvar(Pred), Pred = adj(As), is_list(As),
        \+ ( member(A, As), atom(A),
              (   ty_word_class(L, adposition, A) -> true
              ;   V == have, ty_adjective_list(L, predicate, Bs), is_list(Bs), memberchk(A, Bs) -> fail
              ;   ty_word_class(L, adverb, A) -> true
              ;   ty_phrasal_particle(L, A) ) )
    ;   true
    ).
%% A VERB WITH TWO OBJECTS (since 1.117.0: `He gave the customer a
%% demonstration.' is clause(give, past, pos, pron(3, sg, m),
%% io(np(customer, sg, def, []), np(demonstration, sg, indef, [])))):
%% after a verb ty_verb_list(L, two_objects, Base) names, the one a thing
%% goes to and the thing, io(Indirect, Direct), each a role's noun phrase.
%% The last reading of an object, tried where the plain object's do not
%% read the clause, asking a fact the verb tables made ('$ty_iov'/2).
ty_object(L, V, io(IO, DO), io) -->
    { nonvar(V), '$ty_iov'(V, L) },
    ty_role(L, o, IO),
    ty_role(L, o, DO),
    { ty_io_ok(IO, DO), \+ ty_time_pred(DO, L) }.
%% A LINKING VERB'S COMPLEMENT (since 1.122.0: `The situation became
%% ugly.' is clause(become, past, pos, np(situation, sg, def, []),
%% sc(adj([ugly])))): after a verb ty_verb_list(L, linking, Base) names,
%% a predicate said of the subject, an adjective's or a noun phrase's as a
%% copula's is (ty_ocomp_pred//3), sc(Predicate), never a grading
%% adjective alone (since 1.162.0: `Feeling only so-so.'). The last reading of an
%% object, tried where the plain object's do not read the clause, asking
%% a fact the verb tables made ('$ty_scv'/2).
ty_object(L, V, sc(Pred), sc) -->
    { nonvar(V), '$ty_scv'(V, L) },
    ty_ocomp_pred(L, none, Pred),
    { \+ ( nonvar(Pred), Pred = adj([A]), atom(A), ty_adjective_of(L, grading, A) ),
      \+ ( nonvar(Pred), Pred = adj([G]), atom(G), atom_concat(_, ing, G), ty_verb_of(L, gerund, V), once(ty_ing_word(L, _, G)) ) }.
%% A CLAUSE AS A VERB'S OBJECT (since 1.144.0): that(Clause), after a verb
%% ty_verb_list(L, clause, Base) names ('$ty_thatv'/2), a statement read
%% as a subordinate clause is, the ty_clause_mark(L, Words) row's words
%% before it, which reading finds left out only before a subject's
%% pronoun (`He claimed that the evidence was a plant.', `He thinks she
%% has a soul.'; with no mark before a noun phrase, `Recall the defective
%% auto tires.' was `recall that the auto tires'). The last reading of an
%% object. Reading, the clause ends where its words end or a comma
%% stands, so an adjunct after it is its own (`They claimed that they had
%% been in contact with extraterrestrial beings.': the main clause took
%% `with' first).
ty_object(L, V, that(C), that) -->
    { nonvar(V), '$ty_thatv'(V, L), once(ty_clause_mark(L, Ws)) },
    (   ty_tokens(Ws)
    ;   { var(C) }, ty_peek(W), { atom(W), ty_pronoun(L, s, [W], _) }
    ),
    { var(C) -> R = read ; R = write },
    ty_subord_statement(L, C),
    ty_here(S),
    { R == write -> true ; S == [] -> true ; nonvar(S), S = [','|_] }.
%% A QUESTION AS A VERB'S OBJECT (since 1.158.0): q(Clause), after a verb
%% ty_verb_list(L, question, Base) names ('$ty_askv'/2), a statement read
%% as a subordinate clause is, whose subject is a question word
%% (`He wondered who had made the booking.' q(clause(make, pluperfect,
%% pos, wh(who), np(booking, sg, def, []))), or a ty_question_clause_mark(L,
%% Words) row's words before a statement of another subject, a yes or no
%% question (`I wonder whether he came.'); a row whose first word is a
%% subordinator's (English `if') only after a verb of ty_verb_list(L,
%% question_only, Base) ('$ty_askonly'/2, since 1.159.0: `He asked if they
%% could spare one of their horses.'); or (since 1.159.0) a question word
%% that is the statement's object, first, the object a gap in its place
%% (ty_q_obj_statement//2: `He wanted to know what the competition was
%% doing.'). The last reading of an object;
%% reading, the clause ends where its words end or a comma stands.
ty_object(L, V, q(C), q) -->
    { nonvar(V), '$ty_askv'(V, L), ( var(C) -> R = read ; R = write ) },
    ty_q_body(L, V, C, R),
    ty_here(S),
    { R == write -> true ; S == [] -> true ; nonvar(S), S = [','|_] }.
%% Two questions joined by `and' (since 1.207.0): and([q(C1), q(C2)])
%% (`It is hard to tell how much of the story is fact and how much of the
%% story is fiction.').
ty_object(L, V, and([q(C1), q(C2)]), q) -->
    { nonvar(V), '$ty_askv'(V, L), ( var(C1) -> R = read ; R = write ) },
    ty_and_ahead(L),
    ty_q_body(L, V, C1, R),
    ty_and_words(L),
    ty_q_body(L, V, C2, R),
    ty_here(S),
    { R == write -> true ; S == [] -> true ; nonvar(S), S = [','|_] }.
%% A PERSON AND A CLAUSE AS A VERB'S OBJECTS (since 1.196.0):
%% io(Person, that(Clause)) or io(Person, q(Clause)), after a verb
%% ty_verb_list(L, person_clause, Base) names ('$ty_pcv'/2), the person a
%% role's noun phrase and the clause read as a verb's clause or question
%% object is (`He told me that she was here.' clause(tell, past, pos,
%% pron(3, sg, m), io(pron(1, sg, _), that(...))), `Tell me what is
%% bothering you.', `He reminded Mao that the paper tiger had nuclear
%% teeth.'). The last readings of an object.
ty_object(L, V, io(IO, that(C)), pthat) -->
    { nonvar(V), '$ty_pcv'(V, L), once(ty_clause_mark(L, Ws)) },
    ty_role(L, o, IO),
    (   ty_tokens(Ws)
    ;   { var(C) }, ty_peek(W), { atom(W), ty_pronoun(L, s, [W], _) }
    ),
    { var(C) -> R = read ; R = write },
    ty_subord_statement(L, C),
    ty_here(S),
    { R == write -> true ; S == [] -> true ; nonvar(S), S = [','|_] }.
ty_object(L, V, io(IO, q(C)), pq) -->
    { nonvar(V), '$ty_pcv'(V, L), ( var(C) -> R = read ; R = write ) },
    ty_role(L, o, IO),
    ty_q_body(L, V, C, R),
    ty_here(S),
    { R == write -> true ; S == [] -> true ; nonvar(S), S = [','|_] }.

%% The question's statement, after the verb V (none: no verb, a
%% subordinator's mark is none then); R read or write.
ty_q_body(L, V, C, R) -->
    (   { R == read -> member(C, [clause(_, _, _, wh(_), _, _), copula(_, _, wh(_), _)]) ; ty_q_subject(C, S0), nonvar(S0), S0 = wh(_) },
        ty_q_wh_statement(L, C)
    ;   { R == read -> true ; ty_q_inf_wh(C, _) },
        ty_q_inf_statement(L, C)
    ;   { R == read -> true ; ty_q_obj_wh(C, _) },
        ty_q_obj_statement(L, C)
    ;   { R == read -> true ; ty_q_pred_wh(C, _) },
        ty_q_pred_statement(L, C)
    ;   { R == read -> true ; ty_q_degree(C, _) },
        ty_q_degree_statement(L, C)
    ;   { R == read -> true ; ty_q_much(C, _, _) },
        ty_q_much_statement(L, C)
    ;   { R == read -> true ; ty_q_adj_wh(C, _) },
        ty_q_adj_statement(L, C)
    ;   { ty_question_clause_mark(L, Ws), ( R == read -> ( Ws = [W1|_], ty_subordinator(L, _, [W1|_]) -> '$ty_askonly'(V, L) ; true ) ; ty_q_subject(C, S1), \+ ( nonvar(S1), S1 = wh(_) ), \+ ty_q_obj_wh(C, _) ) },
        ty_tokens(Ws),
        ty_subord_statement(L, C)
    ).

%% A statement whose one question word is its subject.
ty_q_wh_statement(L, C) -->
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_q_wh_clause(L, C)) ; ty_q_wh_clause(L, C) ),
    { ty_wh_count(C, wh), findall(x, ty_wh_in(C), [_]) }.

ty_q_wh_clause(L, C) --> { C = clause(_, _, _, _, _, _) }, ty_clause(L, C).
ty_q_wh_clause(L, C) --> { C = copula(_, _, _, _) }, ty_copula_clause(L, C).

ty_q_subject(clause(_, _, _, S, _), S).
ty_q_subject(clause(_, _, _, S, _, _), S).
ty_q_subject(copula(_, _, S, _), S).

%% A statement whose object is its question word (since 1.159.0): the
%% word first, then the clause with its object a gap, as a relative
%% clause's (gap(Head, Features, r(o, Rule))), the IR's object wh(K) of a
%% question word that stands for a noun phrase (who, what). Its clause may
%% be progressive where a form in -ing is ahead (ty_prog_ahead//1: `He
%% wanted to know what the competition was doing.'), as a statement's is.
ty_q_obj_statement(L, C) -->
    { (   var(C) -> member(K, [what, who]), C = clause(V, T, P, S, wh(K), Js)
      ;   ty_q_obj_wh(C, K), ( C = clause(V, T, P, S, _, Js) -> true ; C = clause(V, T, P, S, _), Js = [] )
      ),
      ty_gap_rule(L, o, Rule),
      C1 = clause(V, T, P, S, gap(np(thing, sg, def, []), [def, sg, _, n], r(o, Rule)), Js) },
    ty_wh_words(L, K),
    ty_here(S0),
    { ( nb_current('$ty_prog', P0) -> true ; P0 = off ),
      ( '$ty_prog_made'(L), ty_prog_ahead(L, S0, S0) -> b_setval('$ty_prog', on) ; true ) },
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_clause(L, C1)) ; ty_clause(L, C1) ),
    { b_setval('$ty_prog', P0), nonvar(S), S \= wh(_), S \= gap(_, _, _) }.

ty_q_obj_wh(C, K) :-
    nonvar(C), ( C = clause(_, _, _, _, O, _) -> true ; C = clause(_, _, _, _, O) ),
    nonvar(O), O = wh(K), atom(K).

%% A QUESTION WORD BEFORE AN INFINITIVE (since 1.177.0): the word, then
%% the infinitive, q(clause(V, infinitive, pos, pron(3, sg, zero), O,
%% Js)): one that stands for a noun phrase its object, the infinitive's
%% own none (`He never knew what to do in an emergency.' wh(what)), an
%% adjunct's its first adjunct (`Car thieves know how to bypass the
%% ignition interlock.' [wh(how)|...]). Reading, only where `to' and a verb
%% follow the word (ty_infinitive//4).
ty_q_inf_wh(C, K) :-
    nonvar(C), C = clause(_, T, _, _, O, Js), T == infinitive,
    ( nonvar(O), O = wh(K) -> true ; nonvar(Js), Js = [W|_], nonvar(W), W = wh(K) ), atom(K).

ty_q_inf_statement(L, C) -->
    (   { var(C) -> member(K, [what, who]) ; C = clause(_, _, _, _, O0, _), nonvar(O0), O0 = wh(K) },
        { C = clause(V, infinitive, pos, pron(3, sg, zero), wh(K), Js) },
        ty_wh_words(L, K),
        ty_infinitive(L, V, none, Js)
    ;   ty_here(S0),
        (   { var(C) }
        ->  { nonvar(S0), S0 = [W1|_], atom(W1), '$ty_whadj'(W1, L, K) }
        ;   { C = clause(_, _, _, _, O1, [W2|_]), \+ ( nonvar(O1), O1 = wh(_) ), nonvar(W2), W2 = wh(K) }
        ),
        { C = clause(V, infinitive, pos, pron(3, sg, zero), O, [wh(K)|Js]) },
        ty_wh_words(L, K),
        ty_infinitive(L, V, O, Js)
    ).

%% A copula statement whose predicate is its question word (since
%% 1.160.0): the word first, then the copula's parts in the template's
%% order with no predicate (`Open the door and see who the knocker is.'
%% q(copula(present, pos, np(knocker, sg, def, []), wh(who))), `I know
%% what it is.'), the question word one that stands for a noun phrase.
ty_q_pred_statement(L, C) -->
    { (   var(C) -> member(K, [what, who]), C = copula(_, _, S, wh(K))
      ;   ty_q_pred_wh(C, K), C = copula(_, _, S, _)
      ),
      ty_order_at(L, copula, O0),
      ty_copula_neg_order(L, C, O0, O1),
      ty_verb_final(L, c, O1, O2),
      ty_copula_split(L, C, O2, O3),
      once(select(p, O3, Order)) },
    ty_wh_words(L, K),
    ty_copula_parts(Order, L, C, _, _),
    { nonvar(S), S \= wh(_) }.

ty_q_pred_wh(C, K) :- nonvar(C), C = copula(_, _, _, W), nonvar(W), W = wh(K), atom(K).

%% A COPULA STATEMENT ASKED OF ITS ADJECTIVE'S DEGREE (since 1.207.0): the
%% question word `how' and the adjective first, then the copula's parts
%% with no predicate, q(copula(T, P, S, adj([adv(how, A)]))) (`No idea how
%% overweening he would be.', `I wonder how tall he is.'); reading, only
%% where an adjective's word follows the question word.
ty_q_degree(C, A) :-
    nonvar(C), C = copula(_, _, _, Pr), nonvar(Pr), Pr = adj([X]), nonvar(X), X = adv(how, A), atom(A).

%% A STATEMENT ASKED OF HOW MUCH OF ITS SUBJECT (since 1.207.0): `how'
%% and a statement whose subject is a part of `much', the subject
%% part(wh(how_much), NP) (`It is hard to tell how much of the story is
%% fact.' q(copula(present, pos, part(wh(how_much), np(story, sg, def,
%% [])), np(fact, sg, mass, [])))).
ty_q_much(C, C0, NP) :-
    nonvar(C), C =.. [F|As], memberchk(F, [clause, copula]),
    ty_q_much_subj(F, As, S, As0, S0), nonvar(S), S = part(W, NP), nonvar(W), W = wh(how_much),
    S0 = part(much, NP), C0 =.. [F|As0].

ty_q_much_subj(clause, [V, T, P, S|R], S, [V, T, P, S0|R], S0).
ty_q_much_subj(copula, [T, P, S|R], S, [T, P, S0|R], S0).

ty_q_much_statement(L, C) -->
    ty_here(S0),
    { (   var(C)
      ->  nonvar(S0), S0 = [HW, much|_], ty_wh_word(L, how, [HW])
      ;   true
      ) },
    ty_wh_words(L, how),
    (   { var(C) }
    ->  ty_subord_statement(L, C0),
        { nonvar(C0), C0 =.. [F|As0], memberchk(F, [clause, copula]),
          ty_q_much_subj(F, As, S, As0, Sb), nonvar(Sb), Sb = part(much, NP),
          S = part(wh(how_much), NP), C =.. [F|As] }
    ;   { ty_q_much(C, C0, _) },
        ty_subord_statement(L, C0)
    ).

ty_q_degree_statement(L, C) -->
    ty_here(S0),
    { (   var(C)
      ->  nonvar(S0), S0 = [HW, AW|_], atom(HW), atom(AW), ty_wh_word(L, how, [HW]), ty_word_class(L, adjective, AW),
          C = copula(_, _, S, adj([adv(how, A)]))
      ;   ty_q_degree(C, A), C = copula(_, _, S, _)
      ),
      ty_order_at(L, copula, O0),
      ty_copula_neg_order(L, C, O0, O1),
      ty_verb_final(L, c, O1, O2),
      ty_copula_split(L, C, O2, O3),
      once(select(p, O3, Order)) },
    ty_wh_words(L, how),
    ty_adjs(L, [A], _),
    { atom(A) },
    ty_copula_parts(Order, L, C, _, _),
    { nonvar(S), S \= wh(_) }.

%% A statement whose question word is its first adjunct (since 1.164.0):
%% the word first, then the statement (`He wondered why everything bad
%% happened to him.' q(clause(happen, past, pos, ..., [wh(why), ...])),
%% `One paper described how Edward was neglecting his mother.').
%% Reading, the word is asked of '$ty_whadj'/3, the adjunct question words
%% by their first word, made at load: the rows asked at each question
%% object cost the English round trips 10 inferences each.
ty_q_adj_wh(C, K) :- nonvar(C), C = clause(_, _, _, _, _, Js), nonvar(Js), Js = [W|_], nonvar(W), W = wh(K), atom(K).

ty_q_adj_statement(L, C) -->
    { C = clause(V, T, P, S, O, [wh(K)|Js]), C0 = clause(V, T, P, S, O, Js) },
    ty_here(S0),
    { var(K) -> nonvar(S0), S0 = [W1|_], atom(W1), '$ty_whadj'(W1, L, K) ; true },
    ty_wh_words(L, K),
    ty_subord_statement(L, C0),
    { ty_wh_count(C0, yes_no) }.

ty_inside_first(adj([X|_]), M) :- nonvar(X), X = adv(M, _), atom(M).
ty_inside_first(adv(M, _), M) :- atom(M).

%% The chance: the first run of a copula's two words with an adverb's word
%% between them, the adverb put after them, in the words as written too.
ty_cins_chance(L, Written, Lowered, Written1, Lowered1) :-
    '$ty_cmid'(_, _, L),
    append(F, [A, X, B|R], Lowered), '$ty_cmid'(A, B, L), atom(X), once(ty_adverb(L, _, X)), !,
    append(F, [A, B, X|R], Lowered1),
    length(F, N), length(FW, N), append(FW, [AW, XW, BW|RW], Written),
    append(FW, [AW, BW, XW|RW], Written1).

%% The writer's move: the first run of the two words and the adverb, the
%% adverb put between them. An adverb of the clause's verb ('$v', since
%% 1.166.0): see ty_vins_mark/3.
ty_cins_move('$v', _, X, Ts0, Ts, w(Mood, L, IR0, Topics, Massr)) :- !,
    (   IR0 = clause(V, T, pos, Sb, O, [adv(M)|_]), Sb \== none,
        ty_adverb(L, M, X),
        (   Sb = pron(3, sg, zero)
        ->  T == past, nonvar(O), O = that(_), Z = on
        ;   ty_adjective_list(L, inside, Ms), memberchk(M, Ms) -> Z = off
        ;   nonvar(O), O = that(_), Z = off
        ),
        ty_vins_at(L, V, T, Sb, X, Ts0, Ts1),
        b_setval('$ty_zadv', Z),
        ( ty_reads_as(Mood, L, IR0, Ts1, Topics, Massr) -> R = yes ; R = no ),
        b_setval('$ty_zadv', off),
        R == yes
    ->  Ts = Ts1
    ;   Ts = Ts0
    ).
ty_cins_move(A, B, X, Ts0, Ts, _) :-
    (   append(F, [A, B, X|R], Ts0) -> append(F, [A, X, B|R], Ts) ; Ts = Ts0 ).

%% AN ADVERB OF THE CLAUSE'S VERB WRITTEN INSIDE THE VERB'S WORDS (since
%% 1.166.0), in a language whose adverbs stand there (ty_adverb_inside/1):
%% the first adjunct of a statement's clause that is an adverb of the
%% template's ty_adjective_list(L, inside, Words) row, written after the
%% object with the other adjuncts, is moved before a verb of one word or
%% after the first of a verb's words (`He could never refuse a dare.', `He
%% never refused a dare.', `They have never coexisted.', where `He could
%% refuse a dare never.' was written), where the words read back as the IR
%% (ty_vg_adverb/10 reads it so, as the clause's first adjunct); and any
%% adverb of a clause whose object is a clause, which after the clause
%% reads as the clause's own (`He secretly hoped that she would change
%% her mind.', where `He hoped that she would change her mind secretly.'
%% was written), with no subject too, read back as its chance reads it
%% ('$ty_zadv', ty_zadv_chance/2: `Further stated that he would not
%% cooperate with them.'). An adverb of a past clause with no subject and
%% any other object stays after it: the IR does not say where the adverb
%% stood, and moved, `Took the joke well.' was written `Well took the
%% joke.' (and `Glanced away.' `Away glanced.'), where `Highly influenced
%% by his teacher.' is now written `Influenced highly by his teacher.'. The first adverb written marks the sentence ('$ty_cins_w',
%% m('$v', '$v', Word)), so a sentence with none asks nothing more: asked
%% of every clause written, the bench's English cost more inferences.
ty_vins_mark(L, _, W) :-
    (   nb_current('$ty_cins_w', none), ty_adverb_inside(L)
    ->  b_setval('$ty_cins_w', m('$v', '$v', W))
    ;   true
    ).

%% The tokens with the adverb X moved: the verb's words' first run, X the
%% first after them.
ty_vins_at(L, V, T, Sb, X, Ts0, Ts) :-
    ty_subject_number(Sb, N),
    once(ty_verb_form(L, V, T, N, pos, VW)), VW = [A|R],
    append(F, Rest0, Ts0), append(VW, After0, Rest0), !,
    append(B1, [X|B2], After0), !,
    append(B1, B2, After),
    (   R == []
    ->  append(F, [X, A|After], Ts)
    ;   append(R, After, RA), append(F, [A, X|RA], Ts)
    ).

%% Reading, no clause whose object is a noun phrase of measure and whose
%% first adjunct a measure's adverb (since 1.159.0), asked of the plain
%% pass's reading: `He lives a mile away.' is the time's chance's
%% meas(away, ...), never an object `a mile' and the adverb (a test after
%% every object read cost each language's bench 23 040 to 47 594
%% inferences, and a negation of a test 6 528).
ty_meas_ok(clause(_, _, _, _, O, [J|_]), L) :-
    nonvar(J), J = adv(M), atom(M),
    nonvar(O), O = np(N, _, D, _), D \== def, D \== mass,
    ty_measure_adverb(L, Ms), memberchk(M, Ms), ty_meas_noun(L, N), !,
    fail.
ty_meas_ok(_, _).

%% A TIME PHRASE OF `EVERY' OR `EACH' (since 1.174.0) is no second object
%% and no object's complement (ty_object//4): `He read the book every
%% night.' and `They held a meeting every month.' are read as a time
%% ('$ty_time', ty_time_chance/2), not the night read to the book or the
%% meeting held to be a month.
ty_time_pred(P, L) :-
    nonvar(P), ( P = np(N, _, D, _) -> true ; P = np_pp(H, _), nonvar(H), H = np(N, _, D, _) ),
    memberchk(D, [every, each]), ty_noun_of(L, time, N).

ty_meas_noun(L, N) :- ( ty_noun_of(L, time, N) -> true ; ty_noun_of(L, measure, N) ).

%% A bare infinitive's (since 1.142.0): the infinitive with its mark put
%% before the words, and a known object.
ty_bare_infinitive(L, V, O, Js, S0, S) :-
    once(ty_tense_form(L, infinitive, _, pos, [I|_])), atom(I),
    ty_infinitive(L, V, O, Js, [I|S0], S).

ty_known_np(NP) :-
    nonvar(NP),
    (   NP = pron(_, _, _) -> true
    ;   NP = name(_) -> true
    ;   NP = of(_, NP1) -> nonvar(NP1), NP1 = np(_, _, def, _)
    ;   NP = np(_, _, D, _), memberchk(D, [def, this, that])
    ).

%% Two objects, the second no bare noun after a noun's (`He got an
%% estimate from the car repair shop.' is one compound noun, `a limited
%% edition of Bach recordings' one after `of'; after a pronoun or a name
%% it may be: `Wished him luck.') and no `a' with a unit (`three square
%% meals a day' is a rate, lexicon/unit.txt); the first no noun with a
%% relative clause, which would end before the second (`The professor
%% wrote the text that he assigned students to buy.'), nor (since 1.119.0)
%% a bare noun alone (`She denied being an egghead.'), nor (since 1.142.0)
%% one with adjectives (`He did complicated pen-and-ink drawings.').
ty_io_ok(IO, DO) :-
    \+ ( nonvar(IO), IO = rel(_, _) ),
    \+ ( nonvar(IO), IO = np(_, sg, mass, _) ),
    \+ ( nonvar(DO), DO = np(_, Num, D, As), As == [],
         ( D == mass ; D == indef, Num == pl ),
         \+ ( nonvar(IO), ( IO = pron(_, _, _) ; IO = name(_) ) ) ),
    \+ ( nonvar(DO), DO = np(N, sg, indef, As2), As2 == [], atom(N),
         ty_lex_base_read(unit), '$ty_lexw'(unit, N) ).

%% An object's complement: a copula's predicate that is an adjective's or
%% a noun phrase's, never an adposition phrase (`She made a graceful
%% entree into the ballroom.' is no entree in the ballroom). Reading, a
%% complement of one word that is a noun's too, after an object that is no
%% pronoun, is one of the common adjectives (lexicon/adj.txt: `They
%% painted the house red.'), else the two words may be one compound noun,
%% which a later pass reads (ty_nn_passes/3: `He kept the title in the
%% glove compartment.', `She made a copy of the designer dress.').
ty_ocomp_pred(L, NP, Pred) -->
    ty_here(S0),
    ty_predicate(L, Pred, _),
    ty_here(S),
    { Pred \= pp(_, _), Pred \= wh(_), Pred \= rel(_, _), Pred \= adv(_, _), Pred \= that(_),
      (   nonvar(S0), S0 = [W|S1], S1 == S, atom(W),
          NP \== none, \+ ( nonvar(NP), NP = pron(_, _, _) ),
          ty_word_class(L, noun, W)
      ->  ty_lex_base_read(adj), once('$ty_lexw'(adj, W))
      ;   true
      ) }.

%% The words a verb says before its infinitive object (since 1.97.0:
%% Spanish `Empieza a correr.'), none where ty_infinitive_after/3 says none.
ty_infinitive_words(L, V) -->
    { ty_infinitive_after(L, V, Ws) -> true ; Ws = [] },
    ty_tokens(Ws).

%% AN INFINITIVE AS A VERB'S OBJECT (since 1.95.0: `He tried to catch her
%% eye.' is clause(try, past, pos, pron(3, sg, m), inf(catch, of(pron(3,
%% sg, f), np(eye, sg, def, [])))): of a verb ty_verb_list(L, infinitive,
%% Base) names (English: WordNet's `Somebody ----s to INFINITIVE',
%% lexicon/vinf.txt, and the hand template's list), the clause of its
%% verb, object and adjuncts in the infinitive (ty_tense_form/5: English
%% [to, form(present, pl)]), whose subject no words say: `$ty_command'
%% holds i(Clause) while it is read or written, as it holds a command's
%% (ty_command_subject/1), and only that clause takes the tense
%% (ty_imperative_ok/1). Tried after a noun phrase and a complement, where
%% the next words are an infinitive's mark (ty_infinitive_mark/2). The
%% infinitive's subject is the clause's own subject at level 2.
ty_infinitive_ahead(L, S0, S0) :-
    (   var(S0) -> true
    ;   ty_infinitive_mark(L, Ws)
    ->  (   append(Ws, _, S0) -> true
        ;   ty_phrase_negation(L, Ns), append(Ns, S1, S0), append(Ws, _, S1)
        )
    ;   \+ nb_current('$ty_pinf', f(no))
    ).

%% Where a subordinate clause's verb is last (ty_verb_last(L, rel)), so is
%% an infinitive's, never split at its first word (since 1.97.0: German
%% `Der Junge versucht den Hund zu sehen.').
%% A GERUND (since 1.137.0): ger(Verb, Object, Adjuncts), the clause of
%% its verb in the tense gerund (ty_tense_form/5: English [ing], the verb's
%% form in -ing), whose subject no words say, as an infinitive's: a
%% subject (ty_role//4: `Grading papers is a thankless task.') and a
%% phrase alone (`Doing a brisk business.'). Reading, only where the first
%% word ends as a form in -ing does ('$ty_ger_made'/1, ty_ger_ahead//1).
%% THE COPULA'S GERUND (since 1.158.0): ger(be, Predicate, []), the copula
%% of no subject in the tense gerund (ty_copula/6: English [being]) and its
%% predicate, wherever a gerund stands (`It is possible to be outspoken
%% without being rude.', `In spite of her love of reading she denied being
%% an egghead.'), read only where its word comes first.
%% THE PASSIVE GERUND (since 1.159.0): ger(pass(Verb), none, Adjuncts), the
%% passive of no subject in the tense pass(gerund) (ty_tense_form/5:
%% English [being, participle]), read after the copula's gerund where the
%% same word comes first (`Peeved about being left out.'; `being seen'
%% stays the copula and the adjective `seen', as `was killed' does), and
%% in its place where the copula's predicate is one adjective that is a
%% verb's participle with an adposition phrase, or bare before an
%% adposition's words (`Suffered the ignominy of being sent to prison.'
%% ger(pass(send), none, [pp(to, ...)]): the copula left the phrase to the
%% clause, or made it the adjective's, sent to prison). A passive gerund
%% leaves no adposition's words after it: `He hates being seen by the
%% guard.' is the gerund's agent, `of being sent to prison' its place.
ty_gerund(L, be, P, []) -->
    ty_here(S0),
    { '$ty_ger_be'(L, W), ( var(S0) -> true ; S0 = [W|_] ),
      C = copula(gerund, pos, pron(3, sg, zero), P),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', g(C)) },
    (   { ty_verb_last(L, rel) } -> ty_sub(ty_copula_clause(L, C)) ; ty_copula_clause(L, C) ),
    ty_here(S1),
    { \+ ty_ger_part_pp(L, P, S1), b_setval('$ty_command', X0) }.
ty_gerund(L, pass(V), none, Js) -->
    { '$ty_pass_made'(L) },
    ty_here(S0),
    { '$ty_ger_be'(L, W), ( var(S0) -> true ; S0 = [W|_] ),
      C = clause(V, pass(gerund), pos, pron(3, sg, zero), none, Js),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', g(C)) },
    (   { ty_verb_last(L, rel) } -> ty_sub(ty_passive(L, C)) ; ty_passive(L, C) ),
    ty_here(S2),
    { ( var(S2) -> true ; S2 = [W2|_] -> \+ once(ty_adposition(L, _, [W2|_])) ; true ),
      b_setval('$ty_command', X0) }.
ty_gerund(L, V, O, Js) -->
    { V \== be, \+ ( nonvar(V), V = pass(_) ) },
    ty_inf_neg(L, Js, Js1),
    { C = clause(V, gerund, pos, pron(3, sg, zero), O, Js1),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', g(C)) },
    (   { ty_verb_last(L, rel) } -> ty_sub(ty_clause(L, C)) ; ty_clause(L, C) ),
    { b_setval('$ty_command', X0) }.

%% Reading, a copula's gerund of one participle with an adposition phrase,
%% or bare before one (since 1.159.0).
ty_ger_part_pp(L, adj([A0]), S) :-
    nonvar(S),
    (   atom(A0) -> A = A0, S = [W1|_], once(ty_adposition(L, _, [W1|_]))
    ;   nonvar(A0), A0 = ap(A, X), atom(A), nonvar(X), X = pp(_, _)
    ),
    once(( ty_adjective(L, A, _, _, W), ty_participle_word(L, _, W) )).

%% A GERUND THAT TAKES ITS OWN WORDS FIRST (since 1.138.0), an
%% adposition's: reading, its readings that leave the fewest words come
%% first, so `for getting into trouble' is the gerund's adposition phrase,
%% not the clause's (the first reading left `into trouble' to the clause).
%% Each length is read again, so what a reading sets stays set. An object's
%% and a possessor's gerund takes its first reading: a verb's adjuncts
%% follow its object (`He learned drawing from his father.'), and `gave a
%% richness of coloring to that side of the room' gives to the side.
ty_ger_long(L, V, O, Js, S0, S) :-
    (   var(S0)
    ->  ty_gerund(L, V, O, Js, S0, S)
    ;   findall(N, ( ty_gerund(L, _, _, _, S0, S1), length(S1, N) ), Ns0),
        sort(Ns0, Ns),
        member(N, Ns),
        ty_gerund(L, V, O, Js, S0, S),
        length(S, N)
    ).

ty_ger_first(S0, S0) :-
    (   var(S0) -> true ; nb_current('$ty_words', W), S0 == W ).

%% Since 1.167.0 an adverb's word may stand before the form in -ing, the
%% gerund's first adjunct (`He was on trial for allegedly murdering his
%% wife.' ger(murder, ..., [adv(allegedly)])).
ty_ger_ahead(L, S0, S0) :-
    (   var(S0) -> '$ty_ger_made'(L)
    ;   nb_current('$ty_ger', on), S0 = [W|R], atom(W),
        (   atom_concat(_, ing, W) -> true
        ;   '$ty_infm1'(W, L, _) -> true
        ;   R = [W2|_], atom(W2), atom_concat(_, ing, W2), ( '$ty_avw'(W, L) -> true ; ty_phrase_negation(L, [W]) )
        )
    ).

%% THE COPULA'S INFINITIVE (since 1.137.0): inf(be, Predicate), the
%% copula of no subject in the tense infinitive (ty_copula/6: English [to,
%% be]) and its predicate, wherever an infinitive stands: `Migrants are
%% likely to be poor.', `It turned out to be a trojan horse.', `To be of
%% any use.'. Tried after a verb's infinitive.
ty_infinitive(L, be, P, Js) -->
    ty_inf_neg(L, Js, Js1),
    { Js1 = [], '$ty_inf_be'(L),
      C = copula(infinitive, pos, pron(3, sg, zero), P),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', i(C)) },
    (   { ty_verb_last(L, rel) } -> ty_sub(ty_copula_clause(L, C)) ; ty_copula_clause(L, C) ),
    ty_infinitive_end(L),
    { b_setval('$ty_command', X0) }.
ty_infinitive(L, V, O, Js) -->
    ty_inf_neg(L, Js, Js1),
    { C = clause(V, infinitive, pos, pron(3, sg, zero), O, Js1),
      ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', i(C)) },
    (   { ty_verb_last(L, rel) } -> ty_sub(ty_clause(L, C)) ; ty_clause(L, C) ),
    ty_infinitive_end(L),
    { b_setval('$ty_command', X0) }.

%% AN INFINITIVE OR A GERUND DENIED (since 1.168.0): the template's
%% ty_phrase_negation(L, Words) before it, its adjuncts' first item neg
%% (`He tried not to laugh.' inf(laugh, none, [neg]), `A convenient excuse
%% for not going.' ger(go, none, [neg]), `It is inconvenient not to have a
%% telephone in the kitchen.'). Reading, the words are taken where they
%% stand before it; writing, an adjuncts' list whose first item is neg.
ty_inf_neg(L, Js, Js1, S0, S) :-
    (   nonvar(Js)
    ->  (   Js = [N|Js2], N == neg
        ->  Js1 = Js2, ty_phrase_negation(L, Ws), append(Ws, S, S0)
        ;   Js1 = Js, S = S0
        )
    ;   nonvar(S0), S0 = [W|_], atom(W), ty_phrase_negation(L, Ws), append(Ws, S1, S0), S1 = [W1|_], atom(W1)
    ->  Js = [neg|Js1], S = S1
    ;   Js1 = Js, S = S0
    ).

%% An infinitive's clause takes the adjuncts after it (since 1.96.0): read,
%% it ends where no adposition or adverb follows, so `He had to sell his
%% car at a considerable sacrifice.' sells at a sacrifice, and `He tried to
%% find out by indirection.' finds out so. Since 1.160.0 it may end before
%% the word of the subordinator whose clause is read after the statement
%% ('$ty_subw', ty_sentence//2's sub): `She has been able to live
%% comfortably since her husband died.', `since' an adposition too.
ty_infinitive_end(L, S, S) :-
    (   var(S) -> true
    ;   \+ ( S = [W|_], atom(W),
             (   ty_word_class(L, adposition, W) -> \+ nb_current('$ty_subw', W)
             ;   ty_word_class(L, adverb, W)
             ) )
    ).

%% The head of an object whose relative clause stands after the verb
%% (ty_extraposed//5): its noun phrase in the linked form a relative clause
%% asks for, with its marks or in its complement. X carries the head and
%% its features to the clause's tail.
ty_object_head(L, V, rel(NP, Cl), plain, x(NP, F, Cl)) -->
    { \+ ( nonvar(V), ty_complement(L, V, _), \+ nb_current('$ty_lenient', yes) ) },
    ty_marked_np(L, o, NP, F, r).
ty_object_head(L, V, rel(NP, Cl), comp(Ws), x(NP, F, Cl)) -->
    { ty_complement_words(L, V, Ws) },
    ty_comp_phrase(L, Ws, head(NP, F)).

ty_complement_words(L, V, Ws) :-
    (   nonvar(V)
    ->  ty_complement(L, V, Ws)
    ;   setof(Ws0, V0^ty_complement(L, V0, Ws0), Wss),
        member(Ws, Wss)
    ).

%% The complement: its adposition and its noun phrase in the pp level's
%% order. A question word stands for the noun phrase; so does a relative
%% clause's gap, as ty_gap/3 says (ty_gap_words//3): the adposition stays
%% behind (English `the girl that the boy thinks about'), moves into the
%% marker (Spanish `la niña en la que el niño piensa'), or stays with a
%% pronoun (Persian `دختری که پسر به او فکر می‌کند').
ty_comp_phrase(L, Ws, O) -->
    { ty_order_at(L, pp, Order) },
    ty_comp_parts(Order, L, Ws, O).

ty_comp_parts([], _, _, _) --> [].
ty_comp_parts([P|Ps], L, Ws, O) --> ty_comp_part(P, L, Ws, O), ty_comp_parts(Ps, L, Ws, O).

ty_comp_part(p, L, Ws, O) -->
    (   { ty_gap_moved_from(O, AWs) }
    ->  { AWs = Ws }
    ;   ty_tokens(Ws)
    ),
    { ty_case_after_words(L, Ws) }.
ty_comp_part(x, L, _, O) --> ty_comp_np(L, O).

ty_comp_np(L, W) --> { nonvar(W), W = wh(M) }, ty_wh_words(L, M, tonic).
ty_comp_np(L, G) --> { nonvar(G), G = gap(_, F, R), R = r(c(_), _) }, ty_gap_words(L, F, R).
ty_comp_np(L, H) --> { nonvar(H), H = head(NP, F) }, ty_np(L, NP, F, r).
ty_comp_np(L, NP) --> ty_np_phrase(L, NP, _).

ty_tokens([]) --> [].
ty_tokens([W|Ws]) --> [W], ty_tokens(Ws).
ty_tokens('$qp_tail', S, S) :- ty_qp_tail_ok(S).

%% Whether a complement's adposition moves with a question word to the
%% front (`¿En qué piensa el niño?') or stays (`What does the boy think
%% about?'); moves where the template says nothing.
ty_comp_rule(L, Rule) :-
    (   ty_complement_wh(L, R) -> Rule = R ; Rule = moves ).

%% The object as read, against the verb; in a repair, a plain object
%% where the verb takes a complement is a fault (`The boy looks the dog.'
%% is `The boy looks at the dog.'). With no object, an adjunct with the
%% verb's own adposition is the complement and not an adjunct: `El niño
%% piensa en la casa.' is about the house.
ty_object_ok(L, clause(V, _, _, _, O, Js), How) :-
    (   var(How)
    ->  \+ ( O == none, ty_complement(L, V, Ws),
             ty_js_items(Js, Items), member(pp(M, _), Items), ty_adposition(L, M, Ws) )
    ;   How = comp(Ws)
    ->  ty_complement(L, V, Ws)
    ;   How == that
    ->  true
    ;   How == sc, nonvar(O), O = sc(P), nonvar(P), P = adj(_)
    ->  true
    ;   ty_complement(L, V, Ws)
    ->  nb_current('$ty_lenient', yes), ty_fault(complement(missing, Ws))
    ;   true
    ),
    (   '$ty_inf_made'(L)
    ->  ( nb_current('$ty_pinf', f(yes)) -> ty_purpose_ok(L, V, O, Js) ; true )
    ;   true
    ).

%% The adjuncts: adposition phrases and adverbs, in the IR's order.
ty_adjuncts(_, []) --> [].
ty_adjuncts(L, [J|Js]) --> ty_adjunct_item(L, J), ty_adjuncts(L, Js).
ty_adjuncts(L, Gapped) -->
    { nonvar(Gapped), Gapped = gapped(Prep, X, G, Js) },
    ty_adjuncts_gapped(L, Prep, X, G, Js, no).

%% The IR's adjuncts of a clause's list, gapped or not.
ty_js_items(Js, Items) :- ( nonvar(Js), Js = gapped(_, _, _, Items) -> true ; Items = Js ).

%% The adjuncts with a relative clause's gap in one of them, once. A gap
%% that writes nothing (its adposition moved into the marker) stands first,
%% so a sentence is one reading: `la casa en la que el perro duerme hoy' is
%% [pp(in, gap), adv(today)].
ty_adjuncts_gapped(_, _, _, _, [], yes) --> [].
ty_adjuncts_gapped(L, Prep, X, G, [pp(Prep, X)|Js], no) -->
    ty_pp(L, Prep, G),
    ty_adjuncts_gapped(L, Prep, X, G, Js, yes).
ty_adjuncts_gapped(L, Prep, X, G, [J|Js], Taken) -->
    { \+ ( Taken == no, ty_gap_moved_from(G, _) ) },
    ty_adjunct_item(L, J),
    ty_adjuncts_gapped(L, Prep, X, G, Js, Taken).

%% Reading, no adverb of `have' with no object whose word is a verb's
%% participle (since 1.166.0, ty_adjunct_item//2): `They have left.' is
%% the perfect of leave, never have and the adverb `left'.
ty_have_participle(L, W, S) :-
    nonvar(S), nb_current('$ty_jv', V/O), V == have, O == none,
    once(ty_participle_word(L, _, W)).

%% AN INFINITIVE OF PURPOSE (since 1.96.0) is an adjunct, inf(Verb, Object[,
%% Adjuncts]), its subject the clause's at level 2: `He used pressure to
%% stop the bleeding.'; with the words ty_purpose_mark/2 gives before it,
%% read before an adposition phrase (`in order to cause a shakeout' is no
%% `in order' and a purpose), and written with none. A clause whose verb
%% may take an infinitive as its object takes none of purpose with no
%% object (ty_purpose_ok/4): `He tried to catch her eye.' is the object.
ty_adjunct_item(L, inf(V, O, Js), S0, S) :-
    ty_purpose_mark(L, [W|Ws]),
    ( nonvar(S0) -> true ; \+ ty_purpose_bare(L) ),
    S0 = [W|S2], append(Ws, S1, S2),
    ty_infinitive_ahead(L, S1, S1),
    ty_infinitive(L, V, O, Js, S1, S).
ty_adjunct_item(L, pp(Prep, NP)) --> ty_pp(L, Prep, NP), { ( '$ty_padv'(Prep, L) -> ty_padv_ok(L, Prep), \+ ty_padv_inner(NP) ; true ) }.
%% AN ADJECTIVE PHRASE AFTER `AS' AS AN ADJUNCT (since 1.206.0), pp(as,
%% adj(As)): the adposition's word and an adjective's word first, the
%% adjective's phrase after it (`Certified as unfit for army service.'
%% pp(as, adj([ap(unfit, pp(for, ...))])), `He was regarded as unfit.'),
%% an adjective with its adposition phrase tried first; not before a
%% second `as' (an equative's `as tall as'), and no adjective whose phrase
%% is the second `as' (`as well as the body' is no `well' as the body); a
%% list of one adjective at least (the first measure read `as long as' as
%% pp(as, adj([])) and the adverb `long').
ty_adjunct_item(L, pp(as, adj(As)), S0, S) :-
    ty_adposition(L, as, [AW]),
    (   var(S0) -> true
    ;   S0 = [AW, W|S2], atom(W), ty_word_class(L, adjective, W),
        \+ memberchk(AW, S2)
    ),
    S0 = [AW|S1],
    (   var(As) -> ( As = [ap(_, pp(_, _))] ; true ) ; true ),
    ty_adjs(L, As, _, S1, S),
    As = [_|_],
    \+ ( member(ap(_, pp(P, _)), As), P == as ),
    \+ ( nonvar(S), S = [AW|_] ).
%% A NOUN PHRASE OF TIME AS AN ADJUNCT (since 1.140.0), time(NP): a noun of
%% the template's time list (ty_noun_list(L, time, Nouns)) with `all',
%% `every', `each', `this' or `that', or with no article after `last' or
%% `next': `He painted all day.', `She topped her class every year.', `The
%% plant sprouted early this year.', `The Japanese were active last week.'
%% A NOUN PHRASE OF MEASURE BEFORE AN ADVERB (since 1.159.0), meas(Adverb,
%% NP): an adverb of the template's ty_measure_adverb/2 row after a noun
%% phrase of a noun of time or distance with an article or a number, read
%% in the time's chance where such an adverb is among the words ('$ty_meas'
%% on): `The explosion was heard a mile away.' meas(away, np(mile, sg,
%% indef, [])), `It happened two years ago.', and first (`Three nights
%% later he collapsed.'). Inside the reader and the writer it is
%% time(meas(Adverb, NP)) (ty_ir_map/3), read by the time's clause: a
%% clause of its own was tried at every adjunct place a reading reads,
%% 11 968 to 29 760 inferences of each language's bench, and one clause
%% for both whose head took any item was tried at every adjunct written.
ty_adjunct_item(L, time(NP)) --> { '$ty_time_made'(L), nb_current('$ty_time', on) }, ty_time_item(L, NP).
ty_adjunct_item(L, W) --> { nonvar(W), W = wh(M), ty_wh_adjunct(M) }, ty_wh_words(L, M).
%% AN ADVERB OF THE CLAUSE'S END (since 1.211.0): a word of the template's
%% ty_adjective_list(L, end_adverb, Words) row, an adposition's word too,
%% is an adverb where nothing comes after it but the end or a comma
%% (English `before': `With the cross of Jesus marching on before.'
%% adv(before)); before a noun phrase it stays the adposition.
ty_adjunct_item(L, adv(M)) -->
    [M], { atom(M), '$ty_end_adv'(M, L) },
    ty_here(S), { var(S) -> true ; S == [] -> true ; S = [','|_] }.
ty_adjunct_item(L, adv(M)) --> [W], { ty_adverb(L, M, W), ( '$ty_padv'(W, L) -> ty_padv_adverb_ok(L, W) ; true ), \+ ty_grade_only(L, W) }, ty_here(S), { \+ ty_link_adjective(L, W, S), \+ ty_have_participle(L, W, S) }, ty_meant(L, adverb(M), [W]),
    { var(S) -> ty_vins_mark(L, M, W), ( ( ty_cmp_adverb(L, M) ; ty_cmp_own(L, M) ) -> b_setval('$ty_than_ok', yes) ; true )
    ; S = [TW|_], atom(TW), ty_adposition(L, than, [TW]), ty_cmp_adverb(L, M) -> b_setval('$ty_than_ok', yes)
    ; S = [TW|S1], atom(TW), ty_cmp_own(L, M), ty_adposition(L, than, [TW]), ty_than_clause_ahead(L, S1) -> b_setval('$ty_than_ok', yes)
    ; true
    }.

%% ADVERBS JOINED (since 1.61.0): adv(and(Ms)), adv(or(Ms)) (`politically
%% and economically'), written `A, B and C'; since 1.134.0 adv(but([A, B]))
%% (`gradually but imperceptibly').
ty_adjunct_item(L, adv(C)) -->
    ty_coord_here,
    { ty_coord_adj_slot(C, K, Ms) },
    ty_coord_ahead(L, K),
    ty_adv_items(L, K, Ms).

ty_adjunct_item(L, inf(V, O, Js)) -->
    { '$ty_inf_made'(L) },
    ty_flag_allows('$ty_pinf'),
    { ty_purpose_bare(L) },
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, O, Js),
    { ty_inf_not_noun(L, V, O, Js) }.

%% A COMPARATIVE ADVERB (since 1.168.0) takes `than' after it as an
%% adjunct of its own ('$ty_than_ok' set for it): an irregular
%% comparative (`better'), or the first row's comparative of one word of
%% an adjective's word (`earlier', `faster', `harder': `He came earlier
%% than we expected.' [adv(earlier), pp(than, cl(...))]). Not a
%% ty_comparative/4 row's own adverb: `more than' before a noun phrase is
%% the object's (`They offer more than one hundred channels.').
ty_cmp_adverb(L, M) :-
    atom(M),
    (   ty_irregular_comparative(L, _, M) -> true
    ;   sub_atom(M, _, 2, 0, CT), '$ty_cmp_end'(CT, L),
        once(ty_comparative(L, C, _, _)), once(ty_cmp_word(L, C, _, M))
    ).

%% THE COMPARATIVE'S OWN ADVERB BEFORE A CLAUSE OF `THAN' (since 1.193.0):
%% `more' and `less' as a clause's adverb take `than' where a clause
%% follows it to the words' end or a comma (`He drank more than she did.'
%% [adv(more), pp(than, cl(echo(...)))], `We export less than we
%% import.'), and where the words are no noun phrase to that end: before
%% a noun phrase `more than' stays the object's (`They offer more than one
%% hundred channels.', not `one hundred' that `channels'), and where the
%% clause's subject is a pronoun, a name or a definite noun phrase (`The
%% strike lasted more than a month before it was settled.' is no `a month
%% before it' that was settled). Writing, the IR says which.
ty_cmp_own(L, M) :- atom(M), M \== most, once(ty_comparative(L, M, _, _)).
ty_than_own_subject(C) :-
    (   C = echo(_) -> true
    ;   ( C = clause(_, _, _, S, _, _) -> true ; C = copula(_, _, S, _) ),
        nonvar(S),
        (   S = pron(_, _, _) -> true
        ;   S = name(_) -> true
        ;   S = of(_, _) -> true
        ;   S = np(_, _, D, _), memberchk(D, [def, this, that, these, those])
        )
    ).
ty_than_clause_ahead(L, S0) :-
    \+ \+ ( phrase(ty_than_clause(L, C), S0, S), ( S == [] -> true ; S = [','|_] ), ty_than_own_subject(C) ),
    \+ \+ ( b_setval('$ty_pagain', none), \+ ( phrase(ty_np_phrase(L, _, _), S0, S2), ( S2 == [] -> true ; S2 = [','|_] ) ) ).

%% AN ADJECTIVE'S WORD AFTER A LINKING VERB (since 1.162.0): after a verb of
%% ty_verb_list(L, linking_adjective, Base) with no object, a word that is
%% an adjective's and an adverb's (no particle) is no adverb of the clause,
%% so the complement reads it (`The movie seemed new.' clause(seem, past,
%% pos, np(movie, sg, def, []), sc(adj([new]))), `The exam looked
%% deceptively easy.', `Prices remained flat.'); through 1.161.0 it was the
%% adverb, adv(new). Not before a noun's, an adjective's, an adverb's or an
%% adposition's word (`She doesn't feel first-rate today.' reads no object
%% `first-rate today', `She felt right at home.' no complement `right'),
%% nor a grading adjective's (`Feeling only so-so.' no complement `only').
%% A linking verb's complement
%% of adjectives is read where the verb has a complement's adposition too
%% (ty_object_ok/3: `The dog looked sad.', `look at'; `The boy looks the
%% dog.' stays a complement missing).
ty_link_adjective(L, W, S) :-
    nb_current('$ty_jv', V/O), O == none, atom(V), '$ty_scv'(V, L),
    ty_word_class(L, adjective, W), \+ '$ty_particle'(W, L), \+ ty_adjective_of(L, grading, W),
    \+ ( nonvar(S), S = [N|_], atom(N),
         ( member(C, [noun, adjective, adverb]), ty_word_class(L, C, N) -> true ; once(ty_adposition(L, _, [N|_])) ) ),
    ty_verb_of(L, linking_adjective, V).

%% An adverb that only grades (since 1.151.0): a grading adjective's word
%% that is an article's word too (English `much'), no clause's adverb:
%% `He had a drop too much to drink.' is no drink of too and much.
ty_grade_only(L, W) :- ty_word_class(L, article, W), ty_adjective_of(L, grading, W).

%% The first words of a noun phrase of time (since 1.147.0, where a front
%% adjunct may begin: `This time he succeeded.'): an article of all,
%% every, each, this or that, and the adjectives last and next.
ty_time_first(L, W) :- member(D, [all, every, each, this, that]), ty_article(L, D, _, _, W), atom(W).
ty_time_first(L, W) :- member(A, [last, next]), once(ty_adjective(L, A, _, _, W)).

ty_time_np(L, NP) :-
    nonvar(NP),
    (   NP = all(NP1) -> nonvar(NP1), NP1 = np(N, sg, D, []), memberchk(D, [this, that])
    ;   NP = np(N, _, D, As),
        (   memberchk(D, [all, every, each, this, that]) -> ( As == [] -> true ; D == every, As = [C], atom(C), '$ty_count_word'(L, _, C, pl) )
        ;   D == mass, As = [A], memberchk(A, [last, next])
        ;   D == def, As = [O, C], atom(O), atom(C), '$ty_ordcount'(_, L, O), '$ty_count_word'(L, _, C, _)
        ;   D == indef, As == [], NP = np(_, sg, _, _)
        ;   D == one, As == [], NP = np(_, sg, _, _)
        ;   D == indef, As = [G], memberchk(G, [long, short]), NP = np(_, sg, _, _)
        ;   D == indef, As == [several], NP = np(_, pl, _, _)
        ;   D == a_few, As == [], NP = np(_, pl, _, _)
        ;   atom(D), As == [], NP = np(_, pl, _, _), '$ty_count_word'(L, _, D, pl)
        )
    ),
    ty_noun_of(L, time, N).
%% (since 1.177.0 an indefinite singular of time with no adjective, a
%% length of time: `He waited a moment.' time(np(moment, sg, indef, [])),
%% and since 1.201.0 one of `long' or `short', a plural of a number,
%% `many', `a few' or `several': `He waited a long time.', `He waited two
%% hours.', `He practiced several hours every day.'), a time phrase a
%% measure may take before no measure's word (`Her parents had died four
%% years earlier.' is meas(earlier, ...), `He shovelled in the backyard
%% all afternoon long.' a time and an adverb);
%% since 1.198.0 `every' and a number (`every four years'), and the
%% definite article, an ordinal's adjective and a number (`the last few
%% days').

ty_time_item(L, NP) -->
    (   { var(NP) -> true ; NP \= meas(_, _) },
        ty_np_phrase(L, NP, _), { ty_time_np(L, NP) },
        ty_here(S), { \+ ( nonvar(S), S = [W|_], atom(W), '$ty_measw'(W, L, _), ty_time_measurable(NP) ) }
    ;   { var(NP) -> nb_current('$ty_meas', on) ; NP = meas(_, _) }, { NP = meas(M, NP2) },
        ty_meas_item(L, M, NP2),
        { ty_measure_adverb(L, Ms), memberchk(M, Ms) }
    ).

%% A time phrase a measure may take (ty_meas_item//3: no definite article,
%% no mass noun), and of none of the time's own articles: `all afternoon
%% long' stays a time and an adverb.
ty_time_measurable(np(_, _, D, _)) :-
    \+ memberchk(D, [all, every, each, this, that, def, mass]).

ty_meas_item(L, M, NP) -->
    ty_here(S0),
    { ( nonvar(M) -> ty_measure_meaning(L, M) ; true ),
      ( var(S0) -> true ; ty_meas_ahead(L, S0) ) },
    ty_np_phrase(L, NP, _),
    { nonvar(NP), NP = np(N, _, D, _), D \== mass, D \== def, ty_meas_noun(L, N) },
    [W],
    { '$ty_measw'(W, L, M) }.

%% A measure's word right after a word of a noun of time or of measure
%% (since 1.197.0; through 1.196.0 a measure's word anywhere after): with
%% `old', `long' and `high' measure words, the noun phrase asked at every
%% place cost `The new model is a shade better than the old one.' 2.5
%% million inferences more.
ty_meas_ahead(L, S0) :-
    append(_, [NW, X|_], S0), atom(X), '$ty_measw'(X, L, _), atom(NW),
    once(( ( ty_noun(L, N, _, _, NW, _) ; ty_noun(L, N, _, _, _, NW) ), ty_meas_noun(L, N) )), !.

%% An infinitive of purpose or after a noun is more than a verb that is a
%% noun too: `He went to work.' is no going in order to work (the
%% adposition phrase, `to work', is the reading). Nor one whose object is
%% a time phrase of every or each (since 1.175.0, ty_time_pred/2), which
%% the time's chance reads as a time, or that has no object and time
%% adjuncts alone: `He walked to school every morning.' is pp(to,
%% school) and the time, never the infinitive of `school'.
ty_inf_not_noun(L, V, O, Js) :-
    \+ ( O == none, \+ ( member(J, Js), \+ ( nonvar(J), J = time(_) ) ), once(ty_noun(L, V, _, _, _, _)) ),
    \+ ( Js == [], ty_time_pred(O, L), once(ty_noun(L, V, _, _, _, _)) ).

%% A PARTICLE AS AN ADVERB OR AN ADPOSITION (since 1.130.0): a particle's
%% word that is a closed word of the language and has an adverb's row
%% ('$ty_padv'/2: English `up', `down', `out', `off'; not `in', `on',
%% which are adpositions alone) is an adjunct, an adverb or an adposition,
%% only where the clause's verb ('$ty_jv', set where its
%% adjuncts are read, with its object) has no phrasal verb with it: `The
%% music surged up.', `The engine chugged down the street.', `Smoke
%% billowed up into the sky.'; `He gave up.' is give_up, as before, and
%% `Is wrapped up in his family.' the passive of wrap_up. As an adverb it stands only in
%% a clause with no object (`Found himself loaded down with
%% responsibilities.' is none), and as an adposition its noun phrase has
%% an article (ty_pp//3: `The stock market is down today.' is none).
%% Since 1.201.0 the phrasal verb keeps the particle only where the clause
%% has no object: after an object the particle is an adposition still
%% (`An incautious step sent her headlong down the stairs.' pp(down,
%% ...), `She swept the vase off the table.', though send_down and
%% sweep_off are phrasal verbs). `up' is no adposition: as one it doubled
%% the inferences of `The unknown word turned up over and over again in
%% the text.' (past the measure's 4 million) and read `to draw up a list'
%% as `to' before a noun.
ty_padv_ok(L, W) :-
    \+ ( nb_current('$ty_jv', V/O), atom(V), ( var(O) ; O == none ), ty_phrasal(L, _, V, W, _) ).
%% A particle's adposition phrase whose noun phrase ends in a clause of
%% its own (since 1.201.0): the clause set '$ty_jv' to its own verb and
%% object as it was read, so ty_padv_ok/2, asked after the phrase, cannot
%% see the verb the phrase follows, and the particle is no adposition
%% there (`They chipped off bark to mark the trail with blazes.' is
%% chip_off, not chip and `off bark to mark the trail'). Asked only of a
%% particle's phrase: read before every adposition phrase, the clause's
%% flag cost `The setting sun showed the outlined figure of a man
%% standing on the hill.' 192 inferences, past the measure's 4 million.
ty_padv_inner(NP) :-
    nonvar(NP), nb_current('$ty_jv', V/_), atom(V),
    ty_np_inner_verb(NP, V).

ty_np_inner_verb(np_pp(_, inf(V, _)), V).
ty_np_inner_verb(np_pp(_, inf(V, _, _)), V).
ty_np_inner_verb(ger(V, _), V).
ty_np_inner_verb(ger(V, _, _), V).

ty_padv_adverb_ok(L, W) :-
    ty_padv_ok(L, W),
    \+ ( nb_current('$ty_jv', _/O), nonvar(O), O \== none ).

%% A verb whose object may be an infinitive takes no infinitive of purpose
%% with no object, and no `to' with a bare noun that is a verb too: `The
%% culprit started to run.' is the infinitive, inf(run, none), not
%% pp(to, np(run, sg, mass, [])) (since 1.96.0), but after a verb
%% ty_verb_list(L, to_noun, Base) names it is either (`The ball came to
%% rest.'). A passive with no object takes one (since 1.98.0: `A program
%% is needed to create new jobs.').
ty_purpose_ok(L, V, none, Js) :- !,
    (   Js == [] -> true
    ;   nb_current('$ty_pass', on) -> true
    ;   \+ ( is_list(Js), ty_to_infinitive_item(L, V, Js), ty_verb_of(L, infinitive, V) )
    ).
ty_purpose_ok(L, V, O, Js) :-
    \+ ( (   nonvar(O), O = np_pp(_, inf(_, _, _)) -> true
         ;   is_list(Js), memberchk(inf(_, _, _), Js),
             O \= clause(_, _, _, _, _, _), O \= inf(_, _, _)
         ),
         ty_object_infinitive(L, V) ),
    \+ ( is_list(Js), ty_head_noun(O, N), ty_noun_of(L, infinitive, N),
         member(J, Js), ty_noun_inf_item(L, J) ).

%% What after a noun an infinitive may follow is the noun's infinitive: one
%% of purpose, or `to' and a bare noun that is a verb too (`He has the
%% right to vote.').
ty_noun_inf_item(_, inf(_, _, _)) :- !.
ty_noun_inf_item(L, pp(P, NP)) :- ty_to_verb_noun(L, P, NP).

%% An object's head noun: its own, or a possessed one's, or (since 1.117.0)
%% the second of two objects' (`The holiday gave us the opportunity to
%% visit Washington.').
ty_head_noun(np(N, _, _, _), N).
ty_head_noun(of(_, np(N, _, _, _)), N).
ty_head_noun(io(_, DO), N) :- nonvar(DO), ty_head_noun(DO, N).

ty_object_infinitive(L, V) :-
    ty_verb_of(L, object_infinitive, V), \+ ty_verb_of(L, object_purpose, V).

ty_to_infinitive_item(_, _, Js) :- memberchk(inf(_, _, _), Js), !.
ty_to_infinitive_item(L, V, Js) :-
    member(pp(P, NP), Js), ty_to_verb_noun(L, P, NP), !,
    \+ ty_verb_of(L, to_noun, V).

%% `to' and a bare noun that is a verb too, which after a word an
%% infinitive may follow is the infinitive (since 1.96.0).
ty_to_verb_noun(L, P, NP) :-
    P == to, ty_to_bare(NP, W), atom(W), typology_meaning(L, verb, W).

ty_to_bare(np(W, sg, mass, []), W).
ty_to_bare(np_pp(np(W, sg, mass, []), _), W).
%% and with a relative clause of no marker after it (since 1.201.0: `They
%% used to drive the cattle across the open range every spring.' is no
%% drive that the cattle range across).
ty_to_bare(rel(np(W, sg, mass, []), _), W).

ty_adv_one(L, M) --> [W], { ty_adverb(L, M, W) }, ty_meant(L, adverb(M), [W]).

ty_adv_items(L, K, [M|Ms]) --> ty_correlative_words(L, K), ty_adv_one(L, M), ty_adv_rest(L, K, Ms, first).

ty_adv_rest(L, K, [M], At) --> ty_serial_mark(L, At), ty_conjunction_words(L, K), ty_adv_one(L, M).
ty_adv_rest(L, K, [M, N|Ms], _) --> [','], ty_adv_one(L, M), ty_adv_rest(L, K, [N|Ms], later).

%% The question words that stand as an adjunct.
ty_wh_adjunct(where).
ty_wh_adjunct(when).
%% Since 1.164.0: `why' and `how' (`Why did he leave?', `I know how she
%% won.'), where the template has their words.
ty_wh_adjunct(why).
ty_wh_adjunct(how).

%% An adposition phrase: the adposition (p) and its noun phrase (x) in the
%% order the template keeps, a preposition or a postposition.
ty_pp(L, Prep, NP) -->
    { ty_order_at(L, pp, Order) },
    ty_pp_parts(Order, L, Prep, NP),
    { ty_pp_topic_ok(L, Prep, NP),
      ( nb_current('$ty_nn', on) -> \+ ty_pp_infinitive(L, Prep, NP) ; true ),
      ( '$ty_padv'(Prep, L) -> \+ NP = np(_, sg, mass, _) ; true ) }.

%% After the words of an infinitive (ty_infinitive_mark/2, since 1.87.0) a
%% phrase with no article begins with no noun before a noun: `to raise
%% money', `to change society' (asked where those are read or written).
ty_pp_infinitive(L, Prep, NP) :-
    ty_infinitive_mark(L, Ws), ty_adposition(L, Prep, Ws),
    ty_bare_nmod_head(NP).

%% A phrase with no article whose first item is a noun before its noun,
%% its head's where an adposition phrase or a coordination holds it.
ty_bare_nmod_head(NP) :-
    nonvar(NP),
    (   NP = np(_, N, D, [A|_]) -> nonvar(A), A = n(_), ( D == mass ; D == indef, N == pl )
    ;   NP = np_pp(H, _) -> ty_bare_nmod_head(H)
    ;   NP =.. [K, [H|_]], memberchk(K, [and, or, rather]) -> ty_bare_nmod_head(H)
    ).

%% AN ADPOSITION BY ITS NOUN'S TOPIC (ty_adposition_topic/4: French `en' for
%% `in' before a month, `en mars', where it is `dans' else): writing, the
%% words of the noun's topic; reading, either, held to the noun read after
%% them (`$ty_pwords').
ty_pp_words(L, Prep, NP, Ws) :-
    (   '$ty_ptopic'(L)
    ->  (   ty_pp_head(NP, M), nonvar(M)
        ->  ( ty_adposition_topic(L, Prep, T, Ws0), ty_topic(M, T) -> Ws = Ws0 ; ty_adposition(L, Prep, Ws) )
        ;   ( ty_adposition(L, Prep, Ws) ; ty_adposition_topic(L, Prep, _, Ws) )
        ),
        b_setval('$ty_pwords', Ws)
    ;   ty_adposition(L, Prep, Ws)
    ).

ty_pp_topic_ok(L, Prep, NP) :-
    (   '$ty_ptopic'(L), nb_current('$ty_pwords', Ws), Ws \== none
    ->  b_setval('$ty_pwords', none),
        (   ty_pp_head(NP, M), nonvar(M), ty_adposition_topic(L, Prep, T, TWs), ty_topic(M, T)
        ->  Ws == TWs
        ;   ty_adposition(L, Prep, Ws)
        )
    ;   true
    ).

ty_pp_head(NP, M) :-
    (   var(NP) -> true
    ;   NP = np(M, _, _, _) -> true
    ;   NP = rel(H, _) -> ty_pp_head(H, M)
    ;   NP = of(_, H) -> ty_pp_head(H, M)
    ;   NP = np_pp(H, _) -> ty_pp_head(H, M)
    ;   true
    ).

ty_pp_parts([], _, _, _) --> [].
ty_pp_parts([P|Ps], L, Prep, NP) --> ty_pp_part(P, L, Prep, NP), ty_pp_parts(Ps, L, Prep, NP).

ty_pp_part(p, L, Prep, NP) -->
    (   { ty_gap_moved_from(NP, AWs) }
    ->  { ty_adposition(L, Prep, AWs), Prep \== of }
    ;   ty_words(1, 3, Ws, ty_pp_words(L, Prep, NP, Ws)),
        (   { ty_pp_of(Prep) } -> [] ; ty_pp_of_q(Prep, NP) ),
        ty_meant(L, adposition(Prep), Ws),
        { ty_case_after_words(L, Ws) }
    ).

%% `of' before a question (since 1.205.0) where no `of' would be read
%% (the possessive's own, ty_pp_of/1): its object is the question.
ty_pp_of_q(of, NP, S, S) :-
    (   nonvar(NP) -> NP = q(_)
    ;   nonvar(S), S = [W|_], memberchk(W, [what, how, where, when, why, who, whether]), NP = q(_)
    ).
ty_pp_part(x, L, _, G) --> { nonvar(G), G = gap(_, F, R), R = r(j(_), _) }, ty_gap_words(L, F, R).
%% A NOUN PHRASE AND ITS INFINITIVE AFTER `FOR' (since 1.170.0): where the
%% template's ty_adjective_list(L, infinitive_subject, Ps) names the
%% adposition, its object may be an infinitive's clause whose subject is
%% the noun phrase read where an object stands (`The pope must speak ex
%% cathedra for an encyclical to be infallible.' pp(for, clause(be,
%% infinitive, pos, np(encyclical, sg, indef, []), adj([infallible]), [])),
%% `It was time for her to go onstage.'), asked first where the words
%% after it hold the infinitive's mark. An infinitive with no object has a
%% pronoun for its subject: `for old buildings to restore' and `for the
%% conclusions he wished to draw' are the noun phrase the infinitive's
%% object.
ty_pp_part(x, L, for, clause(V2, infinitive, pos, NP, O2, Js2)) -->
    { '$ty_inf_made'(L), ty_adjective_list(L, infinitive_subject, Ps), memberchk(for, Ps) },
    ty_here(S0),
    { var(S0) -> true ; ty_infinitive_mark(L, [M|_]), memberchk(M, S0) },
    ty_role(L, o, NP),
    ty_infinitive_ahead(L),
    ty_infinitive(L, V2, O2, Js2),
    { O2 \== none -> true ; nonvar(NP), NP = pron(_, _, _) }.
%% A QUESTION AFTER `OF' OR `ABOUT' (since 1.205.0), pp(Prep, q(Clause)),
%% read as a verb's question object is (ty_q_body//4), asked where a
%% question word comes next (`Only indistinct notions of what to do.'
%% phrase(np_pp(np(notion, pl, indef, [only, indistinct]), pp(of,
%% q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what), []))))),
%% `They argued about how it began.').
ty_pp_part(x, L, Prep, q(C)) -->
    { memberchk(Prep, [of, about]) },
    ty_here(S0),
    { var(C) -> nonvar(S0), S0 = [W|_], memberchk(W, [what, how, where, when, why, who, whether]), Rd = read ; Rd = write },
    ty_q_body(L, none, C, Rd).
ty_pp_part(x, L, Prep, NP) -->
    { ( nb_current('$ty_pagain', Old) -> true ; Old = none ), b_setval('$ty_pagain', Prep) },
    ty_np_phrase(L, NP, _),
    { b_setval('$ty_pagain', Old) }.

%% THE ADPOSITION SAID AGAIN (since 1.153.0): reading, the last item of
%% noun phrases joined after an adposition may begin with that adposition's
%% words again (`Irrigation by gravitation rather than by pumps.' is
%% pp(by, rather([np(gravitation, ...), np(pump, ...)])), `things pertaining
%% to Caesar and to God'); never written.
ty_pp_again(_) --> [].
ty_pp_again(L) --> { nb_current('$ty_pagain', P), atom(P), ty_adposition(L, P, Ws) }, ty_tokens(Ws).

%% A noun phrase where no role's marks stand (an adposition's, a copula's
%% predicate): a noun phrase, or a noun phrase with a relative clause.
ty_np_phrase(L, NP0, F) --> { ty_np_tail_slot(L, NP0, NP, T) }, ty_np(L, NP, F), ty_pp_tail(L, T, NP).
ty_np_phrase(L, R, F) --> { ty_rel_slot(R) }, ty_rel(L, none, R, F).
ty_np_phrase(L, P0, F) --> { ty_poss_tail_slot(L, P0, P, T) }, ty_poss(L, P, F), ty_pp_tail(L, T, P).
ty_np_phrase(L, Nm, F) --> ty_name_here, { ty_name_or_adjs(Nm) }, ty_name_words(L, Nm, F).
%% Since 1.176.0 with an adposition phrase or an infinitive after it where
%% a phrase stands (`There was something in the room.', `There is much to
%% do.'), `much' with an infinitive alone, in the same clause after the
%% pronoun's words: a clause of its own cost each noun phrase of the
%% Spanish and French benches seven inferences.
ty_np_phrase(L, X, F) --> ty_qp_here, { ty_qp_pslot(X, Qp) }, ty_qp_words(L, Qp, F), { Qp \= qp(those, person) }, ty_qp_ptail(L, X, Qp).
%% Since 1.170.0 `those' with a participle's phrase after it (`stronger
%% than those qualified by adverbs', `with those pertaining to the same
%% case'), the participle no adjective but a verb's form.
ty_np_phrase(L, rel(qp(Q, K), copula(present, pos, gap, adj(As))), F) -->
    ty_qp_here, ty_qp_words(L, qp(Q, K), F), { Q \== much },
    ty_predicate_in(L, adj(As), _),
    { Q \== those -> true ; As = [A1], nonvar(A1), A1 = ap(A2, _), atom(A2), ty_verb_form_adj(L, A2) }.
%% A group after an adposition (since 1.129.0: `for the poor and disabled').
ty_np_phrase(L, group(A), F) --> { ty_group_gate(A) }, ty_group_words(L, A, F, yes).
%% A reflexive pronoun after an adposition (since 1.126.0: `in itself', `for
%% ourselves'), its words the language's ty_pronoun(L, r, Words, _) rows.
ty_np_phrase(L, refl(Pr), F) -->
    { '$ty_refl_made'(L) },
    ty_flag_allows('$ty_ppron'),
    ty_words(1, 2, Ws, ty_pron_words(L, r, Pr, Ws)),
    { ty_pron_np_features(L, Pr, F) }.
ty_np_phrase(L, Pr, F) -->
    { ty_ppron_slot(Pr) },
    ty_flag_allows('$ty_ppron'),
    { ty_pp_pron_role(L, R) },
    ty_words(1, 2, Ws, ty_pron_words(L, R, Pr, Ws)),
    { ty_pron_np_features(L, Pr, F) }.

%% AN ADJECTIVE AS A GROUP (since 1.127.0): group(A), a subject (ty_role//4)
%% of an article of the language's ty_adjective_group(L, Def) rows and an
%% adjective alone, the people or the things A describes, plural and
%% definite (`The poor knew themselves.'). Only a subject: in an object or
%% after an adposition a word the tables know only as an adjective read as
%% one (`in the textbook', whose noun every_noun.txt has and known_adj.txt
%% keeps from the tables). The article's word is asked first
%% ('$ty_group_article'/2): one call where it is none, as the clause is
%% tried where every subject is.

%% A group's adjective is no noun's word (`the textbook', `the world' are
%% noun phrases), and the group ends its noun phrase: the word after it is
%% no noun's and no adjective's (`the poor man'), nor a conjunction before
%% one (`the poor and disabled': adjectives joined, not done).
%% A group's article and a listed adjective's word after it, in the words.
ty_group_in([W, AW|Ws], L) :-
    (   atom(AW), '$ty_group_listed'(L, AW), atom(W), '$ty_group_article'(L, W)
    ->  true
    ;   ty_group_in([AW|Ws], L)
    ).

ty_group_end(L, S, S) :-
    (   nonvar(S)
    ->  ty_np_ends(L, S),
        \+ ( S = [Cw, W2|_], atom(Cw), ty_and(L, AWs), memberchk(Cw, AWs), atom(W2), ty_word_class(L, adjective, W2) )
    ;   true
    ).

%% Since 1.129.0 the adjectives may be joined, group(and(As)) (`the poor
%% and disabled'), and an adjective of the language's ty_adjective_list(L,
%% group, Base) row is a group's though it is a noun's word too (`The
%% living knew themselves.'); after an adposition and as an object
%% (ty_np_phrase//3, ty_role//4) only such an adjective is (`for the poor
%% and disabled', `between the old and the new'), and only where the text
%% has a group's article before one ('$ty_pgrp', ty_poss_flag/2).
ty_group_words(L, A, F, Lst) -->
    [W], { '$ty_group_article'(L, W) },
    { ( nonvar(A), A = and(As0) -> As = As0 ; nonvar(A) -> As = [A] ; true ) },
    ty_group_seq(L, As, Lst),
    { ( As = [A1] -> A = A1 ; A = and(As) ), ty_ir_features(L, group(A), F) },
    ty_group_end(L).

ty_group_seq(L, [A|As], Lst) --> ty_group_adj(L, A, Lst), ty_group_more(L, As, Lst).

ty_group_more(_, [], _) --> [].
ty_group_more(L, [A|As], Lst) --> ty_and_words(L), ty_group_adj(L, A, Lst), ty_group_more(L, As, Lst).

ty_group_adj(L, A, Lst) -->
    [AW],
    { once(ty_adjective(L, A, _, _, AW)), atom(A),
      (   Lst == no, \+ ty_word_class(L, noun, AW) -> true
      ;   ty_adjective_of(L, group, A)
      ) }.

%% A group where an object or an adposition's noun phrase stands: writing,
%% the IR's (its adjective A given); reading, where the text has a group's
%% listed adjective.
ty_group_gate(A) :- ( nonvar(A) -> true ; nb_current('$ty_pgrp', f(yes)) ).

%% Coordinated noun phrases with no marks (since 1.59.0: `with mines and
%% traps').
ty_np_phrase(L, C, F) -->
    ty_coord_here,
    { ty_coord_np_slot(C, K, Xs) },
    ty_coord_ahead(L, K),
    ty_either_word(L, K),
    ty_coord_list(L, none, K, Xs, Fs),
    { ty_coord_features(K, Fs, F) }.
%% All before a noun phrase with no marks (since 1.118.0: `His evasion of
%% all his creditors.', `All the comforts of home.'), as in a role.
ty_np_phrase(L, all(NP), F) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, all, S0) },
    ty_predet_words(L, all),
    ty_np_phrase(L, NP, F),
    { ty_all_np(NP) }.
%% A part of a noun phrase with no marks (since 1.145.0: `behind many of
%% the procedures'), as in a role.
ty_np_phrase(L, part(Q, NP), F) -->
    { '$ty_part_made'(L) },
    ty_here(S0),
    { ty_part_ahead(L, Q, S0) },
    ty_part_of(L, Q, NP, F).
%% Such before a noun phrase with no marks (since 1.125.0: `Such weeping.'),
%% as in a role.
ty_np_phrase(L, such(NP), F) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, such, S0) },
    ty_predet_words(L, such),
    ty_np_phrase(L, NP, F),
    { ty_such_np(NP) }.
%% Only before a noun phrase with no marks (since 1.131.0: `Only the crude
%% vital statistics.'), as in a role.
ty_np_phrase(L, W, F, S0, S) :-
    ty_focus_at(W, K, NP, L, S0),
    (   K == recip
    ->  W = recip(M), F = [def, pl, _, _], ty_recip_words(L, M, S0, S), ty_recip_agrees
    ;   ty_predet_words(L, K, S0, S1),
        ty_np_phrase(L, NP, F, S1, S),
        ty_only_np(NP)
    ).
%% A GERUND WHERE NO ROLE'S MARKS STAND (since 1.138.0), an adposition's
%% (`Stretch the soup by adding some more cream.', `Incapable of carrying
%% a tune.') or a copula's predicate: read in the gerund's chance alone
%% (ty_ger_ahead//1), as a subject's is.
ty_np_phrase(L, G, F) -->
    { '$ty_ger_made'(L) },
    ty_ger_ahead(L),
    { var(G) -> true ; G = ger(_, _, _) },
    { G = ger(V, O, Js) },
    ty_ger_long(L, V, O, Js),
    { ty_ir_features(L, G, F) }.
%% A CLAUSE AFTER `THAN' (since 1.164.0): cl(Clause) where a noun phrase
%% stands after a comparative's `than' ('$ty_pagain', the adposition read),
%% the clause ending where the words end or a comma stands: a copula's or
%% an auxiliary's echo, echo(Clause), as an answer's (`His boy is taller
%% than he is.' pp(than, cl(echo(copula(present, pos, pron(3, sg, m),
%% _)))), `than they should'), or a statement (`than we expected').
%% Since 1.197.0 so after an equative's second word ('$ty_eq_cl', set by
%% ty_ap_eq/9 around its phrase), where a subject pronoun begins the
%% clause: `He is as mean as she is.' ap(adv(as, mean), pp(as,
%% cl(echo(copula(present, pos, pron(3, sg, f), _))))). `As long as the
%% lighting was good.' keeps the subordinator `as long as', and asked
%% after every equative, the clause cost `They had to carry a ramrod as
%% well as powder and ball.' 4.7 million inferences.
ty_np_phrase(L, cl(C), F) -->
    { nb_current('$ty_pagain', P0), ( P0 == than -> true ; atom(P0), P0 \== none, nb_current('$ty_eq_cl', P0) ) },
    ty_here(S1),
    { P0 == than -> true ; var(S1) -> true ; S1 = [W1|_], atom(W1), once(ty_pronoun(L, s, [W1], _)) },
    ty_than_clause(L, C),
    ty_here(S),
    { var(S) -> true ; S == [] -> true ; S = [','|_] },
    { F = f(3, sg, n) }.

ty_than_clause(L, echo(C)) --> { C = copula(_, pos, _, _) ; C = clause(_, _, pos, _, none, []) }, ty_echo(aux, L, pos, C).
ty_than_clause(L, C) --> { var(C) -> true ; C \= echo(_) }, ty_subord_statement(L, C).

%% A NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT (since 1.83.0):
%% np_pp(NP, pp(Prep, X)), in a language that keeps the phrase after its
%% noun phrase (ty_noun_adposition(L, after)): `A dip in prices.', `the
%% man with the hat sleeps'. The phrase is a tail of the clause that reads
%% its head, a noun phrase or a possessed one, here and in a role
%% (ty_role//4): no tail first, then an adposition phrase where the next
%% word is an adposition's ('$ty_adp'). So an adposition phrase after an
%% object is the clause's adjunct first (`He sees a dog with a
%% telescope.'), and the head is read once: as a clause of its own after
%% the others, which read the head again, the round trips cost French
%% 12.6 % more and Spanish 5.5 % (their `de' and `a' are in nearly every
%% sentence), 1.83.0's first cut. X may have a phrase of its own (`a
%% parent with a toddler in tow'). Reading, the tail is open only in a
%% language with the row and a text with an adposition's word: with no row
%% the head is the phrase, and no choice is left.
%% The slot tests of the head are the tail's too (ty_np_slot/1,
%% ty_poss_slot/1): one call where there were two.
ty_np_tail_slot(L, NP0, NP, T) :-
    (   var(NP0)
    ->  (   '$ty_noun_pp'(L), nb_current('$ty_adp', f([_|_]))
        ->  T = open(NP0)
        ;   T = none, NP = NP0
        )
    ;   NP0 = np(_, _, _, _) -> NP = NP0, T = none
    ;   NP0 = np_pp(NP, PP), nonvar(NP), NP = np(_, _, _, _), T = pp(PP)
    ;   NP0 = emph(NP, Pr), nonvar(NP), NP = np(_, _, _, _), T = emph(Pr)
    ).

ty_poss_tail_slot(L, P0, P, T) :-
    (   var(P0)
    ->  \+ nb_current('$ty_poss', f(0)), P = of(_, _),
        (   '$ty_noun_pp'(L), nb_current('$ty_adp', f([_|_]))
        ->  T = open(P0)
        ;   T = none, P0 = P
        )
    ;   P0 = of(_, _) -> P = P0, T = none
    ;   P0 = np_pp(P, PP), nonvar(P), P = of(_, _), T = pp(PP)
    ).

ty_pp_tail(_, none, _) --> [].
ty_pp_tail(L, pp(pp(Prep, X)), H) --> { '$ty_noun_pp'(L), ty_of_pron_set(Prep, X), ty_np_than(L, H, Old) }, ty_pp(L, Prep, X), { ty_np_than_back(Old) }.
ty_pp_tail(L, pp(adv(M, pp(Prep, X))), _) --> { '$ty_noun_pp'(L), atom(M) }, [W], { once(ty_adverb(L, M, W)) }, ty_pp(L, Prep, X).
ty_pp_tail(L, pp(inf(V, O, Js)), _) --> ty_infinitive(L, V, O, Js).
ty_pp_tail(L, pp(that(C)), _) --> { once(ty_clause_mark(L, Ws)) }, ty_tokens(Ws), ty_subord_statement(L, C).
%% AN EMPHATIC REFLEXIVE (since 1.127.0): emph(NP, Pronoun), a reflexive
%% pronoun right after a noun phrase, of its person and number (`made by
%% the president himself', `The law itself was unclear on that point.'),
%% read where the text holds a reflexive's word ('$ty_prefl'). Since
%% 1.168.0 not after a bare noun (`Found himself saddled with more
%% responsibility than power.' is no subject `found' and its reflexive).
ty_pp_tail(L, emph(Pr), _) --> ty_words(1, 2, Ws, ty_pron_words(L, r, Pr, Ws)).
ty_pp_tail(L, open(NP0), H) -->
    (   { NP0 = H }
    ;   { nb_current('$ty_prefl', f(yes)), nonvar(H), H = np(_, N, HD, _), HD \== mass },
        ty_words(1, 2, Ws, ty_pron_words(L, r, Pr, Ws)),
        { Pr = pron(3, N, K), K \== one, NP0 = emph(H, Pr) }
    ;   ty_adp_next,
        ty_of_pron_ahead(L),
        { ty_np_than(L, H, Old) },
        ty_pp(L, Prep, X),
        { ty_np_than_back(Old),
          \+ ( ty_to_verb_noun(L, Prep, X),
               ( ty_head_noun(H, N), ty_noun_of(L, infinitive, N) -> true
               ; nonvar(H), H = np(_, _, HD, _), memberchk(HD, [too_many, too_much, enough])
               ) ),
          ty_of_pron_ok(L, Prep, X),
          NP0 = np_pp(H, pp(Prep, X)) }
    ;   { '$ty_inf_made'(L) },
        ty_flag_allows('$ty_pinf'),
        ty_infinitive_ahead(L),
        ty_infinitive(L, V, O, Js),
        { ( ty_head_noun(H, N), ty_noun_of(L, infinitive, N) -> true
          ; nonvar(H), H = np(_, _, HD, _), memberchk(HD, [too_many, too_much, enough]) -> true
          ; ty_inf_not_noun(L, V, O, Js)
          ),
          \+ ( H = np(N2, sg, mass, []), ty_purpose_mark(L, Ws2), last(Ws2, N2) ),
          NP0 = np_pp(H, inf(V, O, Js)) }
    ;   { nb_current('$ty_ncl', on), ty_head_noun(H, N), ty_noun_of(L, clause, N), once(ty_clause_mark(L, Ws)) },
        ty_tokens(Ws),
        ty_subord_statement(L, C),
        { NP0 = np_pp(H, that(C)) }
    ).
%% THE CHANCE OF AN ADVERB BEFORE A PAST VERB WITH NO SUBJECT (since
%% 1.166.0): where the words read nothing else and their first word is an
%% adverb's, in a language whose adverbs stand before a verb
%% (ty_adverb_inside/1), the adverb before the past verb of a clause with
%% no subject is read as its first adjunct ('$ty_zadv' on, which
%% ty_vadv_unsaid/3 asks): `Highly influenced by his teacher.'
%% clause(influence, past, pos, pron(3, sg, zero), none, [adv(highly),
%% pp(by, ...)]), `Linearly polarized radiation.' Every other reading,
%% the participle's first (`Chemically related.'), comes before it, and
%% the chance keeps only such a clause (ty_zadv_used/2): kept whatever it
%% read, it read `Regularly gives short weight.' as a plural `gives' and
%% the verb weight before a later chance read it.
ty_zadv_chance(L, [W|_], Ms) :-
    atom(W), ty_adverb_inside(L), findall(M, ty_adverb(L, M, W), Ms), Ms \== [].

ty_zadv_used(clause(_, past, _, S, _, [adv(M)|_]), Ms) :- S == pron(3, sg, zero), memberchk(M, Ms).

%% THE CHANCE OF A LAST ADVERB AFTER A COMMA (since 1.166.0): where the
%% words read nothing else and their last word is an adverb's with a comma
%% before it, they are read with no comma there (`He sat down again,
%% restively.' clause(sit_down, past, pos, pron(3, sg, m), none,
%% [adv(again), adv(restively)]), `The brothers were called Felix and Max,
%% respectively.'), and written so.
ty_cadv_chance(L, Written, Lowered, Written1, Lowered1) :-
    append(B, [P, W], Lowered), atom(W), atom(P),
    atom_concat(P0, ',', P), P0 \== '',
    once(ty_adverb(L, _, W)),
    append(B, [P0, W], Lowered1),
    append(BW, [PW, WW], Written), atom(PW), atom_concat(PW0, ',', PW),
    append(BW, [PW0, WW], Written1).

%% THE CHANCE OF A NOUN'S CLAUSE (since 1.163.0), the last: where the words
%% read nothing else and a noun of ty_noun_list(L, clause, Base) stands
%% before the clause mark's first word, a noun phrase's tail may be a
%% clause of the mark ('$ty_ncl' on, which opens the tail as an
%% adposition's word does), np_pp(NP, that(Clause)): `He has an
%% idea that we don't like him.' np_pp(np(idea, sg, indef, []),
%% that(clause(like, present, neg, pron(1, pl, _), pron(3, sg, m)))). A
%% relative clause of `that' is read first, in every read. The same chance
%% reads a clause as a copula's predicate where a copula's word stands
%% before the mark (`The truth is that she left.').
ty_ncl_chance(L, Ws) :-
    ty_noun_list(L, clause, _),
    once(ty_clause_mark(L, [M|_])),
    append(_, [W, M|_], Ws), atom(W),
    (   once(( ty_noun(L, N, _, _, W, _) ; ty_noun(L, N, _, _, _, W) )), ty_noun_of(L, clause, N)
    ;   ty_copula(L, _, _, _, _, [W])
    ), !.
%% `THAN' AFTER A NOUN OF A COMPARATIVE ADJECTIVE (since 1.162.0): a noun
%% phrase whose adjectives hold a comparative (ty_cmp_item/2) takes the
%% phrase of `than' after it ('$ty_than_ok' for that phrase alone): `A hinny
%% has a gentler disposition than a mule.' np_pp(np(disposition, sg, indef,
%% [adv(more, gentle)]), pp(than, np(mule, sg, indef, []))). Since 1.168.0
%% also a noun phrase whose determiner is a ty_comparative/4 row's (`more
%% money than his brother', `more eclat than he really deserved'), where its
%% noun is no adjective's word with a comparative of one word of that row:
%% `Mary is more tall than John.' reads no noun `tall', as ty_av_item//8
%% reads no `more tall'.
ty_np_than(L, H, Old) :-
    (   nonvar(H), H = np(N, _, D, As),
        (   is_list(As), member(A, As), ty_cmp_item(L, A) -> true
        ;   atom(D), once(ty_comparative(L, D, _, _)), \+ ( atom(N), ty_cmp_word(L, D, N, _) )
        )
    ->  ( nb_current('$ty_than_ok', Old0) -> Old = Old0 ; Old = no ), b_setval('$ty_than_ok', yes)
    ;   Old = '$none'
    ).

ty_np_than_back(Old) :- ( Old == '$none' -> true ; b_setval('$ty_than_ok', Old) ).

%% AN INFINITIVE AFTER A NOUN (since 1.96.0) is the noun phrase's tail as an
%% adposition phrase is, np_pp(NP, inf(Verb, Object[, Adjuncts])): `A
%% knowing attempt to defraud.', `He made a bid to gain attention.' (the
%% clause's own adjunct first: `He used pressure to stop the bleeding.' is
%% an infinitive of purpose, ty_adjunct_item//2).

%% THE ADPOSITIONS OF A TEXT: the first words of its adposition rows that
%% its words hold ('$ty_adp'), as the subordinators'. Since 1.160.0 the
%% load writes each language's clause (ty_adp_flag_clause/3): of a
%% language of more than sixteen rows the text's words are asked of a
%% table of the rows' first words ('$ty_adpf'/2), of any other the rows
%% are walked. Walking English's 61 rows cost its round trips 0.8 % of
%% their inferences; asking the table of the six or seven words of the
%% other languages' texts cost theirs 0.1 % to 0.2 % more than their walk,
%% and a test of the way at each text 4 inferences a round trip. The load
%% puts the clause first ('$ty_adp_made'/1); the clause below walks the
%% rows of a language the load did not make, whose rows a program asserts
%% (the cases' small languages), and is asked of a loaded one only on
%% backtracking.
:- dynamic(ty_adp_flag/2).
:- dynamic('$ty_bare_row'/5).
:- dynamic('$ty_same_row'/4).
ty_adp_flag(L, Words) :-
    \+ '$ty_adp_made'(L),
    ty_adp_flag_clause(L, no, (ty_adp_flag(L, Words) :- Body)),
    call(Body).
ty_adp_flag_clause(L, Many, (ty_adp_flag(L, Words) :- Body)) :-
    (   Many == yes
    ->  Find = findall(W, ( member(W, Words), atom(W), '$ty_adpf'(W, L) ), Ws0)
    ;   Find = findall(W, ( ty_adposition(L, _, [W|_]), memberchk(W, Words) ), Ws0)
    ),
    Body = ( Find,
             sort(Ws0, Ws1),
             partition(ty_of_word(L), Ws1, Ofs, Ws2),
             (   Ofs = [_|_], member(O, Ofs), ( nextto(O, P, Words), ( '$ty_pron_word'(L, P) -> true ; memberchk(P, [what, how, where, when, why, who, whether]) ) -> true ; last(Words, O) ) -> Ws3 = [O|Ws2]
             ;   Ws3 = Ws2
             ),
             ( nb_current('$ty_prefl', f(yes)) -> Ws4 = ['$refl'|Ws3] ; Ws4 = Ws3 ),
             ( nb_current('$ty_ncl', on) -> Ws = ['$ncl'|Ws4] ; Ws = Ws4 ),
             b_setval('$ty_adp', f(Ws)) ).

%% A word whose rows are `of''s alone (English `of'; Spanish `de' is
%% `from' too) opens no adposition phrase of a noun, but (since 1.127.0)
%% before a pronoun or (since 1.170.0) as the text's last word, a relative
%% clause's gap after it (`every avenue they could think of'), and a reflexive's word in the text ('$ty_prefl') opens
%% a noun phrase's tail as an adposition does ('$refl' among the words, no
%% word of the text: an emphatic reflexive, emph/2), and so does (since
%% 1.163.0) the chance of a noun's clause ('$ncl' among them: asked at each
%% noun phrase, the chance's flag cost German's round trips 62 inferences
%% more). `Of' opens one only
%% before a pronoun, which no possessor's `of' takes (`She lost control of
%% herself.', `the size of it': np_pp(np(size, sg, def, []), pp(of,
%% pron(3, sg, n))), ty_of_pron_ok/3).
ty_of_word(L, W) :- ty_adposition(L, of, [W|_]), \+ ( ty_adposition(L, M, [W|_]), M \== of ).

%% `of' before a pronoun may open a noun's phrase ('$ty_of_ok', ty_pp_of/1):
%% reading, where the next two words are an `of' alone and a pronoun's;
%% writing, where the IR's phrase is of `of' and a pronoun.
ty_of_pron_ahead(L, S, S) :-
    (   nonvar(S), S = [W, P|Rest], atom(W), atom(P), ty_of_word(L, W), '$ty_pron_word'(L, P),
        ty_np_ends(L, Rest)
    ->  b_setval('$ty_of_ok', yes)
    ;   true
    ).

%% A word ends a noun phrase where the next is no noun's and no adjective's
%% (`of her' before `fingers' is the possessor's `her').
ty_np_ends(L, Rest) :-
    (   Rest = [W|_], atom(W)
    ->  \+ ty_word_class(L, noun, W), \+ ty_word_class(L, adjective, W)
    ;   true
    ).

ty_of_pron_set(Prep, X) :-
    (   Prep == of, nonvar(X), ( X = pron(_, _, _) ; X = refl(_) )
    ->  b_setval('$ty_of_ok', yes)
    ;   true
    ).

ty_of_pron_ok(L, Prep, X) :-
    (   Prep == of, ty_adposition(L, of, [W|_]), ty_of_word(L, W)
    ->  nonvar(X), ( X = pron(_, _, _) ; X = refl(_) ; X = q(_) ), !
    ;   true
    ).

ty_adp_next(S, S) :-
    (   var(S) -> true
    ;   S = [W|_], nb_current('$ty_adp', f(Ws)) -> memberchk(W, Ws)
    ;   true
    ).

%% A pronoun after an adposition takes the rows of j, or of o after an
%% adposition of the accusative (German `mit ihm', `an ihn').
ty_pp_pron_role(L, R) :- ( ty_case_now(L, acc) -> R = o ; R = j ).


%% ---- names (since 1.62.0) -------------------------------------------------------------
%%
%% A NAME, name(Name), stands where a noun phrase stands: a role, a
%% coordination's item, an adposition's phrase, a copula's predicate, and
%% (since 1.78.0) a possessor, ty_name_linked//3.
%% Its words are tokens written with a capital that no table has as
%% written (in the middle of a sentence `Smith' is no noun, but a German
%% noun keeps its capital in the tables, so `Hund' is no name), or a row's
%% (ty_name/5: a script with no capitals has no other way); the words
%% joined by one space are the name as written, and Name its row's meaning,
%% the English name (Italian `Socrate' is name('Socrates')), or the name as
%% written. A sentence's first word is read as written too, after the word
%% lowered (ty_first_written/4), where a row has it as written, or no
%% table has the word lowered and the next word is a name's: at the start
%% a capital says nothing, so `Shortbread is a cookie.' is no name. A name is
%% of the third person and singular; its gender and animacy are its row's
%% (a row of another language's too, the first with a gender), or else not
%% known: a role that asks an animacy takes the one it asks, and so does a
%% mark (Spanish `ve a Juan').

ty_name_slot(X) :- var(X), !, X = name(_).
ty_name_slot(name(_)).

%% A name's slot where a noun phrase or a role stands: since 1.148.0, in
%% the chance of an adjective before a name ('$ty_adjname' on), a name
%% with its adjectives too, adjs(As, name(N)).
ty_name_or_adjs(X) :- var(X), !, ( nb_current('$ty_adjname', on) -> true ; X = name(_) ).
ty_name_or_adjs(name(_)).
ty_name_or_adjs(adjs(_, name(_))).

ty_name_role(L, Role, Nm, F) -->
    { ty_role_case(L, Role) },
    ty_mark_slot(L, Role, before, Before),
    ty_name_words(L, Nm, F),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, F, Before),
      ty_marks_ok(L, Role, after, F, After) }.

%% Writing, the name's words; reading, a name's token and the name's
%% tokens after it, the longest first.
ty_name_words(L, name(Nm), F) -->
    (   { atom(Nm) }
    ->  { ( once(ty_name(L, Nm, W, _, _)) -> true ; W = Nm ),
          atomic_list_concat(Ws, ' ', W) },
        ty_tokens(Ws)
    ;   [W1], { ty_name_token(L, W1) }, ty_name_more(L, Ws),
        { atomic_list_concat([W1|Ws], ' ', W),
          ( once(ty_name(L, M, W, _, _)) -> Nm = M ; Nm = W ) }
    ;   [A], { ty_name_article(L, A) }, [W1], { ty_name_token(L, W1) }, ty_name_more(L, Ws),
        { \+ ( Ws == [], ty_person_name(L, W1) ),
          atomic_list_concat([A, W1|Ws], ' ', Nm) }
    ),
    { ty_name_features(L, Nm, F) }.
%% AN ADJECTIVE BEFORE A NAME (since 1.148.0), adjs(As, name(N)), in its
%% chance (the thirteenth: ty_adjname_chance/2): the adjectives' words,
%% then the name's (`The dank climate of southern Wales.' of(adjs([southern],
%% name('Wales')), np(climate, sg, def, [dank]))).
ty_name_words(L, adjs([A|As], Nm), F) -->
    { Nm = name(_) },
    ty_name_adj(L, A),
    ty_name_adjs(L, As),
    ty_name_words(L, Nm, F).

ty_name_adjs(_, []) --> [].
ty_name_adjs(L, [A|As]) --> ty_name_adj(L, A), ty_name_adjs(L, As).

ty_name_adj(L, A) -->
    [W],
    {   nonvar(A) -> once(ty_adjective(L, A, _, _, W))
    ;   atom(W), ty_class_meaning(L, adjective, W, A)
    }.

%% A NAME WITH ITS ARTICLE (since 1.116.0): the definite article of no
%% gender before a name's words is the name's (`the Rhone', `the Senate',
%% `the Middle Ages': name('the Rhone')), in a language whose definite
%% article has no gender (English). A person's given name alone takes
%% none (`the John' is no name; `the Roman Empire' is one).
ty_name_article(L, A) :- once(ty_article(L, def, any, _, A)).

ty_person_name(L, W) :- once(ty_name(L, _, W, _, person)).

%% A later token may be a noun's word the template writes with a capital
%% (since 1.166.0, ty_capital/3: `Black Friday', the days being rows),
%% which the reader has as the row's word, and the name as written.
ty_name_more(L, [W|Ws]) --> [W0], { ty_name_token(L, W0) -> W = W0 ; ty_capital_noun(L, W0, W) }, ty_name_more(L, Ws).
ty_name_more(_, []) --> [].

ty_capital_noun(L, B, W) :- atom(B), ty_capital(L, B, W), ty_word_class(L, noun, B), !.

%% A token of a name: written with a capital that no table has as written,
%% or, in a script with no capitals, a row's. A word that begins with a
%% small letter asks no row.
ty_name_token(L, W) :-
    atom(W),
    sub_atom(W, 0, 1, _, C),
    upcase_atom(C, U),
    U == C,
    downcase_atom(C, D),
    (   D \== C -> \+ ty_known_token(L, W)
    ;   once(ty_name(L, _, W, _, _))
    ).

ty_cap_word(W) :-
    sub_atom(W, 0, 1, _, C),
    upcase_atom(C, C),
    downcase_atom(C, D),
    D \== C.

%% A name's features: definite, singular, and its row's animacy and gender
%% (none is no gender).
ty_name_features(L, Nm, [def, sg, A, G]) :-
    (   ty_name_row(L, Nm, G0, A0)
    ->  A = A0, ( G0 == none -> true ; G = G0 )
    ;   true
    ).

%% A name's row by its meaning: the language's with a gender, another's with
%% one, else the first.
ty_name_row(L, Nm, G, A) :-
    (   once(( ty_name(L, Nm, _, G0, A0), G0 \== none )) -> G = G0, A = A0
    ;   once(( ty_name(_, Nm, _, G0, A0), G0 \== none )) -> G = G0, A = A0
    ;   once(ty_name(_, Nm, _, G, A))
    ).

%% THE NAMES OF A TEXT: whether one of its words is a name's token, set
%% once a reading ('$ty_name'), so that a text with none tries no name at
%% a role (ty_name_here//0), as coordination does.
ty_name_flag(L, Words) :-
    (   member(W, Words), ty_name_token(L, W) -> F = yes ; F = no ),
    b_setval('$ty_name', f(F)).

ty_name_here(S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_name', f(F)) -> F == yes
    ;   true
    ).

%% ---- quantifier pronouns (since 1.63.0) ----------------------------------------------
%%
%% A QUANTIFIER PRONOUN, qp(Quantifier, Kind), stands where a noun phrase
%% stands: a word or words of a quantifier and a kind (ty_quantifier_pronoun/4:
%% `someone', `nothing', `todo el mundo', `this' alone), the third person
%% and singular. Its definiteness is its quantifier's (ty_def_feature/2)
%% and its animacy its kind's, which the marks and the roles ask.

ty_qp_slot(X) :- var(X), !, X = qp(_, _).
ty_qp_slot(qp(_, _)).

%% A quantifier pronoun's slot where a phrase stands, with its tail
%% (ty_qp_ptail//3) since 1.176.0: the pronoun, or np_pp(Pronoun, Tail).
ty_qp_pslot(X, Q) :- var(X), !, Q = qp(_, _).
ty_qp_pslot(qp(A, B), qp(A, B)).
ty_qp_pslot(np_pp(Q, T), Q) :- nonvar(T), Q = qp(_, _).

ty_qp_ptail(_, Q, Q) --> [].
ty_qp_ptail(L, np_pp(Q, X), Q) -->
    { Q = qp(Qn, K), ( '$ty_qp_adj'(L, Qn, K) -> true ; Qn == much, X = inf(_, _, _) ) },
    ty_qp_more(L, np_pp(Q, X), Q, Qn).

%% A quantifier pronoun's slot, or since 1.147.0 the relative clause of
%% its adjectives (ty_role//4), and the pronoun's own.
ty_qp_slot_adj(X, Q) :- var(X), !, Q = qp(_, _).
ty_qp_slot_adj(qp(A, B), qp(A, B)).
ty_qp_slot_adj(rel(Q, copula(present, pos, gap, adj(_))), Q) :- Q = qp(_, _).
ty_qp_slot_adj(np_pp(Q, PP), Q) :- nonvar(PP), PP = pp(_, _), Q = qp(_, _).
ty_qp_slot_adj(np_pp(Q, I), Q) :- nonvar(I), I = inf(_, _, _), Q = qp(_, _).

ty_qp_tail(_, Qp, Qp) --> [].
ty_qp_tail(L, T, Q) -->
    { Q = qp(Qn, K), '$ty_qp_adj'(L, Qn, K) },
    ty_qp_more(L, T, Q, Qn).

ty_qp_more(L, rel(Q, copula(present, pos, gap, adj(As))), Q, _) -->
    ty_predicate_in(L, adj(As), _).
%% AN ADPOSITION PHRASE AFTER A QUANTIFIER PRONOUN (since 1.172.0):
%% np_pp(qp(Q, K), pp(Prep, X)), as after a noun phrase (`Everyone in the
%% office laughed.', `Someone in the audience began to cough.'), tried
%% after the pronoun alone, so after an object the phrase is the clause's
%% adjunct first; reading, only where the text holds an adposition's word;
%% behind the adjectives' one test of the pronoun ('$ty_qp_adj'/3).
ty_qp_more(L, np_pp(Q, pp(Prep, X)), Q, Qn) -->
    { Qn \== much, '$ty_noun_pp'(L) },
    ty_here(S0),
    { var(S0) -> true ; nb_current('$ty_adp', f([_|_])) },
    ty_pp(L, Prep, X),
    { \+ ty_to_verb_noun(L, Prep, X) }.
%% AN INFINITIVE AFTER A QUANTIFIER PRONOUN (since 1.176.0):
%% np_pp(qp(Q, K), inf(V, O, Js)), as after a noun (`There was nothing to
%% read.', `Something to do.'), its object the pronoun where it has none.
ty_qp_more(L, np_pp(Q, inf(V, O, Js)), Q, _) -->
    { '$ty_inf_made'(L) },
    ty_flag_allows('$ty_pinf'),
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, O, Js),
    { ty_inf_not_noun(L, V, O, Js) }.

ty_qp_role(L, Role, Qp, F) -->
    { ty_role_case(L, Role) },
    ty_mark_slot(L, Role, before, Before),
    ty_qp_words(L, Qp, F),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, F, Before),
      ty_marks_ok(L, Role, after, F, After) }.

%% Writing, the first row's words; reading, a row's first word, indexed at
%% load ('$ty_qp_first'/5), and the rest of its words.
ty_qp_words(L, qp(Q, K), F) -->
    (   { nonvar(Q) }
    ->  { once(ty_quantifier_pronoun(L, Q, K, Ws)) }, ty_tokens(Ws)
    ;   [W1], { '$ty_qp_first'(L, W1, Q, K, Rest) }, ty_tokens(Rest)
    ),
    { ty_qp_features(Q, K, F) }.

%% `more' and `less' alone are pronouns only before the clause's end, a
%% comma or a form of `be' (since 1.211.0: `More is less.', `He asked for
%% more.'), so `More beautiful.' and `It made her feel more comfortable.'
%% keep their grading.
%% The reading's index keeps the mark '$qp_tail' for the rest of their
%% words ('$ty_qp_first'/5), which ty_tokens//1 reads as this test: any
%% other pronoun asks nothing, where a test of the two at every pronoun
%% read cost a line of the second set 11 700 inferences.
ty_qp_tail_ok(S) :-
    (   var(S) -> true
    ;   S == [] -> true
    ;   S = [T|_], memberchk(T, [',', is, was, are, were, be, been])
    ).

ty_qp_features(Q, K, [D, N, A, _]) :-
    ty_qp_number(Q, N),
    ty_def_feature(Q, D),
    ( K == person -> A = person ; A = inanimate ).

%% Whether a text holds a quantifier pronoun's first word ('$ty_qp'), as
%% the names and the conjunctions.
ty_qp_flag(L, Words) :-
    (   member(W, Words), '$ty_qp_first'(L, W, _, _, _) -> F = yes ; F = no ),
    b_setval('$ty_qp', f(F)).

ty_qp_here(S, S) :-
    (   var(S) -> true
    ;   nb_current('$ty_qp', f(F)) -> F == yes
    ;   true
    ).

%% ---- the possessor ------------------------------------------------------------------
%%
%% A noun phrase of a possessor is of(Possessor, NP) where a noun phrase
%% stands, a level of its own, poss: the possessed noun phrase (h), the
%% possessive word (p) and the possessor (g). ty_possessive(L, Order,
%% Words, Article) is a construction, its order of h p g, its words and
%% whether the possessed keeps its article; the first row is written, every
%% row read. English `the boy's dog' is g p h, the possessor's last word
%% linked to the head (ty_linked(english, n, h, '', '\'s')) and the head
%% with no article (Article drop), and `the dog of the boy' h p g, the
%% one written where the 's cannot stand (a possessor with a relative
%% clause); Spanish `el perro del niño' and Italian `il cane del ragazzo' h
%% p g with `de' and `di'; Persian `سگ پسر' h g, the head's last word
%% taking the ezafe before the possessor (ty_linked(persian, n, g, ...)).
%% Its features are the possessed's, so the verb agrees with the dog and a
%% mark asks the dog. The phrase's last word links to what follows it
%% (Next), so a possessor may itself be a possessor's phrase (`the boy's
%% dog's house', `la casa del perro del niño'); a possessor may be a noun
%% phrase with a relative clause where nothing links to it (`la casa del
%% niño que duerme', `خانه‌ی پسری که می‌خوابد').
%% Reading, a possessor is tried only where its construction's word is
%% among the words left, or a word in the linked form a possessed head
%% asks, and a possessor in a possessor only to the depth of the
%% sentence's possessive marks (`$ty_poss', counted where the parse starts:
%% English's g first would else start one at its own place for ever).
ty_poss(L, P, F) --> ty_poss(L, P, F, none, 0).

ty_poss(L, P, F, _, _) -->
    { nonvar(P), P = of(G, NP), nonvar(G), G = gap(_, HF, r(poss(_, NP, F), Rule)) },
    ty_poss_gap(L, Rule, NP, F, HF).
ty_poss(L, of(Pr, NP), F, Next, _) -->
    { ty_pron_slot(Pr) },
    (   ty_here(S0),
        { var(S0) -> true ; S0 = [W|_], atom(W), '$ty_pabs'(W, L, _) },
        { ty_poss_alone_slot(NP) },
        ty_poss_alone(L, Pr, NP, F)
    ;   ty_poss_pronoun(L, Pr, NP, F, Next)
    ).
ty_poss(L, of(G, NP), F, Next, Depth) -->
    ty_ahead(Ahead),
    { ty_poss_depth_ok(Ahead, Depth),
      ty_possessive(L, Order0, PWs, Art),
      ty_poss_possible(L, PWs, Ahead),
      ( PWs == [] -> exclude(==(p), Order0, Order) ; Order = Order0 ),
      ( nb_current('$ty_case', C0) -> true ; C0 = any ) },
    ty_poss_parts(Order, L, G, NP, F, PWs, art(Art, C0), Next, Depth).

ty_poss_parts([], _, _, _, _, _, _, _, _) --> [].
ty_poss_parts([P|Ps], L, G, NP, F, PWs, Art, Next, Depth) -->
    ty_poss_part(P, Ps, L, G, NP, F, PWs, Art, Next, Depth),
    ty_poss_parts(Ps, L, G, NP, F, PWs, Art, Next, Depth).

ty_poss_part(h, Ps, L, _, NP, F, _, art(Art, C0), Outer, Depth) -->
    { ty_poss_next(Ps, g, Outer, N0),
      ( Art == drop -> Next = bare(N0) ; Next = N0 ),
      b_setval('$ty_case', C0) },
    (   { var(NP) -> true ; NP = np(_, _, _, _) }, ty_np(L, NP, F, Next)
    ;   { Art \== drop, \+ ty_possessive_clitic(L), ty_poss_head_pron(NP, Pr, NP0) },
        ty_here(S0),
        { ty_poss_head_ahead(L, S0) },
        ty_poss_pronoun(L, Pr, NP0, F, Next)
    ;   { Art \== drop, '$ty_poss_drop'(L, GOrder, GPWs), ty_poss_head_gen(NP, G2, NP2) },
        ty_ahead(Ahead2),
        { ty_poss_depth_ok(Ahead2, Depth),
          ty_poss_possible(L, GPWs, Ahead2),
          Depth1 is Depth + 1 },
        ty_poss_parts(GOrder, L, G2, NP2, F, GPWs, art(drop, C0), Next, Depth1)
    ).

ty_poss_part(p, _, _, _, _, _, PWs, _, _, _) --> ty_tokens(PWs).
ty_poss_part(g, Ps, L, G, _, _, PWs, _, Outer, Depth) -->
    { ty_poss_next(Ps, h, Outer, Next), ty_role_case(L, g),
      ( PWs \== [], nb_current('$ty_massp', on) -> b_setval('$ty_mass_adj', yes) ; true ) },
    ty_possessor(L, G, Next, Depth),
    { b_setval('$ty_mass_adj', no) }.

%% A POSSESSED HEAD WITH A POSSESSOR OF ITS OWN (since 1.146.0): where the
%% possessed keeps its article (English `of'), it may be a possessor's
%% phrase of the construction that drops it (English 's), a noun phrase or
%% a name its possessor: `The world's heritage of knowledge.' is
%% of(np(knowledge, sg, mass, []), of(np(world, sg, def, []),
%% np(heritage, sg, def, []))), the heritage the world's and of knowledge.
%% The language's construction that drops the article is a table made at
%% load ('$ty_poss_drop'/3, its order less p where it has no words): asked
%% of ty_possessive/4 at each possessed, Persian's bench cost 0.36 % more.
ty_poss_head_gen(NP, G, NP0) :-
    (   var(NP) -> NP = of(G, NP0)
    ;   NP = of(G, NP0), nonvar(G), ( G = np(_, _, _, _) ; G = name(_) ), nonvar(NP0), NP0 = np(_, _, _, _)
    ).

%% A POSSESSED HEAD WITH ITS OWN POSSESSIVE PRONOUN (since 1.119.0): where
%% the possessed keeps its article (English `of'), it may be a possessive
%% pronoun's phrase, of(Pr, NP0): `His evasion of his creditors.' is
%% of(of(pron(3, sg, m), np(creditor, pl, def, [])), of(pron(3, sg, m),
%% np(evasion, sg, def, []))), the evasion his and of his creditors.
ty_poss_head_pron(NP, Pr, NP0) :-
    (   var(NP) -> NP = of(Pr, NP0), ty_pron_slot(Pr)
    ;   NP = of(Pr, NP0), nonvar(Pr), Pr = pron(_, _, _)
    ).

%% Reading, only where the next word is a possessive pronoun's (a language
%% whose possessive pronoun is a clitic, Persian, has none: asked at every
%% possessive, the round trips cost Persian 37 % more).
ty_poss_head_ahead(L, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], atom(W), ty_word_class(L, possessive, W)
    ).

%% The class a part's last word links to: the next part's, where that part
%% is the one named; the phrase's own Next for its last part.
ty_poss_next([], _, Outer, Outer) :- !.
ty_poss_next([X|_], X, _, X) :- !.
ty_poss_next(_, _, _, none).

%% A possessor: a noun phrase, a possessor's phrase, a noun phrase with a
%% relative clause where nothing links to its last word, or (since
%% 1.78.0) a name, its last word in the linked form the possessed asks
%% (`John's friend', `the friend of John'; through 1.77.0 a name was a
%% possessor only as a sentence's first word, read as a bare noun).
ty_possessor(L, G, Next, _) --> { ty_np_slot(G) }, ty_np(L, G, _, Next).
ty_possessor(L, G, Next, Depth) -->
    { ty_poss_slot(G), Depth1 is Depth + 1 },
    ty_poss(L, G, _, Next, Depth1).
ty_possessor(L, G, Next, _) --> { Next == none, ty_rel_slot(G) }, ty_rel(L, none, G, _).
ty_possessor(L, G, Next, _) --> ty_name_here, { ty_name_slot(G) }, ty_name_linked(L, G, Next).
%% A QUANTIFIER PRONOUN OF ONE WORD AS A POSSESSOR (since 1.165.0), its
%% word in the linked form the possessed asks (English 's): `Excuse
%% someone's behavior.' of(qp(some, person), np(behavior, sg, def, [])),
%% `everybody's dinner' (the text's flag of a quantifier pronoun,
%% '$ty_qp', asks the words as they are, never their linked form). Only
%% where the possessed asks the link (h in the head: a clause asked at
%% every possessor cost Persian's round trips 49 248 inferences more); the
%% linked words are a load's table ('$ty_qp_link'/4).
ty_possessor(L, qp(Q, K), h, _) -->
    (   { nonvar(Q) }
    ->  { once(ty_quantifier_pronoun(L, Q, K, [W0])), ty_link_form(L, n, h, W0, W) }, [W]
    ;   [W], { '$ty_qp_link'(W, L, Q, K) }
    ).
%% A QUANTIFIER PRONOUN AFTER `of' (since 1.200.0), where nothing links to
%% its last word: `The end of everything.' of(qp(every, thing), np(end,
%% sg, def, [])), `There is no evidence of anything.'. Reading, only where
%% the text holds a quantifier pronoun's first word, the flag asked first
%% ('$ty_qp'): through ty_qp_here//0, after `Next == none', each possessor
%% of a line with none cost 8 inferences, and a line near the measure's 4
%% million 364 (`The setting sun showed the outlined figure of a man
%% standing on the hill.'). Writing, a clause of its own.
ty_possessor(L, qp(Q, K), Next, _, S0, S) :-
    nb_current('$ty_qp', f(yes)),
    nonvar(S0),
    Next == none,
    ty_qp_words(L, qp(Q, K), _, S0, S),
    ty_qp_of_word(Q).
ty_possessor(L, qp(Q, K), Next, _, S0, S) :-
    var(S0),
    Next == none,
    ty_qp_words(L, qp(Q, K), _, S0, S),
    ty_qp_of_word(Q).
%% Only the pronouns of `some', `every', `no' and `any': `of these' stays
%% the determiner of a noun phrase (`The interplay of these conjoined yet
%% opposed factors.').
ty_qp_of_word(some).
ty_qp_of_word(every).
ty_qp_of_word(no).
ty_qp_of_word(any).
%% A name with adjectives before it (since 1.148.0, in its chance) where
%% nothing links to its last word (`the fens of eastern England').
%% Its shape in the head, so a writer's other possessor fails there (the
%% writer writes one in the chance too, ty_write_any/5).
ty_possessor(L, adjs(As, Nm), Next, _) -->
    { nb_current('$ty_adjname', on), Next == none },
    ty_name_words(L, adjs(As, Nm), _).
%% ALL BEFORE A POSSESSOR (since 1.149.0), all(NP) where nothing links to
%% its last word, NP what all may stand before (`His evasion of all his
%% creditors.' of(all(of(pron(3, sg, m), np(creditor, pl, def, []))),
%% ...), `of all the details'). Asked only where the next word is all's.
ty_possessor(L, all(NP), Next, Depth) -->
    { Next == none, '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, all, S0) },
    ty_predet_words(L, all),
    ty_possessor(L, NP, Next, Depth),
    { ty_all_np(NP) }.
%% BARE NOUN PHRASES JOINED AS A POSSESSOR (since 1.149.0), and(Xs) or
%% or(Xs) where nothing links to the last word, each item a bare noun
%% phrase or a name (ty_bare_item/2; no bare noun whose word is an
%% adjective's too after an adjective whose word is a noun's, `food ready'):
%% `The interaction of yin and yang.'
%% of(and([np(yin, sg, mass, []), np(yang, sg, mass, [])]), np(interaction,
%% sg, def, [])), `the corner of Nassau and Witherspoon'. Through 1.148.0
%% such words were the possessed's phrase joined to the last item, and([of(
%% np(yin, ...), np(interaction, ...)), np(yang, ...)]), which a
%% coordination reads no more (ty_coord_list/7).
%% Reading, only in a language with a definite article, where the next
%% word is no article's and no possessive's and the conjunction's first
%% word is among the words left (ty_bare_join/4). One clause: as two of
%% its shapes in the head, and(Xs) and or(Xs), German's round trips cost
%% 0.5 % more inferences.
ty_possessor(L, C, Next, _, S0, S) :-
    '$ty_barej_made'(L),
    Next == none,
    ty_coord_here(S0, S0),
    ty_bare_start(L, S0),
    ty_bare_join(L, C, S0, S).
%% A gerund as a possessor where nothing links to its last word (since
%% 1.138.0: `The job of repairing the engine took several hours.'), in the
%% gerund's chance alone.
ty_possessor(L, G, Next, _) -->
    { Next == none, '$ty_ger_made'(L) },
    ty_ger_ahead(L),
    { var(G) -> true ; G = ger(_, _, _) },
    { G = ger(V, O, Js) },
    ty_gerund(L, V, O, Js).

%% A name whose last word takes the form of what follows it (Next): written,
%% its row's words with the last one linked; read, name tokens and a last
%% one that is a name token's linked form.
ty_name_linked(L, name(Nm), Next) -->
    { ty_end_link(Next, C2, Linked) },
    (   { atom(Nm) }
    ->  { ( once(ty_name(L, Nm, W, _, _)) -> true ; W = Nm ),
          atomic_list_concat(Ws0, ' ', W),
          (   Linked == yes
          ->  append(Init, [Last0], Ws0), ty_link_form(L, n, C2, Last0, Last), append(Init, [Last], Ws)
          ;   Ws = Ws0
          ) },
        ty_tokens(Ws)
    ;   ty_name_tokens_linked(L, C2, Linked, Ws),
        { atomic_list_concat(Ws, ' ', W),
          ( once(ty_name(L, M, W, _, _)) -> Nm = M ; Nm = W ) }
    ).

ty_name_tokens_linked(L, _, no, [W|Ws]) --> [W], { ty_name_token(L, W) }, ty_name_more(L, Ws).
ty_name_tokens_linked(L, C2, Linked, [A|Ws]) -->
    [A], { ty_name_article(L, A) }, ty_name_tokens_linked_(L, C2, Linked, Ws),
    { \+ ( Ws = [W1], ty_person_name(L, W1) ) }.
ty_name_tokens_linked(L, C2, yes, Ws) -->
    ty_name_more(L, Ws0), [T],
    { ty_unlinked(L, n, C2, T, T0), T0 \== T, ty_name_token(L, T0), append(Ws0, [T0], Ws) }.

%% A name's tokens after its article (since 1.116.0), none of them one.
ty_name_tokens_linked_(L, _, no, [W|Ws]) --> [W], { ty_name_token(L, W) }, ty_name_more(L, Ws).
ty_name_tokens_linked_(L, C2, yes, Ws) -->
    ty_name_more(L, Ws0), [T],
    { ty_unlinked(L, n, C2, T, T0), T0 \== T, ty_name_token(L, T0), append(Ws0, [T0], Ws) }.

ty_poss_depth_ok(Ahead, Depth) :-
    (   var(Ahead) -> true
    ;   nb_current('$ty_poss', f(Count)) -> Depth < Count
    ;   true
    ).

%% A POSSESSIVE PRONOUN is a pronoun as a possessor: of(pron(Person,
%% Number, Kind), NP) (the pronoun's section below).
%% ty_possessive_pronoun(L, Words, Possessor, Possessed) gives its words
%% before the possessed, which takes no article of its own, where the
%% pronoun fits one of the Possessor conditions (a pronoun's, as
%% ty_pronoun/4's) and the possessed one of the Possessed ones (a noun
%% phrase's features): English `my', `your', `his', `their'; Spanish `mi',
%% `su', `sus' (the possessed's number), `nuestra'; Italian `il mio', `la
%% sua', `i loro'. ty_possessive_clitic(L) puts it on the possessed's last
%% word as the clitic of its person and number, clitic(Key) (Persian
%% `سگم', `سگش', `سگشان'). Reading, the pronoun is what its words tell, the
%% rest unbound (Spanish `su perro' is pron(3, _, _): his, her, its or
%% their dog).
ty_poss_pronoun(L, Pr, NP, F, Next) -->
    { \+ ty_possessive_clitic(L) },
    ty_words(1, 2, Ws, ty_possessive_pronoun(L, Ws, _, _)),
    { b_setval('$ty_bare_decl', indef) },
    ty_np(L, NP, F, bare(Next)),
    { b_setval('$ty_bare_decl', none),
      ty_possessive_pronoun(L, Ws, PrC, PdC),
      Pr = pron(_, _, _),
      ty_pron_here(L, Pr, Pr1),
      member(N1, PrC), ty_pron_fits(N1, Pr1),
      once(( member(N2, PdC), ty_poss_features(L, N2, F) )) }.

%% A POSSESSIVE PRONOUN ALONE (since 1.179.0) stands for a possessed noun
%% phrase whose noun the text leaves unsaid, of(Pronoun, np(one, N, def,
%% [])): English `mine', `yours', `his', `hers', `ours', `theirs'
%% (ty_possessive_alone(L, [Word], Possessor), '$ty_pabs'/3 made at
%% load): `The book is mine.', `My opinion differs from yours.' Reading,
%% only where such a word is next, asked after a pronoun's possessor's
%% gate (ty_pron_slot/1, whose table holds the words: a clause of its own,
%% or a flag the read set, cost the English round trips 0.2 % more
%% inferences); writing, only for that IR. A
%% word that is a possessive pronoun before a noun too (`his') stands alone
%% only before the end, a stop mark, a copula's word or a conjunction's
%% (`The book is his.', `his and hers'): before any other word it is the
%% noun phrase's (`His professed intentions.', `He breathed his last.').
ty_poss_alone_slot(NP) :- ( var(NP) -> true ; NP = np(one, _, def, As), As == [] ).

ty_poss_alone(L, Pr, np(one, N, def, []), [def, N, _, _]) -->
    (   { nonvar(Pr), Pr = pron(P, _, _), nonvar(P) }
    ->  { once(( '$ty_pabs'(W, L, PrC), member(N1, PrC), ty_pron_fits(N1, Pr) )) },
        [W]
    ;   [W], { atom(W), '$ty_pabs'(W, L, PrC), Pr = pron(_, _, _),
               ty_pron_here(L, Pr, Pr1), member(N1, PrC), ty_pron_fits(N1, Pr1) },
        ty_here(S),
        { ty_poss_alone_end(L, W, S) }
    ).

ty_poss_alone_end(L, W, S) :-
    (   \+ ( ty_possessive_pronoun(L, Ws, _, _), memberchk(W, Ws) ) -> true
    ;   var(S) -> true
    ;   S = [] -> true
    ;   S = [X|_], atom(X),
        (   memberchk(X, ['.', ',', ';', '!', '?']) -> true
        ;   ty_word_class(L, copula, X) -> true
        ;   ty_conjunction_first(L, _, X)
        )
    ).

%% The possessed's features, and in a language with cases the phrase's
%% case where the condition names one (German `meinen' [m, sg, acc]).
ty_poss_features(L, N2, F) :-
    (   '$ty_cased'(L), member(C, N2), ty_case_known(L, C)
    ->  ty_case_now(L, C0), ty_case_fits(C, C0),
        exclude(==(C), N2, N3),
        ty_features_have(N3, F)
    ;   ty_features_have(N2, F)
    ).
ty_poss_pronoun(L, Pr, NP, F, none) -->
    { ty_possessive_clitic(L),
      Pr = pron(P, N, _),
      ( nonvar(P) -> ty_agreement(P, N, Key0), ty_key_here(L, Key0, Key) ; true ) },
    ty_np(L, NP, F, clitic(Key)),
    { ty_agreement(P, N, Key0), ty_key_here(L, Key0, Key) }.

%% An agreement key as the language's rows have it: a polite one the key
%% ty_polite/3 maps it to.
ty_key_here(L, Key0, Key) :-
    (   nonvar(Key0), Key0 = polite(N0) -> ty_polite(L, N0, Key) ; Key = Key0 ).

%% A slot that may hold a possessive pronoun: writing, a pron/3; reading,
%% one is tried where the sentence has a pronoun's word or a clitic form
%% (`$ty_pron').
ty_pron_slot(Pr) :-
    (   var(Pr) -> \+ nb_current('$ty_pron', f(no))
    ;   Pr = pron(_, _, _)
    ).

%% ---- the personal pronoun -----------------------------------------------------------
%%
%% A PERSONAL PRONOUN is pron(Person, Number, Kind) where a noun phrase
%% stands (a subject, an object, an adposition's noun phrase, a possessor):
%% Person 1, 2 or 3, or polite (the polite `you': usted, Lei, vous, شما,
%% whose verb ty_polite/3 gives), Number sg or pl, Kind m, f or n (a thing, or a living
%% thing whose sex is not said). A reading binds what its words tell and
%% leaves the rest unbound (`I' is pron(1, sg, _), `you' pron(2, _, _),
%% Spanish `su' pron(3, _, _)); the writer writes the first form that fits.
%% ty_pronoun(L, Role, Words, Conditions) gives its words in Role s (a
%% subject), o (an object) or j (after an adposition), where the pronoun
%% fits one of the Conditions, each a list of a person, a number and a
%% kind (`he' [[3, sg, m]], `you' [[2]]); a role with no row takes o's
%% rows (j, where an object is no clitic) or s's (Persian `او', `او را').
%% To a mark or an agreement a pronoun is a definite noun phrase of its
%% number, a person (the first and the second persons, he and she) or not
%% known (it), its kind its gender (a thing agrees as the language's first
%% gender does: Spanish `Es pequeño.').
%% ty_pro_drop(L, Persons): a subject pronoun may be no word, the verb's
%% form telling its person (Spanish `Veo al perro.', I see the dog), written
%% so for the Persons listed and read so of every person (`Duerme.', he or
%% she sleeps), never a polite one (usted, Lei, vous, شما are
%% always said). Reading, a pronoun's words are tried where the sentence
%% has one (`$ty_ppron').
ty_ppron_slot(Pr) :- var(Pr), !, Pr = pron(_, _, _).
ty_ppron_slot(pron(_, _, _)).

ty_ppron_role(L, s, Pr, F) -->
    { ty_command_subject(Pr) }, !,
    { ty_pron_np_features(L, Pr, F) }.
ty_ppron_role(L, s, Pr, F) -->
    { ty_dropped_first(L, Pr), ty_pron_np_features(L, Pr, F) }.
ty_ppron_role(L, Role, Pr, F) -->
    { \+ ( Role == o, ty_clitic(L, o) ) },
    ty_flag_allows('$ty_ppron'),
    ty_mark_slot(L, Role, before, Before),
    ty_words(1, 2, Ws, ty_pron_words(L, Role, Pr, Ws)),
    ty_mark_slot(L, Role, after, After),
    { ty_pron_np_features(L, Pr, F),
      ty_marks_ok(L, Role, before, F, Before),
      ty_marks_ok(L, Role, after, F, After) }.
ty_ppron_role(L, s, Pr, F) -->
    { ty_pro_drop(L, _), \+ ty_dropped_first(L, Pr), \+ ty_same_subject(_),
      Pr = pron(P, _, _), ( var(P) -> member(P, [1, 2, 3]) ; P \== polite ),
      ty_pron_np_features(L, Pr, F) }.

%% Writing, a subject of a person the language drops, or of the third
%% person whose kind the IR does not say (Spanish `Duerme.' is Italian
%% `Dorme.', not `Lui dorme.'). A pronoun of the text (its kind ref(Meaning)) is dropped
%% so too: its noun was said.
ty_dropped_first(L, pron(P, _, K)) :-
    nonvar(P), ty_pro_drop(L, Persons),
    ( memberchk(P, Persons) -> true ; P == 3, ( var(K) -> true ; K = ref(_) -> true ; K == zero ) ).

ty_flag_allows(Flag, S0, S0) :- ( var(S0) -> true ; \+ nb_current(Flag, f(no)) ).

%% The words of a pronoun in a role, by the role's rows or the rows it
%% takes.
ty_pron_words(L, Role, Pr, Ws) :-
    ty_pron_rows(L, Role, R),
    Pr = pron(_, _, _),
    ty_pron_here(L, Pr, Pr1),
    ty_pronoun(L, R, Ws, Conditions),
    member(C, Conditions),
    ty_pron_fits(C, Pr1).

ty_pron_rows(L, Role, R) :-
    (   once(ty_pronoun(L, Role, _, _)) -> R = Role
    ;   Role == j, \+ ty_clitic(L, o), once(ty_pronoun(L, o, _, _)) -> R = o
    ;   R = s
    ).

%% A condition's person, number and kind, each the pronoun's.
ty_pron_fits([], _).
ty_pron_fits([X|Xs], Pr) :- ty_pron_feature(X, Pr), ty_pron_fits(Xs, Pr).

ty_pron_feature(X, pron(P, _, _)) :- ( integer(X) ; X == polite ), !, P = X.
ty_pron_feature(X, pron(_, N, _)) :- ( X == sg ; X == pl ), !, N = X.
ty_pron_feature(X, pron(_, _, X)).

ty_pron_np_features(L, Pr0, [def, N, A, G]) :-
    ty_pron_here(L, Pr0, pron(P, N, K)),
    ( K == n -> true ; G = K ),
    (   Pr0 = pron(_, _, K0), nonvar(K0), K0 = ref(M), once(ty_noun(_, M, _, A0, _, _))
    ->  A = A0
    ;   ty_pron_animacy(P, K, A)
    ).

ty_pron_animacy(P, K, A) :-
    (   var(P) -> true
    ;   P \== 3 -> A = person
    ;   ( K == m ; K == f ) -> A = person
    ;   A = unknown
    ).

%% A PRONOUN OF THE TEXT, pron(3, Number, ref(Meaning)), stands for a noun
%% of Meaning said before it (typology_read_text/3 finds it). Each language
%% takes the kind its own pronouns give that noun: the noun's gender where
%% the pronouns follow it (ty_pronoun_gender(L, grammatical): Spanish `la'
%% for `la casa'), else the meaning's kind (ty_meaning_kind/2: English
%% `it' for the house, `she' for the girl).
ty_pron_here(L, pron(P, N, K), pron(P, N, K1)) :-
    (   nonvar(K), K = ref(M) -> ty_ref_kind(L, M, K1) ; K1 = K ).

ty_ref_kind(L, M, K) :-
    (   ty_pronoun_gender(L, grammatical),
        once(ty_noun(L, M, G, _, _, _)), memberchk(G, [m, f])
    ->  K = G
    ;   ty_meaning_kind(M, K)
    ).

%% Whether a construction can stand where the words are: its word among
%% them, or a word in the linked form the possessed asks.
ty_poss_possible(L, PWs, Ahead) :-
    (   var(Ahead) -> true
    ;   ty_poss_words_in(L, PWs, Ahead)
    ).

ty_poss_words_in(L, PWs, Words) :-
    (   PWs \== [] -> ty_all_ahead(PWs, Words)
    ;   '$ty_cased'(L), ty_case(L, g, Gen)
    ->  once(( member(W, Words), atom(W), '$ty_art_words'(L, _, Gen, W) ))
    ;   ty_linked(L, _, h, _, _)
    ->  once(( ty_linked(L, _, h, _, To), To \== '', member(W, Words),
               atom(W), atom_concat(_, To, W) ))
    ;   true
    ).

%% The sentence's possessive marks, counted once where its parse starts:
%% each construction's words, or the words in a linked form a possessed
%% asks; a construction with neither (Persian, whose ezafe is not written
%% after a consonant) counts the nouns less one, two nouns to a possessor. And whether a possessor's gap may
%% stand (`$ty_whose'), and whether a personal pronoun's word is among the
%% words (`$ty_ppron'), and since 1.94.0 a phrasal verb's particle
%% (`$ty_pparticle'), and since 1.96.0 an infinitive's first word
%% (`$ty_pinf', asked by the infinitive after a noun, an adjective, an
%% object and of purpose).
ty_poss_flag(L, Words) :-
    (   nb_current('$ty_poss_memo', memo(L0, Words0, Count, W, P, PP, PT, PI, PV, PR, PG)), L0 == L, Words0 == Words
    ->  true
    ;   ty_poss_counts(L, Words, Count, W, P),
        ( ty_ppron_in(L, Words) -> PP = yes ; PP = no ),
        ( PP == yes, '$ty_refl_made'(L), member(X3, Words), atom(X3), ty_pronoun(L, r, [X3|_], _) -> PR = yes ; PR = no ),
        ( '$ty_phrasal_made'(L), member(X, Words), atom(X), '$ty_particle'(X, L) -> PT = yes
        ; '$ty_phrasal_made'(L), append(_, [X|XR], Words), atom(X), '$ty_pmulti'(X, L, _, XM), append(XM, _, XR) -> PT = yes
        ; PT = no
        ),
        ( ty_inf_in(L, Words) -> PI = yes ; PI = no ),
        ( ty_adverb_inside(L), member(X2, Words), atom(X2), ty_adverb(L, _, X2) -> PV = yes ; PV = no ),
        ( '$ty_group_made'(L), ty_group_in(Words, L) -> PG = yes ; PG = no ),
        nb_setval('$ty_poss_memo', memo(L, Words, Count, W, P, PP, PT, PI, PV, PR, PG))
    ),
    b_setval('$ty_prefl', f(PR)),
    b_setval('$ty_pgrp', f(PG)),
    b_setval('$ty_poss', f(Count)),
    b_setval('$ty_whose', f(W)),
    b_setval('$ty_pron', f(P)),
    b_setval('$ty_ppron', f(PP)),
    b_setval('$ty_pparticle', f(PT)),
    b_setval('$ty_pinf', f(PI)),
    b_setval('$ty_padv', f(PV)).

%% Whether the text has an infinitive's first word ('$ty_vinf'/2): of a
%% language whose infinitive a mark begins, the mark (English `to'), else
%% each word, where the language has an infinitive at all.
ty_inf_in(L, Words) :-
    (   ty_infinitive_mark(L, [M|_]) -> memberchk(M, Words)
    ;   '$ty_vinf'(_, L) -> member(X, Words), atom(X), '$ty_vinf'(X, L), !
    ;   fail
    ).

%% A first word that ends in a clitic after a command's verb counts too
%% (since 1.220.0: `Vedilo.'), asked only in a language with
%% ty_clitic_after/3: a command's verb with its clitic after it stands
%% first.
ty_ppron_in(L, Words) :-
    (   once(( member(W, Words), '$ty_pron_rowf'(L, W, Ws), ty_all_ahead(Ws, Words) )) -> true
    ;   ty_clitic_after(L, _, _), Words = [W|_], atom(W), ty_enclitic_word(L, W) -> true
    ).

%% The last sentence's counts are kept (`$ty_poss_memo'): the writer reads
%% each sentence it writes back, the same words again.
ty_poss_counts(L, Words, Count, W, P) :-
    findall(N, ( ty_possessive(L, _, PWs, _), ty_poss_marks(L, PWs, Words, N) ), Ns),
    sum_list(Ns, Count0),
    (   ty_pron_in(L, Words) -> P = yes, Count is Count0 + 1 ; P = no, Count = Count0 ),
    (   ty_gap(L, poss, resumptive) -> W = yes
    ;   ty_relative_possessive(L, Ws, _), ty_all_ahead(Ws, Words) -> W = yes
    ;   W = no
    ).

%% A clitic form counts where the word without it is a noun or an
%% adjective (Persian `موش', a mouse, ends in ش and is no one's `مو'); a
%% possessive pronoun's words are asked by their first word (`$ty_ppw'/3,
%% made at load, since 1.179.0 a possessive pronoun alone's word too,
%% `mine').
ty_pron_in(L, Words) :-
    (   ty_possessive_clitic(L)
    ->  once(( member(W, Words), atom(W), ty_unlinked(L, C1, clitic(_), W, W0), W0 \== W,
               (   C1 == n -> once(ty_noun_form(L, _, _, _, _, W0))
               ;   C1 == a, once(ty_adjective(L, _, _, _, W0))
               ) ))
    ;   once(( member(W, Words), atom(W), '$ty_ppw'(L, W, Ws), ty_all_ahead(Ws, Words) ))
    ).
ty_poss_marks(L, PWs, Words, N) :-
    (   PWs = [W0|_]
    ->  aggregate_all(count, ( member(W, Words), W == W0 ), N)
    ;   '$ty_cased'(L), ty_case(L, g, Gen)
    ->  aggregate_all(count, ( member(W, Words), atom(W), once('$ty_art_words'(L, _, Gen, W)) ), N)
    ;   ty_linked(L, _, h, _, _)
    ->  aggregate_all(count, ( member(W, Words), atom(W),
                              once(( ty_linked(L, _, h, _, To), To \== '', atom_concat(_, To, W) )) ), N)
    ;   aggregate_all(count, ( member(W, Words), atom(W), ty_base_word(L, n, W, W0),
                              once(( ty_noun_form(L, _, _, _, _, W0) ; ty_noun_case(L, _, _, _, W0) )) ), Nouns),
        N is max(0, Nouns - 1)
    ).

%% A possessor that is a relative clause's gap (`whose'): the rule
%% ty_gap(L, poss, Rule) says. Moved, the possessed went into the marker
%% with a possessive relative pronoun (ty_relative_possessive/3: English
%% `whose dog', Spanish `cuyo perro', Italian `il cui cane') and nothing is
%% written here; resumptive, the possessed stays and its last word takes the
%% possessor's clitic (Persian `سگش', clitic(Number)).
ty_poss_gap(_, moves, _, _, _) --> [].
ty_poss_gap(L, resumptive, NP, F, [_, N, _, _]) --> ty_np(L, NP, F, clitic(N)).
ty_poss_gap(L, stays, NP, F, _) --> ty_np(L, NP, F).

%% Reading (the slot unbound), a possessor is tried only in a sentence
%% with a possessive word (`$ty_poss'), and a possessor's gap only in one
%% with a possessive relative word or a clitic rule (`$ty_whose').
ty_poss_slot(X) :- var(X), !, \+ nb_current('$ty_poss', f(0)), X = of(_, _).
ty_poss_slot(of(_, _)).

%% A possessed phrase that moved into its relative clause's marker.
ty_poss_moved(P) :-
    nonvar(P), P = of(G, _), nonvar(G), G = gap(_, _, r(poss(_, _, _), Rule)), Rule == moves.

%% Words a table gives: reading, Min to Max words are taken and then
%% looked up (Lookup names Ws), so a table is asked by the words read;
%% writing, the lookup makes them.
ty_words(Min, Max, Ws, Lookup, S0, S) :-
    (   nonvar(S0)
    ->  between(Min, Max, K), length(Ws, K), append(Ws, S, S0), call(Lookup)
    ;   call(Lookup), append(Ws, S, S0)
    ).

%% A copula clause: s, the copula (c) and the predicate (p) in the order
%% the template keeps. The copula agrees with the subject's number and is
%% chosen by the predicate's kind (Spanish `estar' for a place); a copula
%% of no words is dropped. A predicate adjective agrees with the subject.
ty_copula_clause(L, C) -->
    { C = copula(_, P, S, Pred),
      ty_order_at(L, copula, Order0a),
      ty_copula_neg_order(L, C, Order0a, Order0b),
      ty_verb_final(L, c, Order0b, Order0c),
      ty_copula_split(L, C, Order0c, Order0) },
    ty_extraposed(L, p, Pred, Order0, Order1),
    ty_extraposed(L, s, S, Order1, Order),
    ty_copula_parts(Order, L, C, Features, Rows),
    { Features = [_, N, _, G],
      ty_predicate_ok(Pred, Rows, G, N),
      ty_neg_but_ok(P, Pred),
      ty_kein_ok(L),
      \+ ty_passive_ap(L, Pred) }.

%% A copula denied takes no adjectives joined by `but' (since 1.157.0):
%% `The dog is not big but small.' says not(big) but small, the chance of
%% things joined's but([not(adj([big])), adj([small])]), never not (big but
%% small).
ty_neg_but_ok(neg, adj([B])) :- nonvar(B), B = but(_), !, fail.
ty_neg_but_ok(_, _).

%% THERE IS (since 1.111.0): exist(T, P, NP), the language's words of
%% existence (ty_existential/2: English [there]), the copula that agrees
%% with the noun phrase, and the noun phrase in the case a subject has,
%% read as a phrase alone is (`There is a narrow line between sanity and
%% insanity.', `There were millions of flies.', `When there is no wind,
%% row.'). Reading, only where the words begin with the existence's.
%% An adverb may stand after the copula's words (since 1.161.0),
%% exist(T, P, adv(Adverb, NP)): `There is now a critical mass of
%% successful women to take the lead.', `There is always the famous
%% example of the Smiths.'
ty_exist_clause(L, exist(T, P, NP0)) -->
    ty_here(S0),
    { ty_existential(L, Ws),
      ( var(S0) -> true ; append(Ws, _, S0) ),
      ( nonvar(NP0) -> ty_exist_number(NP0, N) ; true ),
      ty_copula_polarity(L, P, CP) },
    ty_tokens(Ws),
    ty_exist_pre(L, NP0, NPb),
    ty_copula_words(L, np, T, N, CP),
    ty_exist_adv(L, NPb, NP),
    { ty_role_case(L, s), b_setval('$ty_phrase', yes), ty_exist_time_slot(NP, NP1, Tm) },
    ty_np_phrase(L, NP1, _),
    { b_setval('$ty_phrase', no) },
    ty_exist_time(L, Tm),
    { ty_exist_number(NP, N0), N0 == N, \+ ty_is_asked(NP) }.

%% A TIME AFTER AN EXISTENCE'S NOUN PHRASE (since 1.177.0), np_pp(NP,
%% time(T)), read in the time's chance as a clause's time adjunct is (`There
%% was a dog last year.'; `Last year there was a serious budgetary
%% deficit.' through ty_xfront_chance/4).
ty_exist_time_slot(NP, NP1, Tm) :- var(NP), !,
    (   nb_current('$ty_time', on) -> ( NP = NP1, Tm = none ; NP = np_pp(NP1, time(X)), Tm = time(X) )
    ;   NP = NP1, Tm = none
    ).
ty_exist_time_slot(np_pp(NP1, X), NP1, X) :- nonvar(X), X = time(_), !.
ty_exist_time_slot(NP, NP, none).

ty_exist_time(_, none) --> [].
ty_exist_time(L, time(X)) --> ty_adjunct_item(L, time(X)).

%% Reading, an adverb may stand before the copula's words too (since
%% 1.200.0: `There never was such a time.', the IR of `There was never
%% such a time.', which the writer writes).
ty_exist_pre(_, NP, NP) --> [].
ty_exist_pre(L, adv(M, NP), NP, S0, S) :-
    nonvar(S0), S0 = [W|S], atom(W), once(ty_adverb(L, M, W)).

ty_exist_adv(_, NP, NP) --> { var(NP) -> true ; NP \= adv(_, _) }.
ty_exist_adv(L, adv(M, NP), NP) --> [W], { atom(W) -> once(ty_adverb(L, M, W)) ; once(ty_adverb(L, M, W)) }.

ty_exist_number(NP, _) :- var(NP), !, fail.
ty_exist_number(np(_, N, _, _), N).
ty_exist_number(np_pp(NP, _), N) :- ty_exist_number(NP, N).
%% (a time after it, np_pp(NP, time(T)), the same clause)
ty_exist_number(of(_, NP), N) :- ty_exist_number(NP, N).
ty_exist_number(rel(NP, _), N) :- ty_exist_number(NP, N).
%% Noun phrases joined are plural; since 1.167.0 they take their first
%% item's number first, as English agrees with the nearest (`There was
%% anger and fear.', `There is a cat and a dog.'), and the plural is read
%% too (`There were a cat and a dog.').
ty_exist_number(and(Xs), N) :-
    (   nonvar(Xs), Xs = [X|_], ty_exist_number(X, N1)
    ->  ( N = N1 ; N1 \== pl, N = pl )
    ;   N = pl
    ).
ty_exist_number(qp(_, _), sg).
%% `Such' before the noun phrase (since 1.200.0: `There was such a time.').
ty_exist_number(such(NP), N) :- ty_exist_number(NP, N).
ty_exist_number(adv(_, NP), N) :- ty_exist_number(NP, N).
%% `More than' before the noun phrase (since 1.168.0: `There are more than
%% ten lawyers.', `There is more than a sufficiency of lawyers in this
%% country.').
ty_exist_number(more_than(NP), N) :- ty_exist_number(NP, N).
ty_exist_number(less_than(NP), N) :- ty_exist_number(NP, N).

ty_copula_parts([], _, _, _, _) --> [].
ty_copula_parts([P|Ps], L, C, F, R) --> ty_copula_part(P, L, C, F, R), ty_copula_parts(Ps, L, C, F, R).

ty_copula_part(s, L, copula(_, _, S, _), Features, _) --> ty_role(L, s, S, Features).
%% AN ADVERB INSIDE A COPULA OF TWO WORDS (since 1.160.0), in a language
%% whose adverbs stand inside a verb's words (ty_adverb_inside/1: English
%% `will always be', `has never been', `could ever be', '$ty_cmid'/3 the
%% rows' two words). Reading, in its chance alone (ty_cins_chance/5): the
%% adverb is put after the two words and the words are read so, the
%% predicate reading it before its adjective, its noun phrase or its
%% adposition phrase: `She will never be late.' is the IR of `She will be
%% never late.', adj([adv(never, late)]); a clause of the copula's words
%% that read it so was asked at every copula a reading tried, Spanish's
%% round trips 26 880 inferences more. Writing, a predicate that begins
%% with an adverb of the template's ty_adjective_list(L, inside, Words)
%% row marks the words ('$ty_cins_w'), and the writer moves the adverb
%% between them after the words read back (ty_cins_move/6).
ty_copula_part(c, L, copula(T, P, S, Pred), _, _, S0, S9) :-
    var(S0), nonvar(Pred), ty_inside_first(Pred, M),
    ty_adjective_list(L, inside, Ms), memberchk(M, Ms), ty_adverb(L, M, X), atom(X),
    ty_subject_number(S, N),
    b_setval('$ty_csubj', S),
    ty_copula_kind(L, Pred, K),
    ty_copula_polarity(L, P, CP),
    ty_copula_lookup(L, K, _, T, N, CP, [A, B]), '$ty_cmid'(A, B, L),
    S0 = [A, B|S9],
    b_setval('$ty_cins_w', m(A, B, X)).
ty_copula_part(c, L, copula(T, P, S, Pred), _, _) -->
    { ty_subject_number(S, N),
      b_setval('$ty_csubj', S),
      ty_copula_kind(L, Pred, K),
      ty_copula_polarity(L, P, CP) },
    ty_copula_words(L, K, T, N, CP),
    { ty_copula_tense_ok(T) }.
ty_copula_part(n(Ws), _, _, _, _) --> ty_tokens(Ws).

ty_copula_part(vf(R), L, C, _, _) --> ty_split_first(R, L, C, none).
ty_copula_part(vr(R), L, C, _, _) --> ty_split_rest(R, L, C, none).
ty_copula_part(p, L, copula(_, _, _, Pred), _, Rows) --> ty_predicate(L, Pred, Rows).
ty_copula_part(ph(X), L, copula(_, _, _, Pred), _, []) --> ty_predicate_head(L, Pred, X).
ty_copula_part(pt(X), L, _, _, _) --> ty_rel_tail(L, X).
ty_copula_part(sh(X), L, copula(_, _, S, _), Features, _) -->
    { X = x(_, Features, _) }, ty_subject_head(L, S, X).
ty_copula_part(st(X), L, _, _, _) --> ty_rel_tail(L, X).

%% The copula's tense a row gives (bound by then): the infinitive's, the
%% gerund's and (since 1.189.0) the imperative's only inside their own
%% clause. One call, by the tense's index: three tests of == in a row,
%% asked at every copula a reading tries, cost a line of the second set
%% its 4 000 000 inferences.
ty_copula_tense_ok(infinitive) :- !, nb_current('$ty_command', i(_)).
ty_copula_tense_ok(gerund) :- !, nb_current('$ty_command', g(_)).
ty_copula_tense_ok(imperative) :- !, nb_current('$ty_command', c(_)).
ty_copula_tense_ok(_).

%% THE COPULA'S NEGATION AT A PLACE: ty_copula_negation(L, Words, Place), as
%% ty_negation_place/3 is for a verb clause, puts the negation's Words in
%% a negative copula clause at Place (X one of s, c, p), and the copula
%% takes its positive form (German `Der Hund ist nicht klein.', `der Hund,
%% der nicht klein ist').
ty_copula_neg_order(L, C, O0, O) :-
    C = copula(_, P, Subj, Pred),
    (   once(ty_copula_negation(L, _, _))
    ->  b_setval('$ty_kein', none),
        findall(Ws-Pl, ty_copula_negation(L, Ws, Pl), Rows),
        (   P = pos, O = O0
        ;   P = neg, ty_kein_role(L, s), ty_kein_here(L, s, Subj), O = O0
        ;   P = neg, ty_kein_role(L, p), ty_kein_here(L, p, Pred), O = O0
        ;   P = neg, foldl(ty_place_n, Rows, O0, O)
        )
    ;   O = O0
    ).

ty_copula_polarity(L, P, CP) :-
    (   once(ty_copula_negation(L, _, _)) -> CP = pos ; CP = P ).

%% The head of a predicate whose relative clause stands after the copula.
ty_predicate_head(L, rel(NP, Cl), x(NP, F, Cl)) --> ty_np(L, NP, F, r).

ty_predicate_kind(adj(_), adj).
ty_predicate_kind(np(_, _, _, _), np).
ty_predicate_kind(rel(_, _), np).
ty_predicate_kind(of(_, _), np).
%% such (since 1.125.0), a noun phrase with a tail, a part (since 1.147.0:
%% `He is one of the boys.') and an infinitive (since 1.155.0: `Their
%% answer was to sue me.') are a noun phrase's kind: one clause over
%% ty_np_kind/1, so a predicate whose shape is not known yet pays one test
%% where it paid one a shape (1.155.0: the infinitive's clause of its own
%% cost Spanish's round trips 1 792 inferences more).
ty_predicate_kind(W, np) :- nonvar(W), ty_np_kind(W).
%% An adverb before a noun phrase (since 1.144.0), or since 1.150.0 before
%% an adposition phrase, its phrase's kind.
ty_predicate_kind(W, K) :- nonvar(W), W = adv(_, P), ( nonvar(P), P = pp(_, _) -> K = pp ; nonvar(P), P = adj(_) -> K = adj ; K = np ).
%% Two predicates joined (since 1.156.0): the first one's kind.
ty_predicate_kind(W, K) :- nonvar(W), ty_jp_shape(W), W =.. [_, [P1, _]], ( nonvar(P1), P1 = not(P) -> true ; P = P1 ), ty_predicate_kind(P, K).

ty_np_kind(such(_)).
ty_np_kind(np_pp(_, _)).
ty_np_kind(part(_, _)).
ty_np_kind(inf(_, _, _)).
ty_np_kind(that(_)).
ty_np_kind(more_than(_)).
ty_np_kind(less_than(_)).
ty_np_kind(name(_)).
ty_np_kind(qp(_, _)).

%% The kind a copula's words are read for: a predicate's, and reading, such
%% last, only in a language with a ty_predeterminer(L, such, Words) row (a
%% kind for it in every language cost Spanish's round trips 0.8 % more
%% inferences, its copula's words read once more).
%% Since 1.193.0 a kind is read only in a text with its row's first word
%% ('$ty_words'): `less than' as a third kind cost every copula a reading
%% more, and `There was footprint evidence that he had been at the scene of
%% the crime.' passed the measure's limit.
ty_copula_kind(_, Pred, K) :- ty_predicate_kind(Pred, K).
ty_copula_kind(L, Pred, np) :-
    var(Pred), '$ty_predet_made'(L),
    member(K, [such, more_than, less_than]),
    (   nb_current('$ty_words', Ws)
    ->  once(( ty_predeterminer(L, K, [W|_]), memberchk(W, Ws) ))
    ;   once(ty_predeterminer(L, K, _))
    ),
    Pred =.. [K, _].
%% A noun phrase with a tail (since 1.143.0), reading, last, only in a
%% language with the row and a text with an adposition's word.
ty_copula_kind(L, Pred, np) :- var(Pred), '$ty_noun_pp'(L), nb_current('$ty_adp', f([_|_])), Pred = np_pp(_, _).
%% A name (since 1.166.0), reading, only in a text with a name's token
%% ('$ty_name', ty_name_flag/2).
ty_copula_kind(_, Pred, np) :- var(Pred), nb_current('$ty_name', f(yes)), Pred = name(_).
%% A quantifier pronoun (since 1.211.0), reading, only in a text with a
%% quantifier pronoun's first word ('$ty_qp', ty_qp_flag/2).
ty_copula_kind(_, Pred, np) :- var(Pred), nb_current('$ty_qpend', yes), Pred = qp(_, _).
%% A clause (since 1.163.0), reading, only in a language whose template
%% lists the adjectives or the nouns of a clause ('$ty_clm1'/2) and a text
%% with the clause mark's first word ('$ty_words'): in the chance of a
%% noun's clause alone, `The saving grace for both developments is that
%% they are creating jobs.' took 7.5 million inferences, past the
%% measure's limit.
ty_copula_kind(L, Pred, np) :- var(Pred), '$ty_clm1'(L, M), nb_current('$ty_words', Ws), memberchk(M, Ws), Pred = that(_).
%% An adverb before a noun phrase (since 1.144.0), reading, last, only in a
%% text with an adverb's word.
ty_copula_kind(_, Pred, np) :- var(Pred), \+ nb_current('$ty_padv', f(no)), Pred = adv(_, _).
%% An adverb before an adposition phrase (since 1.150.0: `She was madly in
%% love.' adv(madly, pp(in, np(love, sg, mass, []))), `He is always in the
%% know.'), reading, last, only in a text with an adverb's word, in a
%% language whose adverbs stand inside a clause (the flag yes, not only
%% set), and an adposition's word.
ty_copula_kind(_, Pred, pp) :- var(Pred), nb_current('$ty_padv', f(yes)), nb_current('$ty_adp', f([_|_])), Pred = adv(_, pp(_, _)).
%% An infinitive (since 1.155.0), reading, last, only in its chance
%% ('$ty_binf').
ty_copula_kind(_, Pred, np) :- var(Pred), nb_current('$ty_binf', on), Pred = inf(_, _, _).
ty_copula_kind(_, Pred, pp) :- var(Pred), nb_current('$ty_meas', on), Pred = time(meas(_, _)).
%% Two predicates joined (since 1.156.0), reading, last, only in their
%% chance ('$ty_cand'); the copula's kind the form's.
ty_copula_kind(_, Pred, _) :- var(Pred), nb_current('$ty_cand', on), ( ty_coord_clauses(Pred, _, _, _) ; Pred = rather([_, _]) ).
%% A part (since 1.147.0), reading, last, only where a part's first word is
%% among the words.
ty_copula_kind(L, Pred, np) :-
    var(Pred), '$ty_part_made'(L), nb_current('$ty_words', Ws),
    once(( member(W, Ws), atom(W), '$ty_partw'(W, L, _) )),
    Pred = part(_, _).
ty_predicate_kind(pp(_, _), pp).
ty_predicate_kind(W, K) :- nonvar(W), W = wh(M), ty_wh_kind(M, K).
%% A noun phrase of measure before an adverb as a copula's predicate
%% (since 1.160.0: `The town is ten miles away.' copula(present, pos,
%% np(town, ...), meas(away, np(mile, pl, ten, [])))), a place; inside the
%% reader and the writer time(meas(M, NP)) (ty_ir_map/3). Reading, only
%% in the time's chance where a measure's adverb is among the words
%% ('$ty_meas' on).
ty_predicate_kind(W, pp) :- nonvar(W), W = time(X), nonvar(X), X = meas(_, _).

%% A question word as a copula's predicate stands for a noun phrase or a
%% place (`Where is the dog?': Spanish `está').
ty_wh_kind(who, np).
ty_wh_kind(what, np).
ty_wh_kind(where, pp).

ty_copula_words(L, K, T, N, P) -->
    { '$ty_cmax'(L, Max) },
    ty_words(0, Max, Ws, ty_copula_lookup(L, K, K1, T, N, P, Ws)),
    ty_meant(L, copula(K1), Ws).

%% The copula of the predicate's kind and the subject's number; in a
%% repair, the other number's or another kind's (Spanish `es' for a place)
%% is a fault.
ty_copula_lookup(L, K, K1, T, N, P, Ws) :-
    (   ty_copula_form(L, K1, T, N, P, Ws), ty_fits(K1, K)
    *-> true
    ;   nb_current('$ty_lenient', yes),
        (   nonvar(N), ty_other_number(N, N1),
            ty_copula_form(L, K1, T, N1, P, Ws), ty_fits(K1, K),
            ty_fault(agreement(copula, Ws))
        ;   ty_copula_form(L, K1, T, N, P, Ws), \+ ty_fits(K1, K),
            ty_fault(copula(Ws))
        )
    ).

%% A copula the template lists, or of a person by the person's rule; a
%% negative no row lists is the positive after the negation's words, where
%% the negation leaves the form as it is (Spanish `no soy').
ty_copula_form(L, K1, T, N, P, Ws) :-
    ty_person_form(L, T, N, ty_copula_n(L, K1, T, P), Ws).

%% A row's word agree(W) is the participle W agreeing with the subject
%% (Italian `è stato', `è stata', `sono stati'). typology_load/1 keeps a
%% template's copula rows in two tables: `$ty_crow'/6 the rows of plain
%% words, `$ty_cagree'/6 the rows with such a word.
ty_copula_n(L, K1, T, P, N, Ws) :- '$ty_crow'(L, K1, T, N, P, Ws).
ty_copula_n(L, K1, T, P, N, Ws) :-
    '$ty_cagree'(L, K1, T, N, P, Ws0), ty_copula_agreed(L, Ws0, Ws).
ty_copula_n(L, K1, T, neg, N, Ws) :-
    ty_negation(L, _, _, Neg, same),
    append(Neg, Pos, Ws),
    ty_copula_row(L, K1, T, N, pos, Pos),
    \+ ty_copula(L, K1, T, N, neg, _).

ty_copula_row(L, K1, T, N, P, Ws) :- '$ty_crow'(L, K1, T, N, P, Ws).
ty_copula_row(L, K1, T, N, P, Ws) :-
    '$ty_cagree'(L, K1, T, N, P, Ws0), ty_copula_agreed(L, Ws0, Ws).

ty_copula_agreed(_, [], []).
ty_copula_agreed(L, [X|Xs], [W|Ws]) :-
    (   compound(X), X = agree(W0)
    ->  ( atom(W) -> ty_part_base(L, W, W0) ; true ),
        ty_subject_part(L, W0, W)
    ;   W = X
    ),
    ty_copula_agreed(L, Xs, Ws).

%% A predicate takes the case ty_case(L, p, Case) gives it.
ty_predicate(L, P, Rows) --> { ty_role_case(L, p) }, ty_predicate_in(L, P, Rows).

%% AN ADJECTIVE THE DEFINITE ARTICLE STANDS BEFORE AS A PREDICATE (since
%% 1.163.0), one the template's ty_adjective_list(L, definite, Bases)
%% names (English same): `His attitude is the same.' copula(present, pos,
%% of(pron(3, sg, m), np(attitude, sg, def, [])), adj([same])), written
%% with the article; an adverb that grades it stands before the article
%% (`always the same', `as ever the same', a phrase adverb of two words).
%% The list is a load's table ('$ty_defadj'/2).
ty_predicate_in(L, adj([X]), []) -->
    { '$ty_defadj'(L, Bs),
      ( var(X) -> true ; atom(X) -> memberchk(X, Bs) ; X = adv(_, A0), atom(A0), memberchk(A0, Bs) ) },
    ty_defadj_adverb(L, X, A),
    [D, W],
    { once(ty_article(L, def, _, _, D)), member(A, Bs), once(ty_adjective(L, A, _, _, W)) }.
ty_predicate_in(L, adj(As), Rows) -->
    { As = [_|_], b_setval('$ty_inpred', yes) },
    (   { ty_and(L, _) } -> ty_pred_adjs(L, As, Rows) ; ty_adjs(L, As, Rows) ),
    { b_setval('$ty_inpred', no) }.
%% THE DEFINITE ARTICLE BEFORE A COMPARATIVE OR A SUPERLATIVE (since
%% 1.175.0), the(adv(M, A)), M a ty_comparative/4 row's adverb, alone or
%% with an adposition phrase, ap(the(adv(M, A)), PP): `She is the
%% smartest.' copula(present, pos, pron(3, sg, f), adj([the(adv(most,
%% smart))])), `The Eurasian landmass is the largest in the world.';
%% written with the article (`She is smartest.' stays adv(most, smart)).
%% Read where the text has a comparative's word or a graded adjective
%% ('$ty_cmp', '$ty_av'); level 2 looks through the mark.
ty_predicate_in(L, adj([X]), Rows) -->
    { '$ty_cmp_made'(L), ( nb_current('$ty_cmp', on) -> true ; nb_current('$ty_av', on) ),
      ( var(X) -> true ; ty_the_cmp(X, X1) ) },
    [D], { once(ty_article(L, def, _, _, D)) },
    ty_predicate_in(L, adj([X1]), Rows),
    { ty_the_cmp(X, X1), ty_the_cmp_ok(L, X1) }.

%% The mark and the item under it.
ty_the_cmp(the(A), A) :- nonvar(A), A = adv(_, _), !.
ty_the_cmp(ap(the(A), P), ap(A, P)) :- nonvar(A), A = adv(_, _), !.

ty_the_cmp_ok(L, X) :-
    ( X = ap(A, _) -> true ; A = X ),
    A = adv(M, B), atom(M), atom(B), once(ty_comparative(L, M, _, _)).

%% THE PREDICATE'S ADJECTIVES joined (ty_and/2): the last after the
%% language's `and', each before it after a comma (`The dog is small and
%% black.', `El perro es pequeño, negro y grande.', Persian `سگ کوچک و
%% سیاه است.'); a noun phrase's adjectives stay as they are (`the small
%% black dog').
%% A comma before the last one's `and', after a comma, is read where
%% ty_serial_comma/1 says (since 1.59.0: `red, blue, and yellow').
ty_pred_adjs(L, [A|As], [R|Rs]) --> ty_adjs(L, [A], [R]), ty_pred_more(L, As, Rs, first).

%% Two adjectives joined by a conjunction that is no `and' (since
%% 1.134.0): adj([but([A, B])]), adj([or([A, B])]) (`His shooting was slow
%% but accurate.'), each item one adjective.
ty_pred_adjs(L, [C], Rows) -->
    ty_coord_here,
    { \+ nb_current('$ty_adj_items', yes), ty_coord_adj_slot(C, K, Bs), K \== and },
    ty_coord_ahead(L, K),
    { b_setval('$ty_adj_items', yes), b_setval('$ty_adj_pred', yes) },
    ty_adj_items(L, K, Bs, Rows, plain),
    { b_setval('$ty_adj_items', no), b_setval('$ty_adj_pred', no) }.

ty_pred_more(_, [], [], _) --> [].
ty_pred_more(L, [A], [R], At) --> ty_serial_mark(L, At), ty_and_words(L), ty_adjs(L, [A], [R]).
ty_pred_more(L, [A, B|As], [R|Rs], _) --> [','], ty_adjs(L, [A], [R]), ty_pred_more(L, [B|As], Rs, later).

ty_and_words(L, S0, S) :- ty_and(L, Ws), append(Ws, S, S0).
%% A CLAUSE AS A COPULA'S PREDICATE (since 1.163.0), that(Clause): the
%% clause mark's words and a statement (`The saving grace for both
%% developments is that they are creating jobs.'); reading, tried only
%% where the next word is the mark's first (the copula's kind asks the
%% text, ty_copula_kind/3); a linking verb's complement and an object's
%% take none
%% (ty_ocomp_pred//3: `He feels that you are in the wrong.' is the verb's
%% clause).
ty_predicate_in(L, that(C), []) -->
    ty_peek(W0),
    { var(W0) -> true ; nonvar(C) -> true ; atom(W0), once(ty_clause_mark(L, [W0|_])) },
    { once(ty_clause_mark(L, Ws)) }, ty_tokens(Ws),
    ty_subord_statement(L, C).
%% A bare noun (mass) is no predicate where its word is an adjective too
%% (since 1.64.0: `is mortal' is the adjective's alone).
ty_predicate_in(L, np(M, N, D, A), []) -->
    ty_peek(W0),
    ty_np(L, np(M, N, D, A), _),
    { D == mass, A == [], nonvar(W0) -> \+ ty_word_class(L, adjective, W0) ; true },
    { \+ ( D == mass, nb_current('$ty_massr', on), ty_mass_relaxed(L, M) ) }.
%% A NAME AS A COPULA'S PREDICATE (since 1.166.0), name(N), and so an
%% object's complement: `His home is New Jersey.', `The Taiwanese capital
%% is Taipeh.', `They called him John.'
ty_predicate_in(L, name(N), []) --> ty_name_here, ty_name_words(L, name(N), _).
%% A COPULA'S NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT (since
%% 1.143.0): np_pp(NP, pp(Prep, X)) or np_pp(NP, inf(...)), the noun
%% phrase's tail as in a role (ty_np_tail_slot/4, ty_pp_tail//3): `He was
%% a hero in the war.', `He is a man with a hat.'. A bare noun is no
%% such head (`elastic enough to allow', `bent double with pain', `worth
%% good money'), nor a plural with no article whose first adjective is a
%% verb's form in -ing, which a progressive reads (`Carpenter bees are
%% boring holes into the wall.'), nor a plural with no article and no
%% adjective whose word is a participle's, which a passive reads (Italian
%% `I ragazzi sono stati visti dalla ragazza.').
%% AN ADVERB BEFORE A COPULA'S NOUN PHRASE (since 1.144.0): adv(Adverb,
%% NP), NP a noun phrase, a possessed one or one with a tail (`He is still
%% a child.', `The holding company was just a blind.', `She was clearly
%% the gainer in that exchange.'), the adverb one word that is no
%% adposition's nor a particle's, and the noun no noun of time (`The whole
%% office was late the morning of the blizzard.'). A linking verb's
%% complement has none (`He goes south every winter.').
ty_predicate_in(L, adv(M, P), []) -->
    { var(P) -> member(P, [np(_, _, _, _), of(_, _), np_pp(_, _)]) ; P \= adv(_, _) },
    ty_pred_adverb(L, M),
    ty_predicate_in(L, P, []),
    { \+ ( ty_head_noun(P, N), atom(N), ty_noun_of(L, time, N) ) }.
%% AN ADVERB WHOSE WORD IS AN ADJECTIVE'S BEFORE A COPULA'S ADJECTIVES
%% (since 1.157.0): adv(Adverb, adj(As)), where no adverb grading an
%% adjective may stand, its word an adjective's (ty_av_word//2 takes none:
%% `pretty good' and `small red' are two adjectives there): `She was first
%% suspicious.', `He is pretty good.'. An adverb of another word grades the
%% adjective (adj([adv(M, A)])), so one IR says each. Its adjective is one
%% word that is no verb's participle or form in -ing (a passive or a
%% progressive reads those: `These facts are well known.' is the passive of
%% know, well its adjunct), graded by nothing, and the adverb's word and the
%% adjective's are no phrase word (`good enough for you' is good_enough).
ty_predicate_in(L, adv(M, adj(As)), Rows) -->
    ty_here(S0),
    { (   var(S0) -> nonvar(M), once(ty_adverb(L, M, W))
      ;   S0 = [W, W2|_], atom(W), ty_adverb(L, M, W), \+ ty_pw_pair(L, W, W2)
      ),
      ty_word_class(L, adjective, W), \+ ty_word_class(L, adposition, W) },
    [W],
    ty_predicate_in(L, adj(As), Rows),
    { As = [A0|_], ( A0 = ap(A, _) -> true ; A = A0 ), atom(A), \+ sub_atom(A, _, 1, _, '_'), \+ ty_verb_form_adj(L, A) }.
ty_predicate_in(L, NP0, []) -->
    { nonvar(NP0) -> NP0 = np_pp(np(_, _, _, _), _) ; true },
    { ty_np_tail_slot(L, NP0, NP, T), T \== none },
    ty_peek(W0),
    ty_np(L, NP, _),
    { \+ NP = np(_, _, mass, _),
      \+ ( NP = np(_, pl, indef, [A|_]),
           atom(A), atom_concat(_, ing, A), once(ty_ing_word(L, _, A)) ),
      \+ ( NP = np(_, pl, indef, []), atom(W0),
           ( ty_participle_word(L, _, W0) -> true ; ty_part_base(L, W0, B), ty_participle_word(L, _, B) ) ) },
    ty_pp_tail(L, T, NP),
    { NP0 = np_pp(_, _), \+ ty_it_to_verb(L, NP0) }.
%% AN INFINITIVE AS A COPULA'S PREDICATE (since 1.155.0), in its chance
%% alone ('$ty_binf', ty_binf_chance/2), written where the IR has one: the
%% subject is no pronoun (`He is to blame.').
ty_predicate_in(L, inf(V, O, Js), []) -->
    { nb_current('$ty_csubj', S), nonvar(S), S \= pron(_, _, _) },
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, O, Js).
%% A POSSESSED NOUN PHRASE WITH AN ADPOSITION PHRASE AS A COPULA'S PREDICATE
%% (since 1.155.0): np_pp(of(P, NP), pp(Prep, X)), as a phrase alone has
%% one (`Hard work was his escape from worry.', `Friendliness is the
%% salesman's stock in trade.'), or an infinitive (`It is their practice
%% to give raises.'), read as a phrase's possessed head reads its tail
%% (ty_pp_tail//3); through 1.154.0 only a plain noun phrase took the tail
%% there. The shape is the head's: tested in the body, at every predicate
%% tried, it cost Spanish's reading of test/typology.pl 22 inferences
%% more, and German's round trips 7 824 (German's orders try a predicate
%% at more places than any other language's).
ty_predicate_in(L, np_pp(H, PP), []) -->
    { H = of(_, _) },
    ty_poss(L, H, _),
    ty_pp_tail(L, pp(PP), H).
%% Such before a copula's noun phrase (since 1.125.0: `He is such a baby.').
ty_predicate_in(L, such(NP), []) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, such, S0) },
    ty_predet_words(L, such),
    ty_predicate_in(L, NP, []),
    { ty_such_np(NP) }.
%% More than before a copula's noun phrase (since 1.164.0: `Life is more
%% than a game.' more_than(np(game, sg, indef, []))), as such, a noun
%% phrase of any article (`Life is more than the pursuance of fame.').
ty_predicate_in(L, more_than(NP), []) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, more_than, S0) },
    ty_predet_words(L, more_than),
    ty_predicate_in(L, NP, []),
    { nonvar(NP), ( NP = np(_, _, _, _) -> true ; NP = np_pp(_, _) -> true ; NP = of(_, _) -> true ; NP = rel(_, _) ) }.
%% And less than (since 1.193.0: `The course was less than a mile.'
%% less_than(np(mile, sg, indef, []))).
ty_predicate_in(L, less_than(NP), []) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, less_than, S0) },
    ty_predet_words(L, less_than),
    ty_predicate_in(L, NP, []),
    { nonvar(NP), ( NP = np(_, _, _, _) -> true ; NP = np_pp(_, _) -> true ; NP = of(_, _) -> true ; NP = rel(_, _) ) }.
ty_predicate_in(L, R, []) --> { ty_rel_slot(R) }, ty_rel(L, none, R, _).
%% A PART AS A COPULA'S PREDICATE (since 1.147.0), part(Q, NP): `The family is
%% one of the great stabilizing elements in society.'; reading, a kind of
%% its own (ty_copula_kind/3) where a part's words stand ahead.
ty_predicate_in(L, part(Q, NP), []) -->
    { '$ty_part_made'(L) },
    ty_here(S0),
    { ty_part_ahead(L, Q, S0) },
    ty_part_of(L, Q, NP, _).
ty_predicate_in(L, rel(qp(Q, K), copula(present, pos, gap, adj(As))), []) -->
    ty_qp_here, ty_qp_words(L, qp(Q, K), _), { Q \== those },
    ty_predicate_in(L, adj(As), _).
%% A QUANTIFIER PRONOUN AS A COPULA'S PREDICATE (since 1.211.0): `It is
%% nothing.', `More is less.' copula(present, pos, qp(more, thing),
%% qp(less, thing)).
ty_predicate_in(L, qp(Q, K), []) -->
    ty_qp_here, ty_qp_words(L, qp(Q, K), _), { Q \== those }, ty_qp_end.

%% The quantifier pronoun as a predicate ends its clause (`His proposal was
%% nothing but a house of cards.' keeps `nothing but' a grading run).
ty_qp_end(S, S) :- ( var(S) -> true ; S == [] -> true ; S = [','|_] ).
ty_predicate_in(L, P, []) --> { ty_poss_slot(P) }, ty_poss(L, P, _).
ty_predicate_in(L, time(meas(M, NP)), []) --> ty_meas_item(L, M, NP).
ty_predicate_in(L, pp(Prep, NP), []) --> ty_here(S0), { ty_of_first(L, Prep, S0) }, ty_pp(L, Prep, NP), { \+ ty_to_verb_np(L, Prep, NP) }.

ty_predicate_in(L, W, []) --> { nonvar(W), W = wh(M) }, ty_wh_words(L, M).
%% A COPULA'S TWO PREDICATES JOINED (since 1.156.0): and([P1, P2]),
%% or([P1, P2]) and but([P1, P2]), each a predicate the copula has and not
%% both adjectives (an adjective's coordination says those): `The
%% nomination was brief and to the point.' and([adj([brief]), pp(to,
%% np(point, sg, def, []))]), `The action is no longer in technology
%% stocks but in municipal bonds.'; the first of `but' may be denied,
%% not(P1) (`The factor is not nitrate but phosphate.' but([not(np(nitrate,
%% sg, mass, [])), np(phosphate, sg, mass, [])])). Read in its chance
%% alone ('$ty_cand'), written always.
ty_predicate_in(L, and([P1, P2]), Rows) --> ty_jpred(L, and, P1, P2, Rows).
ty_predicate_in(L, or([P1, P2]), Rows) --> ty_jpred(L, or, P1, P2, Rows).
ty_predicate_in(L, but([P1, P2]), Rows) --> ty_jpred(L, but, P1, P2, Rows).
%% Since 1.206.0 rather([P1, P2]) too, the first said and the second
%% denied (`The chair was an appanage of state and dignity rather than an
%% article of ordinary use.').
ty_predicate_in(L, rather([P1, P2]), Rows) --> ty_jpred(L, rather, P1, P2, Rows).

ty_jpred(L, K, P1, P2, Rows) -->
    ty_here(S0),
    { ( var(S0) -> b_setval('$ty_cand_w', on) ; nb_current('$ty_cand', on) ) },
    ty_jpred_item(L, K, P1, R1),
    ty_conjunction_words(L, K),
    ty_jpred_one(L, P2, R2),
    { \+ ( P1 = adj(_), P2 = adj(_) ), \+ ty_jp_shared(P1, P2), append(R1, R2, Rows) }.

%% A noun phrase with no article after one with an article shares that
%% article, and the two are one noun phrase's (`the meat and potatoes of
%% arbitration' is no meat and no potatoes of arbitration).
ty_jp_shared(P1, P2) :- ty_jp_np(P1), \+ ty_jp_bare(P1), ty_jp_bare(P2).

ty_jp_np(np(_, _, _, _)).
ty_jp_np(of(_, _)).

ty_jp_bare(np(_, pl, indef, _)).
ty_jp_bare(np(_, _, mass, _)).
ty_jp_bare(of(_, H)) :- nonvar(H), ty_jp_bare(H).

ty_jpred_item(L, but, not(P), Rows) --> { ty_phrase_negation(L, Ws) }, ty_tokens(Ws), ty_jpred_one(L, P, Rows).
ty_jpred_item(L, _, P, Rows) --> ty_jpred_one(L, P, Rows).

ty_jpred_one(L, P, Rows) -->
    { ty_copula_kind(L, P, _), \+ ty_jp_shape(P), P \= not(_) },
    ty_predicate_in(L, P, Rows).

%% `To' before a bare noun that is a verb's word (since 1.155.0), where the
%% copula's subject is no pronoun, is an infinitive (`My only choice is to
%% refuse.', `Their answer was to wait.'), read in the infinitive's chance
%% (ty_binf_chance/2); a pronoun's stays the adposition's (`He is to
%% blame.').
ty_to_verb_np(L, to, np(N, sg, mass, [])) :-
    '$ty_inf_made'(L), ty_infinitive_mark(L, [to]),
    nb_current('$ty_csubj', S), nonvar(S), S \= pron(_, _, _),
    atom(N), ty_word_class(L, verb, N).

%% Two words that the phrase word lists name as one (good_enough).
ty_pw_pair(L, W, W2) :-
    atom(W2), atomic_list_concat([W, W2], '_', M),
    ty_pw_lists(L, Ks), member(_-B, Ks), ty_lex_base_read(B), '$ty_lexw'(B, M), !.

%% An adjective's word that is a verb's participle or form in -ing.
ty_verb_form_adj(L, A) :-
    once(ty_adjective(L, A, _, _, W)), atom(W),
    (   once(ty_participle_word(L, _, W)) -> true
    ;   sub_atom(W, _, 3, 0, ing), once(ty_ing_word(L, _, W))
    ).

%% After `it' and a copula, `to' before a bare noun that is a verb's word
%% is the infinitive's mark (since 1.157.0: `It is a mistake to wait.' is
%% np_pp(np(mistake, sg, indef, []), inf(wait, none)), the noun phrase's
%% tail no adposition phrase pp(to, np(wait, sg, mass, []))).
ty_it_to_verb(L, np_pp(_, pp(to, X))) :-
    '$ty_inf_made'(L), ty_infinitive_mark(L, [to]),
    nb_current('$ty_csubj', S), S == pron(3, sg, n),
    nonvar(X), X = np(N, sg, mass, []), atom(N), ty_word_class(L, verb, N).

ty_defadj_adverb(L, X, A, S0, S) :-
    (   nonvar(X) -> ( X = adv(M, A) -> ty_pred_adverb(L, M, S0, S) ; A = X, S = S0 )
    ;   nonvar(S0), S0 = [W1|S1], atom(W1), \+ once(ty_article(L, def, _, _, W1))
    ->  (   ty_pred_adverb(L, M, S0, S)
        ;   S1 = [W2|S], atom(W2), atomic_list_concat([W1, W2], '_', PM), '$ty_pw2'(PM, L), M = PM
        ),
        X = adv(M, A)
    ;   A = X, S = S0
    ).

ty_pred_adverb(L, M, S0, S) :-
    (   var(M)
    ->  nonvar(S0), S0 = [W|S], atom(W), ty_adverb(L, M, W),
        \+ ty_word_class(L, adposition, W), \+ '$ty_padv'(W, L)
    ;   once(ty_adverb(L, M, W)), S0 = [W|S]
    ).

ty_predicate_ok(adj(_), Rows, G, N) :- !,
    (   ty_rows_fit(Rows, G, N)
    ->  true
    ;   nb_current('$ty_lenient', yes),
        ty_fault(agreement(adjective))
    ).
%% An adverb before a copula's adjectives (since 1.157.0): their rows.
ty_predicate_ok(adv(_, adj(_)), Rows, G, N) :- !, ty_predicate_ok(adj(_), Rows, G, N).
%% Two predicates joined (since 1.156.0): the rows of their adjectives.
ty_predicate_ok(and(_), Rows, G, N) :- !, ty_predicate_ok(adj(_), Rows, G, N).
ty_predicate_ok(or(_), Rows, G, N) :- !, ty_predicate_ok(adj(_), Rows, G, N).
ty_predicate_ok(but(_), Rows, G, N) :- !, ty_predicate_ok(adj(_), Rows, G, N).
ty_predicate_ok(_, _, _, _).

%% Each adjective's gender and number the subject's; a subject whose
%% gender is not known yet (a pronoun: `Soy pequeña.') takes the
%% adjective's.
ty_rows_fit([], _, _).
ty_rows_fit([adj(RG, RN)|Rows], G, N) :-
    ty_fits(RG, G), ty_fits(RN, N),
    ty_rows_fit(Rows, G, N).

%% ---- the clitic ---------------------------------------------------------------------
%%
%% ty_clitic(L, o): an object pronoun is a CLITIC, written in the verb's
%% words, after the negation's words and before the verb's form (Spanish
%% `la niña lo ve', `no lo ve'; Italian `lo vede'), and nothing where the
%% object stands; its words are the ty_pronoun(L, o, ...) rows. A verb with
%% a complement keeps its adposition, and the pronoun stands after it
%% (`piensa en él'). Ws, for the verb's meaning, are the form's own words
%% (the last ones before the rest of the sentence). Js, the clause's
%% adjuncts, are a phrasal verb's (below).
ty_verb_group(L, V, T, N, P, O, _, Ws) -->
    { \+ ty_clitic_pron(L, V, O) },
    ty_verb_words(L, V, T, N, P, Ws).
ty_verb_group(L, V, T, N, P, O, _, Ws) -->
    { ty_clitic_slot(L, O) },
    (   { \+ ( T == imperative, P == pos ) },
        ty_clitic_verb(L, V, T, N, P, O, Ws),
        { \+ ( T == imperative, P == pos ) }
    ;   { ty_clitic_after(L, J, Sw), nb_current('$ty_command', c(_)), T = imperative, P = pos },
        ty_enclitic_verb(L, V, N, O, J, Sw, Ws)
    ).
%% A clitic before a command's verb is no command (`Lo vedi.' is a
%% statement alone, since 1.218.0). A POSITIVE COMMAND PUTS ITS CLITIC
%% AFTER THE VERB, IN ONE WORD (since 1.220.0; ty_clitic_after/3): Italian
%% `Vedilo.', Spanish `Míralo.' (the verb's stress written where the word
%% needs it now), French `Regarde-le.', `Regarde-moi.'. Asked only where
%% a clitic is (a branch of the clitic's clause) and a command is being
%% read or written. Reading, the word is cut before each clitic's word that
%% ends it, the verb's part taken back to the form (its stress mark off,
%% ty_enclitic_base/3) and the form joined again must be the word.
ty_enclitic_verb(L, V, N, O, J, Sw, [VW], S0, S) :-
    (   var(S0)
    ->  ty_verb_form(L, V, imperative, N, pos, [VW]),
        ty_pron_words(L, o, O, [Cl0]),
        ty_clitic_swap(Sw, Cl0, Cl),
        ty_clitic_join(J, VW, Cl, W),
        S0 = [W|S]
    ;   S0 = [W|S], atom(W),
        ty_enclitic_cut(J, W, VW0, Cl),
        ty_clitic_swap(Sw, Cl0, Cl),
        once(ty_pron_words(L, o, _, [Cl0])),
        ty_enclitic_base(J, VW0, VW),
        ty_verb_form(L, V, imperative, N, pos, [VW]),
        ty_clitic_join(J, VW, Cl, W1), W1 == W,
        ty_pron_words(L, o, O, [Cl0])
    ).

ty_clitic_swap(Sw, Cl0, Cl) :-
    (   nonvar(Cl0) -> ( memberchk(Cl0-Cl1, Sw) -> Cl = Cl1 ; Cl = Cl0 )
    ;   memberchk(Cl0a-Cl, Sw) -> Cl0 = Cl0a
    ;   Cl0 = Cl
    ).

ty_enclitic_cut(hyphen, W, VW, Cl) :- !,
    sub_atom(W, B, 1, A, '-'), sub_atom(W, 0, B, _, VW), sub_atom(W, _, A, 0, Cl), VW \== '', Cl \== ''.
ty_enclitic_cut(_, W, VW, Cl) :-
    atom_length(W, Len), Max is min(Len - 1, 4), between(2, Max, K),
    sub_atom(W, _, K, 0, Cl), sub_atom(W, 0, _, K, VW).

ty_enclitic_base(stress, VW0, VW) :- !,
    (   VW = VW0 ; atom_chars(VW0, Cs0), maplist(ty_unstress, Cs0, Cs), atom_chars(VW, Cs), VW \== VW0 ).
ty_enclitic_base(_, VW, VW).

ty_unstress(C0, C) :- ( memberchk(C0-C1, ['á'-a, 'é'-e, 'í'-i, 'ó'-o, 'ú'-u]) -> C = C1 ; C = C0 ).

ty_clitic_join(hyphen, VW, Cl, W) :- !, atomic_list_concat([VW, '-', Cl], W).
ty_clitic_join(joined, VW, Cl, W) :- !, atom_concat(VW, Cl, W).
ty_clitic_join(stress, VW, Cl, W) :- ty_stress_mark(VW, VW1), atom_concat(VW1, Cl, W).

%% A clitic after the verb moves the word's stress three syllables or more
%% from its end, which Spanish writes: the stressed vowel of a verb's form
%% of two syllables or more that has no mark, its next-to-last syllable's
%% (a, e, o the syllable's strong vowel, i and u weak, two strong vowels
%% two syllables: `mira' `míra', `duerme' `duérme', `lee' `lée'); a form of
%% one syllable takes none (`velo', `ponlo').
ty_stress_mark(VW, VW1) :-
    atom_chars(VW, Cs),
    (   member(C, Cs), memberchk(C, ['á', 'é', 'í', 'ó', 'ú']) -> VW1 = VW
    ;   ty_nuclei(Cs, 0, [], Ns), length(Ns, K), K >= 2
    ->  nth1(2, Ns, Nu),
        ty_nucleus_vowel(Nu, Cs, I),
        nth0(I, Cs, C0), ( memberchk(C0-C1, [a-'á', e-'é', i-'í', o-'ó', u-'ú']) -> true ; C1 = C0 ),
        length(Pre, I), append(Pre, [_|Post], Cs), append(Pre, [C1|Post], Cs1),
        atom_chars(VW1, Cs1)
    ;   VW1 = VW
    ).

%% The syllables' vowels, the last first: each a list of the vowels'
%% places, in order.
ty_nuclei([], _, Acc, Acc).
ty_nuclei([C|Cs], I, Acc, Ns) :-
    I1 is I + 1,
    (   ty_es_vowel(C, K)
    ->  (   Acc = [Cur|Rest], last(Cur, JL-KL), JL =:= I - 1, ( KL == weak ; K == weak )
        ->  append(Cur, [I-K], Cur1), Acc1 = [Cur1|Rest]
        ;   Acc1 = [[I-K]|Acc]
        )
    ;   Acc1 = Acc
    ),
    ty_nuclei(Cs, I1, Acc1, Ns).

ty_es_vowel(C, strong) :- memberchk(C, [a, e, o]), !.
ty_es_vowel(C, weak) :- memberchk(C, [i, u, 'ü']).

ty_nucleus_vowel(Nu, _, I) :-
    (   member(I-strong, Nu) -> true ; last(Nu, I-_) ).
%% A PHRASAL VERB (since 1.94.0, ty_phrasal/5: WordNet's throw_out, set_up,
%% come_up) is its verb's words and its particle after them: `The mayor
%% threw out the first ball.' is clause(throw_out, past, pos, np(mayor,
%% ...), np(ball, ...)); in the passive (since 1.143.0) a row of an
%% object has none (`The supernatant fat was skimmed off.'
%% clause(skim_off, pass(past), pos, np(fat, ...), none)). It is the verb
%% group's last clause, so reading
%% tries the plain verb first and the particle only where the rest is no
%% reading with it (`Walks about in his stockinged feet.'), and only in a
%% language with phrasal rows (`$ty_phrasal_made'/1, made with the verb
%% tables), and in reading only where the sentence has a particle's word
%% (`$ty_pparticle', ty_poss_flag/2). The words the word-sense check asks
%% of are none, the meaning being the phrase's. With the particle asked of every verb read and the
%% object of every clause, the round trips cost 0.5 % to 2.4 % more
%% inferences, a language with no row the most (1.94.0's first cut; read
%% with the meaning unbound where the IR gave it, English 129 %). A
%% particle is not the adposition a relative clause's gap moved to its
%% front (`the house in which the dog sleeps in' is no clause of sleep_in).
ty_verb_group(L, V, T, N, P, O, Js, Ws, S0, S) :-
    '$ty_vg_more'(L),
    (   ty_vg_phrasal(L, V, T, N, P, O, Js, Ws, S0, S)
    ;   ty_vg_adverb(L, V, T, N, P, O, Js, Ws, S0, S)
    ).

%% A language with a phrasal row or an adverb inside a verb's words
%% (`$ty_vg_more'/1, made with the verb tables), whose verb group has one
%% last clause for the two: as a clause each, the adverb's cost Spanish's
%% round trips 0.08 % more inferences (1.99.0's first cut).
%% A PHRASAL VERB'S OBJECT BEFORE ITS PARTICLE (since 1.148.0, Split the
%% particle): reading, the verb's words and its object with the particle
%% after it, where the sentence has the particle later (`Stack the books
%% up.', `He picked them up.'); writing, an object pronoun alone (`picked
%% them up', never `picked up them'). The particle waits in `$ty_vadv' as
%% v(Js, pt(Pt)) for the clause's adjunct part, which reads it right after
%% the object (ty_clause_part//4); a bare singular noun is no such object
%% (`The walls came tumbling down.'). In the one clause, after the one
%% lookup of the verb's rows: as a clause of its own, the bench's English
%% cost 0.39 % more inferences.
ty_vg_phrasal(L, V, T, N, P, O, Js, [], S0, S) :-
    '$ty_phrasal_made'(L),
    (   var(V)
    ->  \+ nb_current('$ty_pparticle', f(no)),
        ty_verb_words(L, B, T, N, P, _, S0, S1), S1 = [W1|R1], atom(W1),
        (   ty_phrasal(L, V, B, W1, K), Pt = W1, S = R1, Split = no
        ;   '$ty_pmulti'(W1, L, Pt, More), append(More, S, R1), ty_phrasal(L, V, B, Pt, K), Split = no
        ;   O \== none, ty_phrasal(L, V, B, Pt, K), K \== none, ty_pt_later(L, Pt, W1, R1),
            S = S1, Split = yes
        )
    ;   ty_phrasal(L, V, B, Pt, K),
        ty_pt_seq(L, Pt, PtWs),
        (   ty_verb_words(L, B, T, N, P, _, S0, S1), append(PtWs, S, S1), Split = no
        ;   K \== none, O \== none,
            (   var(S0)
            ->  nonvar(O), O = pron(_, _, _), ty_verb_words(L, B, T, N, P, _, S0, S)
            ;   ty_verb_words(L, B, T, N, P, _, S0, S), S = [W1|R1], atom(W1), ty_pt_later(L, Pt, W1, R1)
            ),
            Split = yes
        )
    ),
    (   Split == no
    ->  (   nonvar(T), T = pass(_) -> K \== none, O == none
        ;   ty_phrasal_ok(K, O)
        )
    ;   \+ ( nonvar(T), T = pass(_) ), b_setval('$ty_vadv', v(Js, pt(Pt)))
    ),
    \+ ( nonvar(Js), Js = gapped(Pt, _, _, _) ).

%% A particle's words (since 1.197.0: two for a WordNet verb of three,
%% `get rid of'), and whether they stand later than the word after the
%% verb, W1, which is not their first (a split object, `Take it for
%% granted.').
ty_pt_seq(L, Pt, Ws) :- ( '$ty_pwords'(Pt, L, Ws0) -> Ws = Ws0 ; Ws = [Pt] ).
ty_pt_later(L, Pt, W1, R1) :-
    (   '$ty_pwords'(Pt, L, [F|More])
    ->  W1 \== F, append(_, [F|R2], R1), append(More, _, R2), !
    ;   W1 \== Pt, memberchk(Pt, R1)
    ).

%% AN ADVERB INSIDE A VERB'S WORDS OR BEFORE THEM (since 1.99.0,
%% ty_adverb_inside/1: English `The area is well populated.', `The
%% detective carefully lifted some fingerprints.'), reading only: the
%% adverb after the verb's first or second word, or before its first,
%% where the verb's words go on past it, but not in an infinitive's words
%% (`to second base' is no base of second), before a command's verb (`Good
%% taste.' is no command to taste well) nor before a past verb of a clause
%% with no subject (`Chemically related.', `Linearly polarized radiation.'
%% are participles); it is the clause's first adjunct,
%% which the clause's adjuncts take (`$ty_vadv' holds it with the clause's
%% list of adjuncts: the adjuncts stand after the verb in a language with
%% the row; it is cleared as each text is read or written, ty_parse_reset/1,
%% and set only reading), and the writer puts it with the other adjuncts
%% (`The area is populated well.'). Tried only in a text with an adverb's word
%% (`$ty_padv', ty_poss_flag/2): tried at every verb read, the first cut
%% cost English's round trips 3.9 % more inferences. Since 1.166.0 it is
%% read back too where the IR's first adjunct is an adverb (the writer's
%% move, ty_vins_mark/3); tried wherever the adjuncts were bound, a chance
%% that binds them in part read `Regularly gives short weight.' as a
%% plural `gives' and the verb weight.
ty_vg_adverb(L, V, T, N, P, O, Js, Ws, S0, S) :-
    ty_adverb_inside(L), nonvar(S0), ( var(Js) -> true ; Js = [J1|_], nonvar(J1), J1 = adv(_) ),
    \+ nb_current('$ty_padv', f(no)),
    ty_vadv_split(L, S0, K, M, S1),
    \+ ty_vadv_qp_adj(L, K, S0),
    \+ ty_clitic_pron(L, V, O),
    (   ty_verb_words(L, V, T, N, P, Ws, S1, S)
    ;   ty_vg_phrasal(L, V, T, N, P, O, Js, Ws, S1, S)
    ),
    length(S1, N1), length(S, N2), N1 - N2 > K,
    \+ ty_vadv_unsaid(Js, T, K),
    b_setval('$ty_vadv', v(Js, adv(M))).

%% No adverb before the verb whose word is an adjective's too, right after
%% a quantifier pronoun that takes adjectives after it (since 1.164.0:
%% `Everything bad happened to him.' is the pronoun's adjective, not `bad'
%% as an adverb of `happened').
ty_vadv_qp_adj(L, 0, [A|_]) :-
    nb_current('$ty_csubj', Sb), nonvar(Sb), Sb = qp(Q, K), '$ty_qp_adj'(L, Q, K),
    ty_word_class(L, adjective, A).

ty_vadv_unsaid(Js, T, K) :-
    nb_current('$ty_command', X), compound(X), X =.. [F, C],
    arg(6, C, J), J == Js,
    ( F == i -> true ; K == 0, ( F == c -> true ; F == z, T == past, \+ nb_current('$ty_zadv', on) ) ).

%% The words with one adverb taken out, K the words before it. An adverb
%% that may begin a verb's form too (`well', `long', and WordNet's `see')
%% is one only where a verb's form, a participle or a passive's word
%% stands after it (`was well developed', `are well known', `has long been
%% forgotten'): `did not see a red book' tried
%% `see' as an adverb, and the round trips cost 3.8 % more.
%% Inside the verb's words only after a tense pattern's first word (`has',
%% `will', or `was' while a passive is read, '$ty_tfirst'/2), and never an
%% adposition's word (`in', `up').
ty_vadv_split(L, [A|R], 0, M, R) :- ty_vadv_word(L, A, R, M).
ty_vadv_split(L, [W1, A|R], 1, M, [W1|R]) :-
    atom(W1), '$ty_tfirst'(W1, L), ty_vadv_word(L, A, R, M).
ty_vadv_split(L, [W1, W2, A|R], 2, M, [W1, W2|R]) :-
    atom(W1), '$ty_tfirst'(W1, L), ty_vadv_word(L, A, R, M).

ty_vadv_word(L, A, R, M) :-
    atom(A), ty_adverb(L, M, A), \+ ty_vadv_adposition(L, A, R), \+ '$ty_padv'(A, L),
    (   '$ty_vfirst'(A, L, _)
    ->  R = [Nx|_], atom(Nx),
        ( '$ty_vfirst'(Nx, L, _) -> true ; '$ty_pword'(Nx, L) -> true ; ty_participle(L, _, Nx) -> true )
    ;   true
    ).

%% An adposition's word, as the verb group's adverb: one of one word, or
%% the first of several whose others follow (since 1.211.0: `ever', the
%% first word of `ever since', is an adverb before a verb, `Ever hoping to
%% strike it rich.', `He ever hopes.').
ty_vadv_adposition(L, A, R) :-
    ty_word_class(L, adposition, A),
    (   ty_adposition(L, _, [A]) -> true
    ;   ty_adposition(L, _, [A|More]), More \== [], append(More, _, R) -> true
    ;   \+ ( ty_adposition(L, _, [A|_]) )
    ).

%% A phrasal verb's object as its row says (none, or one to come, as
%% ty_valency/3 has bound it), and no pronoun: English puts one before the
%% particle (`threw it out'), which no row reads yet.
ty_phrasal_ok(K, O) :-
    (   O == none -> K \== object
    ;   K \== none, \+ ( nonvar(O), O = pron(_, _, _) )
    ).

%% Writing, an object pronoun of a verb with no complement, in a clitic
%% language.
ty_clitic_pron(L, V, O) :-
    nonvar(O), O = pron(_, _, _),
    ty_clitic(L, o),
    \+ ( nonvar(V), ty_complement(L, V, _) ).

%% Reading, a clitic is tried where the sentence has a pronoun's word
%% (`$ty_ppron').
ty_clitic_slot(L, O) :-
    ty_clitic(L, o),
    (   var(O) -> \+ nb_current('$ty_ppron', f(no)) ; O = pron(_, _, _) ).

ty_clitic_verb(L, V, T, N, P, O, Pos, S0, S) :-
    (   var(S0)
    ->  ty_verb_form(L, V, T, N, P, VWs0),
        ty_part_agree(L, T, O, VWs0, VWs),
        ty_neg_split(L, VWs, Neg, Pos),
        ty_pron_words(L, o, O, Cl),
        append([Neg, Cl, Pos, S], S0)
    ;   ty_neg_split(L, S0, Neg, S1),
        between(1, 2, KC), length(Cl, KC), append(Cl, S2, S1),
        once(ty_pron_words(L, o, _, Cl)),
        between(1, 4, KV), length(Pos, KV), append(Pos, S, S2),
        append(Neg, Pos, VWsA),
        ty_neg_split(L, VWsA, Neg1, _), Neg1 == Neg,
        ty_part_unagree(L, VWsA, VWs),
        ty_verb_agree(L, V, T, N, P, VWs),
        ty_pron_words(L, o, O, Cl),
        ty_part_agree(L, T, O, VWs, VWsA1), VWsA1 == VWsA
    ),
    \+ ty_complement(L, V, _).

%% A PARTICIPLE AGREES WITH AN OBJECT CLITIC before it where the template
%% says so (ty_participle_agrees(L, clitic): Italian `l'ha vista', `li ha
%% visti', French `il l'a vue'): the last word of the form, the
%% participle, takes the ending ty_participle_ending/5 gives the clitic's
%% gender and number; a masculine singular has none. Reading, the words
%% read are taken back to the form (ty_part_unagree/3, each ending a
%% candidate) and written again to be held to what was read.
ty_part_agree(L, T, O, D, A) :-
    (   ty_participle_agrees(L, clitic),
        ty_tense_participle(L, T),
        ty_part_features(L, O, G, N)
    ->  append(Front, [DW], D),
        (   ty_participle_ending(L, G, N, From, To),
            atom_concat(Stem, From, DW), atom_concat(Stem, To, AW)
        ;   \+ ty_participle_ending(L, G, N, _, _), AW = DW
        ),
        append(Front, [AW], A)
    ;   A = D
    ).

ty_part_unagree(_, A, A).
ty_part_unagree(L, A, D) :-
    ty_participle_agrees(L, clitic),
    append(Front, [AW], A),
    ty_participle_ending(L, _, _, From, To), To \== From,
    atom_concat(Stem, To, AW), atom_concat(Stem, From, DW),
    append(Front, [DW], D).

%% A third person's gender (a neuter is masculine) and number.
ty_part_features(L, O, G, N) :-
    nonvar(O), O = pron(3, _, _),
    ty_pron_here(L, O, pron(3, N, K)),
    (   K == f -> G = f ; var(K) -> G = K ; G = m ).

%% The negation's words at the start of a verb's words, and the rest.
ty_neg_split(L, Ws, Neg, Rest) :-
    (   ty_negation(L, _, _, Neg, _), Neg = [_|_], append(Neg, Rest, Ws)
    ->  true
    ;   Neg = [], Rest = Ws
    ).

%% Reading, the words are taken first and looked up (one to four of them),
%% so a table of thousands of verbs is asked by the words read; writing,
%% the form is looked up by its meaning and its words written.
ty_verb_words(L, V, T, N, P, Words, S0, S) :-
    (   nonvar(S0)
    ->  between(1, 4, K), length(Words, K), append(Words, S, S0),
        ty_verb_agree(L, V, T, N, P, Words)
    ;   ty_verb_form(L, V, T, N, P, Words),
        append(Words, S, S0)
    ).

%% A verb read agrees with its subject's number; in a repair, one that
%% does not is a fault.
ty_verb_agree(L, V, T, N, P, Words) :-
    (   ty_verb_form(L, V, T, N, P, Words)
    *-> true
    ;   nb_current('$ty_lenient', yes), nonvar(N),
        ty_other_number(N, N1),
        ty_verb_form(L, V, T, N1, P, Words),
        ty_fault(agreement(verb, Words))
    ).

ty_other_number(sg, pl).
ty_other_number(pl, sg).

%% A form the template lists, or a negative its negation rule makes from a
%% positive form it lists; of a person, by the person's rule where no row
%% gives it (ty_person_form/5).
ty_verb_form(L, V, T, N, P, Words) :-
    ty_person_form(L, T, N, ty_verb_form_n(L, V, T, P), Words).

ty_verb_form_n(L, V, T, P, N, Words) :-
    ty_verb_plain(L, V, T, P, N, Words).
ty_verb_form_n(L, V, T, neg, N, Words) :-
    ty_negation(L, T0, N0, Neg, Form),
    append(Neg, Pos, Words),
    ( Form == same -> T1 = T, N1 = N ; Form = form(T1, N1) ),
    ty_verb_plain(L, V, T1, pos, N1, Pos),
    ty_tense_fit(T0, T),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N),
    \+ ty_verb(L, V, T, N, neg, _),
    \+ ty_tense_form(L, T, _, neg, _).

%% A form of the table, or one a ty_tense_form/5 row makes of words and
%% another form (English `will see', `has seen', Spanish `ha visto'); the
%% table's own row wins.
ty_verb_plain(L, V, T, P, N, Words) :-
    ty_verb_row(L, V, T, N, P, Words).
ty_verb_plain(L, V, T, P, N, Words) :-
    ty_tense_may(L, Words),
    ty_tense_pattern_at(L, Words, T, N0, P, Pattern, C),
    ty_imperative_ok(T),
    ty_values(agreement, Ns), member(N, Ns), ty_fits(N0, N),
    ty_tense_words(Pattern, L, V, Words),
    ty_class_ok(L, V, C),
    \+ ty_verb(L, V, T, N, P, _).

%% A tense's pattern, of every verb (C none) or of a class of verbs
%% (ty_class_tense_form/6: Italian `essere', `è andato').
%% Reading, a pattern is tried only where the words begin with one's first
%% word (`$ty_tfirst'/2, made with the verb tables), and never for no
%% words: no pattern is empty. An imperative pattern that begins with a
%% form makes `$any' a rule, true only while a command is read
%% (ty_vfirst_make/1): as a fact, English's [form(present, pl)] made every
%% verb reading try every pattern, the round trips 16.5 % dearer, and a
%% third branch here for it cost Spanish, which has no command, 0.8 %
%% (1.82.0's first cuts).
ty_tense_may(L, Words) :-
    (   '$ty_vfirst_made'(L), nonvar(Words), Words = [W|_], atom(W)
    ->  ( '$ty_tfirst'(W, L) -> true ; '$ty_tfirst'('$any', L) )
    ;   Words \== []
    ).

%% A pattern a clause may take now: with its tense unbound and no passive
%% being read, of a language with a passive, an active one
%% ('$ty_tact'/6, made with the verb tables: English `do not' read beside
%% the 22 passive rows cost `The boys do not see the dogs.' 1 303
%% inferences more, 1.98.0's first cut).
%% Reading a passive with no word of a progressive passive's ahead
%% ('$ty_pprog' off: English `being'), its patterns but those
%% ('$ty_tnpp'/6: the 12 rows tried in every passive cost `The steady state
%% theory has been abandoned in favor of the big bang theory.' 3.6 % more,
%% 1.103.0's first cut).
ty_tense_pattern_now(L, T, N0, P, Pattern, C) :-
    (   var(T), '$ty_pass_made'(L), \+ nb_current('$ty_pass', on), \+ nb_current('$ty_prog', on)
    ->  '$ty_tact'(L, T, N0, P, Pattern, C)
    ;   '$ty_pprog_made'(L), nb_current('$ty_pprog', off), ( var(T) -> true ; T = pass(T1), var(T1) )
    ->  '$ty_tnpp'(L, T, N0, P, Pattern, C)
    ;   ty_tense_pattern(L, T, N0, P, Pattern, C)
    ).

ty_pass_prog(T) :- nonvar(T), T = pass(T1), nonvar(T1), T1 = prog(_).

%% Reading, the patterns whose first word is the words' first, and those
%% that begin with a form, in their order (since 1.108.0: '$ty_tpw'/8,
%% made with the verb tables, its kind act, pass, prog or pprog for the
%% gates of ty_tense_pattern_now/6). Each pattern is tried for each
%% agreement before its words: walked whole, the modals' 40 rows cost `The
%% steady state theory has been abandoned in favor of the big bang
%% theory.' 36 % more (1.108.0's first cut). Words of a known count whose
%% first is not known yet (a question's moved verb, read leniently) take
%% no pattern of more items than words, as each item is a word at least:
%% the modals' patterns cost the repair of `Sees the boy the dog?' three
%% times its inferences.
ty_tense_pattern_at(L, Words, T, N0, P, Pattern, C) :-
    (   '$ty_tpw_made'(L), nonvar(Words), Words = [W|_], atom(W)
    ->  ( '$ty_tpk'(W, L) -> K = W ; K = '$none' ),
        (   var(T), '$ty_pass_made'(L), \+ nb_current('$ty_pass', on), \+ nb_current('$ty_prog', on)
        ->  '$ty_tpw'(L, K, act, T, N0, P, Pattern, C)
        ;   '$ty_pprog_made'(L), nb_current('$ty_pprog', off), ( var(T) -> true ; T = pass(T1), var(T1) )
        ->  '$ty_tpw'(L, K, Kind, T, N0, P, Pattern, C), Kind \== pprog
        ;   '$ty_tpw'(L, K, _, T, N0, P, Pattern, C)
        )
    ;   is_list(Words)
    ->  length(Words, NW),
        ty_tense_pattern_now(L, T, N0, P, Pattern, C),
        length(Pattern, NP), NP =< NW
    ;   ty_tense_pattern_now(L, T, N0, P, Pattern, C)
    ).

ty_tense_whole(L, T) :-
    \+ ty_verb(L, _, T, _, _, _),
    \+ ty_class_tense_form(L, _, T, _, _, _),
    ty_tense_form(L, T, _, pos, _), ty_tense_form(L, T, _, neg, _),
    forall(ty_tense_form(L, T, N, _, Ws),
           ( N == any,
             forall(( member(X, Ws), \+ atom(X) ),
                    ( X == participle -> true
                    ; nonvar(X), X = form(T1, _), ty_values(core_tense, Cs), memberchk(T1, Cs) ) ) )).

%% A pattern's item that is a word (ing and participle are slots: a
%% gerund's pattern is [ing], since 1.137.0).
ty_pattern_word(W) :- atom(W), W \== ing, W \== participle.

ty_pattern_kind(T, pprog) :- ty_pass_prog(T), !.
ty_pattern_kind(T, pass) :- nonvar(T), T = pass(_), !.
ty_pattern_kind(T, prog) :- nonvar(T), T = prog(_), !.
ty_pattern_kind(_, act).

ty_tense_pattern(L, T, N0, P, Pattern, none) :- ty_tense_form(L, T, N0, P, Pattern).
ty_tense_pattern(L, T, N0, P, Pattern, C) :- ty_class_tense_form(L, C, T, N0, P, Pattern).

ty_class_ok(L, V, C) :-
    (   C == none -> \+ ( ty_verb_class(L, V, C1), ty_class_tense_form(L, C1, _, _, _, _) )
    ;   ty_verb_class(L, V, C)
    ).

%% A pattern's words: a word as it is; form(T, N) the verb's own positive
%% form (looked up by its words where they are given); participle the
%% verb's participle. Each item is a clause of ty_tense_item/5, found by
%% its first argument (since 1.220.0: as a chain of if-then-elses each
%% item paid a step a test, and the made(T, N) test 1.220.0 added cost a
%% reading of 16 000's set 7 664 inferences, a line lost to the limit).
ty_tense_words([], _, _, []).
ty_tense_words([I|Is], L, V, Words) :-
    ty_tense_item(I, L, V, Words, Rest),
    ty_tense_words(Is, L, V, Rest).

ty_tense_item(form(T, N), L, V, Words, Rest) :- !,
    (   is_list(Words)
    ->  append(Ws, Rest, Words), Ws = [_|_], ty_verb_row(L, V, T, N, pos, Ws)
    ;   ty_verb_row(L, V, T, N, pos, Ws), append(Ws, Rest, Words)
    ).
ty_tense_item(participle, L, V, Words, Rest) :- !,
    Words = [W|Rest], ty_participle_word(L, V, W).
ty_tense_item(ing, L, V, Words, Rest) :- !,
    Words = [W|Rest], ty_ing_word(L, V, W).
ty_tense_item(participle(subject), L, V, Words, Rest) :- !,
    Words = [W|Rest],
    (   atom(W)
    ->  ty_part_base(L, W, W0), ty_participle_word(L, V, W0), ty_subject_part(L, W0, W)
    ;   ty_participle_word(L, V, W0), ty_subject_part(L, W0, W)
    ).
ty_tense_item(agree(A), L, _, Words, Rest) :- !,
    Words = [W|Rest], ty_subject_part(L, A, W).
ty_tense_item(made(T, N), L, V, Words, Rest) :- !,
    Words = [W|Rest], ty_made_word(L, V, T, N, W).
ty_tense_item(I, _, _, Words, Rest) :-
    Words = [I|Rest].

%% A FORM A RULE MAKES (since 1.220.0; a pattern's item made(T, N)): of
%% a verb's form Base, To where From ends it, where the rule's test holds
%% (ty_form_rule/7). Reading, the word read is undone by each rule whose
%% To ends it, the base looked up, and the form made again from that base
%% must be the word: the first rule that fits the base and holds is the
%% one that makes it (`toques' is `toco''s, `toces' is no form). The rows
%% of a form have one base. Only a pattern names it, so it costs no
%% statement anything.
ty_made_word(L, V, T, N, W) :-
    (   atom(W)
    ->  ty_form_rule(L, T, N, form(BT, BN), From, To, _),
        atom_concat(Stem, To, W),
        atom_concat(Stem, From, B),
        ty_verb_form(L, V, BT, BN, pos, [B]),
        ty_made_of(L, V, T, N, B, W1), W1 == W
    ;   once(ty_form_rule(L, T, N, form(BT, BN), _, _, _)),
        ty_verb_form(L, V, BT, BN, pos, [B]),
        ty_made_of(L, V, T, N, B, W)
    ).

ty_made_of(L, V, T, N, B, W) :-
    ty_form_rule(L, T, N, _, From, To, Test),
    atom_concat(Stem, From, B),
    ty_made_test(L, V, Stem, Test), !,
    atom_concat(Stem, To, W).

ty_made_test(_, _, _, none) :- !.
ty_made_test(L, V, Stem, form(T, N)-E) :-
    atom_concat(Stem, E, W),
    once(ty_verb_form(L, V, T, N, pos, [W])).

%% A verb's participle: its ty_participle/3 row, else the form
%% ty_participle_like/3 names (English `walked' for `walk').
ty_participle_word(L, V, W) :-
    (   ty_participle(L, V, W)
    ;   ty_participle_like(L, T, N),
        ty_verb_row(L, V, T, N, pos, [W]),
        \+ ty_participle(L, V, _)
    ).

%% A tense made of words and a participle; one made so at all.
ty_tense_participle(L, T) :-
    ty_tense_pattern(L, T, _, _, Pattern, _),
    (   memberchk(participle, Pattern) ; memberchk(participle(_), Pattern)
    ;   ty_split_place(L, end), Pattern = [_, _|_]
    ), !.

ty_tense_made(L, T) :- ty_tense_pattern(L, T, _, _, _, _), !.

%% A PARTICIPLE THAT AGREES WITH THE SUBJECT (a pattern's participle(subject):
%% Italian `La ragazza è andata', French `Les filles sont allées'): the
%% verb's part sets `$ty_csubj' to its clause's subject just before it;
%% writing, the subject's gender and number choose the ending
%% (ty_participle_ending/5); reading, the ending read binds what the
%% subject leaves open (`Sono andata': pron(1, sg, f)), and a subject not
%% read yet (it follows the verb) is not held to it.
ty_subject_part(L, W0, W) :-
    (   nb_current('$ty_csubj', S), ty_subject_gn(L, S, G, N)
    ->  (   var(W), var(G) -> G1 = m ; G1 = G ),
        ty_part_form(L, G1, N, W0, W)
    ;   atom(W) -> ty_part_form(L, _, _, W0, W)
    ;   W = W0
    ).

ty_subject_gn(L, S, G, N) :-
    nonvar(S),
    (   S = np(M, N, _, _) -> ( once(ty_noun(L, M, G0, _, _, _)), memberchk(G0, [m, f]) -> G = G0 ; G = m )
    ;   S = pron(_, N, K) -> ( K == f -> G = f ; var(K) -> G = K ; G = m )
    ;   S = name(Nm) -> N = sg, ( ty_name_row(L, Nm, G0, _), memberchk(G0, [m, f]) -> G = G0 ; true )
    ;   S = qp(_, _) -> N = sg
    ;   S = rel(H, _) -> ty_subject_gn(L, H, G, N)
    ;   S = of(_, H) -> ty_subject_gn(L, H, G, N)
    ;   S = gap(H, _, _) -> ty_subject_gn(L, H, G, N)
    ;   ty_coord_np(S, K, Xs) -> ty_coord_gn(L, K, Xs, G, N)
    ;   S == same -> ty_same_subject(S1), ty_subject_gn(L, S1, G, N)
    ).

%% A coordination's gender and number (since 1.59.0): and's plural, f
%% where every item is f, else m; or's its last item's.
ty_coord_gn(L, and, Xs, G, pl) :-
    findall(G0, ( member(X, Xs), ty_subject_gn(L, X, G0, _) ), Gs),
    ( Gs \== [], forall(member(G1, Gs), G1 == f) -> G = f ; G = m ).
ty_coord_gn(L, or, Xs, G, N) :- last(Xs, X), ty_subject_gn(L, X, G, N).
ty_coord_gn(L, rather, [X|_], G, N) :- ty_subject_gn(L, X, G, N).

ty_part_form(L, G, N, W0, W) :-
    (   ty_participle_ending(L, G, N, From, To),
        atom_concat(Stem, From, W0), atom_concat(Stem, To, W)
    ;   ( var(G) -> G = m ; true ),
        \+ ty_participle_ending(L, G, N, _, _), W = W0
    ).

%% The participle's plain form of a form read: itself, or with an ending
%% put back.
ty_part_base(_, W, W).
ty_part_base(L, W, W0) :-
    ty_participle_ending(L, _, _, From, To), To \== From,
    atom_concat(Stem, To, W), atom_concat(Stem, From, W0).

%% A verb's row. Reading (its last word given), the rows are asked by the
%% words alone, through `$ty_vrow'/6 (the words joined, an atom, its first
%% argument): the table's own index on a list of words finds the first row
%% at once, but its every other answer walked the rows -- 2.6 milliseconds
%% for all the rows of Spanish `ve' with 76 000 rows loaded (1.40.0; 1.8 ms
%% with 57 000 through 1.39.0), the reader's greatest cost -- and a miss
%% walked them too. Since 1.175.0 one test, the words ground: a reading
%% whose last word is given and some other not asks the table as any other
%% reading does (ty_last_given/1 and ground/1 at each lookup cost each
%% language's bench 160 000 to 230 000 inferences).
ty_verb_row(L, V, T, N, P, Words) :-
    (   ground(Words), '$ty_vfirst_made'(L), is_list(Words)
    ->  atomic_list_concat(Words, ' ', Key),
        '$ty_vrow'(Key, L, V, T1, N1, P1),
        T1 = T, N1 = N, P1 = P
    ;   ty_verb(L, V, T, N, P, Words)
    ).

%% Every verb row by its words joined (`$ty_vrow'/6: Key, L, Meaning,
%% Tense, Number, Polarity) and every meaning by a form's first word
%% (`$ty_vfirst'/3), in the table's order and each once, of a language
%% typology_load/1 loaded, made as it loads (`$ty_vfirst_made'/1); a
%% language whose rows were asserted (a test's) has none, and its table is
%% asked as it is.
:- dynamic('$ty_vfirst'/3).
:- dynamic('$ty_vrow'/6).
:- dynamic('$ty_vfirst_made'/1).
:- dynamic('$ty_phrasal_made'/1).
:- dynamic('$ty_float_made'/1).
:- dynamic('$ty_adj_last'/2).
:- dynamic('$ty_part_made'/1).
:- dynamic('$ty_partw'/3).
%% A language with a ty_predeterminer/3 row (since 1.118.0).
:- dynamic('$ty_predet_made'/1).
%% A language with a definite article (since 1.149.0), where bare noun
%% phrases joined may be a possessor.
:- dynamic('$ty_barej_made'/1).
:- dynamic('$ty_pdw'/3).
%% A language with a ty_pronoun(L, r, Words, Conditions) row (since 1.126.0).
:- dynamic('$ty_refl_made'/1).
%% Each word of a language's ty_pronoun/4 rows, and each row by its first
%% word (since 1.126.0), so that a test of a word asks no walk of the rows.
:- dynamic('$ty_pron_word'/2).
:- dynamic('$ty_pron_rowf'/3).
%% A number's article word, its number and its noun's (since 1.127.0).
:- dynamic('$ty_count_word'/4).
:- dynamic('$ty_ordcount'/3).
:- dynamic('$ty_cnt'/3).
:- dynamic('$ty_infm1'/3).
%% A language with a ty_adjective_group/2 row (since 1.127.0), and the
%% article words of its definiteness of a plural.
:- dynamic('$ty_group_made'/1).
%% A language with a ty_hyphen_word/2 row (since 1.129.0), and the
%% hyphenated words whose rows were made.
:- dynamic('$ty_hyph_made'/1).
%% The words of a language's group adjectives (ty_adjective_list(L, group,
%% Base)), and the verbs of its of_adjunct and of_object lists.
:- dynamic('$ty_group_listed'/2).
:- dynamic('$ty_ofv'/3).
:- dynamic('$ty_hyph_done'/2).
:- dynamic('$ty_group_article'/2).
%% A language with a ty_comparative/4 row (since 1.120.0), its endings'
%% words and its irregular comparatives' words, and (since 1.166.0) the
%% texts a text's search asks for, an ending's last letters and a space or
%% an irregular one's word between two.
:- dynamic('$ty_cmp_made'/1).
:- dynamic('$ty_end_adv'/2).
:- dynamic('$ty_cmp_end'/2).
:- dynamic('$ty_cmp_irr'/2).
:- dynamic('$ty_cmp_key'/2).
%% A language with an infinitive's mark (since 1.96.0): the infinitive's
%% readings after a noun, an adjective and an object and of purpose with no
%% mark are asked only of it, one call where a language with none paid
%% each. A language whose infinitive has no mark before it (Spanish `ver',
%% German `den Hund zu sehen') reads one as a verb's object and after
%% ty_purpose_mark/2's words (since 1.97.0), never in those places.
:- dynamic('$ty_inf_made'/1).
:- dynamic('$ty_inf_be'/1).
%% A language with the copula's gerund (since 1.158.0), and its first word.
:- dynamic('$ty_ger_be'/2).
:- dynamic('$ty_ger_made'/1).
%% A language with a command list (since 1.140.0), and each verb of it no
%% row has, '$ty_cmdv'(Verb, L).
:- dynamic('$ty_cmd_made'/1).
%% A language with a time list (since 1.140.0).
:- dynamic('$ty_time_made'/1).
:- dynamic('$ty_qp_adj'/3).
:- dynamic('$ty_recip_made'/1).
:- dynamic('$ty_cmdv'/2).
%% The first words of a language's infinitives (since 1.97.0): its
%% ty_verb/6 rows of the tense infinitive, its ty_tense_form/5 row's first
%% word (English `to', German `zu'); a text with one may hold an infinitive
%% (`$ty_pinf').
:- dynamic('$ty_vinf'/2).
%% A language with a passive's ty_tense_form/5 row (since 1.98.0), whose
%% clauses ty_passive//2 tries.
:- dynamic('$ty_pass_made'/1).
%% A language with a progressive's ty_tense_form/5 row (since 1.102.0).
:- dynamic('$ty_prog_made'/1).
:- dynamic('$ty_ingw'/2).
%% A verb of a ty_verb_list(L, complement, Base) row (since 1.100.0), whose
%% object ty_object//4 may read with its complement.
:- dynamic('$ty_ocv'/2).
%% A verb of a ty_verb_list(L, object_bare, Base) row (since 1.142.0), whose
%% object's infinitive ty_object//4 may read with no mark.
:- dynamic('$ty_barev'/2).
:- dynamic('$ty_ocpw'/2).
%% A verb of a ty_verb_list(L, two_objects, Base) row (since 1.117.0),
%% whose objects ty_object//4 may read as two.
:- dynamic('$ty_iov'/2).
:- dynamic('$ty_iovp'/2).
%% A verb of a ty_verb_list(L, linking, Base) row (since 1.122.0), whose
%% complement ty_object//4 may read as a predicate of its subject.
:- dynamic('$ty_scv'/2).
:- dynamic('$ty_thatv'/2).
%% A verb of a ty_verb_list(L, person_clause, Base) row (since 1.196.0),
%% whose objects ty_object//4 may read as a person and a clause.
:- dynamic('$ty_pcv'/2).
%% The word of a modal or of the future or the conditional before a verb's
%% plain form (since 1.196.0: English `will', `can', `may'), which
%% ty_modal_noun_fits/3 asks.
:- dynamic('$ty_modalw'/2).
%% A verb of ty_verb_list(L, question, Base) (since 1.158.0).
:- dynamic('$ty_askv'/2).
%% A verb of ty_verb_list(L, question_only, Base) (since 1.159.0).
:- dynamic('$ty_askonly'/2).
%% A word of a ty_measure_adverb/2 row's adverb, and its meaning (since
%% 1.159.0).
:- dynamic('$ty_measw'/3).
%% An adverb that grades an equative and its words, by its first word
%% (since 1.197.0, the template's ty_adjective_list(L, equative_grade,
%% Adverbs)).
:- dynamic('$ty_eqgrade'/4).
:- dynamic('$ty_vg_more'/1).
%% The words a passive's participle follows in its patterns (English `is',
%% `was', `be', `been'); a text with one ahead may hold a passive
%% (ty_pass_ahead//1).
:- dynamic('$ty_pword'/2).
%% A language whose verb's last part may be two words (since 1.106.0:
%% German `gesehen worden'), the last word of such a pattern, which
%% ty_split_rest//5 then reads after the participle.
:- dynamic('$ty_rest2'/2).
%% A language's active tense patterns, where it has a passive
%% (ty_tense_pattern_now/6).
:- dynamic('$ty_tact'/6).
%% A language with a progressive passive's row (since 1.103.0), its
%% patterns but those ('$ty_tnpp'/6), and the words only those rows have
%% (English `being'): a passive tries the rows only where one is ahead.
:- dynamic('$ty_pprog_made'/1).
:- dynamic('$ty_tnpp'/6).
:- dynamic('$ty_pprw'/2).
:- dynamic('$ty_particle'/2).
%% A particle of two words (since 1.197.0, a WordNet verb of three words:
%% get_rid_of's rid_of), its words, and by its first word.
:- dynamic('$ty_pwords'/3), dynamic('$ty_pmulti'/4).
%% A particle's word that is an adverb's or an adposition's of the closed
%% words (since 1.130.0), gated by the clause's verb (ty_padv_ok/2).
:- dynamic('$ty_padv'/2).
%% A word that is a noun's singular and another noun's plural (since
%% 1.130.0): `hands', `eyes', `arms'; read as the plural first, in a
%% language whose template has a ty_noun_list(L, singular_first, Base) row
%% (English: a noun's meaning is its word there, where in the others one
%% meaning has several words, and the clause that cuts would hide them
%% from the writer: Italian wrote `pericolosità' for `pericolo').
:- dynamic('$ty_both'/2).

%% Each particle of L's phrasal rows, once.
ty_particle_of(L, Pt) :- setof(Pt0, ty_phrasal_particle(L, Pt0), Pts), member(Pt, Pts).
ty_phrasal_particle(L, Pt) :- ty_phrasal(L, _, _, Pt, _).
:- dynamic('$ty_tfirst'/2).
:- dynamic('$ty_tpw'/8), dynamic('$ty_tpk'/2), dynamic('$ty_tpw_made'/1), dynamic('$ty_tcheck'/2), dynamic('$ty_short_made'/1), dynamic('$ty_shortw'/2).
:- dynamic('$ty_avj'/4), dynamic('$ty_avj_made'/1).
:- dynamic('$ty_readas'/4), dynamic('$ty_readas_made'/1).

%% Whether a verb's form may begin with W (the words around a word with
%% several meanings).
ty_verb_begins(L, W) :-
    (   atom(W), '$ty_vfirst_made'(L) -> once('$ty_vfirst'(W, L, _)) ; true ).

%% The rows of L go by a walk of retract/1, not by retractall/1: with the
%% first argument unbound, cocolog 3.73.2's retractall/1 took 70 s to take
%% 20 000 rows that stand after 100 000 others (4.7 s where they stand
%% first), and English's rows, at the end after a reload, 180 s at a third
%% load (1.57.0). The walk takes them in 0.01 s.
ty_vfirst_make(L) :-
    forall(retract('$ty_vfirst'(_, L, _)), true),
    forall(retract('$ty_vrow'(_, L, _, _, _, _)), true),
    retractall('$ty_tfirst'(_, L)),
    retractall('$ty_vfirst_made'(L)),
    retractall('$ty_phrasal_made'(L)),
    retractall('$ty_float_made'(L)),
    retractall('$ty_adj_last'(_, L)),
    retractall('$ty_part_made'(L)),
    retractall('$ty_partw'(_, L, _)),
    retractall('$ty_predet_made'(L)),
    retractall('$ty_barej_made'(L)),
    retractall('$ty_pdw'(_, L, _)),
    retractall('$ty_refl_made'(L)),
    retractall('$ty_pron_word'(L, _)),
    retractall('$ty_pron_rowf'(L, _, _)),
    retractall('$ty_count_word'(L, _, _, _)),
    retractall('$ty_ordcount'(_, L, _)),
    retractall('$ty_cnt'(_, L, _)),
    retractall('$ty_infm1'(_, L, _)),
    retractall('$ty_group_made'(L)),
    retractall('$ty_hyph_made'(L)),
    retractall('$ty_group_listed'(L, _)),
    retractall('$ty_ofv'(_, L, _)),
    retractall('$ty_hyph_done'(L, _)),
    retractall('$ty_group_article'(L, _)),
    retractall('$ty_cmp_made'(L)),
    retractall('$ty_cmp_end'(_, L)),
    retractall('$ty_cmp_irr'(_, L)),
    retractall('$ty_cmp_key'(L, _)),
    retractall('$ty_vg_more'(L)),
    retractall('$ty_particle'(_, L)),
    retractall('$ty_pwords'(_, L, _)), retractall('$ty_pmulti'(_, L, _, _)),
    retractall('$ty_padv'(_, L)),
    forall('$ty_both'(BW, L),
           ( forall(retract(ty_noun_form(L, _, _, _, _, BW)), true),
             forall(retract((ty_noun_form(L, _, _, _, _, BW) :- !, fail)), true) )),
    retractall('$ty_both'(_, L)),
    retractall('$ty_inf_made'(L)),
    retractall('$ty_inf_be'(L)),
    retractall('$ty_ger_be'(L, _)),
    retractall('$ty_ger_made'(L)),
    retractall('$ty_cmd_made'(L)),
    retractall('$ty_time_made'(L)),
    retractall('$ty_qp_adj'(L, _, _)),
    retractall('$ty_recip_made'(L)),
    forall(retract('$ty_cmdv'(_, L)), true),
    retractall('$ty_vinf'(_, L)),
    retractall('$ty_pass_made'(L)),
    retractall('$ty_prog_made'(L)),
    retractall('$ty_ingw'(_, L)),
    retractall('$ty_ocv'(_, L)),
    retractall('$ty_barev'(_, L)),
    retractall('$ty_ocpw'(_, L)),
    retractall('$ty_iov'(_, L)),
    retractall('$ty_scv'(_, L)),
    retractall('$ty_thatv'(_, L)),
    retractall('$ty_askv'(_, L)),
    retractall('$ty_askonly'(_, L)),
    retractall('$ty_pcv'(_, L)), retractall('$ty_modalw'(_, L)),
    retractall('$ty_measw'(_, L, _)),
    retractall('$ty_eqgrade'(_, L, _, _)),
    retractall('$ty_pword'(_, L)),
    retractall('$ty_tact'(L, _, _, _, _, _)),
    retractall('$ty_pprog_made'(L)),
    retractall('$ty_tnpp'(L, _, _, _, _, _)),
    retractall('$ty_pprw'(_, L)),
    retractall('$ty_tpw'(L, _, _, _, _, _, _, _)),
    retractall('$ty_tpk'(_, L)),
    retractall('$ty_tpw_made'(L)),
    retractall('$ty_tcheck'(_, L)),
    retractall('$ty_short_made'(L)),
    retractall('$ty_shortw'(_, L)),
    forall(( ty_short_form(L, _, SW), \+ '$ty_shortw'(SW, L) ), assertz('$ty_shortw'(SW, L))),
    ( once(ty_short_form(L, _, _)) -> assertz('$ty_short_made'(L)) ; true ),
    retractall('$ty_avj'(_, L, _, _)),
    retractall('$ty_avj_made'(L)),
    forall(( ty_adverb(L, _, AJ), atom(AJ), atomic_list_concat([AJ1, AJ2|AJs], ' ', AJ), \+ '$ty_avj'(AJ1, L, [AJ2|AJs], AJ) ),
           assertz('$ty_avj'(AJ1, L, [AJ2|AJs], AJ))),
    ( '$ty_avj'(_, L, _, _) -> assertz('$ty_avj_made'(L)) ; true ),
    retractall('$ty_readas'(_, L, _, _)),
    retractall('$ty_readas_made'(L)),
    forall(ty_read_as(L, [RA1|RAs], RAAs), assertz('$ty_readas'(RA1, L, RAs, RAAs))),
    ( '$ty_readas'(_, L, _, _) -> assertz('$ty_readas_made'(L)) ; true ),
    ( ty_phrasal(L, _, _, _, _) -> assertz('$ty_phrasal_made'(L)) ; true ),
    ( ty_floating(L, _) -> assertz('$ty_float_made'(L)) ; true ),
    ( ty_partitive(L, _, _, _) -> assertz('$ty_part_made'(L)) ; true ),
    forall(ty_partitive(L, PQ, [PQW|_], _), assertz('$ty_partw'(PQW, L, PQ))),
    forall(( ty_adjective_list(L, last, LAs), is_list(LAs), member(LA, LAs), \+ '$ty_adj_last'(LA, L) ), assertz('$ty_adj_last'(LA, L))),
    ( ty_predeterminer(L, _, _) -> assertz('$ty_predet_made'(L)) ; true ),
    ( ty_article(L, def, _, _, _) -> assertz('$ty_barej_made'(L)) ; true ),
    forall(ty_predeterminer(L, PK, [PW|_]), assertz('$ty_pdw'(PW, L, PK))),
    forall(ty_reciprocal(L, [RW|_]), assertz('$ty_pdw'(RW, L, recip))),
    ( ty_pronoun(L, r, _, _) -> assertz('$ty_refl_made'(L)) ; true ),
    forall(( ty_pronoun(L, _, PWs, _), member(PW, PWs), \+ '$ty_pron_word'(L, PW) ), assertz('$ty_pron_word'(L, PW))),
    forall(( ty_pronoun(L, _, [PF|PR], _), \+ '$ty_pron_rowf'(L, PF, [PF|PR]) ), assertz('$ty_pron_rowf'(L, PF, [PF|PR]))),
    forall(( ty_article(L, CD, _, CN, CW), ty_count_det(CD), atom(CW), \+ sub_atom(CW, _, _, _, ' '), \+ '$ty_count_word'(L, CW, CD, CN) ),
           assertz('$ty_count_word'(L, CW, CD, CN))),
    forall(( ty_adjective_list(L, ordinal_count, OCs), is_list(OCs), member(OC, OCs), once(ty_adjective(L, OC, _, _, OCW)), atom(OCW) ),
           assertz('$ty_ordcount'(OCW, L, OC))),
    forall('$ty_count_word'(L, CW1, CD1, CN1), assertz('$ty_cnt'(CW1, L, c(CD1, CN1)))),
    forall('$ty_ordcount'(OCW1, L, OC1), assertz('$ty_cnt'(OCW1, L, o(OC1)))),
    forall(ty_infinitive_mark(L, [IM1|IMs]), assertz('$ty_infm1'(IM1, L, [IM1|IMs]))),
    ( ty_adjective_group(L, _) -> assertz('$ty_group_made'(L)) ; true ),
    ( ty_hyphen_word(L, last) -> assertz('$ty_hyph_made'(L)) ; true ),
    forall(( ty_adjective_list(L, group, GB), ( is_list(GB) -> member(GA, GB) ; ty_lex_base_read(GB), '$ty_lexw'(GB, GA) ),
             once(ty_adjective(L, GA, _, _, GAW)), atom(GAW), \+ '$ty_group_listed'(L, GAW) ),
           assertz('$ty_group_listed'(L, GAW))),
    forall(( member(OK-OKind, [adjunct-of_adjunct, object-of_object]),
             ty_verb_list(L, OKind, OB), ( is_list(OB) -> member(OV, OB) ; ty_lex_base_read(OB), '$ty_lexw'(OB, OV) ), \+ '$ty_ofv'(OV, L, _) ),
           assertz('$ty_ofv'(OV, L, OK))),
    forall(( ty_adjective_group(L, GD), ty_article(L, GD, _, GN, GW), ty_fits(GN, pl), atom(GW), \+ '$ty_group_article'(L, GW) ),
           assertz('$ty_group_article'(L, GW))),
    ( ty_comparative(L, _, _, _) -> assertz('$ty_cmp_made'(L)) ; true ),
    forall(( ty_comparative(L, _, _, CEs), member(_-CE, CEs), sub_atom(CE, _, 2, 0, CT), \+ '$ty_cmp_end'(CT, L) ), assertz('$ty_cmp_end'(CT, L))),
    forall(( ty_irregular_comparative(L, _, CW), \+ '$ty_cmp_irr'(CW, L) ), assertz('$ty_cmp_irr'(CW, L))),
    ty_cmp_keys_make(L),
    forall(( ty_verb_list(L, object_bare, BB), ( is_list(BB) -> member(BV, BB) ; ty_lex_base_read(BB), '$ty_lexw'(BB, BV) ),
             \+ '$ty_barev'(BV, L) ),
           assertz('$ty_barev'(BV, L))),
    forall(( ty_verb_list(L, complement, _), ty_verb(L, OcV, _, _, _, _), \+ '$ty_ocv'(OcV, L),
             ty_verb_of(L, complement, OcV) ),
           assertz('$ty_ocv'(OcV, L))),
    forall(( '$ty_ocv'(OcV2, L), OcV2 \== have, ty_participle_word(L, OcV2, OcW), \+ '$ty_ocpw'(OcW, L) ),
           assertz('$ty_ocpw'(OcW, L))),
    forall(( ty_verb_list(L, two_objects, _), ty_verb(L, IoV, _, _, _, _), \+ '$ty_iov'(IoV, L),
             ty_verb_of(L, two_objects, IoV) ),
           assertz('$ty_iov'(IoV, L))),
    retractall('$ty_iovp'(_, L)),
    forall(( '$ty_iov'(IoV2, L), ty_participle_word(L, IoV2, IoW), atom(IoW), \+ '$ty_iovp'(IoW, L) ),
           assertz('$ty_iovp'(IoW, L))),
    forall(( ty_verb_list(L, linking, _), ty_verb(L, ScV, _, _, _, _), \+ '$ty_scv'(ScV, L),
             ty_verb_of(L, linking, ScV) ),
           assertz('$ty_scv'(ScV, L))),
    forall(( ty_clause_mark(L, _), ty_verb_list(L, clause, CB), ( is_list(CB) -> member(CV, CB) ; ty_lex_base_read(CB), '$ty_lexw'(CB, CV) ),
             once(ty_verb(L, CV, _, _, _, _)), \+ '$ty_thatv'(CV, L) ),
           assertz('$ty_thatv'(CV, L))),
    forall(( ty_verb_list(L, question, QB), ( is_list(QB) -> member(QV, QB) ; ty_lex_base_read(QB), '$ty_lexw'(QB, QV) ),
             once(ty_verb(L, QV, _, _, _, _)), \+ '$ty_askv'(QV, L) ),
           assertz('$ty_askv'(QV, L))),
    forall(( ty_verb_list(L, question_only, QOB), ( is_list(QOB) -> member(QOV, QOB) ; ty_lex_base_read(QOB), '$ty_lexw'(QOB, QOV) ),
             once(ty_verb(L, QOV, _, _, _, _)), \+ '$ty_askonly'(QOV, L) ),
           assertz('$ty_askonly'(QOV, L))),
    forall(( ty_clause_mark(L, _), ty_verb_list(L, person_clause, PCB), is_list(PCB), member(PCV, PCB),
             once(ty_verb(L, PCV, _, _, _, _)), \+ '$ty_pcv'(PCV, L) ),
           assertz('$ty_pcv'(PCV, L))),
    forall(( ty_tense_form(L, MT, _, pos, [MDW, form(present, pl)]), atom(MDW), ( MT = modal(_) -> true ; memberchk(MT, [future, conditional]) ),
             \+ '$ty_modalw'(MDW, L) ),
           assertz('$ty_modalw'(MDW, L))),
    forall(( ty_measure_adverb(L, MAs), member(MA, MAs), ty_adverb(L, MA, MW), \+ '$ty_measw'(MW, L, MA) ),
           assertz('$ty_measw'(MW, L, MA))),
    forall(( ty_adjective_list(L, measure, MJs), is_list(MJs), member(MJ, MJs), ty_adjective(L, MJ, _, _, MJW), atom(MJW), \+ '$ty_measw'(MJW, L, MJ) ),
           assertz('$ty_measw'(MJW, L, MJ))),
    forall(( ty_adjective_list(L, equative_grade, EGs), is_list(EGs), member(EG, EGs), atomic_list_concat(EGWs, '_', EG) ),
           ( EGWs = [EGW|_], assertz('$ty_eqgrade'(EGW, L, EG, EGWs)) )),
    ( ( ty_phrasal(L, _, _, _, _) ; ty_adverb_inside(L) ) -> assertz('$ty_vg_more'(L)) ; true ),
    forall(ty_particle_of(L, Pt), assertz('$ty_particle'(Pt, L))),
    forall(( '$ty_particle'(Pt, L), atomic_list_concat([F|More], '_', Pt), More \== [] ),
           ( assertz('$ty_pwords'(Pt, L, [F|More])), assertz('$ty_pmulti'(F, L, Pt, More)) )),
    (   ty_closed(L, PCs)
    ->  forall(( '$ty_particle'(PW, L), memberchk(PW, PCs), ty_adverb(L, _, PW), \+ '$ty_padv'(PW, L) ),
               assertz('$ty_padv'(PW, L)))
    ;   true
    ),
    forall(( once(ty_noun_list(L, singular_first, _)),
             ty_noun(L, BM, _, _, _, BP), atom(BP), BP \== BM,
             once(( ty_noun(L, BM2, _, _, BP, _), BM2 \== BM )), \+ '$ty_both'(BP, L),
             \+ ty_noun_of(L, singular_first, BP) ),
           assertz('$ty_both'(BP, L))),
    forall('$ty_both'(BW, L), ty_both_forms(L, BW)),
    forall(ty_verb(L, M, T, N, P, Fs),
           (   Fs = [W|_],
               atomic_list_concat(Fs, ' ', K),
               (   '$ty_vrow'(K, L, M, T, N, P) -> true ; assertz('$ty_vrow'(K, L, M, T, N, P)) ),
               (   '$ty_vfirst'(W, L, M) -> true ; assertz('$ty_vfirst'(W, L, M)) ),
               (   T == infinitive, \+ '$ty_vinf'(W, L) -> assertz('$ty_vinf'(W, L)) ; true )
           )),
    forall(( ty_tense_form(L, infinitive, _, pos, [I|_]), atom(I), \+ '$ty_vinf'(I, L) ),
           assertz('$ty_vinf'(I, L))),
    ( ty_infinitive_mark(L, _) -> assertz('$ty_inf_made'(L)) ; true ),
    ( once(ty_copula(L, _, infinitive, _, _, _)) -> assertz('$ty_inf_be'(L)) ; true ),
    ( once(ty_copula(L, _, gerund, _, pos, [GW|_])) -> assertz('$ty_ger_be'(L, GW)) ; true ),
    retractall('$ty_nobare'(L, _)),
    forall(( '$ty_ger_be'(L, NW) ; ty_noun_list(L, not_bare, NB), is_list(NB), member(NM, NB), ty_noun(L, NM, _, _, NW, _) ),
           ( '$ty_nobare'(L, NW) -> true ; assertz('$ty_nobare'(L, NW)) )),
    retractall('$ty_nonn'(L, _)),
    forall(( ty_noun_list(L, not_bare, NB2), is_list(NB2), member(NM2, NB2), ty_noun(L, NM2, _, _, NW2, _), \+ '$ty_nonn'(L, NW2),
             \+ ty_possessive_alone(L, [NW2], _) ),
           assertz('$ty_nonn'(L, NW2))),
    ( once(ty_tense_form(L, gerund, _, _, _)) -> assertz('$ty_ger_made'(L)) ; true ),
    forall(( ty_verb_list(L, command, CB), ( is_list(CB) -> member(CV, CB) ; ty_lex_base_read(CB), '$ty_lexw'(CB, CV) ),
             atom(CV), \+ '$ty_vfirst'(CV, L, _), \+ '$ty_cmdv'(CV, L), \+ ty_adverb(L, _, CV),
             \+ ( ty_noun(L, CV, _, CA, _, _), memberchk(CA, [person, animate]) ) ),
           assertz('$ty_cmdv'(CV, L))),
    ( once('$ty_cmdv'(_, L)) -> assertz('$ty_cmd_made'(L)) ; true ),
    ( once(ty_noun_list(L, time, _)) -> assertz('$ty_time_made'(L)) ; true ),
    ( once(ty_reciprocal(L, _)) -> assertz('$ty_recip_made'(L)) ; true ),
    %% an article's word of a case row too (since 1.172.0: German's `das',
    %% which ty_word_class/3 does not ask, read both tails 2 608 times a
    %% bench)
    forall(( ty_quantifier_pronoun(L, Q, K, [W|_]), \+ ty_word_class(L, article, W),
             \+ ty_article_case(L, _, _, _, _, W), \+ '$ty_qp_adj'(L, Q, K) ),
           assertz('$ty_qp_adj'(L, Q, K))),
    findall(F, ( ty_tense_pattern(L, T, _, _, [I|_], _),
                 (   atom(I), nonvar(T), T = pass(_) -> F = pass(I)
                 ;   atom(I), nonvar(T), T = prog(_) -> F = prog(I)
                 ;   I == ing -> F = '$ing'
                 ;   atom(I) -> F = I
                 ;   T == imperative -> F = '$imperative'
                 ;   F = '$any'
                 ) ), Fs0),
    sort(Fs0, Fs1),
    forall(( member(F, Fs1), F \== '$imperative', F \== '$ing', F \= pass(_), F \= prog(_) ), assertz('$ty_tfirst'(F, L))),
    %% A pattern that begins with the form in -ing (a gerund's, since
    %% 1.137.0): any word in -ing, while a gerund is read.
    (   memberchk('$ing', Fs1)
    ->  assertz(('$ty_tfirst'(W, L) :- nb_current('$ty_command', g(_)), atom(W), atom_concat(_, ing, W)))
    ;   true
    ),
    forall(( member(pass(F), Fs1), \+ memberchk(F, Fs1) ),
           (   memberchk(prog(F), Fs1)
           ->  assertz(('$ty_tfirst'(F, L) :- ( nb_current('$ty_pass', on) -> true ; nb_current('$ty_prog', on) )))
           ;   assertz(('$ty_tfirst'(F, L) :- nb_current('$ty_pass', on)))
           )),
    forall(( member(prog(F), Fs1), \+ memberchk(F, Fs1), \+ memberchk(pass(F), Fs1) ),
           assertz(('$ty_tfirst'(F, L) :- nb_current('$ty_prog', on)))),
    ( memberchk(pass(_), Fs1) -> assertz('$ty_pass_made'(L)) ; true ),
    ( memberchk(prog(_), Fs1) -> assertz('$ty_prog_made'(L)) ; true ),
    forall(( ty_tense_form(L, T4, _, _, Ws4), nonvar(T4), T4 = prog(_),
             append(_, [W4, ing|_], Ws4), atom(W4), \+ '$ty_ingw'(W4, L) ),
           assertz('$ty_ingw'(W4, L))),
    forall(( ty_tense_form(L, T2, _, _, Ws2), nonvar(T2), T2 = pass(_),
             ty_pword_of(Ws2, W2), \+ '$ty_pword'(W2, L) ),
           assertz('$ty_pword'(W2, L))),
    retractall('$ty_rest2'(L, _)),
    forall(( ty_split_place(L, end), ty_tense_pattern(L, _, _, _, Ws3, _), Ws3 = [_, _, _|_],
             last(Ws3, W3), atom(W3), \+ '$ty_rest2'(L, W3) ),
           assertz('$ty_rest2'(L, W3))),
    (   '$ty_pass_made'(L)
    ->  forall(( ty_tense_pattern(L, T3, N3, P3, Pt3, C3), \+ ( nonvar(T3), ( T3 = pass(_) ; T3 = prog(_) ) ) ),
               assertz('$ty_tact'(L, T3, N3, P3, Pt3, C3)))
    ;   true
    ),
    (   ty_tense_form(L, T5, _, _, _), ty_pass_prog(T5)
    ->  assertz('$ty_pprog_made'(L)),
        forall(( ty_tense_pattern(L, T6, N6, P6, Pt6, C6), \+ ty_pass_prog(T6) ),
               assertz('$ty_tnpp'(L, T6, N6, P6, Pt6, C6))),
        forall(( ty_tense_form(L, T7, _, _, Ws7), ty_pass_prog(T7), member(W7, Ws7), atom(W7),
                 \+ ( ty_tense_form(L, T8, _, _, Ws8), \+ ty_pass_prog(T8), T8 \== pass(gerund),
                      memberchk(W7, Ws8) ),
                 \+ '$ty_pprw'(W7, L) ),
               assertz('$ty_pprw'(W7, L)))
    ;   true
    ),
    (   memberchk('$imperative', Fs1), \+ memberchk('$any', Fs1)
    ->  assertz(('$ty_tfirst'('$any', L) :- nb_current('$ty_command', c(_))))
    ;   true
    ),
    findall(T9-N9-P9-Pt9-C9, ty_tense_pattern(L, T9, N9, P9, Pt9, C9), Rows9),
    findall(W9, ( member(_-_-_-[W9|_]-_, Rows9), ty_pattern_word(W9) ), Ws90), sort(Ws90, Ws9),
    forall(member(W9, Ws9), assertz('$ty_tpk'(W9, L))),
    forall(( member(K9, ['$none'|Ws9]), member(T9-N9-P9-Pt9-C9, Rows9),
             ( Pt9 = [F9|_], ty_pattern_word(F9) -> F9 == K9 ; true ) ),
           ( ty_pattern_kind(T9, Kd9), assertz('$ty_tpw'(L, K9, Kd9, T9, N9, P9, Pt9, C9)) )),
    assertz('$ty_tpw_made'(L)),
    forall(( ty_values(tense, Ts10), member(T10, Ts10), T10 \== infinitive,
             (   ty_values(core_tense, Cs10), memberchk(T10, Cs10) -> true
             ;   once(( ty_verb(L, _, T10, _, _, _) ; ty_tense_pattern(L, T10, _, _, _, _) )),
                 \+ ty_tense_whole(L, T10)
             ) ),
           assertz('$ty_tcheck'(T10, L))),
    assertz('$ty_vfirst_made'(L)).

%% ---- the person -------------------------------------------------------------------
%%
%% A verb agrees with its subject's PERSON AND NUMBER, a key: sg and pl are
%% the third person (every row written before 1.34.0), sg(1), sg(2), pl(1)
%% and pl(2) the first and the second (ty_agreement/3). The Number of a
%% ty_verb/6, ty_copula/6, ty_negation/5 and ty_question_form/5 row is a
%% key. A key no row gives is made by the language's rule,
%% ty_verb_person(L, Tense, Key, Base, From, To): the form of the key Base,
%% its last word's ending From made To. English: every key but sg is pl's
%% form (`I see', `you do not see', `do we see'); Persian: the plural's
%% ending ند made م, ی, یم, ید (`می‌بینم', `دیدی', `نیستیم').
ty_agreement(3, sg, sg).
ty_agreement(3, pl, pl).
ty_agreement(1, sg, sg(1)).
ty_agreement(2, sg, sg(2)).
ty_agreement(1, pl, pl(1)).
ty_agreement(2, pl, pl(2)).
%% The polite `you' (pron(polite, N, K)): its own key, which a template maps
%% to the form it takes (ty_polite/3: Spanish `usted ve', French `vous
%% voyez').
ty_agreement(polite, sg, polite(sg)).
ty_agreement(polite, pl, polite(pl)).

%% The form of key N, Form called with a key and the words: the rows' own,
%% else the rule's over its base's form. Reading, the rule takes the
%% ending back first, so the table is asked by the base's words.
ty_person_form(L, T, N, Form, Words) :-
    (   nonvar(N), N = polite(N0)
    ->  ty_polite(L, N0, Key),
        ty_person_form(L, T, Key, Form, Words)
    ;   nonvar(N), N \== sg, N \== pl
    ->  (   call(Form, N, Words)
        *-> true
        ;   ty_verb_person(L, T0, N, Base, From, To),
            ty_fits(T0, T),
            (   ty_last_given(Words)
            ->  ty_person_ending(Ws0, From, To, Words), call(Form, Base, Ws0)
            ;   is_list(Words)
            ->  length(Words, Len), length(Ws0, Len),
                call(Form, Base, Ws0), ty_person_ending(Ws0, From, To, Words)
            ;   call(Form, Base, Ws0), ty_person_ending(Ws0, From, To, Words)
            )
        )
    ;   call(Form, N, Words)
    ).

%% Reading, the last word is given: the rule's ending is taken back from
%% it. Words of a known count whose last is not known yet (a question's
%% moved verb, read leniently) make the base's form of as many words, as
%% the ending changes no count (since 1.108.0): made of no words, every
%% verb's form of each negation row and each modal's pattern was made, and
%% the repair of `Sees the boy the dog?' took three times its inferences.
ty_last_given(Ws) :- is_list(Ws), last(Ws, W), atom(W).

ty_person_ending(Ws0, From, To, Ws) :-
    (   ty_last_given(Ws)
    ->  append(Front, [W], Ws),
        atom_concat(Stem, To, W), atom_concat(Stem, From, W0),
        append(Front, [W0], Ws0)
    ;   append(Front, [W0], Ws0),
        atom_concat(Stem, From, W0), atom_concat(Stem, To, W),
        append(Front, [W], Ws)
    ).

%% A role's phrase, with the marks the template puts before or after it.
ty_role(L, Role, NP) --> ty_role(L, Role, NP, _).

%% A question word in a role, with the marks its features ask for (Spanish
%% `a quién', Persian `چه کسی را'). It stands only where ty_ask_kind/3 put
%% it: a statement has none.
ty_role(L, Role, W, [Def, N, Anim, _]) -->
    { nonvar(W), W = wh(M), ty_wh_features(M, [Def, N, Anim]),
      ty_role_case(L, Role) },
    ty_mark_slot(L, Role, before, Before),
    { ty_wh_role_form(Role, Form) },
    ty_wh_words(L, M, Form),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, [Def, N, Anim], Before),
      ty_marks_ok(L, Role, after, [Def, N, Anim], After) }.

ty_role(L, Role, NP0, Features) -->
    { ty_np_tail_slot(L, NP0, NP, T) },
    ty_marked_np(L, Role, NP, Features, none),
    ty_pp_tail(L, T, NP).

%% A name in its role (since 1.62.0), between the role's marks (Spanish
%% `ve a Juan').
ty_role(L, Role, Nm, Features) -->
    ty_name_here,
    { ty_name_or_adjs(Nm) },
    ty_name_role(L, Role, Nm, Features).

%% A quantifier pronoun in its role (since 1.63.0), between the role's
%% marks (Spanish `ve a alguien'). A QUANTIFIER PRONOUN WITH ADJECTIVES
%% AFTER IT (since 1.147.0) is the relative clause of a copula they would
%% say, rel(Qp, copula(present, pos, gap, adj(As))): `Everyone involved in
%% the bribery case has been identified.', `This weight of evidence is
%% something mystical and unanalyzable.'; in the same clause, after the
%% pronoun's words (ty_qp_tail//3), of a pronoun whose first word is no
%% article's ('$ty_qp_adj'/3, made at load: German's `das' is both): a
%% clause of its own cost every role the German round trips read 1.6 %
%% more inferences.
ty_role(L, Role, Qp, Features) -->
    ty_qp_here,
    { ty_qp_slot_adj(Qp, Qp1) },
    ty_qp_role(L, Role, Qp1, Features),
    { Qp1 \= qp(those, person) },
    ty_qp_tail(L, Qp, Qp1).
%% An adjective as a group, a subject (since 1.127.0), its words alone: the
%% row is English's, whose roles take no marks (a language whose roles do
%% has no row yet).
ty_role(L, s, group(A), F) --> ty_group_words(L, A, F, no).
%% A GERUND AS A SUBJECT (since 1.137.0), ger(V, O, Js), singular: read
%% only where it begins the sentence (ty_ger_first//0, the parse's words,
%% '$ty_words'), as `Grading papers is a thankless task.'; asked in every
%% clause, `a period of fence mending to substantive changes' read a
%% relative clause whose subject was `mending to substantive'. A language
%% with no gerund row fails the clause at its first goal ('$ty_ger_made'/1),
%% one inference a subject: the gerund's own test cost every subject three,
%% and a Spanish reading passed test/typology.pl's 20 000.
%% Since 1.198.0 the gerund and the infinitive below are one clause after
%% the gerund's chance (ty_ger_ahead//1, which the infinitive's mark first
%% passes too): a clause of the infinitive's own, tried at each subject of
%% every read, cost the long lines 5 000 inferences.
ty_role(L, s, G, F) -->
    { '$ty_ger_made'(L) },
    ty_ger_ahead(L),
    ty_ger_first,
    ty_role_verbal(L, G, F).

ty_role_verbal(L, G, F) -->
    { var(G) -> true ; G = ger(_, _, _) },
    { G = ger(V, O, Js) },
    ty_gerund(L, V, O, Js),
    { ty_ir_features(L, G, F) }.
%% AN INFINITIVE AS A SUBJECT (since 1.198.0), inf(V, O, Js), singular:
%% read only where its mark begins the sentence, as the gerund's
%% (`To err is human.' copula(present, pos, inf(err, none, []),
%% adj([human])), `To ask at that time was rude.'), and only in a language
%% whose infinitive has a mark of its own, asked first by the word
%% ('$ty_infm1'/3, made at load): the clause is tried at each subject.
ty_role_verbal(L, G, F, S0, S) :-
    (   var(S0) -> nonvar(G), G = inf(_, _, _)
    ;   S0 = [W|_], '$ty_infm1'(W, L, Ms), append(Ms, _, S0)
    ),
    G = inf(V, O, Js),
    ty_infinitive(L, V, O, Js, S0, S),
    ty_ir_features(L, G, F).
ty_role(L, o, group(A), F) --> { ty_group_gate(A) }, ty_group_words(L, A, F, yes).

%% A personal pronoun in its role; an object clitic's words stood in the
%% verb's (ty_verb_group//8), which bound it before the object's place.
ty_role(L, o, Pr, F) -->
    { nonvar(Pr), Pr = pron(_, _, _), ty_clitic(L, o), ty_pron_np_features(L, Pr, F) }.
ty_role(L, Role, Pr, F) --> { ty_ppron_slot(Pr) }, ty_ppron_role(L, Role, Pr, F).
%% A REFLEXIVE PRONOUN (since 1.126.0): refl(Pronoun) where an object stands
%% (`The two lovers killed themselves.', `She expressed herself pithily.'),
%% its words the language's ty_pronoun(L, r, Words, Conditions) rows.
ty_role(L, Role, refl(Pr), F) -->
    { Role \== s, '$ty_refl_made'(L) },
    ty_ppron_role(L, r, Pr, F),
    { ty_refl_agrees(Pr) }.

%% A reflexive object agrees with its clause's subject ('$ty_csubj', set
%% where the verb is read) in person and number, a subject no words say
%% with any (`Found themselves on the wrong road.' is no command of `found'
%% to them). `oneself' (gender one, since 1.127.0) agrees with any subject
%% (`Exert oneself.').
ty_refl_agrees(Pr) :-
    (   nb_current('$ty_csubj', S), nonvar(S) -> ty_refl_fits(S, Pr) ; true ).

ty_refl_fits(_, pron(_, _, K)) :- K == one, !.
ty_refl_fits(pron(_, _, K), _) :- K == zero, !.
ty_refl_fits(pron(P, N, K), Pr) :- !, \+ \+ Pr = pron(P, N, K).
ty_refl_fits(same, _) :- !.
ty_refl_fits(S, pron(P, N, _)) :-
    P == 3,
    ( ty_subject_number(S, N0) -> N0 == N ; true ).

%% A relative clause's gap: its head's, with no words, or a pronoun
%% between the role's marks (Persian `سگی که پسر آن را می‌بیند').
ty_role(_, _, G, Features) --> { nonvar(G), G = gap(_, Features, r(Pl, gap)), ty_role_gap(Pl) }.
ty_role(L, Role, G, [_, N, A, Gen]) -->
    { nonvar(G), G = gap(_, [_, N, A, Gen], r(Pl, resumptive)), ty_role_gap(Pl),
      F = [def, N, A, Gen] },
    ty_mark_slot(L, Role, before, Before),
    ty_resumptive_words(L, F),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, F, Before),
      ty_marks_ok(L, Role, after, F, After) }.

%% A noun phrase with a relative clause.
ty_role(L, Role, R, Features) --> { ty_rel_slot(R) }, ty_rel(L, Role, R, Features).

%% A noun phrase of a possessor between its role's marks; moved into a
%% relative clause's marker (`whose dog'), nothing.
ty_role(L, Role, P0, Features) -->
    { ty_poss_tail_slot(L, P0, P, T), \+ ty_poss_moved(P),
      ty_role_case(L, Role) },
    ty_mark_slot(L, Role, before, Before),
    ty_poss(L, P, Features),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, Features, Before),
      ty_marks_ok(L, Role, after, Features, After) },
    ty_pp_tail(L, T, P).
ty_role(_, _, P, Features) -->
    { ty_poss_moved(P), P = of(gap(_, _, r(poss(_, _, Features), _)), _) }.

%% COORDINATED NOUN PHRASES (since 1.59.0): and(Xs) and or(Xs) where a
%% noun phrase stands, two items or more (`the boy and the girl', `a cat
%% or a dog'), each a noun phrase or a possessor's. The list is written
%% `A, B and C' (ty_coord_list//5); its last item may be a coordination
%% itself, written with no comma (`water and milk and blood' is
%% and([water, and([milk, blood])])). The role's marks go round the whole
%% (Persian `سگ و گربه را'), or round each item where ty_conjunct_marks/1
%% says (Spanish `al niño y a la niña').
ty_role(L, Role, C, Features) -->
    ty_coord_here,
    { ty_coord_np_slot(C, K, Xs) },
    ty_coord_ahead(L, K),
    ty_either_word(L, K),
    { ty_role_case(L, Role) },
    (   { ty_conjunct_marks(L) }
    ->  ty_coord_list(L, role(Role), K, Xs, Fs),
        { ty_coord_features(K, Fs, Features) }
    ;   ty_mark_slot(L, Role, before, Before),
        ty_coord_list(L, none, K, Xs, Fs),
        ty_mark_slot(L, Role, after, After),
        { ty_coord_features(K, Fs, Features),
          ty_marks_ok(L, Role, before, Features, Before),
          ty_marks_ok(L, Role, after, Features, After) }
    ).

%% ALL BEFORE A NOUN PHRASE (since 1.118.0): all(NP) where a noun phrase
%% stands, the whole of a definite noun phrase, of a possessed one or of
%% one with a demonstrative (`Chemicals could kill all the wildlife.',
%% `His evasion of all his creditors.'), the words of a ty_predeterminer(L,
%% all, Words) row before it. Asked only where the next word is one, and
%% never of a noun phrase all may be the determiner of (`All dogs bark.'
%% is np(dog, pl, all, [])).
ty_role(L, Role, all(NP), Features) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, all, S0) },
    ty_predet_words(L, all),
    ty_role(L, Role, NP, Features),
    { ty_all_np(NP) }.

%% A PART OF A NOUN PHRASE (since 1.145.0): part(Q, NP) where a noun phrase
%% stands, the words of a ty_partitive(L, Q, Words, Number) row, the
%% adposition of's words and a definite noun phrase, a possessed one, one
%% with a demonstrative, or a pronoun in the case an adposition takes
%% (`One of the excused jurors planned to write a book.' part(one,
%% np(juror, pl, def, [excused])), `Each of them had their own
%% anticipations.'). Its number is the row's, or the noun phrase's where
%% the row says any. Asked only where the next words are a row's and of's
%% ('$ty_partw'/3, made at load).
ty_role(L, _, part(Q, NP), Features) -->
    { '$ty_part_made'(L) },
    ty_here(S0),
    { ty_part_ahead(L, Q, S0) },
    ty_part_of(L, Q, NP, Features).

%% SUCH BEFORE A NOUN PHRASE (since 1.125.0): such(NP) where a noun phrase
%% stands, NP an indefinite one, a bare one or one with `a' (`Such
%% doctrines would be fatal.', `He is such a baby.', `in such a
%% situation'), the words of a ty_predeterminer(L, such, Words) row before
%% it. Asked only where the next word is one.
ty_role(L, Role, such(NP), Features) -->
    { '$ty_predet_made'(L) },
    ty_here(S0),
    { ty_predet_ahead(L, such, S0) },
    ty_predet_words(L, such),
    ty_role(L, Role, NP, Features),
    { ty_such_np(NP) }.

%% ONLY BEFORE A NOUN PHRASE (since 1.131.0): only(NP) where a noun phrase
%% stands, NP any noun phrase (`He gave only a crumb of information.',
%% `The room had only a bed and chair.'), the words of a
%% ty_predeterminer(L, only, Words) row before it. Asked only where the
%% next word is one. Since 1.148.0 the same for each focus's row
%% (ty_focus_kind/1): `even' (`Even atheists can be eschatologically
%% minded.' even(np(atheist, pl, indef, []))) and `more than' (`His
%% contention contains more than an echo of Rousseau.' more_than(...)).
%% NOT BEFORE ALL OR EVERY (since 1.173.0): not(NP) where a subject stands,
%% NP a noun phrase of all, every, many or much, or a quantifier pronoun
%% of every (`Not all organisms are utilizers of oxygen.' not(np(organism,
%% pl, all, [])), `Not everyone agrees.' not(qp(every, person))), the
%% words of a ty_predeterminer(L, not, Words) row before it; the clause
%% says the statement of them all denied, and its own polarity is pos.
%% A RECIPROCAL PRONOUN (since 1.158.0): recip(Words) where an object stands
%% (`The tribesmen fought each other.'), its words a ty_reciprocal(L,
%% Words) row, read where the next word is a row's first
%% ('$ty_pdw'(Word, L, recip), a focus's table): a clause of its own was
%% tried at every role a reading reads, 27 108 inferences of the German
%% bench.
ty_role(L, Role, W, Features, S0, S) :-
    ty_focus_at(W, K, NP, L, S0),
    (   K == recip
    ->  W = recip(M), Role \== s, Features = [def, pl, _, _], ty_recip_words(L, M, S0, S), ty_recip_agrees
    ;   K == not
    ->  Role == s,
        ty_predet_words(L, K, S0, S1),
        ty_not_ahead(L, S1),
        ty_role(L, Role, NP, Features, S1, S),
        ty_not_np(NP)
    ;   ty_predet_words(L, K, S0, S1),
        ty_role(L, Role, NP, Features, S1, S),
        ty_only_np(NP),
        \+ ty_half_inf(K, NP)
    ).

%% The subject of a coordination's second clause that says none (since
%% 1.60.0): same, with the first clause's subject's features.
ty_role(L, s, S, F) -->
    { ty_same_subject(S1), ( var(S) -> S = same ; S == same ), ty_ir_features(L, S1, F) }.

%% `half' takes no noun phrase with an infinitive after it (since 1.179.0:
%% `It caused half the class to fail.' is the object's infinitive).
ty_half_inf(half, NP) :- nonvar(NP), NP = np_pp(_, I), nonvar(I), functor(I, inf, _).


%% A focus's term (since 1.148.0), Kind(NP): reading, the kind a
%% predeterminer's first word that is the next word names; writing, the
%% term's own, so a noun phrase of another shape fails at the head. One
%% call: through ty_here//1 and the check that the language has a
%% predeterminer, the bench's German cost 0.23 % more inferences.
ty_focus_at(W, K, NP, L, S0) :-
    var(W), !,
    S0 = [Wd|_], '$ty_pdw'(Wd, L, K), ty_focus_kind(K), ( K == recip -> W = recip(_) ; W =.. [K, NP] ).
ty_focus_at(recip(_), recip, _, _, _).
ty_focus_at(only(NP), only, NP, _, _).
ty_focus_at(even(NP), even, NP, _, _).
ty_focus_at(less_than(NP), less_than, NP, _, _).
ty_focus_at(more_than(NP), more_than, NP, _, _).
ty_focus_at(not(NP), not, NP, _, _).
ty_focus_at(half(NP), half, NP, _, _).

%% The predeterminers that may stand before any noun phrase, its term
%% Kind(NP) (all and such stand before some alone).
ty_focus_kind(only).
ty_focus_kind(recip).
ty_focus_kind(even).
ty_focus_kind(more_than).
ty_focus_kind(less_than).
ty_focus_kind(not).
%% `half' before a noun phrase (since 1.179.0: `Half an hour.' half(np(hour,
%% sg, indef, [])), `It took more than half my time.').
ty_focus_kind(half).

%% Reading, the word after `not' is an article's of all, every, many or
%% much, or a quantifier pronoun's of every: a reading of any subject
%% there cost `Stunned scientists found not one but at least three
%% viruses.' a million inferences more, past the measure's limit.
ty_not_ahead(L, S1) :-
    (   var(S1) -> true
    ;   S1 = [W|_], atom(W),
        (   ty_article(L, D, _, _, W), memberchk(D, [all, every, many, much]) -> true
        ;   ty_quantifier_pronoun(L, every, _, [W|_])
        )
    ).

%% What `not' may stand before (since 1.173.0, ty_role//4's not(NP)): a
%% noun phrase of all, every, many or much, with an adposition phrase or
%% a relative clause after its noun too, or a quantifier pronoun of every.
ty_not_np(NP) :-
    nonvar(NP),
    (   NP = np(_, _, D, _) -> memberchk(D, [all, every, many, much])
    ;   NP = qp(Q, _) -> Q == every
    ;   NP = np_pp(H, _) -> ty_not_np(H)
    ;   NP = rel(H, _) -> ty_not_np(H)
    ).

%% The words of a part (ty_role//4's part(Q, NP)), its number and what it
%% may be a part of.
ty_part_of(L, Q, NP, [D, N, A, G]) -->
    { once(ty_partitive(L, Q, Ws, _)), once(ty_adposition(L, of, OWs)) },
    ty_tokens(Ws),
    ty_tokens(OWs),
    ty_np_phrase(L, NP, [D, _, A, G]),
    { ty_part_np(NP), ty_part_number(Q, NP, N) }.

ty_part_ahead(L, Q, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], '$ty_partw'(W, L, Q), once(ty_partitive(L, Q, Ws, _)),
        once(ty_adposition(L, of, OWs)), append(Ws, R, S0), append(OWs, _, R)
    ).

ty_part_np(NP) :-
    nonvar(NP),
    (   NP = pron(_, _, _) -> true
    ;   ty_all_np(NP)
    ).

ty_part_number(Q, NP, N) :-
    once(ty_partitive(_, Q, _, N0)),
    (   N0 == any -> ty_subject_number(NP, N) ; N = N0 ).

%% Reading, the next word is the first of a ty_predeterminer(L, K, Words)
%% row ('$ty_pdw'/3, made at load: a walk of the rows at each noun phrase
%% cost the English round trips 0.1 % more inferences for a third row).
ty_predet_ahead(L, K, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], '$ty_pdw'(W, L, K)
    ).

%% Reading, the row whose first word is the next word (since 1.178.0:
%% English `just' and `merely' are rows of only); writing, the first row.
ty_predet_words(L, K, S0, S) :-
    (   nonvar(S0), S0 = [W|_], atom(W)
    ->  ty_predeterminer(L, K, Ws), Ws = [W|_]
    ;   once(ty_predeterminer(L, K, Ws))
    ),
    ty_tokens(Ws, S0, S).

%% What all may stand before: a definite noun phrase, or one with a
%% demonstrative, a possessed one, and either with a relative clause or an
%% adposition phrase after its noun.
ty_all_np(NP) :-
    nonvar(NP),
    (   NP = np(_, _, D, _) -> nonvar(D), memberchk(D, [def, this, that])
    ;   NP = qp(Q, _) -> Q == those
    ;   NP = of(_, _) -> true
    ;   NP = rel(H, _) -> ty_all_np(H)
    ;   NP = np_pp(H, _) -> ty_all_np(H)
    ).

%% What only may stand before: a noun phrase, a name, a pronoun, a
%% possessed one, a group or a coordination of them.
ty_only_np(NP) :-
    nonvar(NP),
    (   NP = np(_, _, _, _) -> true
    ;   NP = of(_, _) -> true
    ;   NP = rel(_, _) -> true
    ;   NP = np_pp(_, _) -> true
    ;   NP = name(_) -> true
    ;   NP = pron(_, _, _) -> true
    ;   NP = group(_) -> true
    ;   NP = and(_) -> true
    ;   NP = or(_) -> true
    ;   NP = half(_) -> true
    ;   NP = all(_)
    ).

%% What such may stand before: an indefinite noun phrase or a bare one,
%% and either with a relative clause or an adposition phrase after its
%% noun.
ty_such_np(NP) :-
    nonvar(NP),
    (   NP = np(_, _, D, _) -> nonvar(D), memberchk(D, [indef, mass])
    ;   NP = rel(H, _) -> ty_such_np(H)
    ;   NP = np_pp(H, _) -> ty_such_np(H)
    ).

%% What a coordination's slot may hold, reading (unbound: and, then or)
%% or writing.
%% `rather than' (since 1.153.0) joins two noun phrases, the first said
%% and the second denied (`An adscititious habit rather than an inherent
%% taste.' phrase(rather([np(habit, ...), np(taste, ...)]))), as it joins
%% two adjectives.
ty_coord_np_slot(C, K, Xs) :-
    (   var(C) -> member(K, [and, or, rather]), C =.. [K, Xs]
    ;   C =.. [K, Xs], memberchk(K, [and, or, rather]), is_list(Xs)
    ),
    ( K == rather -> Xs = [_, _] ; true ).
%% NEITHER X NOR Y (since 1.198.0): nor([X, Y]) where a noun phrase
%% stands, both denied (`She wanted neither favor nor despite.'), the
%% template's ty_correlative(L, nor, Words) before the first item, read
%% and written (ty_either_word//2); tried only where the text holds `nor'
%% (ty_coord_ahead//2).
ty_coord_np_slot(C, nor, [X, Y]) :-
    (   var(C) -> true ; C = nor(_) ),
    C = nor([X, Y]).
%% NOT X BUT Y (since 1.157.0): but([not(X), Y]) where a noun phrase
%% stands, the first denied and the second said (`Stunned scientists found
%% not one but at least three viruses.'), read in the chance of things
%% joined alone ('$ty_cand'), written always; the first may be an article's
%% word alone, its noun the second's (ty_notbut_first//5).
ty_coord_np_slot(C, but, [not(X), Y]) :-
    (   var(C) -> nb_current('$ty_cand', on) ; b_setval('$ty_cand_w', on) ),
    C = but([not(X), Y]).
%% X BUT Y (since 1.205.0), written alone: but([X, Y]) of two noun phrases,
%% the first no denied one (`A mind not gifted to discover truth but a mind
%% tenacious to hold it.'); reading takes `but' between noun phrases as no
%% joining word (`nothing but trees').
ty_coord_np_slot(C, but, [X, Y]) :-
    nonvar(C), C = but([X, Y]), \+ ( nonvar(X), X = not(_) ).

%% EITHER BEFORE NOUN PHRASES JOINED BY OR (since 1.195.0): reading, the
%% template's ty_correlative(L, either, Words) may stand before the first
%% item of or(Xs), which it does not change (`She wanted either favor or
%% despite.' or([np(favor, ...), np(despite, ...)])); writing, it is not
%% written.
ty_either_word(L, K, S0, S) :-
    (   K == nor -> ty_correlative(L, nor, Ws), append(Ws, S, S0)
    ;   K == or, nonvar(S0), ty_correlative(L, either, Ws), append(Ws, S1, S0)
    ->  S = S1
    ;   S = S0
    ).

%% A coordination of noun phrases, as written: its kind and its items.
ty_coord_np(C, K, Xs) :-
    nonvar(C), C =.. [K, Xs], memberchk(K, [and, or, rather, nor]), is_list(Xs).

%% A coordination of noun phrases or of clauses, as written.
ty_coord_any(C, K, Xs) :-
    nonvar(C), C =.. [K, Xs], memberchk(K, [and, or, but]), is_list(Xs).

%% The items: the first, each after it but the last after a comma, the
%% last after the conjunction's words.
%% A DETERMINER THE ITEMS SHARE (since 1.149.0): reading, where the first
%% item is a noun phrase of `the', `a', `this' or `that', or one of a
%% possessive pronoun's (ty_share_of/2), each later item that is a bare
%% singular noun takes it (`the dog and cat' is and([np(dog, sg, def, []),
%% np(cat, sg, def, [])]), `his generosity and civilization' of(pron(3,
%% sg, m), ...) twice), and such an item may be a person's or an animal's
%% where the first item is one ('$ty_coshare' on: `He saw the dog and
%% cat.'; `a small and black dog' is no `a small' and `a black dog'), or
%% since 1.231.0 where the first item's noun is no adjective's word (`A
%% wing is attached to an aircraft or bird.'). Through 1.148.0 a later
%% item was a bare noun, mass (`The room had only a bed and chair.' said
%% chair in general), or none where it was a person's or an animal's. The
%% writer writes each item's own determiner (`the dog and the cat').
ty_coord_list(L, R, but, [not(X), Y], [F1, F2], S0, S) :- !,
    ty_phrase_negation(L, Ws),
    ty_tokens(Ws, S0, S1),
    ty_notbut_first(L, R, X, Y, F1, S1, S2),
    ty_conjunction_words(L, but, S2, S3),
    ty_coord_last(L, R, Y, F2, S3, S),
    ty_notbut_noun(X, Y).
ty_coord_list(L, R, K, Ys, [F|Fs], S0, S) :-
    (   var(Ys)
    ->  ty_conjunct(L, R, X, F, S0, S1),
        (   ty_share_of(X, Sh)
        ->  ( ( ty_share_animate(L, X) ; ty_share_plain(L, X) ) -> b_setval('$ty_coshare', on) ; true ),
            ty_coord_rest(L, R, K, first, Xs0, Fs, S1, S),
            b_setval('$ty_coshare', off),
            maplist(ty_share_item(Sh), Xs0, Xs),
            \+ ty_share_number(X, Xs)
        ;   ty_coord_rest(L, R, K, first, Xs, Fs, S1, S)
        ),
        Ys = [X|Xs],
        \+ ( X = of(P, _), ty_bare_item(L, P), maplist(ty_bare_item(L), Xs) ),
        \+ ty_coord_mixed_ger(Ys)
    ;   Ys = [X|Xs],
        ty_conjunct(L, R, X, F, S0, S1),
        ty_coord_rest(L, R, K, first, Xs, Fs, S1, S)
    ).

%% A number's noun takes a shared article only after a number's noun (since
%% 1.206.0): `a two and three' is two numbers, `a word or two' no word or
%% number two.
ty_share_number(X, Xs) :-
    \+ ( nonvar(X), X = np(M0, _, _, _), atom(M0), ty_number_noun(M0) ),
    member(Y, Xs), nonvar(Y), Y = np(M, _, _, _), atom(M), ty_number_noun(M), !.

%% Gerunds joined only to gerunds (since 1.168.0, ty_conjunct//4).
ty_coord_mixed_ger(Ys) :-
    member(G, Ys), nonvar(G), G = ger(_, _, _), !,
    member(X, Ys), \+ ( nonvar(X), X = ger(_, _, _) ), !.

%% The first of not X but Y: an article's word alone, its noun the
%% second's (`not one but three viruses'), or a noun phrase.
ty_notbut_first(L, _, np(N, Num, D, []), Y, [_, Num, _, _]) -->
    ty_here(S0),
    { (   var(S0) -> nonvar(Y), ty_head_noun(Y, N0), N0 == N, ty_article(L, D, _, Num, W), atom(W)
      ;   S0 = [W|_], atom(W), ty_article(L, D, _, Num, W)
      ),
      \+ memberchk(D, [def, indef]) },
    [W].
ty_notbut_first(L, R, X, _, F) --> ty_conjunct(L, R, X, F).

ty_notbut_noun(X, Y) :-
    (   X = np(N, _, _, _), var(N) -> ty_head_noun(Y, N), atom(N) ; true ).

ty_coord_rest(L, R, K, At, [X], [F]) -->
    ty_serial_mark(L, At),
    ty_conjunction_words(L, K),
    ty_pp_again(L),
    ty_coord_last(L, R, X, F).
ty_coord_rest(L, R, K, _, [X, Y|Xs], [F|Fs]) -->
    [','],
    ty_conjunct(L, R, X, F),
    ty_coord_rest(L, R, K, later, [Y|Xs], Fs).

%% A comma before the last item's conjunction, after a comma (`red, blue,
%% and yellow'): read where ty_serial_comma/1 says, never written.
ty_serial_mark(_, _) --> [].
ty_serial_mark(L, later) --> { ty_serial_comma(L) }, [','].

ty_coord_last(L, R, X, F) --> ty_conjunct(L, R, X, F).
ty_coord_last(L, R, C, F) -->
    { ty_coord_np_slot(C, K, Xs) },
    ty_coord_ahead(L, K),
    ty_coord_list(L, R, K, Xs, Fs),
    { ty_coord_features(K, Fs, F) }.

ty_share_of(np(_, N, D, _), D) :- atom(D), ( memberchk(D, [def, this, that]) -> true ; D == indef, N == sg ).
ty_share_of(of(P, np(_, _, def, _)), poss(P)) :- nonvar(P), P = pron(_, _, _).

%% The first item's noun is no adjective's word (since 1.231.0): a later
%% person's or animal's noun takes its article too (`an aircraft or bird',
%% `the title and author'), where `a small and black dog' is still no `a
%% small' and `a black dog'.
ty_share_plain(L, X) :-
    ( X = of(_, np(M, _, _, _)) -> true ; X = np(M, _, _, _) ),
    atom(M), once(ty_noun(L, M, _, _, Sg, _)), \+ ty_word_class(L, adjective, Sg).

%% The first item is a person's or an animal's noun phrase.
ty_share_animate(L, X) :-
    ( X = of(_, np(M, _, _, _)) -> true ; X = np(M, _, _, _) ),
    atom(M), once(ty_noun(L, M, _, A, _, _)), memberchk(A, [person, animate]).

%% Reading, the conjunction's first word is among the words left: through
%% ty_coord_ahead//2 alone, each possessor of a text with one read its
%% first item twice (Persian's round trips 0.26 % more inferences).
ty_coord_left(L, K, S0) :- ( var(S0) -> true ; ty_conjunction_first(L, K, W), memberchk(W, S0) -> true ).

ty_bare_start(L, S0) :-
    (   var(S0) -> true
    ;   S0 = [W|_], atom(W), \+ ty_word_class(L, article, W), \+ ty_word_class(L, possessive, W)
    ).

ty_bare_join(L, C, S0, S) :-
    ty_coord_np_slot(C, K, Xs),
    ty_coord_ahead(L, K, S0, S0),
    ty_coord_left(L, K, S0),
    ty_coord_list(L, none, K, Xs, _, S0, S),
    maplist(ty_bare_item(L), Xs).

ty_bare_item(L, X) :-
    nonvar(X),
    (   X = np(M, N, D, As)
    ->  (   D == mass
        ->  \+ ( ty_mass_relaxed(L, M), member(A, As), atom(A), ty_word_class(L, noun, A) )
        ;   D == indef, N == pl
        )
    ;   X = name(_) -> true
    ;   ty_coord_np(X, K, Ys), K \== rather, maplist(ty_bare_item(L), Ys)
    ).
%% (since 1.199.0 an item may be bare items joined itself: `the epitome of
%% chivalry and courage and obedience' and([chivalry, and([courage,
%% obedience])]).)

ty_share_item(Sh, X0, X) :-
    (   nonvar(X0), X0 = np(N, Num, D, As), Num == sg, D == mass
    ->  ( Sh = poss(P) -> X = of(P, np(N, sg, def, As)) ; X = np(N, sg, Sh, As) )
    ;   X = X0
    ).

%% An item: a noun phrase or a possessor's, with no marks (none) or with
%% its role's (role(Role)).
ty_conjunct(L, none, X, F) --> { ty_np_slot(X) }, ty_np(L, X, F).
ty_conjunct(L, none, X, F) --> { ty_poss_slot(X) }, ty_poss(L, X, F).
%% A gerund joined (since 1.168.0: `She was accused of cheating and
%% stealing.' and([ger(cheat, none, []), ger(steal, none, [])])), in the
%% gerund's chance as any gerund, inside an adposition phrase alone
%% ('$ty_pagain' names its adposition) and where every item is a gerund
%% (ty_coord_list//5): a gerund joined at a phrase's top or to a noun
%% phrase read `Enjoying exterritorial privileges and rights.' as the
%% gerund and the rights, and `Trying to sound offhanded and reassuring.'
%% as two gerunds.
ty_conjunct(L, none, G, [_, sg, inanimate, n]) -->
    { nb_current('$ty_pagain', PA), atom(PA), PA \== none },
    { var(G) -> true ; G = ger(_, _, _) },
    ty_ger_ahead(L),
    { G = ger(V, O, Js) },
    ty_gerund(L, V, O, Js).
ty_conjunct(L, none, X, F) --> ty_name_here, { ty_name_slot(X) }, ty_name_words(L, X, F).
ty_conjunct(L, role(R), X, F) --> ty_name_here, { ty_name_slot(X) }, ty_name_role(L, R, X, F).
ty_conjunct(L, role(R), X, F) --> { ty_np_slot(X) }, ty_marked_np(L, R, X, F, none).
ty_conjunct(L, role(R), X, F) -->
    { ty_poss_slot(X) },
    ty_mark_slot(L, R, before, Before),
    ty_poss(L, X, F),
    ty_mark_slot(L, R, after, After),
    { ty_marks_ok(L, R, before, F, Before),
      ty_marks_ok(L, R, after, F, After) }.

%% A coordination's features are its last item's but the number, plural
%% for and, and the gender: the items' own where they share one, else m
%% where one is m (Spanish `el niño y la niña son pequeños'), else the
%% first item's.
ty_coord_features(K, Fs, [Def, N, Anim, Gen]) :-
    ( K == rather -> Fs = [[Def, N0, Anim, _]|_] ; last(Fs, [Def, N0, Anim, _]) ),
    ( K == and -> N = pl ; N = N0 ),
    findall(G, member([_, _, _, G], Fs), Gs),
    (   Gs = [G0|Gr], nonvar(G0), forall(member(G1, Gr), G1 == G0) -> Gen = G0
    ;   member(G2, Gs), G2 == m -> Gen = m
    ;   Gs = [Gen|_]
    ).

%% A noun phrase between the marks its role asks for. Next is r when a
%% relative clause follows it (its last word may take a linked form).
%% A role no ty_mark/5 row names ('$ty_munmarked'/2, since 1.178.0) is
%% its noun phrase alone: its slots and checks cost each noun phrase of
%% the round trips twelve inferences.
ty_marked_np(L, Role, NP, Features, Next) -->
    { ty_role_case(L, Role) },
    (   { nonvar(Role), '$ty_munmarked'(L, Role) }
    ->  ty_np(L, NP, Features, Next)
    ;   ty_mark_slot(L, Role, before, Before),
        ty_np(L, NP, Features, Next),
        ty_mark_slot(L, Role, after, After),
        { ty_marks_ok(L, Role, before, Features, Before),
          ty_marks_ok(L, Role, after, Features, After) }
    ).

%% What a slot may hold, reading (unbound) or writing.
ty_np_slot(X) :- var(X), !.
ty_np_slot(np(_, _, _, _)).

ty_rel_slot(X) :- var(X), !, X = rel(_, _).
ty_rel_slot(rel(_, _)).

%% ---- relative clauses ---------------------------------------------------------------
%%
%% A noun phrase with a relative clause is a level of its own, rel: the
%% head (h: the noun phrase, between its role's marks), the marker (m,
%% ty_relative/4: `that', `que', `che', `که') and the clause (c), in an
%% order the template keeps (English `the dog that the boy sees' is h m c).
%% The clause is a verb clause or a copula clause in the language's own
%% order, with a GAP where the head stands in it:
%%
%%     rel(np(dog, sg, def, []),
%%         clause(see, present, pos, np(boy, sg, def, []), gap))
%%
%% A gap (most often no words: the section on the gap below) is its head
%% to every check: the verb agrees
%% with it (`the boys that see the dog'), its role asks its animacy (`the
%% book that sees' is not read), a predicate adjective agrees with it (`la
%% niña que es pequeña'). The marker is the first ty_relative/4 row that
%% fits the gap's role and the head's features; a marker of no words is
%% written nothing (English `the dog the boy sees'). In Persian the head's
%% last word takes a linked form before the clause (ty_linked(persian, n,
%% r, From, To): `سگی که پسر می‌بیند', the dog that the boy sees).
%% The relative clause of an object or a predicate may stand after the
%% verb (ty_relative_after/3, below).

ty_rel(L, Role, rel(NP, C), Features) -->
    ty_rel_open(L),
    ty_ahead(Ahead),
    { ty_order_at(L, rel, Order),
      ty_gap_place(L, Ahead, NP, Features, R, C, C1),
      ty_gap_possible(L, R, Ahead) },
    ty_rel_parts(Order, L, Role, NP, Features, C1, m(Ws, R)),
    ty_here(S9),
    {   ty_rel_marker_ok(L, R, Features, Ws)
    ->  \+ ( Ws == [],
              (   nb_current('$ty_phrase', yes), \+ ( nb_current('$ty_zrel', on), ty_zrel_ok(NP, C1) )
              ;   nb_current('$ty_mass_adj', yes), ty_rel_bare_kind(L, NP)
              ) ),
        \+ ty_rel_noun_clause(Ws, L, NP, C1, R, Ahead, S9)
    ;   ty_ing_rel(C1, Ws),
        \+ ( NP = np(N, _, D, _), ( D == mass -> true ; atom(N), ty_subordinator(L, _, [N|_]) ) )
    }.

%% A bare noun of a person or an animal after a possessor's word (since
%% 1.173.0, ty_mass_ok/3) takes no relative clause of no marker: `the area
%% of teacher training concerned with ...' was the teacher whom training
%% concerned. Asked in the test a phrase's relative clause of no marker
%% makes: a test of its own cost the English bench 1 872 inferences, and
%% one after each possessor read Persian's 5 376.
ty_rel_bare_kind(L, NP) :-
    nonvar(NP), NP = np(N, _, mass, _),
    once(ty_noun(L, N, _, A, _, _)), memberchk(A, [person, animate]).

%% A NOUN OF THE CLAUSE LIST BEFORE THE CLAUSE MARK (since 1.164.0): reading,
%% a relative clause whose gap is the object of a verb that may take none
%% (ty_verb_list(L, no_object, Base), `have' aside) is no reading where the
%% words after the mark are a statement of their own: `The belief that he
%% left.' is the noun's clause (np_pp(np(belief, ...), that(...))); `the
%% news that she brought' and `the idea that she had' are relative clauses.
%% The marker's words first: a relative clause of no marker asks nothing.
ty_rel_noun_clause([M], L, NP, C, R, S0, S) :-
    nonvar(S0), nonvar(R), R = r(o, _), '$ty_clm1'(L, M),
    ty_head_noun(NP, N), ty_noun_of(L, clause, N),
    nonvar(C), C = clause(V, _, _, _, _, _), atom(V), V \== have, ty_verb_of(L, no_object, V),
    append(_, [M|Rest], S0), append(Cl, S, Rest), Cl = [_|_], !,
    once(phrase(ty_subord_statement(L, _), Cl)).

%% A relative clause after its verb (ty_extraposed//5): the marker and the
%% clause, in the rel level's order less the head, which was read where
%% its role stands. X is x(Head, Features, Clause).
ty_rel_tail(L, x(NP, Features, C)) -->
    ty_ahead(Ahead),
    { ty_order_at(L, rel, [h|Order]),
      ty_gap_place(L, Ahead, NP, Features, R, C, C1),
      ty_gap_possible(L, R, Ahead) },
    ty_rel_parts(Order, L, none, NP, Features, C1, m(Ws, R)),
    { ty_rel_marker_ok(L, R, Features, Ws) }.

%% THE RELATIVE CLAUSE AFTER THE VERB: ty_relative_after(L, Part, Rank),
%% Part s (a subject), o (a verb clause's object) or p (a copula clause's
%% predicate), moves the clause to the end of its clause, the head staying
%% where its part stands (Persian `دختر سگ سیاهی را می‌بیند که می‌خوابد',
%% `سگ حیوانی است که می‌خوابد', `سگی می‌خوابد که پسر می‌بیند'). The part
%% becomes the head (sh(X), oh(X), ph(X)), and the tail (st(X), ot(X),
%% pt(X)) goes last. Rank first: it is written, and the clause in place is
%% read too; second: the clause in place is written, and this one read
%% (Persian's subject). Reading, it is tried only where a marker word is
%% among the words left; the rel order must begin with the head.
ty_extraposed(L, Part, X, Order0, Order, S0, S0) :-
    (   ty_relative_after(L, Part, Rank),
        ty_order_at(L, rel, [h|_]),
        (   nonvar(X) -> X = rel(_, _)
        ;   nonvar(S0) -> ty_marker_ahead(L, S0)
        ;   true
        ),
        ty_head_tail(Part, Head, Tail),
        append(Before, [Part|After], Order0)
    ->  append(Before, [Head|After], Order1),
        append(Order1, [Tail], Moved),
        (   Rank == first
        ->  ( Order = Moved ; Order = Order0 )
        ;   ( Order = Order0 ; Order = Moved )
        )
    ;   Order = Order0
    ).

ty_head_tail(s, sh(X), st(X)).
ty_head_tail(o, oh(X), ot(X)).
ty_head_tail(p, ph(X), pt(X)).

%% The head of a subject whose relative clause stands after the verb.
ty_subject_head(L, rel(NP, Cl), x(NP, F, Cl)) --> ty_marked_np(L, s, NP, F, r).

%% Reading, a relative clause starts only where it may:
%%   - not where one is open that has read no word yet: in an order with
%%     the clause first (c h), the clause's first role would start a
%%     relative clause there again, for ever. The places are the counts of
%%     the words left (`$ty_rel_open', set to f([]) where a parse starts;
%%     inside f/1 for the reason ty_fault/1 gives);
%%   - in a language whose every marker is a word, only where a marker
%%     word (a relative pronoun's too) is among the words left: every noun
%%     phrase read would else try a relative clause after it.
ty_rel_open(L, S0, S0) :-
    (   var(S0)
    ->  true
    ;   length(S0, N),
        ( nb_current('$ty_rel_open', f(Open)) -> true ; Open = [] ),
        \+ memberchk(N, Open),
        (   ty_relative(L, _, [], _)
        ->  true
        ;   ty_marker_ahead(L, S0)
        ->  true
        ),
        b_setval('$ty_rel_open', f([N|Open]))
    ).

%% A language that puts a comma before the marker has one ahead too.
ty_marker_ahead(L, S0) :-
    ( ty_relative_comma(L) -> memberchk(',', S0) ; true ),
    (   ty_relative(L, _, [W|_], _), memberchk(W, S0)
    ;   ty_relative_pronoun(L, Ws, _), ty_all_ahead(Ws, S0)
    ;   ty_relative_possessive(L, Ws, _), ty_all_ahead(Ws, S0)
    ), !.

ty_all_ahead(Ws, S0) :- forall(member(W, Ws), memberchk(W, S0)).

%% ---- the gap ------------------------------------------------------------------------
%%
%% THE GAP is where the head stands in its relative clause: the subject or
%% the object of a verb clause, the noun phrase of an adposition phrase
%% (an adjunct, `the house in which the dog sleeps', or a verb's
%% complement, `the girl that the boy thinks about'), or the subject of a
%% copula clause. Writing, the IR says which; reading, each is tried. Inside
%% the clause the gap is gap(Head, Features, r(Place, Rule)): Place s, o,
%% c(Verb) (a complement) or j(Adposition) (an adjunct), and Rule how it is
%% written, as ty_gap(L, Place, Rule) says, the first row written and every
%% row read:
%%
%%     gap          nothing (o: the default with no row)
%%     resumptive   a pronoun of the head's features (ty_resumptive/3): an
%%                  object with its marks (Persian `که پسر آن را
%%                  می‌بیند'), after the adposition (`که سگ در آن
%%                  می‌خوابد')
%%     stays        (pp) the adposition alone (`the house that the dog
%%                  sleeps in')
%%     moves        (pp) nothing: the adposition moves into the marker, with
%%                  a relative pronoun of the head's features
%%                  (ty_relative_pronoun/3: `la casa en la que el perro
%%                  duerme', `la casa in cui il cane dorme', `the house in
%%                  which the dog sleeps')
%%
%% A gap in an adposition phrase needs a pp row: a language with none has
%% no such relative clause. Reading, an adjunct's gap is the clause's only
%% adjunct.
:- dynamic(ty_gap_place/7).
ty_gap_place(_, _, NP, F, r(s, gap), clause(V, T, P, gap, O, Js),
             clause(V, T, P, gap(NP, F, r(s, gap)), O, Js)).
%% A GAP IN AN INFINITIVE OBJECT (since 1.164.0): the object of the verb's
%% infinitive, tried before the verb's own object (`The gizmo that you will
%% want to use is new.' rel(..., clause(want, future, pos, pron(2, _, _),
%% inf(use, gap, []), [])); the verb's object with `to use' an adposition
%% phrase came first).
ty_gap_place(L, Ahead, NP, F, R, clause(V, T, P, S, inf(V2, gap, Js2), Js), clause(V, T, P, S, inf(V2, gap(NP, F, R), Js2), Js)) :-
    ty_inf_gap_ahead(Ahead, L), ty_gap_rule(L, o, Rule), R = r(o, Rule).
ty_gap_place(L, _, NP, F, R, clause(V, T, P, S, gap, Js), clause(V, T, P, S, gap(NP, F, R), Js)) :-
    (   ty_gap_rule(L, o, Rule), R = r(o, Rule)
    ;   ty_gap_rule(L, pp, Rule), R = r(c(V), Rule)
    ).
ty_gap_place(L, _, NP, F, R, clause(V, T, P, S, O, Js0), clause(V, T, P, S, O, Js)) :-
    ty_gap_rule(L, pp, Rule),
    R = r(j(Prep), Rule),
    ty_gap_adjunct(Js0, Prep, gap, gap(NP, F, R), Js).
ty_gap_place(_, _, NP, F, r(s, gap), copula(T, P, gap, Pred), copula(T, P, gap(NP, F, r(s, gap)), Pred)).
ty_gap_place(L, _, NP, F, R, C0, C) :-
    (   var(C0) -> \+ nb_current('$ty_whose', f(no)) ; true ),
    ty_poss_gap_place(L, NP, F, R, C0, C).
%% A GAP IN A COPULA'S ADPOSITION PHRASE (since 1.211.0: `the side we are
%% on' rel(np(side, sg, def, []), copula(present, pos, pron(1, pl, _),
%% pp(on, gap)))): the adposition stays, right after a form of `be', and
%% only the clause's end, a comma, `than', a conjunction or a verb of `be'
%% comes after it (ty_cgap_ahead/2). Read wherever a relative clause was
%% read, it took the first reading of `The difficulties in which the
%% question is involved.' and cost eight lines of the first set their
%% reading.
%% The clause is asserted while the flag is on (ty_cgap_switch/1): a test
%% of the flag in a clause of its own cost every relative clause read an
%% inference, 1 300 of a line of the second set at the measure's limit.
ty_cgap_place(L, Ahead, Prep, R) :-
    ty_cgap_ahead(L, Ahead),
    ty_gap_rule(L, pp, stays),
    R = r(j(Prep), stays).

ty_cgap_switch(F) :-
    (   nb_current('$ty_cgap_on', F0), F0 == F
    ->  true
    ;   F == maybe
    ->  assertz((ty_gap_place(L, Ahead, NP, Fe, R, copula(T, P, S, pp(Prep, gap)), copula(T, P, S, pp(Prep, gap(NP, Fe, R)))) :-
                     ty_cgap_place(L, Ahead, Prep, R))),
        nb_setval('$ty_cgap_on', maybe)
    ;   forall(clause(ty_gap_place(A1, A2, A3, A4, A5, A6, A7), ty_cgap_place(B1, B2, B3, B4)),
               retract((ty_gap_place(A1, A2, A3, A4, A5, A6, A7) :- ty_cgap_place(B1, B2, B3, B4)))),
        nb_setval('$ty_cgap_on', no)
    ).

ty_cgap_ahead(_, Ahead) :- var(Ahead), !.
ty_cgap_ahead(L, Ahead) :-
    append(_, [B, Pr|Rest], Ahead), memberchk(B, [is, are, was, were, am, be, been]), atom(Pr),
    ( Rest == [] -> true ; Rest = [X|_], memberchk(X, [',', than, and, but, or, is, are, was, were]) ),
    ty_word_class(L, adposition, Pr), !.

%% The gap in an infinitive is asked only where the words ahead hold a
%% verb's first word, of a verb that takes an infinitive, right before the
%% infinitive's mark (`want to'): asked of every relative clause, it cost
%% the reading of a line 1.1 to 2.2 million inferences more.
ty_inf_gap_ahead(Ahead, _) :- var(Ahead), !.
ty_inf_gap_ahead(Ahead, L) :-
    nb_current('$ty_pinf', f(yes)), '$ty_inf_made'(L),
    ty_infinitive_mark(L, [M|_]),
    append(_, [W1, M|_], Ahead), atom(W1), '$ty_vfirst'(W1, L, B), atom(B), ty_verb_of(L, infinitive, B), !.

ty_poss_gap_place(L, NP, F, R, clause(V, T, P, S0, O, Js), clause(V, T, P, S, O, Js)) :-
    ty_poss_gap_in(L, s, NP, F, R, S0, S).
ty_poss_gap_place(L, NP, F, R, clause(V, T, P, S, O0, Js), clause(V, T, P, S, O, Js)) :-
    ty_poss_gap_in(L, o, NP, F, R, O0, O).
ty_poss_gap_place(L, NP, F, R, copula(T, P, S0, Pred), copula(T, P, S, Pred)) :-
    ty_poss_gap_in(L, s, NP, F, R, S0, S).
ty_poss_gap_place(L, NP, F, R, clause(V, T, P, S, O, Js0), clause(V, T, P, S, O, Js)) :-
    (   var(Js0) -> \+ nb_current('$ty_whose', f(no)) ; true ),
    ty_gap(L, poss, Rule),
    Rule \== stays,
    R = r(poss(j(Prep, _), NP2, _), Rule),
    ty_gap_adjunct(Js0, Prep, of(gap, NP2), of(gap(NP, F, R), NP2), Js).

%% The possessor of a subject or an object as the gap (`the boy whose dog
%% sleeps'): of(gap, Possessed) in the IR, the rule ty_gap(L, poss, Rule)'s;
%% r(poss(Role, Possessed, Features), Rule) carries the possessed and its
%% features from the marker to its place.
ty_poss_gap_in(L, Role, NP, F, R, X0, of(gap(NP, F, R), NP2)) :-
    (   var(X0) -> \+ nb_current('$ty_whose', f(no)) ; true ),
    X0 = of(gap, NP2),
    ty_gap(L, poss, Rule),
    R = r(poss(Role, NP2, _), Rule).

%% Reading, a gap is tried only where the words it needs are among the
%% words left: a pronoun's, a moved adposition's pronoun, an adposition
%% that stays (every noun phrase of English, whose object takes a marker
%% of no words, would else try each). Writing, every gap is possible.
ty_ahead(S0, S0, S0).

ty_gap_possible(L, r(Pl, Rule), Ahead) :-
    (   var(Ahead) -> true
    ;   Rule == gap -> true
    ;   Pl = poss(_, _, _) -> ( ( Rule == moves ; Rule == stays ) -> once(( ty_relative_possessive(L, Ws, _), ty_all_ahead(Ws, Ahead) )) ; true )
    ;   Rule = moves(_) -> once(( ty_relative_pronoun(L, Ws, _), ty_all_ahead(Ws, Ahead) ))
    ;   Rule == resumptive -> once(( ty_resumptive(L, Ws, _), ty_all_ahead(Ws, Ahead) ))
    ;   Pl = c(_) -> once(( ty_complement(L, _, Ws), ty_all_ahead(Ws, Ahead) ))
    ;   ty_adp_ahead(L, Ahead)
    ).

%% An adposition's words among the words left: the text's adpositions
%% ('$ty_adp', ty_adp_flag/2) where a read set them, so a text with none
%% asks no row (English has 43 since 1.84.0, and the walk over them all
%% cost its round trips 10 % more inferences); else every row.
ty_adp_ahead(L, Ahead) :-
    (   nb_current('$ty_adp', f(As))
    ->  As = [_|_],
        once(( member(W, As), ty_adposition(L, _, [W|Ws]), ty_all_ahead([W|Ws], Ahead) ))
    ;   once(( ty_adposition(L, _, Ws), ty_all_ahead(Ws, Ahead) ))
    ).

%% How a gap is written at Place: the rows, the first written; an object
%% with no row is a gap. A moved adposition is moves(Words).
ty_gap_rule(L, o, Rule) :-
    (   ty_gap(L, o, _) -> ty_gap(L, o, Rule) ; Rule = gap ).
ty_gap_rule(L, pp, Rule) :-
    ty_gap(L, pp, Rule0),
    ( Rule0 == moves -> Rule = moves(_) ; Rule = Rule0 ).

%% An adjunct's gap: the clause's adjuncts are gapped(Prep, X, Gap, Js), Js
%% the IR's list with pp(Prep, X) in it once (X gap, or of(gap, NP): `in
%% whose house'), the clause's own adjunct pp(Prep, Gap), which ty_adjuncts//2 reads
%% or writes beside the other adjuncts (`la casa en la que el perro duerme
%% hoy').
ty_gap_adjunct(Js0, Prep, X, G, gapped(Prep, X, G, Js0)) :-
    (   var(Js0) -> true ; once(member(pp(Prep, X), Js0)) ).

%% A role's gap is a subject's or a plain object's.
ty_role_gap(s).
ty_role_gap(o).

%% A gap whose adposition moved into the marker: its words.
ty_gap_moved_from(X, Ws) :-
    nonvar(X),
    (   X = gap(_, _, r(_, moves(Ws))) -> true
    ;   X = of(G, _), nonvar(G), G = gap(_, _, r(poss(j(_, Ws), _, _), Rule)), Rule == moves
    ).

%% What a gap writes where no role's marks stand (in an adposition phrase).
ty_gap_words(_, _, r(_, Rule)) --> { Rule \== resumptive }.
ty_gap_words(L, [_, N, A, G], r(_, resumptive)) --> ty_resumptive_words(L, [def, N, A, G]).

%% A pronoun that fits the head's features, the first ty_resumptive/3 row
%% written (Persian `او' for a living thing, `آن' for a thing, `آنها' for
%% several; `آن' is read of an animal too). Features not known yet (a head
%% after its clause) fit none.
ty_resumptive_words(L, F) -->
    ty_words(1, 2, Ws, ty_fitting(ty_resumptive(L), F, Ws)).

ty_fitting(Table, F, Ws) :-
    call(Table, Ws, Alternatives),
    once(( member(Need, Alternatives), ty_known_subset(Need, F) )).

ty_known_subset(Need, F) :-
    forall(member(X, Need), ( member(Y, F), ty_feature_is(X, Y) )).

%% A row's condition: every feature of Need among the Features (a person
%% is animate too).
ty_features_have([], _).
ty_features_have([X|Xs], F) :-
    (   memberchk(X, F) -> true
    ;   X == animate, memberchk(person, F)
    ),
    ty_features_have(Xs, F).

ty_feature_is(X, Y) :- ( Y == X -> true ; X == animate, Y == person ).

ty_rel_parts([], _, _, _, _, _, _) --> [].
ty_rel_parts([P|Ps], L, Role, NP, F, C, M) -->
    ty_rel_part(P, L, Role, NP, F, C, M),
    ty_rel_parts(Ps, L, Role, NP, F, C, M).

%% M is m(Words, r(Place, Rule)): the marker is looked up for the gap where
%% it is read, so a clause after a marker no row gives that gap is not
%% read at all (English: no marker is no subject's). A moved adposition's
%% marker is its words and a relative pronoun (`en la que', `in cui').
ty_rel_part(h, L, Role, NP, F, _, _) --> ty_marked_np(L, Role, NP, F, r).
%% A quantifier pronoun as the head (since 1.142.0: `Everything that comes
%% into existence', `anyone who sees the parched fields'), one of some,
%% every, no or any: `this' and `that' alone are none (`Puzzled that she
%% left.'); since 1.146.0 `those', a head alone (`those who are ill'); since 1.161.0 `much' (`Much that was dark is now quite clear to me.'). Reading, only where the text holds such a pronoun's first word
%% ('$ty_qp'), asked first: each relative clause tried on a noun phrase
%% tries this head too, and through ty_qp_slot/1 and ty_qp_here//0 it cost
%% the English round trips 0.75 % more inferences.
ty_rel_part(h, L, Role, Qp, F, _, _) -->
    { var(Qp) -> nb_current('$ty_qp', f(yes)), Qp = qp(_, _) ; Qp = qp(_, _) },
    ty_qp_role(L, Role, Qp, F),
    { Qp = qp(Q, K), memberchk(Q, [some, every, no, any, those, much]), ( Q == those -> K == person ; true ) }.
ty_rel_part(m, L, _, _, _, _, m(Ws, R)) -->
    { R = r(poss(Pl, NP2, F2), Rule), Rule == moves }, !,
    ty_rel_comma(L),
    ty_poss_marker(Pl, L, NP2, F2, Ws).

ty_rel_part(m, L, _, _, _, _, m(Ws, R)) -->
    { ty_marker_span(R, Min, Max) },
    ty_rel_comma(L),
    ty_words(Min, Max, Ws, ty_marker_words(L, R, Ws)).
%% The participle's relative clause (since 1.154.0): a subject's gap and
%% no marker, its clause in the tense gerund; reading, in the participle's
%% chance alone (ty_ing_rel/2). The head holds what it asks: with its tests
%% in the body, at every relative clause English tries after a noun, it
%% cost the English bench 0.17 % more inferences.
ty_rel_part(m, _, _, _, _, clause(_, T, pos, _, _, _), m([], r(s, _))) -->
    { T == gerund -> true ; var(T), nb_current('$ty_ingrel', on), T = gerund }.
ty_rel_part(c, L, _, _, _, C, m(Ws, _)) --> ty_rel_clause(L, C, Ws), ty_rel_close(L).

%% THE COMMAS OF A RELATIVE CLAUSE (ty_relative_comma(L): German `Der Hund,
%% der schläft, ist klein.'): a comma before the marker, and one after the
%% clause, which the writer drops where the sentence ends (ty_comma_join/2);
%% reading, the clause's comma is there, or the sentence ends.
ty_rel_comma(L) --> ( { ty_relative_comma(L) } -> [','] ; [] ).

ty_rel_close(L, S0, S) :-
    (   ty_relative_comma(L)
    ->  (   var(S0) -> S0 = [','|S]
        ;   S0 = [','|S1] -> S = S1
        ;   S0 == [], S = []
        )
    ;   S = S0
    ).

%% A moved possessor's marker: the possessive relative pronoun and the
%% possessed, between a role's marks (`a cuyos perros'), or after the
%% adjunct's adposition (`in whose house', `en cuya casa', `nella cui
%% casa'); Ws is the pronoun's words. The possessed takes the case of its role, or of the
%% adposition (German `dessen kleinen Hund', `in dessen kleinem Haus').
ty_poss_marker(j(Prep, AWs), L, NP2, F2, Ws) --> !,
    ty_words(1, 3, AWs, ty_adposition(L, Prep, AWs)),
    ty_words(1, 2, Ws, ty_relative_possessive(L, Ws, _)),
    { ty_case_after_words(L, AWs) },
    ty_np(L, NP2, F2, bare(none)).
ty_poss_marker(Role, L, NP2, F2, Ws) -->
    ty_mark_slot(L, Role, before, Before),
    ty_words(1, 2, Ws, ty_relative_possessive(L, Ws, _)),
    { ( ty_case(L, Role, C) -> b_setval('$ty_case', C) ; true ) },
    ty_np(L, NP2, F2, bare(none)),
    ty_mark_slot(L, Role, after, After),
    { ty_marks_ok(L, Role, before, F2, Before),
      ty_marks_ok(L, Role, after, F2, After) }.

ty_marker_span(r(_, Rule), 2, 5) :- nonvar(Rule), Rule = moves(_), !.
ty_marker_span(_, 0, 2).

ty_marker_words(L, r(Pl, Rule), Ws) :-
    (   Rule = moves(AWs)
    ->  ty_moved_words(L, Pl, AWs),
        ty_relative_pronoun(L, PWs, _),
        append(AWs, PWs, Ws)
    ;   Rule == stays, Pl = poss(_, _, _)
    ->  ty_relative_possessive(L, Ws, _)
    ;   ty_gap_marker_role(Pl, Role),
        ty_relative(L, R, Ws, _),
        ty_fits(R, Role)
    ).

%% The adposition that moved: a complement's, of its verb (any verb's, the
%% verb not read yet), or an adjunct's.
ty_moved_words(L, c(V), Ws) :- ty_complement_words(L, V, Ws).
ty_moved_words(L, j(Prep), Ws) :- ty_adposition(L, Prep, Ws).

%% A gap in an adposition phrase takes the object's markers.
ty_gap_marker_role(s, s).
ty_gap_marker_role(o, o).
ty_gap_marker_role(c(_), o).
ty_gap_marker_role(j(_), o).
ty_gap_marker_role(poss(_, _, _), o).

%% A relative clause is a subordinate one (`$ty_sub'), whose verb
%% ty_verb_last/2 may put last.
ty_rel_clause(L, C, []) -->
    { C = clause(_, T, _, _, _, _), T == gerund }, !,
    { ( nb_current('$ty_command', X0) -> true ; X0 = none ),
      b_setval('$ty_command', g(C)) },
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_clause(L, C)) ; ty_clause(L, C) ),
    { b_setval('$ty_command', X0) }.
ty_rel_clause(L, C, _) -->
    { C = clause(_, _, _, _, _, _) },
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_clause(L, C)) ; ty_clause(L, C) ).
ty_rel_clause(L, C, _) -->
    { C = copula(_, _, _, _) },
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_copula_clause(L, C)) ; ty_copula_clause(L, C) ).
%% A passive (since 1.99.0, ty_passive//2), after the other readings: `the
%% pages that were divided into columns', `the difficulties in which the
%% question is involved'. Only after a marker of one word or more (Ws,
%% bound where the marker comes first), and not where the gap is the
%% object's or its possessor's (a passive's object is none or an
%% infinitive): tried after every noun of English too, whose object takes
%% a marker of no words, a long sentence with `was' cost three times the
%% inferences to read.
ty_rel_clause(L, C, Ws) -->
    { Ws \== [],
      C = clause(_, pass(_), _, _, O, _), '$ty_pass_made'(L),
      \+ ty_gap_object(O) },
    ty_pass_ahead(L),
    (   { '$ty_sub_used'(L) } -> ty_sub(ty_passive(L, C)) ; ty_passive(L, C) ).

ty_gap_object(O) :-
    nonvar(O),
    (   O = gap(_, _, _) -> true
    ;   O = of(G, _), nonvar(G), G = gap(_, _, _)
    ).

ty_sub(G, S0, S) :-
    (   nb_current('$ty_sub', Old) -> true ; Old = no ),
    (   nb_current('$ty_kein', K) -> true ; K = none ),
    (   nb_current('$ty_kein_used', U) -> true ; U = no ),
    b_setval('$ty_sub', yes),
    phrase(G, S0, S),
    b_setval('$ty_sub', Old),
    b_setval('$ty_kein', K),
    b_setval('$ty_kein_used', U).

%% THE VERB LAST: ty_verb_last(L, rel) puts the verb (V, v or c) of a
%% relative clause after its other parts, the negation's too (German `der
%% Hund, den der Junge nicht sieht', `der Hund, der klein ist').
ty_verb_final(L, V, O0, O) :-
    (   nb_current('$ty_sub', yes), ty_verb_last(L, rel),
        selectchk(V, O0, O1)
    ->  append(O1, [V], O)
    ;   O = O0
    ).

%% The marker read is one a row gives for the gap and the head's features
%% (English `who' for an animate head, `which' for a thing; Spanish `en la
%% que' for a feminine one); a possessive relative pronoun's
%% row names the possessed's features, or the head's (German `dessen').
ty_rel_marker_ok(L, r(Pl, Rule), Features, Ws) :-
    Pl = poss(_, _, F2), ( Rule == moves ; Rule == stays ), !,
    ty_relative_possessive(L, Ws, Alternatives),
    member(Need, Alternatives),
    (   nonvar(Need), Need = head(H)
    ->  ty_features_have(H, Features)
    ;   ty_features_have(Need, F2)
    ), !.
%% A moved adposition's relative pronoun takes the adposition's case,
%% where the language has cases (German `in dem', `an das').
ty_rel_marker_ok(L, r(Pl, Rule), Features, Ws) :-
    (   Rule = moves(AWs)
    ->  append(AWs, PWs, Ws),
        ty_relative_pronoun(L, PWs, Alternatives),
        ( ty_case_after(L, AWs, C) -> F1 = [C|Features] ; F1 = Features )
    ;   ty_gap_marker_role(Pl, Role),
        ty_relative(L, R, Ws, Alternatives),
        ty_fits(R, Role),
        F1 = Features
    ),
    member(Need, Alternatives),
    ty_features_have(Need, F1), !.

%% The marks read are the ones the features need; in a repair, a mark
%% missing or too many is a fault.
%% A role and a place no ty_mark/5 row names need no mark: the load
%% notes those that have one ('$ty_marked'/3, since 1.177.0), and only
%% they are searched (Persian's and Spanish's objects).
ty_marked_make(L) :-
    retractall('$ty_pabs'(_, L, _)),
    forall(ty_possessive_alone(L, [W], PrC), assertz('$ty_pabs'(W, L, PrC))),
    retractall('$ty_marked'(L, _, _)), retractall('$ty_munmarked'(L, _)),
    forall(( ty_mark(L, R, P, _, _), \+ '$ty_marked'(L, R, P) ), assertz('$ty_marked'(L, R, P))),
    forall(( ty_values(role, Rs), member(R, Rs), \+ '$ty_marked'(L, R, _) ), assertz('$ty_munmarked'(L, R))).

ty_marks_ok(L, Role, Place, Features, Marks) :-
    (   '$ty_marked'(L, Role, Place)
    ->  ty_marks_needed(L, Role, Place, Features, Needed)
    ;   Needed = []
    ),
    (   Needed = Marks
    ->  true
    ;   nb_current('$ty_lenient', yes),
        ty_fault(mark(Role, Marks, Needed))
    ).

ty_mark_slot(L, Role, Place, [W]) -->
    [W], { ty_mark(L, Role, Place, W, _) },
    ty_meant(L, mark(Role), [W]).
ty_mark_slot(_, _, _, []) --> [].

ty_marks_needed(L, Role, Place, Features, Marks) :-
    findall(W, ( ty_mark(L, Role, Place, W, Alternatives),
                 member(Need, Alternatives),
                 ty_features_have(Need, Features) ), Marks0),
    sort(Marks0, Marks).

%% ---- the cases ------------------------------------------------------------------
%%
%% A LANGUAGE WITH CASES (one with ty_case/3 rows: German) writes a noun
%% phrase in the case its place gives it: a role's (ty_case(L, Role,
%% Case), Role s, o, p or g) or an adposition's (ty_case_after(L, Words,
%% Case)). The case is kept for the phrase (`$ty_case') where the role or
%% the adposition stands, and the article (ty_article_case/6), the noun
%% (ty_noun_case/5, a form that is not the nominative's), an adjective's
%% ending and a question word (ty_wh_case/4) take it; a phrase where
%% nothing set one takes any.
ty_cased(L) :- '$ty_cased'(L).

%% Where a parse starts, the globals of a language with cases are set back,
%% and the adverb read inside a verb's words (`$ty_vadv', ty_vg_adverb/10)
%% of every language: asked first whether the language has the row, the
%% reset cost twice the inferences.
%% The words that deny a comparative alone (since 1.169.0,
%% ty_adjective_list(L, comparative_denial, Words)): '$ty_avn'/2, and a
%% grading word's table too ('$ty_avw'/2) for the flag. A clause of its
%% own: in ty_feats_make/1 the clause passed a page.
ty_feats_avn(L) :-
    forall(( ty_adjective_list(L, comparative_denial, NWs), member(NW, NWs), atom(NW) ),
           ( assertz('$ty_avn'(NW, L)), ( '$ty_avw'(NW, L) -> true ; assertz('$ty_avw'(NW, L)) ) )).

ty_parse_reset(L) :-
    b_setval('$ty_vadv', none),
    (   '$ty_cased'(L)
    ->  b_setval('$ty_case', any), b_setval('$ty_sub', no),
        b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   '$ty_kein_lang'(L)
    ->  b_setval('$ty_kein', none), b_setval('$ty_kein_np', no)
    ;   true
    ).

%% A possessive pronoun's words by their first word, and since 1.179.0 a
%% possessive pronoun alone's word ('$ty_ppw'/3, ty_pron_in/2's table).
ty_ppw_make(L) :-
    retractall('$ty_ppw'(L, _, _)),
    forall(( ty_possessive_pronoun(L, Ws1, _, _), Ws1 = [W1|_] ; ty_possessive_alone(L, Ws1, _), Ws1 = [W1] ),
           ( '$ty_ppw'(L, W1, Ws1) -> true ; assertz('$ty_ppw'(L, W1, Ws1)) )).

%% THE LANGUAGE'S FEATURES the hot paths ask, as facts typology_load/1
%% makes: a call of one is a step, where asking the rows was a once/1 that
%% failed. And a language with cases has each article of a case as a
%% ty_article/5 row of its definiteness, gender and number too.
ty_feats_make(L) :-
    retractall('$ty_cased'(L)), retractall('$ty_declines'(L)),
    retractall('$ty_kein_lang'(L)), retractall('$ty_artk'(L)), retractall('$ty_sub_used'(L)), retractall('$ty_commands'(L)),
    retractall('$ty_noun_pp'(L)), retractall('$ty_unsaid'(L)), retractall('$ty_nmod'(L, _)),
    retractall('$ty_conjw'(L, _, _)), retractall('$ty_adjcl'(L)), retractall('$ty_clm1'(L, _)),
    ty_feats_lists(L),
    forall(( member(CjK, [and, or, but, rather, nor, either, if]), ty_conjunction_first(L, CjK, CjW), atom(CjW),
             \+ '$ty_conjw'(L, CjK, CjW) ),
           assertz('$ty_conjw'(L, CjK, CjW))),
    retractall('$ty_apc'(L, _)), retractall('$ty_avp'(L, _)), retractall('$ty_avw'(_, L)), retractall('$ty_avn'(_, L)),
    retractall('$ty_apn'(L, _)), retractall('$ty_aend'(L, _)),
    ( ty_adjective_phrase_noun(L, ApN) -> assertz('$ty_apn'(L, ApN)) ; true ),
    forall(( ty_adjective_ending(L, _, _, _, _, AEnd), AEnd \== '', \+ '$ty_aend'(L, AEnd) ), assertz('$ty_aend'(L, AEnd))),
    (   ty_adjective_adverb(L, AvP)
    ->  assertz('$ty_avp'(L, AvP)),
        forall(( ty_adverb(L, _, AvW), atom(AvW), ty_av_word_ok(L, AvW), \+ '$ty_avw'(AvW, L) ),
               assertz('$ty_avw'(AvW, L))),
        forall(( '$ty_avlast'(L, AgWs), member(AgW, AgWs), \+ '$ty_avw'(AgW, L) ), assertz('$ty_avw'(AgW, L))),
        ty_feats_avn(L)
    ;   true
    ),
    ( ty_adjective_complement(L, ApP) -> assertz('$ty_apc'(L, ApP)) ; true ),
    ( ty_noun_adposition(L, after) -> assertz('$ty_noun_pp'(L)) ; true ),
    ( ty_subject_unsaid(L, 3) -> assertz('$ty_unsaid'(L)) ; true ),
    ( ty_noun_modifier(L, NmP) -> assertz('$ty_nmod'(L, NmP)) ; true ),
    %% since 1.218.0 a verb's own imperative rows too (Persian's)
    ( ( once(ty_tense_form(L, imperative, _, _, _)) ; once(ty_verb(L, _, imperative, _, _, _)) ) -> assertz('$ty_commands'(L)) ; true ),
    ty_feats_cmdart(L),
    ( once(ty_case(L, _, _)) -> assertz('$ty_cased'(L)) ; true ),
    ty_feats_links(L),
    ( once(ty_adjective_ending(L, _, _, _, _, _)) -> assertz('$ty_declines'(L)) ; true ),
    ( once(ty_negative_article(L, _, _, _, _)) -> assertz('$ty_kein_lang'(L)) ; true ),
    (   '$ty_cased'(L) -> assertz('$ty_artk'(L))
    ;   '$ty_kein_lang'(L) -> assertz(('$ty_artk'(L) :- ty_kein_np))
    ;   true
    ),
    (   ( once(ty_verb_last(L, _)) ; '$ty_kein_lang'(L) )
    ->  assertz('$ty_sub_used'(L))
    ;   true
    ),
    ty_artfits_make(L),
    retractall('$ty_adpw'(_, L, _)), retractall('$ty_adpf'(_, L)),
    forall(( ty_adposition(L, PM, PWs), is_list(PWs), sort(PWs, PUs), member(PU, PUs), atom(PU) ),
           assertz('$ty_adpw'(PU, L, PM))),
    forall(( ty_adposition(L, _, [PF|_]), atom(PF), \+ '$ty_adpf'(PF, L) ), assertz('$ty_adpf'(PF, L))),
    forall(retract((ty_adp_flag(L, _) :- findall(_, _, _), _)), true),
    retractall('$ty_adp_made'(L)),
    ( aggregate_all(count, ty_adposition(L, _, _), PN), PN > 16 -> PMany = yes ; PMany = no ),
    ty_adp_flag_clause(L, PMany, PCl), asserta(PCl), assertz('$ty_adp_made'(L)),
    retractall('$ty_art_words'(L, _, _, _)),
    retractall('$ty_art_multi'(L, _, _, _)),
    forall(( ty_article(L, _, _, _, AW), atomic_list_concat([AW1, AW2|AWs], ' ', AW) ),
           ( '$ty_art_multi'(L, AW1, AW, [AW2|AWs]) -> true ; assertz('$ty_art_multi'(L, AW1, AW, [AW2|AWs])) )),
    retractall('$ty_poss_drop'(L, _, _)),
    (   once(ty_possessive(L, PDO0, PDW, drop))
    ->  ( PDW == [] -> exclude(==(p), PDO0, PDO) ; PDO = PDO0 ), assertz('$ty_poss_drop'(L, PDO, PDW))
    ;   true
    ),
    retractall('$ty_artm_def'(L, _, _, _, _)),
    retractall('$ty_artm_made'(L)),
    forall(( ty_article(L, AD, _, _, AW), '$ty_art_multi'(L, AW1, AW, AWr), \+ '$ty_artm_def'(L, AD, AW, AW1, AWr) ),
           assertz('$ty_artm_def'(L, AD, AW, AW1, AWr))),
    ( '$ty_art_multi'(L, _, _, _) -> assertz('$ty_artm_made'(L)) ; true ),
    retractall('$ty_art_mrd'(L, _, _, _, _)),
    forall('$ty_art_multi'(L, MW1, MW, MRest), ( append(MRest, MS, MS1), assertz('$ty_art_mrd'(L, MW1, MW, MS1, MS)) )),
    retractall('$ty_qp_first'(L, _, _, _, _)),
    retractall('$ty_end_adv'(_, L)),
    forall(( ty_adjective_list(L, end_adverb, EAs), member(EA, EAs) ), assertz('$ty_end_adv'(EA, L))),
    forall(ty_quantifier_pronoun(L, Q, K, [QW1|QWs]),
           (   ( QWs == [], memberchk(Q, [more, less]) ) -> assertz('$ty_qp_first'(L, QW1, Q, K, '$qp_tail'))
           ;   assertz('$ty_qp_first'(L, QW1, Q, K, QWs))
           )),
    retractall('$ty_qp_link'(_, L, _, _)),
    forall(( ty_quantifier_pronoun(L, Q, K, [QW]), ty_linked(L, n, h, _, _), ty_link_form(L, n, h, QW, QLW), QLW \== QW ),
           assertz('$ty_qp_link'(QLW, L, Q, K))),
    retractall('$ty_ending'(L, _, _, _, _, _)),
    forall(ty_article_case(L, Def, G, N, _, W),
           ( ty_article(L, Def, G, N, W) -> true ; assertz(ty_article(L, Def, G, N, W)) )),
    retractall('$ty_crow'(L, _, _, _, _, _)),
    retractall('$ty_cagree'(L, _, _, _, _, _)),
    forall(ty_copula(L, K, T, N, P, Ws),
           (   member(X, Ws), compound(X), X = agree(_)
           ->  ( '$ty_cagree'(L, K, T, N, P, Ws) -> true ; assertz('$ty_cagree'(L, K, T, N, P, Ws)) )
           ;   ( '$ty_crow'(L, K, T, N, P, Ws) -> true ; assertz('$ty_crow'(L, K, T, N, P, Ws)) ) )),
    retractall('$ty_cword'(L, _, _)),
    forall(( ty_copula(L, K, _, _, _, Ws), member(W, Ws), atom(W) ),
           ( '$ty_cword'(L, W, K) -> true ; assertz('$ty_cword'(L, W, K)) )),
    retractall('$ty_tlike'(L, _, _, _)), retractall('$ty_tlikes'(L)),
    forall(( member(Lv, [clause, copula]), ty_values(tense, Ts), member(T, Ts),
             ( ty_tense_like(L, Lv, T, As) -> true ; ty_tense_like(L, any, T, As) ) ),
           assertz('$ty_tlike'(L, Lv, T, As))),
    ( once('$ty_tlike'(L, _, _, _)) -> assertz('$ty_tlikes'(L)) ; true ),
    retractall('$ty_ptopic'(L)),
    ( once(ty_adposition_topic(L, _, _, _)) -> assertz('$ty_ptopic'(L)) ; true ),
    ty_ppw_make(L),
    retractall('$ty_jfirst'(L, _, _)),
    (   ty_adjunct_front(L, Kj)
    ->  forall(( ty_adverb(L, _, W2) ; ty_adposition(L, _, [W2|_]) ; ty_contraction(L, _, W2)
               ;   once(ty_noun_list(L, time, _)), ty_time_first(L, W2) ),
               ( '$ty_jfirst'(L, W2, _) -> true ; assertz('$ty_jfirst'(L, W2, Kj)) ))
    ;   true
    ),
    retractall('$ty_ofirst'(L, _)),
    (   ty_object_front(L, v2)
    ->  forall(( ty_front_word(L, W3, acc), \+ ty_front_word(L, W3, nom) ),
               ( '$ty_ofirst'(L, W3) -> true ; assertz('$ty_ofirst'(L, W3)) ))
    ;   true
    ),
    retractall('$ty_bare'(L, _)),
    forall(( ty_bare_topic(L, T), ty_topic(M, T), once(ty_noun(L, M, _, _, _, _)) ),
           ( '$ty_bare'(L, M) -> true ; assertz('$ty_bare'(L, M)) )),
    retractall('$ty_cmax'(L, _)),
    retractall('$ty_cmid'(_, _, L)),
    retractall('$ty_cbe'(_, L)),
    forall(ty_copula(L, _, imperative, _, _, [CW|_]), ( '$ty_cbe'(CW, L) -> true ; assertz('$ty_cbe'(CW, L)) )),
    retractall('$ty_pw2'(_, L)), retractall('$ty_redupw'(L, _, _)),
    forall(( ty_adjective_list(L, phrase_adverb, PB), is_list(PB), member(PM, PB),
             atomic_list_concat([PX, PY], '_', PM), once(ty_adverb(L, _, PX)), once(ty_adverb(L, _, PY)) ),
           assertz('$ty_pw2'(PM, L))),
    ( ty_and(L, [RA]) -> assertz('$ty_redupw'(L, RA, and)) ; true ),
    retractall('$ty_gradew'(L, _, _, _)), retractall('$ty_gradey'(L, _)),
    forall(( ty_adjective_list(L, grade_adverb, GB), is_list(GB), member(GM, GB),
             atomic_list_concat([GX, GY], '_', GM) ),
           ( assertz('$ty_gradew'(L, GY, GX, GM)),
             ( '$ty_gradey'(L, GY) -> true ; assertz('$ty_gradey'(L, GY)) ) )),
    forall(( '$ty_pw2'(PM2, L), atomic_list_concat([_, PY2], '_', PM2), \+ '$ty_redupw'(L, PY2, _) ),
           assertz('$ty_redupw'(L, PY2, pw2))),
    retractall('$ty_intj'(L, _, _, _)),
    forall(( ty_interjection(L, IM, IW), atom(IW), sub_atom(IW, 0, 1, _, IC0), sub_atom(IW, 1, _, 0, IR0),
             upcase_atom(IC0, IC1), member(IC, [IC1, IC0]) ),
           ( atomic_list_concat([IC, IR0, ', '], IP), assertz('$ty_intj'(L, IC, IP, IM)) )),
    forall(( ty_adverb_inside(L), ty_copula_form(L, _, _, _, pos, [A1, B1]), atom(A1), atom(B1) ),
           ( '$ty_cmid'(A1, B1, L) -> true ; assertz('$ty_cmid'(A1, B1, L)) )),
    (   aggregate_all(max(Len), ( ty_copula_form(L, _, _, _, _, Ws0), length(Ws0, Len) ), Max)
    ->  assertz('$ty_cmax'(L, Max))
    ;   assertz('$ty_cmax'(L, 0))
    ),
    forall(ty_article_case(L, Def, _, _, C, W),
           ( '$ty_art_words'(L, Def, C, W) -> true ; assertz('$ty_art_words'(L, Def, C, W)) )),
    forall(ty_negative_article(L, _, _, C, W),
           ( '$ty_art_words'(L, kein, C, W) -> true ; assertz('$ty_art_words'(L, kein, C, W)) )),
    findall(C, ( ty_case(L, _, C) ; ty_case_after(L, _, C) ), Cs0),
    sort(Cs0, Cs),
    forall(( ty_adjective_ending(L, D, AC, G, N, E),
             ( AC == any -> member(C, Cs) ; C = AC ) ),
           ( '$ty_ending'(L, D, C, G, N, E) -> true ; assertz('$ty_ending'(L, D, C, G, N, E)) )),
    retractall('$ty_art_defs'(L, _, _)),
    (   ( '$ty_cased'(L) ; '$ty_kein_lang'(L) )
    ->  forall(setof(AW0, AD^AG^AN^( ty_article(L, AD, AG, AN, AW0) ; ty_negative_article(L, AG, AN, AD, AW0) ), AW0s),
               forall(member(AW0, AW0s), ( ty_art_defs_make(L, AW0, ADs), assertz('$ty_art_defs'(L, AW0, ADs)) )))
    ;   true
    ).

%% The tables of the template's word lists (ty_feats_make/1's, a clause of
%% its own since 1.164.0, as one clause over a page is no row a store keeps).
ty_feats_lists(L) :-
    retractall('$ty_defadj'(L, _)), retractall('$ty_avlast'(L, _)), retractall('$ty_whadj'(_, L, _)),
    retractall('$ty_qnoun'(_, L)),
    ( ty_noun_list(L, quantity, QBs), is_list(QBs) -> forall(member(QB, QBs), assertz('$ty_qnoun'(QB, L))) ; true ),
    forall(retract((ty_noun_form(L, _, _, _, pl, _) :- '$ty_pl2_noun'(L, _, _, _))), true),
    forall(( ty_noun_list(L, second_plural, P2s), is_list(P2s), member(P2N-P2W, P2s) ),
           assertz((ty_noun_form(L, P2N, P2G2, P2A2, pl, P2W) :- '$ty_pl2_noun'(L, P2N, P2G2, P2A2)))),
    retractall('$ty_avpw'(_, L)), retractall('$ty_avlw'(_, L)),
    (   ty_adjective_list(L, predicate, PlBs), is_list(PlBs)
    ->  forall(member(PlW, PlBs), ( assertz('$ty_avpw'(PlW, L)), assertz('$ty_avlw'(PlW, L)) )),
        ( ty_adjective_list(L, after_place, ApBs), is_list(ApBs) -> forall(member(ApW, ApBs), assertz('$ty_avlw'(ApW, L))) ; true )
    ;   true
    ),
    forall(( ty_wh_adjunct(WhK), ty_wh_word(L, WhK, [WhW|_]), atom(WhW), \+ '$ty_whadj'(WhW, L, WhK) ), assertz('$ty_whadj'(WhW, L, WhK))),
    ( ty_adjective_list(L, definite, DaBs), DaBs = [_|_] -> assertz('$ty_defadj'(L, DaBs)) ; true ),
    (   ty_adjective_list(L, after_grade, AgBs), AgBs = [_|_],
        findall(AgW, ( member(AgB, AgBs), ty_adverb(L, AgB, AgW) ), AgWs), AgWs = [_|_]
    ->  assertz('$ty_avlast'(L, AgWs))
    ;   true
    ),
    (   ( ty_adjective_list(L, clause, [_|_]) ; ty_adjective_list(L, result, [_|_]) ; ty_noun_list(L, clause, [_|_]) ),
        once(ty_clause_mark(L, [CmW|_])), atom(CmW)
    ->  assertz('$ty_adjcl'(L)), assertz('$ty_clm1'(L, CmW))
    ;   true
    ).

%% A command's article words ('$ty_cmdart'/2, since 1.167.0): the
%% template's def and indef articles where it has commands, which
%% ty_mood_read/6 asks of a sentence's second word. A clause of its own,
%% as ty_feats_make/1 is one clause a page holds.
ty_feats_cmdart(L) :-
    %% '$ty_kind_of'/1 here (since 1.173.0): in ty_feats_make/1 the
    %% clause passed a page.
    retractall('$ty_kind_of'(L)),
    ( ty_noun_modifier(L, after([_|_])) -> true ; assertz('$ty_kind_of'(L)) ),
    retractall('$ty_cmdart'(_, L)),
    retractall('$ty_cmdneg'(_, L)),
    forall(( '$ty_commands'(L), ty_tense_form(L, imperative, _, neg, [CnW|_]), atom(CnW), \+ '$ty_cmdneg'(CnW, L) ),
           assertz('$ty_cmdneg'(CnW, L))),
    (   '$ty_commands'(L)
    ->  forall(( member(CaK, [def, indef]), ty_article(L, CaK, _, _, CaW), atom(CaW), \+ '$ty_cmdart'(CaW, L) ),
               assertz('$ty_cmdart'(CaW, L)))
    ;   true
    ).

:- dynamic('$ty_cased'/1).
:- dynamic(ty_linked_word/7).

%% A link of a kind no ty_linked/5 row names is none (since 1.175.0, the
%% comment before ty_linked_word/7): a clause of its own a kind.
ty_feats_links(L) :-
    forall(retract((ty_linked_word(L, _, _, yes, W, W, G) :- !, call(G))), true),
    forall(( member(C1, [a, n]), member(C2, [a, r, g, h]), \+ ty_linked(L, C1, C2, _, _) ),
           asserta((ty_linked_word(L, C1, C2, yes, W2, W2, G2) :- !, call(G2)))),
    forall(retract((ty_neg_clause(L, _, _, _) :- !, _)), true),
    forall(retract((ty_kein_ok(L) :- !, _)), true), forall(retract((ty_kein_ok(L) :- !)), true),
    (   once(ty_negative_article(L, _, _, _, _))
    ->  asserta((ty_neg_clause(L, C, O0, O) :- !, ty_neg_clause_k(L, C, O0, O))),
        asserta((ty_kein_ok(L) :- !, ty_kein_ok_k(L)))
    ;   asserta((ty_neg_clause(L, clause(_, _, P, _, _, _), O0, O) :- !, ty_negation_order(L, P, O0, O))),
        asserta((ty_kein_ok(L) :- !))
    ).
:- dynamic(ty_neg_clause/4).
:- dynamic(ty_kein_ok/1).
:- dynamic('$ty_declines'/1).
:- dynamic('$ty_kein_lang'/1).
%% An article looked up by its case or as a negative one (since 1.166.0):
%% a fact of a language with cases, a rule of one with a negative article,
%% true while one is read (ty_kein_np/0), and none of the others; one call
%% where the article's reading asked the two tables (Spanish's bench paid
%% 2 inferences an article, and with a fact of the kind and a test of it,
%% German's 1 more).
:- dynamic('$ty_artk'/1).
:- dynamic('$ty_sub_used'/1).
:- dynamic('$ty_commands'/1).
:- dynamic('$ty_noun_pp'/1).
:- dynamic('$ty_conjw'/3).
:- dynamic('$ty_adjcl'/1).
:- dynamic('$ty_defadj'/2).
:- dynamic('$ty_avlast'/2).
%% An article's word after which a verb's first word reads a command first
%% (since 1.167.0, ty_mood_read/6's; ty_feats_cmdart/1 makes it).
:- dynamic('$ty_cmdart'/2).
:- dynamic('$ty_cmdneg'/2).
%% The template's nouns of a quantity (since 1.168.0, ty_subject_number/2).
:- dynamic('$ty_qnoun'/2).
%% The words of the predicate list and the words written after them
%% (since 1.167.0, ty_av_item/10).
:- dynamic('$ty_avpw'/2).
:- dynamic('$ty_avlw'/2).
:- dynamic('$ty_whadj'/3).
:- dynamic('$ty_clm1'/2).
:- dynamic('$ty_unsaid'/1).
:- dynamic('$ty_nmod'/2).
%% A language whose bare noun after a possessor's word may be a person's
%% or an animal's (since 1.173.0, ty_mass_ok/3): one that writes no noun
%% before a noun after it with a word.
:- dynamic('$ty_kind_of'/1).
:- dynamic('$ty_apc'/2).
:- dynamic('$ty_avp'/2).
:- dynamic('$ty_apn'/2).
:- dynamic('$ty_aend'/2).
:- dynamic('$ty_avw'/2).
:- dynamic('$ty_avn'/2).
:- dynamic('$ty_lexw'/2).
:- dynamic('$ty_lexw_read'/1).
:- dynamic('$ty_art_words'/4).
:- dynamic('$ty_adpw'/3), dynamic('$ty_adpf'/2), dynamic('$ty_adp_made'/1).
:- dynamic('$ty_art_mrd'/5).
:- dynamic('$ty_art_multi'/4), dynamic('$ty_artm_def'/5), dynamic('$ty_artm_made'/1), dynamic('$ty_poss_drop'/3).
:- dynamic('$ty_art_defs'/3).
:- dynamic('$ty_qp_first'/5).
:- dynamic('$ty_marked'/3).
:- dynamic('$ty_munmarked'/2).
:- dynamic('$ty_pabs'/3).
:- dynamic('$ty_qp_link'/4).
:- dynamic('$ty_ending'/6).
:- dynamic('$ty_cagree'/6).
:- dynamic('$ty_cmax'/2).
:- dynamic('$ty_cbe'/2).
:- dynamic('$ty_cmid'/3).
:- dynamic('$ty_nobare'/2).
:- dynamic('$ty_nonn'/2).
:- dynamic('$ty_pw2'/2).
:- dynamic('$ty_redupw'/3).
:- dynamic('$ty_gradew'/4).
:- dynamic('$ty_ladpf'/2).
:- dynamic('$ty_nadpf'/2).
:- dynamic('$ty_gradey'/2).
:- dynamic('$ty_lexr'/3).
:- dynamic('$ty_lexr_read'/1).
:- dynamic('$ty_intj'/4).
:- dynamic('$ty_crow'/6).
:- dynamic('$ty_cword'/3).
:- dynamic('$ty_bare'/2).
:- dynamic('$ty_jfirst'/3).
:- dynamic('$ty_pw_jf'/2).
:- dynamic('$ty_pw_avw'/2).
:- dynamic('$ty_ofirst'/2).
:- dynamic('$ty_ppw'/3).
:- dynamic('$ty_ptopic'/1).
:- dynamic('$ty_tlike'/4).
:- dynamic('$ty_tlikes'/1).

ty_role_case(L, Role) :-
    (   ty_case(L, Role, C)
    ->  b_setval('$ty_case', C),
        ty_kein_mark(Role)
    ;   '$ty_kein_lang'(L)
    ->  ty_kein_mark(Role)
    ;   true
    ).

ty_kein_mark(Role) :-
    (   nb_current('$ty_kein', K), K \== none, K == Role
    ->  b_setval('$ty_kein_np', yes)
    ;   b_setval('$ty_kein_np', no)
    ).

ty_case_after_words(L, Ws) :-
    (   ty_case_after(L, Ws, C)
    ->  b_setval('$ty_case', C), b_setval('$ty_kein_np', no)
    ;   true
    ).

ty_case_now(L, C) :-
    (   '$ty_cased'(L), nb_current('$ty_case', C0) -> C = C0 ; C = any ).

ty_case_fits(AC, C) :- ( AC == any -> true ; C == any -> true ; AC == C ).

%% The article W fits the definiteness, the noun's gender and number, and
%% the phrase's case where the language has cases. Since 1.168.0 a clause
%% of each language's own, made at load (ty_artfits_make/1) of the
%% language's kind: with cases, with a negative article, or neither; asked
%% of '$ty_cased'/1 and '$ty_kein_lang'/1 at every article, the kind cost
%% English's bench 2 inferences an article.
:- dynamic(ty_article_fits/5).

ty_artfits_make(L) :-
    retractall(ty_article_fits(L, _, _, _, _)),
    (   '$ty_cased'(L)
    ->  assertz((ty_article_fits(L, Def, G, N, W) :-
                    ( nb_current('$ty_case', C0) -> C = C0 ; C = any ),
                    (   ty_kein_np
                    ->  Def == indef,
                        ty_negative_article(L, AG, AN, AC, W),
                        ty_fits(AG, G), ty_fits(AN, N), ty_case_fits(AC, C),
                        b_setval('$ty_kein_used', yes)
                    ;   ty_article_case(L, Def, AG, AN, AC, W),
                        ty_fits(AG, G), ty_fits(AN, N), ty_case_fits(AC, C)
                    )))
    ;   '$ty_kein_lang'(L)
    ->  assertz((ty_article_fits(L, Def, G, N, W) :-
                    (   ty_kein_np, ( ty_negative_article_keeps(L) -> Def == indef ; true )
                    ->  Def == indef,
                        ty_negative_article(L, AG, AN, _, W),
                        ty_fits(AG, G), ty_fits(AN, N),
                        b_setval('$ty_kein_used', yes)
                    ;   ty_article(L, Def, AG, AN, W), ty_fits(AG, G), ty_fits(AN, N)
                    )))
    ;   assertz((ty_article_fits(L, Def, G, N, W) :- ty_article(L, Def, AG, AN, W), ty_fits(AG, G), ty_fits(AN, N)))
    ).

%% A noun's word in the phrase's case: its case form where it has one,
%% else its form of the number.
ty_noun_here(L, M, G, A, N, W) :-
    (   '$ty_cased'(L)
    ->  ty_case_now(L, C),
        (   C == any
        ->  (   ty_noun_form(L, M, G, A, N, W)
            ;   ty_noun_case(L, M, _, N, W), ty_noun(L, M, G, A, _, _)
            )
        ;   ty_noun_case(L, M, C, N, W), ty_noun(L, M, G, A, _, _)
        ;   ty_noun_form(L, M, G, A, N, W), \+ ty_noun_case(L, M, C, N, _)
        )
    ;   ty_noun_form(L, M, G, A, N, W)
    ).

%% A noun phrase: its parts in an order the template keeps, then the check
%% that the article and the adjectives agree with the noun.
%% Its features: definiteness, number, animacy (which the marks ask) and
%% gender (which a predicate adjective agrees with).
ty_np(L, NP, Features) --> ty_np(L, NP, Features, none).

%% A noun phrase of `which' is definite to its marks (Spanish `a qué
%% perro', Persian `کدام سگ را'). Writing in a language with cases, the noun's
%% gender is known before its article and adjectives are chosen.
ty_np(L, NP0, [FDef, N, Anim, G], Next) -->
    { NP0 = np(M, N, Def0, AsK),
      ( var(AsK) -> Kc = r(K, AsK, As) ; ty_count_split(AsK, K, As), Kc = w(K) ),
      (   nonvar(Def0), ty_definite_like(L, Def0, Def1) -> Def = Def1
      ;   Def = Def0
      ),
      NP = np(M, N, Def, As),
      ty_order_at(L, np, Order0),
      ty_np_split(L, Order0, Order1, As, Bs, As2),
      (   ( var(As2) -> nb_current('$ty_apnp', on) ; ty_ends_ap(As2) ),
          '$ty_apn'(L, ApN)
      ->  (   ApN == after -> ty_np_ap_split(Order1, Order, As2, As3, Ps), ApA = no
          ;   Order = Order1, As3 = As2, Ps = [], ApA = yes
          )
      ;   Order = Order1, As3 = As2, Ps = [], ApA = no
      ),
      (   nonvar(M), '$ty_cased'(L), once(ty_noun(L, M, G0, _, _, _))
      ->  Noun = noun(G0, _)
      ;   true
      ) },
    ty_np_parts(Order, L, np(M, N, Def, As3), got(Det, Noun, ARows, b(Bs, BRows, Kc), p(Ps, PRows, ApA)), Next),
    { Noun = noun(G, _),
      (   var(PRows) -> Adjs1 = ARows
      ;   ( var(As2) -> append(As3, Ps, As2) ; true ), append(ARows, PRows, Adjs1)
      ),
      ( var(As) -> append(Bs, As2, As) ; true ),
      ( var(BRows) -> Adjs = Adjs1 ; append(BRows, Adjs1, Adjs) ),
      (   K = [_|_]
      ->  ty_every_count(L, NP, Det, NPa),
          ty_np_ok(L, NPa, Det, Noun, Adjs, Anim, Next),
          ty_count_def(Def)
      ;   ty_np_ok(L, NP, Det, Noun, Adjs, Anim, Next)
      ),
      ty_def_feature(Def, FDef) }.

%% ty_adjective_before(L, Meaning): the adjective stands before the noun
%% (French `le petit chien noir'): where the order has the adjectives after
%% the noun, a part b before it holds those of the IR's first adjectives
%% that are so, the longest run written first; reading, either place takes
%% one (`le chien petit' is read), and the IR's list is b's and then a's.
ty_np_split(L, Order0, Order, As, Bs, As2) :-
    (   once(ty_adjective_before(L, _)),
        append(X, [n|Y], Order0), memberchk(a, Y)
    ->  append(X, [b, n|Y], Order),
        ( var(As) -> true ; ty_before_run(L, As, Bs, As2) )
    ;   Order = Order0, Bs = [], As2 = As
    ).

ty_before_run(L, [A|As], [A|Bs], Rest) :- ty_adjective_before(L, A), ty_before_run(L, As, Bs, Rest).
ty_before_run(_, As, [], As).

%% ty_adjective_phrase_noun(L, after) (since 1.91.0): a part p after the
%% noun holds the IR's last adjectives that have an adposition phrase
%% (English `a calyx adnate to the ovary'), the others in a; with, the
%% part a holds them all, the phrase last (ty_np_adjs//5). The part is
%% there only where the IR's adjectives end with such an item, or, read,
%% in the pass that reads one ('$ty_apnp', ty_nn_passes/3): a part in
%% every noun phrase cost the round trips 2 % to 8 % more inferences.
ty_ends_ap([X]) :- !, nonvar(X), X = ap(_, _).
ty_ends_ap([_|T]) :- nonvar(T), ty_ends_ap(T).

ty_np_ap_split(Order0, Order, As2, As3, Ps) :-
    append(Order0, [p], Order),
    (   var(As2) -> true
    ;   As2 = [] -> As3 = [], Ps = []
    ;   ty_ap_tail(As2, As3, Ps)
    ).

%% A list's last items that are ap(A, PP), and the items before them.
ty_ap_tail(As, Plain, Aps) :-
    reverse(As, Rs),
    ty_ap_run(Rs, RAps, RPlain),
    reverse(RAps, Aps), reverse(RPlain, Plain).

ty_ap_run([X|Xs], [X|Aps], Plain) :- nonvar(X), X = ap(_, _), !, ty_ap_run(Xs, Aps, Plain).
ty_ap_run(Xs, [], Xs).

ty_np_parts([], _, _, _, _) --> [].
ty_np_parts([P|Ps], L, NP, Got, Next) -->
    ty_np_part(P, Ps, L, NP, Got, Next),
    ty_np_parts(Ps, L, NP, Got, Next).

%% Each part knows the parts after it: a noun right before the adjectives
%% takes its linked form (the Persian ezafe), and so does each adjective
%% before another; the phrase's last word takes the form a relative
%% clause after it asks for (Next r).
%% Before a relative clause a head of a definiteness ty_relative_bare/2
%% names takes no article (Persian `حیوانی که', not `یک حیوانی که'): written
%% so, and read with the article too.
%% A noun phrase whose Next is bare(Next1) takes no article (English
%% `the boy's dog': the possessor stands for it).
ty_np_part(d, _, L, np(M, N, Def, _), got(Det, Noun, _, b(_, _, w([])), _), Next) -->
    (   { ty_no_article(Next, L, Def) ; Def == def, nonvar(M), '$ty_bare'(L, M) }
    ->  { Det = none }
    ;   ty_det(L, Def, Noun-N, Det)
    ).
ty_np_part(d, _, L, np(M, N, Def, _), got(Det, Noun, _, b(_, _, w([C])), _), Next) -->
    (   { ty_no_article(Next, L, Def) ; Def == def, nonvar(M), '$ty_bare'(L, M) }
    ->  { Det = none }
    ;   ty_det(L, Def, Noun-N, Det)
    ),
    { ty_count_def(Def), once('$ty_count_word'(L, W, C, N)) }, [W].
ty_np_part(d, _, L, np(M, N, Def, _), got(Det, Noun, _, b(_, _, w([O, C])), _), Next) -->
    (   { ty_no_article(Next, L, Def) ; Def == def, nonvar(M), '$ty_bare'(L, M) }
    ->  { Det = none }
    ;   ty_det(L, Def, Noun-N, Det)
    ),
    { ty_count_def(Def), once('$ty_ordcount'(OW, L, O)), once('$ty_count_word'(L, W, C, N)) }, [OW, W].
ty_np_part(d, _, L, np(M, N, Def, _), got(Det, Noun, _, b(_, _, r(K, AsK, As)), _), Next) -->
    (   { ty_no_article(Next, L, Def) ; Def == def, nonvar(M), '$ty_bare'(L, M) }
    ->  { Det = none }
    ;   ty_det(L, Def, Noun-N, Det)
    ),
    (   [W1], { '$ty_cnt'(W1, L, X) },
        (   { X = c(C, N), ( var(Def) -> true ; ty_count_def(Def) ), K = [C], AsK = [C|As] }
        ;   { X = o(O) }, [W], { '$ty_count_word'(L, W, C, N), ( var(Def) -> true ; ty_count_def(Def) ) },
            { K = [O, C], AsK = [O, C|As] }
        )
    ;   { K = [], AsK = As }
    ).

%% Since 1.198.0 an adjective of the template's ty_adjective_list(L,
%% ordinal_count, Bases) may stand between the article and the number
%% ('$ty_ordcount'/3), both the list's first items: `the last few days'
%% np(day, pl, def, [last, few]), `the first two chapters'. Reading, a
%% number's word and such an adjective's are one table by the word
%% ('$ty_cnt'/3, made at load): the part is read some 40 000 times in a
%% long line, and a second branch that asked the adjective's table cost
%% `Every day he had a new alibi for not getting a job.' 41 000
%% inferences, past the measure's 4 million.

%% A NUMBER AFTER A DEFINITE DETERMINER (since 1.127.0): `the two lovers',
%% `these three books', `his two sons' (English's: the other five
%% templates have no article row of a number), the number the
%% first item of the IR's list of adjectives (np(lover, pl, def, [two])),
%% read and written right after the article ('$ty_count_word'/4: the
%% language's ty_article/5 rows of a number, `many' and `few'; not `one',
%% whose words agree), its number the noun's and its determiner def, this
%% or that (ty_count_def/1, asked once the phrase is read). ty_np//4 tells
%% writing from reading once, and part d's three clauses are told apart by
%% their heads: writing with no number w([]), with one w([C]), reading
%% r(K, AsK, As), which binds the IR's list (AsK) where the number is read
%% or not. A call more for each noun phrase costs the round trips 0.2 %.
ty_count_def(Def) :- nonvar(Def), memberchk(Def, [def, this, that, every]).

%% `every' before a number and a plural noun (since 1.198.0: `every four
%% years' np(year, pl, every, [four])): its article's row is singular, and
%% the article is asked of the singular where a number was read; a test of
%% `every' at each noun phrase cost the long lines 7 600 inferences.
ty_every_count(L, np(M, N, Def, As), Det, NPa) :-
    (   N == pl, nonvar(Det), Det = art(W), atom(W), ty_article(L, every, _, sg, W)
    ->  NPa = np(M, sg, Def, As)
    ;   NPa = np(M, N, Def, As)
    ).

%% Writing, the IR's list of adjectives as its number and the rest.
ty_count_split([], [], []).
ty_count_split([C|As1], K, As) :-
    (   atom(C), ty_count_det(C) -> K = [C], As = As1
    ;   atom(C), As1 = [C2|As2], atom(C2), ty_count_det(C2), '$ty_ordcount'(_, _, C) -> K = [C, C2], As = As2
    ;   K = [], As = [C|As1]
    ).

ty_count_det(C) :-
    memberchk(C, [two, three, four, five, six, seven, eight, nine, ten, eleven, twelve,
                  twenty, thirty, forty, fifty, hundred, thousand, many, few]).

%% Indexed by Next, so a phrase with nothing after it (none) asks nothing.
ty_no_article(bare(_), _, _).
ty_no_article(r, L, Def) :- nonvar(Def), ty_relative_bare(L, Def).
ty_np_part(n, Ps, L, np(M, N, _, As), got(_, noun(G, A), _, _, PG), Next) -->
    [W],
    { ty_linked_here(Ps, As, PG, Next, C2, Linked),
      ty_linked_word(L, n, C2, Linked, W0, W, ty_noun_lookup(L, M, G, A, N, W0)),
      \+ ( N == pl, ty_number_noun(M), \+ memberchk(M, [twenty, thirty, forty, fifty, sixty, seventy, eighty, ninety]) ) },
    ty_number_noun_ok(L, M, As),
    ty_meant(L, noun(M), [W]).

%% A number's word is a noun alone (since 1.205.0: `two as its base', `at
%% three in the morning', `Four and four make eight.'): reading, no noun's,
%% adjective's or adverb's word after it, where it is the article (`two
%% actors of the contemporary stage', `three quarters of the Earth', `two
%% bitterly opposed schools'). Since 1.206.0 the plural only of the
%% decades (`In his middle thirties.'): `on all fours' is a phrase adverb;
%% and none before `or' or `to' and a number's word (`in the region
%% of two or three months' is no region of two).
%% Since 1.210.0 a number's word is a noun before `minus', `plus' and `equals'
%% (`Four minus three equals one.'), the two adpositions of their own:
%% np_pp(np(four, sg, mass, []), pp(minus, np(three, sg, mass, []))).
%% Since 1.226.0 before a number adposition's first word under its rows
%% too (`times', `divided by': ty_late_adp/2), and with no adjective `plus',
%% `minus' or a number's word (`What is nineteen plus nineteen?' was
%% np(nineteen, sg, mass, [nineteen, plus])).
%% `no' as a noun (since 1.205.0) only before a copula's word (`His no was
%% loud and clear.').
ty_number_noun_ok(_, no, _, S, S) :- !,
    (   var(S) -> true ; S = [W|_], memberchk(W, [was, is, were, are]) ).
ty_number_noun_ok(L, M, As, S, S) :-
    (   atom(M), ty_number_noun(M),
        (   nonvar(S), S = [W|S1], atom(W),
            \+ memberchk(W, [minus, plus, equals]), \+ '$ty_nadpf'(W, L),
            (   ty_word_class(L, noun, W) -> true
            ;   ty_word_class(L, adjective, W) -> true
            ;   ty_word_class(L, adverb, W) -> true
            ;   memberchk(W, [or, to]), S1 = [W2|_], atom(W2), ( ty_number_noun(W2) -> true ; W2 == one )
            )
        ;   nonvar(As), member(A, As), atom(A), ( memberchk(A, [plus, minus]) -> true ; ty_number_noun(A) )
        )
    ->  fail
    ;   true
    ).

%% Reading, no number's word is a noun before a noun (`Tee two pipes.' is no
%% pipes of tee and two).
ty_number_noun(two).
ty_number_noun(three).
ty_number_noun(four).
ty_number_noun(five).
ty_number_noun(six).
ty_number_noun(seven).
ty_number_noun(eight).
ty_number_noun(nine).
ty_number_noun(ten).
ty_number_noun(eleven).
ty_number_noun(twelve).
ty_number_noun(twenty).
ty_number_noun(thirty).
ty_number_noun(forty).
ty_number_noun(fifty).
%% Since 1.226.0 zero, the teens, the decades past fifty and a decade and a
%% unit joined by a hyphen (`thirty-five').
ty_number_noun(zero).
ty_number_noun(thirteen). ty_number_noun(fourteen). ty_number_noun(fifteen).
ty_number_noun(sixteen). ty_number_noun(seventeen). ty_number_noun(eighteen).
ty_number_noun(nineteen). ty_number_noun(sixty). ty_number_noun(seventy).
ty_number_noun(eighty). ty_number_noun(ninety).
ty_number_noun('twenty-one'). ty_number_noun('twenty-two'). ty_number_noun('twenty-three').
ty_number_noun('twenty-four'). ty_number_noun('twenty-five'). ty_number_noun('twenty-six').
ty_number_noun('twenty-seven'). ty_number_noun('twenty-eight'). ty_number_noun('twenty-nine').
ty_number_noun('thirty-one'). ty_number_noun('thirty-two'). ty_number_noun('thirty-three').
ty_number_noun('thirty-four'). ty_number_noun('thirty-five'). ty_number_noun('thirty-six').
ty_number_noun('thirty-seven'). ty_number_noun('thirty-eight'). ty_number_noun('thirty-nine').
ty_number_noun('forty-one'). ty_number_noun('forty-two'). ty_number_noun('forty-three').
ty_number_noun('forty-four'). ty_number_noun('forty-five'). ty_number_noun('forty-six').
ty_number_noun('forty-seven'). ty_number_noun('forty-eight'). ty_number_noun('forty-nine').
ty_number_noun('fifty-one'). ty_number_noun('fifty-two'). ty_number_noun('fifty-three').
ty_number_noun('fifty-four'). ty_number_noun('fifty-five'). ty_number_noun('fifty-six').
ty_number_noun('fifty-seven'). ty_number_noun('fifty-eight'). ty_number_noun('fifty-nine').
ty_number_noun('sixty-one'). ty_number_noun('sixty-two'). ty_number_noun('sixty-three').
ty_number_noun('sixty-four'). ty_number_noun('sixty-five'). ty_number_noun('sixty-six').
ty_number_noun('sixty-seven'). ty_number_noun('sixty-eight'). ty_number_noun('sixty-nine').
ty_number_noun('seventy-one'). ty_number_noun('seventy-two'). ty_number_noun('seventy-three').
ty_number_noun('seventy-four'). ty_number_noun('seventy-five'). ty_number_noun('seventy-six').
ty_number_noun('seventy-seven'). ty_number_noun('seventy-eight'). ty_number_noun('seventy-nine').
ty_number_noun('eighty-one'). ty_number_noun('eighty-two'). ty_number_noun('eighty-three').
ty_number_noun('eighty-four'). ty_number_noun('eighty-five'). ty_number_noun('eighty-six').
ty_number_noun('eighty-seven'). ty_number_noun('eighty-eight'). ty_number_noun('eighty-nine').
ty_number_noun('ninety-one'). ty_number_noun('ninety-two'). ty_number_noun('ninety-three').
ty_number_noun('ninety-four'). ty_number_noun('ninety-five'). ty_number_noun('ninety-six').
ty_number_noun('ninety-seven'). ty_number_noun('ninety-eight'). ty_number_noun('ninety-nine').
%% `one' (since 1.227.0) only under the number chance (ty_nadp_read/4).
ty_number_noun(one) :- nb_current('$ty_num_one', on).
%% Part a's adjectives with an adjective's adposition phrase last where
%% ty_np//4 found one may be there (p(_, _, yes), ty_np_adjs//5), told by
%% the clause's head, which costs a call nothing.
ty_np_part(a, Ps, L, np(_, N, _, As), got(Det, Noun, Rows, _, p(_, _, no)), Next) -->
    { ( Ps == [] -> End = Next ; End = none ),
      (   '$ty_declines'(L)
      ->  ty_declined(L, Det, Next, D0), D = decl(D0, Noun-N)
      ;   D = plain
      ) },
    ty_adjs(L, As, Rows, End, D).
ty_np_part(a, Ps, L, np(_, N, _, As), got(Det, Noun, Rows, _, p(_, _, yes)), Next) -->
    { ( Ps == [] -> End = Next ; End = none ),
      (   '$ty_declines'(L)
      ->  ty_declined(L, Det, Next, D0), D = decl(D0, Noun-N)
      ;   D = plain
      ) },
    ty_np_adjs(L, As, Rows, End, D).
ty_np_part(b, _, L, np(_, N, _, _), got(Det, Noun, _, b(Bs, Rows, _), _), Next) -->
    {   '$ty_declines'(L)
    ->  ty_declined(L, Det, Next, D0), D = decl(D0, Noun-N)
    ;   D = plain
    },
    ty_adjs(L, Bs, Rows, none, D),
    { forall(member(A, Bs), ty_adjective_before(L, A)) }.
%% The adjectives with an adposition phrase after the noun (part p, since
%% 1.91.0): none, or one, in a phrase whose last word is no possessor's or
%% clitic's (`the boy's dog': the possessor's `s' is the noun's).
ty_np_part(p, _, L, _, got(_, _, _, _, p(Aps, Rows, _)), Next) --> ty_np_aps(L, Aps, Rows, Next).

ty_np_aps(_, [], [], _) --> [].
%% Since 1.205.0 an adjective and its infinitive after the noun, of an
%% adjective ty_adjective_list(L, infinitive, Base) names, graded or not
%% (`A mind not gifted to discover truth but tenacious to hold it.' np(mind,
%% sg, indef, [ap(tenacious, inf(hold, pron(3, sg, n)))]), `a man eager to
%% help'), read before the adjective's adposition phrase of `to' that the
%% verb's noun would make (`eager to help' was pp(to, np(help, sg, mass,
%% []))).
ty_np_aps(L, [ap(A, inf(V, O, Js))], [R], Next) -->
    { '$ty_inf_made'(L), ty_next_link(Next, C), ( C == none ; C == r ) },
    ty_here(S0),
    { var(S0) -> true ; S0 = [W|_], atom(W), ( ty_word_class(L, adjective, W) -> true ; ty_word_class(L, adverb, W) -> true ; nb_current('$ty_deny', on), ty_adjective_of(L, denial, W) ) },
    ty_flag_allows('$ty_pinf'),
    ty_adjs(L, [A], [R], none, plain),
    { ty_adjective_inf(L, A) },
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, O, Js).
ty_np_aps(L, [ap(A, pp(P, NP))], [R], Next) -->
    { ty_next_link(Next, C), ( C == none ; C == r ) },
    ty_ap_item(L, A, P, NP, R, none, plain),
    { \+ ( ty_to_verb_noun(L, P, NP), ty_adjective_inf(L, A) ) }.

%% A noun phrase's adjectives in part a: where the template has
%% ty_adjective_phrase_noun(L, with) the last may be an adjective with an
%% adposition phrase (since 1.91.0: Spanish `un cáliz adnato al ovario',
%% German `ein am Fruchtknoten angewachsener Kelch', declined as the
%% phrase's adjectives are), the adjective before it linked as before
%% another (the Persian ezafe).
ty_np_adjs(L, As, Rows, End, D) --> { \+ ty_ap_last(As) }, ty_adjs(L, As, Rows, End, D).
ty_np_adjs(L, As, Rows, End, D) -->
    { ( is_list(As) -> append(As1, [ap(A, pp(P, NP))], As) ; true ) },
    ty_adjs(L, As1, Rows1, a, D),
    ty_ap_item(L, A, P, NP, R, End, D),
    { ( is_list(As) -> true ; append(As1, [ap(A, pp(P, NP))], As) ),
      append(Rows1, [R], Rows) }.

ty_ap_last(As) :- is_list(As), last(As, X), nonvar(X), X = ap(_, _).

%% Reading, the adjectives are not known yet when the noun is: each case is
%% a branch.
ty_linked_here([a|Ps], As, PG, Next, C2, Linked) :- !,
    (   As = [_|_], C2 = a, Linked = yes
    ;   As = [], ty_linked_end(Ps, Next, C2, Linked)
    ).
ty_linked_here([p], _, PG, Next, C2, Linked) :- !, ty_linked_after(PG, Next, C2, Linked).
ty_linked_here(Ps, _, _, Next, C2, Linked) :- ty_linked_end(Ps, Next, C2, Linked).

%% A part p after the noun (since 1.91.0) that holds nothing leaves the
%% noun the phrase's last word (`the boy's dog'); reading, an end that
%% links nothing is the same either way.
ty_linked_after(p(Aps, _, _), Next, C2, Linked) :-
    (   Aps == [] -> ty_end_link(Next, C2, Linked)
    ;   nonvar(Aps) -> C2 = a, Linked = no
    ;   ty_end_link(Next, C2, Linked), Linked == no -> true
    ;   Aps = [], ty_end_link(Next, C2, Linked)
    ;   Aps = [_|_], C2 = a, Linked = no
    ).

%% The phrase's last word takes the form of what follows it: r a relative
%% clause, g a possessor (the Persian ezafe), h the possessed (English
%% `'s'), clitic(N) a possessor's clitic (Persian `ش').
ty_linked_end([], Next, C2, Linked) :- !, ty_end_link(Next, C2, Linked).
ty_linked_end(_, _, a, no).

ty_end_link(none, a, no) :- !.
ty_end_link(bare(N), C2, Linked) :- !, ty_end_link(N, C2, Linked).
ty_end_link(C, C, yes).

ty_next_link(Next, C) :- ( nonvar(Next), Next = bare(C0) -> C = C0 ; C = Next ).
ty_next_bare(Next) :- nonvar(Next), Next = bare(_).

%% Reading the word is bound and the table is asked by it; writing, by the
%% meaning.
%% In a repair a noun may stand for its other number too, a fault: `Los
%% perro ven' is `Los perros ven', one fault, not `El perro ve', two.
ty_noun_lookup(L, M, G, A, N, W) :-
    (   '$ty_cased'(L)
    ->  ty_noun_here(L, M, G, A, N, W)
    ;   ty_noun_form(L, M, G, A, N, W)
    ;   nb_current('$ty_lenient', yes),
        ty_noun_here(L, M, G, A, N1, W),
        ty_other_number(N1, N),
        ty_fault(agreement(noun, W))
    ).

%% A word that is a noun's singular and another noun's plural is read as
%% the plural first ('$ty_both'/2, since 1.130.0): `All hands on deck.'
%% is the hands of `hand', where no verb says the number. Its plural
%% readings stand before these two clauses as facts (ty_vfirst_make/1),
%% which the index finds only for such a word: a check here cost every
%% noun's look-up two inferences, the benchmark 0.4 % (English) to 0.6 %
%% (French) more.
:- dynamic ty_noun_form/6.

%% The clauses of such a word W, before the two below (ty_vfirst_make/1):
%% its plural readings and its singular ones as facts, in that order, then
%% for each meaning and number of them a clause that cuts and fails, so
%% that the two clauses below give none of them again, written or read.
%% A plural whose singular is another word comes before a plural that is
%% its own singular (since 1.160.0: `He made two sales.' is the plural of
%% `sale', and `sales' a noun of its own only before a noun, `the sales
%% tax').
ty_both_forms(L, W) :-
    findall(ty_noun_form(L, M, G, A, pl, W), ( ty_noun(L, M, G, A, S, W), S \== W ), Ps1),
    findall(ty_noun_form(L, M, G, A, pl, W), ty_noun(L, M, G, A, W, W), Ps2),
    append(Ps1, Ps2, Ps),
    findall(ty_noun_form(L, M, G, A, sg, W), ty_noun(L, M, G, A, W, _), Ss),
    append(Ps, Ss, Fs),
    findall(N-M, member(ty_noun_form(_, M, _, _, N, _), Fs), NMs0), sort(NMs0, NMs),
    findall((ty_noun_form(L, M, _, _, N, W) :- !, fail), member(N-M, NMs), Zs),
    append(Fs, Zs, Cls), reverse(Cls, RCls),
    forall(member(C, RCls), asserta(C)).
ty_noun_form(L, M, G, A, sg, W) :- ty_noun(L, M, G, A, W, _).
ty_noun_form(L, M, G, A, pl, W) :- ty_noun(L, M, G, A, _, W).
%% A SECOND PLURAL (since 1.175.0), the template's ty_noun_list(L,
%% second_plural, [Noun-Word, ...]): a clause of its own a row, its head
%% the language, the noun and the word, made at load (ty_feats_lists/1),
%% read alone, the noun's own plural written (`Stateless persons.' is
%% np(person, pl, indef, [stateless]), written `Stateless people.'). One
%% clause for every row, tried at each plural's lookup, cost the English
%% bench 63 072 inferences.
'$ty_pl2_noun'(L, M, G, A) :- ty_noun(L, M, G, A, _, _).

%% The article: reading, the word's own; writing, the words of the
%% definiteness the IR asks, of the phrase's case where the language has
%% cases, each word once.
ty_det(L, Def, GN, art(W)) -->
    [W],
    {   '$ty_artk'(L) -> ty_det_word(L, Def, GN, W)
    ;   nonvar(W) -> once(ty_article(L, _, _, _, W))
    ;   ty_article(L, Def, _, _, W), \+ '$ty_art_multi'(L, _, W, _)
    }.
%% An article of several words (since 1.63.0: Spanish `todos los'), its
%% first word indexed at load ('$ty_art_multi'/4). Since 1.146.0 asked by
%% its word once the word is taken, reading, and writing by the
%% definiteness the IR asks: asked of every row, each phrase written with
%% no article (`red dogs') tried English's five (`a few', `too many'),
%% which cost its bench 2 % more inferences. Since 1.160.0, reading, the
%% row's other words are a difference list ('$ty_art_mrd'/5), so a row
%% whose second word is not the text's fails at its head: the four rows
%% of `a' (`a few', `a hundred', `a thousand', `a million') cost each
%% phrase of `a' a walk of each row's words, English's bench 8 280
%% inferences.
ty_det(L, Def, _, art(W), S0, S) :-
    '$ty_artm_made'(L), \+ '$ty_cased'(L),
    S0 = [W1|S1],
    (   nonvar(W1) -> '$ty_art_mrd'(L, W1, W, S1, S)
    ;   nonvar(Def) -> '$ty_artm_def'(L, Def, W, W1, Rest), ty_tokens(Rest, S1, S)
    ;   '$ty_art_multi'(L, W1, W, Rest), ty_tokens(Rest, S1, S)
    ).
ty_det(_, _, _, none) --> [].

%% The definiteness a noun phrase's marks and checks see: a determiner of
%% a quantifier of some, no or any is indefinite, every other one
%% definite (`which', `every', `this').
ty_def_feature(Def, F) :- ( memberchk(Def, [indef, some, no, any, mass]) -> F = indef ; F = def ).

ty_det_word(L, Def, GN, W) :-
    (   nonvar(W)
    ->  (   ty_kein_np
        ->  (   ty_negative_article_keeps(L)
            ->  once(( ty_negative_article(L, _, _, _, W) ; ty_article(L, _, _, _, W) ))
            ;   once(ty_negative_article(L, _, _, _, W))
            )
        ;   once(ty_article(L, _, _, _, W))
        )
    ;   ty_kein_np, ( ty_negative_article_keeps(L) -> Def == indef ; true )
    ->  Def == indef,
        ty_case_now(L, C),
        ty_case_words(L, kein, C, Ws),
        member(W, Ws),
        ty_det_fits(L, kein, GN, C, W)
    ;   nonvar(Def), '$ty_cased'(L)
    ->  ty_case_now(L, C),
        ty_case_words(L, Def, C, Ws),
        member(W, Ws),
        ty_det_fits(L, Def, GN, C, W)
    ;   ty_article(L, _, _, _, W)
    ).

%% A BARE SINGULAR NOUN (mass, since 1.64.0) is no person and no animal,
%% its word is no adjective (`small', `mortal') and no other noun's plural
%% (`times'): no table says which nouns are mass nouns, and with any noun
%% `Boy sees the dog.' read and `vexed and troubled times' was a singular.
%% AFTER A POSSESSOR'S WORD (since 1.93.0: `of', `de', `di'), where no
%% adjective stands alone, its word may be an adjective's too ('$ty_mass_adj',
%% set around the possessor alone): `The incarnation of evil.', `A man of
%% quality.', `A pocket of air.'.
%% WITH A MODIFIER BEFORE IT (since 1.112.0: an adjective or a noun) the
%% noun's word may be an adjective's too, as it stands where only the noun
%% does (`Humid air.', `Gin game.'), in a pass of its own after every other
%% ('$ty_massr' on, ty_nn_passes/3): in the plain pass `Cast anxious
%% glances behind her.' was anxious glancing. An adjective with an
%% adposition phrase stands after the noun and is no modifier before it
%% (`Country full of sand.'), and in that pass no such noun is a copula's
%% predicate (ty_mass_relaxed/2: `The device is small enough to wear on
%% your wrist.', `He was bent double with pain.': 6 of the 7 such of the
%% first cut wrong). The pass is asked only in a language whose adjective
%% stands before its noun (ty_massr_ahead/2). The writer writes with the
%% flag only for an IR that holds such a noun and only where no wording
%% reads back without it, and reads its words back under the same flag
%% (ty_write_massr/3, ty_reads_as/6).
%% A PERSON'S OR AN ANIMAL'S (since 1.113.0) only in a phrase alone
%% ('$ty_phrase' yes) and with a modifier before it (`Tragic hero.',
%% `Sacrificial lamb.', `Domestic servant.'): in a clause, or alone, it is
%% none. ONE WHOSE WORD IS THE COPULA'S GERUND'S (since 1.159.0: English
%% `being', '$ty_ger_be'/2) is none: `the prospect of being fired' is the
%% passive gerund, never the noun `being' and a participle; and since
%% 1.160.0 one of the template's ty_noun_list(L, not_bare, Words) row
%% (English `now': `Things are right now.' was a noun phrase `right now'),
%% the two in one table, '$ty_nobare'/2. AFTER A POSSESSOR'S WORD (since
%% 1.173.0) a person's or an animal's too, the kind it names: `A breed of
%% dog.', `He is a man of character.', `the perfectibility of man'; not
%% in a language that writes a noun before a noun after it with a word
%% (ty_noun_modifier(L, after(Words)): Spanish `una casa grande de
%% perro' is n(perro)), '$ty_kind_of'/1 asked in the flag's own branch:
%% a condition of the two cost the English bench 1 824 inferences.
%% AN ANIMAL'S WHOSE PLURAL IS ITS OWN WORD (since 1.203.0: `fish', `deer',
%% its meat) in the chance of a bare noun (ty_massa_read/7, '$ty_massa'):
%% `Fish is eaten.', `Fish usually goes with white wine.', which read none;
%% the plain passes keep the plural, `He caught fish.'. A NUMBER'S WORD
%% (since 1.226.0) whose word is an adjective's too (`thirteen', `zero',
%% `seventy-two'), as its noun rows say it (`What is ten times thirteen?').
ty_mass_ok(L, M, As) :-
    nonvar(M),
    once(ty_noun(L, M, _, A, Sg, Pl)),
    (   \+ memberchk(A, [person, animate]) -> true
    ;   A == animate, Pl == Sg, nb_current('$ty_massa', on) -> true
    ;   nb_current('$ty_phrase', yes), nonvar(As), As = [_|_] -> true
    ;   nb_current('$ty_mass_adj', yes)
    ->  ( '$ty_kind_of'(L) -> true ; nb_current('$ty_coshare', on) )
    ;   nb_current('$ty_coshare', on)
    ),
    (   nb_current('$ty_mass_adj', yes) -> true
    ;   nb_current('$ty_massr', on), member(X, As), \+ ( compound(X), X = ap(_, _) ) -> true
    ;   nb_current('$ty_massa', on) -> true
    ;   \+ ty_word_class(L, adjective, Sg) -> true
    ;   ty_number_noun(M)
    ),
    \+ ( ty_noun(L, M2, _, _, _, Sg), M2 \== M ),
    \+ '$ty_nobare'(L, Sg).

%% A bare noun only the pass of a modifier before it reads: its word an
%% adjective's too.
ty_mass_relaxed(L, M) :-
    once(ty_noun(L, M, _, _, Sg, _)),
    ty_word_class(L, adjective, Sg).

%% The definiteness values an article word has: its rows', and indef for a
%% negative article, made at load for a language with cases or a negative
%% article ('$ty_art_defs'/3, ty_feats_make/1).
ty_art_defs(L, W, Ds) :- ( '$ty_art_defs'(L, W, Ds0) -> Ds = Ds0 ; ty_art_defs_make(L, W, Ds) ).

ty_art_defs_make(L, W, Ds) :-
    ( setof(D, AG^AN^ty_article(L, D, AG, AN, W), Ds0) -> true ; Ds0 = [] ),
    ( ty_negative_article(L, _, _, _, W) -> ord_union(Ds0, [indef], Ds) ; Ds = Ds0 ).

%% Writing, an article word fits the noun the IR names.
ty_det_fits(L, Def, GN, C, W) :-
    (   nonvar(GN), GN = noun(G, _)-N, nonvar(G)
    ->  (   Def == kein
        ->  once(( ty_negative_article(L, AG, AN, AC, W), ty_fits(AG, G), ty_fits(AN, N), ty_case_fits(AC, C) ))
        ;   once(( ty_article_case(L, Def, AG, AN, AC, W), ty_fits(AG, G), ty_fits(AN, N), ty_case_fits(AC, C) ))
        )
    ;   true
    ).

%% The article words of a definiteness (or kein) and a case, each once, as
%% typology_load/1 keeps them (`$ty_art_words'/4); of every case where
%% the case is not known.
ty_case_words(L, Def, C, Ws) :-
    (   C == any
    ->  findall(W, '$ty_art_words'(L, Def, _, W), Ws0), list_to_set(Ws0, Ws)
    ;   findall(W, '$ty_art_words'(L, Def, C, W), Ws)
    ).

%% An adjective an infinitive may follow: one of ty_adjective_list(L,
%% infinitive, Base), or since 1.138.0 any adjective `too' grades, and
%% since 1.197.0 one of the list any adverb grades (`Clearly indisposed to
%% grant their request.' ap(adv(clearly, indisposed), inf(grant, ...)),
%% where the adverb was the infinitive's).
ty_adjective_inf(L, A) :-
    (   atom(A) -> ty_adjective_of(L, infinitive, A)
    ;   nonvar(A), A = adv(M, A1), atom(A1),
        (   M == too -> true
        ;   '$ty_avlast'(L, Ws), ty_adverb(L, M, W), memberchk(W, Ws) -> true
        ;   ty_adjective_of(L, infinitive, A1)
        )
    ).
%% Since 1.206.0 adjectives joined, each one an infinitive may follow
%% (`Either too unsophisticated or too honest to promise more than he could
%% deliver.' ap(either([adv(too, unsophisticated), adv(too, honest)]),
%% inf(promise, ...))).
ty_adjective_inf(L, C) :-
    compound(C), C =.. [K, Bs], memberchk(K, [and, or, but, either, nor]), is_list(Bs),
    forall(member(B, Bs), ty_adjective_inf(L, B)).

%% A copula's predicate's adjectives (ty_adjs//3 is the predicate's alone),
%% one of them (each item of a joined pair is read alone) with an
%% adposition phrase since 1.88.0 (ty_ap//5).
ty_adjs(L, As, Rows) --> ty_adjs(L, As, Rows, none, plain).
ty_adjs(L, [ap(A, pp(P, NP))], [R]) -->
    ty_ap(L, A, P, NP, R),
    { \+ ( ty_to_verb_noun(L, P, NP), ty_adjective_inf(L, A) ) }.
%% AN ADJECTIVE AND AN INFINITIVE (since 1.96.0), ap(A, inf(Verb, Object[,
%% Adjuncts])), of an adjective ty_adjective_list(L, infinitive, Base)
%% names: `Human beings are able to walk on two feet.', `Glad to help.';
%% `He is sure to win.' is no adjective with `to win' an adposition
%% phrase (ty_to_verb_noun/3). Since 1.138.0 any adjective `too' grades,
%% adv(too, A): `Too heartsick to fight back.', `She was too tired to be a
%% good host.'
ty_adjs(L, [ap(A, inf(V, O, Js))], [R]) -->
    { '$ty_inf_made'(L) },
    ty_flag_allows('$ty_pinf'),
    ty_adjs(L, [A], [R|_], none, plain),
    (   { ty_adjective_inf(L, A) } -> [] ; { ty_it_adj(A) }, ty_it_inf ),
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, O, Js).
%% AN ADJECTIVE AND AN INFINITIVE WHOSE OBJECT IS THE SUBJECT (since
%% 1.195.0), ap(A, inf(Verb, gap[, Adjuncts])), of an adjective
%% ty_adjective_list(L, tough, Base) names, graded or not, after a subject
%% that is no pronoun of no person: `Problems of this type are very
%% difficult to solve.', `A common remedy is uncommonly difficult to
%% find.' The infinitive is read as a relative clause's is, its object a
%% gap of no words. Not where the adjective, `to' and the verb are one
%% word of the phrase word's chance (`Was very hard to please.'
%% adj([adv(very, hard_to_please)]), WordNet's hard_to_please).
ty_adjs(L, [ap(A, inf(V, gap, Js))], [R]) -->
    { '$ty_inf_made'(L), ty_adjective_list(L, tough, Ts), is_list(Ts) },
    ty_flag_allows('$ty_pinf'),
    ty_adjs(L, [A], [R], none, plain),
    { ty_tough_base(A, B), memberchk(B, Ts),
      \+ ( nb_current('$ty_csubj', S), S == pron(3, sg, n) ) },
    ty_infinitive_ahead(L),
    ty_infinitive(L, V, gap(_, _, r(o, gap)), Js),
    { \+ ( Js == [], ty_tough_phrase(L, B, V) ) }.

%% An adjective of an infinitive after `it': an adjective, or (since
%% 1.195.0) one an adverb grades, adv(M, A), as `It is very difficult to
%% solve problems.' is written from level 2.
ty_it_adj(A) :- atom(A), !.
ty_it_adj(A) :- nonvar(A), A = adv(M, A1), atom(M), atom(A1).

ty_tough_base(A, B) :- atom(A), !, B = A.
ty_tough_base(A, B) :- nonvar(A), A = adv(_, A1), ty_tough_base(A1, B).
ty_tough_phrase(L, B, V) :-
    atom(V), atomic_list_concat([B, to, V], '_', M),
    catch(typology_phrase_word(L, adjective, M), _, fail).
%% AN ADJECTIVE AND A CLAUSE AFTER IT (since 1.160.0): ap(A, that(Clause))
%% or ap(A, q(Clause)), the copula's subject pron(3, sg, n), read in the
%% chance of an infinitive after it (ty_itinf_chance/2): `It is clear that
%% he came.', `It is not known who created this piece.' The clause as a
%% verb's object is read (the mark's words, or the question's: no
%% subordinator's mark), and it ends where the words end or a comma
%% stands.
ty_adjs(L, [ap(A, X)], [R]) -->
    { nb_current('$ty_itinf', on) }, ty_it_clause(X),
    ty_adjs(L, [A], [R], none, plain),
    { ty_it_adj(A) }, ty_it_inf,
    (   { X = that(C), once(ty_clause_mark(L, Ws)) }, ty_tokens(Ws),
        ty_subord_statement(L, C)
    ;   { X = q(C), ( var(C) -> Rd = read ; Rd = write ) },
        ty_q_body(L, none, C, Rd)
    ),
    ty_here(S),
    { var(S) -> true ; S == [] -> true ; S = [','|_] }.

%% AN ADJECTIVE OF A CLAUSE (since 1.163.0), ap(A, that(Clause)) of any
%% subject, for an adjective ty_adjective_list(L, clause, Bases) names:
%% `Glad that they succeeded.', `She was afraid that her bloomers might
%% have been showing.' The clause is read as a verb's object is, and ends
%% where the words end or a comma stands. Reading, the next two words are
%% asked first: the adjective's and the clause mark's first. An adjective
%% an adverb of ty_adjective_list(L, result, Words) grades takes such a
%% clause whatever its word (`So dirty that it smells.' ap(adv(so, dirty),
%% that(...))). The language's lists and the mark's first word are a load's
%% table ('$ty_adjcl'/1, '$ty_clm1'/2): asked of the template at each
%% adjective, the reading cost German's round trips 266 inferences more.
ty_adjs(L, [ap(A, that(C))], [R]) -->
    { '$ty_adjcl'(L) },
    ty_adjcl_ahead(L, A),
    ty_adjs(L, [A], [R], none, plain),
    { once(ty_clause_mark(L, Ws)) }, ty_tokens(Ws),
    ty_subord_statement(L, C),
    ty_here(S),
    { var(S) -> true ; S == [] -> true ; S = [','|_] }.

ty_adjcl_ahead(L, A, S0, S0) :-
    (   var(S0)
    ->  (   atom(A) -> ty_adjective_list(L, clause, Bs), is_list(Bs), memberchk(A, Bs)
        ;   nonvar(A), A = adv(G, A0), atom(A0), ty_adjective_list(L, result, Gs), is_list(Gs), memberchk(G, Gs)
        )
    ;   S0 = [W, M|R], atom(M),
        (   '$ty_clm1'(L, M), atom(W),
            ty_adjective_list(L, clause, Bs), is_list(Bs), member(A, Bs), once(ty_adjective(L, A, _, _, W))
        ;   R = [M2|_], atom(M2), '$ty_clm1'(L, M2), atom(W),
            ty_adjective_list(L, result, Gs), is_list(Gs), member(G, Gs), once(ty_adverb(L, G, W)),
            A = adv(G, _)
        )
    ).

%% Reading and writing, the chance's flag first ('$ty_itinf', the writer's
%% set by ty_ir_itinf/1): asked after a test of the mode, the clause cost
%% German's round trips 7 824 inferences, three each time it was tried.
ty_it_clause(X, S0, S0) :-
    (   var(S0) -> nonvar(X), ( X = that(_) -> true ; X = q(_) ) ; true ).

%% What a joined adjective's or adverb's slot may hold, reading (unbound:
%% and, then or, then but) or writing. BUT JOINS TWO (since 1.134.0):
%% but([A, B]), `an intelligent but argumentative child', `slow but
%% accurate', `gradually but imperceptibly'.
%% RATHER THAN JOINS TWO (since 1.145.0): rather([A, B]), the first said and
%% the second denied (`Totem poles are modern rather than prehistoric.').
%% IF JOINS TWO (since 1.206.0): if([A, B]), the second conceded (`heroic if
%% somewhat distressful'), where the template has ty_conjunction(L, if, Ws).
ty_coord_adj_slot(C, K, Bs) :-
    (   var(C) -> member(K, [and, or, but, rather, nor, either, if]), ty_coord_adj_items(K, Bs), C =.. [K, Bs]
    ;   C =.. [K, Bs], memberchk(K, [and, or, but, rather, nor, either, if]), is_list(Bs), ty_coord_adj_items(K, Bs)
    ).

%% NEITHER ... NOR AND EITHER ... OR JOIN TWO (since 1.163.0): nor([A,
%% B]), either([A, B]), the template's ty_correlative(L, Kind, Words) before
%% the first item (`The dog is neither big nor black.', `either
%% psychologically or physically').
ty_coord_adj_items(K, Bs) :- ( memberchk(K, [but, rather, nor, either, if]) -> Bs = [_, _] ; true ).

ty_correlative_words(L, K) --> ( { ty_correlative(L, K, Ws) } -> ty_tokens(Ws) ; [] ).

ty_adj_items(L, K, [A|As], [R|Rs], D) -->
    ty_correlative_words(L, K),
    ty_adjs(L, [A], [R], none, D),
    ty_adj_rest(L, K, As, Rs, D, first).

ty_adj_rest(L, K, [A], [R], D, At) -->
    ty_serial_mark(L, At),
    ty_conjunction_words(L, K),
    ty_adjs(L, [A], [R], none, D).
%% Since 1.206.0 the last item of a predicate's adjectives joined
%% ('$ty_adj_pred') may be an adjective with its adposition phrase (`A
%% little less posh but every bit as stylish as Lord Peter Wimsey.'); a
%% noun's adjectives before it take none (the first measure read
%% `Breathing air fouled and darkened with factory soot.' as soot with the
%% adjectives `breathing', `air' and `fouled and darkened with factory').
ty_adj_rest(L, K, [ap(A, pp(P, NP))], [R], plain, At) -->
    { nb_current('$ty_adj_pred', yes) },
    ty_serial_mark(L, At),
    ty_conjunction_words(L, K),
    ty_adjs(L, [ap(A, pp(P, NP))], [R]).
ty_adj_rest(L, K, [A, B|As], [R|Rs], D, _) -->
    [','],
    ty_adjs(L, [A], [R], none, D),
    ty_adj_rest(L, K, [B|As], Rs, D, later).

%% End r: the last adjective is the phrase's last word before a relative
%% clause. D is plain, or decl(Declension) where the language puts an
%% ending on an adjective before a noun (ty_declined/4).
ty_adjs(_, [], [], _, _) --> [].
ty_adjs(L, [A|As], [adj(G, N)|Rows], End, plain) -->
    [W],
    { (   As = [_|_], C2 = a, Linked = yes
      ;   As = [], ty_linked_end([], End, C2, Linked)
      ),
      ty_linked_word(L, a, C2, Linked, W0, W, ty_adjective(L, A, G, N, W0)) },
    ty_meant(L, adjective(A), [W]),
    ty_adjs(L, As, Rows, End, plain).
ty_adjs(L, [A|As], [adj(G, N)|Rows], End, decl(D, GN)) -->
    [W],
    { (   As = [_|_], C2 = a, Linked = yes
      ;   As = [], ty_linked_end([], End, C2, Linked)
      ),
      ty_linked_word(L, a, C2, Linked, W0, W, ty_adjective_in(decl(D, GN), L, A, G, N, W0)) },
    ty_meant(L, adjective(A), [W]),
    ty_adjs(L, As, Rows, End, decl(D, GN)).

%% ADJECTIVES JOINED (since 1.61.0): and(As) or or(As) as one adjective of
%% a noun phrase (`a vicious and degrading cult', `un culto vicioso y
%% degradante'), each in its own form, agreeing with the noun, written `A,
%% B and C'; since 1.134.0 but([A, B]), two alone (`an intelligent but
%% argumentative child'). An item is one adjective ('$ty_adj_items' while the items are
%% read), so no rule calls itself before a word is read.
ty_adjs(L, [C|As], Rows, End, D) -->
    ty_coord_here,
    { \+ nb_current('$ty_adj_items', yes), ty_coord_adj_slot(C, K, Bs) },
    ty_coord_ahead(L, K),
    { b_setval('$ty_adj_items', yes) },
    ty_adj_items(L, K, Bs, Rows1, D),
    { b_setval('$ty_adj_items', no) },
    ty_adjs(L, As, Rows2, End, D),
    { append(Rows1, Rows2, Rows) }.
%% A NOUN BEFORE A NOUN (since 1.87.0): n(X), an item of the IR's list of
%% adjectives after its adjectives, the noun's singular word written where
%% ty_noun_modifier/2 says: English `black leather jackets' [black,
%% n(leather)], Spanish `chaquetas negras de cuero', German `schwarze
%% Lederjacken'. No agreement row: the item agrees with nothing. Read only
%% in a parse's second pass (ty_nn_passes/3), written always ('$ty_nn' on:
%% typology_write/4, ty_reads_as/5); a plain clause, so a first pass asks
%% the pass and nothing more.
%% A noun of the template's not_bare row is no noun after one (since
%% 1.161.0: `There is a dog now.' is no nn(dog, now)), but one whose word
%% is a possessive pronoun's alone (since 1.179.0: `a coal mine'), asked of the word
%% after the modifier where one is read (a test at each noun read cost
%% each language's bench 0.4 % to 0.8 % more inferences).
ty_adjs(L, [n(X)|As], Rows, End, D, S0, S) :-
    nb_current('$ty_nn', on),
    '$ty_nmod'(L, P),
    ty_nmod_item(P, L, X, As, End, S0, S1),
    \+ ( nonvar(S1), S1 = [H|_], atom(H), '$ty_nonn'(L, H) ),
    \+ ( nonvar(S0), atom(X), ( ty_number_noun(X) -> true ; X == no ) ),
    (   ty_nmods(L, As, Rows, End, D, S1, S)
    ;   P == before, ty_nmod_bare(L, X, As, Rows, End, D, S1, S)
    ).

%% AN ADJECTIVE WITH AN ADPOSITION PHRASE (since 1.88.0): ap(A, pp(Prep,
%% NP)), an item of a copula's predicate's adjectives, the phrase
%% where ty_adjective_complement/2 says: `The movie is unsuitable for
%% children.', German `Der Hund ist im Haus groß.'. The adjective
%% is one plain adjective (ty_adjs//5 has no ap: a noun phrase's adjectives
%% have none), agreeing as any does, and the phrase's case is put back
%% after it (a noun phrase in it sets it). Read where the plain predicate
%% is not, and the text has an adjective's word and an adposition's
%% ('$ty_ap', set by ty_read_bases/6); written always. The phrase may be of `of'
%% (ty_pp_of/1).
ty_ap(L, A, P, NP, R, S0, S) :-
    nb_current('$ty_ap', on),
    '$ty_apc'(L, Place),
    ( nb_current('$ty_case', C0) -> true ; C0 = '$none' ),
    ty_ap_parts(Place, L, A, P, NP, R, C0, none, plain, S0, S),
    ty_ap_adj_ok(A),
    \+ ty_number_op(P),
    \+ ( P == to, A = adv(_, A2), compound(A2), ty_ap_too(A) ).

%% No adjective takes a phrase of arithmetic (since 1.226.0: `What is
%% seventy-eight minus two?' was ap('seventy-eight', pp(minus, ...))).
ty_number_op(P) :- atom(P), memberchk(P, [minus, plus, times, divided_by]).

%% Graded twice and one grade `too': a phrase of `to' after it is the
%% infinitive's (since 1.161.0 only then: `It is now quite clear to me.').
ty_ap_too(adv(M, X)) :- ( M == too -> true ; compound(X), ty_ap_too(X) ).

%% A copula's adjective with a phrase: plain, graded, or since 1.151.0
%% graded twice (`much too dear for my pocketbook', `much larger than the
%% female'), but not with a phrase of `to' where a grade is `too'
%% (`manifestly too important to leave off the guest list' is no phrase of
%% the noun `leave').
ty_ap_adj_ok(A) :- atom(A), !.
ty_ap_adj_ok(adv(_, A1)) :- ( atom(A1) -> true ; nonvar(A1), A1 = adv(_, A2), atom(A2) ).

%% A noun phrase's adjective with an adposition phrase (since 1.91.0): one
%% plain adjective, its form the phrase's (D), the last word of the phrase
%% End where it stands after its phrase.
ty_ap_item(L, A, P, NP, R, End, D, S0, S) :-
    '$ty_apc'(L, Place),
    ( nb_current('$ty_case', C0) -> true ; C0 = '$none' ),
    ty_ap_parts(Place, L, A, P, NP, R, C0, End, D, S0, S),
    atom(A), \+ ty_number_op(P).

%% AN EQUATIVE (since 1.145.0, ty_equative/3): the row's words, one plain
%% adjective and the adposition phrase of the row's Prep, ap(adv(Prep, A),
%% pp(Prep, NP)): `Her face was as hard as stone.' adj([ap(adv(as, hard),
%% pp(as, np(stone, sg, mass, [])))]). Since 1.197.0 an adverb of the
%% template's ty_adjective_list(L, equative_grade, Adverbs) may grade it
%% ('$ty_eqgrade'/4): `He is every bit as mean as she is.' ap(adv(every_bit,
%% adv(as, mean)), pp(as, cl(...))), `twice as long as it is wide'.
ty_ap_parts(after, L, adv(G, adv(M, A1)), M, NP, R, C0, _, D, S0, S) :-
    (   var(S0) -> '$ty_eqgrade'(_, L, G, GWs)
    ;   S0 = [GW|_], atom(GW), '$ty_eqgrade'(GW, L, G, GWs)
    ),
    append(GWs, S1, S0),
    ty_ap_eq(L, M, A1, NP, R, C0, D, S1, S).
ty_ap_parts(after, L, adv(M, A1), M, NP, R, C0, _, D, S0, S) :-
    ty_ap_eq(L, M, A1, NP, R, C0, D, S0, S).
ty_ap_parts(after, L, A, P, NP, R, C0, _, D) -->
    ty_adjs(L, [A], [R], none, D),
    { b_setval('$ty_of_ok', yes),
      ( ty_cmp_item(L, A) -> b_setval('$ty_than_ok', yes) ; b_setval('$ty_than_ok', no) ) },
    ty_pp(L, P, NP),
    { ty_ap_back(C0) }.
ty_ap_parts(before, L, A, P, NP, R, C0, End, D) -->
    { b_setval('$ty_of_ok', yes), b_setval('$ty_than_ok', yes) }, ty_pp(L, P, NP),
    { ty_ap_back(C0) },
    ty_adjs(L, [A], [R], End, D),
    { P \== than -> true ; ty_cmp_item(L, A) }.

ty_ap_back(C0) :-
    b_setval('$ty_of_ok', no), b_setval('$ty_than_ok', no),
    ( C0 == '$none' -> true ; b_setval('$ty_case', C0) ).

%% The equative's words, its adjective and its phrase (ty_ap_parts/11).
ty_ap_eq(L, M, A1, NP, R, C0, D, S0, S) :-
    ty_equative(L, Ws, M),
    ( var(S0) -> true ; append(Ws, _, S0) ),
    append(Ws, S1, S0),
    ty_adjs(L, [A1], [R], none, D, S1, S2), atom(A1),
    b_setval('$ty_of_ok', no),
    b_setval('$ty_eq_cl', M),
    ty_pp(L, M, NP, S2, S),
    b_setval('$ty_eq_cl', none),
    ty_ap_back(C0).

%% A comparative adjective, of one word or of the comparative's adverb, or
%% an irregular comparative's word (`better than his digestion'), or since
%% 1.151.0 one graded (`much larger than the female').
ty_cmp_item(L, A) :-
    nonvar(A),
    (   A = adv(M, X) -> ( once(ty_comparative(L, M, _, _)) -> true ; ty_cmp_item(L, X) )
    ;   atom(A), once(ty_irregular_comparative(L, _, A))
    ).

%% THE ADPOSITION `of' (since 1.88.0) begins only an adjective's phrase
%% (`proud of his son', Spanish `orgulloso de su hijo'): its rows are no
%% phrase anywhere else, where a possessor says `of' ('$ty_of_ok', set
%% before the phrase and taken as its words are read, so a phrase inside
%% it is no `of' either). So `than' (since 1.120.0) begins only a
%% comparative's phrase ('$ty_than_ok', ty_cmp_item/2: `taller than Mary';
%% `It contains more than an echo of Rousseau.' is no adjunct of `than').
ty_pp_of(Prep) :-
    (   Prep == of
    ->  nb_current('$ty_of_ok', yes), b_setval('$ty_of_ok', no)
    ;   Prep == than
    ->  nb_current('$ty_than_ok', yes), b_setval('$ty_than_ok', no), b_setval('$ty_of_ok', no)
    ;   b_setval('$ty_of_ok', no)
    ).

%% `OF' FIRST (since 1.132.0): an adposition phrase alone or a copula's
%% predicate whose first word is the adposition `of' is one (`Of noble
%% birth.', `The ceremony was of short duration.'), as in an adjective's
%% phrase ('$ty_of_ok', ty_pp_of/1).
ty_of_first(L, Prep, S0) :-
    (   (   nonvar(S0) -> S0 = [W|_], atom(W), ty_adposition(L, of, [W|_])
        ;   Prep == of
        )
    ->  b_setval('$ty_of_ok', yes)
    ;   true
    ).

%% An adjective's word, or where the language declines one an adjective's
%% with an ending (since 1.91.0: German `der im Haus große Hund').
ty_ap_adj_word(L, W) :- once(ty_adjective(L, _, _, _, W)), !.
ty_ap_adj_word(L, W) :-
    once('$ty_aend'(L, _)),
    once(( '$ty_aend'(L, E), atom_concat(S, E, W), ty_adjective(L, _, _, _, S) )).

%% AN ADVERB THAT GRADES AN ADJECTIVE (since 1.90.0): adv(M, A), an item
%% of the IR's adjectives, a noun phrase's (`A perfectly natural
%% explanation.') or a copula's predicate's (`She was incurably
%% optimistic.'), the adverb's word where ty_adjective_adverb/2 says
%% (before it in all six). The adjective is read and agrees as a plain
%% item is, linked as the items after it ask (the Persian ezafe), declined
%% where the phrase declines (German `eine vollkommen natürliche
%% Erklärung'). Read where the text has an adverb's word right before an
%% adjective's ('$ty_av', set by ty_read_bases/6), written always; a plain clause,
%% so a phrase with none asks the flag and nothing more.
ty_adjs(L, [adv(M, A)|As], [adj(G, N)|Rows], End, D, S0, S) :-
    nb_current('$ty_cmp', on),
    (   var(S0)
    ->  nonvar(M), nonvar(A), ty_cmp_word(L, M, A, W), S0 = [W|S1]
    ;   S0 = [W|S1], atom(W), ty_cmp_word(L, M, A, W)
    ),
    once(ty_adjective(L, A, G, N, _)),
    ty_adjs(L, As, Rows, End, D, S1, S).
ty_adjs(L, [adv(M, A)|As], [R|Rows], End, D, S0, S) :-
    nb_current('$ty_av', on),
    '$ty_avp'(L, Place),
    ty_av_item(Place, L, M, A, R, As, End, D, S0, S1),
    \+ ( '$ty_cmp_made'(L), ty_cmp_word(L, M, A, _) ),
    ty_adjs(L, As, Rows, End, D, S1, S).

%% A COMPARATIVE OF ONE WORD (since 1.120.0): adv(Adverb, A), A graded by
%% the adverb of the template's ty_comparative(L, Adverb, Short, Endings)
%% row, is one word where A is short (`taller', `happier', `bigger',
%% `larger'; ty_irregular_comparative/3: `better'), and since 1.166.0 a
%% SUPERLATIVE of one word, a second row's (English most: `the deepest
%% values', `darkest Africa', `the rarest stones', `happiest'; an
%% adjective of the lexicon's own word, `biggest', is read so first), and
%% the adverb's word
%% and A's elsewhere (`more approachable', ty_av_item//8, which takes no
%% short one: `more tall' is no reading). ty_cmp_word(L, Adverb, A, Word),
%% A's comparative of one word: from A (writing) or from the word
%% (reading, each ending's base asked whether it is a short adjective whose
%% comparative is the word; a word that is an adposition's or a noun's is
%% none: `after' is not aft's, but since 1.211.0 a noun's word right before
%% `than' is: `The other side of the hill is right smart steeper than the
%% side we are on.', where WordNet's noun `steeper' is a vessel).
ty_cmp_word(L, M, A, W) :-
    ty_comparative(L, M, Short, Endings),
    (   nonvar(A)
    ->  (   ty_cmp_irregular(L, M, A, W0) -> W = W0
        ;   once(ty_adjective(L, A, _, _, B)), atom(B),
            ty_cmp_short(Short, B), ty_cmp_form(Endings, B, W)
        )
    ;   atom(W),
        (   ty_cmp_irregular(L, M, A, W)
        ;   member(BE-WE, Endings), ty_cmp_base(BE, WE, W, B),
            once(ty_adjective(L, A, _, _, B)),
            ty_cmp_short(Short, B), ty_cmp_form(Endings, B, W1), W1 == W,
            \+ ty_word_class(L, adposition, W),
            \+ ( ty_word_class(L, noun, W), \+ ty_cmp_before_than(W) )
        )
    ).

%% Whether the word stands right before `than' in the text read
%% ('$ty_words'), asked only of a noun's word that may be a comparative.
ty_cmp_before_than(W) :-
    nb_current('$ty_words', Ws), is_list(Ws), memberchk(than, Ws),
    append(_, [W, than|_], Ws), !.

%% An irregular comparative's word (ty_irregular_comparative/3) is the first
%% row's adverb's (English more): `better' is no superlative.
ty_cmp_irregular(L, M, A, W) :-
    once(ty_comparative(L, M1, _, _)), M == M1,
    ty_irregular_comparative(L, A, W).

%% The first ending that fits the base: double where the base is one
%% syllable that ends in one vowel and a consonant (not w, x or y).
ty_cmp_form([BE-WE|_], B, W) :-
    (   BE == double
    ->  ty_cmp_doubles(B), sub_atom(B, _, 1, 0, C), atomic_list_concat([B, C, WE], W)
    ;   atom_concat(Stem, BE, B), \+ ( BE == y, ty_cmp_vowel_before_y(B) )
    ->  atom_concat(Stem, WE, W)
    ;   fail
    ), !.
ty_cmp_form([_|Es], B, W) :- ty_cmp_form(Es, B, W).

ty_cmp_base(double, WE, W, B) :- !,
    atom_concat(Stem, WE, W), sub_atom(Stem, _, 2, 0, CC),
    sub_atom(CC, 0, 1, _, C), sub_atom(CC, 1, 1, _, C),
    sub_atom(Stem, 0, _, 1, B).
ty_cmp_base(BE, WE, W, B) :- atom_concat(Stem, WE, W), atom_concat(Stem, BE, B).

ty_cmp_vowel_before_y(B) :- sub_atom(B, _, 2, 0, VY), sub_atom(VY, 0, 1, _, V), memberchk(V, [a, e, o, u]).

ty_cmp_doubles(B) :-
    ty_cmp_syllables(B, 1),
    atom_chars(B, Cs), append(_, [X, V, C], Cs),
    \+ ty_cmp_vowel(X), ty_cmp_vowel(V), \+ ty_cmp_vowel(C), \+ memberchk(C, [w, x, y]).

ty_cmp_vowel(C) :- memberchk(C, [a, e, i, o, u]).

%% Short: the base's syllables (its groups of vowels, a last e after a
%% consonant other than l silent) are as many as a pair says, and its last
%% letters any or one of the pair's.
ty_cmp_short(Short, B) :-
    ty_cmp_syllables(B, N),
    member(N-Ls, Short),
    (   Ls == any -> true ; member(E, Ls), atom_concat(_, E, B) ), !.

ty_cmp_syllables(B, N) :-
    atom_chars(B, Cs),
    ty_cmp_groups(Cs, start, 0, N0),
    (   append(_, [X, e], Cs), \+ ty_cmp_vowel(X), X \== l, X \== y, N0 > 1 -> N is N0 - 1
    %% a silent `e' before `ly' (since 1.196.0: `lonely', `lovely', `lively',
    %% of two syllables, `the loneliest night')
    ;   append(_, [X, e, l, y], Cs), \+ ty_cmp_vowel(X), N0 > 2 -> N is N0 - 1
    ;   N = N0
    ).

ty_cmp_groups([], _, N, N).
ty_cmp_groups([C|Cs], Prev, N0, N) :-
    (   ( ty_cmp_vowel(C) ; C == y, Prev \== start )
    ->  ( Prev == vowel -> N1 = N0 ; N1 is N0 + 1 ), ty_cmp_groups(Cs, vowel, N1, N)
    ;   ty_cmp_groups(Cs, cons, N0, N)
    ).

ty_cmp_keys_make(L) :-
    forall('$ty_cmp_end'(CT, L), ( atom_concat(CT, ' ', CK), assertz('$ty_cmp_key'(L, CK)) )),
    forall('$ty_cmp_irr'(CW, L), ( atomic_list_concat([' ', CW, ' '], CK), assertz('$ty_cmp_key'(L, CK)) )).

%% The words joined, one search for an ending's last letters before a space
%% or an irregular comparative's word: a text with none walks no word. The
%% texts searched for are made at load ('$ty_cmp_key'/2): made at each
%% search, the superlative's ending cost English's bench 13 056 inferences
%% more (1.166.0's first cut).
ty_cmp_in_text(L, Bases) :-
    (   catch(atomic_list_concat(Bases, ' ', Tx0), _, fail)
    ->  atomic_list_concat([' ', Tx0, ' '], Tx),
        '$ty_cmp_key'(L, K), sub_atom(Tx, _, _, _, K), !
    ;   true
    ).

%% A word that may be a comparative of one word: an irregular one's, or one
%% whose last two letters end one of the endings' words ('$ty_cmp_end'/2,
%% made with the tables, by those letters): asked of every word of every
%% text, the whole reading cost the English round trips 6 % more.
ty_cmp_maybe(L, W) :-
    (   '$ty_cmp_irr'(W, L) -> true
    ;   sub_atom(W, _, 2, 0, T), '$ty_cmp_end'(T, L) -> true
    ).

ty_cmp_text_word(L, W) :-
    nb_current('$ty_cmp', on), once(ty_cmp_word(L, _, _, W)).

%% A PLACE'S OR A TIME'S ADVERB AFTER A WORD OF THE PREDICATE LIST (since
%% 1.167.0), written: an adverb that grades a word of the template's
%% ty_adjective_list(L, predicate, Bases) ('$ty_avpw'/2, the list's words,
%% asked where typology_place_adjective/2 fails under the chance's rows) is
%% written after it where its word is of that list or of the list
%% ty_adjective_list(L, after_place, Bases) (English today, yesterday, ...):
%% `The stock market is down today.' adj([adv(today, down)]), `You
%% shouldn't be up here.', where `is today down' was written; and read so,
%% where a word of the predicate list ('$ty_avpw'/2) has such a word after
%% it ('$ty_avlw'/2, both made at load; ty_av_before/2 turns '$ty_av' on
%% there).
ty_av_item(before, L, M, A, R, As, End, D, S0, S) :-
    (   var(S0)
    ->  atom(A), atom(M), '$ty_avpw'(A, L),
        once(ty_adverb(L, M, W)), '$ty_avlw'(W, L), !,
        ty_av_adj(L, A, R, As, End, D, S0, [W|S])
    ;   S0 = [W1, W|_], atom(W1), '$ty_avpw'(W1, L), atom(W), '$ty_avlw'(W, L),
        ty_av_adj(L, A, R, As, End, D, S0, [W|S]),
        atom(A), '$ty_avpw'(A, L), ty_adverb(L, M, W)
    ).
ty_av_item(before, L, M, A, R, As, End, D) --> ty_av_word(L, M), ty_av_inner(L, A, R, As, End, D), { ty_av_grade_ok(L, M, A, End) }.
%% A COMPARATIVE DENIED (since 1.169.0): a word of the template's
%% ty_adjective_list(L, comparative_denial, Words) ('$ty_avn'/2, made at
%% load, and a word of '$ty_avw'/2 for the flag) grades a comparative alone,
%% its meaning its word: `He was no heavier than a child.' adj([ap(adv(no,
%% adv(more, heavy)), pp(than, np(child, sg, indef, [])))]), `He is no
%% better today.', `a no less skillful composer'.
ty_av_item(before, L, M, A, R, As, End, D) -->
    [M], { atom(M), '$ty_avn'(M, L) },
    ty_av_inner(L, A, R, As, End, D),
    { ty_cmp_item(L, A) }.
ty_av_item(after, L, M, A, R, As, End, D) --> ty_av_adj(L, A, R, As, End, D), ty_av_word(L, M).
%% AN ADVERB THAT GRADES AFTER ITS ADJECTIVE (since 1.164.0), in a language
%% whose grading adverb stands before it: one of the template's
%% ty_adjective_list(L, after_grade, Bases) (English `enough': `The box is
%% small enough.' adj([adv(enough, small)])), asked only where the word
%% after the adjective's is one ('$ty_avlast'/2, made at load).
ty_av_item(before, L, M, A, R, As, End, D, S0, S) :-
    '$ty_avlast'(L, Ws),
    (   var(S0) -> nonvar(M), ty_adverb(L, M, W), memberchk(W, Ws)
    ;   S0 = [_, W|_], memberchk(W, Ws), ty_adverb(L, M, W)
    ),
    ty_av_adj(L, A, R, As, End, D, S0, [W|S]).

%% The adverb's word is no adjective's and no verb's: `pretty good' and
%% `small red' are two adjectives (level 2's lg_grade_adverb/1 holds the
%% same), `see red' a verb and its object (WordNet's adverb `see', vide);
%% but an adjective's word of the template's ty_adjective_list(L, grading,
%% Base) row is an adverb's here too (since 1.131.0: `still unfinished').
ty_av_word(L, M) --> [W], { ty_adverb(L, M, W), ty_av_word_ok(L, W) }, ty_meant(L, adverb(M), [W]).
%% A denial's word before an adjective in the denial's chance (since
%% 1.148.0, ty_adjective_list(L, denial, Words)), its meaning its word.
ty_av_word(L, W) --> { nb_current('$ty_deny', on) }, [W], { atom(W), ty_adjective_of(L, denial, W) }.

%% A GRADED ADJECTIVE GRADED (since 1.150.0): adv(M1, adv(M2, A)), two
%% adverbs before the adjective (`She was rather indecently dressed.',
%% `This building is aesthetically very pleasing.'), the outer first.
ty_av_inner(L, A, R, As, End, D) --> ty_av_adj(L, A, R, As, End, D).
%% A comparative of one word graded (since 1.151.0: `much larger',
%% adv(much, adv(more, large))), and the comparative's adverb and its
%% adjective's word never where one word says them (`much more large').
ty_av_inner(L, adv(M2, A2), adj(G, N), _, _, _, S0, S) :-
    '$ty_cmp_made'(L),
    (   var(S0)
    ->  nonvar(M2), nonvar(A2), ty_cmp_word(L, M2, A2, W), S0 = [W|S]
    ;   S0 = [W|S], atom(W), ty_cmp_word(L, M2, A2, W)
    ),
    once(ty_adjective(L, A2, G, N, _)).
ty_av_inner(L, adv(M2, A2), R, As, End, D) -->
    ty_av_word(L, M2), ty_av_adj(L, A2, R, As, End, D),
    { \+ ( '$ty_cmp_made'(L), ty_cmp_word(L, M2, A2, _) ), ty_av_grade_ok(L, M2, A2, End) }.

%% An adverb that only grades (ty_grade_only/2, `much') grades a plain
%% adjective in a predicate alone ('$ty_inpred', set by
%% ty_predicate_in//3: `The volcano is very much alive.'); in a noun
%% phrase only a participle's word in -ed or -en, a comparative or a grade
%% (`The royal couple's much heralded world tour.'; `so much aristocratic
%% sentiment' stays the article).
ty_av_grade_ok(L, M, A, _) :-
    (   nb_current('$ty_inpred', yes) -> true
    ;   \+ ( ty_adverb(L, M, W), ty_grade_only(L, W) ) -> true
    ;   nonvar(A), A = adv(_, _) -> true
    ;   atom(A), once(ty_adjective(L, A, _, _, AW)), atom(AW),
        ( sub_atom(AW, _, 2, 0, ed) -> true ; sub_atom(AW, _, 2, 0, en) )
    ).

%% An adverb that grades after its adjective grades none before it (since
%% 1.170.0: `though'). A verb's word of the template's ty_adjective_list(L,
%% grading, Words) row grades one (since 1.201.0: `He sat bolt upright.'
%% sc(adj([adv(bolt, upright)]))).
ty_av_word_ok(L, W) :-
    (   \+ ty_adjective(L, _, _, _, W)
    ->  ( \+ ty_word_class(L, verb, W) -> true ; ty_adjective_of(L, grading, W) ),
        \+ '$ty_padv'(W, L),
        \+ ( '$ty_avlast'(L, Ws), memberchk(W, Ws) )
    ;   ty_adjective_of(L, grading, W)
    ).

ty_av_adj(L, A, adj(G, N), As, End, D) -->
    [W],
    { (   As = [_|_], C2 = a, Linked = yes
      ;   As = [], ty_linked_end([], End, C2, Linked)
      ),
      ty_linked_word(L, a, C2, Linked, W0, W, ty_adjective_in(D, L, A, G, N, W0)) },
    ty_meant(L, adjective(A), [W]).

ty_av_any([W|Ws], L) :- ( '$ty_avw'(W, L) -> true ; ty_av_any(Ws, L) ).

%% An adverb that grades after its adjective ('$ty_avlast'/2, since
%% 1.164.0: `small enough') is in the table too, and turns the flag on
%% wherever it stands.
ty_av_before([W|Ws], L) :-
    (   '$ty_avw'(W, L),
        (   Ws = [W2|_], atom(W2),
            ( once(ty_adjective(L, _, _, _, W2)) -> true ; ty_av_cmp_word(L, W2) )
        ->  true
        ;   '$ty_avlast'(L, AgWs), memberchk(W, AgWs)
        ->  true
        ;   '$ty_avpw'(W, L), Ws = [W2|_], atom(W2), '$ty_avlw'(W2, L)
        )
    ->  true
    ;   ty_av_before(Ws, L)
    ).

%% A comparative of one word that is no adjective's (since 1.151.0:
%% `much taller'), after an adverb's word.
ty_av_cmp_word(L, W) :- '$ty_cmp_made'(L), once(ty_cmp_word(L, _, _, W)).

ty_av_after([W1|Ws], L) :-
    (   Ws = [W2|_], '$ty_avw'(W2, L), atom(W1), once(ty_adjective(L, _, _, _, W1)) -> true
    ;   ty_av_after(Ws, L)
    ).

%% After a noun before a noun, only another.
ty_nmods(_, [], [], _, _) --> [].
ty_nmods(L, [n(M)|As], Rows, End, D) --> ty_adjs(L, [n(M)|As], Rows, End, D).

%% A NOUN'S AND AN ADJECTIVE'S WORD AFTER A NOUN BEFORE A NOUN (since
%% 1.181.0): n(X) and then the item the template reads such a word as
%% before a noun (`the test score' [test]), the last modifier, right
%% before the noun (`The achievement test score was high.' np(score, sg,
%% def, [n(achievement), test]), `a village school teacher', `life
%% insurance policies'); through 1.180.0 nothing came after n(X) but
%% n(Y). Never after an -ing word, which is a gerund with its object
%% there (`capable of launching major attacks', `from holding public
%% office'), never a verb's participle (`The court found divestiture to be
%% necessary'), never an adverb's word, nor before one (`dinner last night',
%% `a brush small enough'), and never before another modifier (`an acerbic tone
%% piercing otherwise flowery prose').
ty_nmod_bare(L, X, [A], Rows, End, D, S0, S) :-
    atom(X), \+ sub_atom(X, _, _, 0, ing),
    (   nonvar(S0)
    ->  S0 = [W, H|_], atom(W), atom(H), \+ ty_participle(L, _, W), \+ ty_adverb(L, _, W), \+ ty_adverb(L, _, H),
        ty_adjective(L, _, _, _, W), once(ty_noun_form(L, _, _, _, sg, W))
    ;   atom(A)
    ),
    ty_adjs(L, [A], Rows, End, D, S0, S),
    atom(A).

%% before: the word, no adjective's word (an adjective reads it: `black
%% leather jackets' is [black, n(leather)], never [n(black), n(leather)]);
%% compound: the word joined to the noun after it, which loses its capital
%% (jc(Word), ty_join/2: `Leder' and `Jacken' `Lederjacken'); after(Words):
%% Words and the word, linked where an item follows or as the phrase's end
%% asks (the Persian ezafe).
ty_nmod_item(before, L, X, _, _) -->
    [W], { ty_noun_form(L, X, _, _, sg, W), \+ ty_adjective(L, _, _, _, W) }, ty_meant(L, noun(X), [W]).
%% A NAME BEFORE A NOUN (since 1.170.0): n(Name), a word of a capital the
%% language's words have not, in small letters either, its own word (`A
%% glossy TV series.' np(series, sg, indef, [glossy, n('TV')]), `the
%% Lamaze method', `The Lorentz force'); `the Missouri basin' is the noun
%% missouri's, read in small letters (in the first pass, n('Missouri') cost
%% the line 1.6 million inferences more). Reading, asked only where the
%% pass's gate found such a name before a noun ('$ty_nmn', ty_nn_ahead/2):
%% asked at each modifier's place, the line took 2.6 million more.
ty_nmod_item(before, L, X, _, _, S0, S) :-
    (   var(S0) -> true ; nb_current('$ty_nmn', on) ),
    S0 = [W|S], ( nonvar(X) -> W = X ; true ), atom(W), ty_name_mod(L, W), X = W.

ty_nmod_item(compound, L, X, _, _) -->
    [jc(W)], { ty_noun_form(L, X, _, _, sg, W) }, ty_meant(L, noun(X), [W]).
ty_nmod_item(after(Ws), L, X, As, End) -->
    ty_tokens(Ws),
    [W],
    { (   As = [_|_], C2 = a, Linked = yes
      ;   As = [], ty_linked_end([], End, C2, Linked)
      ),
      ty_linked_word(L, n, C2, Linked, W0, W, ty_noun_form(L, X, _, _, sg, W0)) },
    ty_meant(L, noun(X), [W]).

%% A name before a noun's word (since 1.170.0): a capital word whose small
%% letters are no word of the language.
ty_name_mod(L, W) :- ty_name_token(L, W), downcase_atom(W, D), \+ ty_word_class(L, _, D).

%% An adjective's word: its row's; or, declined, the row's word (the
%% predicate's, `klein') and an ending of the declension and the phrase's
%% case, the gender and the number the ending is for (`kleine', `kleinen').
ty_adjective_in(plain, L, A, G, N, W) :- ty_adjective(L, A, G, N, W).
%% The endings are asked of `$ty_ending'/6, the rows by case that
%% typology_load/1 makes (a row of any case one a case).
ty_adjective_in(decl(D, GN), L, A, G, N, W) :-
    ty_case_now(L, C0),
    ( C0 == any -> true ; C = C0 ),
    (   nonvar(W)
    ->  atom(W),
        '$ty_ending'(L, D, C, G, N, E),
        atom_concat(S, E, W), ty_adjective(L, A, _, _, S)
    ;   ty_adjective(L, A, _, _, S),
        '$ty_ending'(L, D, C, G, N, E),
        ty_ending_fits(GN, G, N),
        atom_concat(S, E, W)
    ).

%% Writing, an ending fits the noun the IR names.
ty_ending_fits(GN, G, N) :-
    (   nonvar(GN), GN = noun(G1, _)-N1, nonvar(G1) -> ty_fits(G, G1), ty_fits(N, N1) ; true ).

%% THE DECLENSION of a noun phrase's adjectives, where the language puts
%% endings on them (ty_adjective_ending/6 rows): ty_declension(L, Def, D)
%% by the article's definiteness, `none' for a phrase with no article
%% (German weak after `der', mixed after `ein', strong with none), mixed after
%% a possessive pronoun (`$ty_bare_decl': `mein kleiner Hund', `mit meinem
%% kleinen Hund'); an
%% article read before them tells it; a language with no endings
%% (no `$ty_declines' fact) has plain ones.
ty_declined(L, Det, _, D0) :-
    (   nonvar(Det), Det = art(W)
    ->  (   ty_article_case(L, Def, _, _, _, W) -> true
        ;   ty_negative_article(L, _, _, _, W) -> Def = indef
        ;   Def = def
        ),
        ty_declension(L, Def, D0)
    ;   nb_current('$ty_bare_decl', BD), BD \== none
    ->  ty_declension(L, BD, D0)
    ;   ty_declension(L, none, D0)
    ).

%% The word W0 of the table, written W: itself, or its linked form when a
%% word of class C2 follows it. Lookup finds W0; reading it runs after W0 is
%% taken back from W, writing before W is made from it.
ty_linked_word(_, _, _, no, W, W, Lookup) :- !, call(Lookup).
%% A link of a kind no ty_linked/5 row names (since 1.175.0) is none, by a
%% clause of its own a language and a kind, made at load (ty_feats_make/1),
%% so a language with rows pays nothing: English has rows of a noun before
%% the possessed alone, and each adjective asked the rows, a findall and a
%% sort (each language's bench 190 000 to 380 000 inferences, Persian's
%% none).
ty_linked_word(L, C1, C2, yes, W0, W, Lookup) :-
    (   nonvar(W)
    ->  ty_unlinked(L, C1, C2, W, W0), call(Lookup), ty_link_form(L, C1, C2, W0, W1), W1 == W
    ;   call(Lookup), ty_link_form(L, C1, C2, W0, W)
    ).

%% The linked form: the longest ending a ty_linked/5 row names, replaced;
%% a word no row fits is unchanged (the ezafe is not written after a
%% consonant).
ty_link_form(L, C1, C2, W0, W) :-
    findall(Len-(From-To), ( ty_linked(L, C1, C2, From, To),
                             atom_concat(_, From, W0),
                             atom_length(From, Len) ), Fits),
    (   Fits == []
    ->  W = W0
    ;   keysort(Fits, Sorted), last(Sorted, _-(From-To)),
        atom_concat(Stem, From, W0), atom_concat(Stem, To, W)
    ).

ty_unlinked(_, _, _, W, W).
ty_unlinked(L, C1, C2, W, W0) :-
    ty_linked(L, C1, C2, From, To),
    atom_concat(Stem, To, W),
    atom_concat(Stem, From, W0),
    W0 \== W.

%% The word W of class C1 stands for: itself, or a word any linked form
%% of which it is (before an adjective, before a relative clause).
ty_base_word(_, _, W, W).
ty_base_word(L, C1, W, W0) :-
    member(C2, [a, r]),
    ty_unlinked(L, C1, C2, W, W0),
    W0 \== W.

ty_np_ok(L, NP, Det, Noun, Rows, Anim, Next) :-
    (   ty_np_agrees(L, NP, Det, Noun, Rows, Anim, Next)
    *-> true
    ;   nb_current('$ty_lenient', yes),
        ty_np_faults(L, NP, Det, Noun, Rows, Anim, Next)
    ).

%% The article's own rows give the definiteness (since 1.63.0: asked of
%% each of the eleven values, a reading cost the benchmark 16 % to 49 % more).
ty_np_agrees(L, np(M, N, Def, As), Det, noun(G, Anim), Rows, Anim, Next) :-
    forall(member(adj(RG, RN), Rows), ( ty_fits(RG, G), ty_fits(RN, N) )),
    (   Det = art(W)
    ->  (   '$ty_artk'(L)
        ->  ( nonvar(Def) -> true ; ty_art_defs(L, W, Ds), member(Def, Ds) ),
            once(ty_article_fits(L, Def, G, N, W))
        ;   ty_article(L, Def, AG, AN, W), ty_fits(AG, G), ty_fits(AN, N)
        )
    ;   member(Def, [def, indef, mass]),
        ( Def == mass -> N == sg, \+ ty_definite_like(L, mass, _), ty_mass_ok(L, M, As) ; true ),
        (   Next == none
        ->  (   Def == def, nonvar(M), '$ty_bare'(L, M) -> true ; \+ ty_article_fits(L, Def, G, N, _) )
        ;   Next = bare(_)
        ->  Def == def
        ;   Next == r, ty_relative_bare(L, Def)
        ->  true
        ;   \+ ty_article_fits(L, Def, G, N, _)
        )
    ).

%% A NOUN OF A TOPIC THE LANGUAGE WRITES WITH NO ARTICLE (ty_bare_topic/2:
%% the months in English, Spanish, Italian and French): a definite phrase
%% of it has none (`in March', `en marzo', `a marzo'), where German keeps
%% its article (`im März'). `$ty_bare'/2 holds the meanings, made at load.

%% In a repair: an adjective or an article that does not agree, and a noun
%% phrase with no article where it needs one, are each a fault; the
%% article keeps its own definiteness.
ty_np_faults(L, np(_, N, Def, _), Det, noun(G, Anim), Rows, Anim, Next) :-
    ty_values(definiteness, Defs), member(Def, Defs),
    (   forall(member(adj(RG, RN), Rows), ( ty_fits(RG, G), ty_fits(RN, N) ))
    ->  true
    ;   ty_fault(agreement(adjective))
    ),
    (   Det = art(W)
    ->  once(ty_article(L, Def, _, _, W)),
        (   ty_article_fits(L, Def, G, N, W)
        ->  true
        ;   ty_fault(agreement(article, W))
        )
    ;   memberchk(Def, [def, indef, mass]),
        (   (   ty_next_bare(Next), Def == def
            ;   Next == r, ty_relative_bare(L, Def)
            ;   \+ ty_article_fits(L, Def, G, N, _)
            )
        ->  true
        ;   ty_fault(article(missing))
        )
    ).

ty_fits(any, _) :- !.
ty_fits(X, X).

%% A tense a row's tense fits: any of the tenses where the row says any.
%% A rule of any tense fits a passive's too (since 1.101.0: Spanish `no fue
%% visto').
ty_tense_fit(T0, T) :-
    (   T0 == any
    ->  (   nonvar(T), T = pass(T1) -> ty_values(tense, Ts), memberchk(T1, Ts)
        ;   nonvar(T) -> ty_values(tense, Ts), memberchk(T, Ts)
        ;   ty_values(tense, Ts), member(T, Ts)
        )
    ;   T = T0
    ).

%% ---- the word tables from corpus/vocabulary ---------------------------------------
%%
%% A vocabulary file is lesson lines of a few fixed shapes, read here by
%% their shape and not by the grammar, so 160 000 lines take seconds:
%%
%%     The masculine noun "perro" means "dog".      (feminine, or no gender)
%%     The feminine adjective "negra" means "black".
%%     The verb "ve" means "sees".                  (the third person)
%%     "perros" is the plural of "perro".           (a verb's too: "ven")
%%     "vio" is the past of "ve".                   ("vieron" of "ven")
%%     "perro" is animate.   "niño" is a person.   "casa" is feminine.
%%
%% Only complete entries are written, and only single words; a row the hand
%% template has already (its meaning and its word) is not written again.
%%
%% A FORM BELONGS TO THE CLASS OF THE ENTRY ITS LINE FOLLOWS. The file puts
%% each entry's forms right after it, and one spelling can be two words:
%% `fría' is an adjective whose plural is `frías', and a form of `freír'
%% whose plural is `frían'. So a form line is kept with the class of the
%% last entry line (tyi_form(Kind, Form, Of, Class)), and a noun's plural is
%% asked of the nouns' blocks alone. A name's line starts no block: the English
%% pasts stand alone, some after a name (`"broadcast" is the past of
%% "broadcasts"' after `copenaghen'), and the block they fall in is
%% the verbs' one the English import asks.

:- dynamic tyi_every/1.
:- dynamic tyi_entry/4, tyi_form/4, tyi_lex/3, tyi_animate/1, tyi_gender/2, tyi_count/2,
           tyi_hand/1, tyi_class/2, tyi_name/1, tyi_class_word/4, tyi_person/1,
           tyi_sense/2, tyi_sense_word/4, tyi_vbase/2, tyi_pname/3.

typology_import(Name) :-
    must_be(atom, Name),
    ty_dir(Dir),
    (   Name == template
    ->  atomic_list_concat([Dir, '/templates/template.pl'], File)
    ;   atomic_list_concat([Dir, '/templates/', Name, '-words.pl'], File)
    ),
    typology_import(Name, File).

%% The hand template's rows are READ from its file, not asked of the
%% knowledge base, so what is loaded (a words file, an earlier import)
%% changes nothing in what is written.
%% The name template is the blank template, written as typology_template(xx)
%% writes it.
typology_import(template, File) :- !,
    with_output_to(codes(Codes), typology_template(xx)),
    write_file_from_codes(File, Codes),
    format("template: the blank template into ~w~n", [File]).
typology_import(Name, File) :-
    must_be(atom, Name),
    ty_import_reset,
    ty_hand_rows(Name, Hand),
    forall(member(H, Hand), assertz(tyi_hand(H))),
    ty_import_senses,
    (   Name == english
    ->  findall(V, ( member(Src, [spanish, italian]), ty_vocabulary_file(Src, V) ), Vs),
        Vs \== [],
        forall(member(V, Vs), ty_read_vocabulary(V)),
        ty_read_lexicon(english),
        ty_read_names(english),
        findall(R, ty_english_row(R), Rows0)
    ;   Name == topics
    ->  findall(Src-V, ( member(Src, [spanish, italian]), ty_vocabulary_file(Src, V) ), Vs),
        Vs \== [],
        forall(member(Src-V, Vs),
               ( ty_sense_words(Src), ty_read_vocabulary(V), ty_keep_class_words(Src),
                 ty_import_reset_words )),
        findall(R, ty_topic_row(R), Rows0)
    ;   ty_vocabulary_file(Name, V),
        ty_read_vocabulary(V),
        findall(R, ty_import_row(Name, R), Rows00),
        ty_dix_name_rows(Name, NameRows),
        append(Rows00, NameRows, Rows0)
    ),
    ty_dedupe(Rows0, Rows1),
    ty_kind_split(Rows1, Kinds, Rows),
    (   Rows == []
    ->  ( exists_file(File) -> delete_file(File) ; true ),
        format("~w: no rows left for ~w, which is not written~n", [Name, File])
    ;   length(Rows, NRows),
        with_output_to(codes(Codes), ty_write_rows(Name, Rows)),
        write_file_from_codes(File, Codes),
        format("~w: ~w rows into ~w~n", [Name, NRows, File])
    ),
    forall(member(Kind-KRows, Kinds),
           ( ty_kind_file(File, Kind, KFile),
             with_output_to(codes(KCodes), ty_write_kind_rows(Name, Kind, KRows)),
             write_file_from_codes(KFile, KCodes),
             length(KRows, NK),
             format("~w: ~w rows into ~w~n", [Name, NK, KFile]) )),
    forall(tyi_count(What, N), format("  ~w: ~w~n", [What, N])),
    ty_import_reset.

%% The rows once each, in the vocabulary's order: a word's first meaning
%% there is the first it is read as.
ty_dedupe(Rows0, Rows) :-
    findall(R-I, nth1(I, Rows0, R), Pairs0),
    msort(Pairs0, Pairs1),
    ty_first_of_each(Pairs1, Firsts),
    findall(I-R, member(R-I, Firsts), ByPlace0),
    keysort(ByPlace0, ByPlace),
    findall(R, member(_-R, ByPlace), Rows).

ty_first_of_each([], []).
ty_first_of_each([R-I|Ps], [R-I|Fs]) :-
    ty_skip_same(R, Ps, Rest),
    ty_first_of_each(Rest, Fs).

ty_skip_same(R, [R1-_|Ps], Rest) :- R1 == R, !, ty_skip_same(R, Ps, Rest).
ty_skip_same(_, Ps, Ps).

ty_dir(Dir) :-
    absolute_file_name(library(reasoning/typology), F, [file_type(prolog), access(read)]),
    file_directory_name(F, Dir).

ty_vocabulary_file(Name, File) :-
    atomic_list_concat(['corpus/vocabulary/', Name, '.txt'], Rel),
    catch(absolute_file_name(library(reasoning/Rel), File, [access(read)]), _, fail).

ty_hand_rows(Name, Rows) :-
    ty_file(Name, File),
    use_module(library(stream)),
    setup_call_cleanup(open(File, read, S), ty_read_terms(S, Rows), close(S)).

ty_read_terms(S, Ts) :-
    read_term(S, T, []),
    (   T == end_of_file -> Ts = [] ; Ts = [T|Ts1], ty_read_terms(S, Ts1) ).

ty_import_reset :-
    ty_import_reset_words,
    retractall(tyi_lex(_, _, _)), retractall(tyi_every(_)), retractall(tyi_pname(_, _, _)),
    retractall(tyi_class_word(_, _, _, _)),
    retractall(tyi_count(_, _)), retractall(tyi_hand(_)),
    retractall(tyi_sense(_, _)), retractall(tyi_sense_word(_, _, _, _)).

%% What one vocabulary's lines say: the topic import reads each vocabulary
%% in turn and keeps only its class words between them.
ty_import_reset_words :-
    retractall(tyi_entry(_, _, _, _)), retractall(tyi_form(_, _, _, _)),
    retractall(tyi_animate(_)), retractall(tyi_gender(_, _)),
    retractall(tyi_class(_, _)), retractall(tyi_name(_)), retractall(tyi_person(_)),
    retractall(tyi_vbase(_, _)).

ty_count(What) :-
    (   retract(tyi_count(What, N0)) -> N is N0 + 1 ; N = 1 ),
    assertz(tyi_count(What, N)).

ty_read_vocabulary(File) :-
    read_file_to_codes(File, Codes),
    split_string(Codes, "\n", "", Lines),
    nb_setval('$ty_block', none),
    forall(member(S, Lines), ( atom_string(Line, S), ty_vocabulary_line(Line) )).

ty_vocabulary_line(Line) :-
    atomic_list_concat(Parts, '"', Line),
    (   Parts = [Head, W, ' means ', M, '.'], ty_entry_head(Head, Class, G)
    ->  assertz(tyi_entry(Class, G, W, M)),
        nb_setval('$ty_block', Class)
    ;   Parts = ['', A, Rel, B, '.'], ty_form_relation(Rel, Kind)
    ->  nb_getval('$ty_block', Class),
        assertz(tyi_form(Kind, A, B, Class))
    ;   Parts = ['The name ', W, ' means ', _, '.']
    ->  assertz(tyi_name(W))
    ;   Parts = ['', W, Says], ty_says(Says, Fact, W)
    ->  assertz(Fact)
    ;   Parts = ['', W, Says], ty_class_says(Says, C)
    ->  assertz(tyi_class(W, C))
    ;   true
    ).

ty_entry_head('The masculine noun ', noun, m).
ty_entry_head('The feminine noun ', noun, f).
ty_entry_head('The noun ', noun, none).
ty_entry_head('The masculine adjective ', adjective, m).
ty_entry_head('The feminine adjective ', adjective, f).
ty_entry_head('The adjective ', adjective, none).
ty_entry_head('The verb ', verb, none).

ty_form_relation(' is the plural of ', plural).
ty_form_relation(' is the past of ', past).
ty_form_relation(' is the first person of ', first).
ty_form_relation(' is the second person of ', second).
ty_form_relation(' is the participle of ', participle).
ty_form_relation(' is the infinitive of ', infinitive).
ty_form_relation(' is the future of ', future).
ty_form_relation(' is the imperfect of ', imperfect).
ty_form_relation(' is the conditional of ', conditional).

ty_says(' is animate.', tyi_animate(W), W).
ty_says(' is a person.', tyi_person(W), W).
ty_says(' is feminine.', tyi_gender(W, f), W).
ty_says(' is not feminine.', tyi_gender(W, m), W).

%% `"sábado" is a time.': the word's class.
ty_class_says(Says, C) :-
    (   atom_concat(' is a ', Rest, Says) -> true ; atom_concat(' is an ', Rest, Says) ),
    atom_concat(C, '.', Rest),
    ty_single(C).

%% The senses of their own (templates/topics.pl's ty_meaning_sense/2,
%% read from the file as the hand rows are), and the words of a
%% vocabulary's hand template that have one.
ty_import_senses :-
    (   catch(ty_hand_rows(topics, Rows), _, Rows = [])
    ->  forall(member(ty_meaning_sense(S, M), Rows), assertz(tyi_sense(S, M)))
    ;   true
    ).

ty_sense_words(Src) :-
    (   catch(ty_hand_rows(Src, Rows), _, Rows = [])
    ->  forall(( member(ty_noun(Src, S, _, _, W, _), Rows), tyi_sense(S, M) ),
               assertz(tyi_sense_word(Src, W, M, S)))
    ;   true
    ).

%% THE TOPICS A CLASS GIVES its words' meanings: the class, and a wider
%% topic. A class not here (person, group, name) says how a word is used,
%% not what it is about.
ty_class_topics(time, [time]).
ty_class_topics(month, [month, time]).
ty_class_topics(measure, [measure]).
ty_class_topics(institution, [institution]).
ty_class_topics(street, [street, place]).
ty_class_topics(city, [city, place]).
ty_class_topics(country, [country, place]).
ty_class_topics(region, [region, place]).
ty_class_topics(continent, [continent, place]).

%% A class word of one vocabulary, with its noun meanings in the
%% vocabulary's order (tyi_class_word(Vocabulary, Word, Class, Meanings)).
%% A meaning a hand template gives the word a sense of its own for is that
%% sense (tyi_sense_word/4: `marzo' is march_month).
%% A word that is also a name is the name's (`mosca' is a city as Moscow,
%% and its noun is a fly), and a name is no meaning of the IR.
ty_keep_class_words(Src) :-
    forall(( tyi_class(W, C), ty_class_topics(C, _) ),
           (   tyi_name(W) -> ty_count(class_word_that_is_a_name)
           ;   findall(M, ( tyi_entry(noun, _, W, M0), ty_single(M0),
                            ( tyi_sense_word(Src, W, M0, S) -> M = S ; M = M0 ) ), Ms0),
               ty_first_each(Ms0, Ms),
               (   Ms == [] -> ty_count(class_word_with_no_noun)
               ;   assertz(tyi_class_word(Src, W, C, Ms))
               )
           )).

ty_first_each([], []).
ty_first_each([X|Xs], [X|Ys]) :-
    exclude(==(X), Xs, Xs1),
    ty_first_each(Xs1, Ys).

%% A word of one noun meaning gives the meaning its class's topics. A word
%% of several gives the first that another word of the class gives too, in
%% either vocabulary (`volta', a time and a vault, gives the time `vez'
%% gives), and none where no other word gives one (`metro', a metre and a
%% subway). A meaning is its own topic already, so `month' is no
%% row of the month's.
ty_topic_row(ty_topic(M, T)) :-
    tyi_class_word(Src, W, C, Ms),
    (   Ms = [M] -> true
    ;   member(M, Ms), ty_class_shared(Src-W, C, M) -> true
    ;   ty_count(class_word_of_several_meanings), fail
    ),
    ty_class_topics(C, Ts),
    member(T, Ts),
    T \== M,
    (   tyi_hand(ty_topic(M, T)) -> ty_count(topic_in_the_hand_table), fail ; true ).

ty_class_shared(Src-W, C, M) :-
    tyi_class_word(Src1, W1, C, Ms1),
    Src1-W1 \== Src-W,
    memberchk(M, Ms1), !.

ty_single(W) :- \+ sub_atom(W, _, _, _, ' ').

%% A word's animacy as the vocabulary says it: a person (`"niño" is a
%% person.'), animate (`"perro" is animate.'), or unknown.
ty_word_animacy(W, Anim) :-
    (   tyi_person(W) -> Anim = person
    ;   tyi_animate(W) -> Anim = animate
    ;   Anim = unknown
    ).

ty_once_form(Kind, Class, Of, Form) :- once(( tyi_form(Kind, Form, Of, Class), ty_single(Form) )).

%% The rows of a language that has a vocabulary.
ty_import_row(L, ty_noun(L, M, G, Anim, W, P)) :-
    tyi_entry(noun, G0, W, M),
    (   ty_single(W), ty_single(M) -> true ; ty_count(noun_not_a_single_word), fail ),
    (   tyi_hand(ty_noun(L, S, _, _, W, _)), tyi_sense(S, M)
    ->  ty_count(noun_with_a_sense_of_its_own), fail
    ;   true
    ),
    (   G0 \== none -> G = G0
    ;   once(tyi_gender(W, G)) -> true
    ;   ty_count(noun_with_no_gender), fail
    ),
    (   ty_once_form(plural, noun, W, P) -> true ; ty_count(noun_with_no_plural), fail ),
    ty_word_animacy(W, Anim),
    (   tyi_hand(ty_noun(L, M, _, _, W, _)) -> ty_count(noun_in_the_hand_template), fail ; true ).
ty_import_row(L, ty_adjective(L, M, G, N, W)) :-
    setof(M0, G0^W0^tyi_entry(adjective, G0, W0, M0), Ms),
    member(M, Ms),
    ty_single(M),
    findall(R, ty_adjective_form(M, R), Forms),
    (   ty_adjective_complete(Forms) -> true ; ty_count(adjective_meaning_incomplete), fail ),
    member(form(G, N, W), Forms),
    \+ tyi_hand(ty_adjective(L, M, _, _, W)).
ty_import_row(L, ty_verb(L, B, T, N, pos, [W])) :-
    tyi_entry(verb, _, W3, M3),
    (   ty_single(W3), ty_single(M3) -> true ; ty_count(verb_not_a_single_word), fail ),
    (   ty_once_form(plural, verb, W3, W3p), ty_once_form(past, verb, W3, Wp),
        ty_once_form(past, verb, W3p, Wpp)
    ->  true
    ;   ty_count(verb_with_a_form_missing), fail
    ),
    reason_base(M3, B),
    (   tyi_hand(ty_verb(L, B, present, sg, pos, [W3])) -> ty_count(verb_in_the_hand_template), fail ; true ),
    (   ty_copula_word(L, W3) -> ty_count(verb_that_is_a_copula_word), fail ; true ),
    member(T-N0-W0, [present-sg-W3, present-pl-W3p, past-sg-Wp, past-pl-Wpp]),
    ty_person_rows(N0, W0, N, W).

%% A verb's infinitive, as the vocabulary states it (since 1.97.0: `"ver"
%% is the infinitive of "ve"'), the form an infinitive's clause takes.
ty_import_row(L, ty_verb(L, B, infinitive, sg, pos, [I])) :-
    ty_import_verb(L, W3, _, B),
    \+ tyi_hand(ty_verb(L, B, infinitive, _, _, _)),
    (   ty_once_form(infinitive, verb, W3, I) -> true ; ty_count(verb_with_no_infinitive), fail ).
%% A verb's participle, as the vocabulary states it (`"visto" is the
%% participle of "ve"').
ty_import_row(L, ty_participle(L, B, P)) :-
    ty_import_verb(L, W3, _, B),
    \+ tyi_hand(ty_participle(L, B, _)),
    (   ty_once_form(participle, verb, W3, P) -> true ; ty_count(verb_with_no_participle), fail ).
%% A verb's future: the singular and the plural the vocabulary states
%% (`"nacerá" is the future of "nace"'), the other persons on the stem of
%% the singular (the template's ending future(sg) taken off); else on the
%% stem the template's ending future_stem makes of the infinitive (Spanish
%% `ver', `tener' `tendr'; Italian `parlare' `parler'), each person's
%% ending future(N) after it.
ty_import_row(L, ty_verb(L, B, future, N, pos, [F])) :-
    ty_import_verb(L, W3, W3p, B),
    \+ tyi_hand(ty_verb(L, B, future, _, _, _)),
    (   ty_future_stem(L, W3, Stem) -> true ; ty_count(verb_with_no_future), fail ),
    member(N, [sg, pl, sg(1), sg(2), pl(1), pl(2)]),
    (   N == sg, ty_once_form(future, verb, W3, F0) -> F = F0
    ;   N == pl, ty_once_form(future, verb, W3p, F0) -> F = F0
    ;   ty_apply_ending(L, future(N), Stem, F)
    ).

%% A verb's imperfect and conditional, where the template gives endings
%% for them: the singular and the plural the vocabulary states (`"veía" is
%% the imperfect of "ve"'), else the imperfect's singular made of the
%% infinitive by the template's ending imperfect (Spanish `ar' `aba',
%% Italian `are' `ava') and its plural of the singular, the conditional's
%% on the future's stem; a first or second person the vocabulary states of
%% the third (`"ibas" is the second person of "iba"'), else the template's
%% ending of the person, on the singular (the imperfect: Italian `vedeva'
%% `vedevo') or on the stem (the conditional: `vedr' `vedrei').
ty_import_row(L, ty_verb(L, B, imperfect, N, pos, [F])) :-
    once(tyi_hand(ty_ending(L, imperfect, _, _))),
    ty_import_verb(L, W3, W3p, B),
    \+ tyi_hand(ty_verb(L, B, imperfect, _, _, _)),
    (   ty_imperfect_sg(L, W3, I3) -> true ; ty_count(verb_with_no_imperfect), fail ),
    (   ty_once_form(imperfect, verb, W3p, I3p0) -> I3p = I3p0
    ;   ty_apply_ending(L, imperfect(pl), I3, I3p)
    ),
    member(N, [sg, pl, sg(1), sg(2), pl(1), pl(2)]),
    ty_tense_person(L, imperfect, N, I3, I3p, I3, F).
ty_import_row(L, ty_verb(L, B, conditional, N, pos, [F])) :-
    once(tyi_hand(ty_ending(L, conditional(_), _, _))),
    ty_import_verb(L, W3, W3p, B),
    \+ tyi_hand(ty_verb(L, B, conditional, _, _, _)),
    (   ty_future_stem(L, W3, Stem) -> true ; ty_count(verb_with_no_conditional), fail ),
    (   ty_once_form(conditional, verb, W3, C30) -> C3 = C30
    ;   ty_apply_ending(L, conditional(sg), Stem, C3)
    ),
    (   ty_once_form(conditional, verb, W3p, C3p0) -> C3p = C3p0
    ;   ty_apply_ending(L, conditional(pl), Stem, C3p)
    ),
    member(N, [sg, pl, sg(1), sg(2), pl(1), pl(2)]),
    ty_tense_person(L, conditional, N, C3, C3p, Stem, F).

ty_imperfect_sg(L, W3, I3) :-
    (   ty_once_form(imperfect, verb, W3, I0) -> I3 = I0
    ;   ty_once_form(infinitive, verb, W3, Inf),
        ty_apply_ending(L, imperfect, Inf, I3)
    ).

%% A person's form of a tense: the third persons as given; a first or a
%% second the vocabulary states of the third (sg(P) of the singular, pl(P)
%% of the plural), else the ending Tense(N) on Base.
ty_tense_person(_, _, sg, F3, _, _, F3).
ty_tense_person(_, _, pl, _, F3p, _, F3p).
ty_tense_person(L, T, N, F3, F3p, Base, F) :-
    N =.. [N0, P], integer(P),
    ( P =:= 1 -> Kind = first ; Kind = second ),
    ( N0 == sg -> W = F3 ; W = F3p ),
    (   ty_once_form(Kind, verb, W, F0) -> F = F0
    ;   Feature =.. [T, N], ty_apply_ending(L, Feature, Base, F)
    ).

%% A verb the import writes the rows of (the conditions of its ty_verb/6
%% rows, above, with nothing counted).
ty_import_verb(L, W3, W3p, B) :-
    tyi_entry(verb, _, W3, M3),
    ty_single(W3), ty_single(M3),
    ty_once_form(plural, verb, W3, W3p),
    ty_once_form(past, verb, W3, _),
    ty_once_form(past, verb, W3p, _),
    reason_base(M3, B),
    \+ tyi_hand(ty_verb(L, B, present, sg, pos, [W3])),
    \+ ty_copula_word(L, W3).

ty_future_stem(L, W3, Stem) :-
    (   ty_once_form(future, verb, W3, F3),
        tyi_hand(ty_ending(L, future(sg), '', E)),
        atom_concat(Stem, E, F3)
    ->  true
    ;   ty_once_form(infinitive, verb, W3, Inf),
        once(tyi_hand(ty_ending(L, future_stem, _, _))),
        ty_apply_ending(L, future_stem, Inf, Stem)
    ).

%% A third person's form and the first and second persons the vocabulary
%% gives of it (`"veo" is the first person of "ve"'): sg(1) and sg(2) of a
%% singular, pl(1) and pl(2) of a plural.
ty_person_rows(N, W, N, W).
ty_person_rows(N0, W0, N, W) :-
    member(Kind-P, [first-1, second-2]),
    ty_once_form(Kind, verb, W0, W),
    N =.. [N0, P].
%% A copula's word is the copula, never a verb: the vocabularies list `es'
%% (`is'), `está' and `è' as verbs, and as verbs they read `el perro es en
%% la casa', where the copula's own rows choose `está'. A row of one
%% positive word is the copula; the words of a row of several (English
%% `has been') are not (English `have' is a verb).
ty_copula_word(L, W) :-
    tyi_hand(ty_copula(L, _, _, _, pos, [W])), !.

%% An adjective's forms: a word with no gender stands for both, and each
%% word needs its plural.
ty_adjective_form(M, form(G, N, W)) :-
    tyi_entry(adjective, G0, W0, M),
    ty_single(W0),
    ty_once_form(plural, adjective, W0, P),
    ( G0 == none -> G = any ; G = G0 ),
    member(N-W, [sg-W0, pl-P]).

ty_adjective_complete(Forms) :-
    forall(( member(G, [m, f]), member(N, [sg, pl]) ),
           ( member(form(G1, N, _), Forms), ( G1 == any ; G1 == G ) )).

%% English: a row for every meaning the vocabularies give, its forms by the
%% reason library (the base of a third person) and by the English
%% template's endings, and a past the vocabulary states where it states one
%% (`"saw" is the past of "sees"').
%% An English noun is put in the template's first class (ty_noun_class/3),
%% unless the hand template has it (a noun of a class, or an irregular one).
ty_english_row(ty_name(english, N, N, G, A)) :- tyi_pname(N, G, A).
ty_english_row(ty_noun_in(english, M, none, Anim, M, C)) :-
    once(tyi_hand(ty_noun_class(english, _, _))),
    ty_english_nouns(Ms),
    member(M, Ms),
    ty_single(M),
    \+ tyi_hand(ty_noun(english, M, _, _, _, _)),
    \+ tyi_hand(ty_noun_in(english, M, _, _, _, _)),
    ty_english_animacy(M, Anim),
    ty_english_noun_class(M, C).
%% An English adjective is one fact, its word its meaning (an English
%% adjective has one form): the vocabularies' meanings and lexicon/'s
%% (since 1.58.0), unless the hand template has it.
ty_english_row(ty_adjective(english, M, any, any, M)) :-
    setof(M0, G^W^A^( tyi_entry(adjective, G, W, M0) ; tyi_lex(adjective, M0, A) ), Ms),
    member(M, Ms),
    ty_single(M),
    \+ tyi_hand(ty_possessive_alone(english, [M], _)),
    \+ tyi_hand(ty_adjective(english, M, _, _, _)).
%% A WORD WordNet writes only with a capital (since 1.92.0: lexicon/capital.txt,
%% `American', `Guyanese', `Gallic') is a ty_capital/3 row where a table of
%% the import has its word, so it is read from its capital and written with
%% it (`The Guyanese capital.'), the first word of a sentence too; unless
%% the hand template has a row of it or names it a word of grammar, or it
%% is a name too (`Julian', `Norman', `Burundi': a capital row lowers the
%% word wherever it stands, and the name would be read no more), or the
%% vocabularies' meaning as written (`Neapolitan', `Corsican': Italian's
%% and Spanish's words are of that meaning, not of neapolitan).
ty_english_row(ty_capital(english, W, C)) :-
    ( ty_lexicon_file(capital, F) -> ty_lexicon_lines(F, Cs) ; Cs = [] ),
    ( tyi_hand(ty_closed(english, Closed)) -> true ; Closed = [] ),
    member(C, Cs),
    downcase_atom(C, W),
    \+ memberchk(W, Closed),
    \+ tyi_pname(C, _, _),
    \+ tyi_entry(_, _, _, C),
    once(( tyi_lex(_, W, _) ; tyi_entry(_, _, W, _) )),
    \+ tyi_hand(ty_capital(english, W, _)).
%% A VERB OF A VERB AND A PARTICLE (since 1.94.0: lexicon/phrasal.txt,
%% WordNet's throw_out, set_up) is a ty_phrasal/5 row where its verb is one
%% of the import's, a regular verb or the hand template's irregular one,
%% unless the hand template has a row of it. Since 1.197.0 a lemma of three
%% words is a verb and a particle of two (`get_rid_of': get, rid_of).
ty_english_row(ty_phrasal(english, M, B, P, K)) :-
    ( ty_lexicon_file(phrasal, F) -> ty_lexicon_lines(F, Ls) ; Ls = [] ),
    ty_english_verbs(Bs0), sort(Bs0, Bs),
    member(Line, Ls),
    atomic_list_concat([M, K], ' ', Line),
    atomic_list_concat([B|Ps], '_', M), Ps \== [],
    atomic_list_concat(Ps, '_', P),
    (   ord_memberchk(B, Bs) -> true ; tyi_hand(ty_irregular_verb(english, B, _, _, _)) ),
    \+ tyi_hand(ty_phrasal(english, M, _, _, _)).
%% An English adverb is one fact, its word its meaning: lexicon/'s (the
%% vocabularies state none), unless the hand template has it (since 1.58.0).
ty_english_row(ty_adverb(english, M, M)) :-
    setof(M0, A^tyi_lex(adverb, M0, A), Ms),
    member(M, Ms),
    ty_single(M),
    \+ tyi_hand(ty_adverb(english, M, _)),
    \+ tyi_hand(ty_adverb(english, _, M)).
%% An English verb is put in its class (ty_class_pick/4), unless the hand
%% template has it; a past a vocabulary states that its class does not make
%% is counted (an irregular verb the hand template lacks).
ty_english_row(ty_verb_in(english, B, B, C)) :-
    once(tyi_hand(ty_conjugation(english, _, _))),
    ty_verb_bases,
    ty_english_verbs(Bs),
    member(B, Bs),
    ty_single(B),
    B \== be,
    \+ tyi_hand(ty_verb_in(english, B, _, _)),
    \+ tyi_hand(ty_irregular_verb(english, B, _, _, _)),
    \+ ( tyi_vbase(B, M3), ty_copula_word(english, M3) ),
    ty_class_pick(english, verb, B, C),
    (   tyi_vbase(B, M3), tyi_form(past, P0, M3, verb),
        \+ tyi_entry(verb, _, M3, _),
        tyi_hand(ty_conjugation(english, C, Ps)), ty_verb_part(past(sg), Ps, [], B, P, 0), P \== P0
    ->  ty_count(english_past_unlike_its_class)
    ;   true
    ).

%% THE WORDS OF lexicon/ (the English import): each word of the files a
%% kind reads, of letters a to z alone, as tyi_lex(Kind, Word, Animacy),
%% once, the first file's; a word of grammar the template names
%% (ty_closed/2) is none. class.txt is the persons; the verbs are known_verb,
%% vt, vi and vpp; the adjectives known_adj and adj, the adverbs
%% known_adverb and adverb (since 1.58.0). Since 1.123.0, after them, every
%% noun, verb and adverb WordNet's index names (every_noun, every_verb,
%% every_adverb: `lexicon/build.pl -- --every'), and since 1.124.0 every
%% adjective (every_adjective) and words of any length (unsympathetic), of
%% a word no file before
%% them and no vocabulary has (tyi_every/1 marks the words they gave): a
%% word with no class takes WordNet's, and a known word no rare one (`see'
%% is no noun, `small' no adverb, `mouse' no verb: each of the three cost
%% the round trips a fifth more inferences).
ty_read_lexicon(L) :-
    ( tyi_hand(ty_closed(L, Closed)) -> true ; Closed = [] ),
    forall(member(Kind-Base-Anim, [noun-class-person, noun-known_noun-unknown, noun-noun-unknown,
                                   noun-unit-unknown, verb-known_verb-unknown,
                                   verb-vt-unknown, verb-vi-unknown, verb-vpp-unknown,
                                   adjective-known_adj-unknown, adjective-adj-unknown,
                                   adverb-known_adverb-unknown, adverb-adverb-unknown]),
           ty_read_lexicon_file(Kind, Base, Anim, Closed, plain)),
    forall(member(Kind-Base, [noun-every_noun, verb-every_verb, adjective-every_adjective, adverb-every_adverb]),
           ty_read_lexicon_file(Kind, Base, unknown, Closed, every)).

ty_read_lexicon_file(Kind, Base, Anim, Closed, How) :-
    (   ty_lexicon_file(Base, File)
    ->  read_file_to_codes(File, Codes), atom_codes(Text, Codes),
        atomic_list_concat(Lines, '\n', Text),
        forall(( member(W, Lines), W \== '', ty_az_word(W), \+ memberchk(W, Closed),
                 \+ tyi_lex(Kind, W, _), ty_lexicon_new(How, W) ),
               ( assertz(tyi_lex(Kind, W, Anim)),
                 ( How == every, \+ tyi_every(W) -> assertz(tyi_every(W)) ; true ) ))
    ;   true
    ).

%% A word of an every_* file is taken only where no plain file and no
%% vocabulary has it.
ty_lexicon_new(plain, _).
ty_lexicon_new(every, W) :-
    \+ ( tyi_lex(_, W, _), \+ tyi_every(W) ),
    \+ tyi_entry(_, _, W, _).

ty_lexicon_file(Base, File) :-
    atomic_list_concat(['lexicon/', Base, '.txt'], Rel),
    catch(absolute_file_name(library(reasoning/Rel), File, [access(read)]), _, fail).

%% A lexicon file's word: letters a to z, and since 1.128.0 a hyphen
%% between two letters (WordNet's low-level, self-conscious).
ty_az_word(W) :-
    atom_codes(W, [C|Cs]),
    ty_az_code(C), ty_az_rest(Cs).

ty_az_rest([]).
ty_az_rest([C|Cs]) :- ty_az_code(C), !, ty_az_rest(Cs).
ty_az_rest([0'-, C|Cs]) :- ty_az_code(C), ty_az_rest(Cs).

ty_az_code(C) :- C >= 0'a, C =< 0'z.

%% THE NAMES OF lexicon/ (the English import, since 1.62.0), as
%% tyi_pname(Name, Gender, Animacy): proper.txt's first names, the 1 500
%% female ones first and then the 1 000 male ones, each a person's (a name
%% in both lists, as `Mary' is, takes the gender of the list where it
%% stands higher, none where its places are the same); then place.txt's
%% places, each inanimate with no gender. A name whose lowered word is a word of grammar the template
%% names (ty_closed/2: `Will', `May') is none.
ty_read_names(L) :-
    ( tyi_hand(ty_closed(L, Closed)) -> true ; Closed = [] ),
    ( ty_lexicon_file(proper, F1) -> ty_lexicon_lines(F1, Ns) ; Ns = [] ),
    (   length(Fem, 1500), append(Fem, Male, Ns) -> true ; Fem = Ns, Male = [] ),
    ty_name_ranks(Fem, FemR), ty_name_ranks(Male, MaleR),
    forall(member(N, Fem), ( ty_name_gender(N, FemR, MaleR, f, m, G), ty_note_name(N, G, person, Closed) )),
    forall(member(N, Male), ( ty_name_gender(N, MaleR, FemR, m, f, G), ty_note_name(N, G, person, Closed) )),
    (   ty_lexicon_file(place, F2)
    ->  ty_lexicon_lines(F2, Ps),
        forall(member(P, Ps), ty_note_name(P, none, inanimate, Closed))
    ;   true
    ),
    forall(( member(Src, [italian, spanish]), ty_dix_path(Src, DF) ),
           ( ty_dix_names(DF, Es),
             forall(( member(e(EN, _, LT, _), Es), ty_dix_kind(LT, A) ),
                    ty_note_name(EN, none, A, Closed)) )).

%% THE NAMES OF APERTIUM'S BILINGUAL DICTIONARIES (corpus/raw/, since
%% 1.62.0): each entry of a proper noun (np) of a person (ant, a surname
%% cog) or a place (loc), as e(English, Written, EnglishTags, OtherTags);
%% an entry the same in both languages (<i>) twice the same. A place's
%% gender is the other side's tag (m, f), a person's none. The Spanish and
%% the Italian import write a row of each: its meaning the English name.
ty_dix_file(spanish, 'corpus/raw/apertium-eng-spa.eng-spa.dix').
ty_dix_file(italian, 'corpus/raw/apertium-eng-ita.eng-ita.dix').

ty_dix_path(L, File) :-
    ty_dix_file(L, Rel),
    catch(absolute_file_name(library(reasoning/Rel), File, [access(read)]), _, fail).

ty_dix_names(File, Es) :-
    read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    findall(E, ( member(Ln, Lines), sub_atom(Ln, _, _, _, 'n="np"'), ty_dix_entry(Ln, E) ), Es).

ty_dix_entry(Ln, e(L, R, LT, RT)) :-
    (   ty_dix_side(Ln, '<l>', '</l>', L, LT), ty_dix_side(Ln, '<r>', '</r>', R, RT) -> true
    ;   ty_dix_side(Ln, '<i>', '</i>', L, LT), R = L, RT = LT
    ),
    sub_atom(LT, _, _, _, 'n="np"').

ty_dix_side(Ln, Open, Close, Word, Tags) :-
    sub_atom(Ln, _, _, A, Open), !,
    sub_atom(Ln, _, A, 0, After),
    sub_atom(After, C, _, _, Close), !,
    sub_atom(After, 0, C, _, Inner),
    sub_atom(Inner, S, _, _, '<s '), !,
    sub_atom(Inner, 0, S, _, W0),
    sub_atom(Inner, S, _, 0, Tags),
    atomic_list_concat(P1, '<b/>', W0), atomic_list_concat(P1, ' ', W1),
    atomic_list_concat(P2, '<b />', W1), atomic_list_concat(P2, ' ', Word),
    Word \== '',
    \+ ( sub_atom(Word, _, 1, _, Ch), memberchk(Ch, ['<', '>', '&', ';', '#']) ).

ty_dix_kind(Tags, A) :-
    (   ( sub_atom(Tags, _, _, _, 'n="ant"') ; sub_atom(Tags, _, _, _, 'n="cog"') ) -> A = person
    ;   sub_atom(Tags, _, _, _, 'n="loc"') -> A = inanimate
    ).

ty_dix_gender(Tags, G) :-
    (   sub_atom(Tags, _, _, _, 'n="m"') -> G = m
    ;   sub_atom(Tags, _, _, _, 'n="f"') -> G = f
    ;   G = none
    ).

ty_dix_name_rows(L, Rows) :-
    ( tyi_hand(ty_closed(L, Closed)) -> true ; Closed = [] ),
    (   ty_dix_path(L, F)
    ->  ty_dix_names(F, Es),
        findall(ty_name(L, EN, W, G, A),
                ( member(e(EN, W, LT, RT), Es),
                  ( ty_dix_kind(RT, A) -> true ; ty_dix_kind(LT, A) ),
                  downcase_atom(W, D), \+ memberchk(D, Closed),
                  ty_dix_gender(RT, G) ), Rows)
    ;   Rows = []
    ).

%% Each name's first place in a list, as an assoc.
ty_name_ranks(Ns, Ranks) :-
    empty_assoc(R0),
    foldl([N, I0-A0, I-A]>>( I is I0 + 1, ( get_assoc(N, A0, _) -> A = A0 ; put_assoc(N, A0, I, A) ) ),
          Ns, 0-R0, _-Ranks).

ty_name_gender(N, Here, Other, G1, G2, G) :-
    get_assoc(N, Here, R1),
    (   get_assoc(N, Other, R2)
    ->  ( R1 < R2 -> G = G1 ; R2 < R1 -> G = G2 ; G = none )
    ;   G = G1
    ).

ty_note_name(N, G, A, Closed) :-
    downcase_atom(N, D),
    (   memberchk(D, Closed) -> true
    ;   tyi_pname(N, _, A) -> true
    ;   assertz(tyi_pname(N, G, A))
    ).

%% A lexicon file's lines, the empty ones and the comments (`#') off.
ty_lexicon_lines(File, Lines) :-
    read_file_to_codes(File, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines0, '\n', Text),
    exclude([W]>>( W == '' ; sub_atom(W, 0, 1, _, '#') ), Lines0, Lines).


%% The class the import puts an item of Kind in: the first ty_class_when/4
%% class whose pattern its word fits, else the kind's first class.
ty_class_pick(L, Kind, Word, Class) :-
    atom_chars(Word, Cs),
    (   tyi_hand(ty_class_when(L, Kind, C, Pat)), ty_letters_fit(L, Pat, Cs)
    ->  Class = C
    ;   ty_kind_first_class(L, Kind, Class)
    ).

ty_kind_first_class(L, noun, C) :- once(tyi_hand(ty_noun_class(L, C, _))).
ty_kind_first_class(L, verb, C) :- once(tyi_hand(ty_conjugation(L, C, _))).

%% A pattern of letter classes (ty_letters/3) and star(Class), zero or more
%% of the class, over the whole word.
ty_letters_fit(_, [], []).
ty_letters_fit(L, [star(K)|Ps], Cs) :- !,
    (   ty_letters_fit(L, Ps, Cs)
    ;   Cs = [C|Cs1], ty_letter_in(L, K, C), ty_letters_fit(L, [star(K)|Ps], Cs1)
    ).
ty_letters_fit(L, [K|Ps], [C|Cs]) :-
    ty_letter_in(L, K, C),
    ty_letters_fit(L, Ps, Cs).

ty_letter_in(L, K, C) :- tyi_hand(ty_letters(L, K, Ls)), memberchk(C, Ls).

%% The base of each verb meaning of the vocabularies, made once as
%% tyi_vbase(Base, Meaning) (`sees' is `see'), so that a verb's row asks it
%% by its base: asked of every meaning for each verb, the English import
%% made 2 450 million inferences where it makes ten million.
ty_verb_bases :-
    (   tyi_vbase(_, _) -> true
    ;   forall(( tyi_entry(verb, _, _, M), \+ tyi_vbase(_, M), once(reason_base(M, B)) ),
               assertz(tyi_vbase(B, M)))
    ).

%% The English verbs: the vocabularies' (their base) and lexicon/'s, each
%% once. A vocabulary's base that lexicon/ has not, where lexicon/ has it
%% with an e after it, is none (since 1.201.0: a meaning `realized' made
%% the verb `realiz' beside `realize', and `The cattle grazed.' read
%% graz; 17 such verbs, `seiz', `squeez', `amaz' among them), where the
%% base ends in z, v, c or ch (`twin' stays, beside `twine').
ty_english_verbs(Bs) :-
    (   setof(B, G^W3^M3^A^( ( tyi_entry(verb, G, W3, M3), ty_single(M3), reason_base(M3, B),
                               \+ ty_e_less_base(B) )
                           ; tyi_lex(verb, B, A) ), Bs0)
    ->  Bs = Bs0
    ;   Bs = []
    ).

ty_e_less_base(B) :-
    (   sub_atom(B, _, 1, 0, C), memberchk(C, [z, v, c]) -> true
    ;   sub_atom(B, _, 2, 0, ch)
    ),
    \+ tyi_lex(verb, B, _),
    atom_concat(B, e, Be), once(tyi_lex(verb, Be, _)).

%% The English nouns: the vocabularies' meanings and lexicon/'s, each once.
ty_english_nouns(Ms) :-
    (   setof(M, G^W^A^( tyi_entry(noun, G, W, M) ; tyi_lex(noun, M, A) ), Ms0) -> Ms = Ms0 ; Ms = [] ).

%% A NOUN OF A WORD AND `man' (since 1.152.0: fireman, policewoman,
%% craftsman, ape-man) is of the hand template's class men where it has
%% one, its plural firemen, else the first class: the word before `man' or
%% `woman', a hyphen or an s after it taken off, is a word of the import of
%% two letters or more (human, German and talisman have none).
ty_english_noun_class(M, men) :-
    tyi_hand(ty_noun_class(english, men, _)),
    (   atom_concat(B0, woman, M) -> true ; atom_concat(B0, man, M) ),
    ( atom_concat(B1, '-', B0) -> true ; B1 = B0 ),
    (   ty_import_word(B1) -> true
    ;   atom_concat(B2, s, B1), ty_import_word(B2)
    ), !.
%% A NOUN OF A WORD AND A NOUN OF THE CLASS ves (since 1.201.0: bookshelf,
%% penknife, housewife, meatloaf) is of that class where the hand
%% template's ty_noun_list(english, ves_compound, Words) row names the
%% noun at its end, its plural bookshelves: the word before it, a hyphen
%% taken off, is a word of the import of two letters or more.
ty_english_noun_class(M, ves) :-
    tyi_hand(ty_noun_list(english, ves_compound, Hs)), is_list(Hs),
    tyi_hand(ty_noun_class(english, ves, _)),
    member(H, Hs), atom_concat(B0, H, M), B0 \== '',
    ( atom_concat(B1, '-', B0) -> true ; B1 = B0 ),
    ty_import_word(B1), !.
ty_english_noun_class(M, C) :- ty_class_pick(english, noun, M, C).

ty_import_word(W) :-
    atom_length(W, N), N >= 2,
    once(( tyi_lex(_, W, _) ; tyi_entry(_, _, _, W)
         ; tyi_hand(ty_noun(english, W, _, _, _, _)) ; tyi_hand(ty_noun_in(english, W, _, _, _, _))
         ; tyi_hand(ty_irregular_verb(english, W, _, _, _)) ; tyi_hand(ty_adjective(english, W, _, _, _)) )).

%% An English noun's animacy: the vocabularies' (a person, animate), else
%% lexicon/'s.
ty_english_animacy(M, Anim) :-
    (   tyi_entry(noun, _, W, M), tyi_person(W) -> Anim = person
    ;   tyi_entry(noun, _, W, M), tyi_animate(W) -> Anim = animate
    ;   tyi_lex(noun, M, A) -> Anim = A
    ;   Anim = unknown
    ).

%% The form the hand template's ending rule makes: the longest From that
%% fits.
ty_apply_ending(L, Feature, Word, Form) :-
    findall(Len-(From-To), ( tyi_hand(ty_ending(L, Feature, From, To)),
                             atom_concat(_, From, Word),
                             atom_length(From, Len) ), Fits),
    keysort(Fits, Sorted),
    last(Sorted, _-(From-To)),
    atom_concat(Stem, From, Word),
    atom_concat(Stem, To, Form).

%% The rows of a kind with a file of its own: a noun of a class
%% (templates/<name>-nouns.pl), a verb of a class (-verbs.pl), and since
%% 1.58.0 an English adjective (-adjectives.pl) and adverb (-adverbs.pl);
%% the rest stay in the words file. An English capital (since 1.92.0) goes
%% with the adjectives, whose words most of them are.
ty_kind_split(Rows, Kinds, Rest) :-
    partition([R]>>( R = ty_noun_in(_, _, _, _, _, _) ), Rows, Nouns, Rest1),
    partition([R]>>( R = ty_verb_in(_, _, _, _) ; R = ty_phrasal(english, _, _, _, _) ), Rest1, Verbs, Rest2),
    partition([R]>>( R = ty_adjective(english, _, _, _, _) ; R = ty_capital(english, _, _) ), Rest2, Adjectives, Rest3),
    partition([R]>>( R = ty_adverb(english, _, _) ), Rest3, Adverbs, Rest4),
    partition([R]>>( R = ty_name(_, _, _, _, _) ), Rest4, Names, Rest),
    findall(K-Rs, ( member(K-Rs, [nouns-Nouns, verbs-Verbs, adjectives-Adjectives, adverbs-Adverbs,
                                  names-Names]),
                    Rs \== [] ), Kinds).

ty_kind_file(File, Kind, KFile) :-
    atom_concat(Base, '-words.pl', File),
    atomic_list_concat([Base, '-', Kind, '.pl'], KFile).

ty_write_kind_rows(L, Kind, Rows) :-
    format("%% templates/~w-~w.pl -- GENERATED by typology_import(~w) from~n", [L, Kind, L]),
    format("%% corpus/vocabulary/ and lexicon/: one fact a regular item. Do not~n", []),
    format("%% edit: a class and an irregular item are templates/~w.pl's; import again.~n~n", [L]),
    forall(member(R, Rows), portray_clause(R)).

ty_write_rows(L, Rows) :-
    format("%% templates/~w-words.pl -- GENERATED by typology_import(~w) from~n", [L, L]),
    format("%% corpus/vocabulary/. Do not edit: edit templates/~w.pl, whose rows~n", [L]),
    format("%% win, and import again.~n~n", []),
    forall(member(R, Rows), portray_clause(R)).
