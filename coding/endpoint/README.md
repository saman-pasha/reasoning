# coding/endpoint

An OpenAI-compatible endpoint for [OpenCode](https://opencode.ai), written
in cocolog with `library(httpd)`. OpenCode sends its normal agent
conversation, tools and stream; the endpoint puts after the task the
programs this repository's reasoning derived for the functions the task
names (method B, since reasoning 2.18.0), or, where it names none, the
task said again in controlled English, and forwards the request to an
OpenAI-compatible model.

Four models are listed, one a language and `auto` (since reasoning
2.19.0):

| model | guide | note |
|---|---|---|
| `c` | none (`CODING_ENDPOINT_C_GUIDE=on` sends `prompts/c.md`, C with clang and the sanitizers, C99 through C23, as through 2.19) | method B's programs in C, else the controlled English note |
| `cocolog` | none (`CODING_ENDPOINT_COCOLOG_GUIDE=on` sends `coding/cocolog/SKILL.md` and `prompts/cocolog.md`, as through 2.18) | method B's programs in Cocolog, else the controlled English note |
| `python` | none (`CODING_ENDPOINT_PYTHON_GUIDE=on` sends `prompts/python.md`, Python 3 with `py_compile`, pytest or unittest, as through 2.19) | method B's programs in Python, else the controlled English note |
| `auto` | the guides of the languages the task names, where their switches are on (none by default) | method B's programs in each language the task names, else the controlled English note |

**auto** reads the languages from the task, the session's first user
turn (`ep_auto_languages/2`), in the order it first names them: a file
name of the language (`primes.py`, `lib.c`, `lib.h`, `main.pl`), its name
(`Python`, `C`, `Cocolog`, `Prolog`), a C standard (`C99` to `C23`) or a
tool (`pytest`, `unittest`, `pip`, `clang`, `gcc`, `Makefile`). A task
that names none is `CODING_ENDPOINT_AUTO_DEFAULT`'s (`python`). Its
backend model is `CODING_ENDPOINT_AUTO_MODEL`, else
`CODING_ENDPOINT_MODEL`. A task for C and Python gets both programs (and
the C and Python guides, where their switches are on); `C++` is no C.

**No model is sent a guide by default** (since reasoning 2.20.0). In 480
cells of the language bench (`coding/bench/v2/results/guide-c-python-20261213.md`)
C's guide and Python's made neither the first nor the final program right
more often, and C's cost 21 % more tokens; Cocolog's is not sent since
2.19.0. `CODING_ENDPOINT_C_GUIDE`, `CODING_ENDPOINT_PYTHON_GUIDE` and
`CODING_ENDPOINT_COCOLOG_GUIDE` set to `on` send each, after the client's
system prompt, as through 2.19.

**Method B derives a task once, whatever the model**: the programs are
kept in the IR, a task's (the next section), and each request's note is
written from them in its languages. The same task under `c`, then
`python`, then `auto` asks the model once.

Through reasoning 1.17 the number after `-r` was the number of reasoning
checks sent, and through 2.18 the endpoint listed `c-r0`, `c-r2`, `c-r8`
and the same for `cocolog` and `python`. Since 2.19.0 they are not
listed, and are still served for the clients that name them: `-r0` with
no note, `-r2` and `-r8` as the base model.

The endpoint is not a second agent loop. OpenCode still owns the read, edit
and shell tools, the session and the permissions. Every model declares a
1,000,000-token context and a 32,768-token output limit.

Every model also defines the effort variants `none`, `minimal`, `low`,
`medium`, `high`, `xhigh`, `ultra` and `max`, so the note and the effort
are chosen independently:

```sh
reasoning/python#max          # the note and max model effort
reasoning/auto#none           # the task's languages, no model effort
```

`settings.reasoningEffort` is `low` in the shipped configuration, and OpenCode
sends the chosen level as `reasoning_effort`; the endpoint forwards an
explicit level unchanged. A request that omits the field, or sends it blank,
is forwarded as `low`; the provider default is never used by accident. Where
the backend is a Messages API, the level goes out as `output_config.effort`.
A model that refuses this field is asked again without it, and without it from
then on, but a level that the client or `CODING_ENDPOINT_EFFORT` names is not
taken out: its refusal goes to the client (since 3.1.0). `ctrl+t` cycles
effort variants on the selected model. A request that omits `stream` is
treated as `stream: true`.

The `-rN` suffix is read by the endpoint itself, and the model config also
carries `x-coding-reasoning: N`. A request header still overrides both for a
one-off: `0`/`off` is plain mode, and any other number sends the note.

## Codex

Codex speaks only the Responses API, and since 0.163 it refuses
`wire_api = "chat"`. The endpoint serves `/v1/responses` too: a Responses
request is translated to the same chat request -- developer messages become
system messages, a run of `function_call` items becomes one assistant
message with several tool calls, and `function_call_output` becomes the tool
message that answers it -- passed through the same guide, note
and loop guard, and the chat reply is written back as Responses SSE events
(or one Responses object). Codex's text and tool calls both round-trip.

Codex drops a reasoning item from its next input, but DeepSeek's thinking
mode wants the last reasoning back. The endpoint remembers the reasoning
per session (`session-id`) under the tool calls or the text it belonged to
and puts it on the rebuilt assistant messages; an assistant message always
carries the field, empty when there was no reasoning, because the backend
refuses one that omits it while thinking.

Codex ends its turn when a reply carries no function call, so a model that
writes "I’m running the gate now" and stops leaves the work undone. When a
reply with no tool call ends on an announcement of the next action, the
endpoint puts that reply in the history, adds a nudge and asks the backend
once more; the reply that carries the tool call is the one Codex sees. A
reply that was cut (by the token limit, or in the middle of a word) is
continued the same way, and the two texts are one reply. A reply with a tool
call and a final answer are returned unchanged. The extra calls are capped by
`CODING_ENDPOINT_CONTINUE_LIMIT` (default `2`), and
`CODING_ENDPOINT_CONTINUE=off` turns the guard off. The same guard applies
to OpenCode's chat route.

Copy `config/codex-model-catalog.json` to `~/.codex/model-catalog.json`.
The catalog is what puts the four names in Codex's `/model` picker;
without it Codex lists only the models it ships. Then add to the top of
`~/.codex/config.toml`, before any table:

```toml
model = "auto"
model_provider = "reasoning"
model_context_window = 1000000
model_auto_compact_token_limit = 900000
model_catalog_json = "~/.codex/model-catalog.json"

[model_providers.reasoning]
name = "Reasoning Coding Art"
base_url = "http://127.0.0.1:8787/v1"
stream_idle_timeout_ms = 3600000
experimental_bearer_token = "TOKEN"
```

`~/.codex/reasoning.config.toml`, selected with `codex -p reasoning`:

```toml
model = "auto"
model_provider = "reasoning"
model_reasoning_effort = "low"
model_context_window = 1000000
model_auto_compact_token_limit = 900000
```

`-m python` picks another model, and `-c model_reasoning_effort=high`
picks the backend's effort. The base config names `auto` and
`reasoning` at the top level, so plain `codex` uses the same default
without `-p`; the catalog supplies the model metadata (1M context, 900k
auto-compaction) and the picker entries.

## What it is not

The backend call is **non-streaming**: `library(curl)` returns one whole
reply, and the endpoint then synthesises the SSE stream OpenCode asked for
(one content or tool-call chunk, one finish chunk, one usage chunk,
`[DONE]`). A preamble continuation is another whole backend call before
the stream is written. The whole reply arrives before OpenCode sees the
first byte, so
the sidebar's token counts update once per model call rather than during
it; `library(httpd)` has no chunked encoding to carry a progress event.
OpenCode's own limit for the first byte is 300 s, so `config/` sets it
to an hour (since 2.107.0).
The server also serves one connection at a time, and `library(tcp)` binds
every interface rather than loopback.

## Start

```sh
export CODING_ENDPOINT_KEY_ENV=...
export CODING_ENDPOINT_TOKEN=...
coding/endpoint/run-httpd.sh
```

It listens on port `8787` unless `CODING_ENDPOINT_PORT` names another, and
keeps what the model taught the translator in the embedded store
`CODING_ENDPOINT_STORE` (`coding/endpoint/store`, committed: see "The store"
below; `CODING_ENDPOINT_STORE=local` keeps it in the process alone). The
token is required when set. Without it the server warns: the chat and the
Responses route are open to every client of the port, so no claim of a reply
is run ("The claim check", below), nothing is looked up in the repository of
`CODING_ENDPOINT_REPO`, and the routes of bugyguard are refused. `/health`
is open in both cases; it names the backend, the models and the trace file,
and no key. Because the socket binds every interface, keep the token and the
port behind a firewall.

Check it:

```sh
curl -s http://127.0.0.1:8787/v1/models
curl -s http://127.0.0.1:8787/health
```


## The routes of the tool bugyguard need a token

`/v1/code` and each `/v1/bugyguard/...` route run the commands that a request
names (`test_cmd`, acceptance checks, a replay), and they write and commit
files at the paths of the request. So they are never open, as the chat route is
when no token is set (since 3.1.0):

- With no `CODING_ENDPOINT_TOKEN` each of them answers 403 and does nothing.
- A request needs one of the tokens (401 without one). **Who holds a token can
  run any command as the user of the endpoint**, so give it to nobody else.
- A request from a web page (it has an `Origin` header) is answered 403 unless
  `CODING_ENDPOINT_ALLOW_ORIGIN` names the page.
- A path in a request is absolute, or the answer is 400: the endpoint does not
  know the directory of its client. Paths inside a repository (`paths`, and
  `write_dir` of a repository task) are relative to that repository as before.
- What is wrong with a body is said by the name of the field: the answer is 400
  with the reason in `error.message`, before anything runs or is written. So it
  is with a field of another type (a `test_cmd` that is a list, a `dry_run`
  that is 1) on each route, and with a missing field and an unknown target or
  method on the routes that read the body themselves. `/task`, `/apply`,
  `/batch` and `/bench` hand it on as a spec: what a spec lacks, and a value
  that it cannot use (a `repo` that is 5, `targets` or an `acceptance` that is no
  list, a `min_pass_rate` of 2), is 200 with `ok: false` and the field in
  `error`, and nothing is written into the target. `null` is a field that is not
  given. A truth value is `true` or `false`; those four routes and `/suite` take
  `on`, `off`, `yes` and `no` too. A field with an unknown name is passed by, but
  not by a `clear` of the history or of the regressions, as it would clear the
  whole file.
- A run that fails is answered 200 with `ok: false`. A failed test stands in
  `test`. A run that raised, or whose file or directory cannot be used, has an
  `error` that names the route and the reason, which the endpoint writes on its
  standard error too. What such a run has written stays.
- The commands of a request, the reference programs of a suite file and the
  checks of a claim run without the endpoint's sockets, and without
  these variables: `CODING_ENDPOINT_TOKEN`, `CODING_ENDPOINT_KEY_ENV`,
  `CODING_ENDPOINT_IR_KEY`, `REASON_LIVE_KEY`, `LOCAL_API_KEY`, `ANTHROPIC_API_KEY`
  and `OPENAI_API_KEY`. A key in another variable is seen by them. This keeps a key
  out of a log; it is no wall: a command runs as the user of the endpoint, and
  that user can read the environment of each process of its own (`/proc`).
- Each run has a directory of its own for its artifacts, readable by the
  endpoint's user alone: under `CODING_ENDPOINT_CODE_DIR`, else
  `/tmp/coding-endpoint-code-<time>`. The reply names it in `artifacts`, and
  nothing removes it. An action that only reads (`list`, `stats`, `select`,
  `verify`, `diff`) makes none, and `artifacts` is empty; the `list` of the
  master contracts alone makes one, for its summary.
- One request is served at a time. A client that left before its turn costs no
  work. One that leaves during the work and sends the same request again gets the
  reply of the run that was made, and the run is not made twice ("A reply that comes
  too late is kept", below).

## Bugyguard coding route: `POST /v1/bugyguard/code` (alias `/v1/code`)

**Bugyguard** is the endpoint route that codes without an agent loop: it
runs the generic prompt-driven workflow (`coding/workflow/prompt_workflow.pl`),
where the model supplies facts only and the reasoning compiler writes Cocolog,
Python and C sources, checks proof obligations and executes the written
programs against the reference on the examples.

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/code \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"prompt":"is_positive(n: int) -> bool: true when n is greater than 0, false otherwise.","targets":["cocolog","python","c"],"method":"derive","repairs":3,"name":"is_positive"}'
```

Body: `prompt` (or `messages`), optional `language` or `targets`
(`cocolog,python,c`), `method` (`plan` or `derive`), `repairs`, `name`
(where it is not given, the name of the prompt's signature, else `task`),
`write_dir` (also write generated sources into that workspace directory),
`charter` (caller-supplied task charter JSON, skipping model extraction),
`sheets` (caller-supplied method-A plan sheets JSON object
`{"functions":[...]}`: runs offline with zero model calls), `replace` (with
`write_dir`: overwrite a differing existing file and save a diff instead of
reporting a conflict), `embed` (with `write_dir`: insert/update a marked
`bugyguard:begin NAME` / `bugyguard:end NAME` block in an existing file and
preserve surrounding code), `rollback_on_failure` (with `write_dir`:
snapshot existing targets and restore/remove them when the run fails),
`paths` (JSON object mapping `python` / `c` / `cocolog` to safe relative target
paths, creating nested artifact/workspace/backup/diff directories),
`commit_message` (when non-empty, stage and commit applied workspace files
after a passing run in the git repository containing `write_dir`),
`questions`, `probes`, `infer`, `infer_seconds` (method B reasoning budget),
`check_edges` (default true; false skips planning and compiled edge checks),
`edge_limit` (compiled edge calls at most, default 256), `random_cases`
(deterministic random differential cases, default 0), `random_seed` (default
20261228), `test_repairs` (model fact-repair attempts after a failing
external test, default 0), `cache`
(default true; false disables the verified knowledge cache), `refresh_cache` (true bypasses a cached entry and
stores the new verified facts), `test_cmd` and `test_timeout` (shell command
to run in the workspace after apply, with its log captured).
Reply: `tool: bugyguard`, `version`, `ok`, `prompt`, `method` (effective
method, `plan` when sheets are supplied), `knowledge_source` (`model`, `cache`
or `supplied`), `cache`, `test_pass`, `test`, `write_dir`, `replace`, `embed`,
`rollback_on_failure`, `rolled_back`, `written`, `applied`, `conflicts`,
`charter`, `git`, `git_committed`, `limits`, `patch` (unified `changes.patch`
metadata), `repairs`, `tokens`, `total_seconds`, `artifacts` directory,
`files` with `file`, `language`, `source`, and `quality`, the report of the
run. In `quality` stand, beside proof/execution/transformations and the
fields of the same name as above: `faults` (what is wrong with the facts or with
the program made of them; it is there only then, and a failed test is in `test`,
a file in the way in `conflicts`), `edge_cases`, `edge_cases_skipped`, `calls`,
`rollback`, `verification` (`generation_pass`, `internal_consistency_pass`,
`external_test_status`, `external_test_pass`, `independently_verified`,
`semantic_review_status`, `accepted`, `closure_review_only`), `evidence`
statuses (`proposed`/`consistent`/`target_equivalent`/`externally_verified`/
`adversarially_reviewed`/`rejected`; model examples are consistent, not
independently verified) with the status of the semantic review in
`evidence.semantic_review` (`not_run` until the separate semantic route runs),
and `workspace_verification` / `workspace_pass` when `write_dir` is used.
Workspace runs write `changes.patch` and
`patch.json` (new files from `/dev/null`, replaced/embedded files from the
pre-write snapshot), applicable with `git apply` or `patch -p1` from the
workspace root; runs without `write_dir` report a disabled empty patch. A free-form prompt without a signature line first gets a
model-extracted task charter (`charter.json`, status proposed) that feeds
the planning rules; a supplied charter is reported as supported with no
charter model call. Conflicting workspace files are never overwritten unless
`replace` is true; replacing saves `patches/<file>.diff` in the artifact
directory. With `test_repairs`, a failed external test asks the model for
corrected method-A fact sheets (never code), validates them with the plan
rules, restores the workspace snapshot and reruns; `repairs.json` records
each attempt and top-level `repairs` returns it. `git.json` records repository root, HEAD before/after, applied files
and optional commit status; a requested commit only runs after the task and its
tests pass. Embed mode adds a marked block, or replaces the existing block for
the function (`embedded` / `embedded_updated`, `same` where its text is there
already), and saves a diff. The block stands at the end of the file, and in a
Python script before the first line after its last definition that calls
something. An unterminated block and a name that the file defines too are
conflicts. Every target and workspace
verification run checks the sheet examples plus generated boundary edge calls
against the IR reference (`edge_cases`); with `rollback_on_failure`, a failed
run restores pre-existing workspace files from `backup/` and removes new
ones, writing `rollback.json` and reporting `rolled_back`. Successful runs cache
verified facts under `~/.local/state/bugyguard/cache/` (override
`BUGYGUARD_CACHE_DIR`); a repeat prompt rebuilds from cache with zero model
calls. Caller-supplied `sheets` bypass the cache and run offline. Test-command
results are written to `tests.json` / `tests.log` with `configured`, `status`
(`passed`/`failed`/`not_configured`, and `skipped` where a test command was
given and the run failed before it) and `independent`; missing tests are
`status: not_configured`, `test_pass: false`, and
`verification.independently_verified: false` (overall `ok` can still reflect
internal consistency only). A failing
command is preserved as a counterexample and makes `ok` false; failing calls
or tests also write executable `counterexamples/regressions.json` +
`python-regressions.py` / `reproduce-test.sh`. Runs append one record to
`~/.local/state/bugyguard/history.jsonl` (override with `BUGYGUARD_HISTORY`).
Model calls inside the route are facts/definitions for the workflow; no model
writes the returned source.

## Bugyguard task bundle route: `POST /v1/bugyguard/tasks`

Runs several bugyguard prompt tasks in order with shared options:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/tasks \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"write_dir":"/tmp/work","targets":["python"],"test_cmd":"python3 -m pytest -q",
       "tasks":[{"prompt":"double(n: int) -> int: twice n.","name":"double","sheets":{...}},
                {"prompt":"triple(n: int) -> int: thrice n.","name":"triple","sheets":{...}}]}'
```

Body: shared `write_dir`, `targets`/`language`, `method`, `repairs`,
`replace`, `embed`, `rollback_on_failure`, `cache`, `refresh_cache`,
`test_cmd`, `test_timeout`, shared `paths`, `commit_message`,
`questions`/`probes`/`infer`/`infer_seconds`/`check_edges`/`edge_limit`/
`random_cases`/`random_seed`, plus a non-empty `tasks` list.
Each task may override `prompt`, `name`, `method`, `repairs`, `targets`,
`charter`, `sheets`, `replace`, `embed`, `paths` (for example separate
`lib/double.py` and `lib/triple.py` files), and the reasoning/edge controls. Each task runs in its own `tasks/task-N/`
artifact directory; after all tasks pass the shared `test_cmd` runs once in
the workspace. Reply: `tool: bugyguard`, `kind: bundle`, `version`, `ok`,
`tasks_requested`, `tasks_completed`, `tasks` summaries, `write_dir`,
`test_pass`, `test`,
`rolled_back`, `rollback_on_failure`, `git`, `git_committed`, `limits`,
`patch` (aggregated task patch metadata), `quality`,
`tokens`, `total_seconds`, `artifacts`. The bundle writes `report.json`,
`tests.json`, `tests.log`, `git.json`, `changes.patch`, `patch.json`, and on failure with
`rollback_on_failure` restores the earliest workspace snapshots and writes
`rollback.json`; failing bundle tests are preserved under `counterexamples/`.
With `commit_message`, applied files from all tasks are committed after the
bundle test passes, by the rules in `coding/workflow/README.md`: a file that was
changed after the run wrote it is not committed, and where a hook puts another
text into the commit, `ok` is false and the commit stays. The test, the commit
and the workspace are the bundle's: a task that has `test_cmd`, `test_timeout`,
`commit_message`, `rollback_on_failure` or `write_dir` of its own is an error. History gets the task records and a `kind: bundle` record
with `git_committed`/`commit_hash`. Test reports include `log_tail` and
`log_chars` for failure evidence.

## Bugyguard repository task route: `POST /v1/bugyguard/task`

Runs a bounded repository task spec with charter, NOTDONE selection,
acceptance tests, optional commit and closure evidence:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/task \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"id":"B-1","objective":"Add is_positive","repo":"/path/to/repo",
       "prompt":"is_positive(n: int) -> bool: n > 0.",
       "name":"is_positive","paths":{"python":"src/is_positive.py"},
       "sheets":{...},"test_cmd":"PYTHONPATH=src python3 -B test_is_positive.py",
       "commit_message":"add is_positive","select":"Bounded positive task"}'
