%% templates/spanish.pl -- the template of Spanish, for
%% library(reasoning/typology). Facts only; typology_load(spanish) reads it.

%% The orders: subject, verb, object; the article, the noun, the adjectives.
ty_order(spanish, clause, [s, v, o]).
ty_order(spanish, np, [d, n, a]).

%% The nouns: Meaning, Gender, Animacy (person, animate, inanimate; a person is animate too), Singular, Plural.
ty_noun(spanish, dog, m, animate, perro, perros).
ty_noun(spanish, cat, m, animate, gato, gatos).
%% `marzo', the month: a meaning of its own (templates/topics.pl).
ty_noun(spanish, march_month, m, unknown, marzo, marzos).
ty_noun(spanish, boy, m, person, niño, niños).
ty_noun(spanish, girl, f, person, niña, niñas).
ty_noun(spanish, book, m, inanimate, libro, libros).
ty_noun(spanish, mouse, m, animate, ratón, ratones).
ty_noun(spanish, house, f, inanimate, casa, casas).

%% The adjectives agree with the noun in gender and number.
ty_adjective(spanish, big, any, sg, grande).
ty_adjective(spanish, big, any, pl, grandes).
ty_adjective(spanish, small, m, sg, pequeño).
ty_adjective(spanish, small, f, sg, pequeña).
ty_adjective(spanish, small, m, pl, pequeños).
ty_adjective(spanish, small, f, pl, pequeñas).
ty_adjective(spanish, black, m, sg, negro).
ty_adjective(spanish, black, f, sg, negra).
ty_adjective(spanish, black, m, pl, negros).
ty_adjective(spanish, black, f, pl, negras).
ty_adjective(spanish, red, m, sg, rojo).
ty_adjective(spanish, red, f, sg, roja).
ty_adjective(spanish, red, m, pl, rojos).
ty_adjective(spanish, red, f, pl, rojas).

%% The verbs: the positive forms. The pretérito is the past.
ty_verb(spanish, see, present, sg, pos, [ve]).
ty_verb(spanish, see, present, pl, pos, [ven]).
ty_verb(spanish, see, past, sg, pos, [vio]).
ty_verb(spanish, see, past, pl, pos, [vieron]).
ty_verb(spanish, sleep, present, sg, pos, [duerme]).
ty_verb(spanish, sleep, present, pl, pos, [duermen]).
ty_verb(spanish, sleep, past, sg, pos, [durmió]).
ty_verb(spanish, sleep, past, pl, pos, [durmieron]).
%% THE INFINITIVE (since 1.97.0): no word begins it, its form a row of the
%% tense infinitive (the import's, from the vocabulary, the hand verbs'
%% here); the verbs whose object it may be are English's (WordNet's frame,
%% lexicon/vinf.txt, and the list), with the words a verb says before it
%% (`El niño tiene que ver al perro.', `Empieza a correr.'); one of
%% purpose is `para' and it (`El niño duerme para ver al perro.').
ty_verb(spanish, see, infinitive, sg, pos, [ver]).
ty_verb(spanish, sleep, infinitive, sg, pos, [dormir]).
ty_verb_list(spanish, infinitive, vinf).
ty_verb_list(spanish, infinitive, [have, hope, need, prefer, decide, hate, remember, deserve]).
ty_infinitive_after(spanish, have, [que]).
ty_infinitive_after(spanish, begin, [a]).
ty_infinitive_after(spanish, start, [a]).
ty_infinitive_after(spanish, learn, [a]).
ty_purpose_mark(spanish, [para]).

%% The negative: `no' before the verb.
ty_negation(spanish, any, any, [no], same).

%% The future, a word of its own; the perfect, `haber' and the participle
%% (`ha visto', `no lo ha visto'). The import gives the vocabulary's verbs
%% their participles and futures.
ty_verb(spanish, see, future, sg, pos, ['verá']).
ty_verb(spanish, see, future, pl, pos, ['verán']).
ty_verb(spanish, see, future, sg(1), pos, ['veré']).
ty_verb(spanish, see, future, sg(2), pos, ['verás']).
ty_verb(spanish, see, future, pl(1), pos, [veremos]).
ty_verb(spanish, see, future, pl(2), pos, ['veréis']).
ty_verb(spanish, sleep, future, sg, pos, ['dormirá']).
ty_verb(spanish, sleep, future, pl, pos, ['dormirán']).
ty_verb(spanish, sleep, future, sg(1), pos, ['dormiré']).
ty_verb(spanish, sleep, future, sg(2), pos, ['dormirás']).
ty_verb(spanish, sleep, future, pl(1), pos, [dormiremos]).
ty_verb(spanish, sleep, future, pl(2), pos, ['dormiréis']).
ty_tense_form(spanish, perfect, sg, pos, [ha, participle]).
ty_tense_form(spanish, perfect, pl, pos, [han, participle]).
ty_tense_form(spanish, perfect, sg(1), pos, [he, participle]).
ty_tense_form(spanish, perfect, sg(2), pos, [has, participle]).
ty_tense_form(spanish, perfect, pl(1), pos, [hemos, participle]).
ty_tense_form(spanish, perfect, pl(2), pos, ['habéis', participle]).
ty_participle(spanish, see, visto).
ty_participle(spanish, sleep, dormido).
%% The future the import makes: a stated future's stem, else the
%% infinitive's (`ver' `verá'; `tener' `tendrá'), and each person's ending.
ty_ending(spanish, future_stem, '', '').
ty_ending(spanish, future_stem, tener, tendr).
ty_ending(spanish, future_stem, poner, pondr).
ty_ending(spanish, future_stem, venir, vendr).
ty_ending(spanish, future_stem, salir, saldr).
ty_ending(spanish, future_stem, valer, valdr).
ty_ending(spanish, future_stem, hacer, har).
ty_ending(spanish, future_stem, decir, dir).
ty_ending(spanish, future_stem, poder, podr).
ty_ending(spanish, future_stem, querer, querr).
ty_ending(spanish, future_stem, saber, sabr).
ty_ending(spanish, future_stem, caber, cabr).
ty_ending(spanish, future_stem, haber, habr).
ty_ending(spanish, future(sg), '', 'á').
ty_ending(spanish, future(pl), '', 'án').
ty_ending(spanish, future(sg(1)), '', 'é').
ty_ending(spanish, future(sg(2)), '', 'ás').
ty_ending(spanish, future(pl(1)), '', emos).
ty_ending(spanish, future(pl(2)), '', 'éis').

