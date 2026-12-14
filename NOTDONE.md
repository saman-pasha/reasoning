# Not done

The tasks that are open, newest first. Each entry says where it came from.
When a release does one, it goes to that release's entry in STATUS.md and
out of this file; when a release finds a new one, it comes here.

## From 2.24.13 (the auto model's seventh live run, coding/endpoint/README.md)

STATUS.md's 2.24.14 entry has the two that were done: a concept that
nothing calls any more is not asked again, and the parts a reply left
out are asked again in one question.

- **A reply that the limit cut part way is read as it is.** A reply that
  stopped at `max_tokens` with some text is taken (live.pl,
  `lv_backend_text/6`). The repair question of `is_prime`'s nine helpers
  answered one of them, and the question of `count_primes`'s three
  stopped in the middle of a fact, which cost a repair. Such a reply
  could be asked again at twice the limit, as a reply with no text is
  (2.20.1), or its last part, which the limit cut, could be dropped.
- **A reply with no text at the last try is not kept.** The cache keeps a
  reply with no text where the second try is another request (2.24.1),
  but not the second try's own reply with no text. A replay of this run
  from the cache sends that request to the host.
