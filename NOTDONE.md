# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

## From 2.20.1 (the auto model's second live run, coding/endpoint/README.md)

- **A count or a sum as a case's value is refused by the formula
  reader.** `count_primes(n) is 0 when n < 2, and the number of v from 2
  to n such that is_prime(v) otherwise` and `... and the sum of (if
  is_prime(v) then 1 else 0) for v from 2 to n otherwise` each did not
  read (``unexpected `number' after the value``, ``unexpected `sum'``),
  where `count_primes(n) is the number of v from 2 to n such that
  is_prime(v)` alone reads. A model writes the case naturally, from a
  task that says "0 when n is less than 2", and two repairs went on the
  form. The reader could take a fold where a case's value stands, or the
  fault could say how to write it (a helper, or the fold alone where its
  range is empty below the case).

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