```

Body: `id`, `objective`, `repo` (must be a git repository), `test_cmd`, and
either `prompt` or a non-empty `tasks` list; optional `write_dir`, `revision`
(expected HEAD; mismatch fails before edits), `select`/`notdone_select`
(substring), `select_id` (board SHA-256 id) or `select_index` (1-based board
item) + `notdone_file` (extract matching NOTDONE item with id/index/title
metadata and query descriptor), task options (`name`, `method`, `repairs`,
`targets`, `charter`, `sheets`, `paths`, `replace`, `embed`, reasoning/edge
budgets), `acceptance` (list of command strings or named `{cmd, expect_exit}`
checks), `commit_message`, `rollback_on_failure`, `dry_run` / `patch_only`,
`test_repairs` (bounded model fact-repair attempts when tasks derive but the
test/acceptance matrix fails; corrected method-A sheets are validated,
snapshots restored and the bundle rerun), `review_gate` / `review` (defer
commit until independent closure review accepts; reject with no commit and
optional rollback on failure), `regressions` / `regression` with
`regression_file` (load/replay stored failing acceptance checks for the same
repo/task id and record new failures in the persistent JSONL regression
store; they need the `id`), and `manifest: true` (create `<artifacts>/manifest.json` after all
artifacts and return top-level `manifest` with `created`/`file`/`file_count`).
Repository tasks default to `dry_run: true`, `review_gate: true` and
`rollback_on_failure: true`; explicit `"dry_run": false`, or
`"patch_only": false` alone, authorizes direct target writes/commit, and not
beside a `true` of the other name. A dry run requires a clean target repository, clones it
under `<artifacts>/work/repo`, runs the bundle/tests/acceptance there without
committing, and leaves the target repository untouched; closure and quality
record `dry_run`, `target_unchanged`, `work_repo`, `workspace`,
`target_workspace` and `patch_apply_dir`, and `changes.patch` applies to the
target repository root or under `patch_apply_dir`. `write_dir`, `paths`,
`notdone_file` and apply patch paths are resolved with every link followed and
must stay under the repository: `..` traversal, outside absolute paths, symlink
escapes, targets in `.git` and a `write_dir` in a submodule fail before execution.
Reply: `tool: bugyguard`, `kind: repo-task`, `version`, `ok`, `task_id`,
`objective`, `repository`,
`revision_before`/`revision_after`, `branch_before`/`branch_after`,
`selection`, `tasks_requested`/`tasks_completed`, `test_pass`, `test`,
`rolled_back`, `git_committed`, `git`, `patch`, `repairs`, `regressions`,
`manifest` (when requested), `review`, `dry_run`,
`target_unchanged`, `work_repo`, `workspace`, `target_workspace`,
`patch_apply_dir`, `charter`, `discovery`,
`acceptance`, `closure`, `error`, `quality`, `tokens`, `total_seconds`,
`artifacts`. Artifacts include `charter.json`, `selection.json`,
`discovery.json` (tracked count, symbols, target files, related files, test
files, manifests, `analysis` (`cocolog_clause_graph_plus_lexical` where the
repository has Prolog files, else `lexical_symbol_import_graph`), languages,
symbol definitions, references, resolved imports and impacted files), `acceptance.json` (per-check command, exit, expect_exit,
pass, log, log_chars, log_tail), `changes.patch` / `patch.json`, `task.json`
closure embedding `patch`, `repairs`, `regressions` and optional review-gate
summary, plus
bundle/task/git/test/rollback evidence; dry runs keep the work clone under
`work/repo` for independent review, and gated runs write `review.json`. The CLI equivalent is
`coding/workflow/bugyguard_task.pl -- --file TASK.json`.

## Bugyguard artifact manifest route: `POST /v1/bugyguard/manifest`

Creates, lists, verifies or diffs SHA-256 artifact manifests:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/manifest \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"run":"/path/to/run","action":"create"}'
```

Body: `run` or `dir` (artifact directory), optional `manifest` (default
`<dir>/manifest.json`), `action` (`verify` default, `create`, `list`,
`diff`), optional `ignore` list of relative paths (a directory with all that is
below it) excluded from scans/manifest rows, and `base` / `base_manifest` (file
or directory base manifest for `diff`; a directory resolves to its
`manifest.json`).
`create` writes manifest JSON (`tool`, `kind`, `version`, `root`, `created`,
`algorithm: sha256`, `file_count`, `total_bytes`, `files` rows with `path`/
`bytes`/`sha256`) excluding the manifest itself and git's index
(`.git/index`), and writes over no file but an earlier manifest. `bytes` and
`sha256` are of the bytes of a file; a symbolic link is a row with `bytes` 0 and
the SHA-256 of `symlink:` and its text, and is never followed. `list` computes
current rows without writing; `verify` compares current files and reports
`verified`, `missing`, `changed`, `extra`, `missing_files`, `changed_files`,
`extra_files`, `manifest_exists`, `error` and `ok` (false on mismatch or
missing manifest/dir); `diff` reports `base`, `base_exists`,
`base_file_count`, `base_total_bytes`, current `file_count`/`total_bytes`,
`added`/`removed`/`changed`/`unchanged`, `identical`,
`added_files`/`removed_files`/`changed_files` and passes when the base is
valid even with differences. Reply: `tool: bugyguard`, `kind: manifest`,
`version`, `ok`, `action`, `root`, `manifest`, `manifest_exists`,
`base`, `base_exists`, `base_file_count`, `base_total_bytes`,
`added`, `removed`, `unchanged`, `identical`, `added_files`, `removed_files`,
`file_count`, `total_bytes`, `ignored`, `verified`, `missing`, `changed`,
`extra`, the three path lists, `files` (list action), `error`,
`total_seconds`, `artifacts`, `manifest_file`, `summary_file`
(`summary.json`). CLI equivalent: `coding/workflow/bugyguard_manifest.pl --
[--run DIR|--dir DIR] [--manifest FILE] [--ignore PATH] [--base FILE]
[--create|--verify|--list|--diff] [--out DIR]`.
Independent review adds `manifest_artifact` when `<run>/manifest.json`
exists (verifying with the files ignored that this tool writes there later: its
reviews, and the report of a campaign's suite).

## Bugyguard NOTDONE board route: `POST /v1/bugyguard/notdone`

Lists or selects items from a repository NOTDONE board:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/notdone \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"repo":"/path/to/repo","action":"list"}'
```

Body: `file` or `repo` (uses `<repo>/NOTDONE.md`), `action` (`list` default
or `select`), optional case-insensitive `query`, `id` (item SHA-256),
`index` (1-based), and `limit` (list default 200). Items include `index`,
`id`, `line`, `lines`, `title`, `text`; `select` requires `query`, `id` or
`index` and returns the first item that agrees with every one of them that is
given, as `selected`/`items`, or fails explicitly when unmatched. An `index` or
a `limit` that is no whole number is refused. A file that holds a NUL (one in
UTF-16, for example) is refused. Reply: `tool: bugyguard`, `kind: notdone`, `version`, `ok`,
`action`, `file`, `file_exists`, `file_lines`, `total`, `matched`, `count`,
`limit`, `query`, `id`, `index`, `items`, `selected`, `error`,
`total_seconds`, `artifacts`, `summary_file` (`summary.json`). CLI equivalent:
`coding/workflow/bugyguard_notdone.pl -- [--repo PATH|--file FILE]
[--list|--select] [--query TEXT] [--index N] [--id HASH] [--limit N]
[--out DIR]`. Repository task specs with `select` may omit `objective` and
`prompt`: the text of the selected item, without its mark, is then the prompt.

## Bugyguard independent review route: `POST /v1/bugyguard/review`

Reviews a completed run directory (prompt, bundle, repository task, patch apply
or batch, campaign) from its artifacts and git evidence without a model:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/review \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"run":"/tmp/coding-endpoint-code-..."}'
```

Body: `run` or `run_dir` (required run artifact directory), optional
`out_file` (review JSON path; default `RUN/review.json`) and optional
`manifest` boolean (default false; when true creates/refreshes
`RUN/manifest.json` after writing the review JSON, sealing the run, also a run
that failed, but not where its manifest does not match or is gone). The review detects
the mode (`prompt`, `bundle`, `repo-task`, `patch-apply`, `patch-batch`
or `campaign`), re-checks report flags against artifacts, task/campaign
reports, workspace files, evidence, manifest (when present), tests,
acceptance logs/return codes, per-run campaign reviews and real git commits,
writes `review.json`, and replies
`tool: bugyguard`, `kind: review`, `version`, `ok` (accepted),
`run`, `mode`, `verdict` (`accepted`/`rejected`), `pass`, `claimed_pass`,
`checks` (`name`/`pass`/`detail`), `passed`, `failed`, `total_checks`,
`findings`, `review_file`, `manifest_created`, `manifest_file`,
`manifest_file_count`. CLI equivalent:
`coding/workflow/bugyguard_review.pl -- --run DIR [--out FILE] [--manifest]`.

## Bugyguard semantic adversarial review route: `POST /v1/bugyguard/semantic`

Separate from closure review, runs new deterministic probes against generated
targets and checks external-test/acceptance status:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/semantic \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"run":"/tmp/coding-endpoint-code-...","probe_limit":8}'
```

Body: `run` or `run_dir` (completed run artifacts), optional `out_file`
(default `RUN/semantic_review.json`) and `probe_limit` (default 24, at most
1000). Reply:
`tool: bugyguard`, `kind: semantic-review`, `version`, `ok`,
`run`, `target_kind`, `status` (`adversarially_reviewed`,
`consistent_only`, `externally_verified`, `rejected` or `not_verified`),
`pass`, `independent` (alias of `independent_oracle`), `independent_execution`,
`independent_oracle`, `external_acceptance` (`passed`/`failed`/
`not_configured`), `checks`, `probes` (function, call_count, generated
calls/targets; repository runs include fresh gate rows), `unresolved_risks`,
`review_file` and `seconds`. Consistency-only review never claims
independent acceptance. It refreshes
`RUN/manifest.json` where that matched before the review. Of a sealed run that
does not match, nothing is run, and the run is rejected. CLI equivalent
`coding/workflow/bugyguard_semantic.pl -- --run DIR [--out FILE]
[--probe-limit N]`.

## Bugyguard patch apply route: `POST /v1/bugyguard/apply`

Applies a source run's `changes.patch` to a clean target git repository with
tests, acceptance, optional commit and rollback:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/apply \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"run":"/tmp/coding-endpoint-code-...", "repo":"/path/to/target/repo",
       "test_cmd":"python3 -m pytest -q", "commit_message":"apply patch"}'
```

Body: `run` (source artifact directory with `changes.patch` and `patch.json`),
`repo` (clean target git repository), optional `apply_dir` (defaults to the
source repo-task closure's `patch_apply_dir`, to the `apply_dir` of a source that
is an apply itself, or to the repo root),
`review_source` (default true; requires the source run to pass independent
review before touching the target; false bypasses and records it skipped),
`test_cmd`, `acceptance`, `commit_message`, `rollback_on_failure`,
`timeout_ms`, `revision`, `dry_run` / `preview` (default true: apply/test
inside an isolated clone under `ARTIFACTS/work/repo`, no commit, target
untouched; explicit `"dry_run": false` authorizes direct target apply),
`review_gate` / `review` (default true: defer commit until independent
apply-closure review accepts; reject with no commit and rollback on failure
unless disabled), `manifest:
true` (create `<artifacts>/manifest.json` and return top-level `manifest`),
and `regressions` / `regression` with
`regression_file` and `task_id` (load/replay stored failing checks
for the target repo/task id and record new failures in the persistent JSONL
regression store; refused where neither `task_id` nor the source task's `id` names
the task). The route snapshots touched files under `backup/`, runs
`git apply --check` and `git apply`, verifies applied files against source
workspace files, runs tests/acceptance through the acceptance wrapper,
commits on success, and on failure gives the target back unless the body says
`"rollback_on_failure": false`. A file that somebody changed after the patch was
applied is left: its row in `rollback` says `changed_since`, and `rolled_back`
is false. At least one check is required: `test_cmd`, `acceptance`, or a stored
check that `regressions` loads. Reply:
`tool: bugyguard`, `kind: patch-apply`, `version`, `ok`, `source_run`, `repo`,
`apply_dir`, `workspace`, `dry_run`, `target_unchanged`, `work_repo`,
`target_workspace`, `revision_before`/`revision_after`,
`branch_before`/`branch_after`, `files`, `applied`, `verified`, `test_pass`,
`test`, `acceptance`, `acceptance_pass`, `rolled_back`, `rollback`, `git`,
`git_committed`, `source_review`, `source_review_required`, `regressions`,
`manifest` (when requested), `review`, `error`, `quality`, `tokens`,
`total_seconds`, `artifacts`.
Artifacts include `apply.json`, `report.json`, `source-review.json`,
`regressions.json`, `tests.json`, `acceptance.json`, `git.json`,
`rollback.json`, `backup.json`, `patch.json`, `changes.patch`, `work/` for
dry-run previews and `review.json` when review-gated.
CLI equivalent: `coding/workflow/bugyguard_apply.pl -- --file SPEC.json`.

