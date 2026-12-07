%% templates/italian.pl -- the template of Italian, for
%% library(reasoning/typology). Facts only; typology_load(italian) reads it.

%% The orders: subject, verb, object; the article, the noun, the adjectives.
ty_order(italian, clause, [s, v, o]).
ty_order(italian, np, [d, n, a]).

%% The nouns: Meaning, Gender, Animacy (person, animate, inanimate; a person is animate too), Singular, Plural.
ty_noun(italian, dog, m, animate, cane, cani).
ty_noun(italian, cat, m, animate, gatto, gatti).
%% `marzo', the month: a meaning of its own (templates/topics.pl).
ty_noun(italian, march_month, m, unknown, marzo, marzi).
ty_noun(italian, boy, m, person, ragazzo, ragazzi).
ty_noun(italian, girl, f, person, ragazza, ragazze).
ty_noun(italian, book, m, inanimate, libro, libri).
ty_noun(italian, mouse, m, animate, topo, topi).
ty_noun(italian, house, f, inanimate, casa, case).

%% The adjectives agree with the noun in gender and number.
ty_adjective(italian, big, any, sg, grande).
ty_adjective(italian, big, any, pl, grandi).
ty_adjective(italian, small, m, sg, piccolo).
ty_adjective(italian, small, f, sg, piccola).
ty_adjective(italian, small, m, pl, piccoli).
ty_adjective(italian, small, f, pl, piccole).
ty_adjective(italian, black, m, sg, nero).
ty_adjective(italian, black, f, sg, nera).
ty_adjective(italian, black, m, pl, neri).
ty_adjective(italian, black, f, pl, nere).
ty_adjective(italian, red, m, sg, rosso).
ty_adjective(italian, red, f, sg, rossa).
ty_adjective(italian, red, m, pl, rossi).
ty_adjective(italian, red, f, pl, rosse).

%% The verbs: the positive forms. The past is the passato remoto, as
%% corpus/vocabulary/italian.txt has it; the passato prossimo needs the
%% participle to agree with the subject, which the template has no slot for
%% yet.
ty_verb(italian, see, present, sg, pos, [vede]).
ty_verb(italian, see, present, pl, pos, [vedono]).
ty_verb(italian, see, past, sg, pos, [vide]).
ty_verb(italian, see, past, pl, pos, [videro]).
ty_verb(italian, sleep, present, sg, pos, [dorme]).
ty_verb(italian, sleep, present, pl, pos, [dormono]).
ty_verb(italian, sleep, past, sg, pos, [dormì]).
ty_verb(italian, sleep, past, pl, pos, [dormirono]).
%% THE INFINITIVE (since 1.97.0): no word begins it, its form a row of the
%% tense infinitive (the import's, from the vocabulary, the hand verbs'
%% here); the verbs whose object it may be are English's (WordNet's frame,
%% lexicon/vinf.txt, and the list), with the words a verb says before it
%% (`Il ragazzo tenta di vedere il cane.', `Inizia a correre.'); one of
%% purpose is `per' and it (`Il ragazzo dorme per vedere il cane.').
ty_verb(italian, see, infinitive, sg, pos, [vedere]).
ty_verb(italian, sleep, infinitive, sg, pos, [dormire]).
ty_verb_list(italian, infinitive, vinf).
ty_verb_list(italian, infinitive, [have, hope, need, prefer, decide, hate, remember, deserve]).
ty_infinitive_after(italian, try, [di]).
ty_infinitive_after(italian, decide, [di]).
ty_infinitive_after(italian, hope, [di]).
ty_infinitive_after(italian, remember, [di]).
ty_infinitive_after(italian, begin, [a]).
ty_infinitive_after(italian, start, [a]).
ty_infinitive_after(italian, learn, [a]).
ty_purpose_mark(italian, [per]).

