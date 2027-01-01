# Bugyguard autonomous engineering plan

Derived from the 2026-12-30 review of `coding-tasks`, `GOALS.md`, `PROGRAM.md`
and the executable tests in this repository. This file is the working plan and
execution log for making Bugyguard a reasoning-owned software engineering
system rather than another LLM coding agent.

## New goal (2026-12-31): free local coding on a >=4 GB GPU (Goals A and B)

**Goal.** A developer with at least a **4 GB GPU** can run a lightweight
**9B-class model such as Bonsai** (quantized GGUF, e.g. 1–2 bit) locally on
loopback as an OpenAI-compatible backend for Bugyguard. The developer codes
with **reasoning-owned Bugyguard plus that light local model**, with **no
external agent runtime, no hosted LLM service provider, no API key and no
provider cost**. This goal applies to both:

- **Goal A** — the repository E-vs-M benchmark/agent loop can use the local
  model for both arms and reports honest local model metadata and zero
  provider pricing/cost.
- **Goal B** — Bugyguard's reasoning writes the implementation while the local
  model supplies facts/plan sheets only (never patches); the repository loop
  and prompt/reasoning workflows accept the local backend.

**Acceptance.**

1. Local launcher manages a loopback `llama-server` (or an existing loopback
   OpenAI-compatible server), waits for health, runs Bugyguard, and cleans up;
   it refuses non-loopback URLs and needs no provider key.
2. `live.pl` has a local API profile: loopback allows a dummy local key;
   `REASON_LIVE_EFFORT=none` omits `reasoning_effort`; missing local URL fails
   rather than falling back to a cloud provider.
3. Goal A honors local env model/endpoint/effort and reports zero provider
   pricing/cost when `REASON_LIVE_API=local`.
4. Goal B/local reasoning path lets the local model supply plan facts and
   reasoning generate/test code with `provider_cost_usd=0`.
5. A developer guide covers 4 GB VRAM sizing, GGUF/llama.cpp setup, Goal A/B
   commands and the honest hardware boundary.

**Status: open.** The offline path works, and the model has run on real
hardware, but not on a 4 GB card, and not with a score for all levels below
4 GB. A run of the levels with a recorded peak below 4 GB closes this goal. What
there is:

- Offline: verified with a loopback stub (`goals-amd/autonomous/local-backend/`).
- The only card with a record is the container's AMD MI300X VF, a server card.
  `Ternary-Bonsai-2-9B-Q2_0.gguf` ran there at `127.0.0.1:8081` with 256k
  context, effort low, reasoning budget 1024 and q4_0 KV. The service was removed on
  2027-01-01 (`goals-amd/autonomous/local-backend/model-search/RESULTS.md`).
- All layers on the GPU (`-ngl 999`): **8.224 GB idle / 8.612 GB active** (the
  second figure stands in `real-bonsai-gpu/service-status.txt`). That is more
  than a 4 GB card has. All the scores below are from this profile; its canary
  passes in 4.49 s.
