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
  model). Stage 4 is done: its sixth live run (at 2.30.9) made postfix
  operators answer as swipl's, all 51 goals, and the loop committed it to
  Cocolog's `reasoning-coding-test` (`3ecd9c6`, 3.83.0; STATUS.md). Stage 5
  began at 2.31.0: swipl's option tables read and the option reader
  written from them (proved on thread_create/3's module), 2.31.1 the kind
  in the loop (its writers before the first attempt; a stub run accepted,
  the writers' share 58 %). Its first live acceptance run (2.31.2) gave
  up at its six calls: the model wrote C, not Cicili, in each reply; 2.31.2
  refuses such an edit before a build, saying what Cicili writes, and
  2.31.3 gives the model Cicili's own guide and the written reader. Its
  second run (2.31.4) built at attempt 2, 17 of 24 goals; 2.31.4 shows the
  model its own functions, refuses a name defined twice, and writes the
  autoload row and the SDK raiser the specification needs (by hand, with
  them, attempt 2's function answers all 24). Its third run (2.31.5) built
  nothing: each reply called th_create before its definition, with no
  `(decl)` or with one written without it; 2.31.5 refuses both before a
  build, saying the declaration to write. The owner then stopped that
  path (2026-12-16): the model is a knowledge base and writes no code;
  the reasoning writes all the code through one IR and its writers, for
  any predicate, not for thread_create/3 alone (REPOSITORY-PLAN.md, stage
  5's general path). Step 5e, the IR for systems code, is done (2.32.0);
  5f, the Cicili writer, is done (2.33.0: the option reader written from
  the IR answers thread_create/3's 24 goals); 5g, the reader of swipl's
  C, is done (2.34.0: pl_thread_create() read whole, its guards, option
  scan and raises made the IR's, forty-four parts open by name); 5h, the
  loop with no code from the model, has its first part done (2.35.0: the
  knowledge base's facts close the open parts, and pl_thread_create() is
  a program of the IR whole, four gaps said); its second part is done
  (2.36.0: the loop asks the model facts alone and writes the whole
  change; with the stub's facts thread_create/3 builds at the first
  attempt and answers 23 of the 24 goals as swipl, the 24th the gap the
  facts name). Since 2.37.0 swipl's C is read by cicilang where it is
  built (coding/repo/c_facts.pl, the owner's request). The live run with
  the model as the knowledge base (5h3, 2.38.0): five tries; the fifth
  built at its first attempt, 13 of the 23 goals as swipl and none moved,
  and gave up at its six calls (STATUS.md has what each try taught). The
  sixth (2.39.0, with the check of facts that do not agree) built at its
  first attempt with one question: 19 of the 23 goals as swipl, none
  moved, 4 left (three of aliases, and the `inherit_from` gap). The
  general acceptance began at 2.40.0: its set (normalize_space/2,
  char_conversion/2 with current_char_conversion/2, library(option)),
  their specifications, and what the reasoning lacks for each, named.
  GA2, the library kind, is done (2.41.0: library(option) carried by the
  repository's rules, the dict predicates it calls asked as facts; with
  the stub's facts the 10 goals as swipl's). GA3, the state, is done
  (2.42.0: char_conversion/2 and current_char_conversion/2 read from
  swipl's C and written whole, no model asked; the 10 goals as swipl's).
  GA4, the text, is done (2.45.0: normalize_space/2 read from swipl's C
  with its own functions and written whole as clauses of the builtins'
  Prolog half, no model asked; the 15 goals as swipl's). GA5, the live
  runs, is done (2.46.0, STATUS.md has the table): option/2,
  char_conversion/2 and normalize_space/2 documented at the first attempt
  with 1, 0 and 0 calls; thread_create/3 given up in every run, 3 goals
  left at best (2.47.0). Stage 6, the independence test, is done
  (2.49.0): library(random), an open item of COMPAT.md's list, carried
  by the loop with the model asked once in the knowledge step (run A,
  16 459 tokens), then again with the model cut off (no key, every
  request that is not in run A's cache unable to reach a host): patch,
  build, eight cases, oracle, documents and commit (`f4fbe4a`, 3.84.0, on
  `reasoning-coding-test`), every line the reasoning's.
- **The tiers, what is open** (2.43.0): tensorflow's and bigint's modules
  keep a hand-written dispatcher the target's scanners do not read, so
  their names are in no tier of the model. A tier 2 library of Prolog
  (library/*.pl) is no autoload of Cocolog's: a carried library's callee
  that only such a library defines is said, in_library(PI, Lib), and not
  reached. The names of library/*.pl are every clause head of it (one
  namespace), its helpers too.
- **The system kind, what is open** (2.42.0): a part of swipl's C the API
  facts leave open is said (open(Keys)) and nothing is written: asking the
  knowledge base for such a kind's keys, as the option kind's loop does,
  is not done yet. PL_get_char() reads no string of one character
  (PL_get_text's CVT_STRING). An error of a predicate the builtins module
  serves in C has its context unbound, where swipl's names the predicate
  (one written as clauses names it, 2.45.0).
- **The live acceptance, what is open** (2.47.0): no attempt ends open
  with no key since 2.47.0 (a fact the program cannot use is named and
  asked again with its reason, and the repair question names the facts
  that keep out a raise a goal wants); the best live run of
  thread_create/3 left 3 of its 23 goals. What is left is the model's:
  its facts change from run to run (a first attempt left 4 goals in one
  run and 10 in the next), and an attempt gives up after its two rounds.
  inherit_from's goal stays a gap: get_thread() holds goto, which the
  reasoning does not translate. (An attempt whose program stays open is
  not built since 2.48.0.)
- **The text kind, what is open** (2.45.0): the Cicili writer writes no
  string, so a program that makes one is written as clauses of the
  builtins' Prolog half, which run slower than C would; its text is made
  a character at a time by concatenation, a new string each time, as the
  IR says (normalize_space/2 of a long text is quadratic). The Cocolog
  writer writes systems code with predicates, terms and records, not yet
  with a table, a host function or a list; where a program has more than
  one entry, a raise's context is unbound. PL_get_text() is read with
  CVT_ATOMIC alone (the flags normalize_space/2 gives it).
- **The knowledge step's live run, what is open** (2.38.0):
  - the aliases (the sixth try's three goals): the model says Cocolog
    keeps no table of aliases (`threadTable` none), where the stub's facts
    have the reasoning keep one (`state(...)`). What the meanings offer
    the model, and how the prompt says that the reasoning may keep a
    table where the target has none, is open.
  - a fact given again after it was refused (`th->alias` none, twice,
    where its value is read): a third round asks the same. What could
    answer it: the refusal's reason in the next prompt, and no third ask
    of a key answered the same way twice.
  - the model's `sibling` fact changed between rounds (the predicate's own
    `Id`, then a fresh variable), and each round's took the place of the
    last.
  - three rounds an attempt and six calls: attempt 2's repair turned the
    alias facts right and the calls ran out with two keys open.
  - a reply's thinking can take its whole limit (the first try, at effort
    medium and 32 000 tokens).
- **swipl's own C read whole by cicilang** (2.37.0): coding/repo/c_facts.pl
  reads the fixture, the part of pl-thread.c the tests use, in under a
  second. swipl's pl-thread.c itself needs swipl's config.h and the
  headers swipl's build generates (pl-vmi.h, the atom and functor tables);
  with a config.h made by hand the read ran more than fifteen minutes and
  was stopped. What could answer it: the headers of a built swipl 9.0.4
  as -I's, and the time of the read measured per header.
- **Found for cicilang on the way** (2.37.0; its repository is not this
  one's to change), and what its 1.6.161 did of it (2.44.0): its store
  kept a read by the file's path and time, not by the -D's, so a file read
  again under other -D's was served as its first read -- fixed, the
  store's key holds the read's macros, and c_facts.pl reads a file itself
  where no opaque type is needed (a copy each read through 2.43.0); and its
  AST takes no `#line` into its lines -- its driver's diagnostics take it
  now, `orig.c:40`, while the tree and the reader's error keep the file's
  own lines (cicilang's Not done), so c_facts.pl's copy still takes its
  lines one back. The report's two other items were the reasoning's own:
  `T *v;` with no T declared is an expression and clang's `use of
  undeclared identifier`, and a call of a function with no declaration is
  refused as clang refuses it; c_facts.pl reads the first as a type of a
  header not read, a declaration of an opaque type.
- **The gap of thread_create/3 without model code** (2.36.0):
  `thread_create(true, _, [inherit_from(nosuch)])` succeeds where swipl
  raises existence_error(thread, nosuch). swipl's get_thread() walks its
  thread handles with goto, over atoms its threads are blobs of: the
  translation refuses goto by name, and the target's thread module has no
  lookup of a thread by name or alias (its aliases are the predicate's own
  table now, never freed by thread_join/2, which takes a number alone).
- **Found for Cocolog on the way** (2.29.0 to the sixth live run): no
  `normalize_space/2`; a thread that raised gives `thread_join/2` its ball
  as text (the branch's NOTDONE.md); `term_string/3` and
  `read_term_from_atom/3` leave `subterm_positions(P)` unbound, where swipl
  binds it (the oracle's find; stage 3 takes it). The regression stage 3
  found in db360be's `thread_create/2` is fixed on the branch (8df0ac1,
  3.82.4; STATUS.md, 2.29.1).
- **The loop does not weigh the cost** (2.30.3): it accepts on the goals
  and the cases, and the cost of a start and of a consult is measured and
  written down, not held to a limit. The second live run's tree costs a
  start +1.93 % and a consult +1.83 %; the tree the sixth run committed to
  Cocolog +2.04 % and +1.95 %, where Cocolog's notes for the
  reader say to watch exactly that. What could answer it: a limit in the
  task's options, and the cost in the repair text when the tree passes
  it, with the functions whose instructions grew.
- **A claim whose reference is neither Prolog nor swipl** (2.27.0, from
  2.25.1's item, which stage 1 closed where the reference is swipl). A
  check is the agent's own reading of its reference, so where the
  reference is a C library or a standard and the reading is wrong, the
  check holds. What could answer it: a quotation of the reference's lines
  that the check's expected answer must come from.
- **The library kind, what is open** (2.49.0): a carry leaves COMPAT.md's
  "Useful to add" list naming the library it carried (a list of prose the
  kind does not edit). The tree's lint findings a carry makes are
  acknowledged only where the file proves them harmless (a multifile
  hook's clause; a file that calls no export it does not define): the
  linter's reading of a carried file's `M:Head' as user's Head (Cocolog
  keeps `prolog:message//1' apart, as `'$prolog_message'/3') is the
  linter's, and is not changed. An export the target defines in C, or in
  a library of its own, is still a clash: only clauses of a Prolog half
  move. The lesson's claims are the specification's goals as they stand:
  a goal whose answers bind no variable ground says `yes'. The STATUS
  entry of a run whose knowledge step the cache answered counts the
  request as a call, with no tokens.
