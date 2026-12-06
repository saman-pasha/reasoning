%% library(reasoning/logic) -- level 2 of the translator (TRANSLATOR-PLAN.md):
%% a logic form made by rules from the typology IR, the same for every
%% language, because the typology IR is.
%%
%% THE LOGIC FORM:
%%
%%     utterance(Intent, Items)    Intent assertion or question; Items a
%%                                 list of fact/1, rule/2 and query/1
%%     fact(Atom)                  a statement with no condition
%%     rule(Atom, Body)            a conclusion and its conditions
%%     query(Body)                 a question
%%     pred(Name, Args)            an atom of the logic: Name a meaning
%%                                 (the English word), Args terms
%%     and(Bodies)                 conditions that must all hold
%%     at(Tense, Atom)             an atom said in a tense other than the
%%                                 present: past, future, perfect,
%%                                 pluperfect, imperfect (since 1.70.0;
%%                                 Cocolog past(Atom))
%%     not(Atom)                   an atom its clause denies (since
%%                                 1.109.0), round the clause's one atom
%%                                 and its tense: `John did not sleep.'
%%                                 is not(at(past, pred(sleep,
%%                                 [const(john)]))), Cocolog
%%                                 is_not(past(is_sleep(john)))
%%     modified(Adjunct, Atom)     an atom with an adjunct of its clause
%%                                 (since 1.71.0): pp(Prep, Term), an
%%                                 adposition phrase, or adv(Meaning), an
%%                                 adverb; Cocolog in(Atom, Term) and
%%                                 quickly(Atom); when(Atom2), a when
%%                                 clause's atom, outside the tenses
%%                                 (since 1.79.0; Cocolog when(Atom,
%%                                 Atom2))
%%     const(Name)                 a constant: a name (socrates), a
%%                                 definite noun phrase (the(dog),
%%                                 the(pl(rebel)), the(big(dog))), a bare
%%                                 noun (music), one individual
%%                                 (a(person), a(big(dog)), a(pl(book)),
%%                                 a(of(book, a(pl(stamp))))), a possessed
%%                                 (of(dog, john)); terms since 1.76.0,
%%                                 one atom each (the_dog) through 1.75.0
%%     var(N)                      a variable, numbered from 1 by its first
%%                                 use in its item
%%     num(N), str(S), list(Terms), fun(Name, Args)
%%                                 a number, a string, a list (since
%%                                 1.68.0) and a compound term of Cocolog
%%
%% WHAT A NOUN PHRASE IS. A name, a definite noun phrase and a bare noun
%% are constants. `every', `each' and `all' make a variable whose noun is a
%% condition of each rule; an indefinite subject (`A person likes music.',
%% `Dogs sleep.') is generic: a rule first, and one individual's facts
%% second (a(person)). `something' and `someone' are one individual
%% (something), except in a conditional, where they are the rule's variable.
%% A question word is the query's variable. A pronoun of an if clause
%% stands for its main clause's subject.
%%
%% A TENSE (since 1.70.0) is said of each atom its clause says, at(past,
%% pred(sleep, [const(john)])), never of a subject's noun: `Every man was
%% happy.' is at(past, happy(X)) if man(X). An indefinite subject in a
%% tense gives one individual's facts first and the rule second (`A dog
%% barked.').
%%
%% AN ADJUNCT (since 1.71.0) is said of each atom its clause says, inside
%% the tense, the clause's first adjunct the innermost: `The dog ran
%% quickly to the house.' is at(past, modified(pp(to, const(the(house))),
%% modified(adv(quickly), pred(run, [const(the(dog))])))), Cocolog
%% past(to(quickly(run(the(dog))), the(house))). An adposition phrase as a
%% copula's predicate is a predicate of two: `The book is on the table.' is
%% pred(on, [const(the(book)), const(the(table))]).
%%
%% A POSSESSOR (since 1.73.0): the possessed and the possessor are one
%% constant, of(dog, john), of(spot, he), of(edge, the(bed)).
%%
%% A PRONOUN (since 1.72.0): in a text, the noun phrase it refers to; with
%% none, a constant of its own, its word (he, she, it, they, i, we, you).
%%
%% A PLURAL DEFINITE NOUN PHRASE (since 1.75.0): a constant of the group,
%% the(pl(rebel)) since 1.76.0.
%%
%% AN INDEFINITE OBJECT (since 1.74.0): in a statement an individual
%% (letter(a(letter)), receive(he, a(letter))), in a question or a
%% condition a variable (`Who sees a dog?' is see(X, Y), dog(Y)); in a
%% rule's conclusion none through 1.150.0, and since 1.151.0 an individual
%% (lg_rule_objs/4).
%%
%% AN INDEFINITE NOUN PHRASE (since 1.77.0) is so wherever a statement
%% says it: an object, an adjunct's (`He sat on a chair.': on(sit(he),
%% a(chair))), a possessor (of(status, a(classic))) and a possessed
%% (a(of(book, a(pl(stamp))))). Its individual is a(T), T its term as in
%% the(T), so its adjectives and its number are in it: a(big(dog)),
%% a(pl(book)), and `A good woman met a bad woman.' names two (a(woman)
%% for both through 1.76.0). Its facts are its noun's and its adjectives'
%% (dog(a(big(dog))), big(a(big(dog)))). In a question a variable inside
%% a constant is a compound term: `Who knows the father of a student?' is
%% know(X, of(father, Y)), student(Y).
%%
%% A NOUN OF RELATION (since 1.78.0), a copula's noun phrase with a
%% possessor, is a predicate of two, the noun's, of the subject and the
%% possessor: `John is Mary's father.' and `John is the father of Mary.'
%% are father(john, mary), `Every set is a subset of the universal set.'
%% subset(X, the(universal(set))) :- set(X).
%%
%% WHEN (since 1.79.0): in the present a rule as `if' (`John sleeps when
%% Mary sings.': sleep(john) :- sing(mary)); in a tense each atom of the
%% main clause linked to the when clause's one atom, when(A, B), each in
%% its own tense (`John slept when Mary sang.': when(past(sleep(john)),
%% past(sing(mary)))).
%%
%% THE SAME THING (since 1.140.0): a copula's definite noun phrase is
%% same(Subject, Term) (`Leather is the latest vogue.' same(leather,
%% the(latest(vogue)))); a copula's noun phrase with a relative clause is
%% the noun phrase's atoms and the clause's, said of the subject (`He is a
%% man who enjoys his comfort.' man(he), enjoy(he, of(comfort, he))). A
%% NOUN PHRASE OF TIME as an adjunct is at_time(Atom, Term) (`We sat up all
%% night.' past(at_time(sit_up(we), all(night)))), `every' a rule over it.
%%
%% A NOUN OF RELATION WITH ADJECTIVES (since 1.141.0) is named by their
%% words and its own (`Money is the main source of his frustration.'
%% main_source(money, of(frustration, he))). `As' joins two clauses as
%% `when' does in a tense; `such' before an indefinite noun phrase is its
%% first modifier (a(such(situation))); a complement of adjectives joined
%% is and(F1, ..., Fn) (`They seem happy and calm.').
%%
%% A COPULA'S NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT (since
%% 1.143.0) is the noun phrase's atoms and the adposition's, each said of
%% the subject (`He was a hero in the war.' past(hero(he)), past(in(he,
%% the(war)))). A GERUND NOUN, a verb's form in -ing that no noun's row
%% has (typology_ing_noun/2), is a noun's predicate (`The harvesting was
%% complete.' past(complete(the(harvesting)))), and back.
%%
%% AN ADVERB BEFORE A COPULA'S NOUN PHRASE (since 1.144.0), adv(M, NP),
%% goes round each of the noun phrase's atoms but an adposition's
%% (`He's usually a late riser.' usually(riser(he)), usually(late(he))).
%% A CLAUSE AS A VERB'S OBJECT, that(C), is a term of the clause's one
%% atom, its tense a function round it (`He claims that the present
%% administration is corrupt.' claim(he, that(corrupt(the(present(
%% administration)))))); the clause's subject a constant, and its atoms
%% one with no object that is no constant. The way back reads that(X) as a
%% clause where X is shaped as an atom (lg_that_shaped/1).
%%
%% A PART OF A NOUN PHRASE (since 1.145.0), part(Q, NP), is the constant
%% Q_of(T) round the noun phrase's term (`One of the boys came.'
%% past(come(one_of(the(pl(boy)))))); a part of all is all(T), of `none'
%% and `any' no form yet. AN EQUATIVE is a predicate of two named by its
%% adverb's word and its adjective's (`He is as tall as his father.'
%% as_tall(he, of(father, he))). `RATHER THAN' between two adjectives says
%% the first and denies the second (`The house is big rather than small.'
%% big(the(house)), is_not(small(the(house)))). All three, and back.
%%
%% SO (since 1.146.0) joins two clauses as `before' does, so(A, B), a
%% command among them (`Treat the water so it can be drunk.'); `if' and
%% `when' under a command have a form since 1.147.0. `THOSE WHO' is everyone the
%% relative clause says, a rule (`He forgave those who had harmed him.'
%% past(forgive(he, X)) :- pluperfect(harm(X, he))). ADJECTIVES JOINED BY
%% `OR' are one predicate named by their words and `_or_' (`His hair was
%% red or brown.' past(red_or_brown(of(hair, he)))). A POSSESSED HEAD
%% WITH A NOUN PHRASE OR A NAME AS ITS OWN POSSESSOR is the inner term inside
%% the outer one (`The world's heritage of knowledge.' of(of(heritage,
%% the(world)), knowledge)). `A FEW' and `TOO MANY' are a count's modifier
%% as `many' is. All but `those who', and back.
%%
%% A WORDNET NOUN (since 1.147.0), a word the reader's tenth chance gives
%% as a noun (typology_wn_noun/2), is a noun's predicate as a gerund noun
%% is (`A deep gash.' gash(a(deep(gash))), deep(a(deep(gash)))), and
%% a predicate's class said back only where its word has no verb's meaning
%% (`The bullet pinged.' ping(the(bullet)) stays a verb's). A PART AS
%% A COPULA'S PREDICATE is one_of(X, Group) (`A limousine is one of the
%% fringe benefits of the job.' one_of(X, of(pl(fringe(benefit)),
%% the(job))) :- limousine(X)). A COMMAND UNDER `IF' OR `WHEN' keeps its
%% condition's own pronoun (`Close the door if it rains.'
%% imperative(is_close(you, the(door))) :- rain(it)), and a pronoun subject
%% of an if clause stands for the main subject only where it agrees with
%% it (`If she sings, he sleeps.' is_sleep(he) :- sing(she)). All, and
%% back.
%%
%% A POSSESSOR OF `EVERY' OR `EACH' (since 1.148.0) is a rule's variable
%% where its possessed is a constant (`He saw the cover of every book.'
%% past(see(he, of(cover, X))) :- book(X)), and one of `all' the group
%% all(T) (`The set of all rational numbers is a field.' field(of(set,
%% all(pl(rational(number)))))). A PASSIVE'S INFINITIVE OF PURPOSE is said
%% of the passive's subject (`An umpire was appointed to settle the tax
%% case.' to(appoint(someone, a(umpire)), settle(a(umpire), ...))), and
%% back as the passive. THE INFINITIVE OF BE WITH ADJECTIVES JOINED is
%% and(F1, ..., Fn) (`He wants to be rich and famous.'). `SOME' BEFORE A
%% COPULA'S NOUN is `a', and `NO' denies the noun's one atom (`He is no
%% slouch.' is_not(slouch(he))). EVEN AND MORE THAN round a noun phrase
%% are as `only' (even(T), more_than(T)), round an indefinite one too
%% (`He gave only a crumb.'). AN ADJECTIVE BEFORE A NAME wraps the name's
%% constant (`He lived in rural Tennessee.' in(live(he), rural(tennessee))),
%% and `NOT' BEFORE AN ADJECTIVE denies its atom (`The decree is nisi and
%% not absolute.'). All but `even', and back.
%%
%% BARE NOUN PHRASES JOINED AS A POSSESSOR (since 1.149.0) are one term,
%% and(T1, ..., Tn), each individual's facts after the possessed's (`A
%% crowd of sitters and standers.' crowd(a(of(crowd, and(a(pl(sitter)),
%% a(pl(stander)))))), sitter(...), stander(...)), and back as one possessor
%% (lg_joined_terms/2). A POSSESSIVE PRONOUN THE ITEMS SHARE is each item's
%% (`He is remembered for his generosity and civilization.' and(of(
%% generosity, he), of(civilization, he))). A PARTICIPLE THE READER'S
%% CHANCE TOOK AS AN ADJECTIVE is an adjective's predicate
%% (`We live in a cybernated age.' cybernated(a(cybernated(age)))), and
%% back (lg_np_adjective/2 asks typology_part_adjective/2). `ALL' BEFORE A
%% POSSESSOR is all(T) (`His evasion of all his creditors.' evasion(of(of(
%% evasion, he), all(of(pl(creditor), he))))). An adverb before a copula
%% clause grades its adjective (`Fortunately the pain was mild.'
%% past(fortunately(mild(the(pain))))), and `win' takes two objects.
%%
%% A GRADE OF A GRADED ADJECTIVE (since 1.150.0) is each grade's predicate
%% round the adjective's (`She was rather indecently dressed.'
%% past(rather(indecently(dressed(she))))), in a noun phrase too (`a most
%% twirlingly magnificent time'). AN ADVERB BEFORE A COPULA'S ADPOSITION
%% PHRASE is its predicate round the adposition's (`She was madly in love.'
%% past(madly(in(she, love)))). AN ADJECTIVE'S WORD THE READER'S CHANCE
%% TOOK AS AN ADVERB is an adverb's predicate (`They meet monthly.'
%% monthly(meet(they))), and back (lg_adverb_meaning/1 asks
%% typology_chance_adverb/2). A PHRASE DENIED is, of an indefinite or bare
%% noun phrase, its existence denied (`Not a blessed dime.'
%% is_not(exist(A)) :- dime(A), blessed(A)), and of any other phrase the
%% copula of something denied (`Not quite finished.'
%% is_not(quite(finished(something)))).
%%
%% AN INDEFINITE OBJECT IN A RULE'S CONCLUSION (since 1.151.0) is its
%% individual, its facts first (`Every child needs a role model.'
%% model(a(nn(role, model))), need(A, a(nn(role, model))) :- child(A)),
%% lg_rule_objs/4. A DENIED EXISTENCE'S ADPOSITION PHRASE is a condition of
%% its variable (`Not a policeman in sight.' is_not(exist(A)) :-
%% policeman(A), in(A, sight)). A GRADED COMPARATIVE is the grade round
%% the comparative's predicate of two (`much larger than the female'
%% much(larger(..., the(female)))), and a grade of a grade with an
%% adjective's phrase is each grade's predicate round the adjective's
%% (`Much too dear for my pocketbook.' for(much(too(dear(something))),
%% of(pocketbook, i))). All four come back.
%%
%% A NOUN PHRASE OF NO'S EXISTENCE (since 1.152.0) is the existence of its
%% indefinite denied (`There is no dog.' is_not(exist(A)) :- dog(A), back
%% `No dog exists.'), before an adposition phrase too (`There's no place
%% like home.'). A DENIED EXISTENCE OF AN INDIVIDUAL has no form, as its
%% facts would say the individual exists (lg_exist_kept/1: `There was not
%% a meeting of minds.'). A PHRASE WORD of the typology's chance is its
%% predicate as a word of its class is (`He looked for her in vain.'
%% past(in_vain(for(look(he), she))), typology_phrase_word/3).
%%
%% NO, EVERY, ANY AND SOME (since 1.139.0): `no' is `every' and the clause
%% denied (`No dog barks.' is_not(bark(X)) :- dog(X)); `any' is `every'; a
%% noun phrase of `every', `no' or `any' that is a constant's object, an
%% adposition's or an adjunct's makes a rule over its variable (`We have
%% no bananas.' is_not(have(we, X)) :- banana(X)); `some' before such a
%% noun is its first modifier (a(some(money))). `This' and `that' alone are
%% constants (cool(that)).
%%
%% WHAT HAS NO LOGIC FORM YET: a negation of several atoms, a pronoun whose gender is not known, an indefinite noun
%% phrase in a conditional's conclusion of a subject that is no constant,
%% or of the subject's own possessor (since 1.185.0 the rest are individuals
%% whose facts hold where the conclusion does), a condition's indefinite
%% subject under a denial, or one whose facts name the rule's
%% variable (since 1.151.0 the rest are individuals), a generic subject with a possessor in
%% the present (`Lilies of the valley are racemose.'), a noun phrase of
%% `no', `any' or `all' that is the possessor of an indefinite noun phrase
%% (`a share of no profit'; of `every' or `each' since 1.184.0 one
%% individual for each, `a percentage of every bet'), inside a joined term or
%% beside another quantified one, `not every', a noun of relation with a
%% number word (`one hell of a jumper'), `such' as a copula's noun phrase,
%% a noun phrase of `no' inside an infinitive, a gerund or a clause of
%% `that' (`said that the order caused no trouble': its denial would be
%% the statement's), one of `every' or `any' inside a gerund or a noun's
%% infinitive (the rule's variable would be inside a constant; since
%% 1.189.0 an infinitive's elsewhere, and a clause of `that''s, pass it
%% out), a relative clause's subject that is no constant but in a clause
%% of the past or another tense under a head of `the' (since 1.190.0 an
%% individual: `the slops that food kitchens provided'; in the present it
%% is generic, and under a bare noun most such IRs of the lexicon are a
%% compound noun read as a relative clause, `tobacco companies'), and a determiner
%% other than the ones above. logic_why/2 names the first reason.
%%
%% WHAT IS PUBLIC:
%%
%%     logic_from_ir(+IR, -Utterance)  a typology IR's logic forms, each
%%                                     reading on backtracking
%%     logic_read(+Lang, +Text, -Utterance)
%%                                     typology_read/3, then logic_from_ir/2;
%%                                     where no reading has a form, since
%%                                     1.174.0 logic_readings/3's second
%%                                     pass. THE PATH IS THE TEXT, THE IR,
%%                                     THE COCOLOG: where no IR of the
%%                                     text has a logic form, there is
%%                                     none (since 1.183.0; 1.180.0 to
%%                                     1.182.0 answered with the Cocolog
%%                                     the model wrote, saved by live mode)
%%     logic_reference(+Lang, +Text, -Utterance)
%%                                     the Cocolog the model wrote for the
%%                                     text, which live mode kept as a
%%                                     REFERENCE (reason_live_code/3):
%%                                     what level 2 should make of it,
%%                                     never a translation (since 1.183.0)
%%     logic_readings(+Lang, +Text, -Utterances)
%%                                     every distinct logic form of a text,
%%                                     in the order read (two senses of a
%%                                     word, or a name and a bare noun,
%%                                     give one form twice)
%%     logic_why(+IR, -Why)            why an IR has no logic form:
%%                                     tense(T), negation, adjunct,
%%                                     object(Q), subordinate(K), pronoun,
%%                                     determiner(D), predicate(P),
%%                                     shape(IR)
%%     cocolog_write(+Utterance, -Text)
%%                                     the logic form as Cocolog source
%%                                     (since 1.67.0)
%%     cocolog_read(+Text, -Utterance) Cocolog source's logic form
%%     logic_translate(+From, +To, +Text, -Text2)
%%                                     a natural language's text into
%%                                     Cocolog (To cocolog), or Cocolog
%%                                     into a natural language (From
%%                                     cocolog, since 1.68.0)
%%     logic_write(+Lang, +Utterance, -Text)
%%                                     the logic form said in Lang, each
%%                                     sentence one that reads back to its
%%                                     items, else a general sentence
%%                                     (since 1.68.0)

:- module(logic, [logic_from_ir/2, logic_read/3, logic_reference/3, logic_readings/3, logic_why/2,
                  cocolog_write/2, cocolog_read/2, logic_translate/4, logic_write/3,
                  logic_measure/3, logic_measure_cases/2]).

:- use_module(library(reasoning/typology)).

%% Since 1.174.0 with the second pass of logic_readings/3 (lg_gpp/1) where
%% the text reads and no reading has a logic form, so the first reading
%% is the first of logic_readings/3's: `Men in exile dream of hope.'
%% dream(A, hope) :- man(A), in(A, exile). Whether a reading was read is
%% kept as the readings are tried ('$lg_seen'): a text that reads
%% nothing is not read again.
logic_read(L, Text, U) :-
    nb_setval('$lg_seen', no),
    (   typology_read(L, Text, IR), nb_setval('$lg_seen', yes), logic_from_ir(IR, U)
    *-> true
    ;   nb_current('$lg_seen', yes),
        findall(U0, ( typology_read(L, Text, IR), lg_gpp(logic_from_ir(IR, U0)) ), Us),
        Us \== []
    ->  member(U, Us)
    ).

%% THE MODEL'S COCOLOG, A REFERENCE (since 1.183.0): what live mode kept
%% where level 2 has no logic form for the text's IR, or the text has none
%% -- reason_live_code(Lang, Text, Cocolog), the model's Cocolog where it
%% checks, or level 2's of the model's rewrite -- read in either mode,
%% never asked for. It is what level 2 should make of the text, and no
%% translation of it: logic_read/3 never answers with it (1.180.0 to
%% 1.182.0 did, and counted it).
logic_reference(L, Text, U) :-
    ty_live_key(Text, S),
    reason_live_code(L, S, C),
    cocolog_read(C, U).

logic_readings(L, Text, Us) :-
    (   lg_sentences(Text, Ss), Ss = [_, _|_],
        findall(U, lg_text_read(L, Ss, U), Us0), Us0 \== []
    ->  true
    ;   findall(IR, typology_read(L, Text, IR), IRs),
        findall(U, ( member(IR, IRs), logic_from_ir(IR, U) ), Us1),
        (   Us1 == [], IRs \== []
        ->  findall(U, ( member(IR, IRs), lg_gpp(logic_from_ir(IR, U)) ), Us0)
        ;   Us0 = Us1
        )
    ),
    lg_distinct(Us0, Us).

%% A GENERIC SUBJECT'S ADPOSITION PHRASE in any clause (since 1.173.0) is
%% a condition of the rule's variable only where no reading of the text
%% has a logic form without it ('$lg_gpp' on, lg_generic_rules/5): the
%% first readings keep their forms (`Hands in the starting position.' a
%% phrase, `A violent fight over the bill is expected in the Senate.' an
%% individual), and `A dog in the garden barks.' is bark(A) :- dog(A),
%% in(A, the(garden)).
lg_gpp(G) :- setup_call_cleanup(nb_setval('$lg_gpp', on), G, nb_setval('$lg_gpp', off)).

%% A TEXT OF SEVERAL SENTENCES (since 1.72.0) is read by
%% typology_read_text/3, whose pronouns of the third person name the noun
%% they stand for (pron(3, sg, ref(boy))); each such pronoun is the noun
%% phrase it refers to, from an earlier sentence, the nearest first: a
%% name or a definite noun phrase as it is, an indefinite one its
%% individual (a(dog)). The utterance is the sentences' items in order, a
%% question if every sentence is one.
%% Since 1.89.0 the sentences are read in turn, each with the logic forms
%% of the ones before it: a pronoun of an indefinite noun phrase whose
%% sentence was a rule is generic too (`A dog barks. It sleeps.' is two
%% rules of every dog; through 1.88.0 the second was a fact of one dog),
%% else the individual that sentence named; and a new individual of a
%% sentence is named apart from an earlier one of the same name
%% (lg_new_inds/4: `Something is red. Something is blue.' is
%% red(something), blue(something_2); `John sees a dog. Mary sees a dog.'
%% a(dog) and a(dog, 2); through 1.88.0 one thing and one dog). A
%% referent's constant is marked ref(C) until its sentence's new
%% individuals are named.
lg_text_read(L, Ss, utterance(Intent, Items)) :-
    typology_read_text(L, Ss, IRs),
    lg_text_items(IRs, [], [], Us),
    findall(I, member(utterance(I, _), Us), Is),
    ( forall(member(I, Is), I == question) -> Intent = question ; Intent = assertion ),
    findall(It, ( member(utterance(_, Its), Us), member(It, Its) ), Items).

lg_text_items([], _, _, []).
lg_text_items([IR|IRs], Prev, Seen0, [U|Us]) :-
    lg_subst_refs(IR, Prev, IR1),
    logic_from_ir(IR1, U0),
    lg_new_inds(U0, Seen0, Seen, U),
    lg_text_items(IRs, [IR-U|Prev], Seen, Us).

%% A sentence with no subject (pron(3, sg, zero)) in a text is the text's
%% one someone, never a new one: the text goes on about whom it has not
%% named.
lg_subst_refs(T, _, T) :- var(T), !.
lg_subst_refs(pron(_, _, K), Prev, NP) :- nonvar(K), K = ref(X), !,
    ( lg_antecedent(X, Prev, NP) -> true ; NP = pron(3, _, unresolved) ).
lg_subst_refs(pron(3, N, K), _, '$const'(ref(someone))) :- K == zero, N == sg, !.
lg_subst_refs(T, Prev, T1) :- compound(T), !,
    T =.. [F|As], maplist(lg_subst_arg(Prev), As, As1), T1 =.. [F|As1].
lg_subst_refs(T, _, T).

lg_subst_arg(Prev, A, A1) :- lg_subst_refs(A, Prev, A1).

%% The noun phrase a pronoun's referent X names, in the nearest earlier
%% sentence that has one.
lg_antecedent(name(W), Prev, name(W)) :- !,
    member(IR-_, Prev), lg_np_in(IR, name(W1)), W1 == W, !.
lg_antecedent(M, Prev, NP) :-
    member(IR-U, Prev), lg_np_in(IR, np(M1, Num, D, As)), M1 == M, !,
    (   memberchk(D, [def, mass]) -> NP = np(M, Num, D, As)
    ;   D == indef, lg_generic_for(U, M) -> ( Num == pl -> Q = all ; Q = every ), NP = np(M, Num, Q, As)
    ;   D == indef, lg_ind_of(U, M, C) -> NP = '$const'(ref(C))
    ;   D == indef -> catch(lg_np_term(M, Num, As, T), lg_no(_), fail), NP = '$const'(ref(a(T)))
    ).

%% A sentence's logic form is a rule of the noun M's things.
lg_generic_for(utterance(_, Items), M) :-
    member(rule(_, B), Items),
    ( B = and(Bs) -> member(C, Bs) ; C = B ),
    C = pred(M1, [var(_)]), M1 == M, !.

%% The individual of the noun M a sentence's logic form names.
lg_ind_of(utterance(_, Items), M, C) :-
    member(fact(pred(M1, [const(C)])), Items), M1 == M,
    lg_ind_shape(C, S), lg_shape_head(S, M2), M2 == M, !.

%% AN INDIVIDUAL'S TERM: a(Shape), or a(Shape, K) for the K-th of that
%% shape in a text (since 1.89.0).
lg_ind_shape(C, S) :- compound(C), ( C = a(S) -> true ; C = a(S, K), integer(K) ).

%% something_2's word and number, read back (since 1.89.0).
lg_numbered(C, W) :-
    atomic_list_concat([W, N], '_', C), atom_number(N, K), integer(K), K > 1.

%% A SENTENCE'S NEW INDIVIDUALS in a text (since 1.89.0): every a(Shape),
%% something and someone its logic form names, but a referent's (ref(C)),
%% each named apart where an earlier sentence named one so: the sentence's
%% K-th of a name (a(Shape) the first, a(Shape, K) since its object took a
%% name its subject had) is the text's C+K-th, C the earlier sentences'
%% count (a(Shape, C+K), something_C+K), and the referents' marks taken
%% off. Seen and the names are Name-K pairs, Name a shape or something or
%% someone.
lg_new_inds(utterance(I, Items0), Seen0, Seen, utterance(I, Items)) :-
    lg_inds_named(Items0, [], Ns),
    lg_ind_seen(Ns, Seen0, Seen0, Seen),
    lg_ind_rename(Items0, Seen0, Items).

lg_inds_named(T, Ns, Ns) :- var(T), !.
lg_inds_named(ref(_), Ns, Ns) :- !.
lg_inds_named(T, Ns0, Ns) :-
    atom(T), !,
    ( memberchk(T, [something, someone]) -> lg_ind_add(T-1, Ns0, Ns) ; Ns = Ns0 ).
lg_inds_named(T, Ns0, Ns) :-
    compound(T), !,
    T =.. [_|As], foldl(lg_inds_named, As, Ns0, Ns1),
    (   T = a(S) -> lg_ind_add(S-1, Ns1, Ns)
    ;   T = a(S, K), integer(K) -> lg_ind_add(S-K, Ns1, Ns)
    ;   Ns = Ns1
    ).
lg_inds_named(_, Ns, Ns).

lg_ind_add(S-K, Ns0, Ns) :- ( member(S1-K1, Ns0), S1 == S, K1 == K -> Ns = Ns0 ; Ns = [S-K|Ns0] ).

%% A name's count in the text after a sentence: its count before it (in
%% Seen0) and the highest K the sentence gives it.
lg_ind_seen([], _, Seen, Seen).
lg_ind_seen([S-K|Ns], Seen0, SeenA, Seen) :-
    lg_ind_count(S, Seen0, C), N is C + K,
    (   select(S1-N0, SeenA, Rest), S1 == S
    ->  N1 is max(N0, N), SeenB = [S-N1|Rest]
    ;   SeenB = [S-N|SeenA]
    ),
    lg_ind_seen(Ns, Seen0, SeenB, Seen).

lg_ind_count(S, Seen, C) :- ( member(S1-C0, Seen), S1 == S -> C = C0 ; C = 0 ).

lg_ind_named_as(S, K, Seen, T) :-
    lg_ind_count(S, Seen, C), N is C + K,
    (   atom(S), memberchk(S, [something, someone])
    ->  ( N =:= 1 -> T = S ; atomic_list_concat([S, '_', N], T) )
    ;   ( N =:= 1 -> T = a(S) ; T = a(S, N) )
    ).

lg_ind_rename(T, _, T) :- var(T), !.
lg_ind_rename(ref(C), _, C) :- !.
lg_ind_rename(T, Seen, T1) :-
    atom(T), !,
    ( memberchk(T, [something, someone]) -> lg_ind_named_as(T, 1, Seen, T1) ; T1 = T ).
lg_ind_rename(T, Seen, T1) :-
    compound(T), !,
    T =.. [F|As], maplist([A, A1]>>lg_ind_rename(A, Seen, A1), As, As1), T2 =.. [F|As1],
    (   T = a(S) -> T2 = a(S2), lg_ind_named_as(S, 1, Seen, T3), lg_ind_inner(T3, S2, T1)
    ;   T = a(S, K), integer(K) -> T2 = a(S2, _), lg_ind_named_as(S, K, Seen, T3), lg_ind_inner(T3, S2, T1)
    ;   T1 = T2
    ).
lg_ind_rename(T, _, T).

%% The text's name of an individual, its shape's inner names the text's
%% too.
lg_ind_inner(a(_), S2, a(S2)).
lg_ind_inner(a(_, N), S2, a(S2, N)).

%% The noun phrases of an IR; an indefinite possessed is no referent of its
%% own (its individual is a(of(...)), lg_possessed/4).
lg_np_in(T, _) :- var(T), !, fail.
lg_np_in(T, T) :- ( T = np(_, _, _, _) ; T = name(_) ).
lg_np_in(of(P, NP), X) :- !,
    (   lg_np_in(P, X)
    ;   nonvar(NP), NP = np(_, _, D, _), D \== indef, lg_np_in(NP, X)
    ).
lg_np_in(T, NP) :- compound(T), T =.. [_|As], member(A, As), lg_np_in(A, NP).

%% A text's sentences: each ends at a full stop, a question mark or an
%% exclamation mark before a space.
lg_sentences(Text, Ss) :-
    atom(Text),
    atom_codes(Text, Cs),
    lg_split(Cs, [], Ss0),
    exclude(==(''), Ss0, Ss).

lg_split([], Acc, [S]) :- !, reverse(Acc, R), lg_trim(R, S).
lg_split([C, 0' |Cs], Acc, [S|Ss]) :- memberchk(C, `.?!`), !,
    reverse([C|Acc], R), lg_trim(R, S),
    lg_split(Cs, [], Ss).
lg_split([C|Cs], Acc, Ss) :- lg_split(Cs, [C|Acc], Ss).

lg_distinct([], []).
lg_distinct([U|Us], [U|Ds]) :-
    exclude(==(U), Us, Rest),
    lg_distinct(Rest, Ds).

%% A DASH (since 1.129.0) joins two sentences of one text, dash(IR1,
%% IR2): the utterance is the two sentences' items in order, as a text of
%% the two is read (lg_text_items/4: a new individual of the second named
%% apart from one of the first), a question if both are.
%% AN INTERJECTION (since 1.160.0), intj(M, IR): the utterance is its
%% sentence's, and since 1.161.0 a statement's first item the fact
%% intj(M) (`Oh, that happened eons ago.' intj(oh). past(...)), which
%% logic_write/3 says before the first sentence again; since 1.210.0 an
%% interjection alone, intj(M, none), is the fact alone (`What the
%% devil.' intj(what_the_devil)).
logic_from_ir(IR, U) :- nonvar(IR), IR = intj(M, none), !,
    U = utterance(assertion, [fact(pred(intj, [const(M)]))]).
logic_from_ir(IR, U) :- nonvar(IR), IR = intj(M, B), !,
    logic_from_ir(B, utterance(Intent, Items)),
    (   Intent == assertion -> U = utterance(Intent, [fact(pred(intj, [const(M)]))|Items]) ; U = utterance(Intent, Items) ).
%% A CONJUNCTION FIRST (since 1.174.0), lead(K, IR): the utterance is its
%% sentence's, a statement's first item the fact conj(K) (`But there is no
%% choice.' conj(but). is_not(exist(A)) :- choice(A).), which
%% logic_write/3 says before the first sentence again.
logic_from_ir(IR, U) :- nonvar(IR), IR = lead(K, B), !,
    logic_from_ir(B, utterance(Intent, Items)),
    (   Intent == assertion -> U = utterance(Intent, [fact(pred(conj, [const(K)]))|Items]) ; U = utterance(Intent, Items) ).
logic_from_ir(IR, U) :- nonvar(IR), IR = dash(A, B), !,
    lg_text_items([A, B], [], [], Us),
    findall(I, member(utterance(I, _), Us), Is),
    ( forall(member(I, Is), I == question) -> Intent = question ; Intent = assertion ),
    findall(It, ( member(utterance(_, Its), Us), member(It, Its) ), Items),
    U = utterance(Intent, Items).
%% A TEXT OF SEVERAL SENTENCES (since 1.181.0), text(IRs): the items of
%% its sentences read as a text's, as dash(A, B)'s two.
logic_from_ir(IR, U) :- nonvar(IR), IR = text(IRs), is_list(IRs), !,
    lg_text_items(IRs, [], [], Us),
    findall(I, member(utterance(I, _), Us), Is),
    ( forall(member(I, Is), I == question) -> Intent = question ; Intent = assertion ),
    findall(It, ( member(utterance(_, Its), Us), member(It, Its) ), Items),
    U = utterance(Intent, Items).
logic_from_ir(IR0, utterance(Intent, Items)) :-
    catch(( lg_notall(IR0, IRa), lg_active(IRa, IR1), lg_refl(IR1, IR), lg_utterance(IR, Intent, Items0), lg_exist_kept(Items0) ), lg_no(_), fail),
    maplist(lg_number, Items0, Items).

logic_why(IR, _) :- nonvar(IR), IR = intj(_, none), !, fail.
logic_why(IR, Why) :- nonvar(IR), IR = intj(_, B), !, logic_why(B, Why).
logic_why(IR, Why) :- nonvar(IR), IR = lead(_, B), !, logic_why(B, Why).
logic_why(IR, Why) :- nonvar(IR), IR = dash(A, B), !,
    ( logic_why(A, Why) -> true ; logic_why(B, Why) ).
logic_why(IR0, Why) :-
    catch(( lg_notall(IR0, IRa), lg_active(IRa, IR1), lg_refl(IR1, IR), lg_utterance(IR, _, Items), lg_exist_kept(Items) -> fail ; Why = shape(IR0) ), lg_no(Why), true).

%% A DENIED EXISTENCE OF AN INDIVIDUAL (since 1.152.0) has no form: the
%% facts of its individual would say what the atom denies (`There was not
%% a meeting of minds.' was meeting(a(of(meeting, a(pl(mind))))) and
%% is_not(past(exist(a(of(meeting, a(pl(mind))))))) through 1.151.0).
lg_exist_kept(Items) :-
    (   member(fact(F), Items), lg_denies_ind(F) -> lg_no(negation(exist)) ; true ).

lg_denies_ind(F) :- compound(F), F = not(P), !, lg_exist_ind(P).
lg_denies_ind(F) :- compound(F), F =.. [_|As], member(A, As), lg_denies_ind(A), !.

lg_exist_ind(P) :- compound(P), P = pred(exist, [T|_]), !, lg_has_ind(T).
lg_exist_ind(P) :- compound(P), P =.. [_|As], member(A, As), lg_exist_ind(A), !.

%% An existence's atom, under its adjuncts and its tense: a statement of
%% it says one individual's facts, never a rule (since 1.161.0: `There is
%% now a dog.' dog(a(dog)). now(exist(a(dog)))).
lg_exist_atom(A) :-
    compound(A),
    (   A = pred(exist, _) -> true
    ;   A = modified(_, B) -> lg_exist_atom(B)
    ;   A = at(_, B) -> lg_exist_atom(B)
    ).

lg_has_ind(T) :- compound(T), ( T = a(_) -> true ; T =.. [_|As], member(A, As), lg_has_ind(A) ), !.

%% A REFLEXIVE PRONOUN (since 1.127.0) names its clause's subject: where
%% the subject is a constant (a pronoun, a name, a definite, demonstrative
%% or bare noun phrase), refl(_) in the clause's object and adjuncts, or in
%% a copula's predicate, is the subject (`She expressed herself pithily.'
%% is past(pithily(express(she, she)))), never inside a clause the IR
%% holds (a relative clause, a subordinate clause: its own subject); else
%% it stays, and has no form (pronoun(reflexive)). Back from Cocolog an
%% atom of two whose arguments are one pronoun's constant says the second
%% as a reflexive first (lg_atom_ir/4).
%% Clauses joined (since 1.184.0), and([...]): each clause's own (`She was
%% reading to herself and merely subvocalized.' to(read(she), she)).
lg_refl(IR0, IR) :-
    nonvar(IR0), IR0 = and(IRs0), is_list(IRs0), !,
    maplist(lg_refl, IRs0, IRs), IR = and(IRs).
lg_refl(IR0, IR) :-
    (   nonvar(IR0), lg_refl_parts(IR0, S, Xs0, Xs, IR), lg_refl_subject(S)
    ->  lg_refl_put(Xs0, S, Xs)
    ;   IR = IR0
    ).

lg_refl_parts(clause(V, T, P, S, O), S, [O], [O1], clause(V, T, P, S, O1)).
lg_refl_parts(clause(V, T, P, S, O, Js), S, [O, Js], [O1, Js1], clause(V, T, P, S, O1, Js1)).
lg_refl_parts(copula(T, P, S, X), S, [X], [X1], copula(T, P, S, X1)).

%% NOT BEFORE ALL OR EVERY AS A SUBJECT (since 1.173.0), not(NP): the
%% statement of them all denied, its subject the constant all(T) of the
%% noun phrase (every's noun said in the plural), everyone or everything:
%% `Not all organisms are utilizers of oxygen.' is
%% is_not(utilizer(all(pl(organism)), oxygen)), `Not everyone agrees.'
%% is_not(agree(everyone)); a clause denied already, and `many' or
%% `much', have no form. Back from Cocolog a denied atom whose subject is
%% such a constant is said with `not' before it where the plain denial
%% does not read back (lg_atom_ir/4).
lg_notall(clause(V, T, pos, S, O), clause(V, T, neg, '$const'(C), O)) :-
    nonvar(S), S = not(NP), !, lg_notall_const(NP, C).
lg_notall(clause(V, T, pos, S, O, Js), clause(V, T, neg, '$const'(C), O, Js)) :-
    nonvar(S), S = not(NP), !, lg_notall_const(NP, C).
lg_notall(copula(T, pos, S, X), copula(T, neg, '$const'(C), X)) :-
    nonvar(S), S = not(NP), !, lg_notall_const(NP, C).
lg_notall(IR, IR).

lg_notall_const(NP, C) :-
    (   nonvar(NP), NP = np(N, Num0, D, As), memberchk(D, [all, every])
    ->  ( D == every -> Num = pl ; Num = Num0 ),
        lg_np_term(N, Num, As, T), C = all(T)
    ;   nonvar(NP), NP = qp(every, K), lg_every_const(K, C0)
    ->  C = C0
    ;   lg_no(determiner(not))
    ).

lg_every_const(person, everyone).
lg_every_const(thing, everything).

lg_notall_back(copula(T, pos, S, X), copula(T, pos, not(S), X)) :- lg_notall_np(S).
lg_notall_back(clause(V, T, pos, S, O), clause(V, T, pos, not(S), O)) :- lg_notall_np(S).
lg_notall_back(clause(V, T, pos, S, O, Js), clause(V, T, pos, not(S), O, Js)) :- lg_notall_np(S).

lg_notall_np(S) :- nonvar(S), ( S = np(_, _, all, _) -> true ; S = qp(every, _) ).

%% Back from Cocolog, the reflexive of a subject: a pronoun's own, a
%% plural noun phrase's `themselves', and (since 1.173.0) a singular noun
%% phrase's: of a person's noun `himself' or `herself', the first that
%% reads back, as a pronoun said again is chosen (`Every man loves
%% himself.'), of any other noun `itself'.
lg_refl_of(L, S, R) :-
    nonvar(S),
    (   S = pron(_, _, _) -> R = S
    ;   ( S = np(_, pl, _, _) ; S = group(_) ) -> R = pron(3, pl, _)
    ;   S = np(N, sg, _, _)
    ->  lg_noun_sex(L, N, G), R = pron(3, sg, G)
    ).

%% A NOUN'S SEX (since 1.174.0): f for a noun of a woman or a girl
%% (lg_female/1), whether or not the lexicon says it is a person's (`The
%% queen saw herself.'); else m and then f for a person's noun, the first
%% that reads back; else n. `Every woman admires herself.', where the plain
%% choice said `himself'. The English nouns have no gender (their rows say
%% none), so the nouns that say a sex are named here, by meaning.
lg_noun_sex(L, N, G) :-
    (   lg_female(N) -> G = f
    ;   typology_meaning(L, person, N) -> member(G, [m, f])
    ;   G = n
    ).

lg_female(N) :-
    (   memberchk(N, [woman, girl, mother, daughter, sister, wife, queen, lady, aunt, niece,
                      grandmother, granddaughter, bride, nun, princess, actress, waitress, widow,
                      heroine, hostess, mistress, goddess, duchess, empress, stepmother,
                      stepdaughter, stepsister, girlfriend, maid, maiden, damsel, madam, lass, mom,
                      mum, mommy, mummy, grandma, granny, ballerina, landlady, housewife, countess,
                      baroness, abbess, priestess, schoolgirl, cowgirl, fiancee, matron, spinster,
                      heiress, stewardess, seamstress, sorceress, enchantress, songstress,
                      governess, dame, sultana, czarina, tsarina, wench, gal, auntie, mama,
                      matriarch, dowager, debutante, starlet, chambermaid, milkmaid, barmaid,
                      handmaid, housemaid])
    ->  true
    ;   atom(N), sub_atom(N, _, 5, 0, woman)
    ).

lg_refl_subject(S) :- nonvar(S), lg_refl_subject_(S), !.
lg_refl_subject_(pron(_, _, _)).
lg_refl_subject_(name(_)).
lg_refl_subject_(np(_, _, D, _)) :- memberchk(D, [def, this, that, mass]).
lg_refl_subject_(group(_)).

lg_refl_put(X, _, X) :- var(X), !.
lg_refl_put(refl(_), S, S) :- !.
lg_refl_put(X, _, X) :- atomic(X), !.
lg_refl_put(X, _, X) :- lg_refl_inner(X), !.
lg_refl_put(X, S, Y) :- X =.. [F|As], maplist(lg_refl_put_(S), As, Bs), Y =.. [F|Bs].
lg_refl_put_(S, X, Y) :- lg_refl_put(X, S, Y).

lg_refl_inner(clause(_, _, _, _, _)).
lg_refl_inner(clause(_, _, _, _, _, _)).
lg_refl_inner(copula(_, _, _, _)).
lg_refl_inner(rel(_, _)).
lg_refl_inner(sub(_, _, _)).

%% THE PASSIVE (since 1.98.0) is its active: clause(V, pass(T), P, S,
%% none, Js) is clause(V, T, P, Agent, S, Js1), the agent the NP of the
%% first adjunct pp(by, NP), wherever it stands, else someone the text
%% does not name, pron(3, sg, zero), as a clause's with no subject (`The
%% pass was fumbled.' is past(fumble(someone, the(pass))), `The house was
%% built by the workers.' past(build(the(pl(worker)), the(house))), `He had
%% been trained rigorously by the monks.' pluperfect(rigorously(train(
%% the(pl(monk)), he)))). A passive's infinitive object is the patient's,
%% as an object's infinitive is (`The auditor was required to produce his
%% working papers.' is past(require(someone, to(produce(the(auditor),
%% ...))))). A passive that keeps an object (since 1.178.0: `He was given
%% a book.') is the active's two objects, io(S, O): past(give(someone, he,
%% a(book))). One whose patient and agent the text both leaves
%% unsaid (since 1.99.0: `Was transferred up to headquarters.'), each of
%% which would be someone.
lg_active(X, X) :- var(X), !.
%% CLAUSES JOINED WITH ONE SUBJECT (since 1.172.0): the second clause takes
%% the first's subject before either is made active, so a passive second
%% clause has its patient (`Common law originated in the unwritten laws of
%% England and was later applied in the United States.' past(later(in(
%% apply(someone, common(law)), the_united_states)))), and so has one of
%% `or'. A generic subject (an indefinite plural) is no subject to share:
%% the rule's variable would stand in one clause and its constant in the
%% other (`Predigested foods are a boon for those who are ill or have
%% impaired digestion.', whose IR joins the second clause to the first).
%% After a passive, an active past of the same subject with no object is
%% that passive's second participle, its auxiliary shared, where its verb
%% is a transitive one (lexicon/vt.txt) or no intransitive one
%% (lexicon/vi.txt): `The enemies were impaled and left to die.' says
%% to(leave(someone, the(pl(enemy))), die), `The Bible should be
%% demythologized and examined for its historical value.'; `died' stays
%% the subject's.
lg_active(C0, C) :-
    compound(C0), C0 =.. [K, [C1, C20]], memberchk(K, [and, but, or]),
    nonvar(C20), lg_subject(C20, S2), S2 == same,
    nonvar(C1), lg_subject(C1, S1), S1 \== same,
    \+ ( nonvar(S1), S1 = np(_, Num1, D1, _), D1 == indef, Num1 == pl ), !,
    lg_shared_pass(C1, C20, C2),
    lg_set_subject(C2, S1, C2a),
    lg_active(C1, A1), lg_active(C2a, A2),
    C =.. [K, [A1, A2]].
%% AN ADJECTIVE'S INFINITIVE WHOSE OBJECT IS THE SUBJECT (since 1.195.0),
%% ap(A, inf(V, gap)), is the infinitive of that object after `it':
%% `Problems are difficult to solve.' is `It is difficult to solve
%% problems.', difficult(to(solve(someone, a(pl(problem))))).
lg_active(copula(T, P, S0, adj([ap(A, I0)])), C) :-
    nonvar(I0), ( I0 = inf(V, G) -> Js0 = [] ; I0 = inf(V, G, Js0) ), G == gap, !,
    lg_active(S0, S), maplist(lg_active, Js0, Js),
    ( Js == [] -> I = inf(V, S) ; I = inf(V, S, Js) ),
    C = copula(T, P, pron(3, sg, n), adj([ap(A, I)])).
%% A NOUN PHRASE'S EXISTENCE (since 1.111.0): `There is a dog in the
%% garden.' in the present is the phrase alone, its individual's facts;
%% in another tense or denied the clause of exist (`There was a salvo of
%% approval.' is past(exist(a(of(salvo, approval))))).
%% A NOUN PHRASE OF NO'S EXISTENCE (since 1.152.0) is the existence of
%% its indefinite denied (lg_no_head/2): `There is no dog.' is `There is
%% not a dog.', is_not(exist(A)) :- dog(A).
%% An adverb after the existence's copula (since 1.161.0) is the clause
%% of exist's adjunct: `There is now a dog.' now(exist(a(dog))).
lg_active(exist(T, P, adv(M, NP0)), C) :- !,
    lg_active(NP0, NP1),
    (   P == pos, lg_no_head(NP1, NP) -> C = clause(exist, T, neg, NP, none, [adv(M)])
    ;   C = clause(exist, T, P, NP1, none, [adv(M)])
    ).
%% A time after the existence's noun phrase (since 1.177.0) is the clause
%% of exist's adjunct: `There was a dog last year.'
%% last(year, past(exist(a(dog)))).
lg_active(exist(T, P, np_pp(NP0, X)), C) :- nonvar(X), X = time(_), !,
    lg_active(NP0, NP1), lg_active(X, X1),
    (   P == pos, lg_no_head(NP1, NP) -> C = clause(exist, T, neg, NP, none, [X1])
    ;   C = clause(exist, T, P, NP1, none, [X1])
    ).
lg_active(exist(T, P, NP0), C) :- !,
    lg_active(NP0, NP1),
    (   P == pos, lg_no_head(NP1, NP) -> C = clause(exist, T, neg, NP, none)
    ;   T == present, P == pos, \+ lg_qp_head(NP1) -> C = phrase(NP1)
    ;   C = clause(exist, T, P, NP1, none)
    ).
lg_active(clause(V, T, P, S, O), C) :- nonvar(T), T = pass(_), !,
    lg_active(clause(V, T, P, S, O, []), C).
lg_active(clause(V, T, P, S, O), C) :- lg_pass_inf(O), !,
    lg_active(clause(V, T, P, S, O, []), C).
%% A passive infinitive object (since 1.99.0) is the active's, its patient
%% the clause's own subject: `The machine needs to be serviced.' is
%% need(the(machine), to(service(someone, the(machine)))).
lg_active(clause(V, T, P, S, O0, Js0), C) :- \+ ( nonvar(T), T = pass(_) ), lg_pass_inf(O0), !,
    ( O0 = clause(V2, _, _, _, _, Js2) -> true ; O0 = clause(V2, _, _, _, _), Js2 = [] ),
    lg_active(S, S1), maplist(lg_active, Js2, Js3), maplist(lg_active, Js0, Js),
    ( Js3 == [] -> O = clause(V2, infinitive, pos, pron(3, sg, zero), S1) ; O = clause(V2, infinitive, pos, pron(3, sg, zero), S1, Js3) ),
    ( Js == [] -> C = clause(V, T, P, S1, O) ; C = clause(V, T, P, S1, O, Js) ).
%% An adposition left after a passive (since 1.160.0), pp(Prep, strand), takes
%% the subject for its noun phrase, and the active has no object: `The
%% problem was dealt with.' is past(with(deal(someone), the(problem))).
%% The agent is an adjunct before it: the adposition `by' itself is none
%% (`This money had been queerly come by.').
%% Since 1.161.0 adjuncts may follow it, the agent among them (`The problem
%% was dealt with by the board.' past(with(deal(the(board)), the(problem)))).
lg_active(clause(V, pass(T), P, S, O0, Js0), C) :-
    O0 == none, append(B, [J|Aft], Js0), nonvar(J), J = pp(Prep, G), G == strand, !,
    (   select(J2, B, B2), nonvar(J2), J2 = pp(by, A0) -> Aft2 = Aft
    ;   select(J2, Aft, Aft2), nonvar(J2), J2 = pp(by, A0) -> B2 = B
    ;   A0 = pron(3, sg, zero), B2 = B, Aft2 = Aft
    ),
    append(B2, [pp(Prep, S)|Aft2], Js2),
    lg_active(A0, A), maplist(lg_active, Js2, Js),
    C = clause(V, T, P, A, none, Js).
lg_active(clause(V, pass(T), P, S, O0, Js0), C) :- !,
    lg_active(S, S1),
    (   O0 == none -> O = S1
    ;   nonvar(O0), O0 = oc(Pred) -> O = oc(S1, Pred)
    ;   nonvar(O0), lg_pass_kept(O0) -> lg_active(O0, O1), O = io(S1, O1)
    ;   nonvar(O0), ( O0 = inf(V2, O2) -> Js3 = [] ; O0 = inf(V2, O2, Js3) )
    ->  lg_active(O2, O3), maplist(lg_active, Js3, Js4),
        ( Js4 == [] -> O = clause(V2, infinitive, pos, S1, O3) ; O = clause(V2, infinitive, pos, S1, O3, Js4) )
    ;   lg_no(passive(object))
    ),
    (   select(J, Js0, Js2), nonvar(J), J = pp(by, A0) -> true ; A0 = pron(3, sg, zero), Js2 = Js0 ),
    %% Since 1.163.0 a passive that says neither its subject nor its agent
    %% is the active of someone on someone, as a passive gerund's is (`Was
    %% censured for his conduct.' past(for(censure(someone, someone),
    %% of(conduct, he)))), where its participle is no adjective's word: of
    %% one the copula's adjective reads first (`Was easily confused.'
    %% past(easily(confused(someone)))).
    (   S == pron(3, sg, zero), A0 == pron(3, sg, zero),
        atom(V), once(ty_participle_word(english, V, PW)), typology_meaning(english, adjective, PW)
    ->  lg_no(passive(unsaid))
    ;   true
    ),
    lg_active(A0, A), maplist(lg_active, Js2, Js1),
    ( O0 == none -> maplist(lg_pass_purpose, Js1, Js) ; Js = Js1 ),
    ( Js == [] -> C = clause(V, T, P, A, O) ; C = clause(V, T, P, A, O, Js) ).
%% A NUMBER OR A QUANTIFIER (since 1.107.0) is an indefinite noun phrase
%% with the word its first modifier, as `several' is an adjective: `The
%% board has seven members.' is member(a(pl(seven(member)))), ...,
%% have(the(board), a(pl(seven(member)))); back from Cocolog the first
%% modifier is the determiner again (lg_count_back/3).
lg_active(np(N, Num, D, As0), np(N, Num, indef, [D|As])) :- atom(D), lg_count_det(D), !,
    maplist(lg_active, As0, As).
%% SUCH BEFORE AN INDEFINITE NOUN PHRASE (since 1.141.0) is its first
%% modifier as a number is: `He is such a baby.' baby(he) and such(he),
%% `He could barely exist on such a low wage.' a(such(low(wage))); back,
%% such(NP) again (lg_count_back/2).
lg_active(such(NP0), np(N, Num, indef, [such|As])) :-
    nonvar(NP0), NP0 = np(N, Num, indef, As0), !,
    maplist(lg_active, As0, As).
lg_active(X, Y) :- compound(X), !, X =.. [F|As], maplist(lg_active, As, Bs), Y =.. [F|Bs].
lg_active(X, X).

%% A passive's second participle (lg_active/2 of clauses joined with one
%% subject).
lg_shared_pass(C1, C2, C) :-
    (   ( C1 = clause(_, T1, _, _, _) ; C1 = clause(_, T1, _, _, _, _) ), nonvar(T1), T1 = pass(_),
        ( C2 = clause(V, T2, P, S, O) -> Js = [] ; C2 = clause(V, T2, P, S, O, Js) ),
        T2 == past, O == none, atom(V),
        ( lg_lex(vt, V, _) -> true ; \+ lg_lex(vi, V, _) )
    ->  C = clause(V, T1, P, S, none, Js)
    ;   C = C2
    ).

%% The noun phrase whose head's determiner is no, with that head
%% indefinite: before an adposition phrase or after a possessor too
%% (`There was no occasion for complaint.', `There was no meeting of
%% minds.').
%% A quantifier pronoun's existence in the present is its clause, as in
%% another tense (since 1.176.0: `There is nothing.' is_not(exist(_)),
%% `There is something in the room.' exist(something), in(something,
%% the(room))): a phrase of it has no form.
lg_qp_head(NP) :- nonvar(NP), ( NP = qp(_, _) -> true ; NP = np_pp(H, _), nonvar(H), H = qp(_, _) ).

lg_no_head(NP, _) :- var(NP), !, fail.
lg_no_head(np(N, Num, no, As), np(N, Num, indef, As)).
lg_no_head(np_pp(H0, PP), np_pp(H, PP)) :- lg_no_head(H0, H).
lg_no_head(of(P, H0), of(P, H)) :- lg_no_head(H0, H).


%% A PASSIVE'S INFINITIVE OF PURPOSE (since 1.148.0) is said of the
%% passive's subject, the active's object, never of its agent: `An umpire
%% was appointed to settle the tax case.' to(appoint(someone, a(umpire)),
%% settle(a(umpire), the(nn(tax, case)))). '$pinf'(Inf, To) is the
%% infinitive and the object's term, which lg_atoms/4 names.
lg_pass_purpose(J, '$pinf'(J, _)) :- nonvar(J), lg_inf_parts(J, _, _, _), !.
lg_pass_purpose(J, J).

%% `a billion' and `a zillion' since 1.167.0.
lg_count_det(D) :-
    memberchk(D, [one, two, three, four, five, six, seven, eight, nine, ten, eleven, twelve,
                  twenty, thirty, forty, fifty, hundred, thousand, million, billion, a_hundred, a_thousand,
                  a_million, a_billion, a_zillion, many, much, few, most, both, a_few,
                  too_many, too_much, so_many, so_much, another, more, less, fewer, fewer_and_fewer]), !.
%% `at least' before a number (since 1.157.0: at_least_three, `at least
%% three good songs' a(pl(at_least_three(good(song))))).
lg_count_det(D) :- atom(D), atom_concat(at_least_, N, D), lg_count_det(N).
%% A number of two words (since 1.161.0): two_million, `two million'.
lg_count_det(D) :- atom(D), atomic_list_concat([C, B], '_', D), memberchk(B, [hundred, thousand, million, billion]), lg_count_det(C).

lg_count_back(np(N, Num, indef, [such|As]), such(np(N, Num, indef, As))) :- !.
lg_count_back(np(N, Num, indef, [D|As]), np(N, Num, D, As)) :- atom(D), lg_back_det(D), !.
lg_count_back(NP, NP).

%% SOME BEFORE A NOUN THAT IS NO SUBJECT (since 1.139.0) is its first
%% modifier as a number is: `He had made some money on the side.'
%% pluperfect(on(make(he, a(some(money))), the(side))), money(...) and
%% some(...); a subject's is no modifier (`Some dogs bark.' dog(a(pl(dog)))).
lg_back_det(D) :- lg_count_det(D), !.
lg_back_det(some).
lg_back_det(such).

%% A passive's kept object (since 1.178.0): a noun phrase.
lg_pass_kept(O) :- functor(O, F, A), memberchk(F/A, [np/4, of/2, np_pp/2, name/1, qp/2, rel/2, and/1, pron/3]).

lg_pass_inf(O) :-
    nonvar(O), ( O = clause(_, T, _, Z, _) ; O = clause(_, T, _, Z, _, _) ),
    T == pass(infinitive), Z == pron(3, sg, zero).

lg_no(Why) :- throw(lg_no(Why)).

%% ---- utterances ----------------------------------------------------------------

lg_utterance(question(C), question, [query(B)]) :- !,
    lg_parts(C, S, Pred),
    lg_entity(S, ent(T, Conds, Q), SMs),
    ( memberchk(Q, [const, wh]) -> true ; lg_no(determiner(Q)) ),
    lg_atoms(C, T, Pred, Atoms00),
    append(Atoms00, SMs, Atoms0),
    lg_obj_conds(Atoms0, Atoms, OConds),
    append([Atoms, OConds, Conds], Bs),
    lg_body(Bs, B),
    ( lg_has_q(B) -> lg_no(object(quantifier)) ; true ).
lg_utterance(IR, assertion, Items) :-
    lg_statement(IR, Items),
    ( lg_has_q(Items) -> lg_no(object(quantifier)) ; true ).

lg_statement(C, Items) :-
    nonvar(C), C =.. [K, [C1, C2]], memberchk(K, [and, but]), !,
    lg_statement(C1, Items1),
    lg_same(C2, C1, C2a),
    lg_statement(C2a, Items2),
    append(Items1, Items2, Items).
%% STATEMENTS JOINED BY `OR' (since 1.157.0) are the atom or(A, B) of the
%% first's atoms and the second's one atom, each of the first's its own
%% (A1 and A2, or B is A1 or B and A2 or B): `The dog sleeps or the cat
%% sleeps.' or(is_sleep(the(dog)), is_sleep(the(cat))), two commands too
%% (`Sit down or go home.').
lg_statement(or([C1, C2]), Items) :- !, lg_when(or, C1, C2, Items).
%% NOT X BUT Y WHERE A NOUN PHRASE STANDS (since 1.157.0) is two
%% statements: the clause of Y, and the clause of X denied (`He found not
%% a cat but a dog.' past(find(he, a(dog))), is_not(past(find(he,
%% a(cat))))).
lg_statement(C, Items) :-
    lg_notbut(C, CY, CX), !,
    lg_statement(CY, Items1),
    lg_statement(CX, Items2),
    append(Items1, Items2, Items).
%% NEITHER X NOR Y (since 1.198.0) where an object or a subject stands is
%% the clause of each item denied: `She wanted neither favor nor despite.'
%% is_not(past(want(she, favor))), is_not(past(want(she, despite))).
lg_statement(C, Items) :-
    lg_nored(C, Cs), !,
    lg_statements(Cs, Items).
lg_statement(C, Items) :-
    lg_joined(C, Cs), !,
    lg_statements(Cs, Items).
%% NOUN PHRASES JOINED BY `OR' (since 1.163.0) where an object stands
%% make the two clauses joined by `or' (`Drive a car or
%% bus.' or(drive(you, a(car)), drive(you, a(bus)))), as statements joined
%% by `or' are. A subject so joined has none yet: of an indefinite the
%% first clause read as a rule (`A car or a bus stopped.' was `Every car
%% stopped or a bus stopped.').
lg_statement(C, Items) :-
    lg_ored(C, C1, C2), !,
    lg_statement(or([C1, C2]), Items).
%% A SUBORDINATE CLAUSE ALONE (since 1.161.0), sub(K, none, Clause), is
%% the fact K(something, Term), the clause's atom a term as a clause after
%% a verb is (lg_that_fun/2): `Now that my children are self-supporting.'
%% now_that(something, self_supporting(of(pl(child), i))). Its subject is
%% a constant, or since 1.163.0 a generic indefinite or `every', whose
%% statement is a rule over its variable (`When lovers prove untrue.'
%% when(something, prove(A, untrue(A))) :- lover(A)).
lg_statement(sub(K, none, Cond), Items) :- !,
    ( memberchk(K, [if, when]) -> true ; lg_sub_kind(K) -> true ; lg_no(subordinate(K)) ),
    (   lg_that_gen(Cond, F, Conds)
    ->  lg_body(Conds, B), Items = [rule(pred(K, [const(something), F]), B)]
    ;   lg_that_fun(Cond, F), Items = [fact(pred(K, [const(something), F]))]
    ).
%% VERBS OF ONE SUBJECT JOINED BEFORE A SUBORDINATE CLAUSE (since
%% 1.206.0), sub(K, and([C1, C2]), Cond), two clauses (the reader's C2
%% says `same', which lg_refl/2 has made the first's subject): each
%% clause's statement under the subordinate clause (`He huffed and puffed as he made his way up the
%% mountain.' as(past(huff(he)), past(make(he, ...))), as(past(puff(he)),
%% past(make(he, ...)))).
lg_statement(sub(K, Main, Cond), Items) :-
    nonvar(Main), Main = and([C1, C2]), K \== if,
    nonvar(C1), functor(C1, clause, _), nonvar(C2), functor(C2, clause, _), !,
    lg_same(C2, C1, C2a),
    lg_statement(sub(K, C1, Cond), Items1),
    lg_statement(sub(K, C2a, Cond), Items2),
    append(Items1, Items2, Items).
lg_statement(sub(K, Main, Cond), Items) :- !,
    (   K == if -> lg_conditional(Main, Cond, Items)
    ;   K == when, lg_clause_tense(Main, present), lg_clause_tense(Cond, present)
    ->  lg_conditional(Main, Cond, Items)
    ;   K == when -> lg_when(Main, Cond, Items)
    ;   lg_sub_kind(K) -> lg_when(K, Main, Cond, Items)
    ;   lg_no(subordinate(K))
    ).
lg_statement(phrase(X), Items) :- !, lg_phrase(X, Items).
%% AN EXCLAMATION (since 1.164.0), excl(C), is its statement's facts, each
%% atom inside its tense with the adverb how round it: `How dull the world
%% is.' how(dull(the(world))), `How cunningly the dress fitted her
%% figure.' past(how(cunningly(fit(the(dress), of(figure, she))))).
lg_statement(excl(C), Items) :- !,
    lg_statement(C, Items0),
    maplist(lg_excl_item, Items0, Items).
%% A PHRASE BEFORE THE SUBJECT (since 1.155.0), dep(P, Main), is two
%% statements joined: the phrase said of the main clause's subject, and the
%% main clause (`Tired, he left.' past(tired(he)), past(leave(he));
%% `Stiffening his shoulders, he prepared to advance.' past(stiffen(he,
%% of(pl(shoulder), he))), past(prepare(he, to(advance(he))))). The phrase
%% is in the past where the main clause's tense is one of the past's (a
%% progressive's too: in the present, `Messengers were moving ...,
%% bearing confidential tidings' was a rule of every messenger), else in
%% the present (`Mindful of these criticisms, I shall attempt to justify
%% my action.' of(mindful(i), these(pl(criticism)))).
lg_statement(dep(P, Main), Items) :- !,
    (   lg_parts(Main, S, _), lg_clause_tense(Main, T0) -> true ; lg_no(shape(dep)) ),
    ( lg_dep_past(T0) -> T = past ; T = present ),
    lg_dep_clause(P, T, S, C1),
    lg_statement(and([C1, Main]), Items).
lg_statement(C, Items) :-
    lg_parts(C, S, Pred),
    lg_entity(S, ent(T, Conds, Q), SMs),
    lg_atoms(C, T, Pred, Atoms0),
    partition(lg_is_ind, SMs, Inds, SObjs),
    lg_quantified_own(Q, SObjs),
    append(Atoms0, SObjs, Atoms),
    lg_assert(Q, T, Conds, Atoms, S, Inds, Items).

%% An exclamation's facts (since 1.164.0): each atom with how round it,
%% inside its tense.
lg_excl_item(I, fact(A)) :-
    ( nonvar(I), I = fact(A0) -> lg_excl_atom(A0, A) ; lg_no(exclamation) ).
lg_excl_atom(at(T, A0), at(T, A)) :- !, lg_excl_atom(A0, A).
lg_excl_atom(A, modified(adv(how), A)).

%% A rule's subject of `every', `no' or `any' whose own phrase has an
%% indefinite object (`All mammals except monotremes and marsupials are
%% placental mammals.') has no rule yet (since 1.151.0, where a rule's own
%% objects are individuals): the object is the subject's, not one.
lg_quantified_own(Q, SObjs) :-
    ( memberchk(Q, [every, no, any]), lg_has_obj(SObjs) -> lg_no(object(generic)) ; true ).

lg_is_ind('$ind'(_, _)).

lg_someone(person, someone).
lg_someone(thing, something).

%% A NOUN PHRASE ALONE (since 1.81.0): its noun and its adjectives said of
%% its term, as facts. An indefinite one is its individual (`A heavy
%% coat.' is coat(a(heavy(coat))) and heavy(a(heavy(coat))); `Dry sobs.'
%% sob(a(pl(dry(sob))))), a definite one the(T) (`The past year.'
%% year(the(past(year)))), a bare noun its term (`Good taste.'
%% taste(good(taste))), a possessed of(T, P) with an indefinite
%% possessor's own facts after (`A severe case of flu.'); each item of a
%% coordination its own (`Mines and traps.'). A pronoun and a phrase of
%% another determiner say nothing of a noun: none (phrase(Kind)).
lg_phrase(X, _) :- var(X), !, lg_no(phrase(X)).
lg_phrase(and(Xs), Items) :- !, lg_phrases(Xs, Items).
%% A NAME ALONE (since 1.172.0) says that what it names exists, as a
%% denied phrase says its noun's existence: `The Catholic Church.' is
%% exist(the_catholic_church), back into English `The Catholic Church
%% exists.'
lg_phrase(name(N), Items) :- !,
    lg_statement(clause(exist, present, pos, name(N), none), Items).
%% So does a name with adjectives before it (since 1.184.0): `The terrible
%% Bairava.' exist(terrible(bairava)).
lg_phrase(X, Items) :- nonvar(X), X = adjs(_, Nm), nonvar(Nm), Nm = name(_), !,
    lg_statement(clause(exist, present, pos, X, none), Items).
%% SOMETHING OR SOMEONE WITH A RELATIVE CLAUSE OR ADJECTIVES ALONE (since
%% 1.184.0) says what `There is something ...' says: `Something cheerless
%% about the room.' exist(something), about(cheerless(something),
%% the(room)).
lg_phrase(X, Items) :- nonvar(X), X = rel(Qp, _), nonvar(Qp), Qp = qp(some, _), !,
    lg_statement(clause(exist, present, pos, X, none), Items).
%% A GERUND ALONE (since 1.137.0) is its clause in the progressive, of
%% someone: `Editing a prolix manuscript.' is progressive(edit(someone,
%% a(prolix(manuscript)))), back into English `Someone is editing a
%% prolix manuscript.'
lg_phrase(ger(V, O, Js), Items) :- !,
    lg_statement(clause(V, prog(present), pos, pron(3, sg, zero), O, Js), Items).
%% AN INFINITIVE ALONE (since 1.158.0) is the fact to(Atom), its atom said
%% of someone as an infinitive's is, an indefinite noun phrase in it a
%% term and no fact: `To face a problem squarely.' is
%% to(squarely(face(someone, a(problem)))), back into English the
%% infinitive alone.
lg_phrase(Inf, [fact(pred(to, [F]))]) :-
    nonvar(Inf), ( Inf = inf(_, _) ; Inf = inf(_, _, _) ), !,
    lg_inf_parts(Inf, V, O, Js),
    lg_inf_fun(const(someone), V, O, Js, F).
%% AN ADPOSITION PHRASE ALONE (since 1.104.0) is said of something, as a
%% copula's adposition phrase is of its subject: `In direct sunlight.' is
%% in(something, direct(sunlight)), `With dry eyes.' eye(a(pl(dry(eye)))),
%% dry(...), with(something, a(pl(dry(eye)))). Back into English it is
%% `Something is in direct sunlight.'
lg_phrase(pp(P, NP), Items) :- !,
    lg_statement(copula(present, pos, qp(some, thing), pp(P, NP)), Items).
%% AN ADJECTIVE PHRASE ALONE (since 1.113.0) is said of something the same
%% way: `Potentially useful.' is potentially(useful(something)), back into
%% English `Something is potentially useful.'
lg_phrase(adj(As), Items) :- !,
    lg_statement(copula(present, pos, qp(some, thing), adj(As)), Items).
%% A NOUN PHRASE OF MEASURE ALONE (since 1.197.0) is said of something too:
%% `Five feet tall.' is tall(something, a(pl(five(foot)))), back into
%% English `Something is five feet tall.'
lg_phrase(meas(M, NP), Items) :- !,
    lg_statement(copula(present, pos, qp(some, thing), meas(M, NP)), Items).
%% A PHRASE ALONE DENIED (since 1.150.0): of an indefinite or a bare noun
%% phrase the existence denied, as `There is not ...' says it (`Not a
%% blessed dime.' is is_not(exist(A)) :- dime(A), blessed(A), back into
%% English `No blessed dime exists.'); of any other phrase the copula of
%% something denied (`Not quite finished.' is is_not(quite(finished(
%% something))), `Not the most salubrious campsite.'
%% is_not(same(something, the(most(salubrious(campsite)))))).
%% A PHRASE OF `NO' ALONE (since 1.173.0) says what `There is no ...' says:
%% `No escape from the ghetto.' is is_not(exist(A)) :- escape(A), from(A,
%% the(ghetto)).
lg_phrase(X, Items) :- lg_no_phrase(X), !,
    lg_statement(clause(exist, present, pos, X, none), Items).
lg_phrase(not(X), Items) :- !,
    (   lg_phrase_exists(X)
    ->  lg_statement(clause(exist, present, neg, X, none), Items)
    ;   lg_statement(copula(present, neg, qp(some, thing), X), Items)
    ).
%% A PHRASE OF A FOCUS'S NOUN PHRASE (since 1.179.0) is the noun phrase's
%% phrase, its term inside the focus (`Just a scratch.' scratch(only(a(scratch))),
%% `Half an hour.' hour(half(a(hour)))), as all's is (`All the time.'
%% time(all(the(time)))); back, lg_group_ir/3.
lg_phrase(X, Items) :- compound(X), X =.. [F, NP], lg_focus_fun(F), nonvar(NP), !,
    lg_phrase(NP, Items0),
    (   Items0 = [fact(pred(_, [const(T)]))|_], nonvar(T)
    ->  T2 =.. [F, T], maplist(lg_item_on(T, T2), Items0, Items)
    ;   lg_no(phrase(F))
    ).
lg_phrase(X0, Items) :-
    ( lg_phrase_noun(X0, N, As0) -> true ; functor(X0, F, _), lg_no(phrase(F)) ),
    lg_phrase_aps(X0, X, As0, As, XMs),
    lg_arg(phrase, X, V, _, Ms0),
    append(Ms0, XMs, Ms1),
    lg_phrase_q(Ms1, Ms, Q),
    (   Ms = ['$obj'(_, V1, _, _)|_], V1 == V
    ->  lg_phrase_items(Q, [], Ms, Items)
    ;   lg_noun_conds(N, As, V, Cs),
        lg_phrase_items(Q, Cs, Ms, Items)
    ).

lg_no_phrase(X) :- nonvar(X), ( X = np(_, _, D, _) -> D == no ; X = np_pp(H, _) -> lg_no_phrase(H) ).

%% An item with a term's constant put in another's place (a focus's).
lg_item_on(T, T2, fact(pred(P, As0)), fact(pred(P, As))) :- !, maplist(lg_arg_on(T, T2), As0, As).
lg_item_on(_, _, I, I).

lg_arg_on(T, T2, A, B) :- ( A == const(T) -> B = const(T2) ; B = A ).

%% A NOUN PHRASE OF EVERY IN A PHRASE'S ADPOSITION PHRASE (since 1.163.0):
%% the phrase's facts that name its variable are rules over it, the
%% variable's conditions the noun's (`There are six lines in every
%% stanza.' line(a(in(pl(six(line)), A))) :- stanza(A)); the individual's
%% term holds the variable, one individual for each stanza.
lg_phrase_q(Ms0, Ms, q(QV, QConds)) :-
    select('$q'(every, QV, QConds), Ms0, Ms), \+ memberchk('$q'(_, _, _), Ms), !.
lg_phrase_q(Ms, Ms, none).

lg_phrase_items(none, Cs, Ms, Items) :- !, lg_facts(Cs, Ms, Items).
lg_phrase_items(q(QV, QConds), Cs, Ms, Items) :-
    lg_inds_named(Cs, [], Used),
    lg_obj_facts(Ms, Used, Plain, OFacts),
    append([Cs, OFacts, Plain], As),
    lg_body(QConds, B),
    maplist(lg_phrase_q_item(QV, B), As, Items).

lg_phrase_q_item(QV, B, A, I) :- ( lg_names_var(A, QV) -> I = rule(A, B) ; I = fact(A) ).

lg_names_var(T, V) :- term_variables(T, Vs), member(X, Vs), X == V, !.

lg_phrases([], []).
lg_phrases([X|Xs], Items) :-
    lg_phrase(X, Items1), lg_phrases(Xs, Items2), append(Items1, Items2, Items).

lg_phrase_noun(np(N, _, _, As), N, As).

lg_phrase_exists(np(_, _, D, _)) :- memberchk(D, [indef, mass]).
lg_phrase_exists(np_pp(NP, _)) :- lg_phrase_exists(NP).

%% A phrase's adjectives with an adposition phrase made items with their
%% arguments (lg_np_aps/3) once, for its term and its facts alike.
lg_phrase_aps(np(N, Num, D, As0), np(N, Num, D, As), As0, As, Ms) :- lg_has_ap(As0), !,
    lg_np_aps(As0, As, Ms).
lg_phrase_aps(X, X, As, As, []).
lg_phrase_noun(of(_, NP), N, As) :- nonvar(NP), lg_phrase_noun(NP, N, As).
lg_phrase_noun(np_pp(H, _), N, As) :- nonvar(H), lg_phrase_noun(H, N, As).
lg_phrase_noun(rel(NP, _), N, As) :- nonvar(NP), lg_phrase_noun(NP, N, As).
lg_phrase_noun(all(NP), N, As) :- nonvar(NP), lg_phrase_noun(NP, N, As).
lg_phrase_noun(part(_, NP), N, As) :- nonvar(NP), lg_phrase_noun(NP, N, As).

%% An atom in a tense, its when clause round it or not.
lg_in_tense(at(_, _)) :- !.
% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_in_tense(modified(when(_), A)) :- lg_in_tense(A).
lg_in_tense(modified(sub(_, _), A)) :- lg_in_tense(A).

%% A clause of a joined subject or object (`John and Mary sleep.') is a
%% clause of each item.
lg_notbut(C, CY, CX) :-
    lg_object(C, O), nonvar(O), O = but([NX, Y]), nonvar(NX), NX = not(X), !,
    lg_set_object(C, Y, CY),
    lg_set_object(C, X, CX0),
    lg_deny_clause(CX0, CX).
lg_notbut(C, CY, CX) :-
    lg_subject(C, S), nonvar(S), S = but([NX, Y]), nonvar(NX), NX = not(X), !,
    lg_set_subject(C, Y, CY),
    lg_set_subject(C, X, CX0),
    lg_deny_clause(CX0, CX).

lg_nored(C, Cs) :-
    lg_object(C, O), nonvar(O), O = nor(Xs), is_list(Xs), !,
    findall(C1, ( member(X, Xs), lg_set_object(C, X, C0), lg_deny_clause(C0, C1) ), Cs),
    Cs = [_, _|_].
%% ... and adverbs (`He spoke neither loudly nor softly.'
%% is_not(past(loudly(speak(he)))), is_not(past(softly(speak(he))))).
lg_nored(clause(V, T, pos, S, O, Js), Cs) :-
    is_list(Js), append(B, [J|A], Js), nonvar(J), J = adv(N), nonvar(N), N = nor(Ms), is_list(Ms), !,
    findall(clause(V, T, neg, S, O, Js1), ( member(M, Ms), append(B, [adv(M)|A], Js1) ), Cs),
    Cs = [_, _|_].
lg_nored(C, Cs) :-
    lg_subject(C, S), nonvar(S), S = nor(Xs), is_list(Xs), !,
    findall(C1, ( member(X, Xs), lg_set_subject(C, X, C0), lg_deny_clause(C0, C1) ), Cs),
    Cs = [_, _|_].

lg_deny_clause(clause(V, T, pos, S, O), clause(V, T, neg, S, O)).
lg_deny_clause(clause(V, T, pos, S, O, Js), clause(V, T, neg, S, O, Js)).
lg_deny_clause(copula(T, pos, S, P), copula(T, neg, S, P)).

lg_ored(C, C1, C2) :-
    lg_object(C, O), nonvar(O), O = or([X, Y]), lg_ored_np(X), lg_ored_np(Y),
    ( lg_ored_ind(X) -> true ; lg_ored_ind(Y) ), !,
    lg_set_object(C, X, C1), lg_set_object(C, Y, C2).

%% An item that is an individual, no constant: constants joined by `or'
%% are the constant or(T1, T2) (since 1.135.0: `Heckle hemp or flax.').
lg_ored_ind(X) :- nonvar(X), X = np(_, _, D, _), D == indef, !.
lg_ored_ind(X) :- \+ catch(lg_entity(or([X, X]), ent(const(_), [], const), _), _, fail).

lg_ored_np(X) :- nonvar(X), functor(X, F, _), memberchk(F, [np, np_pp, name, of]).

lg_joined(C, Cs) :-
    lg_subject(C, S), nonvar(S), S = and(Xs), !,
    findall(C1, ( member(X, Xs), lg_set_subject(C, X, C1) ), Cs).
lg_joined(C, Cs) :-
    lg_object(C, O), nonvar(O), O = and(Xs), !,
    findall(C1, ( member(X, Xs), lg_set_object(C, X, C1) ), Cs).

lg_statements([], []).
lg_statements([C|Cs], Items) :-
    lg_statement(C, Items1), lg_statements(Cs, Items2), append(Items1, Items2, Items).

lg_object(clause(_, _, _, _, O), O).
lg_object(clause(_, _, _, _, O, _), O).

lg_set_object(clause(V, T, P, S, _), O, clause(V, T, P, S, O)).
lg_set_object(clause(V, T, P, S, _, J), O, clause(V, T, P, S, O, J)).

%% The second clause of a coordination that says no subject (same) has the
%% first clause's.
lg_same(C2, C1, C2a) :-
    (   lg_subject(C2, S2), S2 == same
    ->  lg_subject(C1, S1), lg_set_subject(C2, S1, C2a)
    ;   C2a = C2
    ).

lg_subject(clause(_, _, _, S, _), S).
lg_subject(clause(_, _, _, S, _, _), S).
lg_subject(copula(_, _, S, _), S).

lg_set_subject(clause(V, T, P, _, O), S, clause(V, T, P, S, O)).
lg_set_subject(clause(V, T, P, _, O, J), S, clause(V, T, P, S, O, J)).
lg_set_subject(copula(T, P, _, Pr), S, copula(T, P, S, Pr)).

%% A statement of a constant is its facts; of every, each or all its rules;
%% of a generic indefinite its rules first and one individual's facts
%% second; of something or someone one individual's facts.
lg_assert(const, _, [], Atoms, _, _, Items) :- !,
    (   memberchk('$q'(_, _, _), Atoms) -> lg_q_rule([], Atoms, Items)
    ;   lg_facts([], Atoms, Items)
    ).
lg_assert(every, T, Conds, Atoms, _, _, Items) :- !,
    lg_q_split(Atoms, Atoms1, QConds), append(Conds, QConds, Conds1),
    lg_rules(Atoms1, T, Conds1, Items).
lg_assert(generic, T, Conds, Atoms, S, Inds, Items) :- !,
    (   ( lg_has_obj(Atoms) -> true ; Atoms = [A0|_], lg_exist_atom(A0) )
    ->  lg_individual(S, Inds, T), lg_ind_facts(Conds, Atoms, Items)
    ;   Atoms = [A1|_], lg_in_tense(A1)
    ->  (   lg_individual(S, Inds, T), lg_ind_facts(Conds, Atoms, Items)
        ;   lg_generic_q_rules(Inds, Atoms, T, Conds, Items)
        )
    ;   (   lg_generic_q_rules(Inds, Atoms, T, Conds, Items)
        ;   lg_individual(S, Inds, T), lg_ind_facts(Conds, Atoms, Items)
        )
    ).
lg_assert(some, T, Conds, Atoms, S, Inds, Items) :- !,
    lg_individual(S, Inds, T),
    (   memberchk('$q'(_, _, _), Atoms) -> lg_q_rule(Conds, Atoms, Items)
    ;   lg_facts(Conds, Atoms, Items)
    ).
lg_assert(no, T, Conds, Atoms, _, _, Items) :- !,
    lg_denied(Atoms, Atoms1),
    lg_rules(Atoms1, T, Conds, Items).
lg_assert(any, T, Conds, Atoms, _, _, Items) :- !,
    lg_rules(Atoms, T, Conds, Items).
lg_assert(Q, _, _, _, _, _, _) :- lg_no(determiner(Q)).

%% A clause's one atom denied, outside its tense and its adjuncts, as a
%% negation is (lg_negated/3); its marks as they are. A clause denied
%% already, or of several atoms, has none.
lg_denied(Atoms, [not(A)|Ms]) :-
    partition(lg_is_mark, Atoms, Ms, Plain),
    ( Plain = [A], A \= not(_) -> true ; lg_no(negation) ).

lg_is_mark('$obj'(_, _, _, _)).
lg_is_mark('$rel'(_)).
lg_is_mark('$q'(_, _, _)).

%% A QUANTIFIED NOUN PHRASE THAT IS NO SUBJECT (since 1.139.0): where a
%% constant's clause has a noun phrase of `every', `no' or `any' as its
%% object, an adposition's or an adjunct's, the statement is a rule over
%% the noun phrase's variable, its conditions the noun's, its conclusion
%% the clause's atom: `He explored every nook.' past(explore(he, A)) :-
%% nook(A); of `no' the atom denied, `We have no bananas.' is_not(have(we,
%% A)) :- banana(A); of `any' the atom as it is, denied or not, `He hadn't
%% had any love.' is_not(pluperfect(have(he, A))) :- love(A). The mark
%% '$q'(Q, Var, Conds) travels beside the atoms; one such noun phrase. An
%% individual beside it is a constant, its facts first, the subject's own
%% (Conds0, `Someone felt panicked before each exam.') before them (`He hadn't had any
%% love in months.' month(a(pl(month))) and is_not(pluperfect(in(have(he,
%% A), a(pl(month))))) :- love(A)). `Not every' is not `every not': an
%% atom denied already has no rule of `every' or `no'.
lg_q_rule(Conds0, Atoms, Items) :-
    select('$q'(Q, V, Conds), Atoms, Atoms1),
    ( memberchk('$q'(_, _, _), Atoms1) -> lg_no(object(Q)) ; true ),
    lg_inds_named(Conds0, [], Used),
    lg_obj_facts(Atoms1, Used, Atoms2, OFacts0),
    append(Conds0, OFacts0, OFacts1),
    %% an individual's facts that name the variable (an indefinite
    %% possessed of `every', since 1.184.0) are rules over it
    partition(lg_names_q(V), OFacts1, VFacts, OFacts),
    partition(lg_is_mark, Atoms2, Ms, Plain),
    lg_q_heads(Q, Plain, Hs),
    append(Hs, Ms, Atoms3),
    lg_rules(Atoms3, V, Conds, Rules),
    findall(fact(A), member(A, OFacts), Facts),
    lg_rules_of(VFacts, V, Conds, VRules),
    append([Facts, VRules, Rules], Items).

lg_names_q(V, F) :- var(V), lg_names_var(F, V).

%% A noun phrase of `every' or `each', a relative clause after it or not.
lg_each_np(P) :- nonvar(P), P = rel(NP, _), !, lg_each_np(NP).
lg_each_np(P) :- nonvar(P), P = np(_, _, D, _), memberchk(D, [every, each]).

lg_q_heads(no, Plain, [not(A)]) :- !, ( Plain = [A], A \= not(_) -> true ; lg_no(negation) ).
lg_q_heads(every, Plain, Plain) :- !, ( member(not(_), Plain) -> lg_no(negation) ; true ).
lg_q_heads(any, Plain, Plain).

%% A QUANTIFIED OBJECT OF A RULE'S SUBJECT (since 1.162.0): where the
%% subject is `every' or a generic indefinite, the object's conditions join
%% the subject's, one rule of two variables (`A truck sees every dog.'
%% see(A, B) :- truck(A), dog(B)); where the generic subject is one
%% individual, the object's rule is the constant's (lg_ind_facts/3 over
%% lg_q_rule/3). A quantified noun phrase in a phrase's adposition phrase
%% makes rules (since 1.163.0, lg_phrase_q/3: `There are six lines in every
%% stanza.'); a question's has none yet (`Who sees every dog?',
%% object(quantifier)).
lg_q_split(Atoms, Atoms, []) :- \+ memberchk('$q'(_, _, _), Atoms), !.
lg_q_split(Atoms, Atoms3, QConds) :-
    select('$q'(Q, _, QConds), Atoms, Atoms1),
    ( memberchk('$q'(_, _, _), Atoms1) -> lg_no(object(Q)) ; true ),
    partition(lg_is_mark, Atoms1, Ms, Plain),
    lg_q_heads(Q, Plain, Hs),
    append(Hs, Ms, Atoms3).

lg_ind_facts(Conds, Atoms, Items) :-
    (   memberchk('$q'(_, _, _), Atoms) -> lg_q_rule(Conds, Atoms, Items) ; lg_facts(Conds, Atoms, Items) ).

lg_generic_q_rules(Inds, Atoms, T, Conds, Items) :-
    lg_q_split(Atoms, Atoms1, QConds), append(Conds, QConds, Conds1),
    lg_generic_rules(Inds, Atoms1, T, Conds1, Items).

%% A quantified noun phrase's mark anywhere in a term: one no statement
%% took up.
lg_has_q(X) :- compound(X), ( X = '$q'(_, _, _) -> true ; X =.. [_|As], member(A, As), lg_has_q(A) ), !.

%% A generic subject's rules; through 1.168.0 none where its noun has a
%% possessor (`Lilies of the valley are racemose.': the rule's variable
%% would lose it), since 1.169.0 the possessor a condition (below). A GENERIC SUBJECT'S ADPOSITION PHRASE (since 1.151.0) is a
%% condition of the rule's variable, the adposition's predicate (`Not a
%% policeman in sight.' is_not(exist(A)) :- policeman(A), in(A, sight);
%% `There is not a policeman in the house.'), in a denied existence
%% alone (lg_denied_exist/1): through 1.150.0 the rule had none, its
%% variable losing the phrase. Of any other clause the subject stays one
%% individual: made a rule, a worse first reading came first (`Hands in
%% the starting position.', hands that position, in the starting); since
%% 1.173.0 it is a rule where no reading of the text has a form without it
%% (logic_readings/3, '$lg_gpp': `A dog in the garden barks.'). None
%% where the phrase's noun is a possessed
%% (`a drop of pity in that man') or `many' or `few' is among its
%% adjectives (`not many fourth termers').
%% A GENERIC SUBJECT'S POSSESSOR (since 1.169.0) is a condition of the
%% rule's variable, of(Var, Possessor), where the possessor is a constant
%% and no other individual has one: `Men of the choleric type take to
%% kicking and smashing.' to(take(A), and(...)) :- man(A), of(A,
%% the(choleric(type))); `Lilies of the valley are racemose.'.
lg_generic_rules(Inds, Atoms, T, Conds0, Items) :-
    (   member('$ind'(V0, of(_, Pc0)), Inds), V0 == T, ground(Pc0),
        \+ ( member('$ind'(V1, of(_, _)), Inds), V1 \== T )
    ->  append(Conds0, [pred(of, [T, const(Pc0)])], Conds)
    ;   memberchk('$ind'(_, of(_, _)), Inds) -> lg_no(possessor(generic))
    ;   Conds = Conds0
    ),
    (   member('$ind'(V, S), Inds), V == T, lg_pp_term(S),
        ( lg_denied_exist(Atoms) -> true ; nb_current('$lg_gpp', on) )
    ->  S =.. [P, S0, Xc],
        ( nonvar(S0), S0 = of(_, _) -> lg_no(possessor(generic)) ; true ),
        ( member(pred(Q, _), Conds), memberchk(Q, [many, few]) -> lg_no(determiner(Q)) ; true ),
        append(Conds, [pred(P, [T, const(Xc)])], Conds1)
    ;   member('$ind'(_, S), Inds), lg_pp_term(S) -> lg_no(adposition(generic))
    ;   Conds1 = Conds
    ),
    lg_rules(Atoms, T, Conds1, Items).

%% A conclusion of no variable is a fact (since 1.136.0): a constant's
%% relative clause is said of the constant whatever the rule's variable is
%% (`Every boy sees the man who sleeps.' says is_sleep(the(man))).
%% AN INDEFINITE OBJECT IN A RULE'S CONCLUSION (since 1.151.0) is its
%% individual a(T), as a statement's is, its facts first and then the rules
%% (`Every child needs a role model.' model(a(nn(role, model))) and
%% need(A, a(nn(role, model))) :- child(A)): one term for every X of the
%% rule, as `He needs a role model.' says a(nn(role, model)) of him; the
%% rule does not say whether each child needs another. None where the
%% object's term or its facts name the rule's variable, or a pronoun of the
%% third person that may stand for it (`Every boy has a dog that he
%% loves.'), lg_rule_objs/4; and none in a conditional yet (a conditional's
%% object made an individual let a worse reading of `We have to advance
%% clocks and watches when we travel eastward.' come first, `have to' and
%% the clocks' adjective `advance').
lg_rules(Atoms, T, Conds, Items) :-
    (   lg_has_obj(Atoms)
    ->  lg_rule_objs(Atoms, Conds, Atoms1, Facts),
        lg_rules_of(Atoms1, T, Conds, Rules),
        append(Facts, Rules, Items)
    ;   lg_rules_of(Atoms, T, Conds, Items)
    ).

lg_rules_of(Atoms, T, Conds, Items) :-
    findall(R, ( member(A, Atoms), ( A = '$rel'(A1) -> R = fact(A1) ; ground(A) -> R = fact(A) ; lg_rule(A, T, Conds, R) ) ), Items).

%% A rule's object individuals: each object's term and its facts ground
%% once all are made (no variable of the rule in them), and no pronoun of
%% the third person among the facts, and no conclusion named by an
%% adposition's word (a copula's adposition phrase, or a verb's word that
%% is an adposition's too: `All mammals except monotremes and marsupials
%% are placental mammals.' read as the verb `except' is none).
lg_rule_objs(Atoms, Conds, Atoms1, Facts) :-
    lg_inds_named(Conds, [], Used),
    lg_obj_facts(Atoms, Used, Atoms1, OFacts),
    (   forall(member('$obj'(_, _, R, _), Atoms), ground(R)), ground(OFacts),
        \+ ( member(F, OFacts), lg_has_pron3(F) ),
        \+ ( member(A, Atoms1), lg_core(A, pred(N, [_, _|_])), atom(N),
             catch(typology_meaning(english, adposition, N), _, fail) )
    ->  true
    ;   lg_no(object(generic))
    ),
    findall(fact(F), member(F, OFacts), Facts).

lg_has_pron3(T) :- atom(T), !, memberchk(T, [he, she, it, they]).
lg_has_pron3(T) :- compound(T), T =.. [_|As], member(A, As), lg_has_pron3(A), !.

%% A denied existence's atom, in a tense or not (since 1.172.0: `There was
%% no change in the mountains.' not(at(past, ...)) has its rule too).
lg_denied_exist(Atoms) :- member(A, Atoms), nonvar(A), A = not(P), nonvar(P), lg_tensed_exist(P), !.

lg_tensed_exist(P) :- compound(P), ( P = pred(exist, _) -> true ; P = at(_, B) -> lg_tensed_exist(B) ).

%% A rule whose conclusion is its only condition says nothing new; a rule
%% with no condition is a fact of a variable (`Everything is mortal.').
lg_rule(A, _, [], fact(A)) :- !.
lg_rule(A, _, Conds, rule(A, B)) :- lg_body(Conds, B).

lg_facts(Conds, Atoms, Items) :-
    lg_inds_named(Conds, [], Used),
    lg_obj_facts(Atoms, Used, Plain, OFacts),
    append([Conds, OFacts, Plain], As),
    findall(fact(A), member(A, As), Items).

lg_body([B], B) :- !.
lg_body(Bs, and(Bs)).

%% One individual: a(T) for an indefinite noun phrase, T its term as in
%% the(T) (a(person), a(big(dog)), a(pl(book)), a(of(pair, a(pl(post)))));
%% since 1.77.0, a(Noun) through 1.76.0 and a_person through 1.75.0), and
%% something and someone.
lg_individual(_, Inds, T) :- member('$ind'(V, Shape), Inds), V == T, !, T = const(a(Shape)).
lg_individual(qp(_, thing), _, const(something)) :- !.
lg_individual(qp(_, person), _, const(someone)) :- !.
%% Of a relative clause or adjectives after it (since 1.164.0): `Something
%% good happened.' past(happen(something)), good(something).
lg_individual(rel(Qp, _), Inds, T) :- nonvar(Qp), Qp = qp(_, _), !, lg_individual(Qp, Inds, T).
lg_individual(S, _, _) :- lg_no(determiner(S)).

%% WHEN (since 1.79.0): in the present, a rule as `if' is (`When liberty
%% becomes license dictatorship is near.': near(dictatorship) :-
%% become(liberty, license)); in a tense, each atom of the main clause is
%% linked to the when clause's one atom, modified(when(B), A), outside both
%% tenses: `The saw buckled when it hit a knot.' is
%% when(past(buckle(the(saw))), past(hit(the(saw), a(knot)))). A pronoun
%% subject of the when clause is the main subject where it agrees with it
%% (`it' the saw; `they' not the house), else a constant of its own.
%% THE OTHER SUBORDINATE CLAUSES (since 1.137.0): `though', `since',
%% `until', `while', `unless', `before' and `after' link each atom of the
%% main clause to the subordinate clause's one atom, as a when clause in a
%% tense does, modified(sub(Kind, B), A), Cocolog Kind(A, B): `He remained
%% uncorrupted though his associates were dishonest.' is
%% though(past(uncorrupted(he)), past(dishonest(of(pl(associate), he)))).
%% Since 1.141.0 `as' too (`Their closeness grew as the night wore on.'
%% as(past(grow(of(closeness, they))), past(wear_on(the(night))))), read
%% back as a subordinator where its clause is an atom, as `before' is.
%% Since 1.146.0 `so' of a result and `so that' of a purpose too (`He
%% left, so they stayed.' so(past(leave(he)), past(stay(they)))).
%% Since 1.153.0 `as if', `as soon as' and `as long as' too (`He felt as if
%% he were ill.' as_if(past(feel(he)), past(ill(he)))).
%% Since 1.161.0 `because' too (`He left because he came.' because(past(leave(he)),
%% past(come(he)))).
lg_sub_kind(K) :- memberchk(K, [though, since, until, while, unless, before, after, as, so, so_that, as_if, as_soon_as, as_long_as, or, because, now_that, till, where]).

lg_when(Main, Cond, Items) :- lg_when(when, Main, Cond, Items).
%% A gerund's subordinate clause (since 1.154.0) is its atom said of the
%% main clause's subject (`He died while undergoing surgery.'
%% while(past(die(he)), undergo(he, surgery))).
lg_when(K, Main, Cond0, Items) :-
    lg_parts(Main, S, Pred),
    lg_entity(S, ent(T, Conds, Q), SMs),
    lg_atoms(Main, T, Pred, Atoms0),
    (   nonvar(Cond0), Cond0 = ger(GV, GO, GJs)
    ->  Cond = clause(GV, present, pos, S, GO, GJs), lg_parts(Cond, _, Pred2), T2 = T, SMs2 = [], CAs2 = []
    ;   Cond = Cond0,
        lg_parts(Cond, S2, Pred2),
        (   lg_pron_agrees(S2, S) -> T2 = T, SMs2 = [], CAs2 = []
        ;   lg_entity(S2, ent(T2, Conds2, Q2), SMs2),
            (   Q2 == const -> CAs2 = []
            ;   Q2 == generic, \+ lg_clause_tense(Cond, present),
                member('$ind'(V2, Sh2), SMs2), V2 == T2
            ->  T2 = const(a(Sh2)), CAs2 = Conds2
            ;   lg_no(determiner(Q2))
            )
        )
    ),
    lg_atoms(Cond, T2, Pred2, Atoms20),
    lg_split_objs(Atoms20, Bs, BObjs),
    ( Bs = [B] -> true ; lg_no(subordinate(K)) ),
    lg_split_objs(Atoms0, As, AObjs),
    maplist(lg_wrap_when(K, B), As, Ws),
    partition(lg_is_ind, SMs, Inds, SObjs),
    lg_quantified_own(Q, SObjs),
    exclude(lg_is_ind, SMs2, SObjs2),
    append([CAs2, Ws, AObjs, SObjs, BObjs, SObjs2], Atoms),
    lg_assert(Q, T, Conds, Atoms, S, Inds, Items).
%% An indefinite subject of a subordinate clause in a tense (since
%% 1.161.0) is an individual, its facts first (`The train derailed because
%% a cow was standing on the tracks.' cow(a(cow)). because(...)).

% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_wrap_when(when, B, A, modified(when(B), A)) :- !.
lg_wrap_when(K, B, A, modified(sub(K, B), A)).

%% A conditional's pronoun subject stands for the main clause's subject: a
%% pronoun subject where it agrees with it, any other where it does not
%% clash (since 1.185.0: `it' never stands for a name or a person, and the
%% `it' of a verb of the weather for nothing; through 1.184.0 `If it rains,
%% John sleeps.' said rain(john), and `If it rains, the dog sleeps.'
%% rain(the(dog))).
lg_cond_refers(P, S, Cond) :-
    \+ ( P = pron(3, sg, n), nonvar(Cond), functor(Cond, clause, _), arg(1, Cond, V), atom(V), lg_weather_verb(V) ),
    (   nonvar(S), S = pron(3, _, _) -> lg_pron_agrees(P, S)
    ;   \+ lg_pron_clash(P, S)
    ).

lg_pron_clash(pron(3, sg, n), S) :-
    nonvar(S), ( S = name(_) -> true ; S = np(M, sg, _, _), atom(M), typology_meaning(english, person, M) ).

lg_weather_verb(V) :- memberchk(V, [rain, snow, hail, drizzle, sleet, pour, thunder, freeze, storm]).

lg_atom_denied(A) :- compound(A), ( A = not(_) -> true ; ( A = at(_, B) ; A = modified(_, B) ), lg_atom_denied(B) ).

%% A pronoun of the third person agrees with a noun phrase of its number
%% and its kind: `it' with a thing's, `he' and `she' with a person's or a
%% name, `they' with any plural.
lg_pron_agrees(P, S) :-
    nonvar(P), P = pron(3, N, G), nonvar(S), nonvar(N),
    (   S = np(M, Num, _, _) -> N == Num, lg_pron_kind(N, G, M)
    ;   S = name(_) -> N == sg, nonvar(G), G \== n
    ;   S = of(_, NP) -> lg_pron_agrees(P, NP)
    ;   S = pron(3, N2, G2) -> N == N2, G == G2
    ).

lg_pron_kind(pl, _, _) :- !.
lg_pron_kind(sg, G, M) :-
    nonvar(G),
    ( typology_meaning(english, person, M) -> memberchk(G, [m, f]) ; G == n ).

%% IF: the conditional's conclusions are its main clause's atoms; its
%% conditions the main subject's own (person(X)), then the if clause's
%% atoms and their conditions. A pronoun subject of the if clause stands
%% for the main clause's subject where that subject is of the third person,
%% and since 1.147.0 where a pronoun subject agrees with it (`If it rains,
%% he sleeps.' is_sleep(he) :- rain(it): through 1.146.0 rain(he));
%% something and someone are the variable. A COMMAND'S CONDITION (since
%% 1.147.0: `Close the door if it rains.' imperative(is_close(you,
%% the(door))) :- rain(it)) keeps its own pronoun: through 1.146.0 `it' was
%% the command's subject, rain(you), and the command under `if' or `when'
%% had no form.
%% AN INDEFINITE NOUN PHRASE IN A CONDITIONAL (since 1.185.0): the
%% condition's subject a variable of the rule's body, its noun a condition,
%% as an indefinite object of the condition always was (`If a dog barks,
%% John wakes.' wake(john) :- dog(A), bark(A)); the conclusion's object, of
%% a constant subject, one individual whose facts hold where the
%% conclusion does, rules of the same body (`If it rains, John buys an
%% umbrella.' umbrella(a(umbrella)) :- rain(it). buy(john, a(umbrella)) :-
%% rain(it)), as an individual of `every''s rule is (lg_q_rule/3).
lg_conditional(Main, Cond, Items) :-
    lg_parts(Main, S, Pred),
    lg_entity(S, ent(T, Conds, _), SMs),
    lg_atoms(Main, T, Pred, Atoms0),
    exclude(lg_is_ind, SMs, SObjs),
    append(Atoms0, SObjs, Atoms1),
    (   lg_has_obj(Atoms1)
    ->  ( nonvar(T), T = const(_), Conds == [], \+ lg_has_obj(SObjs) -> true ; lg_no(object(generic)) ),
        lg_obj_facts(Atoms1, [], AtomsP, OFacts), append(OFacts, AtomsP, Atoms)
    ;   Atoms = Atoms1
    ),
    lg_parts(Cond, S2, Pred2),
    (   nonvar(S2), S2 = pron(3, _, _), \+ ( nonvar(S), S = pron(PS, _, _), PS \== 3 ),
        lg_cond_refers(S2, S, Cond)
    ->  T2 = T, Conds2 = [], SMs2 = []
    ;   lg_entity(S2, ent(T2, Conds2, Q2), SMs0),
        (   Q2 == const -> SMs2 = SMs0
        ;   Q2 == generic, SMs0 = ['$ind'(V2, _)|SMs2], V2 == T2 -> true
        ;   lg_no(determiner(Q2))
        )
    ),
    lg_atoms(Cond, T2, Pred2, Atoms21),
    %% a variable of the body under a denial would say that one is there
    %% and is not (`when there is no rain' is no rain(A), is_not(exist(A)))
    ( var(T2), member(A21, Atoms21), lg_atom_denied(A21) -> lg_no(negation) ; true ),
    append(Atoms21, SMs2, Atoms20),
    lg_obj_conds(Atoms20, Atoms2, OConds2),
    append([Conds, Conds2, Atoms2, OConds2], Body),
    findall(R, ( member(A, Atoms), lg_rule(A, T, Body, R) ), Items).

%% ---- a clause's parts ---------------------------------------------------------------

lg_parts(C, _, _) :- var(C), !, lg_no(shape(C)).
lg_parts(copula(T, P, S, Pred), S, Pred) :- !, lg_present(T, P).
lg_parts(clause(V, T, P, S, O), S, verb(V, O)) :- !, lg_present(T, P).
lg_parts(clause(V, T, P, S, O, Js), S, verb(V, O)) :- !,
    lg_present(T, P),
    %% `have' with no object and a phrase of `to' is `have to' read apart
    %% (since 1.185.0: `We have to advance clocks ...' read as have(we) to
    %% the clocks): no statement of having
    ( V == have, O == none, is_list(Js), memberchk(pp(to, _), Js) -> lg_no(shape(have_to)) ; true ).
lg_parts(C, _, _) :- lg_no(shape(C)).

lg_present(T, P) :-
    ( lg_tense(T) -> true ; lg_no(tense(T)) ),
    ( memberchk(P, [pos, neg]) -> true ; lg_no(negation) ).

%% Since 1.82.0 the imperative too: a command is its atoms in it, its
%% subject you (`Construct a proof.' is imperative(construct(you,
%% a(proof)))).
%% The progressive of a tense (since 1.102.0), prog(T): `The engine is
%% idling.' is progressive(idle(the(engine))).
%% The conditional and the modals (since 1.108.0): `The dog would sleep.'
%% is conditional(sleep(the(dog))), `No one can live forever.'
%% is_not(can(forever(live(A)))), each modal(M) its own name M.
lg_tense(T) :- atom(T), memberchk(T, [present, past, future, perfect, pluperfect, imperfect, imperative, conditional]).
lg_tense(prog(T)) :- atom(T), memberchk(T, [present, past, future, perfect, pluperfect]).
lg_tense(modal(M)) :- atom(M), memberchk(M, [can, could, may, might, must, ought, shall, should]).
%% A modal before the perfect and the conditional's (since 1.162.0): `The
%% carpenter should have used his tape measure.' is should_have(use(...)).
lg_tense(modal_perfect(M)) :- atom(M), memberchk(M, [could, may, might, must, should]).
lg_tense(conditional_perfect).

%% A clause's tense, and its atoms in it: present as they are, any other
%% each at(Tense, Atom).
lg_dep_past(T) :- memberchk(T, [past, perfect, pluperfect, imperfect]), !.
lg_dep_past(T) :- nonvar(T), T =.. [_, T1], lg_dep_past(T1).

lg_dep_clause(P, T, S, copula(T, pos, S, P)) :- nonvar(P), P = adj(_), !.
lg_dep_clause(P, T, S, clause(V, T, pos, S, O, Js)) :- nonvar(P), P = ger(V, O, Js), !.
%% An absolute phrase (since 1.160.0) is its own subject's statement in the
%% main clause's tense: `Replied offhand, his mind a million miles away.'
%% past(away(of(mind, he), a(pl(a_million(mile))))).
lg_dep_clause(P, T, _, copula(T, Pol, S2, Pred)) :- nonvar(P), P = abs(copula(_, Pol, S2, Pred)), !.
lg_dep_clause(P, _, _, _) :- lg_no(dep(P)).

lg_clause_tense(copula(T, _, _, _), T).
lg_clause_tense(clause(_, T, _, _, _), T).
lg_clause_tense(clause(_, T, _, _, _, _), T).

lg_tensed(present, As, As) :- !.
lg_tensed(_, [], []).
%% An atom denied inside the clause (since 1.145.0: `rather than') takes
%% the tense inside its negation, as a negation's clause does.
lg_tensed(T, [A|As], [B|Bs]) :- ( nonvar(A), A = not(A1) -> B = not(at(T, A1)) ; B = at(T, A) ), lg_tensed(T, As, Bs).

%% The atoms a clause says of its subject's term T, in the clause's tense;
%% an object is a constant.
lg_atoms(C, T, Pred, Atoms) :-
    lg_atoms_(C, T, Pred, Atoms00),
    lg_split_objs(Atoms00, Atoms0, Objs),
    lg_patient_named(C, Atoms0),
    lg_clause_adjuncts(C, T, Js, JObjs),
    lg_adjuncted(Js, Atoms0, Atoms1),
    lg_clause_tense(C, Tn),
    lg_tensed(Tn, Atoms1, Atoms2),
    lg_clause_polarity(C, Pol),
    lg_negated(Pol, Atoms2, Atoms3),
    append([Atoms3, Objs, JObjs], Atoms).

%% A passive's infinitive of purpose names the object's term, the second
%% argument of the clause's atom ('$pinf'/2, lg_pass_purpose/2).
lg_patient_named(clause(_, _, _, _, _, Js), [A|_]) :-
    member(J, Js), nonvar(J), J = '$pinf'(_, X), var(X), !,
    (   lg_core(A, pred(_, [_, To|_])), \+ ( nonvar(To), To = fun(_, _) )
    ->  maplist(lg_patient_of(To), Js)
    ;   lg_no(passive(purpose))
    ).
lg_patient_named(_, _).

lg_patient_of(To, J) :- ( nonvar(J), J = '$pinf'(_, X) -> X = To ; true ).

%% The name of a noun and its plain adjectives joined (since 1.173.0):
%% good_swimmer, plaster_saint; not of `one', which stands for a noun, nor
%% of a comparative (`He is no better today.', `today' read as a noun).
lg_joined_name(N, As, M) :-
    atom(N), N \== one, maplist(lg_joined_word, As, Ws),
    append(Ws, [N], Parts), atomic_list_concat(Parts, '_', M).

lg_joined_word(A, A) :- atom(A), !, \+ catch(ty_cmp_word(english, _, _, A), _, fail).
lg_joined_word(n(A), A) :- atom(A).

%% A NEGATION (since 1.109.0) is said round the clause's one atom, outside
%% its tense: `John did not sleep.' is not(at(past, sleep(john))), Cocolog
%% is_not(past(is_sleep(john))) (not/1 is Cocolog's). A clause of several
%% atoms denied has none (`The dog is not big and black.': not both, or
%% neither?).
lg_negated(pos, As, As) :- !.
lg_negated(neg, [A], [not(A)]) :- !.
lg_negated(_, _, _) :- lg_no(negation).

lg_clause_polarity(copula(_, P, _, _), P).
lg_clause_polarity(clause(_, _, P, _, _), P).
lg_clause_polarity(clause(_, _, P, _, _, _), P).

%% AN INDEFINITE NOUN PHRASE THAT IS NO SUBJECT (an object since 1.74.0;
%% an adjunct's, a possessor and a possessed since 1.77.0) is a variable
%% at first, and its noun's conditions travel beside the atoms as
%% '$obj'(Shape, Var, Raw, Conds): Shape its term (letter, big(dog),
%% pl(book), of(bag, ...)), Var the term an atom names it by, Raw the term
%% a possessed's term names it by. A statement makes it an individual
%% (lg_obj_facts/3: Raw a(Shape), Var const(Raw), its conditions facts), a
%% question or a condition keeps the variable and its conditions in the
%% body (lg_obj_conds/3), a rule's conclusion has no form of it (`Every
%% boy sees a dog.': each boy may see another dog).
lg_split_objs([], [], []).
lg_split_objs([O|As], Ps, [O|Os]) :- O = '$obj'(_, _, _, _), !, lg_split_objs(As, Ps, Os).
lg_split_objs([O|As], Ps, [O|Os]) :- O = '$rel'(_), !, lg_split_objs(As, Ps, Os).
lg_split_objs([O|As], Ps, [O|Os]) :- O = '$q'(_, _, _), !, lg_split_objs(As, Ps, Os).
lg_split_objs([A|As], [A|Ps], Os) :- lg_split_objs(As, Ps, Os).

%% An object's individual is named apart from the ones its sentence named
%% before it (since 1.89.0: `A dog sees a dog.' is see(a(dog), a(dog, 2));
%% through 1.88.0 a dog that sees itself). Used holds Shape-K pairs.
lg_obj_facts([], _, [], []).
lg_obj_facts(['$obj'(S, V, R, Cs)|As], Used, Ps, Fs) :- !,
    (   var(R)
    ->  lg_ind_free(S, Used, 1, K),
        ( K =:= 1 -> R = a(S) ; R = a(S, K) ),
        Used1 = [S-K|Used]
    ;   Used1 = Used
    ),
    V = const(R),
    lg_obj_facts(As, Used1, Ps, Fs0),
    append(Cs, Fs0, Fs).
lg_obj_facts(['$rel'(A)|As], Used, Ps, [A|Fs]) :- !, lg_obj_facts(As, Used, Ps, Fs).
lg_obj_facts([A|As], Used, [A|Ps], Fs) :- lg_obj_facts(As, Used, Ps, Fs).

lg_ind_free(S, Used, K0, K) :-
    (   member(S1-K0, Used), S1 =@= S -> K1 is K0 + 1, lg_ind_free(S, Used, K1, K) ; K = K0 ).

lg_obj_conds([], [], []).
lg_obj_conds(['$rel'(A)|As], Ps, [A|Fs]) :- !, lg_obj_conds(As, Ps, Fs).
lg_obj_conds(['$obj'(_, V, R, Cs)|As], Ps, Fs) :- !,
    R = V,
    lg_obj_conds(As, Ps, Fs0),
    append(Cs, Fs0, Fs).
lg_obj_conds([A|As], [A|Ps], Fs) :- lg_obj_conds(As, Ps, Fs).

lg_has_obj(Atoms) :- memberchk('$obj'(_, _, _, _), Atoms).

%% A clause's adjuncts at level 2: pp(Prep, Term) of a constant or (since
%% 1.77.0) an indefinite noun phrase's individual, its marks beside them;
%% adv(M), each adverb of a joined pair its own.
lg_clause_adjuncts(clause(_, _, _, _, _, Js), T, Ks, Os) :- !, lg_adjuncts(Js, T, Ks, Os).
lg_clause_adjuncts(_, _, [], []).

lg_adjuncts([], _, [], []).
lg_adjuncts([J|Js], T, Ks, Os) :-
    lg_adjunct(J, T, K1, O1),
    lg_adjuncts(Js, T, Ks2, Os2),
    append(K1, Ks2, Ks),
    append(O1, Os2, Os).

lg_adjunct(J, _, _, _) :- var(J), !, lg_no(adjunct(J)).
%% AN INFINITIVE OF PURPOSE (since 1.96.0) is the adjunct pp(to, Atom), its
%% atom said of the clause's subject: `He used pressure to stop the
%% bleeding.' is to(use(he, pressure), stop(he, the(bleeding))).
lg_adjunct(Inf, S, [pp(to, F)], Rels) :- lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, S, V2, O2, Js2, F, Rels).
lg_adjunct('$pinf'(Inf, To), _, [pp(to, F)], Rels) :- lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, To, V2, O2, Js2, F, Rels).
lg_adjunct(pp(P, NP), _, [pp(P, T)], Os) :- atom(P), !,
    lg_arg(adjunct, NP, T, _, Os).
lg_adjunct(adv(M), _, [adv(M)], []) :- atom(M), !.
%% A NOUN PHRASE OF TIME AS AN ADJUNCT (since 1.140.0) is the predicate
%% at_time(Atom, Term): `He painted all day.' past(at_time(paint(he),
%% all(day))), `all' before a singular noun the whole of it; `every',
%% `each' a rule over its variable (`She topped her class every year.'
%% past(at_time(top(she, of(class, she)), A)) :- year(A)); `this', `that',
%% `last', `next' a constant (this(year), last(week)).
lg_adjunct(time(NP), _, [pp(at_time, T)], Os) :- !, lg_time_arg(NP, T, Os).
%% A NOUN PHRASE OF MEASURE BEFORE AN ADVERB (since 1.159.0) is the adverb's
%% predicate of two, as an adposition's: `The explosion was heard a mile
%% away.' past(away(hear(someone, the(explosion)), a(mile))).
lg_adjunct(meas(M, NP), _, [pp(M, T)], Os) :- atom(M), !, lg_arg(adjunct, NP, T, _, Os).
%% Adverbs joined by `or' or `either ... or' (since 1.163.0) are one adverb,
%% their names joined as adjectives' are (`He acted quickly or slowly.'
%% quickly_or_slowly(past(act(he)))).
lg_adjunct(adv(C), _, [adv(N)], []) :- nonvar(C), ( C = or(Ms) ; C = either(Ms) ), is_list(Ms), forall(member(M, Ms), atom(M)), lg_or_name(Ms, N), !.
lg_adjunct(adv(C), _, Ks, []) :- nonvar(C), ( C = and(Ms) ; C = but(Ms) ), is_list(Ms), forall(member(M, Ms), atom(M)), !,
    findall(adv(M), member(M, Ms), Ks).
lg_adjunct(J, _, _, _) :- lg_no(adjunct(J)).

lg_time_arg(NP, const(all(T)), []) :- nonvar(NP), NP = np(N, sg, all, As), !,
    lg_np_term(N, sg, As, T).
lg_time_arg(NP, T, Os) :- lg_arg(adjunct, NP, T, _, Os).

%% Each atom inside its adjuncts, the first the innermost.
lg_adjuncted([], As, As) :- !.
lg_adjuncted(_, [], []).
lg_adjuncted(Js, [A|As], [B|Bs]) :- foldl(lg_wrap_adjunct, Js, A, B), lg_adjuncted(Js, As, Bs).

lg_wrap_adjunct(J, A, modified(J, A)).

%% The definite article's mark before a copula's comparative or
%% superlative (since 1.175.0, the(adv(M, A)), ap(the(adv(M, A)), PP)) is
%% looked through: `She is the smartest.' smartest(she), as `She is
%% smartest.'.
lg_the_cmp(X, Y) :-
    (   nonvar(X), X = the(A), nonvar(A), A = adv(_, _) -> Y = A
    ;   nonvar(X), X = ap(T, P), nonvar(T), T = the(A), nonvar(A), A = adv(_, _) -> Y = ap(A, P)
    ;   Y = X
    ).

lg_atoms_(copula(_, _, _, _), T, adj(As0), Atoms) :- !,
    maplist(lg_the_cmp, As0, As),
    lg_ap_split(As, Ps, Aps),
    lg_adjectives(Ps, Ms),
    lg_preds_of(Ms, T, Atoms0),
    lg_ap_atoms(Aps, T, Atoms1, Os),
    append([Atoms0, Atoms1, Os], Atoms).
%% A COPULA'S DEFINITE NOUN PHRASE (since 1.140.0) is the same thing as the
%% subject: same(Subject, Term), `Leather is the latest vogue.'
%% same(leather, the(latest(vogue))), `That was not the case.'
%% is_not(past(same(that, the(case)))).
%% A question word as the predicate of a question after a verb (since
%% 1.160.0) is its constant: same(the(knocker), who).
lg_atoms_(copula(_, _, _, _), T, NP, [pred(same, [T, const(M)])]) :-
    nonvar(NP), NP = '$const'(M), atom(M), !.
lg_atoms_(copula(_, _, _, _), T, NP, [pred(same, [T, C])|Ms]) :-
    nonvar(NP), NP = np(_, Num, def, _), memberchk(Num, [sg, pl]), !,
    lg_arg(object, NP, C, _, Ms).
%% A NAME AS A COPULA'S PREDICATE (since 1.166.0) is the same thing too:
%% `His home is New Jersey.' same(of(home, he), new_jersey), and so an
%% object's complement (`They called him John.' past(is_call(they, he,
%% same(he, john)))).
lg_atoms_(copula(_, _, _, _), T, NP, [pred(same, [T, C])|Ms]) :-
    nonvar(NP), NP = name(_), !,
    lg_arg(object, NP, C, _, Ms).
%% One with an adposition phrase after it (since 1.143.0): the same thing,
%% and the adposition's atom said of the subject (`He was the hero in the
%% war.' past(same(he, the(hero))), past(in(he, the(war)))); an individual
%% the adposition's term is, first, as for an indefinite one.
lg_atoms_(C0, T, np_pp(H, pp(P, X)), Atoms) :-
    C0 = copula(_, _, _, _), nonvar(H), H = np(_, Num, def, _), memberchk(Num, [sg, pl]), atom(P), !,
    lg_arg(object, H, C, _, Ms),
    lg_arg(object, X, Xc, _, Os),
    (   Os == [] -> append([[pred(same, [T, C])|Ms], [pred(P, [T, Xc])]], Atoms)
    ;   append([[pred(P, [T, Xc])|Os], [pred(same, [T, C])|Ms]], Atoms)
    ).
%% A COPULA'S NOUN PHRASE WITH A RELATIVE CLAUSE (since 1.140.0): the noun
%% phrase's atoms, and the relative clause's said of the subject, its gap
%% the subject's term, a definite one's its own (`Wheat is the stuff they
%% use to make bread.' same(wheat, the(stuff)) and to(use(they,
%% the(stuff)), make(they, bread))): `He is a man who enjoys his comfort.' man(he) and
%% enjoy(he, of(comfort, he)); of a constant each in its own tense, of a
%% rule's variable only in the present (`An integer is a number that is
%% not a fraction.' number(X) :- integer(X), is_not(fraction(X)) :-
%% integer(X)). A head of `some' says nothing of the subject (since 1.147.0:
%% `It is something mystical.' mystical(it), `It is something that he saw.'
%% past(see(he, it))).
lg_atoms_(C0, T, rel(NP, Cl), Atoms) :-
    C0 = copula(Tn, Pol, _, _), nonvar(NP), !,
    ( NP = qp(some, _) -> Atoms1 = [] ; lg_atoms_(C0, T, NP, Atoms1) ),
    ( Atoms1 = [pred(same, [_, G])|_] -> true ; G = T ),
    lg_rel_atoms(Cl, G, RAs),
    lg_split_objs(RAs, RPlain, RObjs),
    (   nonvar(G), G = const(_) -> maplist(lg_rel_mark, RPlain, RMarks)
    ;   Tn == present, Pol == pos -> RMarks = RPlain
    ;   lg_no(predicate(relative))
    ),
    append([Atoms1, RMarks, RObjs], Atoms).
lg_atoms_(copula(_, _, _, _), _, np(_, _, indef, [such|_]), _) :- !, lg_no(determiner(such)).
%% `SOME' OR `NO' BEFORE A COPULA'S NOUN (since 1.148.0): some is a's
%% (`The only growth was some salt grass.' grass(of(only(growth), ...)) and
%% nn(salt, ...)), no the noun's one atom denied (`He is no slouch.'
%% not(slouch(he))); no with an adjective would deny several atoms, so
%% (since 1.173.0) it denies one atom named by the adjectives and the noun,
%% as a noun of relation with adjectives is named (`He's no plaster saint.'
%% not(plaster_saint(he)), `He is not a good swimmer.' not(good_swimmer(he))).
lg_atoms_(copula(_, _, _, _), T, np(N, Num, some, As0), Atoms) :- !,
    lg_atoms_(copula(present, pos, none, none), T, np(N, Num, indef, As0), Atoms).
lg_atoms_(copula(_, _, _, _), T, np(N, _, no, As), [not(pred(M, [T]))]) :- !,
    ( As == [] -> M = N ; lg_joined_name(N, As, M) -> true ; lg_no(negation) ).
lg_atoms_(copula(_, Pol, _, _), T, np(N, _, D, As), [pred(M, [T])]) :-
    Pol == neg, memberchk(D, [indef, mass]), As = [_|_], lg_joined_name(N, As, M), !.
%% `ONE' WITH ADJECTIVES AS A COPULA'S NOUN (since 1.172.0, the English
%% template's pro_form noun) stands for a noun said before it, so only
%% the adjectives are said: `The argument was essentially a technical
%% one.' past(essentially(technical(the(argument)))).
lg_atoms_(copula(_, _, _, _), T, np(N, _, D, As0), Atoms) :-
    memberchk(D, [indef, mass]), !,
    lg_np_aps(As0, As, XMs),
    lg_adjectives(As, Ms),
    ( N == one, Ms \== [] -> Ns = Ms ; Ns = [N|Ms] ),
    lg_preds_of(Ns, T, Atoms0),
    append(Atoms0, XMs, Atoms).
%% A NOUN OF RELATION (since 1.78.0): a copula's noun phrase with a
%% possessor is a predicate of two, the noun's, of the subject and the
%% possessor: `John is Mary's father.' and `John is the father of Mary.'
%% are father(john, mary), `Sculpture is a form of art.' form(sculpture,
%% art). ONE WITH ADJECTIVES (since 1.141.0) says them of the
%% relation, not of the subject, in its name, the words joined as a
%% comparative's are (lg_relation_name/3): `Her constant complaints were
%% the main source of his frustration.' main_source(of(pl(constant(complaint)),
%% she), of(frustration, he)), `the most common type of glaucoma'
%% most_common_type(X, glaucoma); back, the name taken apart.
%% A PART AS A COPULA'S PREDICATE (since 1.147.0) is a predicate of two named
%% as the part's constant is: `He is one of the boys.' one_of(he,
%% the(pl(boy))).
lg_atoms_(copula(_, _, _, _), T, part(Q, NP), [pred(F, [T, C])|Ms]) :-
    atom(Q), lg_part_fun(Q, F), !,
    lg_arg(part, NP, C, _, Ms).
%% A POSSESSIVE PRONOUN ALONE AS A COPULA'S PREDICATE (since 1.179.0) is
%% no noun of relation: the subject is the possessor's one, same/2 (`The
%% book is his.' same(the(book), of(one, he))).
lg_atoms_(copula(_, _, _, _), T, of(P, NP), [pred(same, [T, C])|Ms]) :-
    nonvar(NP), NP = np(one, _, def, As), As == [], !,
    lg_arg(object, of(P, NP), C, _, Ms).
lg_atoms_(copula(_, _, _, _), T, of(P, NP), [pred(N, [T, Pc])|Ms]) :-
    nonvar(NP), NP = np(N0, _, D, As), memberchk(D, [def, indef, mass]), !,
    lg_relation_name(N0, As, N),
    lg_arg(possessor, P, Pc, _, Ms).

%% A noun of relation's name: the noun, its adjectives' words before it (a
%% graded one's adverb first), joined by `_'. A number's word and `own'
%% are none (`He is one hell of a jumper.', `his own boss').
lg_relation_name(N, [], N) :- !.
lg_relation_name(N, As, Name) :-
    maplist(lg_rel_mod_words, As, Wss), append(Wss, Ws),
    append(Ws, [N], All), atomic_list_concat(All, '_', Name).

lg_rel_mod_words(A, [A]) :- atom(A), A \== own, \+ lg_count_det(A), catch(typology_meaning(english, adjective, A), _, fail), !.
lg_rel_mod_words(adv(M, A), [M, A]) :- atom(M), atom(A), lg_grade_adverb(M), !.
%% A noun before the noun of relation (since 1.174.0): `He was a charter
%% member of the movement.' charter_member(he, the(movement)), `Her book
%% was a treasure trove of new ideas.'
lg_rel_mod_words(n(M), [M]) :- atom(M), !.
lg_rel_mod_words(_, _) :- lg_no(relation(adjective)).
lg_atoms_(copula(_, _, _, _), T, pp(P, NP), [pred(P, [T, To])|Os]) :- atom(P), !,
    lg_arg(object, NP, To, _, Os).
%% A copula's noun phrase of measure before an adverb (since 1.160.0) is
%% the adverb's predicate of two, as an adposition's: `The town is ten
%% miles away.' away(the(town), a(pl(ten(mile)))).
lg_atoms_(copula(_, _, _, _), T, meas(M, NP), [pred(M, [T, To])|Os]) :- atom(M), !,
    lg_arg(object, NP, To, _, Os).
%% AN ADVERB BEFORE A COPULA'S NOUN PHRASE (since 1.144.0) is round each
%% atom said of the subject, as a clause's adverb is round its verb's:
%% `He is still a child.' still(child(he)), `The holding company was just
%% a blind.' past(just(blind(the(nn(holding, company))))).
lg_atoms_(C0, T, adv(M, P), Atoms) :-
    C0 = copula(_, _, _, _), atom(M), nonvar(P), !,
    lg_atoms_(C0, T, P, Atoms0),
    ( P = np_pp(_, pp(Pp, _)) -> true ; Pp = '$none' ),
    maplist(lg_adv_round(M, T, Pp), Atoms0, Atoms).
%% A COPULA'S INDEFINITE NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT
%% (since 1.143.0): the noun phrase's atoms and the adposition's, each said
%% of the subject: `He is a man with a hat.' man(he), with(he, a(hat));
%% `He was a hero in the war.' past(hero(he)), past(in(he, the(war))).
%% Where the adposition's term is an individual, its atom comes first, so
%% that the way back says the individual's facts with it (`He is with a
%% hat. He is a man.').
lg_atoms_(C0, T, np_pp(H, pp(P, X)), Atoms) :-
    C0 = copula(_, _, _, _), nonvar(H), H = np(_, _, D, _), memberchk(D, [indef, mass]), atom(P), !,
    lg_atoms_(C0, T, H, Atoms1),
    lg_arg(object, X, Xc, _, Os),
    (   Os == [] -> append(Atoms1, [pred(P, [T, Xc])], Atoms)
    ;   append([pred(P, [T, Xc])|Os], Atoms1, Atoms)
    ).
%% A NOUN OF RELATION WITH AN ADPOSITION PHRASE AFTER IT (since 1.155.0):
%% the relation's atom and the adposition's, each said of the subject, as
%% for a plain noun phrase: `The dog is his friend from school.'
%% friend(the(dog), he), from(the(dog), school).
lg_atoms_(C0, T, np_pp(H, pp(P, X)), Atoms) :-
    C0 = copula(_, _, _, _), nonvar(H), H = of(_, _), atom(P), !,
    lg_atoms_(C0, T, H, Atoms1),
    lg_arg(object, X, Xc, _, Os),
    (   Os == [] -> append(Atoms1, [pred(P, [T, Xc])], Atoms)
    ;   append([pred(P, [T, Xc])|Os], Atoms1, Atoms)
    ).
%% AN INFINITIVE AFTER A COPULA'S NOUN PHRASE (since 1.156.0): where the
%% subject is `it', the infinitive's term to(Atom) is what the noun phrase
%% is said of (`It is a crime to commit suicide.' crime(to(commit(someone,
%% suicide))), `It is their practice to give annual raises.'
%% practice(to(give(someone, a(pl(annual(raise))))), they)); with another
%% subject, an indefinite noun phrase's atoms and to(Subject, Atom), as a
%% noun's adposition phrase says its own (`His power was a temptation to
%% abuse it.' temptation(...), to(..., abuse(someone, it))), and a
%% definite or possessed one the same thing as the constant of the noun
%% and its infinitive (the(to(N, Atom)), of(to(N, Atom), P)).
lg_atoms_(C0, T, np_pp(H, Inf), Atoms) :-
    C0 = copula(_, _, S, _), nonvar(H), nonvar(Inf), Inf =.. [inf|_], lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, const(someone), V2, O2, Js2, F, Rels),
    (   S == pron(3, sg, n) -> lg_atoms_(C0, fun(to, [F]), H, Atoms0), append(Atoms0, Rels, Atoms)
    ;   H = np(_, _, D, _), memberchk(D, [indef, mass])
    ->  lg_atoms_(C0, T, H, Atoms1), append(Atoms1, [pred(to, [T, F])|Rels], Atoms)
    ;   lg_arg(object, np_pp(H, Inf), C, _, Ms), Atoms = [pred(same, [T, C])|Ms]
    ).
%% A CLAUSE AS A COPULA'S PREDICATE (since 1.163.0) is the same thing as
%% the subject, its term that(Atom): `The truth is that she left.'
%% same(the(truth), that(past(leave(she)))).
lg_atoms_(copula(_, _, _, _), T, X, [pred(same, [T, fun(that, [F])])|Rels]) :-
    nonvar(X), X = that(C), !,
    lg_marks_out(on, lg_that_fun(C, F), Rels).
%% AN INFINITIVE AS A COPULA'S PREDICATE (since 1.155.0) is the same thing
%% as the subject, its term to(Atom), the infinitive's atom said of
%% someone: `Their answer was to sue me.' past(same(of(answer, they),
%% to(sue(someone, i)))).
lg_atoms_(copula(_, _, _, _), T, Inf, [pred(same, [T, fun(to, [F])])|Rels]) :-
    nonvar(Inf), Inf =.. [inf|_], lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, const(someone), V2, O2, Js2, F, Rels).
lg_atoms_(copula(_, _, _, _), _, Pred, _) :- nonvar(Pred), Pred = such(_), !, lg_no(determiner(such)).
%% A COPULA'S TWO PREDICATES JOINED (since 1.156.0) are the atoms of each,
%% said of the subject; a denied first one of `but' its one atom denied, as
%% `rather than' denies one (`The nomination was brief and to the point.'
%% past(brief(the(nomination))), past(to(the(nomination), the(point))); `The
%% factor is not nitrate but phosphate.' is_not(nitrate(the(factor))),
%% phosphate(the(factor))). `Or' has none (level 2 says no choice).
%% A CLEFT OF NOT X BUT Y (since 1.157.0): `it', a copula and not X but Y
%% with a relative clause after Y say the relative clause's atoms of Y and
%% its one atom of X denied (`It is not work but worry that kills.'
%% kill(worry), is_not(kill(work))), not that `it' is worry.
lg_atoms_(C0, _, J, Atoms) :-
    C0 = copula(_, _, S, _), S == pron(3, sg, n),
    nonvar(J), J = but([NX, R]), nonvar(NX), NX = not(X), nonvar(R), R = rel(Y, Cl), nonvar(Cl), !,
    lg_arg(object, Y, Ty, _, My),
    lg_rel_atoms(Cl, Ty, RY),
    lg_arg(object, X, Tx, _, Mx),
    lg_rel_atoms(Cl, Tx, RX),
    lg_split_objs(RY, PY, OY),
    lg_split_objs(RX, PX, OX),
    ( PX = [B] -> true ; lg_no(cleft) ),
    append([PY, [not(B)]], Plain),
    maplist(lg_rel_mark, Plain, Marks),
    append([Marks, OY, OX, My, Mx], Atoms).
lg_atoms_(C0, T, J, Atoms) :-
    C0 = copula(_, _, _, _), nonvar(J), J =.. [K, [P1, P2]], memberchk(K, [and, but]), !,
    lg_jpred_atoms(C0, T, P1, A1),
    lg_jpred_atoms(C0, T, P2, A2),
    append(A1, A2, Atoms).
%% A copula's two predicates joined by `or' (since 1.157.0): the atom
%% or(A, B) of each one's one atom (`The talk was short or to the
%% point.').
lg_atoms_(C0, T, or([P1, P2]), [modified(sub(or, B), A)]) :-
    C0 = copula(_, _, _, _), nonvar(P1), nonvar(P2), !,
    lg_atoms_(C0, T, P1, A1),
    lg_atoms_(C0, T, P2, A2),
    ( A1 = [A], A2 = [B] -> true ; lg_no(or(predicate)) ).

lg_atoms_(copula(_, _, _, _), _, Pred, _) :- !, lg_no(predicate(Pred)).
lg_atoms_(_, T, verb(V, none), [pred(V, [T])]) :- !.
%% AN INFINITIVE AS A VERB'S OBJECT (since 1.95.0) is a term, to(Atom), its
%% atom the infinitive's verb said of the clause's own subject, with its
%% object and adjuncts: `He tried to catch her eye.' is pred(try,
%% [const(he), fun(to, [fun(catch, [const(he), const(of(eye, she))])])]),
%% Cocolog past(try(he, to(catch(he, of(eye, she))))). An indefinite noun
%% phrase in it is the term a(Shape) and no fact: the thing tried for
%% need not be (`The company tried to project an altruistic image.' is
%% past(try(the(company), to(project(the(company),
%% a(altruistic(image)))))), and no image(...) fact). A CONSTANT'S
%% RELATIVE CLAUSE IN IT (since 1.172.0) is said beside the verb's atom,
%% as an object's is ('$lg_inf_rel' on: `They planned to derail the trains
%% that carried atomic waste.' past(carry(the(pl(train)), atomic(waste)))
%% and past(plan(they, to(derail(they, the(pl(train))))))).
lg_atoms_(_, T, verb(V, Inf), [pred(V, [T, fun(to, [F])])|Rels]) :-
    lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, T, V2, O2, Js2, F, Rels).
%% A CLAUSE AS A VERB'S OBJECT (since 1.144.0) is a term, that(Atom), the
%% clause's one atom in its own tense, a constant its subject: `He claimed
%% that the evidence was a plant.' past(claim(he, that(past(plant(the(evidence)))))).
%% An indefinite noun phrase in it is the term a(Shape) and no fact, as in
%% an infinitive (`He believes that she has a soul.' believe(he,
%% that(have(she, a(soul))))).
lg_atoms_(_, T, verb(V, C), [pred(V, [T, fun(that, [F])])|Rels]) :-
    nonvar(C), C = that(C2), !,
    lg_marks_out(on, lg_that_fun(C2, F), Rels).
%% A QUESTION AS A VERB'S OBJECT (since 1.158.0) is a term too: whether(Atom)
%% of a yes or no question (`I wonder whether he came.' wonder(i,
%% whether(past(come(he))))), and who(Atom) or what(Atom) of a question
%% word, the word its atom's subject (`He wondered who had made the
%% booking.' past(wonder(he, who(pluperfect(make(who, the(booking))))))),
%% or (since 1.159.0) its object (`I know what he saw.' know(i,
%% what(past(see(he, what))))). Of an infinitive (since 1.177.0) the term
%% round to(Atom), its atom said of someone as an infinitive object's is
%% (`He knew what to do.' past(know(he, what(to(do(someone, what)))))).
lg_atoms_(_, T, verb(V, C), [pred(V, [T, fun(K, [F])])]) :-
    nonvar(C), C = q(C2), !,
    (   lg_q_wh(C2, K0, C3) -> K = K0 ; K = whether, C3 = C2 ),
    (   C3 = clause(V3, T3, _, _, O3, Js3), T3 == infinitive
    ->  lg_inf_fun(const(someone), V3, O3, Js3, F0), F = fun(to, [F0])
    ;   lg_that_fun(C3, F)
    ).
%% AN OBJECT AND ITS INFINITIVE (since 1.96.0): the infinitive's atom said
%% of the object's term, `Pressure causes plantar warts to develop a
%% painful callus.' cause(pressure, to(develop(a(pl(plantar(wart))),
%% a(painful(callus))))), the object's facts beside it.
lg_atoms_(_, T, verb(V, C2), [pred(V, [T, fun(to, [F])])|Os]) :-
    lg_oinf_parts(C2, NP, V2, O2, Js2), !,
    lg_arg(object, NP, To, _, Os1),
    lg_inf_fun_out(on, To, V2, O2, Js2, F, Rels),
    append(Os1, Rels, Os).

lg_pc_kind(that(C), that, C).
lg_pc_kind(q(C), q, C).

lg_inf_obj('$obj'(S, const(a(S)), a(S), _)).
%% AN OBJECT AND ITS COMPLEMENT (since 1.100.0): the complement's atom, a
%% copula's of the object (lg_atoms_/4 of copula(present, pos, Object,
%% Predicate)), is the verb's third argument, the object's facts beside it:
%% `They considered colonialism immoral.' is past(consider(they,
%% colonialism, immoral(colonialism))), `His landscapes were deemed the
%% acme of beauty.' past(deem(someone, of(pl(landscape), he),
%% acme(of(pl(landscape), he), beauty))). A COMPLEMENT OF SEVERAL ATOMS
%% (since 1.103.0), a noun phrase the copula says more than one atom of,
%% is the noun phrase's term, an indefinite one a(Shape) and no fact, as an
%% infinitive's object is: `A manned earth satellite was considered a
%% necessary research step.' is past(consider(someone,
%% a(manned(nn(earth, satellite))), a(necessary(nn(research, step))))),
%% the satellite's facts beside it. Any other complement of several atoms
%% (rich and famous) has no form yet (complement(Pred)).
%% A VERB WITH TWO OBJECTS (since 1.117.0): a predicate of three, the
%% subject, the one the thing goes to and the thing, each object's facts
%% beside it: `John gives Mary the book.' is give(john, mary, the(book)),
%% `He gave the customer a demonstration.' past(give(he, the(customer),
%% a(demonstration))) and demonstration(a(demonstration)).
%% A PERSON AND A CLAUSE (since 1.196.0), io(Person, that(C)) or
%% io(Person, q(C)): a predicate of three too, the clause's term the third
%% as a clause object's or a question object's is (`He told me that she
%% was here.' past(tell(he, i, that(past(here(she)))))).
lg_atoms_(_, T, verb(V, IO2), [pred(V, [T, Ti, fun(K, [F])])|Os]) :-
    nonvar(IO2), IO2 = io(IO, X), nonvar(X), lg_pc_kind(X, K0, C2), !,
    lg_arg(object, IO, Ti, _, Os1),
    (   K0 == that
    ->  K = that, lg_marks_out(on, lg_that_fun(C2, F), Rels)
    ;   ( lg_q_wh(C2, K1, C3) -> K = K1 ; K = whether, C3 = C2 ),
        lg_that_fun(C3, F), Rels = []
    ),
    append(Os1, Rels, Os).
lg_atoms_(_, T, verb(V, IO2), [pred(V, [T, Ti, Td])|Os]) :-
    nonvar(IO2), IO2 = io(IO, DO), !,
    lg_arg(object, IO, Ti, _, Os1),
    lg_arg(object, DO, Td, _, Os2),
    append(Os1, Os2, Os).
lg_atoms_(_, T, verb(V, OC), [pred(V, [T, To, F])|Os]) :-
    nonvar(OC), OC = oc(NP, Pred), !,
    lg_arg(object, NP, To, _, Os),
    (   \+ lg_def_pred(Pred),
        catch(lg_atoms_(copula(present, pos, NP, Pred), To, Pred, [A]), lg_no(_), fail)
    ->  lg_fun_of_atom(A, F)
    ;   lg_oc_term(Pred, F)
    ->  true
    ;   lg_no(complement(Pred))
    ).
%% A complement's term: its one atom's, or (since 1.141.0) of several
%% adjectives' atoms and(F1, ..., Fn) (`His arguments seemed shallow and
%% tedious.' past(seem(of(pl(argument), he), and(shallow(...),
%% tedious(...))))).
lg_comp_fun([A], F) :- !, lg_fun_of_atom(A, F).
lg_comp_fun(As, fun(and, Fs)) :-
    As = [_, _|_], forall(member(A, As), A = pred(_, [_])),
    maplist(lg_fun_of_atom, As, Fs).

%% A definite noun phrase as a complement is its term, never same/2
%% (since 1.140.0: `He found the dog the best friend.' past(find(he,
%% the(dog), the(best(friend))))).
lg_def_pred(P) :- nonvar(P), P = np(_, _, def, _).
%% A LINKING VERB'S COMPLEMENT (since 1.122.0): a predicate of two, the
%% subject and the atom a copula would make of the subject: `The situation
%% became ugly.' is past(become(the(situation), ugly(the(situation)))).
lg_atoms_(_, T, verb(V, SC), [pred(V, [T, F])]) :-
    nonvar(SC), SC = sc(Pred), !,
    (   \+ lg_def_pred(Pred),
        catch(lg_atoms_(copula(present, pos, none, Pred), T, Pred, As), lg_no(_), fail),
        lg_comp_fun(As, F)
    ->  true
    ;   lg_oc_term(Pred, F)
    ->  true
    ;   lg_no(complement(Pred))
    ).
%% A REFLEXIVE OBJECT (since 1.173.0) is the clause's own subject term, a
%% rule's variable too, where lg_refl/2 found no constant to put in its
%% place: `Every man loves himself.' love(A, A) :- man(A); `They sat on the
%% hearth and warmed themselves before the fire.'
lg_atoms_(_, T, verb(V, O), [pred(V, [T, T])]) :- nonvar(O), O = refl(_), !.
lg_atoms_(_, T, verb(V, O), [pred(V, [T, To])|Os]) :-
    lg_arg(object, O, To, _, Os).

lg_jpred_atoms(C0, T, P, Atoms) :-
    nonvar(P), P = not(P1), !,
    lg_atoms_(C0, T, P1, As0),
    (   As0 = [A], \+ A = '$obj'(_, _, _, _) -> Atoms = [not(A)] ; lg_no(negation) ).
lg_jpred_atoms(C0, T, P, Atoms) :- lg_atoms_(C0, T, P, Atoms).

%% The adposition's atom of a noun phrase's tail is no atom of the noun
%% phrase, and the adverb is not round it (`She was clearly the gainer in
%% that exchange.' past(clearly(same(she, the(gainer)))), past(in(she,
%% that(exchange)))).
lg_adv_round(M, T, Pp, A0, A) :-
    (   lg_atom_of(A0, T), \+ A0 = pred(Pp, _) -> A = modified(adv(M), A0) ; A = A0 ).

lg_atom_of(pred(_, [X|_]), T) :- X == T.
lg_atom_of(modified(_, A), T) :- lg_atom_of(A, T).

lg_oc_term(Pred, F) :-
    nonvar(Pred), ( Pred = np(_, _, _, _) ; Pred = of(_, _) ; Pred = np_pp(_, _) ), !,
    catch(lg_arg(object, Pred, F, _, Ms), lg_no(_), fail),
    (   Ms == [] -> true
    ;   Ms = [M], lg_inf_obj(M)
    ).

lg_inf_how(How, F, How2) :-
    findall(I, lg_fun_ind(F, I), Is),
    ( Is == [] -> How2 = How ; How2 = inds(Is, How) ).

lg_fun_ind(const(C), C) :- nonvar(C), ( C = a(_) ; C = a(_, _) ).
lg_fun_ind(fun(_, As), I) :- member(A, As), lg_fun_ind(A, I).

%% An infinitive's term: its atom said of S, an indefinite noun phrase in it
%% a term and no fact.
%% The copula's infinitive (since 1.137.0), inf(be, Predicate): its
%% predicate's one atom said of S (`Migrants are likely to be poor.' says
%% likely(a(pl(migrant)), to(poor(a(pl(migrant)))))).
lg_that_gen(C, F, Conds) :-
    catch(lg_parts(C, S, Pred), _, fail),
    lg_entity(S, ent(T, Conds, Q), SMs),
    memberchk(Q, [generic, every]), Conds \== [], forall(member(M, SMs), M = '$ind'(_, _)),
    catch(lg_atoms(C, T, Pred, Atoms), _, fail),
    lg_split_objs(Atoms, [B], []),
    lg_fun_of_atom(B, F).

lg_that_fun(C, F) :-
    (   catch(lg_parts(C, S, Pred), _, fail) -> true ; lg_no(clause(shape)) ),
    lg_entity(S, ent(T, Conds, Q), SMs0),
    lg_that_subject(Q, T, Conds, SMs0, SMs),
    lg_that_pred(C, Pred, C1, Pred1),
    lg_atoms(C1, T, Pred1, Atoms0),
    append(Atoms0, SMs, Atoms),
    lg_split_objs(Atoms, Bs, Objs),
    ( Bs = [_|_] -> true ; lg_no(clause(atoms)) ),
    lg_that_objs(Objs),
    lg_that_atoms_fun(Bs, F).

%% A CLAUSE OF SEVERAL ATOMS (since 1.189.0) is the term and(F1, ..., Fn),
%% each atom's in its tense, as an infinitive's adjectives joined are:
%% `Men have decreed that their women must be pure and virginal.'
%% perfect(decree(a(pl(man)), that(and(must(pure(of(pl(woman), they))),
%% must(virginal(of(pl(woman), they))))))).
lg_that_atoms_fun([B], F) :- !, lg_fun_of_atom(B, F).
lg_that_atoms_fun(Bs, fun(and, Fs)) :- maplist(lg_fun_of_atom, Bs, Fs).

%% A clause's objects: each an indefinite noun phrase's term; or (since
%% 1.189.0), where its caller takes them (lg_marks_out/3 of on), the mark
%% of a noun phrase of `every', `each', `all' or `any', passed out so the
%% statement is a rule over its variable, as an infinitive's is (`He
%% insisted that we give him the last cut before every deal.'). Never
%% `no', whose denial would be the statement's, and never a relative
%% clause, whose atom would be said as a fact.
lg_that_objs(Objs) :-
    (   maplist(lg_inf_obj, Objs) -> true
    ;   nb_current('$lg_inf_rel', on),
        partition(lg_inf_obj, Objs, _, Rest), Rest \== [],
        forall(member(R, Rest), ( R = '$q'(Q, _, _), memberchk(Q, [every, any]) ))
    ->  b_getval('$lg_inf_rels', R0), append(R0, Rest, R1), b_setval('$lg_inf_rels', R1)
    ;   lg_no(clause(object))
    ).

%% A clause that is a term has a constant as its subject, or (since
%% 1.185.0) an indefinite noun phrase's individual, its term and no fact, as
%% an infinitive's indefinite object is (lg_inf_obj/1): what a clause of
%% `that' says is said of the clause, never that its individual is there
%% (`The ancient Greeks believed that nymphs inhabited forests.'
%% past(believe(the(pl(ancient(greek))), that(past(inhabit(a(pl(nymph)),
%% a(pl(forest)))))))). A quantifier's noun phrase (`that every politician
%% has a price') has none yet.
lg_that_subject(Q, T, Conds, SMs0, SMs) :-
    (   Q == const, Conds == [] -> SMs = SMs0
    ;   memberchk(Q, [generic, some]), SMs0 = ['$ind'(V, Shape)|SMs], V == T
    ->  T = const(a(Shape))
    ;   lg_no(clause(determiner))
    ).

%% A COPULA'S NOUN PHRASE WITH ADJECTIVES in a clause that is a term (since
%% 1.174.0) is one atom named by the adjectives and the noun, as a denied
%% one is (lg_joined_name/3): `The police decided that the crime was an
%% inside job.' past(decide(the(police), that(past(inside_job(the(crime))))));
%% its atoms apart would be several, which no term holds.
lg_that_pred(C, Pred, C1, np(M, Num, D, [])) :-
    nonvar(Pred), Pred = np(N, Num, D, As), memberchk(D, [indef, mass]), As = [_|_],
    nonvar(C), C =.. [copula|_], lg_joined_name(N, As, M), !,
    C =.. [copula|Args0], append(Args1, [_], Args0), append(Args1, [np(M, Num, D, [])], Args), C1 =.. [copula|Args].
lg_that_pred(C, Pred, C, Pred).

%% Of adjectives joined (since 1.148.0) its term is and(F1, ..., Fn), as a
%% linking verb's complement's is: `Brought up to be aggressive and
%% defiant.' past(to(bring_up(someone), and(aggressive(someone),
%% defiant(someone)))).
%% AN INFINITIVE OR A GERUND DENIED (since 1.168.0), its adjuncts' first
%% item neg, is is_not round its atom's term: `He tried not to laugh.'
%% past(try(he, to(is_not(laugh(he))))), `A convenient excuse for not
%% going.' ... for(..., ing(is_not(go(someone)))); and back.
lg_inf_fun(S, V2, O2, Js2, fun(is_not, [F])) :-
    nonvar(Js2), Js2 = [N|Js3], N == neg, !,
    lg_inf_fun(S, V2, O2, Js3, F).
%% An indefinite singular noun phrase with adjectives (since 1.170.0) is
%% and(Noun, Adjective, ...) too: `It turned out to be a trojan horse.'
%% past(to(turn_out(it), and(horse(it), trojan(it)))).
lg_inf_fun(S, be, P, _, F) :-
    nonvar(P), ( P = adj([_, _|_]) ; P = np(_, sg, indef, [_|_]) ),
    lg_atoms(copula(present, pos, none, P), S, P, As),
    As = [_, _|_], forall(member(A, As), A = pred(_, [_])), !,
    lg_comp_fun(As, F).
lg_inf_fun(S, be, P, _, F) :- !,
    lg_atoms(copula(present, pos, none, P), S, P, [A2|Objs]),
    lg_inf_objs(Objs),
    lg_fun_of_atom(A2, F).
lg_inf_fun(S, V2, O2, Js2, F) :-
    lg_atoms(clause(V2, present, pos, none, O2, Js2), S, verb(V2, O2), [A2|Objs]),
    lg_inf_objs(Objs),
    lg_fun_of_atom(A2, F).

%% An infinitive's or a gerund's objects: each an indefinite noun phrase's
%% term (lg_inf_obj/1), or, where its caller takes them
%% (lg_inf_fun_out/7), a mark it passes out (lg_inf_out/2).
lg_inf_objs(Objs) :-
    (   maplist(lg_inf_obj, Objs) -> true
    ;   nb_current('$lg_inf_rel', K), K \== off,
        partition(lg_inf_obj, Objs, _, Rest), Rest \== [], forall(member(R, Rest), lg_inf_out(K, R))
    ->  b_getval('$lg_inf_rels', R0), append(R0, Rest, R1), b_setval('$lg_inf_rels', R1)
    ;   lg_no(object(infinitive))
    ).

%% What an infinitive's clause passes out to the verb's statement: a
%% constant's relative clause (since 1.172.0) and (since 1.173.0) the mark
%% of a noun phrase of `every', `each', `all' or `any', so the statement is
%% a rule over its variable (`The President likes to jog every morning.'
%% like(the_president, to(jog(the_president, A))) :- morning(A)). A caller
%% that makes a constant of the infinitive or the gerund there and then
%% (rel: a gerund, a noun and its infinitive) takes the relative clause
%% alone: the rule's variable would be inside the constant.
lg_inf_out(_, '$rel'(_)).
lg_inf_out(on, '$q'(Q, _, _)) :- memberchk(Q, [every, any]).

%% AN INFINITIVE OR A GERUND THAT IS NO VERB'S OBJECT (since 1.189.0)
%% passes its marks out as one that is does: a purpose's, an adjective's,
%% a copula's, an object's, a noun's and a gerund's (`Ears open to catch
%% every sound.' to(open(a(pl(ear))), catch(a(pl(ear)), A)) :- sound(A);
%% `He had trouble expressing the affection he felt.' past(feel(he,
%% the(affection))) and the statement of `had trouble'). K is on (both
%% kinds) or rel (the relative clause alone); the caller's own marks are
%% put back after.
lg_inf_fun_out(K, S, V2, O2, Js2, F, Rels) :-
    lg_marks_out(K, lg_inf_fun(S, V2, O2, Js2, F), Rels).

%% Goal run with the marks it passes out collected, K the kinds it may pass
%% (on, rel, or off: none); the caller's own put back after.
lg_marks_out(K, Goal, Rels) :-
    ( nb_current('$lg_inf_rel', K0) -> true ; K0 = off ),
    ( nb_current('$lg_inf_rels', Rs0) -> true ; Rs0 = [] ),
    b_setval('$lg_inf_rel', K), b_setval('$lg_inf_rels', []),
    call(Goal),
    b_getval('$lg_inf_rels', Rels),
    b_setval('$lg_inf_rel', K0), b_setval('$lg_inf_rels', Rs0).

lg_oinf_parts(C, NP, V, O, Js) :-
    nonvar(C),
    (   C = clause(V, T, pos, NP, O) -> Js = [] ; C = clause(V, T, pos, NP, O, Js) ),
    T == infinitive.

lg_inf_parts(Inf, V, O, Js) :-
    nonvar(Inf),
    (   Inf = inf(V, O) -> Js = [] ; Inf = inf(V, O, Js) ).

%% An atom as the term Cocolog writes inside another's argument: a
%% predicate the term of its name and arguments, an adjunct's the term
%% round the atom's, as lg_out_atom/4 writes them; and back.
lg_fun_of_atom(pred(N, As), fun(N1, As)) :- !,
    length(As, Ar), lg_code_pred_name(N, Ar, N1).
lg_fun_of_atom(modified(pp(P, T), A), fun(N1, [F, T])) :- !,
    lg_fun_of_atom(A, F), lg_code_pred_name(P, 2, N1).
lg_fun_of_atom(modified(adv(M), A), fun(N1, [F])) :- !,
    lg_fun_of_atom(A, F), lg_code_pred_name(M, 1, N1).
lg_fun_of_atom(at(T, A), fun(W, [F])) :- !,
    lg_code_loaded(cocolog),
    lg_fun_of_atom(A, F), lg_code_tense(cocolog, T, W).
%% A denied atom (since 1.164.0) is is_not round its term: `He said that
%% she did not come.' say(he, that(is_not(past(come(she))))).
lg_fun_of_atom(not(A), fun(is_not, [F])) :- !, lg_fun_of_atom(A, F).
lg_fun_of_atom(A, _) :- lg_no(infinitive(A)).

lg_that_shaped(X) :- compound(X), X = is_not(Y), compound(Y), !, lg_that_shaped(Y).
lg_that_shaped(X) :-
    X =.. [W|As],
    (   As = [Y], compound(Y), lg_code_loaded(cocolog), lg_code_tense(cocolog, _, W) -> true
    ;   As = [_, _|_] -> true
    ;   As = [A1], ( atom(A1), memberchk(A1, [i, we, you, he, she, it, they, someone, something]) -> true ; lg_det_term(A1) )
    ), !.

lg_in_that_term(X, fun(is_not, [F])) :- X = is_not(Y), compound(Y), !, lg_in_that_term(Y, F).
lg_in_that_term(X, fun(W, [F])) :-
    X =.. [W, Y], compound(Y), lg_code_tense(cocolog, _, W), !,
    lg_in_atom_term(Y, F).
lg_in_that_term(X, F) :- lg_in_atom_term(X, F).

lg_that_atom(fun(is_not, [F]), not(A)) :- nonvar(F), F = fun(_, _), !, lg_that_atom(F, A).
lg_that_atom(fun(W, [F]), at(T, A)) :-
    nonvar(F), F = fun(_, _), lg_code_loaded(cocolog), lg_code_tense(cocolog, T, W), !,
    lg_that_atom(F, A).
lg_that_atom(F, A) :- lg_atom_of_fun(F, A).

lg_atom_of_fun(fun(N1, [F, T]), modified(pp(P, T), A)) :-
    nonvar(F), F = fun(_, _),
    lg_code_meaning(N1, 2, P), lg_adjunct_name(P), !,
    lg_atom_of_fun(F, A).
lg_atom_of_fun(fun(N1, [F]), modified(adv(M), A)) :-
    nonvar(F), F = fun(_, _),
    lg_code_meaning(N1, 1, M), lg_adverb_meaning(M), !,
    lg_atom_of_fun(F, A).
lg_atom_of_fun(fun(N1, As), pred(N, As)) :-
    length(As, Ar), lg_code_meaning(N1, Ar, N).

%% AN ADJECTIVE WITH AN ADPOSITION PHRASE (since 1.88.0), ap(A, pp(Prep,
%% NP)) in a copula's predicate, is the adjective's atom inside the
%% phrase, as a clause's adjunct is round the verb's: `The movie is
%% unsuitable for children.' is modified(pp(for, a(pl(child))),
%% pred(unsuitable, [const(the(movie))])), Cocolog
%% for(unsuitable(the(movie)), a(pl(child))). The phrase's noun phrase is a
%% constant or an indefinite one's individual, its facts after.
lg_ap_split([], [], []).
lg_ap_split([A|As], Ps, Aps) :-
    (   nonvar(A), A = ap(_, _) -> Aps = [A|Aps1], lg_ap_split(As, Ps, Aps1)
    ;   Ps = [A|Ps1], lg_ap_split(As, Ps1, Aps)
    ).

lg_ap_atoms([], _, [], []).
%% AN INFINITIVE AFTER IT (since 1.154.0): of the subject `it', an
%% adjective no row gives an infinitive is said of the infinitive's term,
%% its atom said by someone: `It is dangerous to tailgate another vehicle.'
%% dangerous(to(tailgate(someone, a(another(vehicle))))).
lg_ap_atoms([ap(A, Inf)|Xs], T, [pred(A, [fun(to, [F])])|As], Os) :-
    T == const(it), atom(A), \+ catch(ty_adjective_of(english, infinitive, A), _, fail),
    lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, const(someone), V2, O2, Js2, F, Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% A GRADED ADJECTIVE AND AN INFINITIVE AFTER IT (since 1.195.0): the
%% grade round it, `Problems are very difficult to solve.' (the
%% infinitive's object the subject, lg_active/2)
%% very(difficult(to(solve(someone, a(pl(problem)))))).
%% Not of `too', whose infinitive says what the grade keeps from
%% happening, as through 1.194.0 (`It was too dark to determine his
%% identity.' past(too(dark(it, to(determine(it, ...)))))).
lg_ap_atoms([ap(adv(M, A), Inf)|Xs], T, [modified(adv(M), pred(A, [fun(to, [F])]))|As], Os) :-
    T == const(it), atom(M), M \== too, atom(A), \+ catch(ty_adjective_of(english, infinitive, A), _, fail),
    lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, const(someone), V2, O2, Js2, F, Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% A CLAUSE AFTER IT (since 1.160.0): of the subject `it', the adjective
%% is said of the clause's term, that(Atom), or a question's, whether(Atom),
%% who(Atom) or what(Atom), as a verb's object is: `It is clear that he
%% came.' clear(that(past(come(he)))), `It is not known who created this
%% piece.' is_not(known(who(past(create(who, this(piece)))))).
lg_ap_atoms([ap(A, X)|Xs], T, [pred(A, [fun(K, [F])])|As], Os) :-
    T == const(it), atom(A), nonvar(X),
    (   X = that(C) -> K = that, C3 = C
    ;   X = q(C2) -> ( lg_q_wh(C2, K0, C3) -> K = K0 ; K = whether, C3 = C2 )
    ), !,
    lg_marks_out(on, lg_that_fun(C3, F), Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% A GRADED ADJECTIVE OF A QUESTION AFTER IT (since 1.202.0): the grade
%% round the adjective said of the question's term (`It was more than
%% dubitable whether the friend was influential.'
%% past(more_than(dubitable(whether(past(influential(the(friend)))))))).
lg_ap_atoms([ap(adv(M, A), X)|Xs], T, [modified(adv(M), pred(A, [fun(K, [F])]))|As], Os) :-
    T == const(it), atom(M), atom(A), nonvar(X), X = q(C2), lg_grade_adverb(M), !,
    ( lg_q_wh(C2, K0, C3) -> K = K0 ; K = whether, C3 = C2 ),
    lg_marks_out(on, lg_that_fun(C3, F), Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% AN ADJECTIVE OF A CLAUSE (since 1.163.0), of any other subject: a
%% predicate of two, the adjective's, of the subject and the clause's term
%% (`Glad that they succeeded.' glad(someone, that(past(succeed(they))))).
lg_ap_atoms([ap(A, X)|Xs], T, [pred(A, [T, fun(that, [F])])|As], Os) :-
    T \== const(it), atom(A), nonvar(X), X = that(C), !,
    lg_marks_out(on, lg_that_fun(C, F), Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% A GRADED ADJECTIVE OF A CLAUSE (since 1.163.0): the grade round it (`So
%% dirty that it smells.' so(dirty(something, that(smell(it))))).
lg_ap_atoms([ap(adv(M, A), X)|Xs], T, [modified(adv(M), pred(A, [T, fun(that, [F])]))|As], Os) :-
    atom(M), atom(A), nonvar(X), X = that(C), !,
    lg_marks_out(on, lg_that_fun(C, F), Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% AN ADJECTIVE AND ITS INFINITIVE (since 1.96.0): a predicate of two, the
%% adjective's, of the subject and the infinitive's term, its atom said of
%% the subject: `She is liable to forget.' liable(she, to(forget(she))).
lg_ap_atoms([ap(A, Inf)|Xs], T, [pred(A, [T, fun(to, [F])])|As], Os) :-
    atom(A), lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, T, V2, O2, Js2, F, Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% An adjective an adverb grades with its infinitive (since 1.138.0): the
%% adverb round the adjective's predicate of two, `Too heartsick to fight
%% back.' too(heartsick(someone, to(back(fight(someone))))).
lg_ap_atoms([ap(adv(M, A), Inf)|Xs], T, [modified(adv(M), pred(A, [T, fun(to, [F])]))|As], Os) :-
    atom(M), atom(A), lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(on, T, V2, O2, Js2, F, Rels),
    lg_ap_atoms(Xs, T, As, Os1),
    append(Rels, Os1, Os).
%% A COMPARATIVE WITH WHAT IT IS COMPARED WITH (since 1.120.0): a predicate
%% of two, the comparative's, of the subject and the term `than' names:
%% `John is taller than Mary.' taller(john, mary), `His second marriage was
%% happier than the first.' past(happier(of(second(marriage), he),
%% the(first))); an irregular comparative's word read as an adjective too
%% (`better than his digestion': better(..., of(digestion, he))).
%% A GRADED COMPARATIVE (since 1.151.0) is the grade round the
%% comparative's predicate of two: `The male fur seal is much larger than
%% the female.' much(larger(the(male(nn(fur, seal))), the(female))).
%% A COMPARATIVE DENIED (since 1.169.0, the template's ty_adjective_list(L,
%% comparative_denial, Words)) is the comparative's predicate of two
%% denied: `He was no heavier than a child.' past(is_not(heavier(he,
%% a(child)))).
lg_ap_atoms([ap(adv(G, A0), PP)|Xs], T, [not(pred(N, [T, To]))|As], Os) :-
    atom(G), nonvar(PP), PP = pp(than, NP), lg_cmp_denial(G), nonvar(A0),
    (   A0 = adv(M, A) -> lg_cmp_name(M, A, N)
    ;   atom(A0), catch(once(ty_irregular_comparative(english, _, A0)), _, fail) -> N = A0
    ), !,
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).
lg_ap_atoms([ap(adv(G, adv(M, A)), PP)|Xs], T, [modified(adv(G), pred(N, [T, To]))|As], Os) :-
    atom(G), nonvar(PP), PP = pp(than, NP), lg_grade_adverb(G), lg_cmp_name(M, A, N), !,
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).
lg_ap_atoms([ap(A0, PP)|Xs], T, [pred(N, [T, To])|As], Os) :-
    nonvar(PP), PP = pp(than, NP),
    (   nonvar(A0), A0 = adv(M, A) -> lg_cmp_name(M, A, N)
    ;   atom(A0), catch(once(ty_irregular_comparative(english, _, A0)), _, fail) -> N = A0
    ), !,
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).
%% AN EQUATIVE (since 1.145.0, ty_equative/3) is a predicate of two of its
%% own, named by its adverb's word and the adjective's (lg_eqv_name/3):
%% `He is as tall as his father.' as_tall(he, of(father, he)), and back.
%% A GRADED EQUATIVE (since 1.197.0, the template's ty_adjective_list(L,
%% equative_grade, Adverbs)) is the grade round the equative's predicate,
%% as a graded comparative's: `He is every bit as mean as his brother.'
%% every_bit(as_mean(he, of(brother, he))).
lg_ap_atoms([ap(adv(G, adv(M, A)), PP)|Xs], T, [modified(adv(G), pred(N, [T, To]))|As], Os) :-
    atom(G), nonvar(PP), PP = pp(M, NP), lg_eqv_grade(G), lg_eqv_name(M, A, N), !,
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).
lg_ap_atoms([ap(adv(M, A), PP)|Xs], T, [pred(N, [T, To])|As], Os) :-
    nonvar(PP), PP = pp(M, NP), lg_eqv_name(M, A, N), !,
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).
lg_ap_atoms([ap(A, PP)|Xs], T, [modified(pp(P, To), At)|As], Os) :-
    ( lg_ap_adj(A, T, At), nonvar(PP), PP = pp(P, NP), atom(P) -> true ; lg_no(predicate(adj(ap(A, PP)))) ),
    lg_arg(adjunct, NP, To, _, Os1),
    lg_ap_atoms(Xs, T, As, Os2),
    append(Os1, Os2, Os).

lg_ap_adj(A, T, pred(A, [T])) :- atom(A), !.
lg_ap_adj(adv(M, A), T, modified(adv(M), P)) :- atom(M), nonvar(A), lg_ap_adj(A, T, P).

%% A noun phrase's adjectives with an adposition phrase (since 1.91.0):
%% each ap(A, pp(Prep, NP)) the item ap(A, Prep, V, X), V its noun phrase
%% as an argument and X its term (lg_arg/5), and the marks of its
%% indefinite noun phrases.
lg_has_ap(As) :- is_list(As), member(X, As), nonvar(X), X = ap(_, _), !.

lg_np_aps([], [], []).
lg_np_aps([X|Xs], [Y|Ys], Ms) :-
    (   nonvar(X), X = ap(A, PP)
    ->  ( atom(A), nonvar(PP), PP = pp(P, NP), atom(P) -> true ; lg_no(adjective(X)) ),
        lg_arg(adposition, NP, V, Raw, Ms1), Y = ap(A, P, V, Raw)
    ;   Y = X, Ms1 = []
    ),
    lg_np_aps(Xs, Ys, Ms2),
    append(Ms1, Ms2, Ms).

%% The adjectives of a phrase, a joined pair's items each, and its nouns
%% before its noun as they are (n(M), since 1.87.0).
%% An adjective with an adposition phrase (ap/4, since 1.91.0) is kept as
%% it is, never copied: its argument may be an individual's variable.
lg_adjectives([], []).
lg_adjectives([A|As], Ms) :-
    (   nonvar(A), A = ap(_, _, _, _) -> Ms = [A|Ms1]
    ;   findall(M, lg_adjective(A, M), Ms0), append(Ms0, Ms1, Ms)
    ),
    lg_adjectives(As, Ms1).

lg_adjective(A, M) :-
    (   atom(A) -> M = A
    ;   nonvar(A), ( A = and(Bs) ; A = but(Bs) ) -> member(M, Bs)
    ;   nonvar(A), A = rather([B1, B2]) -> ( lg_adjective(B1, M) ; lg_adjective(B2, M2), M = not(M2) )
    ;   nonvar(A), A = nor(Bs) -> member(B, Bs), lg_adjective(B, M2), M = not(M2)
    ;   nonvar(A), A = either(Bs), lg_or_name(Bs, N) -> M = N
    ;   nonvar(A), A = or(Bs), lg_or_name(Bs, N) -> M = N
    ;   nonvar(A), A = n(X), atom(X) -> M = A
    ;   nonvar(A), A = adv(Ad, B), atom(Ad), lg_graded_adj(B) -> M = A
    ;   lg_no(predicate(adj(A)))
    ).

%% An adjective, or one graded (since 1.150.0, adv(M, A) inside adv/2).
lg_graded_adj(B) :- atom(B), !.
lg_graded_adj(B) :- nonvar(B), B = adv(Ad, B1), atom(Ad), lg_graded_adj(B1).

%% ---- noun phrases ---------------------------------------------------------------

%% A noun phrase's entity, ent(Term, Conds, Q), and the marks of the
%% indefinite noun phrases in it: '$ind'(Var, Shape) for itself where it
%% is indefinite (its individual, lg_individual/3), and its possessor's
%% '$obj' marks (lg_arg/5).
lg_entity(X, _, _) :- var(X), !, lg_no(shape(X)).
%% AN ADJECTIVE WITH AN ADPOSITION PHRASE IN A NOUN PHRASE (since 1.91.0):
%% ap(A, pp(Prep, NP)), its phrase's noun phrase an argument (lg_np_aps/3),
%% is in the term A(T, Prep, X) round the noun's (`a calyx adnate to the
%% ovary' a(adnate(calyx, to, the(ovary)))) and said of the term as a
%% copula's phrase is, the adjective's atom inside the phrase
%% (to(adnate(K), the(ovary))). Its individual's facts come after the
%% noun phrase's.
lg_entity(np(N, Num, D, As0), E, Ms) :- lg_has_ap(As0), !,
    lg_np_aps(As0, As, XMs),
    lg_entity(np(N, Num, D, As), E, Ms0),
    append(Ms0, XMs, Ms).
lg_entity(name(N), ent(const(C), [], const), []) :- !, lg_name_atom(N, C).
%% A NAME WITH ADJECTIVES BEFORE IT (since 1.148.0) is the name's constant
%% inside its adjectives, as the(big(dog)) is the noun's: `southern Wales'
%% southern(wales).
lg_entity(adjs(As, name(N)), ent(const(C), [], const), []) :- !,
    is_list(As), lg_name_atom(N, C0), reverse(As, Rs), foldl(lg_adj_wrap, Rs, C0, C).
lg_entity(np(N, Num, def, As), ent(const(the(T)), [], const), []) :- memberchk(Num, [sg, pl]), !,
    lg_np_term(N, Num, As, T).
%% A NOUN PHRASE WITH A DEMONSTRATIVE (since 1.121.0) is a constant as a
%% definite one is, its determiner round its term: `This job doesn't match
%% my dreams.' this(job), `These apples are good eaters.' this(pl(apple)),
%% `That question' that(question).
lg_entity(np(N, Num, D, As), ent(const(DT), [], const), []) :-
    memberchk(D, [this, that]), memberchk(Num, [sg, pl]), !,
    lg_np_term(N, Num, As, T), DT =.. [D, T].
lg_entity(np(N, _, mass, As), ent(const(T), [], const), []) :- !,
    lg_np_term(N, sg, As, T).
lg_entity(np(N, _, D, As), ent(V, Conds, every), []) :- memberchk(D, [every, each, all]), !,
    lg_noun_conds(N, As, V, Conds).
lg_entity(np(N, Num, D, As), ent(V, Conds, generic), ['$ind'(V, T)]) :- D == indef, !,
    lg_noun_conds(N, As, V, Conds),
    lg_np_term(N, Num, As, T).
lg_entity(np(N, Num, some, As), ent(V, Conds, some), ['$ind'(V, T)]) :- !,
    lg_noun_conds(N, As, V, Conds),
    lg_np_term(N, Num, As, T).
%% A QUANTIFIER PRONOUN OF A PERSON (since 1.174.0) has its kind as a
%% condition: `Everyone laughed.' is past(laugh(A)) :- person(A), where it
%% said past(laugh(_)), said back `Everything laughed.'; `Nobody came.'
%% is_not(past(come(A))) :- person(A). One of a thing has none.
lg_entity(qp(every, K), ent(V, Conds, every), []) :- !, lg_kind_conds(K, V, Conds).
%% `Those' as a relative clause's head (since 1.146.0) is every one the
%% clause describes: `He forgave those who had harmed him.' is a rule, as
%% `everyone who' is.
lg_entity(qp(those, person), ent(_, [], every), []) :- !.
%% THIS AND THAT ALONE (since 1.139.0) are constants, as a noun phrase of
%% theirs is: `That's cool.' says cool(that), `This may land you in jail.'
%% may(in(land(this, you), jail)). Since 1.179.0 `these' and `those' alone too:
%% `These are good.' good(these).
lg_entity(qp(D, thing), ent(const(D), [], const), []) :- memberchk(D, [this, that, these, those]), !.
%% `much' alone (since 1.160.0) is the constant much, as `that' is: `Much
%% is clear.' clear(much).
lg_entity(qp(much, thing), ent(const(much), [], const), []) :- !.
%% NO (since 1.139.0) is `every' and the clause denied: `No significant
%% difference was found.' says is_not(past(found(A))) :- difference(A),
%% significant(A), as `Every significant difference was not found.' does;
%% `No one can live forever.' is_not(can(forever(live(A)))), a fact of a
%% variable. ANY (since 1.139.0) is `every': `Any dog barks.' bark(A) :-
%% dog(A).
lg_entity(np(N, _, D, As), ent(V, Conds, D), []) :- memberchk(D, [no, any]), !,
    lg_noun_conds(N, As, V, Conds).
lg_entity(qp(D, K), ent(V, Conds, D), []) :- memberchk(D, [no, any]), !, lg_kind_conds(K, V, Conds).
lg_entity(qp(some, _), ent(_, [], some), []) :- !.
lg_entity(wh(_), ent(_, [], wh), []) :- !.
lg_entity('$const'(C), ent(const(C), [], const), []) :- !.
lg_entity(of(P, NP), E, Ms) :- !, lg_possessed(P, NP, E, Ms).
%% ALL BEFORE A DEFINITE NOUN PHRASE (since 1.118.0) is the whole group the
%% noun phrase names, the constant all(T) round its term: `Chemicals could
%% kill all the wildlife.' says all(the(wildlife)), `He paid all his bills.'
%% past(pay(he, all(of(pl(bill), he)))).
%% SUCH BEFORE A MASS NOUN (since 1.174.0) is the constant such(T) round
%% its term, as only(T) is: `He was taken aback by such inhospitality.'
%% says past(by(take_aback(he), such(inhospitality))), `Such land is
%% practical ...' practical(such(land)); before an indefinite noun phrase
%% it is its first modifier (lg_active/2).
lg_entity(such(NP), ent(const(such(C)), [], const), Ms) :-
    nonvar(NP), NP = np(_, sg, mass, _), !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(such)) ).
lg_entity(such(_), _, _) :- !, lg_no(determiner(such)).
lg_entity(refl(_), _, _) :- !, lg_no(pronoun(reflexive)).
%% A RECIPROCAL (since 1.158.0) is the constant of its words, each_other or
%% (since 1.159.0) one_another: `They fought each other.' is past(fight(they,
%% each_other)).
lg_entity(recip(M), ent(const(M), [], const), []) :- !.
%% AN EMPHATIC REFLEXIVE (since 1.127.0) is its noun phrase's entity: `The
%% law itself was unclear.' says unclear(the(law)).
lg_entity(emph(NP, _), E, Ms) :- !, lg_entity(NP, E, Ms).
%% AN ADJECTIVE AS A GROUP (since 1.127.0): the constant the(group(A)),
%% the people or things A describes (`The living knew themselves.').
lg_entity(group(A), ent(const(the(group(T))), [], const), []) :- !, lg_group_term(A, T).

%% A group's adjective, or its adjectives joined (since 1.129.0: `the poor
%% and disabled' is the(group(and(poor, disabled))), a term of no list).
lg_group_term(A, A) :- atom(A), !.
lg_group_term(and(As), T) :- is_list(As), As = [_, _|_], forall(member(A, As), atom(A)), T =.. [and|As].
%% All those who (since 1.146.0) is those who: `He forgave all those who
%% had harmed him.'
lg_entity(all(NP), E, Ms) :- nonvar(NP), NP = rel(H, _), nonvar(H), H = qp(those, _), !, lg_entity(NP, E, Ms).
lg_entity(all(NP), ent(const(all(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(all)) ).
%% ONLY BEFORE A NOUN PHRASE (since 1.131.0) is the constant only(T) round
%% its term, the noun phrase's facts its own: `He gave only a crumb.' says
%% crumb(a(crumb)) and past(give(he, only(a(crumb)))).
lg_entity(only(NP), ent(const(only(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(only)) ).
%% So are `even' and `more than' before a noun phrase (since 1.148.0):
%% even(T), more_than(T).
lg_entity(even(NP), ent(const(even(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(even)) ).
%% And `half' (since 1.179.0): half(T), `half an hour' half(a(hour)).
lg_entity(half(NP), ent(const(half(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(half)) ).
lg_entity(more_than(NP), ent(const(more_than(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(more_than)) ).
%% And `less than' (since 1.193.0): less_than(T).
lg_entity(less_than(NP), ent(const(less_than(C)), [], const), Ms) :- !,
    lg_entity(NP, ent(T, Conds, Q), Ms),
    ( Q == const, T = const(C), Conds == [] -> true ; lg_no(determiner(less_than)) ).
%% A PART OF A NOUN PHRASE (since 1.145.0) is the constant Q_of(T) round
%% its term (lg_part_fun/2), the noun phrase's facts its own, as only(T)
%% is: `One of the boys came.' says past(come(one_of(the(pl(boy))))); a
%% part of all is all(T), as `all the boys'; of `any' no form yet.
%% A PART OF `NONE' (since 1.169.0) is `no' over the group's members: the
%% clause denied of each one_of the group, `None of the boys left.'
%% is_not(past(leave(A))) :- one_of(A, the(pl(boy))), and back.
lg_entity(part(none, NP), ent(V, [pred(one_of, [V, T])], no), Ms) :- !,
    lg_entity(NP, ent(T, Conds, K), Ms),
    ( K == const, nonvar(T), T = const(_), Conds == [] -> true ; lg_no(determiner(part)) ).
lg_entity(part(Q, NP), ent(const(C1), [], const), Ms) :- !,
    ( atom(Q), \+ memberchk(Q, [none, any]) -> true ; lg_no(determiner(part)) ),
    lg_entity(NP, ent(T, Conds, K), Ms),
    ( K == const, T = const(C), Conds == [] -> true ; lg_no(determiner(part)) ),
    ( Q == all -> C1 = all(C) ; lg_part_fun(Q, F), C1 =.. [F, C] ).
%% A NOUN PHRASE WITH A RELATIVE CLAUSE (since 1.136.0) is its head's
%% entity, and the relative clause's atoms are said of the head's term,
%% the gap that term (lg_rel_atoms/3): of a constant or an individual its
%% facts (`The horse that won the race is a good stayer.' says
%% past(win(the(horse), the(race))); `Parasitic vines that strangle the
%% trees.' strangle(a(pl(parasitic(vine))), the(pl(tree)))), of a rule's
%% variable its conditions (`Every man who is wise is happy.' happy(X) :-
%% man(X), wise(X)), of a question's variable the question's.
lg_entity(rel(NP, Cl), ent(T, Conds, Q), Ms) :- !,
    lg_entity(NP, ent(T, Conds0, Q), Ms0),
    lg_rel_atoms(Cl, T, RAs),
    lg_split_objs(RAs, RPlain, RObjs),
    (   Q == const
    ->  Conds = Conds0, maplist(lg_rel_mark, RPlain, RMarks),
        partition(lg_is_objmark, RObjs, RInds, ROther),
        append([Ms0, RInds, RMarks, ROther], Ms)
    ;   append(Conds0, RPlain, Conds), append(Ms0, RObjs, Ms)
    ).

%% The marks of the clause's individuals go before its atoms (since
%% 1.190.0), so each individual is named before the atom that says it.
lg_is_objmark(M) :- nonvar(M), M = '$obj'(_, _, _, _).

%% A constant's relative clause's atom travels as '$rel'(Atom), beside the
%% marks of the individuals (lg_split_objs/3), so no tense and no adjunct
%% of the clause round it is said of it (`Our neighbor was very kind about
%% the window our son broke.' says past(break(of(son, we), the(window))),
%% once); a statement's fact, a question's condition.
lg_rel_mark(A, '$rel'(A)).
lg_entity(or(Xs), ent(const(T), [], const), Ms) :- is_list(Xs), Xs = [_, _|_], !,
    lg_or_items(Xs, Cs, Ms),
    ( Cs \== none -> T =.. [or|Cs] ; lg_no(shape(or(Xs))) ).
%% `Rather than' between two noun phrases (since 1.153.0), the constant
%% rather(T1, T2) of constants alone, as or's: `He bought tea rather than
%% coffee.' past(buy(he, rather(tea, coffee))).
lg_entity(rather(Xs), ent(const(T), [], const), Ms) :- is_list(Xs), Xs = [_, _], !,
    lg_or_items(Xs, Cs, Ms),
    ( Cs \== none -> T =.. [rather|Cs] ; lg_no(shape(rather(Xs))) ).
lg_entity(np_pp(H, pp(P, X)), E, Ms) :- !, lg_np_pp(H, P, X, E, Ms).
%% An adverb before the phrase (since 1.161.0) is round its term:
%% a(now(in(pl(event), process))), `Events now in process.'
lg_entity(np_pp(H, adv(M, pp(P, X))), E, Ms) :- !,
    ( atom(M) -> true ; lg_no(adverb(M)) ),
    lg_np_pp(H, P, X, E0, Ms0),
    (   E0 = ent(const(the(T)), [], const) -> MT =.. [M, T], E = ent(const(the(MT)), [], const), Ms = Ms0
    ;   E0 = ent(const(T), [], const) -> MT =.. [M, T], E = ent(const(MT), [], const), Ms = Ms0
    ;   E0 = ent(V, _, generic), Ms0 = ['$ind'(V0, S)|R], V0 == V -> MS =.. [M, S], E = E0, Ms = ['$ind'(V, MS)|R]
    ;   lg_no(shape(np_pp(H, adv(M, pp(P, X)))))
    ).
%% A NOUN AND ITS INFINITIVE (since 1.96.0) is a term as a noun and its
%% adposition phrase is, to(T, Atom), the atom said of someone: `A knowing
%% attempt to defraud.' is the individual a(to(knowing(attempt),
%% defraud(someone))).
%% A GERUND (since 1.137.0), ger(V, O, Js), is the constant ing(Atom), its
%% atom said of someone as an infinitive's is: `Grading papers is a
%% thankless task.' says task(ing(grade(someone, a(pl(paper))))) and
%% thankless(...). A PASSIVE GERUND (since 1.159.0), ger(pass(V), none,
%% Js), is the active's, said by someone of the gerund's unsaid subject,
%% someone too: `He hates being left out.' says hate(he,
%% ing(leave_out(someone, someone))); read back, a gerund whose object is
%% someone is the passive's.
%% With an adposition left after it (since 1.161.0) the adposition takes
%% that subject: `Angry at being dealt with.' angry(..., at, ing(with(deal(someone),
%% someone))); read back, a gerund with no object whose adposition phrase's
%% noun phrase is someone is the passive's, the adposition left.
lg_entity(ger(pass(V2), none, Js2), E, Ms) :- !,
    (   append(B, [J|A], Js2), nonvar(J), J = pp(P, G), G == strand
    ->  append(B, [pp(P, pron(3, sg, zero))|A], Js3),
        lg_entity(ger(V2, none, Js3), E, Ms)
    ;   lg_entity(ger(V2, pron(3, sg, zero), Js2), E, Ms)
    ).
%% AN INFINITIVE AS A SUBJECT (since 1.198.0), inf(V, O, Js), is the
%% constant to(Atom), its atom said of someone, as a gerund's ing(Atom):
%% `To err is human.' human(to(err(someone))); and back.
lg_entity(Inf, ent(const(to(Xc)), [], const), Rels) :-
    nonvar(Inf), functor(Inf, inf, _), lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(rel, const(someone), V2, O2, Js2, F, Rels),
    lg_out_term(F, [], _, Xc),
    ( ground(Xc) -> true ; lg_no(shape(Inf)) ).
lg_entity(ger(V2, O2, Js2), ent(const(ing(Xc)), [], const), Rels) :- !,
    lg_inf_fun_out(rel, const(someone), V2, O2, Js2, F, Rels),
    lg_out_term(F, [], _, Xc),
    ( ground(Xc) -> true ; lg_no(shape(ger(V2, O2, Js2))) ).
lg_entity(np_pp(H, Inf), E, Ms) :- lg_inf_parts(Inf, V2, O2, Js2), !,
    lg_inf_fun_out(rel, const(someone), V2, O2, Js2, F, Rels),
    lg_out_term(F, [], _, Xc),
    ( ground(Xc) -> true ; lg_no(shape(np_pp(H, Inf))) ),
    lg_np_pp_c(H, to, Xc, Rels, E, Ms).
%% A NOUN AND ITS CLAUSE (since 1.163.0), np_pp(NP, that(Clause)), is a
%% term as a noun and its infinitive is, that(T, Atom): `He has an idea
%% that we don't like him.' have(he, a(that(idea, is_not(like(we,
%% he))))).
lg_entity(np_pp(H, X), E, Ms) :- nonvar(X), X = that(C), !,
    lg_marks_out(off, lg_that_fun(C, F), _),
    lg_out_term(F, [], _, Xc),
    ( ground(Xc) -> true ; lg_no(shape(np_pp(H, X))) ),
    lg_np_pp_c(H, that, Xc, [], E, Ms).
%% A CLAUSE AFTER `THAN' (since 1.164.0), cl(Clause): an echo is its
%% subject's term (`His boy is taller than he is.' taller(of(boy, he), he)),
%% a statement the clause's term, that(Atom) (`The car was faster than we
%% expected.' past(faster(the(car), that(past(expect(we)))))).
%% An echo of a modal or a denial has no form yet (since 1.193.0): its
%% subject alone would drop what it says (`He drank more than he could.'
%% is no drink(he) more than he).
lg_entity(cl(X), E, Ms) :- nonvar(X), X = echo(C), !,
    ( C = copula(T, P, S, _) -> true ; C = clause(_, T, P, S, _, _) -> true ; lg_no(shape(cl(X))) ),
    ( nonvar(T), T = modal(_) -> lg_no(echo(modal)) ; P == neg -> lg_no(echo(neg)) ; true ),
    lg_entity(S, E, Ms).
lg_entity(pron(P, N, K), ent(const(C), [], const), []) :- lg_pron_const(pron(P, N, K), C), !.
lg_entity(pron(_, _, _), _, _) :- !, lg_no(pronoun).
lg_entity(np(_, _, D, _), _, _) :- !, lg_no(determiner(D)).
lg_entity(qp(Q, _), _, _) :- !, lg_no(determiner(Q)).
lg_entity(X, _, _) :- lg_no(shape(X)).

%% An indefinite noun phrase a focus stands round (since 1.148.0,
%% lg_arg/5), a possessed one's head too, and the focuses (lg_focus_fun/1).
lg_focus_indef(NP) :-
    nonvar(NP),
    (   NP = np(_, _, D, _) -> D == indef
    ;   NP = of(_, H) -> lg_focus_indef(H)
    ).

%% An adjective round a name's constant (since 1.148.0, lg_entity/3).
lg_adj_wrap(A, X, T) :- atom(A), T =.. [A, X].

%% A name's constant inside its adjectives, read back (since 1.148.0).
lg_adjname_term(L, T, [A|As], C) :-
    compound(T), T =.. [A, X], typology_meaning(L, adjective, A),
    (   atom(X) -> As = [], C = X ; lg_adjname_term(L, X, As, C) ).

lg_focus_fun(only).
lg_focus_fun(even).
lg_focus_fun(more_than).
lg_focus_fun(less_than).
lg_focus_fun(half).

%% A NOUN PHRASE AS AN ARGUMENT (an object, an adjunct's, a copula's
%% adposition phrase's, a possessor): a constant, or (since 1.77.0 where
%% it is no object) an indefinite one, then a '$obj' mark; anything else
%% has no form there, its reason K(Q) (object(every), adjunct(some)). Raw
%% is the term a possessed's term names it by: the constant, or the
%% individual's a(Shape), or the variable. `someone' and `something' are
%% the one individual a subject of them is (since 1.99.0: `The critics
%% praised someone.' is past(praise(the(pl(critic)), someone)), which a
%% passive's agent with its patient unsaid says).
%% NOUN PHRASES JOINED WHERE A TERM STANDS (since 1.135.0): one constant,
%% and(T1, ..., Tn), the group of the items' terms, each item made as an
%% argument is (a constant, or an indefinite one's individual): `The city
%% pulsated with music and excitement.' past(with(pulsate(the(city)),
%% and(music, excitement))), `a line between sanity and insanity'
%% between(a(line), and(sanity, insanity)), a pair no item is said alone.
%% A joined subject or object is a clause of each item still (lg_joined/2).
%% Joined by `or' (since 1.135.0), the constant or(T1, ..., Tn) of
%% constants alone (lg_entity/3), wherever a term stands, a subject too:
%% `Vultures usually feed on carrion or roadkill.' says on(usually(feed(A)),
%% or(carrion, roadkill)), `John or Mary sleeps.' is_sleep(or(john, mary));
%% an indefinite item would be said to be there, which `or' never says.
%% A relative clause's gap (since 1.136.0) is its head's term, as it is:
%% a constant, or a variable an individual or a rule's names.
lg_arg(K, X, T, Raw, []) :-
    nonvar(X), X = '$gapterm'(T), !,
    (   nonvar(T), T = const(Raw) -> true
    ;   memberchk(K, [possessor, adposition]) -> Why =.. [relative, K], lg_no(Why)
    ;   Raw = T
    ).
%% A NOUN PHRASE AND ITS INFINITIVE AFTER AN ADPOSITION (since 1.170.0),
%% clause(V, infinitive, pos, NP, ...), is to(Atom), the atom said of the
%% noun phrase: `The pope must speak ex cathedra for an encyclical to be
%% infallible.' must(for(speak(the(pope), ex(cathedra)),
%% to(infallible(a(encyclical))))), `He is eager for us to leave.'
%% for(eager(he), to(leave(we))).
lg_arg(_, X, fun(to, [F]), to(Xc), Os) :-
    lg_oinf_parts(X, NP, V2, O2, Js2), !,
    lg_arg(subject, NP, To, _, Os1),
    lg_inf_fun_out(rel, To, V2, O2, Js2, F, Rels),
    lg_out_term(F, [], _, Xc),
    append(Os1, Rels, Os).
lg_arg(_, X, fun(that, [F]), that(Xc), []) :-
    nonvar(X), X = cl(C), nonvar(C), C \= echo(_), !,
    lg_marks_out(off, lg_that_fun(C, F), _),
    lg_out_term(F, [], _, Xc).
lg_arg(K, X, const(T), T, Ms) :-
    nonvar(X), X = and(Xs), is_list(Xs), Xs = [_, _|_], !,
    lg_args_joined(Xs, K, Raws, Ms),
    ( memberchk('$q'(_, _, _), Ms) -> lg_no(joined(quantifier)) ; true ),
    T =.. [and|Raws].
%% AN INDEFINITE NOUN PHRASE IN A FOCUS (since 1.148.0): only(NP),
%% even(NP) or more_than(NP) of an indefinite noun phrase where an object,
%% an adposition's or an adjunct's noun phrase stands is the focus round
%% the individual, the individual's facts its own (`His contention
%% contains more than an echo of Rousseau.' contain(of(contention, he),
%% more_than(a(of(echo, rousseau)))) and echo(a(of(echo, rousseau)))).
lg_arg(K, X, const(T), T, Ms) :-
    nonvar(X), X =.. [F, NP], lg_focus_fun(F), lg_focus_indef(NP), !,
    lg_arg(K, NP, _, Raw0, Ms),
    T =.. [F, Raw0].
%% A QUANTIFIED POSSESSOR (since 1.148.0): `all' before a possessor's
%% noun says the group, the constant all(T) (`The appellate court
%% demanded the production of all documents.' demand(..., of(production,
%% all(pl(document))))); `every' and `each' a rule's variable, as an
%% object's noun phrase of theirs is (`The house gets a percentage of
%% every bet.').
lg_arg(possessor, X, const(all(T)), all(T), []) :-
    nonvar(X), X = np(N, Num, all, As), !,
    lg_np_term(N, Num, As, T).
lg_arg(K, X, V, Raw, Ms) :-
    lg_entity(X, ent(T, Conds, Q), Ms0),
    (   Q == const
    ->  V = T, T = const(Raw), Ms = Ms0
    ;   Q == some, nonvar(X), X = qp(_, Kind), lg_someone(Kind, Raw)
    ->  V = const(Raw), Ms = Ms0
    %% `someone' or `something' with a relative clause or adjectives
    %% after it (since 1.184.0) is that one individual where it is no
    %% subject too, the clause's atoms facts of it, as a subject's are
    %% (lg_individual/3): `Slip into something comfortable.'
    %% imperative(into(slip(you), something)), comfortable(something). Not
    %% where the clause has a noun phrase of a quantifier (`someone who knew
    %% nothing'): its rule would take the statement in; and not adjectives
    %% after an object, which logic_readings/3's second pass reads as the
    %% object's complement (`Find someone guilty.' imperative(find(you,
    %% someone, guilty(someone))), never the fact guilty(someone)).
    ;   Q == some, nonvar(X), X = rel(Qp, Cl), nonvar(Qp), Qp = qp(some, Kind), lg_someone(Kind, Raw),
        \+ memberchk('$q'(_, _, _), Ms0),
        \+ ( K == object, nonvar(Cl), Cl = copula(_, _, _, _) )
    ->  V = const(Raw), T = V, maplist(lg_rel_mark, Conds, RMs), append(Ms0, RMs, Ms)
    ;   Q == generic, Ms0 = ['$ind'(V0, Shape)|Rest]
    ->  V = V0, Ms = ['$obj'(Shape, V, Raw, Conds)|Rest]
    ;   Q == some, nonvar(X), X = np(N, Num, some, As)
    ->  lg_arg(K, np(N, Num, indef, [some|As]), V, Raw, Ms)
    %% A possessed or a head with an adposition phrase of `some' (since
    %% 1.163.0) is an individual as an indefinite one is (`They demanded
    %% some proof of my sincerity.').
    ;   Q == some, Ms0 = ['$ind'(V0, Shape)|Rest]
    ->  V = V0, Ms = ['$obj'(Shape, V, Raw, Conds)|Rest]
    ;   memberchk(Q, [no, every, any]), memberchk(K, [object, adposition, adjunct, possessor])
    ->  V = T, Raw = T, Ms = ['$q'(Q, V, Conds)|Ms0]
    ;   Why =.. [K, Q], lg_no(Why)
    ).

%% The atoms of a relative clause, its gap the head's term T: the gap the
%% clause's subject, or (where the subject is a constant) its object, an
%% adjunct's or a predicate's noun phrase. A relative clause inside it
%% keeps its own gap. A relative clause of the participle (since 1.154.0:
%% `a note expressing his regret', the tense gerund) is the present's, as
%% `a note that expresses his regret' is.
lg_rel_atoms(Cl00, T, Atoms) :-
    lg_rel_present(Cl00, Cl0),
    lg_rel_fill(Cl0, T, Cl, 0, N),
    ( N >= 1 -> true ; lg_no(relative(gap)) ),
    lg_parts(Cl, S, Pred),
    (   nonvar(S), S = '$gapterm'(T1)
    ->  TS = T1, SMs = []
    ;   lg_entity(S, ent(TS0, CS, QS), SMs0),
        (   QS == const, CS == [] -> TS = TS0, SMs = SMs0
        %% AN INDEFINITE SUBJECT (since 1.190.0) is an individual, as an
        %% indefinite object of the clause is ('$obj'/4): `He lived on the
        %% thin slops that food kitchens provided.' says past(provide(
        %% a(pl(food(kitchen))), the(pl(thin(slop))))) and the
        %% individual's facts. Not
        %% in the present, where the subject is generic: `the facts that an
        %% investor needs' is no one investor's need; and only of a head
        %% of `the': a rule's head would be read as an individual, and a
        %% bare noun's clause of no marker is most often a compound read
        %% apart (`Soliton waves can travel long distances' as the soliton
        %% that waves can travel).
        ;   memberchk(QS, [generic, some]), SMs0 = ['$ind'(V0, Shape)|Rest],
            lg_rel_tense(Cl, Tn), Tn \== present, nonvar(T), T = const(the(_))
        ->  TS = V0, SMs = ['$obj'(Shape, V0, _, CS)|Rest]
        ;   Why =.. [relative, QS], lg_no(Why)
        )
    ),
    lg_atoms(Cl, TS, Pred, Atoms0),
    append(Atoms0, SMs, Atoms).

lg_rel_tense(clause(_, T, _, _, _), T) :- !.
lg_rel_tense(clause(_, T, _, _, _, _), T) :- !.
lg_rel_tense(copula(T, _, _, _), T).

lg_rel_present(C0, C) :- nonvar(C0), C0 = clause(V, T, P, S, O), T == gerund, !, C = clause(V, present, P, S, O).
lg_rel_present(C0, C) :- nonvar(C0), C0 = clause(V, T, P, S, O, Js), T == gerund, !, C = clause(V, present, P, S, O, Js).
lg_rel_present(C, C).

lg_rel_fill(X, _, X, N, N) :- var(X), !.
lg_rel_fill(gap, T, '$gapterm'(T), N0, N) :- !, N is N0 + 1.
lg_rel_fill(rel(H, C), _, rel(H, C), N, N) :- !.
lg_rel_fill(X, T, Y, N0, N) :- compound(X), !,
    X =.. [F|As], foldl(lg_rel_fill_arg(T), As, Bs, N0, N), Y =.. [F|Bs].
lg_rel_fill(X, _, X, N, N).

lg_rel_fill_arg(T, A, B, N0, N) :- lg_rel_fill(A, T, B, N0, N).

lg_or_items([], [], []).
%% An indefinite noun phrase among them (since 1.172.0) is its term a(Shape)
%% and no fact, as an infinitive's object is: `or' says no one of them is
%% there (`It was due to an accident or fortuity.' past(to(due(it),
%% or(a(accident), a(fortuity))))).
lg_or_items([X|Xs], Cs, Ms) :-
    nonvar(X), X = np(N, Num, D, As), D == indef, memberchk(Num, [sg, pl]),
    \+ lg_has_ap(As),
    catch(lg_np_term(N, Num, As, T), lg_no(_), fail), !,
    lg_or_items(Xs, Cs1, Ms),
    ( Cs1 == none -> Cs = none ; Cs = [a(T)|Cs1] ).
lg_or_items([X|Xs], Cs, Ms) :-
    lg_entity(X, ent(T, Conds, Q), Ms1),
    (   Q == const, T = const(C), Conds == []
    ->  lg_or_items(Xs, Cs1, Ms2),
        ( Cs1 == none -> Cs = none ; Cs = [C|Cs1] ),
        append(Ms1, Ms2, Ms)
    ;   Cs = none, Ms = []
    ).

lg_args_joined([], _, [], []).
lg_args_joined([X|Xs], K, [R|Rs], Ms) :-
    lg_arg(K, X, _, R, Ms1), lg_args_joined(Xs, K, Rs, Ms2), append(Ms1, Ms2, Ms).

%% `Such' is no atom of its noun (since 1.141.0): a(such(situation)) is a
%% situation, and no such thing.
lg_noun_conds(N, As, V, Cs) :-
    lg_adjectives(As, Ms0),
    lg_no_such(Ms0, Ms),
    lg_preds_of([N|Ms], V, Cs).

lg_no_such([], []).
lg_no_such([M|Ms0], Ms) :- M == such, !, lg_no_such(Ms0, Ms).
lg_no_such([M|Ms0], [M|Ms]) :- lg_no_such(Ms0, Ms).

%% The atoms of meanings said of one term; never by findall/3, which would
%% copy the term apart from the rule's other atoms.
lg_preds_of([], _, []).
lg_preds_of([M|Ms], T, [P|Ps]) :- lg_pred_of(M, T, P), lg_preds_of(Ms, T, Ps).

%% A NOUN BEFORE A NOUN (since 1.87.0) is no atom of one argument (a glove
%% compartment is no glove): nn(Modifier, Thing), the noun-compound
%% relation of the two, which says nothing more of how they are related
%% (`a leather jacket' nn(leather, X), `life support' nn(life, X)).
lg_pred_of(n(X), T, pred(nn, [const(X), T])) :- !.
%% AN ADVERB THAT GRADES AN ADJECTIVE (since 1.90.0) is round the
%% adjective's atom, as a clause's adverb is round its verb's: `She was
%% incurably optimistic.' is past(incurably(optimistic(she))), `a perfectly
%% natural explanation' says perfectly(natural(T)).
%% A COMPARATIVE (since 1.120.0) is a predicate of its own, named by the
%% English comparative's word (lg_cmp_name/3: taller, better,
%% more_approachable): `John is taller.' taller(john).
%% The second adjective of `rather than' (since 1.145.0) is denied:
%% `Totem poles are modern rather than prehistoric.' says modern(X) and
%% is_not(prehistoric(X)) of every totem pole.
lg_pred_of(not(A), T, not(P)) :- nonvar(A), !, lg_pred_of(A, T, P).
%% So is an adjective after `not' (since 1.148.0: `The jury found him not
%% guilty.' is_not(guilty(he)) of him).
lg_pred_of(adv(not, A), T, not(P)) :- nonvar(A), !, lg_pred_of(A, T, P).
%% So is a comparative after a word of the comparative's denial (since
%% 1.169.0: `He was no heavier.' is_not(heavier(he))).
lg_pred_of(adv(G, A), T, not(P)) :- atom(G), nonvar(A), lg_cmp_denial(G), !, lg_pred_of(A, T, P).
lg_pred_of(or(Bs), T, pred(N, [T])) :- lg_or_name(Bs, N), !.
lg_pred_of(adv(M, A), T, pred(N, [T])) :- lg_cmp_name(M, A, N), !.
%% A graded adjective graded (since 1.150.0): adv(M1, adv(M2, A)) is
%% M1(M2(A(T))), `She was rather indecently dressed.'
%% past(rather(indecently(dressed(she)))).
lg_pred_of(adv(M, A), T, modified(adv(M), P)) :- !, lg_pred_of(A, T, P).
%% An adjective with an adposition phrase (since 1.91.0): the adjective's
%% atom inside the phrase, `a calyx adnate to the ovary' to(adnate(T),
%% the(ovary)).
lg_pred_of(ap(A, P, V, _), T, modified(pp(P, V), pred(A, [T]))) :- !.
lg_pred_of(M, T, pred(M, [T])).

%% A NOUN PHRASE'S TERM (since 1.76.0): its noun inside its adjectives,
%% the first adjective the outermost, and pl round them for a plural:
%% `big old dog' big(old(dog)), `the small children' the(pl(small(child))).
%% A definite noun phrase is the(T), a bare noun T itself (music,
%% apparent(motion)). Through 1.75.0 the constant was one atom,
%% the_small_children, its structure in its spelling (1.75.0's form).
lg_np_term(N, Num, As, T) :-
    lg_adjectives(As, Ms),
    reverse(Ms, Rs),
    foldl(lg_wrap1, Rs, N, T0),
    ( Num == pl -> T = pl(T0) ; T = T0 ).

lg_wrap1(n(M), X, nn(M, X)) :- !.
lg_wrap1(not(_), _, _) :- !, lg_no(adjective(rather)).
lg_wrap1(ap(A, P, _, Raw), X, T) :- !, T =.. [A, X, P, Raw].
lg_wrap1(adv(M, A), X, T) :- !,
    ( lg_grade_adverb(M) -> true ; lg_no(adjective(adv(M, A))) ),
    lg_wrap1(A, X, T0), T =.. [M, T0].
lg_wrap1(M, X, T) :- T =.. [M, X].

%% A POSSESSOR (since 1.73.0): the possessed and its possessor are one
%% term, of(Possessed, Possessor) since 1.76.0: `his spot' is of(spot, he),
%% `John's dog' of(dog, john), `the edge of the bed' and `the bed's edge'
%% of(edge, the(bed)), `the boy's dog's house' of(house, of(dog,
%% the(boy))), `his hands' of(pl(hand), he). A definite or a bare possessed
%% is a constant (`in favor of landlords': of(favor, ...)); an indefinite
%% one an individual's shape (`a book of stamps': a(of(book,
%% a(pl(stamp))))). The possessor is a constant or an indefinite noun
%% phrase (`the status of a classic': of(status, a(classic))). The bare
%% possessed, the indefinite possessed and the indefinite possessor since
%% 1.77.0.
%% A possessed with its own possessive pronoun (since 1.119.0): its term is
%% the inner possessive's, of(evasion, he), inside the outer one:
%% `his evasion of his creditors' of(of(evasion, he), of(pl(creditor), he)).
%% Since 1.146.0 its possessor may be a noun phrase or a name (`the world's
%% heritage of knowledge' of(of(heritage, the(world)), knowledge)), an
%% indefinite one's facts after the outer possessor's.
lg_possessed(P, NP, E, Ms) :-
    nonvar(NP), NP = of(Pr, NP0), nonvar(Pr), ( Pr = pron(_, _, _) ; Pr = np(_, _, _, _) ; Pr = name(_) ), !,
    lg_arg(possessor, P, _, Pc, PMs),
    lg_possessed(Pr, NP0, ent(T0, [], Q0), Ms0),
    ( Q0 == const, T0 = const(Tin) -> true ; lg_no(shape(NP)) ),
    E = ent(const(of(Tin, Pc)), [], const), append(PMs, Ms0, Ms).
lg_possessed(P, NP, E, Ms) :-
    lg_arg(possessor, P, _, Pc, PMs),
    ( nonvar(NP), NP = np(N, Num, D, As) -> true ; lg_no(shape(NP)) ),
    (   memberchk(D, [this, that])
    ->  lg_np_term(N, Num, As, T), DT =.. [D, of(T, Pc)], E = ent(const(DT), [], const), Ms = PMs
    ;   D == def
    ->  lg_np_term(N, Num, As, T), E = ent(const(of(T, Pc)), [], const), Ms = PMs
    ;   D == mass
    ->  lg_np_term(N, sg, As, T), E = ent(const(of(T, Pc)), [], const), Ms = PMs
    %% Of an indefinite possessed whose possessor is a noun phrase of
    %% `every' or `each' (since 1.184.0) one individual for each, its term
    %% holding the rule's variable, as an adposition phrase's is in a
    %% phrase (lg_phrase_q/3): `The house gets a percentage of every bet.'
    %% percentage(a(of(percentage, A))) :- bet(A). get(the(house),
    %% a(of(percentage, A))) :- bet(A). lg_q_rule/3 makes its facts rules.
    %% Not of `all' or `those who': `an acknowledgment of those who had
    %% helped her' is one acknowledgment, not one for each.
    ;   D == indef
    ->  ( memberchk('$q'(_, _, _), PMs), \+ lg_each_np(P) -> lg_no(possessor(every)) ; true ),
        lg_np_term(N, Num, As, T), lg_noun_conds(N, As, V, Conds),
        E = ent(V, Conds, generic), Ms = ['$ind'(V, of(T, Pc))|PMs]
    %% Of `some' (since 1.163.0) one individual, as a noun phrase of `some'
    %% is (`Some member of the party left.' past(leave(a(of(member,
    %% the(party)))))).
    ;   D == some
    ->  ( memberchk('$q'(_, _, _), PMs) -> lg_no(possessor(every)) ; true ),
        lg_np_term(N, Num, As, T), lg_noun_conds(N, As, V, Conds),
        E = ent(V, Conds, some), Ms = ['$ind'(V, of(T, Pc))|PMs]
    %% Of `every', `each' or `all' (since 1.172.0) every one, its possessor
    %% a condition of the rule's variable, as a generic subject's is (`He
    %% examined all sides of the crystal.' past(examine(he, A)) :- side(A),
    %% of(A, the(crystal))); the possessor a constant. Of `no' and `any'
    %% (since 1.173.0) the same, as their noun phrase's is (`He had no
    %% awareness of his mistakes.' is_not(past(have(he, A))) :- awareness(A),
    %% of(A, of(pl(mistake), he))).
    ;   memberchk(D, [every, each, all, no, any])
    ->  ( PMs == [] -> true ; lg_no(possessor(every)) ),
        lg_noun_conds(N, As, V, Conds0), append(Conds0, [pred(of, [V, const(Pc)])], Conds),
        lg_every_q(D, Q), E = ent(V, Conds, Q), Ms = []
    ;   lg_no(determiner(D))
    ).

%% A NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT (since 1.83.0): the
%% phrase is in the term, as a possessor is, Prep(T, X) round the head's
%% term (`the man with the hat' the(with(man, the(hat))), `a dip in
%% prices' the individual a(in(dip, a(pl(price)))), `the elevation of the
%% temperature in the afternoon' in(of(elevation, the(temperature)),
%% the(afternoon))), X a constant or an indefinite noun phrase, whose
%% individual's facts come after; a head of `every' or `some' has none.
%% The quantifier of a phrase's variable: no and any their own (since
%% 1.173.0: `No escape from the ghetto.'), every, each and all every.
lg_every_q(D, Q) :- ( memberchk(D, [no, any]) -> Q = D ; Q = every ).

%% The conditions of a quantifier pronoun's kind (since 1.174.0): a
%% person's, person(V); a thing's, none.
lg_kind_conds(K, V, Conds) :- ( K == person -> Conds = [pred(person, [V])] ; Conds = [] ).

lg_np_pp(H, P, X, E, Ms) :-
    ( atom(P) -> true ; lg_no(adposition(P)) ),
    lg_arg(adposition, X, _, Xc, XMs),
    lg_np_pp_c(H, P, Xc, XMs, E, Ms).

lg_np_pp_c(H, P, Xc, XMs, E, Ms) :-
    (   nonvar(H), H = np(N, Num, D, As)
    ->  lg_np_term(N, Num, As, T0), T =.. [P, T0, Xc],
        (   D == def -> E = ent(const(the(T)), [], const), Ms = XMs
        %% Of a demonstrative (since 1.174.0) its determiner round the
        %% phrase's term, as a definite one's the(T) (`these approaches to
        %% understanding history' this(to(pl(approach), ...))).
        ;   memberchk(D, [this, that]) -> DT =.. [D, T], E = ent(const(DT), [], const), Ms = XMs
        ;   D == mass -> E = ent(const(T), [], const), Ms = XMs
        ;   D == indef
        ->  lg_noun_conds(N, As, V, Conds),
            E = ent(V, Conds, generic), Ms = ['$ind'(V, T)|XMs]
        %% Of `some' (since 1.163.0) one individual (`Some words in her dialect
        %% had a charming quaintness.').
        ;   D == some
        ->  lg_noun_conds(N, As, V, Conds),
            E = ent(V, Conds, some), Ms = ['$ind'(V, T)|XMs]
        %% Of `every', `each' or `all' (since 1.172.0) every one, the phrase a
        %% condition of the rule's variable (`All points on the same meridian
        %% have the same longitude.' have(A, the(same(longitude))) :- point(A),
        %% on(A, the(same(meridian)))); its object a constant, and no
        %% adposition that leaves things out (`all veins except the pulmonary
        %% vein').
        ;   memberchk(D, [every, each, all, no, any]), \+ memberchk(P, [except, besides, but, excluding, save])
        ->  ( XMs == [] -> true ; lg_no(adposition(every)) ),
            lg_noun_conds(N, As, V, Conds0), append(Conds0, [pred(P, [V, const(Xc)])], Conds),
            lg_every_q(D, Q), E = ent(V, Conds, Q), Ms = []
        ;   lg_no(determiner(D))
        )
    %% A quantifier pronoun of every, no or any (since 1.172.0): the phrase
    %% a condition of the rule's variable after its kind's (since 1.174.0)
    %% (`Everyone in the office laughed.' past(laugh(A)) :- person(A), in(A,
    %% the(office))).
    ;   nonvar(H), H = qp(Q, K), memberchk(Q, [every, no, any])
    ->  ( XMs == [] -> true ; lg_no(adposition(every)) ),
        lg_kind_conds(K, V, KConds), append(KConds, [pred(P, [V, const(Xc)])], Conds),
        E = ent(V, Conds, Q), Ms = []
    %% Of `some' (since 1.173.0) the one individual, someone or something,
    %% the phrase a fact of it, as an adjective after it is (`Someone in the
    %% audience coughed.' past(cough(someone)), in(someone, the(audience))).
    ;   nonvar(H), H = qp(some, K), lg_someone(K, C)
    ->  E = ent(const(C), [], const), Ms = [pred(P, [const(C), const(Xc)])|XMs]
    ;   nonvar(H), H = of(Pr, NP)
    ->  lg_possessed(Pr, NP, E0, Ms0),
        (   E0 = ent(const(C0), [], const)
        ->  C =.. [P, C0, Xc], E = ent(const(C), [], const), append(Ms0, XMs, Ms)
        ;   E0 = ent(V, Conds, generic), Ms0 = ['$ind'(V0, S0)|R], V0 == V
        ->  S =.. [P, S0, Xc], E = ent(V, Conds, generic), append(['$ind'(V, S)|R], XMs, Ms)
        ;   lg_no(shape(H))
        )
    ;   lg_no(shape(H))
    ).

%% A PRONOUN WITH NO REFERENT (since 1.72.0) is a constant of its own, its
%% word as a subject: he, she, it, they, i, we, you. All the sentences that
%% say `he' share one he; a text's pronoun that refers to a noun is that
%% noun's (lg_text_read/3). A pronoun of the third person singular whose
%% gender is not known has none.
lg_pron_const(pron(1, N, _), C) :- N == sg, !, C = i.
lg_pron_const(pron(1, N, _), C) :- N == pl, !, C = we.
lg_pron_const(pron(P, _, _), you) :- ( P == 2 ; P == polite ), !.
lg_pron_const(pron(3, N, _), they) :- N == pl, !.
%% a subject no words say (pron(3, sg, zero), since 1.86.0) is someone
lg_pron_const(pron(3, N, G), C) :- N == sg, atom(G), memberchk(G-C, [m-he, f-she, n-it, zero-someone]).

%% A name's constant: its words lowered, joined by `_' (`John Smith' is
%% john_smith).
lg_name_atom(N, C) :-
    downcase_atom(N, D),
    atomic_list_concat(Ws, ' ', D),
    atomic_list_concat(Ws, '_', C).

%% ---- variables ------------------------------------------------------------------

%% An item's variables, var(1), var(2), ... by their first use.
lg_number(Item0, Item) :-
    copy_term(Item0, Item1),
    lg_fix(Item1, Item),
    term_variables(Item, Vs),
    lg_bind(Vs, 1).

%% A constant with a variable in it is a compound term (since 1.77.0): `Who
%% has the hands of a surgeon?' names fun(of, [fun(pl, [const(hand)]),
%% var(2)]), as Cocolog's reader reads of(pl(hand), B).
lg_fix(X, X) :- var(X), !.
lg_fix(const(C), T) :- !, ( ground(C) -> T = const(C) ; lg_in_term(C, T) ).
lg_fix(X, Y) :- compound(X), !, X =.. [F|As], maplist(lg_fix, As, Bs), Y =.. [F|Bs].
lg_fix(X, X).

lg_bind([], _).
lg_bind([var(N)|Vs], N) :- N1 is N + 1, lg_bind(Vs, N1).

%% ---- Cocolog (since 1.67.0) -------------------------------------------------------
%%
%% THE COCOLOG TEMPLATE (templates/cocolog.pl, read once) writes the logic
%% form as Cocolog source and reads it back. A fact is a clause with no
%% body, a rule `Head :- Body', a query `?- Body.'; and/1 is `,', a const/1
%% an atom, a var/1 a variable (A, B, ... as portray_clause/1 names them).
%% A predicate the system defines (sleep/1, member/2) is written with the
%% template's prefix (is_sleep/1) and read back without it.

:- dynamic lg_code/1, lg_code_reserved_prefix/2, lg_code_name/3, lg_code_query_mark/2,
           lg_code_class/3, lg_code_tense/3, '$lg_lex'/3.

lg_code_loaded(L) :-
    (   lg_code(L) -> true
    ;   L == cocolog -> consult(library(reasoning/templates/cocolog))
    ;   true
    ),
    lg_code(L).

cocolog_write(utterance(_, Items), Text) :-
    lg_code_loaded(cocolog),
    maplist(lg_item_text, Items, Texts),
    atomic_list_concat(Texts, Text).

lg_item_text(Item, Text) :-
    lg_item_term(Item, T),
    (   T = query(B)
    ->  lg_code_query_mark(cocolog, Mark),
        \+ \+ ( numbervars(B, 0, _),
                with_output_to(string(S), write_term(B, [quoted(true), numbervars(true), spacing(next_argument)])),
                atomic_list_concat([Mark, ' ', S, '.\n'], Text0), nb_setval('$lg_text', Text0) ),
        nb_getval('$lg_text', Text)
    ;   with_output_to(string(S), portray_clause(T)),
        atom_string(Text, S)
    ).

%% An item as a Cocolog term, each var(N) one variable.
lg_item_term(Item, T) :-
    lg_out(Item, [], _, T).

lg_out(fact(A), M0, M, A1) :- !, lg_out_atom(A, M0, M, A1).
lg_out(rule(H, B), M0, M, (H1 :- B1)) :- !, lg_out_atom(H, M0, M1, H1), lg_out_body(B, M1, M, B1).
lg_out(query(B), M0, M, query(B1)) :- lg_out_body(B, M0, M, B1).

lg_out_body(and([B]), M0, M, B1) :- !, lg_out_body(B, M0, M, B1).
lg_out_body(and([B|Bs]), M0, M, (B1, Bs1)) :- !, lg_out_body(B, M0, M1, B1), lg_out_body(and(Bs), M1, M, Bs1).
lg_out_body(A, M0, M, A1) :- lg_out_atom(A, M0, M, A1).

lg_out_atom(not(P), M0, M, A) :- !,
    lg_out_atom(P, M0, M, P1),
    lg_code_pred_name(not, 1, W),
    A =.. [W, P1].
lg_out_atom(at(T, P), M0, M, A) :- !,
    lg_out_atom(P, M0, M, P1),
    lg_code_tense(cocolog, T, W),
    A =.. [W, P1].
% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_out_atom(modified(when(B), At), M0, M, A) :- !,
    lg_out_atom(At, M0, M1, At1),
    lg_out_atom(B, M1, M, B1),
    lg_code_pred_name(when, 2, N),
    A =.. [N, At1, B1].
lg_out_atom(modified(sub(K, B), At), M0, M, A) :- !,
    lg_out_atom(At, M0, M1, At1),
    lg_out_atom(B, M1, M, B1),
    lg_code_pred_name(K, 2, N),
    A =.. [N, At1, B1].
lg_out_atom(modified(pp(P, T), At), M0, M, A) :- !,
    lg_out_atom(At, M0, M1, At1),
    lg_out_term(T, M1, M, T1),
    lg_code_pred_name(P, 2, N),
    A =.. [N, At1, T1].
lg_out_atom(modified(adv(Ad), At), M0, M, A) :- !,
    lg_out_atom(At, M0, M, At1),
    lg_code_pred_name(Ad, 1, N),
    A =.. [N, At1].
lg_out_atom(pred(N, As), M0, M, A) :-
    length(As, Ar),
    lg_code_pred_name(N, Ar, N1),
    lg_out_terms(As, M0, M, As1),
    A =.. [N1|As1].

lg_out_terms([], M, M, []).
lg_out_terms([T|Ts], M0, M, [T1|Ts1]) :- lg_out_term(T, M0, M1, T1), lg_out_terms(Ts, M1, M, Ts1).

lg_out_term(const(C), M, M, C) :- !.
lg_out_term(num(N), M, M, N) :- !.
lg_out_term(str(S), M, M, S) :- !.
lg_out_term(list(Ts), M0, M, L) :- !, lg_out_terms(Ts, M0, M, L).
lg_out_term(var(N), M0, M, V) :- !, ( memberchk(N-V0, M0) -> V = V0, M = M0 ; M = [N-V|M0] ).
lg_out_term(fun(F, As), M0, M, T) :- !, lg_out_terms(As, M0, M, As1), T =.. [F|As1].
lg_out_term(X, _, _, _) :- lg_no(term(X)).

%% A predicate's name in Cocolog: a row's, else its meaning, the template's
%% prefix before it where the system defines that name and arity.
lg_code_pred_name(N, Ar, N1) :-
    (   lg_code_name(cocolog, N/Ar, N0) -> true ; N0 = N ),
    (   lg_reserved(N0, Ar) -> lg_code_reserved_prefix(cocolog, P), atom_concat(P, N0, N1) ; N1 = N0 ).

lg_reserved(N, Ar) :- functor(H, N, Ar), predicate_property(H, imported_from(_)), !.
%% So is an operator's name of the arity its operator takes (since
%% 1.114.0): written as it is, as(meek(something), a(mouse)) was
%% `meek(something)as a(mouse)' and table(a(...)) `table a(...)'.
lg_reserved(N, Ar) :- atom(N), current_op(_, T, N), lg_op_arity(T, Ar), !.

lg_op_arity(T, 2) :- memberchk(T, [xfx, xfy, yfx]).
lg_op_arity(T, 1) :- memberchk(T, [fx, fy, xf, yf]).

%% READING: the text cut into clauses outside quotes and comments, each read
%% as a term; its variables var(1), var(2) by their first use.
cocolog_read(Text, utterance(Intent, Items)) :-
    lg_code_loaded(cocolog),
    lg_clauses(Text, Cs),
    Cs \== [],
    maplist(lg_clause_item, Cs, Items0),
    maplist(lg_number, Items0, Items),
    ( forall(member(I, Items), I = query(_)) -> Intent = question ; Intent = assertion ).

lg_clause_item(C, Item) :-
    catch(term_string(T, C), _, lg_no(syntax(C))),
    lg_in(T, Item).

lg_in(T, _) :- var(T), !, lg_no(term(T)).
lg_in((?- B), query(B1)) :- !, lg_in_body(B, B1).
lg_in((H :- B), rule(H1, B1)) :- !, lg_in_atom(H, H1), lg_in_body(B, B1).
lg_in(H, fact(H1)) :- lg_in_atom(H, H1).

lg_in_body(B, _) :- var(B), !, lg_no(term(B)).
lg_in_body((A, B), and([A1|Bs])) :- !, lg_in_atom(A, A1), lg_in_body(B, B0), ( B0 = and(Bs) -> true ; Bs = [B0] ).
lg_in_body(A, A1) :- lg_in_atom(A, A1).

lg_in_atom(A, _) :- \+ callable(A), !, lg_no(term(A)).
lg_in_atom(A, not(P)) :-
    compound(A), A =.. [W, Inner], compound(Inner), \+ lg_det_term(Inner),
    lg_code_meaning(W, 1, not), !,
    lg_in_atom(Inner, P).
lg_in_atom(A, at(T, P)) :-
    compound(A), A =.. [W, Inner], compound(Inner), \+ lg_det_term(Inner),
    lg_code_tense(cocolog, T, W), !,
    lg_in_atom(Inner, P).
% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_in_atom(A, modified(when(B), At)) :-
    compound(A), A =.. [N, Inner, Sub], lg_adjunct_inner(Inner), lg_adjunct_inner(Sub),
    lg_code_meaning(N, 2, when), !,
    lg_in_atom(Inner, At),
    lg_in_atom(Sub, B).
%% A subordinate clause's atom (since 1.137.0) where its second argument
%% is no constant's term: before(Atom, the(war)) is an adposition's. A
%% tense's atom is a clause's whatever its words (`past' is an adjective
%% too, so past(unavoidable(revolt)) read as a constant, `past unavoidable
%% revolt'). A kind that is no adposition's meaning (since 1.153.0: though,
%% because, as_if) has no other reading, so its second argument is an atom
%% whatever its shape: though(work(she), tired(she)), `She works though
%% she is tired.', where tired(she) is a constant's shape too.
lg_in_atom(A, modified(sub(K, B), At)) :-
    compound(A), A =.. [N, Inner, Sub], lg_adjunct_inner(Inner), lg_adjunct_inner(Sub),
    (   compound(Sub), functor(Sub, T, 1), lg_tense(T) -> true
    ;   \+ lg_const_term(Sub) -> true
    ;   lg_code_meaning(N, 2, K1), lg_sub_kind(K1), \+ catch(typology_meaning(english, adposition, K1), _, fail)
    ),
    lg_code_meaning(N, 2, K), lg_sub_kind(K), !,
    lg_in_atom(Inner, At),
    lg_in_atom(Sub, B).
lg_in_atom(A, modified(pp(P, T), At)) :-
    compound(A), A =.. [N, Inner, Arg], lg_adjunct_inner(Inner),
    lg_code_meaning(N, 2, P), lg_adjunct_name(P), !,
    lg_in_atom(Inner, At),
    (   P == to, lg_purpose_arg(Inner, Arg) -> lg_in_atom_term(Arg, T) ; lg_in_term(Arg, T) ).

%% An adjunct's predicate of two: an adposition's, or (since 1.140.0) the
%% time's, at_time.
lg_adjunct_name(P) :- ( P == at_time -> true ; lg_measure_adverb(P) -> true ; typology_meaning(english, adposition, P) ).

lg_measure_adverb(P) :- atom(P), catch(ty_measure_adverb(english, Ms), _, fail), memberchk(P, Ms), !.
%% A copula's measure (since 1.197.0): an adverb of the row, or an adjective
%% of the template's measure list (`He is six feet tall.'); no adjunct's
%% name, so `At long last' keeps `long' an adjective.
lg_measure_word(P) :- lg_measure_adverb(P), !.
lg_measure_word(P) :- atom(P), catch(ty_adjective_of(english, measure, P), _, fail), !.

%% An infinitive of purpose's atom (since 1.96.0): said of the clause's own
%% subject, so to(make(they, a(pl(arrangement))), in(meet(they), chicago))
%% is no adposition phrase of a noun phrase `they meet in Chicago'.
lg_purpose_arg(Inner, Arg) :-
    compound(Arg), lg_atom_subject(Inner, S), lg_atom_subject(Arg, S2), S2 == S.

lg_atom_subject(A, S) :-
    compound(A), A =.. [N, X1|Xs],
    (   compound(X1), length(Xs, K), K =< 1, Ar is K + 1,
        lg_code_meaning(N, Ar, M), lg_round_word(K, M)
    ->  lg_atom_subject(X1, S)
    ;   S = X1
    ).
%% Never round to(Atom), an infinitive's term (since 1.154.0:
%% easy(to(open(someone, the(door)))) is `It is easy to open the door.',
%% `easy' an adverb's word too), nor (since 1.160.0) a question's term
%% (clear(who(past(take(who, the(key))))) is `It is clear who took the
%% key.').
%% An exclamation's how (since 1.164.0) round a copula's atom or an
%% adverb's: how(dull(the(world))).
lg_in_atom(A, modified(adv(how), At)) :-
    compound(A), A =.. [N, Inner], lg_code_meaning(N, 1, how), compound(Inner), !,
    lg_in_atom(Inner, At).
lg_in_atom(A, modified(adv(M), At)) :-
    compound(A), A =.. [N, Inner], lg_adjunct_inner(Inner), \+ Inner = to(_),
    \+ ( functor(Inner, Q, 1), memberchk(Q, [who, what, whether]) ),
    lg_code_meaning(N, 1, M), lg_adverb_meaning(M),
    ( \+ lg_copula_atom(Inner) -> true ; lg_grade_adverb(M) -> true ; lg_pw_adverb(M) -> true ; lg_adjword_adverb(M, Inner) ), !,
    lg_in_atom(Inner, At).
%% A verb's third argument said of its second is an object's complement
%% (since 1.100.0), an atom, not a constant's term: consider(they,
%% colonialism, immoral(colonialism)) has immoral(colonialism) as
%% a(fair(trial)) has fair(trial), and leave(the(accident), she,
%% badly(shaken(she))) an adverb round it. So (since 1.122.0) is a
%% linking verb's second argument said of its first: become(he,
%% faithful(he)) has the atom faithful(he), not the term of a bare noun.
lg_in_atom(A, pred(N, As1)) :-
    A =.. [N1|As], length(As, Ar),
    lg_code_meaning(N1, Ar, N),
    (   As = [X, Y, Z], compound(Z), lg_atom_subject(Z, S2), S2 == Y
    ->  lg_in_term(X, T1), lg_in_term(Y, T2), lg_in_atom_term(Z, T3),
        As1 = [T1, T2, T3]
    ;   As = [X, Y], compound(Y), lg_atom_subject(Y, S3), S3 == X,
        catch(ty_verb_of(english, linking, N), _, fail)
    ->  lg_in_term(X, T1), lg_in_atom_term(Y, T2),
        As1 = [T1, T2]
    ;   maplist(lg_in_term, As, As1)
    ).

%% An adjunct's atom: a compound term that is no list (size([a], 1) is a
%% predicate of a list).
%% An adverb's atom is no copula's (since 1.81.0): an atom that is a
%% constant's term too, its name an adjective and no verb, is said by a
%% copula, which takes no adjunct, so good(good(taste)) is the predicate
%% good of good(taste) (`Good taste.'), never the adverb good of
%% good(taste); quietly(slowly(sing(mary))) keeps both adverbs.
lg_copula_atom(T) :-
    lg_const_term(T),
    T =.. [N, _], lg_code_meaning(N, 1, M),
    \+ catch(typology_meaning(english, verb, M), _, fail).

lg_adjunct_inner(T) :- compound(T), \+ is_list(T), \+ T = [_|_], \+ lg_det_term(T).

%% A CONSTANT'S TERM in Cocolog (since 1.76.0): the(T), a(Noun), of(T,
%% Possessor) and, where the English template is loaded, a bare noun with
%% an adjective (apparent(motion)); T a noun inside adjectives and pl.
%% the, a, of, pl and (since 1.118.0) all round the(T) or of(T, P) name
%% terms, never predicates, so past(the(dog)) is
%% the predicate past of the dog, not the tense of the(dog). A tense's and
%% an adjunct's atom is told from these alone (lg_det_term/1): a bare noun
%% with an adjective is a term only as an argument, as live(john) in
%% in(live(john), paris) is an atom, `live' an adjective too.
lg_const_term(T) :-
    lg_det_term(T), !.
lg_const_term(T) :-
    compound(T), ground(T),
    T =.. [A, X], \+ memberchk(A, [the, a, of, pl]), lg_np_shape(X),
    catch(typology_meaning(english, adjective, A), _, fail).
lg_const_term(T) :- ground(T), lg_pp_shape(T).
%% A bare noun with a graded adjective (since 1.90.0): very(hot(water)).
lg_const_term(T) :-
    compound(T), ground(T), T =.. [M, Y], lg_grade_adverb(M), lg_const_term(Y).
%% A bare noun with an adjective's adposition phrase (since 1.91.0):
%% suitable(water, for, a(pl(use))).
lg_const_term(T) :- ground(T), lg_ap_shape(T).
%% A bare noun with a noun before it (since 1.87.0): nn(life, support).
lg_const_term(nn(M, X)) :- ground(X), atom(M), lg_np_shape(X).
%% Noun phrases joined (since 1.135.0): and(music, excitement), each item
%% a constant's term.
lg_const_term(T) :-
    compound(T), ground(T), T =.. [J|Ts], memberchk(J, [and, or, rather]), Ts = [_, _|_], forall(member(X, Ts), lg_poss_term(X)).

lg_det_term(T) :-
    compound(T), ground(T),
    (   T = the(X) -> ( lg_np_shape(X) -> true ; lg_pp_shape(X) -> true ; lg_to_shape(X) -> true ; lg_ppadv_shape(X) )
    ;   T = this(X) -> ( lg_dem_shape(X) -> true ; lg_pp_shape(X) )
    ;   T = that(X) -> ( lg_dem_shape(X) -> true ; lg_pp_shape(X) )
    ;   T = a(X) -> ( X = of(Y, P) -> lg_np_shape(Y), lg_poss_term(P) ; lg_np_shape(X) -> true ; lg_pp_shape(X) -> true ; lg_to_shape(X) -> true ; lg_ppadv_shape(X) )
    ;   T = a(X, K) -> integer(K), K > 1, lg_det_term(a(X))
    ;   T = of(of(X, P0), P) -> lg_np_shape(X), lg_poss_term(P0), lg_poss_term(P)
    ;   T = of(X, P) -> lg_np_shape(X), \+ lg_ap_atom(X), lg_poss_term(P)
    ;   T = all(X) -> ( lg_det_term(X), X \= a(_), X \= a(_, _) -> true ; atom(X) -> ( lg_np_shape(X) -> true ; lg_pron_np(X, _) ) ; \+ lg_det_term(X), lg_np_shape(X) )
    ;   T = only(X) -> lg_det_term(X)
    ;   T = such(X) -> ( lg_det_term(X) -> true ; lg_np_shape(X) )
    ;   T = even(X) -> lg_det_term(X)
    ;   T = more_than(X) -> lg_det_term(X)
    ;   T = less_than(X) -> lg_det_term(X)
    ;   T = half(X) -> lg_det_term(X)
    ;   T = ing(X) -> lg_inf_shape(X)
    ;   T = to(X) -> lg_inf_shape(X)
    ;   T =.. [F, X], lg_part_fun(_, F) -> ( lg_det_term(X) -> true ; memberchk(X, [we, you, they]) )
    ).

%% An adjective's atom of a pronoun or of a name that is no noun is no
%% possessed's term, so past(of(aware(he), the(danger))) is the tense of an
%% adjective's `of' phrase (since 1.88.0: `He was aware of the danger.'),
%% where of(big(dog), he) is his big dog. A name that is a noun too (john,
%% a toilet's) is read as the possessed.
lg_ap_atom(X) :-
    compound(X), X =.. [M, Y], lg_grade_adverb(M), !, lg_ap_atom(Y).
lg_ap_atom(X) :-
    compound(X), X =.. [F, Y], atom(Y),
    catch(typology_meaning(english, adjective, F), _, fail),
    \+ catch(typology_meaning(english, noun, Y), _, fail).

lg_poss_term(P) :- ( atom(P) -> true ; lg_const_term(P) ).

%% A demonstrative's term (since 1.121.0): a noun's, or a possessed one's
%% (`this style of shoe' this(of(style, shoe))).
lg_dem_shape(X) :- lg_np_shape(X), !.
lg_dem_shape(of(Y, P)) :- lg_np_shape(Y), lg_poss_term(P).

%% A noun's term with an adjective's adposition phrase (since 1.91.0):
%% A(T, Prep, X), A an adjective of the English template, Prep an
%% adposition, T a noun's term, X a constant.
lg_ap_shape(S) :-
    compound(S), S =.. [A, T, P, X], atom(A), atom(P),
    catch(typology_meaning(english, adposition, P), _, fail),
    catch(typology_meaning(english, adjective, A), _, fail),
    lg_np_shape(T), lg_poss_term(X).

%% A noun phrase's term with an adposition phrase (since 1.83.0):
%% Prep(T, X) where the English template's adposition is Prep, T a noun's
%% term or a possessed's or one of these, X a constant (the(with(man,
%% the(hat)))).
%% An adverb round an adposition phrase's term (since 1.161.0), inside
%% the(T) or a(T): a(now(in(pl(event), process))).
lg_ppadv_shape(S) :-
    compound(S), S =.. [M, S1], atom(M),
    catch(typology_meaning(english, adverb, M), _, fail),
    lg_pp_shape(S1).

lg_pp_shape(S) :-
    compound(S), S =.. [P, T, X], P \== of,
    catch(typology_meaning(english, adposition, P), _, fail),
    ( lg_np_shape(T) -> true ; T = of(Y, Z) -> lg_np_shape(Y), lg_poss_term(Z) ; lg_pp_shape(T) ),
    lg_poss_term(X).

%% A noun with its infinitive (since 1.96.0): to(attempt, defraud(someone)),
%% the infinitive's atom said of someone, its adjuncts around it
%% (in(explain(someone, it), the(world))).
lg_to_shape(to(Y, Z)) :- lg_np_shape(Y), lg_inf_shape(Z).
%% A noun and its clause (since 1.164.0): that(Noun, Atom).
lg_to_shape(that(Y, Z)) :- lg_np_shape(Y), compound(Z), lg_that_shaped(Z).

lg_inf_shape(Z) :-
    compound(Z), functor(Z, F, _), \+ memberchk(F, [the, a, of, pl, nn, to]),
    arg(1, Z, A),
    (   A == someone -> true ; lg_inf_shape(A) ).

%% An infinitive's atom read as a term (since 1.96.0): never a constant,
%% the atom an adjunct is round an atom too, so by(find_out(he),
%% indirection) is no noun phrase `he find_out by indirection'. An
%% adposition's first argument that is a determiner's term is no atom
%% (since 1.137.0): to(in(the(patient), distress)) is the copula's
%% adposition phrase, `to be in distress'. A determiner's alone: `meet' is
%% an adjective too, so in(meet(someone), chicago) is a constant's term,
%% and the infinitive `to meet in Chicago' was lost; an adverb's argument
%% is an atom whatever it is (badly(shaken(she))).
lg_in_atom_term(X, fun(N, [F1|Ts])) :-
    X =.. [N, X1|Xs], compound(X1), length(Xs, K), K =< 1,
    \+ ( K =:= 1, lg_det_term(X1) ),
    Ar is K + 1, lg_code_meaning(N, Ar, M), lg_round_word(K, M), !,
    lg_in_atom_term(X1, F1),
    maplist(lg_in_term, Xs, Ts).
lg_in_atom_term(X, fun(N, Ts)) :-
    X =.. [N|Xs], maplist(lg_in_term, Xs, Ts).

lg_round_word(1, M) :- catch(typology_meaning(english, adposition, M), _, fail).
lg_round_word(0, M) :- lg_adverb_meaning(M).

%% An adverb's meaning: the template's, or (since 1.150.0) an adjective's
%% word the adjective-adverb's chance reads as one (typology_chance_adverb/2:
%% `They meet monthly.' monthly(meet(they))).
lg_adverb_meaning(M) :-
    (   catch(typology_meaning(english, adverb, M), _, fail) -> true
    ;   catch(typology_chance_adverb(english, M), _, fail) -> true
    ;   catch(typology_made_adverb(english, M), _, fail) -> true
    ;   catch(typology_phrase_word(english, adverb, M), _, fail)
    ).

lg_np_shape(X) :- atom(X), !.
lg_np_shape(pl(X)) :- !, lg_np_shape(X).
lg_np_shape(nn(M, X)) :- !, atom(M), lg_np_shape(X).
lg_np_shape(X) :- lg_ap_shape(X), !.
lg_np_shape(group(T)) :- compound(T), T =.. [and|As], As = [_, _|_], forall(member(A, As), atom(A)), !.
lg_np_shape(X) :- compound(X), X =.. [A, Y], atom(A), \+ memberchk(A, [the, a, of]), lg_np_shape(Y).

%% A name read back: the prefix off where the rest is a reserved name of
%% that arity, a row's meaning, else the name.
lg_code_meaning(N1, Ar, N) :-
    lg_code_reserved_prefix(cocolog, P),
    (   atom_concat(P, N0, N1), lg_reserved(N0, Ar) -> true ; N0 = N1 ),
    (   lg_code_name(cocolog, M/Ar, N0) -> N = M ; N = N0 ).

lg_in_term(V, V) :- var(V), !.
lg_in_term(L, list(Ts)) :- is_list(L), !, maplist(lg_in_term, L, Ts).
lg_in_term(A, const(A)) :- atom(A), !.
lg_in_term(to(X), fun(to, [F])) :- compound(X), !, lg_in_atom_term(X, F).
%% A clause's term (since 1.144.0): that(Atom), an atom in a tense or of a
%% subject's constant, told apart from a demonstrative's term
%% (that(exchange)).
lg_in_term(that(X), fun(that, [F])) :- compound(X), lg_that_shaped(X), !, lg_in_that_term(X, F).
%% A question's term (since 1.158.0): whether(Atom), who(Atom), what(Atom).
lg_in_term(Q, fun(K, [F])) :- compound(Q), Q =.. [K, X], memberchk(K, [whether, who, what, where, when, why, how]), compound(X), lg_that_shaped(X), !, lg_in_that_term(X, F).
lg_in_term(T, const(T)) :- lg_const_term(T), !.
lg_in_term(N, num(N)) :- number(N), !.
lg_in_term(S, str(S)) :- string(S), !.
lg_in_term(T, fun(F, As1)) :- compound(T), !, T =.. [F|As], maplist(lg_in_term, As, As1).

%% The clauses of a text: each ends at a full stop before layout or the
%% text's end, outside a quoted atom or string and a comment; a full stop
%% after a symbol (`=..') ends none.
lg_clauses(Text, Cs) :-
    atom_codes(Text, Codes),
    lg_cut(Codes, normal, [], Cs0),
    exclude(==(''), Cs0, Cs).

lg_cut([], _, Acc, Cs) :- !, lg_rest(Acc, Cs).
lg_cut([0'%|Cs0], normal, Acc, Cs) :- !, lg_skip_line(Cs0, Cs1), lg_cut(Cs1, normal, Acc, Cs).
lg_cut([Q|Cs0], normal, Acc, Cs) :- ( Q == 0'' ; Q == 0'" ), !, lg_cut(Cs0, quote(Q), [Q|Acc], Cs).
lg_cut([Q|Cs0], quote(Q), Acc, Cs) :- !, lg_cut(Cs0, normal, [Q|Acc], Cs).
lg_cut([0'\\, C|Cs0], quote(Q), Acc, Cs) :- !, lg_cut(Cs0, quote(Q), [C, 0'\\|Acc], Cs).
lg_cut([C|Cs0], quote(Q), Acc, Cs) :- !, lg_cut(Cs0, quote(Q), [C|Acc], Cs).
lg_cut([0'.|Cs0], normal, Acc, [C|Cs]) :-
    ( Cs0 = [] ; Cs0 = [N|_], code_type(N, space) ),
    \+ ( Acc = [P|_], lg_symbol_code(P) ), !,
    reverse([0'.|Acc], R), lg_trim(R, C),
    lg_cut(Cs0, normal, [], Cs).
lg_cut([C|Cs0], normal, Acc, Cs) :- lg_cut(Cs0, normal, [C|Acc], Cs).

lg_rest(Acc, Cs) :-
    reverse(Acc, R), lg_trim(R, A1),
    ( A1 == '' -> Cs = [] ; lg_no(syntax(A1)) ).

%% Codes as an atom, the layout at its two ends off.
lg_trim(Codes, A) :-
    lg_drop_space(Codes, C1), reverse(C1, R1), lg_drop_space(R1, R2), reverse(R2, C2),
    atom_codes(A, C2).

lg_drop_space([C|Cs], Rest) :- code_type(C, space), !, lg_drop_space(Cs, Rest).
lg_drop_space(Cs, Cs).

lg_skip_line([], []).
lg_skip_line([0'\n|Cs], Cs) :- !.
lg_skip_line([_|Cs0], Cs) :- lg_skip_line(Cs0, Cs).

lg_symbol_code(C) :- memberchk(C, `+-*/\\^<>=~:.?@#&$`).

%% ---- translating (since 1.67.0) --------------------------------------------------

%% logic_translate(+From, +To, +Text, -Text2): a natural language's text
%% into Cocolog through both levels, its first logic form; Cocolog into a
%% natural language through both levels the other way.
logic_translate(From, cocolog, Text, Code) :-
    From \== cocolog, !,
    logic_readings(From, Text, [U|_]),
    cocolog_write(U, Code).
logic_translate(cocolog, To, Code, Text) :-
    To \== cocolog, !,
    cocolog_read(Code, U),
    logic_write(To, U, Text).

%% ---- level 2 into a natural language (since 1.68.0) -------------------------------
%%
%% logic_write(+Lang, +Utterance, -Text): the logic form said in Lang, one
%% sentence a group of items. A group's level-1 IRs are tried in order, each
%% written by typology_write/3 and kept only where the sentence reads back to
%% the group's own items (logic_readings/3): so what is written means what
%% the logic form says, and a word class guessed wrong is never written. A
%% group no IR keeps is a general sentence, English words whatever Lang:
%% `append holds for X, Y and Z.'
%%
%% A GROUP is one item, or one individual's facts together: the fact of its
%% noun (person(a(person))), its adjectives' and one more, which level 2 made
%% from one sentence (`A person likes music.', its second reading).
%%
%% THE WORD CLASS of a predicate is the template's row (lg_code_class/3),
%% else the language's tables (typology_meaning/3): an adjective, then a
%% noun, then a verb of one argument, a verb of two.

logic_write(L, utterance(I, [fact(pred(intj, [const(M)]))]), Text) :-
    atom(M), typology_meaning(L, interjection, M),
    catch(typology_write(L, intj(M, none), Text), _, fail), !,
    ignore(I = assertion).
logic_write(L, utterance(I, [fact(pred(intj, [const(M)]))|Items]), Text) :-
    atom(M), Items \== [], typology_meaning(L, interjection, M), !,
    must_be(atom, L),
    lg_code_loaded(cocolog),
    lg_groups(Items, Groups),
    lg_say_all(L, Groups, Said),
    findall(S, member(S-_, Said), [S1|Ss]),
    (   lg_intj_first(L, M, S1, S1b) -> true
    ;   lg_capital(M, C), atomic_list_concat([C, '.', ' ', S1], S1b)
    ),
    atomic_list_concat([S1b|Ss], ' ', Text),
    ignore(I = assertion).
logic_write(L, utterance(I, [fact(pred(conj, [const(K)]))|Items]), Text) :-
    atom(K), Items \== [], memberchk(K, [and, but, or]), !,
    must_be(atom, L),
    lg_code_loaded(cocolog),
    lg_groups(Items, Groups),
    lg_say_all(L, Groups, Said),
    findall(S, member(S-_, Said), [S1|Ss]),
    (   catch(typology_read(L, S1, IR), _, fail),
        catch(typology_write(L, lead(K, IR), S1b), _, fail)
    ->  true
    ;   lg_capital(K, C), atomic_list_concat([C, '.', ' ', S1], S1b)
    ),
    atomic_list_concat([S1b|Ss], ' ', Text),
    ignore(I = assertion).
logic_write(L, utterance(_, Items), Text) :-
    must_be(atom, L),
    lg_code_loaded(cocolog),
    lg_groups(Items, Groups),
    lg_say_all(L, Groups, Said),
    findall(S, member(S-_, Said), Ss),
    atomic_list_concat(Ss, ' ', Text).

%% The interjection before the first sentence, the sentence read and
%% written again with it (since 1.161.0: `Oh, that happened eons ago.').
lg_intj_first(L, M, S1, S1b) :-
    catch(typology_read(L, S1, IR), _, fail),
    catch(typology_write(L, intj(M, IR), S1b), _, fail).

%% Each group's sentence and how it was said (sentence, general). A group
%% no sentence says alone that names an individual an earlier group
%% brought in (a(dog)) is said again with a pronoun for it, kept where the
%% text so far reads back to the items so far (since 1.72.0): `A dog
%% barked. It was hungry.'; an individual inside a term too, as a
%% possessor's pronoun (since 1.77.0): `Its addition was major.'
lg_say_all(L, Groups, Said) :- lg_say_all(L, Groups, [], [], Said).

lg_say_all(_, [], _, _, []).
lg_say_all(L, [G|Gs], Ss0, Done, [S-How|Said]) :-
    lg_say(L, G, S1, How1),
    (   How1 == general, lg_say_again(L, G, Ss0, Done, S2)
    ->  S = S2, How = sentence
    ;   S = S1, How = How1
    ),
    append(Ss0, [S], Ss1),
    append(Done, G, Done1),
    lg_say_all(L, Gs, Ss1, Done1, Said).

lg_say_again(L, [fact(A)], Ss0, Done, S) :-
    member(F, Done), lg_individual_fact(F, N, C),
    lg_core(A, pred(_, Args)), lg_names_in(C, Args),
    lg_noun_sex(L, N, G), P = pron(3, sg, G),
    lg_atom_ir(L, A, sub(C, P), IR),
    catch(typology_write(L, IR, S), _, fail),
    append(Ss0, [S], Ss1), atomic_list_concat(Ss1, ' ', Text),
    append(Done, [fact(A)], Want),
    catch(logic_readings(L, Text, Us), _, fail),
    member(utterance(_, Is), Us), Is == Want, !.

lg_groups([], []).
lg_groups(Is, [G|Gs]) :-
    lg_phrase_group(Is, G, Rest), !,
    lg_groups(Rest, Gs).
lg_groups([F|Is], [[F|Run]|Gs]) :-
    lg_individual_fact(F, _, C),
    lg_run(Is, [C], Run, Rest), Run \== [], !,
    lg_groups(Rest, Gs).
lg_groups([I|Is], [[I]|Gs]) :- lg_groups(Is, Gs).

%% A NOUN PHRASE ALONE'S GROUP (since 1.81.0): the facts a noun phrase
%% alone says of its term (lg_term_facts/2: `A heavy coat.' coat and
%% heavy of a(heavy(coat))), where they begin the items; an individual's
%% only where no item after them names it, which its own run takes (`A
%% big dog barked.', `A person likes a dog.').
lg_phrase_group([F|Is], G, Rest) :-
    F = fact(pred(_, [const(C)])), nonvar(C),
    lg_phrase_facts(C, G),
    append(G, Rest, [F|Is]),
    \+ ( lg_ind_shape(C, _), member(I, Rest), lg_names_in(C, I) ).

%% A phrase's facts: a focus's (since 1.179.0) the facts of the term
%% inside it, the focus's constant in the term's place; else the term's.
lg_phrase_facts(C, G) :-
    (   compound(C), C =.. [F, X], lg_focus_fun(F), nonvar(X)
    ->  lg_term_facts(X, G0), maplist(lg_item_on(X, C), G0, G)
    ;   lg_term_facts(C, G)
    ).

%% The facts a noun phrase alone says of its term (as lg_phrase/2 makes
%% them): its noun's, its adjectives' (the first the outermost), and an
%% indefinite possessor's own after them.
lg_term_facts(a(S), Fs) :- !, lg_shape_facts(S, const(a(S)), Fs).
lg_term_facts(a(S, K), Fs) :- integer(K), !, lg_shape_facts(S, const(a(S, K)), Fs).
lg_term_facts(the(T), Fs) :- !, lg_shape_facts(T, const(the(T)), Fs).
lg_term_facts(this(T), Fs) :- !, lg_shape_facts(T, const(this(T)), Fs).
lg_term_facts(that(T), Fs) :- !, lg_shape_facts(T, const(that(T)), Fs).
lg_term_facts(of(T, P), Fs) :- !, lg_shape_facts(of(T, P), const(of(T, P)), Fs).
lg_term_facts(all(X), Fs) :- nonvar(X), !,
    (   X = the(T) -> lg_shape_facts(T, const(all(X)), Fs)
    ;   X = of(T, P) -> lg_shape_facts(of(T, P), const(all(X)), Fs)
    ).
lg_term_facts(only(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(such(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(even(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(more_than(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(less_than(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(half(X), Fs) :- nonvar(X), !, lg_term_facts(X, Fs).
lg_term_facts(T, Fs) :- compound(T), T =.. [F, X], lg_part_fun(_, F), !, lg_term_facts(X, Fs).
lg_term_facts(T, Fs) :- lg_shape_facts(T, const(T), Fs).

lg_shape_facts(of(T, P), K, Fs) :- !,
    (   nonvar(T), T = of(T0, P0), atom(P0) -> lg_np_facts(T0, K, Fs0)
    ;   nonvar(T), T = of(T0, P0), lg_poss_term(P0)
    ->  lg_np_facts(T0, K, FsA),
        ( lg_ind_shape(P0, _) -> lg_term_facts(P0, FsB) ; FsB = [] ),
        append(FsA, FsB, Fs0)
    ;   lg_np_facts(T, K, Fs0)
    ),
    (   nonvar(P), lg_ind_shape(P, _) -> lg_term_facts(P, Fs1)
    ;   lg_joined_terms(P, Ps)
    ->  findall(F, ( member(X, Ps), lg_ind_shape(X, _), lg_term_facts(X, Fx), member(F, Fx) ), Fs1)
    ;   Fs1 = []
    ),
    append(Fs0, Fs1, Fs).
lg_shape_facts(S, K, Fs) :- lg_pp_term(S), !,
    S =.. [_, T, X],
    lg_shape_facts(T, K, Fs0),
    (   nonvar(X), lg_ind_shape(X, _) -> lg_term_facts(X, Fs1) ; Fs1 = [] ),
    append(Fs0, Fs1, Fs).
%% An adverb round an adposition phrase's term (since 1.161.0): the
%% term's facts.
lg_shape_facts(S, K, Fs) :- compound(S), S =.. [M, S1], atom(M), M \== pl, lg_pp_term(S1), !,
    lg_shape_facts(S1, K, Fs).
lg_shape_facts(T, K, Fs) :- lg_np_facts(T, K, Fs).

%% A possessor of joined terms (since 1.149.0: of(crowd, and(a(pl(sitter)),
%% a(pl(stander)))) `a crowd of sitters and standers'): each individual's
%% facts after the possessed's.
lg_joined_terms(P, Ps) :- nonvar(P), compound(P), P =.. [J|Ps], memberchk(J, [and, or]), Ps = [_, _|_].

%% A term of an adposition phrase after a noun (since 1.83.0): Prep(T, X),
%% two arguments, any name but of.
lg_pp_term(S) :- compound(S), S =.. [P, _, _], atom(P), P \== of, P \== nn.

lg_np_facts(T, _, _) :- var(T), !, fail.
lg_np_facts(pl(T), K, Fs) :- !, lg_np_facts(T, K, Fs).
lg_np_facts(T, K, [fact(pred(N, [K]))|AFs]) :-
    lg_np_parts(T, N, As),
    findall(F, ( member(A, As), lg_pred_of(A, K, P), F = fact(P) ), AFs0),
    findall(F, ( member(ap(_, _, _, R), As), lg_ind_shape(R, _), lg_term_facts(R, Fs), member(F, Fs) ), IFs),
    append(AFs0, IFs, AFs).

%% The individuals a term holds, itself among them.
lg_term_individuals(C, Cs) :- lg_term_inds(C, Cs, []).

lg_term_inds(X, Cs, Cs) :- \+ compound(X), !.
lg_term_inds(X, [X|Cs0], Cs) :- lg_ind_shape(X, _), !, X =.. [_|As], lg_term_inds_list(As, Cs0, Cs).
lg_term_inds(X, Cs0, Cs) :- X =.. [_|As], lg_term_inds_list(As, Cs0, Cs).

lg_term_inds_list([], Cs, Cs).
lg_term_inds_list([A|As], Cs0, Cs) :- lg_term_inds(A, Cs0, Cs1), lg_term_inds_list(As, Cs1, Cs).

lg_individual_fact(fact(pred(N, [const(C)])), N, C) :- nonvar(C), lg_ind_shape(C, S), lg_shape_head(S, N1), N1 == N.

%% The noun an individual's shape is of: book of pl(book) and of
%% of(large(book), a(pl(stamp))).
lg_shape_head(S, _) :- var(S), !, fail.
lg_shape_head(of(T, _), N) :- !, lg_shape_head(T, N).
lg_shape_head(S, N) :- lg_pp_term(S), !, arg(1, S, T), lg_shape_head(T, N).
lg_shape_head(pl(T), N) :- !, lg_shape_head(T, N).
lg_shape_head(nn(_, T), N) :- !, lg_shape_head(T, N).
lg_shape_head(N, N) :- atom(N), !.
lg_shape_head(T, N) :- compound(T), T =.. [_, X, _, _], !, lg_shape_head(X, N).
lg_shape_head(T, N) :- compound(T), T =.. [_, X], lg_shape_head(X, N).

%% The individuals' facts of one sentence: the noun facts of the ones it
%% brings in (a(person), then a(dog), since 1.74.0), their adjectives'
%% (plain facts of one argument), and then one more; a fact in a tense or
%% with an adjunct, or of two arguments, ends the run.
lg_run([I|Is], Cs, [I|Run], Rest) :-
    lg_individual_fact(I, _, C), !,
    lg_run(Is, [C|Cs], Run, Rest).
%% An individual's noun before its noun is one of its facts (since 1.87.0).
lg_run([I|Is], Cs, [I|Run], Rest) :-
    I = fact(pred(nn, [const(_), const(C)])), memberchk(C, Cs), !,
    lg_run(Is, Cs, Run, Rest).
%% So is a graded adjective's (since 1.90.0).
lg_run([I|Is], Cs, [I|Run], Rest) :-
    I = fact(modified(adv(_), pred(_, [const(C)]))), memberchk(C, Cs), !,
    lg_run(Is, Cs, Run, Rest).
%% So is an adjective's with an adposition phrase (since 1.91.0), its name
%% an adjective's and no verb's: in(sleep(a(dog)), the(house)) is a
%% clause's adjunct.
lg_run([I|Is], Cs, [I|Run], Rest) :-
    I = fact(modified(pp(_, _), pred(A, [const(C)]))), memberchk(C, Cs),
    lg_ap_adjective(A), !,
    lg_run(Is, Cs, Run, Rest).
lg_run([I|Is], Cs, [I|Run], Rest) :-
    I = fact(A), lg_core(A, pred(_, Args)), member(const(C), Args), memberchk(C, Cs), !,
    (   A = pred(_, [_]) -> lg_run(Is, Cs, Run, Rest) ; Run = [], Rest = Is ).
lg_run([I|Is], Cs, [I], Is) :-
    I = fact(A), member(C, Cs), lg_names_in(C, A), !.
%% A rule whose conclusion names an individual ends its run (since
%% 1.139.0: `He hadn't had any love in months.').
lg_run([I|Is], Cs, [I], Is) :-
    I = rule(H, _), member(C, Cs), lg_names_in(C, H), !.
lg_run(Is, _, [], Is).

%% A term names an individual inside it (of(pl(hand), a(surgeon)) names
%% a(surgeon)).
lg_ap_adjective(A) :-
    atom(A),
    catch(typology_meaning(english, adjective, A), _, fail),
    \+ catch(typology_meaning(english, verb, A), _, fail).

lg_names_in(C, X) :- X == C, !.
lg_names_in(C, X) :- compound(X), X =.. [_|As], member(A, As), lg_names_in(C, A), !.

lg_say(L, Group, S) :- lg_say(L, Group, S, _).

%% How a group was said: sentence (one that reads back) or general.
lg_say(L, Group, S, How) :-
    (   lg_group_ir(L, Group, IR),
        catch(typology_write(L, IR, S0), _, fail),
        lg_reads_back(L, S0, Group)
    ->  S = S0, How = sentence
    ;   lg_general(Group, S), How = general
    ).

%% A sentence is read alone, so a text's numbered individual (a(dog, 2),
%% something_2) reads back as its sentence numbers it: the two are compared
%% with no numbers (since 1.89.0).
lg_reads_back(L, S, Group) :-
    catch(logic_readings(L, S, Us), _, fail),
    lg_unnumbered(Group, Group1),
    member(utterance(_, Is), Us), lg_unnumbered(Is, Is1), Is1 == Group1, !.

lg_unnumbered(T, T) :- var(T), !.
lg_unnumbered(T, B) :-
    atom(T), !,
    ( lg_numbered(T, B0), memberchk(B0, [something, someone]) -> B = B0 ; B = T ).
%% An atom's term of constants is the constant of the same text (since
%% 1.148.0): fun(rich, [const(he)]) and const(rich(he)) are both rich(he),
%% which the Cocolog reader may take either way (`He wants to be rich and
%% famous.').
lg_unnumbered(T, T1) :-
    compound(T), !,
    T =.. [F|As], maplist(lg_unnumbered, As, As1), T2 =.. [F|As1],
    (   T2 = a(S, K), integer(K) -> T1 = a(S)
    ;   T2 = fun(N, Xs), atom(N), Xs = [_|_], maplist(lg_const_of, Xs, Cs) -> C =.. [N|Cs], T1 = const(C)
    ;   T1 = T2
    ).

lg_unnumbered(T, T).

lg_const_of(X, C) :- nonvar(X), X = const(C).

%% A group's level-1 IRs, the likeliest first: a noun phrase alone first
%% where the group is its facts (`The past year.', not `The past year is
%% a year. The past year is past.').
%% A focus's phrase (since 1.179.0): the facts of the term inside it, the
%% focus's constant in the term's place (`scratch(only(a(scratch))).' is
%% `Only a scratch.').
lg_group_ir(L, Group, phrase(NP)) :-
    Group = [fact(pred(_, [const(C)]))|_], compound(C), C =.. [F, X], lg_focus_fun(F), nonvar(X),
    lg_phrase_facts(C, G), G == Group, !,
    lg_term_individuals(X, Cs),
    lg_const_np(L, Cs, C, NP).
lg_group_ir(L, Group, phrase(NP)) :-
    Group = [fact(pred(_, [const(C)]))|_], nonvar(C),
    lg_term_facts(C, G), G == Group, !,
    lg_term_individuals(C, Cs),
    lg_const_np(L, Cs, C, NP).
lg_group_ir(L, [F|Run], IR) :-
    Run = [_|_], append(Init, [rule(H, B)], [F|Run]), !,
    lg_ind_map(L, Init, Map),
    lg_body_list(B, Cs),
    lg_rule_ir_inds(L, Map, H, Cs, IR),
    \+ lg_every_count_subject(IR).
lg_group_ir(L, [F|Run], IR) :-
    Run = [_|_], !,
    append(Init, [fact(A)], [F|Run]),
    lg_ind_map(L, Init, Map),
    lg_atom_ir(L, A, map(Map), IR).
lg_group_ir(L, [query(and([A|Cs]))], question(IR)) :-
    lg_core(A, pred(_, _)),
    lg_var_map(L, Cs, Map), Map \== [],
    lg_atom_ir(L, A, vmap(Map, wh), IR).
%% A subordinate clause alone (since 1.161.0): K(something, Term).
lg_group_ir(L, [fact(pred(K, [const(something), F0]))], sub(K, none, IR)) :-
    ( memberchk(K, [if, when]) -> true ; lg_sub_kind(K) ),
    (   nonvar(F0), F0 = fun(_, _) -> F = F0
    ;   nonvar(F0), F0 = const(T0), compound(T0), lg_that_shaped(T0) -> lg_in_atom_term(T0, F)
    ),
    lg_that_atom(F, A2),
    lg_inf_how(map([]), F, How2),
    lg_atom_ir(L, A2, How2, IR1), !,
    ( IR1 = clause(V, T, Po, S1, O) -> IR = clause(V, T, Po, S1, O, []) ; IR = IR1 ).
%% Of a general subject (since 1.163.0) a rule over var(1), a plural
%% indefinite noun phrase its subject (`when(something, bark(A)) :-
%% dog(A).' is `When dogs bark.').
lg_group_ir(L, [rule(pred(K, [const(something), F0]), B)], sub(K, none, IR)) :-
    ( memberchk(K, [if, when]) -> true ; lg_sub_kind(K) ),
    nonvar(F0), F0 = fun(_, _),
    lg_body_list(B, [pred(N, [V1])|Cs]), V1 == var(1),
    lg_class_ok(L, N/1, noun), lg_adjective_conds(L, Cs, As),
    lg_that_atom(F0, A2),
    lg_atom_ir(L, A2, var1(np(N, pl, indef, As)), IR1), !,
    ( IR1 = clause(V, T, Po, S1, O) -> IR = clause(V, T, Po, S1, O, []) ; IR = IR1 ).
%% An infinitive alone (since 1.158.0): to(Atom), its atom of someone.
lg_group_ir(L, [fact(pred(to, [F]))], phrase(Inf)) :-
    nonvar(F), F = fun(_, _),
    lg_inf_ir(L, every, F, V2, S2, O2, Js2),
    ( S2 == pron(3, sg, zero) -> true ; S2 == qp(some, person) ), !,
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).
%% The same graded (since 1.195.0): very(difficult(to(solve(someone,
%% a(pl(problem)))))) is `It is very difficult to solve problems.'
lg_atom_ir(L, modified(adv(M), pred(A, [fun(to, [F])])), How, copula(present, pos, pron(3, sg, n), adj([ap(adv(M, A), Inf)]))) :-
    atom(M), M \== too, atom(A), catch(typology_meaning(L, adjective, A), _, fail),
    \+ catch(ty_adjective_of(english, infinitive, A), _, fail),
    lg_inf_ir(L, How, F, V2, S2, O2, Js2),
    ( S2 == pron(3, sg, zero) -> true ; S2 == qp(some, person) ), !,
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).
%% A denied fact of a variable (since 1.139.0) is `nobody' or `nothing'
%% (`No one can live forever.' is_not(can(forever(live(A))))).
lg_group_ir(L, [fact(not(A))], IR) :- lg_has_var(A), lg_atom_ir(L, A, no, IR).
lg_group_ir(L, [fact(A)], IR) :- lg_atom_ir(L, A, every, IR).

lg_has_var(X) :- compound(X), ( X = var(_) -> true ; X =.. [_|As], member(Y, As), lg_has_var(Y) ), !.
lg_group_ir(L, [query(A)], question(IR)) :- lg_core(A, pred(_, _)), lg_atom_ir(L, A, wh, IR).

%% An atom without its tense and its adjuncts.
lg_core(at(_, P), C) :- !, lg_core(P, C).
lg_core(modified(_, P), C) :- !, lg_core(P, C).
lg_core(P, P).
lg_group_ir(L, [rule(H, B)], IR) :- lg_body_list(B, Cs), lg_rule_ir(L, H, Cs, IR), \+ lg_every_count_subject(IR).

%% The individuals a group brings in, each said as its term's indefinite
%% noun phrase (lg_const_np/4: a(big(dog)) `a big dog', a(pl(book))
%% `books'; since 1.77.0, the adjectives from the facts through 1.76.0):
%% every fact before the last one is an individual's, its noun's or an
%% adjective's.
lg_ind_map(L, Init, Cs) :-
    findall(C-N, ( member(F, Init), lg_individual_fact(F, N, C) ), CNs),
    forall(member(fact(A), Init),
           (   A = pred(nn, [const(M), const(C)]), memberchk(C-_, CNs)
           ->  lg_class_ok(L, M/1, noun)
           ;   A = modified(adv(M), pred(P, [const(C)])), memberchk(C-_, CNs)
           ->  lg_grade_adverb(M), lg_class_ok(L, P/1, adjective)
           ;   A = modified(pp(_, _), pred(P, [const(C)])), memberchk(C-_, CNs)
           ->  lg_class_ok(L, P/1, adjective)
           ;   A = pred(P, [const(C)]), memberchk(C-_, CNs),
               ( memberchk(C-P, CNs) -> true ; lg_back_det(P) -> true ; lg_class_ok(L, P/1, adjective) )
           )),
    findall(C, member(C-_, CNs), Cs0),
    list_to_set(Cs0, Cs).

%% The variables a question or a condition says of things it names by a
%% noun (`Who sees a dog?': dog(var(2))) as their noun phrases.
lg_var_map(L, Cs, Map) :-
    forall(member(C, Cs), ( C = pred(_, [var(_)]) ; C = pred(nn, [const(_), var(_)]) ; C = modified(adv(_), pred(_, [var(_)])) )),
    findall(K, member(pred(_, [var(K)]), Cs), Ks0), sort(Ks0, Ks),
    maplist(lg_var_np(L, Cs), Ks, Map).

lg_var_np(L, Cs, K, K-np(N, sg, indef, As)) :-
    findall(P, ( member(C, Cs), lg_cond_part(C, K, P) ), [N|As]),
    atom(N), lg_class_ok(L, N/1, noun),
    forall(member(A, As), lg_mod_ok(L, A)).

%% A condition of var(K): its predicate's name, or n(M) of nn(M, var(K)).
lg_cond_part(pred(nn, [const(M), var(K0)]), K, n(M)) :- K0 == K, !.
lg_cond_part(pred(P, [var(K0)]), K, P) :- K0 == K.
lg_cond_part(modified(adv(M), pred(A, [var(K0)])), K, adv(M, A)) :- K0 == K.

%% An adjective, or a noun before the noun (n(M)).
lg_mod_ok(L, n(M)) :- !, atom(M), ( lg_class_ok(L, M/1, noun) -> true ; lg_name_mod(L, M) ).
lg_mod_ok(L, adv(M, A)) :- !, lg_grade_adverb(M), lg_class_ok(L, A/1, adjective).
lg_mod_ok(L, or(Bs)) :- !, is_list(Bs), forall(member(B, Bs), lg_class_ok(L, B/1, adjective)).
lg_mod_ok(L, A) :- lg_class_ok(L, A/1, adjective).

lg_body_list(and(Bs), Bs) :- !.
lg_body_list(B, [B]).

%% A rule over var(1), its subject: one noun is `every' (`Every human is
%% mortal.'); a noun and more conditions an if clause whose pronoun is the
%% subject (`A person is happy if they are healthy and safe.'), or the noun's
%% adjectives (`Every happy dog sleeps.'); no noun `something' and an if
%% clause (`Something sleeps if it is tired.').
%% A denied conclusion (since 1.139.0) says var(1) by a noun phrase of
%% `no', the clause not denied: `We have no banana.', `No dog barks.'
%% A RULE OF TWO VARIABLES (since 1.163.0), each a noun's: var(1) the
%% subject's noun phrase of `every', var(2) the object's of `every', or of
%% `no' where the conclusion is denied (`chase(A, B) :- cat(A), mouse(B).'
%% is `Every cat chases every mouse.', `is_not(see(A, B)) :- boy(A),
%% dog(B).' `Every boy sees no dog.').
lg_rule_ir(L, H0, [pred(N, [V1])|Cs], IR) :-
    V1 == var(1), select(pred(N2, [V2]), Cs, Cs1), V2 == var(2),
    lg_class_ok(L, N/1, noun), lg_class_ok(L, N2/1, noun),
    lg_adjective_conds(L, Cs1, As),
    ( nonvar(H0), H0 = not(H) -> D2 = no ; H = H0, D2 = every ),
    lg_atom_ir(L, H, vmap([2-np(N2, sg, D2, [])], var1(np(N, sg, every, As))), IR).
%% Of a group's members (since 1.169.0): is_not(H) :- one_of(var(1), G) is
%% H said of `none of' the group.
lg_rule_ir(L, not(H), [pred(one_of, [V1, G])], IR) :-
    V1 == var(1), G \= var(_), lg_arg_np(L, plain, G, GNP), !,
    lg_atom_ir(L, H, var1(part(none, GNP)), IR).
%% A RULE OVER ONE PERSON ALONE (since 1.174.0) says var(1) by `everyone',
%% or `nobody' where the conclusion is denied, first: `past(laugh(A)) :-
%% person(A).' is `Everyone laughed.', `is_not(past(come(A))) :-
%% person(A).' `Nobody came.'.
lg_rule_ir(L, not(H), [pred(person, [V1])], IR) :-
    V1 == var(1), lg_atom_ir(L, H, var1(qp(no, person)), IR).
lg_rule_ir(L, H, [pred(person, [V1])], IR) :-
    V1 == var(1), H \= not(_), lg_atom_ir(L, H, var1(qp(every, person)), IR).
%% ... and with one adposition phrase, the person's subject noun phrase
%% with the phrase after it: `past(laugh(A)) :- person(A), in(A,
%% the(office)).' is `Everyone in the office laughed.', `is_not(past(speak(A)))
%% :- person(A), in(A, the(room)).' `Nobody in the room spoke.'.
lg_rule_ir(L, H0, [pred(person, [V1]), pred(P, [V2, const(R)])], IR) :-
    V1 == var(1), V2 == var(1), atom(P),
    catch(typology_meaning(L, adposition, P), _, fail),
    lg_const_np(L, [], R, NP),
    ( nonvar(H0), H0 = not(H) -> Q = no ; H = H0, Q = every ),
    lg_atom_ir(L, H, var1(np_pp(qp(Q, person), pp(P, NP))), IR).
lg_rule_ir(L, not(H), [pred(N, [var(1)])|Cs], IR) :-
    lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs, As),
    lg_atom_ir(L, H, var1(np(N, sg, no, As)), IR).
%% A rule over var(1) whose conclusion names individuals (since 1.139.0),
%% their facts before it: var(1) a noun phrase of `no' or `every', each
%% individual its indefinite noun phrase.
lg_rule_ir_inds(L, Is, not(H), [pred(N, [var(1)])|Cs], IR) :- !,
    lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs, As),
    lg_atom_ir(L, H, inds(Is, var1(np(N, sg, no, As))), IR).
lg_rule_ir_inds(L, Is, H, [pred(N, [var(1)])|Cs], IR) :-
    lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs, As),
    lg_atom_ir(L, H, inds(Is, var1(np(N, sg, every, As))), IR).

%% A conclusion whose var(1) is no subject (since 1.139.0) says it by a
%% noun phrase of `every' and its adjectives (`He explored every hidden
%% nook.'), no if clause.
lg_rule_ir(L, H, [pred(N, [var(1)])|Cs], IR) :-
    H \= not(_), Cs \== [], lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs, As),
    lg_atom_ir(L, H, var1(np(N, sg, every, As)), IR),
    lg_subject(IR, S), S \= np(_, _, every, _).
lg_rule_ir(L, H, [pred(N, [var(1)])], IR) :-
    lg_class_ok(L, N/1, noun),
    lg_atom_ir(L, H, var1(np(N, sg, every, [])), IR).
%% A rule's variable with a possessor (since 1.169.0): of(var(1), P) among
%% its conditions is the plural possessed of P, `Men of the choleric type'.
lg_rule_ir(L, H, [pred(N, [V1])|Cs], IR) :-
    V1 == var(1), select(pred(of, [V2, P]), Cs, Cs1), V2 == var(1), nonvar(P), P = const(_),
    lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs1, As),
    lg_arg_np(L, plain, P, PNP), !,
    lg_atom_ir(L, H, var1(of(PNP, np(N, pl, indef, As))), IR).
lg_rule_ir(L, H, [pred(N, [var(1)])|Cs], sub(if, Main, Cond)) :-
    Cs \== [], lg_class_ok(L, N/1, noun),
    lg_atom_ir(L, H, var1(np(N, sg, indef, [])), Main),
    lg_pronoun(L, N, P),
    lg_cond_ir(L, Cs, P, Cond).
lg_rule_ir(L, H, [pred(N, [var(1)])|Cs], IR) :-
    Cs \== [], lg_class_ok(L, N/1, noun),
    lg_adjective_conds(L, Cs, As),
    lg_atom_ir(L, H, var1(np(N, sg, every, As)), IR).
lg_rule_ir(L, H, Cs, sub(if, Main, Cond)) :-
    member(K-P, [thing-pron(3, sg, n), person-pron(3, pl, _)]),
    lg_atom_ir(L, H, var1(qp(some, K)), Main),
    lg_cond_ir(L, Cs, P, Cond).

lg_adjective_conds(_, [], []).
lg_adjective_conds(L, [pred(A, [V])|Cs], [A|As]) :-
    V == var(1), lg_class_ok(L, A/1, adjective),
    lg_adjective_conds(L, Cs, As).
%% A number of a plural first (since 1.198.0, `every four years': year(A),
%% four(A)).
lg_adjective_conds(L, [pred(C, [V])|Cs], [C|As]) :-
    V == var(1), atom(C), '$ty_count_word'(L, _, C, pl), \+ lg_class_ok(L, C/1, adjective),
    lg_adjective_conds(L, Cs, As).
lg_adjective_conds(L, [pred(nn, [const(M), V])|Cs], [n(M)|As]) :-
    V == var(1), atom(M), lg_class_ok(L, M/1, noun),
    lg_adjective_conds(L, Cs, As).
lg_adjective_conds(L, [modified(adv(M), pred(A, [V]))|Cs], [adv(M, A)|As]) :-
    V == var(1), lg_grade_adverb(M), lg_class_ok(L, A/1, adjective),
    lg_adjective_conds(L, Cs, As).
lg_adjective_conds(L, [modified(pp(P, const(R)), pred(A, [V]))|Cs], [ap(A, pp(P, NP))|As]) :-
    V == var(1), lg_class_ok(L, A/1, adjective), lg_const_np(L, [], R, NP),
    lg_adjective_conds(L, Cs, As).

%% An if clause of the subject's pronoun: its adjectives joined (`they are
%% healthy and safe'), or one atom.
lg_cond_ir(L, Cs, P, copula(present, pos, P, adj(As))) :-
    Cs = [_, _|_], lg_adjective_conds(L, Cs, As).
lg_cond_ir(L, [A], P, IR) :- lg_atom_ir(L, A, var1(P), IR).
lg_cond_ir(L, [A|Cs], P, IR) :-
    Cs \== [], lg_var_map(L, Cs, Map), \+ memberchk(1-_, Map),
    lg_atom_ir(L, A, vmap(Map, var1(P)), IR).

lg_pronoun(L, N, P) :-
    (   typology_meaning(L, person, N)
    ->  member(P, [pron(3, pl, _), pron(3, sg, n)])
    ;   member(P, [pron(3, sg, n), pron(3, pl, _)])
    ).

%% An atom's level-1 clause. How a term is said: SUB names one constant's
%% noun phrase (sub(C, NP)), var1(NP) var(1)'s; `every' says a variable of a
%% fact (`Everything is mortal.'), wh a query's (`Who is human?').
lg_atom_ir(L, not(A), How, IR) :- !,
    lg_atom_ir(L, A, How, IR0),
    (   lg_ir_polarity(IR0, neg, IR)
    ;   lg_notall_back(IR0, IR)
    ).
lg_atom_ir(L, at(T, A), How, IR) :- !,
    (   T == imperative
    ->  lg_command_ir(L, A, How, IR0)
    ;   lg_atom_ir(L, A, How, IR0)
    ),
    lg_ir_tense(IR0, T, IR).
% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_atom_ir(L, modified(when(B), A), How, sub(when, IR1, IR2)) :- !,
    lg_atom_ir(L, A, How, IR1),
    lg_atom_ir(L, B, How, IR2).
%% or(A, B) is two statements joined by `or' (since 1.157.0).
lg_atom_ir(L, modified(sub(or, B), A), How, or([IR1, IR2])) :- !,
    lg_atom_ir(L, A, How, IR1),
    lg_atom_ir(L, B, How, IR2).
lg_atom_ir(L, modified(sub(K, B), A), How, sub(K, IR1, IR2)) :- !,
    lg_atom_ir(L, A, How, IR1),
    lg_atom_ir(L, B, How, IR2).
%% Inside an adposition phrase a word that is a verb which may take no
%% object (vi.txt) is the verb first, an adjective's phrase after (since
%% 1.88.0: in(live(john), paris) is `John lives in Paris.', where `live' is
%% a common adjective too).
%% A passive's infinitive of purpose (since 1.148.0): an atom of someone
%% and an object, its infinitive said of the object, is the passive, the
%% object its subject: to(appoint(someone, a(umpire)), settle(a(umpire),
%% ...)) is `An umpire was appointed to settle ...'.
lg_atom_ir(L, modified(pp(to, F0), A), How, clause(V, pass(present), pos, S, none, [Inf])) :-
    nonvar(F0), lg_and_atom_fun(F0, F), lg_fun_first(F, X), nonvar(A), A = pred(_, [S0, O]),
    S0 == const(someone), X == O, \+ ( nonvar(O), O = fun(_, _) ),
    lg_atom_ir(L, A, How, clause(V, present, pos, qp(some, person), S)),
    lg_adjunct_ir(L, How, pp(to, F), Inf), !.
%% An exclamation's atom (since 1.164.0): how(A) is excl(C), C the
%% statement of A, a copula's adjectives or a clause whose first adjunct
%% is an adverb.
lg_atom_ir(L, modified(adv(how), A), How, excl(IR)) :- !,
    lg_atom_ir(L, A, How, IR),
    (   IR = copula(_, pos, _, adj(_)) -> true
    ;   IR = clause(_, _, pos, _, _, [adv(_)|_])
    ).
lg_atom_ir(L, modified(J, A), How, IR) :- !,
    (   A = pred(P, [_]), J = pp(_, _), lg_lex(vi, P, _)
    ->  (   lg_atom_ir(L, A, How, IR0), IR0 \= copula(_, _, _, _),
            lg_adjunct_ir(L, How, J, J1), lg_ir_adjunct(IR0, J1, IR)
        ;   lg_atom_ir(L, A, How, IR0), IR0 = copula(_, _, _, _),
            lg_adjunct_ir(L, How, J, J1), lg_ir_adjunct(IR0, J1, IR)
        )
    ;   lg_atom_ir(L, A, How, IR0),
        lg_adjunct_ir(L, How, J, J1),
        lg_ir_adjunct(IR0, J1, IR)
    ).
%% A comparative's predicate (since 1.120.0) is the copula's graded
%% adjective, of two its phrase with `than': taller(john, mary) is
%% copula(present, pos, name('John'), adj([ap(adv(more, tall), pp(than,
%% name('Mary')))])).
lg_atom_ir(L, pred(P, [A]), How, copula(present, pos, S, adj([adv(M, Adj)]))) :-
    lg_cmp_meaning(P, M, Adj), !,
    lg_arg_np(L, How, A, S).
lg_atom_ir(L, pred(P, [A, B]), How, copula(present, pos, S, adj([ap(adv(M, Adj), pp(than, O))]))) :-
    lg_cmp_meaning(P, M, Adj), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O).
lg_atom_ir(L, pred(P, [A, B]), How, copula(present, pos, S, adj([ap(adv(M, Adj), pp(M, O))]))) :-
    lg_eqv_meaning(P, M, Adj), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O).
%% A part as a predicate (since 1.147.0): one_of(he, the(pl(boy))) is `He is
%% one of the boys.'
lg_atom_ir(L, pred(P, [A, B]), How, copula(present, pos, S, part(Q, O))) :-
    atom(P), lg_part_fun(Q, P), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O).
%% A name alone whose last word is a plural noun's (since 1.173.0) is said
%% back as the phrase: exist(the_punic_wars) is `The Punic Wars.', where
%% the verb's number made it `The Punic Wars exists.'
lg_atom_ir(L, pred(exist, [A]), How, phrase(name(N))) :-
    lg_arg_np(L, How, A, NP), nonvar(NP), NP = name(N), atom(N),
    atomic_list_concat(Ws, ' ', N), last(Ws, W0), downcase_atom(W0, W),
    typology_plural(L, _, W), !.
lg_atom_ir(L, pred(P, [A]), How, IR) :-
    lg_arg_np(L, How, A, S),
    lg_unary_ir(L, P, S, IR).
%% An infinitive (since 1.95.0): to(Atom) where a verb's object stands, the
%% atom said of the clause's own subject, is inf(Verb, Object, Adjuncts);
%% an individual a(Shape) in it, which no fact names, is said as one there.
%% Said of another term (since 1.96.0) it is the object's infinitive,
%% clause(Verb, infinitive, pos, Object's NP, ...); after an adjective, the
%% adjective's (copula(..., adj([ap(A, inf(...))]))). Said by someone of
%% the clause's own subject (since 1.99.0) it is the passive infinitive
%% (need(the(machine), to(service(someone, the(machine)))) is `The machine
%% needs to be serviced.').
%% A clause as a verb's object (since 1.144.0): that(Atom), the atom read
%% back in its tense, as a clause of its own.
%% An adjective of a clause (since 1.160.0) is `It is A that S.', and of a
%% question `It is A who S.' (or what, whether).
lg_atom_ir(L, pred(A, [fun(K, [F])]), How, copula(present, pos, pron(3, sg, n), adj([ap(A, X)]))) :-
    atom(A), memberchk(K, [that, whether, who, what]), nonvar(F), F = fun(_, _),
    catch(typology_meaning(L, adjective, A), _, fail), !,
    lg_that_atom(F, A2),
    (   memberchk(K, [that, whether]) -> lg_inf_how(How, F, How2) ; How2 = sub(K, wh(K)) ),
    lg_atom_ir(L, A2, How2, IR1),
    ( IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, []) ; IR2 = IR1 ),
    (   K == that -> X = that(IR2)
    ;   X = q(IR2), ( K == whether -> true ; lg_q_wh(IR2, K, _) )
    ).
%% An adjective of an infinitive said by someone (since 1.154.0) is `It is
%% A to V': dangerous(to(tailgate(someone, a(another(vehicle))))).
lg_atom_ir(L, pred(A, [fun(to, [F])]), How, copula(present, pos, pron(3, sg, n), adj([ap(A, Inf)]))) :-
    atom(A), catch(typology_meaning(L, adjective, A), _, fail),
    \+ catch(ty_adjective_of(english, infinitive, A), _, fail),
    lg_inf_ir(L, How, F, V2, S2, O2, Js2),
    ( S2 == pron(3, sg, zero) -> true ; S2 == qp(some, person) ), !,
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).
%% A question word's infinitive as a verb's object (since 1.177.0):
%% K(to(Atom)), the atom said of someone, its object the word where the
%% word stands for a noun phrase, else the word its first adjunct.
lg_atom_ir(L, pred(P, [A, fun(K, [F])]), How, clause(P, present, pos, S, q(IR2))) :-
    memberchk(K, [what, who, where, when, why, how]),
    nonvar(F), F = fun(to, [F1]), nonvar(F1), F1 = fun(_, _),
    catch(typology_meaning(L, verb, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_inf_ir(L, every, F1, V2, S2, O2, Js2),
    S2 == qp(some, person),
    (   memberchk(K, [what, who])
    ->  O2 \== none, IR2 = clause(V2, infinitive, pos, pron(3, sg, zero), wh(K), Js2)
    ;   IR2 = clause(V2, infinitive, pos, pron(3, sg, zero), O2, [wh(K)|Js2])
    ).
%% A question as a verb's object (since 1.158.0): whether(Atom) a yes or no
%% question, who(Atom) and what(Atom) the question word its subject.
lg_atom_ir(L, pred(P, [A, fun(K, [F])]), How, clause(P, present, pos, S, q(IR2))) :-
    memberchk(K, [whether, who, what]),
    nonvar(F), F = fun(_, _),
    catch(typology_meaning(L, verb, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_that_atom(F, A2),
    (   K == whether -> lg_inf_how(How, F, How2) ; How2 = sub(K, wh(K)) ),
    lg_atom_ir(L, A2, How2, IR1),
    ( IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, []) ; IR2 = IR1 ),
    (   K == whether -> true ; lg_q_wh(IR2, K, _) ).
%% Of an adjunct's question word (since 1.164.0), why(Atom) and how(Atom)
%% (where, when): the word the clause's first adjunct.
lg_atom_ir(L, pred(P, [A, fun(K, [F])]), How, clause(P, present, pos, S, q(IR2))) :-
    memberchk(K, [where, when, why, how]),
    nonvar(F), F = fun(_, _),
    catch(typology_meaning(L, verb, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_that_atom(F, A2),
    lg_inf_how(How, F, How2),
    lg_atom_ir(L, A2, How2, IR1),
    (   IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, [wh(K)])
    ;   IR1 = clause(V, T, Po, S1, O, Js) -> IR2 = clause(V, T, Po, S1, O, [wh(K)|Js])
    ).
%% A clause as a copula's predicate (since 1.163.0): same(X, that(Atom)) is
%% `X is that S.' (`The truth is that she left.'); an adjective's clause,
%% A(X, that(Atom)) of an adjective no verb's word, `X is A that S.' (`She
%% was afraid that he left.', of something `Something is glad that they
%% succeeded.').
lg_atom_ir(L, pred(same, [A, fun(that, [F])]), How, copula(present, pos, S, that(IR2))) :-
    nonvar(F), F = fun(_, _), !,
    lg_arg_np(L, How, A, S),
    lg_that_ir(L, How, F, IR2).
lg_atom_ir(L, pred(P, [A, fun(that, [F])]), How, copula(present, pos, S, adj([ap(P, that(IR2))]))) :-
    nonvar(F), F = fun(_, _), atom(P),
    catch(typology_meaning(L, adjective, P), _, fail),
    \+ catch(typology_meaning(L, verb, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_that_ir(L, How, F, IR2).
lg_atom_ir(L, pred(P, [A, fun(that, [F])]), How, clause(P, present, pos, S, that(IR2))) :-
    nonvar(F), F = fun(_, _),
    catch(typology_meaning(L, verb, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_that_atom(F, A2),
    lg_inf_how(How, F, How2),
    lg_atom_ir(L, A2, How2, IR1),
    ( IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, []) ; IR2 = IR1 ).
lg_atom_ir(L, pred(same, [A, fun(to, [F])]), How, copula(present, pos, S, Inf)) :- !,
    lg_arg_np(L, How, A, S),
    lg_inf_ir(L, How, F, V2, S2, O2, Js2),
    ( S2 == pron(3, sg, zero) -> true ; S2 == qp(some, person) ),
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).
lg_atom_ir(L, pred(P, [A, fun(to, [F])]), How, IR) :-
    lg_arg_np(L, How, A, S),
    lg_inf_ir(L, How, F, V2, S2, O2, Js2),
    (   catch(typology_meaning(L, verb, P), _, fail),
        (   S2 = S
        ->  ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) )
        ;   ( S2 == pron(3, sg, zero) -> true ; S2 == qp(some, person) ), O2 =@= S
        ->  Z = pron(3, sg, zero),
            ( Js2 == [] -> Inf = clause(V2, pass(infinitive), pos, Z, none) ; Inf = clause(V2, pass(infinitive), pos, Z, none, Js2) )
        ;   ( Js2 == [] -> Inf = clause(V2, infinitive, pos, S2, O2) ; Inf = clause(V2, infinitive, pos, S2, O2, Js2) )
        ),
        IR = clause(P, present, pos, S, Inf)
    ;   catch(typology_meaning(L, adjective, P), _, fail),
        S2 = S,
        ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ),
        IR = copula(present, pos, S, adj([ap(P, Inf)]))
    ).

%% An infinitive's atom term read back: its verb, the noun phrase it is
%% said of, its object and adjuncts.
lg_inf_ir(L, How, F, V2, S2, O2, [neg|Js2]) :-
    nonvar(F), F = fun(is_not, [F0]), !,
    lg_inf_ir(L, How, F0, V2, S2, O2, Js2).
%% A noun's word first, a noun first in its classes (since 1.170.0), is
%% the noun phrase's head and the rest its adjectives: and(horse(it),
%% trojan(it)) is `to be a trojan horse'.
lg_inf_ir(L, How, F, be, S2, np(N, sg, indef, Ads), []) :-
    nonvar(F), F = fun(and, Fs0), Fs0 = [_, _|_],
    maplist(lg_and_atom_fun, Fs0, Fs), Fs = [F1|Fs1], F1 = fun(_, [A]),
    lg_atom_of_fun(F1, A1), A1 = pred(N, [_]),
    lg_arg_np(L, How, A, S2),
    lg_unary_classes(L, N, S2, [noun|_]),
    lg_atom_ir(L, A1, How, copula(present, pos, _, np(N, sg, indef, []))),
    maplist(lg_comp_adj(L, How, A), Fs1, Ads), !.
lg_inf_ir(L, How, F, be, S2, adj(Ads), []) :-
    nonvar(F), F = fun(and, Fs0), Fs0 = [_, _|_],
    maplist(lg_and_atom_fun, Fs0, Fs), Fs = [fun(_, [A])|_],
    lg_arg_np(L, How, A, S2),
    maplist(lg_comp_adj(L, How, A), Fs, Ads), !.

lg_inf_ir(L, How, F, V2, S2, O2, Js2) :-
    nonvar(F), F = fun(_, _),
    lg_atom_of_fun(F, A2),
    lg_inf_how(How, F, How2),
    lg_inf_peel(A2, A3, Ms),
    (   A3 = pred(V, [A]), catch(typology_meaning(L, verb, V), _, fail)
    ->  lg_arg_np(L, How2, A, S),
        foldl(lg_inf_adjunct(L, How2), Ms, clause(V, present, pos, S, none), IR2)
    ;   lg_atom_ir(L, A2, How2, IR2)
    ),
    (   IR2 = clause(V2, present, pos, S2, O2) -> Js2 = []
    ;   IR2 = clause(V2, present, pos, S2, O2, Js2) -> true
    ;   IR2 = copula(present, pos, S2, O2) -> V2 = be, Js2 = []
    ).

%% An item of and(...) as an atom's term: the reader takes rich(he) for a
%% constant's term (an adjective before a bare noun), the atom's term
%% fun(rich, [const(he)]) here.
lg_and_atom_fun(F, F) :- nonvar(F), F = fun(_, _), !.
lg_and_atom_fun(const(T), fun(A, [const(X)])) :- compound(T), T =.. [A, X].
%% The adjuncts round an infinitive's atom, the innermost first: a verb of
%% one place inside them is the verb (`He tried to find out by
%% indirection.' is to(by(find_out(he), indirection))).
lg_inf_peel(modified(J, A), Core, Ms) :-
    ( J = pp(_, _) ; J = adv(_) ), !,
    lg_inf_peel(A, Core, Ms0),
    append(Ms0, [J], Ms).
lg_inf_peel(A, A, []).

lg_inf_adjunct(L, How, J, IR0, IR) :-
    lg_adjunct_ir(L, How, J, J1),
    lg_ir_adjunct(IR0, J1, IR).

%% An object's complement (since 1.100.0): a verb's third argument, an
%% atom whose first argument is the object, is the copula's predicate it
%% makes of the object, oc(Object, Predicate); an adverb round an
%% adjective's atom grades it (leave(the(accident), she,
%% badly(shaken(she))) is `left her badly shaken').
lg_atom_ir(L, pred(P, [A, B, F]), How, IR) :-
    nonvar(F), F = fun(_, [B2|_]),
    catch(typology_meaning(L, verb, P), _, fail),
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O),
    lg_atom_of_fun(F, A2),
    (   A2 = modified(adv(M), A3), B2 = fun(_, [B3|_]), B3 == B,
        lg_atom_ir(L, A3, How, copula(present, pos, _, adj([Ad]))), atom(Ad)
    ->  Pred = adj([adv(M, Ad)])
    ;   B2 == B,
        lg_atom_ir(L, A2, How, IR2),
        IR2 = copula(present, pos, _, Pred)
    ), !,
    IR = clause(P, present, pos, S, oc(O, Pred)).
%% A complement of several atoms (since 1.103.0): a noun phrase's term as
%% the third argument of a verb of the complement list is the noun phrase,
%% consider(someone, a(satellite), a(necessary(nn(research, step)))) `A
%% satellite was considered a necessary research step.'.
lg_atom_ir(L, pred(P, [A, B, F]), How, IR) :-
    nonvar(F), F = const(C), compound(C),
    catch(typology_meaning(L, verb, P), _, fail),
    catch(ty_verb_of(L, complement, P), _, fail),
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O),
    lg_inf_how(How, F, How2),
    lg_arg_np(L, How2, F, Pred),
    ( Pred = np(_, _, _, _) ; Pred = of(_, _) ; Pred = np_pp(_, _) ), !,
    IR = clause(P, present, pos, S, oc(O, Pred)).
%% Two objects (since 1.117.0): the three arguments of a verb that may
%% take two, the subject and the two objects (give(john, mary, the(book))
%% `John gives Mary the book.'); since 1.174.0 any verb's whose second
%% argument is a personal pronoun's constant, as the reader's chance of
%% two objects reads it (`past(\'e-mail\'(she, i, the(good(news)))).' `She
%% e-mailed me the good news.'). A second object that is a noun's
%% infinitive or clause (since 1.179.0), to(T, Atom) or that(T, Atom), the
%% Cocolog reader's term of two arguments, is its noun phrase: `The plane
%% was given clearance to land.' past(give(someone, the(plane),
%% to(clearance, land(someone)))).
%% A person and a clause (since 1.196.0): a verb's third argument that(Atom)
%% or a question's term, of a verb of ty_verb_list(L, person_clause, _),
%% is io(Person, that(C)) or io(Person, q(C)): past(tell(he, i,
%% that(past(here(she))))) is `He told me that she was here.'
lg_atom_ir(L, pred(P, [A, B, fun(K, [F])]), How, clause(P, present, pos, S, io(IO, X))) :-
    memberchk(K, [that, whether, who, what]), nonvar(F), F = fun(_, _),
    catch(ty_verb_of(L, person_clause, P), _, fail), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, IO),
    lg_that_atom(F, A2),
    (   memberchk(K, [that, whether]) -> lg_inf_how(How, F, How2) ; How2 = sub(K, wh(K)) ),
    lg_atom_ir(L, A2, How2, IR1),
    ( IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, []) ; IR2 = IR1 ),
    (   K == that -> X = that(IR2)
    ;   X = q(IR2), ( K == whether -> true ; lg_q_wh(IR2, K, _) )
    ).
lg_atom_ir(L, pred(P, [A, B, C]), How, IR) :-
    \+ ( nonvar(C), C = fun(K, Ks), \+ ( memberchk(K, [to, that]), Ks = [_, _] ) ),
    (   catch(ty_verb_of(L, two_objects, P), _, fail) -> true
    ;   nonvar(B), B = const(BC), atom(BC), lg_pron_np(BC, _), typology_meaning(L, verb, P)
    ),
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, IO),
    lg_arg_np(L, How, C, DO), !,
    IR = clause(P, present, pos, S, io(IO, DO)).
%% A linking verb's complement (since 1.122.0): a verb's second argument,
%% an atom whose first argument is the subject, is the copula's predicate
%% it makes of the subject, sc(Predicate): become(the(situation),
%% ugly(the(situation))) is `The situation became ugly.'.
%% Of adjectives joined (since 1.141.0): and(F1, ..., Fn).
lg_atom_ir(L, pred(P, [A, F]), How, clause(P, present, pos, S, sc(adj(Ads)))) :-
    nonvar(F), F = fun(and, Fs0), Fs0 = [_, _|_],
    catch(ty_verb_of(L, linking, P), _, fail),
    lg_arg_np(L, How, A, S),
    maplist(lg_and_atom_fun, Fs0, Fs),
    maplist(lg_comp_adj(L, How, A), Fs, Ads), !.
lg_atom_ir(L, pred(P, [A, F]), How, IR) :-
    nonvar(F), F = fun(_, [B2|_]),
    catch(ty_verb_of(L, linking, P), _, fail),
    lg_arg_np(L, How, A, S),
    lg_atom_of_fun(F, A2),
    (   A2 = modified(adv(M), A3), B2 = fun(_, [B3|_]), B3 == A,
        lg_atom_ir(L, A3, How, copula(present, pos, _, adj([Ad]))), atom(Ad)
    ->  Pred = adj([adv(M, Ad)])
    ;   lg_fun_first(F, B4), B4 == A,
        lg_atom_ir(L, A2, How, IR2),
        IR2 = copula(present, pos, _, Pred)
    ), !,
    IR = clause(P, present, pos, S, sc(Pred)).

lg_comp_adj(L, How, A, F, Ad) :-
    F = fun(_, [B|_]), B == A,
    lg_atom_of_fun(F, A2),
    lg_atom_ir(L, A2, How, copula(present, pos, _, adj([Ad]))).

%% The innermost first argument of an atom's term: unaware(someone) inside
%% of(unaware(someone), the(scrutiny)).
lg_fun_first(fun(_, [Y|_]), X) :- ( nonvar(Y), Y = fun(_, _) -> lg_fun_first(Y, X) ; X = Y ).
%% The same thing (since 1.140.0): same(X, the(T)) is `X is the T.', and
%% since 1.179.0 same(X, of(one, P)) `X is P's' (`The book is mine.').
lg_atom_ir(L, pred(same, [A, B]), How, copula(present, pos, S, NP)) :-
    nonvar(B), B = const(C), nonvar(C), ( C = the(_) -> true ; C = of(One, _), One == one ), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, NP).
%% And since 1.166.0 same(X, Name) is `X is Name.'
lg_atom_ir(L, pred(same, [A, B]), How, copula(present, pos, S, NP)) :-
    nonvar(B), B = const(C), atom(C), lg_arg_np(L, How, B, NP), nonvar(NP), NP = name(_), !,
    lg_arg_np(L, How, A, S).
%% And same(X, who) inside who(...) (since 1.160.0): `who X is'.
lg_atom_ir(L, pred(same, [A, B]), How, copula(present, pos, S, NP)) :-
    nonvar(How), How = sub(K, _), nonvar(B), B = const(C), C == K, !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, NP).
lg_atom_ir(L, pred(M, [A, B]), How, copula(present, pos, S, meas(M, NP))) :-
    lg_measure_word(M), !,
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, NP).
lg_atom_ir(L, pred(P, [A, B]), How, IR) :-
    lg_binary_classes(L, P, Cs),
    lg_arg_np(L, How, A, S),
    lg_arg_np(L, How, B, O0),
    (   A == B, lg_refl_of(L, S, R) -> ( O = refl(R) ; O = O0 ) ; O = O0 ),
    (   member(C, Cs),
        lg_binary_shape(C, P, How, S, O, IR)
    ;   Cs == [],
        lg_relation_ir(L, P, How, S, O, IR)
    ).

%% A COMMAND'S ATOM (since 1.189.0, when the copula took the imperative):
%% a copula of adjectives first, then every clause, then any other copula
%% (a noun phrase, a noun of relation's): imperative(bracket(you,
%% a(pl(bookshelf)))) is `Bracket bookshelves.', never `Be bookshelves'
%% bracket.', and imperative(quiet(you)) `Be quiet.'.
lg_command_ir(L, A, How, IR) :-
    member(R, [0, 1, 2]),
    lg_atom_ir(L, A, How, IR),
    lg_command_rank(IR, R).

lg_command_rank(IR, R) :-
    (   nonvar(IR), IR = copula(_, _, _, P)
    ->  ( nonvar(P), P = adj(_) -> R = 0 ; R = 2 )
    ;   R = 1
    ).

%% A predicate of two said as a verb (`John likes Mary.'), an adposition
%% (`The book is on the table.') or (since 1.78.0) a noun of relation
%% (`John is Mary's father.'): the noun first where the word is no
%% adposition and its first sense is a person (class.txt: father, friend,
%% owner) or it is no verb at all (known_verb.txt: source; not salt,
%% form, love), and (since 1.162.0) no verb of the command list no row
%% has (typology_command_verb/2: `Boys who once pulled rickshaws now pedal
%% pedicabs.' came back `Boys are pedicabs' pedals.'), and (since 1.173.0)
%% no verb of lexicon/vi.txt that lexicon/vt.txt does not have (`It is all a
%% matter of degree.' came back `All of it matters degree.'). The sentence
%% is still kept only where it reads back.
lg_binary_classes(L, P, Cs) :-
    (   typology_meaning(L, adposition, P) -> Order = [verb, adposition]
    ;   lg_noun_first2(L, P) -> Order = [noun, verb]
    ;   Order = [verb, noun]
    ),
    findall(C, ( member(C, Order), lg_class_ok(L, P/2, C) ), Cs).

lg_noun_first2(_, P) :- lg_lex(class, P, _), !.
lg_noun_first2(_, P) :- lg_lex(vi, P, _), \+ lg_lex(vt, P, _), !.
lg_noun_first2(L, P) :- \+ lg_lex(known_verb, P, _), \+ typology_command_verb(L, P).

lg_binary_shape(verb, P, _, S, O, clause(P, present, pos, S, O)).
lg_binary_shape(adposition, P, _, S, O, copula(present, pos, S, pp(P, O))).
lg_binary_shape(noun, P, How, S, O, copula(present, pos, S, of(O, np(P, Num, D, [])))) :-
    lg_relation_det(How, Ds), member(D, Ds),
    ( lg_plural_np(S) -> member(Num, [pl, sg]) ; Num = sg ).

%% A noun of relation whose name is its adjectives' and its noun's words
%% joined (since 1.141.0): main_source(X, P) is `X is the main source of
%% P'.
lg_relation_ir(L, P, How, S, O, copula(present, pos, S, of(O, np(N, Num, D, As)))) :-
    atom(P), atomic_list_concat(Parts, '_', P), Parts = [_, _|_],
    append(Ws, [N], Parts), lg_class_ok(L, N/2, noun),
    lg_rel_mods_back(L, Ws, As),
    lg_relation_det(How, Ds), member(D, Ds),
    ( lg_plural_np(S) -> member(Num, [pl, sg]) ; Num = sg ).

lg_rel_mods_back(_, [], []).
lg_rel_mods_back(L, [M, A|Ws], [adv(M, A)|As]) :-
    lg_grade_adverb(M), typology_meaning(L, adjective, A), !,
    lg_rel_mods_back(L, Ws, As).
lg_rel_mods_back(L, [A|Ws], [A|As]) :-
    typology_meaning(L, adjective, A),
    lg_rel_mods_back(L, Ws, As).
lg_rel_mods_back(L, [M|Ws], [n(M)|As]) :-
    \+ typology_meaning(L, adjective, M), typology_meaning(L, noun, M),
    lg_rel_mods_back(L, Ws, As).

%% A noun of relation is definite first (`the father of'), and indefinite
%% first said of a rule's variable (`Every set is a subset of the universal
%% set.').
lg_relation_det(var1(_), [indef, def]) :- !.
lg_relation_det(vmap(_, H), Ds) :- !, lg_relation_det(H, Ds).
lg_relation_det(_, [def, indef]).

lg_ir_polarity(copula(T, _, S, Pr), P, copula(T, P, S, Pr)).
lg_ir_polarity(clause(V, T, _, S, O), P, clause(V, T, P, S, O)).
lg_ir_polarity(clause(V, T, _, S, O, Js), P, clause(V, T, P, S, O, Js)).

lg_ir_tense(copula(_, P, S, Pr), T, copula(T, P, S, Pr)).
lg_ir_tense(excl(C0), T, excl(C)) :- lg_ir_tense(C0, T, C).
lg_ir_tense(clause(V, T0, P, S, O), T, clause(V, T1, P, S, O)) :- lg_ir_voice(T0, T, T1).
lg_ir_tense(clause(V, T0, P, S, O, Js), T, clause(V, T1, P, S, O, Js)) :- lg_ir_voice(T0, T, T1).

%% A passive keeps its voice in the tense it is put in (since 1.148.0).
lg_ir_voice(T0, T, T1) :- ( T0 == pass(present) -> T1 = pass(T) ; T1 = T ).

lg_that_ir(L, How, F, IR2) :-
    lg_that_atom(F, A2),
    lg_inf_how(How, F, How2),
    lg_atom_ir(L, A2, How2, IR1),
    ( IR1 = clause(V, T, Po, S1, O) -> IR2 = clause(V, T, Po, S1, O, []) ; IR2 = IR1 ).

%% An infinitive of purpose (since 1.96.0): to(Atom, Atom2), Atom2 said of
%% the clause's subject.
lg_adjunct_ir(L, How, pp(to, F), Inf) :-
    nonvar(F), F = fun(_, _),
    lg_inf_ir(L, How, F, V2, _, O2, Js2), !,
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).
%% The reader takes and(...) after to(Atom, ...) for joined noun phrases'
%% constant; of atoms (since 1.170.0) it is the infinitive's and(...).
lg_adjunct_ir(L, How, pp(to, const(T)), Inf) :-
    compound(T), T =.. [and, _, _|_], lg_in_atom_term(T, F),
    lg_adjunct_ir(L, How, pp(to, F), Inf), !.
lg_adjunct_ir(L, How, pp(at_time, T), time(NP)) :- !, lg_arg_np(L, How, T, NP).
lg_adjunct_ir(L, How, pp(M, T), meas(M, NP)) :- lg_measure_adverb(M), !, lg_arg_np(L, How, T, NP).
lg_adjunct_ir(L, How, pp(P, T), pp(P, NP)) :- lg_arg_np(L, How, T, NP).
lg_adjunct_ir(_, _, adv(M), adv(M)).

%% An adjunct after a clause's others; a copula takes none, but an
%% adjective's atom inside an adposition phrase is the adjective's phrase
%% (since 1.88.0: `The movie is unsuitable for children.').
lg_ir_adjunct(clause(V, T, P, S, O), J, clause(V, T, P, S, O, [J])).
%% A grade round a denied copula's adjective (since 1.168.0) grades the
%% denial: often(is_not(hungry(the(dog)))) is `The dog is often not
%% hungry.'
lg_ir_adjunct(copula(T, neg, S, adj([A])), adv(M), copula(T, pos, S, adj([adv(M, adv(D, A))]))) :-
    atom(A), lg_grade_adverb(M), catch(once(ty_adjective_of(english, denial, D)), _, fail), !.
lg_ir_adjunct(copula(T, P, S, adj([A])), pp(Pr, NP), copula(T, P, S, adj([ap(A, pp(Pr, NP))]))) :-
    lg_graded_adj(A).
lg_ir_adjunct(copula(T, P, S, adj([A])), adv(M), copula(T, P, S, adj([adv(M, A)]))) :-
    lg_graded_adj(A), lg_grade_adverb(M).
%% Round an adjective the article stands before (since 1.163.0), any
%% adverb, a phrase adverb's too: as_ever(same(X)) is `X is as ever the
%% same.'
lg_ir_adjunct(copula(T, P, S, adj([A])), adv(M), copula(T, P, S, adj([adv(M, A)]))) :-
    atom(A), atom(M), \+ lg_grade_adverb(M),
    catch(ty_adjective_list(english, definite, Bs), _, fail), memberchk(A, Bs).
%% Round an adjective and its clause (since 1.163.0): so(dirty(X, that(...)))
%% is `X is so dirty that ...'.
lg_ir_adjunct(copula(T, P, S, adj([ap(A, that(C))])), adv(M), copula(T, P, S, adj([ap(adv(M, A), that(C))]))) :-
    atom(A), ( lg_grade_adverb(M) -> true ; catch(ty_adjective_list(english, result, Gs), _, fail), memberchk(M, Gs) ).
%% Round an adjective and its question after it (since 1.202.0):
%% more_than(dubitable(whether(...))) is `It is more than dubitable whether
%% ...'.
lg_ir_adjunct(copula(T, P, S, adj([ap(A, q(C))])), adv(M), copula(T, P, S, adj([ap(adv(M, A), q(C))]))) :-
    atom(A), lg_grade_adverb(M).
%% An adverb whose word is an adjective's (since 1.157.0) stands before the
%% copula's adjectives: pretty(good(he)) is `He is pretty good.' A word of
%% the grammar's (ty_closed/2: just, only, still) round a word that is a
%% noun's too stands before the copula's noun phrase, as through 1.156.0:
%% just(blind(the(...))) is `... was just a blind.'
lg_ir_adjunct(copula(T, P, S, adj([A])), adv(M), copula(T, P, S, adv(M, adj([A])))) :-
    lg_graded_adj(A), atom(M),
    catch(typology_meaning(english, adjective, M), _, fail),
    catch(typology_meaning(english, adverb, M), _, fail),
    \+ ( catch(ty_closed(english, Ws), _, fail), memberchk(M, Ws),
         catch(typology_meaning(english, noun, A), _, fail) ).
%% Round a comparative with `than' (since 1.151.0): the grade before it,
%% `much larger than the female'.
lg_ir_adjunct(copula(T, P, S, adj([ap(A, pp(than, O))])), adv(M), copula(T, P, S, adj([ap(adv(M, A), pp(than, O))]))) :-
    nonvar(A), A = adv(_, A1), atom(A1), lg_grade_adverb(M).
%% Round an equative (since 1.197.0): its grade before it, `every bit as
%% mean as she'.
lg_ir_adjunct(copula(T, P, S, adj([ap(A, pp(Q, O))])), adv(M), copula(T, P, S, adj([ap(adv(M, A), pp(Q, O))]))) :-
    nonvar(A), A = adv(Q, A1), atom(A1), lg_eqv_grade(M).
%% Round a copula's noun phrase (since 1.144.0): the adverb before it.
lg_ir_adjunct(copula(T, P, S, NP), adv(M), copula(T, P, S, adv(M, NP))) :-
    nonvar(NP), ( NP = np(_, _, _, _) ; NP = of(_, _) ; NP = np_pp(_, _) ; NP = pp(_, _) ), !.
%% Round an adjective and its infinitive (since 1.138.0): the adverb grades
%% the adjective, `too heartsick to fight back'.
lg_ir_adjunct(copula(T, P, S, adj([ap(A, Inf)])), adv(M), copula(T, P, S, adj([ap(adv(M, A), Inf)]))) :-
    atom(A), lg_inf_parts(Inf, _, _, _), lg_grade_adverb(M).
lg_ir_adjunct(clause(V, T, P, S, O, Js), J, clause(V, T, P, S, O, Js1)) :- lg_add_adjunct(Js, J, Js1).

%% Two adverbs side by side are joined (`slowly and quietly') where each
%% is a word of -ly, the joined pair first; any other two are each their
%% own first (since 1.153.0: `She arrived late as usual.', `He ran quickly
%% again.'), as the reading back keeps the first IR that reads as the items.
lg_add_adjunct(Js, adv(M), Js1) :-
    append(Init, [adv(M0)], Js), !,
    ( M0 = and(Ms0) -> append(Ms0, [M], Ms) ; Ms = [M0, M] ),
    append(Init, [adv(and(Ms))], Joined),
    append(Js, [adv(M)], Apart),
    (   maplist(lg_ly_adverb, Ms) -> member(Js1, [Joined, Apart]) ; member(Js1, [Apart, Joined]) ).
lg_add_adjunct(Js, J, Js1) :- append(Js, [J], Js1).

lg_ly_adverb(M) :- atom(M), sub_atom(M, _, 2, 0, ly), \+ sub_atom(M, _, _, _, '_').

lg_unary_ir(_, P, S, copula(present, pos, S, adj([or(Bs)]))) :- lg_or_parts(P, Bs), !.
%% A name of a noun and its adjectives joined (since 1.173.0): good_swimmer
%% is `a good swimmer', plaster_saint `a plaster saint'.
lg_unary_ir(L, P, S, copula(present, pos, S, np(N, Num, indef, As))) :-
    atom(P), atomic_list_concat(Parts, '_', P), Parts = [_, _|_],
    append(Ws, [N], Parts), lg_class_ok(L, N/1, noun),
    maplist(lg_joined_back(L), Ws, As),
    ( lg_plural_np(S) -> Num = pl ; Num = sg ).
lg_unary_ir(L, P, S, IR) :-
    lg_unary_classes(L, P, S, Cs),
    member(C, Cs),
    lg_unary_shape(C, P, S, IR).

lg_joined_back(L, W, A) :- ( typology_meaning(L, adjective, W) -> A = W ; typology_meaning(L, noun, W) -> A = n(W) ).

lg_unary_shape(adjective, P, S, copula(present, pos, S, adj([P]))).
lg_unary_shape(noun, P, S, copula(present, pos, S, np(P, Num, indef, []))) :-
    ( lg_plural_np(S) -> member(Num, [pl, sg]) ; member(Num, [sg, pl]) ).
%% A noun of no article (since 1.203.0), tried after the article's: what
%% `It is a hell on earth.' does not read back as, `It is hell on earth.'
%% may, a phrase noun's (typology_phrase_word/3) the first.
lg_unary_shape(noun, P, S, copula(present, pos, S, np(P, sg, mass, []))) :-
    \+ lg_plural_np(S).
lg_unary_shape(verb, P, S, clause(P, present, pos, S, none)).

%% A noun phrase of a group: a noun's plural, a plural pronoun, a joined
%% pair; its noun predicate is a plural first (`The dogs are animals.').
lg_plural_np(NP) :- nonvar(NP), ( NP = np(_, pl, _, _) ; NP = pron(_, pl, _) ; NP = of(_, np(_, pl, _, _)) ; NP = and(_) ), !.

%% THE ORDER OF THE CLASSES of a word said of one thing S, from WordNet's
%% lists in lexicon/: an adjective of the 3 000 commonest (adj.txt: human,
%% mortal, wise; not animal, student) first. Then, where S is a person or
%% an animal, a noun whose first sense is a person, an animal or a thing
%% (class.txt, noun.txt: `Rex is a dog.', `Tweety is a bird.') before a
%% verb, and any other noun after it (`John works.', `Rex barks.': vi.txt
%% stops at 1 200 verbs and has no `bark'). Where S is none, a verb that
%% takes no object (vi.txt) and a noun the commoner first, by their ranks
%% in known_noun.txt and vi.txt (`Every bird flies.', `A novel is a
%% book.'), and any other noun first. Then any adjective. The sentence is
%% still kept only where it reads back.
lg_unary_classes(L, P, S, Cs) :-
    (   lg_lex(adj, P, _) -> Cs1 = [adjective] ; Cs1 = [] ),
    (   lg_animate_np(L, S)
    ->  (   ( lg_lex(class, P, _) ; lg_lex(noun, P, _) ; typology_meaning(L, animate, P) )
        ->  Cs2 = [noun, verb]
        ;   Cs2 = [verb, noun]
        )
    ;   lg_lex(vi, P, Rv)
    ->  (   lg_lex(known_noun, P, Rn), Rn < Rv -> Cs2 = [noun, verb] ; Cs2 = [verb, noun] )
    ;   Cs2 = [noun, verb]
    ),
    append([Cs1, Cs2, [adjective]], Cs3),
    findall(C, ( member(C, Cs3), lg_class_ok(L, P/1, C) ), Cs4),
    list_to_set(Cs4, Cs).

%% A noun phrase of a person or an animal: a name a row says so, or no row
%% has (a name with no row is a person's); a noun of one; someone, who, a
%% pronoun of a person.
lg_animate_np(L, name(W)) :- !, ( typology_meaning(L, animate, W) -> true ; \+ typology_meaning(L, name, W) ).
lg_animate_np(L, np(N, _, _, _)) :- !, typology_meaning(L, animate, N).
lg_animate_np(_, qp(_, person)) :- !.
lg_animate_np(_, wh(who)) :- !.
lg_animate_np(_, pron(_, pl, _)) :- !.
lg_animate_np(_, pron(_, sg, G)) :- G \== n.

%% A word's place in a list of lexicon/ (adj, vi, known_noun, class, noun), the
%% commonest first; each list is read once.
lg_lex(File, W, R) :-
    (   nb_current('$lg_lex', Read), memberchk(File, Read) -> true
    ;   (   atomic_list_concat(['lexicon/', File, '.txt'], Rel),
            catch(absolute_file_name(library(reasoning/Rel), F, [access(read)]), _, fail)
        ->  read_file_to_codes(F, Codes), atom_codes(Text, Codes),
            atomic_list_concat(Ws, '\n', Text),
            foldl(lg_lex_row(File), Ws, 1, _)
        ;   true
        ),
        ( nb_current('$lg_lex', R0) -> true ; R0 = [] ),
        nb_setval('$lg_lex', [File|R0])
    ),
    '$lg_lex'(File, W, R), !.

lg_lex_row(_, '', N, N) :- !.
lg_lex_row(File, W, N0, N) :- assertz('$lg_lex'(File, W, N0)), N is N0 + 1.

lg_arg_np(L, How, fun(of, [T, P]), of(PNP, np(N, Num, def, As))) :- !,
    lg_fun_shape(T, S),
    lg_np_of_term(L, S, N, Num, As),
    lg_arg_np(L, How, P, PNP).
%% A clause's term where a noun phrase stands (since 1.164.0): cl(Clause),
%% `than we expected'.
lg_arg_np(L, How, fun(that, [F]), cl(IR)) :- !, lg_that_ir(L, How, F, IR).
lg_arg_np(L, How, fun(to, [F]), C) :-
    nonvar(F), F = fun(_, _),
    lg_inf_ir(L, How, F, V2, S2, O2, Js2), !,
    ( Js2 == [] -> C = clause(V2, infinitive, pos, S2, O2) ; C = clause(V2, infinitive, pos, S2, O2, Js2) ).
lg_arg_np(L, inds(Is, How), T, NP) :- !,
    (   T = const(C), nonvar(C), ( memberchk(C, Is) -> true ; member(I, Is), lg_names_in(I, C) )
    ->  lg_const_np(L, Is, C, NP)
    ;   lg_arg_np(L, How, T, NP)
    ).
lg_arg_np(L, vmap(Map, How), T, NP) :- !,
    ( T = var(K), memberchk(K-NP0, Map) -> NP = NP0 ; lg_arg_np(L, How, T, NP) ).
lg_arg_np(L, map(Cs), const(C), NP) :- !, lg_const_np(L, Cs, C, NP).
lg_arg_np(_, sub(C, NP), const(C1), NP) :- C1 == C, !.
lg_arg_np(L, sub(C, NP), const(C1), NP1) :- !, lg_const_np(L, [sub(C, NP)], C1, NP1).
lg_arg_np(L, var1(NP0), var(1), NP) :- !, lg_every_count(L, NP0, NP).
lg_arg_np(_, wh, var(_), wh(W)) :- !, member(W, [who, what]).
lg_arg_np(_, every, var(_), qp(every, K)) :- !, member(K, [thing, person]).
lg_arg_np(_, no, var(_), qp(no, K)) :- !, member(K, [person, thing]).
lg_arg_np(L, _, const(C), NP) :- lg_const_np(L, [], C, NP).
%% A noun phrase of `every' whose first adjective is a number of a plural
%% (since 1.198.0) is said in the plural: `meet(they, A) :- year(A),
%% four(A).' is `They meet every four years.'.
lg_every_count(L, NP0, NP) :-
    (   nonvar(NP0), NP0 = np(N, sg, every, [C|As]), atom(C), '$ty_count_word'(L, _, C, pl)
    ->  NP = np(N, pl, every, [C|As])
    ;   NP = NP0
    ).
%% `Every' with a number is said of no rule's subject (since 1.198.0):
%% `fish(X), many(X)' is no `every many fish', nor `lady(X), two(X)'
%% `every two ladies'; the rule is said with its if clause, as before.
lg_every_count_subject(IR) :-
    lg_subject(IR, S), nonvar(S), S = np(_, pl, every, _).
%% A term the Cocolog reader made of a constant with an atom's term inside
%% (since 1.164.0: the(that(attitude, past(fun(work))))) is that constant.
lg_arg_np(L, _, fun(F, As), NP) :-
    F \== that, lg_fun_shape(fun(F, As), C), ground(C), lg_const_np(L, [], C, NP).

%% A shape read from the compound term a variable in it makes (lg_fix/2):
%% fun(pl, [const(hand)]) is pl(hand).
lg_fun_shape(const(X), X) :- !.
lg_fun_shape(fun(F, As), T) :- maplist(lg_fun_shape, As, Xs), T =.. [F|Xs].

%% A constant's noun phrase: a pronoun's, something, someone; the(T) a
%% definite noun phrase, of(T, P) a possessed, each read from its term (no
%% spelling taken apart since 1.76.0); a name a row has; a bare noun; a
%% name no row has.
lg_const_np(_, Cs, C, NP) :- member(sub(C1, NP0), Cs), C1 == C, !, NP = NP0.
lg_const_np(_, _, C, P) :- atom(C), lg_pron_np(C, P).
lg_const_np(L, _, M, recip(M)) :- atom(M), catch(( ty_reciprocal(L, Ws), atomic_list_concat(Ws, '_', M) ), _, fail), !.
lg_const_np(_, _, something, qp(some, thing)).
lg_const_np(_, _, this, qp(this, thing)).
lg_const_np(_, _, that, qp(that, thing)).
lg_const_np(_, _, these, qp(these, thing)).
lg_const_np(_, _, those, qp(those, thing)).
lg_const_np(_, _, much, qp(much, thing)).
lg_const_np(_, _, someone, qp(some, person)).
lg_const_np(_, _, C, qp(every, K)) :- lg_every_const(K, C).
lg_const_np(_, _, C, qp(some, K)) :- atom(C), lg_numbered(C, W), memberchk(W-K, [something-thing, someone-person]), !.
lg_const_np(L, _, the(group(T)), group(A)) :- !,
    (   atom(T) -> A = T, typology_meaning(L, adjective, A)
    ;   compound(T), T =.. [and|As], As = [_, _|_], forall(member(A1, As), ( atom(A1), typology_meaning(L, adjective, A1) )),
        A = and(As)
    ).
lg_const_np(L, _, the(T), np_pp(np(N, Num, def, As), Inf)) :-
    nonvar(T), T = to(T0, X), lg_inf_term(L, X, Inf), !,
    lg_np_of_term(L, T0, N, Num, As).
%% A noun and its clause (since 1.164.0): the(that(T, Atom)) is `the T
%% that S'.
lg_const_np(L, _, the(T), np_pp(np(N, Num, def, As), that(IR))) :-
    nonvar(T), T = that(T0, X), lg_that_term_ir(L, X, IR), !,
    lg_np_of_term(L, T0, N, Num, As).
lg_const_np(L, Cs, the(T), np_pp(np(N, Num, def, As), pp(P, XNP))) :-
    lg_pp_term(T), T =.. [P, T0, X], typology_meaning(L, adposition, P), !,
    lg_np_of_term(L, T0, N, Num, As),
    lg_const_np(L, Cs, X, XNP).
lg_const_np(L, Cs, the(T), np_pp(np(N, Num, def, As), adv(M, pp(P, XNP)))) :-
    lg_ppadv_term(L, T, M, P, T0, X), !,
    lg_np_of_term(L, T0, N, Num, As),
    lg_const_np(L, Cs, X, XNP).
lg_const_np(L, Cs, the(T), np(N, Num, def, As)) :- !, lg_np_of_term(L, Cs, T, N, Num, As).
lg_const_np(L, Cs, DT, np_pp(np(N, Num, D, As), pp(P, XNP))) :-
    compound(DT), DT =.. [D, T], memberchk(D, [this, that]),
    lg_pp_term(T), T =.. [P, T0, X], typology_meaning(L, adposition, P),
    lg_np_of_term(L, T0, N, Num, As),
    lg_const_np(L, Cs, X, XNP), !.
lg_const_np(L, Cs, DT, NP) :-
    compound(DT), DT =.. [D, T], memberchk(D, [this, that]), !,
    (   nonvar(T), T = of(T0, P), lg_poss_term(P)
    ->  lg_np_of_term(L, T0, N, Num, As), NP = of(PNP, np(N, Num, D, As)), lg_const_np(L, Cs, P, PNP)
    ;   lg_np_of_term(L, Cs, T, N, Num, As), NP = np(N, Num, D, As)
    ).
lg_const_np(L, Cs, a(S), NP) :- !, memberchk(a(S), Cs), lg_indef_np(L, Cs, S, NP).
lg_const_np(L, Cs, a(S, K), NP) :- integer(K), !, memberchk(a(S, K), Cs), lg_indef_np(L, Cs, S, NP).
%% `All' before a singular noun of time (since 1.140.0): all(day) is `all
%% day'.
%% All of a pronoun (since 1.172.0): all(they) is `all of them'.
lg_const_np(_, _, all(P), part(all, NP)) :- atom(P), lg_pron_np(P, NP0), !, NP = NP0.
lg_const_np(L, _, all(T), np(N, sg, all, As)) :-
    nonvar(T), \+ ( compound(T), functor(T, F, _), memberchk(F, [the, this, that, of, a]) ),
    lg_np_of_term(L, T, N, sg, As), !.
%% A plural one (since 1.148.0) is `all' before the plural: all(pl(document))
%% is `all documents'.
lg_const_np(L, _, all(T), np(N, pl, all, As)) :-
    nonvar(T), T = pl(_), lg_np_of_term(L, T, N, pl, As), !.
lg_const_np(L, Cs, all(T), all(NP)) :- nonvar(T), compound(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, only(T), only(NP)) :- nonvar(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, such(T), such(NP)) :- nonvar(T), lg_const_np(L, Cs, T, NP), nonvar(NP), NP = np(_, sg, mass, _), !.
lg_const_np(L, Cs, even(T), even(NP)) :- nonvar(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, more_than(T), more_than(NP)) :- nonvar(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, less_than(T), less_than(NP)) :- nonvar(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, half(T), half(NP)) :- nonvar(T), !, lg_const_np(L, Cs, T, NP).
lg_const_np(L, Cs, T, part(Q, NP)) :- compound(T), T =.. [F, X], lg_part_fun(Q, F), !, lg_const_np(L, Cs, X, NP).
lg_const_np(L, _, to(X), Inf) :- nonvar(X), lg_inf_term(L, X, Inf0), !,
    lg_inf_parts(Inf0, V, O, Js), ( Js == [] -> Inf = inf(V, O) ; Inf = inf(V, O, Js) ).
lg_const_np(L, _, ing(X), ger(V, O, Js)) :- nonvar(X), lg_inf_term(L, X, Inf), !, lg_inf_parts(Inf, V0, O0, Js0),
    (   O0 == qp(some, person) -> V = pass(V0), O = none, Js = Js0
    ;   O0 == none, append(B, [J|A], Js0), nonvar(J), J = pp(P, Q), Q == qp(some, person)
    ->  V = pass(V0), O = none, append(B, [pp(P, strand)|A], Js)
    ;   V = V0, O = O0, Js = Js0
    ).
lg_const_np(L, Cs, T, NP) :-
    compound(T), T =.. [J|Ts], ( memberchk(J, [and, or]) -> Ts = [_, _|_] ; J == rather, Ts = [_, _] ), !,
    (   J == or -> maplist(lg_or_item_np(L, Cs), Ts, NPs) ; maplist(lg_const_np(L, Cs), Ts, NPs) ),
    NP =.. [J, NPs].

%% A possessor someone is the person no words name (since 1.115.0):
%% of(breath, someone) is `one's breath'.
lg_const_np(L, Cs, of(T, P), of(PNP, of(Pr, np(N, Num, def, As)))) :-
    nonvar(T), T = of(T0, P0), atom(P0), lg_pron_np(P0, Pr), !,
    lg_np_of_term(L, T0, N, Num, As),
    ( P == someone -> PNP = pron(3, sg, zero) ; lg_const_np(L, Cs, P, PNP) ).
%% A possessor a noun phrase or a name names (since 1.146.0): of(of(heritage,
%% the(world)), knowledge) is `the world's heritage of knowledge'.
lg_const_np(L, Cs, of(T, P), of(PNP, of(GNP, np(N, Num, def, As)))) :-
    nonvar(T), T = of(T0, P0), lg_poss_term(P0), lg_np_of_term(L, T0, N, Num, As), !,
    lg_const_np(L, Cs, P0, GNP),
    ( P == someone -> PNP = pron(3, sg, zero) ; lg_const_np(L, Cs, P, PNP) ).
lg_const_np(L, Cs, of(T, P), of(PNP, np(N, Num, def, As))) :- !,
    lg_np_of_term(L, T, N, Num, As),
    ( P == someone -> PNP = pron(3, sg, zero) ; lg_const_np(L, Cs, P, PNP) ).
lg_const_np(L, Cs, C, np_pp(HNP, adv(M, pp(P, XNP)))) :-
    lg_ppadv_term(L, C, M, P, T0, X), !,
    lg_const_np(L, Cs, T0, HNP),
    lg_const_np(L, Cs, X, XNP).
lg_const_np(L, Cs, C, np_pp(HNP, Inf)) :-
    nonvar(C), C = to(T0, X), lg_inf_term(L, X, Inf), !,
    lg_const_np(L, Cs, T0, HNP).
lg_const_np(L, Cs, C, np_pp(HNP, pp(P, XNP))) :-
    lg_pp_term(C), C =.. [P, T0, X], typology_meaning(L, adposition, P), !,
    lg_const_np(L, Cs, T0, HNP),
    lg_const_np(L, Cs, X, XNP).
lg_const_np(L, _, C, name(W)) :- atom(C), lg_name_written(C, W), typology_meaning(L, name, W).
lg_const_np(L, _, T, adjs(As, name(W))) :-
    compound(T), lg_adjname_term(L, T, As, C), lg_name_written(C, W),
    ( typology_meaning(L, name, W) -> true ; \+ typology_meaning(L, noun, C) ), !.
lg_const_np(L, Cs, C, np(N, sg, mass, As)) :- lg_np_of_term(L, Cs, C, N, sg, As).
lg_const_np(L, _, C, name(W)) :- atom(C), lg_name_written(C, W), \+ typology_meaning(L, name, W).

%% An item of `or' that is a(Shape) with no fact (since 1.172.0) is its
%% indefinite noun phrase.
lg_or_item_np(L, Cs, X, NP) :-
    (   nonvar(X), X = a(S), \+ memberchk(a(S), Cs) -> lg_indef_np(L, Cs, S, NP)
    ;   lg_const_np(L, Cs, X, NP)
    ).

%% An individual's noun phrase, from its shape (since 1.77.0): a(pl(book))
%% `books', a(of(book, a(pl(stamp)))) `a book of stamps'. Only the
%% individuals a group brings in (Cs) are said so.
lg_indef_np(L, Cs, S, np_pp(HNP, Inf)) :-
    nonvar(S), S = to(T0, X), lg_inf_term(L, X, Inf), !,
    lg_indef_np(L, Cs, T0, HNP).
lg_indef_np(L, Cs, S, np_pp(HNP, that(IR))) :-
    nonvar(S), S = that(T0, X), lg_that_term_ir(L, X, IR), !,
    lg_indef_np(L, Cs, T0, HNP).
%% `Than' and a clause after a noun (since 1.168.0): than(T, that(Atom)) is
%% `T than S' (`They gave him more money than he deserved.').
lg_indef_np(L, Cs, S, np_pp(HNP, pp(than, cl(IR)))) :-
    nonvar(S), S = than(T0, X), nonvar(X), X = that(A), lg_that_term_ir(L, A, IR), !,
    lg_indef_np(L, Cs, T0, HNP).
lg_indef_np(L, Cs, S, np_pp(HNP, pp(P, XNP))) :-
    lg_pp_term(S), S =.. [P, T0, X], typology_meaning(L, adposition, P), !,
    lg_indef_np(L, Cs, T0, HNP),
    lg_const_np(L, Cs, X, XNP).
lg_indef_np(L, Cs, S, np_pp(HNP, adv(M, pp(P, XNP)))) :-
    lg_ppadv_term(L, S, M, P, T0, X), !,
    lg_indef_np(L, Cs, T0, HNP),
    lg_const_np(L, Cs, X, XNP).

lg_indef_np(L, Cs, of(T, P), of(PNP, NP)) :- !,
    lg_np_of_term(L, T, N, Num, As),
    lg_count_back(np(N, Num, indef, As), NP),
    lg_const_np(L, Cs, P, PNP).
lg_indef_np(L, Cs, T, NP) :-
    lg_np_of_term(L, Cs, T, N, Num, As),
    lg_count_back(np(N, Num, indef, As), NP).

lg_that_term_ir(L, X, IR) :-
    compound(X), lg_that_shaped(X),
    lg_in_that_term(X, F),
    lg_that_ir(L, map([]), F, IR).

%% An adverb round an adposition phrase's term (since 1.161.0).
lg_ppadv_term(L, C, M, P, T0, X) :-
    compound(C), C =.. [M, C1], atom(M), typology_meaning(L, adverb, M),
    lg_pp_term(C1), C1 =.. [P, T0, X], typology_meaning(L, adposition, P).

%% A noun's infinitive in a term (since 1.96.0): an atom of a verb said of
%% someone, inf(Verb, Object[, Adjuncts]).
lg_inf_term(L, X, Inf) :-
    compound(X), lg_inf_shape(X),
    lg_in_atom_term(X, F),
    lg_inf_ir(L, every, F, V2, S2, O2, Js2),
    S2 == qp(some, person),
    ( Js2 == [] -> Inf = inf(V2, O2) ; Inf = inf(V2, O2, Js2) ).

%% A pronoun's constant written as the pronoun.
lg_pron_np(i, pron(1, sg, _)).
lg_pron_np(we, pron(1, pl, _)).
lg_pron_np(you, pron(2, sg, _)).
lg_pron_np(you, pron(2, pl, _)).
lg_pron_np(he, pron(3, sg, m)).
lg_pron_np(she, pron(3, sg, f)).
lg_pron_np(it, pron(3, sg, n)).
lg_pron_np(they, pron(3, pl, _)).

%% A noun phrase's term read back: its number, noun and adjectives, each
%% a word of its class.
lg_np_of_term(L, pl(T), N, pl, As) :- !, lg_np_of_term(L, T, N, sg, As).
lg_np_of_term(L, T, N, sg, As) :-
    lg_np_parts(T, N, As),
    ( typology_meaning(L, noun, N) -> true ; typology_ing_noun(L, N) -> true ; typology_wn_noun(L, N) -> true ; typology_phrase_word(L, noun, N) ),
    forall(member(A, As), lg_np_item_ok(L, A)).

%% With the individuals a group brings in (Cs), an adjective's adposition
%% phrase's term read as its noun phrase (since 1.91.0: ap(A, pp(Prep,
%% NP))).
lg_np_of_term(L, Cs, T, N, Num, As) :-
    lg_np_of_term(L, T, N, Num, As0),
    lg_ir_aps(L, Cs, As0, As).

lg_ir_aps(_, _, [], []).
lg_ir_aps(L, Cs, [X|Xs], [Y|Ys]) :-
    (   nonvar(X), X = ap(A, P, _, R)
    ->  lg_const_np(L, Cs, R, NP), Y = ap(A, pp(P, NP))
    ;   Y = X
    ),
    lg_ir_aps(L, Cs, Xs, Ys).

lg_np_item_ok(L, n(M)) :- !, ( typology_meaning(L, noun, M) -> true ; lg_name_mod(L, M) ).
lg_np_item_ok(L, or(Bs)) :- !, is_list(Bs), forall(member(B, Bs), typology_meaning(L, adjective, B)).
lg_np_item_ok(L, ap(A, P, _, _)) :- !, typology_meaning(L, adjective, A), typology_meaning(L, adposition, P).
lg_np_item_ok(L, adv(M, A)) :- !, typology_meaning(L, adverb, M), ( nonvar(A), A = adv(_, _) -> lg_np_item_ok(L, A) ; lg_np_adjective(L, A) ).
lg_np_item_ok(L, A) :- lg_np_adjective(L, A).
lg_np_item_ok(_, A) :- atom(A), lg_back_det(A).

%% A name before a noun (since 1.170.0): nn('TV', series), a word of a
%% capital no lexicon has.
lg_name_mod(L, M) :- atom(M), catch(ty_name_mod(L, M), _, fail).

%% An adjective of a noun phrase: one the template has, or (since 1.149.0)
%% a verb's participle or form in -ing that the participle adjective's
%% chance reads (typology_part_adjective/2: the(transplanted(liver))).
lg_np_adjective(L, A) :-
    (   typology_meaning(L, adjective, A) -> true
    ;   typology_part_adjective(L, A) -> true
    ;   typology_phrase_word(L, adjective, A)
    ).

%% An adverb that grades an adjective in a term: an adverb's word that is
%% no adjective's (`incurably', `very'); one that is (`pretty') is the
%% adjective level 1 reads first.
%% A comparative's name (since 1.120.0): the English template's word of one
%% word (taller, better), else the adverb's and the adjective's joined
%% (more_approachable); and back, of each row (since 1.166.0 the
%% superlative's too: tallest, most_unattractive).
lg_cmp_name(M, A, N) :-
    atom(M), atom(A),
    catch(once(ty_comparative(english, M, _, _)), _, fail),
    (   catch(ty_cmp_word(english, M, A, W), _, fail) -> N = W
    ;   atomic_list_concat([M, A], '_', N)
    ).

%% ADJECTIVES JOINED BY `OR' (since 1.146.0) are one predicate, named by
%% their words joined by `_or_' (`A feudal or ritualistic society.'
%% society(a(feudal_or_ritualistic(society))),
%% feudal_or_ritualistic(a(feudal_or_ritualistic(society))); `The dog is
%% big or small.' big_or_small(the(dog))); and back, where each part of the
%% name is an adjective's.
lg_or_name(Bs, N) :-
    is_list(Bs), Bs = [_, _|_], forall(member(B, Bs), atom(B)), atomic_list_concat(Bs, '_or_', N).

lg_or_parts(A, Bs) :-
    atom(A), sub_atom(A, _, _, _, '_or_'), atomic_list_concat(Bs, '_or_', A), Bs = [_, _|_],
    forall(member(B, Bs), ( B \== '', catch(typology_meaning(english, adjective, B), _, fail) )).

%% A part's function (since 1.145.0): the English template's partitive
%% Q, and `_of' (one_of, much_of); and back.
lg_part_fun(Q, F) :-
    (   atom(Q)
    ->  catch(once(ty_partitive(english, Q, _, _)), _, fail), Q \== all, atom_concat(Q, '_of', F)
    ;   atom(F), atom_concat(Q, '_of', F), Q \== '', catch(once(ty_partitive(english, Q, _, _)), _, fail), Q \== all
    ).

%% An equative's name (since 1.145.0): its adverb's word and the
%% adjective's, joined (as_tall); and back.
lg_eqv_name(M, A, N) :-
    atom(M), atom(A),
    catch(once(ty_equative(english, _, M)), _, fail),
    atomic_list_concat([M, A], '_', N).

%% An adverb that grades an equative (since 1.197.0).
lg_eqv_grade(G) :- catch(ty_adjective_of(english, equative_grade, G), _, fail).

lg_eqv_meaning(N, M, A) :-
    atom(N),
    catch(once(ty_equative(english, _, M)), _, fail),
    atom_concat(M, '_', Pre), atom_concat(Pre, A, N), A \== '',
    catch(typology_meaning(english, adjective, A), _, fail).

lg_cmp_meaning(N, M, A) :-
    atom(N),
    catch(ty_comparative(english, M, _, _), _, fail),
    (   catch(ty_cmp_word(english, M, A, N), _, fail) -> true
    ;   atomic_list_concat([M, A], '_', N),
        catch(typology_meaning(english, adjective, A), _, fail),
        \+ catch(ty_cmp_word(english, M, A, _), _, fail)
    ).

%% A phrase word's adverb (since 1.153.0) may stand round an adverb that is
%% an adjective's word too: of_course(late(arrive(she))), `She arrived late
%% of course.'
lg_pw_adverb(M) :- catch(typology_phrase_word(english, adverb, M), _, fail).

%% A word of the comparative's denial (since 1.169.0: `no', the template's
%% ty_adjective_list(L, comparative_denial, Words)) stands round a term as
%% a grade does: a(no(less(skillful(composer)))).
lg_cmp_denial(G) :- catch(ty_adjective_of(english, comparative_denial, G), _, fail).

lg_grade_adverb(M) :- atom(M), lg_cmp_denial(M), !.
%% A grading run (since 1.202.0: the template's ty_adjective_list(L,
%% grade_adverb, List), `more than', `far from') grades as an adverb does:
%% more_than(dubitable(it)).
lg_grade_adverb(M) :- atom(M), catch(( ty_adjective_list(english, grade_adverb, Gs), memberchk(M, Gs) ), _, fail), !.
lg_grade_adverb(M) :-
    atom(M),
    catch(typology_meaning(english, adverb, M), _, fail),
    (   \+ catch(typology_meaning(english, adjective, M), _, fail) -> true
    ;   catch(ty_adjective_of(english, grading, M), _, fail) -> true
    ;   catch(ty_adjective_of(english, after_grade, M), _, fail)
    ).

%% An adverb that is an adjective's word too (since 1.157.0) stands round
%% a copula's adjective said of a pronoun or a determined term:
%% pretty(tall(he)) is `He is pretty tall.', first(angry(he)) `First he
%% was angry.'. Round an adjective of a bare noun it is the adjective's
%% predicate still: good(good(taste)).
lg_adjword_adverb(M, Inner) :-
    atom(M), catch(typology_meaning(english, adjective, M), _, fail),
    compound(Inner), Inner =.. [_, X],
    (   atom(X) -> memberchk(X, [i, we, you, they, he, she, it, someone]) ; lg_det_term(X) ).

lg_np_parts(N, N, []) :- atom(N), !.
lg_np_parts(nn(M, X), N, [n(M)|As]) :- !, atom(M), lg_np_parts(X, N, As).
lg_np_parts(T, N, [ap(A, P, const(R), R)|As]) :-
    compound(T), T =.. [A, X, P, R], atom(A), atom(P), !,
    lg_np_parts(X, N, As).
lg_np_parts(T, N, [adv(M, adv(M2, A))|As]) :-
    compound(T), T =.. [M, Y], atom(M), compound(Y), Y =.. [M2, Z], atom(M2), compound(Z), Z =.. [A, X], atom(A),
    lg_grade_adverb(M), lg_grade_adverb(M2), \+ lg_grade_adverb(A), !,
    lg_np_parts(X, N, As).
lg_np_parts(T, N, [adv(M, A)|As]) :-
    compound(T), T =.. [M, Y], atom(M), compound(Y), Y =.. [A, X], atom(A),
    lg_grade_adverb(M), !,
    lg_np_parts(X, N, As).
lg_np_parts(T, N, [or(Bs)|As]) :- compound(T), T =.. [A, X], atom(A), lg_or_parts(A, Bs), !, lg_np_parts(X, N, As).
lg_np_parts(T, N, [A|As]) :- compound(T), T =.. [A, X], atom(A), lg_np_parts(X, N, As).

%% A name's constant written: each word with a capital (john_smith is
%% `John Smith').
%% A name's article stays small (since 1.116.0: the_rhone is `the Rhone').
lg_name_written(C, W) :-
    atomic_list_concat(Ps, '_', C),
    (   Ps = [the, P|Ps1]
    ->  maplist(lg_capital, [P|Ps1], Ws1), Ws = [the|Ws1]
    ;   maplist(lg_capital, Ps, Ws)
    ),
    atomic_list_concat(Ws, ' ', W).

lg_capital(W, C) :-
    (   sub_atom(W, 0, 1, _, F)
    ->  upcase_atom(F, U), sub_atom(W, 1, _, 0, R), atom_concat(U, R, C)
    ;   C = W
    ).

lg_class_ok(L, P/A, C) :-
    (   lg_code_class(cocolog, P/A, _)
    ->  lg_code_class(cocolog, P/A, C)
    ;   A == 1 -> ( typology_meaning(L, C, P) -> true ; C == noun, ( typology_ing_noun(L, P) -> true ; typology_wn_noun(L, P), \+ typology_meaning(L, verb, P) ) -> true ; C == verb, typology_phrasal_chance(L, P) -> true ; C == verb, typology_command_verb(L, P) -> true ; C == adjective, lg_or_parts(P, _) -> true ; C == adjective, typology_part_adjective(L, P) -> true ; C == adjective, typology_place_adjective(L, P) -> true ; typology_phrase_word(L, C, P) )
    ;   memberchk(C, [verb, adposition, noun]),
        (   typology_meaning(L, C, P) -> true
        ;   C == verb, typology_command_verb(L, P) -> true
        ;   C == verb, typology_phrasal_chance(L, P)
        )
    ).

%% THE GENERAL SENTENCE: `P holds for T1, T2 and T3.', a rule's conditions
%% after `if', a query `Does P hold for T?' or `For which X does it hold
%% that ...?'.
lg_general(Group, S) :-
    maplist(lg_general_item, Group, Ss),
    atomic_list_concat(Ss, ' ', S).

lg_general_item(fact(A), S) :-
    lg_holds(A, T), lg_sentence(T, '.', S).
lg_general_item(rule(H, B), S) :-
    lg_holds(H, T1),
    lg_body_list(B, Cs), maplist(lg_holds, Cs, Ts), lg_and(Ts, T2),
    format(atom(T), '~w if ~w', [T1, T2]),
    lg_sentence(T, '.', S).
lg_general_item(query(B), S) :-
    lg_vars_of(B, Ns),
    (   Ns == [], B = pred(P, [_|_])
    ->  B = pred(P, Args), maplist(lg_term_words, Args, Ws), lg_and(Ws, W),
        format(atom(T), 'does ~w hold for ~w', [P, W])
    ;   lg_body_list(B, Cs), maplist(lg_holds, Cs, Ts), lg_and(Ts, T2),
        (   Ns == []
        ->  format(atom(T), 'does it hold that ~w', [T2])
        ;   maplist(lg_var_word, Ns, Vs), lg_and(Vs, V),
            format(atom(T), 'for which ~w does it hold that ~w', [V, T2])
        )
    ),
    lg_sentence(T, '?', S).

lg_holds(not(A), T) :- !,
    lg_holds(A, T0),
    format(atom(T), 'it is not so that ~w', [T0]).
lg_holds(at(Tn, A), T) :- !,
    lg_holds(A, T0),
    lg_holds_tense(Tn, T0, T).
% cocolint: X3 -- when/1 here is a term of the logic form, a when clause's atom, not SWI's when/2
lg_holds(modified(when(B), A), T) :- !,
    lg_holds(A, T1), lg_holds(B, T2),
    format(atom(T), '~w when ~w', [T1, T2]).
lg_holds(modified(sub(K, B), A), T) :- !,
    lg_holds(A, T1), lg_holds(B, T2),
    format(atom(T), '~w ~w ~w', [T1, K, T2]).
lg_holds(modified(pp(P, Tm), A), T) :- !,
    lg_holds(A, T0), lg_term_words(Tm, W),
    format(atom(T), '~w ~w ~w', [T0, P, W]).
lg_holds(modified(adv(M), A), T) :- !,
    lg_holds(A, T0),
    format(atom(T), '~w ~w', [T0, M]).
lg_holds(pred(P, []), T) :- !, format(atom(T), '~w holds', [P]).
lg_holds(pred(P, Args), T) :-
    maplist(lg_term_words, Args, Ws), lg_and(Ws, W),
    format(atom(T), '~w holds for ~w', [P, W]).

%% A tense's words round a general sentence: a modal and the conditional
%% (since 1.108.0) say what may be (`It can be that append holds for a, b
%% and c.'), through 1.107.0 `in the past' as any tense but the future.
lg_holds_tense(future, T0, T) :- !, format(atom(T), '~w in the future', [T0]).
lg_holds_tense(conditional, T0, T) :- !, format(atom(T), 'it would be that ~w', [T0]).
lg_holds_tense(modal(ought), T0, T) :- !, format(atom(T), 'it ought to be that ~w', [T0]).
lg_holds_tense(modal(M), T0, T) :- !, format(atom(T), 'it ~w be that ~w', [M, T0]).
lg_holds_tense(conditional_perfect, T0, T) :- !, format(atom(T), 'it would have been that ~w', [T0]).
lg_holds_tense(modal_perfect(M), T0, T) :- !, format(atom(T), 'it ~w have been that ~w', [M, T0]).
%% A command (since 1.140.0) is asked: `It is asked that tar holds for you
%% and the(pl(road)).', where through 1.139.0 it was `in the past'.
lg_holds_tense(imperative, T0, T) :- !, format(atom(T), 'it is asked that ~w', [T0]).
lg_holds_tense(_, T0, T) :- format(atom(T), '~w in the past', [T0]).

lg_and([W], W) :- !.
lg_and(Ws, T) :-
    append(Init, [Last], Ws),
    atomic_list_concat(Init, ', ', I),
    format(atom(T), '~w and ~w', [I, Last]).

lg_term_words(var(N), W) :- !, lg_var_word(N, W).
lg_term_words(const(C), W) :- !, ( atom(C) -> W = C ; format(atom(W), '~w', [C]) ).
lg_term_words(num(N), N) :- !.
lg_term_words(str(S), W) :- !, format(atom(W), '"~w"', [S]).
lg_term_words(list(Ts), W) :- !,
    maplist(lg_term_words, Ts, Ws), atomic_list_concat(Ws, ', ', A),
    format(atom(W), '[~w]', [A]).
lg_term_words(fun(F, As), W) :- !,
    maplist(lg_term_words, As, Ws), atomic_list_concat(Ws, ', ', A),
    format(atom(W), '~w(~w)', [F, A]).
lg_term_words(X, _) :- lg_no(term(X)).

lg_var_word(N, W) :-
    (   nth1(N, ['X', 'Y', 'Z', 'W'], W) -> true ; format(atom(W), 'X~w', [N]) ).

%% The numbers of a body's variables, in order of first use.
lg_vars_of(B, Ns) :- lg_vars_of(B, [], Ns0), reverse(Ns0, Ns).
lg_vars_of(var(N), Ns0, Ns) :- !, ( memberchk(N, Ns0) -> Ns = Ns0 ; Ns = [N|Ns0] ).
lg_vars_of(T, Ns0, Ns) :- compound(T), !, T =.. [_|As], foldl(lg_vars_of, As, Ns0, Ns).
lg_vars_of(_, Ns, Ns).

lg_sentence(T, End, S) :-
    lg_capital(T, T1), atom_concat(T1, End, S).

%% ---- the second measure (since 1.69.0) ----------------------------------------------
%%
%% logic_measure(+Lang, +Cases, -Result): of Cases, Sentence-Cocolog pairs
%% (lexicon/logic.txt, hand-written), how many Lang's reader and writer get
%% right. Result is measure(N, Right, Later, Kept, General, Misses, Unkept):
%%
%%     Right     the sentences whose first logic form is the Cocolog's
%%               (compared as items, cocolog_read/2, so layout, variable
%%               names and a reserved name's prefix are free)
%%     Later     the ones a later reading gets right
%%     Kept      the Cocolog texts logic_write/3 says in sentences that
%%               read back to them, each group's its own
%%     General   the ones with a group it says as a general sentence
%%     Misses    miss(Sentence, Why) for each sentence not Right: later,
%%               got(Items), why(W) logic_why/2's reason, or unread
%%     Unkept    unkept(Cocolog, Text) for each Cocolog text not Kept
%%
%% Each sentence is given 20 000 000 inferences. tools/logic/measure.pl
%% prints it over lexicon/logic.txt.
logic_measure(L, Cases, measure(N, Right, Later, Kept, General, Misses, Unkept)) :-
    must_be(atom, L),
    must_be(list, Cases),
    lg_code_loaded(cocolog),
    length(Cases, N),
    foldl(lg_measure_case(L), Cases, m(0, 0, 0, 0, [], []), m(Right, Later, Kept, General, Ms, Us)),
    reverse(Ms, Misses), reverse(Us, Unkept).

lg_measure_case(L, S-C, m(R0, A0, K0, G0, Ms0, Uk0), m(R, A, K, G, Ms, Uk)) :-
    (   catch(cocolog_read(C, utterance(_, Want)), _, fail)
    ->  true
    ;   throw(error(domain_error(cocolog, C), logic_measure/3))
    ),
    (   catch(call_with_inference_limit(logic_readings(L, S, Us), 20000000, Lim), _, fail),
        Lim \== inference_limit_exceeded
    ->  true
    ;   Us = []
    ),
    lg_code_flat(Want, Want1),
    (   Us = [utterance(_, Is)|_], lg_code_flat(Is, Is1), Is1 == Want1
    ->  R is R0 + 1, A = A0, Ms = Ms0
    ;   member(utterance(_, Is), Us), lg_code_flat(Is, Is1), Is1 == Want1
    ->  R = R0, A is A0 + 1, Ms = [miss(S, later)|Ms0]
    ;   Us = [utterance(_, Is)|_]
    ->  R = R0, A = A0, Ms = [miss(S, got(Is))|Ms0]
    ;   R = R0, A = A0, lg_measure_why(L, S, W), Ms = [miss(S, W)|Ms0]
    ),
    lg_groups(Want, Gs),
    lg_say_all(L, Gs, Said),
    findall(S1, member(S1-_, Said), Ss), findall(H1, member(_-H1, Said), Hows),
    atomic_list_concat(Ss, ' ', T),
    (   \+ memberchk(general, Hows)
    ->  K is K0 + 1, G = G0, Uk = Uk0
    ;   K = K0, G is G0 + 1, Uk = [unkept(C, T)|Uk0]
    ).

%% Items as their Cocolog says them (since 1.148.0): an atom's term of
%% constants is the constant of the same text, which the Cocolog reader may
%% take either way (`He wants to be calm and patient.').
lg_code_flat(T, T) :- var(T), !.
lg_code_flat(T, T1) :-
    compound(T), !,
    T =.. [F|As], maplist(lg_code_flat, As, As1), T2 =.. [F|As1],
    (   T2 = fun(N, Xs), atom(N), Xs = [_|_], maplist(lg_const_of, Xs, Cs) -> C =.. [N|Cs], T1 = const(C)
    ;   T1 = T2
    ).
lg_code_flat(T, T).

lg_measure_why(L, S, W) :-
    (   catch(once(typology_read(L, S, IR)), _, fail)
    ->  ( logic_why(IR, W0) -> W = why(W0) ; W = why(unknown) )
    ;   W = unread
    ).

%% logic_measure_cases(+File, -Cases): a measure file's Sentence-Cocolog
%% pairs, a line each, apart by a tab; a line beginning # a comment.
logic_measure_cases(F, Cases) :-
    read_file_to_codes(F, Codes), atom_codes(Text, Codes),
    atomic_list_concat(Lines, '\n', Text),
    findall(S-C, ( member(Line, Lines), Line \== '', \+ sub_atom(Line, 0, 1, _, '#'),
                   atomic_list_concat([S, C], '\t', Line) ), Cases).

%% A question word as a question's subject (since 1.158.0): the clause with
%% the word as its subject's constant; or as its object (since 1.159.0);
%% or as a copula's predicate (since 1.160.0: `I know who the knocker is.'
%% know(i, who(same(the(knocker), who)))).
lg_q_wh(clause(V, T, P, S, O, Js), M, clause(V, T, P, '$const'(M), O, Js)) :- nonvar(S), S = wh(M), !.
lg_q_wh(clause(V, T, P, S, O), M, clause(V, T, P, '$const'(M), O)) :- nonvar(S), S = wh(M), !.
lg_q_wh(copula(T, P, S, X), M, copula(T, P, '$const'(M), X)) :- nonvar(S), S = wh(M), !.
lg_q_wh(clause(V, T, P, S, O, Js), M, clause(V, T, P, S, '$const'(M), Js)) :- nonvar(O), O = wh(M), atom(M), !.
lg_q_wh(clause(V, T, P, S, O), M, clause(V, T, P, S, '$const'(M))) :- nonvar(O), O = wh(M), atom(M), !.
lg_q_wh(copula(T, P, S, X), M, copula(T, P, S, '$const'(M))) :- nonvar(X), X = wh(M), atom(M), !.
%% A question word that is the clause's first adjunct (since 1.164.0):
%% the clause without it, the word the term's name (`He wondered why it
%% happened.' past(wonder(he, why(past(happen(it)))))).
lg_q_wh(clause(V, T, P, S, O, Js), M, clause(V, T, P, S, O, Js1)) :-
    nonvar(Js), Js = [W|Js1], nonvar(W), W = wh(M), atom(M), memberchk(M, [where, when, why, how]), !.
