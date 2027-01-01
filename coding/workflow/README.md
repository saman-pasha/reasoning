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

The commands below run from the root of this repository, with the library
path that the section "Run" sets:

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
`evidence.json`, `workspace_verification.json` (its `status` is
`not_configured` without `--write-dir`),
`patches/` (unified diffs of the workspace files that `--replace` or `--embed`
changed),
`tests.json` / `tests.log` (external test command), `cache.json` (verified
knowledge cache status), `counterexample_analysis.json`, `report.json`, and
the source files for the requested targets (`--targets cocolog,python,c`;
`cicilang` is the opt-in Cicilang C mode, built by `bin/cicilang` with
Cicilang's ccllib standard library when its checkout is available). A run with
no target, or with one that is none of the four, is refused. `artifacts` in
`report.json` names the files that are there. An artifact directory can be used
again: the failures that the run before saved under `counterexamples/` are
removed, and so are its reviews and its manifest. It is refused where it holds a
file or a directory of these names that no run wrote, for example your own
`double.py` or `backup/`. Both hold for a bundle and for the directories of its
tasks too. A file of the run
that cannot be written ends the run without a pass, and the report names it.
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
missing tests are never treated as passing verification. A test command that
was given is `configured`, and it is `skipped` where the run fails before its
tests or `tests.log` cannot be written; a blank command is none. `independent` there,
and in the row of the external tests in `evidence.json`, says only that the
command comes from the caller and not from the model's facts. A run does not
ask whether that command tests the change, so
`verification.independently_verified` is false in every run's own report; the
semantic review asks it (`independent_oracle`).
A task that names its function, `name(p: T, ...) -> T`, passes only with a
program that has this function with these types; within `--repairs` the model is
asked again for it. A caller can supply a task charter with `--charter-file FILE` (or
`charter(Json)` in Cocolog) to skip model charter extraction. Workspace
writes are conflict-safe: a differing existing file is reported as a conflict
and left untouched unless `--replace` is given; unchanged files are `same`. A
link that leaves the workspace, or that points to no file, is a conflict too.
To add a function to an existing source file without clobbering its other
code, `embed(true)` / `--embed` inserts (or updates) a comment-marked block
`bugyguard:begin NAME` ... `bugyguard:end NAME` (syntax per target) and saves
a diff; an unterminated block is a conflict. `--embed` goes before `--replace`
where both are given. A block that is there already with the same text is
`same`: nothing is written. A new block stands at the end of the file, and in a
Python script before the first line after its last definition that calls
something or uses the new function (a main guard, `main()`); a block that
stands below such a line is moved there by the next run that embeds it. A name that the block and the rest of
the file both define is a conflict that says which (in Python where the two
definitions differ). The workspace verification
loads the file where it stands, so what the file does as it is loaded happens:
top-level Python code runs, and so does a goal of `:- initialization(G)`. It gets
no input, and sees none of the keys that are named below. Of a C
file only what the cases reach is linked, so it may call functions that other
files of its project define. Where a Python file of the workspace is written or
given back, what Python had compiled of it goes (`__pycache__/NAME.*.pyc`): of two
texts of one length, written in one second, Python would run the first. Targets may be placed at custom safe relative paths with `paths(Json)` or
`target_path(Target, Path)` / CLI `--python-path` `--c-path`
`--cocolog-path` / bundle per-task `paths`; nested directories are created
under artifacts, workspace, backups and patches, and absolute or `..` paths
are refused, as are paths with a line break, another control character or a
double quote, one in a `.git` directory, and a path for a name that is none of
the four targets. The file of a Python target needs no `.py` at its end. Every execution and workspace
verification also runs up to 256 generated boundary edge calls from the
sheets against the IR reference (reported as `edge_cases` /
`edge_cases_skipped`), not only the sheet examples; use
`check_edges(false)` / `--no-edges` to skip edge checks and `edge_limit(N)` /
`--edge-limit N` to cap compiled edges. `random_cases(N)` / `--random-cases N`
and `random_seed(S)` / `--random-seed S` add deterministic pseudo-random
inputs within parameter types/ranges through the same target/workspace
differential check (`random_cases` / `random_cases_skipped`); where none of the
cases asked for can be made, the execution does not pass. Method B budget controls
`questions(N)`, `probes(N)`, `infer(Bool)`, `infer_seconds(S)` are exposed as
options, endpoint fields and CLI flags and recorded in `quality.limits`,
`knowledge.json` and `proof.json`. The cache under
`~/.local/state/bugyguard/cache` can be inspected or cleared with
`coding/workflow/bugyguard_cache.pl -- [--dir DIR] [--list|--stats|--clear]`;
`--clear` counts the entries that it removed, and its exit status is 1 where
one stays. An empty value of `--dir` is an error.
External test failures can drive a bounded fact-repair loop with
`test_repairs(N)` / `--test-repairs N`: the model supplies corrected method-A
sheets only, which are validated and rerun after restoring the workspace
snapshot; `repairs.json` records requested/used attempts, faults, reply and
failure test evidence, and repair model tokens are counted in the final run
(without an artifact directory there is no repair). Before writing workspace
targets, existing files are snapshotted to `backup/` and `backup.json`;
`rollback_on_failure(true)` / `--rollback-on-fail` restores old files and
removes new ones when a run fails, writing `rollback.json` and recording
`rolled_back` in quality and history. `rolled_back` is true where each of these
files is as it was before the run. This holds also for a file that was
changed after the run wrote it, by a formatter in the test command or by a
person: its changed text is kept first as `backup/FILE.changed-N`, and its row
in `rollback.json` names that file (without an artifact directory there is no
place for it, and the file stays, `changed_since`). Every workspace run probes the enclosing
git repository into `git.json`; `commit_message(Text)` / `--commit-message MSG`
commits applied files after a passing run and records `git_committed` plus the
commit hash in quality and history (`commit_hash` is empty in the entry of a run
that made no commit). Failed runs skip the commit. What a commit
does and when it is refused stands below. `sheets(Json)` /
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
`test_timeout(Ms)` / `--test-timeout`; it gets no input); its exit status is
`test_pass` and a
failure is preserved as a counterexample. The workspace files are verified after
it, as it left them. A bundle's files are verified before the bundle's command: a
bundle whose command changes one of them, or takes it away, does not pass. So it is
with a file that held the text or the block before the bundle began. Where a test
command ran and failed and every other check passed, the facts leave the cache;
a command that is not there (126, 127) or was stopped at its time (124) says
nothing of them. Since 3.1.0 a command that a task names
(the test command, an acceptance check, a stored check that is replayed, a gate of
the semantic review), the programs of a suite file, a file of the workspace that is
verified and the hooks that a commit runs do not see
`CODING_ENDPOINT_TOKEN`, `CODING_ENDPOINT_KEY_ENV`, `CODING_ENDPOINT_IR_KEY`,
`REASON_LIVE_KEY`, `LOCAL_API_KEY`, `ANTHROPIC_API_KEY` and `OPENAI_API_KEY`, from
the command lines
too: a test or a hook that wants such a key is given it in a variable of another
name. Runs
append a JSON line to
`~/.local/state/bugyguard/history.jsonl` (`--history-file FILE` to override,
`--no-history` to disable; `BUGYGUARD_HISTORY` env works too). A history that
cannot be written is a warning on stderr, and the run ends as it would.

A commit has the files of the run and nothing else that is staged. A target
that stood in the workspace with the same text already, as an earlier run left
it, goes into it too. The commit is refused (`commit_failed`, and the run does
not pass) where the workspace is in no repository, where git ignores a file or a
file lies in a submodule of that repository, where a file had changes of
your own before the run, and where a file was changed after the run wrote it,
by the tests for example. The repository's hooks run in the commit, for ten
minutes at most. A commit that is not made leaves the index as it was and no
lock. A commit that is made stays, and its files are not rolled back. Where a
hook has put another text of a file into it, the run does not pass, and `error`
in `git.json` names the file; a repository task behind its review gate does not
pass either.

The report agrees with the workspace also where a run ends in another way.
While nothing is committed, a run or a bundle that cannot write a file of its
evidence does not pass: the reason names the file, and the workspace is given
back where `rollback_on_failure` is on. After a commit, and in a run that has
failed already, such a file is a warning on stderr: the commit, the rollback and
the verdict stay. A repository task asks for its evidence after a commit too (see
below). A run that is
killed rolls nothing back and has no `report.json`: the old texts are in its
`backup/` (in `tasks/task-N/backup/` for a bundle and for a repository task). The
next run into that artifact directory, an apply and a batch too, keeps them in
`backup.bak` beside it and says so; a campaign that is run again gives the whole
directory of such a task another name, `task-N.bak`. A `report.json` that a full
disk cut counts as none.

`bugyguard.pl` is the tool's CLI; `run_prompt.pl` is kept as an alias. Both, and
`bugyguard_tasks.pl`, print a line `reason:` for a run that did not pass, where
the run knows the reason. A prompt is UTF-8 text. A free-form prompt without a signature line first gets a model-extracted `charter.json` (function, types, description; status `proposed`) and is then converted to the canonical task text planning uses.

