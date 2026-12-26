# library/reasoning/corpus

The sources of the Spanish and Italian word tables, and of `code.pl`'s and
`neural.pl`'s data. The vocabularies are written in the English that
`library(reasoning/reason)` reads, one sentence a line: a word between
quotation marks is MENTIONED and stands for itself, so `The noun "casa"
means "house".` is `noun(casa), mean(casa, house)`. A line beginning `#` is
a comment.

| file | what |
|---|---|
| `vocabulary/spanish.txt` | the VOCABULARY, written by `build.pl` and never by hand, which `typology_import(spanish)` reads into the Spanish template's word tables (`templates/spanish-*.pl`): some 127 000 lesson lines in the same shapes -- 22 000 words with their genders, plurals, persons and every verb's forms (the conditional, the infinitive and the gerund since 1.2.43, the participle in its four forms since 1.6.1, the subjunctive since 1.6.8, the imperative since 1.6.10), the modals, the demonstratives, the determiners and the pronouns that stand alone, the numbers, and `hay` as `there is` -- out of Apertium's dictionaries |
| `vocabulary/italian.txt` | the same for Italian, some 98 000 lines |
| `extra/` | what Apertium lacks or gets wrong, which `build.pl` writes at the HEAD of the vocabulary so it comes first: `<language>.txt` in the vocabulary's own sentences, `eng-<xx>.dix` as entries in the bilingual dictionary's shape, each with a comment saying why |
| `build.pl` | the program that writes `vocabulary/`: `cocolog -s library/reasoning/corpus/build.pl -- spanish` |
| `raw/` | Apertium's dictionaries and pattern's English verb table, committed since reasoning 1.12.1 with their licences (GPL-2 and pattern's BSD-3: `raw/README.md` names each file's source and licence); `tools/corpus/fetch.sh` downloads them again from the same pinned commits. 30 MB |

`vocabulary/spanish.txt` gives twenty-two thousand words in such sentences:
`The feminine noun "casa" means "house".`, `"comió" is the past of "come".`,
`"comer" is the infinitive of "come".`, `The modal "puede" means "can".`,
`The pronoun "esto" means "this".`, `"amigo" is a person.`, and a gender
denied of the word whose ending would mislead a rule (`"problema" is not
feminine.`). A language is a template of `library(reasoning/typology)`, facts
and no lesson, and the vocabulary is the source `typology_import/1` writes the
template's word tables from: `test/typology.pl` writes them again and holds
them to the committed tables, byte for byte. `library/reasoning/page.pl`
translates a file sentence by sentence through the typology's IR.

Through reasoning 2.107.1 two hand-written lessons stood here, `spanish.txt`
and `italian.txt`, the grammar of each language as rules in controlled
English. `translate.pl` learned from them until 2.0.0, and the tagger's
generator took its lesson shapes from them until 3.0.0. Both are gone, and
the lessons with them (`git show 4654fa06:corpus/spanish.txt`).

The sources, and their licences: `apertium/apertium-eng-spa`,
`apertium-spa`, `apertium-eng-ita` and `apertium-ita` (GPL-2), the
bilingual and monolingual dictionaries; `clips/pattern`'s `en-verbs.txt`
(BSD-3), for the English pasts and participles -ed cannot make; WordNet's
noun.person by way of `lexicon/class.txt`, for which nouns are persons.

`$COCOLOG_CORPUS` names another directory for `build.pl`; otherwise it is the
one `build.pl` is in.
