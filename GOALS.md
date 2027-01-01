# The two goals

Program plan, WBS, risks, scorecard and milestones for the **bugyguard** tool: [PROGRAM.md](PROGRAM.md).

Written 2026-12-22, at reasoning 2.101.0, from the owner's words; the evidence
through 2.107.0, the benchmark's second round (2026-12-24), and for Goal A
bugyguard's runs of 2026-12-31:

> The way you guide agent to correct these four points should be the part of
> loop itself. Goal A -- Make coding agents more efficient. [...] Goal B --
> Make Reasoning itself capable of engineering software. That requires the
> reasoning-owned loop to select a task, understand the code, acquire missing
> knowledge, construct an implementation, modify the repository, run
> independent tests, diagnose failures and finish the task without asking an
> LLM to write the implementation.

This file says how each goal is measured, what is proven, and what comes
next. STATUS.md has each release, NOTDONE.md the open items,
REPOSITORY-PLAN.md the stages through 6. Change this file when a row's
evidence changes, never because a feature was written.

## Goal A: a coding agent does more with less of the model

**Measure:** the same task, repository and model with and without the
reasoning; calls, tokens, cost, time, and the faults an outside check finds
in the result.

| claim | evidence | what it does not show |
|---|---|---|
| a better result for less money | **seen in one fair run.** `implement AND-Parallelism`, the same prompt, model and effort (low): one serious fault of its own in the endpoint's code and six in the model alone's, serious and middle together 5 against 15 (five more middle ones are in both), for $3.88 against $4.49 (coding/bench/and-parallelism/round2). 51 checks written before the runs had found the two equal (49 and 50). A blind review found the difference: four reviewers, some 27,600 probes (26,600 of them random goals, on which the two are equal but for one small fault of the endpoint's result), each finding tried again by one of two others | one task, one run an arm; the difference in cost is less than the model alone's one loss of the cache ($1.37); eight of its 15 faults are in what the endpoint's result does not do (parallel outside `async_run/1,2`); the reviewers were language models |
| less of the model | in the same run the calls that did the work used 18 % fewer tokens (3.64 M against 4.46 M) and half as many new prompt tokens (292,362 against 595,037): the digest, and a cache that is not lost. With the keep-alive's cheap reads it is 5.88 M, two thirds of these reads made in the waits below | the same one run |
| less time | **not shown.** 1,778 s of work against 1,004 s. The run had 1,511 s of waits besides, a fault of the endpoint that 2.106.0 repairs | the time of an agent's run on 2.106.0: none was made yet |
| the repository's rules met | the closing check, the claims, the digest (2.85.0 to 2.97.0); E1's run missed one rule the digest left out | |
| faults found and mended | E1's two faults found by the session that ran the benchmark, mended by E1's own session, told the faults and not the repairs (E1F, 14 calls); 2.101.0's review, with no model, found in cicilang's 1.6.194 the fault that the session's own probes (a language model, not a person) found in the same hour, and thirteen more | no agent's turn has had the review yet |
| waits cost less | keep-alive reads (2.98.0): over two tool runs of more than five minutes the second round's endpoint lost no cache, and the model alone paid $1.37 for one lapse; timeouts from measured times (2.99.0); a reply that takes more than five minutes is no longer lost and paid for twice (2.107.0, with a stub in the model's place) | 2.98.0 also brought the wait of 302 s, and 2.99.0 measured it as the tools' time, until 2.106.0 |
| the user knows what happens | the status lines and `/status` (2.100.0) | |

**New in 2.101.0: the review is the loop's.** Where the agent's turn ends, the
reasoning runs the quick gates, the task's own programs and the forms beside
the change against the reference and the tree the work began at, makes each
finding small, and gives them back; the turn ends when nothing is found or
after the rounds set (`coding/repo/review.pl`, `coding/endpoint/review_turn.pl`).

**Next for Goal A**, from the second round:

1. **Look for what nobody thought of, inside the agent's turn.** Six of the seven
   serious faults show only in a context that neither agent tried: data changed between
   two answers, a captured output, a limit around the call, a nested search with no end,
   a library loaded at the first call, a large argument. The endpoint's review (2.101.0)
   is the place to try them; so far it judges only a compiler.
2. **Fewer tokens for a look-up**: a bound on what one brings back.
3. **The next benchmark measures what is left**: the serious and middle faults that a
   blind review finds after each agent says that it has finished, and the cost and the
   time until none is left. Three runs an arm.

**Is Goal A reached?** (2026-12-24) Not proven yet, but the first fair run speaks for it
in each of the three points that the owner names. Less use of the model: 18 % fewer
tokens for the work, 13 % less money. Awareness of the repository: both agents saw a
limit of the engine, and the endpoint's removed it. Fewer defects: 5 serious and middle
ones against 15. One run is no proof. It is reached when three runs an arm, on two
tasks, show the same. The time is none of the three points, and it is open: 1.8 times as
long, without the waits.

