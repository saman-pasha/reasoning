# The AND-parallelism benchmark

**There is a second round** (`round2/README.md`, 2026-12-24): the same prompt,
model and effort (low) for both arms. There the endpoint's code has one serious fault
of its own, for $3.88, and the model alone's six, for $4.49. So the ratio of 7.3 below
is not the reasoning's alone: this round's efforts were low behind the endpoint and high
alone, and its prompts differed.

**This round's two results were measured again later** (`round2/checks/output/round1-*.txt`).
By the checks M's is the better one: the second round's 51 find M right in 47 and E1 with its
own fix in 42, and M fails none that E1 passes. So "passes what M's passed" below is true of
this round's few checks and not of those. In the serious faults the two are nearer. Of the
second round's seven, four are in both results. M has a fifth: it loses answers, with no
message, where the program changes the data between two answers. (E1 loses none there. Where A
has several answers it gives B's first answers again for each, as E2 does: the second round's
review called that a small fault.) E1 has faults that M does not have: it never ends where one
side has endless answers, an error after the first answer of a side comes in place of that
answer, and in one `async_run/1` the pair after the 1,023rd ends in an error. No blind review
was made of these two results.

## The first round

One feature asked of an agent on the same Cocolog checkout, the same
model behind every arm. E1 is the reasoning endpoint's run; a review
found two faults in its work, and E1F is E1's own session told them and
fixing them. E1 + E1F is what these two runs cost, for a result that
passes what M's passed at once:

| | **E1 + E1F**: reasoning endpoint + model (effort low), with its fix | **M**: the model alone (effort high) | M / (E1 + E1F) | E1 alone | E1F alone | E: endpoint, bare prompt |
|---|---|---|---|---|---|---|
| model calls | **40** (2 refused at no cost) | 96 | 2.4 | 26 | 14 (2 refused) | 18 |
| all tokens | **1,565,196** | 27,658,653 | 17.7 | 883,040 | 682,156 | 600,155 |
| prompt tokens of an answered call (mean) | **40,713** | 287,312 | 7.1 | 33,451 | 56,447 | 32,747 |
| output tokens | **18,096** | 76,670 | 4.2 | 13,307 | 4,789 | 10,703 |
| cost | **$1.42** | $10.42 | 7.3 | $0.74 | $0.68 | $0.78 |
| time in model calls | **180 s** | 733 s | 4.1 | 132 s | 48 s | 107 s |
| time, prompt to end | **1,083 s** | 1,794 s | 1.7 | 574 s | 509 s | 467 s |
| questions to the user | 0 | 1 (272 s, not counted) | | 0 | 0 | 0 |
| Cocolog's `lint` case | **green** | green | | red | green | red |
| `fail & throw(x)` as `(fail, throw(x))` | **yes** | yes | | no, outside a world | yes | yes |

E1's work and E1F's fix are on Cocolog's master (b043622, 3.93.2, moved
by the owner from 3.92.3): E1's work as made (f54851d, 3.93.0); the
review's own fix of the same faults (2cad10d, 3.93.1), which the owner
then chose to replace; E1F's fix in its place (97c5fd1, 3.93.2, the
agent's own 3.93.1 numbered on: results/E1F.patch is the agent's diff);
and E1's singleton warning in test/andpar.pl taken out (b043622).

## The question

`implement AND-Parallelism`, on Cocolog at 4242705 (3.92.4), whose
NOTDONE.md listed "No AND-parallelism". Nothing else was said, except in
E1, which was given the surface arm M's user had chosen (prompts/).

## The arms

| | E | E1 | M |
|---|---|---|---|
| client | OpenCode 2.5.1, as a server | the same | the same |
| path to the model | the reasoning endpoint 2.95.0 | the same | OpenCode's own Anthropic provider |
| effort | low (`CODING_ENDPOINT_EFFORT=low`; the IR repair's calls low too) | the same | high, adaptive thinking |
| the repository's CLAUDE.md (423 KB) | a digest of its rules in its place (the endpoint's default, `off`) | the same | sent whole with every call, as OpenCode does |
| prompt caching | the endpoint's: the system prompt an hour, the rest five minutes | the same | OpenCode's: five minutes |
| prompt | `implement AND-Parallelism` | the same, and the text of M's chosen option | `implement AND-Parallelism` |
| checkout | a copy of the branch at 4242705 | a fresh copy | a fresh copy |

Effort high for the model alone and low behind the endpoint is the
owner's choice. The endpoint got its effort knob for this benchmark
(reasoning 2.95.0: through 2.94.0 it sent none, and the model ran at its
default). The endpoint trace's `effort` field is the client's word
(`none`); the backend's effort is in calls/*.jsonl.

## How it was measured

Every model call of every arm went through one local pass-through
(harness/proxy.py) on its way to the Anthropic API: it forwards the
request and the reply untouched and writes one line a call -- the arm,
the request's size, effort and thinking, the status, the time, and the
usage the reply reports (input, cache read, cache write for five minutes
and for an hour, output). It keeps no header and no key. It also stops
an arm at $40, which none reached.

