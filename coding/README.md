# coding

Code generation for the reasoning library, one language a directory:

```
coding/
  options.pl          defaults shared by every generator
  report.pl           the run report and the command lines' error ending
  shell.pl            POSIX single-quote quoting for a command
  obligations.pl      the checks a requirement's words imply
  contract.pl         obligations from controlled-English sentences
  compile.pl          the compile, analyzer and case checks
  languages.pl        the language table: C, cocolog and Python
  test.pl             the coding helpers' checks
  (the version case is ../test/version.pl, run by ../run-tests.sh)
  ir/
    program.pl        a program as a term: its check and its reference;
                      since 2.32.0 systems code too (terms, predicates,
                      ISO errors, tables, host calls; since 2.35.0 a
                      table's first entries; since 2.36.0 a raise with
                      the context swipl's PL_error() names)
    owned.pl          which lists a program may change in place (since
                      2.22.0)
  compiler/
    cocolog.pl        the IR written as Cocolog, by rules, no model
    python.pl         the IR written as Python 3, by rules, no model
    c.pl              the IR written as C17, by rules, no model
    cicili.pl         the IR written as Cicili over Cocolog's module SDK,
                      systems code too (since 2.33.0); since 2.36.0
                      terms made, a table's first entries, a module's
                      entry, a raise as the target's SDK declares it
    cicilang.pl       the IR written as C for cicilang, c.pl's text adapted
    run.pl            a written program run as a process on calls
  programs/
    calculator.pl     a calculator as IR, with its stated cases
    shapes.pl         the constructs the calculator does not use
    texts.pl          functions of strings (since 2.6.0)
    lists.pl          functions of lists, a tree among them (since 2.7.0)
    inplace.pl        lists changed in place (since 2.22.0)
    predicates.pl     predicates of a Prolog system: the first program
                      of systems code (since 2.32.0)
  plan/
    sheet.pl          a function as facts, and the rules that make it a program
    ask.pl            method A: the model gives the facts of a sheet
    derive.pl         method B: the model gives definitions and facts
    infer.pl          the search for a definition from facts
    tasks.pl          tasks with cases, and schema.json the sheet's form
  c/
    codegen.pl        C code from a written requirement, C99 to C23 (--std)
    run.pl            its command line
    check.pl          compile and test an existing C file, no model
  cocolog/
    codegen.pl        cocolog source, taught by cocolog's SKILL.md
    run.pl            its command line
  python/
    codegen.pl        Python 3 source from a written requirement
    run.pl            its command line
    check.pl          parse and test an existing Python file, no model
    names.pl          the names a Python source defines and reads
    obligations.pl    the checks a Python requirement's words imply
  endpoint/
    httpd.pl          OpenCode's C, cocolog and Python models, in cocolog httpd
    httpd_core.pl     its pages, JSON, backend call and SSE synthesis
    derive_note.pl    method B's programs for the task's functions, the note
    prompts/python.md Python's guide, sent with CODING_ENDPOINT_PYTHON_GUIDE=on
                      (endpoint/README.md names the other files)
  repo/               the loop over a repository: it takes an open item, has the
                      change written by rules or by a model, tests and
                      documents it
  workflow/           bugyguard: a task in words made a change of a
                      repository (workflow/README.md)
  install/            the client installers (below)
  bench/              the benchmarks (below)
```

A new language is a new directory with a `codegen.pl` module beside this
one and a thin `run.pl` entry that owns `main/0`; the module loads
`coding/options.pl` and hands its options to `llm_chat/3`.

## The program IR (since reasoning 2.1.0)

The generators below ask a model for a whole program. `ir/`, `compiler/`
and `programs/` take the other road: a program is a TERM first, written in
no language, and a writer makes it the source of a language by rules. No
model writes any line of it. A model's part, where one is asked, is to
give facts (what a word means, which function a task wants); the code is
the rules' work, and the reference says what it must do.

- `ir/program.pl` fixes the meaning of each construct ONCE: an int is a
  signed 64-bit integer (`int_overflow` past it), a float an IEEE double
  (`float_overflow` where it is not finite), `quot` truncates toward zero,
  `rem` has the sign of its left side, a division by zero raises
  `zero_division`, operands are evaluated left to right, and `raise(Kind)`
  ends a call with Kind. `program_check/2` refuses a program no writer can
  compile, naming each error (a variable one branch alone defines, a type
  that does not fit, a path with no return, code after a return, ...).
  `program_call/4,5` runs the IR itself: it is the meaning.
  `program_values/2` names the edges of each type a writer is held to.
  Since 2.6.0 a STRING is a type: a sequence of Unicode code points (1 to
  0x10FFFF, no surrogate; no NUL, at which the text of many a tool
  stops), with a literal, `slice` (from index I to index J, J not
  included), `len`, `char` (the string of one code point), `str` (an
  int's digits), `parse` (the int of an optional `-` and the digits 0-9,
  nothing more), `concat`, `code_at`, and the comparisons in the order of
  the code points. An index outside its string raises `index_error`, a
  number that is no code point `invalid_code`, a text that is no int
  `not_a_number` (its form is asked before its size, `int_overflow`). A
  string a construct makes costs the reference a step a code point, so a
  program that makes too much text ends in `limit`.
  Since 2.7.0 a LIST is a type: `list(T)`, T an int, a float, a bool, a
  string or a list. A list is a value that no construct changes: `set`,
  `insert` and `remove` make a new list. The constructs are a literal
  `list(T, Items)`, `get(L, I)`, `set(L, I, V)`, `insert(L, I, V)` (I
  from 0 to the length), `remove(L, I)`, `sublist(L, I, J)` (J not
  included), `len`, `concat` of two lists of one type, and `eq` and `ne`
  of two lists of one type, element by element (a number by its value,
  so 0.0 is -0.0). Two list types fit only where they are the same: an
  int in a literal of a `list(float)` is made a float, but `set` and
  `insert` take a value of the list's element type exactly. An index
  outside the list raises `index_error`, and a list a construct makes
  costs the reference a step an element. A tree is a list of nodes, each
  node a list, its children the indexes of other nodes (`bst_insert` in
  `programs/lists.pl`).
  Since 2.22.0 a list that NO OTHER VARIABLE AND NO OTHER LIST CAN REACH
  is changed in place: `ir/owned.pl` finds each `set`, `insert` and
  `remove` of such a list (a variable owns the list a construct made for
  it, until the list is named again where it is still read, put in
  another list, cut by `sublist`, or given to a call whose value holds a
  list), and each function that changes the list of a parameter, which
  the program's own calls give a list they own (or a copy); the
  reference and the three writers run the result, and no part of the
  program can tell. A sieve's mark costs the reference no step where it
  cost a copy of the list: the primes below 100 000 in 543 335 steps
  (`programs/inplace.pl`, which holds the traps too: a list another
  variable, another list or a later read can still see is copied).
- `compiler/cocolog.pl` writes Cocolog: a function is a predicate whose
  last argument is its value, an assignment a new variable, a loop a
  predicate of its own (`power__1`), an if whose branches both go on a
  predicate where they meet, a division guarded where the code has not
  shown the divisor is not zero. A name Cocolog already has for the arity
  takes a `_` (`remainder_`: dcg_basics' `remainder//1` is `remainder/3`
  in every process). The text is laid out as `listing/1` lays out a
  clause.
