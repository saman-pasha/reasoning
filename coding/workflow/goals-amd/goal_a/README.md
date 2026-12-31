# Goal A repository blind-review benchmark (AMD, Cocolog runner)

This directory builds the missing repeated repository-level E-vs-M program for
[GOALS.md](../../../../GOALS.md) Goal A. The runner is pure Cocolog
(`runner.pl`); there is no Python benchmark runner in the repository. Model
calls use `library(reasoning/live)` against the local AMD OpenAI-compatible
endpoint, with no API cache.

## Tasks

`task_bank.json` defines two small synthetic git repositories, materialized
from tracked fixture sources by `setup_repos.sh` into `repos/<task>/`:

| task id | kind | repository / target | real tests | reference |
|---|---|---|---|---|
| `winstats_running_max` | bug fix | `winstats/winstats/running.py`: `running_max` starts its running best at 0, wrong for negative inputs | `python3 -m unittest discover -s tests -q` (`tests/test_running.py`, 6 tests) | `references/winstats/running.py` |
| `textops_join_words` | feature | `textops/textops/join.py`: `join_words` is a `NotImplementedError` stub | `python3 -m unittest discover -s tests -q` (`tests/test_join.py`, 5 tests) | `references/textops/join.py` |

Each task also has an independent hidden test script under `hidden/`, used by
the runner for the `hidden_pass` metric, and six deterministic context probes
under `context_probes/<task>/` (changed data, captured output, a limit around
the call, nested/deep evaluation, lazy import, large arguments). The task
prompt/objective is the same for both arms; both tasks are Python-only and the
repository tests are the public boundary. A task without a non-empty existing
`context_tests` list fails explicitly rather than passing an empty gate.

## Arms

- **E (bugyguard repo_task, facts-only model)** — `runner.pl` calls
  `workflow_repo_task_run/3` with a task spec (`method:plan`,
  `targets:["python"]`, `paths.python = target path`, `replace:true`,
  `dry_run:true`, `rollback_on_failure:false`, `review:false`, `cache:off`,
  `regressions:false`). The model supplies fact sheets only; bugyguard's
  reasoning/IR pipeline writes the Python source into a clone; repository
  tests, hidden test and acceptance artifacts run there. The target repo is
  untouched. `method:plan` was chosen for both tasks because an exploratory
  derive run on `textops_join_words` hit repeated length-cut/no-text model
  replies; plan keeps E facts-only and bounded. (The skipped exploratory run is
  not part of the reported numbers.)
- **M (model-only)** — a fresh clone receives one direct model call asking for
  a JSON object `{"files":[{"path":...,"content":...}]}` with full changed
  file contents; the runner applies safe relative paths and runs the same
  public and hidden tests. No reasoning workflow is used.

Both arms use the same model/endpoint/effort (`deepseek-v41-flash-1214`,
`low`), fresh repository clones per `(task, arm, repeat)`, `REASON_API_CACHE=off`.
Empty-arm/parse failures are recorded honestly with `pass=false`.

## Metrics and blind review

Each row (`arms/<task>/<arm>/rep<N>/result.json`) records:

- `public_pass` (repository unittest exit 0), `hidden_pass` (hidden script
  exit 0), `context_pass` (all six context probes exit 0), and
  `pass = public && hidden && context`;
- `context_exit`, `context_log`, and `context_results` with per-probe
  name/exit/log; E arm also supplies the probes as `repo_task` acceptance
  checks so its repair loop sees them inside the run;
- model `calls`, `prompt_tokens`, `completion_tokens`;
- `model_seconds` (sum of model calls), `wall_seconds`;
- `cost_usd`, computed from tokens with a clearly labelled illustrative price
  proxy (`$0.27/M` input, `$1.10/M` output; the local endpoint is not billed —
  these are proxy numbers, not an invoice);
- `changes.patch`, full arm artifacts, final repo path, error text.

After an arm run the same runner has a blind-review step:

- the reviewer is a separate model call whose prompt contains only the task
  specification and the final repository files; it has no arm label, mode,
  token/time, or test output;
- the reviewer returns JSON findings with `severity` in
  `serious|middle|small`, `path`, `line`, `title`, `detail`, and an optional
  self-contained Python `repro`;
- when a `repro` is present and verification is on, the runner executes it in
  a fresh copy of the result repository and in a fresh copy of the initial
  repository with the task's reference file applied. A finding is `confirmed`
  when the repro exits nonzero on the result and zero on the reference
  (otherwise `not_reproduced`, `reference_also_fails`, etc., with logs kept).
- Reviewer token/time/cost are recorded separately in the row's `review`
  object and in the arm totals; review is benchmark overhead, not attributed to
  the arm's generation cost. The reviewer prompt includes an explicit context
  checklist (changed data, captured output, call limits, nested/deep calls,
  lazy imports, large arguments) and review rows record
  `context_checklist: 1`.

`summary.json`, `rows.jsonl`, `blind_map.json` and `report.md` are written
under the output directory (default `evidence/<tag>/`). `blind_map.json` is the
only unblinding map (blind id ↔ task/arm/repeat). Resume/merge keeps one row
per `(task, arm, repeat)` across result files, rows, summary arm totals, and
report tables.

## Exact commands