## Bugyguard patch batch route: `POST /v1/bugyguard/batch`

Applies multiple source runs as one atomic combined patch:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/batch \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"runs":["/path/src-double","/path/src-triple"],
       "repo":"/path/to/target/repo",
       "test_cmd":"python3 -m pytest -q",
       "commit_message":"apply double and triple"}'
```

Body: non-empty `runs` (aliases `patches`) list of source run directories or
`{"run":"...","apply_dir":"..."}` objects; `repo` (clean target git
repository); `review_source`/`require_review` (default true, every source
must pass independent review); `test_cmd`, `acceptance` or a stored check, at
least one of them; optional `test_dir`, `commit_message`, `rollback_on_failure`
(default true), `dry_run`/`preview`
(default false: a batch writes into the target, where `/apply` and `/task` make a
dry run unless told otherwise),
`review_gate`/`review` (default false: defer the combined commit until independent
batch-closure review accepts; reject with no commit and optional rollback),
`manifest: true` (create `<artifacts>/manifest.json`, return top-level
`manifest`), `timeout_ms`, `revision`, `regressions`/`regression`,
`regression_file` and
`task_id` (regressions need it). Each source patch is applied sequentially in a staging clone to
prove composition; the combined patch is applied once to the target with
all-file backup/rollback. Reply: `tool: bugyguard`, `kind: patch-batch`,
`version`, `ok`, `source_runs`, `source_count`, `sources` (per-source
`index`/`run`/`apply_dir`/`patch_files`/`applied`/`verified`/`review`),
`repo`, `apply_dir`, `test_dir`, `workspace`, `dry_run`, `target_unchanged`,
`work_repo`, `target_workspace`, `revision_before`/`revision_after`,
`branch_before`/`branch_after`, `files`, `applied`, `verified`, `test_pass`,
`test`, `acceptance`, `acceptance_pass`, `rolled_back`, `rollback`, `git`,
`git_committed`, `source_review`, `source_review_required`, `regressions`,
`manifest` (when requested), `review` (gate summary when review-gated),
`error`, `quality`, `tokens`, `total_seconds`, `artifacts`.
Artifacts include `apply.json`, `report.json`, `source-review.json`,
`source-review-N.json`, `sources.json`, `regressions.json`, `tests.json`,
`tests.log`, `acceptance.json`, `git.json`, `rollback.json`, `backup.json`,
`patch.json`, `changes.patch`, `work/` and `review.json` when reviewed.
CLI equivalent: `coding/workflow/bugyguard_batch.pl -- --file SPEC.json`.

## Bugyguard benchmark campaign route: `POST /v1/bugyguard/bench`

Runs a JSON campaign suite of prompt and repository-task specs repeat times
with per-task independent review and optional baseline comparison:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/bench \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"name":"smoke","repeat":2,"tasks":[{"kind":"prompt","name":"double",
       "prompt":"double(n: int) -> int: twice n.","method":"plan",
       "sheets":{...}}]}'
```

Body: `name`, `repeat` (default 1), `review` (default true), `cache`
(default false: each repeat asks the model again; true lets a run take replies
and verified plans from files), optional `baseline` (path to a previous
`campaign.json`),
optional `resume` (path to a previous `campaign.json`, or to the `rows.jsonl` of a
campaign that was ended before its last task; accepted passing rows
with matching index/repeat/arm/kind/name/task_hash, of the same model with the
same settings, and with existing artifacts
are reused and marked `resumed_from`, failed/changed/missing tasks rerun;
when a sibling `manifest.json` exists it is verified first, without the review
and the reports that can stand beside it, and a failed manifest forces all
rows to rerun),
optional `only` / `skip` task-name filters (arrays or comma-separated
strings; original expanded task indices are preserved), optional `fail_fast`
boolean (stop after first rejected task row), optional `min_pass_rate`
number 0..1 (default 1; complete campaigns pass when passed/total meets the
rate, stopped fail-fast campaigns still fail), optional `manifest: true`
(create `<artifacts>/manifest.json` and return top-level `manifest`), and
non-empty `tasks`:
`kind: prompt` (prompt/method/sheets/paths/targets/
budgets), `kind: repo-task` (repository task spec fields), `kind: m`
(model-only arm: prompt, language, path, test_cmd, optional
system/test_timeout), or `kind: pair` (expanded to an E prompt task and an M
task sharing test_cmd and inferred paths/m_prompt). Reply: `tool: bugyguard`,
`kind: campaign`, `version`, `ok`, `name`, `model` (the model that answered
and its settings, never the key), `effort_refused`,
`repeat`, `task_count`, `total_tasks`, `passed`, `failed`, `pass_rate`,
`min_pass_rate`, `tasks` summaries
(runs/passed_runs/pass_at_1/arm/review_verdict/tokens/seconds), `pairs`
(E-vs-M pass/token/time deltas for matching task names), `rows`
(per-run metrics, review counts/findings and artifacts, including M
`have_reply`/`code_chars`), `review_metrics` (`passed`, `failed`, `total`,
`findings`), `totals`, `baseline` (matched tasks and per-task/aggregate
deltas including `review_failed` or null), `resume` (`file`, `previous_rows`,
`reused`, `rerun`, `total_rows`, `other_model`, `manifest`, `manifest_status`,
`manifest_error`, `manifest_file_count` or null), `filters` (`only`/`skip`
lists),
`fail_fast`, `stopped_early`, `expected_tasks`, `manifest` (when requested),
`error`, `tokens`,
`total_seconds`, `artifacts` and `campaign_file`. Task summaries also carry
`review_passed_total`, `review_failed_total`, `review_total` and sorted
unique `review_findings`; `campaign.md` lists review findings. Artifacts:
`campaign.json`, `campaign.md`, `rows.jsonl`, `runs/run-R/task-I/`. CLI
equivalent: `coding/workflow/bugyguard_bench.pl -- --file SUITE.json
[--repeat N] [--baseline FILE] [--resume FILE] [--min-pass-rate R]`.

## Bugyguard benchmark suite route: `POST /v1/bugyguard/suite`

Lists, exports or validates the built-in 30-task E-vs-M programming bank
(6 easy, 8 medium, 8 hard, 6 expert, 2 master — including B-Tree and
MVCC/ACID master tasks with invariant/mutation suites of 30 and 48 entries
respectively; both arms get one task text, see `coding/workflow/README.md`):

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/suite \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"action":"export","difficulty":"easy"}'
```

Body: `action` (`list` default, `export`, `validate`, `report`, `run`),
optional `difficulty` (`all` default, `easy`, `medium`, `hard`, `expert`,
`master`), `category`, `id`, `limit`, `name` (exported campaign name),
`repeat` (default 1), `repairs` (default 2), `test_repairs` (default 0: the
tries that arm E has after a failed hidden test, where arm M has none; each of
these numbers is refused where it is no integer), `suite_file` (alternate bank
JSON), `campaign` / `campaign_file` (campaign.json for `report`),
`resume`/`resume_file`, `fail_fast`, `review`, `cache` and `manifest` for
`run`. Reply: `tool: bugyguard`, `kind: suite`, `version`, `ok`, `model`,
`effort_refused`, `bank_version`, `test_repairs`, `e_answered`, `m_answered`,
`e_no_reply`, `m_no_reply` (the rates are the accepted rows over the answered
ones), `action`,
`bank_file`, `difficulty`, `category`, `id`, `limit`, `total`, `matched`,
`selected`, `suite_name`, `suite_file`, `tests_dir`, `exported`,
`validated`, `failed`, `validation` rows
(id/difficulty/category/test_count/pass/exit/log_tail), `tasks` rows, report
fields for `action: report` or `run` (`campaign_file`, `campaign_name`,
`campaign_pass`, `report_rows`, `e_rows`, `m_rows`, `e_passed`, `m_passed`,
`e_accepted`, `m_accepted`, `e_pass_rate`, `m_pass_rate`, `difficulties`,
`categories`, `report_tasks`, `failures`, `unmatched`, `report_file`,
`markdown_file`), `total_seconds`, `artifacts`, `summary_file`. Export writes
`<artifacts>/suite.json` and `<artifacts>/tests/<id>.py`; pass that suite
JSON to `POST /v1/bugyguard/bench` or `coding/workflow/bugyguard_bench.pl --
--file suite.json`. Validate runs each reference implementation against its
generated Python tests. Report joins a campaign.json to bank difficulty/
category and writes `<artifacts>/report.json` and `report.md` with per-
difficulty/category/task E-vs-M metrics and failure findings. Run chains
export + campaign + report + manifest refresh in one call. CLI equivalent:
`coding/workflow/bugyguard_suite.pl`.

## Bugyguard master contracts route: `POST /v1/bugyguard/master`

Exports and validates the master task contract artifact set (spec, invariants,
transformations, obligations, facts, IR, tests, report, summary):

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/master \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"action":"run"}'
```

Body: `action` (`list`, `export`, `validate` default or `run`) and optional
`id` (task id filter). Reply: `tool: bugyguard`, `kind: master-contracts`,
`version`, `ok`, `action`, `selected`, `exported`, `validated`, `failed`,
`tasks` rows (id, entry, invariants/transformations/obligations/facts/tests
counts, fact_status, reference_validate, artifact files), `artifacts`,
`summary_file`, `total_seconds`. CLI equivalent
`coding/workflow/bugyguard_master.pl -- --action list|export|validate|run
[--id TASK] [--out DIR]`.

## Bugyguard history ledger route: `POST /v1/bugyguard/history`

Summarizes the bugyguard run history JSONL file:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/history \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{}'
```

Body: optional `file` (history JSONL; default
`~/.local/state/bugyguard/history.jsonl` / `BUGYGUARD_HISTORY`), `limit`
(recent rows, default 10), and filters `kind` (prompt, repo-task,
patch-apply, patch-batch, bundle, campaign...), `repo`, `task_id`/`task`,
`dry_run` (bool), `pass` or `failed` (bool), `since` and `until` (Unix
timestamp bounds), `action` (`stats` default, `clear` matching entries while
preserving nonmatching/invalid lines, `list`
matching raw records up to `limit`, or `export` all matching valid entries as
JSONL), and `export_file` (action export destination). A clear with no filter
takes every entry, and it does not read `limit`, which is no filter. It keeps the
history of before in `<file>.bak`, or the first
free one of `<file>.bak.1`, `<file>.bak.2` and so on (`backup_path`). `repo` is an
absolute path. A filter value that cannot be read gives `ok: false` with `error`.
A clear with a field that is none of these, or with an empty text for the file or a
filter, is refused (400), and so is one whose only filter is null: nothing is cleared.
Reply:
`tool: bugyguard`, `kind: history`, `version`,
`ok`, `file`, `file_exists`, `action`, `removed`, `remaining`,
`remaining_lines`, `backup_path`, `scanned` (valid entries before filters),
`entries` (matching entries), `filtered_out`, `invalid`, `runs`, `passed`,
`failed`, `pass_rate` (these four and `metrics` count a repository task once, and
not again by its bundle and prompts), `filters` (active filter values, null when
unset), `dry_runs`
(`total`/`passed`/`failed`), `metrics` (calls/prompt_tokens/
completion_tokens/model_seconds/total_seconds), `cache` and `sources`
counts, `kinds` aggregates, `review`, `repairs`, `regressions`, `records`
(raw matching list rows), `export_file`, `export_exists`, `exported`,
`recent` matching rows, `total_seconds`, `artifacts`, `history_file`
(`history.json`). CLI equivalent: `coding/workflow/bugyguard_history.pl --
[--file FILE] [--out DIR] [--limit N] [--kind KIND] [--repo PATH]
[--task ID] [--dry-run|--not-dry-run] [--pass|--fail] [--since TS]
[--until TS] [--action stats|clear|list|export|--stats|--clear|--list|--export]
[--export-file FILE]`.

## Bugyguard regression corpus route: `POST /v1/bugyguard/regressions`

Inspects, clears, replays, exports or imports the persistent failing-acceptance
regression store:

```sh
curl -s http://127.0.0.1:8787/v1/bugyguard/regressions \
  -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"action":"stats","file":"/path/regressions.jsonl"}'
```

Body: `action` (`stats` default, `list`, `clear`, `replay`, `export`,
`import`), optional `file` / `regression_file` (default
`~/.local/state/bugyguard/regressions.jsonl` / `BUGYGUARD_REGRESSIONS`),
`repo` (an absolute path), `task_id`, `limit` (records of a list, default 200;
checks of a replay, default all, and `limit` is then null in the reply; a clear
does not read it),
`timeout_ms` (replay timeout, default 120000), `export_file` (action export:
write filtered matching JSONL there), and `import_file` (action import: merge
validated unique JSONL records). `action: replay` requires `repo` (existing
directory) and a store that exists, and runs each matching stored command in the
directory below `repo` where the check ran (`dir` of the record), recording
expect/actual exit, pass and log tail per row; it does not pass where a line of
the store is no record (`invalid`). Reply: `tool: bugyguard`, `kind: regressions`, `version`,
`ok`, `action`, `file`, `file_exists`, `entries`, `invalid`, `matched`,
`removed`, `remaining`, `limit`, `timeout_ms`, `replayed`, `replay_passed`,
`replay_failed`, `replay` rows, `export_file`, `export_exists`, `exported`,
`import_file`, `import_exists`, `import_scanned`, `imported`,
`import_duplicates`, `repos`, `tasks`, `records`, `backup_path`,
`total_seconds`, `artifacts`, `summary_file` (`summary.json`). A clear and an
import keep the store of before in `<file>.bak`, or the first free one of
`<file>.bak.1`, `<file>.bak.2` and so on; import preserves existing
bytes, and invalid transfer inputs fail
without modifying the store. A clear with a field that is none of these, or with an
empty text for the file, `repo` or `task_id`, is refused
(400), and an export onto the store itself is an error. CLI equivalent:
`coding/workflow/bugyguard_regressions.pl`.

## Connect OpenCode

Copy `config/opencode.json` to `~/.config/opencode/opencode.json` for every
project, or to a project's `opencode.json` for one project. Its provider
`settings.apiKey` is `{env:CODING_ENDPOINT_TOKEN}` in the repository copy;
the installed copy carries the actual token, which must match the token the
running endpoint was given. The file uses OpenCode v2's
`providers`/`package`/`settings` shape.

Then either choose the model in the TUI, or name it on the command line:

```sh
opencode -m reasoning/c
opencode -m reasoning/cocolog
opencode run --standalone --auto -m reasoning/c \
    "Write hello.c, compile it with clang, and run it."
