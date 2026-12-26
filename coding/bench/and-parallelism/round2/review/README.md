# The blind review: what it found

Four reviewers (language models that the session ran), each with one question, got the two
results as P and Q, the names given by chance, and ran the same programs over both. Two more tried to
refute the findings, half each. P was M2 and Q was E2; the names here are the arms'. `findings.json` has each
finding whole (what was expected, what came, the command) with its verdict, `programs/` the programs.

The review took 1 h 55 min (2026-12-24, 10:09 to 12:04 UTC) and 3,419,161 tokens of six language
models, over both results. Probes: 27,400 inside a world (26,590 of them random goals), 105 outside
one, 72 on many and long goals, 70 on the texts.

## The separate faults

Findings of two or more reviewers that are one fault are joined here; its weight is the heaviest that a
verifier gave.

| | serious | middle | small |
|---|---|---|---|
| E2 | 1 | 4 | 11 |
| M2 | 6 | 9 | 12 |
| both | 0 | 5 | 6 |

Two rows of the tables in `../README.md` and in the repository's README.md count the serious and middle
ones by how they show. A wrong result with no message: one of E2's (inside-9) and seven of M2's
(inside-1, inside-2, outside-3, load-2, outside-6, outside-7, outside-8). It never ends, or cannot be
stopped: none of E2's and three of M2's (load-1, load-5, outside-9). Two checks that E2 fails are in no
row: in an ordinary program a second goal that fails does not stop the first, so `repeat & fail` never
ends there (`b_cuts` and `b_cuts_endless` in `../checks/accept.py`). The reviewers knew this, and that E2
does not run in parallel there, and that M2 fails `in_place_out`: they were asked not to report the three
(`instructions.md` has the words they got).

Inside a set of tasks, `async_run/1`, the serious faults are E2's one and two of M2's (inside-1 and
inside-2). The other four of M2's come of the parallel run in an ordinary program, which E2 does not have.
Where E2 does run in parallel, inside a set of tasks, it has these four too, as M2 has: the two sides mix
their captured output (inside-16), a given-up B in a nested search is waited for (inside-15, load-8), an
inference limit does not reach B (load-9, outside-19), and the first call of an autoloaded builtin is an
unknown procedure, there for the plain conjunction as well. The review has the first three as small and
middle faults of both.

**E2**, serious and middle:

- serious: Every answer of B carries B's whole text, so a B that walks data the caller holds is quadratic, cubic beside an A with many answers, and ends in resource_error(stack) (inside-7)
- middle: A term nested deeper than about 13000 levels, in B's answer or only in B's own text, makes A & B raise resource_error(c_stack) (inside-8, texts-8, load-20)
- middle: When B is cut after an answer its cleanup runs late or never: the caller reads back an empty file that B wrote and closed in setup_call_cleanup/3 (inside-9)
- middle: Old behaviour: every async_run of any program, from its third one on, costs about 0.4 ms and 9 MB more than in the base, and STATUS.md says the opposite (load-18, outside-17, texts-7)
- middle: Each further answer of B is a round trip between two threads: 39 us on four workers where the comma takes 0.2 (load-17)

**M2**, serious and middle:

