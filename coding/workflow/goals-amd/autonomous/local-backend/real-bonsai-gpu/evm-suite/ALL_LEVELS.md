# Bonsai 9B full-VRAM E-vs-M EVM run: easy through master (2026-12-31)

Service: bugyguard-bonsai on 127.0.0.1:8081, Bonsai Q2_0 (2.56GB),
context 262144, effort low, budget 1024, q4_0 KV, `-ngl 999` full GPU,
temp 0. ROCm VRAM ~8.22GB idle / ~8.6GB active. `run_evm_level.sh` exports
each difficulty and runs `bugyguard_bench --no-review --no-history` with
`test_repairs: 2` for E; master uses raised timeouts (16384 max tokens,
7200s/call, 10800s wall). Cost 0 throughout (loopback, no provider).

## Totals (one repeat per task, E and M)

| difficulty | runs (E+M) | passed | E pass | M pass | wall s | calls | prompt tokens | completion tokens |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| easy | 12 | 12 | 6/6 | 6/6 | 263.7 | 15 | 47103 | 48753 |
| medium | 16 | 15 | 7/8 | 8/8 | 535.0 | 25 | 110346 | 85012 |
| hard | 16 | 11 | 3/8 | 8/8 | 1039.0 | 32 | 230817 | 182427 |
| expert | 12 | 8 | 2/6 | 6/6 | 948.3 | 26 | 216794 | 164438 |
| master | 4 | 0 | 0/2 | 0/2 | 655.3 | 11 | 51978 | 112676 |
| **all** | **60** | **46** | **18/30** | **28/30** | **3441.3** | **109** | **657038** | **593306** |

## Why Bonsai fails and what was fixed

`coding/plan/derive.pl`'s derive prompt gained concrete loop/case examples
(iteration recurrence, rolling remainder/quot for bits, boolean loop state,
multiplication loop and 64-bit int_overflow fact wording) and explicit bans on
bitwise operators and Python conditional expressions. This raised medium E from
3/8 to 7/8:
- fixed E failures: fibonacci (recursive prose), leap_year (malformed facts),
  count_bits (bitwise & not in formula grammar), power (python if update +
  huge integer fact instead of int_overflow).
- remaining medium E failure: is_prime (Bonsai keeps writing Python ternary
  and contradictory loop/formula facts; M passes).
- earlier fix: exported suite tasks propagate `test_repairs: 2`; easy
  max_of_two E passed after one test-repair call (all easy 12/12).

Failure causes across the full run:
1. **Model formula-syntax/instruction failures (E):** Bonsai often ignores the
   strict definition grammar: Python ternary `A if C else B`, `if ... then ...
   else ...` update sentences, prose like `for every v ...` instead of
   `true when C for every v ...`, wrong `RANGE` values for strings/lists, or
   malformed/oversized facts. These account for triangle_kind, count_vowels,
   is_palindrome, word_count, collatz_steps (hard), caesar, to_binary,
   second_largest, merge_sorted (expert), plus is_prime (medium).
2. **Algorithm/code quality (E and master M):** Bonsai-9B-low returns wrong
   algorithms for is_prime/to_binary and for BTree/MVCC classes; M direct code
   passes all 28 non-master tasks (easy6 + medium8 + hard8 + expert6) but fails
   both master class tasks (`keys()` wrong; MVCC Transaction undefined with
   118k-char output). E reasoning rejects prose definitions on master.
3. **No backend/VRAM/timeout failure:** full-VRAM service completed every
   category; master ran to completion under raised timeouts with 0/4 pass.
   The bottleneck is model reasoning/code quality, not the local service.

Master class-API tasks remain passed by the carried class-kernel libraries
(`master-all`, 2/2, model calls 0). Medium/hard/expert failures are dominated
by model formula grammar; further gains need parser normalization or stronger
model/repair guidance rather than backend changes.

## Post-fix failed-task rerun (2027-01-01)

`coding/plan/derive.pl` gained Bonsai formula support (quantifier order,
`true when for every`, integer range `/`, string/list RANGE lengths, two-arg
`char(s,i)` -> `code(s,i)`, equality chains, `is even/odd`, update `=`,
comma-style `if C, ... else ...`, `/` -> `quot` in iteration states, and nested
`else if` update chains). `prompt_workflow.pl` now makes caught/failed derive
runs explicit faults instead of aborting a campaign; `campaign.pl` fixes the
JSON `task-failed` kind. Formula regressions were added to `test/derive.pl`.

Failed tasks were rerun with `run_evm_level.sh` (evidence in `formula-fix/`,
details in `formula-fix/SUMMARY.md`):

- **Fixed E:** `count_vowels` (hard), `is_palindrome` (hard), `collatz_steps`
  (hard). Hard E rises 3/8 -> 6/8, hard 11/16 -> 14/16, **overall 46/60 ->
  49/60 (E 21/30, M 28/30)**.
- Still failing E: medium `is_prime` (definitions parse; formula says true for
  0/1/823), hard `triangle_kind` (valid triangles get 0), hard `word_count`
  (iteration/fact), expert `caesar` (prose shift/keep updates), expert
  `to_binary` (repaired formula still emits leading-zero bits), expert
  `second_largest` and `merge_sorted` (nested updates now parse; residual
  truncated/oversized FACT lines block the plan), and master E/M (0/4 rerun;
  E prose/iteration definitions, M class code wrong).
- Master rerun completed without timeout stop in 1391.9 s, 11 calls, 155,517
  prompt + 206,040 completion tokens, cost 0 (0/4). All 28 non-master M tasks
  still pass; master classes remain carried by `master-all` 2/2, 0 calls.
- No backend/VRAM/timeout failure; residual failures are model output semantics,
  truncated/oversized facts, or weak algorithms/classes.
