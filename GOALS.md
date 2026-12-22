# The two goals

Written 2026-12-22, at reasoning 2.101.0, from the owner's words; the evidence
through 2.102.0:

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
| less of the model | `implement AND-Parallelism`: 40 calls and $1.42 against 96 and $10.42 (README.md, coding/bench/and-parallelism) | one task, one run an arm; the arms' efforts differ (low, high), so the ratio is not the reasoning's alone |
| the repository's rules met | the closing check, the claims, the digest (2.85.0 to 2.97.0); E1's run missed one rule the digest left out | |
| faults found and mended | E1's two faults found by a review from outside, mended by its own session told only the symptoms (E1F, 14 calls); 2.101.0's review, with no model, found in cicilang's 1.6.194 the fault that a person's probes found in the same hour, and thirteen more | no agent's turn has had the review yet |
| waits cost less | keep-alive reads (2.98.0), timeouts from measured times (2.99.0) | |
| the user knows what happens | the status lines and `/status` (2.100.0) | |

**New in 2.101.0: the review is the loop's.** Where the agent's turn ends, the
reasoning runs the quick gates, the task's own programs and the forms beside
the change against the reference and the tree the work began at, makes each
finding small, and gives them back; the turn ends when nothing is found or
after the rounds set (`coding/repo/review.pl`, `coding/endpoint/review_turn.pl`).

**Next:** the arms of the benchmark again, **both at effort low** (the owner,
2026-12-22: "for both E1 and M bench set effort low if you want to bench them
again"), three runs each, on a task of cicilang's and one of Cocolog's, the
faults counted by the review on both arms' results. Not begun: it is the
owner's money, and is asked for first.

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
| select a task | read a NOTDONE.md item with its claims, or a specification of goals (notdone.pl) | choose among items by what it can do; read cicilang's list, whose items are prose of one paragraph |
| understand the code | the target's predicates, tiers, tables, places of a change (discover.pl, tiers.pl); swipl's C and Prolog as facts; since 2.102.0 where a translator has a program's words, and in what form (pipeline.pl) | say which clause of a program makes an answer wrong (measured: 16 of 31 in the first five) |
| acquire missing knowledge | ask a model for typed facts, check them against each other and the reference, ask again with the reason (knowledge.pl) | |
| construct an implementation | carry a library; write a foreign predicate, its options, state and text from an IR (the kinds); since 2.102.0 write a translator's missing rule from the language's own equivalences (same_write.pl) | what needs a type or an overload's choice; an equivalence it does not have |
| modify the repository | worktree, patch, version, notes, commit by the repository's rules (finalize.pl) | |
| run independent tests | the oracle's goals; since 2.101.0 programs it makes itself, judged by a reference compiler (review.pl) | the same for Prolog goals beside a change |
| diagnose failures | the fault finder over facts (fault.pl); since 2.101.0 a failing program made small, with the neighbour that is right; since 2.102.0 the form of the same meaning that is right, which names the rule | |
| finish | done, open or broken for each piece of the breakdown (wbs.pl) | |

**Stage 7: a repair from a minimal pair** (2.102.0). The review leaves two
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

| measured, no model called | faults | mended |
|---|---|---|
| the 54 that 1.6.193 mended, seven rules made with them in view | 54 | 43, before the check over the repository's programs |
| 1.6.194's that the review had found, the rules as they were | 14 | 6 |
| twelve programs written by hand around one of them, the rules as they were | 12 | 7 |
| the same 26 after five rules more, which what stayed open had named | 26 | 23 |
| 9 that the loop then found by itself (seek.pl), nobody having seen them | 9 | 3 |

The last two rows are one run of 15 minutes: six rules, none of the repository's
4 032 programs lost, 230 of 504 forms beside the faults right that were not,
none lost. Among the faults is one that 1.6.194 itself had made. Where a rule
loses a program the loop asks the reference who is at fault: of fifteen, one was
the rule's, and fourteen left texts that show nine more faults of the translator,
two or three lines each, that its own list does not name (NOTDONE.md).

So some four in ten of what it has not seen, and nine in ten after a round of
knowledge. What a round needs is knowledge of the language, not of the
translator: a rule is a sentence of the standard with its condition, and the
reference compiler proves or refuses it before it is used (`same_prove.pl`),
whoever wrote it. The place, the form of the words, the code, the tests and the
choice are the loop's.

**Next, in this order:** the change finished as a step of the repository's own
(its tests, its version, its notes, the commit); the programs of an item of
cicilang's list made by the review and mended by this, with no model; the
missing equivalences asked of a model as knowledge, one question, and checked
by the reference before a rule is made of them; then a pass over the tree for
what the words cannot say (types, overloads). *Acceptance* stays: one item of
cicilang's list finished with no model call.