%% The negative: `non' before the verb.
ty_negation(italian, any, any, [non], same).

%% The future, a word of its own; the passato prossimo, `avere' and the
%% participle (`ha visto', `non l'ha visto'), which agrees with an object
%% clitic of the third person before it (`l'ha vista', `li ha visti').
ty_verb(italian, see, future, sg, pos, ['vedrà']).
ty_verb(italian, see, future, pl, pos, [vedranno]).
ty_verb(italian, see, future, sg(1), pos, ['vedrò']).
ty_verb(italian, see, future, sg(2), pos, [vedrai]).
ty_verb(italian, see, future, pl(1), pos, [vedremo]).
ty_verb(italian, see, future, pl(2), pos, [vedrete]).
ty_verb(italian, sleep, future, sg, pos, ['dormirà']).
ty_verb(italian, sleep, future, pl, pos, [dormiranno]).
ty_verb(italian, sleep, future, sg(1), pos, ['dormirò']).
ty_verb(italian, sleep, future, sg(2), pos, [dormirai]).
ty_verb(italian, sleep, future, pl(1), pos, [dormiremo]).
ty_verb(italian, sleep, future, pl(2), pos, [dormirete]).
ty_tense_form(italian, perfect, sg, pos, [ha, participle]).
ty_tense_form(italian, perfect, pl, pos, [hanno, participle]).
ty_tense_form(italian, perfect, sg(1), pos, [ho, participle]).
ty_tense_form(italian, perfect, sg(2), pos, [hai, participle]).
ty_tense_form(italian, perfect, pl(1), pos, [abbiamo, participle]).
ty_tense_form(italian, perfect, pl(2), pos, [avete, participle]).
ty_participle(italian, see, visto).
ty_participle(italian, sleep, dormito).
ty_participle_ending(italian, f, sg, o, a).
ty_participle_ending(italian, m, pl, o, i).
ty_participle_ending(italian, f, pl, o, e).
ty_participle_agrees(italian, clitic).
%% The verbs whose passato prossimo takes `essere', the participle agreeing
%% with the subject (`La ragazza è andata', `I ragazzi sono andati').
ty_verb_class(italian, go, essere).
ty_verb_class(italian, come, essere).
ty_verb_class(italian, arrive, essere).
ty_verb_class(italian, return, essere).
ty_verb_class(italian, fall, essere).
ty_verb_class(italian, die, essere).
ty_verb_class(italian, enter, essere).
ty_verb_class(italian, become, essere).
ty_verb_class(italian, stay, essere).
ty_verb_class(italian, remain, essere).
ty_class_tense_form(italian, essere, perfect, sg, pos, ['è', participle(subject)]).
ty_class_tense_form(italian, essere, perfect, pl, pos, [sono, participle(subject)]).
ty_class_tense_form(italian, essere, perfect, sg(1), pos, [sono, participle(subject)]).
ty_class_tense_form(italian, essere, perfect, sg(2), pos, [sei, participle(subject)]).
ty_class_tense_form(italian, essere, perfect, pl(1), pos, [siamo, participle(subject)]).
ty_class_tense_form(italian, essere, perfect, pl(2), pos, [siete, participle(subject)]).
%% The future the import makes: a stated future's stem, else the
%% infinitive's (`parlare' `parlerà', `cercare' `cercherà', `mangiare'
%% `mangerà'), and each person's ending.
ty_ending(italian, future_stem, are, er).
ty_ending(italian, future_stem, care, cher).
ty_ending(italian, future_stem, gare, gher).
ty_ending(italian, future_stem, ciare, cer).
ty_ending(italian, future_stem, giare, ger).
ty_ending(italian, future_stem, ere, er).
ty_ending(italian, future_stem, ire, ir).
ty_ending(italian, future(sg), '', 'à').
ty_ending(italian, future(pl), '', anno).
ty_ending(italian, future(sg(1)), '', 'ò').
ty_ending(italian, future(sg(2)), '', ai).
ty_ending(italian, future(pl(1)), '', emo).
ty_ending(italian, future(pl(2)), '', ete).

