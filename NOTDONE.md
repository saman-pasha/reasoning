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
  model). Stage 4's live run (2.30.1) did the declarations and not the
  reader (the item below); stages 5 and 6 are open.
- **The reader's part of postfix operators** (2.30.1, STATUS.md): more
  than one reply of the model holds -- an attempt cut at 64 000 tokens,
  two that thought to the limit with no text. What could do it: finer
  parts, the notes' four sub-bullets of the reader each an attempt with
  its own goals (an operator after an operand; an infix operator that is
  also postfix; a prefix operator before a postfix one; errors and
  positions); or the reader's place shown as a smaller window. The write
  part has no places: the notes' writer bullet names no code, so the
  plan must find the writer's functions another way. The regression stage
  3 found in db360be's `thread_create/2` is fixed on Cocolog's branch
  (8df0ac1, 3.82.4; STATUS.md, 2.29.1). Found for Cocolog: no
  `normalize_space/2`; a thread that raised gives `thread_join/2` its
  ball as text (the branch's NOTDONE.md). Stage 3 takes the gap the oracle found in Cocolog:
  `term_string/3` and `read_term_from_atom/3` leave
  `subterm_positions(P)` unbound, where swipl binds it.
- **A claim whose reference is neither Prolog nor swipl** (2.27.0, from
  2.25.1's item, which stage 1 closed where the reference is swipl). A
  check is the agent's own reading of its reference, so where the
  reference is a C library or a standard and the reading is wrong, the
  check holds. What could answer it: a quotation of the reference's lines
  that the check's expected answer must come from.
