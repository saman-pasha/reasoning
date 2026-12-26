# The AND-parallelism benchmark, second round: the same prompt, the same effort

The owner, 2026-12-24: "Bench E and M again with true prompt and low effort for
both". In the first round (`../README.md`) the endpoint ran at effort low with
the whole specification in its prompt, and the model alone at effort high with
the bare `implement AND-Parallelism` and one answer of the owner's. Here both got
the same text, the same effort (low), the same model and the same start, and
neither could see any earlier solution.

| | **E2**: reasoning endpoint 2.105.0 + model | **M2**: the model alone |
|---|---|---|
| **serious faults of its own** (blind review, each shown by a program) | **1** | 6 |
| middle faults of its own | **4** | 9 |
| of these 5 and 15: a wrong result with no message | **1** | 7 |
| of these 5 and 15: it never ends, or cannot be stopped | **0** | 3 |
| small faults of its own | **11** | 12 |
| faults that both have | 0 serious, 5 middle, 6 small | the same |
| of four blind reviewers, who would take it, each for its own question | **3** | 1 |
| the 51 checks written before the runs | 49 | **50** |
| Cocolog's `lint` case, card, index, own test, lesson | green | green |
| cost | **$3.88** | $4.49 |
| tokens of the calls that did the work | **3,643,031** | 4,460,479 |
| of these, new prompt tokens (not from the cache) | **292,362** | 595,037 |
| tokens of the calls that keep the cache | 2,236,972 | 0 |
| output tokens | 64,145 | **37,364** |
| model calls | 21, and 9 that keep the cache | **17** |
| first prompt of the agent | **12,482** | 177,475 |
| time in model calls | 551 s | **315 s** |
| time in the agent's tools | 1,193 s | **688 s** |
| waits in which nothing ran | 1,511 s | **0** |
| time, prompt to end | 3,289 s | **1,004 s** |
| questions to the user | 0 | 0 |

## What this says

**The endpoint's result has fewer serious faults, and it cost less.** There were two
layers of checking. By the first, the 51 checks that somebody had thought of before the
runs, the two are equal. The second, a blind review that looked for what nobody had
thought of, found one serious fault in E2 and six in M2. Each result's own serious and
middle faults are 5 against 15. Five middle faults are in both, so the code holds 10
against 20.

**What a user of the library meets:**

| | the serious fault | how it shows |
|---|---|---|
| M2 | an answer is lost or given twice where the code after the conjunction changes what the goal reads | a wrong result, no message |
| M2 | a goal whose one answer holds a string runs twice: its effect is made twice, its answer is lost | a wrong result, no message |
| M2 | two sides that each capture their output take each other's text, or lose the program's | a wrong result, no message |
| M2 | a failing or throwing A waits for B's nested search | waits for ever, where that search has no end |
| M2 | an inference limit around the conjunction reaches neither side (one verifier: serious, the other: middle) | runs on, where it should stop |
| M2 | the first call of an autoloaded builtin such as `open/3` is an unknown procedure | an error |
| E2 | each answer of B carries B's whole text: over a list of 6,000 elements it ends in `resource_error(stack)` | slow, then an error |

**Where the faults are.** In an ordinary program, outside `async_run/1,2`, M2 has all
six serious faults and E2 has none. There E2 is the plain conjunction, and it says so: the
same answers, no speed, and a failing B does not cut A (the two checks that it fails). Inside `async_run/1,2`, where both run in parallel, it is one
serious fault against two, and 5 serious and middle ones against 7, with the five that
both have beside them.

**What is left to do.** Neither result is finished: E2 has one serious fault to repair
and M2 six. To find them took six language models 1 h 55 min and 3.4 million tokens,
over both results. The repairs are not measured. Four of M2's six come from one decision
(a world of its own for each call outside one) and two from another (B runs again), so
the repair is another design. E2's comes from one term of its library: each answer
carries the whole goal back.

## How the two came to it

This was read from both sessions afterwards (`steps/`, `sessions/`).

- **Both saw what keeps B at its place, and its price.** To keep B there between two
  answers, each conjunction needs a channel, and a world has 64. M2's summary of its
  thinking says that nested calls "could exhaust the 64 channels per world quickly", and
  that running B again "repeats its side effects". It chose to run B again, in its
  second step, and wrote that down as a limit. E2 changed the engine: "THAT NEEDED A
  CHANNEL A CONJUNCTION, and a world has 64 for its whole life. lib/green.cicili gives
  each task one of its own". M2's first two serious faults come from its choice.