%% The articles agree with the noun. A plural indefinite has none.
ty_article(italian, def, m, sg, il).
ty_article(italian, def, f, sg, la).
ty_article(italian, def, m, pl, i).
ty_article(italian, def, f, pl, le).
ty_article(italian, indef, m, sg, un).
ty_article(italian, indef, f, sg, una).
%% The article of a question (`Quale cane vede il ragazzo?').
ty_article(italian, which, any, sg, quale).
ty_article(italian, which, any, pl, quali).
%% THE DETERMINERS AND THE QUANTIFIERS (since 1.63.0): each a definiteness
%% of its own with its article's words, and the quantifier pronouns, a
%% quantifier and a kind (qp(Quantifier, Kind) in the IR), singular.
ty_article(italian, every, any, sg, ogni).
ty_article(italian, each, any, sg, ogni).
ty_article(italian, all, m, pl, 'tutti i').
ty_article(italian, all, f, pl, 'tutte le').
ty_article(italian, some, m, pl, alcuni).
ty_article(italian, some, f, pl, alcune).
ty_article(italian, any, any, sg, qualsiasi).
ty_article(italian, this, m, sg, questo).
ty_article(italian, this, f, sg, questa).
ty_article(italian, this, m, pl, questi).
ty_article(italian, this, f, pl, queste).
ty_article(italian, that, m, sg, quel).
ty_article(italian, that, f, sg, quella).
ty_article(italian, that, m, pl, quei).
ty_article(italian, that, f, pl, quelle).
ty_before(italian, quel, [[s, consonant], [z], [g, n], [p, s], [p, n], [x], [y]], quello, space).
ty_before(italian, quel, [[vowel], [h]], 'quell\'', joined).
ty_before(italian, quella, [[vowel], [h]], 'quell\'', joined).
ty_before(italian, quei, [[vowel], [h], [s, consonant], [z], [g, n], [p, s], [p, n], [x], [y]], quegli, space).
ty_quantifier_pronoun(italian, some, thing, [qualcosa]).
ty_quantifier_pronoun(italian, some, person, [qualcuno]).
ty_quantifier_pronoun(italian, every, thing, [tutto]).
ty_quantifier_pronoun(italian, every, person, [ognuno]).
ty_quantifier_pronoun(italian, this, thing, [questo]).
ty_quantifier_pronoun(italian, that, thing, [quello]).
%% SUBORDINATE CLAUSES (since 1.65.0): the words of each kind, and where
%% the clause may stand.
ty_subordinator(italian, if, [se]).
ty_subordinator(italian, when, [quando]).
ty_subordinator(italian, because, ['perché']).
ty_subordinate_first(italian).

%% The articles by the sound of the next word: `lo', `gli' and `uno' before
%% s and a consonant, z, gn, ps, pn, x and y; `l'' and `un'' before a vowel,
%% written joined to it (`l'avvocato', `un'amica'); `gli' before a vowel.
ty_letters(italian, vowel, [a, e, i, o, u, à, è, é, ì, ò, ù]).
ty_letters(italian, consonant, [b, c, d, f, g, h, j, k, l, m, n, p, q, r, s, t, v, w, x, y, z]).
ty_before(italian, il, [[s, consonant], [z], [g, n], [p, s], [p, n], [x], [y]], lo, space).
ty_before(italian, il, [[vowel], [h]], 'l\'', joined).
ty_before(italian, la, [[vowel], [h]], 'l\'', joined).
ty_before(italian, i, [[vowel], [h], [s, consonant], [z], [g, n], [p, s], [p, n], [x], [y]], gli, space).
ty_before(italian, un, [[s, consonant], [z], [g, n], [p, s], [p, n], [x], [y]], uno, space).
%% `e' is `ed' before a word that begins with e (since 1.60.0: `dorme ed è
%% piccola').
ty_before(italian, e, [[e], ['è'], ['é']], ed, space).
ty_before(italian, una, [[vowel]], 'un\'', joined).

%% The copula clause: subject, copula, predicate; `essere' for every kind
%% of predicate, the past the imperfetto.
ty_order(italian, copula, [s, c, p]).
ty_copula(italian, any, present, sg, pos, [è]).
ty_copula(italian, any, present, pl, pos, [sono]).
ty_copula(italian, any, present, sg, neg, [non, è]).
ty_copula(italian, any, present, pl, neg, [non, sono]).
ty_copula(italian, any, past, sg, pos, [era]).
ty_copula(italian, any, past, pl, pos, [erano]).
ty_copula(italian, any, past, sg, neg, [non, era]).
ty_copula(italian, any, past, pl, neg, [non, erano]).

%% Prepositions; the adjuncts at the clause's end. A preposition and the
%% article after it are one word: `nel', `nello', `nell'' joined to its
%% noun, `negli'; the same for `su', `a' and `da'.
ty_order(italian, pp, [p, x]).
ty_adjunct(italian, end).
%% A noun phrase's adposition phrase stands after it (since 1.83.0).
ty_noun_adposition(italian, after).
%% A noun before a noun (since 1.87.0): `giacche nere di pelle'.
ty_noun_modifier(italian, after([di])).
%% An adjective's adposition phrase after it (since 1.88.0).
ty_adjective_complement(italian, after).
%% An adverb that grades an adjective stands before it (since 1.90.0):
%% `molto grande'; `very' is one.
ty_adjective_adverb(italian, before).
%% A noun phrase's adjective with an adposition phrase stands where its
%% adjectives do, the last of them (since 1.91.0): `Un calice aderente all'ovario.'
ty_adjective_phrase_noun(italian, with).
ty_adposition(italian, of, [di]).
ty_adposition(italian, in, [in]).
ty_adposition(italian, on, [su]).
ty_adposition(italian, with, [con]).
ty_adposition(italian, to, [a]).
ty_adposition(italian, from, [da]).
%% The passive's agent (since 1.101.0), after from: a passive's adjunct of
%% da is its agent (ty_passive//2).
ty_adposition(italian, by, [da]).
ty_contraction(italian, [in, il], nel).
ty_contraction(italian, [in, lo], nello).
ty_contraction(italian, [in, 'l\''], 'nell\'').
ty_contraction(italian, [in, la], nella).
ty_contraction(italian, [in, i], nei).
ty_contraction(italian, [in, gli], negli).
ty_contraction(italian, [in, le], nelle).
ty_contraction(italian, [su, il], sul).
ty_contraction(italian, [su, lo], sullo).
ty_contraction(italian, [su, 'l\''], 'sull\'').
ty_contraction(italian, [su, la], sulla).
ty_contraction(italian, [su, i], sui).
ty_contraction(italian, [su, gli], sugli).
ty_contraction(italian, [su, le], sulle).
ty_contraction(italian, [a, il], al).
ty_contraction(italian, [a, lo], allo).
ty_contraction(italian, [a, 'l\''], 'all\'').
ty_contraction(italian, [a, la], alla).
ty_contraction(italian, [a, i], ai).
ty_contraction(italian, [a, gli], agli).
ty_contraction(italian, [a, le], alle).
ty_contraction(italian, [da, il], dal).
ty_contraction(italian, [da, lo], dallo).
ty_contraction(italian, [da, 'l\''], 'dall\'').
ty_contraction(italian, [da, la], dalla).
ty_contraction(italian, [da, i], dai).
ty_contraction(italian, [da, gli], dagli).
ty_contraction(italian, [da, le], dalle).
ty_adverb(italian, quickly, rapidamente).
ty_adverb(italian, slowly, lentamente).
ty_adverb(italian, today, oggi).
ty_adverb(italian, here, qui).
ty_adverb(italian, very, molto).

%% Questions: a yes or no question in the statement's order; a question
%% word at the front, the verb before the subject after it (`Cosa vede il
%% ragazzo?'), `dove è' written `dov'è'. `Chi vide la ragazza?' is who saw
%% the girl, so whom the girl saw has the subject first: `La ragazza chi
%% vide?'.
ty_question(italian, yes_no, clause, unchanged).
ty_question(italian, yes_no, copula, unchanged).
ty_question(italian, wh, clause, front(all)).
ty_question(italian, wh, copula, front(all)).
ty_wh(italian, front).
ty_wh(italian, after(s)).
ty_wh_word(italian, who, [chi]).
ty_wh_word(italian, what, [cosa]).
ty_wh_word(italian, where, [dove]).
ty_wh_word(italian, when, [quando]).
ty_contraction(italian, [dove, 'è'], 'dov\'è').

%% Relative clauses: the head, the marker, the clause (`il cane che il
%% ragazzo vede').
ty_order(italian, rel, [h, m, c]).
ty_relative(italian, any, [che], [[]]).

%% A verb's complement (`Il ragazzo pensa alla ragazza.'); the adposition
%% moves with its question word (`A cosa pensa il ragazzo?'). `guardare',
%% `aspettare' and `ascoltare' take a plain object.
ty_complement(italian, think, [a]).
ty_complement(italian, depend, [da]).
ty_complement_wh(italian, moves).

%% A relative clause's gap in an adposition phrase: the adposition moves
%% into the marker with `cui' (`la casa in cui il cane dorme', `la ragazza
%% a cui il ragazzo pensa').
ty_gap(italian, pp, moves).
ty_relative_pronoun(italian, [cui], [[]]).

%% The answer to a yes or no question (`Sì, il ragazzo vede il cane.').
ty_answer(italian, yes, ['sì']).
ty_answer(italian, no, [no]).

%% A possessor (`il cane del ragazzo'): the possessed, `di' with the
%% possessor's article, the possessor. `il cui' moves with the possessed
%% into the marker, its article the possessed's (`il ragazzo il cui cane
%% dorme', `la ragazza la cui casa').
ty_possessive(italian, [h, p, g], [di], keep).
ty_contraction(italian, [di, il], del).
ty_contraction(italian, [di, lo], dello).
ty_contraction(italian, [di, 'l\''], 'dell\'').
ty_contraction(italian, [di, la], della).
ty_contraction(italian, [di, i], dei).
ty_contraction(italian, [di, gli], degli).
ty_contraction(italian, [di, le], delle).
ty_gap(italian, poss, moves).
ty_relative_possessive(italian, [il, cui], [[m, sg]]).
ty_relative_possessive(italian, [la, cui], [[f, sg]]).
ty_relative_possessive(italian, [i, cui], [[m, pl]]).
ty_relative_possessive(italian, [le, cui], [[f, pl]]).

%% A possessive pronoun with the possessed's article (`il mio cane', `la sua
%% casa', `i loro cani'): `mio', `tuo', `suo' of one possessor and `nostro',
%% `vostro' of several, agreeing with the possessed; `loro' of several of
%% the third person.
ty_possessive_pronoun(italian, [il, mio], [[1, sg]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, mia], [[1, sg]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, miei], [[1, sg]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, mie], [[1, sg]], [[f, pl]]).
ty_possessive_pronoun(italian, [il, tuo], [[2, sg]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, tua], [[2, sg]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, tuoi], [[2, sg]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, tue], [[2, sg]], [[f, pl]]).
ty_possessive_pronoun(italian, [il, suo], [[3, sg], [polite, sg]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, sua], [[3, sg], [polite, sg]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, suoi], [[3, sg], [polite, sg]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, sue], [[3, sg], [polite, sg]], [[f, pl]]).
ty_possessive_pronoun(italian, [il, nostro], [[1, pl]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, nostra], [[1, pl]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, nostri], [[1, pl]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, nostre], [[1, pl]], [[f, pl]]).
ty_possessive_pronoun(italian, [il, vostro], [[2, pl], [polite, pl]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, vostra], [[2, pl], [polite, pl]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, vostri], [[2, pl], [polite, pl]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, vostre], [[2, pl], [polite, pl]], [[f, pl]]).
ty_possessive_pronoun(italian, [il, loro], [[3, pl]], [[m, sg]]).
ty_possessive_pronoun(italian, [la, loro], [[3, pl]], [[f, sg]]).
ty_possessive_pronoun(italian, [i, loro], [[3, pl]], [[m, pl]]).
ty_possessive_pronoun(italian, [le, loro], [[3, pl]], [[f, pl]]).

%% Personal pronouns: a subject's, which the verb's form makes no word for
%% the first and the second persons (`Vedo il cane.'), and may make none
%% for the third (`Dorme.'); an object's, a clitic in the verb's words (`La
%% ragazza lo vede.', `Non la vedo.'; `lo' is `l'' before a vowel, as
%% `il'); and an adposition's (`con lei', `a lui').
ty_pronoun(italian, s, [io], [[1, sg]]).
ty_pronoun(italian, s, [tu], [[2, sg]]).
ty_pronoun(italian, s, [lui], [[3, sg, m]]).
ty_pronoun(italian, s, [lei], [[3, sg, f], [polite, sg]]).
ty_pronoun(italian, s, [noi], [[1, pl]]).
ty_pronoun(italian, s, [voi], [[2, pl], [polite, pl]]).
ty_pronoun(italian, s, [loro], [[3, pl]]).
ty_pronoun(italian, o, [mi], [[1, sg]]).
ty_pronoun(italian, o, [ti], [[2, sg]]).
ty_pronoun(italian, o, [lo], [[3, sg, m], [3, sg, n]]).
ty_pronoun(italian, o, [la], [[3, sg, f], [polite, sg]]).
ty_pronoun(italian, o, [ci], [[1, pl]]).
ty_pronoun(italian, o, [vi], [[2, pl], [polite, pl]]).
ty_pronoun(italian, o, [li], [[3, pl, m], [3, pl, n]]).
ty_pronoun(italian, o, [le], [[3, pl, f]]).
ty_pronoun(italian, j, [me], [[1, sg]]).
ty_pronoun(italian, j, [te], [[2, sg]]).
ty_pronoun(italian, j, [lui], [[3, sg, m], [3, sg, n]]).
ty_pronoun(italian, j, [lei], [[3, sg, f], [polite, sg]]).
ty_pronoun(italian, j, [noi], [[1, pl]]).
ty_pronoun(italian, j, [voi], [[2, pl], [polite, pl]]).
ty_pronoun(italian, j, [loro], [[3, pl]]).
ty_before(italian, lo, [[vowel], [h]], 'l\'', joined).
ty_pro_drop(italian, [1, 2]).
%% The polite `you': one person is `Lei' with the third person's form and
%% clitic (`Lei vede il cane.', `La vedo.', `il suo cane'), several `voi' with
%% the second plural's; it is never dropped.
ty_polite(italian, sg, sg).
ty_polite(italian, pl, pl(2)).
ty_clitic(italian, o).
%% A positive command's clitic after its verb, in one word (since 1.220.0:
%% `Vedilo.', `Guardala.').
ty_clitic_after(italian, joined, []).

