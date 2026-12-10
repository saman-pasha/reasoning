%% cocolog -- library(reasoning/answer): a question ANSWERED by a loop of
%% mining, expanding and integrating (since 1.228.0). The miner says what
%% the question asks for (library(reasoning/mine), lesson 10), the expander
%% hands the action to its tools (library(reasoning/expand), lesson 11),
%% and where the local tools give no answer of their own, a language model
%% is asked. Each sentence of its reply is read back, mined and checked by
%% the tools against what they know: kept and marked CHECKED, kept as the
%% MODEL's, or DROPPED. The nouns new in the kept sentences are defined in
%% the next round, and what is kept is written as one answer, each
%% sentence with its source.
%%
%%     :- use_module(library(reasoning/answer)).
%%
%%     ?- answer_question(english, 'What is a calculator?', Text, Result),
%%        answer_say(Result, Report), write(Report).
%%
%% The owner (2026-12-07): "How is it possible to make a loop over mining,
%% expanding and integrating to use llm for find definition and achive
%% something like llm response?", then "Yes, build it and test with the
%% stub first"; and (2026-12-09) "Do the not-done list" (1.229.0), then
%% "Do the not done list" again (1.230.0), once more (1.231.0), and
%% "Next" (1.232.0: the 1.231.0 not-done list), and "Next" again (1.233.0:
%% the 1.232.0 not-done list), and once more (1.234.0: the 1.233.0
%% not-done list), and again (1.235.0: the 1.234.0 not-done list), and
%% "Ok, next" (1.236.0: the wider source the 1.235.0 report asked for),
%% and (2026-12-10) "Next" (1.237.0: the 1.236.0 not-done list), and
%% "Next" again (1.238.0: the 1.237.0 not-done list).
%%
%% SINCE 1.245.0: UNITS BY THEIR DEFINITIONS, A CHECK'S EXACT WORDS, AND
%% A CLAUSE OF TWO OBJECTS (the 1.244.0 not-done list, items 4 and 6).
%%   * a sentence that says HOW MANY OF ONE UNIT MAKE ANOTHER (`A gallon
%%     contains eight pints.', `A thousand years make a millennium.') is
%%     checked by WordNet's definitions of the two units
%%     (aq_unit_verdict/3, aq_unit_claim/4, aq_unit_value/5): a gallon
%%     is `equal to 4 quarts' and a quart `equal to 2 pints'. The check
%%     multiplies along a path of three definitions at most, or divides
%%     two values in one unit (a mile is 1760 yards, a furlong 220). The
%%     sentence is item(S, [model, wordnet], units(Path)). Another
%%     number is DENIED, disagrees([units]), only where the unit's OWN
%%     definition says the number (`A gallon has five quarts.'), never
%%     by a path, and never where no definition leads from one unit to
%%     the other;
%%   * a check is EXACT about the words that it did not prove
%%     (aq_exact/4, aq_unsaid_words/3). WordNet's kinds prove `X is a
%%     Y' and its parts `X has Ys', and neither reads an adjective:
%%     through 1.244.0 `An echidna is a huge smooth mammal.' and `A
%%     hornbill has a tiny straight bill.' were `checked by WordNet'. A
%%     sentence with such a word is held for what was proved,
%%     kind(Tools) or core(Text) (`A hornbill has a bill.'), unless one
%%     sense of the subject has the word in its definition (`A geyser
%%     is a hot spring.') or the kind is an entry with the word
%%     (aq_kind_mods/2: `a musical instrument');
%%   * a clause of TWO OBJECTS that `and' joins is held by the objects
%%     that hold (aq_and_verdict/4, aq_and_part/9): each object is asked
%%     alone, and with its modifiers off. Every object held whole:
%%     the sentence is held. One or more: core(Text) of the first that
%%     holds (`A spider has eight legs and six wings.': `A spider has
%%     eight legs.'). A tool that denies one object denies the
%%     sentence.
%%
%% SINCE 1.244.0: A NUMBER OF ONE WORD, AND MORE PLAIN READINGS (the
%% 1.243.0 not-done list, item 1).
%%   * a number that the reader reads in no words is ONE WORD with
%%     hyphens for the reading (aq_number_text/2, aq_number_hyphen/2:
%%     204 is `two-hundred-four', 1,440 `one-thousand-four-hundred-
%%     forty'), with an adjective's row for the question (aq_teach/3,
%%     aq_hyphen_numbers/2); a comma before each three digits is read
%%     (aq_number_value/3), and a year stays in digits (aq_year/2: four
%%     digits after a preposition of time);
%%   * more rows (aq_new_word/5): a word of no table after a number is
%%     a plural noun (`ten finlets'), and a noun that the reader has
%%     only in the singular gets a plural the same as it where it
%%     stands as a plural subject (`A few starfish have more arms.',
%%     typology_noun_same_add/2);
%%   * a range with `or' is read by its head (aq_rw_range/2: `six or
%%     seven played strings'), and numbers in a list with no comma get
%%     their comma (aq_rw_list/2: `five seven and five syllables');
%%   * the plain reading (aq_plain_read/3) takes a PLURAL SUBJECT (`The
%%     closed vocal cords produce the hic sound.'), a subject with `of'
%%     (`The front pair of legs carries claws.') and two objects that
%%     `or' joins, with one phrase after them (`A ladle scoops soup or
%%     stew from a pot.'); it stands where the reader's reading is a
%%     misreading too. A plural subject's last word is no verb's -s
%%     form of a word that is a verb as often as a noun
%%     (aq_plain_verb/4: `The spleen helps fight infection.' has no
%%     subject `the spleen helps');
%%   * a part's check holds a sentence of two parts only where `or'
%%     stands before a verb (aq_or_halves/1);
%%   * a determiner that COUNTS is no article for a repeat
%%     (aq_repeats/2, aq_counting/1: `A few starfish have more arms.'
%%     is no repeat of `A starfish has five arms.'), and a determiner
%%     that is no article is a part of a subject's key for `It' and
%%     `They' (aq_lead_note/3).
%%
%% SINCE 1.243.0: TWO PARTS THAT `or' JOINS, A LIST WITH NO COMMA, AND
%% MORE WORDS WITH A ROW.
%%   * two verbs that `or' joins are ONE sentence of two parts
%%     (aq_or_parts/4, aq_sentence_either/8: `A whisk mixes ingredients
%%     or beats air into food.'): each part goes to the checks alone,
%%     and the loop says the model's sentence. A check that holds one
%%     part holds the sentence, item(S, Sources, either(Kind, Part)),
%%     `by its part `Part', one of two that `or' joins'; a check that
%%     denies every part drops it; in any other case it is the model's
%%     alone. A reading that takes the second verb for a plural noun of
%%     a list is none (aq_list_misread/2), with `and' too (`A handle
%%     holds the blade and guides the cut.' is two sentences);
%%   * a list with no comma is read as with its comma (aq_rw_list/2:
%%     `A tamarin eats insects fruit and tree sap.'), and such a reading
%%     is the sentence's own, as `helps to move' for `helps move' is: no
%%     head(...) kind;
%%   * more words get a noun's row for the question (aq_new_word/5): a
%%     word that the reader has only as a verb, after `a' (`a whisk');
%%     an animal's noun that stands bare (`The owl hunts prey.',
%%     typology_noun_bare_add/2); a plural of noun.exc before a noun
%%     (`major arcana cards'); a word of no table after `the' or before
%%     a noun (`the hindwings', `a trichordo bouzouki'), but no form of
%%     a known word (aq_inflected/1: `a shorter wavelength');
%%   * the heads: a cut before `and' and a verb (`makes the starlight
%%     flicker and change brightness'), a cut before a preposition with
%%     `or' and an article or a preposition after it (`above or around a
%%     barrier'); a statement that the reader took for a phrase is a
%%     sentence not read, and is read by its head or goes to the second
%%     opinion (through 1.242.0 dropped as a sentence that says no
%%     fact);
%%   * the plain reading takes a noun before a noun that WordNet has as
%%     no one entry (`the leaf stalk'), and a number of two words with a
%%     hyphen (`twenty-two cards');
%%   * the measure reads the two parts (aq_read_either/3; support.pl's
%%     kind `either').
%%
%% SINCE 1.242.0: A SENTENCE READ BY ITS HEAD.
%%   * a sentence that the reader cannot read whole is read by its HEAD
%%     (option heads, on; aq_sentence_head/7, aq_heads/2): the sentence
%%     with a tail cut (`A pangolin rolls into a ball when threatened.':
%%     `A pangolin rolls into a ball.'), with words out (`called X', the
%%     noun before a name, a range's numbers) or with `to' in after
%%     `helps'. The head's claim goes to the checks and the loop says the
%%     model's WHOLE sentence: item(S, Sources, head(Kind, Head)) where a
%%     check holds the head (`for its part `Head' only; no tool checks
%%     the rest'), item(S, [model], model) where none does, and the
%%     sentence dropped where a check denies the head. No head is made
%%     where a cut can change what the sentence says (aq_heads/2's
%%     comment);
%%   * a sentence about ANOTHER SUBJECT in the question's own round is
%%     kept as any other (option stray, keep; aq_topic_place/5), and
%%     brings no noun to a next round ('$aq_stray'/1); a noun's round
%%     drops it as before, and option stray: drop drops it in every
%%     round, as through 1.241.0;
%%   * a reading that takes the verb for a plural noun is none
%%     (aq_misread/2: `The device mixes fuel with air for an engine.');
%%   * the measure reads a sentence by its head too (aq_read_head/4), and
%%     the reader has a row for a name (typology_name_add/2).
%%
%% SINCE 1.241.0: WORDS THAT NO TABLE HAS.
%%   * a word of the question or of a reply that the reader has in no
%%     class gets a noun's row for the time of the question (aq_teach/3,
%%     typology_noun_add/3): the question's own word (`What is a
%%     quokka?', `What are quokkas?'), WordNet's noun or plural that the
%%     reader has not (`millipede', `volcanoes'), and a word of no table
%%     where a noun stands (`A cooper is a craftsperson.'); a word in
%%     -ed before a noun gets an adjective's row (`stringed'); a verb's
%%     form, a name and a word of the grammar get none;
%%   * the subject of the FIRST sentence of an answer to a question that
%%     asks for no definition is on the topic (aq_first_topic/5: `The
%%     magma rises ...' after `Why do volcanoes erupt?');
%%   * where the reader's two clauses are no parts, the sentence's words
%%     are split at `and' before a verb's form in -s (aq_and_words/3:
%%     `A wing deflects air downward and produces lift.');
%%   * the plain reading takes a verb's participle in -ed before a noun
%%     (aq_participle/1: `a tiny plant and stored food'), and a plain
%%     question's nouns are read from its words, not from their stems
%%     (aq_plain_question/3: `leaves' is leaf);
%%   * the measure's reading has the loop's rows (aq_read/3).
%%
%% SINCE 1.240.0: A SENTENCE NOT READ GOES TO THE SECOND OPINION.
%%   * a sentence the reader cannot read, with a word of the round's
%%     topic, is sent to the second opinion and kept where that says
%%     true (option unread: second, the default; aq_unread/3,
%%     aq_unread_settle/4): `the model, and the model asked again; the
%%     reader cannot read it, and no tool checks it';
%%   * a number is held where a definition says it IN OTHER WORDS
%%     (aq_number_forms/2: `a single wheel', `two pairs of legs', `a
%%     dozen') and where the knowledge base proves it (aq_number_held/1);
%%   * the first of two verbs takes the second verb's object where every
%%     frame WordNet has for it takes one (aq_share_object/2: `A glacier
%%     carves the land.'), and the paragraph says the model's own
%%     sentence for the two parts ('$aq_part'/3);
%%   * two parts of other tenses, or a later part whose subject is a
%%     verb's -s form, are no parts (aq_and_split/4: not `A seed stored
%%     food.', not `Produces lift.'; mended after the fourth set's
%%     measure, which found both);
%%   * `the N' is on the topic where an earlier sentence of the reply
%%     named N (aq_named_before/3: `The chlorophyll reflects green
%%     light.');
%%   * the measure's reading has the miner's budget (aq_read_limited/3).
%%
%% SINCE 1.239.0: NUMBERS, AND MORE SENTENCES READ.
%%   * a NUMBER IN DIGITS is read as its number words (aq_number_words/2:
%%     `A piano has 88 keys.' as `eighty-eight keys'), and said with the
%%     model's digits; a reading in which a number is a noun's head is
%%     none (`A centipede has 30 to 382 legs.');
%%   * A NUMBER IS HELD ONLY WHERE A DEFINITION SAYS IT (aq_check/4,
%%     aq_number_said/1): no tool sees a number, and WordNet's `a deck
%%     has cards' held `A deck has 53 cards.' as it held the true
%%     sentence. A deck's `pack of 52 playing cards' holds 52; any other
%%     number is the model's, and the tools hold the core without it
%%     (core(`A piano has keys.')); a sentence that says zero of a thing
%%     has no core;
%%   * TWO VERBS OF ONE SUBJECT are two sentences, each checked alone
%%     (aq_and_parts/3: `A glacier carves and shapes the land.'); the
%%     paragraph joins them again;
%%   * the plain reading stands where the reader's own reading is not the
%%     sentence's (aq_reread/3: `The whale lives in cold Arctic waters.'),
%%     and it takes two objects joined (`A cow eats grass and hay.');
%%   * the model's own sentence is said wherever the loop changed nothing
%%     of the claim (a capital, `hooves'), and with the NEW SUBJECT and
%%     the model's other words where the loop changed the subject alone
%%     (aq_said/6, aq_resubject/5: `An astrolabe shows the positions of
%%     stars on a flat plate.'); two sentences are joined in their own
%%     words (aq_join_words/4).
%%
%% SINCE 1.238.0: THE MODEL'S OWN WORDS. The loop says a model's sentence
%% as the writer writes its claim back, and that damaged three sentences
%% of 146 (tools/answer/earnest1.txt). Now:
%%   * the claim's own text is held to the sentence (aq_reading/4,
%%     aq_faithful/3): where the writer only moved the words (`the rest of
%%     the body', `the body's rest') the sentence is said in the model's
%%     own words; where the text has a word the sentence has not (the
%%     `that' of a relative clause the reader made up) the sentence is
%%     not read;
%%   * the plain reading tries each reading of its object, the likelier
%%     noun first (aq_plain_object/3, aq_plain_noun/3: `threads' is the
%%     plural of thread before WordNet's `threads', clothing), and takes
%%     two nouns that WordNet has as one entry (aq_plain_compound/2: `a
%%     sewing machine');
%%   * `the N' is not the round's noun where an earlier sentence of the
%%     reply named N, but as a predicate's head (aq_said_before/2: `The
%%     fungus' after `a partnership of a fungus and an alga' is no
%%     lichen);
%%   * a question the reader does not read is asked as it stands where a
%%     model can be asked (aq_plain_question/3: `Why is the sky blue?');
%%   * a second opinion that gave no reply is said (no_second).
%%
%% SINCE 1.237.0:
%%   * THE SECOND OPINION OF EVERY SENTENCE BUT A PROVED ONE
%%     (aq_second_kind/1): the ones WordNet's definitions hold go too. A
%%     `false' drops the model's alone and a core, as before; of a
%%     sentence a tool holds whole it makes item(T, S, disputed(Kind)),
%%     said with both readings (`...; the model, asked again, says that
%%     it is false');
%%   * ANOTHER MODEL'S second opinion where the environment names one,
%%     REASON_LIVE_JUDGE_MODEL (aq_judge_who/1, aq_judge_ask/3): kinds
%%     agreed and denied(other), said as `another model';
%%   * a left noun's sense by ANOTHER NOUN of its sentence that the
%%     definition names (aq_named_def/3: the egg of `A rooster lays
%%     eggs.'), where no part rule holds;
%%   * the plain reading takes `has' and an irregular plural (noun.exc:
%%     `A pony has hooves.', aq_nexc/2, aq_plain_same/2).
%% tools/answer/earnest.pl collects the sentences a model writes IN
%% EARNEST: of 146, the session that read them found none false, and
%% three that THE LOOP damaged when it wrote them again (STATUS.md).
%%
%% SINCE 1.236.0: THE SECOND OPINION (aq_second/3, option second, on): the
%% sentences of the answer that no tool holds whole go back to the model
%% once, at the question's end and in a new conversation, and it says
%% true, false or unsure of each (aq_judge/2, the live round `judge'): a
%% true one is item(T, [model], twice), a false one dropped(T, denied)
%% with the items it brought, dropped(T1, under(T)). And the faults the
%% fourth sample found: `laid by female birds' is no rooster's
%% (aq_other_kind/3, WordNet's antonyms), `holds things' names no other
%% thing, and a tool's verb's example may have an irregular plural
%% (`rake leaves').
%%
%% SINCE 1.235.0:
%%   * A PLAIN SENTENCE THE READER MISSES is read as its clause
%%     (aq_plain_read/3: a subject, a verb in -s, an object or none, an
%%     adposition phrase or none) where the writer writes the clause back
%%     as the very words; the loop takes it where the reader read nothing,
%%     a phrase or another subject (aq_reread/3, aq_read/3);
%%   * a CORE is also the clause with its object's modifiers off (a
%%     number where the article stands too), and a core is held by any
%%     check that holds a whole sentence (aq_held_whole/2);
%%   * `N has O' by the one O is a thing OF (`the leaf of a conifer'), an
%%     entry of the two nouns written closed (`oxcart'), a part four steps
%%     up, `N is ADJ' by the first part of N's definition
%%     (aq_adj_support/2), one word over N's first two senses
%%     (aq_two_senses/2), a tool's verb whose example has the object, and
%%     an irregular plural by WordNet's noun.exc (`teeth');
%%   * a left noun's sense: the first living sense though it ranks first
%%     (a crab that walks), a PERSON's under a verb of thought, speech or
%%     feeling (aq_person_def/3), and the kind its sentence says
%%     (aq_isa_def/4: `A battery is a crime.');
%%   * the deep step reads no gloss after its first colon (a list of the
%%     kind's members).
%%
%% SINCE 1.234.0 (the checks of a sentence and of a left noun's sense; the
%% measure is tools/answer/support.pl over three samples, the second and
%% the third a language model's, tools/answer/sample.pl):
%%   * a word of THREE letters is a content word (egg, dog, air), and the
%%     common words of three are stop words;
%%   * a word is matched AS ITS PART OF SPEECH in the sentence (aq_roles/2,
%%     aq_word_pos/4): its neighbours are that part of speech's
%%     (aq_neighbours/3), and a derived word is one only where it begins
%%     as the word does;
%%   * THE DEEP STEP is strict (aq_deep_assign/6): one word of one gloss
%%     word's glosses for each word left, the same word or one of its base
%%     (aq_same/2), one at least there itself;
%%   * ONE WORD after a verb of having, making, giving or showing that the
%%     subject's definition names (aq_one_support/2), A PART OF A PART
%%     (aq_chain_support/3, the kind chain(Path)), the object's rule over
%%     WordNet's ENTRY of the two nouns, the holder after `in' or `on', the
%%     subject's own word, and `N's O' made (aq_object_names/5), an
%%     example with another word of the verb's synset or a word of the
%%     sense's definition (aq_example_support/3), and a TOOL'S VERB as a
%%     core (aq_tool_verb/2);
%%   * a core is NO SUPPORT where the definition says the verb with
%%     another thing (aq_says_other/2), and it ranks with the model's own
%%     in a noun's round;
%%   * a left noun's sense by ITS OWN MODIFIERS first: the entry of the
%%     two nouns (joined(M)), the part of the noun before it (part(M)),
%%     its material (made), its adjective's definition (said); a
%%     definition word that is a context word, or of its base, counts two.
%%
%% ---- THE PREDICATES ----------------------------------------------------
%%
%%   answer_question(+Lang, +Text, -Answer)   Answer is the paragraph
%%   answer_question(+Lang, +Text, -Answer, -Result)
%%                     Result is answer(Text, Items, Dropped, stats(Calls,
%%                     Rounds)): Items are item(Sentence, Sources, Kind) in
%%                     the paragraph's order, Dropped are dropped(Sentence,
%%                     Why); Calls the model calls that answered, Rounds the
%%                     rounds
%%   answer_say(+Result, -Report)              the answer and each
%%                                             sentence's source in English
%%   answer_set(+Option, +Value), answer_get(+Option, -Value)
%%   answer_forget                             the session's memory cleared
%%
%% ---- THE LOOP -----------------------------------------------------------
%%
%%   1. The text is expanded (expand_text/3, the expander's own model tool
%%      off for the loop): its earlier sentences are stored as any text's
%%      are, and its last sentence's first action is the question.
%%   2. The local tools answer first: a worked-out answer (number, clock),
%%      the knowledge base's proof or answers, and for a definition
%%      WordNet's gloss of the sense that fits best: the sense whose gloss
%%      shares the most content words with the question and the model's
%%      reply. Two words are one where they are the same or share their
%%      first six letters (`mathematics', `mathematical'). The sense is
%%      chosen again when the loop ends, with the whole answer as the
%%      context: a later round's definition can choose it. WHERE NO WORD
%%      CHOOSES (since 1.229.0), the senses are in this order: a sense of
%%      the lexicographer file of another noun of the question (`A whale is
%%      not a fish.': fish is an animal, so the whale of noun.animal); a
%%      sense SemCor tagged three times or more, the most first (the
%%      cntlist.rev file); a sense whose synset names the word first (the
%%      whale of `giant, hulk, heavyweight, whale' is not, `whale' is); a
%%      sense with more hyponyms (the calculating machine has 8, the
%%      expert at calculation 4); WordNet's order.
%%   3. The model is asked (option model): enrich, the default, asks it
%%      where no local tool gave an answer of its own (a WordNet gloss
%%      alone does not stop it); needed asks it only where WordNet has no
%%      gloss either; off never asks. No more than `calls' (3) calls a
%%      question, and a model that is not ready (no key, no stub) is not
%%      asked. The prompt asks for short sentences of one fact each, about
%%      the thing and not its word, and gives the local answers. A test's
%%      model is reason_live_stub(Key, answer, Reply)
%%      (library(reasoning/live)). A call that failed is no call of the
%%      count and is said, dropped(Question, no_reply(Status)); a model
%%      that rests after a failed call (library(reasoning/live) rests 300
%%      seconds) is said once, dropped(Question, resting(Seconds)).
%%   4. Each sentence of the reply is read and mined. A statement's claim
%%      is checked by the tools (verify): one a tool proves is CHECKED,
%%      item(S, [model|Tools], checked); one a tool disproves is dropped,
%%      dropped(S, disagrees(Tools)). Since 1.229.0 one no tool proves is
%%      asked two more things: a copula whose predicate has a modifier (`a
%%      machine for arithmetic') is checked by its head (`A calculator is a
%%      machine.'): item(S, [model|Tools], kind), or dropped where a tool
%%      disproves the head; and a sentence each of whose content words is
%%      a word of WordNet's definition of its subject (a sense's gloss, its
%%      synset's words, its hypernym's gloss and words), two words or more,
%%      is SUPPORTED,
%%      item(S, [model, wordnet], supported) (`A whale breathes air
%%      through a blowhole.'). Since 1.230.0 a sentence of what a thing
%%      DOES is asked so too (`A whale swims with flippers and a tail.'):
%%      the light verbs (have, make, perform, show, produce, provide and
%%      their kin) and the subject itself are no content words; a word
%%      matches a gloss word that is the same, that shares its first six
%%      letters, or that is its NEIGHBOUR in WordNet (the words of the
%%      synsets of its first three senses of each part of speech, the words
%%      those synsets derive, and the words two hypernyms up from its noun
%%      senses: `arithmetic' is a kind of mathematics, the gloss's
%%      `mathematical'); and a noun of the sentence that WordNet has as a
%%      part of the subject (a whale's flipper), with its gloss, counts as
%%      words of the definition. A copula that says a kind WordNet holds the
%%      other way round (`A device is a machine.': WordNet says a machine is
%%      a kind of device) is dropped(S, reversed(X, Y)). Since 1.231.0,
%%      where no sense holds every word, the words WordNet's first sense
%%      by rank does not hold may all be words of the glosses of ONE word
%%      of that sense's gloss or its hypernym's (the first two senses of
%%      each part of speech of that word): `A whale lives in the ocean.'
%%      is supported, the cetacean being `aquatic', `operating or living
%%      or growing in water', and an ocean a body of water; `A whale lives
%%      in the desert.' is not. Words of one base match (`lives',
%%      `living'), and a neighbour of more than one word (`body_of_water')
%%      matches no gloss word. Since 1.232.0 a word of that step matches a
%%      gloss word that is like it or one of its NEAR words (the words of
%%      its first two senses and of their hypernyms: `ocean', `sea'), and a
%%      word in -ies is its word in -y (`flies', `fly'). A clause with
%%      adjuncts that is not checked or supported whole (`A bird flies to
%%      search for food.') is asked again without them: where its CORE (`A
%%      bird flies.') is checked, or each of the core's words is a word of
%%      the definition (the gloss step alone), it is
%%      item(S, [model, wordnet], core(Core)), its source saying that
%%      WordNet's definition holds the core and not the rest. Since 1.233.0
%%      (what a thing does to ANOTHER thing): a clause `N V O' whose
%%      object's gloss names N as the one O comes from, after `by' or
%%      `from' (`honey: a sweet yellow liquid produced by bees'; N by its
%%      word, its synset or a kind of it eight steps or more below the top
%%      of WordNet, so a mammal and not an animal; the verb a light one or
%%      the word before `by': `laid', lay, from WordNet's verb.exc) is
%%      item(S, [model, wordnet], object(O)); a clause one of whose verb's
%%      examples has the subject's word, then the verb, then each other
%%      word (`The dogs barked at the stranger') is
%%      item(S, [model, wordnet], example(V)); a core may also leave out
%%      the object (`A knife cuts.'), and a core of one content word holds
%%      only where that word is a gloss word or a word of its own synsets
%%      (to fly is to wing), no neighbour further off; a word of the deep
%%      step no longer matches through a kind above the glossed word itself
%%      (`A spider spins wool.' through silk, a fabric); and a doubled
%%      letter before -ing or -ed is one (`cutting', cut). Any other is the
%%      MODEL's, item(S, [model], model). A sentence about the WORD (`The
%%      word food means material that an animal eats.': a subject with n(word) or n(term) and the
%%      verb mean, refer to, describe or denote) is said of the thing
%%      (`Food is material that an animal eats.') and checked so; any other
%%      sentence whose subject is a word or a term is dropped(S,
%%      about_word). A sentence that claims nothing is dropped(S, other);
%%      one the reader cannot read dropped(S, unread) (option unread: keep
%%      keeps it, item(S, [model], unread)). A kept sentence is said as the
%%      writer writes its IR. Option store: on keeps the kept sentences in
%%      the expander's knowledge base too. `The N' (no other word)
%%      after `X is a ... N' in the same reply is X (since 1.231.0): `A
%%      volcano is an opening in Earth's crust. The opening allows molten
%%      rock to rise.' says the second of the volcano. Since 1.232.0 `the
%%      N' is also the round's noun where WordNet has that noun as a kind
%%      of N: `The machine has keys.' in a round about calculators says `A
%%      calculator has keys.'.
%%   5. The nouns of the kept sentences that the answer has not defined
%%      yet are defined in the next round (option depth, 2: the question's
%%      round and one more; option terms, 3 nouns a round): WordNet's
%%      sense that shares a content word with the answer so far, else the
%%      model asked with the sentence that holds the noun (as needed asks:
%%      within the calls), else the noun is left (dropped(Noun, no_sense)).
%%      Since 1.230.0 a noun is a term only where it is worth one: not a
%%      general noun (thing, way, kind, part, action, use, ...), and not a
%%      verb the reader took for a noun after `to' (`flies to search for
%%      food'); and a noun the calls left with no sense takes WordNet's first
%%      sense by rank where SemCor tagged it three times or more,
%%      item(S, [wordnet], ranked) (`Food is any substance that can be
%%      metabolized ...'), else (since 1.231.0) the sense whose gloss has a
%%      WordNet neighbour of a context word, item(S, [wordnet], related)
%%      (`The wings produce lift.': a wing is an airfoil, and lift is `the
%%      component of the aerodynamic forces acting on an airfoil that
%%      opposes gravity'). Since 1.232.0 the noun itself is no context word
%%      of that step, and a context word's neighbours are its NEAR words
%%      (above): through 1.231.0 lift found the elevator through the third
%%      sense of `wing'. A noun's round keeps two of the model's sentences
%%      (option term_sentences, 2) and drops the rest, dropped(S, enough):
%%      the question's round says the most. Since 1.233.0 those are the
%%      round's BEST two (a checked one, then one WordNet's definitions
%%      hold, then one of a kind, then a core, then the model's alone, each
%%      in its place), and a noun the calls left takes the sense its own
%%      sentence chooses (aq_left_sense/7, among ALL its senses where the
%%      expander gave three): a part of the thing the sentence says it is
%%      part of (`A plane has wings.': WordNet's wing that is a part of an
%%      airplane), a later sense whose gloss shares a word with the
%%      sentence (the mouse of a computer), a living thing's for the
%%      subject of a verb of the body, motion, eating or change (`A seal
%%      swims': the mammal), or the sense whose gloss's words have glosses
%%      that share words with the sentence (`A mole digs tunnels': the
%%      burrowing mammal), between the ranked and the related ones; a word
%%      of more than four noun senses is no near word of the related step
%%      (`surface' chose a wave for `lift').
%%   6. The answer is the items' sentences, each meaning once: a sentence
%%      whose claim says nothing that an earlier one does not (the same
%%      claim, the articles and the singular or plural aside, its
%%      adjectives among the earlier one's; since 1.244.0 a number or a
%%      word of how many is no article) is dropped(S, repeats(Earlier)).
%%      Option order:
%%      flow, the default, puts each noun's definition right after the
%%      sentence that brought the noun, so the paragraph reads in order;
%%      rounds keeps 1.228.0's, the question's round first. Since 1.230.0
%%      (option pronouns, on by default) a sentence whose subject is the
%%      subject of the sentence before it says `It' (`They' for a plural),
%%      not a person's noun (WordNet's first sense by rank of noun.person);
%%      and the subject of a definition from a gloss takes the gloss's
%%      number: `Birds are warm-blooded egg-laying vertebrates ...', where
%%      the gloss's first noun is plural (`A bird is ...' through 1.229.0).
%%      Since 1.231.0 (option join, on by default) two sentences next to
%%      each other of one subject, each a model's sentence of one clause,
%%      are said as one where the writer joins them in 20 words or fewer
%%      (`It is a large mammal and lives in the ocean.'), two at a time;
%%      the items keep their own sentences. Since 1.232.0 the sentences of
%%      one subject next to each other stay together, and the definitions
%%      they bring come after the last of them: a definition between two of
%%      them stopped the join and the pronoun. Since 1.233.0 a subject's
%%      modifiers are a part of its key: `The molten rock' after `Rock is
%%      ...' is not `It'.
%%   7. A SENTENCE ABOUT ANOTHER SUBJECT (since 1.230.0) is dropped(S,
%%      off_topic) -- since 1.242.0 in a noun's round only: the
%%      question's own round keeps it (option stray). Since 1.231.0 a
%%      sentence is on the topic where its
%%      subject is a noun of the round's own nouns (the question's, or a
%%      defined noun and its sentence's) or of a sentence kept so far, or
%%      where one of its nouns is one of the round's own nouns, or a part,
%%      a whole or a kind of one in WordNet (`The wings produce lift.'
%%      after `A bird flies to search for food.': a wing is a part of a
%%      bird); `A display shows the result.' in an answer about
%%      calculators is not (through 1.230.0 any noun of a kept sentence
%%      would do, `result' among them). A sentence with no noun and a
%%      round with no noun of its own pass.
%%   8. MEMORY (since 1.229.0; option memory, on by default): a round that
%%      asked the model is remembered for the session, a definition by its
%%      noun and any other question by its text, and a later round of the
%%      same noun or question takes it with no call (its sources say
%%      `remembered'). answer_forget/0 clears it. The memory is asserted
%%      facts of the expander's knowledge base, so under `--embed DIR' (or
%%      a server) it is the store's and is kept across processes: a second
%%      process asks no model for a question the first one asked.

:- module(answer, [ answer_question/3, answer_question/4, answer_say/2,
                    answer_set/2, answer_get/2, answer_forget/0 ]).

:- use_module(library(reasoning/typology)).
:- use_module(library(reasoning/mine)).
:- use_module(library(reasoning/expand)).

:- dynamic '$aq_opt'/2.         % Option, Value
:- dynamic '$aq_claim'/2.       % Text, Claim: the kept sentences' claims, a question's
:- dynamic '$aq_mem'/4.         % Key, Items, Terms, Claims: the session's memory
:- dynamic '$aq_senses'/3.      % WordNet dir, Noun, Senses
:- dynamic '$aq_tags'/3.        % WordNet dir, Noun, [Sense-Count]
:- dynamic '$aq_nb'/3.          % WordNet dir, Word-Part of speech, its WordNet neighbours
:- dynamic '$aq_deep'/3.        % WordNet dir, Word, the words of its glosses
:- dynamic '$aq_lead'/3.        % Text, Noun-Number-Modifiers, the words that name its subject
:- dynamic '$aq_join'/3.        % Text, Next text, the two joined as one sentence
:- dynamic '$aq_part'/3.        % Text, Next text, Sentence: the two parts of one sentence of two verbs
:- dynamic '$aq_headed'/1.      % Text: a kept sentence read by its head alone
:- dynamic '$aq_unit'/2.        % Noun, Facts: what a unit's definitions say (since 1.245.0)
:- dynamic '$aq_stray'/1.       % Text: a kept sentence of the question's round about another subject
:- dynamic '$aq_frames'/2.      % Verb, the sentence frames of WordNet's senses of it
:- dynamic '$aq_row'/3.         % Language, Noun, Plural (or Adjective, adjective): a row the question gave the reader
:- dynamic '$aq_kinds'/3.       % WordNet dir, Noun, the words that name it as a source
:- dynamic '$aq_depth'/3.       % WordNet dir, noun synset, its depth
:- dynamic '$aq_exc'/3.         % WordNet dir, a verb's irregular form, its base
:- dynamic '$aq_exc_read'/1.    % WordNet dir whose verb.exc is read
:- dynamic '$aq_nexc'/3.        % WordNet dir, a noun's irregular plural, its base (noun.exc)

%% ---- options ---------------------------------------------------------------

aq_default(model, enrich).
aq_default(calls, 3).
aq_default(depth, 2).
aq_default(terms, 3).
aq_default(unread, second).
aq_default(store, off).
aq_default(order, flow).
aq_default(memory, on).
aq_default(pronouns, on).
aq_default(join, on).
aq_default(term_sentences, 2).
aq_default(second, on).
aq_default(heads, on).
aq_default(stray, keep).

answer_set(O, V) :-
    must_be(atom, O),
    (   aq_default(O, _) -> true ; throw(error(domain_error(answer_option, O), _)) ),
    retractall('$aq_opt'(O, _)),
    assertz('$aq_opt'(O, V)).

answer_get(O, V) :- ( '$aq_opt'(O, V0) -> V = V0 ; aq_default(O, V) ).

answer_forget :- retractall('$aq_mem'(_, _, _, _)).

%% ---- the loop --------------------------------------------------------------

answer_question(L, Text, Answer) :- answer_question(L, Text, Answer, _).

answer_question(L, Text, Answer, answer(Text, Items, Dropped, stats(Calls, Rounds))) :-
    expand_get(model, M0), expand_get(lang, L0),
    setup_call_cleanup(( expand_set(model, off), expand_set(lang, L) ),
                       once(( aq_teach(L, question, Text),
                              aq_run(L, Text, Placed, Dropped0, Calls, Rounds),
                              aq_order(Placed, Items0),
                              aq_once(Items0, Items, Repeats),
                              append(Dropped0, Repeats, Dropped),
                              aq_join_notes(L, Items),
                              aq_paragraph(Items, Answer) )),
                       ( aq_untaught(L), expand_set(model, M0), expand_set(lang, L0) )).

%% WORDS THAT NO TABLE HAS (since 1.241.0). The reader reads no sentence
%% with a word that its tables have not: `What is a quokka?' was no
%% question, `Why do volcanoes erupt?' neither (the reader's row says
%% `volcanos'), and each sentence about a millipede or a tanner was not
%% read. Where a word of the question or of a model's reply is of NO
%% class to the reader, the loop gives the reader a noun's row for it,
%% for the time of the question (typology_noun_add/3; aq_untaught/1
%% takes the rows back):
%%   * WordNet has the word as a noun (`millipede', `tanner'), or as the
%%     plural of one (`volcanoes', `mosquitoes'), and not as a verb or a
%%     verb's form;
%%   * no class of WordNet has it, and it stands where a noun stands:
%%     after `a' or `an' at a phrase's end (`A cooper is a
%%     craftsperson.'), or in the QUESTION after an article (`What is a
%%     quokka?') or as a plural in -s (`What are quokkas?'), or in a
%%     reply as such a plural after an adposition (`from spinnerets').
%%     Adjectives may stand between the article and the word (`a low
%%     flat landform at the mouth of a river').
%% A verb's form is no such noun (WordNet has `hanging' and `entering'
%% as nouns). And a word in -ed that no class of WordNet has, before a
%% noun's or an adjective's word, gets an ADJECTIVE's row (`a stringed
%% musical instrument', typology_adjective_add/2).
%% No tool knows such a noun, so a sentence about it is the model's
%% alone; but it is read, said, and sent to the second opinion as any
%% other, and its nouns go to the next round.
%% A word with a capital inside its sentence is a name, and no new noun
%% (`A quokka lives in Australia.': WordNet has the noun `australia',
%% and a row for it would make the name a noun to define).
aq_teach(L, Where, Text) :-
    (   L == english, atom(Text)
    ->  atomic_list_concat(Parts, '. ', Text),
        forall(( member(Part, Parts), aq_hyphen_numbers(Part, Ts), member(T, Ts) ), aq_teach_row(L, T, adjective)),
        forall(( member(Part, Parts), aq_number_words(Part, PartN), aq_tokens(PartN, Toks), aq_capitals(Part, Caps),
                 aq_new_word(L, Where, Toks, N, P), \+ memberchk(N, Caps), \+ ( P \== adjective, memberchk(P, Caps) ) ),
               aq_teach_row(L, N, P))
    ;   true
    ).

%% The words of a text with a capital that do not begin it, in small
%% letters.
aq_capitals(Part, Caps) :-
    atomic_list_concat(Ws0, ' ', Part), exclude(==(''), Ws0, Ws),
    (   Ws = [_|Rest]
    ->  findall(Lw, ( member(W, Rest), sub_atom(W, 0, 1, _, C), upcase_atom(C, C), downcase_atom(C, Cl), C \== Cl,
                      aq_tokens(W, [Lw|_]) ), Caps)
    ;   Caps = []
    ).

aq_teach_row(L, N, P) :-
    (   '$aq_row'(L, N, P) -> true
    ;   P == bare -> ( catch(typology_noun_bare_add(L, N), _, fail) -> assertz('$aq_row'(L, N, P)) ; true )
    ;   P == same -> ( catch(typology_noun_same_add(L, N), _, fail) -> assertz('$aq_row'(L, N, P)) ; true )
    ;   P == adjective, catch(typology_adjective_add(L, N), _, fail) -> assertz('$aq_row'(L, N, P))
    ;   P \== adjective, catch(typology_noun_add(L, N, P), _, fail) -> assertz('$aq_row'(L, N, P))
    ;   true
    ).

aq_untaught(L) :-
    forall('$aq_row'(L, N, P), aq_untaught_row(L, N, P)).

aq_untaught_row(L, N, P) :-
    retractall('$aq_row'(L, N, P)),
    (   P == adjective -> catch(typology_adjective_del(L, N), _, true)
    ;   P == bare -> catch(typology_noun_bare_del(L, N), _, true)
    ;   P == same -> catch(typology_noun_same_del(L, N), _, true)
    ;   catch(typology_noun_del(L, N, P), _, true)
    ).

aq_new_word(L, Where, Toks, N, P) :-
    append(Before, [W|After], Toks),
    atom_length(W, Len), Len >= 3,
    \+ aq_number_token(W), \+ aq_stop(W), \+ aq_function_word(W),
    \+ catch(typology:ty_word_class(L, _, W), _, fail),
    (   aq_new_adjective(L, W, After) -> N = W, P = adjective
    ;   aq_new_noun_of(Where, Before, W, After, N, P)
    ).

%% A WORD THAT THE READER HAS, BUT NOT AS A NOUN (since 1.243.0). `What
%% is a whisk?': the reader has `whisk' as a verb, so 1.241.0 gave it no
%% row, and no sentence about a whisk was read. Where WordNet has the
%% word as a noun and it stands after `a' or `an' where a noun stands
%% (at the question's end, or in a reply before a verb's form or a
%% phrase's first word), it gets a noun's row too.
aq_new_word(L, _, Toks, W, P) :-
    append(Before, [W|After], Toks),
    atom_length(W, Len), Len >= 3,
    \+ aq_number_token(W), \+ aq_stop(W), \+ aq_function_word(W),
    catch(typology:ty_word_class(L, _, W), _, fail),
    \+ catch(typology:ty_word_class(L, noun, W), _, fail),
    aq_senses(W, [_|_]),
    aq_after_article(Before, [a, an]), aq_noun_place(After),
    aq_plural_rule(W, P).
%% A PLURAL OF WordNet's noun.exc BEFORE A NOUN (`major arcana cards':
%% arcana, the plural of arcanum) is a noun of its own word too: the
%% reader takes no plural for the noun before a noun.
aq_new_word(L, _, Toks, W, P) :-
    append(_, [W, X|_], Toks),
    (   \+ catch(typology:ty_word_class(L, _, W), _, fail) -> true
    ;   '$aq_row'(L, _, W)
    ),
    \+ aq_senses(W, [_|_]), aq_nexc(W, B), B \== W,
    aq_noun_word(X),
    atom_concat(W, s, P).
%% AN ANIMAL'S NOUN THAT STANDS BARE (`The narwhal eats squid.', `The
%% owl catches nocturnal prey.'): the reader takes no bare singular of
%% an animal's noun whose plural is another word. After a verb's form in
%% -s, an adjective, `and', `or' or a preposition, and at a phrase's
%% end, the noun gets a row that lets it stand bare
%% (typology_noun_bare_add/2).
aq_new_word(L, reply, Toks, W, bare) :-
    append(Before, [W|After], Toks), Before = [_, _|_],
    last(Before, B),
    (   aq_v3(B, _) -> true
    ;   append(_, [to, B], Before), aq_verb_base_more(B) -> true
    ;   memberchk(B, [and, or]) -> true
    ;   aq_head_prep(B) -> true
    ;   \+ memberchk(B, [a, an, the]), catch(expand:ex_wn_offsets(adj, B, [_|_]), _, fail)
    ),
    (   After == [] -> true
    ;   After = [X|_], ( memberchk(X, [and, or]) -> true ; aq_head_prep(X) )
    ),
    catch(typology:ty_noun(L, W, _, A, W, Pl), _, fail), memberchk(A, [animate, person]), Pl \== W.

%% A NOUN WHOSE PLURAL IS ITS OWN WORD (since 1.244.0: `A few starfish
%% have more arms.', `Starfish have five arms.'). The reader's row has
%% `starfishes'. Where a singular noun stands right before `have', `are'
%% or `were', and before it is nothing, a word of many (`few', `some',
%% `most', a number) or adjectives after one of those, its plural is its
%% own word (typology_noun_same_add/2).
aq_new_word(L, reply, Toks, W, same) :-
    append(Before, [W, V|_], Toks),
    memberchk(V, [have, are, were]),
    catch(typology:ty_noun(L, W, _, _, W, Pl), _, fail), Pl \== W,
    \+ catch(typology:ty_noun(L, _, _, _, _, W), _, fail),
    aq_plural_front(Before).

aq_plural_front([]) :- !.
aq_plural_front(Before) :-
    last(Before, Q),
    (   memberchk(Q, [few, many, several, some, most, all, both, these, those, other]) -> true
    ;   Q \== one, aq_number_token(Q)
    ), !.
aq_plural_front(Before) :-
    append(B1, [A], Before), B1 \== [],
    \+ memberchk(A, [a, an, the, this, that, one]),
    catch(expand:ex_wn_offsets(adj, A, [_|_]), _, fail),
    aq_plural_front(B1).

%% The words before end in a number's word, adjectives between or none
%% (`ten finlets', `ten small finlets'); not `one'.
aq_after_number(Before) :- reverse(Before, Rev), aq_number_behind(Rev).

aq_number_behind([Q|_]) :- aq_number_token(Q), !, Q \== one.
aq_number_behind([A|T]) :-
    \+ memberchk(A, [a, an, the]), catch(expand:ex_wn_offsets(adj, A, [_|_]), _, fail),
    aq_number_behind(T).

%% A noun's word: WordNet's noun or its plural, or a word with a row of
%% this question.
aq_noun_word(X) :-
    (   '$aq_row'(_, X, P), \+ memberchk(P, [adjective, bare, same]) -> true
    ;   \+ memberchk(X, [adjective, bare, same]), '$aq_row'(_, _, X) -> true
    ;   \+ aq_function_word(X), \+ aq_prep(X), once(aq_plain_noun(X, _, _))
    ).

aq_new_adjective(L, W, [X|_]) :-
    atom_concat(B, ed, W), atom_length(B, Lb), Lb >= 3,
    \+ aq_wn_any(W),
    once(( catch(typology:ty_word_class(L, C, X), _, fail), memberchk(C, [noun, adjective]) )).

aq_new_noun_of(_, _, W, _, N, P) :-
    \+ aq_verb_word(W),
    (   aq_senses(W, [_|_]) -> N = W, aq_plural_rule(N, P)
    ;   aq_plain_noun0(W, N, pl), N \== W -> P = W
    ), !.
aq_new_noun_of(Where, Before, W, After, N, P) :-
    \+ aq_wn_any(W),
    (   aq_after_article(Before, [a, an]), aq_noun_place(After) -> N = W, aq_plural_rule(N, P)
    ;   Where == question, aq_after_article(Before, [a, an, the]) -> N = W, aq_plural_rule(N, P)
    ;   atom_concat(N, s, W), atom_length(N, Ln), Ln >= 3, \+ aq_wn_any(N),
        (   Where == question -> true
        ;   last(Before, Pp), aq_prep(Pp), aq_noun_place(After) -> true
        ;   aq_after_article(Before, [the]), aq_noun_place(After) -> true
        %% since 1.244.0 after a number's word too (`A mackerel has ten
        %% finlets.')
        ;   aq_after_number(Before), aq_noun_place(After)
        )
    ->  P = W
    %% Since 1.243.0 in a reply too: after `the' where a noun stands
    %% (`The hindwings are ...', `under the forewings': the plural
    %% above), and after an article before a noun's word (`A trichordo
    %% bouzouki has six strings.': a noun before a noun).
    ;   \+ aq_inflected(W), aq_after_article(Before, [the]), aq_noun_place(After) -> N = W, aq_plural_rule(N, P)
    ;   \+ aq_inflected(W), aq_after_article(Before, [a, an, the]), After = [X|_], aq_noun_word(X)
    ->  N = W, aq_plural_rule(N, P)
    ).

%% A word that is a form of a word of WordNet by a rule: an adjective's
%% -er or -est (`a shorter wavelength' is no noun `shorter'), an
%% adverb's -ly, a verb's -ing or -ed, a plural or a verb's -s.
aq_inflected(W) :-
    (   member(Suf, [er, est, r, st]), atom_concat(B, Suf, W), atom_length(B, Lb), Lb >= 3,
        catch(expand:ex_wn_offsets(adj, B, [_|_]), _, fail) -> true
    ;   member(Suf, [ier, iest]), atom_concat(B0, Suf, W), atom_concat(B0, y, B),
        catch(expand:ex_wn_offsets(adj, B, [_|_]), _, fail) -> true
    ;   member(Suf, [er, est]), atom_concat(B1, Suf, W), sub_atom(B1, _, 1, 0, X1), atom_concat(B, X1, B1),
        sub_atom(B, _, 1, 0, X1), catch(expand:ex_wn_offsets(adj, B, [_|_]), _, fail) -> true
    ;   atom_concat(B, ly, W), atom_length(B, Lb2), Lb2 >= 3, aq_wn_any(B) -> true
    ;   aq_ing_form(W) -> true
    ;   aq_participle(W) -> true
    ;   aq_unplural(W, B3), aq_wn_any(B3)
    ), !.

%% A word of the grammar is no new noun, though the reader has it in no
%% class and WordNet has a noun of its spelling (`why', `while', `might',
%% `there').
aq_function_word(W) :-
    memberchk(W, [why, how, what, when, where, which, who, whom, whose, while, then, there, here, now,
                  might, must, shall, should, would, could, will, may, can, cannot, not, yes, and, but,
                  nor, yet, also, too, very, than, that, this, these, those, because, until, unless,
                  although, though, since, during, either, neither, both, each, every, some, any, many,
                  much, more, most, few, less, least, such, only, even, just, still, ever, never, always,
                  often, sometimes, usually, once, twice]).

%% The words before end in an article, adjectives of WordNet between or
%% none.
aq_after_article(Before, Arts) :-
    reverse(Before, Rev), aq_skip_adjs(Rev, [A|_]), memberchk(A, Arts).

aq_skip_adjs([A|T], R) :-
    \+ memberchk(A, [a, an, the]), catch(expand:ex_wn_offsets(adj, A, [_|_]), _, fail), !,
    aq_skip_adjs(T, R).
aq_skip_adjs(R, R).

%% A verb of WordNet or a form of one in -s, -ing or -ed.
aq_verb_word(W) :- catch(expand:ex_wn_offsets(verb, W, [_|_]), _, fail), !.
aq_verb_word(W) :- aq_v3(W, _), !.
aq_verb_word(W) :-
    member(Suf, [ing, ed]), atom_concat(B, Suf, W), atom_length(B, Lb), Lb >= 2,
    (   V = B
    ;   atom_concat(B, e, V)
    ;   sub_atom(B, _, 2, 0, DD), atom_chars(DD, [X, X]), sub_atom(B, 0, _, 1, V)
    ),
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail), !.

aq_wn_any(W) :-
    member(K, [noun, verb, adj, adv]), catch(expand:ex_wn_offsets(K, W, [_|_]), _, fail), !.

%% What stands after a noun that ends its phrase: nothing, a verb's form
%% in -s, or a word that begins the next phrase.
aq_noun_place([]) :- !.
aq_noun_place([X|_]) :-
    (   memberchk(X, [who, that, which, is, are, has, have, can, and, or]) -> true
    ;   aq_prep(X) -> true
    ;   aq_v3(X, _)
    ).

%% English's plural by its spelling.
aq_plural_rule(N, P) :-
    (   ( sub_atom(N, _, 1, 0, E), memberchk(E, [s, x, z]) ; sub_atom(N, _, 2, 0, E2), memberchk(E2, [ch, sh]) )
    ->  atom_concat(N, es, P)
    ;   sub_atom(N, B, 1, 0, y), B > 0, B1 is B - 1, sub_atom(N, B1, 1, _, C), \+ memberchk(C, [a, e, i, o, u])
    ->  sub_atom(N, 0, B, _, St), atom_concat(St, ies, P)
    ;   atom_concat(N, s, P)
    ).

%% Placed: Parent-Item, Parent `main' for the question's round, else the
%% text of the sentence that brought the noun the item defines.
aq_run(L, Text, Placed, Dropped, Calls, Rounds) :-
    nb_setval('$aq_calls', 0), nb_setval('$aq_asked', 0), nb_setval('$aq_rest_said', false),
    nb_setval('$aq_text', Text),
    retractall('$aq_claim'(_, _)),
    retractall('$aq_stray'(_)),
    expand_text(L, Text, Out),
    (   last(Out, Q-sentence(_, _, _, Xs, _)), Xs = [expanded(A0, Rs0)|_]
    ->  aq_as_definition(A0, Rs0, A, Rs),
        aq_run_rounds(L, Q, A, Rs, Placed, Dropped, Rounds)
    ;   aq_plain_question(Out, Q, A)
    ->  aq_run_rounds(L, Q, A, [], Placed, Dropped, Rounds)
    ;   Placed = [], Dropped = [dropped(Text, unread)], Rounds = 0
    ),
    nb_getval('$aq_calls', Calls).

aq_run_rounds(L, Q, A, Rs, Placed, Dropped, Rounds) :-
    aq_round(L, Q, A, Rs, main, Items1a, Dropped1, Terms, Defs, How),
    aq_done(A, Done),
    aq_context(Q, Items1a, Ctx),
    aq_rounds(L, Terms, 2, Done, Ctx, Placed2, Dropped2, Rounds),
    findall(I, member(_-I, Placed2), Items2),
    aq_relead(L, A, Defs, Q, Items1a, Items2, Items1),
    ( How == asked -> aq_mem_key(A, Q, main, K), aq_remember(K, Items1, Terms) ; true ),
    findall(main-I, member(I, Items1), Placed1),
    append(Placed1, Placed2, Placed0),
    aq_second(Placed0, Placed, Dropped3),
    append([Dropped1, Dropped2, Dropped3], Dropped).

%% A QUESTION THE READER DOES NOT READ (since 1.238.0): `Why is the sky
%% blue?', `How does a camel survive in the desert?', `How many stomachs
%% does a cow have?'. Where a model can be asked, the text's last sentence
%% ends in a question mark and has a noun of WordNet, the loop asks the
%% model the question as it stands: the action is find_answer(thing,
%% asked(NPs)), NPs the question's nouns, which are the round's topic. No
%% local tool answers such a question, and each sentence of the reply is
%% read and checked as any other. With no model the question is not read,
%% as before.
aq_plain_question(Out, Q, find_answer(thing, asked(NPs))) :-
    last(Out, Q-unread(_)), atom(Q), sub_atom(Q, _, 1, 0, '?'),
    answer_get(model, M), M \== off, aq_model_ready,
    aq_tokens(Q, Ws0), sort(Ws0, Ws),
    findall(np(N, sg, indef, []),
            ( member(W, Ws), atom_length(W, Len), Len >= 3, \+ aq_stop(W),
              once(aq_plain_noun(W, N, _)), \+ aq_stop(N) ), NPs0),
    sort(NPs0, NPs), NPs \== [].

%% THE SECOND OPINION (since 1.236.0; option second, on). Two versions of
%% rules over WordNet's definitions moved a held-out sample by one
%% sentence each: the definitions say little of what things do. So the
%% sentences of the answer that NO TOOL HOLDS WHOLE (the model's alone,
%% and those held by their core) are sent back to the model once, in one
%% call at the question's end and in a new conversation, each with a
%% number, and the model says true, false or unsure of each:
%%   true    a sentence that was the model's alone is item(T, [model],
%%           twice), said as `the model, and the model asked again; no
%%           tool checks it' (a core keeps its kind);
%%   false   the sentence is dropped(T, denied), and with it the items of
%%           the nouns it brought, dropped(T1, under(T));
%%   unsure, or no line for it: as it was.
%% It is the same model's word twice, not a tool's, and the source says
%% so. The call counts in the answer's Calls, and not against the option
%% calls. No model, no reply, or a stub with no reply for the round
%% `judge': nothing changes.
aq_second(Placed0, Placed, Dropped) :-
    (   answer_get(second, on), answer_get(model, M), M \== off,
        findall(T, ( member(_-item(T, [model|_], K), Placed0), aq_second_kind(K) ), Ts0),
        sort(Ts0, Ts), Ts \== [],
        aq_model_ready
    ->  aq_judge(Ts, Vs),
        aq_second_placed(Vs, Placed0, Placed1, Dropped1)
    ;   Vs = [], Placed1 = Placed0, Dropped1 = []
    ),
    aq_unread_settle(Vs, Placed1, Placed, Dropped2),
    append(Dropped1, Dropped2, Dropped).

%% The unread sentences kept for the second opinion: `true' keeps one,
%% anything else drops it.
aq_unread_settle(Vs, Placed0, Placed, Dropped) :-
    aq_judge_who(Who), ( Who == other -> K = agreed ; K = twice ),
    findall(dropped(T, unread),
            ( member(_-item(T, _, unread(asked)), Placed0), \+ memberchk(T-true, Vs) ), Dropped),
    findall(P-I, ( member(P-I0, Placed0),
                   (   I0 = item(T, S, unread(asked))
                   ->  memberchk(T-true, Vs), I = item(T, S, unread(K))
                   ;   I = I0
                   ) ), Placed).

%% No line of the judge: nothing changes, and since 1.238.0 the answer
%% says that the second opinion was asked and gave no reply (not under a
%% test's stub, which has a reply for the round `judge' or wants none).
aq_second_placed([], Placed, Placed, Dropped) :- !,
    (   catch(reason_live_stub(_, _, _), _, fail) -> Dropped = []
    ;   Dropped = [dropped('The second opinion', no_second)]
    ).
aq_second_placed(Vs, Placed0, Placed, Dropped) :-
    aq_judge_who(Who),
    findall(T, ( member(T-false, Vs), member(_-item(T, _, K), Placed0), aq_second_drops(K) ), Fs0),
    sort(Fs0, Fs),
    aq_second_gone(Placed0, Fs, Fs, Gone),
    findall(D, ( member(T, Fs), aq_second_why(Who, W), D = dropped(T, W)
               ; member(P-item(T1, _, _), Placed0), memberchk(T1, Gone), \+ memberchk(T1, Fs),
                 D = dropped(T1, under(P)) ), Dropped),
    findall(P-I, ( member(P-I0, Placed0), I0 = item(T, _, _), \+ memberchk(T, Gone),
                   aq_second_item(I0, Vs, Who, I) ), Placed).

%% Since 1.237.0 EVERY sentence of the model's but one a tool PROVED
%% (checked) is sent, the ones WordNet's definitions hold too: the model's
%% `false' of such a sentence does not drop it (a tool's reading and the
%% model's disagree, and neither is proved), it marks it disputed(Kind),
%% and its source says both. `A rooster lays eggs.' was held whole by a
%% loose rule through two versions; a second opinion that never saw it
%% could not say so.
aq_second_kind(K) :- K \== checked, K \== unread.

%% The kinds a `false' drops: the model's alone, and a core.
aq_second_drops(model).
aq_second_drops(core(_)).
aq_second_drops(head(_, _)).

aq_second_why(same, denied).
aq_second_why(other, denied(other)).

aq_second_item(item(T, S, unread(asked)), _, _, item(T, S, unread(asked))) :- !.
aq_second_item(item(T, [model], model), Vs, Who, item(T, [model], K)) :-
    memberchk(T-true, Vs), !, ( Who == other -> K = agreed ; K = twice ).
aq_second_item(item(T, S, K0), Vs, _, item(T, S, disputed(K0))) :-
    memberchk(T-false, Vs), \+ aq_second_drops(K0), !.
aq_second_item(I, _, _, I).

%% ANOTHER MODEL (since 1.237.0): where the environment names one,
%% REASON_LIVE_JUDGE_MODEL, other than the answering model's, the second
%% opinion is asked of it (the same API, key and address), and the
%% sources say `another model': kinds agreed and denied(other) where the
%% same model's are twice and denied.
aq_judge_who(Who) :-
    (   getenv('REASON_LIVE_JUDGE_MODEL', J), J \== '',
        \+ ( getenv('REASON_LIVE_MODEL', M), M == J )
    ->  Who = other
    ;   Who = same
    ).

aq_judge_ask(S, User, R) :-
    (   aq_judge_who(other), \+ catch(reason_live_stub(_, _, _), _, fail)
    ->  getenv('REASON_LIVE_JUDGE_MODEL', J),
        ( getenv('REASON_LIVE_MODEL', M0) -> true ; M0 = '' ),
        setup_call_cleanup(setenv('REASON_LIVE_MODEL', J),
                           catch(lv_ask(judge, S, User, R), _, fail),
                           ( M0 == '' -> unsetenv('REASON_LIVE_MODEL') ; setenv('REASON_LIVE_MODEL', M0) ))
    ;   catch(lv_ask(judge, S, User, R), _, fail)
    ).

%% The texts gone with the denied sentences: the items they brought, and
%% the items those brought.
aq_second_gone(Placed, [T|Ts], Seen, Gone) :- !,
    findall(T1, ( member(T-item(T1, _, _), Placed), \+ memberchk(T1, Seen) ), New0), sort(New0, New),
    append(Seen, New, Seen1), append(Ts, New, Ts1),
    aq_second_gone(Placed, Ts1, Seen1, Gone).
aq_second_gone(_, [], Gone, Gone).

aq_judge_system('You check sentences for a reasoning program. Each line has a number and a sentence. For each line write the number, a space, and one word: true if the sentence is true as a general fact, false if it is false, unsure if you cannot tell. Write one line for each sentence and nothing else.').

%% Sentences judged: T-true, T-false or T-unsure for each line the model
%% answered; [] where it did not answer.
aq_judge(Ts, Vs) :-
    findall(Line, ( nth1(I, Ts, T), format(atom(Line), '~w ~w', [I, T]) ), Lines),
    atomic_list_concat(Lines, '\n', User),
    aq_judge_system(S),
    (   aq_judge_ask(S, User, R0), atom(R0)
    ->  ( catch(nb_getval('$aq_calls', C), _, fail) -> C1 is C + 1, nb_setval('$aq_calls', C1) ; true ),
        atomic_list_concat(RLs, '\n', R0),
        findall(T-V, ( member(RL, RLs), aq_judge_line(RL, I, V), nth1(I, Ts, T) ), Vs)
    ;   Vs = []
    ).

aq_judge_line(RL, I, V) :-
    downcase_atom(RL, D), atom_codes(D, Cs0),
    aq_strip(Cs0, Cs1),
    aq_digits(Cs1, Ds, Rest), Ds = [_|_], number_codes(I, Ds),
    atom_codes(W, Rest),
    (   sub_atom(W, _, _, _, false) -> V = false
    ;   sub_atom(W, _, _, _, unsure) -> V = unsure
    ;   sub_atom(W, _, _, _, true) -> V = true
    ).

aq_digits([C|Cs], [C|Ds], Rest) :- code_type(C, digit), !, aq_digits(Cs, Ds, Rest).
aq_digits(Cs, [], Cs).

%% `What is food?' reads food as an adjective (find_answer of adj([food])):
%% where WordNet has the word as a noun, the question asks for the
%% definition of the noun, bare (`Food is ...').
aq_as_definition(find_answer(thing, question(copula(_, pos, wh(what), adj([W])))), _, A, Rs) :-
    atom(W), aq_senses(W, [_|_]), !,
    A = find_definition(np(W, sg, mass, [])),
    expand_action(A, expanded(_, Rs)).
aq_as_definition(A, Rs, A, Rs).

%% One question's round: the local answers, the model's reply checked, and
%% the nouns the kept sentences bring. Kind is main (the question) or
%% term(Sentence, Context) (a noun of an earlier round). How is local (a
%% local tool answered), recalled (the memory), asked (the model answered)
%% or alone (no model's reply).
aq_round(L, Q, A, Rs, Kind, Items, Dropped, Terms, Defs, How) :-
    aq_local(L, A, Rs, Local, Defs0),
    aq_topics(Kind, Q, A, Topics),
    aq_rank_defs(Defs0, Topics, Defs),
    (   Local == [], aq_recall(A, Q, Kind, Items0, Terms0)
    ->  Items = Items0, Terms = Terms0, Dropped = [], How = recalled
    ;   aq_ask(Kind, Local, Defs, Q, Ask),
        (   Ask == yes -> aq_prompt(Kind, Q, Local, User), aq_model(User, Reply)
        ;   Reply = Ask
        ),
        aq_replied(Reply, L, A, Kind, Q, Kept, MDropped, RText),
        aq_lead(L, A, Defs, Kind, Q, RText, Lead, LDropped),
        findall(I, member(kept(I, _, _), Kept), MItems),
        append([Local, Lead, MItems], Items),
        append(MDropped, LDropped, Dropped),
        findall(term(NP, S), ( member(kept(item(S, _, _), C, _), Kept), \+ '$aq_stray'(S),
                               aq_np(C, NP0), aq_term_worth(C, NP0),
                               aq_term_np(NP0, NP) ), Terms),
        (   Local \== [] -> How = local
        ;   atom(Reply), Reply \== no -> How = asked
        ;   How = alone
        )
    ).

%% What the model's reply gives: its sentences kept and dropped, and its
%% text for the choice of a sense; a failed call and a rest said.
aq_replied(no, _, _, _, _, [], [], '') :- !.
aq_replied(resting(S), _, _, _, Q, [], [dropped(Q, resting(S))], '') :- !.
aq_replied(failed(St), _, _, _, Q, [], [dropped(Q, no_reply(St))], '') :- !.
aq_replied(Reply, L, A, Kind, _, Kept, Dropped, Reply) :-
    ( aq_def_np(A, NP) -> true ; NP = none ),
    aq_topic(A, Kind, Topic),
    (   Kind = term(_, _) -> answer_get(term_sentences, Max) ; Max = inf ),
    aq_reply(L, NP, Topic, Max, Reply, Kept, Dropped).

%% The nouns a reply is about: the question's (its action's), and in a
%% later round the defined noun and the nouns of the sentence that brought
%% it.
aq_topic(A, Kind, Topic) :-
    aq_done(A, Ns0),
    (   Kind = term(S, _), '$aq_claim'(S, C)
    ->  findall(N, aq_np(C, np(N, _, _, _)), Ns1)
    ;   Ns1 = []
    ),
    append(Ns0, Ns1, Ns), sort(Ns, Topic).

%% A noun worth a round of its own: no noun too general to define (`thing',
%% `part', `action'), and no verb the reader took for a noun after `to'
%% (`flies to search for food': pp(to, np(search, sg, mass, []))).
aq_term_worth(C, np(N, _, _, _)) :-
    \+ aq_general(N),
    \+ ( aq_sub(pp(to, np(N, sg, mass, [])), C), catch(expand:ex_wn_offsets(verb, N, [_|_]), _, fail) ).

aq_general(N) :-
    memberchk(N, [thing, way, kind, type, sort, part, piece, place, time, state, action, activity, process,
                  result, object, purpose, task, effort, use, form, matter, case, fact, example, lot, side, end,
                  area, point, set, group, amount, quality, property, feature, aspect]).

aq_sub(X, X).
aq_sub(X, T) :- compound(T), T =.. [_|As], member(A, As), aq_sub(X, A).

%% A noun to define as it stood: a mass noun bare (`arithmetic'), any
%% other with `a'.
aq_term_np(np(N, _, D, _), NP) :- ( D == mass -> NP = np(N, sg, mass, []) ; NP = np(N, sg, indef, []) ).

%% The question's definition chosen again with the whole answer: the
%% question's words and every other item's.
aq_relead(L, A, Defs, Q, Items1, Items2, Items) :-
    (   Defs \== [], aq_def_np(A, NP),
        append(Pre, [item(_, [wordnet], definition)|Post], Items1)
    ->  append(Pre, Post, Rest), append(Rest, Items2, Others),
        aq_words(Q, W0), aq_context_more(W0, Others, Ws),
        aq_best_def(Defs, Ws, _, G),
        aq_gloss_sentence(L, NP, G, T),
        append(Pre, [item(T, [wordnet], definition)|Post], Items)
    ;   Items = Items1
    ).

%% The rounds after the question's: each a noun of the last round's kept
%% sentences that the answer has not defined, `terms' of them a round.
aq_rounds(_, [], _, _, _, [], [], 1) :- !.
aq_rounds(L, Terms0, R, Done, Ctx, Placed, Dropped, Rounds) :-
    answer_get(depth, Max),
    (   R > Max
    ->  Placed = [], Dropped = [], Rounds = 1
    ;   answer_get(terms, K),
        aq_new_terms(Terms0, Done, K, Terms),
        (   Terms == []
        ->  Placed = [], Dropped = [], Rounds = 1
        ;   findall(N, member(term(np(N, _, _, _), _), Terms), Ns), append(Done, Ns, Done1),
            aq_terms_round(L, Terms, Ctx, Placed1, Dropped1, Next),
            findall(I, member(_-I, Placed1), Items1),
            aq_context_more(Ctx, Items1, Ctx1),
            R1 is R + 1,
            aq_rounds(L, Next, R1, Done1, Ctx1, Placed2, Dropped2, Rounds1),
            Rounds is Rounds1 + 1,
            append(Placed1, Placed2, Placed),
            append(Dropped1, Dropped2, Dropped)
        )
    ).

aq_terms_round(_, [], _, [], [], []).
aq_terms_round(L, [term(NP, S)|Ts], Ctx, Placed, Dropped, Next) :-
    A = find_definition(NP),
    expand_action(A, expanded(_, Rs)),
    aq_np_text(L, NP, NT),
    format(atom(Q), 'What is ~w?', [NT]),
    aq_round(L, Q, A, Rs, term(S, Ctx), Items1, Dropped1, Next1, _, How),
    ( How == asked -> aq_mem_key(A, Q, term, K), aq_remember(K, Items1, Next1) ; true ),
    findall(S-I, member(I, Items1), Placed1),
    aq_terms_round(L, Ts, Ctx, Placed2, Dropped2, Next2),
    append(Placed1, Placed2, Placed),
    append(Dropped1, Dropped2, Dropped),
    append(Next1, Next2, Next).

%% The nouns not defined yet, each once, no more than K; no number's word.
aq_new_terms(Ts0, Done, K, Ts) :- aq_new_terms(Ts0, Done, K, [], Ts).

aq_new_terms([], _, _, _, []).
aq_new_terms(_, _, 0, _, []) :- !.
aq_new_terms([term(NP, S)|Ts0], Done, K, Seen, Ts) :-
    NP = np(N, _, _, _),
    (   ( memberchk(N, Done) ; memberchk(N, Seen) ; aq_number_word(N) )
    ->  aq_new_terms(Ts0, Done, K, Seen, Ts)
    ;   Ts = [term(NP, S)|Ts1], K1 is K - 1,
        aq_new_terms(Ts0, Done, K1, [N|Seen], Ts1)
    ).

aq_number_word(N) :- catch(expand:ex_nb_word(N, _), _, fail), !.
aq_number_word(one).

%% The nouns the question asks about: the answer defines them already.
aq_done(A, Done) :- findall(N, aq_np(A, np(N, _, _, _)), Done).

%% ---- the memory ------------------------------------------------------------

%% A definition is remembered by its noun, any other question by its text.
aq_mem_key(A, _, _, def(N)) :- aq_def_np(A, np(N, _, _, _)), !.
aq_mem_key(_, Q, _, q(K)) :- downcase_atom(Q, K).

aq_recall(A, Q, Kind, Items, Terms) :-
    answer_get(memory, on),
    ( Kind == main -> K0 = main ; K0 = term ),
    aq_mem_key(A, Q, K0, Key),
    '$aq_mem'(Key, Items0, Terms, Claims), !,
    findall(item(T, [memory|S], K), member(item(T, S, K), Items0), Items),
    forall(member(T-C, Claims), assertz('$aq_claim'(T, C))).

aq_remember(Key, Items, Terms) :-
    (   answer_get(memory, on), Items \== []
    ->  findall(T-C, ( member(item(T, _, _), Items), '$aq_claim'(T, C) ), Claims),
        retractall('$aq_mem'(Key, _, _, _)),
        assertz('$aq_mem'(Key, Items, Terms, Claims))
    ;   true
    ).

%% ---- the local tools -------------------------------------------------------

%% Local: the items of the tools that are no model's and no WordNet gloss;
%% Defs: WordNet's definitions.
aq_local(L, A, Rs, Local, Defs) :-
    (   memberchk(wordnet-found(Is), Rs)
    ->  findall(D, ( member(D, Is), D = definition(_, _, _) ), Defs)
    ;   Defs = []
    ),
    (   aq_claim_action(A, C)
    ->  aq_verdict(Rs, V),
        aq_verdict_items(L, C, V, Local)
    ;   memberchk(merged-answers(As), Rs)
    ->  findall(item(T, Ts, answer), ( member(answer(T, Ts), As), Ts \== [wordnet] ), Local)
    ;   findall(item(T, [Tool], answer), ( member(Tool-found(Is), Rs), Tool \== wordnet, member(answer(_, T), Is) ), Local)
    ).

aq_claim_action(A, C) :- A =.. [F, C], memberchk(F, [verify, check_truth, check_feasibility, check_possibility]).

%% A claim's verdict from the tools' results: the merge's, else each tool's.
aq_verdict(Rs, V) :-
    (   memberchk(merged-agreed(true, Ts, _), Rs) -> V = agrees(Ts)
    ;   memberchk(merged-agreed(false, Ts, _), Rs) -> V = disagrees(Ts)
    ;   memberchk(merged-disputed(true, Ts, _), Rs) -> V = agrees(Ts)
    ;   memberchk(merged-disputed(false, Ts, _), Rs) -> V = disagrees(Ts)
    ;   findall(T, ( member(T-found(_), Rs), T \== merged ), Ts1), Ts1 \== [] -> V = agrees(Ts1)
    ;   findall(T, ( member(T-false(_), Rs), T \== merged ), Ts2), Ts2 \== [] -> V = disagrees(Ts2)
    ;   V = not_known
    ).

aq_verdict_items(L, C, agrees(Ts), [item(T, Ts, proved)]) :- !,
    aq_write(L, C, '', T0), atom_concat('Yes. ', T0, T).
aq_verdict_items(L, C, disagrees(Ts), [item(T, Ts, disproved)]) :-
    aq_deny(C, D), !,
    aq_write(L, D, '', T0), atom_concat('No. ', T0, T).
aq_verdict_items(_, _, _, []).

aq_deny(copula(T, pos, S, P), copula(T, neg, S, P)).
aq_deny(C, D) :- C =.. [clause, V, T, pos|R], D =.. [clause, V, T, neg|R].

%% ---- the model -------------------------------------------------------------

%% Ask: yes, no, or resting(Seconds) where the model would be asked and
%% rests after a failed call (said once a question). Asked by option model:
%% enrich where no local answer came, needed where WordNet gave no gloss
%% either; a noun of a later round as needed asks. No more than `calls'
%% tries a question.
aq_ask(Kind, Local, Defs, Q, Ask) :-
    (   answer_get(model, M), M \== off,
        Local == [],
        (   M == needed -> Defs == []
        ;   Kind == main -> true
        ;   Kind = term(_, Ctx), \+ aq_fitting_def(Defs, Q, Ctx, _)
        ),
        nb_getval('$aq_asked', N), answer_get(calls, Max), N < Max
    ->  (   aq_model_ready -> Ask = yes
        ;   nb_getval('$aq_rest_said', false), catch(reason_live_resting(S), _, fail)
        ->  nb_setval('$aq_rest_said', true), Ask = resting(S)
        ;   Ask = no
        )
    ;   Ask = no
    ).

aq_model_ready :-
    catch(( use_module(library(reasoning/reason)), use_module(library(reasoning/live)) ), _, fail),
    catch(reason_live_ready, _, fail).

aq_system('You help a reasoning program that reads plain English. Answer in two to four short sentences. Each sentence says one fact: a subject, a verb and what follows it. Begin each sentence with its subject, a noun with a or the (A calculator ...). Say what the thing is and does, never what its word means. Use no pronouns, no commas, no brackets and no lists.').

aq_prompt(main, Q, Local, User) :-
    (   Local == []
    ->  format(atom(User), 'Question: ~w~nAnswer the question.', [Q])
    ;   findall(T, member(item(T, _, _), Local), Ts), atomic_list_concat(Ts, ' ', K),
        format(atom(User), 'Question: ~w~nKnown: ~w~nAnswer the question.', [Q, K])
    ).
%% A noun's prompt names the noun: with `the thing' alone a model answered
%% about the sentence's subject (`What is a device?' of `A calculator is a
%% small electronic device.' said what a calculator is).
aq_prompt(term(S, _), Q, _, User) :-
    (   sub_atom(Q, 0, 8, _, 'What is '), sub_atom(Q, 8, _, 1, NT)
    ->  sub_atom(NT, 0, 1, _, F0), sub_atom(NT, 1, _, 0, R0), upcase_atom(F0, F1), atom_concat(F1, R0, NTC),
        format(atom(User), 'Question: ~w~nThe sentence that names it: ~w~nAnswer about ~w only, not about its word. Begin each sentence with ~w.', [Q, S, NT, NTC])
    ;   format(atom(User), 'Question: ~w~nThe sentence that names it: ~w~nAnswer the question.', [Q, S])
    ).

%% One try, counted; a reply counted as a call. A call that failed gives
%% failed(Status), the status the live layer kept (none where no reply
%% came).
aq_model(User, Reply) :-
    nb_getval('$aq_asked', N), N1 is N + 1, nb_setval('$aq_asked', N1),
    aq_system(S),
    get_time(T0),
    (   catch(lv_ask(answer, S, User, R0), _, fail), atom(R0)
    ->  nb_getval('$aq_calls', C), C1 is C + 1, nb_setval('$aq_calls', C1),
        aq_trim(R0, Reply)
    ;   (   catch(reason_live_failure(St, T1), _, fail), T1 >= T0 -> true ; St = none ),
        Reply = failed(St)
    ).

%% The reply's sentences: kept(Item, Claim, Mined), or dropped(...). NP is
%% the noun phrase the round defines, or none.
%% Max: the sentences a noun's round keeps (option term_sentences, 2,
%% since 1.232.0), inf for the question's.
aq_reply(L, NP, Topic, Max, Reply, Kept, Dropped) :-
    aq_teach(L, reply, Reply),
    (   catch(mine_sentences(L, Reply, Ms0), _, fail)
    ->  maplist(aq_reread(L), Ms0, Ms1), aq_and_parts(L, Ms1, Ms)
    ;   Ms = []
    ),
    (   Ms == []
    ->  Kept = [], Dropped = [dropped(Reply, unread)]
    ;   aq_first_topic(NP, Max, Ms, Topic, Topic1),
        aq_sentences(Ms, L, NP, Topic1, Max, Kept, Dropped)
    ).

%% THE FIRST SENTENCE OF AN ANSWER IS ON THE TOPIC (since 1.241.0). The
%% answer to `Why do volcanoes erupt?' begins `The magma rises because
%% the magma is less dense than the surrounding rock.': the question
%% names no magma, and the loop dropped the sentence, and the next one,
%% as about another subject. Where the question asks for no definition
%% (no noun phrase is defined) and the reply is the question's own, the
%% subject of the reply's FIRST sentence is a noun of the topic too. A
%% noun too general to define is none (aq_general/1).
aq_first_topic(none, inf, [_-M|_], Topic, [N|Topic]) :-
    aq_read_claim(M, C),
    (   aq_subject(C, np(N0, _, _, _)) -> N = N0 ; once(aq_np(C, np(N, _, _, _))) ),
    atom(N), \+ aq_general(N), \+ memberchk(N, Topic), !.
aq_first_topic(_, _, _, Topic, Topic).

%% A PLAIN SENTENCE THE READER MISSES (since 1.235.0). The reader takes
%% `The sun gives light.' as the noun phrase `the sun gives' with the verb
%% `light', `A heart pumps blood.' as a noun phrase alone, and reads no `A
%% wrench turns a bolt.'. A sentence of the plain shape -- a subject (an
%% article or none, adjectives, a noun), a verb in -s that WordNet has, an
%% object or none, and one adposition phrase or none -- is read as that
%% clause where the writer writes the clause back as the very words
%% (aq_plain_read/3), and that reading stands where the reader read
%% nothing, a phrase, or another subject -- and, since 1.239.0, where the
%% reader's own reading does not say the words of the sentence
%% (aq_reading/4: `The whale lives in cold Arctic waters.' was read with
%% a subject of its own and written back in other words, and through
%% 1.238.0 the sentence was then not read at all).
%% A NUMBER IN DIGITS (since 1.239.0): the reader reads number words and
%% no digits, so a sentence with digits is read as its number words say
%% it (aq_number_words/2: `A piano has 88 keys.' as `A piano has
%% eighty-eight keys.').
aq_reread(L, S-M0, S-M) :-
    aq_number_words(S, Sn),
    (   Sn \== S, catch(mine_sentences(L, Sn, [_-Mn]), _, fail), \+ aq_number_head(Mn) -> M1 = Mn ; M1 = M0 ),
    (   aq_plain_read(L, S, C),
        aq_plain_head(C, N),
        (   \+ aq_read_subject(M1, N) -> true
        ;   aq_read_claim(M1, C0),
            %% since 1.244.0 a misreading too (`the hic sound': aq_misread/2)
            (   \+ aq_reading(L, C0, S, _) -> true ; aq_misread(C0, S) -> true ; aq_list_misread(C0, S) )
        ),
        catch(mine_ir(C, M2), _, fail), M2 = mined(_, _, _, [_|_], _)
    ->  M = M2
    ;   M = M1
    ).

aq_read_subject(M, N) :-
    aq_read_claim(M, C), aq_subject(C, np(N, _, _, _)), !.

aq_read_claim(mined(_, _, _, As, _), C) :-
    member(Act, As), Act =.. [F, C], memberchk(F, [store_fact, store_definition, store_rule]), !.
aq_read_claim(either([_-M|_]), C) :- aq_read_claim(M, C).

%% A reading of a sentence with digits in which a number is a noun's head
%% is no reading (`A centipede has 30 to 382 legs.': it has thirty, to
%% legs).
aq_number_head(M) :-
    aq_read_claim(M, C), aq_np(C, np(H, _, _, _)), aq_number_atom(H), !.

%% A number as the reader and the writer have it: an atom of number words
%% (eight, 'sixty-five', three_hundred).
aq_number_atom(A) :-
    atom(A), aq_tokens(A, Ts), Ts = [_|_],
    forall(member(T, Ts), aq_number_token(T)).

aq_number_token(T) :- memberchk(T, [hundred, thousand]), !.
aq_number_token(T) :- catch(expand:ex_nb_unit(T, _), _, fail), !.

%% A text with each number in digits as its words: 0 to 999 999, a comma
%% before each three digits of the thousands or none. A year stays
%% (aq_year/2), and so does a number with a point or a larger one.
aq_number_words(S, Sn) :-
    atom(S), atomic_list_concat(Ws, ' ', S),
    aq_number_walk(Ws, none, Ws1), Ws1 \== Ws, !,
    (   Ws = [W|_], Ws1 = [W1|R1], W1 \== W -> aq_cap(W1, W1c), Ws2 = [W1c|R1] ; Ws2 = Ws1 ),
    atomic_list_concat(Ws2, ' ', Sn).
aq_number_words(S, S).

aq_number_walk([], _, []).
aq_number_walk([W|Ws], Prev, [W1|Ws1]) :-
    (   aq_year(Prev, W) -> W1 = W ; aq_number_word(W, W1) ),
    aq_number_walk(Ws, W, Ws1).

%% A YEAR STAYS IN DIGITS: four digits with no comma, 1000 to 2100, after
%% a preposition of time (`The war ended in 1945.'). `A day has 1440
%% minutes.' has a number of minutes.
aq_year(Prev, W) :-
    atom(Prev), downcase_atom(Prev, P),
    memberchk(P, [in, since, until, by, during, from, before, after, around]),
    atom_codes(W, Cs), aq_digits(Cs, D, R), length(D, 4), aq_digit_groups(R, [], _),
    number_codes(N, D), N >= 1000, N =< 2100.

aq_number_word(W, W1) :-
    (   aq_number_value(W, N, Rest), aq_number_text(N, T)
    ->  atom_codes(RA, Rest), atom_concat(T, RA, W1)
    ;   W1 = W
    ).

%% A word of digits, with a comma before each three digits of its
%% thousands or none (`1,500', since 1.244.0), and the marks after it.
aq_number_value(W, N, Rest) :-
    atom_codes(W, Cs), aq_digits(Cs, D0, R0), D0 = [_|_],
    aq_digit_groups(R0, G, Rest), append(D0, G, Ds),
    forall(member(R, Rest), memberchk(R, [0'., 0',, 0';, 0':, 0'?, 0'!])),
    number_codes(N, Ds).

aq_digit_groups([0',, A, B, C|R], [A, B, C|G], Rest) :-
    aq_digit(A), aq_digit(B), aq_digit(C), \+ ( R = [X|_], aq_digit(X) ), !,
    aq_digit_groups(R, G, Rest).
aq_digit_groups(R, [], R).

aq_digit(C) :- C >= 0'0, C =< 0'9.

aq_digits([C|Cs], [C|Ds], Rest) :- C >= 0'0, C =< 0'9, !, aq_digits(Cs, Ds, Rest).
aq_digits(Cs, [], Cs).

aq_number_text(N, T) :- N =< 99, !, expand:ex_nb_text(N, T).
aq_number_text(N, T) :-
    N =< 999, !, H is N // 100, R is N mod 100, expand:ex_nb_text(H, HT),
    (   R =:= 0 -> atomic_list_concat([HT, hundred], ' ', T)
    ;   aq_hundred_tail(R) -> expand:ex_nb_text(R, RT), atomic_list_concat([HT, hundred, RT], ' ', T)
    ;   aq_number_hyphen(N, T)
    ).
aq_number_text(N, T) :-
    N < 100000, N mod 1000 =:= 0, !, K is N // 1000, expand:ex_nb_text(K, KT),
    atomic_list_concat([KT, thousand], ' ', T).
aq_number_text(N, T) :- N < 1000000, aq_number_hyphen(N, T).

%% A NUMBER THAT THE READER READS IN NO WORDS (since 1.244.0). The reader
%% reads `three hundred sixty-five days' and `three hundred thirteen
%% days', and no `two hundred four squares': after `hundred' it takes a
%% number's word that is an adjective's, and one to twelve, twenty,
%% thirty, forty and fifty are determiners. It reads no thousands with
%% hundreds after them. Such a number is ONE WORD with hyphens
%% (`two-hundred-four', `one-thousand-five-hundred'), which gets an
%% adjective's row for the question (aq_teach/3), as `sixty-five' is an
%% adjective to the reader: np(square, pl, indef, ['two-hundred-four']).
aq_hundred_tail(R) :- R >= 13, \+ memberchk(R, [20, 30, 40, 50]).

aq_number_hyphen(N, T) :-
    N >= 100, N < 1000000,
    K is N // 1000, R is N mod 1000,
    (   K > 0 -> aq_number_parts(K, KP), append(KP, [thousand], P1) ; P1 = [] ),
    aq_number_parts(R, P2),
    append(P1, P2, Ps), atomic_list_concat(Ps, '-', T).

%% The words of a number under a thousand.
aq_number_parts(0, []) :- !.
aq_number_parts(N, Ps) :-
    H is N // 100, R is N mod 100,
    (   H > 0 -> expand:ex_nb_text(H, HT), P1 = [HT, hundred] ; P1 = [] ),
    (   R > 0 -> expand:ex_nb_text(R, RT), P2 = [RT] ; P2 = [] ),
    append(P1, P2, Ps).

%% The hyphen words of a text's numbers in digits.
aq_hyphen_numbers(Text, Ts) :-
    atomic_list_concat(Ws, ' ', Text),
    findall(T, ( append(_, [P, W|_], [none|Ws]), \+ aq_year(P, W),
                 aq_number_value(W, N, _), N >= 100, aq_number_text(N, T),
                 sub_atom(T, _, 1, _, '-'), \+ sub_atom(T, _, 1, _, ' ') ), Ts).

aq_cap(A, C) :-
    sub_atom(A, 0, 1, _, F), sub_atom(A, 1, _, 0, R), upcase_atom(F, F1), atom_concat(F1, R, C).

%% TWO VERBS OF ONE SUBJECT (since 1.239.0). The reader reads `A glacier
%% carves and shapes the land.' as two clauses joined, the second with
%% the subject of the first, and the miner gives the two as parts
%% (several(and, Parts)); through 1.238.0 the loop took such a sentence
%% as not read. Each part is a sentence of its own, with its subject
%% said again, as the writer writes it (`A glacier carves.', `A glacier
%% shapes the land.'): each is checked alone, and the paragraph joins
%% two that stand side by side again (aq_joinable/3). Only where the two
%% clauses, written back, say the words of the sentence.
aq_and_parts(_, [], []).
aq_and_parts(L, [S-M|SMs], Out) :-
    (   aq_and_split(L, S, M, Parts) -> append(Parts, Out1, Out)
    ;   ( M = several(and, _) -> true ; aq_read_claim(M, Cm), aq_list_misread(Cm, S) ),
        aq_and_words(L, S, Parts)
    ->  append(Parts, Out1, Out)
    ;   aq_or_parts(L, S, M, Parts) -> Out = [S-either(Parts)|Out1]
    ;   Out = [S-M|Out1]
    ),
    aq_and_parts(L, SMs, Out1).

%% TWO VERBS JOINED BY `or' (since 1.243.0). `A trowel spreads mortar or
%% digs small holes.': the miner gives the two clauses as several(or,
%% Parts), and through 1.242.0 the loop took the sentence as not read.
%% The two are no two sentences as the parts of `and' are: the model
%% said neither `A trowel spreads mortar.' nor `A trowel digs small
%% holes.'. So the sentence stays ONE item, either(Parts), each part
%% with its text and its mined reading (aq_sentence_either/8). The
%% parts are the reader's own where its two clauses, written back, say
%% the words of the sentence (aq_or_split/4), or the words split at `or'
%% before a verb's form (aq_or_words/3: where the reader read nothing,
%% or a reading that takes the second verb for a noun, aq_list_misread/2:
%% `A whisk mixes ingredients or beats air into food.' read as mixes
%% ingredients or BEATS, a plural noun).
aq_or_parts(L, S, M, Parts) :-
    (   M = several(or, Rs), aq_or_split(L, S, Rs, Parts0) -> Parts = Parts0
    ;   \+ ( aq_read_claim(M, C), aq_reading(L, C, S, _), \+ aq_misread(C, S), \+ aq_list_misread(C, S) ),
        aq_or_words(L, S, Parts)
    ).

aq_or_split(L, S, Rs, Parts) :-
    Rs = [_, _|_],
    maplist(aq_part_claim, Rs, Cs0),
    Cs0 = [C1|Cs0r], aq_subject(C1, Subj), Subj = np(_, _, _, _),
    aq_tense(C1, Tense),
    forall(member(Cx, Cs0r), ( aq_tense(Cx, Tense), \+ aq_verb_subject(L, Cx) )),
    aq_reading(L, or(Cs0), S, _),
    maplist(aq_part_subject(Subj), Cs0, Cs),
    maplist(aq_part_text(L), Cs, Parts).

%% The words split at `or': the word after `or' is a verb's form that
%% SemCor has more often as a verb than as a noun -- in -s after a first
%% verb in -s, or the base after a plural subject and a base (`The
%% episodes focus on a topic or tell a story.') -- and the second part
%% is the first part's subject words and the words after `or'. Each part
%% is read alone, and the two are parts only where each reading says its
%% words and both have one subject.
aq_or_words(L, S, [T1-M1, T2-M2]) :-
    atom(S), sub_atom(S, _, 1, 0, '.'),
    atomic_list_concat(Ws, ' ', S),
    append(W1s, [or|W2s0], Ws), W1s = [_, _|_], W2s0 = [V2w|_],
    downcase_atom(V2w, V2l),
    append(SubjWs, [V1w|_], W1s), SubjWs = [_|_], downcase_atom(V1w, V1l),
    (   aq_v3(V2l, B2), aq_verb_base_more(B2), aq_v3(V1l, _) -> true
    ;   aq_verb_base_more(V2l), catch(expand:ex_wn_offsets(verb, V1l, [_|_]), _, fail),
        last(SubjWs, Sw), downcase_atom(Sw, Sl), aq_plain_noun(Sl, Sn, pl), Sn \== Sl
    ), !,
    atomic_list_concat(W1s, ' ', T1a), atom_concat(T1a, '.', T1),
    append(SubjWs, W2s0, W2s), atomic_list_concat(W2s, ' ', T2),
    aq_word_part(L, T1, M1, Subj), aq_word_part(L, T2, M2, Subj).

%% A READING THAT TAKES THE SECOND VERB FOR A NOUN OF A LIST (since
%% 1.243.0). `A whisk mixes ingredients or beats air into food.' was
%% read as a whisk that mixes ingredients or BEATS (a plural noun, with
%% `air into food' after it), and the writer writes that claim back in
%% the sentence's own words. Where the subject is singular, a list of
%% the claim has a bare plural noun, the sentence has that plural right
%% after `and' or `or' and a word after it that is no `of', and the
%% plural's word is a verb's form in -s of a word that SemCor has more
%% often as a verb than as a noun, the reading is none.
aq_list_misread(C, S) :-
    aq_subject(C, np(_, sg, _, _)),
    aq_sub(J, C), compound(J), ( J = and(Xs) ; J = or(Xs) ), is_list(Xs),
    member(X, Xs), compound(X), X = np(N, pl, indef, _), atom(N),
    aq_tokens(S, Ts), append(_, [Jw, W, Nx|_], Ts), memberchk(Jw, [and, or]),
    aq_v3(W, N), \+ memberchk(Nx, [of, and, or]),
    aq_pos_tag_sum(N, 2, Tv), aq_tag_sum(N, Tn), Tv > Tn, !.

%% THE WORDS SPLIT AT `and' (since 1.241.0). Where the reader's two
%% clauses are no parts (aq_and_split/4 refuses `The tilted surface
%% deflects air downward and produces lift.': the reader took `produces'
%% for a plural noun), the sentence's own words are split: the word after
%% `and' is a verb's form in -s, as the first verb is, and the second
%% part is the first part's subject words and the words after `and'
%% (`The tilted surface produces lift.'). Each part is read alone, and
%% the two are parts only where each reading says its words and both
%% have one subject.
aq_and_words(L, S, [T1-M1, T2-M2]) :-
    atom(S), sub_atom(S, _, 1, 0, '.'),
    atomic_list_concat(Ws, ' ', S),
    append(W1s, [and|W2s0], Ws), W1s = [_, _|_], W2s0 = [V2w|_],
    downcase_atom(V2w, V2l), aq_v3(V2l, _),
    append(SubjWs, [V1w|_], W1s), SubjWs = [_|_], downcase_atom(V1w, V1l), aq_v3(V1l, _), !,
    atomic_list_concat(W1s, ' ', T1a), atom_concat(T1a, '.', T1),
    append(SubjWs, W2s0, W2s), atomic_list_concat(W2s, ' ', T2),
    aq_word_part(L, T1, M1, Subj), aq_word_part(L, T2, M2, Subj),
    (   '$aq_part'(T1, T2, _) -> true ; assertz('$aq_part'(T1, T2, S)) ).

aq_word_part(L, T, M, Subj) :-
    catch(mine_sentences(L, T, [T-M0]), _, fail),
    aq_reread(L, T-M0, T-M),
    aq_read_claim(M, C), C =.. [clause, _, present, pos, Subj|_], Subj = np(_, _, _, _),
    aq_reading(L, C, T, _).

aq_and_split(L, S, several(and, Rs), Parts) :-
    Rs = [_, _|_],
    maplist(aq_part_claim, Rs, Cs0),
    Cs0 = [C1|Cs0r], aq_subject(C1, Subj), Subj = np(_, _, _, _),
    aq_tense(C1, Tense),
    forall(member(Cx, Cs0r), ( aq_tense(Cx, Tense), \+ aq_verb_subject(L, Cx) )),
    aq_reading(L, and(Cs0), S, _),
    maplist(aq_part_subject(Subj), Cs0, Cs1),
    aq_share_object(Cs1, Cs),
    maplist(aq_part_text(L), Cs, Parts),
    (   Parts = [T1-_, T2-_], \+ '$aq_part'(T1, T2, _) -> assertz('$aq_part'(T1, T2, S)) ; true ).

%% ONE OBJECT FOR TWO VERBS (since 1.240.0). The reader gives the object
%% of `carves and shapes the land' to the last verb alone, and `A glacier
%% carves.' is less than the model said. Where the first of two verbs has
%% no object and no adjunct, the second has an object, and EVERY frame
%% WordNet has for the first verb takes an object (carve: `Somebody ----s
%% something'), the object is the first verb's too: `A glacier carves the
%% land.'. A verb with a frame of no object keeps none (`The reeds
%% vibrate and produce sound.', `The diaphragm contracts ...').
aq_share_object([C1, C2], [C1s, C2]) :-
    C1 = clause(V1, T, P, S, none),
    C2 =.. [clause, _, _, _, _, O2|_], O2 = np(_, _, _, _),
    aq_transitive_only(V1), !,
    C1s = clause(V1, T, P, S, O2).
aq_share_object(Cs, Cs).

aq_transitive_only(V) :-
    atom(V), aq_verb_frames(V, Fs), Fs = [_|_],
    forall(member(F, Fs), memberchk(F, [5, 8, 9, 10, 11, 14, 15, 16, 17, 18, 19, 20, 21, 24, 25, 26, 29, 30, 31, 33])).

%% The frames of every sense of a verb, from WordNet's data.verb: after a
%% synset's pointers, `+ Frame Word' each, Word 00 for every word of the
%% synset or the place of one of them.
aq_verb_frames(V, Fs) :-
    (   '$aq_frames'(V, Fs0) -> Fs = Fs0
    ;   catch(expand:ex_wn_offsets(verb, V, Offs), _, fail), Offs = [_|_],
        catch(expand:ex_wn_dir(Dir), _, fail),
        atomic_list_concat([Dir, '/data.verb'], File),
        findall(F, ( member(Off, Offs), catch(aq_frames_at(File, Off, V, Fs1), _, fail), member(F, Fs1) ), Fs2),
        sort(Fs2, Fs0),
        assertz('$aq_frames'(V, Fs0)), Fs = Fs0
    ).

aq_frames_at(File, Off, V, Fs) :-
    setup_call_cleanup(open(File, read, S), ( stream_seek(S, Off), read_line_to_string(S, Line0) ), close(S)),
    atom_string(Line, Line0),
    ( sub_atom(Line, B, _, _, ' | ') -> sub_atom(Line, 0, B, _, Head) ; Head = Line ),
    atomic_list_concat(Parts0, ' ', Head), exclude(==(''), Parts0, Parts),
    Parts = [_, _, _, WC|R0],
    atom_concat('0x', WC, Hex), atom_number(Hex, NW),
    N2 is NW * 2, length(WL, N2), append(WL, [PC|R1], R0),
    findall(W, ( nth1(I, WL, W0), I mod 2 =:= 1, downcase_atom(W0, W) ), Words),
    atom_number(PC, NP), N4 is NP * 4, length(PL, N4), append(PL, FL, R1),
    ( nth1(Ix, Words, V) -> true ; Ix = 0 ),
    (   FL = [_|Fr] -> aq_frames_of(Fr, Ix, Fs) ; Fs = [] ).

aq_frames_of(['+', FA, WA|R], Ix, Fs) :- !,
    atom_number(FA, F), atom_concat('0x', WA, WH), atom_number(WH, W),
    (   ( W =:= 0 ; W =:= Ix ) -> Fs = [F|Fs1] ; Fs = Fs1 ),
    aq_frames_of(R, Ix, Fs1).
aq_frames_of(_, _, []).

aq_part_claim(mined(_, _, _, As, _), C) :- memberchk(store_fact(C), As).

%% TWO MISREADINGS THAT THE PARTS SHOWED (since 1.240.0, found by the
%% fourth held-out set and mended after its measure). `A seed contains a
%% tiny plant and stored food.' was read as contains and STORED, a verb
%% in the past, and said as `A seed stored food.'; `The tilted surface
%% deflects air downward and produces lift.' as the surface deflects and
%% PRODUCES (the plural of produce) lift, said as `Produces lift.'. So
%% the parts are of one tense, and a later part's own subject is no bare
%% plural that is a verb's form in -s. Such a sentence is not read.
aq_tense(copula(T, _, _, _), T) :- !.
aq_tense(C, T) :- compound(C), C =.. [clause, _, T|_].

aq_verb_subject(L, C) :-
    aq_subject(C, np(N, pl, indef, [])), atom(N),
    aq_np_text(L, np(N, pl, indef, []), W), aq_v3(W, _).

aq_part_subject(Subj, C0, C) :-
    (   aq_subject(C0, S0), S0 == same -> aq_set_subject(C0, Subj, C) ; C = C0 ).

aq_part_text(L, C, T-M) :-
    aq_subject(C, np(_, _, _, _)),
    catch(typology_write(L, C, T), _, fail), atom(T),
    catch(mine_ir(C, M), _, fail), M = mined(_, _, _, [_|_], _).

%% The claim the loop reads of a sentence (the measure's reading too): the
%% reader's, or the plain one where that has another subject.
aq_read(L, S0, C) :-
    findall(r(N, P), '$aq_row'(L, N, P), Before),
    aq_teach(L, reply, S0),
    (   aq_read_taught(L, S0, C0) -> R = read(C0) ; R = none ),
    forall(( '$aq_row'(L, N, P), \+ memberchk(r(N, P), Before) ), aq_untaught_row(L, N, P)),
    R = read(C).

%% The measure's reading has the rows that the loop gives the reader for
%% a reply's words (since 1.241.0), for the one sentence.
aq_read_taught(L, S0, C) :-
    aq_number_words(S0, S),
    (   aq_read_limited(L, S, C00),
        \+ ( S \== S0, aq_np(C00, np(H, _, _, _)), aq_number_atom(H) )
    ->  C0 = C00
    ;   C0 = none
    ),
    (   aq_plain_read(L, S, C1),
        aq_plain_head(C1, N),
        \+ ( C0 \== none, aq_subject(C0, np(N, _, _, _)), aq_reading(L, C0, S, _),
             \+ aq_misread(C0, S), \+ aq_list_misread(C0, S) )
    ->  C = C1
    ;   C0 \== none, C0 \= or(_), aq_reading(L, C0, S, _), \+ aq_misread(C0, S), \+ aq_list_misread(C0, S), C = C0
    ).

%% The measure's reading of a sentence by its head (since 1.242.0), where
%% aq_read/3 reads none: the head and its claim, with the rows of the
%% sentence's words.
aq_read_head(L, S0, S1, C) :- aq_read_head(L, S0, S1, C, _).

%% How is `same' where the head says all that the sentence says (a
%% comma in a list, `to' after `helps': since 1.243.0), and `less'.
aq_read_head(L, S0, S1, C, How) :-
    answer_get(heads, on),
    findall(r(N, P), '$aq_row'(L, N, P), Before),
    aq_teach(L, reply, S0),
    (   aq_head_read(L, S0, S10, Tail, _, _, C0, _)
    ->  ( Tail == same -> How0 = same ; How0 = less ), R = read(S10, C0, How0)
    ;   R = none
    ),
    forall(( '$aq_row'(L, N, P), \+ memberchk(r(N, P), Before) ), aq_untaught_row(L, N, P)),
    R = read(S1, C, How).

%% The measure's reading of a sentence of two parts that `or' joins
%% (since 1.243.0): each part's text and claim.
aq_read_either(L, S0, TCs) :-
    findall(r(N, P), '$aq_row'(L, N, P), Before),
    aq_teach(L, reply, S0),
    (   catch(mine_sentences(L, S0, [_-M0]), _, fail), aq_reread(L, S0-M0, _-M),
        aq_or_parts(L, S0, M, Parts),
        findall(T-C, ( member(T-Mp, Parts), aq_read_claim(Mp, C) ), TCs0), TCs0 = [_, _|_]
    ->  R = read(TCs0)
    ;   R = none
    ),
    forall(( '$aq_row'(L, N, P), \+ memberchk(r(N, P), Before) ), aq_untaught_row(L, N, P)),
    R = read(TCs).

aq_plain_read(L, S0, C) :-
    atom(S0), sub_atom(S0, _, 1, 0, '.'),
    aq_number_words(S0, S),
    aq_tokens(S, Toks),
    aq_plain_subject(Toks, Subj, Num, [Tv|R1]),
    append(Pre, [Tv|R1], Toks), last(Pre, Hw),
    aq_plain_verb(Num, Hw, Tv, V),
    aq_plain_object(R1, Obj, R2),
    (   R2 = [] -> C = clause(V, present, pos, Subj, Obj)
    ;   R2 = [P|R3], aq_prep(P), aq_plain_np(R3, PNP, []),
        C = clause(V, present, pos, Subj, Obj, [pp(P, PNP)])
    ),
    catch(typology_write(L, C, T), _, fail),
    (   aq_plain_same(T, S) -> true
    ;   Subj = of(_, _), aq_faithful(S, T, How), How \== other
    ), !.

%% The subject: a plain noun phrase, or (since 1.244.0) one with `of'
%% and a second after it (`The front pair of legs carries claws.': the
%% reader read `the front' that `pair of legs carries'). The writer
%% writes `legs' front pair' for it, so such a reading is held to the
%% sentence's words and not to their order (aq_faithful/3). Num is the
%% number of the head.
aq_plain_subject(Toks, Subj, Num, Rest) :-
    aq_plain_np(Toks, S1, R0), S1 = np(_, Num, _, _),
    (   Rest = R0, Subj = S1
    ;   R0 = [of|R1], aq_plain_np(R1, S2, Rest), Subj = of(S2, S1)
    ).

%% The verb: a form in -s, or (since 1.244.0) the base after a plural
%% subject (`The closed vocal cords produce the hic sound.'); the writer
%% must write the clause back as the very words. Not where the
%% subject's last word is itself a verb's form in -s of a word that is a
%% verb as often as a noun: `The spleen helps fight infection.' is no
%% `the spleen helps' that fight, and `The capybara lives near water.'
%% no `the capybara lives' that near water (the first cut read both so,
%% and four sentences of the seen sets were not read).
aq_plain_verb(_, _, Tv, V) :- aq_v3(Tv, V), !.
aq_plain_verb(pl, Hw, Tv, Tv) :-
    \+ memberchk(Tv, [be, do, are, were]),
    catch(expand:ex_wn_offsets(verb, Tv, [_|_]), _, fail),
    \+ ( aq_v3(Hw, B), aq_verb_base_more(B) ).

%% The noun of a plain reading's subject.
aq_plain_head(C, N) :-
    C =.. [clause, _, _, _, Subj|_],
    (   Subj = np(N, _, _, _) -> true ; Subj = of(_, np(N, _, _, _)) ).

%% The writer's text is the sentence, or differs from it only by a plural
%% the writer makes with -s where the sentence has the irregular one of
%% WordNet's noun.exc (`hoofs', `hooves': since 1.237.0).
aq_plain_same(T, S) :- T == S, !.
aq_plain_same(T, S) :-
    aq_spaced(T, N), aq_spaced(S, N),
    aq_tokens(T, Tt), aq_tokens(S, St),
    length(Tt, Len), length(St, Len),
    forall(nth1(I, Tt, Tw), ( nth1(I, St, Sw), ( Tw == Sw -> true ; aq_nexc(Sw, B), aq_unplural(Tw, B) ) )).

%% The words of a text as its spaces part them. The tokens leave out what
%% is no word (a number in digits): `A centipede has 30 to 382 legs.' has
%% the tokens of `A centipede has to legs.', and not its words.
aq_spaced(A, N) :-
    atomic_list_concat(Ws0, ' ', A), exclude(==(''), Ws0, Ws), length(Ws, N).

%% A plain noun phrase at the front of the tokens: an article or none,
%% words WordNet has as adjectives, a noun (its plural in -s, -es or
%% -ies). With no article a singular is a mass noun and a plural
%% indefinite.
aq_plain_np(Toks, np(N, Num, Det, Mods), Rest) :-
    (   Toks = [A|T1], memberchk(A, [a, an]) -> Art = indef
    ;   Toks = [the|T1] -> Art = def
    ;   T1 = Toks, Art = none
    ),
    aq_plain_adjs(T1, Mods0, T2),
    (   T2 = [W1, W2|Rest], aq_plain_noun(W2, N, Num), aq_plain_compound(W1, N), Mods1 = [n(W1)]
    ;   T2 = [W|Rest], aq_plain_noun(W, N, Num), Mods1 = []
    %% Since 1.243.0, last: a noun before a noun that WordNet has as no
    %% one entry (`the leaf stalk', `a major arcana group'); the writer
    %% must write the clause back as the very words.
    ;   T2 = [W1, W2|Rest], aq_plain_noun(W2, N, Num), N \== W1,
        \+ aq_number_token(W1),
        (   aq_plain_noun0(W1, W1, sg), \+ aq_v3(W1, _), \+ aq_verb_more(W1) -> true
        ;   '$aq_row'(_, W1, Pr), \+ memberchk(Pr, [adjective, bare, same])
        ),
        Mods1 = [n(W1)]
    ),
    \+ aq_number_atom(N),
    append(Mods0, Mods1, Mods),
    (   Art == none -> ( Num == sg -> Det = mass ; Det = indef )
    ;   Art == indef -> Num == sg, Det = indef
    ;   Det = def
    ).

%% Two nouns that WordNet has as one entry (`sewing_machine'): the first
%% is the second's noun modifier (since 1.238.0; the reader read `A sewing
%% machine makes clothes.' as a sewing THAT machine makes).
aq_plain_compound(W1, N) :-
    atomic_list_concat([W1, N], '_', E), aq_senses(E, [_|_]).

%% A number of two words with a hyphen (`twenty-two cards', since
%% 1.243.0: the tokens part it).
aq_plain_adjs([A, B|T], [AB|Mods], Rest) :-
    T = [_|_], aq_number_token(A), aq_number_token(B),
    atomic_list_concat([A, B], '-', AB), catch(expand:ex_wn_offsets(adj, AB, [_|_]), _, fail),
    aq_plain_adjs(T, Mods, Rest).
aq_plain_adjs([A|T], [A|Mods], Rest) :-
    T = [_|_], \+ aq_prep(A),
    (   catch(expand:ex_wn_offsets(adj, A, [_|_]), _, fail) -> true ; aq_participle(A) ),
    aq_plain_adjs(T, Mods, Rest).
aq_plain_adjs(T, [], T).

%% A verb's participle in -ed before a noun (`stored food', since
%% 1.241.0): a modifier as an adjective is, where the writer writes it
%% back.
aq_participle(A) :-
    atom_concat(B, ed, A), atom_length(B, Len), Len >= 2,
    (   V = B ; atom_concat(B, e, V) ; atom_concat(V0, i, B), atom_concat(V0, y, V) ),
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail), !.

%% The object's readings, each tried (since 1.238.0; through 1.237.0 the
%% first one stood, and `A loom holds long threads under tension.' had no
%% plain reading: WordNet has `threads' as a noun of its own, clothing,
%% which the writer does not write, and the plural of thread was not
%% tried).
aq_plain_object([], none, []) :- !.
aq_plain_object(R1, and([O1, O2]), R2) :- aq_plain_np(R1, O1, [and|R3]), aq_plain_np(R3, O2, R2).
%% `or' too (since 1.244.0: `A ladle scoops soup or stew from a pot.';
%% the reader read two clauses, the second alone with `from a pot').
aq_plain_object(R1, or([O1, O2]), R2) :- aq_plain_np(R1, O1, [or|R3]), aq_plain_np(R3, O2, R2).
aq_plain_object(R1, Obj, R2) :- aq_plain_np(R1, Obj, R2).
aq_plain_object(R1, none, R1).

%% A word's readings as a noun, the likelier first: where WordNet has the
%% word as it stands and as the plural of another noun (`threads' and
%% thread, `gas' and Ga), the noun that SemCor tags more; of two tagged
%% alike the word as it stands.
aq_plain_noun(W, N, Num) :-
    findall(K-r(N0, Num0), ( aq_plain_noun0(W, N0, Num0), aq_tag_sum(N0, T), K is -T ), KRs0),
    keysort(KRs0, KRs),
    member(_-r(N, Num), KRs).

aq_plain_noun0(W, W, sg) :- aq_senses(W, [_|_]), \+ aq_prep(W).
aq_plain_noun0(W, N, pl) :- aq_unplural(W, N), aq_senses(N, [_|_]).
aq_plain_noun0(W, N, pl) :- aq_nexc(W, N), aq_senses(N, [_|_]).

aq_tag_sum(N, T) :-
    (   catch(aq_tags(N, Tags), _, fail) -> aggregate_all(sum(C), member(_-C, Tags), T) ; T = 0 ).

aq_unplural(W, N) :- atom_concat(B, ies, W), atom_concat(B, y, N).
aq_unplural(W, N) :- atom_concat(N, es, W), sub_atom(N, _, 1, 0, E), memberchk(E, [s, x, z, h, o]).
aq_unplural(W, N) :- atom_concat(N, s, W), \+ sub_atom(N, _, 1, 0, s).

%% A verb's form in -s (`pumps', `carries', `fixes') and its base, a verb
%% of WordNet; not be, have or do, which the reader reads.
aq_v3(has, have) :- !.
aq_v3(W, V) :-
    aq_unplural(W, V), \+ memberchk(V, [be, have, do, ha, doe]),
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail), !.

aq_prep(P) :- memberchk(P, [in, on, at, to, with, from, by, for, of, near, under, over, through, into, across, around, behind, against, along, after, before]).

%% The topic is t(Core, Grown): Core the round's own nouns (aq_topic/3),
%% Grown those and the nouns of each sentence kept so far. Since 1.231.0
%% the reply's copulas are kept as its antecedents, Ante, N-Subject for
%% `Subject is a ... N': a later `the N' of the reply is that subject
%% (aq_refer/3).
aq_sentences(Ms, L, NP, Core, Max, Kept, Dropped) :-
    ( Max == inf -> Round = main ; Round = term ),
    aq_sentences_walk(Ms, L, NP, t(Core, Core), [], Round, Kept0, Dropped0),
    aq_best(Kept0, Max, Kept, Over),
    findall(dropped(T, enough), ( member(kept(item(T, _, _), C, _), Over), retractall('$aq_claim'(T, C)) ), Enough),
    append(Dropped0, Enough, Dropped),
    forall(member(O, Kept), aq_store(O)).

aq_sentences_walk([], _, _, _, _, _, [], []).
aq_sentences_walk([S-M|Ms], L, NP, t(Core, Grown), Ante, Round, Kept, Dropped) :-
    aq_sentence(L, NP, t(Core, Grown), Ante, Round, S, M, O),
    aq_tokens(S, STs),
    (   O = kept(item(KT, _, _), C, _)
    ->  Kept = [O|Kept1], Dropped = Dropped1,
        findall(N, aq_np(C, np(N, _, _, _)), Ns), append(Grown, Ns, Grown1),
        (   C == none -> Ante1 = [unread(STs), said(STs)|Ante]
        ;   ( aq_antecedent(C, H, X) -> A0 = [H-X] ; A0 = [] ),
            % a sentence read by its head names more than its claim has
            ( '$aq_headed'(KT) -> A1 = [unread(STs), said(STs)] ; A1 = [said(STs)] ),
            append([A0, A1, Ante], Ante1)
        )
    ;   Kept = Kept1, Dropped = [O|Dropped1], Grown1 = Grown,
        ( O = dropped(_, unread) -> Ante1 = [unread(STs), said(STs)|Ante] ; Ante1 = [said(STs)|Ante] )
    ),
    aq_sentences_walk(Ms, L, NP, t(Core, Grown1), Ante1, Round, Kept1, Dropped1).

%% A noun's round keeps its BEST Max sentences (since 1.233.0; option
%% term_sentences): a checked one first, then one WordNet's definitions
%% hold, then one checked by its kind, then by its core, then the model's
%% alone, each group in its order; the kept ones stay in the reply's
%% order. Through 1.232.0 its first Max.
aq_best(Kept, inf, Kept, []) :- !.
aq_best(Kept0, Max, Kept, Over) :-
    findall((R-I)-O, ( nth1(I, Kept0, O), O = kept(item(_, _, K), _, _), aq_kind_rank(K, R) ), RIs),
    keysort(RIs, Sorted), length(Sorted, Len), N is min(Max, Len),
    length(Best0, N), append(Best0, Rest0, Sorted),
    findall(I-O, member((_-I)-O, Best0), B1), keysort(B1, B2), findall(O, member(_-O, B2), Kept),
    findall(I-O, member((_-I)-O, Rest0), R1), keysort(R1, R2), findall(O, member(_-O, R2), Over).

aq_kind_rank(checked, 0) :- !.
aq_kind_rank(supported, 1) :- !.
aq_kind_rank(object(_), 1) :- !.
aq_kind_rank(example(_), 1) :- !.
aq_kind_rank(chain(_), 1) :- !.
aq_kind_rank(units(_), 1) :- !.
aq_kind_rank(kind, 2) :- !.
aq_kind_rank(twice, 3) :- !.
aq_kind_rank(agreed, 3) :- !.
aq_kind_rank(core(_), 4) :- !.
aq_kind_rank(head(_, _), 4) :- !.
aq_kind_rank(either(K, _), R) :- !, aq_kind_rank(K, R).
aq_kind_rank(model, 4) :- !.
aq_kind_rank(_, 5).

aq_sentence(L, NP, Topic, Ante, Round, S, either(Parts), O) :- !,
    (   aq_sentence_either(L, NP, Topic, Ante, Round, S, Parts, O0) -> O = O0
    ;   aq_unread(S, Topic, Round, O)
    ).
aq_sentence(L, NP, Topic, Ante, Round, S, M, O) :-
    (   M = mined(_, _, _, As, _), member(Act, As), Act =.. [F, C0],
        memberchk(F, [store_fact, store_definition, store_rule])
    ->  (   aq_reading(L, C0, S, Own), \+ aq_misread(C0, S), \+ aq_list_misread(C0, S)
        ->  aq_sentence_read(L, NP, Topic, Ante, Round, S, M, F, C0, Own, O)
        ;   aq_sentence_head(L, NP, Topic, Ante, Round, S, O0) -> O = O0
        ;   aq_unread(S, Topic, Round, O)
        )
    ;   M = mined(Act0, _, _, _, _)
    ->  %% A STATEMENT THAT THE READER TOOK FOR A PHRASE (since 1.243.0:
        %% `A bellows supplies air to a fire or a musical instrument.'
        %% read as one noun phrase, and dropped as a sentence that says
        %% no fact): it is a sentence not read, as any other.
        (   Act0 == phrase, aq_statement_words(S)
        ->  (   aq_sentence_head(L, NP, Topic, Ante, Round, S, O0) -> O = O0
            ;   aq_unread(S, Topic, Round, O)
            )
        ;   O = dropped(S, other)
        )
    ;   aq_sentence_head(L, NP, Topic, Ante, Round, S, O0) -> O = O0
    ;   aq_unread(S, Topic, Round, O)
    ).

%% A text that ends with a full stop and has a verb's form after its
%% first word: a statement by its words.
aq_statement_words(S) :-
    atom(S), sub_atom(S, _, 1, 0, '.'),
    aq_tokens(S, [_|Ts]),
    member(W, Ts),
    (   memberchk(W, [is, are, was, were, has, have, can, may, will, does, do]) -> true ; aq_v3(W, B), aq_verb_base_more(B) ), !.

%% A SENTENCE THE READER CANNOT READ (option unread; second, since
%% 1.240.0; drop through 1.239.0). The reader left 40 of the 451
%% sentences of three sets unread (`A luthier is a craftsperson.', `A
%% spider uses legs to catch prey.'), and the loop dropped each one. No
%% tool can check such a sentence: it has no claim. But the SECOND
%% OPINION can judge it as it judges a sentence no tool holds. So where
%% the sentence has a word of the round's topic (aq_unread_on_topic/2)
%% it is kept for the second opinion, item(S, [model], unread(asked)),
%% and at the question's end (aq_unread_settle/4):
%%   true    item(S, [model], unread(twice)), or unread(agreed) from
%%           another model: `the model, and the model asked again; the
%%           reader cannot read it, and no tool checks it';
%%   any other verdict, no line, or no second opinion at all (option
%%   second off, no model): dropped(S, unread), as before.
%% It brings no noun to a next round and joins with no sentence. Option
%% unread: drop drops every such sentence, and keep keeps every one
%% unjudged, item(S, [model], unread). Since 1.242.0 the reader's heads
%% are tried first (aq_sentence_head/7), and in the question's own round
%% a sentence with no word of the topic goes to the second opinion too
%% (option stray: keep).
aq_unread(S, Topic, Round, O) :-
    (   answer_get(unread, keep) -> O = kept(item(S, [model], unread), none, none)
    ;   answer_get(unread, second),
        ( aq_unread_on_topic(S, Topic) -> true ; Round == main, answer_get(stray, keep) )
    ->  O = kept(item(S, [model], unread(asked)), none, none)
    ;   O = dropped(S, unread)
    ).

%% By its words: a noun of the round's own among them, or its first noun
%% one that a kept sentence has.
aq_unread_on_topic(S, t(Core, Grown)) :-
    aq_tokens(S, Ts),
    (   Core == [] -> true
    ;   member(N, Core), atom(N), member(Tk, Ts), aq_same(Tk, N) -> true
    ;   member(Tk, Ts), \+ memberchk(Tk, [a, an, the]), aq_plain_noun(Tk, N1, _)
    ->  memberchk(N1, Grown)
    ).

%% A SENTENCE OF TWO PARTS THAT `or' JOINS (since 1.243.0; aq_or_parts/4).
%% Each part is a claim of its own for the checks, and the sentence is
%% one item with the MODEL'S OWN WORDS:
%%   a check holds ONE part   the sentence is held, for `P or Q' is true
%%                            where P is: item(S, Sources, either(Kind,
%%                            Part)), `..., by its part `P', one of two
%%                            that `or' joins';
%%   a check denies EVERY part  the sentence is dropped;
%%   any other case           the model's alone, item(S, [model], model).
%% A part that only its core holds holds nothing of the sentence. The
%% claim for the topic and the next rounds is the first kept part's; the
%% sentence stores no fact (neither part is said alone) and joins with
%% no other.
aq_sentence_either(L, NP, Topic, Ante, Round, S, Parts, O) :-
    findall(p(T1, R),
            ( member(T1-M1, Parts), M1 = mined(_, _, _, As, _), member(Act, As), Act =.. [F, C0],
              memberchk(F, [store_fact, store_definition, store_rule]),
              aq_reading(L, C0, T1, Own),
              aq_claim_outcome(L, NP, Topic, Ante, Round, T1, M1, F, C0, Own, R) ),
            PRs),
    length(Parts, Len), length(PRs, Len),
    PRs = [p(T1a, R1)|_],
    (   \+ ( member(p(_, R), PRs), R = kept(_, _, _, _, _) )
    ->  R1 = dropped(Why), O = dropped(S, Why)
    ;   R1 = dropped(Why1), memberchk(Why1, [about_word, off_topic])
    ->  O = dropped(S, Why1)
    ;   (   aq_or_halves(S),
            member(p(_, kept(V, Tk, _, _, _)), PRs), aq_kept_item(V, Tk, item(_, Src0, K0)),
            aq_kind_rank(K0, Rank), Rank =< 2
        ->  Src = Src0, Kind = either(K0, Tk)
        ;   Src = [model], Kind = model
        ),
        once(member(p(_, kept(_, _, C, _, Place)), PRs)),
        (   R1 = kept(_, T1k, _, _, _) -> aq_either_text(S, T1a, T1k, T) ; T = S ),
        O = kept(item(T, Src, Kind), C, none),
        ( '$aq_headed'(T) -> true ; assertz('$aq_headed'(T)) ),
        aq_kept_note(L, T, C, Place)
    ).

%% THE TWO PARTS ARE THE SENTENCE'S TWO HALVES only where `or' stands
%% before a verb (since 1.244.0). The reader gives `A ladle scoops soup
%% or stew from a pot.' as `A ladle scoops soup.' and `A ladle scoops
%% stew from a pot.': a check that holds the first would hold a
%% sentence that says more. So a part's check holds the sentence only
%% where the word after `or' is a verb's form of a word that SemCor has
%% more often as a verb than as a noun or an adjective.
aq_or_halves(S) :-
    aq_tokens(S, Ts), append(_, [or, V|_], Ts),
    (   aq_v3(V, B) -> aq_verb_more(B) ; aq_verb_more(V) ), !.

%% The text said: the model's sentence; where the loop changed the first
%% part's subject (`the tool' is the trowel), the new subject and the
%% rest of the model's sentence.
aq_either_text(S, T1, T1k, S) :- T1k == T1, !.
aq_either_text(S, T1, T1k, T) :-
    atomic_list_concat(W1, ' ', T1), atomic_list_concat(Wk, ' ', T1k), atomic_list_concat(Ws, ' ', S),
    aq_common_tail(W1, Wk, P1, Pk), P1 = [_|_], Pk = [_|_],
    append(P1, Rest, Ws), !,
    append(Pk, Rest, Wt), atomic_list_concat(Wt, ' ', T).
aq_either_text(S, _, _, S).

%% Two word lists without their longest common tail.
aq_common_tail(A, B, PA, PB) :-
    reverse(A, Ar), reverse(B, Br),
    aq_drop_same(Ar, Br, Ar1, Br1),
    reverse(Ar1, PA), reverse(Br1, PB).

aq_drop_same([X|A], [Y|B], A1, B1) :- X == Y, !, aq_drop_same(A, B, A1, B1).
aq_drop_same(A, B, A, B).

%% A SENTENCE READ BY ITS HEAD (option heads; on, since 1.242.0). The
%% reader reads no `A pangolin rolls into a ball when threatened.', no `A
%% spider uses legs to catch prey.', no `A stalactite is a mineral
%% formation hanging from a cave ceiling.': 47 of the 758 sentences of
%% five sets. But it reads `A pangolin rolls into a ball.', `A spider uses
%% legs.' and `A stalactite is a mineral formation.', and each of those is
%% a thing its sentence says: the sentence with words CUT that only add to
%% it. So where the reader reads no sentence S, the loop makes its HEADS
%% (aq_heads/2), the longest first, and reads each till one is read as its
%% own words say (aq_reading/4):
%%   a tail cut  before a word that begins a clause of time, reason or
%%               place (`when', `because', `until', `where', ...), before
%%               `to' and a verb (a purpose), before `than' (and `more
%%               strongly' before it), before a participle after a noun
%%               (`hanging', `marked', `called'), before `who', `that' or
%%               `which', or before a preposition (never `of');
%%   words out   `called X' before the verb (`An enzyme called luciferase
%%               speeds the reaction.'), the noun before a name (`The
%%               planet Mars has two moons.': Mars has), a range's numbers
%%               (`A tuba has three to six valves.': has valves);
%%   words in    `to' after `helps' (`A tendon helps move a joint.').
%% The head's claim is the sentence's claim for the topic, the checks and
%% the next rounds; the loop SAYS THE MODEL'S WHOLE SENTENCE. What a
%% check holds of the head it holds of that part only, and the source
%% says so: item(S, Sources, head(Kind, Head)), `the model, as WordNet's
%% definition says, for its part `A stalactite is a mineral formation.'
%% only; no tool checks the rest'. A head that no check holds leaves the
%% sentence the model's alone, item(S, [model], model), and a head that a
%% check DENIES drops the sentence. Such a sentence joins with no other
%% ('$aq_headed'/1: a joined sentence is written from the claims, and the
%% head's claim has not the cut words).
%% A cut is made by rules, and a rule is not the grammar. What keeps a
%% head a thing that its sentence says:
%%   no head of a sentence with a negation or a word that limits (`not',
%%     `never', `no', `only', `rarely', `without', `unless', `if',
%%     `except'), with a comma, or with a pronoun;
%%   no cut before a preposition where the words after hold `or', `each',
%%     `every', `per', `some', `few', `most' (`A deck has thirteen cards
%%     in each suit.' has no thirteen cards), nor where the head is `X is
%%     ADJECTIVE' (`A lentil is rich in protein.' is no `A lentil is
%%     rich.');
%%   no cut before a preposition, a participle or a relative word where
%%     the head has a superlative (`the largest animal on land' is no
%%     largest animal);
%%   no purpose cut where the head has a verb that takes a noun and an
%%     infinitive (`Heat causes ice to melt.' is no `Heat causes ice.').
%% Four heads a sentence at the most, each read within sixty million
%% inferences.
aq_sentence_head(L, NP, Topic, Ante, Round, S, O) :-
    answer_get(heads, on),
    aq_head_read(L, S, S1, Tail, M1, F, C0, Own), !,
    aq_claim_outcome(L, NP, Topic, Ante, Round, S1, M1, F, C0, Own, R),
    aq_head_outcome(L, R, S, S1, Tail, O).

aq_head_outcome(_, dropped(Why), S, _, _, dropped(S, Why)) :- !.
aq_head_outcome(L, kept(V, T1, C, M1, Place), S, S1, Tail, kept(Item, C, M1)) :-
    aq_head_text(Tail, S, S1, T1, T),
    aq_kept_item(V, T1, item(_, Src, K1)),
    (   K1 == model -> Item = item(T, Src, model)
    ;   Tail == same -> Item = item(T, Src, K1)
    ;   Item = item(T, Src, head(K1, T1))
    ),
    ( Tail == same -> true ; '$aq_headed'(T) -> true ; assertz('$aq_headed'(T)) ),
    aq_kept_note(L, T, C, Place).

%% The text said: the model's sentence; where the loop changed the head's
%% subject (`the device' is the calculator), the head as the loop says it
%% and the cut words after it.
aq_head_text(_, S, S1, T1, S) :- T1 == S1, !.
aq_head_text(Tail, _, _, T1, T) :-
    is_list(Tail), Tail \== [], atom_concat(B, '.', T1), !,
    atomic_list_concat([B|Tail], ' ', T0), atom_concat(T0, '.', T).
aq_head_text(_, _, _, T1, T1).

aq_head_read(L, S, S1, Tail, M, F, C0, Own) :-
    aq_heads(S, Hs),
    member(h(S1, Tail, Kind, Names), Hs),
    aq_head_mined(L, S1, Names, M0),
    M0 = mined(_, _, _, As, _), member(Act, As), Act =.. [F, C00],
    memberchk(F, [store_fact, store_definition, store_rule]),
    aq_name_claim(Names, C00, C0),
    ( C0 == C00 -> M = M0 ; catch(mine_ir(C0, M), _, fail) ),
    aq_reading(L, C0, S1, Own),
    \+ aq_misread(C0, S1), \+ aq_list_misread(C0, S1),
    aq_head_sound(Kind, C0), !.

%% The reader takes a first word `Mars' for the noun `mars' where it has
%% one: the claim has the name.
aq_name_claim([], C, C) :- !.
aq_name_claim(Names, C0, C) :-
    (   C0 = np(N, sg, mass, []), atom(N), member(Nm, Names), downcase_atom(Nm, N) -> C = name(Nm)
    ;   compound(C0) -> C0 =.. [F|As0], maplist(aq_name_claim(Names), As0, As), C =.. [F|As]
    ;   C = C0
    ).

%% A name that begins a head has a row for the time of the read (the
%% reader takes a first word with a capital for a name only where a table
%% has it).
aq_head_mined(L, S1, Names0, M) :-
    findall(N, ( member(N, Names0), \+ catch(typology:ty_name(L, _, N, _, _), _, fail) ), Names),
    setup_call_cleanup(forall(member(N, Names), typology_name_add(L, N)),
                       ( aq_head_mined(L, S1, M0), aq_reread(L, S1-M0, _-M) ),
                       forall(member(N, Names), typology_name_del(L, N))).

%% A head has a third of a sentence's budget: it is shorter, and a
%% sentence can have four.
aq_head_mined(L, S1, M) :-
    (   catch(call_with_inference_limit(once(typology_read(L, S1, IR)), 60000000, Lim), _, fail),
        Lim \== inference_limit_exceeded,
        catch(mine_ir(IR, M0), _, fail)
    ->  M = M0
    ;   M = unread
    ).

aq_head_sound(Kind, C0) :-
    \+ aq_sub(neg, C0),
    \+ ( Kind == prep, C0 = copula(_, _, _, P), \+ aq_head(P, np(_, _, _, _)) ).

%% The heads of a sentence, the longest first: h(Head, Tail, Kind, Names),
%% Tail the cut words (a list) or `mid' where words inside were changed,
%% Kind the cut's kind, Names the names that may begin the head.
aq_heads(S, Hs) :-
    atom(S), atom_concat(Body, '.', S),
    atomic_list_concat(Ws, ' ', Body), Ws = [_, _, _|_],
    \+ ( member(W, Ws), ( W == '' ; sub_atom(W, _, 1, _, Ch), memberchk(Ch, [',', ';', ':', '(', ')', '?', '!', '"']) ) ),
    maplist(downcase_atom, Ws, Ls),
    \+ ( member(X, Ls), ( aq_head_blocker(X) ; aq_pronoun(X) ; atom_concat(_, 'n\'t', X) ) ),
    aq_head_rewrite(Ws, Ws1, Names, Less),
    (   Ws1 \== Ws
    ->  aq_words_sentence(Ws1, SW),
        ( Less == no -> Whole = [h(SW, same, whole, Names)] ; Whole = [h(SW, mid, whole, Names)] )
    ;   Whole = []
    ),
    maplist(downcase_atom, Ws1, Ls1),
    length(Ws1, Len), Last is Len - 1,
    findall(I-Kind, ( between(2, Last, I0), I is Len + 1 - I0, I >= 2, I =< Last,
                      aq_head_cut(Ls1, I, Kind) ), Cuts),
    findall(h(S1, Tail, Kind, Names),
            ( member(I-Kind, Cuts), length(Hd, I), append(Hd, Tl, Ws1),
              last(Hd, End), downcase_atom(End, EndL), \+ aq_head_no_end(EndL),
              aq_words_sentence(Hd, S1),
              ( Ws1 == Ws -> Tail = Tl ; Tail = mid ) ),
            Cut),
    append(Whole, Cut, Hs0),
    aq_first_n(4, Hs0, Hs).

%% No head ends with a word that begins a thing (`over and', `a', `of').
aq_head_no_end(W) :-
    (   memberchk(W, [and, or, but, a, an, the, of, more, less, very, also, than, is, are]) -> true
    ;   aq_head_prep(W)
    ).

aq_words_sentence(Ws, S) :- atomic_list_concat(Ws, ' ', B), atom_concat(B, '.', S).

aq_head_blocker(X) :-
    memberchk(X, [not, never, no, only, rarely, seldom, hardly, barely, without, unless, if, except, nor, neither,
                  cannot, nobody, nothing, none, either]).

%% The words changed inside: every rewrite that fits, in turn. Less is
%% `no' where the new words say all that the sentence says (since
%% 1.243.0: `to' after `helps', a comma in a list), and `yes' where
%% words went out.
aq_head_rewrite(Ws0, Ws, Names, Less) :-
    aq_rw_range(Ws0, Ws1),
    aq_rw_called(Ws1, Ws2),
    aq_rw_name(Ws2, Ws3, Names),
    ( Ws3 == Ws0 -> Less = no ; Less = yes ),
    aq_rw_helps(Ws3, Ws4),
    aq_rw_list(Ws4, Ws).

%% A LIST WITH NO COMMA (since 1.243.0). `A tamarin eats insects fruit
%% and tree sap.', `The tundra supports mosses lichens and low shrubs.':
%% the reader reads the list with its comma. A plural noun right before
%% a noun's or an adjective's word, with `and' or `or' after and no
%% preposition between, gets a comma. Not after a verb that takes two
%% objects (WordNet's frame `Somebody ----s somebody something': `The
%% plant gives animals food and shelter.').
aq_rw_list(Ws0, Ws) :-
    append(Pre, [P, X|Rest], Ws0), Pre = [_, _|_],
    last(Pre, Vw), downcase_atom(Vw, Vwl), ( aq_v3(Vwl, _) -> true ; aq_verb_more(Vwl) ),
    downcase_atom(P, Pl), aq_plain_noun0(Pl, Pn, pl), Pn \== Pl,
    downcase_atom(X, Xl), X == Xl,
    \+ aq_prep(Xl), \+ aq_head_prep(Xl), \+ aq_function_word(Xl), \+ memberchk(Xl, [or, a, an, the, of, is, are]),
    (   aq_noun_word(Xl) -> true ; catch(expand:ex_wn_offsets(adj, Xl, [_|_]), _, fail) ),
    maplist(downcase_atom, Rest, Rl),
    append(Mid, [J|After], Rl), memberchk(J, [and, or]), After = [_|_],
    \+ ( member(M, Mid), ( aq_prep(M) ; aq_head_prep(M) ; memberchk(M, [and, or]) ) ),
    \+ ( member(V, Pre), downcase_atom(V, Vl), aq_v3(Vl, Vb), aq_verb_frames(Vb, Fs), memberchk(14, Fs) ), !,
    atom_concat(P, ',', Pc),
    append(Pre, [Pc, X|Rest], Ws).
%% Numbers in a list with no comma (since 1.244.0: `The lines carry
%% five seven and five syllables.'): a number's word right before a
%% number's word, after a verb, with `and' or `or' and a number after.
aq_rw_list(Ws0, Ws) :-
    append(Pre, [P, X|Rest], Ws0), Pre = [_, _|_],
    last(Pre, Vw), downcase_atom(Vw, Vwl), ( aq_v3(Vwl, _) -> true ; aq_verb_more(Vwl) ),
    aq_number_word_token(P), aq_number_word_token(X),
    Rest = [J, Y|_], downcase_atom(J, Jl), memberchk(Jl, [and, or]), aq_number_word_token(Y), !,
    atom_concat(P, ',', Pc),
    append(Pre, [Pc, X|Rest], Ws).
aq_rw_list(Ws, Ws).

%% `three to six valves', `30 to 382 legs': the range's numbers out; and
%% since 1.244.0 `six or seven played strings'.
aq_rw_range(Ws0, Ws) :-
    append(Pre, Rest, Ws0), aq_number_run(Rest, [_|_], [To|Rest1]), downcase_atom(To, Tl), memberchk(Tl, [to, or]),
    aq_number_run(Rest1, [_|_], Rest2), Rest2 = [_|_],
    \+ ( Pre \== [], last(Pre, P), aq_number_word_token(P) ), !,
    append(Pre, Rest2, Ws).
aq_rw_range(Ws, Ws).

aq_number_run([W|Ws], [W|Ns], Rest) :- aq_number_word_token(W), !, aq_number_run(Ws, Ns, Rest).
aq_number_run(Ws, [], Ws).

aq_number_word_token(W) :-
    downcase_atom(W, D),
    (   atom_codes(D, Cs), Cs = [_|_], forall(member(Cd, Cs), code_type(Cd, digit)) -> true
    ;   atomic_list_concat(Ps, '-', D), Ps = [_|_], forall(member(P, Ps), aq_number_token(P))
    ).

%% `An enzyme called luciferase speeds the reaction.': `called X' out
%% before a verb's form in -s.
aq_rw_called(Ws0, Ws) :-
    append(Pre, [C, _, V|Rest], Ws0), Pre = [_, _|_],
    downcase_atom(C, Cl), memberchk(Cl, [called, named]),
    downcase_atom(V, Vl), aq_v3(Vl, _), !,
    append(Pre, [V|Rest], Ws).
aq_rw_called(Ws, Ws).

%% `A tendon helps move a joint.': helps to move, where an article comes
%% after the verb (`helps water flow' has a noun there).
aq_rw_helps(Ws0, Ws) :-
    append(Pre, [H, V, A|Rest], Ws0),
    downcase_atom(H, Hl), memberchk(Hl, [helps, help]),
    downcase_atom(A, Al), memberchk(Al, [a, an, the]),
    downcase_atom(V, Vl), Vl == V,
    catch(expand:ex_wn_offsets(verb, Vl, [_|_]), _, fail), !,
    append(Pre, [H, to, V, A|Rest], Ws).
aq_rw_helps(Ws, Ws).

%% `The planet Mars has two moons.': the name alone, at the front, and
%% after the front `the planet' too.
aq_rw_name([The, N, Name|Rest], [Name|Rest], [Name]) :-
    downcase_atom(The, the), Rest = [_|_],
    downcase_atom(N, N), aq_plain_noun0(N, _, sg),
    aq_capital_word(Name), !.
aq_rw_name(Ws, Ws, []).

aq_capital_word(W) :-
    atom(W), sub_atom(W, 0, 1, _, C), char_type(C, upper),
    sub_atom(W, 1, _, 0, T), T \== '', \+ ( sub_atom(T, _, 1, _, C2), char_type(C2, upper) ).

%% A cut before the word at place I (the words before it are the head).
aq_head_cut(Ls, I, Kind) :-
    length(Hd, I), append(Hd, [W|Tl], Ls),
    aq_head_cut_kind(W, Hd, Tl, Kind), !.

aq_head_cut_kind(W, _, _, sub) :-
    memberchk(W, [when, because, until, where, while, as, although, though, since, whereas, once, whenever,
                  wherever, so]).
aq_head_cut_kind(to, Hd, [V|_], purpose) :-
    aq_verb_base_more(V),
    \+ ( member(H, Hd), ( aq_v3(H, B) -> true ; B = H ), aq_control_verb(B) ).
aq_head_cut_kind(than, Hd, _, than) :-
    \+ ( append(_, E, Hd), length(E, N), N =< 2, member(X, E), memberchk(X, [more, less]) ).
aq_head_cut_kind(W, _, Tl, than) :-
    memberchk(W, [more, less]), aq_first_n(3, Tl, T3), memberchk(than, T3).
aq_head_cut_kind(W, Hd, _, part) :-
    Hd = [_, _, _|_], last(Hd, P),
    ( aq_participle(W) ; aq_ing_form(W) ),
    \+ memberchk(P, [is, are, was, were, be, been, being, has, have, had, a, an, the, and, or]),
    once(aq_plain_noun(P, _, _)),
    \+ aq_head_superlative(Hd).
aq_head_cut_kind(W, Hd, _, rel) :-
    Hd = [_, _, _|_], memberchk(W, [who, that, which, whose, whom]),
    \+ aq_head_superlative(Hd).
aq_head_cut_kind(and, Hd, [V|_], and) :-
    (   aq_v3(V, B) -> aq_verb_more(B) ; aq_verb_more(V) ),
    last(Hd, E), \+ aq_wants_object(E),
    \+ ( member(H, Hd), ( aq_v3(H, B1) -> true ; B1 = H ), aq_together_word(B1) ).
aq_head_cut_kind(W, Hd, Tl, prep) :-
    aq_head_prep(W),
    \+ ( W == to, Tl = [V|_], aq_verb_base_more(V) ),
    \+ ( append(_, [or|AfterOr], [W|Tl]),
         \+ ( AfterOr = [X|_], ( memberchk(X, [a, an, the]) ; aq_head_prep(X) ) ) ),
    aq_first_n(3, Tl, T3),
    \+ ( append(_, [Q|After], T3), memberchk(Q, [each, every, per, some, few, rare, certain, most, many, several, average]),
         \+ ( Q == each, After = [other|_] ) ),
    \+ aq_head_superlative(Hd).

%% A CUT BEFORE `and' AND A VERB (since 1.243.0). `The moving air makes
%% the starlight flicker and change brightness.' says `The moving air
%% makes the starlight flicker.'. Not where the head has a word that
%% takes the two things together (`A whisk mixes water and dyes.'), nor
%% where the head would end with a verb that has its object after the
%% second verb (`A bat uses the echoes to locate and catch prey.').
aq_wants_object(E) :-
    ( aq_v3(E, B) -> true ; B = E ),
    aq_verb_more(B),
    aq_verb_frames(B, Fs), member(F, Fs), memberchk(F, [8, 9, 10, 11, 14, 15, 16, 17, 18, 19, 20, 21]), !.

aq_together_word(B) :-
    memberchk(B, [mix, combine, join, connect, link, separate, compare, blend, merge, between, together, both,
                  among, unite, bind, match, divide, split, share]).

aq_head_prep(W) :-
    memberchk(W, [in, on, at, into, onto, under, during, from, toward, towards, through, over, with, for, by,
                  across, around, above, below, between, near, inside, outside, along, against, among, within,
                  throughout, after, before, beneath, behind, beyond, upon, via, to]).

aq_head_superlative(Hd) :-
    member(W, Hd),
    (   memberchk(W, [most, least, first, last, main, chief, top, best, worst]) -> true
    ;   atom_concat(B, est, W), atom_length(B, Len), Len >= 3
    ), !.

aq_control_verb(B) :-
    memberchk(B, [cause, allow, enable, help, let, make, force, tell, ask, want, need, expect, require, lead, get,
                  permit, teach, prompt, signal, encourage, drive, trigger, order, invite, urge, train, warn,
                  advise, remind, persuade, stimulate, induce, direct, instruct, compel, motivate, push,
                  prepare, set, take]).

%% A word that is a verb's base more than a noun (SemCor's counts).
aq_verb_base_more(V) :-
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail),
    \+ memberchk(V, [a, an, the]),
    aq_pos_tag_sum(V, 2, Tv), aq_tag_sum(V, Tn), Tv >= Tn.

%% A word that SemCor has as a verb, and more often than as a noun or as
%% an adjective (`change', `produce'; not `low', `plant').
aq_verb_more(V) :-
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail),
    aq_pos_tag_sum(V, 2, Tv), Tv > 0,
    aq_pos_tag_sum(V, 1, Tn), Tv > Tn,
    aq_pos_tag_sum(V, 3, Ta), aq_pos_tag_sum(V, 5, Ts), Tv > Ta + Ts.

%% A verb's form in -ing (`hanging', `entering', `using').
aq_ing_form(W) :-
    atom_concat(B, ing, W), atom_length(B, Len), Len >= 2,
    (   V = B ; atom_concat(B, e, V) ; sub_atom(B, _, 1, 0, X), atom_concat(V, X, B), sub_atom(V, _, 1, 0, X) ),
    catch(expand:ex_wn_offsets(verb, V, [_|_]), _, fail), !.

%% A word's SemCor count as a verb (2) or another part of speech, from
%% cntlist.rev's `word%2:' lines.
aq_pos_tag_sum(W, Pos, Sum) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_tags'(Dir, pos(Pos, W), [_-Sum0]) -> Sum = Sum0
    ;   (   Dir \== none, atom_concat(Dir, '/cntlist.rev', F), exists_file(F),
            format(atom(P), '~w%~w:', [W, Pos]),
            catch(aq_tag_lines(F, P, Lines), _, fail)
        ->  findall(C, ( member(Line, Lines), split_string(Line, ' ', '', [_, _, CS|_]),
                         atom_string(CA, CS), atom_number(CA, C) ), Cs),
            sum_list(Cs, Sum0)
        ;   Sum0 = 0
        ),
        assertz('$aq_tags'(Dir, pos(Pos, W), [0-Sum0])), Sum = Sum0
    ).

%% A READING THAT TAKES THE VERB FOR A NOUN (since 1.242.0). The reader
%% read `The device mixes fuel with air for an engine.' as the device
%% MIXES (a noun phrase, plural) that FUEL (a verb). Where the claim's
%% subject is a plural noun with a noun before it, the sentence has that
%% plural right before the claim's verb, the plural's word is a verb's
%% form in -s of a word that SemCor has more often as a verb than as a
%% noun (`mixes', `catches'; not `legs', `arms'), and the claim's verb is
%% a noun's word too (`fuel', `prey': the object of the other reading;
%% `The two hard wing covers protect the body.' has no other reading),
%% the reading is none, and the sentence is read by its head or is not
%% read.
aq_misread(C, S) :-
    C =.. [clause, V, _, _, np(N, pl, _, Mods)|_], atom(V), atom(N),
    is_list(Mods), memberchk(n(_), Mods),
    aq_tokens(S, Ts), append(_, [W, V|_], Ts),
    aq_v3(W, N),
    aq_senses(V, [_|_]),
    aq_pos_tag_sum(N, 2, Tv), aq_tag_sum(N, Tn), Tv > Tn, !.

%% THE NOUN AFTER A NEW NOUN READ AS AN ADVERB (since 1.243.0; found by
%% the seventh held-out set and mended after its measure). `The closed
%% vocal cords produce the hic sound.': `hic' got a noun's row as a word
%% of no table before a noun's word, and the reader then read `the hic'
%% as the object and `sound' as an adverb. Where the claim has an adverb
%% whose word is a noun's and stands right after a word with a row of
%% this question, the reading is none.
aq_misread(C, S) :-
    aq_sub(adv(X), C), atom(X),
    aq_tokens(S, Ts), append(_, [W, X|_], Ts),
    '$aq_row'(_, W, P), \+ memberchk(P, [adjective, bare, same]),
    once(aq_plain_noun0(X, _, _)), !.

aq_sentence_read(L, NP, Topic, Ante, Round, S, M, F, C0, Own, O) :-
    aq_claim_outcome(L, NP, Topic, Ante, Round, S, M, F, C0, Own, R),
    (   R = dropped(Why) -> O = dropped(S, Why)
    ;   R = kept(V, T, C, M1, Place),
        aq_kept_item(V, T, Item),
        O = kept(Item, C, M1),
        aq_kept_note(L, T, C, Place)
    ).

%% What the loop does with a claim of a sentence S: dropped(Why), or
%% kept(Verdict, Text, Claim, Mined, Place), Place on (the topic) or stray.
aq_claim_outcome(L, NP, Topic, Ante, Round, S, M, F, C0, Own, R) :-
    (   aq_unword(C0, NP, C1) -> Said = again
    ;   aq_about_word(C0) -> Said = drop, C1 = C0
    ;   C1 = C0, Said = as_is
    ),
    (   Said \== drop, aq_refer(C1, Ante, NP, C) -> true ; C = C1 ),
    (   Said == drop
    ->  R = dropped(about_word)
    ;   aq_topic_place(C, Topic, Ante, Round, Place),
        (   Place == off
        ->  R = dropped(off_topic)
        ;   aq_said(L, Own, C0, C, S, T),
            aq_check(F, C, T, V),
            (   V = disagrees(Ts) -> R = dropped(disagrees(Ts))
            ;   V = reversed(X, Y) -> R = dropped(reversed(X, Y))
            ;   ( ( Said == again ; C \== C1 ) -> aq_write(L, C, T, TW), aq_mined(L, TW, M1) ; M1 = M ),
                R = kept(V, T, C, M1, Place)
            )
        )
    ).

aq_kept_note(L, T, C, Place) :-
    assertz('$aq_claim'(T, C)),
    ( Place == stray -> assertz('$aq_stray'(T)) ; true ),
    aq_lead_note(L, T, C).

%% A SENTENCE ABOUT ANOTHER SUBJECT IN THE QUESTION'S OWN ROUND (option
%% stray; keep, since 1.242.0; drop through 1.241.0). The loop dropped a
%% sentence of the reply whose subject is no noun of the topic and no
%% part, whole or kind of one (aq_on_topic/3). In five sets of replies
%% that a model wrote in earnest it dropped fifteen sentences so, and
%% each one is true and of its answer: `A touchscreen displays
%% information.' in an answer about a smartphone (WordNet has no
%% touchscreen among a telephone's parts), `A tear gland releases tears.'
%% of why onions make people cry, `A shoot grows upward.' of how a seed
%% grows. The model wrote each as an answer to the question itself. So in
%% the question's own round such a sentence is kept as any other (its
%% checks, its second opinion), and is marked: it brings NO NOUN to a
%% next round (the loop asks about no touchscreen). A noun's round drops
%% it as before: there the model wrote of one noun, and a sentence about
%% another is no part of that noun's two sentences. Option stray: drop
%% drops it in every round.
aq_topic_place(C, Topic, Ante, Round, Place) :-
    (   aq_on_topic(C, Topic, Ante) -> Place = on
    ;   Round == main, answer_get(stray, keep) -> Place = stray
    ;   Place = off
    ).

%% THE READING SAYS THE WORDS OF THE SENTENCE (since 1.238.0). The loop
%% says a model's sentence as the writer writes its claim back, and the
%% first sentences a model wrote in earnest (tools/answer/earnest1.txt)
%% came back damaged three times in 146: the reader had read `A loom
%% holds long threads under tension.' as a loom THAT holds long, which
%% threads; the writer wrote `A loom that holds long threads under
%% tension.'. So the claim's own text is held to the sentence
%% (aq_faithful/3):
%%   same   the words are the sentence's (a plural of noun.exc apart):
%%          as before;
%%   words  the content words are the sentence's and the writer moved
%%          them (`the rest of the body', `the body's rest'): the claim
%%          stands, and the sentence is said in the MODEL'S OWN WORDS
%%          where the loop changed nothing of the claim;
%%   other  the writer's text has a word the sentence has not, or lacks
%%          one (the `that' of a relative clause the reader made up): the
%%          reading is not the sentence's, and the sentence is not read.
%% A sentence with a pronoun is not held to it (the reader says the
%% pronoun's noun: pronoun), nor one the writer does not write. Since
%% 1.239.0 a sentence with a number in digits is held to its number
%% words, and is `words'.
aq_reading(L, C0, S0, Own) :-
    aq_number_words(S0, S),
    (   aq_tokens(S, St), member(P, St), aq_pronoun(P) -> Own = pronoun
    ;   catch(typology_write(L, C0, T0), _, fail), atom(T0)
    ->  aq_faithful(S, T0, Own0), Own0 \== other,
        ( S0 \== S -> Own = words ; Own = Own0 )
    ;   Own = same
    ).

%% The text the loop says of a sentence. Where the writer's text has the
%% sentence's words in another order (or the sentence has a number in
%% digits) and the loop changed nothing of the claim, the model's own
%% sentence. Since 1.239.0 also where the loop changed the SUBJECT alone
%% (aq_refer/4: `The instrument shows the positions of stars on a flat
%% plate.', the instrument an astrolabe): the new subject and the rest of
%% the model's sentence (`An astrolabe shows the positions of stars on a
%% flat plate.'; through 1.238.0 the writer's `An astrolabe shows stars'
%% positions on a flat plate.'). In every other case the writer's text.
%% And since 1.239.0 the model's own sentence where the writer's has the
%% same words too: they can differ by a capital (`Arctic') or a plural
%% (`hooves').
aq_said(L, Own, C0, C, S, T) :-
    (   memberchk(Own, [same, words]), C == C0 -> T = S
    ;   memberchk(Own, [same, words]), aq_resubject(L, C0, C, S, T0) -> T = T0
    ;   aq_write(L, C, S, T)
    ).

%% The two subjects are of one number, or the verb's form would not fit.
aq_resubject(L, C0, C, S, T) :-
    aq_subject(C0, Old), Old = np(_, Num, _, _), aq_subject(C, New), New = np(_, Num, _, _), New \== Old,
    aq_set_subject(C0, New, C1), C1 == C,
    aq_np_text(L, Old, OT), aq_np_text(L, New, NT),
    atom_length(OT, Len), sub_atom(S, 0, Len, _, Front),
    downcase_atom(Front, Fl), downcase_atom(OT, Fl),
    sub_atom(S, Len, _, 0, Rest), sub_atom(Rest, 0, 1, _, ' '),
    aq_cap(NT, NTc), atom_concat(NTc, Rest, T).

aq_pronoun(P) :- memberchk(P, [it, its, they, them, their, he, him, his, she, her, this, these, those, we, you, i]).

aq_faithful(S, T, How) :-
    (   aq_plain_same(T, S) -> How = same
    ;   aq_tokens(S, St), aq_tokens(T, Tt),
        aq_content(St, Sc0), aq_content(Tt, Tc0),
        msort(Sc0, Sc), msort(Tc0, Tc), Sc == Tc
    ->  How = words
    ;   How = other
    ).

%% A text's tokens without the words the writer may move or change: the
%% articles, `of' and the `s' of a possessive, `not' and the `t' of a
%% short form (`doesn't', `does not'; `can't', `cannot').
aq_content([], []).
aq_content([W, t|Ws], [B|Cs]) :- aq_short_form(W, B), !, aq_content(Ws, Cs).
aq_content([W|Ws], Cs) :- memberchk(W, [a, an, the, of, s, not, t]), !, aq_content(Ws, Cs).
aq_content([cannot|Ws], [can|Cs]) :- !, aq_content(Ws, Cs).
aq_content([W|Ws], [W|Cs]) :- aq_content(Ws, Cs).

aq_short_form(can, can) :- !.
aq_short_form(won, will) :- !.
aq_short_form(W, B) :-
    atom_concat(B, n, W),
    memberchk(B, [does, do, did, is, are, was, were, has, have, had, could, would, should]).

aq_kept_item(agrees(Ts), T, item(T, [model|Ts], checked)) :- !.
aq_kept_item(kind(Ts), T, item(T, [model|Ts], kind)) :- !.
aq_kept_item(supported, T, item(T, [model, wordnet], supported)) :- !.
aq_kept_item(core(CT), T, item(T, [model, wordnet], core(CT))) :- !.
aq_kept_item(object(O), T, item(T, [model, wordnet], object(O))) :- !.
aq_kept_item(example(V), T, item(T, [model, wordnet], example(V))) :- !.
aq_kept_item(chain(P), T, item(T, [model, wordnet], chain(P))) :- !.
aq_kept_item(units(P), T, item(T, [model, wordnet], units(P))) :- !.
aq_kept_item(_, T, item(T, [model], model)).

aq_mined(L, T, M) :-
    (   catch(mine_sentences(L, T, [_-M0|_]), _, fail) -> M = M0 ; M = none ).

%% THE MEASURE'S READING HAS THE MINER'S BUDGET (since 1.240.0). The
%% miner gives a sentence 200 million inferences and then leaves it
%% unread; aq_read/3 read with no limit, and the reader took four minutes
%% over `The open lattice gives ice a larger volume than liquid water for
%% the same mass.' (it reads it in the end, and the loop never did).
aq_read_limited(L, S, C) :-
    catch(call_with_inference_limit(once(typology_read(L, S, C)), 200000000, Lim), _, fail),
    Lim \== inference_limit_exceeded.

aq_store(kept(_, _, M)) :- answer_get(store, on), M \== none, !, ignore(expand_mined(M, _)).
aq_store(_).

%% ---- the checks ------------------------------------------------------------

%% V: agrees(Tools), disagrees(Tools), kind(Tools) (the head of the
%% predicate proved), supported (WordNet's definition holds every content
%% word), or not_known.
%% A NUMBER IS HELD ONLY WHERE A DEFINITION SAYS IT (since 1.239.0). The
%% tools hold `A deck has cards.' (WordNet has the card as a part of the
%% deck) and no check sees a number: through 1.238.0 `A deck has
%% fifty-three cards.' was checked as the true sentence is, and `one' and
%% `two' are no words of a definition's check at all. So a claim with a
%% number is held as it stands only where a definition of its subject
%% says that number before the noun (a deck is `a pack of 52 playing
%% cards', a spider has `eight legs': aq_number_said/1). Any other is
%% checked WITHOUT its number, and a check that holds that sentence holds
%% the claim's core, never the claim (core(`A piano has keys.') of `A
%% piano has 88 keys.': the number is the model's). A claim that says
%% ZERO of a thing has no such core (`A shark has zero bones.' is no `A
%% shark has bones.'; through 1.238.0 it was checked by that). The text
%% of a sentence with digits is checked in its number words.
aq_check(F, C, T0, V) :-
    aq_number_words(T0, T),
    (   aq_unnumber(C, C1), C1 \== C
    ->  aq_check_numbered(F, C, T, C1, V0)
    ;   aq_check_whole(F, C, T, V0)
    ),
    aq_unit_verdict(C, V0, V1),
    aq_and_verdict(F, C, V1, V).

%% TWO OBJECTS THAT `and' JOINS ARE CHECKED APART (since 1.245.0). `A
%% cormorant has dark feathers and a hooked bill.' says `A cormorant
%% has dark feathers.' and `A cormorant has a hooked bill.'. Where no
%% check holds the sentence whole (a core by its words is no such
%% check: `A spider has legs and wings.' was the core of `A spider has
%% eight legs and six wings.'), each object's sentence goes to the
%% checks alone: every one held whole holds the sentence (supported, or
%% agrees(Tools) where the tools proved every one); a check that denies
%% one denies the sentence; one or more held whole, as it stands or
%% without its object's modifiers, holds a core: that part's own text
%% (`A cormorant has dark feathers.', `The curlew has a bill.'), and
%% the answer says that the rest is the model's.
aq_and_verdict(F, C, V0, V) :-
    (   \+ aq_holds_whole(V0), V0 \= disagrees(_), V0 \= reversed(_, _),
        C =.. [clause, Vb, Te, P, S, and(Os)|Rest], Os = [_, _|_],
        expand_get(lang, L),
        findall(R, ( member(O, Os), O = np(_, _, _, _), aq_and_part(F, L, Vb, Te, P, S, O, Rest, R) ), Rs),
        length(Os, N), length(Rs, N)
    ->  (   member(denied(Ts), Rs) -> V = disagrees(Ts)
        ;   forall(member(R, Rs), R = whole(_, agrees(_)))
        ->  findall(T, ( member(whole(_, agrees(Ts)), Rs), member(T, Ts) ), Ts0), sort(Ts0, Ts1), V = agrees(Ts1)
        ;   forall(member(R, Rs), R = whole(_, _)) -> V = supported
        ;   member(R, Rs), ( R = whole(CT, _) ; R = plain(CT) ) -> V = core(CT)
        ;   V = V0
        )
    ;   V = V0
    ).

%% One object's sentence: whole(Text, Verdict) where a check holds it
%% whole, plain(Text) where a check holds it whole without the
%% object's modifiers (`The curlew has a bill.' of `a long curved
%% bill'), denied(Tools), or none. A core by words alone holds nothing
%% here.
aq_and_part(F, L, Vb, Te, P, S, O, Rest, R) :-
    Ci =.. [clause, Vb, Te, P, S, O|Rest],
    (   catch(typology_write(L, Ci, Ti), _, fail), atom(Ti), aq_check(F, Ci, Ti, Vi)
    ->  (   Vi = disagrees(Ts) -> R = denied(Ts)
        ;   aq_holds_whole(Vi) -> R = whole(Ti, Vi)
        ;   O = np(Y, Num, Det, [_|_]), \+ aq_number_atom(Det),
            Cp = clause(Vb, Te, P, S, np(Y, Num, Det, [])),
            catch(typology_write(L, Cp, Tp), _, fail), atom(Tp),
            aq_check_whole(F, Cp, Tp, Vp), aq_holds_whole(Vp)
        ->  R = plain(Tp)
        ;   R = none
        )
    ;   R = none
    ).

%% ---- units -----------------------------------------------------------------

%% A NUMBER OF UNITS IS COMPUTED FROM THE DEFINITIONS (since 1.245.0).
%% WordNet says how many of one unit are another in its definitions
%% (`equal to 4 quarts', `a period of 10 years', `1/24th of a day', `one
%% twelfth of a foot', `two pints equal one quart'). A claim `one X has
%% K Ys' of two units (aq_unit_claim/4) is held where K is a number
%% that the definitions give: the definition's own, or a product or a
%% quotient along a chain of three steps or fewer (a gallon is 4 quarts
%% of 2 pints: 8 pints; a century is 100 years and a decade 10: 10
%% decades). The kind is units(Path), `as WordNet's definitions of the
%% units say'; a claim that another check holds whole keeps its kind.
%% A claim is DENIED, disagrees([units]), only where a definition says
%% the number of Ys in an X DIRECTLY and the claim's number is none of
%% those: `A week has five days.' A number that only a chain gives
%% denies nothing (a noun's senses mix in a chain: the Swedish mile of
%% 10 km would deny `A mile has 1,609 meters.').
aq_unit_verdict(C, V0, V) :-
    (   aq_unit_claim(C, X, Y, K),
        findall(V1-P, aq_unit_value(X, Y, 3, V1, P), VPs0), sort(VPs0, VPs), VPs \== []
    ->  (   memberchk(K-Path, VPs)
        ->  ( aq_holds_whole(V0) -> V = V0 ; V = units(Path) )
        ;   member(_-[_], VPs), V0 \= disagrees(_)
        ->  V = disagrees([units])
        ;   V = V0
        )
    ;   V = V0
    ).

%% `An X has K Ys', `An X is K Ys', `K Ys make an X': X and Y units
%% (nouns with a sense of WordNet's files of quantities, 23, or times,
%% 28), K a whole number of 2 or more, and no other word.
aq_unit_claim(C, X, Y, K) :-
    (   C = clause(V, present, pos, np(X, sg, _, []), O), memberchk(V, [have, contain, include, comprise, hold, equal, last, span])
    ;   C = clause(V, present, pos, np(X, sg, _, []), O, []), memberchk(V, [have, contain, include, comprise, hold, equal, last, span])
    ;   C = copula(present, pos, np(X, sg, _, []), O)
    ;   C = clause(V, present, pos, O, np(X, sg, D, [])), memberchk(V, [make, equal, form]), memberchk(D, [indef, one])
    ),
    O = np(Y, pl, Det, Mods), atom(X), atom(Y), X \== Y,
    (   memberchk(Det-K, [a_thousand-1000, a_hundred-100]) -> true
    ;   aq_np_number(O, Toks), aq_words_number(Toks, K)
    ),
    K >= 2,
    ( is_list(Mods) -> forall(member(M, Mods), aq_number_atom(M)) ; true ),
    ( aq_number_atom(Det) -> true ; memberchk(Det, [indef, def, mass, a_thousand, a_hundred]) ),
    aq_unit_noun(X), aq_unit_noun(Y), !.

aq_unit_noun(N) :-
    aq_senses(N, Ss), member(sense(_, _, _, F, _, _), Ss), memberchk(F, [23, 28]), !.

%% The number of a number's words: [three, hundred, sixty, five] is
%% 365, [one, thousand, four, hundred, forty] 1440.
aq_words_number(Toks, K) :- Toks = [_|_], aq_words_number(Toks, 0, 0, K).

aq_words_number([], Tot, Cur, K) :- K is Tot + Cur.
aq_words_number([a|Ts], Tot, 0, K) :- !, aq_words_number(Ts, Tot, 1, K).
aq_words_number([hundred|Ts], Tot, Cur, K) :- !, C1 is max(Cur, 1) * 100, aq_words_number(Ts, Tot, C1, K).
aq_words_number([thousand|Ts], Tot, Cur, K) :- !, T1 is Tot + max(Cur, 1) * 1000, aq_words_number(Ts, T1, 0, K).
aq_words_number([T|Ts], Tot, Cur, K) :-
    catch(expand:ex_nb_unit(T, V), _, fail), C1 is Cur + V, aq_words_number(Ts, Tot, C1, K).

%% One X is V Ys, by Depth steps or fewer; Path says how ([4-quart,
%% 2-pint], [100-year, per(10-year)]). A step is 2 or more, so a chain
%% goes from a larger unit to a smaller one and ends.
aq_unit_value(X, Y, _, V, [V-Y]) :- aq_unit_direct(X, Y, V).
aq_unit_value(X, Y, Depth, V, [V1-Z|P]) :-
    Depth > 1, D1 is Depth - 1,
    aq_unit_step(X, Z, V1), Z \== Y,
    aq_unit_value(Z, Y, D1, V2, P), V is V1 * V2.
aq_unit_value(X, Y, Depth, V, P) :-
    Depth > 1, D1 is Depth - 1,
    aq_unit_said(Y, inv(V2, Z)), Z \== X,
    aq_unit_value(X, Z, D1, V1, P1), V is V1 * V2, append(P1, [V2-Y], P).
aq_unit_value(X, Y, Depth, V, [V1-U, per(V2-U)]) :-
    Depth > 1,
    aq_unit_step(X, U, V1), U \== Y, aq_unit_step(Y, U, V2),
    V1 > V2, V1 mod V2 =:= 0, V is V1 // V2.

%% One X is V Ys by a definition: X's own (`equal to V Ys'), or Y's
%% (`one Vth of an X', `V Ys equal one X').
aq_unit_direct(X, Y, V) :- aq_unit_said(X, fwd(V, Y)).
aq_unit_direct(X, Y, V) :- aq_unit_said(Y, inv(V, X)).

%% The smaller units that X's own definitions name.
aq_unit_step(X, Z, V) :- aq_unit_said(X, fwd(V, Z)).

%% What a unit's definitions say, each once a process (the notes are
%% '$aq_unit'(Noun, Facts)).
aq_unit_said(N, Q) :-
    (   '$aq_unit'(N, Qs) -> true
    ;   findall(Q0, aq_unit_gloss_fact(N, Q0), Qs0), sort(Qs0, Qs), assertz('$aq_unit'(N, Qs))
    ),
    member(Q, Qs).

aq_unit_gloss_fact(N, Q) :-
    aq_senses(N, Ss), member(sense(_, _, _, F, G0, _), Ss), memberchk(F, [23, 28]),
    ( sub_atom(G0, B, _, _, '"') -> sub_atom(G0, 0, B, _, G1) ; G1 = G0 ),
    aq_unit_tokens(G1, Toks),
    (   aq_unit_anchor(Toks, Rest), aq_unit_list(Rest, Q1)
    ;   append(_, [num(V), w(W), w(equal), num(1), w(U0)|_], Toks), aq_unit_word_noun(W, N),
        aq_unit_word_noun(U0, U), Q1 = inv(V, U)
    ),
    Q1 =.. [Kind, V1, U1], integer(V1), V1 >= 2, U1 \== N, aq_unit_noun(U1),
    Q =.. [Kind, V1, U1].

%% Where a definition's quantities begin: at its first word, or after
%% `equal to', `equivalent to', `period of', `span of', `containing'.
aq_unit_anchor(Toks, Toks).
aq_unit_anchor(Toks, Rest) :- append(_, [w(A), w(to)|Rest], Toks), memberchk(A, [equal, equivalent]).
aq_unit_anchor(Toks, Rest) :- append(_, [w(A), w(of)|Rest], Toks), memberchk(A, [period, span]).
aq_unit_anchor(Toks, Rest) :- append(_, [w(containing)|Rest], Toks).

%% A quantity, and each one that `or' joins to it: `12 inches or a
%% third of a yard', `365 (or 366) days'.
aq_unit_list(Toks, Q) :-
    aq_unit_quantity(Toks, Qs, Rest),
    (   member(Q, Qs)
    ;   Rest = [w(or)|Rest1], aq_unit_list(Rest1, Q)
    ).

aq_unit_quantity([num(V1), w(or), num(V2), w(W)|R], [fwd(V1, U), fwd(V2, U)], R) :- aq_unit_word_noun(W, U), !.
aq_unit_quantity([num(V), w(consecutive), w(W)|R], [fwd(V, U)], R) :- aq_unit_word_noun(W, U), !.
aq_unit_quantity([num(V), w(W)|R], [fwd(V, U)], R) :- aq_unit_word_noun(W, U), !.
aq_unit_quantity([A, frac(V), w(of), w(Art), w(W)|R], [inv(V, U)], R) :-
    memberchk(A, [num(1), w(a), w(an)]), memberchk(Art, [a, an, the]), aq_unit_word_noun(W, U), !.
aq_unit_quantity([frac(V), w(of), w(Art), w(W)|R], [inv(V, U)], R) :-
    memberchk(Art, [a, an, the]), aq_unit_word_noun(W, U), !.

%% A definition's word as a unit's noun (`feet' is the foot).
%% The singular first: WordNet has `days' and `years' as entries of
%% their own (a time of life).
aq_unit_word_noun(W, N) :-
    atom_codes(W, [C|_]), \+ aq_digit(C),
    (   aq_plain_noun(W, N0, _), N0 \== W, aq_unit_noun(N0) -> N = N0
    ;   aq_base(W, N0), N0 \== W, aq_unit_noun(N0) -> N = N0
    ;   aq_unit_noun(W) -> N = W
    ), !.

%% A definition's words: w(Word), num(V) for a whole number in digits
%% (a comma before each three) or in words, frac(V) for `twelfth',
%% `1/60th', `60th'. A number with a point is a word (no number of
%% whole units), and so is a number after `approximately' or `about'.
aq_unit_tokens(G, Toks) :-
    downcase_atom(G, G1), atom_codes(G1, Cs0),
    findall(C1, ( member(C0, Cs0), ( memberchk(C0, [0'(, 0'), 0';]) -> C1 = 0'  ; C1 = C0 ) ), Cs),
    atom_codes(G2, Cs), atomic_list_concat(Ws0, ' ', G2), exclude(==(''), Ws0, Ws),
    maplist(aq_unit_token, Ws, Ts0), aq_unit_runs(Ts0, Toks).

aq_unit_token(W0, T) :-
    ( atom_concat(W, ',', W0) -> true ; W = W0 ),
    (   atom_codes(W, Cs), aq_digits(Cs, D, R0), D = [_|_], aq_digit_groups(R0, G, []), append(D, G, Ds)
    ->  number_codes(V, Ds), T = num(V)
    ;   aq_unit_frac(W, V) -> T = frac(V)
    ;   memberchk(W, [hundred, thousand]) -> T = w(W)
    ;   catch(expand:ex_nb_word(W, V), _, fail) -> T = num(V)
    ;   T = w(W)
    ).

aq_unit_frac(W, V) :-
    memberchk(W-V, [half-2, third-3, quarter-4, fourth-4, fifth-5, sixth-6, seventh-7, eighth-8, ninth-9,
                    tenth-10, twelfth-12, sixteenth-16, twentieth-20, sixtieth-60, hundredth-100,
                    thousandth-1000]), !.
aq_unit_frac(W, V) :-
    atom_codes(W, Cs0), ( append("1/", Cs, Cs0) -> true ; Cs = Cs0 ),
    aq_digits(Cs, D, R), D = [_|_], ( R = "th" ; R = [], Cs \== Cs0 ), !,
    number_codes(V, D).

%% `one thousand' is num(1000), `three hundred sixty-five' num(365); a
%% number after `approximately' or `about' is no number here.
aq_unit_runs([], []).
aq_unit_runs([w(A), num(_)|Ts], [w(A)|Rs]) :- memberchk(A, [approximately, about, nearly, almost, roughly]), !, aq_unit_runs(Ts, Rs).
aq_unit_runs([num(A), w(hundred), num(B)|Ts], Rs) :- B < 100, !, V is A * 100 + B, aq_unit_runs([num(V)|Ts], Rs).
aq_unit_runs([num(A), w(M)|Ts], Rs) :- memberchk(M-F, [hundred-100, thousand-1000]), !, V is A * F, aq_unit_runs([num(V)|Ts], Rs).
aq_unit_runs([T|Ts], [T|Rs]) :- aq_unit_runs(Ts, Rs).

%% Since 1.240.0 a number is held too where the KNOWLEDGE BASE proves
%% the claim (it holds a fact as it was told, with its number: `A robot
%% has seven arms.' proves no eight), and where a definition says the
%% number in OTHER WORDS (aq_number_forms/2: `a single wheel' is one
%% wheel, `two pairs of legs' four legs, `a pair of wings' two). A held
%% number's claim is checked as it stands and, where no check holds that
%% (the definition's words are not the claim's), without its number: the
%% number is the definition's, so a check that holds the rest holds the
%% claim.
aq_check_numbered(F, C, T, C1, V) :-
    (   aq_number_held(C)
    ->  aq_check_whole(F, C, T, V0),
        (   ( aq_holds_whole(V0) ; V0 = disagrees(_) ; V0 = reversed(_, _) ) -> V = V0
        ;   aq_unnumbered_text(C1, CT), aq_check_whole(F, C1, CT, V1), aq_holds_whole(V1) -> V = V1
        ;   V = V0
        )
    ;   aq_np(C, NP0), aq_np_number(NP0, [zero]) -> V = not_known
    ;   aq_unnumbered_text(C1, CT)
    ->  aq_check_whole(F, C1, CT, V1),
        (   aq_holds_whole(V1) -> V = core(CT)
        ;   V1 == not_known, aq_core_holds(C1, CT) -> V = core(CT)
        ;   V = V1
        )
    ;   V = not_known
    ).

aq_unnumbered_text(C1, CT) :-
    expand_get(lang, L), catch(typology_write(L, C1, CT), _, fail), atom(CT).

aq_number_held(C) :-
    (   aq_number_said(C) -> true
    ;   aq_verify(C, agrees(Ts)), memberchk(kb, Ts)
    ).

aq_holds_whole(V) :- memberchk(V, [agrees(_), kind(_), supported, chain(_), object(_), example(_), units(_)]).

%% The claim without its number is a core, and is held as a core is
%% (aq_core/2: one word of the subject's definition will do).
aq_core_holds(Core, CT) :-
    Core =.. [clause|_],
    (   aq_verify(Core, agrees(_)) -> true
    ;   aq_core_support(Core, CT) -> true
    ;   aq_held_whole(Core, CT)
    ).

%% A claim without its numbers: a number where an article stands gives
%% the indefinite article, a number among the modifiers goes.
aq_unnumber(T, T) :- \+ compound(T), !.
aq_unnumber(np(N, Num, Det, Mods), np(N1, Num, Det1, Mods1)) :- !,
    aq_unnumber(N, N1),
    ( aq_number_atom(Det) -> Det1 = indef ; Det1 = Det ),
    (   is_list(Mods) -> exclude(aq_number_atom, Mods, Mods0), maplist(aq_unnumber, Mods0, Mods1)
    ;   Mods1 = Mods
    ).
aq_unnumber(T, T1) :- T =.. [F|As], maplist(aq_unnumber, As, As1), T1 =.. [F|As1].

%% Each number of the claim stands in a definition of the subject (its
%% words before the examples, a number in digits as its words) right
%% before the noun it counts, four words off at most and no other number
%% between (`52 playing cards', `365 (or 366) days', a cube's `six equal
%% squares as faces'; a spider's `eight legs, two poison fangs' says no
%% eight fangs); the noun as it is, in its plural, or at the front of a
%% word (`three-sided').
aq_number_said(C) :-
    aq_subject(C, np(S, _, _, _)), atom(S),
    aq_senses(S, Ss), Ss \== [],
    forall(( aq_np(C, NP), aq_np_number(NP, NToks) ), ( NP = np(N, _, _, _), aq_gloss_number(Ss, NToks, N) )).

aq_np_number(np(_, _, Det, Mods), Toks) :-
    ( aq_number_atom(Det) -> aq_tokens(Det, T1) ; T1 = [] ),
    (   is_list(Mods)
    ->  findall(T, ( member(M, Mods), aq_number_atom(M), aq_tokens(M, Ts), member(T, Ts) ), T2)
    ;   T2 = []
    ),
    append(T1, T2, Toks), Toks \== [].

aq_gloss_number(Ss, NToks, N) :-
    member(sense(_, _, _, _, G0, _), Ss),
    ( sub_atom(G0, B, _, _, '"') -> sub_atom(G0, 0, B, _, G1) ; G1 = G0 ),
    aq_number_words(G1, G), aq_tokens(G, Toks0),
    (   Toks = Toks0 ; aq_number_forms(Toks0, Toks), Toks \== Toks0 ),
    append(_, Rest, Toks), append(NToks, After, Rest),
    aq_first_n(4, After, Win0), aq_before_number(Win0, Win), member(Tk, Win),
    (   aq_same(Tk, N) -> true ; atom_length(N, Len), Len >= 3, sub_atom(Tk, 0, Len, _, N) ), !.

%% A definition's other words for a number: `single', `a pair of', `N
%% pairs of' (twice N, N under ten), `a dozen'.
aq_number_forms([], []).
aq_number_forms([single|Ts], [one|Rs]) :- !, aq_number_forms(Ts, Rs).
aq_number_forms([a, pair, of|Ts], [two|Rs]) :- !, aq_number_forms(Ts, Rs).
aq_number_forms([a, dozen|Ts], [twelve|Rs]) :- !, aq_number_forms(Ts, Rs).
aq_number_forms([N, pairs, of|Ts], [N2|Rs]) :-
    catch(expand:ex_nb_unit(N, V), _, fail), V >= 1, V =< 9, V2 is 2 * V,
    catch(expand:ex_nb_unit(N2, V2), _, fail), !,
    aq_number_forms(Ts, Rs).
aq_number_forms([T|Ts], [T|Rs]) :- aq_number_forms(Ts, Rs).

aq_before_number([], []).
aq_before_number([T|Ts], Win) :-
    (   aq_number_token(T) -> Win = [] ; Win = [T|Win1], aq_before_number(Ts, Win1) ).

aq_check_whole(F, C, T, V) :-
    (   F == store_rule -> V0 = not_known
    ;   aq_kind_of(C, C1) -> aq_verify(C1, V0)
    ;   aq_verify(C, V0)
    ),
    (   V0 \== not_known
    ->  aq_exact(C, T, V0, V)
    ;   aq_isa_core(C, X, Y), aq_reversed(X, Y)
    ->  V = reversed(X, Y)
    ;   (   aq_head_claim(C, H), aq_verify(H, HV), HV \== not_known
        ->  true
        ;   HV = not_known
        ),
        (   HV = disagrees(_) -> V = HV
        ;   aq_gloss_support(C, T) -> V = supported
        ;   aq_one_support(C, T) -> V = supported
        ;   aq_adj_support(C, T) -> V = supported
        ;   aq_chain_support(C, T, Path) -> V = chain(Path)
        ;   aq_object_support(C, T, O) -> V = object(O)
        ;   aq_example_support(C, T, Vb) -> V = example(Vb)
        ;   HV = agrees(Ts) -> V = kind(Ts)
        ;   aq_core(C, CT) -> V = core(CT)
        ;   V = not_known
        )
    ).

%% WHAT WORDNET'S TOOL PROVED IS SAID EXACTLY (since 1.245.0). The tool
%% proves `X is a Y' by WordNet's kinds and `X has Ys' by its parts, and
%% it reads no adjective: through 1.244.0 `An echidna is a huge smooth
%% mammal.' and `A hornbill has a tiny straight bill.' were `checked by
%% WordNet'. A claim that the tool proves, with a word more than the
%% subject, the verb and the noun that the proof is about (an
%% adjective, a noun before the noun, an adjunct's word), is `checked'
%% only where the subject's definition has each such word (`A geyser is
%% a hot spring.': a spring that discharges hot water). Any other is
%% held for what was proved: kind(Tools) for `X is a Y' (`WordNet checks
%% only its kind'), core(Text) for a clause (`A hornbill has a bill.',
%% not the rest). A claim that the knowledge base proves stands: it
%% holds a fact as it was told.
aq_exact(C, T, agrees(Ts), V) :-
    memberchk(wordnet, Ts), \+ memberchk(kb, Ts),
    aq_unsaid_words(C, T, Un), Un \== [], !,
    (   C = copula(_, _, _, _) -> V = kind(Ts)
    ;   C =.. [clause, Vb, Te, P, S, np(Y, Num, Det, _)|_],
        aq_exact_det(Num, Det, Un, Det1),
        expand_get(lang, L), catch(typology_write(L, clause(Vb, Te, P, S, np(Y, Num, Det1, [])), CT), _, fail), atom(CT)
    ->  V = core(CT)
    ;   V = kind(Ts)
    ).
aq_exact(_, _, V, V).

%% A determiner that is itself a word the proof is not about (`many
%% keys') is not in the clause that is held: `A keyboard has keys.'. A
%% number stays (it has its own check).
aq_exact_det(Num, Det, Un, Det1) :-
    (   Num == pl, atom(Det), \+ memberchk(Det, [indef, def, mass]),
        atomic_list_concat(DWs, '_', Det), member(DW, DWs), memberchk(DW, Un)
    ->  Det1 = indef
    ;   Det1 = Det
    ).

%% The words of a claim's text that the proof is not about and no one
%% sense of the subject has in its definition (with its parts). The subject's own modifiers are no such words (what holds of
%% a recorder holds of a standard recorder), and a number is not (a
%% number has its own check).
aq_unsaid_words(C, T, Un) :-
    aq_subject(C, np(N, _, _, SM)), atom(N),
    ( is_list(SM) -> findall(A, ( member(M, SM), ( atom(M) -> A = M ; M = n(A) ) ), SWs) ; SWs = [] ),
    aq_proved_words(C, PWs),
    aq_words(T, Ws0), sort(Ws0, Ws1), exclude(aq_light, Ws1, Ws2),
    findall(W, ( member(W, Ws2), \+ aq_said_as(W, N), \+ aq_number_token(W),
                 \+ ( member(X, PWs), aq_said_as(W, X) ), \+ ( member(X, SWs), aq_said_as(W, X) ) ),
            Extra0),
    aq_kind_mods(C, KMs),
    findall(W, ( member(W, Extra0), \+ ( member(X, KMs), aq_same(W, X) ) ), Extra),
    (   Extra == [] -> Un = []
    ;   ( catch(aq_part_words(C, N, PW), _, fail) -> true ; PW = [] ),
        aq_senses(N, Ss), member(Sense, Ss),
        aq_sense_words(Sense, G0), append(G0, PW, GWs),
        forall(member(W, Extra), aq_close_match(W, GWs))
    ->  Un = []
    ;   Un = Extra
    ).

%% The modifiers of `X is a M Y' that WordNet's kinds prove with the
%% noun: an entry `M Y' or `MY' that X is a kind of (`a stringed
%% musical instrument': a lute is a stringed instrument and a musical
%% instrument; `the thigh bone': a femur is a thighbone).
aq_kind_mods(copula(Te, P, S, np(Y, _, _, Mods)), KMs) :-
    is_list(Mods), atom(Y), !,
    findall(M, ( member(M0, Mods), ( atom(M0) -> M = M0 ; M0 = n(M), atom(M) ),
                 ( atomic_list_concat([M, Y], '_', Name) ; atom_concat(M, Y, Name) ),
                 aq_verify(copula(Te, P, S, np(Name, sg, indef, [])), agrees(_)) ),
            KMs0),
    sort(KMs0, KMs).
aq_kind_mods(_, []).

%% A word of the text is a word of the claim: itself, of its base, or its
%% irregular form (`hooves', hoof: noun.exc).
aq_said_as(W, X) :- ( aq_same(W, X) -> true ; aq_exc_base(W, X) ).

aq_proved_words(copula(_, _, _, np(Y, _, _, _)), [Y]) :- !.
aq_proved_words(copula(_, _, _, of(np(Y, _, _, _), np(K, _, _, _))), [Y, K]) :- memberchk(K, [kind, type, sort]), !.
aq_proved_words(C, [V, Y]) :- C =.. [clause, V, _, _, _, np(Y, _, _, _)|_], !.
aq_proved_words(C, [V]) :- C =.. [clause, V|_], !.
aq_proved_words(_, []).

%% THE CORE of a clause (since 1.232.0): a clause with adjuncts (an
%% adposition phrase, a purpose) whose whole is not held is held in part
%% where its clause alone is: a tool proves it, or each of its content
%% words, ONE or more, is a word of the subject's first sense by rank (its
%% gloss, synset, hypernym and parts). `A bird flies to search for food.':
%% `A bird flies.' (to fly is to wing, and a bird's gloss has wings). Since
%% 1.233.0 a clause with an object is asked without the object too, its
%% adjuncts off (`A knife cuts food.': `A knife cuts.', a knife being a
%% cutting instrument), and a core of ONE content word holds only where
%% that word is a gloss word or a word of one of its own synsets
%% (aq_close_match/2: to fly is to wing), never a neighbour further off. CT
%% is the clause alone as the writer writes it.
aq_core(C, CT) :-
    C =.. [clause, V, Te, P, S, O|Rest],
    (   Rest = [[_|_]], Core = clause(V, Te, P, S, O)
    ;   O = np(ON, Num, Det, Mods), aq_plain_det(Num, Det, Mods, Det1),
        Core = clause(V, Te, P, S, np(ON, Num, Det1, []))
    ;   O = np(_, _, _, _), Core = clause(V, Te, P, S, none)
    ),
    expand_get(lang, L), catch(typology_write(L, Core, CT), _, fail), atom(CT),
    (   aq_verify(Core, agrees(_)) -> true
    ;   aq_core_support(Core, CT) -> true
    ;   aq_held_whole(Core, CT)
    ),
    \+ aq_says_other(C, Core), !.

%% Since 1.235.0 a core is also the clause with its OBJECT'S MODIFIERS
%% off, the adjuncts with them (`A lizard has four legs.': `A lizard has
%% legs.', its definition's `two pairs of legs'; the number is the
%% model's), and a core is held by any of the checks that hold a whole
%% sentence (the definition, one word, a part of a part, the object's
%% definition, an example), not by the definition's words alone.
%% An object's modifiers are its adjectives and nouns, and a number where
%% its article stands (`four legs': np(leg, pl, four, [])).
aq_plain_det(Num, Det, Mods, Det1) :-
    (   memberchk(Det, [indef, def, mass]) -> Mods = [_|_], Det1 = Det
    ;   atom(Det), ( Num == pl -> Det1 = indef ; Det1 = Det )
    ).

aq_held_whole(Core, CT) :-
    (   aq_gloss_support(Core, CT) -> true
    ;   aq_one_support(Core, CT) -> true
    ;   aq_chain_support(Core, CT, _) -> true
    ;   aq_object_support(Core, CT, _) -> true
    ;   aq_example_support(Core, CT, _)
    ).

aq_core_support(Core, CT) :-
    aq_subject(Core, np(N, _, _, _)), atom(N),
    aq_words(CT, Ws0), sort(Ws0, Ws1),
    exclude(==(N), Ws1, Ws2), exclude(aq_light, Ws2, Ws), Ws = [_|_],
    aq_first_sense(N, Sense),
    aq_part_words(Core, N, PWs),
    aq_sense_words(Sense, GWs0), append(GWs0, PWs, GWs),
    aq_roles(Core, Roles),
    (   Ws = [W] -> ( aq_close_match(W, GWs) -> true ; Roles = roles(V, _), aq_tool_verb(N, V) )
    ;   forall(member(W, Ws), aq_word_matches(W, Roles, GWs))
    ), !.

%% A TOOL'S VERB (since 1.234.0): the noun is a verb too, and a gloss of
%% that verb (its first two senses) says the clause's verb and then `with
%% ... N': to shovel is to `dig with or as if with a shovel', so `A shovel
%% digs.' holds.
aq_tool_verb(N, V) :-
    atom(V), V \== none,
    catch(expand:ex_wn_offsets(verb, N, Offs), _, fail),
    nth1(I, Offs, Off), I =< 6,
    catch(expand:ex_wn_synset(verb, Off, _, _, _, G0), _, fail),
    aq_def_tokens(G0, Toks),
    append(_, [Tv|After], Toks), aq_verb_form(Tv, V),
    append(Mid, [with|After2], After), length(Mid, LM), LM =< 2,
    aq_first_n(6, After2, Win), member(Tk, Win), aq_same(Tk, N), !.

%% THE DEFINITION SAYS ANOTHER THING (since 1.234.0). A core that leaves
%% out the object, or an adjunct, is no support where the definition of
%% the subject's sense that ranks first says the verb with another thing
%% in that place: a spider's `they spin silk' against `A spider spins
%% wool.', a whale's `breathing through a blowhole' against `A whale
%% breathes water through gills.'. Through 1.233.0 both were held by their
%% core (`A spider spins.', `A whale breathes.'). The thing after the verb
%% is its next word (an object) or the noun after a preposition and its
%% articles; the two differ where they are not one word, no synonyms, and
%% neither is a kind of the other.
aq_says_other(C, Core) :-
    C =.. [clause, V, _, _, np(N, _, _, _), O|Rest], atom(V), atom(N),
    Core =.. [clause, _, _, _, _, CO|CRest],
    (   O = np(Y, _, _, _), CO == none, Slot = obj
    ;   Rest = [As], CRest \== [As], member(pp(Slot, np(Y, _, _, _)), As)
    ),
    atom(Y),
    aq_first_sense(N, sense(_, _, _, _, G0, _)),
    aq_def_parts(G0, Parts), member(Toks, Parts),
    append(_, [Tv|After], Toks), aq_verb_form(Tv, V),
    aq_said_thing(Slot, Tv, After, X),
    \+ aq_one_thing(X, Y), !.

%% The object is the word after the verb, or after the verb and an
%% article; a word in -ing with no article after it is no verb with an
%% object (a knife is a `cutting instrument').
aq_said_thing(obj, Tv, After, X) :- !,
    (   After = [A, X0|_], memberchk(A, [a, an, the]) -> true
    ;   \+ sub_atom(Tv, _, _, 0, ing), After = [X0|_]
    ),
    aq_thing_word(X0, X).
aq_said_thing(Prep, _, [Prep|After], X) :-
    exclude([W]>>memberchk(W, [a, an, the, its, their, his, her]), After, [X0|_]), aq_thing_word(X0, X).

%% A gloss before its examples, cut at its commas, semicolons, colons and
%% brackets: the words of each part.
aq_def_parts(G0, Parts) :-
    ( sub_atom(G0, B, _, _, '"') -> sub_atom(G0, 0, B, _, G) ; G = G0 ),
    atom_codes(G, Cs), aq_cut(Cs, Segs),
    findall(Toks, ( member(Seg, Segs), atom_codes(SA, Seg), aq_tokens(SA, Toks), Toks \== [] ), Parts).

aq_cut(Cs, [Seg|Segs]) :-
    (   append(Seg, [C|Rest], Cs), memberchk(C, [0',, 0';, 0':, 0'(, 0')])
    ->  aq_cut(Rest, Segs)
    ;   Seg = Cs, Segs = []
    ).

%% A gloss's word that names a thing: a noun of WordNet, it or its
%% singular, and no stop word.
aq_thing_word(X0, X) :-
    atom_length(X0, L), L >= 3, \+ aq_stop(X0),
    \+ ( aq_stem(X0, Xs), aq_general(Xs) ),
    (   X = X0 ; aq_stem(X0, X), X \== X0 ),
    \+ aq_general(X), \+ memberchk(X, [something, anything, someone, anyone, one]),
    catch(expand:ex_wn_offsets(noun, X, [_|_]), _, fail), !.

aq_one_thing(X, Y) :-
    (   aq_same(X, Y) -> true
    ;   aq_synonym(X, Y) -> true
    ;   aq_synonym(Y, X) -> true
    ;   aq_wn_isa(X, Y) -> true
    ;   aq_wn_isa(Y, X)
    ).

%% A word that is a gloss word, or a word of one of its own synsets (its
%% first two senses of each part of speech): the match a core of one word
%% needs (since 1.233.0).
aq_close_match(W, GWs) :- member(G, GWs), aq_like(W, G), !.
aq_close_match(W, GWs) :- aq_synonym(W, Sy), member(G, GWs), aq_like(Sy, G), !.

aq_synonym(W, Sy) :-
    member(Pos, [verb, noun, adj]),
    catch(expand:ex_wn_offsets(Pos, W, Offs), _, fail),
    nth1(I, Offs, Off), I =< 2,
    catch(expand:ex_wn_synset(Pos, Off, Ls, _, _, _), _, fail),
    member(Sy, Ls), atom(Sy), Sy \== W, \+ sub_atom(Sy, _, _, _, '_').

%% ---- what a thing does to another thing (since 1.233.0) -------------------

%% THE OBJECT'S DEFINITION: a clause `N V O', no adjunct and no other
%% content word, where a gloss of O (its first two senses) names N as the
%% one O comes from, after `by' or `from' and five words at most: `A bee
%% makes honey.' (`a sweet yellow liquid produced by bees'), `A cow gives
%% milk.' (`secreted by mammals'), `A hen lays eggs.' (`laid by e.g.
%% female birds'). N is named by its own word, a word of its synset or a
%% kind of it deep in WordNet (aq_kinds/2: a mammal or a bird, not an
%% animal or a vehicle, so that `drawn by an animal' holds no `A fish
%% pulls a cart.'); the verb is a light one (aq_light/1) or the word before
%% `by' or `from' (`laid', lay: WordNet's verb.exc, aq_verb_form/2).
aq_object_support(C, T, O) :-
    aq_svo(C, T, V, N, O),
    aq_kinds(N, Ks),
    aq_object_gloss(N, O, G, Entry),
    aq_def_tokens(G, Toks),
    aq_object_names(V, N, Ks, Toks, Entry), !.

%% `N V O', positive, with no adjunct and no content word but its three.
aq_svo(C, T, V, N, O) :-
    C =.. [clause, V, _, pos, np(N, _, _, _), np(O, _, _, _)|Rest],
    atom(V), atom(N), atom(O), N \== O,
    ( Rest = [As] -> As == [] ; true ),
    aq_words(T, Ws),
    forall(member(W, Ws), ( aq_like(W, N) ; aq_like(W, O) ; aq_like(W, V) ; aq_light(W) ; aq_exc_base(W, O) ; aq_exc_base(W, N) )).

%% A content word (aq_words/2 takes a last -s off) of an irregular form of
%% a base: `teeth' of tooth, and `leave' of leaf (`leaves').
aq_exc_base(W, B) :-
    (   aq_exc(W, B) -> true
    ;   aq_exc(F, B), aq_stem(F, W) -> true
    ).

%% The glosses the object's rule reads: O's first two senses (Entry is
%% none), and since 1.234.0 each of WordNet's entries that join the two
%% nouns, `N_O' or `N's_O', a word of a sense of O or of a kind of O one
%% step down (Entry is the entry: `horse_cart', `heavy cart; drawn by a
%% horse'; `bird's_nest', `nest where birds lay their eggs').
aq_object_gloss(_, O, G, none) :-
    aq_senses(O, Ss), member(sense(I, _, _, _, G, _), Ss), I =< 2.
aq_object_gloss(N, O, G, Entry) :- aq_joined_entry(N, O, Entry, _, G).

%% WordNet's entries of two nouns joined, M_N or M's_N: Off is the sense
%% of N the entry is a word of, or a kind of; G the entry's gloss.
aq_joined_entry(M, N, Entry, Off, G) :-
    atom_concat(M, '_', P1), atom_concat(P1, N, E1),
    atom_concat(M, '\'s_', P2), atom_concat(P2, N, E2),
    atom_concat(M, N, E3),
    aq_senses(N, Ss), member(sense(_, Off, Ls, _, G0, Ptrs), Ss),
    (   member(Entry, [E1, E2, E3]), memberchk(Entry, Ls), G = G0
    ;   member('~'-H-n, Ptrs), catch(expand:ex_wn_synset(noun, H, HLs, _, _, G), _, fail),
        member(Entry, [E1, E2, E3]), memberchk(Entry, HLs)
    ).

%% How a gloss of the object names the subject (the first three read the
%% words after a preposition; Ks are the subject's names, aq_kinds/2):
%%   by, from   the one O comes from, five words on; the verb is a light
%%              one, the word before the preposition or, since 1.234.0, a
%%              word of one of the verb's synsets (`drawn by a horse': to
%%              pull is to draw);
%%   in, on     since 1.234.0 the holder, twelve words on, for a verb of
%%              holding (carry, hold, contain, have, take, transport,
%%              include): `A car carries passengers.', `a traveler riding
%%              in a vehicle (a boat or bus or car or plane or train etc)';
%%   its word   since 1.234.0 the subject's own word anywhere, where the
%%              verb is a word of the subject's sense that ranks first: `A
%%              hammer hits a nail.' (a nail is `hammered into materials',
%%              and a hammer delivers a force `by striking': to hit is to
%%              strike);
%%   of         since 1.235.0, for `N has O', the one O is a thing OF,
%%              right after `of' and an article: `A pine has needles.' (a
%%              needle is `the leaf of a conifer'), `A shark has teeth.'
%%              (`in the jaws of vertebrates');
%%   its own    since 1.234.0 an entry `N's_O' whose gloss names N, for a
%%              verb of making (make, or a word of a synset of make:
%%              build): `A bird builds a nest.'.
aq_object_names(V, N, Ks, Toks, _) :-
    append(_, [P, M|After], Toks), memberchk(M, [by, from]),
    (   aq_light(V) -> true
    ;   aq_verb_form(P, V) -> true
    ;   aq_synonym(verb, V, 2, Sy), aq_verb_form(P, Sy)
    ),
    aq_first_n(5, After, Win), member(Tk, Win), member(K, Ks), aq_like(Tk, K),
    \+ aq_other_kind(N, Toks, Tk), !.
aq_object_names(V, _, Ks, Toks, _) :-
    memberchk(V, [carry, hold, contain, have, take, transport, include]),
    append(_, [M|After], Toks), memberchk(M, [in, on, inside]),
    aq_first_n(12, After, Win), member(Tk, Win), member(K, Ks), aq_same(Tk, K), !.
aq_object_names(V, N, _, Toks, _) :-
    \+ aq_light(V),
    member(Tk, Toks), aq_same(Tk, N),
    aq_first_sense(N, Sense), aq_sense_words(Sense, GWs),
    aq_word_matches(V, roles(V, [N]), GWs), !.
aq_object_names(have, _, Ks, Toks, _) :-
    append(_, [of|After], Toks),
    ( After = [A|After1], memberchk(A, [a, an, the]) -> true ; After1 = After ),
    After1 = [Tk|_], member(K, Ks), aq_same(Tk, K), !.

%% THE OTHER KIND (since 1.236.0): the gloss names the subject's kind with
%% an adjective right before it whose opposite (WordNet's antonym) is a
%% word of the subject's own definition: an egg is `laid by female birds',
%% and a rooster is an `adult male chicken', so no `A rooster lays eggs.'
%% (the fourth sample's one false sentence held whole).
aq_other_kind(N, Toks, Tk) :-
    append(_, [Q, Tk|_], Toks),
    aq_antonym(Q, A),
    aq_first_sense(N, sense(_, _, _, _, G, _)), aq_def_tokens(G, NToks),
    memberchk(A, NToks), \+ memberchk(Q, NToks), !.

aq_antonym(Q, A) :-
    catch(expand:ex_wn_offsets(adj, Q, Offs), _, fail), member(Off, Offs),
    catch(expand:ex_wn_synset(adj, Off, _, Ptrs, _, _), _, fail),
    member('!'-AO-_, Ptrs),
    catch(expand:ex_wn_synset(adj, AO, Ls, _, _, _), _, fail), member(A, Ls).
aq_object_names(V, N, _, Toks, Entry) :-
    Entry \== none, sub_atom(Entry, _, _, _, '\'s_'),
    ( V == make -> true ; aq_synonym(verb, V, 2, make) ),
    member(Tk, Toks), aq_same(Tk, N), !.

%% A gloss's words before its examples, small letters, every one.
aq_def_tokens(G0, Toks) :-
    ( sub_atom(G0, B, _, _, '"') -> sub_atom(G0, 0, B, _, G) ; G = G0 ),
    aq_tokens(G, Toks).

%% A word of one of a word's synsets in one part of speech, its first Max
%% senses.
aq_synonym(Pos, W, Max, Sy) :-
    catch(expand:ex_wn_offsets(Pos, W, Offs), _, fail),
    nth1(I, Offs, Off), I =< Max,
    catch(expand:ex_wn_synset(Pos, Off, Ls, _, _, _), _, fail),
    member(Sy, Ls), atom(Sy), Sy \== W, \+ sub_atom(Sy, _, _, _, '_').

%% ONE WORD AFTER A LIGHT VERB (since 1.234.0): `N V O' with a verb of
%% having, making, giving or showing (aq_one_verb/1) where a word of the
%% definition of N's sense that ranks first names O: O's word, a word of
%% one of O's first two noun synsets, or a word one of whose first two
%% noun synsets has O (`A camera takes a picture.': `equipment for taking
%% photographs'). `The sun gives light.' (`the source of light and heat'),
%% `A river carries water.' (`a large natural stream of water'), `A cook
%% makes food.', `A clock shows time.'. Not a word the definition denies
%% or only compares with or names as the one N comes from (a no, not,
%% without, lacking, than, like, by or from four words or fewer before
%% it): a river is `larger than a creek' and carries none, and a dog
%% `domesticated by man' has none.
aq_one_support(C, T) :-
    aq_svo(C, T, V, N, O), aq_one_verb(V),
    aq_two_senses(N, G0),
    aq_def_tokens(G0, Toks),
    nth1(I, Toks, Tk), aq_names_word(Tk, O), \+ aq_denied_at(I, Toks), !.

%% The glosses of a noun's sense that ranks first, then (since 1.235.0)
%% of WordNet's first two (`donkey': the emblem ranks first, and the
%% `domestic beast of burden' is the second).
aq_two_senses(N, G) :- aq_first_sense(N, sense(_, _, _, _, G, _)).
aq_two_senses(N, G) :-
    aq_first_sense(N, sense(I1, _, _, _, _, _)),
    aq_senses(N, Ss), member(sense(I, _, _, _, G, _), Ss), I =< 2, I \== I1.

%% `N IS ADJ' (since 1.235.0): the adjective is a word of the first part
%% of the definition of one of those senses (before its first comma,
%% semicolon, colon or bracket), not denied and not after `having' or
%% `with', which say a part's: `A rock is hard.' (`a lump or mass of hard
%% consolidated mineral matter'); a cat `having thick soft fur' is not
%% thick.
aq_adj_support(copula(_, pos, np(N, _, _, _), adj([A])), _) :-
    atom(N), atom(A),
    aq_two_senses(N, G0),
    aq_def_parts(G0, [Toks|_]),
    nth1(I, Toks, Tk), aq_same(Tk, A), \+ aq_denied_at(I, Toks),
    \+ ( nth1(J, Toks, H), J < I, memberchk(H, [having, with, has, have]) ), !.

aq_one_verb(V) :- memberchk(V, [have, make, give, show, carry, provide, produce, contain, include, take, bring, hold]).

aq_names_word(Tk, O) :- aq_same(Tk, O), !.
aq_names_word(Tk, O) :- aq_synonym(noun, O, 2, Sy), aq_same(Tk, Sy), !.
aq_names_word(Tk, O) :- ( B = Tk ; aq_stem(Tk, B), B \== Tk ), aq_synonym(noun, B, 2, O), !.

aq_denied_at(I, Toks) :-
    nth1(J, Toks, D), J < I, J >= I - 4,
    memberchk(D, [no, not, without, lacking, lacks, never, than, like, unlike, resembling, except, by, from]), !.

%% A PART OF A PART (since 1.234.0): `N has O' where WordNet has O a part
%% or a member of a thing that is a part of N, three steps at most (the
%% expander's own check goes one): `A flower has petals.', a petal being a
%% part of a corolla, a corolla of a perianth and a perianth of a flower.
%% The last whole is one of N's first two senses or a kind above one.
%% Path names the wholes, the nearest first.
aq_chain_support(C, T, Path) :-
    aq_svo(C, T, have, N, O),
    aq_senses(N, NSs),
    findall(X, ( member(sense(J, NO, _, _, _, _), NSs), J =< 2, ( X = NO ; aq_above(NO, X) ) ), Ws0),
    sort(Ws0, Ws), Ws \== [],
    aq_senses(O, OSs), member(sense(I, OO, _, _, _, _), OSs), I =< 2,
    aq_part_up(OO, 4, Ws, Path), Path = [_, _|_], !.

aq_part_up(Off, D, Ws, [L|Path]) :-
    D > 0,
    catch(expand:ex_wn_synset(noun, Off, _, Ptrs, _, _), _, fail),
    member(Sym-H-n, Ptrs), memberchk(Sym, ['#p', '#m']),
    catch(expand:ex_wn_synset(noun, H, [L|_], _, _, _), _, fail),
    (   memberchk(H, Ws), Path = []
    ;   D1 is D - 1, aq_part_up(H, D1, Ws, Path)
    ).

%% A VERB'S EXAMPLE: one of WordNet's examples of the verb's first four
%% senses has the subject's word, then a form of the verb, and each other
%% content word of the sentence: `A dog barks at strangers.', bark's `The
%% dogs barked at the stranger'. The subject's word comes before the verb:
%% fly's `We fly flowers from the Caribbean' holds no `A flower flies.'.
%% Since 1.234.0 the example's verb may be another word of the sense's
%% synset (float: `the boat drifted on the lake'), and a content word of
%% the sentence may be a word of that sense's definition (to swim is to
%% `travel through water': `A fish swims in water.', `a big fish was
%% swimming in the tank').
aq_example_support(C, T, V) :-
    C =.. [clause, V, _, pos, np(N, _, _, _)|_], atom(V), atom(N),
    aq_words(T, Ws0),
    exclude([W]>>( aq_like(W, N) ; aq_verb_form(W, V) ), Ws0, Ws),
    catch(expand:ex_wn_offsets(verb, V, Offs), _, fail),
    nth1(I, Offs, Off), I =< 4,
    catch(expand:ex_wn_synset(verb, Off, Ls, _, _, G), _, fail),
    aq_examples(G, Es), member(E, Es),
    aq_tokens(E, Toks),
    once(( nth1(In, Toks, Tn), aq_like(Tn, N) )),
    once(( nth1(Iv, Toks, Tv), member(Lm, Ls), aq_verb_form(Tv, Lm) )), In < Iv,
    aq_gloss_words(G, DWs),
    forall(member(W, Ws), ( member(Tx, Toks), aq_like(W, Tx) -> true ; member(Dw, DWs), aq_same(W, Dw) )), !.

%% A TOOL'S VERB AND ITS EXAMPLE (since 1.235.0): the subject is a verb
%% too, a gloss of that verb says the clause's verb and then `with ... N'
%% (aq_tool_verb/2), and that gloss or one of its examples has the
%% object's word: `A rake gathers leaves.', to rake being to `gather with
%% a rake', as in `rake leaves'.
aq_example_support(C, T, N) :-
    aq_svo(C, T, V, N, O),
    catch(expand:ex_wn_offsets(verb, N, Offs), _, fail),
    nth1(I, Offs, Off), I =< 6,
    catch(expand:ex_wn_synset(verb, Off, _, _, _, G), _, fail),
    aq_def_tokens(G, Toks),
    append(_, [Tv|After], Toks), aq_verb_form(Tv, V),
    append(Mid, [with|After2], After), length(Mid, LM), LM =< 2,
    aq_first_n(6, After2, Win), member(Tk, Win), aq_same(Tk, N),
    aq_tokens(G, All), member(Tx, All), ( aq_same(Tx, O) -> true ; aq_exc(Tx, O) ), !.

%% A gloss's examples: the texts between its double quotes.
aq_examples(G, Es) :-
    atomic_list_concat(Ps, '"', G),
    findall(E, ( nth1(I, Ps, E), I mod 2 =:= 0 ), Es).

%% A text's words, small letters, every one (`laid by e.g. female birds').
aq_tokens(Text, Toks) :-
    downcase_atom(Text, D), atom_codes(D, Cs), aq_split(Cs, Parts),
    findall(W, ( member(Pt, Parts), atom_codes(W, Pt) ), Toks).

aq_first_n(N, L, P) :- length(L, Len), K is min(N, Len), length(P, K), append(P, _, L).

%% A form of a verb: a word of its base (`barked', bark) or an irregular
%% form WordNet's verb.exc names (`laid', lay).
aq_verb_form(F, V) :- aq_like(F, V), !.
aq_verb_form(F, V) :- aq_exc(F, V), !.

%% WordNet's verb.exc and noun.exc (`teeth', tooth: since 1.235.0), read once into '$aq_exc'(Dir, Form, Base).
aq_exc(F, B) :-
    catch(expand:ex_wn_dir(Dir), _, fail), !,
    (   '$aq_exc_read'(Dir) -> true
    ;   forall(member(Name, ['/verb.exc', '/noun.exc']),
               (   atom_concat(Dir, Name, File),
                   exists_file(File), catch(read_file_to_codes(File, Cs), _, fail)
               ->  atom_codes(A, Cs), atomic_list_concat(Lines, '\n', A),
                   forall(( member(Line, Lines), atomic_list_concat([F0, B0|_], ' ', Line) ),
                          ( assertz('$aq_exc'(Dir, F0, B0)),
                            ( Name == '/noun.exc' -> assertz('$aq_nexc'(Dir, F0, B0)) ; true ) ))
               ;   true
               )),
        assertz('$aq_exc_read'(Dir))
    ),
    '$aq_exc'(Dir, F, B).

%% An irregular plural of WordNet's noun.exc and its noun.
aq_nexc(F, B) :-
    ( aq_exc(zzzz, _) -> true ; true ),
    catch(expand:ex_wn_dir(Dir), _, fail), '$aq_nexc'(Dir, F, B).

%% The words that name a noun as the one a thing comes from: the noun,
%% the words of its sense that ranks first, and the words of the kinds
%% above that sense that lie eight steps or more below the top of WordNet
%% (mammal and bird lie nine; animal six, plant and vehicle seven, person
%% three), cached as '$aq_kinds'(Dir, Noun, Words).
aq_kinds(N, Ks) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_kinds'(Dir, N, Ks0) -> Ks = Ks0
    ;   findall(K, aq_kind_word(N, K), Ks1), sort([N|Ks1], Ks0),
        assertz('$aq_kinds'(Dir, N, Ks0)), Ks = Ks0
    ).

aq_kind_word(N, K) :-
    aq_first_sense(N, sense(_, Off, Ls, _, _, _)),
    (   member(K, Ls)
    ;   aq_above(Off, H), aq_depth(H, D), D >= 8,
        catch(expand:ex_wn_synset(noun, H, HLs, _, _, _), _, fail), member(K, HLs)
    ),
    atom(K), \+ sub_atom(K, _, _, _, '_').

%% The synsets above a noun synset: its hypernyms and theirs, twenty
%% steps at most.
aq_above(Off, H) :- aq_above(Off, 20, H).
aq_above(Off, D, H) :-
    D > 0,
    catch(expand:ex_wn_synset(noun, Off, _, Ptrs, _, _), _, fail),
    member(Sym-H1-n, Ptrs), memberchk(Sym, ['@', '@i']),
    (   H = H1
    ;   D1 is D - 1, aq_above(H1, D1, H)
    ).

%% A noun synset's depth: the fewest steps up to a synset with no
%% hypernym, cached as '$aq_depth'(Dir, Offset, Depth).
aq_depth(Off, D) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_depth'(Dir, Off, D0) -> D = D0
    ;   (   catch(expand:ex_wn_synset(noun, Off, _, Ptrs, _, _), _, fail),
            findall(H, ( member(Sym-H-n, Ptrs), memberchk(Sym, ['@', '@i']) ), Hs), Hs \== []
        ->  findall(D1, ( member(H, Hs), aq_depth(H, D2), D1 is D2 + 1 ), Ds), min_list(Ds, D0)
        ;   D0 = 0
        ),
        assertz('$aq_depth'(Dir, Off, D0)), D = D0
    ).

%% `X is a Y' (or a Y with a modifier, or a kind of Y) where WordNet has Y
%% a kind of X and not X a kind of Y: the kinds the wrong way round (`A
%% device is a machine.': a machine is a kind of device).
aq_isa_core(copula(_, pos, np(X, _, _, _), Pr), X, Y) :-
    atom(X),
    (   Pr = of(np(Y, _, _, _), np(K, _, _, _)), memberchk(K, [kind, type, sort]) -> true
    ;   aq_head(Pr, np(Y, _, _, _))
    ),
    atom(Y), X \== Y.

aq_reversed(X, Y) :-
    aq_wn_isa(Y, X), \+ aq_wn_isa(X, Y).

aq_wn_isa(X, Y) :-
    catch(expand:ex_wn_isa(copula(present, pos, np(X, sg, indef, []), np(Y, sg, indef, [])), found(_)), _, fail).

aq_wn_part(Whole, Part) :-
    catch(expand:ex_wn_part(clause(have, present, pos, np(Whole, sg, indef, []), np(Part, sg, indef, [])), found(_)), _, fail).

%% A sentence is about the question when its subject is a noun of the
%% topic so far (Grown), or one of its nouns is a noun of the round's own
%% (Core), or a part, a whole or a kind of one in WordNet (`The wings
%% produce lift.' in an answer about birds: a bird has wings). Through
%% 1.230.0 any noun of the topic so far would do, and `A display shows the
%% result.' passed through `result' in an answer about calculators.
%% Since 1.240.0 also by a DEFINITE noun phrase (`the cavity', `the
%% honey stomach', `the cavity wall') whose noun, or the noun before it,
%% is one that a kept sentence of the reply has, or a sentence of the
%% reply that the reader did not read: the model speaks on of a thing it
%% named (`A geode contains a cavity lined with crystals. A hard outer
%% shell surrounds the cavity.'; `The grass contains a pigment called
%% chlorophyll.', not read, and `The chlorophyll reflects green light.').
aq_on_topic(C, t(Core, Grown), Ante) :-
    findall(N, aq_np(C, np(N, _, _, _)), Ns0), sort(Ns0, Ns),
    (   ( Ns == [] ; Core == [] ) -> true
    ;   aq_subject(C, np(S, _, _, _)), atom(S), memberchk(S, Grown) -> true
    ;   member(N, Ns), memberchk(N, Core) -> true
    ;   member(N, Ns), member(T, Core), N \== T,
        ( aq_wn_part(T, N) ; aq_wn_part(N, T) ; aq_wn_isa(N, T) ; aq_wn_isa(T, N) ) -> true
    ;   aq_np(C, np(N, _, def, Mods)),
        (   aq_named_before(N, Grown, Ante) -> true
        ;   is_list(Mods), member(n(M), Mods), aq_named_before(M, Grown, Ante)
        ) -> true
    ).

aq_named_before(N, Grown, Ante) :-
    atom(N), \+ aq_general(N),
    (   memberchk(N, Grown) -> true
    ;   member(unread(Ts), Ante), member(Tk, Ts), aq_same(Tk, N) -> true
    ).

%% A kept copula `X is a ... H' makes X the antecedent of a later `the H'
%% of the same reply: H-X.
aq_antecedent(copula(_, pos, X, Pr), H, X) :-
    X = np(XN, sg, _, _), atom(XN),
    aq_head(Pr, np(H, sg, _, _)), atom(H), H \== XN.

%% A subject `the H' (no other word) whose antecedent the reply gave is
%% the antecedent: the model's `A calculator is a small electronic device.
%% The device performs arithmetic operations on numbers.' says the second
%% of the calculator (since 1.231.0; through 1.230.0 of a device).
%% Since 1.232.0 `the H' is the round's own noun too where WordNet has
%% that noun a kind of H (`The animal breathes air.' in a whale's round:
%% a whale is an animal).
aq_refer(C0, Ante, NP, C) :-
    aq_subject(C0, np(H, sg, def, [])), atom(H),
    (   memberchk(H-X, Ante) -> true
    ;   NP = np(XN0, _, _, _), atom(XN0), XN0 \== H, aq_wn_isa(XN0, H),
        \+ aq_said_before(H, Ante)
    ->  X = NP
    ),
    X = np(XN, _, D0, _),
    ( D0 == mass -> D = mass ; D = indef ),
    aq_set_subject(C0, np(XN, sg, D, []), C).

%% H is a word of an earlier sentence of the reply (said(Tokens) in Ante,
%% a sentence the loop kept or not). Since 1.238.0 `the H' is then that
%% thing and not the round's noun: after `A lichen is a living partnership
%% of a fungus and an alga.', `The fungus provides structure and shelter.'
%% speaks of the fungus, though WordNet has a lichen a kind of fungus
%% (through 1.237.0 the loop said it of the lichen).
aq_said_before(H, Ante) :-
    member(said(Ts), Ante),
    append(Before, [Tk|_], Ts), aq_same(Tk, H),
    \+ aq_pred_head(Before), !.

%% The words before a predicate's head noun: `... is a', `... is an' or
%% `... is the', then words that are no adposition and no joining word (`A
%% lichen is a composite organism' has organism so, and `the organism'
%% after it is the lichen; `a partnership of a fungus' has not).
aq_pred_head(Before) :-
    append(_, [Be, Art|Mods], Before), memberchk(Be, [is, are]), memberchk(Art, [a, an, the]),
    \+ ( member(M, Mods), ( aq_prep(M) ; memberchk(M, [and, or, that, which, is, are]) ) ), !.

aq_set_subject(copula(T, P, _, Pr), X, copula(T, P, X, Pr)) :- !.
aq_set_subject(C0, X, C) :- C0 =.. [clause, V, T, P, _|R], C =.. [clause, V, T, P, X|R].

%% `X is a kind of Y' says no more than `X is a Y'.
aq_kind_of(copula(T, P, S, of(Y, np(K, _, _, _))), copula(T, P, S, Y)) :-
    memberchk(K, [kind, type, sort]), Y = np(_, _, _, _).

aq_verify(C, V) :-
    (   catch(expand_action(verify(C), expanded(_, Rs)), _, fail) -> aq_verdict(Rs, V) ; V = not_known ).

%% A copula whose predicate is a noun phrase with an adposition phrase, a
%% relative clause or an of-phrase (`a mammal of the sea': mammal; `a kind
%% of mammal': mammal; `a part of a car': none): the same copula of the
%% noun phrase alone.
aq_head_claim(copula(T, P, S, Pr), copula(T, P, S, NP)) :- aq_head(Pr, NP), NP \== Pr.

aq_head(np_pp(X, _), NP) :- !, aq_head(X, NP).
aq_head(rel(X, _), NP) :- !, aq_head(X, NP).
aq_head(of(X, np(K, _, _, _)), NP) :- memberchk(K, [kind, type, sort]), !, aq_head(X, NP).
aq_head(of(_, np(K, _, _, _)), _) :- memberchk(K, [part, member, piece]), !, fail.
aq_head(of(_, X), NP) :- !, aq_head(X, NP).
aq_head(NP, NP) :- NP = np(_, _, _, _).

%% Every content word of the sentence but its subject's, two or more, is a
%% word of one of the subject's WordNet senses: its gloss, its synset's
%% words, its first hypernym's gloss and words. One word is too little:
%% one of a noun's many senses holds most common words.
%% Since 1.230.0 a light verb (perform, have, provide ...) is no content
%% word; a word matches a gloss word itself or through its WordNet
%% neighbours (`arithmetic' is a kind of mathematics, the gloss's
%% `mathematical'); and a noun of the sentence that WordNet has as a part
%% of the subject matches, its own gloss with it (`A whale swims with
%% flippers and a tail.': a flipper is the limb of aquatic animals
%% specialized for swimming).
aq_gloss_support(C, T) :-
    aq_subject(C, Subj), Subj = np(N, _, _, _), atom(N),
    aq_words(T, Ws0), sort(Ws0, Ws1),
    exclude(==(N), Ws1, Ws2), exclude(aq_light, Ws2, Ws), Ws = [_, _|_],
    aq_senses(N, Ss), Ss \== [],
    aq_part_words(C, N, PWs),
    aq_roles(C, Roles),
    (   member(Sense, Ss),
        aq_sense_words(Sense, GWs0), append(GWs0, PWs, GWs),
        forall(member(W, Ws), aq_word_matches(W, Roles, GWs))
    ->  true
    ;   aq_first_sense(N, Sense1),
        aq_sense_words(Sense1, GWs0), append(GWs0, PWs, GWs),
        exclude([W]>>aq_word_matches(W, Roles, GWs), Ws, Rest), Rest \== [],
        aq_sense_glosses(Sense1, Ones0), exclude(==(N), Ones0, Ones1), sort(Ones1, Ones),
        member(One, Ones), aq_deep_words(One, Ds), aq_genus(One, Gen),
        aq_deep_assign(Rest, Roles, Ds, Gen, [], Hows), memberchk(direct, Hows)
    ), !.

%% THE PARTS OF SPEECH of a sentence's words (since 1.234.0), from its
%% claim: roles(Verb, Nouns), the verb's base (none for a copula) and the
%% heads of its noun phrases. A word of the text is matched as what it is
%% in the sentence: through 1.233.0 a noun went through its verb senses
%% too (`nest': to cuddle, so necking, so the `neck' of a horse's
%% definition) and a verb through its noun senses (`read', a publication;
%% `build', a body), and a model's false sentences were held (`A horse
%% builds a nest.', `A dog reads a book.').
aq_roles(C, roles(V, Ns)) :-
    (   compound(C), C =.. [clause, V0|_], atom(V0) -> V = V0 ; V = none ),
    findall(X, ( aq_np(C, np(X, _, _, _)), atom(X) ), Ns0), sort(Ns0, Ns).

%% A word's parts of speech and its base there: the verb's (`lays', lay),
%% a noun's (`eggs', egg), else the word in any.
aq_word_pos(W, roles(V, Ns), Pos, Base) :-
    findall(P-B, ( V \== none, aq_verb_form(W, V), P = verb, B = V
                 ; member(X, Ns), aq_same(W, X), P = noun, B = X ), PBs),
    (   PBs == [] -> member(Pos, [noun, verb, adj]), Base = W
    ;   member(Pos-Base, PBs)
    ).

%% The same word: itself, or one of its base (`eggs', `egg'; `living',
%% `lives'); not a word that only begins as it does (aq_like/2's six
%% letters: `publication', `public').
aq_same(W, W) :- !.
aq_same(W1, W2) :- aq_base(W1, B), aq_base(W2, B).

%% THE DEEP STEP, strict since 1.234.0: each word the first sense leaves
%% rests on a word of ONE gloss word's glosses, a DIFFERENT word for each
%% (two words on one word is no support: `A river wears a coat.' rested
%% `coat' and `wear' on the `covered' of water's glosses); it is that word
%% or one of its base, or, for a noun, a word of the kinds above the
%% noun's first two senses (an ocean is a body of water), never a kind
%% above the gloss word itself; and one word at least is there itself.
aq_deep_assign([], _, _, _, _, []).
aq_deep_assign([W|Ws], Roles, Ds, Gen, Used, [How|Hows]) :-
    aq_deep_one(W, Roles, Ds, Gen, G, How), \+ memberchk(G, Used),
    aq_deep_assign(Ws, Roles, Ds, Gen, [G|Used], Hows).

aq_deep_one(W, _, Ds, _, G, direct) :- member(G, Ds), aq_same(W, G).
aq_deep_one(W, Roles, Ds, Gen, G, kind) :-
    aq_word_pos(W, Roles, noun, B),
    aq_near(B, Nb), \+ memberchk(Nb, Gen), member(G, Ds), aq_same(Nb, G).

%% The words of a word's glosses (since 1.231.0): the glosses of its first
%% two senses of each part of speech (`aquatic', in the cetacean's gloss:
%% `operating or living or growing in water'), cached as '$aq_deep'(Dir,
%% Word, Words).
aq_deep_words(W, Ws) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_deep'(Dir, W, Ws0) -> Ws = Ws0
    ;   findall(D, ( member(Pos, [noun, verb, adj]),
                     catch(expand:ex_wn_offsets(Pos, W, Offs), _, fail),
                     nth1(I, Offs, Off), I =< 2,
                     catch(expand:ex_wn_synset(Pos, Off, _, _, _, G), _, fail),
                     aq_gloss_words(G, Ds0), member(D, Ds0) ), Ws1),
        sort(Ws1, Ws0), assertz('$aq_deep'(Dir, W, Ws0)), Ws = Ws0
    ).

aq_light(W) :-
    memberchk(W, [have, make, perform, show, produce, provide, allow, lets, become, take, give, help, keep,
                  include, contain, serve, cause, carry, bring, need, used, does]).

%% A word matches a gloss word that is like it, or like a WordNet
%% neighbour of it in its part of speech in the sentence (Roles).
aq_word_matches(W, Roles, GWs) :-
    (   member(G, GWs), aq_like(W, G) -> true
    ;   aq_word_pos(W, Roles, Pos, B), aq_neighbours(B, Pos, Ns),
        member(Nb, Ns), \+ sub_atom(Nb, _, _, _, '_'),
        member(G, GWs), aq_like(Nb, G) -> true
    ).

%% With no sentence: the word in any part of speech.
aq_word_matches(W, GWs) :- aq_word_matches(W, roles(none, []), GWs).

%% The words of the sentence's nouns that are WordNet parts of its subject,
%% with their glosses.
aq_part_words(C, N, Ws) :-
    findall(W, ( aq_np(C, np(P, _, _, _)), P \== N, aq_wn_part(N, P),
                 ( W = P ; aq_senses(P, Ss), member(sense(I, _, _, _, G, _), Ss), I =< 2, aq_gloss_words(G, GWs), member(W, GWs) ) ), Ws).

%% A word's WordNet neighbours in one part of speech (since 1.234.0; in
%% all of them through 1.233.0): the lemmas of its first three senses
%% there, the lemmas those synsets derive (+) that begin as the word does
%% (`breathe', breathing; a derived synset's other words are not the
%% word's: `nest', to cuddle, derives `caressing ... necking'), and the
%% lemmas two hypernyms up from a noun's senses; each lemma whole
%% (`body_of_water' one). Cached as '$aq_nb'(Dir, Word-Pos, Lemmas).
aq_neighbours(W, Pos, Ns) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_nb'(Dir, W-Pos, Ns0) -> Ns = Ns0
    ;   findall(N, aq_neighbour(W, Pos, N), Ns1), sort(Ns1, Ns0),
        assertz('$aq_nb'(Dir, W-Pos, Ns0)), Ns = Ns0
    ).

aq_neighbour(W, Pos, N) :-
    catch(expand:ex_wn_offsets(Pos, W, Offs), _, fail),
    nth1(I, Offs, Off), I =< 3,
    catch(expand:ex_wn_synset(Pos, Off, Ws, Ptrs, _, _), _, fail),
    (   member(N, Ws)
    ;   member('+'-D-P, Ptrs), aq_pos_name(P, DPos),
        catch(expand:ex_wn_synset(DPos, D, DWs, _, _, _), _, fail), member(N, DWs),
        aq_begins_as(N, W)
    ;   Pos == noun, aq_up2(Off, H), catch(expand:ex_wn_synset(noun, H, HWs, _, _, _), _, fail), member(N, HWs)
    ).

%% Two words that begin with the same three letters (two, for a word of
%% three: `fly', flight).
aq_begins_as(N, W) :-
    atom_length(W, L), K is min(3, max(2, L - 1)),
    sub_atom(W, 0, K, _, P), sub_atom(N, 0, K, _, P).

aq_pos_name(n, noun).
aq_pos_name(v, verb).
aq_pos_name(a, adj).
aq_pos_name(r, adv).

aq_up2(Off, H) :-
    catch(expand:ex_wn_synset(noun, Off, _, Ptrs, _, _), _, fail),
    member('@'-H1-n, Ptrs),
    (   H = H1
    ;   catch(expand:ex_wn_synset(noun, H1, _, P2, _, _), _, fail), member('@'-H-n, P2)
    ).

aq_subject(copula(_, _, S, _), S) :- !.
aq_subject(C, S) :- compound(C), C =.. [clause, _, _, _, S|_].

aq_sense_words(sense(_, _, Lemmas, _, G, Ptrs), Ws) :-
    aq_lemma_words(Lemmas, W1),
    aq_gloss_words(G, W2),
    (   member('@'-H-n, Ptrs), catch(expand:ex_wn_synset(noun, H, HL, _, _, HG), _, fail)
    ->  aq_lemma_words(HL, W3), aq_gloss_words(HG, W4)
    ;   W3 = [], W4 = []
    ),
    append([W1, W2, W3, W4], Ws).

%% The words of a sense's gloss and its first hypernym's gloss, not their
%% synsets' words: a synset's word's glosses are its other senses.
%% Since 1.235.0 each gloss ends at its first colon: what follows one is a
%% list of the kind's members (`... including: whales; dolphins;
%% porpoises'), and a member's definition says nothing of the kind (`A
%% whale is a mammal of the sea.' was held by a dolphin's `warm seas').
aq_sense_glosses(sense(_, _, _, _, G, Ptrs), Ws) :-
    aq_before_colon(G, G1), aq_gloss_words(G1, W1),
    (   member('@'-H-n, Ptrs), catch(expand:ex_wn_synset(noun, H, _, _, _, HG), _, fail)
    ->  aq_before_colon(HG, HG1), aq_gloss_words(HG1, W2)
    ;   W2 = []
    ),
    append(W1, W2, Ws).

aq_before_colon(G, G1) :- ( sub_atom(G, B, 1, _, ':') -> sub_atom(G, 0, B, _, G1) ; G1 = G ).

aq_lemma_words(Ls, Ws) :-
    findall(W, ( member(L, Ls), atomic_list_concat(Ps, '_', L), member(P, Ps), aq_words(P, [W]) ), Ws).

%% A gloss's words before its examples (the first double quote).
aq_gloss_words(G, Ws) :-
    (   sub_atom(G, B, _, _, '"') -> sub_atom(G, 0, B, _, G1) ; G1 = G ),
    aq_number_words(G1, G2),
    aq_words(G2, Ws).

%% ---- a sentence about the word ---------------------------------------------

%% `The word food means M.' (mean, describe, denote, refer to): the same
%% said of the thing, `Food is M.', the thing as the round defines it.
aq_unword(C0, NP, copula(T, P, Subj, Obj)) :-
    C0 =.. [clause, V, T, P, np(N, Num, _, Mods), O0|Rest],
    select(n(Wd), Mods, Mods1), memberchk(Wd, [word, term, name]), !,
    aq_means(V, O0, Rest, Obj),
    (   NP = np(N, _, D, _) -> true ; D = indef ),
    Subj = np(N, Num, D, Mods1).

%% The thing the word means; the other adposition phrases go onto it (`refers
%% to a mountain with a vent'), and any other adjunct is no thing's.
aq_means(V, O0, Rest, O) :-
    memberchk(V, [mean, describe, denote]), O0 \== none, !,
    ( Rest = [As|_] -> true ; As = [] ),
    aq_onto(As, O0, O).
aq_means(refer, none, [As0|_], O) :-
    is_list(As0), select(pp(to, O0), As0, As), !,
    aq_onto(As, O0, O).

aq_onto([], O, O).
aq_onto([pp(P, X)|As], O0, O) :- aq_onto(As, np_pp(O0, pp(P, X)), O).

%% Any other sentence whose subject is a word or a term.
aq_about_word(C) :-
    aq_subject(C, np(N, _, _, Mods)),
    (   memberchk(N, [word, term])
    ;   member(n(W), Mods), memberchk(W, [word, term])
    ), !.

%% ---- WordNet's sense -------------------------------------------------------

%% The definition the question's round leads with: the gloss whose words
%% the question and the reply share most, else the first of the ranked
%% senses; a noun of a later round only a gloss that shares a word with the
%% answer so far.
aq_lead(_, _, [], _, _, _, [], []) :- !.
aq_lead(L, A, Defs, main, Q, Reply, [item(T, [wordnet], definition)], []) :-
    aq_def_np(A, NP), !,
    aq_words(Q, W1), aq_words(Reply, W2), append(W1, W2, Ws),
    aq_best_def(Defs, Ws, _, G),
    aq_gloss_sentence(L, NP, G, T).
aq_lead(L, A, Defs, term(S, Ctx), Q, Reply, Items, Dropped) :-
    aq_def_np(A, NP), !,
    (   Reply == ''
    ->  (   '$aq_claim'(S, C0) -> C = C0 ; C = none ),
        NP = np(N0, _, _, _),
        (   aq_all_defs(N0, All0), All0 \== [] -> All = All0 ; All = Defs ),
        (   aq_left_sense(Defs, All, Q, Ctx, s(S, C), How, G)
        ->  aq_left_kind(How, K), aq_gloss_sentence(L, NP, G, T),
            Items = [item(T, [wordnet], K)], Dropped = []
        ;   NP = np(N, _, _, _), Items = [], Dropped = [dropped(N, no_sense)]
        )
    ;   Items = [], Dropped = []
    ).
aq_lead(_, _, _, _, _, _, [], []).

aq_def_np(A, NP) :- A =.. [F, NP], memberchk(F, [find_definition, find_explanation]), NP = np(_, _, _, _).

%% All of a noun's WordNet senses as definitions, ranked (since 1.233.0):
%% the expander gives the first three, and the sense a part, a living
%% thing or the glosses' words choose may come later (the seal of the
%% mammals is the ninth, the key that is a lever the fifteenth).
aq_all_defs(N, Defs) :-
    atom(N), aq_senses(N, Ss),
    findall(definition(N, I, G), member(sense(I, _, _, _, G, _), Ss), Defs0),
    aq_rank_defs(Defs0, [], Defs).

%% A sense SemCor tagged three times or more: a sense in common use, which a
%% noun no word chose and no model defined may take (`lift' has 1 tag on
%% its first sense, `the act of giving temporary assistance', and is left).
aq_tagged(W, I) :- integer(I), aq_tags(W, Tags), memberchk(I-C, Tags), C >= 3.

%% A gloss that shares a content word with the context (the answer so far
%% and the noun's sentence): two points, one word the same or two that
%% share their first six letters.
aq_fitting_def(Defs, Q, Ctx, G) :-
    aq_words(Q, W0), append(W0, Ctx, Ws),
    aq_best_def(Defs, Ws, Score, G),
    Score >= 2.

%% A gloss that has a WordNet neighbour of a context word (since 1.231.0):
%% two points, the neighbour itself (`The wings produce lift.': a wing is
%% an airfoil, and lift is `the component of the aerodynamic forces acting
%% on an airfoil that opposes gravity'). The last way to a sense of a noun
%% the calls left. The noun itself is no context word (since 1.232.0): its
%% own neighbours lead to its own senses (`lift', `raise', the elevator).
aq_related_def(Defs, Q, Ctx, G) :-
    aq_words(Q, W0), append(W0, Ctx, Ws0), sort(Ws0, Ws1),
    (   Defs = [definition(N, _, _)|_] -> exclude(aq_like(N), Ws1, Ws) ; Ws = Ws1 ),
    findall(Nb, ( member(W, Ws), aq_near(W, Nb), \+ aq_wide(Nb) ), Nbs0),
    sort(Nbs0, Nbs),
    aq_best_def(Defs, Nbs, Score, G),
    Score >= 2.

%% A word's near words for a sense's choice (since 1.232.0): the one-word
%% names of its first two noun senses and of their hypernyms (`wing': the
%% organ, the airfoil). The neighbours of aq_neighbours/2 reach a third
%% sense's (a wing of a stage, a platform) and chose the elevator for
%% `lift'.
aq_near(W, Nb) :-
    aq_senses(W, Ss),
    member(sense(I, _, Ls, _, _, Ptrs), Ss), I =< 2,
    (   member(Nb, Ls)
    ;   member('@'-H-n, Ptrs), catch(expand:ex_wn_synset(noun, H, HLs, _, _, _), _, fail), member(Nb, HLs)
    ),
    atom(Nb), \+ sub_atom(Nb, _, _, _, '_').


%% THE SENSE OF A NOUN THE CALLS LEFT (since 1.233.0 one predicate, the
%% loop's and tools/answer/support.pl's). How is the way the sense was
%% found, in this order:
%%   named    the definition names another noun of the noun's own
%%            sentence, or a kind of it (aq_named_def/3, since 1.237.0;
%%            after the three ways of a noun before the noun, 1.234.0 and
%%            1.235.0: kind_of, joined, part);
%%   fitting  WordNet's first three senses (Defs, the expander's): the
%%            gloss shares a word with the question and the answer so far
%%            (through 1.232.0 the first way);
%%   part(X)  the noun's sentence says it is a part of an X, and WordNet
%%            has the sense a part of it (aq_part_def/4);
%%   fitting  any later sense (of All, every sense): the gloss shares a
%%            word with the noun's OWN sentence (the mouse of a computer,
%%            the crane that lifts, the golf club); with the whole answer
%%            for context, a plane's wing was `a unit of military
%%            aircraft';
%%   living   the noun is the subject of a verb of the body, of motion, of
%%            eating or of change (aq_living_def/3: the seal that swims);
%%   ranked   SemCor's first sense, tagged three times or more;
%%   deep     the glosses of a gloss's words share words with the noun's
%%            own sentence (aq_deep_def/4: the mole that digs); with the
%%            whole answer the deep step found a wave for `lift', and
%%            before the ranked sense it chose food's `any solid substance
%%            ... used as a source of nourishment';
%%   related  the expander's three again, a word near the answer
%%            (aq_related_def/4).
%% Sent is s(Text, Claim), the noun's sentence and its claim, or none.
aq_left_sense(Defs, All, Q, Ctx, Sent, How, G) :-
    (   Sent = s(T, C) -> aq_words(T, SWs) ; C = none, SWs = [] ),
    (   aq_isa_def(All, C, K, G) -> How = kind_of(K)
    ;   aq_joined_def(All, C, M, G) -> How = joined(M)
    ;   aq_mod_part_def(All, C, X, G) -> How = part(X)
    ;   aq_named_def(All, C, G), \+ aq_part_def(All, C, _, _) -> How = named
    ;   aq_fitting_def(Defs, Q, Ctx, G) -> How = fitting
    ;   aq_part_def(All, C, X, G) -> How = part(X)
    ;   aq_later(All, Defs, Later), aq_fitting_def(Later, '', SWs, G) -> How = fitting
    ;   aq_living_def(All, C, G) -> How = living
    ;   aq_person_def(All, C, G) -> How = person
    ;   aq_made_def(All, C, G) -> How = made
    ;   aq_said_def(All, C, G) -> How = said
    ;   Defs = [definition(W0, I0, G0)|_], aq_tagged(W0, I0) -> How = ranked, aq_gloss(G0, G)
    ;   aq_deep_def(All, '', SWs, G) -> How = deep
    ;   aq_related_def(Defs, Q, Ctx, G) -> How = related
    ).

%% The senses of All that are not of Defs.
aq_later(All, Defs, Later) :-
    findall(definition(W, I, G), ( member(definition(W, I, G), All), \+ memberchk(definition(_, I, _), Defs) ), Later),
    Later \== [].

aq_left_kind(fitting, definition) :- !.
aq_left_kind(K, K).

%% `X has N.', `the N of X': N's sense that WordNet has as a part or a
%% member of X (a holonym, #p or #m, of a sense of X, or of a whole of one:
%% the pupil, a part of the iris, a part of the eye), else of a whole that
%% shares a kind with X six steps or more below the top of WordNet (a key,
%% a lever of a keyboard, and a calculator are devices). Of two senses the
%% one with the closer whole, then the first. Not where X is a person:
%% what a person has is no part of the person.
aq_part_def(Defs, C, X, G) :-
    Defs = [definition(N, _, _)|_],
    aq_whole_of(C, N, X), atom(X), \+ aq_person(X),
    aq_part_scored(Defs, N, X, Best, G), Best >= 6.

aq_part_scored(Defs, N, X, Best, G) :-
    aq_senses(X, XSs),
    findall(XO, ( member(sense(I, XO, _, _, _, _), XSs), I =< 2 ), XOs), XOs \== [],
    aq_senses(N, NSs),
    findall(Sc-K-G0, ( nth1(K, Defs, definition(_, I, G1)), integer(I),
                       memberchk(sense(I, _, _, _, _, Ptrs), NSs),
                       aq_part_score(Ptrs, XOs, Sc), aq_gloss(G1, G0) ), Scored),
    Scored \== [],
    aq_top(Scored, Best-_-G).

%% THE NOUN BEFORE THE NOUN (since 1.234.0). The noun's own sentence may
%% say the noun with a noun before it (`A piano key sticks.', np(key, _,
%% _, [n(piano)])): the strongest word a sense is chosen by.
%%   joined(M)  WordNet has the two as one entry, `M_N' or `M's_N': the
%%              sense of N the entry is a word of (`golf_club', the
%%              equipment), else the sense it is a kind of (`baseball_bat',
%%              a kind of the club that hits a ball; `sheep_pen',
%%              `fish_scale');
%%   part(M)    the sense that is a part of M, or of a part of M (the
%%              piano's key, a lever of its keyboard; a car's trunk): the
%%              part rule's two closest steps only.
aq_joined_def(Defs, C, M, G) :-
    Defs = [definition(N, _, _)|_],
    aq_own_np(C, N, Mods), aq_mod_noun(Mods, M),
    aq_senses(N, Ss),
    findall(R-I, ( aq_joined_entry(M, N, Entry, Off, _), memberchk(sense(I, Off, Ls, _, _, _), Ss),
                   ( memberchk(Entry, Ls) -> R = 0 ; R = 1 ) ), RIs0),
    msort(RIs0, [_-I1|_]),
    memberchk(definition(_, I1, G1), Defs), aq_gloss(G1, G), !.

aq_mod_part_def(Defs, C, X, G) :-
    Defs = [definition(N, _, _)|_],
    aq_own_np(C, N, Mods), aq_mod_noun(Mods, X), \+ aq_person(X),
    aq_part_scored(Defs, N, X, Best, G), Best >= 90, !.

%% THE DEFINITION NAMES THE OTHER NOUN (since 1.237.0): the first sense by
%% rank whose definition has the word of another noun of the noun's own
%% sentence, or of a kind of it deep in WordNet (aq_kinds/2): `A rooster
%% lays eggs.', an egg being `laid by e.g. female birds'. Before the
%% answer's other words are asked: the rooster's own definition (`adult
%% male chicken') had chosen the egg that is a male gland. Not where the
%% sentence says a whole of the noun and WordNet has the sense a part of
%% it: the part rule's ground is the stronger one (a plane's wing).
aq_named_def(Defs, C, G) :-
    Defs = [definition(N, _, _)|_], compound(C),
    findall(K, ( aq_np(C, np(X, _, _, _)), atom(X), X \== N, aq_kinds(X, Ks), member(K, Ks) ), Ks0),
    sort(Ks0, KWs), KWs \== [],
    member(definition(_, _, G1), Defs),
    aq_def_tokens(G1, Toks), member(Tk, Toks), member(K, KWs), aq_same(Tk, K), !,
    aq_gloss(G1, G).

%% A noun among a noun phrase's modifiers: n(M), or a bare word WordNet
%% has as a noun (the reader takes `piano' in `a piano key' as it takes an
%% adjective).
aq_mod_noun(Mods, M) :-
    member(X, Mods), ( X = n(M) -> true ; M = X ), atom(M), aq_senses(M, [_|_]).

%% The noun's own noun phrase in its sentence: its modifiers.
aq_own_np(C, N, Mods) :- compound(C), aq_sub(np(N, _, _, Mods), C), is_list(Mods), Mods \== [], !.

%% AN ADJECTIVE OF THE NOUN (since 1.234.0): the one sense of N whose
%% definition has the most words of the definitions of the adjective
%% before N in its sentence (the adjective's first two senses): `A loud
%% bark startles the cat.', loud being `characterized by or producing
%% sound of great volume', chooses `the sound made by a dog'. No sense
%% where two share the most.
aq_said_def(Defs, C, G) :-
    Defs = [definition(N, _, _)|_],
    aq_own_np(C, N, Mods), member(A, Mods), atom(A), aq_senses(A, []),
    findall(W, ( catch(expand:ex_wn_offsets(adj, A, Offs), _, fail), nth1(I, Offs, Off), I =< 2,
                 catch(expand:ex_wn_synset(adj, Off, _, _, _, AG), _, fail),
                 aq_gloss_words(AG, Ws0), member(W, Ws0), \+ aq_like(W, N), \+ aq_general(W) ), AWs0),
    sort(AWs0, AWs), AWs \== [],
    findall(S-K-G0, ( nth1(K, Defs, definition(_, _, G1)), aq_gloss(G1, G0), aq_gloss_words(G0, GWs),
                      aggregate_all(count, ( member(W, AWs), once(( member(GW, GWs), aq_same(W, GW) )) ), S) ), Scored),
    aq_top(Scored, Best-_-G), Best >= 1,
    findall(x, member(Best-_-_, Scored), [_]), !.

%% A MATERIAL (since 1.234.0): a noun before N whose first sense is a
%% substance (WordNet's file noun.substance: glass, metal, paper), or an
%% adjective whose first sense is `made of' or `consisting of' one
%% (wooden), chooses N's first sense by rank that is a made thing
%% (noun.artifact): `A wooden chest holds old letters.', the box; `A glass
%% pitcher holds lemonade.', the vessel.
aq_made_def(Defs, C, G) :-
    Defs = [definition(N, _, _)|_],
    aq_own_np(C, N, Mods), member(M0, Mods), once(aq_material(M0)),
    aq_senses(N, Ss),
    member(definition(_, I, G1), Defs), integer(I),
    memberchk(sense(I, _, _, 6, _, _), Ss), !,
    aq_gloss(G1, G).

aq_material(n(M)) :- !, atom(M), aq_senses(M, [sense(_, _, _, 27, _, _)|_]).
aq_material(M) :- atom(M), aq_senses(M, [sense(_, _, _, 27, _, _)|_]).
aq_material(A) :-
    atom(A),
    catch(expand:ex_wn_offsets(adj, A, [Off|_]), _, fail),
    catch(expand:ex_wn_synset(adj, Off, _, _, _, G), _, fail),
    aq_def_tokens(G, Toks),
    (   Toks = [made|_] -> true
    ;   append(_, [made, P|_], Toks), memberchk(P, [of, from]) -> true
    ;   append(_, [consisting, of|_], Toks)
    ), !.

aq_whole_of(C, N, X) :-
    compound(C),
    (   C =.. [clause, have, _, pos, np(X, _, _, _), np(N, _, _, _)|_]
    ;   aq_sub(of(np(X, _, _, _), np(N, _, _, _)), C)
    ), !.

aq_part_score(Ptrs, XOs, Sc) :-
    findall(S, ( member(Sym-H-n, Ptrs), memberchk(Sym, ['#p', '#m']), aq_whole_score(H, XOs, S) ), Ss),
    Ss \== [], max_list(Ss, Sc).

aq_whole_score(H, XOs, 100) :- memberchk(H, XOs), !.
aq_whole_score(H, XOs, 90) :-
    catch(expand:ex_wn_synset(noun, H, _, Ptrs, _, _), _, fail),
    member(Sym-H2-n, Ptrs), memberchk(Sym, ['#p', '#m']), memberchk(H2, XOs), !.
aq_whole_score(H, XOs, S) :-
    findall(D, ( member(XO, XOs), aq_common(H, XO, D) ), Ds), Ds \== [], max_list(Ds, S).

%% The depth of the deepest synset two synsets share, each itself or
%% above it.
aq_common(A, B, D) :-
    findall(X, ( X = A ; aq_above(A, X) ), As0), sort(As0, As),
    findall(X, ( X = B ; aq_above(B, X) ), Bs0), sort(Bs0, Bs),
    ord_intersection(As, Bs, Cs), Cs \== [],
    findall(Dx, ( member(X, Cs), aq_depth(X, Dx) ), Ds), max_list(Ds, D).

%% The subject of a verb of the body, of motion, of eating or of change
%% (the verb's first sense of WordNet's files verb.body, verb.change,
%% verb.consumption or verb.motion: `A seal swims in the sea.') whose
%% sense that ranks first is no living thing's and no person's takes its
%% first sense of an animal or a plant (aq_living/1): the seal of the
%% mammals, not the seal of wax; the plant that is a living organism, not
%% the factory.
aq_living_def(Defs, C, G) :-
    compound(C), C =.. [clause, V|_], atom(V),
    aq_subject(C, np(N, _, _, _)), Defs = [definition(N, _, _)|_],
    catch(expand:ex_wn_offsets(verb, V, [VO|_]), _, fail),
    catch(expand:ex_wn_synset(verb, VO, _, _, VLex, _), _, fail),
    memberchk(VLex, [29, 30, 34, 38]),
    aq_first_sense(N, sense(_, _, _, L0, _, _)), L0 \== 18,
    aq_senses(N, Ss),
    member(definition(_, I, G1), Defs), integer(I),
    memberchk(sense(I, Off, _, _, _, _), Ss), aq_living(Off), !,
    aq_gloss(G1, G).

%% A PERSON (since 1.235.0): the subject of a verb of thought, of speech
%% or of feeling (the verb's first sense of WordNet's files
%% verb.cognition, verb.communication or verb.emotion) whose sense that
%% ranks first is no person's takes its first sense of a person: `A fan
%% cheers at the game.', the devotee and not the device.
aq_person_def(Defs, C, G) :-
    compound(C), C =.. [clause, V|_], atom(V),
    aq_subject(C, np(N, _, _, _)), Defs = [definition(N, _, _)|_],
    catch(expand:ex_wn_offsets(verb, V, [VO|_]), _, fail),
    catch(expand:ex_wn_synset(verb, VO, _, _, VLex, _), _, fail),
    memberchk(VLex, [31, 32, 37]),
    aq_first_sense(N, sense(_, _, _, L0, _, _)), L0 \== 18,
    aq_senses(N, Ss),
    member(definition(_, I, G1), Defs), integer(I),
    memberchk(sense(I, _, _, 18, _, _), Ss), !,
    aq_gloss(G1, G).

%% `N IS A K' (since 1.235.0): the noun's own sentence says its kind, and
%% the sense is the first by rank that WordNet has as a kind of K: `A
%% battery is a crime.', the assault and not the guns.
aq_isa_def(Defs, C, K, G) :-
    Defs = [definition(N, _, _)|_],
    aq_isa_core(C, N, K),
    aq_senses(N, Ss),
    member(definition(_, I, G1), Defs), integer(I),
    memberchk(sense(I, Off, _, _, _, _), Ss),
    aq_above(Off, H), catch(expand:ex_wn_synset(noun, H, Ls, _, _, _), _, fail), memberchk(K, Ls), !,
    aq_gloss(G1, G).

%% A noun synset that is an animal or a plant, or a kind of one: itself or
%% a synset above it is WordNet's animal (animal, fauna) or plant (plant,
%% flora). A person is an organism and no animal here, and a fruit a part
%% of a plant.
aq_living(Off) :-
    ( X = Off ; aq_above(Off, X) ),
    catch(expand:ex_wn_synset(noun, X, Ls, _, _, _), _, fail),
    (   memberchk(animal, Ls), memberchk(fauna, Ls)
    ;   memberchk(plant, Ls), memberchk(flora, Ls)
    ), !.

%% The glosses of a gloss's words (aq_deep_words/2) have context words: a
%% point for each gloss word and context word its glosses have, two points
%% or more (`A mole digs tunnels under the ground.': the mammal is
%% `burrowing' and `fossorial', and the glosses of each say digging): the
%% first sense of the most.
aq_deep_def(Defs, Q, Ctx, G) :-
    Defs = [definition(N, _, _)|_],
    aq_words(Q, W0), append(W0, Ctx, Ws0), sort(Ws0, Ws1), exclude(aq_like(N), Ws1, Ws),
    Ws \== [],
    findall(S-K-G0, ( nth1(K, Defs, definition(_, _, G1)), aq_gloss(G1, G0),
                      aq_words(G0, GWs0), exclude(aq_like(N), GWs0, GWs1), sort(GWs1, GWs),
                      aggregate_all(count, ( member(GW, GWs), member(W, Ws),
                                             once(( aq_word_form(GW, F), aq_deep_words(F, Dws),
                                                    member(Dw, Dws), aq_like(W, Dw) )) ), S) ), Scored),
    Scored \== [],
    aq_top(Scored, Score-_-G), Score >= 2.

%% A gloss word as WordNet's index has it: itself, or its base
%% (`burrowing', burrow).
aq_word_form(W, W).
aq_word_form(W, B) :- aq_base(W, B), B \== W.

%% A word of more than four noun senses is too wide to choose a sense by
%% (since 1.233.0: `surface', a name of the airfoil, chose the wave for
%% `lift').
aq_wide(W) :- aq_senses(W, Ss), length(Ss, K), K > 4.

%% A gloss's words that are a form of the defined word count for nothing
%% (`operative' in a gloss of `operation').
aq_best_def(Defs, Ws, Score, G) :-
    findall(S-I-G0, ( nth1(I, Defs, definition(W, _, G1)), aq_gloss(G1, G0),
                      aq_gloss_words(G1, GWs), exclude(aq_like(W), GWs, GWs1),
                      aq_shared(GWs1, Ws, S) ), Scored),
    aq_top(Scored, Score-_-G).

%% The highest score, the first sense of it.
aq_top([X|Xs], Best) :- aq_top(Xs, X, Best).
aq_top([], B, B).
aq_top([S-I-G|Xs], S0-I0-G0, B) :-
    (   S > S0 -> aq_top(Xs, S-I-G, B) ; aq_top(Xs, S0-I0-G0, B) ).

%% Each gloss word once: 2 where the context has it, 1 where the context has
%% a word of its first six letters only (`performance', `performs').
aq_shared(GWs, Ws, S) :-
    sort(GWs, U),
    findall(P, ( member(W, U), ( member(W1, Ws), aq_same(W, W1) -> P = 2 ; member(W1, Ws), aq_like(W, W1) -> P = 1 ) ), Ps),
    sum_list(Ps, S).

%% The same word, or two that share their first six letters, or (since
%% 1.231.0) two of one base, -ing, -ed, -es, -s or -e taken off where three
%% letters or more are left (`lives', `living': liv).
aq_like(W, W) :- !.
aq_like(W1, W2) :- sub_atom(W1, 0, 6, _, P), sub_atom(W2, 0, 6, _, P), !.
aq_like(W1, W2) :- aq_base(W1, B), aq_base(W2, B).

aq_base(W, B) :-
    (   member(E, [ing, ed, es, s, e]), sub_atom(W, Bf, _, 0, E), Bf >= 3
    ->  sub_atom(W, 0, Bf, _, B0),
        ( memberchk(E, [ing, ed]), aq_undouble(B0, B1) -> B = B1 ; B = B0 )
    ;   B = W
    ).

%% A base whose last letter was doubled before -ing or -ed (since 1.233.0:
%% `cutting', cut; `digging', dig), four letters or more and not s, l, z,
%% f, e or o (`passing', `falling', `seeing').
aq_undouble(B0, B) :-
    atom_length(B0, L), L >= 4,
    L1 is L - 1, L2 is L - 2,
    sub_atom(B0, L1, 1, 0, C), sub_atom(B0, L2, 1, _, C),
    \+ memberchk(C, [s, l, z, f, e, o]),
    sub_atom(B0, 0, L1, _, B).

%% The senses in the order a choice with no word takes them (the header's
%% step 2): a key k(Topic, Tagged, Head, Hyponyms, -Sense) a noun sense,
%% the greatest first; a sense of another part of speech after the nouns,
%% in its order.
aq_rank_defs(Defs, Topics, Ranked) :-
    findall(K-D, ( member(D, Defs), aq_def_key(D, Topics, K) ), KDs),
    sort(1, @>=, KDs, Sorted),
    findall(D, member(_-D, Sorted), Ranked).

aq_def_key(definition(W, I, _), Topics, k(Topic, Tagged, Head, Hyps, NI)) :-
    integer(I), aq_senses(W, Ss), memberchk(sense(I, _, Ws, Lex, _, Ptrs), Ss), !,
    ( memberchk(Lex, Topics) -> Topic = 1 ; Topic = 0 ),
    aq_tags(W, Tags), ( memberchk(I-C, Tags), C >= 3 -> Tagged = C ; Tagged = 0 ),
    ( Ws = [W|_] -> Head = 1 ; Head = 0 ),
    aggregate_all(count, ( member(Sym-_-_, Ptrs), memberchk(Sym, ['~', '~i']) ), Hyps),
    NI is -I.
aq_def_key(_, _, k(-1, 0, 0, 0, 0)).

%% The lexicographer files of the other nouns of the text (their first
%% senses): the question's round alone.
aq_topics(main, _, A, Lexes) :- !,
    ( aq_def_np(A, np(N, _, _, _)) -> true ; N = '' ),
    nb_getval('$aq_text', Text), aq_words(Text, Ws),
    findall(Lex, ( member(W, Ws), \+ aq_like(W, N), aq_senses(W, [sense(_, _, _, Lex, _, _)|_]) ), Ls),
    sort(Ls, Lexes).
aq_topics(_, _, _, []).

%% A noun's senses in WordNet's order: sense(I, Offset, Words, Lex, Gloss,
%% Pointers); none where WordNet's files are not there.
aq_senses(W, Ss) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_senses'(Dir, W, Ss0) -> Ss = Ss0
    ;   (   catch(expand:ex_wn_offsets(noun, W, Offs), _, fail) -> true ; Offs = [] ),
        findall(sense(I, Off, Ws, Lex, G, Ptrs),
                ( nth1(I, Offs, Off), catch(expand:ex_wn_synset(noun, Off, Ws, Ptrs, Lex, G), _, fail) ), Ss0),
        assertz('$aq_senses'(Dir, W, Ss0)), Ss = Ss0
    ).

%% A noun's SemCor tag counts, Sense-Count, from WordNet's cntlist.rev
%% (`whale%1:18:00:: 1 1'), its lines found by halving the file.
aq_tags(W, Tags) :-
    (   expand_get(wordnet, Dir) -> true ; Dir = none ),
    (   '$aq_tags'(Dir, W, Tags0) -> Tags = Tags0
    ;   (   Dir \== none, atom_concat(Dir, '/cntlist.rev', F), exists_file(F),
            atom_concat(W, '%1:', P),
            catch(aq_tag_lines(F, P, Lines), _, fail)
        ->  findall(I-C, ( member(Line, Lines), split_string(Line, ' ', '', [_, IS, CS|_]),
                           atom_string(IA, IS), atom_string(CA, CS),
                           atom_number(IA, I), atom_number(CA, C) ), Tags0)
        ;   Tags0 = []
        ),
        assertz('$aq_tags'(Dir, W, Tags0)), Tags = Tags0
    ).

aq_tag_lines(F, P, Lines) :-
    size_file(F, Size),
    setup_call_cleanup(open(F, read, S),
                       ( aq_tag_low(S, P, 0, Size, Lo),
                         stream_seek(S, Lo),
                         ( Lo > 0 -> read_line_to_string(S, _) ; true ),
                         aq_tag_collect(S, P, Lines) ),
                       close(S)).

%% A place at or before the first line whose key is P or after it.
aq_tag_low(S, P, Lo, Hi, Pos) :-
    (   Hi - Lo < 2048
    ->  Pos = Lo
    ;   Mid is (Lo + Hi) // 2,
        stream_seek(S, Mid), read_line_to_string(S, _), read_line_to_string(S, L),
        (   ( L == end_of_file -> true ; aq_line_key(L, K), K @>= P )
        ->  aq_tag_low(S, P, Lo, Mid, Pos)
        ;   aq_tag_low(S, P, Mid, Hi, Pos)
        )
    ).

aq_tag_collect(S, P, Lines) :-
    read_line_to_string(S, L),
    (   L == end_of_file -> Lines = []
    ;   aq_line_key(L, K),
        (   sub_atom(K, 0, _, _, P) -> Lines = [L|Ls], aq_tag_collect(S, P, Ls)
        ;   K @< P -> aq_tag_collect(S, P, Lines)
        ;   Lines = []
        )
    ).

aq_line_key(L, K) :-
    (   sub_string(L, B, _, _, ' ') -> sub_string(L, 0, B, _, KS) ; KS = L ),
    atom_string(K, KS).

%% A gloss up to its first semicolon, with no brackets.
aq_gloss(G0, G) :-
    (   sub_atom(G0, B, _, _, ';') -> sub_atom(G0, 0, B, _, G1) ; G1 = G0 ),
    atom_codes(G1, Cs0), aq_unbracket(Cs0, Cs1), atom_codes(G2, Cs1),
    atomic_list_concat(Ps, ' ', G2), exclude(==(''), Ps, Ps1), atomic_list_concat(Ps1, ' ', G).

aq_unbracket([], []).
aq_unbracket([0'(|Cs], Out) :- !, aq_close(Cs, Rest), aq_unbracket(Rest, Out).
aq_unbracket([C|Cs], [C|Out]) :- aq_unbracket(Cs, Out).

aq_close([], []).
aq_close([0')|Cs], Cs) :- !.
aq_close([_|Cs], Rest) :- aq_close(Cs, Rest).

%% Since 1.230.0 the subject takes the gloss's number: `Birds are
%% warm-blooded egg-laying vertebrates ...', where the gloss's first noun
%% is plural.
aq_gloss_sentence(L, NP0, G, T) :-
    aq_gloss_np(NP0, G, NP),
    aq_np_text(L, NP, NT0),
    sub_atom(NT0, 0, 1, _, F), sub_atom(NT0, 1, _, 0, R), upcase_atom(F, F1), atom_concat(F1, R, NT),
    ( NP = np(_, pl, _, _) -> Be = are ; Be = is ),
    format(atom(T), '~w ~w ~w.', [NT, Be, G]),
    NP = np(N, Num, _, Mods),
    aq_lead_put(T, N-Num-Mods, NT).

aq_gloss_np(np(N, Num0, D0, M), G, np(N, Num, D, M)) :-
    (   aq_gloss_number(G, pl) -> Num = pl, D = indef
    ;   aq_gloss_number(G, sg), Num0 == pl -> Num = sg, D = indef
    ;   Num = Num0, D = D0
    ).

%% A gloss's number: a determiner first is singular; else its first word
%% that is no adjective and has no hyphen, plural where it ends in s and
%% WordNet has its singular as a noun and not the word itself.
aq_gloss_number(G, Num) :-
    atomic_list_concat(Ws0, ' ', G), exclude(==(''), Ws0, Ws),
    Ws = [W1|_],
    (   memberchk(W1, [a, an, the, any, one, each, every]) -> Num = sg
    ;   member(W, Ws), \+ sub_atom(W, _, _, _, '-'), \+ catch(expand:ex_wn_offsets(adj, W, [_|_]), _, fail)
    ->  ( aq_plural_noun(W) -> Num = pl ; Num = sg )
    ).

aq_plural_noun(W) :-
    atom_length(W, Len), Len >= 4,
    sub_atom(W, _, 1, 0, s), \+ sub_atom(W, _, 2, 0, ss),
    \+ catch(expand:ex_wn_offsets(noun, W, [_|_]), _, fail),
    (   sub_atom(W, B, 3, 0, ies), sub_atom(W, 0, B, _, St), atom_concat(St, y, Sg)
    ;   sub_atom(W, B, 1, 0, s), sub_atom(W, 0, B, _, Sg)
    ;   sub_atom(W, B, 2, 0, es), sub_atom(W, 0, B, _, Sg)
    ),
    catch(expand:ex_wn_offsets(noun, Sg, [_|_]), _, fail), !.

%% The words that name a sentence's subject, kept by its text for the
%% paragraph's pronouns (texts are the same each time, so a note is kept
%% across questions and in the memory's store).
%% Since 1.244.0 a determiner that is no article is a part of the key:
%% `Starfish have six arms.' after `A few starfish have more arms.' is
%% not `They have six arms.' (the few).
aq_lead_note(L, T, C) :-
    (   aq_subject(C, Subj), Subj = np(N, Num, D, Mods), atom(N),
        aq_np_text(L, Subj, NT0),
        sub_atom(NT0, 0, 1, _, F), sub_atom(NT0, 1, _, 0, R), upcase_atom(F, F1), atom_concat(F1, R, NT)
    ->  (   memberchk(D, [def, indef, mass]) -> Key = N-Num-Mods ; Key = N-Num-[det(D)|Mods] ),
        aq_lead_put(T, Key, NT)
    ;   true
    ).

aq_lead_put(T, Key, Lead) :-
    (   '$aq_lead'(T, _, _) -> true
    ;   atom_concat(Lead, ' ', P), sub_atom(T, 0, _, _, P) -> assertz('$aq_lead'(T, Key, Lead))
    ;   true
    ).

%% ---- texts -----------------------------------------------------------------

%% The content words of a text: small letters, four letters or more, no
%% word of the list below, a last s taken off a word of five or more
%% (since 1.232.0 a last -ies made -y: `flies', fly).
aq_words(Text, Ws) :-
    (   atom(Text) -> T = Text ; format(atom(T), '~w', [Text]) ),
    downcase_atom(T, D), atom_codes(D, Cs),
    aq_split(Cs, Parts),
    findall(W, ( member(P, Parts), atom_codes(W0, P), atom_length(W0, N), N >= 3,
                 \+ aq_stop(W0), aq_stem(W0, W), \+ aq_stop(W) ), Ws).

aq_split([], []).
aq_split(Cs, Parts) :-
    Cs = [_|_],
    aq_letters(Cs, W, Rest),
    (   W == [] -> Rest = [_|Rest1], aq_split(Rest1, Parts)
    ;   Parts = [W|Parts1], aq_split(Rest, Parts1)
    ).

aq_letters([C|Cs], [C|W], Rest) :- code_type(C, alpha), !, aq_letters(Cs, W, Rest).
aq_letters(Cs, [], Cs).

aq_stem(W0, W) :- atom_length(W0, N), N >= 5, sub_atom(W0, B, 3, 0, ies), !, sub_atom(W0, 0, B, _, W1), atom_concat(W1, y, W).
aq_stem(W0, W) :- atom_length(W0, N), N >= 5, sub_atom(W0, B, 1, 0, s), \+ sub_atom(W0, _, 2, 0, ss), !, sub_atom(W0, 0, B, _, W).
aq_stem(W, W).

aq_stop(W) :- memberchk(W, [that, this, these, those, with, from, used, uses, which, what, when, where,
                            there, their, they, them, then, than, into, onto, such, some, other, more,
                            most, have, been, being, does, done, very, also, only, each, every, answer,
                            question, word, sentence, through, about, above, below, under, over, after,
                            before, between, without, within, along, across, around, upon, thing,
                            the, and, for, are, but, not, you, all, any, can, had, her, was, one, our,
                            out, has, him, his, how, its, may, now, two, who, did, get, got, yes, yet,
                            too, per, via, nor, off, own, few, etc, she, why, use, way, let, lot, non]).

%% The answer so far as content words: the question's and the items'.
aq_context(Q, Items, Ws) :- aq_words(Q, W0), aq_context_more(W0, Items, Ws).

aq_context_more(W0, Items, Ws) :-
    findall(W, ( member(item(T, _, _), Items), aq_words(T, Ts), member(W, Ts) ), W1),
    append(W0, W1, Ws).

%% A noun phrase as text, its first letter small (`a machine').
aq_np_text(L, NP, T) :-
    (   catch(typology_write(L, phrase(NP), P), _, fail)
    ->  ( sub_atom(P, B, 1, 0, '.') -> sub_atom(P, 0, B, _, T0) ; T0 = P ),
        sub_atom(T0, 0, 1, _, F), sub_atom(T0, 1, _, 0, R), downcase_atom(F, F1), atom_concat(F1, R, T)
    ;   NP = np(N, _, _, _), T = N
    ).

%% A claim said as the writer writes it, else Fallback.
aq_write(L, C, Fallback, T) :-
    (   catch(typology_write(L, C, T0), _, fail) -> T = T0 ; T = Fallback ).

%% A term's noun phrases of one noun.
aq_np(T, NP) :-
    compound(T),
    (   T = np(N0, _, _, _), atom(N0), NP = T
    ;   T =.. [_|As], member(A, As), aq_np(A, NP)
    ).

aq_trim(A, T) :-
    atom_codes(A, Cs0), aq_strip(Cs0, Cs1),
    reverse(Cs1, R0), aq_strip(R0, R1), reverse(R1, Cs),
    atom_codes(T, Cs).

aq_strip([C|Cs], R) :- code_type(C, space), !, aq_strip(Cs, R).
aq_strip(Cs, Cs).

%% ---- the paragraph ---------------------------------------------------------

%% Option order: flow puts each item after the item whose text brought it;
%% rounds the question's round first, then each round's.
aq_order(Placed, Items) :-
    (   answer_get(order, rounds)
    ->  findall(I, member(_-I, Placed), Items)
    ;   findall(I, member(main-I, Placed), Main),
        aq_emit(Main, Placed, [], Rev),
        reverse(Rev, Items0),
        findall(I, ( member(P-I, Placed), P \== main, \+ memberchk(I, Items0) ), Orphans),
        append(Items0, Orphans, Items)
    ).

%% Since 1.232.0 a run of sentences next to each other of one subject is
%% put first, and the definitions its sentences brought after the run: no
%% definition stands between two sentences of one subject, so the join and
%% the pronoun reach across (`It is a large mammal and lives in the ocean.
%% A mammal is ...').
aq_emit([], _, Acc, Acc).
aq_emit([I|Is], Placed, Acc, Out) :-
    aq_run_of(I, Is, Run, Rest),
    exclude([X]>>memberchk(X, Acc), Run, New),
    reverse(New, RevNew), append(RevNew, Acc, Acc1),
    aq_emit_children(New, Placed, Acc1, Acc2),
    aq_emit(Rest, Placed, Acc2, Out).

aq_emit_children([], _, Acc, Acc).
aq_emit_children([item(T, _, _)|Is], Placed, Acc0, Acc) :-
    findall(C, member(T-C, Placed), Cs),
    aq_emit(Cs, Placed, Acc0, Acc1),
    aq_emit_children(Is, Placed, Acc1, Acc).

%% The items next to I that have I's subject ('$aq_lead'), and the rest.
aq_run_of(I, Is, [I|Same], Rest) :-
    I = item(T, _, _),
    (   '$aq_lead'(T, K, _) -> aq_same_run(Is, K, Same, Rest) ; Same = [], Rest = Is ).

aq_same_run([I|Is], K, [I|Same], Rest) :-
    I = item(T, _, _), '$aq_lead'(T, K1, _), K1 == K, !,
    aq_same_run(Is, K, Same, Rest).
aq_same_run(Is, _, [], Is).

%% Each meaning once, the first kept: the same text, or a claim that says
%% nothing an earlier claim does not.
aq_once(Items, Out, Repeats) :- aq_once(Items, [], [], Out, Repeats).

aq_once([], _, _, [], []).
aq_once([I|Is], Texts, Claims, Out, Reps) :-
    I = item(T, _, _),
    (   memberchk(T, Texts)
    ->  Out = Out1, Reps = Reps1, Texts1 = Texts, Claims1 = Claims
    ;   '$aq_claim'(T, C), member(T0-C0, Claims), aq_repeats(C, C0)
    ->  Out = Out1, Reps = [dropped(T, repeats(T0))|Reps1], Texts1 = Texts, Claims1 = Claims
    ;   Out = [I|Out1], Reps = Reps1, Texts1 = [T|Texts],
        ( '$aq_claim'(T, C1) -> Claims1 = [T-C1|Claims] ; Claims1 = Claims )
    ),
    aq_once(Is, Texts1, Claims1, Out1, Reps1).

%% C says nothing C0 does not: the same claim, a noun phrase's article
%% and number aside, each of its modifiers one of C0's. Since 1.244.0 a
%% determiner that COUNTS (a number, `more', `fewer', `less', `no') is
%% no article: `A few starfish have more arms.' says a thing that `A
%% starfish has five arms.' does not, and through 1.243.0 it was dropped
%% as a repeat (the reader did not read it, so nothing showed). `Some
%% starfish have five arms.' after it is a repeat still.
aq_repeats(np(N, _, D, M), np(N, _, D0, M0)) :- !,
    (   D == D0 -> true ; \+ aq_counting(D) ),
    forall(member(X, M), ( member(Y, M0), aq_repeats(X, Y) -> true )).
aq_repeats(X, Y) :- atomic(X), !, X == Y.
aq_repeats(X, Y) :-
    compound(X), compound(Y),
    X =.. [F|As], Y =.. [F|Bs],
    length(As, N), length(Bs, N),
    maplist(aq_repeats, As, Bs).

aq_counting(D) :- memberchk(D, [more, fewer, less, no]), !.
aq_counting(D) :- atom(D), aq_number_atom(D).

aq_paragraph([], 'I do not know.') :- !.
aq_paragraph(Items, P) :-
    findall(T, member(item(T, _, _), Items), Ts0),
    (   answer_get(join, on) -> aq_joined(Ts0, Ts1) ; Ts1 = Ts0 ),
    (   answer_get(pronouns, on) -> aq_pronouns(Ts1, none, Ts) ; Ts = Ts1 ),
    atomic_list_concat(Ts, ' ', P).

%% Option join (on, since 1.231.0): two sentences next to each other of one
%% subject, each a model's sentence of one clause, are said as one where
%% the writer joins them (`A whale lives in the ocean and breathes air
%% through a blowhole.') in 20 words or fewer; two at most, and the items
%% keep their sentences whole. The joins are noted as '$aq_join'(Text,
%% Next, Joined) when the question is answered, with the claims of its
%% sentences, so answer_say/2 says the same paragraph later. The two
%% parts of one sentence of two verbs ('$aq_part'/3, since 1.239.0) are
%% joined with each other, not the first of them with the sentence
%% before it (`It is a mass of ice and carves. It shapes the land.'),
%% and since 1.240.0 as the model's own sentence.
aq_join_notes(L, Items) :-
    findall(T, member(item(T, _, _), Items), Ts),
    aq_join_walk(L, Ts).

aq_join_walk(L, [T1, T2|Ts]) :-
    \+ ( Ts = [T3|_], '$aq_part'(T2, T3, _) ),
    aq_joinable(L, T1, T2), !,
    aq_join_walk(L, Ts).
aq_join_walk(L, [_|Ts]) :- !, aq_join_walk(L, Ts).
aq_join_walk(_, []).

aq_joinable(_, T1, T2) :- '$aq_join'(T1, T2, _), !.
aq_joinable(_, T1, T2) :-
    '$aq_part'(T1, T2, S), '$aq_lead'(T1, Key, Lead), !,
    assertz('$aq_join'(T1, T2, S)),
    aq_lead_put(S, Key, Lead).
aq_joinable(L, T1, T2) :-
    \+ '$aq_headed'(T1), \+ '$aq_headed'(T2),
    '$aq_claim'(T1, C1), '$aq_claim'(T2, C2),
    '$aq_lead'(T1, Key, Lead), '$aq_lead'(T2, Key, Lead2),
    aq_one_clause(C1), aq_one_clause(C2),
    aq_set_subject(C2, same, C2s),
    catch(typology_write(L, and([C1, C2s]), J0), _, fail), atom(J0),
    atomic_list_concat(Ws, ' ', J0), length(Ws, N), N =< 20,
    (   aq_join_words(T1, T2, Lead2, J1), aq_number_words(J1, J1n),
        aq_faithful(J1n, J0, How), How \== other
    ->  J = J1
    ;   J = J0
    ),
    assertz('$aq_join'(T1, T2, J)),
    aq_lead_put(J, Key, Lead).

%% The two sentences joined in their OWN words (since 1.239.0): the
%% first without its full stop, `and', the second without its subject.
%% It stands where it has the words of the writer's joined sentence;
%% through 1.238.0 the writer's stood, and a sentence the loop said in
%% the model's words (`the rest of the body') came back in the
%% paragraph in the writer's (`the body's rest').
aq_join_words(T1, T2, Lead2, J) :-
    sub_atom(T1, B, 1, 0, '.'), sub_atom(T1, 0, B, _, F1),
    atom_concat(Lead2, ' ', P), atom_concat(P, R2, T2),
    atomic_list_concat([F1, ' and ', R2], J).

aq_one_clause(C) :- compound(C), functor(C, F, _), memberchk(F, [copula, clause]), aq_subject(C, np(_, _, _, _)).

aq_joined([T1, T2|Ts], [J|Js]) :- '$aq_join'(T1, T2, J), !, aq_joined(Ts, Js).
aq_joined([T|Ts], [T|Js]) :- !, aq_joined(Ts, Js).
aq_joined([], []).

%% Option pronouns (on): a sentence whose subject is the subject of the
%% sentence before it says `It' or `They' for it (not for a person); the
%% items keep their sentences whole. Since 1.233.0 the subject's modifiers
%% are a part of its key: `The molten rock' after `Rock is ...' keeps its
%% words (`It' lost `molten').
aq_pronouns([], _, []).
aq_pronouns([T|Ts], Prev, [T1|Ts1]) :-
    (   '$aq_lead'(T, Key, Lead)
    ->  (   Key == Prev, aq_pronoun(Key, Pr), atom_concat(Lead, Rest, T)
        ->  atom_concat(Pr, Rest, T1)
        ;   T1 = T
        ),
        Next = Key
    ;   T1 = T, Next = none
    ),
    aq_pronouns(Ts, Next, Ts1).

aq_pronoun(N-Num-_, Pr) :-
    \+ aq_person(N),
    ( Num == pl -> Pr = 'They' ; Pr = 'It' ).

%% A noun is a person's where its sense that ranks first (no topic) is of
%% WordNet's file noun.person (18): a user, not a calculator, whose first
%% sense is the expert at calculation.
aq_person(N) :- aq_first_sense(N, sense(_, _, _, 18, _, _)).

%% A noun's sense that ranks first with no topic.
aq_first_sense(N, Sense) :-
    aq_senses(N, Ss), Ss \== [],
    findall(definition(N, I, G), member(sense(I, _, _, _, G, _), Ss), Ds),
    aq_rank_defs(Ds, [], [definition(_, I1, _)|_]),
    Sense = sense(I1, _, _, _, _, _), memberchk(Sense, Ss).

%% ---- saying it -------------------------------------------------------------

answer_say(answer(Q, Items, Dropped, stats(Calls, Rounds)), Report) :-
    aq_paragraph(Items, P),
    findall(Line, ( member(item(T, S, K), Items), aq_source_text(S, K, ST),
                    format(atom(Line), '  - ~w (~w)', [T, ST]) ), Ls1),
    findall(Line, ( member(dropped(T, Why), Dropped), aq_why(Why, WT),
                    format(atom(Line), '  - ~w (~w)', [T, WT]) ), Ls2),
    format(atom(H), 'Question: ~w~nAnswer: ~w~nSources:', [Q, P]),
    (   Ls2 == [] -> Ls3 = [] ; Ls3 = ['Dropped:'|Ls2] ),
    format(atom(F), 'Model calls: ~w. Rounds: ~w.', [Calls, Rounds]),
    append([[H], Ls1, Ls3, [F]], All),
    atomic_list_concat(All, '\n', Report).

aq_source_text([memory|S], K, T) :- !,
    aq_source_text(S, K, T0), format(atom(T), '~w; remembered from an earlier question', [T0]).
aq_source_text([model|Ts], checked, T) :- !,
    aq_tools_text(Ts, TT), format(atom(T), 'the model, checked by ~w', [TT]).
aq_source_text([model|Ts], kind, T) :- !,
    aq_tools_text(Ts, TT), format(atom(T), 'the model; ~w checks only its kind', [TT]).
aq_source_text([model|_], supported, 'the model, as WordNet''s definition says') :- !.
aq_source_text([model|_], core(CT), T) :- !,
    format(atom(T), 'the model; WordNet''s definition holds `~w'', not the rest', [CT]).
aq_source_text([model|_], object(O), T) :- !,
    atomic_list_concat(Ps, '_', O), atomic_list_concat(Ps, ' ', O1),
    format(atom(T), 'the model, as WordNet''s definition of `~w'' says', [O1]).
aq_source_text([model|_], example(V), T) :- !,
    format(atom(T), 'the model, as an example of WordNet''s verb `~w'' says', [V]).
aq_source_text([model|_], chain(P), T) :- !,
    atomic_list_concat(P, ', ', PT),
    format(atom(T), 'the model, as WordNet''s parts say, through ~w', [PT]).
aq_source_text([model|_], units(P), T) :- !,
    aq_units_text(P, PT),
    format(atom(T), 'the model, as WordNet''s definitions of the units say: ~w', [PT]).
aq_source_text(S, head(K, H), T) :- !,
    aq_source_text(S, K, T0),
    format(atom(T), '~w, for its part `~w'' only; no tool checks the rest', [T0, H]).
aq_source_text(S, either(K, P), T) :- !,
    aq_source_text(S, K, T0),
    format(atom(T), '~w, by its part `~w'', one of two that `or'' joins', [T0, P]).
aq_source_text([wordnet], joined(M), T) :- !,
    format(atom(T), 'WordNet, the sense of its entry with `~w''', [M]).
aq_source_text([wordnet], said, 'WordNet, the sense whose definition has a word of its adjective''s definition') :- !.
aq_source_text([wordnet], person, 'WordNet, the sense of a person, as the verb says what a person does') :- !.
aq_source_text([wordnet], named, 'WordNet, the sense whose definition names another thing of its sentence') :- !.
aq_source_text([wordnet], kind_of(K), T) :- !,
    aq_a(K, AK), format(atom(T), 'WordNet, the sense that is a kind of ~w', [AK]).
aq_source_text([wordnet], made, 'WordNet, its first sense of a made thing: the sentence names its material') :- !.
aq_source_text([wordnet], part(X), T) :- !,
    aq_a(X, AX), format(atom(T), 'WordNet, the sense that is a part of ~w', [AX]).
aq_source_text([wordnet], living, 'WordNet, the sense of a living thing, as the verb says what a living thing does') :- !.
aq_source_text([wordnet], deep, 'WordNet, the sense whose definition''s words are defined with words of the answer') :- !.
aq_source_text([wordnet], ranked, 'WordNet, its first sense by rank: no word of the answer chose one') :- !.
aq_source_text([wordnet], related, 'WordNet, the sense whose definition has a word near a word of the answer') :- !.
aq_source_text([model], model, 'the model, not checked') :- !.
aq_source_text([model], twice, 'the model, and the model asked again; no tool checks it') :- !.
aq_source_text([model], agreed, 'the model, and another model asked; no tool checks it') :- !.
aq_source_text(S, disputed(K), T) :- !,
    aq_source_text(S, K, T0),
    ( aq_judge_who(other) -> Who = 'another model, asked,' ; Who = 'the model, asked again,' ),
    format(atom(T), '~w; ~w says that it is false', [T0, Who]).
aq_source_text([model], unread, 'the model, not read') :- !.
aq_source_text([model], unread(twice), 'the model, and the model asked again; the reader cannot read it, and no tool checks it') :- !.
aq_source_text([model], unread(agreed), 'the model, and another model asked; the reader cannot read it, and no tool checks it') :- !.
aq_source_text([model], unread(asked), 'the model, not read') :- !.
aq_source_text(Ts, _, T) :- aq_tools_text(Ts, T).

%% A path of units said: `4 quarts of 2 pints', `100 years, 10 years
%% each', `7 days'.
aq_units_text([V-U], T) :- !, aq_unit_plural(U, Us), format(atom(T), '~w ~w', [V, Us]).
aq_units_text([V1-U, per(V2-U)], T) :- !,
    aq_unit_plural(U, Us), format(atom(T), '~w ~w, ~w ~w each', [V1, Us, V2, Us]).
aq_units_text([V-U|P], T) :-
    aq_unit_plural(U, Us), aq_units_text(P, T1), format(atom(T), '~w ~w of ~w', [V, Us, T1]).

aq_unit_plural(U, Us) :-
    (   expand_get(lang, L), catch(typology:ty_noun(L, U, _, _, U, Us0), _, fail), Us0 \== U -> Us = Us0
    ;   atom_concat(U, s, Us)
    ).

aq_tools_text(Ts, T) :-
    findall(N, ( member(X, Ts), aq_tool_name(X, N) ), Ns),
    atomic_list_concat(Ns, ' and ', T).

aq_tool_name(wordnet, 'WordNet') :- !.
aq_tool_name(kb, 'the knowledge base') :- !.
aq_tool_name(number, 'the number tool') :- !.
aq_tool_name(clock, 'the clock') :- !.
aq_tool_name(units, 'WordNet''s definition of the unit') :- !.
aq_tool_name(X, X).

aq_why(disagrees(Ts), T) :- !, aq_tools_text(Ts, TT), format(atom(T), '~w says otherwise', [TT]).
aq_why(unread, 'the reader cannot read it') :- !.
aq_why(other, 'it says no fact') :- !.
aq_why(no_sense, 'no sense of WordNet fits or is in common use, and no model was asked') :- !.
aq_why(off_topic, 'it is about another subject') :- !.
aq_why(denied, 'the model, asked again, says that it is false') :- !.
aq_why(denied(other), 'another model, asked, says that it is false') :- !.
aq_why(no_second, 'it was asked and gave no reply: no sentence was judged') :- !.
aq_why(under(T0), T) :- !, format(atom(T), 'it came with `~w'', which was dropped', [T0]).
aq_why(enough, T) :- !,
    answer_get(term_sentences, N),
    format(atom(T), 'a noun''s round keeps ~w of the model''s sentences', [N]).
aq_why(reversed(X, Y), T) :- !,
    aq_a(Y, AY),
    atomic_list_concat(XPs, '_', X), atomic_list_concat(XPs, ' ', X1),
    format(atom(T), 'WordNet says that ~w is a kind of ~w, not the reverse', [AY, X1]).
aq_why(about_word, 'it is about the word, not the thing') :- !.
aq_why(repeats(T0), T) :- !, format(atom(T), 'it says again what `~w'' says', [T0]).
aq_why(no_reply(none), 'the model did not answer') :- !.
aq_why(no_reply(S), T) :- !, format(atom(T), 'the model did not answer (status ~w)', [S]).
aq_why(resting(S), T) :- !, format(atom(T), 'the model was not asked: it rests ~w seconds more after a failed call', [S]).
aq_why(W, T) :- format(atom(T), '~q', [W]).

aq_a(W, AW) :-
    atomic_list_concat(Ps, '_', W), atomic_list_concat(Ps, ' ', W1),
    (   sub_atom(W1, 0, 1, _, C), memberchk(C, [a, e, i, o, u]) -> atom_concat('an ', W1, AW) ; atom_concat('a ', W1, AW) ).

%% The words of the kinds above a gloss word: the deep step takes no kind
%% above the gloss word itself for a sentence's noun (since 1.233.0: `A
%% spider spins wool.' was held through `silk', `a fabric made from the fine
%% threads ...', wool being a fabric too; the two are sister kinds).

%% The words of the kinds above a word's first two noun senses.
aq_genus(W, Gen) :-
    findall(H, ( aq_senses(W, Ss), member(sense(I, _, _, _, _, Ptrs), Ss), I =< 2,
                 member('@'-HO-n, Ptrs), catch(expand:ex_wn_synset(noun, HO, HLs, _, _, _), _, fail),
                 member(H, HLs) ), Gen).