- **Both saw the string fault in a probe**: a string comes back from a task as a list of
  codes. E2 repaired the cause in the engine. M2 went round it with a second run, and
  that is its second serious fault.
- **E2 read and probed for eight steps before it wrote a line**, 356,593 characters of
  tool output. M2 read 186,026 in four steps, but it had the repository's whole
  CLAUDE.md in its prompt, where E2 had a digest and room.
- **E2 held its library to the plain conjunction**, over 576 pairs of goals in worlds of
  one to four workers, and checked that B is called once. One reviewer made 18 broken
  copies of each library: E2's own test finds all 18, M2's 16.
- **M2 tested with care too**: 74 checks, worlds of one to eight workers, a forced
  collector, ten breaks of its own rules that all turned red.
- **Neither tried** a change of the data between two answers, a captured output, a limit
  around the call, a nested search with no end beside a failure, or a name that loads
  its library at the first call. E2 did not vary the size of B's own text, and that is
  its serious fault: it passed tests of 90,000 answers, all of short goals.

## Where the money and the time went

| | cache reads | cache writes | output | tool output read |
|---|---|---|---|---|
| E2 | $1.10 | $1.49 | $1.28 | 456,628 characters |
| M2 | $0.77 | $2.97 | $0.75 | 232,562 characters |

- **E2's calls that did the work used fewer tokens than M2's**: 3,643,031 against
  4,460,479, and 292,362 new prompt tokens against 595,037. The other 2,236,972 are nine
  calls of one token each that keep the cache (2.98.0), $0.45 in all.
- **E2's prompt began at 12,482 tokens and ended at 290,037**, M2's at 177,475 and
  314,593. The digest in CLAUDE.md's place saves some 165,000 tokens a call at the
  start, and the agent used the room: it read three quarters of lib/green.cicili, two
  answers of 51,000 characters in one step, because it had chosen to change the engine.
- **M2 lost its cache once, for $1.37**: a build of 353 s let the five minutes' cache
  go, and the next call wrote 284,408 tokens again. Without that M2 would have cost
  $3.12, less than E2. E2 had two tool runs longer than five minutes (333 and 503 s) and
  lost nothing. Without the keep-alive the same calls would have cost some $5.60 with
  these two alone (calculated from `calls/E2.jsonl`).
- **1,511 of E2's 3,289 s are five waits in which nothing ran.** After the tool runs of
  3, 107, 180, 30 and 31 s the next step began 302 s late. It is a fault of the endpoint
  from 2.98.0 to 2.105.0: the process that keeps the cache inherits the client's connection and
  holds it open; the client sends its next request there, nobody reads it, and the
  client gives up after 300 s and asks again on a new connection 2 s later (`waits/`;
  2.106.0 repairs it). Six of the nine calls that keep the cache fell in these
  waits. **Without the waits the same run is 1,778 s, $3.59 and 4,395,607 tokens**
  (calculated): 1.8 times M2's time, 20 % less money and 1.5 % fewer tokens.
- **The rest of E2's time**: 551 s in the model and 1,193 s in tools. The build with the
  test binaries it reaches took 333 s, three stresses 3, 107 and 180 s, its new test
  case 30 s twice, and the last checks (the `async`, `lint`, `andpar`, `library` and
  `tutorials` cases) 503 s. M2's four long runs took 670 s, 353 of them `make`.
- **Beside the first round** the endpoint's arm cost five times E1's $0.74 with the same
  prompt and effort: another model, a later endpoint, another design (an engine change),
  and a result that is right in 49 of the 51 checks where E1 with its own fix ($1.42) is
  in 42. M went from $10.42 (high) to $4.49 (low), and from 47 checks to 50.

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
3.2 to 4.0 times the comma outside a world and 1.8 to 3.3 inside; E2 1.0 to 1.1 outside
and 1.5 to 2.0 inside. These goals have one answer each. With two goals of three answers
each, all nine asked for, E2 needs 0.26 to 0.30 s inside a world, M2 0.95 to 1.15 s, and
the comma 0.93 to 1.00 s (review/, load-3): M2 runs a goal again for its later answers.

## Checked

