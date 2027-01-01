# coding/workflow — bugyguard, the general reasoning coding tool in Cocolog

A **prompt-driven** six-stage reasoning workflow. Any task prompt that
describes a function task (the task text `coding/plan` already reads, e.g.
`triangle_kind(a: int, b: int, c: int) -> int: ...`) goes through all six
stages with **no task-specific domain file**:

```
prompt -> knowledge acquisition (model facts only)
       -> formal representation (sheets + IR program)
       -> transformation construction (IR written to Cocolog/Python/C)
       -> proof obligations (IR check + examples + edges)
       -> execution against reference (written programs on the examples)
       -> counterexample analysis (faults/mismatches/repair log)
```

The model supplies facts/definitions *only*; the reasoning rules build the
program IR and the Cocolog, Python, C and Cicilang C writers emit the sources. This
generic path is `prompt_workflow.pl` with CLI `run_prompt.pl`, and the
endpoint's method B calls its `workflow_derive_one/4` bridge so an OpenCode
session through the reasoning endpoint uses the same generic workflow.

```sh
../cocolog/cocolog -s coding/workflow/run_prompt.pl -- \
    --prompt "triangle_kind(a: int, b: int, c: int) -> int: ..." \
    --out /tmp/prompt-wf --method derive --repairs 2 --write-dir /tmp/workspace
```

The endpoint exposes the same prompt path as bugyguard at `POST /v1/bugyguard/code` (alias `/v1/code`)
(`coding/endpoint/httpd_core.pl`): it runs `workflow_prompt_run/3` and
returns the generated source files in its JSON reply, with the model used
only for knowledge acquisition. Example and fields are in
`coding/endpoint/README.md`.

