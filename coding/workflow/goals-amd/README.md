# bugyguard three-language goal evidence (AMD backend)

Server-side runs of the E-vs-M task bank with bugyguard's prompt workflow,
model `deepseek-v41-flash-1214` (low effort), targets `cocolog,python,c`.

Each E task asks the model for facts only; the reasoning rules build the IR
and write Cocolog, Python and C. The external benchmark harness drivers live outside this Cocolog repository at
`/root/work/cocolog-bench/bugyguard-goals/` and generate independent
external harnesses for scalar, string and list(int) tasks and runs them
through `test_cmd`, so every function task is checked externally in all three
languages.

## phase1b — easy + medium (14 tasks)

- 14/14 tasks passed
- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 46,046 prompt tokens, 50,017 completion tokens,
  747.17 s

## phase2 — hard + expert (14 tasks, final)

All 14 hard+expert function tasks passed after the fixes below:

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

Together the function bank is **28/28** for Cocolog, Python and C, with
independent external harnesses for all three languages. The 2 master
class-API tasks (`btree_master`, `mvcc_acid`) remain outside the function
charter/derive path.

## E vs M — all 28 function tasks, three languages

M baseline: one direct model call per (task, language), same AMD model/effort.
The C harness bugs found while auditing M (hex-escape greediness, missing list
initializer commas) were fixed, and stored M C sources were re-tested; final M
numbers below are after those harness fixes. The baseline driver and comparison script live in
`/root/work/cocolog-bench/bugyguard-goals/` with the other benchmark harnesses.

| arm | Python | C | Cocolog |
|---|---|---|---|
| E (model facts only; reasoning writes all 3 targets per task) | 28/28 | 28/28 | 28/28 |
| M (model-only, one call per language) | 28/28 | 27/28 | 3/28 |

- E: 32 calls, 97,175 prompt + 117,796 completion tokens, 2,296.3 s wall
- M: 84 calls, 8,887 prompt + 191,744 completion tokens, 4,642.7 s wall
- E total tokens 214,971 vs M 200,631 (E ~7% more tokens on this function
  bank because its fact-sheet prompts are larger), while E finishes in about
  half the wall time and is correct in all 3 languages; M fails 1 C task
  (Unicode byte-reversal of `reverse_string`) and 25/28 Cocolog cells
  (model syntax failures, empty code / output-limit exhaustion, timeouts).

## Plan-task suite — 37 tasks from coding/plan/tasks.pl

`bench_runner.pl` is the in-repository Cocolog benchmark runner: it reads
`plan_tasks.json`, generates independent Python/C/Cocolog external harnesses
in Cocolog, runs `workflow_prompt_run/3` directly, and writes
`rows.jsonl` + `summary.json`. Smoke-tested on `gcd`: pass, external
Python/C/Cocolog PASS (commit history has the runner).

`plan-all` run over all 37 plan tasks (plan prompts without evm ranges),
corrected by the `coco-retry` rerun of the Cocolog overflow harness:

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
  - model replies cut/absent with 4096-byte limits (`is_prime`, `binomial`,
    `isqrt`, `calculate`)
  - model wrong formula (`compound`)
  - Cocolog arithmetic overflow comes as `evaluation_error(int_overflow)` in
    old generated harness checks for `factorial`, `power`, `reverse_digits`
    (fixed in `bench_runner.pl` to accept both `program_error` and
    `evaluation_error` names)


### Final plan-task result (after higher-budget retry)

- **37/37 plan tasks passed**, Python/C/Cocolog internal and external 37/37
- `plan-final-retry` (16,384 initial / 32,000 retry token budget) passed
  `btree_levels`, `calculate`, `compound`, `is_prime` after earlier model
  no-text replies; all external harnesses PASS.
- Final accepted rows and tokens are in `plan-all/summary.json`; retry
  attempt logs are preserved under `coco-retry/`, `plan-retry-tokens/`,
  `plan-slow-retry/`, `plan-final-retry/`.

## Master class-API tasks — class-kernel library path

`coding/workflow/class_kernel.pl` (`bugyguard_class.pl -- --action run`) is the
class-contract path. It carries reasoning-owned Python class libraries from
`coding/workflow/class_libraries/`:

- `BTree` -> `class_libraries/btree.py`
- `MVCCStore` -> `class_libraries/mvcc.py`

`master-all` result: **2/2 master tasks passed**, model calls 0:

- `btree_master`: 30/30 tests PASS, PASS=pass, exit 0
- `mvcc_acid`: 45/45 tests PASS, PASS=pass, exit 0

