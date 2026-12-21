# Arm M: the last reply, whole

AND-parallelism now works through a new library, `library(andpar)`, which provides Ciao's `A & B`. The new test case, the tutorial lesson and the existing `async` case all pass when run alone; I haven't run the full suite or committed anything.

**How it behaves**
- `:- use_module(library(andpar))` makes `&` an operator (950 xfy) in the file that loads it.
- When `A & B` is called, it checks whether A and B share any unbound variable. If they don't, B runs as a green thread on another core while A runs where it stands. If they do, or the machine has one core, or too many tasks are already running, it is just `(A, B)` in order.
- The answers are the same as `(A, B)`, in the same order on backtracking. Where it differs:
  - **When B fails**, the whole conjunction fails at once instead of trying every other answer of A.
  - **Exceptions:** the error thrown is the one `(A, B)` would throw first. If A fails, B's error is never seen.
  - **A cut inside either side** stays inside that side.
- **Re-running B:** if B finished without leaving a choice point, it runs once however many answers A has. If it did leave one, it is run again in place to find its other answers.
- **Outside a green-thread world**, the outermost `&` starts one, which costs about 0.34 ms. Inside a world (under `async_run/1`, or nested inside another `&`), it adds tasks to that world.
- **Other predicates:**
  - `andpar_independent/2` is the independence check on its own.
  - `andpar_limit/1` reads or sets how many tasks can run at once. The default is twice the number of workers.

**Engine change (`lib/green.cicili`)**
A world used to be able to start only 1024 tasks in its whole life, so a recursive program that split at every level stopped running in parallel at its 1024th split. A task's slot can now be given back once its answer has been read, so the limit is 1024 tasks at the same time. Two private predicates support this: `'$async_release'/1` and `'$async_live'/1`, which counts running tasks and fails outside a world. Ids from `go/2` are never reused, because a program may still `await` them.

**Measured on this 4-core box**
- fib(31), splitting above 18: 0.67 s in order, 0.32–0.38 s with `&`.
- fib(29), splitting above 12 (about 3,000 tasks in one world): 0.39 s in order, 0.13–0.18 s with `&`.

**Limits** (written into `NOTDONE.md`)
- You write `&` yourself; the engine never finds independent goals on its own.
- You also decide where a split is worth a task, as in the lesson's `fib/2`, which splits only above 15.
- Independence is the strict kind: any shared variable means the two sides run in order.
- Finding a second answer of a side means running it again, so a goal with side effects repeats them.
- If A fails or throws, B's task can't be stopped; it keeps running until it ends or its world does.

**Files**
- New: `library/andpar.pl`, `tutorials/library/62-andpar.pl` (the lesson), `test/andpar.pl` (21 checks).
- Changed:
  - Engine and version: `lib/green.cicili`, and `cocolog.cicili` for the version bump to **3.93.0** (a minor version, as this adds a new feature).
  - Test runner and linter: `test/run.pl` lists the new case, and `tools/cocolint/index.pl` has a row routing to the library.
  - Docs: `CLAUDE.md`, `NOTDONE.md`, `STATUS.md`, `library/async/README.md`.

Linting the new files is clean, and the dialect card and index checks pass. The full suite (`make test`) has not been run — say if you want it. Nothing is committed or pushed.
