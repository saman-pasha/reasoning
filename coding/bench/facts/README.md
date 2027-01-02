# Facts or code: a fair test of bugyguard against the model alone

**State: prepared, not run.** No number in this file is a result. This file was pushed
before the first paid question, so that nobody can fit the rules to the results. The run
costs money, and it starts only when the owner says so.

## The question

A language model can write a program itself. Bugyguard works another way: the model gives
only facts about the task (a definition in plain sentences, ranges, examples), and the
reasoning makes the program from them, in Python, C and Cocolog.

Which way gives more right programs, and what does a right program cost?

An earlier table compared the two (bugyguard right in all 28 tasks and three languages, 27 of them
by the runs' own records; the model alone in 28, 27 and 3). That table was not fair. The tasks
were the ones that the tool was built with. The definitions of two of them stood in its prompt as
examples. Bugyguard could repair an answer, and the model alone had one try. And the model was
not told that Cocolog is a Prolog. This test is made to replace it.

## The two sides

| | bugyguard (`facts`) | the model alone (`code`) |
|---|---|---|
| what the model is asked | facts, once for all three languages | the program, once for each language |
| who writes the program | the reasoning (`workflow_prompt_run/3`, method `derive`) | the model |
| settings | the tool's own defaults: 2 repairs for a concept, 40 questions at most | the same model, effort and reply limit |
| before the open examples are run | the tool's rules check the facts, and may ask again | nothing |
| after the open examples fail | 2 repairs at most, with the end of the output | 2 repairs at most, with the output |

## The rules that make it fair

1. **One text.** Both sides get the same text of the task, whole: the signature, the
   description and three open examples with their results (`fa_task_text/2` in `ask.pl`).
2. **The model is told what it needs for the language.** For C it sees the types and the
   signature, for Cocolog that it is a Prolog with the built-in predicates of SWI-Prolog 9,
   the form of each value and how an error is raised. In the earlier table it was not.
3. **The same model and the same settings** for both sides: effort `low`, and one limit for the
   length of a reply, long enough for both (32,000 tokens; 128,000 for the small model, which
   thinks longer). No reply comes from a cache, and the tool's stores of earlier runs are off.
4. **Each side repairs in its own way.** The three open examples are the test that both sides may
   see. When they fail, the model alone gets the output of its language back and writes the
   program again, twice at most. Bugyguard reads the same three examples in the task's text and
   holds its facts to them before any program is run: that is how the tool works, and its
   questions for it are counted and paid like all others. Should its programs still fail, it gets
   the last 600 characters of the output of all three languages, twice at most, and an answer that
   its rules refuse ends its tries.
5. **Hidden cases decide.** A program is right only when all 40 hidden cases of its task are
   right. No side sees one of them, and no question holds one (the test checks this).
6. **One judge for both sides** (`judge.pl`), with the same values, the same comparison and
   the same time limits. The one difference is the form of a text and of a list in C, which
   the judge turns from one into the other. How a program is written is its own affair: names of
   its helpers, warnings as it is loaded, classes and global variables. But what it keeps from one
   call to the next may not change the next result.
7. **New tasks.** No task was used while bugyguard or this runner was made. The session that
   repaired the tool had other tasks to practise on, and did not read these. No task leaves the
   set, and none changes, after the first paid question; nor does bugyguard.
8. **Both sides of a task run one after the other**, repeat by repeat. So when the money ends,
   both sides have the same tasks, but for the last one (of each shard): the report leaves out a
   task that only one side has, and says so.

## The tasks

`tasks.json` has 40 functions. 32 are of ordinary size (6 to 32 lines of Python): 8 about rules
(fees, limits, times), 8 about lists of numbers, 8 about texts and 8 about tables and plans; in
each eight, 2 are easy, 3 medium and 3 hard. 8 are long (66 to 96 lines, a text of some 700 to
800 words): 4 simulations and accounts and 4 texts with a form of their own, each with 12 to 20
rules that act on each other.

How they were made:

* Six agents wrote them, each for one kind. An agent is a run of a language model, not a
  person. They were told that several ways of making programs get the tasks, in three
  languages, and nothing about those ways. They were told to use no known exercise, and to
  think of the nearest one for each task.
* Six other agents wrote each function again from its text alone. A script ran both programs of
  each task on its edge cases and on generated inputs, 2,300 to 3,000 a task. They agree on every
  one, so no task was replaced or left out.
* The 40 hidden cases of a task are its edge cases (13 to 15) and generated inputs. They were
  chosen by a script to find small faults: each reference program was changed in one place (a
  limit, a sign, a condition), place after place, and a case was taken for each change that a
  generated input can tell from the right program.

`reference` in the file is the author's Python program. `test.pl` runs it against all cases.

## What is counted

A *program* is one task, one repeat and one language. With 40 tasks and 3 languages each side
owes 120 programs in a repeat. Each one is:

* **right**: the side delivered it, and all hidden cases are right;
* **wrong, and not said**: the side delivered it as done, and some hidden case is not right;
* **none, and said**: the side delivered nothing, for its own open examples are not right, or
  there is no program.

The second kind is the worst for a user, for nobody is warned. So it has a line of its own.

One difference lies in the tool and stays: bugyguard delivers its three programs together or not
at all. Where an open example fails in one language, all three programs count as *none*. The
model alone delivers each language by itself. The rows keep the judge's word on each language.

The report also has the dollars, the questions, the tokens and the time for one task in the
three languages, and how often one question was enough. It says how many rows of each side had a
question that the row's money did not hold, a shorter limit for a reply, or a broken connection.

## What may be said after the run

The report (`report.pl`) makes an interval of 95 in 100 for each difference, by drawing the
40 tasks again 10,000 times. The repeats and the languages of one task are not independent,
so the task is what is drawn.

* The interval is above nothing: bugyguard has more of it.
* The interval is below nothing: bugyguard has less of it.
* Else: **no difference is shown**. That is not the same as "both are equal".

This holds for three measures: right programs, wrong programs that are not said, and the
dollars for a task. For the dollars the report has the ratio of the two sides, and its interval is
held against 1: above it bugyguard is dearer. Whatever comes out is written here and in the main
README, also when the model alone is better.

## What this test cannot show

* It is about single functions of some 5 to 100 lines with whole numbers, decimal numbers,
  truth values, texts and lists. It says nothing about work in a large repository.
* The tasks use only the types that bugyguard has. A task with a file, a class or a
  dictionary is not in the set; the tool would have to refuse it.
* Each task gives two examples or more with a value. For such a task bugyguard switches two of
  its parts off, its own search for a definition and its probe with bigger inputs
  (`STATUS.md`, 3.2.0). The test says nothing of these two.
* The tasks were written by a language model. Its texts can be easier for a model than a
  person's text.
* It is two models of one maker at one effort. Another model can give another order.
* It counts three languages for each task. Bugyguard is asked once for all of them, and the
  model alone once for each: with one language the model alone is the cheaper side by far.

## The rehearsal, and what it makes us expect

The runner was tried on 12 practice tasks (`practice.json`: 8 of ordinary size, 4 long) before
any money was spent. Agents with the same two models at low effort stood in for the host: each
got one question, word for word, and was told to use nothing else. The judge was the real one. The
written tokens are the agents' own count; the read ones are estimated (a third of the characters,
and the tool's prompt always from the cache). This is no result of the test: the practice tasks are
the ones that the tool was repaired with, and an agent is not the bare model.

| 12 practice tasks | large model | small model |
|---|---|---|
| the model alone, 36 programs | all right at the first try | all right at the first try |
| bugyguard as it was (3.1.1), on the 8 of ordinary size | 7 tasks right with 1 to 3 questions; 1 not ended after 6 | 2 tasks right, 1 right answer refused, 1 stopped after 5 minutes, 4 not ended |
| bugyguard as it is now (3.2.0), 36 programs | all right, one question a task | 32 right: 9 tasks with one question; 2 long tasks after 3 and 5 questions, one of them with a Cocolog program that is too slow in 1 of 40 cases; 1 long task given up after 4 |
| dollars for a task of ordinary size, model alone / bugyguard | 0.039 / 0.041 | 0.0033 / 0.0058 |
| dollars for a long task, model alone / bugyguard | 0.17 / 0.23 | 0.022 / 0.021, and for the three that it solved 0.021 / 0.027 |

So the rehearsal did its work before the test: it found that bugyguard refused right answers and
asked needless questions, and these faults are repaired (`STATUS.md`, 3.2.0). After that seven
readers (runs of a language model, each with one part) tried to break the repairs, the judge, the
runner and this file, four of them first and three after their repairs. They found much: the judge
refused some right programs of the model alone and took a wrong one in C, a host's error could have
spoiled the rest of a run, a broken connection was not counted for the limit, and a first form of
the repairs could take a wrong guess of the rules for a definition. All of that is repaired too,
each with a check, before the first paid question. Then the whole rehearsal of this version was
played again from its stored replies, with the same numbers.

And the rehearsal says what to expect, which is written here before the run:

* **These tasks are easy for the model alone.** It was right in 72 of 72 programs. Where one side
  is always right, no test can show that the other side gives more right programs. At best
  bugyguard is equal.
* With the large model bugyguard costs about the same for ordinary tasks, and about a third more
  for long ones.
* With the small model bugyguard costs about 1.75 times as much for ordinary tasks. On long tasks
  it is likely to be behind in right programs: its definition language is harder for that model
  than Python, C or Prolog.

## The money

Prices of the host on 2027-01-02, in dollars for a million tokens: large model 4 in, 20 out, 0.2
from the cache, 5 into it; small model 0.1, 0.5, 0.01 and 0.125.

| run | expected | limit that the runner holds |
|---|---|---|
| large model, 40 tasks, 1 repeat | 6 to 7 dollars | 11 dollars |
| small model, 40 tasks, 3 repeats | 2 to 3 dollars | 4 dollars |

The dollars of the rehearsal's table, for 32 tasks of ordinary size and 8 long ones, give 5.8 and
1.9 to 2.1. The rest is a margin, for the read tokens there are an estimate.

The runner holds the limit: before a row begins, the dearest that it can be is written into
`ledger.txt`, and no row begins that could pass the limit. Each reply's own count of tokens then
gives the real cost. Replies come as streams, so that a long one is not cut on its way. A request
that breaks all the same can be billed with no reply. Nobody here knows how much, so it counts in
the ledger with a high estimate: 600 tokens of reply for each second that it took (twice the
fastest speed measured), the reply's limit at most, and half of the characters that were sent, at
the dearest price. In the row it stands under `lost_usd`, for it says nothing of a side. A host that does not
count its tokens ends the run. One thing the runner cannot know: **the price on the command line
must be the one of the model that is set**. So it says both as it starts, and a directory takes the
rows of one model only.

## How to run it

```sh
export REASON_LIVE_API=anthropic REASON_LIVE_KEY=... REASON_LIVE_EFFORT=low
export COCOLOG_LIBRARY="$PWD/..:$PWD/../cocolog/library"
# the small model, at its own price
REASON_LIVE_MODEL=<the small model> REASON_LIVE_MAX_TOKENS=128000 \
  ../cocolog/cocolog -s coding/bench/facts/run.pl -- --out SMALL --repeats 3 --limit 4 --price 0.1,0.5,0.01,0.125
# the large model, at its own price
REASON_LIVE_MODEL=<the large model> \
  ../cocolog/cocolog -s coding/bench/facts/run.pl -- --out LARGE --repeats 1 --limit 11 --price 4,20,0.2,5
../cocolog/cocolog -s coding/bench/facts/run.pl -- report SMALL
```

`--only NAME`, `--repeats N`, `--sides`, `--langs` and `--shard I/N` make a part of it. Started
again with the same `DIR`, a run goes on where it ended. One directory takes one run at a time, or
one for each shard; a second one is refused. It needs `clang`, `python3` and a
built Cocolog beside the repository.

The test of the tools needs no model and no money:

```sh
../cocolog/cocolog -s coding/bench/facts/test.pl
```

## The files

| file | what |
|---|---|
| `tasks.json` | the 40 tasks with their open and hidden cases |
| `practice.json` | the 12 tasks of the rehearsal, in the same form: not for a score |
| `ask.pl` | the questions: one text for both sides, and the rules of each language |
| `judge.pl`, `drive.py`, `drive.pl`, `drive.h` | the judge |
| `runner.pl`, `run.pl` | the run, its rows and its limit in dollars |
| `report.pl` | the tables, and what may be said |
| `controls.pl`, `test.pl` | eight small tasks with right and wrong programs, and the test of all this |