**The same question for bugyguard** (2026-12-31), where the model gives facts alone and
rules write the code: three runs an arm on two small repositories
(`coding/workflow/goals-amd/goal_a/evidence/full3x2/`). Both arms passed every test in
each of their 6 runs, and the reviews found nothing (those of bugyguard's arm were not
blind). Bugyguard's arm used 32,185 tokens and 579.6 s, the model alone 4,898 tokens and
92.7 s. So this run does not speak for Goal A: on tasks as small as these the facts cost
more than the code.

## Goal B: the reasoning engineers the software itself

**Measure:** a task taken from a repository's own list and finished with the
model asked for facts alone, or for nothing: the reasoning's share of the
changed lines, the model's calls, the gates, and the review's findings on
the result.

**Proven:** five tasks of Cocolog's (2.46.0, 2.49.0, run N): library(option),
char_conversion/2 with current_char_conversion/2, normalize_space/2,
library(random) with the model cut off, and thread_create/3's options
(27 goals, 5 calls for facts, 504 lines). Every line of each was the
reasoning's, each built, tested against swipl, documented and committed by
the loop.

**What the five have in common is the limit:** a reference implementation
whose source the reasoning reads and carries over. A fault in existing code
with no source to carry, as every item of cicilang's list is, was out of reach
until 2.102.0 (stage 7, below).

| the loop must | it can, measured | it cannot yet |
|---|---|---|
| select a task | read a NOTDONE.md item with its claims, or a specification of goals (notdone.pl); since 2.105.0 read a repository's list of open work, make programs of the code in its items, and choose by experiment all that one change can make right, with a reason for each that is left (todo.pl, pick.pl) | an item of prose alone, a feature, a cost, a missing gate; Cocolog's list the same way |
| understand the code | the target's predicates, tiers, tables, places of a change (discover.pl, tiers.pl); swipl's C and Prolog as facts; since 2.102.0 where a translator has a program's words, and in what form (pipeline.pl) | say which clause of a program makes an answer wrong (measured: 16 of 31 in the first five) |
| acquire missing knowledge | ask a model for typed facts, check them against each other and the reference, ask again with the reason (knowledge.pl); since 2.105.0 find with no model a test that a rule lacks, or one that it does not need, from programs and the reference's word (same_learn.pl) | find an equivalence that nobody has given it |
| construct an implementation | carry a library; write a foreign predicate, its options, state and text from an IR (the kinds); since 2.102.0 write a translator's missing rule from the language's own equivalences (same_write.pl) | what needs a type or an overload's choice; an equivalence it does not have |
| modify the repository | worktree, patch, version, notes, commit by the repository's rules (finalize.pl); since 2.104.0 by the form of its last steps, read from its commits (step.pl) | |
| run independent tests | the oracle's goals; since 2.101.0 programs it makes itself, judged by a reference compiler (review.pl); since 2.105.0 programs that ask about each name that a rule touches (same_watch.pl) | the same for Prolog goals beside a change |
| diagnose failures | the fault finder over facts (fault.pl); since 2.101.0 a failing program made small, with the neighbour that is right; since 2.102.0 the form of the same meaning that is right, which names the rule | |
| finish | done, open or broken for each piece of the breakdown (wbs.pl); since 2.104.0 a repair made the repository's next step: its tests, each rule shown needed, its numbers, row, entry, rules and what is left, its gates, one commit (mend_step.pl); since 2.105.0 it writes its own earlier repair anew, and goes on to the next task until there is none that it can do | the repository's whole chain of gates, which is its owner's; the push |

**Stage 7: a repair from a minimal pair** (2.102.0 to 2.104.0). The review leaves two
programs one unit apart, one right and one wrong. The first plan was to rank
the clauses that answered for one and not for the other, and to try the
changes a clause of that kind takes. Its first step was measured before the
second was begun, as this file had asked:

| step | measured, over the 54 faults cicilang 1.6.193 mended | what it says |
|---|---|---|
| *where*, by the clauses entered | the changed predicate among the first five: 2 of 31 | of no use alone |
| *where*, with what the clauses' patterns name | 16 of 31, the method chosen over the same faults | just half, and flattered |
| *what*, the size of the changes that mended them | 3 to 58 lines, most 15 to 35 | a place gives no change |

So the way was changed. **The pair is the change:** 34 of the 54 programs have
a form of the same meaning that the compiler already had right, and the
language says the one by the other. The loop has such equivalences as data,
finds where and in what form the translator has a program's words, writes the
rule as the translator's own code, and runs the faults and the repository's
programs before and after (`coding/repo/mend.pl`).

| measured, no model called, the repository's own programs checked | faults | mended by 2.102.0 | by 2.103.0, not sound | by 2.104.0 |
|---|---|---|---|---|
| 1.6.192's that 1.6.193 mended (the last count without the damage check) | 54 | 33 at most | 44 | 43 |
| 1.6.194's that the review and the session had found | 26 | 23 | 25 | 24 |
| 9 that the loop then found by itself (seek.pl) | 9 | 3 | 6 | 5 |
| nine more that its own check uncovered, in twelve programs | 12 | 1 | 12 | 12 |
| 18 found afterwards with another seed, no rule made for them | 18 | 7 | 10 | 10 |

