# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

## From 2.24.3 (the suites on the session's box)

- **The searches with a deadline miss on a slower box.** test/infer.pl's
  `inner' and `known' sections give each search 30 or 60 seconds of the
  clock. On one box, an hour after they were green, one or two searches
  found nothing in their time, a different one at each run
  (odd_sum_over_divisors, count_perfects, square_plus_one_primes), at
  2.24.2 as at 2.24.3; lesson 16's is_perfect section, the same. A
  search could count its steps, not the clock, or a test could take the
  deadline from a probe of the box's speed.
