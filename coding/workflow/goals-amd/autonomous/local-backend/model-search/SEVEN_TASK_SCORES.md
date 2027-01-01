# Seven-task actual EVM scores (2027-01-01)

Fixed E-vs-M benchmark: `is_prime`, `triangle_kind`, `count_vowels`,
`is_palindrome`, `second_largest`, `merge_sorted`, `to_binary`.
Each pair runs Bugyguard's formula-reasoning E arm (`method: derive`,
`repairs: 2`, `test_repairs: 2`) and the direct-code M baseline; the E arm
must pass the same external Python tests as M. Scoring order is ascending
GGUF file size, local loopback only, zero provider cost, low-effort profile
(`--reasoning off --reasoning-effort low --reasoning-budget 0`, temp 0,
q4_0 K/V cache, `-ngl 999`, context 32768, max tokens 4096, model timeout
100 s, wall 600 s unless noted).

NO FAIR COMPARISON of the arms, AND NO MEASURE OF THE MODELS. Three limits of these
scores:

- Arm E was allowed two more tries after it had seen the output of its failed
  hidden test (`test_repairs: 2`); arm M had one call.
- From e9ba5f9a (2027-01-01) to 3.1.0 the prompt of arm E held the definitions of
  6 of these 7 tasks, five of them under other names (`RESULTS.md`, "Raw
  strict-formula screen"); only `triangle_kind` had none. The revision that each
  model ran with is not recorded.
- The runs of the candidate models have no record in this repository. Only the
  Bonsai reference has its rows here.

The scores have to be measured again under the rules of 3.1.0
(`coding/workflow/README.md`).

## Scores with the pre-targeted-repair Bugyguard (batches A/B/C)

These runs predate the focused correction / local formula repair commits
(`8018e7e5`, `097d595a`); they remain the baseline for regression comparison.

| model | size GB | E score | passed E tasks | M | calls | sec | status |
|---|---:|---:|---|---:|---:|---:|---|
| MiniCPM5-2B | 1.56 | 0/7 | - | 7/7 | 28 | 105.8 | complete |
| Llama-3.2-3B-Instruct | 2.02 | 0/7 | - | 4/7 | 29 | 575.5 | complete |
| Granite-4.1-3B-Instruct | 2.10 | 1/7 | is_prime | 7/7 | 29 | 145.9 | complete |
| Gemma-3-4B-it | 2.49 | 1/7 | is_palindrome | 6/7 | 24 | 253.3 | complete |
| Qwen3-4B-Instruct-2507 | 2.50 | 1/7 | is_prime | 7/7 | 25 | 476.2 | complete |
| Spark-X2.5-4B | 2.60 | - | - | - | - | - | wall timeout, no campaign.json |
| Qwen3.5-4B | 2.74 | 1/7 | is_prime | 7/7 | 25 | 549.4 | complete |
| Gemma-4-E2B-it | 3.11 | 0/7 | - | 7/7 | 29 | 465.6 | complete |

Spark-X2.5-4B reached completed E failures on `is_prime`, `triangle_kind`,
`count_vowels`, `is_palindrome`, `second_largest` before the 600 s wall;
`merge_sorted`/`to_binary` were unresolved. It needs an alone rerun with a
longer wall if still a contender.

## Retired Bonsai 9B reference (same seven tasks)

Bonsai 9B remains retired; no persistent service is running and its weights
are kept for reference/evidence only. The archived formula-fix EVM rerun
contains campaigns for every task in this seven-task suite with the same
task texts and external tests. Its prompt for arm E was an earlier one (that of
ea475a7b), which held the definition of one of these seven tasks, `is_prime`; so
its score is not comparable with the score of a run with the later prompt.
Selecting the seven tasks gives the reference
score below (Bonsai profile: `Ternary-Bonsai-2-9B-Q2_0.gguf`, context 262144,
`--reasoning on --reasoning-effort low --reasoning-budget 1024`, temp 0,
q4_0 KV, `-ngl 999`, raised max tokens 16384 / model timeout 7200 s / wall
10800 s, loopback zero cost).

| task | E | M | E calls / s | M calls / s |
|---|---:|---:|---:|---:|
| is_prime | fail | pass | 3 / 246.2 | 1 / 5.7 |
| triangle_kind | fail | pass | 3 / 109.2 | 1 / 5.7 |
| count_vowels | pass | pass | 3 / 40.0 | 1 / 5.4 |
| is_palindrome | pass | pass | 3 / 142.0 | 1 / 5.3 |
| second_largest | fail | pass | 3 / 195.8 | 1 / 5.4 |
| merge_sorted | fail | pass | 3 / 194.9 | 1 / 5.7 |
| to_binary | fail | pass | 3 / 61.0 | 1 / 5.4 |
| **total** | **2/7** | **7/7** | **21 / 989.1** | **7 / 38.6** |

`count_vowels` and `is_palindrome` are the Bonsai E passes; the 28 calls and
~1027.8 seconds (the rows' `total_seconds`; `model_seconds` is 1,027.2, and for arm
E it is the time of its whole first stage) are from
`../real-bonsai-gpu/evm-suite/formula-fix/`.

Fresh strict-candidate-profile rerun (`ctx 32768`, `--reasoning off`, max
tokens 4096, model timeout 100 s, wall 600 s) was invalid: Bonsai ignored the
short limit, generated >24k completion tokens, then its prompt reached 82997
tokens against 32768; the live client rested after the failed call so the
remaining tasks did not run (`bonsai-9b-q2`, no usable score).

A fresh raised-profile run (`ctx 262144`, reasoning on/low/budget 1024, max
tokens 4096, model timeout 300 s, wall 1200 s) was stopped after ~18 min with
only the first five E/M pairs complete: E passed `is_prime` (new fix) and
failed `triangle_kind`, pre-fact-fix `count_vowels`, `is_palindrome` (external
case test `Aa`) and `second_largest`; M passed those five direct-code pairs;
`merge_sorted`/`to_binary` had not started. It did not finish a full run, so
the archived 2/7 E, 7/7 M table above remains the Bonsai reference score.

## Post-fix targeted correction evidence

Updated as reruns finish. The focused formula/definition repair is committed
as `097d595a`; see `coding/plan/derive.pl` and `coding/plan/sheet.pl`.

- Qwen3.5-4B pre-fix `is_palindrome` / `second_largest` both failed after
  loop non-termination. The loop-progress diagnosis now names the exact
  control-state update(s) that can keep the `While` condition true, and
  `derive_formula_fix` asks for only corrected formula line(s).
- `derive_definition_fix` asks for a corrected `DEFINITION:` line when a
  formula/definition parse/type/iterate fault is localized; it preserves
  ranges/refusals/facts for the ordinary repair loop.
- Qwen3.5-4B `is_palindrome` focused-correction evidence (repeat 7/8):
  `derive_definition_fix` fixed `s[i]` to `code(s,i)`; `derive_formula_fix`
  then rewrote the non-progress updates to `i + 1` and `j - 1`, with the
  effect that the 4 loop non-termination faults dropped to 1 mismatch. That
  last mismatch was a wrong stored fact (`"a man a plan a canal panama"`
  claimed `true`, while the task says spaces count and the formula gives
  `false`). The model fact-correction reply still ignored spaces and returned
  `true`, so the task remained failing; the formula correction itself worked.
- Bonsai `count_vowels` in the fresh raised run similarly exposed wrong stored
  facts after `derive_formula_fix` fixed its loop progress, motivating the
  local fact-correction path.
- Regression tests: `sh run-tests.sh derive`, `plan`, and `workflow` green,
  including local loop-formula, definition-line, prose-update, wrong-FACT,
  and non-progress rejection checks.

## Models still queued (ascending size)

`Mistral-7B-Instruct-v0.3`, `Qwen2.5-7B-Instruct`,
`Qwen2.5-Coder-7B-Instruct`, `Ministral-8B-Instruct-2410`,
`Llama-3.1-8B-Instruct`, `Gemma-4-E4B-it`, `Qwen3-8B`,
`Granite-4.1-8B-Instruct`, `Qwen3.5-9B`, `Gemma-4-12B-it-QAT-Q4_0`,
`Qwen3-14B`. Runner: `/tmp/opencode/score7_model.sh` over
`/tmp/opencode/bench7-export/suite.json`; ordered list in
`/tmp/opencode/score7_models.json`. Raw strict-formula screening and
downloaded model metadata are in `RESULTS.md`.
