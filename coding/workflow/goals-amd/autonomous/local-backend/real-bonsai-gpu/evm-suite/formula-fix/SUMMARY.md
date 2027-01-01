# Failed-task rerun after Bonsai formula support (2027-01-01)

Service: `bugyguard-bonsai` on 127.0.0.1:8081, Bonsai Q2_0, context 262144,
effort low, budget 1024, q4_0 KV, `-ngl 999` full GPU, temp 0, loopback cost 0.
Each rerun uses `run_evm_level.sh` with the same raised master profile
(16384 max tokens, 7200 s/call, 10800 s wall); no backend/VRAM/timeout stop.

## Bugyguard changes

`coding/plan/derive.pl` now accepts these model formula variants without
changing the reasoning trust gates:

- quantifier order `for every v from A to B, C` (also `for some`, optionally
  after `true when`) and `/` in a bound as integer `quot`, e.g. `len(s) / 2`;
- `code(s, i)` retained as the standard char-code builtin; Bonsai's two-arg
  `char(s, i)` is rewritten to `code(s, i)` at token level (standard unary
  `char(n)` unchanged);
- chained equality alternatives such as `char(s, i) is 'a' or 'e' or 'U'`;
- predicate phrases `x is even` / `x is odd`;
- string/list literal `RANGE` endpoints converted to their lengths;
- Bonsai iteration updates: `found = true` as an update assignment, comma-style
  `if C, x becomes A, y becomes B`, `else` after a comma, `/` in state updates
  converted to `quot`, and nested `if C then ... else if C2 then ... else ...`
  (including `;` separators before `else`).

`coding/workflow/prompt_workflow.pl` also turns caught workflow exceptions into
explicit fault strings and prevents `program_derive` failure from aborting the
campaign. `coding/workflow/campaign.pl` fixes the `kind-task-failed` JSON term
to `kind-'task-failed'`, so pre-report failures are recorded as failed rows.

## Rerun results (failed tasks only)

| level | task | E before | E after | M | final reason |
|---|---|---:|---:|---:|---|
| medium | is_prime | fail | **fail** | pass | definitions parse; formula gives true for 0/1/823; weak/contradictory algorithm |
| hard | count_vowels | fail | **pass** | pass | `char(s,i)` -> code, equality chain, comma-if progress update |
| hard | is_palindrome | fail | **pass** | pass | `true when for every ...`, `len(s)/2` bound |
| hard | collatz_steps | fail | **pass** | pass | nested/else-if comma update and `/` -> `quot` |
| hard | triangle_kind | fail | **fail** | pass | definitions parse; formula yields 0 for valid 1000/500/500, 1000/500/499 |
| hard | word_count | fail | **fail** | pass | definition still not a three-sentence iteration; oversized truncated fact |
| expert | caesar | fail | **fail** | pass | prose `if c is a letter then shift it, else keep it` is not formula updates |
| expert | to_binary | fail | **fail** | pass | definitions parse; repaired formula still emits leading-zero bits |
| expert | second_largest | fail | **fail** | pass | nested updates now parse; residual malformed oversized FACT blocks plan |
| expert | merge_sorted | fail | **fail** | pass | nested updates now parse; residual malformed oversized FACT blocks plan |
| master | btree_master E/M | 0/2 | **0/2** | 0/2 | E iteration/prose definitions and M BTree `keys()` code wrong |
| master | mvcc_acid E/M | 0/2 | **0/2** | 0/2 | E `true if ...` prose/fact definitions; M MVCC code `Transaction` NameError |

Totals across the 30 E-vs-M EVM tasks, preserving earlier passes and replacing
the rerun rows: 49/60 passed, E 21/30, M 28/30, **a merge and not the score of
a run**: the tasks that had passed were not run again with the changed code
(easy 12/12, medium 15/16, hard 14/16, expert 8/12, master 0/4). Fixed E tasks:
`count_vowels`, `is_palindrome`, `collatz_steps` (hard E 3/8 -> 6/8, hard total
11/16 -> 14/16, overall 46/60 -> 49/60). M still passes all 28 non-master tasks
and fails both master classes; master class tasks remain carried by the stored
libraries of the class kernel (`master-all`, 2/2, 0 model calls), which are
adapted from the bank's reference solutions. Two fields of the recorded rows
are constants of the tool of that day: `acceptance_pass` is true also where the
test failed, and `repairs_used` is always 0.

NO FAIR COMPARISON of the arms: only the tasks that arm E had failed, and the
master tasks, were asked again, after the reader had been changed for the answers
that arm E had given. Arm E was also allowed two more tries with the output of its
failed hidden test, and its prompt held answers of the bank
(`../ALL_LEVELS.md`).

Master rerun completed without timeout stop: 4 tasks, 0/4 pass, 11 calls,
155,517 prompt + 206,040 completion tokens, 1391.9 s (btree E 5 calls 1081.2 s;
mvcc M 259.1 s).

## Verification

- `sh run-tests.sh derive`: GREEN, 0 failure(s), including new Bonsai formula
  regression checks (for-every order, string/list range bounds, `char(s,i)`
  equality chain, nested else-if update parsing).
- `sh run-tests.sh workflow`: GREEN, 0 failure(s).

## Artifacts

Each subdirectory is copied from the corresponding `run_evm_level.sh` output:
`campaign.out`, `campaign.err`, and `campaign/{campaign.json,manifest.json,
campaign.md,rows.jsonl}` (`master-all/` has no manifest). The programs and logs
that the manifests list are not in this repository, so the manifest check of
these directories fails.

- `medium-is_prime/`
- `hard-count_vowels/`
- `hard-rest-before-collatz-fix/` (is_palindrome pass; collatz later superseded)
- `hard-collatz_steps/`
- `hard-triangle_kind-word_count/`
- `expert-caesar-to_binary-second-merge-before-nested/` (all four expert failed
  before nested else-if support; caesar/to_binary still fail afterward)
- `expert-second_largest-merge_sorted/` (nested parsing succeeded; residual
  malformed FACT faults)
- `master-all/`