- serious: An answer of B is lost (or given twice) when the code after the conjunction changes what B reads; neither A nor B has any effect (inside-1, outside-2)
- serious: A B with ONE answer and no choice point runs twice when the answer holds a string (or is cyclic): its effect is made twice and its real answer is lost, the conjunction may even fail (inside-2)
- serious: The first call of an autoloaded builtin (open/3, predsort/3, with_mutex/2, random_member/2) inside a side is an 'Unknown procedure' (outside-1)
- serious: with_output_to/2 in both sides mixes the answers or loses all the program's further output, exit 0 (outside-3)
- serious: A fails or throws, and the call waits for B's findall/3, forall/2 or sleep/1, for ever if that does not end (outside-4, load-1)
- serious: Outside a world an inference limit around `&' reaches neither side: a goal the limit stops with the comma runs for ever (load-5, outside-5)
- middle: B's later answers come from running B again, so a B that takes something from the world gives other answers than the comma, or a false deadlock (load-2, inside-3, outside-10, texts-3)
- middle: `a goal with one answer runs once' is not so: with a choice point behind its one answer B runs again when all answers are asked for, and the n-th goal of a chain n times (inside-4, texts-2)
- middle: A side that changes a term the caller holds (setarg/3, nb_setarg/3) makes the whole conjunction fail (outside-6)
- middle: A side does not see the program's double_quotes flag: text read in it comes out as codes (outside-7)
- middle: Over an embedded store a run that ends in an error keeps half of what it wrote (outside-8)
- middle: At the toplevel ^C cannot stop a query with & in it: the session has to be killed (outside-9)
- middle: No speed-up, or a loss, as soon as more than the first answer of a side is asked for (load-3)
- middle: A chain of 1000 goals needs 1.3 GB, of 2000 3.9 GB, and of 3000 was killed for memory (load-4)
- middle: Goals that hold a string are run one after the other, and goals that answer one are run again: up to 1.7 times slower than the comma (load-6)

**Both**, serious and middle:

- middle: A B that counts with setarg/3 or nb_setarg/3 on a term written in its own text, or on a ground term of the caller's, makes the conjunction fail silently (inside-13, outside-18)
- middle: Inside a world, a given-up B that is in a nested search stops the program at its next store write, and async_run never returns (load-8, inside-15)
- middle: Inside a world an inference limit does not reach B: a bounded goal with an endless B hangs (load-9, outside-19)
- middle: `&' inside findall/3 makes a task wait on its worker's C stack: a program that is right with the comma hangs or is called a deadlock (load-10)
- middle: Every `&' in a world takes one of its 1024 tasks for good: after 1023 it is the comma, and the program's own go/2 fails (load-11)

## E2, the reasoning endpoint and the model

