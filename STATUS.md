# Status

Written 2026-11-23, at reasoning 1.53.0, as "parking translate.pl"; the
first goal added at 1.55.0; `translate.pl` removed at 2.0.0.

**The decision** (the owner, 2026-11-23): park `translate.pl`. Every use of it
moves to the typology template system (`typology.pl` and `templates/`).
**And then** (the owner, 2026-12-12): remove it, keep only the typology's
template-based translation, and be sure every way kept goes through the IR,
no language to language directly.

This file gives the current state, the desired state, the gaps between
them, and the steps. Change it as the work moves.

## 2.32.0: the IR for systems code (stage 5's general path, step 5e)

The owner's decision of 2026-12-16: the model is a knowledge base, and
the reasoning writes all the code, in any language, through one IR and
its writers, for any predicate (REPOSITORY-PLAN.md, stage 5's general
path). Step 5e makes the Program IR of coding/ir/program.pl wide enough
for code that lives in a Prolog system -- a foreign predicate, its
state, its calls of the system's own functions -- and holds it to the
reference, as every construct of the IR is held. Nothing in it is of one
predicate of one system.

- **A type `term`**: a Prolog term, a handle of the target's (a cell in
  Cocolog, a term_t in swipl's C).
- **A predicate**: `function(F, Ps, pred, Body)`, each path ending with
  `succeed`, `fail` or `throw(F)`. A call of one is a bool: true where it
  succeeded, its bindings kept; false where it failed, its bindings
  undone. `throw(F)` raises the ISO error error(F, Context), the context
  the target's own, as swipl's PL_error() and Cocolog's
  coco_m_*_error() make it.
- **Terms made and read**: t_atom, t_string, t_int, t_nil, t_cons, t_var,
  t_compound; t_is(Kind, T) for var, atom, integer, float, number,
  atomic, string, compound, callable, cons and nil; atom_text,
  int_value, functor_name, functor_arity, arg, head, tail; unify (a
  bool, no binding where it fails) and term_eq.
- **Tables**: `table(Tb, KT, VT)`, the module's state kept across calls
  (table_has, table_get, table_put, table_remove).
- **Host calls**: `host(H, PTs, T)`, a function the target system has,
  called by `host(H, Args)` and typed by its declaration.
- **The reference** runs it all: a term is a Prolog term, unify is
  Prolog's, a predicate's failure undoes its bindings by backtracking,
  tables are given and handed back (tables(T0), tables_out(T)), and each
  host function is a model given to the call (hosts([H-Goal])).
- **The check** says what systems code may not do: missing_end,
  return_in_pred, end_outside_pred, unknown_table, unknown_host,
  table_type, host_type, and a term read of no term.
- **The writers of values alone** (Cocolog's Prolog, Python, C) refuse a
  program of systems code, naming its parts (program_systems/2); the
  Cicili writer (step 5f) is the first to take it.

coding/programs/predicates.pl is the first program of systems code: a
term read (a list's first element; a list walked, an improper one
refused; a compound taken apart), a binding undone (unify then fail; a
predicate called from another), an option list read as swipl's are
(Name(Value), an unknown one passed by, one that is no compound
refused), a registry kept across calls (a name taken twice refused with
permission_error, then given back) and a host call after the checks a
creating predicate makes, in order (the goal callable, the id unbound,
the name not taken). Its 22 cases are held to the reference.

PROVED: test/program.pl GREEN (146 checks; 6 new: the program of
predicates passes the check; its 22 cases; a table given, changed and
handed back across calls; the check's seven new faults; each writer of
values alone refusing systems code, naming its parts; a program of
values with no systems part). test/derive.pl (193), test/infer.pl (93),
test/plan.pl (184), test/answer.pl, coding/test.pl and the tutorials 14,
15 and 16 GREEN: the IR's values are as they were. test/plan.pl found
the first cut's fault: it took any atom `term' for the type, so a value
program with a name `term' was refused as systems code; the type and the
constructs alone count now. Four arms, each red: a predicate's failure
not undoing its bindings; a predicate's call that keeps a failed callee's
bindings; no missing_end; the Python writer not refusing. cocolint clean.

## 2.31.5: the third live acceptance run of stage 5, and what it taught

The run at 2.31.4: thread_create/3 from master, the kind's writers first
(now with the autoload row and the SDK raiser), a cap of six model calls.
Six calls, 200,898 tokens; no attempt built; given up at its six rounds,
all 24 goals still different. Not accepted. Each reply put th_create3
after the written reader and before th_create, which it called:

| attempt | what happened |
|---|---|
| 1, 3, 5 | `(func th_create ((coco_engine * e) (size_t g)) (out int))` as a forward declaration, with no `(decl)`: a second definition, refused by 2.31.4's twice check -- whose words, "change the definition where it stands", were not the fault |
| 2 | refused: a `let` value with no `. #'`, and the same declaration |
| 4, 6 | no declaration at all: built, and Cicili stopped at `unknown symbol: th_create` |

And four of the six builds were of the written tree as it stood: attempts
1, 2, 3 and 5 applied no edit, each began from the written tree, and each
built it again (some five minutes a build), to the same failure.

What 2.31.5 changes, each before any build:

- **A `(func ...)` with no body is refused as a declaration without
  `(decl)`** (a form of `loop_form_fault/4`): "a declaration alone is
  `(decl) (func NAME (PARAMS) (out TYPE))`".
- **A call before its definition is refused** (`loop_order_fault/5`): in
  the file as the edit leaves it, a function of the file the REPLACE part
  calls whose first definition comes after the call, with no `(decl)`
  before it; the refusal gives the declaration to write, the definition's
  own header after `(decl)`. The code is read where it stands, its
  comments and strings made spaces (`loop_code_mask/2`), so an offset in
  it is an offset in the file.
- **An attempt that applied no edit takes the failure of the tree it
  began from** (`loop_build_reuse/5`): where an earlier attempt that
  applied none began from the same tree and its build failed, no build.

Replayed from the run's replies over the written tree: 1, 3 and 5 are
refused as declarations without `(decl)`, 2 as before, 4 and 6 for the
call of th_create before its definition, each saying `(decl) (func
th_create ((coco_engine * e) (size_t g)) (out int))`; the reply that
built in the second run (its attempt 2) is kept.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (117 checks; 3 new: a
`(func ...)` with no body refused and a declaration and a definition
kept; a call before its definition refused with the declaration to write,
one after it, one declared and one in a comment kept, in a file whose
head is a comment; an attempt with no edit from a failed tree takes the
failure, one with an edit is built). Four arms, each red: no body-less
form; no order check; no reuse; the order check over the code text with
its comments taken out. cocolint clean.

## 2.31.4: the second live acceptance run of stage 5, and what it taught

The run at 2.31.3: thread_create/3 from master (`b323c42`), the kind's
writers first, a cap of six model calls. With Cicili's guide and the
written reader in its prompt, the model's second attempt built, and 17
of the 24 goals answered as swipl's. Six calls, 197,789 tokens; given up
at its six rounds, seven goals still different. Not accepted, but the
first run of stage 5 with a build.

| attempt | what happened |
|---|---|
| 1 | refused by name: `coco_m_uninstantiation_error`, which master has not |
| 2 | **built**: 17 of 24 goals |
| 3 | refused: C in `(code "...")` |
| 4, 5, 6 | each defined `th_create3` again beside attempt 2's: Cicili stopped at `inner exists` |

What the run's record showed, each deterministic:

- **The model never saw its own function.** Attempt 3 on began from
  attempt 2's tree, but the places were the plan's and the kind's
  (`th_create`, twice), never what attempt 2 added. Each attempt wrote
  `th_create3` again.
- **The autoload row was missing.** Master's lib/autoload.cicili, which
  tools/autoload/tables.pl generates from the modules' sources, has no
  row for thread_create/3, so a first call of it in a fresh process was
  an unknown procedure: goal 1, and goals 19 to 24, which the oracle ran
  again each in a fresh process after goal 19 crashed.
- **The SDK had no raiser for `uninstantiation_error(Culprit)`.**
  db360be added one; at master the model had none, and attempt 2 called
  `coco_m_error_msg` with `nil`, which crashes. Run by hand with
  library(thread) loaded, attempt 2's function answered `alias(main)`,
  `inherit_from(nosuch)` and the unbound options as swipl's.

What 2.31.4 changes:

- **An attempt's places hold the functions the attempt it begins from
  added** (`loop_attempt_places/5`: the diff from the written tree, so
  not the writers' reader), each place once; and the kind's text says
  the function stands there, to be changed where it stands.
- **An edit that defines a name the file defines already is refused**
  before any build (`loop_twice_fault/5`): a function or a top variable
  the REPLACE part defines, which the file would hold more than once
  after the edit. A declaration alone is no definition. Replayed, it
  refuses attempts 4, 5 and 6 and keeps attempt 2.
- **Two more writers of the kind** (`kind_write/4`): the autoload row,
  by the repository's own generator run with the base's binary (on master
  it writes db360be's row, byte for byte); and an SDK raiser the
  specification needs and the SDK lacks -- for an answer
  `error(uninstantiation_error(_))`, `coco_m_uninstantiation_error(e,
  culprit)` declared and defined in lib/module.cicili after the
  permission error's, over the seam's `coco_m_raise`, and declared in
  lib/sdk.cicili.

**A proof by hand of what is left**: master's tree, 2.31.4's writers
(the reader, the three rows, the autoload row, the SDK raiser), and
attempt 2's function with its crashing call `(coco_m_error_msg e
"uninstantiation_error" nil nil id nil)` made `(coco_m_uninstantiation_error
e id)`: it builds, and the specification's file answers all 24 goals as
swipl 9.0.4 does, byte for byte. Not the loop's acceptance -- the
`thread` case, the costs and the documents are the loop's to run -- but
what was missing after attempt 2 was the writers' and one call the model
can now see.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (114 checks; 5 new: a
name defined twice refused, a definition changed where it stands or a
declaration defined kept; the raiser placed after the permission error's
and not again; the writers on master -- the autoload row db360be's by the
generator, the raiser, neither again; the model told its function
stands in the places; the stub run's next attempt shown the functions
its last attempt added and not the writers'). Five arms, each red: no
places from the last attempt; no twice check; no autoload writer; no
raiser writer; the kind's text silent on the function that stands.
cocolint clean.

## 2.31.3: the model is told Cicili, from Cicili's own guide

The owner's question after 2.31.2: does the model not need to know how
Cocolog's modules are written in Cicili? It did, and it was told little:
the four forms of 2.31.2, Cocolog's CLAUDE.md notes on Cicili (the traps,
not the language), the SDK's declarations and one function of the module
(`th_create`). It was not told the language, and it was not shown the
reader the reasoning wrote, only its struct and its signature.

- **Cicili's guide for agents in the system prompt** (`loop_cicili_skill/2`):
  the sections of the Cicili checkout's SKILL.md on the language -- the
  model, the reading rules, the clause index, functions and `let`, `lib/`
  as the declaration source with what the prelude loads, and `(code ...)`
  as the fire escape; not the build, the macros, C++ or the errors.
  332 lines, 14,688 characters, from the checkout the loop's `cicili(Dir)`
  names; nothing where there is none.
- **The written reader whole in the kind's text** (`kind_prompt/4`): the
  195 lines of Cicili over the same SDK, in the same module, which the
  model's function calls -- an example of a local, a call's value, a list
  walked, an atom's text and an error raised.
- **Each attempt's prompt is kept** beside its reply (`prompt-N.txt` in
  the keep directory), so what the model was told can be read after the
  run.

A prompt of the run grows by about 24,500 characters (some 6,500
tokens).

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (109 checks; 3 new: the
guide's sections kept and the others not, none where there is no
checkout; the reader whole in the kind's text; the stub run's first
prompt kept, with the guide, the reader and the notes). Three arms, each
red: no guide in the system prompt; the kind's text without the reader;
no prompt kept. cocolint clean.

## 2.31.2: the first live acceptance run of stage 5, and what it taught

The run: thread_create/3 from master (`b323c42`, Cocolog 3.82.1), the
kind "a module predicate with an option list", a cap of six model calls.
The specification is 24 goals that answer differently, none that
regresses. The writers wrote their three parts with no model: the option
reader (195 lines), the module's row and the error-context row. The model
was to write the predicate's C function. Six attempts, six calls, 220,326
tokens (each prompt 2.8 to 4.7 thousand tokens), and no attempt built:
given up at its six rounds, all 24 goals still different. Not accepted.

What the six replies were: C, not Cicili. Replayed through 2.31.2's
check (each reply from the run's cache), each of the six is refused
before a build:

| reply | what the check says | what the run did |
|---|---|---|
| 1 | `(& x)` | refused by name (`coco_get_arg`), then a build of the written tree |
| 2 | a bracket, a `let` value with no `. #'`, `(&`, `NULL` | refused for its brackets |
| 3 | a `let` value with no `. #'`, C in `(code "...")` | a build: `wrong type descriptor -4` |
| 4 | C in `(code "...")` | a build: `static declaration follows non-static` |
| 5 | `(&`, C in `(code "...")` | a build: `unknown symbol: &` |
| 6 | a bracket | refused for its brackets |

What 2.31.2 changes:

- **An edit of a Cicili file must be Cicili** (`loop_form_fault/4` in the
  apply chain, after the bracket check and before the name check). The
  code of the REPLACE part, its comments dropped and its strings emptied,
  is held to four forms: a local whose value a call makes is `(TYPE NAME
  . #'(f x))`; the address of x is `(aof x)`; a null pointer is `nil`;
  and in `modules/` no C in `(code "...")` (Cocolog's rule). An edit that
  breaks a form more often than its SEARCH part did is refused, so a
  module's own `(@define (code "..."))` is no fault of the edit. The
  repair text says each refusal under its own heading, with what Cicili
  writes instead.
- **The system prompt says the four forms** before "How Cicili is
  written", and that the reasoning refuses an edit that breaks them.
- **A name refused offers the names nearest it**: where no name the file
  calls or defines holds all the words of the refused name, the names
  that hold the most of them, the shortest first (`coco_get_arg` offers
  `coco_m_arg`). The refusal says "with its words".

Attempts 1, 2 and 6 applied nothing and still built the written tree
(the row names a function that is not there). That costs a build, not a
call; NOTDONE.md has it.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (106 checks; 4 new: the
forms, a comment and a string apart; a form the SEARCH part broke; an
edit refused through the apply chain and the repair heading; the names
nearest a refused one). Four arms, each one check red: no form check in
the chain; the code text read a line at a time (a string's `(let (` taken
for code); a form counted in the REPLACE part alone (a module's own
`(code "...")` refused); no fallback for the names. cocolint clean.

## 2.31.1: the kind in the loop, "a module predicate with an option list"

`coding/repo/kinds.pl` holds the kinds; the first,
`option_list(Name/Arity, Module, Prefix, Sources)`, writes three parts
with no model (`kind_write/3`):

- the option reader of 2.31.0, before the leading comment of the
  module's first function -- it calls the SDK alone, and Cicili wants a
  function defined before its first use; the first cut put it before the
  sibling's function (thread_create/2's), the start's helper above that
  called it, and the build stopped at `unknown symbol` (`kind_reader_insert/4`);
- the predicate's row in the module's predicate table, after its
  sibling's, in its spacing (`kind_row_insert/4`);
- where swipl's predicate is a system predicate (asked of swipl), its row
  of `*error-contexts*`, after the table's last row of a name sharing its
  first word, unless it is there (`kind_ectx_insert/3`).

The loop takes a task's `kind(K)` in a step of its own, `written`, after
`planned`: the writers on the base, committed as `loop/TASK/0`, which the
first attempt begins from. The prompt says what they wrote -- the parts,
the struct, the defaults, the reader's signature -- and what is left: the
predicate's C function, which the row names (`kind_prompt/4`); the
sibling's function is a place of the prompt (`kind_places/3`). The share
counts the writers' lines as the reasoning's, the model's being the
attempts' diff from `loop/TASK/0`; the commit message names the parts
(`kind_message/3`).

The stub run: thread_create/3 from 1c4418c (the tree before db360be),
its engine files db360be's so that the 3.82.4 binary serves and only the
module builds; the writers write the reader (195 lines) and the row; the
stub's reply is the rest of 8df0ac1's module, made as the diff from the
writers' tree to 8df0ac1's module with the written reader for its own
(`coding/repo/fixtures/kind_thread_stub.txt`: five edits, 181 lines in and
25 out -- th_known, th_create_common, the start, at_exit and the alias in
the job). One attempt: it builds, the 24 goals answer as swipl's, the
`thread` case and the file case are green, and the writers' share of the
commit is 58 % (282 lines against the model's 204).

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (102 checks; 4 new: the
error-context row placed once, and not again; the run's steps; the
measure and the share). One arm red: with no `written` step, the stub's
edits call a reader that is not there, and the loop gives up at its two
rounds. cocolint clean.

## 2.31.0: swipl's option tables read, and the option reader written (stage 5)

Stage 5 begins, at the owner's word: the kinds that recur, each a
transformation whose parts that are rows, tables and code a writer makes.
The first is "a module predicate with an option list". swipl reads a
predicate's options with PL_scan_options() (src/os/pl-option.c) over a
table that is declarative C, `static const PL_option_t
make_thread_options[] = { { ATOM_alias, OPT_ATOM }, ... }`, and
`coding/repo/options.pl` reads it with no model:

- **The tables and the calls** (`option_tables/2`, `option_calls/2`,
  `option_registrations/2`, `option_spec/3`): each table's entries (the
  option, its kind, OPT_INF); each `PL_scan_options(List, Flags, "type",
  Table, &v, ...)` call, its flags (OPT_ALL), the option type its errors
  name, and for each option the C variable it is read into and that
  variable's initializer in the function; the predicate the function is,
  from `FRG("thread_create", 3, pl_thread_create, ...)` or
  `PRED_IMPL("name", 2, f, ...)`. swipl's sources are fetched once, pinned
  to V9.0.4, the oracle's swipl (`swipl_source/2`). Over the whole of
  pl-thread.c: six tables, six calls, each paired.
- **The writer** (`option_reader/3`): the Cicili of a loadable module that
  reads the options as vscan_options() and get_optval() read them -- a
  struct with has_O and O for each option (an atom's text as O_name too),
  an init with the C defaults that are numbers (`debug` -1), the value
  readers of the kinds the table uses (bool as PL_get_bool_ex(), size as
  PL_get_size_ex() with OPT_INF's inf, int64, atom), and the walk:
  `Name(V)`, `Name = V`, a boolean's bare name, an unknown option passed
  by (OPT_ALL's domain_error(Type, E)), type_error(option, E),
  type_error(list, Tail), the cycle check at the 1001st element. A kind no
  SDK function raises the errors of (string, int, uint64, double, locale)
  refuses the table. Not swipl's: the iso flag, and a dict of options.

The proof: 8df0ac1's thread module, its hand-written `th_options` (3.82.3,
written by an agent and corrected by hand) taken out and the written
reader put in, the start's eight names changed to the written struct's,
builds, and answers the 24 goals of thread_create/3's specification as
swipl 9.0.4 does, as the hand-written reader did.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (98 checks; 9 new: the
fixture's two tables, thread_create/3's spec, a PRED_IMPL with OPT_INF,
the reader's parts, no reader of a kind not used, OPT_ALL, a kind
refused, and the A/B build held to swipl). Two arms red: OPT_INF not
read; an unknown option refused -- 2 of the goals then differ. cocolint
clean.

## The sixth live run: postfix operators accepted (reasoning stays 2.30.9)

At the owner's word, at 2.30.9: 2 calls more, from attempt 28's tree
(attempt 25's), with the probe, the comments and the brief. **Accepted**:
all 51 goals answer as swipl 9.0.4's, none of the 38 that did moved, and
every case is green (`files:op_reduce`, `files:prefix_write`,
`files:write_spacing`, `files:syntax_text` and the writer's own
`files:postfix`). The loop wrote the documents, set Cocolog's version to
3.83.0 (a minor: new syntax a program can use), and committed and pushed
`3ecd9c6` to Cocolog's `reasoning-coding-test`, `[skip ci]`: lib/syntax.cicili,
lib/builtins-db.cicili, test/files/postfix.pl, STATUS.md, NOTDONE.md (the
item and its notes out) and the version.

| attempt | part | edits | tokens (prompt + reply) | goals that differ |
|---|---|---|---|---|
| 29 | write | 5 applied, built | 15 357 + 14 825 | 3: the same 3 |
| 30 | write | 4 applied, built | 15 262 + 10 318 | 0 |

The prompt held what 2.30.9 adds -- `coco_arg`'s comment "The caller
derefs it", `coco_deref` in the brief -- and the probe of attempt 28's
tree (`<bad-atom>`). Attempt 29 tested the operand again without
`coco_deref` and moved nothing; attempt 30 called it, eight times, and the
three goals answered. No edit of the run was refused.

Checked after the push, outside the loop: cocolint over
test/files/postfix.pl, 0 HARD, 0 WARN; the dialect card's check, 33
cites anchored. The cost of the accepted tree: a start 37 396 125
instructions, +748 100 (+2.04 %) against the base, and a consult
43 264 071, +828 163 (+1.95 %); most of it attempt 10's. The loop does
not weigh it (NOTDONE.md).

Stage 4's acceptance is met: the first task's acceptance set the same as
swipl's, its regression set unchanged, the narrow cases green, the
rules met, the cost measured, and a run stopped in the middle went on
from the store (each of the six runs). The six runs: 30 attempts, 27 calls
the model answered and 3 replies from the cache (counted as calls before
2.30.3, so the commit message says 30), 1 143 403 tokens. The deterministic
share of the commit's lines: 321 of the reasoning's (the specification's
test file, the documents, the version) against 231 of the model's code,
58.2 %.

## 2.30.9: what the model is shown of the functions it may call

At the owner's question after the fifth live run: why could the model
not find `coco_m_is_atom`? It cannot look: it has no tools, and its
prompt gave the code of the place, 29 declaration lines of the functions
that code calls (no comment, no macro) and the same file's short
functions -- no brief of the repository's functions. It guessed
`coco_is_atom`; 2.30.5's refusal offered `coco_m_is_atom`, a function of
lib/module.cicili, which cocolog.cicili imports after lib/syntax.cicili
(line 240 against 223) and which takes a `coco_engine *`. And the cause
of `<bad-atom>` was in a comment the prompt never showed: above
`coco_arg`, "The caller derefs it". `coco_deref` was in no prompt of the
five runs. Three changes:

- **A declaration shown comes with its comment**: the `;;;` lines right
  above each definition the prompt gives, four at most
  (`loop_def_comments/3`).
- **A brief of what the place's file can call** (`loop_brief_text/3`):
  the `(decl)` declarations and the macros of the files a root imports
  before it, and of the file itself, a line each, 300 at most, the file
  first (`loop_visible_files/4`, `loop_imports/3`, `loop_file_brief/3`).
  For lib/syntax.cicili: six files, 18 950 characters, `coco_deref` and
  `coco-tag-is` among them, `coco_m_is_atom` not.
- **The name check refuses a name the edited file cannot call**, not only
  a name nothing has (`loop_name_fault/6`: "which lib/syntax.cicili
  cannot call: only files after it have it"); a name the reply defines
  counts only for its own file and the files that see it
  (`loop_defined_for/4`: an edit may repeat a definition's line it does
  not move).

Held to the runs' replies, each against the tree its attempt began from:
attempts 22, 24, 26, 27 and 28 are refused (27 for `coco_m_is_atom`), and
the seven that built (17 to 21, 23, 25) are not.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (89 checks; 4 new, on a
scratch repository whose root imports a.cicili and then b.cicili: a call
from the first into the second refused and the other way applied, the
refusal's words, the brief of each file, a definition with its comment).
Three arms red: no visibility, no comments, a brief of the file alone.
cocolint clean.

## 2.30.8: the fifth live run, and a refusal offers only names the file can call

At the owner's word, at 2.30.7: 2 calls more, from attempt 25's tree,
with the probe. **Not accepted**: the same 3 goals differ, and nothing
was committed to Cocolog.

| attempt | part | edits | tokens (prompt + reply) | goals that differ |
|---|---|---|---|---|
| 27 | write | 1 applied; the build failed | 9 262 + 11 733 | -- |
| 28 | write | 5 refused: each calls `coco_is_atom` | 9 007 + 19 027 | 3 |

The probe worked in the loop: before attempt 27, attempt 25's tree was
probed (`probe-25.txt`), and the prompt said what 2.30.7's entry says --
the new test answered 0 at each call, and `coco_op_postfix` was asked of
`<bad-atom>`. Attempt 27 wrote the test again, now through
`coco_m_is_atom`, and the build stopped at `unknown symbol:
coco_m_is_atom`: a function of lib/module.cicili, the modules' SDK, which
lib/syntax.cicili cannot call. The model took it from attempt 26's
refusal, which offered it as a name of the same words. Attempt 28 went
back to `coco_is_atom`, and the check refused all five edits.

**The fault, fixed**: a refusal offered any name of the tree with the
same words. Now it offers only names the edited file calls or defines,
read from the file where a name is refused (`loop_file_names/3`,
`loop_name_fault/6`); where there is none it says so. The check itself is
as it was.

The run spent 2 calls and 49 029 tokens; the five runs 25 calls and
1 087 641 tokens.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (85 checks; the refusal's
check now holds a second file's `coco_b_is_atom` out of the names
offered). One arm red: with every name of the tree offered, it is
offered first. cocolint clean.

## 2.30.7: the probe says what the added functions did

After the fourth live run, whose attempt 25 built and moved nothing. When
an attempt begins from a tree whose attempt built and moved none of its
part's goals, the loop first probes that tree (`loop_probe_make/3`, once,
kept as `probe-K.txt`): a worktree of its own at the attempt's branch;
each function the attempts added since the base (`loop_probe_new/4`: a
definition line on the diff's `+` side and not on its `-` side) renamed
`NAME__probe`, and a function of the old name put after it that calls it
and writes on stderr its arguments -- a number as `%ld`, a text as `%s`,
no other pointer -- and its answer (`loop_probe_wrap/3`); the copy built
with `make`; each goal of the part that did not move run on it between two
marks; and the calls of each function summed up, the most made first,
and a function not called named so (`loop_probe_summary/4`). The next
prompt has it under its own heading.

On attempt 25's tree, built by hand: for `format(atom(A), '~q', [ff(ff)])`
the new test `coco_write_postfix_atom` was called once and answered 0,
and `coco_op_postfix` was asked of the name `<bad-atom>` where it should
be `ff`: the attempts' functions take the operand's name wrongly, which no
prompt before could say.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (85 checks; 4 new: the
functions a branch added, a changed one apart; the wrapper; the file's
brackets after it; a goal's calls summed up). One arm red: with the `-`
side not read, a changed function counts as added. cocolint clean.

## 2.30.6: the fourth live run, and a refused edit takes its definitions with it

At the owner's word, at 2.30.5: 2 calls more, from attempt 23's tree, for
the writer's last 3 goals. **Not accepted**: the loop gave up at its cap,
the same 3 goals short. Nothing was committed to Cocolog.

| attempt | part | edits | tokens (prompt + reply) | goals that differ |
|---|---|---|---|---|
| 25 | write | 5 applied, built | 7 984 + 14 948 | 3: the same 3 |
| 26 | write | 2 applied, 3 refused; the build failed | 7 024 + 18 323 | -- |

Attempt 25 added `coco_write_postfix_atom`, a test of whether an operand
is an atom that is only a postfix operator, and brackets where it
answers 1; the build was good, nothing moved, and the 3 goals are written
as before (`ff ff`, `ff+a`, `-ff`): the test answers 0 where swipl's
brackets go. The loop says which goals still differ, not why a change
did nothing (NOTDONE.md). Attempt 26's first edit defined
`coco_write_operator_atom` and called `coco_is_atom` again; 2.30.5
refused it, but its other edits, which call the function it defined, were
applied, and the build stopped at `unknown symbol:
coco_write_operator_atom`.

**The fault, fixed**: the names a reply defines counted every edit's
definitions, a refused edit's too. Now they come from the edits the
checks keep alone, again until nothing changes (`loop_voc_settle/3`): an
edit refused takes its definitions with it, and so the edits that call
them. Held to attempt 26's reply against the tree it began from, all five
edits are refused, the first for `coco_is_atom` and the others for
`coco_write_operator_atom`; attempt 25's are all kept.

The run spent 2 calls and 48 279 tokens; the four runs 23 calls and
1 038 612 tokens. Attempt 25's tree costs what 23's did (a start
+2.04 %).

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (81 checks; 1 new: a
refused edit's definition and its caller, both refused). One arm red:
with every definition counted, the caller is applied. cocolint clean.

## 2.30.5: an edit that calls what the repository has not got

From the third live run, whose two failed builds stopped at `unknown
symbol: coco_is_atom`. Before an edit of a Cicili file is applied, the
reasoning reads the names it calls (each right after a bracket, a line's
comment apart) of the repository's prefix -- the first word of most of
its functions, `coco` -- and refuses the edit where one of them is found
nowhere in the tree's Cicili and C, is not in its SEARCH part, and no
edit of the same reply defines it (`loop_name_fault/5`,
`loop_vocabulary/3`). The refusal names the names the repository has with
the same words (`coco_m_is_atom, coco_atom_is_tnil, coco_atom_is_user`),
and the repair text says it under its own heading. A repository with no
such prefix is not checked.

Held to the third run's replies, each against the tree its attempt began
from: attempts 22 and 24 are refused, for `coco_is_atom` alone, and
attempts 17 to 21 and 23 are not.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (80 checks; 4 new, on a
scratch repository: a name nothing has refused, one in a comment and one
the reply defines not, the refusal's words, the heading, no prefix no
check). One arm red: with no name check, all three edits are applied.
cocolint clean.

## The third live run: 48 of the 51 goals (reasoning stays 2.30.4)

At the owner's word, a cap of 8 calls more, at 2.30.4: the plan made
again (the writer's part has its place), the same store, model and host.
**Not accepted**: the loop gave up at its cap, 3 goals short. Nothing was
committed to Cocolog; the attempts are the clone's local branches
`loop/postfix1/17` to `24`, the best `loop/postfix1/23`.

| attempt | part | edits | tokens (prompt + reply) | goals that differ |
|---|---|---|---|---|
| 17 | read/infix_postfix | 4 applied, built | 5 313 + 26 936 | 25 to 22: the part's 5 answer, 2 that answered do not (`a ip - b`, `a ip \| b`) |
| 18 | read/infix_postfix | 1 applied, built | 5 618 + 17 780 | 20: the 2 answer again |
| 19 | read/prefix_postfix | 2 applied, built | 6 135 + 22 528 | 19 |
| 20 | read/errors | 2 applied, built | 6 774 + 16 305 | 17 |
| 21 | read/errors | 1 applied, built | 6 845 + 16 137 | 16: the reader done |
| 22 | write | 5 applied; the build failed | 7 964 + 16 392 | -- |
| 23 | write | 5 applied, built | 7 829 + 32 948 | 3 |
| 24 | write | 5 applied; the build failed | 7 098 + 30 051 | -- |

No edit was refused: the bracket heading of 2.30.3 worked, and attempt 17
made in four small edits the change attempts 12 to 16 had tried as one.
Each part's turn came as 2.30.4 says. Both failed builds stopped at the
same name, `unknown symbol: coco_is_atom`: the model called a function
Cocolog does not have (it tests a cell's tag; `coco_m_is_atom` is the
modules' SDK's). Attempt 23, given the build's error, built; attempt 24,
from 23's tree, made the same call again.

At attempt 23 the reader and the declarations answer as swipl's: 48 of the
51 goals, and none of the 38 moved. The 3 left are the writer's brackets
round an atom that is only a postfix operator, where it is an operand:
swipl writes `(ff)ff`, `(ff)+a` and `- (ff)`, attempt 23 `ff ff`, `ff+a`
and `-ff`. The cost of attempt 23's tree: a start 37 396 094
instructions, +748 069 (+2.04 %) against the base, and a consult
43 262 901, +826 993 (+1.95 %); most of it attempt 10's (+707 047).

The run spent 8 calls and 232 653 tokens; the three runs 21 calls and
990 333 tokens (the loop's rows count 24: three are the cache's replies
of the second run, counted before 2.30.3).

## 2.30.4: a part that does not move gives way

Before the third live run. The second run gave one part, the infix
operator that is also postfix, five attempts, the same edit refused each
time, and the other three parts none. Now an attempt's part comes from
the attempts before it (`loop_focus_seq/6`): a part whose last two
attempts made none of its goals answer as swipl's gives way to the next
part, in the plan's order, with a goal that differs; one that moved a
goal keeps its turn; where every such part gave way, the one with the
fewest such attempts in a row goes first, the first in the plan's order.
The loop notes each attempt's part in a row of its own, `focus(N)`,
before its call (a stopped loop goes on from it to `patched(N)`), and
reads the history from those rows: an attempt made before 2.30.4 has
none and counts for no part.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (76 checks; 2 new: the
order of the parts over five histories, the history read from the rows).
One arm red: with no limit on a part's attempts, the third history stays
on its first part. cocolint clean.

## 2.30.3: the second live run, an attempt a sub-part

At the owner's word: an attempt for each of the reader's sub-parts, then
a second live run with a cap of calls. The run went on from the first
run's store, from attempt 9's tree, with a cap of 17 calls (8 more than
the first run's 9), the same model and host. **Not accepted**: 25 of the
51 goals still differ. Nothing was committed to Cocolog; the attempts are
the clone's local branches `loop/postfix1/10` to `16`.

| attempt | part | edits | tokens (prompt + reply) | goals that differ |
|---|---|---|---|---|
| 10 | read/after_operand | 3 applied, `lib/syntax.cicili`, built | 5 384 + 29 487 | 42 to 38 (4 of read/errors) |
| 11 | read/after_operand | 1 applied, built | 5 873 + 17 620 | 38 to 25 (the part's 13) |
| 12, 13 | read/infix_postfix | 1 refused each: brackets | 5 119 + 31 082, 4 568 + 44 236 | 25 |
| 14 to 16 | read/infix_postfix | the same reply, from the cache | none | 25 |

26 of the 51 goals answer as swipl's now: the 9 declarations (the first
run), the 13 of a postfix operator after an operand and 4 of the errors.
None of the 38 that answered as swipl's moved; the narrow cases are green
but the writer's own `files:postfix`, which is red until every goal
answers. What is left, by part: an infix operator that is also postfix 5,
a prefix operator before a postfix one 1, errors and positions 3, the
writer 16. The run spent 4 calls and 143 369 tokens (prompt tokens less
the cache's reads); the two runs 13 calls and 757 680 tokens.

The cost of attempt 11's tree: a start 37 355 072 instructions, +707 047
(+1.93 %) against the base, and a consult 43 211 795, +775 887 (+1.83 %).
Attempt 10's edit made it (attempt 9's was +10 232). The loop accepts on
the goals and the cases, and does not weigh the cost (NOTDONE.md).

The reasoning stopped the run after attempt 16: from attempt 12 on, the
model sent the same edit, a REPLACE part of 6 581 characters that closes
one bracket more than its SEARCH part. Four faults of the loop, fixed:

- **A refusal for brackets was said as a SEARCH not found.** The repair
  text put both under "their SEARCH part was not found once". Now each
  has its heading, and the one for brackets says that its edits were not
  applied and how to make the change: several small edits, each balanced
  (`loop_repair_text/4`).
- **A reply from the cache was counted as a call.** The prompts of
  attempts 14 to 16 were the same as 13's, the cache gave its reply, no
  token was spent, and the cap counted three calls. A reply from the cache
  is no call now (`loop_asked/3`, by the client's `cache_hits`).
- **The same refused reply came again with no word of it.** When the
  last replies were the same and none of their edits was applied, the
  prompt says how many times it came and asks for the change another way
  (`loop_same_replies/3`). The prompt changes, so the cache does not
  answer it.
- **The writer's part had no places**: the notes' writer bullet names no
  code. A reader's or a writer's part whose lines name no place takes the
  definitions, in the Cicili files of the plan's places, whose name holds
  its verb and whose code (a line before its comment) holds a word of its
  lines; the best by the functions it calls that the plan's places call
  too, then by its words and how often; two at most
  (`loop_verb_places/6`). The writer's is `coco-write-fun-body`, which
  calls `coco_op_infix` as the reader does. The repository model now
  finds a DEFMACRO two spaces in (nine in `lib/`, that one among them),
  and a part's own places are in its prompt where the plan's list has
  not got them.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (74 checks; 9 new: the
plan's six parts, the writer's place, the two headings, a reply from the
cache, the same replies counted, a part's words, a body's words and the
functions it names). Four arms red: with no order by the calls the writer
gets two places; with macros at the margin alone, `coco_b_write_term`;
with one heading the refusal is mixed in; with the cache counted,
model(1, 0, 0). cocolint clean.

## 2.30.2: the reader's four sub-parts, an attempt each

At the owner's word, after the first live run: each italic sub-bullet of
the notes' plan is a part of its own (`loop_part_lines/4`): the reader's
four, `read/after_operand`, `read/infix_postfix`, `read/prefix_postfix`
and `read/errors`, each with its own lines of the notes -- given to the
attempt as its plan -- and the code its lines and its parent bullet name.
A part keeps its places themselves, File and Name, so a place found
under another name than its span (`'$ops'/4`, `coco_b_ops`) stays its
part's. A read goal's sub-part is the reasoning's, from its text, the
prelude and swipl's answer (`loop_read_key/4`): positions asked, errors;
a name the prelude declares infix and postfix (`ip`), the infix operator
that is also postfix; a name prefix and postfix (`pq`), or a prefix
operator right before a postfix one (`- tf`), the prefix before a postfix
one; swipl's answer a syntax error, errors; else after an operand. On the
postfix item's 26 read goals that still differ: 13, 5, 1 and 7.

The prompt also gives the functions the shown code calls, each by its
declaration line, and the short ones of the same file whole
(`loop_callees_text/4`: `coco_op_infix`, which a postfix lookup is
written like). `loop_replan/1` makes a loop's plan again in its own row,
its attempts kept. The first attempt of the reader's first part gets a
prompt of 24 809 characters where the whole reader's was 41 338.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (65 checks: the plan's lines
tagged, a read goal's sub-part, the focus); two arms red (no sub-part
keyed, no prelude operators). cocolint clean.

## 2.30.1: the loop's first live run, on postfix operators

The owner's first task for stage 4: NOTDONE.md's "Postfix operators",
on Cocolog's branch `reasoning-coding-test` at 8df0ac1 (3.82.4), the
model the one the earlier live runs used, through the Anthropic form of
its host. **Not accepted**: the loop gave up at its cap, and nothing was
committed to Cocolog. Its attempts are the clone's local branches
`loop/postfix1/1` to `9`.

What the reasoning did, with no model: the specification (89 goals, 51
that swipl 9.0.4 answers otherwise, 38 the same), the places (the notes'
plan's spans found in the repository model: `*op-types*`,
`coco_op_type_of`, `coco_b_ops` behind `'$ops'/4`, `current_op/3`, the
operator lines of `lib/state.cicili`, and the reader's
`coco-parse-term-body`, `coco_starts_term`, `coco_term_misfit`,
`coco_term_pending`, `coco_term_px_atom`), the parts of the work (the
plan's bullets: declare and read), each build, each measure, and the
cost of a start and a consult (36 648 025 and 42 435 908 instructions
at the base).

| attempt | part | edits | prompt / completion tokens | build | goals that differ |
|---|---|---|---|---|---|
| 1 | declare | 3 applied | 12 021 / 18 448 | ok | 42 of 51 |
| 2-4 | declare (the reader's goals, by a bug) | 2, 1, 2 applied | 6 627 / 39 022; 3 420 / 16 909; 3 354 / 25 927 | ok | 42 |
| 5 | declare | 1 not found | 3 326 / 16 716 | - | 42 |
| 6 | read | 6 applied | 8 428 / 64 000 (cut at the limit) | failed: brackets left open | - |
| 7 | read | 1 applied, 1 refused (its brackets) | 17 732 / 113 667 | failed: a function the refused edit defined | - |
| 8, 9 | read | none: the model thought to the limit, twice each | 8 446 / 128 000; 268 / 128 000 | - | 42 |

Attempt 1 made the 9 `op/3` declarations answer as swipl does (xf and
yf in `*op-types*` and `coco_op_type_of`, a postfix kind in `'$ops'/4`),
and no goal of the regression set moved in any attempt; a start costs
10 232 instructions more (+0.03 %) and a consult 5 641 (+0.01 %). The
reader was not done: its part is more than one reply of this model holds
(64 000 tokens, thinking included). The prompt counts are the API's
`input_tokens`, which leave out what it read from its cache (attempt 9's
268). Before the counted run, three requests went to the first prompts
(below) and two more were stopped in flight.

**What the run taught the loop**, each fixed in coding/repo/loop.pl and
held by test/repo.pl's new `loop_rules` section (two arms red):

- The model answered the first prompt with a call of a tool (`bash`,
  `ls`): the system part now says it has no tools and no shell, and a
  repair after a reply with no edit says so and quotes its start.
- One call for the whole feature thought to the limit with no text: the
  work is split into the notes' plan's parts (`loop_part_spans/3`), and
  an attempt does the first part with a goal that differs
  (`loop_focus/4`), with that part's places alone.
- A goal's part asked with the part bound took every goal for
  `declare`: four attempts got the reader's goals with the declarations'
  places. `loop_goal_in/2` asks it unbound.
- A failed call was not counted against the cap: every request is now.
- An edit cut at the limit left seven brackets open, and a build of
  five minutes found it: an edit of a Cicili file whose REPLACE part does
  not balance as its SEARCH part does is refused and named
  (`loop_bracket_fault/4`), with no build.
- The next attempt started from a tree that did not build: it starts
  from the last that did (`loop_good_attempt/3`), and is told the last
  attempt's edits were not kept.
- A failed build's last lines were a Lisp backtrace: the first error
  lines come first (`unknown symbol: coco_op_postfix`).
- Rows written in a process a signal stopped were lost: each row is
  committed as it is written. Each measure has a file of its own.
  `loop_back/2` and `loop_stop/2` take rows back and set a stop.

PROVED: test/repo.pl GREEN with REPO_CHECKOUT (63 checks; the stub task
again from start to documents across two processes); cocolint clean.

## 2.30.0: the loop the reasoning owns (stage 4 of the repository plan, its machinery)

coding/repo/loop.pl does one task of Cocolog's NOTDONE.md with no
OpenCode: it runs git, the builds, the cases and the oracle itself, and
the model writes the code's edits and nothing else. Each step is a row
of the knowledge base, `loop_row(Task, N, Step, Data)`: chosen,
worktree, based, specified, planned, patched(N), built(N), tested(N),
accepted(N) or given_up(Why), documented, committed. Under `--embed` a
loop stopped after any step goes on from its last row in another
process (`loop_run/1`); a long text (a reply, a build's log, the
specification and each measure) is a file of the task's keep directory,
which the row names.

- **planned**: the places to change are the code spans of the item and
  of its notes' plan subsection, found in the repository model (a
  function, a DEFMACRO or a DEFPARAMETER -- which discover.pl now reads
  -- a file, a predicate's row and its C function); the change's kind
  and its rules come from the model.
- **patched(N)**: the prompt gives the item's text and its notes, the
  goals that differ with both answers, on a repair the goals that moved,
  the edits that did not apply, the build's last lines and the red cases,
  the code of each place as it stands, the rules, and Cocolog's notes on
  writing Cicili. The reply is edit blocks (`FILE:`, SEARCH, REPLACE),
  each applied where its SEARCH part is found once; each attempt is a
  branch of its own, `loop/TASK/N`, from the attempt before it. The model
  is `lv_ask/4` of library(reasoning/live): its settings, its cache, its
  stub and its counts. The writer adds `test/files/SLUG.pl`: the
  specification's goals, run by both systems under Cocolog's files case,
  one goal a line.
- **built(N)**: make where lib/, the root, embed/ or client/ moved, a
  module's build where modules/M/ did; a build that fails gives its last
  60 lines to the next attempt.
- **tested(N)**: the specification measured on the build, the regression
  set held, the cases, and the instructions of a start and of a consult
  (callgrind) where valgrind is there.
- **documented**: the writer bumps the version, appends STATUS.md's
  entry, takes the item and its notes out of NOTDONE.md, and makes the
  whole one commit; the deterministic share is the writer's lines over
  the commit's. **committed** fast-forwards the branch, and pushes where
  the configuration says.

`loop_measure/2` gives the plan's measure of a loop: its state,
attempts, calls, tokens, the share, the goals that differed before and
differ now, and the goals of the regression set that moved.

PROVED: test/repo.pl's `loop` section, GREEN with REPO_CHECKOUT (SKIP by
name without it, swipl 9.0.4 or Cicili): db360be's thread_create/2
regression done by the loop with a stub model whose reply is 8df0ac1's
change as edit blocks (coding/repo/fixtures/loop_thread_stub.txt); one
process stops after `planned`, a second goes on from the store to the
documents: one attempt, one call, 1 goal differed and none does, none of
the 23 moved, the thread case and the writer's file green, the version
3.82.4, one commit of the model's 20 lines and the writer's more. Two
arms red: no edit applied, and the stop not taken back on resume. The
test removes its worktree and its branches. cocolint clean. The live run
on the owner's first task, postfix operators, is next.

## 2.29.1: the regression the measure found, fixed in Cocolog

At the owner's word, Cocolog's branch `reasoning-coding-test` has
8df0ac1 (3.82.4): `thread_create/2` starts a thread for any goal, as
swipl's, whose `meta_predicate thread_create(0, -)` hands /3 the goal
`user:G`; the error is the thread's. db360be's test had pinned the
caller's error for `thread_create(1, _)`, and was corrected; its other
pinned errors were held to swipl 9.0.4 again and hold. Measured again
(stage 3): no goal of `thread_create/3` or `thread_initialization/1`
differs from swipl at 3.82.4, and none that was the same on 3.82.1
differs. Found on the way, and put in the branch's NOTDONE.md: a thread
that raised gives `thread_join/2` its ball as text,
`error('uncaught exception: ...')`, where swipl gives `exception(Ball)`.

test/repo.pl's `notdone` section takes the checkout's build at 3.82.3
(the regression) or 3.82.4 (none), and tools/repo/thread_fixture.sh any
build of the branch from db360be on. PROVED: test/repo.pl GREEN on the
3.82.4 build, coding/endpoint/test.pl GREEN with the fixture made on it,
the version case GREEN, cocolint clean.

## 2.29.0: a NOT DONE item as a measured specification (stage 3 of the repository plan)

coding/repo/notdone.pl reads Cocolog's NOTDONE.md at a commit with git
and no model: its items (18 at master's b323c42, each `- **Title**
(release)` under a section before "Kept on purpose"), each item's code
spans, and the notes section an item points to (`The section "X"`):
its declarations (the `:- G.` of a ```prolog block, the prelude), its
tables (a `text` column read with term_to_atom/2, a `term` column
written by the writer the next column names) and its other spans, but
for a plan's subsections. A span is a goal by a rule (`nd_span_goals/3`):
`Name/Arity` a probe whose answer is the formal error of a call with
unbound arguments, or `none`; `:- G` the goal G, run alone; a call of a
predicate the commit's model (stage 2) lists as swipl's system
predicate, run alone; any other text read; a file's name no goal. Goals
may also come from elsewhere as TEXT (`notdone_proposals/3` reads them
from ```compare blocks, the claim check's form). `notdone_measure/3`
runs every goal through the oracle and gives the plan's facts:
`task/3`, `goal/4`, `current/3` (the build under test), `required/3`
(swipl 9.0.4), `evidence/3` (the NOTDONE.md line, or the proposal);
`notdone_sets/3` the acceptance set (the goals whose two answers
differ) and the regression set (those the same now).

**The measures.** The postfix item makes 11 declarations and 89 goals,
no model asked. 49 of them are rows of stage 0's fixture, and swipl
answers 47 as the fixture pinned; the other two are the `'++'` rows, for
which the notes declare nothing (stage 0's finding). The two thread
items, each with goals given as proposals (stage 1's 22 for
`thread_create/3`, three for `thread_initialization/1`), measured on a
build before the branch's tasks (3.82.1) and on db360be (3.82.3):

| item | 3.82.1: differ / same | db360be: differ / same |
|---|---|---|
| `thread_initialization/1` | 2 / 2 | 0 / 4 |
| `thread_create/3` | 23 / 1 | 1 / 23 |

**A regression db360be made, found by the regression set.** The one
goal is the probe of `thread_create/2`, a span of the item's own text,
and it was the same before the task: swipl's `thread_create/2` starts a
thread for an unbound goal (its meta-predicate makes the goal `user:_`,
and the thread ends `exception(instantiation_error)`), as 3.82.1's did.
db360be's `thread_create/2`, the hand correction's, raises
`instantiation_error` in the caller. The plan's acceptance, that the
thread items are empty at db360be, holds for `thread_initialization/1`
and not for `thread_create/3`, for this reason. Not fixed here: it is a
change to Cocolog's branch.

**Found on the way**: Cocolog has no `normalize_space/2`, which swipl
has (notdone.pl writes its own, `nd_squash/2`). And a probe must keep a
handle out of its answer: swipl's thread handle prints its address,
which changes at every run.

PROVED: test/repo.pl's `notdone` section, GREEN with REPO_CHECKOUT (and
the 3.82.1 build at ../cocolog or NOTDONE_BEFORE; SKIP by name without
them or without swipl 9.0.4): the items, the goals of five kinds of
span, the postfix prelude and goals, swipl's answers to the fixture's
rows, the table above and the regression's goal. Two arms red: the notes'
tables not read, and a probe that keeps the error's context and the
handle. cocolint clean.

## 2.28.0: the repository model (stage 2 of the repository plan)

coding/repo/discover.pl reads a Cocolog checkout AT A COMMIT with git
alone (ls-tree, grep, show; no checkout of the commit, no model) and
gives facts: every file and its kind (924 at db360be); each Cicili
function (4 484), each row of a macro table with the C function after
its arity (4 126), each Prolog clause head with its arity where its line
closes it (20 533, in .pl files and in Cicili files' Prolog halves); the
cases of test/run.pl's pl_names/1 (69); 13 rules written by hand from
CLAUDE.md and NOTDONE.md, each found by an anchor in the file at the
commit, so a rule whose line is gone says `evidence(none, 0)`; the five
generators and the files they write, where no definition is looked for;
and the modules whose public names a first call loads. A commit takes
about 1 s. `repo_model/2` keeps the facts as `repo_fact(Commit, F)`:
under `--embed` they are in the store, and a second process reads them
with no checkout.

`repo_predict/3` says which files a change touches. A change is
`change(Kind, Subjects, Options)`: Kind engine, module(M), library(L),
notes(Files) or tutorial(Path), its subjects the predicates it is about.
A subject's files are where it is defined: the C function a definition
table's row names (`*builtins*`, a module's `*NAME-predicates*`; not
`*iso-predicates*` or a generated table), or a clause of its name and
arity. A subject with no definition is new, and the rules for a new one
apply (its *error-contexts* row, its autoload line where its module is
one a first call loads). A rule that names a directory predicts a NEW
file there (`new_file(Dir, Suffix)`). `repo_score/4` predicts on the
model of the commit's PARENT and holds it to the files the commit
touched.

The measure (coding/repo/fixtures/changes.pl, 22 commits of known kind,
written by hand from their messages):

| kind | commits | touched | covered | missed | in vain |
|---|---|---|---|---|---|
| notes | 5 | 5 | 5 | 0 | 0 |
| tutorial | 1 | 1 | 1 | 0 | 0 |
| module | 2 | 20 | 15 | 5 | 0 |
| engine | 12 | 142 | 67 | 75 | 15 |
| library | 2 | 30 | 14 | 16 | 0 |
| all | 22 | 198 | 102 | 96 | 15 |

The plan's acceptance, that the prediction covers what the diff
touched, holds for notes, the tutorial and nearly for the two branch
tasks: they miss only the engine's side of a module's new predicate
(`lib/module.cicili`, `lib/sdk.cicili`, and for 1c4418c
`lib/builtins-db.cicili`). It does not hold for engine changes: about
half of their files are where the work went, not where the subject is
defined (`lib/solve-loop.cicili` for a depth limit), other tests than a
new file held to swipl (`test/engine.pl`), and notes (SKILL.md,
TRACING.md). The measure is the starting point the later stages are
held to, not a pass.

PROVED: test/repo.pl's `model` section, GREEN with REPO_CHECKOUT naming
a clone that holds the 22 commits (SKIP by name without one): the facts
at db360be, a prediction at 1c4418c for thread_create/3 (new) and /2
(known), the table above, the branch tasks' misses, and the store read
by a second process. Two arms red: a row's C function not followed (the
table moves), the model not read from the store. cocolint clean.

## 2.27.0: the claim check asks the oracle (stage 1 of the repository plan)

A check is the agent's own reading of the reference written as Prolog,
so where the reading is wrong the check holds: in the resumed run
(2.25.1) five checks held over the twelve differences a review found.
Where the reference is swipl, the reasoner now runs it.

**The compare block** (coding/endpoint/claims.pl). With
`CODING_ENDPOINT_COMPARE` naming the repository's Cocolog binary, and
swipl 9.0.4 on the box (`ep_compare_setting/1`), the claim check's
question also asks for ```` ```compare ```` blocks: a claim, then one goal
a line and no expected answer, a line that begins with `:-` run first.
The endpoint does not read the goals: each system reads them as text.
The oracle (coding/repo/oracle.pl) runs them in that build, with its own
`library/` (the oracle's new option `library(Path)`), and in swipl 9.0.4.
A goal the two answer differently is a finding, `differs(Ds)`: the
backend is shown each such goal with both answers and told that swipl's
answer is the reference, and the agent gets the reply headed by the
claim. A goal may not name a file, a process, the network, the
environment or a load, read from its text (a goal one system cannot read
has no term to walk); unlike a check it may name op/3, a flag, a thread
or a halt. A block with no goal or a name it may not use is
`refused(Why)`, one the oracle could not run `unrun(Why)`, and neither is
a finding. Without the build or swipl 9.0.4 the question is as it was.

**The acceptance** (the plan's stage 1). The agent's `thread_create/3`
is its OpenCode session's last snapshot of `modules/thread/thread.cicili`
(coding/repo/fixtures/thread-agent.patch, over db360be; its changes to
`lib/` are in db360be), built by tools/repo/thread_fixture.sh beside a
checkout built at db360be. Two compare blocks, hand-written for the
review's points (coding/repo/fixtures/thread_create.md, 22 goals), run
over each. Over the agent's version 21 goals differ, and they cover 13
of the review's 14 points; the 14th, an Id bound to the freed copy of a
detached thread's alias, is a race the goal does not reach (the thread
had not ended when its Id was bound). Over db360be, corrected by hand,
no goal differs. The blocks run through `ep_claims_run_all/2`, not
through a stub backend; the whole pass through a stub backend is
`test_compare_live` (below).

PROVED: coding/endpoint/test.pl, 321 checks, GREEN with the fixture's two
settings: `test_compare` (the block, its claim, prelude and goals, the
names a goal may not use, the verdicts, the question, a block run on the
running Cocolog against swipl 9.0.4, and a whole pass against a stub
backend whose finding is `current_prolog_flag(bounded, B)`, which
Cocolog answers otherwise by design) and `test_compare_fixture` (the
acceptance; SKIP by name without its settings or swipl 9.0.4). Three arms
red: a difference no finding (5 FAILs), every goal taken as the same (6),
the question without the compare part (4). test/repo.pl GREEN; cocolint
clean.

## 2.26.0: the oracle (stage 0 of the repository plan)

The owner said yes to the plan's four decisions (2026-12-14): the pause on
postfix operators is lifted and they are the first live task (stage 4);
swipl 9.0.4 is installed on the box and in the environment's setup
script; the loop commits to Cocolog's `reasoning-coding-test` branch with
`[skip ci]`; two live runs (stages 4 and 6), each with a cap on calls.

**swipl 9.0.4** is Ubuntu 24.04's `swi-prolog-nox`, now installed here.
The Default environment's setup script installs it where `swipl
--version` does not say 9.0.4. The script is not proved until a new
session starts on it.

**The oracle** (coding/repo/oracle.pl): `oracle_compare/3,4` and
`oracle_batch/4` run the same goal texts in Cocolog and in swipl, one
child process of each for a batch, and say goal by goal `same(Text)` or
`differ(Cocolog, Swipl)`. Each system reads the texts with
term_to_atom/2 at run time (so a text one system cannot read is a
verdict, `unread(Ball)`, not a load error), runs each goal under
findnsols/4 with its output captured, and writes `answers(Solutions,
Output)` or `error(Ball)` in one canonical form, compared as text. A
child that ends before a goal's line runs each such goal again alone,
whose answer is that run's, `timeout` or `ended(Exit)`. A swipl that is
not 9.0.4 is refused by name. `double_quotes` is set at run time, as
Cocolog puts the flag back to `codes` after a module load (`-s`).

**The postfix notes as goals** (coding/repo/postfix.pl): Cocolog's
NOTDONE.md item "Postfix operators: notes from the paused work" (3.78.21)
is 12 declarations and 77 goals, each with swipl's whole answer. Every
row of the notes holds in swipl 9.0.4; the notes leave out one
declaration, `op(200, xf, '++')`, which their `'++'(a)` rows need.
Cocolog 3.82 answers 67 of the 77 differently and 10 the same (a
`yfx`/`fy`/`fx` declaration, a prefix or infix reading, the writes with
no postfix operator in them): the plan's "differs on each" was wrong,
and the gap is now a number.

**Found for Cocolog, not yet in its NOTDONE.md**: `term_string/3` and
`read_term_from_atom/3` leave `subterm_positions(P)` unbound, where
swipl binds it. The oracle found it in its first run; it goes to stage
3's list.

PROVED: test/repo.pl (case `repo`), GREEN: the mechanics against Cocolog
itself (`reference(cocolog, Exe)`), a halt, a time-out and a goal that
does not read; the context option; the refusal of another swipl; and
the postfix goals, swipl's answers equal to the pinned ones and Cocolog's
10 the same. Two arms red: every verdict made `same` (4 FAILs), and no
goal run again alone (the ends section). cocolint clean.

## 2.25.1: the claim check keeps its checks

The resumed run on a real repository (coding/endpoint/README.md, "The same
session resumed, with the claim check"): the agent did `thread_create/3`,
the claim check ran five checks and all held, and a review against swipl
9.0.4's source found twelve differences, which were corrected by hand and
committed to the Cocolog repository's branch `reasoning-coding-test` with
the first task. The checks the pass ran were not kept: the trace counts
them and no more.

`CODING_ENDPOINT_CLAIMS_LOG=FILE` (claims.pl, `ep_claims_log/5`): each pass
appends `claims_pass(Session-N, Pass, Run, Held, Failed).` and, a check,
`claim_check(Session-N, Pass, I, Claim, Verdict, Code).`, terms that
read_term/2 reads back. Unset, nothing is written, and a write that fails
changes no reply.

The new open item (NOTDONE.md): a check is the agent's own reading of the
reference written as Prolog, so where the reference is not Prolog and the
reading is wrong, the check holds.

PROVED: coding/endpoint/test.pl's `test_claims`, 31 checks: the log of the
two passes against the three-request backend, each pass's counts and each
check's verdict, and a check's claim and code read back. One arm red: the
log's call out, the two new checks red.

## 2.25.0: the reasoner runs the claims of a task that names no function

The owner: "make the reasoning help on tasks that name no function". The
open item of the run on a real repository (NOTDONE.md, coding/endpoint/
README.md): the endpoint passed every turn of such a task to the backend,
and the agent's one fault was a wrong reading of a clause it had quoted,
which its own test held.

The claim check (coding/endpoint/claims.pl, claim_run.pl): where method B
derived nothing, a reply that ends the agent's turn is followed by one
more backend call, which asks for the claims the work depends on as
Prolog checks. Each is read, refused or run in a process of its own. A
check that fails or raises sends the backend the checks once more, and
the agent gets that reply, headed by what the reasoner found. A user's
turn has two passes at most. The trace counts the passes, the checks run,
held and failed.

PROVED: coding/endpoint/test.pl's `test_claims`, 29 checks: the blocks
read from a reply, the six verdicts (the agent's reading of swipl's
`( call(Goal) -> fail ; fail )` fails), a loop stopped, the backend's
message, what is not checked (a title, a derived task, no tools, plain
mode, a reply with a tool call, `off`), and a pass against a backend of
three requests: a failed check and the reply to it, checks that hold, a
turn past the limit. Four arms red, each one rule out: the turn's limit,
the derived task, the directive, an error as a finding.


The last two open items of the auto model's seventh live run
(NOTDONE.md, coding/endpoint/README.md).

- **A reply that stopped at its limit with some text is asked again at
  twice the limit** (live.pl, `lv_backend_text/7`), as one with no text
  is since 2.20.1; where the second try has no text, the first try's
  text is the reply, and where the request is at the cap
  (`REASON_LIVE_RETRY_MAX_TOKENS`), its text is the reply with no second
  try. Through 2.24.14 a text the limit cut was the reply as it stood: in
  the run, a repair question of nine concepts was answered for one, and
  another stopped in the middle of a fact (`FACT: count_primes(2) is`),
  which cost a repair.
- **The last try's reply with no text is kept in the cache**: a replay of
  the run fails the call there with no request to the host, as the run
  did. Through 2.24.14 the replay sent that request, and with no key the
  call failed with a 401 and rested the model. A later run that shares
  the cache reads that reply too; a new cache, or the file taken out,
  asks the model again.

Test: test/live.pl's section on the second try, seven new checks. From
cache files: cut part way at 100 and answered at 200; cut part way and
no text at 200 (the first text); cut part way twice (the second text);
at the cap (its text). With a host that is gone before the replay: the
reply cut part way and then none, and its replay, both tries from the
cache; and the replay of a reply that ended with no text twice, which
fails from the cache with status 200. Four are red with live.pl of
2.24.14, and two with only the keep at the last try taken out.

The auto model's live run after it (coding/endpoint/README.md, the
eighth run) derived all three functions, `count_primes` with the
`is_prime` of the first function as a known concept. None of the faults
that 2.24.14 and 2.24.15 mend came up in it. The agent's 36 tests pass.

A run on a real repository after it (coding/endpoint/README.md, "A task
in a real repository"): OpenCode on a fresh clone of the Cocolog
repository, asked to do one item of its NOTDONE.md. The agent made
`thread_initialization/1` run its goal in each later thread, with one
difference from swipl. The task names no function, so the reasoning
derived nothing; NOTDONE.md has that as an open item.

## 2.24.14: the parts a reply left out, asked again together

Two open items of the auto model's seventh live run (NOTDONE.md,
coding/endpoint/README.md): `is_prime`'s nine helpers spent the
function's eight questions, and `count_primes` failed on a repair of a
concept that nothing called any more.

- **The parts a reply left out are asked again in one question**
  (coding/plan/derive.pl, `dv_repair_items/4`, `dv_batch_items/4`): the
  parts the reply answered are read first, in order; then the concepts
  it did not answer are asked again, all in one question (one alone).
  Through 2.24.13 each was a question of its own, asked where it stood:
  a reply that the limit cut part way answered one of nine helpers, and
  six questions went on the others, one at a time. The same holds for a
  derive question of several new concepts.
- **A concept that the task's concept no longer reaches is not asked
  again** (`dv_still_reached/2`): at its turn in the list, and again
  before the question, a concept that no reached concept calls is passed
  by, with `round(unreached(N), [])` in the log. Through 2.24.13 the list
  was made when the reply came, and in the run `is_prime`'s answer before
  it called `has_divisor` in place of `count_small_divisors`, but
  `count_small_divisors` was asked all the same. The model spent that
  question on a new Miller-Rabin test, its reply stopped twice at
  `max_tokens` with no text, and the failed call ended `count_primes`. If
  a later answer calls such a concept again, the check finds its faults
  and asks again.

Test: test/derive.pl's `cycle` section, two new parts. `sum3`: a derive
question of three concepts whose reply answers one; the other two are
asked again in one question, three questions in all. `top5`: a repair
question of five concepts whose reply answers two, `left_part` now
calling `sq_of` in place of `old_sq`; `old_sq` is passed by, and
`mid_part` and `right_part` are asked again in one question, three
questions in all. With the reach test off, `top5` is red; with
derive.pl of 2.24.13, both are red (the model gave no reply to a
question asked alone).

## 2.24.13: the search counts its steps

The open item of 2.24.3 (NOTDONE.md): test/infer.pl's searches had 30 or
60 seconds of cputime each, and on one box, an hour after they were
green, one or two found nothing in their time, a different one at each
run (odd_sum_over_divisors, count_perfects, square_plus_one_primes);
lesson 16's is_perfect section the same.

- **The clock is the search's steps** (coding/plan/infer.pl,
  `inf_now/1`): `statistics(inferences, _)` over 20 million, in place of
  the cputime at the nine places the search reads its clock. The steps
  of a nested search (findall/3, forall/2) are counted as they are made.
- **20 million a second** is the top of the rates on this box: the 18
  helper searches of the inner section made 15.6 to 20.7 million steps a
  second of cputime, the 28 of the forms section 14.8 to 19.9. So each
  search has the steps its time gave it here, or more. Here
  odd_sum_over_divisors took 53.5 of its 60 s (998 million steps), and
  sq_floor 36.3 s, odd_divisor_blend 44.0 s: a box slower by a tenth
  missed the first. Now a search finds the same line at each run and on
  every box; a slower box takes more time for it.
- **`clock(cpu)`** keeps the old clock; `deadline(S)` is S seconds of the
  search's clock, as before.

Test: test/infer.pl's new section, the search's clock: a search of ten
facts that no form fits, cut by its deadline of 4 s, made 80 020 472
steps at each of two runs. Red with the cputime clock as the default
(77 867 183 and 75 976 756 steps).

The auto model's live run after it (coding/endpoint/README.md, the
seventh run) derived only `digit_sum`. `is_prime`'s nine Miller-Rabin
helpers spent the function's eight questions, and `count_primes` failed
on a repair of a concept that nothing called any more. The agent wrote
the three functions itself, and its 14 tests pass. NOTDONE.md has the
four findings.

## 2.24.12: a fold five folds deep, two ranges, a chain over two parameters

The last three open items of 2.17.0 (NOTDONE.md): the search's chains of
helpers were four folds deep at most, the two folds of `diamond` ran over
one range, and no chain held a helper of two parameters.

- **A fold five folds deep** (coding/plan/infer.pl, the form `nested5`):
  four helpers, each a fold of the next's values, nested4's with a third
  middle. All the shapes of the second and third middles are 8 649 for
  one first middle, so the form has two stages, each half of its time:
  the second and the third middle sums first (nine for one first middle),
  then all the shapes. The words triple and cumulative put it first.
- **Two folds that share a helper over different ranges** (the form
  `diamond`): where no pair of shapes over one range gives the facts,
  the two folds go over two of the first twelve ranges, f + h, f - h or
  f * h, h looked up by the values it must have: `primes_between(n) is
  count_for_NAME(n) - count_2_for_NAME(n)`, the first the number of the
  v from 1 to n + n such that count_3_for_NAME(v) == 2, the second from
  1 to n. A helper's facts are now its values at the end of its own
  range (`inf_dm_hvt/8`; through 2.24.11 the run to each k, right only
  where the range ends at the parameter). The words between and
  interval put the form first.
- **A helper of a helper of two parameters** (the form `chain2`): the
  outer a fold of a middle helper of one parameter, the middle a fold of
  nested2's inner helper of two: `cumulative_totient(n) is the sum of
  count_for_NAME(v) for v from 1 to n`, `count_for_NAME(n) is the number
  of v from 1 to n such that count_2_for_NAME(n, v) < 2`,
  `count_2_for_NAME(n, m) is the number of v from 1 to m such that ((m
  rem v) == 0) and ((n rem v) == 0)`. The inner's rows past nested2's
  grid are run directly and kept for the inner (`inf_c2_rows/5`), the
  middle's values are made from 0 to 12, a middle of values seen before
  is not tried again, and a range is tried where four facts or more end
  in 0 to 12. Its first cut found nothing in 60 s: a range with three
  facts (`n * n`) let two middles in three fit, and each ran the other
  facts directly. The words totient and cumulative put it first.
- **The order of the forms one word hints** is the order of the clauses
  of `inf_word_/2`: chain2's clause comes after nested2's, so `totient`
  still tries nested2 first. nested5 and chain2 come after diamond in
  the list of all the forms, so a search that does not hint them is as
  it was until diamond.

Tests: test/infer.pl's inner section, triple_cumulative_prime_count
(5.5 s, the inputs to 20: the program's work grows as n to the fifth),
primes_between (5.3 s) and cumulative_totient (12.7 s), each held to a
reference on inputs the facts do not have. Red with nested5 taken out
(triple_cumulative_prime_count), with diamond's second stage taken out
(primes_between), with the helper's facts the old run (primes_between)
and with chain2 taken out (cumulative_totient).

## 2.24.11: two accumulators, and an accumulator of five states

The open item of 2.17.0 (NOTDONE.md): the iteration's accumulator stage
had three shapes, each of one accumulator along a window of two or
three.

- **Two accumulators along a window of two** (coding/plan/infer.pl,
  stage `acc2`): s becomes s + r or s * r, r becomes r + y or r * y (y
  one of t and u), t becomes u, u a linear formula a * t + b * u + c; s
  and r start from 0 or 1, t and u from 0, 1 or 2. The facts of no step
  or one are held before u's update is chosen.
- **An accumulator of five states** (stage `acc5`): s becomes s + y or
  s * y (y one of t, u, w and r) along a linear window of four, r a sum
  of the four each 0, 1 or 2 times.
- **Their time** (`inf_iter_budget/3`): they come after four states.
  Put before two states, they gave bigger lines for what fewer states
  define (fibonacci as five states, fib_product as two accumulators). Two
  and three states and the accumulator now share five sixths of the
  iteration's time, and four states, acc2 (half of what four states
  leave) and acc5 the rest: after the others' shares the new stages had
  0.2 to 0.5 s of the 10, and tetranacci_sum was found 0.1 s before the
  end; now 0.85 to 1 s each, and the existing cases give the same lines
  sooner (tetranacci 8.4 s where it was 9.8). A state r is no name where
  a parameter is r.

Tests: test/infer.pl's forms section, fibonacci_product_sum (`s becomes
s + r, r becomes r * t, t becomes u, u becomes t + u`, held to n = 13:
at 14 the loop's last step makes the next product, past 64 bits) and
tetranacci_sum (`s becomes s + t, ..., r becomes ((t + u) + w) + r`),
each held to a reference on inputs the facts do not have. Red with acc2
taken out (fibonacci_product_sum) and with acc5 taken out
(tetranacci_sum).

## 2.24.10: five and six cases, bigger values and bigger conditions

Three open items of 2.17.0 (NOTDONE.md): the cases form tried three and
four cases, values of size 5 and 12 in all at most, and conditions of
the pool of size 5 at most.

- **A new form, `cases(big)`** (coding/plan/infer.pl): two to six cases,
  each value of size 7 at most and 30 in all at most, each condition of
  size 7 at most. It is the last form of all, so a search it finds
  nothing in loses no form's time; where the name's words hint the
  cases form (and, new, the word direction), it comes right after it.
  `exclude([cases])` takes both.
- **A value and a condition at each level** (`inf_cb/9`): the values
  right at two facts still left, the smallest first, each with the
  conditions true at facts it is right at, the condition true at the
  most first; the totals from the least; a level of facts, budget and
  levels that gave nothing is not tried again. The cases form's way,
  a tuple of values and then the conditions, took the whole share on
  twenty facts of five cases and reached no total past 7.
- **Two lower bounds end a total early** (`inf_cb_room/5`): the facts
  left over the most of them one value is right at are the values still
  needed, and a value must be right at its share of the facts by its
  size. On letter_grade's 27 facts the first alone left total 4 six
  seconds; with both the form takes under a second.
- **Conditions of size 6 and 7** (`inf_cb_cmps/3`): a comparison of two
  int formulas of the pool (the first 600 of size 5, 300 of size 4, 200
  of size 3 or less), and `and` or `or` of two comparisons of size 3,
  made from the formulas' values. The pool keeps the first 6 000
  formulas of a size, and its comparisons of a formula of size 5 come
  after them.
- **An overfit guard**: a case takes two facts at least, and five or six
  cases need three facts a case. With the cases form before it, on
  fibonacci's, tetranacci's and fib_product's facts it found nothing, in
  0.4 to 2 s more.
- **A negative int is written `(0 - 1)`** (`inf_text/2`): it was `(0 - -
  -1)`, `-K` written unevaluated; it read back right.

Tests: test/infer.pl's forms section, letter_grade (five cases, 27
facts: `0 when s < a, 1 when s < b, 2 when s < c, 3 when s < d, and 4
otherwise`), direction_step (on a board ten wide, values 13 in size:
`p when 1 < (d - 2), p - d when 1 == d, p - 10 when d > 2, 1 + p when d <=
0, and 10 + p otherwise`) and sign_of_sum (conditions of size 7: `0 when
(a + b) == (0 - c), 1 when (a + b) > (0 - c), and (0 - 1) otherwise`,
held word for word), each held to a reference on inputs the facts do not
have. Red with four cases at most (letter_grade; direction_step then
takes four cases of values 14 in size, right too), with totals of 12 at
most (direction_step), with the conditions of the pool alone
(sign_of_sum) and with the old text of a negative int (sign_of_sum's
line). The median of three is not found: its condition
`((a - b) * (a - c)) <= 0` is of size 9.

## 2.24.9: the search calls a known concept of three parameters, and of two on two formulas

The first open item of 2.17.0 (NOTDONE.md): the search called a known
concept of three parameters only on three distinct variables, and one of
two on a formula and a leaf at most.

- **Three parameters** (coding/plan/infer.pl, `inf_kc_more/4`): a call
  on three leaves of the pool, of size 4, but the pool's own three
  distinct variables (`inf_kc_leaves3/5`), and on a formula of the pool
  of size 2 to 5 and two leaves, in any place, three sizes more than the
  formula, after the pool; a formula that raises at a fact is passed
  over (the call raises there, so it fits no fact, and the cheapest
  formulas by value are many of them: they took the whole slice). The
  formula form takes such a call one size past its greatest
  (`inf_fsize_ok/4`).
- **Two parameters on two formulas** (a second clause of the formula
  form): each formula A of size 2 to 5 that is no operation of two
  leaves, the cheapest first, with each of the 300 cheapest formulas in
  either place, neither raising at a fact; a pair is held to the facts
  one at a time (`inf_kc_fits2/4`), so most cost one call. Made in the
  pool, where nothing says what a call must give, each formula took 600
  calls at every fact, and binomial(1 + (n * n), 2 + n)'s first formula,
  the 259th by cost, was not reached in three seconds.

Tests: test/infer.pl's known section, clamped_value (`clamp(n, 0, 10)`),
clamped_twice (`clamp(n + n, 0, 10)`, where the search gave before `the
number of v from 1 to n + n such that v <= 10`, right too) and
shifted_binomial (`binomial(1 + (n * n), 2 + n)`, where it gave the sum
of binomial(v, 1 + n) for v from 1 to n * n, the hockey-stick identity,
right and bigger). Red with the leaves taken out (clamped_value is
`clamp(n, n quot (n - 1), 10)`), with the calls on a formula taken out
(clamped_twice the count) and with the pairs taken out (shifted_binomial
the sum). square_plus_one_primes missed its deadline in most runs of the
section, at 2.24.8 as at 2.24.9 (the open item of 2.24.3).

## 2.24.8: a list lent to a consuming call is copied at its first change

The open item of 2.22.0 (NOTDONE.md): a list given to a parameter that
the function changes in place, and read after the call, was copied
whole, even where the call changed nothing on its path (a mark of a
prime past the square root).

- **The pass lends it** (coding/ir/owned.pl, `pgo_args/9`): where the
  argument is a variable that owns its list and is read after, the
  argument is `lend(var(V))`, not `copy(var(V))`. A list no variable
  owns is still copied (another variable may reach it, and in C that
  variable's `cap` says nothing of the lend).
- **Each change in place copies a lent list first.** The reference
  (coding/ir/program.pl): `pgi_lend/1` makes the list's B `'$c'(B)` in
  the variable's list (setarg/3), which the list given shares, at no
  step; `pgi_own/3` copies a `'$c'` list before `set_in`, `insert_in` or
  `remove_in`, a step an element, and `pgi_buf/2` reads its elements
  through the `'$c'`. C: `PG_lend(&v)` sets `v.cap` to 0 and gives `v`,
  so `PG_mine()` copies each at its first change. Cocolog: `lend__/2`
  makes B `lent__(B)`, `own__/3` copies, `buf__/2` reads (get, items,
  sublist, eq). Python copies at the lend (`list()`): a Python list has
  no room for the mark.

Tests: coding/programs/inplace.pl's peek_marks (a list of 4000 lent to
mark_count 3998 times, which changes it only for p * p below 4000: 62
calls), in fewer than a million steps of the reference, where each call
copied 4000 before; lend_kept over keep_back, a trap on four paths (the
lent list or the list given back changed after the call, by the callee
or not); the written programs in Cocolog, Python and C on every case and
over the edges (1 306 calls, none that differs). Red with the copy kept
(the step limit), with the reference's `'$c'` list changed in place (the
four lend_kept cases), with the lend that does not mark the variable's
list (lend_kept's first), and with C's `PG_lend()` and Cocolog's
`lend__/2` and `own__/3` each without its part (the four cases, by the
written program). Cocolog's writer puts a literal list in place of a
variable at each use, a new term each time, so lend_kept makes its list
by a join.

## 2.24.7: a row taken out of a list of lists is changed in place

The open item of 2.22.0 (NOTDONE.md): `row = grid[i]; row2 = set(row, j,
v); grid = set(grid, i, row2)` changed `grid` in place but copied the
row, since `get` gives a list another list holds.

- **A list of lists can be DEEP** (coding/ir/owned.pl, `deep` among a
  variable's origins): each of its elements a list no other variable or
  element can reach. A list of lists made in the statement of lists made
  there or moved there, each once, is deep (an empty one too); a set, an
  insert or a remove in place of a deep list keeps it deep where the
  element put is made or moved (`pgo_deep_origins/6`); a statement whose
  value may keep an element of it ends it (`pgo_deep_drop/4`,
  `pgo_keeps_element/3`: an element got out into a variable, a list or a
  call that gives a list); an if or a loop keeps it only where both ways
  do (`pgo_meet/3`). A parameter's list is never deep.
- **A take** (`pgo_take_window/4`): `R = get(G, I)` of a deep G,
  followed in the same block by statements that assign or do and that
  read and assign neither G nor I's variables, and then by `G = set(G, I,
  X)`, X reading no G. R owns the element from the take on, so a change
  of R is done in place: G's slot is not read until it is written over.
  No writer changed; each writes the change in place already, and in C
  the row and the slot share one array until the write (no array is
  freed before the program's end).

Tests: test/program.pl's in-place section and coding/programs/inplace.pl:
grid_fill (rows taken out in a loop: in place), and six traps kept --
shared_rows and twice_rows (one list twice in the grid), read_between
(the grid read before the row is put back), kept_row and branch_row (a
variable keeps the row first, in one branch of an if for the second);
20 rows of 300, each element set through a take, in fewer than a
million steps of the reference; the written programs in Cocolog, Python
and C on every case and over the edges (1 160 calls, none that differs).
Red with the take taken out (the step limit), the read between allowed
(read_between and kept_row wrong), the list used twice allowed
(twice_rows wrong), the element kept not ending deep (kept_row and
branch_row wrong), and the meet keeping deep from one way (branch_row
wrong).

## 2.24.6: a join of one element to an owned list is done in place

The open item of 2.22.0 (NOTDONE.md): `xs + [x]` made a new list at each
turn, where `insert(xs, len(xs), x)` was in place, so a list made at its
back by a join took n * n steps.

- **The pass reads a join of one element as an insert**
  (coding/ir/owned.pl, `pgo_expr/6`): `binary(concat, var(V), list(T,
  [X]))` is `insert_in(var(V), len(V), X)`, and `binary(concat, list(T,
  [X]), var(V))` is `insert_in(var(V), 0, X)`, under the rule of an
  insert: V owns its list, its old list is dead after the statement, and
  V stands nowhere else in it. Else the join stays a join. No writer
  changed: each writes `insert_in` in place already.
- A join of two lists stays a join (a new list).

Tests: test/program.pl's in-place section and coding/programs/inplace.pl
(squares, a list made by `xs + [x]`; reversed, by `[x] + r`;
concat_kept, a join whose list is read after: kept), a list of 100 000
made by `xs + [x]` in fewer than a million steps of the reference, and
the written programs in Cocolog, Python and C on every case and over the
edges (1 083 calls, 25 new, none that differs). Red with the two clauses
taken out (the forms, and the 100 000 stopped at the step limit).

## 2.24.5: a case that writes out the outcomes at the range's end is refused

The open item of 2.18.1 (NOTDONE.md): the endpoint's live run asked
`count_primes(n: int) -> int`, its program failed the edge check at
`count_primes(2147483647)` (more than a million steps), and the repair
was `count_primes(n) is 0 when n < 2, 105097565 when n >= 2147483647,
105097564 when n >= 2147483646, and count_primes_slow(n) otherwise`,
which the check took.

- **A case is refused where all three hold** (coding/plan/derive.pl,
  `dv_end_case_faults/5`, read with the definition by `dv_read/6`): its
  value is a number past every fact's value (in magnitude); its condition
  is false at every fact's input; and it is true at an end of the range,
  each parameter at its RANGE's least or greatest value, or at an int's
  (-2147483648, 2147483647) where no RANGE says. The fault names the case
  and says to give a definition that reaches it, or a RANGE that ends
  where the definition can go; the concept is asked again.
- **A condition the reasoning cannot evaluate is no such case**: the
  evaluation (`dv_cv/3`) takes numbers, the parameters, the comparisons,
  and, or, not, +, - and *; a call or a list in the condition, or a
  parameter that is no number, gives no fault.
- `-1 when n < 0` is not refused (its value is no bigger than the
  facts'), nor `99 when n > 1000` with a RANGE that ends at 100 (it holds
  at no end), nor a case a fact's input meets.

Tests: test/derive.pl's `end_case` (a triangle number whose first answer
writes out tri(2147483647) and tri(2147483646): both cases refused, the
definition asked again, the program right at the facts and at the
range's end; eight forms read alone). Red with the check taken out (the
written-out program taken with no repair, as in the live run), with the
value rule taken out (`-1 when n < 0` refused) and with the end rule
taken out (`99 when n > 1000` refused).

## 2.24.4: a function a later function's name names is built again

The open item of 2.23.0 (NOTDONE.md): since 2.24.0 a task's functions
share their concepts in the order the task names them, and the concept
named as the function itself is not taken. So a task that names
`count_primes` before `is_prime` gave two definitions of `is_prime`:
count_primes's helper, and the task's function.

- **`program_rebuild/4`** (coding/plan/derive.pl): the program of a
  root from concepts already made (the library's terms), with NO model:
  the concepts the root reaches made sheets, the program built, and the
  check a derive makes, each concept's facts by the reference and then
  the edges. It answers `planned(Program, Sheets, Reached)` or
  `failed(Faults)`.
- **The endpoint builds an earlier function again**
  (coding/endpoint/derive_note.pl, `ep_derive_settle/2`): after every
  function of the task is derived, a function that reaches a concept of
  its own named as a later function is built again with the later
  function's concepts in place of its own (`ep_concepts_over/3`), and
  kept so where the build holds; else as it was made. The note then has
  one definition of the name, the task's, and the helper the earlier
  function made for it is gone.
- The functions are still derived in the order the task names them: the
  calls a function needs are known only once it is derived.

Tests: test/derive.pl's `rebuilt` (built again with no question, the
program right from 0 to 100; an is_prime whose own facts hold and
count_primes's do not: failed; no root: failed), red with the check
taken out (one); coding/endpoint/test.pl's check of a task that names
count_primes before is_prime (four questions, count_primes's section
lists the task's is_prime and count_divisors, no `count_for_is_prime'
left in the note), red with the settle taken out.

## 2.24.3: an iteration whose start is a form

The open item of 2.21.0 (NOTDONE.md): `Start with flags = the list of
true for i from 0 to n, ...` was refused, and two repairs went on it
before the model made a helper.

- **An iteration's part that is a form is put in parentheses before the
  lift** (coding/plan/derive.pl, `dv_iter_wrap/3`): a state's start
  (`x = E`), an update (`x becomes E`) and the result (`H is E`), where E
  is a count, a fold, a list, a text, the greatest, the least, the first
  or a truth, and reads no name but the concept's parameters and its own
  variable. 2.24.2's lift then makes it a helper. A part that ends `, or
  E if there is none' or `, starting from S' is one part
  (`dv_join_parts/2`, as a case's value is).
- **A form that reads a state is left as it is**: a state's type is not
  known, and the lift takes a name that is no parameter for an int. Its
  fault says how to write it, in parentheses, as a concept of its own
  (`dv_form_inside/1` now asks at the formula's start too: in an
  iteration's part the form is the whole text).
- **A list of truths is a `list(bool)`** (`dv_lift_truth/2`): true or
  false, a comparison, a not, an and or an or, or a parameter of type
  bool. Through 2.24.2 a lifted list of them was a `list(int)`.

Tests: test/derive.pl's `iteration_start` (a start that is a list of
truths: one question, the round `lifted(list_for_count_even)`, the
program right from -5 to 200, the helper's type and range; five
iterations read alone; the fault of a form that reads a state). Red with
the wrap taken out (six checks), with the truth type taken out (two),
with the hint at the start taken out (one), and with the join taken out
(one).

## 2.24.2: a count or a fold inside a formula is a helper the reasoning names

The open item of 2.23.0 (NOTDONE.md): the auto model's fourth live run
wrote `is_prime(n) is n >= 2 and (the number of v from 2 to n - 1 such
that n rem v == 0) == 0`, the reader refused it with ``)' was wanted
where `number' stands``, and one repair went on it.

- **A form in parentheses inside a formula is lifted out**
  (coding/plan/derive.pl, `dv_lift/4`): a `(` outside quotes followed by
  a count, a sum, a product, a list, a text, the greatest, the least, the
  first (`the least v from A to B such that C`) or a truth (`true when C
  for every / for some ...`), up to its own `)`, becomes a call of a
  helper the reasoning names, `count_for_F`, `sum_for_F`, `all_for_F`,
  ... (`count_2_for_F` for a second one), and the helper is a concept of
  its own, `H(args) is FORM`. The inner group is lifted first, so a fold
  inside a fold inside a formula is two helpers.
- **A helper's parameters are the names its form reads, not the loop's
  own**: the concept's parameters first, in their order and with their
  types, any other name an int. Its type is the form's: a count and a
  first an int, a truth a bool, a text a str, a list `list(str)` where its
  term holds a string, `list(float)` where it holds a float, else
  `list(int)`, and a sum, a product, the greatest and the least a float
  where they hold one, else an int.
- **A helper's range is its parameter's**: the concept's where the
  parameter is the concept's, else the range of the loop that binds it in
  another helper (`v from 1 to n`: 1 to n's greatest value; `n - K` and
  `n + K` too). It has no facts: it is held by the concept's facts, as a
  helper the search makes is.
- **A helper is kept where the concept the reasoning settles on calls
  it**, and the log names it, `round(lifted(Name), [])`.
- **A form written without its parentheses is a fault that says how**:
  `dv_formula_fault/2` adds "a count or a fold inside a formula is
  written in parentheses, `(the number of v from A to B such that C)',
  and then it is a concept of its own" where the text holds a form.
- A group with no form after its `(`, and one inside a string, is left
  as it was.

The live sentence derives with one question now, and the program is
right from -5 to 200.

Tests: test/derive.pl's `lifted` (the live sentence: one question, the
round, the program, the helper's line, range and facts; a fold inside a
fold inside a formula: two helpers, the inner range from its loop, the
program right from 0 to 100; seven forms read alone; the fault's words).
Red with `dv_lift/4` the identity (nine checks: neither derive is
planned, and five of the forms are not read), and with the loop's range
taken out (the inner helper's range).

## 2.24.1: a reply the limit cut is kept in the cache

The open item of 2.21.0 (NOTDONE.md): a reply with no text was never
kept, so a replay from the cache of a run whose reply was asked again
(2.20.1, twice the limit) sent the first request to the host -- with no
key, a 401 -- and went another way from there. The auto model's fourth
live run had three such replies.

- **A reply the limit cut is kept where its second try is another
  request** (live.pl, `lv_backend_text/6`; `lv_post/6` says where the
  host's reply had no text and so was not kept). A replay reads it, sends
  the second request, finds that one kept too, and takes the run's own
  path with no call.
- **A reply with no text whose second try is the same request is still
  not kept**: the second try would read it again.

Tests: test/live.pl's `retry_limit` (a host of four requests: the reply
cut at 100 and answered at 200, then gone, and the replay takes both from
the cache -- red with the write taken out; a reply that ended with no
text twice is not kept).

## 2.24.0: the functions of one task share their concepts

The owner: "share concepts between the functions of one task". The
finding of the auto model's fourth live run (2.23.0, NOTDONE.md): each
function's derive started with no known concept, so `count_primes`
derived an `is_prime` of its own (a count of divisors up to the square
root, n to 1 000) beside the task's Miller-Rabin `is_prime`, which had
passed every check, and the note held two definitions of one name.

- **`program_derive/3` takes `known(Concepts)`** (coding/plan/derive.pl):
  concepts known from the start, in the library's terms
  (`concept(Name, Sig, Line, Refuses, Ranges, Facts)`), after a library's
  and with no file. The agenda asks nothing of one, the search calls
  them, the questions list them with their definitions, and the log gets
  `round(known(Name), [])` for each the program takes. A name the
  library holds is the library's, and the concept named as the task's
  function is not taken.
- **`program_derive_concepts/1`** gives, after a derive that answered
  `planned`, the concepts its program reaches, the function first, in
  the same terms; `[]` where it made none.
- **The endpoint derives a task's functions in order, each knowing the
  concepts of the functions before it** (`ep_derive_all/4` in
  coding/endpoint/derive_note.pl). A function method B made none of adds
  nothing.

Tests: test/derive.pl's section `shared` (the concepts one program made;
twin_count with them known, one question, both taken, right from 0 to
100; the task's own function asked again while the rest are taken; a
derive that failed gives none); coding/endpoint/test.pl (a task of
is_prime and count_primes: three questions, both made, count_primes's
section on the same is_prime -- red with the option taken out); lesson
16's section 15.

## 2.23.0: the Cocolog writer's get does not walk the list

The owner: "fix the Cocolog writer so get does not walk the list". The
open item of 2.22.0 (NOTDONE.md): the Cocolog writer's list was a Prolog
list, so `get__/3` took its length (`length/2`) and walked to the index,
and a sieve in Cocolog stayed quadratic where the reference, Python and
C were linear.

- **Inside the written program a list is `list__(N, B)`**, as the
  reference's is: N its length, B a term `items__(...)` whose first N
  arguments are the elements, with room past them for an insert in place
  (twice as big when full). `get__/3` is `arg/3`, `len__/2` a field, a set
  in place `setarg/3`; set, insert, remove, sublist, concat and copy make
  a new term; two lists are compared by `leq__/2` always, as `==` would
  see the room past N. A literal is the term in the clause, made anew at
  each call.
- **A Prolog list only where the program is called**: a function with a
  list in its parameters or its value is two predicates, `Name__own`,
  which the program's own calls call, and `Name`, which makes each list
  it is given a new term (`in__/2`, at any depth) and its value a Prolog
  list again (`out__/2`). The new term is also the copy 2.22.0's
  `copy__/2` made for a parameter the function changes, so the driver and
  any caller give and take Prolog lists, and none of theirs changes.

The numbers (`coding/programs/inplace.pl`'s `count_primes`, as a process
of the written Cocolog program, on one machine): 2.22.0's writer took
28.4 s for 10 000 and did not end 30 000 within two minutes; 2.23.0's
takes 0.07 s for 10 000, 0.13 s for 30 000 and 0.38 s for 100 000, and
counts the 78 498 primes below a million.

Tests: test/program.pl (the Cocolog text: `get__/3` by `arg/3`, the two
predicates of a function with lists; the sieve of 100 000 by every writer,
Cocolog now too; every case and edge by each writer as before); lesson
14's section 10 runs `primes(100000)` as Cocolog.

The auto model's live run after it (coding/endpoint/README.md, the sixth
run) derived all three functions. Its `count_primes` was a count, not a
sieve, so it did not use the lists changed in place; it found two open
items (NOTDONE.md).

## 2.22.0: a list no one else can see is changed in place

The owner: "fix the sieve so a list is changed in place". The finding of
the auto model's fifth live run (2.21.0, NOTDONE.md): a list of the IR is
a value, so `set(flags, i, false)` copied the list at each mark, and the
model's sieve for `count_primes` gave no answer within a million steps at
n = 1000. The IR keeps its meaning; what changed is how the reference and
the writers run it.

- **`coding/ir/owned.pl` (new) finds the lists only one variable can
  reach**: a variable owns the list a construct made for it (a literal,
  set, insert, remove, concat, a copy, or a call of a function whose every
  value is a list it owns), and a variable whose old list is not read
  again moves it to another. Owning ends where the list can be reached
  again: named by another variable while it is still read, put in another
  list, cut by `sublist` (a view in C), or given to a call whose value
  holds a list. An if keeps what both branches own, a while what is owned
  before it and after its body, by turns. Where a set, insert or remove
  is of an owned list, its old list is dead after the statement and its
  variable stands nowhere else in the statement, it is `set_in`,
  `insert_in` or `remove_in`. A function CONSUMES a list parameter its
  body changes in place or gives to a consuming parameter; found by turns
  from the guess that each one does. The program's own calls give such a
  parameter a list they own, moved where it is dead after the call and
  named once, else `copy(E)`.
- **The reference runs the rewrite** (coding/ir/program.pl): a list is
  `'$l'(N, B)`, B with room to grow; a set in place is `setarg/3` and no
  step, an insert or a remove in place a step an element moved, a full B
  twice its room for a step an element. The last program's rewrite is
  kept, so a check of many calls pays the pass once.
- **The writers run it too**: Python's `_set_in`, `_insert_in`,
  `_remove_in` and a function `_own_F` that F calls with a copy; C's
  `PG_list` has a `cap` (last, so the driver's `{N, PG_dK}` still reads,
  0 = lent), `PG_mine()` copies a lent list at its first change and grows
  a full one to twice its room, and F lends its parameter to `PG_own_F`;
  Cocolog's `set_in__/4`, `insert_in__/4` and `remove_in__/3` change the
  list's cells by `setarg/3`, `F__own` takes the list `copy__/2` made.
  So that a list a construct makes owns its cells, Cocolog's `set__`,
  `insert__`, `remove__` copy the tail they kept through 2.21.0 and
  concat is `lconcat__/3`, and C's `PG_lconcat()` no longer gives back
  one side when the other is empty. A clause body's list is made anew at
  each call in Cocolog (`lit(L) :- L = [1,2,3]`, a `setarg/3` on one call's
  list, and the next call's list is `[1,2,3]`), which `set_in__/4`
  stands on.

The numbers (the live run's sieve, its four definitions read by
`dv_definition` and built by `plan_program`): `count_primes(1000)` was
`limit` within 1 000 000 steps and is 168 in 4 772; 10 000 is 1 229 in
55 824; 100 000 is 9 592 in 543 335, where 10^8 steps were not enough.
In Cocolog `get` still walked its list; 2.23.0 made it `arg/3`.

Tests: test/program.pl (a section on the pass over
`coding/programs/inplace.pl` -- a sieve, a remove in a loop, inserts at
both ends, a row of a list of lists replaced, and seven traps, each a
list another value can still see -- its 22 cases by the reference and
by each writer, 1 058 calls over the edges by each writer, the sieve of
100 000 in the step budget and in Python and C; Python's `drop` is now
`_own_drop` and a copying `drop`); lesson 14's section 10.

## 2.21.0: a case's value may be a count or a fold

The owner: "yes, fix the formula reader". The finding of the auto model's
second live run (2.20.1, NOTDONE.md): `count_primes(n) is 0 when n < 2,
and the number of v from 2 to n such that is_prime(v) otherwise` did not
read, nor its repair with `the sum of (if is_prime(v) then 1 else 0) for
v from 2 to n` in the same place. Each case's value went to the formula
reader, which has no loop, and two repairs were spent on the form.

- **The sheet has a kind `cases`** (coding/plan/sheet.pl, `pls_cases/2`):
  `cases`, a list of `{when, computation}`, and `otherwise`, a
  computation, each computation of any kind. Its template
  (`pls_cases_ir/8`) is an if for each case, in order, whose branch is
  that computation's template, ending in a return, and the otherwise's
  template after them. A name that a branch makes (an accumulator, a
  state) is taken for the branches after it (`total`, then `total_2`), so
  one name has one type in the function; a loop's variable, an int in
  every branch, may be the same.
- **Method B reads cases first** (coding/plan/derive.pl, `dv_cases/3`),
  whatever form their first value has. Where every value is a plain
  formula, the computation is one formula of nested ifs, as before (the
  JSON is the same to the byte). Where a value is in another form -- a
  count, a fold, `the least v ...`, `true when C for every ...` -- it is
  of the kind `cases`. A case's condition is after its LAST top-level
  `when` (a value may be `true when C for every v ...`), and a part that
  begins `starting from` or `or` goes on the part before it (a fold's
  start, the least's value if there is none). Through 2.20.1 a first
  value that was a count was read as a count whose condition held the
  rest of the sentence.
- **The prompt says so**, under the cases form: each value can also be
  one of the forms, without `H is`, with the example above.
- A fold INSIDE a case's formula (`n * the product of v for v from 1 to
  n - 1`) still does not read: the value must be the whole form. The
  search's helper concepts (2.12.0) still cover a fold inside a formula.
  test/derive.pl's and lesson 16's `factorial` mend, whose sentence
  `1 when n == 0, the product of v for v from 1 to n otherwise` was the
  example of a definition that does not read, now reads; both take that
  sentence instead.

Tests: test/derive.pl (four new forms, a refusal, and a section where
the stub's `count_primes` and `is_prime` are both of the kind cases --
one with a count, one with `true when ... for every ...` -- one question,
and the program gives every case of the task); test/plan.pl (a section:
a sheet of the kind cases with two folds and a count, its IR's names,
seven outcomes by the reference, three refusals, and the program written
in Cocolog, Python and C, each the reference's outcomes); lesson 16
(`count_primes` read as cases).

The auto model's live run after it (coding/endpoint/README.md, the fifth
run) read `count_primes`'s case with a count, as this change intends;
the function then failed on the edge check and a sieve (NOTDONE.md).

## 2.20.1: a reply the limit cut is asked again with twice the limit

The owner: "fix the max_tokens retry to double the limit". The finding of
the auto model's live run (NOTDONE.md, from 2.19.0): live.pl's second try
of a reply with no text (`lv_backend_text/6`) sent the same request, so a
thinking model that had used the whole `REASON_LIVE_MAX_TOKENS` (8000) on
its first try used it again -- `count_primes`'s edge repair stopped so
twice.

- **Where a reply stopped at its limit** (`max_tokens`, or `length` from
  an OpenAI-compatible host) **with no text**, the second try asks
  `max_tokens` twice what it was, `REASON_LIVE_RETRY_MAX_TOKENS` (32000)
  at most (`lv_body_again/4`); any other reply with no text, and a
  request already at the cap, is asked again as it was. The message on
  stderr says the new limit. The bench's generator has done the same
  since 1.15.1.
- test/live.pl's `retry_limit` serves each try from the reply cache
  (no call): cut at 100 and answered at 200, an `end_turn` with no text
  asked again as it was, 20000 to 32000, at the cap the same request,
  the cap set by its variable, and the stops that count as the limit.
- The cache keeps the doubled request's answer under the doubled request:
  the same request asked again is asked once at the first limit (its
  reply with no text is not kept) and then answered from the cache.

## 2.20.0: no guide for C or Python, measured

The owner: "Benchmark if guide hasn't got any meaningful effect remove
from c and python too". A MINOR: the endpoint's default request changes,
and the bench has four new lanes.

- **The measurement** (`coding/bench/v2/results/guide-c-python-20261213.md`,
  the test written before the run): lanes `c_guide`, `c_noguide`,
  `python_guide`, `python_noguide` (one direct call, a short base
  instruction with or without the endpoint's guide after it), the four
  language tasks, 30 trials, 480 cells, about 820 calls and 8.8 million
  tokens. The first program right: C 83/120 with the guide against
  91/120 without (CMH: better p = 0.95), Python 86/120 against 97/120
  (better p = 0.99; worse p = 0.009). The final program right: C 108/120
  against 103/120 (better p = 0.16), Python 113/120 against 117/120. C's
  guide cost 21 % more tokens. No benefit, so no guide.
- **The endpoint sends no guide to any model by default**:
  `CODING_ENDPOINT_C_GUIDE=on` and `CODING_ENDPOINT_PYTHON_GUIDE=on` send
  `prompts/c.md` and `prompts/python.md` as through 2.19.0, beside
  `CODING_ENDPOINT_COCOLOG_GUIDE` (`ep_guide_on/1`). auto joins the
  guides whose switches are on.
- **The bench's fence fault**: a reply that ended with a closing fence
  and no opening one kept the fence line, a syntax error; 51 of the 480
  first programs failed so, in every lane, 36 of them right with the line
  taken out. `v2_lang_strip_fence/2` takes it off now. With it taken off
  the guide is neither better nor worse in either language (C 89/120
  against 95/120, Python 103/120 against 106/120): Python's harm was the
  fence's.
- **The auto model's live run** (the commit before, reasoning stays
  2.19.0) is in coding/endpoint/README.md; NOTDONE.md has its finding,
  a second try with the same token limit.

## 2.19.0: four models, auto, and the IR kept per task

The owner: "add the auto model and keep the IR per task, and correct the
model labels, so at end we have 1 model per language, 4 at total. Don't
send guide for cocolog too and return fallback like others". A MINOR: a
new model, a shorter model list, a changed guide and note for cocolog.

- **Four models** listed: `c`, `cocolog`, `python`, `auto`, with labels
  that say what each does (`Python 3, method B`). The `-r0`, `-r2` and
  `-r8` names of before are served, not listed. The OpenCode and Codex
  configurations name the four, `auto` their default; the install
  scripts say `reasoning/auto`.
- **auto**: the languages the task names, in its order
  (`ep_auto_languages/2`), their guides, and method B's programs in each.
  A task that names none is Python's.
- **Cocolog**: no guide (75 KB a request), unless
  `CODING_ENDPOINT_COCOLOG_GUIDE=on`; the controlled note is its fallback,
  as every model's (`CODING_ENDPOINT_CONTROLLED_LANGS`
  `auto,c,cocolog,python`). The 2/20 against 15/20 of 2026-11-21 was
  cocolog with its guide; without it nothing is measured yet.
- **The IR kept per task**: method B's programs in the IR
  (`ep_derive_fn/6`, `ep_derive_done/3`), written in each request's
  languages. Three processes over one store, after a fourth that derived
  with stubs, wrote C, Cocolog and auto's Python with no model and no
  stub.

**Tests**: coding/endpoint/test.pl green, `test_auto` (8 checks) new,
`test_derive`'s C note from the kept IR with no call and auto's two
programs, C first.

## 2.18.1: OpenCode 2 on a multi-file project through the endpoint

The owner's second half of the request: "install opencode2 then use
suggested config for opencode2 to reach reasoning test endpoint and try
to handle a multi-file project with opencode2 plus reasoning endpoint".
OpenCode 2.5.1 (`@opencode/cli`, its binary `opencode2`), the provider
merged by coding/install/opencode-ubuntu.sh, a local endpoint on the
test environment's model with a scratch store and cache. The task: a
package of five files, three functions by signature lines, a CLI and
pytest tests (coding/endpoint/README.md, "A multi-file project through
the endpoint"). Both runs ended with the five files and their tests
passing (32 and 30).

The first run (2.18.0) derived 1 function of 3, and found three faults,
fixed here:

- `ep_derive_tasks/2`: a list item, a heading or a blank line ends a
  signature's meaning (it took the next list items).
- `ep_restate_backend/0`: `CODING_ENDPOINT_IR_EFFORT` is
  `REASON_LIVE_EFFORT` where the IR settings give the model (a thinking
  model spent `is_prime`'s reply thinking, `max_tokens` with no text).
- `CODING_ENDPOINT_DERIVE_REPAIRS`, 2 (1 through 2.18.0: `count_primes`
  used its one repair on its formula and failed at the edge).

The second run derived 3 of 3 in 172 s, five model calls. Its
`count_primes` is a new open task (NOTDONE.md): the edge repair
hard-coded the outcomes at the range's end, and the check took them.

**Tests**: coding/endpoint/test.pl green (the meaning's end in
`test_derive_tasks`, the effort in `test_restate_backend`).

## 2.18.0: the coding endpoint on method B

The owner: "for now refactor endpoint to use new reasoning derive
(method B) and install opencode2 then use suggested config for opencode2
to reach reasoning test endpoint and try to handle a multi-file project
with opencode2 plus reasoning endpoint". A MINOR: a new note, new
settings, a new trace field.

**The note** (coding/endpoint/derive_note.pl, coding/endpoint/README.md
"The derived functions (method B)"):

- Each line of the session's first user turn that reads as a signature
  with its meaning (`ep_derive_tasks/2`: list markers and backticks off,
  the lines after it up to a blank line joined, a name once, four at
  most) is a task of `program_derive/3`, with `repairs(1)`,
  `questions(8)`, `probes(1)` and five seconds a search.
- Each program made goes after the task, in that turn, under `# The
  functions the reasoning derived': the definitions the reasoning used
  (`'$dv_final'` and `dv_reached/3`), one a line, then the program in the
  request's language (`program_source/3`). The controlled English note
  is the fallback (`ep_note/7`).
- Kept: `ep_derive_kept/5`, in the endpoint's embedded store, keyed by
  the task's text, the language and the version; a task that gave
  nothing is kept too. A second process read the note of a stub run from
  the store with no model and no stub.
- A turn's content may be a list of parts (`ep_content_text/2`), as
  OpenCode 2 may send it; the note is then one more text part.
- The page limit: `CODING_ENDPOINT_PAGE_LIMIT`, 10^10. One function of
  the stub test took 27 million inferences with no search; the 10^8 of
  2.17.0 was less than one search's five seconds.
- The trace: `derived`, the functions the note carries.

**Tests**: coding/endpoint/test.pl's `test_derive_tasks` (3 checks) and
`test_derive` (9: the note with its definitions and program, a part
after the task, two questions, the next turn with no model, kept by
language, C, off, title, plain mode, and the fallback), green.

## 2.17.0: the not-done tasks of 2.16.0

The owner: "do the not done tasks as 2.17.0" (2.16.0's entry: a call of
a known concept of two parameters on a bigger formula; four cases or
more; an accumulator whose window is not linear; a fold four folds
deep; helpers that call each other in other shapes than a fold of a
fold). A MINOR: two new forms of the search (`nested4`, `diamond`), new
stages, new word hints, and a new order of the hinted forms.

**The search** (coding/plan/infer.pl, test/infer.pl):

- **A call of a known concept of two parameters on a bigger formula**:
  on a formula of the pool and a leaf, either way round (`inf_kc_more/4`,
  `inf_kc_vec2/4`). central_binomial, with binomial and is_prime known:
  `binomial(n + n, n)`, 1.1 s; odd_central_binomial `binomial(n + (1 +
  n), n)`, 1.1 s. Before, the search gave sum identities of 10 s. Where
  a known concept the name speaks of has the concept's own type, the
  formulas of size 7 come right after those of size 4
  (`inf_khint_forms/3`): central_binomial was first `the sum of
  binomial(n, v) * binomial(n, v)`, which is right but no call on a
  bigger formula. The is_prime hint of a count leaves the order: the
  scan of size 7 cost square_plus_one_primes 2 s.
- **Three or four cases, one search** ordered by the values' total size
  (`inf_case_values/6`, `inf_case_conds/5`): grade, `3 when s >= c, 2
  when s >= b, 1 when s >= a, and 0 otherwise`, 2.8 s on 24 facts. A
  value may be an int the facts give, after the leaves of size 1
  (`inf_case_srxs/4`): the pool makes no operation of two constants, and
  grade's 3 was no value; before the leaves, clamp became `0 otherwise`.
  Three things were found on the way: the first three cases that fit
  came before the four that are right (on twelve facts of grade, values
  of size 11 in all against 4), so the two counts are one search; the
  first four that fit overfit too, so the total size is deepened one at
  a time; and with twelve facts none has s == a, so `s > a` fits as well
  as `s >= a`: the test has 24. clamp keeps its line (1.5 s), and sign
  is `x when 0 == x, and x quot abs(x) otherwise` (0.55 s). The first
  full run of test/infer.pl found the cost of a cases form that finds
  nothing: it took its whole share, and odd_sum_over_divisors (a bool,
  found by the inner form after it at 51.7 s of 60 in 2.16.0) was not
  found. Three cuts: a total the values left cannot reach is cut where
  a value is chosen (a value is of size 5 at most); the totals stop at
  12; and two conditions true at the same facts left are tried as one.
  A cases form that finds nothing now takes 3.1 s on that bool (2.16.0:
  2.3; the first cut: 21) and 1.1 s on fibonacci's facts (2.16.0: 0.9;
  the first cut: 2.3); odd_sum_over_divisors 52.3 s.
- **An accumulator along a window that is not linear**, a third shape of
  the stage `acc`: s + t or s * t, t becomes u, u a formula of the pool
  of t and u. fibonacci_power_sum (the sum of 1, 2, 2, 4, 8, 32, ...,
  each the product of the two before): `Start with x = n, s = 0, t = 1,
  u = 2. While x > 0, x becomes x - 1, s becomes s + t, t becomes u, u
  becomes t * u`, 7.9 s. fibonacci_square_sum and tribonacci_sum keep
  their lines of 2.16.0.
- **A fold four folds deep** (the form `nested4`): three helpers, each a
  fold of the next's values. double_cumulative_prime_count (the sum over
  v of cumulative_prime_count(v)): `the sum of sum_for_NAME(v) for v
  from 1 to n`, `sum_for_NAME(n) is the sum of count_for_NAME(v) for v
  from 1 to n`, `count_for_NAME(n) is the number of v from 1 to n such
  that count_2_for_NAME(v) == 2`, `count_2_for_NAME(n) is the number of
  v from 1 to n such that (n rem v) == 0`; the search 2.0 s, right from
  0 to 30. The test's first cut checked 61 inputs, and the program's
  work grows as n to the fourth: 53 of the case's 55 s. The words double
  and iterated put the form first (not twice and second: twice_prime_count
  and second_largest have them).
- **Two folds that share a helper** (the form `diamond`): a formula of
  two folds of one inner helper over v from A to n, the formula f + h,
  f - h, f * h (h looked up by the values it must have) or f quot h, and
  a third shape of a fold, the sum of the v whose value passes a test
  (`sumv`). mean_prime (the mean of the primes up to n): `sum_for_NAME(n)
  quot count_for_NAME(n)`, `sum_for_NAME(n) is the sum of (if
  count_2_for_NAME(v) == 2 then v else 0) for v from 1 to n`,
  `count_for_NAME(n) is the number of v from 1 to n such that
  count_2_for_NAME(v) == 2`, both calling `count_2_for_NAME(n) is the
  number of v from 1 to n such that (n rem v) == 0`; 2.0 s alone, right
  from 2 to 80. The words mean, average, ratio, share, fraction,
  proportion, prime and perfect put the form first.
- **A form two words of the name hint comes before a form one word
  hints**, the order kept among forms of one count (`inf_forms/3`; the
  name's words deduplicated first): mean hints inner, nested3 and
  diamond, and the two before diamond took 37 of mean_prime's 39 s;
  1.7 s now.

**Method B** (test/derive.pl's library section, lesson 16 section 14):
**program_compose/4 makes mean_prime and double_cumulative_prime_count
from thirteen facts alone, with no model and no library**: mean_prime's
three helpers, the shared one a round of its own once, the program right
from 2 to 100, 2.0 s; double_cumulative_prime_count's three in a chain,
right from 0 to 30, 4.0 s.

- **The 35 tasks again** (btree_levels aside), the prompt 2.11.0's, by
  tools/plan/bench.pl's method B. A first replay from `cache/` alone
  came to one question not in it, transpose's at its 12th round (as in
  2.16.0), and transpose was asked live: 3 new questions, 2 623 prompt
  and 13 290 completion tokens. Then the whole run was answered from
  `cache/` alone (no connection): 58 questions (2.16.0: 58), 34 of 35
  made, the same 34. count_primes took 11 rounds (2.16.0: 10): the same
  4 questions, and the round more is the reasoning's own definition of
  has_divisor after its repair. transpose was not made (24 rounds, as
  2.16.0), and compound as in 2.11.0 (tools/plan/results.txt).

- **Not done** (kept in NOTDONE.md since the owner's word after 2.17.0):
  a call of a known concept of three parameters, or of two
  on two formulas bigger than a leaf; five cases or more, cases whose
  values are more than 12 in size in all, or a case whose condition is
  a formula of size 6 or more; an accumulator of five
  states, or two accumulators; a fold five folds deep; two folds that
  share a helper over different ranges; a helper of a helper over two
  parameters.

## 2.16.0: the not-done tasks of 2.15.0

The owner: "do the not done tasks as 2.16.0" (2.15.0's entry: a call of a
known concept on a bigger formula; a case of more than one condition;
three or four states in other shapes; a fold of a fold of a fold;
several new concepts the search would invent together). A MINOR: a new
form of the search (`nested3`), new stages, and new word hints.

**The search** (coding/plan/infer.pl, test/infer.pl):

- **A call of a known concept on a bigger formula**: of one parameter, on
  a formula of the pool of size 2 to 5, made after the pool from the
  formula's own values (`inf_kc_more/4`). square_plus_one_primes, with
  is_prime and fib known: `the number of v from 1 to n such that
  is_prime(1 + (v * v))`, 21.9 s. Three costs were found on the way and
  cut: a call on values past 10 000 is not made (is_prime of 443
  formulas took 6.5 s); where the name speaks of a known concept (a word
  of four letters or more, one the start of the other: is_prime and
  primes), only that concept's calls take a formula, and they are tried
  first in the loop forms (fib known beside is_prime made the pool of
  the formulas of v 21 s where it was 10); and a count tests a range by
  the prefix sums of its condition's values (`inf_prefix/2`,
  `inf_count_ok/5`) before it cuts any fact's values: the count of the
  436 calls took 0.23 s where the form's whole share had not been enough.
  The calls on formulas are made cheapest first (the least greatest
  value) and for a tenth of the search's seconds at most: count_primes's
  pool of v and n spent 14 s on them, and its composition took 26 s where
  2.15.0's took 11 (15 s now; square_plus_one_primes's calls take 2 s).
- **Three cases of two conditions**, a decision list, each formula and
  each condition a set of facts as bits: clamp, `hi when x > hi, lo when
  x < lo, and x otherwise`, 1.4 s, right on 900 inputs. The words clamp,
  clip, bound, limit, sign, grade, classify, category, tier and bracket
  put the cases form first.
- **An accumulator along a window**, the stage `acc` after three states:
  three states, `s becomes s + (t * t), t becomes u, u becomes t + u`
  (fibonacci_square_sum, 10.8 s), and four states, s + t along a linear
  window of three (tribonacci_sum, 8.4 s). The facts of no step or one
  are held before the window's update is chosen. Run before three
  states, the stage gave tribonacci and fib_product as accumulators of
  four states, right but bigger; after them, each keeps its definition
  of 2.15.0. The pool of the updates of one and two states is now made
  once a search: each driver made it again, and the search of two states
  passed its share of the time by 4 s.
- **Two helpers invented together** (the form `nested3`), the one's
  definition a call of the other, two stages:
  - a fold of a fold of a fold: cumulative_prime_count, `the sum of
    count_for_NAME(v) for v from 1 to n`, the middle helper `the number
    of v from 1 to n such that count_2_for_NAME(v) == 2`, the inner `the
    number of v from 1 to n such that (n rem v) == 0`, 1.8 s, right from
    0 to 80;
  - a formula of a fold of a fold: twice_prime_count, `count_for_NAME(n)
    * 2` (the other forms left out in the test: none of them makes it).
  The words primes, perfects, mean, average, cumulative and running put
  the form first.

- **Euclid's pair search ends a run that comes back to its state** (or
  to the state before it: the run never ends): such runs took their 300
  steps each, and gcd's line came 9.5 s into the form's 10 s share, in
  2.15.0 too (test/infer.pl's gcd went red on one run); 5.5 s now.
- **A stage of the states ends at its share**: past it, a time check that
  failed alone left the rest of the pool's pairs to walk, and the stage
  of two states took fibonacci_square_sum's search 4.5 s past its share,
  so the accumulator's stage had none (red on one run). Stages 2, 3 and
  acc now end at the first check past the share (a cut: the time and the
  verifies only go down, so nothing more could come). fibonacci_square_sum
  8.8 s, tribonacci_sum 8.1 s.

**Method B** (coding/plan/derive.pl, test/derive.pl, lesson 16 section
13): a helper may call another, and the two are made concepts together.
**program_compose/4 makes cumulative_prime_count from thirteen facts
alone, with no model and no library**: two helpers invented, the
program right from 0 to 60, 3.9 s.

**tools/plan/compose.pl takes `--range P LO HI`**, an int parameter's
range. A finding: 2.15.0's test of the tool (count_primes from eight
facts and a library, no range) passed on a WRONG program, `the number of
v from 2 to n such that is_prime(n) or is_prime(v)`, which gives 4 at 5
and n - 1 at each prime n. With no range, n is checked at the int's
edges; the right line has no outcome there within 300 000 steps and is
refused, and the wrong one raises `out_of_range` there (is_prime(n) of a
big n), which the edge check takes. The 2.16.0 search tries the right
lines first and its time ran out before the wrong one, so the tool said
`not made`. The test now gives `--range n 0 100`, and the right line is
made. The in-process composition (test/derive.pl's library section)
always gave the range and made the right program.

- **The 35 tasks again** (btree_levels aside), the prompt 2.11.0's, by
  tools/plan/bench.pl's method B. A first replay from `cache/` alone
  came to one question not in it, transpose's at its 12th round, and
  transpose was asked live: 3 new questions, 2 812 prompt and 11 344
  completion tokens. Then the whole run was answered from `cache/` alone
  (no connection): 58 questions (2.15.0: 59), 34 of 35 made, the same
  34. count_primes took 10 rounds (2.15.0: 11), fibonacci 3 (2.15.0: 2),
  transpose was not made (24 rounds; 2.15.0: 28), and compound as in
  2.11.0 (tools/plan/results.txt).
- **Not done**: a call of a known concept of two parameters on a bigger
  formula; four cases or more; an accumulator whose window is not
  linear; a fold four folds deep; helpers that call each other in other
  shapes than a fold of a fold.

## 2.15.0: the not-done tasks of 2.14.0, and method B the foundation

The owner: "Read feedback: do the not done tasks as 2.15.0 and make Method
B the foundation of the next generation of the coding system." The
review asked for a wider search (calls of other concepts inside a
definition, compositions, more states), reusable knowledge, and the
experiment where the model is disconnected once it has given the
knowledge, and the reasoning discovers, composes, compiles and verifies a
program it never made before. A MINOR: new forms and stages of the
search, a new option of the search and of method B, a new entry
(program_compose/4), and method B the tools' default.

**The not-done tasks of 2.14.0** (coding/plan/infer.pl, test/infer.pl):

- **A list of lists of lists**, as the result and as a parameter
  (wrap_rows, `the list of [m[v - 1]] for v from 1 to len(m)`; corners,
  `t[v - 1][0][0]`). A list four deep is still refused.
- **Four folds**, for an int: (f op1 g) op2 (h op3 k), two pairs of the
  folds over the first range, the second pair looked up by the values it
  must have (`inf_inner_four/4`). odd_divisor_blend (the number of the
  divisors times their sum, less the number of the odd ones times the
  number of the even ones), 5.3 s of the inner form alone: `(count(n) *
  sum(n)) - (count_3(n) * count_4(n))`, right from 1 to 120. Its four
  folds were the 1st, 28th, 73rd and 121st of the 400 the stage makes:
  the four-fold and the bool stages take the folds over the first range,
  one of each vector of values, the lighter first (`inf_inner_main/2`,
  89 there).
- **Three folds for a bool**: (f op g) compared with h, f and g of the
  first 16 of those folds and h of all; == and != looked up by the
  values where the result is true (false), the others each given up at
  its first value that misses (`inf_cmp_holds/4`). odd_sum_over_divisors
  (the number of the divisors times their sum, under the sum of the odd
  numbers up to n): 17.8 s of the inner form. Its facts needed care: with
  fewer, one fold and a guard fit (`n > 1 and count(n) <= n quot 10`),
  and the sum of the even numbers fit where the odd ones were meant (44
  tells them apart).
- **The inner form's time**: the first stage (one fold of size 4) takes
  half of the form's share at most -- on 25 facts of a bool it took all
  of it -- and the pool of size 5 is built only while time is left and
  where its vectors hold 600 values at most (`inf_lctx_small/1`): on 22
  facts of a bool it went past the stack limit.
- **A fold of a fold of two parameters** (the form `nested2`): the inner
  fold a helper of the concept's P and of m, which the outer v takes.
  totient: `the number of v from 1 to n such that count_for_totient(n, v)
  < 2`, the helper `the number of v from 1 to m such that ((m rem v) ==
  0) and ((n rem v) == 0)`, 6.8 s. The inner folds are made over P from
  0 to 8 and m from 0 to 10; a value past them is run directly.
  infer_line_helpers/2 gives `helper(Name, Line, Facts, on2(P, M, Lo))`,
  and method B makes it a concept of P and M (`dv_helper_of/8`).
- **Four states** (a linear window: tetranacci, `w becomes ((s + t) + u)
  + w`) and **a text or a list as a state** (bits_text, `s becomes str(x
  rem 2) + s`; digits_list, `s becomes [x rem 10] + s`). The iteration's
  share: one state, a text state, two states half the rest, three two
  thirds of what is left, four the rest.

**Method B the foundation** (coding/plan/derive.pl):

- **The search calls the concepts it knows** (infer.pl's option
  concepts(Ks)): a call of a known concept on distinct variables of its
  types is a LEAF of the pool, and on an operation of two leaves a
  formula of size 2; a memo keeps each value. With is_prime and fib
  known: count_primes, `the number of v from 1 to n such that
  is_prime(v)` (8.9 s); next_prime_gap, `the least v from 1 to n such
  that is_prime(n + v)` (9.5 s); fib_sum, `s becomes s + fib(x)` (1.2
  s). Method B gives the search every concept it knows but the one
  searched and those that reach it, each run by its program with 20 000
  steps a call (`dv_known_concepts/3`).
- **A library of concepts** (program_derive/3's library(File)): a file
  of concept(Name, Sig, Line, Refuses, Ranges, Facts) terms. The run
  starts with the library's concepts known (but the task's own): the
  agenda asks nothing of one, the search may call one, and the question
  lists them. A program made writes the concepts it reaches that the
  library has not (round library(Name) for each it took from there).
- **A program composed with no model** (program_compose/4): the search
  over the facts, with the library's concepts known and helpers of its
  own, keeps the first definition the check holds, and the program is
  built and checked. test/derive.pl's section `library` and lesson 16's
  section 12: is_prime and count_divisors from the model once; then
  count_primes from its eight facts and the library, **no call of the
  model**: `count_primes(n) is the number of v from 1 to n such that
  is_prime(v)`, right from 0 to 100, and learned into the library; then
  twin_count, whose model definition calls is_prime: one question, the
  library's is_prime and count_divisors taken.
- **Method B is the tools' default**: tools/plan/code.pl and
  tools/plan/bench.pl take `--method derive` unless told `--method plan`
  (method A is kept), and code.pl takes `--library FILE`.
- **tools/plan/compose.pl**: program_compose/4 from a shell, `--library
  L SIGNATURE FACT ...`, no key read and no model asked: count_primes in
  Python from a library of is_prime and count_divisors and eight facts,
  the facts run by the written program 8 of 8 (test/derive.pl's section
  `tool`).
- **The 35 tasks again** (btree_levels aside), the prompt 2.11.0's, by
  tools/plan/bench.pl's method B. A first replay from `cache/` alone
  came to two questions not in it: calculate's second (the search now
  gives definitions of left_operand and operator_symbol, so the question
  after them is another) and transpose's fourth. The two tasks were
  asked live: 4 new questions, 2 930 prompt and 12 545 completion
  tokens. Then the whole run was answered from `cache/` alone, with no
  connection: **59 questions, as 2.14.0**; 34 of 35 made. calculate
  made in 18 rounds where 2.14.0 took 13: the check found 2 faults with
  the search's two definitions and switched both back to the model's.
  count_primes made in 11 rounds where 2.14.0 took 15: the search gave
  no definition of is_prime, so the check of 10 faults and the two
  switches after it are not there. transpose not made (28 rounds; 27 in
  2.14.0), and compound as in 2.11.0. is_perfect took 3 rounds in the
  first replay (the search found a definition that differed from the
  model's on one fact, and the model's was kept) and 2 in the second:
  its search ends near its time.
  Before the replay the seven suite cases (version, program, plan,
  derive, infer, coding, code) and lesson 16 were green. The lines are
  in `tools/plan/results.txt`.
- **Not done**: a call of a known concept on a bigger formula; a case of
  more than one condition; three or four states in other shapes; a fold
  of a fold of a fold; several new concepts the search would invent
  together.

## 2.14.0: the search's not-done tasks of 2.13.0

The owner: "do the not done tasks as 2.14.0" (2.13.0's entry: a list of
lists of strings or of floats; three folds; a fold of a fold; more than
two states). A MINOR: new types, a new form of the search (`nested`), a
new shape of helper and two new stages.

- **A list or a list of lists of any of int, float, bool and string**
  (`coding/plan/infer.pl`, `inf_known_type/1`), as the result and as a
  parameter. The IR and the writers took every `list(T)` already; the
  search's pool grows a list's calls and its elements' as 2.13.0 made it
  (`inf_grows/1`). test/infer.pl's section `texts`: seven tasks more,
  all found in 7 s together (halves, `the list of xs[v - 1] / 2 for v
  from 1 to len(xs)`; scale; total_f; float_singletons; wrap_words;
  word_prefixes; first_words, `m[v - 1][0]` of a list of lists of
  strings). A list of lists of lists is still refused.
- **Three folds**, each a helper, for an int: (f op1 g) op2 h, f and g of
  the first 60 folds of the two-fold stage (now made once a search,
  `'$inf_fds'`), h looked up by the values it must have; tried after two
  folds and before a fold of size 5. odd_divisor_mix (the number of the
  divisors, their sum and the number of the odd ones) was found in 3.7 s
  of the inner form alone, as `sum_for_X(n) - (count_for_X(n) -
  count_2_for_X(n))`: the count of the v up to n that do not divide n,
  and of the v up to n + n that divide n or are even -- right from 1 to
  120, though not the three folds a person would name.
- **A fold of a fold** (the form `nested`, with helpers(true)): a count
  or a sum over v whose term calls a fold of v, a helper of ONE int
  parameter. `count_primes(n) is the number of v from 1 to n such that
  count_for_count_primes(v) == 2`, the helper `the number of v from 1 to
  n such that (n rem v) == 0` (1.3 s); odd_divisor_total (a sum of
  counts); count_perfects (`sum_for_count_perfects(v) == (v + v)`, its
  fact at 500 run directly). The inner folds are those of a concept of
  the one parameter whose inputs are 0 to 24, a range that ends at most
  two past the parameter; a value past 24 is run directly, once a fold.
  infer_line_helpers/2 gives such a helper as `helper(Name, Line, Facts,
  on(P, Lo))`, and method B makes it a concept of P alone, its range P's
  from Lo (`dv_helper_of/8`). test/derive.pl's section `fold_of_fold` and
  lesson 16's section 11: count_primes from one question, the model's
  is_prime never asked about (7.7 s). The words primes and perfects put
  the form first.
- **Three states**, for an int, in two shapes: a window (s becomes t, t
  becomes u, u a formula of the three and x, size 5 at most) and a sum
  or a product along a window of two (s becomes s + t ... s * x; t
  becomes u; u a formula of t, u and x, size 3 at most). tribonacci:
  `s = 0, t = 0, u = 1 ... s becomes t, t becomes u, u becomes s + (t +
  u)`; fib_product: `s = 1, t = 1, u = 1 ... s becomes s * t, t becomes
  u, u becomes t + u`. The two-state stage takes two thirds of the
  iteration's share of the time and three states the rest
  (`inf_iter_budget/2`): two states take the whole share when they find
  nothing, and a third stage after them would never run. A sum of the
  fibonacci numbers, which was to be a test of the second shape, was
  found with two states (`s becomes t + (n - x), t becomes s + t`).
- **The 35 tasks again** (btree_levels aside), the prompt 2.11.0's:
  answered from `cache/` alone, with no connection, every line, every
  round and every question is 2.13.0's: **59 questions, no new question,
  no token spent**; 34 of 35 made, transpose not, and compound as in
  2.11.0. The lines are in `tools/plan/results.txt`. Before the replay
  the seven suite cases (version, program, plan, derive, infer, coding,
  code) and lesson 16 were green.
- **Not done**: a list of lists of lists; four folds, and three folds for
  a bool; a fold of a fold of a fold, or of a fold of two parameters; an
  iteration of four states, or of three in other shapes.

## 2.13.0: the search's not-done tasks of 2.12.0

The owner: "do the not done tasks as 2.13.0" (2.12.0's entry: a list of
lists or of strings as the result, a fold of a formula of size 5 inside a
formula, a helper of two folds). A MINOR: new result and parameter types
and new forms of the inner search.

- **A list of strings or of lists of ints** (`coding/plan/infer.pl`):
  a result or a parameter of type `list(string)` or `list(list(int))`.
  The pool grows the calls of the result's type and of each part of it
  (`inf_grows/1`): `[x]`, `append`, `remove`, `get`, the element at v and
  the word `reverse` are of any list, `m[i][j]` reads a list of lists, a
  string parameter's character at v is a leaf where a part of the result
  is a string, and a range may end at `len(s) - 1`. test/infer.pl's
  section `texts`: nine tasks more (chars_of, suffixes, repeat_word,
  prefixes, singletons, first_row, diagonal, word_lengths, concat_all),
  `diagonal` found as `the list of m[v - 1][v - 1] for v from 1 to
  len(m)`. A list of lists of strings is still refused.
- **A fold of a formula of size 5, and the square of a fold**: the inner
  form tries one fold of a formula of size 4 at most, then two folds,
  then one fold of size 5, whose pool (4.3 s on is_perfect's facts) is made
  only there; the formula outside may be the fold's square.
  `sq_floor(n) is count_for_sq_floor(n) * count_for_sq_floor(n)`, the
  helper `the number of v from 1 to n such that v <= (n quot v)`.
- **A helper of two folds**: the formula outside combines two folds of
  size 4 at most, `f - g`, `f + g`, `g - f`, `f * g` (an int's wanted
  values looked up by the vector they need), `f quot g`, and for a bool a
  comparison of the two, alone or after a test of the parameters. Each
  fold is a helper (`sum_for_X`, `count_for_X`; the same kind twice
  `sum_2_for_X`). `mean_divisor(n) is sum_for_mean_divisor(n) quot
  count_for_mean_divisor(n)`, `divisor_score(n) is
  count_for_divisor_score(n) + sum_for_divisor_score(n)`. Method B makes
  each a concept (round `helper(Name)` for each, `coding/plan/derive.pl`
  unchanged: its helper rounds are per name): test/derive.pl's section
  `helpers_two`, lesson 16's section 10, one question, the model's
  sum_divisors and count_divisors never asked about.
- **A fault found on the way**: `inf_names_param/3` split a line at every
  place the head stands, and a helper's call holds the head
  (`count_for_sq_floor(n)`): no parameter was named, and a line with a
  helper was refused by infer_definition/4. It takes off the head at the
  line's start alone.
- **The loop forms faster**: fold(greatest), fold(least) and first fit
  the small facts before they seek a start, run the big facts one at a
  time from the smallest, and look a start up by the value it must have
  (`inf_start_index/2`); through 2.12.0 every fit of the small facts ran
  the big facts for each of some 50 starts. On mean_divisor's facts:
  greatest 93 s to 10.7 s, least 71 s to 8.4 s, first 26 s to 5.9 s,
  product 12 s to 5.4 s, each with the pool's 4.7 s. The 2-state
  iteration still takes its whole share when it finds nothing.
- **The 35 tasks again** (btree_levels aside), the prompt 2.11.0's.
  Answered from `cache/` alone, two tasks took a new path where the new
  types gave the search a definition (word_lengths: a list of strings as
  the parameter; transpose: a list of lists), and asked a question not in
  the cache. Those two were asked live: 8 calls, 2 from the cache, **6
  new questions, 4 442 prompt and 24 470 completion tokens**.
  word_lengths was made, the search's definition used (round
  `infer(word_lengths)`). transpose was not made, 27 rounds: the search
  named helpers of the model's helper concepts on the way
  (`count_for_all_same_length`, `sum_for_all_same_length`), and the last
  repair wrote a RANGE line with a formula, as in 2.11.0 and 2.12.0.
  Then the whole run was answered from `cache/` alone, with no
  connection: **59 questions where 2.12.0 asked 57** (transpose 6 where
  it asked 4, every other task as in 2.12.0); a definition of the search
  tried in 15 rounds (2.12.0: 9), word_lengths and count_vowels' is_vowel
  among them; the two helpers named both on transpose's way; is_prime's
  first_past_sqrt_or_divisor given no definition by the search, so the
  model's line was kept with no try (3 rounds where 2.12.0 had 4); 34 of
  35 made, transpose and compound as in 2.11.0. A first replay of the
  same code made count_primes in 14 rounds, as 2.11.0: the search of
  has_divisor ends near its 10 s, and one run finds the mend and another
  not. The lines are in `tools/plan/results.txt`.
- **Not done**: a list of lists of strings or of floats; three folds; a
  fold of a fold; more than two states.

## 2.12.0: the search, a fold inside a formula and text results

The owner: "do the not done task" (2.11.0's entry: "the next step,
2.12.0, is the search's"). A MINOR: a new form of the search, new
result types, a new round (`helper`).

- **A fold inside a formula** (`coding/plan/infer.pl`, the form
  `inner`, option `helpers(true)`). Where an int or a bool is a formula
  of a count or a sum over v and of the parameters, the search names the
  fold a HELPER concept (`sum_for_is_perfect`), works out its facts from
  the fold's values at the concept's inputs, and the concept's sentence
  calls it: `is_perfect(n) is (n > 0) and (sum_for_is_perfect(n) == (n +
  n))`, `abundance(n) is sum_for_abundance(n) - (n + n)`.
  infer_line_helpers/2 gives a line's helpers.
- **Method B uses them** (`coding/plan/derive.pl`): the helpers are
  concepts while a line is checked, run side by side or mended
  (`dv_helpers_known/4`), and kept when the line is used (round
  `helper(Name)`). The model's own helper, which its definition names
  (`sum_of_proper_divisors`), is never asked about: test/derive.pl's
  section `helper`, lesson 16's section 9, one question.
- **A string or a list of ints as the result**: a formula (`+`, `str`,
  `char`, `substring`, `[x]`, `append`, `remove`, `sublist`, `''`,
  `[]`), cases, `the text of E for v from A to B` and `the list of E
  for v from A to B`; a string parameter gives its character at v as a
  leaf, the word `reverse` the character or element at len - v.
  test/infer.pl's section `texts`: nine tasks (reverse_string, stutter,
  twice, show, squares_upto, reverse_list, double_all, add_last,
  tail_of). These calls are grown only where the result is of their
  type, so a search of an int or a bool is as it was.
- **The cost**: the pool of formulas of v of size 5 took 4.3 s on
  is_perfect's facts, size 4 0.3 s. The inner form asks for size 4 (a
  later form that needs 5 makes it again), makes its folds one at a time
  as the search asks, a formula that holds a hinted piece first (all at
  once: 3 s), and the pools' time is given back to the form's share of
  the deadline. is_perfect is found in 6.6 s of the 10 the search has
  (the first cut: 10.3 s, found only with a deadline of 30). One big fact no longer makes the cap of v
  60 (`inf_cap/2`).
- **The 35 tasks again** (btree_levels aside): the prompt is 2.11.0's,
  so every question the run asked was in `cache/`; answered from it
  alone, with no connection: **57 questions where 2.11.0 asked 58**
  (count_primes: the search mended has_divisor, and the repair of
  primes_below was not asked); the search's definition took the place
  of the model's in 8 rounds where 2.11.0's took 5 (reverse_string, a
  string result, among them); 34 of 35 made, transpose and compound as
  in 2.11.0. No helper was named there: the model's answers define every
  concept their definitions call (2.11.0's `CONCEPT:` parts), so the
  search runs only where an answer does not read or a fault is mended.
  No new question, no token spent. The lines are in
  `tools/plan/results.txt`.
- **Not done**: a list of lists or of strings as the result; a fold of
  a formula of size 5 inside a formula; a helper of two folds.

## 2.11.0: method B, one question a cycle

The owner: "Is it possible at each cycle aggregate all question in one
call to model?", then "yes, do one call per cycle as 2.11.0". A MINOR: a
new round (`given`), a new question (several repairs at once) and a new
prompt.

- **The tree in one answer.** Every question asks the model to define,
  in the same answer and after a line `CONCEPT: name`, the new concepts
  its definitions name, and theirs. The reasoning cuts the reply at
  those lines (`dv_split_reply/4`), keeps each part (`'$given'`) and
  reads it when its agenda comes to the concept (round `given`), with no
  question. A part with faults is asked again as any answer is.
- **All repairs in one question.** After a check, the mends that need
  no question run first; the concepts whose faults remain are asked in
  ONE question (`THERE ARE SEVERAL CONCEPTS TO DEFINE AGAIN`), a part for
  each, the reply cut by its `CONCEPT:` lines (`dv_ask_repairs/3`).
- **The walk asks once.** At a difference of the probe, one question
  asks the outcomes of the traced calls, level by level from the task's
  function, 20 at most (`dv_prefetch/5`); the walk reads them and asks
  again only of a call they do not answer.
- **The live run** (35 tasks, btree_levels aside; the settings of 2.10.0,
  150 000 completion tokens a worker at most): **58 questions where
  2.10.0 asked 76** (-24 %) and 2.9.0 110; 21 tasks took one question; 28
  parts were read with no question; calculate took 2 (2.10.0: 6, 2.9.0:
  16), is_prime 1 (13), second_largest 1 (6), merge_sorted 1 (4). The
  probe asked 2 questions of its own, and no walk ran. 58 new questions,
  376 391 completion tokens; a run of the same code was then answered
  from `cache/` alone, with no connection, line for line the same. The
  lines are in `tools/plan/results.txt`.
- **What the run got wrong**, each the model's answer and none the
  cycle's: **34 of 35 made** (2.10.0: 35): transpose's helper
  transpose_columns used its two repairs, the last answer a RANGE line
  whose bound is a formula; and **compound was made wrong** on 2 of its 5
  cases: the model read the yearly rate as a percent in its first answer
  (`principal * power_float(1.0 + rate / 100.0, years)`), its facts and
  the outcomes of the probe's inputs alike (rates 12.5, 37.0), so the
  check and the probe agreed with it. 2.10.0's answer read a fraction.
  A meaning that the facts and the outcomes share is beyond every check
  here; the probe's float inputs may lead the model to it.
- **Not done**: the next step, 2.12.0, is the search's (a fold inside a
  formula, a string or a list as the result).

## 2.10.0: method B, the reasoning defines what it can itself

The owner: "So reasoning couldn't solve anything and asks every little
steps from the model, review and try use less model call and use more
reasoning inference power in method B". A MINOR: a new module
(`coding/plan/infer.pl`), two options of `program_derive/3` (`infer(B)`,
`infer_seconds(S)`), new rounds (`infer`, `switch`) and a new prompt.

- **The review.** In 2.9.0 the reasoning read and checked, and the model
  did all the defining: every concept a definition named was a question,
  every fault a repair question, and the probe a question of its own.
- **The search** (`infer_definition/4`): sentences of the definition
  language, smallest first in each form, with two formulas of the same
  values over the facts kept once; the name's words order the forms. A
  sentence that fits every fact is held to the real check (the concept's
  program, its facts, its edges). A sentence that names no parameter is
  never taken. `test/infer.pl` holds 14 forms to a Prolog reference on
  inputs the facts do not have.
- **The rules** (`dv_reason/10`): the reasoning's definition takes the
  model's place where the model's does not read (no repair is asked);
  where the model's names new concepts and the outcomes the first
  question asked of the probe's inputs (held out from the search) hold
  the reasoning's (the new concepts are never asked about); and where
  the two agree on 24 inputs within the ranges.
- **Fewer questions without the search**: the first question asks those
  outcomes, so the probe asks nothing of its own; the new concepts of one
  definition are asked in one question (`CONCEPT:` parts, four at most);
  a fault is mended first with no question (`dv_mend/4`, `dv_suspect/3`):
  a helper below the fault that the reasoning defined gets the model's
  definition back, a concept's own fault goes to a new search held to the
  whole program and the outcomes, and only then is a repair asked.
- **The live run** (35 tasks, btree_levels aside; REASON_LIVE_EFFORT=
  medium, REASON_LIVE_MAX_TOKENS=64000, 4 workers): **35 of 35 made**, every
  case right by the reference and in Cocolog, Python and C, against 32 of
  35 in 2.9.0 (merge_sorted, is_prime and running_max were not made);
  **76 questions against 110** (-31 %). 20 tasks took one question;
  calculate 6 where 2.9.0 took 16; is_prime 13 (2.9.0: 11, not made). The
  reasoning's definition took the model's place 8 times; most of the
  saving is the probe's outcomes in the first answer and the batched
  helpers. The final code's run was answered from `cache/` alone; the
  release's runs asked 82 new questions, 436 971 completion tokens. The
  lines are in `tools/plan/results.txt`.
- **What the first code got wrong** (each found by the live run, each with
  a test): the search raised int_overflow in 8 tasks whose facts were near
  2^63 (the cap of v, the affine fit; every error in the search is now "no
  definition"); a helper `first_occurrence(xs, i) is 0` fit its facts and
  broke second_largest, its fault said of the caller (the constant rule,
  and the callee suspected first); without held-out outcomes the lesson's
  is_prime from four facts was wrong on three of the task's cases (the
  rule on new concepts); a mend of max_upto fit its facts and broke
  running_max's (a mend is held to the whole program); the model wrote
  the prompt's gloss `the text of the strings E` into caesar's sentence
  three times (read as `the text of E`).
- **Not done**: a fold inside a formula (is_perfect's sum of divisors
  compared with n) and a string or list result are not searched; the
  owner's next question, one call a cycle (all of a cycle's questions in
  one), is the next step (done in 2.11.0).

## 2.9.0: method B's probe, the reasoning finds the concept at fault

The owner: "Commit and push, fix repair loop to reach 300/300". A MINOR:
a new round of method B and a new option (`probes(P)`), and a trace of
the reference (`program_call/5`'s `trace(Calls)`).

- **Why 2.8.0 was wrong**: its check holds only what the concepts' facts
  hold, and no fact held a tree of three levels. Asking the same concept
  again cannot help when no fault names it.
- **The probe** (`coding/plan/derive.pl`, after the check passes): the
  reasoning makes 4 inputs of the task's function bigger than any
  fact's (the longest fact's lists two and three times as long, random
  ints over a wider span), asks the model their outcomes once (round
  `derive_probe`), and runs the program on them. Where an outcome
  differs, it traces the reference and walks the calls down from the
  task's function: the model says what each call should give (round
  `derive_fact`, six calls a question), and the walk goes into the first
  wrong child until it stands at a wrong call whose calls are right. That
  is algorithmic debugging (Shapiro), with the model as the oracle. The
  concept found takes the right outcome as a taught fact; the check says
  it to the repair round, and the concept's repairs start again.
- **The live B-Tree** (btree_levels, REASON_LIVE_EFFORT=medium,
  REASON_LIVE_MAX_TOKENS=64000, `questions(80)`; the bench's 40 is
  enough, 39 asked): MADE, **9 of 9 cases** by the reference and by the
  programs written in Cocolog, Python and C, and **300 of 300 random key
  lists** against the Python B-Tree (116 trees of three levels or more,
  the deepest five). The first 34 rounds are 2.8.0's, from its 29 replies
  in `cache/`. The model's 4 probe outcomes were right; the walk went
  btree_levels, btree_insert_all (three calls), btree_insert_key,
  btree_insert_key_absent, btree_insert_absent_nonempty to
  btree_insert_descend, which took a child's index in its node for its
  index in the next level (`[[[14]],[[9],[22]],[[1,2],[10],[16,19],
  [23,29,30]]]` with 15 put 15 beside 1 and 2). One repair mended it, and
  the next probe passed. 10 new calls, 43 086 completion tokens; the 39
  replies of the whole run hold 235 589. Method A on the same task
  (2.7.0): 3 calls, 85 831 tokens, 9 of 9 and 300 of 300.
- **The stub test** (`test/derive.pl`, section `probe`): a running_max
  whose helper max_upto starts its range at `abs(i - 1)`, which its two
  facts cannot show; the probe finds the difference, locates max_upto,
  and one repair makes it right on 30 random lists. Lesson 16 has the
  same in its section 6.
- **What the first cut got wrong**: a signature's types are atoms
  (`'list(int)'`), so the probe made no input until it read them through
  `dv_sig_terms/3`; and every agreed answer of a batch was taught, the
  calls after the first wrong one too, whose inputs come from a wrong
  outcome (`dv_before_wrong/3`; the live run's replies did not change).

## 2.8.0: method B, the reasoning finds the functions

The owner: "In expand module i intended to reasoning itself investigate
around the prompt context using llm as knowledgebase and after many
cycle the reasoning itself can generate functions, but you ask it from
the model. Keep this current way but add my proposed way too as another
method, my goal is reasoning itself can find functions and their
contents", then "Yes build method B first using stub then a real B-Tree
test". A MINOR: a second method beside the first.

- **Method B** (`coding/plan/derive.pl`, `program_derive/2,3`;
  `--method derive` on `tools/plan/code.pl` and `tools/plan/bench.pl`):
  the reasoning keeps an agenda of concepts and asks the model about one
  at a time -- what it means, in a sentence whose form is the template,
  its ranges, its refusals and facts. A call of a name that no concept is
  yet is a new concept, asked about next with the definition that uses
  it. When the agenda is empty, method A's check holds the whole (the
  program, the facts by the reference, the edges), and each fault goes
  back to the concept it names. Method A (`program_plan/3`) is as it was.
- **The stub test** (`test/derive.pl`, in `run-tests.sh` as `derive`):
  every form of a definition and the faults of each, answers that do not
  read, is_prime asking for count_divisors, an iteration with a refusal,
  a wrong fact and its repair, a task in words whose signature is asked,
  a concept of no inputs, lists and a helper, and a binary search tree of
  nine concepts found one by one, held to a Prolog tree on 30 key lists
  and written in the three languages. Lesson 16 (`tutorials/16-derive.pl`).
- **The live B-Tree** (btree_levels, REASON_LIVE_EFFORT=medium,
  REASON_LIVE_MAX_TOKENS=64000, `questions(30)`): MADE, 19 concepts, 29
  questions (19 first questions, 10 repairs; 26 calls and 3 replies from
  the cache of a run stopped before), 178 164 completion tokens, and the
  check passed after 5 rounds of it. **It is right on 5 of the task's 9
  cases**, and on 190 of 300 random key lists against the Python B-Tree:
  every tree of up to two levels (184 of 184) and 6 of 116 of three or
  more. The model kept the tree as its own list of levels
  (`levels_of_btree` is the identity), and a split of a node below the
  root moves its keys and not its children. Its facts held trees of two
  levels at most, so no check could see it: method B's check is as good
  as the facts of the concepts. The programs written in Cocolog, Python
  and C give the reference's outcome on all 300. Method A on the same
  task (2.7.0): 3 calls, 85 831 tokens, 9 of 9 and 300 of 300.
- **What the live run taught the reader** (two runs stopped and asked
  again): a helper's question asks for its SIGNATURE line first and then
  all its other lines (`Give its SIGNATURE.` got that one line); `H is
  Start with ...` is an iteration; the prompt's forms name the variable
  and the states `v`, `x`, `y` and say what a name is (with `X = E` in
  the forms, the model wrote `T = []`), and a state that is no name is
  named in the fault; a concept of no inputs needs one fact.

## 2.7.1: the 28 tasks of 2.6.0 asked again, German verbs, no rest after a reply with no text

The owner: "rerun the 28 stale tasks with the 2.7.0 prompt", then "Fix
the RED test". A PATCH: two faults of library(reasoning/live) mended, and
the replies of the run.

- **The 28 tasks of 2.6.0 under the 2.7.0 prompt**
  (`tools/plan/results.txt`, REASON_LIVE_EFFORT=medium,
  REASON_LIVE_MAX_TOKENS=64000): 28 of 28 made, 160 of 160 cases right
  by the reference and by each program written in Cocolog, Python and C.
  32 calls, 191 565 completion tokens (2.6.0's run of the same tasks:
  141 912). 25 in one round; smallest_divisor in three (a Pollard
  factoring, then a search with no outcome within a million steps at
  2^31 - 1, then a search the edges pass), compound in two (a
  float_overflow at the edges no example named) and is_palindrome in two
  (`get` of a string). The 32 replies are in `cache/`.
- **A reply with no text rests nothing** (`lv_failed/4`'s `no_rest`):
  the first try, at 20000 tokens, made factorial and gcd; is_prime's
  thinking took the whole limit twice, the live layer rested the model
  for five minutes as after a refused call, and the other 25 tasks were
  not asked. The host had answered (200): the fault was the one
  request's. A refused or failed call rests the model as before.
- **A German or French verb row in the form the prompt asks is read**
  (`lv_ty_row_/6`): the prompt asks every language but English for a
  verb's "forms", and the reader read "forms" only for a language with no
  class of conjugation. German (weak, weak_e, strong) and French (er,
  rir) have classes, so their verb rows were lost, and test/live.pl's
  check `German: a noun with a capital is a noun no table has, not a
  name' was red (since 1.225.0 at least: STATUS.md's 1.226.0 entry). The
  clause is chosen by what the row has, "forms" or "base", and the check
  is green.

## 2.7.0: lists, in the IR, its writers and the fact sheet

The owner, after a B-Tree asked of the plan path came back as a linear
search over a text: "add lists to the IR so a B-Tree can be planned". A
MINOR version: a type, its constructs, a writer's helpers, a sheet's
formula syntax and calls, a list range and eight tasks are new.

| file | what |
|---|---|
| `coding/ir/program.pl` | the type `list(T)`, T any type of the IR (a list of lists too). A list is never changed: `list(T, Items)`, `get`, `set`, `insert`, `remove` and `sublist`, unary `len`, `concat` of two lists of one type, `eq` and `ne` of two; an index outside the list `index_error`. A list type fits only itself (no int list where a float list stands). A list a construct makes costs the reference a step an element. Inside the reference a list is a compound `'$l'(E1, ..., En)`, so `get` and `len` take one step of the machine whatever the length; `program_call/5` makes the arguments so and the value back. `program_values(list(T), _)`: the empty list, lists of one and two elements, the type's values as one list, and 60 elements |
| `coding/compiler/cocolog.pl`, `python.pl`, `c.pl` | each writes the IR's list meaning: Cocolog's lists with helpers that raise where `nth0/3` fails, Python's `list` with `_get()`, `_set()`, `_insert()`, `_remove()` and `_sublist()` that refuse a negative index and never clip, and C's `PG_list` (a length and an array of a union), every list a call made freed after it (`PG_free_all()`) |
| `coding/programs/lists.pl` | 19 functions of lists, 44 stated cases: the fourth program the writers are held to |
| `coding/plan/sheet.pl` | the type `list(T)` (also `list[T]`) for a parameter and a result; a slot's formula given as a JSON array of numbers, booleans and arrays; an index_error at an edge no fault of a helper (a function another calls); `[a, b]` and `[]` in a formula, `xs[i]`, `+` and `==`/`!=` of two lists; `len`, `get`, `set`, `insert`, `append`, `remove`, `sublist`; the elements of `[]` typed by where the list goes (an iterate's state is typed by its update before the loop is built), an open type at a function's end an int; a fold that adds lists; a list example a JSON array; a list range is its length's, kept and run on its edges (the first example's list repeated or cut to each end's length, 10 000 elements at most; a list of lists the empty one and the example made longer); an edge argument past eight elements said as its first five and its length |
| `coding/plan/ask.pl` | the prompt says the list type, its calls, a list's range, a list of lists as a tree whose nodes name each other by their place, and the names a function may not take |
| `coding/plan/tasks.pl` | 8 list tasks, 43 cases, worked out by a Python program apart from the IR: running_max, second_largest, merge_sorted, transpose, word_lengths, binary_search, join_words and btree_levels (a B-Tree of degree t built by CLRS's insert, its keys level by level): 36 tasks, 203 cases |
| `test/program.pl` | the lists program by the reference and by each writer: its 44 cases and 2 464 calls over the edges, every outcome the same; eight refusals of the check; a list past the step limit |
| `test/plan.pl` | 11 hand-written list sheets (one with its starts a JSON number and a JSON array) and a B-Tree of 19 sheets (insert with the splits, contains, the levels) by the reference and each writer; the list formula syntax read and refused; 16 list faults of a sheet; a list's range kept and its edges; an index_error at an edge a fault of a function no other calls and no fault of a helper; 36 B-Trees built and held to the invariants, every key found; the B-Tree's sheets held to btree_levels' nine cases |
| `tutorials/14-program.pl`, `15-plan.pl` | section 9 of 14 and section 10 of 15: lists, and a matrix transposed from four sheets, in three languages |

What the work found:

- A B-Tree is lists of lists whose nodes name each other by their place
  in a pool, the root at 0: no type of records was needed. The 19 sheets
  of `test/plan.pl` were written by hand in the form the prompt asks of
  the model, and the rules found every fault of their first drafts (a
  call of a name no sheet defines, an index_error no example names on
  five edges).
- The reference first kept a list as a Prolog list, so `get` and `len`
  walked it: a loop over 8 000 elements took 0.95 s and an edge of 10 000
  elements 4.2 s. As the compound `'$l'(...)` they take 0.063 s and
  0.33 s, and test/plan.pl's B-Tree checks went from 21.9 s to 10.0 s.
- Python's index may be negative and its slice clips; Cocolog's `nth0/3`
  fails out of range: each writer writes the IR's meaning out, as for
  strings.

The live run of 2.7.0 (`tools/plan/bench.pl`, the 8 list tasks under the
2.7.0 prompt, REASON_LIVE_EFFORT=medium; the report is at the head of
`tools/plan/results.txt`): **8 of 8 tasks made, every case right -- 43 of
43 -- by the reference and by each program written in Cocolog, Python and
C**, after two changes of the rules that the run showed were needed:

- With REASON_LIVE_MAX_TOKENS=20000, seven tasks were made (transpose and
  word_lengths in two rounds: a fold whose term was a list where a list
  of lists was wanted, and a state's start written as the JSON array
  `[]`, which the reader said was missing). For btree_levels, the model's
  thinking took the whole limit twice, and no reply came. 9 calls, 69 111
  completion tokens.
- A slot's formula may be a JSON array since (`pls_json_text/2`), and
  word_lengths is made in one round from the cached reply.
- btree_levels asked again with 64000: the model planned a B-Tree in 16
  functions (a pool of nodes, node 0 holding the root's index), and the
  rules found 27 faults, all an index_error at an edge of a helper
  (`keys_at([], 1)`, `children_at(tree, -1)`). Asked to name them or give
  a range, the model gave the helpers' node indexes ranges of constants
  (`"min": 1, "max": 1`), and every example then raised out_of_range. 3
  calls, 85 831 completion tokens. A node index is a place in a list its
  caller gives, which no range of constants can say, so an index_error is
  no edge fault of a helper since (`pls_helpers/2`); the function the
  task names keeps the rule. With it the cached second reply is made,
  9 of 9, and over 300 random key lists and degrees its trees (up to 5
  levels) are the levels of the Python B-Tree that worked out the task's
  cases, in all three written programs, 0 differ.
- The 28 tasks of 2.6.0 are stale under the new prompt and were not asked
  again.

The task said in words, `cocolog -s tools/plan/code.pl -- implement a
B-Tree in cocolog` (REASON_LIVE_MAX_TOKENS=64000), was asked again: one
round, 0 faults, 7 functions, 27 848 completion tokens, and the written
Cocolog program gives the reference's outcome on its 32 examples. Its
`btree_insert(nodes, key, t)` inserts one key into a pool of nodes (the
root at 0, a node `[keys, children]`, the empty tree `[[[], []]]`), and a
full node is split before the insertion goes down (CLRS). Over 300 random
key lists inserted from the empty tree, every tree holds the invariants
(keys in order, t - 1 to 2t - 1 keys a node, one more child than keys,
the leaves at one depth, every key once), the written Cocolog, Python and
C programs give the reference's outcome, and the levels are CLRS's with a
key already in the tree stopped at the node where it is met, 300 of 300.
Under 2.6.0 the same words gave a linear search over a text (9 408
tokens); the model writing Cocolog directly gave a B-Tree in 14 941
tokens. The plan path's B-Tree took 1.9 times those tokens, and its code
is the rules', held to its examples and its edges in three languages.

## 2.6.0: strings, in the IR, its writers and the fact sheet

The owner, after a calculator made from a task in words had to take its
operator as a number code: "add strings to the fact sheet". A MINOR
version: a type, its constructs, three errors, a writer's helpers, a
sheet's formula syntax and calls, a string range and seven tasks are new.

| file | what |
|---|---|
| `coding/ir/program.pl` | the type `string`: Unicode code points, 1 to 0x10FFFF and no surrogate (no NUL). `string(S)`, `slice(S, I, J)`, unary `len`, `char`, `str` and `parse`, binary `concat` and `code_at`, and eq to ge on two strings in the order of their code points. `index_error`, `invalid_code` and `not_a_number` (a text's form asked before its size, `int_overflow`). A string a construct makes costs the reference a step a code point. `program_values(string, _)`: 27 strings (the empty one, letters past ASCII and past U+FFFF, the texts of the 64-bit bounds and just past them, texts `parse` refuses, 300 code points). `program_has_strings/1` |
| `coding/compiler/cocolog.pl`, `python.pl`, `c.pl` | each writes the IR's string meaning: Cocolog's strings (the file sets `double_quotes`), `string_concat/3`, the standard order, and helpers that raise where Cocolog's predicates fail; Python's `str` with `_code()`, `_slice()`, `_char()`, `_parse()`; C's `PG_str` (a length and `int32_t` code points), static literals, slices as views, and one list of the strings a call made, freed after it |
| `coding/compiler/run.pl` | reads a `"..."` of an outcome as a string |
| `coding/programs/texts.pl` | 13 functions of strings, 39 stated cases: the third program the writers are held to |
| `coding/plan/sheet.pl` | the type `string` for a parameter and a result; a text in single or double quotes in a formula; `+` of two strings; `len`, `code`, `substring`, `char`, `str`, `int`; a fold that adds strings or takes their max or min; a string example a JSON string; a string range is its length's, kept and run on its edges (the first example's string repeated or cut to each end's length); an edge's `index_error`, `invalid_code` or `not_a_number` no example names is a fault; a function may not have the name of one of the calls |
| `coding/plan/ask.pl` | the prompt says the string type, its calls and its errors, a string's range, and the if in brackets |
| `coding/plan/tasks.pl` | 7 string tasks, 41 cases: reverse_string, count_vowels, is_palindrome, word_count, caesar (k up to 2^63 - 1), to_binary and calculate, a calculator of a text such as `12+30`: 28 tasks, 160 cases |
| `test/program.pl` | the texts program by the reference and by each writer: its 39 cases and 6 925 calls over the edges, every outcome the same; seven refusals of the check; a string past the step limit |
| `test/plan.pl` | 7 hand-written string sheets (a fold that adds strings and one that takes the max, an all, a count with a refusal, a formula with a string if, a first and a calculator of a text) by the reference and each writer; the string formula syntax read and refused; five string faults of a sheet; a string's range kept and its edge; an index_error no example names; the hand-written calculator held to the task's nine cases |
| `tutorials/15-plan.pl` | section 9: the calculator of a text, in three languages |

What the work found:

- A `sub_string/5` or a `string_code/3` out of range FAILS in Cocolog,
  Python's slice CLIPS and its index may be negative, `chr()` makes a
  surrogate, and `int()` reads `" 1"`, `"+1"`, `"1_0"`, `"١"` and refuses a
  text of more than 4 300 digits with an error of its own: each writer
  writes the IR's meaning out, and taking Python's slice check or C's
  form check out made `test/program.pl` RED.
- A string that doubles in a loop of 10 000 steps outgrew the memory of
  the reference, and the kernel killed it: a string made is a step a code
  point since.
- Cocolog's `term_to_atom/2` of a string with a NUL writes the text to
  the NUL alone: an IR string holds none.

The live run of 2.6.0 (`tools/plan/bench.pl`, all 28 tasks under the
2.6.0 prompt, REASON_LIVE_EFFORT=medium, REASON_LIVE_MAX_TOKENS=20000;
the report is in `tools/plan/results.txt`): **28 of 28 tasks made, every
case of every task right -- 160 of 160 -- by the reference and by each
program written in Cocolog, Python and C.**

- The 7 string tasks were asked first, alone: 8 calls, 3 456 prompt
  tokens, 9 344 read from the model's cache, 27 823 completion tokens.
  Six in one round; `calculate` in two: the first reply called `char`
  with two arguments (a text and an index) at two places, the rules said
  `char takes 1 arguments, not 2` for each, and the repair round wrote
  both again.
- Then all 28, the 7 string tasks read from `cache/` (8 hits) and the 21
  number tasks asked again under the new prompt: 24 calls, 18 in one
  round, `to_fahrenheit` (2 faults), `smallest_divisor` (1) and
  `compound` (3) in two. One reply stopped at the 20 000-token limit
  with no text and was asked once more (`lv_backend_text/6`). The run's
  counts: 5 959 prompt tokens, 32 384 read from the model's cache,
  141 912 completion tokens.
- The 32 replies are in `cache/`, and the same run with a key that is no
  key reads all 32 and calls nothing. 2.5.0's 25 replies stay in
  `cache/`; they answer 2.5.0's prompt alone.

The task said in words, `cocolog -s tools/plan/code.pl -- implement a
simple calculator in cocolog`, was asked again under 2.6.0's prompt, and
its reply is in `cache/` too. One round, 0 faults, and its 8 examples
give the same outcome in the written Cocolog program as in the
reference. Under 2.5.0 the model gave `calculator(a, b, op)` with three
ints, as the prompt had no strings. Now it gives `calculate(expression)`,
which reads a text such as `"12+30"` and gives a float.

**A task the sheet language cannot hold is not refused** (a gap, not
fixed): `implement a B-Tree in cocolog` asked by the same path gave
`btree_search(keys, target)`, a linear search in a text such as
`"1,3,5"`, in one round with 0 faults. The IR has no lists, records or
trees, so the model made the task smaller, and the rules check a sheet
against its own examples alone: a task with no stated cases cannot show
that the program is not what it asked for. The same words asked of the
model for a Cocolog program gave a B-Tree that held every invariant over
500 keys at orders 3 to 7 (14 941 completion tokens, against the
sheet's 9 408). Data structures in the IR come before such a task.

## 2.5.0: the edges of each function, in the ranges its task allows

The step after 2.4.0 that the owner approved ("yes, next"): run each
function on the edges of its inputs, so that a computation right on every
example and too long or overflowing at the top of its range (2.4.0's
isqrt) is found by the rules, not by the task's cases; and, as the
proposal said, a task says the size of its inputs where the whole type is
too much for it. A MINOR version: `plan_edges/3,4`, a parameter's range
(`min`, `max`), `program_plan/3`'s `edges(E)`, the `out_of_range`
refusal and the bracketed `if` are new; a sheet is `sheet/7`.

| file | what |
|---|---|
| `coding/plan/sheet.pl` | a number parameter's RANGE (`min`, `max`: what the task allows; a JSON number or a number's text, an int for an int, none for a bool). `plan_edges/3,4`: each function run on `program_values/2`'s values of its type that lie in the range and on the range's ends, one parameter at a time, the others as in the first example that gives a value, a million steps an input (`steps(N)`); an input with no outcome is a fault, and so is an int_overflow, float_overflow or zero_division that no example of the function raises; a function's edges stop at the first input with no outcome, and three faults a function at most are said. A RANGE IS KEPT: after the sheet's own refusals, an argument outside it raises `out_of_range` (`pls_ranges_ir/3`). A BRACKETED IF: one whose branches are bools is said in place, `(C and A) or (not C and B)`; one whose branches are numbers is lifted to the top of its value or condition (`pls_lift/2`), and refused in the right side of `and` or `or` and in a range's end; eight a formula at most |
| `coding/plan/ask.pl` | the prompt asks for each number parameter's range, says the edges and the million steps, and asks for an example of each overflow an edge raises where the task means it; the edges are run once the examples agree, and their faults go to the repair round as the examples' do (`edges(false)`, `edges(steps(N))`); a model that rests after a failed call is asked all the same, as the cache answers what it holds (`pla_model`) |
| `coding/plan/tasks.pl` | count_divisors and count_primes say their size (at most 10^9, at most 1000), each with a case at it: 119 cases |
| `live.pl` | a reply with no text says why it stopped (`max_tokens`) in the line that says it asks once more, and in the failure; A REST STOPS CALLS, NOT THE CACHE: while the model rests, a request asked before is answered, and any other is refused with no call (`lv_post/5`) |
| `test/plan.pl` | 95 checks (74 at 2.4.0): the ranges' faults, the edges of the hand-written sheets and of isqrt's two computations, the ranges kept, the bracketed ifs (a divisor count by factorization, a count whose condition holds an if, an overflow guard in the right side of `and`) by the reference and by each writer, a repair round from an edge's fault with a stub model |
| `tutorials/15-plan.pl` | section 8: the edges, and a range kept |

THE LIVE RUN (`tools/plan/bench.pl`, `REASON_LIVE_EFFORT=medium`,
`REASON_LIVE_MAX_TOKENS=20000`): **21 of 21 tasks made, every case of
every task right -- 119 of 119 -- by the reference and by each program
written in Cocolog, Python and C.** 17 tasks in one round, 4 in two. Its
25 replies are in `cache/`, and the same run with any key is answered
from the files (`tools/plan/results.txt`; a replay with a key that is no
key gave the same report, 25 replies from the cache, no call). A reply no
request of the run asks (one at another limit, or of a round the rules
now judge otherwise) is not kept, and 2.4.0's 21 replies answer 2.4.0's
prompt alone.

What the runs found:

- THE MODEL THINKS MUCH LONGER ON THIS PROMPT. At the default 8 000 output
  tokens, the first run's is_prime reply stopped at the limit with a
  thinking block and no text, twice, and the model rested, so the 18
  tasks after it were not asked. live.pl names the stop reason since: at
  20 000, gcd's first reply said `max_tokens` (its second was made). That
  run's 30 calls counted 214 503 output tokens, some 7 000 a call;
  2.4.0's runs counted 31 031 for their 21 replies and the tries before
  them.
- The edges did what they are for: smallest_divisor came as a search up
  through 2 to n (no outcome at 2^31 - 1) and was mended to a search up to
  the square root; to_fahrenheit overflows at 1.0e308 and -1.0e308, and
  the model added the two examples; isqrt came as a search that halves,
  right at 2^63 - 1, where 2.4.0's was a search up through 0 to n. The
  model's is_prime is a Miller-Rabin test with the bases 2 to 37, right
  for every 64-bit n.
- A FAULT OF THE NEW FEATURE, mended: the model gives ranges the task
  never stated (count_primes: `"max": 2000`, then a count up through
  1999), and the edges, run inside them, pass. Unkept, such a program
  answered count_primes(2001) wrong, with no error. The range is now kept:
  the program refuses what nothing checked.
- The edges moved count_divisors to a factorization, whose updates want an
  if inside a product (`count * (if m rem d == 0 then 1 else e + 1)`):
  three rounds failed on `may stand only as a whole value`. The formula
  language reads a bracketed if since, and the prompt is unchanged, so the
  replies in cache/ stayed valid, as with 2.4.0's `rem(x, y)`; binomial's
  and triangle_kind's first sheets, which held one too, are made in one
  round from the same replies. triangle_kind's guard `... and (if a > max
  - c then true else b < a + c)` is why an if of bools is said in place:
  lifted, it would compute `max - c` for a negative c, and overflow.
- TWO TASKS ASKED TOO MUCH OF THE WHOLE TYPE. count_divisors over every
  int: its first reply, read with the bracketed if, has no outcome at
  2^53 + 1 (3 * 107 * 28 059 810 762 433: trial division to that factor's
  root is past a million steps), and its repair round stopped at the
  20 000-token limit twice, 40 000 tokens for nothing. count_primes: with
  no array there is no sieve, and a million steps count the primes below
  some thousands; asked for every int, the model gave a max of its own
  once (2000), and once an example, 10 000, past a million steps. Each
  task says its size now, as a person who asks for such a function would,
  and each was made with the range it says.
- After count_divisors's failed call, the model rested, and the 15 tasks
  after it were `no model`, the 14 the cache held among them --
  `program_plan/3` asked
  `reason_live_ready`, which fails while the model rests. A rest stops
  calls, not the cache, since (above).

Tokens: the five runs of 2.5.0 counted 286 917 output tokens (21 828,
214 503, 40 000, 3 332, 6 254; the first and the third stopped) and
14 516 input tokens, and read 39 168 more from the API's prompt cache.

Not done:

- A range is the model's guess where the task names none, and the rules
  keep it; a task that names a size is held to it only by the task's own
  cases. The rules could read the size from the task's words, or ask for
  it apart.
- The edges are values, not a proof: a trial division up to the square
  root passes them (2^63 - 1 and 2^53 + 1 have small factors, 2^31 - 1's
  root is 46 341) and loops some three thousand million times at a prime
  near 2^63.
- An if in a range's end is refused (a loop reads its bound at each
  step); a template could read it once before the loop.
- No lists, strings or records, and one program a task, as at 2.4.0.

## 2.4.0: a task in words made a program, the model giving facts alone

The road the owner asked for ("The goal is to use llm only as a
knowledgebase and reasoning toolset generates code in cocolog"): a task
said in words goes to a language model, which gives FACTS only, and the
rules build the program in the IR of 2.1.0, which the writers write. A
MINOR version: `program_plan/2,3`, `plan_sheet/3`, `plan_program/4`,
`plan_examples/3`, `plan_formula/2`, `plan_task/4` and
`plan_task_check/3` are new.

| file | what |
|---|---|
| `coding/plan/sheet.pl` | the FACT SHEET of a function (name, parameters and types, result type, `requires`: the inputs it refuses with each error's name, a KIND of computation and its slots' formulas, examples) read from the model's JSON; the formula language (`+ - * /`, `quot`, `rem`, comparisons, `and or not`, `abs`, `float`, `trunc`, calls, `if C then A else B` as a whole value; `//`, `%`, `=`, `&&`, `||`, `!`, `**` refused by name); the TEMPLATE of each kind (`formula`, `fold` with add, mul, max or min, `count`, `first`, `all`, `any`, `iterate` with updates at once from the old values) built into the IR and checked; each example run by the reference, a disagreement said in a sentence |
| `coding/plan/ask.pl` | `program_plan/2,3`: the prompt (`plan_prompt/1`), the call through library(reasoning/live)'s `lv_ask/4` (round `plan`), and up to two repair rounds (`plan_repair`) with the last reply and the faults |
| `coding/plan/tasks.pl` | 21 tasks, each naming its function, parameters, types and errors, with 116 cases in all, worked out by plain arithmetic apart from the model and the IR (21!, fib(93), 2^63, isqrt(2^63 - 1) among them), and `plan_task_check/3` |
| `tools/plan/code.pl` | one task from a shell: the program on stdout in Cocolog, Python, C or as the IR, the rounds and the examples run on stderr |
| `tools/plan/bench.pl` | every task: its rounds, and its cases right by the reference and by the program written in each language; `tools/plan/results.txt` is the live run's report |
| `test/plan.pl` | the formula language (28 texts), 11 wrong sheets and what each says, every kind's template from 15 hand-written sheets by the reference and by each writer over the edges of the parameters' types, the rounds with a stub model, the tasks' check, the shell tool with no model: 74 checks |
| `tutorials/15-plan.pl` | the lesson |
| `coding/compiler/cocolog.pl` | a FAULT OF 2.1.0 FIXED: `\+` over a conjunction is written `\+ ( A, B )`; through 2.3.0 it was `\+ (A), B`, the `\+` over the zero guard alone, so `not (n rem d != 0)` was always false. The `all` template found it (`no_divisor(8)` answered true in Cocolog alone); `coding/programs/shapes.pl`'s `no_factor` holds it (14 functions, 26 cases, 2 713 calls over the edges; the old layout makes a stated case and 72 calls differ) |
| `live.pl` | a reply with no text and no tool call is never kept in the cache (through 2.3.0 only one the limit cut was not kept: a reply of a thinking block alone and `end_turn` was kept, and answered every later try with nothing), and such a reply is asked once more before the call fails and the model rests |

THE LIVE RUN (`tools/plan/bench.pl`, `REASON_LIVE_EFFORT=medium`, the
environment's endpoint): **21 of 21 tasks made, each in ONE round; 20 give
every case of the task, 115 of the 116 cases right, and each written
program, in Cocolog, Python and C, gives the reference's outcome on every
case it ran.** The one miss is honest: `isqrt` came as a `first` over 0 to
n of `(i + 1) * (i + 1) > n`, right on all eight of the model's examples
and on four of the task's five cases, and too long at 2^63 - 1 (the
reference stops at its million steps, the C program raises int_overflow at
(3 037 000 500)^2, and the Cocolog and Python runs pass their two minutes).
THE EXAMPLES ARE THE ONLY CHECK the rules have, and the model gave none so
large. The run's 21 replies are in `cache/`; with any key, the same
requests are answered from the files, with no call.

What the first runs found, each mended before the run above:

- With no effort sent (the default where the URL is not
  api.anthropic.com), the first call ended its turn after a thinking block
  with no text, and live.pl KEPT it in the cache; at `medium` it happened
  once more, and the live layer rested for five minutes, so the nine tasks
  after it were not asked. Both are mended in
  live.pl (above).
- The model wrote `rem(x, y)` and `quot(n, d)` as calls in four sheets of
  the first five, each mended in a repair round. The formula language
  reads both forms since, and the prompt is unchanged, so its cached
  replies stay valid.
- The `all` template found the Cocolog writer's fault (above).

Tokens: the last two runs counted 31 031 output tokens and 3 052 input
tokens, and read 12 288 more from the API's prompt cache (the system
prompt, after the first call); the first, stopped run is not counted. 21
replies are kept.

Not done:

- The examples are the model's; a computation that is right but too slow
  or overflows at an edge passes them (`isqrt`). The rules could run each
  function over its types' edges and name a step limit, but for many
  tasks (`count_primes(2^63 - 1)`) the limit is the task's own, not a
  fault: what a task's inputs are is a fact the sheet does not hold yet.
- A sheet has no lists, no strings and no records: the IR has none.
- One task, one program: a program of several tasks, and functions that
  share state, are the next kinds.

Found on the way and not looked into: `test/live.pl`'s check `German: a
noun with a capital is a noun no table has, not a name` is red (the
reading answers `none`), and it is red in the same way at 2.0.0's commit,
before any of this work; no file of 2.1.0 to 2.4.0 touches the typology.

## 2.3.0: the same IR written as C

The third writer of the owner's order ("first coding in cocolog, then
python, then c"). A MINOR version: `program_c/2`, `program_c_driver/4`,
`program_c_name/3` and `program_run/4,5`'s target `c` are new.

| file | what |
|---|---|
| `coding/compiler/c.pl` | the IR as a C17 file, by rules: `PG_add()`, `PG_sub()`, `PG_mul()`, `PG_neg()`, `PG_abs()`, `PG_quot()`, `PG_rem()`, `PG_trunc()`, `PG_f()` and `PG_div()` write out what C leaves undefined or means otherwise (signed overflow, `INT64_MIN / -1`, `INT64_MIN % -1`, a double cast out of range, an infinity, a division by zero), `#pragma STDC FP_CONTRACT OFF`, a raise a `longjmp` to `PG_handler`, a prototype of each function, a variable declared where the body first sets it or at the head, and a C name taken (a keyword, a name of the standard library, a name ending in `_t`) given `_` |
| `coding/compiler/run.pl` | `c`: the driver includes the program's file, and `clang -std=c17 -O2 -Wall -Wextra` builds and runs it; the whole command's stderr is the result's (`{ CMD ; } 2>FILE`: through 2.2.0 `CMD 2>FILE`, which caught only the chain's last command, so a compiler's warning reached the terminal) |
| `test/program.pl` | the C target in each writer section, and the C text: 7 894 calls of the calculator and 2 493 of the shapes program, none different from the reference |
| `tutorials/14-program.pl` | section 8: the lesson's program and the calculator in C |

The faults put in on purpose: the multiplication without
`__builtin_mul_overflow` made 312 calls differ (and two stated cases), the
cast without its range check 5 (one stated case), and `PG_rem()` without
its guard for -1 made the run die of SIGFPE, exit 136, which the result
names (`failed(run(136), 'Floating point exception')`).

Next: the road from a task to the IR, where a model gives facts and the
rules write the program (2.4.0, above).

## 2.2.0: the same IR written as Python

The second writer of the owner's order ("first coding in cocolog, then
python, then c"). A MINOR version: `program_python/2`,
`program_python_driver/4`, `program_python_name/3` and `program_run/4,5`'s
target `python` are new, and nothing that worked stops.

| file | what |
|---|---|
| `coding/compiler/python.pl` | the IR as a Python 3 module, by rules: the helpers `_i()`, `_f()`, `_div()`, `_quot()`, `_rem()` and `_trunc()` that write the IR's meaning out where Python's own differs (an int with no bound, a float that becomes an infinity in silence, a `//` that floors, a `%` with the right side's sign), `float(...)` round an int beside a float, the types as annotations, an `elif` for an else that is one if, and a name Python has (a keyword, a soft keyword, a builtin the module calls) or a variable named like a function given `_` until it is free |
| `coding/compiler/run.pl` | `python`: the module and its driver run as `python3 -I -B`; the driver loads the module by its path and prints each outcome as `case(Id, Outcome)` (a float by its shortest repr, `1e+16` written `1.0e+16`) |
| `coding/ir/program.pl` | three more edges: 2^53 + 1 in `int`, 2^53 and 2^63 in `float` |
| `coding/programs/shapes.pl` | `below` and `level`, an int compared with a float, and three cases: 13 functions, 23 cases |
| `test/program.pl` | the writers' sections over a target (`written_cases/1`, `written_edges/1`, `refusal/1`, `names/1`), run for `cocolog` and for `python` (a section says it is skipped where no python3 is on the path), the Python text, and a program whose names both languages have (`float`, `int`, `abs`); 7 894 calls of the calculator and 2 493 of the shapes program over the edges, for each writer, none different from the reference |
| `tutorials/14-program.pl` | section 7: the lesson's program and the calculator in Python |

How the zero was proved: two faults put in on purpose. Python's flooring
`//` for `quot` made 109 of the calculator's calls differ and one stated
case. An int compared with a float without `float()` made NONE: no
function compared an int with a float where Python's exact comparison and
the IR's comparison as doubles part. With 2^53 + 1, 2^53 and 2^63 as edges
and `below` and `level` in shapes.pl, that fault makes five calls differ and
two stated cases; the Cocolog writer, which converts, agrees on all of them.

## 2.1.0: a program as a term, written as Cocolog by rules

The owner, on an outside review (a programming IR, a model as a knowledge
provider, a compiler with backends, a calculator as the first experiment):
"Yes, first coding in cocolog, then python, then c", and "The goal is to use
llm only as a knowledgebase and reasoning toolset generates code in
cocolog." A MINOR version: new predicates a program can reach, and nothing
that worked stops.

| file | what |
|---|---|
| `coding/ir/program.pl` | the IR (`program(Name, [function(Name, Params, Type, Body)])`: assign, if, while, return, raise, a call for its effect; int, float, bool, none), its meaning fixed once (64-bit ints, a truncating `quot`, `zero_division`, operands left to right), `program_check/2` (19 kinds of error, each named), `program_call/4,5` (the reference: the IR run as it is, ten million steps or `steps(N)`), and `program_values/2` (the edges of each type) |
| `coding/compiler/cocolog.pl` | `program_cocolog/2`: the IR as Cocolog text, by rules -- a function a predicate whose last argument is its value, an assignment a new variable, a loop a predicate of its own, an if whose branches both go on a predicate where they meet, an if with one branch that ends one if-then-else with the rest in the other, a zero guard only where the code has not shown the divisor is not zero (an `and`'s right side knows what its left side showed), a name Cocolog has taking `_`; `program_cocolog_driver/4` writes the driver |
| `coding/compiler/run.pl` | `program_run/4,5`: the program and its driver written into a directory and run as a process, each outcome read back (`value(V)`, `raised(Kind)`, `failed`, `missing`), or `failed(check, Errors)` for a program the check refuses |
| `coding/programs/calculator.pl` | 19 functions, 44 stated cases, the argument sets of each function |
| `coding/programs/shapes.pl` | 11 functions, 20 stated cases: what the calculator does not use (a none function called for its effect, an if in a loop, a return in a loop, a loop in a loop, two ifs that both go on, not and or, an `and` whose right side would raise) |
| `test/program.pl` | the check's 17 refusals, the reference on the stated cases and on a loop that never ends, the written program on the stated cases, the written program against the reference over every function and the edges (7 192 calls of the calculator, 1 620 of the shapes program: none differ), the written text, and a program the check refuses; `run-tests.sh` runs it (fifteen cases) |
| `tutorials/14-program.pl` | the lesson |

What the edges found: dcg_basics, which every process preloads, defines
`remainder//1`, so `remainder/3` stands in every process, and the user's
view hides it (no property at all). The calculator's `remainder`, written
under that name, joined it: `remainder(10, 10, R)` answered `R = []` first,
and `remainder(0, 0, R)` did not raise. A name with a clause and no property
is taken now (`remainder_`); with that rule out, test/program.pl is red in two
checks (the 19 calls `remainder(X, X)` and the name).

And `test/version.pl`'s history section read HEAD's version with `grep
'^reason_version(1, '`, so since 2.0.0 it found none and said SKIP; it reads
any major now.

Next: the Python writer (`coding/compiler/python.pl`), then C, each held to
the same reference; then the road from a task to the IR, where a model gives
facts only.

## 2.0.0: translate.pl removed, every translation through the IR

The owner: "The reason module uses used to way to translate but i want only
keep typology way which is a template base translation way, review repo
again and remove the traditional translation way, and be sure all kept ways
are using IR path, no direct lang to lang", and "And keep WordNet database
in repo". A MAJOR version: `reason_translate/2,3,4`, `reason_ir/2,3`,
`reason_learn/3` and the other predicates of `translate.pl` are gone, and a
program that called them stops.

What went: `translate.pl` (30 332 lines), `test/translate.pl` (19 313),
`tutorials/04-translate.pl`, `teach.pl`, `coding/endpoint/english_lesson.pl`,
the bridge `typology_reason_ir/2` (typology.pl, test/typology.pl's section
`bridge`, lesson 06's section 40), live.pl's `ir(From)` kind (its reading,
its lesson line, its unteach), test/live.pl's section `translator`, and the
`translate` case of `run-tests.sh` (all fourteen cases now).

What moved to the typology (each use of the table below, Every use of
translate.pl):

| use | now |
|---|---|
| `page.pl` | `typology_translate_page/4` (new): the page cut into sentences (`typology_sentences/2`, new), each read into the IR and written, or `?` with the words no table has (`typology_unknown/3`, new); `cocolog -s page.pl -- FILE FROM INTO`, no store |
| `teach.pl` | gone: a template loads in a second |
| `live.pl` | the kinds are `text` and `prose`; a sentence of a language goes to `reason_live_typology/2`, whose unknown words are `typology_unknown/3`'s |
| `coding/endpoint/reasoning_core.pl` | `endpoint_ir/2` gives the English template's IR of the sentences that read, three at most |
| `coding/endpoint/ir_repair.pl` | each sentence read by `typology_read/3`, said back by `typology_write/3`, shown with its IR; an unknown noun or adjective the model classifies is a template row (`typology_noun_add/3`, `typology_adjective_add/2`), kept as `ep_ir_row/2` and added again by `ep_english_template/0`; the stats' `lesson` and `lessons` are `words` and `rows` |
| `coding/endpoint/english_lesson.pl` | gone: `ep_english_template/0` |
| `coding/endpoint/store` | the 58 lesson facts, the 29 `ep_ir_lesson/1` lines, the 82 verdicts on `translate.pl`'s readings and the 5 counts of tries forgotten; the 30 rewrites and 40 unread sentences kept; written again whole by `cocolog dump` and `restore`, 0.7 MB where it was 1.7 MB |
| `coding/endpoint/test.pl` | `test_ir`, `test_ir_repair`, `test_ir_check` and `test_ir_store` over sentences the English template reads (or does not), each case of the old ones kept: a row for an unknown word, a rewrite, a second round, a reply that may give only an unknown noun or adjective, a row taken back where it would change a confirmed reading (a sentence that reads through its kept rewrite would read as it stands), the verdicts, the tries, the log and the store; 48 checks |
| `corpus/build.pl` | the gerund rule is its own, `cb_english_ing/2` |
| `test/typology.pl` | section `through_ir`: the bridge's 22 sentences, each read, written back, translated into Spanish as its reading written, and read back into the same IR; a text into Italian; a page |
| `tutorials/06-typology.pl` | section 40: a translation through the IR |

WordNet 3.0 is in the repository (`wordnet/`: the four `index.*`, `data.*`
and `*.exc` files, `cntlist.rev` and the verb frames' sentences, of
Debian's `wordnet-base` 1:3.0-37, 28 MB, with Princeton's licence), and `expand.pl`, `lexicon/build.pl` and
`tools/lexicon/build.sh` take it by default.

## THE ANSWER LOOP (the owner, 2026-12-07)

The owner: "How is it possible to make a loop over mining, expanding and
integrating to use llm for find definition and achive something like llm
response?", then "Yes, build it and test with the stub first".

**1.228.0: library(reasoning/answer)** (answer.pl; test/answer.pl;
lesson 13). `answer_question(Lang, Text, Answer, Result)` answers a
question as a model would, from the library's own parts:

1. The text is expanded (expand_text/3, with the expander's own model
   tool off): its earlier sentences are stored, and its last sentence's
   first action is the question.
2. The local tools answer first: a sum the number tool works out, a
   proof or an answer of the knowledge base, and WordNet's gloss for a
   definition. Of WordNet's senses, the one whose gloss shares the most
   content words with the question and the model's reply leads; it is
   chosen again at the end, with the whole answer as the context.
3. The model is asked where no local tool gave an answer of its own
   (option `model`: `enrich`, the default; `needed`, only where WordNet
   has no gloss either; `off`). No more than `calls` (3) calls a question.
   The prompt asks for short sentences of one fact each and gives the
   local answers.
4. Each sentence of the reply is read and mined. A claim a tool proves is
   CHECKED, one no tool knows is the MODEL's, one a tool disproves is
   DROPPED; a sentence the reader cannot read is dropped (option `unread`:
   `keep` keeps it, marked). Option `store`: `on` keeps the kept sentences
   in the knowledge base.
5. The nouns new in the kept sentences are defined in the next round
   (option `depth`, 2; `terms`, 3 a round): WordNet's sense that fits the
   sentence, else the model, within the calls.
6. The answer is the kept sentences in order, each once.
   `answer_say/2` gives the report: the answer, each sentence's source
   (WordNet; the model, checked by WordNet or the knowledge base; the
   model, not checked), what was dropped and why, the calls and the
   rounds.

The stub tests (test/answer.pl, 28 checks; lesson 13) hold each step with
`reason_live_stub(Key, answer, Reply)`. With the stub's reply to `A
calculator is not a toy. What is a calculator?`, the answer is WordNet's
`a small machine that is used for mathematical calculations` (its second
sense, chosen by the reply's words), `A calculator is a machine.`
(checked by WordNet), `A calculator has keys.` (the model's), and the
definitions of machine and key from the second round; `A calculator is a
toy.` is dropped (the knowledge base says otherwise), and so is the
sentence the reader cannot read.

**The live run, 1.228.0**: four questions on the owner's API (effort
low), 7 calls, 785 input tokens and 1 779 output tokens, 1.7 s to 8.9 s
a question; the 7 replies are in `cache/`.

| question | calls | rounds | answer |
|---|---|---|---|
| What is a calculator? | 1 | 2 | WordNet's sense 2, then 4 of the model's sentences, then WordNet's machine, arithmetic and calculation |
| What is a volcano? | 2 | 2 | WordNet's fissure sense (crust, vent and erupt are in the reply), 4 of the model's, then vent and crust from WordNet and material from the model (`The material is a substance.`, checked by WordNet) |
| A whale is not a fish. What is a whale? | 1 | 2 | WordNet's cetacean sense (with no model it is the first sense, `a very large person`), `A whale is a large mammal.` (checked by WordNet), 3 more of the model's, then mammal, ocean and air from WordNet |
| Why do birds fly? | 3 | 2 | 4 of the model's reasons (`A bird flies to find food.`), then food and danger from the model; site left, the calls spent |

**Not done** (1.228.0):

1. With no model, a definition is WordNet's first sense where no word of
   the question fits another (`What is a whale?`: `a very large person`).
2. The tools check few kinds of claim: a kind (WordNet's hypernyms) and
   what the knowledge base holds. Most of the model's sentences are
   `not checked`.
3. Two sentences that say one thing in other words are both kept (`A
   bird flies to escape danger.`, `A bird flies to escape the danger.`):
   the answer keeps a sentence once by its text alone.
4. A noun's reply can be about the word (`The word food means material
   that an animal eats.`).
5. The answer is the question's sentences and then each noun's
   definition, in that order, not one paragraph made for the reader.
6. A later question does not use an earlier question's reply (only the
   cache answers a request asked before); `store` on keeps the kept
   sentences, not the model's dropped ones.
7. A call that fails (a refused key) counts as a call, and the live
   layer rests for five minutes after it (`lv_resting/0`).

**1.229.0: THE NOT-DONE LIST** (the owner, 2026-12-09: "Do the not-done
list"). Each item of 1.228.0's list, in its order:

1. **A sense where no word chooses one.** The senses are ranked first
   (`aq_rank_defs/3`), and a choice with no shared word takes the first of
   the rank: a sense of the lexicographer file of another noun of the text
   (`A computer has a mouse.`: the pointing device), a sense SemCor tagged
   three times or more, the most first (WordNet's `cntlist.rev`, halved as
   the index is), a sense whose synset names the word first, a sense with
   more hyponyms, WordNet's order. With no model: `What is a whale?` is the
   cetacean (the first sense is `giant, hulk, heavyweight, whale`), `What is
   a calculator?` the calculating machine (8 hyponyms against the expert's
   4), `What is a volcano?` the mountain (one tag is too few), `What is a
   key?` the metal device (14 tags). `What is food?`, which the reader
   reads as an adjective (`adj([food])`), asks for the noun's definition.
   A gloss word scores 2 where the context has it and 1 where the context
   has a word of its first six letters only, and a form of the defined
   word scores nothing: the live run's `operation` took `operative` and
   `number` took `performance` (`performs`) as fits. A later round's noun
   takes WordNet's sense only at 2 points or more.
2. **More checks.** A sentence no tool proves is asked two more things.
   (a) A copula whose predicate has a modifier is checked by its head
   (`a machine for arithmetic`, `a mammal of the sea`: `kind`, `the model;
   WordNet checks only its kind`; a head the knowledge base denies drops
   the sentence: `A calculator is a toy for children.`), and `a kind of Y`
   is `a Y` (checked). (b) A sentence each of whose content words, two or
   more, is a word of one of its subject's WordNet senses (gloss, synset,
   first hypernym) is `supported`, `the model, as WordNet's definition
   says` (`A whale breathes air through a blowhole.`, `A volcano is an
   opening in Earth's crust.`). One word was too little: `A machine does
   work.` found `work` in one of six senses.
3. **Each meaning once.** A kept sentence whose claim says nothing an
   earlier claim does not -- the same claim, a noun phrase's determiner
   and number aside, its modifiers among the earlier one's -- is
   `dropped(S, repeats(Earlier))`: `A bird flies to escape the danger.` and
   `Birds fly to escape danger.` after `A bird flies to escape danger.`; `A
   vent lets gas escape.` after `A vent lets hot gas escape.`, but not `A
   vent lets cold gas escape.`
4. **A sentence about the word.** The system prompt asks for the thing,
   not its word, and a noun's prompt names the noun (`Answer about a device
   only.`; with `the thing` alone the live model answered `What is a
   device?` about the calculator). A reply `The word food means M.` (mean,
   describe, denote, refer to; n(word) or n(term) on the subject) is said
   of the thing, `Food is M.`, its other adposition phrases on M (`refers
   to a mountain with a vent`); any other sentence whose subject is a word
   is `dropped(S, about_word)`.
5. **One paragraph for the reader.** Option `order`: `flow`, the default,
   puts each noun's definition after the sentence that brought the noun
   (`A whale is a large mammal. A mammal is any warm-blooded vertebrate
   ...`); `rounds` is 1.228.0's.
6. **A memory.** Option `memory` (on): a round that asked the model is
   kept for the session, a definition by its noun and another question by
   its text; a later round of the same noun or question takes it with no
   call, its sources marked `remembered from an earlier question`.
   `answer_forget/0` clears it.
7. **A failed call.** It is no call of the count, and the report says it
   (`the model did not answer (status 401)`, the status library(reasoning/live)
   now keeps, `reason_live_failure/2`); a question while the live layer
   rests says so once (`the model was not asked: it rests 297 seconds more
   after a failed call`, `reason_live_resting/1`).

The stub tests: test/answer.pl, 12 sections (one an item, 1.228.0's five),
lesson 13 with six parts more. **The live runs, 1.229.0**, the same four
questions as 1.228.0's: the first, 8 calls, 1 056 input and 2 871 output
tokens, found the two faults the second fixed (the noun's prompt, the
scores); the second, 5 calls (4 from the cache), 736 and 1 192.

| question | calls | the answer now |
|---|---|---|
| What is a calculator? | 3 | WordNet's calculating machine, `A calculator is a small electronic device.` (checked), then a device, `An operation is an arithmetic action.` (checked by WordNet) after the sentence about operations; number left, the calls spent |
| What is a volcano? | 2 | WordNet's fissure sense, `A volcano is an opening in Earth's crust.` (supported), `An opening is a gap in a surface.` (its kind checked), crust and rock from WordNet |
| A whale is not a fish. What is a whale? | 1 | the cetacean, `A whale is a large mammal.` (checked) and the mammal's definition after it, `A whale breathes air through a blowhole.` (supported) |
| Why do birds fly? | 3 | the model's reasons, then search and food from the model (`Food provides energy to living things.`), none of them checked |

**Not done** (1.229.0):

1. Most of a model's sentences about what a thing DOES are still `not
   checked`: a verb's claim is checked only by the knowledge base and by
   WordNet's parts (`have`), and a gloss supports it only where its words
   are there.
2. A claim WordNet's hierarchy contradicts is not dropped: `A device is a
   machine.` (a machine is a device, not the reverse) stays `not checked`;
   WordNet's tool proves a kind and never refutes one.
3. The nouns a round defines are the first ones of the kept sentences,
   `terms` a round, however general (`search`, `action`), and a noun left
   when the calls are spent (`number`) is said only as dropped.
4. The paragraph repeats its subject in each sentence (`A whale ... A
   whale ...`); no two sentences are joined, and no pronoun is used.
5. A WordNet gloss can disagree with its sentence in number (`A bird is
   warm-blooded egg-laying vertebrates ...`).
6. A sentence about another subject than the question's is kept (a stub's
   `A calculator is a machine for arithmetic.` in an answer about whales).
7. The memory is the process's: it is not kept in a store across
   processes.

**1.230.0: THE 1.229.0 NOT-DONE LIST** (the owner, 2026-12-09: "Do the not
done list"). Each item of 1.229.0's list, in its order:

1. **What a thing does.** A sentence of what a thing does is asked as a
   copula is (`supported` where each of its content words, two or more, is
   a word of its subject's WordNet definition), with three changes. The
   light verbs (have, make, perform, show, produce, provide and their kin)
   and the subject itself are no content words. A word matches a gloss
   word that is the same, that shares its first six letters, or that is a
   WordNet NEIGHBOUR of it: the words of the synsets of its first three
   senses of each part of speech, the words those synsets derive, and the
   words two hypernyms up from its noun senses
   (`A calculator performs arithmetic calculations.`: arithmetic is a kind
   of mathematics, the gloss's `mathematical`). A noun of the sentence
   that WordNet has as a part of the subject counts, with its gloss, as
   words of the definition (`A whale swims with flippers and a tail.`: a
   flipper is a whale's part, `specialized for swimming`; `A whale breathes
   water through gills.` stays the model's).
2. **A kind the wrong way round.** A copula `An X is a Y.` that WordNet's
   tools do not prove, where WordNet has Y as a kind of X, is
   `dropped(S, reversed(X, Y))`: `A device is a machine.`, said `WordNet
   says that a machine is a kind of device, not the reverse`.
3. **The nouns a round defines.** A noun is a term only where it is worth
   one: not a general noun (thing, way, kind, part, action, use and 30
   more), and not a verb the reader took for a noun after `to` (`A bird
   flies to search for food.`: `search` is a WordNet verb). A noun the
   calls left with no sense takes WordNet's first sense by rank where
   SemCor tagged it three times or more, `item(S, [wordnet], ranked)`,
   said `WordNet, its first sense by rank: no word of the answer chose
   one` (`Food is any substance that can be metabolized ...`, `A wing is a
   movable organ for flying.`); a noun whose first sense has fewer tags is
   left as before (`lift`: one tag, and its first sense is `the act of
   giving temporary assistance`).
4. **A subject said again.** Option `pronouns` (on): a sentence whose
   subject is the subject of the sentence before it says `It`, or `They`
   for a plural (`Whales live in the ocean. They eat fish.`); the item keeps
   its sentence whole. A person's noun keeps the noun (`A pilot ...`): the
   test is the noun's first sense by rank in noun.person (by WordNet's own
   first sense, a calculator is a person).
5. **A gloss's number.** The subject of a definition from a gloss takes the
   gloss's number: where the gloss's first noun is plural, the subject is
   too (`Birds are warm-blooded egg-laying vertebrates characterized by
   feathers ...`; `A bird is ...` through 1.229.0).
6. **Another subject.** The topic is the question's nouns and the nouns of
   each sentence kept so far; a sentence none of whose nouns is a noun of
   the topic, or a part, a whole or a kind of one in WordNet, is
   `dropped(S, off_topic)`, `it is about another subject` (`A calculator is
   a machine for arithmetic.` in an answer about whales; `A display shows
   the result.` after `A bird flies to search for food.`, where `The wings
   produce lift.` is kept: a wing is a part of a bird). A sentence with no
   noun, and a question with no noun, pass.
7. **The memory across processes.** The memory is asserted facts of the
   expander's knowledge base, so under `--embed DIR` (or a server) it is
   the store's: a second process takes the first one's answer with no call
   (`calls 1`, then `calls 0`). No code changed; a test holds it.

The stub tests: test/answer.pl, 18 sections (one an item, 6 new), 76
checks; lesson 13 with three parts more (what a thing does, the nouns a
round defines, another subject). **The live run, 1.230.0**, the same four
questions: 9 calls, 8 of them from the cache, 1 new (the wing's: `search`
is no term now), 145 input and 362 output tokens.

| question | calls | the answer now |
|---|---|---|
| What is a calculator? | 3 | WordNet's calculating machine, `It is a small electronic device.` (checked), the device's sentences (`It has a specific purpose.` supported), `A device is a machine.` dropped (reversed), the operation's (`It produces a numerical result.` supported), the number by rank |
| What is a volcano? | 2 | WordNet's fissure, `It is an opening in Earth's crust.` (supported), `An opening lets material pass through.` (supported), the crust and the rock from WordNet |
| A whale is not a fish. What is a whale? | 1 | the cetacean, `It is a large mammal.` (checked), `A whale breathes air through a blowhole.` and `A whale swims with flippers and a tail.` (both supported) |
| Why do birds fly? | 3 | the model's reasons, food from the model (`It supports growth and repair in bodies.`), `The wings produce lift.`, a wing from the model (`A wing is a flat or curved structure.`, checked); lift left, the calls spent |

**Not done** (1.230.0):

1. The topic grows with each kept sentence's nouns, so a sentence about
   another subject passes where it names a noun the answer has: `A user
   enters numbers and operations with a keypad.` and `A display shows the
   result.` are kept in the calculator's answer (through `number` and
   `result`).
2. A definite noun phrase that refers back is read as its noun: the
   model's `The device performs arithmetic operations on numbers.` meant
   the calculator, and the answer says it of a device (`A device can be
   electronic. It performs arithmetic operations on numbers.`).
3. The reader reads no determiner shared by two nouns joined by `or`:
   `A wing is attached to an aircraft or bird.` and `A wing helps an
   aircraft or bird fly.` are dropped as unread (`an aircraft or a bird`
   reads).
4. Most sentences of what a thing does are still the model's: WordNet has
   no relation for where a thing lives or what it gives (`A whale lives in
   the ocean.`, `Food provides energy to living things.`), and a gloss
   supports a sentence only where its words are there.
5. No two sentences are joined: the paragraph is short sentences, the
   repeated subject said `It`.
6. A noun the calls left whose first sense has fewer than three SemCor tags
   is said only as dropped (`lift`).

**1.231.0: THE 1.230.0 NOT-DONE LIST** (the owner, 2026-12-09: "Do the not
done list"). Each item of 1.230.0's list, in its order:

1. **The topic by the subject.** A sentence is on the topic where its
   SUBJECT is a noun of the round's own nouns (the question's, or a
   defined noun and the nouns of its sentence) or of a sentence kept so
   far, or where one of its nouns is one of the round's OWN nouns, or a
   WordNet part, whole or kind of one. Through 1.230.0 any noun of a kept
   sentence would do, so `A user enters numbers and operations with a
   keypad.` (through `number`) and `A display shows the result.` (through
   `result`) were kept in the calculator's answer; both are
   `off_topic` now. WordNet has no keypad and no display among a
   calculator's parts.
2. **`The N` that refers back.** In one reply, `X is a ... N` makes X the
   antecedent of a later subject `the N` with no other word, and the
   sentence is said of X: `A calculator is a small electronic device. The
   device performs arithmetic operations on numbers.` says the second of
   the calculator, and `The opening allows molten rock to rise.` after `A
   volcano is an opening in Earth's crust.` of the volcano. The sentence
   is read again and checked as it is said.
3. **One article for two nouns joined by `or`.** A bare singular noun of
   a person or an animal after `and` or `or` takes the first item's
   article where the first item is a noun no adjective has as its word
   (`an aircraft or bird`, `the title and author`); through 1.230.0 only
   where the first item was a person's or an animal's noun (`the dog and
   cat`), and `A wing is attached to an aircraft or bird.` did not read.
   typology.pl's `ty_share_plain/2`, beside `ty_share_animate/2`. The
   first cut set `'$ty_coshare'` for every shared article, and
   test/typology.pl found `a small and black dog` read as `a small` and
   `a black dog` (`small` is a noun too). MEASURED on both sets
   (tools/logic/prose.pl, a table before and after): 8 000 lines, none
   changed (7 332 into the IR, 7 261 into Cocolog); 16 000 lines, 2
   changed, both read now where they read nothing (14 289 into the IR
   and 14 168 into Cocolog before, 14 291 and 14 170 now, the grammar
   alone): `The title and author were printed on the spine of the book.`
   (right) and `The heart and soul of the Republican Party.` (partly
   wrong: the of-phrase goes with `soul` alone). test/typology.pl holds
   the wing's and the title's sentences.
4. **The glosses of the definition's words.** Where no sense of the
   subject holds every content word of a sentence, the words that its
   first sense by rank does not hold (its gloss, its synset, its first
   hypernym's gloss and synset, and the subject's parts) may all be words
   of the glosses of ONE word of that sense's gloss or its hypernym's
   gloss (the glosses of that word's first two senses of each part of
   speech): `A whale lives in the ocean.` is supported, the cetacean being
   `aquatic`, `operating or living or growing in water`, and an ocean a
   body of water; so is `Food provides energy to living things.` (an
   animal is `a living organism`). Two words of one base match (`lives`,
   `living`: -ing, -ed, -es, -s or -e off where three letters or more are
   left); a stop word is a stop word after its last s is off too
   (`things`). Three faults were found on the way and fixed: a synset's
   own words brought their other senses' glosses (`vent`), a WordNet
   neighbour of more than one word matched by six letters
   (`physical_property`, `physically`), and `thing` was a content word. Of
   10 sentences that are true and 24 that are not, 7 and 0 are supported
   (`A bird breathes water.`, supported through the glosses of `feather`
   in a first cut, is not).
5. **Two sentences joined.** Option `join` (on): two sentences next to
   each other of one subject, each a model's sentence of one clause, are
   said as one where the writer joins them, `and([C1, C2])` with the
   second's subject `same`, in 20 words or fewer: `It is a large mammal
   and lives in the ocean. It breathes air through a blowhole and swims
   with flippers and a tail.` Two at a time; the items keep their own
   sentences, and the joins are noted (`'$aq_join'/3`) so answer_say/2
   says the same paragraph later.
6. **A noun the calls left.** Before it is dropped, a noun takes the sense
   whose gloss has a WordNet neighbour of a word of the answer (two
   points: the neighbour itself), `item(S, [wordnet], related)`, said
   `WordNet, the sense whose definition has a word near a word of the
   answer`: `The wings produce lift.` gives `Lift is the component of the
   aerodynamic forces acting on an airfoil that opposes gravity.` (a wing
   is an airfoil).

The stub tests: test/answer.pl, 22 sections (4 new), 85 checks; lesson 13
with three parts more (15 to 17). **The live run, 1.231.0**, the same four
questions: 9 calls, 8 from the cache, 1 new (the operation's: its
sentence is now said of the calculator, so the request is new), 148 input
and 306 output tokens.

| question | calls | the answer now |
|---|---|---|
| What is a calculator? | 3 | WordNet's calculating machine, `It is a small electronic device.` (checked), `A calculator performs arithmetic operations on numbers.` (the model's `The device ...`, said of the calculator, supported); the user's and the display's sentences dropped (another subject), `A device is a machine.` dropped (reversed); `An operation is a mathematical action and acts on numbers.` (checked, supported) |
| What is a volcano? | 2 | WordNet's fissure, `It is an opening in Earth's crust.` (supported), `An opening is a gap in a surface and lets material pass through.`, `A volcano allows molten rock to rise from underground.` (the model's `The opening ...`) |
| A whale is not a fish. What is a whale? | 1 | the cetacean, `It is a large mammal.` (checked), `A whale lives in the ocean.` (supported now), `A whale breathes air through a blowhole.` and `A whale swims with flippers and a tail.` (supported) |
| Why do birds fly? | 3 | the model's reasons; food from the model, two sentences at a time (`Food provides energy to living things and supports growth and repair in bodies.`, the first supported); the wing's sentences with `an aircraft or bird` read now; lift by a related sense |

**Not done** (1.231.0):

1. A definition between two sentences of one subject keeps them apart:
   no join and no pronoun across it (`It is a large mammal. A mammal is
   ... A whale lives in the ocean.`).
2. Most sentences of why a thing does something, and many of what it
   does, are still the model's (`A bird flies to search for food.`,
   `Food supports growth and repair in bodies.`, `A volcano allows molten
   rock to rise from underground.`).
3. A noun's round says as much as the question's: four of the nine
   sentences of `Why do birds fly?` are about food.
4. The deeper support and the related sense each rest on one word of
   WordNet; 34 sample sentences (7 of 10 true ones supported, 0 of 24
   false ones) are a small measure.
5. `The N` refers back only after a copula of the same reply (`X is a ...
   N`); `the N` after another verb's object is read as N.

**1.232.0: THE 1.231.0 NOT-DONE LIST** (the owner, 2026-12-09: "Next").
Each item of 1.231.0's list, in its order:

1. **One subject's sentences stay together.** The paragraph puts a run of
   sentences of one subject (its `'$aq_lead'/3`, the noun and its
   number) next to each other, and the definitions that the run brings
   come after the last sentence of the run (`aq_emit/4`, `aq_run_of/4`).
   Through 1.231.0 a definition came right after the sentence that
   brought its noun, and stopped the join and the pronoun: `It is a large
   mammal. A mammal is ... A whale lives in the ocean.` is now `It is a
   large mammal and lives in the ocean. ... A mammal is ...`.
2. **The core of a clause.** A clause with adjuncts that no check holds
   whole is asked again without its adjuncts: where its core is checked,
   or where each word of the core is a word of WordNet's definition of
   its subject (the gloss step alone, not the deeper step),
   `item(S, [model, wordnet], core(Core))`, said `the model; WordNet's
   definition holds `A bird flies.', not the rest`. A word in -ies is
   its word in -y (`flies`, `fly`). The first cut let the deeper step
   hold a core too, and 7 false sentences were held: the core step uses
   the gloss alone now.
3. **A noun's round says less.** Option `term_sentences` (2): a noun's
   round keeps two of the model's sentences and drops the rest,
   `dropped(S, enough)`, said `a noun's round keeps 2 of the model's
   sentences`. The question's round keeps all of them.
4. **A larger measure.** tools/answer/support.pl reads
   tools/answer/support.txt: 40 true sentences, 40 false ones and 12
   nouns of more than one sense, each with a sentence and a word its
   right sense's gloss has. Each sentence is checked as the loop checks a
   model's sentence (`aq_check/4`), and each noun's sense is chosen as
   the loop chooses one for a noun the calls left. Two changes came from
   it: the deeper step's words match a gloss word that is like them or
   one of their NEAR words (`aq_near/2`: the words of a word's first two
   senses and of their hypernyms), not any WordNet neighbour (`A bee
   pulls a cart.` and `An airplane swims.` were held through a neighbour
   of a neighbour); and the related sense uses the near words, with the
   noun itself no context word (lift found the elevator through the third
   sense of `wing`). The result:

   | | checked | supported | core | the model's | held |
   |---|---|---|---|---|---|
   | 40 true sentences | 3 | 11 | 5 | 21 | 19 |
   | 40 false sentences | 0 | 0 | 0 | 40 | 0 |

   Of the 12 nouns, 8 take the right sense (bank, bat, mouse, crane,
   bark, trunk, shell, table) and 4 a wrong one: lift (the related sense,
   `a wave that lifts the surface of the water or ground`), and key, seal
   and wing (the first sense by rank: the lock's key, the fastener, the
   organ, for `A plane has wings.`). The 34 sentences of 1.231.0: 7 of 10
   true ones supported and 0 of 24 false ones, as before.
5. **`The N` for the round's noun.** `The N` (no other word) is also the
   round's noun where WordNet has the round's noun as a kind of N
   (`aq_refer/4`): in a round about calculators, `The machine has keys.`
   says `A calculator has keys.`.

The stub tests: test/answer.pl, 26 sections (4 new), 93 checks; lesson 13
with three parts more (18 to 20), and part 3's paragraph in its new
order. **The live run, 1.232.0**, the same four questions: 9 calls, all
9 from the cache (the requests did not change), no new call and no
tokens.

| question | calls | the answer now |
|---|---|---|
| What is a calculator? | 3 | WordNet's calculating machine, `It is a small electronic device and performs arithmetic operations on numbers.` (one sentence now: no definition between the two), two of the device's sentences and two of the operation's (`A device can be electronic.` and `An operation yields a result.` dropped: enough), a number by its first sense by rank |
| What is a volcano? | 2 | WordNet's fissure, `It is an opening in Earth's crust and allows molten rock to rise from underground.`, the opening's two sentences, the crust and rock from WordNet |
| A whale is not a fish. What is a whale? | 1 | the cetacean, `It is a large mammal and lives in the ocean. It breathes air through a blowhole and swims with flippers and a tail.`, then the mammal, the ocean and air from WordNet |
| Why do birds fly? | 3 | `A bird flies to search for food.` and `A bird flies to escape danger.` (core: `A bird flies.`), `The flight carries a bird to nesting grounds.` (core); food's two sentences and the wing's two (four dropped: enough); lift by a related sense |

**Not done** (1.232.0):

1. 21 of the 40 true sample sentences are still the model's: what a
   thing does to another thing (`A cow gives milk.`, `A knife cuts
   food.`, `A bee makes honey.`) has no word of the subject's gloss.
2. The first sense by rank is wrong for 3 of the 12 nouns (key, seal,
   wing), and the related sense for lift in a context of one sentence.
3. A core is held where each of its words is a word of the gloss; a core
   of one word (`A bird flies.`) is a match of one word.
4. A noun's round keeps its first two sentences, not its two best ones.
5. A pronoun after a definition can stand for a noun with an adjective:
   `Rock is material ... It becomes lava at the surface.`, where the
   model said `The molten rock`.

**1.233.0: THE 1.232.0 NOT-DONE LIST** (the owner, 2026-12-09: "Next").
The measure first: tools/answer/support.txt took 10 true and 10 false
sentences and 8 nouns more, written BEFORE this version's changes and not
tuned to (the held-out lines), and 3 false sentences whose core is true.
Each item of 1.232.0's list, in its order:

1. **What a thing does to another thing.** Two new ways to hold a
   clause `N V O`: the OBJECT'S DEFINITION names N as the one O comes
   from, after `by` or `from` and five words at most (`honey: a sweet
   yellow liquid produced by bees`, `milk: ... secreted by mammals`,
   `egg: ... laid by e.g. female birds`, `wool: a fabric made from the
   hair of sheep`), N named by its word, its synset or a kind of it eight
   steps or more below the top of WordNet (a mammal or a bird lies nine;
   an animal six, so `drawn by an animal` holds no `A fish pulls a
   cart.`), the verb a light one or the word before `by` (`laid`, lay:
   WordNet's verb.exc, read once): `item(S, [model, wordnet],
   object(O))`; and an EXAMPLE of the verb's first four senses has the
   subject's word, then the verb, then each other word (bark's `The dogs
   barked at the stranger`): `example(V)`. The subject must come before
   the verb: fly's `We fly flowers from the Caribbean` held `A flower flies
   through the air.` in a first cut. A core may also leave out the object
   (`A knife cuts food.`: `A knife cuts.`, a knife being a cutting
   instrument), and a doubled letter before -ing or -ed is one (`cutting`,
   cut). The deep step of 1.231.0 no longer matches through a kind above
   the glossed word itself: `A spider spins wool.` was held WHOLE through
   silk, `a fabric made from ...`, wool being a fabric too (1.232.0's
   code holds it so; the new false lines found it).
2. **The sense of a noun the calls left** is one predicate now, the
   loop's and the measure's (`aq_left_sense/7`), in this order: the
   expander's three senses that fit the answer (as before); a PART of the
   thing the noun's sentence says it is part of (`A plane has wings.`:
   WordNet's wing that is a part of an airplane; `A calculator has keys.`:
   the lever of a keyboard, a keyboard and a calculator sharing the kind
   device; `the pupil of the eye`); a later sense whose gloss shares a
   word with the noun's OWN sentence (the mouse of a computer, the crane
   that lifts, the golf club); a LIVING thing's for the subject of a verb
   of the body, motion, eating or change (`A seal swims ...`: the mammal,
   not the wax; `A plant grows ...`: the organism, not the factory); the
   ranked sense; the DEEP sense, whose gloss's words have glosses that
   share words with the sentence (`A mole digs tunnels ...`: burrowing,
   fossorial); the related sense, where a word of more than four noun
   senses is no near word (`surface` chose a wave for `lift`). Three
   faults on the way: the expander gives WordNet's first three senses, and
   the loop never saw the seal of the mammals (the ninth) or the lever
   (the fifteenth) while the measure saw all; with all senses, fitting
   took the plane's wing for `a unit of military aircraft` (the plane's
   own definition says aircraft), so the later senses fit the noun's
   sentence alone; and the deep step before the ranked one chose food's
   `any solid substance ... used as a source of nourishment`.
3. **A core of one word** holds only where that word is a gloss word or a
   word of its own synsets (to fly is to wing), no neighbour further off
   (`arithmetic` matches `mathematical` for a sentence, not for a core).
   It took no core of the sample away.
4. **A noun's round keeps its best two** sentences: a checked one, then
   one WordNet's definitions hold, then one of a kind, then a core, then
   the model's alone, each kept in its place (`aq_best/4`).
5. **A subject with an adjective keeps its words**: the subject's
   modifiers are a part of its key, so `The molten rock becomes lava at
   the surface.` after `Rock is ...` is no longer `It becomes ...`.

**The measure** (tools/answer/support.pl; a sentence held by its core
alone says `not the rest`):

| | before 1.233.0 | 1.233.0 |
|---|---|---|
| 50 true sentences held whole | 19 | 25 (checked 3, supported 16, object 5, example 1) |
| 50 true sentences held by the core alone | 5 | 8 |
| 50 false sentences held | 0 | 0 |
| 3 false sentences with a true core | 1 whole (the wool), 1 core | 0 whole, 3 core |
| 20 nouns, the right sense | 11 | 19 (bow wrong) |
| held out: 10 true held | 5 | 10 (8 whole, 2 core) |
| held out: 10 false held | 0 | 0 |
| held out: 8 nouns right | 3 | 7 |

The 34 sentences of 1.231.0: 7 of 10 true supported and 0 of 24 false, as
before.

The stub tests: test/answer.pl, 31 sections (5 new), 108 checks (two
1.229.0 and 1.230.0 checks changed: the calculator's key is the lever,
and `A whale breathes water through gills.` is held by its core alone);
lesson 13 with four parts more (21 to 24). **The live run, 1.233.0**, the
same four questions: 9 calls, all 9 from the cache, no new call and no
tokens; `The molten rock becomes lava at the surface.` keeps its words.

**Not done** (1.233.0):

1. 17 of the 50 true sentences are still the model's: no gloss names the
   other thing (`A cat catches mice.`, `A car carries passengers.`), or
   names it by a kind too general to trust (`a heavy open wagon ... drawn
   by an animal`).
2. A core may leave out the object: a false sentence with a true core is
   kept, its source saying `not the rest` (3 of 3 such lines), and a core
   ranks above a model's sentence in a noun's round.
3. `bow` takes the curtain call (`play`); its right sense says `stringed
   instruments`, two steps from `violin`.
4. The object's definition is read for `by` and `from` only, five words
   on: `made of`, `used by` and a subject further on are not read.
5. The sample is small and one hand wrote it: 103 sentences and 20 nouns.

**1.234.0: THE 1.233.0 NOT-DONE LIST** (the owner, 2026-12-09: "Next").
Item 5 first, because it changed the others: **a second hand wrote a
sample.** tools/answer/sample.pl asks a language model three times (50
true sentences, 50 false, 24 nouns of more than one meaning with a
sentence each; the replies are in cache/), and tools/answer/support2.txt
holds its lines, the labels read and the gloss words filled in. **At
1.233.0 four of its fifty false sentences were held WHOLE** (`A dog reads
a book.`, `A horse builds a nest.`, `A butterfly builds a house.`, `A
river wears a coat.`), where the first hand's 53 had none, and 13 of its
24 nouns were right. The causes, each mended:

* a word of three letters was no content word (`dog`, `egg`, `air`), so
  a sentence was held by the words left;
* a word went through every part of speech (`nest`, to cuddle, derives
  `necking`, so the `neck` of a horse's definition; `read`, a
  publication): a word is matched AS ITS PART OF SPEECH in the sentence
  (`aq_roles/2`, `aq_word_pos/4`, `aq_neighbours/3`), and a derived word
  counts only where it begins as the word does;
* the deep step let two words rest on one word of a definition and took
  a word for another by its first six letters (`publication`, `public`):
  it asks one definition word for each word left, the same word or one of
  its base (`aq_same/2`), and one at least there itself
  (`aq_deep_assign/6`).

**Item 1, more of what WordNet says of two things** (after the gloss
step, in this order):

* ONE WORD after a verb of having, making, giving or showing that the
  definition of the subject's first sense names, by its word or a synonym
  (`aq_one_support/2`): `A river carries water.` (`a large natural stream
  of water`), `A camera takes a picture.` (`equipment for taking
  photographs`); not a word the definition denies, compares with, or
  names after `by` or `from` (`larger than a creek`, `domesticated by
  man`, `lacking the power of locomotion`).
* A PART OF A PART, three steps at most (`aq_chain_support/3`, the kind
  `chain(Path)`): `A flower has petals.`, a petal being a part of a
  corolla, of a perianth, of a flower.
* An EXAMPLE of the verb may use another word of the sense's synset, and
  a content word may be a word of the sense's definition
  (`aq_example_support/3`): `A fish swims in water.` (to swim is to
  `travel through water`; `a big fish was swimming in the tank`), `A boat
  floats on water.` (`the boat drifted on the lake`).
* A TOOL'S VERB holds a core (`aq_tool_verb/2`): to shovel is to `dig
  with or as if with a shovel`, so `A shovel digs.`.

**Item 4, the object's definition read for more** (`aq_object_names/5`):
WordNet's ENTRY of the two nouns is read with O's glosses (`horse_cart`:
`heavy cart; drawn by a horse`), the verb before `by` may be a synonym
(to pull is to draw), the HOLDER is read after `in` or `on`, twelve words
on, for a verb of holding (`A car carries passengers.`: `a traveler
riding in a vehicle (a boat or bus or car ...)`), the subject's OWN WORD
is read anywhere where the verb is a word of the subject's definition (`A
hammer hits a nail.`: a nail is `hammered`, a hammer strikes), and an
entry `N's_O` whose gloss names N holds a verb of making (`A bird builds
a nest.`).

**Item 2, the core.** A core that leaves out the object or an adjunct is
NO SUPPORT where the definition says the verb with another thing in that
place (`aq_says_other/2`): a spider's `they spin silk` against `A spider
spins wool.`, a whale's `breathing through a blowhole` against `through
gills`; both are the model's alone now. A core ranks with the model's own
sentence in a noun's round.

**Item 3, `bow`**: a definition word that IS a context word, or of its
base, counts two, and one that is only like it one (`aq_shared/3`); the
definition is scored before its examples. The first sample's 20 nouns are
all right.

**A left noun's sense, by its own modifiers first** (the second sample's
nouns): `joined(M)`, WordNet's entry of the noun before it and the noun
(`baseball_bat`, `golf_club`, `sheep_pen`); `part(M)`, a part of the noun
before it or of a part of it (`a piano key`, `a car trunk`); `made`, the
first made thing where the modifier is a substance or an adjective `made
of` one (`a wooden chest`, `a glass pitcher`); `said`, the one sense
whose definition has a word of its adjective's definition (`a loud
bark`: the sound).

**The measure** (tools/answer/support.pl; three samples):

| | 1.233.0 | 1.234.0 |
|---|---|---|
| sample 1 (the first hand's): 50 true held whole | 25 | 35 |
| sample 1: 50 true held by the core alone | 8 | 4 |
| sample 1: 53 false held | 0 whole, 3 core | 0 whole, 1 core |
| sample 1: 20 nouns right | 19 | 20 |
| sample 2 (a model's, read while the rules were made): 50 true held whole | 22 | 30 |
| sample 2: 50 true held by the core alone | 7 | 6 |
| sample 2: 50 false held | **4 whole** | 0 |
| sample 2: 24 nouns right | 13 | 21 |
| **sample 3 (a model's, HELD OUT)**: 50 true held whole | 15 | **16** |
| sample 3: 50 true held by the core alone | 2 | 2 |
| sample 3: 50 false held | 0 | **0** |
| sample 3: 24 nouns right | 15 (3 none) | **18** (1 none) |

**THE NUMBER TO BELIEVE IS SAMPLE 3'S**: tools/answer/support3.txt was
written by the model (new subjects and nouns), labelled, and measured
ONCE after the rules were made, and no rule was changed after it. On
unseen sentences the new rules held ONE true sentence more (16 of 50, a
third, where the two samples the rules had seen show 35 and 30); no false
sentence was held in any sample; and three nouns more took their right
sense. The gain on samples 1 and 2 is in large part a fit to their
sentences.

The stub tests: test/answer.pl, 34 sections (3 new), 130 checks (five
checks of earlier versions changed: a whale's `mammal of the sea` is
held by the deep step, so the kind check asks `of the north`; `through
gills` has no core; the bird's wing is a definition that fits, and the
call it saved asks `lift`; a hen's eggs are its own definition's, and a
robin's the object's); lesson 13 with three parts more (25 to 27).

**The live run, 1.234.0**, the same four questions: 8 calls, 6 from the
cache and 2 new (about 3 400 tokens in and 1 300 out): the wing's
definition fits with no call now, so the call asks `What is lift?` (`Lift
is an upward force.`, checked by WordNet). `An operation is calculation
by mathematical methods.` is WordNet's sense of its entry
`arithmetic_operation`. One true sentence lost its support to the
stricter match: `A calculator performs arithmetic operations on numbers.`
is the model's alone (`operation` is no word of the calculator's
definition). The samples took 3 calls each and one failed try of 3 at a
token limit too low (replies with no text).

**Not done** (1.234.0):

1. 32 of sample 3's 50 true sentences are still the model's alone. The
   kinds seen there: a number or an adjective with the part (`A beetle
   has six legs.`, `A shark has sharp teeth.`), a part WordNet gives to a
   kind the subject is no kind of (`A daisy has petals.`, `A camel has a
   hump.`), loads (`A truck carries goods.`, `A wagon carries hay.`),
   what a part of the body does (`A knee bends the leg.`), and a property
   (`A rock is hard.`).
2. The reader misreads some plain sentences, and the check never sees
   them right: `The sun gives light.` (the noun phrase `the sun gives`
   and the verb `light`), `A heart pumps blood.` (a noun phrase alone),
   and two of sample 3 are not read (`A wrench turns a bolt.`, `A clamp
   holds wood.`).
3. A left noun's sense: `a water pipe` takes the hookah (WordNet's entry
   `water_pipe`); `a radio wave` and a traffic `jam` have no sense under
   the noun; `fan`, `battery` and `season` take the sense first by rank,
   no word of the sentence choosing (`A fan cheers at the game.`); `a
   light` that `guides a ship` takes the Quakers' light by `guide`.
4. The deep step still holds a sentence by a word of another member of
   the subject's kind (`A whale is a mammal of the sea.` by a dolphin's
   `warm seas`): true there, and loose.
5. Each new sample is seen once: sample 3 is now read, and the next
   version needs a fourth for its number (sample.pl -- the three files).

**1.235.0: THE 1.234.0 NOT-DONE LIST** (the owner, 2026-12-09: "Next").

**Item 2, a plain sentence the reader misses.** The reader takes `The sun
gives light.` as the noun phrase `the sun gives` with the verb `light`,
`A heart pumps blood.` as a noun phrase alone, and reads no `A wrench
turns a bolt.`. The reader is not changed. A sentence of the plain shape
(a subject, a verb in -s that WordNet has, an object or none, one
adposition phrase or none) is read as that clause where the writer
writes the clause back as the very words (`aq_plain_read/3`), and the
loop takes it where the reader read nothing, a phrase, or another
subject (`aq_reread/3`; the measure reads the same way, `aq_read/3`).

**Item 1, more true sentences held.**

* A CORE is also the clause with its object's modifiers off, a number
  where the article stands too: `A lizard has four legs.` is held as `A
  lizard has legs.` (`two pairs of legs`), `A shark has sharp teeth.` as
  `A shark has teeth.`. A core is held by any check that holds a whole
  sentence (`aq_held_whole/2`), not by the definition's words alone.
* `N has O` by the one O is a thing OF, right after `of` and an article
  (`aq_object_names/5`): `A pine has needles.` (`the leaf of a conifer`),
  teeth `in the jaws of vertebrates`. An irregular plural is its noun
  (`teeth`: WordNet's noun.exc beside verb.exc).
* WordNet's entry of the two nouns written closed (`oxcart`: `An ox pulls
  a cart.`); a part four steps up (`A daisy has petals.`: corolla,
  perianth, flower, flowering plant).
* `N IS ADJ` (`aq_adj_support/2`): the adjective is a word of the first
  part of the definition, not denied and not after `having` or `with`:
  `A rock is hard.`; a cat `having thick soft fur` is not thick.
* One word after a light verb over the noun's first TWO senses
  (`aq_two_senses/2`): `A donkey carries a load.`, the emblem ranking
  first and the `beast of burden` second.
* A tool's verb may be any of the noun's first six verb senses, and its
  gloss or example may hold the object (`example(N)`).

**Item 3, a left noun's sense**: the first living sense though it ranks
first (`A crab walks sideways.`: no sense was chosen before); a PERSON's
under a verb of thought, speech or feeling (`aq_person_def/3`: `A fan
cheers at the game.`); the kind its own sentence says (`aq_isa_def/4`:
`A battery is a crime.`, the assault).

**Item 4, the deep step** reads no gloss after its first colon: what
follows is a list of the kind's members (`including: whales; dolphins`),
and `A whale is a mammal of the sea.` is held by its kind alone again.

**The measure** (tools/answer/support.pl; sample 4 is this version's
held-out sample, tools/answer/support4.txt, measured once at each
version after the rules were made):

| | 1.234.0 | 1.235.0 |
|---|---|---|
| sample 1: 50 true held whole / by the core | 35 / 4 | 36 / 4 |
| sample 1: 53 false held | 0 whole, 1 core | 0 whole, 1 core |
| sample 1: 20 nouns right | 20 | 20 |
| sample 2: 50 true held whole / by the core | 30 / 6 | 31 / 6 |
| sample 2: 50 false held | 0 | 0 |
| sample 2: 24 nouns right | 21 | 21 |
| sample 3 (read while the rules were made): 50 true held whole / by the core | 16 / 2 | 21 / 6 |
| sample 3: 50 false held | 0 | 0 |
| sample 3: 24 nouns right | 18 | 20 |
| **sample 4 (HELD OUT)**: 50 true held whole / by the core | 21 / 2 | **22 / 2** |
| sample 4: true sentences not read | 3 | 2 |
| sample 4: 50 false held | **1 whole** | **1 whole** |
| sample 4: 24 nouns right | 16 | 16 |

**ON UNSEEN SENTENCES 1.235.0 HOLDS ONE TRUE SENTENCE MORE** (`An orchid
has petals.`, the part four steps up; `A butcher cuts meat.` is read now
and is still the model's), as 1.234.0 did over 1.233.0, and the nouns did
not move. **Sample 4 found a false sentence held WHOLE in both
versions**: `A rooster lays eggs.` (an egg is `laid by female birds`, and
a rooster is a bird; the rule does not read `female`, nor the rooster's
`adult male chicken`). No rule was changed after the measure, so the
fault stands and is the first item below. One label of sample 4 was
corrected after the measure (`comb`: its word stood after the semicolon a
definition is cut at; 15 nouns as measured, 16 with the label right, in
both versions).

The stub tests: test/answer.pl, 36 sections (2 new), 140 checks (two
earlier checks changed: `A vent lets hot gas escape.` is held by a core
now, and the whale's `sea` is its kind's alone again); lesson 13 with two
parts more (28 and 29). **The live run, 1.235.0**, the same four
questions: 8 calls, all 8 from the cache, and every source line as at
1.234.0. The fourth sample took 3 calls.

**Not done** (1.235.0):

1. `A rooster lays eggs.` is held whole: the object's rule reads the kind
   after `by` (`birds`) and not the word before it (`female`).
2. 26 of sample 4's 50 true sentences are the model's alone, and two are
   not read (`A pony has hooves.`, `A mixer mixes batter.`). Rules made
   on seen samples move an unseen one by one sentence a version: the
   definitions of WordNet say too little of what things do, and a wider
   source (the examples of every sense, a second dictionary, or the
   model's own sentences checked against each other) is the next step,
   not more rules of this kind.
3. `A clamp holds wood.`: the core is refused, the definition's `holds
   things` read as another thing (`things` is a noun of WordNet's, and
   only `thing` is passed by). `A rake gathers leaves.` is held by its
   core, not by rake's example.
4. A left noun with no modifier and a plain verb takes its first sense by
   rank (sample 4: `The change jingles in a pocket.`, `The dish receives
   a weak signal.`, `The ear holds rows of kernels.`): 8 of 24 wrong.
5. `a water pipe`, `a radio wave`, a traffic `jam`, `fan` (the second
   person's sense), `season` and `light` are as at 1.234.0.
6. Sample 4 is now read; the next version needs a fifth.

**1.236.0: THE MODEL'S SECOND OPINION** (the owner, 2026-12-09: "Ok,
next", after the 1.235.0 report said that more rules over WordNet's
definitions are not the way and asked for a wider source).

**The second opinion** (`aq_second/3`; option `second`, on). The
sentences of the answer that NO TOOL HOLDS WHOLE (the model's alone, and
those held by their core) go back to the model ONCE, in one call at the
question's end and in a new conversation, each with a number, and the
model says `true`, `false` or `unsure` of each (`aq_judge/2`; the live
round is `judge`):

* true: a sentence that was the model's alone is `item(T, [model],
  twice)`, said as `the model, and the model asked again; no tool checks
  it`; a core keeps its kind;
* false: `dropped(T, denied)` (`the model, asked again, says that it is
  false`), and the items of the nouns the sentence brought go with it,
  `dropped(T1, under(T))`;
* unsure, or no line: as it was.

It is the SAME MODEL'S word twice, not a tool's, and the source says so.
The call counts in the answer's Calls and not against the option
`calls`; with no model, no reply, or a stub with no reply for the round
`judge`, nothing changes.

**The faults the fourth sample found** (1.235.0's not-done items 1 and
3): `A rooster lays eggs.` is not held: where a gloss names the
subject's kind with an adjective right before it whose opposite
(WordNet's antonym) is a word of the subject's own definition, it speaks
of another kind (`aq_other_kind/3`: `laid by female birds`, `adult male
chicken`). `A clamp holds wood.` has its core (`holds things` names no
other thing). `A rake gathers leaves.` is held by rake's example (`rake
leaves`: an irregular plural in the example and in the sentence,
`aq_exc_base/2`).

**The measure** (tools/answer/support.pl; `second` after the file sends
the sentences no check holds whole to the model, twenty-five a call).
Sample 5 is this version's held-out sample (tools/answer/support5.txt),
measured once at each version after the rules were made; the model's
reply for its nouns was cut off at the token limit after three lines, so
it measures sentences:

| | 1.235.0 | 1.236.0 |
|---|---|---|
| sample 3: 50 true held whole / by the core | 21 / 6 | 22 / 6 |
| sample 4: 50 false held whole | 1 | 0 |
| **sample 5 (HELD OUT)**: 50 true held whole / by the core | 22 / 7 | 22 / 7 |
| sample 5: 50 false held | 0 | 0 |
| sample 5, the second opinion: 28 true sentences no check holds whole | | **28 called true** |
| sample 5, the second opinion: 49 false sentences (one not read) | | **49 called false** |

Samples 1 and 2 are as at 1.235.0. **On unseen sentences the tools hold
22 of 50 true sentences whole, as before, and the second opinion marks
the other 28 `twice` and drops every false one.** What that proves is
small: the sample's false sentences are plainly false (`A bison
clucks.`), and a model that wrote them false calls them false. It says
nothing yet of a false sentence the model writes in earnest; the
second opinion is a second source, not a check.

The stub tests: test/answer.pl, 38 sections (2 new), 153 checks; lesson
13 with one part more (30). **The live run, 1.236.0**, the same four
questions: 11 calls, 8 from the cache and 3 new ones, the second
opinions (the whale's answer had no sentence to send). Seven sentences
went from `not checked` to `the model, and the model asked again` (`A
volcano allows molten rock to rise from underground.`, `The wings
produce lift.`), none was denied, and a sentence held by its core keeps
its source. The fifth sample took 3 calls and its second opinion 4.

**Not done** (1.236.0):

1. The second opinion is the model's own. A check by another model, or
   by a source with more than definitions, is not built; and how many
   false sentences a model writes IN EARNEST and then calls true is not
   measured (it wants answers read by a person, not a sample written to
   be false).
2. A sentence a tool holds whole is not sent to the model: a false
   sentence held by a loose rule stays (sample 4 had one, mended by a
   rule).
3. A denied sentence's definitions go with it, and so does a noun's wrong
   sense: `An egg` after `A rooster ...` took `one of the two male
   reproductive glands` (the rooster's `male` chose it).
4. 28 of sample 5's 50 true sentences have no tool: `A badger digs a
   hole.`, `A calf drinks milk.`, `A scraper removes paint.`.
5. The nouns of 1.235.0's list are as they were (8 of sample 4's 24
   wrong; `a water pipe`, `a radio wave`), and sample 5 has three nouns
   only: the sample tool wants a higher token limit for its nouns call.
6. `A pony has hooves.` and `A mixer mixes batter.` are not read.

**1.237.0: EVERY SENTENCE BUT A PROVED ONE, ANOTHER MODEL, AND WHAT A
MODEL WRITES IN EARNEST** (the owner, 2026-12-10: "Next", the 1.236.0
not-done list).

**The second opinion of every sentence but a proved one** (item 2;
`aq_second_kind/1`). The sentences WordNet's definitions hold go to the
model too: a loose rule can hold a false sentence, as `A rooster lays
eggs.` was held through two versions. A `false` drops the model's alone
and a core, as before. Of a sentence a tool holds whole it drops
nothing: a tool's reading and the model's disagree and neither is a
proof, so the item is `item(T, S, disputed(Kind))` and its source says
both (`the model, as WordNet's definition says; the model, asked again,
says that it is false`). A sentence a tool PROVED (`checked`) is not
sent.

**Another model** (item 1). Where the environment names one,
`REASON_LIVE_JUDGE_MODEL`, other than the answering model's, the second
opinion is asked of it (`aq_judge_who/1`, `aq_judge_ask/3`: the same API,
key and address), and the sources say so: kinds `agreed` (`the model,
and another model asked; no tool checks it`) and `denied(other)`
(`another model, asked, says that it is false`). The test endpoint lists
two other models. One answered every call. The other's replies had no
text for two of five calls at 4 000 tokens, and it is not counted.

**What a model writes in earnest** (item 1; tools/answer/earnest.pl).
The samples' false sentences are written to be false. This tool runs
the loop over questions (tools/answer/earnest.txt: 24 of `What is a
pangolin?`'s kind, 24 of `How many legs does a crab have?`'s) with no
second opinion and prints every sentence of the model's as the loop
gives it, for a reader to mark true or false. 47 of the 48 questions
were answered, with 146 sentences (tools/answer/earnest1.txt). The
session that made this version read them: A LANGUAGE MODEL, NOT A
PERSON, from what it knows and with no other source.

| the 146 sentences | |
|---|---|
| read as true | 143 |
| read as false | **0** |
| DAMAGED BY THE LOOP when it wrote a true sentence again | **3** |

So the question of 1.236.0, how many false sentences a model writes in
earnest and then calls true, has no case in this sample: this model, on
these questions, wrote none that the reader could find. What the sample
found is in the loop: `The fungus provides structure and shelter.` came
out as `A lichen provides ...`, `A loom holds long threads under
tension.` as `A loom that holds ...`, and `The front pair of legs
carries claws.` as `The front that pair of legs ...`. The reader misread
the last two (a relative clause with no marker), and the first is the
rule of 1.232.0 for `the N`. They are left for the next version (a rule
changed after a sample is seen is not measured by it). A fourth was this
version's own and is mended: the new reading of `has` gave `A centipede
has to legs.` for `A centipede has 30 to 382 legs.`, because the test
that the written clause is the sentence compared tokens, and a number in
digits is no token (`aq_spaced/2` compares the count of the words too;
the sentence is not read now, and is said in the model's words).

| the 143 true sentences | |
|---|---|
| a tool proves them (`checked`) | 22 |
| WordNet's definitions hold them whole (`supported` 26, `kind` 2) | 28 |
| held by the core alone | 21 |
| the model's alone | 62 |
| not read | 10 |

| the second opinion (tools/answer/support.pl `-- FILE second`) | the same model | another model |
|---|---|---|
| 83 true sentences no check holds whole: called true / unsure / false | 81 / 2 / 0 | 81 / 2 / 0 |
| 28 true sentences a check holds whole: called true / false (`disputed`) | 28 / 0 | 28 / 0 |
| the 3 damaged sentences: called true / unsure / false | 1 / 2 / 0 | 1 / 2 / 0 |

No true sentence is denied by either model, and none a tool holds is
disputed. Of the three damaged sentences each model calls the loom's
true and is unsure of the other two: a second opinion does not catch
what the loop itself damages.

**A noun's sense by the other noun its definition names** (item 3;
`aq_named_def/3`): the first sense by rank whose definition has the word
of another noun of the noun's own sentence, or of a kind of it. `An egg`
after `A rooster lays eggs.` is the `animal reproductive body`, not the
male gland that the rooster's own definition chose. It stands after the
three ways of a noun before the noun and before the answer's words are
asked, and not where the sentence names a whole of the noun and WordNet
has the sense a part of it (a plane's wing keeps the part rule's
ground).

**The plain reading** (item 6): `has` is `have`, and a plural of
WordNet's noun.exc is read where the writer writes the regular one (`A
pony has hooves.`, which WordNet then proves: a hoof is a part of an
ungulate). `A mixer mixes batter.` stays unread.

**The sample tool** (item 5): it counts the whole lines of each kind and
prints `# SHORT` where a kind has fewer than its prompt asks for, and a
kind named before the files is asked alone. Sample 6
(tools/answer/support6.txt) is this version's held-out sample: its
sentences at 16 000 tokens, where the nouns' reply had no text, and its
24 nouns at 32 000.

**The measure** (the samples a version has seen, and sample 6 measured
once at each version after the rules were made):

| | 1.236.0 | 1.237.0 |
|---|---|---|
| sample 3: 24 nouns right | 20 | 21 |
| sample 4: 50 true held whole / by the core | 22 / 2 | 23 / 2 |
| **sample 6 (HELD OUT)**: 50 true held whole / by the core | 14 / 7 | 14 / 7 |
| sample 6: 50 false held whole / by the core | 0 / 1 | 0 / 1 |
| sample 6: 24 nouns right | 14 | **15** |
| sample 6, the second opinion: 47 true sentences read and not proved | | **47 called true**, by each model |
| sample 6, the second opinion: 50 false sentences | | **50 called false**, by each model |

The other counts of samples 1 to 5 are as at 1.236.0. Sample 4's one
more is the pony, read now. Sample 6's one more noun is the screen that
blocks mosquitoes (`netting`). On unseen sentences the tools hold 14 of
50 true ones whole, fewer than the 22 of samples 3 to 5: more rules over
definitions did not carry over, as 1.235.0 and 1.236.0 found. One
disclosure: after sample 6 was measured, the noun rule was told to stand
back where the part rule has a ground (a stub test's wing of a plane
said `names another thing` where `a part of a plane` is the stronger
ground), and the plain reading's test was mended (the centipede, above);
the six samples were measured again after each and no line of any
changed.

The stub tests: test/answer.pl, 40 sections (2 new), 165 checks; lesson
13 with one part more (31). **The live run, 1.237.0**, the same four
questions: 12 calls, 8 from the cache and 4 new ones, the second
opinions, which now carry the sentences WordNet's definitions hold (the
whale's answer has one now: its three such sentences, each called
true). No sentence was denied and none disputed; `A device performs a
useful task.` got `unsure` and stays `not checked`. The earnest sample
took 47 calls and its second opinion 7 calls a model (one of them again
after the centipede was mended); the sixth sample 4
calls (one with no text) and its second opinion 4 calls a model.

**Not done** (1.237.0):

1. THE LOOP DAMAGES SENTENCES when it writes them again: 3 of 146. A
   subject changed (`The fungus` taken for the round's noun, the lichen,
   though the sentence before named `a fungus` as a part of it); the
   reader took a main verb for a relative clause's (`A loom that holds
   ...`, `The front that pair of legs ...`). And `the rest of the body`
   came out as `the body's rest`. Each model's second opinion calls one
   of the three true and none false.
2. No false sentence written in earnest was found, so the second opinion
   is still not measured on one. The reader was a language model: a
   person's reading, or questions on a model's weak ground, are wanted.
3. Questions the loop does not read: `How many stomachs does a cow
   have?`, `How many legs does a millipede have?`, `Why is the sky
   blue?`, `How does a camel survive in the desert?`.
4. Sample 6's nouns: 9 of 24 are wrong or have no sense chosen (a tie
   that ends a game, a row that divides a family, a suit that names a
   defendant, a watch that stands guard, a head that turns, a bolt that
   strikes a tree, a branch that holds leaves, a cast that holds an arm,
   a cup that holds tea).
5. 36 of sample 6's 50 true sentences have no tool that holds them
   whole, and 10 of the 143 earnest sentences are not read (`A cooper is
   a craftsperson.`, `A concert harp has 47 strings.`, `A centipede has
   30 to 382 legs.`).
6. A second opinion with no reply (the second other model at 4 000
   tokens) changes nothing, and the answer does not say that it was
   asked.
7. `A mixer mixes batter.` and `A pore lets sweat out.` are not read.

**1.238.0: THE MODEL'S OWN WORDS** (the owner, 2026-12-10: "Next", sent
while 1.237.0 was in work; the 1.237.0 not-done list).

**The reading says the words of the sentence** (item 1; `aq_reading/4`,
`aq_faithful/3`). The loop says a model's sentence as the writer writes
its claim back, and 1.237.0's first earnest sample came back damaged
three times in 146. The claim's own text is now held to the sentence:

* `same`: the words are the sentence's (a plural of noun.exc apart). As
  before.
* `words`: the content words are the sentence's and the writer moved
  them (`the rest of the body`, `the body's rest`; `doesn't`, `does
  not`). The claim stands, and the sentence is said in THE MODEL'S OWN
  WORDS where the loop changed nothing of the claim.
* `other`: the writer's text has a word the sentence has not, or lacks
  one (the `that` of a relative clause the reader made up: `A loom THAT
  holds long, threads under tension`). The reading is not the
  sentence's, and the sentence is NOT READ (dropped, or kept unread
  under `unread keep`).

A sentence with a pronoun is not held to it, nor one the writer does not
write. Of the 146 sentences of the first sample as the model wrote
them, 128 are `same`, 6 are `words` and 2 are `other`; of the 603
sentences of the six samples, 598 (one by its plural), 0 and 2, and 3
are not read. **The plain reading** takes more of the `other` ones: it tries
each reading of its object, the likelier noun first by SemCor's tags
(`threads` is the plural of thread before WordNet's `threads`, clothing,
which the writer does not write; `gas` stays gas and is no plural of
Ga), and it takes two nouns that WordNet has as one entry (`a sewing
machine`, which the reader read as a sewing THAT a machine makes).

**`the N` that the reply named before** (item 1; `aq_said_before/2`).
`The fungus provides structure and shelter.` after `A lichen is a living
partnership of a fungus and an alga.` speaks of the fungus: `the N` is
the round's noun (1.232.0: a lichen is a kind of fungus in WordNet) only
where no earlier sentence of the reply has the word N, a predicate's
head apart (`A lichen is a composite organism. The organism ...` is
still the lichen).

**A question the reader does not read** (item 3; `aq_plain_question/3`):
`Why is the sky blue?`, `How does a camel survive in the desert?`, `How
many stomachs does a cow have?`. Where a model can be asked and the
question has a noun of WordNet, the loop asks the question as it stands;
the question's nouns are the round's topic, and each sentence of the
reply is read and checked as any other. With no model it is not read, as
before.

**A second opinion with no reply** (item 6) is said in the answer (`The
second opinion (it was asked and gave no reply: no sentence was
judged)`), not under a test's stub. tools/answer/earnest.pl puts `# not
in the answer (WHY):` before a sentence that the loop does not say.

**The measure, held out** (item 2). tools/answer/questions2.txt has 48
new questions, written after the rules were made: 20 of `What is an
axolotl?`'s kind, 20 for a number, 8 that ask why or how. ANOTHER MODEL
than the first set's answered them, and the loop ran over its replies
once at each version, with no rule changed after
(tools/answer/earnest2.txt has the sentences as 1.238.0 gives them):

| | 1.237.0 | 1.238.0 |
|---|---|---|
| questions answered, of 48 | 44 | 48 |
| sentences the model wrote | 134 | 149 |
| of them in the answer | 108 | 115 |
| in the answer and DAMAGED by the loop | **1** | **0** |
| in the answer in the writer's words (`'s` for `of`), not the model's | 6 | 0 |
| not in the answer: not read / another subject / no fact | 20 / 3 / 3 | 25 / 6 / 3 |

The damaged one of 1.237.0 is `A narwhal lives in cold that Arctic
waters.` (the model: `The whale lives in cold Arctic waters.`); at
1.238.0 that sentence is not read. The four questions more are the
ones the reader does not read; they bring 15 sentences, of which 8 are
in the answer.

**The session read the 149 sentences** (a language model, not a person):
148 true, and ONE FALSE IN A DETAIL, `A snail carries one eye at the tip
of each tentacle.` (a land snail has four tentacles and its two eyes are
at the tips of the upper two). So the question of 1.236.0 has a first
case:

| the one false sentence, written in earnest | |
|---|---|
| the tools | held by its core alone (`A snail carries one eye.`) |
| the model that wrote it, asked again | **false** |
| the other model, asked | **true** |

| the 148 true sentences (tools/answer/support.pl) | 1.237.0 | 1.238.0 |
|---|---|---|
| a tool proves them | 17 | 17 |
| WordNet's definitions hold them whole | 18 | 18 |
| held by the core alone | 16 | 16 |
| the model's alone | 77 | 76 |
| not read | 20 | 21 |
| the second opinion of the 110 sent: true / unsure / false | | 109 / 1 / 0, by each model |

One case proves nothing of a rate. It shows that the two second
opinions can differ on a real fault, and that here the writer's own
second look was the better one. No true sentence is denied.

**The seen samples**: no line of the six samples changed. The first
earnest set at 1.238.0: none of its three damaged sentences comes out
damaged (the loom's is read plain and said in the model's words, the
fungus stays the fungus, the front pair of legs is not read), and its
one question not read at 1.237.0 is asked.

The stub tests: test/answer.pl, 42 sections (2 new), 179 checks; lesson
13 with one part more (32). **The live run, 1.238.0**, the same four
questions: 12 calls, all from the cache, and every source as at 1.237.0.
The second set took 48 calls and its second opinions 6 calls a model;
the first set's question more took 1.

**Not done** (1.238.0):

1. MANY SENTENCES ARE NOT READ: 25 of the second set's 149. A number in
   digits (`A piano has 88 keys.`, 8 sentences), an infinitive of
   purpose (`to help digest fat`, `to catch prey`), a word the reader
   does not know (`A luthier is a craftsperson.`, `A millipede has many
   legs.`), two verbs with one object (`A glacier carves and shapes the
   land.`), and `The whale lives in cold Arctic waters.`, which the
   plain reading does not take.
2. A sentence whose subject the loop changed is still said as the writer
   writes it (`An astrolabe shows stars' positions on a flat plate.`),
   and so are two sentences joined (`the body's rest` can come back in
   the answer's paragraph).
3. One false sentence in earnest is one case. More answers, and a reader
   that is no language model, are wanted before a rate is said.
4. A why question's answer speaks of other things than the question's
   nouns: `The air molecules scatter ...` is kept, `A blue light wave
   has a shorter wavelength ...` is dropped as another subject.
5. Sample 6's nouns (9 of 24 wrong or none) and its 36 true sentences
   with no tool are as at 1.237.0.
6. `A mixer mixes batter.` (the writer writes no bare `batter`) and `A
   pore lets sweat out.` are not read.

**1.239.0: NUMBERS, AND MORE SENTENCES READ** (the owner, 2026-12-10:
"Next"; the 1.238.0 not-done list).

**A number in digits** (item 1; `aq_number_words/2`). The reader reads
number words and no digits: `A piano has 88 keys.` was not read. A
sentence with digits is now read as its number words say it (0 to 999,
and a whole number of thousands: `eighty-eight keys`, `three hundred
sixty-five days`), and said with the model's digits. A reading in which
a number is a noun's head is no reading (`A centipede has 30 to 382
legs.`: it has thirty, to legs). The reader does not read `two hundred
four`, and a year (`1945`) stays as it is: such a sentence is not read.

**A NUMBER IS HELD ONLY WHERE A DEFINITION SAYS IT** (found on the way;
`aq_check/4`, `aq_number_said/1`). No tool sees a number. WordNet has
the card as a part of the deck, and that proved `A deck has fifty-three
cards.` as it proved the true sentence; `one` and `two` are no words of
a definition's check at all (`A spider has two legs.` was held by `A
spider has legs.`' words); and `A shark has zero bones.` was PROVED by
`a shark has bones`. Through 1.238.0 that was so of number words, and
digits would have made it so of every number. Now a claim with a number
is held as it stands only where a definition of its subject says that
number before the noun, four words off at most and no other number
between:

| the sentence | 1.238.0 | 1.239.0 |
|---|---|---|
| `A deck has 52 cards.` (a deck: `a pack of 52 playing cards`) | not read | a tool proves it |
| `A deck has 53 cards.` | not read (`fifty-three`: proved) | held by its core, `A deck has cards.` |
| `A spider has eight legs.` (`with eight legs`) | held whole | held whole |
| `A spider has 6 legs.`, `A spider has two legs.` | not read; held whole | held by its core |
| `A spider has eight fangs.` (`eight legs, two poison fangs`) | held whole | held by its core |
| `A year has 365 days.` (`containing 365 (or 366) days`) | not read | held whole |
| `A cube has six faces.` (`six equal squares as faces`) | held whole | held whole |
| `A shark has zero bones.` | a tool proves it | the model's alone |

Any other number is the model's: the claim is checked without it, and a
check that holds that sentence holds the claim's CORE, never the claim.
A definition's own digits are read as words too (`aq_gloss_words/2`).

**Two verbs of one subject** (item 1; `aq_and_parts/3`). The reader
reads `A glacier carves and shapes the land.` as two clauses, and the
loop took the miner's two parts as a sentence not read. Each part is now
a sentence of its own with its subject said again (`A glacier carves.`,
`A glacier shapes the land.`), each checked alone, where the two
clauses written back say the words of the sentence; the paragraph joins
the two parts again, and not the first of them with the sentence before
it (`'$aq_part'/2`).

**The plain reading** stands where the reader's own reading is not the
sentence's (item 1; `aq_reread/3`: `The whale lives in cold Arctic
waters.` had a plain reading, and the reader's refused one hid it), and
it takes two objects joined (`A cow eats grass and hay.`).

**The model's own words, wherever the claim is the model's** (item 2;
`aq_said/6`). The model's sentence is said where the loop changed
nothing of the claim, also where the writer's text has the same words (a
capital, `Arctic`; a plural, `hooves`). Where the loop changed the
SUBJECT alone, the new subject is said with the rest of the model's
sentence (`aq_resubject/5`, the two subjects of one number): `An
astrolabe shows the positions of stars on a flat plate.`, which through
1.238.0 was the writer's `An astrolabe shows stars' positions on a flat
plate.`. Two sentences are joined in their own words
(`aq_join_words/4`), where those are the words of the writer's joined
sentence.

**The measure, held out** (item 3). tools/answer/questions3.txt has 48
new questions, written after the rules were made (20 of `What is an
aardvark?`'s kind, 20 for a number, 8 that ask why or how). The model of
the first set answered them, and the loop ran over the SAME replies once
at each version, with no rule changed after (tools/answer/earnest3.txt
has the sentences as 1.239.0 gives them):

| held out: the third set | 1.238.0 | 1.239.0 |
|---|---|---|
| sentences the model wrote, as the loop has them | 144 | 145 |
| of them in the answer | 122 | 126 |
| in the answer and DAMAGED by the loop | 0 | 0 |
| not in the answer: not read / another subject | 16 / 6 | 13 / 6 |

The model wrote its numbers as words in this set but for two sentences
(`A person has 32 permanent teeth.`, `A child has 20 baby teeth.`), so
the gain is small: those two, and `The diaphragm contracts and flattens
during inhalation.` as its two parts.

**The session read the 145 sentences** (a language model, not a
person): 144 true, and one false in a detail by a strict reading (`A
stalagmite forms when dissolved calcium carbonate hardens after water
evaporates.`: the mineral hardens as carbon dioxide leaves the water;
the sentence is not read, so the loop does not say it).

| the 144 true sentences of the third set (tools/answer/support.pl) | 1.238.0 | 1.239.0 |
|---|---|---|
| a tool proves them | 16 | 11 |
| WordNet's definitions hold them whole | 22 | 18 |
| held by their kind | 1 | 1 |
| held by the core alone | 14 | 23 |
| the model's alone | 78 | 80 |
| not read | 13 | 11 |

The nine that are no more held whole are number sentences whose number
no definition says: `A butterfly has four wings.`, `A cow has one
stomach.`, `A horse has one toe on each foot.`, `A lobster has five
pairs of legs.`, `A unicycle has one wheel.`, `A viola has four
strings.`, `A year has twelve months.`, `The octopus has eight arms.`,
`The wings form two pairs.`. All nine are true: the tools never held
their numbers, and now the kind says so.

**The second opinion of the third set**, of the 122 true sentences sent
(every one but a proved one and one not read): 121 true and ONE FALSE,
the same one by each of the two models, `A cobbler makes new shoes.`.
The session had read it as true, and WordNet's definition says it (`a
person who makes or repairs shoes`); the models hold to the trade's
strict use (a cobbler mends). So the model wrote a sentence in earnest
that the same model, asked again, denies, and the reader and the two
models differ on it. The tools hold that sentence by its core, so the
loop with its second opinion on drops it.

**The seen sets and samples**. The first set's questions (the loop over
the cached replies): 150 sentences at 1.238.0 and 153 at 1.239.0, in
the answer 126 and 133, not read 18 and 14; the astrolabe's two
sentences are in the model's words. The second set's: 149 and 153, in
the answer 115 and 131, not read 25 and 13 (7 of the 8 sentences with
digits are read, `204 squares` is not; 4 sentences of two verbs are
two sentences each). Of the six samples ONE line changes: sample 5's `A
dragonfly has four wings.` goes from proved to its core (true sentences
held whole 22, now 21). The number rule in the two seen earnest sets:

| true sentences held whole / by the core alone / not read | 1.238.0 | 1.239.0 |
|---|---|---|
| tools/answer/earnest1.txt | 50 / 21 / 10 | 37 / 34 / 9 |
| tools/answer/earnest2.txt | 35 / 16 / 21 | 30 / 24 / 13 |

The second set's one false sentence (the snail's `one eye at the tip of
each tentacle`) is held by its core at both versions; the core is now
`A snail carries an eye.`, without the false number.

The stub tests: test/answer.pl, 44 sections (2 new), 190 checks; lesson
13 with one part more (33). **The live run, 1.239.0**, the same four questions:
12 calls, all from the cache, and every answer as at 1.238.0 to the
letter. The third set took 48 calls and its second opinions 5 calls a
model. By the session's mistake the 1.238.0 run of the third set asked
the model again (48 calls more) where it was to read the cache; those
replies are not used and not in the repository.

**Not done** (1.239.0):

1. SENTENCES NOT READ: 13 of the third set's 145, 13 of the second's
   153, 14 of the first's 153. A word the reader or the writer does not
   know (`A luthier is a craftsperson.`, `stringed`, `millipede`, `A
   ukulele has four strings.`, `squid` and `prey` with no article), a
   clause after `when`, `because`, `until` or `where`, a purpose (`to
   help digest fat`, `helps move a joint`), a participle after a noun
   (`a mineral formation hanging from a cave ceiling`), and a number
   the reader does not read (`204 squares`, `30 to 382 legs`).
2. A number that a definition says in other words is the model's (`A
   unicycle has one wheel.`: `a single wheel`; `An octagon has eight
   sides.` is held, by `eight-sided`). And the knowledge base's own
   fact with a number is held by its core too, where no definition says
   the number.
3. Two false sentences in earnest in 440 (three sets), both false in a
   detail, and one more that the reader and the two models differ on:
   still no rate. A reader that is no language model is wanted.
4. A why question's answer speaks of other things than the question's
   nouns (6 sentences of the third set are dropped as another subject:
   `The chlorophyll reflects green light.`).
5. One sentence takes the measure about four minutes at both versions
   (`The larger volume lowers the density of ice below the density of
   liquid water.`); the loop itself answers its question in seconds.
6. Two verbs of one subject share no object (`carves and shapes the
   land` is read as `carves`, and `shapes the land`), and a part can
   stand alone in the answer where the other part is dropped.
7. Sample 6's nouns (9 of 24 wrong or none) and its true sentences with
   no tool are as at 1.237.0; `A mixer mixes batter.` and `A pore lets
   sweat out.` are not read.

**1.240.0: A SENTENCE NOT READ GOES TO THE SECOND OPINION, AND FIVE
MORE ITEMS** (the owner, 2026-12-10: "Next"; the 1.239.0 not-done
list).

**A sentence the reader cannot read** (item 1; option `unread`, now
`second`; `aq_unread/3`, `aq_unread_settle/4`). The reader left 40 of
the 451 sentences of three sets unread, and the loop dropped each one.
No tool can check such a sentence, because it has no claim. But the
second opinion judges a sentence as text. So a sentence not read that
has a word of the round's topic is now sent to the second opinion with
the others, and where the verdict is `true` it is in the answer in the
model's own words, with its source said: `(the model, and the model
asked again; the reader cannot read it, and no tool checks it)`. Any
other verdict, no line for it, option `second` off or no model: dropped
as before. Such a sentence brings no noun to a next round and joins
with no sentence. The 40 unread sentences of the three seen sets, sent
to each of the two models (2 calls a model): 39 `true` and 1 `unsure`
by each (`The front pair of legs carries claws.`). The 39 include the one
sentence that the session read as false in a detail (the stalagmite's,
1.239.0): the second opinion does not see that fault, and the loop
with its second opinion on now says that sentence (run for that one
question: `in the answer, not read`).

**A number that a definition says in other words** (item 2;
`aq_number_forms/2`, `aq_number_held/1`). A definition's `single` is
one, `a pair of` two, `a dozen` twelve, and `two pairs of` four. And a
number that the KNOWLEDGE BASE proves is held as the knowledge base
told it:

| the sentence | 1.239.0 | 1.240.0 |
|---|---|---|
| `A unicycle has one wheel.` (`a single wheel`) | held by its core | a tool proves it |
| `A lizard has four legs.` (`two pairs of legs`) | held by its core | held whole |
| `A unicycle has 2 wheels.`, `A lizard has six legs.` | held by its core | held by its core |
| told `A robot has seven arms.`: `A robot has seven arms.` | held by its core | the knowledge base proves it |
| the same robot: `A robot has eight arms.` | held by its core | held by its core |

**Two verbs, one object** (item 6; `aq_share_object/2`,
`aq_transitive_only/1`). The reader gives the object of `carves and
shapes the land` to the last verb alone, and `A glacier carves.` was
less than the model said. Where the first verb has no object and EVERY
sentence frame that WordNet has for it takes one (`aq_verb_frames/2`
reads data.verb: carve and shape, not vibrate, contract or swim), the
object is the first verb's too: `A glacier carves the land.`. A verb
with a frame of no object keeps none (`The reeds vibrate and produce
sound.`). The paragraph joins the two parts as the model's own sentence
(`'$aq_part'/3` keeps it). A part can still stand alone where the other
part is dropped.

**A definite noun phrase that an earlier sentence named** (item 4;
`aq_on_topic/3`, `aq_named_before/3`). An answer to a why question
speaks of things that the question did not name. A sentence whose
subject is `the N`, where a sentence before it of the same reply named
N (also a sentence that the reader did not read), is on the topic.
Through 1.239.0 it was dropped as another subject.

| not in the answer as another subject, the seen sets | 1.239.0 | 1.240.0 |
|---|---|---|
| the first set (153 sentences) | 6 | 3 |
| the second set (153) | 6 | 3 |
| the third set (145) | 6 | 0 |

The 12 that came back are true and of the question (`The chlorophyll
reflects green light.`, `A hard outer shell surrounds the cavity.`,
`The alga makes food from sunlight.`). Nothing else moved in the three
sets with the second opinion off: not read 14, 13 and 13 as before, and
`A glacier carves.` is `A glacier carves the land.`.

**The measure's reading has the miner's budget** (item 5;
`aq_read_limited/3`). tools/answer/support.pl read one sentence for
four minutes (`The open lattice gives ice a larger volume than liquid
water for the same mass.`; 1.239.0 named another sentence, by mistake).
The loop never read it: the miner stops at 200 million inferences. The
measure's reading now stops there too, the third set takes seconds, and
that sentence is counted as not read, as the loop has it, where it was
the model's alone.

**The measure, held out: a fourth set, and TWO FAULTS OF 1.239.0's OWN
RULE.** tools/answer/questions4.txt has 48 new questions, written after
the rules above were made, answered by the OTHER model (the second
set's). The loop ran over the same replies at each version. Two
questions are not read: WordNet has no quokka, and the loop does not
find the noun of `Why do volcanoes erupt?`. tools/answer/earnest4.txt
has the 140 sentences as the measure gave them. The session read them
(a language model, not a person): 138 true, none false, and TWO THAT
THE LOOP DAMAGED, both by 1.239.0's rule for two verbs of one subject:

- `A seed contains a tiny plant and stored food.` was read as contains
  and STORED, a verb in the past, and the answer said `A seed stored
  food.`;
- `The tilted surface deflects air downward and produces lift.` was
  read as deflects, and PRODUCES (a plural noun) lift; the part
  `Produces lift.` was dropped as another subject.

The rule of method says that a fault found by a held-out sample is
written down and that no rule changes after the measure. **1.240.0 WAS
MENDED AFTER THIS MEASURE** all the same (`aq_and_split/4`: every part
has the tense of the first, and no later part's subject is a verb's -s
form), because the first fault puts a sentence into the answer that the
model did not write. So the third column below is NOT a held-out
result: the fourth set is a seen set for that mend.

| the fourth set | 1.239.0 | 1.240.0 as measured | 1.240.0 mended |
|---|---|---|---|
| sentences as the loop has them | 140 | 140 | 138 |
| in the answer, second opinion off | 127 | 128 | 125 |
| in the answer and DAMAGED by the loop | 1 | 1 | 0 |
| not read / another subject | 8 / 5 | 8 / 4 | 10 / 3 |
| in the answer, second opinion on | | 135 | 134 |
| of them not read, kept by the second opinion | | 8 of 8 | 10 of 10 |
| a true sentence that the second opinion denies | | 1 | 1 |

The gain that was measured held out is small with the second opinion
off (one sentence more) and is the 8 unread sentences with it on, all 8
true in the session's reading. The second opinion did NOT see the
damaged sentence: it called `A seed stored food.` true. And it denied a
true sentence of the model that it was (`A year has 52 weeks plus one
day.`).

| the 138 true sentences of the fourth set (tools/answer/support.pl) | 1.239.0 | 1.240.0 |
|---|---|---|
| a tool proves them | 11 | 11 |
| WordNet's definitions hold them whole | 23 | 23 |
| held by their kind | 2 | 2 |
| held by the core alone | 27 | 27 |
| the model's alone | 68 | 68 |
| not read | 7 | 7 |

**The second opinion over the whole fourth set** (support.pl's
`second`, 25 sentences a call, 6 calls a model), of the 120 true
sentences sent: 119 true and one false by each model (`A shoot becomes
a seedling.`), not the sentence that the loop's own second opinion
denied: a verdict changes with the sentences beside it. Of the two
damaged sentences the same model says `true` (`A seed stored food.`)
and `unsure` (`Produces lift.`), the other model `unsure` of both.

**The seen samples.** Of the six samples one line moves (sample 3's `A
lizard has four legs.`, from its core to held whole: true sentences
held whole 22, now 23). In the third set two lines move (the unicycle's
wheel to proved, and the slow sentence to not read); the first and the
second set are as they were.

The stub tests: test/answer.pl, 46 sections (2 new), 204 checks; lesson
13 with one part more (34). **The live run, 1.240.0**, the same four
questions: 12 calls, all from the cache, and every answer as at 1.239.0
to the letter. The cache has 114 new replies: the 46 answers of the
fourth set, and 68 second opinions (the fourth set in the loop, 46;
support.pl's, 6 a model; the 40 unread sentences, 2 a model; the
stalagmite's question through the loop, 1; trials).

**Not done** (1.240.0):

1. THE SECOND OPINION IS THE ONLY CHECK OF A SENTENCE NOT READ, and it
   is the model's word again. It kept the one sentence of three sets
   that the session read as false in a detail, it called a sentence
   that the loop damaged true, and it denies a true sentence now and
   then (one of 138 in the fourth set, and another one when the
   sentences beside it change). With the second opinion off the
   sentences not read are dropped as before: 40 of 451 in the three
   seen sets, 10 of 138 in the fourth (a clause after `when` or
   `because`, a purpose, `craftsperson`, `ukulele`, `204 squares`, `30
   to 382 legs`). The reader reads no more than it did.
2. Two verbs: where the reader takes the second verb for a plural noun
   (`deflects air downward and produces lift`) or for a verb in the
   past (`a tiny plant and stored food`), the sentence is not split and
   not read; the reader's own reading is not mended. A part can stand
   alone where the other part is dropped.
3. A QUESTION THAT THE LOOP DOES NOT READ gets no answer: a noun that
   WordNet has not (`What is a quokka?`) and a plural noun after `Why
   do` (`Why do volcanoes erupt?`), 2 of the fourth set's 48.
4. Another subject: 6 sentences of the three seen sets and 3 of the
   fourth are still dropped (`A shoot grows upward.` in the answer to
   `How does a seed grow?`; `A tree stops making chlorophyll as autumn
   days grow shorter.`). A thing that the answer names for the first
   time as a subject is not on the topic.
5. A number that a definition says of another noun (`A quadruped has
   four legs.`: `four limbs`) or with the article alone (`A unicorn has
   one horn.`: `a long horn`) is the model's.
6. Two sentences false in a detail in 578 that models wrote in earnest
   (four sets), by a reader that is a language model: still no rate. A
   reader that is no language model is wanted.
7. Sample 6's nouns (9 of 24 wrong or none) and its true sentences with
   no tool are as at 1.237.0; `A mixer mixes batter.` and `A pore lets
   sweat out.` are not read.

**1.241.0: WORDS THAT NO TABLE HAS** (the owner, 2026-12-10: "Next";
the 1.240.0 not-done list).

**The cause of the sentences not read** (item 1). The 50 sentences that
the four seen sets left unread were each given to the reader alone: 43
have no reading at all, 4 have a reading with a `that` the sentence has
not, and 3 are two clauses that the loop does not split. So the reader
is the cause, and the largest single class is A WORD THAT ITS TABLES
HAVE NOT: `millipede` and `tanner` (WordNet has both, the reader's noun
list has neither), `craftsperson`, `landform`, `spinnerets`,
`stringed`.

**A noun's row for the time of a question** (items 1 and 3;
`aq_teach/3`, `aq_new_word/5`; `typology_noun_add/3` and
`typology_adjective_add/2`, new in the reader). Where a word of the
question or of a model's reply is of no class to the reader, the loop
gives the reader a row for it, and takes the row back when the question
is answered:

| the word | its row |
|---|---|
| WordNet has it as a noun, or as the plural of one (`millipede`, `tanner`; `volcanoes`, where the reader's row says `volcanos`) | a noun |
| no class of WordNet has it, and it stands after `a` or `an` (adjectives between or none) at a phrase's end (`A cooper is a craftsperson.`, `a low flat landform at the mouth`) | a noun |
| the same in the QUESTION, after an article or as a plural in -s (`What is a quokka?`, `What are quokkas?`) | a noun |
| the same in a reply, a plural in -s after an adposition (`from spinnerets on the abdomen`) | a noun |
| no class of WordNet has it, it ends in -ed and stands before a noun's or an adjective's word (`a stringed musical instrument`) | an adjective |
| a verb's form (WordNet has `hanging` and `entering` as nouns), a name (`Australia`), a word of the grammar (`why`, `while`, `might`) | none |

No tool knows such a noun, so a sentence about it is the model's alone;
but it is read, it is said in the answer, it goes to the second opinion
as any other, and its nouns go to the next round. Through 1.240.0 `What
is a quokka?` was no question at all.

**Three more rules.** The subject of the FIRST sentence of an answer is
on the topic where the question asks for no definition
(`aq_first_topic/5`): the answer to `Why do volcanoes erupt?` begins
`The magma rises because ...`, and that sentence and the next were
another subject. Where the reader's two clauses are no parts, the
sentence's WORDS are split at `and` before a verb's form in -s, and
each part is read alone with the first part's subject words
(`aq_and_words/3`, item 2: `The tilted surface deflects air downward.`,
`The tilted surface produces lift.`). The plain reading takes a verb's
participle in -ed before a noun (`aq_participle/1`: `A seed contains a
tiny plant and stored food.` is read). And two faults on the way: a
plain question's nouns were read from the STEMS of its words (`Why do
leaves fall?` had the noun `leave`; now `leaf`), and the reader wrote
`an ukulele`: `a` stands before `uk`, `ute`, `uti`, `ura`, `uri` and
`ewe` now (templates/english.pl), so `A ukulele has four strings.` is
read, and proved.

**The measure, held out: a fifth set.** tools/answer/questions5.txt has
48 new questions, written after the rules above were made, answered by
the model of the first and third sets, the loop run over the same
replies once at each version, and no rule changed after. (Seventeen
questions of the first draft were questions, or about nouns, of an
earlier set; they were replaced after the draft's run was counted and
before its sentences were read.) tools/answer/earnest5.txt has the 160
sentences as 1.241.0 gives them.

| held out: the fifth set | 1.240.0 | 1.241.0 |
|---|---|---|
| questions that the loop does not read | 5 | 0 |
| sentences as the loop has them | 139 | 160 |
| in the answer, second opinion off | 105 | 140 |
| in the answer and DAMAGED by the loop | 0 | 0 |
| not read / another subject | 26 / 8 | 14 / 6 |
| in the answer, second opinion on | 127 | 151 |
| of them not read, kept by the second opinion | 22 | 11 |
| not read and dropped / denied by the second opinion | 4 / 0 | 3 / 0 |

The five questions that 1.240.0 does not read ask for a saola, a
blobfish, a kalimba, a didgeridoo and a barista. **The session read the
160 sentences** (a language model, not a person): 160 true, none false,
none damaged. Seventeen are not the model's own words: each is one part
of a sentence of two verbs, or has the question's noun where the model
wrote `the mammal`, `the instrument`, `the telephone` or `the lattice`.
A person may read four differently: three say a hypothesis as a fact
(the flamingo's heat loss; the zebra's outline and its herd mates), and
`A common count gives an earthworm ten hearts.` counts each of five
pairs of arches as two.

| the 160 true sentences of the fifth set (tools/answer/support.pl) | 1.240.0 | 1.241.0 |
|---|---|---|
| a tool proves them | 8 | 8 |
| WordNet's definitions hold them whole | 10 | 11 |
| held by an object or by their kind | 2 | 2 |
| held by the core alone | 22 | 24 |
| the model's alone | 76 | 102 |
| not read | 42 | 13 |

So what is read now and was not is nearly all the MODEL'S ALONE: the
rows make a sentence readable, and no tool knows more of a quokka than
before. (The measure's reading was given the loop's rows after the
held-out run, `aq_read/3`: a fix of the tool, which read 42 of the 160
as unread at both versions; the loop's rules and the table above are
as measured.) **The second opinion over the whole fifth set**
(support.pl's `second`, 6 calls a model), of the 139 true sentences
sent: the same model 136 true and 3 unsure, the other model 137 true
and 2 unsure, NONE false. The same model is unsure of the zebra's two
hypotheses, which the session marked too.

**The seen sets**, the loop over the cached replies, second opinion
off (in the answer / not read):

| | 1.240.0 | 1.241.0 |
|---|---|---|
| the first set, 153 sentences | 136 / 14 | 142 / 8 |
| the second set, 153 | 134 / 13 | 136 / 11 |
| the third set, 145 | 132 / 13 | 136 / 9 |
| the fourth set, 138 and now 147 (both its unread questions are answered) | 125 / 10 | 139 / 5 |

Of the 50 unread sentences 17 are read. Of the six samples no line
moves. The stub tests: test/answer.pl, 47 sections (1 new), 211 checks;
lesson 13 with one part more (35). **The live run, 1.241.0**, the same
four questions: 12 calls, all from the cache, and every answer as at
1.240.0 to the letter. The cache has 110 new replies: 50 answers
(48 of the fifth set, 2 of the fourth) and 60 second opinions (the
fifth set in the loop, 48; support.pl's, 6 a model). Eight answers to
the draft's replaced questions are not used and not in the repository.

**Not done** (1.241.0):

1. THE READER'S OWN GAPS are as they were: 33 of the four seen sets' 598
   sentences and 14 of the fifth's 160 are not read. A noun with a name
   after it (`The planet Mars has two moons.`, `The moon Phobos orbits
   Mars.`: all three sentences of that answer), `helps` or `lets`
   before a verb (`A tendon helps move a joint.`), a participle after a
   noun (`An enzyme called luciferase ...`, `hanging from a cave
   ceiling`), a clause after `when` with no subject (`when
   threatened`), a range (`three to six valves`), `each other`, two
   verbs joined by `or`, and `prey` with no article.
2. A word of no table gets a row only where its place says that it is a
   noun: after `a` or `an`, or in the question. After `the`, or as a
   singular with no article in a reply, it gets none; and a wrong
   spelling in the question is taken for a noun (`What is a
   calculater?` is asked as it stands, and no sentence about a
   calculator is on its topic).
3. Another subject: 9 sentences of the seen sets and 6 of the fifth are
   still dropped (`A touchscreen displays information.`, `A tear gland
   releases tears.`, `A player buzzes lips into one end.`). Each is
   true and of its answer.
4. No tool checks more than before: 102 of the fifth set's 160
   sentences are the model's alone, and the second opinion is the
   model's word again. It still does not see a sentence that the loop
   damaged (1.240.0).
5. A number that a definition says of another noun, or with the article
   alone, is the model's (1.240.0's item 5).
6. Two sentences false in a detail in 738 that models wrote in earnest
   (five sets), by a reader that is a language model: still no rate. A
   reader that is no language model is wanted.
7. Sample 6's nouns (9 of 24 wrong or none) and its true sentences with
   no tool are as at 1.237.0; `A mixer mixes batter.` and `A pore lets
   sweat out.` are not read.

**1.242.0: A SENTENCE READ BY ITS HEAD** (the owner, 2026-12-10: "Next";
the 1.241.0 not-done list, items 1 and 3).

**A sentence read by its head** (item 1; option `heads`, on;
`aq_sentence_head/7`, `aq_heads/2`, `aq_head_read/8`). The reader reads
no `A pangolin rolls into a ball when threatened.`, no `A spider uses
legs to catch prey.` and no `A stalactite is a mineral formation hanging
from a cave ceiling.`: 47 of the 758 sentences of five sets. It reads `A
pangolin rolls into a ball.`, `A spider uses legs.` and `A stalactite is
a mineral formation.`, and each of those is a thing that its sentence
says. So where the reader reads no sentence, the loop makes its HEADS,
the longest first, and reads each until one is read as its own words say
(`aq_reading/4`):

| the head | the rule | an example |
|---|---|---|
| a tail cut | before `when`, `because`, `until`, `where`, `while`, `as` and the like | `A capacitor releases stored charge` when a circuit demands current |
| | before `to` and a verb (a purpose) | `A spider uses legs` to catch prey |
| | before `than`, and before `more` or `less` with `than` after it | `The ocean absorbs red light` more strongly than blue light |
| | before a participle after a noun | `A sundial has a flat face` marked with hour lines |
| | before `who`, `that`, `which` | `A wheelwright is a craftsperson` who builds wooden wheels |
| | before a preposition (never `of`) | `A glacier moves slowly downhill` under the weight of the ice |
| words out | `called X` before the verb | `An enzyme` called luciferase `speeds the reaction` |
| | the noun before a name | The planet `Mars has two moons` |
| | a range's numbers | `A tuba has` three to six `valves` |
| words in | `to` after `helps` | `A tendon helps` to `move a joint` |

The head's claim is the sentence's claim for the topic, the checks, the
pronoun and the next rounds. The loop SAYS THE MODEL'S WHOLE SENTENCE. A
check that holds the head holds that part only, and the kind and the
source say so: `item(S, Sources, head(Kind, Head))`, `the model, checked
by WordNet, for its part `A tuba has valves.' only; no tool checks the
rest`. A head that no check holds leaves the sentence the model's alone
(`item(S, [model], model)`), and a head that a check DENIES drops the
sentence. A sentence read by its head joins with no other sentence (the
join is written from the claims, and the head's claim has not the cut
words), and the second opinion judges it as it judges any sentence that
no tool holds whole.

A cut is made by rules of words, and such a rule is not the grammar.
What keeps a head a thing that its sentence says: no head of a sentence
with a negation or a word that limits (`not`, `never`, `no`, `only`,
`without`, `unless`, `if`, `except`), with a comma, or with a pronoun;
no cut before a preposition where the words after it have `or`, `each`,
`every`, `per`, `some`, `few` or `most` (`A deck has thirteen cards in
each suit.` has no thirteen cards), nor where the head is `X is
ADJECTIVE` (`A lentil is rich in protein.` is no `A lentil is rich.`);
no cut before a preposition, a participle or a relative word where the
head has a superlative; no purpose cut where the head has a verb that
takes a noun and an infinitive (`Heat causes ice to melt.` is no `Heat
causes ice.`). A sentence has four heads at the most, and each is read
within sixty million inferences (a sentence has two hundred million).
The reader has a row for a name for the time of a read
(`typology_name_add/2`, new): a first word with a capital is a name only
where a table has it (`Phobos orbits Mars.`).

**A reading that takes the verb for a noun** (`aq_misread/2`). The
reader read `The device mixes fuel with air for an engine.` as the
device MIXES (a plural noun phrase) that FUEL. Where a claim's subject
is a plural noun with a noun before it, the sentence has that plural
right before the claim's verb, the plural's word is a verb's form in -s
of a word that SemCor has more often as a verb, and the claim's verb is
a noun's word too, the reading is none. One sentence in the 758 of five
sets is so; `The two hard wing covers protect the body.` is not
(`protect` is no noun). The sentence is now read by its head, and said
as `A carburetor mixes fuel with air for an engine.`

**Another subject in the question's own round** (item 3; option `stray`,
keep; `aq_topic_place/5`). Through 1.241.0 the loop dropped a sentence
of a reply whose subject is no noun of the topic and no part, whole or
kind of one. In the five sets it dropped fifteen so, and each is true
and of its answer: `A touchscreen displays information.` in an answer
about a smartphone, `A tear gland releases tears.` of why onions make
people cry, `A shoot grows upward.` of how a seed grows. The model wrote
each as an answer to the question itself. Since 1.242.0 the question's
own round keeps such a sentence as any other (its checks, its second
opinion), and marks it: it brings NO NOUN to a next round. A noun's
round drops it as before, and so does every round under `stray: drop`.
A sentence that the reader cannot read goes to the second opinion in
the question's own round with or without a word of the topic.

**The measure: a held-out sixth set** (tools/answer/questions6.txt,
earnest6.txt). 48 new questions (20 what a thing is, 20 a number, 8 why
or how), written after 1.242.0's rules were made; each question and its
nouns were looked for in the five earlier sets and in the samples
BEFORE the run, and none is there. The model of the second and fourth
sets answered them, and the loop ran once at 1.241.0 and once at 1.242.0
over the same replies. No rule was changed after.

| the sixth set, 158 sentences | 1.241.0 | 1.242.0 |
|---|---|---|
| in the answer, the second opinion off | 138 | 152 |
| not read | 14 | 6 |
| about another subject | 6 | 0 |
| in the answer, the second opinion on | 146 | 155 |
| of them not read and called true | 11 | 6 |
| not read and dropped | 3 | 0 |
| called false by the second opinion | 3 | 3 |

Of the 14 sentences that are in the answer now and were not, 8 are read
by a head and 6 are about another subject; all 14 are true in the
session's reading. Two of the 8 heads have a check that holds them
(`The tundra has permanently frozen subsoil.`, and the core `A mantis
uses.` of `A mantis uses two front legs.`), and 6 leave the sentence
the model's alone. The session read all 158: 156
true, 2 FALSE IN A DETAIL (`The turbine drives generators and engines.`,
and `The expansion valve cools the compartment.`, one part of a sentence
of two verbs), none damaged. Twelve are not the model's own words (eight
parts of four sentences of two verbs, four with the question's noun for
`the instrument`, `the tool`, `the machine`). In the loop the second
opinion called both false sentences false, and one true sentence too
(`A caliper has two adjustable jaws.`). tools/answer/support.pl over
earnest6.txt: unread 17 to 9, head 0 to 2, the model's alone 74 to 80;
checked 14, supported 18, kind 3 and core 32 at both versions. The
second opinion over the whole set (seven calls a model): each model
called all 133 true sentences that it was asked true; of the two false
ones each called the turbine's false and the valve's true.

**The seen sets** (the second opinion off; in the answer, not read,
another subject):

| set | sentences | 1.241.0 | 1.242.0 |
|---|---|---|---|
| 1 | 153 | 142, 8, 3 | 150, 3, 0 |
| 2 | 153 | 136, 11, 3 | 147, 3, 0 |
| 3 | 145 | 136, 9, 0 | 144, 1, 0 |
| 4 | 147 | 139, 5, 3 | 145, 2, 0 |
| 5 | 160 | 140, 14, 6 | 153, 7, 0 |

(Set 2 has three sentences more that say no fact, at both versions.)
Over the six sets 40 sentences are read by a head (9 with a check that
holds the head, 31 the model's alone) and 19 of another subject are
kept. The session read the 40 heads: each is a thing that its sentence
says. Several say little (`A bear lives.`, `A tamarin lives.`, `A
sousaphone wraps.`, `The delta forms.`). The six samples of true and
false sentences: no line moves. support.pl's unread over earnest1 to
earnest5: 7, 11, 8, 4, 13 to 2, 3, 1, 1, 6.

What the change costs in truth: `A stalagmite forms when dissolved
calcium carbonate hardens after water evaporates.` (set 3, false in a
detail) was not read and so not said with the second opinion off; it is
read by its head now, and is the model's. The loop says more of what the
model wrote, and with the second opinion off it says more of the model's
faults too.

A live run of four questions (`What is a calculator?`, `What is a
volcano?`, `A whale is not a fish. What is a whale?`, `Why do birds
fly?`): 12 calls, 11 of them from the cache. Three answers are as at
1.241.0. The calculator's keeps `A user enters numbers and operations
with a keypad.` and `A display shows the result.`, which 1.241.0
dropped as about another subject; the second opinion called both true.

test/answer.pl: 233 checks in 49 sections (new: `heads`, `stray`; the
older sections that teach the topic rule set `stray: drop`, and
`not_read_second` has sentences with no head). Lesson 13: part 36.

**Not done** (1.242.0):

1. THE READER'S GAPS THAT HAVE NO HEAD: 16 of the five seen sets' 758
   sentences and 6 of the sixth's 158 are not read. A list with no
   comma (`A tamarin eats insects fruit and tree sap.`, `The tundra
   supports mosses lichens and low shrubs.`), two verbs joined by `or`
   (`A whisk mixes ingredients or beats air into food.`), `makes` or
   `lets` before a noun and a verb (`The moving air makes the starlight
   flicker ...`), a word of no table before a noun (`A trichordo
   bouzouki`, `major arcana cards`), an adjective and a participle
   after `are` (`The hindwings are membranous and folded under the
   forewings.`), and `prey` with no article after an adjective.
2. A HEAD IS MADE BY RULES OF WORDS, not by the grammar. All 40 heads of
   the six sets are things that their sentences say, but 32 of them
   were seen while the rules were made, and the rules that refuse a cut
   (a negation, `in each`, a superlative, `X is ADJECTIVE`, a verb with
   a noun and an infinitive) were written from thought: no sentence of
   the six sets tests them. Several heads say little (`A bear lives.`),
   so the check of such a head holds little. No head is made of a
   sentence with a comma or a pronoun. A sentence that the reader does
   not read costs up to four reads more, of sixty million inferences
   each.
3. ANOTHER SUBJECT IN THE QUESTION'S OWN ROUND is kept with no test of
   what it is about: the 19 of the six sets are of their answers, and
   the models did not drift; a model that does (`A bank lends money.`
   in an answer about a geode, the tests' stub) is kept too. The second
   opinion judges truth, not the topic.
4. No tool checks more than before: of the sixth set's 158 sentences
   83 are the model's alone in the loop, and a head's check holds its
   part only (9 sentences of six sets).
5. 1.241.0's item 2 is as it was: a word of no table gets a row only
   after `a` or `an`, or in the question (the measure reads `The
   gharial has a long narrow snout.` alone as not read; the loop, which
   has the question's row, reads it), and a wrong spelling in the
   question is taken for a noun.
6. A number that a definition says of another noun, or with the article
   alone, is the model's (1.240.0's item 5).
7. Four sentences false in a detail in 916 that models wrote in earnest
   (six sets), by a reader that is a language model: still no rate. In
   the loop the second opinion called both of the sixth set's false,
   and one true sentence false; in a list with no question each model
   called one of the two true. A reader that is no language model is
   wanted.
8. Sample 6's nouns (9 of 24 wrong or none) and its true sentences with
   no tool are as at 1.237.0; `A mixer mixes batter.` and `A pore lets
   sweat out.` are not read.

**1.243.0: TWO PARTS THAT `or` JOINS, A LIST WITH NO COMMA, MORE WORDS
WITH A ROW** (the owner, 2026-12-10: "Next"; the 1.242.0 not-done list,
item 1).

1.242.0 left 25 sentences of the six sets out of the answers: the
reader read none of them, and none had a head. This version reads 17
of them. Each change below is for a shape that those sentences have.

**Two verbs that `or` joins** (`aq_or_parts/4`, `aq_sentence_either/8`).
`A whisk mixes ingredients or beats air into food.` says neither `A
whisk mixes ingredients.` nor `A whisk beats air into food.`: the model
said one OR the other. So the two are not two sentences, as the parts
of `and` are (1.239.0). The sentence stays ONE item with the model's
own words, and each part goes to the checks alone:

| what the checks say of the parts | the sentence |
|---|---|
| a check holds one part whole | held: `P or Q` is true where P is. Kind `either(Kind, Part)`, and the source says `..., by its part `A whisk mixes ingredients.', one of two that `or' joins` |
| a check denies every part | dropped |
| any other case (a part held by its core alone, a part denied and the other not held) | the model's alone |

The parts are the reader's two clauses where they say the words of the
sentence, or the words split at `or` before a verb's form: a form in -s
after a first verb in -s, or the base after a plural subject (`The
episodes focus on a topic or tell a story.`). The sentence stores no
fact and joins with no other; the claim for the topic is its first
part's. Where the loop names the subject (`The tool spreads mortar or
digs small holes.`, the tool a trowel), the sentence has the new
subject and the rest of the model's words.

**The second verb read as a noun of a list** (`aq_list_misread/2`).
The reader read the whisk's sentence as a whisk that mixes ingredients
or BEATS, a plural noun with `air into food` after it, and the writer
writes that claim back in the sentence's own words, so 1.238.0's check
of the words did not see it. `A handle holds the blade and guides the
cut.` was in set 3's answers so: one claim with the object `the blade
and guides`. Such a reading is none now (a singular subject, a bare
plural in a list, that plural right after `and` or `or` in the
sentence with a word after it that is no `of`, and a word that SemCor
has more often as a verb than as a noun). With `and` the sentence is
then two sentences (`A handle holds the blade.`, which WordNet's
definition holds, and `A handle guides the cut.`); with `or` it is the
item above.

**A list with no comma** (`aq_rw_list/2`). `A tamarin eats insects
fruit and tree sap.` and `The tundra supports mosses lichens and low
shrubs.` are read as with the comma: a plural noun right before a
noun's or an adjective's word, after a verb, with `and` or `or` later
and no preposition between; not after a verb that WordNet's frames
give two objects (`The plant gives animals food and shelter.`). The
reading with the comma says all that the sentence says. So the claim
has the kind that its own check gives, and no `head(...)`; 1.242.0's
`to` after `helps` is such a reading too (`A tendon helps move a
joint.` is `model` now, and was a head).

**More words with a row** (`aq_new_word/5`). 1.241.0 gave a noun's row
to a word that the reader has in no class. Four cases more:

| the word | the row | the sentence |
|---|---|---|
| the reader has it only as a verb, WordNet has a noun, and it stands after `a` or `an` where a noun stands | a noun's | `What is a whisk?`, `A whisk mixes ingredients.` |
| an animal's or a person's noun with a plural of another word, bare after a verb's form, an adjective, `and`, `or` or a preposition | the noun may stand bare (`typology_noun_bare_add/2`) | `The owl catches nocturnal prey.`, `The narwhal eats fish and squid.`, `A spider uses legs to catch prey.` |
| a plural of WordNet's noun.exc before a noun | a noun of its own word | `major arcana cards` (arcana, of arcanum) |
| a word of no table after `the` where a noun stands, or after an article before a noun's word | a noun's | `The hindwings are membranous ...`, `A trichordo bouzouki has six strings.` |

A form of a known word gets no such row (`aq_inflected/1`): the first
cut made `shorter` a noun in `a shorter wavelength`, and the sentence,
which 1.242.0 read, was not read.

**The heads** (1.242.0). Two cuts more, and one sentence more that is
read by its head:

* a cut before `and` and a verb (`The moving air makes the starlight
  flicker` and change brightness); not where the head has a word that
  takes two things together (`mixes`, `joins`, `separates`), and not
  where the head would end with a verb whose object comes after the
  second verb (`A bat uses the echoes to locate` and catch prey);
* a cut before a preposition with `or` in the tail, where an article or
  a preposition comes after each `or` (`A periscope lets a viewer see
  objects` above or around a barrier; `A bellows supplies air` to a
  fire or a musical instrument). `or` and a verb in the tail still
  stops the cut: `A bird flies in the sky or walks on the ground.` is
  no `A bird flies.`;
* a statement that the reader took for a PHRASE (`A bellows supplies
  air ...` read as one noun phrase, `The purr vibration may support
  healing.`) was dropped as a sentence that says no fact. It is a
  sentence not read: it is read by its head, or it goes to the second
  opinion.

**The plain reading** (1.235.0) takes a noun before a noun that WordNet
has as no one entry (`The layer weakens the leaf stalk.`, `A major
arcana group has 22 cards.`; the first noun no number's word and no
word that is more often a verb), and a number of two words with a
hyphen (`twenty-two cards`).

**The measure, on a set that the rules did not see.** A seventh set of
48 questions (tools/answer/questions7.txt: 20 ask what a thing is, 20
ask for a number, 8 ask why or how), written after the rules above were
made; each question and its nouns were looked for in the six earlier
sets and in the samples first. The model of the first, third and fifth
sets answered them, and the loop ran once at 1.242.0 and once at
1.243.0 over the same replies. No rule changed after.

| the seventh set, 152 sentences | 1.242.0 | 1.243.0 |
|---|---|---|
| second opinion off: in the answer | 141 | 144 |
| not read | 10 | 8 |
| dropped as a sentence that says no fact | 1 | 0 |
| second opinion on: in the answer | 150 | 151 |
| of them not read, and called true | 10 | 8 |
| dropped: says no fact | 1 | 0 |
| dropped: called false | 1 | 1 |

Three sentences more are in the answers, each true and each the
model's alone: `A player strikes the strings with small hammers or
plucks the strings with fingers.` (two parts that `or` joins; no check
holds a part), `A ladle scoops soup or stew from a pot.` (the reader's
own two clauses, `A ladle scoops soup.` and `A ladle scoops stew from a
pot.`: `from a pot` goes with the second only) and `The closed vocal
cords produce the hic sound.`.

**A wrong reading that the set found, mended after the measure.** The
third of those was read WRONG: `hic` got a noun's row as a word of no
table before a noun's word, and the reader then read `the hic` as the
object and `sound` as an adverb. The text said was the model's own, but
the claim was not the sentence's, and a next round would ask what a hic
is. That reading is none now (`aq_misread/2`, its second clause: an
adverb whose word is a noun's, right after a word with a row of the
question). The table above is the measure; AFTER THE MEND the sentence
is not read again: 143 in the answer with the second opinion off, 9 not
read; 151 with it on, as before. The six seen sets are the same line
for line with and without the mend. This is 1.240.0's method: the
held-out number is said as it was measured, and the fault that the set
showed is mended and named.

The session read all 152 (tools/answer/earnest7.txt): 151 true, 1
false in a detail (`A diatonic scale uses eight notes.`: seven; the
eighth is the first again), none damaged. Fourteen are not the model's own words (six
parts of three sentences of two verbs, seven with the question's noun
where the model wrote `the bird`, `the wheel` or `the instrument`, one
with `its mantle's edge`). The eight that were not read at the
measure (nine with the hic sentence, after the mend): `The
lobes push engine valves open.`, `The number of eyes on a scallop can
reach about two hundred.`, `A mackerel has ten finlets.` (a word of no
table after a number), `A sitar has six or seven played strings.`, `A
checkerboard has 204 squares of all sizes.` (the reader reads `two
hundred` and no `two hundred four`), `The lines carry five seven and
five syllables.`, `Atmospheric pressure pushes liquid up the shorter
leg into the tube.` and `The gluten network traps gas bubbles.`.

The gain on the held-out set is small, 3 of 11 at the measure and 2 of
11 after the mend, and smaller than on the sets that the rules were
made from, 17 of 25: the shapes of a new set's unread sentences are
mostly new shapes.

With the second opinion on, the sentence that it called false at both
versions is TRUE: `A dodecahedron has twenty vertices.`, the answer to
its question. The second opinion drops a true sentence here, and the
false one (`A diatonic scale uses eight notes.`) it called true in the
loop. In support.pl's list of the set, with no question, each of the
two models called the false one false, called 103 of the 106 true
sentences that no check holds whole true, 3 unsure, and none false.

support.pl over earnest7.txt, 1.242.0 and 1.243.0 (at the measure):
checked 16, supported 19, kind 3, core 22 and head 3 at both; the
model's alone 79 and 81; not read 9 and 7. No check holds the false
sentence at either.

**The six seen sets** (second opinion off; a sentence is in the answer
or not):

| set | sentences | 1.242.0 in, out | 1.243.0 in, out |
|---|---|---|---|
| 1 | 153 | 150, 3 | 150, 3 |
| 2 | 153 | 147, 6 | 151, 2 |
| 3 | 145, 146 at 1.243.0 | 144, 1 | 145, 1 |
| 4 | 147 | 145, 2 | 147, 0 |
| 5 | 160 | 153, 7 | 158, 2 |
| 6 | 158 | 152, 6 | 158, 0 |

Set 3 has a sentence more: `A handle holds the blade and guides the
cut.` is two sentences, and WordNet's definition holds the first. Of
the 17 sentences that are newly in the answers, 15 are the model's
alone, one is held by a part (`A whisk mixes ...`, either), and one by
its head's check (`A periscope lets a viewer see objects`, which
WordNet's definition holds). Four sentences that were in the answers
changed their kind: `A spider uses legs to catch prey.` is read whole
now, and WordNet's definition holds it (a head that no check held at
1.242.0); `A mantis uses two front legs for grasping prey.` is held by
its core as a whole sentence (by its head's core before); and `A
tendon helps move a joint.` and `The owl flies silently toward prey.`
are read whole and are the model's (heads before). The eight that are
still out: `A lichen
is a living partnership of a fungus and an alga or a cyanobacterium.`,
`The front pair of legs carries claws.`, `A few starfish have more
arms.`, `A chessboard contains 204 squares of all sizes.`, `The purr
also helps a cat self-soothe during stress.`, `The open lattice gives
ice a larger volume than liquid water for the same mass.`, `The number
sixty counts the seconds in one minute.` and `A later infection meets
a fast defense and causes little or no illness.`.

support.pl over earnest1.txt to earnest6.txt, the sentences not read:
2, 3, 1, 1, 6 and 9 at 1.242.0; 2, 2, 1, 0, 2 and 1 at 1.243.0. The six
samples (support.txt to support6.txt): the counts of true and false
sentences that a check holds are as at 1.242.0 in all six; sample 4's
`A mixer mixes batter.` is read now (held by its core), and two nouns
have another reason for the same sense (`bill`, right; `watch`, wrong).

A live run of four questions (`What is a calculator?`, `What is a
volcano?`, `A whale is not a fish. What is a whale?`, `Why do birds
fly?`): 12 calls, all 12 from the cache; the four answers are the
answers of 1.242.0, line for line.

test/answer.pl: 251 checks in 51 sections (new: `or_parts`,
`more_rows`; `not_read_second` has sentences that this version does not
read, as the trowel's `or` is read now). Lesson 13: part 37, and part
34 has other sentences.

**Not done** (1.243.0):

1. THE READER'S GAPS THAT ARE LEFT: 8 of the six seen sets' 917
   sentences and 9 of the seventh's 152 are not read. A number past two
   hundred with its ones (`204 squares`: the reader reads `two hundred`
   and no `two hundred four`), a word of no table after a number (`ten
   finlets`), numbers in a list with no comma (`five seven and five
   syllables`), `six or seven played strings`, an adjective after its
   object (`push engine valves open`), `the front pair of legs` as a
   subject, `a few starfish`, `can reach about two hundred`, `up the
   shorter leg into the tube`, `The gluten network traps gas bubbles.`,
   a helper verb and a verb with a hyphen (`helps a cat self-soothe`),
   and three long sentences with `no`, `than ... for` and `of ... and
   ... or`.
2. THE NEW RULES ARE RULES OF WORDS, as the heads are. On the held-out
   set they read 3 sentences more of 11, and one of the 3 wrong (the
   `hic sound`, mended); on the sets that they were made from, 17 of
   25. The rules that refuse (no comma after a verb of two objects, no
   cut before `and` after a verb that wants its object, no row for a
   form of a known word, the list misreading) were written from thought
   or from one sentence each. A word of no table that gets a row
   before a noun's word can still be read in a wrong place of its
   sentence: the mend sees only the adverb.
3. `P or Q` IS HELD BY ONE PART only where the two parts are the
   sentence's two halves. Where `or` joins two nouns and a phrase comes
   after them (`A ladle scoops soup or stew from a pot.`), the reader's
   parts are `A ladle scoops soup.` and `A ladle scoops stew from a
   pot.`: a check that holds the first would hold the sentence, and the
   first has no `from a pot`. The source names the part, so the reader
   of the answer sees what was checked; no sentence of the seven sets
   is held so. A sentence of three parts with `or`, and `or` with
   `is`, are not read as parts.
4. THE SECOND OPINION DROPPED A TRUE SENTENCE in the loop (`A
   dodecahedron has twenty vertices.`) and kept the set's false one; in
   a list with no question each model called the same false one false.
   It is one call, and its verdict moves with what stands around a
   sentence.
5. No tool checks more than before, but for two sentences of seven sets
   (the whisk's, by a part; the spider's, read whole): of the seventh
   set's 143 sentences in the answer 80 are the model's alone.
6. 1.242.0's items 2 (a head is made by rules of words; its cost), 3
   (another subject in the question's own round has no test of its
   subject), 5 (a wrong spelling in the question is taken for a noun)
   and 6 (a number that a definition says of another noun) are as they
   were.
7. Five sentences false in a detail in 1 068 that models wrote in
   earnest (seven sets), by a reader that is a language model: still no
   rate. A reader that is no language model is wanted.
8. Sample 6's nouns (9 of 24 wrong or none) are as at 1.237.0; `A pore
   lets sweat out.` is not read (`A mixer mixes batter.` is read now).

**1.244.0: A NUMBER OF ONE WORD, AND MORE PLAIN READINGS** (the owner,
2026-12-10: "Next"; the 1.243.0 not-done list, item 1).

1.243.0 left 17 sentences of the seven sets out of the answers: 8 of
the six seen sets and 9 of the seventh. This version reads 8 of the 17.
Each change below is for a shape that those sentences have. ON A NEW
HELD-OUT SET THE CHANGES GAIN NOTHING (below): the two versions give
the same answers there.

**A number that the reader reads in no words** (`aq_number_text/2`,
`aq_number_hyphen/2`). The reader reads `three hundred sixty-five days`
and `three hundred thirteen days`, and no `two hundred four squares`:
after `hundred` it takes a number's word that is an adjective's, and
one to twelve, twenty, thirty, forty and fifty are determiners. It
reads no thousands with hundreds after them. Such a number is ONE WORD
with hyphens for the reading (`two-hundred-four`; 1,440 is
`one-thousand-four-hundred-forty`), and the word gets an adjective's
row for the question (`aq_teach/3`, `aq_hyphen_numbers/2`), as
`sixty-five` is an adjective to the reader: `A chessboard contains 204
squares of all sizes.` is `np(square, pl, indef, ['two-hundred-four'])`
of all sizes. The answer says the model's digits. A comma before each
three digits is read (`aq_number_value/3`). A YEAR STAYS in digits
(`aq_year/2`: four digits, 1000 to 2100, after `in`, `since`, `until`,
`by`, `during`, `from`, `before`, `after` or `around`): `The war ended
in 1945.` is read by its head, as before.

**More rows** (`aq_new_word/5`). A word that no table has, after a
number, is a plural noun (`A mackerel has ten finlets.`). A noun that
the reader has only in the singular gets a plural the same as it
(`typology_noun_same_add/2`) where it stands before `have`, `are` or
`were` with nothing, a number, or `few`, `many`, `several`, `some`,
`most`, `all`, `both`, `these`, `those` or `other` before it (`A few
starfish have more arms.`).

**A range, and numbers in a list.** `A sitar has six or seven played
strings.` is read by its head `A sitar has played strings.`
(`aq_rw_range/2` takes `or` as it took `to`): the head has no number,
so the tools hold the strings and not their count. `The lines carry
five seven and five syllables.` gets the comma of its list
(`aq_rw_list/2`, a number's word before a number's word after a verb)
and is said as the model wrote it.

**The plain reading** (`aq_plain_read/3`) is the loop's own reading of
`SUBJECT VERB OBJECT [PREPOSITION NOUN PHRASE]`, kept only where the
writer writes the sentence back from it. It takes three shapes more:

- a PLURAL SUBJECT with the verb's base form (`The closed vocal cords
  produce the hic sound.`, which the reader read wrong at 1.243.0);
- a subject with `of` (`The front pair of legs carries claws.`:
  `of(np(leg, pl), np(pair, sg, def, [front]))`);
- two objects that `or` joins, with one phrase after them (`A ladle
  scoops soup or stew from a pot.`: ONE claim, `or([soup, stew])` and
  `from a pot`).

It stands where the reader's own reading is a misreading too
(`aq_misread/2`, `aq_list_misread/2`), not only where the reader reads
nothing. The third shape ends 1.243.0's item 3 for this sentence: the
reader's two parts were `A ladle scoops soup.` and `A ladle scoops stew
from a pot.`, and a check of the first would hold a sentence that says
more. And for the sentences that still have two parts, a part's check
holds the sentence only where `or` stands before a verb
(`aq_or_halves/1`: the parts are then the sentence's two halves).

**A determiner that counts is no article** (`aq_repeats/2`,
`aq_counting/1`). The loop drops a sentence that says nothing an
earlier one does not, a noun phrase's article aside. Through 1.243.0
EVERY determiner was aside: `A few starfish have more arms.` was a
repeat of `A starfish has five arms.` (nothing showed, for the reader
did not read it). A number, `more`, `fewer`, `less` and `no` are a part
of the claim now; `Some starfish have five arms.` after `A starfish has
five arms.` is a repeat still. And a determiner that is no article is a
part of a subject's key for the paragraph's `It` and `They`
(`aq_lead_note/3`): `Starfish have six arms.` after `A few starfish
have more arms.` is not `They have six arms.` (the few).

**Faults of the first cut, found on the seen sets before the measure.**
The first cut of the plural subject took a verb's `-s` form for a
plural noun: `The spleen helps fight infection.` was `the spleen helps`
(plural) that `fight` infection, and the writer wrote the sentence
back. Over the seven sets, four sentences that 1.243.0 read were not
read (the plain reading replaced a right reading, and a later check
refused it), one had another claim (`The capybara lives near water in
South America.`: `lives` a noun), and one lost its two parts. The cause
was one: a plural subject's last word is no verb's `-s` form of a word
that SemCor has as a verb as often as a noun (`aq_plain_verb/4`). After
the mend the seven sets differ from 1.243.0 only in the lines below.
This is CLAUDE.md's rule at work: a row rule or a reading is tried on
the sentences that the reader already reads.

**The measure, on a set that the rules did not see.** An eighth set of
48 questions (tools/answer/questions8.txt: 20 ask what a thing is, 20
ask for a number, 8 ask why or how), written after the rules above were
made; each question and its nouns were looked for in the seven earlier
sets and in the samples first. The model of the second, fourth and
sixth sets answered them, and the loop ran once at 1.243.0 and once at
1.244.0 over the same replies. No rule changed after.

| the eighth set, 151 sentences | 1.243.0 | 1.244.0 |
|---|---|---|
| second opinion off: in the answer | 148 | 148 |
| not read | 3 | 3 |
| second opinion on: in the answer | 149 | 149 |
| of them not read, and called true | 3 | 3 |
| dropped: called false | 2 | 2 |

THE TWO VERSIONS ARE THE SAME, line for line, and each sentence in the
answer has the same kind at both. The new rules read none of the three
sentences that are not read: `The reeds vibrate and produce musical
notes when keys open air passages.`, `A futsal team uses four outfield
players alongside the goalkeeper.` and `A competitor enters all five
events.` have other shapes. The set has two sentences with a number in
digits (`A mahjong set has 144 tiles.`, `A standard set contains 36
tile types.`); 1.243.0 read both. The other side of the same result:
no sentence that 1.243.0 read is read in another way, so the set shows
no fault of the new rules.

So the gain is on the sets that the rules were made from, and only
there: 8 of 17. On held-out sets the rules of words gained 3 of 11 at
1.243.0 and 0 of 3 now. The loop reads 148 of a new set's 151
sentences before any new rule; each sentence that is left has a shape
of its own, and a rule for each shape of the seen sets does not read
the next set.

The session read all 151 (tools/answer/earnest8.txt): 149 true, 2 false
in a detail (`A tight wrapper slows both changes.`: a wrapper slows the
bread's loss of water, not the change of its starch; `A standard set
contains 36 tile types.`: 34 kinds, or 42 faces with the flower and
season tiles), none damaged. Nine are not the model's own words (four
parts of two sentences of two verbs, five with the question's noun
where the model wrote `the monkey`, `the bird`, `the instrument`, `the
tool` or `the grassland`).

With the second opinion on, the loop dropped two sentences at both
versions: the wrapper's (false: right) and `A competitor completes
seven events over two days.`, which is TRUE. It kept the other false
one (the tile types). In support.pl's list of the set, with no
question, the verdict on the tile types moved with the list: among the
120 sentences of one call each of the two models called it false; in a
call with two sentences each called it true (and the wrapper's
`unsure`). With the session's marks as they stand, the same model
called 118 of the 119 true sentences that no check holds whole true and
1 unsure; the other model 115 true and 4 unsure; none false.

support.pl over earnest8.txt, the same at both versions: of the 149
true sentences checked 13, supported 10, kind 5, core 20, head 1, the
model's alone 98, not read 2. No check holds a false sentence.

**The seven seen sets** (second opinion off; a sentence is in the
answer or not):

| set | sentences | 1.243.0 in, out | 1.244.0 in, out |
|---|---|---|---|
| 1 | 153 | 150, 3 | 152, 1 |
| 2 | 153 | 151, 2 | 152, 1 |
| 3 | 146 | 145, 1 | 145, 1 |
| 4 | 147 | 147, 0 | 147, 0 |
| 5 | 160 | 158, 2 | 158, 2 |
| 6 | 158 | 158, 0 | 158, 0 |
| 7 | 152 | 143, 9 | 148, 4 |

1 052 and 1 060 of 1 069. Of the eight sentences that are newly in the
answers, three are held by their core (`A few starfish have more
arms.`, and the two boards' `204 squares of all sizes`: the tools hold
the squares, the number is the model's), one by its head's check (the
sitar's strings, with no number), and four are the model's alone (`The
front pair of legs carries claws.`, `A mackerel has ten finlets.`,
`The lines carry five seven and five syllables.`, `The closed vocal
cords produce the hic sound.`). Two sentences that were in the answers
changed their kind, and both are the model's alone now: the ladle's
(one claim; a head before) and `A mackerel has eighteen fins when
finlets count as fins.` (read whole with the row for `finlets`; at
1.243.0 its head `A mackerel has eighteen fins.` was held by its core).
The nine that are still out: `A lichen is a living partnership of a
fungus and an alga or a cyanobacterium.`, `The purr also helps a cat
self-soothe during stress.`, `The open lattice gives ice a larger
volume than liquid water for the same mass.`, `The number sixty counts
the seconds in one minute.`, `A later infection meets a fast defense
and causes little or no illness.`, `The lobes push engine valves
open.`, `The number of eyes on a scallop can reach about two hundred.`,
`Atmospheric pressure pushes liquid up the shorter leg into the tube.`
and `The gluten network traps gas bubbles.`. The sets' files
(earnest.txt to earnest7.txt) keep the lines of the version that made
them.

support.pl over earnest1.txt to earnest7.txt, the sentences not read:
2, 2, 1, 0, 2, 1 and 7 at 1.243.0; 1, 1, 1, 0, 2, 1 and 3 at 1.244.0.
The six samples (support.txt to support6.txt) are the same line for
line at both versions.

**Seen in a probe, not mended.** `A baby has about 300 bones.`: the
reader takes `about` for a preposition, the claim has no object, and
the loop says the sentence as held by its core `A baby has about
bones.`. It is so at 1.243.0 too. No sentence in the answers of the
eight sets has `about` before a number (the scallop's is not read).

A live run of four questions (`What is a calculator?`, `What is a
volcano?`, `A whale is not a fish. What is a whale?`, `Why do birds
fly?`): 12 calls, all 12 from the cache; the four answers are the
answers of 1.243.0, line for line.

test/answer.pl: 258 checks in 52 sections (new: `more_numbers`;
`not_read_second` and one check of `own_words` have sentences that this
version does not read, as `A trowel has 204 uses.` and `The front pair
of legs carries claws.` are read now). Lesson 13: part 38, and parts 32
and 34 have other sentences.

**Not done** (1.244.0):

1. THE READER'S GAPS THAT ARE LEFT: 9 of the seven seen sets' 1 069
   sentences and 3 of the eighth's 151 are not read. An adjective after
   its object (`push engine valves open`), `can reach about two
   hundred`, `up the shorter leg into the tube`, a noun before a noun
   that the writer does not write (`gas bubbles`), a helper verb and a
   verb with a hyphen (`helps a cat self-soothe`), `The number sixty
   counts ...`, `alongside the goalkeeper`, `all five events`, two
   verbs before `when`, and three long sentences with `no`, `than ...
   for` and `of ... and ... or`.
2. THE RULES OF WORDS GAINED NOTHING ON THE HELD-OUT SET: 0 of its 3
   unread sentences (1.243.0: 3 of 11), and 8 of 17 on the sets that
   they were made from. A rule for each shape that is left will read
   the seen sets and, by this measure, not the next set. The first cut
   of one rule read six right sentences of the seen sets wrong or not
   at all; the seven-set comparison found it, and a rule that nothing
   compares so is not safe.
3. `about` BEFORE A NUMBER is read as a preposition, and the core that
   the loop names is no sentence (`A baby has about bones.`).
4. A NUMBER OF ONE WORD IS AN ADJECTIVE to the reader, and no check
   compares it: `204 squares` is held by its core, and the number is
   the model's. The head of `six or seven played strings` has no
   number. A count is checked only where a definition says it
   (1.239.0).
5. THE SECOND OPINION DROPPED A TRUE SENTENCE in the loop (`A
   competitor completes seven events over two days.`) and kept a false
   one (`36 tile types`), which each model called false in one list and
   true in another. It is one call, and its verdict moves with what
   stands around a sentence.
6. No tool checks more than before: of the eighth set's 148 sentences
   in the answer 98 are the model's alone.
7. `P or Q`: a sentence of three parts with `or`, and `or` with `is`,
   are not read as parts. 1.243.0's item 6 (1.242.0's items 2, 3, 5 and
   6) is as it was.
8. Seven sentences false in a detail in 1 219 that models wrote in
   earnest (eight sets), by a reader that is a language model: still no
   rate. A reader that is no language model is wanted.
9. Sample 6's nouns (9 of 24 wrong or none) are as at 1.237.0; `A pore
   lets sweat out.` is not read.

**1.245.0: UNITS BY THEIR DEFINITIONS, A CHECK'S EXACT WORDS, A CLAUSE
OF TWO OBJECTS** (the owner, 2026-12-10: "Next"; the 1.244.0 not-done
list, items 4 and 6).

1.244.0's item 6 said that no tool checks more than before: most
sentences in an answer are the model's alone. This version looked at
those sentences first, and then made three changes to the CHECKS. It
made no rule for the reader. ONE OF THE THREE IS A CORRECTION: `checked
by WordNet` was said of sentences with words that WordNet did not
check.

**What the model's own sentences say** (a measure before any change).
The eight sets have 716 sentences in the answers that no check holds
(the model's alone). For each, the words of the sentence were held
against the definition of its subject's first sense in WordNet, with
the subject's parts:

| the subject's definition lacks | sentences |
|---|---|
| no content word of the sentence | 1 |
| one word | 48 |
| two words | 166 |
| three words | 185 |
| four words or more | 184 |
| not compared (not read alone, or no sense for the subject) | 132 |

WordNet's definition of a thing does not say what the model says about
the thing. Of the 262 sentences with a number that no check holds
whole, 12 have the number in the subject's definition; WordNet has no
entry for `heptathlon` or `triathlon`. A check that reads WordNet's
definitions has little left to hold.

**A correction: a check is exact about the words that it did not
prove** (`aq_exact/4`, `aq_unsaid_words/3`). WordNet's kinds prove `X
is a Y`, and its parts prove `X has Ys`. Neither reads an adjective.
Through 1.244.0 the loop said `the model, checked by WordNet` of the
whole sentence: `An echidna is a huge smooth mammal.`, `A hornbill has
a tiny straight bill.` and `A cormorant has pink feathers.` were all
`checked`. Now a sentence that the tool proves, with a word more than
the subject, the verb and the noun that the proof is about, is
`checked` only where ONE sense of the subject has each such word in its
definition (`A geyser is a hot spring.`: a spring that discharges hot
water), or the kind is an entry with the word (`aq_kind_mods/2`: `a
stringed musical instrument`, a lute being a `musical instrument` and a
`stringed instrument`; `the thigh bone`). Any other is held for what
was proved: `WordNet checks only its kind`, or the clause without the
word (`A hornbill has a bill.`, not the rest). A determiner that is
such a word is not in that clause (`A keyboard has many keys.`: `A
keyboard has keys.`). `A kind of`, the subject's own modifiers, a
number (it has its own check) and an irregular plural (`hooves`) are no
such words. A fact that the knowledge base proves stands as it was
told.

**Units** (`aq_unit_verdict/3`, `aq_unit_claim/4`, `aq_unit_value/5`).
A sentence that says how many of one unit make another (`X has|contains
K Ys`, `X is|equals K Ys`, `K Ys make|equal|form an X`; both nouns are
units or times in WordNet) is checked by WordNet's definitions of the
units, which say `equal to 4 quarts`, `a period of 7 consecutive days`,
`60 seconds`. The check takes the number where the unit's own
definition says it, multiplies along a path of three definitions at
most (a gallon is 4 quarts of 2 pints: 8 pints; a day is 24 hours of 60
minutes: 1440), or divides two values in one unit (a mile is 1760
yards, a furlong 220: 8). The answer names the path: `the model, as
WordNet's definitions of the units say: 4 quarts of 2 pints`. ANOTHER
NUMBER IS DENIED only where the unit's own definition says the number
(`A gallon has five quarts.`, `A week has five days.`, `A year has 364
days.`: dropped, `WordNet's definition of the unit says otherwise`),
never by a path (`A gallon has ten pints.` is held by its core, as
before), never where no definition leads from one unit to the other (a
year to its weeks, a mile to its meters), and never for a noun with a
word more (`five working days`).

**A clause of two objects** (`aq_and_verdict/4`, `aq_and_part/9`). `X
has A and B` was one claim that no check took apart. Each object is now
asked alone, as it stands and with its modifiers off. Where every
object is held whole, the sentence is held (`A spider has eight legs
and two fangs.`). Where one or more is, the sentence is held by the
first of them and the answer says so (`A spider has eight legs and six
wings.`: `A spider has eight legs.`, not the rest). A tool that denies
one object denies the sentence.

**Faults of the first cuts, found on the seen sets before the
measure.** The first cut of the exact words asked the subject's first
sense alone and no entry of the kind: `A lute is a stringed musical
instrument.`, an oboe, the femur's `thigh bone`, a caracal's `wild cat`
and a router lost `checked` wrongly. The first cut of the two objects
held a part by words that it shared with the definition (`A kookaburra
eats animals.`) and let an old weak core stand; a part counts only
where a check holds it whole. `A kind of mammal` and `hooves` were
found by the unit tests.

**The eight seen sets** (the loop's kind for each of 1 220 lines,
second opinion off). No sentence moved in or out of an answer, and no
check denies a sentence. 60 lines have another kind:

| from | to | lines |
|---|---|---|
| checked | WordNet checks only its kind | 31 |
| checked | held by a part (`A harp has strings.`, not `many`) | 7 |
| read by its head, the head checked | the head's kind or part | 3 |
| the model's alone | held by one object of two | 14 |
| the model's alone | units | 2 |
| held by a part | units | 3 |

So 41 of the 111 sentences that 1.244.0 called checked (106, and 5 by
their head) had a word that WordNet did not check. The other 19 lines
are a gain: 14 sentences get a part held (`The pancreas helps control
blood sugar and digestion.`, `The keyboard contains 52 white keys and
36 black keys.`), and 5 are held whole by the units (`A thousand years
make a millennium.`, `A gallon contains eight pints.`, `A day has 24
hours.`, `The hour has sixty minutes.`, `The ten years form one
decade.`). The model's alone: 716 at 1.244.0, 700 now.

support.pl over earnest1.txt to earnest8.txt (each sentence alone; 1
189 true by the sessions' marks):

| kind | 1.244.0 | 1.245.0 |
|---|---|---|
| checked | 106 | 68 |
| supported | 136 | 136 |
| units | 0 | 5 |
| example, object, either | 3 | 3 |
| kind | 18 | 49 |
| core | 208 | 223 |
| head | 14 | 14 |
| the model's alone | 693 | 680 |
| not read | 11 | 11 |

The 7 false sentences: core 1 and the model's alone 6, at both. The six
samples (support.txt to support6.txt) are the same line for line but
for three sentences that were `checked` and are held by a part now: `A
cave has dark walls.`, `A cedar has scented wood.` and `A keyboard has
many keys.`.

**The measure, on a set that the rules did not see.** A ninth set of 48
questions (tools/answer/questions9.txt: 20 ask what a thing is, 20 ask
for a number, 8 ask why or how), written after the rules above were
made; each question and its nouns were looked for in the eight earlier
sets and in the samples first. The model of the first, third, fifth and
seventh sets answered them, and the loop ran once at 1.244.0 and once
at 1.245.0 over the same replies. No rule changed before the measure
was read.

| the ninth set, 150 sentences | 1.244.0 | 1.245.0 |
|---|---|---|
| second opinion off: in the answer | 146 | 146 |
| not read | 4 | 4 |
| second opinion on: in the answer | 149 | 149 |
| of them not read, and called true | 4 | 4 |
| dropped: called false | 1 | 1 |

The answers are the same, line for line. The kinds differ in 13 lines:

| kind (the loop's, 146 sentences in the answers) | 1.244.0 | 1.245.0 |
|---|---|---|
| checked | 15 | 11 |
| supported | 20 | 20 |
| units | 0 | 2 |
| WordNet checks only its kind | 4 | 8 |
| held by a part | 19 | 22 |
| the model's alone | 88 | 83 |

Four of the 15 `checked` had a word that WordNet did not check (`A
stoat is a small mammal.`, `A jerboa is a small desert rodent.`, `A
lapwing is a ground-nesting bird.`, `A gimlet is a small hand tool.`).
Five sentences of the model's alone are held by one object of two
(`The wolverine has strong jaws and sharp claws.`, `A jerboa has long
hind legs and a long tail.`, `A lapwing has a wispy crest and broad
wings.`, `A tambourine has a round frame and small metal discs.`, `A
mattock has a long handle and a heavy head.`), and two that were held
by a part are held whole by the units (`A mile contains eight
furlongs.`: 1760 yards by 220; `A century contains ten decades.`: 100
years by 10). THE GAIN ON A NEW SET IS SMALL, as the first measure
said it would be: 5 of 88 sentences of the model's alone get a part
held, and 83 stay the model's alone.

The session read all 150 (tools/answer/earnest9.txt): 148 true, 1 false
in a detail (`The first line returns as the last line.`: of a triolet's
eight lines the first returns as the fourth and the seventh, and the
last line is the second again), and 1 that THE LOOP DAMAGED: the model
wrote `A saddler makes and repairs saddles.`, and the loop said `A
saddler makes.` and `A saddler repairs saddles.` (the first verb lost
the object that the two share). Twelve are not the model's own words
(six parts of three sentences of two verbs, six with the question's
noun where the model wrote `the bird`, `the instrument` or `the tool`).

With the second opinion on, the loop dropped ONE sentence at both
versions, and it is the false one. It dropped no true sentence. In
support.pl's list of the set, with no question, the same model called
99 of the 103 true sentences that no check holds whole true, 3 unsure
and 1 false; the other model 100 true, 2 unsure and 1 false. Both
called `A V formation lets each goose save energy.` false (the leading
goose saves none); the session's mark `true` was made before and
stands, and a person's reading may differ. Both called the triolet's
false sentence `unsure` there, which the loop's own round called false.
One call of the first run gave a reply with no text (25 sentences
had no line, and the two short lists were not asked); the run was
repeated once, and the replies that were there came from the cache.

**Mended after the measure, and it changed no kind.** The six samples
showed `A keyboard has many keys.` held by the `part` `A keyboard has
many keys.`: the determiner was the word that the proof was not about,
and the clause that was held kept it. The clause is `A keyboard has
keys.` now (`aq_exact_det/4`). After the mend the nine sets have the
same kind in every line.

tools/answer/support.pl names each sentence of the second opinion's
list once (it named each twice).

A live run of four questions (`What is a calculator?`, `What is a
volcano?`, `A whale is not a fish. What is a whale?`, `Why do birds
fly?`): 12 calls, 11 from the cache and 1 new (156 tokens in, 170
out). The four answers are the answers of 1.244.0 but for two source
lines of the first. `A number is a mathematical object.` was `checked
by WordNet` and is `WordNet checks only its kind`. So it went to the
second opinion with the other sentences, in a new call, and in that
call `A display shows the result.` is `not checked`, where the earlier
call had called it true.

test/answer.pl: 264 checks in 53 sections (new: `units_exact`; one
expectation changed: `A year has 364 days.` is denied by the year's
definition, where it was held by its core). Lesson 13: part 39.

**Not done** (1.245.0):

1. WordNet DOES NOT SAY WHAT THE MODEL SAYS. Of 716 sentences of the
   model's alone, the subject's definition has every word of 1 and all
   but one word of 48. The three changes hold a part of 14 and the
   whole of 2 (eight sets), and a part of 5 of 88 on the held-out set.
   More checks of WordNet's definitions will gain as little. ANOTHER
   SOURCE OF KNOWLEDGE is wanted for the sentences that are left (what
   an animal eats and where it lives, how a machine works, a game's
   numbers), and which source is the owner's decision.
2. A FIRST VERB THAT SHARES THE SECOND VERB'S OBJECT is said without
   it (`A saddler makes.`): the reader gives `makes` no object in
   `makes and repairs saddles`. One sentence of the ninth set's 150.
3. THE READER'S GAPS: 9 of the seven sets' sentences, 3 of the
   eighth's and 4 of the ninth's are not read (`The gimlet has a
   pointed screw tip and a cross handle.`, `A rounders team has nine
   players.`, `A rounders match uses two teams of nine players.`, `The
   reflections create repeating symmetrical patterns.`). This version
   made no rule for the reader.
4. THE UNITS: only where both nouns are units or times and WordNet's
   definitions lead from one to the other. A denial is only by the
   unit's own definition. `A year has 52 weeks.` has no path, and a
   count of things that are no units (players, cards, events) has no
   check but a definition that says it (1.239.0).
5. WHERE A THING LIVES: 25 of the 716 sentences say `lives in`, and
   some definitions name the place (`tuatara`, `caracal`,
   `kookaburra`). Not done.
6. `about` BEFORE A NUMBER is read as a preposition (1.244.0's item
   3), as it was.
7. THE SECOND OPINION's verdict moves with the list: it called the
   ninth set's false sentence false in the answer's round and `unsure`
   in the list of all the set's sentences. In the loop it dropped the
   one false sentence and no true one (1.244.0: one true, one false).
8. `P or Q` of three parts, and `or` with `is`, are not read as parts
   (1.243.0's item 6), as they were.
9. Eight sentences false in a detail in 1 369 that models wrote in
   earnest (nine sets), by a reader that is a language model: still no
   rate. A reader that is no language model is wanted.
10. THE EXACT WORDS ARE AS LOOSE AS THE DEFINITION CHECK: a word is
    said where the old close match finds it in the subject's
    definition or in the definition of the kind above (`A calculator
    is a small electronic device.` stays `checked` by a machine's
    `electrical`).
11. Sample 6's nouns (9 of 24 wrong or none) are as at 1.237.0.

## THE ACTION EXPANDER (the owner, 2026-12-07)

The owner: "Do the not-done list and build a tool for any action it means
expansion, for any action expander take a tool(s), call them, gather all
results".

**1.219.0: library(reasoning/expand)** (expand.pl; tools/mine/expand.pl
from a shell; test/expand.pl; lesson 11). The miner (above) says which
actions a sentence asks for; the expander hands each action to EVERY TOOL
THAT TAKES IT, calls each of them, and gathers all their results:

    expand_text(Lang, Text, [Sentence-X, ...])
    X = sentence(Form, Family, Act, [expanded(Action, [Tool-Outcome, ...]), ...], Notes)
    Outcome = found(Items) | false(Items) | done(Items) | none(Why) | waiting(Text) | error(E)

| tool | takes | does |
|---|---|---|
| kb | store_fact, store_rule, store_definition, verify, check_truth, check_feasibility, check_possibility, check_availability, check_permission, check_compliance, check_consistency, find_answer, query, match_answer | keeps level 2's clauses of a statement (once each); proves a claim in each of its logic readings with a bounded prover (depth 12): a generic reading for a new individual that has its rule's body (`Is a calculator a device?` after `A calculator is a device.`), an indefinite one for some individual (`Can a calculator draw graphs?`); `is_not(P)` disproves P; runs a question word's query and writes each answer in the session's language; counts for `how many`; finds the facts a new one disagrees with; keeps `Yes.` or `No.` as the claim of the yes/no question before it, or its denial |
| wordnet | find_definition, find_explanation (a noun); verify, check_truth (`X is a Y`) | the glosses of a noun's senses (three by default), and a path up X's hypernyms to Y (`calculator > machine > device`): index.noun halved by seeking, data.noun read at the synset's offset; no wordnet files, none(no_wordnet) |
| agenda | perform, avoid, provide, record_commitment, record_wish, consider, evaluate, decide_offer, note_topic, note_feeling, reply | keeps what is to be done, in order (expand_agenda/1); answers a greeting, a thanks, an apology |
| model | find_definition, find_explanation, find_answer, verify, the check_* actions, evaluate, consider, decide_offer | asks the model one question an action through library(reasoning/live) (its key, its cache): OFF unless expand_set(model, on), so no call is made by default; the tests use reason_live_stub/3 |
| a program's | what it says (a list of Name/Arity, or a test) | expand_register/3,4; called after the built-in tools |

`when(Condition, Action)` (`If it rains, take an umbrella.`) is the
expander's: where the knowledge base proves the condition the action is
expanded; else it waits, and the store that makes the condition true
fires it (`It rains.`: `Take an umbrella.` on the agenda). A pronoun the
text linked to a noun (pron(3, sg, ref(calculator))) is that noun,
indefinite, for level 2 has no form for the link; the `it` of a verb of
weather (`It rains.`) is no thing's.

A tool that fails is none(failed), one that raises error(E): every tool
that takes an action is in its results. expand_kb_save/1 and
expand_kb_load/1 keep the knowledge base in a file, a clause a line
(tools/mine/expand.pl's `kb=FILE`).

**Not done** (1.219.0), all done: items 1 and 2 in 1.221.0, 3 and 4 in
1.222.0, 5 and 6 in 1.223.0:

1. The knowledge base keeps a statement's FIRST logic reading only (`A
   cat barks.' is the rule bark(A) :- cat(A)), and nothing of a statement
   level 2 has no form for (none(no_logic)): a question word of `when',
   `where' or `why' has no query yet.
2. The prover is closed and bounded: no time (a past fact is past(P), no
   other tense's), no arithmetic, no two names of one individual; what it
   does not prove is not known, never false, unless an is_not fact says
   so.
3. Availability, permission and possibility are facts the knowledge base
   holds (available(X), can(P)); nothing knows the world.
4. WordNet's nouns only: no verbs, adjectives, parts (meronyms) or
   instances of a name; the senses are not chosen by the sentence's
   topic.
5. The model's reply is said as it came, not checked against the
   knowledge base or read back into the IR.
6. The agenda is a list: nothing performs a command or provides a thing.

**1.221.0: the 1.219.0 not-done list, items 1 and 2** (the owner: "when
miner is done continue on expander"):

- A statement's OTHER LOGIC READINGS are kept apart (`'$ex_alt'/3`,
  alternative(Cocolog) in the store's result: `A cat purrs.' keeps the rule
  purr(A) :- cat(A), and cat(a(cat)) and purr(a(cat)) apart); a claim or a
  question word the first readings do not answer is tried with them too
  (proved(Text, other(How)); `What purrs?' answers purr(a(cat))). They are
  not in expand_kb/1 nor saved; expand_reset/0 takes them.
- WHERE, WHEN, HOW AND WHY are answered (`ex_adjunct_answer/3`): the
  question's clause without its question word is the core, and each kept
  fact that holds it inside an adjunct of the kind asked answers, the
  adjunct written as a phrase in the session's language: a place's
  adposition phrase (`in the house'), a time's (an adverb of time, an
  adposition phrase of a time's noun, before, after, ...: `yesterday', `at
  night'), a manner's adverb (`quickly'), a reason (`because the dog is
  hungry'). The miner's reason act keeps the whole statement now
  (store_fact(sub(because, Main, C))), so the reason is in the knowledge
  base: because(bark(the(dog)), hungry(the(dog))).
- WHAT A FACT SAYS BESIDE ITSELF (`ex_entailed/2`, one step of the
  prover's depth each): a fact less its adjuncts (`The dog barked
  yesterday.' says the dog barked), a perfect or a pluperfect the past
  (`The cat has slept.': `Did the cat sleep?'), both clauses of a reason,
  and one name what another says where same(X, Y) is kept, at any depth
  of the goal (`John is the boy. The boy sleeps in the garden.': `Where
  does John sleep?' is `in the garden').
- A pronoun the text linked to a noun is that noun indefinite, as through
  1.219.0, and DEFINITE where level 2 has no form for the indefinite
  (`The dog barks because it is hungry.': `because the dog is hungry').
- THE NUMBER TOOL (`number`, a built-in tool after kb): number words
  joined by plus, minus or times are worked out (`What is five minus
  two?': `Five minus two is three.'), and a statement of one is checked
  (`Two plus two is four.' true, `Two plus two is five.' false); the
  knowledge base keeps no false sum.
- A fault from 1.219.0: expand.pl's ex_conj/2 was explain.pl's name and
  arity too, and in one namespace the two predicates joined, so a program
  that loaded both libraries had its conjunctions made wrong. It is
  ex_list_conj/2 now, and test/expand.pl loads library(reasoning/explain)
  beside the expander.

What it costs: the entailment and the other readings are asked only where
the knowledge base's own facts prove nothing; the adjunct answers walk the
kept facts once a question.

**Not done** (1.221.0):

1. An answer with an indefinite individual is said by level 2's general
   sentence (`Purr holds for a(cat).'): the Cocolog reader has no form for
   a(T) as a fact's argument.
2. The number tool knows English's words from zero to ninety-nine;
   `twenty-one' read as a noun with a hyphen, and `three times two' is no
   product the reader reads (an adverb three_times).
3. The other items of 1.219.0's list: 3 and 4 in 1.222.0, 5 and 6 are
   1.223.0's.

**1.222.0: the 1.219.0 not-done list, items 3 and 4:**

- THE CLOCK (`clock`, a built-in tool): `What is the date?', `What is the
  time?', the year, the month and the day (`The date is 7 December 2026.',
  `The time is 16:00.'), `What is today?' (`Today is Monday, 7 December
  2026.') and `Is it Monday?' (true or false by the clock) are answered
  from the system's clock, or from expand_set(clock, Seconds) (a test's
  stamp), in local time or in the zone expand_set(zone, Z) names. Its
  answers are English's. A program's tool may no longer be named clock
  (the built-in tools' names are refused); the tests' timetable is one.
- WORDNET'S FOUR PARTS OF SPEECH: a noun phrase with an article is defined
  by its noun's senses, a bare word (`What does run mean?', `What is
  today?') by every part of speech it has (run (a verb), sense 1: ...).
- SENSES BY TOPIC: a noun's senses in a lexicographer file of the
  knowledge base's nouns come first (`The computer has a keyboard. What is
  a mouse?': sense 4, the device, before the rodent).
- INSTANCES: `Is Paris a city?' is instance_of('Paris', city, [paris,
  national_capital, city]) (`Paris is an instance of a city').
- PARTS: `Is a wheel a part of a car?' and `Does a car have a wheel?' go
  up the whole's kinds (eight steps) to one with a part, a member or a
  substance (%p, %m, %s) that is the part or a kind of it (four steps):
  part_of(wheel, car, [car, motor_vehicle], car_wheel); none(not_a_part)
  where no kind has it.
- A synset is read once a process (`'$ex_wn'/6`), cleared when the
  wordnet option changes.

**Not done** (1.222.0):

1. `What time is it?', `What day is it today?' and `What month is it?'
   are not read into the IR, so the clock is not asked.
2. The clock's answers and WordNet's glosses are English whatever the
   session's language.
3. A noun's senses are ordered by topic only where the knowledge base has
   nouns; a sentence's own other nouns are not asked.

**1.223.0: the 1.219.0 not-done list, items 5 and 6:**

- THE MODEL'S REPLY READ BACK: each sentence of the reply is mined
  (English) and its claim checked against the knowledge base, an item
  each after model(Reply): checked(agrees | disagrees | not_known | unread
  | other, Sentence) (`A calculator is a fish.' after `A calculator is not
  a fish.' disagrees; `Hello.' claims nothing). The model is still off
  unless a program turns it on, and the tests use a stub.
- THE DO TOOL (`do`, a built-in tool after the agenda): a program gives a
  handler for a verb's meaning (expand_handle(open, Closure)), called as
  call(Closure, CommandIR, Said); the command is done and kept as done in
  the past with its subject (`Open the door.': past(open(you, the(door))),
  so `Did you open the door?' is true). A command an avoid on the agenda
  forbids is not done (`Do not open the window. Open the window.':
  false([prohibited(Text)])). provide/1 goes to a handler for provide
  (`I want a coffee.': `Here is a coffee.'). Without a handler the tool
  takes nothing, so the results of 1.219.0's texts are as they were but
  for the tool list. expand_unhandle/1 takes a handler away.
- A generic claim is disproved by a generic denial of it (`A calculator is
  not a fish.' disproves `A calculator is a fish.'), which through 1.222.0
  was not known.

**Not done** (1.223.0):

1. The reply is read in English alone, and a sentence the reader reads
   with a pronoun of the question (`It can add numbers.') is checked as
   it stands, not linked to the question's noun.
2. A handler's command is kept as done whatever the handler did; no
   handler says it failed but by failing (none(not_done)).
3. The model is asked once an action; its reply's checks do not change
   the knowledge base (a reply that agrees is not kept).

**1.224.0: INTEGRITY** (the owner: "we need integrity, in results, all
results which are gathered should have a method to some kind of merge and
integration to its siblings, so gathered results will be revised"):

- THE RESULTS OF ONE ACTION ARE SIBLINGS, and where two tools or more
  take an action, their results are MERGED into one more result,
  merged-M, put last (expand_set(merge, off) turns it off):

  | action | merged |
  |---|---|
  | a claim (verify, check_*) | agreed(V, Tools, Silent): every tool that answered says V; disputed(V, For, Against): they differ, V the most trusted tool's (undecided where two of one trust differ); unknown(Silent) |
  | a question (find_answer, find_definition, find_explanation, query) | answers([answer(Text, Tools), ...]): each answer once with the tools that gave it, the ones more tools gave first, then the more trusted; a model's reply the knowledge base disagrees with is refuted(Sentence), no answer |

  The trust: number and clock (worked out), then kb (what the text said)
  and do, then wordnet and a program's tools, then the model. `Two plus
  two is four.' is agreed(true, [kb, number], []); `A calculator is not a
  device. Is a calculator a device?' is disputed(false, [kb], [wordnet]).
- THE ACTIONS OF ONE SENTENCE ARE SIBLINGS TOO: where a statement is
  stored and its check of consistency finds a kept fact it disagrees
  with, the knowledge base is REVISED, revised-O after the check's
  results: by expand_set(revise, newest), the default, the older fact is
  withdrawn (`The dog does not bark. The dog barks.' keeps bark(the(dog))
  alone); by oldest, the new one; by keep, both (none(kept_both)). A
  conflict that a fact entails and no kept fact's head is
  (past(yesterday(bark(the(dog)))) against `The dog did not bark.') is
  none(not_withdrawn). Through 1.223.0 both facts were kept and the
  knowledge base disagreed with itself.
- EARLIER RESULTS REVISED: expand_revise(+Out, -Changes) asks each
  question and claim of a text expanded earlier again, against the
  knowledge base as it is now (no model asked again, nothing stored), and
  gives changed(Sentence, Action, Was, Now) for each verdict that changed
  (true, false, undecided, unknown, or a question's answers);
  expand_say_changes/2 says them (`Does the dog bark? was false, now
  true').

**Not done** (1.224.0):

1. A conflict that a rule or an adjunct entails withdraws nothing: the
   kept fact that entails it is not found.
2. A dispute between the knowledge base and a tool it trusts less (WordNet
   over a told fact) revises nothing; a dispute is said, not resolved in
   the knowledge base.
3. expand_revise/2 does not ask the model again, and a revision does not
   revise the results it changes by itself: a program calls
   expand_revise/2.

**1.225.0: A SIMPLE CALCULATOR ON THE EXPANDER** (the owner: "how can you
write a simple calculator using expansion revised?"): lesson 12,
tutorials/12-calculator.pl. calc(+Line, -Answer) makes digits words
(`12 plus 30' is `twelve plus thirty'), expands the line, and answers
with the merged result where tools were siblings, else the one tool's:
`What is ten minus four plus two?' is `Ten minus four plus two is
eight.'; `Five plus three is nine.' is `No: 8, not 9.' and the knowledge
base keeps no false sum. The program registers a second calculator,
abacus, and the merge keeps one answer both gave (answers([answer('Five
plus three is eight.', [number, abacus])])); a wrong one, faulty, makes a
dispute that the number tool, trusted over a program's tools, decides
(`8 (number and abacus say so; faulty said another number)').

What the calculator needed from the expander:

- A run of operators is worked out from the LEFT, products first: the
  reader nests `ten minus four plus two' from the right, and through
  1.224.0 the number tool said 4.
- Answers whose code is a number are merged by the NUMBER, however each
  tool says it, and two tools that give two numbers are disputed(N, For,
  Against), N the most trusted tool's (through 1.224.0 they were two
  answers side by side).
- An answer no noun of the template writes is still a sentence (`Twelve
  plus thirty is forty-two.', where it was `forty-two').

**Not done** (1.225.0):

1. A number word with a hyphen (`thirty-five') is not read, nor `times'
   or `divided by' between number words, nor digits: the calculator makes
   digits words, so it reads up to twenty and the tens alone. Done in
   1.226.0, but `one'.
2. A calculator's memory (`Add five to it.', `What is the total?') is not
   kept.

**1.226.0: TIMES, DIVIDED BY AND NUMBER WORDS WITH A HYPHEN** (the owner:
"Make times, divided by and hyphen numbers read"). The English reader
reads:

- `times' and `divided by' between two number words: `Two times three is
  six.' copula(present, pos, np_pp(np(two, sg, mass, []), pp(times,
  np(three, sg, mass, []))), np(six, sg, mass, [])), `Ten divided by two
  is five.' pp(divided_by, ...). They are late adpositions (1.203.0's
  rows for one read) of a new list of the template's,
  ty_adjective_list(english, number_adposition, [times, divided_by]):
  their rows are made only where their words stand between two number
  words, the text's first word too, and their chance is the first after
  the plain read (as the last chance, `What is two plus three times
  four?' cost 4.2 million inferences, over the measure's limit; it costs
  0.88 million now). A late adposition of several words is its meaning's
  parts (divided_by is `divided by'). `He eats three times a day.', `He
  came three times.', `At times he sings.' and `The land was divided by
  the river.' read as they did, and level 2 knows divided_by as an
  adposition's meaning (typology_meaning/3).
- the number words zero, thirteen to nineteen, sixty to ninety, and a
  decade and a unit joined by a hyphen (`thirty-five'): ty_number_noun/1
  has them, and templates/english.pl has the noun rows the import has
  not (sixteen to eighteen, the decades past fifty and 60 words with a
  hyphen; the import has thirteen to fifteen, nineteen, and twelve words
  with a hyphen: `twenty-one' to `twenty-nine', `forty-five', `sixty-nine'
  and `seventy-eight').

What the reader needed:

- The chance of a phrase adverb first (1.204.0) takes no `two times'
  before a number word (ty_pw_times_ok/2, the phrase word's own test):
  `Two times three is six.' read `three is two_times six'.
- No adjective takes a phrase of minus, plus, times or divided by:
  `What is seventy-eight minus two?' read ap('seventy-eight', pp(minus,
  ...)).
- A number noun takes no adjective `plus', `minus' or a number word:
  `What is nineteen plus nineteen?' read np(nineteen, sg, mass,
  [nineteen, plus]).
- A number noun stands alone where its word is an adjective's too:
  ty_mass_ok/3 refused a bare noun of such a word in the plain pass
  (`thirteen', `zero' and `seventy-two' are WordNet adjectives), and the
  chance, which reads once, did not read `ten times thirteen'.

The number tool takes `divided by' (`What is ten divided by four?': `Ten
divided by four is 2.5.'; a quotient that is no whole number in digits,
six places at most; `What is ten divided by zero?': none(division_by_zero),
`a division by zero'), and a number word the reader takes for an
adjective's as a copula's predicate (`Nineteen times two is
thirty-eight.' adj(['thirty-eight']): `38 = 38'). Lesson 12 reads `7 plus
35' now, has a step for times and divided by, and makes a sign between
two spaces its word (`2 + 3 * 4': `Two plus three times four is
fourteen.').

The measures, 1.226.0: of the 8 000, 7 332 into the IR, 7 309 into
English, 6 258 the same sentence, 7 261 into Cocolog, 1.220.0's table
line for line; of the 16 000, 14 288, 14 234, 11 598 and 14 167, two
lines more than 1.220.0's (`A strapping boy of eighteen.', its number a
noun now, and `Four times three equals twelve.' equal(times(four,
three), twelve)), and `A holdover from the sixties.' reads the decade's
plural, np(sixty, pl, def, []), as `the thirties' reads, where it was a
noun `sixties'. The live test's check `German: a noun with a capital is
a noun no table has, not a name' is red on 1.225.0 too, and is no part
of this change.

**Not done** (1.226.0):

1. `one' is no number to the reader (it is an article and a pronoun):
   `What is one plus two?' and `Four minus three equals one.' read
   nothing, and the calculator's `1' with them. Done in 1.227.0.
2. A number past ninety-nine in words (`a hundred and five'), a fraction
   (`a half', `three quarters') and a decimal in words (`two point five')
   are not read; the number tool writes a quotient that is no whole
   number in digits.
3. A calculator's memory (1.225.0's item 2) is not kept.

**1.227.0: ONE AS A NUMBER** (the owner: "Make one read as a number
too"). `one' is a number noun where it stands next to an arithmetic
word: before minus, plus, equals, times or divided by, after minus,
plus, equals, times or divided by (`What is one plus two?' np_pp(np(one,
sg, mass, []), pp(plus, np(two, sg, mass, []))), `Four minus three
equals one.', `One times one is one.', `What is ninety-nine plus one?').
It is so only in the number chance of 1.226.0, the first after the
plain read: the chance gives `one' a noun's row for the read (the
WordNet noun's chance's ty_ingn_rows/3) and makes it a number's noun
(ty_number_noun(one) asks '$ty_num_one'), and keeps a reading that holds
np(one, sg, mass, []). `one' is an article and a pronoun in many lines
of the measures, and as a number noun of the plain read its plural
`ones' and its rules would change them, so the plain read keeps it as it
was: `One of the boys left.', `They left one by one.', `He is the one.'
and `Trade in an old car for a new one.' read as they did. `One plus one
is two.' read np(one, sg, one, [plus]) (a later chance's `one' with the
adjective `plus'); the number chance comes first now. The writer makes
the same rows for an IR that holds np(one, sg, mass, []) (ty_ir_nadp/4),
and level 2 says it (`equal(minus(four, three), one).').

The number tool checks `X equals Y' as it checks `X is Y' (`Four minus
three equals one.': `1 = 1'; `Four minus three equals two.': `1, not
2'). Lesson 12: `1 plus 2' is `One plus two is three.', `99 plus 1' `Ninety-nine
plus one is 100.', and a claim of equals.

The measures, 1.227.0: of the 8 000, 7 332, 7 309, 6 258 and 7 261,
1.226.0's table line for line; of the 16 000, 14 289, 14 235, 11 599 and
14 168, one line more than 1.226.0's (`Four minus three equals one.'
equal(minus(four, three), one)) and no other line changed.

**Not done** (1.227.0):

1. A number past ninety-nine in words (`a hundred and five'), a fraction
   (`a half', `three quarters') and a decimal in words (`two point five')
   are not read; the number tool writes a number past ninety-nine and a
   quotient that is no whole number in digits.
2. `one' as a number away from an arithmetic word (`One is a number.',
   `the number one') is not read as a number.
3. A calculator's memory (1.225.0's item 2) is not kept.

## IR MINING (the owner, 2026-12-07)

The owner: "I want a IR mining procedures which i can find a what the
sentence is telling, asking, ordering, making a request, making a
question, ... And suggesting sort of actions per a sentence like finding
definition of something, checking feasibility, possibility, availability,
finding true answer, ..."

**1.217.0: library(reasoning/mine)** (mine.pl; tools/mine/mine.pl from a
shell, tools/mine/measure.pl over the corpus; test/mine.pl; lesson 10).
A sentence has a FORM, its shape, and a FUNCTION, what the speaker wants;
`Can you open the door?' is a question in form and a request in function.
The miner reads both from the IR and gives the actions a program can
take:

    mined(Form, Family, Act, Actions, Notes)
    several(Kind, Parts)          and, but, or, a dash, a text

| family | acts | first actions |
|---|---|---|
| tell | tell, deny, define, rule, reason, existence, ability, possibility, obligation, permit, wish, expect, predict | store_fact, store_definition, store_rule, check_consistency, check_feasibility, check_possibility, check_compliance, record_wish |
| question | ask_truth, ask_definition, ask_feasibility, ask_possibility, ask_availability, ask_advice, ask_alternative, ask(person / thing / place / time / reason / manner / choice / quantity) | verify (and level 2's query), find_definition, check_feasibility, check_possibility, check_availability, check_truth, evaluate, find_answer (and level 2's query) |
| order | order, prohibit | perform, avoid |
| request | request, ask_for, ask_permission, ask_explanation | perform, provide, check_availability, check_permission, find_definition, find_explanation |
| suggest | suggest, advise | evaluate, consider |
| offer | offer, commit | decide_offer, record_commitment |
| exclaim | exclaim | note_feeling |
| social | greet, thank, apologize, answer | reply, match_answer |
| mention | mention | note_topic, find_definition |

The rules, in the order they are tried:

- A YES/NO QUESTION: can, could, would or will with the listener is a
  request (`Can you open the door?': perform the command, check that it
  is feasible); may with the speaker, or can and could with `I', asks
  permission; shall with `I' offers, with `we' suggests; should with the
  speaker asks advice; can or could with an agent asks feasibility (`Can
  a calculator draw graphs?', `Can we build a bridge?'), with `it' or a
  thing possibility, as may and might do; a copula of an adjective of
  possibility, feasibility, availability, truth or permission asks that
  (`Is the room available?', `Is the claim true?'); `there is' and `do you
  have' ask availability; anything else asks whether the claim is true,
  and level 2's Cocolog query is the action that finds it (`?- see(the(dog),
  the(cat)).').
- A QUESTION WORD: `what is' of an indefinite or mass noun phrase or a
  name asks a definition; any other asks for a person, a thing, a place,
  a time, a reason, a way or a choice, with level 2's query where it has
  one (`Who sees the cat?': `?- see(A, the(cat)).').
- A COMMAND: thanks; `let us' suggests; `not' prohibits; tell, show,
  explain or say with a question as object asks that question (`Tell me
  what a calculator is.'); define, explain or describe asks an
  explanation; `please' and `help me' request; any other orders. Under
  `if' or `when' each action waits for the condition (`when(Cond, A)').
- A STATEMENT: must with the listener orders (or prohibits); must and
  should otherwise say an obligation, should with the listener advises
  and with `we' suggests; may with the listener and a verb of action
  permits; can and could say an ability (an agent) or a possibility (`it',
  a thing), as may and might do; will and shall with the speaker commit;
  want, need, wish (and like in the conditional) with the speaker ask for
  a thing (`I would like a room.'), request the listener's action (`I want
  you to open the door.') or say a wish; `I am sorry' apologizes; a
  present copula of an indefinite or mass subject and an indefinite head
  defines (`A calculator is a device.'); every, each, all, no or any make a
  rule, as `if' does; `because' gives a reason; `there is' an existence;
  `not' a denial; anything else tells.

The measure (tools/mine/measure.pl, 4 seconds): the 21 117 IRs of
lexicon/prose-read.tsv and the model's 2 218 for the sentences it has no
row for, 23 335 in all, every one a known family and act:

| family | sentences | % |
|---|---|---|
| tell | 13 175 | 56.5 |
| mention | 8 356 | 35.8 |
| order | 2 757 | 11.8 |
| suggest | 39 | 0.2 |
| request | 27 | 0.1 |
| offer | 16 | 0.1 |
| question | 3 | 0.0 |
| exclaim | 3 | 0.0 |

(several parts count once each: 24 376 parts). The two sets are glosses
and examples of WordNet: they hold no `?' at all, so test/mine.pl's 22
questions are the questions' test. Samples of each act were read by hand;
the rules that were wrong there were made stricter before the count: a
greeting is its word alone (`A musical evening.' was greeted), permission
needs a verb of action (`You may well need your umbrella.'), a definition
an indefinite head and the present (`Cooking is his forte.', `Clubs were
trumps.'), and a want a positive clause (`We don't want the likes of you
around here.').

**1.220.0: the 1.218.0 not-done list.** Items 1 to 3 below are done:

- Commands in the other languages, made by a new template row,
  `ty_form_rule(L, Tense, Number, Base, From, To, Test)`: a verb's form
  that a pattern's item `made(Tense, Number)` names, made of another of
  its forms by an ending, where a test holds. Spanish's denied command
  takes the subjunctive, made of the present's first person (`No abras la
  puerta.', `No busques', `No llegues', `No empieces', `No vayas', `No
  des'); Italian's positive command is made of the present's third person,
  an -are verb's as it is and an -ere or -ire verb's e made i (`Guarda il
  cane.', `Apri la porta.'; through 1.219.0 it was `Guardi', a statement).
  A word is read by undoing each rule, and the form made again from that
  base must be the word (`No toces' is no form).
- French and German verbs by class (the English template's
  `ty_conjugation/3`): French -er (fermer, manger, chercher, écouter,
  parler, jouer, trouver, laver) and -rir (ouvrir, offrir, couvrir), and
  prendre and lire by their rows; German weak (suchen, spielen, kaufen),
  weak with an e (öffnen, warten) and strong (schließen, trinken, nehmen,
  geben, lesen, essen), every verb a `ty_irregular_verb/5` row with its
  participle. A German strong command is its row (`Sieh den Hund.', `Nimm
  den Apfel.', `Lies den Brief nicht.'). Nouns for them: door, window,
  letter, apple, bread. `typology_check/2' finds nothing missing in either
  template.
- A positive command's clitic after its verb, in one word, a new row
  `ty_clitic_after(L, Join, Swaps)`: Spanish with the stress written where
  it moves (`Míralo.', `Ábrela.', `Léelo.', `Velo.'), Italian joined
  (`Vedilo.', `Guardami.'), French after a hyphen with moi and toi
  (`Regarde-le.', `Regarde-moi.', `Prends-la.'). Read and written; the
  writer's read-back needed the command gate (ty_command_may/2) and the
  pronoun flag (`$ty_ppron') to know such a word.
- `Thank you very much.' is a clause of thank with adv(very_much): the
  phrase word's chance joined WordNet's noun thank_you and read nothing,
  and now tries again with only the adverbs and the adjectives joined
  where that reads nothing (`I thank you very much.' reads too). Its
  interjection row went; the miner takes a command of thank as a thanks.
- A long text's context: where the whole text does not read within its
  budget (400 million inferences), each sentence is read with the two
  before it, else the one before it (100 million each), so a pronoun
  still stands for a noun near it.

What it costs: a clitic after a command's verb is tried only in a
language with the row, as a branch of the clitic's own clause, and only
while a command is read or written; the gates that ask whether a text
may hold one ask its first word alone, and only where what stands before
the clitic's word is a verb's word (the first cut asked every word and
took `médicos' for `médic' and `os': the test's Spanish sentence read in
23 094 inferences, over its ceiling of 20 500; 19 707 now); the made
form only where a pattern names it; the phrase word's second try only
where its first read nothing and a noun's run was joined. A pattern's
items are clauses of ty_tense_item/5, found by their first argument: as
a chain of if-then-elses each item paid a step a test, and the made(T,
N) test cost every reading (a line of the 16 000, `There was footprint
evidence that he had been at the scene of the crime.', went from
4 284 476 inferences to 4 292 147, over the measure's limit of
4 000 000, and was lost); as clauses it reads in 4 224 529, under
1.219.0's cost, and the 8 000's `The court found divestiture to be
necessary in preventing a monopoly.' reads now too.

The measures, 1.220.0: of the 8 000, 7 332 into the IR, 7 309 into
English, 6 258 the same sentence, 7 261 into Cocolog (one line more
than 1.218.0's three counts, `The court found divestiture to be necessary
in preventing a monopoly.', read under the limit now, with no Cocolog;
`The spawning instinct in salmon.' takes spawning as a noun before the
noun, n(spawning), where it was an adjective, its Cocolog the same); of
the 16 000, 14 286, 14 232, 11 596 and 14 165, 1.218.0's table line for
line.

**Not done** (1.220.0):

1. A Spanish or Italian command of a polite you (`Abra la puerta.',
   `Apra la porta.') or of a plural you other than the template's rows is
   not read; Italian's monosyllables double a clitic's consonant (`Fallo',
   `Dimmi'), which is not written.
2. Two clitics after one verb (`Dámelo.', `Dammelo.', `Donne-le-moi.')
   are not read.
3. The French and German templates still have only the verbs above.

**1.218.0: the 1.217.0 not-done list.** Items 1 to 4 below are done:

- The reader reads `How many dogs bark?' and `How much water does the boy
  drink?' (the asking articles how_many and how_much, beside which), `Is
  there a doctor?', `Will there be signage?' and `Is there not a way?'
  (written `Isn't there a way?'), `Is it true that the dog barks?', `Is a
  calculator a device or a tool?' and `Is the dog small and a pet?' (the
  joined predicates of a question, ty_ask_pred_kind/2), and `Hi.', `Many
  thanks.', `Thank you very much.' (interjection rows). Each is written
  back as it was read.
- `What does calculator mean?' is clause(mean, ..., np(calculator),
  wh(what)), a definition asked; `What does the job?' keeps its reading.
- Commands in five more languages: Spanish (`Abre la puerta.') and
  Italian (`Apri la porta.', `Non aprire la porta.') of the second
  person's present, French (`Regarde le chien.', `Ne regarde pas le
  chien.', `Regardez le chien.') and German (`Betrachte den Hund nicht.',
  `Schlafe.') of their own rows, Persian of rows (`سگ را ببین.', `نخواب.',
  `ببینید.'). A denied command's first word is read as a command first
  (`$ty_cmdneg', not in English, whose `Don't look back while you walk.'
  lost its `while' that way), a positive command with a clitic before its
  verb is no command (`Lo vedi.'), and a clause read as a statement is in
  no imperative (`ببین.' was read twice). Spanish `Duerme.' is two
  readings: he sleeps, and sleep! What it costs: a language whose verb
  stands before its object tries a command only where the first word is a
  verb's, a negation's or an adverb's (Spanish's command row made every
  Spanish statement try one: `Los médicos no comieron las manzanas
  verdes.' 19 170 inferences to 22 405, 19 174 now); the imperative test
  is asked once a statement, not at each verb row (at each row it cost an
  English reading 716 inferences, and `There was footprint evidence that
  he had been at the scene of the crime.', 846 under the measure's limit,
  passed it).
- New acts: expect (should or ought with a copula or a verb of state:
  `The train should be late.'), predict (will or shall with no speaker, or
  a verb of outcome: `It will rain.', `In the long run we will win.'),
  ask(quantity) (how many, how much), ask_alternative (`Is a calculator a
  device or a tool?': find the choice, and verify each); an interjection
  alone greets, thanks or exclaims.
- A text is mined in its context (mine_sentences/3): its sentences are
  read together (typology_read_text/3), so `It can draw graphs.' after `A
  calculator is a device.' is the calculator's ability, not a
  possibility; `Yes.' after `Does the dog bark?' and `The dog sees the
  cat.' after `Who sees the cat?' note answers(Q); `!' is noted
  exclaimed. `We should have news before long.' now expects,
  `Everything's fine.' tells.

The measure, 1.218.0 (the stored IRs, 23 335): tell 13 181 (56.5 %),
mention 8 356 (35.8 %), order 2 757 (11.8 %), suggest 38, request 27,
offer 11, question 3, exclaim 3; 0 unknown shapes. Of tell: predict 123
and expect 19 are new (they were commitments, suggestions and
obligations).

**Not done** (1.218.0), items 1 to 3 done in 1.220.0, item 4 in 1.219.0:

1. A Spanish denied command is the subjunctive (`No abras la puerta.')
   and is not read; an Italian command of an -are verb (`Guarda il
   cane.') is not read, and is written in the second person's present
   (`Guardi'); the French and German templates lack many verbs (ouvrir,
   öffnen); the German strong command (`Sieh den Hund.') is not written;
   a positive command's clitic after its verb (`Vedilo.', `Míralo.',
   `Regarde-le.') is neither read nor written.
2. `Thank you very much.' is an interjection row, not a clause of thank
   with an adverb (the reader reads no `you' followed by `very much').
3. A text's context is read only where the reader reads all its readable
   sentences together within its budget (400 million inferences); else
   each is mined alone.
4. (Done in 1.219.0: library(reasoning/expand), above.) The actions
   were terms, and nothing ran them (the next step was an
   expander that calls tools for each action).

**Not done** (1.217.0), items 1 to 4 done in 1.218.0, item 5 in 1.219.0:

1. The reader reads no IR for `How many dogs bark?', `Is there a
   doctor?', `Is it true that the dog barks?', `Is a calculator a device
   or a tool?', `Hi.', `Many thanks.' and `Thank you very much.': the miner
   has nothing to mine there. Each is a reader rule (english -> IR).
2. `What does calculator mean?' is read as a question of `do' with the
   noun `mean' (a wrong reading), so it asks for a thing, not a
   definition.
3. Only English has imperative rows: `Abre la puerta.' is read as a
   statement of the third person, `Apri la porta.' of the second, so a
   command of another language is mined as a statement.
4. A rule sees the sentence alone: `We should have news before long.' is
   read as a suggestion, `In the long run we will win.' as a commitment,
   `Everything's fine.' as a rule. The text before it, or a model, would
   decide.
5. The actions are terms, and nothing runs them yet: verify and
   find_answer with level 2's query against a knowledge base,
   find_definition against WordNet's glosses, check_availability against
   the facts kept.

## THE REVERSE-ENGINEERING GOAL (the owner, 2026-12-07)

**PARKED** (the owner, 2026-12-07: "Park roundtrip for now"): the
measure is not run as a check of a change, and no work goes to this goal,
until the owner says so. Its last run, at 1.218.0, read 11 757 of 11 757
lines the same, and every predicate, 4 008 of 4 008.

**Every predicate of cocolog -- its builtins and the predicates of its
tier-1 and tier-2 libraries -- goes Cocolog -> IR -> English -> IR ->
Cocolog, and what comes out is the same as what went in, the input the
predicate's definition** (the owner: "Great, now we must do more work on
ir->cocolog and cocolog->ir. Cocolog has builtins predicates and too many
predicates in tier1 and tier2 libraries, i want to do a reverse
engineering, first all cocolog predicates should do a roundtrip
cocologh->ir->english->ir->cocolog and input and output should be
identical, input is definition of each predicate. But english->ir and
ir->english shouldn't be changed"). English -> IR and IR -> English are
typology.pl's reader and writer with the templates and the lexicon they
read: they stay as they are. The work is Cocolog -> IR and IR -> Cocolog:
since 1.213.0 library(reasoning/code) (code.pl), not logic.pl's level 2.

**THE ROUND TRIP IS DONE at 1.213.0: every line of the corpus comes back
the same, 11 757 of 11 757, and so does every predicate, 4 008 of 4 008**
-- tier 1 1 519 clauses and 672 predicates, tier 2 9 436 and 2 581, the
builtins 802 lines and 765 predicates. Step (5), the dataset, is done at
1.214.0 (`corpus/cocolog/dataset.tsv`, 4 018 rows), and at 1.215.0 it has
a natural English beside the frame English (the owner, 2026-12-07: "Add
the natural English column first, then train") and a row a clause for
the network (`corpus/cocolog/clauses.tsv`, 8 467); step (6), the network,
is trained on the natural English at 1.216.0: `code.rows', 42.3 % of
the clauses of predicates it never saw written exactly (430 clauses),
95.4 % as one complete term (below).

**The corpus** (since 1.212.0): `corpus/cocolog/defs.pl`, a fact a
clause, written by `tools/logic/defs.pl -- COCOLOG_DIR OUT` from
cocolog's sources (3.82.1, 86ebb53). Tier 1 is the Prolog halves of the
compiled-in modules (lib/*.cicili, read as the binary holds them: each of
the seven halves is the binary's string byte for byte), SWI's libraries
read at start-up (lib/swipl/*.pl but sort.pl) and the two preloaded
libraries (library/async.pl, library/print_message.pl): 18 sources, 672
predicates in 1 519 clauses. Tier 2 is SWI's sort.pl, every other library
(library/**/*.pl) and the Prolog halves of the loadable modules
(modules/*/*.cicili; bigint and tensorflow register none): 59 sources,
2 581 predicates in 9 436 clauses. Every clause's text reads back to the
same clause. **A predicate written in C has its modes for its
definition** (the owner, 2026-12-07: "Use modes for builtins"; since
1.213.0): tier `builtin`, a line a mode, from cocolog's own tables --
library/flow/modes.pl's flow_mode/4 lines (`mode(atom_codes(+, -),
det)`), its flow_test/2 rows (`test(var/1)`) and library/flow/tables.pl's
portal rows, a loadable module's predicates with their argument names
(`mode(tcp_read(+'Conn', +'MaxBytes', +'TimeoutMs', -'Codes'))`); the 27
control constructs have no line in either table, and take SWI's manual's
modes (defs.pl's defs_control/3: `mode(catch(:, +, :), nondet)`). 826
predicates, 802 lines; 61 `$' helpers have no line in any table and are
named in the extractor's report, and 22 portal rows have no arity the
table generator found (bigint_abs/-1, ...): neither is in the corpus.

**The measure** (since 1.212.0; the way since 1.213.0):
`tools/logic/roundtrip.pl [-- FILE] [jobs=N] [table=OUT]` reads each
line's text as a term, makes it sentences of the IR (code_ir/2), writes
each in English (typology_write/3), reads each sentence back into the IR
(typology_read/3, its first reading) and makes those a term again
(code_clause/2), and counts a line THE SAME where that term is a variant
of the input (=@=: every name, number and variable in its place) and its
text, written quoted, reads back as the same term. A predicate is the
same where every line of it is. jobs=4 takes 7 minutes.

At 1.212.0, the baseline: 9 of the 10 955 clauses came back the same, all of
tier 2 (facts of library(flow) whose names are English nouns:
`flow_type_test(atom, b).' is said `Atom is B's flow type test.'), and no
predicate, through logic.pl's level 2. At 1.213.0, through code.pl: all
11 757 lines and all 4 008 predicates.

**What the frozen grammar carries** (probes at 1.212.0): a word the
lexicon does not know reads only as a name, capitalized, and not as a
sentence's first word. `It holds for Append, H, T and L.` (clause(hold,
present, pos, pron(3, sg, n), none, [pp(for, and([name('Append'),
name('H'), name('T'), name('L')]))])), `It holds for Append, the empty
list, L and L.` and a rule, `It holds for Append, H and L if it holds for
Append, T and L.` (sub(if, ...)), are written and read back to the same
IR; `It holds for Nb_getval and Beta.` and `It holds for Max_member and
Beta.` too. A name first in a sentence (`Append holds for H and L.` is a
command of `append'), a lowercase word (`It holds for append and Beta.`)
and `$skip_list' read nothing or another thing, and the general sentence
of logic_write/3 (`Append holds for [], X and X.`) reads nothing.

**The steps** (1) to (4) are done at 1.213.0: (1) an encoding of a
clause into IR shapes the frozen grammar writes and reads back to the
same IR (library(reasoning/code): the clause one sentence, a compound
argument a sentence of its own, every name a spelling that goes back to
it); (2) the reader of that IR back to the same clause (code_clause/2);
(3) the measure; (4) the builtins' modes. What a clause becomes:

    append([H|T], L, [H|R]) :- append(T, L, R).

    It holds for Append, A, B and C if it holds for Append, D, B and E.
    It holds for Term, A, Cons_, F and D.
    It holds for Term, C, Cons_, F and E.

code.pl's head has the names: an atom whose capitalized spelling would
be a variable's, a marker's or start with a prefix (`p', `i',
`atom_codes') is `Atom_' and escaped, a number `Num_', a string `Str_',
a code list `Codes_', and the variables are A to Z without I (the
pronoun), then A1.

**Then a dataset and a network that writes Cocolog** (the owner, the same
day: "After that we should have a dataset which sources are translated
english of each cocolog predicates and destination is cocolog predicates
itself, then we mush have a generative neural network that gets english
and generates cocolog"): (5) THE DATASET, a pair a predicate -- its
English, as the round trip writes it, and its definition, the Cocolog that
came back the same -- written as `lexicon/prose-read.tsv` is for the
English sets (done at 1.214.0: `corpus/cocolog/dataset.tsv`, a row a
predicate, its English, its Cocolog, its tier, its source and its
predicate, tab between; the Cocolog's variables named as the English
names them, so `append([F|D], B, [F|E]) :- append(D, B, E).' beside `It
holds for Append, A, B and C if it holds for Append, D, B and E. It holds
for Term, A, Cons_, F and D. It holds for Term, C, Cons_, F and E.';
written by `tools/logic/roundtrip.pl -- jobs=4 dataset=OUT'; the English
of a row is 71 words at the median, 292 at the 90th hundredth, 19 161 at
most, so a network takes each clause as a pair too); (6) A GENERATIVE NETWORK that reads English and writes
Cocolog, trained on that dataset and measured on predicates it was not
trained on (the clauses written exactly). library(reasoning/neural) is the
model to start from: a transformer whose decoder writes one complete term
in prefix order (neural_linear/2) and copies a word of the sentence where
the term holds it, and a clause is a term whose names the English holds.

**The natural English** (since 1.215.0; the owner: "Add the natural
English column first, then train"): the frame English (`It holds for
...`) is a code a rule reads back (code_read/3), so a network trained on
it learns that rule again. The dataset's sixth column is the predicate
said as library(reasoning/explain) says a Cocolog program -- a fact `Head
holds.', a rule `Head holds if Body.', each control construct and
builtin a phrase of its own, the argument roles before a predicate's
first clause -- and a builtin's line by explain_mode/3 (`sort/2 takes two
arguments: the first argument, an input, and the second argument, an
output. It succeeds exactly once.'), the variables named as the
dataset's Cocolog names them. `tools/logic/natural.pl -- jobs=4` writes
it (25 minutes) and `corpus/cocolog/clauses.tsv`, a row a clause:

    natural English, Cocolog, frame English, tier, source, predicate, N

4 015 of 4 018 rows, 8 467 of 11 757 clauses: library/flow/tables.pl's
three generated tables (flow_t_lib/4, flow_t_portal/8, flow_t_sig/4,
3 290 facts) pass explain's 200 000 000 inferences and are `none'. The
English holds the clause's names and terms as explain writes them (`
with_local_clauses(A) holds if '$store_mute' holds and (if the goal A is
called, and where that raises G, true, then ...'): the network's work is
the control constructs said in words, the arguments' order, and the
names copied.

## THE GOAL'S TWO SETS (the owner, 2026-12-03)

**The reasoning library translates both sets from English into the IR,
and all of that IR into Cocolog: the 8 000 sentences of
`lexicon/prose.txt` (the goal below) and the 16 000 of
`lexicon/prose16k.txt`.** The second set (since 1.171.0) is 16 000 more
of WordNet 3.0's example sentences, of the same kind as the first's and
none of them, spread over WordNet's 45 topics, its lexicographer files
(`noun.animal`, `noun.food`, `noun.body`, `verb.motion`,
`verb.communication`, `adj.all`, ...): every example of 41 topics that the
first set does not have, and the first 1 720 in hash order of `adj.all`
and of `adv.all` (`lexicon/SOURCES.md`; `lexicon/build.pl -- --topics`
writes it). Every step reports both sets' counts and loses no line of
either: `tools/logic/prose.pl -- lexicon/prose16k.txt jobs=4 table=OUT`
measures the second as the first is measured, each sentence given
4 000 000 inferences at each level; test/typology.pl's english_topics
holds its first 2 000 to a floor.

**At 1.211.0 every line of both sets has an IR**, counted line by line
with the store's answers (`lexicon/prose-live.pl`): the first set's 8 000
(since 1.207.0) and the second's 16 000. What stays open is the IR into
Cocolog: 7 906 lines of the first set and 15 813 of the second have their
Cocolog, 94 and 187 lines not.

| version | into the IR | of 16 000 | IR, then English (the same) | IR, then Cocolog |
|---|---|---|---|---|
| 1.171.0 | 13 911 | 86.9 % | 13 857 (11 334) | 13 656 (85.4 %) |
| 1.172.0 | 13 950 | 87.2 % | 13 896 (11 367) | 13 752 (86.0 %) |
| 1.173.0 | 13 967 | 87.3 % | 13 913 (11 382) | 13 799 (86.2 %) |
| 1.174.0 | 13 977 | 87.4 % | 13 922 (11 389) | 13 837 (86.5 %) |
| 1.175.0 | 13 992 | 87.5 % | 13 937 (11 395) | 13 853 (86.6 %) |
| 1.176.0 | 14 004 | 87.5 % | 13 949 (11 401) | 13 864 (86.7 %) |
| 1.177.0 | 14 028 | 87.7 % | 13 978 (11 412) | 13 888 (86.8 %) |
| 1.178.0 | 14 075 | 88.0 % | 14 025 (11 441) | 13 931 (87.1 %) |
| 1.179.0 | 14 090 | 88.1 % | 14 040 (11 451) | 13 952 (87.2 %) |
| 1.180.0 | 14 090 | 88.1 % | 14 040 (11 451) | 13 952 (87.2 %) |
| 1.181.0 | 14 107 | 88.2 % | 14 056 (11 463) | 13 969 (87.3 %) |
| 1.189.0 | 14 113 | 88.2 % | 14 062 (11 466) | 14 002 (87.5 %) |
| 1.190.0 | 14 113 | 88.2 % | 14 062 (11 466) | 14 002 (87.5 %) |
| 1.191.0 | 14 113 | 88.2 % | 14 062 (11 466) | 14 002 (87.5 %) |
| 1.192.0 | 14 125 | 88.3 % | 14 074 (11 476) | 14 013 (87.6 %) |
| 1.193.0 | 14 128 | 88.3 % | 14 077 (11 479) | 14 015 (87.6 %) |
| 1.194.0 | 14 134 | 88.3 % | 14 083 (11 484) | 14 021 (87.6 %) |
| 1.195.0 | 14 146 | 88.4 % | 14 095 (11 492) | 14 033 (87.7 %) |
| 1.196.0 | 14 165 | 88.5 % | 14 114 (11 502) | 14 052 (87.8 %) |
| 1.197.0 | 14 176 | 88.6 % | 14 125 (11 512) | 14 063 (87.9 %) |
| 1.198.0 | 14 180 | 88.6 % | 14 129 (11 514) | 14 066 (87.9 %) |
| 1.199.0 | 14 180 | 88.6 % | 14 129 (11 514) | 14 067 (87.9 %) |
| 1.200.0 | 14 193 | 88.7 % | 14 142 (11 526) | 14 080 (88.0 %) |
| 1.201.0 | 14 197 | 88.7 % | 14 146 (11 531) | 14 084 (88.0 %) |
| 1.202.0 | 14 200 | 88.8 % | 14 149 (11 533) | 14 087 (88.0 %) |
| 1.203.0 | 14 245 | 89.0 % | 14 194 (11 566) | 14 132 (88.3 %) |
| 1.204.0 | 14 245 | 89.0 % | 14 194 (11 566) | 14 132 (88.3 %) |
| 1.205.0 | 14 255 | 89.1 % | 14 203 (11 575) | 14 139 (88.4 %) |
| 1.206.0 | 14 257 | 89.1 % | 14 205 (11 578) | 14 139 (88.4 %) |
| 1.207.0 | 14 260 | 89.1 % | 14 208 (11 579) | 14 141 (88.4 %) |
| 1.208.0 | 14 260 | 89.1 % | 14 208 (11 579) | 14 141 (88.4 %) |
| 1.209.0 | 14 268 | 89.2 % | 14 216 (11 586) | 14 149 (88.4 %) |
| 1.210.0 | 14 272 | 89.2 % | 14 220 (11 589) | 14 153 (88.5 %) |
| 1.211.0 | 14 286 | 89.3 % | 14 232 (11 596) | 14 165 (88.5 %) |

At 1.171.0, the first measure of the second set: 13 911 of the 16 000
read into the IR (86.9 %, where the first set reads 89.9 %), and 13 656
of those into Cocolog (98.2 %). 2 089 read nothing. Of the 255 read with
no Cocolog the first reasons are a name as a phrase 21, an infinitive as
an object 17, an IR shape with no rule 17, a generic noun phrase in an
adposition phrase 16, `no` 15 and a predicate 14. Under 2 000 000
inferences a sentence (`typology_coverage/4`) 13 839 read, and the words
no table has that the unread sentences hold most are `nothing` 29,
`something` 21, `everyone` 21, `someone` 16, `whether` 12, `having` 12,
`father's` 12, `company's` 12, `getting` 11, `anything` 11 and
`everything` 10: the quantifier pronouns, a gerund of `have` and `get`,
and a noun's possessive `'s` in these sentences.

At 1.172.0: 13 950 of the 16 000 read into the IR (87.2 %), 13 896 of
them then into English (11 367 the same sentence), and 13 752 into
Cocolog (98.6 % of the IR). 39 IRs are new, 37 of them with Cocolog (a
command verb's particle: `Snuff out the candles.`, `Crank up the
engine.`, `Fluff up the pillows.`; a phrasal row's other object: `They
drove off.`, `The carpet rolled out.`, `The machine punched out metal
circles.`; `one` after an adjective or `the`: `He is the best one.`,
`This is the one I ordered.`; `all` before a singular object: `She lost
all respect for him.`; a floating `all`: `They all did their share of
the work.`), and 59 IRs of 1.171.0 have Cocolog now. 0 IRs lost, 0
changed, 0 Cocolog lost, 6 changed: three right now (`The enemies were
impaled and left to die.` says leave(someone, the(pl(enemy))), `The
Bible should be demythologized and examined ...` examine(someone,
the_bible) under should, `Atrazine ... is banned in some European
countries.` banned(atrazine), where each said someone or no patient),
one term for the `or` (`A secret key or password is required for
decryption.` required(or(a(secret(key)), a(password)))), a rule where
it said someone (`A surrogate mother ... carries the fetus to term.`),
and `Drive in screws or bolts.` follows its IR, in(drive(you), or(...)),
as `Drive in screws.` does (through the old `or` split it said drive_in
and was not said back). 198 IRs have no Cocolog (a determiner 45, an
object 24, a clause 20, a phrase 15, a predicate 14); 2 of the new IRs
among them (`Someone in the audience began to cough.`, `You will stop
all bloom if you let the flowers go to seed.`).

At 1.173.0: 13 967 of the 16 000 read into the IR (87.3 %), 13 913 of
them then into English (11 382 the same sentence), and 13 799 into
Cocolog (98.8 % of the IR). 17 IRs are new, all with Cocolog (`not`
before a subject of `all` or `every`: `Not all organisms are utilizers
of oxygen.` is_not(utilizer(all(pl(organism)), oxygen)), `Not everyone
regards humility as a virtue.`; a bare noun of a person or an animal
after `of`: `He is a man of character.`, `A deep-chested breed of
dog.`, `He occupies the position of manager.`), and 30 IRs of 1.172.0
have Cocolog now (`someone` with an adposition phrase, a generic subject
with one, `no` and `any` before `of` or an adposition phrase, a denied
noun phrase with adjectives, `every` in an infinitive's object). 0 IRs
lost, 0 changed, 0 Cocolog lost, 1 changed, right now (`Nobody is
legally allowed to stultify himself.` says stultify(A, A), where the
reflexive said someone). 168 IRs have no Cocolog (a determiner 25, an
object 24, a clause 20, a phrase 15, a predicate 14).

At 1.174.0: 13 977 of the 16 000 read into the IR (87.4 %), 13 922 of
them then into English (11 389 the same sentence), and 13 837 into
Cocolog (99.0 % of the IR). 10 IRs are new, all with Cocolog (two
objects of a verb of no such row: `She e-mailed me the good news.`
past('e-mail'(she, i, the(good(news)))), `Drop me a line when you get
there.`, `She shot him an impatient side-glance.`; a conjunction first:
`But there is no choice.` conj(but), is_not(exist(A)) :- choice(A)), and
28 IRs of 1.173.0 have Cocolog now (a noun before a noun of relation:
`He is the president's point man on economic issues.` point_man(he,
the(president)), `Her book was a treasure trove of new ideas.`; a
copula's noun phrase with adjectives in a `that` clause: `He finally
admitted that the legislation was a dead duck.`; a generic subject with
an adposition phrase, by logic_readings/3's second pass: `Women in
Afghanistan veil their faces.`; `such` before a mass noun: `He was
taken aback by such inhospitality.`; `these` with an adposition phrase:
`There is a tension between these approaches to understanding
history.`; a time phrase of every or each, no second object now: `They
held an inventory every month.` at_time(hold(they, a(inventory)), A) :-
month(A)). 0 IRs lost, 7 changed, all right now (a time phrase of every
or each was a second object or an object's complement: `He read a
chapter every night before falling asleep.`); 0 Cocolog lost, 29
changed: 23 are everyone, everybody, no one or nobody with the condition
person(A), 4 the time phrases, and 2 are not right (`Self-love that
shut out everyone else.` still reads `else` as an adverb; `This company
is the great white hope of the nuclear industry's waste management
policy.` says its first IR now, whose possessor of `'s` is the whole
phrase of `of`, as in `the king of England's hat`, where at 1.173.0 the
first IR had no form and the second gave it). 140 IRs have no Cocolog
(an object 24, a determiner 18, a phrase 15, a predicate 14, a clause
14).

At 1.175.0: 13 992 of the 16 000 read into the IR (87.5 %), 13 937 of
them then into English (11 395 the same sentence), and 13 853 into
Cocolog (99.0 % of the IR). 15 IRs are new, all with Cocolog (the
article before a superlative: `The Eurasian landmass is the largest in
the world.` copula(..., adj([ap(the(adv(most, large)), pp(in, ...))])),
in(most(large(the(eurasian(landmass)))), the(world)), `Natural
childbirth is considered the safest for the baby.`; a copula after an
adposition phrase: `Among his gifts is his capacity for true
altruism.`, `Among her many admirable qualities are generosity and
graciousness.`; `persons`: `Stateless persons.`, `Chronically ill
persons.`; `No, you are wrong.` intj(no); and lines whose reading the
bench's savings bring under the measure's limit, `He watched television
every night.`, `The chemical properties of an atom are determined by the
outermost electron shell.`), and 1 IR of 1.174.0 has Cocolog now. 0 IRs
lost, 2 changed, both right now (`He walked to school every morning.`
pp(to, school) and the time, where `school` was an infinitive, its
Cocolog new: past(at_time(to(walk(he), school), A)) :- morning(A); `It was a
small economy to walk to work every day.` inf(walk, none, [pp(to, work),
time(...)]), where `walk` was a noun); 0 Cocolog lost, 0 changed. One new
IR is not right: `True, she is the smartest in her class.` reads `True,`
as an adjective of the subject, true(she). 139 IRs have no Cocolog (an
object 23, a determiner 18, a phrase 15, a predicate 14, a clause 14).

At 1.176.0: 14 004 of the 16 000 read into the IR (87.5 %), 13 949 of
them then into English (11 401 the same sentence), and 13 864 into
Cocolog (99.0 % of the IR). 12 IRs are new, 11 of them with Cocolog (an
adjunct before an existence: `In the living room there was a tank of
colorful fish.`, `After the takeover there was a thorough
reorganization.`, `After two raises there was a call.`, `Then there was
a break in her voice.` exist(past, pos, adv(then, ...)); an infinitive
of `do` with no object: `There was a basketful of ironing to do.`, `He
had a number of chores to do.`, `We have too many things to do and must
prioritize.`; a quantifier pronoun's tail: `Whimsy can be humorous to
someone with time to enjoy it.`; `Under Islamic law there is no
separation of church and state.` has no Cocolog). 0 IRs lost, 0
changed, 0 Cocolog lost, 0 changed. Three new readings are not right:
`Dull days with nothing to do.` (the phrase reads, level 2 has no form of
`with nothing`, and the first reading with a form is a command of
`dull`, as `Dull days with no work.` was through 1.175.0), `He lives in
a dream that has nothing to do with reality.` (the infinitive is the
main clause's, not the relative clause's) and `It's quite the thing to
do.` (level 2 loses `quite`). 140 IRs have no Cocolog.

At 1.177.0: 14 028 of the 16 000 read into the IR (87.7 %), 13 978 of
them then into English (11 412 the same sentence), and 13 888 into
Cocolog (99.0 % of the IR). 24 IRs are new, all 24 with Cocolog (a
question word and an infinitive as a verb's object: `She asked how to
avoid kissing at the end of a date.`, `He never knew what to do in an
emergency.` know(he, what(to(...))); a time after an existence's noun
phrase, moved there from before it: `Last year there was a serious
budgetary deficit.`, `That year there was a crop failure.`; a length of
time: `Wait just a moment.`, `The dentist recommended two brushes a
day.`, `They collect the waste once a week.`; an adjunct between two
commas: `The case, then, is closed.`, `The real bone of contention, as
you know, is money.` sub(as, ...); an adverb first beside another:
`Indeed, the rain may still come.`, `Unassertively, she always follows
her husband's suggestions.`, `Just steam the vegetables.`). 0 IRs lost,
0 changed, 0 Cocolog lost, 0 changed. Three new readings are not right:
`He was given a month to pay the bill.` (the month is the passive's
object, read as a time), `We've had quite an afternoon.` (the object of
`had`, read as a time with `quite` an adverb) and `Very soon you will
know differently.` (`very` grades `soon`, read as an adverb of its own).
140 IRs have no Cocolog.

At 1.178.0: 14 075 of the 16 000 read into the IR (88.0 %), 14 025 of
them then into English (11 441 the same sentence), and 13 931 into
Cocolog (99.0 % of the IR). 47 IRs are new, 43 with Cocolog (a passive
that keeps the active's direct object: `He was granted immunity from
prosecution.`, `The mother was awarded custody of the children.`, `We
were given the use of his boat.` give(someone, we, ...); a verb whose
last l is doubled before -ed: `We travelled east for several miles.`,
`He marvelled at the fineness of her hair.`, `A ravelled story.`;
`somewhere` and `everywhere` as a copula's predicate: `She must be
somewhere.`, `Paw prints were everywhere.`; `just` before a noun
phrase: `The actor struck just the right attitude.`; nouns the lexicon
keeps now: `Her sunglasses reflected his image.`, `A case of the
jitters.`, `The canary escaped from its cage.`, `Bifocal
eyeglasses.`). The 4 with no Cocolog are a phrase of `just` before a
noun phrase (`Just a scratch.`, `In just a bit.`): level 2 has no form
of phrase(only(NP)). 0 IRs lost, 3 changed, all better: `He was given
a month to pay the bill.` (the month is the passive's object now, the
reading 1.177.0 named not right), `Deputies are given authorization to
make arrests.` (a passive of `give`, where it was a copula with a
relative clause) and `The margins of his book were generously supplied
with pencilled NBs.` (`pencilled` is written `penciled`). 0 Cocolog
lost, the same 3 changed. Three new readings are not right: `The plane
was given clearance to land.` (`to land` read as an adposition phrase
of the noun `land`, not an infinitive), `Found just the right
dictionary to fit into his schoolbag.` (a command of `found`; the
sentence has no subject, and `found` is the past of `find`) and `He's
always gotten a long leash.` (`'s` read as `is` and a passive of `get`,
not `has` and the perfect). 144 IRs have no Cocolog.

At 1.179.0: 14 090 of the 16 000 read into the IR (88.1 %), 14 040 of
them then into English (11 451 the same sentence), and 13 952 into
Cocolog (99.0 % of the IR). 15 IRs are new, all 15 with Cocolog (a
possessive pronoun alone: `The burden of decision was his.`
past(same(of(burden, decision), of(one, he))), `His portion was larger
than hers.`, `Bottle collection is a hobby of hers.`; `these` and
`those` alone: `Those were the days.` past(same(those, the(pl(day)))),
`These were estates his father questionably acquired.`; `half` before
a noun phrase: `Half an hour.`, `Half a loaf.`, `The ruggedness of his
exams caused half the class to fail.`; `medicine` no person's noun:
`He studied medicine at Harvard.`), and 6 IRs of before have Cocolog
now (a focus round a phrase's constant: `Just a scratch.`, `Only a
faint recollection.`, `More than a gallon.`, `Just one remove from
madness.`). 0 IRs lost, 15 changed: the 3 readings 1.178.0 named not
right are right now (`The plane was given clearance to land.` give(someone,
the(plane), to(clearance, land(someone))), `Found just the right
dictionary to fit into his schoolbag.` the past of find, `He's always
gotten a long leash.` the perfect), and so are `Found an answer
straightaway.`, `Found him off his guard.`, `Found a natural affinity
with the immigrants.`, `Bore the brunt of the attack.` (the past with no
subject, where each was a command), `He has the authority to issue
warrants.`, `Deputies are given authorization to make arrests.`, `She
was granted leave to speak.` (the infinitive is the noun's, where it was
the clause's purpose) and `His version of the fight was different from
mine.` (of(one, i), where `mine` was a noun); one is an infinitive
written with two arguments; and three are not better: `Mine ores and
metals.` (`mine` a noun before a noun now, where it was an adjective;
the sentence is a command of `mine`), `An invitation to lunch.` (an
infinitive of `lunch`, where it was an adposition phrase of the noun)
and `Dynamized medicine.` (the past of `dynamize` with no subject, where
the noun phrase was right). 0 Cocolog lost. Two new readings are not
right: `He spoke loud enough for those at the back of the room to hear
him.` (`those` read as things, and `for` ... `to hear` as an adposition
phrase and an infinitive of the subject's) and `Holistic medicine treats
the mind as well as the body.` (`as well as` read as two adposition
phrases of `as`). 138 IRs have no Cocolog.

At 1.180.0 the counts are 1.179.0's, on both sets (0 lines gained, lost
or changed): the release adds no rule to the grammar. It sends the
sentences the grammar does not read to a model, once, and keeps what
the checks accept (THE SENTENCES THE LIBRARY DOES NOT READ, below).

At 1.181.0 the grammar reads 17 more of the second set (14 107), 17 of
them into Cocolog (13 969), and 16 more of the first (7 258; Cocolog 7 180):
the last noun modifier of a noun's and an adjective's word, and 261
WordNet nouns the noun list had left out. 0 lines lost; 3 changed, 2 of
them right now (`Shoot craps.`, `Cleat running shoes for better
traction.`) and `Tank animal refuse.` a phrase where it was a command.

At 1.184.0 level 2 makes a Cocolog of 4 more IRs of the first set (7 184)
and 11 more of the second (13 980), lines of the 301 that had an IR and
no Cocolog (below); the IRs are 1.181.0's. 0 lines lost. 4 changed, each
right now: a fact with a free variable became a rule over the quantified
noun (`There was a light at every corner.` light(a(at(light, A))) :-
corner(A), where it was light(a(at(light, _))); `There was a baseball
game on every empty lot.`, `The palace issued an order binding on all
subjects.`, `His library was a cluttered room with piles of books on
every chair.`).

At 1.185.0 level 2 makes a Cocolog of 5 more IRs of the first set (7 189)
and 9 more of the second (13 989): that clauses and conditions whose
subject is an indefinite or a generic noun phrase (below); the IRs are
1.181.0's. 0 lines lost. 3 changed: `When a match is found an entry is
made in the notebook.` and `Diplopia often disappears when one eye is
covered.` are right now (1.184.0 read the passive's subject as an object
of the clause before it: find(A, B), cover(diplopia, A)), and `You take
a chance when you let her drive.` is a rule over `let` in the present,
where it was when(..., past(let(...))) (the IR's `her drive` is still a
possessed noun).

## THE SENTENCES THE LIBRARY DOES NOT READ (the owner, 2026-12-04)

The owner: "goal is to read all remained sentences and translate them to
IR and to cocolog and read back using asking api and store in kb only
once. Second goal is it can read all other templates and new sentences
which aren't in templates."

**Two files** (since 1.180.0; `tools/logic/split.pl`, from the tables
`tools/logic/prose.pl` writes): of the two sets' 24 000 sentences,
21 117 read into the IR and into Cocolog (`lexicon/prose-read.tsv`: the
sentence, its IR and its Cocolog), and 2 883 do not
(`lexicon/prose-unread.tsv`: 2 668 with no IR, 215 with an IR that level
2 has no Cocolog for). Each sentence is in one file, once.

**Live mode asks a model about a sentence the grammar does not read**
(`library(reasoning/live)`'s reason_live_typology/2: typology_read/3,4
and logic_read/3 call it in live mode, `tools/logic/live.pl` calls it
for a file, some sentences a call). The model is shown the nearest read
sentences of `prose-read.tsv` and the words no table has, and gives the
template rows of those words, the IR, the Cocolog and a rewrite in plain
sentences. A row is kept where the read sentences with its word read as
before; an IR where the typology writes it back with the sentence's
words; a rewrite where the grammar reads each of its sentences and it
keeps the sentence's words and its logic words (if, not, or, every,
...); a Cocolog where level 2 reads it and says it back as sentences.
A second round sends what was refused again, with the reason. Each
sentence is asked once: its answer is saved in the knowledge base
(reason_live_asked/3, and the rows, the IRs and the Cocologs), which is
durable under `cocolog --embed` or the server, and static mode reads
what was saved.

**The run** (2026-12-04): all 2 883 sentences, 15 a call, in six
processes over six stores, made one store by `tools/logic/live.pl`'s
export= and import=; 400 calls, 1 328 452 input and 586 462 output
tokens, $17.04. `lexicon/prose-live.pl` holds every answer, so a store
imports them with no call.

| of the 2 883 | sentences | from |
|---|---|---|
| answered | 2 879 | and 4 the grammar reads with their Cocolog once the rows are there, not asked |
| an IR | 1 684 | the grammar's reading of the model's rewrite 862, the model's IR 328, the grammar's reading with the model's rows 273, the grammar's own 221 (its Cocolog asked) |
| a Cocolog | 2 345 | level 2's 1 451, the model's 861, level 2's of the rewrite 33 |
| both | 1 649 | 57.2 % |
| no IR | 1 199 | the model's IR did not write, or its text or its rewrite left words out |

With the 21 117 read lines, 22 801 of the 24 000 sentences (95.0 %) have
an IR, 23 462 (97.8 %) a Cocolog and 22 766 (94.9 %) both. 386 rows are
kept (nouns, verbs, adjectives, adverbs, names), so the grammar reads
more sentences that have those words. A saved IR is the IR static mode
reads, where the grammar reads nothing in its own way first: with the
rows some sentences read by the grammar alone, past the 4 000 000
inferences the measure gives a line (`The President's wife is an
eminence grise in matters of education.` reads in 13.8 million).

**Two faults the run found**, both fixed in 1.180.0:

* a stored predicate first read with the store muted (with_local_clauses/1,
  '$store_mute'/0) comes in as the process's own clauses, and the next
  write of the predicate writes the process's alone: the rows earlier
  processes saved were lost from the store (cocolog 3.78.21; three
  processes over one store, test/live.pl's rows_kept). typology_load/1
  reads the saved rows before it mutes the store. The rows of the run
  were made again from its log, with the same checks.
* a row the model gave for a noun a table has (`hero`, the regular class
  beside the table's `oes` row) made the plural twice, ty_unexpand/1
  failed, and a call of 15 sentences saved nothing (in two processes).
  ty_unexpand/1 takes each row made once, and a row whose meaning and
  word a table has is no new row.

**New sentences and the other templates** (the second goal, 2026-12-04):
of 15 English sentences in neither set, the grammar reads 13 with their
Cocolog and asks nothing; live mode reads one more ($0.13). The other
templates have small tables, and live mode gives them the rows: a noun
with its gender, a verb a row a form (ty_verb/6, ty_participle/3), an
adposition no table has (ty_adposition/3), a German noun with its
capital (a word no table has, not a name), a meaning of an open class
only (no adverb `sin' that means `without'). Of 18 sentences: German 4
of 4, Italian 4 of 5, Spanish 3 of 5 (one with no call), French 2 of 4
($0.29). Not right yet: `Der Detektiv traute dem Hinweis nicht.` is
written back with `den Hinweis' (the dative of `trauen' is not in the
template), and the Spanish and Italian `Si llueve, ...' has a Cocolog
whose subject of `rain' is the buses (level 2 gives a verb with no
subject the subject of the clause before it).

**1.181.0: every sentence with no IR asked again** (the owner,
2026-12-04: "Do 1,2,3,4. The goal is to read all sentences into IR").
Of the 1 199 sentences 1.180.0's run left with no IR, the model's IR did
not write back for 683 (a meaning no row has, modifiers in a shape the
writer does not take, or a shape of its own), and its rewrite was
refused for the rest (452 had a sentence the grammar does not read, 346
said the sentence itself again, 188 lost a word, 169 were several
sentences that are no and([...])). Four steps:

1. **No call**: a rewrite of several sentences is one IR, text(IRs)
   (typology_write/4 and level 2 take it; through 1.180.0 it had none);
   an IR is tried with its noun modifiers as the writer takes them, n(M)
   bare or a bare noun n(M); a rewrite that says a negation the sentence
   has not is refused; and `tools/logic/live.pl -- again=LOG,...` checks
   the run's logged replies again with this code. 183 sentences more have
   an IR (1 016 with none), 79 more a Cocolog.
2. **Better words to the model**: a refused IR is answered with the part
   no rule writes (a noun phrase's meaning no row has, its modifiers, the
   adjuncts, else the shape), and the system text, cached, holds every
   IR shape the read sentences use, each with its shortest example
   (lv_ty_shapes/1, 8.5 KB).
3. **The grammar as the model's tools** (reason_live_typology_tools/3):
   each sentence with no IR alone, in a conversation of 8 calls at most,
   where the model reads sentences, writes IRs and gives rows with the
   grammar and is told what each does, then answers; the answer is
   checked as a batch answer is. 50 sentences first ($2.56: 35 have an
   IR), then the rest in twelve processes over twelve stores, 4 512
   calls, $35.98, a budget a process: 844 lines asked (661 have an IR),
   and 73 lines in ranges the budget did not reach not asked.
   The twelve stores were made one answer set (import=), and again=
   checked the 3 611 tries of the conversations and the batch replies
   with the step 4 grammar: 28 answers more.
4. **The grammar**: a noun's and an adjective's word as the last modifier
   after a noun before a noun (`the achievement test score`), and the 261
   nouns `lexicon/every_noun.txt` had left out (`sag`, `kin`, `cod`: the
   list builder took sages for sag's plural); the grammar alone reads 16
   more of the first set and 17 more of the second (the tables above).
   No other construction has more than a few of the sentences left: they
   are words no table has (misspelt ones too: `nucleous`, `informaton`),
   idioms (`Where there's a will there's a way.`, `all stick and no
   carrot`), comparatives with a clause (`more than he could deliver`),
   and fragments (`Take for granted.`, `As the wedding day drew near.`).

| of the 2 883 | 1.180.0 | 1.181.0 | 1.183.0, by the path | 1.184.0, by the path | 1.185.0, by the path | 1.186.0, the saved IR first | 1.187.0, the numbers and nouns checked | 1.188.0, every model IR checked | 1.189.0, the not-done list | 1.190.0, the meaning checked | 1.191.0, 156 answered in the session | 1.192.0, recounted | 1.193.0, recounted | 1.194.0, 55 answered in the session | 1.195.0, 8 answered in the session | 1.196.0, 18 answered in the session | 1.197.0, 2 answered in the session | 1.198.0, 2 answered in the session | 1.199.0, 2 answered in the session | 1.200.0, 7 answered in the session | 1.201.0, 3 answered in the session | 1.202.0, 2 answered in the session | 1.203.0 | 1.204.0, 9 answered in the session | 1.205.0, 3 answered in the session | 1.206.0, 18 answered in the session (2 886 lines) | 1.207.0, 5 answered in the session (2 887 lines) | 1.208.0, 640 answered in the session (2 891 lines) | 1.209.0, 26 answered in the session (2 891 lines) | 1.210.0, 3 answered in the session (2 891 lines) | 1.211.0, 2 answered in the session (2 891 lines) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| an IR | 1 684 | 2 587 (89.7 %) | 2 596 (90.0 %) | 2 596 (90.0 %) | 2 596 (90.0 %) | 2 839 (98.5 %) | 2 833 (98.3 %) | 2 829 (98.1 %) | 2 830 (98.2 %) | 1 787 (62.0 %) | 1 943 (67.4 %) | 1 954 (67.8 %) | 1 959 (68.0 %) | 2 020 (70.1 %) | 2 042 (70.8 %) | 2 080 (72.1 %) | 2 094 (72.6 %) | 2 100 (72.8 %) | 2 101 (72.9 %) | 2 112 (73.3 %) | 2 119 (73.5 %) | 2 127 (73.8 %) | 2 145 (74.4 %) | 2 157 (74.8 %) | 2 178 (75.5 %) | 2 202 (76.3 %) | 2 208 (76.5 %) | 2 848 (98.5 %) | 2 879 (99.6 %) | 2 885 (99.8 %) | 2 891 (100 %) |
| from the grammar's reading of the rewrite | 862 | 1 298 | 1 289 | 1 289 | 1 289 | 1 405 | 1 393 | 1 373 | 1 373 | 696 | 731 | 731 | 731 | 748 | 751 | 769 | 771 | 773 | 775 | 776 | 776 | 777 | 777 | 777 | 777 | 777 | 777 | 777 | 777 | 777 | 777 |
| from the model's IR | 328 | 767 | 799 | 799 | 799 | 923 | 927 | 942 | 942 | 631 | 738 | 738 | 738 | 758 | 763 | 763 | 763 | 763 | 763 | 769 | 772 | 773 | 773 | 782 | 785 | 801 | 806 | 1 418 | 1 443 | 1 446 | 1 448 |
| from the grammar with the model's rows | 273 | 294 | 285 | 285 | 285 | 286 | 286 | 286 | 286 | 223 | 234 | 234 | 234 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 252 | 279 | 280 | 280 | 280 |
| from the grammar alone | 221 | 228 | 223 | 223 | 223 | 223 (and 2 saved, their source not kept) | 225 (and 2 saved) | 226 (and 2 saved) | 227 (and 2 saved) | 236 (and 1 saved) | 239 (and 1 saved) | 250 (and 1 saved) | 255 (and 1 saved) | 261 (and 1 saved) | 275 (and 1 saved) | 295 (and 1 saved) | 307 (and 1 saved) | 311 (and 1 saved) | 310 (and 1 saved) | 314 (and 1 saved) | 318 (and 1 saved) | 324 (and 1 saved) | 342 (and 1 saved) | 345 (and 1 saved) | 363 (and 1 saved) | 371 (and 1 saved) | 372 (and 1 saved) | 373 (and 1 saved) | 378 (and 1 saved) | 381 (and 1 saved) | 385 (and 1 saved) |
| a Cocolog | 2 345 | 2 678 | 2 295, each level 2's from the IR | 2 315 | 2 336 | 2 568 | 2 560 | 2 554 | 2 581 | 1 632 | 1 774 | 1 786 | 1 789 | 1 847 | 1 867 | 1 902 | 1 916 | 1 921 | 1 923 | 1 934 | 1 942 | 1 949 | 1 967 | 1 979 | 1 993 | 2 006 | 2 009 | 2 579 | 2 603 | 2 609 | 2 613 |
| both | 1 649 | 2 529 | 2 295 | 2 315 | 2 336 | 2 568 | 2 560 | 2 554 | 2 581 | 1 632 | 1 774 | 1 786 | 1 789 | 1 847 | 1 867 | 1 902 | 1 916 | 1 921 | 1 923 | 1 934 | 1 942 | 1 949 | 1 967 | 1 979 | 1 993 | 2 006 | 2 009 | 2 579 | 2 603 | 2 609 | 2 613 |
| no IR | 1 199 | 296 (223 asked and refused, 73 not asked) | 287: 239 asked with the tools and none, 48 whose saved IR does not read back in 60 million inferences | 287 | 287 | 44 | 50 | 54 | 53 | 1 096 | 940 | 929 | 924 | 863 | 841 | 803 | 789 | 783 | 782 | 771 | 764 | 756 | 738 | 726 | 705 | 684 | 679 | 43 | 12 | 6 | 0 |

The columns of 1.180.0 and 1.181.0 count the IR an answer saved and a
Cocolog of any source, the model's too; the column of 1.183.0 counts what
the path gives (below): the IR the library reads the line into, and the
Cocolog level 2 makes of that IR. With the 21 117 read lines, 23 704 of
the 24 000 sentences (98.8 %) have an IR, 23 795 (99.1 %) a Cocolog and
23 646 (98.5 %) both at 1.181.0; 392 rows are kept (at 1.183.0, by the
path: 23 713 an IR and 23 412 a Cocolog, below). `lexicon/prose-live.pl` holds every answer. The model's cost in
1.181.0 is $38.54 (1.180.0's run $17.04, and its tests about $1.40).
**A store an answer is kept in grows by the whole answer table**: under
`--embed` each process that keeps answers writes reason_live_asked/3
(2 883 rows) again, so a worker's store was 130 MB to 690 MB after
eleven chunks of 40 lines, and the last chunk's write took minutes; the
merge was done in one process with no store (import= of each export,
again=, export=).

**1.182.0: the API's replies, kept** (the owner, 2026-12-04: "Store API
call results in repo tree, we shouldn't call an API for repeated result
again"). Every reply a model API gives this library is written to
`cache/XX/HASH.json` in the repository's tree, HASH the SHA-256 of the
call's URL and its request body (never the key), and the same request
again is answered from the file with no call and no tokens
(`reason_api_cache_file/3`, `REASON_API_CACHE`, `cache/README.md`). Live
mode (`live.pl`, the typology answers and the tools conversations) and
the coding endpoint's IR check (`coding/endpoint/ir_repair.pl`) use it;
the endpoint's chat route does not, as its requests are an agent's turns
and a benchmark's trials, each a new sample. The cache starts empty:
1.180.0's and 1.181.0's answers are kept by sentence in
`lexicon/prose-live.pl` already (a sentence with an answer is not asked
again), but their requests were not logged whole, so their replies cannot
be filed by request. No call was made for this release. Each language's
bench is 1.181.0's to the inference.

**1.183.0: the 73 lines asked, and the replies filed** (the owner,
2026-12-04: "Yes and do the not done tasks"). The 73 lines with no IR
that 1.181.0's budget did not reach were asked with the grammar as the
model's tools, three processes over three stores (each with
`lexicon/prose-live.pl` imported), 376 calls, $3.09. By the path (the
next paragraph), 55 have an IR now (40 the model's, 15 the grammar's
reading of the rewrite) and 53 of them a Cocolog level 2 makes of it; 18
have none (`The soldiers GIed the barracks.`, `Dole out some money.`, `We
don't want the likes of you around here.`, `Don't be such an apologetic
shnook.`: idioms, words no table has, comparatives with a clause). The
run's 376 replies are the first files of `cache/`.

**The path is the text, the IR, the Cocolog** (the owner, 2026-12-04:
"The correct path from english or any language to cocolog or other
language should go through IR: English->IR->Cocolog"). Through 1.182.0
live mode kept the model's Cocolog for a line level 2 had no form for,
and for a line with no IR at all, so the count of Cocologs (23 795 at
1.181.0) passed the count of IRs (23 704). Since 1.183.0 a line's
Cocolog is level 2's, made from the IR the library reads the line into,
or none: logic_read/3 gives no other, and live mode keeps no other. The
model's Cocolog, or level 2's of the model's rewrite where that checks,
is a REFERENCE (reason_live_code/3, logic_reference/3: 1 179 lines), what
level 2 should make of the line, and counts as none. A sentence the
grammar reads into an IR is no longer sent for the model's Cocolog.
`tools/logic/live.pl`'s new `recount` wrote every answer again by the
rule (944 answers changed): of the 2 883 lines, 2 596 have an IR and
2 295 a Cocolog from it; 287 have no IR (48 of them a saved IR the
library does not read back within 60 million inferences: the grammar
tries the line first, and can spend more than 4 million on a text it does
not read). **With the 21 117 read lines, 23 713 of the 24 000 (98.8 %)
have an IR and 23 412 (97.6 %) a Cocolog made from their IR.** 301 lines
have an IR level 2 makes nothing of: step 3 (1.184.0) teaches level 2
their shapes, with the references as its targets. logic_read/3's second
pass gives two lines more (2 297), both wrong: `A joint venture between
the film companies to produce TV shows.` and `People with type O blood
are universal donors.` export= now names a clause's variables, so the
file loads with no warning (through 1.182.0, 512 warnings). And the 4 512 turns of 1.181.0's
twelve tool workers are filed in `cache/` from their logs
(`tools/logic/live.pl -- cache=LOG,...`): a log keeps each turn's last
message and the reply's content blocks, the run's system text and tools
are this code's (their SHA-256s are the same), and the messages of a
turn are the turns before it, so each request is rebuilt byte for byte --
checked on this run's own logs, where the 376 rebuilt names are the 376
the run wrote and every reply's content is the same. A filed reply is
its content blocks, marked `rebuilt` (no usage, no id). Not filed: the
50 sentences' trial of 1.181.0 (310 turns: which copy of the code it ran
is not recorded, so its system text cannot be checked), and the batch calls
of 1.180.0 and 1.181.0 (their system text is not this code's, so no
request of this code could ever match them). The endpoint's chat route
keeps its replies too where `CODING_ENDPOINT_CACHE=on` (off by default:
a benchmark's trial must be a new sample).

**1.184.0: level 2 for lines with an IR and no Cocolog** (step 3 of the
path; the owner, 2026-12-04: "Yes, do 1 and 2, then 3"). Of the 301
lines, level 2 named its reason for each (logic_why/2), of 19 kinds
(`object`, `determiner`, `shape`, `clause`, `predicate`, `phrase`, ...),
the most lines `object(infinitive)` (20), `relative(generic)` (16),
`clause(determiner)` (15), `object(generic)` (14); 216 of the 301 IRs
are the grammar's, and many of those are readings that are not right
(`Force equals mass times acceleration.` a relative clause), which level
2 must refuse, not take. Four rules, each a shape whose IR is right:

1. An indefinite possessed of `every` or `each` is one individual for
   each, its term holding the rule's variable, as 1.163.0's `six lines in
   every stanza` is: `The house gets a percentage of every bet.`
   percentage(a(of(percentage, A))) :- bet(A). get(the(house),
   a(of(percentage, A))) :- bet(A). Not of `all` or `those who`: `an
   acknowledgment of those who had helped her` is one acknowledgment.
   The same rule (lg_q_rule/3) made rules of four facts that had a free
   variable in the sets (above).
2. `someone` or `something` with a relative clause or adjectives where no
   subject stands is that one individual, as a subject of it is: `Slip
   into something comfortable.` comfortable(something).
   imperative(into(slip(you), something)). Not where the clause holds a
   quantifier (`someone who knew nothing about it`: its rule took the
   statement in), and not adjectives after an object, which
   logic_read/3's second pass reads as the object's complement (`Find
   someone guilty.` imperative(find(you, someone, guilty(someone))); the
   first cut made it the fact guilty(someone), and the measure showed it).
   Alone, such a phrase says what `There is something ...` says:
   `Something cheerless about the room.` exist(something),
   about(cheerless(something), the(room)).
3. A reflexive in clauses joined is each clause's subject: `She was
   reading to herself and merely subvocalized.`
4. A name with adjectives alone says its existence, as a name alone does
   (1.172.0): `The terrible Bairava.` exist(terrible(bairava)).

20 of the 301 lines have a Cocolog now: 2 315 of the 2 883 lines have one
made from their IR, and with the 21 117 read lines **23 713 of the 24 000
(98.8 %) have an IR and 23 432 (97.6 %) a Cocolog made from it**. Of the
20, three follow an IR that is not right (`Something going flip-flap in
the night.` read with a verb `go_in`; `While the spoken word stands for
something, the written word stands for something that stands for
something.` the last `for something` the main clause's). 281 lines with
an IR still have no Cocolog; most of the reasons have one to five lines
each, and many of those IRs are readings the grammar must get right
first. logic_read/3's second pass gives 7 more lines (2 322), not
counted, most of them wrong (`He didn't get no invite to the party.`
is_not(past(to(get(he, is_not(invite(he))), the(party))))).

**1.185.0: that clauses and conditions with an indefinite** (step 3 of
the path, its second part; the owner, 2026-12-04: "Next"). Of the lines
with an IR and no Cocolog, the most reasons left were a that clause's or a condition's
subject (`clause(determiner)`, `determiner(generic)`) and an object in a
rule's head (`object(generic)`). Six rules:

1. A that clause whose subject is an indefinite or a generic noun phrase
   says that one individual, as a statement's subject of it does: `The
   ancient Greeks believed that nymphs inhabited forests and bodies of
   water.` past(believe(the(pl(ancient(greek))), that(past(inhabit(
   a(pl(nymph)), ...))))). Not a quantifier (`They say that every
   politician has a price.` has none).
2. A condition (`if`, `when`) whose subject is a generic noun phrase is a
   rule over that noun: `If a dog barks, John wakes.` wake(john) :-
   dog(A), bark(A). A passive's subject is its own variable: `When a
   match is found an entry is made in the notebook.` in(made(A),
   the(notebook)) :- entry(A), match(B), found(B).
3. The conclusion's object is an individual where the conclusion's
   subject is one constant with no conditions: `If it rains, John buys an
   umbrella.` umbrella(a(umbrella)) :- rain(it). buy(john, a(umbrella))
   :- rain(it). Not where an object of the subject would need the rule's
   variable (`A nation's balance of trade is favorable when its exports
   exceed its imports.`).
4. A pronoun of one clause refers to the other clause's subject where it
   agrees with a pronoun there and clashes with no name or person noun
   (`it` refers to no name and no noun of a person): `If he is hungry,
   John eats.` eat(john) :- hungry(john). `A dog barks if it is hungry.`
   bark(A) :- dog(A), hungry(A). The `it` of a weather verb (rain, snow,
   hail, ...) refers to nothing: `If it rains, John sleeps.`
   is_sleep(john) :- rain(it).
5. A condition that denies something of its variable is refused: such
   a rule would say that one is there and is not (`John is happy when
   there is no rain.` would be rain(A), is_not(exist(A))), and `If a dog
   does not bark, John sleeps.` is refused with it (the two are not told
   apart yet). A denial of a constant stands: `When this product is not
   branded it sells for a lower price.` ... :- is_not(branded(this(product))).
6. `have` with `to` and no object is refused (the first cut gave `We
   have to advance clocks and watches when we go on daylight saving
   time.` a possession; the measure showed it).

The two measures count 14 lines more with a Cocolog (above). Of the 281
lines of `lexicon/prose-unread.tsv` with an IR and no Cocolog, 21 have one
now (lexicon/prose-live.pl was recounted: 21 answers changed, 0 lost): 13
of them are sentences of those 14, and of the 8 more two follow a reading
that is not right (`Changes of great if uncertain consequences.`, an IR
already wrong at 1.184.0, is a rule over `if uncertain`; `Even in the
pulpit there are moments when mildness of manner is not enough.` a rule
where `when` names the moments). 2 336 of the 2 883 have a Cocolog made
from their IR (1.184.0: 2 315), and with the 21 117 read lines **23 713 of
the 24 000 (98.8 %) have an IR and 23 453 (97.7 %) a Cocolog made from
it**. 260 lines with an IR still have no Cocolog.

**1.186.0: the lines with no IR asked again, and a saved IR first** (the
owner, 2026-12-04: "You have 7189 IR from 8k now, ask the llm for ir of
other sentences without ir and consult them dynamically so will be
remained in embed store", then "Do the 16k set's lines with no IR too").
Of the 287 lines with no IR, 34 had an IR saved that the grammar's first
try kept from reading back, and 253 had none (57 of the first set, 196
of the second).

1. THE 253 ASKED AGAIN, each alone with the grammar as the model's tools
   (`tools/logic/live.pl -- tools`), 16 turns where 1.181.0 and 1.183.0
   gave 8: REASON_LIVE_TURNS is a limit and no part of a request, so a
   line's first 8 turns came from `cache/` with no call. Eight lines a
   process, five processes, each over an `--embed` store of its own (the
   first set's lines in one, the second's in four), so a part's answers
   were in its store as its process ended; the stores were made one with
   `import=`. 2 598 turns, 1 390 of them calls and the rest from `cache/`;
   $18.40 at $4 and $20 a million tokens in and out (the processes
   counted $17.60: a first try, its processes stopped and run again,
   spent $0.80, and its replies were kept and replayed). 209 of the 253
   have an IR now.
2. A SAVED IR FIRST: typology_read/4 asks the IR live mode saved for a
   text (reason_live_ir/3) before the grammar. The grammar could spend
   more than 60 000 000 inferences before it failed on such a text, so
   the 34 lines' IRs were never reached; now each of the 2 883 lines
   reads at once. The question costs a language with no saved IR one
   inference a read: each language's bench is 4 896 inferences more than
   1.185.0's (English 17 087 718, 0.03 %). An answer's IR and its source
   agree now: 90 answers whose source said the model's IR were the
   grammar's reading of the line through 1.185.0 (the grammar had come
   to read them), and their Cocolog is the model's IR's now. The change
   goes both ways: `The Holy Spirit is the indweller of the church and
   its members.` is the members' indweller now, where it was "its
   member", and `Top fermentation uses a yeast that ferments at higher
   temperatures than that used for bottom fermentation.` is right now;
   `Litmus paper turns red on contact with an acid.` lost `red` and
   `Bread the pork chops before frying them.` is wrong now. One line has
   no Cocolog now (`In some Islamic nations Tazir crimes are set by
   legislation.`: the model's IR has no form at level 2).
3. ROWS REFUSED GO WITH THEIR FORMS (`live.pl`'s lv_ty_rows_drop/2): a row
   the model gave that makes a read sentence read otherwise is refused,
   and through 1.185.0 the forms the classes made of it stayed in the
   process, so the line read with them and its answer said its IR was
   the grammar's with rows no store kept. The run found it: 8 lines said
   so, and the recount, in a fresh process, read none of them. The rows
   go after their forms now, and the tools say a row was kept only where
   one was. Asked again with the fix, 6 of the 8 have an IR
   ($0.70 of the cost above).
4. The recount: an answer with no IR whose sentence has a saved IR takes
   it, its source `saved`; 32 of the 34 had their source from 1.182.0's
   file given back first (24 the rewrite's, 8 the model's), and 2 have
   `saved`.

2 839 of the 2 883 lines have an IR (1.185.0: 2 596) and 2 568 a Cocolog
made from it (2 336); 44 have none. With the 21 117 read lines, **23 956
of the 24 000 (99.8 %) have an IR and 23 685 (98.7 %) a Cocolog made from
it**: the first set 7 987 of its 8 000 and 7 891 (1.185.0: 7 936 and
7 842), the second 15 969 of its 16 000 and 15 794 (15 777 and 15 611).
The two measures (the grammar alone) are 1.185.0's. The answers are
`lexicon/prose-live.pl`; `--embed KB -s tools/logic/live.pl --
import=lexicon/prose-live.pl` puts them in a store, and a typology_read/3
of each of those lines then answers from the store, with no call.

The IRs are the model's, held to the checks live mode has: four in five
of the sentence's words kept, the words that turn the meaning kept, the
IR written back. They let through IRs that say less or more than the
sentence: of the 211 the five workers made, 62 leave out a word of the
sentence, 78 add one, and 4 leave out a number (`Four times three equals
twelve.` was written back as `Four times equal twelve eggs.`). Many are
paraphrases (`They argued whether or not Adam had a navel.` as three
sentences); a check of the numbers and of the nouns an IR adds is not
done.

**1.187.0: the numbers and the nouns of an IR are the sentence's** (the
owner, 2026-12-04: "Yes, add the check and ask those lines again", my
estimate $1-3). live.pl's lv_ty_ir_kept/5, asked of the model's IR, of
its rewrite's reading and by the `write` tool: the number words of the
text written back (two to a billion, a dozen as twelve, a run of
digits; not `one`, also a pronoun) are the sentence's, none left out
and none added; and each noun of the IR (a noun phrase's head, a noun
before its noun) is a word of the sentence -- its meaning or a form its
rows give, as lv_word_match/2 matches words, or that word and `s`, `es`
or `ses` (`vows`, `busses`), or a part of a meaning of several words
(`Los Angeles`) -- or a general noun (thing, something, way, place,
...). `tools/logic/live.pl -- recheck` holds the saved answers to it
(dry=yes says which fail): 81 of the 2 330 answers with the model's IR
failed, 10 for a number (`Four times three equals twelve.` written back
as `Four times equal twelve eggs.`) and 71 for a noun the sentence has
not, most of them an idiom explained (`Their competitors went under.`
with `water`, `He's smart but he's no Einstein.` with `genius`,
`Take up the slack.` with `rope`).

Asked again, the number lines first, then the lines of 1.186.0's run,
then the older ones, two lines a process in four processes over four
stores, stopped once they had spent $2.60 together: 46 asked, 266 calls,
$3.18 (the four processes' last chunks ran when the stop came). 40 have
an IR that passes the check, among them every number line but one (`He
played baseball in class D for two years.`, `Human females normally
have two X chromosomes.`, `The human genome contains approximately
three billion chemical base pairs.`), and two the grammar reads now that
their wrong IR is gone (`The cub licked the milk from its mother's
breast.` was `The young licked ...`). 6 have none (`In her third
pregnancy a woman is said to be gravida three.`, `Their competitors went
under.`, `They eat more than they should.`, ...). Passing the check is no
proof: `Children six and under will be admitted free.` is now `Six
children will be admitted free.`, and `Four times three equals twelve.`
equal(four times, twelve times) with three times. **35 older answers
fail the check and keep their IR until they are asked** (about $2.50
more at this run's rate).

2 833 of the 2 883 lines have an IR (1.186.0: 2 839) and 2 560 a Cocolog
made from it (2 568): 6 lost their IR, and 2 have an IR now that level 2
has no form for (`There was too much for one person to do.`). With the
21 117 read lines, **23 950 of the 24 000 (99.8 %) have an IR and 23 677
(98.7 %) a Cocolog**: the first set 7 983 of 8 000 and 7 886, the second
15 967 of 16 000 and 15 791. The two measures are 1.186.0's, line for
line, and each language's bench is 1.186.0's to the inference.

**1.188.0: the 35 answers left asked again** (the owner, 2026-12-04:
"Yes, ask the 35 remaining lines", my estimate $2.50). The older
answers 1.187.0's budget did not reach, rechecked and asked the same
way (two lines a process, four processes over four stores, a stop at
$3.50 that did not come): 35 asked, 202 calls, $2.35. 31 have an IR that
passes the check, 4 have none (`It's my go.`, `This will put the patient
under.`, `Ironing gets rid of most wrinkles.`, `He had drunk more than he
could carry.`). The new IRs go both ways again: better where the grammar
reads the line now that the model's IR is gone (`There is a constant hum
of military preparation.`, where it was `noise`) or the IR says the
sentence's own words (`He is two heads taller than his little sister.`
taller by two heads); worse where the model kept the numbers or the
nouns and lost the sense (`He is six feet tall.` is `six tall feet`,
`Whoever is the closer has to turn out the lights and lock up.` locks
the lights). **Every one of the 2 317 answers with the model's IR passes
the check now** (`recheck dry=yes`: 0 fail). Two rows the run kept make
17 Cocologs say back as plain sentences (`Sunrise industries are
high-technology.` said back as `An industry is a high-technology if it is
a sunrise.`), and one line has a Cocolog it had not (`Small type is hard
to read.`).

2 829 of the 2 883 lines have an IR (1.187.0: 2 833) and 2 554 a Cocolog
made from it (2 560). With the 21 117 read lines, **23 946 of the 24 000
(99.8 %) have an IR and 23 671 (98.6 %) a Cocolog**: the first set 7 983
of 8 000 and 7 886 (as at 1.187.0), the second 15 963 of 16 000 and
15 785. No code changed but the version: the measures and the bench are
1.187.0's.

**1.189.0: the not-done list** (the owner, 2026-12-04: "Do the not
done", after 1.188.0's list: the check sees words, not meaning; 54 lines
have no IR; 275 have an IR and no Cocolog). No model was asked. Of the
275, logic_why/2's reasons were spread thin (an infinitive's object 21,
a relative clause's subject that is no constant 15, a quantifier's
object 11, a clause of several atoms 11, ...), so the rules taken are
the ones whose IRs are right:

1. AN INFINITIVE OR A GERUND THAT IS NO VERB'S OBJECT passes its marks
   out as a verb's object did since 1.172.0 and 1.173.0
   (lg_inf_fun_out/7, over lg_marks_out/3): a purpose's, an
   adjective's, a copula's noun phrase's, an object's infinitive passes
   a noun phrase of `every' or `any' (the statement a rule over its
   variable: `Ears open to catch every sound.' to(open(A), catch(A, B))
   :- ear(A), sound(B); `The knife was too dull to be of any use.') and
   a constant's relative clause; a gerund and a noun's infinitive, made a
   constant there and then, the relative clause alone (`He had trouble
   expressing the affection he felt.' past(feel(he, the(affection))) and
   the statement).
2. A CLAUSE OF `THAT' OF SEVERAL ATOMS is the term and(F1, ..., Fn)
   (lg_that_atoms_fun/2): `Men have decreed that their women must be
   pure and virginal.' perfect(decree(a(pl(man)),
   that(and(must(pure(...)), must(virginal(...)))))).
3. ITS NOUN PHRASE OF `EVERY' OR `ANY' is passed out as an infinitive's
   is (lg_that_objs/1; `He insisted that we give him the last cut before
   every deal.'); never `no', whose denial would be the statement's
   (`said that the order caused no trouble'), and never a relative
   clause, whose atom would be said as a fact.
4. A COMMAND OF THE COPULA (typology.pl, the English template's
   imperative rows `be', `do not be', `don't be'): `Be quiet.'
   copula(imperative, pos, pron(2, sg, _), adj([quiet])), Cocolog
   imperative(quiet(you)); `Don't be late for church.'
   is_not(imperative(for(late(you), church))), each read back. It is the
   one line of the 54 the grammar reads now; `tools/logic/live.pl --
   recount' asks the grammar again for an answer with no IR and no saved
   IR. Back from Cocolog a command's atom is a copula of adjectives
   first, then a clause, then any other copula (lg_command_ir/4): with
   the copula's imperative there and no order, imperative(bracket(you,
   ...)) was said `Be bookshelfs' bracket.'.

The cost was found and paid back. The sentence clause and a third test
of the tense at every copula cost a line of the second set its
4 000 000 inferences (`There was footprint evidence that he had been at
the scene of the crime.', 4 258 821 in a process of its own at 1.188.0,
4 259 325 with them); the clause is now two plain clauses whose heads
take a copula alone and whose body asks a table made at load
(`$ty_cbe'/2), and the copula's tense one call by the tense's index
(ty_copula_tense_ok/1): the line costs 4 258 230, and each language's
bench is 1.188.0's to the inference but Spanish's, 384 more.

Most of the 15 relative clauses whose subject is no constant are a
compound noun read as a relative clause (`For years tobacco companies
have contended ...' as `tobacco that companies have', `Force equals
mass times acceleration.'): their IR is wrong, and level 2 still makes
nothing of them. The 4 right ones (`He lived on the thin slops that
food kitchens provided.') wait with them.

Counts. The grammar alone: the first set 7 260 into the IR (1.185.0 to
1.188.0: 7 258) and 7 198 into Cocolog (7 189); the second 14 113
(14 107) and 14 002 (13 989); 0 lost on either, line by line. The
answers, recounted with the old code first (its own recount changes 16
answers' text said back, by what the process has read before them, not
by any code) and then the new: 27 answers changed, every one a gain, 26
a new Cocolog and `Don't be late for church.' an IR and a Cocolog; the
16 said-back texts are kept as committed. 2 830 of the 2 883 lines have
an IR and 2 581 a Cocolog made from it. With the 21 117 read lines,
**23 947 of the 24 000 (99.8 %) have an IR and 23 698 (98.7 %) a
Cocolog**: the first set 7 983 of 8 000 and 7 896, the second 15 964 of
16 000 and 15 802.

Not done: the check still sees words, not meaning (a check of meaning
needs a reader of meaning, a person or a model, for each of the 2 317
model IRs); 53 lines have no IR (idioms: `Where there's a will there's a
way.', `Their competitors went under.'; a comparative with a clause:
`They eat more than they should.'; `both' and `neither' before
adjectives: `Man is both polymorphic and polytypic.'; `Man' with no
article as mankind); 249 lines have an IR and no Cocolog, most of them
an IR that is wrong or a shape of one or two lines (`no' inside a clause
of `that', a quantifier inside a gerund).

**1.190.0: the not-done list, and a reader of meaning** (the owner,
2026-12-04: "Do the not done list", after 1.189.0's list: the check sees
words, not meaning; 53 lines have no IR; 249 have an IR and no Cocolog).
The first item was the large one, and its result moves the counts DOWN:
a reader of meaning finds that nearly half of the IRs of the 2 883 lines
read their sentence wrong.

1. A CHECK OF MEANING (`tools/logic/meaning.pl`): each answer's IR -- the
   one the library reads the line into, the saved IR first -- is sent
   with its sentence, 40 lines a call, and the model names the lines
   whose IR reads the sentence wrong, and why: a word in another role, a
   compound read as something else, a clause read as another kind, a
   negation, a quantifier or a tense added or left out, a sense that does
   not fit, a restatement that says more or less than the sentence. Its
   system text is the rules and lv_ty_shapes/1's list of the IR's shapes.
   Each verdict is a fact of `lexicon/prose-meaning.pl`, keyed by the
   line and the IR's text, so a line read again with another IR is
   checked again and a run goes on where it stopped. **The first check
   refused 1 278 of the 2 830 IRs (45 %)**: the grammar's reading of the
   model's rewrite 717 of 1 373 (52 %), the model's IR 419 of 942 (44 %),
   the grammar's reading alone 78 of 227 (34 %), the grammar's reading
   with the model's rows 63 of 286 (22 %), a saved IR 1 of 2. The
   numbers and nouns check of 1.187.0 and 1.188.0 had passed every one of
   them. What it found, for example: `The twigs hereof are physic.'
   (physic read as an adjective, where it is the noun `medicine'),
   `Tricky Dick.' (a name read as a mass noun), `The dollar is the United
   States unit of currency.' (`United States' left out), `It was a joint
   operation of the navy and air force.' (`force' read as a verb), `Her
   blouse had come undone at the neck.' (a rewrite as `came apart' and a
   copula of its own). Some of its verdicts are stricter than a reader
   would be (`When medical scientists talk about vectors they are usually
   talking about insects.': "the roles are fine; marginal").
2. A REFUSED IR IS NO READING (`reason_live_refused/4`, reason.pl):
   `tools/logic/live.pl`'s recheck takes the verdicts (`meaning=FILE`),
   and an answer whose IR was refused loses it, the IR kept as refused;
   typology_read/4 passes by a reading of the grammar that is a variant
   of one (the grammar's next reading, if any, is the line's), and so do
   the batch's and the tools' grammar (lv_ty_static/3); a model's IR that
   is a variant of a refused one is refused again with the reader's
   reason (lv_ty_ir_kept/5), and an item asked again says what was
   refused and why (lv_ty_refused_note/2). export= and import= carry the
   refusals; reason_live_forget/0 takes them back. A refusal can uncover
   the grammar's next reading of the line, which recount then gives the
   line and which the reader has not seen: so the check, the recheck and
   the recount go round until no reading is new.
3. ASKED AGAIN (`tools/logic/live.pl -- refused none=yes`): a line with
   no IR, refused or never read, is asked again in a batch of 15, with
   what was refused and why. A trial of 30 lines, then four processes
   over four stores with a budget each: 510 lines asked, 68 calls, $5.32;
   236 had an IR before the check. Then the rounds over the whole set:
   the recheck refused 69, 119 (the asked lines' IRs among them), 22, 6,
   5, 3 and 1 of the readings each round had uncovered or been given --
   most of the grammar's later readings are wrong as its first was. The
   last, `A city in which communism and democracy had to live side by
   side.', was taken round alone (4 seconds a round where the set takes
   25 minutes; with the model's rows loaded, as in the set, one of which
   gives `had' a reading `hath'): its nineteenth reading, the relative
   clause with `had to live', passed, after eighteen that read `which' as
   a determiner, `had' as `hath' or `side' as the object of `live'. A
   last round over the whole set refused nothing and changed nothing. In
   all 1 512 IRs of 1 259 lines are refused; of the 510 lines asked again, 148 have an IR
   the reader passed.
4. LEVEL 2: an indefinite subject of a constant's relative clause is an
   individual, as the clause's indefinite object is ('$obj'/4), out of
   the present: `He lived on the thin slops that food kitchens
   provided.' kitchen(a(pl(food(kitchen)))) ... past(provide(...)). Not
   in the present, where the subject is generic (`the facts that an
   investor needs' is no one investor's need), and not of a rule's head
   (`Dogs that cats chased are fast.' would read the dogs as an
   individual). The individual's marks go before the clause's atoms, so
   the English said back names it first. The first set reads 2 lines more
   into Cocolog (7 200), the second none.

COST: the question whether a language has a refused IR is two
inferences a read: each language's bench is 1.189.0's and 3 264 more.
The model: 175 calls, $9.87 -- the checks 97 calls, $4.29; the lines
asked again 68, $5.32; the sample below 10, $0.27. Every reply is in
`cache/`.

Counts. The grammar alone: the first set 7 260 into the IR and 7 200
into Cocolog (1.189.0: 7 260 and 7 198); the second 14 113 and 14 002
(the same); 0 lost on either, line by line (3 and 4 lines say their
atoms in another order). The answers: of the 2 883 lines, 1 787 have an
IR the reader of meaning did not refuse (1.189.0: 2 830, none checked)
and 1 632 a Cocolog level 2 makes of it; 1 096 have no IR. With the
21 117 read lines, **22 904 of the 24 000 (95.4 %) have an IR and 22 749
(94.8 %) a Cocolog** (1.189.0: 23 947 and 23 698): the first set 7 716
of 8 000 and 7 658, the second 15 188 of 16 000 and 15 091. THE 21 117
LINES THE GRAMMAR READS ALONE ARE NOT CHECKED: a sample of 400 of them,
drawn at random, has 34 IRs the reader refuses (8.5 %: `Pump the gas
pedal.' gas read as an adjective, `They heard a live rendition of three
pieces by Schubert.' by Schubert on the hearing), so some 1 800 of them
may be wrong too.

Not done: the 21 117 lines the grammar reads alone are not checked
(about 530 calls, $14; the sample says some 1 800 are wrong); 1 096 of
the 2 883 lines have no IR, 734 of them not asked again in this release
(the budget; about $7.60 to ask at this release's rate, and the rate of
success was 148 of 510); 155 lines have an IR and no Cocolog; and the
reader of meaning is a model whose verdicts no person has checked: a
person's check of a sample would say how often it refuses a right IR
and how often it passes a wrong one.

**1.191.0: the not-done list with a new host, a network that reads
English into the IR, and 156 lines answered in the session** (the owner,
2026-12-05: "Do the not done list use new API sessings", then "write a
nn by tensor_expr library which gets english and returns IR", then
"First finish 8k" and "You are a llm you answer those and finish the
goal").

1. A NEW HOST (library(reasoning/live)): the owner's new endpoint serves
   several models behind an OpenAI and an Anthropic form, at capacity
   much of the time. A call it refuses as busy (408, 429, 5xx) or that
   fails on the way is asked again (REASON_LIVE_RETRIES, 4; the K-th
   try after K times REASON_LIVE_RETRY_WAIT seconds, 30); a reply can
   come as a stream (REASON_LIVE_STREAM=yes), so a call that thinks for
   minutes is not cut at the gateway's 60 seconds; REASON_LIVE_JSON=yes
   asks for one JSON object; the effort goes to the OpenAI form as
   reasoning_effort; a reply the token limit cut before its text is not
   kept in the cache (kept, it would answer every later try of the same
   request with nothing); and where the host says what a call cost, the
   tools report that cost, not a price a token.
2. A SECOND READER OF MEANING (tools/logic/meaning.pl again=VERDICTS,
   prompt=strict): 40 lines of the 1.190.0 reader's verdicts, half it
   refused and half it passed, asked again of three of the new host's
   models, at the most effort and at none, with a prompt of three steps
   (what the IR says, what the sentence says, the same or not). The
   second readers agree with the first on 50 % to 100 % of each part,
   about 80 % in all, and where they differ they differ both ways. No
   verdict is changed by them: two readers that agree on four lines in
   five do not say which of the two is right on the fifth.
3. THE LINES ASKED AGAIN with the new host, eight processes over the 284
   lines of the first set with no IR: the host refused many calls as
   busy or let them time out, a call of the most effort thought for
   50 000 tokens before it answered, and the processes were stopped at
   the owner's word before their stores committed. What they answered
   is not kept; the replies are in `cache/` (392 of them, 16 million
   tokens out, most of them thinking; the host reported a cost on 68 of
   them, $0.10).
4. 156 LINES ANSWERED IN THE SESSION (the owner: "You are a llm you
   answer those and finish the goal"): the coding assistant that works
   on this repository wrote the rows, the IR and the rewrite of each of
   the 284 open lines of the first set itself, as a model's reply would
   be written, and live mode took each through ALL of its checks, by
   the stub (reason_live_stub/3: a reply for the item's text, so no call
   is made): the IR writes back, keeps the sentence's words, logic words
   and numbers, adds no negation, names no noun the sentence does not
   have, and is no variant of a refused IR; a rewrite is read by the
   grammar; a row is new and holds for the read sentences. 156 of the
   284 passed: the IR from the model's form 107, from the grammar's
   reading of the rewrite 35 (ten of them a rewrite alone, `Only
   winners need to apply.` for `Only winners need apply.`), from the
   grammar with the new rows 11, from the grammar alone 3, and 142 of
   them with the Cocolog level 2 makes of the IR. Five of 1.190.0's refusals were withdrawn first,
   each an IR the old reader refused against the IR's own conventions
   (`of(P, H)` is `the H of P`, `let's` is a command to the hearer):
   their lines now have the IR the reader refused, and their verdicts in
   `lexicon/prose-meaning.pl` are overruled(no(Why), Reason), so a recheck
   does not apply them again. **These 156 IRs are
   held to the checks alone: no reader of meaning has checked them**,
   and some keep the sentence's words and shift its meaning a little
   (`So far as it is reasonably practical he should practice
   restraint.` read with `if`; `She used rolling r's as in Spanish.`
   read with `like Spanish`). The 128 lines left are constructions
   the writer or the grammar has no shape for (a comparative with a
   clause after `than` that is not the adverb's, `the more ... the
   more`, a `where` clause, `till`, a subordinate clause inside `and`,
   an adverb before an adjective with an infinitive), a subject the
   sentence does not say before a subordinate clause (`Tripped when he
   stepped backward.`), `has got` (`He's got the fidgets.`), and
   refusals of the old reader that are right.
5. LIVE MODE'S CHECKS, three fixes these answers found: a contraction's
   verb is no word to keep (`wasn't` is `wasn` and `t` once its quote
   is a space, and the writer says `was not`: `He wasn't going to admit
   his mistake.` lost one word in four); `ne'er` is `never` among the
   logic words (`Faint heart ne'er won fair lady.` said back with
   `never` was an added negation); and a row may name any word of the
   sentence, not only one no table has, so a word a table has in
   another class only gets its class (`tailgate`, a noun of noun.txt,
   the verb of `It is dangerous to tailgate another vehicle.`). 18 new
   rows (416 kept).
6. A NETWORK THAT READS ENGLISH INTO THE IR (library(reasoning/neural),
   `neural.pl`; `tools/neural/train.pl`; `test/neural.pl`; lesson
   `tutorials/09-neural.pl`): a transformer over library(tensor_expr),
   an encoder of the sentence's tokens and a decoder that writes the IR
   as a PREFIX SEQUENCE -- a compound its name and arity, a list its
   length, a leaf a(X) -- so it knows at each step how many places are
   open and stops at one complete term. A word is COPIED: each token
   offers up to four candidates (as written, in small letters, the
   lemmas of the endings and of the typology's irregular forms), and the
   decoder points at one as well as it picks a token of its own, so a
   word no training line had is read (`Zed owns a bicycle.`). Trained on
   the grammar's readings of `lexicon/prose-read.tsv` (19 516 pairs, the
   split by a hash of the sentence: 5 % to test, 2.5 % to the dev set),
   d 128, two layers each side, dropout 0.1, 12 000 steps of 32 (56
   minutes on the box's four cores): on the 1 052 test lines it never
   saw, 70.1 % exact and every one a complete term. The rows it ships
   with are `neural.rows` (19 MB), which neural_pretrained/1 reads. It
   is a reader of the grammar's sentences, not yet of the ones the
   grammar does not read: its exact readings are the grammar's, and a
   reading of a line the grammar refuses is a guess to check, as a
   model's IR is.

COST: no change to the grammar, and the measure of each set is
1.190.0's line for line. The calls: the host's, above.

Counts. The grammar alone: the first set 7 260 into the IR and 7 200
into Cocolog, the second 14 113 and 14 002 -- 1.190.0's, line for line.
The answers: of the 2 883 lines, 1 943 have an IR (1.190.0: 1 787) and
1 774 a Cocolog level 2 makes of it (1 632); 940 have no IR. With the
21 117 read lines, **23 060 of the 24 000 (96.1 %) have an IR and 22 891
(95.4 %) a Cocolog**: the first set 7 872 of 8 000 (98.4 %) and 7 800
(97.5 %), the second 15 188 and 15 091 (1.190.0's).

Not done: the 128 lines of the first set with no IR (above); the 812
of the second set; the 156 IRs of this release and the 21 117 lines the
grammar reads alone, not checked by a reader of meaning; 169 lines of
the 2 883 with an IR and no Cocolog; and the network reads only what the
grammar taught it.

THE NEXT GOAL, after both sets: runnable Cocolog -- each sentence's
clauses loaded and its question form asked, yes expected; one name for
one meaning across a text; and a dialogue that takes a statement into
the store, a question to an answer, and `why` to the proof said in
English.

**1.216.0: the first network that reads English and writes Cocolog**
(the owner, 2026-12-07: "then we mush have a generative neural network
that gets english and generates cocolog"; "Add the natural English
column first, then train").

1. THE MODEL, `code.rows' (15.7 MB), library(reasoning/neural)'s
   transformer of the English model's size (d 128, 4 heads, 2 + 2
   layers) in the text(code) kind, trained on corpus/cocolog/clauses.tsv:
   `tools/neural/train.pl -- pairs=corpus/cocolog/clauses.tsv text=code
   lmax=128 tmax=160 name=code out=code.rows steps=9000 batch=16
   eval=3000 test=yes', 83 minutes on four cores (0.55 s a step). 7 375
   pairs fit 128 tokens of English and 160 of sequence (of 8 467); the
   dev set (189 clauses of 100 predicates) and the test set (430 of 204)
   are whole predicates the training never saw.
2. THE MEASURE, clauses of unseen predicates written exactly (=@=, the
   variables by their names): dev 41.3 % at step 3 000, 47.1 % at 6 000,
   47.6 % at 9 000; the test set 42.3 %, and 95.4 % one complete term. By
   tier: the builtins' modes 39 of 48 (81 %), tier 1 33 of 73 (45 %),
   tier 2 110 of 309 (36 %). neural_code_pretrained/1 loads it;
   neural_ir/3 with it reads English into a clause. test/neural.pl holds
   the first 100 test clauses to 35 % exact and 95 % complete (39 % and
   97 % now; the greedy decoder has no chance in it).
3. WHAT IT GETS WRONG: long clauses of deep nesting (a clause with an
   if-then-else inside a conjunction comes apart); a constant of the
   English not copied (`'$compound'(A, B, C, 1)' got A for 1, `'your
   predicate'' a variable, `clay_option' as `clay_opt'); a builtin said in
   words read as another (`J is the element at index G of B, counted from
   1' as element/3, not nth1/3). The training loss falls near 0 while the
   dev measure stays near 47 %: the network over-fits 7 375 pairs.

Not done: the clauses past 128 tokens of English or 160 of sequence
(13 %) and flow's three generated tables are no pairs; a beam or a
constrained decoder (the arity of a known predicate, the names the
English holds); more pairs (the frame English as a second sentence of
each clause, other programs' clauses); a larger model or a longer run.

**1.215.0: the natural English, and the network's kind of text for
Cocolog** (the owner, 2026-12-07: "Add the natural English column first,
then train").

1. THE NATURAL ENGLISH: corpus/cocolog/dataset.tsv's sixth column, each
   predicate as library(reasoning/explain) says it, and
   corpus/cocolog/clauses.tsv, a row a clause (8 467), written by
   tools/logic/natural.pl (4 processes, 25 minutes). 4 015 of 4 018 rows:
   flow's three generated tables pass the explainer's limit.
2. EXPLAIN_MODE/3 (explain.pl): a builtin's line in words, a phrase of
   its own for each mode (+ an input, - an output, ? an input or an
   output, : a goal it calls) and each determinism (det `It succeeds
   exactly once.', semidet `at most once', nondet `can succeed more than
   once', failure `always fails', erroneous `always raises an error').
3. CODE_TEXT/3 (code.pl) writes a clause as the dataset writes it, with a
   space before its full stop after a symbol character: through 1.214.0
   flow_chan_label/2's clause ended `B= ?.', which reads as no clause
   (the dataset check compared texts, and now reads them too).
   roundtrip.pl, natural.pl and the test use it.
4. A KIND OF TEXT FOR CODE in library(reasoning/neural) (text(code), kept
   in the model): tokens that keep a name, a quoted atom and a run of
   symbols whole; each offers the atom or number it spells as its copy,
   two slots a token; a compound is c(N) and its name a leaf, so a
   predicate's name is copied, not learned as a token; a variable is
   '$nr_var'(Name), its name copied from the English; the dev and test
   sets are whole predicates. tools/neural/train.pl takes pairs=,
   text=code, lmax=, tmax=, name=. The English kind is as it was (the
   neural case's 100 test lines: 74 % exact, as before).

**1.214.0: the dataset, each predicate's English and its Cocolog** (the
owner, 2026-12-07: "we should have a dataset which sources are
translated english of each cocolog predicates and destination is cocolog
predicates itself").

1. `corpus/cocolog/dataset.tsv`, 4 018 rows, a row a predicate of a
   tier whose every line came back the same (all of them): its English
   (each clause's sentences, clause after clause), its Cocolog (each
   clause as it came back, `.' after it), its tier, source and predicate.
   The Cocolog names its variables as the English names them
   (code_clause/3), so a reader of the English can copy each name: tier 1
   672 rows, tier 2 2 581, the builtins 765. Ten predicates have a row of
   clauses and a row of modes (length/2, nth0/3, use_module/1, ...: the C
   half answers some modes and the Prolog half the rest).
2. ONE TEXT, SEVERAL CLAUSES: a head named `term' is spelled Atom_term,
   so only a compound's sentence starts `It holds for Term,', and
   code_split/2 cuts a predicate's sentences into its clauses with no
   mark between them; code_sentences/2 cuts the text into its sentences.
   No head of the corpus is named term, and the measure is still 11 757
   of 11 757.
3. `tools/logic/roundtrip.pl -- jobs=4 dataset=OUT' writes it (7
   minutes). test/code.pl reads every 40th row's English back to its
   Cocolog to the letter.

**1.213.0: the round trip, every predicate of cocolog the same** (the
owner, 2026-12-07: "all cocolog predicates should do a roundtrip
cocologh->ir->english->ir->cocolog and input and output should be
identical"; "Use modes for builtins, lexicon frozen, same term is
enough").

1. LIBRARY(REASONING/CODE), code.pl: a clause as sentences of the IR in
   the one frame the frozen grammar writes and reads back to the same IR
   -- `It holds for N1, ... and Nn.', its negation, a rule `... if it
   holds for ...' -- each compound argument a variable of its own and a
   sentence `It holds for Term, V, Name, Args.' after the clause's (a
   list `List_', a partial list `Cons_'), a variable goal `Call_', and
   every atom, number, string and code list a capitalized name that
   spells it back (code_escape/2). A word the lexicon does not know reads
   only as such a name, never first in a sentence, and two goals joined
   by `and' read nothing: so each sentence is read alone. The variables
   skip `I', which reads as the pronoun (`It holds for P and I.' reads
   nothing).
2. THE BUILTINS' MODES in the corpus (tools/logic/defs.pl, tier
   `builtin'): library/flow/modes.pl's lines and tests, the loadable
   modules' portal rows with their argument names, and SWI's manual's
   modes for the 27 control constructs no table has: 826 predicates
   written in C, 802 lines (61 `$' helpers have no line).
3. TWO FAULTS OF 1.212.0's EXTRACTOR: an operator a source declared stood
   for every source after it (tensor_expr.pl's `sqrt' wrote numpy's
   `X is sqrt(T)' as `X is sqrt T'), and a variable the source did not
   name came out `_G76731', a new name each run, as findall/3 copied it.
   Each source's operators are now put back as they stood (`:=' is the
   system's), in defs.pl and roundtrip.pl alike, and the corpus is the
   same file on every run.
4. THE MEASURE goes the code.pl way (tools/logic/roundtrip.pl): 11 757 of
   11 757 lines the same, 4 008 of 4 008 predicates; jobs=4, 7 minutes.
   test/code.pl holds the names, one clause's sentences to the letter,
   each shape of clause and every 50th line of the corpus.

English -> IR and IR -> English are not changed: nothing in typology.pl,
the templates, the lexicon or logic.pl changed in this version, so the two
English sets' measures stand as at 1.211.0 (not run again).

Not done: a compound of no arguments (`f()') makes no IR (no line of the
corpus has one); the 61 `$' helpers have no modes to give; the English is
the frame's, `It holds for ...', not English a reader would write.

**1.212.0: the reverse-engineering goal, its corpus and its measure**
(the owner, 2026-12-07: "first all cocolog predicates should do a
roundtrip cocologh->ir->english->ir->cocolog and input and output should
be identical").

1. THE CORPUS, `corpus/cocolog/defs.pl`: every clause of cocolog's
   predicates written in Prolog, 3 253 predicates in 10 955 clauses, by
   `tools/logic/defs.pl` from a cocolog checkout (3.82.1). A compiled-in
   module's half is read from its .cicili as the binary holds it (each of
   the seven is the binary's string, byte for byte); each clause's text
   reads back to the same clause.
2. THE MEASURE, `tools/logic/roundtrip.pl`: each clause Cocolog -> level
   2 -> English -> IR -> level 2 -> Cocolog, counted the same where it
   comes back a variant of itself; jobs=4 takes about 25 minutes.
3. THE BASELINE: 9 of 10 955 clauses the same, no predicate (STATUS.md,
   THE REVERSE-ENGINEERING GOAL). English -> IR and IR -> English are not
   changed for this goal; nothing in typology.pl, the templates or the
   lexicon changed in this version.

**1.211.0: the last lines of the second set: 16 000 of 16 000 into the IR**
(the owner, 2026-12-06: "Continue till all 16000 have IR, don't give
up").

1. `MORE' AND `LESS' ALONE ARE QUANTIFIER PRONOUNS before the clause's
   end, a comma or a form of `be' (`The architect has a theory that more
   is less.' that(copula(present, pos, qp(more, thing), qp(less,
   thing))), `He asked for more.'), and A QUANTIFIER PRONOUN IS A
   COPULA'S PREDICATE where the clause ends after it (`It is nothing.',
   `Winning is not everything.'; `nothing but a house of cards' keeps its
   grading run). `More beautiful.' and `It made her feel more
   comfortable.' read as before.
2. `GET' AND `STRIKE' TAKE AN OBJECT AND AN ADJECTIVE (`Get it done.',
   `The lightning struck him dead.', `They struck it rich.').
3. A WORD IN -ING IS THE VERB WHOSE OWN FORM IT IS: `hoping' is hope's
   alone, where hop's (`hopping') read `Hoping to win.' as hop with an
   adposition phrase `to win'; the other bases only where no base's own
   form is the word (`beginning').
4. `EVER' BEFORE A VERB (`He ever hopes.', `Ever hoping to strike it
   rich.'): an adposition's word of several (`ever since') is an adverb
   there where the rest of the adposition does not follow.
5. A NOUN'S WORD RIGHT BEFORE `THAN' MAY BE A COMPARATIVE (`steeper', a
   vessel in WordNet: `The road is steeper than the path.'), and `RIGHT
   SMART' IS A GRADING RUN (the template's grade_adverb list, beside
   `far from'), read at every chance, before a comparative's word right
   before `than' too (ty_grade_cmp/2): as WordNet's phrase adverb it was
   read only by the eighteenth chance, after every other reading had
   failed, and `The other side of the hill is right smart steeper than
   the side we are on.' cost 9 691 027 inferences, past the measure's
   limit of 4 000 000; it costs 225 152 now.
6. A GAP IN A COPULA'S ADPOSITION PHRASE (`than the side we are on',
   `The room that the box is in is dark.'), only where a form of `be' and
   the adposition stand at the clause's end. The text is looked at once
   a read, and the clause of ty_gap_place/7 that asks the gap is asserted
   only while a text with a relative clause's or a comparison's word and
   such an end is read (ty_cgap_switch/1): a test of a flag at each
   relative clause tried cost a long line 1 300 inferences, and three
   lines of the second set went past the measure's limit.
7. `BEFORE' AT A CLAUSE'S END IS AN ADVERB (`I had seen it before.', `He
   went before.'); before a noun phrase it stays the adposition. A
   participle after a noun takes no object where its verb is a phrasal
   verb (`With the army marching on before.').
8. `ANYWAY YOU CAN' AND `ANY WAY YOU CAN' ARE PHRASE ADVERBS (`Get it
   done anyway you can.'), and `whatever' alone is a quantifier pronoun
   (`You want whatever.').
9. TWO ANSWERS of the session, with words the grammar writes now:
   `Whatever my fortune may be.' copula(modal(may), pos, of(pron(1, sg,
   _), np(fortune, sg, def, [])), qp(whatever, thing)), written `My
   fortune may be whatever.' (the free relative, a gap as a copula's
   predicate, is not read), and `With the cross of Jesus marching on
   before.' text([phrase(pp(with, of(name('Jesus'), np(cross, sg, def,
   [])))), clause(march_on, prog(present), pos, of(name('Jesus'),
   np(cross, sg, def, [])), none, [adv(before)])]) (no relative clause
   on a possessed head is read or written).

Counts. The grammar alone: the first set 7 331 into the IR and 7 261 into
Cocolog (1.210.0: 7 329 and 7 259), the second 14 286 and 14 165
(1.210.0: 14 272 and 14 153). The answers recounted: 2 891 answers, every
one with an IR and 2 613 with the Cocolog level 2 makes of that IR.
Against 1.210.0 the measure loses no line of either set: the first reads
two lines more (`As I said before.', `Hard dry rolls left over from the
day before.') and two otherwise (`It was stuff I had heard before.'
`before' an adverb now and the gap the object; `The most normal person
I've ever met.' `ever' out of its relative clause, a wrong reading before
and after), the second 14 lines more and a Cocolog more (`Get someone
mad.').

With the answers, counted line by line: the first set 8 000 of 8 000 into
the IR and 7 906 into Cocolog, **the second set 16 000 of 16 000 into the
IR and 15 813 into Cocolog** (1.210.0: 15 994 and 15 809).

The six lines that had no IR at 1.210.0: four the grammar reads now (`The
architect has a theory that more is less.', `Ever hoping to strike it
rich.', `Get it done anyway you can.', `The other side of the hill is
right smart steeper than the side we are on.'), two answered in the
session (item 9). What stays open of the goal is the IR into Cocolog: 94
lines of the first set and 187 of the second have an IR and no Cocolog.

Not done: `Hard dry rolls left over from the day before.' reads as a
clause in the past (rolls left something over), `before' its adverb,
where the participle and `the day before' are a noun phrase's; the writer
writes no adverb before a gerund that has an infinitive (`Ever hoping to
strike it rich.' reads and is not written back), nor a relative clause of
no marker after `than' (written with `that', which does not read back);
no relative clause on a possessed head (`the cross of Jesus marching');
no free relative (`whatever my fortune may be'); level 2 makes no Cocolog
of a quantifier pronoun as a copula's predicate (`more is less', `It is
nothing.').
**1.210.0: minus and plus, the old second person, a typo of WordNet, an
interjection alone, `fair play' and `turn about': the second set 15 994 of
16 000 into the IR** (the owner, 2026-12-06: "Continue till all 16000 have
IR, don't give up").

1. `MINUS' AND `PLUS' ARE ADPOSITIONS, and a number's word is a noun
   before them and before `equals' (`Four plus three equals seven.'
   clause(equal, present, pos, np_pp(np(four, sg, mass, []), pp(plus,
   np(three, sg, mass, []))), np(seven, sg, mass, [])), where the store
   held the model's name('Four plus three')). A phrase word that ends in
   `times' is none before a number's word: with `equals' a number's
   noun's word, `Four times three equals twelve.' read four_times, an
   adverb of how often, and `three equals twelve'.
2. WORDS READ AS OTHER WORDS (ty_read_as/3): `thou' and `thee' as `you',
   `shalt' as `shall' (`Thou shalt not kill.'), and WordNet's typo
   `wasset' as `was set' (`The boat wasset adrift.' clause(set,
   pass(past), pos, np(boat, sg, def, []), oc(adj([adrift])))). The check
   of an answer passes such a word by, so `Thou shalt not make unto thee
   any graven image.' keeps the session's answer, written `You shall not
   make any graven image unto you.'.
3. AN INTERJECTION ALONE, intj(Meaning, none) (`What the devil.', `Alas.'),
   read where a row's words and the end mark are the whole text, written
   so; level 2 the fact intj(M) alone. `what the devil' is a row.
4. `FAIR PLAY' AND `TURN ABOUT' ARE PHRASE NOUNS of the template (no
   WordNet file has them): `Turn about is fair play.' copula(present, pos,
   np(turn_about, sg, mass, []), np(fair_play, sg, mass, [])).
5. THREE ANSWERS of the session: `Four minus three equals one.', the
   graven image, and `He dealt the cards face down.', which reads alone
   but not in the store: a stored row makes `down' a noun, the compound
   noun a reader of meaning refused is the first reading, and the phrase
   adverb's chance is tried only where nothing reads.

COST: rows and two tests where a number's word or a phrase word stands;
the first set reads as 1.209.0 did.

Counts. The grammar alone: the first set 7 329 into the IR and 7 259 into
Cocolog (as at 1.209.0), the second 14 272 and 14 153 (1.209.0: 14 268
and 14 149). The answers recounted: 2 891 answers, 2 885 with an IR and 2 609 with the Cocolog level 2 makes of that IR.

With the answers, counted line by line: the first set 8 000 of 8 000 into
the IR and 7 906 into Cocolog, **the second set 15 994 of 16 000 into the
IR and 15 809 into Cocolog** (1.209.0: 15 988 and 15 803).

Not done: 6 lines of the second set with no IR, of shapes no IR has
yet: `more is less' (a quantifier pronoun as a copula's predicate),
`Ever hoping to strike it rich.', `Get it done anyway
you can.' (`get' with a participle and `you can' alone), `right smart
steeper than the side we are on', `Whatever my fortune may be.' (a free
relative), `marching on before' (a participle after a noun with an adverb
alone).

**1.209.0: the grammar reads 8 more lines of the second set, and 26 more
lines have an IR written in the session: the second set 15 988 of 16 000
into the IR** (the owner, 2026-12-06: "Continue till all 16000 have IR,
don't give up").

1. A QUESTION IN THE PROGRESSIVE: question(clause(V, prog(T), ...)) is read
   and written (`Where is she heading?', `What is she doing?'), the
   progressive asked of a question only where the text holds a form in -ing
   and another word after it (ty_prog_q_ahead//1).
2. `EACH OTHER' AFTER `WE' and `YOU' (`We've known each other for ages.',
   `We ran into each other by pure chance.'): a reciprocal agrees with a
   subject of the first or second person plural (ty_recip_agrees/0).
3. NEW WORDS: the adpositions `unto' and `along with' (`Loyal unto
   death.', `Working along with his father.'; `As a sweetener they offered
   warrants along with the fixed-income securities.' reads with
   pp(along_with, ...) where it read `along' as a stranded adposition),
   the phrase adverbs `face down' and `before then', `bloody' as an adverb
   (`You are bloody right.') and the phrasal verb `firm up'. The adverb row
   of `bloody' hid WordNet's verb of the word (a row of the template hides
   an every_* file's word of the same spelling), and the measure lost
   `Bloody your hands.': the verb is said in the template too.
4. THE SESSION'S ANSWERS, round 2: of the 43 lines of the second set with
   no IR at 1.208.0 the grammar above reads 6 and the session wrote one
   (`Where is she heading.'); the other 36 were shared out in two batches
   to two helpers of the session, with a strict bar of meaning (no other
   person or thing, no lost negation or number), and each answer was read
   again for meaning. 26 are kept, the session's with them: 19 with their
   Cocolog, 7 with an IR alone; one row (`flied', the past of `fly
   out'). Some say the sentence
   more loosely, as the not-done list says: `Get out of my way, boy.' as a
   fragment and a command, `in case that', `very little to do with',
   `Twelve is four times three.'.

COST: the grammar's changes are rows and a test of the words ahead; the
first set reads as 1.208.0 did.

Counts. The grammar alone: the first set 7 329 into the IR and 7 259 into
Cocolog (as at 1.208.0), the second 14 268 and 14 149 (1.208.0: 14 260
and 14 141). The answers recounted: of the 2 891 lines 2 879 have an IR
(1.208.0: 2 848) and 2 603 a Cocolog; 12 have none.

With the answers, counted line by line: the first set 8 000 of 8 000 into
the IR and 7 906 into Cocolog (as at 1.208.0), **the second set 15 988 of
16 000 into the IR (99.9 %) and 15 803 into Cocolog (98.8 %)** (1.208.0:
15 957 and 15 779); together 23 988 of the 24 000 (99.95 %) and 23 709
(98.8 %).

Not done: 12 lines of the second set with no IR. `He dealt the cards face
down.' reads alone, but in the store a row makes `down' a noun, the
compound noun the store refused is the grammar's first reading, and the
phrase adverb's chance is tried only where nothing reads. The other 11 are
of shapes no IR has yet: `more is less' (a quantifier pronoun as a
copula's predicate), `Ever hoping to strike it rich.', `anyway you can',
`Four minus three equals one.', `wasset' (WordNet's typo), `right smart
steeper than the side we are on', `thou' and `thee', `Turn about is fair
play.', `What the devil.', `Whatever my fortune may be.', `marching on
before'.

**1.208.0: the IRs of 640 lines of the second set written in the session:
the second set 15 957 of 16 000 into the IR** (the owner, 2026-12-06:
"Great, now finish 16k to ir second goal").

1. THE SESSION'S ANSWERS: the 683 lines of the second set with no IR were
   shared out in seven batches of about 98, each written by a helper of
   the session with the model's own guide of every IR shape
   (live.pl's system prompt), the read and write probes and the answer
   check of live mode, in a frozen copy of the tree. 640 answers are kept:
   636 lines of the unread file and 4 lines of the read file the grammar
   no longer reads in its limit (`A heavy chap who must have weighed more
   than twenty stone.', `A vast system of production and distribution and
   consumption keep the country going.', `The scientists held off
   announcing their results until they repeated the experiment.', `We went
   out of town together by stage about ten or twelve miles.'), each held
   again to the same check after the merge: 571 with their Cocolog, 69
   with an IR alone. 39 rows of words no table had came with them
   (`Cadillac', `jirga', `parhelion', ...); 476 rows are kept.
2. A REVIEW OF THE ANSWERS: the check is word-based and lets an answer lose
   up to a fifth of the sentence's content words, so each helper's
   paraphrases were read again: two answers that changed the meaning are
   not kept (`His cheerfulness made everyone feel better.' written with
   `us'; `The architect has a theory that more is less.' with `more' and
   `less' as names); some kept ones say the sentence more loosely
   (`Turkish coffee versus hamburgers' written as a list, `all too often'
   as `often', two parts joined by a dash where the sentence had `but' or
   a relative clause).
3. FOUR STORED REFUSALS WITHDRAWN, with the reason
   (overruled(no(Why), Reason) in lexicon/prose-meaning.pl, the
   reason_live_refused/4 fact taken out of the store): two questions
   written without their question mark refused as `question/1 is not a
   shape of the IR' (`What is the meaning of this sentence.' now
   question(copula(present, pos, wh(what), of(...)))), a because-clause
   read as the reason of the main clause, and a possessive read as
   definite, which every IR's possessive is.

COST: no change of the grammar; the six benches read as 1.207.0 did.

Counts. The grammar alone as at 1.207.0: the first set 7 329 into the IR
and 7 259 into Cocolog, the second 14 260 and 14 141. The answers
recounted: of the 2 891 lines (4 new: the read file's lines above) 2 848
have an IR (1.207.0: 2 208 of 2 887) and 2 579 a Cocolog; 43 have none;
the rows changed the Cocolog text of 11 lines, none of their IRs.

With the answers, counted line by line: the first set 8 000 of 8 000 into
the IR and 7 906 into Cocolog (as at 1.207.0), **the second set 15 957 of
16 000 into the IR (99.7 %) and 15 779 into Cocolog (98.6 %)** (1.207.0:
15 317 and 15 209); together 23 957 of the 24 000 (99.8 %) and 23 685
(98.7 %).

Not done: 43 lines of the second set with no IR, of shapes no IR has yet
(a vocative, `What the devil.', a number as a subject with `minus' or
`times', `could be trying', `got X reversed', `thou' and `thee', a typo
(`wasset'), `right smart steeper', `whatever my fortune may be', ...), or
whose shape the writer has no rule for (a question in the progressive,
`each other' after `we', `unto', `firm up', `still' as a verb: the grammar
of 1.209.0).

**1.207.0: every line of the first set has an IR: a question of a
degree, `how much of', questions and infinitives joined by `and', `lock
up', `see' as a chance noun, `have' with a complement made cheaper, and
the IRs of 5 lines written in the session** (the owner, 2026-12-06:
"Finish the goal 8k to ir and don't waste time").

1. A QUESTION OF A DEGREE as a verb's question object: `how' and an
   adjective (`I wonder how tall he is.' clause(wonder, present, pos,
   pron(1, sg, _), q(copula(present, pos, pron(3, sg, m), adj([adv(how,
   tall)]))))).
2. `HOW MUCH OF' A SUBJECT: part(wh(how_much), NP) (`I know how much of
   the money went.').
3. TWO QUESTIONS JOINED BY `AND' as a verb's object: and([q(C1), q(C2)])
   (`I know what is fact and what is fiction.'), read only where the
   words hold `and'.
4. TWO INFINITIVES JOINED BY `AND', the second with no mark: and([inf(V1,
   O1, Js1), inf(V2, O2, Js2)]) (`He has to eat and sleep.', `He had to
   overcome his inertia and get back to work.', `He wanted to die and end
   his troubles.'); `People came to see the candidates and hear the
   speechmaking.' reads so, where it was two clauses with `hear' in the
   present.
5. `LOCK UP' (the template's ty_phrasal(english, lock_up, lock, up, any),
   with an object or none: `He has to lock up.'), and `SEE' as a noun in
   the WordNet noun's chance alone (ty_noun_list(english, chance, [see]):
   `An archiepiscopal see.' phrase(np(see, sg, indef, [archiepiscopal]));
   `to see' elsewhere stays the verb).
6. `HAVE' WITH AN OBJECT AND ITS COMPLEMENT (1.206.0) is tried only where a
   complement's word (an adjective's, an adverb's or a participle's) comes
   after the object's first word with the clause's end, a mark, `to' or an
   adposition after it (ty_have_comp_ahead/2), never before a participle
   (`have made' is the perfect: `Should have made reservations
   beforehand.' reads as at 1.205.0), its adverb one of the predicate list
   alone; and `had' is no word of a passive's complement any more
   (ty_ocp_ahead/2: the participle of `have' made each passive near a
   perfect read a third time). `After fishing for an hour he still had not
   had a bite.' (4 494 760 inferences at 1.206.0) reads in 3 752 958 again;
   on the second set `If I didn't have bad luck I wouldn't have any luck at
   all.' and `There was footprint evidence that he had been at the scene of
   the crime.' read again.
7. THE SESSION'S ANSWERS: the IRs of 5 first-set lines, each checked as the
   model's answers are: `No idea how overweening he would be.', `How much
   of the story is fact and how much fiction is hard to tell.' and `Let it
   be no detraction from his merits to say he is plainspoken.' with an IR,
   `Whoever is the closer has to turn out the lights and lock up.' with its
   Cocolog, and `Every day he had a new alibi for not getting a job.', the
   grammar's own reading (as at 1.205.0) with its Cocolog: the grammar
   reads it in 4 010 634 inferences, past the 4 000 000 of a line.

COST: the six benches read as 1.206.0 did or under 0.25 % more (English
17 628 326, Spanish 29 748 114, Italian 17 509 594, Persian 19 136 178,
French 15 147 034, German 28 371 342). test/typology.pl's
degree_and_joined_infinitives is the check.

Counts. The grammar alone: the first set 7 329 into the IR and 7 259 into
Cocolog (1.206.0: 7 326 and 7 256), 3 new, each with its Cocolog (`After
fishing for an hour he still had not had a bite.', `An archiepiscopal
see.', `He had to overcome his inertia and get back to work.'), 1 read
otherwise (above), none lost; the second set 14 260 and 14 141 (14 257 and
14 139), 3 new (the two lines above, with one Cocolog, and `He wanted to
die and end his troubles.'), 1 read otherwise (`Should have made
reservations beforehand.', above), none lost. The answers recounted: 1
changed (`An archiepiscopal see.', the grammar's now); of the 2 887 lines
(1 new: the alibi line) 2 208 have an IR (1.206.0: 2 202 of 2 886) and
2 009 a Cocolog (2 006); 679 have none; 437 rows are kept.

With the answers, counted line by line: **the first set 8 000 of 8 000
into the IR (100 %) and 7 906 into Cocolog (98.8 %)** (1.206.0: 7 993 and
7 902), the second 15 317 and 15 209 (15 316 and 15 208); together 23 317
of the 24 000 (97.2 %) and 23 115 (96.3 %).

Not done: no line of the first set is without an IR; 94 of them have no
Cocolog. 683 lines of the second set have no IR. `Every day he had a new
alibi for not getting a job.' is read by the grammar only past the limit
of a line, and `Should have made reservations beforehand.' is read with
`beforehand' as the complement of `make'; and the 1.206.0 list but its
items this release reads.

**1.206.0: verbs joined before a subordinate clause, `rather than'
between a copula's predicates, `as' and an adjective, adjectives joined
before an infinitive, `have' with an object and its complement, `one day',
`hereof', and the IRs of 18 lines written in the session** (the owner,
2026-12-06: "Finish the goal 8k to ir and don't waste time").

1. VERBS JOINED BEFORE A SUBORDINATE CLAUSE: sub(K, and([C1, C2]), Cond),
   the second clause's subject `same' (`He huffed and puffed as he made
   his way up the mountain.' sub(as, and([clause(huff, past, pos, pron(3,
   sg, m), none), clause(puff, past, pos, same, none)]), clause(make,
   ...))); level 2 says the subordinate clause of each verb:
   is_as(past(huff(he)), ...). is_as(past(puff(he)), ...).
2. `RATHER THAN' BETWEEN A COPULA'S PREDICATES: rather([P1, P2]) (`The
   chair was a symbol rather than an article.').
3. `AS' AND AN ADJECTIVE AS AN ADJUNCT: pp(as, adj(As)) (`He was regarded
   as unfit for service.', `Treated natives as subhuman.'), one adjective
   at least, not before a second `as' (`as long as', `as well as' read as
   they did).
4. ADJECTIVES JOINED BEFORE AN INFINITIVE (`Either too old or too young
   to work.' ap(either([adv(too, old), adv(too, young)]), inf(work,
   none))), `if' between two adjectives (`Pretty if not actually
   beautiful.' if([pretty, adv(not, adv(actually, beautiful))]), `Changes
   of great if uncertain consequences.'), and the last of a predicate's
   joined adjectives with its adposition phrase (written: `A little less
   posh but every bit as stylish as Lord Peter Wimsey.'); a noun's
   adjectives before it take no adposition phrase. A denied adjective with
   its infinitive after a noun is written (`A mind not gifted to discover
   truth.').
5. `HAVE' WITH AN OBJECT AND ITS COMPLEMENT (the template's complement and
   complement_adjective lists): oc(NP, adj(As)) (`She has the door open.',
   `This problem has me completely stuck.', `He had the shoes made to
   order.'); a place adverb as that complement through the chance of an
   adverb as a predicate, which now asks an object's complement too
   (`Having one's hackles up.' ger(have, oc(..., adj([up])), []), `They
   had the big top up in less than an hour.').
6. `ONE DAY' as a time (time(np(day, sg, one, []))), `each' as a
   quantifier pronoun (qp(each, thing)), `hereof' read as `of it' (it was
   `of this', which reads nothing), and `too many', `too much' or `enough'
   before a noun and `to' with a verb that is a noun too: the infinitive
   (`Too many clouds to see.').
7. NUMBER WORDS: no article shared with another noun (`We had a word or
   two about it.' is no reading now), `on all fours' an adverb, `no ball'
   a noun; no number word and no `no' as a noun before a noun.
8. THE ANSWER CHECK: a text that says `whether' keeps an `if' of the
   sentence (the writer writes a yes or no question after a verb with
   `whether'), and a word the grammar reads as other words (`hereof') is
   no word to keep.
9. THE SESSION'S ANSWERS: the IRs of 18 lines no chance reads, each
   checked as the model's answers are: on the first set `Most insects are
   metamorphic as witness the stages as a butterfly develops from a
   caterpillar.', `No eggs left and no money to buy any.', `A mind not
   gifted to discover truth but tenacious to hold it.', `Certified as
   unfit for army service.', `For thousands of years the chair was an
   appanage of state and dignity rather than an article of ordinary use.',
   `A signal too loud to be erasable in a single pass through the erase
   head.', `These terms were used with a vagueness that suggested little
   or no thought about what each might convey.', `Lived in heroic if
   something distressful isolation.', `A little less posh but every bit as
   stylish as Lord Peter Wimsey.', `One day when I was at a suitable
   jumping-off place I decided to see if I could find him.', `Quaint
   streets of New Orleans, that most foreign of American cities.', `Do as
   you see fit to.', `Among Biblical critics a tralatitious interpretation
   is one received by expositor from expositor.', and four lines of the
   read file the grammar alone no longer reads in its limit (`Stunned
   scientists found not one but at least three viruses.', `Counter
   conditioning lies behind many of the procedures used in behavior
   therapy.', `The setting sun showed the outlined figure of a man
   standing on the hill.', `The court found divestiture to be necessary in
   preventing a monopoly.'); on the second set `Under Islamic law there is
   no separation of church and state.'.

COST: the six benches read under 1.1 % more inferences (English
17 628 326, +0.79 %; Spanish 29 731 218, +0.89 %; Italian 17 509 594,
+0.82 %; Persian 19 132 338, +0.54 %; French 15 147 034, +1.06 %; German
28 304 538, +0.60 %): the clauses of `as' and an adjective, of joined
infinitives' adjectives and of `have' with a complement are asked where
their words stand. Two lines of the first set pass the 4 000 000
inferences of a line and are lost: `After fishing for an hour he still had
not had a bite.' (4 494 760) and `Every day he had a new alibi for not
getting a job.' (6 614 447), each a `have' the complement's reading is
tried for; and on the second set `If I didn't have bad luck I wouldn't have
any luck at all.' and `There was footprint evidence that he had been at
the scene of the crime.'. test/typology.pl's joined_and_rather and
have_and_if, test/logic.pl's joined_sub_at_level2 and test/live.pl's
kept_words are the checks.

Counts. The grammar alone: the first set 7 326 into the IR and 7 256 into
Cocolog (1.205.0: 7 322 and 7 254): 7 new IRs, 5 of them with a Cocolog
(`He huffed and puffed as he made his way up the mountain.', `Having
one's hackles or dander up.', `This problem has me completely stuck.',
`For my wedding I had my mother's wedding dress altered to fit me.', `All
this duncical nonsense has my brains metagrobolized.'; `Either too
unsophisticated or too honest to promise more than he could deliver.'
and `Pretty if not actually beautiful.' with no Cocolog); 3 lost (the two
lines above and `The court found divestiture to be necessary in
preventing a monopoly.', answered in the session); 4 read otherwise (`He
had the shoes made to order.' and two other `have' lines now with their
complement, `Behavior that branded him as common.' pp(as, adj([common]))
where `common' was a noun); `If my partner has a spade stopper I can bid
no trump.' keeps its IR and loses the Cocolog a noun reading of `no' gave
(nn(no, trump)), and `The emperor's tomb had his image carved in stone.'
gains one. The second set 14 257 and 14 139 (14 255 and 14 139): 9 new, 5
with a Cocolog (`They had the big top up in less than an hour.', `When he
died he left much unfinished work behind.', `The car did not have proper
restraints fitted.', ...); 7 lost, 2 past the limit (above) and 5 wrong
readings the number words' guard takes away (`We had a word or two about
it.', `Terrestrial carnivores have four or five clawed digits on each
limb.', `In that no man's land between negotiation and aggression.', ...);
6 read otherwise, `on all fours', `a no ball', `He has the lesson pat.' and
`He had his picture taken ...' better, `Add water as needed.' (pp(as,
adj([needed])) where it was adv(as_needed)) and `Should have made
reservations beforehand.' (`have' with a complement, where it was the
perfect of `make') worse. The answers recounted (tools/logic/live.pl
recount): 17 changed; of the 2 886 lines (3 new, read at 1.180.0 and past
the limit since) 2 202 have an IR (1.205.0: 2 178 of 2 883) and 2 006 a
Cocolog (1 993); 684 have none; 437 rows are kept (the noun row of
`physic' with the stored adjective's, which `The twigs hereof are
physic.' reads now).

With the answers, counted line by line: **the first set 7 993 of 8 000
into the IR (99.9 %) and 7 902 into Cocolog (98.8 %)** (1.205.0: 7 976 and
7 895), the second 15 316 and 15 208 (15 313 and 15 208); together 23 309
of the 24 000 (97.1 %) and 23 110 (96.3 %).

Not done: 7 lines of the first set with no IR, 684 of the second:
`An archiepiscopal see.' (a noun row of `see' reads `to see' as a noun
elsewhere), `No idea how overweening he would be.' and `How much of the
story is fact and how much fiction is hard to tell.' (no question of a
degree or of `how much'), `Whoever is the closer has to turn out the lights
and lock up.' (no `whoever', no infinitives joined, `lock up' with no
object), `Let it be no detraction from his merits to say he is
plainspoken.' (the grammar's reading is refused by the stored checks: `it'
stands for `to say ...'), and the two lines past the limit (above); `Add
water as needed.' and `Should have made reservations beforehand.' (above);
and the 1.205.0 list but its items this release reads.

**1.205.0: `on her own' and its kin, `eat' with an adjective of its
food, `most', `whatever' and `one hell of a' before a noun, an adjective
and its infinitive after a noun, a question after `of' or `about', `say'
before a question, a number's word and `no' as a noun alone, noun phrases
joined by `but' written, and the IRs of 3 first-set lines written in the
session**
(the owner, 2026-12-06: "Finish the goal 8k to ir and don't waste time").

1. `ON HER OWN' AND ITS KIN (WordNet's `on one's own' with each
   possessive: on_my_own, on_your_own, on_his_own, on_her_own, on_its_own,
   on_our_own, on_their_own) join the template's phrase adverbs: `She'll do
   okay on her own.' clause(do, future, pos, pron(3, sg, f), none,
   [adv(okay), adv(on_her_own)]); `She stood on her own feet.' reads as it
   did.
2. `EAT' WITH AN ADJECTIVE OF ITS FOOD: `eat' joins the verbs of a
   complement and the verbs whose complement is an adjective alone, so its
   passive takes the adjective as the patient's (`In Japan most fish is
   eaten raw.' clause(eat, pass(present), pos, np(fish, sg, most, []),
   oc(adj([raw])), [pp(in, name('Japan'))]), level 2 eat(someone,
   a(most(fish)), raw(...))), and its active the object's (`They ate the
   fish raw.', which was a compound noun `fish raw').
3. ARTICLES: `most' before a singular (`Most water is clean.' np(water,
   sg, most, []), which was water graded `most clean'), `whatever' before a
   noun of any number (`Give me whatever peaches you don't want.'), and
   `one hell of a' before a singular (`He is one hell of a jumper.'
   np(jumper, sg, one_hell_of_a, [])).
4. AN ADJECTIVE AND ITS INFINITIVE AFTER A NOUN (a new clause of
   ty_np_aps//4, asked where an adjective's or an adverb's word follows the
   noun): np(mind, sg, indef, [ap(tenacious, inf(hold, pron(3, sg, n)))])
   for `a mind tenacious to hold it', `A young man sure to get ahead.',
   `wide friendly eyes so eager to believe appearances'; `a man eager to
   help' was `eager' with the adposition phrase `to help'. `gifted' joins
   the adjectives of an infinitive. The IR's mapping now goes into a noun
   phrase's adjectives (ty_ir_map/3), so the infinitive's IR is inf/2 there
   as in a copula's.
5. A QUESTION AFTER `OF' OR `ABOUT' (ty_pp_part//4, asked where a
   question word comes next; `of' before a question word now opens a
   noun's adposition phrase as before a pronoun): `Only indistinct notions
   of what to do.' phrase(np_pp(np(notion, pl, indef, [only, indistinct]),
   pp(of, q(clause(do, infinitive, pos, pron(3, sg, zero), wh(what),
   []))))), `Heedful of what they were doing.', `Breathless at thought of
   what I had done.', `They argued about how it began.'.
6. `SAY' joins the verbs of a question object: `Say what comes uppermost.'
   clause(say, imperative, pos, pron(2, sg, _), q(clause(come, present,
   pos, wh(what), none, [adv(uppermost)]))).
7. A NUMBER'S WORD AS A NOUN ALONE (the template's noun rows of `two' to
   `twelve' and `twenty' to `fifty', as the import's row of `ten'): read
   only where no noun's, adjective's or adverb's word comes after it, and
   never as a noun before a noun (ty_number_noun_ok//2, ty_number_noun/1):
   `The binary number system has two as its base.', `to retire at fifty',
   `Left the house at three in the morning for inexplicable reasons.',
   `Chose the better of the two.', `A five-pound beef heart will serve
   six.'; `Tee two pipes.', `two actors of the contemporary stage' and
   `three quarters of the Earth' keep the article. The guard also takes
   `ten' out of a noun before a noun: `groundwork that was done ten years
   ago' is meas(ago, np(year, pl, ten, [])) (it was a noun `done ten
   years').
8. NOUN PHRASES JOINED BY `BUT', written only (ty_coord_np_slot/3):
   phrase(but([np(dog, sg, indef, []), np(cat, sg, indef, [])])) is `A dog
   but a cat.'; reading takes no `but' between noun phrases.
9. `NO' AS A NOUN (the template's noun row of `no', plural `noes'), read
   only before a copula's word: `His no was loud and clear.' copula(past,
   pos, of(pron(3, sg, m), np(no, sg, def, [])), adj([loud, clear])); `She
   is no more.' and `no eggs' keep the article.
10. THE SESSION'S ANSWERS: `She quit her job cold turkey.' clause(quit,
   past, pos, pron(3, sg, f), of(pron(3, sg, f), np(job, sg, def, [])),
   [adv(cold_turkey)]), `There I was back on the hook.' copula(past, pos,
   pron(1, sg, _), adj([ap(adv(there, back), pp(on, np(hook, sg, def,
   []))]))) and `Now my sworn friend and then mine enemy.', each with its
   Cocolog. A fourth, `A mind not gifted to discover truth but tenacious to
   hold it.', is not kept: the writer had no rule for an adjective graded
   by `not' with its infinitive after a noun (1.206.0 has one).
11. templates/english-nouns.pl is written again by typology_import(english):
   the template's row of `twenty' takes the place of the import's.
   test/logic.pl asks its relation with a number word of `He is one devil
   of a jumper.', as `one hell of a' is an article now.

COST: the six benches read about 1 % more inferences (English 17 490 582,
+0.93 %; Spanish 29 468 754, +1.06 %; Italian 17 367 210, +0.95 %; Persian
19 030 050, +0.65 %; French 14 988 634, +1.32 %; German 28 136 286,
+0.67 %): the new clause of a noun's adjective and infinitive, the
question after `of' and the number words' guard are asked at each noun
phrase. Three lines pass the 4 000 000 inferences of a line and are lost:
`Stunned scientists found not one but at least three viruses.' (the
number words' rows, 3.5 to 5.4 million), `Under Islamic law there is no
separation of church and state.' (the row of `no', 3.6 to 6.1 million)
and `The setting sun showed the outlined figure of a man standing on the
hill.' (4 000 000 to 4 067 349). test/typology.pl's own_and_numbers is the
check.

Counts. The grammar alone: the first set 7 322 into the IR and 7 254 into
Cocolog (1.204.0: 7 308 and 7 245): 15 new IRs, 9 of them with a Cocolog;
`Stunned scientists found not one but at least three viruses.' lost
(above); `He is one hell of a jumper.' and `Stewed in its petty
provincialism ...' read otherwise; `We are prepared today because of
groundwork that was done ten years ago.' read better (meas(ago, np(year,
pl, ten, [])), where `done ten years' was a noun). The second set 14 255
and 14 139 (14 245 and 14 132): 13 new, 3 lost (a wrong reading of `A
heavy chap who must have weighed more than twenty stone.', and the two
lines past the limit above), 4 read otherwise -- `A coiled snake ready to
strike.' and `In his middle thirties.' better, `The umpire called it a no
ball.' (np(ball, sg, indef, [n(no)]) where it was no_ball) and `He got
down on all fours to play with his grandson.' (pp(on, np(four, pl, all,
[])) where it was on_all_fours) worse. The answers recounted
(tools/logic/live.pl recount): 22 changed, each from no IR to an IR -- the
3 session answers and 19 lines the grammar reads now, 13 of them with a
Cocolog; of the 2 883 lines 2 178 have an IR (1.204.0: 2 157) and 1 993 a
Cocolog (1 979); 705 have none; 436 rows are kept.

With the answers, counted line by line from 1.205.0 (a stored answer as
recounted, any other line as the grammar alone reads it; the count of
earlier releases took every line the grammar read at 1.180.0 as still
read, and at 1.204.0 says 7 966 and 7 888 where this count says 7 965 and
7 887): **the first set 7 976 of 8 000 into the IR (99.7 %) and 7 895
into Cocolog (98.7 %)**, the second 15 313 and 15 208 (1.204.0: 15 306
and 15 205); together 23 289 of the 24 000 (97.0 %) and 23 103 (96.3 %).

Not done: 24 lines of the first set with no IR, 687 of the second; the
three lines past the inference limit (above); `Counter conditioning lies
behind many of the procedures used in behavior therapy.', read at 1.180.0
and past the limit since (4 186 884); two wrong readings of a number's
noun, `We had a word or two about it.' (or([np(word, ...), np(two, sg,
indef, [])])) and the grammar alone's `It was going to take in the region
of two or three months to finish the job.' (the recount, with the stored
rows, reads two_or_three); `a no ball' and `on all fours' (above); `Give
me whatever peaches you don't want.' and `Only indistinct notions of what
to do.' have no Cocolog (level 2 has no `whatever' and no question after
a noun); and the 1.204.0 list but its items this release reads (`His no
was loud and clear.').

**1.204.0: `other than' as an adposition, `cold turkey' as a phrase
adverb, a phrase adverb's words first, `out' and `tenacious' before an
infinitive, and the IRs of 9 first-set lines written in the session**
(the owner, 2026-12-06: "Finish the goal 8k to ir and don't waste time").

1. `OTHER THAN' (the template's ty_adposition(english, other_than,
   [other, than])): `There is no way out other than the fire escape.'
   exist(present, pos, np_pp(np(way_out, sg, no, []), pp(other_than,
   np(escape, sg, def, [n(fire)])))), `Nothing other than money matters.'.
2. `COLD TURKEY' joins the template's list of phrase adverbs WordNet has
   none of: `He stopped cold turkey.' clause(stop, past, pos, pron(3, sg,
   m), none, [adv(cold_turkey)]).
3. A PHRASE ADVERB'S WORDS FIRST (ty_cfront_pw_chance/7, a chance after
   the front adverb's in ty_read_one_words/7): two to four words, the last
   with its comma or not, that are a word of the phrase word's lists, read
   with their rows as one adverb (`Of course, he was late.' copula(past,
   pos, pron(3, sg, m), adj([adv(of_course, late)])), written back `He was
   of course late.'; `To be sure, he is no Einstein.' with the row of
   `einstein'). The phrase word's chance reads a run of words only where
   nothing else reads, and the front adverb's chance comes before it, so
   it never saw such a run.
4. `OUT' AND `TENACIOUS' join the adjectives an infinitive may follow:
   `He is out to win.' copula(present, pos, pron(3, sg, m), adj([ap(out,
   inf(win, none))])), `He was tenacious to hold it.'.
5. THE SESSION'S ANSWERS: the IRs of 9 first-set lines that no chance
   reads, each checked as the model's answers are (written back, its
   content words and its words that turn the meaning kept; a Cocolog made
   from it where level 2 has one): `They are further along in their
   research than we expected.', `So many head of cattle.', `He did with the
   book still unended.', `They live two doors up the street from us.',
   `Socks worn wrong side out.', `The spinning wheel was as symbolic of
   colonical Massachusetts as the codfish.', `In Hindu folklore Rama is the
   epitome of chivalry and courage and obedience to sacred law.', `The bull
   was worth good money in servicing fees.', and `To be sure, he is no
   Einstein.' with a noun row of `einstein'. A tenth, `His no was
   loud and clear.', had a noun row of `no', which the recount read into
   `She is no more.' as well; that answer is not kept.

COST: the six benches read as 1.203.0 did (English 17 329 350, Spanish
29 159 594, Italian 17 203 538, Persian 18 907 218, French 14 793 114,
German 27 949 474). test/typology.pl's other_than_and_cold_turkey is the
check.

Counts. The grammar alone: the first set 7 308 into the IR and 7 245 into
Cocolog (1.203.0: 7 307 and 7 244; `There is no way out other than the
fire escape.' new), the second 14 245 and 14 132 (the same totals: `Above
all, you must be independent.' new with its Cocolog; the wrong reading of
`Every year, hundreds of people jump off the Golden Gate bridge.' lost;
`At long last the winter was over.' keeps its IR and loses its Cocolog,
as its Cocolog's text now reads back otherwise). The answers recounted (tools/logic/live.pl recount): 12 changed, each from
no IR to an IR with its Cocolog -- on the first set the 9 session
answers, `Out to win every event.' (the grammar with the stored rows) and
`There is no way out other than the fire escape.', on the second `Above
all, you must be independent.'; of the 2 883 lines 2 157 have an IR
(1.203.0: 2 145) and 1 979 a Cocolog (1 967); 726 have none; 436 rows are
kept. With the answers, **the first set 7 966 of 8 000 into the IR
(99.6 %) and 7 888 into Cocolog (98.6 %)** (1.203.0: 7 955 and 7 877),
the second 15 308 and 15 208 (15 307 and 15 207); together 23 274 of the
24 000 (97.0 %) and 23 096 (96.2 %).

Not done: 34 lines of the first set with no IR, 692 of the second; `His no was loud and clear.' (a noun of `no'
after a possessive, read nowhere else); `She quit her job cold turkey.'
and `To be sure, he is no Einstein.' are no readings of the grammar alone
(the first an adverb after an object, the second a name of no row);
`At long last the winter was over.' (above); and the 1.203.0 list.

**1.203.0: `up', `past' and `round' as late adpositions, WordNet's
phrase nouns, an animal's noun of one form as a mass noun, and a noun of
no article back from level 2** (the owner, 2026-12-06: "Next typology
tasks").

1. THE CHANCE OF A LATE ADPOSITION (ty_ladp_chance/3, the last chance of
   ty_read_one_words/7; the template's new row
   ty_adjective_list(english, late_adposition, [up, past, round])): where
   the words read nothing else, an adverb's word of the list is an
   adposition of its own meaning, and the reading is kept only where it
   holds the adposition phrase (ty_ladp_used/2): `The haul up the hill
   went very slowly.' clause(go, past, pos, np_pp(np(haul, sg, def, []),
   pp(up, np(hill, sg, def, []))), none, [adv(very), adv(slowly)]), `He
   lives high up the river.', `The shot buzzed past his ear.', `She placed
   her arms round him.'; `the past week', `He came round.' and `They drove
   past.' read as they did. Not after the text's first word (`Dummy up the
   books.' is a command of dummy_up), a noun of measure (`two doors up the
   street'), or a verb's word with a phrasal row of the adposition's word
   where no article stands before it (`put up the circus'; but `The pull
   up the hill'); and not before a word in -ing (the first cut read `he
   ended up losing money' with `losing' as money's adjective). The rows
   are made around the read alone (ty_ladp_rows/3): a row of `up' read
   everywhere doubled the inferences of `The unknown word turned up over
   and over again in the text.' and read phrasal verbs wrong (1.201.0).
   The writer writes such an IR with the same rows (ty_ir_ladp/3), and
   typology_meaning(L, adposition, M) answers for the list's words, which
   level 2 asks: past(past(walk(he), the(house))), past(round(place(she,
   of(pl(arm), she)), he)).
2. WORDNET'S PHRASE NOUNS (lexicon/phrase_noun.txt, 4 210 nouns, which
   `lexicon/build.pl -- --every` writes with the `every_*` files: every
   lemma of index.noun of two to four words, each of letters a to z, that
   no reading of its words makes -- one of them a word of the grammar, or
   a word that is no lemma of index.noun or index.adj -- not one whose
   first word is an article or whose last word is an adposition's, nor
   one the data files never write in small letters, a name: the first
   list held 14 643, las_vegas among them, and level 2 wrote `The money
   vanished in Las Vegas.' back as `... in las vegas.'; the template's
   new row ty_noun_list(english, phrase_noun, phrase_noun)):
   the phrase word's chance (1.152.0) reads a run of their words as one
   noun where the words read nothing else (ty_pw_lists/2, ty_pw_row/3):
   `It was hell on earth.' copula(past, pos, pron(3, sg, n),
   np(hell_on_earth, sg, mass, [])), `There is no way out.', `The
   disappointments of the here and now.', `You'd have to go to the back of
   beyond to find one of those.', `It was the waking up he hated most.',
   `Carcinoma in situ.'. typology_phrase_word/3 answers noun for them.
3. AN ANIMAL'S NOUN WHOSE PLURAL IS ITS OWN WORD AS A MASS NOUN (`fish',
   `deer', the meat; ty_mass_ok/3 and ty_massa_ahead/2 in the chance of a
   bare noun): `Fish is eaten.', `Fish usually goes with white wine.'
   clause(go, present, pos, np(fish, sg, mass, []), none, [adv(usually),
   pp(with, np(wine, sg, mass, [white]))]); the plain passes keep the
   plural, `He caught fish.', `Fish swim.', `Sheep graze.'. The writer
   tries that chance for such a noun too (ty_ir_massa/2): `Fish is good.'
   is written back from its IR.
4. LEVEL 2: a predicate noun with no article is tried after the article's
   (a new lg_unary_shape/4 clause), so hell_on_earth(it) is `It is hell
   on earth.' where `It is a hell on earth.' does not read back as it (it
   was `Hell_on_earth holds for it.'); and a phrase noun is a noun of a
   term (lg_np_of_term/5 asks typology_phrase_word/3).

COST: the six benches read 5 616 inferences more in English (17 329 350,
+0.03 %), 672 more in French (14 793 114) and 5 618 more in German
(27 949 474), the others the same (Spanish 29 159 594, Italian
17 203 538, Persian 18 907 218): each written IR asks whether it holds a
late adposition, and the phrase word's chance asks one list more.
test/typology.pl's late_adpositions_and_phrase_nouns and test/logic.pl's
late_adpositions_at_level2 are the checks; templates/template.pl is
written again by typology_import(template) (the two list kinds' text).

Counts. The grammar alone: the first set 7 307 into the IR and 7 244 into
Cocolog (1.202.0: 7 298 and 7 235), the second 14 245 and 14 132 (14 200
and 14 087). Line by line: on the first set 9 new IRs, all with Cocolog
(`A skunk's aposematic coloration.', `An avid sports fan.', `An eerie
feeling of deja vu.', `An off year for tennis.', `Angina pectoris can
cause referred pain in the left shoulder.', `He taught his children to
keep strictly to the straight and narrow.', `Spectators were not allowed
past the bar.', `Successful negotiation is the meat and potatoes of
arbitration.', `The disappointments of the here and now.'), on the second
45, all with Cocolog; none lost and none read otherwise on either set. One
new reading is wrong: `He requested time off to attend his grandmother's
funeral.' reads `time off' as the subject of `attend' (the object and its
infinitive of `They requested him to attend.'). The answers recounted (tools/logic/live.pl
recount): 19 changed, 18 of them lines the grammar reads now with a
Cocolog (on the first set `The disappointments of the here and now.', on
the second `It was hell on earth.', `He lives high up the river.', `The
shot buzzed past his ear.', `Fish usually goes with white wine.', `You'd
have to go to the back of beyond to find one of those.' and 11 more), and
`Southern Tunisia is mostly desert.' keeps the model's IR and is written
back as itself (it was `Desert holds for southern(tunisia) mostly.'); no
session answers; of the 2 883 lines 2 145 have an IR (1.202.0: 2 127)
and 1 967 a Cocolog (1 949); 738 have none; 435 rows are kept. With the
answers, **the first set 7 955 of 8 000 into the IR (99.4 %) and 7 877
into Cocolog (98.5 %)** (1.202.0: 7 954 and 7 876), the second 15 307 and
15 207 (15 290 and 15 190); together 23 262 of the 24 000 (96.9 %) and
23 084 (96.2 %).

Not done: 45 lines of the first set with no IR, 693 of the second;
`time off' read as the subject of the infinitive after `requested' (above);
verbs joined before a subordinate clause (`He huffed and puffed as he made
his way up the mountain.': neither the reader, the writer nor level 2 has
and([...]) under sub/3); `as' before a clause after a command (`Do as you
see fit to.'; `Do it as I say.' reads); a phrase noun before `'s' (`The
disappointments of the here and now.' is written back by level 2 as `The
here and now's disappointments.', which reads nothing, so its back text is
the general sentence); `up' after a verb of a phrasal row of `up' with no
article before it (`He lives up the river.' reads live_up); and the
1.202.0 list but its items this release reads (`the here and now', a noun
of the class same as a mass noun).

**1.202.0: a grading run of two words before an adjective (`more than',
`less than', `far from', `anything but'), SemCor's ranks for a word of
two classes, two phrase adverbs WordNet has none of, a graded adjective of
a question after `it' at level 2, and 2 lines of the first set answered in
the session** (the owner, 2026-12-06: "Next typology tasks").

1. A GRADING RUN (ty_grade_join/7, the template's new row
   ty_adjective_list(english, grade_adverb, [more_than, less_than,
   far_from, anything_but])): the two words before an adjective's word are
   one adverb that grades it, joined for every chance of the read
   (ty_read_one/4), the words read as written where the joined words read
   nothing: `It was more than dubitable.' copula(past, pos, pron(3, sg,
   n), adj([adv(more_than, dubitable)])) (it read none), `The room was far
   from clean.' adj([adv(far_from, clean)]) (it was ap(far, pp(from,
   np(clean, sg, mass, [])))), `A far from peaceful Christmas.', `Hot
   summer pavements are anything but kind to the feet.'. The first cut
   joined the run in the chance of a word said twice alone, and `It was
   more than dubitable whether the friend was as influential as she
   thought.' read none: the clause after `it' is read by a later chance
   (ty_itinf_chance/2), which read the words unjoined. An adposition's
   word is no phrase word's last (ty_pw_words_ok/2), so `more than an
   echo of Rousseau' and `far from home' read as they did.
2. SEMCOR'S RANKS FOR A WORD OF TWO CLASSES (ty_grade_adj/3, the new list
   kind rank: ty_adjective_list(english, rank, known_adj) and
   ty_noun_list(english, rank, known_noun), lexicon/known_adj.txt and
   known_noun.txt in their order, read at the first ask, ty_lex_rank/3):
   after `than' or `from' the adjective's word is one no noun's row has,
   or one SemCor ranks higher as an adjective than as a noun: `clean' (an
   adjective of rank 362, a noun of 6 156), `tidy' (no noun of SemCor's),
   `dead'; `home' (a noun of rank 77, an adjective of 609) stays the noun
   of `far from home'. After `but' any adjective's word (`kind', a noun of
   rank 70).
3. TWO PHRASE ADVERBS WORDNET HAS NONE OF (the template's list):
   `straight out' (`Told me straight out.' clause(tell, past, pos,
   pron(3, sg, zero), pron(1, sg, _), [adv(straight_out)])) and `wrong
   side out' (`He wore his socks wrong side out.').
4. LEVEL 2: a grading run grades as an adverb does (lg_grade_adverb/1):
   past(far_from(tidy(the(room)))), past(more_than(happy(he,
   to(help(he))))); and a graded adjective of a question after `it' is the
   grade round the adjective said of the question's term, and back (a new
   lg_ap_atoms/4 clause and lg_ir_adjunct/3 clause):
   past(more_than(dubitable(whether(past(influential(the(friend))))))) is
   `It was more than dubitable whether the friend was influential.';
   `It was very doubtful whether ...' had no way back.
5. 2 LINES OF THE FIRST SET ANSWERED IN THE SESSION: `Right a wrongs done
   to the victims of the Holocaust.' by its rewrite `Redress the wrongs
   done to the victims of the Holocaust.', with a Cocolog; `The sums of
   the distances from the foci to any point on an ellipse is constant.'
   an IR with `foci' a plural, which the store's row reads as a singular
   (a reader of meaning refused that reading), no Cocolog. No reader of
   meaning has checked them. Live mode's checks refused the session's
   other answers: 13 rewrites that leave out a word of their line, `hell'
   (`He is an extraordinary jumper.'), `head' (`So many cattle.'), `cold'
   and `turkey' (`She quit her job abruptly.'), `here' and `now' (`The
   disappointments of the present.'), `no' (`His refusal was loud and
   clear.') among them; 2 rewrites the grammar does not read; an IR
   written back without `own' (`She'll do okay on her own.'); and 2 IRs
   with a noun no noun row has (`see', `no'), which a row cannot give
   where a table has the word as another class.

COST: the six benches read 13 056 inferences more in English (17 323 734,
+0.08 %) and 6 528 more in each other language (Spanish 29 159 594,
Italian 17 203 538, Persian 18 907 218, French 14 792 442, German
27 943 856): each read asks whether a run's last word is in the words
('$ty_gradey'/2) before any chance. `The setting sun showed the outlined
figure of a man standing on the hill.' still reads within the measure's
4 000 000. test/typology.pl's grading_runs and test/logic.pl's
grading_runs_at_level2 are the checks; templates/template.pl is written
again by typology_import(template) (the two list kinds' text).

Counts. The grammar alone: the first set 7 298 into the IR and 7 235 into
Cocolog (1.201.0: 7 293 and 7 230), the second 14 200 and 14 087 (14 197
and 14 084). Line by line: on the first set 5 new IRs, all with Cocolog
(`A far from peaceful Christmas.', `Hot summer pavements are anything but
kind to the feet.', `It was more than dubitable whether the friend was as
influential as she thought.', `More than adequate as a secretary.', `Told
me straight out.'), on the second 3 (`He was hardly more than sixteen
years old.', `Painters who are in fact anything but unsophisticated.',
`Their preparation was more than adequate.'); none lost and none read
otherwise on either set. The answers recounted (tools/logic/live.pl
recount): 6 changed, each a line the grammar reads now with a Cocolog (the
four of the first set's new lines that had no IR, and `He was hardly more
than sixteen years old.' and `Painters who are in fact anything but
unsophisticated.' on the second; `More than adequate as a secretary.' and
`Their preparation was more than adequate.' keep the model's IR they
had); with the 2 of the session, of the 2 883 lines 2 127 have an IR
(1.201.0: 2 119) and 1 949 a Cocolog (1 942); 756 have none; 435 rows are
kept. With the answers, **the first set 7 954 of 8 000 into the IR (99.4
%) and 7 876 into Cocolog (98.5 %)** (1.201.0: 7 948 and 7 871), the
second 15 290 and 15 190 (15 288 and 15 188); together 23 244 of the
24 000 (96.9 %) and 23 066 (96.1 %).

Not done: 46 lines of the first set with no IR, 710 of the second; a
number alone as a noun phrase (`The base of the binary number system is
two.'); `up' as an adposition after an object (`They live two doors up
the street from us.'); a participle after a noun with an adverb after it
(`Socks worn inside out.'); an object's adjective after it (`In Japan
people eat most fish raw.'); `as' before a clause after a command (`Do as
you like.'); `no' before a name (`He is no Einstein.'); WordNet's phrase
nouns (`the here and now', `cold turkey', `jumping-off place'); a noun
row for a word a table has as another class (`see', `no'); the plural of
a noun of WordNet's exception file (`foci', which the store's row reads
as a singular); an adverb's word as a WordNet noun after an article; an
adjective's word as a compound's head of the WordNet noun's chance (`He
ate the meat raw.'); a noun of the class same as a mass noun (`Fish is
eaten.'); `most' before a mass noun; a model's adjective row beside its
noun row (`physic'); and the 1.201.0 list but its items this release
reads.

**1.201.0: a time phrase of a length with no adposition, a particle as an
adposition after an object, `bolt' before an adjective, `door' a noun of
measure, plurals in -ves of compounds and `cattle', no verb bases with
their e cut off, a refused command of either number, an adverb's word no
WordNet noun after a noun, a refusal withdrawn, and 3 lines of the first
set answered in the session** (the owner, 2026-12-06: "Next").

1. A TIME PHRASE OF A LENGTH where no adposition stands (ty_time_np/2):
   besides `a moment', a singular of `long' or `short', a plural of a
   number, `a few' or `several' (and `many', a count word of the plural):
   `He waited a long time.' clause(wait, past, pos, pron(3, sg, m), none,
   [time(np(time, sg, indef, [long]))]), `He waited two hours.'. A time
   phrase stands before no measure's word (ty_time_item//2: `Her parents
   had died four years earlier.' stays meas(earlier, np(year, pl, four,
   [])), which the plural of a number first read as a time and an adverb),
   where the measure may take it (ty_time_measurable/1: no `the', no mass
   noun, no `all', `every', `each', `this' or `that'): `He shovelled in
   the backyard all afternoon long.' stays [..., time(np(afternoon, sg,
   all, [])), adv(long)], which the first cut lost.
2. A PARTICLE AS AN ADPOSITION AFTER AN OBJECT (ty_padv_ok/2): a phrasal
   verb keeps its particle only where the clause has no object, so `An
   incautious step sent her headlong down the stairs.' is pp(down, np(stairs,
   sg, def, [])) (it was the adverb `down_the_stairs'), `She swept the vase
   off the table.' and `His testimony was just a contrivance to throw us
   off the track.' read. A clause inside the adposition phrase sets the
   verb and object the rule asks after the phrase ('$ty_jv'), so a
   particle's phrase whose noun phrase ends in an infinitive or is a
   gerund of the verb the rule sees is no adjunct (ty_padv_inner/1): the
   first cut read `They chipped off bark to mark the trail with blazes.'
   as chip with pp(off, ...), and the rule saw `mark'; now chip_off, and
   `The museum sold off its collection of French impressionists to raise
   money.' sell_off (it was sell with pp(off, ...)). The verb and object
   read before every adposition phrase cost `The setting sun showed the
   outlined figure of a man standing on the hill.' 192 inferences, past
   the measure's 4 million. `up' is
   no adposition: tried as one, it doubled the inferences of `The unknown
   word turned up over and over again in the text.' (past the measure's 4
   million), read `to draw up a list' as `to' before a noun and `Winch up
   the slack line.' as no phrasal verb.
3. `BOLT' BEFORE AN ADJECTIVE: a verb's word of the template's
   ty_adjective_list(english, grading, ...) row grades an adjective
   (ty_av_word_ok/2): `He sat bolt upright.' clause(sit, past, pos, pron(3,
   sg, m), sc(adj([adv(bolt, upright)]))).
4. `DOOR' A NOUN OF MEASURE (the template's ty_noun_list(english,
   measure, ...)): `She lives two doors away.' meas(away, np(door, pl,
   two, [])).
5. PLURALS: a noun of a word and a noun of the class ves that the
   template's new row ty_noun_list(english, ves_compound, [shelf, knife,
   wife, wolf, loaf, thief, sheaf]) names is of the class ves
   (ty_english_noun_class/2, typology_import(english)): 16 nouns,
   `bookshelves', `housewives', `midwives', `penknives', `meatloaves';
   `cattle' a hand row of the class same, its plural `cattle' (`So many
   cattle.', where `cattles' was written).
6. NO VERB BASE WITH ITS e CUT OFF: a vocabulary's meaning in -ed made a
   base without its e (`realized' the verb `realiz' beside `realize'), so
   `The cattle grazed.' read graz and `Roads and trees glazed with an icy
   film.' glaz; the import leaves out such a base where lexicon/ has it
   with an e and it ends in z, v, c or ch (ty_e_less_base/1): 17 verbs,
   `realiz', `seiz', `squeez', `freez', `amaz' among them.
7. `to' BEFORE A BARE NOUN THAT IS A VERB TOO, with a relative clause of
   no marker after it, is the infinitive after a verb that takes one
   (ty_to_bare/2): `They used to drive the cattle across the open range
   every spring.' inf(drive, np(cattle, ...), ...), which the plural
   `cattle' had read as a drive that the cattle range across.
8. AN ADVERB'S WORD IS NO WORDNET NOUN AFTER A NOUN'S WORD (ty_wnn_at/3):
   the WordNet noun's chance took `far', an adjective's word and an
   adverb's, for a noun, because ty_word_class/3 with its class unbound
   answers a word's first class alone; `Drive the ball far out into the
   field.' read `the ball far' as a compound. 1.200.0's answer for the
   line was that reading, and it has none now; nor has `He said he was
   looking for the way out.', whose answer, read with the store's rows,
   was `the way out' a compound of the WordNet noun `out'.
9. A REFUSED READING REFUSES ITS OTHER NUMBER OF `you'
   (ty_live_refused/3, ty_you_fold/2): the text does not say the number
   of a command's `you', and after a reader of meaning refused `Bracket
   bookshelves.' as a command of `you' singular, the grammar's next
   reading, newly read with the plural `bookshelves', was the same command
   of `you' plural.
10. A REFUSAL WITHDRAWN: a reader of meaning refused `Bracket
   bookshelves.' clause(bracket, imperative, pos, pron(2, sg, _),
   np(bookshelf, pl, indef, [])) as `a compound noun phrase, read as an
   imperative'; WordNet gives the line as its example of the verb
   `bracket' (support with brackets), so the verdict is
   overruled(no(Why), Reason) in lexicon/prose-meaning.pl, the sixth
   withdrawn, and the line has the grammar's reading.
11. 3 LINES OF THE FIRST SET ANSWERED IN THE SESSION, their IRs written:
   `Roast beef au jus.' (the phrase adjective `au_jus'), `Women ovulate
   about once every month.' (`approximately' for `about') and `The answer
   was at first unapparent.' (`first' an adverb of the predicate); each
   with a Cocolog; no reader of meaning has checked them. A fourth, `The
   twigs hereof are physic.', has none: the store holds a model's
   adjective row for `physic' beside its noun row, and the written text
   `The twigs are hereof physic.' reads back as the adjective, the reading
   a reader of meaning refused. Live mode's checks refused more: an IR that
   leaves out a word not common enough (`there' in `There I was back on
   the hook.', `here and now', `out' of `straight out'), and shapes the
   writer has no rule for (a clause of `as' inside `and', `worth' with a
   noun phrase, `right' as a verb, which has an adverb's row).

COST: the six benches read the same as 1.200.0's (English 17 310 678
inferences, Spanish 29 153 066, Italian 17 197 010, Persian 18 900 690,
French 14 785 914, German 27 937 328). `The setting sun showed the outlined
figure of a man standing on the hill.' reads at 3 999 871 of the
measure's 4 000 000 (1.200.0: 3 999 767). test/typology.pl's
particles_and_plurals is the check; templates/template.pl is written
again by typology_import(template), whose example of a noun list is now
the ves_compound row.

Counts. The grammar alone: the first set 7 293 into the IR and 7 230 into
Cocolog (1.200.0: 7 290 and 7 227), the second 14 197 and 14 084 (14 193
and 14 080). Line by line: on the first set 3 new IRs, all with Cocolog
(`Bracket bookshelves.', `He sat bolt upright.', `His testimony was just
a contrivance to throw us off the track.'), 0 lost, 5 read otherwise
(`down the stairs' and `off the table' adposition phrases, `off the cuff'
an adjunct of the clause, `cattle' a plural, `glaze' with its e); on the
second set 6 new IRs, all with Cocolog (`He waited a long time.', `The
bump threw him off the bicycle.', `The car's momentum carried it off the
road.', `He kept drifting off the topic.', `He gave notice two months
before he moved.', `Getting it off his conscience gave him some ease.'),
2 lost, both wrong readings (`the ball far' of item 8, and `The
scientists held off announcing their results until they repeated the
experiment.', which read `off announcing ...' as an adposition phrase),
and 12 read otherwise: 8 verbs with their e (`capsize' twice,
`fantasize' twice, `ache', `seize', `glaze', `amaze'), `Rustle cattle.'
a plural, `three times' a time of `He did his act three times every
evening.' (it was a second object), `She tried to keep her children off
the street.' an adjunct, and `The museum sold off its collection of
French impressionists to raise money.' sell_off. The answers recounted
(tools/logic/live.pl recount): 10 changed: 7 lines the grammar reads now, each with a Cocolog (`Bracket bookshelves.' of item 10 and `He sat bolt upright.' on the first set; `The bump threw him off the bicycle.', `The car's momentum carried it off the road.', `He kept drifting off the topic.', `He gave notice two months before he moved.' and `Getting it off his conscience gave him some ease.' on the second), and 3 lose a wrong reading: `Drive the ball far out into the field.' and `He said he was looking for the way out.' (item 8), and `Work your way through every problem or task.', an IR with no Cocolog, whose last reading was a refused one in the other number of `you' (item 9); with the 3 of the session,
of the 2 883 lines 2 119 have an IR (1.200.0: 2 112) and 1 942 a
Cocolog (1 934); 764 have none; 435 rows are kept. With the answers,
**the first set 7 948 of 8 000 into the IR (99.4 %) and
7 871 into Cocolog (98.4 %)** (1.200.0: 7 943 and 7 866), the
second 15 288 and 15 188 (15 286 and 15 185); together 23 236 of
the 24 000 (96.8 %) and 23 059 (96.1 %).

Not done: 52 lines of the first set with no IR, 712 of
the second; `up' as an adposition after an object (`They live two doors
up the street from us.'); an adverb's word as a WordNet noun after an
article (`A far from peaceful Christmas.' reads `a far' as a noun phrase)
and `far from' before an adjective; an adjective's word as a compound's
head of the WordNet noun's chance (`He ate the meat raw.' reads `the meat
raw' as a compound); a noun of the class same as a mass noun (`Fish is
eaten.'); `most' before a mass noun (`Most bread is eaten.' reads `most'
an adverb); a model's adjective row beside its noun row (`physic'); and
the 1.200.0 list but its items this release reads.

**1.200.0: a participle of a verb only WordNet has, a quantifier pronoun
after `of', an adverb before an existence's copula, `drive' with an
adjective complement, `do' with an adverb in -ly, and 7 lines of the first
set answered in the session** (the owner, 2026-12-06: "Next").

1. A PARTICIPLE OF A VERB NO ROW HAS (ty_wn_participle/2, asked by
   typology_part_adjective/2 in the participle adjective's chance): a word
   in -ing or -ed whose verb is of the template's command list, WordNet's
   verbs that the import gave no row (the rare verb sense of a known word:
   `dizzy', `embargo', `patter'), its base the word less -ing or -ed, less
   -d, with an e, with its last letter doubled or y for -ied: `A dizzying
   pace.' phrase(np(pace, sg, indef, [dizzying])), `Gently pattering
   rain.', `Embargoed publications.', `Retrograding planets.', and on the
   first set `Flighting wild geese.', `Stuccoed ceilings.', `Hypertrophied
   myocardial fibers.'. Through 1.199.0 the chance asked the verb tables
   alone, which hold no verb sense of a word another class has.
2. A QUANTIFIER PRONOUN AFTER `of' where nothing links to its last word,
   of `some', `every', `no' and `any' alone (ty_qp_of_word/1: `of these'
   stays a determiner, `The interplay of these conjoined yet opposed
   factors.'): `He wanted to feel a part of something bigger than
   himself.', `The end of everything.' phrase(of(qp(every, thing), np(end,
   sg, def, []))), written `Everything's end.'. Reading, the text's flag of
   a quantifier pronoun is asked first ('$ty_qp'), in a clause of its own;
   the writer has a clause of its own.
3. AN ADVERB BEFORE AN EXISTENCE'S COPULA (ty_exist_pre//3): `There never
   was such a time.' exist(past, pos, adv(never, such(np(time, sg, indef,
   [])))), the IR of `There was never such a time.', which the writer
   writes.
4. `DRIVE' WITH AN OBJECT COMPLEMENT, an adjective alone and none an
   adverb's, an adposition's or a particle's word too: the template's rows
   ty_verb_list(english, complement, ...) and ty_verb_list(english,
   complement_adjective, [drive]) (ty_ocomp_fits/3): `His constant
   moralizing drove me mad.' clause(drive, past, pos, ..., oc(pron(1, sg,
   _), adj([mad]))), `They drove him crazy.'. `Someone had to drive me home
   last night' keeps `home' an adverb and the night a time, where the first
   cut read `home last night' as the complement. In `Drive the ball far out
   into the field.', after the readings a reader of meaning refused, the
   recount reads `out into the field' as the complement, an adjective with
   an adposition phrase, over `the ball far' as a compound of the WordNet
   noun `far': the test keeps an adposition's word out of an adjective
   alone, not out of an adjective phrase. That answer of this release is
   wrong, and 1.201.0 takes it back.
5. `DO' WITH AN ADVERB IN -ly of an adjective's word (ty_do_manner_ly/2,
   beside the template's do_manner row): `He did splendidly in the exam.'
   clause(do, past, pos, pron(3, sg, m), none, [adv(splendidly), pp(in,
   np(exam, sg, def, []))]).
6. 7 LINES OF THE FIRST SET ANSWERED IN THE SESSION, their IRs written: `A
   favorable balance of payments exists when more payments are coming in
   than going out.', `It may peradventure be thought that there never was
   such a time.' (someone may think it), `A rectangular figure twice as
   long as it is wide.' (a figure that is twice as long), `The association
   should get rid of its elderly members--not by euthanasia, of course, but
   by Coventry.' (two clauses, the second denied), `He had a drop too much
   to drink.', `A tougher and more redoubtable adversary than the
   heel-clicking, jackbooted fanatic.' (two adjective rows), and the
   rewrite `He remained impassive, showing neither interest nor concern for
   our plight.'; each with a Cocolog; no reader of meaning has checked
   them. Live mode's checks refused 6 more: an IR that leaves out a word of
   one in five (`It was more than dubitable whether ...' without `more
   than', `He did with the book still unended.' as `died', `To be sure, he
   is no Einstein.' without `sure'), one a reader of meaning refused before
   (`So many head of cattle.', `The answer was at first unapparent.'), and
   adverbs of two words no row may give (`Told me straight out.', `She quit
   her job cold turkey.').

Tried and not kept: `keep' as a linking verb (`Keep cool.') read `Keep
food for a week in the pantry.' with `food' as an adjective, `kept time'
and `kept fighting' as complements: 1 new line and 4 better readings
against 5 wrong ones.

COST: three of the six benches read more: English 17 310 678 inferences
(1.199.0: 17 304 150, +0.04 %), German 27 937 328 (27 933 216, +0.01 %),
Persian 18 900 690 (18 889 746, +0.06 %); Spanish 29 153 066, Italian
17 197 010 and French 14 785 914 read the same. The quantifier pronoun's
rule, asked at every possessor through ty_qp_here//0, first cost `The
setting sun showed the outlined figure of a man standing on the hill.'
364 inferences, past the measure's 4 million, which lost it on the second
set; the flag asked first costs it 52 (CLAUDE.md). A participle of a
WordNet verb is asked in the participle adjective's chance alone, where
nothing else reads. test/typology.pl's pronouns_and_participles is the
check, and its `a verb's form no row has' check wants `Stuccoed ceilings.'
a phrase now (through 1.199.0 it held the line read as nothing, no clause
of no subject).

Counts. The grammar alone: the first set 7 290 into the IR and 7 227 into
Cocolog (1.199.0: 7 287 and 7 224), the second 14 193 and 14 080 (14 180
and 14 067). Line by line: on the first set 3 new IRs, all with Cocolog
(the participles of item 1), 0 lost, 0 read otherwise; on the second set
13 new IRs, all with Cocolog, 0 lost, 1 read otherwise (`The organization
was driven underground.' oc(adj([underground])), where it was an adverb).
1 of the 13 is a wrong reading: `During the war they turned the bowling
alleys into rifle ranges.' reads `bowling' as a participle, rightly, and
then `rifle ranges' as a noun and a verb after a relative clause of no
marker. The answers recounted (tools/logic/live.pl recount): 4 changed: three lines this release's grammar reads (`His constant moralizing drove me mad.', `He did splendidly in the exam.', `He wanted to feel a part of something bigger than himself.', said back with `him'), and `Drive the ball far out into the field.', the wrong reading of item 4;
with the 7 of the session, of the 2 883 lines 2 112 have an IR
(1.199.0: 2 101) and 1 934 a Cocolog (1 923); 771 have none; 435
rows are kept. With the answers, **the first set 7 943 of 8 000 into
the IR (99.3 %) and 7 866 into Cocolog (98.3 %)**
(1.199.0: 7 936 and 7 859), the second 15 286 and 15 185 (15 282
and 15 181); together 23 229 of the 24 000 (96.8 %) and 23 051
(96.0 %).

Not done: 57 lines of the first set with no IR, 714 of the
second; a noun phrase of time with no adposition after a verb of no object
(`He waited a long time.'); `all' after a copula (`The helpings were all
small.'); a noun's plural in -ae, which the noun tables give as regular
(`vertebrae', `larvae': WordNet's noun.exc has 232 such plurals); a
coordination item with an adposition phrase after its noun (`obedience to
sacred law'); `if' before a question after a verb that no row gives one
(`I decided to see if I could find him.' is written with `whether', which
live mode's check refuses as `if' left out); a noun with a clause of a
question word and `how' with an adjective (`No idea how overweening he
would be.'); lines the reader reads past the measure's 4 million
inferences (`A microprocessor functions as the central processing unit of
a microcomputer.' at 4.57 million); and the 1.199.0 list but its items
this release reads.

**1.199.0: a time phrase of `every' is no object, a capital noun of time,
and bare noun phrases joined inside an item** (the owner, 2026-12-06:
"Next").

1. A NOUN PHRASE OF TIME WITH `every', `each' OR `all' IS NO OBJECT
   COMPLEMENT, AND NO OBJECT OF A VERB THAT MAY HAVE NONE, alone or with
   an adposition phrase after it (ty_time_object/3, asked by
   ty_roles_ok/2): `She reads every day.' clause(read, present, pos,
   pron(3, sg, f), none, [time(np(day, sg, every, []))]), `The workers
   spell every four hours.', `Bears cub every year.', `The ghost manifests
   each year on the same day.', `A president is elected every four
   years.'; through 1.198.0 each was what is read, spelled or cubbed, or
   what the president is elected. A verb that needs an object keeps it,
   and so does a verb of the template's new row ty_verb_list(english,
   time_object, [celebrate, cherish, dread, enjoy, fill, hate, kill, like,
   love, mark, miss, pass, recall, regret, relish, remember, savor, spend,
   treasure, waste]), which takes a time as its object: `He loves every
   day.' (test/typology.pl has held that reading since 1.140.0), `They
   spent every day in the garden.'.
2. A CAPITAL NOUN OF TIME after a time phrase's first word is read in small
   letters in the time's chance (ty_time_lower/3, before the chance's
   test): `Our dog sheds every Spring.', `Birds are nesting outside my
   window every Spring.'.
3. BARE NOUN PHRASES JOINED INSIDE AN ITEM of bare noun phrases joined
   (ty_bare_item/2): `The coastline of Chile and Argentina and Brazil forms
   two legs of a triangle.' of(and([name('Chile'), and([name('Argentina'),
   name('Brazil')])]), ...), `the epitome of chivalry and courage and
   obedience'; and `Outbursts of drunken violence and manic activity and
   creativity.' is the outbursts of the three now, where it was outbursts
   of violence, and activity, and creativity.
4. 2 LINES OF THE FIRST SET ANSWERED IN THE SESSION: `The in basket.' as
   `The in-basket.', and `One unfortunately sees historic features
   carelessly lost when estates fall into unsympathetic hands.' as `When
   estates fall into unsympathetic hands historic features are carelessly
   lost.', both with a Cocolog; no reader of meaning has checked them.
   Live mode's checks refused 4 more (a rewrite of few words may leave out
   none: `The disappointments of the here and now.', `Out to win every
   event.', `There I was back on the hook.'; and `Women ovulate once every
   month.' leaves out `about', which a reader of meaning refused before).

COST: each language's bench reads more: English 17 304 150 inferences
(1.198.0: 17 271 186, +0.19 %), German 27 933 216 (27 900 116, +0.12 %),
Spanish 29 153 066 (29 069 258, +0.29 %), Italian 17 197 010 (17 145 458,
+0.30 %), French 14 785 914 (14 757 114, +0.20 %), Persian 18 889 746
(18 860 394, +0.16 %): ty_roles_ok/2 asks each clause a read tries whether
its object is a time of `every', `each' or `all', some 150 times a
sentence of the bench. The first cut, a test that walked each object with
a guard for an unbound one, cost 0.2 % to 0.6 %; the test indexed on the
object's shape (ty_time_object/3, its object the first argument) costs
what is above. test/typology.pl's time_objects and test/logic.pl's
counts_and_subjects_at_level2 (`She reads every day.') are the checks;
`He came every two weeks.' is at_time(come(he), A) at level 2 now, the
weeks a time and no more an object.

Counts. The grammar alone: the first set 7 287 into the IR and 7 224 into
Cocolog (1.198.0: the same), the second 14 180 and 14 067 (14 180 and
14 066). Line by line: on the first set 0 new IRs, 0 lost, 1 read
otherwise (the outbursts, item 3); on the second set 2 new IRs, both with
Cocolog (`The coastline of Chile and Argentina and Brazil forms two legs
of a triangle.', `Birds are nesting outside my window every Spring.'), 2
lost and 4 read otherwise. The 2 lost were wrong readings: `A President is
elected every four years.' read the years as an object complement (no
Cocolog), and `A vast system of production and distribution and
consumption keep the country going.' read `the country going' as a noun
phrase; the 4 read otherwise are times of `every' or `each' that were
objects (`The workers spell every four hours.', `Bears cub every year.',
`Our dog sheds every Spring.', `The ghost manifests each year on the same
day.'). The answers recounted (tools/logic/live.pl recount): 3 changed: `A President is elected every four years.' has no IR now (the grammar's reading of it was the wrong one above), and `Any day now.' and `Thousands of dolphins and porpoises and whales are killed as part of the by-catch each year.' say back otherwise (`any day' no more `every day', the three animals one group);
with the 2 of the session, of the 2 883 lines 2 101 have an IR (1.198.0:
2 100) and 1 923 a Cocolog (1 921); 782 have none; 435 rows are
kept. With the answers, **the first set 7 936 of 8 000 into the IR
(99.2 %) and 7 859 into Cocolog (98.2 %)** (1.198.0:
7 934 and 7 857), the second 15 282 and 15 181 (15 283 and
15 181); together 23 218 of the 24 000 (96.7 %) and 23 040
(96.0 %).

Not done: 64 lines of the first set with no IR, 718 of the
second; a noun phrase of time as an object (`They added a day every four
years.' reads `a day' as a time); a passive with a clause of `that' after `it' (`It may peradventure
be thought that there never was such a time.'); `A President' with a
capital article word of a time's first word before a noun (the capital
noun of time is read in small letters only after the time's first word);
a coordination item with an adposition phrase after its noun (`the epitome
of chivalry and courage and obedience to sacred law'), which the writer
does not write either; a noun with a clause of a question word (`No idea
how overweening he would be.') and `how' with an adjective in a clause
(`I know how tall he is.'); `more than' before an adjective (`It was more
than dubitable whether ...'); a number as a noun phrase (`The binary
number system has two as its base.'); `about once every month'; and the
1.198.0 list but its items this release reads.

**1.198.0: an ordinal and `every' before a number, an infinitive as a
subject, `do' with an adverb of manner, `neither ... nor', and an adverb
before an adjective with a clause of `that'** (the owner, 2026-12-05:
"Next").

1. AN ORDINAL BEFORE A NUMBER: the template's new row
   ty_adjective_list(english, ordinal_count, [final, first, last, next,
   past]) between the definite article and a number, both the first items
   of the IR's adjectives ('$ty_ordcount'/3): `The last few days.'
   phrase(np(day, pl, def, [last, few])), `The first two chapters were
   dull.', `He read the next three pages.'; at level 2 the(pl(last(few(day))))
   as the number's constant was. Reading, a number's word and such an
   adjective's are one table by the word ('$ty_cnt'/3): the part is read
   some 40 000 times in a long line, and a second branch that asked the
   adjective's table cost `Every day he had a new alibi for not getting a
   job.' 41 000 inferences, past the measure's 4 million.
2. `EVERY' BEFORE A NUMBER (ty_every_count/4): `every four years'
   np(year, pl, every, [four]); the article's row stays singular, and is
   asked of the singular where a number was read, so `Every weeks.' is no
   reading. Both are time phrases (ty_time_np/2): `We rehearsed frenziedly
   the last few days before the premiere.' [..., time(np(day, pl, def,
   [last, few])), ...], `They added a day every four years.'. At level 2 the
   number is a condition of the rule (`He came every two weeks.'
   past(come(he, A)) :- week(A), two(A)), and the way back says the noun in
   the plural (lg_every_count/3, lg_adjective_conds/3), never of a rule's
   subject (lg_every_count_subject/1): `fish(X), many(X)' is no `every many
   fish', and the rule is said with its if clause as before (the first cut
   said 3 answers back so: `Every two old ladies are neatly hatted.').
3. AN INFINITIVE AS A SUBJECT, inf(V, O, Js), singular, where its mark
   is the sentence's first word: `To err is human.' copula(present, pos,
   inf(err, none), adj([human])), human(to(err(someone))); `To ask at that
   particular time was the ultimate in bad taste.'. At level 2 it is the
   constant to(Atom), as a gerund is ing(Atom), and back the infinitive
   (lg_entity/3, lg_const_np/4); `It is human to err.' says the same
   Cocolog. It is read in the gerund's chance (ty_ger_ahead//1, whose
   mark's first word now opens it too) and, where its noun needs one, in the
   WordNet noun's chance: a clause of its own, tried at each subject of
   every read, cost the long lines 5 000 inferences. The writer reads such
   an IR's words back in that chance too (ty_ir_inf_subject/1), or it
   writes none.
4. `DO' WITH AN ADVERB OF MANNER IN ITS OBJECT'S PLACE: the template's
   new row ty_adjective_list(english, do_manner, [badly, fine, okay,
   poorly, well]) (ty_do_manner/2, ty_object_needed/5) and `okay' an
   adverb: `She does well.' clause(do, present, pos, pron(3, sg, f), none,
   [adv(well)]), well(do(she)); `She'll do okay.', `They did badly in the
   exam.'. `He does.' stays none, and `Children should do well by their
   parents.' keeps do_well_by: no such adverb where it begins a particle of
   several words.
5. NEITHER X NOR Y where a noun phrase stands, nor([X, Y]), read where the
   text holds `nor' and written with `neither' (ty_coord_np_slot/3,
   ty_either_word//2): `She wanted neither favor nor despite.' and at level
   2 each item denied, is_not(past(want(she, favor))),
   is_not(past(want(she, despite))) (lg_nored/2); adverbs too (`He spoke
   neither loudly nor softly.'), and in a gerund before a clause (`He
   remained impassive, showing neither interest nor concern.').
6. AN ADVERB BEFORE AN ADJECTIVE WITH A CLAUSE AFTER `IT' (ty_it_adj/1 in
   the chance of an infinitive after it): `It was clearly apparent that I
   had interrupted a scene.' ap(adv(clearly, apparent), that(...)),
   past(clearly(apparent(it, that(...)))).
7. 2 LINES OF THE FIRST SET ANSWERED IN THE SESSION: `The addition of a
   leap day every four years.' as `A leap day is added every four years.',
   and `It was immediately and indubitably apparent that I had interrupted
   a scene of lovers.' as `It was immediately apparent and indubitably
   apparent that I had interrupted a scene of lovers.', both with a
   Cocolog; no reader of meaning has checked them. Live mode's check
   refused `She'll do okay by herself.' for `She'll do okay on her own.'
   (a rewrite leaves out no word: `own').

COST: each language's bench reads more: English 17 271 186 inferences
(1.197.0: 17 232 366, +0.23 %), German 27 900 116 (27 859 780), Spanish
29 069 258 (28 946 238, +0.42 %), Italian 17 145 458 (17 074 638), French
14 757 114 (14 726 866), Persian 18 860 394 (18 836 994): every noun
phrase's count part asks one table, a subject asks for the infinitive's
mark in the gerund's chance, a clause with no object asks for `do' and its
adverb, and the read back asks whether the IR's subject is an infinitive.
The first cuts lost 4 lines of the first set past the measure's 4 million
inferences (`Every day he had a new alibi for not getting a job.', `The
setting sun showed the outlined figure of a man standing on the hill.'):
the ordinal's table asked in a branch of its own at each count part cost
41 000 inferences, and the infinitive subject's clause of its own 5 000.
The writer wrote no infinitive subject until it read the words back in the
gerund's chance (test/typology.pl's counts_and_subjects found it).
test/typology.pl's counts_and_subjects and test/logic.pl's
counts_and_subjects_at_level2 are the checks.

Counts. The grammar alone: the first set 7 287 into the IR and 7 224 into
Cocolog (1.197.0: 7 285 and 7 222), the second 14 180 and 14 066 (14 176
and 14 063). Line by line: on the first set 2 new IRs, both with Cocolog
(`To ask at that particular time was the ultimate in bad taste.', `We
rehearsed frenziedly the last few days before the premiere.'), 0 lost, 0
read otherwise; on the second set 4 new IRs, 3 with Cocolog (`She wanted
neither favor nor despite.', `The orchestra omitted the last twelve bars
of the song.'), 0 lost, 0 read otherwise. 2 of the 4 read `every' with a
number as the verb's object, as 1.197.0 reads `She reads every day.': `The
workers spell every four hours.' with the hours as what is spelled, and `A
President is elected every four years.' with the years as an object
complement (no Cocolog). The answers recounted (tools/logic/live.pl
recount): 4 changed, 4 lines the grammar reads now (1 of the first set, 3
of the second), 3 with a Cocolog; with the 2 of the session, of the 2 883
lines 2 100 have an IR (1.197.0: 2 094) and 1 921 a Cocolog (1 916); 783
have none; 435 rows are kept. With the answers, **the first set 7 934 of
8 000 into the IR (99.2 %) and 7 857 into Cocolog (98.2 %)** (1.197.0:
7 931 and 7 854), the second 15 283 and 15 181 (15 280 and 15 179);
together 23 217 of the 24 000 (96.7 %) and 23 038 (96.0 %).

Not done: 66 lines of the first set with no IR, 717 of the second; `every'
with a number, and any time phrase of `every', where a verb's object or an
object complement stands, which is read as that object (`She reads every
day.', `The workers spell every four hours.', `A President is elected
every four years.'), and a noun phrase of time as an object (`They added a
day every four years.' reads `a day' as a time); `on one's own' (`She'll
do okay on her own.'); a noun with a clause of a question word (`No idea
how overweening he would be.', `A rough idea how long it would take.') and
`no matter who' (`it was no matter who won the games'); an equative after
a noun (`A rectangular figure twice as long as it is wide.'); `neither ...
nor' joining adpositions or verbs (`showing neither interest in nor
concern for our plight', `you can neither prove nor disprove God's
existence'); adverbs joined before a participle (`exactly and tersely
described'); `about once every month'; a superlative of `of' in apposition
(`that most foreign of American cities'); `In Hindu folklore Rama is the
epitome of chivalry and courage and obedience to sacred law.', past 60
million inferences; and the 1.197.0 list but its items this release
reads.

**1.197.0: WordNet's verbs of three words, an equative with a clause or
a grade, a noun phrase of measure before an adjective, and a graded
adjective before its infinitive** (the owner, 2026-12-05: "Next").

1. VERBS OF THREE WORDS (lexicon/build.pl, ty_vg_phrasal/10): a lemma of
   WordNet 3.1's data.verb that is a verb's word and two more words, none
   of them an article or a pronoun and the verb not `be', is a phrasal
   verb whose particle is the two words (`get_rid_of': get and rid_of;
   ty_phrasal(english, get_rid_of, get, rid_of, object)). lexicon/phrasal.txt
   has 117 more lemmas (1 848), and the English import 117 more rows
   (1 621). The reader takes the particle's words after the verb, or after
   the object ('$ty_pwords'/3, '$ty_pmulti'/4, ty_pt_seq/3), and the writer
   writes them: `They got rid of the ideas.' clause(get_rid_of, past, pos,
   pron(3, pl, _), np(idea, pl, def, [])), past(get_rid_of(they,
   the(pl(idea)))); `Mummified ideas and institutions should be gotten rid
   of.'; `He fell short of our expectations.'; `They took it for granted.';
   `Take into account the shallowness at that end of the pool before you
   dive.'; `The cyclist went for broke at the end of the race.'. As every
   particle, it is tried after the plain verb, so `He caught up with her.'
   keeps catch_up and pp(with, ...), and `He went to bed.' go and the
   adposition phrase. Not read: such a verb with no object where its
   frames say it takes one (`Take for granted.').
2. AN EQUATIVE WITH A CLAUSE: after the equative's second `as' a clause
   whose first word is a subject pronoun stands as after a comparative's
   `than' ('$ty_eq_cl', set by ty_ap_eq/9 around its phrase): `He is as
   mean as she is.' ap(adv(as, mean), pp(as, cl(echo(copula(present, pos,
   pron(3, sg, f), _))))), as_mean(he, she); `whether the friend was as
   influential as she thought'. A first cut took any clause there, and
   read `As long as the lighting was good.' as an equative, where `as long
   as' is the subordinator; and it read a clause where no adposition was
   read at all (both flags `none'), which test/logic.pl's second measure
   found (`He lives a mile away.' read as phrase(cl(...))).
3. A GRADED EQUATIVE: the template's new row ty_adjective_list(english,
   equative_grade, [about, almost, every_bit, exactly, fully, half, just,
   nearly, quite, twice]) before the equative ('$ty_eqgrade'/3): `He is
   every bit as mean as she is.' ap(adv(every_bit, adv(as, mean)), ...),
   every_bit(as_mean(he, she)); `The figure is twice as long as it is
   wide.' twice(as_long(the(figure), that(wide(it)))); and a phrase alone
   may begin with it (`Every bit as stylish as his brother.'). Through
   1.196.0 `He is just as tall as his brother.' read `just' as an adjective
   with a phrase of `as' whose noun was `tall'.
4. A NOUN PHRASE OF MEASURE BEFORE AN ADJECTIVE: the template's new row
   ty_adjective_list(english, measure, [broad, deep, high, long, old,
   tall, thick, wide]), read and written as an adverb of the
   ty_measure_adverb/2 row is, in the time's chance: `He is six feet
   tall.' copula(present, pos, pron(3, sg, m), meas(tall, np(foot, pl, six,
   []))), tall(he, a(pl(six(foot)))); `The child is five years old.'. And A
   NOUN PHRASE OF MEASURE ALONE, phrase(meas(M, NP)), said of something:
   `Five feet tall.' tall(something, a(pl(five(foot)))), `A mile away.'.
5. A GRADED ADJECTIVE BEFORE ITS INFINITIVE: `indisposed', `disinclined'
   and `loath' are of the infinitive list, and any adverb may grade an
   adjective of the list before its infinitive (ty_adjective_inf/2):
   `Clearly indisposed to grant their request.' phrase(adj([ap(adv(clearly,
   indisposed), inf(grant, ...))])); `He was clearly eager to help.'
   past(clearly(eager(he, to(help(he))))), where through 1.196.0 the adverb
   was the infinitive's and `help' a noun.
6. 2 LINES OF THE FIRST SET ANSWERED IN THE SESSION: `Take for granted.'
   as `Take it for granted.', and `We rehearsed frenziedly the last few
   days before the premiere.' as `We rehearsed frenziedly during the last
   days before the premiere.', both with a Cocolog; no reader of meaning
   has checked them. Live mode's check refused 4 more: a rewrite may leave
   out no word of `more than' or `whatever' (`It was very dubitable
   whether ...', `Give me the peaches that you don't want.'), and a
   reading a reader of meaning refused before stays refused (`So many
   heads of cattle.', `The answer was unapparent at first.').

COST: each language's bench reads more: English 17 232 366 inferences
(1.196.0: 17 194 518, +0.22 %), German 27 859 780 (27 854 884), Spanish
28 946 238 (28 940 190), Italian 17 074 638 (17 069 742), French
14 726 866 (14 720 050), Persian 18 836 994 (18 832 098): every read
asks for a particle's first word of two ('$ty_pmulti'/4) and an
equative's grade by its first word ('$ty_eqgrade'/4). The first cuts
lost 4 lines of the second set past the measure's 4 million inferences:
the ten grades asked at every adjective with a phrase (`The setting sun
showed the outlined figure of a man standing on the hill.' 3.99 million
at 1.196.0, 4.05 million), the clause asked after every equative (`They
had to carry a ramrod as well as powder and ball.' 6.7 million), and the
time's chance opened by a measure's adjective anywhere (`ranged as high
as a million dollars' 4.3 million, `The new model is a shade better than
the old one.' 4.5 million). Now a measure's adjective opens the chance,
and a measure's noun phrase is read, only where a noun of time or of
measure stands right before the adjective (ty_meas_ahead/2,
ty_meas_chance/3), and a measure's adjective is no clause's adjunct
(`The prostitute had a record a mile long.' is no measure of the
having). test/typology.pl's idioms_and_measures and test/logic.pl's
idioms_and_measures_at_level2 are the checks.

Counts. The grammar alone: the first set 7 285 into the IR and 7 222 into
Cocolog (1.196.0: 7 280 and 7 217), the second 14 176 and 14 063 (14 165
and 14 052). Line by line: on the first set 5 new IRs, all with Cocolog
(`The duties of citizenship are lost sight of in the wilderness of
interests of individuals and groups.' clause(lose_sight_of, pass(present),
...) among them), 0 lost, 0 read otherwise; on the second set 11 new
IRs, all with Cocolog (`A few weeks ago.', `Two years ago.', `Children
should do well by their parents.' do_well_by, `She is all too ready to
accept the job.'), 1 line read otherwise for the better (`Always able to
trot out some new excuse.', the adverb grading `able', where it was the
infinitive's), 0 lost. The answers recounted (tools/logic/live.pl
recount): 13 changed, 12 lines the grammar reads now (4 of the first set,
8 of the second), all with a Cocolog, and 1 rewrite's Cocolog said back
otherwise (`This creature is very eager to believe appearances.', where
it was `Eager holds for ...'); with the 2 of the session, of the 2 883
lines 2 094 have an IR (1.196.0: 2 080) and 1 916 a Cocolog (1 902); 789
have none; 435 rows are kept. With the answers, **the first set 7 931 of
8 000 into the IR (99.1 %) and 7 854 into Cocolog (98.2 %)** (1.196.0:
7 925 and 7 848), the second 15 280 and 15 179 (15 272 and 15 171);
together 23 211 of the 24 000 (96.7 %) and 23 033 (96.0 %).

Not done: 69 lines of the first set with no IR, 720 of the second; such a
verb of three words with no object where its frames say it takes one
(`Take for granted.'); `bolt' before `upright' (an adverb's word that is
a verb's grades no adjective); an infinitive as a subject (`To ask was
rude.', `To err is human.'); `every' before a number (`every four
years'); an ordinal before a number (`the last few days', `the first two
chapters'); `do' with no object (`She does well.', `She'll do okay on
her own.'); an adverb's word other than a grade before an adjective and
its clause (`It was immediately apparent that I had interrupted a
scene.'); an equative whose adjective has a phrase of its own (`as
symbolic of colonial Massachusetts as the codfish'); adjectives joined by
`but' where one has a phrase (`Poor but proud of his son.', `A little
less posh but every bit as stylish as Lord Peter Wimsey.'); `more than'
grading an adjective (`more than dubitable'); a name no table has first
in a sentence (`Rama is a god.', where `In Hindu folklore Rama is a god.'
reads); a noun with a clause of a question word (`He has no idea how tall
he is.'); `The board is ten feet long.', an older reading of the verb
`long' in a relative clause; and the 1.196.0 list.

**1.196.0: `even` after a determiner, four more linking verbs, a person
and a clause after `tell`, `under` as a particle, `thereof` and its kin,
a plural noun first, and a modal's word that is no noun** (the owner,
2026-12-05: "Next").

1. `even` is an adjective between a determiner and a noun's or an
   adjective's word, and nowhere else (the template's new row
   ty_adjective_list(english, after_determiner, [even]), read in the
   participle adjective's chance, ty_padj_at/3): `An even floor.`
   phrase(np(floor, sg, indef, [even])), `An even application of
   varnish.`, `Nothing disturbed the even tenor of her ways.`, `The even
   rhythm of his breathing.`; a possessor's word is a determiner there
   too (`her ways' even tenor`). `Even children know this.` keeps `even`
   before the noun phrase. A first cut with `even` a plain adjective read
   `Even atheists can be eschatologically minded.` with atheists that are
   even.
2. `act`, `continue`, `lie` and `sit` are linking verbs (ty_verb_list(english,
   linking, ...), none of them of linking_adjective): `He acted believably
   sincere.` clause(act, past, pos, pron(3, sg, m), sc(adj([adv(believably,
   sincere)]))), `The popularity of his books among young people continued
   unabated.`, `Lie dormant.`, `Rugs lying askew.`, `They sat opposite at
   the table.` (through 1.195.0 `opposite` a noun, the object). AN -ING
   WORD AFTER A VERB THAT TAKES A GERUND IS THE GERUND (ty_object//4's sc):
   `They continued living.` keeps ger(live, none, []), which a first cut
   read as an adjective `living`.
3. `doubtful` takes a clause of `that` (`They were doubtful that the cord
   would hold.`), `raring` an infinitive (`Raring to go.` phrase(adj([ap(raring,
   inf(go, none))])), `Something is raring to go.` at level 2), and a
   superlative of an adjective in `-ely` of more than two syllables takes
   `-iest` (`The loneliest night of the week.` adv(most, lonely)).
4. `under` is a particle (lexicon/build.pl's eighteenth, six new rows of
   lexicon/phrasal.txt, five of templates/english-verbs.pl): `Their
   competitors went under.` clause(go_under, past, pos, ...), `The sun went
   under.`, `See under for further discussion.`, `This will put the patient
   under.`; `The boat went under the bridge.` keeps the adposition.
5. Words read as other words (ty_read_as/3, since 1.195.0): `thereof` is
   `of it`, `thereto` `to it`, `therefor` `for it`, `hereof` `of this`: `A
   refund therefor.` phrase(np_pp(np(refund, sg, indef, []), pp(for,
   pron(3, sg, n)))), `With all the appurtenances fitting thereto.`.
6. A PERSON AND A CLAUSE (the template's new row ty_verb_list(english,
   person_clause, [assure, convince, inform, notify, persuade, promise,
   remind, show, teach, tell, warn])): io(Person, that(Clause)) and
   io(Person, q(Clause)), read as the clause of `that` or the question is
   after a verb of one object: `He reminded Mao that the paper tiger had
   nuclear teeth.` past(remind(he, mao, that(past(have(the(nn(paper,
   tiger)), a(pl(nuclear(tooth)))))))), `He told the doctor that he had
   been taking his prescription regularly.`, `He told me whether she
   came.`, `His mother looked at him dolefully when he told her he had
   joined the Army.`. Level 2 makes it pred(Verb, [Subject, Person,
   fun(that|whether|Wh, [Clause])]) and the way back the IR.
7. A PLURAL NOUN FIRST (ty_said_phrase/5): no clause in the present with
   no subject where its first word is the plural of the noun that heads a
   noun phrase alone of the same words, and the second word is an
   adjective's, an adverb's or an -ing word: `Acts contrary to our code of
   ethics.` phrase(np(act, pl, indef, [ap(contrary, ...)])), which with
   `act` a linking verb was someone who acts contrary; `Experiences new to
   him.` (through 1.195.0 someone who experiences new). The phrase is read
   with the flags of the pass that reads an adjective after its noun
   ('$ty_apnp', '$ty_massp'), as the reader takes a clause before a
   phrase. `Thanks heaps.` and `Likes a drink before dinner.` keep their
   clauses. Asked of every present clause with no subject, the phrase's
   read cost `Holds a firm position as the country's leading poet.` 1.4
   million inferences, past the measure's limit.
8. A MODAL'S WORD BEFORE A VERB'S PLAIN FORM IS NO NOUN (ty_modal_noun_fits/3,
   '$ty_modalw'/2 from the template's modal, future and conditional rows):
   `Men from the fraternal order will staff the soup kitchen today.` is
   future(staff(...)), where through 1.195.0 it was a present `staff` of
   men from the fraternal will; `Wind and sea may displace the ship's
   center of gravity along three orthogonal axes.` (no sea may); `This
   will put the patient under.` qp(this, thing) and the future. `The will
   of God`, `at will.` and `the middle of May.` keep their nouns.
9. 18 LINES OF THE FIRST SET ANSWERED IN THE SESSION, by rewrites the
   grammar reads that keep the line's words (`More quickly.` `Someone did
   it more quickly.`, `Speech in this circle, if not always decent, never
   became lewd.` `Even if speech in this circle was not always decent, it
   never became lewd.`), 15 of them with a Cocolog; no reader of meaning
   has checked them. Of the 93 open lines tried, the others were refused by
   live mode's checks: a rewrite may add no noun (`The in basket.` as `The
   basket for incoming papers.`) and no word that turns the meaning (`Hot
   summer pavements are anything but kind to the feet.` with `not`), keeps
   the numbers (`every four years`), and an IR a reader of meaning refused
   before stays refused (`Women ovulate about once every month.`).

COST: each language's bench reads more: English 17 194 518 inferences
(1.195.0: 17 144 838, +0.29 %), German 27 854 884 (27 806 236), Spanish
28 940 190 (28 898 358), Italian 17 069 742 (17 035 974), French
14 720 050 (14 679 730), Persian 18 832 098 (18 775 386): every read
walks its words once for a modal's word before a verb's plain form
(ty_modal_noun_fits/3), and the new rows are asked where a reading may
take them (test/typology.pl's even_and_linking and test/logic.pl's
even_and_linking_at_level2 are the checks).

Counts. The grammar alone: the first set 7 280 into the IR and 7 217 into
Cocolog (1.195.0: 7 274 and 7 211), the second 14 165 and 14 052 (14 146
and 14 033). Line by line: on the first set 7 new IRs, all with
Cocolog, 2 lines read otherwise for the better (`Experiences new to
him.`, `This street lay uphill.` clause(lie, past, ...), where `lay` was
the street's noun), and 1 line lost, whose reading was wrong (`Counter
conditioning lies behind many of the procedures used in behavior
therapy.`, with `lies` a noun and `used` the verb: 3.93 million
inferences at 1.195.0, 4.08 million now, past the measure's 4 million);
on the second set 19 new IRs, all with Cocolog, 4 read otherwise for the
better (`He acted very wise after the event.`, `They sat opposite at the
table.` and the two modal lines of item 8), 0 lost. Two of the second
set's new readings are wrong by a fault older than this release, which
the new rules reach: `My spies tell me that you had a good time last
night.` reads `a good time last night` as one noun phrase, and `The
yawning in the audience told him it was time to stop.` reads `time` as an
adjective with a phrase of `to`; `You had a good time last night.` and
`It was time to stop.` read so at 1.195.0. The answers recounted
(tools/logic/live.pl recount): 22 changed, 20 lines the grammar reads
now (5 of the first set, 15 of the second) and 2 rewrites read otherwise,
both with a Cocolog; with the 18 of the session, of the 2 883 lines
2 080 have an IR (1.195.0: 2 042) and 1 902 a Cocolog (1 867); 803 have
none; 435 rows are kept. With the answers, **the first set 7 925 of
8 000 into the IR (99.1 %) and 7 848 into Cocolog (98.1 %)** (1.195.0:
7 902 and 7 828), the second 15 272 and 15 171 (15 257 and 15 156);
together 23 197 of the 24 000 (96.7 %) and 23 019 (95.9 %).

Not done: 75 lines of the first set with no IR, 728 of the second; a
noun phrase of measure before an adjective (`Five feet tall.`, `He is six
feet tall.`); a name after `no` (`He is no Einstein.`, which `He is not
Einstein.` reads); `bolt` before `upright` (WordNet's adverb, a noun
alone in the tables); a compound noun whose last word is a verb's
(`Practice makes perfect.` reads `practice makes` as one noun and
`perfect` as the verb, and so do `prehistoric man shows` and `Counter
conditioning lies`); `time` as an adjective (above); a present clause
with no subject whose first word is a plural noun the grammar reads with
a participle after it as no phrase (`Stars shining faintly through the
overcast.`, `Stems bearing slender wands of flowers.`, `Eyes far too
close together.`); `indisposed` and its kin with an infinitive (`Clearly
indisposed to grant their request.` reads with the row, but `clearly`
then stands inside the infinitive); and the 1.195.0 list.

**1.195.0: a clause with no subject before a subordinate clause, `have
got` read as `have`, an adjective whose infinitive's object is the
subject, a graded adjective before an infinitive after `it`, more verbs
that take a question, and `either` before `or`** (the owner, 2026-12-05:
"Next").

1. A main clause with no subject before a subordinate clause
   (ty_unsaid_clause//2 in ty_sentence//2's sub(K, Main, C)): `Tripped
   when he stepped backward.` sub(when, clause(trip, past, pos, pron(3,
   sg, zero), none), clause(step, past, pos, pron(3, sg, m), none,
   [adv(backward)])), when(past(trip(someone)), past(backward(step(he)))),
   `Arrived long before he was expected.`, `Had scarcely rung the bell
   when the door flew open.`. It is tried after a command, of no verb
   `let` (`Let's stock coffee as long as prices are low.` is a command's)
   and of no verb of no object that takes a question (`Wondered if she
   could ever be untidy.` keeps the question as the verb's object).
2. WORDS READ AS OTHER WORDS (ty_read_as/3, a new row of the template):
   English `has got` is `has`, `have got` `have`, `hasn't got` `doesn't
   have`, `have not got` `do not have`, read once the short forms are
   opened and written as the words they stand for; `'s` before a row's
   words after `has` is `has`: `He's got the fidgets.` clause(have,
   present, pos, pron(3, sg, m), np(fidget, pl, def, [])), written `He has
   the fidgets.`; `This thing has got to end.` `This thing has to end.`;
   `You haven't got the heart for baseball.` `You do not have the heart
   for baseball.`. The row's words must all stand there: a first cut took
   `'s not` for `has not` (from the row `has not got`) and lost `He's not
   a friend, he's an infliction.`.
3. An adjective of a new row, ty_adjective_list(english, tough, [easy,
   difficult, hard, impossible, tough, simple]), graded or not, takes an
   infinitive whose object is the copula's subject, ap(A, inf(V, gap)),
   read as a relative clause's infinitive is, its object a gap of no
   words: `Problems of this type are very difficult to solve.`, `A common
   remedy is uncommonly difficult to find.`, `Black walnut kernels are
   difficult to get out of the shell.`, `Greater inaptness of expression
   would be hard to imagine.`. Level 2 makes it the infinitive of that
   object after `it` (lg_active/2): `Problems are difficult to solve.` is
   `It is difficult to solve problems.`, difficult(to(solve(someone,
   a(pl(problem))))). A subject `it` keeps the reading it had, and so do the
   adjective, `to` and the verb that are one word of the phrase word's
   chance (`Was very hard to please.` adj([adv(very, hard_to_please)]),
   which a first cut read as `hard` and an infinitive).
4. An adjective an adverb grades takes an infinitive after `it`
   (ty_it_adj/1): `It is very difficult to solve problems.`
   copula(present, pos, pron(3, sg, n), adj([ap(adv(very, difficult),
   inf(solve, ...))])), very(difficult(to(solve(someone, a(pl(problem)))))),
   where the grade was round the whole predicate, adv(very, adj(...)), and
   level 2 dropped it; the way back writes it. Not of `too`, whose
   infinitive says what the grade keeps from happening (`It was too dark
   to determine his identity.` past(too(dark(it, to(determine(it, of(identity,
   he)))))), as at 1.194.0; a first cut made it `To determine his identity
   was too dark.`).
5. `argue`, `debate`, `determine`, `discuss`, `investigate` and `reveal`
   take a question as their object: `They debated whether nature was more
   important.`, `Imagination reveals what the world could be.`.
6. `either` before noun phrases joined by `or`, read and not written
   (ty_either_word/3, the template's ty_correlative(L, either, Words)):
   `She wanted either favor or despite.` or([np(favor, ...), np(despite,
   ...)]), written `She wanted favor or despite.`; `either` before a noun
   with no `or` after it stays a determiner (`in either pan`).
7. A READ AFTER A WRITE WAS NOT A READ OF ITS OWN: the writer sets
   '$ty_strand' on where it writes an adposition left after a passive
   (pp(Prep, strand), ty_pass_body/4), so that the words it wrote read
   back, and nothing set it off. Every read after such a write in a run
   that goes forward read a passive only with an adposition left after it:
   in one process over the first set, after `This money had been queerly
   come by.` was written, none of `The pass was fumbled.`, `He was fined
   for littering.`, `His name has long been forgotten.` read (224 lines
   lost). typology_read/4 sets the flag off as a read begins, and the
   reader's own chance (ty_strand_chance/2) reads the words the writer
   wrote. The measure of four processes was not touched (each process
   reads its lines in a forall/2, which undoes the flag after each line:
   1.194.0 with this fix alone reads both sets line for line as 1.194.0
   did); the recount reads the 2 883 lines in one foldl/4, where the flag
   could stay on, and with the fix changed no answer for it.
8. 8 LINES OF THE SECOND SET ANSWERED IN THE SESSION, as in 1.194.0, all
   with an IR and 6 with a Cocolog (`For recreation he wrote poetry and
   solved crossword puzzles.`, `He said his voices told him to do it.` by
   the rewrite `He said that his voices told him to do it.`, `The fireplace
   was so large you could walk inside it.`, `If the effort brings no
   compensating gain it is a waste.`, which has no Cocolog yet); no reader
   of meaning has checked them. Two tries were not kept: `A news reporter
   has to have a good Rolodex.` with `news` an adjective said `if they are
   newses`, and `In those days the hanging of criminals was a public
   entertainment.` rewritten with `in those days` after `criminals` is the
   IR the reader of 1.190.0 refused.

COST: each language's bench reads more: English 17 144 838 inferences
(1.194.0: 17 100 774, +0.26 %), German 27 806 236 (27 775 498), Spanish,
Italian and French 11 424 more each, Persian 6 528: every read sets the
writer's flag off, and the new rules ask their tables (the words read as
others, the tough list, `either`) where a reading may take them
(test/typology.pl's unsaid_before_sub, have_got, tough_infinitives and
strand_reset, test/logic.pl's unsaid_sub_at_level2, have_got_at_level2
and tough_at_level2 are the checks).

Counts. The grammar alone: the first set 7 274 into the IR and 7 211 into
Cocolog (1.194.0: 7 269 and 7 207), the second 14 146 and 14 033 (14 134
and 14 021); 0 lost on either, line by line, and 1 line read otherwise,
for the better (`Processed cheeses are easy to spread.` was `easy` with
an adposition phrase of the noun `spread`). The answers recounted
(tools/logic/live.pl recount): 22 changed, the 8 of the session and 14
lines the grammar reads now (4 of the first set, 10 of the second). Of
the 2 883 lines, 2 042 have an IR (1.194.0: 2 020) and 1 867 a Cocolog
(1 847); 841 have none; 435 rows are kept. With the answers, **the first
set 7 902 of 8 000 into the IR (98.8 %) and 7 828 into Cocolog (97.9 %)**
(1.194.0: 7 898 and 7 824), the second 15 257 and 15 156 (15 239 and
15 140); together 23 159 of the 24 000 (96.5 %) and 22 984 (95.8 %).

Not done: 98 lines of the first set with no IR, 743 of the second;
`even` as an adjective (`An even floor.`, which a row of it reads and
which then reads `Even atheists can be eschatologically minded.` with
`even` an adjective); a noun phrase of measure before an adjective (`He
is six feet tall.`, `Five feet tall.`); a denied existence whose noun
phrase holds an indefinite (`There was no time for a nap.`: the nap is
an individual of its facts, and the denial is refused); and the 1.194.0
list.

**1.194.0: `near` as an adverb and a verb, a front `as` before a noun, a
participle after an adverb, and 55 lines answered in the session** (the
owner, 2026-12-05: "Next").

1. `near` is an adverb of English (`The ship sailed near.` [adv(near)],
   `Don't shoot until they come near.`) and a verb (`They neared the
   town.` past(near(they, the(town)))): WordNet's chance read `neared`
   as a verb before, and with `near` in a table as an adverb the chance
   no longer reads it, so the verb has its row too.
2. A front `as` before an article's noun phrase is no front item when a
   noun comes next and no comma (ty_front_noun_next/3): with `near` an
   adverb, `As the wedding day drew near.` was `as the wedding` before a
   clause of the bare noun `day`. A noun phrase of `as` with no article
   (`As children they lived in Paris.`) stays a front item.
3. A participle after an adverb before a noun has the participle
   adjective's chance (ty_padj_mod/2): `A heavily constructed car.`
   np(car, sg, indef, [adv(heavily, constructed)]), `Glacially deposited
   material.`, `A smartly managed business.`; and two lines the grammar
   read as a clause with no subject are noun phrases now (`Linearly
   polarized radiation.`, `Volcanically created landscape.`). One line it
   reads wrong: `The much imitated arch and column compositions known as
   the Palladian motif.` is two noun phrases joined, `much imitated arch`
   and `column compositions known as ...`.
4. 55 LINES ANSWERED IN THE SESSION, as in 1.191.0: the coding assistant
   wrote the rows, the IR or the rewrite of each, and live mode took
   each through all of its checks by the stub; 21 of the first set (19
   with a Cocolog: `As the wedding day drew near.` sub(as, none, ...),
   `The evidence that smoking causes lung cancer is very compelling.`, `A
   Druze is permitted to conform outwardly to the faith of the unbelievers
   among whom he lives.`, `For all his bluster he is in essence a shy
   person.`, `He came dangerously close to falling off the ledge.` by a
   rewrite) and 34 of the second, all with a Cocolog (`Pelagic whaling.`
   with a row of `whaling`, `Spoon the sauce over the roast.` with a row
   of the verb `spoon`, `Paralysis is one of the sequelae of
   poliomyelitis.`). **No reader of meaning has checked these IRs**; 11
   of the tries were IRs the reader of 1.190.0 had refused, and none of
   the 55 is answered so. Some keep the sentence's words and shift its
   meaning a little (`Even before noon there was a considerable
   patronage.` written `before even noon`; `The costs of reducing hardness
   depend on the relative amounts of calcium and magnesium compounds that
   are present.` without `that are present`). TWO ROWS WERE TAKEN BACK
   with their answers: a row is the whole store's, and a row of a common
   word changes the reading of lines it was not written for. A row of
   `no` as a noun (for `His no was loud and clear.`) read `She is no
   more.` as `She is more no.` and took the denial out of `If the effort
   brings no compensating gain it is a waste.`; a row of `go` as a noun
   (for `It's my go.`) read `Raring to go.` with `to` an adposition. The
   recount found both; without them those lines are as at 1.193.0.
5. test/typology.pl's `reproduced` was red at 1.193.0: typology.pl's
   comment of ty_predeterminer's `less_than` was not in its copy in
   templates/template.pl, which typology_import(template) writes from it.
   The comment is mended, and never_and_names holds `Linearly polarized
   radiation.` to the noun phrase it is now.

COST: each language's bench is 1.193.0's, inference for inference
(test/typology.pl's near_and_participles and test/logic.pl's
near_at_level2 are the checks).

Counts. The grammar alone: the first set 7 269 into the IR and 7 207 into
Cocolog (1.193.0: 7 267 and 7 205), the second 14 134 and 14 021 (14 128
and 14 015); 0 lost on either, line by line, and 2 other lines read
otherwise (above). The answers recounted (tools/logic/live.pl recount):
61 changed, the 55 of the session and 6 lines of the second set the
grammar reads now: 4 by its new rules (`A heavily constructed car.`,
`Don't shoot until they come near.`) and 2 with a row the session gave
(`He took up the slack.` and `A gradual slack in output.` with the noun
`slack` of `Take up the slack.`). Of the 2 883 lines, 2 020
have an IR (1.193.0: 1 959) and 1 847 a Cocolog (1 789); 863 have none;
435 rows are kept (416). With the answers, **the first set 7 898 of
8 000 into the IR (98.7 %) and 7 824 into Cocolog (97.8 %)** (1.193.0:
7 877 and 7 806), the second 15 239 and 15 140 (15 199 and 15 100);
together 23 137 of the 24 000 (96.4 %) and 22 964 (95.7 %).

Not done: 102 lines of the first set with no IR, 761 of the second; a
copula with a time phrase after it (`He was on guard that night.`, `The
team was off form last night.`: 12 lines), which the grammar reads wrong
where it reads it (`He was happy last night.` is a copula of a noun
phrase `happy last night`) and the IR has no shape for; a time phrase
after a verb of no object (`He will come next week.` reads `next week` as
the object); `off` and `past` before a noun phrase after a verb that has
`off` as a particle (`The bump threw him off the bicycle.`); an adverb the
tables do not have as one, which no IR of the session can give (`Their
competitors went under.`, `He sat bolt upright.`: the writer writes no
adverb of no row); and the 1.193.0 list.

**1.193.0: `more` and `less` before `than` and a clause, `less than` before
a noun phrase** (the owner, 2026-12-05: "Next"). Some 30 lines of the two
sets with no IR have a comparative with a clause after `than`; the
grammar read `than` and a clause after a comparative adverb (`faster`,
`taller`), not after `more` or `less`.

1. `more` and `less` as a clause's adverb take `than` and a clause
   (ty_cmp_own/2, ty_than_clause_ahead/2): `He drank more than she did.`
   [adv(more), pp(than, cl(echo(clause(_, past, pos, pron(3, sg, f),
   none, []))))], `We export less than we import.`, `He had drunk more
   than he could carry.` pluperfect(than(more(drink(he)),
   that(could(carry(he))))). The clause goes to the words' end or a
   comma, its subject is a pronoun, a name or a definite noun phrase, and
   the words after `than` are no noun phrase: so `They offer more than one
   hundred channels.` stays more_than(NP), and `The strike lasted more
   than a month before it was settled.` is no `a month before it` that was
   settled.
2. `one hundred`, `one thousand`, `one million` and `one billion` are
   articles, as `two hundred` is: `They offer more than one hundred
   channels.` np(channel, pl, one_hundred, []), where the adjective
   one_hundred was (test/typology.pl's check of 1.164.0 holds the article
   now; the Cocolog is the same).
3. `less than` before a noun phrase, as `more than` (ty_predeterminer(
   english, less_than, [less, than]), less_than(T) at level 2): `He drank
   less than a liter.` past(drink(he, less_than(a(liter)))), `The course
   was less than a mile.` (no Cocolog yet: level 2 has no form of more_than
   or less_than as a copula's predicate or round an indefinite subject).
4. A copula reads a predeterminer's kind (such, more_than, less_than)
   only in a text with the row's first word ('$ty_words'): a third kind
   cost every copula one reading more, and `There was footprint evidence
   that he had been at the scene of the crime.` passed the measure's limit
   of 4 000 000 inferences (4 275 818; now 4 225 217, 1.192.0's 4 258 231).
5. Level 2 gives an echo of a modal or of a denial after `than` no form
   yet (lg_no(echo(modal))): its subject alone drops what it says (`He
   drank more than he could.` is no drink(he) more than he).

COST: each language's bench is 1.192.0's, inference for inference
(test/typology.pl's than_clauses and test/logic.pl's than_clause_at_level2
are the checks).

Counts. The grammar alone: the first set 7 267 into the IR and 7 205 into
Cocolog (1.192.0: 7 266 and 7 205), the second 14 128 and 14 015 (14 125
and 14 013); 0 lost on either, line by line, and 2 other lines read
otherwise (the article one_hundred). The answers recounted
(tools/logic/live.pl recount): 5 changed, each a line with no IR that the
grammar reads now (`They eat more than they should.`, `The course was
less than a mile.`, `He had drunk more than he could carry.`, `A prolix
lecturer telling you more than you want to know.`, `The winning goal came
with less than a minute left to play.`). Of the 2 883 lines, 1 959 have an
IR (1.192.0: 1 954) and 1 789 a Cocolog (1 786); 924 have none. With the
answers, **the first set 7 877 of 8 000 into the IR (98.5 %) and 7 806
into Cocolog (97.6 %)** (1.192.0: 7 876 and 7 806), the second 15 199 and
15 100 (15 195 and 15 097); together 23 076 of the 24 000 (96.2 %) and
22 906 (95.4 %).

Not done: 123 lines of the first set with no IR, 801 of the second; a
comparative whose clause after `than` is the adverb's only through a
particle or a participle (`The titles go by faster than I can read.`,
`The rate of change was faster than expected.`); more_than and less_than
as a copula's predicate or round an indefinite subject at level 2; an echo
of a modal at level 2; and the say-back of a predicate of one argument
whose name is a noun and a verb: `He drank.` is past(drink(he)), as `He
was a drink.` is, and is said back `He was a drink.` (level 2 gives the
two one form).

**1.192.0: `where` and `till` before a clause** (the owner, 2026-12-05:
"First finish 8k"). Of the 128 lines of the first set with no IR at
1.191.0, `where` and `till` before a clause stopped four; the grammar
had no subordinator of either.

1. `where` and `till` are subordinators of English
   (`ty_subordinator(english, where, [where])`, `till` with `til` read
   as it, `till` written), and kinds of level 2 (lg_sub_kind/1:
   where(Main, Clause), till(Main, Clause)): `Leave off where you
   started.` where(imperative(leave_off(you)), past(start(you))), `Wait
   till I get my hooks on him.` till(imperative(wait(you)), on(get(i,
   of(pl(hook), i)), he)), `Shop til you drop.`. `Where there's a will
   there's a way.` reads, and has no Cocolog yet: level 2 has no form of
   an existence on each side of a subordinator.
2. A `where` after a noun of place is read as the clause's subordinate
   clause, not yet as a relative clause of the noun: `She walked to a
   point where she could survey the whole street.` sub(where, walk(...
   to a point), survey(...)), which says where she walked to, not which
   point. And `Show me where the business was today.` is read wrong: the
   copula `was` with `today` as its predicate, where `where` is a
   question as the verb's object. No reader of meaning has checked these
   readings, as none has checked the other lines the grammar reads alone.

COST: two rows and two kinds; each language's bench is 1.191.0's
(test/typology.pl's where_and_till and test/logic.pl's where_at_level2
are the checks).

Counts. The grammar alone: the first set 7 266 into the IR and 7 205
into Cocolog (1.191.0: 7 260 and 7 200), the second 14 125 and 14 013
(14 113 and 14 002); 0 lost on either, line by line, and no other line
read otherwise. The answers recounted (tools/logic/live.pl recount):
29 changed -- 11 lines with no IR read by the grammar now (the `where`
and `till` lines, and lines 1.191.0's rows read: `He used a wad of cotton
to wipe the counter.`, `He said he was looking for the way out.`, and
`Was dead tired.` read poorly, `dead` an adverb of the clause, said back
`Was tired dead.`), 3 of the 1.191.0 lines whose refusal was withdrawn
given their Cocolog, and 16 answers whose Cocolog is now said back in the
general sentence (`An X-linked mutation.`: `Mutation holds for
a(x-linked(mutation)).`) where the stub runs had said it as English: the
say-back's read check with the saved IRs loaded does so with 1.190.0's
code too, in a plain process; the counts do not move. Of the 2 883
lines, 1 954 have an IR (1.191.0: 1 943) and 1 786 a Cocolog (1 774); 929
have none. With the answers, **the first set 7 876 of 8 000 into the IR
(98.5 %) and 7 806 into Cocolog (97.6 %)** (1.191.0: 7 872 and 7 800),
the second 15 195 and 15 097 (15 188 and 15 091); together 23 071 of the
24 000 (96.1 %) and 22 903 (95.4 %).

Not done: 124 lines of the first set with no IR, 805 of the second;
a free relative `what` (`He took what he wanted.`, `What he said was mostly bull.`: some
20 lines of the two sets, a row of `what` as a pronoun of things did not
read them); a comparative with a clause after `than` where the clause is
not the adverb's (`He had drunk more than he could carry.`, `The titles
go by faster than I can read.`: some 30 lines); `where` after a noun as
a relative clause.

## THE GOAL (the owner, 2026-11-24)

**The reasoning library translates all 8 000 sentences of
`lexicon/prose.txt` from English into the IR, and all of that IR into
Cocolog.** Every step is measured against it, both counts
(`tools/logic/prose.pl`, the tables below). At 1.181.0: 7 258 of the 8 000
read into the IR (90.7 %), 7 180 of those 7 258 into Cocolog (98.9 %);
at 1.180.0 and 1.179.0 7 242 and 7 165, at 1.178.0 7 236 and 7 155, at 1.177.0 7 219 and 7 139, at 1.176.0 7 212 and 7 133, at 1.175.0 7 210 and 7 131, at 1.174.0 7 206 and 7 128, at 1.173.0 7 203 and 7 120, at 1.172.0 7 197 and 7 102, at 1.170.0 and 1.171.0 7 192 and 7 089, at 1.169.0 7 171 and 7 066, at 1.168.0 7 165 and 7 053, at 1.167.0 7 155 and 7 045, at 1.166.0 7 144 and 7 034, at 1.165.0 7 131 and 7 022, at 1.164.0 7 114 and 7 006, at 1.163.0 7 100 and 6 989, at 1.162.0 7 080 and 6 960, at 1.161.0 7 054 and 6 931, at 1.160.0 7 045 and 6 916, at 1.159.0 7 027 and 6 900, at 1.158.0 7 018 and 6 891, at 1.157.0 7 006 and 6 876, at 1.156.0 7 000 and 6 870, at 1.155.0 6 988 and 6 852, at 1.154.0 6 964 and 6 832, at 1.153.0 6 938 and 6 806, at 1.152.0 6 927 and 6 798, at 1.151.0 6 885 and 6 755, at 1.150.0 6 875 and 6 736, at 1.149.0 6 838 and 6 701, at 1.148.0 6 818 and 6 681, at 1.147.0 6 786 and 6 633, at 1.146.0 6 724 and 6 572, at 1.145.0 6 682 and 6 533, at 1.144.0 6 641 and 6 496, at 1.143.0 6 600 and 6 466, at 1.142.0 6 538 and 6 408, at 1.141.0 6 441 and 6 316, at 1.140.0 6 441 and 6 287, at 1.139.0 6 388 and 6 220, at 1.138.0 6 388 and 6 162, at 1.137.0 6 323 and 6 102, at 1.136.0 6 257 and 6 046, at 1.135.0 6 257 and 5 992, at 1.134.0 6 257 and 5 944, at 1.133.0 6 241 and 5 931, at 1.132.0 6 203 and 5 894, at 1.131.0 6 174 and 5 869, at 1.130.0 6 151 and 5 856, at 1.129.0 6 130 and 5 841, at 1.128.0 6 073 and 5 785, at 1.127.0 5 854 and 5 571, at 1.126.0 5 837 and 5 549, at 1.125.0 5 829 and 5 549, at 1.124.0 5 814 and 5 544, at 1.123.0 5 633 and 5 371, at 1.122.0 5 100 and 4 872, at 1.121.0 5 060 and 4 841, at 1.120.0 5 060 and 4 796, at 1.119.0 5 047 and 4 783, at 1.118.0 5 017 and 4 755, at 1.117.0 5 002 and 4 741, at 1.116.0 4 977 and 4 717, at 1.115.0 4 932 and 4 678, at 1.114.0 4 918 and 4 664, at 1.113.0 4 897 and 4 648, at 1.112.0 4 771 and 4 525, at 1.111.0 4 677 and 4 437, at 1.110.0 4 652 and 4 422, at 1.109.0 4 640 and 4 413, at 1.108.0 4 640 and 4 389, at 1.107.0 4 580 and 4 360, at 1.105.0 and 1.106.0 4 479 and 4 275, at 1.104.0 4 456 and 4 256, at 1.103.0 4 405 and 4 209, at 1.102.0 4 405 and 4 206, at 1.100.0 and 1.101.0 4 377 and 4 179, at 1.99.0 4 358 and 4 165, at 1.98.0 4 325 and 4 141, at 1.96.0 and 1.97.0 4 295 and 4 111, at 1.95.0 4 243 and 4 063, at 1.94.0 4 218 and 4 040, at 1.93.0 4 167 and 3 990, at 1.92.0 4 129 and 3 954, at 1.91.0 4 108 and 3 933, at 1.90.0 4 055 and 3 884, at 1.88.0 and 1.89.0 3 952 and 3 789, at 1.87.0 3 849 and 3 704, at 1.86.0 3 644 and 3 508, at 1.84.0 and 1.85.0 3 550 and 3 415, at 1.83.0 3 268 and 3 155, at 1.82.0 3 118 and 3 015, at 1.81.0 2 813 and 2 723, at 1.80.0 678 and 609. The two goals below are its two halves: the first
the IR, the second Cocolog.

**What blocks the rest** (measured at 1.96.0, `typology_coverage/4`'s
words and probes that change each sentence a known way): of the 3 705
sentences not read, 2 312 have a word no table has (at 1.86.0 the
commonest were `as` 126, `there` 69, `up` 68, `than` 53, `could` 48,
`more` 47, `very` 46, `one` 45, `two` 44, `many` 43; `very` is a word of
every template since 1.90.0, `up` a particle since 1.94.0), and the other
1 393 have every word in a table and a structure level 1 does not read.
Of those 1 393, 612 read with one word taken out, and the word says what
blocks. THE LARGEST SHAPE IS STILL A WORD THAT IS AN ADJECTIVE'S: taken
out it reads 81, and 24 more with a word that is an adjective's or a
noun's (102 at 1.95.0), of four shapes in the 102 of 1.95.0, counted by
their words, and since 1.96.0 an adjective phrase alone too (`Liable to
diabetes.`, `Glad to help.`, `Unwilling to face facts.`, 9 of the 19
that read with `to` taken out):
an adjective that completes an object (15: `They considered colonialism
immoral.`, `She made her wishes explicit.`), a copula verb other than
`be` (15: `The situation became ugly.`, `He remained faithful to his
wife.`; 25 of all the sentences not read at 1.94.0 are read with the verb
made `was` or `is`), an adjective with a capital letter that WordNet has
in small letters too, or that is a name (13: `A gorgeous Victorian
gown.`), and `still`, `only` or `just` (11: `The building is still
unfinished.`; 40 of all the sentences not read at 1.94.0 are read with
one of twelve such adverbs taken out). The adverb reads 36, and 8 more
with a word that is an adverb's or an adjective's: 16 of the 44 between
the subject and a verb that ends in -ed or -s (`The detective carefully
lifted some fingerprints from the table.`), the rest after the verb (`She
was crying quietly.`) or before an adposition phrase (`She was madly in
love.`); 36 and 9 at 1.96.0. A word that is a verb's reads 11 (27 at
1.95.0, the infinitive's verb most of them), a noun's or a verb's 6 (27),
a noun's 24. The other words of grammar (398): `the` 50, `all` 25, `of`
20 (`His declaration of innocence.`), `to` 19 (24 at 1.95.0: an
adjective phrase alone, `Glad to help.`, or a stranded `to`, `Several
matters to attend to.`), the passive's words (56 with `is`, `are`, `was`,
`were` or `be` taken out), and the particles left, `up` 8 and `out` 7: a verb with no row of it (`The music surged up.`), a particle
after the object (`They moved the meeting date up.`) or a passive
(`Knocked out by doped wine.`). Through 1.80.0 the largest gap was the noun phrase alone,
2 130 sentences of the 4 451 with every word known (`A heavy coat.`),
which 1.81.0 reads; then the commands, 397 read with `You` before them
(`Construct a proof.`), which 1.82.0 reads; then the noun phrase with an
adposition phrase after its noun, at least 170 read with `He sees` before
them (`An award for bravery.` with `for`; 150 with the adpositions level
1 has), which 1.83.0 reads; then the prepositions, 346 read with each
one no row had changed to `in` (`for` 106 of them, `at` 32, `into` 30),
which 1.84.0 reads (282); then a verb with no subject, 107 read with `He`
before them (`Took the joke well.`), which 1.86.0 reads (94); then a noun
before a noun, 138 read with a noun taken out and 79 more with a word
that is a noun's or a verb's (`Black leather jackets.`), which 1.87.0
reads (205); then an adjective with an adposition phrase, 159 read with
an adjective's word taken out (`The movie is unsuitable for children.`),
of which 1.88.0 reads the copula's (103); then an adverb before an
adjective, 103 read with an adverb's word taken out (`She was incurably
optimistic.`), which 1.90.0 reads (103); then an adjective after its
noun with an adposition phrase, 46 read with an adjective's word taken
out (`A calyx adnate to the ovary.`), which 1.91.0 reads (53); then an
adjective with a capital letter, 31 read with the word lowered (`The
Guyanese capital.`), which 1.92.0 reads (21); then `of` before a noun
with no article, 45 read with `of` taken out (`The incarnation of
evil.`), which 1.93.0 reads (38); then a verb with a particle, 59 read
with the particle taken out (`The mayor threw out the first ball.`, `Set
up an experiment.`), which 1.94.0 reads (51); then the infinitive, 167
read with `to`, its verb and the words after them taken out, some 75 of
them a verb's object (`He tried to catch her eye.`), which 1.95.0 reads
(25: the rest have another block inside the infinitive); then the
infinitive after a noun, an adjective and an object, and of purpose
(`A knowing attempt to defraud.`, `He is glad to help.`, `Pressure causes
plantar warts to develop a painful callus.`, `He used pressure to stop
the bleeding.`), which 1.96.0 reads (52); then the passive (`The pass
was fumbled.`, `The game was interrupted by a brief shower.`), which
1.98.0 reads (30: of the 40 read with the passive made the active's past,
the rest have an object complement, `His landscapes were deemed the acme
of beauty.`, an adverb inside the verb's words, `The area is well
populated.`, or the passive in a relative clause); then an adverb
inside or before the verb's words and the passive in a relative clause,
with no subject and in an infinitive (`He promptly forgot the address.`,
`The area is well populated.`, `Was easily confused.`, `The washing
machine needs to be serviced.`), which 1.99.0 reads (33); then an
object's complement, active and passive (`They considered colonialism
immoral.`, `His landscapes were deemed the acme of beauty.`), which
1.100.0 reads (19: 8 more begin with an adjunct before the subject, `In
England they call a fender a wing.`, which level 1 does not read yet);
then the progressive (`Pigs were wallowing in the mud.`, 25 read when
made simple), which 1.102.0 reads (28); then an adposition phrase alone
(`In direct sunlight.`, 47 read after `The dog sleeps`, of 156 unread
sentences that begin with an adposition), which 1.104.0 reads (51), and
an adposition phrase before the subject (`In England they call a fender
a wing.`, 15 read with the phrase put at the end, and 10 more with an
adverb first, `Suddenly she felt a sharp pain in her side.`), which
1.105.0 reads (23).

Cocolog into English goes two ways: the translator's round trip for the
logic form (`logic_write/3`), and since 1.80.0 the explainer for a
program (`explain.pl`, lesson 08): cocolog's `library(tensor_expr)`, 217
clauses, every goal of 177 explained or the text's own, the other 40
naming `library(torch)`'s predicates as terms. Since 1.85.0 it says the
role of each argument of a predicate before its first clause -- a goal
it calls, an input, an output, either, a term (`area/3 takes three
arguments: W, an input; H, an input; and A, an output.`) -- from a
meta_predicate declaration, a mode comment or the clauses; the 41
arguments `library(tensor_expr)`'s 17 mode comments name are all
inferred as the comments say, with the comments unread. 1.85.0 adds no
sentence to either count of the goal.

**Meaning before coverage** (1.89.0, after the review of 2026-11: "make
the pipeline semantically trustworthy"): a count translated is not a
count right, so a step may correct meanings and add no sentence. 1.89.0
does: a text's individuals are each its own (`Something is red.
Something is blue.` is red(something), blue(something_2); `John sees a
dog. Mary sees a dog.` two dogs, a(dog) and a(dog, 2); `A dog sees a
dog.` see(a(dog), a(dog, 2)); through 1.88.0 one thing, one dog, and a
dog that sees itself), and a pronoun after a generic sentence is generic
too (`A dog barks. It sleeps.` two rules of every dog; through 1.88.0 a
rule and a fact of one dog). No sentence of the 8 000 changed (none says
one indefinite name twice); test/logic.pl's `meanings_apart` holds twelve
texts that look alike and mean apart. The review's quantifier example is
right as it stands: `Something is mortal.` is a fact of one thing,
mortal(something), and `Something is mortal if it is human.` a rule, as
the controlled reading (Attempto's) makes `something ... it` in an if
clause any thing. Still open: negation and `no` at level 2 (8 and 10
sentences of the reasons below at 1.89.0; `this` and `that` are constants
since 1.121.0), and the Cocolog reader keeps
no variable names or places yet (TRANSLATOR-PLAN.md).

## The first goal: English, all of it

**The goal** (the owner, 2026-11-23): English as one complete template,
so that the IR of any English text can be got from it.

**The measure** is `lexicon/prose.txt`, WordNet's 8 000 example sentences
(real English of 2 to 20 words). `tools/typology/coverage.pl` reads them
all (`typology_coverage/4`) and prints the count read into an IR and the
commonest words no table has. test/typology.pl's `english_coverage` holds
the count to the last one below.

| version | read | of 8 000 | what moved it |
|---|---|---|---|
| 1.55.0 | 215 | 2.7 % | the start: 5 285 sentences have a word no table has, and 2 500 have no unknown word but a structure the grammar has not |
| 1.56.0 | 250 | 3.1 % | the English nouns in the class design: 20 078 nouns, from the vocabularies and `lexicon/` |
| 1.57.0 | 278 | 3.5 % | the English verbs in the class design: 3 835 regular verbs, 217 irregular ones (`do` stays a word of grammar) |
| 1.58.0 | 428 | 5.4 % | the English adjectives and adverbs, one fact each: 17 703 adjectives, 1 081 adverbs, from `lexicon/` and the vocabularies |
| 1.59.0 | 436 | 5.5 % | coordination, first part: noun phrases and two clauses joined by `and`, `or`, `but` |
| 1.60.0 | 438 | 5.5 % | coordination, second part: the verbs of one subject (`same`) |
| 1.61.0 | 442 | 5.5 % | coordination, third part: adjectives and adverbs joined inside a phrase |
| 1.65.0 | 673 | 8.4 % | the subordinate clause of if, when and because, before or after its main clause |
| 1.64.0 | 661 | 8.3 % | the bare singular noun (`likes music`, `Helium is monatomic.`): no person, no animal, no adjective's word |
| 1.63.0 | 498 | 6.2 % | the determiners (every, each, all, some, no, any, this, that) and the quantifier pronouns (`something`, `everyone`, `nothing`, `this` alone) |
| 1.62.0 | 456 | 5.7 % | names: a word with a capital that no table has, and 10 568 English names of rows (the census, WordNet's places, Apertium); a first word is a name only by a row |

At 1.55.0 the commonest words no table has are words of grammar, not
nouns: `and` 451 times, `by` 154, `as` 126, `out` 95, `this` 95, `all` 92,
`into` 79, `there` 69, `up` 68, `but` 67, `than` 53, `some` 50, `could` 48,
`more` 47, `very` 46, `one` 45, `two` 44, `many` 43, `every` 36, `or` 36,
`must` 29.

At 1.58.0, with the four kinds of words in, 2 255 words no table has, and
the commonest are still words of grammar (`and` 451, `by` 154, `as` 126):
step 3 is next.

**The design of a template: the classes first, then the items** (the
owner, 2026-11-23). In each part of a language the template defines the
classes and their rules first, then each item is put in a class, and
only an irregular item is defined one by one. The fewest facts: one fact
a class, one fact a regular item, and one fact an irregular item, which
gives all its irregular parts (its past, its participle, its future, ...)
and takes the rest from its class.

    ty_noun_class(english, regular, [''-s, s-ses, x-xes, ch-ches, sh-shes, y-ies, ay-ays, ...]).
    ty_noun_in(english, house, none, inanimate, house, regular).        % a regular noun
    ty_noun(english, child, none, person, child, children).             % an irregular noun
    ty_conjugation(english, regular, [present(sg)-[''-s, ...], past(sg)-[''-ed, e-ed, y-ied, ...], ...]).
    ty_verb_in(english, walk, walk, regular).                           % a regular verb
    ty_irregular_verb(english, see, see, regular, [past(sg)-saw, participle-seen]).

The regular items are in a file of their kind beside the template
(`templates/english-nouns.pl`, `-verbs.pl`, `-adjectives.pl`,
`-adverbs.pl`), the classes and the irregular items in the template
itself, and `typology_load/1` makes the forms from the rules. For
English a word's meaning is the word: no translation table.

**The steps:**

1. The measure (1.55.0).
2. The English words in the class design, from `lexicon/` (8 915 nouns,
   3 616 verbs, 16 706 adjectives, 1 149 adverbs) and the vocabularies'
   English meanings: the nouns, then the verbs, then the adjectives and
   the adverbs, one version each (done: 1.56.0 to 1.58.0).
3. The words of grammar, each with its grammar and its IR shape, the
   commonest first by the measure: coordination (`and`, `or`, `but`), the
   other adpositions, the determiners and quantifiers, the numbers, the
   modal verbs, `there is`, the particles (`out`, `up`), the adverbs of
   degree (`very`), comparison (`than`, `more`), and the verbs' objects
   (whether a verb takes one: `lexicon/`'s `vt` and `vi`), with `do` as a
   main verb: until then `do` is a word of grammar only, or `Yes, he
   does.` reads as the verb `do` with no object too.
   Coordination is three versions: 1.59.0 the noun phrases and two
   clauses (done); 1.60.0 the verbs of one subject (done: `The boy sleeps
   and sees the dog.`; `They stood on high and observed the countryside.`
   waits for `on high`); 1.61.0 the adjectives and the adverbs inside a
   phrase (done: `vexed and troubled times`, `slowly and quietly`). Nouns
   under one article (`the corn and tomatoes`) are not done: they change
   the noun's own slot of the IR. Of the 215 sentences of the measure that
   only a conjunction stopped at 1.58.0, 14 read at 1.61.0; most of the
   others need a structure that is no coordination: a phrase with no verb
   (`An animated and expressive face.`), an imperative, a bare singular
   noun (`Helium is monatomic.` is not read either).
   Since 2026-11-24 the rest of step 3 takes its items in the order the
   translator needs them (the second goal, below): names (done: 1.62.0),
   then the determiners and the quantifiers (done: 1.63.0), then the bare
   noun (done: 1.64.0); then the
   `if` clause of step 4 (done: 1.65.0, with `when` and `because`). The determiners and the quantifiers read 42 more,
   about four of them false (`He is no better today.`, `All mammals except
   monotremes ...` with `except` a verb). Names read 14 more sentences of the measure;
   with every unknown first word a name they read 45, 31 of them false.
   Of the 14, four are still false: a row's name that is a common word
   too, at the start (`Snow blanketed the fields.`, `Rusty deposits.`,
   `Vital signs.`, `Faith is his anchor.`); the word is the first reading
   where the grammar reads it, so the bare noun and the phrase with no
   verb will read these.
4. The structures: the subordinate clause (`that`, `if`, `when`,
   `because`), the infinitive, the gerund, the passive (done: 1.98.0, 30
   more; 1.99.0, 14 more with an adverb, in a relative clause, with no
   subject or in an infinitive), the object complement (done: 1.100.0, 19
   more), the progressive (done: 1.102.0, 28 more; the progressive
   passive, `is being built`, 1.103.0, none among the 8 000), the imperative;
   the noun phrase alone (done: 1.81.0, `phrase(NP)`: 2 135 sentences more),
   the adposition phrase alone (done: 1.104.0, `phrase(pp(Prep, NP))`: 51 more),
   the adjunct before the subject (done: 1.105.0, 23 more);
   the words of grammar as rows (done: 1.107.0, 101 more: the closed
   adverbs, the numbers and the quantifiers);
   the modals and the short forms of not (done: 1.108.0, 60 more: `can`,
   `must`, `ought to`, `doesn't`, `couldn't`), and their negation at level
   2 (done: 1.109.0, 24 more into Cocolog: `is_not(Atom)`);
   the short forms of a pronoun and a verb (done: 1.110.0, 12 more: `he's`,
   `it's`, `that's`, `you'll`, `we're`);
   a noun phrase's existence (done: 1.111.0, 25 more: `There were millions
   of flies.`, `exist(T, P, NP)`);
   a bare noun with a modifier before it, its word an adjective's too
   (done: 1.112.0, 94 more: `Humid air.`, `Artists like north light.`);
   an adjective phrase alone, and a person's bare noun in a phrase alone
   (done: 1.113.0, 126 more: `Potentially useful.`, `Tragic hero.`);
   `as`, an adposition and a word before a clause (done: 1.114.0, 21 more:
   `They used umbrellas as shades.`, `Meek as a mouse.`);
   `one's` (done: 1.115.0, 14 more: `Catch one's breath.`);
   a name with its article (done: 1.116.0, 45 more: `The Earth is an
   ellipsoid.`, `The valley of the Rhone.`);
   a verb with two objects (done: 1.117.0, 25 more: `He gave the customer
   a demonstration.`, `They wished him Godspeed.`);
   `all` before a definite noun phrase (done: 1.118.0, 15 more: `All the
   world loves a lover.`, `He paid all his bills by check.`);
   a possessed head with its own possessive pronoun (done: 1.119.0, 30
   more: `His love of music.`, `His plan of attack was misguided.`);
   the comparative (done: 1.120.0, 13 more: `His second marriage was
   happier than the first.`, `The water is colder.`; `John is taller than
   Mary.` taller(john, mary));
   a noun phrase with a demonstrative at level 2 (done: 1.121.0, 45 more
   into Cocolog: `This matrix is idempotent.` idempotent(this(matrix)),
   `He was familiar with those roads.` past(with(familiar(he),
   that(pl(road)))));
   a linking verb with its complement (done: 1.122.0, 40 more: `The
   witness remained silent.` past(remain(the(witness),
   silent(the(witness)))), `Get ready.`, `The arrow went wide of the
   mark.`);
   every noun, verb and adverb WordNet's index names, for a word no other
   table has (done: 1.123.0, 533 more: `Scald the milk.`, `Glaciers move
   tardily.`, `The cancer had metastasized.`);
   every adjective of WordNet's index, and words of any length (done:
   1.124.0, 181 more: `Uncompromising honesty.`, `It grew
   geometrically.`);
   such before an indefinite noun phrase and `such as` (done: 1.125.0, 15
   more: `He is such a baby.`, `A professional field such as law.`);
   a reflexive pronoun where an object or an adposition's object stands
   (done: 1.126.0, 8 more: `She expressed herself pithily.`, `Perfectly
   poised and sure of himself.`);
   a number after the article, `of` before a pronoun, `oneself`, an
   emphatic reflexive and an adjective alone as a group subject (done:
   1.127.0, 17 more: `The two lovers killed themselves in a suicide
   pact.`, `Look on the bright side of it.`), and a reflexive at level 2
   (done: 1.127.0);
   every hyphenated word WordNet knows (done: 1.128.0, 219 more: `A
   low-level job.`, `The river runs cross-country.`);
   a dash between two sentences, a hyphenated word no table has, a group
   after an adposition and as an object, joined group adjectives, an
   emphatic subject of every verb, and `of` after a verb (done: 1.129.0,
   57 more: `That intangible thing--the soul.`, `A well-wired house.`,
   `The letter consisted of three short lines.`);
   `up`, `down`, `out` and `off` as an adverb or an adposition, `all`
   before a singular noun, and a word that is another noun's plural too
   read as the plural first (done: 1.130.0, 21 more: `The music surged
   up.`, `The engine chugged down the street.`, `All due respect.`);
   `most`, `still` and `only` grading an adjective, and `only` before a
   noun phrase (done: 1.131.0, 23 more: `A most persuasive speaker.`,
   `The building is still unfinished.`, `He gave only a crumb.`);
   a copula with no subject, `of` first in an adposition phrase alone and
   in a copula's predicate, and an infinitive alone (done: 1.132.0, 29
   more: `Was quick to make friends.`, `Of noble birth.`, `The ceremony
   was of short duration.`, `To face a problem squarely.`);
   a capital word inside a sentence read as a noun's or an adjective's
   word in small letters, where nothing else reads (done: 1.133.0, 38
   more: `A Pyrrhic victory.`, `The Julian calendar.`);
   `but` joining two adjectives or two adverbs, as `and` joins them, and
   `Don't` before a command (done: 1.134.0, 16 more: `An intelligent but
   argumentative child.`, `His shooting was slow but accurate.`, `Don't
   overload the car.`);
   the imperative (done: 1.82.0, the tense `imperative`: 305 more).

The other five languages take the class design after English. Since
1.97.0 an infinitive as a verb's object and one of purpose are read and
written in Spanish, Italian, French and German too (`El niño quiere ver
al perro.`, `El niño empieza a ver al perro.`, `Il ragazzo tenta di
vedere il cane.`, `Der Junge versucht den Hund zu sehen.`, `Le garçon dort
pour voir le chien.`), and English's infinitive goes into them (`The boy
wants to see the dog.` is `El niño quiere ver al perro.`). Not yet: the
infinitive after a noun, an adjective or an object in those four,
German's bare infinitive after `wollen` (`Der Junge will den Hund
sehen.`, no wollen row yet), and Persian, which says the subjunctive
where English says an infinitive (`پسر می‌خواهد سگ را ببیند.`). Since
1.101.0 the passive is read and written in Spanish, Italian, French and
German (`La niña fue vista.`, `La ragazza fu vista dal ragazzo.`, `Les
filles ont été vues.`, `Das Mädchen wurde vom Jungen gesehen.`): rows of
pass(T), the participle agreeing with the subject in the three that say
participle(subject), German's at the clause's end; and a passive of any
of them is its active at level 2 (`El perro fue visto por el niño.` is
past(see(the(boy), the(dog))), in German `Der Junge sah den Hund.`). Not
yet: Persian's passive (no participle row), and a Spanish
or Italian participle that is a noun too reads first as the noun (`La
niña fue vista por el niño.` is the girl going to a sight, its passive a
later reading). Since 1.106.0 the Italian and German perfect passive
too (`La ragazza è stata vista dal ragazzo.`, `Das Mädchen ist vom
Jungen gesehen worden.`, `das Mädchen, das gesehen worden ist`), the
active's perfect at level 2. Since 1.104.0 an adposition phrase alone is read and
written in all six (`En la casa grande.`, `Nella casa grande.`, `Im
großen Haus.`).

## The second goal: English and Cocolog

**The goal** (the owner, 2026-11-24): a translator between English and
Cocolog in the two directions, through a shared IR, with other languages
added later as templates. `TRANSLATOR-PLAN.md` is its plan: two levels of
IR (the typology IR, and a logic form that rules make from it), the
Cocolog template, the steps and the first milestone.

The two goals are one line of work. The translator needs names, the
determiners and the quantifiers, the bare noun and the `if` clause, and
the measure needs them too: `all` is in it 92 times, `some` 50, `every`
36. `reason.pl` stays as it is until the logic form reads all of its
sentences.

**Where it stands:** names (1.62.0), the determiners and the quantifiers
(1.63.0), the bare noun (1.64.0) and the `if` clause (1.65.0) at level 1,
and level 2, the logic form (1.66.0, `logic.pl`): the seven sentences of
the milestone read into the plan's logic forms. The Cocolog template
(1.67.0, `templates/cocolog.pl`) writes each form as Cocolog and reads it
back to the same form, and the program written from English runs. Cocolog
is said in English again (1.68.0, `logic_write/3`), so the first
milestone is complete: the two round trips keep the logic form.

**The second measure** (1.69.0) is `lexicon/logic.txt`: 179 English
sentences, each with the Cocolog it says, written by hand.
`tools/logic/measure.pl` counts how many give that Cocolog (their first
logic form, compared as items) and how many of the Cocolog texts are
said in English that reads back to them (`logic_write/3`, a sentence a
group); test/logic.pl's `measure` holds the counts to the last row.

| version | right | of all | kept | what moved it |
|---|---|---|---|---|
| 1.69.0 | 86 | of 104: 82.7 % | 94 | the start. The 18 misses: 7 unread (a verb of three, a comparative, a possessor, `Tweety`, `Whom`, `fed`), 3 relative clauses in a rule, 2 objects that are no constant, 2 pronouns of a clause first, 1 adjunct, 1 adposition phrase, 1 `which`, 1 question word as the object. The 10 not kept are the general sentence's: a predicate of no word or of three, a query of two atoms or of an object |
| 1.70.0 | 102 | of 120: 85.0 % | 110 | the tenses: 16 sentences more (the past, the future, the perfect, the pluperfect), all right and kept; the 18 misses as before |
| 1.71.0 | 116 | of 132: 87.9 % | 124 | the adjuncts and an adposition phrase as a predicate: 12 sentences more, all right and kept, and `John lives in Paris.` (its Cocolog now in(live(john), paris), the form 1.71.0 chose) and `The book is on the table.` right; 16 misses |
| 1.72.0 | 127 | of 143: 88.8 % | 135 | the pronouns: 11 sentences more, all right and kept -- alone a pronoun is a constant of its own (`He sleeps.` is sleep(he)), in a text of several sentences the noun phrase it refers to (`John sleeps. He dreams.` is sleep(john), dream(john)); 16 misses |
| 1.73.0 | 137 | of 153: 89.5 % | 145 | the possessors: 10 sentences more, all right and kept -- the possessed and its possessor one constant (`His dog sleeps.` is sleep(dog_of_he), `the edge of the bed` and `the bed's edge` edge_of_the_bed); 16 misses |
| 1.74.0 | 145 | of 161: 90.1 % | 153 | the indefinite objects: 8 sentences more, all right and kept -- in a statement an individual (`He received a letter.` is letter(a_letter), receive(he, a_letter)), in a question or a condition a variable (`Who sees a dog?` is see(X, Y), dog(Y)); `The cat eats fish.` and `Cats eat fish.` now read an individual of the bare plural object, where the hand-written Cocolog says the kind (fish): 16 misses |
| 1.75.0 | 153 | of 169: 90.5 % | 161 | the plural definite noun phrases: 8 sentences more, all right and kept -- a constant of the group, the English plural word (`The rebels salted the fields.` is salt(the_rebels, the_fields), `His hands are cold.` cold(hands_of_he)); 16 misses |
| 1.76.0 | 153 | of 169: 90.5 % | 161 | the constants are terms (the(dog), the(pl(rebel)), a(dog), of(dog, john)): the hand-written Cocolog of the measure took the new form, and every count is 1.75.0's |
| 1.77.0 | 163 | of 179: 91.1 % | 171 | the indefinite noun phrases: 10 sentences more, all right and kept -- an individual wherever a statement says it (an adjunct's, a possessor, a possessed), its term a(T) with its adjectives and number (`Some dogs bark.` is dog(a(pl(dog))), `John sees a big dog.` dog(a(big(dog))): those two lines of the measure took the new form); 16 misses |
| 1.78.0 | 175 | of 189: 92.6 % | 181 | the nouns of relation: 10 sentences more, all right and kept, and `John is Mary's father.` and `Mary is the mother of John.` right (father(john, mary), mother(mary, john): level 1 reads a name as a possessor since 1.78.0); 14 misses |
| 1.79.0 | 183 | of 197: 92.9 % | 189 | `when`: 8 sentences more, all right and kept -- in the present a rule (`John sleeps when Mary sings.` is sleep(john) :- sing(mary)), in a tense a link of the two atoms (`John slept when Mary sang.` is when(past(sleep(john)), past(sing(mary)))); 14 misses |
| 1.81.0 | 194 | of 208: 93.3 % | 200 | a noun phrase alone: 11 sentences of lexicon/prose.txt more, all right and kept -- its noun and its adjectives said of its term (`A heavy coat.` is coat(a(heavy(coat))), heavy(a(heavy(coat)))), and said back as the phrase; the Cocolog reader takes no adverb on a copula's atom (good(good(taste)) is `Good taste.`); 14 misses, 1.80.0's |
| 1.82.0 | 203 | of 217: 93.5 % | 209 | the commands: 9 sentences of lexicon/prose.txt more, all right and kept -- the imperative a tense of the atoms, the subject you (`Mince the garlic.` is imperative(mince(you, the(garlic)))); 14 misses, 1.80.0's |
| 1.83.0 | 214 | of 228: 93.9 % | 220 | a noun phrase with an adposition phrase after its noun: 11 sentences more, 10 of them lexicon/prose.txt's, all right and kept -- one constant, the adposition's term inside the(...) or a(...) (`The house on the hill is old.` is old(the(on(house, the(hill))))); 14 misses, 1.80.0's |
| 1.84.0 | 225 | of 239: 94.1 % | 231 | the other prepositions: 11 sentences more, all right and kept -- a predicate of two as in/2 is, round the atom (`He slept during the storm.` is past(during(is_sleep(he), the(storm)))), after `is` (`The book is at the station.` at(the(book), the(station))) or inside a constant (a(for(large(turnout), the(meeting)))); 14 misses, 1.80.0's |
| 1.86.0 | 235 | of 249: 94.4 % | 241 | a clause with no subject: 10 sentences of lexicon/prose.txt more, all right and kept -- its subject the constant someone (`Took the joke well.` is past(well(take(someone, the(joke))))), said back as `Someone took the joke well.`; 14 misses, 1.80.0's |
| 1.87.0 | 245 | of 259: 94.6 % | 251 | a noun before a noun: 10 sentences of lexicon/prose.txt more, all right and kept -- the predicate nn(Modifier, Thing) of the thing's term, and nn(M, X) inside a term (`A treasure hunter.` is hunter(a(nn(treasure, hunter))), nn(treasure, a(nn(treasure, hunter))); `The patient is on life support.` on(the(patient), nn(life, support))), said back as the compound; 14 misses, 1.80.0's |
| 1.88.0 | 255 | of 269: 94.8 % | 261 | an adjective with an adposition phrase: 10 sentences of lexicon/prose.txt more, all right and kept -- the adjective's atom inside the phrase, as a clause's adjunct is round its verb's (`The book was full of errors.` is error(a(pl(error))), past(of(full(the(book)), a(pl(error)))); `All men are equal before the law.` before(equal(X), the(law)) :- man(X)); 14 misses, 1.80.0's |
| 1.90.0 | 265 | of 279: 95.0 % | 271 | an adverb that grades an adjective: 10 sentences of lexicon/prose.txt more, all right and kept -- the adverb round the adjective's atom, and round its wrap inside a term (`The product is commercially available.` is commercially(available(the(product))); `A dimly lit room.` room(a(dimly(lit(room)))), dimly(lit(a(dimly(lit(room))))); `They envied her naturally curly hair.` past(envy(they, of(naturally(curly(hair)), she)))); 14 misses, 1.80.0's |
| 1.91.0 | 275 | of 289: 95.2 % | 281 | an adjective with an adposition phrase in a noun phrase: 10 sentences of lexicon/prose.txt more, all right and kept -- the adjective with its phrase in the term, A(T, Prep, X), and said of the term as a copula's phrase is (`A calyx adnate to the ovary.` is calyx(a(adnate(calyx, to, the(ovary)))), to(adnate(a(adnate(calyx, to, the(ovary)))), the(ovary)); `A house aglow with lights.` adds the lights' individual, light(a(pl(light)))); 14 misses, 1.80.0's |
| 1.92.0 | 285 | of 299: 95.3 % | 291 | an adjective with a capital letter: 10 sentences of lexicon/prose.txt more, all right and kept -- the adjective's atom the small word, as any adjective's (`The Guyanese capital.` is capital(the(guyanese(capital))), guyanese(the(guyanese(capital)))), and the English template puts its capital back (`He left an indelible mark on the American theater.`); 14 misses, 1.80.0's |
| 1.93.0 | 295 | of 309: 95.5 % | 301 | a bare noun after `of` whose word is an adjective's too: 10 sentences of lexicon/prose.txt more, all right and kept -- the noun a constant of its own inside the possessed's term, as any bare noun is (`The incarnation of evil.` is incarnation(of(incarnation, evil)); `He felt a stream of air.` stream(a(of(stream, air))), past(feel(he, a(of(stream, air))))); 14 misses, 1.80.0's |
| 1.94.0 | 305 | of 319: 95.6 % | 311 | a verb with a particle: 10 sentences of lexicon/prose.txt more, all right and kept -- the verb one predicate, named by its meaning (`The mayor threw out the first ball.` is past(throw_out(the(mayor), the(first(ball)))); `An opportunity opened up.` opportunity(a(opportunity)), past(open_up(a(opportunity)))); 14 misses, 1.80.0's |
| 1.95.0 | 315 | of 329: 95.7 % | 321 | an infinitive as a verb's object: 10 sentences of lexicon/prose.txt more, all right and kept -- the infinitive a term to(Atom), its atom said of the clause's own subject (`He tried to catch her eye.` is past(try(he, to(catch(he, of(eye, she))))); `The company tried to project an altruistic image.` past(try(the(company), to(project(the(company), a(altruistic(image)))))), the image a term and no fact); 14 misses, 1.80.0's |
| 1.96.0 | 325 | of 339: 95.9 % | 331 | the infinitive after a noun, an adjective and an object, and of purpose: 10 sentences of lexicon/prose.txt more, all right and kept -- an adjective's and an object's infinitive the second argument to(Atom) (`She is liable to forget.` is liable(she, to(forget(she))); `A flaw caused the crystal to shatter.` flaw(a(flaw)), past(cause(a(flaw), to(shatter(the(crystal)))))), a noun's a constant to(Noun, Atom), its atom said of someone (`A foursquare refusal to yield.` refusal(a(to(foursquare(refusal), yield(someone))))), one of purpose to(Atom, Atom2) (`They dug a pit to bury the body.` past(to(dig(they, a(pit)), bury(they, the(body))))); the line of `He tried to find out by indirection.` now past(try(he, to(by(find_out(he), indirection)))), the adjunct the infinitive's; 14 misses, 1.80.0's |
| 1.97.0 | 325 | of 339: 95.9 % | 331 | the infinitive in the other languages: no line of the measure changes, as no English reading does |
| 1.98.0 | 335 | of 349: 96.0 % | 341 | the passive: 10 sentences of lexicon/prose.txt more, all right and kept -- its active's atom, the agent `by NP' its subject, else someone (`The pass was fumbled.' is past(fumble(someone, the(pass))); `The game was interrupted by a brief shower.' shower(a(brief(shower))), past(interrupt(a(brief(shower)), the(game))); `He had been trained rigorously by the monks.' pluperfect(rigorously(train(the(pl(monk)), he)))), an object's infinitive the patient's (`He was licensed to carry a weapon.' past(license(someone, to(carry(he, a(weapon)))))); back into English each is the active (`Someone fumbled the pass.') |
| 1.99.0 | 345 | of 359: 96.1 % | 351 | an adverb inside or before the verb's words, and a passive infinitive: 10 sentences of lexicon/prose.txt more, all right and kept -- the adverb the clause's first adjunct, said of its atom as any adverb is (`He promptly forgot the address.' is past(promptly(forget(he, the(address)))); `His name has long been forgotten.' perfect(long(forget(someone, of(name, he))))), a passive infinitive's patient the clause's subject (`The washing machine needs to be serviced.' need(the(nn(washing, machine)), to(service(someone, the(nn(washing, machine)))))); back into English the adverb after the object (`He forgot the address promptly.') |
| 1.100.0 | 355 | of 369: 96.2 % | 361 | an object's complement: 10 sentences of lexicon/prose.txt more, all right and kept -- the complement the verb's third argument, the atom a copula would make of the object (`They considered colonialism immoral.' is past(consider(they, colonialism, immoral(colonialism))); `The accident left her badly shaken.' past(leave(the(accident), she, badly(shaken(she))))), a passive's its active's (`His landscapes were deemed the acme of beauty.' past(deem(someone, of(pl(landscape), he), acme(of(pl(landscape), he), beauty)))); back into English the complement after the object |
| 1.101.0 | 355 | of 369: 96.2 % | 361 | the passive in four more languages: no line of the measure changes, as no English reading does |
| 1.102.0 | 365 | of 379: 96.3 % | 371 | the progressive: 10 sentences of lexicon/prose.txt more, all right and kept -- a tense of its own, its name the Cocolog template's (`The engine is idling.' is progressive(idle(the(engine))); `Pigs were wallowing in the mud.' pig(a(pl(pig))), past_progressive(in(wallow(a(pl(pig))), the(mud)))); back into English the same sentence |
| 1.103.0 | 368 | of 382: 96.3 % | 374 | an object's complement of several atoms: 3 sentences of lexicon/prose.txt more, all right and kept -- the noun phrase's term the verb's third argument, an indefinite one a(Shape) and no fact (`A manned earth satellite was considered a necessary research step.' is satellite(a(manned(nn(earth, satellite)))), manned(...), nn(earth, ...), past(consider(someone, a(manned(nn(earth, satellite))), a(necessary(nn(research, step))))); `They painted it a light shade of bluish green.' past(paint(they, it, a(of(light(shade), bluish(green)))))), a definite one its constant (`He was rightly considered the greatest singer of his time.' past(rightly(consider(someone, he, of(greatest(singer), of(time, he)))))); back into English the complement after the object; 14 misses, 1.80.0's |
| 1.104.0 | 378 | of 392: 96.4 % | 384 | an adposition phrase alone: 10 sentences of lexicon/prose.txt more, all right and kept -- the phrase said of something, as a copula's adposition phrase is said of its subject (`In direct sunlight.' is in(something, direct(sunlight)); `In a nasty mood.' mood(a(nasty(mood))), nasty(a(nasty(mood))), in(something, a(nasty(mood))); `At the height of her career.' at(something, of(height, of(career, she)))); back into English the copula of something; 14 misses, 1.80.0's |
| 1.105.0 | 388 | of 402: 96.5 % | 394 | an adjunct before the subject: 10 sentences of lexicon/prose.txt more, all right and kept -- the clause's adjunct as any is, the last, round the atom (`At the last minute the government changed the rules.' is past(at(change(the(government), the(pl(rule))), the(last(minute)))); `Suddenly she felt a sharp pain in her side.' pain(a(sharp(pain))), sharp(...), past(suddenly(in(feel(she, a(sharp(pain))), of(side, she))))); back into English the adjunct at the end; 14 misses, 1.80.0's |
| 1.106.0 | 388 | of 402: 96.5 % | 394 | the perfect passive in Italian and German: no line of the measure changes, as no English reading does |
| 1.107.0 | 398 | of 412: 96.6 % | 404 | the words of grammar as rows: 10 sentences of lexicon/prose.txt more, all right and kept -- an adverb of grammar round its atom as any adverb (`They rehearsed the scene again.' is past(again(rehearse(they, the(scene)))); `It was rather cold.' past(rather(cold(it)))), a number or a quantifier an indefinite noun phrase with the word its first modifier (`The board has seven members.' member(a(pl(seven(member)))), seven(...), have(the(board), a(pl(seven(member))))); back into English the same sentence; 14 misses, 1.80.0's |
| 1.108.0 | 408 | of 422: 96.7 % | 414 | the modals: 10 sentences of lexicon/prose.txt more, all right and kept -- a modal its own name round its atom, as a tense is (`He can hear the snap of a twig.' is twig(a(twig)), can(hear(he, of(snap, a(twig)))); `In bridge you must follow suit.' must(in(follow(you, suit), bridge)); `The punishment ought to be proportional to the crime.' ought(to(proportional(the(punishment)), the(crime)))), the passive's active in it (`Our ideas must be substantiated into actions.' must(into(substantiate(someone, ...), ...))) |
| 1.109.0 | 418 | of 432: 96.8 % | 424 | a negation: 10 sentences of lexicon/prose.txt more, all right and kept -- said round the clause's one atom, outside its tense, is_not/1 as not/1 is Cocolog's (`They didn't follow our lead.' is_not(past(follow(they, of(lead, we)))); `The priest could not reveal her confidences.' is_not(could(reveal(the(priest), ...))); `Squandered money cannot be replaced.' is_not(can(replace(someone, squandered(money))))) |
| 1.110.0 | 426 | of 440: 96.8 % | 432 | the short forms of a pronoun and a verb: 8 sentences of lexicon/prose.txt more, all right and kept, each read as the words it stands for (`He's a master of the business deal.' master(he, the(business(deal))); `You'll find it in the hardware department.' future(in(find(you, it), the(nn(hardware, department))))) |
| 1.111.0 | 436 | of 450: 96.9 % | 442 | a noun phrase's existence: 10 sentences of lexicon/prose.txt more, all right and kept -- in the present the phrase alone (`There are laboratories for commercial testing.' laboratory(a(for(pl(laboratory), commercial(testing))))), in another tense the clause of exist (`There was a salvo of approval.' salvo(a(of(salvo, approval))), past(exist(a(of(salvo, approval))))) |
| 1.112.0 | 446 | of 460: 97.0 % | 452 | a bare noun with a modifier before it, its word an adjective's too: 10 sentences of lexicon/prose.txt more, all right and kept (`Humid air.' air(humid(air)), humid(humid(air)); `Artists like north light.' like(A, north(light)) :- artist(A); `It has just enough salt.' have(it, just(enough(salt)))) -- kept since the writer sets the pass's flag itself (ty_write_massr/3): in the first cut it read the flag the last reading had left, and the 10 came back as general sentences |
| 1.113.0 | 456 | of 470: 97.0 % | 462 | an adjective phrase alone and a person's bare noun in a phrase alone: 10 sentences of lexicon/prose.txt more, all right and kept -- the adjective phrase said of something (`Potentially useful.' potentially(useful(something)); `Fit for duty.' for(fit(something), duty)), the bare noun as a mass noun's (`Tragic hero.' hero(tragic(hero)), tragic(tragic(hero))) |
| 1.114.0 | 466 | of 480: 97.1 % | 472 | `as' and an operator's name: 10 sentences of lexicon/prose.txt more, all right and kept -- `as' an adposition round its atom (`They used umbrellas as shades.' past(is_as(use(they, a(pl(umbrella))), a(pl(shade)))); `Meek as a mouse.' is_as(meek(something), a(mouse))), an operator's name written with is_ (`A petticoated table.' is_table(a(petticoated(table)))) |
| 1.115.0 | 476 | of 490: 97.1 % | 482 | `one's': 10 sentences of lexicon/prose.txt more, all right and kept -- the possessor someone (`Catch one's breath.' imperative(catch(you, of(breath, someone))); `One's native language.' language(of(native(language), someone)), native(...)), back into English as `one's' |
| 1.116.0 | 486 | of 500: 97.2 % | 492 | a name with its article: 10 sentences of lexicon/prose.txt more, all right and kept -- a constant the_Name (`The Earth is an ellipsoid.' ellipsoid(the_earth); `The Missouri feeds into the Mississippi.' into(feed(the_missouri), the_mississippi)), its article small where it is written back but at the sentence's start |
| 1.117.0 | 487 | of 500: 97.4 % | 493 | a verb with two objects: `John gives Mary the book.', unread through 1.116.0, right and kept -- give(john, mary, the(book)), a predicate of three: the subject, the one the thing goes to and the thing |
| 1.118.0 | 497 | of 510: 97.5 % | 503 | 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand: five with two objects (1.117.0: `He gave the customer a demonstration.' past(give(he, the(customer), a(demonstration)))) and five with `all' before a definite noun phrase (`All the world loves a lover.' love(all(the(world)), a(lover)); `She took all his criticism in stride.' past(in(take(she, all(of(criticism, he))), stride))) |
| 1.119.0 | 502 | of 515: 97.5 % | 508 | a possessed head with its own possessive pronoun: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`His plan of attack was misguided.' past(misguided(of(of(plan, he), attack))); `His manipulation of his friends was scandalous.' past(scandalous(of(of(manipulation, he), of(pl(friend), he))))) |
| 1.120.0 | 508 | of 520: 97.7 % | 514 | the comparative: `John is taller than Mary.', unread since the measure began (1.69.0), right and kept -- taller(john, mary), as written by hand then; and 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`His second marriage was happier than the first.' past(happier(of(second(marriage), he), the(first))); `The water is colder.' colder(the(water))) |
| 1.121.0 | 513 | of 525: 97.7 % | 519 | a noun phrase with a demonstrative: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`This matrix is idempotent.' idempotent(this(matrix)); `He was familiar with those roads.' past(with(familiar(he), that(pl(road)))); `That hat is my property.' property(that(hat), i)) |
| 1.122.0 | 518 | of 530: 97.7 % | 524 | a linking verb: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`The witness remained silent.' past(remain(the(witness), silent(the(witness)))); `He remained faithful to his wife.' past(to(remain(he, faithful(he)), of(wife, he)))) |
| 1.123.0 | 523 | of 535: 97.8 % | 529 | every word WordNet knows: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`Scald the milk.' imperative(scald(you, the(milk))); `Glaciers move tardily.' tardily(move(X)) :- glacier(X)) |
| 1.124.0 | 528 | of 540: 97.8 % | 534 | every adjective and words of any length: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`It grew geometrically.' past(geometrically(grow(it))); `His suspiciousness destroyed his marriage.' past(destroy(of(suspiciousness, he), of(marriage, he)))) |
| 1.125.0 | 531 | of 543: 97.8 % | 537 | `such as': 3 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`A professional field such as law.' field(a(such_as(professional(field), law))) and its adjective's fact; `Renewable energy such as solar energy is theoretically inexhaustible.' theoretically(inexhaustible(such_as(renewable(energy), solar(energy))))) |
| 1.127.0 | 536 | of 548: 97.8 % | 542 | a reflexive at level 2 and a number after the article: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`She expressed herself pithily.' past(pithily(express(she, she))); `Exert oneself.' imperative(exert(you, you)); `Glue the two parts together.' imperative(together(glue(you, the(pl(two(part)))))); `The law itself was unclear on that point.' past(on(unclear(the(law)), that(point))); `He bundled up his few possessions.' past(bundle_up(he, of(pl(few(possession)), he)))) |
| 1.128.0 | 539 | of 551: 97.8 % | 545 | hyphenated words: 3 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`A low-level job.' job(a('low-level'(job))) and its adjective's fact; `The river runs cross-country.' 'cross-country'(run(the(river))); `The quarrel ended in a punch-up.' 'punch-up'(a('punch-up')), past(in(end(the(quarrel)), a('punch-up')))) |
| 1.129.0 | 544 | of 556: 97.8 % | 550 | the not-done list of 1.128.0: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`That intangible thing--the soul.' thing(that(intangible(thing))), its adjective's fact and soul(the(soul)); `This passage smells of plagiarism.' of(smell(this(passage)), plagiarism); `A well-wired house.' house(a('well-wired'(house))) and its adjective's fact; `The coup disposed of the dictator bloodlessly.' past(bloodlessly(of(dispose(the(coup)), the(dictator)))); `The zakat is earmarked for the poor and disabled.' for(earmark(someone, the(zakat)), the(group(and(poor, disabled))))) |
| 1.130.0 | 549 | of 561: 97.9 % | 555 | the particles and the plural first: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`The music surged up.' past(up(surge(the(music)))); `The engine chugged down the street.' past(down(chug(the(engine)), the(street))); `He banked the shot off the backboard.'; `She sprawled out luxuriously on the sofa.'; `His story brought tears to her eyes.' tear(a(pl(tear))) and past(to(bring(of(story, he), a(pl(tear))), of(pl(eye), she)))), and 4 lines written again by hand, their plural pl(...) where a word read as a singular noun of its own before (`They had to consolidate their operations.' of(pl(operation), they); `The auditor was required to produce his working papers.'; `In hot weather they dined in their shirtsleeves.'; `His concluding words came as a surprise.') |
| 1.131.0 | 554 | of 566: 97.9 % | 560 | grading words and `only`: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`The building is still unfinished.' still(unfinished(the(building))); `Our lawsuit is still undetermined.'; `The University suspended the most recalcitrant demonstrators.' past(suspend(the_university, the(pl(most(recalcitrant(demonstrator)))))); `Performed the most challenging task without a mistake.'; `Her beauty is only skin-deep.' only('skin-deep'(of(beauty, she)))) |
| 1.132.0 | 559 | of 571: 97.9 % | 565 | a copula with no subject and `of` first: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`Was quick to make friends.' past(quick(someone, to(make(someone, a(pl(friend)))))); `Was stupid from fatigue.' past(from(stupid(someone), fatigue)); `Was hot for her.'; `The islands are of strategic importance.' of(the(pl(island)), strategic(importance)); `The main doors were of solid glass.') |
| 1.133.0 | 564 | of 576: 97.9 % | 570 | capital words in small letters: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`A Pyrrhic victory.' victory(a(pyrrhic(victory))) and its adjective's fact; `The Julian calendar.'; `A lapsed Catholic.'; `The Revolutionary era.'; `The economic growth overjoyed the German industry.' past(overjoy(the(economic(growth)), the(german(industry))))) |
| 1.134.0 | 569 | of 581: 97.9 % | 575 | `but` and `Don't`: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`An intelligent but argumentative child.' child(a(intelligent(argumentative(child)))) and its two adjectives' facts; `His shooting was slow but accurate.' past(slow(of(shooting, he))) and past(accurate(of(shooting, he))); `Inexpert but conscientious efforts.'; `Don't overload the car.' is_not(imperative(overload(you, the(car)))); `Don't outstay your welcome.') |
| 1.135.0 | 574 | of 586: 98.0 % | 580 | noun phrases joined where a term stands: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`The city pulsated with music and excitement.' past(with(pulsate(the(city)), and(music, excitement))); `He suffered from fatigue and emotional tension.'; `The area was poor in timber and coal.'; `Heckle hemp or flax.' imperative(heckle(you, or(hemp, flax))); `Water or electricity came on again after the earthquake.' past(after(again(come_on(or(water, electricity))), the(earthquake)))) |
| 1.136.0 | 582 | of 591: 98.5 % | 585 | a noun phrase with a relative clause: 5 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`The horse that won the race is a good stayer.' past(win(the(horse), the(race))), stayer(the(horse)), good(the(horse)); `Parasitic vines that strangle the trees.'; `Terrorist acts that shocked the civilized world.'; `A favor that cannot be paid back.' favor(a(favor)), is_not(can(back(pay(someone, a(favor))))); `Our neighbor was very kind about the window our son broke.'), and 3 lines of before right now too |
| 1.137.0 | 592 | of 601: 98.5 % | 595 | more grammar words: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`Though his associates were dishonest, he remained uncorrupted.' though(past(remain(he, uncorrupted(he))), past(dishonest(of(pl(associate), he)))); `Combustion grew until revolt was unavoidable.' until(past(grow(combustion)), past(unavoidable(revolt))); `We had the last laugh after the votes were counted.'; `Her performance proved to be unsatisfactory.' past(prove(of(performance, she), to(unsatisfactory(of(performance, she))))); `The patient appeared to be in distress.' past(appear(the(patient), to(in(the(patient), distress)))); `Swimming is fun.' fun(ing(swim(someone))); `Getting that job was definitely fluky.'; `Jogging works off my excess energy.'; `The smart set goes there.' there(go(the(smart(set)))); `They snobbishly excluded their less wealthy friends from the party.') |
| 1.138.0 | 602 | of 611: 98.5 % | 605 | the gerund in more places, `like` and `too ADJ to INF`: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`He was fined for littering.' past(for(fine(someone, he), ing(litter(someone)))); `He hated painting the ceiling.'; `Shake well before using.' imperative(before(well(shake(you)), ing(use(someone)))); `Too tired to eat.' too(tired(something, to(eat(something)))); `Do not operate machinery after imbibing alcohol.'; `He dropped the topic like a hot potato.' past(like(drop(he, the(topic)), a(hot(potato)))) and its two facts; `He learned drawing from his father.'; `She could not forbear weeping.'; `The job of repairing the engine took several hours.' past(take(of(job, ing(repair(someone, the(engine)))), a(pl(several(hour))))) and its two facts; `Suddenly the board lit up like a Christmas tree.') |
| 1.139.0 | 612 | of 621: 98.6 % | 615 | `this` and `that` alone, `no`, and `every`, `any` and `some` that are no subject: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`That's cool.' cool(that); `That's a real puzzler.'; `We have no bananas.' is_not(have(we, X)) :- banana(X); `No significant difference was found.' is_not(past(found(X))) :- difference(X), significant(X); `He received no formal education.'; `You are in no danger.' is_not(in(you, X)) :- danger(X); `He recommended her without any reservations.' past(without(recommend(he, she), X)) :- reservation(X); `Talked to each child in turn.'; `He had made some money on the side.' pluperfect(on(make(he, a(some(money))), the(side))) and its two facts; `He hadn't had any love in months.' month(a(pl(month))) and is_not(pluperfect(in(have(he, X), a(pl(month))))) :- love(X)) |
| 1.140.0 | 622 | of 631: 98.6 % | 625 | a command of a verb no row has, a noun phrase of time, the same thing and a predicate with a relative clause: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`Tar the roads.' imperative(tar(you, the(pl(road)))); `Button the dress.'; `Deck the halls with holly.' imperative(with(deck(you, the(pl(hall))), holly)); `We sat up all night.' past(at_time(sit_up(we), all(night))); `She topped her class every year.' past(at_time(top(she, of(class, she)), X)) :- year(X); `The plant sprouted early this year.'; `Leather is the latest vogue.' same(leather, the(latest(vogue))); `That was not the case.' is_not(past(same(that, the(case)))); `Helium gas was the thermometric fluid.'; `He is a man who enjoys his comfort.' enjoy(he, of(comfort, he)) and man(he)) |
| 1.141.0 | 632 | of 641: 98.6 % | 635 | a noun of relation with adjectives, `as`, a complement of adjectives joined and `such`: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`She was his main squeeze.` past(main_squeeze(she, he)), `Their closeness grew as the night wore on.` is_as(past(grow(of(closeness, they))), past(wear_on(the(night)))), `The girl felt motherly and useful.`, `Must remain on your guard in such a situation.`); two lines written again by hand, their sentences now a relation's (`They painted it a light shade of bluish green.` past(paint(they, it, light_shade(it, bluish(green)))), `He was rightly considered the greatest singer of his time.`). |
| 1.142.0 | 642 | of 651: 98.6 % | 644 | `do` as a main verb, a bare infinitive, a quantifier pronoun as a head and a bare noun of an adjective's word: 10 sentences of lexicon/prose.txt more, all right, their Cocolog written by hand (`He did me a good turn.` past(do(he, i, a(good(turn)))), `Let's review your situation.` imperative(let(you, to(review(we, of(situation, you))))), `The widow wore black.` past(wear(the(widow), black))); 9 kept, the rule of `anyone who sees the parched fields` said as a general sentence. |
| 1.143.0 | 652 | of 661: 98.6 % | 654 | a copula's noun phrase with an adposition phrase, a gerund noun and a particle verb's passive: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`He was a successful pianist in his day.` past(pianist(he)), past(successful(he)), past(in(he, of(day, he))); `It was the wrong moment for a joke.` joke(a(joke)), past(for(it, a(joke))), past(same(it, the(wrong(moment)))); `The officiating was excellent.` past(excellent(the(officiating))); `The supernatant fat was skimmed off.` past(skim_off(someone, the(supernatant(fat))))). |
| 1.144.0 | 662 | of 671: 98.7 % | 664 | an adverb before a copula's noun phrase, `all over` and a clause as a verb's object: 10 sentences of lexicon/prose.txt more, all right and kept, their Cocolog written by hand (`He's usually a late riser.` usually(riser(he)), usually(late(he)); `It was not altogether her fault.` is_not(past(altogether(fault(it, she)))); `Spill the beans all over the table.` imperative(all_over(spill(you, the(pl(bean))), the(table))); `He claims that the present administration is corrupt.` claim(he, that(corrupt(the(present(administration))))); `He refused to believe that the angel was a hallucination.` past(refuse(he, to(believe(he, that(past(hallucination(the(angel)))))))). |
| 1.145.0 | 671 | of 681: 98.5 % | 673 | a part of a noun phrase, an equative, a floating all, rather than, an adverb before a phrasal verb and the very: 10 sentences of lexicon/prose.txt more, all right, 9 kept, their Cocolog written by hand (`Most of our knowledge is secondhand.` secondhand(most_of(of(knowledge, we))); `Her face was as hard as stone.` past(as_hard(of(face, she), stone)); `The reviews were all positive.` past(positive(all(the(pl(review))))); `Totem poles are modern rather than prehistoric.` modern(X) :- pole(X), nn(totem, X). is_not(prehistoric(X)) :- pole(X), nn(totem, X).; `Suspense is the very stuff of narrative.` very_stuff(suspense, narrative)). Not kept: `One of the excused jurors planned to write a book.`, an individual in an infinitive with no fact of its own (`The boys planned to write a book.` is not kept either). |
| 1.146.0 | 681 | of 691: 98.6 % | 682 | so, those who, adjectives joined by `or`, `a few` and `too many`, a possessor in a possessed head, `no longer` and `please`: 10 sentences more, all right, 9 kept, their Cocolog written by hand (`Feed the dog so it can sleep.` so(imperative(feed(you, the(dog))), can(sleep(it))); `The sky was gray or blue.` past(gray_or_blue(the(sky))); `She wrote a few letters.` letter(a(pl(a_few(letter)))), a_few(a(pl(a_few(letter)))), past(write(she, a(pl(a_few(letter))))); `The king's love of music is famous.` famous(of(of(love, the(king)), music)); `She could no longer hear the music.` could(no_longer(hear(she, the(music)))); `Close the window, please.` imperative(please(close(you, the(window))))). Not kept: `They thanked those who had helped them.`, the rule of `those who` said back as a general sentence. |
| 1.147.0 | 691 | of 701: 98.6 % | 692 | a WordNet noun, a noun phrase of time first, `other` and `another`, a part as a copula's predicate, a command under `if` and a pronoun of the if clause that agrees: 10 sentences more, all right and kept, their Cocolog written by hand (`A sharp gash.` gash(a(sharp(gash))), sharp(a(sharp(gash))); `The cool of the evening.` cool(of(cool, the(evening))); `This time she won.` past(at_time(win(she), this(time))); `He moved to another city.` city(a(another(city))), another(a(another(city))), past(to(move(he), a(another(city)))); `A rose is one of the flowers of the garden.` one_of(X, of(pl(flower), the(garden))) :- rose(X); `Open the window if he sleeps.` imperative(open(you, the(window))) :- is_sleep(he); `If she laughs, he smiles.` smile(he) :- laugh(she)). |
| 1.148.0 | 701 | of 711: 98.6 % | 702 | a possessor of `every` or `all`, the infinitive of `be` with adjectives joined, a passive's infinitive of purpose, `no` before a copula's noun, a particle after its object, an adjective before a name, a focus round an indefinite noun phrase and `not` before an adjective: 10 sentences more, all right and kept, their Cocolog written by hand (`She saw the roof of every house.` past(see(she, of(roof, X))) :- house(X); `The judge ordered the release of all prisoners.` past(order(the(judge), of(release, all(pl(prisoner))))); `He wants to be calm and patient.` want(he, to(and(calm(he), patient(he)))); `A guard was posted to watch the gate.` guard(a(guard)), past(to(post(someone, a(guard)), watch(a(guard), the(gate)))); `She is no fool.` is_not(fool(she)); `He turned it off.` past(turn_off(he, it)); `She lives in northern Italy.` in(live(she), northern(italy)); `He ate only a slice of bread.` slice(a(of(slice, bread))), past(eat(he, only(a(of(slice, bread))))); `The answer is right and not wrong.` right(the(answer)), is_not(wrong(the(answer)))). The measure compares the items as their Cocolog says them (lg_code_flat/2): the Cocolog reader takes `and(calm(he), patient(he))` for two constants' terms, the forward reading for two atoms', and both are the one text. |
| 1.149.0 | 711 | of 721: 98.6 % | 713 | `all` before a possessor, a determiner joined nouns share, bare nouns joined as a possessor, a participle as an adjective, an adverb before a copula clause and `win` with two objects: 10 sentences more, all right and kept, their Cocolog written by hand (`The loss of all her friends.` loss(of(loss, all(of(pl(friend), she)))); `He washed the cup and plate.` past(wash(he, the(cup))), past(wash(he, the(plate))); `She is known for her courage and honesty.` for(known(she), and(of(courage, she), of(honesty, she))); `A box of nails and screws.` box(a(of(box, and(a(pl(nail)), a(pl(screw)))))), nail(...), screw(...); `The smell of smoke and oil.` smell(of(smell, and(smoke, oil))); `She returned the borrowed book.` past(return(she, the(borrowed(book)))); `They live in a rented house.`; `Luckily the road was dry.` past(luckily(dry(the(road)))); `Sometimes the sea is calm.` sometimes(calm(the(sea))); `His talent won him fame.` past(win(of(talent, he), he, fame))). One more sentence of the measure is kept (713, 702 + 11). |
| 1.150.0 | 720 | of 731: 98.5 % | 722 | a grade of a graded adjective, an adverb before a copula's adposition phrase, an adjective's word as an adverb and a phrase denied: 10 sentences more, their Cocolog written by hand, 9 right and kept (`She is still very young.` still(very(young(she))); `The song is almost too long.` almost(too(long(the(song)))); `She is never at home.` never(at(she, home)); `The children were happily at play.` past(happily(at(the(pl(child)), play))); `They walked homeward.` past(homeward(walk(they))); `He drove the car backward.` past(backward(drive(he, the(car)))); `Not a single word.` is_not(exist(A)) :- word(A), single(A); `Not very happy.` is_not(very(happy(something))); `Not the right answer.` is_not(same(something, the(right(answer))))). The miss: `We pay the rent monthly.` is pay(we, the(nn(rent, monthly))), `the rent monthly' read as a compound noun (`monthly' is a noun's word too), where monthly(pay(we, the(rent))) was written. |
| 1.151.0 | 730 | of 741: 98.5 % | 733 | an indefinite object in a rule's conclusion, a denied existence with an adposition phrase, `much`, an adverb after a copula's adjective and a last -ly word: 10 sentences more, their Cocolog written by hand, 9 right and kept (`Every student needs a good teacher.` teacher(a(good(teacher))), good(...), need(A, a(good(teacher))) :- student(A); `Each player has a ball.`; `Every house has a roof of tiles.`; `Not a cloud in the sky.` is_not(exist(A)) :- cloud(A), in(A, the(sky)); `The tree is much taller than the house.` much(taller(the(tree), the(house))); `The boy is very much afraid.`; `The water was much too cold.` past(much(too(cold(the(water))))); `They visit their mother weekly.` weekly(visit(they, of(mother, they))); `He reads the paper daily.` daily(is_read(he, the(paper)))), and 1.150.0's miss `We pay the rent monthly.` is right now. The miss: `The town was quiet yesterday.` is past(yesterday(the(town))) and past(quiet(the(town))), `quiet yesterday` read as a bare noun phrase, where past(yesterday(quiet(the(town)))) was written. |
| 1.152.0 | 740 | of 751: 98.5 % | 743 | the existence of a noun phrase of `no`, a noun of a word and `man`, a group noun with no -s, `astride` and a phrase word of WordNet: 10 sentences more, their Cocolog written by hand, all right and kept (`There is no milk.` is_not(exist(A)) :- milk(A); `There were no buses.` is_not(past(exist(A))) :- bus(A); `There is no cat in the garden.` is_not(exist(A)) :- cat(A), in(A, the(garden)); `The firemen were brave.` past(brave(the(pl(fireman)))); `The policemen arrived.`; `The police are busy.` busy(the(pl(police))); `She sang a cappella.` past(a_cappella(sing(she))); `He tried in vain.` past(in_vain(try(he))); `They finished ahead of time.`; `He sat astride the wall.` past(astride(sit(he), the(wall)))). The miss stays `The town was quiet yesterday.`. |
| 1.153.0 | 750 | of 761: 98.6 % | 753 | `rather than` between noun phrases, the adposition said again, `as if`, `as soon as`, `as long as`, `although`, a phrase word before a comma and two adverbs apart: 10 sentences more, their Cocolog written by hand, all right and kept (`The cat rather than the dog ran.` past(run(rather(the(cat), the(dog)))); `He spoke to the boy and to the girl.` past(to(speak(he), and(the(boy), the(girl)))); `She smiled as if she was happy.` as_if(past(smile(she)), past(happy(she))); `He left as soon as the bell rang.`; `We stay as long as the sun shines.` as_long_as(stay(we), shine(the(sun))); `She works although she is tired.` though(work(she), tired(she)), which came back as a general sentence until a kind that is no adposition's took any atom; `He laughed even though he was sad.`; `Of course, he won.` past(of_course(win(he))); `As usual, they came late.` past(as_usual(late(come(they)))); `She sang loudly again.` past(again(loudly(sing(she))))). The miss stays `The town was quiet yesterday.`. |
| 1.154.0 | 760 | of 771: 98.6 % | 763 | a participle after a noun, a gerund after a subordinator, a relative clause of no marker in a phrase and an infinitive after `it`: 10 sentences more, their Cocolog written by hand, all right and kept (`The man holding the map waited.` hold(the(man), the(map)). past(wait(the(man))); `The boy reading the book laughed.`; `The path crossing the river.` path(the(path)). cross(the(path), the(river)); `She sang while washing the dishes.` while(past(sing(she)), wash(she, the(pl(dish)))); `He whistled while painting the fence.`; `When opening the box, he smiled.` when(past(smile(he)), open(he, the(box))); `The song she sang.` song(the(song)). past(sing(she, the(song))); `The house we bought.`; `It is easy to open the door.` easy(to(open(someone, the(door)))), which the Cocolog reader took as `easy` an adverb until no adverb stood round to/1; `It was hard to find the key.`). The miss stays `The town was quiet yesterday.`. |
| 1.155.0 | 770 | of 781: 98.6 % | 773 | a possessed predicate with a tail, adjectives joined by a comma, a phrase before or after a statement, statements joined by a comma and an infinitive as a copula's predicate: 10 sentences more, their Cocolog written by hand, all right and kept (`The cat is her friend from work.` friend(the(cat), she). from(the(cat), work); `Her plan was to win the race.` past(same(of(plan, she), to(win(someone, the(race))))); `The small, black cat sat.` past(sit(the(small(black(cat))))); `He saw a big, red ball.`; `Tired, she sat.` past(tired(she)). past(sit(she)); `Opening the window, he smiled.`; `Happy and calm, she sang.`; `The boys were running fast, holding the flags.` past(hold(the(pl(boy)), the(pl(flag)))). past_progressive(fast(run(the(pl(boy))))); `She is not a doctor, she is a nurse.` is_not(doctor(she)). nurse(she); `Their answer was to wait.` past(same(of(answer, they), to(wait(someone)))), which read `wait` as a noun after the adposition `to` until a copula's subject that is no pronoun took no such phrase). The miss stays `The town was quiet yesterday.`. |
| 1.156.0 | 780 | of 791: 98.6 % | 780 | an adjunct first after a comma, two commands joined, a copula's predicates joined, not X but Y, an infinitive after `it is a noun`, more and more and weed: 10 sentences more, their Cocolog written by hand, all right, 7 kept (`She came home, then she slept.` past(home(come(she))). past(then(is_sleep(she))); `Open the box and take the key.` imperative(open(you, the(box))). imperative(take(you, the(key))); `The talk was short and to the point.` past(short(the(talk))). past(to(the(talk), the(point))); `He is a teacher and a writer.` teacher(he). writer(he); `The problem is not money but time.` is_not(money(the(problem))). time(the(problem)); `The book is no longer on the shelf but on the desk.`; `Weed the garden.` imperative(weed(you, the(garden)))). Three come back as general sentences: `It is a mistake to sell the house.` mistake(to(sell(someone, the(house)))) and `It was her plan to win the race.` (no rule writes to(Atom) where a subject stands), and `The dog was more and more tired.` past(more_and_more(tired(the(dog)))), which level 1 writes back as it is. |
| 1.157.0 | 790 | of 801: 98.6 % | 789 | or, not X but Y where a noun phrase stands, a cleft of not X but Y, an adverb that is an adjective's word, at least, fewer and fewer, an infinitive after `it is a noun`, and first after a comma before a copula: 10 sentences more, their Cocolog written by hand, all right, 9 kept (`The cat sleeps or the dog barks.` or(is_sleep(the(cat)), bark(the(dog))); `Close the door or open the window.` or(imperative(is_close(you, the(door))), imperative(open(you, the(window)))); `She bought not a hat but a coat.` coat(a(coat)). past(buy(she, a(coat))). hat(a(hat)). is_not(past(buy(she, a(hat)))); `They saw not one but two birds.`; `It is not money but love that matters.` matter(love). is_not(matter(money)); `He is pretty tall.` pretty(tall(he)); `He has at least two cars.`; `Fewer and fewer people came.`; `First he was angry, then he was calm.` past(first(angry(he))). past(then(calm(he)))). One comes back as a general sentence, as at 1.156.0: `It is a mistake to shout.` mistake(to(shout(someone))) (no rule writes to(Atom) where a subject stands). THE WAY BACK FROM COCOLOG takes an adverb that is an adjective's word too round a copula's adjective said of a pronoun or a determined term (lg_adjword_adverb/2): through 1.156.0 pretty(tall(he)) came back as `Pretty holds for tall(he).` and pretty(tall(the(man))) as `The man is pretty a tall.`, and the two lines with it were 2 of 10 wrong; round an adjective of a bare noun it is the adjective's predicate still (good(good(taste)), `Good taste is good.`). Into English, a word of the grammar's (ty_closed/2: just, only, still) round a word that is a noun's too stands before the copula's noun phrase, as through 1.156.0 (just(blind(...)), `The holding company was just a blind.`), and any other such adverb before the copula's adjectives. |
| 1.158.0 | 800 | of 811: 98.6 % | 799 | a reciprocal, the copula's gerund, a command's gerund, a question as a verb's object, an infinitive alone and `'s` before `been`: 10 sentences more, their Cocolog written by hand, all right, all kept (`They helped each other.` past(help(they, each_other)); `The boys talked to each other.` past(to(talk(the(pl(boy))), each_other)); `He denied being a thief.` past(deny(he, ing(thief(someone)))); `They admitted to being tired.`; `Peel the apple before eating it.` imperative(before(peel(you, the(apple)), ing(eat(someone, it)))); `She wondered who had taken the key.` past(wonder(she, who(pluperfect(take(who, the(key)))))); `He asked whether the door was open.` past(ask(he, whether(past(open(the(door)))))); `I know who won the race.`; `To win the game.` to(win(someone, the(game))); `She's been busy for days.` day(a(pl(day))). perfect(for(busy(she), a(pl(day))))). |
| 1.159.0 | 810 | of 821: 98.7 % | 809 | `if` after a verb that asks, a question word as the object, the passive gerund, a noun phrase of measure before an adverb, `sales` and `one another`: 10 sentences more, their Cocolog written by hand, all right, all kept (`She asked if he was ready.` past(ask(she, whether(past(ready(he))))); `I wonder if they left.`; `She knows what he wants.` know(she, what(want(he, what))); `They forgot what she said.`; `She hates being watched by strangers.` hate(she, ing(by(watch(someone, someone), a(pl(stranger))))); `They escaped without being seen by the guards.`; `He lives a mile away.` mile(a(mile)). away(live(he), a(mile)); `Two days later she returned.` past(later(return(she), a(pl(two(day))))); `They trusted one another.` past(trust(they, one_another)); `He changed the sales plan.` past(change(he, the(nn(sales, plan))))). |
| 1.160.0 | 820 | of 831: 98.7 % | 819 | a copula's question word as its predicate, a clause after `it is ADJ`, an adverb inside a copula of two words, a stranded adposition, an interjection, a measure as a copula's predicate, `hardly ever` and `much` alone: 10 sentences more, their Cocolog written by hand, all right, all kept (`I know who the winner is.` know(i, who(same(the(winner), who))); `It is not clear who took the key.` is_not(clear(who(past(take(who, the(key)))))); `It is clear that she left.` clear(that(past(leave(she)))); `He will never be rich.` future(never(rich(he))); `She has always been kind.` perfect(always(kind(she))); `The matter was looked into.` past(into(look(someone), the(matter))); `Oh, the train left.` past(leave(the(train))); `The town is a mile away.` mile(a(mile)). away(the(town), a(mile)); `She hardly ever smiles.` hardly_ever(smile(she)); `Much is unknown.` unknown(much)). |
| 1.161.0 | 830 | of 841: 98.7 % | 827 | an existence's adverb, two adverbs after a copula's adjective, a subordinate clause alone, `now that`, `because`, a stranded adposition with the agent after it, the interjection kept, a number of two words, `live` a verb, an indefinite subject of a subordinate clause: 10 sentences more, their Cocolog written by hand, all right, 8 kept (`There is now a cat.` cat(a(cat)). now(exist(a(cat))); `Because she smiled.` because(something, past(smile(she))); `Ah, she smiled.` intj(ah). past(smile(she)); `The road closed because a truck crashed.` truck(a(truck)). because(...)); `Oh, the train left.` keeps its interjection now (intj(oh). past(leave(the(train)))). The two not kept come back as other English: `Two hundred birds flew.` as `were flies` (`fly` a noun's word first), `The road closed ...` as `was close` (`close` an adjective's word first). |
| 1.162.0 | 840 | of 851: 98.7 % | 836 | an adposition phrase first with no comma, a verb no row has in any tense, a modal before the perfect, a linking verb's adjective, `than` after a noun, a quantified object of a rule's subject: 10 sentences more, their Cocolog written by hand, all right, 9 kept (`In the evening she was happy.` past(in(happy(she), the(evening))); `She jotted a word in the book.` word(a(word)). past(in(jot(she, a(word)), the(book))); `They kayaked across the lake.` past(across(kayak(they), the(lake))); `He should have called her.` should_have(is_call(he, she)); `The room seemed empty.` past(seem(the(room), empty(the(room))))). The one not kept is a rule of two variables: `A cat chases every mouse.` chase(A, B) :- cat(A), mouse(B). comes back `Chase holds for X and Y if cat holds for X and mouse holds for Y.` |
| 1.163.0 | 850 | of 861: 98.7 % | 847 | a copula's front and back adverb round a noun phrase or an adposition phrase, `the same`, an adverb before it, `one and the same`, `neither ... nor`, an adjective's clause, `so ... that`, a clause as a copula's predicate, a subordinate clause alone of a general subject: 10 sentences more, their Cocolog written by hand, all right, all kept (`Happy that she won.` happy(something, that(past(win(she)))); `The soup is so hot that it burns.` so(hot(the(soup), that(burn(it)))); `The problem is that he left.` same(the(problem), that(past(leave(he)))); `His mood is always the same.` always(same(of(mood, he))); `When cats sleep.` when(something, is_sleep(A)) :- cat(A)). And 1.162.0's `A cat chases every mouse.` is kept now: a rule of two variables comes back `Every cat chases every mouse.` |
| 1.164.0 | 860 | of 871: 98.7 % | 857 | an exclamation of `how`, `why` and `how` as an adjunct's question word, `enough` after an adjective, `from under`, `via`, a quantifier pronoun's adjective, `than` with a clause, a noun's clause: 10 sentences more, their Cocolog written by hand, all right, all kept (`How tall the tree is.` how(tall(the(tree))); `She asked why he left.` past(ask(she, why(past(leave(he))))); `The bag is big enough to hold the books.` enough(big(the(bag), to(hold(the(bag), the(pl(book)))))); `Something strange happened.` strange(something), past(happen(something)); `Her sister is older than she is.` older(of(sister, she), she)) |
| 1.165.0 | 870 | of 881: 98.8 % | 867 | an adverb as a copula's predicate, an adverb made of an adjective: 10 sentences more, their Cocolog written by hand, all right, all kept (`The book is here.` here(the(book)); `The book should be here.` should(here(the(book))); `The lights are on.` on(the(pl(light))); `It was off to a good start.` past(to(off(it), a(good(start)))); `The ballroom echoed hollowly.` past(hollowly(echo(the(ballroom))))) |
| 1.166.0 | 880 | of 891: 98.8 % | 877 | an adverb of a verb written inside its words, a superlative of one word, a name as a copula's predicate, the days of the week, have and a participle: 10 sentences more, their Cocolog written by hand, all right, all kept (`They have never coexisted.` perfect(never(coexist(they))); `He could never refuse a dare.` could(never(refuse(he, a(dare)))); `The deepest values fell.` past(fall(the(pl(most(deep(value)))))); `His home is New Jersey.` same(of(home, he), new_jersey); `The stock market crashed on Black Friday.` past(on(crash(the(stock(market))), black_friday)); `They have left.` perfect(leave(they))) |
| 1.167.0 | 890 | of 901: 98.8 % | 887 | a place's or a time's adverb after a word of the predicate list, `a zillion`, nouns of no singular, a command first: 10 sentences more, their Cocolog written by hand, all right, all kept (`The stock market is down today.` today(down(the(stock(market)))); `The book is here now.` now(here(the(book))); `A zillion people were there.` past(there(a(pl(a_zillion(person))))); `The clothes were dry.` past(dry(the(pl(clothes)))); `Graft the cherry tree branch onto the plum tree.` imperative(onto(graft(you, the(cherry(nn(tree, branch)))), the(nn(plum, tree)))); `You shouldn't be up here.` is_not(should(here(up(you))))) |
| 1.168.0 | 900 | of 911: 98.8 % | 897 | a comparative adverb and `than`, `more` and `less` with `than`, a denied infinitive, a denied gerund, a front adverb before a denied copula: 10 sentences more, their Cocolog written by hand, all right, all kept (`He came earlier than we expected.` past(than(earlier(come(he)), that(past(expect(we))))); `Her education was less important than his education.` past(less_important(of(education, she), of(education, he))); `He has more money than his brother.` have(he, a(than(more(money), of(brother, he)))); `He tried not to laugh.` past(try(he, to(is_not(laugh(he))))); `A convenient excuse for not going.` excuse(a(for(convenient(excuse), ing(is_not(go(someone)))))); `Often the dog is not hungry.` often(is_not(hungry(the(dog))))) |
| 1.169.0 | 910 | of 921: 98.8 % | 907 | `none of`, `no` before a comparative, a generic subject's possessor: 10 sentences more, their Cocolog written by hand, all right, all kept (`None of the girls sang.` is_not(past(sing(X))) :- one_of(X, the(pl(girl))); `He was no taller than his brother.` is_not(past(taller(he, of(brother, he)))); `The box is no bigger than a book.` book(a(book)), is_not(bigger(the(box), a(book))); `Lilies of the valley are racemose.` racemose(X) :- lily(X), of(X, the(valley)); `Men of the choleric type take to kicking and smashing.`) |
| 1.170.0 | 920 | of 931: 98.8 % | 917 | `, though` after a copula's adjective, `to be` and an indefinite noun phrase with adjectives in an infinitive, a name before a noun, `butter` a thing: 10 sentences more, their Cocolog written by hand, all right, all kept (`It was cold, though.` past(though(cold(it))); `She was too tired to be a good teacher.` past(too(tired(she, to(and(teacher(she), good(she)))))); `He turned out to be a good friend.` past(to(turn_out(he), and(friend(he), good(he)))); `They watched the TV series.` past(watch(they, the(nn('TV', series)))); `She should avoid butter.` should(avoid(she, butter))) |

**The 8 000 sentences of the first measure into Cocolog**
(`tools/logic/prose.pl`): read into level 1, then a logic form, then
Cocolog; and since 1.76.0 (the owner's rule: both counts after each step)
read into level 1 and written back into English, and the same sentence
again. A count translated is not a count right: the Cocolog is not
checked, and a sentence level 1 reads wrong (a fragment, `A dead shot.`)
is translated wrong. A sentence written back other than it was says its
meaning in another form (`the bed's edge` for `the edge of the bed`).

| version | into the IR | IR, then English (the same) | IR, then Cocolog |
|---|---|---|---|
| 1.76.0 | 673 | 673 (584) | 476 (6.0 %) |
| 1.77.0 | 673 | 673 (584) | 574 (7.2 %) |
| 1.78.0 | 678 | 678 (587) | 599 (7.5 %) |
| 1.79.0 | 678 | 678 (587) | 609 (7.6 %) |
| 1.80.0 | 678 | 678 (587) | 609 (7.6 %) |
| 1.81.0 | 2 813 | 2 813 (2 559) | 2 723 (34.0 %) |
| 1.82.0 | 3 118 | 3 118 (2 847) | 3 015 (37.7 %) |
| 1.83.0 | 3 268 | 3 268 (2 986) | 3 155 (39.4 %) |
| 1.84.0 | 3 550 | 3 550 (3 234) | 3 415 (42.7 %) |
| 1.86.0 | 3 644 | 3 644 (3 327) | 3 508 (43.9 %) |
| 1.87.0 | 3 849 | 3 849 (3 518) | 3 704 (46.3 %) |
| 1.88.0 | 3 952 | 3 952 (3 602) | 3 789 (47.4 %) |
| 1.89.0 | 3 952 | 3 952 (3 602) | 3 789 (47.4 %) |
| 1.90.0 | 4 055 | 4 055 (3 695) | 3 884 (48.6 %) |
| 1.91.0 | 4 108 | 4 108 (3 745) | 3 933 (49.2 %) |
| 1.92.0 | 4 129 | 4 129 (3 764) | 3 954 (49.4 %) |
| 1.93.0 | 4 167 | 4 167 (3 802) | 3 990 (49.9 %) |
| 1.94.0 | 4 218 | 4 218 (3 850) | 4 040 (50.5 %) |
| 1.95.0 | 4 243 | 4 243 (3 873) | 4 063 (50.8 %) |
| 1.96.0 | 4 295 | 4 295 (3 918) | 4 111 (51.4 %) |
| 1.97.0 | 4 295 | 4 295 (3 918) | 4 111 (51.4 %) |
| 1.98.0 | 4 325 | 4 325 (3 943) | 4 141 (51.8 %) |
| 1.99.0 | 4 358 | 4 357 (3 948) | 4 165 (52.1 %) |
| 1.100.0 | 4 377 | 4 376 (3 964) | 4 179 (52.2 %) |
| 1.101.0 | 4 377 | 4 376 (3 964) | 4 179 (52.2 %) |
| 1.102.0 | 4 405 | 4 403 (3 989) | 4 206 (52.6 %) |
| 1.103.0 | 4 405 | 4 403 (3 989) | 4 209 (52.6 %) |
| 1.104.0 | 4 456 | 4 454 (4 030) | 4 256 (53.2 %) |
| 1.105.0 | 4 479 | 4 477 (4 030) | 4 275 (53.4 %) |
| 1.106.0 | 4 479 | 4 477 (4 030) | 4 275 (53.4 %) |
| 1.107.0 | 4 580 | 4 577 (4 106) | 4 360 (54.5 %) |
| 1.108.0 | 4 640 | 4 637 (4 133) | 4 389 (54.9 %) |
| 1.109.0 | 4 640 | 4 637 (4 133) | 4 413 (55.2 %) |
| 1.110.0 | 4 652 | 4 649 (4 133) | 4 422 (55.3 %) |
| 1.111.0 | 4 677 | 4 674 (4 153) | 4 437 (55.5 %) |
| 1.112.0 | 4 771 | 4 766 (4 239) | 4 525 (56.6 %) |
| 1.113.0 | 4 897 | 4 892 (4 358) | 4 648 (58.1 %) |
| 1.114.0 | 4 918 | 4 912 (4 375) | 4 664 (58.3 %) |
| 1.115.0 | 4 932 | 4 926 (4 387) | 4 678 (58.5 %) |
| 1.116.0 | 4 977 | 4 971 (4 417) | 4 717 (59.0 %) |
| 1.117.0 | 5 002 | 4 996 (4 439) | 4 741 (59.3 %) |
| 1.118.0 | 5 017 | 5 011 (4 453) | 4 755 (59.4 %) |
| 1.119.0 | 5 047 | 5 041 (4 481) | 4 783 (59.8 %) |
| 1.120.0 | 5 060 | 5 054 (4 492) | 4 796 (60.0 %) |
| 1.121.0 | 5 060 | 5 054 (4 492) | 4 841 (60.5 %) |
| 1.122.0 | 5 100 | 5 094 (4 525) | 4 872 (60.9 %) |
| 1.123.0 | 5 633 | 5 625 (4 944) | 5 371 (67.1 %) |
| 1.124.0 | 5 814 | 5 805 (5 097) | 5 544 (69.3 %) |
| 1.125.0 | 5 829 | 5 819 (5 107) | 5 549 (69.4 %) |
| 1.126.0 | 5 837 | 5 827 (5 115) | 5 549 (69.4 %) |
| 1.127.0 | 5 854 | 5 844 (5 129) | 5 571 (69.6 %) |
| 1.128.0 | 6 073 | 6 062 (5 334) | 5 785 (72.3 %) |
| 1.129.0 | 6 130 | 6 119 (5 382) | 5 841 (73.0 %) |
| 1.130.0 | 6 151 | 6 140 (5 399) | 5 856 (73.2 %) |
| 1.131.0 | 6 174 | 6 163 (5 419) | 5 869 (73.4 %) |
| 1.132.0 | 6 203 | 6 192 (5 448) | 5 894 (73.7 %) |
| 1.133.0 | 6 241 | 6 230 (5 448) | 5 931 (74.1 %) |
| 1.134.0 | 6 257 | 6 246 (5 458) | 5 944 (74.3 %) |
| 1.135.0 | 6 257 | 6 246 (5 458) | 5 992 (74.9 %) |
| 1.136.0 | 6 257 | 6 246 (5 458) | 6 046 (75.6 %) |
| 1.137.0 | 6 323 | 6 311 (5 510) | 6 102 (76.3 %) |
| 1.138.0 | 6 388 | 6 376 (5 570) | 6 162 (77.0 %) |
| 1.139.0 | 6 388 | 6 376 (5 570) | 6 220 (77.8 %) |
| 1.140.0 | 6 441 | 6 429 (5 621) | 6 287 (78.6 %) |
| 1.141.0 | 6 441 | 6 429 (5 621) | 6 316 (78.95 %) |
| 1.142.0 | 6 538 | 6 522 (5 689) | 6 408 (80.1 %) |
| 1.143.0 | 6 600 | 6 573 (5 724) | 6 466 (80.8 %) |
| 1.144.0 | 6 641 | 6 614 (5 754) | 6 496 (81.2 %) |
| 1.145.0 | 6 682 | 6 655 (5 770) | 6 533 (81.7 %) |
| 1.146.0 | 6 724 | 6 697 (5 795) | 6 572 (82.2 %) |
| 1.147.0 | 6 786 | 6 759 (5 834) | 6 633 (82.9 %) |
| 1.148.0 | 6 818 | 6 790 (5 859) | 6 681 (83.5 %) |
| 1.149.0 | 6 838 | 6 810 (5 867) | 6 701 (83.8 %) |
| 1.150.0 | 6 875 | 6 847 (5 899) | 6 736 (84.2 %) |
| 1.151.0 | 6 885 | 6 857 (5 907) | 6 755 (84.4 %) |
| 1.152.0 | 6 927 | 6 899 (5 940) | 6 798 (85.0 %) |
| 1.153.0 | 6 938 | 6 910 (5 942) | 6 806 (85.1 %) |
| 1.154.0 | 6 964 | 6 936 (5 959) | 6 832 (85.4 %) |
| 1.155.0 | 6 988 | 6 959 (5 971) | 6 852 (85.7 %) |
| 1.156.0 | 7 000 | 6 970 (5 980) | 6 870 (85.9 %) |
| 1.157.0 | 7 006 | 6 976 (5 984) | 6 876 (86.0 %) |
| 1.158.0 | 7 018 | 6 988 (5 994) | 6 891 (86.1 %) |
| 1.159.0 | 7 027 | 6 997 (6 003) | 6 900 (86.3 %) |
| 1.160.0 | 7 045 | 7 015 (6 014) | 6 916 (86.5 %) |
| 1.161.0 | 7 054 | 7 024 (6 021) | 6 931 (86.6 %) |
| 1.162.0 | 7 080 | 7 047 (6 043) | 6 960 (87.0 %) |
| 1.163.0 | 7 100 | 7 067 (6 057) | 6 989 (87.4 %) |
| 1.164.0 | 7 114 | 7 081 (6 068) | 7 006 (87.6 %) |
| 1.165.0 | 7 131 | 7 097 (6 078) | 7 022 (87.8 %) |
| 1.166.0 | 7 144 | 7 110 (6 109) | 7 034 (87.9 %) |
| 1.167.0 | 7 155 | 7 121 (6 116) | 7 045 (88.1 %) |
| 1.168.0 | 7 165 | 7 131 (6 123) | 7 053 (88.2 %) |
| 1.169.0 | 7 171 | 7 148 (6 136) | 7 066 (88.3 %) |
| 1.170.0 | 7 192 | 7 169 (6 150) | 7 089 (88.6 %) |
| 1.172.0 | 7 197 | 7 174 (6 155) | 7 102 (88.8 %) |
| 1.173.0 | 7 203 | 7 180 (6 161) | 7 120 (89.0 %) |
| 1.174.0 | 7 206 | 7 183 (6 163) | 7 128 (89.1 %) |
| 1.175.0 | 7 210 | 7 187 (6 165) | 7 131 (89.1 %) |
| 1.176.0 | 7 212 | 7 189 (6 166) | 7 133 (89.2 %) |
| 1.177.0 | 7 219 | 7 197 (6 168) | 7 139 (89.2 %) |
| 1.178.0 | 7 236 | 7 214 (6 179) | 7 155 (89.4 %) |
| 1.179.0 | 7 242 | 7 220 (6 184) | 7 165 (89.6 %) |
| 1.180.0 | 7 242 | 7 220 (6 184) | 7 165 (89.6 %) |
| 1.181.0 | 7 258 | 7 236 (6 198) | 7 180 (89.8 %) |
| 1.189.0 | 7 260 | 7 238 (6 199) | 7 198 (90.0 %) |
| 1.190.0 | 7 260 | 7 238 (6 199) | 7 200 (90.0 %) |
| 1.191.0 | 7 260 | 7 238 (6 199) | 7 200 (90.0 %) |
| 1.192.0 | 7 266 | 7 244 (6 203) | 7 205 (90.1 %) |
| 1.193.0 | 7 267 | 7 245 (6 204) | 7 205 (90.1 %) |
| 1.194.0 | 7 269 | 7 247 (6 207) | 7 207 (90.1 %) |
| 1.195.0 | 7 274 | 7 252 (6 210) | 7 211 (90.1 %) |
| 1.196.0 | 7 280 | 7 258 (6 214) | 7 217 (90.2 %) |
| 1.197.0 | 7 285 | 7 263 (6 218) | 7 222 (90.3 %) |
| 1.198.0 | 7 287 | 7 265 (6 220) | 7 224 (90.3 %) |
| 1.199.0 | 7 287 | 7 265 (6 220) | 7 224 (90.3 %) |
| 1.200.0 | 7 290 | 7 268 (6 223) | 7 227 (90.3 %) |
| 1.201.0 | 7 293 | 7 271 (6 226) | 7 230 (90.4 %) |
| 1.202.0 | 7 298 | 7 276 (6 230) | 7 235 (90.4 %) |
| 1.203.0 | 7 307 | 7 285 (6 237) | 7 244 (90.6 %) |
| 1.204.0 | 7 308 | 7 286 (6 238) | 7 245 (90.6 %) |
| 1.205.0 | 7 322 | 7 300 (6 249) | 7 254 (90.7 %) |
| 1.206.0 | 7 326 | 7 303 (6 253) | 7 256 (90.7 %) |
| 1.207.0 | 7 329 | 7 306 (6 255) | 7 259 (90.7 %) |
| 1.208.0 | 7 329 | 7 306 (6 255) | 7 259 (90.7 %) |
| 1.209.0 | 7 329 | 7 306 (6 255) | 7 259 (90.7 %) |
| 1.210.0 | 7 329 | 7 306 (6 255) | 7 259 (90.7 %) |
| 1.211.0 | 7 331 | 7 308 (6 257) | 7 261 (90.8 %) |

| version | translated | of 8 000 | the first reasons of the others read into level 1 |
|---|---|---|---|
| 1.69.0 | 59 | 0.7 % | the past tense 451, an adjunct 41, an IR shape with no rule 36, a pronoun 27 |
| 1.70.0 | 111 | 1.4 % | an adjunct 248, a pronoun 112, an IR shape with no rule 110, a predicate with no rule 28, an object that is no constant 24 |
| 1.71.0 | 142 | 1.8 % | a pronoun 271, an IR shape with no rule 145, an object that is no constant 33, a plural definite noun phrase 23, a predicate with no rule 23. Of the 31 new ones about 8 are wrong because level 1 reads them wrong: a fragment with a passive participle (`Yogurt made with skim milk.`), an adjective read as an adverb (`Prices remained flat.`), `last night` joined to a noun |
| 1.72.0 | 231 | 2.9 % | an IR shape with no rule 233 (a possessor, a relative clause), an object that is no constant 91, a predicate with no rule 37, a plural definite noun phrase 29, an adjunct's noun phrase that is no constant 19. Of the 89 new ones about 4 are wrong: two level 1 reads wrong (`She was near tears.`), and a pronoun that refers to a noun of its own sentence is its own constant (`held them`: they, not the_receipts) |
| 1.73.0 | 329 | 4.1 % | an object that is no constant 97, a plural definite noun phrase 68, a possessor that is no constant 40, a predicate with no rule 39, an indefinite possessed 29. Of the 98 new ones about 6 are wrong because level 1 reads them wrong: a fragment (`My best wishes.`), an infinitive, an imperative, `like` and `now` in other classes, a noun compound |
| 1.74.0 | 417 | 5.2 % | a plural definite noun phrase 69, a possessor that is no constant 40, a predicate with no rule 39, an indefinite possessed 29, an adjunct's noun phrase that is no constant 26. Of the 88 new ones about 5 are wrong: `several` read as an adjective (three), a noun compound (`a wage floor`), and a generic plural subject with an object is read as individuals only (`Dictionaries list words in alphabetical order.`) |
| 1.75.0 | 476 | 6.0 % | a possessor that is no constant 40, a predicate with no rule 40, an indefinite possessed 32, an adjunct's noun phrase that is no constant 29, an IR shape with no rule 13. Of the 59 new ones about 7 are wrong: fragments, an infinitive and `like` that level 1 reads wrong (`The problems involved.`), and a possessive pronoun of its own sentence's subject (`Each industry has its own trade publications.`: its is the constant it, not the rule's variable) |
| 1.77.0 | 574 | 7.2 % | a predicate with no rule 40 (a copula's noun phrase with a possessor: `Sculpture is a form of art.`), an IR shape with no rule 13, `when` 11, `no` 7, `this` 7. No sentence lost; 92 of the 476 keep their facts with a fuller individual (a(pl(book)), a(big(dog))). Of the 98 new ones about 18 are wrong: level 1 joins an adposition phrase to the verb (6: `an abrupt end to a promising career`), a generic statement is read as individuals (5: `Children need a lot of love.`), a fragment is read as a clause (4: `Bonnets smothered with flowers.`), `several` read as an adjective (3), `hands` not made its noun |
| 1.78.0 | 599 | 7.5 % | an IR shape with no rule 14, a noun of relation with an adjective 13 (`She was his main squeeze.`), `when` 11, `no` 7, `this` 7, a copula's definite noun phrase with no possessor 6. Level 1 reads 5 sentences more (a name as a possessor: `They clambered to the tip of Monadnock.`), and all 678 go back into English. No sentence lost or changed. Of the 25 new ones about 4 are wrong: `several` read as an adjective, `other` made a condition (`All other sets are subsets of the universal set.`), and a bare plural possessor read as a group, not the kind (2: `the dean of foreign correspondents`) |
| 1.79.0 | 609 | 7.6 % | an IR shape with no rule 15, a noun of relation with an adjective 13, `no` 7, `this` 7, a copula's definite noun phrase with no possessor 6, a negation 4. No sentence lost or changed. Of the 10 new ones (all but one of the 11 `when` sentences: the last level 1 reads wrong) about 3 are imperfect: a pronoun of its own sentence is its own constant (2: `The house was a wreck when they bought it.`: it, not the house), and `turned on the juice` read as an adjunct |
| 1.81.0 | 2 723 | 34.0 % | an IR shape with no rule 15, a noun of relation with an adjective 13, `this` 9, a phrase with a relative clause 9 (`Roads that lead therefrom.`), a predicate with no rule 8, `no` 7. Level 1 reads 2 135 sentences more, every one a noun phrase alone (`phrase(NP)`), and 2 114 of them go into Cocolog: its noun and its adjectives said of its term. One old reading changed, for the better (`Vital signs.`: the phrase, where it was the verb `sign` of a name `Vital`); no other sentence lost or changed. In two samples of 60 of the new ones about 6 are imperfect: a noun before a noun read as an adjective (`An oil baron.`: oil(a(oil(baron)))), a bare plural possessor read as individuals, not the kind (`The formation of sentences.`). A relative clause in a phrase alone has its marker: with none the first cut read 6 clauses as phrases (`The ice cream melted.`, the ice that cream melted) and keeps 3 true ones unread (`A sudden recognition of the problem he faced.`) |
| 1.82.0 | 3 015 | 37.7 % | an IR shape with no rule 19, `this` 16, a noun of relation with an adjective 13, a phrase with a relative clause 9, a predicate with no rule 8, `no` 7, `that` 5. Level 1 reads 305 sentences more, every one a command (the tense `imperative`, the subject you said by no words: `Construct a proof.`), and 292 of them go into Cocolog as imperative(Atom); the others are `this` (7: `Park your bag in this locker.`) and a negation (`Do not ...`). No sentence lost or changed. A command with no object takes no verb that is an adjective's word: the first cut read 7 adjectives with their complement as commands (`Close to noon.`, `Secure from harm.`). In a sample of 60 of the new ones 1 is wrong, and of the 46 whose object is a bare noun about 5: a noun before a noun read as a command (`Travel allowance.`, `String beans.`) |
| 1.83.0 | 3 155 | 39.4 % | an IR shape with no rule 23 (a coordination where a constant stands 16: `A church with a shuttered belfry and spire.`, `Drive a car or bus.`; a relative clause in a role 7), `this` 16, a noun of relation with an adjective 14, a phrase with a relative clause 9, a predicate with no rule 9, `no` 8, `that` 6. Level 1 reads 150 sentences more, every one with a noun phrase that has an adposition phrase after its noun (`np_pp(NP, pp(Prep, X))`: `A dip in prices.`, `The man with the hat sleeps.`), and 140 of them go into Cocolog, the phrase one constant (the(with(man, the(hat)))). One old reading changed, for the better (`People in high places.`: the phrase, where it was a command); no sentence lost. A phrase whose head has no article is a command where its words read as one: the 8 such sentences stay 1.82.0's commands (`Knock on the door.`; `Murder in the second degree.`, a phrase, among them). In a sample of 38 of the new ones 4 are wrong -- a verb with no subject read as a noun phrase (2: `Spoke with unmoderated harshness.`), `Hands in the starting position.` with `position` the verb, `Work in the butter and ...` -- and 2 put on the noun a phrase that is the clause's (`The common people in those days suffered greatly.`) |
| 1.84.0 | 3 415 | 42.7 % | an IR shape with no rule 34 (a coordination where a constant stands 25, a relative clause in a role 9), `this` 17, a noun of relation with an adjective 14, a predicate with no rule 10, `no` 9, a phrase with a relative clause 9, `that` 6, a negation 5. Level 1 reads 282 sentences more, every one with an English preposition that had no row (38 rows more: `for` 104 of the sentences, `at` 32, `into` 30, `by` 21, `over` and `against` 11, `onto`, `between` and `about` 9; `towards` a second word of `toward`; `out of` and `instead of` two words), and 260 of them go into Cocolog, each preposition a predicate of two as in/2 is. One old reading changed, for the better (`All mammals except monotremes and marsupials are placental mammals.`: except a preposition, where it was a verb); no sentence lost. No row for `up`, `down` and `off`: with them 19 sentences more read, and most made a verb's particle a preposition and the verb's object its noun phrase (`Fold up the newspaper.`); nor for `past`, a tense's name in Cocolog. 43 rows made the gap check of an adposition phrase walk them all, English 10 % more inferences: it asks the text's adpositions now (`ty_adp_ahead/2`), and English is 0.6 % cheaper than at 1.83.0. In a sample of 40 of the new ones 5 are wrong, every one by an older class: a noun before a noun (`They played at home last night.`), an infinitive (`The end managed to hold onto the pass.`), a participle read as a verb (`A flight destined for New York.`) |
| 1.86.0 | 3 508 | 43.9 % | an IR shape with no rule 34, `this` 17, a noun of relation with an adjective 14, a predicate with no rule 10, `no` 9, a phrase with a relative clause 9, `that` 6, a negation 5, a generic object 5. Level 1 reads 94 sentences more, every one a clause with no subject (`Took the joke well.`: its subject pron(3, sg, zero), someone the text does not name, where the English template has `ty_subject_unsaid(english, 3)`), and 93 of them go into Cocolog, the subject the constant someone. No sentence lost or changed. Tried after the command; refused where the words read as a clause with a subject (`Dogs sleep.` is no clause of someone who dogs sleep) and, with no object, where the past verb's word is an adjective's and the verb takes an object in every sense (`Interested in sports.`, a passive: the first cut read 23 of them, and refused 9 active verbs with it, `Fell into a profound sleep.`, until WordNet's verbs that may take no object, lexicon/vi.txt, a new row `ty_verb_list(english, no_object, vi)`, kept them). Spanish, Italian and Persian write it with the subject dropped (`Durmió.`). In a sample of 47 of the new ones about 5 are wrong: a passive whose verb may take no object (4: `Caught by a couple of alert cops.`, `Worried by the worsening storm.`), a noun read as a verb (`Experiences new to him.`) |
| 1.87.0 | 3 704 | 46.3 % | an IR shape with no rule 35, `this` 17, a noun of relation with an adjective 14, a predicate with no rule 12, a phrase with a relative clause 10, `no` 9, `that` 7, a generic object 6, a negation 5. Level 1 reads 205 sentences more, every one with a noun before a noun (`Black leather jackets.`: np(jacket, pl, indef, [black, n(leather)]), where the English template has `ty_noun_modifier(english, before)`), and 196 of them go into Cocolog, the predicate nn(Modifier, Thing) and, inside a term, nn(M, X) (`a(pl(black(nn(leather, jacket))))`). No sentence lost or changed: level 1 reads a sentence again with the modifier only where it reads nothing without it and two nouns stand in a row (one pass changed 40 readings of 1.86.0). Refused: a modifier whose word is an adjective's (`black leather` is no two nouns), and a bare noun after `to`, an infinitive (`to raise money`, `ty_infinitive_mark(english, [to])`: the first cut read 6 of them as an adposition phrase). Spanish and French write it after the noun with `de` (`Chaquetas negras de pellejo.`), Italian with `di`, German as one word (`Ein großes Hundhaus.`, with no linking letter yet, and not read), Persian with the ezafe (read back as a possessor). Two modifiers do not say their bracketing (nn(day, nn(care, program))). In a sample of 40 of the new ones about 8 are wrong, most for another shape of the sentence that the compound lets level 1 read wrong: a verb read as a noun (`Ream oranges.`, `Pole climbing plants like beans.`), a gerund subject (`Drinking alcohol is a health hazard.`, `Mixing sounds.`), `have` with a participle (`He had the gem set.`) |
| 1.88.0 | 3 789 | 47.4 % | an IR shape with no rule 39, `this` 19, a noun of relation with an adjective 14, a phrase with a relative clause 12, a predicate with no rule 12, `no` 10, `that` 10, a negation 8, a generic object 6. Level 1 reads 103 sentences more, every one a copula's adjective with an adposition phrase (`He was aware of the danger.`: adj([ap(aware, pp(of, np(danger, sg, def, [])))]), where the English template has `ty_adjective_complement(english, after)`), and 85 of them go into Cocolog, the adjective's atom inside the phrase (past(of(aware(he), the(danger)))). No sentence lost or changed: the phrase is read only where the plain predicate is not. `of` begins such a phrase and no other: an adposition row in each language (`de`, `di`, `von`, `از`) that a possessor never takes. Spanish, Italian and French write the phrase after the adjective (`Él era consciente del peligro.`), German and Persian before (`Der Hund ist im Haus groß.`). 60 of the 103 are a passive or a progressive whose participle has an adjective's row (`They were driven from the marketplace.`, `He was suffering from museum fatigue.`), as level 1 read such a participle without a phrase before; 3 read an infinitive after `to` as a phrase (`He is sure to win.`), which the words do not tell from `He is superior to fear.`. Back from Cocolog a name that is a noun too is read as a possessed in a tense (`John was proud of Mary.` is said back `Mary's proud john is past.`), and a word that is a verb which may take no object is the verb first inside a phrase (`in(live(john), paris)` is `John lives in Paris.`: the first cut said `John es vivo en Paris.`). An adjective after its noun (`A calyx adnate to the ovary.`) is not read yet. Cost: English's round trips 0.17 % more inferences, French's 0.49 % (the first cut, a switch set in every noun phrase, 1.30 %) |
| 1.90.0 | 3 884 | 48.6 % | an IR shape with no rule 42, `this` 21, a noun of relation with an adjective 14, a phrase with a relative clause 13, a predicate with no rule 12, `no` 10, `that` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 103 sentences more, every one with an adverb that grades an adjective (`She was incurably optimistic.`: adj([adv(incurably, optimistic)]), where each template has `ty_adjective_adverb(L, before)`), and 95 of them go into Cocolog, the adverb round the adjective's atom (past(incurably(optimistic(she)))) and round its wrap inside a term (a(perfectly(natural(explanation)))); the other 8 are `this`, a relative clause or a coordination where a constant stands. No sentence lost or changed: an adverb is read before an adjective only where the text has an adverb-only word right before an adjective's (`'$ty_av'`). The adverb's word is no adjective's and no verb's, so `small red` stays two adjectives and `see red` a verb and its object; that loses the adverbs that are a verb's word too (`well known`, 5 sentences). Every template writes it (`Der sehr große Hund schläft.`, `El perro muy grande duerme.`, `Le chien très grand dort.`, `سگ خیلی بزرگ می‌خوابد.`), `very` a row of each. Of 40 new readings looked at, 1 is wrong (`A merely verbal writer who sacrifices content to sound.`: `content` the relative clause's verb and `sacrifices` its subject), and a passive is read as an adjective where its participle has an adjective's row, as before (`Any variation in his routine was immediately reported.`). Cost: the round trips 0.27 % (Spanish) to 0.60 % (French) more inferences, English 0.52 % (the first cut, an `append/3` walk over the adverb rows, 1.2 %) |
| 1.91.0 | 3 933 | 49.2 % | an IR shape with no rule 42, `this` 21, a predicate with no rule 15, a phrase with a relative clause 14, a noun of relation with an adjective 14, `no` 10, `that` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 53 sentences more, every one with an adjective with an adposition phrase in a noun phrase (`A calyx adnate to the ovary.`: np(calyx, sg, indef, [ap(adnate, pp(to, np(ovary, sg, def, [])))]), the English template's `ty_adjective_phrase_noun(english, after)` putting it after the noun, the other five's `with` where their adjectives stand: `El perro grande en la casa duerme.`, `Der im Haus große Hund schläft.`), and 49 of them go into Cocolog, the adjective with its phrase in the noun phrase's term, A(T, Prep, X), and said of the term as a copula's phrase is (calyx(a(adnate(calyx, to, the(ovary)))), to(adnate(a(adnate(calyx, to, the(ovary)))), the(ovary))); the other 4 a relative clause, a passive or `according to`. The item is read in a pass of its own, after the plain reading and before the nouns before a noun (ty_nn_passes/3): with it in the first pass, a word that is a noun and an adjective was read as the noun and the next noun as an adjective with a phrase, and 8 right readings went wrong (`A special kind of paint.` the noun special and kind of paint). So 5 readings of 1.90.0 change, each a noun before a noun read before: 4 are right now (`A diet high in protein.`, `An issue open to question.`, `A herald chosen for his sonorous voice.`, `He had the gem set in a ring for his wife.`) and 1 is wrong (`He enjoyed the evening light across the lake.`, light an adjective). Of the 53, about 6 are wrong: `Please move clockwise in a circle.` (move a noun), `being` a noun twice, `A solvent unsuitable for use on wood surfaces.` a rule of surfaces. Where the words have a plain reading the item is not read: Spanish, Italian and French read `el perro grande en la casa` as the adjective and the noun's own phrase, and English `John sees a dog big in the house.` takes big for an adverb. Cost: the round trips 1.1 % (Persian) to 1.6 % (English, Spanish) more inferences, some three calls in each noun phrase tried (the first cut, a part after the noun in every noun phrase and the switch set by a walk of the IR, 2 % to 8 %) |
| 1.92.0 | 3 954 | 49.4 % | an IR shape with no rule 42, `this` 21, a predicate with no rule 15, a phrase with a relative clause 14, a noun of relation with an adjective 14, `no` 10, `that` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 21 sentences more, each with an adjective written with a capital (`The Guyanese capital.`, `A Gallic shrug.`, `The Hindu faith.`), and all 21 go into Cocolog. The capitals are data, not grammar: lexicon/capital.txt holds WordNet's one-word adjectives written ONLY with a capital (629: no lemma of any part of speech has the word in small letters, so `Polish`, a verb's `polish`, and `Victorian`, an adjective's `victorian` too, are not there), from WordNet 3.1's data files (the `wordnet-db` package of npm, `lexicon/build.pl -- --capitals`), and the English import makes each a `ty_capital/3` row, the row `I` and the months had: read from the capital wherever it stands and written with it. Not a word that is a name too (15: `Julian`, `Norman`, `Burundi`) or the vocabularies' own meaning (`Neapolitan`, `Corsican`, whose Italian and Spanish words are of that meaning): 612 rows. A row lowers the word wherever it stands, so where the words read nothing so, they are read again with such a word as written (`ty_surface_kept/2`): the first cut lost 4 readings of a language as a name (`He speaks French after a fashion.`, `A working knowledge of Spanish.`), which this keeps. No sentence lost or changed. The other 10 of the 31: an adjective WordNet has in small letters too (`A gorgeous Victorian gown.`, `Bohemian`, `Allied`, `Confederate`, `Eastern`), a name (`German`), or a word no table has (`Pyrrhic`). The meaning is the small word, so Spanish writes `La capital guyanesa.`. Cost: the round trips 0.01 % to 0.03 % more inferences |
| 1.93.0 | 3 990 | 49.9 % | an IR shape with no rule 42, `this` 22, a phrase with a relative clause 15, a predicate with no rule 15, a noun of relation with an adjective 14, `no` 10, `that` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 38 sentences more, each with a bare noun after `of` whose word is an adjective's too (`The incarnation of evil.`, `A man of quality.`, `A pocket of air.`), and 36 of them go into Cocolog. A bare singular noun stays refused where its word is an adjective's (1.64.0's rule, so `The big dog is red.` keeps its adjective), but not after a possessor's word (`of`, `de`, `di`), where no adjective stands alone: `'$ty_mass_adj'`, set around the possessor alone (`ty_poss_part//10`, `ty_mass_ok/2`). It has a pass of its own, after the plain one and before the others (`'$ty_massp'`, where the text has a possessor's word; `ty_nn_passes/3`): in the plain pass `A room of smiling faces.` was a clause, smiling a noun and faces its verb, and 5 right readings changed so. 2 readings of 1.92.0 change, each a language after `of`, now its noun where it was a name (`A working knowledge of Spanish.`: np(spanish, sg, mass, []) for name('Spanish')), the Cocolog the same. Of the 38 about 3 are wrong (`His theory is the antithesis of mine.`, mine a noun; two coordinations: `A woman of breeding and refinement.`). Measured and left out: the same for an adposition's object (`dressed in red`) reads 26 sentences more, 20 into Cocolog, but `to meet` and `to spread` become a noun after `to`, `while` a noun, and 2 adjective phrases of 1.91.0 become clauses, the pass coming before theirs. And a bare constant that is a name too reads back as the name (`An unbloody transfer of power.` is said back `... of Power.`, a name row's: 1.76.0's order). Cost: the round trips 0.02 % to 0.12 % more inferences |
| 1.94.0 | 4 040 | 50.5 % | an IR shape with no rule 42, `this` 22, a phrase with a relative clause 15, a predicate with no rule 15, a noun of relation with an adjective 14, `that` 11, `no` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 51 sentences more, each with a verb and a particle (`The mayor threw out the first ball.`, `Set up an experiment.`, `An opportunity opened up.`, `The plane touched down at noon.`), and 50 of them go into Cocolog, the verb one predicate named by its meaning (past(throw_out(the(mayor), the(first(ball))))). The meanings are WordNet's: `lexicon/build.pl --phrasal` writes lexicon/phrasal.txt from data.verb, 1 725 lemmas of a verb and a particle with what object their frames take (849 one, 454 none, 422 either), and the English import makes a ty_phrasal/5 row of each whose verb it has, 1 398. The particle is read after the verb's words, before the object, in the verb group's last clause (`ty_verb_group//8`), so the plain verb is read first and a preposition after a verb stays one (`The dog sat on the mat.`): no reading of 1.93.0 changes, and no particle is read where a relative clause's gap moved the same adposition to its front (`The boy sees the house in which the dog sleeps in.` stays refused, not sleep_in). Of the 51 about 3 are wrong: `Came up the lightless stairs.` (come_up with an object, where `up` is the stairs' preposition; WordNet lets come_up take one), `It worked up to right now.`, and `The culprit started to run and the cop took off in pursuit.`, whose `to run` an older rule reads as a noun. Not read: the particle after the object (`He threw it out.`, `threw the ball out`), and so a pronoun object, which the writer refuses after the particle; a question; and a phrasal verb in the other languages, which have no row. Cost: as the verb's own read, the particle asked of every verb, the round trips cost 0.5 % to 2.4 % more inferences, a language with no row the most (read with the meaning unbound where the IR gave it, English 129 %); as the verb group's last clause, in a language with rows (`'$ty_phrasal_made'/1`) and a sentence with a particle's word (`'$ty_pparticle'`), English 0.48 % and the others 0.08 % to 0.13 % |
| 1.95.0 | 4 063 | 50.8 % | an IR shape with no rule 44, `this` 22, a phrase with a relative clause 15, a predicate with no rule 15, a noun of relation with an adjective 14, `that` 11, `no` 10, a negation 8, a generic object 6, an object of `some` 5. Level 1 reads 25 sentences more, each with an infinitive as a verb's object (`He tried to catch her eye.`, `He wants to reconstruct the original text.`, `You have to face the music.`, `He seems to have ample ready money.`), and 23 of them go into Cocolog. The IR is inf(Verb, Object[, Adjuncts]) where a verb's object stands (clause(try, past, pos, pron(3, sg, m), inf(catch, of(pron(3, sg, f), np(eye, sg, def, []))))), read as a clause in a new tense, `infinitive` (English ty_tense_form/5 [to, form(present, pl)]), whose subject no words say (`'$ty_command'` holds i(Clause) as it holds a command's), and only after a verb that may take one: ty_verb_list(L, infinitive, Base), English WordNet's frame `Somebody ----s to INFINITIVE` (lexicon/vinf.txt, `lexicon/build.pl --infinitive`, 159 verbs) and a list in the hand template of what the frames leave out (`have`, `hope`, `need`, `decide` ...; ty_verb_list/3's Base may be a list since 1.95.0). At level 2 the infinitive is a term, to(Atom), its atom said of the clause's own subject (past(try(he, to(catch(he, of(eye, she)))))), and `Demographers try to predict social fluidity.` a rule, try(A, to(predict(A, social(fluidity)))) :- demographer(A); an indefinite noun phrase in it is a term a(Shape) and no fact, the thing tried for need not be. No reading of 1.94.0 changes. Of the 25 about 2 are wrong: `The Canadian government scrapped plans to tax ...` reads `plans` as the verb, and `Attempts to explain the origin of evil in the world.` a clause with no subject, where it is a noun phrase. Not read: an infinitive after a noun (`an attempt to defraud`, `in order to`), an adjective (`Glad to help.`) or as a purpose (`He used pressure to stop the bleeding.`), one after an object (`He hired someone to answer his fan mail.`), and the other languages' infinitives, which have no row. Cost: the round trips 0.00 % to 0.23 % more inferences, English the most: a verb read tries one more tense pattern |
| 1.96.0 | 4 111 | 51.4 % | an IR shape with no rule 44, `this` 22, a predicate with no rule 16, a phrase with a relative clause 15, a noun of relation with an adjective 14, `that` 11, `no` 10, a negation 9, a generic object 6, an object of `some` 6. Level 1 reads 52 sentences more, each with an infinitive after a noun (`A knowing attempt to defraud.`, `He made a bid to gain attention.`), an adjective (`She is liable to forget.`, `We were unable to get satisfaction from the local store.`), an object (`A flaw caused the crystal to shatter.`, `He wanted a special stone to mark the site.`) or of purpose (`He used pressure to stop the bleeding.`, `They dug a pit to bury the body.`, `The mechanic removed the cowling in order to repair the plane's engine.`), and 47 of them go into Cocolog. The IR: a noun's infinitive the noun phrase's tail, np_pp(NP, inf(...)); an adjective's ap(A, inf(...)), after an adjective ty_adjective_list(L, infinitive, Base) names; after the object of a verb of WordNet's `Somebody ----s somebody to INFINITIVE` (lexicon/vtinf.txt, 163 verbs, less the template's `object_purpose` list of 43: use, take, make, give, have ...) the infinitive's clause, clause(V, infinitive, pos, Object, ...); else, after the object or after `in order` (ty_purpose_mark/2), an inf(...) of purpose among the clause's adjuncts, but never after a noun of ty_noun_list(L, infinitive, Base), a new header row (bid, attempt, plan, right ...), where it is the noun's. An infinitive's clause takes the adjuncts after it (`He had to sell his car at a considerable sacrifice.`, ty_infinitive_end//1), and after a verb, an adjective or a noun an infinitive may follow `to` and a bare noun that is a verb too is the infinitive (`The culprit started to run.`, `He is sure to win.`, ty_to_verb_noun/3; not after the template's `to_noun` verbs, `The ball came to rest.`). At level 2 a noun's infinitive is a constant to(Noun, Atom) of an individual, its atom said of someone; an adjective's and an object's the second argument to(Atom), said of the subject or of the object; one of purpose the term to(Atom, Atom2), Atom2 said of the subject; read back, a term inside to(...) is an atom (by(find_out(he), indirection) has a noun phrase's shape). Of the 1.95.0 readings 16 change, each now right or the same in another form (`Attempts to explain the origin of evil in the world.` a noun phrase, `The Canadian government scrapped plans to tax ...` plans a noun with its infinitive). Of the 52 about 6 are wrong: `Her compulsion to wash her hands repeatedly.` reads `hands` as the verb, `It takes several people to work the farm.` the farm worked by `it`, `He gave an inaccurate account of the plot to kill the president.` the killing his purpose, `Used devious means to achieve success.` a noun phrase with `used` an adjective, and two passives read as verbs with no subject (`Instructions altered to suit ...`). Not read: an infinitive alone (`Glad to help.`), a gap inside an infinitive (`The house that he wanted to live in.`), `someone` as an object at level 2 (`He hired someone to answer his fan mail.`), and the other languages' infinitives. Cost: the round trips 0.18 % to 0.40 % more inferences, English the most; asked of every object, adjunct and clause of every language, the first cut cost 0.34 % to 1.19 % |
| 1.97.0 | 4 111 | 51.4 % | as 1.96.0: no English reading changes (the 8 000's IR, dumped before and after, is the same). Spanish, Italian, French and German read and write an infinitive as a verb's object and one of purpose, written as their templates say: a ty_verb row of the tense infinitive where a language has no word before it (Spanish `ver`, Italian `vedere`, French `voir`), the import making a row of each verb of the words' tables whose infinitive they give (Spanish 2 626 rows, Italian 2 033), and German's ty_tense_form/5 [zu, form(present, pl)] at the clause's end (`Der Junge versucht den Hund zu sehen.`); the words a verb says before it, ty_infinitive_after(L, Meaning, Words), a new header row (Spanish `tener que`, `empezar a`; Italian `tentare di`, `iniziare a`; French `essayer de`); the mark of purpose ty_purpose_mark/2 (`para`, `per`, `pour`, `um`), and in English alone the purpose with no mark after a clause, ty_purpose_bare(L), a new choice. The readings with no mark ask a word of the text that is an infinitive (`'$ty_vinf'/2`, made at load). English's infinitive goes into the four, the same Cocolog from each (`El niño quiere ver al perro.` is want(the(boy), to(see(the(boy), the(dog))))). Not yet: their infinitive after a noun, an adjective or an object, German `wollen` (a bare infinitive), and Persian, which says the subjunctive. Cost: the round trips English 0.14 % more inferences, Spanish 0.49 %, Italian 0.50 %, French 0.39 %, German 0.48 %, Persian 0.10 %; of Spanish's, the scan of the text's words for an infinitive is a third |
| 1.98.0 | 4 141 | 51.8 % | an IR shape with no rule 44, `this` 23, a predicate with no rule 16, a phrase with a relative clause 15, a noun of relation with an adjective 14, `that` 11, `no` 10, a negation 9, a generic object 6, an object of `some` 6. Level 1 reads 30 sentences more, each a passive (`The pass was fumbled.`, `Their appeal was denied in the superior court.`, `The thief's identification was followed quickly by his arrest.`, `A program is needed to create new jobs.`), and 28 of them go into Cocolog; 5 more, read as the copula and an adjective with a `by` phrase, are now the passive (`She was afflicted by the death of her parents.`: past(afflict(of(death, of(pl(parent), she)), she)), where 1.97.0 said past(by(afflicted(she), ...))). The IR is a clause in a tense pass(T), its subject the verb's patient and its object none, its words a ty_tense_form/5 row of pass(T) (English pass(past) [was, participle], pass(perfect) [has, been, participle], 22 rows); an agent is an adjunct pp(by, NP), and after a verb whose object may take an infinitive (ty_object_infinitive/2) the infinitive is the object (clause(require, pass(past), pos, np(auditor, ...), inf(produce, ...))). The passive is read after every other reading (ty_passive//2, the last clause of ty_sentence//2 and of ty_statement//2): its patterns are tried only while `$ty_pass' is on (ty_imperative_ok/1, and the first words `is', `was' are a tense's first words only then), so no reading of 1.97.0 changes but the 5 copulas, which a passive's adjective with an agent no longer reads (ty_passive_ap/2); `He was killed.' stays killed(he). A passive takes an infinitive of purpose with no object (`A program is needed to create new jobs.'), which an active clause of a verb with its own infinitive does not. At level 2 the passive is its active (lg_active/2): the agent the NP of the first pp(by, NP) wherever it stands, else pron(3, sg, zero), the constant someone; an infinitive object clause(V2, infinitive, pos, Patient, ...). Of the 30 about 5 are wrong: `He was resigned to a life of dishonor.` (an adjective with `to`), `The strike was scheduled to begin at dawn.` and `A detail was sent to remove the fallen trees.` (the infinitive said of someone, not of the patient), `We are set to go at any time.`, and `It was created with the conscious aim of answering immediate needs.`, `answering` an adjective. Not read: an object complement after a passive (`His landscapes were deemed the acme of beauty.`), an adverb inside the verb's words (`The area is well populated.`), a passive in a relative clause, with no subject (`Is wrapped up in his family.`), with an object (`He was given a book.`) or in an infinitive (`to be loved`), and the other languages' passive, which have no row. Cost: English's round trips 0.21 % more inferences, the others 0.01 % to 0.03 %; the first cut 1.58 %, every tense pattern tried for a verb's first word walking the 22 passive rows too (`The boys do not see the dogs.` read 1 303 inferences dearer), now an active table where no passive is read (`$ty_tact'/6) |
| 1.99.0 | 4 165 | 52.1 % | an IR shape with no rule 44, `this` 25, a phrase with a relative clause 18, a predicate with no rule 16, a noun of relation with an adjective 14, `that` 13, `no` 10, a negation 9, a generic object 6, `any` 5, an object of `some` 5. Level 1 reads 33 sentences more, and 21 of them go into Cocolog; 3 read before go now too, someone an object's constant (`He hired someone to answer his fan mail.`, `Keep someone at arm's length.`, `Spray water on someone.`). 25 have an adverb before the verb or inside its words, the clause's first adjunct (ty_adverb_inside/1, a new header row: `He promptly forgot the address.`, `We had long anticipated his cadaverous end.`, `The area is well populated.`, `His name has long been forgotten.`), written back after the object (`He forgot the address promptly.`); 2 a passive in a relative clause, after a marker of one word or more (`The difficulties in which the question is involved.`, `A man whose name is permanently stamped on our maps.`); 5 a passive with no subject, its patient someone the text does not name (`Was easily confused.`), which level 2 refuses where no agent is said (passive(unsaid), 4); and 1 a passive infinitive as a verb's object, clause(V, pass(infinitive), pos, pron(3, sg, zero), none), its patient the clause's subject at level 2 (`The washing machine needs to be serviced.` need(the(nn(washing, machine)), to(service(someone, the(nn(washing, machine)))))). The adverb is tried only in a text with an adverb's word (`$ty_padv'), where the verb's words go on past it, inside them only after a tense pattern's first word (`$ty_tfirst'/2), and not in an infinitive's words, before a command's verb nor before a past verb of a clause with no subject (`Chemically related.' stays a participle). The relative passive tried after every noun too, whose object takes a marker of no words, made `A key pressure point in the controversy was the building permit.' cost 3 972 064 inferences to read, past typology_coverage/4's 2 000 000; after a marker alone, 1 272 452. About 2 of the 33 are wrong: `Seeds precisely adapted to the area.' (a participle read as a past verb) and `Was concerned about the future.' (an adjective). Not read: an object complement, active and passive (`His landscapes were deemed the acme of beauty.`), and the other languages' passive and adverb. Cost: English's round trips 0.94 % more inferences, the others 0.12 % to 0.15 %; the first cut 3.9 %, the adverb tried at every verb read |
| 1.100.0 | 4 179 | 52.2 % | an IR shape with no rule 44, `this` 25, a phrase with a relative clause 19, a noun of relation with an adjective 16, a predicate with no rule 16, `that` 13, a negation 10, `no` 10, a generic object 6, `any` 5, an object of `some` 5. Level 1 reads 19 sentences more, each with an object's complement (`They considered colonialism immoral.`, `The monsoon left the whole place awash.`, `Set the house afire.`) or a passive's (`His landscapes were deemed the acme of beauty.`, `The siamese twins were not considered separable.`), and 13 of them go into Cocolog; 1 read before goes now too, a later reading of it the first that has a logic form (`He used his computer to make a collage of pictures superimposed on a map.`). The IR is oc(Object, Predicate) where the object stands, after a verb of the template's new ty_verb_list(L, complement, Base) row (WordNet's `Something ----s something Adjective/Noun' and the verbs of naming and choosing), the predicate an adjective's or a noun phrase's as a copula's is, never an adposition phrase; a passive's is oc(Predicate), tried only where a complement verb's participle is among the words ('$ty_ocpw'/2). After an object that is no pronoun, a complement of one word that is a noun's too is one of the common adjectives (lexicon/adj.txt: `They painted the house red.'), else the compound noun a later pass reads stays (`He kept the title to his car in the glove compartment.', `She made a copy of the designer dress.', which the first cut read as complements; `Loss of livestock left the rancher bankrupt.' keeps 1.99.0's compound). At level 2 the complement is the verb's third argument, the copula's atom of the object (past(consider(they, colonialism, immoral(colonialism)))), and a passive's its active's; one of several atoms has no form yet (complement(Pred), 1: `A manned earth satellite was considered a necessary research step.'). Read back from Cocolog, a verb's third argument whose first argument is the second is an atom, not a constant's term. About 2 of the 19 are wrong: `She keeps her time well occupied.' (`time well' a noun phrase, as 1.99.0 reads `Her time well.') and `Found it galling to have to ask permission.' (an infinitive of purpose). Not read: a complement after an adjunct first (`In England they call a fender a wing.', 8), `not' before an adjective (`found him not guilty'), `too' and `more' before one, two objects (`made her many enemies' reads as a complement), and the other languages' complement. Cost: the round trips 0.02 % to 0.04 % more inferences; the first cut's passive tried its clause a third time for oc(_) in every passive, and two gates of ty_verb_of/3 at every object, the long passives a fifth more, `The steady state theory has been abandoned in favor of the big bang theory.' past typology_coverage/4's 2 000 000 |
| 1.101.0 | 4 179 | 52.2 % | as 1.100.0: no English reading changes (the 8 000's IR, dumped before and after, is the same). Spanish, Italian, French and German read and write the passive: ty_tense_form/5 rows of pass(present) and pass(past) in each, of pass(perfect) in Spanish and French, the auxiliary and the participle (ser, essere, être, werden); the participle agrees with the subject where the row says participle(subject) (Spanish's endings are new rows, ty_participle_ending/5), and a by row is each language's agent (por, da, par, von). Italian da and German von mean from (and of) first, so a passive's adjunct whose words an agent's are too is read as the agent (ty_agent_first/3). Two faults the four found: the passive's '$ty_pword'/2, the words a participle follows, took only `participle' and no `participle(subject)', so no Romance passive was tried; and a split verb's ty_tense_participle/2 bound pass(_)'s tense to the first passive row's, so German `wurde gesehen' (pass(past)) never read, only `wird gesehen'. A negation rule of any tense fits a passive's (ty_tense_fit/2: `no fue visto'). Cost: the round trips of Spanish 0.18 %, Italian 0.12 %, French 0.07 %, German 0.28 % more inferences, English and Persian none |
| 1.102.0 | 4 206 | 52.6 % | an IR shape with no rule 45, `this` 25, a phrase with a relative clause 19, a noun of relation with an adjective 16, a predicate with no rule 16, `that` 13, a negation 10, `no` 10, a generic object 6, `any` 5, an object of `some` 5. Level 1 reads 28 sentences more, each a progressive (`Pigs were wallowing in the mud.`, `The engine is idling.`, `They were trying to find a peaceful solution.`, `Troops are building up on the Iraqi border.`), and 27 of them go into Cocolog; 2 read before as a copula with a compound noun are now the progressive they are (`The children were playing house.`, `They were playing better at the close of the season.`). The IR is a clause in a tense prog(T), its words a ty_tense_form/5 row of prog(T) (English [was, ing], 20 rows of five tenses), ing a new pattern word, the verb's form in -ing, made from its base by English's spelling rules (ty_ing_word/3: `die' dying, `make' making, `run' running, and the verbs of a new ty_verb_list kind ing_double, `begin' beginning) and read back to the base whose own form it is first (`staring' is stare's, not star's). As the passive, it is read after every other reading, with '$ty_prog' on, and only where a word in -ing stands right after a row's word before ing (`is', `was', `been', `be') or after one more word, `not' or an adverb ('$ty_ingw'/2): any word in -ing ahead, `washing' and `building' among them, cost the long sentences a third more. So a word in -ing that is an adjective too reads as the copula first (`The boy is walking.' is walking(the(boy))). At level 2 prog(T) is a tense, the Cocolog template's name round the atom (progressive, past_progressive, future_progressive, perfect_progressive, pluperfect_progressive). Not read: a progressive passive (`is being built`), a progressive in a relative clause or a question, and the other languages' progressive. Cost: English's round trips 0.26 % more inferences, the others 0.01 %; the longest sentence of the three watched, `The steady state theory has been abandoned in favor of the big bang theory.', 1 828 345 inferences, 3.6 % more, under typology_coverage/4's 2 000 000 |
| 1.103.0 | 4 209 | 52.6 % | an IR shape with no rule 45, `this` 25, a phrase with a relative clause 19, a predicate with no rule 16, a noun of relation with an adjective 14, `that` 13, a negation 10, `no` 10, a generic object 6, `any` 5, an object of `some` 5. Level 1 reads no sentence more (the 8 000's IR, dumped before and after, is the same), and 3 of its sentences go into Cocolog, each an object's complement that is a noun phrase of several atoms: the noun phrase's term is the verb's third argument, an indefinite one a(Shape) and no fact, as an infinitive's object is (`A manned earth satellite was considered a necessary research step.` is past(consider(someone, a(manned(nn(earth, satellite))), a(necessary(nn(research, step))))), the satellite's facts beside it; `They painted it a light shade of bluish green.` past(paint(they, it, a(of(light(shade), bluish(green))))); `He was rightly considered the greatest singer of his time.` past(rightly(consider(someone, he, of(greatest(singer), of(time, he)))))). A complement of one atom stays 1.100.0's atom of the object. Read back, the third argument of a verb of the complement list that is a noun phrase's term is that noun phrase after the object (`They considered him a good man.`). Level 1 also reads the progressive passive, a tense pass(prog(T)) of 12 new rows (English pass(prog(present)) [is, being, participle], pass(prog(past)) [was, being, participle], each with `not` too), at level 2 its active's progressive (`The house is being built.` is progressive(build(someone, the(house)))); no sentence of the 8 000 has one. A passive tries those rows only where a word that only they have is ahead (English `being`: '$ty_pprw'/2, '$ty_pprog'): tried in every passive, the rows cost the longest sentence watched 3.6 % more. Not yet: a complement of several atoms that is no noun phrase (`rich and famous`), and the progressive passive's future and perfect (`will be being built`). Cost: English's round trips 0.06 % more inferences, Spanish's and Italian's 0.01 %, the others' none; the longest sentence of the three watched, `The steady state theory has been abandoned in favor of the big bang theory.`, 1 831 270 inferences, 0.16 % more |
| 1.104.0 | 4 256 | 53.2 % | an IR shape with no rule 47, `this` 25, a phrase with a relative clause 19, a predicate with no rule 16, a noun of relation with an adjective 14, `that` 13, `no` 11, a negation 10, `any` 6, a generic object 6, an object of `some` 5. Level 1 reads 51 sentences more, each an adposition phrase alone, phrase(pp(Prep, NP)) (`In direct sunlight.`, `With dry eyes.`, `At the height of her career.`, `Under cover of darkness.`), and 47 of them go into Cocolog: the phrase said of something, the copula of qp(some, thing) with the phrase as its predicate (in(something, direct(sunlight)); an indefinite noun phrase in it its individual and its facts, `With dry eyes.` eye(a(pl(dry(eye)))), dry(...), with(something, a(pl(dry(eye))))). The 4 not: a coordination of noun phrases in it (`With open arms and an ingratiating smile.`, `In the twilight zone between humor and vulgarity.`), `any` and `no` (`Beyond any stretch of his understanding.`, `By no stretch of the imagination.`). Level 1 reads it after the noun phrase alone, only where the first word may begin an adposition phrase (an adposition's first word or a contraction: ty_pp_first/2), in every language (`Im großen Haus.`). Back into English it is the copula, `Something is in direct sunlight.`, which reads to the same Cocolog. Not read: `of` alone (`Of noble birth.`, 6 sentences: `of` is a possessor's, no adjunct's), and an adposition phrase before the subject (1.105.0). Cost: the round trips' inferences the same but Spanish's, 0.004 % more; the longest sentence watched 33 inferences more |
| 1.105.0 | 4 275 | 53.4 % | an IR shape with no rule 47, `this` 26, a phrase with a relative clause 19, a predicate with no rule 16, a noun of relation with an adjective 14, `that` 13, a negation 12, `no` 12, `any` 6, a generic object 6, an object of `some` 5. Level 1 reads 23 sentences more, each with an adjunct before its subject, and 19 of them go into Cocolog: a new row ty_adjunct_front(english, first), one adposition phrase or adverb first (jf(F)), a comma after it or none, the order otherwise the template's, the others at the template's place (jl(F)); the first one is the last of the clause's adjuncts, so the writer puts it at the end (`After the game the children brought friends home for supper.` is clause(bring, ..., [adv(home), pp(for, ...), pp(after, np(game, ...))]), past(after(for(home(bring(the(pl(child)), a(pl(friend)))), supper), the(game))), back `The children brought friends home for supper after the game.`). The 4 not: a negation (`Happily he was not injured.`, `Meanwhile I will not think about the problem.`), `this` and `no`. It is tried only in the clause that begins the sentence (its words are the parse's own, '$ty_words'), and not in a command or a clause with no subject: asked of every clause whose first word is an adposition's, `to` among them, an infinitive's clause read its own infinitive as its first adjunct for ever, and the round trips cost 5 % more; and before an unsaid subject 7 of the 8 000 read false (`Chemically related.`, `Before a woman gives birth her waters break.`). German keeps v2 ('$ty_jfirst'/3 has the kind, so no language asks a table more). The blank template offers ty_adjunct_front as a choice of v2 or first. One reading is wrong and not new: `In England they call life insurance life assurance.` takes `insurance` as an adjective, as the complement reader of 1.100.0 does without the adjunct. Cost: the round trips 0.01 % more inferences at most in each language (the words kept for the parse); the longest sentence watched 115 inferences more |
| 1.106.0 | 4 275 | 53.4 % | as 1.105.0: no English reading changes (the 8 000's IR and Cocolog, dumped before and after, are the same). Italian and German read and write the perfect passive. Italian's rows are essere, `stato' and the participle, each agreeing with the subject (['è', agree(stato), participle(subject)]): a new pattern word agree(Word) is a fixed word that agrees as a participle does (`Le ragazze sono state viste.`). German's are sein, the participle and `worden' ([ist, participle, worden]), the two last words at the clause's end (`Das Mädchen ist vom Jungen gesehen worden.`) or before the auxiliary where the verb is last (`das Mädchen, das gesehen worden ist`): the verb's split puts every word after the first of a verb of three at the end (ty_split_parts/4), and reading takes a last part of two words where the second is a row's last word ('$ty_rest2'/2: `worden`), held to the writer's shape (no `ist gesehen' and `worden': each reading came twice). The passive's gate word of a row with a word after its participle is that word (ty_pword_of/2: `worden`, as `ist` is no passive's word alone). At level 2 both are the active's perfect (perfect(see(the(boy), the(girl)))). Not yet: German `wollen` with a bare infinitive (no `want` row, and no infinitive without its mark), the infinitive after a noun, an adjective or an object in Spanish, Italian, French and German, Persian's subjunctive and passive. Cost: German's round trips 0.08 % more inferences, English's 0.07 % and French's 0.02 % (the split's second branch, tried where a split's last part fails), the others' none |
| 1.107.0 | 4 360 | 54.5 % | an IR shape with no rule 53, `this` 28, a phrase with a relative clause 20, a predicate with no rule 16, `that` 15, a noun of relation with an adjective 15, a negation 14, `no` 12, a generic object 7, `any` 6, an object of `some` 6. THE MEASURE FIRST (the owner's goal of 2026-11-27, every sentence into the IR): of the 3 521 unread sentences, 1 792 have one word no table has and 1 225 none; the commonest such words are words of grammar that ty_closed/2 keeps from the import (`as` 111 sentences, `there` 69, `than` 53, `could` 48, `one` 44, `more` 44, `two` 43, `many` 43, `so` 37, `can` 36, `most` 30, `too` 29, `must` 29). This step makes two groups of them rows of the hand template. The adverbs never, always, often, ever, again, already, almost, quite, rather, even, still, just, also, perhaps, too, so, then, only and yet (ty_adverb/3) read where any adverb stands: 36 sentences more (`They always raise the audio for commercials.`, `It was rather cold.`, `Then he left.`). The numbers one to twelve, twenty to fifty by tens, hundred and thousand, and the quantifiers many, much, few, most and both, are determiners (ty_article/5 rows, new values of ty_values(definiteness, _)): 65 more (`The board has seven members.` is np(member, pl, seven, []), `Most people like eggs.`); `several` stays the adjective it was, whose sentences had their Cocolog. At level 2 a number or a quantifier is an indefinite noun phrase with the word its first modifier, as `several` is (lg_active/2: member(a(pl(seven(member)))), seven(...)), and back from Cocolog the first modifier is the determiner again (lg_count_back/2). No earlier reading of the 8 000 changes. Wrong and new: `Much given to apothegmatic instruction.` (much a determiner of the noun `given`), `One last worried check of the sleeping children.`. Cost: the round trips the same in every language; the longest sentence watched 1 841 210 inferences, 0.5 % more |
| 1.108.0 | 4 389 | 54.9 % | an IR shape with no rule 55, a negation 34, `this` 31, a phrase with a relative clause 21, a predicate with no rule 16, `no` 15, `that` 15, a noun of relation with an adjective 15, a generic object 7, `any` 6, an object of `some` 6. THE MODALS (the owner's goal of 2026-11-27, every sentence into the IR; 190 unread sentences of 1.107.0 hold a modal): each a tense, modal(M) of ty_values(tense, _), words before the base as `will` is -- can, could, may, might, must, shall and should ([can, form(present, pl)], [cannot, ...], [could, not, ...]), ought ([ought, to, form(present, pl)]), each with its copula's ([must, be]) and its passive's ([can, be, participle]) -- and the short forms of not, each a row after its long form's, read and never written: doesn't, don't, didn't (ty_negation/5), isn't, aren't, wasn't, weren't, won't, wouldn't, hasn't, haven't, hadn't, can't, couldn't, mustn't, shouldn't. 60 sentences more, 50 of them a modal's (`He can hear the snap of a twig.' is clause(hear, modal(can), pos, ...), `Cluster bombs cannot be targeted precisely.' clause(target, pass(modal(can)), neg, ...), `Guards must be good blockers.' copula(modal(must), ...)) and 10 a short form's (`She doesn't like sad movies.', `I couldn't control it.'). At level 2 the conditional and each modal are tenses of their own Cocolog names (conditional(Atom), can(Atom)): 29 more into Cocolog, the rest of the new readings negations, which level 2 has no form of yet (14 at 1.107.0, 34 now). No earlier reading of the 8 000 changes. THE TENSE PATTERNS BY THEIR FIRST WORD: the reader tried each pattern of a tense for each agreement before it looked at its words, so the 40 rows of the first cut cost the longest sentence watched 36 % more and the English round trips 6 %; ty_tense_pattern_at/7 takes the patterns whose first word is the words' first, and those that begin with a form, in their order (the dump of the 8 000 the same, test/typology.pl's `modals` holding the order), and ty_tense_fit/2 tests a bound tense with memberchk/2 (a member/2 walked the 8 new tense values for each negation: Spanish 0.3 % more). Cost: the English round trips 1.6 % fewer inferences (18 707 730), Spanish 0.2 % and Italian 0.1 % fewer, the others the same; the longest sentence watched 1 559 733 inferences, 15.3 % fewer. The completeness check asks a verb's form only in the tenses a verb can lack ('$ty_tcheck'/2: not a tense whose every pattern is of any agreement and made of words and a core form or the participle, as the modals' are): the six languages' checks 18 % fewer inferences than 1.107.0's (English 9 800 075, 36 % fewer; Spanish and Italian 2 % more, the 8 new tense values). A question's moved verb read leniently (typology_repair/5) is words of a known count whose words are not known yet: a person's form made from the plural's (`I' from `see') takes as many words (ty_person_form/5), and a pattern no more items than words (ty_tense_pattern_at/7); made of no words, every verb's form was made for each negation row and each modal's pattern, and the first cut's repair of `What the boy sees?' took 740 million inferences, three times 1.107.0's 252 million -- 45 million now, of `Sees the boy the dog?' 15.6 million (1.107.0: 84 million); test/typology.pl ran in 136 s (194 s at 1.107.0) and lesson 06 in 23 s (49 s). A modal's and the conditional's general sentence (`can(append(a, b, c))') is `It can be that append holds for a, b and c.' (lg_holds_tense/3), where any tense but the future said `in the past'. Wrong and new: `Clear the water before it can be drunk.' (clear an adverb before the subject `the water before it'), `She doesn't feel first-rate today.' (`first-rate today' a noun phrase) |
| 1.109.0 | 4 413 | 55.2 % | an IR shape with no rule 56, `this` 34, a phrase with a relative clause 21, a predicate with no rule 18, `that` 17, `no` 15, a noun of relation with an adjective 15, `any` 7, a generic object 7, an object of `some` 6. THE NEGATION AT LEVEL 2 (34 readings of 1.108.0 had no Cocolog for a negation alone, most of them modals' and short forms'): not(Atom) round the clause's one atom, outside its tense and inside nothing (lg_negated/3 in lg_atoms/4), so a modal's is not(at(modal(can), A)), `cannot': `John did not sleep.' is not(at(past, pred(sleep, [const(john)]))), Cocolog is_not(past(is_sleep(john))), the reserved prefix's name as not/1 is Cocolog's, and read back (lg_in_atom/2: is_not of one compound term that is no noun phrase's) its polarity neg again (lg_ir_polarity/3). In a condition the same atom (`If John does not sleep Mary sings.' sing(mary) :- is_not(is_sleep(john))), in a rule's conclusion too (`Floating ribs are not connected with the sternum.'), in a command (`Do not open the door.' is_not(imperative(open(you, the(door))))), in a general sentence `It is not so that append holds for a, b and c.'. A clause of several atoms denied has none (`The dog is not big and black.': not both, or neither?), and an indefinite object stays the individual it is in the positive (`He could not suppress a yawn.' yawn(a(yawn)), is_not(could(suppress(he, a(yawn))))). 24 sentences more into Cocolog, the other 10 negations of 1.108.0 now stopped by another reason (`this' 3, `that' 2, a predicate with no rule 2, the shape 1, `any' 1, an adjunct of `some' 1). No earlier Cocolog changes; the IR is 1.108.0's. Wrong as before: `She doesn't feel first-rate today.' |
| 1.110.0 | 4 422 | 55.3 % | an IR shape with no rule 56, `this` 34, a phrase with a relative clause 21, `that` 20, a predicate with no rule 18, `no` 15, a noun of relation with an adjective 15, `any` 7, a generic object 7, an object of `some` 6. THE SHORT FORMS OF A PRONOUN AND A VERB (the unread sentences of 1.109.0 held he's 17 times, it's 9, that's 6, let's 6, she's 5): a new slot, ty_short_form(L, Words, Word), a word read as Words and never written, its rows English's he's, she's, it's, that's, what's and who's (is), let's (let us), I'm, the persons' 're, 've, 'll and 'd (would), I'm, I've, I'll and I'd written with a capital too, as the words cut them. A short form is opened before anything (ty_unshort/3, once a surface in ty_read_words/7, each of its rows a reading), so the sound check compares the writer's words with the words it stands for, and the writer writes them (`He's family.' is written `He is family.'). 's is never has, nor 'd had: as rows of the first cut they took a main verb's place where the copula read nothing, and 4 of its 17 new readings were wrong (`He's a principal actor in this affair.' as he has an actor, `It's the natural thing to happen.'); without them `He's been dry for ten years.' is unread. 12 sentences more (`It's a shambolic system.', `That's a cockeyed idea.', `We're now quits.'), 9 of them into Cocolog (`That's' is `that', whose determiner level 2 has no form of yet). No earlier reading changes. The tables of the short forms (`'$ty_short_made'/1', `'$ty_shortw'/2' keyed by the word, made with the verb tables): asked of ty_short_form/3, whose rows are all one language's, each read walked them, 80 inferences in German, which has none. Cost: the English round trips 0.4 % more inferences (18 786 042: the writer reads its words again, a few inferences a word), the others 0.1 % at most; the longest sentence watched 1 559 819 inferences, 86 more |
| 1.111.0 | 4 437 | 55.5 % | an IR shape with no rule 60, `this` 34, `that` 21, a phrase with a relative clause 21, `no` 18, a predicate with no rule 18, a noun of relation with an adjective 15, `any` 7, a generic object 7, an object of `some` 6. A NOUN PHRASE'S EXISTENCE (the unread sentences of 1.110.0 held there 69 times and there's 8): exist(T, P, NP), a new IR shape, the words of a new slot ty_existential(L, Words) (English [there]), the copula that agrees with the noun phrase (its rows of a noun phrase predicate, every tense the copula has: `There will be signage.', `There may be some great new gizmo around the corner that you will want to use.'), and the noun phrase read as a phrase alone is, in the case a subject has (ty_exist_clause//2, a sentence and a statement, so in a subordinate and a joined clause too: `If there are any defects you should send it back to the manufacturer.', `Stone is abundant in New England and there are many quarries.'); reading, only where the words begin with the existence's. `there's' is a short form of [there, is]. A language with no row writes none. 25 sentences more (`There were millions of flies.' exist(past, pos, of(np(fly, pl, indef, []), np(million, pl, indef, [])))). At level 2 (lg_active/2) the phrase alone in the present (its individual's facts: `There are laboratories for commercial testing.'), the clause of exist in another tense or denied (`There was a salvo of approval.' past(exist(a(of(salvo, approval))))): 15 of the 25 into Cocolog, the others stopped by `no' (`There was no meeting of minds.'), `every', `any' and `some'. No earlier reading changes. Cost: the round trips 0.01 % more inferences, the longest sentence watched 18 more |
| 1.112.0 | 4 525 | 56.6 % | an IR shape with no rule 62, `this` 34, a phrase with a relative clause 23, `that` 21, a predicate with no rule 20, `no` 18, a noun of relation with an adjective 15, `any` 7, a generic object 7, an object of `some` 6. A BARE NOUN WITH A MODIFIER BEFORE IT, ITS WORD AN ADJECTIVE'S TOO (1 469 unread sentences of 1.111.0 had no word unknown, `Humid air.', `Gin game.' and `Standard English.' among them): since 1.64.0 a bare singular noun's word was no adjective's (`is mortal' the adjective's alone), so `air', `light', `cold', `red' and `game' were no bare noun. Since 1.112.0 such a noun is read where a modifier stands before it -- an adjective or a noun; an adjective with an adposition phrase stands after the noun and is none -- in a pass of its own after every other ('$ty_massr' on, ty_nn_passes/3), asked only in a language whose adjective stands before its noun and where two words in a row could be such a modifier and such a noun (ty_massr_ahead/2), and in that pass no such noun is a copula's predicate (ty_mass_relaxed/2). The first cut, in the plain pass, changed 6 readings, 5 of them for the worse (`Cast anxious glances behind her.' as anxious glancing), and 6 of its 7 copulas with such a predicate were wrong (`The device is small enough to wear on your wrist.', `He was bent double with pain.'). 94 sentences more, no earlier reading changed (the 8 000's IR and Cocolog dumped before and after, and the English written back: `The benign influence of pure air.' stays so); about 10 of the 94 wrong (`Turned red from exertion.' and `Felt light in the head.' a noun red and a noun light, `His dress stops just short of undue elegance.', `Kind words showing understanding and sympathy.', `They finally have the wrinkles pretty well ironed out.', `Years that seemed telescoped like time in a dream.', `It is high time you went to work.', `There's slight chance that it will work.', `Elected to serve ad interim.', `Breathing air fouled and darkened with factory soot.'). 88 of the 94 into Cocolog (`Artists like north light.' like(A, north(light)) :- artist(A)). THE WRITER SETS THE PASS'S FLAG ITSELF (ty_write_massr/3: off first, on only for an IR that holds such a noun, ty_ir_massr/2; ty_reads_as/6 reads the words back under the same flag): the first cut read the flag the last reading had left, so the Cocolog of `Humid air.' read back only after a reading of the pass, and with the flag always on `The benign influence of pure air.' was written `Pure air's benign influence.'. Cost: the round trips 0.11 % more inferences in English (18 808 854), 0.04 % to 0.06 % in the others (the pass asked of every Spanish round trip that read no other way at first was 7.6 % more, ty_order/3's np taken first), the longest sentence watched 2 097 more |
| 1.113.0 | 4 648 | 58.1 % | an IR shape with no rule 64, `this` 34, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 18, a noun of relation with an adjective 15, `any` 7, a generic object 7, an object of `some` 6. AN ADJECTIVE PHRASE ALONE (1 376 unread sentences of 1.112.0 had every word known; among them `Potentially useful.', `Short in stature.', `Unaware of the newborn hope.'): phrase(adj(As)), the adjectives a copula's predicate has (adverbs before them, an adposition phrase or an infinitive after them), read after every other reading and only where the first word is an adjective's or an adverb's (ty_adj_first/2). The first cut, read after the adposition phrase alone, took 11 readings of the clause with no subject (`Fell into a profound sleep.', `Won by a substantial margin.', their past verb an adjective too); read last, none. At level 2 it is said of something, as an adposition phrase alone is (lg_phrase/2: `Short in stature.' in(short(something), stature)), back into English `Something is short in stature.'. A PERSON'S OR AN ANIMAL'S BARE NOUN WITH A MODIFIER, in a phrase alone (`Tragic hero.', `Sacrificial lamb.', `Domestic servant.'; '$ty_phrase' yes, ty_mass_ok/3): since 1.64.0 a bare noun was no person and no animal (`Boy sees the dog.'), and in a clause, or with no modifier, it is still none. 126 sentences more, 27 of them a person's or an animal's bare noun, no earlier reading changed and no earlier sentence written back in other words (the 8 000's IR, Cocolog and English dumped before and after); about 6 of the 126 wrong (`Right of search.' an adjective right, `Too numb with fear to move.' and `Too pressing to permit of longer delay.' their infinitive a noun, `Naturally begotten child.' naturally(begotten(...)) a fact of an adverb, `Looking for extrinsic aid.' and `Damning with faint praise.' a verb's -ing form an adjective, as WordNet's adjectives have it). 123 of them into Cocolog. Cost: the round trips 0.06 % more inferences in English (18 820 830), at most 0.02 % in the others, the longest sentence watched 1 561 more |
| 1.114.0 | 4 664 | 58.3 % | an IR shape with no rule 66, `this` 34, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 18, a noun of relation with an adjective 15, a generic object 8, `any` 7, an object of `some` 6. `AS' (the unread sentences of 1.113.0 held it 111 times, 55 of them its one unknown word): an adposition (`They used umbrellas as shades.', `His concluding words came as a surprise.', `Meek as a mouse.', `Constant as the northern star.') and a subordinator of a kind of its own (ty_values(subordinator, _): `She felt no discomfort as the dentist drilled her deadened tooth.', no level-2 form yet, as `because'). AN OPERATOR'S NAME IS A RESERVED NAME in Cocolog (lg_reserved/2 asks current_op/3 of the name at the arity its operator takes), written with is_ as a builtin's is: through 1.113.0 the writer wrote as(meek(something), a(mouse)) as `meek(something)as a(mouse)' and table(a(...)) as `table a(...)', text that reads back but no reader of Cocolog expects; 4 earlier Cocolog texts changed so, each `table' (`A petticoated table.' is_table(a(petticoated(table)))). 21 sentences more, no earlier reading changed, no earlier sentence written back in other words; 3 of the 21 wrong (`It is sure as shooting that they will come.', `The daily body count increased as the war went on.' a relative clause with no marker, `Asphyxiation is sometimes used as a form of torture.' a copula's adjective used where a passive stands). 16 of them into Cocolog. Not yet: `as ... as' (`As unperceptive as a boulder.', `Her face was as hard as stone.'), `as if', `as to', `such as', `as soon as', `as well as'. Cost: the round trips 0.04 % more inferences in English (18 827 838), none in the others |
| 1.115.0 | 4 678 | 58.5 % | an IR shape with no rule 66, `this` 34, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 18, a noun of relation with an adjective 15, a generic object 8, `any` 7, an object of `some` 6. `ONE'S' (the unread sentences of 1.114.0 held it 20 times, 17 of them its one unknown word): a possessive pronoun of English, the possessive of pron(3, sg, zero), the person no words name, as a clause's with no subject (`Catch one's breath.' clause(catch, imperative, pos, pron(2, sg, _), of(pron(3, sg, zero), np(breath, ...)))). At level 2 it is someone, as that subject is (imperative(catch(you, of(breath, someone)))), and back into English a possessor someone is `one's' (lg_const_np/4): through 1.114.0 of(breath, someone) came back as a name, `Catch Someone's breath.'. 14 sentences more, all right, all into Cocolog, no earlier reading changed and no earlier sentence written back in other words. Not yet: `oneself' (`To create a notional world for oneself.'), an infinitive alone (`To improve one's competitive position.'). Cost: none in the round trips |
| 1.116.0 | 4 717 | 59.0 % | an IR shape with no rule 67, `this` 35, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 18, a noun of relation with an adjective 15, a generic object 8, `any` 7, a name alone 7 (`The Latin Quarter.`, a phrase of a name: no fact). A NAME WITH ITS ARTICLE (a probe of 1.115.0 took one word at a time out of each unread sentence with no word unknown, 1 253 of them, and asked whether the rest reads: `the' was the word 94 times, nearly always before a name -- `the Rhone', `the Senate', `the Middle Ages'): the definite article of no gender before a name's words is the name's, name('the Rhone') (ty_name_article/2, in a language whose definite article has no gender: English), as a name stands -- a role, a possessor (`The valley of the Rhone.', `the Earth's surface'), an adposition's phrase -- but never before a person's given name alone (ty_person_name/2, a name row of a person: `The John sleeps.' is no sentence, `the Roman Empire' a name; so `The Alpha and the Omega, ...' is not read, `Alpha' and `Omega' being given names in the names table). At level 2 it is a constant the_Name (the_rhone) as any name is, and back into English its article is small (lg_name_written/2: `the Rhone', where through 1.115.0 a constant's every word took a capital). 45 sentences more, no earlier reading changed and no earlier sentence written back in other words; about 4 of the 45 wrong (`The Allied powers.' and `The Welsh marches between England and Wales.' a capital adjective a name, `The Bills' upset victory over the Houston Oilers.', `The McGuffin was a key element of Alfred Hitchcock's films.'). 39 of them into Cocolog. Cost: none in the round trips |
| 1.117.0 | 4 741 | 59.3 % | an IR shape with no rule 67, `this` 35, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 19 (`He spared them no abuse.`, new), a noun of relation with an adjective 15, a generic object 8, `any` 7, a name alone 6. A VERB WITH TWO OBJECTS (a probe of 1.116.0 found 161 unread sentences with a verb of giving, sending or telling, `gave the customer a demonstration' among them): after a verb ty_verb_list(L, two_objects, Base) names (English: 43 verbs by hand, none of the complement list's -- WordNet's frame `Somebody ----s somebody something' would give them, and WordNet is not on this box), io(Indirect, Direct), each a role's noun phrase, read where a plain object does not read the clause (ty_object//4, its last reading). The second object is no bare noun after a noun's (ty_io_ok/2: `He got an estimate from the car repair shop.' stays one compound noun, `a limited edition of Bach recordings' is unread; after a pronoun or a name it may be: `Wished him luck.'), no `a' with a unit (`three square meals a day' is a rate, lexicon/unit.txt), and the first no noun with a relative clause (`The professor wrote the text that he assigned students to buy.' is unread); an infinitive after the second object's noun of the infinitive list is the noun's (ty_head_noun/2: `The holiday gave us the opportunity to visit Washington.'). At level 2 a predicate of three, each object's facts beside it (`He gave the customer a demonstration.' past(give(he, the(customer), a(demonstration))), demonstration(a(demonstration))), and back (lg_atom_ir/4 of a verb of the list). 25 sentences more, all right, no earlier reading changed and no earlier sentence written back in other words; 24 of them into Cocolog. Not yet: the passive of a verb with two objects (`The boy was given a passing grade.'), a question about the second object (`What did he give her?'), the other five languages (Spanish `Le dio el libro a María.', the indirect object an adposition phrase). Cost: within 0.03 % in the round trips |
| 1.118.0 | 4 755 | 59.4 % | an IR shape with no rule 68 (`They wanted to repeal all the legislation that imposed economic controls.`, a relative clause inside all(...), new), `this` 35, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 19, a noun of relation with an adjective 15, a generic object 8, `any` 7, a name alone 6. ALL BEFORE A DEFINITE NOUN PHRASE (the probe of 1.115.0 named `all' 32 times; 33 unread sentences of 1.117.0 had `all' before an article, a possessive or a demonstrative): through 1.117.0 `all' was only a determiner, np(dog, pl, all, []) (`All dogs bark.', a rule at level 2), and `All the dogs bark.' was unread. Now all(NP) where a noun phrase stands -- a role (ty_role//4) and where none stands (ty_np_phrase//3: an adposition's phrase, a phrase alone) -- of a definite noun phrase, one with a demonstrative, a possessed one, and either with a relative clause or an adposition phrase (ty_all_np/1), after the words of a new template table, ty_predeterminer(L, Kind, Words) (English `all'; the other five languages have no row yet: Spanish `todos los perros' agrees in gender and puts the role's mark before `todos'). The two clauses have all(NP) in the head and ask '$ty_predet_made'(L) first: asked after a lookahead alone, the round trips cost German 0.86 % more. At level 2 the constant all(T) round the noun phrase's term, the whole group (`All the dogs bark.' bark(all(the(pl(dog)))), `He paid all his bills by check.' past(by(pay(he, all(of(pl(bill), he))), check))): a term to the Cocolog reader (lg_det_term/1), its facts a phrase's (lg_term_facts/2: `All the comforts of home.' comforts(all(of(comforts, home)))), and back into the IR by lg_const_np/4. 15 sentences more, no earlier reading changed and no earlier sentence written back in other words; 2 of the 15 wrong (`She went all the way with him.', an adverbial read as go's object; `Made an effort to cover all the reading material.', the complement `material' of make, which the sentence without `all' reads the same way since 1.100.0). 14 of them into Cocolog. Cost: the round trips +0.33 % in English, at most +0.12 % in the other five |
| 1.119.0 | 4 783 | 59.8 % | an IR shape with no rule 68, `this` 36, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 19, a noun of relation with an adjective 15, a generic object 8, `any` 7, a name alone 6. A POSSESSED HEAD WITH ITS OWN POSSESSIVE PRONOUN (the probe of 1.115.0 named `his' 25 times: `His love of music.' was unread, `His house in Paris.' read): where the possessed keeps its article (English `of'), the head part of ty_poss//5 reads a possessive pronoun's phrase too, of(Possessor, of(Pronoun, NP)) (ty_poss_head_pron/3: `His evasion of his creditors.' of(of(pron(3, sg, m), np(creditor, pl, def, [])), of(pron(3, sg, m), np(evasion, sg, def, [])))), asked only where the next word is a possessive pronoun's and never in a language whose possessive pronoun is a clitic (ty_poss_head_ahead/2). The first cut wrote the head's test `{ var(NP) ; NP = np(...) }` before the plain noun phrase, which read the head twice on backtracking: the round trips cost Persian 37 % more, French 4.8 % and German 4.0 %; as an if-then-else, at most 0.29 %. At level 2 the inner possessive's term inside the outer one (`His love of music.' love(of(of(love, he), music)), `Her acceptance of the gift encouraged him.' past(encourage(of(of(acceptance, she), the(gift)), he))), a term to the Cocolog reader (lg_det_term/1), its facts the inner noun's (lg_shape_facts/3), read back by lg_const_np/4. And 1.117.0's two objects take no bare noun alone as the first (ty_io_ok/2: `She denied being an egghead.'). 30 sentences more and one earlier reading better (`Acts contrary to our code of ethics.', our code of ethics one phrase where 1.118.0 read the acts contrary to our code of ethics), no earlier sentence written back in other words; 3 of the 30 wrong (`Sparing in their use of heat and light.', `light' outside the phrase; `He tried to clear his head of the whisky fuzz.', clear ... of a removal; `His shouted words of encouragement could be heard over the crowd noises.', a passive read as an adjective). 28 of them into Cocolog. Cost: the round trips none in English, Spanish and Italian, at most +0.29 % in the other three |
| 1.120.0 | 4 796 | 60.0 % | an IR shape with no rule 68, `this` 36, a phrase with a relative clause 23, `that` 21, a predicate with no rule 21, `no` 19, a noun of relation with an adjective 15, a generic object 8, `any` 7, a name alone 6. THE COMPARATIVE (53 unread sentences of 1.119.0 had `than'; no comparative form was in any table: `taller', `happier' were unknown words): adv(more, A), the graded adjective of 1.90.0 with the adverb of a new template table, ty_comparative(L, Adverb, Short, Endings) -- English more, an adjective of one syllable or of two that ends in y, le or ow one word, its last letters replaced by the first ending that fits ([y-ier, e-er, double-er, ''-er]: happier, larger, bigger, taller), any other with `more' (`more approachable'), and ty_irregular_comparative/3 (better, worse, farther). ty_cmp_word/4 makes the word and reads it, each ending's base asked whether it is a short adjective whose comparative is the word, and no adposition's or noun's word is one (`After full moon comes the waning moon.' is no aft's comparative); `more' before a short adjective is no reading. `than' is an English adposition that begins only a comparative's phrase ('$ty_than_ok', as `of' an adjective's: `His contention contains more than an echo of Rousseau.' is no adjunct of `than'). Read in a copula's predicate and before a noun (`A more clement judge reduced the sentence.'). At level 2 a predicate named by the comparative's word (lg_cmp_name/3): of two with what `than' names (`John is taller than Mary.' taller(john, mary), the second measure's line written by hand at 1.69.0; `better than his digestion' better(..., of(digestion, he))), of one alone (`The water is colder.' colder(the(water))), `more_approachable' for a long adjective; back by lg_cmp_meaning/3. The text flag asked word by word cost the English round trips 6 % more; one search over the joined text first (ty_cmp_in_text/2), 0.56 %. 13 sentences more, no earlier reading changed and no earlier sentence written back in other words; none of the 13 wrong (`The new hybrid is more resistant to drought.' says more(resistant(...)) inside to/2, no predicate of its own). All 13 into Cocolog. Not yet: `much' or `no' before a comparative (`much larger', `no heavier'), `than' with a clause (`than he is'), a comparative noun phrase with `than' (`a gentler disposition than a mule'), `less', `as ... as', the superlative, and the other five languages. Cost: the round trips +0.56 % in English, at most +0.19 % in the other five |
| 1.121.0 | 4 841 | 60.5 % | an IR shape with no rule 68, a phrase with a relative clause 23, a predicate with no rule 21, `no` 20, a noun of relation with an adjective 15, a generic object 8, `any` 7, `that` 6, an object of `some` 6, a name alone 6. A NOUN PHRASE WITH A DEMONSTRATIVE (`this` 36 and `that` 21 at 1.120.0): a constant at level 2 as a definite one is, the determiner round its term -- this(T), that(T), a plural's that(pl(road)), a possessed one's this(of(style, shoe)) (lg_entity/3, lg_possessed/4); back by lg_const_np/4, and the Cocolog reader takes the term as a constant's shape (lg_dem_shape/1). 45 sentences more into Cocolog (`This matrix is idempotent.' idempotent(this(matrix)); `Park your bag in this locker.' imperative(in(park(you, of(bag, you)), this(locker)))), no IR changed (level 2 alone) and no earlier sentence written back in other words. None of the 45 wrong for the demonstrative; one shows an IR read wrong before (`This street lay uphill.' uphill(this(street(lay(uphill))))). Not yet: `this' 4 and `that' 6, each in a sentence with another reason (a when clause, `no', an adposition phrase after the noun). Cost: none to the IR's readings and round trips (logic.pl alone, which they do not load) |
| 1.122.0 | 4 872 | 60.9 % | an IR shape with no rule 68, a phrase with a relative clause 23, a predicate with no rule 21, `no` 20, a noun of relation with an adjective 15, a generic object 8, `any` 7, `that` 7, an adjunct of `every` 6, an object of `some` 6. A LINKING VERB'S COMPLEMENT (the unread sentences of 1.121.0 held a linking verb 115 times: `became' 10 to 3 read, `remained', `seemed'): sc(Predicate), a new object of a clause, after a verb of a new template row, ty_verb_list(L, linking, Base) -- English appear, become, feel, get, go, grow, look, prove, remain, seem, smell, sound, stay, taste, turn -- a predicate said of the subject, an adjective's or a noun phrase's, read by ty_ocomp_pred//3 as an object's complement is (1.100.0), the last reading of an object ('$ty_scv'/2), so a plain object wins (`He turned the page.'). 40 sentences more into the IR (`The situation became ugly.', `Get ready.', `The arrow went wide of the mark.', `Has gone completely haywire.', `You can lean on me if you get tired.'), and 2 read better (`Turned red from exertion.' and `Felt light in the head.' were noun phrases, `turned red' and `felt light'); no earlier sentence written back in other words, 33 of the 40 written back the same. About 2 doubtful: `Turned sideways to show the profile.' and `The blade turned uppermost.' read an adverb of direction as an adjective. At level 2 the verb's second argument is the atom a copula would make of the subject: past(remain(the(witness), silent(the(witness)))), seem(the(dog), very(old(the(dog)))), a rule become(A, old(A)) :- dog(A); the Cocolog reader reads it as an atom where the verb is a linking one (lg_in_atom/2), and back it is sc(Predicate) where its innermost first argument is the subject (lg_fun_first/2). 31 of the 40 into Cocolog; not 9: two adjectives (`His arguments seemed shallow and tedious.', the object complement's complement/1), `because', and the rest's other reasons. Not yet: an infinitive after a linking verb (`The break seems to have been caused by a fall.'), `like' after one (`seem like a parade'), a linking verb in a relative clause at level 2, and the other five languages. Cost: the round trips +0.00 % in English, at most +0.03 % in the other five (German) |
| 1.123.0 | 5 371 | 67.1 % | an IR shape with no rule 85, a phrase with a relative clause 23, `no` 22, a predicate with no rule 22, a noun of relation with an adjective 16, `that` 8, a generic object 8, `any` 7, an object of `some` 7, an adjunct of `every` 6. EVERY WORD WORDNET KNOWS (1 522 unread sentences of 1.122.0 had one word no table had, 1 464 of the 1 667 such words in WordNet's index): the English lists were SemCor's counted lemmas, 8 915 nouns, 3 616 verbs, 1 149 adverbs; `lexicon/build.pl -- --every' writes every lemma of WordNet 3.0's index.noun, index.verb and index.adv (every_noun.txt 36 073, every_verb.txt 8 265, every_adverb.txt 2 974) and every verb with an intransitive frame (every_vi.txt 3 679, vi.txt's 1 200 first). The English import reads them after every other file, a word only where no other file and no vocabulary has it (ty_lexicon_new/2): with every lemma, rare senses of known words (`see' a noun, `small' an adverb, `mouse' a verb) cost the English round trips 19 % more inferences; so read, 2 %, all of it `doe', whose plural is `does'. build.pl leaves out an uncounted lemma that is another word's form -- a plural, a verb's -s, -ed or -ing, a line of the .exc files -- or a noun whose plural is one, or a name the data files write only with a capital (`socrates' was a noun, and `Socrates is human.' read two ways; `fields' read as one field, `twitching' took `His face is twitching.' from the progressive, `physic' took `Theoretical physics.'); so filtered, the round trips cost what 1.122.0's do, in every language. The nouns of the template are 38 082 rows where they were 20 007, the verbs 8 535 where 5 233, the adverbs 2 683 where 1 081; the English load takes 0.71 s where it took 0.42. 533 sentences more into the IR (`Scald the milk.', `The engine reciprocates the propeller.', `Music is a good relaxer.', `The gentleness and fatherliness of the strange old man eased her fears.'), none lost, 4 earlier readings changed: 2 better (`Ream oranges.' and `Reseat Carnegie Hall.' commands), 1 as good (`Stewed in its petty provincialism ...' a clause with no subject), 1 worse (`Streets canopied by stately trees.' a clause); no earlier sentence written back in other words, 419 of the 533 written back the same. 499 of the 533 into Cocolog. The known_* files stay SemCor's: the tagger's judge reads them. Not yet: the 203 unknown words WordNet has not (a possessive of a name, `boy's'; hyphen words, `blood-brain'; closed words, `anyone', `although'; typing errors), and the closed words no table has (in the unread sentences of 1.122.0 `such' 25 times, `something' 10, `less' 10) |
| 1.124.0 | 5 544 | 69.3 % | an IR shape with no rule 86, a phrase with a relative clause 25, `no` 23, a predicate with no rule 23, a noun of relation with an adjective 16, `that` 8, a generic object 8, an adjunct of `every` 7, `any` 7, `this` 7. EVERY ADJECTIVE, AND WORDS OF ANY LENGTH (of the 2 367 unread sentences of 1.123.0, 1 050 had a word no table had, 361 of the 925 such words longer than twelve letters, and 337 sentences no other unknown word): build.pl's word filter stops at twelve letters, so `unsympathetic', `uncompromising' and `unfortunately' were in no file. Since 1.124.0 the every_* files take every lemma of three letters or more (lx_every_word/1), and every_adjective.txt every adjective of index.adj (15 936, after the filters of 1.123.0), read by the English import as the other every_* files are. 39 582 nouns, 8 394 verbs, 3 604 adverbs; the template's nouns are 41 007 rows, its verbs 8 651, its adjectives 19 458 where they were 18 315, its adverbs 3 313; the English load takes 0.90 s. 181 sentences more into the IR (`Uncompromising honesty.', `He used that word intentionally.', `The ray has a dorsoventrally flattened body.', `His suspiciousness destroyed his marriage.'), none lost, 2 earlier readings changed, both better (`Supernumerary ornamentation.', `A mammoth multinational corporation.': an adjective where a noun stood); no earlier sentence written back in other words, 153 of the 181 the same. 173 of the 181 into Cocolog. Cost: the round trips as 1.123.0's in every language |
| 1.125.0 | 5 549 | 69.4 % | an IR shape with no rule 89, a phrase with a relative clause 25, a predicate with no rule 23, `no` 23, a noun of relation with an adjective 16, `that` 8, a generic object 8, an adjunct of `every` 7, `any` 7, `this` 7. SUCH (of the 2 186 unread sentences of 1.124.0, 25 had `such' and none read): a second predeterminer, such(NP) before an indefinite or a bare noun phrase (ty_predeterminer(english, such, [such]), ty_such_np/1: `He is such a baby.', `Graduates well equipped to handle such problems.', `in such a situation'), in a role, alone and as a copula's predicate (ty_copula_kind/3: the kind only where the language has the row; a ty_predicate_kind/2 row for an unbound predicate cost Spanish's round trips 0.8 % more), and `such as' an adposition of two words (`Male domestic animals such as stallions serve selected females.'). 15 sentences more into the IR, none lost, no earlier reading changed and no earlier sentence written back in other words; 10 of the 15 written back the same. 1 wrong: `He was in such a state you just couldn't reason with him.' takes the result clause for a relative clause with a gap. One is not written back: `Unchivalrously, the husbands who ...' -- an adjunct before the subject with a relative clause, the same without `such'. 5 into Cocolog, the `such as' ones, such_as(T, X) an adposition's predicate; such(NP) has no form at level 2 yet (determiner(such)). Not yet: `such ... that', `such ... as' with its own clause (`such semiprecious stones as amethyst'). Cost: the round trips +0.39 % in English, at most +0.14 % in the other five (German) |
| 1.126.0 | 5 549 | 69.4 % | an IR shape with no rule 89, a phrase with a relative clause 25, `no` 23, a predicate with no rule 23, a noun of relation with an adjective 16, `that` 8, a generic object 8, a reflexive pronoun 8, an adjunct of `every` 7, `any` 7. REFLEXIVES (of the 2 171 unread sentences of 1.125.0, 28 had a reflexive pronoun and none read): refl(Pronoun), the template's ty_pronoun(L, r, Words, Conditions) rows (English's eight, `myself' to `themselves'), where an object stands (`She expressed herself pithily.', `The boy threw himself heartily into his work.') or an adposition's object (`Perfectly poised and sure of himself.'), and in an infinitive (`A reluctance to commit himself.'); it agrees with its clause's subject in person and number (ty_refl_agrees/1), a subject no words say with any (`Found themselves on the wrong road.' is no command of `found'). 8 sentences more into the IR, none lost, no earlier reading changed and no earlier sentence written back in other words; all 8 written back the same. 1 wrong: `Found themselves in a bad way financially.' takes `bad' for a noun and `way' for an adverb (both are in the main lexicon; the reading with np(way, sg, indef, [bad]) is the second). None into Cocolog: a reflexive pronoun has no form at level 2 yet (pronoun(reflexive)). Not yet: `oneself' (`Exert oneself.'), an emphatic reflexive after a noun phrase (`made by the president himself', `The law itself was unclear'), `of' before a pronoun (`She never lost control of herself.'; `control of him' does not read either), a number after the article (`The two lovers killed themselves'), `the living' as a plural. Cost: the walks of every pronoun row (ty_table_word/2, the closed-word test, ty_ppron_in/2) took the eight rows into each test of a word, +0.64 % in English; they ask an index made at load now ('$ty_pron_word'/2, '$ty_pron_rowf'/3), and the round trips cost 0.94 % less in English than at 1.125.0, 0.4 % to 1.3 % less in the other five |
| 1.127.0 | 5 571 | 69.6 % | an IR shape with no rule 89, a phrase with a relative clause 25, `no` 23, a predicate with no rule 23, a noun of relation with an adjective 16, `that` 8, `this` 8, a generic object 8, an adjunct of `every` 7, `any` 7. THE NOT-DONE LIST OF 1.126.0. A number after a definite determiner (`the two lovers', `these three pions', `his few possessions'): the first item of the noun phrase's list of adjectives, np(lover, pl, def, [two]), read and written right after the article ('$ty_count_word'/4, from English's ty_article/5 rows of a number, `many' and `few'; not `one'), the(pl(two(lover))) at level 2. `of' before a pronoun opens a noun's adposition phrase, np_pp(NP, pp(of, Pronoun)) (`She never lost control of herself.', `Look on the bright side of it.'), where the pronoun ends its noun phrase (`of her fingers' stays the possessor). `oneself' is a reflexive (gender one) of any subject (`Exert oneself.'). An emphatic reflexive right after a noun phrase is emph(NP, Pronoun), its noun phrase at level 2 (`The law itself was unclear on that point.', `made by the president himself'). An adjective alone after `the' is a group subject, group(A), by a new template row, ty_adjective_group(L, Def), the(group(A)) at level 2 (`The poor knew themselves.'), only as a subject and of an adjective that is no noun's word: after an adposition or as an object a word the tables know only as an adjective read as one (`in the textbook': known_adj.txt keeps every_noun.txt's noun from the tables). A reflexive at level 2 is its clause's subject where that is a constant (lg_refl/2: `She expressed herself pithily.' past(pithily(express(she, she)))), and back from Cocolog an atom of two with one pronoun's constant twice (or a plural noun phrase's) says the second as a reflexive first. 17 sentences more into the IR, none lost; 1 reading changed, from one wrong reading to another (`Her acrid remarks make her many enemies.': an object complement, now her many enemies; neither has `her' as the one the enemies are made for); 14 of the 17 written back the same, 3 in other words (`between her two children's birth', and two faults of the writer: `May be joined actually together', `She lost control of herself never.'). 2 of the 17 wrong: `He made an honest woman of her.' (the `of her' is the verb's, not the noun's) and `Your willingness after these six arduous days to remain here.' (the infinitive is put on `days'). 22 more into Cocolog: 16 of the 17 and 6 reflexive readings of 1.126.0. Not yet: `the living' (an adjective that is a noun's word too), a group after an adposition or as an object (`for the poor'), adjectives joined in a group (`the poor and disabled'), an emphatic reflexive before a verb a sense row reads by the word before it (`The boy himself saw the dog.': `saw' the tool), a number after the article in the other five languages (their templates have no article row of a number), `of' before a pronoun after a verb (`spoke well of them'). Cost: a call more for each noun phrase (the number's split in writing, its fact in reading) and for each subject (the group's article); the round trips +1.38 % in English, +0.50 % to +1.13 % in the other five |
| 1.128.0 | 5 785 | 72.3 % | an IR shape with no rule 90, a phrase with a relative clause 26, a predicate with no rule 25, `no` 23, a noun of relation with an adjective 16, a generic object 9, `that` 8, `this` 8, an object of `some` 8, an adjunct of `every` 7. HYPHENATED WORDS (of the 2 146 unread sentences of 1.127.0, 782 held a word the tables did not know, 312 of them one word alone, a hyphenated one; with its last part in its place 203 of the 312 read): WordNet's hyphenated lemmas, 7 028 of the four indexes, are words of the every_* files since 1.128.0 (lexicon/build.pl's lx_index_words/3 and the import's ty_az_word/1 take a hyphen between two letters: 1 656 nouns, 267 verbs, 2 778 adjectives and 106 adverbs more, each taken only where no other table has it, as every every word is), a word of its class like any other, its meaning the word (`A low-level job.', `He sat on the floor cross-legged and meditated.', `His office was a hole-in-the-wall.'), a quoted atom in Cocolog ('low-level'(a('low-level'(job)))). 221 sentences more into the IR, every one with a hyphen, 219 of them of the 312; 2 lost, both wrong before (`Ox-eyed Juno.', `White-bread America.' were one name each; an adjective before a name has no reading); 1 changed from one wrong reading to another (`She doesn't feel first-rate today.': `first-rate' now an adverb, not the linking verb's adjective). 207 of the 221 written back the same, 13 in other words (`The typewriters' clickety-clack.'), 1 not at all (`Respect for law which every right-minded citizen ought to have.'). Of a sample of 25, 1 wrong (`A two-handed crosscut saw.' reads `saw' as the verb, an older fault of a noun before a noun). 214 more into Cocolog. Not yet: a hyphenated word WordNet does not know (`five-speed', `laser-guided': 66 of the 307 words of the 312 sentences), two hyphens as a dash (`close--palpable'). Cost: none to the round trips (no word of the bench is new); the English load about 0.2 s more |
| 1.129.0 | 5 841 | 73.0 % | an IR shape with no rule 90, a phrase with a relative clause 26, a predicate with no rule 25, `no` 23, a noun of relation with an adjective 17, a generic object 9, `that` 8, `this` 8, an object of `some` 8, an adjunct of `every` 7. THE NOT-DONE LIST OF 1.128.0. TWO HYPHENS ARE A DASH between two sentences of one text, dash(IR1, IR2) (ty_dash_split/3, its own clauses of typology_read/4 and typology_write/4): the words before it read as a statement alone, the words after it as a sentence with the text's end mark; written with no space either side and no capital after it; at level 2 the items of both, as a text of two sentences is read (lg_text_items/4), and back from Cocolog two sentences (`That intangible thing. The soul.`). Of the 10 unread sentences of 1.128.0 with a dash, 4 read (`That intangible thing--the soul.`, `An uncouth soldier--a real tough guy.`, `Fortuitous encounters--strange accidents of fortune.`, `The air was warm and close--palpable as cotton.`); the other 6 have a part no shape reads (`The day is still young.`: `still` is an adjective's word too, and no such word grades an adjective). A HYPHENATED WORD NO TABLE HAS (74 of them in the unread sentences of 1.128.0) takes the class of its last part, by the template's new row ty_hyphen_word(english, last): an adjective, its meaning the word, where the last part is an adjective's word, a participle, a word of -ed or -d after a noun's or a verb's, or a verb's word of -ing (`well-wired`, `lesser-known`, `broad-nibbed`, `current-carrying`); a noun where it is a noun's word, its forms the last part's (`fortune-teller`, a person; `five-speed`, `income-tax`); both where both hold, and a word of -ing is a noun too (`story-telling`); a part with a capital first makes the lowered word's rows and a ty_capital/3 row (`Atlanta-based`, `African-American`, `Judeo-Christian`). The rows are made the first time a text has the word, and for an IR's meaning only where a write fails (walked at every write, the round trips paid 1.3 % more inferences). A plural last part's row has that word for its plural: left unbound in the first build, `of` read as the plural of `anglo-saxon` in every sentence after `the Anglo-Saxons`, and one measure lost 1 658 sentences. 44 sentences more. A GROUP (ty_adjective_list(english, group, Base), 43 adjectives) is one after an adposition and as an object too, where the text has a group's article before a listed adjective ('$ty_pgrp'), and a listed adjective is a group's though it is a noun's word (`The living knew themselves.`); a group's adjectives may be joined, group(and(As)), at level 2 the(group(and(poor, disabled))) (`The zakat is earmarked for the poor and disabled.`, 1 sentence more). AN EMPHATIC SUBJECT OF EVERY VERB: the animacy templates/roles.pl asks of eat, see and sleep's subjects looked at no emph(NP, _) (ty_np_animacy/3; 1.127.0 put it down to sense rows, which English has none of): `The boy himself saw the dog.` reads. `OF` AFTER A VERB: a verb of ty_verb_list(english, of_adjunct, ...) takes an adposition phrase of `of` where it has no object (`consist`, `approve`, `speak`, `smell`, `dispose`, 24 verbs), one of of_object with an object or in the passive (`remind`, `accuse`, `warn`, 14 verbs): the first adposition phrase read ('$ty_of_ok'). A first build with one list took the object's `of` from 8 readings (`He can hear the snap of a twig.`). 8 sentences more, and 1 changed from wrong to right (`They accused the paper of biased coverage of race relations.`: the paper of biased coverage was one noun phrase). In all 57 more into the IR, 0 lost, and 56 more into Cocolog (`The okapi is a short-necked primitive cousin of the giraffe.`: a noun of relation with an adjective); 47 of the 57 written back the same, 10 in other words. Wrong among the 57: `The brain was protected from the large molecules of the virus by the blood-brain barrier.` (`by` joined to the molecules, an older fault of an adjective's phrase), `Her Sunday-go-to-meeting clothes.` (`clothes` the verb), `Our homework consisted of ten problems to solve.` (`to solve` a purpose, not the problems'). The typology floor is 6 127. Cost (the round trips, inferences): English +0.56 % (19 151 916 to 19 259 872), Spanish +0.25 %, Italian +0.29 %, Persian +0.24 %, French +0.26 %, German +0.29 %; the English load no more. Not yet: an adverb that is an adjective's word before an adjective (`still young`), a dash whose part reads in no shape, groups joined with commas (`The poor, and the maimed, and the halt, and the blind.`), a hyphenated word with a part that is no word (`trompe-l'oeil`, `hair's-breadth`, `cut-out`, `jumping-off`). |
| 1.130.0 | 5 856 | 73.2 % | an IR shape with no rule 90, a phrase with a relative clause 27, a predicate with no rule 25, `no` 23, a noun of relation with an adjective 17, an adjunct of `every` 9, a generic object 9, `that` 8, `this` 8, an object of `some` 8. NEXT: THE PARTICLES. English `up`, `down`, `out` and `off`, closed words with a phrasal verb's row (ty_phrasal/5), have an adverb's row each and (`down`, `off`) an adposition's in templates/english.pl; such a word ('$ty_padv'/2, made at load: not `in` or `on`, which are adpositions alone) is a clause's adjunct only where the clause's verb has no phrasal row with it ('$ty_jv', the verb and its object, set where the adjuncts are read; ty_padv_ok/2): `The music surged up.`, `The engine chugged down the street.`, `He banked the shot off the backboard.`; `He gave up.` stays give_up. It is an adverb only in a clause with no object (`Found himself loaded down with responsibilities.` is none) and an adposition only before a phrase with an article (ty_pp//3: `The stock market is down today.` is none), and no adverb before a verb or an adjective (`Trump up charges.`). A first build with `up` an adposition read `up` wrong; one whose gate held `in` and `on` too lost 24 sentences. 17 sentences more. `ALL` BEFORE A SINGULAR NOUN: the row ty_article(english, all, any, sg, all) (`All due respect.`, `He wanted to save her life at all cost.`, `the speedy decline of all manhood`), but no verb's object, no copula's predicate and no noun of a person or an animal (ty_all_sg_fits/3, asked where the words hold `all`: `He painted all day in the garden.`, `The reviews were all positive.` and `All dog swims.` are none). 4 sentences more. THE PLURAL FIRST: the row made a phrase's `hands` and `eyes` the singular nouns WordNet has of those words (`All hands on deck.`), as `the` did already where no verb says the number (`The hands on deck.`). A word that is a noun's singular and another noun's plural ('$ty_both'/2, 187 English words, made at load) is read as the plural first: its readings stand as facts before ty_noun_form/6's two clauses, the plural ones first, and a clause that cuts and fails for each of them keeps the two from giving it again (ty_both_forms/2); the index finds them only for such a word (a check in ty_noun_form/6 cost every noun's look-up two inferences, the round trips 0.4 % to 0.6 % more; the facts cost none, and with no cut they gave the plural twice). Only a language whose template has the new row below does it (English): in the others one meaning has several words, and the clause that cuts hid them from the writer (Italian wrote `pericolosità` for `pericolo`). The 32 words of the new row ty_noun_list(english, singular_first, Base) are read as their own noun first: those whose own noun lexicon/known_noun.txt (SemCor) ranks above their stem, or whose stem it does not rank (`means`, `stairs`, `woods`, `troops`). 80 readings changed from a singular to the plural (`She awoke in the arms of her cruel undoer.`, of(pl(arm), ...); `Whisk the eggs.`), and 4 lines of lexicon/logic.txt with them. In all 21 more into the IR, 0 lost, 80 changed; 15 more into Cocolog; 17 of the 21 written back the same, 4 in other words. Wrong among the 21: `True hackers subscribe to a code of ethics and look down upon crackers.` (`look` a noun joined to the code), and `We were really pumped up for the race.` is written back `We were pumped really up for the race.`. Wrong among the 80: `Bread is baked on the premises.` (pl(premise)). The typology floor is 6 147. Cost (the round trips, inferences): English +0.11 % (19 259 872 to 19 281 288), Spanish +0.09 %, Italian +0.10 %, Persian +0.12 %, French +0.07 %, German +0.09 %; the English load no more. Not yet: `all` as a floating quantifier or in a phrase of time (`The reviews were all positive.`, `all day`), a particle after a noun joined to another (`look down upon`), a phrasal verb with no row (`end up`, `pump up`), `out` as an adposition (`out of`). |
| 1.131.0 | 5 869 | 73.4 % | an IR shape with no rule 92, a phrase with a relative clause 27, a predicate with no rule 26, `no` 23, a noun of relation with an adjective 19, an adjunct of `every` 9, a generic object 9, `that` 8, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 1 849 unread sentences, 1 280 have every word in a table, and 713 of those read with one word out; the words most often out were `all` 16, `out` 9, `up` 7, `only` 7, `most` 7, `still` 6, `even` 6, `too` 5, `much` 5. AN ADJECTIVE'S WORD THAT GRADES AN ADJECTIVE: an adverb's word that is an adjective's too grades none (`pretty good` is two adjectives, ty_av_word_ok/2), but the words of the new row ty_adjective_list(english, grading, [only, still]) do: `The building is still unfinished.`, `Her beauty is only skin-deep.`, `Stay a bit longer--the day is still young.` (1.129.0's not-done item); at level 2 lg_grade_adverb/1 takes them too, still(unfinished(the(building))). 4 sentences more. `MOST`, an adverb's row of its own now (ty_adverb(english, most, most)), grades an adjective as any adverb does, adv(most, A) (`A most persuasive speaker.`, `The most common type of bond is the straight or plain vanilla bond.`, `The University suspended the most recalcitrant demonstrators.`): no superlative of its own yet, most(recalcitrant(T)) at level 2. 12 sentences more. `ONLY` BEFORE A NOUN PHRASE: the row ty_predeterminer(english, only, [only]) and only(NP) where a noun phrase stands, any noun phrase (ty_only_np/1), as `all` and `such` stand (`He gave only a crumb of information about his plans.`, `He kept the original copy and gave her only a xerox.`, `Only the crude vital statistics.`); `the only child` stays an adjective. At level 2 only(T) round a constant's term, as all(T) is (`He saw only his mother.` past(see(he, only(of(mother, he))))); before an indefinite noun phrase, whose individual a(T) is named later, none yet (determiner(only)), and a phrase alone none (its facts would say that only those things are so). 7 sentences more, and 2 changed from wrong to right (`Only a little earthy bank separates me from the edge of the ocean.`: `only` was an adverb at the clause's end). The first build cost the English round trips 0.38 % more: each of the three predeterminer clauses walked the rows at each noun phrase, and the grading list was asked of every adverb's word; with an index of the rows' first words ('$ty_pdw'/3, behind the old first check) and the list asked only of an adjective's word, English costs 0.10 % less than 1.130.0. In all 23 more into the IR, 0 lost, 3 changed; 13 more into Cocolog; 18 of the 23 written back the same, 5 in other words (`A new theory is the book's most prominent feature.`). Wrong among the 23: `Only the very rich benefit from this legislation.` (a phrase, `benefit` a noun), `Being unemployed is a most unattractive prospect.` (`being unemployed` a noun before a noun, an older fault), `The most normal person I've ever met.` (`I've` a relative clause of `have`, `met` the main verb), `He caught only a glimpse of the professor's meaning.` (the professor joined to the glimpse). Changed: `Few roses were still blooming.` is a copula with the adjective `blooming` now, as `Few roses were blooming.` was already. The typology floor is 6 171. Cost (the round trips, inferences): English -0.10 % (19 281 288 to 19 262 250), Spanish +0.01 %, Italian +0.01 %, Persian +0.01 %, French +0.03 %, German +0.07 %; the English load no more. Not yet: `only` before an indefinite noun phrase at level 2, a superlative of its own (`the most`, `the biggest`), `even` before a noun phrase and a comparative (`Even atheists`, `even more important`), an adverb that grades an adverb that grades an adjective (`still highly conjectural`), `too` and `much` (`too many`, `very much alive`). |
| 1.132.0 | 5 894 | 73.7 % | an IR shape with no rule 92, a phrase with a relative clause 27, a predicate with no rule 26, `no` 25, a noun of relation with an adjective 19, an adjunct of `every` 9, a generic object 9, `that` 8, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 1 826 unread sentences, 1 261 have every word in a table and 700 of those read with one word out; of the words out, `was` (16) was the copula of a sentence with no subject in 14 sentences of the 1 826, and `of` (19) the first word of 7 and the word after a copula of 7. A COPULA WITH NO SUBJECT: a statement of the third person whose copula has no subject before it, its subject pron(3, sg, zero) as a clause's with none (since 1.86.0), read after the passive with none ('$ty_command' holds z(C), and ty_command_subject/1 asks a copula's third argument): `Was quick to make friends.`, `Was red-faced with anger.`, `Was a big tipper.`; at level 2 said of someone, past(quick(someone, to(make(someone, a(pl(friend)))))). 11 sentences more, and 2 passives with no subject have Cocolog now by their copula's reading (`Was easily confused.` past(easily(confused(someone)))). `OF` FIRST: `of` is an adposition only in an adjective's phrase (since 1.88.0, '$ty_of_ok'); now also where it is the first word of an adposition phrase alone or of a copula's predicate (ty_of_first/3): `Of noble birth.` of(something, noble(birth)), `The ceremony was of short duration.` past(of(the(ceremony), short(duration))). 14 sentences more, 12 of them into Cocolog (`That result is of no consequence.`: `no`). AN INFINITIVE ALONE: phrase(inf(V, O, Js)), read after the adposition phrase alone and only where the first words are the infinitive's mark (`To face a problem squarely.`, `To create a notional world for oneself.`, WordNet's examples of a verb). 4 sentences more, none into Cocolog yet (phrase(inf)). In all 29 more into the IR, 0 lost, 0 changed; 25 more into Cocolog; all 29 written back the same. Wrong among them: none found (`The Shakespearean Shylock is of dubious value in the modern world.` joins `in the modern world` to the value). The typology floor is 6 200. Cost (the round trips, inferences): English +0.01 % (19 262 250 to 19 263 882), the other five +0.01 % or less; the English load no more. Not yet: an infinitive alone at level 2, a copula with no subject before a comparative with `than` (`Is better off than his classmate.`), a command of the copula (`Be prepared for emergencies.`). |
| 1.133.0 | 5 931 | 74.1 % | an IR shape with no rule 92, a phrase with a relative clause 27, a predicate with no rule 26, `no` 25, a noun of relation with an adjective 19, an adjunct of `every` 9, a generic object 9, `that` 8, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 1 797 unread sentences, 40 had a word with a capital right after `The` or `A` (`The Julian calendar.`, `A Pyrrhic victory.`), and the probe read them with the article out: the capital word was the block. A word WordNet writes only with a capital is a ty_capital/3 row since 1.92.0 (lexicon/capital.txt), and one WordNet writes in small letters too has none (`pyrrhic`, `victorian`, `conservative`), so inside a sentence no table had it. A CAPITAL WORD INSIDE A SENTENCE is now a noun's or an adjective's word in small letters, where the words as written read nothing and nor do they with the capital rows kept (ty_surface_small/3, a third chance of ty_read_one/4): `A Pyrrhic victory.`, `A gorgeous Victorian gown.`, `An Englishman would interrupt a war to have his afternoon tea.`, `The economic growth overjoyed the German industry.`. Not a word of capitals alone (`A COD parcel.`), nor a word a name's row has, but after an article and before a noun's or an adjective's word that is no verb's, where no name stands (`The Julian calendar.`; `The John sleeps.`, `The Princess was gorgeously dressed.` and `The Earl of Warwick was the first kingmaker.` stay none: `sleeps` is a verb's word, and `was` and `of` no noun's or adjective's). It reads nothing that read before (no reading changed), and the round trips cost no more inference: it runs only where every other reading failed. The IR has the word in small letters, so 34 of the 38 are written back in small letters only (`A pyrrhic victory.`) and 4 in other words (`Duty has become modern life's moloch.`); the same sentence stays 5 448. In all 38 more into the IR, 0 lost, 0 changed; 37 more into Cocolog. Wrong among the 38, each an older fault the capital word hid: `Flood control in the Missouri basin.` (a command), `Fond hopes of becoming President.` (`becoming` an adjective), `The committal service will be held next Monday.` (`held` an adjective of Monday), `They put on a Christmas spectacular.` (`put` with no object). The typology floor is 6 237. Cost (the round trips, inferences): none in any language; the English load no more. Not yet: the capital written back (the IR keeps no capital), a capital word no table has in small letters (`The Shawnee nation.`, `A Druze is permitted...`), a group of a nationality (`The British like to keep a stiff upper lip.`, `The Japanese were active...`). |
| 1.134.0 | 5 944 | 74.3 % | an IR shape with no rule 92, a phrase with a relative clause 28, a predicate with no rule 27, `no` 25, a noun of relation with an adjective 19, an adjunct of `every` 9, `that` 9, a generic object 9, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 1 759 unread sentences, the 1 195 whose words all have a table were read with one word out at a time, and 667 read so; `but` was the first word out for 9, 6 of them two adjectives joined before a noun (`An intelligent but argumentative child.`), and `don't` for 5, 4 of them a command (`Don't fall down.`, where `Do not fall down.` read). Two adjectives `and` joins were read since 1.61.0, before a noun and in a copula's predicate, and `but` joined clauses alone. BUT JOINS TWO ADJECTIVES OR TWO ADVERBS now, as `and` joins them (ty_coord_adj_slot/3: but([A, B]), two items alone): before a noun, in a copula's predicate (`His shooting was slow but accurate.`; or([A, B]) there too, which has no logic form) and as adverbs (`increased gradually but imperceptibly`), in the six languages, each with its own word (pero, ma, mais, aber, اما). At level 2 each item is a predicate, as `and`'s are; the contrast `but` says is in no fact, so the Cocolog comes back as `An intelligent argumentative child.`. `DON'T` BEGINS A COMMAND (a ty_tense_form/5 row after `do not`'s, so it is read and `Do not` is written: `Don't overload the car.`). In all 16 more into the IR, 0 lost, 1 changed, and the change is right: `Her feelings of affection are dormant but easily awakened.` is two adjectives now, where it was a second clause with a past verb `awakened`; 13 more into Cocolog. Wrong among them, an older fault: `Don't drift from the set course.` (`set` a noun, `course` an adverb). The typology floor is 6 253. Cost (the round trips, inferences): none in any language. Not yet: a copula's command (`Be prepared for emergencies.`, `Don't be greedy with the cookies.`), `never` before a command (`Never fall.`), three adjectives with `but` (`small, black but old`), `not` X `but` Y (`It is not work but worry that kills.`), a joined noun phrase after an adposition at level 2 (44 of the 92 shapes: `The city pulsated with music and excitement.`). |
| 1.135.0 | 5 992 | 74.9 % | an IR shape with no rule 44, a phrase with a relative clause 28, a predicate with no rule 27, `no` 25, a noun of relation with an adjective 19, an adjunct of `every` 9, `that` 9, a generic object 9, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 313 sentences read into the IR with no Cocolog, 92 were an IR shape with no rule, and 44 of those noun phrases joined by `and` where a term stands, 41 after an adposition (`The city pulsated with music and excitement.`, `There is a narrow line between sanity and insanity.`), and 8 joined by `or`. A joined subject or object was a clause of each item since 1.59.0; a joined noun phrase elsewhere had no term. NOUN PHRASES JOINED WHERE A TERM STANDS are now ONE CONSTANT: and(T1, ..., Tn), the group of the items' terms, each made as an argument is, a constant or an indefinite one's individual (lg_arg/5: `The rebels had salted the fields with mines and traps.` says mine(a(pl(mine))), trap(a(pl(trap))) and pluperfect(with(salt(the(pl(rebel)), the(pl(field))), and(a(pl(mine)), a(pl(trap)))))); one constant and not a clause an item, because `between sanity and insanity` is a pair no item is said alone. `or` makes or(T1, ..., Tn) of constants alone, wherever a term stands, a subject too (lg_entity/3: `John or Mary sleeps.` is_sleep(or(john, mary))): an indefinite item would be said to be there, which `or` never says (`Drive a car or bus.` stays none). Both are read back (lg_const_term/1, lg_const_np/4), and every one of the round trips tried comes back as its sentence. A joined subject or object of `and` is a clause of each item still. In all 48 more into Cocolog, 0 lost, 5 changed: 4 better (`He was responsible for the procurement of materials and supplies.` and(of(procurement, a(pl(material))), a(pl(supply))), where supply(he) stood), and 1 worse, an older fault of level 1: `True hackers subscribe to a code of ethics and look down upon crackers.` has a first reading that joins `a code of ethics and look` as two nouns, which level 2 refused before, so the second reading, two clauses, was taken. The IR is the same: 6 257, and the floor 6 253. Cost (the round trips, inferences): none in any language. Not yet: `only` before joined noun phrases (`The room had only a bed and chair.`), `or` of an indefinite item (`Send two dollars or the equivalent in stamps.`), a phrase with a relative clause (28), the 39 relative clauses where a term stands. |
| 1.136.0 | 6 046 | 75.6 % | a predicate with no rule 27, `no` 26, a noun of relation with an adjective 19, an adjunct of `every` 9, `that` 9, a generic object 9, `any` 8, `such` 8, `this` 8, an object of `some` 8. NEXT, MEASURED FIRST: of the 265 sentences read into the IR with no Cocolog, 67 had a noun phrase with a relative clause, 39 of them where a term stands (`The horse that won the race is a good stayer.`, `Our neighbor was very kind about the window our son broke.`) and 28 a noun phrase alone (`Parasitic vines that strangle the trees.`): level 2 had no rule for a relative clause in any place. A NOUN PHRASE WITH A RELATIVE CLAUSE is now its head's entity, and the relative clause's atoms are said of the head's term, its gap that term (lg_rel_atoms/3: the gap the clause's subject, or, where the subject is a constant, its object, an adjunct's or a predicate's noun phrase; a passive one made active first): of a constant they are facts (past(win(the(horse), the(race)))), of an individual its facts (strangle(a(pl(parasitic(vine))), the(pl(tree)))), of a rule's variable its conditions (`Every man who is wise is happy.` happy(X) :- man(X), wise(X)), of a question's its conditions (`Is the man who sleeps happy?` ?- happy(the(man)), is_sleep(the(man))). Each atom has its own tense and adjuncts alone (a constant's travel as '$rel' marks, kept out of the main clause's: past(break(of(son, we), the(window))), once), and a rule's conclusion of no variable is a fact (`Every boy sees the man who sleeps.` is_sleep(the(man))). A gap that is a possessor (`whose`) has none yet. In all 54 more into Cocolog, 0 lost, 1 changed, worse, an older fault of level 1: `When Roger Maris powered four home runs in one game his performance merits awe.` has a first reading with a relative clause of no relative word (`one game his performance merits`), which level 2 refused before. Wrong among the 54, each an older fault of level 1 the relative clause hid, most a relative clause of no relative word read inside a compound noun or a clause: `The fine structure results from slightly different energy levels.`, `The daily body count increased as the war went on.`, `They finally have the wrinkles pretty well ironed out.`, `Diversify your financial portfolio to hedge price risks.`, `The most normal person I've ever met.` (`'ve` the verb have), `It is sure as shooting that they will come.` and `There's slight chance that it will work.` (a `that` clause read as a relative clause), `The president applied a chokehold to labor disputes that inconvenienced the public.` (`labor` a verb), `The constant risk that attends the exchanges of human beings formidably armed.` (`armed` a verb). The IR is the same: 6 257, and the floor 6 253. Cost (the round trips, inferences): none in any language. Not yet: `whose` (`A man whose name is permanently stamped on our maps.`), a relative clause whose own subject is an indefinite noun phrase (5: `He lived on the thin slops that food kitchens provided.`), a relative clause of no relative word told from a compound noun at level 1, and the way back for an individual with two facts or more from its relative clause (`A judge who is broad-minded but even-handed.` comes back as general sentences). |
| 1.137.0 | 6 102 | 76.3 % | `no` 26, a predicate with no rule 26, a noun of relation with an adjective 19, an adjunct of `every` 9, `that` 9, `any` 9, a generic object 9, an object of `some` 9, `this` 8, `such` 8. THE WAY OF WORK CHANGED (the owner, asked why the progress was slow): one release now takes several patterns, grammar words first, and the first measure runs in four processes (`cocolog -s tools/logic/prose.pl -- jobs=4 table=FILE`: 31 s on the four-core box, the same counts and the same text; `table=` writes each sentence's IR and Cocolog, so two releases are compared line by line). FIVE PATTERNS: `THERE` an adverb (`The smart set goes there.` there(go(the(smart(set))))). THE OTHER SUBORDINATORS, though (`although`, `even though`), since, until, while, unless, before and after: sub(K, Main, Clause) as `when` and `if`, at level 2 K(Main, Clause), each clause in its tense and no rule (lg_when/4: `Combustion grew until revolt was unavoidable.` until(past(grow(combustion)), past(unavoidable(revolt)))); read back where the second argument is a tense's atom or no constant's term (`past` is an adjective too, and past(unavoidable(revolt)) read as `past unavoidable revolt`), so before(arrive(he), the(war)) stays the adposition. THE COPULA'S INFINITIVE `to be`, inf(be, Predicate), read only inside an infinitive (ty_infinitive//4; its four rows for the template's check, the positive one read): `Her performance proved to be unsatisfactory.`, at level 2 to(unsatisfactory(of(performance, she))), and an adposition phrase to(in(the(patient), distress)) (an adposition's first argument that is a determiner's term is no atom, lg_in_atom_term/2; a constant's term was too much, as `meet' is an adjective and `to meet in Chicago' was lost). `LESS` grading an adjective, as `most` (`their less wealthy friends`). THE GERUND, ger(V, O, Js): a subject where it begins the sentence (ty_ger_first//0: `Grading papers is a thankless task.`, `Jogging works off my excess energy.`), or a sentence alone (`Editing a prolix manuscript.`), read in a FOURTH CHANCE of ty_read_one/4 only where the words read nothing without one ('$ty_ger'), so `Appalling conditions.` and `Teaching history gave him a special point of view.` keep their readings (a gerund everywhere changed 25 of them); the writer reads its words back with the chance on where the IR holds a gerund. At level 2 a gerund is the constant ing(Atom), its atom said of someone (`Swimming is fun.` fun(ing(swim(someone)))), a gerund alone the progressive of someone's atom. In all 66 more into the IR (a gerund 35, the copula's infinitive 15, a subordinator 13, `there` 2, `less` 1), 0 lost, 1 changed, and the change is right (`His principal opponent unblushingly declared victory before the ballots had been counted.`, before the main clause where `before the ballots` was an adposition phrase); 6 of the 66 are wrong (`Scribbling block.` a gerund where a noun is before a noun; `According to an early tradition became his sworn brother.` and `Darting eyes looking sidelong out of a wizened face.` a gerund at the start of a fragment; `Persuading him was easy going.` a progressive; `She was too disorganized to be an agreeable roommate.` the passive of `disorganiz`; `Long thought to be an impossibly difficult operation.` a command of `long`). 56 more into Cocolog, 0 lost. The floor (typology_coverage/4) 6 318, 6 253 at 1.134.0. The bench's English 19 510 160 inferences, 1.3 % more, no bad answer in the six languages (a language with no gerund row fails the gerund's clause at its first goal: the gerund's own test cost every subject three inferences, and test/typology.pl's Spanish reading passed its 20 000). NOT DONE: `even though` is read as the adverb `even` and `though`; someone in a subordinate clause is written `Someone` (`when` too: the small word does not read back to the same items); `it` of the weather refers back to a noun (`unless it rains`); `too` with an adjective and an infinitive (`She was too tired to be a good host.` is the passive of `tire`); the lemma of an unknown verb's participle (`disorganized`); `neither ... nor`, `none of`, `others`, `another`, the copula's command (`Be prepared.`); of the 1 677 not read, 50 hold `than`, 40 `very`, 32 `so`, 21 `too`. |
| 1.138.0 | 6 162 | 77.0 % | `no` 26, a predicate with no rule 26, a noun of relation with an adjective 19, `that` 10, `any` 10, an object of `some` 9, a generic object 9, an adjunct of `every` 9, `this` 8, `such` 8. NEXT, MEASURED FIRST (a new probe: each of the 1 677 unread sentences read again with one word out at a time, in four processes): 837 read with a word out; `the` and `a` most (61 and 41), and most of those a command whose verb is a noun's word too (`Tar the roads.`, `Button the dress.`: 39 sentences begin with a verb of lexicon/every_verb.txt the import leaves out, as a known noun takes no rare sense), and 86 unread sentences had an adposition before a word in -ing, most of them a gerund (`Stretch the soup by adding some more cream.`, `Incapable of carrying a tune.`). THREE PATTERNS: THE GERUND IN MORE PLACES, each in the gerund's chance alone (1.137.0's fourth chance): where an adposition's noun phrase stands (ty_np_phrase//3: `He was fined for littering.`), taking its own words first (ty_ger_long//4: of its readings the one that leaves the fewest words, so `for getting into trouble` is the gerund's adposition phrase; first, the clause took `into trouble`); after `of` as a possessor (`The job of repairing the engine took several hours.`); and as the object of a verb of a new template list, ty_verb_list(english, gerund, [...]) (`He hated painting the ceiling.`, `She could not forbear weeping.`; of every verb, `He wrote a note expressing his regret.` read two objects and `Stone containing many embedded fossils.` a command), whose own adjuncts follow it (`He learned drawing from his father.`). At level 2 each is 1.137.0's constant ing(Atom). ADPOSITIONS OF SEVERAL WORDS, `because of`, `according to`, `in front of` (`He left because of the rain.` past(because_of(leave(he), the(rain)))), and `LIKE` as an adposition (`He dropped the topic like a hot potato.`), read after the verb `like` (`They like music.` stays the verb); it also corrected 3 old readings that took `like` for an adjective (`His temper sparked like damp firewood.`). AN ADJECTIVE `TOO` GRADES TAKES AN INFINITIVE, as the infinitive list's adjectives do (ty_adjective_inf/2: `Too heartsick to fight back.`, `The dog is too old to run.`, where `to run` was an adposition phrase of the noun `run`): at level 2 the adverb round the adjective's predicate of two, too(old(the(dog), to(run(the(dog))))), and back (lg_ir_adjunct/3). In all 66 more into the IR (a gerund 48: 34 after an adposition, 8 after `of`, 6 an object; an adposition of several words 7; `like` 7; `too` 4), 1 lost, which was wrong (`Darting eyes looking sidelong out of a wizened face.`, a gerund of `dart`), 6 changed: 4 right (`She was too disorganized to be an agreeable roommate.` the copula where it was the passive of `disorganiz`; three of `like`), 1 the same (`pretend fish` mass where it was a plural) and 1 worse (`Years that seemed telescoped like time in a dream.`, which lost its Cocolog); 62 more into Cocolog, 2 lost. 11 of the 66 are wrong or partly wrong (`Unwholesome habits like smoking.` and `Hygienic habits like using disposable tissues.` the verb `like`; `Found a hopeful way of attacking the problem.` and `Saw the moon like a shiny dime on a deep blue velvet carpet.` a command; `Stinting in bestowing gifts.` the verb `gift`; `It promises to open new avenues to understanding.` `open` an adjective; `talking tactlessly` and `when people were watching` a noun; `the advancing troops` a singular noun `troops`; a relative clause and a joined noun phrase read wrong in two). The floor 6 382. The bench's English 19 539 920 inferences, 0.15 % more, no bad answer in the six languages. A TRIED PATTERN TAKEN OUT: `as` as an adverb before an adjective (`as big as the cat`) read 2 more and made wrong readings wherever an adverb may stand (`As they say in the trade.`, `Behavior that branded him as common.`) and changed 2 old ones: `as ADJ as` wants a rule of its own. NOT DONE: a copula's `like` comes back as the verb (`The dog was like a cat.` past(like(the(dog), a(cat))) is `The dog liked a cat.`): level 2 has one form for both; the commands of a verb the import leaves out (`Tar the roads.`, 39 sentences), which needs a chance of its own beside the verb tables; `the very N` (7: `The very picture of a modern general.`); an adverb before a graded adjective (`still very happy`, `much larger than`); `no longer` and WordNet's other adverbs of several words (142 unread sentences hold one, many of them no adverb there); a gerund after `while` (`He died while undergoing surgery.`). |
| 1.139.0 | 6 220 | 77.8 % | a noun of relation with an adjective 19, a predicate with no rule 13 (and 7 a relative clause, 7 an adjective), an object infinitive 10, a generic object 9, `such` 8, `every` as a possessor 7, `no` 7 (a noun phrase alone, `there is no`, a copula's noun phrase), an IR shape with no rule 6, a generic relative clause 6, a quantified noun phrase beside another or inside a joined term 6. NEXT, MEASURED FIRST: of the 226 sentences read into the IR with no Cocolog at 1.138.0, the first reasons of level 2 were `no` 26, a noun of relation with an adjective 19, `that` 10, `any` 10, an object of `some` 9, an adjunct of `every` 9 and `this` 8, so this step is level 2 alone. FIVE PATTERNS: `THIS` AND `THAT` ALONE are constants, as a noun phrase of theirs is (lg_entity/3: `That's cool.` cool(that), `This may land you in jail.` may(in(land(this, you), jail))), and back (lg_const_np/4). `NO` is `every` and the clause denied (`No significant difference was found.` is_not(past(found(X))) :- difference(X), significant(X); `No one can live forever.` is_not(can(forever(live(_)))), a fact of a variable), and `ANY` is `every`. A NOUN PHRASE OF `EVERY`, `NO` OR `ANY` THAT IS NO SUBJECT, a constant's object, an adposition's or an adjunct's, travels as a mark beside the atoms, '$q'(Q, Var, Conds), and the statement is a rule over its variable (lg_q_rule/3): `He explored every nook.` past(explore(he, X)) :- nook(X); of `no` the atom denied, `We have no bananas.` is_not(have(we, X)) :- banana(X), `You are in no danger.`; of `any` the atom as it is, denied or not (`He recommended her without any reservations.`); `not every` (`He did not read every book.`) is refused, not read as `every not`. AN INDIVIDUAL BESIDE THE RULE is a constant whose facts come first (`He hadn't had any love in months.` month(a(pl(month))) and is_not(pluperfect(in(have(he, X), a(pl(month))))) :- love(X)), and a subject of `some` takes the rule too (`Someone felt panicked before every exam.`). `SOME` BEFORE A NOUN THAT IS NO SUBJECT is its first modifier, as a number is (lg_back_det/1: `He had made some money on the side.` pluperfect(on(make(he, a(some(money))), the(side))), money(...) and some(...)); a subject's stays no modifier. Back, a denied rule says its variable by `no` (`We have no banana.`, and `Every dog does not bark.` comes back as `No dog barks.`, one Cocolog), a denied fact of a variable by `nobody` or `nothing`, a rule whose variable is no subject by `every` and its adjectives, and a rule beside individuals names them (lg_rule_ir_inds/5). In all 58 more into Cocolog, 0 lost, 0 changed; the IR is the same (6 388). 8 of the 58 are wrong or partly wrong: `Years that seemed telescoped like time in a dream.` (`that` the relative pronoun, read as a constant at level 1); `Riled no end by his lies.` and `Objections were voiced on every hand.` (idioms, said literally); `Had no inconsiderable influence.` (said literally, not as `considerable`); `He explored every nook and cranny of science.` (the IR joins `nook` with `cranny of science`); `Without bankable stars the film script aroused no interest.` (the stars an individual, as any indefinite noun phrase after `without` is); `This should cover everyone in the group.` (`in the group` the clause's adjunct); `There was plenty of food for everyone.` (a variable inside a constant). The floor 6 382, and the bench's English 19 539 920 inferences, the same: level 2 is not in them. NOT DONE: a copula's noun phrase of `no` (`The contest was no world-shaking affair.`); `there is no` (`There was no meeting of minds.`); a quantified noun phrase that is a possessor (`the production of all documents`: a group, not each document), beside another or inside a joined term; a generic subject with a quantified object (`Every child needs a role model.`, `Some dogs chase every cat.`); the modal `may` written `May` (the month's capital row); a 1-place verb that is an adjective's word too comes back as the adjective after an adverb (`Nobody can be forever live.`). |
| 1.140.0 | 6 287 | 78.6 % | a noun of relation with an adjective 19, a predicate with no rule 14, an object infinitive 10, a generic object 9, `such` 8, `no` 7, `every` as a possessor 7, a quantified noun phrase beside another 6, a generic relative clause 6, a complement 6. NEXT, MEASURED FIRST: of the 1 612 unread sentences, 794 read with one word out (1.138.0's probe, its sentences still unread); `the` 57 and `a` 38 most, and most of those a command whose first word is a verb the import leaves out (`Tar the roads.`); `all` 20, and 18 unread sentences hold a noun phrase of time after the clause (`all day`, `every year`). At level 2 the first reasons were a noun of relation with an adjective 19 and a predicate with no rule 13, of it a definite noun phrase 8 and a noun phrase with a relative clause 7. FOUR PATTERNS: A COMMAND OF A VERB NO ROW HAS, in a fifth chance of the reader, where nothing else reads: the first word a verb of the new template list ty_verb_list(english, command, every_verb), WordNet's, that no row has -- the import takes no rare verb sense of a known noun -- its base a row of the present's plural for that read alone (ty_cmd_rows/3); the writer writes such an IR the same way, and level 2 asks typology_command_verb/2 of a predicate of two (`Tar the roads.` imperative(tar(you, the(pl(road)))), and back); a word with an adverb's row is none (`Even firing at close range he missed.`, `Out to win every event.` read as commands of `even` and `out` in the first cut), nor a noun of a person or an animal (`Cat the sleeps.` must not read; `Dike the land to protect it from water.` went with it). A NOUN PHRASE OF TIME AS AN ADJUNCT, time(NP), in a sixth chance: a noun of the new list ty_noun_list(english, time, [day, week, year, ...]) with `all`, `every`, `each`, `this`, `that`, or `last`/`next` (`He painted all day in the garden.`, `She topped her class every year.`); in every pass, the first cut, it took the object of `He loves every day.`. At level 2 at_time(Atom, Term): `all` before the singular the whole of it, all(day); `every` and `each` a rule over its variable (1.139.0's mark); `this`, `last` a constant, and back (lg_adjunct_name/1, lg_const_np/4's all(T)). A COPULA'S DEFINITE NOUN PHRASE is the same thing as the subject, same(Subject, Term) (`Leather is the latest vogue.`, `That was not the case.` is_not(past(same(that, the(case))))), and back; a complement that is one keeps its term (lg_def_pred/1: `He found the dog the best friend.`). A COPULA'S NOUN PHRASE WITH A RELATIVE CLAUSE is the noun phrase's atoms and the clause's, said of the subject, a definite head's of the head (`He is a man who enjoys his comfort.` man(he), enjoy(he, of(comfort, he)); `An integer is a number that is not a fraction.` number(X) :- integer(X), is_not(fraction(X)) :- integer(X); `Wheat is the stuff they use to make bread.`). A command in a general sentence is asked (`It is asked that tar holds for you and ...`), where it was `in the past`. In all 53 more into the IR (a command of a verb no row has 40, a noun phrase of time 13), 0 lost, 0 changed; 67 more into Cocolog (the 53, and 14 copulas), 0 lost, 1 changed (`The McGuffin was a key element of Alfred Hitchcock's films.`, wrong before and after). 5 of the 67 are wrong or partly wrong: `It is high time you went to work.` (an idiom); `He was the hero according to his own relation.` (`according to` an adjective's phrase at level 1); `It was stuff I had heard before.` (the gap read in `before`); `The point of departure ... must be the function it carries out.` (partly); `We'll adjourn here for lunch and discuss the remaining issues this afternoon.` (the second verb in the present). The floor 6 435. The bench's English 19 657 896 inferences, 0.60 % more, the other languages 0.1 % more, no bad answer. NOT DONE: a noun of relation with an adjective (`the main source of`), which wants a form of its own; a noun phrase of time before the subject or in a copula's clause (`The Japanese were active last week on the diplomatic front.`); `once every month`; the modal `may` written `May`; `Deck the halls with holly.` written back as `Holly`. |
| 1.141.0 | 6 316 | 78.95 % | a predicate with no rule 14 (7 of them adjectives joined by `or`), an object infinitive 10, a generic object 9, `every` as a possessor 8, `no` 7, a quantified object beside another 6, a generic relative clause 6, `some` 5, an infinitive alone 5, a passive whose agent is unsaid 5, `such` 4 (a copula's), `because` 3. MEASURED FIRST: at level 2 the first reasons of the 154 sentences read into the IR with no Cocolog were a noun of relation with an adjective 19 (`the main source of`), a predicate with no rule 14, `such` 8 and `as` 5. FOUR PATTERNS: A NOUN OF RELATION WITH ADJECTIVES is named by their words and its own, joined by `_` (lg_relation_name/3: `Her constant complaints were the main source of his frustration.` past(main_source(of(pl(constant(complaint)), she), of(frustration, he)))); an adjective's word, or a grading adverb and its adjective (`the most common type of`), never a number word (`one hell of a jumper` has no form); the way back takes the name apart at its underscores and asks each word's class (lg_relation_ir/6), only where no other shape of a predicate of two took it. `AS` joining two clauses is_as(A, B), as `when` in a tense. A COMPLEMENT OF ADJECTIVES JOINED is and(F1, ..., Fn) (`His arguments seemed shallow and tedious.`, `The girl felt motherly and useful.`), and back. `SUCH` BEFORE AN INDEFINITE NOUN PHRASE is its first modifier, a(such(situation)), and no atom of its own (the first cut said such(a(such(situation)))); as a copula's noun phrase it has no form (`He is such a baby.`). In all 0 more into the IR, 29 more into Cocolog (a relation 17, `as` 4, a complement joined 4, `such` 4), 0 lost, 2 changed (`They painted it a light shade of bluish green.` and `He was rightly considered the greatest singer of his time.`, now a relation's, better). 4 of the 31 are wrong or partly wrong: `A new theory is the most prominent feature of the book.` (a rule over every new theory); `Cats were his greatest antipathy.` (an individual where the kind is meant); `Graduates well equipped to handle such problems.` (the participle read as a past at level 1); `Felt elated and excited.` (no way back). The floor 6 435 and the bench's English 19 657 896 inferences, the same: level 2 is not in them. NOT DONE: a plural relation back (`his frustration's main sources`); `some` as a fact of its individual (some(a(some(money)))); `such` as a copula's noun phrase; `because` at level 2. |
| 1.142.0 | 6 408 | 80.1 % | a predicate with no rule 14 (9 of an adjective, 5 of a noun phrase), an object infinitive 10, a generic object 9, `every` as a possessor 8, `no` 8, a quantified object beside another 6, a generic relative clause 6, an infinitive alone 5, a passive whose agent is unsaid 5, `some` 5, `because` 4, `such` 4. MEASURED FIRST: of the 1 559 unread sentences, 38 hold a form of `do`, which had no verb row (`He did the work.` read nothing), 12 begin with `let`, and the words the coverage names unknown begin with the quantifier pronouns (`something` 9, `everything` 5), which have rows: the sentences fail on what follows them (`everything that comes`). FOUR PATTERNS, level 1 alone: `DO` AS A MAIN VERB, an irregular row of templates/english.pl, with an object always: templates/roles.pl's new animacy `some`, ty_role_animacy(do, o, some), so `Yes, he does.` stays an answer and `He does.` is no clause, none in the passive (`This work was done rather sloppily.`), and `do` is one of the verbs of two objects (`He did me a good turn.`). Refused only at the clause's end, the English bench cost 9.8 % more inferences, every negative clause reading `does` as the main verb first: it is refused where the verb is read, and before `not` (ty_object_needed/5). A question of it has no adverb whose word begins a verb's form (`What did the boy see?`, `see` an adverb's row of SemCor's). An indirect object is no bare mass noun with adjectives either (`He did complicated pen-and-ink drawings.`). AN OBJECT'S INFINITIVE WITH NO `TO` after a verb of the new list ty_verb_list(english, object_bare, [let, help, make]): the IR an object's infinitive's, read with the mark put before the words and written with it taken off (ty_bare_infinitive//4); after `make` the object is a known one, ty_verb_list(english, object_bare_known, [make]) (`The goalie made a brilliant save.` and `made a copy of the designer dress` are no infinitives, `Angular momentum makes the world go round.` is). A QUANTIFIER PRONOUN AS A RELATIVE CLAUSE'S HEAD, of `some`, `every`, `no` or `any` (`He saw everything that moved.`, `anyone who sees the parched fields`), only where the text holds such a pronoun; `this` and `that` alone are none (`Puzzled that she left.`); level 2 makes the rule it makes of a noun's. A BARE NOUN WHOSE WORD IS AN ADJECTIVE'S TOO with no modifier (`The widow wore black.`, `Iron is absolutely necessary.`, `Lead, iron, copper, tin, and zinc are base metals.`), in a seventh chance of its own: in the first chance it took `smoking` and `French`, which the gerund's chance and the capitals' read (16 changed); there a noun whose word is a subordinator's is none, nor one whose word is an adverb's outside an adposition phrase (`He fell short of our expectations.`; `toward home`, `at home` are), nor a copula's noun phrase, nor a copula's subject where the predicate's adjective is a noun's word too (`Red is color.`: a program's color(red) is said `Red is a color.` now, test/explain.pl's `facts the translator says`). In all 97 more into the IR, 0 lost, 2 changed (`She made the boy brush his teeth every night.` and `The antihistamine made her feel more comfortable.`, now an infinitive's, better); 92 more into Cocolog, 0 lost, 2 changed. 9 of the 97 are wrong or partly wrong: `Experienced travellers travel light.`, `She was talking uphill.` and `The main body of the sound ran parallel to the coast.` (an adverb's word no row has as one, read as an object), `Stars shining faintly through the overcast.` (star a verb), `Felt tongue-tied with embarrassment.`, `Rapid momentaneous association of things that meet and pass.` and `The propensity of disease to spread.` (a verb read as a bare noun); partly, `He hired someone to do the plowing for him.` (the infinitive's subject he) and `Yin and yang together produce everything that comes into existence.` (`into existence` the main clause's). The floor 6 530. The bench: English 19 827 984 inferences, 0.86 % more (the pronoun head 0.38 %, the writer's try of the seventh chance's flag 0.19 %, `do` 0.12 %), Spanish the same, the other four 0.4 % to 0.9 % fewer, no bad answer; test/typology.pl's Spanish reading 20 051 inferences, its ceiling raised from 20 000 to 20 500. NOT DONE: a quantifier pronoun with an adjective after it (`Something demonic in him.`), an infinitive (`no one to carry on his name`) or a possessive (`Excuse someone's behavior.`); `make` with an indefinite object and its infinitive; `do well` with no object (`He did well.`); the rule of a quantifier pronoun under an adjective's phrase said back as a general sentence. |
| 1.143.0 | 6 466 | 80.8 % | a predicate with no rule 17 (7 of adjectives joined by `or`, 5 of a noun phrase of `no`, `any` or `some`, 2 of a noun phrase with an infinitive), an object infinitive 10, a generic object 9, a generic relative clause 6, `every` as a possessor 6, a quantified object beside another 6, `no` 6, a passive whose agent is unsaid 5, `some` 5, `because` 3, `such` 3, `only` 3. MEASURED FIRST: of the 1 462 unread sentences, 735 read with one word out (1.138.0's probe): `the` 46 and `a` 30 most, and of those many a copula's noun phrase with an adposition phrase after it, which no rule read (`He was a hero in the war.` read nothing; `a hero in the war` alone was a noun phrase), and a verb's form in -ing after an article that no noun's row has (`The harvesting was complete.`); a particle 39 (`out`, `up`, `off`, `down`), some of them a particle verb's passive. FOUR PATTERNS: A COPULA'S NOUN PHRASE WITH AN ADPOSITION PHRASE AFTER IT, np_pp(NP, pp(Prep, X)) or np_pp(NP, inf(...)), the tail a role's (ty_np_tail_slot/4, ty_pp_tail//3), a copula kind of its own read last and only in a text with an adposition's word (`He is a man with a hat.`, `It was a leviathan among redwoods.`); a bare noun is no such head (`elastic enough to allow`, `bent double with pain`, `worth good money`), nor a plural with no article whose first adjective is a verb's form in -ing (`Carpenter bees are boring holes into the wall.` stays a progressive); at level 2 the noun phrase's atoms and the adposition's are each said of the subject (`He was a hero in the war.` past(hero(he)), past(in(he, the(war))); a definite one the same thing, `It was the wrong moment for a joke.`), an individual's atom first so that the way back says its facts with it. A GERUND NOUN, a verb's form in -ing after an article or a possessive (an adjective's word between them or not) that no noun's row has, in an eighth chance of its own: a noun of its own word for the read alone (ty_ingn_rows/3, `The officiating was excellent.`, `He gave the brat a good spanking.`, `the hanging of the portrait`); such a noun takes no adjective after it (`the spawning instinct in salmon` is no noun `spawning` with the adjective `instinct`); the writer writes it the same way and level 2 asks typology_ing_noun/2, and back. A PARTICLE VERB'S PASSIVE: a phrasal row of an object has none in the passive (`The supernatant fat was skimmed off.` clause(skim_off, pass(past), ...); `He was called on for an aliyah.`). `AN` BEFORE `HONOR` (`An honorable man.`). In all 62 more into the IR, 0 lost, 1 changed (`He was the hero according to his own relation.`, now a copula's noun phrase with a phrase of `according to`, past(according_to(he, ...)), partly wrong: the adjective `according` was worse); 58 more into Cocolog, 0 lost, 1 changed. 6 of the 62 are wrong or partly wrong: `The vibrating piano strings.` (`strings` a verb after a gerund noun), `The synchronized flapping of a bird's wings.` (the possessor `a bird` read inside `of`), `The fashioning of pots and pans.` (`and` joining `the fashioning of pots` and `pans`), `Many employees were discharged in a general housecleaning by the new owners.` (the agent read as the housecleaning's), `It is a crime to commit suicide.` (the infinitive the noun's, no Cocolog) and `He was the hero according to his own relation.`. The floor 6 592. The bench: English 19 839 072 inferences, 0.06 % more (the passive's test of a phrasal row and the row of `honor`), Spanish 0.02 % more, the other four the same, no bad answer; test/typology.pl's Spanish reading 20 079 inferences (1.142.0: 20 051). NOT DONE: a particle after its object (`They moved the meeting date up.`, `work itself out`); a verb and a particle no row has (`He emptied out a shoeful of water.`); an adverb inside a particle verb's words (`It was elaborately spelled out.`); a gerund noun before a word that is a verb's form too (`The vibrating piano strings.`); `rather than` (11 unread sentences). |
| 1.144.0 | 6 496 | 81.2 % | an object infinitive 10, a predicate with no rule 17 (9 of an adjective, 5 of a noun phrase, 3 of a noun phrase with an adposition phrase), a generic object 9, `every` as a possessor 8, `no` 8, a generic relative clause 7, a quantified object beside another 6, an infinitive alone 5, a passive whose agent is unsaid 5, `some` 5, `because` 4, `such` 4, `or` 3, a clause as an object 7 (its subject no constant 3, several atoms 2, an object that is no constant 2). MEASURED FIRST: of the 1 400 unread sentences, 89 hold `that`, and of these many a verb whose object is a clause (`He claims that the present administration is corrupt.` read nothing: no row named such a verb); and a copula's noun phrase after an adverb read nothing (`He's usually a late riser.`, `The holding company was just a blind.`), as the copula's adverb was read only before an adjective or an adposition phrase. THREE PATTERNS: AN ADVERB BEFORE A COPULA'S NOUN PHRASE, adv(M, NP), a copula kind of its own read last (ty_copula_kind/3, ty_predicate_in//3: NP a noun phrase, an of(...) or an np_pp(...)): an adverb's word that is no adposition's (`She's quite a girl.`, `This storm is certainly a change for the worse.`), never before a noun of time (`late the morning of the blizzard`), and no linking verb's complement (`He goes south every winter.` keeps its adverb); at level 2 the adverb goes round each of the noun phrase's atoms but the adposition's (`He's usually a late riser.` usually(riser(he)), usually(late(he))), and back (lg_ir_adjunct/3). `ALL OVER`, an adposition of two words (`Slosh paint all over the walls.`). A CLAUSE AS A VERB'S OBJECT, that(C), after a verb of the new list ty_verb_list(english, clause, vthat), lexicon/vthat.txt, 467 verbs of WordNet 3.1's frame 26 (`Somebody ----s that CLAUSE`), and `insist` and `mean`: with the mark of the new row ty_clause_mark(english, [that]), or with none before a subject pronoun (`He knew he was right.`; `Recall the defective auto tires.` stays a plain object); the clause ends at the words' end or at a comma, so an adjunct after it is the main clause's (`In your heart you know it is true.`); a verb with a complement's row takes it too (`think`); at level 2 the clause's one atom is a term, its tense a function round it (`His cheerful whistling indicated that he enjoyed his work.` past(indicate(of(cheerful(whistling), he), that(past(enjoy(he, of(work, he))))))), and back: cocolog_read reads that(X) as a clause where X is shaped as an atom (lg_that_shaped/1). In all 41 more into the IR (a clause as an object 23, an adverb before a noun phrase 14, `all over` 4), 0 lost, 0 changed; 30 more into Cocolog (13, 13 and 4), 0 lost, 0 changed. 7 of the 41 are wrong or partly wrong: `They believe that the books of Scripture were written under divine guidance.`, `He flipped when he heard that he was accepted into Princeton University.` and `Stabilization means that the product can be handled under atmospheric conditions.` (a passive inside the clause read as an adjective); `Motorized scooters are now the rage.` (a rule over every motorized scooter); `They hoped it would act as a spiritual dynamic on all churches.` (`spiritual` a noun, `dynamic` its adjective); `For years tobacco companies have contended that tobacco is nonaddictive.` and `Let it be no detraction from his merits to say he is plainspoken.` (the main clause garbled). The floor 6 632. The bench: English 19 853 808 inferences, 0.07 % more (the clause object's try after a verb of the list), Spanish 34 554 318, 0.07 % more, the other four about 0.05 % more, no bad answer; test/typology.pl's Spanish reading 20 137 inferences (1.143.0: 20 079). NOT DONE: a noun with a clause after it (`the illusion that`); `so ADJ that`; `It is ADJ that` with the clause as its true subject; a floating `all` (`They all came.`); a particle after its object; `rather than`; `much` before a comparative; `one of the N`. |
| 1.145.0 | 6 533 | 81.7 % | an object infinitive 10, a predicate with no rule 18 (9 of an adjective, 5 of a noun phrase, 4 of a noun phrase with an adposition phrase), a generic object 9, `every` as a possessor 8, `no` 8, a generic relative clause 7, a quantified object beside another 6, an infinitive alone 5, a passive whose agent is unsaid 5, `some` 5, `because` 4, `such` 4, a part of `none` or `any` 3, `only` 3. MEASURED FIRST: of the 1 359 unread sentences, 705 read with one word out (1.138.0's probe): `the` 41, `a` 24, `of` 23 and `to` 21 most, then a particle (`out` 18, `up` 12, `off` 5, `down` 4), `all` 13, `as` 11, `much` 9, `even` 8 and `very` 7. A particle verb read nothing after an adverb (`He suddenly gave up.`), and no partitive read at all (`One of the boys came.`: 26 unread sentences). SEVEN PATTERNS: AN ADVERB BEFORE A PHRASAL VERB: the adverb's verb group may be a phrasal verb's (ty_vg_adverb/10), as the plain verb group is (`It suddenly spewed out a thick green concoction.`, `It was elaborately spelled out.`), written with the adverb after the verb (`He gave up suddenly.`). A FLOATING `ALL`, in a ninth chance of the reader (ty_float_chance/5, the template's new row ty_floating(english, all)): where the words read nothing else, `all` after the first word is put before the words, and the reading is kept only where the subject is all(NP) and NP is the words before `all`, or those less the copula's or an auxiliary's words (`The reviews were all positive.` copula(past, pos, all(np(review, pl, def, [])), adj([positive])), written `All the reviews were positive.`; `The various reports all agreed.`); a pronoun subject has none yet (`We all help.`). `AS TO` an adposition and `SO AS TO` a purpose's mark. AN EQUATIVE, the new row ty_equative(english, [as], as): ap(adv(as, A), pp(as, NP)) (`Her face was as hard as stone.`), at level 2 a predicate of two named by its adverb and its adjective (`He is as tall as his father.` as_tall(he, of(father, he))), and back. `VERY` AN ADJECTIVE right before its noun (`She's the very image of her mother.`, `the very stuff of narrative`), the new kind ty_adjective_list(english, last, [very]): a reading with it before another adjective is refused (`a very good man` stays [adv(very, good)]); asked at each adjective read, the check cost Spanish's and Italian's round trips 1.15 % more inferences, so it is asked of the reading where the words hold such a word (ty_adj_last_fits/3). A PART OF A NOUN PHRASE, part(Q, NP), the new row ty_partitive(L, Q, Words, Number) of twelve English quantities (one, each, much, none, some, most, all, any, many, several, few, both) before `of` and a definite noun phrase, a possessed one or a pronoun (`One of the excused jurors planned to write a book.`, `Each of them had their own anticipations.`, `Most of our knowledge is secondhand.`), its number the row's or the noun phrase's; at level 2 the constant Q_of(T) round the noun phrase's term (`One of the boys came.` past(come(one_of(the(pl(boy)))))), a part of all all(T), of `none` and `any` no form yet, and back. `RATHER THAN` between two adjectives, the conjunction kind rather (ty_conjunction(english, rather, [rather, than])), rather([A, B]), at level 2 A said and B denied (`Totem poles are modern rather than prehistoric.` modern(X) and is_not(prehistoric(X)) of every totem pole), a denied atom in a tense its negation outside the tense (lg_tensed/3). In all 41 more into the IR (a part 15, an adverb before a phrasal verb 7, `very` 6, a floating `all` 5, `rather than` 3, `as to` and `so as to` 3, an equative 2), 0 lost, 0 changed; 37 more into Cocolog, 0 lost, 0 changed. 4 of the 41 are wrong or partly wrong: `The girls were well turned out and smart.` (`smart` a verb), `Doubt was expressed as to the good faith of the immigrants.` (a passive read as an adjective), `He asked if they could spare one of their horses to speed his journey.` (`if` a condition where it asks) and `Cross members should be all steel.` (`cross` the adjective). The floor 6 672. The bench: English 19 924 650 inferences, 0.36 % more (a part asked at each noun phrase read 0.15 %, the kind rather 0.08 %, the rows of `as to`, `so as to` and the floating `all` 0.06 %, the check of `very` 0.02 %), the other five 0.07 % to 0.15 % more, no bad answer; test/typology.pl's Spanish reading 20 163 inferences (1.144.0: 20 137). NOT DONE: a floating `all` after a pronoun (`We all help.`); `rather than` between noun phrases or adposition phrases (`by a tribal Jirga rather than by laws`); `much` or `too` before a comparative or a quantity (`much larger`, `too many rehearsals`); `more than` before a noun phrase or a number (`more than half my time`); a part of an indefinite noun phrase (`one of a smaller size`); a noun with a clause after it (`the illusion that`); a particle after its object. |
| 1.146.0 | 6 572 | 82.2 % | an object infinitive 10, a generic object 10, `every` as a possessor 9, a predicate with no rule 11 (5 of a noun phrase, 4 of a noun phrase with an adposition phrase, 2 of an adjective), `no` 8, a generic relative clause 7, a quantified object beside another 6, `such` 6, a command under a subordinate clause 5, an infinitive alone 5, a passive whose agent is unsaid 5, `some` 5, `only` 5, `because` 4, `or` 4. MEASURED FIRST: of the 1 318 unread sentences, 687 read with one word out (1.138.0's probe): `the` 37, `a` 24, `of` 22, `to` 19, `in` 18, `out` 15, `and` 13, `not` 11, then `even` 8, `much` 8, `too` 7 and `no` 7; `no longer` stood in 9 unread sentences, `a few` in 10, `please` in 5, and a command was no subordinate clause's main clause (`Close the door if it rains.` read nothing). EIGHT PATTERNS: `SO` AND `SO THAT` subordinators (`Pound the cows so they don't stray.`), at level 2 joining two clauses as `before` does, so(A, B). A COMMAND AS A SUBORDINATE CLAUSE'S MAIN CLAUSE, after the statement is tried, and after the subordinate clause only past a comma (`If you are cold, turn up the heat.`; `As he called the role he put a check mark.` stays a statement); at level 2 `if` and `when` under a command have no form yet. `THOSE WHO`, the quantifier pronoun qp(those, person), plural, only as a relative clause's head and with `all` before it (`He forgave all those who had harmed him.`), at level 2 everyone the relative clause says, a rule. ADJECTIVES JOINED BY `OR` at level 2, one predicate named by their words and `_or_` (`His hair was red or brown.` past(red_or_brown(of(hair, he)))), and back (7 sentences read already into Cocolog). `A FEW`, `TOO MANY`, `TOO MUCH`, `SO MANY` AND `SO MUCH`, articles of two words (ty_article(english, a_few, any, pl, 'a few')) as Spanish's `todos los` is, at level 2 a count's modifier as `many` is. A POSSESSED HEAD WITH A POSSESSOR OF ITS OWN: where the possessed keeps its article (`of`), it may be a possessor's phrase of `'s` (ty_poss_head_gen/3: `The world's heritage of knowledge.` of(np(knowledge, ...), of(np(world, ...), np(heritage, ...)))), at level 2 the inner term inside the outer one (of(of(heritage, the(world)), knowledge)), and back. AN ADVERB OF TWO WORDS, a ty_adverb/3 row whose word has a space (`no longer`), one token where its words stand together (ty_avjoin/3, after the short forms), written at the clause's end (`He could contain his hostility no longer.`). AN ADVERB BEFORE A COMMAND, or after it and a comma (`please`, a new adverb's row: `Refill my glass, please.`, `Please read the passage aloud.`), the command's last adjunct, written at its end. In all 42 more into the IR (so and so that 7, a possessor in a possessed head 7, a command under a subordinate clause 6, those who 5, `no longer` 5, `a few` 4, `too many` and the others 4, `please` 4), 0 lost, 1 changed (`Clear the water before it can be drunk.`, now a command under `before`, better); 39 more into Cocolog (32 of the 42 and 7 of `or`), 0 lost, 1 changed. 6 of the 42 are wrong or partly wrong: `Everyone expected him to win so his loss was a shock.` (`to win` an adposition phrase), `She had a little money left over so she went to a movie.` (`little` a noun), `Put her sewing aside when he entered.` (a command where the subject is unsaid), `Senior professors' wives no longer make afternoon calls on newcomers.` (an object complement), `So little republican and so much aristocratic sentiment.` (`republican` a noun) and `Predigested foods are a boon for those who are ill or have impaired digestion.` (`or` joining the clauses). The floor 6 711. The bench: English 20 051 586 inferences, 0.64 % more (the rows of two words, asked by their definiteness written and by their word read: asked of every row, each phrase written with no article tried them all, 2 % more), French 0.37 % more, Spanish 3.7 % and Italian 2.8 % fewer (the same rows of `todos los` and `tutti i`, no longer tried at every phrase), Persian 0.17 % and German 0.12 % fewer (the drop construction a table made at load, ty_possessive/4 asked at each possessed: Persian 0.36 % more), no bad answer; test/typology.pl's Spanish reading 20 193 inferences (1.145.0: 20 163). NOT DONE: `if` and `when` under a command at level 2; `those` with no relative clause (`He forgave all those.`); `so ADJ that`; `no longer` before an adposition phrase (`His book is no longer in print.`); `a little` before a mass noun; `even` before a noun phrase (`Even atheists can be eschatologically minded.`); `not` before a phrase (`Not a policeman in sight.`); a gerund under a command (`Bone the turkey before roasting it.`). |
| 1.147.0 | 6 633 | 82.9 % | a predicate with no rule 12 (7 of a noun phrase, 3 of a noun phrase with an infinitive, 2 of an adjective), an object infinitive 10, a generic object 10, `every` as a possessor 10, `no` 8, a quantified object beside another 7, a generic relative clause 7, an IR shape with no rule 7, `some` 5, a passive whose agent is unsaid 5, an infinitive alone 5. MEASURED FIRST: of the 1 276 unread sentences, 158 have a word after an article or a possessive (an adjective's word between them or not) that lexicon/every_noun.txt has and no noun's row has, because known_adj.txt or known_verb.txt has its word (`textbook` 4, `anesthetic` 4, `climb`, `cool`, `save`, `still`, `gash`, `blush`, `wrestle`, `sulk`, `crease`, `thoroughbred`); `others` and `another` stood in 5 unread sentences, a noun phrase of time before the subject in 2, a quantifier pronoun before adjectives in 6, `one of` after a copula in 2. SIX PATTERNS: THE WORDNET NOUN'S CHANCE, the reader's tenth: where the words read nothing else, a word of the ty_noun_list(L, chance, Base) nouns (English's `every_noun`) that no noun's row has, whose word is of no class but an adjective's or a verb's and no word of a tense's form, after an article, a possessive or a possessor's word of `'s` (an adjective's word between them, or a noun's where it is no verb's: `His economics textbook is in its tenth edition.`) and before no noun's word and no infinitive's mark before a verb's word (`The British like to keep a stiff upper lip.` stays unread), is a noun of its own word for the read alone, as a gerund noun is (`A deep gash.` phrase(np(gash, sg, indef, [deep]))); the writer writes such an IR with the same rows, and level 2 asks typology_wn_noun/2 (`Let him have his say.`, `The cool of early morning.` cool(of(cool, early(morning)))). A NOUN PHRASE OF TIME FIRST, in the time's chance, after the time words' first words (`This time he succeeded.`, `Every year she visits her aunt.`), written last. `OTHER` AND `ANOTHER`: a noun's row of `other` (`others`) and an article `another`, singular (`A true virus cannot spread to another computer ...`); with them `each other` read as np(other, sg, each, []), every other thing, so A RECIPROCAL, a ty_reciprocal/2 row (a new row kind: `each other`, `one another`), is not read yet: a text that holds one is none. A QUANTIFIER PRONOUN WITH ADJECTIVES AFTER IT, rel(Qp, copula(present, pos, gap, adj(As))), where a noun phrase, a role and a copula's predicate stand (`Everyone involved in the bribery case has been identified.`; `This weight of evidence is something mystical and unanalyzable.` mystical(this(of(weight, evidence))), ...), in a role the pronoun's own clause (ty_qp_tail//3), of a pronoun whose first word is no article's (German's `das` is both). A PART AS A COPULA'S PREDICATE, part(Q, NP) (`A limousine is one of the fringe benefits of the job.`), at level 2 one_of(X, Group). A COMMAND UNDER `IF` OR `WHEN` at level 2: its condition keeps its own pronoun (`Close the door if it rains.` imperative(is_close(you, the(door))) :- rain(it)); and a pronoun subject of an if clause stands for the main clause's subject only where it agrees with it (`If it rains, he sleeps.` is_sleep(he) :- rain(it): through 1.146.0 rain(he)). In all 62 more into the IR (a WordNet noun 47, a quantifier pronoun with adjectives 6, `other` and `another` 5, a time first 2, a part as a predicate 2), 0 lost, 0 changed; 61 more into Cocolog (57 of the 62 and 4 commands under `if` or `when`), 0 lost, 1 changed (`He asked if they could spare one of their horses to speed his journey.`, `they` no longer `he`, better). 3 of the 62 are wrong or partly wrong: `A dynamic full of life woman.` (`full` a noun), `He's a shtik crazy.` (`crazy` a noun) and `The undeserving poor.` (one poor, not the group). The floor 6 773. The bench: English 20 066 274 inferences, 0.07 % more, Spanish 0.04 %, Italian 0.03 %, Persian 0.03 %, French 0.05 % and German 0.44 % more (a pronoun with adjectives in its role's own clause; a clause of its own, which every role read tried, cost German 1.6 % more), no bad answer; test/typology.pl's Spanish reading 20 225 inferences (1.146.0: 20 193). NOT DONE: a reciprocal (`The two sofas face each other.`); `Something bad happened to him.` (an adverb's reading first); `He saw something strange.` at level 2 (a pronoun of `some` as an object); a quantifier pronoun's kind at level 2 (`Everyone sleeps.` is_sleep(_)); a weather verb said back (`It rains.` rain(it), back `It is a rain.`). |
| 1.148.0 | 6 681 | 83.5 % | a generic object 10, `no` 8, an object infinitive 8, a predicate with no rule 8, a quantified object beside another 7, a generic relative clause 7, an IR shape with no rule 7, `some` 5, a passive whose agent is unsaid 5, an infinitive alone 5, a negation of several atoms 4, `such` 4, `because` 4. MEASURED FIRST: of the 1 214 unread sentences, 649 read with one word out (1.138.0's probe): `the` 27, `in` 19, `to` 17, `and` 15, `out` 14, `of` 13, `a` 10, `up` 9, then `than` 6, `not` and `Not` 11, `even` and `Even` 8, `off` 5, `down` 4; read again at 1 197 unread, the particle's words stood after an object (`He picked them up.`, `Stack your books up on the shelves.`); and of the 153 sentences read into the IR with no Cocolog, `every` or `all` as a possessor stood in 10, an object infinitive in 10 (`to be` with adjectives joined 2) and a generic object in 10. ELEVEN PATTERNS: THE PARTICLE VERB'S CHANCE, the reader's eleventh: where the words read nothing else, a verb's word and a particle's word right after it that no ty_phrasal/5 row joins (and no meaning's row names) are a phrasal verb of any object for the read alone, where no word that is an adjective alone follows (`The ship sails on.`, `He emptied out a shoeful of water.`; `The amount was paid in full.` stays unread); the writer writes it with the same row, level 2 asks typology_phrasal_chance/2. THE DENIAL'S CHANCE, the twelfth: a word of ty_adjective_list(L, denial, Words) (English `not`) grades the adjective after it (`The decree is nisi and not absolute.` adj([nisi, adv(not, absolute)]); `The jury found him not guilty ...`), at level 2 the atom denied; a chance, as a grading word of every read changed 8 readings (a copula's negation read as an adverb). AN ADJECTIVE BEFORE A NAME, the thirteenth: adjs(As, name(N)) where a name stands and as a possessor (`the fens of eastern England`, `He lived in rural Tennessee.`), at level 2 the name's constant inside its adjectives (in(live(he), rural(tennessee))). EVEN AND MORE THAN, predeterminer rows of two new kinds read where `only` is (`Even atheists can be eschatologically minded.`, `His contention contains more than an echo of Rousseau.`), one clause for the three, and `more`, `less` and `fewer` as articles (`Came out flat for less work and more pay.`). A PARTICLE AFTER ITS OBJECT: the verb, its object, then the particle, which waits in `$ty_vadv` for the adjunct part (`He picked them up.`; `Stack the books up.`, written `Stack up the books.`), written so for an object pronoun alone; a bare singular noun is no such object (`The walls came tumbling down.`). THE WORDNET NOUN'S PLURAL and a noun after a first adjective (`The caramels.`, `Chewy caramels.`, `Bilabial fricatives.`). At level 2: A POSSESSOR OF `EVERY` OR `EACH` is a rule's variable where its possessed is a constant (`He saw the cover of every book.` past(see(he, of(cover, X))) :- book(X)), one of `all` the group all(T) (`The appellate court demanded the production of all documents.`), said back as `all documents`; an indefinite possessed has none (`a percentage of every bet`). THE INFINITIVE OF `BE` WITH ADJECTIVES JOINED is and(F1, ..., Fn) (`He wants to be rich and famous.`); the read-back check and the second measure compare items as their Cocolog says them, the reader taking and(rich(he), ...) for joined constants. A PASSIVE'S INFINITIVE OF PURPOSE is said of the passive's subject, never of its agent (`An umpire was appointed to settle the tax case.` settle(a(umpire), ...), through 1.147.0 settle(someone, ...)), and comes back as the passive. `SOME` BEFORE A COPULA'S NOUN is `a`, `NO` denies the noun's one atom (`He is no slouch.` is_not(slouch(he))); A FOCUS ROUND AN INDEFINITE NOUN PHRASE keeps the individual (`He gave only a crumb of information about his plans.`). In all 32 more into the IR (a WordNet noun's plural or a first adjective 10, a particle verb's chance 8, a particle after its object 5, an adjective before a name 3, even and more than 3, not 2, an article 1), 0 lost, 0 changed; 48 more into Cocolog (all 32 and 16 of the IR read before: a possessor of `every`, `each`, `any` or `all` 9, a focus round an indefinite 3, to be with adjectives 2, `no` and `some` 2), 0 lost, 7 changed (each passive's purpose said of its subject, better). 1 of the 32 is partly wrong: `The warden was always accommodating in allowing visitors in.` (`accommodating` a verb). The floor 6 804. The bench: English 20 061 630 inferences, 0.02 % fewer, Spanish 0.06 %, Italian 0.07 %, Persian 0.10 %, French 0.16 % and German 0.24 % more (the focus's one clause for three kinds; as a clause of its own the particle after its object cost English 0.39 % and its check in the object part 0.07 % to 0.11 % in every language, before both went into the phrasal clause and the adjunct part's flag), no bad answer; test/typology.pl's Spanish reading 20 245 inferences (1.147.0: 20 225). NOT DONE: an indefinite object in a rule's conclusion (`Every child needs a role model.`); an indefinite possessed of a possessor of `every`; `There was no meeting of minds.`; a passive of a verb whose object takes an infinitive (`He was trained to be a doctor.` train(someone, to(doctor(he)))); `Brought up to be aggressive and defiant.` said back (a past participle's clause with no subject). |
| 1.149.0 | 6 701 | 83.8 % | a generic object 10, an IR shape with no rule 9, a predicate with no rule 8, an object infinitive 8, `no` 8, a generic relative clause 7, a quantified object beside another 7, an infinitive alone 5, a passive whose agent is unsaid 5, `some` 5, `because` 4, a negation of several atoms 4, `such` 4. MEASURED FIRST: of the 1 182 unread sentences, 649 read with one word out (1.138.0's probe): `the` 27 (most a command of a noun's word, `Weed the garden.`), `in` 18, `to` 17, `and` 17 (`the radius and ulna`, `between parent and child`, `of yin and yang`), `of` 13, `out` 11, `a` 11, `than` 9, `all` 8 (`His evasion of all his creditors.`, a doc example of 1.118.0 that no longer read); an adjective put where an -ed or -ing word stands read 36 more (`the transplanted liver`, `crumbling ruins`); and of the 27 read sentences of the shape and([of(X, H), Y]), 16 were `of` before bare nouns joined read as the possessed's phrase joined to the last item (`A woman of breeding and refinement.` and([of(breeding, woman), refinement])). SEVEN PATTERNS: `ALL` BEFORE A POSSESSOR, all(NP) (`His evasion of all his creditors.`, `They saved a quarter of all their earnings.`). A DETERMINER JOINED NOUNS SHARE: reading, a bare singular noun after `and` takes the first item's `the`, `a`, `this`, `that` or possessive pronoun, a person's or an animal's too where the first item is one (`He saw the dog and cat.`; `a small and black dog` is no `a small` and `a black dog`, written `the dog and the cat`; `his generosity and civilization` his twice); through 1.148.0 such an item was mass, or none. BARE NOUN PHRASES JOINED AS A POSSESSOR, of(and(Xs), H) (`The interaction of yin and yang maintains the harmony of the universe.`, `A crowd of sitters and standers.`, `the corner of Nassau and Witherspoon`), and the old reading refused; no item of an article, nor a bare noun of an adjective's word after a noun's word read as an adjective (`food ready`); at level 2 one term and(T1, ..., Tn), each individual's facts after the possessed's, and back. THE PARTICIPLE ADJECTIVE'S CHANCE, the reader's fourteenth: a verb's participle or its form in -ing that is no adjective's and no noun's word, before a noun, after an article, a possessive, an adjective or an adverb or first, is an adjective for the read alone (`Rejection of the transplanted liver.`, `Colossal crumbling ruins of an ancient temple.`, `A confessed murderer.`, `We live in a cybernated age.`); level 2 asks typology_part_adjective/2. THE FRONT ADVERB'S CHANCE, the fifteenth: an adverb first before a copula clause of the present or the past, not denied, whose predicate is one adjective, grades it (`Fortunately the pain was mild.`, written `The pain was fortunately mild.`). `WIN` takes two objects (`His diligence won him quick promotions.`). And a correction of 1.148.0's note: its particle chance's examples `Scoop out a melon.` and `Knocked out by doped wine.` do not read (a noun's word is no verb of the chance; a passive with no subject). In all 20 more into the IR (a participle adjective 8, bare nouns joined as a possessor 5, all before a possessor 3, win 2, a front adverb 2), 0 lost, 29 changed: 17 bare nouns joined, now the possessor's (better), and 12 a shared determiner (better, but `A tinseled charm and unabashed sentimentality.`, now `an unabashed sentimentality`, and `Violate the basic laws or human civilization.`, now `the human civilization`, an article where none was); 20 more into Cocolog, 0 lost, 26 changed (the same, 3 of them with no Cocolog). 1.149.0's first cut read `An impressive array of food ready and waiting for the guests.` as the noun ready; it stays unread. 2 of the 20 are partly wrong (`He is on the purchasing side of the business.` and `The spawning instinct in salmon.`: level 2 says the -ing word as a noun before the noun, nn(spawning, instinct), level 1 as an adjective). The floor 6 824. The bench: English 20 065 278 inferences (0.02 % more), Spanish and Italian the same, Persian 0.08 %, French 0.00 % and German 0.02 % more, no bad answer: the joined possessor is one clause, gated by a language with a definite article and the words left (as asked of every possessor it cost Persian 0.18 %, and as two clauses of its shapes German 0.5 %); test/typology.pl's Spanish reading 20 245 inferences (the same). NOT DONE: an indefinite object in a rule's conclusion (`Every child needs a role model.`); an indefinite possessed of a possessor of `every`; a copula with an adverb after its adjective (`He was rich then.`, `Costumes were changed backstage.`); `Not` before a noun phrase (`Not a policeman in sight.`); a noun of an unknown verb before a particle (`Scoop out a melon.`); a constant that is a noun's and a name's said back as the name (`yin and Yang`). |
| 1.150.0 | 6 736 | 84.2 % | a generic object 10, an IR shape with no rule 9, a predicate with no rule 8, an object infinitive 8, `no` 8, a generic relative clause 7, a quantified object beside another 7, an infinitive alone 5, a passive whose agent is unsaid 5, a negation of several atoms 5, `some` 5, `because` 4, `such` 4, a generic adposition's object 4. MEASURED FIRST: of the 1 162 unread sentences, 637 read with one word out (1.138.0's probe), 84 of them with an adverb out (`rather`, `still`, `ever`, `even`, `always`: an adverb before an adverb that grades an adjective, `She was rather indecently dressed.`, or before a copula's adposition phrase, `She was madly in love.`); 26 end on an adjective's word that WordNet gives as an adverb too and no adverb row has (`They meet monthly.`, `He repeated her remarks verbatim.`); 7 begin with `Not` before a phrase alone (`Not a policeman in sight.`). FOUR PATTERNS: A GRADE OF A GRADED ADJECTIVE, adv(M1, adv(M2, A)) where a noun phrase's or a copula's adjective is graded (`She was rather indecently dressed.`, `This building is aesthetically very pleasing.`, `a most twirlingly magnificent time`); at level 2 each grade its predicate (rather(indecently(dressed(she)))), and back. AN ADVERB BEFORE A COPULA'S ADPOSITION PHRASE, adv(M, pp(P, NP)) (`She was madly in love.`, `His book is no longer in print.`, `He is always in the know.`), as 1.144.0's before its noun phrase: a predicate of kind pp, read only in a text with an adverb's word in a language whose adverbs stand inside a clause and an adposition's word; madly(in(she, love)). THE ADJECTIVE-ADVERB'S CHANCE, the reader's sixteenth: where the words read nothing else, the last word, an adjective's word that no adverb row has and no adposition's word, that the template's ty_adjective_list(english, adverb, every_adverb) names (WordNet's adverbs), is an adverb of its own word for the read alone (`They meet monthly.` monthly(meet(they)), `He pointed heavenward.`, `She stood there akimbo.`); the writer writes such an IR the same way, and level 2 asks typology_chance_adverb/2. A PHRASE ALONE DENIED, phrase(not(X)), the template's ty_phrase_negation(english, [not]) before a noun phrase or an adjective phrase alone (`Not a blessed dime.`, `Not quite finished.`, `Not the most salubrious campsite.`); at level 2 an indefinite or bare one is its existence denied, is_not(exist(A)) :- dime(A), blessed(A), back `No blessed dime exists.`, and any other is denied of something, is_not(quite(finished(something))). THE FIRST MEASURE: 37 more into the IR (the adjective-adverb 18, a grade of a graded adjective 9, a phrase denied 5, an adverb before an adposition phrase 5), 0 lost, 0 changed; 35 more into Cocolog (`Not a policeman in sight.`, denied existence with an adposition phrase, and `Not used to a city and worried about small things.` have none), 0 lost, 0 changed. One reading was refused before the measure: `As the wedding day drew near.` read `near` as the chance's adverb behind `as the wedding` and a bare `day`, so an adposition's word is no adverb of the chance. The floor is 6 861. THE BENCH: English, Italian, Persian, French and German the same inferences; Spanish 33 322 886, 0.01 % more. The copula's new kind first asked only that the text's adverb flag was not `no`: Spanish sets no flag, and it cost 0.03 %; it asks the flag `yes` now. The Spanish reading of test/typology.pl costs 20 261 inferences (16 more). NOT DONE: `the rent monthly` is read as a compound noun before the chance can read `monthly` as an adverb (`We pay the rent monthly.`); `much` before a comparative (`much larger than the female`, `very much alive`); a denied existence with an adposition phrase at level 2; a copula with an adverb after its adjective (`He was rich then.`); an indefinite object in a rule's conclusion (`Every child needs a role model.`). |
| 1.151.0 | 6 755 | 84.4 % | an IR shape with no rule 9, a predicate with no rule 8, an object infinitive 8, `no` 8, a generic relative clause 7, a quantified object beside another 7, an infinitive alone 5, a passive whose agent is unsaid 5, a negation of several atoms 5, `some` 5, `because` 4, a generic possessor 4, `such` 4; a generic object, 10 at 1.150.0, is 2 now. THE 1.150.0 NOT-DONE LIST, all five. MEASURED FIRST: 10 IRs had no Cocolog for an indefinite object in a rule's conclusion (`Every child needs a role model.`) and 4 for a generic subject's adposition phrase (`Not a policeman in sight.`); of the 1 125 unread sentences 6 hold `much` before an adjective, an adverb or an adposition phrase (`The volcano is very much alive.`, `much larger than the female`), and the probe's adverbs out last were 7 (`The people are friendly hereabouts.`); `the rent monthly` stood in the second measure alone. FIVE PATTERNS: AN INDEFINITE OBJECT IN A RULE'S CONCLUSION is its individual a(T), its facts first, as a statement's is (`Every child needs a role model.` model(a(nn(role, model))), need(A, a(nn(role, model))) :- child(A)): one term for every X of the rule, and the rule does not say whether each child needs another; none where the object's term or facts name the rule's variable or a pronoun of the third person (`Every boy has a dog that he loves.`), where the conclusion is named by an adposition's word (`All mammals except monotremes and marsupials are placental mammals.` read with the verb `except`), where the object is a quantified subject's own, or in a conditional (made there, a worse reading of `We have to advance clocks and watches when we travel eastward.` came first). A DENIED EXISTENCE'S ADPOSITION PHRASE is a condition of its variable (`Not a policeman in sight.` is_not(exist(A)) :- policeman(A), in(A, sight)); not of another clause's generic subject (made so, `Hands in the starting position.` read first as hands that position, and `A violent fight over the bill is expected in the Senate.` became a rule), nor where its noun is a possessed or `many` or `few` is among its adjectives. `MUCH` AS A GRADE: the template's ty_adverb(english, much, much) and `much` in its grading list; it grades a plain adjective in a predicate (`very much alive`, the reader's `$ty_inpred`), a participle in -ed or -en, a comparative or a grade in a noun phrase (`much heralded`, `a much larger dog`; `so much aristocratic sentiment` stays the article), an adposition phrase (`They were much in evidence.`), and it is no clause's adverb (ty_grade_only/2: `He had a drop too much to drink.` read `to drink` as a phrase). A comparative of one word graded (ty_av_inner//6: `much larger`, never written `much more large`, and with `than`, ty_cmp_item/2, and a comparative that is no adjective's word turns the grade flag on, `much taller`), a grade of a grade with an adjective's phrase (`Much too dear for my pocketbook.`, `rather shakily supported by some obscure data`; not with a phrase of `to`); at level 2 much(larger(the(male(nn(fur, seal))), the(female))), and back. THE BACK ADVERB'S CHANCE, the reader's seventeenth: where the words read nothing else, an adverb last whose word is no adjective's (`He is pretty good.` is none), after a copula's one adjective or an adjective phrase alone grades it, written before it (`The people are friendly hereabouts.` hereabouts(friendly(the(pl(person)))), `Closely related taxonomically.`). A LAST -LY ADJECTIVE-ADVERB is no compound noun's head nor a noun of the WordNet noun's chance or the bare noun's two passes (`We pay the rent monthly.` monthly(pay(we, the(rent))), `They visit their mother weekly.`). THE FIRST MEASURE: 10 more into the IR (`much` 6, the back adverb 2, a grade of a grade with a phrase 2), 0 lost, 0 changed; 19 more into Cocolog (those 10 and 9 of old IRs: 8 rule objects, 1 denied existence), 0 lost, 0 changed. The floor is 6 871. THE BENCH: English, Spanish, Italian, Persian and French the same inferences; German 30 765 774, 0.008 % more, the predicate's flag (`$ty_inpred` set twice where German reads a copula's adjectives: the arm without it is 1.150.0's count). The Spanish reading of test/typology.pl costs 20 261 inferences (the same). NOT DONE: `The town was quiet yesterday.` reads `quiet yesterday` as a bare noun phrase (`yesterday` is a noun's word too); an indefinite object in a conditional; a generic subject's adposition phrase outside a denied existence; two adverbs come back joined (`He ran quickly and again.`). |
| 1.152.0 | 6 798 | 85.0 % | an object infinitive 8, a generic relative clause 7, a quantified object beside another 7, an IR shape with no rule 8, a predicate with no rule 8, an infinitive alone 5, a passive whose agent is unsaid 5, a negation of several atoms 5, `some` 5, `because` 4, a generic possessor 4, `such` 4, `no` 4 (8 at 1.151.0), a denied existence of an individual 2 (new). MEASURED FIRST: of the 1 115 unread sentences the one-word probe read 597 with one word out, a long tail; 14 hold a noun of `man` in its plural (`seamen`, `aldermen`, `tribesmen`), each read alone, and 150 a run of words WordNet has as one adverb or adjective (`in vain`, `a cappella`, `bona fide`); of the 130 IRs with no Cocolog, 8 were `no` (`There's no place like home.`). FIVE PATTERNS: A NOUN PHRASE OF NO'S EXISTENCE is the existence of its indefinite denied (`There is no dog.` is_not(exist(A)) :- dog(A), back `No dog exists.`; `There's no place like home.` is_not(exist(A)) :- place(A), like(A, home)). A DENIED EXISTENCE OF AN INDIVIDUAL has no form (lg_exist_kept/1): `There was not a meeting of minds.` was meeting(a(of(meeting, a(pl(mind))))) and is_not(past(exist(a(...)))) through 1.151.0, its facts saying the individual that the atom denies (none of the 6 755 Cocologs held one). A NOUN OF A WORD AND `MAN`: the English template's class men, [man-men], which typology_import(english) puts a noun in where a word of the import comes before `man` or `woman` (a hyphen or an s after it taken off: fireman, policewoman, craftsman, ape-man), 293 nouns; `human`, `German` and `talisman` have none and keep -s, 14 hand rows name the rest (henchman, yeoman, midshipman, ombudsman) and 2 are hand rows of the regular class (caymans, dolmans). A GROUP NOUN WITH NO -S: police, poultry and clergy are of the class same (`The police were hungry.`), and fruit has both plurals (`Fresh fruit are railed from Italy to Belgium.`, written `fruits`); cattle and livestock were tried and left out, each made a worse first reading (`They used to drive the cattle across the open range every spring.`). `ASTRIDE` is an adposition (`Severe-looking policemen sat astride noble horses.`, where WordNet's adverb read `astride noble` as a grade). THE PHRASE WORD'S CHANCE, the reader's eighteenth: where the words read nothing else, a run of two to four words that lexicon/phrase_adverb.txt or phrase_adjective.txt has (WordNet's 690 adverbs and 473 adjectives of several words, `lexicon/build.pl -- --every`) is one word of that class for the read alone, kept where the reading says it (`He looked for her in vain.` adv(in_vain), `They performed a cappella.`, `The house was completed ahead of time.`, `A bona fide offer.`, `Constant revision keeps the book au courant.`), and none where its first word is `too` (`He had a drop too much to drink.` read `to drink` as a phrase) or its last an article or a word of an adposition's kind (`Quite a walk.` was a command, `out of` an adposition already). The writer writes it as its words with the same rows; level 2 asks typology_phrase_word/3 (past(in_vain(for(look(he), she)))). THE FIRST MEASURE: 42 more into the IR (the phrase words 35, a noun of `man` 5, police 1, fruit 1), 0 lost, 1 changed and better (`local businessmen` is businessman's plural now); 43 more into Cocolog (those 42 and `There's no place like home.`), 0 lost, 1 changed. The floor is 6 911. THE BENCH: Spanish, Italian, Persian, French and German the same inferences; English 20 069 022, 0.019 % more, the row of `astride` (each adposition's test walks one row more; the arm without it is 1.151.0's count). The Spanish reading of test/typology.pl costs 20 261 inferences (the same). NOT DONE: a phrase word whose words read as something else first is written back as a general sentence (`She was young and in love.` past(in_love(she)), `She was in love.` reading in(she, love)); `The town was quiet yesterday.`; an indefinite object in a conditional; a generic subject's adposition phrase outside a denied existence; two adverbs come back joined; a copula's infinitive with an adjective (`to be a good doctor`, object(infinitive)). |
| 1.153.0 | 6 806 | 85.1 % | an object infinitive 8, an IR shape with no rule 8 (6 at 1.152.0: 2 are `rather` between indefinites after an adposition), a predicate with no rule 8, a generic relative clause 7, a quantified object beside another 7, a negation of several atoms 5, `some` 5, a passive whose agent is unsaid 5, an infinitive alone 5, `because` 4, a generic possessor 4, `such` 4, `no` 4, `rather` between indefinites 1 (new). MEASURED FIRST: of the 1 073 unread sentences, 7 hold `rather than`, 3 of them after an adposition said again (`Irrigation by gravitation rather than by pumps.`), and 11 `as if`, `as though`, `as soon as`, `as long as`, `although` or `even though`, which never read where the reader took the first row of a subordinator's kind alone; 75 hold a comma after their first five words or fewer, 6 of them a phrase word of WordNet first (`Of course,`, `Sure enough,`, `Then again,`). FIVE PATTERNS: `RATHER THAN` joins two noun phrases, rather([X, Y]), a third kind of ty_coord_np_slot/3, of two items only, with the first item's number and gender (`The dog rather than the cat sleeps.`, Cocolog is_sleep(rather(the(dog), the(cat)))); an item of indefinites has no Cocolog yet. THE ADPOSITION SAID AGAIN: after an adposition, the last of noun phrases joined may begin with the same adposition (`by the substance of the play rather than by the superficies of the production`, `things pertaining to Caesar and to God`); the writer says it once. SUBORDINATORS OF SEVERAL WORDS: as_if (`as if`, `as though`), as_soon_as and as_long_as are kinds of their own, and each row of a kind reads (`although` and `even though` are though's rows); a kind is kept for a text only where its words stand in their order, as the four kinds of `as` read the main clause again, 2.4 times the inferences (`A palace guardsman stiff as a poker.` was lost). A PHRASE WORD FIRST: the phrase word's chance takes a run whose last word carries a comma (`Of course,`), and adds its word to the words that may begin a front adjunct for the read alone (`As usual, she arrived late.` adv(as_usual), `Just then the bugle sounded.`). TWO ADVERBS APART: at level 2 two adverbs come back as two (`She arrived late usually.`, through 1.152.0 `late and usually`), two of -ly joined (`Mary sings slowly and quietly.`); a phrase word may stand round an adverb that is an adjective's word too (of_course(late(arrive(she)))), and a subordinator's kind that is no adposition's meaning takes its second argument as an atom of any shape (though(work(she), tired(she))). THE FIRST MEASURE: 11 more into the IR (`rather than` 4, 3 of them with the adposition said again, the adposition said again after `and` 1, the subordinators 2, a phrase word first 4), 0 lost, 1 changed and better (`She was unpretentiously dressed even though she was the guest of honor.`: `even though` one subordinator, where `even` was an adverb of the main clause); 8 more into Cocolog, 0 lost, 1 changed. The floor is 6 922. THE BENCH: Spanish, Italian, Persian and German the same inferences; English 20 082 078, 0.065 % more, the four rows of as_if, as_soon_as and as_long_as (the arm without them is 1.152.0's count); French 16 968 034, 0.007 % more, the adposition said again (the arm without it is 1.152.0's count). The Spanish reading of test/typology.pl costs 20 261 inferences (the same). NOT DONE: a copula clause with an adjunct, before it or after it (`On the other hand, she is too ambitious for her own good.`, `What is more, there's no sign of a change.`, `The town was quiet yesterday.`); a phrase word whose words read as other words first comes back as a general sentence (`Sure enough` written last reads `sure` and `enough`); `rather` between indefinites; `because` with an atom of a constant's shape; a participle phrase or an adjective phrase before the subject (`Stiffening his shoulders, he prepared to advance.`, `Mindful of these criticisms, I shall attempt to justify my action.`); two clauses joined by a comma alone (`He's not a friend, he's an infliction.`). |
| 1.154.0 | 6 832 | 85.4 % | the same reasons and counts as at 1.153.0: each of the 26 new IRs has its Cocolog. MEASURED FIRST: of the 1 062 unread sentences, the one-word probe read 576 with one word out, a long tail. A sample of 80 showed a participle with an object after a noun (`a note expressing his regret`, `stalls offering soft drinks`): the participle after a noun read with an adposition phrase alone (ap(sleeping, pp(...))). 14 hold a subordinator before a gerund (`while undergoing surgery`, `when going down the stairs`); 3 in that probe a relative clause of no marker in a phrase alone (`A sudden recognition of the problem he faced.`), which ty_rel//4 refuses there; 12 begin `It is ADJ to INF` (`It is dangerous to tailgate another vehicle.`). FOUR PATTERNS, each a chance where the words read nothing else: THE PARTICIPLE'S CHANCE, the nineteenth: a relative clause whose gap is its subject, with no marker, in the tense gerund (`The balcony overlooking the ballroom.` phrase(rel(np(balcony, sg, def, []), clause(overlook, gerund, pos, gap, np(ballroom, sg, def, []))))), with an object (`stalls offering`, then `offering soft`, read the verb `drinks`; `a period of fence mending` was the fence that mends), its head no bare mass noun (`had trouble expressing`) and no subordinator's first word (`died while undergoing` read `while` as a noun), and not after a copula's adposition phrase, where the participle is the subject's (`The army was in the field awaiting action.`); at level 2 it is the present's, as `that eats` is (`The dog eating the bone sleeps.` eat(the(dog), the(bone)). is_sleep(the(dog))). A GERUND AFTER A SUBORDINATOR, in the same chance: sub(K, Main, ger(V, O, Js)) (`He died while undergoing surgery.`, `When trying to impress someone she spoke in an affected literary style.`), the gerund's atom said of the main clause's subject (while(past(smile(the(boy))), watch(the(boy), the(dog)))). THE CHANCE OF A RELATIVE CLAUSE OF NO MARKER IN A PHRASE, the twentieth: its subject a personal pronoun other than `it` and its head no bare mass noun (`The problem he faced.`, `Oblivious to the risks she ran.`): without these, 9 of the 14 it read were wrong (`The city fathers tried vainly to find a solution.` the city that fathers tried, `Score the SAT essays.`). THE CHANCE OF AN INFINITIVE AFTER IT, the twenty-first: any adjective may take an infinitive where the copula's subject is `it` (`It is ludicrous to call a cottage a mansion.`), said at level 2 of the infinitive, whose atom someone does (ludicrous(to(is_call(someone, a(cottage), mansion(a(cottage)))))), read back where no infinitive row names the adjective (`It is ready to use.` stays ready(it, to(use(it)))); as a chance alone, as in every read `It is close to home.` would lose its adposition phrase. THE FIRST MEASURE: 26 more into the IR (a participle 13, a gerund after a subordinator 4, a relative clause of no marker in a phrase 5, an infinitive after `it` 4), 0 lost, 0 changed; 26 more into Cocolog, 0 lost, 0 changed. The floor is 6 946. THE BENCH: Spanish, Italian, Persian, French and German 4 896 inferences more each (0.015 % to 0.029 %), the writer's test of an IR for the flag of `it` (about 3 inferences an IR written; through a walk of the whole IR it cost 115 872); English 20 108 118, 0.13 % more, the relative clause's new paths, which English tries after each noun (the arms without them: the marker's clause 34 200 while its tests were in its body, the clause in the gerund 6 840, the check after the clause 1 872; with the tests in the clause heads the rest is 21 144). No bad answer. The Spanish reading of test/typology.pl costs 20 261 inferences (the same). NOT DONE: a participle after an object that is the subject's (`Villagers shun the area believing it to be cursed.` reads the area that believes); a participle with no object (`those pertaining to the same case`); a gerund's atom comes back in the present (`He sang while he eats the apple.`); a comparative before an infinitive (`It is cheaper to buy it in bulk.`); a verb no row has in an infinitive (`to tailgate`); a copula clause with an adjunct; `all` with a relative clause (`All they had left was a bit of bread.`). |
| 1.155.0 | 6 852 | 85.7 % | the same reasons as at 1.154.0, and 4 of the 24 new IRs with no Cocolog yet: a reflexive in an infinitive (`Sent to jail for two years, he has quixotically refused to clear himself by betraying his colleagues.`), and a possessed predicate with an infinitive after it, which has no rule at level 2, as a plain one has none (`It is their practice to give annual raises.`, `It was his unshakeable resolution to finish the work.`, `Her apparent dominance of her husband was really her attempt to make him pay attention to her.`). MEASURED FIRST: of the 1 036 unread sentences, the one-word probe read 573 with one word out, a long tail again; 93 hold a comma. A copula's possessed noun phrase took no adposition phrase (`Hard work was his escape from worry.`, though `His escape from worry.` read); 5 phrases read once the comma between two adjectives was out (`The amoral, jaded, bored upper classes.`); 5 read once the adjective phrase or participle's phrase before the subject was out (`Mindful of these criticisms, I shall attempt to justify my action.`); 3 a copula and an infinitive (`Their answer was to sue me.`). FIVE PATTERNS: A POSSESSED PREDICATE WITH A TAIL, np_pp(of(P, NP), pp(Prep, X)) or an infinitive after it, read in every read, its shape in its clause's head (in the body it cost Spanish's reading of test/typology.pl 22 inferences more), and at level 2 the relation's atom and the adposition's, each said of the subject (`The dog is his friend from school.` friend(the(dog), he). from(the(dog), school)). THE COMMA'S CHANCE, the twenty-second: where nothing else reads, the comma is taken off a word of an adjective before another adjective's word, the adjectives before a noun (`The big, red dog sleeps.` is `The big red dog sleeps.`); not before an adposition's word (`Sat completely still, sick with envy.` had read a noun `sick`); as a test after each adjective read, the first cut cost Spanish's round trips 0.4 % more. THE PHRASE'S CHANCE, the twenty-third: where a comma stands after a word, dep(Phrase, Main), an adjective phrase or a participle's phrase before the statement or after it (`Tired, he left.`, `He was a good man, decent and sincere.`, `Messengers were moving ..., bearing confidential tidings ...`), not `Geologically speaking`, and after a copula only after a noun phrase (`The dog is small, black but old.` is none: a copula's adjectives are its list); and two statements joined by the comma alone, each with its own subject (`He's not a friend, he's an infliction.`; `We've just finished painting the walls, so don't touch them.` had read we who do not touch them). At level 2 the phrase is said of the main clause's subject, in the past where its tense is one of the past's (in the present, `Messengers were moving ...` was a rule of every messenger). THE INFINITIVE'S CHANCE, the twenty-fourth: a copula's predicate may be an infinitive where its subject is no pronoun (`He is to blame.` stays to(he, blame)), same(Subject, to(Atom)) at level 2, someone the infinitive's subject; and `to` before a bare noun that is a verb's word is no adposition phrase there, so `My only choice is to refuse.` (the one such IR of the 8 000) is the infinitive. The writer reads a dep IR back with the phrase's flag, set in its read-back (ty_reads_as/6) and not for every IR written. Each of the other languages' benches costs 1 632 inferences more (0.005 % to 0.010 %), Spanish 2 528 (the infinitive's kind). |
| 1.156.0 | 6 870 | 85.9 % | the same reasons as at 1.155.0, less the possessed and plain predicates with an infinitive after them: all 12 new IRs have Cocolog, and 6 IRs of before have it now (`It is a crime to commit suicide.` crime(to(commit(someone, suicide))); `It is their practice to give annual raises.` practice(to(give(someone, a(pl(annual(raise))))), they); `The very extensiveness of his power was a temptation to abuse it.` temptation(...), to(..., abuse(someone, it)); `It's the natural thing to happen.`; `It was his unshakeable resolution to finish the work.`; `Her apparent dominance of her husband was really her attempt to make him pay attention to her.`). MEASURED FIRST: of the 1 012 unread sentences, one holds an adjunct first after a comma (`First she was suspicious, then she became confiding.`), 6 not X but Y, 3 more and more or fewer and fewer, some two commands joined (`Upend the box and empty the contents.`), and some a copula's adjective and adposition phrase joined (`The nomination was brief and to the point.`); 14 uncounted WordNet verbs were left out of every_verb.txt as forms of other words (weed as wee+ed, boss as bo+s). SEVEN STEPS: THE SECOND OF TWO STATEMENTS JOINED BY A COMMA BEGINS A SENTENCE OF ITS OWN ('$ty_words' while it is read), so an adjunct may stand first in it (`He came home, then he ate.`); the sentence of the step stays unread, as `First she was suspicious` reads `first` grading the adjective, an adjective's word that the writer does not write there. THE CHANCE OF THINGS JOINED, the twenty-fifth ('$ty_cand'): where nothing else reads and the words hold a conjunction's first word, two commands joined, and(C1, C2), or and but, `you` the subject of both (`Upend the box and empty the contents.`, `Speak softly but carry a big stick.`, `Alcoholize the fruit and let them sit in the refrigerator.`), two commands at level 2; and a copula's two predicates joined, and([P1, P2]), not both adjectives, the first of `but` may be denied, not(P1) (`The nomination was brief and to the point.`, `He is a friend and an enemy.`, `The factor is not nitrate but phosphate.`, `The action is no longer in technology stocks but in municipal bonds.`), the atoms of each at level 2, a denied one its atom denied; a copula denied never takes a predicate of `but` there (`is not nitrate but phosphate` is not(nitrate) but phosphate), and a noun phrase with no article after one with an article is none (`the meat and potatoes of arbitration` had read meat, and potatoes of arbitration). A PHRASE WORD GRADES AN ADJECTIVE: its row is an adverb's word before one for the read ('$ty_avw', `Grew more and more disgusted.`, `Proceed by more and more detailed analysis ...`, `The in vivo iodinating mechanism.`). THE EVERY FILES: a plural of a word that ends in s, x, z, ch or sh takes -es alone, the e of a base of two letters stays (bed is no form of be), and a verb that is a regular form only of verbs SemCor does not count is kept (weed; summons stays out, as summon is counted; an exc file's form never: felt, spat): every_noun.txt has 12 nouns more (discus, ingress), every_verb.txt 11 verbs (weed, diss, boss), every_adjective.txt one (pass), and the import 10 noun rows and 8 verb rows, as the import takes a word that no other file has. AN INFINITIVE AFTER A COPULA'S NOUN PHRASE at level 2: where the subject is `it`, to(Atom) is what the noun phrase is said of; with another subject, an indefinite noun phrase's atoms and to(Subject, Atom), a definite or possessed one the same thing as the noun's constant with its infinitive. The read back asks a mark the writer sets where it wrote one of the joined rules ('$ty_cand_w'): a walk of every IR read back cost each language's bench 119 136 inferences (0.6 % in English), and a walk only where the words hold a conjunction 40 800. Each language's bench costs 11 424 inferences more (0.06 % in English; 6 528 of them the rule of two commands, asked at each sentence tried), Spanish 17 312. NOT YET: `First she was suspicious, then she became confiding.`; `He grew more and more disgusted.` reads two clauses of one subject (grew more, and disgusted more) before the phrase word's chance; `The dog is not big but small.` reads not (big but small); `It is a mistake to wait.` reads `to` before the noun `wait`; not X but Y in an object (`Stunned scientists found not one but at least three viruses.`); a cleft is read as it stands (`It is not work but worry that kills.` kill(it). is_not(work(it)). worry(it)); `fewer and fewer` is no phrase word; `or` of commands or predicates has no level 2. |
| 1.157.0 | 6 876 | 86.0 % | the same reasons as at 1.156.0: all 6 new IRs have Cocolog, and one IR of before has another Cocolog, the cleft (`It is not work but worry that kills.` kill(worry). is_not(kill(work)), where 1.156.0 said kill(it). is_not(work(it)). worry(it)). MEASURED FIRST: the eight items of the 1.156.0 not-done list. EIGHT STEPS: AN ADVERB THAT IS AN ADJECTIVE'S WORD before a copula's adjectives grades the predicate, adv(M, adj(As)) (`He is pretty good.`, `Several of the buildings were downright homely.`, `He was well aware of the richness of his own appearance.`), never before a participle's or an -ing adjective (`well known` stays the passive), a phrase word's pair (`good enough`) or an adposition's word; at level 2 modified(adv(M), Atom). FIRST AFTER A COMMA: the first statement of two joined by a comma may begin with an adverb before a copula's adjective (ty_comma_part//2, ty_cfront_pred/4: `First she was suspicious, then she became confiding.` past(first(suspicious(she))). past(then(become(she, confiding(she))))). A COPULA DENIED takes no adjectives of `but` (ty_neg_but_ok/2): `The dog is not big but small.` reads the adjective big denied, but small (is_not(big(the(dog))). small(the(dog)).), never not (big but small). MORE AND MORE FIRST: where the words hold a phrase word said twice with `and` that a table has, its chance is asked before every other reading (ty_redup_chance/6): `He grew more and more disgusted.` is one verb with its adjective graded, never two verbs of one subject (grew more, and disgusted more). AN INFINITIVE AFTER `it is a noun`: `to` before a verb's word that a noun's word is too is the infinitive there (ty_it_to_verb/2: `It is a mistake to wait.` mistake(to(wait(someone))), never to before the noun wait). NOT X BUT Y WHERE A NOUN PHRASE STANDS, but([not(X), Y]) (ty_notbut_first//5, ty_notbut_noun/2): X may be a determiner alone, its noun Y's (`Stunned scientists found not one but at least three viruses.`, `He found not a cat but a dog.`); at level 2 the statement of Y and the statement of X denied (lg_notbut/3, lg_deny_clause/2). AT LEAST N and FEWER AND FEWER are determiners of English's table (at_least_one, at_least_two ... at_least_thousand; `A successful musical must have at least three good songs.`, `Workers in unskilled occupations are finding fewer and fewer job opportunities.`), counted as a number is at level 2 (lg_count_det/1). LEVEL 2: two statements or two commands joined by `or` are or(A, B) (`The cat sleeps or the dog barks.`, `Sit down or go home.`), a copula's predicates joined by `or` the same of their atoms, and a cleft, `it`, a copula and not X but Y with a relative clause, the relative clause's atoms of Y and its atom of X denied. Each language's bench costs 8 160 inferences more (0.04 % in English). NOT YET: `Was big with child.` and `He will be back here later.` have no reading; `The lap of the shingles should be ten inches.` none; `or` inside a relative clause has no level 2; a cleft with no not X but Y (`It is worry that kills.`) is no cleft; the cleft's Cocolog comes back into English as general sentences (kill(worry) as `Worry is a kill.`); an adverb round an adjective with an adposition phrase comes back as a general sentence (past(well(of(aware(she), the(risk)))), `Aware holds for she of the(risk) well in the past.`); `It is a mistake to shout.` comes back as a general sentence. |
| 1.158.0 | 6 891 | 86.1 % | the same reasons as at 1.157.0: all 12 new IRs have Cocolog, and 3 IRs of before have it now, an infinitive alone (`To face a problem squarely.` to(squarely(face(someone, a(problem)))); `To have an inner resource against loneliness.`; `To improve one's competitive position.`). MEASURED FIRST: of the 994 unread sentences, 550 read with one word taken out, and the word is spread over many shapes (`the` 23, `and` 16, `to` 15, `of` 14, `in` 12, `out` 9, `than` 8); among them a reciprocal (4 sentences), `being` before a predicate (6), a gerund with a pronoun's object after a command of a verb no row has (2), a question after a verb (about 10), `except for` (2) and `'s been` (1). SIX STEPS: A RECIPROCAL, recip where an object or an adposition's noun phrase stands (`The tribesmen fought each other.`, `The two men grappled with each other for several minutes.`), its clause's subject plural or a command's (`He fought each other.` is none), read where the next word is the first of a ty_reciprocal/2 row ('$ty_pdw'(Word, L, recip), the focus's table: a clause of its own was tried at every role a reading reads, 27 108 inferences of the German bench), written as the first row's words (`Love one another.` is written `Love each other.`); at level 2 the constant each_other (past(fight(the(pl(tribesman)), each_other))). THE COPULA'S GERUND, ger(be, Predicate, []), over ty_copula/6 rows of the tense gerund (English `being'), read only where its word comes first (`In spite of her love of reading she denied being an egghead.`, `Gave the impression of being quite relaxed.`); at level 2 ing(Atom), its atom said of someone, as the copula's infinitive's is (past(deny(she, ing(egghead(someone))))). THE COMMAND'S CHANCE READS A GERUND TOO (ty_cmd_read/7): `Disjoint the chicken before cooking it.`, `Bone the turkey before roasting it.`, a verb of the command list no row has, the gerund read only in the gerund's chance. A QUESTION AS A VERB'S OBJECT, q(Clause), after a verb of ty_verb_list(L, question, Base): a statement whose one question word is its subject (`Wondered who had made the booking.`) or a ty_question_clause_mark/2 row's words before a statement (`Look around to see whether you can find the missing document.`); at level 2 whether(Atom), and who(Atom) or what(Atom) with the word the atom's subject (past(wonder(someone, who(pluperfect(make(who, the(booking))))))). AN INFINITIVE ALONE at level 2 is the fact to(Atom), its atom of someone, back into English the infinitive alone. `'s` before the perfect copula's last word is the perfect's first word (`He's been dry for ten years.` is `He has been ...`), and `except for` is an adposition of two words (`Cars identical except for their license plates.`). Each language's bench costs 1 632 to 9 522 inferences more (English 5 416, 0.03 %; German 9 522, 0.03 %). NOT YET: `if` before a question after a verb stays the subordinator (`He asked if she came.`), as `if` is a condition after most of the verbs (`Tell me if you see him.`); a question word that is no subject (`See who the knocker is.`, `He wanted to know what the competition was doing.`) and a passive's question (`It is not known who created this piece.`); the copula's gerund of a passive (`Peeved about being left out.`); `now` an adverb (9 unread sentences hold it, and none reads with an adverb's row alone); a plural noun before a noun that WordNet has as a noun of its own (`The senator proposed to abolish the sales tax.`: the every list leaves `sales` out as a plural of `sale`); a measure phrase before `away`, `later` or `ago` (`The explosion was heard a mile away.`, `Three nights later he collapsed.`), as the reader keeps one adposition order a language; `To create a notional world for oneself.` has no Cocolog (a reflexive with no subject). |
| 1.159.0 | 6 900 | 86.3 % | the same reasons as at 1.158.0: all 9 new IRs have Cocolog, and the 11 IRs of before that changed have it too. MEASURED FIRST: the seven items of the 1.158.0 not-done list. SEVEN STEPS: A RECIPROCAL KEEPS ITS WORDS, recip(each_other) or recip(one_another), and `Love one another.` is written back so; at level 2 the constant of its words. `IF` AFTER A VERB THAT ASKS begins a question, q(Clause), where the verb is of ty_verb_list(L, question_only, Base) (English ask, check, doubt, see, wonder) and the mark's first word a subordinator's (`He asked if they could spare one of their horses to speed his journey.`, which read a condition, ask if they could spare); elsewhere `if` stays the condition (`I know if he came.`); written `whether`. A QUESTION WORD THAT IS ITS STATEMENT'S OBJECT comes first, its place a gap (`He wanted to know what the competition was doing.` q(clause(do, prog(past), pos, np(competition, ...), wh(what), [])), progressive where a form in -ing is ahead); at level 2 what(Atom) with the word the atom's object (know(i, what(past(see(he, what))))). THE PASSIVE GERUND, ger(pass(Verb), none, Adjuncts), over the tense pass(gerund) (English [being, participle]), read where an adposition phrase or an agent follows its participle (`Peeved about being left out.`, `Individualism is in danger of being swamped by a kind of corporatism.`, `Suffered the ignominy of being sent to prison.`), a bare participle alone the copula's gerund still (`He hates being seen.`); the noun `being` with no article is no noun phrase, and the four IRs of before that read it (`the prospect of being fired`, `a point of being unfashionably dressed`) read the gerund; at level 2 ing(V(someone, someone)), read back so. A NOUN PHRASE OF MEASURE BEFORE AN ADVERB of ty_measure_adverb/2 (English ago, ahead, apart, away, earlier, later), meas(Adverb, NP), its noun of time or of the template's new measure list (mile, foot, eon, ...), read in the time's chance and first (`The explosion was heard a mile away.`, `Three nights later he collapsed.`); the plain pass's reading of such an object before the adverb is refused (`Her parents had died four years earlier.` read four years as died's object); at level 2 the adverb's predicate of two, away(hear(someone, the(explosion)), a(mile)). `SALES` a noun of its own, a hand row, WordNet's lemma (`The senator proposed to abolish the sales tax.`, `A high-octane sales manager.`); two IRs of before read np(sales, pl, ...) where they read np(sale, pl, ...) (`Secret sales of arms.`). Each language's bench costs 3 264 to 8 900 inferences more (English 0.04 %): a clause of the measure's own at every adjunct place cost 11 968 to 29 760, a walk of every IR written 0.7 %, and a test after every object 23 040 to 47 594, before the measure moved into the time's clause (ty_ir_map/3 makes it time(meas(...)) inside) and the test into one call on the plain pass's reading. NOT YET: a copula's question word as its predicate (`See who the knocker is.`) and a passive's question (`It is not known who created this piece.`); `ever` between a modal and `be` (`Wondered if she could ever be untidy ...`); a prepositional verb's passive (`Angry at being dealt with so unequally.`); the `now` lines fail on other words (`pedal`, a verb no row has; a subordinate clause alone, `Now that ...`; an existential's adverb, `There is now a critical mass ...`; two adverbs after a copula's adjective); `Oh,` before a sentence (`Oh, that happened eons ago.`); `a million miles away`; `sales` as the head of a plural reads the noun `sales` (`He made two sales.`). |
| 1.160.0 | 6 916 | 86.5 % | the same reasons as at 1.159.0: of the 18 new IRs 16 have Cocolog (`It is plain that he is no reactionary.`, a noun phrase of `no` in the clause after an adjective, and `He decided to reveal the details only after other sources had reported them incorrectly.`, `only` on the infinitive before a subordinate clause, have none), and the 5 IRs of before that changed have it too. MEASURED FIRST: the seven items of the 1.159.0 not-done list. SEVEN STEPS: A COPULA'S QUESTION WORD AS ITS PREDICATE, copula(T, P, S, wh(Word)) in a question (`I know who the knocker is.`, `Open the door and see who the knocker is.`); at level 2 the constant same/2 says the subject is, know(i, who(same(the(knocker), who))). A CLAUSE AFTER `IT IS ADJ`, ap(A, that(C)) or ap(A, q(C)), read in the chance of an infinitive after it (`It is clear that he came.`, `It is not known who created this piece.`); at level 2 the adjective's term, clear(that(past(come(he)))), and the way back reads a question's term as no adverb's (`clear` is an adverb's word too). AN ADVERB INSIDE A COPULA OF TWO WORDS, of the new list ty_adjective_list(L, inside, Base) (English always, ever, never, still, surely, ...) where the template says ty_adverb_inside(L), the predicate's first adverb (`She will never be late.`, `The dollar coin has never been popular in the United States.`): read in a chance that puts the adverb after the copula's words, written there and moved back between them (a clause of the copula's reading of its own cost Spanish's bench 26 880 inferences). A PHRASE ADVERB of two adverbs, ty_adjective_list(L, phrase_adverb, Base) (hardly_ever, scarcely_ever), read in the chance of a word said twice (`He hardly ever goes fishing.`, written `He goes fishing hardly ever.`). AN ADPOSITION LEFT AFTER A PASSIVE, pp(Prep, strand), the last chance (`The problem was dealt with.`, `The marble slabs were cut across.`, `This money had been queerly come by.`); at level 2 the adposition takes the subject, the agent an adjunct before it (the first cut took the stranded `by` for the agent), and the way back is the active (`Someone dealt with the problem.`). AN INTERJECTION, a ty_interjection(L, Meaning, Word) row (English oh, ah, alas) and a comma before a sentence, intj(Meaning, IR), the reader's last chance (`Oh, that happened eons ago.`); at level 2 the sentence's atoms alone. A NOUN PHRASE OF MEASURE AS A COPULA'S PREDICATE, meas(Adverb, NP) (`His mind was a million miles away.`), with the articles million, billion, a hundred, a thousand and a million, and AN ABSOLUTE PHRASE, abs(copula(present, pos, NP, Pred)), a noun phrase and a predicate with no copula's words after a clause with no subject (`Replied offhand, his mind a million miles away.`), never of a bare singular noun (the first cut read `Despite of some mishaps, ...` with a noun `despite`); a clause with no subject stands before an absolute phrase alone (the first cut took it before any phrase, and `Sat completely still, sick with envy.`, which a case of 1.155.0 holds unread, read `still` an adverb). A language whose rows a program asserts with no load (the cases' small languages) walks its adposition rows still (a clause of ty_adp_flag/2 for a language the load did not make: the first cut gave such a language no clause, and the run of all cases found it). On the way: `since` and `ever since` (`Military security has been stepped up since the recent uprising.`; an infinitive does not end at an adposition that is the next subordinator's first word, `He learned to write the numerals before he went to school.`); `much` alone (`Much is clear.`); `now` no bare noun (`Her health is better now.` adv(now, better)); a true plural before a word that is its own plural (`He made two sales.` np(sale, pl, two, []); `in sales` reads sale's plural too). The 5 IRs of before that changed: `Her health is better now.` (better), `It worked up to right now.` (another wrong reading, `right` a bare noun), `The most normal person I've ever met.` (`ever` in the relative clause, another wrong reading), and two read the plural of `sale`. Each language's bench: English 142 176 inferences fewer (0.71 %), the others 2 496 to 11 992 more (0.04 % at most). Measured on the way: English's 61 adposition rows were walked twice a round trip, a memberchk/2 a row (the load writes each language's ty_adp_flag/2 clause now, a table of the rows' first words for a language of more than sixteen rows, and a table by word for ty_word_class/3); the four article rows of `a` walked each row's other words at each phrase of `a` (8 280 inferences; a difference list now); a test of an interjection before every reading 4 896 (a chance now); the new clause of a clause after an adjective 7 824 in German (its flag asked first). What is left of the others' cost is the writer's test of a copula's inside adverb, 3 264 a language (two inferences a write). NOT YET: `much that ...` with a relative clause; an existential's adverb (`There is now a critical mass ...`); two adverbs after a copula's adjective (`right again now`); `Events now in process.`; `pedal`, a verb no row has; `Now that ...` and a subordinate clause alone; a stranded adposition with an agent after it (`The problem was dealt with by the board.`); `Angry at being dealt with so unequally.`; `the same as ever`; a perfect's `here` at level 2 is read back as the copula (`He has been here live.`); the interjection is not kept at level 2; `now and then` and numbers of two words (`two million`). |
| 1.161.0 | 6 931 | 86.6 % | the same reasons as at 1.160.0: of the 10 new IRs 9 have Cocolog (`When lovers prove untrue.`, a subordinate clause alone of a general subject, has none), 6 IRs of before that had none have it now (`because`, 4: `The car wouldn't start because dirt clogged the gas line.`; an indefinite subject of a subordinate clause in a tense, 2: `He behaved hypocritically by praying piously when people were watching.`, `The train derailed because a cow was standing on the tracks.` has both), and the 2 IRs of before that changed have it too (`two million`, `eleven million`). MEASURED FIRST: the thirteen items of the 1.160.0 not-done list. TEN STEPS: AN EXISTENTIAL'S ADVERB, exist(T, P, adv(M, NP)) (`There is now a critical mass of successful women to take the lead.`); at level 2 one individual's facts, never a rule (now(exist(a(dog)))). `MUCH` A RELATIVE CLAUSE'S HEAD (`Much that was dark is now quite clear to me.`); a phrase of `to` after a copula's adjective graded twice is the infinitive's only where a grade is `too`. TWO ADVERBS AFTER A COPULA'S ADJECTIVE, the back adverb's chance once more (`Things are right again now.` adj([adv(now, adv(again, right))])). AN ADVERB BEFORE A NOUN'S ADPOSITION PHRASE in a phrase alone, np_pp(NP, adv(M, pp(...))), a chance of its own after a noun's word (`Events now in process.`, `A forward child badly in need of discipline.`); at level 2 the adverb round the phrase's term (a(now(in(pl(event), process)))). A STRANDED ADPOSITION with adverbs and the agent after it, and in a passive gerund (`The problem was dealt with by the board.`, `Angry at being dealt with so unequally.`); at level 2 the active, the gerund's adposition taking its unsaid subject (ing(with(deal(someone), someone))). A SUBORDINATE CLAUSE ALONE, sub(Kind, none, Clause), in a chance, never of a subordinator that is an adposition's words too (`After full moon comes the waning moon.` is none), and `now that` a subordinator (`Now that my children are self-supporting.`); at level 2 Kind(something, Term). `BECAUSE` at level 2 as `though` (because(A, B)), and an indefinite subject of a subordinate clause in a tense an individual. THE INTERJECTION KEPT at level 2, the fact intj(M) first, said again before the first sentence. A NUMBER OF TWO WORDS, two to twelve before hundred, thousand, million or billion (`Eleven million Jews ...` np(jew, pl, eleven_million, []), where `million` read as a noun before the noun). A PRESENT VERB NO ROW HAS, the command list's, in a chance (`Boys who once pulled rickshaws now pedal pedicabs.`); and `now` no head of a noun before it (`Any day now.` read np(now, sg, any, [n(day)]), wrong, and reads none now), `live/1` a verb at level 2 (`He lives here.` was said back `He is here live.`). Each language's bench: English 3 264 inferences more (0.02 %, the new test after a noun before a noun, two a write of one), the other five none; a test at each noun read cost 0.4 % to 0.8 % in every language before it moved into the reading of a noun before a noun, and the chance of an adverb before an adposition phrase read `over and over again in the text` again for 4.3 million inferences before it asked for a noun's word first. NOT YET: a clause or an adverb after `than` or `as` (`His boy is taller than he is.`, `Came earlier than I expected.`, `the same as ever`, `as tall as ever`); `the same` as a predicate; `pedal` and verbs like it come back as nouns of relation (`Boys are pedicabs' pedals.`); `Perhaps a million dollars are at stake.`; a subordinate clause alone of a general subject has no Cocolog; the subordinate clause first with no comma (`When the tide came in I was a maroon out there.`); 129 IRs have no Cocolog (copulas of the present 15, phrases of np_pp 9, `when` 6). |
| 1.162.0 | 6 960 | 87.0 % | the same reasons as at 1.161.0: of the 26 new IRs 25 have Cocolog (`She must have seen him but she gave no sign of acknowledgment.`, an object of `no` in a clause of the past, has none), 4 IRs of before that had none have it now (a quantified object of a rule's subject: `A laundry truck stops by every week.`, `Every hour a train goes past.`, `A totalitarian regime crushes all autonomous institutions in its drive to seize the human soul.`, `Familiar ordinary objects found in every home.`), the 3 IRs of before that changed have it too (`The exam looked deceptively easy.`, `Prices remained flat.`, `Feeling only so-so.`: an adjective after a linking verb, sc(adj(...)), where it was an adverb), and `Objections were voiced on every hand.` (its IR the same, the adjective `voiced`) says voiced(...) where it said the passive voice(someone, ...), so its way back is the same sentence. MEASURED FIRST: the 1.161.0 not-done list (`pedal` done: `Boys who once pulled rickshaws now pedal pedicabs.` comes back with the verb), then the lines no reading read. SEVEN STEPS: AN ADPOSITION PHRASE FIRST WITH NO COMMA, a chance right after the plain read (ty_fpp_chance/7: the longest phrase first, put after the clause's words, kept where it is the clause's last adjunct or the top of a copula's predicate; `After the Civil War he was a free man.`, `In the ninth century the Vikings began raiding the Anglo-Saxons in Britain.`, `After that day she never trusted him again.`); a subordinator that is an adposition's words too is a subordinator only before a subject pronoun. A VERB'S FORM NO ROW HAS, in any tense, of a verb of the command list no row has (ty_rvf_chance/3: the template's own conjugation makes its forms for the read alone, the class ty_class_when/4 picks; `He jotted a note in the margin.`, `We kayaked down the river.`, `Alcohol etiolates your skin.`, `The soup was spicily flavored.`), kept where the IR has the verb with a subject, and written the same way. A MODAL BEFORE THE PERFECT, modal_perfect(M) of could, may, might, must and should, and conditional_perfect of would (49 English rows; `The carpenter should have used his tape measure.`, `An unoffending motorist should not have been stopped.`); at level 2 the tense's name (should_have(...)); `May` before a tense's word is the modal, not the month. AN ADJECTIVE AFTER A LINKING VERB, ty_verb_list(L, linking_adjective, Base) (English appear, become, feel, look, prove, remain, seem, smell, sound, taste): a word that is an adjective's and an adverb's is the complement's, not before a noun's, an adjective's, an adverb's or an adposition's word, and never a grading adjective (`You look a little peaked.`, `Her body looked sapless.`). `THAN` AFTER A NOUN OF A COMPARATIVE ADJECTIVE (ty_np_than/3: `A hinny has a gentler disposition than a mule.`). `WHENEVER` is `when` (`Whenever he won we were exposed to his gasconade.`). A QUANTIFIED OBJECT OF A RULE'S SUBJECT at level 2: the object's conditions join the subject's, one rule of two variables (`A cat chases every mouse.` chase(A, B) :- cat(A), mouse(B); `Every boy sees no dog.` is_not(see(A, B)) :- boy(A), dog(B)). Each language's bench: fewer inferences than at 1.161.0 in all six (English 2 760, Spanish 8 336, Italian 7 056, Persian 2 640, French 9 600, German 3 768). Measured on the way: the first cut of the adposition phrase's chance stood late in the chain and passed the measure's limit of 4 000 000 inferences a line, and backtracked into every reading (1.7 billion inferences) before a once/1; a subordinator's chance before an article read `After the Civil War ...` for 1.9 million inferences more; the first cut of the verb's chance read `antics`, `Stuccoed` and `Hypertrophied` as verbs (now a subject and the next word are asked), and `reincarnated to appeal` as pp(to, a verb's noun); the first linking rule read `only` and `right` as complements; a test of the place before the adverb's test cost every bench before it moved after it. NOT YET: a clause or an adverb after `than` or `as` (`His boy is taller than he is.`, `the same as ever`); `the same` as a predicate; `Perhaps a million dollars are at stake.`; a subordinate clause alone of a general subject has no Cocolog; a subordinate clause first with no comma (`When the tide came in I was a maroon out there.`); a quantified noun phrase in an existence's adposition phrase (`There are six lines in every stanza.`); a rule of two variables is said back as a general sentence; 120 IRs have no Cocolog (a determiner 28, a phrase 13, an object 13: an infinitive object 8, a relative clause of a general head 7). |
| 1.163.0 | 6 989 | 87.4 % | the same reasons as at 1.162.0: of the 20 new IRs 15 have Cocolog (the five that have none: a noun's clause in a copula's noun phrase, a denied clause in a noun's clause twice, `There is no guarantee that they are not lying.`, `He has an idea that we don't like him.`, a joined subject in one and an indefinite subject in an adjective's clause), 14 IRs of before that had none have it now (`every` in a phrase's adposition phrase: `There are six lines in every stanza.`, `The increasing parcellation of land with every generation.`; a subordinate clause alone of a general subject: `When lovers prove untrue.`; an object joined by `or`: `Drive a car or bus.`; `some` with a possessor or a phrase: `They demanded some proof of my sincerity.`; a passive with no subject: `Was censured for unprofessional conduct.`); 0 IRs lost, 0 changed, 0 Cocolog lost. 111 IRs have no Cocolog (a determiner 23, a phrase 13, an object 11, a relative clause 10). MEASURED FIRST: the 1.162.0 not-done list, then the lines no reading read. NINE STEPS: A COPULA'S FRONT AND BACK ADVERB ROUND A NOUN PHRASE OR AN ADPOSITION PHRASE, in the mass chance and the WordNet noun's chance too (`Perhaps a million dollars are at stake.`, `I was a maroon out there.`), a back adverb of two words the template's phrase_adverb list alone; A SUBORDINATE CLAUSE FIRST WITH NO COMMA takes it too (`When the tide came in I was a maroon out there.`). THE SAME: ty_adjective_list(L, definite, Bases), the article written before the adjective and an adverb before the article (`His attitude is the same as ever.`, `His attitude is always the same.`), and `one and the same` a phrase adjective. NEITHER ... NOR AND EITHER ... OR, ty_correlative/3 rows before two adjectives or adverbs (`The dog is neither big nor black.`, `either psychologically or physically`). AN ADJECTIVE'S CLAUSE, ty_adjective_list(L, clause, Bases) and the result list's `so` (`Glad that they succeeded.`, `So dirty that it smells.`, `The buzz of excitement was so great that a formal denial was issued.`). A NOUN'S CLAUSE, ty_noun_list(L, clause, Bases), in a chance (`He had the attitude that work was fun.`). A CLAUSE AS A COPULA'S PREDICATE (`The saving grace for both developments is that they are creating jobs.`). AN EQUATIVE OR A COMPARATIVE ALONE (`As unperceptive as a boulder.`, `Taller than his brother.`, which read `tall` as a noun). At level 2 every one of them has its form and its way back, and a rule of two variables comes back as its sentence of `every` and `no`. |
| 1.164.0 | 7 006 | 87.6 % | the same reasons as at 1.163.0: of the 14 new IRs 13 have Cocolog (`Life is more than the pursuance of fame.`, `more than` as a predicate, has none), 4 IRs of before that had none have it now (a denied clause in a noun's or an adjective's clause: `He has an idea that we don't like him.`, `There is no guarantee that they are not lying.`, `It is plain that he is no reactionary.`; `He thought of answering with the truth but he knew they wouldn't believe it.`); 0 IRs lost, 5 changed (a noun's clause where a relative clause was read: `There's slight chance that it will work.`; a gap in an infinitive's object where `to` was an adposition, 3: `... the conclusions he wished to draw.`; `good enough` graded where it was one word), 0 Cocolog lost. 108 IRs have no Cocolog (a determiner 23, a phrase 13, an object 11, a relative clause 10, a clause 9). MEASURED FIRST: the 1.163.0 not-done list, then the next lines. THAN WITH A CLAUSE (`His boy is taller than he is.`, the echo of a copula or an auxiliary; `The car was faster than we expected.`). A NOUN'S CLAUSE DENIED or in a copula's noun phrase, and a noun of the clause list before `that` and a statement of its own (`He has the feeling that she won.`, where a relative clause was read). A GAP IN AN INFINITIVE'S OBJECT, asked only where a verb that takes an infinitive stands right before `to` (`The gizmo that you will want to use is new.`). `VIA`, `PER` and `FROM UNDER`. AN EXCLAMATION of the template's new ty_exclamation(L, Words) (English `how`): an adjective and the copula's echo (`How dull and dreary the world is.`), or an adverb and its statement (`How cunningly the ... dress ... fitted her perfect figure.`). `WHY` AND `HOW` as question words of an adjunct, in a question and after a verb that takes a question (`He wondered why it happened.`). A QUANTIFIER PRONOUN'S ADJECTIVE where an adverb before the verb was read (`Everything bad happened to him.`, `Something good happened.`). `ENOUGH` AFTER AN ADJECTIVE, of the template's new after_grade list, with an infinitive too (`The device is small enough to wear on your wrist.`). At level 2 an exclamation is how round its atoms, a question of `why` or `how` the term why(Atom), `enough` a grade. |
| 1.165.0 | 7 022 | 87.8 % | the same reasons as at 1.164.0: of the 17 new IRs 16 have Cocolog (`He ungrudgingly agreed to pay for everybody's dinner when the guests found themselves without cash.`, a possessor of `every` in an infinitive under a subordinate clause, has none); 0 IRs lost, 0 changed, 0 Cocolog lost. 109 IRs have no Cocolog (a determiner 23, a phrase 13, an object 12, a relative clause 10, a clause 9). MEASURED FIRST: the 1.164.0 not-done list, then the next lines, the unread lines asked with one word taken out at a time (516 of the 886 read so). AN ADVERB AS A COPULA'S PREDICATE, of the template's new list ty_adjective_list(L, predicate, Bases) (English here, there, out, up, down, ...), read as an adjective of its own word in a chance of its own, as `away` and `home` are adjectives of the lexicon (`The runner was out on a play by the shortstop.`, `It was off to a good start.`). AN ADVERB MADE OF AN ADJECTIVE, of the template's new row ty_adverb_ending(L, Pairs) (English [y-ily, ic-ically, le-ly, ''-ly]), where no row has the word (`hollowly`, `jocularly`, `neurobiologically`, `interdepartmentally`). A QUANTIFIER PRONOUN OF ONE WORD AS A POSSESSOR (`Excuse someone's behavior.`). A QUANTIFIER PRONOUN'S SHORT FORM (`Everything's fine.`). THE FRONT ADVERB'S CHANCE before the future or a modal's copula (`Then you'll be rich.`). AN ADVERB BEFORE A CLAUSE OBJECT in a chance of its own (`Hoped secretly she would change her mind.`; 1.164.0's reading of it at every clause object cost a line). A cost of each read made smaller: ty_meant//3 works out the words around a word only where its memo has no answer (-546 452 inferences in English's bench, -1 081 640 in Spanish's), and one line read past the measure's limit before is read under it now, with the reading of 1.164.0's reader, which is wrong (`Darting eyes looking sidelong out of a wizened face.`, the gerund of dart). |
| 1.166.0 | 7 034 | 87.9 % | the same reasons as at 1.165.0: of the 13 new IRs 12 have Cocolog (`It is said that opposite characters make a union happiest.`, a superlative as an object's complement under a clause, has none); 0 IRs lost, 2 changed, both better (`Her street name is Bonbon.` name('Bonbon'), `the longest unguarded border` [adv(most, long), unguarded]), 0 Cocolog lost, 6 changed: a superlative's predicate is named as a comparative's (most_persuasive where most(persuasive(...)) was said). 110 IRs have no Cocolog (a determiner 23, a phrase 13, an object 12, a relative clause 10, a clause 10). MEASURED FIRST: the 1.165.0 not-done list, then the next lines, the unread lines asked with one word taken out at a time (508 of the 869 read so). AN ADVERB OF A VERB WRITTEN INSIDE ITS WORDS: an adverb of the template's inside list (and since 1.166.0 `then`) that is a statement's first adjunct is moved before a verb of one word or after the first of two, where the words read back as the IR (`He never refused a dare.`, `They have never coexisted.`, where `They have coexisted never.` was written), and any adverb of a clause whose object is a clause (`He secretly hoped that she would change her mind.`); the first adverb written marks the sentence, so a sentence with none asks nothing more. A SUPERLATIVE OF ONE WORD, a second ty_comparative/4 row (English most: `the deepest values`, `darkest`, `the rarest stones`, `happiest`). AN ADVERB BEFORE A PAST VERB WITH NO SUBJECT, in a chance of its own that keeps only such a clause (`Highly influenced by his teacher.`, `Linearly polarized radiation.`), written back after the verb (`Influenced highly by his teacher.`) unless the object is a clause: the IR does not say where the adverb stood, and `Took the joke well.` stays as it was written. A LAST ADVERB AFTER A COMMA, in a chance of its own (`He sat down again, restively.`). A NAME AS A COPULA'S PREDICATE and so as an object's complement (`His home is New Jersey.`, `They called him John.`). NO ADVERB OF `HAVE` THAT IS A PARTICIPLE (`They have left.`). THE DAYS OF THE WEEK as nouns of time with their capitals (`every Sunday`; `Black Friday` stays a name). |
| 1.167.0 | 7 045 | 88.1 % | the same reasons as at 1.166.0: the 11 new IRs all have Cocolog, and one of them is a wrong reading (`Even firing at close range he missed.`, a relative clause of no marker after `range`: 1.166.0 reads `Firing at close range he missed.` so, and with a comma both read the phrase before the statement); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 110 IRs have no Cocolog, the same 110 as at 1.166.0 (a determiner 23, a phrase 13, an object 12, a relative clause 10, a clause 10). MEASURED FIRST: the 1.166.0 not-done list, then the next lines, the unread lines asked with one word taken out at a time (498 of the 856 read so) and under a larger limit (16 read between 4 and 12 million inferences, 54 not under 12 million: a statement's parse is what costs). A PLACE'S OR A TIME'S ADVERB AFTER A WORD OF THE PREDICATE LIST, a word of that list or of the template's new list ty_adjective_list(L, after_place, Bases) (English today, yesterday, tomorrow, tonight, now, again): read in the predicate adverb's chance with that last adverb taken off where the words read nothing with it, the adverb grading the predicate (`The stock market is down today.` adj([adv(today, down)]), `You shouldn't be up here.`, `The book is here now.`), and written after the word, where `is today down` was written. `A BILLION` AND `A ZILLION` as articles of a count (`A zillion people were there.`); level 2 counts them as it counts the other numbers. NOUNS OF NO SINGULAR (`clothes`, `scissors`, `tongs`, `surroundings`, `earnings`, `tidings`: `The clothes were dry.`, `The clothes were hung severally.`), rows of english.pl, which the import leaves out of english-nouns.pl. A COMMAND FIRST where the first word is a verb's and the second an article's: the command is read first, and every other reading only where it reads nothing (`Graft the cherry tree branch onto the plum tree.` took 5.2 million inferences, past the measure's limit, and takes 2.0 million now; `Tamp the coffee grinds in the container to make espresso.`). The test is made once a read, and with the name's and the quantifier pronoun's flags written in place the bench of each language is 3 264 inferences less than at 1.166.0. AN ADVERB BEFORE A GERUND, the gerund's first adjunct (`He was on trial for allegedly murdering his wife.`, `Geologically speaking, this area is extremely interesting.`), written after the gerund and its object (`Speaking geologically, ...`). NOUN PHRASES JOINED AFTER `THERE` take the number of the first, and the plural too (`There was too much anger and disturbance.`, `There is a cat and a dog.`, `There were a cat and a dog.`). |
| 1.168.0 | 7 053 | 88.2 % | the same reasons as at 1.167.0: of the 10 new IRs 8 have Cocolog (`There is more than a sufficiency of lawyers in this country.`, `more than` before an existence's noun phrase, and `Men of the choleric type take to kicking and smashing.`, a possessor of a generic noun phrase, have none); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 112 IRs have no Cocolog (a determiner 23, a phrase 14, an object 12, a relative clause 10, a clause 10). MEASURED FIRST: the 1.167.0 not-done list. A COMPARATIVE ADVERB AND `THAN`: an irregular comparative, or the first row's comparative of one word of an adjective's word, takes `than` after it as an adjunct of its own (`He came earlier than I expected.` [adv(earlier), pp(than, cl(...))]); not a row's own adverb `more` or `less`, which before a noun phrase is the object's (`They offer more than one hundred channels.`). `THAN` AFTER A NOUN PHRASE WITH A COMPARATIVE, an adjective's or a determiner's (`more eclat than he really deserved`, `worse things than cheating and lying`, `Found himself saddled with more responsibility than power.`), and at level 2 a clause after `than` (than(T, that(Atom))). `LESS`, a third ty_comparative/4 row of no short adjective and no ending (`less important than his`), named less_important at level 2. `MORE THAN` BEFORE AN EXISTENCE'S NOUN PHRASE, which takes that noun phrase's number (the IR alone). A DENIED INFINITIVE AND A DENIED GERUND (`It is inconvenient not to have a telephone in the kitchen.`, `A convenient excuse for not going.`), is_not(...) inside to(...) and ing(...) at level 2. A FRONT ADVERB BEFORE A DENIED COPULA (`Often drugs and crime are not dissociable.`), read as the adverb grading the denial and its adjective (adj([adv(often, adv(not, dissociable))])), and at level 2 often(is_not(...)). THE NOUNS OF QUANTITY, the template's new list ty_noun_list(L, quantity, Nouns) (English handful, number, lot, couple, majority, minority, host, multitude, bunch, dozen, variety): `of` after one of them in the singular with no article of its own takes the plural verb (`Only a handful of responses were received.`). GERUNDS JOINED inside an adposition's object, every item a gerund (`take to kicking and smashing`, `worse things than cheating and lying`). NO EMPHATIC REFLEXIVE AFTER A BARE NOUN: `Found himself saddled with more responsibility than power.` read `found` as a mass noun and `himself` as its emphatic reflexive, and reads find and its object's complement now. Cost: each language's test of an article is a clause of its own, made at load, so each language's bench is fewer inferences than at 1.167.0 (English 126 576 fewer, Spanish 76 608, Italian 37 440, Persian 115 200, French 7 904, German 227 136). |
| 1.169.0 | 7 066 | 88.3 % | the 6 new IRs all have Cocolog, and 7 IRs of 1.168.0 have Cocolog now; 0 IRs lost, 0 changed, 0 Cocolog lost, 1 changed (`A high level of care is required.` is a rule now, required(A) :- level(A), high(A), of(A, care), as a generic subject's is; it was an individual's facts). 105 IRs have no Cocolog (a determiner 21, a phrase 14, an object 12, a relative clause 10, a clause 10). 17 more IRs are written into English (7 148). MEASURED FIRST: the 1.168.0 not-done list, then the next lines, the unread lines asked with one word taken out at a time (484 of the 835 read so). `NO` BEFORE A COMPARATIVE, the template's new list ty_adjective_list(L, comparative_denial, Words) (English no): such a word grades a comparative alone (`He was no heavier than a child.` adj([ap(adv(no, adv(more, heavy)), pp(than, ...))]), `A lesser-known but no less skillful composer.`), and level 2 denies the comparative's predicate (is_not(past(heavier(he, a(child))))). `NONE OF` at level 2 is `no` over the group's members: `None of her sisters would betray her.` is_not(conditional(betray(A, she))) :- one_of(A, of(pl(sister), she)), and said back. A GENERIC SUBJECT'S POSSESSOR is a condition of the rule's variable, of(A, Possessor), where through 1.168.0 the rule was refused (`Men of the choleric type take to kicking and smashing.`, `Lilies of the valley are racemose.`, `Details of the plan remain sketchy.`), and said back as the plural possessed. A CAPITAL WORD AFTER AN ADJECTIVE'S WORD is read in small letters as after an article (`A stiff-necked old Boston brahmin.`), and the chance of an adjective before a name reads the words with their capital words in small letters too (`An extensive Roman settlement in northwest England.`). `AN` BEFORE A CHANCE'S NOUN as `a` (`He took the dogs for an airing.`). A CHANCE'S NOUN BEFORE A NOUN IS WRITTEN (`A unique dining experience.`, `The arbor provided a shady resting place in the park.`, `A malfunctioning valve.`): the writer made the noun's row for a head alone, and a line so read had no English. One wrong reading gains Cocolog: `He is no better today.` reads `today` as a noun of `no` (np(today, sg, no, [better])), as at 1.168.0. One gain reads an old wrong shape: `The pope must speak ex cathedra for an encyclical to be infallible.` says the pope infallible, as `for a dog to be happy` says the subject happy. Cost: ty_coord_flag/2 and ty_cmp_flag/2 are written in place in ty_read_bases/6, so each language's bench is fewer inferences than at 1.168.0 (English 3 264 fewer, Spanish 3 520, Italian 3 264, Persian 3 264, French 3 264, German 3 264). |
| 1.170.0 | 7 089 | 88.6 % | of the 21 new IRs 20 have Cocolog (`The obliging waiter was in no hurry for us to leave.` has none, determiner(no)), and 3 IRs of 1.169.0 have Cocolog now (`to be` and an indefinite noun phrase with adjectives in an infinitive: `She was too disorganized to be an agreeable roommate.`, `Her sense of humor has to be a saving grace.`, `When he downloaded the free game it turned out to be a trojan horse.`); 0 IRs lost, 2 changed, 0 Cocolog lost, 2 changed, both right now (`Even firing at close range he missed.` is the participle's phrase before the subject, where 1.169.0 read a relative clause of no marker after `range`; `The pope must speak ex cathedra for an encyclical to be infallible.` says the encyclical infallible, where 1.169.0 said the pope). 103 IRs have no Cocolog (a determiner 22, a phrase 14, a relative clause 10, a clause 10, an object 9). 21 more IRs are written into English (7 169). MEASURED FIRST: the 1.169.0 not-done list, then the next lines. `, THOUGH` AT THE END: `though`, a second word of the template's list ty_adjective_list(L, after_grade, Words), grades a copula's adjective after a comma too (`It might be unpleasant, though.` adj([adv(though, unpleasant)])), the chance of a comma and an after-grade adverb at the end taking the comma off, and the writer writes it after the adjective (`It might be unpleasant though.`), never before it. A PARTICIPLE'S PHRASE BEFORE THE SUBJECT WITH NO COMMA, a chance of its own after the phrase's: where the words read nothing else, the first or the second word is in -ing and a subject's pronoun stands after a word later, the comma is put after that word and only a dep(P, Main) is taken (`Even firing at close range he missed.`, `Firing at close range he missed.`); a gerund alone whose last adjunct's object is a relative clause of no marker with a pronoun's subject is refused (ty_ger_zrel/3). FOR + A NOUN PHRASE + AN INFINITIVE, the template's new list ty_adjective_list(L, infinitive_subject, Adpositions) (English for): the noun phrase is the infinitive's subject, clause(V, infinitive, pos, NP, O) (`The obliging waiter was in no hurry for us to leave.`, `It was time for her to go onstage.`), where the infinitive has an object or the noun phrase is a pronoun (`An insatiable demand for old buildings to restore.` keeps the noun phrase and its infinitive); level 2 says it to(Atom) of the noun phrase. `THOSE` + A PARTICIPLE, a relative clause of no marker (`those qualified by adverbs`, `those pertaining to the same case`). A NAME BEFORE A NOUN, n(Name): a capital word whose small letters are no word of the language (`A glossy TV series.`, `the Lamaze method`, `The Lorentz force`), asked only where the pass's gate finds such a word before a noun (''), and nn(Name, Noun) at level 2. AN ADPOSITION WITH NO OBJECT AT A RELATIVE CLAUSE'S END (`They explored every avenue they could think of.`). A NOUN OF QUANTITY'S PLURAL VERB IS WRITTEN (`Only a handful of responses were received.`, written with `was` through 1.169.0). `TO BE` AND AN INDEFINITE NOUN PHRASE WITH ADJECTIVES IN AN INFINITIVE at level 2, and(Noun, Adjective, ...) said of the subject (`too disorganized to be an agreeable roommate`, 3 lines). TWELVE NOUNS OF THINGS (butter, cape, curl, dam, dispenser, pool, pork, rate, rent, rental, shovel, sty), rows of english.pl: the vocabularies made them animate by another meaning of the word in another language, and `She can drink skimmed milk but should avoid butter.` had no reading. Tried and taken back: a copula's adposition phrase with a gap (`the danger they were in`) cost English's bench 28 692 inferences. Cost: ty_subord_flag/2 is written in place in ty_read_bases/6, so each language's bench is fewer inferences than at 1.169.0 (English 1 632 fewer, Spanish 1 760, Italian 1 632, Persian 1 632, French 1 632, German 1 632). |
| 1.172.0 | 7 102 | 88.8 % | the 5 new IRs all have Cocolog (a command verb's particle: `Spin out a visit.`, `Whiff out a prayer.`, `Scoop out a melon.`; `one` after an adjective: `He pulled a fast one and got away with it.`, `The finished bookcase costs much more than the unfinished ones.`), and 8 IRs of 1.171.0 have Cocolog now (a name alone: `The Continental Congress.` exist(the_continental_congress), `The Latin Quarter.`, `The Gallic Wars.`; a denied existence with an adposition phrase in a tense: `There was no occasion for complaint.`; an infinitive's object with a relative clause: `They wanted to repeal all the legislation that imposed economic controls.`; clauses joined with one subject: `The artificial hip joint luxated and had to be put back surgically.`; an indefinite noun phrase after `rather than`: `Irrigation by gravitation rather than by pumps.`, `A concern with outward beauty rather than with inward reflections.`); 0 IRs lost, 0 changed, 0 Cocolog lost, 1 changed, right now (`The girls were well turned out and smart.` says smart(the(pl(girl))), where it said smart(someone)). 95 IRs have no Cocolog (a determiner 21, a phrase 12, a relative clause 10, a clause 10, an object 8). 5 more IRs are written into English (7 174). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.171.0 not-done list, then the next lines of the 16 000. A COMMAND VERB'S PARTICLE, a chance of its own after the chance of a verb's form: a form of a verb of the command list no row has before a particle's word is a verb of the two for the read alone (`Crank up the engine.` clause(crank_up, ...), `He souped up the old cars.`); before the verb-form chance it took `The big ship wharfed in the evening.` as wharf_in. A PHRASAL ROW'S OTHER OBJECT: a row of `object` or `none` gets a row of the other kind beside it for the read alone (`The carpet rolled out.`, `The machine punched out metal circles.`), never in an infinitive's own clause; the writer keeps such words only where they read back as the IR (`The plane touched down the dog.` reads as a phrase). `ONE` AFTER AN ADJECTIVE OR `THE`, the template's new list ty_noun_list(L, pro_form, Words): a noun of the WordNet noun's chance though an article's word (`Trade in an old car for a new one.`); no noun before a noun (`Just one remove from madness.`), no bare or demonstrative one. A FLOATING `ALL` AFTER A SUBJECT PRONOUN, read as `all of` + the object pronoun (`They all left.` part(all, pron(3, pl, _))). `ALL` BEFORE A SINGULAR OBJECT reads where the noun is no noun of time and no adjective's word. A QUANTIFIER PRONOUN WITH AN ADPOSITION PHRASE (`Everyone in the office laughed.`). AT LEVEL 2: an indefinite noun phrase joined by `or` is or(a(T1), a(T2)); every, each or all before a possessed noun or an adposition phrase is a rule; clauses joined with one subject share it (not a generic plural), and after a passive an active past of no object is the passive's second participle (`The enemies were impaled and left to die.`); a name alone is exist(Name); a denied existence looks through its tense; an infinitive's object passes its relative clause out; a copula's `a technical one` says the adjectives alone. COST: German's `das`, an article's word of a case row, was a pronoun of the adjectives' test, and '$ty_qp_adj'/3 asks the case rows now; two calls less a read in ty_read_bases/6: each language's bench is fewer inferences than at 1.171.0 (German 136 272, Spanish 3 552, the others 3 264). |
| 1.173.0 | 7 120 | 89.0 % | the 6 new IRs all have Cocolog (`not` before a subject of `all`: `Not all experimentation is done in laboratories.` is_not(in(done(all(experimentation)), ...)); a bare noun of a person or an animal after `of`: `A can-do kind of person.`, `He believes in the ultimate perfectibility of man.`, `She has the makings of fine musician.`, `A coat of seal.`; `Any rotating body has an angular momentum about its center of mass.`), and 12 IRs of 1.172.0 have Cocolog now (`no` and `any` before `of` or an adposition phrase: `No sound explanation for his decision.`, `By no stretch of the imagination.`, `Any variation in his routine was immediately reported.`; a denied noun phrase with adjectives, one atom named by its words: `Self-confidence is not an endearing property.` is_not(endearing_property('self-confidence')), `The contest was no world-shaking affair.`; `every` and `all` in an infinitive's object: `He wanted to save her life at all cost.`; a reflexive in an infinitive: `A reluctance to commit himself.`); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 83 IRs have no Cocolog (a determiner 13, a phrase 12, a relative clause 10, a clause 10, a predicate 7, an object 7). 6 more IRs are written into English (7 180). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.172.0 not-done list, then the next lines of both. `NOT` BEFORE A SUBJECT OF `ALL` OR `EVERY`, the template's new predeterminer kind not (English `not`): not(NP) where a subject stands, the clause positive (`Not everyone agrees.` clause(agree, present, pos, not(qp(every, person)), none)); at level 2 the statement of them all denied, the subject all(T) of the noun phrase, everyone or everything (is_not(agree(everyone))), and back with `not` where the plain denial does not read back. A BARE NOUN OF A PERSON OR AN ANIMAL AFTER `OF`, in the pass of a bare noun after a possessor's word (`A breed of dog.`, `The nature of man.`), in a language that writes no noun before a noun after it with a word (not Spanish, Italian or French, whose `una casa grande de perro` is n(perro)), never the head of a relative clause of no marker (`the area of teacher training concerned with ...`). AT LEVEL 2: `someone` and `something` with an adposition phrase are the one individual, the phrase a fact of it (`Someone in the audience coughed.`); a generic subject with an adposition phrase is a rule, in a second pass where no reading has a form (`A dog in the garden barks.` bark(A) :- dog(A), in(A, the(garden))); `no` and `any` before `of` or an adposition phrase; a phrase of `no` alone says what `There is no ...` says; a denied noun phrase with adjectives is one atom named by its words (`He is not a good swimmer.` is_not(good_swimmer(he))), no comparative among them, and back; `every` and `any` in an infinitive's object; a reflexive object of a rule's variable is the variable (`Every man loves himself.` love(A, A) :- man(A)), and back as `himself`, `herself` or `itself` by the noun's class; `matter` after an article is a noun (`It is all a matter of degree.`); a plural name alone is said back without `exists` (`The Punic Wars.`). COST: three flag helpers and live mode's topics written in place in ty_read_bases/6 and ty_read_words/7: each language's bench is fewer inferences than at 1.172.0 (Spanish 6 912, Italian and Persian 6 528, French 6 144, German 3 036, English 1 632). |
| 1.174.0 | 7 128 | 89.1 % | the 3 new IRs all have Cocolog (two objects of a verb of no two-objects row, a personal pronoun first: `Riddle me a riddle.` imperative(riddle(you, i, a(riddle))), `The fierce thunders roar me their music.`; a conjunction first: `But there is always the famous example of the Smiths.` conj(but), always(exist(...))), and 5 IRs of 1.173.0 have Cocolog now (`such` before a mass noun: `Such erratic behavior was out of the way for him.` such(erratic(behavior)), `Mouths which speak such foulness must be cleansed.`; `that` with an adposition phrase: `That escape from the consequences is possible but unattractive.`; logic_readings/3's second pass in logic_read/3: `Aircraft in the Mideast are on air alert.` on(A, air(alert)) :- aircraft(A), in(A, the_mideast); and a wrong shape of the IR, `Your willingness after these six arduous days to remain here.`, its infinitive after `days`); 0 IRs lost, 0 changed, 0 Cocolog lost, 11 changed, all right now: everyone, everybody, no one and nobody are a variable with the condition person(A) (`No one can live forever.` is_not(can(forever(live(A)))) :- person(A), `Everyone contributed to the pool.`), where they were a variable of no condition. 78 IRs have no Cocolog (a phrase 12, a relative clause 10, a clause 10, a determiner 9, a predicate 7, an object 7). 3 more IRs are written into English (7 183). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.173.0 not-done list, then the next lines of both. TWO OBJECTS OF A VERB OF NO SUCH ROW, a chance of its own (ty_ioc_read/7): a verb's word before a personal pronoun of the object role reads with a two-objects row for the read alone, kept where the IR's io/2 has that verb and the pronoun first, never a pronoun's word that is a possessive's word too (`Her love of music remains her one saving grace.`), and the writer the same. A CONJUNCTION FIRST, a chance after the interjection's: `and`, `but` or `or` before a statement is lead(Kind, IR), written back with its word first; at level 2 the fact conj(Kind) first, said again before the first sentence. A TIME PHRASE OF EVERY OR EACH IS NO SECOND OBJECT AND NO OBJECT'S COMPLEMENT (ty_time_pred/2), so the time's chance reads it as a time (`He read a book every night.` at_time(..., A) :- night(A), where it was a second object), and with the gerund's flag too where the words read nothing without it (`He read a chapter every night before falling asleep.`). AT LEVEL 2: every, no and any before a kind of person are a variable with person(A), and before a kind of thing none; a rule of person(A) alone, or with one adposition phrase, is said back with everyone or nobody (`Everyone in the house slept.`); three arguments of any verb whose second is a pronoun's constant are two objects; a reflexive of a rule's variable is herself for a noun of a woman (`Every girl admires herself.`); such(T) round a mass noun's constant; `this` and `that` with an adposition phrase; a copula's noun phrase with plain adjectives in a `that` clause is one atom named by its words (`He said that the plan was a good idea.`); a noun before a noun of relation; logic_read/3 takes logic_readings/3's second pass where no reading has a form. COST: the memo of a word's meaning is a list asked by memberchk/2, no AVL tree, and the context keeps the number of its words, so each language's bench is fewer inferences than at 1.173.0 (English 1 056 234, Spanish 1 248 320, Italian 898 608, Persian 802 636, French 786 592, German 906 122: 3 to 6 %). |
| 1.175.0 | 7 131 | 89.1 % | of the 4 new IRs 3 have Cocolog (a copula after an adposition phrase: `Among our robotic devices is a vacuum cleaner.` copula(present, pos, np(cleaner, ...), pp(among, ...)), among(A, of(pl(robotic(device)), we)) :- cleaner(A), nn(vacuum, A); and two lines whose reading the bench's savings bring under the measure's limit: `Every day he had a new alibi for not getting a job.` (4.1 million inferences at 1.174.0), and `Counter conditioning lies behind many of the procedures used in behavior therapy.`, a wrong reading, `lies` a noun and `used` the verb; `The court found divestiture to be necessary in preventing a monopoly.` has none); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 79 IRs have no Cocolog (a phrase 12, a relative clause 10, a clause 10, a determiner 9, a predicate 7, an object 7). 4 more IRs are written into English (7 187). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.174.0 not-done list, then the next lines of the 16 000, the unread lines asked with one word taken out at a time (the first 400 unread). THE ARTICLE BEFORE A COMPARATIVE OR A SUPERLATIVE in a copula's predicate or an object's complement, the(adv(M, A)), M a ty_comparative/4 row's adverb, alone or with an adposition phrase, ap(the(adv(M, A)), PP): `She is the smartest.`, `The Eurasian landmass is the largest in the world.`, `He is the most honest.`, `Natural childbirth is considered the safest for the baby.`, written with the article, where `She is smartest.` stays adv(most, smart); level 2 looks through the mark (smartest(she)). A COPULA AFTER AN ADPOSITION PHRASE, a chance of its own: the words after the copula first, then the copula and the phrase, kept where the reading is a positive copula of that phrase (`Among his gifts is his capacity for true altruism.`), written in that order. A SECOND PLURAL, the template's new list ty_noun_list(L, second_plural, [Noun-Word]) (English person-persons: `Stateless persons.`), written with the noun's own plural. `NO` WITH A COMMA, an English interjection row (`No, you are wrong.` intj(no, ...)); `No dog barks.` keeps its determiner, and `yes` is no such row (`Yes,` before a positive clause is an answer, and the answers refuse it before a negative one). `TO SCHOOL` WITH A TIME PHRASE: the chance of a bare noun of an adjective's word reads again with the time's flag where the time's chance holds (`He walked to school every morning.`), and a verb that is a noun too is no infinitive whose object is a time phrase of every or each, or whose adjuncts are times alone (`He went to bed every night.`). `MAY` BEFORE AN ADVERB is written small (`The rain may still come.`, written `May` through 1.174.0). COST: a link of a kind no ty_linked/5 row names is a clause of its own a language and a kind, made at load, and ty_verb_row/6 asks one test where it asked two: each language's bench is fewer inferences than at 1.174.0 (English 547 186, Spanish 1 217 064, Italian 722 112, Persian 327 816, French 542 384, German 529 800). |
| 1.176.0 | 7 133 | 89.2 % | the 2 new IRs both have Cocolog (`too much` at the end, one adverb: `He talked incoherently when he drank too much.` when(past(incoherently(talk(he))), past(too_much(drink(he)))); a quantifier pronoun with an infinitive in an existence: `He had no sons and there was no one to carry on his name.` exist(past, pos, np_pp(qp(no, person), inf(carry, none, [pp(on, ...)])))); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 79 IRs have no Cocolog. 2 more IRs are written into English (7 189). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.175.0 not-done list, then the next 400 unread lines of the 16 000, asked with one word taken out at a time. AN INFINITIVE OF `DO` WITH NO OBJECT: `do` takes an object in every other tense (templates/roles.pl), and in an infinitive the noun phrase before it may be its object (`He has nothing to do.`, `It is the thing to do.`, `There is much work to do.`), not with an adverb among its adjuncts (`They have the power to do good.` stays unread). A QUANTIFIER PRONOUN'S TAIL WHERE A PHRASE STANDS: an adposition phrase or an infinitive after `nothing`, `something` and the rest (`There was something in the room.`, `There was nothing to read.`, `Something to do.`), `much` an infinitive alone, and no `to` before a verb's bare noun (`no one to carry on his name` is an infinitive). `TOO MUCH` AT THE END: a phrase word may begin with `too` where it ends the words (`The professors teach too much.` adv(too_much)); `He had a drop too much to drink.` stays unread. AN ADJUNCT BEFORE AN EXISTENCE, a chance of its own: the words before `there was` read after the noun phrase where they are an adposition phrase (`In the room there was a dog.`, written `There was a dog in the room.`), after the copula where they are one adverb (`Then there was a break in her voice.`). Level 2: a quantifier pronoun's existence in the present is its clause (`There is nothing.` is_not(exist(_)), `There is something in the room.` exist(something), in(something, the(room))). COST: the negation's two tests of the language's negative article (ty_neg_clause/4, ty_kein_ok/1) are a clause a language made at load, and an infinitive's object a clause of its own: each language's bench is fewer inferences than at 1.175.0 (English 24 916, Spanish 56 416, Italian 34 656, Persian 19 344, French 6 336, German 5 308). |
| 1.177.0 | 7 139 | 89.2 % | of the 7 new IRs 6 have Cocolog (a length of time: `He seldom got three square meals a day.` past(at_time(seldom(get(he, ...)), a(day))); an adjunct between two commas: `He believed, naively, that she would leave him her money.`, `My hand grasped the gun that was, miraculously, lying on the ground beside my finger tips.`, whose `lying` reads as an adjective; an adverb first beside another: `Historically they have never coexisted peacefully.`, `Too often the significant episode deteriorates into sententious conversation.`, `Even when he is sick, he works.` even(work(he)) :- sick(he)), and one is a wrong reading with no Cocolog (`People knew how to stain glass a beautiful blue in the middle ages.`: the infinitive's object read as a relative clause of a verb `age`); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. 80 IRs have no Cocolog. 8 more IRs are written into English (7 197). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.176.0 not-done list, then more unread lines of both sets. A QUESTION WORD AND AN INFINITIVE as a verb's object, q(clause(V, infinitive, pos, pron(3, sg, zero), wh(what), [])) (`He knew what to do.`, `He knew where to go.`), at level 2 the question word's function of to(...): know(he, what(to(do(someone, what)))). THE WRITER'S SECOND TRY: an adverb after the subject where the first clause writes nothing (`He never knew what to do.`, `He never told her to go.`). A TIME AFTER AN EXISTENCE'S NOUN PHRASE, np_pp(NP, time(T)), and before the existence (`There was a dog last year.`, `Last year there was ...`), at level 2 at_time(exist(...), T). A LENGTH OF TIME: an indefinite singular noun of time with no adjective is a time (`He waited an hour.`, `Wait a moment.`; `moment`, `instant` and `fortnight` are nouns of time now); a verb with an object keeps it (`He took a moment.`). AN ADJUNCT BETWEEN TWO COMMAS, one adverb or an adposition phrase, read first (`The case, then, is closed.`). AN ADVERB FIRST BESIDE ANOTHER, read last, the chain's last chance, not before an adposition and kept only where the reading holds the adverb (`Then he still came.`); both chances only in a language that reads an adjunct first. COST: the marks are searched only for a role and a place a ty_mark/5 row names ('$ty_marked'/3): each language's bench is fewer inferences than at 1.176.0 (English 146 232, Spanish 117 312, Italian 93 888, Persian 64 080, French 89 712, German 148 800). |
| 1.178.0 | 7 155 | 89.4 % | of the 17 new IRs 16 have Cocolog (a verb whose last l is doubled before -ed: `They had never travelled abroad.` pluperfect(abroad(never(travel(they)))), `He shovelled in the backyard all afternoon long.`; nouns the lexicon keeps now: `The shingles were weathered by the sun and wind.`, `She gave me a sharp dig in the ribs.`, `The houses had much ornamental ironwork.`, `Pan-fry the dumplings.`, `Crustose lichens.`), and `Merely a dull rehash of his first novel.` has none (level 2 has no form of phrase(only(NP))); 0 IRs lost, 0 changed, 0 Cocolog lost, 0 changed. One new reading is not right: `She was afraid that her bloomers might have been showing.` (`showing` read as a noun, not the progressive). 81 IRs have no Cocolog. 17 more IRs are written into English (7 214). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): more unread lines of both sets. A PASSIVE THAT KEEPS THE DIRECT OBJECT: a verb of a two-objects row ('$ty_iov'/2) in the passive takes the active's direct object after it, a noun phrase, a possessed one, a name, a quantifier phrase, a relative clause's or a joined one (`He was given a book.` clause(give, pass(past), pos, pron(3, sg, m), np(book, sg, indef, []))); an object the reading leaves open only where the participle is a two-objects verb's ('$ty_iovp'/2, noted at the load) and the word after it no adverb and no adposition (`The last of a series of BBC specials on Iran is being shown tonight.` stays a passive of no object), and not in a relative clause's passive that ends the sentence with a bare plural whose word is a finite verb's form (`The dog that was fed sleeps.`, the main clause's verb); at level 2 the active's two objects, someone the subject (give(someone, he, a(book))), said back as the active (`Someone gave him a book.`). A DOUBLED L: the template's new list ty_verb_list(L, double_l, Words) (English: 39 verbs that end in one l, `cancel` to `yodel`), and a chance after the plain read: a word of -lled or -lling of a verb of the list is read as its -led or -ling form, a capital and the punctuation kept (`He travelled.` clause(travel, past, ...)), and written as the American (`He traveled.`). WHERE AS A PREDICATE: `somewhere`, `elsewhere`, `everywhere`, `nowhere`, `anywhere`, `away`, `back`, `home`, `indoors`, `outdoors` and `overseas` are predicate words (`She must be somewhere.`, `He is home.`). `JUST` AND `MERELY` are predeterminers of `only`, and a predeterminer's words are found by the word in hand (ty_predet_words/4), not by the kind's first row alone (`Just a scratch.` phrase(only(np(scratch, sg, indef, [])))). NOUNS THE LEXICON KEEPS: `lexicon/build.pl` keeps 233 more WordNet nouns in `lexicon/every_noun.txt` (a noun whose plural is a lemma, where the plural is no noun's lemma or SemCor does not count it: `sunglass`, `canary`; a plural of other words only: `amends`), and the English import writes 121 more rows in `templates/english-nouns.pl`. COST: a role no ty_mark/5 row names is read with no mark search ('$ty_munmarked'/2, noted at the load): each language's bench is fewer inferences than at 1.177.0 (English 197 232, Spanish 191 904, Italian 151 584, Persian 51 648, French 131 568, German 167 330). ty_read_one/4's three chances of an adverb read again are a predicate of their own (ty_madv_read/5), which keeps the clause in a page. |
| 1.179.0 | 7 165 | 89.6 % | of the 6 new IRs all 6 have Cocolog (a possessive pronoun alone: `My opinion differs from yours.` from(differ(of(opinion, i)), of(one, you)), `Let them match their best athletes against ours.`, `Some people in publishing think of theirs as a glamorous medium so they copy the glitter of Hollywood.`; `half` before a noun phrase: `It took more than half my time.` past(take(it, more_than(half(of(time, i))))); `these` alone: `In modern times like these.`; `devilled`: `Devilled eggs.`), and 4 IRs of before have Cocolog now (a phrase of `merely` or `only`: `Merely a dull rehash of his first novel.`, `Only the crude vital statistics.`; an existence of `more than`: `There is more than a sufficiency of lawyers in this country.`; and `Only the very rich benefit from this legislation.`, a wrong reading of before, `benefit` a noun); 0 IRs lost, 4 changed: `Found a hopeful way of attacking the problem.` (the past of find with no subject, where it was a command of `found`), `His theory is the antithesis of mine.` (of(one, i), where `mine` was a noun), and two kept objects whose infinitive is written as an infinitive of two arguments (inf(V, O)); 0 Cocolog lost, 2 changed (the first two). 77 IRs have no Cocolog. 6 more IRs are written into English (7 220). MEASURED ON BOTH SETS of the goal (the 16 000's row is in THE GOAL'S TWO SETS): the 1.178.0 not-done list. A POSSESSIVE PRONOUN ALONE, the template's new row kind ty_possessive_alone(L, [Word], Possessor) (English `mine`, `yours`, `his`, `hers`, `ours`, `theirs`), is the possessed noun phrase whose noun the text leaves unsaid, of(Pronoun, np(one, N, def, [])) (`The book is mine.`, `Mine is red.`), read after a pronoun possessor's gate and only where such a word is next; `his`, a possessive pronoun before a noun too, stands alone only before the end, a stop mark, a copula's word or a conjunction's (`His professed intentions.` keeps its noun phrase); `mine` is still a noun after a noun (`a coal mine`); at level 2 the constant of(one, P), a copula's predicate same/2 (`same(the(book), of(one, i))`). `THESE` AND `THOSE` ALONE are quantifier pronouns of things (`These are good.` good(these)); the relative clause's head `those` stays a person's (`those who are ill`). `HALF` is a predeterminer, a focus as `only` (`Half an hour.` phrase(half(np(hour, sg, indef, []))), hour(half(a(hour)))), and at level 2 a focus round a phrase's constant is said back (`Just a scratch.` scratch(only(a(scratch))), `Only a scratch.`). `'S` BEFORE A PARTICIPLE that is no verb's past and has a word after it is `has` first (`He's always gotten a long leash.` the perfect; `It's done.` stays `It is done.`). A PASSIVE WITH A NOUN AND ITS INFINITIVE KEPT: the nouns of permission take an infinitive (`authority`, `authorization`, `clearance`, `invitation`, `leave`, `mandate`), so `The plane was given clearance to land.` keeps np_pp(np(clearance, ...), inf(land, none)), level 2 give(someone, the(plane), to(clearance, land(someone))), said back as the active (`Someone gave the plane clearance to land.`; a two-objects atom whose second object is to(T, Atom) or that(T, Atom) goes back, and the writer maps io(X, Y)). A COPULA'S BARE NOUN PHRASE AFTER A PARTICIPLE OF TWO OBJECTS is refused, so the passive reads (`They were given orders.`, `The dog that was given food sleeps.`). `FOUND` AND `BORE` FIRST are the pasts of find and bear with no subject, never commands (the template's new list ty_verb_list(L, past_first, Words): `Found an answer straightaway.`). `DEVILLED` is an adjective (`Devilled eggs.`, `Deviled eggs.` read too) and `medicine` no person's noun (`He likes medicine.`). COST: the possessive words are in the pronoun gate's table ('$ty_ppw'/3), and the writer has ty_parse_reset/1's body in place: each language's bench is fewer inferences than at 1.178.0 (English 1 632, Spanish 1 632, Italian 1 632, Persian 1 632, French 1 632, German 6 866). |
| 1.180.0 | 7 165 | 89.6 % | no rule is added to the grammar: the sentences it does not read go to live mode, which asks a model once a sentence and keeps what the checks accept (THE SENTENCES THE LIBRARY DOES NOT READ). 0 IRs and 0 Cocolog gained, lost or changed. COST: typology_load/1 reads the saved rows before it mutes the store; each language's bench is 8 160 inferences fewer than at 1.179.0. |
| 1.181.0 | 7 180 | 89.8 % | of the 16 new IRs 15 have Cocolog: a noun's and an adjective's word as the last modifier after a noun before a noun (`The actual attained achievement test score.` np(score, sg, def, [actual, attained, n(achievement), test]), `He complacently lived out his life as a village school teacher.`), and the 261 WordNet nouns `lexicon/every_noun.txt` had left out (`Close kin.`, `There was a sag in the chair seat.`, `His brag is worse than his fight.`, `Aphids are transmitters of plant diseases.`). 0 lost, 0 changed; on the second set 17 gained, 0 lost and 3 changed (`Shoot craps.` and `Cleat running shoes for better traction.` right now, `Tank animal refuse.` a phrase where it was a command). Not right: `She quit her job cold turkey.` (the idiom read as a noun phrase, cold an adjective), `Names are called categorems.` (called an adjective). COST: each language's bench is 1.180.0's to the inference (no bench text has such a word). |
| 1.189.0 | 7 198 | 90.0 % | level 2 since 1.181.0: 1.184.0 and 1.185.0 (7 184, 7 189; THE SENTENCES THE LIBRARY DOES NOT READ), and 1.189.0 the not-done list there: an infinitive's or a gerund's marks passed out where it is no verb's object, a clause of `that' of several atoms and its `every', and the copula's command (`Be prepared for emergencies.', `Don't be greedy with the cookies.'). 2 new IRs and 9 new Cocolog, 0 lost, 0 changed; on the second set 6 new IRs and 13 new Cocolog, 0 lost. COST: each language's bench is 1.188.0's to the inference but Spanish's, 384 more; a reading's copula asks its tense in one call, which paid for the command's clause. |
| 1.190.0 | 7 200 | 90.0 % | level 2: an indefinite subject of a constant's relative clause is an individual out of the present (`He lived on the thin slops that food kitchens provided.' kitchen(a(pl(food(kitchen)))) ... past(provide(...))), its marks before the clause's atoms. 2 new Cocolog, 0 lost, 1 line's atoms in another order; on the second set none new, 0 lost, 4 in another order. And a reader of meaning checks the answers' IRs: 1 512 refused, and a refused grammar reading passed by (THE SENTENCES THE LIBRARY DOES NOT READ). COST: each language's bench is 1.189.0's and 3 264 more, the question whether a language has a refused IR. |
| 1.191.0 | 7 200 | 90.0 % | no change to the grammar or to level 2, and 0 lost on either set: the answers move (THE SENTENCES THE LIBRARY DOES NOT READ, 1.191.0), 156 of the 284 lines of the first set with no IR answered in the session and held to live mode's checks, 142 of them with a Cocolog; with the answers 7 872 of the 8 000 have an IR and 7 800 a Cocolog |
| 1.192.0 | 7 205 | 90.1 % | `where` and `till` before a clause (`Leave off where you started.` where(imperative(leave_off(you)), past(start(you)))): 6 new IRs, 5 with Cocolog (`Where there's a will there's a way.` none: an existence on each side), 0 lost; on the second set 12 new IRs, 11 with Cocolog, 0 lost |
| 1.193.0 | 7 205 | 90.1 % | `more` and `less` before `than` and a clause (`He had drunk more than he could carry.` pluperfect(than(more(drink(he)), that(could(carry(he)))))), `less than` before a noun phrase, `one hundred` an article: 1 new IR (`They eat more than they should.`), no new Cocolog (an echo of a modal has no form at level 2)
| 1.194.0 | 7 207 | 90.1 % | `near` an adverb and a verb (`The ship sailed near.`, `They neared the town.`), a front `as` before a noun, a participle after an adverb (`Glacially deposited material.` np(material, sg, mass, [adv(glacially, deposited)])): 2 new IRs, both with Cocolog, 0 lost, 1 line read better (`Linearly polarized radiation.` a noun phrase); on the second set 6 new IRs, all 6 with Cocolog, 0 lost, 1 read better |
| 1.195.0 | 7 211 | 90.1 % | a main clause with no subject before a subordinate clause (`Tripped when he stepped backward.`), `has got` read as `has` (`He's got the fidgets.`), an adjective whose infinitive's object is the subject (`Problems of this type are very difficult to solve.` ap(adv(very, difficult), inf(solve, gap))), a graded adjective before an infinitive after `it`, six verbs that take a question, `either` before `or`: 5 new IRs, 4 with Cocolog, 0 lost, 0 read otherwise; on the second set 12 new IRs, all 12 with Cocolog, 0 lost, 1 read better (`Processed cheeses are easy to spread.`) |
| 1.196.0 | 7 217 | 90.2 % | `even` after a determiner (`An even application of varnish.`), `act`, `continue`, `lie` and `sit` linking verbs (`The plow lay sidelong on the ground.`), a person and a clause after `remind` and `tell` (`He reminded Mao that the paper tiger had nuclear teeth.`), `under` a particle (`Their competitors went under.`), `therefor` and its kin, a plural noun first (`Acts contrary to our code of ethics.` the acts), a modal's word no noun: 7 new IRs, 7 with Cocolog, 2 lines read otherwise for the better; 1 line lost, whose reading was wrong (`Counter conditioning lies behind many of the procedures used in behavior therapy.` with `lies` a noun, past the measure's limit now); on the second set 19 new IRs, 19 with Cocolog, 0 lost, 4 read otherwise for the better |
| 1.197.0 | 7 222 | 90.3 % | WordNet's verbs of three words (`He fell short of our expectations.` fall_short_of, `The duties of citizenship are lost sight of ...`), an equative with a clause or a grade (`He is every bit as mean as she is.`), a noun phrase of measure before an adjective and alone (`Five feet tall.`), a graded adjective before its infinitive (`Clearly indisposed to grant their request.`): 5 new IRs, 5 with Cocolog, 0 lost, 0 read otherwise; on the second set 11 new IRs, 11 with Cocolog, 0 lost, 1 read otherwise for the better |
| 1.198.0 | 7 224 | 90.3 % | an ordinal before a number (`The first two chapters were dull.`), `every` before a number (`He came every two weeks.`), an infinitive as a subject (`To err is human.`), `do` with an adverb of manner (`She does well.`), `neither ... nor` between noun phrases (`She wanted neither favor nor despite.`), an adverb before an adjective with a clause after `it`: 2 new IRs, 2 with Cocolog, 0 lost, 0 read otherwise; on the second set 4 new IRs, 3 with Cocolog, 0 lost, 2 of them `every` with a number read as the verb's object |
| 1.199.0 | 7 224 | 90.3 % | a time of `every`, `each` or `all` is no object (`She reads every day.`), a capital noun of time after a time's first word (`Our dog sheds every Spring.`), bare noun phrases joined inside an item (`The coastline of Chile and Argentina and Brazil forms two legs of a triangle.`): 0 new IRs, 0 lost, 1 read otherwise; on the second set 2 new IRs, both with Cocolog, 2 lost (both wrong readings) and 4 read otherwise, times that were objects |
| 1.200.0 | 7 227 | 90.3 % | a participle of a verb only WordNet has (`A dizzying pace.`), a quantifier pronoun after `of` (`The end of everything.`), an adverb before an existence's copula (`There never was such a time.`), `drive` with an adjective complement (`They drove him crazy.`), `do` with an adverb in -ly (`He did splendidly in the exam.`): 3 new IRs, all with Cocolog, 0 lost, 0 read otherwise; on the second set 13 new IRs, all with Cocolog (1 a wrong reading), 0 lost, 1 read otherwise |
| 1.201.0 | 7 230 | 90.4 % | a time phrase of a length (`He waited a long time.`), a particle as an adposition after an object (`She swept the vase off the table.`), `bolt` before an adjective (`He sat bolt upright.`), `door` a noun of measure, plurals in -ves of compounds and `cattle`, no verb base with its e cut off (`glaze`), a refused command of either number of `you`, an adverb's word no WordNet noun after a noun: 3 new IRs, all with Cocolog, 0 lost, 5 read otherwise; on the second set 6 new IRs, all with Cocolog, 2 lost (both wrong readings) and 12 read otherwise, 8 of them verbs with their e |
| 1.202.0 | 7 235 | 90.4 % | a grading run of two words before an adjective (`It was more than dubitable.`, `The room was far from clean.`, `anything but kind`), joined for every chance of the read, SemCor's ranks for a word of two classes after `than` or `from`, `straight out` and `wrong side out`: 5 new IRs, all with Cocolog, 0 lost, 0 read otherwise; on the second set 3 new IRs, all with Cocolog, 0 lost and 0 read otherwise |
| 1.203.0 | 7 244 | 90.6 % | `up`, `past` and `round` as late adpositions where the words read nothing else (`The haul up the hill went very slowly.`), WordNet's phrase nouns (`It was hell on earth.`, `the meat and potatoes`), an animal's noun of one form as a mass noun (`Fish usually goes with white wine.`): 9 new IRs, all with Cocolog, 0 lost, 0 read otherwise; on the second set 45 new IRs, all with Cocolog, 0 lost and 0 read otherwise (one of them wrong: `time off` as the subject of `attend`) |
| 1.204.0 | 7 245 | 90.6 % | `other than` as an adposition (`There is no way out other than the fire escape.`), `cold turkey` as a phrase adverb, a phrase adverb's words first (`Of course, he was late.`), `out` and `tenacious` before an infinitive: 1 new IR with its Cocolog, 0 lost, 0 read otherwise; on the second set 1 new IR with its Cocolog (`Above all, you must be independent.`), 1 wrong reading lost, 1 Cocolog lost (`At long last the winter was over.`); and 9 lines answered in the session |
| 1.205.0 | 7 254 | 90.7 % | `on her own` and its kin, `eat` with an adjective of its food, `most`, `whatever` and `one hell of a` before a noun, an adjective and its infinitive after a noun, a question after `of` or `about`, `say` before a question, a number's word and `no` as a noun alone: 15 new IRs, 9 with a Cocolog, 1 lost past the inference limit (`Stunned scientists found not one but at least three viruses.`), 2 read otherwise; on the second set 13 new IRs, 3 lost, 4 read otherwise; and 3 lines answered in the session |
| 1.206.0 | 7 256 | 90.7 % | verbs joined before a subordinate clause, `rather than` between a copula's predicates, `as` and an adjective, adjectives joined before an infinitive and by `if`, `have` with an object and its complement, `one day`, `hereof`, the number words' guard: 7 new IRs, 5 with a Cocolog, 3 lost (2 past the inference limit), 4 read otherwise; on the second set 9 new IRs, 7 lost (5 wrong readings taken away), 6 read otherwise; and 18 lines answered in the session |
| 1.207.0 | 7 259 | 90.7 % | a question of a degree, `how much of`, questions and infinitives joined by `and`, `lock up`, `see` as a chance noun, `have` with a complement asked of the words ahead: 3 new IRs, each with a Cocolog, 1 read otherwise, none lost; on the second set 3 new, 1 read otherwise; and 5 lines answered in the session: every line of the first set has an IR |
| 1.208.0 | 7 259 | 90.7 % | no change of the grammar; 640 lines of the second set answered in the session by seven helpers, 4 stored refusals withdrawn: the second set 15 957 of 16 000 into the IR |
| 1.209.0 | 7 259 | 90.7 % | a question in the progressive, each other after we, unto, along with, face down, before then, bloody, firm up; 26 lines of the second set answered in the session by two helpers: the second set 15 988 of 16 000 into the IR |
| 1.210.0 | 7 259 | 90.7 % | minus and plus, thou, thee and shalt, wasset, an interjection alone, fair play and turn about; 3 lines of the second set answered in the session: the second set 15 994 of 16 000 into the IR |
| 1.211.0 | 7 261 | 90.8 % | more and less as pronouns, a quantifier pronoun as a predicate, get and strike with an object and an adjective, hoping, ever before a verb, a comparative before than, right smart a grading run, a gap in a copula's adposition phrase, before at a clause's end, anyway you can; 2 lines of the second set answered in the session: the second set 16 000 of 16 000 into the IR |

## What "parked" meant (through 1.245.0; removed at 2.0.0)

A parked file stayed in the repository. Nothing else loads it, and
`sh run-tests.sh` (all the cases) does not run its case. `sh run-tests.sh
translate` still runs it by name, so it can come back. The files that
are parked:

- `translate.pl`
- `test/translate.pl`
- `tutorials/04-translate.pl`
- `teach.pl`
- `corpus/spanish.txt` and `corpus/italian.txt`, the lessons `teach.pl`
  teaches

`corpus/vocabulary/` and `lexicon/` are not parked: the typology import
and the endpoint use them.

## The current state (1.53.0)

### The two translators

| | `translate.pl` | `typology.pl` |
|---|---|---|
| code | 30 332 lines | 5 780 lines |
| a language is | a lesson in controlled English (`reason_learn/3`) | a template, facts in `templates/<name>.pl`, and the word tables the import writes from `corpus/vocabulary/` |
| languages | English (the pivot) and each lesson: Spanish and Italian | English, Spanish, Italian, Persian, French, German |
| the IR | `ir(s(Asked, Subject, g(Lexeme, Tense, Aspect, Denied), Complements), Stop)`, its words English | `clause/5,6`, `copula/4`, `question/1`, `answer/2,3`, its words meanings |
| one grammar for each direction | no: a reader and a writer for each side | yes: one DCG reads and writes every language |
| the test | `test/translate.pl`, 19 313 lines, 3 678 checks, about 30 sections of newspaper text | `test/typology.pl`, 2 177 lines, 275 checks (many inside loops over sentences) |
| the lesson | `tutorials/04-translate.pl`, 12 793 lines | `tutorials/06-typology.pl`, 721 lines |
| load | a lesson is learned (`teach.pl` keeps one in a store, as it takes minutes) | `typology_load/1`, the six languages in 1.03 s of CPU |

### Every use of translate.pl

| file | what it calls | what for |
|---|---|---|
| `page.pl` | `reason_translate_page/2,4` | a page, each sentence its translation or `?` and the words no lesson knows |
| `teach.pl` | `reason_learn/3` | `corpus/<language>.txt` and `corpus/vocabulary/<language>.txt` into a knowledge base |
| `live.pl` | `reason_ir/3`, `reason_ir_text/3`, `reason_untranslated/2` | the live mode's `ir(From)` kind: the model judges a reading, and teaches a word the lesson lacks as a lesson line (`reason_live_lesson/2`) |
| `coding/endpoint/english_lesson.pl` | asserts a lesson's facts (`mean/2`, `noun/1`, `verb/1`, ...) | some 47 000 English words of `lexicon/`, taught as a lesson, so the translator reads English |
| `coding/endpoint/reasoning_core.pl` | `reason_ir/2` | `endpoint_ir/2`, the IR note of a request |
| `coding/endpoint/ir_repair.pl` | `reason_ir/2`, `reason_ir_text/3`, `reason_untranslated/2`, `tr_pieces/2`, `tr_trim/2`, `tr_stop_text/3` | the model checks and repairs the reading of each sentence; the reading said back in English, and its logical form (`ep_ir_logical_form/2`) |
| `coding/endpoint/httpd.pl`, `httpd_core.pl`, `live_ir.pl` | `ep_english_lesson/0`, `ep_ir_readings/2` | the server and the live run, through the two files above |
| `corpus/build.pl` | `tr_english_ing/2` | the gerund rule that a vocabulary line must not repeat |
| `test/live.pl` | `reason_ir/3`, `reason_learn/2` | section `translator` |
| `coding/endpoint/test.pl` | `endpoint_ir/2`, `ep_ir_readings/2` | the endpoint's IR sections |
| `test/typology.pl` | `reason_ir/3`, `reason_ir_text/3`, `reason_learn/3` | section `bridge` (1.53.0) |
| `run-tests.sh` | the `translate` case | one of the eight cases of `all` |
| `reason.pl` | nothing | comments only: `reason_learn/1,2` is `reason.pl`'s own |
| `CLAUDE.md`, `README.md`, `tutorials/README.md`, `TYPOLOGY-PLAN.md` | | they describe it |

### What typology reads of those uses today

- **Spanish into Italian.** `test/translate.pl` translates 37 Spanish
  sentences into Italian with `reason_translate/4`. Typology translates
  12 of them. For one of the 12 it chooses another reading (`de sus
  padres` as `from`). The newspaper sections were not tried.
- **The endpoint's English.** Of 10 sentences of the endpoint's tests
  and of a benchmark task, `translate.pl` (with the endpoint's lesson)
  reads 6 and typology reads 3.
- **The bridge** (`typology_reason_ir/2`, 1.53.0). Over 22 shared English
  sentences, `translate.pl`'s reading is typology's own reading, and the
  two write the same Spanish.

## The desired state

Nothing loads `translate.pl`. Each use calls typology:

| use | desired |
|---|---|
| `page.pl` | a new `typology_translate_page/4`: the page split into sentences, each sentence its translation or `?` and its unknown words |
| `teach.pl` | parked: `typology_load/1` reads the templates in about one second, so no store is needed |
| `live.pl` | the kind `typology(L)`: the model judges a reading of `typology_read/3`, and gives a word the tables lack as a template row (`ty_noun/6`, `ty_verb/6`, ...), held to the round trip and the reference sentences (Phase 8 of TYPOLOGY-PLAN.md) |
| `coding/endpoint/english_lesson.pl` | not needed: `typology_load(english)`, with the words of `lexicon/` in the English word tables |
| `coding/endpoint/reasoning_core.pl` | `endpoint_ir/2` gives typology readings of the request |
| `coding/endpoint/ir_repair.pl` | the reading said back by `typology_write(english, ...)`; the logical form made from the typology IR; the unknown words from typology |
| `corpus/build.pl` | the gerund from the English template's ending rules (`ty_ending/4`), or a rule of its own |
| `test/live.pl`, `coding/endpoint/test.pl` | their sections hold the typology readings |
| `test/typology.pl` | section `bridge` stays while the work runs (it is the measure), and is parked with `translate.pl` at the end |
| `tutorials/04-translate.pl` | parked; lesson 06 is the translator's lesson |
| `run-tests.sh` | `all` runs eight cases, without `translate` |
| the documentation | `CLAUDE.md`, `README.md`, `tutorials/README.md` and `TYPOLOGY-PLAN.md` name typology as the translator and `translate.pl` as parked |

**A language is facts, and only facts** (the owner, 2026-11-23). A
template and its word tables are facts in `templates/`. No lesson in
controlled English gives a language or a word, in place of the facts or
beside them. So `translate.pl`'s way to learn a language (`reason_learn/3`)
is not carried over, and the live mode gives a word the tables lack as a
fact row. This is about how a language is given to the translator: the
controlled English of `reason.pl` (the reasoner, the endpoint's contract)
is a different matter and does not change.

## The gaps

Typology must read what the uses read. These are the gaps that the 25
Spanish sentences and the endpoint's sentences show:

1. **Clauses.** Coordination of phrases and of clauses (`el pan o el
   caldo`, `pan, caldo y sopa`, two clauses with `y`); subordinate clauses
   (`if`, `until`, a clause after `that`); the imperative, positive and
   negative (`Write a complete C program.`, `No comas el pan.`); an
   infinitive after a verb (`tiene que comer`, `al acusar`); the gerund
   (`comiendo`); modal verbs; the passive (`ha sido arrojada`); the
   reflexive and the impersonal `se`; `there is` (`hay`).
2. **Noun phrases.** Quantifiers and determiners (`every`, `each`, `no`,
   `this`, `these`); numbers; names and a name in apposition (`el
   ministro, Jean-Pierre Chevènement,`); a phrase with no noun (`el más
   débil`, `el de los chicos`); an adverb before an adjective (`tan
   pacífica`); an adjective before the noun where the template puts it
   after (`la sacrosanta institución`); a noun phrase of two nouns
   (`standard input`, `C program`).
3. **Sentences.** An adverb first (`Después, el perro come el pan.`);
   text with no verb (`¡El pan del perro!`); a clause after a semicolon
   that leaves out its verb (`el gato, la sopa`); quotes; `how`, `where`
   and `when`; the first person with an adjective (`Estamos cansados.`).
4. **Pages.** A text split into sentences, each with its stop; the words
   no table knows, named.
5. **Words.** `lexicon/` has 6 000 nouns, 2 500 transitive verbs and
   3 000 adjectives; the endpoint's lesson teaches some 47 000 words. The
   English word tables have 25 440 rows, from the vocabularies.
6. **A word in live mode.** `translate.pl`'s live mode teaches a word the
   lesson lacks. Typology's live mode gives topics only: it must give a
   word as a fact row (`ty_noun/6`, `ty_verb/6`, ...), held to the round
   trip and the reference sentences.

## The steps

1. **The measure.** A script counts what typology reads and writes the
   same way as `translate.pl`, section by section of `test/translate.pl`,
   and over the endpoint's sentences. Each version records its count.
2. **Typology grows,** the largest gaps first by the measure, one feature
   a version, each with its tests, its lesson section and its benchmark.
3. **The uses move,** the smallest first: `corpus/build.pl`, `live.pl`,
   `page.pl`, then the endpoint.
4. **The park.** No file loads `translate.pl`; `run-tests.sh`, the
   section `bridge` and the documentation change as above.

## Open questions for the owner

1. Park in place (the paths stay the same), or move the parked files
   into a directory of their own? Recommended: in place.
2. Can a use move while typology reads fewer of its sentences than
   `translate.pl` does? The endpoint would read fewer requests until the
   gaps close. Recommended: no, for the endpoint; yes, for `page.pl` and
   `live.pl`, whose tests are small.
3. The words of `lexicon/`: import them into the English word tables?

Answered:

- A language from controlled English, in place of facts: no (the owner,
  2026-11-23). A template is facts.