%% The first and the second persons of the verbs above (the import gives
%% every other verb's from the vocabulary), and of the copula; a negative
%% is `non' before the positive.
ty_verb(italian, see, present, sg(1), pos, [vedo]).
ty_verb(italian, see, present, sg(2), pos, [vedi]).
ty_verb(italian, see, present, pl(1), pos, [vediamo]).
ty_verb(italian, see, present, pl(2), pos, [vedete]).
ty_verb(italian, see, past, sg(1), pos, [vidi]).
ty_verb(italian, see, past, sg(2), pos, [vedesti]).
ty_verb(italian, see, past, pl(1), pos, [vedemmo]).
ty_verb(italian, see, past, pl(2), pos, [vedeste]).
ty_verb(italian, sleep, present, sg(1), pos, [dormo]).
ty_verb(italian, sleep, present, sg(2), pos, [dormi]).
ty_verb(italian, sleep, present, pl(1), pos, [dormiamo]).
ty_verb(italian, sleep, present, pl(2), pos, [dormite]).
ty_verb(italian, sleep, past, sg(1), pos, [dormii]).
ty_verb(italian, sleep, past, sg(2), pos, [dormisti]).
ty_verb(italian, sleep, past, pl(1), pos, [dormimmo]).
ty_verb(italian, sleep, past, pl(2), pos, [dormiste]).
ty_copula(italian, any, present, sg(1), pos, [sono]).
ty_copula(italian, any, present, sg(2), pos, [sei]).
ty_copula(italian, any, present, pl(1), pos, [siamo]).
ty_copula(italian, any, present, pl(2), pos, [siete]).
ty_copula(italian, any, past, sg(1), pos, [ero]).
ty_copula(italian, any, past, sg(2), pos, [eri]).
ty_copula(italian, any, past, pl(1), pos, [eravamo]).
ty_copula(italian, any, past, pl(2), pos, [eravate]).

%% A pronoun of the text takes the gender of the noun it stands for (a
%% house is `la', a book `lo').
ty_pronoun_gender(italian, grammatical).

