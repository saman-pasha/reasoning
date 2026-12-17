# Repository plan

Written 2026-12-14, at reasoning 2.25.1. The owner asked for a plan from a
review of the run on a real repository (coding/endpoint/README.md, "A task
in a real repository" and "The same session resumed, with the claim
check"). The review's point: the reasoning stops helping where a task
names no function. It must move from function synthesis to a change of a
repository that it plans, makes and verifies itself.

This file gives the facts the plan starts from, what the review gets right
and what it misses, the measure, the stages, and the decisions that are
the owner's. Change it as the work moves.

## The facts (checked on 2026-12-14)

- **Method B helps only a task that names its functions.**
  `coding/endpoint/derive_note.pl` reads signatures such as
  `count_primes(n: int) -> int: ...` from the first user turn. "Do one item
  from the not done list" has none, so both runs on Cocolog derived nothing
  (`"derived":0` in every trace record).
- **The endpoint is not an agent loop.** OpenCode owns the files, the
  shell, the session and the decisions (coding/endpoint/README.md).
- **The program IR is functions.** `coding/ir/program.pl` has functions,
  expressions, loops, strings and lists. It has no module, file, table,
  effect, resource or error construction.
- **`coding/cocolog/codegen.pl` asks a model for a whole program** and for
  repairs. It is the conventional loop, not the one this plan wants.
- **The claim check (2.25.0) checks the agent's belief against itself.**
  In the second run the agent wrote five checks of its own reading of
  swipl's C. All five held. A review against swipl 9.0.4's source found
  twelve differences (NOTDONE.md has the open item).
- **The model agent did both tasks, and both had faults that a review
  found.** `thread_initialization/1` took every answer of a goal;
  `thread_create/3` read its options in twelve ways that are not swipl's.
  The corrected tasks are commits `1c4418c` and `db360be` on Cocolog's
  branch `reasoning-coding-test`.

## What the review gets right

- The bottleneck is not the formula search. It is that a repository task
  is not yet a thing the reasoning can represent, plan or check.
- Truth must come from evidence that is not the model's: the reference
  system run on the same goal, the reference's source with its place, and
  tests that both systems run.
- The reasoning must own the loop: what to read, what to change, what to
  run, when to repair, when to stop. The model answers questions.
- The last test is independence: after the knowledge stage, cut the model
  off, and the reasoning must still finish the task.

## What the review misses, and what this plan changes

1. **The oracle is cheap.** Cocolog's reference is swipl 9.0.4, and Ubuntu
   24.04's `swi-prolog-nox` is 9.0.4 (`apt-cache policy` says
   `9.0.4+dfsg-3.1ubuntu4`). It is not installed on the box now. Cocolog's
   own suite already holds 186 files of `test/files/` to it.
2. **The first task's specification is already written.** Cocolog's
   NOTDONE.md has "Postfix operators: notes from the paused work": three
   tables of swipl's answers (op/3 and current_op/3, reading, writing),
   swipl's source functions that explain them, and a plan of the places in
   Cocolog's code. The reasoning's job is to make these tables executable
   and to measure them, not to make them again with a model. The item was
   paused at the owner's word, so it needs the owner's go (below).
3. **Cocolog already says its change rules.** Its CLAUDE.md has rules of
   the form "a new X goes into Y" (15 in bold, more in the text: "A new C
   builtin wants a line in `library/flow/modes.pl`", "A new builtin gets
   its row"), and its derived tables have generators (`tools/autoload`,
   `tools/props`, `tools/det`, `tools/ctype`, `tools/dwim`). The
   repository model reads these. It does not find them from nothing.
4. **A model-free change of the reader is research, not a first stage.**
   Postfix operators change the hottest loop of Cocolog's reader, which its
   rules measure by instruction counts (`tools/flow/zero.sh`) because a
   small change there moved its registers before. The independence test
   comes first to the KINDS of change that recur. Cocolog's history shows
   which recur: of 1 074 commits on master, 47 touch
   `library/flow/modes.pl` (a new builtin) and 153 touch `test/files/` (a
   case held to swipl).
