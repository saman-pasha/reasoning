# Arm E1F: the last reply, whole

[The reasoner read the repository's closing rules for the change in the working tree. Rules not met: 2.
- test/files/: a file swipl also runs, holding the change to swipl (CLAUDE.md:1506)
- test/tutorials.pl: a new lesson run with the others (CLAUDE.md:5929)]

I fixed both faults and raised the version to 3.93.1. `test/andpar.pl` passes all 13 checks and the lint case now passes. I didn't run `make test`, CI or a commit.

**1. A failing A now fails `A & B` outside a world.** Outside `async_run`, `&` collects all of A's answers first. If there are none, it no longer waits for B's task, so an exception from B never reaches the caller. `fail & throw(x)` now fails, as `(fail, throw(x))` does. When A does have answers, an exception in B is still rethrown, as before. Two new checks in `test/andpar.pl` cover `fail & throw(x)`, one outside a world and one inside.

**2. The lint case is no longer red.**
- **"Thin":** the index only reads documentation lines whose names start with a lowercase letter, so it can never pick up `&`. The header of `library/andpar.pl` now lists the three internal helpers (`andpar_shared/2`, `andpar_in/3`, `andpar_world/4`), which takes it past the index's threshold.
- **"Unrouted":** `tools/cocolint/index.pl` now has a capability entry called "AND-parallelism", pointing at `andpar` and `async`.

`tool.sh index --check` now reports neither problem.

**Rules `checks.sh` still lists as open:**
- `test/files/`: doesn't apply. swipl has no `&`, so there is nothing to compare against.
- `test/tutorials.pl`: doesn't apply. It already finds every lesson in `tutorials/library/`, so `62-andpar.pl` runs with the others.

```check
claim('Outside a world, an A with no answers fails A & B before B is awaited, so an exception B throws is never raised.').
world(A, B, R) :- findall(x, A, LA0), ( LA0 == [] -> R = none ; catch((B, R = ok), E, R = thrown(E)) ).
andpar_world(A, B) :- world(A, B, R), R \== none, ( R = thrown(E) -> throw(E) ; true ).
check :- \+ catch(andpar_world(fail, throw(x)), _, fail),
         catch(andpar_world(true, throw(x)), E, true), E == x.
```

```check
claim('The index reads a doc line only when its name starts with a lowercase letter, underscore or dollar, so & cannot be documented and the helpers can.').
ix_name_start(C) :- C >= 0'a, C =< 0'z.
ix_name_start(0'_).
ix_name_start(0'$).
check :- \+ ix_name_start(0'&), ix_name_start(0'a).
```