- `compiler/python.pl` (since 2.2.0) writes Python 3 to the same meaning,
  writing it out where Python's own is another: each int that arithmetic
  makes goes through `_i()` (64 bits, `int_overflow`), each float through
  `_f()` (`float_overflow` for an infinity), `quot` and `rem` through
  `_quot()` and `_rem()` (truncating, where `//` floors and `%` takes the
  right side's sign), a division through `_div()` (`zero_division`), and
  an int beside a float is written `float(...)` (Python compares the two
  exactly, which is not the IR's meaning past 2^53). A keyword, a soft
  keyword or a builtin the text calls takes `_`, and so does a variable
  named like a function, which would hide it. A function's types are its
  annotations, and an else that is one if is an `elif`.
- `compiler/c.pl` (since 2.3.0) writes C17 to the same meaning, writing
  it out where C's own is undefined: an int is an `int64_t` and add, sub,
  mul, neg and abs go through `PG_add()` and its kin
  (`__builtin_*_overflow`, `int_overflow`), `PG_quot()` raises for
  `INT64_MIN / -1` and `PG_rem()` answers 0 for `INT64_MIN % -1`,
  `PG_trunc()` refuses a double outside the range before the cast, each
  float result goes through `PG_f()`, and `#pragma STDC FP_CONTRACT OFF`
  keeps `a * b + c` two roundings. A loop is a `while (true)` that asks the
  IR's condition first in its body: C17 lets a compiler take any other loop
  for one that ends. A raise is a `longjmp` to the
  `jmp_buf` `PG_handler` points at, the kind in `PG_raised`. A keyword, a
  name of the standard library (`remainder`, `exp`, `abs`, ...) or a
  name ending in `_t` takes `_`; every function has a prototype, and a
  variable is declared where the body first sets it, or at the body's
  head where a branch or a loop does.
- A string in each language (since 2.6.0): in Cocolog a string, the file
  setting `double_quotes` to `string`, with `string_concat/3`,
  `string_length/2`, the standard order (`@<`) and helpers that raise
  the IR's errors where Cocolog's predicates would fail (`slice__/4`,
  `code_at__/3`, `char__/2`, `str__/2`, `parse__/2`); in Python a `str`,
  with `_code()`, `_slice()`, `_char()` and `_parse()` where Python's index
  may be negative, its slice clips, `chr()` makes a surrogate and `int()`
  reads spaces, `+`, `_` and the digits of other scripts; in C a `PG_str`,
  a length and `int32_t` code points (a NUL is no end), a literal a static
  array, a slice a view of its string, and what `PG_concat()`, `PG_char()`
  and `PG_str_of()` make kept in one list that `PG_free_all()` frees
  (the driver frees it after each call). A writer adds its string helpers
  only to a program with a string in it (`program_has_strings/1`).
- A list in each language (since 2.7.0): in Cocolog `list__(N, B)`
  inside the program (since 2.23.0; a Prolog list through 2.22.0, which
  `get` walked), N the length and B a term whose arguments are the
  elements, so `get__/3` is `arg/3`, with helpers that raise
  `index_error` where the IR does (`get__/3`, `set__/4`, `insert__/4`,
  `remove__/3`, `sublist__/4`) and `leq__/2`, which compares two lists
  element by element (a number by value: `==` tells 0.0 from -0.0); a
  function with a list in its signature is `Name__own` inside the
  program and `Name` where it is called, which turns Prolog lists into
  `list__` terms and back (`in__/2`, `out__/2`); in Python a `list`, with `_get()`, `_set()`, `_insert()`,
  `_remove()` and `_sublist()`, which raise where Python's index may be
  negative and its slice clips, and each make a new list; in C a
  `PG_list`, a length and an array of `PG_val` (a union of the five
  kinds of value), made by `PG_list_of()`, read by `PG_get()`, compared
  by `PG_leq()` (told the type of the elements), a sublist a view of its
  list, and all of it kept in the list that `PG_free_all()` frees. A
  writer adds its list helpers only to a program with a list in it
  (`program_has_lists/1`).
- `compiler/cicilang.pl`: writes the program IR as C for
  Cicilang's C mode. It uses `compiler/c.pl`'s C17 writer with the
  adaptations Cicilang's safe part requires (the `PG_block` memory list and
  the `PG_str`/`PG_list` pointers live in `uintptr_t` slots and are cast at
  use), and runs the result through Cicilang's `bin/cicilang` (checkout from
  `CICILANG_HOME`, `cicilang_home(Dir)`, or the usual checkout places, or the
  command that `CICILANG_BIN` names by its path or by its name on the `PATH`; the
  compiler wrapper and the target's `-I` expose the checkout's
  `library/ccllib`, Cicilang's standard library for C). `program_run` and
  `program_source` take target `cicilang`; `cicilang++` is for when a C++
  writer joins Bugyguard.
- `compiler/run.pl`: `program_run/4,5` writes the program and a driver
  into a directory and runs them as a process of their own (`cocolog -s`,
  `python3 -I -B`, `clang -std=c17 -O2`, `cicilang -std=c17 -O2` and the
  binary); each outcome (`value(V)`, `raised(Kind)`) is the same term
  `program_call/4` gives.
- `programs/calculator.pl` (19 functions, 44 stated cases),
  `programs/shapes.pl` (14 functions, 26 cases), since 2.6.0
  `programs/texts.pl` (13 functions of strings, 39 cases) and, since
  2.7.0, `programs/lists.pl` (19 functions of lists, 44 cases, among
  them a binary search tree as a list of nodes) are the programs the
  writers are held to.

`../test/program.pl` holds the check's refusals, the reference on the
stated cases, and for each writer the written program on the same cases
and against the reference over every function and the edges of its
arguments' types: 7 894 calls of the calculator, 2 713 of the shapes
program, 6 925 of the texts program, 2 464 of the lists program, every
outcome the same in Cocolog, in Python and in C.
`../tutorials/14-program.pl` is the lesson.

## From a task to the IR (since reasoning 2.4.0)

`plan/` is the road from a task said in words to the program above. A
language model gives only FACTS; the rules build the program, and the
writers write it.

- `plan/sheet.pl` reads a FACT SHEET, one a function: its name, its
  parameters and their types, its result's type, the inputs it refuses
  (`requires`: a condition and the name of its error), WHICH KIND of
  computation it is, the formulas that fill that kind's slots, and
  examples with their outcomes. The kinds are `formula`, `fold` (a start
  combined by add, mul, max or min with a term over a range), `count`,
  `first` (the least value in a range that holds, else a value or an
  error), `all`, `any` and `iterate` (states, a condition, updates made at
  once from the old values, a result). Each kind is a TEMPLATE, a rule
  that builds its loop, its order of steps and its refusals in the IR;
  the model writes no control structure. The formula language is the
  usual one (`+ - * /`, `quot`, `rem`, `mod`, the comparisons, `and or not`,
  `abs`, `float`, `trunc`, calls of the program's other functions, and
  `if C then A else B` as a whole value, and since 2.5.0 in brackets: one
  whose branches are bools anywhere, said `(C and A) or (not C and B)`;
  one whose branches are numbers lifted to the top of its value or
  condition, `E[if C then A else B]` being `if C then E[A] else E[B]`, so
  C is decided before the rest of E -- not in the right side of `and` or
  `or`, where it would be decided where the formula does not look, nor in
  a range's end; eight at most in a condition, and any number in a value
  since 3.2.0); `//`, `=` and `**` are refused
  by name, as each means another thing in another language, and a slot's
  `&&`, `||`, `!` and `%` are read as `and`, `or`, `not` and `mod` (the
  remainder with the sign of the right side). Since 2.6.0 a parameter or a
  result may be a `string`: a text
  in single or double quotes in a formula (`'abc'`, with `\'`, `\"`,
  `\\`, `\n`, `\t`), `+` of two strings, the comparisons, and `len(s)`,
  `code(s, i)`, `substring(s, i, j)`, `char(n)`, `str(n)` and `int(s)`; a
  fold may add strings (each term after the value) or take their max or
  min; an example's string is a JSON string; a function may not have the
  name of one of these calls. Since 2.7.0 a type may be `list(T)` (T
  one of the five, a list of lists too): a list in square brackets in a
  formula (`[a, b]`, `[]`), an index `xs[i]`, `+` of two lists of one type
  and `==`/`!=` of two, and `len(xs)`, `get(xs, i)`, `set(xs, i, v)`,
  `insert(xs, i, v)`, `append(xs, v)`, `remove(xs, i)` and `sublist(xs,
  i, j)`, each making a new list; the elements of `[]` take their type
  from where the list goes (an iterate's state, an append), and one no
  formula shows is an int; a fold may add lists (each term after the
  value); an example's list is a JSON array. A tree is lists of lists
  whose nodes name each other by their place, so a B-Tree is planned
  (`test/plan.pl`'s nineteen sheets, CLRS's insert with its splits).
  `plan_examples/3` runs each example by the reference and
  names each one whose outcome the formulas do not give. Since 2.5.0 a
  number parameter may give its range (`min`, `max`: what the task
  allows), and `plan_edges/3,4` runs each function on the edges of the
  ranges -- `program_values/2`'s values of the type inside the range and
  the range's own ends, one parameter at a time, the others as in the
  first example that gives a value: an input with no outcome within a
  million steps is a fault (a computation right on every example and too
  long at the top: 2.4.0's isqrt), and so is an int_overflow,
  float_overflow, zero_division, index_error, invalid_code, not_a_number or
  out_of_range (of a function that it calls) no example of the function
  raises. A string parameter's `min` and `max`
  are lengths, and its edges are `program_values/2`'s strings of a length
  inside the range and the first example's string repeated or cut to each
  end's length (500 code points at most); a list's are lengths
  too, its edges `program_values/2`'s lists inside the range and the first
  example's list repeated or cut to each end's length (10 000 elements at
  most), and a list of lists the empty one and the example made longer. A
  function's edges stop at its first input with no outcome. A HELPER, a
  function another function of the program calls, has no edges of its own
  (since 3.2.0; from 2.7.0 on only its index_error was no fault): its
  callers' edges and examples run it on what occurs. One that the task's
  text names has them, and so have two that call each other. And since 3.2.0 an
  error at a value that the rules made up is no fault, but an overflow is
  one still: a text that is in no example, the empty one aside, and an
  element of a list that is in no example and has no range. A list
  parameter gives its elements' range as `"items": {"min": A, "max": B}`.
  A range is
  KEPT: after the sheet's own refusals, an argument outside it raises
  `out_of_range`, so an input nothing checked is refused, never answered
  (a count up through a max the model gave would answer wrong past it).
- `plan/ask.pl`: `program_plan/2,3` asks the model for the sheets
  (library(reasoning/live)'s `lv_ask/4`, its cache and its stubs), reads
  them, builds and checks the program, runs the examples, and where any
  of it fails asks again with the reply and the faults said in sentences
  (round `plan_repair`, two at most by default). The edges are run once
  the examples agree (`edges(false)` turns them off, `edges(steps(N))`
  gives another budget). The model decides
  whether an example or a formula is wrong; the rules only find that the
  two disagree.
- `plan/derive.pl` is METHOD B (since 2.8.0), beside `program_plan/3`'s
  method A: `program_derive/2,3` makes the same program another way.
  Method A asks the model for the whole design at once, the sheets of
  every function. In method B the REASONING finds the functions: it keeps
  an AGENDA of concepts and asks the model about ONE concept at a time --
  its signature where the task does not give it, its definition as one
  sentence of a fixed form, its ranges, the inputs it refuses, and facts.
  The form of the sentence is the template: `H is E`, and cases `H is E1
  when C1, E2 when C2, and E otherwise` (formula); `the number of V from
  A to B such that C` (count); `the sum of`, `the product of`, `the list
  of`, `the text of`, `the greatest of` or `the least of E for V from A
  to B`, with `, starting from S` (fold); `the least V from A to B such
  that C, or E if there is none` or `, or it raises NAME if there is
  none` (first); `true when C for every V from A to B` or `for some`
  (all, any); and `Start with X = E. While C, X becomes E. H is E.`
  (iterate). Since 2.21.0 a case's value may be one of the other forms,
  `0 when n < 2, and the number of v from 2 to n such that is_prime(v)
  otherwise` (cases: an if for each case, each branch its own template).
  The English words for the signs (`is greater than`, `plus`)
  are read as the signs, outside the strings. A call in a definition of a
  name that no concept is yet is a NEW CONCEPT: it goes on the agenda
  (one definition's new concepts in the order of their names), and the
  question about it gives the definition that uses it and every concept
  known, so one representation of a structure goes through all of them.
  When the agenda is empty, the concepts the task's concept reaches
  become fact sheets, and method A's check runs: the program built, the
  facts run by the reference, the edges run. Each fault goes back to the
  concept it names, which is asked again with the fault said (round
  `derive_repair`, two at most a concept), and a concept that a repair
  names is asked in turn. Since 2.9.0, once the check passes, THE PROBE:
  the check holds only what the facts hold (2.8.0's live B-Tree passed it
  and was wrong on every tree of three levels, which no fact held), so the
  reasoning makes inputs of the task's function bigger than any fact's
  (the longest fact's lists two and three times as long, random ints over
  a wider span), asks the model for their outcomes once (round
  `derive_probe`), and runs the program on them. Where one differs, it
  runs the program again with a trace (`program_call/5`'s `trace/1`) and
  WALKS the calls down from the task's function, asking the model what
  each call should give (round `derive_fact`, six calls a question --
  since 2.11.0 the traced calls at once, below --, the
  first wrong call walked into), until it stands at a call whose outcome
  is wrong while its own calls' are right -- an algorithmic debugging,
  the model the oracle. That concept takes the right outcome as a TAUGHT
  fact, kept through its repairs; a call a fact of its concept already
  answers is asked of nobody, and an answer the program agrees with is
  taught too, for the calls before the first wrong one. The check then says the fact to the concept's repair round,
  its repairs counted again. Options: `name(N)`, `repairs(R)`,
  `questions(Q)` (40 questions at most), `edges(E)` and `probes(P)` (4
  rounds; 0 for none). The model says what each concept MEANS and what a
  call should give; the reasoning decides which concepts there are, in
  what order they are asked, which calls to ask about, and when the
  program is whole. Since 2.10.0 THE REASONING DEFINES WHAT IT CAN
  ITSELF (`infer(B)`, true; `infer_seconds(S)`, 10): it searches a
  definition of the concept from the model's facts (`plan/infer.pl`,
  below), since 3.2.0 only where that can save a question. Where the
  model's sentence does not read, or does not hold its own facts, the
  reasoning's takes its place and no repair is asked; where it calls new
  concepts that the same answer does not define, and the concept is the
  task's function, the reasoning's takes its place where the OUTCOMES the
  first question asked of the probe's inputs hold it too (they are held
  out from the search), and the new concepts are never asked about. Since
  3.2.0 the examples in the task's own text (`f(3) is 7`, `f([]) raises
  empty`) are facts of its function; where two or more of them give a
  value, no outcomes are asked, there is no probe, and the search is
  off: a sentence that does not read is asked again. The probe asks
  nothing of its own when the first answer gave
  those outcomes, the new concepts of one definition are asked in ONE
  question (`CONCEPT:` before each part), and a fault is mended first
  with no question: a helper below it that the reasoning defined is given
  the model's definition back (round `switch`), a concept's own fault is
  sent to a new search held to the whole program and to the outcomes
  (round `infer`), and only then is a repair asked. In an answer to a
  repair a part about a concept that is known takes that concept's place
  (round `corrected`, since 3.2.0): the error may lie in a helper. Since
  2.11.0 ONE
  QUESTION A CYCLE: every question asks the model to define, in the same
  answer, the new concepts its definitions name and theirs, each after a
  line `CONCEPT: name`; the reasoning keeps the parts and reads each one
  when its agenda comes to the concept (round `given`), with no question.
  The repairs a check finds that the reasoning cannot mend are asked in
  ONE question, a part for each concept; and at a difference of the
  probe the walk asks the outcomes of the traced calls, level by level
  from the task's function (20 at most), in ONE question, and asks again
  only of a call they do not answer. Since 2.12.0 a definition the
  reasoning found may call a HELPER it named and defined (below, round
  `helper`).
- `plan/infer.pl` (since 2.10.0, `infer_definition/4`): the reasoning
  finds a definition from facts. Candidates are sentences of the
  definition language, enumerated smallest first in each form (a
  formula, `x * A + B`, a count, a sum, a product, the greatest or least,
  the first such v, every, some, cases, an iteration of one or two states
  over a driver taken down by 1, by quot 10 or by quot 2, and Euclid's
  pair), with two formulas of the same values over the facts kept once
  (observational equivalence); the words of the name order the forms
  (`count`, `sum`, `digits`, `bits`, `divisor`), never what fits. A
  candidate that fits every fact by a fast evaluator of the IR's
  arithmetic is held to the caller's check (`prefilter/1`, then
  `verify/1`); one that names no parameter is never taken. Since 2.12.0
  a string or a list of ints is a result it searches (a formula with
  `+`, `str`, `char`, `substring`, `[x]`, `append`, `remove`,
  `sublist`, cases, and the folds `the text of E for v from A to B` and
  `the list of E for v from A to B`), and A FOLD INSIDE A FORMULA (the
  form `inner`): where an int or a bool is a formula of a count or a sum
  over v and of the parameters, the reasoning names the fold a HELPER
  concept of its own (`sum_for_is_perfect`), defines it with the fold's
  values as its facts, and the concept's sentence calls it
  (`is_perfect(n) is (n > 0) and (sum_for_is_perfect(n) == (n + n))`);
  method B makes the helper a concept (round `helper`), and the model's
  own helper is never asked about. Since 2.13.0 a list of strings or of
  lists of ints is a result or a parameter it searches (`the list of
  substring(s, v - 1, v) for v from 1 to len(s)`, `m[v - 1][v - 1]`), a
  range may end at `len(s) - 1`, and the inner form takes a fold of a
  formula of v of size 5, the square of a fold, and TWO FOLDS, each a
  helper (`sum_for_mean_divisor(n) quot count_for_mean_divisor(n)`); the
  loop forms run the big facts one at a time and look a start up by the
  value it must have, 3 to 9 times faster. Since 2.14.0 a list or a
  list of lists of floats, bools and strings too; THREE FOLDS, each a
  helper; A FOLD OF A FOLD, a count or a sum over v whose term calls a
  helper fold of one parameter (`count_primes(n) is the number of v from
  1 to n such that count_for_count_primes(v) == 2`, the helper counting
  the divisors of its parameter); and THREE STATES, a window (tribonacci)
  or a sum or a product along a window of two. Since 2.15.0 the search
  CALLS THE CONCEPTS IT KNOWS (option `concepts(Ks)`: a call of one is a
  leaf, `count_primes(n) is the number of v from 1 to n such that
  is_prime(v)`; method B gives it every concept it knows, run by its
  program), and finds a list of lists of lists, FOUR FOLDS, THREE FOLDS
  FOR A BOOL, A FOLD OF A FOLD OF TWO PARAMETERS (the form `nested2`:
  `totient(n) is the number of v from 1 to n such that
  count_for_totient(n, v) < 2`), FOUR STATES (tetranacci) and A TEXT OR
  A LIST AS A STATE (`s becomes str(x rem 2) + s`). Since 2.16.0 a call
  of a known concept takes a bigger formula (`is_prime(1 + (v * v))`),
  the cases form THREE CASES OF TWO CONDITIONS (`clamp(x, lo, hi) is hi
  when x > hi, lo when x < lo, and x otherwise`), the iteration AN
  ACCUMULATOR ALONG A WINDOW of three or four states (`s becomes s + (t
  * t)` along the fibonacci pair; the sum of the tribonacci numbers), and
  the form `nested3` TWO HELPERS INVENTED TOGETHER, the one calling the
  other: a fold of a fold of a fold (`cumulative_prime_count(n) is the
  sum of count_for_NAME(v) for v from 1 to n`, the middle helper counting
  the v whose inner helper, the number of divisors, is 2) and a formula
  of a fold of a fold (`count_for_NAME(n) * 2`). Since 2.17.0 a known
  concept of two parameters takes a bigger formula (`central_binomial(n)
  is binomial(n + n, n)`), the cases form FOUR CASES (`grade(s, a, b, c)
  is 3 when s >= c, 2 when s >= b, 1 when s >= a, and 0 otherwise`), the
  iteration AN ACCUMULATOR ALONG A WINDOW THAT IS NOT LINEAR (`u becomes
  t * u`), the form `nested4` A FOLD FOUR FOLDS DEEP (three helpers in a
  chain), and the form `diamond` TWO FOLDS THAT SHARE A HELPER
  (`mean_prime(n) is sum_for_NAME(n) quot count_for_NAME(n)`, both
  helpers calling the one that counts the divisors). Since 2.24.12 the
  form `nested5` A FOLD FIVE FOLDS DEEP (four helpers in a chain:
  `triple_cumulative_prime_count`), the form `diamond` two folds OVER
  DIFFERENT RANGES (`primes_between(n) is count_for_NAME(n) -
  count_2_for_NAME(n)`, the first over v from 1 to n + n, the second from
  1 to n), and the form `chain2` A HELPER OF A HELPER OF TWO PARAMETERS
  (`cumulative_totient(n) is the sum of count_for_NAME(v) for v from 1
  to n`, the middle the totient over nested2's inner helper of n and m)
  (`test/infer.pl`).
- METHOD B THE FOUNDATION (since 2.15.0): `program_derive/3`'s
  `library(File)` keeps the concepts of each program made in a LIBRARY
  (concept(Name, Sig, Line, Refuses, Ranges, Facts) terms); a later task
  starts with them known, and asks nothing of them. `program_compose/4`
  makes a program from facts and the library with NO MODEL: the search
  composes a definition over the library's concepts, and the program is
  built and checked (`count_primes` from eight facts and a library of
  is_prime and count_divisors, no call of a model). Since 2.16.0 it
  invents two concepts together where no library holds them:
  `cumulative_prime_count` from thirteen facts alone, its program right
  from 0 to 60; since 2.17.0 three: `mean_prime` (two helpers that share
  the third) and `double_cumulative_prime_count` (three in a chain).
  Since 2.24.0 `known(Concepts)` gives `program_derive/3` concepts known
  from the start with no file (the library's terms; round
  `known(Name)` for each the program takes), and
  `program_derive_concepts/1` gives the concepts a program made reaches:
  the coding endpoint derives a task's functions in order, each knowing
  the concepts of the functions before it.
- `plan/tasks.pl`: 37 tasks, each with cases whose outcomes were worked
  out apart from the model and from the IR (the edges of 64 bits among
  them), 7 of them of strings since 2.6.0 (`calculate`, a calculator of a
  text such as `12+30`, among them) and 9 of lists, 8 since 2.7.0
  (`btree_levels`, a B-Tree's keys level by level, among them) and
  `stable_sort` later, and `plan_task_check/3`, which holds
  a planned program to them.

`../tools/plan/code.pl` makes one task from a shell (`--target cocolog |
python | c | ir`), and `../tools/plan/bench.pl` runs every task and
counts the cases right by the reference and by the program written in
each language; each takes `--method derive | plan` (method B, the
default since 2.15.0, or method A), and code.pl `--library FILE`;
`../tools/plan/compose.pl` makes a function from its facts and a library
with no model (`--library L SIGNATURE FACT ...`; since 2.16.0 `--range P LO HI`
for an int parameter, which a count over it wants: with none it is checked
at the int's edges). `../test/plan.pl` holds method A with a stub
model and `../test/derive.pl` method B, and `../tutorials/15-plan.pl`
and `../tutorials/16-derive.pl` are the lessons.

## Defaults

`coding/options.pl` holds the defaults:

| key | default |
|---|---|
| `provider` | `anthropic` |
| `model` | `claude-sonnet-4-5` |
| `base_url` | `https://api.anthropic.com/v1/messages` |
| `effort` (Anthropic) | `low` |
| `reasoning_effort` (OpenAI) | `low` |
| `key_env` | `CODING_ENDPOINT_KEY_ENV` |

The provider, model and base URL are one setting; change the three facts
together. For DeepSeek over its OpenAI-compatible endpoint:

```prolog
codegen_default(provider, openai).
codegen_default(model, 'deepseek-flash').
codegen_default(base_url, 'https://api.deepseek.com/v1/chat/completions').
```

A local OpenAI-compatible server uses the same shape with
`http://127.0.0.1:8000/v1/chat/completions`, and is asked through no proxy.
The URL is the full request endpoint, not only the host or the `/v1` root.

`provider(P)`, `model(M)` and `base_url(U)` in a call override the facts.
A provider chosen only in the call keeps `library(llm)`'s endpoint and
default model unless `model(M)` or `base_url(U)` is given too. The two
effort names are per provider, because `library(llm)` treats `effort(L)`
and `reasoning_effort(L)` as the same level and refuses two different
ones; both default to `low`. `none` in a call turns DeepSeek's reasoning
off; a model of Anthropic's own has no such level and refuses the request.
Where a model refuses the default (status 400 or 422: there are models that
take no effort), the request is sent once more without it, and that run
sends the model none again. An effort that the call names is obeyed.
A host that gives no answer, or one that is no JSON, ends the run with the
error `no_answer` and the URL, and exit 1.
The key variable is `CODING_ENDPOINT_KEY_ENV` unless `key_env(NAME)` names
another. Further defaults are one more `codegen_default/2` fact; the
generator fills them in unless the caller names the same key.

## Run

From this repository's root, with its parent and the cocolog library on
the path:

```sh
export CODING_ENDPOINT_KEY_ENV=...
COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/c/run.pl -- spec.txt out.c

COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/c/run.pl -- spec.txt --tests cases.pl out.c

COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/c/check.pl -- out.c --tests cases.txt
```

The key comes from the environment -- `CODING_ENDPOINT_KEY_ENV` by default, or
the variable named by `key_env(NAME)` -- never from this repository. The
endpoint and model come from `coding/options.pl`, or from the command
line, so a one-off DeepSeek run needs no edit:

```sh
COCOLOG_LIBRARY="$(dirname "$PWD"):$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/c/run.pl -- spec.txt \
    --provider openai --model deepseek-flash \
    --base-url https://api.deepseek.com/v1/chat/completions \
    --effort none --report out.c
```

| flag | effect |
|---|---|
| `--tests FILE` | run the cases in FILE after compiling |
| `--auto-tests` | ask the model for test cases, then run them |
| `--cases-effort L` | reasoning effort for the auto case and reference calls (default `low`) |
| `--verify-provider P` | provider for the reference check (default: the code call's) |
| `--verify-model M` | model for the reference check (default: a second model of the same provider where the pair is known) |
| `--verify-base-url U` | endpoint for the verification provider |
| `--verify-key-env NAME` | key variable for the verification provider |
| `--contract FILE` | take the checklist from controlled-English FILE |
| `--keep DIR` | write every attempt's prompt, code and diagnostic |
| `--attempts N` | try at most N times (default 3) |
| `--timeout MS` | let one case run MS milliseconds (default 3000) |
| `--budget N` | stop before a repair once N tokens are spent |
| `--cflags FLAGS` | extra clang arguments (default none) |
| `--std EDITION` | the C edition compiled and tested as: `c89`, `c99`, `c11`, `c17` (default) or `c23`; `c90`, `c18` and `c2x` alias them |
| `--analyze` | run `clang --analyze` before accepting a reply |
| `--dry-run` | print the first prompt and exit, no model call |
| `--key-env NAME` | read the API key from NAME |
| `--temperature T` | `temperature(T)` in the call |
| `--max-tokens N` | `max_tokens(N)` in the call |
| `--provider P` | `provider(P)` in the call |
| `--model M` | `model(M)` in the call |
| `--base-url U` | `base_url(U)` in the call |
| `--effort E` | `effort(E)` in the call |
| `--report` | print calls and token usage to stderr |

The provider, model and base URL are one setting: a provider chosen alone
keeps `library(llm)`'s model and endpoint for that provider, so pass all
three when changing provider. A flag said again keeps its last value.
`--key-env NAME` only picks the variable; the key is still read from the
environment, never from the repository. No program that a generator runs
sees the variable. The same overrides are available to a Prolog caller:

```prolog
codegen_c(Spec,
          [provider(openai),
           model('deepseek-flash'),
           base_url('https://api.deepseek.com/v1/chat/completions')],
          Code).
```

`codegen_report/1` answers
`report(Calls, Prompt, Completion, Reasoning, CacheHit, Total, Seconds)`
for the last top-level generation: the tokens the provider reported, the
prompt tokens it served from cache, and the loop's wall time.
`codegen_report_calls/1` answers one
`call(Seconds, Prompt, Completion, Reasoning, CacheHit, Total)` per
provider call, in order. `--report` prints a line for each call and then
the totals line, all to stderr, leaving stdout for the program.

`--keep DIR` creates the directory if needed and writes each attempt as
`attempt-N.prompt.txt`, `attempt-N.c` and, when it failed,
`attempt-N.diag.txt`. The files are written before a failure is thrown, so
the last candidate survives a refused run. `codegen_c_from/6` takes a run
options list -- `keep(dir(Dir))`, `attempts(N)`, `case_timeout(Ms)`,
`cflags(Flags)`, `budget(N)`, `analyze(yes)` -- and `codegen_c_from/5`
uses the defaults. `attempts` counts the first call; `case_timeout` is one
case's run time, after compilation; `cflags` are extra clang arguments
such as `-lm` or `-DNDEBUG`; `budget` stops before a repair once the
provider's total tokens reach N. It does not abort a call in flight and
does not fail a program that already passed; `analyze` puts the reply
through `clang --analyze` after the other checks.

`--dry-run` prints the first prompt -- the requirement and its checklist --
and exits 0 without calling the model or writing OUT.c. `--contract` is
honored, so a bad contract still fails; `--tests` is not read.

## Compile and repair

`coding/c/run.pl`'s `main/0` does not return the first reply. It
compiles the reply with `clang -std=<EDITION> -Wall -Wextra -O0` (`c17`
unless `--std` or
`codegen_default(std, Edition)` names another; see "The C standard" below),
and on a failure sends the compiler's
diagnostic and the previous program back to the model, up to three
attempts. If no reply compiles it prints the last diagnostic and exits 1.
`--analyze` also puts every reply through `clang --analyze`; a finding is
repaired like a failed compile and ends a refused run as
`analyze_failed`. The same policy is available to a Prolog caller:

```prolog
codegen_c_compiled(Spec, Code).
codegen_c_compiled(Spec, Overrides, Code).
```

`codegen_c_compiled/2,3` throws
`error(codegen_error(compile_failed, Diagnostic), _)` when the third reply
still fails, and `c_compile_check(Code, Verdict)` is the checker on its
own (`ok`, or `fail(Diagnostic)`); it lives in `coding/compile.pl` so a
caller can use it without the generator. `codegen_c/2,3` remains the
one-shot call that returns a reply without compiling it. `clang` must be
on `PATH`; without it a run ends before the first model call.

## Tests

A compiling program can still be wrong, so `--tests CASES.txt` runs it.
The cases binary is built with AddressSanitizer and
UndefinedBehaviorSanitizer (`-fsanitize=address,undefined
-fno-sanitize-recover=all`), so an out-of-bounds read or a signed overflow
fails a case even when the printed answer happens to match. Leak detection
is off: a one-shot program's leak is no answer's business. The file is
text blocks:

```text
# input
1 2 3
# expected
6
# input
4 5
# expected
9
```

The program runs with your own rights, in the directory the generator was
started in: nothing holds it from your files.

`# input` starts a case and `# expected` starts its expected output; the
next `# input` starts the following case. `# input` immediately followed
by `# expected` is no input at all; a blank line between them is an empty
line (one newline). An empty expected is `# expected` with nothing before
the next block. Any other line is content, even one beginning `#`.
An expected exit status is optional: `# exit N` after the expected block,
before the next `# input`. A timeout never passes, even when `N` is 124.

The Prolog term form is accepted too:

```prolog
cases([case('1 2 3\n', '6'),
       case('4 5\n', '9', 2)]).
```

Each case is `case(Input, Expected)` or `case(Input, Expected, Exit)`,
the atoms and an exit status that defaults to 0; `Input` keeps its
newlines, and both sides are compared after trailing whitespace and final
newlines are trimmed, as the benchmark does. One case may run for 3000 ms
unless `--timeout` says otherwise, and write 4 MB. A wrong answer goes back to
the model with the case report and the previous program, just as a failed
compile does. A bad cases file is refused before any model call.

`--auto-tests` asks the model for 6 to 10 cases in exactly this format
before the first code call, with `low` reasoning unless
`--cases-effort` names another level. It then asks a second model for an
independent reference program from the same requirement, compiles it with
the sanitizers, and drops every case whose expected output the reference
does not reproduce. The second model defaults to `deepseek-reasoner` for
`deepseek-flash` and `claude-opus-5-5` for `claude-sonnet-4-5`;
`--verify-model` names another model. The provider, endpoint and key are
the code call's unless `--verify-provider`, `--verify-base-url` and
`--verify-key-env` name others; with a provider named, `--verify-model`
defaults to that provider's model (`claude-opus-5-5` or
`deepseek-reasoner`). `--keep DIR` writes the verified cases to
`auto-cases.txt`, the dropped ones to `auto-cases-rejected.txt`, and the
reference program to `reference.c`. The report prints
`reference model M via P`. `codegen_cases/2,3,4` exposes the raw case
call on its own.

```prolog
codegen_c_tested(Spec, Cases, Code).
codegen_c_tested(Spec, Cases, Overrides, Code).
```

`codegen_c_tested/3,4` also carries the obligation checklist. It throws
`error(codegen_error(test_failed, Diagnostic), _)` when the third reply
still answers a case wrong or reports undefined behaviour (a compile
failure keeps `compile_failed`). `c_test_check(Code, Cases, Verdict)` is
the combined check on its own (`ok`, `fail(compile, Diagnostic)` or
`fail(test, Diagnostic)`), and `c_read_cases(File, Cases)` reads and
validates the cases file; both are in `coding/compile.pl`.

## Check

`coding/c/check.pl` is the verifier without the generator. It compiles an
existing C file, and with `--tests` builds it with the sanitizers and runs
every case. No model is called. It prints `OK` and exits 0, or the
compiler/test report and exits 1; `--timeout MS` is one case's run time,
`--cflags FLAGS` are extra compiler arguments, and `--std EDITION` is the
C edition (default `c17`). Without `--tests` it is the plain compile check. `--analyze` runs `clang --analyze` first; a
finding is printed and exits 1, and with `--tests` the cases run after a
clean analysis.

```sh
cocolog -s coding/c/check.pl -- out.c --tests cases.txt
cocolog -s coding/c/check.pl -- out.c --analyze
```

## The C standard

The generators write C, not one edition of it. `codegen_default(std, c17)`
in `coding/options.pl` is the one place the edition is decided; C17 is the
default because every table recorded before the fact was recorded under it,
and raising it would make the comparison unable to be re-run. A run names
another edition two ways:

```sh
cocolog -s coding/c/run.pl -- spec.txt --std c99 out.c
cocolog -s coding/c/check.pl -- out.c --std c23 --tests cases.txt
```

```prolog
codegen_c_from(Spec, Obligations, Cases, Overrides, [std(c99)], Code).
```

or asserts `codegen_default(std, c23)` in its own file for every run of
that process -- which is also how the benchmark names it, through
`bench_config(std, c23)` in `coding/bench/config.pl`.

The names are `c89`, `c99`, `c11`, `c17` and `c23`; `c90`, `c18` and `c2x`
alias them. One name reaches everything the run does: the prompt says
`Write a complete C99 program`, the compile, the sanitizer build, the
static analysis and the benchmark's verify all carry the one `-std=`, so a
program cannot be written as C23 and analysed as C17. A name clang does not
know is refused before a model call, naming what is allowed.

What each edition changes in practice: C89 has no `//` comment, no
declarations after statements, no `restrict`; C99 adds all three and
`<stdint.h>`, `<stdbool.h>` and VLAs; C11 adds `_Generic`, `_Static_assert`
and `<threads.h>`; C17 is C11 with corrections; C23 adds `nullptr`,
`constexpr`, `typeof`, `enum : int`, `[[attributes]]` and makes `bool` a
keyword. It is the edition the task names, never a guess.

## Obligations

Before the first call, `codegen_c_compiled/2,3` and `codegen_c_tested/3,4`
read the requirement's own words with `coding/obligations.pl` and add a
checklist to every attempt. The reading is deterministic and costs no
model call: a `line` the program reads is read whole, a `word` is a run of
ASCII letters, a `subsequence` is not a substring, a `subarray` is
contiguous and non-empty, a `sort` with `descending` is descending, and
equal keys under `stable` keep their input order. Beyond those it also
reads a file, a string, floating point and decimal places, a matrix, an
allocation, recursion, a separator and an uppercase conversion. A word
must match whole, so `assortment` is not `sort` and `deadline` is not
`line`, and a line the program *prints* is told from one it *reads* by
where the words stand relative to the input and output verbs. `codegen_c/2,3` keeps its plain
prompt; the checklist belongs to the verified paths. A `--contract` file
replaces this keyword reading with the reasoner's own, below.

`coding/test.pl` holds the checks: the word boundaries, the lines each
benchmark task's requirement implies, the contract reader, the guided
prompt, the compile checker, the case runner and the cases file. Run it
with `sh run-tests.sh coding` from this repository's root; the case skips
itself when `clang` is not on the path.

## Contracts

`--contract CONTRACT.txt` replaces the keyword reading with sentences in
the controlled English `library(reasoning/reason)` parses. The rules in
`coding/contract.pl` turn what the reader parses into obligations:

```text
Every program has an input.
Every program has an output.
Balanced reads the line.
Every line has a bracket.
Every line has a length.
```

The accepted shapes are listed at the top of `coding/contract.pl`:
`Every X has a Y.`, `NAME reads the Y.`, `NAME prints the Y.`,
`NAME sorts the Y.`, `NAME has a Y.`, `Every sum is even.`, and the
subarray/subsequence bodies. The vocabulary now also covers the general C
checks the keyword reader knows: file, string/character, float/decimal,
precision, matrix, allocation, recursion, separator and uppercase. A line
the reasoner refuses is dropped; a sentence it reads but the rules do not
know adds no line. A contract the reasoner reads as no obligation at all
is an error (`contract_empty`), not a silent fallback. The same
obligations are available to a caller as
`codegen_contract_obligations(Text, Obligations)`, and
`codegen_c_from/5` runs the loop with a checklist the caller supplies.
The benchmark's contract, extract and derive modes use the same
`coding/contract.pl` reader and vocabulary, so the tool and the benchmark
cannot drift.

## cocolog

`coding/cocolog/codegen.pl` writes cocolog source instead of C; its
command line is `coding/cocolog/run.pl`. Its system prompt carries the
cocolog checkout's `SKILL.md` whole—the dialect, the libraries and the
differences from SWI-Prolog—so the model writes the language the guide
describes. A reply must define `main/0` (or the goal `--goal` names); the
tool writes it to a temporary file and runs `cocolog run` before accepting
it, repairing a warning, a failed goal or an error like the C loop;
`--expect FILE` also compares its standard output.
The guide is `$COCOLOG_SKILL`, else `../cocolog/SKILL.md`, or `--skill
FILE`. See `coding/cocolog/README.md` for the flags, the API and the checks,
and `coding/cocolog/bench/` for the eight-task benchmark suite and its
`no_skill` control.

## Reasoning backend (OpenCode and Codex)

`coding/endpoint/` is the reasoning backend both OpenCode and Codex talk
to. It is written in cocolog with `library(httpd)`: it appends the
language's guide to the system prompt, keeps the client's conversation and
tools, asks the backend for one whole reply, and synthesises the SSE
response the client expects. It serves `/v1/chat/completions` and
`/v1/models` (OpenCode) and `/v1/responses` (Codex), plus `/health`.
Since reasoning 2.18.0 its note is method B's: for each function the
task names by a signature line (`name(p: int) -> int: meaning`), the
program `program_derive/3` made and checked, in the request's language,
after the task (`derive_note.pl`; the controlled English note where it
makes none).

Four models are listed since reasoning 2.19.0, one a language and `auto`:

| model | guide | note |
|---|---|---|
| `c` | none (`CODING_ENDPOINT_C_GUIDE=on` sends `coding/endpoint/prompts/c.md`, C with clang, C99–C23) | method B's programs in C, else the task in controlled English |
| `cocolog` | none (`CODING_ENDPOINT_COCOLOG_GUIDE=on` sends cocolog's `SKILL.md` and its addendum) | method B's programs in Cocolog, else the controlled note |
| `python` | none (`CODING_ENDPOINT_PYTHON_GUIDE=on` sends `coding/endpoint/prompts/python.md`, Python 3) | method B's programs in Python, else the controlled note |
| `auto` | the guides of the languages the task names, where their switches are on (none by default) | method B's programs in each of those languages, else the controlled note |

Method B derives a task once, whatever the model: its programs are kept in
the IR and written in each request's languages. Through 2.18 the endpoint
listed twelve names, every language with `-r0`, `-r2` and `-r8`; those
are still served (`-r0` with no note, the others as the base) and listed
no more. The client's effort setting selects the backend's own effort. A
request header `x-coding-reasoning` (`0` for no note) overrides the model
for one call. Every model advertises a 1,000,000-token context and a
32,768-token output limit.
`coding/endpoint/README.md` is the full reference for the routes, the
pre-pass and the configuration files.

### Run it

From this repository's root:

```sh
export CODING_ENDPOINT_KEY_ENV=...          # the backend key itself
export CODING_ENDPOINT_TOKEN=...            # optional bearer guard
coding/endpoint/run-httpd.sh
```

`run-httpd.sh` sets `COCOLOG_LIBRARY` and starts `httpd.pl`; it listens on
`8787` unless `CODING_ENDPOINT_PORT` says otherwise. With no
`CODING_ENDPOINT_API` the backend is DeepSeek's OpenAI-compatible
chat-completions endpoint with `deepseek-chat`; the Anthropic Messages
wire and both URLs are set below. Restart after changing any environment
variable. A startup line names the port and the backend; with no token the
server warns that the chat is open, and it refuses the routes of bugyguard.

```sh
curl -s http://127.0.0.1:8787/health
curl -s -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
     http://127.0.0.1:8787/v1/models
```

`/health` names the backend and the four models; `/v1/models` is the
OpenAI-shaped list OpenCode and Codex read.

### Install scripts

`coding/install/` has one script per client and platform. The full
installers merge the provider into the client's config, copy the Codex
catalog and profile, back up what they replace, and check the backend's
`/health`:

```text
opencode-ubuntu.sh   opencode-macos.sh   opencode-windows.ps1
codex-ubuntu.sh      codex-macos.sh      codex-windows.ps1
```

The default backend is `http://127.0.0.1:8787/v1`. Set
`REASONING_BASE_URL` for another endpoint and `CODING_ENDPOINT_TOKEN` for
its bearer token:

```sh
REASONING_BASE_URL=http://127.0.0.1:8787/v1 \
CODING_ENDPOINT_TOKEN=... coding/install/opencode-macos.sh
```

The Windows files are PowerShell scripts; run them with
`powershell -ExecutionPolicy Bypass -File ...`. The Codex installer adds
the provider and catalog but does not change your default model or
provider; select it with `codex -p reasoning`. The `*-config-*` scripts
only ask for the URL and token and update an existing provider; they copy
no catalog or profile and start no backend. Those config-only scripts are
described in `coding/install/README.md`.

### OpenAI or Anthropic backend

The endpoint talks to one backend at a time. Set `CODING_ENDPOINT_API`,
the endpoint URL, the key and the model, then restart it:

```sh
# OpenAI-compatible
export CODING_ENDPOINT_API=openai
export CODING_ENDPOINT_BACKEND=https://api.openai.com/v1/chat/completions
export CODING_ENDPOINT_KEY_ENV="$OPENAI_API_KEY"
export CODING_ENDPOINT_MODEL=gpt-5.1-codex

# Anthropic-compatible (api.anthropic.com or a gateway such as
# https://api.deepseek.com/anthropic/v1/messages)
export CODING_ENDPOINT_API=anthropic
export CODING_ENDPOINT_BACKEND=https://api.anthropic.com/v1/messages
export CODING_ENDPOINT_KEY_ENV="$ANTHROPIC_API_KEY"
export CODING_ENDPOINT_MODEL=claude-sonnet-4-5

coding/endpoint/run-httpd.sh
```

`CODING_ENDPOINT_KEY_ENV` holds the key itself, not the name of another
variable. `CODING_ENDPOINT_BACKEND` is the complete endpoint
(`/chat/completions` or `/messages`), not a base URL.
`CODING_ENDPOINT_C_MODEL`, `CODING_ENDPOINT_COCOLOG_MODEL` and
`CODING_ENDPOINT_PYTHON_MODEL` override the model per language, and
`CODING_ENDPOINT_AUTO_MODEL` auto's; otherwise all four use
`CODING_ENDPOINT_MODEL`. Anthropic mode translates the
system prompt, `tool_use`/`tool_result` blocks and usage both ways;
`reasoning_effort` goes out as `output_config.effort`, and a model that
refuses the field is asked without it.

Codex ends a turn when a reply has no function call. If the reply ends on
an announcement of the next action ("I’m running the gate now"), the
endpoint puts it in the history, adds a nudge and asks the backend again,
returning the reply that actually calls the tool.
`CODING_ENDPOINT_CONTINUE=off` disables the guard, and
`CODING_ENDPOINT_CONTINUE_LIMIT` caps the extra calls (default `2`).

### Bearer tokens

`CODING_ENDPOINT_TOKEN` is optional. Unset or empty, the chat has no bearer
guard and the server warns at startup: it runs no claim of a reply, looks
nothing up in a repository and refuses the routes of bugyguard. Set, every
request needs `Authorization: Bearer TOKEN`, and `/health` answers
`"auth":"bearer"`.

It may hold one token or a comma-separated list, so several clients can
each hold a different one; spaces after commas are ignored:

```sh
export CODING_ENDPOINT_TOKEN="client-a-token, client-b-token"
coding/endpoint/run-httpd.sh
```

A request is accepted if its token matches any entry. Generate one with:

```sh
openssl rand -hex 32
```

or a 32-character base64url token like the installed one:

```sh
openssl rand -base64 24 | tr '+/' '-_' | tr -d '=\n'
```

No further encoding is needed: the endpoint compares the token verbatim.
A token must hold no whitespace and no comma; commas separate entries in
`CODING_ENDPOINT_TOKEN`. Then give each client its own:

- OpenCode: the provider's `settings.apiKey`.
- Codex: the provider's `experimental_bearer_token`.
- curl: `-H "Authorization: Bearer client-b-token"`.

The list is read from the server process's environment, so restart the
endpoint after changing it. Unset `CODING_ENDPOINT_TOKEN` only on a port
that is already behind another guard: without it the chat is open to every
client, and the routes of bugyguard are refused.

### Environment variables

The defaults are the DeepSeek-compatible ones. An empty value is read as
unset by the endpoint's readers.

| variable | default when unset | notes |
|---|---|---|
| `CODING_ENDPOINT_API` | `openai` | `anthropic` selects the Messages wire |
| `CODING_ENDPOINT_BACKEND` | `https://api.deepseek.com/v1/chat/completions` (`openai`); `https://api.deepseek.com/anthropic/v1/messages` (`anthropic`) | the complete endpoint URL |
| `CODING_ENDPOINT_KEY_ENV` | empty | no usable default; a completion fails until it is set. Holds the key itself |
| `CODING_ENDPOINT_MODEL` | `deepseek-chat` | used by each of the four models that has no variable of its own set |
| `CODING_ENDPOINT_C_MODEL` | empty → `CODING_ENDPOINT_MODEL` | per-language override |
| `CODING_ENDPOINT_COCOLOG_MODEL` | empty → `CODING_ENDPOINT_MODEL` | per-language override |
| `CODING_ENDPOINT_PYTHON_MODEL` | empty → `CODING_ENDPOINT_MODEL` | per-language override |
| `CODING_ENDPOINT_AUTO_MODEL` | empty → `CODING_ENDPOINT_MODEL` | the same for `auto` |
| `CODING_ENDPOINT_TOKEN` | empty | no bearer guard for the chat, and the routes of bugyguard are refused; a comma-separated list is allowed |
| `CODING_ENDPOINT_ALLOW_ORIGIN` | `http://localhost:3000,http://127.0.0.1:3000,http://localhost:4096,http://127.0.0.1:4096` | CORS allowlist |
| `CODING_ENDPOINT_REASONING` | `on` | `off`/`0`/`no`/`false` disables the pre-pass |
| `CODING_ENDPOINT_REASONING_MIN` | `2` | minimum checks, of `coding/bench/v2/ir_prep.pl` only since 1.18.0 |
| `CODING_ENDPOINT_REASONING_MAX` | `2` | maximum checks, the same |
| `CODING_ENDPOINT_TRACE` | empty | no trace file |
| `CODING_ENDPOINT_CONTINUE` | `on` | `off` disables the preamble continuation |
| `CODING_ENDPOINT_CONTINUE_LIMIT` | `2` | extra backend calls after a preamble |
| `CODING_ENDPOINT_REPEAT_LIMIT` | `16` | `0` disables the loop guard |
| `CODING_ENDPOINT_PORT` | `8787` | |
| `CODING_ENDPOINT_MAX_TOKENS` | `32768` | `0` leaves the client's limit |
| `CODING_ENDPOINT_CONTEXT` | `1000000` | advertised context |
| `CODING_ENDPOINT_TIMEOUT` | `600` seconds | the backend call's timeout |
| `CODING_ENDPOINT_HOST` | — | unused; `library(tcp)` binds every interface |

`coding/endpoint/README.md` lists the other variables.

### Connect OpenCode

```sh
mkdir -p ~/.config/opencode
cp coding/endpoint/config/opencode.json ~/.config/opencode/opencode.json
```

That file declares the provider **Reasoning Coding Art** with the four
models and their eight effort variants. Its `settings.apiKey` is
`{env:CODING_ENDPOINT_TOKEN}` in the repository copy; an installed copy
may carry the token literally, and it must match the running endpoint's
token (or be one entry of its list). Merge the provider into an existing
config rather than replacing it.

```sh
opencode -m reasoning/c
opencode -m reasoning/auto
opencode run --standalone --auto -m reasoning/c \
    "Write hello.c, compile it with clang, and run it."
```

`--auto` auto-approves OpenCode's shell and edit permissions. In the TUI,
`/model` (or the model picker) selects the model and `ctrl+t` cycles its
effort variants.

### Connect Codex

```sh
cp coding/endpoint/config/codex-model-catalog.json \
   ~/.codex/model-catalog.json
cp coding/endpoint/config/codex-reasoning.config.toml \
   ~/.codex/reasoning.config.toml
```

The catalog is what lists the four models in Codex's `/model` picker.
In `~/.codex/config.toml`, before any table, set the top-level defaults
and add the provider (the file `config/codex.toml` has the same text):

```toml
model = "auto"
model_provider = "reasoning"
model_context_window = 1000000
model_auto_compact_token_limit = 900000
model_catalog_json = "~/.codex/model-catalog.json"

[model_providers.reasoning]
name = "Reasoning Coding Art"
base_url = "http://127.0.0.1:8787/v1"
stream_idle_timeout_ms = 3600000
experimental_bearer_token = "TOKEN"
```

`TOKEN` must match the endpoint's bearer token. With the top-level keys
plain `codex` uses the reasoning provider; `codex -p reasoning` layers the
profile as well, and either accepts another model:

```sh
codex -p reasoning
codex -p reasoning -m python
codex -p reasoning -c model_reasoning_effort=high
```

Codex speaks the Responses API, which the endpoint serves; there is no
`wire_api` setting and no chat-completions mode. After changing the
config or the catalog, restart Codex's daemon so `/model` reloads it:

```sh
codex app-server daemon restart
```

### Check it

`coding/endpoint/test.pl` runs the local checks with no model and no
network but this machine's own:

```sh
COCOLOG_LIBRARY="$PWD/..:$PWD/../cocolog/library" \
    ../cocolog/cocolog -s coding/endpoint/test.pl
```

A live completion, and a Codex turn through the same endpoint:

```sh
curl -s http://127.0.0.1:8787/v1/chat/completions \
    -H "Authorization: Bearer $CODING_ENDPOINT_TOKEN" \
    -H 'Content-Type: application/json' \
    -d '{"model":"auto","messages":[{"role":"user","content":"Reply with OK."}],"stream":false}'

codex exec --skip-git-repo-check -m auto "Reply with OK."
```

Set `CODING_ENDPOINT_TRACE=/path/to/trace.jsonl` to record one JSON line
per model call (session, model, effort, messages, tools, usage and
seconds); `tail -f` it while a client runs.

## Benchmark

`coding/bench/` measures one call of DeepSeek at high effort against six
verification loops at low effort on twelve small C tasks: the requirement
alone, the requirement with obligations derived from a hand-written
controlled-English contract, obligations extracted from it by a model,
obligations derived from its keywords without a model, obligations added
after one failed attempt, and obligations added only after two.
`coding/bench/run.sh` sets the colon-separated `COCOLOG_LIBRARY` and runs
the seven modes; `coding/bench/paired.sh` runs the paired comparison, where
one first attempt branches into a plain repair and an obligation repair;
`coding/bench/tool.sh` runs the shipped tool itself over the same tasks.
The legacy README describes the modes, the token columns and sample runs.

`coding/bench/v2/` is the repeated-trial suite: one verifier, exact output
policies, repair cases a failing attempt may see and held-out cases it may
not, seeded trial order and JSONL results. Its Phase 1 covers `lcs`,
`stable_sort` and `mvccs_acid` with `plain` and `derive`; see
`coding/bench/v2/README.md`. It makes no model call in `--plan` mode, and
the pilot is not run without its spend approved.

`coding/bench/facts/` asks one model for the same tasks in two ways, for facts
(bugyguard makes the programs) and for the programs themselves, with one judge
for both. It is prepared and not run; its README.md has the rules and the price.

## Shape of a generator

1. Read the requirement.
2. Derive the checks: its words by keyword, or a controlled-English
   contract through the reasoner; no model call.
3. Build a contract prompt: the language, one complete program, code only,
   and the checklist.
4. Call `llm_chat/3` with `codegen_options/2` and the language's system
   prompt.
5. Strip a Markdown fence, if the model added one.
6. Compile the reply; on failure, return the diagnostic and the previous
   program to the model and try again.
7. If cases are given, run them under the sanitizers and repair a wrong
   answer or a report the same way.
8. Return or write the code.

The C generator module is `coding/c/codegen.pl`, its command line
`coding/c/run.pl`; it is deliberately small. The benchmark in
`coding/bench/` is where the prompt policy is measured.
`--auto-tests` removes the hand-written cases file: the model writes the
cases, and a second model—optionally through a second provider—writes a
reference program that drops the cases it contradicts. The remaining
limit is an error both models share; a second model family would close it.