```

`--auto` auto-approves OpenCode's shell and edit permissions; without it,
OpenCode asks as usual.

OpenCode 2 is the npm package `@opencode/cli`, whose binary is `opencode`
and also `opencode2` (`npm install -g @opencode/cli`; the package named
`opencode2` is a placeholder, not OpenCode). `coding/install/opencode-ubuntu.sh`
merges the provider into `~/.config/opencode/opencode.json`, and
`opencode2 models` then lists the `reasoning/...` models (twelve
through 2.18, four since 2.19.0).

### A multi-file project through the endpoint (2.18.1, 2.19.0, 2.20.1, 2.21.0, 2.23.0, 2.24.13, 2.24.15)

With OpenCode 2.5.1 and the configuration above, on a local endpoint
whose backend was the test environment's model (a thinking model behind
an Anthropic-compatible URL), a scratch store and a scratch
`REASON_API_CACHE`, the task was a package of five files: `numtools/primes.py`
with `is_prime` and `count_primes`, `numtools/digits.py` with `digit_sum`
(each given by a signature line), `numtools/__init__.py`, a `cli.py` that
reads commands from standard input, and pytest tests of the three
functions and of the CLI as a child process. The command:

```sh
opencode2 run --standalone --auto -m reasoning/python "$(cat task.txt)"
```

| run | functions derived | first request | agent requests | agent tokens (prompt, of it cached; completion) | derive calls | the project |
|---|---|---|---|---|---|---|
| 2.18.0 | 1 of 3 (`digit_sum`) | 185 s | 4, and a title | 40 389, 30 848; 2 322 | 3, and one that stopped at `max_tokens` with no text | 5 files, 32 tests pass |
| 2.18.1 | 3 of 3 | 172 s | 4, and a title | 45 780, 42 368; 2 051 | 5 | 5 files, 30 tests pass |
| 2.19.0, `reasoning/auto` | 2 of 3 (`is_prime`, `digit_sum`) | 194 s | 5, and a title | 53 504, 43 520; 2 221 | 3, and a repair of `count_primes` that stopped twice at `max_tokens` with no text | 5 files, 33 tests pass |
| 2.20.1, `reasoning/auto` | 2 of 3 (`is_prime`, `digit_sum`) | 163 s | 7, and a title | 78 708, 72 192; 3 364 | 6, each with text | 5 files, 37 tests pass |
| 2.21.0, `reasoning/auto` | 2 of 3 (`is_prime`, `digit_sum`) | 552 s | 6, and two titles | 75 169, 66 304; 2 635 | 12 with text, and 2 that stopped at `max_tokens` with no text, each asked again at 16 000 | 5 files, 29 tests pass |
| 2.23.0, `reasoning/auto` | 3 of 3 | 480 s | 5, and two titles | 74 497, 61 056; 8 844 | 6 with text, and 3 that stopped at `max_tokens` with no text, each asked again at 16 000 | 5 files, 49 tests pass |
| 2.24.13, `reasoning/auto` | 1 of 3 (`digit_sum`) | 732 s | 8, and two titles | 94 778, 84 864; 6 838 | 14 with text (2 of them cut part way at `max_tokens`), and 3 with no text: 2 that stopped at 8 000, each asked again at 16 000, and 1 that stopped at 16 000 | 5 files, 14 tests pass |
| 2.24.15, `reasoning/auto` | 3 of 3 | 587 s | 6, and two titles | 116 206, 104 448; 10 929 | 6 with text (1 of them cut part way at 16 000), and 2 with no text that stopped at 8 000, each asked again at 16 000 | 5 files, 36 tests pass |

What the first run found, and 2.18.1 changed:

- **The signature's meaning took the next list items** (`count_primes`'s
  meaning ran on to `numtools/digits.py with one function:`): a list
  item, a heading and a blank line now end it.
- **A thinking model spent `is_prime`'s whole reply thinking**: the
  derive's calls had no effort. `ep_restate_backend/0` now gives
  `REASON_LIVE_EFFORT` the IR repair's `CODING_ENDPOINT_IR_EFFORT` where
  it sets the model from the IR settings (`low` in the second run).
- **`count_primes` used its one repair on its formula and failed at the
  edge** (`count_primes(2147483647)`, more than a million steps):
  `CODING_ENDPOINT_DERIVE_REPAIRS` is 2 now (1 through 2.18.0).

Each function's note in the second run was method B's checked program;
the agent wrote its own files and tests from the task, with the note's
designs (a count of `is_prime(v)` from 2 to n, trial division up to the
square root), and ran them. The second run's `count_primes` shows a
fault of method B that is open (NOTDONE.md): its edge repair hard-coded
the outcomes at the range's end (`105097565 when n >= 2147483647`) where
a RANGE was the answer, and the check took it. The derive's calls are
small to send and large to answer on a thinking model: some 4 000 input
and 21 000 output tokens for the five calls of the second run, thinking
included.

The third run (2.19.0) was the same task with `-m reasoning/auto`. The
auto model read the task as Python (it names `.py` files and Python, and
no other language), so the note held each derived function in Python and
the request had Python's guide. The first request derived the functions
(194 s); the four after it had the same note from the kept IR with no
model call, in 0.9 to 3.2 s each. `count_primes` was not derived this
time: its first reply failed the edge check at `count_primes(2147483647)`,
as in the second run, and its repair stopped at `max_tokens` (8000) with
no text twice; the second try sent the same request with the same limit
(since 2.20.1 it asks twice the limit, `REASON_LIVE_RETRY_MAX_TOKENS`,
32000, at most). The agent wrote `count_primes` as the count of
`is_prime(k)` from 2 to n, the design of its first reply, and its own 33
tests pass; `cli.py` answers `prime 7`, `count 100`, `digits -1234`, a
word it does not know and `prime x` as the task says.

The fourth run (2.20.1) was the third again, now with no guide (2.20.0)
and the second try at twice the limit (2.20.1). No reply stopped at its
limit, so the second try was not used: the six derive calls (2 349 input
tokens past the cache, 18 020 output) each had text. `count_primes`
failed for another cause, the formula reader. Its first reply put the
count in a case, `count_primes(n) is 0 when n < 2, and the number of v
from 2 to n such that is_prime(v) otherwise`, which the reader refused
(``unexpected `number' after the value``); its first repair put a sum in
a case, `the sum of (if is_prime(v) then 1 else 0) for v from 2 to n`,
refused the same way; and its second gave the plain count again, with
`is_prime` redefined as a count of divisors from 2 to n - 1. The two
repairs were spent there. Since 2.21.0 the reader takes both sentences:
a case's value may be a count or a fold (the computation kind `cases`).
`digit_sum` took one repair (its last sentence was not `digit_sum(n) is
E`). The agent's files had the note's two designs, `count_primes` as a
count of `is_prime(k)` from 2 to n, and its 37 tests pass; `cli.py`
answers as the third run's did.

