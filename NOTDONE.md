# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

## From 2.23.0 (the auto model's fourth live run, coding/endpoint/README.md)

STATUS.md's 2.24.0 entry has what was done of it.

- **A function a helper of an earlier function names is derived
  again.** Since 2.24.0 a task's functions share their concepts in the
  order the task names them, and the concept named as the function
  itself is not taken (its meaning and its ranges are a helper's). So a
  task that names `count_primes` before `is_prime` still gives two
  definitions of `is_prime`. The derive could start from that concept's
  definition and hold it to the task's own facts and ranges, or the
  functions could be derived in the order their calls need.
- **A count or a fold inside a formula does not read.** `is_prime(n) is
  n >= 2 and (the number of v from 2 to n - 1 such that n rem v == 0) ==
  0` was refused with ``)' was wanted where `number' stands``. The fault
  does not say that a count must be a concept of its own, and one repair
  went on it. The reader could take the count as a helper concept, as
  2.21.0 takes a count as a case's value, or the fault could say what to
  do.

## From 2.22.0 (coding/ir/owned.pl, lists changed in place)

STATUS.md's 2.22.0 entry has what was done.

- **An element of a list is never owned.** `row = grid[i]; row2 =
  set(row, j, v); grid = set(grid, i, row2)` changes `grid` in place but
  copies the row: `get` gives a list another list holds. A pass that took
  an element out of an owned list (`grid` no longer reaching it) could
  own it.
- **A list given to a consuming parameter and read after is copied
  whole**, even where the call changes nothing on that path (a mark of a
  prime past the square root). Copy-on-write, as C's lent lists already
  do, would copy only at the first change.
- **Appending by concat is not in place.** `xs + [x]` makes a new list
  each time; `insert(xs, len(xs), x)` is in place. The pass could read
  `concat(var(V), list(T, [X]))` of an owned V as an insert at the end.

## From 2.21.0 (the auto model's third live run, coding/endpoint/README.md)

- **A fold in an iteration's start does not read.** `Start with flags =
  the list of true for i from 0 to n, ...` was refused, and two repairs
  went on it before the model made a helper. The reader could take a
  form as a state's start, as 2.21.0 takes it as a case's value.
- **A reply with no text is not cached.** A replay from the cache of a
  run whose reply was asked again (2.20.1) misses that first request
  (with no key, a 401), and the replay goes another way from there. The
  cache could keep the reply with no text under its own request. The
  auto model's fourth run (2.23.0) had three such replies.

## From 2.18.1 (the endpoint's live run, coding/endpoint/README.md)

- **An edge repair that hard-codes the outcomes at the range's end.**
  `count_primes(n: int) -> int` failed the edge check at
  `count_primes(2147483647)` (more than a million steps), and the repair
  gave `count_primes(n) is 0 when n < 2, 105097565 when n >= 2147483647,
  105097564 when n >= 2147483646, and count_primes_slow(n) otherwise`,
  which the check took. The answer was a RANGE. Method B should refuse a
  case whose condition holds only past every fact's input and whose value
  no fact gives, or ask for the range first.

## From 2.17.0 (coding/plan/infer.pl, the search of method B)

STATUS.md's 2.17.0 entry has what was done and the numbers.

- **A call of a known concept of three parameters**, or of two
  parameters on two formulas bigger than a leaf. Since 2.17.0 a concept
  of two parameters takes a formula of the pool and a leaf, either way
  round (`binomial(n + n, n)`), and nothing bigger.
- **Five cases or more.** The cases form tries three and four cases in
  one search by the values' total size.
- **Cases whose values are more than 12 in size in all.** The search
  stops at 12: past it, a cases form that found nothing took its whole
  share of the time, and the forms after it lost it.
- **A case whose condition is a formula of size 6 or more.** A condition
  is a bool formula of the pool of size 5 at most.
- **An accumulator of five states, or two accumulators.** The stage
  `acc` has three shapes: a window of two whose u is linear, a linear
  window of three, and (since 2.17.0) a window of two whose u is any
  formula of the pool.
- **A fold five folds deep.** The form `nested4` puts two middle
  helpers between the inner fold and the outer.
- **Two folds that share a helper over different ranges.** The form
  `diamond` runs both folds over v from the same A to n.
- **A helper of a helper over two parameters.** `nested2` gives a helper
  of two parameters, and `nested3` and `nested4` chains of helpers of
  one; no chain holds a helper of two.
