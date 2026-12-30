# bugyguard three-language goal evidence (AMD backend)

Server-side runs of the E-vs-M task bank with bugyguard's prompt workflow,
model `deepseek-v41-flash-1214` (low effort), targets `cocolog,python,c`.

Each E task asks the model for facts only; the reasoning rules build the IR
and write Cocolog, Python and C. `runner.py` also generates independent
external harnesses for scalar, string and list(int) tasks and runs them
through `test_cmd`, so every function task is checked externally in all three
languages.

## phase1b — easy + medium (14 tasks)

- 14/14 tasks passed
- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 46,046 prompt tokens, 50,017 completion tokens,
  747.17 s

## phase2 — hard + expert (14 tasks, final)

All 14 hard+expert function tasks passed after the fixes below:

- internal target execution: cocolog 14/14, python 14/14, c 14/14
- external tests: python 14/14, c 14/14, cocolog 14/14
- model usage: 16 calls, 51,129 prompt tokens, 67,779 completion tokens,
  1,498.3 s (some tasks used fact repairs)

The `phase2b` rerun separately records the three remaining tasks
(`count_primes`, `second_largest`, `merge_sorted`):

- `count_primes` passed on retry (76/76 cases in all languages; its first
  model helper `is_prime` timed out at edge 2147483647).
- `second_largest`: fixed the task bank test that used `-9223372036854775808`
  outside the prompt's declared element range `[-1000000000, 1000000000]`;
  the replacement case uses `-1000000000`.
- `merge_sorted`: fixed the C external harness call to `PG_leq` for list
  element types (`t` is the element type string, not prefixed with `l`).
- `runner.py` now supports nested `list(...)` signatures, string/list C and
  Cocolog harnesses, and `INT64_MIN`/`INT64_MAX` C literals.

Together the function bank is **28/28** for Cocolog, Python and C, with
independent external harnesses for all three languages. The 2 master
class-API tasks (`btree_master`, `mvcc_acid`) remain outside the function
charter/derive path.