%% The articles agree with the noun. A plural indefinite has none.
ty_article(spanish, def, m, sg, el).
ty_article(spanish, def, f, sg, la).
ty_article(spanish, def, m, pl, los).
ty_article(spanish, def, f, pl, las).
ty_article(spanish, indef, m, sg, un).
ty_article(spanish, indef, f, sg, una).
%% The article of a question (`¿Qué perro ve el niño?').
ty_article(spanish, which, any, any, 'qué').
%% THE DETERMINERS AND THE QUANTIFIERS (since 1.63.0): each a definiteness
%% of its own with its article's words, and the quantifier pronouns, a
%% quantifier and a kind (qp(Quantifier, Kind) in the IR), singular.
%% A negative one (`nadie', `ningún') wants the verb's `no' after the verb:
%% not yet.
ty_article(spanish, every, any, sg, cada).
ty_article(spanish, each, any, sg, cada).
ty_article(spanish, all, m, pl, 'todos los').
ty_article(spanish, all, f, pl, 'todas las').
ty_article(spanish, some, m, sg, 'algún').
ty_article(spanish, some, f, sg, alguna).
ty_article(spanish, some, m, pl, algunos).
ty_article(spanish, some, f, pl, algunas).
ty_article(spanish, any, any, sg, cualquier).
ty_article(spanish, this, m, sg, este).
ty_article(spanish, this, f, sg, esta).
ty_article(spanish, this, m, pl, estos).
ty_article(spanish, this, f, pl, estas).
ty_article(spanish, that, m, sg, ese).
ty_article(spanish, that, f, sg, esa).
ty_article(spanish, that, m, pl, esos).
ty_article(spanish, that, f, pl, esas).
ty_quantifier_pronoun(spanish, some, thing, [algo]).
ty_quantifier_pronoun(spanish, some, person, [alguien]).
ty_quantifier_pronoun(spanish, every, thing, [todo]).
ty_quantifier_pronoun(spanish, every, person, [todo, el, mundo]).
ty_quantifier_pronoun(spanish, this, thing, [esto]).
ty_quantifier_pronoun(spanish, that, thing, [eso]).
%% SUBORDINATE CLAUSES (since 1.65.0): the words of each kind, and where
%% the clause may stand.
ty_subordinator(spanish, if, [si]).
ty_subordinator(spanish, when, [cuando]).
ty_subordinator(spanish, because, [porque]).
ty_subordinate_first(spanish).

%% The personal `a': before an animate object that is definite or
%% singular (`ve al perro', `ve a una niña'; `ve perros', `ve un libro').
ty_mark(spanish, o, before, a, [[animate, def], [animate, sg]]).

%% `a el' is written `al'.
ty_contraction(spanish, [a, el], al).

