# Bugyguard repository-loop wrapper evidence

`coding/workflow/autonomous_repo_loop.pl` and
`coding/workflow/bugyguard_repo_loop.pl` wrap the reasoning-owned repository
loop (`coding/repo/loop.pl`) in the Bugyguard autonomous runner contract:
explicit base/spec revision, workspace/keep, fact-only stub or none,
model-call/token accounting, step rows, reasoning/model line share, closure
state, worktree commit, artifact files and explicit failure reports.

The top-level evidence first replayed the CLI on the preserved store of the
real pristine-base `thread_create/3` closure (`action: run` on completed rows,
copied store `/root/work/goals-amd/thread-real/store4`):

```
pass: true steps=23 worktree_head=dc133a35dcf5a888ed143d058503f77db3593e4d calls=4 tokens=0
```

`summary.json` records:
- 23 rows/steps through `accepted(2)`, `documented`, `finalized`, `lessons`;
- worktree head **dc133a35dcf5a888ed143d058503f77db3593e4d**;
- checkout target unchanged (`85c96d04...` before/after; the recorded runs
  compared the HEAD commit only, and since 3.1.0 `target_unchanged` compares the
  output of `git status` too);
- reasoning lines **517**, model-written lines **0**, share **100%**;
- model calls **4** from the original fact-only run; tokens **0**;
- `rows.pl` and `report.md` artifacts.

Failure path check (`failure-spec.json`): missing checkout exits 1 with
`pass:false` and explicit `"error":"checkout directory does not exist"` in
`failure-out/summary.json` rather than silent success. Workflow tests also
verify JSON option construction (proposal/kind/rounds/calls/commit/knowledge)
and missing `kind_term` refusal; suite is GREEN with **1,367 ok checks and 0
warnings**.

A second, fresh run in `fresh-run/` used `action: start` from an empty store
on unmodified base `1c4418c` with the fact-only stub reply. It completed all
23 steps in 226.5 s, produced worktree commit `88b8ebbf...` with 512 insertions
/ 5 deletions across 9 files, 517 reasoning lines, 0 model-written lines,
4 calls, 0 tokens; independent `test/thread.pl` and differential
`test/files.pl -- thread_create_3` tests are green on that fresh worktree, and
the target checkout stayed unchanged.

Boundaries: the wrapper orchestrates and reports the existing loop; it does
not replace reasoning rules or alter the loop's tests. The fresh run used
configured `process,text,thread` base modules, Cicilang/ZiguratIP paths, and a
fact-only stub reply; unrelated Cocolog suites were not run.
