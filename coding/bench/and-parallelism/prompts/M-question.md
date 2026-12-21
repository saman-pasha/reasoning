# Arm M's question, and the owner's answer

Arm M's agent stopped once, after 11 model calls, and asked this through
OpenCode's question tool (a form). The form stayed open 272 s; that wait
is not in arm M's time. Arms E and E1 asked nothing.

**AND-parallel surface** (several may be picked)

> AND-parallelism is listed as not done in NOTDONE.md. The green threads
> already run tasks in parallel, one worker per core, over a shared store,
> so a library built on them is the natural place. Which surface do you
> want? You can pick more than one.

1. **&/2 library (Recommended)** -- A new tier-2 library(andpar) with
   Ciao's `A & B` (op 950 xfy). It checks at run time that A and B share
   no unbound variable. If they don't, B runs as a green task while A runs
   in place; otherwise it falls back to plain (A, B). Answers come back in
   Prolog's order on backtracking, and a failing B cuts the whole
   conjunction. Includes a tutorial and a test.
2. **SWI concurrent_* too** -- Also SWI's concurrent/3,
   concurrent_maplist/2..4, concurrent_forall/2,3 and first_solution/3,
   built on green tasks so they can see consulted and asserted clauses.
3. **Engine-level auto** -- The engine itself spots independent conjuncts
   and runs them in parallel with no annotation. Much larger and riskier:
   it touches the step loop, the collector and the freeze.

**The owner's answer:** option 1 alone, `&/2 library (Recommended)`.

Arm E1 was then run with this option's text under the prompt
(prompts/E1.txt), so that the endpoint arm had what arm M had been told.
