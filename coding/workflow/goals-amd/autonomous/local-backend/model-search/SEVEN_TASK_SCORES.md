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
- Regression tests: `sh run-tests.sh derive`, `plan`, and `workflow` green.

## Models still queued (ascending size)

`Mistral-7B-Instruct-v0.3`, `Qwen2.5-7B-Instruct`,
`Qwen2.5-Coder-7B-Instruct`, `Ministral-8B-Instruct-2410`,
`Llama-3.1-8B-Instruct`, `Gemma-4-E4B-it`, `Qwen3-8B`,
`Granite-4.1-8B-Instruct`, `Qwen3.5-9B`, `Gemma-4-12B-it-QAT-Q4_0`,
`Qwen3-14B`. Runner: `/tmp/opencode/score7_model.sh` over
`/tmp/opencode/bench7-export/suite.json`; ordered list in
`/tmp/opencode/score7_models.json`. Raw strict-formula screening and
downloaded model metadata are in `RESULTS.md`.
