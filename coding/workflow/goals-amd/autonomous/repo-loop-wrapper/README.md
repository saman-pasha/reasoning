# Bugyguard repository-loop wrapper evidence

`coding/workflow/autonomous_repo_loop.pl` and
`coding/workflow/bugyguard_repo_loop.pl` wrap the reasoning-owned repository
loop (`coding/repo/loop.pl`) in the Bugyguard autonomous runner contract:
explicit base/spec revision, workspace/keep, fact-only stub or none,
model-call/token accounting, step rows, reasoning/model line share, closure
state, worktree commit, artifact files and explicit failure reports.

This evidence ran the CLI on the preserved store of the real pristine-base
`thread_create/3` closure (`action: run` on completed rows, copied store
`/root/work/goals-amd/thread-real/store4`):

```
pass: true steps=23 worktree_head=dc133a35dcf5a888ed143d058503f77db3593e4d calls=4 tokens=0
```

`summary.json` records:
- 23 rows/steps through `accepted(2)`, `documented`, `finalized`, `lessons`;
- worktree head **dc133a35dcf5a888ed143d058503f77db3593e4d**;
- checkout target unchanged (`85c96d04...` before/after);
- reasoning lines **517**, model-written lines **0**, share **100%**;
- model calls **4** from the original fact-only run; tokens **0**;
- `rows.pl` and `report.md` artifacts.

Failure path check (`failure-spec.json`): missing checkout exits 1 with
`pass:false` and explicit `"error":"checkout directory does not exist"` in
`failure-out/summary.json` rather than silent success. Workflow tests also
verify JSON option construction (proposal/kind/rounds/calls/commit/knowledge)
and missing `kind_term` refusal; suite is GREEN with **1,367 ok checks and 0
warnings**.

Boundaries: this wrapper orchestrates and reports the existing loop; it does
not replace the reasoning rules or alter the loop's tests. The successful
evidence replay reads the preserved closure rows rather than rerunning the
four-minute build/test workflow; the original closure evidence in
`goals-amd/autonomous/real-notdone/` remains the source for tests and commit.