`run_prompt.pl` writes `knowledge.json`, `formal_representation.json`,
`transformations.json`, `proof.json`, `execution.json`, `counterexamples/`,
`evidence.json`, `workspace_verification.json` (when `--write-dir` is set),
`patches/` (unified diffs when `--replace` overwrites a workspace file),
`tests.json` / `tests.log` (external test command), `cache.json` (verified
knowledge cache status), `counterexample_analysis.json`, `report.json`, and
the source files for the requested targets (`--targets cocolog,python,c`;
`cicilang` is the opt-in Cicilang C mode, built by `bin/cicilang` with
Cicilang's ccllib standard library when its checkout is available).
`evidence.json` records provenance honestly: definitions/facts checked
against model-supplied examples are `consistent` (`independent: false`), not
`verified`; compiled target checks are `target_equivalent`; configured passing
external tests are `externally_verified` (missing tests are
`not_configured`); `semantic_review` is `not_run` until the separate semantic
reviewer runs; contradictions are `rejected`. `quality` carries
`generation_pass`, `internal_consistency_pass`, `acceptance_pass`,
`external_test_status`, `test_pass` (false when tests are not configured) and
a `verification` object. `tests.json` records `configured`, `status`
(`passed`/`failed`/`not_configured`/`skipped`), `independent` and `pass`;
missing tests are never treated as passing verification. A caller can supply a task charter with `--charter-file FILE` (or
`charter(Json)` in Cocolog) to skip model charter extraction. Workspace
writes are conflict-safe: a differing existing file is reported as a conflict
and left untouched unless `--replace` is given; unchanged files are `same`.
To add a function to an existing source file without clobbering its other
code, `embed(true)` / `--embed` inserts (or updates) a comment-marked block
`bugyguard:begin NAME` ... `bugyguard:end NAME` (syntax per target) and saves
a diff; an unterminated block is a conflict. Targets may be placed at custom safe relative paths with `paths(Json)` or
`target_path(Target, Path)` / CLI `--python-path` `--c-path`
`--cocolog-path` / bundle per-task `paths`; nested directories are created
under artifacts, workspace, backups and patches, and absolute or `..` paths
are refused. Every execution and workspace
verification also runs up to 256 generated boundary edge calls from the
sheets against the IR reference (reported as `edge_cases` /
`edge_cases_skipped`), not only the sheet examples; use
`check_edges(false)` / `--no-edges` to skip edge checks and `edge_limit(N)` /
`--edge-limit N` to cap compiled edges. `random_cases(N)` / `--random-cases N`
and `random_seed(S)` / `--random-seed S` add deterministic pseudo-random
inputs within parameter types/ranges through the same target/workspace
differential check (`random_cases` / `random_cases_skipped`). Method B budget controls
`questions(N)`, `probes(N)`, `infer(Bool)`, `infer_seconds(S)` are exposed as
options, endpoint fields and CLI flags and recorded in `quality.limits`,
`knowledge.json` and `proof.json`. The cache under
`~/.local/state/bugyguard/cache` can be inspected or cleared with
`coding/workflow/bugyguard_cache.pl -- [--dir DIR] [--list|--stats|--clear]`.
External test failures can drive a bounded fact-repair loop with
`test_repairs(N)` / `--test-repairs N`: the model supplies corrected method-A
sheets only, which are validated and rerun after restoring the workspace
snapshot; `repairs.json` records requested/used attempts, faults, reply and
failure test evidence, and repair model tokens are counted in the final run. Before writing workspace
targets, existing files are snapshotted to `backup/` and `backup.json`;
`rollback_on_failure(true)` / `--rollback-on-fail` restores old files and
removes new ones when a run fails, writing `rollback.json` and recording
`rolled_back` in quality and history. Every workspace run probes the enclosing
git repository into `git.json`; `commit_message(Text)` / `--commit-message MSG`
commits applied files after a passing run and records `git_committed` plus the
commit hash in quality and history. Failed runs skip the commit. `sheets(Json)` /
`sheet_file(File)` / `--sheet-file FILE` supplies method-A plan sheets
directly, running the plan, proof and execution stages offline with zero
model calls and reporting `knowledge_source=supplied` (invalid sheets fail
with explicit faults). Verified plans are cached under
`~/.local/state/bugyguard/cache/` (override
`BUGYGUARD_CACHE_DIR` / `cache_dir(Dir)` / `--cache-dir`, disable with
`cache(off)` / `--no-cache`, force with `refresh_cache(true)` /
`--refresh-cache`); a cache hit rebuilds and rechecks the program with zero
model calls and reports `knowledge_source=cache`. `test_cmd(Cmd)` /
`--test-cmd CMD` runs a shell command in the workspace after apply (timeout
`test_timeout(Ms)` / `--test-timeout`); its exit status is `test_pass` and a
failure is preserved as a counterexample. Runs append a JSON line to
`~/.local/state/bugyguard/history.jsonl` (`--history-file FILE` to override,
`--no-history` to disable; `BUGYGUARD_HISTORY` env works too).

`bugyguard.pl` is the tool's CLI; `run_prompt.pl` is kept as an alias. A free-form prompt without a signature line first gets a model-extracted `charter.json` (function, types, description; status `proposed`) and is then converted to the canonical task text planning uses.

Repository task charters: `coding/workflow/bugyguard_task.pl --
--file task.json` runs `workflow_repo_task_run/3` with `id`, `objective`,
`repo`, `test_cmd`, revision baseline, optional NOTDONE `select` item,
single `prompt` or `tasks`, workspace/commit options and writes
`charter.json`, `selection.json`, `discovery.json`, `acceptance.json` and
`task.json` closure evidence around the bundle/test/commit pipeline. Discovery
records tracked files, task symbols, target files, related reference files,
test files and dependency/build manifests. The primary semantic analyzer is
Cocolog-native (`coding/workflow/repo_intel.pl`): it reads tracked `.pl`
source with Cocolog's term reader, extracts predicate definitions and body
calls by control-construct traversal, resolves local/global calls, links
tests to predicates and reports impact plus confidence, completeness and
uncertainty (`analysis: cocolog_clause_graph_plus_lexical`, names of
non-Cocolog files only lexical fallback). Existing lexical fields
(`lexical_symbol_import_graph` data such as `languages`,
`symbol_definitions`, `references`, `reference_counts`, `imports` and
`impacted_files`) remain for compatibility. Discovery now has an explicit
`pass` and failure artifact; a discovery exception or unreadable git tree
aborts the task before edits instead of continuing with empty data. Paths supplied in specs (`write_dir`, `paths`,
`notdone_file`, patch files) are canonicalized with `realpath -m` and must
remain inside the repository; `..` traversal, outside absolute paths and
symlink escapes fail before execution. Repository tests/acceptance remain the
authoritative external boundary; shell commands are trusted task
configuration protected by endpoint authentication and explicit dry-run
opt-out. `acceptance` runs the base
`test_cmd` plus extra commands/named `{cmd, expect_exit}` checks before commit
through a generated wrapper, recording per-check logs and pass/fail in
`acceptance.json`; `acceptance_parallel: true` launches independent checks in
background and waits while preserving every log/rc/expect check; any failed
check fails the task and skips commit.
`test_repairs(N)` repairs a repository task whose tasks derived but whose
external test/acceptance matrix failed: the failing check command/exit/log
tail drives the same bounded fact-repair question (model supplies corrected
method-A sheets only), task snapshots restore the workspace, corrected sheets
update the failing task (single task or one matched by name in the failing
output), and the bundle/acceptance reruns up to the budget; accepted attempts
can commit, rejected attempts leave the task failed and still count the call.
`repairs.json` records requested/used attempts and failing evidence; closure,
charter, quality and endpoint/CLI expose `repairs`.
`workflow_regressions_run/2` (`coding/workflow/regression.pl`) manages the
persistent regression store: `action(stats)` summarizes entries/invalid/
matched and repo/task groups, `action(list)` shows filtered records (repo,
task_id, limit), `action(clear)` removes matching records while saving
`<file>.bak` and writing the remaining records, and `action(replay)` runs
matching stored commands from `repo(Path)` (with optional `task_id`, `limit`,
`timeout_ms`) recording `replayed`/`replay_passed`/`replay_failed` and
`replay` rows with expect/exit/pass/log tail (overall pass requires every
replayed command to match its expected exit). `action(export)` writes
filtered matching records as JSONL to `export_file` (reporting
`export_file`/`export_exists`/`exported`); `action(import)` validates
`import_file` JSONL records atomically, dedupes by `(repo, task_id, command,
expect_exit)` against existing rows and within the file, appends new records,
backs up an existing store to `<file>.bak` before changes, and reports
`import_file`/`import_exists`/`import_scanned`/`imported`/
`import_duplicates`/`remaining` (repeat import is a no-op). Missing repo/path
or invalid transfer inputs are explicit errors; writes `summary.json`; CLI
`coding/workflow/bugyguard_regressions.pl -- ... [--replay]
[--export|--import --export-file FILE|--import-file FILE] [--timeout-ms N]`;
endpoint `POST /v1/bugyguard/regressions`.
`regressions: true` (alias `regression`) enables the persistent regression
acceptance corpus: stored failing checks for the same repository and task id
are loaded from `regression_file` (default
`~/.local/state/bugyguard/regressions.jsonl`, env `BUGYGUARD_REGRESSIONS`) and
appended as `regression-N` acceptance checks, while new failing non-base
checks and repair-attempt failures are recorded/deduped with command,
expected/actual exit, log tail, revision and source run. `regressions.json`
records loaded/added/checks/recorded counts and is embedded in closure,
charter, quality, endpoint/CLI and checked by `regressions_artifact` review.
`review_gate: true` / `review: true` gates repository task delivery on
independent review: the bundle defers its commit, initial closure is reviewed
first, accepted runs commit applied files and update closure/report/git/revision
evidence, and rejected runs fail (`review gate rejected: N failed check(s)`),
skip the commit and restore snapshots when `rollback_on_failure` is set.
Closure and endpoint/CLI carry a `review` summary (`gate`, `accepted`,
`verdict`, `passed`, `failed`, `findings`) and `review.json` when run; repo
review checks `review_gate_artifact`.
Repository tasks default to `dry_run: true`, `review_gate: true` and
`rollback_on_failure: true`; pass `"dry_run": false` (or option
`dry_run(false)`) to explicitly authorize direct target delivery. `dry_run`
requires a clean target repository, clones it to `<artifacts>/work/repo`,
maps the workspace and relative `write_dir` into the clone, and runs the
bundle, tests and acceptance checks there without committing. The target
repository is left untouched; closure/charter/quality record `dry_run`,
`target_unchanged`, `work_repo`, `workspace`, `target_workspace`,
`patch_apply_dir` (empty for repo root, relative subdirectory otherwise) and
`git_committed: false`. The generated `changes.patch` applies to the target
repository root with `git apply`, or under `patch_apply_dir` for a
subdirectory workspace.
`POST /v1/bugyguard/task` is the endpoint route.

Semantic adversarial review is separate from closure review:
`coding/workflow/semantic_review.pl` (`workflow_semantic_review_run/3`, CLI
`coding/workflow/bugyguard_semantic.pl -- --run DIR [--out FILE]
[--probe-limit N]`, endpoint `POST /v1/bugyguard/semantic`) generates new
deterministic inputs from the program IR, compares them with generated targets
via the compiler drivers, checks the configured external test status and
writes `semantic_review.json` (refreshing an existing manifest). Statuses are
`adversarially_reviewed` (new probes agree and external tests pass),
`consistent_only` (probes agree, no external oracle),
`externally_verified` (repository tests/acceptance freshly re-run and pass,
no generated probes), `rejected` or `not_verified`, with `unresolved_risks`.
Trust is explicit and separated: `independent_execution` (reviewer actually
executed probes or re-ran the external gate), `independent_oracle` (an
external test/specification outside the model-derived IR approved it), and
`external_acceptance` (`passed`/`failed`/`not_configured`). The compatibility
field `independent` is `independent_oracle`; `consistent_only` reports
`independent_execution: true`, `independent_oracle: false`,
`independent: false`, never independent acceptance. Repository semantic
review re-runs the reported test/acceptance commands in the workspace and
rejects changed results; workspace-less runs are `not_verified`. Closure
review checks artifacts and claims and does not imply semantic correctness. Failed prompt
calls/tests also persist executable reproductions:
`counterexamples/regressions.json` + `counterexamples/python-regressions.py`
for failing Python calls and `counterexamples/reproduce-test.sh` for a failing
external test command; `counterexample_analysis.json` lists them under
`executable_regressions`.

NOTDONE board and selection intake: `coding/workflow/notdone.pl`
(`workflow_notdone_run/2`) parses top-level `-`/`*` items plus indented
continuation lines from a NOTDONE markdown file (`file(File)` or
`repo(Repo)` -> `NOTDONE.md`), each with `index`, SHA-256 `id`, physical
`line`, `lines`, `title` and `text`. `action(list)` lists items with optional
case-insensitive `query` filter, `id`/`index` and `limit`;
`action(select)` selects by `query`, `id` or `index` and fails explicitly
when unmatched or when no selector is given. Summary fields include `file`,
`file_exists`, `file_lines`, `total`, `matched`, `count`, `items`,
`selected`, `error` and `summary.json`. CLI:
`coding/workflow/bugyguard_notdone.pl -- [--repo PATH|--file FILE]
[--list|--select] [--query TEXT] [--index N] [--id HASH] [--limit N]
[--out DIR]`; endpoint: `POST /v1/bugyguard/notdone`. Repository task specs
with `select` may omit `objective` and `prompt`: the selected item text is
used as the effective objective/prompt for the task bundle (works offline
with supplied sheets), and selection evidence remains in `selection.json`,
closure and review `selection_artifact`. Specs also accept `select_id`
(SHA-256 item id from the board) and `select_index` (1-based item number),
resolved through the board parser; selection evidence adds `id`, `index`
and `title` and records a nonempty query descriptor (`id:<hash>` or
`index:<n>`). Missing selectors fail with `NOTDONE selection was not found`.

Task bundles: `coding/workflow/bugyguard_tasks.pl -- --file bundle.json`
runs a JSON `{"tasks":[{"prompt":..., "name":..., "charter":..., "sheets":...,
"method":..., "targets":..., "replace":..., "embed":...}, ...]}` list with
shared `--write-dir`, `--targets`, `--test-cmd`, `--rollback-on-fail`, cache
and history options. Each task gets its artifact directory `tasks/task-N/`;
the bundle writes `report.json` and `git.json`, runs one bundle-level test
command, stops on the first failed task, and on failure restores the earliest
workspace snapshots across tasks when rollback is enabled. `--commit-message
MSG` / `commit_message(Msg)` commits all applied task files after the bundle
test passes; failed tests skip commit and preserve their log tail under
`counterexamples/` and in `test.log_tail`. `workflow_bundle_run/3` is
the Cocolog entry point; `POST /v1/bugyguard/tasks` is the endpoint route.

Unified change patches: each run with a workspace writes `changes.patch`
and `patch.json` (`enabled`, `path`, `bytes`, `files`, `skipped`). New files
diff from `/dev/null` (`old: added`); replaced and embedded files diff from
the snapshot taken before writing (`old: modified`), with each row naming
`file`, `target`, `old`, `status`, workspace `path` and `diff_chars`. The patch
applies from the workspace root (`git apply changes.patch` or
`patch -p1 < changes.patch`). Prompt quality reports `patch`; bundles combine
task patches in order with a `task` index on each row; repository task closure,
charter and quality carry the bundle patch; CLI output prints the patch path.
Runs without `write_dir` write a disabled empty patch artifact.

Artifact manifest: `coding/workflow/manifest.pl` (`workflow_manifest_run/2`)
computes recursive sorted SHA-256/size rows for an artifact directory
(excluding the manifest itself). `action(create)` writes `manifest.json`
(default `<dir>/manifest.json` or `manifest(File)`) with tool/kind/version/
root/created/algorithm/file_count/total_bytes/files; `action(list)` prints
current rows without writing a manifest; `action(verify)` compares current
files against the manifest and reports `verified`/`missing`/`changed`/`extra`
counts and path lists (`pass` false with explicit error on any mismatch,
missing manifest or missing directory); `action(diff)` compares current files
against `base(File)`/`base(Dir)` (a base directory resolves to its
`manifest.json`), reporting `base`, `base_exists`, `base_file_count`,
`base_total_bytes`, current `file_count`/`total_bytes`,
`added`/`removed`/`changed`/`unchanged`, `identical`, and
`added_files`/`removed_files`/`changed_files` plus existing aliases; diff
passes when the base is valid even with differences, and fails explicitly for
a missing/unreadable/malformed base or missing base option. `ignore(Files)`
(CLI `--ignore PATH`, endpoint `ignore` list) excludes relative paths from
all scans and manifest rows and is reported as `ignored`. Writes `summary.json` when `out(Dir)` is
set. Independent review detects `<run>/manifest.json` when present and adds
`manifest_artifact`, verifying with `ignore(['review.json'])` so review's own
output does not count as an extra file; runs without a manifest keep the
existing check set. Repository tasks, patch apply, patch batch and campaigns
accept `manifest: true` in their spec/body (or workflow `manifest(true)`) to
automatically create `<out>/manifest.json` after all artifacts exist; report
quality carries `manifest: {created, file, file_count}`, endpoint replies
include top-level `manifest`, and CLIs print a manifest line. Prompt/bundle
runs can be sealed with `review --manifest`. CLI:
`coding/workflow/bugyguard_manifest.pl -- [--run DIR|--dir DIR]
[--manifest FILE] [--ignore PATH] [--base FILE] [--create|--verify|--list|--diff]
[--out DIR]`; endpoint: `POST /v1/bugyguard/manifest`.

Benchmark campaigns: `coding/workflow/campaign.pl`
(`workflow_campaign_run/3`) runs a JSON suite of prompt, repo-task, model-only
(`kind: m`) and paired E/M (`kind: pair`, expanded to an E prompt task plus an
M model-only task sharing `test_cmd`/paths) specs
`repeat` times with per-task independent review (default on for E), optional
cache and optional baseline `campaign.json`. M tasks call the model once for
a complete program (`m_prompt`, `language`, `path`, optional `m_system`),
extract fenced or raw code, write it to the workspace, run `test_cmd` and
record reply/chars/tokens/time; pair summaries compare E vs M pass@1, runs,
tokens and seconds. Rows record pass/review verdict,
quality flags, cases right/total, examples/edges/random, calls/prompt/
completion tokens, model/total seconds, review passed/failed/total/findings
and artifacts; per-task summaries aggregate repeats, `pass_at_1` and review
counts/sorted findings; totals sum quality, tokens, time, repairs and review
counts/findings; top-level `review_metrics` mirrors review totals. Outputs
`campaign.json`, `campaign.md` (with a `Review findings:` list),
`rows.jsonl` and per-run artifacts under `runs/`; a baseline gives per-task
and aggregate pass/tokens/seconds/cases/review_failed deltas. Rows carry a
SHA-256 `task_hash` of the task spec. `resume` / `resume(File)` / `--resume
FILE` reuses accepted passing rows from a previous `campaign.json` when
`(index, repeat, arm, kind, name, task_hash)` match and their artifact
directory exists (reused rows gain `resumed_from`, keep old artifact paths
and create no new runs); missing, failed or changed tasks rerun. When the
resumed campaign has a sibling `manifest.json`, it is verified first with
`review.json` ignored: `verified` allows reuse, `missing` preserves legacy
directory-based reuse, and `failed` forces every row to rerun without a
`resumed_from` marker. The campaign `resume` summary reports `file`,
`previous_rows`, `reused`, `rerun`, `total_rows`, `manifest`,
`manifest_status` (`verified`/`missing`/`failed`), `manifest_error` and
`manifest_file_count` (null without resume); CLI/markdown print the resume
counts and manifest status, and campaign review (`campaign_resume`) validates
the summary, re-verifies verified manifests, and rejects forged status.
Task-name filters `only` / `skip` (spec list or comma string, `only(List)`/
`skip(List)`, CLI `--only NAMES` / `--skip NAMES`, endpoint fields) run a
subset of expanded tasks while preserving original task indices (rows,
summaries and resume-by-index stay compatible), report
`filters: {only, skip}`, print filter context in CLI, and fail explicitly
when no task remains. `fail_fast: true` / `fail_fast(true)` / CLI
`--fail-fast` / endpoint `fail_fast` stops after the first rejected task row,
reporting `fail_fast`, `stopped_early`, `expected_tasks = task_count*repeat`
and zero-run summaries for unrun tasks; campaign review accepts these stopped
campaigns as internally consistent. A task that fails before writing a report
(for example an unreadable charter after retries) is recorded as a failed row
with a minimal failed report instead of aborting the campaign; a prompt whose
charter extraction fails now returns a failed report with a rejected
`charter.json` artifact rather than failing the predicate. `min_pass_rate` (number 0..1, default 1;
spec field, workflow option, CLI `--min-pass-rate`, endpoint field) lets a
complete campaign pass when `pass_rate = round(passed/total, 4)` meets the
threshold; results record `pass_rate` and `min_pass_rate`, a fail-fast
stopped campaign still fails, invalid values fail explicitly, and campaign
review validates the gate agreement. CLI: `coding/workflow/bugyguard_bench.pl
-- --file SUITE.json [--repeat N] [--baseline FILE] [--resume FILE]
[--only NAMES] [--skip NAMES] [--fail-fast] [--min-pass-rate R]
[--no-review] [--out DIR]`; endpoint:
`POST /v1/bugyguard/bench`.

E-vs-M programming task bank: `coding/workflow/suites/evm_tasks.json`
contains 30 curated tasks in ascending difficulty — 6 easy, 8 medium, 8 hard,
6 expert, 2 master — covering arithmetic, booleans, comparison, number theory,
bitwise, geometry, logic, strings, lists, data structures and databases, each with an E prompt, M prompt,
4–8 Python assertions and a reference solution.
`coding/workflow/bench_suite.pl` (`workflow_bench_suite_run/2`) lists/filters
tasks (`action(list)`, filters `difficulty`, `category`, `id`, `limit`),
exports a ready campaign pair suite (`action(export)` writes
`<out>/suite.json`, generated `<out>/tests/<id>.py` and `summary.json`),
validates reference solutions against generated tests (`action(validate)`),
analyzes a completed campaign (`action(report)` with `campaign(File)`): joins
campaign rows to bank difficulty/category, reports E/M runs/passes/rates and
token/time deltas by difficulty, category and task, lists failures with
review findings and unmatched names, and writes `<out>/report.json`,
`<out>/report.md` and `summary.json`; or runs the whole pipeline in one step
(`action(run)`): exports selected tasks, runs the campaign with optional
`resume(File)`/`fail_fast(Bool)`/`review(Bool)`/`cache(Bool)`/`manifest(Bool)`,
then writes report JSON/markdown/summary and refreshes the manifest over the
final artifacts. Task-bank JSON entries may optionally set `method` (`derive`
default or `plan`) and `sheets` for supplied-sheet E tasks.
CLI `coding/workflow/bugyguard_suite.pl -- --action list|export|validate|report|run
[--difficulty D] [--category C] [--id ID] [--limit N] [--campaign FILE]
[--resume FILE] [--fail-fast] [--out DIR]`; run an exported suite with
`coding/workflow/bugyguard_bench.pl -- --file <out>/suite.json`; endpoint
`POST /v1/bugyguard/suite` accepts `campaign`/`campaign_file`,
`resume`/`resume_file`, `fail_fast`, `review`, `cache` and `manifest`.
Master tasks carry stronger invariant/mutation tests: `btree_master` has 30
entries including an independent level/node/occupancy/bounds checker after
every insert and delete for t=2,3,4; `mvcc_acid` has 45 entries including an
80-round randomized two-transaction snapshot-isolation/conflict/reference-model
loop. Bounded master evidence is recorded in
`~/cocolog-bench/bugyguard-master-bounded-20261228-204305/` (0/4 passed:
class tasks are outside the current derive IR/charter type system and M
generated faulty code).

Master task contract artifacts: `coding/workflow/master_contract.pl`
(`workflow_master_run/2`) reads `coding/workflow/suites/master_contracts.json`
and the master tasks in `evm_tasks.json`; actions `list`, `export`,
`validate`, `run` write per-task `spec`, `invariants`, `transformations`,
`obligations`, `facts`, `ir`, `tests` and `report` JSON files, generated
`tests/<id>.py` and `summary.json`. Reference solutions are validated against
the strengthened suite in a temporary work directory and removed. Facts are
marked `consistent` with `independent: false`; the IR artifact records
`python_class_contract` and the current derive IR limitation. CLI
`coding/workflow/bugyguard_master.pl -- --action list|export|validate|run
[--id TASK] [--out DIR]`; endpoint `POST /v1/bugyguard/master`.

Run history ledger: `coding/workflow/history.pl`
(`workflow_history_run/2`) reads the history JSONL file (default
`~/.local/state/bugyguard/history.jsonl`, env `BUGYGUARD_HISTORY`, or
`history_file`/`--file`) and summarizes entries, invalid lines, pass/fail,
calls/prompt/completion tokens, model/total seconds, cache/source counts,
per-kind aggregates (with averages/cache hits), review/repair/regression
totals, pass rate, dry-run totals (`dry_runs` total/passed/failed) and
recent rows. Optional filters `kind(K)`, `repo(R)`, `task_id(T)`/`task(T)`,
`dry_run(Bool)`, `pass(Bool)`, `since(Ts)`, `until(Ts)` filter valid entries
before aggregation and report `scanned`, matching `entries`, `filtered_out`
and active `filters`; recent rows follow the filtered set. Writes
`history.json`. `action(clear)` removes valid entries matching the active
filters, saves the original bytes to `<file>.bak`, preserves non-matching
valid entries and invalid lines, and reports `removed`, `remaining`,
`remaining_lines` and `backup_path` (no-match/missing-file are no-ops).
`action(list)` returns matching valid raw entries in `records` (limited by
`limit`, input order); `action(export)` writes all matching valid entries
(ignoring limit) as JSONL to `export_file` and reports `export_file`,
`export_exists`, `exported` (missing/unwritable export_file fails; missing
history exports empty JSONL). CLI: `coding/workflow/bugyguard_history.pl --
[--file FILE] [--out DIR] [--limit N] [--kind KIND] [--repo PATH]
[--task ID] [--dry-run|--not-dry-run] [--pass|--fail] [--since TS]
[--until TS] [--action stats|clear|list|export|--stats|--clear|--list|--export]
[--export-file FILE]`; endpoint: `POST /v1/bugyguard/history`. Repository task runs
append a `kind: repo-task` history record (task id, objective, dry-run/test/
acceptance/review/repair/regression/git/tokens/seconds); prompt history
records `kind: prompt`.

Patch application: `coding/workflow/patch_apply.pl`
(`workflow_patch_apply/3`) applies a source run's `changes.patch` to a clean
target git repository. By default the source run must pass independent review
first (`review_source: true`, alias `require_review`; `review_source: false`
bypasses and records it as skipped); the accepted review is written to
`source-review.json` and embedded as `source_review` /
`source_review_required` in the closure and CLI output. `review_gate: true` /
`review: true` gates delivery on independent apply-closure review: the initial
commit is deferred, accepted runs may then commit and refresh closure/git/
revision evidence, and rejected runs fail (`review gate rejected: N failed
check(s)`), skip the commit and restore snapshots when `rollback_on_failure`
is set; `review.json` and the `review` summary are embedded in closure and
CLI, and apply review checks `review_gate_artifact`. `dry_run: true` /
`preview: true` applies and tests the patch inside an isolated clone under
`<out>/work/repo` without committing; closure/CLI/endpoint record
`dry_run`, `work_repo`, `target_workspace`, `target_unchanged` and `workspace`,
the target repository stays untouched, `review_gate` composes with preview,
and apply review checks `dry_run_evidence`. `apply_dir` defaults
to the source repo-task closure's
`patch_apply_dir` (or the repo root) and can be overridden;
`regressions: true` / `regression: true` with `regression_file` loads and
replays stored failing checks for the target repository and task id (spec
`task_id` or source repo-task closure, else `apply`), and records failing
non-base checks back into the persistent JSONL store (`regressions.json`
artifact/closure/endpoint/CLI, review `regressions_artifact`); touched files are
snapshotted under `backup/`, `git apply --check` runs before `git apply`,
applied files are compared with source workspace files when available,
optional `test_cmd` and `acceptance` checks run through the acceptance wrapper,
and `commit_message` commits applied files on success. On failure,
`rollback_on_failure(true)` restores existing files and removes new ones.
Artifacts: `apply.json`, `report.json`, `source-review.json`,
`regressions.json`, `tests.json`, `test.log`, `acceptance.json`, `git.json`,
`rollback.json`, `backup.json`, `patch.json`,
`changes.patch`; CLI: `coding/workflow/bugyguard_apply.pl -- --file SPEC.json
[--out DIR]`; endpoint: `POST /v1/bugyguard/apply`.

Patch batch apply: `coding/workflow/patch_batch.pl`
(`workflow_patch_batch_run/3`) applies a `runs` list of source runs
atomically. Each source patch is validated and independently reviewed
(`review_source`/`require_review`, default true), then applied sequentially
inside a staging clone under `<out>/work/repo` to prove composition and build
one combined `changes.patch`/`patch.json`. The combined patch is applied once
to the clean target with snapshots under `backup/`, verification against
staging files, tests/acceptance/regressions, optional commit and full
rollback on failure. `runs` entries may be strings or
`{"run":..., "apply_dir":...}` objects; absent overrides inherit each source
repo-task closure's `patch_apply_dir`, and `test_dir` selects the test
working directory (defaults to the common apply dir or repo root).
`dry_run`/`preview` runs only inside the clone and leaves the target untouched.
`review_gate: true` / `review: true` defers the combined commit until the
initial batch closure passes independent review: accepted runs commit and
refresh closure/git/revision/status evidence, rejected runs fail (`review gate
rejected: N failed check(s)`), skip the commit and roll back when
`rollback_on_failure` is set; the `review` summary and `review.json` are
embedded and apply review checks `review_gate_artifact` alongside
`batch_evidence`.
Closure/CLI/endpoint (`POST /v1/bugyguard/batch`, CLI
`coding/workflow/bugyguard_batch.pl -- --file SPEC.json`) expose
`kind: patch-batch`, `source_runs`, `source_count`, per-source `sources`
rows, combined patch/files and review/regression/dry-run evidence; artifacts
include `source-review-N.json` and `sources.json`; review mode `patch-batch`
adds `batch_evidence`.

Independent review: `coding/workflow/review.pl` (`workflow_review_run/3`)
reads a completed run directory (prompt, bundle, repository task or patch
apply) and checks its evidence without a model.
Prompt runs cross-check report flags against `proof.json`, `execution.json`,
`workspace_verification.json`, `transformations.json` (including workspace
file contents and embed markers), formal/knowledge artifacts, `evidence.json`
(no rejected facts), `tests.json` and logs, counterexample analysis,
`git.json` and the actual commit object/tree in the repository (with the
write-dir path prefix). Bundle runs also match each task row against its
task report and recursively review every `tasks/task-N/` directory.
Repository-task runs additionally verify closure agreement, acceptance
checks including log files and regenerated `.rc` return codes, discovery,
selection, charter and repository revisions. Patch-apply runs check the
source review artifact, batch source reviews/evidence, regression corpus
artifact, dry-run preview evidence (target/clone revisions, paths and
untouched target), applied files against
source workspace content, tests, acceptance, rollback and real git commit
evidence. Campaign runs (`campaign.json` present) use mode `campaign` and
check `campaign_pass`, `campaign_rows` (`rows.jsonl` equality and row
shape/artifact/review arithmetic), `campaign_reviews` (row review fields vs
each run's `review.json`), `campaign_summaries`, `campaign_totals` and
`review_metrics`, `campaign_pairs` (E/M deltas), `campaign_resume`
(`resumed_from` rows vs resume counts) and `campaign_artifacts`. The review writes `review.json`
(`mode`, `verdict: accepted|rejected`, `claimed_pass`, per-check results,
counts, findings) and can be invoked with `coding/workflow/bugyguard_review.pl
-- --run DIR [--out FILE] [--manifest]`; a failed check or a failed run
yields `rejected` and exit 1. With `manifest(true)` / `--manifest` /
endpoint `manifest: true`, the review creates/refreshes
`<run>/manifest.json` after writing `review.json`, sealing the review output
included; quality/reply add `manifest_created`, `manifest_file` and
`manifest_file_count`.

The older domain-adapter engine (`workflow.pl` + `domains/*.pl`) is kept as
concrete state-machine examples (`btree`, `counter`, `mvccs`, ...) and
regression tests; those domain files are **not** needed for the general
prompt path.

## Stages and artifacts

| stage | what the engine does | artifact |
|---|---|---|
| 1 knowledge acquisition | asks a model (library(reasoning/live), OpenAI-compatible backend) for definitions, invariants and rules as JSON matching the domain schema; validates with the domain and re-asks with the exact faults; never asks for code. Falls back to the domain's `seed_knowledge` when no model is configured or all rounds fail. | `knowledge.json` |
| 2 formal representation | creates the domain initial state, serializes it, lists the proof obligations and the transition catalogue | `formal_representation.json` |
| 3 transformation construction | builds the operations and reference operations from the acquired knowledge/domain adapter; records explicit atomic transitions (split/merge/borrow/root contraction in the B-Tree example) | `transformations.json` |
| 4 proof obligations | runs proof traces (scripted edge cases + seeded random traces) and checks every obligation after every operation; preserves failures as counterexamples | `proof.json`, `counterexamples/` |
| 5 execution | runs the same traces in the workflow implementation and an independent reference implementation, comparing `observe` outputs | `execution.json` |
| 6 counterexample analysis | preserves a failing state + trace + violated obligations; calls the domain repair rule, applies the corrected transformation, and replays the trace | `counterexample_analysis.json`, `counterexamples/` |

Formula type faults in method B name the smallest failing AST subformula
(for example `[failing subformula: `len(n)` at characters 5-10, line 1, column 5]`),
alongside the formula slot (`formula (value)`, `iterate update 2 (value)`,
`count (where)`, etc.). Source spans are computed by structurally matching the failing subformula
against located source tokens, so equivalent spellings (`quot(x, 2)` /
`x quot 2`, `get(xs, i)` / `xs[i]`, parentheses, negative literals) keep
their exact span. Derive and plan repair questions pull the bracket-named
subformulas into a separate `THE FAILING SUBFORMULAS` list and ask for
corrected definition lines. Formula parsing faults locate the unexpected
token or the formula end when possible. Formula-computation example
mismatches name the failing root formula node and its source span; other
computations list their candidate formula nodes with spans alongside the
example/expected/actual outcome.

Repair questions use a focused correction guide with one `HOW TO CORRECT
THESE FAULTS` remedy per recurring fault (update syntax, state starts,
missing update state, ranges, refusals, facts, or the named formula part).
A loop that runs out of steps also gets a loop-progress diagnosis: when every
control state in the `While` formula can keep its old value along compatible
update branches, Bugyguard names the exact control-state update formula(s)
and span(s) so the model can rewrite those formulas instead of guessing from
all candidate nodes. Complementary branches (`if C then i else i+1` with its
mirror) are not reported as stalls. A mismatch whose outcome is
`out_of_range` names the parameter `RANGE` as the failing part instead of
blaming the formulas.

For an exact loop-update fault, Bugyguard asks the model for only the
corrected failing formula line(s) (`derive_formula_fix`), checks that every
branch actually makes the control state progress, patches those update
formulas in the concept's computation JSON, and rechecks the program. For a
definition/formula fault in an incoming answer or a program check, it asks
only for a corrected `DEFINITION:` line (`derive_definition_fix`), re-reads
it, and preserves the accepted ranges/refusals/facts for the normal repair
loop. Both paths use formula-language replies only, never code. When only example outcomes disagree
with a valid formula, a bounded fact-correction path (`derive_fact_fix`) asks
the model for corrected `FACT:` line(s) from the task meaning and patches the
matching stored facts; formulas and code are untouched.

`report.json` records quality (proof/execution pass, obligations checked,
traces, counterexamples, repairs succeeded), model token usage (`calls`,
`prompt_tokens`, `completion_tokens`, `seconds`), per-stage timings and
wall time, knowledge source (`model` or `seed`), and artifact names.

## Goals A and B

**Goal B — reasoning engineers the software itself.** The reasoning-owned
Cocolog rules own formal representation, transformations, obligations,
reference execution and repair; the model is asked only for the knowledge
fields in stage 1 (or not at all when no model is ready). The engine
records the model's calls/prompt/completion tokens and seconds separately
from reasoning/execution time, and counts counterexamples found and
repaired. This maps to the Goal B capabilities: acquire missing
knowledge, construct an implementation, run independent tests, diagnose
failures, finish.

**Goal A — a coding agent does more with less of the model.** A benchmark
task can expose the same artifacts through the reasoning endpoint:
stage 1 facts/invariants as notes, stage 2 obligations as claim checks,
stage 3 transitions as review obligations, stages 4/5 as deterministic
checks the endpoint runs, and stage 6 failing state/trace as a precise
diagnostic instead of a broad re-prompt. The fair E-vs-M measurement uses
the same task, model, effort and start: E gets the reasoning workflow
artifacts/checks, M gets only the task prompt and model backend. Measure
quality (obligations/reference cases), wall time, model call tokens and
repair rounds.

## Run

From the repository root (`~/reasoning-next`):

```sh
export COCOLOG_LIBRARY="$HOME:$HOME/Projects/GitHub/cocolog/library"
../cocolog/cocolog -s coding/workflow/run.pl -- --problem btree --out /tmp/btree-wf
../cocolog/cocolog -s coding/workflow/run.pl -- --problem counter --out /tmp/counter-wf
../cocolog/cocolog -s coding/workflow/run.pl -- --problem counter-faulty --out /tmp/counter-repair
```

Options: `--problem btree|counter|counter-faulty`, `--out DIR`,
`--steps N`, `--proof-seeds A,B`, `--exec-seeds A,B`, `--repairs N`,
`--knowledge-attempts N`. Exit status is 0 exactly when both proof
obligations and reference execution pass.

To use the local model only for stage 1 (facts, no code):

```sh
REASON_LIVE_API=openai \
REASON_LIVE_KEY=local \
REASON_LIVE_MODEL=bonsai-9b-q2 \
REASON_LIVE_URL=http://127.0.0.1:8080/v1/chat/completions \
REASON_LIVE_EFFORT=none \
../cocolog/cocolog -s coding/workflow/run.pl -- \
    --problem btree --out /tmp/btree-model --knowledge-attempts 2
```

With no model ready (no key and no stub) the domain's seed facts are used
and `knowledge_source` is `seed`.

`counter-faulty` deliberately has a faulty `add` transition; the engine
shows the full stage-6 path: proof fails, the failing state/trace is
preserved in `counterexamples/ce-1.json`, the repair rule derives the
bounded `add` operation, replay passes, and
`counterexample_analysis.json` records the correction.

## Adding any problem/question

Cocolog imports clauses into one namespace, so every domain hook takes the
domain atom as its **first argument**; the engine dispatches by building
`hook(Domain, ...)`. A domain named `foo` defines:

- `domain_id(foo, Id)` and `question(foo, Text)`
- `knowledge_schema(foo, Schema)`, `knowledge_prompt(foo, Prompt)`,
  `seed_knowledge(foo, Knowledge)`,
  `validate_knowledge(foo, Knowledge, Faults)` — JSON facts/rules the
  model must supply, never code; faults are sentences
- `obligation_docs(foo, K, Docs)` with `ob(Name, Description)` terms
- `initial_state(foo, K, State)`, `reference_initial(foo, K, Ref)`,
  `serialize_state(foo, State, Json)`
- `violations(foo, State, K, Violations)` with `v(Name, Message)` or
  `v(Name, Message, Path)` terms
- `operation_names(foo, K, Names)`,
  `operation(foo, Name, State, Args, K, Next)`,
  `reference_operation(foo, Name, Ref, Args, K, Next)`
- `observe(foo, State, Outcome)`, `reference_observe(foo, Ref, Outcome)`
- `generate_trace(foo, Seed, Steps, K, Ops)` with
  `op(Name, json([field-Value, ...]))` terms, and
  `scripted_traces(foo, K, [trace(Name, Ops), ...])`
- `transition_docs(foo, K, Docs)` with
  `doc(Name, Description, Obligations)` terms
- `repair(foo, Counterexample, K, repair(Transition, Explanation))` and
  `repaired_operation(foo, Name, State, Args, K, Next)` for stage 6

Built-in examples:

- `domains/btree.pl` — B-Tree with top-down split insertion and recursive
  delete (borrow left/right, merge, root contraction), compared against a
  sorted-list reference. Obligations: key order, non-root occupancy,
  child count, BST order, equal leaf depth, root contract.
- `domains/counter.pl` / `domains/counter_common.pl` — bounded counter
  with clamping add/remove, proving the engine is not B-Tree specific.
- `domains/counter_faulty.pl` — same counter with a faulty `add` that
  forgets the upper bound, exercising counterexample capture and repair.
- `domains/task_stable_sort.pl`, `domains/task_running_max.pl`,
  `domains/task_word_count.pl` — benchmark tasks from
  `coding/plan/tasks.pl` with their hidden cases (`bench_cases/2`).
  `stable_sort` takes direction and tie facts from stage 1 and validates
  them against the task; `word_count` takes the separator fact from stage
  1; `running_max` keeps input and running maxima and checks them against
  an independent reference.
- `domains/task_mvccs.pl` — the harder `mvccs` benchmark task from
  `coding/bench/tasks.pl`: a multi-version B-tree of minimum degree 2 with
  one writer and snapshot readers (`i`, `c`, `b`, `r`, `p`, `e` command
  lines). Workflow state keeps the committed B-tree and each reader's
  immutable snapshot tree using `btree.pl`'s insertion; the reference
  keeps committed and snapshot sorted key lists; 11 hidden stdin/stdout
  cases come from `bench_task(mvccs, Spec, Cases)`.

To run a new problem, add its file under `domains/`, import it in
`run.pl`, and map `--problem` name to the domain atom.

## Benchmark the workflow as E

E is the reasoning-owned loop with the model backend used as a knowledge
base only (stage 1 facts, never code). `bench.pl` runs the task domains
with their hidden cases, records quality (workflow proof, reference
execution, hidden cases right), wall time and model calls/tokens, and
writes `<out>/summary.json`:

```sh
export REASON_LIVE_API=openai
export REASON_LIVE_URL=http://127.0.0.1:8080/v1/chat/completions
export REASON_LIVE_KEY=local
export REASON_LIVE_MODEL=bonsai-9b-q2
export REASON_LIVE_EFFORT=none
../cocolog/cocolog -s coding/workflow/bench.pl -- \
    --out ~/cocolog-bench/workflow-E-bonsai \
    --tasks stable_sort,running_max,word_count \
    --steps 60 --proof-seeds 101,102 \
    --exec-seeds 201,202,203,204 \
    --repairs 2 --knowledge-attempts 3
```

Task cases are evaluated by `cases.pl` (`wf_cases_check/4`) against the
workflow implementation, after the workflow's proof and reference
execution stages. With no model ready, stage 1 falls back to seed facts
and reports `knowledge_source=seed`; the model arm reports `model` and its
calls/prompt/completion tokens in the line and in `summary.json`.

For the M arm on the same C benchmark task, `bench_m.pl` makes one direct
model call (no reasoning endpoint or loop), writes the C program, compiles
it with clang and runs the task's hidden cases:

```sh
../cocolog/cocolog -s coding/workflow/bench_m.pl -- \
    --task mvccs --out ~/cocolog-bench/mvccs-M-bonsai
```

It writes `spec.txt`, `reply.txt`, `m.c`, `compile.txt` and `result.json`,
with pass/cases right, compile status, model calls/tokens and wall time.

For a `coding/plan/tasks.pl` task with the three language targets, the M
harness `bench_plan_m.pl` makes one direct model call per language and
tests Python, C and Cocolog implementations against the task's hidden
cases:

```sh
../cocolog/cocolog -s coding/workflow/bench_plan_m.pl -- \
    --task triangle_kind --out ~/cocolog-bench/M-triangle_kind
```

It writes `<out>/<lang>/result.json` and `<out>/summary.json`. The E
counterpart is `tools/plan/bench.pl --method plan --repairs 2 TASK`, which
plans one IR and reports cases right for Cocolog, Python and C.

## Repository transformations and autonomous progression

`coding/workflow/repo_transform.pl` (`workflow_repo_transform_run/3`) is a
repository-level existing-code transformation runner: operations
`replace_range`, `delete_range`, `insert_before`, `insert_after` carry file,
span, expected text/digest preconditions, replacement, postconditions and
invariants; it applies them in an isolated clone by default, checks Cocolog
post-edit parsing, writes `repo_ir.json`, `transformations.json`,
`changes.patch`, runs an optional test command and `git apply --check` against
the untouched target. `coding/workflow/autonomous.pl` and
`coding/workflow/bugyguard_autonomous.pl` integrate the existing
reasoning-owned `coding/repo` loop (task selection from open-work list,
rule derivation, repair and repository step) into a scored artifact run
(`summary.json`, `rounds.jsonl`, `report.md`, `test.log`) with zero model
calls in the implementation path. `AUTONOMOUS.md` at the repository root is
the staged plan and honest status record for these capabilities.

## Limits and scope

Bugyguard is proven for bounded function prompts and bounded repository tasks
using supplied sheets or model-extracted facts, plus small multi-file Python
package hardening. Arbitrary large features, open-ended prose/cost tasks and
whole-repository refactors remain outside proven scope. Default-model
free-form derivation works on simple bounded prompts but can need fact
repairs; supplied sheets/offline mode is the deterministic path. Model facts
outside a declared numeric parameter `RANGE` are dropped before sheet
validation, a `RANGE` line may carry several `P is from A to B.` segments
separated by `. ` or `, ` (one per parameter), `else` is accepted as a synonym
for `otherwise` in conditional definitions (with or without a comma), Python
`A if C else B` is read as a conditional, `true when C`/`false when C` are
read as boolean conditionals, and `%`/`mod` are normalized to `rem` in the
model adapter. A valid model definition is kept even when the reasoning's
inference search agrees on sampled inputs (inference is only used when the
model's definition does not read, names unknown concepts, or fails its
facts). Derive/plan prompts require
`if C then A else B`, avoid indented template prose and arithmetic expressions
the model might echo, clarify that H in the forms means the actual head,
forbid arithmetic expressions in FACT arguments, and include a concrete
conditional example and a bounded-range example to avoid contradictory
overflow or syntax faults. Independent
review checks artifacts, closure, tests/acceptance, regressions and manifests,
not semantic compliance with an unexpressed requirement. Endpoint requests
are sequential and campaigns run sequentially; resume recovery reuses sealed
verified rows and reruns after manifest failure. Current release keeps this
bounded scope rather than expanding to Cicilang or open-ended large features.

## Tests

```sh
sh run-tests.sh workflow
```

or directly:

```sh
COCOLOG_LIBRARY="$HOME:$HOME/Projects/GitHub/cocolog/library" \
    ../cocolog/cocolog -s test/workflow.pl
```

The case checks B-Tree and counter workflows, malformed-state obligation
detection, counterexample preservation and repair, knowledge validation,
model knowledge acquisition and repair rounds using
`reason_live_stub/3`, token/usage accounting, the three task domains and
their hidden cases, the benchmark runner's summary, and the CLI exit
statuses. Its `hardening` section runs a real multi-file Python package task
through `unittest discover`, review-gated commit, seeded regression
load/replay, automatic manifest creation/verification, independent review
and a failing real change that rolls back without moving HEAD. The
`bench_suite` section checks the 30-task E-vs-M bank list/filters, validates
all 30 reference solutions, exports hard and master pair suites with
compilable test scripts, exercises campaign report aggregation and the full
export+campaign+report+manifest run action with a supplied-sheet task and
stubbed M code, and exercises the CLI list/export/validate/report paths.

Class-contract kernel: `coding/workflow/class_kernel.pl` and CLI
`coding/workflow/bugyguard_class.pl -- --action run [--id TASK] [--out DIR]`
carry reasoning-owned Python class libraries (`coding/workflow/class_libraries/`)
for the master class tasks (`BTree`, `MVCCStore`), run the bank tests with
zero model calls, and write per-task `solution.py`, `test.py`, `test.log`,
`result.json`, plus `rows.jsonl`, `summary.json` and `report.md`.
`master-all` evidence: 2/2 passed (30 B-tree tests, 45 MVCC tests), model calls 0.

Class backends: `coding/workflow/class_libraries_c/` (C shared-library sources +
ctypes adapters) and `coding/workflow/class_libraries_cocolog/` (Cocolog
predicates behind persistent JSON-line adapters) implement the `BTree` and
`MVCCStore` class contracts. Validate with
`cocolog -s coding/workflow/goals-amd/class_backend_runner.pl --`; evidence in
`coding/workflow/goals-amd/class-backends/` (6/6 rows, 225/225 tests, model
calls 0).

Typed knowledge loop and counterexample diagnosis:

- `coding/workflow/knowledge_loop.pl` (`workflow_knowledge_run/3`,
  `bugyguard_knowledge.pl -- --file SPEC.json --out DIR`) evaluates typed
  claims with provenance/source/version fields using executable experiments
  (the claim is in `BUGYGUARD_CLAIM_FILE`); when candidates are absent an
  `ask` block queries the model for fact-only candidates from a bounded,
  hashed local source excerpt (24 KiB read/1.6 KiB prompt excerpt), counts
  model calls/tokens, and preserves verified facts and rejected hypotheses in
  a deduplicating JSONL ledger.
- `coding/workflow/counterexample.pl` (`workflow_counterexample_run/3`,
  `bugyguard_counterexample.pl -- --file SPEC.json --out DIR`) greedily
  reduces a failing input while preserving failure, verifies minimality, maps
  the failure log to declared invariants, and runs explicit repair operations
  or searches candidate replacement facts through `repo_transform.pl`
  (patch/apply-check/test), replaying configured regression commands. It
  never accepts model-written implementation source.
- `coding/workflow/repo_intel.pl` bounds repository lookups to 1,000 Cocolog
  files and 2,000,000 bytes per file, reporting skipped files and limitations
  instead of unbounded reads; source excerpts in knowledge acquisition are
  bounded likewise.

## Semantic predicate spans and structural replacements

`repo_intel.pl` derives inclusive clause start/end lines from term positions
and source newlines. `repo_transform.pl` supports `replace_predicate` by
`name`/`arity`, resolving its span from the analyzer over the current file
state, recording `span_source` and `symbol`, checking expected text/post-parse
obligations, and refusing spans that overlap other definitions.


## Goal A context probes and warning-clean runs

Goal A tasks now carry six deterministic context probes each (changed data,
captured output, call limit, nested/deep evaluation, lazy import, large
arguments), supplied to E's `repo_task` acceptance and required for E/M pass;
evidence includes 12/12 existing final repos passing and targeted mutants
failing. Workflow test compilation/running is warning-free (1,364 checks, 0
warnings); Goal A runner and repository loop/analyzer/endpoint modules load
cleanly after warning fixes.


## Bugyguard repository-loop wrapper

`coding/workflow/autonomous_repo_loop.pl` and
`coding/workflow/bugyguard_repo_loop.pl` run `coding/repo/loop.pl` through
`--file SPEC.json [--out DIR]`, writing `summary.json`, `rows.pl` and
`report.md` with explicit failure reporting, fact-only/model accounting,
reasoning-vs-model line share, steps, target-unchanged check and worktree
commit. Evidence in `goals-amd/autonomous/repo-loop-wrapper/`.


## Structural Python function transformations

`repo_transform.pl` supports `replace_python_function` by `name` over a file
state, resolving the indented function block (`def`/`async def`), recording
`span_source=repo_python_function` and `symbol`, enforcing expected text/digest
preconditions, Python `ast.parse` postconditions, isolated work-tree diffs and
target-unchanged checks.


### Fresh repository-loop wrapper closure

`goals-amd/autonomous/repo-loop-wrapper/fresh-run/` records the CLI with
`action:start` from an empty store on base `1c4418c`: 23 steps, commit
`88b8ebbf...`, 517 reasoning lines, 0 model-written lines, 4 fact-only calls,
0 tokens, target unchanged, thread and differential files tests green, and
0 CLI warnings.


### Repository-loop charter artifact

The repository-loop wrapper now writes `charter.json` with base/spec revisions,
workspace, preconditions/postconditions/invariants, cases, test matrix,
provenance, limits and artifact paths beside summary/rows/report.


### Repository-task context checks

`workflow_repo_task_run` accepts `context_checks` objects (name/cmd/expect_exit)
and runs them inside acceptance beside tests; failures block closure/commit,
reach repair, and are recorded separately in `context.json` and quality fields
(`context_pass`, `context_configured`, `context_count`, `context_failed`).
Goal A E specs use this field for the six context probes.


### Semantic review and task context probes

Repository semantic review re-runs acceptance including task `context_checks`
and marks `repository_probes` passed only when context probes were configured,
passed in the fresh gate, and are recorded in `probes.context_probes`.


## Free local >=4 GB-GPU backend (Goal A and Goal B)

`coding/workflow/bugyguard_local.sh` runs Bugyguard with a local loopback
OpenAI-compatible model server (managed `llama-server` or `--server`), with no
agent runtime, provider key or provider cost. `REASON_LIVE_API=local` uses
loopback dummy auth and omits `reasoning_effort` when effort is `none`; Goal A
reports local model metadata and zero pricing. See
`coding/workflow/LOCAL_MODEL.md` for 4 GB-VRAM/Bonsai GGUF setup and
`goals-amd/autonomous/local-backend/` for offline evidence. Real 4 GB-GPU
weights inference is a developer hardware validation boundary, not measured
in this container.


### Real Bonsai 9B 256k/low-effort service

`coding/workflow/bonsai_gpu_service.sh` runs `bugyguard-bonsai` on loopback
127.0.0.1:8081 with Ternary-Bonsai-2-9B Q2_0, context 262144, effort low,
reasoning budget 1024, q4_0 KV, ngl 0; measured VRAM 2.593GB idle / 2.792GB
active. Real reasoning canary passes at cost 0; easy EVM suite both arms 11/12
pass (E 5/6, M 6/6) in 481.9s; master attempt timed out at 20min. Evidence in
`goals-amd/autonomous/local-backend/real-bonsai-gpu/`.


### Exported suite test-repair propagation

`bench_suite` exports pair E tasks with `test_repairs: 2`, and
`wp_bundle_options` propagates it so external test failures trigger a
model-fact repair round. With real Bonsai 256k/low-effort service, all six
easy EVM tasks pass 12/12 E+M (E 6/6, M 6/6; 524.9 s, cost 0).


### Master-task timeout raise

`bugyguard_local.sh --timeout` plus `real-bonsai-gpu/run_evm_level.sh
master` (16384 max tokens, 7200s model, 10800s wall) raises master timeouts;
M-only master completed in 167.7s with 0/2 test pass from model code quality.


### Bonsai full-VRAM master E-vs-M feasibility

`bonsai_gpu_service.sh` now defaults to `-ngl 999` full GPU (8.22GB idle /
8.61GB active, context 262144, effort low). Real master E-vs-M run completed
in 655.3s with 0/4 pass and no timeout stop (M code tests fail; E definitions
are rejected as prose). Feasibility bottleneck is Bonsai-9B-low model quality,
not VRAM/backend; easy suite remains 12/12 and class-kernel master 2/2.


### Bonsai full-VRAM all-level E-vs-M diagnosis

All levels run: easy 12/12, medium 15/16, hard 11/16, expert 8/12, master 0/4
(total 46/60; E18/30, M28/30; cost 0). Derive prompt loop/bitwise/overflow
examples raised medium E to 7/8; E failures are formula-grammar/prose and
weak algorithms, M passes all non-master tasks but fails master classes; no
VRAM/backend/timeout failure. See `real-bonsai-gpu/evm-suite/ALL_LEVELS.md`.