Repository task charters: `coding/workflow/bugyguard_task.pl --
--file task.json` runs `workflow_repo_task_run/3` with `id`, `objective`,
`repo`, `test_cmd`, revision baseline, optional NOTDONE `select` item,
single `prompt` or `tasks`, workspace/commit options and writes
`charter.json`, `selection.json`, `discovery.json`, `acceptance.json` and
`task.json` closure evidence around the bundle/test/commit pipeline.
A field of the spec, and of a task in `tasks`, has one kind of value, and
another kind is refused with the name of the field before anything is written.
A switch (`dry_run`, `patch_only`, `review_gate`, `review`,
`rollback_on_failure`, `replace`, `embed`, `infer`, `check_edges`,
`refresh_cache`, `acceptance_parallel`, `manifest`, `regressions`) is `true` or
`false`, as the patch programs below read it: the texts `true`, `on`, `yes`,
`false`, `off` and `no` are read so, and `1` or `"True"` is refused. `null`
means that a field is not given. `id`, `objective`, `revision`,
`commit_message` and the `select` fields may be a number, which is read as its
text.
The artifact directory (`--out`, `out(Dir)`) may be one of an earlier run. A
task that begins removes the evidence of that run first, and no file of another
origin: where such a file stands by a name that the run writes (`task.json`, or
`manifest.json` with the review gate), the task is refused with the name. A task
that is refused writes and removes nothing where a run or such a file stands:
the earlier run stays as it is, and `artifacts` is empty in the report. While a
run is at work its `task.json` says `the run has not ended`; while its review gate
is at work, `review_gate` is true there and there is no `review`. A run that stops
part way (a file of it that cannot be written, a repository that git cannot read
any more) is a failed run with the reason in `error`, and its files go back
where `rollback_on_failure` is on; where a commit was made by then, the commit
stays and `error` names it. With no directory named the run gets a new one below
`coding/workflow/runs`. A dry run refuses an artifact directory inside the target
repository that git does not ignore.
Discovery
records tracked files, task symbols, target files, related reference files,
test files and dependency/build manifests, each file with its path from `repo`.
The target files are those of `paths`, and for a task without `paths` the files
that the run will write. The primary semantic analyzer is
Cocolog-native (`coding/workflow/repo_intel.pl`): it reads tracked `.pl`
source with Cocolog's term reader and the operators that a file declares
itself (`op/3` directives and the export list of `module/2`; they are taken
back after the file), extracts predicate definitions and body calls,
resolves local/global calls, links tests to predicates and reports impact
plus confidence, completeness and uncertainty
(`analysis: cocolog_clause_graph_plus_lexical`, names of
non-Cocolog files only lexical fallback). A grammar rule is a definition of
its predicate with two arguments more, and `Head, Guard => Body` is one of
`Head`. A goal that stands in an argument (`not/1`, `aggregate_all/3`,
`setup_call_cleanup/3`, a closure of `maplist/3`, a `>>` lambda, a body of
`phrase/2`) is followed where the system or the same file declares the
argument with `meta_predicate/1`; the limitations say so. A file with a clause
that the reader refuses (an operator of a library that it imports) is named in
`parse_errors`: the clause is passed over, and those behind it are read. So is a
tracked file that is not there, that cannot be read or that
holds a NUL byte; the others are read all the same. The first line of a script
(`#!`) is none of its program. A row of `imports` has in `resolved` the tracked
file that the directive names, beside its own file or from the root; a library
is no file of the repository. `definitions`, `references`, `imports` and
`call_edges` list 2000 rows at most, those that name a symbol of the task first:
a longer list is cut, and `limitations`
says so; the counts and the impact are those of the whole. Existing lexical
fields
(`lexical_symbol_import_graph` data such as `languages`,
`symbol_definitions`, `references`, `reference_counts`, `imports` and
`impacted_files`) remain for compatibility. They read the source files that git
tracks: the lines that hold the symbol (5000 at most, the first 400 bytes of
each) and the imports of the first 300 files. Discovery now has an explicit
`pass` and failure artifact; a discovery exception or unreadable git tree
aborts the task before edits instead of continuing with empty data. Paths supplied in specs (`write_dir`, `paths`,
`notdone_file`, patch files) are resolved with every link followed, parts
that do not exist yet included, and must
remain inside the repository; `..` traversal, outside absolute paths and
symlink escapes fail before execution. A target is named by its own path: one
that goes through a link inside the repository is refused with the path to
name, because git applies no patch and makes no commit through a link, and so
is one in `.git`, where git shows no change. A `write_dir` in a submodule, or in
another repository below this one, is refused too: name that one as `repo`. A
single target in a submodule is written, but no commit of `repo` can hold it, so
a run that is asked for a commit fails there.
Repository tests/acceptance remain the
authoritative external boundary; shell commands are trusted task
configuration protected by endpoint authentication and explicit dry-run
opt-out. They run in the workspace: in `write_dir` where the spec names one,
else in the root of the repository, and in a dry run in the same directory of
the clone. `acceptance` runs the base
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
Where the time of the tests is over, the failing check is the one that was at
work.
`repairs.json` records requested/used attempts and failing evidence, and
`not_tried` says why no (further) repair was tried; closure,
charter, quality and endpoint/CLI expose `repairs`.
`workflow_regressions_run/2` (`coding/workflow/regression.pl`) manages the
persistent regression store: `action(stats)` summarizes entries/invalid/
matched and repo/task groups, `action(list)` shows filtered records (repo,
task_id, and `limit`: 200 unless it is given, 2000 at most), `action(clear)`
removes matching records, and `action(replay)` runs the matching stored
commands in `repo(Path)` (the path may be written with a slash at its end or
through a link), each in the directory below it where the check ran (the `dir`
of its record), with optional `task_id`, `limit` and `timeout_ms`,
recording `replayed`/`replay_passed`/`replay_failed` and `replay` rows with
dir/expect/exit/pass/log tail (overall pass requires every replayed command to
match its expected exit). A record of an earlier version has no `dir`, and its
check runs in `repo(Path)` itself. A replay runs every matching check unless a
`limit` is given (`limit` is null in its summary); of several records of one
check, as when its expected exit was corrected, it runs the newest alone. A
check whose directory is gone, or whose record has no command, has the exit
`not_run` and has not passed. A store that does not exist is an error, and a
replay does not pass while a line of the store is no record (`invalid`): that
line can be a check. `action(export)` writes filtered matching records as JSONL
to `export_file` (reporting `export_file`/`export_exists`/`exported`);
`action(import)` validates `import_file` JSONL records atomically, dedupes by
`(repo, dir, task_id, command, expect_exit)` against existing rows and within
the file, appends new records, and reports
`import_file`/`import_exists`/`import_scanned`/`imported`/
`import_duplicates`/`remaining` (repeat import is a no-op). Missing repo/path,
a store that cannot be read, invalid transfer inputs, a filter that is not text
and an export onto the store itself are explicit errors. On the command line,
and at the endpoint for a clear, an empty value of a filter or of the file is an
error too: it is the value that the caller did not have, and a clear with no
filter removes everything. `repo` finds its directory however the path is
written: relative, with a slash at its end, or through a link. A clear and an
import keep the store of before in `<file>.bak`, or in the first free one of
`<file>.bak.1`, `<file>.bak.2` and so on. A line that is no record (`invalid`)
stays as it is, and only a clear with no filter removes it: an export, such a
clear and an import of the export keep the records without that line. Several
runs may append to one store: a record that is appended while a clear works is
in the new store, or at the least in the backup (only where the file system has
no hard links can one that comes in the instant of the change be lost). The
action writes `summary.json`; CLI `coding/workflow/bugyguard_regressions.pl --
... [--replay] [--export|--import --export-file FILE|--import-file FILE]
[--timeout-ms N]`; endpoint `POST /v1/bugyguard/regressions`.
`regressions: true` (alias `regression`) enables the persistent regression
acceptance corpus: stored failing checks for the same repository and task id
are loaded from `regression_file` (default
`~/.local/state/bugyguard/regressions.jsonl`, env `BUGYGUARD_REGRESSIONS`) and
appended as `regression-N` acceptance checks, while new failing non-base checks
and repair-attempt failures are recorded/deduped with command, directory,
expected/actual exit, log tail, revision and source run. A check that did not
run is not recorded. A stored command that is one of the task's own checks is
not added: the exit that the task expects holds. A stored check runs in the
directory where it was recorded, as in a replay: where the checks of this run
run in another one, a `cd` stands before its command, and it does not pass where
its directory is gone. Of two records of one command
with different expected exits, the newest by its `ts` holds. The task needs an
id of its own, a text or a number: one without `id` (`task_id` for a patch apply
or batch) is refused, for all such tasks of a repository would share their
checks. With no `HOME` and no other name for the store the task is refused too,
and so it is where the store cannot be read. `regressions.json` records the
store's file, loaded/added/checks/recorded counts, in `invalid` how many lines
of the store are no record (the checks in them do not run, which is a warning on
stderr) and, in `error`, why nothing could be recorded (a store that cannot be
written is a warning on stderr too, and the run ends as it would); it is
embedded in closure, charter, quality, endpoint/CLI and checked by
`regressions_artifact` review.
`review_gate: true` / `review: true` gates repository task delivery on
independent review: the bundle defers its commit, initial closure is reviewed
first, accepted runs commit applied files and update closure/report/git/revision
evidence, and rejected runs fail (`review gate rejected: N failed check(s)`
and what each of them found),
skip the commit and restore snapshots when `rollback_on_failure` is set.
Closure and endpoint/CLI carry a `review` summary (`gate`, `accepted`,
`verdict`, `passed`, `failed`, `findings`) and `review.json` when run; repo
review checks `review_gate_artifact`. The review runs once more after the
commit: what it rejects then (a hook of the repository that changed the
committed file, for example) makes `pass` false in the result of the run and in
`task.json`, with the reason in `error`. Every file that quotes the gate's
review then quotes this one. A commit stays; where none was made the files go
back if `rollback_on_failure` is on. `report.json` is the bundle's: it keeps the
`pass` that the bundle had before the gate.
Repository tasks default to `dry_run: true`, `review_gate: true` and
`rollback_on_failure: true`; pass `"dry_run": false` (or option
`dry_run(false)`) to explicitly authorize direct target delivery. `patch_only`
is another name of `dry_run`, and `review` of `review_gate`: a guard with two
names is on where one of them says so, so `"patch_only": false` alone
authorizes the delivery, and not beside `"dry_run": true`. `dry_run`
requires a clean target repository, clones it to `<artifacts>/work/repo`
(`repo-1` and so on where a directory of another origin has that name; the
clone of an earlier run is removed, the target and a directory of the user
never) with the submodules that it has checked out,
maps the workspace and relative `write_dir` into the clone, and runs the
bundle, tests and acceptance checks there without committing. The target
repository is left untouched; closure, charter and quality record `dry_run`,
`target_unchanged`, `work_repo`, `workspace`, `target_workspace` and
`patch_apply_dir` (empty for repo root, relative subdirectory otherwise), and
closure and quality `git_committed: false`. The generated `changes.patch` applies
to the target repository root with `git apply`, or under `patch_apply_dir` for a
subdirectory workspace (there with `git apply -p1`: git guesses else).
`POST /v1/bugyguard/task` is the endpoint route.

Semantic adversarial review is separate from closure review:
`coding/workflow/semantic_review.pl` (`workflow_semantic_review_run/3`, CLI
`coding/workflow/bugyguard_semantic.pl -- --run DIR [--out FILE]
[--probe-limit N]`, endpoint `POST /v1/bugyguard/semantic`) generates new
deterministic inputs for every function of the program, inside its ranges and
none of them among the inputs the run recorded (`execution.json` `inputs`);
where a function has no other input, these are run again and are no proof. In
a program of several functions half of the N inputs (24 by default, 1000 at
most) are for the task's own one, and each other one gets one at least. N is the
most: a parameter has some forty values to take, so a function of one parameter
gets fewer. A run that recorded no inputs has none that is known to be new. The
reviewer compares
the outcomes with the targets via the compiler drivers: with the file that the
run delivered to its workspace, and with the run's own copy where that is
another text. It runs the recorded external test again with the time the run
gave it, and writes `semantic_review.json` (an existing manifest is refreshed
only when it matched). It runs the programs and the commands of the run
directory: review a run from elsewhere only when you trust it. A command that
the run's closure does not record is not run, and nothing at all is run of a
sealed run that does not match its manifest. A campaign is reviewed run by run
(`<out>/runs/run-N/task-M`). Statuses are
`adversarially_reviewed` (new probes agree, and external tests pass that fail
without the change),
`consistent_only` (probes agree, no external oracle),
`externally_verified` (tests/acceptance freshly re-run, pass, and fail without
the change; no new probes), `rejected` (also a run that failed itself, one
whose closure or `report.json` is missing, and one whose manifest does not
match or is gone) or `not_verified`, with `unresolved_risks`, which name the
files that answered otherwise.
Trust is explicit and separated: `independent_execution` (reviewer actually
executed probes or re-ran the external gate), `independent_oracle` (an
external test/specification outside the model-derived IR approved it, and does
not approve the workspace without the change too), and
`external_acceptance` (`passed`/`failed`/`not_configured`).
A gate that passes is an oracle only where it gives another result when the
run's own change is taken out. The reviewer asks this in a temporary copy of
the workspace (of the whole repository for a repository task or an apply): it
takes the run's `changes.patch` out, file by file and the last one first, and
runs the gate again. A run with no workspace has its test beside its sources:
these are taken out there. Where all checks pass there too,
`independent_oracle` is false, a repository task is `not_verified` and a
prompt run is `consistent_only`, and the risk says that the gate passes
without the change too. A run that changed no file has nothing for a gate to
test, and the risk says so. Where the copy gives no answer (no patch, a patch
that cannot be taken out, a check that names the workspace by its whole path, a
check that fails in the copy with the change too), the risk says that. This
costs time: the gate runs twice, and where a check fails without the change,
the checks up to that one run once more with the change put back. It shows that the
gate depends on the change, not that it checks every value of it: a test that
only imports a new file passes this question. The compatibility
field `independent` is `independent_oracle`; `consistent_only` reports
`independent_execution: true`, `independent_oracle: false`,
`independent: false`, never independent acceptance. Repository semantic
review re-runs the reported test/acceptance commands in the workspace and
rejects changed results; a run with no such command is `not_verified`. Closure
review checks artifacts and claims and does not imply semantic correctness. Failed prompt
calls/tests also persist executable reproductions:
`counterexamples/regressions.json` + `counterexamples/python-regressions.py`
for failing Python calls and `counterexamples/reproduce-test.sh` for a failing
external test command; `counterexample_analysis.json` lists them under
`executable_regressions`.

