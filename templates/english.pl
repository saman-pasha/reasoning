%% templates/english.pl -- the template of English, for
%% library(reasoning/typology). Facts only; typology_load(english) reads it.

%% The orders: subject, verb, object; the article, the adjectives, the noun.
ty_order(english, clause, [s, v, o]).
ty_order(english, np, [d, a, n]).

%% THE NOUNS: the classes of the plural first, then the nouns. A class is
%% one fact, its endings From-To: the longest From that ends the singular
%% gives the plural. The first class is the one typology_import(english)
%% puts a noun in (templates/english-nouns.pl). A noun of a class is
%% ty_noun_in(english, Meaning, Gender, Animacy, Singular, Class): Gender
%% none (English has none), Animacy person, animate, inanimate or unknown
%% (a person is animate too). An irregular noun is one ty_noun/6 fact, its
%% plural in it.
ty_noun_class(english, regular, [''-s, s-ses, x-xes, z-zes, ch-ches, sh-shes,
                                 y-ies, ay-ays, ey-eys, oy-oys, uy-uys]).
ty_noun_class(english, ves, [f-ves, fe-ves]).
ty_noun_class(english, same, [''-'']).
ty_noun_class(english, oes, [o-oes]).
ty_noun_class(english, is_es, [is-es]).
ty_noun_class(english, us_i, [us-i]).
ty_noun_class(english, um_a, [um-a]).
ty_noun_class(english, on_a, [on-a]).
ty_noun_class(english, ices, [ix-ices, ex-ices]).
%% A noun of a word and `man' or `woman' (since 1.152.0): typology_import
%% puts one in this class where a word of its own comes before `man'
%% (fireman, policewoman, craftsman, ape-man: firemen), and a hand row
%% below names the rest.
ty_noun_class(english, men, [man-men]).
%% A noun of a word and a noun of the class ves (since 1.201.0):
%% typology_import puts one in the class ves where a word of its own comes
%% before a noun of this row (bookshelf, penknife, housewife, aardwolf,
%% meatloaf: bookshelves). Not leaf, life, half and self, whose compounds
%% take -s as often (cloverleafs, lowlifes, behalf).
ty_noun_list(english, ves_compound, [shelf, knife, wife, wolf, loaf, thief, sheaf]).

ty_noun_in(english, dog, none, animate, dog, regular).
ty_noun_in(english, cat, none, animate, cat, regular).
%% A noun of `man' that no word before it shows (the class men), and two
%% that a word before `man' shows wrong (caymans, dolmans).
ty_noun_in(english, henchman, none, unknown, henchman, men).
ty_noun_in(english, yeoman, none, unknown, yeoman, men).
ty_noun_in(english, midshipman, none, person, midshipman, men).
ty_noun_in(english, ombudsman, none, person, ombudsman, men).
ty_noun_in(english, merman, none, unknown, merman, men).
ty_noun_in(english, plainclothesman, none, unknown, plainclothesman, men).
ty_noun_in(english, 'he-man', none, unknown, 'he-man', men).
ty_noun_in(english, 'yes-man', none, unknown, 'yes-man', men).
ty_noun_in(english, 'ex-serviceman', none, unknown, 'ex-serviceman', men).
ty_noun_in(english, boogeyman, none, unknown, boogeyman, men).
ty_noun_in(english, dalesman, none, unknown, dalesman, men).
ty_noun_in(english, bedesman, none, person, bedesman, men).
ty_noun_in(english, fugleman, none, unknown, fugleman, men).
ty_noun_in(english, lowerclassman, none, unknown, lowerclassman, men).
ty_noun_in(english, cayman, none, unknown, cayman, regular).
ty_noun_in(english, dolman, none, unknown, dolman, regular).
%% Nouns the vocabularies make animate by another meaning of their word
%% (since 1.170.0): Italian `burro' butter, Spanish `burro' a donkey;
%% `riccio' a curl and a hedgehog; `maiale' pork and a pig; Spanish `rata'
%% a rat, Italian `rata' a rate; `porcile' a sty. Animate, `He likes
%% butter.' had no reading (a bare noun is no animal's). And nouns whose
%% first WordNet sense is a thing (lexicon/noun.txt) that the vocabularies
%% make persons the same way.
ty_noun_in(english, butter, none, unknown, butter, regular).
ty_noun_in(english, cape, none, unknown, cape, regular).
ty_noun_in(english, dam, none, unknown, dam, regular).
ty_noun_in(english, dispenser, none, unknown, dispenser, regular).
ty_noun_in(english, pool, none, unknown, pool, regular).
ty_noun_in(english, rent, none, unknown, rent, regular).
ty_noun_in(english, rental, none, unknown, rental, regular).
ty_noun_in(english, shovel, none, unknown, shovel, regular).
ty_noun_in(english, curl, none, unknown, curl, regular).
ty_noun_in(english, pork, none, unknown, pork, regular).
ty_noun_in(english, rate, none, unknown, rate, regular).
ty_noun_in(english, sty, none, unknown, sty, regular).
%% March, the month: a meaning of its own (templates/topics.pl).
ty_noun_in(english, march_month, none, unknown, 'March', regular).
ty_noun_in(english, boy, none, person, boy, regular).
ty_noun_in(english, girl, none, person, girl, regular).
ty_noun_in(english, book, none, inanimate, book, regular).
ty_noun_in(english, wife, none, person, wife, ves).
ty_noun_in(english, knife, none, inanimate, knife, ves).
ty_noun_in(english, life, none, inanimate, life, ves).
ty_noun_in(english, leaf, none, inanimate, leaf, ves).
ty_noun_in(english, wolf, none, animate, wolf, ves).
ty_noun_in(english, half, none, inanimate, half, ves).
ty_noun_in(english, shelf, none, inanimate, shelf, ves).
ty_noun_in(english, thief, none, person, thief, ves).
ty_noun_in(english, loaf, none, inanimate, loaf, ves).
ty_noun_in(english, calf, none, animate, calf, ves).
ty_noun_in(english, self, none, inanimate, self, ves).
ty_noun_in(english, sheaf, none, inanimate, sheaf, ves).
ty_noun_in(english, sheep, none, animate, sheep, same).
ty_noun_in(english, fish, none, animate, fish, same).
ty_noun_in(english, deer, none, animate, deer, same).
%% `cattle', a plural with no other form (since 1.201.0: `So many head of
%% cattle.', where `cattles' was written).
ty_noun_in(english, cattle, none, animate, cattle, same).
%% A noun of a group that takes a plural verb with no -s (since 1.152.0:
%% `Emergency police were on hand.').
ty_noun_in(english, police, none, person, police, same).
ty_noun_in(english, poultry, none, animate, poultry, same).
ty_noun_in(english, clergy, none, person, clergy, same).
ty_noun_in(english, moose, none, animate, moose, same).
ty_noun_in(english, salmon, none, animate, salmon, same).
ty_noun_in(english, trout, none, animate, trout, same).
ty_noun_in(english, swine, none, animate, swine, same).
%% A noun of no singular whose word no singular noun makes (since 1.167.0:
%% `The clothes were dry.', where WordNet's lemma `clothes' was a singular
%% with a regular plural): singular too, as through 1.166.0, so a line that
%% read keeps its reading.
ty_noun_in(english, clothes, none, inanimate, clothes, same).
ty_noun_in(english, scissors, none, inanimate, scissors, same).
ty_noun_in(english, tongs, none, inanimate, tongs, same).
ty_noun_in(english, surroundings, none, inanimate, surroundings, same).
ty_noun_in(english, earnings, none, inanimate, earnings, same).
ty_noun_in(english, tidings, none, inanimate, tidings, same).
ty_noun_in(english, bison, none, animate, bison, same).
ty_noun_in(english, species, none, inanimate, species, same).
ty_noun_in(english, series, none, inanimate, series, same).
ty_noun_in(english, aircraft, none, inanimate, aircraft, same).
ty_noun_in(english, offspring, none, unknown, offspring, same).
ty_noun_in(english, potato, none, inanimate, potato, oes).
ty_noun_in(english, tomato, none, inanimate, tomato, oes).
ty_noun_in(english, hero, none, person, hero, oes).
ty_noun_in(english, echo, none, inanimate, echo, oes).
ty_noun_in(english, veto, none, inanimate, veto, oes).
ty_noun_in(english, torpedo, none, inanimate, torpedo, oes).
ty_noun_in(english, embargo, none, inanimate, embargo, oes).
ty_noun_in(english, crisis, none, inanimate, crisis, is_es).
ty_noun_in(english, thesis, none, inanimate, thesis, is_es).
ty_noun_in(english, analysis, none, inanimate, analysis, is_es).
ty_noun_in(english, basis, none, inanimate, basis, is_es).
ty_noun_in(english, hypothesis, none, inanimate, hypothesis, is_es).
ty_noun_in(english, diagnosis, none, inanimate, diagnosis, is_es).
ty_noun_in(english, axis, none, inanimate, axis, is_es).
ty_noun_in(english, synopsis, none, inanimate, synopsis, is_es).
ty_noun_in(english, parenthesis, none, inanimate, parenthesis, is_es).
ty_noun_in(english, emphasis, none, inanimate, emphasis, is_es).
ty_noun_in(english, oasis, none, inanimate, oasis, is_es).
ty_noun_in(english, ellipsis, none, inanimate, ellipsis, is_es).
ty_noun_in(english, prognosis, none, inanimate, prognosis, is_es).
ty_noun_in(english, cactus, none, inanimate, cactus, us_i).
ty_noun_in(english, fungus, none, inanimate, fungus, us_i).
ty_noun_in(english, nucleus, none, inanimate, nucleus, us_i).
ty_noun_in(english, radius, none, inanimate, radius, us_i).
ty_noun_in(english, stimulus, none, inanimate, stimulus, us_i).
ty_noun_in(english, alumnus, none, person, alumnus, us_i).
ty_noun_in(english, locus, none, inanimate, locus, us_i).
ty_noun_in(english, curriculum, none, inanimate, curriculum, um_a).
ty_noun_in(english, bacterium, none, animate, bacterium, um_a).
ty_noun_in(english, stratum, none, inanimate, stratum, um_a).
ty_noun_in(english, memorandum, none, inanimate, memorandum, um_a).
ty_noun_in(english, erratum, none, inanimate, erratum, um_a).
ty_noun_in(english, phenomenon, none, inanimate, phenomenon, on_a).
ty_noun_in(english, criterion, none, inanimate, criterion, on_a).
ty_noun_in(english, matrix, none, inanimate, matrix, ices).
ty_noun_in(english, vertex, none, inanimate, vertex, ices).
ty_noun_in(english, appendix, none, inanimate, appendix, ices).
ty_noun_in(english, vortex, none, inanimate, vortex, ices).
%% `medicine' no person's noun (since 1.179.0): a vocabulary's word of it
%% means `doctor' too and is a person (Italian `medicina'), and the import
%% made `medicine' one, so `He likes medicine.' had no reading.
ty_noun_in(english, medicine, none, unknown, medicine, regular).

%% The irregular nouns: one fact each, the plural in it.
ty_noun(english, mouse, none, animate, mouse, mice).
ty_noun(english, louse, none, animate, louse, lice).
ty_noun(english, man, none, person, man, men).
ty_noun(english, woman, none, person, woman, women).
ty_noun(english, child, none, person, child, children).
ty_noun(english, person, none, person, person, people).
ty_noun(english, foot, none, inanimate, foot, feet).
ty_noun(english, tooth, none, inanimate, tooth, teeth).
ty_noun(english, goose, none, animate, goose, geese).
ty_noun(english, ox, none, animate, ox, oxen).
%% fruit, whose plural is either (since 1.152.0: `Fresh fruit are railed
%% from Italy.'); fruits is the one written.
ty_noun(english, fruit, none, unknown, fruit, fruits).
ty_noun(english, fruit, none, unknown, fruit, fruit).
%% `other' a person, its plural `others' (since 1.147.0: `He shared his
%% catch with the others.', `What others think is indifferent to him.').
ty_noun(english, other, none, person, other, others).
%% `sales' a noun of its own (since 1.159.0), WordNet's lemma, its plural
%% the same word: the noun before a noun of `the sales tax', `a sales
%% manager', which the import's list leaves out as the plural of `sale'.
%% Since 1.160.0 the plural of `sale' is read first where both may stand
%% (`He made two sales.' np(sale, pl, two, [])).
ty_noun(english, sales, none, inanimate, sales, sales).
%% A number's word as a noun alone (since 1.205.0: `The binary number system
%% has two as its base.', `to retire at fifty'), as the import's row of
%% `ten' makes it; before a noun the word is the article (`two doors').
ty_noun(english, two, none, unknown, two, twos).
ty_noun(english, three, none, unknown, three, threes).
ty_noun(english, four, none, unknown, four, fours).
ty_noun(english, five, none, unknown, five, fives).
ty_noun(english, six, none, unknown, six, sixes).
ty_noun(english, seven, none, unknown, seven, sevens).
ty_noun(english, eight, none, unknown, eight, eights).
ty_noun(english, nine, none, unknown, nine, nines).
ty_noun(english, eleven, none, unknown, eleven, elevens).
ty_noun(english, twelve, none, unknown, twelve, twelves).
ty_noun(english, twenty, none, unknown, twenty, twenties).
ty_noun(english, thirty, none, unknown, thirty, thirties).
ty_noun(english, forty, none, unknown, forty, forties).
ty_noun(english, fifty, none, unknown, fifty, fifties).
%% Since 1.226.0 the teens and the decades the import has not, and a
%% decade and a unit joined by a hyphen (`Seven plus thirty-five is
%% forty-two.').
ty_noun(english, sixteen, none, unknown, sixteen, sixteens).
ty_noun(english, seventeen, none, unknown, seventeen, seventeens).
ty_noun(english, eighteen, none, unknown, eighteen, eighteens).
ty_noun(english, sixty, none, unknown, sixty, sixties).
ty_noun(english, seventy, none, unknown, seventy, seventies).
ty_noun(english, eighty, none, unknown, eighty, eighties).
ty_noun(english, ninety, none, unknown, ninety, nineties).
ty_noun(english, 'thirty-one', none, unknown, 'thirty-one', 'thirty-ones').
ty_noun(english, 'thirty-two', none, unknown, 'thirty-two', 'thirty-twos').
ty_noun(english, 'thirty-three', none, unknown, 'thirty-three', 'thirty-threes').
ty_noun(english, 'thirty-four', none, unknown, 'thirty-four', 'thirty-fours').
ty_noun(english, 'thirty-five', none, unknown, 'thirty-five', 'thirty-fives').
ty_noun(english, 'thirty-six', none, unknown, 'thirty-six', 'thirty-sixes').
ty_noun(english, 'thirty-seven', none, unknown, 'thirty-seven', 'thirty-sevens').
ty_noun(english, 'thirty-eight', none, unknown, 'thirty-eight', 'thirty-eights').
ty_noun(english, 'thirty-nine', none, unknown, 'thirty-nine', 'thirty-nines').
ty_noun(english, 'forty-one', none, unknown, 'forty-one', 'forty-ones').
ty_noun(english, 'forty-two', none, unknown, 'forty-two', 'forty-twos').
ty_noun(english, 'forty-three', none, unknown, 'forty-three', 'forty-threes').
ty_noun(english, 'forty-four', none, unknown, 'forty-four', 'forty-fours').
ty_noun(english, 'forty-six', none, unknown, 'forty-six', 'forty-sixes').
ty_noun(english, 'forty-seven', none, unknown, 'forty-seven', 'forty-sevens').
ty_noun(english, 'forty-eight', none, unknown, 'forty-eight', 'forty-eights').
ty_noun(english, 'forty-nine', none, unknown, 'forty-nine', 'forty-nines').
ty_noun(english, 'fifty-one', none, unknown, 'fifty-one', 'fifty-ones').
ty_noun(english, 'fifty-two', none, unknown, 'fifty-two', 'fifty-twos').
ty_noun(english, 'fifty-three', none, unknown, 'fifty-three', 'fifty-threes').
ty_noun(english, 'fifty-four', none, unknown, 'fifty-four', 'fifty-fours').
ty_noun(english, 'fifty-five', none, unknown, 'fifty-five', 'fifty-fives').
ty_noun(english, 'fifty-six', none, unknown, 'fifty-six', 'fifty-sixes').
ty_noun(english, 'fifty-seven', none, unknown, 'fifty-seven', 'fifty-sevens').
ty_noun(english, 'fifty-eight', none, unknown, 'fifty-eight', 'fifty-eights').
ty_noun(english, 'fifty-nine', none, unknown, 'fifty-nine', 'fifty-nines').
ty_noun(english, 'sixty-one', none, unknown, 'sixty-one', 'sixty-ones').
ty_noun(english, 'sixty-two', none, unknown, 'sixty-two', 'sixty-twos').
ty_noun(english, 'sixty-three', none, unknown, 'sixty-three', 'sixty-threes').
ty_noun(english, 'sixty-four', none, unknown, 'sixty-four', 'sixty-fours').
ty_noun(english, 'sixty-five', none, unknown, 'sixty-five', 'sixty-fives').
ty_noun(english, 'sixty-six', none, unknown, 'sixty-six', 'sixty-sixes').
ty_noun(english, 'sixty-seven', none, unknown, 'sixty-seven', 'sixty-sevens').
ty_noun(english, 'sixty-eight', none, unknown, 'sixty-eight', 'sixty-eights').
ty_noun(english, 'seventy-one', none, unknown, 'seventy-one', 'seventy-ones').
ty_noun(english, 'seventy-two', none, unknown, 'seventy-two', 'seventy-twos').
ty_noun(english, 'seventy-three', none, unknown, 'seventy-three', 'seventy-threes').
ty_noun(english, 'seventy-four', none, unknown, 'seventy-four', 'seventy-fours').
ty_noun(english, 'seventy-five', none, unknown, 'seventy-five', 'seventy-fives').
ty_noun(english, 'seventy-six', none, unknown, 'seventy-six', 'seventy-sixes').
ty_noun(english, 'seventy-seven', none, unknown, 'seventy-seven', 'seventy-sevens').
ty_noun(english, 'seventy-nine', none, unknown, 'seventy-nine', 'seventy-nines').
ty_noun(english, 'eighty-one', none, unknown, 'eighty-one', 'eighty-ones').
ty_noun(english, 'eighty-two', none, unknown, 'eighty-two', 'eighty-twos').
ty_noun(english, 'eighty-three', none, unknown, 'eighty-three', 'eighty-threes').
ty_noun(english, 'eighty-four', none, unknown, 'eighty-four', 'eighty-fours').
ty_noun(english, 'eighty-five', none, unknown, 'eighty-five', 'eighty-fives').
ty_noun(english, 'eighty-six', none, unknown, 'eighty-six', 'eighty-sixes').
ty_noun(english, 'eighty-seven', none, unknown, 'eighty-seven', 'eighty-sevens').
ty_noun(english, 'eighty-eight', none, unknown, 'eighty-eight', 'eighty-eights').
ty_noun(english, 'eighty-nine', none, unknown, 'eighty-nine', 'eighty-nines').
ty_noun(english, 'ninety-one', none, unknown, 'ninety-one', 'ninety-ones').
ty_noun(english, 'ninety-two', none, unknown, 'ninety-two', 'ninety-twos').
ty_noun(english, 'ninety-three', none, unknown, 'ninety-three', 'ninety-threes').
ty_noun(english, 'ninety-four', none, unknown, 'ninety-four', 'ninety-fours').
ty_noun(english, 'ninety-five', none, unknown, 'ninety-five', 'ninety-fives').
ty_noun(english, 'ninety-six', none, unknown, 'ninety-six', 'ninety-sixes').
ty_noun(english, 'ninety-seven', none, unknown, 'ninety-seven', 'ninety-sevens').
ty_noun(english, 'ninety-eight', none, unknown, 'ninety-eight', 'ninety-eights').
ty_noun(english, 'ninety-nine', none, unknown, 'ninety-nine', 'ninety-nines').
%% `no' as a noun (since 1.205.0), read only before a copula's word (`His
%% no was loud and clear.'; `She is no more.' and `no eggs' keep the
%% article).
ty_noun(english, no, none, inanimate, no, noes).

%% The words of grammar, which typology_import(english) never takes from
%% lexicon/ as a noun, a verb, an adjective or an adverb: each is the
%% grammar's, or waits for its grammar (TYPOLOGY-PLAN.md, STATUS.md).
ty_closed(english, [a, an, the, this, that, these, those, some, any, no, none, every, each, all, both,
                    someone, something, somebody, everyone, everything, everybody, nothing, nobody,
                    anyone, anything, anybody,
                    either, neither, many, much, more, most, few, fewer, less, least, several, such,
                    own, other, another, and, or, but, nor, yet, so, if, then, than, as, because,
                    although, though, while, whereas, unless, until, till, since, when, whenever,
                    where, wherever, why, how, what, whatever, who, whoever, whom, whose, which,
                    whichever, there, here, i, me, my, mine, myself, you, your, yours, yourself,
                    yourselves, he, him, his, himself, she, her, hers, herself, it, its, itself, we,
                    us, our, ours, ourselves, they, them, their, theirs, themselves, one, two, three,
                    four, five, six, seven, eight, nine, ten, eleven, twelve, twenty, thirty, forty,
                    fifty, hundred, thousand, million, billion, not, yes, to, of, in, on, at, by,
                    for, with, from, into, onto, upon, over, under, up, down, out, off, about,
                    above, across, after, against, along, among, amongst, around, before, behind,
                    below, beneath, beside, besides, between, beyond, during, except, inside, near,
                    outside, through, throughout, toward, towards, underneath, unlike, via, within, astride,
                    without, be, am, is, are, was, were, been, being, will, would, shall, should,
                    can, could, may, might, must, ought, do, does, did, have, has, had, very, too,
                    also, just, only, even, ever, never, always, often, still, already, again,
                    almost, quite, rather, perhaps]).

%% The adjectives do not change.
ty_adjective(english, big, any, any, big).
ty_adjective(english, small, any, any, small).
ty_adjective(english, black, any, any, black).
ty_adjective(english, red, any, any, red).
%% `devilled', an adjective of cooking no table has (since 1.179.0:
%% `Devilled eggs.'), `deviled' its other spelling, read and never written.
ty_adjective(english, devilled, any, any, devilled).
ty_adjective(english, devilled, any, any, deviled).

%% THE VERBS: the classes of the conjugation first, then the verbs. A class
%% is one fact, ty_conjugation(english, Class, Parts): each part --
%% present(sg), present(pl), past(sg), past(pl), participle -- and its rule:
%% base (the base itself), endings From-To on the base (the longest From
%% that ends it), or another part (its form). The negatives are the rule
%% below. typology_import(english) puts a verb in the first class whose
%% ty_class_when/4 pattern its base fits, else in the first class
%% (templates/english-verbs.pl).
ty_conjugation(english, regular, [present(sg)-[''-s, s-ses, x-xes, z-zes, ch-ches, sh-shes, o-oes,
                                               y-ies, ay-ays, ey-eys, oy-oys, uy-uys],
                                  present(pl)-base,
                                  past(sg)-[''-ed, e-ed, y-ied, ay-ayed, ey-eyed, oy-oyed, uy-uyed],
                                  past(pl)-past(sg),
                                  participle-past(sg)]).
ty_conjugation(english, double, [present(sg)-[''-s],
                                 present(pl)-base,
                                 past(sg)-[b-bbed, d-dded, g-gged, l-lled, m-mmed, n-nned, p-pped,
                                           r-rred, t-tted],
                                 past(pl)-past(sg),
                                 participle-past(sg)]).
ty_conjugation(english, ck, [present(sg)-[''-s],
                             present(pl)-base,
                             past(sg)-[c-cked],
                             past(pl)-past(sg),
                             participle-past(sg)]).
%% A verb of one syllable, one vowel before a last consonant that doubles,
%% is of the class double (`stop', `plan'); one of more syllables only by
%% its row below (`admit').
ty_letters(english, consonant, [b, c, d, f, g, h, j, k, l, m, n, p, q, r, s, t, v, w, x, y, z]).
ty_letters(english, doubling, [b, d, g, l, m, n, p, r, t]).
ty_class_when(english, verb, double, [star(consonant), vowel, doubling]).

%% The verbs of a class the import cannot tell from the base.
ty_verb_in(english, admit, admit, double).
ty_verb_in(english, firm, firm, regular).
%% bloody is an adverb row (You are bloody right.), and a row hides
%% WordNet's verb of the word: the verb is said here.
ty_verb_in(english, bloody, bloody, regular).
ty_verb_in(english, commit, commit, double).
ty_verb_in(english, permit, permit, double).
ty_verb_in(english, omit, omit, double).
ty_verb_in(english, submit, submit, double).
ty_verb_in(english, emit, emit, double).
ty_verb_in(english, transmit, transmit, double).
ty_verb_in(english, remit, remit, double).
ty_verb_in(english, refer, refer, double).
ty_verb_in(english, prefer, prefer, double).
ty_verb_in(english, defer, defer, double).
ty_verb_in(english, confer, confer, double).
ty_verb_in(english, infer, infer, double).
ty_verb_in(english, occur, occur, double).
ty_verb_in(english, recur, recur, double).
ty_verb_in(english, incur, incur, double).
ty_verb_in(english, deter, deter, double).
ty_verb_in(english, control, control, double).
ty_verb_in(english, patrol, patrol, double).
ty_verb_in(english, compel, compel, double).
ty_verb_in(english, expel, expel, double).
ty_verb_in(english, propel, propel, double).
ty_verb_in(english, repel, repel, double).
ty_verb_in(english, excel, excel, double).
ty_verb_in(english, rebel, rebel, double).
ty_verb_in(english, regret, regret, double).
ty_verb_in(english, abhor, abhor, double).
ty_verb_in(english, acquit, acquit, double).
ty_verb_in(english, equip, equip, double).
ty_verb_in(english, outwit, outwit, double).
ty_verb_in(english, befit, befit, double).
ty_verb_in(english, abet, abet, double).
ty_verb_in(english, allot, allot, double).
ty_verb_in(english, annul, annul, double).
ty_verb_in(english, debug, debug, double).
ty_verb_in(english, dispel, dispel, double).
ty_verb_in(english, inter, inter, double).
ty_verb_in(english, kidnap, kidnap, double).
ty_verb_in(english, overlap, overlap, double).
ty_verb_in(english, overstep, overstep, double).
ty_verb_in(english, transfer, transfer, double).
ty_verb_in(english, unplug, unplug, double).
ty_verb_in(english, unfit, unfit, double).
ty_verb_in(english, format, format, double).
ty_verb_in(english, program, program, double).
ty_verb_in(english, embed, embed, double).
ty_verb_in(english, handicap, handicap, double).
ty_verb_in(english, rebut, rebut, double).
ty_verb_in(english, recap, recap, double).
ty_verb_in(english, outfit, outfit, double).
ty_verb_in(english, outstrip, outstrip, double).
ty_verb_in(english, sidestep, sidestep, double).
ty_verb_in(english, unzip, unzip, double).
ty_verb_in(english, quip, quip, double).
ty_verb_in(english, panic, panic, ck).
ty_verb_in(english, picnic, picnic, ck).
ty_verb_in(english, mimic, mimic, ck).
ty_verb_in(english, traffic, traffic, ck).
ty_verb_in(english, frolic, frolic, ck).

%% The irregular verbs: one fact each, ty_irregular_verb(english, Meaning,
%% Base, Class, Parts), the parts its class does not make (`saw', `seen');
%% the class makes the rest (`sees'). `be' is the copula's, and `do' the
%% auxiliary's: as a main verb it waits for the verbs' objects, without
%% which `Yes, he does.' reads as `he does' with no object too. The forms
%% are American: `traveled', `burned', `learned'.
ty_irregular_verb(english, arise, arise, regular, [past(sg)-arose, participle-arisen]).
ty_irregular_verb(english, awake, awake, regular, [past(sg)-awoke, participle-awoken]).
ty_irregular_verb(english, bear, bear, regular, [past(sg)-bore, participle-borne]).
ty_irregular_verb(english, beat, beat, regular, [past(sg)-beat, participle-beaten]).
ty_irregular_verb(english, become, become, regular, [past(sg)-became, participle-become]).
ty_irregular_verb(english, befall, befall, regular, [past(sg)-befell, participle-befallen]).
ty_irregular_verb(english, beget, beget, regular, [past(sg)-begot, participle-begotten]).
ty_irregular_verb(english, begin, begin, regular, [past(sg)-began, participle-begun]).
ty_irregular_verb(english, behold, behold, regular, [past(sg)-beheld, participle-beheld]).
ty_irregular_verb(english, bend, bend, regular, [past(sg)-bent, participle-bent]).
ty_irregular_verb(english, beseech, beseech, regular, [past(sg)-besought, participle-besought]).
ty_irregular_verb(english, bet, bet, regular, [past(sg)-bet, participle-bet]).
ty_irregular_verb(english, bid, bid, regular, [past(sg)-bid, participle-bid]).
ty_irregular_verb(english, bind, bind, regular, [past(sg)-bound, participle-bound]).
ty_irregular_verb(english, bite, bite, regular, [past(sg)-bit, participle-bitten]).
ty_irregular_verb(english, bleed, bleed, regular, [past(sg)-bled, participle-bled]).
ty_irregular_verb(english, blow, blow, regular, [past(sg)-blew, participle-blown]).
ty_irregular_verb(english, break, break, regular, [past(sg)-broke, participle-broken]).
ty_irregular_verb(english, breed, breed, regular, [past(sg)-bred, participle-bred]).
ty_irregular_verb(english, bring, bring, regular, [past(sg)-brought, participle-brought]).
ty_irregular_verb(english, broadcast, broadcast, regular, [past(sg)-broadcast, participle-broadcast]).
ty_irregular_verb(english, build, build, regular, [past(sg)-built, participle-built]).
ty_irregular_verb(english, burst, burst, regular, [past(sg)-burst, participle-burst]).
ty_irregular_verb(english, buy, buy, regular, [past(sg)-bought, participle-bought]).
ty_irregular_verb(english, cast, cast, regular, [past(sg)-cast, participle-cast]).
ty_irregular_verb(english, catch, catch, regular, [past(sg)-caught, participle-caught]).
ty_irregular_verb(english, choose, choose, regular, [past(sg)-chose, participle-chosen]).
ty_irregular_verb(english, cling, cling, regular, [past(sg)-clung, participle-clung]).
ty_irregular_verb(english, come, come, regular, [past(sg)-came, participle-come]).
ty_irregular_verb(english, cost, cost, regular, [past(sg)-cost, participle-cost]).
ty_irregular_verb(english, creep, creep, regular, [past(sg)-crept, participle-crept]).
ty_irregular_verb(english, cut, cut, regular, [past(sg)-cut, participle-cut]).
ty_irregular_verb(english, deal, deal, regular, [past(sg)-dealt, participle-dealt]).
ty_irregular_verb(english, dig, dig, regular, [past(sg)-dug, participle-dug]).
ty_irregular_verb(english, draw, draw, regular, [past(sg)-drew, participle-drawn]).
ty_irregular_verb(english, drink, drink, regular, [past(sg)-drank, participle-drunk]).
ty_irregular_verb(english, drive, drive, regular, [past(sg)-drove, participle-driven]).
ty_irregular_verb(english, dwell, dwell, regular, [past(sg)-dwelt, participle-dwelt]).
ty_irregular_verb(english, eat, eat, regular, [past(sg)-ate, participle-eaten]).
ty_irregular_verb(english, fall, fall, regular, [past(sg)-fell, participle-fallen]).
ty_irregular_verb(english, feed, feed, regular, [past(sg)-fed, participle-fed]).
ty_irregular_verb(english, feel, feel, regular, [past(sg)-felt, participle-felt]).
ty_irregular_verb(english, fight, fight, regular, [past(sg)-fought, participle-fought]).
ty_irregular_verb(english, find, find, regular, [past(sg)-found, participle-found]).
ty_irregular_verb(english, flee, flee, regular, [past(sg)-fled, participle-fled]).
ty_irregular_verb(english, fling, fling, regular, [past(sg)-flung, participle-flung]).
ty_irregular_verb(english, fly, fly, regular, [past(sg)-flew, participle-flown]).
ty_irregular_verb(english, forbid, forbid, regular, [past(sg)-forbade, participle-forbidden]).
ty_irregular_verb(english, forecast, forecast, regular, [past(sg)-forecast, participle-forecast]).
ty_irregular_verb(english, forego, forego, regular, [past(sg)-forewent, participle-foregone]).
ty_irregular_verb(english, foresee, foresee, regular, [past(sg)-foresaw, participle-foreseen]).
ty_irregular_verb(english, foretell, foretell, regular, [past(sg)-foretold, participle-foretold]).
ty_irregular_verb(english, forget, forget, regular, [past(sg)-forgot, participle-forgotten]).
ty_irregular_verb(english, forgive, forgive, regular, [past(sg)-forgave, participle-forgiven]).
ty_irregular_verb(english, forgo, forgo, regular, [past(sg)-forwent, participle-forgone]).
ty_irregular_verb(english, forsake, forsake, regular, [past(sg)-forsook, participle-forsaken]).
ty_irregular_verb(english, freeze, freeze, regular, [past(sg)-froze, participle-frozen]).
ty_irregular_verb(english, get, get, regular, [past(sg)-got, participle-gotten]).
ty_irregular_verb(english, give, give, regular, [past(sg)-gave, participle-given]).
ty_irregular_verb(english, go, go, regular, [past(sg)-went, participle-gone]).
ty_irregular_verb(english, do, do, regular, [past(sg)-did, participle-done]).
ty_irregular_verb(english, grind, grind, regular, [past(sg)-ground, participle-ground]).
ty_irregular_verb(english, grow, grow, regular, [past(sg)-grew, participle-grown]).
ty_irregular_verb(english, hang, hang, regular, [past(sg)-hung, participle-hung]).
ty_irregular_verb(english, have, have, regular, [present(sg)-has, past(sg)-had, participle-had]).
ty_irregular_verb(english, hear, hear, regular, [past(sg)-heard, participle-heard]).
ty_irregular_verb(english, hew, hew, regular, [past(sg)-hewed, participle-hewn]).
ty_irregular_verb(english, hide, hide, regular, [past(sg)-hid, participle-hidden]).
ty_irregular_verb(english, hit, hit, regular, [past(sg)-hit, participle-hit]).
ty_irregular_verb(english, hold, hold, regular, [past(sg)-held, participle-held]).
ty_irregular_verb(english, hurt, hurt, regular, [past(sg)-hurt, participle-hurt]).
ty_irregular_verb(english, input, input, regular, [past(sg)-input, participle-input]).
ty_irregular_verb(english, interweave, interweave, regular, [past(sg)-interwove, participle-interwoven]).
ty_irregular_verb(english, keep, keep, regular, [past(sg)-kept, participle-kept]).
ty_irregular_verb(english, kneel, kneel, regular, [past(sg)-knelt, participle-knelt]).
ty_irregular_verb(english, knit, knit, regular, [past(sg)-knit, participle-knit]).
ty_irregular_verb(english, know, know, regular, [past(sg)-knew, participle-known]).
ty_irregular_verb(english, lay, lay, regular, [past(sg)-laid, participle-laid]).
ty_irregular_verb(english, lead, lead, regular, [past(sg)-led, participle-led]).
ty_irregular_verb(english, leave, leave, regular, [past(sg)-left, participle-left]).
ty_irregular_verb(english, lend, lend, regular, [past(sg)-lent, participle-lent]).
ty_irregular_verb(english, let, let, regular, [past(sg)-let, participle-let]).
ty_irregular_verb(english, lie, lie, regular, [past(sg)-lay, participle-lain]).
ty_irregular_verb(english, light, light, regular, [past(sg)-lit, participle-lit]).
ty_irregular_verb(english, lose, lose, regular, [past(sg)-lost, participle-lost]).
ty_irregular_verb(english, make, make, regular, [past(sg)-made, participle-made]).
ty_irregular_verb(english, mean, mean, regular, [past(sg)-meant, participle-meant]).
ty_irregular_verb(english, meet, meet, regular, [past(sg)-met, participle-met]).
ty_irregular_verb(english, mishear, mishear, regular, [past(sg)-misheard, participle-misheard]).
ty_irregular_verb(english, mislay, mislay, regular, [past(sg)-mislaid, participle-mislaid]).
ty_irregular_verb(english, mislead, mislead, regular, [past(sg)-misled, participle-misled]).
ty_irregular_verb(english, misread, misread, regular, [past(sg)-misread, participle-misread]).
ty_irregular_verb(english, mistake, mistake, regular, [past(sg)-mistook, participle-mistaken]).
ty_irregular_verb(english, misunderstand, misunderstand, regular, [past(sg)-misunderstood, participle-misunderstood]).
ty_irregular_verb(english, mow, mow, regular, [past(sg)-mowed, participle-mown]).
ty_irregular_verb(english, offset, offset, regular, [past(sg)-offset, participle-offset]).
ty_irregular_verb(english, outbid, outbid, regular, [past(sg)-outbid, participle-outbid]).
ty_irregular_verb(english, outdo, outdo, regular, [past(sg)-outdid, participle-outdone]).
ty_irregular_verb(english, outgrow, outgrow, regular, [past(sg)-outgrew, participle-outgrown]).
ty_irregular_verb(english, output, output, regular, [past(sg)-output, participle-output]).
ty_irregular_verb(english, outrun, outrun, regular, [past(sg)-outran, participle-outrun]).
ty_irregular_verb(english, outsell, outsell, regular, [past(sg)-outsold, participle-outsold]).
ty_irregular_verb(english, overcome, overcome, regular, [past(sg)-overcame, participle-overcome]).
ty_irregular_verb(english, overdo, overdo, regular, [past(sg)-overdid, participle-overdone]).
ty_irregular_verb(english, overeat, overeat, regular, [past(sg)-overate, participle-overeaten]).
ty_irregular_verb(english, overhear, overhear, regular, [past(sg)-overheard, participle-overheard]).
ty_irregular_verb(english, overpay, overpay, regular, [past(sg)-overpaid, participle-overpaid]).
ty_irregular_verb(english, override, override, regular, [past(sg)-overrode, participle-overridden]).
ty_irregular_verb(english, overrun, overrun, regular, [past(sg)-overran, participle-overrun]).
ty_irregular_verb(english, oversee, oversee, regular, [past(sg)-oversaw, participle-overseen]).
ty_irregular_verb(english, oversleep, oversleep, regular, [past(sg)-overslept, participle-overslept]).
ty_irregular_verb(english, overtake, overtake, regular, [past(sg)-overtook, participle-overtaken]).
ty_irregular_verb(english, overthrow, overthrow, regular, [past(sg)-overthrew, participle-overthrown]).
ty_irregular_verb(english, partake, partake, regular, [past(sg)-partook, participle-partaken]).
ty_irregular_verb(english, pay, pay, regular, [past(sg)-paid, participle-paid]).
ty_irregular_verb(english, put, put, regular, [past(sg)-put, participle-put]).
ty_irregular_verb(english, quit, quit, regular, [past(sg)-quit, participle-quit]).
ty_irregular_verb(english, read, read, regular, [past(sg)-read, participle-read]).
ty_irregular_verb(english, rebuild, rebuild, regular, [past(sg)-rebuilt, participle-rebuilt]).
ty_irregular_verb(english, recast, recast, regular, [past(sg)-recast, participle-recast]).
ty_irregular_verb(english, redo, redo, regular, [past(sg)-redid, participle-redone]).
ty_irregular_verb(english, remake, remake, regular, [past(sg)-remade, participle-remade]).
ty_irregular_verb(english, repay, repay, regular, [past(sg)-repaid, participle-repaid]).
ty_irregular_verb(english, reread, reread, regular, [past(sg)-reread, participle-reread]).
ty_irregular_verb(english, rerun, rerun, regular, [past(sg)-reran, participle-rerun]).
ty_irregular_verb(english, resell, resell, regular, [past(sg)-resold, participle-resold]).
ty_irregular_verb(english, reset, reset, regular, [past(sg)-reset, participle-reset]).
ty_irregular_verb(english, retell, retell, regular, [past(sg)-retold, participle-retold]).
ty_irregular_verb(english, rethink, rethink, regular, [past(sg)-rethought, participle-rethought]).
ty_irregular_verb(english, rewind, rewind, regular, [past(sg)-rewound, participle-rewound]).
ty_irregular_verb(english, rewrite, rewrite, regular, [past(sg)-rewrote, participle-rewritten]).
ty_irregular_verb(english, rid, rid, regular, [past(sg)-rid, participle-rid]).
ty_irregular_verb(english, ride, ride, regular, [past(sg)-rode, participle-ridden]).
ty_irregular_verb(english, ring, ring, regular, [past(sg)-rang, participle-rung]).
ty_irregular_verb(english, rise, rise, regular, [past(sg)-rose, participle-risen]).
ty_irregular_verb(english, run, run, regular, [past(sg)-ran, participle-run]).
ty_irregular_verb(english, say, say, regular, [past(sg)-said, participle-said]).
ty_irregular_verb(english, see, see, regular, [past(sg)-saw, participle-seen]).
ty_irregular_verb(english, seek, seek, regular, [past(sg)-sought, participle-sought]).
ty_irregular_verb(english, sell, sell, regular, [past(sg)-sold, participle-sold]).
ty_irregular_verb(english, send, send, regular, [past(sg)-sent, participle-sent]).
ty_irregular_verb(english, set, set, regular, [past(sg)-set, participle-set]).
ty_irregular_verb(english, sew, sew, regular, [past(sg)-sewed, participle-sewn]).
ty_irregular_verb(english, shake, shake, regular, [past(sg)-shook, participle-shaken]).
ty_irregular_verb(english, shear, shear, regular, [past(sg)-sheared, participle-shorn]).
ty_irregular_verb(english, shed, shed, regular, [past(sg)-shed, participle-shed]).
ty_irregular_verb(english, shine, shine, regular, [past(sg)-shone, participle-shone]).
ty_irregular_verb(english, shoe, shoe, regular, [past(sg)-shod, participle-shod]).
ty_irregular_verb(english, shoot, shoot, regular, [past(sg)-shot, participle-shot]).
ty_irregular_verb(english, show, show, regular, [past(sg)-showed, participle-shown]).
ty_irregular_verb(english, shrink, shrink, regular, [past(sg)-shrank, participle-shrunk]).
ty_irregular_verb(english, shut, shut, regular, [past(sg)-shut, participle-shut]).
ty_irregular_verb(english, sing, sing, regular, [past(sg)-sang, participle-sung]).
ty_irregular_verb(english, sink, sink, regular, [past(sg)-sank, participle-sunk]).
ty_irregular_verb(english, sit, sit, regular, [past(sg)-sat, participle-sat]).
ty_irregular_verb(english, slay, slay, regular, [past(sg)-slew, participle-slain]).
ty_irregular_verb(english, sleep, sleep, regular, [past(sg)-slept, participle-slept]).
ty_irregular_verb(english, slide, slide, regular, [past(sg)-slid, participle-slid]).
ty_irregular_verb(english, sling, sling, regular, [past(sg)-slung, participle-slung]).
ty_irregular_verb(english, slink, slink, regular, [past(sg)-slunk, participle-slunk]).
ty_irregular_verb(english, slit, slit, regular, [past(sg)-slit, participle-slit]).
ty_irregular_verb(english, smite, smite, regular, [past(sg)-smote, participle-smitten]).
ty_irregular_verb(english, sow, sow, regular, [past(sg)-sowed, participle-sown]).
ty_irregular_verb(english, speak, speak, regular, [past(sg)-spoke, participle-spoken]).
ty_irregular_verb(english, speed, speed, regular, [past(sg)-sped, participle-sped]).
ty_irregular_verb(english, spend, spend, regular, [past(sg)-spent, participle-spent]).
ty_irregular_verb(english, spin, spin, regular, [past(sg)-spun, participle-spun]).
ty_irregular_verb(english, spit, spit, regular, [past(sg)-spat, participle-spat]).
ty_irregular_verb(english, split, split, regular, [past(sg)-split, participle-split]).
ty_irregular_verb(english, spread, spread, regular, [past(sg)-spread, participle-spread]).
ty_irregular_verb(english, spring, spring, regular, [past(sg)-sprang, participle-sprung]).
ty_irregular_verb(english, stand, stand, regular, [past(sg)-stood, participle-stood]).
ty_irregular_verb(english, steal, steal, regular, [past(sg)-stole, participle-stolen]).
ty_irregular_verb(english, stick, stick, regular, [past(sg)-stuck, participle-stuck]).
ty_irregular_verb(english, sting, sting, regular, [past(sg)-stung, participle-stung]).
ty_irregular_verb(english, stink, stink, regular, [past(sg)-stank, participle-stunk]).
ty_irregular_verb(english, strew, strew, regular, [past(sg)-strewed, participle-strewn]).
ty_irregular_verb(english, stride, stride, regular, [past(sg)-strode, participle-stridden]).
ty_irregular_verb(english, strike, strike, regular, [past(sg)-struck, participle-struck]).
ty_irregular_verb(english, string, string, regular, [past(sg)-strung, participle-strung]).
ty_irregular_verb(english, strive, strive, regular, [past(sg)-strove, participle-striven]).
ty_irregular_verb(english, swear, swear, regular, [past(sg)-swore, participle-sworn]).
ty_irregular_verb(english, sweep, sweep, regular, [past(sg)-swept, participle-swept]).
ty_irregular_verb(english, swell, swell, regular, [past(sg)-swelled, participle-swollen]).
ty_irregular_verb(english, swim, swim, regular, [past(sg)-swam, participle-swum]).
ty_irregular_verb(english, swing, swing, regular, [past(sg)-swung, participle-swung]).
ty_irregular_verb(english, take, take, regular, [past(sg)-took, participle-taken]).
ty_irregular_verb(english, teach, teach, regular, [past(sg)-taught, participle-taught]).
ty_irregular_verb(english, tear, tear, regular, [past(sg)-tore, participle-torn]).
ty_irregular_verb(english, tell, tell, regular, [past(sg)-told, participle-told]).
ty_irregular_verb(english, think, think, regular, [past(sg)-thought, participle-thought]).
ty_irregular_verb(english, throw, throw, regular, [past(sg)-threw, participle-thrown]).
ty_irregular_verb(english, thrust, thrust, regular, [past(sg)-thrust, participle-thrust]).
ty_irregular_verb(english, tread, tread, regular, [past(sg)-trod, participle-trodden]).
ty_irregular_verb(english, undercut, undercut, regular, [past(sg)-undercut, participle-undercut]).
ty_irregular_verb(english, undergo, undergo, regular, [past(sg)-underwent, participle-undergone]).
ty_irregular_verb(english, underlie, underlie, regular, [past(sg)-underlay, participle-underlain]).
ty_irregular_verb(english, underpay, underpay, regular, [past(sg)-underpaid, participle-underpaid]).
ty_irregular_verb(english, understand, understand, regular, [past(sg)-understood, participle-understood]).
ty_irregular_verb(english, undertake, undertake, regular, [past(sg)-undertook, participle-undertaken]).
ty_irregular_verb(english, underwrite, underwrite, regular, [past(sg)-underwrote, participle-underwritten]).
ty_irregular_verb(english, undo, undo, regular, [past(sg)-undid, participle-undone]).
ty_irregular_verb(english, unwind, unwind, regular, [past(sg)-unwound, participle-unwound]).
ty_irregular_verb(english, uphold, uphold, regular, [past(sg)-upheld, participle-upheld]).
ty_irregular_verb(english, upset, upset, regular, [past(sg)-upset, participle-upset]).
ty_irregular_verb(english, wake, wake, regular, [past(sg)-woke, participle-woken]).
ty_irregular_verb(english, wear, wear, regular, [past(sg)-wore, participle-worn]).
ty_irregular_verb(english, weave, weave, regular, [past(sg)-wove, participle-woven]).
ty_irregular_verb(english, wed, wed, regular, [past(sg)-wed, participle-wed]).
ty_irregular_verb(english, weep, weep, regular, [past(sg)-wept, participle-wept]).
ty_irregular_verb(english, wet, wet, regular, [past(sg)-wet, participle-wet]).
ty_irregular_verb(english, win, win, regular, [past(sg)-won, participle-won]).
ty_irregular_verb(english, wind, wind, regular, [past(sg)-wound, participle-wound]).
ty_irregular_verb(english, withdraw, withdraw, regular, [past(sg)-withdrew, participle-withdrawn]).
ty_irregular_verb(english, withhold, withhold, regular, [past(sg)-withheld, participle-withheld]).
ty_irregular_verb(english, withstand, withstand, regular, [past(sg)-withstood, participle-withstood]).
ty_irregular_verb(english, wring, wring, regular, [past(sg)-wrung, participle-wrung]).
ty_irregular_verb(english, write, write, regular, [past(sg)-wrote, participle-written]).

%% The articles. A plural indefinite has none: `dogs'.
ty_article(english, def, any, any, the).
ty_article(english, indef, any, sg, a).
%% The article of a question (`Which dog does the boy see?').
ty_article(english, which, any, any, which).
%% `how many' and `how much' ask a number or an amount (since 1.218.0:
%% `How many dogs bark?', `How much water is there?').
ty_article(english, how_many, any, pl, 'how many').
ty_article(english, how_much, any, sg, 'how much').
%% THE DETERMINERS AND THE QUANTIFIERS (since 1.63.0): each a definiteness
%% of its own with its article's words, and the quantifier pronouns, a
%% quantifier and a kind (qp(Quantifier, Kind) in the IR), singular.
ty_article(english, every, any, sg, every).
ty_article(english, each, any, sg, each).
ty_article(english, all, any, pl, all).
%% `all' before a singular noun, a mass noun's (since 1.130.0: `All work is
%% good.', `the decline of all manhood').
ty_article(english, all, any, sg, all).
ty_article(english, some, any, any, some).
ty_article(english, no, any, any, no).
ty_article(english, any, any, any, any).
ty_article(english, this, any, sg, this).
ty_article(english, this, any, pl, these).
ty_article(english, that, any, sg, that).
ty_article(english, that, any, pl, those).
%% A number and a quantifier (since 1.107.0) are a noun phrase's
%% determiner as `some' is: `The board has seven members.' is
%% np(member, pl, seven, []), `Most people like eggs.' np(person, pl,
%% most, []), `one' of a singular, `much' of a mass noun.
ty_article(english, one, any, sg, one).
ty_article(english, two, any, pl, two).
ty_article(english, three, any, pl, three).
ty_article(english, four, any, pl, four).
ty_article(english, five, any, pl, five).
ty_article(english, six, any, pl, six).
ty_article(english, seven, any, pl, seven).
ty_article(english, eight, any, pl, eight).
ty_article(english, nine, any, pl, nine).
ty_article(english, ten, any, pl, ten).
ty_article(english, eleven, any, pl, eleven).
ty_article(english, twelve, any, pl, twelve).
ty_article(english, twenty, any, pl, twenty).
ty_article(english, thirty, any, pl, thirty).
ty_article(english, forty, any, pl, forty).
ty_article(english, fifty, any, pl, fifty).
ty_article(english, hundred, any, pl, hundred).
ty_article(english, thousand, any, pl, thousand).
%% `million' and `billion', and `a' before a hundred, a thousand or a
%% million, an article of two words (since 1.160.0: `He knows a million
%% gags.' np(gag, pl, a_million, [])).
ty_article(english, million, any, pl, million).
ty_article(english, billion, any, pl, billion).
ty_article(english, a_hundred, any, pl, 'a hundred').
ty_article(english, a_thousand, any, pl, 'a thousand').
ty_article(english, a_million, any, pl, 'a million').
%% since 1.167.0: `a billion' and `a zillion' (`A zillion people were
%% there.' np(person, pl, a_zillion, []))
ty_article(english, a_billion, any, pl, 'a billion').
ty_article(english, a_zillion, any, pl, 'a zillion').
%% A number of two words (since 1.161.0), two to twelve before hundred,
%% thousand, million or billion: `Eleven million Jews are spread throughout
%% Europe.' np(jew, pl, eleven_million, []), where `million' read as a noun
%% before the noun.
ty_article(english, two_hundred, any, pl, 'two hundred').
ty_article(english, two_thousand, any, pl, 'two thousand').
ty_article(english, two_million, any, pl, 'two million').
ty_article(english, two_billion, any, pl, 'two billion').
ty_article(english, three_hundred, any, pl, 'three hundred').
ty_article(english, three_thousand, any, pl, 'three thousand').
ty_article(english, three_million, any, pl, 'three million').
ty_article(english, three_billion, any, pl, 'three billion').
ty_article(english, four_hundred, any, pl, 'four hundred').
ty_article(english, four_thousand, any, pl, 'four thousand').
ty_article(english, four_million, any, pl, 'four million').
ty_article(english, four_billion, any, pl, 'four billion').
ty_article(english, five_hundred, any, pl, 'five hundred').
ty_article(english, five_thousand, any, pl, 'five thousand').
ty_article(english, five_million, any, pl, 'five million').
ty_article(english, five_billion, any, pl, 'five billion').
ty_article(english, six_hundred, any, pl, 'six hundred').
ty_article(english, six_thousand, any, pl, 'six thousand').
ty_article(english, six_million, any, pl, 'six million').
ty_article(english, six_billion, any, pl, 'six billion').
ty_article(english, seven_hundred, any, pl, 'seven hundred').
ty_article(english, seven_thousand, any, pl, 'seven thousand').
ty_article(english, seven_million, any, pl, 'seven million').
ty_article(english, seven_billion, any, pl, 'seven billion').
ty_article(english, eight_hundred, any, pl, 'eight hundred').
ty_article(english, eight_thousand, any, pl, 'eight thousand').
ty_article(english, eight_million, any, pl, 'eight million').
ty_article(english, eight_billion, any, pl, 'eight billion').
ty_article(english, nine_hundred, any, pl, 'nine hundred').
ty_article(english, nine_thousand, any, pl, 'nine thousand').
ty_article(english, nine_million, any, pl, 'nine million').
ty_article(english, nine_billion, any, pl, 'nine billion').
ty_article(english, ten_hundred, any, pl, 'ten hundred').
ty_article(english, ten_thousand, any, pl, 'ten thousand').
ty_article(english, ten_million, any, pl, 'ten million').
ty_article(english, ten_billion, any, pl, 'ten billion').
ty_article(english, eleven_hundred, any, pl, 'eleven hundred').
ty_article(english, eleven_thousand, any, pl, 'eleven thousand').
ty_article(english, eleven_million, any, pl, 'eleven million').
ty_article(english, eleven_billion, any, pl, 'eleven billion').
ty_article(english, twelve_hundred, any, pl, 'twelve hundred').
ty_article(english, twelve_thousand, any, pl, 'twelve thousand').
ty_article(english, twelve_million, any, pl, 'twelve million').
ty_article(english, twelve_billion, any, pl, 'twelve billion').
%% `one' before hundred, thousand, million or billion (since 1.193.0: `They
%% offer more than one hundred channels.' np(channel, pl, one_hundred, [])).
ty_article(english, one_hundred, any, pl, 'one hundred').
ty_article(english, one_thousand, any, pl, 'one thousand').
ty_article(english, one_million, any, pl, 'one million').
ty_article(english, one_billion, any, pl, 'one billion').
ty_article(english, many, any, pl, many).
ty_article(english, few, any, pl, few).
%% `a few' before a plural (since 1.146.0: `He made a few remarks.'
%% np(remark, pl, a_few, [])), an article of two words as French's `tous
%% les' is.
ty_article(english, a_few, any, pl, 'a few').
%% `one hell of a' before a singular (since 1.205.0: `He is one hell of a
%% jumper.' np(jumper, sg, one_hell_of_a, [])), a great one of its kind.
ty_article(english, one_hell_of_a, any, sg, 'one hell of a').
%% `another' before a singular (since 1.147.0: `A virus cannot spread to
%% another computer.' np(computer, sg, another, [])).
ty_article(english, another, any, sg, another).
%% `too many', `too much', `so many' and `so much' (since 1.146.0: `He
%% missed too many rehearsals.' np(rehearsal, pl, too_many, [])).
ty_article(english, too_many, any, pl, 'too many').
ty_article(english, too_much, any, sg, 'too much').
ty_article(english, so_many, any, pl, 'so many').
ty_article(english, so_much, any, sg, 'so much').
ty_article(english, most, any, pl, most).
%% `whatever' before a noun of any number (since 1.205.0: `Give me whatever
%% peaches you don't want.' rel(np(peach, pl, whatever, []), ...)).
ty_article(english, whatever, any, any, whatever).
%% `most' before a mass noun (since 1.205.0: `In Japan most fish is eaten
%% raw.' np(fish, sg, most, [])).
ty_article(english, most, any, sg, most).
ty_article(english, both, any, pl, both).
ty_article(english, much, any, sg, much).
%% `more' before a noun of any number, `less' before a singular and
%% `fewer' before a plural (since 1.148.0: `Let's Frenchify the restaurant
%% and charge more money.' np(money, sg, more, [])).
ty_article(english, more, any, any, more).
ty_article(english, less, any, sg, less).
ty_article(english, fewer, any, pl, fewer).
%% `fewer and fewer' before a plural, and `at least' before a number
%% (since 1.157.0: `Workers are finding fewer and fewer job
%% opportunities.' np(opportunity, pl, fewer_and_fewer, [n(job)]), `A
%% successful musical must have at least three good songs.' np(song, pl,
%% at_least_three, [good])), articles of several words as `a few' is.
ty_article(english, fewer_and_fewer, any, pl, 'fewer and fewer').
ty_article(english, at_least_one, any, sg, 'at least one').
ty_article(english, at_least_two, any, pl, 'at least two').
ty_article(english, at_least_three, any, pl, 'at least three').
ty_article(english, at_least_four, any, pl, 'at least four').
ty_article(english, at_least_five, any, pl, 'at least five').
ty_article(english, at_least_six, any, pl, 'at least six').
ty_article(english, at_least_seven, any, pl, 'at least seven').
ty_article(english, at_least_eight, any, pl, 'at least eight').
ty_article(english, at_least_nine, any, pl, 'at least nine').
ty_article(english, at_least_ten, any, pl, 'at least ten').
ty_article(english, at_least_eleven, any, pl, 'at least eleven').
ty_article(english, at_least_twelve, any, pl, 'at least twelve').
ty_article(english, at_least_twenty, any, pl, 'at least twenty').
ty_article(english, at_least_thirty, any, pl, 'at least thirty').
ty_article(english, at_least_forty, any, pl, 'at least forty').
ty_article(english, at_least_fifty, any, pl, 'at least fifty').
ty_article(english, at_least_hundred, any, pl, 'at least hundred').
ty_article(english, at_least_thousand, any, pl, 'at least thousand').
ty_quantifier_pronoun(english, some, thing, [something]).
ty_quantifier_pronoun(english, some, person, [someone]).
ty_quantifier_pronoun(english, some, person, [somebody]).
ty_quantifier_pronoun(english, every, thing, [everything]).
ty_quantifier_pronoun(english, every, person, [everyone]).
ty_quantifier_pronoun(english, every, person, [everybody]).
ty_quantifier_pronoun(english, no, thing, [nothing]).
ty_quantifier_pronoun(english, no, person, [nobody]).
ty_quantifier_pronoun(english, no, person, [no, one]).
ty_quantifier_pronoun(english, any, thing, [anything]).
ty_quantifier_pronoun(english, any, person, [anyone]).
ty_quantifier_pronoun(english, any, person, [anybody]).
ty_quantifier_pronoun(english, this, thing, [this]).
ty_quantifier_pronoun(english, that, thing, [that]).
%% `much' alone (since 1.160.0: `Much that was dark is now quite clear to
%% me.').
ty_quantifier_pronoun(english, much, thing, [much]).
%% `those' the people a relative clause describes (since 1.146.0: `He
%% forgave those who had harmed him.'), plural, and only as a relative
%% clause's head.
ty_quantifier_pronoun(english, those, person, [those]).
%% `these' and `those' alone, things and plural (since 1.179.0: `These are
%% real problems.', `Those were the days.').
ty_quantifier_pronoun(english, these, thing, [these]).
ty_quantifier_pronoun(english, those, thing, [those]).
%% `each' alone (since 1.206.0: `These terms were used with a vagueness
%% that suggested little or no thought about what each might convey.').
ty_quantifier_pronoun(english, each, thing, [each]).
%% `more' and `less' alone (since 1.211.0: `The architect has a theory that
%% more is less.').
ty_quantifier_pronoun(english, more, thing, [more]).
%% `whatever' alone, the head of a free relative clause (since 1.211.0:
%% `Whatever my fortune may be.').
ty_quantifier_pronoun(english, whatever, thing, [whatever]).
ty_quantifier_pronoun(english, less, thing, [less]).
%% SUBORDINATE CLAUSES (since 1.65.0): the words of each kind, and where
%% the clause may stand.
ty_subordinator(english, if, [if]).
ty_subordinator(english, when, [when]).
%% `whenever' reads as `when' (since 1.162.0: `Whenever he won we were
%% exposed to his gasconade.'), `when' written.
ty_subordinator(english, when, [whenever]).
ty_subordinator(english, because, [because]).
%% `as' before a clause (since 1.114.0: `She felt no discomfort as the
%% dentist drilled her deadened tooth.'); level 2 has no form of it yet.
ty_subordinator(english, as, [as]).
%% Since 1.137.0: `though' (`although' and `even though' read as it,
%% `though' written), `since', `until', `while', `unless', `before' and
%% `after' before a clause; before a noun phrase the last four are
%% adpositions.
ty_subordinator(english, though, [though]).
ty_subordinator(english, though, [although]).
ty_subordinator(english, though, [even, though]).
ty_subordinator(english, since, [since]).
ty_subordinator(english, until, [until]).
ty_subordinator(english, while, [while]).
ty_subordinator(english, unless, [unless]).
ty_subordinator(english, before, [before]).
ty_subordinator(english, after, [after]).
%% `till' and `where' before a clause (since 1.192.0: `Wait till I get my
%% hooks on him.', `Leave off where you started.', `Where there's a will
%% there's a way.'); before a noun phrase `till' is an adposition.
ty_subordinator(english, till, [till]).
%% `til' is its spelling too, `till' written (`Shop til you drop.').
ty_subordinator(english, till, [til]).
ty_subordinator(english, where, [where]).
%% `so' of a result and `so that' of a purpose (since 1.146.0): `She had a
%% little money left over so she went to a movie.', `Inspissate the tar so
%% that it becomes pitch.'.
ty_subordinator(english, so_that, [so, that]).
%% `as if' (`as though' read as it, `as if' written), `as soon as' and `as
%% long as' (since 1.153.0: `He felt as if his whole body were on fire.',
%% `The channel will be open to navigation as soon as the ice melts.').
ty_subordinator(english, as_if, [as, if]).
ty_subordinator(english, as_if, [as, though]).
ty_subordinator(english, as_soon_as, [as, soon, as]).
ty_subordinator(english, as_long_as, [as, long, as]).
ty_subordinator(english, so, [so]).
%% `now that' (since 1.161.0: `Now that my children are self-supporting.').
ty_subordinator(english, now_that, [now, that]).
%% `all' before a definite noun phrase (since 1.118.0: `all the wildlife',
%% `all his creditors'); before a bare noun it is the determiner (`All dogs
%% bark.').
ty_predeterminer(english, all, [all]).
%% `all' may stand after its subject or after the copula's words (since
%% 1.145.0: `The reviews were all positive.', `The various reports all
%% agreed.'), read as it is before the subject.
ty_floating(english, all).
%% A part of a definite noun phrase or a pronoun, before `of' (since
%% 1.145.0: `One of the excused jurors planned to write a book.', `Much of
%% the land is dry.', `Each of them had their own anticipations.').
ty_partitive(english, one, [one], sg).
ty_partitive(english, each, [each], sg).
ty_partitive(english, much, [much], sg).
ty_partitive(english, none, [none], any).
ty_partitive(english, some, [some], any).
ty_partitive(english, most, [most], any).
ty_partitive(english, all, [all], any).
ty_partitive(english, any, [any], any).
ty_partitive(english, many, [many], pl).
ty_partitive(english, several, [several], pl).
ty_partitive(english, few, [few], pl).
ty_partitive(english, both, [both], pl).
%% `such' before an indefinite noun phrase (since 1.125.0: `such a baby',
%% `such problems'); level 2 has no form of it yet.
ty_predeterminer(english, such, [such]).
%% `only' before any noun phrase (since 1.131.0): `He gave only a crumb.'
ty_predeterminer(english, only, [only]).
%% `just' and `merely' read as `only' there (since 1.178.0: `Just a
%% scratch.' only(np(scratch, sg, indef, []))), `only' written.
ty_predeterminer(english, only, [just]).
ty_predeterminer(english, only, [merely]).
%% `even' and `more than' before any noun phrase, as `only' is (since
%% 1.148.0: `Even atheists can be eschatologically minded.').
ty_predeterminer(english, even, [even]).
%% `half' before any noun phrase (since 1.179.0: `Half an hour.', `half the
%% class', `half my time'), half(NP).
ty_predeterminer(english, half, [half]).
ty_predeterminer(english, more_than, [more, than]).
%% `less than' before a noun phrase (since 1.193.0: `The course was less than
%% a mile.', `They had the big top up in less than an hour.').
ty_predeterminer(english, less_than, [less, than]).
%% `not' before a subject of `all' or `every' (since 1.173.0: `Not all
%% organisms are utilizers of oxygen.', `Not everyone agrees.').
ty_predeterminer(english, not, [not]).
%% An adjective after `the' alone (since 1.127.0), as a subject, is the
%% people or things it describes: `The poor knew themselves.'
ty_adjective_group(english, def).
ty_hyphen_word(english, last).
ty_subordinate_first(english).

%% The negative: `does not', `do not', `did not' before the base, which is
%% the present plural.
ty_negation(english, present, sg, [does, not], form(present, pl)).
ty_negation(english, present, pl, [do, not], form(present, pl)).
ty_negation(english, past, any, [did, not], form(present, pl)).
%% Their short forms (since 1.108.0), read and never written.
ty_negation(english, present, sg, ['doesn''t'], form(present, pl)).
ty_negation(english, present, pl, ['don''t'], form(present, pl)).
ty_negation(english, past, any, ['didn''t'], form(present, pl)).
%% A phrase alone denied (since 1.150.0): `Not a blessed dime.', `Not
%% quite finished.'
ty_phrase_negation(english, [not]).

%% The future and the perfect: words before another form, for every verb
%% (`will see', `will not see', `has seen', `have not seen'; `I have
%% seen' by the persons' rule below). The participle is a row, else the
%% past (`walked').
ty_tense_form(english, future, any, pos, [will, form(present, pl)]).
ty_tense_form(english, future, any, neg, [will, not, form(present, pl)]).
ty_tense_form(english, perfect, sg, pos, [has, participle]).
ty_tense_form(english, perfect, pl, pos, [have, participle]).
ty_tense_form(english, perfect, sg, neg, [has, not, participle]).
ty_tense_form(english, perfect, pl, neg, [have, not, participle]).
ty_participle_like(english, past, sg).

%% A command (since 1.82.0): the imperative is the present's plural form,
%% `do not' before it, with no subject (`Construct a proof.', `Do not
%% open the door.'). Of the plural, as the person rule gives `you': of any
%% number the row fits the second person's own key, and a present `you see'
%% inside a command was lost (ty_person_form/5 takes a key's own rows first).
ty_tense_form(english, imperative, pl, pos, [form(present, pl)]).
ty_tense_form(english, imperative, pl, neg, [do, not, form(present, pl)]).
%% `Don't' before a command (since 1.134.0), read and written `Do not'.
ty_tense_form(english, imperative, pl, neg, ['don''t', form(present, pl)]).
%% An infinitive (since 1.95.0) is `to' and the present's plural form, a
%% verb's object (`He tried to catch her eye.').
ty_tense_form(english, infinitive, any, pos, [to, form(present, pl)]).
%% A gerund (since 1.137.0) is the verb's form in -ing, read and written
%% only inside its own phrase (ty_gerund//4): `Grading papers is a
%% thankless task.', `Doing a brisk business.'.
ty_tense_form(english, gerund, any, pos, [ing]).
%% The passive (since 1.98.0): a form of `be' and the participle, its
%% subject the verb's patient (`The pass was fumbled.', `The house will be
%% built.', `It has not been paid.').
ty_tense_form(english, pass(present), sg, pos, [is, participle]).
ty_tense_form(english, pass(present), pl, pos, [are, participle]).
ty_tense_form(english, pass(present), sg(1), pos, [am, participle]).
ty_tense_form(english, pass(present), sg, neg, [is, not, participle]).
ty_tense_form(english, pass(present), pl, neg, [are, not, participle]).
ty_tense_form(english, pass(present), sg(1), neg, [am, not, participle]).
ty_tense_form(english, pass(past), sg, pos, [was, participle]).
ty_tense_form(english, pass(past), pl, pos, [were, participle]).
ty_tense_form(english, pass(past), sg(1), pos, [was, participle]).
ty_tense_form(english, pass(past), sg, neg, [was, not, participle]).
ty_tense_form(english, pass(past), pl, neg, [were, not, participle]).
ty_tense_form(english, pass(past), sg(1), neg, [was, not, participle]).
ty_tense_form(english, pass(future), any, pos, [will, be, participle]).
ty_tense_form(english, pass(future), any, neg, [will, not, be, participle]).
ty_tense_form(english, pass(perfect), sg, pos, [has, been, participle]).
ty_tense_form(english, pass(perfect), pl, pos, [have, been, participle]).
ty_tense_form(english, pass(perfect), sg, neg, [has, not, been, participle]).
ty_tense_form(english, pass(perfect), pl, neg, [have, not, been, participle]).
ty_tense_form(english, pass(pluperfect), any, pos, [had, been, participle]).
ty_tense_form(english, pass(pluperfect), any, neg, [had, not, been, participle]).
ty_tense_form(english, pass(conditional), any, pos, [would, be, participle]).
ty_tense_form(english, pass(conditional), any, neg, [would, not, be, participle]).
%% A passive infinitive (since 1.99.0): `The machine needs to be serviced.'
ty_tense_form(english, pass(infinitive), any, pos, [to, be, participle]).
%% A passive gerund (since 1.159.0): `Peeved about being left out.'
ty_tense_form(english, pass(gerund), any, pos, [being, participle]).
ty_tense_form(english, pass(gerund), any, neg, [not, being, participle]).
%% A progressive passive (since 1.103.0): `being' before the participle,
%% the tense pass(prog(T)) (`The house is being built.').
ty_tense_form(english, pass(prog(present)), sg, pos, [is, being, participle]).
ty_tense_form(english, pass(prog(present)), pl, pos, [are, being, participle]).
ty_tense_form(english, pass(prog(present)), sg(1), pos, [am, being, participle]).
ty_tense_form(english, pass(prog(present)), sg, neg, [is, not, being, participle]).
ty_tense_form(english, pass(prog(present)), pl, neg, [are, not, being, participle]).
ty_tense_form(english, pass(prog(present)), sg(1), neg, [am, not, being, participle]).
ty_tense_form(english, pass(prog(past)), sg, pos, [was, being, participle]).
ty_tense_form(english, pass(prog(past)), pl, pos, [were, being, participle]).
ty_tense_form(english, pass(prog(past)), sg(1), pos, [was, being, participle]).
ty_tense_form(english, pass(prog(past)), sg, neg, [was, not, being, participle]).
ty_tense_form(english, pass(prog(past)), pl, neg, [were, not, being, participle]).
ty_tense_form(english, pass(prog(past)), sg(1), neg, [was, not, being, participle]).
%% THE PROGRESSIVE (since 1.102.0): a form of be and the verb's form in
%% -ing (ing: `wallowing', `running', `dying'), read after every other
%% reading, as the passive is (ty_progressive//2).
ty_tense_form(english, prog(present), sg, pos, [is, ing]).
ty_tense_form(english, prog(present), pl, pos, [are, ing]).
ty_tense_form(english, prog(present), sg(1), pos, [am, ing]).
ty_tense_form(english, prog(present), sg, neg, [is, not, ing]).
ty_tense_form(english, prog(present), pl, neg, [are, not, ing]).
ty_tense_form(english, prog(present), sg(1), neg, [am, not, ing]).
ty_tense_form(english, prog(past), sg, pos, [was, ing]).
ty_tense_form(english, prog(past), pl, pos, [were, ing]).
ty_tense_form(english, prog(past), sg(1), pos, [was, ing]).
ty_tense_form(english, prog(past), sg, neg, [was, not, ing]).
ty_tense_form(english, prog(past), pl, neg, [were, not, ing]).
ty_tense_form(english, prog(past), sg(1), neg, [was, not, ing]).
ty_tense_form(english, prog(future), any, pos, [will, be, ing]).
ty_tense_form(english, prog(future), any, neg, [will, not, be, ing]).
ty_tense_form(english, prog(perfect), sg, pos, [has, been, ing]).
ty_tense_form(english, prog(perfect), pl, pos, [have, been, ing]).
ty_tense_form(english, prog(perfect), sg, neg, [has, not, been, ing]).
ty_tense_form(english, prog(perfect), pl, neg, [have, not, been, ing]).
ty_tense_form(english, prog(pluperfect), any, pos, [had, been, ing]).
ty_tense_form(english, prog(pluperfect), any, neg, [had, not, been, ing]).
%% An adverb may stand inside a verb's words, or before them (since 1.99.0:
%% `The area is well populated.'); the writer puts it after the verb.
ty_adverb_inside(english).

%% `a' is `an' before a vowel sound: spelled with a vowel, but not `uni',
%% `use', `eu', `one' (and since 1.241.0 `uk', `ute', `uti', `ura', `uri'
%% and `ewe': `A ukulele has four strings.', `a utensil', `a urine
%% specimen'); and before the silent h of `hour', `honest' and
%% (since 1.143.0) `honor' (`An honorable man.').
ty_letters(english, vowel, [a, e, i, o, u]).
ty_before(english, a, [[vowel]], an, space).
ty_before(english, a, [[u, n, i], [u, s, e], [u, s, u], [e, u], [o, n, e],
                       [u, k], [u, t, e], [u, t, i], [u, r, a], [u, r, i], [e, w, e]], a, space).
ty_before(english, a, [[h, o, u, r], [h, o, n, e, s, t], [h, o, n, o, u, r], [h, o, n, o, r], [h, e, i, r]], an, space).

%% The copula clause: subject, copula, predicate; the copula agrees with the
%% subject's number, for every kind of predicate.
ty_order(english, copula, [s, c, p]).
ty_copula(english, any, present, sg, pos, [is]).
ty_copula(english, any, present, pl, pos, [are]).
ty_copula(english, any, present, sg, neg, [is, not]).
ty_copula(english, any, present, pl, neg, [are, not]).
ty_copula(english, any, past, sg, pos, [was]).
ty_copula(english, any, past, pl, pos, [were]).
ty_copula(english, any, past, sg, neg, [was, not]).
ty_copula(english, any, past, pl, neg, [were, not]).
%% The copula's infinitive (since 1.137.0), read and written only inside
%% an infinitive (ty_infinitive//4): `likely to be poor'. Its every
%% number and polarity, as the template's check asks (the reader takes the
%% positive one alone).
ty_copula(english, any, infinitive, sg, pos, [to, be]).
ty_copula(english, any, infinitive, pl, pos, [to, be]).
ty_copula(english, any, infinitive, sg, neg, [not, to, be]).
ty_copula(english, any, infinitive, pl, neg, [not, to, be]).
%% The copula's gerund (since 1.158.0), read and written only inside a
%% gerund (ty_gerund//4): `without being rude', `denied being an egghead'.
ty_copula(english, any, gerund, sg, pos, [being]).
ty_copula(english, any, gerund, pl, pos, [being]).
ty_copula(english, any, gerund, sg, neg, [not, being]).
ty_copula(english, any, gerund, pl, neg, [not, being]).
%% The copula's command (since 1.189.0), read and written only as a
%% command's own clause (ty_sentence//2's command of the copula): `Be
%% quiet.', `Don't be late for church.'
ty_copula(english, any, imperative, sg, pos, [be]).
ty_copula(english, any, imperative, pl, pos, [be]).
ty_copula(english, any, imperative, sg, neg, [do, not, be]).
ty_copula(english, any, imperative, pl, neg, [do, not, be]).
ty_copula(english, any, imperative, sg, neg, ['don''t', be]).
ty_copula(english, any, imperative, pl, neg, ['don''t', be]).

%% Prepositions before their noun phrase; the adjuncts at the clause's end.
ty_order(english, pp, [p, x]).
ty_adjunct(english, end).
%% An adjunct before the subject (since 1.105.0): one adposition phrase or
%% adverb first, a comma after it or not, the order otherwise the
%% template's (`In England they call a fender a wing.', `Suddenly she felt
%% a sharp pain in her side.'); written at the clause's end.
ty_adjunct_front(english, first).
%% A noun phrase's adposition phrase stands after it (since 1.83.0).
ty_noun_adposition(english, after).
%% A noun before a noun (since 1.87.0): `black leather jackets'; none
%% after `to', which begins an infinitive (`to raise money').
ty_noun_modifier(english, before).
ty_infinitive_mark(english, [to]).
%% An adjective's adposition phrase stands after it (since 1.88.0): `The
%% movie is unsuitable for children.'
ty_adjective_complement(english, after).
%% An adverb that grades an adjective stands before it (since 1.90.0):
%% `A perfectly natural explanation.'; `very' is one.
ty_adjective_adverb(english, before).
%% A noun phrase's adjective with an adposition phrase stands after the
%% noun (since 1.91.0): `A calyx adnate to the ovary.'
ty_adjective_phrase_noun(english, after).
%% A clause may say no subject (since 1.86.0): `Took the joke well.'
ty_subject_unsaid(english, 3).
%% The verbs that may take no object: WordNet's, lexicon/vi.txt (since
%% 1.86.0), every one of them since 1.123.0 (lexicon/every_vi.txt).
ty_verb_list(english, no_object, every_vi).
%% The verbs whose object may be an infinitive (since 1.95.0): WordNet's,
%% lexicon/vinf.txt, and those its frames leave out (`He had to sell his
%% car.', `I hope to win.').
ty_verb_list(english, infinitive, vinf).
ty_verb_list(english, infinitive, [have, hope, need, prefer, decide, hate, remember, deserve]).
%% The verbs whose object may be followed by an infinitive whose subject it
%% is (since 1.96.0): WordNet's `Somebody ----s somebody to INFINITIVE',
%% lexicon/vtinf.txt (`Pressure causes plantar warts to develop a painful
%% callus.').
ty_verb_list(english, object_infinitive, vtinf).
%% A verb whose object's infinitive has no `to' (since 1.142.0: `Let them
%% match their best athletes.', `He helped her carry the box.'), and of
%% those the ones whose object is then a known one, a pronoun, a name or a
%% definite noun phrase (`Angular momentum makes the world go round.';
%% `The goalie made a brilliant save.' is no saving).
ty_verb_list(english, object_bare, [let, help, make]).
ty_verb_list(english, object_bare_known, [make]).
%% Of those, the ones whose object's infinitive is one of purpose, or the
%% object's own, more than one whose subject the object is (since 1.96.0:
%% `He used pressure to stop the bleeding.', `Make arrangements to
%% leave.'); WordNet's frame gives them for senses the corpus seldom says.
%% The verbs that take an adposition phrase of `of' with no object (since
%% 1.129.0: `consist of', `approve of', `speak well of'), and the ones that
%% take it after an object too (`remind me of', `accuse the paper of'); of
%% no other verb is `of' an adjunct.
ty_verb_list(english, of_adjunct, [approve, beware, boast, complain, consist, despair, die, disapprove, dispose, dream, hear, know, partake, reek, repent, smack, smell, speak, stink, talk, taste, think, tire, weary]).
ty_verb_list(english, of_object, [accuse, acquit, assure, convict, convince, cure, deprive, inform, remind, rid, rob, strip, suspect, warn]).
ty_verb_list(english, object_purpose, [apply, can, clear, commit, condemn, consecrate, dedicate, devote, displace, dismiss, employ, evaluate, fall, feel, find, fire, get, give, have, hold, involve, learn, light, make, need, pass, rededicate, reduce, sack, say, schedule, see, specify, squeeze, take, terminate, thrust, tip, turn, use, utilise, utilize, witness]).
%% The verbs whose `to' with a bare noun that is a verb too may be an
%% adposition phrase, though an infinitive may be their object (since
%% 1.96.0: `The ball came to rest.', `He got to work.').
ty_verb_list(english, to_noun, [come, get, run]).
%% The verbs a command may begin with though no row has them (since
%% 1.140.0): WordNet's, read in the reader's fifth chance alone, where
%% nothing else reads (`Tar the roads.', `Button the dress.'): the import
%% takes no rare verb sense of a known noun.
ty_verb_list(english, command, every_verb).
%% The verbs whose base is another verb's past, which no command reads
%% (since 1.179.0): `Found an answer straightaway.' is someone found
%% (find) an answer, `Bore the brunt of the attack.' someone bore (bear)
%% it. So no command of the verb is written either: it would not read
%% back.
ty_verb_list(english, past_first, [found, bore]).
%% The verbs a gerund may be the object of (since 1.138.0: `He hated
%% painting the ceiling.', `She could not forbear weeping.'); of another
%% verb a word in -ing after it is no gerund object (`Stone containing
%% many embedded fossils.', `He wrote a note expressing his regret.').
%% Verbs that take a time as their object (since reasoning 1.199.0): a
%% noun phrase of time with every, each or all after another verb is a time
%% (`She reads every day.'), after these an object (`He loves every day.',
%% `They spent every day in the garden.').
ty_verb_list(english, time_object, [celebrate, cherish, dread, enjoy, fill, hate, kill, like, love, mark, miss, pass, recall, regret, relish, remember, savor, spend, treasure, waste]).
ty_verb_list(english, gerund, [admit, advise, anticipate, appreciate, avoid, ban, begin, celebrate, consider, continue, delay, deny, detest, discuss, dislike, dread, endure, enjoy, escape, fancy, fear, finish, forbear, forget, hate, imagine, involve, justify, keep, learn, like, love, mention, mind, miss, need, postpone, practice, practise, prefer, prevent, prohibit, propose, quit, recall, recommend, regret, remember, require, resent, resist, risk, start, stop, suggest, teach, tolerate, try, give_up, put_off, carry_on, keep_on]).
%% The verbs whose object may be followed by a predicate said of it (since
%% 1.100.0: `They considered colonialism immoral.', `They call a fender a
%% wing.'): WordNet's `Something ----s something Adjective/Noun' less the
%% senses the corpus seldom says (do_by, fit, grow, handle, play, see),
%% and the verbs of naming and choosing it leaves out.
%% The verbs whose last consonant doubles before -ing though they have two
%% syllables (since 1.102.0: `beginning', `preferring').
ty_verb_list(english, ing_double, [abhor, acquit, admit, allot, begin, commit, compel, concur, confer, control, defer, deter, emit, equip, excel, expel, forget, incur, infer, occur, omit, outwit, patrol, permit, prefer, propel, rebel, recur, refer, regret, submit, transfer, transmit, upset]).
%% The verbs whose British past and -ing forms double the last l (since
%% 1.178.0: `travelled', `signalled'), read as the forms of one l.
ty_verb_list(english, double_l, [cancel, channel, counsel, devil, dial, duel, equal, fuel, funnel, gravel, grovel, jewel, kennel, label, level, libel, marshal, marvel, model, panel, pedal, pencil, quarrel, ravel, revel, rival, shovel, shrivel, signal, snorkel, spiral, stencil, swivel, total, towel, travel, tunnel, unravel, yodel]).
%% The verbs that may take two objects, the one a thing goes to and the
%% thing (since 1.117.0: `He gave the customer a demonstration.'): the
%% verbs of giving, sending and telling, none of the complement list's.
%% A linking verb (since 1.122.0): its complement is a copula's predicate
%% said of its subject (`The situation became ugly.', `He remained
%% faithful to his wife.').
%% Since 1.196.0 `act', `continue', `lie' and `sit' too (`He acted believably
%% sincere.', `The popularity of his books continued unabated.', `Lie
%% dormant.', `He sat upright.'), none of them of linking_adjective below.
ty_verb_list(english, linking, [act, appear, become, continue, feel, get, go, grow, lie, look, prove, remain, seem, sit, smell, sound, stay, taste, turn]).
%% Of those, the ones whose adjective's word after them that is an
%% adverb's too is the complement's (since 1.162.0: `The movie seemed
%% new.'), not `go', `get', `grow', `stay' or `turn' (`She went back.',
%% `She stayed longest.').
ty_verb_list(english, linking_adjective, [appear, become, feel, look, prove, remain, seem, smell, sound, taste]).
%% A clause as a verb's object (since 1.144.0), `that' before it, which
%% reading may find left out (`He claimed that the evidence was a plant.',
%% `He thinks she has a soul.'): the verbs of lexicon/vthat.txt, WordNet's
%% frame `Somebody ----s that CLAUSE', and two it leaves out.
ty_verb_list(english, clause, vthat).
ty_verb_list(english, clause, [insist, mean]).
ty_clause_mark(english, [that]).
%% A question as a verb's object (since 1.158.0): a question word its
%% clause's subject (`He wondered who had made the booking.'), or
%% `whether' before a yes or no question (`I wonder whether he
%% came.'), after a verb of this list; `say' since 1.205.0 (`Say what comes
%% uppermost.', `Say what you think.').
ty_verb_list(english, question, [argue, ask, check, consider, debate, decide, determine, discover, discuss, doubt, explain, forget, guess, investigate, know, learn, notice, remember, reveal, say, see, show, tell, understand, wonder]).
ty_question_clause_mark(english, [whether]).
ty_question_clause_mark(english, [if]).
ty_verb_list(english, question_only, [ask, check, doubt, see, wonder]).
%% The verbs whose objects may be a person and a clause of `that' or a
%% question (since 1.196.0: `He told me that she was here.', `Tell me what
%% is bothering you.', `He reminded Mao that the paper tiger had nuclear
%% teeth.').
ty_verb_list(english, person_clause, [assure, convince, inform, notify, persuade, promise, remind, show, teach, tell, warn]).
ty_verb_list(english, two_objects, [allow, ask, assign, award, bring, buy, cook, cost, deny, do, earn, envy, feed, fetch, forgive, get, give, grant, guarantee, hand, issue, lend, loan, mail, offer, owe, pass, pay, pour, promise, read, refuse, sell, send, serve, show, sing, spare, teach, tell, throw, toss, win, wish, write]).
%% Since reasoning 1.200.0 `drive' too (`His constant moralizing drove me mad.');
%% since 1.205.0 `eat', an adjective of the food alone (`In Japan most fish
%% is eaten raw.', the row of complement_adjective below).
ty_verb_list(english, complement, [adjudge, appoint, believe, brand, call, color, consider, crown, declare, deem, drive, dub, dye, eat, elect, feel, find, get, have, hold, judge, keep, label, leave, make, name, nominate, paint, proclaim, pronounce, prove, reckon, regard, render, rule, set, strike, term, think, turn]).
%% Of those, the ones whose complement is an adjective alone, none an
%% adverb's word too (since reasoning 1.200.0: `drove me mad', and `drive me
%% home' keeps `home' an adverb).
%% `get' and `strike' since 1.211.0 (`Get it done.', `Ever hoping to
%% strike it rich.').
ty_verb_list(english, complement_adjective, [drive, eat, get, have, strike]).
%% A verb and a particle that takes no object too (since reasoning 1.207.0:
%% WordNet's lock_up has an object; `He has to turn out the lights and lock
%% up.'), over the import's row of the word.
ty_phrasal(english, lock_up, lock, up, any).
ty_phrasal(english, firm_up, firm, up, any).
%% The adjectives an infinitive may follow, its subject the adjective's own
%% (since 1.96.0: `able to walk', `glad to help'); WordNet gives
%% adjectives no frames; `raring' since 1.196.0 (`Raring to go.'); `out' and
%% `tenacious' since 1.204.0 (`Out to win every event.', `tenacious to
%% hold it'); `gifted' since 1.205.0 (`not gifted to discover truth').
ty_adjective_list(english, infinitive, [indisposed, disinclined, loath, able, unable, glad, eager, willing, unwilling, ready, likely, unlikely, liable, welcome, quick, slow, happy, sorry, afraid, careful, free, sure, certain, apt, prone, keen, anxious, determined, prepared, reluctant, inclined, due, bound, content, proud, ashamed, fit, unfit, careless, raring, out, tenacious, gifted]).
%% The adjectives whose infinitive may have its object in the copula's
%% subject (since 1.195.0: `Problems are difficult to solve.' is `It is
%% difficult to solve problems.').
ty_adjective_list(english, tough, [easy, difficult, hard, impossible, tough, simple]).
%% WORDS OF GRAMMAR THAT ARE ADJECTIVES AFTER A DETERMINER (since 1.196.0):
%% `even', an adverb and a predeterminer of the closed words, is an
%% adjective between an article or a possessive and a noun's or an
%% adjective's word, in the participle adjective's chance (`An even
%% floor.', `An even application of varnish.', `Nothing disturbed her
%% ways' even tenor.'), and nowhere else: as a row it read `Even atheists
%% can be eschatologically minded.' with `even' an adjective.
ty_adjective_list(english, after_determiner, [even]).
%% The adverbs that grade an equative (since 1.197.0), before its first
%% `as': `He is every bit as mean as she is.' adj([ap(adv(every_bit,
%% adv(as, mean)), pp(as, ...))]), `twice as long as it is wide'.
ty_adjective_list(english, equative_grade, [about, almost, every_bit, exactly, fully, half, just, nearly, quite, twice]).
%% Adjectives that may stand between a definite article and its number
%% (since 1.198.0): `the last few days', `the first two chapters'.
ty_adjective_list(english, ordinal_count, [final, first, last, next, past]).
%% The adjectives a group's may be where an object or an adposition's noun
%% phrase stands, and though they are nouns' words too (since 1.129.0: `for
%% the poor', `The living knew themselves.').
ty_adjective_list(english, group, [poor, rich, living, dead, young, old, new, elderly, sick, wounded, injured, blind, deaf, disabled, unemployed, homeless, hungry, weak, strong, innocent, guilty, brave, accused, deceased, needy, wealthy, meek, faithful, righteous, wicked, unborn, privileged, underprivileged, mighty, lame, halt, maimed, damned, dying, unknown, supernatural, impossible]).
%% Adjectives' words that grade an adjective before it too, as an adverb
%% (since 1.131.0): `The building is still unfinished.', `Her beauty is
%% only skin-deep.'; and a verb's word that does (since 1.201.0: `He sat
%% bolt upright.').
ty_adjective_list(english, grading, [only, still, very, much, bolt]).
%% `not' before an adjective where the words read nothing else (since
%% 1.148.0: `The decree is nisi and not absolute.' adj([nisi, adv(not,
%% absolute)])): a grading word of no adverb's row, in the denial's chance.
ty_adjective_list(english, denial, [not]).
%% `no' before a comparative alone (since 1.169.0: `He was no heavier than
%% a child.' adj([ap(adv(no, adv(more, heavy)), pp(than, ...))]), `a no
%% less skillful composer'), a word of no adverb's row.
ty_adjective_list(english, comparative_denial, [no]).
%% `very' an adjective too (since 1.145.0: `She's the very image of her
%% mother.', `the very stuff of narrative'), a word of grammar the import
%% keeps out, and one that stands right before its noun alone (`a very
%% good man' is no man very and good).
ty_adjective(english, very, any, any, very).
ty_adjective_list(english, last, [very]).
%% An adjective's word that WordNet gives as an adverb too, an adverb last
%% where the words read nothing else (since 1.150.0: `He repeated her
%% remarks verbatim.', `They meet monthly.'): the import keeps no adverb
%% row of a word that is an adjective's (`small' is no adverb).
ty_adjective_list(english, adverb, every_adverb).
ty_adjective_list(english, phrase_adverb, phrase_adverb).
%% Phrase adverbs WordNet has none of (since 1.160.0: `He hardly ever goes
%% fishing.'), a list; since 1.163.0 `out there' and `over there' (`When
%% the tide came in I was a maroon out there.'); since 1.202.0 `straight
%% out' (`Told me straight out.') and `wrong side out' (`Socks worn wrong
%% side out.'); since 1.204.0 `cold turkey' (`He stopped cold turkey.');
%% since 1.205.0 `on her own' and its kin, WordNet's `on one's own' with
%% each possessive (`She'll do okay on her own.'); since 1.211.0 `any way
%% you can' and `anyway you can', by whatever means (`Get it done anyway
%% you can.').
ty_adjective_list(english, phrase_adverb, [hardly_ever, scarcely_ever, out_there, over_there, as_ever, straight_out, wrong_side_out, cold_turkey, on_my_own, on_your_own, on_his_own, on_her_own, on_its_own, on_our_own, on_their_own, face_down, before_then, any_way_you_can, anyway_you_can]).
ty_adjective_list(english, phrase_adjective, phrase_adjective).
%% Adverbs of two words that grade the adjective after them (since 1.202.0:
%% `It was more than dubitable.', `The room was far from clean.', `Hot
%% summer pavements are anything but kind to the feet.'; since 1.211.0
%% WordNet's `right smart', a comparative too: `The other side of the hill
%% is right smart steeper than the side we are on.'), a list.
ty_adjective_list(english, grade_adverb, [more_than, less_than, far_from, anything_but, right_smart]).
%% SemCor's adjectives and nouns in their rank order (since 1.202.0: a
%% grading run grades a word a noun's row has too where it ranks higher as
%% an adjective, `far from clean').
ty_adjective_list(english, rank, known_adj).
ty_noun_list(english, rank, known_noun).
%% `up', `past' and `round' adpositions only where the words read nothing
%% else (since 1.203.0: `The haul up the hill went very slowly.', `The shot
%% buzzed past his ear.', `She placed her arms round him.').
%% Since 1.226.0 `times' and `divided by' between two number's words
%% (`Two times three is six.', `Ten divided by two is five.').
ty_adjective_list(english, late_adposition, [up, past, round, times, divided_by]).
ty_adjective_list(english, number_adposition, [times, divided_by]).
%% The adverbs of a clause's end, an adposition's word too (since 1.211.0:
%% `With the cross of Jesus marching on before.').
ty_adjective_list(english, end_adverb, [before]).
%% WordNet's nouns of several words no reading of their words makes (since
%% 1.203.0: `It was hell on earth.', `His proposal was nothing but a house
%% of cards.').
ty_noun_list(english, phrase_noun, phrase_noun).
%% and two of no WordNet file (since 1.210.0: `Turn about is fair play.').
ty_noun_list(english, phrase_noun, [fair_play, turn_about]).
%% Since 1.163.0 `one and the same' (`The themes of his stories are one
%% and the same.').
ty_adjective_list(english, phrase_adjective, [one_and_the_same]).
%% The adjectives the definite article stands before as a copula's
%% predicate (since 1.163.0: `His attitude is the same.').
ty_adjective_list(english, definite, [same]).
%% An adverb that grades after its adjective (since 1.164.0: `The box is
%% small enough.', `small enough to carry'), and since 1.170.0 `though'
%% after a copula's adjective (`It might be unpleasant though.'
%% adj([adv(though, unpleasant)]), written after it), a comma before it
%% too.
ty_adjective_list(english, after_grade, [enough, though]).
%% The adpositions whose object may be a noun phrase and the infinitive
%% whose subject it is (since 1.170.0: `for an encyclical to be
%% infallible').
ty_adjective_list(english, infinitive_subject, [for]).
%% since 1.167.0: a time's adverb written after a word of the predicate
%% list it grades (`The stock market is down today.')
ty_adjective_list(english, after_place, [today, yesterday, tomorrow, tonight, now, again]).
%% somewhere to overseas since 1.178.0 (`She must be somewhere.').
ty_adjective_list(english, predicate, [here, there, out, up, down, in, on, off, over, through, abroad, ahead, behind, inside, outside, upstairs, downstairs, nearby, apart, aside, together, underway, aboard, ashore, around, about, overhead, afloat, astray, asleep, awake, alive, alone, somewhere, elsewhere, everywhere, nowhere, anywhere, away, back, home, indoors, outdoors, overseas]).
%% The adjectives a clause of `that' may follow (since 1.163.0: `Glad that
%% they succeeded.', `She was afraid that her bloomers might have been
%% showing.'); `doubtful' since 1.196.0 (`They were doubtful that the
%% cord would hold.').
%% The grades an adjective takes a clause of `that' after (since 1.163.0:
%% `So dirty that it smells.').
ty_adjective_list(english, result, [so]).
ty_adjective_list(english, clause, [afraid, aware, glad, sure, certain, sorry, happy, puzzled, surprised, convinced, confident, proud, pleased, sad, angry, worried, amazed, relieved, thankful, grateful, disappointed, hopeful, unaware, conscious, doubtful]).
%% The adverbs a copula of two words is written with between its words
%% (since 1.160.0: `She will never be late.', `He has always been a
%% friend.'); any adverb is read there. Since 1.166.0 a verb's too, as a
%% clause's first adjunct: before a verb of one word, after the first of
%% two (`He never refused a dare.', `They have never coexisted.', `You
%% will then be rich.').
ty_adjective_list(english, inside, [always, ever, never, often, seldom, rarely, sometimes, usually, generally, normally, still, already, also, just, probably, certainly, surely, really, hardly, scarcely, merely, simply, even, actually, definitely, then]).
%% The nouns an infinitive may follow, its subject the one the noun's act
%% is of (since 1.96.0: `a bid to gain attention', `the right to vote');
%% after them an infinitive is the noun's, never one of purpose. WordNet
%% gives nouns no frames. Since 1.179.0 the nouns of permission too
%% (`clearance to land', `leave to speak', `authorization to make arrests').
ty_noun_list(english, infinitive, [ability, appeal, arrangement, attempt, authority, authorization, bid, campaign, chance, clearance, compulsion, decision, demand, desire, determination, drive, eagerness, effort, failure, freedom, impulse, inability, incentive, intention, invitation, leave, license, mandate, motion, need, offer, opportunity, permission, plan, plot, power, promise, proposal, readiness, refusal, reluctance, right, struggle, temptation, tendency, time, urge, way, willingness, wish]).
%% A noun's own word that is another noun's plural is read as the plural
%% first (`All hands on deck.'), but these are read as their own noun
%% first: the words whose own noun lexicon/known_noun.txt (SemCor) ranks
%% above their stem, or whose stem it does not rank (since 1.130.0).
ty_noun_list(english, singular_first, [archives, biceps, bounds, brakes, breeches, buttocks, cosmetics, crossroads, foothills, frills, handcuffs, headwaters, knickknacks, laurels, loins, means, mechanics, mittens, moccasins, nostrils, outskirts, pajamas, parings, proceedings, reserves, stairs, takings, teens, troops, trousers, twenties, woods]).
%% The nouns of time a noun phrase of which is an adjunct (since 1.140.0:
%% `He painted all day.', `She topped her class every year.').
%% The nouns a clause of `that' may follow (since 1.163.0: `He has an idea
%% that we don't like him.', `the illusion that I am very wealthy').
ty_noun_list(english, clause, [argument, assumption, attitude, belief, certainty, chance, claim, conclusion, conviction, doubt, evidence, fact, fear, feeling, guarantee, hope, idea, illusion, impression, knowledge, news, notion, possibility, premise, principle, promise, proof, proposition, realization, report, rumor, rumour, sign, statement, suggestion, theory, thought, view, warning]).
ty_noun_list(english, time, [day, week, year, month, night, morning, evening, afternoon, hour, minute, weekend, summer, winter, spring, autumn, season, decade, century, time, moment, instant, fortnight, while, monday, tuesday, wednesday, thursday, friday, saturday, sunday]).
%% The nouns a read may take where it reads nothing else, a word no
%% noun's row has after an article (since 1.147.0: `A deep gash.'):
%% WordNet's every noun.
ty_noun_list(english, chance, every_noun).
%% and (since reasoning 1.207.0) WordNet nouns whose word is a verb's that
%% the list leaves out, read only where nothing else reads (`An
%% archiepiscopal see.').
ty_noun_list(english, chance, [see]).
%% The words before an infinitive of purpose (since 1.96.0: `in order to').
ty_purpose_mark(english, [in, order]).
%% and `so as to' (since 1.145.0: `Juggle an account so as to hide a
%% deficit.').
ty_purpose_mark(english, [so, as]).
%% An infinitive of purpose may stand with no words before it (since 1.97.0).
ty_purpose_bare(english).
ty_adposition(english, in, [in]).
ty_adposition(english, on, [on]).
ty_adposition(english, with, [with]).
ty_adposition(english, to, [to]).
ty_adposition(english, from, [from]).
%% The other prepositions (since 1.84.0): each its word, `towards' a second
%% word of `toward', two words for `out of' and `instead of'. No row for `up',
%% `down' and `off': in lexicon/prose.txt they are the particles of verbs
%% (`Fold up the newspaper.'), and as prepositions they made its object an
%% adjunct; nor for `past', the name of a tense in Cocolog.
ty_adposition(english, for, [for]).
ty_adposition(english, at, [at]).
ty_adposition(english, into, [into]).
ty_adposition(english, by, [by]).
ty_adposition(english, over, [over]).
ty_adposition(english, against, [against]).
ty_adposition(english, onto, [onto]).
ty_adposition(english, between, [between]).
ty_adposition(english, about, [about]).
ty_adposition(english, under, [under]).
ty_adposition(english, without, [without]).
ty_adposition(english, through, [through]).
ty_adposition(english, after, [after]).
ty_adposition(english, before, [before]).
ty_adposition(english, around, [around]).
ty_adposition(english, during, [during]).
ty_adposition(english, toward, [toward]).
ty_adposition(english, toward, [towards]).
ty_adposition(english, among, [among]).
ty_adposition(english, above, [above]).
ty_adposition(english, across, [across]).
ty_adposition(english, behind, [behind]).
ty_adposition(english, along, [along]).
ty_adposition(english, below, [below]).
ty_adposition(english, beneath, [beneath]).
ty_adposition(english, beside, [beside]).
ty_adposition(english, beyond, [beyond]).
ty_adposition(english, inside, [inside]).
ty_adposition(english, near, [near]).
ty_adposition(english, outside, [outside]).
ty_adposition(english, throughout, [throughout]).
ty_adposition(english, upon, [upon]).
ty_adposition(english, unto, [unto]).
ty_adposition(english, minus, [minus]).
ty_adposition(english, plus, [plus]).
ty_adposition(english, within, [within]).
%% `astride' (since 1.152.0): `Severe-looking policemen sat astride noble
%% horses.'; WordNet's adverb of it read `astride noble' as a grade.
ty_adposition(english, astride, [astride]).
%% `as' (since 1.114.0): a role a noun phrase is in (`They used umbrellas
%% as shades.', `Meek as a mouse.'); its Cocolog name is is_as, as/2 being
%% an operator's.
ty_adposition(english, as, [as]).
ty_adposition(english, until, [until]).
%% `since' and `ever since' before a noun phrase (since 1.160.0: `Women
%% have been blamed ever since the Fall.'); before a clause `since' is
%% the subordinator.
ty_adposition(english, since, [since]).
ty_adposition(english, ever_since, [ever, since]).
ty_adposition(english, despite, [despite]).
%% `via' and `per' (since 1.164.0: `They negotiated via a back channel.',
%% `Cost of lumber per running foot.').
ty_adposition(english, via, [via]).
ty_adposition(english, per, [per]).
%% `from under' (since 1.164.0: `The cat came out from under the bed.').
ty_adposition(english, from_under, [from, under]).
ty_adposition(english, down, [down]).
ty_adposition(english, off, [off]).
ty_adposition(english, except, [except]).
%% `except for' (since 1.158.0: `Cars identical except for their license
%% plates.').
ty_adposition(english, except_for, [except, for]).
%% `other than' (since 1.204.0: `There is no way out other than the fire
%% escape.').
ty_adposition(english, other_than, [other, than]).
ty_adposition(english, out_of, [out, of]).
ty_adposition(english, along_with, [along, with]).
ty_adposition(english, instead_of, [instead, of]).
%% Adpositions of several words (since 1.138.0): `He left because of the
%% rain.', `According to his own testimony he can't do it.', `in front of
%% television cameras'.
ty_adposition(english, because_of, [because, of]).
ty_adposition(english, according_to, [according, to]).
%% `all over' (since 1.144.0): `Spill the beans all over the table.'.
ty_adposition(english, all_over, [all, over]).
%% `as to' (since 1.145.0: `A lay opinion as to the cause of the
%% disease.').
ty_adposition(english, as_to, [as, to]).
ty_adposition(english, in_front_of, [in, front, of]).
%% `like' an adposition too (since 1.138.0: `He dropped the topic like a
%% hot potato.'), after the verb `like' is tried.
ty_adposition(english, like, [like]).
%% `such as' (since 1.125.0): an example of a noun phrase (`Perishable
%% foods such as butter and fruit.').
ty_adposition(english, such_as, [such, as]).
%% `of' is an adposition only in an adjective's phrase (since 1.88.0:
%% `proud of his son'); elsewhere it is the possessor's word.
ty_adposition(english, of, [of]).
%% `than' is the adposition of what a comparative compares (since 1.120.0:
%% `John is taller than Mary.' adj([ap(adv(more, tall), pp(than,
%% name('Mary')))])).
ty_adposition(english, than, [than]).
%% The comparative (since 1.120.0): an adjective of one syllable, or of two
%% that ends in y, le or ow, is one word, its last letters replaced by the
%% first of the endings that fits (happy happier, large larger, big
%% bigger, tall taller); any other takes `more' (`more approachable').
ty_comparative(english, more, [1-any, 2-[y, le, ow]], [y-ier, e-er, double-er, ''-er]).
%% The superlative (since 1.166.0), a second row: the same adjectives'
%% superlative is one word (happy happiest, large largest, big biggest,
%% deep deepest), any other takes `most' (`most approachable');
%% ty_irregular_comparative/3 is the first row's alone.
ty_comparative(english, most, [1-any, 2-[y, le, ow]], [y-iest, e-est, double-est, ''-est]).
%% `less' (since 1.168.0), a third row of no short adjective and no
%% ending: its comparative is never one word (`less important than his').
ty_comparative(english, less, [], []).
ty_irregular_comparative(english, good, better).
ty_irregular_comparative(english, bad, worse).
ty_irregular_comparative(english, far, farther).
ty_adverb_ending(english, [y-ily, ic-ically, le-ly, ''-ly]).
%% `as' before an adjective whose phrase of `as' says what it is equal to
%% (since 1.145.0: `Her face was as hard as stone.').
ty_equative(english, [as], as).
%% The reciprocal pronouns (since 1.147.0), read where an object stands
%% since 1.158.0 (`The tribesmen fought each other.'); a text that holds
%% one is read only as one, where `each other' would read as a noun phrase
%% of `each' and the noun `other' too.
ty_reciprocal(english, [each, other]).
ty_reciprocal(english, [one, another]).
%% The adverbs a noun phrase of measure stands before (since 1.159.0): `a
%% mile away', `three nights later', `eons ago'.
ty_measure_adverb(english, [ago, ahead, apart, away, earlier, later]).
%% The adjectives a noun phrase of measure stands before, read and written
%% as such an adverb (since 1.197.0): `He is six feet tall.', `five years
%% old'.
ty_adjective_list(english, measure, [broad, deep, high, long, old, tall, thick, wide]).
%% Interjections (since 1.160.0), first in a text and a comma after them.
ty_interjection(english, oh, oh).
ty_interjection(english, ah, ah).
ty_interjection(english, alas, alas).
%% `what the devil' (since 1.210.0), first or alone (`What the devil.').
ty_interjection(english, what_the_devil, 'what the devil').
%% A greeting and a thanks of several words (since 1.218.0), first or alone:
%% `Hi.', `Hey, the dog barks.', `Many thanks.', `Thank you so much.'.
%% `Thank you very much.' is a clause of thank since 1.220.0 (its row went:
%% the phrase word's chance read it once its noun thank_you was not
%% joined).
ty_interjection(english, hi, hi).
ty_interjection(english, hey, hey).
ty_interjection(english, many_thanks, 'many thanks').
ty_interjection(english, thank_you_so_much, 'thank you so much').
%% `no' with a comma after it (since 1.175.0: `No, you are wrong.'); `No
%% dog barks.' has no comma. `yes' is no row: `Yes,' before a positive
%% clause is an answer already, and a row would read it before a negative
%% one, which the answers refuse.
ty_interjection(english, no, no).
%% The nouns of distance and of time, beside the time list, a noun phrase of
%% which may stand before one (since 1.159.0), and `door' (since 1.201.0:
%% `They live two doors up the street from us.').
ty_noun_list(english, measure, [age, block, door, eon, foot, inch, kilometer, kilometre, length, meter, metre, mile, pace, step, while, yard]).
%% A noun read with a determiner alone, its word an adverb's too (since
%% 1.160.0: `Things are right now.' is no noun phrase `right now').
ty_noun_list(english, not_bare, [now, mine]).
%% A noun of a quantity (since 1.168.0): of an indefinite one with a plural
%% possessor the subject is plural as well as singular (`Only a handful of
%% responses were received.').
ty_noun_list(english, quantity, [handful, number, lot, couple, majority, minority, host, multitude, bunch, dozen, variety]).
%% A word that stands for a noun said before it, an article's word too
%% (since 1.172.0: `Trade in an old car for a new one.'): the WordNet
%% noun's chance reads it as a noun of its own word.
ty_noun_list(english, pro_form, [one]).
%% A second plural of a noun, read alone (since 1.175.0): `Stateless
%% persons.' is person's plural, written `people'.
ty_noun_list(english, second_plural, [person-persons]).
ty_adverb(english, quickly, quickly).
ty_adverb(english, slowly, slowly).
ty_adverb(english, today, today).
ty_adverb(english, here, here).
%% `there' an adverb of place (since 1.137.0: `He went there.'); `There
%% is' stays the existential, read first.
ty_adverb(english, there, there).
%% `though' an adverb too (since 1.169.0: `It might be unpleasant,
%% though.' [adv(though)]); before a clause it stays the subordinator,
%% read first.
ty_adverb(english, though, though).
%% `okay' an adverb (since 1.198.0, WordNet's: `She did okay.').
ty_adverb(english, okay, okay).
%% The adverbs of manner a verb that always takes an object takes in its
%% object's place (since 1.198.0, ty_roles_ok/2): `She does well.',
%% `She'll do okay on her own.' clause(do, future, pos, ..., none,
%% [adv(okay), ...]); `He does.' stays none.
ty_adjective_list(english, do_manner, [badly, fine, okay, poorly, well]).
ty_adverb(english, very, very).
ty_adverb(english, bloody, bloody).
%% `more' grades an adjective as its comparative (since 1.120.0); a short
%% adjective's comparative is one word (ty_comparative/4: `taller',
%% `happier', `bigger', `larger'), a few of their own (`better').
ty_adverb(english, more, more).
ty_adverb(english, most, most).
%% `less' before an adjective or an adverb (since 1.137.0: `less
%% important', `less quickly').
ty_adverb(english, less, less).
%% `much' before an adjective, an adverb that grades one or a copula's
%% adposition phrase (since 1.151.0: `The volcano is very much alive.',
%% `Much too dear for my pocketbook.', `They were much in evidence.');
%% before a noun it stays the article (`much ornamental ironwork').
ty_adverb(english, much, much).
%% The adverbs of grammar (since 1.107.0): words ty_closed/2 keeps from the
%% import, read where an adverb stands, inside or before the verb's words
%% (`They always raise the audio for commercials.'), before an adjective
%% (`It was rather cold.') or first (`Then he left.').
ty_adverb(english, never, never).
ty_adverb(english, up, up).
ty_adverb(english, down, down).
ty_adverb(english, out, out).
ty_adverb(english, off, off).
%% `near' as an adverb (since 1.194.0: `The wedding day drew near.', `Don't
%% shoot until they come near.'), as `up' is: before a noun phrase it stays
%% the adposition. A table has `near' now, so the verb, which the WordNet
%% chance read, is a row too (`As the jumper neared the ground he lost
%% control.').
ty_adverb(english, near, near).
ty_verb_in(english, near, near, regular).
ty_adverb(english, always, always).
ty_adverb(english, often, often).
ty_adverb(english, ever, ever).
ty_adverb(english, again, again).
ty_adverb(english, already, already).
ty_adverb(english, almost, almost).
ty_adverb(english, quite, quite).
ty_adverb(english, rather, rather).
ty_adverb(english, even, even).
ty_adverb(english, still, still).
ty_adverb(english, just, just).
ty_adverb(english, also, also).
ty_adverb(english, perhaps, perhaps).
ty_adverb(english, too, too).
ty_adverb(english, so, so).
ty_adverb(english, then, then).
%% An adverb of two words (since 1.146.0), one token where its words stand
%% together: `He could no longer contain his hostility.'
ty_adverb(english, no_longer, 'no longer').
%% `please' before a command or after it and a comma (since 1.146.0:
%% `Refill my glass, please.').
ty_adverb(english, please, please).
ty_adverb(english, only, only).
ty_adverb(english, yet, yet).

%% Questions: the verb's first word before the subject, a positive verb in
%% its question form (`does' before the base: `Does the boy see the dog?',
%% `Is the dog not big?'); a question word at the front, the subject's
%% with no change (`Who sees the dog?').
ty_question(english, yes_no, clause, front(first)).
ty_question(english, yes_no, copula, front(first)).
ty_question(english, wh, clause, front(first)).
ty_question(english, wh, copula, front(first)).
ty_question_form(english, present, sg, [does], form(present, pl)).
ty_question_form(english, present, pl, [do], form(present, pl)).
ty_question_form(english, past, any, [did], form(present, pl)).
ty_wh(english, front).
ty_wh_word(english, who, [who]).
ty_wh_word(english, what, [what]).
ty_wh_word(english, where, [where]).
ty_wh_word(english, when, [when]).
%% `why' and `how' as an adjunct's question word (since 1.164.0: `He
%% wondered why it happened.').
ty_wh_word(english, why, [why]).
ty_wh_word(english, how, [how]).

%% Relative clauses: the head, the marker, the clause (`the dog that the
%% boy sees'). The first marker that fits is written; `who' (a person or
%% an animal) and `which' are read too, and no marker where the gap is the
%% object (`the dog the boy sees').
ty_order(english, rel, [h, m, c]).
ty_relative(english, any, [that], [[]]).
ty_relative(english, any, [who], [[animate]]).
ty_relative(english, any, [which], [[]]).
ty_relative(english, o, [], [[]]).

%% A verb's complement: its object is an adposition phrase (`The boy
%% thinks about the girl.'), and the adposition stays where its question
%% word or a relative clause's gap moves (`What does the boy think
%% about?', `the girl that the boy thinks about').
ty_complement(english, think, [about]).
ty_complement(english, look, [at]).
ty_complement(english, wait, [for]).
ty_complement(english, listen, [to]).
ty_complement(english, depend, [on]).
ty_complement(english, dream, [of]).
ty_complement_wh(english, stays).

%% A relative clause's gap in an adposition phrase: the adposition stays
%% (`the house that the dog sleeps in', `the girl that the boy thinks
%% about'), written; or it moves into the marker with `whom' or `which'
%% (`the house in which the dog sleeps'), read.
ty_gap(english, pp, stays).
ty_gap(english, pp, moves).
ty_relative_pronoun(english, [whom], [[animate]]).
ty_relative_pronoun(english, [which], [[]]).

%% The answer to a yes or no question (`Yes.', `No, the boy does not see
%% the dog.'): `yes' for a positive answer, after a negative question too.
ty_answer(english, yes, [yes]).
ty_answer(english, no, [no]).

%% A possessor (`the boy's dog'): the possessor, then the possessed with no
%% article; the possessor's last word takes `'s', or `'' after s (`the
%% boys' dog'). `whose' moves with the possessed into the marker (`the boy
%% whose dog sleeps').
ty_possessive(english, [g, p, h], [], drop).
%% `of' where the 's cannot stand: a possessor with a relative clause (`the
%% dog of the boy that sleeps').
ty_possessive(english, [h, p, g], [of], keep).
ty_linked(english, n, h, '', '\'s').
ty_linked(english, n, h, 's', 's\'').
ty_gap(english, poss, moves).
ty_relative_possessive(english, [whose], [[]]).

%% A possessive pronoun (`his dog'), by the possessor's person, number and
%% kind: `my', `your' (one or several), `his' a man's, `her' a woman's,
%% `its' a thing's, `our', `their'.
ty_possessive_pronoun(english, [my], [[1, sg]], [[]]).
ty_possessive_pronoun(english, [your], [[2], [polite]], [[]]).
ty_possessive_pronoun(english, [his], [[3, sg, m]], [[]]).
ty_possessive_pronoun(english, [her], [[3, sg, f]], [[]]).
ty_possessive_pronoun(english, [its], [[3, sg, n]], [[]]).
ty_possessive_pronoun(english, [our], [[1, pl]], [[]]).
ty_possessive_pronoun(english, [their], [[3, pl]], [[]]).
%% `one's' (since 1.115.0) is the possessive of the person no words name,
%% pron(3, sg, zero), as a clause's with no subject: `Catch one's breath.'
ty_possessive_pronoun(english, ['one\'s'], [[3, sg, zero]], [[]]).
%% A possessive pronoun alone (since 1.179.0: `The book is mine.', `My
%% opinion differs from yours.'), for a possessed noun phrase whose noun
%% is unsaid: of(pron, np(one, N, def, [])). The import takes no adjective
%% of these words (the vocabularies' `mio' means `mine').
ty_possessive_alone(english, [mine], [[1, sg]]).
ty_possessive_alone(english, [yours], [[2], [polite]]).
ty_possessive_alone(english, [his], [[3, sg, m]]).
ty_possessive_alone(english, [hers], [[3, sg, f]]).
ty_possessive_alone(english, [ours], [[1, pl]]).
ty_possessive_alone(english, [theirs], [[3, pl]]).

%% Personal pronouns (`he sees her'): a subject's, and an object's, which an
%% adposition takes too (`with him'); `I' is written with its capital. The
%% verb of every person but the third singular is the plural's (`I see',
%% `you do not see', `do we see'); the copula of `I' is `am' and `was'.
ty_pronoun(english, s, [i], [[1, sg]]).
ty_pronoun(english, s, [you], [[2], [polite]]).
ty_pronoun(english, s, [he], [[3, sg, m]]).
ty_pronoun(english, s, [she], [[3, sg, f]]).
ty_pronoun(english, s, [it], [[3, sg, n]]).
ty_pronoun(english, s, [we], [[1, pl]]).
ty_pronoun(english, s, [they], [[3, pl]]).
ty_pronoun(english, o, [me], [[1, sg]]).
ty_pronoun(english, o, [you], [[2], [polite]]).
ty_pronoun(english, o, [him], [[3, sg, m]]).
ty_pronoun(english, o, [her], [[3, sg, f]]).
ty_pronoun(english, o, [it], [[3, sg, n]]).
ty_pronoun(english, o, [us], [[1, pl]]).
ty_pronoun(english, o, [them], [[3, pl]]).
%% The reflexive pronouns (since 1.126.0), where an object or an
%% adposition's object stands.
ty_pronoun(english, r, [myself], [[1, sg]]).
ty_pronoun(english, r, [yourself], [[2, sg]]).
ty_pronoun(english, r, [yourselves], [[2, pl]]).
ty_pronoun(english, r, [himself], [[3, sg, m]]).
ty_pronoun(english, r, [herself], [[3, sg, f]]).
ty_pronoun(english, r, [itself], [[3, sg, n]]).
ty_pronoun(english, r, [ourselves], [[1, pl]]).
ty_pronoun(english, r, [themselves], [[3, pl]]).
ty_pronoun(english, r, [oneself], [[3, sg, one]]).
ty_capital(english, i, 'I').
ty_verb_person(english, any, sg(1), pl, '', '').
ty_verb_person(english, any, sg(2), pl, '', '').
ty_verb_person(english, any, pl(1), pl, '', '').
ty_verb_person(english, any, pl(2), pl, '', '').
%% The polite `you' is `you', its verb the plural's (`you see').
ty_polite(english, sg, pl).
ty_polite(english, pl, pl).
ty_copula(english, any, present, sg(1), pos, [am]).
ty_copula(english, any, present, sg(1), neg, [am, not]).
ty_copula(english, any, past, sg(1), pos, [was]).
ty_copula(english, any, past, sg(1), neg, [was, not]).

%% The short answer that repeats the clause (`Yes, he does.', `No, I am
%% not.'): the yes or no word, the subject and the auxiliary of its tense
%% and person, or the copula.
ty_answer_echo(english, aux, keep).

%% The copula's future and perfect (`will be', `has been'); the first and
%% second persons take the plural's.
ty_copula(english, any, future, sg, pos, [will, be]).
ty_copula(english, any, future, sg, neg, [will, not, be]).
ty_copula(english, any, future, pl, pos, [will, be]).
ty_copula(english, any, future, pl, neg, [will, not, be]).
ty_copula(english, any, perfect, sg, pos, [has, been]).
ty_copula(english, any, perfect, pl, pos, [have, been]).
ty_copula(english, any, perfect, sg, neg, [has, not, been]).
ty_copula(english, any, perfect, pl, neg, [have, not, been]).

%% The imperfect has no form of its own: it is written as the past
%% (ty_tense_like/4: Spanish `veía' is `saw', `era' `was'). The
%% conditional and the pluperfect are words before another form, for
%% every verb and person (`would see', `had seen'), and the copula's
%% (`would be', `had been').
ty_tense_like(english, any, imperfect, past).
ty_tense_form(english, conditional, any, pos, [would, form(present, pl)]).
ty_tense_form(english, conditional, any, neg, [would, not, form(present, pl)]).
ty_tense_form(english, pluperfect, any, pos, [had, participle]).
ty_tense_form(english, pluperfect, any, neg, [had, not, participle]).
ty_copula(english, any, conditional, sg, pos, [would, be]).
ty_copula(english, any, conditional, sg, neg, [would, not, be]).
ty_copula(english, any, conditional, pl, pos, [would, be]).
ty_copula(english, any, conditional, pl, neg, [would, not, be]).
ty_copula(english, any, pluperfect, sg, pos, [had, been]).
ty_copula(english, any, pluperfect, sg, neg, [had, not, been]).
ty_copula(english, any, pluperfect, pl, pos, [had, been]).
ty_copula(english, any, pluperfect, pl, neg, [had, not, been]).
%% THE MODALS (since 1.108.0): a modal before the base, the tense modal(M)
%% of each (`can see', `cannot see', `could not see'); the copula's (`can
%% be') and the passive's (`can be seen').
ty_tense_form(english, modal(can), any, pos, [can, form(present, pl)]).
ty_tense_form(english, modal(can), any, neg, [cannot, form(present, pl)]).
ty_tense_form(english, modal(can), any, neg, [can, not, form(present, pl)]).
ty_tense_form(english, modal(could), any, pos, [could, form(present, pl)]).
ty_tense_form(english, modal(could), any, neg, [could, not, form(present, pl)]).
ty_tense_form(english, modal(may), any, pos, [may, form(present, pl)]).
ty_tense_form(english, modal(may), any, neg, [may, not, form(present, pl)]).
ty_tense_form(english, modal(might), any, pos, [might, form(present, pl)]).
ty_tense_form(english, modal(might), any, neg, [might, not, form(present, pl)]).
ty_tense_form(english, modal(must), any, pos, [must, form(present, pl)]).
ty_tense_form(english, modal(must), any, neg, [must, not, form(present, pl)]).
ty_tense_form(english, modal(shall), any, pos, [shall, form(present, pl)]).
ty_tense_form(english, modal(shall), any, neg, [shall, not, form(present, pl)]).
ty_tense_form(english, modal(should), any, pos, [should, form(present, pl)]).
ty_tense_form(english, modal(should), any, neg, [should, not, form(present, pl)]).
ty_copula(english, any, modal(can), sg, pos, [can, be]).
ty_copula(english, any, modal(can), sg, neg, [cannot, be]).
ty_copula(english, any, modal(can), sg, neg, [can, not, be]).
ty_copula(english, any, modal(can), pl, pos, [can, be]).
ty_copula(english, any, modal(can), pl, neg, [cannot, be]).
ty_copula(english, any, modal(can), pl, neg, [can, not, be]).
ty_copula(english, any, modal(could), sg, pos, [could, be]).
ty_copula(english, any, modal(could), sg, neg, [could, not, be]).
ty_copula(english, any, modal(could), pl, pos, [could, be]).
ty_copula(english, any, modal(could), pl, neg, [could, not, be]).
ty_copula(english, any, modal(may), sg, pos, [may, be]).
ty_copula(english, any, modal(may), sg, neg, [may, not, be]).
ty_copula(english, any, modal(may), pl, pos, [may, be]).
ty_copula(english, any, modal(may), pl, neg, [may, not, be]).
ty_copula(english, any, modal(might), sg, pos, [might, be]).
ty_copula(english, any, modal(might), sg, neg, [might, not, be]).
ty_copula(english, any, modal(might), pl, pos, [might, be]).
ty_copula(english, any, modal(might), pl, neg, [might, not, be]).
ty_copula(english, any, modal(must), sg, pos, [must, be]).
ty_copula(english, any, modal(must), sg, neg, [must, not, be]).
ty_copula(english, any, modal(must), pl, pos, [must, be]).
ty_copula(english, any, modal(must), pl, neg, [must, not, be]).
ty_copula(english, any, modal(shall), sg, pos, [shall, be]).
ty_copula(english, any, modal(shall), sg, neg, [shall, not, be]).
ty_copula(english, any, modal(shall), pl, pos, [shall, be]).
ty_copula(english, any, modal(shall), pl, neg, [shall, not, be]).
ty_copula(english, any, modal(should), sg, pos, [should, be]).
ty_copula(english, any, modal(should), sg, neg, [should, not, be]).
ty_copula(english, any, modal(should), pl, pos, [should, be]).
ty_copula(english, any, modal(should), pl, neg, [should, not, be]).
ty_tense_form(english, pass(modal(can)), any, pos, [can, be, participle]).
ty_tense_form(english, pass(modal(can)), any, neg, [cannot, be, participle]).
ty_tense_form(english, pass(modal(can)), any, neg, [can, not, be, participle]).
ty_tense_form(english, pass(modal(could)), any, pos, [could, be, participle]).
ty_tense_form(english, pass(modal(could)), any, neg, [could, not, be, participle]).
ty_tense_form(english, pass(modal(may)), any, pos, [may, be, participle]).
ty_tense_form(english, pass(modal(may)), any, neg, [may, not, be, participle]).
ty_tense_form(english, pass(modal(might)), any, pos, [might, be, participle]).
ty_tense_form(english, pass(modal(might)), any, neg, [might, not, be, participle]).
ty_tense_form(english, pass(modal(must)), any, pos, [must, be, participle]).
ty_tense_form(english, pass(modal(must)), any, neg, [must, not, be, participle]).
ty_tense_form(english, pass(modal(shall)), any, pos, [shall, be, participle]).
ty_tense_form(english, pass(modal(shall)), any, neg, [shall, not, be, participle]).
ty_tense_form(english, pass(modal(should)), any, pos, [should, be, participle]).
ty_tense_form(english, pass(modal(should)), any, neg, [should, not, be, participle]).
%% A MODAL BEFORE THE PERFECT (since 1.162.0): the tense modal_perfect(M)
%% of could, may, might, must and should (`The carpenter should have used
%% his tape measure.', `She must have seen him.'), and the conditional's,
%% conditional_perfect (`She would have found some excuse.'); the
%% copula's (`must have been') and the passive's (`may have been turned').
ty_tense_form(english, modal_perfect(could), any, pos, [could, have, participle]).
ty_tense_form(english, modal_perfect(could), any, neg, [could, not, have, participle]).
ty_tense_form(english, modal_perfect(may), any, pos, [may, have, participle]).
ty_tense_form(english, modal_perfect(may), any, neg, [may, not, have, participle]).
ty_tense_form(english, modal_perfect(might), any, pos, [might, have, participle]).
ty_tense_form(english, modal_perfect(might), any, neg, [might, not, have, participle]).
ty_tense_form(english, modal_perfect(must), any, pos, [must, have, participle]).
ty_tense_form(english, modal_perfect(must), any, neg, [must, not, have, participle]).
ty_tense_form(english, modal_perfect(should), any, pos, [should, have, participle]).
ty_tense_form(english, modal_perfect(should), any, neg, [should, not, have, participle]).
ty_tense_form(english, conditional_perfect, any, pos, [would, have, participle]).
ty_tense_form(english, conditional_perfect, any, neg, [would, not, have, participle]).
ty_copula(english, any, modal_perfect(could), sg, pos, [could, have, been]).
ty_copula(english, any, modal_perfect(could), sg, neg, [could, not, have, been]).
ty_copula(english, any, modal_perfect(could), pl, pos, [could, have, been]).
ty_copula(english, any, modal_perfect(could), pl, neg, [could, not, have, been]).
ty_copula(english, any, modal_perfect(may), sg, pos, [may, have, been]).
ty_copula(english, any, modal_perfect(may), sg, neg, [may, not, have, been]).
ty_copula(english, any, modal_perfect(may), pl, pos, [may, have, been]).
ty_copula(english, any, modal_perfect(may), pl, neg, [may, not, have, been]).
ty_copula(english, any, modal_perfect(might), sg, pos, [might, have, been]).
ty_copula(english, any, modal_perfect(might), sg, neg, [might, not, have, been]).
ty_copula(english, any, modal_perfect(might), pl, pos, [might, have, been]).
ty_copula(english, any, modal_perfect(might), pl, neg, [might, not, have, been]).
ty_copula(english, any, modal_perfect(must), sg, pos, [must, have, been]).
ty_copula(english, any, modal_perfect(must), sg, neg, [must, not, have, been]).
ty_copula(english, any, modal_perfect(must), pl, pos, [must, have, been]).
ty_copula(english, any, modal_perfect(must), pl, neg, [must, not, have, been]).
ty_copula(english, any, modal_perfect(should), sg, pos, [should, have, been]).
ty_copula(english, any, modal_perfect(should), sg, neg, [should, not, have, been]).
ty_copula(english, any, modal_perfect(should), pl, pos, [should, have, been]).
ty_copula(english, any, modal_perfect(should), pl, neg, [should, not, have, been]).
ty_copula(english, any, conditional_perfect, sg, pos, [would, have, been]).
ty_copula(english, any, conditional_perfect, sg, neg, [would, not, have, been]).
ty_copula(english, any, conditional_perfect, pl, pos, [would, have, been]).
ty_copula(english, any, conditional_perfect, pl, neg, [would, not, have, been]).
ty_tense_form(english, pass(modal_perfect(could)), any, pos, [could, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(could)), any, neg, [could, not, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(may)), any, pos, [may, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(may)), any, neg, [may, not, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(might)), any, pos, [might, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(might)), any, neg, [might, not, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(must)), any, pos, [must, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(must)), any, neg, [must, not, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(should)), any, pos, [should, have, been, participle]).
ty_tense_form(english, pass(modal_perfect(should)), any, neg, [should, not, have, been, participle]).
ty_tense_form(english, pass(conditional_perfect), any, pos, [would, have, been, participle]).
ty_tense_form(english, pass(conditional_perfect), any, neg, [would, not, have, been, participle]).
%% THE SHORT FORMS OF not (since 1.108.0): `don't', `isn't', `couldn't',
%% each a row after its long form's, so it is read and the long form is
%% written (`He doesn't sleep.' is written `He does not sleep.').
ty_copula(english, any, present, sg, neg, ['isn''t']).
ty_copula(english, any, present, pl, neg, ['aren''t']).
ty_copula(english, any, past, sg, neg, ['wasn''t']).
ty_copula(english, any, past, pl, neg, ['weren''t']).
ty_copula(english, any, past, sg(1), neg, ['wasn''t']).
ty_copula(english, any, future, sg, neg, ['won''t', be]).
ty_copula(english, any, future, pl, neg, ['won''t', be]).
ty_copula(english, any, conditional, sg, neg, ['wouldn''t', be]).
ty_copula(english, any, conditional, pl, neg, ['wouldn''t', be]).
ty_copula(english, any, perfect, sg, neg, ['hasn''t', been]).
ty_copula(english, any, perfect, pl, neg, ['haven''t', been]).
ty_copula(english, any, pluperfect, sg, neg, ['hadn''t', been]).
ty_copula(english, any, pluperfect, pl, neg, ['hadn''t', been]).
ty_tense_form(english, future, any, neg, ['won''t', form(present, pl)]).
ty_tense_form(english, conditional, any, neg, ['wouldn''t', form(present, pl)]).
ty_tense_form(english, perfect, sg, neg, ['hasn''t', participle]).
ty_tense_form(english, perfect, pl, neg, ['haven''t', participle]).
ty_tense_form(english, pluperfect, any, neg, ['hadn''t', participle]).
ty_tense_form(english, pass(present), sg, neg, ['isn''t', participle]).
ty_tense_form(english, pass(present), pl, neg, ['aren''t', participle]).
ty_tense_form(english, pass(past), sg, neg, ['wasn''t', participle]).
ty_tense_form(english, pass(past), pl, neg, ['weren''t', participle]).
ty_tense_form(english, pass(past), sg(1), neg, ['wasn''t', participle]).
ty_tense_form(english, pass(future), any, neg, ['won''t', be, participle]).
ty_tense_form(english, pass(conditional), any, neg, ['wouldn''t', be, participle]).
ty_tense_form(english, modal(can), any, neg, ['can''t', form(present, pl)]).
ty_copula(english, any, modal(can), sg, neg, ['can''t', be]).
ty_copula(english, any, modal(can), pl, neg, ['can''t', be]).
ty_tense_form(english, pass(modal(can)), any, neg, ['can''t', be, participle]).
ty_tense_form(english, modal(could), any, neg, ['couldn''t', form(present, pl)]).
ty_copula(english, any, modal(could), sg, neg, ['couldn''t', be]).
ty_copula(english, any, modal(could), pl, neg, ['couldn''t', be]).
ty_tense_form(english, pass(modal(could)), any, neg, ['couldn''t', be, participle]).
ty_tense_form(english, modal(must), any, neg, ['mustn''t', form(present, pl)]).
ty_copula(english, any, modal(must), sg, neg, ['mustn''t', be]).
ty_copula(english, any, modal(must), pl, neg, ['mustn''t', be]).
ty_tense_form(english, pass(modal(must)), any, neg, ['mustn''t', be, participle]).
ty_tense_form(english, modal(should), any, neg, ['shouldn''t', form(present, pl)]).
ty_copula(english, any, modal(should), sg, neg, ['shouldn''t', be]).
ty_copula(english, any, modal(should), pl, neg, ['shouldn''t', be]).
ty_tense_form(english, pass(modal(should)), any, neg, ['shouldn''t', be, participle]).
ty_tense_form(english, modal(ought), any, pos, [ought, to, form(present, pl)]).
ty_tense_form(english, modal(ought), any, neg, [ought, not, to, form(present, pl)]).
ty_copula(english, any, modal(ought), sg, pos, [ought, to, be]).
ty_copula(english, any, modal(ought), pl, pos, [ought, to, be]).
ty_copula(english, any, modal(ought), sg, neg, [ought, not, to, be]).
ty_copula(english, any, modal(ought), pl, neg, [ought, not, to, be]).
ty_tense_form(english, pass(modal(ought)), any, pos, [ought, to, be, participle]).
%% THE SHORT FORMS OF A PRONOUN AND A VERB (since 1.110.0): `he's', `I'm',
%% `let's', each read as its words and never written; `'s' is is, `'d' would:
%% as has and had they took a main verb's place (`He's a principal actor in
%% this affair.' read as he has an actor), where they are auxiliaries alone.
ty_short_form(english, [he, is], 'he''s').
ty_short_form(english, [she, is], 'she''s').
ty_short_form(english, [it, is], 'it''s').
ty_short_form(english, [that, is], 'that''s').
ty_short_form(english, [what, is], 'what''s').
ty_short_form(english, [who, is], 'who''s').
ty_short_form(english, [let, us], 'let''s').
ty_short_form(english, [there, is], 'there''s').
%% A quantifier pronoun's (since 1.165.0: `Everything's fine.').
ty_short_form(english, [everything, is], 'everything''s').
ty_short_form(english, [something, is], 'something''s').
ty_short_form(english, [nothing, is], 'nothing''s').
%% A NOUN PHRASE'S EXISTENCE (since 1.111.0): `there' and the copula that
%% agrees with the noun phrase (`There is a drip through the roof.', `There
%% were millions of flies.', `There will be signage.').
ty_existential(english, [there]).
ty_short_form(english, [i, am], 'i''m').
ty_short_form(english, [i, have], 'i''ve').
ty_short_form(english, [i, will], 'i''ll').
ty_short_form(english, [i, would], 'i''d').
ty_short_form(english, [i, am], 'I''m').
ty_short_form(english, [i, have], 'I''ve').
ty_short_form(english, [i, will], 'I''ll').
ty_short_form(english, [i, would], 'I''d').
ty_short_form(english, [you, are], 'you''re').
ty_short_form(english, [you, have], 'you''ve').
ty_short_form(english, [we, are], 'we''re').
ty_short_form(english, [we, have], 'we''ve').
ty_short_form(english, [they, are], 'they''re').
ty_short_form(english, [they, have], 'they''ve').
ty_short_form(english, [you, will], 'you''ll').
ty_short_form(english, [he, will], 'he''ll').
ty_short_form(english, [she, will], 'she''ll').
ty_short_form(english, [it, will], 'it''ll').
ty_short_form(english, [we, will], 'we''ll').
ty_short_form(english, [they, will], 'they''ll').
ty_short_form(english, [you, would], 'you''d').
ty_short_form(english, [he, would], 'he''d').
ty_short_form(english, [she, would], 'she''d').
ty_short_form(english, [we, would], 'we''d').
ty_short_form(english, [they, would], 'they''d').
%% WORDS READ AS OTHER WORDS (since 1.195.0): `have got' is `have', and its
%% negative the negative of `have' (`You haven't got the heart for
%% baseball.' is `You don't have the heart ...'); `has got to' is `has to'.
%% `'s' before `got' is `has' (`He's got the fidgets.').
ty_read_as(english, [has, got], [has]).
ty_read_as(english, [have, got], [have]).
ty_read_as(english, [has, not, got], [does, not, have]).
ty_read_as(english, [have, not, got], [do, not, have]).
ty_read_as(english, ['hasn''t', got], ['doesn''t', have]).
ty_read_as(english, ['haven''t', got], ['don''t', have]).
%% Since 1.196.0 the words of `there' or `here' and an adposition, after a
%% noun or a participle (`A refund therefor.', `The solution thereof.',
%% `With all the appurtenances fitting thereto.', `The twigs hereof are
%% physic.'), read as the adposition and `it'.
ty_read_as(english, [thereof], [of, it]).
ty_read_as(english, [thereto], [to, it]).
ty_read_as(english, [therefor], [for, it]).
ty_read_as(english, [hereof], [of, it]).
%% Since 1.210.0 the old second person, read as `you' and `shall' (`Thou
%% shalt not make unto thee any graven image.'), and a word of WordNet's
%% examples written without its space, read as its two words (`The boat
%% wasset adrift.').
ty_read_as(english, [thou], [you]).
ty_read_as(english, [thee], [you]).
ty_read_as(english, [shalt], [shall]).
ty_read_as(english, [wasset], [was, set]).

%% The word before the last item of a list: a predicate's adjectives
%% (`small and black'), noun phrases (`the boy and the girl'), clauses.
ty_and(english, [and]).
%% The other conjunctions (since 1.59.0): `or', `but'.
ty_conjunction(english, or, [or]).
ty_conjunction(english, but, [but]).
%% `rather than' between two adjectives (since 1.145.0: `Totem poles are
%% modern rather than prehistoric.'), the second denied.
ty_conjunction(english, rather, [rather, than]).
%% `neither ... nor' and `either ... or' between two adjectives or adverbs
%% (since 1.163.0: `Eternal truths will be neither true nor eternal.'), the
%% first word before the first item.
ty_conjunction(english, nor, [nor]).
ty_conjunction(english, either, [or]).
%% `if' between two adjectives (since 1.206.0: `Lived in heroic if
%% somewhat distressful isolation.'), the second conceded.
ty_conjunction(english, if, [if]).
ty_correlative(english, nor, [neither]).
ty_correlative(english, either, [either]).
%% An exclamation's first word (since 1.164.0: `How dull and dreary the
%% world is.').
ty_exclamation(english, [how]).
%% A comma may stand before the last item's `and' (`red, blue, and yellow'),
%% read and not written.
ty_serial_comma(english).

%% A month takes no definite article (`in March'), and is written with its
%% capital.
ty_bare_topic(english, month).
ty_capital(english, january, 'January').
ty_capital(english, february, 'February').
ty_capital(english, april, 'April').
ty_capital(english, may, 'May').
ty_capital(english, june, 'June').
ty_capital(english, july, 'July').
ty_capital(english, august, 'August').
ty_capital(english, september, 'September').
ty_capital(english, october, 'October').
ty_capital(english, november, 'November').
ty_capital(english, december, 'December').
%% A day of the week is written with its capital too, and since 1.166.0 is
%% a noun of time (`He dutifully visited his mother every Sunday.').
ty_capital(english, monday, 'Monday').
ty_capital(english, tuesday, 'Tuesday').
ty_capital(english, wednesday, 'Wednesday').
ty_capital(english, thursday, 'Thursday').
ty_capital(english, friday, 'Friday').
ty_capital(english, saturday, 'Saturday').
ty_capital(english, sunday, 'Sunday').
