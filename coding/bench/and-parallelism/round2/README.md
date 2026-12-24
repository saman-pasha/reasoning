# The AND-parallelism benchmark, second round: the same prompt, the same effort

The owner, 2026-12-24: "Bench E and M again with true prompt and low effort for
both". In the first round (`../README.md`) the endpoint ran at effort low with
the whole specification in its prompt, and the model alone at effort high with
the bare `implement AND-Parallelism` and one answer of the owner's. Here both got
the same text, the same effort (low), the same model and the same start, and
neither could see any earlier solution.

| | **E2**: reasoning endpoint 2.105.0 + model | **M2**: the model alone | M2 / E2 |
|---|---|---|---|
| cost | **$3.88** | $4.49 | 1.16 |
| all tokens | 5,880,003 | **4,460,479** | 0.76 |
| output tokens | 64,145 | **37,364** | 0.58 |
| model calls | 30 (9 of them keep the cache, one token each) | **17** | 0.57 |
| prompt tokens a call (mean) | **193,862** | 260,183 | 1.34 |
| time in model calls | 551 s | **315 s** | 0.57 |
| time, prompt to end | 3,289 s | **1,004 s** | 0.31 |
| questions to the user | 0 | 0 | |
| the 51 checks written before the runs | 49 | **50** | |
| Cocolog's `lint` case, card, index, own test, lesson | green | green | |
| serious faults that a blind review found and proved | **1** | 6 | |
| faults of middle weight, the same way | **4** | 9 | |
| of four blind reviewers, who would take it | **3** | 1 | |

**What this says.** At the same effort and with the same prompt the endpoint does
not make the agent cheaper by much, and it makes it slower: 13 % less money, 32 %
more tokens, 3.3 times the time. The first round's ratio of 7.3 compared effort
low with high and a full prompt with a bare one: it did not measure the reasoning.
What the
endpoint's time bought is care: the 51 checks find the two results equal, and a blind
review that went much further found one serious fault in E2's and six in M2's.
One run an arm: the difference in cost is smaller than what one build of six
minutes can make (below), so it is no proof either way.

## Where the money and the time went

| | cache reads | cache writes | output | tool output read |
|---|---|---|---|---|
| E2 | $1.10 | $1.49 | $1.28 | 456,628 characters |
| M2 | $0.77 | $2.97 | $0.75 | 232,562 characters |

- **M2 paid $1.47 for one lapse**: a tool call of six minutes let the five
  minutes' cache go, and the next call wrote 291,250 tokens again. The endpoint
  keeps the cache while a tool runs (2.98.0): nine calls of one token, $0.45 in
  all. Without that one lapse M2 had cost $3.09, less than E2.
- **E2's prompt began at 12,482 tokens and ended at 290,037.** The digest in
  CLAUDE.md's place saves some 170,000 tokens a call at the start, and the agent
  filled the room: it read lib/green.cicili nearly whole, two answers of 51,000
  characters in one step, because it had chosen to change the engine.
- **E2's time is its proof**: 551 s in the model and 2,700 s in tools. One build with
  the test binaries it reaches took 336 s; three stresses of its own, one size of
  world after the other, 307, 411 and 483 s; its test case, run twice while it was
  too long, 336 and 335 s; the `async`, `lint`, `andpar` and `library` cases 505 s.
  The endpoint's notes ask for that proof: every form beside the change, against the
  reference, before and after. M2's four long runs took 670 s, 353 of them `make`.
- **Beside the first round** the endpoint's arm cost five times E1's $0.74 with
  the same prompt and effort: another model, a later endpoint, another design
  (an engine change), and a result that is right in 49 of the 51 checks where E1
  with its own fix ($1.42) is in 42. M went from $10.42 (high) to $4.49 (low), and
  from 47 checks to 50.

## What each built

**E2** (`results/E2.patch`, 16 files, 798 lines): `A & B` in parallel inside
`async_run/1,2` alone; outside a world it is the plain conjunction, documented.
B is a task that hands one answer at a time over a channel of its own, so it runs
once and may have no end of answers; its answers are kept for A's later ones. An
engine change in lib/green.cicili: a channel a task beside a program's 64, and a
string that crosses between tasks stays a string (it came as a list of codes).
A test of 576 pairs, a lesson, the notes, NOTDONE.md's item taken out.

**M2** (`results/M2.patch`, 13 files, 651 lines): no engine change. Inside a
world B is a task that brings back its first answer; the others are found by
running B again in place, past the first. Outside a world each `&` opens one for
the first answers of both sides, so it is parallel there too. A test, a lesson,
the notes; NOTDONE.md still says "No AND-parallelism".