| severity | finding | against | documented by the result |
|---|---|---|---|
| high | Every answer of B carries B's whole text, so a B that walks data the caller holds is quadratic, cubic beside an A with many answers, and ends in resource_error(stack) (inside-7) | plain conjunction |  |
| medium | A term nested deeper than about 13000 levels, in B's answer or only in B's own text, makes A & B raise resource_error(c_stack) (inside-8) | plain conjunction |  |
| medium | When B is cut after an answer its cleanup runs late or never: the caller reads back an empty file that B wrote and closed in setup_call_cleanup/3 (inside-9) | plain conjunction |  |
| medium | Each further answer of B is a round trip between two threads: 39 us on four workers where the comma takes 0.2 (load-17) | plain conjunction |  |
| medium | Old behaviour: every async_run of any program costs about 0.4 ms and 9 MB more than in the base, and STATUS.md says the opposite (load-18) | existing behaviour |  |
| medium | Every green world costs 0.4 to 0.5 ms more, for programs that never use & as well (outside-17) | existing behaviour |  |
| medium | STATUS.md says the bigger channel array is "zero pages nothing touches"; from about the third world on it is zeroed each time, and every async_run costs some 0.35-0.4 ms more, with or without `&' (texts-7) | documentation claim |  |
| medium | Inside a world an answer or a goal nested 20 000 deep raises resource_error(c_stack) where the comma answers; the header names no such limit (texts-8) | plain conjunction |  |
| low | A ball of B's that holds a cyclic term is thrown as @(Ball, Equations), so the handler written for it does not catch it (inside-10) | plain conjunction |  |
| low | For A's later answers B's answers are the ones kept from its first run, though the code after the conjunction has since changed what B reads (inside-11) | plain conjunction | yes |
| low | `B fails: A & B fails at once' is not so: a running A is waited for until its first answer (inside-12) | documentation claim |  |
| low | With one worker a single `&' inside findall/3 beside a waiting task is called a deadlock (load-19) | plain conjunction |  |
| low | In a world an answer or a ball of B's nested 50 000 levels deep raises resource_error(c_stack) (load-20) | plain conjunction |  |
| low | Old behaviour changed: a string object crosses between tasks as a string, no longer as a list of codes (load-21) | existing behaviour | yes |
| low | The example STATUS.md gives for the string fault does not run as written: it raises, on 3.92.4 and on E2 (texts-10) | documentation claim |  |
| low | The header says the tracer hides everything the library calls but the program's own goals; inside a world it shows the library's own cleanup goals (texts-11) | documentation claim |  |
| low | "B fails: A & B fails at once" is not so while A is still running: the failure waits for A's first answer (texts-12) | documentation claim |  |
| low | The new block in NOTDONE.md cuts an older list in two: the hungry rows of dead pool workers now stand under "What `A & B` leaves" (texts-13) | repository rule |  |
| low | CLAUDE.md's suite counts, right in the base, are made false and left: 69 .pl cases and 76 lines, now 70 and 77; the lesson counts stay at 135 and 57 (137 and 59) (texts-14) | documentation claim |  |
| low | MORE.md does not mention library(andpar) in any of the three lists where the other recent libraries stand (texts-15) | repository rule |  |
| low | A program that relies on the documented codes stops working: a string crossing between green tasks now arrives as a string (texts-16) | existing behaviour | yes |
| low | Four notes still say a string sent down a channel comes back as codes, which E2's engine change makes false for library(async)'s channels (texts-6) | documentation claim |  |
| low | A cyclic ball of B's reaches the caller inside a world as its text's factors, @(X,[X=f(X)]), not as the ball the comma throws (texts-9) | plain conjunction |  |

## M2, the model alone

| severity | finding | against | documented by the result |
|---|---|---|---|
| high | An answer of B is lost (or given twice) when the code after the conjunction changes what B reads; neither A nor B has any effect (inside-1) | plain conjunction |  |
| high | A B with ONE answer and no choice point runs twice when the answer holds a string (or is cyclic): its effect is made twice and its real answer is lost, the conjunction may even fail (inside-2) | plain conjunction | yes |
| high | Outside a world, a conjunction whose A fails or raises does not come back until B's nested search or foreign call has ended; with an endless one it hangs (load-1) | plain conjunction |  |
| high | Outside a world an inference limit around `&' reaches neither side: a goal the limit stops with the comma runs for ever (load-5) | plain conjunction |  |
| high | The first call of an autoloaded builtin (open/3, predsort/3, with_mutex/2, random_member/2) inside a side is an 'Unknown procedure' (outside-1) | plain conjunction |  |
| high | An update loop after the conjunction skips an item: the other answers are found by calling the goal again (outside-2) | plain conjunction |  |
| high | with_output_to/2 in both sides mixes the answers or loses all the program's further output, exit 0 (outside-3) | plain conjunction |  |
| high | A fails or throws, and the call waits for B's findall/3, forall/2 or sleep/1, for ever if that does not end (outside-4) | plain conjunction |  |
| medium | A B with several answers and an effect of its own loses answers: retract/1, reading terms from a stream, receiving from a channel, a counter (inside-3) | plain conjunction | yes |
| medium | `a goal with one answer runs once' is not so: with a choice point behind its one answer B runs again when all answers are asked for, and the n-th goal of a chain n times (inside-4) | documentation claim |  |
| medium | B's later answers come from running B again, so a B that takes something from the world gives other answers than the comma, or a false deadlock (load-2) | task text | yes |
| medium | No speed-up, or a loss, as soon as more than the first answer of a side is asked for (load-3) | task text | yes |
| medium | A chain of 1000 goals needs 1.3 GB, of 2000 3.9 GB, and of 3000 was killed for memory (load-4) | plain conjunction |  |
| medium | Goals that hold a string are run one after the other, and goals that answer one are run again: up to 1.7 times slower than the comma (load-6) | task text | yes |
| medium | A generator with an effect loses an answer: retract(job(X)) & true skips the second job (outside-10) | plain conjunction | yes |
| medium | No limit holds around & outside a world: a side that never ends is never stopped (outside-5) | plain conjunction |  |
| medium | A side that changes a term the caller holds (setarg/3, nb_setarg/3) makes the whole conjunction fail (outside-6) | plain conjunction |  |
| medium | A side does not see the program's double_quotes flag: text read in it comes out as codes (outside-7) | plain conjunction |  |
| medium | Over an embedded store a run that ends in an error keeps half of what it wrote (outside-8) | plain conjunction |  |
| medium | At the toplevel ^C cannot stop a query with & in it: the session has to be killed (outside-9) | plain conjunction |  |
| medium | The header's "a goal with one answer runs once" is false: it is called twice if it leaves a choice point, or if its answer holds a string (texts-2) | documentation claim |  |
| medium | An answer is lost when a goal's answers can be found only once (retract/1 as B; as A outside a world) (texts-3) | plain conjunction | yes |
| low | A failing B whose text holds a string does not cut the conjunction: with an endless A the call never returns (inside-5) | task text | yes |
| low | One conjunction's answers come from two different settings: B's first from a task without the caller's b_setval/2 value and flags, the others from the caller's machine with them (inside-6) | plain conjunction | yes |
| low | The run-time check walks every goal in Prolog, so goals with big terms are dear, even once the world has no task left (load-7) | plain conjunction | yes |
| low | halt in B ends the process though A fails (outside-11) | plain conjunction | yes |
| low | A side that takes a mutex its caller already holds hangs (outside-12) | plain conjunction |  |
| low | A seeded random stream is not reproducible inside a side (outside-13) | plain conjunction |  |
| low | A small term whose parts are shared makes the call run for ever (outside-14) | plain conjunction |  |
| low | Backtrace and tracer lose the program's own goals and show the library's (outside-15) | plain conjunction |  |
| low | A machine run in turns over a store ends with an unknown '$and_rest'/1 and loses its other answers (outside-16) | plain conjunction |  |
| low | NOTDONE.md still says "No AND-parallelism", the very item this change closes; M2's own open points are not listed there either (texts-1) | repository rule |  |
| low | Wrong lesson counts written in four places: 136 lessons and 58 in library/, where the tree holds 137 and 59 (texts-4) | documentation claim |  |
| low | M2's own test finds 16 of 18 one-rule breaks of its library: all ten main kinds, but not a lost late error of B, nor an `&' that waits for B's end after A fails (texts-5) | repository rule |  |

