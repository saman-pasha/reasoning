# bugyguard three-language goal evidence (AMD backend)

Server-side runs of the E-vs-M task bank with bugyguard's prompt workflow,
model `deepseek-v41-flash-1214` (low effort), targets `cocolog,python,c`.

Each E task asks the model for facts only; the reasoning rules build the IR
and write Cocolog, Python and C. The external benchmark harness drivers are not
in this repository (they stood at `/root/work/cocolog-bench/bugyguard-goals/`).
They generate independent external harnesses for scalar, string and list(int)
tasks and run them through `test_cmd`, so every function task is checked
externally in all three languages.

`FINAL.md` beside this file says what the runs' own records show for each
number: some rows were set to `pass` after the runs.

## phase1b — easy + medium (14 tasks)

- 14/14 tasks passed
- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 46,046 prompt tokens, 50,017 completion tokens,
  747.17 s

## phase2 — hard + expert (14 tasks, final)

All 14 hard+expert function tasks passed after the fixes below (the flags of eight
string and list tasks were set after a harness or a bank test was repaired:
`FINAL.md`, note 1):

- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 51,129 prompt tokens, 67,779 completion tokens,
  1,498.3 s (some tasks used fact repairs)

The `phase2b` rerun separately records the three remaining tasks
(`count_primes`, `second_largest`, `merge_sorted`):

- `count_primes` passed on retry (76/76 cases in all languages; its first
  model helper `is_prime` timed out at edge 2147483647).
- `second_largest`: fixed the task bank test that used `-9223372036854775808`
  outside the prompt's declared element range `[-1000000000, 1000000000]`;
  the replacement case uses `-1000000000`.
- `merge_sorted`: fixed the C external harness call to `PG_leq` for list
  element types (`t` is the element type string, not prefixed with `l`).
- The external harness driver now supports nested `list(...)` signatures, string/list C and
  Cocolog harnesses, and `INT64_MIN`/`INT64_MAX` C literals.

Together the function bank is **28/28** for Cocolog, Python and C in the rows, with
independent external harnesses for all three languages. 27 of the 28 tasks have a
passing run of their own. `second_largest` was set to pass after its bank test was
repaired, and the log of that re-test is not in this repository (`FINAL.md`,
note 1). The 2 master
class-API tasks (`btree_master`, `mvcc_acid`) remain outside the function
charter/derive path.

## E vs M — all 28 function tasks, three languages

M baseline: one direct model call per (task, language), same AMD model/effort.
The C harness bugs found while auditing M (hex-escape greediness, missing list
initializer commas) were fixed, and stored M C sources were re-tested; final M
numbers below are after those harness fixes. The baseline driver and comparison
script stood in `/root/work/cocolog-bench/bugyguard-goals/` with the other
benchmark harnesses and are not in this repository.

| arm | Python | C | Cocolog |
|---|---|---|---|
| E (model facts only; reasoning writes all 3 targets per task) | 28/28 | 28/28 | 28/28 |
| M (model-only, one call per language) | 28/28 | 27/28 | 3/28 |

NO FAIR COMPARISON of the arms. One task of arm E, `count_primes`, passed in a
second run after it had failed; arm M had one call for each cell, and two of its
failed Cocolog cells got no answer at all. `double` and `max_of_two` stood with
their definitions in arm E's prompt (`git show b08e1134:coding/plan/derive.pl`).
The tests were those of bank version 1; results of version 1 cannot be compared
with results of version 2 (3.1.0, `coding/workflow/README.md`).