The fifth run (2.21.0) was the fourth again, with the reader of 2.21.0.
`count_primes`'s first reply was the fourth run's sentence, and it READ:
the kind `cases`, a count of `is_prime(v)` in its otherwise. The check's
one fault was the edge `count_primes(2147483647)`, more than a million
steps, as the task gives no range. The repair kept the case and put a
sieve in place of the count, with n from the least int to 100 000: a
list of n + 1 flags, marked with `set` in a loop. Its start, `the list
of true for i from 0 to n` (a fold in an iteration's start), did not
read, and two repairs went on it before a helper, `true_flags`, made the
list. In the IR, `set` gives a new list, so each mark copies the list:
the check found no answer within a million steps at `count_primes(1000)`,
and the repairs were spent (NOTDONE.md; since 2.22.0 that sieve's
marks are in place, and the reference counts the primes below 100 000 in
543 335 steps). `is_prime` was derived as a
Miller-Rabin test of six concepts (`mr_witness_any`, `is_mr_witness`,
`modular_mul`, `modular_pow`, `decompose_power_of_two`) after five
repairs of edges and ranges, and `digit_sum` from its first answer. Two
replies stopped at `max_tokens` with no text. Each was asked again at
16 000 (2.20.1) and then had text: the first time live.pl's second try at
twice the limit was used in a live run. The derive calls that had text
used 7 940 input tokens past the cache and 56 035 output. The two replies
with no text are not in that count: the cache keeps no such reply. The first request took 552 s, most
of it the fourteen derive calls. The agent wrote all three functions
itself (trial division, a sieve over a `bytearray`, the digits of
`str(abs(n))`), and none of the derived programs. Its 29 tests pass, and
the three functions agree with brute force (`is_prime` from -50 to 2999,
`count_primes` from -5 to 2999, `digit_sum` from -5000 to 4999). The CLI
answers `true`, `false`, the counts, the digit sums and `error` as the
task says.

The sixth run (2.23.0) was the fifth again, with the lists of 2.22.0 and
2.23.0. All three functions were derived, the first time since the
second run (2.18.1). `is_prime` was a Miller-Rabin test with seven bases
(2, 325, 9375, 28178, 450775, 9780504, 1795265022) over five helper
concepts (`passes_base`, `witness_squares`, `pow_mod`, `mul_mod`,
`add_mod`); one repair gave the helpers ranges, where their edges raised
zero_division or int_overflow or took more than a million steps
(`passes_base(1, 2)`). `count_primes`'s first reply was the fifth run's
case with a count, and it read. Its `is_prime`, `n >= 2 and (the number
of v from 2 to n - 1 such that n rem v == 0) == 0`, did not read: a count
is no formula (the formula language has no loop). The first repair made
the count a concept of its own, `count_divisors`. The second repair was
for the edges at 2147483647: the model gave n the range -1 000 000 to
1 000 and counted the divisors up to the square root
(`count_proper_divisors`). There was no sieve this time, so the lists
changed in place (2.22.0) were not used. Each function's derive starts
with no known concept, so `count_primes` derived an `is_prime` of its own
beside the Miller-Rabin test of the first function (NOTDONE.md).
`digit_sum` was derived from its first answer. Three replies stopped at
`max_tokens` (8000) with no text. Each was asked again at 16 000 and then
had text (11 360, 9 970 and 9 597 output tokens). The six derive calls
that had text used 2 071 input tokens past the cache and 39 916 output;
the three replies with no text are not in that count. The first request
took 480 s, most of it the nine derive calls. The agent wrote `is_prime`
with the derived program's design: a Miller-Rabin test with the same
seven bases, with Python's `pow`, trial division by the primes to 37
first, and trial division past 2^64. It wrote `count_primes` as a sieve
over a `bytearray` and `digit_sum` from `str(abs(n))`. Its 49 tests pass,
and the three functions agree with brute force on the fifth run's ranges.
`is_prime` is true of 2^31 - 1, 2^61 - 1 and 2^64 - 59 and false of two
strong pseudoprimes (3215031751, 341550071728321); `count_primes` gives
9 592 for 100 000 and 78 498 for a million. The CLI answers as the task
says.

The seventh run (2.24.13) was the sixth again, with the concepts shared
between the functions of one task (2.24.0) and the search of 2.24.1 to
2.24.13. Only `digit_sum` was derived, from its first answer: `Start with
x = n, s = 0. While x != 0, x becomes quot(x, 10), s becomes s +
abs(rem(x, 10)).` `is_prime`'s first reply stopped at `max_tokens`
(8 000) with no text. Asked again at 16 000, it gave a Miller-Rabin test
with the sixth run's seven bases, over nine helper concepts
(`is_prime_check`, `miller_rabin_witness`, `check_witness`,
`squared_to_s`, `mod_pow`, `mul_mod`, `add_mod`, `odd_part`,
`count_twos`). The check found edge faults in all nine: products past 64
bits (`mul_mod(9223372036854775807, 3, 5)` raises int_overflow), a
division by zero (`miller_rabin_witness(2, 0, 1, 3)`) and loops of more
than a million steps (`count_twos(1)`, `odd_part(1)`). The one repair
question for the nine stopped at `max_tokens` part way through its text,
and it answered `is_prime_check` alone. Then each of the others was asked
alone, a question each. After six of them, the function's eight questions
(`CODING_ENDPOINT_DERIVE_QUESTIONS`) were spent, and `is_prime` was not
derived.

Thus `count_primes`'s derive had no known concept (`KNOWN CONCEPTS: none
yet`): only the concepts of a derived function are shared. Its first
reply was the sixth run's case with a count. Its `is_prime` had a count
inside a formula, which did not read, and the first repair made the count
a concept, `count_small_divisors`. At 2147483647, the edges of all three
concepts took more than a million steps. The repair question for the
three stopped at `max_tokens` part way, in the middle of a fact
(`FACT: count_primes(2) is`), and one repair went on that fact; then
`count_primes` had the range -2 147 483 648 to 2 000. `is_prime`, asked
alone, came back as a test of the divisors up to the square root through
a new helper, `has_divisor`, and did not call `count_small_divisors`.
But `count_small_divisors` was still on the list of the concepts that the
cut reply had not answered, and it was asked alone too. The model spent
that question on a new design (a Miller-Rabin test again, for a concept
that nothing called). Its reply stopped at 8 000 and again at 16 000 with
no text, the call failed, and `count_primes` was not derived
(NOTDONE.md). Of the 17 derive calls, the 14 that had text used 15 287
input tokens past the cache and 61 084 output. Two replies with no text
(at 8 000) are in the cache; the third (at 16 000) is not, because
through 2.24.14 the cache kept no reply with no text at the last try
(since 2.24.15 it does). The first request
took 732 s, the longest of the seven runs, most of it the derive calls;
the seven requests after it had the same note (`"derived":1` in the
trace) in 1.0 to 12.5 s each. The agent wrote all three functions itself
(trial division by 6k - 1 and 6k + 1, a sieve over a `bytearray`, the
digits of `abs(n)`). Its 14 tests pass, and the three functions agree
with brute force on the fifth run's ranges. `is_prime` is true of 2^31 -
1, 1 000 000 007 and 999 999 999 989 and false of the two strong
pseudoprimes of the sixth run, but its trial division of 2^61 - 1 did not
end in two minutes. `count_primes` gives 9 592 for 100 000 and 78 498 for
a million. The CLI answers as the task says.

The eighth run (2.24.15) was the seventh again, with the repairs of
2.24.14 and the second tries of 2.24.15. All three functions were
derived, the first time since the sixth run. `is_prime`'s first reply
stopped at `max_tokens` (8 000) with no text. Asked again at 16 000, it
stopped there too, part way through a fact (`FACT: add_mod(`), and as the
last try its text was the reply. It was a Miller-Rabin test with the
twelve prime bases from 2 to 37 over six helper concepts (`miller_rabin`,
`factor_twos`, `mr_pass`, `pow_mod`, `mul_mod`, `add_mod`), and
`mul_mod` multiplies by doubling with `add_mod`, so no product passes 64
bits. The cut fact cost one repair of `add_mod` alone. Then the edges
of five helpers raised zero_division or int_overflow (`mul_mod(3, 5, 0)`,
`add_mod(0, -9223372036854775808, 1)`). The one repair question for the
five stopped at 8 000 with no text, and asked again at 16 000 it answered
all five, each with ranges for its parameters (n from 3, a modulus from
1, `mr_pass`'s base from 2 to 37).
`count_primes`'s derive had `is_prime` and its six helpers as known
concepts (2.24.0), the first time a live run used them: its first reply
was the case with a count of `is_prime(v)`, and it defined no `is_prime`
of its own. Its one repair was for the edge at 2147483647, more than a
million steps, and the model gave n the range up to 1 200, as the sixth
run's model gave 1 000. `digit_sum` was derived from its first answer.
None of the faults that 2.24.14 and 2.24.15 mend came up: every repair
question's reply answered all of its concepts, and no reply that the
limit cut part way had a try left. Of the 8 derive calls (6 questions),
the 6 that had text used 3 835 input tokens past the cache and 40 683
output; the two with no text used 3 145 and 16 000. The first request
took 587 s, most of it the derive calls; the five requests after it had
the same note (`"derived":3` in the trace) in 1.3 to 22.7 s each. The
agent wrote all three functions itself again: a Miller-Rabin test with
the sixth run's seven bases below 2^64 (and trial division past it), a
sieve over a `bytearray`, and the digits of `abs(n)`. Its 36 tests pass,
and the three functions agree with brute force on the fifth run's
ranges. `is_prime` is true of 2^31 - 1, 2^61 - 1, 2^64 - 59, 1 000 000 007
and 999 999 999 989, and false of three strong pseudoprimes
(3215031751, 341550071728321 and 3825123056546413051), all in under a
millisecond; `count_primes` gives 9 592 for 100 000 and 78 498 for a
million. The CLI answers as the task says.

### A task in a real repository through the endpoint (2.24.15)

The multi-file project above is a task that names its functions. This run
gave the agent a real repository and a task that names none: a fresh
clone of the Cocolog repository (the interpreter the reasoning runs on),
OpenCode 2 in it with `opencode2 run --standalone --auto -m reasoning/auto`,
and the prompt "do one item from the not done list". The clone's push was
turned off.

What the agent did. It read `NOTDONE.md`, looked at postfix operators and
at `thread_initialization/1`, and took the second: swipl runs its goal
now and at the start of each thread made after it, and cocolog ran it
only now. It read swipl 9.0.4's `pl-thread.c`, `boot/init.pl`,
`boot/toplevel.pl` and `library/thread.pl` from GitHub. It changed ten
files (+315, -48): a table of the process's goals, kept as canonical text,
and a new C row `'$thread_init'/2` that adds to it (`lib/builtins.cicili`,
`lib/builtins-db.cicili`, `lib/module.cicili`); a new SDK function,
`coco_m_run_thread_isolated`, that runs the goals in a new thread's own
store before its goal, and library(thread) calls it; a section
`thread_inits` in `test/thread.pl`; the COMPAT.md row out, `NOTDONE.md`,
`STATUS.md`, and version 3.82.2. Some builds stopped on its own Cicili
errors (brackets that did not close), and it corrected each. Then the
release build with the embedded store passed. It obeyed the repository's
CLAUDE.md: it ran the `thread` case alone (green), not the suite, linted
`test/thread.pl` (clean), and did not commit.

The background job that ran the agent stopped at 30 minutes (a limit of
the session that started it, not of the agent). The same session went on
with the message "Continue the task." and finished in 352 s more.

The checks after it: the `thread` case is green again, the dialect card's
cites are all anchored (`tool.sh card --check`), and the `flowchart` case
is green with library(stream) and the flow tables built.

One difference from swipl 9.0.4 remains. swipl's `'$thread_init'` runs
`( call(Goal) -> fail ; fail )`, so a new thread takes the FIRST answer
of each goal. The new code takes ALL the answers in a new thread:
`thread_initialization((member(Y, [1,2,3]), assertz(m(Y))))` asserts 1, 2
and 3 in the thread, where swipl's asserts 1. The agent's test expects all
the answers, and its comment says that swipl's loop drains them: it read
the if-then-else as a failure-driven loop. In the calling thread the goal
takes its first answer, as in swipl.

What the reasoning did: nothing of its own. The task names no function
and no signature, so method B derived nothing (`"derived":0` in all 137
records of the trace), and the endpoint passed each of the agent's turns
to the backend model:

| backend calls | prompt tokens | from the backend's cache | completion tokens | of them reasoning | largest prompt | backend time |
|---|---|---|---|---|---|---|
| 137 | 48 976 371 | 48 587 648 (99.2 %) | 88 684 | 58 981 | 468 826 | 801 s |

So on a task in a real repository the endpoint was a pass-through.
2.25.0 adds the claim check (below, "The claim check").

### The same session resumed, with the claim check (2.25.0)

The fault of the first task was corrected by hand (`$thread_init` takes
the first answer of a goal, as swipl's), and the task was committed to a
branch of the Cocolog repository, `reasoning-coding-test`. Then the same
OpenCode session was resumed under 2.25.0 with the same prompt, "do one
item from the not done list".

What the agent did. It took the next item, `thread_create/3`, which
library(thread) did not have. It read swipl 9.0.4's `pl-thread.c` from
GitHub, wrote a C row for `thread_create/3` with swipl's options (alias,
detached, at_exit, c_stack, debug, stack_limit, inherit_from, affinity,
queue_max_size), at_exit's goal run in the thread's store after its goal,
an alias that `thread_join/2` and `thread_detach/1` take, a test section,
and the notes. It built the interpreter and the module, ran the thread
and library cases (green) and said it was done.

What the reasoning did. Method B derived nothing (`"derived":0`). The
agent's last reply went through the claim check: one pass, five checks
written, five held, none failed, so the agent got its own reply. The
checks were not kept (the trace counts them), which 2.25.1 corrects with
`CODING_ENDPOINT_CLAIMS_LOG`.

| backend calls | prompt tokens | from the backend's cache | completion tokens | of them reasoning | largest prompt | agent's time |
|---|---|---|---|---|---|---|
| 44 | 23 595 861 | 23 532 672 (99.7 %) | 53 809 | 33 701 | 1 138 396 | 1 254 s |

(The largest prompt is the last record, which adds the turn's own call
and the claim check's call.)

What a review found. The agent read `pl_thread_create()` but not
`pl-option.c`, which reads the options, and wrote the rules of the option
reader from what it expected. Against swipl 9.0.4's source the change
differed in twelve places: no goal was checked callable; an option of one
argument that swipl does not name raised `domain_error(thread_option, _)`,
where swipl passes it by (its test held this as the answer); `c_stack`
was read in kilobytes, where swipl's is bytes; the Id was checked only
with an alias, with `instantiation_error` where swipl's is
`uninstantiation_error(Id)`; `Name = Value`, a boolean's bare name and
`on`, `off`, `0` and `1` were refused; a boolean's type was `boolean`
where swipl's is `bool`; a term of two arguments raised `domain_error`
where swipl's is `type_error(option, _)`; a `stack` option swipl does
not have was taken; a taken alias raised cocolog's own error where
swipl's is `permission_error(create, thread, Alias)`; the list was read
whole before any option, so two errors came in another order;
`inherit_from` was not checked; and the Id was unified with the job's
copy of the alias, which a detached thread that had ended had freed.
These were corrected by hand, held by 35 lines of the thread case's
answers, and the task committed to the same branch.

Why the claim check did not find them: each check was the agent's own
reading written as Prolog, and the reference was C. A check of what the
code does against what the agent believes swipl does holds when the
belief is wrong. NOTDONE.md has it as an open item, and
REPOSITORY-PLAN.md the plan for what comes next.

## The derived functions (method B)

Since reasoning 2.18.0 the endpoint's first note is what the reasoning
makes itself (`derive_note.pl`). Each line of the session's first user
turn that reads as a signature with its meaning -- a list item, a line in
backticks or a line of its own --

```text
- `count_primes(n: int) -> int: the number of primes from 2 to n.`
  The lines after it, up to a blank line, go on with its meaning.
```

is a task of `program_derive/3` (`coding/plan/derive.pl`, method B), its
meaning the plain lines after it up to a blank line, a list item or a
heading: the
model gives definitions and facts, the reasoning finds definitions from
the facts itself, and the program is built, checked on the facts and on
the edges of its inputs, and probed on bigger inputs. Each program made
is written in the request's languages (`program_source/3`,
`coding/compiler/run.pl`: Python, C, or Cocolog in a `prolog` fence; the
model's own language, or for `auto` each one the task names) and goes
after the task in that turn:

~~~text
<the task, as the client sent it>

# The functions the reasoning derived

<what they are, and that the task decides>

## count_primes(n: int) -> int: the number of primes from 2 to n.

- count_primes(n) is the number of v from 1 to n such that is_prime(v)
- is_prime(n) is ...

```python
<the program, with its runtime helpers>
```
~~~

The agent still owns the files, the tools and the session: the note is
knowledge the reasoning checked, not a reply. A turn whose content is a
list of parts (OpenCode 2's) gets the note as one more text part.

- A task gives at most `CODING_ENDPOINT_DERIVE_FUNCTIONS` functions (`4`),
  each found once by its name; a task longer than
  `CODING_ENDPOINT_DERIVE_MAX` characters (`12000`) gets none.
- One function's search is small: `CODING_ENDPOINT_DERIVE_REPAIRS`
  repairs (`2`), `CODING_ENDPOINT_DERIVE_QUESTIONS` questions (`8`),
  `CODING_ENDPOINT_DERIVE_PROBES` probe rounds (`1`) and
  `CODING_ENDPOINT_DERIVE_SECONDS` of cputime a search (`5`). With
  `CODING_ENDPOINT_DERIVE_LIBRARY=FILE` the concepts of a concept library
  are known from the start, and the new ones are written there.
- A task's functions SHARE THEIR CONCEPTS (since 2.24.0): they are
  derived in the order the task names them, and each function's derive
  knows the concepts the functions before it made (`ep_derive_all/4`,
  `program_derive/3`'s `known(Concepts)`). In the sixth live run below
  (2.23.0) `count_primes` derived an `is_prime` of its own beside the
  task's `is_prime`, and the note held two definitions of one name; now
  `count_primes` calls the `is_prime` made and checked before it, and
  asks nothing of it. A concept named as the function itself is not
  taken: it is derived as the task means it.
- What a task gave is KEPT AS ITS PROGRAMS IN THE IR (since 2.19.0):
  `ep_derive_fn/6`, a row a function (its task line, its definitions,
  its program, the IR's strings as `'$ir_str'(Atom)`: a string does not
  survive the store), and `ep_derive_done/3` for the task, in the
  embedded store, keyed by the task's text and the reasoning's version,
  a task that gave nothing too. The note is written from them at each
  request, in its languages: the session's later turns, the same task
  under another model and the next process ask no model. Through 2.18
  the note was kept, per language (`ep_derive_kept/5`), and another
  language derived the task again.
- The model is `REASON_LIVE_*`'s, as the restatement's below (the IR
  repair's settings where `REASON_LIVE_KEY` is unset, and since 2.18.1
  `CODING_ENDPOINT_IR_EFFORT` as `REASON_LIVE_EFFORT`: a thinking model
  given no effort spent a whole reply thinking). With no model, nothing
  is derived and nothing is kept.
- `CODING_ENDPOINT_DERIVE=off` derives nothing;
  `CODING_ENDPOINT_DERIVE_LANGS` (`auto,c,cocolog,python`) chooses the
  languages.
- A page may now take many inferences: `CODING_ENDPOINT_PAGE_LIMIT`
  (`10000000000`; `100000000` through 2.17.0) is the page's limit, and
  the search's seconds are what bound it.

A task that names no function the reader reads, or whose functions
method B makes none of, gets the controlled English note, below.

## The controlled English note

Where method B makes no function, the endpoint adds this note, to every
model since 2.19.0 (C and Python through 2.18): the
task -- the session's first user turn -- said again in the controlled
English this repository's reasoner reads, one sentence a line, after the
task in that same turn:

```text
<the task, as the client sent it>

# The request in controlled English

The same requirement, said again in the controlled English the repository's reasoner reads, one sentence a line:

Mvccs reads commands from the standard input.
...
```

That note, in that place, is what `coding/bench/v2` measured on
`mvccs_acid` (`coding/bench/v2/results/`: `controlled-english-python-3-20261121.md`
and `reason-python-20261121.md`):

| language | first program right, with the note | without | |
|---|---|---|---|
| Python | 104/180 | 79/180 | three runs, Cochran-Mantel-Haenszel one-sided p = 0.0058 |
| C | 15/20 | 14/20 | two-sided p = 1.0 |
| cocolog with its guide | 2/20 | 15/20 | two-sided p = 0.00007: the four input sentences are read as a code list to match (`controlled-ablation-20261121/`) |

**That table is the hand-written note's.** The note the endpoint writes
itself, a model's restatement, was tested after it, in Python, 60 trials
an arm (`results/model-controlled-python-20261121.md`): 7/60 first
programs right against 18/60 without it, and 48 % more tokens. With it,
7 first programs of 60 printed the word `error` that the error case
expects, against 27 of 60 without; the hand-written note has the
sentence `Every command prints an answer.` and the model's has not.

So it was on for C and Python and off for cocolog through 2.18. Since
2.19.0 it is on for every model (the owner: "return fallback like
others"), and Cocolog's guide is not sent, so the measurement above, of
cocolog WITH its guide, does not hold for it any more:
`CODING_ENDPOINT_CONTROLLED_LANGS` (comma-separated, `auto,c,cocolog,python`
unless set, `none` for no language) chooses. In Python it cost 5 % more tokens over
the three runs and 8 % fewer calls. A task longer than
`CODING_ENDPOINT_CONTROLLED_MAX` characters (`12000`) gets no note.

The sentences are `reason_restate/3`'s (`library(reasoning/reason)`), in
live mode:

- a task the grammar reads already is its own sentences, and no model is
  asked;
- a task restated before is read from the knowledge base
  (`reason_live_restatement(Task, Sentences)`, kept in the embedded store),
  so the session's later turns, which send the same first turn, and the
  next process ask no model;
- any other task is said again by a model in the grammar's forms, and the
  sentences the grammar does not read go back to it, marked, with what the
  parser refuses and the form it reads instead
  (`REASON_LIVE_RESTATE_ROUNDS`, `3` calls at most); what reads is kept, in
  order, and what does not is left out. On `mvccs_acid`'s Python
  requirement (2 125 characters) `claude-sonnet-5-5` gave 56 sentences
  that read, 2 923 characters, in three calls: 9 336 prompt tokens and
  3 530 completion tokens, once for the task.

The model is `REASON_LIVE_*`'s (`library(reasoning/live)`). Where
`REASON_LIVE_KEY` is unset, the endpoint sets the four from the IR
repair's settings (`CODING_ENDPOINT_IR_API`, `_BACKEND`, `_KEY` and
`_MODEL`, each the endpoint's own unless set), so one key serves both.
A model on this machine needs no key and is left as it is set:
`REASON_LIVE_API=local`, or a `REASON_LIVE_URL` whose host is this machine
(through 3.0.0 the IR repair's provider took its place). With
no key, or `CODING_ENDPOINT_RESTATE=off`, no model is asked: a task that
is neither controlled English nor restated before gets no note.
`REASON_LIVE_LOG=FILE` appends each round's prompt and reply to a file.

The system prompt is the client's, and the language guide after it where
its switch is on. Through reasoning 1.17 the
endpoint also sent, in the system prompt, the checks of a "Reasoning
pre-pass" (two by default), "What the request is about" and "The request in
the translator's IR", whose readings the model checked first
(`ir_repair.pl`). None of them is sent now: the controlled note is the one
the measurements back, and in Python the translator's IR and the readers'
own notes did no better than the requirement alone
(`reason-python-20261121.md`), and the complete IR did worse
(`complete-ir-20261121.md`).
`coding/bench/v2/ir_prep.pl` still writes them for a benchmark arm
(`ep_reasoning_notes/7`, `ep_ir_note/2`), `reasoning.pl` still prints the
checks, and `live_ir.pl` still grows the store's rows and rewrites;
`ir_repair.pl`'s header says how the repair works. Since reasoning 2.0.0
the translator is `library(reasoning/typology)`'s English template: a
sentence is read into the typology's IR, and a word the model classifies
is a template row (`ep_ir_row/2`), never a lesson line (`translate.pl` and
`english_lesson.pl`, its English lesson, are gone). `CODING_ENDPOINT_REASONING=off` sends no
note for any model.

### The store

`coding/endpoint/store` is committed (its `lock` is not), so what one machine
learned is the next machine's start, and every commit of it moves the
translator on. It was committed empty in reasoning 1.13.0, and 1.13.1 held
what `live_ir.pl` learned from three benchmark requirements. Since 1.13.2 it
holds what it learned from all twelve (`coding/bench/tasks.pl`), whose
sentences are in the tree already: 22 lessons, 20 rewrites, 65 verdicts (35
of them wrong readings) and 15 sentences unread -- most of them a table of
commands the splitter takes for one sentence, or a sentence with a list in
it, which the translator reads wrongly in every rewrite. Eight runs went to
it, rebuilt from 1.13.1's store; the first three found the faults 1.13.2
fixes, and the last two made no call. In 2.0.0 the store lost what only
`translate.pl` read: the 58 facts its lessons made (`noun/1`, `mean/2` and
five more), the 29 lessons of `ep_ir_lesson/1`, the 82 verdicts on its
readings and the 5 counts of tries under `1.x`. It keeps the 30 rewrites
(a rewrite the English template does not read is passed by) and the 40
sentences unread (keyed by the minor version `1.x`, so they are asked
again under `2.0`). It was written again whole, by `cocolog dump` and
`cocolog restore` into an empty store, 0.7 MB where it was 1.7 MB. What a
session needs to know before committing it:

- **It holds every task the endpoint restated**, the whole first user turn
  word for word, as the key of its restatement (since 1.18.0), and the first
  sentences of every request `live_ir.pl` read, in its rewrites, verdicts
  and unread sentences; and the repository is public. An endpoint whose requests are private names a store
  of its own (`CODING_ENDPOINT_STORE=/path`), and a store is moved on into
  the tree only by a run whose sentences may be published (`live_ir.pl`).
- **It holds text of the repository that an agent works in** (since 2.94.0): the
  look-ahead's notes (definitions, uses and commits), the first section of each
  instruction file, the names of the changed files as a turn began, and what the
  commands of a turn said. A store that an agent's session ran on is not one to
  commit where that text is private.
- **It is one process's at a time**: stop the endpoint (`pgrep -x cocolog`
  prints nothing) before a query reads it and before `git add` takes it, or
  the commit may hold a store part way through a write.
- **It is in the writing machine's byte order** (`byteorder.bin`), which an
  open checks: x86-64 and Apple silicon are both little-endian, so it travels
  between them.

## The claim check (a task that names no function, since 2.25.0)

Method B helps a task that names its functions. A task such as "do one
item from the not done list" names none, and through 2.24.15 the endpoint
passed its turns to the backend with the task said again in controlled
English and nothing more. The run on a real repository (above) showed
what that misses: the agent read a clause it had quoted the wrong way,
and wrote its code and its test from that reading.

So where method B derived nothing, the reasoner checks the agent's claims
when the agent's turn ends. A reply with no tool call that the backend
stopped of its own accord is not sent to the agent at once. The endpoint
asks the backend, after the same conversation and with the same tools, for
the claims the work depends on, each as one Prolog check:

````
```check
claim('One sentence: what the code does.').
% the code the claim is about, as Prolog clauses
check :- <a goal that succeeds only if the claim is true>.
```
````

`claim_run.pl` runs each block in a process of its own, in a directory of
its own, under `timeout`. It reads the block's terms before it runs any,
and refuses a directive other than `dynamic/1` and `discontiguous/1`, a
clause of its own names, and any name of a file, a process, the network,
the environment, a load, a flag or a halt. Then it consults the block and
proves `check` under an inference limit, and says `holds`, `fails`,
`error(Ball)`, `limit`, `refused(Why)` or `syntax(Ball)`.

A check that fails or raises is a finding. The backend is then asked once
more, with each check that does not hold (its claim, its code and how it
ended) and the claims that hold, and told to find out whether the code or
the claim is wrong and to correct the change, its tests and its notes. The
agent gets THAT reply, headed by what the reasoner found:

```
[The reasoner ran 2 checks of the claims this work depends on; 1 does not hold:
- $thread_init takes every answer of a goal (the check failed)]
```

so the finding stays in the agent's history. Where every check holds, or
the backend writes none, the agent gets its own reply. A pass that goes
wrong (a backend error, a reply that does not read) gives the agent its
own reply too.

Where the reply wrote no `check` blocks, the backend is asked for them
with the whole conversation again. `CODING_ENDPOINT_CLAIMS_ASK=off` makes
no such call; `repo` makes it only where `CODING_ENDPOINT_REPO` names a
repository. Blocks the reply itself carries are run in each case.

The guard against a block is a guard against a mistake, not against a
hostile writer: the model that writes the check already runs commands in the
agent. A client can have the model write one, and a name that is made at run
time passes the guard. So with no `CODING_ENDPOINT_TOKEN` no claim is asked
for and no block is run (since 3.1.0): each client of the port, and each web
page that a user of this machine opens, could run a command here. The
process of a check, and each system of a comparison, has none of the
endpoint's keys and tokens in its environment (since 3.1.0). The question
costs one backend call, which a backend with a prefix cache reads mostly
from its cache (the conversation is the one it has just seen), and a finding
one more.

| setting | default | what |
|---|---|---|
| `CODING_ENDPOINT_CLAIMS` | `on` | `off` checks nothing, and so it is with no `CODING_ENDPOINT_TOKEN` |
| `CODING_ENDPOINT_CLAIMS_ASK` | `on` | ask the backend for claims where the final reply wrote no `check` blocks; `off` never asks, `repo` asks only where `CODING_ENDPOINT_REPO` is set (inline blocks still run) |
| `CODING_ENDPOINT_CLAIMS_LIMIT` | `2` | the passes a user turn (a session and its user messages) |
| `CODING_ENDPOINT_CLAIMS_MAX` | `5` | the checks a pass runs |
| `CODING_ENDPOINT_CLAIMS_SECONDS` | `20` | the time a check has |
| `CODING_ENDPOINT_CLAIMS_LOG` | unset | a file each pass appends to (2.25.1): `claims_pass(Session-N, Pass, Run, Held, Failed).` and, a check, `claim_check(Session-N, Pass, I, Claim, Verdict, Code).` |
| `CODING_ENDPOINT_COMPARE` | unset | the repository's Cocolog binary (2.27.0): turns the comparison on where swipl 9.0.4 is there |
| `CODING_ENDPOINT_COMPARE_LIBRARY` | the binary's directory's `library/` | the build's library path |
| `CODING_ENDPOINT_COMPARE_SWIPL` | `swipl` | the reference |
| `CODING_ENDPOINT_COMPARE_GOALS` | `20` | the goals of a compare block |
| `CODING_ENDPOINT_REPO` | unset | the repository's checkout (2.85.0): turns the closing check on, where a token is set |
| `CODING_ENDPOINT_CLOSING` | `on` | `off` checks no closing rule |

### The closing check (since 2.85.0)

When a reply ends the agent's turn (after the claims check), the endpoint
reads the repository the agent works in (`CODING_ENDPOINT_REPO`): the
files its working tree changed against HEAD, the change's kinds by where
they are (an engine file, a module, a library), and the closing rules of
those kinds that the repository states in its own CLAUDE.md -- the
version bumped, STATUS.md's entry, a row of COMPAT.md, the notes, a test
file swipl also runs, and the rest the loop checks at its FINALIZING
step (coding/repo/finalize.pl). Where a rule's file did not change and
its condition holds, the endpoint asks the backend once more, in the
same conversation, with the open rules and the lines that state them,
and the agent gets that reply, headed by what the reasoner found. Once a
user turn; a title request, a summary request and a request with no
tools are not checked. With no `CODING_ENDPOINT_TOKEN` the endpoint reads
nothing of the repository, here or below (since 3.1.0): each client of the
port would be told what it holds.

### OpenCode's summary request (since 2.92.0)

When a conversation nears its model's context, OpenCode 2 asks the model
for a summary of it: the conversation, then a user message that asks for
the summary in a template of `##` headings ("You MUST summarize the
conversation above ...", or "Update the existing checkpoint ..." after an
earlier summary), and, where the reply holds none of the headings, one
more user message that asks again ("The previous response did not fill
in the required summary template ..."). A reply with none of them twice
ends the session with `Compaction summary did not match the required
template`. Such a request is sent to the backend as a turn is (the
project frame, the notes, the reasoning put back), so the backend's
prompt cache keeps the conversation; but the checks on a turn's reply
are not made -- the continuation, the claims, the closing rules, each of
which would ask the backend again with a note of its own -- and the loop
guard passes it by, as a summary repeats no tool call. The trace names
its mode `compaction`. Through 2.91.0 a summary request was a turn: in a
run of 82 calls the claims' note made the first reply about the work, a
tool call the second, and the session ended.

### Fewer calls and fewer tokens a call (since 2.93.0)

NOTDONE.md counted five group runs (2.92.0): 410 backend calls, 82 of them
mechanical runs, 148 look-ups and 23 the endpoint's own calls that no
model needed; and every call read some 180 000 tokens before the
conversation began, because OpenCode puts Cocolog's CLAUDE.md (422 KB) in
the system prompt of every request. Since 2.93.0 (`economy.pl`, the
tools in `tools/`):

- **The instruction files** (`CODING_ENDPOINT_INSTRUCTIONS`): `off`, the
  default since 2.94.0, sends a digest of them always; `first` sends them whole
  in a session's first request (no assistant message yet) and a digest after
  it; `keep` sends them as they came. The digest is the file's first
  section past a table of contents (Cocolog's standing rules; cicilang's,
  after its `## Contents`, since 2.96.1), the closing rules it states with
  their lines (found by the same words as the closing check's), the files a tool
  generates, and how to read the rest on a subject (`look.sh --rules`).
  It is made of the text that the request holds, once for each text of the
  first section, and kept, so the prompt cache keeps it. Neither the file that
  the request names nor its repository is read (since 3.1.0): without a token
  any client can name one. On
  OpenCode's real system prompt it is 25 644 characters where the file
  made 442 049.
- **The title** is made by rule from the first message's first line (six
  words), with no backend call; `CODING_ENDPOINT_TITLE=model` asks the
  backend as before.
- **The economy note** (`CODING_ENDPOINT_ECONOMY`, on) follows the project
  frame: every look-up in one reply, the tools that answer many at once,
  all the edits and all the notes of a step in one reply, the checks in
  one run, and the claim checks in the reply that ends the work.
  - `tools/look.sh NAME...`: each name's definition (a whole Cicili form,
    a whole Prolog clause) and its uses; `--text 'ITEM'`: the commits an
    item's versions name, their code diff, then the item's names and the
    names those commits define; `--rules WORD...`: the paragraphs of
    CLAUDE.md that hold every word. Bounded output.
  - `tools/checks.sh [--no-build] [CASE...]`: the builds the change needs
    (the loop's `loop_build_kinds/2`) and, since 2.96.0, the test binaries
    it reaches (each `test/NAME.cicili` that imports a changed file of
    `lib/`, built and run by `tools/testbin.sh`, beside `make` where a core
    and 5 GB of free memory stand for each, three builds at most; one newer
    than all it imports is run as it stands), lint of its Prolog files, the
    card check, the linter's index check where `library/`, `modules/` or
    `tools/cocolint/` changed (since 2.96.0: a `thin` or `unrouted` library
    is red in Cocolog's `lint` case), the cases named and the cases of its
    test files, the closing rules it leaves open and the version on master,
    a line or two each. `--no-build` names the test binaries it leaves.
    The note names it where the repository is a Cocolog checkout or none is
    set; any other repository is checked by its own checks (since 2.96.1).
- **The claim checks in the reply that ends the work** are run with no
  call to ask for them; only where the reply holds none is the backend
  asked, as through 2.92.0. A check that only quotes its reference wrongly
  is told in the reply's head, and the backend is not asked again.
- **One question for the claims and the closing rules**: where a check
  fails and the change leaves closing rules open, the backend is asked
  once with both, and the closing check is done for the turn.
- **The system prompt is cached an hour** (`CODING_ENDPOINT_SYSTEM_TTL`,
  `1h`; `5m` as through 2.92.0): a tool run past five minutes no longer
  makes the next request pay the tools and the system prompt uncached.
- **`CODING_ENDPOINT_DUMP=DIR`** keeps each request's body as the agent
  sent it (`DIR/request-N.json`), for reading what a request holds.

Since 2.107.0 (first start the endpoint again, then give the agent the setting):

- **The agent waits an hour for a reply.** The endpoint sends a reply when all of it is
  there. OpenCode's own limit is 300 s, and then it asks the same again: a reply that came
  later was lost, and the request was worked on again. The setting is
  `"headerTimeout": 3600000` in the `settings` of the provider. Add it to an installed
  `opencode.json` by hand, or run the full installer with your endpoint's URL in
  `REASONING_BASE_URL` (it writes the whole provider anew); then start OpenCode again. The
  `opencode-config-*` scripts do not write it. Start the endpoint again before: one of
  2.98.0 to 2.105.0 that still runs loses the agent's next step after a tool run, and with
  the setting that wait grows from 302 s to as much as 48 minutes. Where the endpoint hangs,
  OpenCode says nothing for the hour. The longest wait that was tried is 972 s.
- **Codex has a setting too**, `stream_idle_timeout_ms = 3600000` in the provider's table.
  0.180.0 waits without it. The source on its main branch counts this wait, with 300 s where
  nothing is set (read on 2026-12-24, not run).
- **A reply that comes too late is kept** (`again.pl`), for an agent without the setting.
  When a reply is ready and its client has left, the endpoint keeps it for an hour, and the
  same request has it at once, with no model call. No work is begun for a request whose
  client left while it waited its turn. OpenCode gives up after four requests, some 20
  minutes. The last four such replies are kept, in memory alone: each takes some 30 times
  the size of its request.
- **A client that ends its sending side before the work begins** (`nc -N` does so at once)
  looks like one that has left: it has a 499 that says so, and no reply.
- **A model call is made once.** With an Anthropic backend, a call with no reply (a cut
  connection, or `CODING_ENDPOINT_TIMEOUT`) was made again at once, for OpenCode without its
  tools, and the agent's turn could end there. Now the agent has an error, and it asks again
  itself.
- **OpenCode's sessions have their titles.** Since 2.93.0 the endpoint makes a title by rule,
  and each request for one ended with a 502.
- **The model's thinking is remembered in a long session too.** The endpoint puts it back
  into the agent's next requests. After 200 entries, one or two a reply, it dropped each new
  one. It remembers 2,000 now. Past that the oldest half goes at once, as each entry that
  goes breaks the model's cache of its conversation once.

Since 2.106.0 (start the endpoint again to have it; no setting changes):

- **Each reply ends its connection**, and no process that runs on holds the server's
  sockets (`closed.sh`). From 2.98.0 to 2.105.0 most requests that followed a tool run of
  2 s to 5 min came 302 s late: they went where nobody read them. That was so with an
  Anthropic backend, cached prompts and a prompt of 30 000 tokens or more. A
  `CODING_ENDPOINT_KEEPALIVE=off` that was set because of it can go.
- **A start has its port as soon as the endpoint before it has ended.** Where another
  program has the port, the start tries for five seconds, says which port it cannot have,
  and ends. `lsof -iTCP:PORT -sTCP:LISTEN` names that program. `closed.sh` needs bash: with
  none, a claim's check or a read of the cache can still hold the port, for 20 s and for
  60 s at most.
- **The endpoint waits for requests without a limit.** It ended by itself after an hour
  with none.
- **The measured times begin anew.** A line of `CODING_ENDPOINT_TIMES` from before 2.106.0
  can hold that wait and is not read. That file alone holds the times, and it may be
  deleted. A tool run during which the endpoint is started again is not measured.
- **A session from before 2.106.0 keeps its old note.** The endpoint tells the model the
  longest measured runs once, at a session's first request. That text can hold the wait. A
  new session has a new one.

Since 2.105.0:

- **The loop selects its own task** (`tools/pick.sh`, `coding/repo/pick.pl`),
  with no model: in the checkout of a translator of C or C++ that is written in
  Prolog, `sh coding/endpoint/tools/pick.sh [--work DIR] [--jobs N]`. The lists of
  open work are the sections of its Markdown files whose heading speaks of them
  (`todo.pl`); the pieces of code in their items are made programs, and clang and
  the checkout's own compiler say which are open. Each rule of the loop's, and
  where none has a place each rule without one of its tests, is tried on them;
  what it writes must be the same program for clang and right for the compiler.
  The task is all that one change can make right, by a few rules of which none
  can be left out. Of each program that is left it says why: the form of its
  meaning that is right, or that none is. `--do` goes on with the repair and the
  step (`mend.sh`, `step.sh`); `--rounds N` reads the list again that the step has
  left, until there is no task that the loop can do.
- **A program that the compiler takes is left alone.** The rules act after a
  refusal: the same command runs once more with them (`X_ALL=1` in its
  environment), and its answer counts only where that takes the program. Only for
  a form that is built wrong with no word does a rule act before the parse
  (`NAME_first`), and that rule is asked first; where the command is refused with
  it, the same command runs once more without any. So only a rule whose own
  mistake is refused may act there (`first/1` of `same_rules.pl`): one that gives a
  hidden name a new one, and none that takes a path away. No rule acts in a command
  over several files, as that has no way back.
- **A name is read, or left alone** (`clear/1` of `same_rules.pl`). The pass is no
  parser of the language. So it asks of each place of a name, in the whole program,
  whether the words beside it say that it is a use, or whether it has read the name
  as declared there; where one place is neither, no rule touches the name. The loop
  makes no wider rule without this question.
- **A rule acts only in a form that has been right.** The loop describes what stands
  around each word that a rule changes, and around every other place of the names
  in it, in kinds and not in the program's words (`likes/3` of `same_rules.pl`). The
  kinds that it has seen in the programs that the change made right are facts of the
  written pass; a program with another kind stays as it is, and so does one with two
  or three kinds that stood together only where the change was wrong.
- **A command stays the command that it was.** What it says is held back in a
  temporary file until it is known which run's answer it is; where such a file
  cannot be written, no rule acts. Whether a refused program would be changed at
  all is asked with a limit, for a large program by the second run itself, so a
  process that is ended there takes no words of the refusal along. A refusal that
  names no place of the program (a directory that cannot be written) does not lead
  to the answer without rules before the rules' own was asked for once more. A
  program that is taken after a change and fails at its link gets the linker's
  words. After a refusal a text is not accepted that still has a form which the
  compiler builds wrong with no word (`left/2`). And where no rule may act, the
  compiler is told to keep nothing of a program that a rule would have changed:
  else the next command would be given it.
- **What the loop has written it can write anew**: a pass of its own in the
  repository comes out of a copy, the programs that it was made for are asked about
  again beside those that are given, and the step says what the last version had
  wrong, or what the new one has more.
- **A rule is asked about programs that ask back** (`same_watch.pl`): to the
  programs of the proof the loop adds pieces that ask about each name that a rule
  touches (its type, its size, its address, whether it is a constant, a name that
  it hides, how another file sees it).
- **A test that a rule lacks is found by the loop** (`same_learn.pl`): where a rule
  is wrong in one program and right in another, it looks for a question of the
  rules' own code, or up to three together, that tells the two apart.
- **A fault that a rule only uncovers** (the compiler builds the rule's text wrong
  too, with no rule) takes no rule out any more; it is told of and kept.
- `sh run-tests.sh mend` is the loop's own test, `coding/repo/test.pl`; it was a
  part of this directory's.

Since 2.104.0:

- **A repair is finished as a step of its repository** (`tools/step.sh`,
  `coding/repo/mend_step.pl`), with no model: in the checkout that
  `tools/mend.sh --work DIR` was run over, `sh coding/endpoint/tools/step.sh
  --work DIR [--jobs N] [--gate SCRIPT]... [--no-gates] [--no-commit]`. How a
  step looks there is read from the last five commits (`coding/repo/step.pl`):
  the numbers that go up, the counters whose reasons stand before the last
  one's, the row, the entry, the group of programs, the test script's lines, the
  rules' items, what a step leaves, the lines that end each message, and what
  the last ones say alike of what did not run. In a clone it puts the mended
  programs into the tests with a check a rule, shows each rule needed (a copy
  without it is red) and each program red over the last version, writes those
  places from what was run, runs the gates that the last step names (no chain
  of them) and makes one commit; the checkout is moved on to it. Nothing is
  pushed.
- **`tools/mend.sh` changes nothing that another file sees, and takes nothing
  that the language refuses**: a rule's two forms must have the same symbols by
  the reference too, with a function for each type of the file that takes one,
  and so must a program of the repository before and after; what the reference
  refuses must be refused as a rule writes it, and each fault's program is tried
  with one word taken out. The reference is asked about the text that the rules
  make of every program of the repository, before the translator is. The
  repository's own test script, found by the form of its last steps, is a part
  of the check: the rules without which a red check is green go back to a
  narrower condition, or out. A name that a rule makes leaves the translator
  neither in a message nor for a debugger, and a program that is refused after
  its words were changed is told of as it stands. A change touches the language
  of what it mends alone. `MEND_CACHE=DIR` keeps what the unchanged translator
  makes of its own programs, by its commit.
- **The review's gates** (`review_gates_named/2`) are the scripts that say a
  verdict and are no chain of the others: a chain is its owner's to run.

Since 2.103.0:

- **`tools/mend.sh` keeps a rule that uncovers another fault** of the compiler
  where one of its other rules mends that one: it tries them on the lost
  programs before it takes a rule back, and begins the check anew.

Since 2.102.0:

- **A translator is mended with no model** (`tools/mend.sh`, `coding/repo/mend.pl`):
  in the checkout, `sh coding/endpoint/tools/mend.sh [--work DIR] [--jobs N]
  [FILE...]`, each FILE a C or C++ program that the checkout's compiler gets
  wrong. With no FILE the loop looks for such programs itself, `--seek S`
  seconds. It finds where the compiler has a program's words and in what
  form, writes the rules that mend the programs as the compiler's own code,
  proves each rule by clang alone, and runs the repository's programs before
  and after. `DIR/mend.patch` is the change; for what stays open it names the
  form that is right, which is the rule that is missing. Where a rule loses a
  program and clang says the rule is right there, the text is kept in
  `DIR/found`: a fault the compiler had, for the next run. A rule alone over any
  programs: `cocolog -s coding/repo/same_prove_main.pl -- WORK JOBS MOST RULES
  FORMS DIR...`.

Since 2.101.0:

- **The change is reviewed before the agent's turn ends** (`review_turn.pl`,
  `coding/repo/review.pl`), where a token is set and `CODING_ENDPOINT_REPO` is a
  compiler the review can judge (cicilang): the endpoint puts a call of `tools/review.sh`
  at the end of the agent's last reply. Its findings go back to the agent;
  with none the turn ends and no backend is asked. `CODING_ENDPOINT_REVIEW`
  is the rounds a turn (2; `0` or `off` none),
  `CODING_ENDPOINT_REVIEW_SECONDS` the forms' time in a round (180).
  From a shell, in the checkout: `sh coding/endpoint/tools/review.sh BASE`.

Since 2.100.0:

- **The user reads what was done and what comes next** (`status.pl`): a reply
  ends with up to three quoted lines that begin with `◆ Status`: the step, the
  time and the cost of the turn; the commands that ran, how long and what they
  said, the commits and the changed files; the commands that come and how long
  they took before. The commits and the changed files are those of
  `CODING_ENDPOINT_REPO`, where a token is set. `CODING_ENDPOINT_STATUS`: `on` (at a turn's first call,
  around a command of a minute or more, after a commit, each five minutes, at
  the end), `each` (every reply with a tool call), `off`. The endpoint takes the
  lines out of each request, so the model never reads one.
- **`GET /status`** (with the bearer token) says the same of each session now,
  with how long the command in hand has run:
  `curl -s -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" http://127.0.0.1:8787/status`.
  The endpoint answers one request at a time: while the backend is asked, the
  page waits for its reply.

Since 2.99.0:

- **Each shell call goes out with a timeout from measured times**
  (`times.pl`): the longest run and twice it again for a program measured
  before, ten minutes for a new one, two minutes and its sleeps for a look.
  The agent's own number stands between the longest run and that. Where the
  tool says that a command past its timeout goes on in the background, a
  timeout may be lowered; elsewhere it is only raised. The times are kept in
  `CODING_ENDPOINT_TIMES` (`~/.local/state/coding-endpoint/times.jsonl`; `off`
  for none): the repository, the programs' names and the seconds, never a
  command's text. A result that may have waited a second or more while the
  endpoint served another request is not measured (since 3.1.0).

Since 2.98.0:

- **The prompt cache is kept while a tool runs** (`keepalive.pl`,
  `keepalive.sh`): where a reply hands the agent a tool call, its request
  is posted again every `CODING_ENDPOINT_KEEPALIVE_EVERY` seconds (240), its
  reply one token, until the session's next request, `CODING_ENDPOINT_KEEPALIVE`
  times at most (12; `0` or `off` none). Only for an Anthropic backend with
  prompts cached, and a prompt of `CODING_ENDPOINT_KEEPALIVE_MIN` tokens
  (30 000) or more; the body waits in `CODING_ENDPOINT_KEEPALIVE_DIR` (`/tmp`),
  readable by its owner alone, and goes as the reads end.

Since 2.97.0:

- **A turn that ends with nothing done** (`work.pl`, `CODING_ENDPOINT_WORK`,
  on where `CODING_ENDPOINT_REPO` and a token are set): the repository's state is noted at
  the first request of a user's turn; where the task asks for work and the
  turn ends with the state as it was, the backend is asked once for the
  breakdown and the first piece. The closing check reads what the turn
  committed too, against the commit it began at.
- `no checks` as a last reply's last line answers the claims' question: it
  is not asked, and the line is taken off.
- A repository's closing rules are its own: cicilang's are read by the lines
  of its CLAUDE.md, as Cocolog's are.

Since 2.94.0:

- The digest is the default (`CODING_ENDPOINT_INSTRUCTIONS=off`).
- **The look-ahead**: where a request ends in a tool's result, the names
  and versions the step that asked for it named (in its text and its
  tool calls' arguments) are looked up with `look.sh --ahead` -- each
  version's commit, the definition and uses of each name the repository
  defines -- and put after that result, headed so. A session is shown
  each once, never a name whose definition the conversation holds; each
  note is kept by its tool call's id and put back in every later
  request, so the prompt cache keeps it.
- **A closing rule the last reply answers is not asked again**: where the
  reply that ends the turn names the file of every open rule, the agent
  gets the head and the backend no question. The economy note asks the
  agent to name them.
- **The trace says each request's cache writes and its cost**:
  `cache_write_tokens`, `cache_write_1h_tokens` and `cost_usd`, at the
  prices above.

Measured (STATUS.md, 2.93.2), one group of Cocolog's NOTDONE.md each, the
same model: 2.92.0 with CLAUDE.md in every request, 54 requests, 13.33 M
prompt tokens, $7.03; 2.93.1 with `CODING_ENDPOINT_INSTRUCTIONS=first`,
40, 3.08 M, $1.83; with `off`, 29, 1.95 M, $1.42. Both items were done
right. Under `first` the first reply's thinking is not replayed
(2.93.1): its signature binds the system prompt that the next request
changes.

### The comparison (since 2.27.0)

A check is the agent's own reading of the reference, written as Prolog, so
where the reading is wrong the check holds: in the run above, five checks
held over twelve differences from swipl. Where the reference is swipl,
the reasoner can run it. With `CODING_ENDPOINT_COMPARE` naming the
repository's build of Cocolog, and swipl 9.0.4 on the box, the question
also asks for compare blocks: a claim, then one goal a line and no
expected answer (a line that begins with `:-` runs first):

```compare
claim('thread_create/3 reads its options as swipl''s PL_scan_options() does.').
findall(S, (thread_create(true, I, [foo(1)]), thread_join(I, S)), L).
thread_create(true, _, [detached(maybe)]).
```

The oracle (`coding/repo/oracle.pl`, REPOSITORY-PLAN.md's stage 0) runs
the goals in the build, as it stands, and in swipl 9.0.4, and each goal
the two answer differently is a finding (`differs(Ds)`): the backend is
shown each such goal with both answers, and told that swipl's answer is
the reference. A goal may not name a file, a process, the network, the
environment or a load (the names are read from its text); unlike a check
it may name op/3, a flag, a thread or a halt. A block with no goal or a
name it may not use is `refused(Why)`, and one the oracle could not run
`unrun(Why)`; neither is a finding. Without the build or swipl 9.0.4 the
question is as it was.

The acceptance (REPOSITORY-PLAN.md, stage 1): the agent's
`thread_create/3`, as its session's last snapshot holds it
(`coding/repo/fixtures/thread-agent.patch`), and two compare blocks
hand-written for the review's points (`coding/repo/fixtures/
thread_create.md`, 22 goals). Over the agent's version 21 goals differ;
the one that does not is the alias of a detached thread that has ended
when its Id is bound, which is a race the goal does not reach. Over
db360be, the version corrected by hand, none differs.
`tools/repo/thread_fixture.sh CHECKOUT OUT` builds the fixture: the
agent's `library(thread)` beside a checkout built at db360be.

### A quoted reference (since 2.55.0)

Where the code a claim is about is neither Prolog nor swipl's (a C
library, a standard, a source fetched), no system can be run as the
reference, so the question asks the check to quote the lines its expected
answer comes from, a fact before `check`:

```check
claim('f adds one.').
quote('src/a.c', 2, 3, "f(int x)\n{ return x + 1; }").
f(X, Y) :- Y is X + 1.
check :- f(1, 2).
```

The endpoint reads the file in the repository (`CODING_ENDPOINT_QUOTE_ROOT`,
else `CODING_ENDPOINT_REPO`, else the directory of
`CODING_ENDPOINT_COMPARE`'s binary) and compares
its lines First to Last with the quotation, each line's spaces at its ends
and runs of spaces in it taken as one. A quotation the file does not hold
there, or of no file of the repository, makes the verdict
`misquoted([q(File, First, Last, Lines)])`, a finding whatever the check
gave, and the backend is shown the lines the file does hold. It proves
that the lines the check names are the reference's, not that the check
follows from them. With no root set, no quotation is compared.

| setting | default | what |
|---|---|---|
| `CODING_ENDPOINT_QUOTE_ROOT` | `CODING_ENDPOINT_REPO`, else the directory of `CODING_ENDPOINT_COMPARE`'s binary | the repository a quotation's path is read in (2.55.0; `CODING_ENDPOINT_REPO` first since 2.97.2) |

## Trace

Set `CODING_ENDPOINT_TRACE=/path/to/trace.jsonl` to write one JSON line per
completion request. A line carries the time, the session (`x-opencode-session`
or Codex's `session-id`) and project
ids, model, backend model, effort, `mode` (`reasoning`, `title`, `compaction`, or
`plain` when the note is off),
`reasoning`, the controlled note's sentences (0 for no note; the number of
checks through 1.17), `derived`, the functions method B made for the note
(0 for none; since 2.18.0), `terms` (0 since 1.18.0), message and tool counts,
`continued` (the extra backend calls made after a preamble),
`claims_passes`, `claims_run`, `claims_held` and `claims_failed` (the
claim check, since 2.25.0), the HTTP status of the reply to the client and the seconds. It also carries the backend's usage, the
continuation's calls included, as
`prompt_tokens`, `completion_tokens`, `reasoning_tokens`, `total_tokens`
and `cache_hit_tokens`, all zero when the backend reports none. The
synthesized SSE stream ends with an OpenAI-shaped usage chunk carrying the
same counts, so OpenCode's sidebar shows the prompt, completion and
reasoning tokens after every model call. Three modes have shorter lines:
`keepalive`, a read that keeps the cache (since 2.98.0), and since 2.107.0
`again`, a kept reply given, and `left`, a request whose client had left;
the last two have the time, the session and the status alone. The trace
never includes prompts, replies or the bearer token. Where the file cannot be
written there is no trace, and the replies go on (since 3.1.0).

```sh
CODING_ENDPOINT_TRACE="$HOME/.local/state/opencode/reasoning-coding.jsonl" \
    coding/endpoint/run-httpd.sh
tail -f "$HOME/.local/state/opencode/reasoning-coding.jsonl"
```

## Loop guard

Every request carries the session's tool history. The endpoint normalises a
shell command's digits (`names848.pl` and `names855.pl` are one signature)
and counts identical tool calls. A shell call is keyed by its command. A
tool whose arguments are a path alone is keyed by that path; an `edit` or a
`write` is keyed by its path and a digest of its other arguments, so
eighteen edits of one file with different hunks are eighteen signatures,
while the same edit twice is one. At 16 the request is refused with HTTP 409
and a message naming the repeated signature, before the backend is called.
`CODING_ENDPOINT_REPEAT_LIMIT` changes the limit; `0` disables the guard.

## Request bodies

The endpoint parses the whole request with cocolog's `json_parse/2`. That
parser refused a string holding `\u0000` -- "any character but a NUL" -- so
one tool that printed binary (`head -2 $(which timeout)`, say) put thousands
of NUL escapes into the next request and the endpoint answered HTTP 400
"the body is not JSON". The escape is now replaced with `�` before the
parse: the document stays valid and the tool's text keeps its place. Source
text that shows the escape (`\\u0000` in the request, a backslash and five
letters for the reader) stays as it came (since 3.1.0). A raw
NUL byte is still not JSON and is still refused.

## Backend

The endpoint forwards to an OpenAI-compatible chat endpoint or an
Anthropic-compatible Messages endpoint. The default is DeepSeek's OpenAI
endpoint with the backend key in `CODING_ENDPOINT_KEY_ENV`:

| variable | default |
|---|---|
| `CODING_ENDPOINT_API` | `openai`; `anthropic` speaks the Messages wire |
| `CODING_ENDPOINT_BACKEND` | `https://api.deepseek.com/v1/chat/completions` (`openai`); `https://api.deepseek.com/anthropic/v1/messages` (`anthropic`) |
| `CODING_ENDPOINT_MODEL` | `deepseek-chat` |
| `CODING_ENDPOINT_C_MODEL` | the backend model |
| `CODING_ENDPOINT_COCOLOG_MODEL` | the backend model |
| `CODING_ENDPOINT_PYTHON_MODEL` | the backend model |
| `CODING_ENDPOINT_KEY_ENV` | the backend key itself; required |
| `CODING_ENDPOINT_TOKEN` | unset; one or more bearer tokens, comma-separated |
| `CODING_ENDPOINT_ALLOW_ORIGIN` | the local OpenCode web origins |
| `CODING_ENDPOINT_REASONING` | `on` for every model; `off` sends no note |
| `CODING_ENDPOINT_DERIVE` | `on`; `off` derives no function (method B) |
| `CODING_ENDPOINT_DERIVE_LANGS` | `auto,c,cocolog,python`; the models method B's note is sent for |
| `CODING_ENDPOINT_DERIVE_FUNCTIONS` | `4`; the task's functions derived at most |
| `CODING_ENDPOINT_DERIVE_REPAIRS` | `2`; repairs for one concept (`1` through 2.18.0) |
| `CODING_ENDPOINT_DERIVE_QUESTIONS` | `8`; method B's questions for one function |
| `CODING_ENDPOINT_DERIVE_PROBES` | `1`; the probe's rounds for one function |
| `CODING_ENDPOINT_DERIVE_SECONDS` | `5`; cputime for one search, a fraction too |
| `CODING_ENDPOINT_DERIVE_LIBRARY` | unset; a concept library file |
| `CODING_ENDPOINT_DERIVE_MAX` | `12000`; a longer task gets no derived functions |
| `CODING_ENDPOINT_PAGE_LIMIT` | `10000000000`; a page's inferences |
| `CODING_ENDPOINT_CONTROLLED_LANGS` | `auto,c,cocolog,python`; the models the controlled note is sent for, `none` for none |
| `CODING_ENDPOINT_C_GUIDE` | `off`; `on` sends C's guide (`prompts/c.md`; sent by default through 2.19.0) |
| `CODING_ENDPOINT_PYTHON_GUIDE` | `off`; `on` sends Python's guide (`prompts/python.md`; sent by default through 2.19.0) |
| `CODING_ENDPOINT_COCOLOG_GUIDE` | `off`; `on` sends Cocolog's guide (`SKILL.md` and `prompts/cocolog.md`) |
| `CODING_ENDPOINT_AUTO_MODEL` | the backend model of `auto` |
| `CODING_ENDPOINT_AUTO_DEFAULT` | `python`; auto's language where the task names none |
| `CODING_ENDPOINT_CONTROLLED_MAX` | `12000`; a longer task gets no note |
| `CODING_ENDPOINT_RESTATE` | `on`; `off` asks no model to restate a task |
| `REASON_LIVE_API`, `_URL`, `_KEY`, `_MODEL` | the restatement's model; the IR repair's settings where `REASON_LIVE_KEY` is unset; a model on this machine (`REASON_LIVE_API=local`, or a loopback URL) stays as it is set |
| `REASON_LIVE_RESTATE_ROUNDS` | `3`; calls at most for one restatement |
| `REASON_LIVE_RETRY_MAX_TOKENS` | `32000`; a reply the limit cut is asked once more with twice the limit, this at most (since 2.20.1 with no text, since 2.24.15 with some text too) |
| `CODING_ENDPOINT_REASONING_MIN` | `2`; `ir_prep.pl`'s checks only since 1.18.0 |
| `CODING_ENDPOINT_REASONING_MAX` | `2`; `ir_prep.pl`'s checks only since 1.18.0 |
| `x-coding-reasoning` header | per request: `0`/`off` for no note, a number for the note |
| `CODING_ENDPOINT_TRACE` | unset; a JSONL path turns tracing on |
| `CODING_ENDPOINT_CONTINUE` | `on`; `off` disables the preamble continuation |
| `CODING_ENDPOINT_CONTINUE_LIMIT` | `2`; extra backend calls after a preamble |
| `CODING_ENDPOINT_REPEAT_LIMIT` | `16`; `0` disables the repeated-tool-call guard |
| `CODING_ENDPOINT_HOST` | unused; `library(tcp)` binds every interface |
| `CODING_ENDPOINT_PORT` | `8787` |
| `CODING_ENDPOINT_MAX_TOKENS` | `32768` (0 leaves the client's limit) |
| `CODING_ENDPOINT_CONTEXT` | `1000000` |
| `CODING_ENDPOINT_TIMEOUT` | `600` seconds; the backend call's timeout |
| `CODING_ENDPOINT_PROMPT_CACHE` | on for a backend at `api.anthropic.com`, off elsewhere; `on` puts the system prompt at a cache breakpoint and asks for the automatic one (since 2.70.0) |
| `CODING_ENDPOINT_PROJECT_FRAME` | on; every request but a title's is sent the work as a project, PMBOK's five process groups (initiating, planning, executing, monitoring and controlling, closing), after its language guide in the system prompt; `off` sends none (since 2.73.0, not measured) |
| `CODING_ENDPOINT_INSTRUCTIONS` | `off` (since 2.94.0; `keep` through 2.93.2): OpenCode's instruction files (CLAUDE.md) as a digest in every request; `first` whole in a session's first request only, the digest after it; `keep` as they came (since 2.93.0) |
| `CODING_ENDPOINT_LOOKAHEAD` | on where `CODING_ENDPOINT_REPO` and a token are set: the commits and definitions a step named, after its tool result; `off` adds none (since 2.94.0) |
| `CODING_ENDPOINT_PRICE_INPUT`, `_OUTPUT`, `_READ` | `4`, `20`, `0.2` dollars a million tokens: the trace's `cost_usd`, cache writes at 1.25 times the input price (five minutes) or twice it (an hour) (since 2.94.0) |
| `CODING_ENDPOINT_TITLE` | `rule`; a title request is answered by rule with no backend call, `model` asks the backend (since 2.93.0) |
| `CODING_ENDPOINT_ECONOMY` | on; the economy note after the project frame: one reply for every look-up, the tools, the claim checks in the last reply; `off` sends none (since 2.93.0) |
| `CODING_ENDPOINT_SYSTEM_TTL` | `1h`; the system prompt's cache breakpoint lives an hour, `5m` five minutes (since 2.93.0) |
| `CODING_ENDPOINT_DUMP` | unset; a directory that keeps each request's body (since 2.93.0) |
| `CODING_ENDPOINT_STORE` | `coding/endpoint/store`; the embedded store `run-httpd.sh` runs on, `local` for none |
| `CODING_ENDPOINT_IR_REPAIR` | `on`; `off` asks no model about the translator's reading (`live_ir.pl` alone since 1.18.0, as are the IR rows below but the four the restatement takes) |
| `CODING_ENDPOINT_IR_CHECK` | `all`; every reading the model has not judged is checked, `always` every reading with every request, `failed` only what the translator could not read |
| `CODING_ENDPOINT_IR_API` | `CODING_ENDPOINT_API`; `openai` or `anthropic` for the repair's model |
| `CODING_ENDPOINT_IR_BACKEND` | the endpoint's backend, or the provider's own URL when `CODING_ENDPOINT_IR_API` is set |
| `CODING_ENDPOINT_IR_KEY` | `CODING_ENDPOINT_KEY_ENV`; the repair's key itself |
| `CODING_ENDPOINT_IR_MODEL` | `CODING_ENDPOINT_MODEL`; the repair's model |
| `CODING_ENDPOINT_IR_ROUNDS` | `3`; calls at most for one request |
| `CODING_ENDPOINT_IR_TRIES` | `2`; requests at most whose rounds end on a reading the model never saw |
| `CODING_ENDPOINT_EFFORT` | unset; the client's `reasoning_effort` is sent where it gives one, else `low`. Set, it is the effort of every request on the Messages wire, whatever the client gives: `low`, `medium`, `high`, `xhigh`, `max`, or `none` for no field (since 2.95.0). It does nothing on the OpenAI wire |
| `CODING_ENDPOINT_IR_EFFORT` | `low`; `output_config.effort` of the repair's calls on the Messages wire, `none` for no field |
| `CODING_ENDPOINT_CODE_DIR` | `/tmp`; the directory that the tool's routes make their run directories in |
| `CODING_ENDPOINT_IR_LOG` | none; a file each round's prompt and reply are appended to |
| `CODING_ENDPOINT_IR_SENTENCES` | `6`; the request's first sentences the translator reads |
| `CODING_ENDPOINT_IR_MAX_TOKENS` | `8000`; the repair reply's limit, thinking included |
| `REASON_API_CACHE` | `cache/` in the repository's tree; where the IR check's and the restatement's replies are kept, keyed by the request (since 1.182.0), `off` for none |
| `CODING_ENDPOINT_CACHE` | `off`; `on` keeps the chat route's replies in `REASON_API_CACHE` too, so the same request is answered from its file (since 1.183.0). Off by default: an agent's turn and a benchmark's trial are each a new sample, and with it on a trial run again is the first one's replay |
| `COCOLOG_LIBRARY` | set by `run-httpd.sh` |
| `COCOLOG_SKILL` | `coding/cocolog/SKILL.md`, this repository's copy of the guide (sent with `CODING_ENDPOINT_COCOLOG_GUIDE=on`) |

The thinking a reply gave travels back as it came (since 2.69.2). With
`anthropic`, each reply's thinking blocks are kept whole, signed, redacted,
unsigned or none, under its tool calls and its text, and the next request
replays a turn's blocks exactly: Anthropic's own API refuses a thinking
block without its signature, and DeepSeek's route wants its unsigned
blocks back. A turn the endpoint keeps nothing for (a restart) carries none
once a backend has signed, else DeepSeek's placeholder. A backend's error
is passed to the client as its status (through 2.69.1 a reply with no
choice ended the page, and the client was told 405).

Despite its name, `CODING_ENDPOINT_KEY_ENV` holds the key itself; it is
not the name of another variable. The generators, the benchmarks and the
endpoint all read that one variable. The backend key is read from the
environment at each call and never logged or written to disk by the
server. CORS headers go only to the allowlisted
origins, and a completion request needs `Authorization: Bearer TOKEN` when
`CODING_ENDPOINT_TOKEN` is set. The variable is optional: unset or empty,
the chat and the Responses routes have no guard, no claim of a reply is run,
nothing is looked up in the repository of `CODING_ENDPOINT_REPO`, and the
routes of the tool bugyguard are refused. When set, it may hold
several comma-separated tokens, and a request needs one of them; this is how a second client gets
its own token without sharing the first one. Generate one with
`openssl rand -hex 32`, or a 32-character base64url token with
`openssl rand -base64 24 | tr '+/' '-_' | tr -d '=\n'`; no further
encoding is needed. A token holds no whitespace and no comma, which
separates the list.

```sh
# OpenAI-compatible
export CODING_ENDPOINT_API=openai
export CODING_ENDPOINT_BACKEND=https://api.openai.com/v1/chat/completions
export CODING_ENDPOINT_KEY_ENV="$OPENAI_API_KEY"
export CODING_ENDPOINT_MODEL=gpt-5.1-codex

# Anthropic-compatible (api.anthropic.com or a gateway such as
# https://api.deepseek.com/anthropic/v1/messages)
export CODING_ENDPOINT_API=anthropic
export CODING_ENDPOINT_BACKEND=https://api.anthropic.com/v1/messages
export CODING_ENDPOINT_KEY_ENV="$ANTHROPIC_API_KEY"
export CODING_ENDPOINT_MODEL=claude-sonnet-4-5

coding/endpoint/run-httpd.sh
```

`CODING_ENDPOINT_C_MODEL`, `CODING_ENDPOINT_COCOLOG_MODEL` and
`CODING_ENDPOINT_PYTHON_MODEL` override the model per language; otherwise
all three use `CODING_ENDPOINT_MODEL`. The URL is the complete endpoint
(`/chat/completions` or `/messages`), not a base URL.

In `anthropic` mode the endpoint translates both ways: system messages
become the top-level `system` string, assistant tool calls become
`tool_use` blocks, tool results become `tool_result` blocks, and the reply's
text, tool calls, stop reason and usage (including cached input) become the
chat reply OpenCode and Codex read. `reasoning_effort` goes out as
`output_config.effort`; a word that is none of `low`, `medium`, `high`, `xhigh`
and `max` sends no field. A model that refuses the field is asked again without
it where nobody named an effort, and is not sent it again. An effort that the
client names goes out, and its refusal is the client's: the shipped
configurations name `low`, so set `CODING_ENDPOINT_EFFORT=none` for a model that
takes no effort.

The request's `max_completion_tokens` is sent to the backend as
`max_tokens` and capped by `CODING_ENDPOINT_MAX_TOKENS`; with that limit at 0 a
backend of the OpenAI wire gets it as it came. `stream_options` is
removed because the backend call is not streamed. The OpenCode title request
is answered by rule, with no backend call; with `CODING_ENDPOINT_TITLE=model` it
is forwarded, without a language guide or reasoning pass.

## Test

```sh
COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/endpoint/test.pl
```

The test checks the model and health replies, the bearer-token guard, the
guide merge, the usage reading and trace fields, the SSE synthesis for
text and tool calls, the controlled English note, and the reasoning reader.
`-- SECTION...` after the file makes the sections named alone (`test_tools`).
The endpoint tool scripts (`tools/checks.sh`, `tools/look.sh`,
`run-httpd.sh`) and `run-tests.sh` locate cocolog from an explicit
environment binary, a sibling checkout, a `Projects/GitHub/cocolog`
checkout, or `PATH`, and derive `COCOLOG_LIBRARY` from the binary found,
so they work both in sibling-checkout layouts and nested project checkouts.
The variable is `REASON_COCOLOG` for the first three (`run-httpd.sh` takes a
`COCOLOG` that is a file too), `COCOLOG` for `run-tests.sh`, and `COCOLOG_BIN`
for `tools/mend.sh`, `pick.sh`, `step.sh` and `review.sh`.
No model is called and no network is used but this machine's own (one test starts the
endpoint as a server, over a stub): the restatement answers with a
stub model (`reason_live_stub/3`), and the IR repair's checks with another
(`ep_ir_model_stub/3`): a reading judged wrong and rewritten, a reading
confirmed, a rewrite read wrongly and caught, and a child process on an
embedded store that learns what a second child then reads with no call.
The claim check (`test_claims`) runs each kind of block in its own process,
and one whole pass against a backend that a child process serves on a
local port: a check that fails, checks that hold, a turn past its limit, and
the log of the two passes (`CODING_ENDPOINT_CLAIMS_LOG`) read back.
The comparison (`test_compare`) reads compare blocks and the names a goal
may not use, runs a block on the running Cocolog against swipl 9.0.4
(SKIP by name without swipl 9.0.4), and runs a whole pass whose finding is
a goal Cocolog answers otherwise by design (`bounded`); with
`REPO_FIXTURE_COCOLOG` and `REPO_FIXTURE_AGENT` set
(`tools/repo/thread_fixture.sh`), `test_compare_fixture` is the stage's
acceptance, and SKIPs by name without them.

`live_ir.pl` runs the check and the repair against a real model on three
benchmark requirements, and costs money; it prints each reading in English
with its verdict. Run it twice on one store, and the second run makes no
call:

```sh
CODING_ENDPOINT_IR_API=anthropic CODING_ENDPOINT_IR_KEY="$TEST_API_KEY" \
CODING_ENDPOINT_IR_MODEL="$TEST_MODEL" \
COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog --embed coding/endpoint/store -s coding/endpoint/live_ir.pl
```

The trace line of a request carries the repair's counts: `ir_sentences`,
`ir_read`, `ir_words`, `ir_rewrite`, `ir_unread`, `ir_rows`, `ir_calls`,
`ir_prompt_tokens`, `ir_completion_tokens`, and the verdicts the request
gave, `ir_checked` (right) and `ir_wrong`.

## Files

| path | what |
|---|---|
| `httpd.pl` | the port, guards and `httpd_serve/2` |
| `httpd_core.pl` | pages, JSON, backend call, the controlled English note, SSE synthesis, token/CORS, trace |
| `derive_note.pl` | the derived functions: method B on the task's signatures, the note, kept |
| `claims.pl` | the claim check: the question, the blocks, the finding, the reply (since 2.25.0) |
| `claim_run.pl` | one check, read, refused or run apart in a process of its own |
| `closing.pl` | the closing check: the rules a change leaves open, asked once a turn (since 2.85.0) |
| `economy.pl` | the instruction files' digest, the title by rule, the economy note (since 2.93.0) |
| `review_turn.pl`, `tools/review.sh` | the review of a change where the agent's turn would end (since 2.101.0) |
| `tools/mend.sh` | a translator's faults mended by the loop itself, with no model, from a shell (since 2.102.0) |
| `tools/step.sh` | such a repair made the repository's next step: tests, versions, notes, gates, one commit (since 2.104.0) |
| `tools/pick.sh` | the task selected from the repository's own list of open work, and done, round after round (since 2.105.0) |
| `status.pl` | what was done and what comes next, for the user; `/status` (since 2.100.0) |
| `times.pl` | what a command runs, how long it took, and its timeout (since 2.99.0) |
| `keepalive.pl`, `keepalive.sh` | the prompt cache kept while a tool runs (since 2.98.0) |
| `closed.sh` | starts a process without the endpoint's sockets: `keepalive.sh`, a claim's check (since 2.106.0), and the commands of the tool's routes (since 3.1.0) |
| `again.pl` | a client that has left, and one that asks again: the reply that came too late is kept (since 2.107.0) |
| `work.pl` | a turn that ends with nothing done: the repository's state as the turn began, and the question for the breakdown (since 2.97.0) |
| `tools/look.sh`, `tools/look.pl` | many look-ups in one call: definitions and uses, an item's commits and names, the rules on a subject |
| `tools/checks.sh`, `tools/checks.pl` | the checks of a change in one call: builds, the test binaries it reaches, lint, card, index, cases, open rules, the version on master |
| `tools/testbin.sh` | one test binary built, or kept where it is newer than all it imports, and run (since 2.96.0) |
| `run-httpd.sh` | starts `httpd.pl` with the repository's library path |
| `reasoning_core.pl` | obligations, contract and reasoner reading |
| `ir_repair.pl` | the model's check of each reading, its help with a sentence read wrongly or not read, and what it taught, kept |
| `live_ir.pl` | the check and the repair against a real model, on three benchmark requirements |
| `store/` | the embedded store the endpoint runs on: the restatements, and the rows, rewrites and verdicts, committed |
| `reasoning.pl` | the command-line form of the pre-pass |
| `config/opencode.json` | the provider, the four models and their variants; `reasoning/auto` the default |
| `config/codex.toml` | Codex's top-level defaults and provider block, with a placeholder token |
| `config/codex-reasoning.config.toml` | Codex's `-p reasoning` profile |
| `config/codex-model-catalog.json` | the four models for Codex's `/model` picker |
| `prompts/c.md` | the C guide, every edition from C99 to C23 (sent with `CODING_ENDPOINT_C_GUIDE=on`) |
| `prompts/python.md` | the Python guide (sent with `CODING_ENDPOINT_PYTHON_GUIDE=on`) |
| `prompts/cocolog.md` | the cocolog addendum to `SKILL.md` |
| `test.pl` | the local checks, no model and no network but this machine's own |

## Limits

- No incremental streaming: the backend reply is buffered, and the agent waits for the
  whole of it.
- A preamble continuation costs one more whole backend call; two at most,
  unless `CODING_ENDPOINT_CONTINUE_LIMIT` says otherwise.
- One request at a time (`concurrency(none)`), and a session's first
  request waits for method B: some model calls and searches a function.
- A model call that the reasoning makes itself (method B, a route of bugyguard)
  is tried again for five minutes where the backend is busy or not there
  (`REASON_LIVE_RETRIES`, 4, and `REASON_LIVE_RETRY_WAIT`, 30), and each other
  request waits that long.
- Every interface is bound; the bearer token is the guard.
- Text alone goes to the backend on the Messages wire: an image of a message is
  left out with no word.
- A client that requests `stream: true` gets synthesized SSE, not live
  tokens.