5. **One layer at a time.** The review's twenty new files and five IR
   layers become seven stages. Each stage is one reasoning release, with a
   stub test before any live run, and adds an IR only where a stage needs
   it.

## The measure

For each task the loop does, the store keeps:

- **Acceptance:** each goal of the task's acceptance set gives the same
  answer in Cocolog and in swipl (the oracle), and each goal of its
  regression set still does.
- **Rules:** each rule of the change's kind is met (the repository model).
- **Tests:** the narrow cases the repository model names are green. The
  full suite is never run without the owner's word (Cocolog's rule).
- **The deterministic share:** the lines of the committed diff that a
  writer of the reasoning made, over all its lines. This number must grow
  from stage to stage. It is the measure of "reasoning did the work".
- **The model's use:** calls and tokens, by step.
- **Resume:** a loop stopped at any step goes on from the store.

The end goal: one task of a covered kind finished with the model cut off
after the knowledge step (stage 6).

## The stages

### Stage 0: the oracle (2.26.0)

`coding/repo/oracle.pl`: `oracle_compare(+Prelude, +Goal, -Verdict)` runs
a goal, after a prelude of directives, in Cocolog and in swipl, each in a
child process of its own under `timeout`. Each prints one line in one form:
`answer(T)` with its variables numbered, `false`, `error(Formal)`, or
`syntax_error(Id)` (the context kept apart, as an option). Verdict is
`same(A)` or `differ(Cocolog, Swipl)`. A text goal (`a ff` read) is read by
`term_to_atom/2` in both systems. The harness refuses a swipl that is not
9.0.4, by name, as Cocolog's `files` case does.

- Environment: install `swi-prolog-nox` 9.0.4 (the owner's go, below).
- Acceptance: each row of the three postfix tables in Cocolog's NOTDONE.md
  is turned into a goal; swipl's answer is the table's (the notes are still
  true, and the harness reads them right); Cocolog's master differs on each
  (the gap, measured). No model call.

**Done at 2.26.0** (STATUS.md). What was built differs from the sketch
above in its forms: a goal's answer is `answers(Solutions, Output)` (the
first ten, and what it wrote), `error(Ball)`, `unread(Ball)`, `timeout` or
`ended(Exit)`, each compared as canonical text, and the goals of a batch
run in one child of each system. The acceptance held but for one
correction: of the notes' 77 goals Cocolog 3.82 answers 67 differently,
not every one (10 are the same: a `yfx`, `fy` or `fx` declaration, a
prefix or infix reading, a write with no postfix operator). The notes
omit `op(200, xf, '++')`; postfix.pl's prelude has it. The oracle's
first run also found that Cocolog's `term_string/3` and
`read_term_from_atom/3` leave `subterm_positions(P)` unbound, where
swipl binds it: an item for stage 3.

### Stage 1: the claim check asks the oracle (2.27.0)

A second block kind beside ```` ```check ````: ```` ```compare ```` holds a
prelude and goals, and gives no expected answer. The endpoint runs each
goal through the oracle; a difference is a finding. The prompt asks for
`compare` blocks wherever a claim is about swipl, and keeps `check` blocks
for a claim with no reference. This closes the open item in NOTDONE.md.

- Acceptance: the agent's `thread_create/3` version, rebuilt from the
  session's record as a fixture, is given hand-written `compare` blocks by
  a stub backend; the findings name the twelve differences. The same blocks
  over `db360be` find none. No live run is needed.

