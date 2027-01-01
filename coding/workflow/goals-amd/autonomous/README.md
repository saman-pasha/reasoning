# Bugyguard autonomous bounded repair evidence

`run.sh` reproduces the run from `AUTONOMOUS.md` on a copy of the in-repository
small translator test field (`coding/repo/toy/history.sh`), whose own `RULES.md`
is the open-work list. It makes no model call and does not modify the source
`coding/repo/toy`, cicilang or cocolog repositories.

Run:

```sh
sh coding/workflow/goals-amd/autonomous/run.sh [DIR]
```

DIR is made; unless given it is `coding/workflow/runs/autonomous-demo`, which git
ignores and which is not in this repository. One that is there is taken only
where it is empty or holds an earlier run of the script; of that run it replaces
`repo/`, `evidence/` and `rules_wide.pl`, and nothing else.
The binary is `COCOLOG`, else `../cocolog/cocolog` beside this repository, else
the `cocolog` on `PATH`. The commits in `repo` have no signature and run no hook,
whatever the user's git configuration says.

The script generates a widened knowledge file by removing the absent
`\+ [a_rival(T)]` guard from its four `same_rules.pl` forms, so the reasoning loop
must re-learn the rule condition by experiment. It invokes:

```sh
cocolog -s coding/workflow/bugyguard_autonomous.pl -- \
  --repo OUT/repo --out OUT/evidence --rounds 2 --jobs 4 \
  --review-secs 15 --rules-file OUT/rules_wide.pl
```

## Recorded result (2026-12-31, full versioned closure, one round)

The files of this run are in this repository's history, commit 1bb01351;
`evidence/` now holds the run of two rounds of the last section.

- pass: **true**
- model calls: **0**; implementation origin: reasoning rules
- selection: 2 open items, 4 programs, rules `[typedef, apart, tag_b]`
- faults: 4; mended: 4; lost: 0
- versioned step: **1.0.3**
- independent reference review: **green `r(81,115,0,0)`**
- rule checks: 3 green; old version `1.0.2` checks green 4; broken-copy
  checks green 3; gates `test/quick.sh` green and `test/run.sh` green 6/1
- repository test script `sh test/run.sh`: **passed**
- local commit: `0be6cd0952b7caa1a9c86854859888d62452bc21`
  (implementation, version/docs, RULES/HISTORY, tests)
- fallback rounds: **0**
- artifacts: `summary.json`, `rounds.jsonl`, `report.md`, `test.log`, `run.log`,
  `commit.txt`

The earlier interim run had used a fallback because the host lacked a complete
plain-C++ `clang++` standard-library setup; that was an environment failure, not
a loop failure. After fixing the host toolchain the loop completes its own
versioned `mend_step` closure with no fallback. Since 3.1.0 `autonomous.pl` has no
fallback any more: a repair that the loop refuses stays a tree in the output
directory.

## Repeated-task closure update (2026-12-31)

`run.sh` now requests 2 rounds and `autonomous.pl` records why-left reasons for
every remaining open item. Result: **2 sequential versioned steps in one run**
(`1.0.3`, `1.0.4`), model calls 0, fallback 0, both independent reference
reviews green, every rule/old/broken/gate check green, and `sh test/run.sh`
passed. Round 1 mended 4 of 4 faults, round 2 mended 4 of 5. Final commit
`0aca403a1631fb0d1795761164dc3a13d76bbc05`. The per-round
`left_rows` list records remaining programs and reasons (`form([tag])`,
`form([init])`, `clause`, etc.).

The code of 3.1.0 gives the same on another machine (2027-01-01): versions `1.0.3`
and `1.0.4`, 4 of 4 and 4 of 5 faults mended, no model call, every gate green. The
review of `1.0.3` is green with `r(79,113,0,0)`: how many programs it asks depends on
its time limit (`--review-secs 15`).