2.103.0's rules were proved by answers alone, and changed what another file sees
(STATUS.md, 2.104.0): two of five programs of two files did not link any more.
Since 2.104.0 a rule's two forms must have the same symbols too, a type's name
in them, and a text that the language refuses must stay refused; a program of
the repository must show the same symbols before and after, and the repository's
own test script is a part of the check. The last four rows are one run of 39
minutes: twelve rules, none of the repository's 4 032 programs lost, 595 of 802
forms beside the faults right that were not, none lost, none of 1 788 refused
texts taken by a rule. Where a rule loses a program the loop asks the reference
who is at fault. Where it is the translator, the lost program is a fault nobody
had found, and the loop tries its other rules on it, then a narrower condition
of that rule.

**A step made of it** (2.104.0): from that run the loop made cicilang's 1.6.195
in 34 minutes, no model asked in the run: the 51 programs in its tests with a
check for each of the twelve rules, each rule shown needed by a copy without it,
the version and two counters raised, the table's row, the entry, the rules' items
and what is left written from what was run, five gates green (the driver's 816
checks among them) and one commit.

**What was not the loop's** in it, so that Goal B is not said to be reached: the
equivalences and their conditions are data that the development session wrote (a
language model, not a person, and not the loop); the loop chose among them,
proved them and wrote the translator's code from them. Six conditions were made
exact by the session after the loop's own checks had shown what they lacked. One
fault of the loop, a rule for C applied to C++, was found by the session's check
of programs of two files after the loop's proofs had passed it; the loop has
that check now. The list of faults was given. And the session read the commit,
checked it from the outside and pushed it, as the owner had approved. The
repository's whole chain of gates is its owner's to run.

What a round needs is knowledge of the language, not of the translator: a rule
is a sentence of the standard with its condition, and the reference compiler
proves or refuses it before it is used (`same_prove.pl`), whoever wrote it. The
place, the form of the words, the code, the tests and the choice are the loop's.
A rule carries over to programs nobody has seen, not to other kinds of fault:
of the last 18 the ten are kinds the rules knew, the eight are not.

**Its own repair repaired, and the task its own** (2.105.0). The step of 2.104.0
was not right, and its proofs had not seen it: seven reviewers (language models
that the session ran) found 154 programs that cicilang 1.6.194 has right and
1.6.195 has wrong or refuses. A proof by a program's answer is as good as what
the program asks. Since 2.105.0 the loop leaves a program alone that the
compiler takes (a rule acts after a refusal, but for a form that is built wrong
with no word), adds to its proof the pieces of code that ask about each name a
rule touches, finds a test that a rule lacks from the programs in which it is
wrong and right, and writes an earlier pass of its own anew. The run that was to
make cicilang's next step of this was stopped by the owner's pause before its
end (STATUS.md, 2.105.0).

**The selection** (`coding/repo/todo.pl`, `pick.pl`): the loop reads a
repository's own list of open work, makes programs of the code in its items, and
finds by experiment which of them its rules can make right, alone, together, or
without one of their tests where the reference finds nothing against that. All
that one change can make right is the task. Of each program that is left it says
why. On the small translator (`coding/repo/toy`) it goes from the list to the
next version, reads what that step has left, and ends by itself. On cicilang's
list, at 1.6.195, it read 110 open items with 250 pieces of code, found 24
programs open, all of one item, and chose six of them in 15 minutes, with no
model; of the other 18 it says why.

**Next, before that:** cicilang's step made over its present `main` (NOTDONE.md).

**Next, in this order:** an equivalence that the data lacks, asked of a model as
knowledge, one question, and checked by the reference before a rule is made of
it: the selection names the form that is right, so the question is there; then a
pass over the tree for what the words cannot say (types, overloads); then the
same selection for Cocolog's list, whose items are goals beside swipl.
*Acceptance* stays: one item of cicilang's list finished with no model call. It
is not reached: the loop has chosen pieces of one item by itself, and no step of
cicilang's has them yet.

**Is Goal B reached?** (2026-12-24) No. In both rounds of the AND-parallelism
benchmark the model wrote the code. The loop writes code itself where there is a
reference implementation to carry over (the five tasks above), or a rule of the
language that somebody has given it (stage 7); and the one step it made of the
latter, cicilang's 1.6.195, was switched off on `main` by the owner's word: of 493
programs, most of them written to break it, 234 were built wrong with no word where
38 are without it.

**The test fields.** The owner, 2026-12-24: "From now dont improve cicilang repo
just use it for test reasoning coding", and the same of Cocolog. A run of the loop
or of an agent on either is a measurement: its result is kept here, as a patch, and
is committed to neither.
