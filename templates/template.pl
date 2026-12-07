%% The blank template of the language `xx': every slot of
%% library(reasoning/typology), and every choice. typology_template/1
%% writes it from typology.pl; templates/template.pl is the one of `xx',
%% written by typology_import(template). Do not edit that file: change
%% typology.pl and import again.
%%
%% TO MAKE A LANGUAGE: copy it to templates/<name>.pl, with the name for
%% each `xx' (or ask typology_template(<name>) for the same text in the
%% name). Then, slot by slot:
%%
%%   - a row of code is a choice: keep it where the language uses it,
%%     delete it where the language does not;
%%   - a row in a comment is a shape: write a row of it for each word or
%%     form the language has, as the example after it (another
%%     language's row) shows. A slot the language does not need gets
%%     no row.
%%
%% typology_import(<name>) writes the word tables from
%% corpus/vocabulary/<name>.txt, typology_load(<name>) reads the
%% template, and typology_check(<name>, Missing) names what is still
%% missing.

%% ==== the orders of the levels ====

%%     ty_order(L, Level, Order)       an order of a level's parts the
%%                                     language uses; the first is written
%%   (keep the orders it uses; the first kept is the one written)
%% clause: s, v, o
ty_order(xx, clause, [s, v, o]).
ty_order(xx, clause, [s, o, v]).
ty_order(xx, clause, [v, s, o]).
ty_order(xx, clause, [v, o, s]).
ty_order(xx, clause, [o, s, v]).
ty_order(xx, clause, [o, v, s]).
%% np: d, a, n
ty_order(xx, np, [d, a, n]).
ty_order(xx, np, [d, n, a]).
ty_order(xx, np, [a, d, n]).
ty_order(xx, np, [a, n, d]).
ty_order(xx, np, [n, d, a]).
ty_order(xx, np, [n, a, d]).
%% copula: s, c, p
ty_order(xx, copula, [s, c, p]).
ty_order(xx, copula, [s, p, c]).
ty_order(xx, copula, [c, s, p]).
ty_order(xx, copula, [c, p, s]).
ty_order(xx, copula, [p, s, c]).
ty_order(xx, copula, [p, c, s]).
%% pp: p, x
ty_order(xx, pp, [p, x]).
ty_order(xx, pp, [x, p]).
%% rel: h, m, c
ty_order(xx, rel, [h, m, c]).
ty_order(xx, rel, [h, c, m]).
ty_order(xx, rel, [m, h, c]).
ty_order(xx, rel, [m, c, h]).
ty_order(xx, rel, [c, h, m]).
ty_order(xx, rel, [c, m, h]).

%% ==== words ====

%%     ty_noun_class(L, Class, Endings) a class of nouns and its plural:
%%                                     Endings are From-To, the longest
%%                                     From that ends the singular giving
%%                                     the plural (English regular [''-s,
%%                                     y-ies, ay-ays, ...]); the first class
%%                                     is the one the import puts a noun in
%% ty_noun_class(xx, Class, Endings).
%%   e.g. ty_noun_class(english, regular, [''-s, s-ses, x-xes, z-zes, ch-ches, sh-shes, y-ies, ay-ays, ...]).

%%     ty_class_when(L, Kind, Class, Pattern)
%%                                     the import puts an item of Kind (noun
%%                                     or verb) whose word fits Pattern, a
%%                                     list of ty_letters/3 classes and
%%                                     star(C), in Class (English verb
%%                                     double: [star(consonant), vowel,
%%                                     doubling], `stop')
%% ty_class_when(xx, Kind, Class, Pattern).
%%   e.g. ty_class_when(english, verb, double, [star(consonant), vowel, doubling]).

%%     ty_noun_in(L, Meaning, Gender, Animacy, Singular, Class)
%%                                     a noun of a class, its plural the
%%                                     class's (typology_load/1 makes its
%%                                     ty_noun/6 row); an irregular noun is
%%                                     a ty_noun/6 fact of its own
%% ty_noun_in(xx, Meaning, Gender, Animacy, Singular, Class).
%%   e.g. ty_noun_in(english, dog, none, animate, dog, regular).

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
%% ty_noun(xx, Meaning, Gender, Animacy, Singular, Plural).
%%   e.g. ty_noun(english, mouse, none, animate, mouse, mice).

%%     ty_adjective(L, Meaning, Gender, Number, Word)
%%                                     a form for a gender and a number;
%%                                     any for a form that does not change
%% ty_adjective(xx, Meaning, Gender, Number, Word).
%%   e.g. ty_adjective(english, big, any, any, big).