NOTDONE board and selection intake: `coding/workflow/notdone.pl`
(`workflow_notdone_run/2`) parses top-level `-`/`*` items with all that
Markdown counts to them (indented paragraphs and code blocks, and a line that
goes on with the paragraph; a bullet in the first column begins a new item,
whatever stands open in the item above) from a NOTDONE markdown file (`file(File)` or
`repo(Repo)` -> `NOTDONE.md`), each with `index`, SHA-256 `id`, physical
`line`, `lines`, `title` and `text`. `action(list)` lists items with optional
case-insensitive `query` filter, `id`/`index` and `limit`;
`action(select)` selects by `query`, `id` or `index` and fails explicitly
when unmatched or when no selector is given. An item agrees with every
selector that is given. A file that holds a NUL (one in UTF-16, for example) is
refused. Summary fields include `file`,
`file_exists`, `file_lines`, `total`, `matched`, `count`, `items`,
`selected`, `error` and `summary.json`. CLI:
`coding/workflow/bugyguard_notdone.pl -- [--repo PATH|--file FILE]
[--list|--select] [--query TEXT] [--index N] [--id HASH] [--limit N]
[--out DIR]`; endpoint: `POST /v1/bugyguard/notdone`. Repository task specs
with `select` may omit `objective` and `prompt`. Where there is no `prompt` and
no `tasks`, the text of the selected item without its mark (`-` or `*`) is the
prompt of the task, and where there is no `objective` either, the text is the
objective. This works offline with supplied sheets. The selection evidence is in
`selection.json`, closure and review `selection_artifact`. Specs also accept `select_id`
(SHA-256 item id from the board) and `select_index` (1-based item number),
resolved through the board parser; selection evidence adds `id`, `index`
and `title` and records a nonempty query descriptor (`id:<hash>` or
`index:<n>`). Selectors that stand together must name one item. A selector
that finds none fails with `NOTDONE selection was not found`.

Task bundles: `coding/workflow/bugyguard_tasks.pl -- --file bundle.json`
runs a JSON `{"tasks":[{"prompt":..., "name":..., "charter":..., "sheets":...,
"method":..., "targets":..., "replace":..., "embed":...}, ...]}` list with
shared `--write-dir`, `--targets`, `--test-cmd`, `--rollback-on-fail`, cache
and history options. A member of a task that is null is not given. `replace`,
`embed`, `infer` and `check_edges` are true or false, `method` is `plan` or
`derive`, `name` and each path are texts, and `repairs`, `questions`,
`random_cases` and the other numbers are
numbers: a task with another value fails, and so does one with a blank prompt.
The bundle has one test, one commit and one workspace. A task that names one of
them itself (`test_cmd`, `test_timeout`, `commit_message`,
`rollback_on_failure`, `write_dir`) fails, as nobody would run that test.
`test_repairs` in a task does nothing: a bundle repairs no facts after its test.
A task that would replace the file of a task before it is refused before
anything runs. The command refuses a file that gives shared options beside its
tasks: it would not read them. Any other field there is passed over, a `name` or an
`out` too: `--name` and `--out` say them. Each task gets its
artifact directory `tasks/task-N/`;
the bundle writes `report.json` and `git.json`, runs one bundle-level test
command, stops on the first failed task, and on failure restores the earliest
workspace snapshots across tasks when rollback is enabled. `--commit-message
MSG` / `commit_message(Msg)` commits all applied task files after the bundle
test passes, by the rules of a run's commit; failed tests skip commit and
preserve their log tail under
`counterexamples/` and in `test.log_tail`. `workflow_bundle_run/3` is
the Cocolog entry point; `POST /v1/bugyguard/tasks` is the endpoint route.

Unified change patches: each run with a workspace writes `changes.patch`
and `patch.json` (`enabled`, `path`, `bytes`, `sha256`, `files`, `skipped`; `bytes`
is the size of `changes.patch`). New files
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
(excluding the manifest itself, the `summary.json` of a call whose `out(Dir)` is
in the directory, and git's index, `.git/index`, which a `git status` in the
clone of a dry run writes again; the other files below `.git`, its config and
its hooks among them, have their rows). `bytes` and
`sha256` are of the bytes of a file. A symbolic link is a row of its own and is
never followed: its `bytes` are 0 and its `sha256` is that of `symlink:` and the
link's text. A pipe or a socket is a row with `bytes` 0. A directory or a file
that cannot be read is an error that names it. The digests of files without a
NUL byte are as before; a manifest of an earlier version has to be created again
where it holds a file with a NUL byte or with characters outside ASCII (their
digests, or their `bytes`, were not of every byte), or a symbolic link. The
clone of a dry run holds such files (the objects of git), so the manifest of a
dry run that an earlier version sealed has to be created again too.
`action(create)` writes `manifest.json` (default `<dir>/manifest.json` or
`manifest(File)`) with tool/kind/version/
root/created/algorithm/file_count/total_bytes/files. It writes over an earlier
manifest or an empty file, and over nothing else: a `manifest.json` of another
program stays, no run is sealed beside it, and no review holds the run to it.
`action(list)` prints
current rows without writing a manifest; `action(verify)` compares current files
against the manifest and reports `verified`/`missing`/`changed`/`extra`
counts and path lists (`pass` false with explicit error on any mismatch,
missing manifest or missing directory); `action(diff)` compares current files
against `base(File)`/`base(Dir)` (a base directory resolves to its
`manifest.json`), reporting `base`, `base_exists`, `base_file_count`,
`base_total_bytes`, current `file_count`/`total_bytes`,
`added`/`removed`/`changed`/`unchanged`, `identical`, and
`added_files`/`removed_files`/`changed_files` plus existing aliases; diff
passes when the base is valid even with differences, and fails explicitly for a
missing/unreadable/malformed base or missing base option. `ignore(Files)` (CLI
`--ignore PATH`, endpoint `ignore` list) excludes relative paths, and all that
is below such a directory, from all scans and manifest rows and is reported as
`ignored`. A manifest with a row that names no file is refused. Writes
`summary.json` when `out(Dir)` is set. Independent review
detects `<run>/manifest.json` when present and adds `manifest_artifact`. What
this tool writes there after the sealing, or writes again, is no fault: the
review itself, the reviews of the tasks of a bundle and of the runs of a
campaign, and the report of a campaign's suite (`report.json`, `report.md`,
`summary.json`). To seal one of these tasks or runs by itself later changes its
closure, and then the whole does not match. `action(verify)` passes over nothing
but what `ignore` names. Runs without a manifest keep the existing check set. A
sealed run says so in its closure (`sealed: true`) and is refused when its
`manifest.json` is gone; a run made again in the same directory removes the
manifest of the one before.
Repository tasks, patch apply, patch batch and campaigns accept
`manifest: true` in their spec/body (or workflow `manifest(true)`) to
automatically create `<out>/manifest.json` after all artifacts exist; report
quality carries `manifest: {created, file, file_count}` (and `error` where the
run could not be sealed), endpoint replies
include top-level `manifest`, and CLIs print a manifest line. Prompt/bundle
runs can be sealed with `review --manifest`. CLI:
`coding/workflow/bugyguard_manifest.pl -- [--run DIR|--dir DIR] [--manifest
FILE] [--ignore PATH] [--base FILE] [--create|--verify|--list|--diff] [--out
DIR]`; endpoint: `POST /v1/bugyguard/manifest`.

Benchmark campaigns: `coding/workflow/campaign.pl`
(`workflow_campaign_run/3`) runs a JSON suite of prompt, repo-task, model-only
(`kind: m`) and paired E/M (`kind: pair`, expanded to an E prompt task plus an
M model-only task sharing `test_cmd`/paths) specs
`repeat` times with per-task independent review (default on for E), optional
cache and optional baseline `campaign.json`. M tasks ask the model once for
a complete program (`prompt`, `language`, `path`, `test_cmd`, optional
`system`; a pair gives them its `m_prompt`, else its `prompt`, and its
`m_system`), take it out of the reply (`coding/workflow/reply_code.pl`: the
first fenced block of the task's language, whatever its indent; else the first
block with no name; else the longest block; with no fence the whole reply. In
Python it is the first block that defines something. A later one is added to it
where it defines new names alone, and is taken in its place where it defines all
those names and more; an example of use, a second version of a function, a
script round the program and a block that begins with `>>>` are left out), write
it to the task's workspace, run `test_cmd` and record reply/chars/tokens/time;
pair summaries compare E vs M pass@1, runs, tokens and seconds. A pair with no
`name` is `pair_K`, K its place among the pairs; a task's name is the label of
its rows, and need be no program name.
Where a prompt task's name can be one, arm E's program has it (`twice.py`);
else the program has the name of its function. The name of a repository task
is its `id`. One with none is `task-K`, and a `kind: m` task with no `name`
`m-task-K`, K its place among the tasks, where a pair counts as two.
The two programs of a pair have one path, as one command tests them: `m_path`,
else the path that `paths` has for the language, else `solution` with the
ending of the language (a language other than Cocolog, Python, C and Cicilang
gets `solution.py`: give it a path). A `kind` that is none of the four is
refused, and so is a field of another sort than it must be: a switch that is
neither true nor false, a `test_cmd` that is no text, an `only` that is no list
of names. `null` is not given, and a `test_cmd` of blanks is none.
Rows record pass/review verdict,
quality flags, cases right/total, examples/edges/random, calls/prompt/
completion tokens, model/total seconds, review passed/failed/total/findings
and artifacts; per-task summaries aggregate repeats, `pass_at_1` and review
counts/sorted findings; totals sum quality, tokens, time, repairs and review
counts/findings; top-level `review_metrics` mirrors review totals. Outputs
`campaign.json`, `campaign.md` (with a `Review findings:` list),
`rows.jsonl` and per-run artifacts under `runs/`; a baseline gives per-task
and aggregate pass/tokens/seconds/cases/review_failed deltas, and the delta of
the pass rate, which holds also where the two campaigns have a different
`repeat`. A baseline is a `campaign.json` with rows: any other file is refused
before the first question is asked. A task of the baseline with the same name
but another text, test or option has `same_task` false, and `changed_tasks`
and `campaign.md` give their number: its deltas are no comparison.

What a row says (3.1.0):

- `model` names what answered: the API, the model, the effort, the limit of
  the tokens, the temperature and the form of a reply, as
  `library(reasoning/live)` takes them from the environment; `api` is `stub`
  where a stub gave the answers, and `none` where no question could be asked.
  `campaign.json`, `campaign.md`, the suite's report, the results of the M
  harnesses below and the lines of the commands name it too. The key and the
  address of the host are in none of them. The form of a reply is the setting
  of both arms; arm E's method `plan` sends the schema of its sheet beside it
  (`CODING_PLAN_JSON_SCHEMA=off` takes that out). `effort_refused` is true
  where the model refused the effort that nobody had named, and answered
  without one.