%% The copula's future and perfect (`sarà', `è stato'); `stato' agrees
%% with the subject (`agree(stato)': `è stata', `sono stati'); the negative
%% is `non' before them.
ty_copula(italian, any, future, sg, pos, [sarà]).
ty_copula(italian, any, future, pl, pos, [saranno]).
ty_copula(italian, any, future, sg(1), pos, [sarò]).
ty_copula(italian, any, future, sg(2), pos, [sarai]).
ty_copula(italian, any, future, pl(1), pos, [saremo]).
ty_copula(italian, any, future, pl(2), pos, [sarete]).
ty_copula(italian, any, perfect, sg, pos, [è, agree(stato)]).
ty_copula(italian, any, perfect, pl, pos, [sono, agree(stato)]).
ty_copula(italian, any, perfect, sg(1), pos, [sono, agree(stato)]).
ty_copula(italian, any, perfect, sg(2), pos, [sei, agree(stato)]).
ty_copula(italian, any, perfect, pl(1), pos, [siamo, agree(stato)]).
ty_copula(italian, any, perfect, pl(2), pos, [siete, agree(stato)]).

%% The imperfect and the conditional of the hand verbs; the import makes
%% the others' (templates/italian-words.pl): the imperfect's singular of
%% the infinitive (`are' `ava', `ere' `eva', `ire' `iva') and its persons
%% of the singular (`vedeva' `vedevo'), the conditional's on the future's
%% stem (`vedr' `vedrebbe'). The pluperfect, `avere' in the imperfect and
%% the participle, or for a class of `essere' verbs `essere' and the
%% participle that agrees with the subject (`era andata'). The copula's
%% past is its imperfect already (`era'), so its imperfect is written as
%% its past.
ty_verb(italian, see, imperfect, sg, pos, [vedeva]).
ty_verb(italian, see, imperfect, pl, pos, [vedevano]).
ty_verb(italian, see, imperfect, sg(1), pos, [vedevo]).
ty_verb(italian, see, imperfect, sg(2), pos, [vedevi]).
ty_verb(italian, see, imperfect, pl(1), pos, [vedevamo]).
ty_verb(italian, see, imperfect, pl(2), pos, [vedevate]).
ty_verb(italian, sleep, imperfect, sg, pos, [dormiva]).
ty_verb(italian, sleep, imperfect, pl, pos, [dormivano]).
ty_verb(italian, sleep, imperfect, sg(1), pos, [dormivo]).
ty_verb(italian, sleep, imperfect, sg(2), pos, [dormivi]).
ty_verb(italian, sleep, imperfect, pl(1), pos, [dormivamo]).
ty_verb(italian, sleep, imperfect, pl(2), pos, [dormivate]).
ty_verb(italian, see, conditional, sg, pos, [vedrebbe]).
ty_verb(italian, see, conditional, pl, pos, [vedrebbero]).
ty_verb(italian, see, conditional, sg(1), pos, [vedrei]).
ty_verb(italian, see, conditional, sg(2), pos, [vedresti]).
ty_verb(italian, see, conditional, pl(1), pos, [vedremmo]).
ty_verb(italian, see, conditional, pl(2), pos, [vedreste]).
ty_verb(italian, sleep, conditional, sg, pos, [dormirebbe]).
ty_verb(italian, sleep, conditional, pl, pos, [dormirebbero]).
ty_verb(italian, sleep, conditional, sg(1), pos, [dormirei]).
ty_verb(italian, sleep, conditional, sg(2), pos, [dormiresti]).
ty_verb(italian, sleep, conditional, pl(1), pos, [dormiremmo]).
ty_verb(italian, sleep, conditional, pl(2), pos, [dormireste]).
ty_ending(italian, imperfect, are, ava).
ty_ending(italian, imperfect, ere, eva).
ty_ending(italian, imperfect, ire, iva).
ty_ending(italian, imperfect, fare, faceva).
ty_ending(italian, imperfect, dire, diceva).
ty_ending(italian, imperfect, bere, beveva).
ty_ending(italian, imperfect, orre, oneva).
ty_ending(italian, imperfect, urre, uceva).
ty_ending(italian, imperfect, arre, aeva).
ty_ending(italian, imperfect(pl), a, ano).
ty_ending(italian, imperfect(sg(1)), a, o).
ty_ending(italian, imperfect(sg(2)), a, i).
ty_ending(italian, imperfect(pl(1)), a, amo).
ty_ending(italian, imperfect(pl(2)), a, ate).
ty_ending(italian, conditional(sg), '', ebbe).
ty_ending(italian, conditional(pl), '', ebbero).
ty_ending(italian, conditional(sg(1)), '', ei).
ty_ending(italian, conditional(sg(2)), '', esti).
ty_ending(italian, conditional(pl(1)), '', emmo).
ty_ending(italian, conditional(pl(2)), '', este).
ty_tense_form(italian, pluperfect, sg, pos, [aveva, participle]).
ty_tense_form(italian, pluperfect, pl, pos, [avevano, participle]).
ty_tense_form(italian, pluperfect, sg(1), pos, [avevo, participle]).
ty_tense_form(italian, pluperfect, sg(2), pos, [avevi, participle]).
ty_tense_form(italian, pluperfect, pl(1), pos, [avevamo, participle]).
ty_tense_form(italian, pluperfect, pl(2), pos, [avevate, participle]).
%% THE PASSIVE (since 1.101.0): essere and the participle, which agrees with
%% the subject (`La casa fu costruita.').
ty_tense_form(italian, pass(present), sg, pos, ['è', participle(subject)]).
ty_tense_form(italian, pass(present), pl, pos, [sono, participle(subject)]).
ty_tense_form(italian, pass(past), sg, pos, [fu, participle(subject)]).
ty_tense_form(italian, pass(past), pl, pos, [furono, participle(subject)]).
%% The perfect passive (since 1.106.0): essere, `stato' and the participle,
%% both agreeing with the subject (`La ragazza è stata vista.').
ty_tense_form(italian, pass(perfect), sg, pos, ['è', agree(stato), participle(subject)]).
ty_tense_form(italian, pass(perfect), pl, pos, [sono, agree(stato), participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, sg, pos, [era, participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, pl, pos, [erano, participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, sg(1), pos, [ero, participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, sg(2), pos, [eri, participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, pl(1), pos, [eravamo, participle(subject)]).
ty_class_tense_form(italian, essere, pluperfect, pl(2), pos, [eravate, participle(subject)]).
ty_tense_like(italian, copula, imperfect, past).
ty_copula(italian, any, conditional, sg, pos, [sarebbe]).
ty_copula(italian, any, conditional, pl, pos, [sarebbero]).
ty_copula(italian, any, conditional, sg(1), pos, [sarei]).
ty_copula(italian, any, conditional, sg(2), pos, [saresti]).
ty_copula(italian, any, conditional, pl(1), pos, [saremmo]).
ty_copula(italian, any, conditional, pl(2), pos, [sareste]).
ty_copula(italian, any, pluperfect, sg, pos, [era, agree(stato)]).
ty_copula(italian, any, pluperfect, pl, pos, [erano, agree(stato)]).
ty_copula(italian, any, pluperfect, sg(1), pos, [ero, agree(stato)]).
ty_copula(italian, any, pluperfect, sg(2), pos, [eri, agree(stato)]).
ty_copula(italian, any, pluperfect, pl(1), pos, [eravamo, agree(stato)]).
ty_copula(italian, any, pluperfect, pl(2), pos, [eravate, agree(stato)]).

%% The word before the last item of a list: a predicate's adjectives
%% (`small and black'), noun phrases (`the boy and the girl'), clauses.
ty_and(italian, [e]).
%% The other conjunctions (since 1.59.0): `or', `but'.
ty_conjunction(italian, or, [o]).
ty_conjunction(italian, but, [ma]).

%% A month takes no definite article (`in marzo').
ty_bare_topic(italian, month).

%% A COMMAND (since 1.218.0): the second person's (tu), and denied `non'
%% and the infinitive (`Non aprire la porta.'). Its positive form (since
%% 1.220.0) ty_form_rule/7 makes of the present's third person: a verb in
%% -are keeps it (`Guarda il cane.', `Parla!'), one in -ere and -ire takes
%% i for its e (`Apri la porta.', `Leggi il libro.', `Vedi'); through
%% 1.219.0 it was the second person's form, `Guardi', which reads as a
%% statement.
ty_tense_form(italian, imperative, sg(2), pos, [made(imperative, sg(2))]).
ty_form_rule(italian, imperative, sg(2), form(present, sg), a, a, none).
ty_form_rule(italian, imperative, sg(2), form(present, sg), e, i, none).
ty_tense_form(italian, imperative, sg(2), neg, [non, form(infinitive, sg)]).