**Speed** (`checks/output/speed.txt`; 4 x fib(29), one run of three rounds): M2
3.2 to 4.0 times the comma outside a world and 1.8 to 3.3 inside; E2 1.0 outside
and 1.5 to 2.0 inside.

## Checked

**The 51 checks** (`checks/accept.py`, written before either arm ran, from the
prompt's words and from the plain conjunction): each a program in a process of its
own, 12 runs (1, 2, 4 and 8 workers, three times), over a checkout built again
from the stored patch (byte for byte the binary the arm had made); the first round's
results two runs each (1 and 4 workers).

| | right in every run | not |
|---|---|---|
| E2 | 49 | `b_cuts`, `b_cuts_endless`: outside a world a failing B does not cut A |
| M2 | 50 | `in_place_out`: outside a world A does not see the caller's b_setval/2 |
| E1 with its own fix (first round) | 42 | strings, endless A and B, a late error, the two cuts, 3000 conjunctions in one world, and two more |
| M (first round) | 47 | strings and b_setval/2 outside a world with 4 workers, the two cuts with 1 |

**A blind review** (`review/`). Four reviewers, language models that the session ran, got the
two results as P and Q, named by chance, each with one question (inside a world,
outside one, many and long, the repository's rules and the truth of the words), and
ran the same probes over both, some 27,600. Two more ran the findings again, half
each, and tried to refute them: 71 of 74 stood, 16 separate faults of E2's alone, 27 of M2's
alone, 11 of both's. The session ran each serious one itself.

| | serious | middle | small |
|---|---|---|---|
| E2 | 1 | 4 | 11 |
| M2 | 6 | 9 | 12 |
| both | 0 | 5 | 6 |

- **E2's serious one**: each answer of B carries B's whole text, so a B that walks a
  large list of the caller's costs the square of it, and a list of 6,000 ends in
  `resource_error(stack)` after 14 s. It is loud.
- **M2's six**: B's later answers come from running B again, so (1) an answer is
  lost or given twice where the code after the conjunction changes what B reads --
  `( item(X) & ok(yes) ), retract(item(X)), fail` leaves an item behind, with no
  word -- and (2) a B whose one answer holds a string runs twice, its effect made
  twice. Outside a world it opens one for each call, so there (3) the first call of
  an autoloaded builtin such as `open/3` is an unknown procedure, (4) two
  `with_output_to/2` take each other's text, (5) a failing A waits for B's
  findall/3, for ever where that has no end, and (6) no inference limit holds.
- **Both** hang where a B given up is inside a nested search, let no limit reach B,
  and lose a counter that B changes in place.
- **Which would you take?** Three of the four said E2 ("it runs B once"), one, on the
  repository's texts, M2 by a small margin. M2's test found 16 of 18 broken copies of
  its library and E2's 18. M2 left NOTDONE.md's item standing; E2 left four notes on
  strings stale and said in STATUS.md that a cost is not there which is (0.4 ms a
  world, for every program).
- **The 51 checks did not see it.** They were written before the runs from the
  prompt and the plain conjunction, and find the two equal. What a review by
  programs finds depends on who writes them.

## How it was run

- **The prompt** (`prompts/E2-and-M2.txt`) is the first round's E1's, for both.
- **The start**: Cocolog at 4242705 (3.92.4), as in the first round, from an origin
  that holds the history up to that day and nothing later.
- **A closed view for each arm** (`harness/view.sh`): the finished library is on
  Cocolog's master by now, and on the box. Each agent ran in a mount, process and
  network namespace of its own: its checkout, cicili and ZiguratIP, an empty home;
  no other checkout, no earlier session, no file of this benchmark, and no network
  but the measuring pass-through. `harness/look-inside.sh` shows what an arm sees.
  E2 saw the reasoning repository without its notes and without this folder.
- **The key** is put in by the pass-through, so no agent has it.
- **Effort low** in every call of both arms (`calls/*.jsonl`), the endpoint's own
  calls too. The endpoint ran with its defaults and an empty store.
- The arms ran one after the other on an idle box of 4 vCPU. Prices, tokens and
  time are counted as in the first round.

## Files

| path | what |
|---|---|
| summary.json | each arm's totals |
| calls/, endpoint-trace/ | a line a model call; the endpoint's own trace |
| sessions/, steps/, replies/ | the whole sessions, step by step, and the last replies |
| results/ | each arm's work, a diff against 4242705; neither is committed to Cocolog |
| checks/ | the 51 checks, the repository's checks, the speed programs, and what they printed |
| review/ | the blind review: its findings, the verdicts and the programs |
| harness/ | the pass-through, the closed view, the driver, as used |