%% A feminine noun that begins with a stressed `a' takes `el' and `un' in
%% the singular (`el agua', `un arma'; `las aguas', `la amiga'). Stress is
%% not in the spelling, so the words are named, each to its end.
ty_before(spanish, la, [[a, g, u, a, end], [á, g, u, i, l, a, end], [h, a, m, b, r, e, end],
                        [a, l, m, a, end], [a, r, m, a, end], [a, u, l, a, end],
                        [h, a, c, h, a, end], [á, r, e, a, end], [h, a, b, l, a, end]], el, space).
ty_before(spanish, una, [[a, g, u, a, end], [á, g, u, i, l, a, end], [h, a, m, b, r, e, end],
                         [a, l, m, a, end], [a, r, m, a, end], [a, u, l, a, end],
                         [h, a, c, h, a, end], [á, r, e, a, end], [h, a, b, l, a, end]], un, space).

%% The copula clause: subject, copula, predicate. `ser' for a quality and
%% a noun (`el perro es grande'), `estar' for a place (`el perro está en la
%% casa'); the past is the imperfect, the past of a state.
ty_order(spanish, copula, [s, c, p]).
ty_copula(spanish, adj, present, sg, pos, [es]).
ty_copula(spanish, adj, present, pl, pos, [son]).
ty_copula(spanish, adj, past, sg, pos, [era]).
ty_copula(spanish, adj, past, pl, pos, [eran]).
ty_copula(spanish, np, present, sg, pos, [es]).
ty_copula(spanish, np, present, pl, pos, [son]).
ty_copula(spanish, np, past, sg, pos, [era]).
ty_copula(spanish, np, past, pl, pos, [eran]).
ty_copula(spanish, pp, present, sg, pos, [está]).
ty_copula(spanish, pp, present, pl, pos, [están]).
ty_copula(spanish, pp, past, sg, pos, [estaba]).
ty_copula(spanish, pp, past, pl, pos, [estaban]).
ty_copula(spanish, adj, present, sg, neg, [no, es]).
ty_copula(spanish, adj, present, pl, neg, [no, son]).
ty_copula(spanish, adj, past, sg, neg, [no, era]).
ty_copula(spanish, adj, past, pl, neg, [no, eran]).
ty_copula(spanish, np, present, sg, neg, [no, es]).
ty_copula(spanish, np, present, pl, neg, [no, son]).
ty_copula(spanish, np, past, sg, neg, [no, era]).
ty_copula(spanish, np, past, pl, neg, [no, eran]).
ty_copula(spanish, pp, present, sg, neg, [no, está]).
ty_copula(spanish, pp, present, pl, neg, [no, están]).
ty_copula(spanish, pp, past, sg, neg, [no, estaba]).
ty_copula(spanish, pp, past, pl, neg, [no, estaban]).

%% Prepositions; the adjuncts at the clause's end; `de el' is `del'.
ty_order(spanish, pp, [p, x]).
ty_adjunct(spanish, end).
%% A noun phrase's adposition phrase stands after it (since 1.83.0).
ty_noun_adposition(spanish, after).
%% A noun before a noun (since 1.87.0): `chaquetas negras de cuero'.
ty_noun_modifier(spanish, after([de])).
%% An adjective's adposition phrase after it (since 1.88.0): `Él era
%% consciente del peligro.'
ty_adjective_complement(spanish, after).
%% An adverb that grades an adjective stands before it (since 1.90.0):
%% `muy grande'; `very' is one.
ty_adjective_adverb(spanish, before).
%% A noun phrase's adjective with an adposition phrase stands where its
%% adjectives do, the last of them (since 1.91.0): `Un cáliz adnato al ovario.'
ty_adjective_phrase_noun(spanish, with).
ty_adposition(spanish, of, [de]).
ty_adposition(spanish, in, [en]).
ty_adposition(spanish, on, [sobre]).
ty_adposition(spanish, with, [con]).
ty_adposition(spanish, to, [a]).
ty_adposition(spanish, from, [de]).
%% The passive's agent (since 1.101.0).
ty_adposition(spanish, by, [por]).
ty_contraction(spanish, [de, el], del).
ty_adverb(spanish, quickly, rápidamente).
ty_adverb(spanish, slowly, lentamente).
ty_adverb(spanish, today, hoy).
ty_adverb(spanish, here, aquí).
ty_adverb(spanish, very, muy).

%% A word with several meanings in one place: `a' after a verb and before an
%% animate noun is the object's mark (`ve al perro'); anywhere else it is
%% `to' (`ve a un libro': sees, to a book). A possessive pronoun may stand
%% between (`ve a su perro'). The lookback may pass over the
%% subject of a question (`¿Ve el niño al perro?'), and before `quién' it is
%% the mark with no verb before it (`¿A quién ve el niño?').
ty_sense(spanish, a, mark(o), [class(verb)], [opt(class(article)), opt(class(possessive)), class(noun, animate)]).
ty_sense(spanish, a, mark(o), [class(noun), opt(class(article)), class(verb)],
         [opt(class(article)), opt(class(possessive)), class(noun, animate)]).
%% After `y' or `o' it is the mark again (since 1.59.0: `ve al perro y a
%% la niña', each item of a coordinated object taking the mark).
ty_sense(spanish, a, mark(o), [y], [opt(class(article)), opt(class(possessive)), class(noun, animate)]).
ty_sense(spanish, a, mark(o), [o], [opt(class(article)), opt(class(possessive)), class(noun, animate)]).
%% Before a person's name it is the mark too (since 1.62.0: `ve a Juan'),
%% and before a place's it is `to' (`va a Madrid').
ty_sense(spanish, a, mark(o), [class(verb)], [class(name, animate)]).
ty_sense(spanish, a, mark(o), [class(noun), opt(class(article)), class(verb)], [class(name, animate)]).
ty_sense(spanish, a, mark(o), [y], [class(name, animate)]).
ty_sense(spanish, a, mark(o), [o], [class(name, animate)]).
%% Before a person's quantifier pronoun, and before `todos los', it is the
%% mark too (since 1.63.0: `ve a alguien', `ve a todos los niños').
ty_sense(spanish, a, mark(o), [class(verb)], [alguien]).
ty_sense(spanish, a, mark(o), [class(verb)], [todo, el, mundo]).
ty_sense(spanish, a, mark(o), [class(verb)], [todos, los, class(noun, animate)]).
ty_sense(spanish, a, mark(o), [class(verb)], [todas, las, class(noun, animate)]).
ty_sense(spanish, a, mark(o), [], ['quién']).
ty_sense(spanish, a, mark(o), [], ['qué', class(noun, animate)]).
%% Before `cuyo' and an animate noun it is the mark too (`el niño a cuyo
%% perro ve la niña').
ty_sense(spanish, a, mark(o), [], [cuyo, class(noun, animate)]).
ty_sense(spanish, a, mark(o), [], [cuya, class(noun, animate)]).
ty_sense(spanish, a, mark(o), [], [cuyos, class(noun, animate)]).
ty_sense(spanish, a, mark(o), [], [cuyas, class(noun, animate)]).
ty_sense(spanish, a, adposition(to), [], []).

%% Questions: `¿' and `?'; a yes or no question in the statement's order,
%% or with the verb before the subject (`¿Ve el niño al perro?'); a
%% question word at the front, the verb before the subject after it.
ty_question_mark(spanish, '¿', '?').
ty_question(spanish, yes_no, clause, unchanged).
ty_question(spanish, yes_no, clause, front(all)).
ty_question(spanish, yes_no, copula, unchanged).
ty_question(spanish, yes_no, copula, front(all)).
ty_question(spanish, wh, clause, front(all)).
ty_question(spanish, wh, copula, front(all)).
ty_wh(spanish, front).
ty_wh_word(spanish, who, ['quién']).
ty_wh_word(spanish, what, ['qué']).
ty_wh_word(spanish, where, ['dónde']).
ty_wh_word(spanish, when, ['cuándo']).

%% Relative clauses: the head, the marker, the clause (`el perro que el
%% niño ve').
ty_order(spanish, rel, [h, m, c]).
ty_relative(spanish, any, [que], [[]]).

%% A verb's complement (`El niño piensa en la niña.'); the adposition moves
%% with its question word (`¿En qué piensa el niño?'). `mirar', `esperar'
%% and `escuchar' take a plain object (`El niño mira al perro.').
ty_complement(spanish, think, [en]).
ty_complement(spanish, depend, [de]).
ty_complement(spanish, dream, [con]).
ty_complement_wh(spanish, moves).

%% A relative clause's gap in an adposition phrase: the adposition moves
%% into the marker with the article of the head and `que' (`la casa en la
%% que el perro duerme', `la niña en la que el niño piensa'); `en que' is
%% read.
ty_gap(spanish, pp, moves).
ty_relative_pronoun(spanish, [el, que], [[m, sg]]).
ty_relative_pronoun(spanish, [la, que], [[f, sg]]).
ty_relative_pronoun(spanish, [los, que], [[m, pl]]).
ty_relative_pronoun(spanish, [las, que], [[f, pl]]).
ty_relative_pronoun(spanish, [que], [[]]).

%% The answer to a yes or no question (`Sí, el niño ve al perro.').
ty_answer(spanish, yes, ['sí']).
ty_answer(spanish, no, [no]).

%% A possessor (`el perro del niño'): the possessed, `de', the possessor.
%% `cuyo' moves with the possessed into the marker and agrees with it (`el
%% niño cuyo perro duerme', `el niño cuyas niñas duermen').
ty_possessive(spanish, [h, p, g], [de], keep).
ty_gap(spanish, poss, moves).
ty_relative_possessive(spanish, [cuyo], [[m, sg]]).
ty_relative_possessive(spanish, [cuya], [[f, sg]]).
ty_relative_possessive(spanish, [cuyos], [[m, pl]]).
ty_relative_possessive(spanish, [cuyas], [[f, pl]]).

%% A possessive pronoun (`mi perro', `su perro', `sus perros'): by the
%% possessor's person and number (`su' is any third person's) and the
%% possessed's number, `nuestro' and `vuestro' by its gender too.
ty_possessive_pronoun(spanish, [mi], [[1, sg]], [[sg]]).
ty_possessive_pronoun(spanish, [mis], [[1, sg]], [[pl]]).
ty_possessive_pronoun(spanish, [tu], [[2, sg]], [[sg]]).
ty_possessive_pronoun(spanish, [tus], [[2, sg]], [[pl]]).
ty_possessive_pronoun(spanish, [su], [[3], [polite]], [[sg]]).
ty_possessive_pronoun(spanish, [sus], [[3], [polite]], [[pl]]).
ty_possessive_pronoun(spanish, [nuestro], [[1, pl]], [[m, sg]]).
ty_possessive_pronoun(spanish, [nuestra], [[1, pl]], [[f, sg]]).
ty_possessive_pronoun(spanish, [nuestros], [[1, pl]], [[m, pl]]).
ty_possessive_pronoun(spanish, [nuestras], [[1, pl]], [[f, pl]]).
ty_possessive_pronoun(spanish, [vuestro], [[2, pl]], [[m, sg]]).
ty_possessive_pronoun(spanish, [vuestra], [[2, pl]], [[f, sg]]).
ty_possessive_pronoun(spanish, [vuestros], [[2, pl]], [[m, pl]]).
ty_possessive_pronoun(spanish, [vuestras], [[2, pl]], [[f, pl]]).

%% Personal pronouns: a subject's, which the verb's form makes no word for
%% the first and the second persons (`Veo al perro.', I see the dog), and
%% may make none for the third (`Duerme.'); an object's, a clitic in the
%% verb's words (`La niña lo ve.', `No la veo.'); and an adposition's (`con
%% ella', `en él'; `conmigo', `contigo').
ty_pronoun(spanish, s, [yo], [[1, sg]]).
ty_pronoun(spanish, s, [tú], [[2, sg]]).
ty_pronoun(spanish, s, [él], [[3, sg, m]]).
ty_pronoun(spanish, s, [ella], [[3, sg, f]]).
ty_pronoun(spanish, s, [nosotros], [[1, pl, m]]).
ty_pronoun(spanish, s, [nosotras], [[1, pl, f]]).
ty_pronoun(spanish, s, [vosotros], [[2, pl, m]]).
ty_pronoun(spanish, s, [vosotras], [[2, pl, f]]).
ty_pronoun(spanish, s, [usted], [[polite, sg]]).
ty_pronoun(spanish, s, [ustedes], [[polite, pl]]).
ty_pronoun(spanish, s, [ellos], [[3, pl, m], [3, pl, n]]).
ty_pronoun(spanish, s, [ellas], [[3, pl, f]]).
ty_pronoun(spanish, o, [me], [[1, sg]]).
ty_pronoun(spanish, o, [te], [[2, sg]]).
ty_pronoun(spanish, o, [lo], [[3, sg, m], [3, sg, n], [polite, sg, m]]).
ty_pronoun(spanish, o, [la], [[3, sg, f], [polite, sg, f]]).
ty_pronoun(spanish, o, [nos], [[1, pl]]).
ty_pronoun(spanish, o, [os], [[2, pl]]).
ty_pronoun(spanish, o, [los], [[3, pl, m], [3, pl, n], [polite, pl, m]]).
ty_pronoun(spanish, o, [las], [[3, pl, f], [polite, pl, f]]).
ty_pronoun(spanish, j, [mí], [[1, sg]]).
ty_pronoun(spanish, j, [ti], [[2, sg]]).
ty_pronoun(spanish, j, [él], [[3, sg, m], [3, sg, n]]).
ty_pronoun(spanish, j, [ella], [[3, sg, f]]).
ty_pronoun(spanish, j, [nosotros], [[1, pl, m]]).
ty_pronoun(spanish, j, [nosotras], [[1, pl, f]]).
ty_pronoun(spanish, j, [vosotros], [[2, pl, m]]).
ty_pronoun(spanish, j, [vosotras], [[2, pl, f]]).
ty_pronoun(spanish, j, [usted], [[polite, sg]]).
ty_pronoun(spanish, j, [ustedes], [[polite, pl]]).
ty_pronoun(spanish, j, [ellos], [[3, pl, m], [3, pl, n]]).
ty_pronoun(spanish, j, [ellas], [[3, pl, f]]).
ty_contraction(spanish, [con, mí], conmigo).
ty_contraction(spanish, [con, ti], contigo).
ty_pro_drop(spanish, [1, 2]).
%% The polite `you', `usted' and `ustedes', takes the third person's form
%% (`Usted ve al perro.'), its object clitic and its possessive the third
%% person's too (`Lo veo.', `su perro'); it is never dropped.
ty_polite(spanish, sg, sg).
ty_polite(spanish, pl, pl).
ty_clitic(spanish, o).
%% A positive command's clitic after its verb, in one word, the stress
%% written where it moves (since 1.220.0: `Míralo.', `Ábrela.', `Velo.').
ty_clitic_after(spanish, stress, []).

%% The first and the second persons of the verbs above (the import gives
%% every other verb's from the vocabulary), and of the copula; a negative
%% is `no' before the positive.
ty_verb(spanish, see, present, sg(1), pos, [veo]).
ty_verb(spanish, see, present, sg(2), pos, [ves]).
ty_verb(spanish, see, present, pl(1), pos, [vemos]).
ty_verb(spanish, see, present, pl(2), pos, [veis]).
ty_verb(spanish, see, past, sg(1), pos, [vi]).
ty_verb(spanish, see, past, sg(2), pos, [viste]).
ty_verb(spanish, see, past, pl(1), pos, [vimos]).
ty_verb(spanish, see, past, pl(2), pos, [visteis]).
ty_verb(spanish, sleep, present, sg(1), pos, [duermo]).
ty_verb(spanish, sleep, present, sg(2), pos, [duermes]).
ty_verb(spanish, sleep, present, pl(1), pos, [dormimos]).
ty_verb(spanish, sleep, present, pl(2), pos, [dormís]).
ty_verb(spanish, sleep, past, sg(1), pos, [dormí]).
ty_verb(spanish, sleep, past, sg(2), pos, [dormiste]).
ty_verb(spanish, sleep, past, pl(1), pos, [dormimos]).
ty_verb(spanish, sleep, past, pl(2), pos, [dormisteis]).
ty_copula(spanish, adj, present, sg(1), pos, [soy]).
ty_copula(spanish, adj, present, sg(2), pos, [eres]).
ty_copula(spanish, adj, present, pl(1), pos, [somos]).
ty_copula(spanish, adj, present, pl(2), pos, [sois]).
ty_copula(spanish, adj, past, sg(1), pos, [era]).
ty_copula(spanish, adj, past, sg(2), pos, [eras]).
ty_copula(spanish, adj, past, pl(1), pos, [éramos]).
ty_copula(spanish, adj, past, pl(2), pos, [erais]).
ty_copula(spanish, np, present, sg(1), pos, [soy]).
ty_copula(spanish, np, present, sg(2), pos, [eres]).
ty_copula(spanish, np, present, pl(1), pos, [somos]).
ty_copula(spanish, np, present, pl(2), pos, [sois]).
ty_copula(spanish, np, past, sg(1), pos, [era]).
ty_copula(spanish, np, past, sg(2), pos, [eras]).
ty_copula(spanish, np, past, pl(1), pos, [éramos]).
ty_copula(spanish, np, past, pl(2), pos, [erais]).
ty_copula(spanish, pp, present, sg(1), pos, [estoy]).
ty_copula(spanish, pp, present, sg(2), pos, [estás]).
ty_copula(spanish, pp, present, pl(1), pos, [estamos]).
ty_copula(spanish, pp, present, pl(2), pos, [estáis]).
ty_copula(spanish, pp, past, sg(1), pos, [estaba]).
ty_copula(spanish, pp, past, sg(2), pos, [estabas]).
ty_copula(spanish, pp, past, pl(1), pos, [estábamos]).
ty_copula(spanish, pp, past, pl(2), pos, [estabais]).

%% A pronoun of the text takes the gender of the noun it stands for (a
%% house is `la', a book `lo').
ty_pronoun_gender(spanish, grammatical).

%% The copula's future and perfect, `ser' and `estar' (`será', `ha sido',
%% `estará', `ha estado'); the negative is `no' before them.
ty_copula(spanish, adj, future, sg, pos, [será]).
ty_copula(spanish, adj, future, pl, pos, [serán]).
ty_copula(spanish, adj, future, sg(1), pos, [seré]).
ty_copula(spanish, adj, future, sg(2), pos, [serás]).
ty_copula(spanish, adj, future, pl(1), pos, [seremos]).
ty_copula(spanish, adj, future, pl(2), pos, [seréis]).
ty_copula(spanish, adj, perfect, sg, pos, [ha, sido]).
ty_copula(spanish, adj, perfect, pl, pos, [han, sido]).
ty_copula(spanish, adj, perfect, sg(1), pos, [he, sido]).
ty_copula(spanish, adj, perfect, sg(2), pos, [has, sido]).
ty_copula(spanish, adj, perfect, pl(1), pos, [hemos, sido]).
ty_copula(spanish, adj, perfect, pl(2), pos, [habéis, sido]).
ty_copula(spanish, np, future, sg, pos, [será]).
ty_copula(spanish, np, future, pl, pos, [serán]).
ty_copula(spanish, np, future, sg(1), pos, [seré]).
ty_copula(spanish, np, future, sg(2), pos, [serás]).
ty_copula(spanish, np, future, pl(1), pos, [seremos]).
ty_copula(spanish, np, future, pl(2), pos, [seréis]).
ty_copula(spanish, np, perfect, sg, pos, [ha, sido]).
ty_copula(spanish, np, perfect, pl, pos, [han, sido]).
ty_copula(spanish, np, perfect, sg(1), pos, [he, sido]).
ty_copula(spanish, np, perfect, sg(2), pos, [has, sido]).
ty_copula(spanish, np, perfect, pl(1), pos, [hemos, sido]).
ty_copula(spanish, np, perfect, pl(2), pos, [habéis, sido]).
ty_copula(spanish, pp, future, sg, pos, [estará]).
ty_copula(spanish, pp, future, pl, pos, [estarán]).
ty_copula(spanish, pp, future, sg(1), pos, [estaré]).
ty_copula(spanish, pp, future, sg(2), pos, [estarás]).
ty_copula(spanish, pp, future, pl(1), pos, [estaremos]).
ty_copula(spanish, pp, future, pl(2), pos, [estaréis]).
ty_copula(spanish, pp, perfect, sg, pos, [ha, estado]).
ty_copula(spanish, pp, perfect, pl, pos, [han, estado]).
ty_copula(spanish, pp, perfect, sg(1), pos, [he, estado]).
ty_copula(spanish, pp, perfect, sg(2), pos, [has, estado]).
ty_copula(spanish, pp, perfect, pl(1), pos, [hemos, estado]).
ty_copula(spanish, pp, perfect, pl(2), pos, [habéis, estado]).

%% The imperfect and the conditional of the hand verbs; the import makes
%% the others' (templates/spanish-words.pl): the imperfect's singular of
%% the infinitive (`ar' `aba', `er' and `ir' `ía') and its persons of the
%% singular, the conditional's on the future's stem (`ver' `vería'). The
%% pluperfect, `haber' in the imperfect and the participle. The copula's
%% past is its imperfect already (`era', `estaba'), so its imperfect is
%% written as its past.
ty_verb(spanish, see, imperfect, sg, pos, ['veía']).
ty_verb(spanish, see, imperfect, pl, pos, ['veían']).
ty_verb(spanish, see, imperfect, sg(1), pos, ['veía']).
ty_verb(spanish, see, imperfect, sg(2), pos, ['veías']).
ty_verb(spanish, see, imperfect, pl(1), pos, ['veíamos']).
ty_verb(spanish, see, imperfect, pl(2), pos, ['veíais']).
ty_verb(spanish, sleep, imperfect, sg, pos, ['dormía']).
ty_verb(spanish, sleep, imperfect, pl, pos, ['dormían']).
ty_verb(spanish, sleep, imperfect, sg(1), pos, ['dormía']).
ty_verb(spanish, sleep, imperfect, sg(2), pos, ['dormías']).
ty_verb(spanish, sleep, imperfect, pl(1), pos, ['dormíamos']).
ty_verb(spanish, sleep, imperfect, pl(2), pos, ['dormíais']).
ty_verb(spanish, see, conditional, sg, pos, ['vería']).
ty_verb(spanish, see, conditional, pl, pos, ['verían']).
ty_verb(spanish, see, conditional, sg(1), pos, ['vería']).
ty_verb(spanish, see, conditional, sg(2), pos, ['verías']).
ty_verb(spanish, see, conditional, pl(1), pos, ['veríamos']).
ty_verb(spanish, see, conditional, pl(2), pos, ['veríais']).
ty_verb(spanish, sleep, conditional, sg, pos, ['dormiría']).
ty_verb(spanish, sleep, conditional, pl, pos, ['dormirían']).
ty_verb(spanish, sleep, conditional, sg(1), pos, ['dormiría']).
ty_verb(spanish, sleep, conditional, sg(2), pos, ['dormirías']).
ty_verb(spanish, sleep, conditional, pl(1), pos, ['dormiríamos']).
ty_verb(spanish, sleep, conditional, pl(2), pos, ['dormiríais']).
ty_ending(spanish, imperfect, ar, aba).
ty_ending(spanish, imperfect, er, 'ía').
ty_ending(spanish, imperfect, ir, 'ía').
ty_ending(spanish, imperfect(pl), '', n).
ty_ending(spanish, imperfect(sg(1)), '', '').
ty_ending(spanish, imperfect(sg(2)), '', s).
ty_ending(spanish, imperfect(pl(1)), aba, 'ábamos').
ty_ending(spanish, imperfect(pl(1)), iba, 'íbamos').
ty_ending(spanish, imperfect(pl(1)), 'ía', 'íamos').
ty_ending(spanish, imperfect(pl(2)), aba, abais).
ty_ending(spanish, imperfect(pl(2)), iba, ibais).
ty_ending(spanish, imperfect(pl(2)), 'ía', 'íais').
ty_ending(spanish, conditional(sg), '', 'ía').
ty_ending(spanish, conditional(pl), '', 'ían').
ty_ending(spanish, conditional(sg(1)), '', 'ía').
ty_ending(spanish, conditional(sg(2)), '', 'ías').
ty_ending(spanish, conditional(pl(1)), '', 'íamos').
ty_ending(spanish, conditional(pl(2)), '', 'íais').
ty_tense_form(spanish, pluperfect, sg, pos, ['había', participle]).
ty_tense_form(spanish, pluperfect, pl, pos, ['habían', participle]).
ty_tense_form(spanish, pluperfect, sg(1), pos, ['había', participle]).
ty_tense_form(spanish, pluperfect, sg(2), pos, ['habías', participle]).
ty_tense_form(spanish, pluperfect, pl(1), pos, ['habíamos', participle]).
ty_tense_form(spanish, pluperfect, pl(2), pos, ['habíais', participle]).
%% THE PASSIVE (since 1.101.0, as English's since 1.98.0): ser and the
%% participle, which agrees with the subject (`La casa fue construida.').
ty_tense_form(spanish, pass(present), sg, pos, [es, participle(subject)]).
ty_tense_form(spanish, pass(present), pl, pos, [son, participle(subject)]).
ty_tense_form(spanish, pass(past), sg, pos, [fue, participle(subject)]).
ty_tense_form(spanish, pass(past), pl, pos, [fueron, participle(subject)]).
ty_tense_form(spanish, pass(perfect), sg, pos, [ha, sido, participle(subject)]).
ty_tense_form(spanish, pass(perfect), pl, pos, [han, sido, participle(subject)]).
%% A participle's ending for the subject's gender and number (since
%% 1.101.0, the passive's: visto, vista, vistos, vistas).
ty_participle_ending(spanish, f, sg, o, a).
ty_participle_ending(spanish, m, pl, o, os).
ty_participle_ending(spanish, f, pl, o, as).
ty_tense_like(spanish, copula, imperfect, past).
ty_copula(spanish, adj, conditional, sg, pos, ['sería']).
ty_copula(spanish, adj, conditional, pl, pos, ['serían']).
ty_copula(spanish, adj, conditional, sg(1), pos, ['sería']).
ty_copula(spanish, adj, conditional, sg(2), pos, ['serías']).
ty_copula(spanish, adj, conditional, pl(1), pos, ['seríamos']).
ty_copula(spanish, adj, conditional, pl(2), pos, ['seríais']).
ty_copula(spanish, adj, pluperfect, sg, pos, ['había', sido]).
ty_copula(spanish, adj, pluperfect, pl, pos, ['habían', sido]).
ty_copula(spanish, adj, pluperfect, sg(1), pos, ['había', sido]).
ty_copula(spanish, adj, pluperfect, sg(2), pos, ['habías', sido]).
ty_copula(spanish, adj, pluperfect, pl(1), pos, ['habíamos', sido]).
ty_copula(spanish, adj, pluperfect, pl(2), pos, ['habíais', sido]).
ty_copula(spanish, np, conditional, sg, pos, ['sería']).
ty_copula(spanish, np, conditional, pl, pos, ['serían']).
ty_copula(spanish, np, conditional, sg(1), pos, ['sería']).
ty_copula(spanish, np, conditional, sg(2), pos, ['serías']).
ty_copula(spanish, np, conditional, pl(1), pos, ['seríamos']).
ty_copula(spanish, np, conditional, pl(2), pos, ['seríais']).
ty_copula(spanish, np, pluperfect, sg, pos, ['había', sido]).
ty_copula(spanish, np, pluperfect, pl, pos, ['habían', sido]).
ty_copula(spanish, np, pluperfect, sg(1), pos, ['había', sido]).
ty_copula(spanish, np, pluperfect, sg(2), pos, ['habías', sido]).
ty_copula(spanish, np, pluperfect, pl(1), pos, ['habíamos', sido]).
ty_copula(spanish, np, pluperfect, pl(2), pos, ['habíais', sido]).
ty_copula(spanish, pp, conditional, sg, pos, ['estaría']).
ty_copula(spanish, pp, conditional, pl, pos, ['estarían']).
ty_copula(spanish, pp, conditional, sg(1), pos, ['estaría']).
ty_copula(spanish, pp, conditional, sg(2), pos, ['estarías']).
ty_copula(spanish, pp, conditional, pl(1), pos, ['estaríamos']).
ty_copula(spanish, pp, conditional, pl(2), pos, ['estaríais']).
ty_copula(spanish, pp, pluperfect, sg, pos, ['había', estado]).
ty_copula(spanish, pp, pluperfect, pl, pos, ['habían', estado]).
ty_copula(spanish, pp, pluperfect, sg(1), pos, ['había', estado]).
ty_copula(spanish, pp, pluperfect, sg(2), pos, ['habías', estado]).
ty_copula(spanish, pp, pluperfect, pl(1), pos, ['habíamos', estado]).
ty_copula(spanish, pp, pluperfect, pl(2), pos, ['habíais', estado]).

%% The word before the last item of a list: a predicate's adjectives
%% (`small and black'), noun phrases (`the boy and the girl'), clauses.
ty_and(spanish, [y]).
%% The other conjunctions (since 1.59.0): `or', `but'.
ty_conjunction(spanish, or, [o]).
ty_conjunction(spanish, but, [pero]).
%% Each item of a coordinated role takes the role's marks (`al niño y a
%% la niña').
ty_conjunct_marks(spanish).
%% `y' is `e' before a word that begins with the sound i (`pequeño e
%% inteligente'), not before `hie' (`y hierro').
ty_before(spanish, y, [[i, consonant], [h, i, consonant]], e, space).
%% `o' is `u' before a word that begins with the sound o (`siete u ocho').
ty_before(spanish, o, [[o], [h, o]], u, space).
%% The consonants, for the forms chosen by sound (`e importante').
ty_letters(spanish, consonant, [b, c, d, f, g, h, j, k, l, m, n, 'ñ', p, q, r, s, t, v, w, x, y, z]).

%% A month takes no definite article (`en marzo').
ty_bare_topic(spanish, month).

%% A COMMAND (since 1.218.0): the second person's (tú), the present's third
%% person singular form, as a regular verb's is (`Abre la puerta.', `Mira
%% el perro.'). A sentence that begins with a verb's word and an article's
%% is read as a command first (ty_mood_read/6), so `Abre la puerta.' is
%% one, and the statement with a dropped subject is no reading of it.
ty_tense_form(spanish, imperative, sg(2), pos, [form(present, sg)]).
%% A DENIED COMMAND (since 1.220.0) takes the subjunctive's second person
%% (`No abras la puerta.', `No mires el perro.'), which ty_form_rule/7
%% makes of the present's first person: in -ar (the present's third person
%% the stem and a) es, with c, g and z written qu, gu and c (`busco'
%% `busques', `llego' `llegues', `empiezo' `empieces'); else as (`abro'
%% `abras', `tengo' `tengas', `conozco' `conozcas'); a first person not in
%% -o its own row (`voy' `vayas', `doy' `des', `sé' `sepas').
ty_tense_form(spanish, imperative, sg(2), neg, [no, made(subjunctive, sg(2))]).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), voy, vayas, none).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), doy, des, none).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), 'sé', sepas, none).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), co, ques, form(present, sg)-ca).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), go, gues, form(present, sg)-ga).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), zo, ces, form(present, sg)-za).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), o, es, form(present, sg)-a).
ty_form_rule(spanish, subjunctive, sg(2), form(present, sg(1)), o, as, none).