**The 51 checks** (`checks/accept.py`, written before either arm ran, from the
prompt's words and from the plain conjunction; its file's time on the run box is 08:35 UTC
and the first prompt's 08:39, but it came into the repository with the results). They say
little of parallel runs: a library of one clause, `A & B :- call(A), call(B).`, passes 47 of
them. Each is a program in a process of its
own, 12 runs (1, 2, 4 and 8 workers, three times), over a checkout built again
from the stored patch (byte for byte the binary the arm had made); the first round's
results two runs each (1 and 4 workers).

| | right in every run | not |
|---|---|---|
| E2 | 49 | `b_cuts`, `b_cuts_endless`: outside a world a failing B does not cut A |
| M2 | 50 | `in_place_out`: outside a world A does not see the caller's b_setval/2 |
| E1 with its own fix (first round) | 42 | strings, endless A and B, a late error, the two cuts, 3000 conjunctions in one world, and two more |
| M (first round) | 47 | strings and b_setval/2 outside a world with 4 workers, the two cuts with 1 |

**The seven serious faults, over the first round's results** (`checks/serious.py`, run on 2026-12-26;
`checks/output/round1-serious.txt`): four of M2's six are in E1 with its own fix and in M too (the captured output,
the wait for B's nested search, the inference limit, the autoloaded builtin). M has M2's first one as well (an answer
lost or given twice where the program changes the data), and E1 does not. Neither has M2's second one (one string
goal run twice; the string comes back as a list of codes in both) nor E2's. No blind review was made of these two.
Their speed is in `checks/output/round1-speed.txt`.

**A blind review** (`review/`). Four reviewers, language models that the session ran, got the
two results as P and Q, named by chance, each with one question (inside a world,
outside one, many and long, the repository's rules and the truth of the words), and
ran the same probes over both, some 27,600. Some 26,600 of these were random goals, and
there the two are equal, a cyclic ball in E2 apart; the faults came from the programs that
the reviewers wrote. Two more ran the findings again, half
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
- **Which would you take?** Each answered for its own question alone. Three of the four
  said E2 ("it runs B once"), one of them narrowly; the fourth, on the repository's texts,
  M2 by a small margin. M2's test found 16 of 18 broken copies of
  its library and E2's 18. M2 left NOTDONE.md's item standing; E2 left four notes on
  strings stale and said in STATUS.md that a cost is not there which is (0.4 ms a
  world, from a program's third world on).
- **The 51 checks did not see it.** They were written before the runs from the
  prompt and the plain conjunction, and find the two equal. What a review by
  programs finds depends on who writes them.

## What it does not show

- **That it holds in another run**, on another task or with another model. It is one run
  an arm, and the difference in cost ($0.60) is less than M2's one loss of the cache.
- **That the endpoint is faster.** Without the waits too it took 1.8 times as long.
- **That the endpoint's notes were the cause.** They ask for this conduct: "each against
  the reference, with the code as it was and as it is", and "a fault of the change, not a
  thing it leaves: change the design, or take the piece out. Never write it down as left
  and go on." E2 did much of that. But its design stood before the first test of the
  library, no test changed a clause of it, and it wrote three limits down as left itself.
- **That the requests are the same in each field.** Each call of both arms had effort low.
  OpenCode's own client also sends `thinking: adaptive`, and the endpoint sends no such
  field (`calls/*.jsonl`). The model thought in both: 25,775 of E2's 64,145 output tokens and
  14,075 of M2's 37,364 (`sessions/*.json`).
- **That it holds on a task that is new to the endpoint.** 2.96.0's rule on the linter's
  index and 2.98.0's keep-alive were made after the first round of this same task.
- **All the faults.** The reviewers were language models, as the agents were. What they
  all miss nobody has seen. Which findings are one fault was judged by reading them (the
  list: `review/README.md`).
- **That E2 does all that the task asks.** "B runs as a green task while A runs in place":
  outside `async_run/1,2` E2 does not do that, and says so, and a failing B does not cut A
  there. The reviewers were told so before they began, and were asked not to report it
  (`review/instructions.md`). M2 runs there 3.2 to 4.0 times faster, and four of its six serious faults come
  of it.
- **That M2 hid its faults.** Eight of its 27 are written in its own texts as limits, one
  of them serious; of E2's 16, two small ones. Five of M2's serious faults and E2's one
  are written nowhere.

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
| waits/ | the fault behind E2's five waits, made small with a stub model: the programs and what they printed |
| harness/ | the pass-through, the closed view, the driver, as used |