%%     ty_adjective_before(L, Meaning) the adjective stands before the noun
%%                                     where the others stand after it
%%                                     (French `le petit chien noir')
%% ty_adjective_before(xx, Meaning).
%%   e.g. ty_adjective_before(french, big).

%%     ty_article(L, Definiteness, Gender, Number, Word)
%%                                     def or indef, or which (the article
%%                                     of a question: `which dog'); a
%%                                     combination with no
%%                                     row has NO article (an English plural
%%                                     indefinite: `dogs')
%% ty_article(xx, Definiteness, Gender, Number, Word).
%%   e.g. ty_article(english, def, any, any, the).

%%     ty_adposition(L, Meaning, Words)
%%                                     a preposition or a postposition, by
%%                                     the pp level's order
%% ty_adposition(xx, Meaning, Words).
%%   e.g. ty_adposition(english, in, [in]).

%%     ty_adverb(L, Meaning, Word)     an adverb, an adjunct of the clause
%% ty_adverb(xx, Meaning, Word).
%%   e.g. ty_adverb(english, quickly, quickly).

%%     ty_capital(L, Word, Written)    a word always written with its
%%                                     capital (English `I')
%% ty_capital(xx, Word, Written).
%%   e.g. ty_capital(english, i, 'I').

%%     ty_capital_nouns(L)             the nouns keep their capital, so a
%%                                     sentence's first word is read as
%%                                     written too (German `Hunde schlafen.')
%%   (keep it where the language does this, else delete it)
ty_capital_nouns(xx).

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
%% ty_name(xx, Meaning, Written, Gender, Animacy).
%%   e.g. ty_name(persian, 'Ali', علی, m, person).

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
%% ty_quantifier_pronoun(xx, Quantifier, Kind, Words).
%%   e.g. ty_quantifier_pronoun(english, some, thing, [something]).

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
%% ty_predeterminer(xx, Kind, Words).
%%   e.g. ty_predeterminer(english, all, [all]).

%%     ty_floating(L, Kind)            a predeterminer of Kind may stand
%%                                     after its subject or after the
%%                                     copula's words (since 1.145.0:
%%                                     English `The reviews were all
%%                                     positive.', read as `All the
%%                                     reviews were positive.')
%% ty_floating(xx, Kind).
%%   e.g. ty_floating(english, all).

%%     ty_partitive(L, Quantity, Words, Number)
%%                                     the words of a part of a definite
%%                                     noun phrase or a pronoun, before the
%%                                     adposition of's words, part(Quantity,
%%                                     NP) (since 1.145.0: English `one of
%%                                     the boys', `much of the land', `each
%%                                     of them'), of Number sg, pl or any
%%                                     (the noun phrase's)
%% ty_partitive(xx, Quantity, Words, Number).
%%   e.g. ty_partitive(english, one, [one], sg).

%%     ty_adjective_group(L, Definiteness)
%%                                     an article of Definiteness and an
%%                                     adjective alone stand for the people
%%                                     or things the adjective describes,
%%                                     plural, as a subject (since 1.127.0:
%%                                     English `The poor knew themselves.'),
%%                                     group(A)
%% ty_adjective_group(xx, Definiteness).
%%   e.g. ty_adjective_group(english, def).

%%     ty_hyphen_word(L, Part)         a hyphenated word no table has takes
%%                                     its class from its Part, last (since
%%                                     1.129.0: English `well-wired' an
%%                                     adjective, `fortune-teller' a noun of
%%                                     a person), rows made for it as a text
%%                                     or an IR first has it
%% ty_hyphen_word(xx, Part).
%%   e.g. ty_hyphen_word(english, last).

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
%% ty_comparative(xx, Adverb, Short, Endings).
%%   e.g. ty_comparative(english, more, [1-any, 2-[y, le, ow]], [y-ier, e-er, double-er, ''-er]).

%%     ty_irregular_comparative(L, Adjective, Word)
%%                                     an adjective's comparative of a
%%                                     word of its own (English good:
%%                                     better)
%% ty_irregular_comparative(xx, Adjective, Word).
%%   e.g. ty_irregular_comparative(english, good, better).

%%     ty_equative(L, Words, Prep)     the words before an adjective whose
%%                                     adposition phrase of Prep says what
%%                                     it is equal to, ap(adv(Prep, A),
%%                                     pp(Prep, NP)) (since 1.145.0:
%%                                     English `as hard as stone')
%% ty_equative(xx, Words, Prep).
%%   e.g. ty_equative(english, [as], as).

%%     ty_reciprocal(L, Words)         the words of a reciprocal pronoun,
%%                                     which no text reads yet: a text
%%                                     that holds them is none (since
%%                                     1.147.0: English `each other')
%% ty_reciprocal(xx, Words).
%%   e.g. ty_reciprocal(english, [each, other]).

%%     ty_measure_adverb(L, Meanings)  the adverbs a noun phrase of measure
%%                                     may stand before (since 1.159.0:
%%                                     English away, later, ago, `The
%%                                     explosion was heard a mile away.')
%% ty_measure_adverb(xx, Meanings).
%%   e.g. ty_measure_adverb(english, [ago, ahead, apart, away, earlier, later]).

%%     ty_interjection(L, Meaning, Word)
%%                                     an interjection, its word first in
%%                                     a text with a comma after it (since
%%                                     1.160.0: English oh, `Oh, that
%%                                     happened eons ago.' intj(oh, IR))
%% ty_interjection(xx, Meaning, Word).
%%   e.g. ty_interjection(english, oh, oh).

%%     ty_definite_like(L, Def, As)    the language writes the definiteness
%%                                     Def as As, and never reads Def
%%                                     (since 1.64.0: Persian writes mass
%%                                     as def, which has no article either)
%% ty_definite_like(xx, Def, As).
%%   e.g. ty_definite_like(persian, mass, def).

%%     ty_subordinator(L, Kind, Words) the words that begin a subordinate
%%                                     clause of Kind if, when, because or
%%                                     as (since 1.65.0: `if', `si',
%%                                     `wenn', `parce que'; as since
%%                                     1.114.0, English `as'), and since
%%                                     1.137.0 though, since, until,
%%                                     while, unless, before or after
%%                                     (English `though', `although')
%% ty_subordinator(xx, Kind, Words).
%%   e.g. ty_subordinator(english, if, [if]).

%%     ty_subordinate_first(L)         a subordinate clause may stand before
%%                                     its main clause, a comma after it
%%                                     (`If it sleeps, the dog is small.');
%%                                     written after it
%%   (keep it where the language does this, else delete it)
ty_subordinate_first(xx).

%%     ty_subordinate_comma(L)         a comma before a subordinate clause
%%                                     after its main clause too (German
%%                                     `, wenn'); read with or without one
%%   (keep it where the language does this, else delete it)
ty_subordinate_comma(xx).

%%     ty_and(L, Words)                the words that join the last item of
%%                                     a list: a predicate's adjectives, noun
%%                                     phrases, clauses (`and', `y', `und',
%%                                     `و')
%% ty_and(xx, Words).
%%   e.g. ty_and(english, [and]).

%%     ty_conjunction(L, Kind, Words)  the words of another conjunction,
%%                                     Kind or or but (`or', `o', `but',
%%                                     `aber'), or since 1.145.0 rather, of
%%                                     two adjectives (`rather than'), or
%%                                     since 1.163.0 nor and either, of two
%%                                     adjectives or adverbs
%% ty_conjunction(xx, Kind, Words).
%%   e.g. ty_conjunction(english, or, [or]).

%%     ty_correlative(L, Kind, Words)  the words before the first item of a
%%                                     conjunction of two (since 1.163.0:
%%                                     `neither' before nor's, `either'
%%                                     before either's `or')
%% ty_correlative(xx, Kind, Words).
%%   e.g. ty_correlative(english, nor, [neither]).

%%     ty_serial_comma(L)              a comma may stand before the last
%%                                     item's conjunction of a list of three
%%                                     or more (`red, blue, and yellow'):
%%                                     read, not written
%%   (keep it where the language does this, else delete it)
ty_serial_comma(xx).

%%     ty_exclamation(L, Words)        the words before an exclamation's
%%                                     adjectives or adverb (since 1.164.0:
%%                                     `how', `How dull the world is.')
%% ty_exclamation(xx, Words).
%%   e.g. ty_exclamation(english, [how]).

%%     ty_adverb_ending(L, Pairs)      an adverb made of an adjective
%%                                     (since 1.165.0): the adjective's
%%                                     last letters and the adverb's, the
%%                                     first pair that fits (English
%%                                     [y-ily, ic-ically, le-ly, ''-ly]:
%%                                     `hollowly', `jocularly'), read
%%                                     where no row has the word
%% ty_adverb_ending(xx, Pairs).
%%   e.g. ty_adverb_ending(english, [y-ily, ic-ically, le-ly, ''-ly]).

%%     ty_conjunct_marks(L)            each item of a coordinated role takes
%%                                     the role's marks (Spanish `al niño y
%%                                     a la niña'); else the whole takes them
%%   (keep it where the language does this, else delete it)
ty_conjunct_marks(xx).

%%     ty_clause_comma(L, Kind)        a comma before the conjunction Kind
%%                                     that joins two clauses (German `,
%%                                     aber'); read with or without one
%% ty_clause_comma(xx, Kind).
%%   e.g. ty_clause_comma(german, but).

%%     ty_comma(L, Mark)               the language's comma (Persian `،'),
%%                                     `,' where it names none
%% ty_comma(xx, Mark).
%%   e.g. ty_comma(persian, ،).

%%     ty_sense(L, Word, Sense, Back, Ahead)
%%                                     Word has Sense where the words before
%%                                     it fit the pattern Back and the words
%%                                     after it fit Ahead (below: a word
%%                                     with several meanings)
%% ty_sense(xx, Word, Sense, Back, Ahead).
%%   e.g. ty_sense(spanish, a, mark(o), [class(verb)], [opt(class(article)), opt(class(possessive)), class(noun, animate)]).

%%     ty_closed(L, Words)             the words of grammar the import never
%%                                     takes as a noun, a verb, an adjective
%%                                     or an adverb (English `and', `this')
%% ty_closed(xx, Words).
%%   e.g. ty_closed(english, [a, an, the, this, that, these, those, some, ...]).

%% ==== verbs and tenses ====

%%     ty_conjugation(L, Class, Parts) a class of verbs and its forms: each
%%                                     part (present(sg), past(sg), ...,
%%                                     participle) and its rule: base, the
%%                                     endings From-To on the base, or
%%                                     another part (English regular
%%                                     past(sg)-[''-ed, e-ed, y-ied, ...])
%% ty_conjugation(xx, Class, Parts).
%%   e.g. ty_conjugation(english, regular, [present(sg)-[''-s, s-ses, x-xes, z-zes, ch-ches, sh-shes, o-oes, y-ies, ...], present(pl)-base, past(sg)-[''-ed, e-ed, y-ied, ay-ayed, ey-eyed, oy-oyed, uy-uyed], past(pl)-past(sg), participle-past(sg)]).

%%     ty_verb_in(L, Meaning, Base, Class)
%%                                     a verb of a class (typology_load/1
%%                                     makes its ty_verb/6 and its
%%                                     ty_participle/3 rows)
%% ty_verb_in(xx, Meaning, Base, Class).
%%   e.g. ty_verb_in(english, admit, admit, double).

%%     ty_irregular_verb(L, Meaning, Base, Class, Parts)
%%                                     an irregular verb, one fact: the
%%                                     parts its class does not make
%%                                     (English see [past(sg)-saw,
%%                                     participle-seen])
%% ty_irregular_verb(xx, Meaning, Base, Class, Parts).
%%   e.g. ty_irregular_verb(english, arise, arise, regular, [past(sg)-arose, participle-arisen]).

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
%% ty_verb(xx, Meaning, Tense, Number, Polarity, Words).
%%   e.g. ty_verb(spanish, see, present, sg, pos, [ve]).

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
%% ty_verb_list(xx, Kind, Base).
%%   e.g. ty_verb_list(english, no_object, every_vi).

%%     ty_clause_mark(L, Words)        the words before a clause that is a
%%                                     verb's object (since 1.144.0:
%%                                     English [that], `He claimed that the
%%                                     evidence was a plant.'), which
%%                                     reading may find left out
%% ty_clause_mark(xx, Words).
%%   e.g. ty_clause_mark(english, [that]).

%%     ty_question_clause_mark(L, Words) the words before a yes or no
%%                                     question that is a verb's object
%%                                     (since 1.158.0: English [whether],
%%                                     since 1.159.0 [if] after a verb of
%%                                     ty_verb_list(L, question_only, Base),
%%                                     `I wonder whether he came.'), the
%%                                     first row's written
%% ty_question_clause_mark(xx, Words).
%%   e.g. ty_question_clause_mark(english, [whether]).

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
%% ty_adjective_list(xx, Kind, Base).
%%   e.g. ty_adjective_list(english, infinitive, [indisposed, disinclined, loath, able, unable, glad, eager, willing, ...]).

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
%% ty_noun_list(xx, Kind, Base).
%%   e.g. ty_noun_list(english, ves_compound, [shelf, knife, wife, wolf, loaf, thief, sheaf]).

%%     ty_purpose_mark(L, Words)       the words that may stand before an
%%                                     infinitive of purpose (since 1.96.0:
%%                                     English `in order'; since 1.97.0
%%                                     Spanish `para', which a language
%%                                     with no ty_purpose_bare/1 row always
%%                                     says)
%% ty_purpose_mark(xx, Words).
%%   e.g. ty_purpose_mark(english, [in, order]).

%%     ty_purpose_bare(L)              an infinitive of purpose may stand
%%                                     with no ty_purpose_mark/2 words before
%%                                     it (since 1.97.0: English `He used
%%                                     pressure to stop the bleeding.')
%%   (keep it where the language does this, else delete it)
ty_purpose_bare(xx).

%%     ty_adverb_inside(L)             reading, an adverb may stand inside a
%%                                     verb's words or before them, the
%%                                     clause's first adjunct (since 1.99.0:
%%                                     English `The area is well
%%                                     populated.', `The detective
%%                                     carefully lifted the prints.')
%%   (keep it where the language does this, else delete it)
ty_adverb_inside(xx).

%%     ty_infinitive_after(L, Meaning, Words)
%%                                     the words between a verb and its
%%                                     infinitive object (since 1.97.0:
%%                                     Spanish `empezar a', French `essayer
%%                                     de'); none where no row says
%% ty_infinitive_after(xx, Meaning, Words).
%%   e.g. ty_infinitive_after(spanish, have, [que]).

%%     ty_phrasal(L, Meaning, Verb, Particle, Object)
%%                                     Meaning is Verb's words and Particle
%%                                     after them, before the object (since
%%                                     1.94.0: English throw_out, `threw out
%%                                     the ball'); Object says what it
%%                                     takes: object, none or any
%% ty_phrasal(xx, Meaning, Verb, Particle, Object).
%%   e.g. ty_phrasal(english, lock_up, lock, up, any).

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
%% ty_tense_form(xx, Tense, Number, Polarity, Pattern).
%%   e.g. ty_tense_form(english, future, any, pos, [will, form(present, pl)]).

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
%% ty_form_rule(xx, Tense, Number, Base, From, To, Test).
%%   e.g. ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), voy, vayas, none).

%%     ty_tense_like(L, Level, Tense, As)
%%                                     the language has no form of Tense
%%                                     at Level (clause, copula or any):
%%                                     its writer writes Tense as the
%%                                     tense As, its reader never reads
%%                                     Tense (English imperfect past:
%%                                     Spanish `veía' is `saw')
%% ty_tense_like(xx, Level, Tense, As).
%%   e.g. ty_tense_like(english, any, imperfect, past).

%%     ty_participle(L, Meaning, Word) a verb's participle (`seen', `visto')
%% ty_participle(xx, Meaning, Word).
%%   e.g. ty_participle(spanish, see, visto).

%%     ty_participle_like(L, Tense, Number)
%%                                     a verb with no participle row has
%%                                     that form as its participle (English
%%                                     past, sg: `walked')
%% ty_participle_like(xx, Tense, Number).
%%   e.g. ty_participle_like(english, past, sg).

%%     ty_participle_ending(L, Gender, Number, From, To)
%%                                     a participle that agrees takes this
%%                                     ending (Italian f, sg, o, a: `vista')
%% ty_participle_ending(xx, Gender, Number, From, To).
%%   e.g. ty_participle_ending(spanish, f, sg, o, a).

%%     ty_participle_agrees(L, clitic) a participle agrees with an object
%%                                     clitic of the third person before it
%%                                     (`l'ha vista', `il l'a vue')
%%   (keep it where the language does this, else delete it)
ty_participle_agrees(xx, clitic).

%%     ty_verb_class(L, Meaning, Class) a verb of a class whose tenses have
%%                                     patterns of their own (Italian go
%%                                     essere, French go `être')
%% ty_verb_class(xx, Meaning, Class).
%%   e.g. ty_verb_class(italian, go, essere).

%%     ty_class_tense_form(L, Class, Tense, Number, Polarity, Pattern)
%%                                     such a pattern, its item
%%                                     participle(subject) a participle that
%%                                     agrees with the subject (`è andata',
%%                                     `sont allées'), and since 1.106.0
%%                                     agree(Word) a word that agrees as a
%%                                     participle does (Italian agree(stato):
%%                                     `è stata vista')
%% ty_class_tense_form(xx, Class, Tense, Number, Polarity, Pattern).
%%   e.g. ty_class_tense_form(italian, essere, perfect, sg, pos, [è, participle(subject)]).

%%     ty_verb_person(L, Tense, Key, Base, From, To)
%%                                     a verb or copula of the person and
%%                                     number Key no row gives is Base's,
%%                                     its last word's ending From made To
%%                                     (English: every key but sg is pl's;
%%                                     Persian ند made م: `می‌بینم')
%% ty_verb_person(xx, Tense, Person, Base, From, To).
%%   e.g. ty_verb_person(english, any, sg(1), pl, '', '').

%%     ty_copula(L, Kind, Tense, Number, Polarity, Words)
%%                                     the copula for a predicate of Kind
%%                                     (adj, np, pp, or any: Spanish `es'
%%                                     and `está'); Words [] drops it;
%%                                     Number a person's key, as ty_verb/6's
%% ty_copula(xx, Kind, Tense, Number, Polarity, Words).
%%   e.g. ty_copula(english, any, present, sg, pos, [is]).

%%     ty_existential(L, Words)        a noun phrase's existence is Words,
%%                                     the copula that agrees with it and
%%                                     the noun phrase (since 1.111.0:
%%                                     English [there]; `There were
%%                                     millions of flies.' is exist(past,
%%                                     pos, of(np(fly, pl, indef, []),
%%                                     np(million, pl, indef, []))))
%% ty_existential(xx, Words).
%%   e.g. ty_existential(english, [there]).

%%     ty_split_place(L, end)          the last part of a verb of two (an
%%                                     auxiliary and a participle or an
%%                                     infinitive) stands at the clause's
%%                                     end (German `Der Junge hat den Hund
%%                                     nicht gesehen.')
%%   (keep it where the language does this, else delete it)
ty_split_place(xx, end).

%%     ty_verb_last(L, rel)            a relative clause's (and since 1.65.0
%%                                     a subordinate clause's) verb stands
%%                                     after
%%                                     its other parts (German `der Hund,
%%                                     den der Junge sieht')
%%   (keep it where the language does this, else delete it)
ty_verb_last(xx, rel).

%% ==== the negation ====

%%     ty_negation(L, Tense, Number, Words, Form)
%%                                     a negative the template does not list
%%                                     is Words before a positive form: the
%%                                     same one (Form `same': `no ve') or
%%                                     another (`form(T, N)': English `does
%%                                     not' before the present plural, `see');
%%                                     Tense and Number may be any
%% ty_negation(xx, Tense, Number, Words, Form).
%%   e.g. ty_negation(english, present, sg, [does, not], form(present, pl)).

%%     ty_negation_place(L, Words, Place)
%%                                     a negative verb clause has Words as a
%%                                     part of its order at Place (start,
%%                                     end, before(X), after(X), X one of s,
%%                                     v, o), the verb positive: German
%%                                     `nicht' at the end, French `ne' and
%%                                     `pas' around the verb; with no row the
%%                                     negation is the verb's form
%% ty_negation_place(xx, Words, Place).
%%   e.g. ty_negation_place(french, [ne], before(v)).

%%     ty_copula_negation(L, Words, Place)
%%                                     ty_negation_place/3 for a copula
%%                                     clause, X one of s, c, p (German
%%                                     [nicht] before(p))
%% ty_copula_negation(xx, Words, Place).
%%   e.g. ty_copula_negation(german, [nicht], before(p)).

%%     ty_phrase_negation(L, Words)    a phrase alone is denied by Words
%%                                     before it (since 1.150.0: English
%%                                     [not]; `Not a blessed dime.' is
%%                                     phrase(not(np(dime, sg, indef,
%%                                     [blessed]))))
%% ty_phrase_negation(xx, Words).
%%   e.g. ty_phrase_negation(english, [not]).

%%     ty_negative_article(L, Gender, Number, Case, Word)
%%                                     the article that says a negation
%%                                     (German `kein'): a negative clause's
%%                                     indefinite object, or a negative
%%                                     copula's indefinite predicate, takes
%%                                     it and the clause no other negation
%% ty_negative_article(xx, Gender, Number, Case, Word).
%%   e.g. ty_negative_article(french, any, any, any, de).

%%     ty_negative_article_roles(L, Roles)
%%                                     the roles (s, o, p) whose indefinite
%%                                     phrase takes the negative article
%%                                     in a negative clause (German
%%                                     [s, o, p]; [o, p] where no row says)
%%   (only with ty_negative_article/5 rows; keep the roles that take it)
%% ty_negative_article_roles(xx, [s, o, p]).

%%     ty_negative_article_keeps(L)    the clause keeps its own negation
%%                                     beside the negative article (French
%%                                     `ne ... pas de')
%%   (only with ty_negative_article/5 rows)
%% ty_negative_article_keeps(xx).

%% ==== forms chosen by sound, and contractions ====

%%     ty_ending(L, Feature, From, To) a form a rule makes: a word ending in
%%                                     From takes To in its place, the
%%                                     longest From that fits winning
%%                                     (English plural: `y' to `ies', `ay' to
%%                                     `ays', `' to `s'); the import uses it
%%                                     where the vocabulary states no form
%% ty_ending(xx, Feature, From, To).
%%   e.g. ty_ending(spanish, future_stem, '', '').

%%     ty_letters(L, Class, Letters)   a class of letters a pattern names
%%                                     (vowel, consonant)
%% ty_letters(xx, Class, Letters).
%%   e.g. ty_letters(english, consonant, [b, c, d, f, g, h, j, k, ...]).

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
%% ty_before(xx, Word, Patterns, Form, Join).
%%   e.g. ty_before(english, a, [[vowel]], an, space).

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
%% ty_linked(xx, Class, NextClass, From, To).
%%   e.g. ty_linked(english, n, h, '', '\'s').

%%     ty_contraction(L, Words, Word)  two words written as one (`a el' is
%%                                     `al'), and read back as two
%% ty_contraction(xx, Words, Word).
%%   e.g. ty_contraction(spanish, [a, el], al).

%%     ty_short_form(L, Words, Word)   a word read as Words and never
%%                                     written (since 1.110.0: English
%%                                     `he's' is [he, is],
%%                                     `I'm' [i, am]); the words are
%%                                     written
%% ty_short_form(xx, Words, Word).
%%   e.g. ty_short_form(english, [he, is], 'he\'s').

%%     ty_read_as(L, Words, As)        words read as the words As, which
%%                                     are written (since 1.195.0: English
%%                                     `has got' is [has], `hasn't got'
%%                                     `doesn't have')
%% ty_read_as(xx, Words, As).
%%   e.g. ty_read_as(english, [has, got], [has]).

%% ==== roles, marks and cases ====

%%     ty_mark(L, Role, Place, Word, Conditions)
%%                                     a word before or after a role's
%%                                     phrase, written when the phrase has
%%                                     every feature of one of the
%%                                     Conditions (a list of lists of def,
%%                                     indef, sg, pl, animate, inanimate):
%%                                     Persian `را' after a definite object,
%%                                     Spanish `a' before an animate one
%% ty_mark(xx, Role, Place, Word, Conditions).
%%   e.g. ty_mark(spanish, o, before, a, [[animate, def], [animate, sg]]).

%%     ty_case(L, Role, Case)          the case of a role's noun phrase (s,
%%                                     o, p a copula's predicate, g a
%%                                     possessor): German s nom, o acc;
%%                                     a language with these rows has cases
%% ty_case(xx, Role, Case).
%%   e.g. ty_case(german, s, nom).

%%     ty_case_after(L, Words, Case)   the case of the noun phrase after the
%%                                     adposition Words (German [mit] dat,
%%                                     [an] acc)
%% ty_case_after(xx, Words, Case).
%%   e.g. ty_case_after(german, [in], dat).

%%     ty_article_case(L, Definiteness, Gender, Number, Case, Word)
%%                                     an article of a case (German `den':
%%                                     def, m, sg, acc); each is a
%%                                     ty_article/5 row too
%% ty_article_case(xx, Definiteness, Gender, Number, Case, Word).
%%   e.g. ty_article_case(german, def, m, sg, nom, der).

%%     ty_noun_case(L, Meaning, Case, Number, Word)
%%                                     a noun's form in a case where it is
%%                                     not the nominative's (`Hunden', dat,
%%                                     pl)
%% ty_noun_case(xx, Meaning, Case, Number, Word).
%%   e.g. ty_noun_case(german, dog, dat, pl, 'Hunden').

%%     ty_declension(L, Definiteness, Declension)
%%                                     the declension of the adjectives
%%                                     after an article of Definiteness
%%                                     (none: no article)
%% ty_declension(xx, Definiteness, Declension).
%%   e.g. ty_declension(german, def, weak).

%%     ty_adjective_ending(L, Declension, Case, Gender, Number, Ending)
%%                                     an adjective before a noun is its
%%                                     row's word and Ending (German
%%                                     `kleinen': weak, acc, m, sg, en)
%% ty_adjective_ending(xx, Declension, Case, Gender, Number, Ending).
%%   e.g. ty_adjective_ending(german, weak, nom, any, sg, e).

%% ==== adjuncts and complements ====

%%     ty_adjunct(L, Place)            where a clause's adjuncts stand:
%%                                     start, end, before(v), after(s)
%%   (keep one)
ty_adjunct(xx, start).
ty_adjunct(xx, end).
ty_adjunct(xx, before(v)).
ty_adjunct(xx, after(s)).

%%     ty_noun_adposition(L, Place)    a noun phrase's adposition phrase
%%                                     stands after it (Place after; since
%%                                     1.83.0): `a dip in prices'
%%   (keep it where a noun phrase's adposition phrase stands after it, or delete it)
ty_noun_adposition(xx, after).

%%     ty_noun_modifier(L, Place)      a noun before a noun, n(M) in the
%%                                     IR's adjectives (since 1.87.0): its
%%                                     word before the noun (before:
%%                                     `leather jackets'), joined to the
%%                                     noun's (compound: `Lederjacken'), or
%%                                     after the noun and its adjectives
%%                                     with Words before it (after(Words):
%%                                     `chaquetas negras de cuero')
%%   (keep one, or none: a noun before a noun before it, joined to it, or after it with words)
ty_noun_modifier(xx, before).
ty_noun_modifier(xx, compound).
%% ty_noun_modifier(xx, after([of])).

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
%%   (keep it with the words that begin an infinitive, or delete it)
%% ty_infinitive_mark(xx, [to]).

%%     ty_adjective_complement(L, Place)
%%                                     an adjective's adposition phrase,
%%                                     ap(A, pp(Prep, NP)) in the IR's
%%                                     adjectives (since 1.88.0): after the
%%                                     adjective (after: `unsuitable for
%%                                     children') or before it (before:
%%                                     `im Haus groß')
%%   (keep one, or none: an adjective's adposition phrase after it or before it)
ty_adjective_complement(xx, after).
ty_adjective_complement(xx, before).

%%     ty_adjective_adverb(L, Place)   an adverb that grades an adjective,
%%                                     adv(M, A) in the IR's adjectives
%%                                     (since 1.90.0): before the adjective
%%                                     (before: `perfectly natural') or
%%                                     after it (after)
%%   (keep one, or none: an adverb that grades an adjective before it or after it)
ty_adjective_adverb(xx, before).
ty_adjective_adverb(xx, after).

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
%%   (keep one, or none: an adjective with an adposition phrase after the noun or where the adjectives stand)
ty_adjective_phrase_noun(xx, after).
ty_adjective_phrase_noun(xx, with).

%%     ty_adjunct_front(L, Kind)       a statement read with an adjunct first:
%%                                     v2, the verb before the subject
%%                                     (German `Heute schläft der Hund.'),
%%                                     or first (since 1.105.0), the order
%%                                     otherwise the template's (English
%%                                     `In England they call a fender a
%%                                     wing.')
%%   (keep one where a statement may begin with an adjunct, or none)
ty_adjunct_front(xx, v2).
ty_adjunct_front(xx, first).

%%     ty_object_front(L, v2)          a statement read with its object first
%%                                     and the verb before the subject, where
%%                                     the first word cannot begin a subject
%%                                     (German `Den Hund sieht der Junge.')
%%   (keep it where the language does this, else delete it)
ty_object_front(xx, v2).

%%     ty_bare_topic(L, Topic)         a noun of the topic takes no definite
%%                                     article (the months: `in March')
%% ty_bare_topic(xx, Topic).
%%   e.g. ty_bare_topic(english, month).

%%     ty_adposition_topic(L, Meaning, Topic, Words)
%%                                     the adposition's words before a noun
%%                                     of the topic (French `en mars')
%% ty_adposition_topic(xx, Meaning, Topic, Words).
%%   e.g. ty_adposition_topic(french, in, month, [en]).

%%     ty_complement(L, Verb, Words)   the object of Verb is an adposition
%%                                     phrase with the adposition Words, in
%%                                     the pp level's order and with no role
%%                                     marks (English `think about', Spanish
%%                                     `pensar en'); the IR keeps the plain
%%                                     object
%% ty_complement(xx, Verb, Words).
%%   e.g. ty_complement(english, think, [about]).

%% ==== questions and answers ====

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
%%   (one row or more a kind and level; a particle needs its words)
ty_question(xx, yes_no, clause, unchanged).
ty_question(xx, yes_no, clause, front(all)).
ty_question(xx, yes_no, clause, front(first)).
ty_question(xx, yes_no, clause, invert(pronoun)).
%% ty_question(xx, yes_no, clause, particle(Words, start)).
%% ty_question(xx, yes_no, clause, particle(Words, end)).
ty_question(xx, yes_no, copula, unchanged).
ty_question(xx, yes_no, copula, front(all)).
ty_question(xx, yes_no, copula, front(first)).
ty_question(xx, yes_no, copula, invert(pronoun)).
%% ty_question(xx, yes_no, copula, particle(Words, start)).
%% ty_question(xx, yes_no, copula, particle(Words, end)).
ty_question(xx, wh, clause, unchanged).
ty_question(xx, wh, clause, front(all)).
ty_question(xx, wh, clause, front(first)).
ty_question(xx, wh, clause, invert(pronoun)).
%% ty_question(xx, wh, clause, particle(Words, start)).
%% ty_question(xx, wh, clause, particle(Words, end)).
ty_question(xx, wh, copula, unchanged).
ty_question(xx, wh, copula, front(all)).
ty_question(xx, wh, copula, front(first)).
ty_question(xx, wh, copula, invert(pronoun)).
%% ty_question(xx, wh, copula, particle(Words, start)).
%% ty_question(xx, wh, copula, particle(Words, end)).

%%     ty_inversion(L, Join, VowelJoin)
%%                                     a subject pronoun right after the
%%                                     verb is written joined to it by Join,
%%                                     by VowelJoin between two vowels
%%                                     (French `voit-il', `pense-t-il')
%% ty_inversion(xx, Join, VowelJoin).
%%   e.g. ty_inversion(french, -, '-t-').

%%     ty_question_form(L, Tense, Number, Words, Form)
%%                                     a verb a question's rule moves is, if
%%                                     positive, Words before its form Form
%%                                     (English `does' before the base:
%%                                     `Does the boy see the dog?')
%% ty_question_form(xx, Tense, Number, Words, Form).
%%   e.g. ty_question_form(english, present, sg, [does], form(present, pl)).

%%     ty_question_mark(L, Open, Close)
%%                                     the marks of a question (Spanish `¿'
%%                                     and `?'); with no row, `' and `?'
%% ty_question_mark(xx, Open, Close).
%%   e.g. ty_question_mark(spanish, ¿, ?).

%%     ty_wh(L, Place)                 a question word stands at the front,
%%                                     in place (in_place: Persian), or
%%                                     right after the subject (after(s):
%%                                     Italian `La ragazza chi vide?'), or
%%                                     every one at the front (all_front:
%%                                     Bulgarian `Кой какво вижда?')
%%   (keep one)
ty_wh(xx, front).
ty_wh(xx, in_place).
ty_wh(xx, after(s)).
ty_wh(xx, all_front).

%%     ty_wh_word(L, Meaning, Words)   who, what, where, when
%% ty_wh_word(xx, Meaning, Words).
%%   e.g. ty_wh_word(english, who, [who]).

%%     ty_wh_tonic(L, Meaning, Words)  a question word's form where it does
%%                                     not open the clause: after an
%%                                     adposition, and in place (French
%%                                     `quoi', where `que' opens it)
%% ty_wh_tonic(xx, Meaning, Words).
%%   e.g. ty_wh_tonic(french, what, [quoi]).

%%     ty_wh_case(L, Meaning, Case, Words)
%%                                     a question word of a case (German
%%                                     who acc [wen])
%% ty_wh_case(xx, Meaning, Case, Words).
%%   e.g. ty_wh_case(german, who, nom, [wer]).

%%     ty_complement_wh(L, Rule)       whether a complement's adposition
%%                                     moves to the front with its question
%%                                     word (`¿En qué piensa el niño?') or
%%                                     stays (`What does the boy think
%%                                     about?'); moves where no row says
%%   (keep one)
ty_complement_wh(xx, moves).
ty_complement_wh(xx, stays).

%%     ty_answer(L, Kind, Words)       the words of an answer: yes, no, and
%%                                     contradict (a positive answer to a
%%                                     negative question: Persian `چرا')
%% ty_answer(xx, Kind, Words).
%%   e.g. ty_answer(english, yes, [yes]).

%%     ty_answer_system(L, System)     polarity (the default: yes for a
%%                                     positive answer) or agreement (yes
%%                                     where the answer agrees with the
%%                                     question, as Japanese)
%%   (keep one)
ty_answer_system(xx, polarity).
ty_answer_system(xx, agreement).

%%     ty_answer_mark(L, Mark)         the comma after an answer's word
%%                                     before its clause (`,' with no row)
%% ty_answer_mark(xx, Mark).
%%   e.g. ty_answer_mark(persian, ،).

%%     ty_answer_echo(L, Rule, Word)   the answer that repeats its clause
%%                                     short: Rule aux (the subject and the
%%                                     auxiliary: `Yes, he does.') or verb
%%                                     (the clause with no object: Persian
%%                                     `بله، می‌بینم.'), Word keep or drop
%%                                     the yes or no word before it
%% ty_answer_echo(xx, Rule, Word).
%%   e.g. ty_answer_echo(english, aux, keep).

%% ==== relative clauses ====

%%     ty_relative(L, Role, Words, Conditions)
%%                                     a relative clause's marker where the
%%                                     gap is Role (s, o, or any), written
%%                                     when the head has every feature of
%%                                     one of the Conditions (as a mark's);
%%                                     the first that fits is written, and
%%                                     Words [] is no marker (English `the
%%                                     dog the boy sees')
%% ty_relative(xx, Role, Words, Conditions).
%%   e.g. ty_relative(english, any, [that], [[]]).

%%     ty_relative_comma(L)            a comma before a relative clause's
%%                                     marker and after the clause where
%%                                     the sentence goes on (German)
%%   (keep it where the language does this, else delete it)
ty_relative_comma(xx).

%%     ty_gap(L, Place, Rule)          how a relative clause's gap is
%%                                     written at Place o (an object: gap,
%%                                     the default, or resumptive) or pp (in
%%                                     an adposition phrase: stays, moves or
%%                                     resumptive) or poss (a possessor:
%%                                     moves, resumptive, or stays: French
%%                                     `dont'); the first row written,
%%                                     every row read (below: the gap)
%%   (keep the rules it uses, one or more a place)
ty_gap(xx, o, gap).
ty_gap(xx, o, resumptive).
ty_gap(xx, pp, stays).
ty_gap(xx, pp, moves).
ty_gap(xx, pp, resumptive).
ty_gap(xx, poss, stays).
ty_gap(xx, poss, moves).
ty_gap(xx, poss, resumptive).

%%     ty_relative_pronoun(L, Words, Conditions)
%%                                     the pronoun after a moved adposition
%%                                     in the marker (Spanish `en la que',
%%                                     Italian `in cui'), as a marker's
%%                                     Conditions
%% ty_relative_pronoun(xx, Words, Conditions).
%%   e.g. ty_relative_pronoun(english, [whom], [[animate]]).

%%     ty_resumptive(L, Words, Conditions)
%%                                     the pronoun where a resumptive gap
%%                                     stands (Persian `آن', `او')
%% ty_resumptive(xx, Words, Conditions).
%%   e.g. ty_resumptive(persian, [او], [[person, sg]]).

%%     ty_relative_after(L, Part, Rank) the relative clause of a subject (s),
%%                                     an object (o) or a copula's predicate
%%                                     (p) stands after the verb, at the
%%                                     clause's end (Persian); Rank first:
%%                                     written, and in place read too;
%%                                     second: in place written, this read
%%   (keep the ones the language uses, or none)
ty_relative_after(xx, s, first).
ty_relative_after(xx, s, second).
ty_relative_after(xx, o, first).
ty_relative_after(xx, o, second).
ty_relative_after(xx, p, first).
ty_relative_after(xx, p, second).

%%     ty_relative_bare(L, Definiteness)
%%                                     a head of this definiteness takes no
%%                                     article before its relative clause
%%                                     (Persian `حیوانی که', not `یک حیوانی
%%                                     که')
%%   (keep the ones the language uses, or none)
ty_relative_bare(xx, def).
ty_relative_bare(xx, indef).

%%     ty_relative_possessive(L, Words, Conditions)
%%                                     the pronoun of a moved possessor gap
%%                                     (`whose', `cuyo', `il cui'), its
%%                                     Conditions the possessed's features,
%%                                     or head(Features) the head's (German
%%                                     `dessen' after a masculine or a neuter
%%                                     head, `deren' after a feminine or a
%%                                     plural one)
%% ty_relative_possessive(xx, Words, Conditions).
%%   e.g. ty_relative_possessive(english, [whose], [[]]).

%% ==== possessors and pronouns ====

%%     ty_possessive(L, Order, Words, Article)
%%                                     a possessor's construction: its order
%%                                     of h p g, its word (p: Spanish `de',
%%                                     English `of', none), and whether the
%%                                     possessed keeps its article (keep) or
%%                                     loses it to the possessor (drop:
%%                                     English `the boy's dog'); the first
%%                                     row written, every row read
%%   (keep the ones it uses, with their words, and keep or drop)
%% ty_possessive(xx, [h, p, g], Words, keep_or_drop).
%% ty_possessive(xx, [h, g, p], Words, keep_or_drop).
%% ty_possessive(xx, [p, h, g], Words, keep_or_drop).
%% ty_possessive(xx, [p, g, h], Words, keep_or_drop).
%% ty_possessive(xx, [g, h, p], Words, keep_or_drop).
%% ty_possessive(xx, [g, p, h], Words, keep_or_drop).

%%     ty_possessive_pronoun(L, Words, Possessor, Possessed)
%%                                     a possessive pronoun's words before
%%                                     the bare possessed, where the pronoun
%%                                     fits a Possessor condition and the
%%                                     possessed a Possessed one (`his',
%%                                     `sus', `la sua')
%% ty_possessive_pronoun(xx, Words, Possessor, Possessed).
%%   e.g. ty_possessive_pronoun(english, [my], [[1, sg]], [[]]).

%%     ty_possessive_alone(L, Words, Possessor)
%%                                     a possessive pronoun's words that
%%                                     stand for a possessed noun phrase,
%%                                     where the pronoun fits a Possessor
%%                                     condition (`mine', `hers': of(pron,
%%                                     np(one, N, def, [])), since 1.179.0)
%% ty_possessive_alone(xx, Words, Possessor).
%%   e.g. ty_possessive_alone(english, [mine], [[1, sg]]).

%%     ty_possessive_clitic(L)         the pronoun is a clitic on the
%%                                     possessed (Persian `سگش')
%%   (keep it where the language does this, else delete it)
ty_possessive_clitic(xx).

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
%% ty_pronoun(xx, Role, Words, Conditions).
%%   e.g. ty_pronoun(english, s, [i], [[1, sg]]).

%%     ty_pronoun_gender(L, System)    a third person's pronoun of the text
%%                                     takes the noun's gender (grammatical:
%%                                     Spanish `la' for `la casa') or the
%%                                     meaning's kind (natural, the default:
%%                                     English `it')
%%   (keep one, or none: natural is the default)
ty_pronoun_gender(xx, grammatical).
ty_pronoun_gender(xx, natural).

%%     ty_polite(L, Number, Key)       the agreement key a polite `you' of
%%                                     Number takes (Spanish sg, sg: `usted
%%                                     ve'; French sg, pl(2): `vous voyez')
%% ty_polite(xx, Number, Key).
%%   e.g. ty_polite(english, sg, pl).

%%     ty_pro_drop(L, Persons)         a subject pronoun may be no word (the
%%                                     verb's form tells it): written so of
%%                                     the Persons listed, read so of every
%%                                     person (Spanish `Veo al perro.')
%%   (keep the persons whose subject may be no word, or delete it)
ty_pro_drop(xx, [1, 2, 3]).

%%     ty_subject_unsaid(L, 3)         a clause of the third person may say
%%                                     no subject (since 1.86.0): its
%%                                     subject pron(3, sg, zero), someone
%%                                     the text does not name (`Took the
%%                                     joke well.')
%%   (keep it where a clause may say no subject, or delete it)
ty_subject_unsaid(xx, 3).

%%     ty_clitic(L, o)                 an object pronoun is a clitic in the
%%                                     verb's words, after the negation's
%%                                     (Spanish `no lo ve')
%%   (keep it where the language does this, else delete it)
ty_clitic(xx, o).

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
%% ty_clitic_after(xx, Join, Swaps).
%%   e.g. ty_clitic_after(spanish, stress, []).
