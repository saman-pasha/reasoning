# Real Cocolog repository patch evidence (bounded slice)

This is a read-only test-field run against a temporary clone of Cocolog at base
commit `b323c42`; neither `/root/work/cocolog` nor any remote repository was
modified or pushed. The reasoning loop (`coding/repo/loop.pl`) selected the
missing `normalize_space/2` system predicate from the repository's general
acceptance target, wrote the implementation from swipl's own C source with
`knowledge(facts)`, and produced a 548-line patch with **0 model calls**.

Artifacts:

- `normalize_space.patch` — 5 files, 604 insertions:
  `lib/builtins-db.cicili`, `lib/builtins.cicili`, `lib/solve.cicili`,
  `library/flow/modes.pl`, `test/files/normalize_space_2.pl`
- `loop.log` — loop steps `[chosen,worktree,based,specified,charter,planned,written,wbs,plans,patched(1)]`
  with `model(0,0,0)`
- `build-tail.log` — patched Cocolog 3.82.1 built successfully with Cicili/ZiguratIP
- `test.log` — `cocolog -q -s test/files.pl -- normalize_space_2` →
  `ok normalize_space_2: agrees with SWI` / `GREEN: 0 failure(s)`

## Honest boundary

At commit `b323c42`, `normalize_space/2` was a general-acceptance target rather
than an open bullet of `NOTDONE.md`; the run therefore proves a real external
repository patch built and independently compared with SWI-Prolog 9.0.4, not
Goal B's full "open NOTDONE item + full repository gate" acceptance. The
patched repository's broad `files` suite has unrelated pre-existing red cases
(161 green / 26 red), while the task's generated differential test is green.
Cicilang is a separate GitHub repository and was untouched.