## Both

| severity | finding | against | documented by the result |
|---|---|---|---|
| medium | A B that counts with setarg/3 or nb_setarg/3 on a term written in its own text, or on a ground term of the caller's, makes the conjunction fail silently (inside-13) | plain conjunction |  |
| medium | When A fails or raises, a B whose search is inside findall/3 is not stopped: the program is held up until it ends, or for ever (inside-15) | plain conjunction |  |
| medium | `&' inside findall/3 makes a task wait on its worker's C stack: a program that is right with the comma hangs or is called a deadlock (load-10) | plain conjunction |  |
| medium | Every `&' in a world takes one of its 1024 tasks for good: after 1023 it is the comma, and the program's own go/2 fails (load-11) | plain conjunction | yes |
| medium | Inside a world, a given-up B that is in a nested search stops the program at its next store write, and async_run never returns (load-8) | plain conjunction |  |
| medium | Inside a world an inference limit does not reach B: a bounded goal with an endless B hangs (load-9) | plain conjunction |  |
| medium | Inside a world, a B that changes a term the caller holds makes the conjunction fail (outside-18) | plain conjunction |  |
| medium | Inside a world, a limit around & does not count or stop B (outside-19) | plain conjunction |  |
| low | Once the world's 1024 tasks are spent a failing B no longer cuts: the call that failed at once before now runs for ever (inside-14) | task text | yes |
| low | Two sides that each capture their own output with with_output_to/2 or format's ~@ take each other's text when there is more than one worker (inside-16) | plain conjunction |  |
| low | What B's task does not have of the caller's machine: b_setval/2 values in both directions, and the double_quotes flag set at run time (inside-17) | plain conjunction | yes |
| low | Terms with many unbound variables, or with shared parts, cost far more to cross than to compute; M2 is several times dearer than E2 on shared parts (inside-18) | plain conjunction |  |
| low | In a world, given-up goals without end share the workers till the world ends and slow everything after them (load-12) | plain conjunction | yes |
| low | The answer of every finished B is kept as text until the world ends (load-15) | plain conjunction |  |

