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
  (postfix operators first). Stage 0, the oracle, is done (2.26.0);
  stages 1 to 6 are open. Stage 1 closes the item below. Stage 3 takes
  the gap the oracle found in Cocolog: `term_string/3` and
  `read_term_from_atom/3` leave `subterm_positions(P)` unbound, where
  swipl binds it.
- **A claim whose truth is in a reference that is not Prolog** (2.25.1,
  coding/endpoint/README.md, "The same session resumed, with the claim
  check"). The claim check runs the checks the backend writes, and a
  check is the agent's own reading of the reference written as Prolog.
  In the run, the reference was swipl's C (`pl-option.c`), the agent's
  reading of it was wrong in twelve places, and its five checks held. A
  check can only find a fault where its expected answer comes from
  somewhere other than the agent's belief: the reference system run on
  the same goal (swipl, where it is installed), or a quotation of the
  reference's lines that the check's expected answer must come from. The
  item is to choose one and make the claim check ask for it.