```sh
# materialize the two synthetic git repos (idempotent; also run by runner)
sh coding/workflow/goals-amd/goal_a/setup_repos.sh

# one-repeat smoke (both tasks, both arms, review on, repro verification on)
coding/workflow/goals-amd/goal_a/run.sh \
    --tag smoke --repeats 1 --arms E,M \
    --tasks winstats_running_max,textops_join \
    --review on --verify-repros on

# full repeated run: 3 repeats x 2 arms x 2 tasks, blind review + repro checks
/root/work/bin/bg-run goal-a-full3x2 -- \
    coding/workflow/goals-amd/goal_a/run.sh \
    --tag full3x2 --repeats 3 --arms E,M \
    --tasks winstats_running_max,textops_join \
    --review on --verify-repros on
```

`run.sh` reads `/root/llm/api-key` at run time (no key in the repo), sets
`COCOLOG_LIBRARY=/root/work:/root/work/cocolog/library`, and execs
`/root/work/cocolog/cocolog -s coding/workflow/goals-amd/goal_a/runner.pl -- "$@"`.
Useful runner flags: `--out DIR`, `--resume`, `--review off`,
`--verify-repros off`, `--input-rate X`, `--output-rate Y`.

## Evidence

- `evidence/verification-probe/` is a deliberate one-row review-verification
  probe: the final repository is the unchanged buggy `winstats` baseline (not
  an E/M arm result). Its single serious finding was parsed and its repro
  exited 1 on the result and 0 on the reference (`confirmed`), showing the
  repro checker is not vacuous. It is kept separate and not counted in arm
  totals.
- `evidence/full3x2/` holds the completed 3 repeats x 2 arms x 2 tasks run
  (12 rows, 12 blind reviews, `report.md`, `summary.json`, `rows.jsonl`,
  `blind_map.json`).

## Results — full3x2 (12 rows, completed)

All 12 arm runs passed both repository public tests and independent hidden
tests; all 12 blind reviews parsed and reported **zero** serious, middle, or
small findings.

| arm | runs | public | hidden | pass | calls | prompt | completion | cost proxy | wall s |
|---|---|---|---|---|---|---|---|---|---|
| E (`repo_task`, plan facts only) | 6 | 6/6 | 6/6 | 6/6 | 8 | 24,566 | 7,619 | $0.0150 | 579.6 |
| M (model-only) | 6 | 6/6 | 6/6 | 6/6 | 6 | 3,678 | 1,220 | $0.0024 | 92.7 |

- One E repetition (`textops_join_words` rep3) used 3 calls (plan/fact
  repair attempts) and 11,063 tokens (9,650 prompt + 1,413 completion); the
  other E runs used 1 call each.
- Blind-review overhead (separate): E results 6 reviews, 10,950 prompt +
  1,574 completion tokens, 135.3 s model wall, $0.0046 proxy; M results 6
  reviews, 4,635 + 515 tokens, 51.4 s, $0.0017 proxy.
- All final repositories were independently rerun after the job: 12/12 pass
  `python3 -m unittest discover -s tests -q` and the hidden script.
- **The verified serious bug**: `verification-probe`'s finding is genuine for
  the unchanged buggy `winstats` baseline (`best = 0` yields `[0,0]` for
  `[-2,-5]`, violating the spec), and its repro exits 1 on the result and 0 on
  the reference. The actual M winstats results (reps 1-3) all initialized
  `best` to `xs[0]` (or started `out` with `xs[0]`) and passed the hidden
  negative-input cases, so that bug is fixed in the measured M rows; hidden
  coverage was not weak for this case. No current arm result had a confirmed
  fault.
- On these two small tasks E used ~6.6x the total generation tokens
  (32,185 vs 4,898), ~6.3x the proxy cost, and ~6.3x the wall time of M, with
  equal pass rates. This does **not** support Goal A's "more for less" claim
  on this tiny bank; it shows the infrastructure works and that task
  difficulty/scope matters. E's generated files include a ~160-line generic
  runtime wrapper; M's are minimal edits.

## What remains

The requested 2-task x 2-arm x 3-repeat run is complete (`evidence/full3x2`).
What remains for a real Goal A blind-review proof is a larger task bank with
more room for faults (harder repo-level fixes/features where hidden tests do
not cover everything), multiple independent reviewers per result, human or
programmatic confirmation of reviewer findings, real billed price rates, and
comparing repeated runs statistically rather than this single 2-task sample.

## Scope and limitations

- Both synthetic repos are intentionally small; E's writer emits a single
  Python source file per target path, so repository change scope is narrow.
- The reviewer is a language model (same endpoint/model), one review call per
  result in this implementation; findings are model judgments, not human
  proof. Repro confirmation checks reproducibility against one reference file,
  not every possible semantics bug.
- `cost_usd` is a token-based proxy at stated rates; this local AMD model has
  no per-token bill. Time and tokens are measured, not inferred.
- Full 3x2 runs take tens of minutes because E's facts workflow calls the model
  with long thinking; use `bg-run` and `--resume` to resume interrupted tags.


## Live context-gate evidence

`evidence/context-live/` records one live E/M repeat of `textops_join_words`:
both arms passed public/hidden plus all six context probes and reviewers
reported zero findings with `context_checklist: 1` in their review rows.


## Local zero-provider backend

`run.sh` preserves existing `REASON_LIVE_API`/`REASON_LIVE_URL`/
`REASON_LIVE_MODEL`/`REASON_LIVE_EFFORT` overrides. Run it through
`coding/workflow/bugyguard_local.sh` to use a loopback llama.cpp/Bonsai GGUF
server; no provider key is used and `REASON_LIVE_API=local` makes the runner
record the local model and zero provider pricing/cost. See
`coding/workflow/LOCAL_MODEL.md` and
`goals-amd/autonomous/local-backend/`.