**Done at 2.27.0** (STATUS.md, coding/endpoint/README.md "The
comparison"). The comparison is on where `CODING_ENDPOINT_COMPARE` names
the repository's build and swipl 9.0.4 is there. The fixture is the
agent's `thread.cicili` from its session's last snapshot, as a patch over
db360be, built by `tools/repo/thread_fixture.sh`. The review's list has
14 points, not twelve; 22 goals cover them, and over the agent's version
21 differ, 13 points found. The 14th, an Id bound to freed memory, is a
race no goal reached. Over db360be none differs. The fixture's blocks
run through the claim check's runner; the stub backend runs a block of
its own (a goal Cocolog answers otherwise by design), which proves the
pass. A claim whose reference is neither Prolog nor swipl (a C library,
a standard) still rests on the agent's reading.

### Stage 2: the repository model (2.28.0)

`coding/repo/discover.pl` reads Cocolog at a commit, with no model:

- files and their kinds: `lib/*.cicili` (and which file each `impl-`
  piece belongs to), `modules/*/`, `library/*.pl`, `tutorials/`,
  `test/*.pl` with the case names from `test/run.pl`'s `pl_names/1`,
  `test/files/`, the documents;
- definitions: Cicili `(func NAME`, the macro tables (`*builtins*`,
  `*error-contexts*`, `*functor-names*`, a module's predicate table),
  Prolog clause heads;
- the generators and what they write;
- the rules, written by hand as facts from CLAUDE.md, each with its line
  as evidence: `rule(Kind, obligation(Where, What), evidence(File, Line))`.

The model is kept in the endpoint's embedded store, keyed by the commit.

- Acceptance: for `1c4418c`, `db360be` and twenty master commits of known
  kinds, the files a change kind predicts cover the files the diff
  touched; each file missed or predicted in vain is listed.

**Done at 2.28.0** (STATUS.md has the table). The model is read with git
at a commit and kept in the store by `repo_model/2`. Of the 198 files the
22 commits touched, the prediction covers 102 and names 15 in vain:
notes and the tutorial wholly, the two branch tasks but for the engine's
side of a new module predicate, engine changes about half. The acceptance
as written ("cover") is not met for engine changes; the numbers are the
measure stage 4 starts from.

### Stage 3: a NOT DONE item as a measured specification (2.29.0)

`coding/repo/notdone.pl` reads NOTDONE.md with no model: each item's bold
title, its release in brackets, its code spans, and the notes section and
tables it points to. From them it makes goals. The model may propose more
goals (edge cases) as TEXT; their answers come from the oracle, never from
the model. The specification is facts:

```prolog
task(Item, Title, Release).
goal(Item, Id, Prelude, GoalText).
current(Item, Id, CocologAnswer).     % run at the commit
required(Item, Id, SwiplAnswer).      % run by the oracle
evidence(Item, Id, notes(File, Line)).
```

The acceptance set is the goals that differ; the regression set is the
goals that are the same now.

- Acceptance: the postfix specification holds every table row with
  swipl's answer; `thread_initialization/1` and `thread_create/3` differ
  on master and are empty at `db360be` (the two commits close them).

**Done at 2.29.0** (STATUS.md). The specification is made from the
item's own text and its notes with no model; goals from elsewhere come
as text (`notdone_proposals/3`). The postfix notes give 11 declarations
and 89 goals, and swipl answers the fixture's rows as pinned but the two
`'++'` rows the notes declare nothing for. `thread_initialization/1` is
empty at db360be. `thread_create/3` is not: one goal, `thread_create/2`
of an unbound goal, was the same before the task and differs at db360be,
a regression the hand correction made, which the regression set found.

### Stage 4: the loop the reasoning owns (2.30.0, the first live task)

`coding/repo/loop.pl`, a state machine kept in the store, one row a step:
chosen, specified, planned, patched(N), built, tested, accepted,
documented, committed. Each step keeps its input and its output, so a
stopped loop goes on from its last row. OpenCode is not used. The loop
runs git, the build and the cases itself.

- **Plan:** the places to change, from the repository model, the change's
  kind and its rules (for postfix: the notes' plan names them).
- **Patch:** the model writes a patch to the named places, given the
  failing goals, the code of those places, the rules and Cocolog's Cicili
  notes. In this stage this one step stays the model's, by design, and the
  deterministic share says how much.
- **Build and test:** `make` (release, clang), the module builds, the
  narrow cases the model names, the new swipl-held case, the oracle's
  acceptance and regression sets, and the cost of a start and of a
  consult (Cocolog's rule for the reader).
- **Repair:** the goals that still differ and the build's errors go back
  to the patch step, with a limit of rounds; each attempt is a branch of
  its own, and an attempt given up is kept in the store with why.
- **Documents:** the STATUS.md, NOTDONE.md and COMPAT.md entries are
  written from the specification and the results by a writer; the version
  is bumped by Cocolog's rule.
- **Commit:** to `reasoning-coding-test`, with `[skip ci]`.

- Acceptance: the first task (the owner's choice, below) is done: its
  acceptance set the same as swipl's, its regression set unchanged, the
  narrow cases green, the rules met, the cost of a start and a consult
  measured; and a run stopped in the middle goes on from the store.

**The machinery is done at 2.30.0** (STATUS.md): coding/repo/loop.pl,
proved on a task with a known answer and a stub for the model, stopped
in one process and finished from the store in another. **The live run
(2.30.1) did not meet the acceptance**: 9 attempts, 9 calls; the
declarations part done (9 of the 51 goals answer as swipl's, nothing
moved, the cost of a start +0.03 %), the reader's part not -- more than
one reply of the model holds. Eight faults of the loop it found are
fixed. **The second live run (2.30.3)**, an attempt each for the reader's
sub-parts: 4 calls more; 26 of the 51 goals answer as swipl's (the
declarations, a postfix operator after an operand, 4 of the errors),
nothing moved, the cost of a start +1.93 %. It stopped where the model
sent one edit with a bracket too many five times; four faults of the loop
it found are fixed. **The third live run (at 2.30.4)**, a part that does
not move giving way: 8 calls more; 48 of the 51 goals answer as swipl's
(the reader done, the writer all but its brackets round an atom that is
only a postfix operator), nothing moved, the cost of a start +2.04 %.
No edit was refused; two builds stopped at a function the model named
that Cocolog has not got. **The fourth live run (at 2.30.5)**, which
refuses such an edit before the build: 2 calls more; the same 48 of 51.
One attempt built and moved nothing; in the other, the edits that called
a function a refused edit defined were applied, a fault fixed in 2.30.6.
**The fifth live run (at 2.30.7)**, with the probe: 2 calls more; the
same 48 of 51. The probe said why attempt 25 did nothing (the operand's
name taken wrongly); the model's next edits called functions Cocolog has
not got or syntax.cicili cannot call, one of them offered by a refusal,
a fault fixed in 2.30.8. **The sixth live run (at 2.30.9)**, with each
declaration's comment and a brief of what the file can call: 2 calls
more; **accepted**, all 51 goals as swipl's, nothing moved, the cases
green; the loop committed and pushed it to `reasoning-coding-test`
(`3ecd9c6`, Cocolog 3.83.0). **Stage 4's acceptance is met.** In all:
30 attempts, 27 calls answered by the model, 1 143 403 tokens; the
deterministic share of the commit's lines 58.2 %; the cost of a start
+2.04 %, not weighed (NOTDONE.md). What stays open is in NOTDONE.md.

### Stage 5: transformations for the kinds that recur (2.31.0 and after)

From Cocolog's history (the commits and STATUS.md's entries), the
recurring kinds: a new engine builtin, a new predicate of a loadable
module, a new case held to swipl, an error-context row, a has_type clause,
an option list. Each kind is a transformation with preconditions (the
repository model), obligations (the rules) and WRITERS for the parts that
are rows, tables, test sections and document entries. An implementation
IR is added only for what a kind needs. The first one is the option list:
swipl's `PL_option_t` tables are declarative C (`{ ATOM_alias, OPT_ATOM }`,
...), read with no model, and a writer makes the Cicili option reader from
them, as `pl-option.c` reads options. That is the part the agent got wrong
in twelve ways.

- Acceptance: `thread_create/3` done again from master by the kind "a
  module predicate with an option list": the option reader, the rows, the
  test section (from the oracle) and the documents come from writers; the
  model writes at most the thread's start. The deterministic share is
  measured and kept.

**The tables and the reader are done at 2.31.0** (STATUS.md):
`coding/repo/options.pl` reads swipl 9.0.4's `PL_option_t` tables and
the `PL_scan_options()` calls (six of each in pl-thread.c, paired), and
writes the Cicili reader from a table; put in place of 8df0ac1's
hand-written reader, it answers thread_create/3's 24 goals as swipl does.
**The kind is in the loop at 2.31.1**: `coding/repo/kinds.pl`, a step
`written` that applies the writers (the reader, the module's row, the
error-context row) before the first attempt and tells the model what they
wrote; a stub run of thread_create/3 from 1c4418c is accepted in one
attempt, the writers' share of its commit 58 %. **The first live
acceptance run (2.31.2) was not accepted**: six calls, no attempt built,
as the model wrote C in each reply (`(&`, `NULL`, C in `(code "...")`, a
`let` value with no `. #'`). 2.31.2 refuses such an edit before a build
and the system prompt says the forms; 2.31.3 adds Cicili's own guide for
agents (its SKILL.md's sections on the language) and the written reader
whole. **The second run (2.31.4) built at attempt 2**, 17 of 24 goals;
2.31.4 adds two writers (the autoload row, an SDK raiser the specification
needs), shows an attempt the functions the last one added, and refuses a
name defined twice. The third run (2.31.5) built nothing: a call of
th_create before its definition, with no `(decl)`; 2.31.5 refuses that
before a build. **The owner stopped the edit-block path on 2026-12-16**:
the model writes no code; the next section is the path.

### Stage 5, the general path: the reasoning writes all the code (2026-12-16)

**The owner's decision** (2026-12-16): "The model is only for knowledge
base not for coding and reasoning itself should write all the code in any
language if needed", and "it should be general solution which lets
reasoning code them not only specific for thread_create".

**Why.** In the three live runs of stage 5 (2.31.2 to 2.31.5, about
620,000 tokens), every failure was code the model wrote: Cicili forms,
where a function stands, a declaration, a SEARCH anchor. None was a fault
of knowledge. A check of the model's code catches each fault, but each
catch costs a call, and the next run finds another fault. So the model
writes no code. The reasoning writes every line through one IR and its
writers, and the model answers only questions of fact.

**The parts, none of them for one predicate:**

1. **Knowledge is facts, in one fact language** (the fact sheets of
   method B, made wider). There are four sources, asked in this order:
   - the oracle (stage 0, stage 3): a goal and swipl's answer;
   - the reference source, read by a reader (part 3): swipl's C and its
     Prolog, with no model;
   - the repository model (stage 2): where code goes, the tables a new
     name is registered in, the build, the API a file can call (its
     declarations and their comments);
   - the model, only for a fact that none of the three gives: what a C
     helper of the reference does, what an API function of the target
     does. The answer is read as facts, never as code. Each fact is
     checked before it is used: by the oracle, by a probe (a small
     program built and run), or against the reference source. A fact
     that fails is asked again once, then the task stops and names it.
2. **One IR, the Program IR of coding/ir/program.pl, made wide enough for
   systems code**: a term handle and the operations on terms (dereference,
   the type tests, unify, construct, arg, functor, a list walked), errors
   (raise an ISO formal), host state (a table of names or numbers: find,
   add, remove) and host calls (a function the repository has, typed by
   its declaration). The reference interpreter gets a model of terms, so
   an IR program runs and is checked against the oracle's goals before
   any target is built, as program_call/4 is now.
3. **Readers, from a source language into the IR**: the subset of C that
   swipl's foreign predicates are written in (PRED_IMPL and foreign
   functions; declarations, if, return, calls, assignments, loops,
   switch; each PL_* call through its API facts), and Prolog clauses (a
   library predicate of swipl's). A construct the reader cannot read is a
   fact question (part 1), never a guess.
4. **Writers, from the IR into each target**: Cocolog's Prolog, Python
   and C (there now), and Cicili, over Cocolog's module SDK and in its
   engine (lib/). A writer takes the target's API facts (which SDK call is
   which IR operation) and the target's forms. Every rule the live runs
   taught is a property of the writer, not a check of a model's text: a
   local made with `. #'`, `(decl)` before a first use, `nil`, `aof`, no
   C in `(code ...)`, each name defined once, the function after what it
   calls.
5. **The kinds become compositions of writers**: "a new predicate of
   module M" is its function (from the IR), its row, its autoload row,
   its error-context row, its test file and its documents; "an option
   list" is the option reader, made from the IR as the rest is; a missing
   SDK piece (a raiser, a table) is IR and a writer.
6. **The loop writes and repairs the IR, not the files**: specify, plan,
   knowledge (read, then ask facts), the IR, the IR run against the
   oracle's goals, the code written, built, tested by the oracle. Where a
   goal still differs, the reasoning finds the part of the IR that
   answers it (method B's probe), asks a fact question about that part,
   or searches a repair of the IR (derive.pl's search). The edit blocks
   stay only for a kind that has no writer yet.

**The steps, each measured:**

- **5e. The IR for systems code** (coding/ir): terms, errors, tables,
  host calls; the reference interpreter's model of terms; tests that the
  IR's meaning is fixed once. **Done at 2.32.0** (STATUS.md): a type
  `term`, predicates (`pred`), ISO errors (`throw`), tables and host
  calls, checked and run by the reference; coding/programs/predicates.pl
  holds 22 cases of the shapes a foreign predicate has.
- **5f. The Cicili writer** from the IR, over the SDK map read from
  lib/sdk.cicili's declarations. Proof: the option reader of 2.31.0, made
  again as IR and written by this writer, answers the 24 goals as the
  text writer's does. **Done at 2.33.0** (STATUS.md): coding/compiler/
  cicili.pl, the reader made by coding/repo/option_ir.pl; it builds in
  8df0ac1's module at the first build and answers the 24 goals; the
  kind writes its reader by this path.
- **5g. The C reader** of swipl's foreign predicates, with the API facts
  of the PL_* calls they use: first pl_thread_create(), then the foreign
  predicates of the acceptance set. **Done at 2.34.0** (STATUS.md):
  coding/repo/c_reader.pl reads 223 of pl-thread.c's 228 definitions
  whole; coding/repo/swipl_ir.pl makes pl_thread_create()'s guards,
  option scan and raises the IR's by the API facts (swipl_api/2) and
  names the 44 parts it leaves open -- the fact questions of 5h.
  Since 2.37.0 the C is read by cicilang where it is built
  (coding/repo/c_facts.pl: the file made facts, a definition c_reader's
  tree), c_reader.pl the fall-back.
- **5h. The loop without code from the model**: for a kind with writers,
  the patched step is facts, IR, code; the model is asked only in the
  knowledge step. In two parts:
  - **5h1. The facts close the open parts. Done at 2.35.0** (STATUS.md):
    swipl_ir.pl's facts(Fs), seven meanings of a name of swipl's (none,
    value, sibling, call, state, helper, gap); swipl_program/4 makes the
    predicate a program of the IR whole; the reference answers the
    acceptance set's calls of thread_create/3 as swipl's, but where a
    fact says a gap.
  - **5h2. The knowledge step and the code. Done at 2.36.0**
    (STATUS.md): the questions from the keys a translation lacks, the
    model's answer read as facts alone (every other line dropped and
    counted), the program written by the Cicili writer and put in the
    module by the kind; the loop's patched step with knowledge(facts) is
    this. The stub run: the module builds at the first attempt, 23 of the
    24 goals answer as swipl, the 24th is the gap the facts name; four
    calls, no line of the change the model's.
  - **5h3. The live run** of 5h2, the model the knowledge base, measured
    as the stub run is: the calls, the tokens, the facts asked and
    refused, the goals. **Run at 2.37.0 and 2.38.0** (STATUS.md): five
    tries; the fifth built at its first attempt, 13 of the 23 goals as
    swipl, none moved, and gave up at its six calls. What the tries
    taught is the reasoning's in 2.38.0: each key asked with its roles,
    a fact that fits none refused, a bare key read by its text; and at
    2.39.0 facts that do not agree with each other found before the
    build. The sixth try built at its first attempt with one question,
    19 of the 23 goals as swipl (the stub's facts give 22). Open: the
    aliases, and a fact given again after it was refused (NOTDONE.md).
- **Acceptance, general**: a set of predicates from COMPAT.md's list of
  swipl's system predicates that Cocolog does not define, across its
  groups -- at least one of text, one with options (thread_create/3),
  one with state, and one library predicate written in Prolog -- each
  done from master with no line of code from the model. The fact
  questions asked, their tokens and the reasoning's share are measured
  for each. Then stage 6, as written below, is this loop with the model
  cut off.
  In steps, each a release:
  - **GA1. The set and what the reasoning lacks. Done at 2.40.0**
    (STATUS.md): beside thread_create/3 (options), normalize_space/2
    (text), char_conversion/2 with current_char_conversion/2 (state) and
    library(option)'s option/2,3, select_option/3,4 and merge_options/3
    (a library written in Prolog) -- each missing on master (3.82.1, 338
    of swipl's 662 system predicates are) and no item of NOTDONE.md, so
    a specification takes a predicate's indicator (notdone.pl): its
    probe and the goals of coding/repo/fixtures/*.md, 15, 10 and 10,
    their answers swipl's. Translated with no fact, swipl's C names what
    the reasoning lacks: an output to the sink an argument names
    (setupOutputRedirect) and loops over characters (normalize_space/2);
    PL_get_char and a C array as the module's state (char_conversion/2);
    a nondeterministic foreign predicate (current_char_conversion/2); and
    no kind takes a library written in Prolog.
  - **GA2. The library kind** (library(option)): the reasoning carries a
    swipl library written in Prolog as Cocolog carries the others, by the
    repository's own rules (lib/swipl, the autoload tables, the lists of
    tools/det and tools/props run again under the reference swipl).
    **Done at 2.41.0** (STATUS.md): coding/repo/library_kind.pl, eight
    parts; the library's callees the target lacks asked as facts (none,
    a truth, a call of the target's, a gap) and made clauses of the
    builtins' Prolog half; from master, with the stub's facts, the 10
    goals of library(option) as swipl's.
  - **GA3. State** (the two conversions): API facts for PL_get_char and
    PL_unify_char; a C array the module's state, its first entries the
    loop of its initialiser; a nondeterministic foreign predicate (its
    first call and its redo over a counted context) as an enumeration of
    the IR's. **Done at 2.42.0** (STATUS.md): c_reader.pl's file-scope
    state, the setup's function run by the IR's reference for the first
    entries, loops, the two API facts as IR functions, swipl_system/4
    (one program for predicates of one state; a nondeterministic one its
    first call, its redo and three clauses of the target's Prolog), and
    system_kind.pl (the builtins module's program, rows, clauses and mode
    line); from master, with no model asked, the 10 goals as swipl's.
  - **The tiers** (2.43.0, the owner's question): the loop reads the
    target's tier 1 and tier 2 libraries from a commit (tiers.pl), sorts
    a library's missing callees by them and checks each kind's place.
  - **GA4. Text** (normalize_space/2). **Done at 2.45.0** (STATUS.md): text read
    (PL_get_text, a character at a time; swipl's white space) and the
    output to a sink (an atom, a string, codes, chars, codes with a tail)
    as API facts and forms of the IR; the file's own static functions
    translated where they are reached, a scalar handed by its place a
    record of one field; the Cocolog writer for systems code
    (predicates, terms, records), which writes the program as clauses of
    the builtins' Prolog half where the Cicili writer writes no string;
    from master, with no model asked, the 15 goals as swipl's.
  - **GA5. The live runs**, measured per predicate: the calls, the
    tokens, the facts asked and refused, the goals, the reasoning's
    share. **Done at 2.46.0** (STATUS.md has the table): option/2,
    char_conversion/2 and normalize_space/2 at the first attempt (1, 0
    and 0 calls, every goal as swipl's, the reasoning's share 100 %);
    thread_create/3 given up in three runs, 4 goals left at best; a
    fact of the wrong type now named and asked again with its reason.

**Kept from what is there**: the oracle, the specification, the
repository model, the loop's steps and its checks, the option tables'
reader, the kinds' writers of rows and tables, the Program IR, its
reference interpreter and its three writers, method B's facts, probe and
search.

### Stage 6: the independence test

An open task of a covered kind: from Cocolog's NOTDONE.md, or from
COMPAT.md's list of swipl's system predicates that Cocolog does not define
(434 at 3.82.1, in groups). The loop may ask the model only in the
knowledge step (stage 3's extra goals, questions about the reference).
Then the model is cut off (no key; the cache only replays). The loop must
finish: patch, build, tests, oracle, documents, commit. This is the
review's last criterion. Postfix operators are not expected to pass it.

**Done (2.49.0).** The task: library(random), which COMPAT.md's "Useful to
add" list names (item 1) and Cocolog did not carry, of the library kind.
Run A asked the model once, in the knowledge step (two facts:
`current_arithmetic_function/1` succeeds of every call, `existence_error/2`
is not reached), 4 443 prompt and 12 016 completion tokens, and was
accepted at its first attempt. Run B, the test, had no key (a dummy) and
every proxy variable set to an address where nothing listens, so a
request run A's cache did not hold could reach no host (curl through the
same variables: exit 7; without them the endpoint answers 401). Its one
request was answered from the cache, the cache unchanged after it; the
loop wrote, built, ran its eight cases green (library, lint, the test
file, the new lesson, the two files and the lesson the lint
acknowledgements touched, flowchart), 37 goals as swipl and none moved,
wrote the documents and committed `f4fbe4a` (3.84.0, `[skip ci]`) to
`reasoning-coding-test`, pushed. Every line of the change is the
reasoning's (share 887 lines, 100 %). What the task taught is 2.49.0's:
an export the target defines as clauses moves into the carried library,
the lesson a new library needs, the tree's lint kept clean, and a
library as an item with no predicate (STATUS.md).

## Decisions that are the owner's

**Taken on 2026-12-14** ("yes to all four"): postfix operators are the
first live task; swipl 9.0.4 is installed here and in the Default
environment's setup script; the loop commits to `reasoning-coding-test`
with `[skip ci]`; two live runs, each with a cap on calls.

1. **The first live task (stage 4).** Postfix operators have a written
   specification and a plan, and were paused at the owner's word on
   2026-11-26. If the pause stands, another item of NOTDONE.md goes first.
2. **swipl 9.0.4 on the box.** `apt-get install swi-prolog-nox` in this
   environment, and in the environment's setup script so that a new
   session has it.
3. **Where the loop commits.** This plan uses Cocolog's
   `reasoning-coding-test` branch, `[skip ci]`, as the two tasks so far.
4. **The model budget.** Stages 0 to 3 and 5 make no live run; their tests
   use stubs. Stage 4 makes one live run, stage 6 one. The API credit is
   limited, so each live run has a cap on calls (a setting), and its cache
   is kept so that a replay costs nothing.

## Rules that stay

- Cocolog's: narrow cases only, the full suite only at the owner's word,
  release builds with clang, no build output committed, a version bump in
  the same commit, `[skip ci]`.
- The reasoning's: a stub test for each stage, the live log and the cache,
  no key in any file, documents and versions as CLAUDE.md says.

## Not in this plan

- Dicts as a task: after a reader task has been done by the loop.
- A general implementation IR before a second kind needs it.
- Other repositories: Cocolog first, because its tests, its compatibility
  tables, its reference and its rules are what the loop checks against.