- `calls` counts the questions, `requests` what was sent to the host (a retry
  and the second try of a cut reply are one each), `replayed` the replies
  taken from the reply cache. Each repeat is a question of its own: the reply
  cache of `library(reasoning/live)` is off while a campaign runs, unless its
  spec says `"cache": true`, and its setting comes back after it.
- `prompt_tokens` has all tokens of the prompt, those too that the host wrote
  to or read from its own prompt cache. `model_seconds` is the time of the
  questions alone; `total_seconds` is the time of the task, with arm E's
  search, proof and test runs in it. Rows made before 3.1.0 have no
  `requests`, and arm E's `model_seconds` is the time of its whole run there:
  do not compare that number with one of a later campaign.
- `cases_right` and `cases_total` are arm E's own checks of its facts. Arm M
  has none: its one case is the hidden test. They do not compare the arms.
- `repairs_used` is how often a failed test made arm E mend its facts, and
  `test_repairs` how often that was allowed. `attempts` counts the campaigns
  in which the model answered this row's task, this one among them: a refused
  row that a resumed campaign asks again has one more.
- `pass_at_1` is true where the first program was accepted: no repair used,
  first attempt. Of several runs of a task it is that of the first one that
  got an answer.
- `no_reply` is true where no program was made because a question got no
  answer from the host, or because no model is set. Such a row fails, but it
  says nothing of the model's programs, and no test runs for it: `campaign.md`
  gives their number, and the suite's report leaves them out of its rates. A
  request that the host refused, such as a prompt
  longer than its limit, is one of them too, so read their number before the
  rates. After a failed call the live library refuses every
  question for 300 seconds, so a campaign waits for the end of that rest
  before it starts a task (not where a stub answers); after three rests with
  no answer between them it waits no more.

Each row is written to `rows.jsonl` as its task ends. Rows carry a
SHA-256 `task_hash` of the task spec; where the spec names the file of the
hidden test as `test_file` (the pairs of the task bank do), the SHA-256 of
what that file holds now stands in the hash in place of its path, so a suite
that was exported to another directory keeps its rows, and a changed test or a
changed command runs again.
`resume` / `resume(File)` / `--resume
FILE` reuses accepted passing rows from a previous `campaign.json`, or from
the `rows.jsonl` of a campaign that was ended before its last task, when
`(index, repeat, arm, kind, name, task_hash, model)` match and their artifact
directory exists (reused rows gain `resumed_from`, keep old artifact paths
and create no new runs); missing, failed or changed tasks rerun. A row of
another model or of other settings, or one that does not say its model, is no
result of this campaign and no attempt of its model: `other_model` counts
them. So no row of a campaign made before 3.1.0 is reused. The history
ledger counts what a campaign itself asked, not what its reused rows cost.
When the
resumed campaign has a sibling `manifest.json`, it is verified first, with
the files ignored that can be written there after the campaign (`review.json`,
`report.json`, `report.md`, `summary.json`, the reviews of its runs): `verified`
allows reuse, `missing` preserves directory-based reuse, and `failed` forces
every row to rerun without a `resumed_from` marker. The campaign `resume` summary
reports
`file`, `previous_rows`, `reused`, `rerun`, `total_rows`, `other_model`,
`manifest`, `manifest_status` (`verified`/`missing`/`failed`),
`manifest_error` and
`manifest_file_count` (null without resume); CLI/markdown print the resume
counts and manifest status, and campaign review (`campaign_resume`) validates
the summary, re-verifies verified manifests, and rejects forged status.
A campaign can be resumed in its own directory, a suite also with another
`repeat` or another `name`: the rows that stand there are reused, and the
review does not verify the old manifest again, as the run has replaced it.

