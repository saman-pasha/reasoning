# WordNet 3.0

The WordNet 3.0 database files that the reasoning library reads, kept in
this repository so that no download is necessary (since reasoning 2.0.0).

- `index.noun`, `index.verb`, `index.adj`, `index.adv`: the words of each
  part of speech and their senses.
- `data.noun`, `data.verb`, `data.adj`, `data.adv`: the senses, their
  glosses and their relations.
- `noun.exc`, `verb.exc`, `adj.exc`, `adv.exc`: the irregular forms.
- `cntlist.rev`: how often SemCor tagged each sense. `answer.pl` ranks a
  word's senses by it, and `lexicon/build.pl` reads it.
- `sents.vrb`, `sentidx.vrb`: the example sentences of the verb frames.

The files are the `dict` files of WordNet 3.0 as Debian's `wordnet-base`
package (version 1:3.0-37) installs them in `/usr/share/wordnet`. They are
not changed. The browser's files of that package (`bin/`, `wnres/`,
`pixmaps/`) are not part of the database, and are not here.

The library finds this directory beside its own files. `WNSEARCHDIR`, or
`expand_set(wordnet, Dir)`, names another directory, and
`/usr/share/wordnet` is used where this directory is not there.

WordNet 3.0 Copyright 2006 by Princeton University. All rights reserved.
The license is in `LICENSE`, and it applies to every file of this
directory except this README.