- Below 4 GB (`LOCAL_GPU_LAYERS=0`, `-ngl 0`): 2.593 GB idle / 2.792 GB active
  (`real-bonsai-gpu/vram-active.txt`), and all model layers run on the CPU (20
  threads). Its records are one canary task, 42.0 s (`real-bonsai-gpu/canary-256k/`),
  and the easy level, 12/12 in 524.9 s (`evm-suite/easy-repaired/`, not in this
  repository's tree, only in its history before 2ad368fb). The other levels have
  no score for it.

Scores of the profile with 8.6 GB (one repeat, provider cost 0,
`real-bonsai-gpu/evm-suite/ALL_LEVELS.md`):

| level | passed | E | M |
|---|---:|---:|---:|
| easy | 12/12 | 6/6 | 6/6 |
| medium | 15/16 | 7/8 | 8/8 |
| hard | 11/16 | 3/8 | 8/8 |
| expert | 8/12 | 2/6 | 6/6 |
| master | 0/4 | 0/2 | 0/2 |
| **all** | **46/60** | **18/30** | **28/30** |

NO FAIR COMPARISON of the two arms. Arm E had what arm M had not. Its prompt held
the definitions of 6 of the 28 function tasks (`double`, `max_of_two`,
`fibonacci`, `is_prime`, `power` and, as `count_ones`, `count_bits`; `git show
2ad368fb:coding/plan/derive.pl`), and it was allowed two more tries after it had
seen the output of its failed hidden test (`test_repairs: 2`); arm M had one
call. The tests were those of bank version 1, which took wrong programs and
refused a valid B-tree. Since 3.1.0 none of this holds
(`coding/workflow/README.md`), and no number has been measured under the new
rules yet.

49/60 (E 21/30) is a merge, not the score of a run: three failed tasks are
counted from later runs of changed code.

Fixes of that time: with `test_repairs: 2` arm E passed easy `max_of_two` at its
second try (the run below 4 GB); derive prompt loop/bitwise/overflow examples
fixed medium E `fibonacci`, `leap_year`, `count_bits`, `power` (medium E 3/8 ->
7/8; the examples are the definitions of three of these four, and the 3/8 run
has no record in this repository).
Remaining failures are dominated by Bonsai ignoring the strict formula grammar
(Python ternary/if-sentence updates, prose `for every`, wrong RANGE types,
malformed/oversized facts) and weak algorithms/classes; M direct code passes
**28/28 non-master tasks** but fails both master classes. The master class tasks
pass only with the stored class libraries (`master-all` 2/2, 0 calls), which are
adapted from the bank's reference solutions and are no result of a model or of
the reasoning. No VRAM/backend/timeout failure stopped any level.

## Bottom line from the review

Bugyguard already has a useful prompt-driven reasoning workflow, repository
task charters, patches, manifests, closure review and a separate semantic
review. It does not yet have a trustworthy general autonomous engineering loop
(the six points are the state that the review of 2026-12-30 found; the roadmap
below tells what has been done for each since):

1. Verification semantics can overstate independence.
2. Repository discovery is lexical and can silently degrade to empty data.
3. The implementation representation is function-oriented, not a general
   existing-code transformation language.
4. Knowledge acquisition and repair are bounded model-fact loops, not a
   completed experiment-backed knowledge process.
5. Semantic review is not sufficiently adversarial for repository changes.
6. One full real-repository autonomous lifecycle has not been demonstrated by
   the generic Bugyguard workflow.

The repository also already contains a second reasoning-owned loop under
`coding/repo/` (task selection from a repository's open-work list, domain
rules, executable experiments, repair, proof, regression and repository step).
That loop is the strongest existing Goal B asset and must be integrated
honestly with Bugyguard instead of being re-implemented as an LLM-driven agent.

Reasoning itself is written in **Cocolog**. Production analyzers and runners
stay in Cocolog; Python/C files are generated targets or test/benchmark cases,
not the production implementation language. The repository analyzer therefore
uses Cocolog's own term reader for `.pl` clauses; non-Cocolog files are
reported as lexical fallback with explicit uncertainty.

## Non-negotiable invariants

- A model may supply facts, definitions, documentation, candidate hypotheses
  and review findings. It may not supply the final implementation source or
  repository patch in a Goal B path.
- Missing verification is never success. Consistency is not acceptance.
- Discovery, proof, test, review and approval failures are explicit artifacts.
- Every change names its base revision, workspace, transformations,
  preconditions/postconditions, test matrix and provenance.
- `cicilang` and `cocolog` are test fields: runs may produce patches/evidence
  here, never edits or pushes there.
- Goal A (make agents better) and Goal B (Reasoning engineers) are reported
  separately. A cheaper model-only result wins Goal A; it does not satisfy
  Goal B.

## Verification trust model (P0)

Separate three booleans/statuses in semantic review and every consumer:

- `independent_execution`: the reviewer actually ran a checker against the
  result in a fresh process (generated probes or re-run tests/acceptance).
- `independent_oracle`: the result was checked against a specification/oracle
  not derived from the model-supplied facts (for example a pre-existing test
  suite) that gives another result when the run's own change is taken out. A
  suite that never calls the changed code passes both ways and is no oracle. IR
  differential probes alone are `false`.
- `external_acceptance`: `passed`, `failed` or `not_configured` for the
  separately configured repository gate.

`consistent_only` is never independent acceptance. The compatibility field
`independent` means `independent_oracle`, not "a checker ran".

Repository discovery returns an explicit `pass` and failure artifact. A failed
or unreadable semantic analyzer aborts the task before edits; it is never
replaced with empty discovery.

## Staged roadmap

| Gate | Work | Acceptance |
|---|---|---|
| P0 | Verification trust and explicit discovery failure | **Done (verified):** `semantic_review.pl` separates execution/oracle/acceptance, re-runs repository gates and counts a gate as an oracle only where it gives another result without the run's change; discovery failures return `pass:false`, abort edits, and are tested |
| P1 | Semantic repository intelligence | **Done for Cocolog (verified):** `repo_intel.pl` extracts predicate definitions (clauses, grammar rules and `=>` rules) with inclusive start and end lines, reads a file with the operators that it declares itself, and follows calls through control constructs and through the arguments that `meta_predicate/1` declares; local/global call edges, test links, impact, confidence, completeness and uncertainty; lexical fallback explicit; bounded to 1,000 files / 2 MB per file with skipped-file reporting. Limit: a file with an operator of an imported library is read up to that clause and is named in `parse_errors` |
| P2 | Existing-code transformation IR | **Done (bounded, verified):** `repo_transform.pl` supports range replace/delete/insert, semantic `replace_predicate` (analyzer-resolved contiguous clause span, provenance row, refusal on interleaved definitions) and structural `replace_python_function` (the lines that Python's own parser gives the one function of that name, provenance row). `expected_text`, `expected_sha256` and the revision are checked for every kind; a `.pl` or `.py` file must read after the change, and no other definition or directive may be lost; each byte that an operation does not name stays; a link that leaves the repository, a NUL byte and a file that git does not track are refused. The texts in `preconditions`, `postconditions` and `invariants` are recorded, not checked. Isolated clone by default, diff and apply check; with `dry_run: false` nothing is changed unless each operation passes, and a red test takes the change back |
| P3 | Knowledge acquisition and experiments | **Done (bounded, verified):** supplied or model-asked claims, bounded hashed local source excerpts, executable experiments, provenance/version, deduplicating ledger of verified facts and rejected hypotheses, in which the last row of a claim is its last verdict. Of the model's reply only the text of a claim and the source that it names are taken, and the experiments are always the caller's; an experiment that does not run leaves its claim untested. Exercised by `same_learn`/widened-rule search too |
| P4 | Counterexample diagnosis and reasoning-owned repair | **Done (bounded, verified):** greedy reduction that keeps the same failure (exit status and invariants), invariant mapping over the whole log, explicit operations or a search over candidate texts through `repo_transform.pl`, each tried in a clone of its own, plus regression replay. A repair passes only where a test or a regression command says so, and with `dry_run: false` the selected one is applied once; tests and autonomous demo exercise it |
| P5 | Autonomous lifecycle and closure | **Done for repeated bounded translator tasks and real repository loop wrapper:** two sequential versioned steps `1.0.3` and `1.0.4` in one run, 4+4 faults mended (round 2 repaired 4 of 5), independent reference review green in both, old/broken/rule/gate checks green, final commit `0aca403a1631fb0d1795761164dc3a13d76bbc05`, 0 model calls, remaining open programs listed with reasons. There is no fallback: a repair that the loop refuses to make a step of is never put into the repository, its tree is named in `salvage.refused_trees`, and its round is not done; the repository must have no uncommitted change; `bugyguard_repo_loop.pl` wraps `coding/repo/loop.pl` with JSON options, explicit failure reports, row/measure/commit/share summary and artifacts (real thread closure replay and fresh wrapper run: 23 steps, reasoning 517, model-written 0, 4 calls of a stub that gives the facts of a fixture, fresh commit `88b8ebbf...`) |
| PA | Goal A benchmark improvements | **Bounded progress:** three-run two-task review benchmark (`full3x2`, E worse cost/time reported honestly; the arm's label is hidden from the reviewer, but the recorded prompts of arm E hold the header that names the writer of the file, so they are not blind), confirmable review repro scripts, bounded repo/source lookups and prompt snapshots (200 files / 64 KiB per file / 256 KiB total with explicit truncation notes), six deterministic context probes per task, run on each arm's final repository after the arm has ended and needed for the `pass` of E and M (changed data, captured output, call limit, nested/deep call, lazy import, large arguments; 12/12 existing repos and targeted mutants caught), model-side blind-review context checklist (changed data, captured output, call limits, nested/deep calls, lazy imports, large arguments; versioned in review rows), and opt-in parallel independent acceptance checks; independent endpoint-compiler review extension remains open |

## First vertical slice

The first executable slice is a bounded existing-code repair selected from a
repository's own open-work file and completed through reasoning-owned rules:

```
open-work list -> select bounded task -> build semantic repository model ->
charter and acceptance -> reproduce counterexample -> derive transformation ->
apply patch -> run repository tests -> independent review -> commit -> record
scorecard and knowledge
```

The existing `coding/repo/` engine already supplies the reasoning-owned
selection/mend/step machinery for the small translator repository. This plan
adds a Bugyguard-facing runner that materialises that repository, runs the loop
with no model implementation, records structured evidence and scorecard fields,
and leaves the resulting local commit in the evidence directory only.

The generic `coding/workflow/` path gets the reusable foundation in P0-P2 so
future repository tasks can use AST discovery, explicit trust semantics and
structured existing-code transformations. No claim is made that arbitrary
Python/C/Cocolog software engineering is finished.

## Scorecard

Every autonomous run records:

- selected task and why other open items were left;
- semantic discovery confidence and completeness;
- implementation provenance (reasoning rules vs model calls; model tokens);
- first-pass tests, repaired tests and regressions;
- independent execution/oracle status and reviewer findings;
- commit hash, artifacts and reproducibility command;
- wall time and cost.

## Execution order for this round

1. Fix P0 in `semantic_review.pl`, closure review, endpoint response, CLI/docs
   and tests.
2. Add explicit discovery failure handling and metadata in `repo_task.pl`.
3. Add `coding/workflow/repo_intel.pl` (Cocolog term-reader semantic analyzer)
   and merge semantic data into `discovery.json`, with
   confidence/completeness/uncertainty; non-Cocolog files are lexical fallback.
4. Add `coding/workflow/repo_transform.pl` for existing-code operations and
   patch generation, with tests.
5. Add `coding/workflow/autonomous.pl` + CLI to integrate the existing
   reasoning-owned loop for a bounded repository and emit evidence/scorecard.
6. Run unit tests (`sh run-tests.sh workflow`, `sh run-tests.sh mend`), run the
   autonomous slice, save evidence under `coding/workflow/goals-amd/autonomous/`,
   update `FINAL.md`, `coding/workflow/README.md`, `GOALS.md` only where
   evidence supports it, commit and push.

## Non-claims

- This round does not complete arbitrary Python/C/Cocolog compiler-pass repair.
- The autonomous closure now includes a real Cocolog NOTDONE bullet
  (`thread_create/3`) on unmodified upstream base `1c4418c` with fact-only
  knowledge and passing thread + differential files tests; it does not run
  every unrelated Cocolog suite, and arbitrary C/Cocolog compiler-pass repair
  remains out of scope.
- P3/P4 are bounded generic tools (experiment ledger and counterexample-driven
  repair candidates); broad producer-side proof generation remains open.
- The Goal A benchmark result stays unchanged until a new fair repeated run is
  produced; the current `full3x2` evidence already shows M used less cost/time
  on those two easy tasks.

## Execution log

Status is updated after verified commands only.

- 2026-12-31: plan written; started P0.
- 2026-12-31: P0 implemented in `semantic_review.pl`,
  `bugyguard_semantic.pl`, endpoint response and tests. Added a
  `consistent_only` fixture proving `pass=true`, `independent=false`,
  `independent_execution=true`, `independent_oracle=false`,
  `external_acceptance=not_configured`; repository semantic review re-runs
  the external gate and is rejected if the fresh result differs.
- 2026-12-31: repository discovery now has explicit `pass`; `rt_discover_checked`
  returns `analysis:failed` and the workflow aborts before edits. A direct
  missing-repository fixture proves fail-closed behavior.
- 2026-12-31: first analyzer draft used a Python helper; corrected after the
  user's reminder that Reasoning is Cocolog. Removed it and implemented
  `coding/workflow/repo_intel.pl` natively with Cocolog's term reader and
  call-graph/impact/tests/uncertainty artifacts. Python/C remain targets and
  lexical fallback only.
- 2026-12-31: `coding/workflow/repo_transform.pl` implemented and tested:
  replace/delete/insert operations, preconditions, invariants, parse
  postcondition, isolated clone, patch apply check, target unchanged.
- 2026-12-31: full workflow suite rerun after P0/P1/P2:
  `sh run-tests.sh workflow` -> **GREEN: 0 failure(s), 1,331 ok checks**.
- 2026-12-31: `coding/workflow/autonomous.pl` and
  `coding/workflow/bugyguard_autonomous.pl` added around the existing
  reasoning loop.
- 2026-12-31: bounded autonomous demo (`coding/workflow/goals-amd/autonomous/run.sh`,
  evidence in `coding/workflow/goals-amd/autonomous/evidence/`): selects 2
  open items / 4 programs from the repository's own list, learns/repairs 4/4
  faults with 0 model calls, produces versioned step `1.0.3`, independent
  reference review green `r(81,115,0,0)`, old/broken/rule/gate checks green,
  repository `sh test/run.sh` passed, commit
  `0be6cd0952b7caa1a9c86854859888d62452bc21`, fallback rounds 0. (The files of
  this run of one round are only in this repository's history, `git show
  1bb01351:coding/workflow/goals-amd/autonomous/evidence/summary.json`; the
  directory now holds the run of two rounds, below.)
- 2026-12-31: earlier `mend_step` broken-check failure was diagnosed as a host
  toolchain gap (plain `clang++` could not find C++ headers/libstdc++); after
  repairing the host toolchain, the loop completes without fallback.
- 2026-12-31: P3 `knowledge_loop.pl`/CLI and P4 `counterexample.pl`/CLI added.
  Full workflow suite after P0-P4: `sh run-tests.sh workflow` ->
  **GREEN: 0 failure(s), 1,350 ok checks**.
- 2026-12-31: real Cocolog NOTDONE item `thread_create/3` closed end to end
  by the reasoning loop on a temporary clone at the real unmodified base
  commit `1c4418ced39783099be4ca089bec11dcffca5d71`: steps through
  `accepted(2)`, `documented`, `finalized`, `lessons`; 4 fact-only stub calls,
  0 model-written lines, 517 reasoning lines, 512 insertions / 5 deletions
  across 9 files; `test/thread.pl` and differential
  `test/files.pl -- thread_create_3` green; local commit
  `dc133a35dcf5a888ed143d058503f77db3593e4d`. Evidence in
  `goals-amd/autonomous/real-notdone/`; base built with process/text/thread
  test modules + ZiguratIP config; facts from verified fixture + validated
  fact answers; unrelated Cocolog suites not run.
- 2026-12-31: repeated autonomous closure on the toy translator: two
  sequential versioned steps `1.0.3` and `1.0.4` in one run (rounds requested
  2), model calls 0, fallback 0, both independent reference reviews green,
  final test/run.sh green; remaining open programs and why-left reasons
  recorded per round in `goals-amd/autonomous/evidence/`.
- 2026-12-31: Goal A workstream increment: repository acceptance checks support
  opt-in `acceptance_parallel:true` (background checks + wait + per-check
  log/rc/expected exit preservation, tested green and failing), and repo/source
  lookups are bounded. Full workflow suite: **GREEN: 0 failure(s), 1,359 ok
  checks**.
- 2026-12-31: Goal A model/review prompt snapshots are bounded: at most 200
  files, 65,536 bytes per file, 262,144 chars total, with explicit per-file and
  omitted-file truncation notes; fixed empty-separator atom concatenation while
  touching the snapshot path. Tested on small, oversized-file, >200-file and
  over-budget repositories (large file truncated at 65,714 chars, 205-file repo
  reports 200 of 205, six-60KB repo stays at 262,347 chars); evidence in
  `goals-amd/goal_a/evidence/snapshot-bound/`.
- 2026-12-31: Semantic repository spans and transformation IR extended:
  `repo_intel.pl` now derives exact inclusive clause spans from term positions
  plus source newlines (fixing Cocolog's lagging `line_count`); `repo_transform`
  adds `replace_predicate` kind using analyzer spans, records `span_source`/
  `symbol` provenance, checks optional expected_text, and refuses non-contiguous
  clauses so interleaved predicates cannot be silently deleted. Workflow suite:
  **GREEN: 0 failure(s), 1,364 ok checks** (5 new structural transform checks).
- 2026-12-31: Goal A context probes added under
  `goals-amd/goal_a/context_probes/`: six per task for changed data, captured
  output, a limit around the call, nested/deep evaluation, lazy imports and
  large arguments, declared in `task_bank.json` (empty/missing probe list is
  an explicit task error). E arm passes them as `repo_task` acceptance checks
  (since 3.1.0 the runner runs them itself after the arm has ended, for E and M
  alike, and no arm sees them);
  E/M rows record `context_pass`, `context_exit`, `context_log`,
  `context_results` and require public+hidden+context for `pass`. Existing
  `full3x2` final repositories pass 12/12 x six probes; targeted mutants fail
  matching probes; evidence in `goal_a/evidence/context-probes/`.
- 2026-12-31: Cocolog load/runtime warnings cleaned across workflow modules,
  Goal A runner, `neural`-independent test logic, repository analyzers/loop,
  SWI-Prolog IR and endpoint core: removed branch/singleton variables, fixed
  quoted SWI types `Word`/`Code`, declared intentional discontiguity, and
  quoted variable names. `sh run-tests.sh workflow`: **0 Warning lines,
  GREEN: 0 failure(s), 1,364 ok checks**; Goal A runner compiles with 0
  warnings; `logic`, `c_reader`, `loop`, `swipl_ir`, `httpd_core` load with 0
  warnings (optional missing external `library(torch)` remains reported by
  the neural test field).
- 2026-12-31: repository-loop Bugyguard wrapper added:
  `autonomous_repo_loop.pl` + `bugyguard_repo_loop.pl` convert JSON
  base/item/proposals/build/cases/commit/kind/facts options to `loop.pl`,
  run start/run/report actions, write `summary.json`, `rows.pl`, `report.md`,
  and fail explicitly on bad checkout/input. Replay on preserved real
  `thread_create/3` store: pass true, 23 steps, worktree commit
  `dc133a35...`, reasoning lines 517, model-written 0, 4 calls, 0 tokens,
  target unchanged; missing-checkout and missing-kind_term fail closed.
  Evidence in `goals-amd/autonomous/repo-loop-wrapper/`; workflow suite
  **GREEN: 0 failure(s), 1,367 ok checks, 0 warnings**.
- 2026-12-31: fresh repository-loop wrapper run from empty store completed
  `action:start` on unmodified Cocolog base `1c4418c` in 226.5 s: pass true,
  23 steps through `accepted(2)`/`documented`/`finalized`/`lessons`, worktree
  commit `88b8ebbfefd2fc71862fd306f8f40b6fa9689f28`, 512 insertions/5
  deletions across 9 files, 517 reasoning lines, 0 model-written lines, 4
  fact-only stub calls, 0 tokens, target checkout unchanged; fresh worktree
  `test/thread.pl` and differential `test/files.pl -- thread_create_3` green;
  CLI stderr 0 warnings. Evidence in
  `goals-amd/autonomous/repo-loop-wrapper/fresh-run/`.
- 2026-12-31: repository-loop wrapper now writes a machine-readable
  `charter.json` beside `summary.json`/`rows.pl`/`report.md`: base/spec
  revisions, workspace, preconditions, postconditions, invariants,
  acceptance cases, test matrix from built/tested/checked/controlled/accepted
  rows, provenance (model role, facts setup, reasoning/model lines/share,
  origin, calls/tokens), limits and artifact list. Replay and fresh-run
  evidence include charters; workflow suite **GREEN: 0 failure(s), 1,372 ok
  checks, 0 warnings**.
- 2026-12-31: generic repository-task context checks added: optional
  `context_checks` JSON objects (name/cmd/expect_exit) are injected into the
  acceptance bundle beside repository tests, so failures block success/commit
  and reach repair; `rt_build_context/3` writes `context.json` with per-check
  results and quality/task/charter include `context_pass`, configured/count/
  failed. Goal A E specs now supply context probes through `context_checks`
  (6 checks verified) and closure artifacts list `context.json`. Workflow
  suite **GREEN: 0 failure(s), 1,376 ok checks, 0 warnings**.
- 2026-12-31: Goal A blind reviewer prompt expands model-side context review
  with an explicit checklist of the six fault contexts (changed data between
  calls, captured output, limit around call, nested/deep calls, lazy import/
  first-call initialization, large arguments); review JSON records
  `context_checklist: 1`. Sample prompt check finds 6/6 labels; evidence in
  `goals-amd/goal_a/evidence/context-probes/review-prompt-sample.txt`.
- 2026-12-31: repository semantic review now recognizes passing task-provided
  context probes: it reads task `context` results, re-runs the acceptance gate
  (including context checks), marks `repository_probes` passed only when the
  fresh gate passes with configured/passing context checks, and records probe
  rows/context count in `probes`. Workflow suite **GREEN: 0 failure(s), 1,377
  ok checks, 0 warnings**.
- 2026-12-31: live Goal A single-task context-gate run
  (`goal_a/evidence/context-live/`, `textops_join_words`, one repeat, E+M):
  both arms pass public/hidden/context (6 probes each), review parses 0
  findings with `context_checklist:1`. E 1 call/3715 tokens/14.72 s; M
  1 call/652 tokens/1.20 s. This verifies live integration; it does not prove
  Goal A "better for less" (M cheaper/faster on this run).
- 2026-12-31: new free local >=4GB-GPU Goal A+B implemented:
  `coding/workflow/bugyguard_local.sh` (managed llama-server or loopback
  server; refuses non-loopback; no key/provider), `live.pl` local API profile
  (loopback dummy key, omits `reasoning_effort` when effort none, local URL
  required), Goal A env model/pricing override (cost 0 for local), local
  reasoning canary and offline OpenAI-compatible stub fixture; guide in
  `coding/workflow/LOCAL_MODEL.md`; evidence in
  `goals-amd/autonomous/local-backend/`. Verified offline: local plan facts ->
  reasoning writes/tests `double.py`, provider cost 0; managed wrapper
  starts/health-checks/cleans fake llama-server; Goal A local E (2342+150
  tokens, cost 0) and M (535+27 tokens, cost 0) pass public/hidden/context
  with local metadata `bonsai-9b-q2`/effort none; workflow suite GREEN 1,379
  checks, 0 warnings. Boundary: no physical GPU/real Bonsai weights here;
  hardware inference/VRAM/quality validation remains for developer.
- 2026-12-31: real Bonsai 9B GPU service created and tested. Downloaded
  `prism-ml/Ternary-Bonsai-2-9B-gguf` Q2_0 (2.56GB, SHA-256 matched), ran
  `bugyguard-bonsai` from llama.cpp ROCm image at 127.0.0.1:8081 restart
  unless-stopped. Configured context **262144**, effort **low**, reasoning
  budget 1024, q4_0 KV, `-ngl 0`, one slot, temp 0; ROCm VRAM 2.593GB idle /
  2.792GB active (<4GB). Real canary passed (1 call, 2563+1069 tokens, 42s,
  cost 0). Easy EVM suite both arms after `test_repairs:2` propagation:
  **12/12 pass** (E 6/6, M 6/6, 524.9s, 13 calls, cost 0); first run without
  test repair was 11/12 (E `max_of_two`). Both records are only in this
  repository's history (`evm-suite/easy-repaired/` before 2ad368fb,
  `evm-suite/easy-256k/` before efb5b251). NO FAIR COMPARISON: arm E passed
  `max_of_two` at its second try, after it had seen the output of its failed
  hidden test; arm M had one call. `double` and `max_of_two` stood with their
  definitions in arm E's prompt. Master suite exported and attempted
  but timed out at 20min due long class-code replies; medium/hard/expert not
  run end-to-end in this profile. Evidence `local-backend/real-bonsai-gpu/`.
- 2026-12-31: master-task timeouts raised: `bugyguard_local.sh` supports
  `--timeout` and `run_evm_level.sh master` uses `MAX_TOKENS=16384`,
  per-call 7200s, wall 10800s. Raised-timeout master M-only run completed
  both tasks (2 calls, 331+4879 tokens, 167.7s) but failed tests 0/2, not by
  timeout. (Its record is only in this repository's history,
  `evm-suite/master-m-test/` before 2ad368fb. The bank's B-tree test of that time
  demanded one shape that the task's text did not name, and the row does not keep
  which assertion failed, so the 0/2 is no proof that the model's B-tree was
  wrong.) E-only btree still timed out under old 1200s
  shell limit and long reply retries; configured 3h/2h timeouts for future
  full master attempt. Easy EVM both arms remains 12/12; medium/hard/expert
  not run end-to-end.
- 2026-12-31: loaded Bonsai fully into VRAM (`-ngl 999`, q4 KV, context
  262144, effort low, budget 1024): ROCm 8.224GB idle / 8.612GB active;
  full-VRAM canary pass in 4.49s (2563+747 tokens, cost 0). Ran **master
  E-vs-M** with raised timeout (16384 max tokens, 7200s/call, 10800s wall):
  completed in 655.3s, 11 calls, 51978+112676 tokens, cost 0, **0/4 pass**.
  M btree failed `keys()`, M mvcc failed `Transaction` NameError (118k-char
  output, 48384 completion tokens); E rejected model's prose definitions
  (invalid formula language). No timeout stop; bottleneck is Bonsai-9B-low
  coding quality, not VRAM/bandwidth. Evidence
  `real-bonsai-gpu/evm-suite/master-full-vram/`.
- 2026-12-31: local wrapper 4 GB-VRAM fit preflight added: `--vram-mb`/
  `LOCAL_VRAM_MB` (or nvidia-smi auto-query) compares GGUF MiB to a default
  75% VRAM model budget (`LOCAL_VRAM_MODEL_PERCENT`), reports
  `fit=fit|too_large`, warns on oversize, and `--strict-fit` exits 2. Tested
  4096 MiB with tiny model (fit) and sparse 3338 MiB model (too_large/strict
  refuse); evidence `local-backend/fit-preflight.txt`.
- 2026-12-31: `repo_transform.pl` extended with structural Python function
  replacement `replace_python_function`: unique `def`/`async def` indentation
  span by function name (since 3.1.0 the lines that Python's own parser gives;
  including methods/classes, nested defs, decorators
  outside), provenance `span_source: repo_python_function`/`symbol`, optional
  expected_text, isolated clone/patch/apply check and Python `ast.parse`
  postcondition (invalid syntax rejected). Four new workflow checks; suite
  **GREEN: 0 failure(s), 1,371 ok checks, 0 warnings**.
- 2026-12-31: real Cocolog test-field patch produced from a temporary clone at
  base `b323c42` with 0 model calls (604 added lines for `normalize_space/2` from
  swipl C source, 548 of them the implementation), patched binary 3.82.1 built, and
  generated differential test against SWI-Prolog 9.0.4 green; evidence in
  `coding/workflow/goals-amd/autonomous/real-cocolog/`. Honest boundary: this
  target came from general acceptance, not an open NOTDONE bullet at that
  revision; full real-NOTDONE/full-repository-gate Goal B acceptance remains
  open. Cicilang is a separate GitHub repository and was untouched.
- 2026-12-31: knowledge loop extended with fact-only model acquisition
  (`ask` + stub test), bounded/hashed local source excerpts and model
  call/token accounting; counterexample loop extended with reasoning search
  over candidate replacement facts, patch/apply/test trial rows and
  regression-command replay; repository intelligence bounded to 1,000 files
  and 2 MB per file with explicit skipped-file reporting. Full workflow suite:
  **GREEN: 0 failure(s), 1,354 ok checks**.

- 2026-12-31: full E-vs-M EVM run easy→master under Bonsai full-VRAM 256k/low
  effort completed. Totals 46/60 (E18/30, M28/30): easy 12/12 (E6/M6),
  medium 15/16 (E7/M8), hard 11/16 (E3/M8), expert 8/12 (E2/M6), master 0/4.
  (No fair comparison: see the status of the new goal above, and the all-level
  run in `coding/workflow/README.md`.)
  `coding/plan/derive.pl` derive prompt gained loop/bitwise/overflow examples,
  lifting medium E 3/8 -> 7/8 (fibonacci, leap_year, count_bits, power pass;
  the examples define three of these four tasks);
  `test_repairs:2` propagation keeps easy 12/12. Failure analysis: E mostly
  model formula-grammar instruction failures (Python ternary, if-sentence
  updates, prose `for every`, wrong RANGE types), plus weak algorithms; M
  passes all 28 non-master function tasks but fails both master classes.
  Master class tasks remain via class-kernel 2/2. Evidence
  `real-bonsai-gpu/evm-suite/ALL_LEVELS.md`; service stays online.
- 2027-01-01: Bonsai formula support added in `coding/plan/derive.pl`
  (quantifier order/`true when for every`, range `/` and string/list lengths,
  `char(s,i)` -> `code(s,i)`, equality chains, `is even/odd`, update `=`,
  comma-if/else, iteration `/` -> `quot`, nested `else if`/semicolon chains);
  workflow failures now returned as explicit faults and `campaign.pl`
  `task-failed` JSON fixed; regressions added to `test/derive.pl`. Failed EVM
  reruns fixed E `count_vowels`, `is_palindrome`, `collatz_steps`; totals now
  49/60 (E21/30, M28/30) as a merge of runs of different code, no run of its
  own: hard 14/16, easy12/12 medium15/16 expert8/12 master
  0/4 (master rerun 1391.9 s, 11 calls, no timeout). (No fair comparison: only
  the tasks that arm E had failed, and the master tasks, were asked again, after
  the reader had been changed for arm E's own answers. So arm E's 21/30 is the
  best of two or more runs.) Residual failures are
  model algorithms, prose update actions, and oversized/truncated facts;
  evidence `evm-suite/formula-fix/SUMMARY.md`. Post-fix regression suites:
  `test/derive.pl` GREEN 0 failures (new Bonsai checks), `test/workflow.pl`
  GREEN 0 failures.
- 2027-01-01: Bugyguard fault localization improved for formula type errors.
  `coding/plan/sheet.pl` wraps recursive `pls_ir` checks so the smallest
  failing AST subformula is named (`[failing subformula: `...`]`), with the
  same marker added for value-fit, argument, list-element, condition and
  range-end errors; `coding/plan/derive.pl` repair questions tell the model
  to correct the bracket-named subformula. Added regression checks in
  `test/plan.pl`; `test/plan.pl`, `test/derive.pl`, `test/workflow.pl` all
  GREEN 0 failures. Also extended the derive prompt with generic string/list
  formula syntax rules/examples (section 5), tested in the model search. (These
  examples were not generic: `mirror` is the bank's `is_palindrome`, `second_max`
  `second_largest`, `join_sorted` `merge_sorted`, `bits_text` `to_binary`, and
  `count_matches` has the form of `count_vowels`. They were taken out in 3.1.0.)
- 2027-01-01: subformula correction completed with source spans and parser
  locations. `coding/plan/sheet.pl` stores each slot's normalized source text
  (`f/3`), tokenizes it with character positions, locates the failing
  subformula as a contiguous token sequence (`[failing subformula: `...` at
  characters S-E, line L, column C]`), and adds near-token/end locations to
  syntax faults. `coding/plan/derive.pl` extracts bracket-named subformulas
  into an explicit `THE FAILING SUBFORMULAS (correct these parts)` list in
  repair questions; `coding/plan/ask.pl` tells plan repair the same. New
  `test/plan.pl`/`test/derive.pl` checks cover spans, syntax locations and
  subformula extraction.
- 2027-01-01: subformula correction completed equivalent spellings and
  example-mismatch localization. Source spans now structurally match the AST
  against located tokens (call-style `quot(x,2)`/`rem`, `get(xs,i)` indexing,
  redundant parentheses and negative literals all keep exact spans). Formula
  computation mismatches name the failing root formula node and span; compound
  computations list candidate formula nodes with spans alongside the
  example/expected/actual outcome. `test/plan.pl`, `test/derive.pl` and
  `test/workflow.pl` remain GREEN (0 failures).
- 2027-01-01 (3.1.0): what changed in the parts that the entries above tell of;
  `coding/workflow/README.md` describes each as it is now.
  - E against M: one task text for both arms (bank version 2), no example of a
    prompt that solves a task of the bank, no arm that sees its hidden test
    (`test_repairs` is 0 by default), the reply cache off, and rates over the rows
    in which the model answered. No number above was measured under these rules,
    and none can be compared with a later one.
  - Goal A: the context probes run after the arm for both arms and are shown to
    none; arm E's repair loop sees the repository's public tests (`test_repairs`
    2). A run waits for the model's rest after a failed call and is made again,
    three times in all. Rows name their model, and only rows of one model are
    merged. A review without a findings list is reported as failed, and the
    reviewer's copy does not name arm E's writer. The recorded reviews of arm E in
    `full3x2` and `context-live` were not blind.
  - `repo_intel.pl`: a clause over more than one line raised an error through
    3.0.0. Its span is now from its first line to the line of its full stop. A file
    that uses an operator of an imported library is read up to that clause (here
    `neural.pl` and 150 programs of the AND-parallelism benchmark).
  - `repo_transform.pl`: the lines of a Python function come from Python's parser
    (`ast`), not from the indentation, so a comment or a string at the left margin
    does not end the function.
  - `knowledge_loop.pl`: through 3.0.0 the commands that a model's reply gave as
    experiments were run; now only its claims are taken.
  - `autonomous.pl`: the fallback that put a refused repair into the repository is
    removed.
  - `test/bugyguard/` holds a test program for each area; `sh run-tests.sh
    bugyguard` runs them, with no model and no network.