A directory can be used again, and no campaign writes over the report of
another one. A campaign that starts where another one ran renames that one's
`campaign.json` to the first free of `campaign.json.bak`,
`campaign.json.bak.1`, ..., says so, and removes its review, its manifest and
its suite's report, which would say something of other programs; one that
resumes it does the same with `campaign.json` at its end. The rows of a
campaign that was ended stand in `rows.jsonl` alone, and that file is kept as
`rows.jsonl.bak`. `--resume` reads both. The artifacts are not kept: each task
of either arm starts in an empty `runs/run-R/task-I/`, and
`runs/run-R/task-I.json` beside it holds the row that the directory belongs
to. A row whose artifacts a later run has written over is not reused. A start
that is refused (a file that is not there, a filter that leaves no task, a
wrong number) leaves the campaign that stands there as it is.
A directory that holds a file of somebody else under a name that the campaign
writes (`campaign.json`, `campaign.md`, `rows.jsonl`, `manifest.json`, `runs/`)
is refused, and nothing is written there. The suite does the same for the files
of its action (`suite.json`, `tests/<id>.py`, `report.json`, `report.md`,
`summary.json`).
Task-name filters `only` / `skip` (spec list or comma string, `only(List)`/
`skip(List)`, CLI `--only NAMES` / `--skip NAMES`, endpoint fields) run a
subset of expanded tasks while preserving original task indices (rows,
summaries and resume-by-index stay compatible), report
`filters: {only, skip}`, print filter context in CLI, and fail explicitly
when no task remains or a name is no task's. `fail_fast: true` / `fail_fast(true)` / CLI
`--fail-fast` / endpoint `fail_fast` stops after the first rejected task row,
reporting `fail_fast`, `stopped_early`, `expected_tasks = task_count*repeat`
and zero-run summaries for unrun tasks; campaign review accepts these stopped
campaigns as internally consistent. A task that fails before writing a report
(for example an unreadable charter after retries, an empty prompt or an unsafe
path) is recorded as a failed row of its own arm, with what its questions cost
and a minimal failed report, instead of aborting the campaign; a prompt whose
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
bitwise, geometry, logic, strings, lists, data structures and databases, each with one task text,
Python tests (4 to 12 entries for a function, 30 and 48 for the two master
classes) and a reference solution.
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
[--resume FILE] [--fail-fast] [--repairs N] [--test-repairs N] [--out DIR]`;
run an exported suite with
`coding/workflow/bugyguard_bench.pl -- --file <out>/suite.json`; endpoint
`POST /v1/bugyguard/suite` accepts `campaign`/`campaign_file`,
`resume`/`resume_file`, `fail_fast`, `review`, `cache`, `manifest` and
`test_repairs`.
Master tasks carry stronger invariant/mutation tests: `btree_master` has 30
entries including an independent level/node/occupancy/bounds checker after
every insert and delete for t=2,3,4; `mvcc_acid` has 48 entries including an
80-round randomized two-transaction snapshot-isolation/conflict/reference-model
loop.

The rules that make the two arms comparable (3.1.0;
`test/bugyguard/campaign.pl` holds them):

- ONE TEXT. Arm M's question is the task's `prompt`, arm E's text, between
  `Write Python code that defines this.` and `Reply with only the Python
  code.` A rule that a test checks stands in that text.
- NO ANSWER IN A PROMPT. No example of arm E's prompts
  (`coding/plan/derive.pl`, `coding/plan/ask.pl`, the question after a failed
  test) has the name of a bank's function, and none solves a task of the bank
  or of `coding/plan/tasks.pl` when it is given the task's name.
- NO ARM SEES THE HIDDEN TEST. `test_repairs(N)` / `--test-repairs N` is 0
  where nothing is said. With N above 0 arm E sees the command, the exit
  status and the end of the output of its failed test, and may mend its facts
  N times; arm M has no such try, so the two arms then have different rules,
  and `report.md` and `campaign.md` say so. `repairs(N)` (2) is something
  else: arm E's own rules refuse a definition before any hidden test runs,
  and the model is asked again. So arm E may ask more than one question, and
  arm M asks one; `calls` has the number.
- THE RATES of the report are the accepted rows over the rows in which the
  model answered, and `none` where it answered no row. Beside them it gives how
  many rows were accepted with the first program, after a test repair, and at
  a later attempt, and how many got no answer. Where there are such rows, the
  two rates are of different tasks: the report then gives both arms' numbers
  for the pairs that both of them answered.
- THE MODEL AND ITS SETTINGS are in the report, and the version of the bank,
  each as the campaign recorded it (`not recorded` for an older campaign).
- FACTS FROM THE BANK. Where a task has `sheets`, arm E builds from facts that
  the bank supplies. The report gives the number of such rows: they are no
  measurement of the model in arm E. `evm_tasks.json` has none.
- A TEST THAT CAME TO ITS END. A generated test script ends with status 0 only
  where it reached its last line: a program that ends the process while it is
  imported, such as `sys.exit(main())`, fails.

`evm_tasks.json` is version 2 of the bank; `suite.json`, `campaign.json` and
`summary.json` name it as `bank_version`.
RESULTS OF VERSION 1 CANNOT BE COMPARED WITH
RESULTS OF VERSION 2. In version 1 the arms had two different texts (arm E's
named rules that arm M's did not, and the reverse), wrong programs for 14 of
the 28 functions and for both classes passed the tests (an `is_prime` that
takes 4 for a prime, a `BTree(1)`, a commit after a rollback), and the test of
`btree_master` refused every valid B-tree of another shape than a split on the
way down gives. In version 2 `power` goes up to exponent 6, so that each
result fits in 64 bits, and the last test of `smallest_divisor` is the square
of a prime: with a large prime in its place, a right program that tries each
number had a thousand million steps to do, and passed on a fast machine alone.

Bounded master evidence, MADE WITH VERSION 1, is recorded in
`~/cocolog-bench/bugyguard-master-bounded-20261228-204305/` (0/4 passed:
class tasks are outside the current derive IR/charter type system and M
generated faulty code).

Master task contract artifacts: `coding/workflow/master_contract.pl`
(`workflow_master_run/2`) reads `coding/workflow/suites/master_contracts.json`
and the master tasks in `evm_tasks.json`; actions `list`, `export`,
`validate`, `run` write per-task `spec`, `invariants`, `transformations`,
`obligations`, `facts`, `ir`, `tests` and `report` JSON files, generated
`tests/<id>.py` and `summary.json`; `list` runs no reference, so its
`validated` is 0. Reference solutions are validated against
the strengthened suite in a temporary work directory and removed. Facts are
marked `consistent` with `independent: false` where the reference passed its
tests, and `proposed` where it did not. A fact that no test checks has
`"tested": false` in the contract; it is `untested` with `evidence: none`
whatever the reference does, and the artifact's `untested` counts such facts
(one: BF-4, that `validate()` is false for a broken tree, as no method makes a
broken tree). The IR artifact records
`python_class_contract` and the current derive IR limitation. CLI
`coding/workflow/bugyguard_master.pl -- --action list|export|validate|run
[--id TASK] [--out DIR]`; endpoint `POST /v1/bugyguard/master`.

Run history ledger: `coding/workflow/history.pl` (`workflow_history_run/2`)
reads the history JSONL file (default `~/.local/state/bugyguard/history.jsonl`,
env `BUGYGUARD_HISTORY`, or `history_file`/`--file`) and summarizes entries,
invalid lines, pass/fail, calls/prompt/completion tokens, model/total seconds,
cache/source counts, per-kind aggregates (with averages/cache hits),
review/repair/regression totals, pass rate, dry-run totals (`dry_runs`
total/passed/failed) and recent rows. Optional filters `kind(K)`, `repo(R)`,
`task_id(T)`/`task(T)`, `dry_run(Bool)`, `pass(Bool)`, `since(Ts)`, `until(Ts)`
filter valid entries before aggregation and report `scanned`, matching
`entries`, `filtered_out` and active `filters`; recent rows follow the filtered
set. A value that a filter does not take (`until("2026-01-01")`, `pass(no)`) is
an error, a number is the text of a task's id, and an entry with no `ts` is in
no range of time. `repo(R)` finds the entries that name their repository
(repository tasks, patch applies and batches), however the path is written. A
run that starts others has one entry of its own, and each of the others has one
that names the outer run in `parent` (`kind`, `artifacts`): a repository task,
its bundle, its prompts. `runs`, `passed`, `failed`, `pass_rate` and `metrics`
count such a run once, by the outermost of its entries that match, also where
two runs used one directory; `entries`, `kinds`, `cache` and `sources` count
every entry. An entry of an earlier version has no `parent`, so a repository
task of such a version counts as three runs or more, and its calls three times.
A history that cannot be read is an error. Writes `history.json`.
`action(clear)` removes valid entries matching the active filters, keeps the
history of before in `<file>.bak` or the first free one of `<file>.bak.1`,
`<file>.bak.2` and so on, preserves non-matching valid entries, invalid lines
and what other runs append meanwhile, and reports `removed`, `remaining`,
`remaining_lines` and `backup_path` (no-match/missing-file are no-ops).
`action(list)` returns matching valid raw entries in `records` (limited by
`limit`, 10 unless it is given and 1000 at most, input order); `action(export)`
writes all matching valid entries
(ignoring limit) as JSONL to `export_file` and reports `export_file`,
`export_exists`, `exported` (missing/unwritable export_file and the history
itself fail; missing history exports empty JSONL). CLI:
`coding/workflow/bugyguard_history.pl -- [--file FILE] [--out DIR] [--limit N]
[--kind KIND] [--repo PATH] [--task ID] [--dry-run|--not-dry-run]
[--pass|--fail] [--since TS] [--until TS] [--action
stats|clear|list|export|--stats|--clear|--list|--export] [--export-file FILE]`;
endpoint: `POST /v1/bugyguard/history`. Repository task runs append a
`kind: repo-task` history record (task id, objective, `repo`, dry-run/test/
acceptance/review/repair/regression/git/tokens/seconds); prompt history records
`kind: prompt`.

Patch application: `coding/workflow/patch_apply.pl`
(`workflow_patch_apply/3`) applies a source run's `changes.patch` to a clean
target git repository. Four switches guard the target, and each is true by
default: `dry_run` (alias `preview`), `review_source` (alias
`require_review`), `review_gate` (alias `review`) and `rollback_on_failure`.
A switch is `true` or `false` (the texts `true`, `on`, `yes`, `false`, `off` and
`no` are read so too), `null` means that it is not given, and any other value
(`1`, `"True"`) is refused. A switch with two names is on where one of them is
`true`. So an apply with no switch in its spec is a reviewed preview, and
`"dry_run": false` authorizes the write in the target. `test_cmd`,
`commit_message`, `revision` and `apply_dir` are texts, `task_id` is a text or a
number, and another value is refused too. At least one check is required:
`test_cmd`, `acceptance`, or a stored check that `regressions` loads.
`timeout_ms` (or `test_timeout`) limits the tests, a whole number above 0; the
default is 120000.

With `review_source` the source run must pass independent review first; the
accepted review is written to `source-review.json` and embedded as
`source_review` / `source_review_required` in the closure and CLI output, and
`review_source: false` records it as skipped. The patch must change the files
of `patch.json` and no other one, as git itself reads the patch, and a section
that deletes or renames a file, changes its mode or makes it a link is refused.
With `review_gate` the initial commit is deferred: accepted runs may then commit
and refresh closure/git/revision evidence, and rejected runs fail (`review gate
rejected: N failed check(s)`), skip the commit and restore the files when
`rollback_on_failure` is on; the `review` summary is embedded in closure and
CLI, and apply review checks `review_gate_artifact`. The review runs once more
at the end, after the commit: what it rejects then (a hook of the target that
changed the committed file, for example) makes `pass` false in the closure too,
with the reason in `error` and this review in `review`. The commit stays; where
there is none the files are restored. `dry_run` applies and tests the patch
inside an isolated clone under `<out>/work/repo` without committing;
closure/CLI/endpoint record `dry_run`, `work_repo`, `target_workspace`,
`target_unchanged` and `workspace`, the target repository stays untouched,
`review_gate` composes with the preview, and apply review checks
`dry_run_evidence`. The target is known by its real path, so a link, a dot or a
slash at the end of `repo` names the same repository. `apply_dir` defaults
to the source repo-task closure's `patch_apply_dir`, to the `apply_dir` of a
source that is an apply itself, or to the repo root, and can be overridden. A
`repo` that is a directory of its repository gets the patch at the same place of
that repository, where it is another clone of the source's, and else as far
below `repo` as the source had it below its own. The
directory must be there in the target: where the source run made it, make it
first (git shows no empty directory). One that leaves the target or is git's own
is refused. With one in a submodule the commit is made in that submodule. A
batch commits in the target alone, and git refuses a file of a submodule there.
`regressions: true` / `regression: true` with `regression_file`
loads and replays stored failing checks for the target repository and task id
(spec `task_id` or source repo-task closure; with neither it is refused), and
records failing
non-base checks back into the persistent JSONL store (`regressions.json`
artifact/closure/endpoint/CLI, review `regressions_artifact`). Touched files
are snapshotted under `backup/`, `git apply --check` runs before `git apply`,
applied files are compared with source workspace files when available (so a run
whose workspace files were changed since cannot be applied any more), the
tests and acceptance checks run through the acceptance wrapper, and
`commit_message` commits the applied files on success. After the tests the
files are compared again: an applied file that changed meanwhile fails the run,
with a commit or without one, and a preview too (with the review gate on, it is
the review that finds it). They are compared once more before the commit, which
is refused for a file that changed.

On failure, also where `git apply` stops in the middle, a hook refuses the
commit or an artifact cannot be written, `rollback_on_failure` gives the target
back: each file of the patch with its bytes, its mode and its times, no new
file, no new directory that is empty then, and nothing of them staged. What the
tests made or changed beside these files stays, and `status_after` shows it. A
file of the patch that somebody, the user or the tests, changed after the patch
was applied is left as it is: its row in `rollback` says `changed_since`, and
`rolled_back` is false. It is false too where a file could not be given back
(`error`). A commit that was made stays, and the report says so. The names of
the files go to git in one command of 16 KB at most: a patch with more of them
(some hundred files) cannot be committed, and the run fails with this reason. A
run that is killed gives nothing back and writes no `apply.json`; `git -C
TARGET apply -p1 -R OUT/changes.patch` (with `TARGET/APPLY_DIR` where there is an
`apply_dir`) takes its patch out. The next apply in this directory keeps the
`backup/` of the killed run as `backup.bak`; one that is refused there
meanwhile, as the target is not clean, leaves that patch there.

Artifacts: `apply.json`, `report.json`, `source-review.json`,
`regressions.json`, `tests.json`, `tests.log`, `acceptance.json`, `git.json`,
`rollback.json`, `backup.json`, `patch.json`, `changes.patch`, and with the
review gate `gate_review.json` (the review that `review` in the closure sums
up) and `review.json` (the last one); CLI: `coding/workflow/bugyguard_apply.pl --
--file SPEC.json [--out DIR]` (default `coding/workflow/runs/apply-<time>`,
with a number behind it where another run has this name; git ignores it in this
repository); endpoint: `POST /v1/bugyguard/apply`. A directory that holds an
earlier apply can be used again: its reports, its logs and its patch are removed
first. What it left under `backup/`, `staged/`, `acceptance/` and `work/` stays
until a run writes over it, and a manifest lists it too. The directory
of the source run is refused, and so is one where the artifacts would write
over other files: one with tracked files of the target, one with an
`apply.json` or a `report.json` that no apply wrote (the directory of another
run), and one where no run of this tool was and that has a file with the name of
an artifact (`changes.patch`, `tests.log`) or a `backup/`. A preview refuses a
directory in the target too, unless git ignores it. Nothing is written into a
directory that is refused. A target that stands under its `work/` stays as it
is: the clone then has another name.

Patch batch apply: `coding/workflow/patch_batch.pl`
(`workflow_patch_batch_run/3`) applies a `runs` list of source runs
atomically. Each source patch is validated and independently reviewed
(`review_source`/`require_review`, default true), then applied sequentially
inside a staging clone under `<out>/work/repo` to prove composition and build
one combined `changes.patch`/`patch.json`. Two sources may change one file as
long as git applies the one patch after the other; a source that changes what
an earlier one changed is refused, and so is a patch that is not what its own
run wrote. The combined patch is applied once to the clean target with
snapshots under `backup/`, verification against copies of the staged files
under `staged/`, tests/acceptance/regressions, optional commit and the rollback
of the single apply (`rollback_on_failure`, default true). `dry_run`/`preview`
and `review_gate`/`review` are false by default: unlike the single apply, a
batch writes to the target unless its spec says `"dry_run": true`. The
switches, the texts and the artifact directory are taken as the single apply
takes them, and at least one check is required here too. `runs` entries may be
strings or
`{"run":..., "apply_dir":...}` objects, and an empty entry is refused; an absent
`apply_dir` is chosen for each source as the single apply chooses it (here the
directory may also be one that an earlier source makes), and
`test_dir` selects the test working directory (defaults to the common apply dir
or repo root); it must be there once the patches are staged. A link in
`apply_dir` or `test_dir` is followed, and one that leaves the target or leads
into git's own directory is refused.
`dry_run`/`preview` runs only inside the clone and leaves the target untouched.
`review_gate: true` / `review: true` defers the combined commit until the
initial batch closure passes independent review: accepted runs commit and
refresh closure/git/revision/status evidence, rejected runs fail (`review gate
rejected: N failed check(s)`), skip the commit and roll back when
`rollback_on_failure` is on; the `review` summary and `review.json` are
embedded and apply review checks `review_gate_artifact` alongside
`batch_evidence`.
Closure/CLI/endpoint (`POST /v1/bugyguard/batch`, CLI
`coding/workflow/bugyguard_batch.pl -- --file SPEC.json`) expose
`kind: patch-batch`, `source_runs`, `source_count`, per-source `sources`
rows, combined patch/files and review/regression/dry-run evidence; artifacts
include `source-review-N.json` and, once every source is staged,
`sources.json`; review mode `patch-batch` adds `batch_evidence`.

Independent review: `coding/workflow/review.pl` (`workflow_review_run/3`)
reads a completed run directory (prompt, bundle, repository task, patch apply
or batch, campaign) and checks its evidence without a model.
Prompt runs cross-check report flags against `proof.json`, `execution.json`,
`workspace_verification.json`, `transformations.json` (including workspace
file contents and embed markers), formal/knowledge artifacts, `evidence.json`
(no rejected facts), `tests.json` and logs, counterexample analysis,
`git.json` and the actual commit object/tree in the repository (with the
write-dir path prefix). Bundle runs also match each task row against its
task report and review its `tasks/task-N/` directory in the same way; the
directory of a task that only an earlier bundle had is passed over.
Repository-task runs additionally verify closure agreement (the acceptance
matrix, the context checks, the git state and the gate's review are the same in
each file that holds them), acceptance
checks including log files and regenerated `.rc` return codes, discovery,
selection, charter and repository revisions. Patch-apply runs check the
source review artifact, batch source reviews/evidence, regression corpus
artifact, dry-run preview evidence (the clone stands at the revision of the
target that the run recorded; what the target does later does not matter),
applied files against the digests that the apply recorded, tests, acceptance,
rollback and real git commit evidence, and that `report.json` is the copy of
`apply.json`. Campaign runs (`campaign.json` present) use mode `campaign` and
check `campaign_pass`, `campaign_rows` (`rows.jsonl` equality and row
shape/artifact/review arithmetic), `campaign_reviews` (each row vs the report
of its run, and its review fields vs the run's `review.json`; a row of arm M,
which has no review, vs the result of its hidden test; the detail says
how many rows had no review), `campaign_summaries`, `campaign_totals` and
`review_metrics`, `campaign_pairs` (E/M deltas), `campaign_resume`
(`resumed_from` rows vs resume counts) and `campaign_artifacts`. The review writes `review.json`
(`mode`, `verdict: accepted|rejected`, `claimed_pass`, per-check results,
counts, findings) and can be invoked with `coding/workflow/bugyguard_review.pl
-- --run DIR [--out FILE] [--manifest]`; a failed check or a failed run
yields `rejected` and exit 1. Of a campaign only the record is judged: one that
did not reach its `min_pass_rate` is accepted where its numbers agree with its
runs, and `claimed_pass` is false. With `manifest(true)` / `--manifest` /
endpoint `manifest: true`, the review creates/refreshes
`<run>/manifest.json` after writing `review.json`, sealing the review output
included. A run that failed is sealed as it is; a run that does not match its
manifest, or whose manifest is gone, is not. Quality/reply add
`manifest_created`, `manifest_file` and `manifest_file_count`.

Each source is held to the formal program: it is what the writer makes of it,
or, where the writer has changed since, the text whose `sha256` the run
recorded. So a prompt run whose test command changed the delivered file (a
formatter) can pass, and its review refuses it. Patches and applied files are
held to their recorded `sha256`, and
a commit to the content that the run wrote, as it stands in the commit: no
filter of the repository is run for that. Where a filter makes the committed
text, the check's detail says that it was not compared. A run of an earlier
version has no digests: its patch is held to its length alone, and the check's
detail says so. A path that lies inside the directory where the run was made is
read inside the directory under review, so a run may be moved, and a copy is
judged by its own files. A gated run keeps the review of its gate in
`gate_review.json`; `review.json` is the last review. A directory can be used
again: a prompt run, a bundle, a repository task or a campaign there removes the
closure of an earlier repository task or apply, and every run the reviews and
the manifest of the one before. It is judged as what it is, by its own files.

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
| 5 execution | runs the same traces in the workflow implementation and an independent reference implementation (clauses of its own for each operation), comparing `observe` outputs | `execution.json` |
| 6 counterexample analysis | preserves a failing state + trace + violated obligations; calls the domain repair rule, applies the corrected transformation, and replays the trace; `unresolved` counts the counterexamples without a repair that succeeded | `counterexample_analysis.json`, `counterexamples/` |

A formula type fault names the smallest failing AST subformula and the
formula slot (`formula (value)`, `iterate update 2 (value)`, `count (where)`,
etc.). In a sheet that a model or a caller writes (method A, supplied sheets)
it also gives the place in that formula's own text (for example
`[failing subformula: `len(n)` at characters 5-10, line 1, column 5]`): the
failing subformula is matched with located source tokens, so equivalent
spellings (`quot(x, 2)` / `x quot 2`, `get(xs, i)` / `xs[i]`, `&&` / `and`,
parentheses, negative literals) keep their exact span, and a subformula that
stands there more than once gets no place. In method B the rules make the
formula texts from a `DEFINITION` line, so these faults give no place. Method
B's repair questions pull the bracket-named subformulas into a separate
`THE FAILING SUBFORMULAS` list and ask for corrected definition lines. Formula
parsing faults quote the formula and locate the unexpected token or the
formula end in the quoted text when possible. Formula-computation example
mismatches name the failing root formula node; other computations list their
candidate formula nodes alongside the example/expected/actual outcome.

Repair questions use a focused correction guide with one `HOW TO CORRECT
THESE FAULTS` remedy per recurring fault (update syntax, state starts,
missing update state, ranges, refusals, facts, or the named formula part).
A loop that runs out of steps also gets a loop-progress diagnosis: when every
control state in the `While` formula can keep its old value along compatible
update branches, Bugyguard names the exact control-state update formula(s)
so the model can rewrite those formulas instead of guessing from
all candidate nodes. Complementary branches (`if C then i else i+1` with its
mirror) are not reported as stalls. A mismatch whose outcome is
`out_of_range` names the parameter `RANGE` as the failing part where the
example's argument is outside it; where a function that the formulas call
refused its argument, it names that function's range. An example with an error
that nothing in the sheets raises asks for the missing refusal, and blames no
formula.

For an exact loop-update fault, Bugyguard asks the model for only the
corrected failing formula line(s) (`derive_formula_fix`), checks that every
branch actually makes the control state progress, patches those update
formulas in the concept's computation JSON, and rechecks the program. For a
definition/formula fault in an incoming answer or a program check, it asks
only for a corrected `DEFINITION:` line (`derive_definition_fix`), re-reads
it, and preserves the accepted ranges/refusals/facts for the normal repair
loop. Both paths use formula-language replies only, never code. When only example outcomes disagree
with a valid formula, a bounded fact-correction path (`derive_fact_fix`) asks
the model for the outcomes of those calls again, and shows neither its first
answer nor the value of the definition. The stored facts are corrected only
where each second answer is what the definition gives; formulas and code are
untouched.

A suite passes when it has a trace and every trace is ok. A trace that a hook of
the domain did not give is a row that is not ok, with the reason in `error`.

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
artifacts/checks, M gets only the task prompt and model backend. It also needs
the rules of the task bank above: one text for both arms, no answer in a
prompt, no arm that sees the hidden test. THE E-vs-M NUMBERS OF THIS FILE WERE
MEASURED BEFORE 3.1.0, WITHOUT THESE RULES, AND ARE NO FAIR COMPARISON; each
stands below with what was unequal. No number has been measured under the new
rules yet. Measure
quality (obligations/reference cases), wall time, model call tokens and
repair rounds.

## Run

From the root of this repository, which stands beside a built cocolog; the
library path has the directory that holds both, as the modules are
`library(reasoning/...)`:

```sh
export COCOLOG_LIBRARY="$(cd .. && pwd):$(cd ../cocolog && pwd)/library"
../cocolog/cocolog -s coding/workflow/run.pl -- --problem btree --out /tmp/btree-wf
../cocolog/cocolog -s coding/workflow/run.pl -- --problem counter --out /tmp/counter-wf
../cocolog/cocolog -s coding/workflow/run.pl -- --problem counter-faulty --out /tmp/counter-repair
```

Options: `--problem btree|counter|counter-faulty|stable_sort|running_max|word_count|mvccs`,
`--out DIR` (made with its parents; the results and counterexamples of an earlier
run in it are taken out first, so a run that an error ends leaves no report; it is
refused where it has files of these names that no run wrote),
`--steps N`, `--proof-seeds A,B`, `--exec-seeds A,B`, `--repairs N`,
`--knowledge-attempts N`. An option's value that does not read is a usage error.
Exit status is 0 exactly when both proof obligations and reference execution
pass.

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

`scripted_traces` and the two hooks of stage 6 may have no clause for `foo`. An
operation or a `violations` that fails is a counterexample, and a trace hook that
gives no trace is a row that is not ok. Any other hook that fails ends the run
with an error that names the hook.

Stage 5 finds only what the two sides do not share. So the reference calls no
predicate that an operation computes with, the traces reach every operation, and
`observe` shows what it changed. Where the task fixes a fact, another answer of
the model is a fault in `validate_knowledge`: where both sides take the fact, a
wrong one makes no difference between them.

Built-in examples:

- `domains/btree.pl` — B-Tree with top-down split insertion and recursive
  delete (borrow left/right, merge, root contraction), compared against a
  sorted-list reference. Obligations: key order, non-root occupancy,
  child count, BST order, equal leaf depth, root contract. The traces grow with
  the degree (2 to 8), so that each of them splits, borrows, merges and contracts
  the root.
- `domains/counter.pl` / `domains/counter_common.pl` — bounded counter
  with clamping add/remove, proving the engine is not B-Tree specific.
- `domains/counter_faulty.pl` — same counter with a faulty `add` that
  forgets the upper bound, exercising counterexample capture and repair.
- `domains/task_stable_sort.pl`, `domains/task_running_max.pl`,
  `domains/task_word_count.pl` — benchmark tasks from
  `coding/plan/tasks.pl` with their hidden cases (`bench_cases/2`).
  `stable_sort` takes direction and tie facts from stage 1 and validates
  them against the task, and so does `word_count` with the separator fact (only
  the character space ends a word; the reference has that from the task);
  `running_max` keeps input and running maxima and checks them against
  an independent reference.
- `domains/task_mvccs.pl` — the harder `mvccs` benchmark task from
  `coding/bench/tasks.pl`: a multi-version B-tree of minimum degree 2 with
  one writer and snapshot readers (`i`, `c`, `b`, `r`, `p`, `e` command
  lines). Workflow state keeps the committed B-tree and each reader's
  immutable snapshot tree using `btree.pl`'s insertion; the reference
  keeps committed and snapshot sorted key lists; the random traces hold all six
  commands on three readers; 11 hidden stdin/stdout cases come from
  `bench_task(mvccs, Spec, Cases)`.

To run a new problem, add its file under `domains/`, import it in
`run.pl`, and map `--problem` name to the domain atom.

## The workflow on hand-written domains

`bench.pl` runs the task domains with their hidden cases, records quality
(workflow proof, reference execution, hidden cases right), wall time and model
calls/tokens, and writes `<out>/summary.json`. IT IS NO ARM OF THE E-vs-M
BENCHMARK: the program of each domain is written by hand in `domains/`, and
only the facts of stage 1 can come from a model. They are refused unless they
have the values that the domain's file names, and after
`--knowledge-attempts` refused replies the domain's own facts are taken. So its
rows pass with a model that answers only nonsense, and with no model at all;
each says `implementation: hand_written` and `counted_as_e: false`, and none
can be compared with a row of `bench_m.pl`. A task that could not run is a row
with `pass: false` and its `error`:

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
and reports `knowledge_source=seed`; with facts from the model it is `model`,
with its calls/prompt/completion tokens in the line and in `summary.json`.

### Programs of the model alone

`bench_m.pl` makes one direct model call for the C benchmark task (no
reasoning endpoint or loop), writes the C program, compiles
it with clang and runs the task's hidden cases:

```sh
../cocolog/cocolog -s coding/workflow/bench_m.pl -- \
    --task mvccs --out ~/cocolog-bench/mvccs-M-bonsai