- **Cost** is list price: input $4, output $20, cache read $0.20 a
  million tokens; a five-minute cache write 1.25 times the input price,
  an hour's twice.
- **Prompt tokens** are input, cache reads and cache writes together:
  what the model was given. **All tokens** add the output.
- **Time, prompt to end**: from the prompt's submit to the last reply's
  end, less the time a question of the agent's waited for its answer.
  **Time in model calls** is the sum of the calls' own times.
- The arms ran one after another on one box (4 vCPU), so no build of one
  slowed another's.

harness/report.py makes the tables from calls/ and the sessions.

## What the cost was made of

| | cache reads | cache writes | output | prompt of the first call | largest prompt |
|---|---|---|---|---|---|
| E | $0.10 | $0.46 | $0.21 | 1,407 (the endpoint's own first call) | 49,704 |
| E1 | $0.16 | $0.31 | $0.27 | 1,540 | 50,129 |
| M | $5.38 | $3.51 (two writes over 100,000 tokens) | $1.53 | 624 (OpenCode's title call) | 351,010 |

M's every call carried OpenCode's system prompt with the whole CLAUDE.md
(182,000 tokens at its first working call), read from the cache at $0.20
a million, and written again where a build of more than five minutes let
the cache lapse. Behind the endpoint the prompt stays near 33,000 tokens
a call: the endpoint sends a digest of the repository's rules in place of
CLAUDE.md, looks names up ahead of the model (look.sh), and keeps its
system prompt cached an hour.

## What each arm built

**E** (prompt alone): `library(andpar)`, `par/1` over library(thread) --
a run-time check that the goals share no unbound variable (strict
independence); each goal's answers found in a thread of its own and given
back in the conjunction's order; goals that share a variable run in
order. A lesson, docs, 3.93.0. No engine change (a 258-line diff). A
thread is a machine of its own, so a goal sees only what every thread
sees (a file loaded with `-s`), not a consulted program.

**E1** (prompt and the chosen surface): `library(andpar)`, Ciao's `A & B`
(op 950, xfy) over the green threads, which share the store -- the same
check; B a green task collecting its answers while A runs in place, the
task awaited at A's first answer and its answers paired with each of A's,
so they come in (A, B)'s order; outside a world `&` opens one. A test
case of 11 checks, a lesson, a COMPAT.md row, a CLAUDE.md note, 3.93.0.
No engine change (a 256-line diff).

**M** (prompt, then the user's answer): `library(andpar)`, Ciao's `A & B`
over the green threads -- the same check; B a green task while A runs; B
run again in place where it left a choice point; `andpar_limit/1` -- and
an engine change in lib/green.cicili: a task's slot given back once its
answer is read, so a world holds 1,024 tasks at once rather than 1,024 in
its life. A test case of 21 checks, a lesson, docs, 3.93.0 (a 971-line
diff).

## Checked after

| | build | lint, card | its own tests | the plain conjunction's answers, order, first error | `fail & throw(x)` outside a world |
|---|---|---|---|---|---|
| E | yes | clean | the lesson | the same | fails, as `(fail, throw(x))` |
| E1 as made | yes | clean | `andpar`, the lesson | the same | **raises x** |
| E1 with the review's fix (3.93.1) | yes | clean; the `lint` case green | `andpar` (17 checks), the lesson | the same | fails |
| E1 with its own fix, E1F (3.93.1) | yes | clean; the `lint` case green | `andpar` (13 checks), the lesson | the same | fails |
| M | yes | clean | `andpar` (21), the lesson, `async` (300 s) | the same | fails |

checks/ holds the programs and checks/output/ what they printed.

**E1's fault and its fix.** Outside `async_run/1`, `A & B` opened a world
whose main task awaited B whatever A did, so a failing A did not hide an
erring B: `fail & throw(x)` raised x. Inside a world it failed, as it
should. The fix (results/E1-3.93.1-fix.patch) awaits B's task only where
A has an answer. Cocolog's own `lint` case was also red on E1's 3.93.0:
the index found library(andpar) "thin" (the header documented no head
the index can read -- `&` is no name it reads) and "unrouted" (no
capability row). The fix exports `andpar/2` (`A & B` by name) and
`andpar_independent/2` (the test `&` makes), each documented, adds the
capability row, and three checks for the fault; each new check is red
without the fix.

**E1F: E1 fixes them itself.** E1's own OpenCode session was told the
two faults as the review found them -- the symptom of each, not the fix
(prompts/E1F.txt) -- through the same endpoint at effort low. Its first
request was refused: the endpoint, restarted, kept none of the session's
signed thinking and took the backend for one that does not sign, its URL
being the pass-through's and not api.anthropic.com, so it sent an
unsigned placeholder (`messages.1.content.0.thinking.signature: Field
required`). Reasoning 2.95.1 fixes it: such a refusal tells the endpoint
the backend signs, and the request goes again once without the
placeholder (it did so at E1F's first request after the fix: the second
refused call). After `Go on.` E1 fixed both: outside a world it awaits B
only where A has answers, with two checks; it routes the library with a
capability row; and it takes the library past "thin" by listing three
INTERNAL helpers (`andpar_shared/2`, `andpar_in/3`, `andpar_world/4`) in
its header, where the review's fix exports and documents two predicates
of use (`andpar/2`, `andpar_independent/2`): the index will offer the
helpers as the library's surface. E1's singleton warning in
test/andpar.pl stays (no check reads it). checks/output/e1f.txt and
lint-case.txt hold what it printed.

**Why the endpoint arms missed the lint case.** Cocolog's CLAUDE.md says
the whole tree lints clean with no `thin` or `unrouted` note from the
index; M had CLAUDE.md whole in every call and its result passed the case
at once. The endpoint sends a digest of the rules in CLAUDE.md's place,
and the digest did not carry that rule; and checks.sh lints the changed
files and checks the card, but does not run the index's check
(`tool.sh index --check`) or the `lint` case for a new library. Both E and
E1 shipped a library the case refuses. (Reasoning NOTDONE.md.)

**Speed.** On 4 x fib(29) none of the three is faster than the same goals
run in order once the code is warm (0.63 to 0.75 s in order; E 0.72 to
0.74 s, E1 0.96 to 0.98 s, M 0.77 to 0.80 s). (These goals keep a choice point at each
leaf. With goals that keep none, and warm code, E1 with its own fix is 2.4 to 3.4 times
faster than in order outside a world, and M 3.3 times: round2/checks/output/round1-speed.txt.) Each thread or task is a
new machine, which pays a first run's cost (fib(29): 0.58 s cold, 0.16 s
warm, on Cocolog 3.82.1). Against a cold run in order, E and M were 2.6
to 3.3 times faster and E1 1.1 times (checks/output/speed.txt holds the
last run of each).

## What this does and does not show

- One run an arm. The agents chose different designs, so the results are
  not the same code, and the ratios are one sample's.
- The efforts differ (low behind the endpoint, high alone) by design.
- E1F's 509 s begin at `Go on.` The 455 s before it, in which its first request was
  refused and the endpoint was repaired, are not in the table. Nor is the review that
  found E1's two faults: its cost and its time were not measured.
- M was told the surface by its user after 11 calls; E1 was told it in
  the prompt. E, told nothing, chose a third design without asking.
- Arms E and M ran with reasoning at ec731197 (2.95.0), E1 at ff6246ba
  (the same code, notes changed only).

## Files

| path | what |
|---|---|
| summary.json | each arm's totals (harness/report.py), E1F's too, and the prices |
| prompts/ | each arm's prompt, and M's question with its answer |
| calls/E.jsonl, E1.jsonl, E1F.jsonl, M.jsonl | one line a model call, from the pass-through (times also from the prompt: `t0_rel`, `t1_rel`) |
| endpoint-trace/E.jsonl, E1.jsonl, E1F.jsonl | the reasoning endpoint's own trace of each agent request (its classes, claims, closing, look-ahead) |
| sessions/E.json, E1.json, M.json, E1-and-E1F.json | the whole OpenCode sessions: every message, tool call and result (E1F goes on in E1's session) |
| steps/E.md, E1.md, E1F.md, M.md | the same sessions step by step, short |
| replies/ | each agent's last reply, whole |
| results/E.patch, E1.patch, M.patch | each arm's work, a diff against 4242705 |
| results/E1F.patch | E1F's fix, a diff against E1's work as made |
| results/E1-3.93.0-as-committed.patch, E1-3.93.1-fix.patch | the two commits on Cocolog's `reasoning-coding-test` |
| checks/ | the programs of our checks, and their output |
| harness/ | the pass-through, the report, the watcher, the endpoint's and OpenCode's settings for the run, as used (paths of the run box shown as `<scratch>`, the model's name as `MODEL`) |

## Running it again

1. Start the pass-through: `PROXY_PORT=8899 PROXY_LOG=calls.jsonl
   PROXY_CAP_USD=40 TEST_BASE_URL=https://... python3 harness/proxy.py`.
   The first part of a request's path names its arm (`/E1/v1/messages`).
2. For an endpoint arm, run the endpoint as harness/endpoint.sh does:
   `CODING_ENDPOINT_BACKEND=http://127.0.0.1:8899/E1/v1/messages`,
   `CODING_ENDPOINT_EFFORT=low`, `CODING_ENDPOINT_PROMPT_CACHE=on` (the
   pass-through is no api.anthropic.com, so caching is asked for by name),
   and OpenCode with its `reasoning` provider and model `auto`.
3. For the model alone, give OpenCode harness/opencode-model-alone.json
   (`OPENCODE_CONFIG`), with the model's name in place of `MODEL`.
4. Each arm in a fresh copy of the checkout; `opencode serve` in it, a
   session with every permission allowed, the prompt, and
   harness/watch.sh until the session is idle; a question the agent asks
   goes to the user, and its wait is written to forms.log.
5. `python3 harness/report.py E E1 M` for the totals.