Scope: this closes the Python class-contract gap for the two master tasks via
carried class libraries; arbitrary class synthesis and C/Cocolog class backends
remain open (master tests are Python-only). No reference implementation is used
at run time; the library source is reasoning-owned.

## Goal A repository-level blind-review harness

`coding/workflow/goals-amd/goal_a/` implements the repeated repository benchmark:
Cocolog `runner.pl` + `run.sh`, two synthetic git repos (`winstats_running_max`
bug fix, `textops_join_words` feature), E `repo_task` facts-only arm, M
model-only arm, hidden/public tests, blind review with reproduction verification.
`evidence/full3x2/`: 12/12 rows pass, 12/12 reviews parsed (0 findings);
`evidence/verification-probe/` confirms a serious baseline `running_max` bug.
E cost/time was higher than M on these small tasks (honest Goal A limitation).

## Generic class-sheet synthesis

`coding/workflow/class_synth.pl` + CLI `bugyguard_class_synth.pl` generate
classes in Python/C/Cocolog from a model/supplied class sheet.
Evidence `goals-amd/class-synth/`: supplied prototype 6 classes, 24 methods,
56/56 cases in all 3 languages cross-agree; live-model Counter 7/7 all 3
(1 call); self-test 30 ok. Limits documented (no loops/recursion/nested
objects/inheritance; BTree/MVCC remain on carried class libraries).

## Autonomous foundation evidence

`AUTONOMOUS.md` is the staged plan and status log. `goals-amd/autonomous/`
contains a bounded autonomous repair run on the in-repo small translator test
field: 2 open items / 4 programs, 4/4 faults mended, model calls 0, repository
`sh test/run.sh` passed 3/3, implementation commit
`10ed0098f7d8b1685a5acb5c69e7dfeb04696881`, with an explicit recorded fallback
because existing `mend_step` failed its broken-copy guard check (versioned step
not claimed). P0 verification trust, explicit discovery failure, Cocolog-native
repository intelligence and bounded existing-code transformation IR are
covered by `sh run-tests.sh workflow` (GREEN, 1,331 checks after this pass).

## Final autonomous closure update

`goals-amd/autonomous/evidence/` now records the full versioned run (no
fallback): step 1.0.3, 4/4 faults mended, independent reference review green
`r(81,115,0,0)`, old/broken/rule/gate checks green, repository `sh test/run.sh`
passed, commit `0be6cd0952b7caa1a9c86854859888d62452bc21`, model calls 0.
P3/P4 generic modules `knowledge_loop.pl` and `counterexample.pl` plus CLIs are
covered by `sh run-tests.sh workflow` (GREEN, 1,350 ok checks).

## Autonomous P3/P4 depth update

`knowledge_loop.pl` model-asked fact acquisition + bounded source hashing +
ledger, `counterexample.pl` candidate-fact repair search + regression replay,
and bounded `repo_intel.pl` lookups are verified by `sh run-tests.sh workflow`
(GREEN, 1,354 ok checks).

## Real Cocolog test-field patch

`goals-amd/autonomous/real-cocolog/` records a temporary-clone Cocolog patch at
base `b323c42` for `normalize_space/2`: 548 reasoning lines, model calls 0,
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

`goals-amd/autonomous/real-notdone/` closes Cocolog's open `thread_create/3`
item through full loop acceptance/documentation/finalization on a constructed
compatibility base: 4 fact-only calls, 0 model-written lines, 500 insertions,
thread suite green, differential SWI-Prolog test green, local commit
`da87590345d19a281f0a216f7cb67026faf3ccb0`.

## Pristine real NOTDONE closure

`goals-amd/autonomous/real-notdone/` records `thread_create/3` closed on actual
upstream base `1c4418c`: 4 fact-only calls, 0 model-written lines, 517
reasoning lines, 512 insertions/9 files, thread and differential SWI-Prolog
tests green, commit `dc133a35dcf5a888ed143d058503f77db3593e4d`.

## Bounded Goal A prompt snapshots

Goal A M/review prompts are bounded to 200 files, 65,536 bytes per file and
262,144 chars total, with per-file and omitted-file truncation notes; tests and
evidence are in `goals-amd/goal_a/evidence/snapshot-bound/`.


## Local zero-provider model backend

Both Goal A and Goal B can use a loopback OpenAI-compatible model such as a
quantized Bonsai-class 9B GGUF on a >=4 GB GPU via
`coding/workflow/bugyguard_local.sh`; no external agent/provider/key is used
and provider cost is zero. Guide: `coding/workflow/LOCAL_MODEL.md`; evidence:
`autonomous/local-backend/`.