**The Cocolog column is not like for like.** No Cocolog prompt of arm M says that
Cocolog is a Prolog (`m-all/summary.json`). Each reply had at most 8192 tokens
in both arms. Arm E asked first with 4096 and, for a reply cut there, once more
with 8192: nine second requests in seven tasks (`fibonacci`, `is_prime` twice,
`power`, `caesar`, `merge_sorted`, `second_largest` twice, `smallest_divisor`),
so E's 32 calls are questions, and its requests are 41. Arm M asked once with
8192 and had no second try: its 84 calls are requests. 11 of M's 25 failed
Cocolog cells are replies cut at 8192 tokens, with no code in them (`caesar`,
`collatz_steps`, `count_bits`, `count_primes`, `count_vowels`, `is_palindrome`,
`merge_sorted`, `reverse_string`, `smallest_divisor`, `triangle_kind`,
`word_count`); 2 more are calls that timed out (`fibonacci`, `is_positive`); 12
are programs that failed their tests. These 11 cells were not run again.
`bench_plan_m.pl`, the M runner for the plan tasks, asks through the same library
as E.

- E: 32 calls, 97,175 prompt + 117,796 completion tokens, 2,296.3 s wall (without
  the first, failed run of `count_primes`)
- M: 84 calls, 8,887 prompt + 191,744 completion tokens, 4,642.7 s wall (1,200 s
  of it are the two calls that timed out)
- E total tokens 214,971 vs M 200,631 (E ~7% more tokens on this function
  bank because its fact-sheet prompts are larger), while E finishes in about
  half the wall time and passes in all 3 languages; M fails 1 C task
  (Unicode byte-reversal of `reverse_string`) and 25/28 Cocolog cells
  (model syntax failures, empty code / output-limit exhaustion, timeouts).

## Plan-task suite — 37 tasks from coding/plan/tasks.pl

`bench_runner.pl` is the in-repository Cocolog benchmark runner: it reads
`plan_tasks.json`, generates independent Python/C/Cocolog external harnesses
in Cocolog, runs `workflow_prompt_run/3` directly, and writes
`rows.jsonl` + `summary.json` under `runs/TAG` in `coding/workflow/`. Smoke-tested on
`gcd`: pass, external Python/C/Cocolog PASS (commit history has the runner).
Each task is a row: one whose run raised or failed is a row that failed. A task
that failed after a call to the model failed is run again after the library's
rest of 300 s, three times in all; after that its row has `model_error` and is
left out of the pass rate. Where the model did not answer at all in these three
runs (no connection, or status 401, 403 or 404), the runner writes the rows that
it has and ends with an error. Since 3.1.0 a row has `repairs_used`, how often the
model corrected its facts after it had seen its failed test (`--test-repairs`, 2),
and the summary says how many tasks passed only then. The rows of the runs below
do not say it.

`plan-all` run over all 37 plan tasks (plan prompts without evm ranges). By its
own log (`plan-all/run.log`) 24 of 37 passed. The next lines are the state after
the reruns `coco-retry` (the Cocolog overflow harness), `plan-retry-tokens` and
`plan-slow-retry`:

- 33/37 fully passed; internal execution in all three languages 34/37
- external: Python 33/37, C 33/37, Cocolog 33/37
- `plan-slow-retry` (8192-token budget, 1800 s cap) added `merge_sorted`,
  `second_largest`, `stable_sort`, `transpose`; only `btree_levels` still
  failed (model no text at 24,576 completion tokens)
- `plan-retry-tokens` (8192-token budget) added `isqrt` and `binomial`;
  `is_prime` still wrong formula, `compound` still ambiguous rate units,
  `calculate` still model no-text
- model usage: 44 calls, 147,708 prompt + 205,928 completion tokens,
  4,348 s model time
- failures fall into:
  - slow/unbounded definitions timing out at the 900 s task cap
    (`btree_levels`, `merge_sorted`, `second_largest`, `stable_sort`,
    `transpose`)
  - model replies cut/absent with limits of 4,096 tokens (`is_prime`,
    `binomial`, `isqrt`, `calculate`)
  - model wrong formula (`compound`)
  - Cocolog arithmetic overflow comes as `evaluation_error(int_overflow)` in
    old generated harness checks for `factorial`, `power`, `reverse_digits`
    (fixed in `bench_runner.pl` to accept both `program_error` and
    `evaluation_error` names)


### Final plan-task result (after higher-budget retry)

