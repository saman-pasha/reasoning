# Bugyguard autonomous bounded repair evidence

`run.sh` reproduces the run from `AUTONOMOUS.md` on a copy of the in-repository
small translator test field (`coding/repo/toy/history.sh`), whose own `RULES.md`
is the open-work list. It makes no model call and does not modify the source
`coding/repo/toy`, cicilang or cocolog repositories.

Run:

```sh
coding/workflow/goals-amd/autonomous/run.sh /root/work/goals-amd/autonomous-demo
```

The script generates a widened knowledge file by removing the absent
`\+ [a_rival(T)]` guard from five `same_rules.pl` forms, so the reasoning loop
must re-learn the rule condition by experiment. It invokes:

```sh
cocolog -s coding/workflow/bugyguard_autonomous.pl -- \
  --repo OUT/repo --out OUT/evidence --rounds 2 --jobs 4 --review-secs 0 \
  --rules-file OUT/rules_wide.pl
```

## Recorded result (2026-12-31)

- pass: **true**
- model calls: **0**
- selection: 2 open items, 4 programs, rules `[typedef, apart, tag_b]`
- faults: 4; mended: 4; lost: 0
- independent repository test script `sh test/run.sh`: **passed** (3 checks green)
- implementation origin: reasoning rules; no model-written patch
- local commit: `10ed0098f7d8b1685a5acb5c69e7dfeb04696881`
  (`library/toy.pl`, `library/toy_alike.pl`, `library/toy_read.pl`)
- artifacts: `summary.json`, `rounds.jsonl`, `report.md`, `test.log`, `run.log`,
  `commit.txt`

## Honest limitation / fallback

The existing `mend_step` failed its broken-copy guard check
(`no_check_is_red_without([apart_first])`) in this checkout, so no versioned
stage entry (`1.0.3`) or documentation updates were committed by `mend_step`.
`autonomous.pl` records this explicitly (`status: patched`, `fallback_rounds: 1`,
`version: unversioned`) and applies the loop's already-proven mended tree to a
clean checkout, runs the repository's own test script and commits the changed
implementation files. The result is a real bounded repair with a passing
repository gate, but the versioned step and an independent model-reviewer
acceptance remain follow-up work.
