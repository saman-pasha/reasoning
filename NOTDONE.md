# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

- **The repository plan** (REPOSITORY-PLAN.md, 2026-12-14): from function
  synthesis to a repository change the reasoning plans, makes and checks
  itself, in seven stages (the oracle, the claim check with the oracle, the
  repository model, a NOT DONE item as a measured specification, the loop
  the reasoning owns, transformations for the kinds that recur, the
  independence test). The owner took the four decisions on 2026-12-14
  (postfix operators first). Stage 0, the oracle, is done (2.26.0),
  stage 1, the claim check's compare blocks (2.27.0), stage 2, the
  repository model (2.28.0), which covers about half of an engine
  change's files, and stage 3, a NOT DONE item as a measured
  specification (2.29.0), and stage 4's loop (2.30.0, proved with a stub
  model). Stage 4's four live runs (2.30.1, 2.30.3, and at 2.30.4 and
  2.30.5) did the declarations, the reader and most of the writer: 48 of
  the 51 goals (the item below); stages 5 and 6 are open.
- **The rest of postfix operators** (the fourth live run, STATUS.md,
  2.30.6): 3 of the 51 goals still differ at the best attempts
  (`loop/postfix1/23` and `25` in the clone): the writer's brackets round
  an atom that is only a postfix operator where it is an operand
  (`(ff)ff`, `(ff)+a`, `- (ff)`). Attempt 25 wrote the test and the
  brackets, built, and moved nothing. The regression stage 3 found in
  db360be's `thread_create/2` is fixed on Cocolog's branch (8df0ac1,
  3.82.4; STATUS.md, 2.29.1). Found for Cocolog: no `normalize_space/2`;
  a thread that raised gives `thread_join/2` its ball as text (the
  branch's NOTDONE.md). Stage 3 takes the gap the oracle found in
  Cocolog: `term_string/3` and `read_term_from_atom/3` leave
  `subterm_positions(P)` unbound, where swipl binds it.
- **Why a change did nothing** (2.30.6): the loop says which goals still
  differ, not why the code the model added did not change them. Attempt
  25's test of an operand answered 0 where swipl's brackets go, and the
  next prompt could only say the goals were the same. What could answer
  it: a probe build of the attempt's tree with Cicili's `--info`, the new
  function's arguments and answers written by an `info!` form the
  reasoning puts round its calls (CLAUDE.md, "Cicili's log levels"), and
  what it wrote for the goals that did not move given to the next prompt.
- **The loop does not weigh the cost** (2.30.3): it accepts on the goals
  and the cases, and the cost of a start and of a consult is measured and
  written down, not held to a limit. The second live run's tree costs a
  start +1.93 % and a consult +1.83 % (the third's best, +2.04 % and
  +1.95 %), where Cocolog's notes for the
  reader say to watch exactly that. What could answer it: a limit in the
  task's options, and the cost in the repair text when the tree passes
  it, with the functions whose instructions grew.
- **A claim whose reference is neither Prolog nor swipl** (2.27.0, from
  2.25.1's item, which stage 1 closed where the reference is swipl). A
  check is the agent's own reading of its reference, so where the
  reference is a C library or a standard and the reading is wrong, the
  check holds. What could answer it: a quotation of the reference's lines
  that the check's expected answer must come from.
