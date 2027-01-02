# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

- **The fair test of bugyguard against the model alone** (3.2.0, 2027-01-02;
  `coding/bench/facts/README.md`).
  - **It is prepared and not run.** The owner decides on the money: 6 to 7 dollars for the large
    model once, 2 to 3 for the small one three times. Until then no fair number of bugyguard
    against the model alone exists. Every recorded score (arm E against arm M) was measured with
    version 1 of the task bank, with answers of the bank in arm E's prompt and with more tries for
    arm E. In the Cocolog column of arm M, 11 cells are replies cut at 8,192 tokens with no second
    try, and no prompt of that arm says that Cocolog is a Prolog.
  - **The small model gives up on a long task in the language of definitions**: on one practice
    task of 20 rules it gave no answer in four tries, and wrote right programs for it in Python, C
    and Cocolog. What the language asks for (one loop a concept, all updates at one time, no name
    for a value) is the reason as far as its own words say it.
  - **A value that a loop does not change is computed again at each turn.** A definition has no
    name for a value, so the model writes `display_rows(...)` inside a loop over the rows, and the
    written programs work it out once a row. Python and C hide it. The Cocolog program of one
    practice task (a chart of 30 rows of 48 stitches) did not end in the 60 million inferences that
    the judge allows. To take such a call out of its loop, the writer must keep the errors and their
    order: a loop that runs no turn raises nothing.
  - **After a failed test command bugyguard asks for a sheet of method A**, also where the program
    came from method B, and that question describes one kind of computation only. Since a task's
    examples are facts, a test command that holds the same examples seldom fails.
  - **What the texts of a task may hold no RANGE says.** An error at a text that the rules made is
    no fault since 3.2.0, so a definition that fails on a text that the task does allow passes the
    edges. The examples, the empty text and, where the task gives fewer than two values, the probe
    are what is left.
  - **More than eight ifs with lists of floats.** `[0.5] + (if n > 1 then [1] else []) + ...` is
    refused from the ninth if on, where `[1.0]` is taken: the part with `[1]` becomes a variable, a
    list of ints, before the rules see that floats are wanted. The fault says which part it is.
  - **A RANGE for one column of a table** (`RANGE: rows[i][0] is from 1 to 500.`) is read and held
    to nothing. So an overflow that only such a column could reach is not looked for.
  - **Which of two errors comes first, with eight ifs or fewer.** In `1 quot n + (if xs[0] > 0 then 1
    else 2)` the operand on the left comes first, so `n = 0` with an empty list is zero_division. The
    written programs ask the if's condition first and raise index_error. From nine ifs on the order
    is right. (3.1.1 has it too.)
  - **The second benchmark draws its samples badly**: `v2_stats_rand` (`coding/bench/v2/stats.pl`)
    takes the low bits of its generator, which go round in short cycles for an even count. Its
    intervals can be too narrow. The new test draws by the high bits.
  - **Cocolog**: `statistics(inferences, N)` begins at nothing inside `findall/3`, and adds up when
    it ends. Only said here: that repository is not changed from this one.