```

It writes `spec.txt`, `reply.txt`, `m.c`, `compile.txt` and `result.json`,
with the model and its settings, pass/cases right, compile status, model
calls/tokens and wall time. Where the question got no answer, `have_reply` is
false and nothing is compiled. `replayed` is above 0 where the reply is one
that the live library had kept of the same question: set `REASON_API_CACHE=off`
to ask the model again. Without `--out` each run has a new directory below
`coding/workflow/runs/`. The program runs without the keys of the process. The
same holds of the next harness.

For a `coding/plan/tasks.pl` task with the three language targets, the M
harness `bench_plan_m.pl` makes one direct model call per language and
tests Python, C and Cocolog implementations against the task's hidden
cases:

```sh
../cocolog/cocolog -s coding/workflow/bench_plan_m.pl -- \
    --task triangle_kind --out ~/cocolog-bench/M-triangle_kind
```

It writes `<out>/<lang>/result.json` and `<out>/summary.json`; the output
directory may be relative, and is made where it is not there. A Cocolog
predicate is asked for its first answer only. The E
counterpart is `tools/plan/bench.pl --method plan --repairs 2 TASK`, which
plans one IR and reports cases right for Cocolog, Python and C.

## Repository transformations and autonomous progression

`coding/workflow/repo_transform.pl` (`workflow_repo_transform_run/3`) is a
repository-level existing-code transformation runner. Its operations are
`replace_range`, `delete_range`, `insert_before` (`start_line`),
`insert_after` (`end_line` alone is enough), `replace_predicate` and
`replace_python_function`. It writes `repo_ir.json`, `transformations.json`,
`changes.patch` and `report.json`.

- What is checked: `expected_text` and `expected_sha256` before each
  operation, of every kind; that the lines are in the file; that a `.pl` or
  `.py` file reads after the change (`parse_status` is `not_applicable` for a
  file that does not read before it, as one with an operator of an imported
  library or a program of Perl); then `test_cmd`, which has 120 s and no input,
  and for a dry run `git apply --check` against the target. `test_pass` and
  `apply_check` are null where nothing was checked; a `test_cmd` of blanks is
  none. `revision` is a commit by any name that git knows (a digest or its
  first characters, a branch, a tag). The texts in `preconditions`,
  `postconditions` and `invariants` are copied into the report, and nothing
  checks them (`contract_texts`).
- Each byte that an operation does not name stays as it is: line ends,
  a byte order mark, a last line with no newline. New lines end as the lines
  that they replace. A file with a NUL byte is refused.
- The file must be one that git tracks. A symbolic link that leads out of
  the repository is refused.
- A dry run, the default, works in a clone, and the repository must have no
  uncommitted change. The clone is `OUT/work/repo`, or `repo-1`, `repo-2` and
  so on where that name is taken: no directory is removed, and `work_repo`
  names the one of the run.
- Only an explicit `"dry_run": false` writes in the repository itself: nothing
  where one operation is refused, and where the test fails or the report cannot
  be written each file has its old bytes again. An uncommitted edit of the
  user's stays and is not in the patch. A text that somebody saved in such a
  file after the run had written it is kept in `OUT/backup/`, and the report
  names it. `target_unchanged` is measured after the run. A run that is stopped
  from outside while the test runs leaves the change there:
  `git apply -R OUT/changes.patch` takes it back. Until then another run with
  this output directory is refused, as it would write over that patch.
- `dry_run` is a switch: true or false. The texts true, on, yes, false, off
  and no are read so, null is as if the field were not there, and another value
  is refused by the name of the switch. The same holds for `commit`, `ask` and
  `costs` of the runners below.

`coding/workflow/autonomous.pl` and
`coding/workflow/bugyguard_autonomous.pl` integrate the existing
reasoning-owned `coding/repo` loop (task selection from open-work list,
rule derivation, repair and repository step) into a scored artifact run
(`summary.json`, `rounds.jsonl`, `report.md`, `test.log`) with zero model
calls in the implementation path. The repository must have no uncommitted
change and no untracked file; a run over another one is refused before the
loop starts. Only a step of the loop changes the repository: its commit, and
the files that git ignores, as the builds and the tests of the step made them
in its clone; one that is newer in the repository stays. A repair that
the loop refuses to make a step of stays a tree below the output directory
(`refused_trees` in the summary), and its round is not done. With
`--no-commit` the step is a commit of its clone alone, and `test/run.sh`
runs in that clone. Neither the loop nor `test/run.sh` sees a key of the
program: no model is asked. `rounds` and
`jobs` are whole numbers, 1 or more: another value is refused. An output
directory that has the rounds of an earlier run is refused, and so is a path
with a single quote, which the loop's commands cannot hold.

These runners, the knowledge loop, the counterexample diagnosis and the
repository-loop wrapper (sections below) write a report: where a run cannot
begin or go on, `error` has the reason. An output directory is refused where it
is the repository itself, or has a report or an artifact of that name that none
of these runners wrote: nothing is written in it, and the reason is only
printed. With no output directory given each run makes one of its own below
`coding/workflow/runs/`, also where two begin in one second. `AUTONOMOUS.md` at
the repository root is
the staged plan and honest status record for these capabilities.

## Limits and scope

Bugyguard is proven for bounded function prompts and bounded repository tasks
using supplied sheets or model-extracted facts, plus one small synthetic
multi-file Python package that the test suite makes. A task in a real
repository with facts from a model is not proven yet.
Arbitrary large features, open-ended prose/cost tasks and
whole-repository refactors remain outside proven scope. Default-model
free-form derivation works on simple bounded prompts but can need fact
repairs; supplied sheets/offline mode is the deterministic path. A model fact
that says `int_overflow` for an argument outside a declared numeric parameter
`RANGE` is dropped before sheet validation (every other fact out there is
checked), a `RANGE` line may carry several `P is from A to B.` segments
separated by `. ` or `, ` (one per parameter), `else` is accepted as a synonym
for `otherwise` in conditional definitions (with or without a comma), Python
`A if C else B` is read as a conditional, `true when C`/`false when C` are
read as boolean conditionals, and `%`/`mod` are the remainder with the sign of
the right side, as in Python (`rem` has the sign of the left side). In a
formula `&&`, `||` and `!` are read as `and`, `or` and `not`. A valid model
definition is kept even when the reasoning's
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
verified rows and reruns after manifest failure.

## Tests

```sh
sh run-tests.sh workflow
```

or directly:

```sh
COCOLOG_LIBRARY="$(cd .. && pwd):$(cd ../cocolog && pwd)/library" \
    ../cocolog/cocolog -s test/workflow.pl
