# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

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
  not built since 2.48.0. Since 2.50.0 a key the model answered the same
  way twice is not asked a third time, a `sibling` fact the round did
  not ask for takes no held one's place, and the prompt says a table swipl keeps that
  Cocolog has none of is the reasoning's to keep: the knowledge step's
  live run of 2.38.0 found the three.)
- **The text kind, what is open** (2.45.0): the Cicili writer writes no
  string, so a program that makes one is written as clauses of the
  builtins' Prolog half, which run slower than C would; its text is made
  a character at a time by concatenation, a new string each time, as the
  IR says (normalize_space/2 of a long text is quadratic). The Cocolog
  writer writes systems code with predicates, terms and records, not yet
  with a table, a host function or a list; where a program has more than
  one entry, a raise's context is unbound. PL_get_text() is read with
  CVT_ATOMIC alone (the flags normalize_space/2 gives it).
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
  `normalize_space/2` on the branch (the loop wrote it at 2.45.0 and
  2.46.0 with no commit); `term_string/3` and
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
