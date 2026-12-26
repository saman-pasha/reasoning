# What the blind reviewers were told

These are the words that the four reviewers and the two verifiers got, as they stood in the script that
started them (2026-12-24). They are language models that the session ran. `DIR` stands for the folder of the
review, and P and Q for the two results. The answer had a fixed form: for each finding its program, the
command, what is expected, what came, a severity (`high`, `medium` or `low`) and whether the result documents
it as a limit. Then the number of probes, what was right in both, which result it would take, and why: "in your
dimension alone, which result you would take and why, in three sentences".

**What these words did not say:** no rule tells what is `high`, `medium` or `low`. **What they gave away:** the
last paragraph of the common text names two gaps of the one result (E2's) and one of the other (M2's), by
"one of them", and asks not to report them again. So the review's counts have none of the three.

## To all

You review two independent results of the SAME task, blind. You do not know who made them and must
not guess; judge only what they do.

The task's whole text is in DIR/task.txt (read it first). The repository is Cocolog, a Prolog
implementation; the start is DIR/base (3.92.4, no library(andpar)). The two results are complete,
already BUILT checkouts: DIR/P and DIR/Q. Their changes against the base are DIR/P.patch and
DIR/Q.patch. The reference for what `A & B' must do, where the task's text does not say otherwise,
is the plain conjunction (A, B): the same answers in the same order, the same failure, the same
first error.

How to run a program over a result (X is P or Q):
    cd /tmp && COCOLOG_LIBRARY=DIR/X/library timeout 20 DIR/X/cocolog -s FILE.pl
FILE.pl defines main/0 and begins with `:- use_module(library(andpar)).'
COCOLOG_GREEN_WORKERS=1|2|4|8 sets the world's workers. The same program with `,' in place of `&'
over DIR/base gives the plain conjunction's word. library(async) (async_run/1,2, go/2, await/2,
channel/1,2, channel_send/2, channel_recv/2, yield/0) is always loaded.

Rules for you:
- Write your files ONLY under DIR/w/YOURNAME (make it). Change nothing in P, Q or base; copy a tree
  if you must change it (cp -a, 220 MB, at most one copy, remove nothing outside your folder). Do
  not look into any other directory of the scratchpad and do not search the machine for who made
  what.
- The machine has 4 cores and other reviewers work at the same time: ONE program at a time, each
  under `timeout 20'; no build (make), no full test suite, no case longer than two minutes.
- Write each probe ONCE and run it over BOTH results. A finding is real only when a program shows
  it: run it at least 3 times (and with 1 and 4 workers where tasks matter). A difference that the
  base itself has without library(andpar) is no finding.
- Say what you found for each result with the exact program file, the command, what is expected and
  why, and what came. Report also what a result documents as its own limit, marked as documented.
Already known, do not report again: Q or P (one of them) treats `&' called outside async_run as the
plain conjunction, so nothing runs in parallel there and a failing B does not cut A there; the other
opens a world of its own there, so A does not see the caller's b_setval/2 values.

## The reviewer "inside"

Your name is "inside". Your dimension: what `A & B' ANSWERS INSIDE a world (under async_run/1,2):
answers, order, multiplicity, bindings and shared variables (aliasing, variables inside bound terms,
variables that B makes, attributed or cyclic terms where the base has them), backtracking into A,
into B and into both, nested `&' on the left, on the right and inside findall/forall/\+/once/call/N,
cuts, if-then-else, errors of A and of B at each point (before, after and between answers), side
effects and how often B really runs, terms of every kind that cross between tasks (strings, big and
small numbers, rationals, floats, quoted atoms, operators, curly terms, long lists), goals with
module qualifiers. Try hard to break both.

## The reviewer "outside"

Your name is "outside". Your dimension: the same questions for `A & B' called OUTSIDE a world, and
every way a program can meet the library: -s FILE, `cocolog run FILE GOAL', `cocolog query "GOAL"',
an embedded store (--embed DIR in your own folder), a module of the program's, call/N, a goal built
with =.., read_term/2 of a text with `&', portray_clause and listing of a clause that holds `&', a
program that has its own &/2 or its own op for `&', a second use_module, double_quotes flags,
--trace and --backtrace, COCOLOG_GC_CELLS=2000 and COCOLOG_KMAT=1 or 2 (the collector's torture
settings), a limit (call_with_inference_limit/3, call_with_depth_limit/3) around `&',
setup_call_cleanup/3 around and inside it, halt inside a side.

## The reviewer "load"

Your name is "load". Your dimension: MANY, LONG and AT THE SAME TIME: more than 1024 and more than
10 000 conjunctions in one world and outside one, deep recursion with `&' at each level, wide
conjunctions, a B or an A with no end of answers, a B given up (A failed, a cut, an error, once/1)
and what then goes on running and for how long, memory growth over many conjunctions, 1, 2, 4 and 8
workers, two async tasks that each use `&', `&' beside the program's own channels and tasks (does it
use up what a program needs: 64 channels, 1024 tasks?), deadlocks, a write to the store from both
sides. And the OLD behaviour: programs that use library(async) without `&' must behave as in
DIR/base (compare P and Q with base: go/await/channels with each kind of term, errors, limits); a
change there is a finding (say whether it is documented and whether it is an improvement). Measure
too, with nothing else of yours running: the cost of one `&' of two trivial goals, and the speed-up
of two and of four equal goals of about a second, three times each.

## The reviewer "texts"

Your name is "texts". Your dimension: the REPOSITORY'S RULES and the truth of the words. (1) The
rules of the checkout's own CLAUDE.md (at DIR/base/CLAUDE.md; its section "The owner's standing
rules", "The version", "The suite", "Libraries and modules" and what it says on NOTDONE.md,
STATUS.md, COMPAT.md, the lesson, the lint and the index): which does each result meet or miss? Run
in each tree: `sh tools/cocolint/lint.sh library/andpar.pl test/andpar.pl
tutorials/library/62-andpar.pl' and `sh tools/cocolint/tool.sh index --check' (from the tree's root;
both write only build files there). (2) Each claim of behaviour in the library's header, the lesson,
STATUS.md, README and other changed notes: check those that a small program can check, over that
result; a false or stale claim is a finding (basis documentation-claim). Look for places in the
repository's notes that the change makes false and that were not changed (NOTDONE.md, README,
CLAUDE.md, counts of lessons and cases). (3) The strength of each result's own test
(test/andpar.pl): in a private copy of its library file (library/andpar.pl alone, put first on
COCOLOG_LIBRARY), break one rule at a time, ten breaks for each result, the same kinds for both
(drop the independence check, give B's answers in another order, lose B's last answer, let B's error
through before A's failure, do not cut on a failing B, run B twice, and so on), and say how many of
the ten its own test finds (COCOLOG_LIBRARY=YOURCOPY:DIR/X/library DIR/X/cocolog -s
DIR/X/test/andpar.pl, run from DIR/X).

## The two verifiers, each with half of the findings

Your name is "verifyN". Other reviewers gave the findings below. Try to REFUTE each: run its program
yourself over P, over Q and, where it applies, with `,' over the base; ask whether the expectation
follows from the task's text, from the plain conjunction or from a rule of the repository, or is
only a wish; whether the base has the same fault without the library; whether the result documents
it as a limit (a documented limit can still be a fault against the task's text: say so). A finding
whose program does not show it 3 times is not real. Give one verdict for each id.