```

`test/bugyguard/campaign.pl` (run the same way) holds the rules of the
campaigns and of the task bank that the sections above name,
`test/bugyguard/prompt_run.pl` what a run says and keeps (verdict,
evidence, cache, records, reproductions),
`test/bugyguard/prompt_write.pl` what a run and a bundle write into a
workspace, take back and commit, and what the command lines answer, and
`test/bugyguard/review.pl` what the two reviews refuse and go on accepting.

The case checks B-Tree and counter workflows, malformed-state obligation
detection, counterexample preservation and repair, knowledge validation,
model knowledge acquisition and repair rounds using
`reason_live_stub/3`, token/usage accounting, the four task domains and
their hidden cases, the benchmark runner's summary, and the CLI exit
statuses. Its `hardening` section runs a task with supplied sheets on a
synthetic multi-file Python package, which the test makes,
through `unittest discover`, review-gated commit, seeded regression
load/replay, automatic manifest creation/verification, independent review
and a failing change that rolls back without moving HEAD. The
`bench_suite` section checks the 30-task E-vs-M bank list/filters, validates
all 30 reference solutions, exports hard and master pair suites with
compilable test scripts, exercises campaign report aggregation and the full
export+campaign+report+manifest run action with a supplied-sheet task and
stubbed M code, and exercises the CLI list/export/validate/report paths.
A section that stops before its end is a red check with its name, and the
sections after it still run.

### Modules with no test

Every other module of this directory is named or loaded by a case of
`run-tests.sh` (`test/bugyguard/claims.pl` holds this list to the files):

- `class_synth_tests.pl`, which only runs `test/bugyguard/class_synth.pl`.

That a case loads a module does not say that it runs all of it. No case asks a
real model: a stub answers, or a server on this machine. Of
`coding/workflow/autonomous.pl` and `coding/workflow/autonomous_repo_loop.pl`
`test/bugyguard/repo_engine.pl` checks what they refuse, what they tell their
loop and what they report; the loop is a stub there, or ends at once. No case
has a whole run of them: one over the small repository of `coding/repo/toy`
takes minutes.

### Contracts, class backends and the knowledge loop

`sh run-tests.sh bugyguard/engine_local` checks the older engine, the local
backend's scripts and the Goal A bench: each domain with one of its predicates
broken, a domain whose hooks give nothing, the wrapper's hosts, port, proxy, time
limits and signals, the GPU service with a stand-in for docker, the canary, the
two bench runners against stubs and a loopback server that fails, and what the
scripts under `goals-amd/` may remove or change.

Class-contract kernel: `coding/workflow/class_kernel.pl` and CLI
`coding/workflow/bugyguard_class.pl -- --action run [--id TASK] [--out DIR]`
carry reasoning-owned Python class libraries (`coding/workflow/class_libraries/`)
for the master class tasks (`BTree`, `MVCCStore`), run the bank tests with
zero model calls, and write per-task `solution.py`, `test.py`, `test.log`,
`result.json`, plus `rows.jsonl`, `summary.json` and `report.md`.
Each selected task has a row, also a task that could not run (`exit`
`not_run`, no pass; the reason is on the error output), and the run passes only
when every row passed: the program ended with 0 after its last test, and the
task has tests. `--action list` runs nothing and passes. A task id names a
directory that the run clears, so an id with `/`, `\` or `..` is refused, and so
is an output directory with a report, or a directory of a task's name, that no
run wrote.
`master-all` evidence: 2/2 passed (30 B-tree tests, 45 MVCC tests), model calls 0;
those were the tests of bank version 1. The libraries pass version 2 too (30 and 48).

Class backends: `coding/workflow/class_libraries_c/` (C shared-library sources +
ctypes adapters) and `coding/workflow/class_libraries_cocolog/` (Cocolog
predicates behind persistent JSON-line adapters) implement the `BTree` and
`MVCCStore` class contracts. Validate with
`cocolog -s coding/workflow/goals-amd/class_backend_runner.pl -- [--out DIR]
[--work DIR]`; it needs `clang` and `python3`, and the Cocolog adapters run
the cocolog that runs the runner. Without `--out` each run has a new directory
below `coding/workflow/runs/`. The recorded run is in
`coding/workflow/goals-amd/class-backends/` (6/6 rows, 225/225 tests, model calls
0), made with bank version 1; with version 2 it is 6/6 rows, 234/234 tests. A row passes when its program ended with 0 and each of its test
blocks came to its end, and an id of `--ids` that the bank does not have is an
error. In `logs/` and `results/` of the output directory it removes the files of
an earlier run, and no other; a directory with a report that no run wrote is
refused. The generated files stand in a temporary directory,
or stay under `--work DIR`.

Class synthesis: `coding/workflow/class_synth.pl` and CLI
`coding/workflow/bugyguard_class_synth.pl -- --sheet-file SHEET.json
[--cases-file CASES.json] [--out DIR] [--languages python,c,cocolog]` write
one class sheet (fields, methods, conditions, formulas; no code) as Python, C
and Cocolog classes. With a cases file each language runs the cases, and the
run passes when every outcome is the expected one and the languages agree;
with none each language compiles or loads its class and calls no method.
`--action validate` checks the sheet, and the cases file when one is given, and
writes no class. A key that the sheet or the cases file does not have is
refused.
`coding/workflow/class_sheets/README.md` describes the sheet, the cases file
and the three targets.

`test/bugyguard/class_synth.pl` holds the class synthesis, the class kernel,
what the master contracts count, the three sets of class libraries and the
backend runner (no model call).

Typed knowledge loop and counterexample diagnosis:

- `coding/workflow/knowledge_loop.pl` (`workflow_knowledge_run/3`,
  `bugyguard_knowledge.pl -- --file SPEC.json --out DIR`) evaluates typed
  claims with provenance/source/version fields using executable experiments
  (the claim is in `BUGYGUARD_CLAIM_FILE`); when candidates are absent
  `"ask": true` queries the model for fact-only candidates from a bounded,
  hashed local source excerpt (the first 24,000 bytes are read, and 1,600
  characters of them stand in the prompt), counts
  model calls/tokens, and preserves verified facts and rejected hypotheses in
  a deduplicating JSONL ledger. Of the model's reply only the text of each
  claim and the source that it names are taken: no command and no file name;
  a row of it whose claim is no text is passed by.
  The claims are tested by the `experiments` of the spec, which `ask` needs,
  and their provenance is `model`. An experiment with no command, or one of
  blanks, is refused. An experiment that does not run (exit 126
  or 127, or its time of 120 s is over) leaves its claim `untested`: the
  ledger gets no row, and the run does not pass. Of the rows of a claim with
  the same experiments the last one is the verdict of the last test; a test at
  another source version is a row of its own, and so is one of the same claim
  by other experiments.
- `coding/workflow/counterexample.pl` (`workflow_counterexample_run/3`,
  `bugyguard_counterexample.pl -- --file SPEC.json --out DIR`) greedily
  reduces a failing input, a line at a time, while the same failure stays (the same exit status,
  and the symptoms of the same invariants anywhere in the log; a symptom must
  be a text that only its own fault prints, as nothing else tells two faults
  apart), verifies minimality, maps the failure log to declared invariants, and
  runs explicit repair operations or searches candidate replacement facts through
  `repo_transform.pl` (patch/apply-check/test), replaying configured
  regression commands. A run stops with the reason where the runner does not
  run, or where the first log shows the symptom of no declared invariant. A
  repair needs a `test_cmd` or `regression_cmds`, a list: with neither it does
  not pass. Each command has 120 s and no input. Each repair and each candidate is tried in
  a clone of its own. Each repair with `"dry_run": false` that passes there is
  then applied to the repository, one after the other. It is taken back where
  its commands fail there, or those of a repair before it, and it is refused
  where one before it changed the same file: `applied` and `error` of its row
  say so. The run passes where one repair passes. It never accepts
  model-written implementation source.
- `coding/workflow/repo_intel.pl` bounds repository lookups to 1,000 Cocolog
  files and 2,000,000 bytes per file, reporting skipped files and limitations
  instead of unbounded reads; source excerpts in knowledge acquisition are
  bounded likewise.

## Semantic predicate spans and structural replacements

`repo_intel.pl` derives inclusive clause start/end lines from term positions
and source newlines, up to the line of the full stop. `repo_transform.pl`
supports `replace_predicate` by `name`/`arity`, resolving its span from the
analyzer over the current file state, recording `span_source` and `symbol`,
checking expected text/post-parse obligations, and refusing spans that overlap
other definitions or directives. After the change every other clause and
directive of the file must stand at its place, with no new one outside of the
new lines, and the predicate itself must be there where the new text is not
empty; the operation is refused else, as where a comment ends on the line of
the first clause or goes on after the last one. Whole lines are replaced: a
comment on the line of a clause goes with it, and so do the comments between
the clauses, whose lines `comment_lines` names. A clause of a module that it
names is one of `Module:Name`: to replace `message/3` leaves
`prolog:message//1` alone. In a file that does not read to its end no predicate
can be replaced.