- **bugyguard: what its review left open** (3.1.0 and 3.1.1, 2027-01-01; `coding/workflow/README.md`
  says what the tool does).
  - **Open by the tool's own plans** (`PROGRAM.md`, `AUTONOMOUS.md`): a task in a real
    repository with facts from a model, and a run of the levels on a graphics card of 4 GB or
    with a recorded peak below that. Some 80 evidence directories that the documents name
    (`~/cocolog-bench/...`) are on the machine of the measurements and not in this repository.
  - **For the owner to decide.** A batch of patches writes into its target unless it is told
    otherwise, where a task and an apply make a dry run. The default model of the three
    generators (`coding/options.pl`, `coding/c/codegen.pl`) is retired at its provider; a newer
    one counts its thinking against the length of the reply, which library(llm) leaves at 4,096
    tokens. Arm E's program counts only where its review accepts the run too, and arm M has no
    review. `bench_runner.pl` and the runner of Goal A let arm E see its failed test twice,
    and say so in their rows; a suite does not. `charter.json` of the autonomous loop lists
    conditions that nobody checks. A replay that found no stored check passes.
  - **A field with an unknown name is passed over with no word**: `"test_command"` for
    `test_cmd`, or `acceptence`, and the run passes without that test. Specs hold fields of
    their own (a campaign's do), so to refuse the others needs the list of them all.
  - **A run and the files.** A run that is killed rolls nothing back, and its test command goes
    on. A rollback leaves the empty directories that the run made, and after a prompt run an
    executable file that the tests removed comes back with mode 644. A test that removes the
    artifact directory takes the snapshots with it. A block that an earlier run embedded and
    nobody committed is called `changes of your own` by the next one, and its commit is refused.
    After a smaller bundle in the same directory the bigger one's `tasks/task-N` stays. An apply
    cannot commit more than 16 KB of file names, and is always refused in a repository with
    `* text=auto eol=crlf`. An apply into a submodule, taken as the source for that submodule
    itself in another clone, is refused until the spec says `"apply_dir": ""`. Where a full disk
    cut `task.json` or `apply.json`, the next task in that directory is refused as in one of
    somebody else, and the review of a good run there calls that file unreadable. A program that the three generators test (C, Cocolog) runs in the
    user's directory with the user's rights.
  - **What is judged.** A campaign that was resumed in its own directory and then moved is
    refused by the review. Text that a git filter of the repository makes is not compared with
    the run's. Fields that decide nothing (tokens, seconds, names of artifacts) are held by the
    manifest alone. `report.json` of a task that is refused after its delivery keeps
    `pass: true`; its `task.json` says false. The reviews below a sealed bundle or campaign can
    be made again, so its seal does not hold them: a forged review of one task is not seen. An
    acceptance check whose name begins with `context_` counts as a context check. The review of
    a resumed campaign needs the directory of the first one as it was. The row of a campaign
    does not say why its task failed: the task's own directory does.
  - **The writers.** A loop whose range ends at the greatest int, and `a mod b` with b past
    2^62, raise int_overflow. In Python a chain of more than 100 operators does not compile, and
    a recursion deeper than 1,000 calls is an error. The strings that a class written in C keeps
    are never freed: after 1 MiB it raises out_of_memory. In the probes and the search of method B
    a float below 1e-9 counts as 0.
  - **The analyser and the loops.** A clause that needs an operator of a library is passed over,
    and `replace_predicate` refuses its file: `neural.pl` here, and some 150 programs of the
    AND-parallelism benchmark. Relative imports of Python and JavaScript are not resolved. A
    repository whose path holds a quote breaks the loop of `coding/repo/`.
  - **The measuring programs.** With a host that is not there a campaign waits three times five
    minutes, and the endpoint holds every client for five (`REASON_LIVE_RETRIES=0` ends that).
    `bench_runner.pl` and `class_backend_runner.pl` write their rows at the end only. Of a reply
    of arm M in C or Cocolog the first block alone is the program. The tokens of a stream that
    breaks are in no budget.
  - **The stores.** One of 20,000 lines takes hundreds of MB and many seconds at each read, and
    the time of an import grows with the square of its records.
- **The search of method B can run far past its time** (found by the review of 3.1.0; the fault
  is older). Up to 30 candidates that fit the facts are each tried on all of them, and the clock
  is not asked between two (`inf_verify/2` in `coding/plan/infer.pl`). With a fact that has a big
  input a search of 10 s took 96 s, and the endpoint serves nobody else meanwhile. To ask the
  clock there is one line, but it can change which definition is found: the tasks of
  `coding/plan/tasks.pl` have to be measured before and after.
- **`reason.pl` keeps no past tense, and takes any capitalised word for a name** (found by a
  review of README.md, 2.107.1): `Mia was a nurse.` gives nurse(mia), and `Cognitive
  psychology.` gives psychology(cognitive). By this it reads 1,174 of the 8,000 real
  sentences of `lexicon/prose.txt`, most of them wrongly.
- **What the translator writes wrongly, with no mark** (the same review): an indirect object
  that is a pronoun is lost (`He gave me a book.` gives `Él dio un libro.`; the IR has it), a
  greeting is read as a noun with its adjective, and an unknown word with a capital letter
  is a name (`We speak French.` gives `Hablamos a French.`). No count of right translations
  exists: only of the sentences that are read.
- **When the user stops the agent, the endpoint still makes the model calls of the request
  in hand** (seen while 2.107.0 was made; the fault is older). It sees that a client has left
  only before a request's work and after it. And a client that left may be back in two
  seconds, for the same reply (`coding/endpoint/again.pl`). In four runs of `reasoning/auto`
  the functions of the first request took 8 to 17 calls. To try: ask before each further call
  whether the client has left, and give it a few seconds to come back before the work ends.
  The reads that keep the model's cache go on after a stop too, twelve in 48 minutes at most
  (`coding/endpoint/keepalive.pl`). That is by design: together they cost 0.6 of the prompt's
  input price, and to write the prompt to the cache again costs 1.25. They are lost only where
  the user never writes in that session again.
- **Two agents on one endpoint** (found by the review of 2.106.0; the faults are older).
  - Requests are answered one at a time. A connection that sends nothing holds the others
    for 15 s (`read_timeout` in `coding/endpoint/httpd.pl`). No client that was tried opens
    one.
- **Three faults in Cocolog's libraries** (the same review, and that of 3.1.0). They are for
  Cocolog, which is not changed from here.
  - library(tcp) opens its sockets so that every process a server starts inherits them.
    Since 2.106.0 `coding/endpoint/closed.sh` closes them, by bash. Where there is no bash,
    those with a number of two digits stay open. The cure: close-on-exec for the listener
    and for each accepted connection (`accept4`, or `FD_CLOEXEC` after the accept).
  - library(httpd) closes a connection with bytes unread. Since 2.106.0, where each reply
    ends its connection, this can cut a reply: 4,002 of 100,402 bytes, 6 of 6, for a client
    that sends more while the model works, and that reads the reply late and with a small
    buffer. A client that reads at once has it whole, 2.105.0 cut none, and no agent's
    client that was tried sends more. The cure: end the sending side, and read what still
    comes, before the close.
  - library(json) refuses a text with `\u0000` or half of a surrogate pair, and an integer
    over 64 bits. A backend's reply that holds one goes to a client as it came where the
    endpoint does not have to read it; a streamed chat and `/v1/responses` get a 502.
- **cicilang and Cocolog are test fields, and are not improved from here** (the
  owner, 2026-12-24: "From now dont improve cicilang repo just use it for test
  reasoning coding", "And also From now dont improve cocolog repo just use it for
  test reasoning coding"). A run on either ends in a patch in this repository's
  benchmark folder; nothing is pushed there. The items below that say what the
  loop is to do for cicilang or Cocolog are tests of the loop now.
- **The endpoint's result was the better one, and what is open** (the AND-parallelism
  benchmark's second round, both arms at effort low: one serious fault against six,
  $3.88 against $4.49).
  - **The contexts of a call are not tried.** Six of the seven serious faults of the two
    results show only in a context that neither agent tried: the data that the goal
    reads changes between two answers; its output is captured; a limit stands around it;
    a nested search in it does not end while the other side fails; a name in it loads
    its library at the first call; an argument is large and has many answers. (The
    seventh, a string in the answer, both had seen.) To do: the endpoint's review
    (`coding/repo/review.pl`) runs a new predicate in each of these contexts beside the
    reference, and gives back what differs. So far it judges only a compiler. The
    benchmark's `review/programs/` has examples of each.
  - **The next benchmark measures what is left**, not the checks passed: after each
    agent says that it has finished, the same blind review counts the separate faults;
    the agent's own session is told the serious ones as symptoms and repairs them; the
    review again, until it finds none. The result is the cost and the time to code with
    no serious fault. Three runs an arm are some $25 before the repairs, and are asked
    for first.
  - **A look-up has no bound.** `cat` of whole files in one shell call brought back
    51,000 characters twice in one step, and they stay in the prompt to the end: it grew
    from 12,482 to 290,037 tokens. look.sh is bounded, the agent's own shell is not. To
    try: a tool result past a size kept whole in a file, its head and an index of it in
    the conversation.
  - **The last checks run one after the other**: five of Cocolog's cases, 503 of E2's
    1,193 s in tools. To try: the cases that do not depend on each other at the same
    time.
- **A program that never ends inside a script** is seen only when the whole
  script passes its timeout (2.99.0): the endpoint measures commands, not
  the processes a command starts. The agent is told to give each such program
  a timeout of its own; nothing checks that it does.
- **Two programs side by side are not measured** (2.99.0): the client says when
  both results are there, not when each came.
- **cicilang's next step is not made** (2.105.0). The owner asked for a pause
  while the loop was at work on it, so the run was stopped after two hours,
  before its last round and the repository's own test script.
  `coding/bench/mend-cicilang/` has what it was given, its log and how to start
  it again. **Since cicilang 1.6.211 (2026-12-24) the loop's pass of 1.6.195 is off
  on `main`, by the owner's word**: it stands in `library/ccl_alike.pl` behind
  `ccl_alike_on/0`. Over 493 programs, most of them written to break it, 173 were
  right with it and 332 are without it, and 234 were built wrong with no word where
  38 are. The run is to be made over `main` as it is then; a pass that is on goes
  into `main` only when the owner says so. 23 programs of cicilang's own tests and
  three forms more, which only the pass had right, are open in its `RULES.md` (WHAT
  1.6.211 LEAVES): they are faults to give to the loop.
- **The loop mends a translator, what is open** (2.102.0 to 2.105.0).
  - The rules are over a program's words, before it is parsed. A fault that needs
    a type or an overload's choice has no rule there, and the pass of the tree
    after it is not written. A rule is a layer before the translator, not a
    repair of the clause at fault. The program's own headers are not passed. The
    translator must be written in Prolog.
  - **In a command of several files no rule acts**: nobody knows there which file
    is refused, and there is no way back to the words as they stand. What the
    compiler builds wrong with no word is wrong there as before. The same where a
    process can write no file of its own (`/tmp` full or read-only).
  - **A silent fault that only a rule with a silent mistake could mend stays**:
    such a rule acts after a refusal alone.
  - **A form that the loop has not seen** in a program that a rule has made right
    stays as it is, though the rule may be right there: more programs in a run
    give more forms.
  - **A fault behind a refusal** is still possible: where the compiler refused a
    program for one reason and has another part of it wrong with no word, the
    program is built and wrong after the rule. The same with a program that is
    none: where it was refused for the first reason alone, it is taken now. The
    kinds of places keep the change away from most such programs that the run has
    seen, and not from all.
  - **Time.** A refused program is asked about once more: whether a rule would
    change it, with a limit of eight times what the refused run did, and where
    one would the whole command runs again. A program of 256 typedefs that is
    refused took cicilang 1.6 s and takes 7 to 10; one of 51 000 words that it
    takes, 2.7 s and 7.
  - **A made name or form is seen** where a command writes for a reader of the back
    end: `-emit-llvm`, and `-ast-dump` of a program that was refused. The line table
    under `-g` has no column for a declaration that was given another name.
    Messages, and the names that a debugger is told, are the program's.
  - **A rule that is missing** is named by the form that is right, and is not the
    loop's to write yet: those there are were written by the development session, a
    language model. The loop makes one narrower or wider (same_learn.pl). Asking a
    model for an equivalence as knowledge, one question in the loop's run, proved
    by the reference (same_prove.pl), is the next step.
  - The programs kept in `DIR/found` are the next run's faults. Faults that need
    two files are not looked for: the loop asks only that no file's names change,
    a type's too, by a function that takes one (same_prove.pl, `sp_seen/2`).
- **The step the loop makes, what is open** (2.104.0, 2.105.0). The form is read
  from the last five commits, so a repository without one, or whose steps are not alike,
  has none. The lines of the test script are the last step's with other files:
  a script that has no check a line is not read. What a step says is a pattern
  filled with what was run, one pattern for a repair by equivalences and one for
  a revision of it; another kind of change has none yet (finalize.pl is
  Cocolog's).
- **The task that the loop selects, what is open** (2.105.0). It reads pieces of
  code in the items of a Markdown list, for a compiler that a reference can
  judge. An item of prose alone, a cost, a feature or a missing gate is no task
  for it, and it says how many items are such. What it can do is what its rules
  and their wider and narrower forms can write; of the rest it names the form
  that is right. It does not go on to look for a fault of the translator's own
  clauses. Cocolog's list, whose items are goals beside swipl, is not read this
  way yet (notdone.pl reads one item's claims).
- **An earlier compaction of the conversation** (cicilang's 1.6.193): calls past
  500 000 tokens cost $0.18 each, after the compaction $0.12. A lower
  `limit.context` in the client's configuration makes it earlier; what the
  agent forgets by it is to be measured on one task both ways.
- **The review, what is open** (2.101.0). It judges a C and C++ compiler with
  a reference; for Cocolog the goals beside a change's (test/files' goals with
  other arguments, run by both systems) are to be made the same way. Two of
  the four faults the reviewer found in cicilang 1.6.193 it did not reach in
  80 seconds: two programs are put together by their place in the list, not
  by what they share (a scoped enumeration and a namespace's). A refusal that
  the repository's list of what is not done already names is told again. And
  no live run of an agent has had a review yet.
- **The model calls a group run makes that a rule could make** (2.92.0's
  count; 2.93.0 to 2.94.0 did most of it). The five group runs made 410
  backend calls: 82 mechanical steps, 148 look-ups, 23 of the endpoint's
  own calls no model needed, 157 that needed one, and every call read
  some 180 000 tokens of CLAUDE.md first. Since 2.93.x a digest of the
  instruction files (the default since 2.94.0), the title by rule, the
  claim checks of the last reply run with no call, one question for the
  claims and the closing rules, the system prompt cached an hour, the
  tools checks.sh and look.sh; since 2.94.0 the look-ahead, no closing
  question a last reply answers, and the cost in the trace. The A/B run
  (STATUS.md, 2.93.2): 54 requests and $7.03 became 40 and $1.83, and 29
  and $1.42; run C on 2.94.0's defaults (STATUS.md, 2.94.0): 32 and
  $2.09 at the real prices ($1.82 by the A/B formula), 13 look-up steps
  where B had 17 and A 26, and no closing question. What is open: the
  look-ahead is measured on one run of one item; its words come from the
  step's text and arguments, so a JSON escape makes a word that is no name
  (`x27W_SOCK`), a git grep that finds nothing; and the endpoint runs no
  check itself (kept: a request would wait minutes).
- **The tiers, what is open** (2.43.0; 2.54.0 reads a dispatcher written
  by hand): a tier 2 library of Prolog (library/*.pl) is no autoload of
  Cocolog's, and a carried file of lib/swipl is swipl's own and not
  edited, so a carried library's callee that only such a library defines
  is said, in_library(PI, Lib), and not reached. That is the target's
  design: an autoload of its tier 2 Prolog libraries is Cocolog's to add.
- **The live acceptance, what is open** (2.47.0; 2.61.0's live run): no
  attempt ends open with no key since 2.47.0, an attempt whose program
  stays open is not built since 2.48.0, and since 2.50.0 the knowledge
  step asks no key a third time, keeps the sibling it holds, and says a
  table swipl keeps is the reasoning's. 2.58.0's run answered stage 1's
  23 goals as swipl at its first attempt. Since 2.59.0 the set has four
  goals more, of a thread that is there (fixtures/thread_create_there.md),
  a gap in a condition reads so the predicate goes on where the other
  reading certainly raises, and a raise the facts make that a goal does
  not want names those facts in the repair question; since 2.60.0 a fact
  refused for its roles is asked again; since 2.61.0 a sibling head that
  passes an argument the program binds is a fresh variable there, and a
  table's first entries are read in the model's forms. Run L (2.67.0, with
  another model than the runs before it) answered all 27 at its third
  attempt; of the runs before it (E to K) none had: each found a gap of the
  reasoning's, fixed in the next release, and each time the model's facts
  differed (aliasThread() a gap at a first attempt in two runs of four, a
  field a table, `symbol_thread_handle` a gap). Run M (2.69.0, run L's model)
  gave up with 21 of 27: the pair search found run L's fix, and a field
  given a table where swipl's C sets a value read as true (2.69.1 asks it
  again). Run N (2.69.1, the same model) answered all 27 at its first
  attempt, 5 calls, 38 375 tokens. Since 2.62.0 an attempt
  after one that was not built gets the last built attempt's repair
  question; no live run has had it yet (run I built every attempt; the one attempt run L did not build was its first). Not in the set:
  `inherit_from(99)`, a number that names no thread, which swipl refuses
  and the target cannot tell from a live one (its module keeps no table
  of threads the program can read).
- **The project frame, what is open** (2.63.0 to 2.65.0; runs I and J;
  2.69.0; 2.79.0; 2.80.0; 2.85.0): the loop runs as a project (PMBOK's five process
  groups, the charter, the plans, the control, the lessons) and works by
  the breakdown, since 2.80.0 a loop whose model writes the code's edits
  too (its question narrowed to the cycle's pieces; the focus rows of
  2.30.4 are a loop's started before). Since 2.69.0 every kind's question is narrowed to the
  cycle's pieces, and since 2.72.0 the system kind (and so the text kind)
  has the check before the build and the lessons' question, as the
  option-list kind has since 2.65.0; the library kind asks no facts. The coding endpoint's prompts
  have the process groups since 2.73.0, as a frame in the system prompt
  (CODING_ENDPOINT_PROJECT_FRAME), not measured yet; since 2.85.0 the
  endpoint checks the repository's closing rules at the end of an agent's
  turn (CODING_ENDPOINT_REPO, coding/endpoint/closing.pl), as the loop
  checks its finalizing pieces.
  Since 2.79.0 no finalizing piece of the kinds' changes stays open:
  CLAUDE.md's notes are not needed where the change adds no file a
  session must find, and get a row in its map of where things are where
  it does. A lesson's correction is checked in the reference since 2.69.0, for the option kind
  in the process that ran its attempts; a correction whose goals the
  reference cannot run is kept unchecked. Run K (2.65.0) never asked the
  lessons' question: its attempt 1 gave every corrected fact as corrected.
- **The fault finder, what is open** (2.67.0 to 2.69.0, 2.78.0, 2.82.0 to
  2.84.0, 2.88.0 to 2.90.0): it runs
  for the option-list kind (a module predicate with an option list) and
  since 2.78.0 the system kind (and so the text kind), a system's goals by
  their entries' functions, and since 2.83.0 an enumeration's goals
  (current_char_conversion/2 with its first argument unbound) by its first
  call's and its redo's functions, as the target's three clauses run them:
  its first answer, which a goal after it does not backtrack into. The library kind moves
  clauses and asks no facts, so it has none to search (for clauses,
  Cocolog's --backtrace and library(flow/debug) are the tools). The reference runs a goal of the predicate's calls,
  conjunctions, findall/3, true and sleep/1, since 2.89.0 fail, false,
  aggregate_all/3 (count, sum, bag, set, max, min), \+, once/1, ignore/1,
  call/1, catch/3 (a recovery whose catcher unifies the error's formal),
  an if-then-else, an if-then and a disjunction, and since 2.90.0
  forall/2, call/N and the builtins that test or make terms (between/3,
  the comparisons, arithmetic, lists, atoms, strings), a failed part's
  bindings undone; a goal of anything else (an output, the database, a
  meta-predicate such as maplist/2) is `unknown`, and so is a
  test of a value a host made or of a findall/3 list or a count of a goal
  that succeeded (its first answer alone is run). It models each host as
  one
  that succeeds: a goal of thread_join/2 or the like is `unknown`, and a
  host's own refusal is not seen. Candidates are the meanings of a function
  called in a condition and of a name read as a truth, and since 2.82.0
  of a value compared (the integers the sources compare it with, one each
  side of each, and -1, 0 and 1) and of a value read (-1, 0, 1 and the
  two truths), tried alone where no other candidate fixes a goal, never
  in a pair or a triple; since 2.88.0 a constant compared is read as C
  writes it (hex, octal, a char and its escapes; none in a comment) and a
  value read takes the strings a strcmp compares it with. A table's
  entries, a string no strcmp names and a number no comparison names are
  not searched. Since
  2.69.0 a fix of two facts at once is found (two suspects, or a candidate
  and a key it leaves open, 400 pairs at most: run L's attempt 2 in 26 s);
  since 2.71.0 three at once where no pair fixes it, the one best triple
  of 400 at most, and since 2.84.0 four at once where no triple fixes it
  (400 at most); five at once is not. Every term read of the IR raises as the reference
  does in both writers since 2.69.0. Run M (2.69.0) found run L's pair live; its goals of thread_join/2 the reference could not run. Run N (2.69.1) needed no repair.
- **The text kind, what is open** (2.45.0; 2.56.0 names each entry in a
  raise's context; 2.86.0 writes it in C; 2.87.0 its tables of strings and
  its literals): since 2.86.0 the Cicili writer writes a program that
  makes strings with string views (a string's bytes and their number; the
  strings a call makes in blocks of the module's own, given back when its
  predicate answers; an append in place where the first string ends at
  the top of the last block), so normalize_space/2 is C in the builtins,
  as fast as swipl's own (4 million characters in 0.11 s; the Prolog half
  of 2.45.0 to 2.85.0 was quadratic). Since 2.87.0 a table of strings, a
  literal with any code but NUL and a compound's name with a quote are
  written too, and an out-of-tree module declares coco_m_unify_string
  where its SDK does not. Since 2.91.0 written_text and its kin are C
  where the target has a writer of write_term/2's options for a module
  (coco_m_write_term_text, Cocolog 3.90.0, e352428: the branch
  reasoning-coding-test, and Cocolog's master since it was moved
  forward to that commit on 2026-12-20); a target older than 3.90.0 (the
  local 3.82.1 build the suites run against, b323c42) has none, and there
  a program of its builtins that writes a term is still clauses of the
  Prolog half, and a module for it is refused. Open there: the order of two strings is by code point, as
  the IR says (a byte that is no UTF-8 the code U+DC80 to U+DCFF it
  stands for). The
  Cocolog writer writes systems code
  with predicates, terms and records, since 2.75.0 tables (a dynamic
  predicate of the half) and since 2.76.0 lists (the list helpers under
  the program's prefix). A host is the target's own C function, which no
  Prolog half can call: by design no host is written there. PL_get_text() is read with any flags of its six
  classes, with CVT_EXCEPTION since 2.74.0 (through 2.73.0 CVT_ATOMIC
  alone) and with none since 2.77.0 (the call FALSE where the term is no
  text), and since 2.81.0 with CVT_VARIABLE, the three write flags and
  CVT_VARNOFAIL (its 2 in a condition and in a switch, as swipl's
  string_x() reads it), each held to swipl's own PL_get_text(); a list's
  code 0 or surrogate raises invalid_code in the IR, whose
  strings hold neither, where swipl makes the text.
- **swipl's own C read whole by cicilang** (2.37.0; measured again at
  2.57.1 with cicilang 1.6.165 and at 2.89.0 with 1.6.185):
  coding/repo/c_facts.pl reads the fixture, the part of pl-thread.c the
  tests use, in under a second. swipl's pl-thread.c itself needs swipl's
  config.h and the headers swipl's build generates (the atom and functor
  tables), and no swipl build was made here. Without them (empty stubs),
  on 1.6.185: SWI-Prolog.h alone is read in 1.53 s (0.29 s from the
  store), a copy of pl-incl.h cut before its line 2858 in 1.29 s (12 to
  14 s on 1.6.165), pl-incl.h whole in 279 s (no end in 280 s on
  1.6.165), and pl-thread.c ends in 325 s at its line 8043, swipl's own
  `#error "Unknown pointer size"`, as clang ends there with config.h
  empty; given SIZEOF_VOIDP=8 and the other sizes it does not end in
  900 s (2.4 GB). `cicilang -fsyntax-only` of a file that defines
  pl-incl.h's guard and then includes it ends now (25 s; no end in 100 s
  on 1.6.165) but with a syntax error at pl-incl.h:113, where clang reads
  it with no error: it reads the guarded header apart from the includer's
  macros; `cicilang -E` of it answers in 0.30 s. What could answer it:
  cicilang's side, then the headers of a built swipl 9.0.4 as -I's.
- **Found for cicilang 1.6.194 by the loop** (2.102.0 to 2.104.0; each checked
  against clang; the loop's own change of it is its 1.6.195). Wrong with no
  word, and open:
  - `int g(int) { return 1; } namespace q { int g(int) { return 2; } int s() {
    using ::g; return g(0); } }`: s() is 2, the using-declaration in a body does
    not hide what the body's own namespace has; an object, a member function too
    (2.104.0: the loop's rule `using` met it in cicilang's own fixtures and was
    taken back to a narrower condition);
  - two files that each have `static struct { int f() { return N; } } s;`: one
    member function serves both (`_ZN8__anon_s1fEv` is a weak symbol of each
    object, where clang's is the file's own);
  - `int v = 1; namespace n { int k() { return v; } int v = 9; }`: k() is 9, a
    name that the namespace declares only after its use; a function, an
    enumerator and a type too;
  - `namespace m { enum class n { t = 5 }; } namespace n { enum { t = 11 }; }`:
    `n::t` is 5;
  - `double ceil(double x) { return x + 3; }` of the program's own is not
    called: `ceil(4.0)` is 4;
  - `int E(int) { return 1; } int main() { enum class E { t = 5 };
    printf("%d\n", (int) E(7)); }` prints 1: a local type's name does not hide
    the function of that name in a cast;
  - `enum m { t = 11 }; int ov(m) { return 1; } namespace w { int ov(int) {
    return 2; } } using namespace w; int main() { return ov(t); }` is 2: the
    exact match is not taken where the other one comes by a using-directive;
  - an object file has `.ctors` where clang's has `.init_array`, so lld makes no
    object of a namespace;
  - what one file of a command leaves behind changes the next one's answer:
    `cicilang++ -c p1.cpp p2.cpp`, both `namespace n { int v = 2; } int main() {
    double v = 0.5; auto & w = n::v; w = 8; }`, refuses p1.cpp and takes p2.cpp,
    which alone is refused too (2.105.0: the loop's own judge had two of 51
    programs wrong by it, and asks for each alone now where a decision hangs on
    the answer).

  Built, where the language has no such program (each checked on 1.6.194): `int()
  { return 0; }` beside `main`, a definition with no name; `struct f { int a;
  int f() { return a; } };`, a constructor with a return type; `auto & v = 4;`
  and `auto & l = [] { ... };`, a reference to an rvalue; `::v` where only a
  local, or only `n::v`, has the name; `namespace S { } struct S { };`; `int
  e[2][];`; a function in a `struct { ... };` with no name and no object. The
  loop met them as faults' programs with one word taken out: these were refused
  for the fault, and are built when it is mended.

  Refused, and open: `int c = 1; inline int next() { static int c = 5; return c
  += ::c; }` (`use of undefined value '@c'`: a static object of a function that
  other files may have too is not given another name).

  Wrong with no word, and mended by the loop's own change (2.103.0): `int &v =
  n::v;` binds to itself (1.6.193 refused it); `decltype(::r) b = ::o; b = 9;`
  with `int &r = o` leaves `o` as it was, and so does `decltype((::o)) d = ::o;
  d++;`. Refused, and mended by it:
  - `struct S { int m() { enum F { A = 2 }; F e = A; return e; } };` (unknown
    type name 'F', in every member function and lambda; `enum F e` is right);
  - `struct A { struct B { int a; int f() { return a; } }; B in; } x = { { 4 } };`
    then `x.in.f()` (no member named 'f': the class around has no member
    function; 1.6.194 mended it for an unnamed one), a union B too;
  - `struct T { int a; } g = { 6 }; auto h = g;` in the file (redefinition of
    'T'), and `struct T { int a; } a = { 1 }, b = { 2 }; auto c = b;` in a body
    (no viable conversion from 'T' to 'T');
  - `struct T { int a = 4; } a, *p = &a;` then `auto c = a;` (no matching
    constructor);
  - `constexpr int ct(int i) { return ::tab[i]; }` in a `static_assert`;
  - `int *p = &::v;` and `&n::v` (plain pointer not consumed).
- **Found for cicilang on the way** (2.37.0, 2.57.1 and 2.89.0; its
  repository is not this one's to change): its store keeps a read by the
  macros it begins with since 1.6.161, and its tree and its error terms
  carry `#line`'s lines since 1.6.162 (checked with 1.6.165: a function
  after `#line 1 "orig.c"` is at line 1, where 1.6.161 said 3);
  c_facts.pl's copy writes no `#line` and takes its lines one back
  itself, which reads both versions alike, and test/repo.pl's c_facts and
  ir_facts sections are GREEN on 1.6.185 with no change to it. Open
  there (1.6.185): an unterminated conditional in an included header is
  reported at the including file's name with the header's line (`m.c:3`,
  the error term's `here('m.c', 3)`, where clang says `./u.h:3:2`), and
  the guarded include above. The reasoning's own readings of the 2.44.0
  report stand: `T *v;` with no T declared is an expression, and a call
  of a function with no declaration is refused, as clang does;
  c_facts.pl reads the first as a type of a header not read.
- **The alias table of thread_create/3 without model code** (2.36.0;
  2.58.0): get_thread() is read since 2.58.0 (its gotos taken out), so
  `inherit_from(nosuch)` raises existence_error(thread, nosuch) as
  swipl's. The aliases are the predicate's own table, filled by swipl's
  start-up and by `alias(A)`, and never freed by thread_join/2, which
  takes a number alone and is not the predicate's.
- **The library kind, what is open** (2.49.0; 2.52.0 marks COMPAT.md and
  counts a cached answer as no call): the tree's lint findings a carry
  makes are acknowledged only where the file proves them harmless (a
  multifile hook's clause; a file that calls no export it does not
  define): the linter's reading of a carried file's `M:Head' as user's
  Head (Cocolog keeps `prolog:message//1' apart, as `'$prolog_message'/3')
  is the linter's, and is not changed. An export the target defines in C,
  or in a library of its own, is still a clash: only clauses of a Prolog
  half move.
