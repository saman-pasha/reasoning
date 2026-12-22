# The two goals

Written 2026-12-22, at reasoning 2.101.0, from the owner's words:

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
| faults found and mended | E1's two faults found by a review from outside, mended by its own session told only the symptoms (E1F, 14 calls) | the review was a person's or a model's work |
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
whose source the reasoning reads and carries over. No task yet was a fault in
existing code with no source to carry, as every item of cicilang's list is.

| the loop must | it can, measured | it cannot yet |
|---|---|---|
| select a task | read a NOTDONE.md item with its claims, or a specification of goals (notdone.pl) | choose among items by what it can do; read cicilang's list, whose items are prose of one paragraph |
| understand the code | the target's predicates, tiers, tables, places of a change (discover.pl, tiers.pl); swipl's C and Prolog as facts | say which clause of a program makes an answer wrong |
| acquire missing knowledge | ask a model for typed facts, check them against each other and the reference, ask again with the reason (knowledge.pl) | |
| construct an implementation | carry a library; write a foreign predicate, its options, state and text from an IR (the kinds) | repair a clause; write what no reference has |
| modify the repository | worktree, patch, version, notes, commit by the repository's rules (finalize.pl) | |
| run independent tests | the oracle's goals; since 2.101.0 programs it makes itself, judged by a reference compiler (review.pl) | the same for Prolog goals beside a change |
| diagnose failures | the fault finder over facts (fault.pl); since 2.101.0 a failing program made small, with the neighbour that is right | from the two to the clause |
| finish | done, open or broken for each piece of the breakdown (wbs.pl) | |

**Next: a repair from a minimal pair (stage 7).** The review leaves two
programs one unit apart, one right and one wrong. cicilang is written in
Prolog, so the reasoning can run its reader and its lowering in its own
process on both and compare which clauses answered. The steps, each with
its own measure:

1. *Where.* The clauses that answered for one program and not for the other,
   ranked. Measure: over the faults 1.6.191 to 1.6.194 mended, how often the
   clause the commit changed is among the first five.
2. *What.* The changes a clause of that kind takes (a guard added or taken
   out, a pattern made wider, the case a sibling clause has), each tried on
   the pair. Measure: how many of those faults have a change of this kind.
3. *Proof.* The pair, the review, the gates; then the rule in the notes and
   the commit, as the loop does now.
4. *Acceptance.* One item of cicilang's list finished with no model call.

If step 1's measure is under a half, the way is wrong, and that is said here
before step 2 is begun.