## Goal A context probes and warning-clean runs

Goal A tasks carry six deterministic context probes each (changed data,
captured output, call limit, nested/deep evaluation, lazy import, large
arguments). They run on the final repository of each arm after the arm has
ended, E and M alike, and both need them for `pass`;
evidence includes 12/12 existing final repos passing and targeted mutants
failing. `test/workflow.pl` runs with no warning, and the Goal A runner and the
repository loop, analyzer and endpoint modules load with none.


## Bugyguard repository-loop wrapper

`coding/workflow/autonomous_repo_loop.pl` and
`coding/workflow/bugyguard_repo_loop.pl` run `coding/repo/loop.pl` through
`--file SPEC.json [--out DIR]`, writing `summary.json`, `rows.pl` and
`report.md` with explicit failure reporting, fact-only/model accounting,
reasoning-vs-model line share, steps, target-unchanged check (the checkout's
commit and what `git status` says) and worktree commit. `rounds` and `calls`
are whole numbers, 1 or more. The task, the two commits, the modules, the cases
and the paths go into shell commands of the loop: a field with more than a name
or a path in it is refused. The usage has the tokens of the prompts and those
of the answers. A loop that is not
closed has the same summary with `pass` false and its last step in `error`,
and a loop that ends by an error keeps its steps, model calls and tokens.
`action` `run` and `report` go on with the loop that the store has. Each of the
commands names the same store for that, `cocolog --embed DIR -s ...`: with none
a loop is gone when its process ends. The item,
the checkout, `base` where it is a commit's digest, and `spec_commit` of the
spec must be those of the loop, and the summary takes them from the loop.
Evidence in `goals-amd/autonomous/repo-loop-wrapper/`.


## Structural Python function transformations

`repo_transform.pl` supports `replace_python_function` by `name` over a file
state. Python's own parser (`python3`, module `ast`) gives the lines of the
function or method (`def`/`async def`), so a comment or a string at the left
margin does not end it. Decorators stay outside. A name that the file defines
more than once is refused. The runner records
`span_source=repo_python_function` and `symbol`, and enforces expected
text/digest preconditions, Python `ast.parse` postconditions, isolated
work-tree diffs and target-unchanged checks. After the change every other
statement of the file must stand at its place, in the function or class that it
was in, and each decorator at its function: a function whose new text has lost
its indent would take the statements after it, and one that is deleted would
leave its decorators to the next. Both are refused.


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
Goal A's runner does not use this field: it shows its probes to no arm.


### Semantic review and task context probes

Repository semantic review re-runs acceptance including task `context_checks`
and marks `repository_probes` passed only when context probes were configured,
passed in the fresh gate, and are recorded in `probes.context_probes`.


## Free local >=4 GB-GPU backend (Goal A and Goal B)

`coding/workflow/bugyguard_local.sh` runs Bugyguard with a local loopback
OpenAI-compatible model server (managed `llama-server` or `--server`), with no
agent runtime, provider key or provider cost. `REASON_LIVE_API=local` uses
loopback dummy auth and omits `reasoning_effort` when effort is `none`; Goal A
reports local model metadata and zero pricing. Only loopback hosts are taken, and
asked with no proxy; a port that another server holds is refused; and a signal to
the wrapper ends its command and its server, with their child processes, at once.
See `coding/workflow/LOCAL_MODEL.md` for 4 GB-VRAM/Bonsai GGUF setup and
`goals-amd/autonomous/local-backend/` for offline evidence. No GPU of 4 GB was
used: the memory of the profiles was measured on an MI300X.


### Real Bonsai 9B 256k/low-effort service

`coding/workflow/bonsai_gpu_service.sh` runs `bugyguard-bonsai` on loopback
127.0.0.1:8081 with Ternary-Bonsai-2-9B Q2_0, context 262144, effort low,
reasoning budget 1024, q4_0 KV. With `LOCAL_GPU_LAYERS=0` (ngl 0, all model layers
on the CPU; the default is ngl 999, below) it measured VRAM 2.593GB idle / 2.792GB
active. Real reasoning canary passes at cost 0; easy EVM suite both arms 11/12
pass (E 5/6, M 6/6) in 481.9s (record only in this repository's history);
master attempt timed out at 20min. Evidence in
`goals-amd/autonomous/local-backend/real-bonsai-gpu/`.

NO FAIR COMPARISON: this easy run had bank version 1 with two texts for the
arms, and arm E's prompt held the complete definitions of two of the six tasks,
`double` and `max_of_two`, as its examples.


### Exported suite test-repair propagation

`bench_suite` exported pair E tasks with `test_repairs: 2`, whatever its options
said (since 3.1.0 with the number of `test_repairs(N)`, 0 by default), and
`wp_bundle_options` propagates it so external test failures trigger a
model-fact repair round. With real Bonsai 256k/low-effort service, all six
easy EVM tasks pass 12/12 E+M (E 6/6, M 6/6; 524.9 s, cost 0).

NO FAIR COMPARISON: what was unequal in the run above was so here too, and arm
E could mend its facts twice after it had seen the output of its failed hidden
test, where arm M had one call.


### Master-task timeout raise

`bugyguard_local.sh --timeout` plus `real-bonsai-gpu/run_evm_level.sh
master` (16384 max tokens, 7200s model, 10800s wall) raises master timeouts;
M-only master completed in 167.7s with 0/2 test pass. That was bank version 1,
whose B-tree test demanded one shape that arm M's text did not name, and its
row does not keep which assertion failed: so the 0/2 is no proof that the
model's B-tree was wrong.


### Bonsai full-VRAM master E-vs-M feasibility

`bonsai_gpu_service.sh` defaults to `-ngl 999` full GPU (8.22GB idle /
8.61GB active, context 262144, effort low), which a 4 GB GPU cannot hold. A start
whose server ends shows the log and leaves no container; a server that is not
healthy after `BONSAI_HEALTH_TIMEOUT` seconds (90) goes on. Real master E-vs-M run completed
in 655.3s with 0/4 pass and no timeout stop (M code tests fail; E definitions
are rejected as prose). Feasibility bottleneck is Bonsai-9B-low model quality,
not VRAM/backend; easy suite remains 12/12. The class kernel's 2/2 on the
master tasks is the result of stored libraries, not of a model. 8.61GB is more
than a 4 GB card holds.

NO FAIR COMPARISON: bank version 1 with two texts for the arms, and two tries
after the hidden test allowed to arm E alone. (Arm M's two programs were wrong
by any test: wrong keys, and a name that is not defined.) The 12/12 of the easy
suite is the run named under `Exported suite test-repair propagation`. The
class kernel is a library written by hand, no program of an arm.


### Bonsai full-VRAM all-level E-vs-M diagnosis

All levels run: easy 12/12, medium 15/16, hard 11/16, expert 8/12, master 0/4
(total 46/60; E18/30, M28/30; cost 0). Derive prompt loop/bitwise/overflow
examples raised medium E to 7/8 (four of these examples are the definitions
of tasks of that level); E failures are formula-grammar/prose and
weak algorithms, M passes all non-master tasks but fails master classes; no
VRAM/backend/timeout failure. See `real-bonsai-gpu/evm-suite/ALL_LEVELS.md`.

NO FAIR COMPARISON, and arm E is behind arm M in it all the same. Arm E had
what arm M had not: the examples that raised the medium level to 7/8 were the
answers of four of that level's own tasks (`fibonacci`, `is_prime` and `power`
by name, `count_bits` as `count_ones`; `double` and `max_of_two` of the easy
level stood there before), and it had two tries with the output of its failed
hidden test.
The tests were those of bank version 1, which take wrong programs and refuse a
valid B-tree. From then up to 3.1.0 arm E's prompt also got the answers of
`is_palindrome`, `second_largest`, `merge_sorted` and `to_binary` under other
names; none of these examples stands in a prompt now.
