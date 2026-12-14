# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

## From 2.24.13 (the auto model's seventh live run, coding/endpoint/README.md)

- **A concept that nothing calls any more is still asked.** Where a
  repair question's reply leaves some of its concepts unanswered, each of
  them is asked alone (`dv_repair_items/3`, coding/plan/derive.pl), from
  the list made when the reply came. An answer before it in that list can
  stop calling one of them: `is_prime`'s answer called `has_divisor` in
  place of `count_small_divisors`, but `count_small_divisors` was asked
  all the same, and that failed call ended `count_primes`. The check
  reads only the concepts that the task's concept reaches
  (`dv_reached/3`); the list could be read the same way before each
  question.
- **A reply that the limit cut part way is read as it is.** A reply that
  stopped at `max_tokens` with some text is taken (live.pl,
  `lv_backend_text/6`). The repair question of `is_prime`'s nine helpers
  answered one of them, and the question of `count_primes`'s three
  stopped in the middle of a fact, which cost a repair. Such a reply
  could be asked again at twice the limit, as a reply with no text is
  (2.20.1), or its last part, which the limit cut, could be dropped.
- **The parts of a cut reply are asked one at a time.** Each concept that
  a cut reply did not answer is a question of its own, so `is_prime`'s
  nine helpers spent the function's eight questions, and two of them were
  never asked. They could be asked again as one question.
- **A reply with no text at the last try is not kept.** The cache keeps a
  reply with no text where the second try is another request (2.24.1),
  but not the second try's own reply with no text. A replay of this run
  from the cache sends that request to the host.
