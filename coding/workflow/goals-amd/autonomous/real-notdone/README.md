# Real Cocolog NOTDONE item: thread_create/3 closed autonomously

Repository: temporary clone of Cocolog (`/root/work/goals-amd/cocolog-real`);
no origin repository was modified or pushed.

Task source: `NOTDONE.md` at `b323c42`, item **`thread_create/3`** ("library(thread)
has only thread_create/2, so a call of thread_create/3 raises an
unknown-procedure error"). This is an open bullet of the repository's own list.

Run: `coding/repo/loop.pl` selected the item and completed the full loop:
`chosen -> worktree -> based -> specified -> charter -> planned -> written ->
wbs -> plans -> patched(1) -> tested(1) -> checked(1) -> controlled(1) ->
cycle(2) -> patched(2) -> built(2) -> tested(2) -> checked(2) -> controlled(2) ->
accepted(2) -> documented -> finalized -> lessons`.

## Result

- Model role: facts only (the stub answered facts from verified knowledge;
  4 fact calls, 0 model-written implementation lines).
- Implementation: reasoning rules wrote `thread_create/3` and its option reader
  from SWI-Prolog 9.0.4 C source plus facts; **500 insertions across 5 files**:
  `modules/thread/thread.cicili`, `test/files/thread_create_3.pl`,
  `NOTDONE.md`, `STATUS.md`, `cocolog.cicili`.
- Measures: 24 goals, 23 held, 0 broken/regressed; `23-0`, share
  `504` reasoning lines, 0 model lines, `100%` reasoning.
- Independent tests run on the built worktree:
  - `cocolog -q -s test/thread.pl` -> `GREEN: 0 failure(s)`
  - `cocolog -q -s test/files.pl -- thread_create_3` ->
    `ok thread_create_3: agrees with SWI` / `GREEN: 0 failure(s)`
- Final loop commit: `da87590345d19a281f0a216f7cb67026faf3ccb0`
  on `loop/tcreal/2` (commit(none), local clone only).

## Honest boundaries

- The base commit `66b0013` is a constructed compatibility base: Cocolog
  `1c4418c`'s thread module with engine files from `db360be`, so the newer SDK
  declarations needed by generated code are present while the task remains open.
  It is not an unmodified upstream revision; the patch is against this base.
- Facts came from the repository's verified fixture (`thread_create_facts.pl`)
  extended with the fact-only answers from `test/repo.pl`'s existing validation
  knowledge (e.g. `get_thread=helper`, `symbol_thread_handle`, alias table
  semantics); none are implementation source or model-written code.
- The loop ran the thread test suite and the differential files test, and
  finalized repository rules/version/NOTDONE docs; it did not run every
  unrelated Cocolog test case (the old `files` suite has unrelated failures).
- Cicilang is a separate GitHub repository and was not touched.