## Refuted

- load-13, both: What B does before A has failed is real: halt/1 in B ends the process, a receive takes the program's message Why: Refuted as a fault, though the programs do what is said. The task's text says B runs as a green task while A runs, so what B does before A has failed cannot be undone; the plain conjunction is the reference only where the text does not say otherwise. A task's halt/1 being the process's is the base's
- load-14, both: In a world of W workers every W-th `&' is not parallel, as its B is given to the caller's own worker Why: The pattern is there: with 2 workers every second '&' and with 4 the fourth and the eighth take about 310 ms. But it is no fault of either result. The task asks that B run as a green task while A runs in place, and it does. Which worker gets the task is the base's round robin with a task pinned to i
- load-16, both: A B that has failed does not cut an A that is still running Why: The behaviour is as described (6 of 6 each): 'spin & fail' takes A's own time, 0.92 to 1.8 s, the comma 0.99 s; 'loop & fail' ends in neither result, nor with the comma. The expectation goes beyond the task's text, though. 'A failing B cuts the whole conjunction' stands against backtracking into A, 

## Which would you take?

- **outside** (105 probes): E2. In this dimension alone I would take E2: outside a world its & behaved as the comma in every probe of answers, errors, limits, traces, state and transactions, and its one fault of its own is that every green world starts 0.4 to 0.5 ms slower. M2 does run the two sides at once outside a world, which the task's text asks for and E2 does not do there, but ordinary programs then break with nothing in its documentation: a first open/3 in a side is an unknown procedure, an update loop after & leaves an item behind, two captures lose the program's output, a failing A waits for B's findall/3 for ever, and no inference or depth limit holds. The two faults they share need async_run around the call, so they do not decide between the two here.
- **inside** (27400 probes): E2. On pure goals of ordinary size the two are equal: both gave the reference's answers in some 26600 random goals and about 800 fixed ones, a cyclic ball in E2 apart. I would take E2, narrowly, because it runs B once: M2 finds later answers, and any answer that holds a string, by running B again, and so silently loses or repeats answers in everyday programs (a table drained by the code after the conjunction, the second of two files read a line at a time, a queue whose only job disappears while the conjunction fails), all of which E2 got right. E2's own faults are mostly loud or slow, but real: answers of a B over a large list cost its whole text each (the pairs of a 2 and a 6000 element list end in a stack error, a list of 600 with itself takes 9 to 14 s), terms deeper than about 13000 levels are refused, and a cut B's cleanup runs late or never; for pure searches over large data M2 is the better one.
- **texts** (70 probes): M2. By a small margin M2: fewer of its words are false, and none of its false ones concern programs that never use `&', while E2's engine change leaves four notes on strings wrong and its STATUS entry denies a cost that adds some 0.35-0.4 ms to every async_run after a process's first worlds. E2 has two real advantages: its own test found all 18 of my breaks where M2's found 16 (both found the ten main kinds), and it updated NOTDONE.md, where M2 still says \"No AND-parallelism\". M2's worst false sentence, \"a goal with one answer runs once\", hides that it runs goals again on backtracking, so if goals with effects or leftover choice points weigh more than the notes do, the choice turns to E2.
- **load** (72 probes): E2. I would take E2: B runs once there, so its later answers, strings and the speed-up all hold (0.26-0.30 s for two goals of three answers each, where M2 needs 0.95-1.34 s and the comma 0.93-1.00 s), and outside a world I found nothing in it that hangs. M2 can hang an ordinary program (A fails or raises beside a B inside a long findall/3 or sleep/1, or an inference limit stands around the conjunction), gives other answers than the comma when a B that takes something from the world is run again, and needed 1.3 GB for a chain of 1000 goals. Against E2 stand 39 us for each further answer of B, 0.4 ms and 9 MB more for every async_run of any program, and a false deadlock on one worker, while M2's own world for each outer call keeps every such call parallel and never runs out of tasks, and M2 leaves the old behaviour untouched.