- 37/37 in the rows of `plan-all/summary.json`, Python/C/Cocolog internal and
  external. **34 of the 37 have a run log that says pass**, with at most three runs
  of a task and reply limits from 4,096 to 32,000 tokens. `factorial`, `power` and
  `reverse_digits` were set to pass after the harness was repaired:
  `coco-retry/run.log` says 1 of 4 (`FINAL.md`, note 3).
- `plan-final-retry` (16,384 initial / 32,000 retry token budget) passed
  `btree_levels` and `calculate`, which had got no text from the model before, and
  `compound` and `is_prime`, whose programs had given wrong results
  (`plan-retry-tokens/run.log`); all external harnesses PASS.
- Final accepted rows and tokens are in `plan-all/summary.json`; retry
  attempt logs are preserved under `coco-retry/`, `plan-retry-tokens/`,
  `plan-slow-retry/`, `plan-final-retry/`.

## Master class-API tasks — class-kernel library path

`coding/workflow/class_kernel.pl` (`bugyguard_class.pl -- --action run`) is the
class-contract path. It carries two stored Python class libraries that are adapted
from the bank's reference solutions (`FINAL.md`, note 4), from
`coding/workflow/class_libraries/`:

- `BTree` -> `class_libraries/btree.py`
- `MVCCStore` -> `class_libraries/mvcc.py`

`master-all` result: **2/2 master tasks passed**, model calls 0:

- `btree_master`: 30/30 tests PASS, PASS=pass, exit 0
- `mvcc_acid`: 45/45 tests PASS, PASS=pass, exit 0 (bank version 1; 48/48 with
  version 2)

The 2/2 says that the stored files pass the bank's tests. It is no result of the
reasoning or of arm E.

Scope: this closes the Python class-contract gap for the two master tasks via
carried class libraries. The C and Cocolog backends of the same two classes are in
`coding/workflow/class_libraries_c/` and `coding/workflow/class_libraries_cocolog/`
(record in `class-backends/`: 6/6 rows). Arbitrary class synthesis remains open.

## Goal A repository-level blind-review harness

`coding/workflow/goals-amd/goal_a/` implements the repeated repository benchmark:
Cocolog `runner.pl` + `run.sh`, two synthetic git repos (`winstats_running_max`
bug fix, `textops_join_words` feature), E `repo_task` facts-only arm, M
model-only arm, hidden/public tests, a review that hides the arm's label, with
reproduction verification.
`goal_a/evidence/full3x2/`: 12/12 rows pass, 12/12 reviews parsed (0 findings; the
prompts of the 6 reviews of arm E named the tool that wrote the code, so these
were not blind: `goal_a/README.md`);
`goal_a/evidence/verification-probe/` confirms a serious baseline `running_max` bug.
E cost/time was higher than M on these small tasks (honest Goal A limitation).

## Generic class-sheet synthesis

`coding/workflow/class_synth.pl` + CLI `bugyguard_class_synth.pl` generate
classes in Python/C/Cocolog from a model/supplied class sheet.
Evidence `goals-amd/class-synth/`: supplied prototype 6 classes, 24 methods,
56/56 cases in all 3 languages cross-agree; live-model Counter 7/7 all 3
(1 call); self-test 30 ok (the self-test is `test/bugyguard/class_synth.pl` now,
with the class kernel, the class libraries and the backend runner). Limits
documented (no loops/recursion/nested
objects/inheritance; BTree/MVCC remain on carried class libraries).

## Autonomous foundation evidence

`AUTONOMOUS.md` is the staged plan and status log. `goals-amd/autonomous/`
contains a bounded autonomous repair run on the in-repo small translator test
field: 2 open items / 4 programs, 4/4 faults mended, model calls 0, repository
`sh test/run.sh` passed 3/3, implementation commit
`10ed0098f7d8b1685a5acb5c69e7dfeb04696881`, with an explicit recorded fallback
because existing `mend_step` failed its broken-copy guard check (versioned step
not claimed). This fallback is removed since 3.1.0: a refused repair stays a tree
in the output directory. The files of this first run are in this repository's
history, commit d3a9020d. P0 verification trust, explicit discovery failure, Cocolog-native
repository intelligence and bounded existing-code transformation IR are
covered by `sh run-tests.sh workflow` (GREEN, 1,331 checks after this pass).

## Final autonomous closure update

The full versioned run (no
fallback): step 1.0.3, 4/4 faults mended, independent reference review green
`r(81,115,0,0)`, old/broken/rule/gate checks green, repository `sh test/run.sh`
passed, commit `0be6cd0952b7caa1a9c86854859888d62452bc21`, model calls 0. Its files
are in this repository's history, commit 1bb01351; `goals-amd/autonomous/evidence/`
now holds the run of two rounds, below.
P3/P4 generic modules `knowledge_loop.pl` and `counterexample.pl` plus CLIs are
covered by `sh run-tests.sh workflow` (GREEN, 1,350 ok checks).

## Autonomous P3/P4 depth update

`knowledge_loop.pl` model-asked fact acquisition + bounded source hashing +
ledger, `counterexample.pl` candidate-fact repair search + regression replay,
and bounded `repo_intel.pl` lookups are verified by `sh run-tests.sh workflow`
(GREEN, 1,354 ok checks).

## Real Cocolog test-field patch

`goals-amd/autonomous/real-cocolog/` records a temporary-clone Cocolog patch at
base `b323c42` for `normalize_space/2`: 604 added lines, 548 of them the
implementation, model calls 0,
patched binary 3.82.1 built, task differential test vs SWI-Prolog 9.0.4 green.
Caveat: general-acceptance target, not an open NOTDONE bullet at that revision.

## Parallel independent acceptance increment

Repository acceptance supports opt-in parallel checks (`acceptance_parallel:
true`) with preserved per-check logs/rc/expect checks; workflow suite GREEN,
1,359 ok checks.

## Repeated autonomous closure update

Bounded runner completes versions 1.0.3 and 1.0.4 in one run: 0 model calls,
0 fallback, both reviews green, all checks/gates green, final commit
`0aca403a1631fb0d1795761164dc3a13d76bbc05`, with per-round left-row reasons.

## Real NOTDONE task closure

The first run closes Cocolog's open `thread_create/3`
item through full loop acceptance/documentation/finalization on a constructed
compatibility base: 4 fact-only calls of a stub, 0 model-written lines, 500 insertions,
thread suite green, differential SWI-Prolog test green, local commit
`da87590345d19a281f0a216f7cb67026faf3ccb0`. Its files are in this repository's
history, commit 73c58358; `goals-amd/autonomous/real-notdone/` now holds the run of
the next section.

## Pristine real NOTDONE closure

`goals-amd/autonomous/real-notdone/` records `thread_create/3` closed on actual
upstream base `1c4418c`: 4 fact-only calls of a stub, 0 model-written lines, 517
reasoning lines, 512 insertions/9 files, thread and differential SWI-Prolog
tests green, commit `dc133a35dcf5a888ed143d058503f77db3593e4d`.

## Bounded Goal A prompt snapshots

Goal A M/review prompts are bounded to 200 files, 65,536 bytes per file and
262,144 chars total, with per-file and omitted-file truncation notes; tests and
evidence are in `goals-amd/goal_a/evidence/snapshot-bound/`.


## Local zero-provider model backend

Both Goal A and Goal B can use a loopback OpenAI-compatible model such as a
quantized Bonsai-class 9B GGUF via `coding/workflow/bugyguard_local.sh`; no
external agent/provider/key is used and provider cost is zero. The profile for a
4 GB GPU (`LOCAL_GPU_LAYERS=0`, 2.8 GB active) was measured on an MI300X, not on
such a GPU. Guide: `coding/workflow/LOCAL_MODEL.md`; evidence:
`autonomous/local-backend/`.
