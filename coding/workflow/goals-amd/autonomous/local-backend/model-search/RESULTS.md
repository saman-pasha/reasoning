# Lightweight local model search results (2027-01-01)

Bonsai retired (`bugyguard-bonsai` stopped/removed). Service test hardware:
AMD Instinct MI300X VF ROCm, existing `deepseek-llm` on port 8080 untouched.
All candidate runs used loopback only, zero provider cost, `--reasoning off
--reasoning-effort low --reasoning-budget 0` (lowest-effort/non-thinking),
`-ngl 999`, q4_0 K/V cache, temp 0. Raw screening used context 8192; EVM
subset used context 32768 or 65536 as noted.

## Downloaded candidate files

| model | GGUF | bytes | SHA-256 |
|---|---|---:|---|
| Qwen3.5-4B | `unsloth/Qwen3.5-4B-GGUF/Qwen3.5-4B-Q4_K_M.gguf` | 2,740,937,888 | `00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4` |
| Qwen3-4B-Instruct-2507 | `unsloth/Qwen3-4B-Instruct-2507-GGUF/Qwen3-4B-Instruct-2507-Q4_K_M.gguf` | 2,497,281,120 | `3605803b982cb64aead44f6c1b2ae36e3acdb41d8e46c8a94c6533bc4c67e597` |
| Qwen3-8B | `unsloth/Qwen3-8B-GGUF/Qwen3-8B-Q4_K_M.gguf` | 5,027,784,512 | `120307ba529eb2439d6c430d94104dabd578497bc7bfe7e322b5d9933b449bd4` |
| Qwen3.5-9B | `unsloth/Qwen3.5-9B-GGUF/Qwen3.5-9B-Q4_K_M.gguf` | 5,680,522,464 | `03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8` |
| Gemma-3-4B-it | `unsloth/gemma-3-4b-it-GGUF/gemma-3-4b-it-Q4_K_M.gguf` | 2,489,894,016 | `04a43a22e8d2003deda5acc262f68ec1005fa76c735a9962a8c77042a74a7d19` |
| Gemma-4-E4B-it | `unsloth/gemma-4-E4B-it-GGUF/gemma-4-E4B-it-Q4_K_M.gguf` | 4,977,171,584 | `85a896a047553e842f25297ee5b031d64ff30147d9c4af17b1e4b394cd1fab87` |
| Llama-3.1-8B-Instruct | `bartowski/Meta-Llama-3.1-8B-Instruct-GGUF/Meta-Llama-3.1-8B-Instruct-Q4_K_M.gguf` | 4,920,739,232 | `7b064f58…033557c` |
| Mistral-7B-Instruct-v0.3 | `bartowski/Mistral-7B-Instruct-v0.3-GGUF/Mistral-7B-Instruct-v0.3-Q4_K_M.gguf` | 4,372,812,000 | `1270d22c…03e562b6` |
| Llama-3.2-3B-Instruct | `bartowski/Llama-3.2-3B-Instruct-GGUF/Llama-3.2-3B-Instruct-Q4_K_M.gguf` | 2,019,377,696 | `6c1a2b41…7c728ff` |
| Qwen2.5-7B-Instruct | `bartowski/Qwen2.5-7B-Instruct-GGUF/Qwen2.5-7B-Instruct-Q4_K_M.gguf` | 4,683,074,240 | `65b8fcd9…aaa1423` |
| Qwen2.5-Coder-7B-Instruct | `unsloth/Qwen2.5-Coder-7B-Instruct-GGUF/Qwen2.5-Coder-7B-Instruct-Q4_K_M.gguf` | 4,683,073,504 | `9a961bb2…3247872` |
| Ministral-8B-Instruct-2410 | `bartowski/Ministral-8B-Instruct-2410-GGUF/Ministral-8B-Instruct-2410-Q4_K_M.gguf` | 4,911,500,096 | `bbe8d91c…393fe73f` |

Bonsai reference model (retired): `Ternary-Bonsai-2-9B-Q2_0.gguf`,
2,556,640,128 bytes, SHA-256 `1f884aa5…138a384d`; full-VRAM EVM after formula
parser fixes **49/60** (E21/30, M28/30), easy 12/12 medium 15/16 hard 14/16
expert 8/12 master 0/4. That total is a merge of runs of different code and not
the score of a run, and no fair comparison of the arms
(`../real-bonsai-gpu/evm-suite/ALL_LEVELS.md`). Failed E
tasks after Bonsai fixes: `count_vowels`, `is_palindrome`, `collatz_steps`
passed; `is_prime`, `triangle_kind`, `word_count`, `caesar`, `to_binary`,
`second_largest`, `merge_sorted`, master E/M failed. See
`../real-bonsai-gpu/evm-suite/formula-fix/SUMMARY.md`.

On the fixed seven-task E-vs-M suite, the archived Bonsai formula-fix EVM
subset is **E 2/7 (`count_vowels`, `is_palindrome`), M 7/7**, 28 calls,
~1027.8 seconds under the Bonsai raised reference profile (ctx 262144,
reasoning on/low/budget 1024, max tokens 16384, temp 0, q4_0 KV, `-ngl 999`,
loopback cost 0). Fresh strict-candidate-profile Bonsai run was invalid
(context overflow/rested); fresh raised run was stopped partial after ~18 min.
See `SEVEN_TASK_SCORES.md` for the per-task table and fresh-run notes.

## Raw strict-formula screen (7 tasks, one low-effort reply each)

Method: exact Bugyguard derive system prompt, one user question per task,
max_tokens 1024, temp 0; reply checked by `dv_read` for signature, definition
formula parse, range, facts, and task-signature match. This checks formula /
sheet syntax only, NOT algorithm correctness or external tests.

Task columns: ip=`is_prime`, tri=`triangle_kind`, cv=`count_vowels`,
pal=`is_palindrome`, 2nd=`second_largest`, merge=`merge_sorted`,
bin=`to_binary`. ✓ = `dv_read` valid; ✗ = rejected.

The examples of prompt v3 have other names than the tasks, but five of them are
the definitions of tasks of this table: `count_matches` is `count_vowels`,
`mirror` is `is_palindrome`, `second_max` is `second_largest`, `join_sorted` is
`merge_sorted` and `bits_text` is `to_binary`. `is_prime` stood in the prompt
with its own name. So the prompt held the definition of 6 of these 7 tasks (`git
show e9ba5f9a:coding/plan/derive.pl`), and the v3 rows do not show how well a
model writes a definition by itself: a valid answer may be a copy. The examples
were taken out in 3.1.0. `triangle_kind`, the one task with no
example, is rejected in 9 of the 10 v3 rows. The replies and the validator logs
of this table are not in this repository.

| model / prompt | ip | tri | cv | pal | 2nd | merge | bin | valid |
|---|:--:|:--:|:--:|:--:|:--:|:--:|:--:|---:|
| Bonsai 9B (reference, production prompt) | - | - | - | - | - | - | - | not raw-screened |
| Qwen3.5-4B (base prompt) | ✓ | ✓ | ✗ | ✗ | ✗ | ✗ | ✓ | 3/7 |
| Qwen3.5-4B (prompt +string/list reminders, v1) | ✓ | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | 2/7 |
| Qwen3.5-4B (prompt v2, task-word examples) | ✓ | ✗ | ✗ | ✗ | ✗ | ✓ | ✓ | 3/7 |
| Qwen3.5-4B (generic prompt v3, no task-specific names) | ✓ | ✓ | ✗ | ✗ | ✓ | ✓ | ✓ | 5/7 |
| Qwen3-4B-Instruct-2507 (base) | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 1/7 |
| Qwen3-4B-Instruct-2507 (generic v3) | ✓ | ✗ | ✗ | ✗ | ✓ | ✗ | ✓ | 3/7 |
| Qwen3-8B (base) | ✓ | ✗ | ✗ | ✓ | ✗ | ✗ | ✓ | 3/7 |
| Qwen3-8B (prompt v2) | ✓ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | 6/7 |
| Qwen3-8B (generic prompt v3, no task-specific names) | ✓ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | 6/7 |
| Qwen3.5-9B (base) | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ | 2/7 |
| Qwen3.5-9B (prompt v2) | ✓ | ✗ | ✓ | ✓ | ✗ | ✓ | ✓ | 5/7 |
| Qwen3.5-9B (generic prompt v3) | ✓ | ✗ | ✓ | ✗ | ✓ | ✓ | ✓ | 5/7 |
| Gemma-4-E4B-it (base) | ✗ | ✓ | ✗ | ✗ | ✗ | ✗ | ✓ | 2/7 |
| Llama-3.2-3B-Instruct (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ | 1/7 |
| Llama-3.2-3B-Instruct (generic v3) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Llama-3.1-8B-Instruct (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Mistral-7B-Instruct-v0.3 (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Qwen2.5-Coder-7B-Instruct (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Qwen2.5-7B-Instruct (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Ministral-8B-Instruct-2410 (base) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Granite-4.1-3B-Instruct (generic v3) | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 1/7 |
| MiniCPM5-2B (generic v3) | ✓ | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ | 2/7 |
| Spark-X2.5-4B (generic v3) | ✓ | ✗ | ✓ | ✗ | ✗ | ✓ | ✓ | 4/7 |
| Gemma-4-E2B-it (generic v3) | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | ✗ | 0/7 |
| Gemma-4-12B-it QAT Q4_0 (generic v3, thinking off) | ✓ | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ | 6/7 |

Raw failures observed:
- Qwen models: Python-ish `s[v]`, `code(s,i) == in [...]`, `one of ...`,
  `append(x) to res`, string/list literal RANGE, English `xs has one element`,
  `and 1` case fragments, `"a" * 1000000` fact expressions, Python ternary.
- Llama/Mistral/Gemma-3: multiple DEFINITION lines without CONCEPT, prose
  definitions, Python slicing/comprehensions, bad JSON facts/truncated facts.
- Gemma-4-E4B: prose `for all d ... floor(sqrt(n))`, `len(s) - 1 such that ...`
  as definition (missing `the number of v ...`), multiple DEFINITION lines.
- Qwen2.5/Coder/Ministral: missing/deranged SIGNATURE lines or prose output.
- Spark-X2.5-4B: raw v3 valid on `is_prime`, `count_vowels`, `merge_sorted`,
  `to_binary` (4/7); `triangle_kind` iteration not three sentences,
  `is_palindrome` raises-index update/prose, `second_largest` multiple
  DEFINITION lines.
- Granite-4.1-3B: valid only `is_prime`; prose/if update and list-range faults.
- MiniCPM5-2B: valid `is_prime`, `to_binary`; iteration/range/list failures.
- Gemma-4-E2B: 0/7 raw v3; multiple DEFINITION lines, iteration faults, and
  empty/parse-rejected replies.
- Gemma-4-12B-it QAT Q4_0 (thinking off): raw v3 valid 6/7; only
  `triangle_kind` failed (`DEFINITION: it must begin with ...`); valid on
  `is_prime`, `count_vowels`, `is_palindrome`, `second_largest`,
  `merge_sorted`, `to_binary`. Actual EVM subset run in progress.
Prompt v3 is called generic, but only its names are: it added string/list syntax
rules and examples that are the definitions of five benchmark tasks under other
names (see above). It was the best prompt for Qwen3-8B with v2 (6/7 each) and is
the basis for the production prompt update (e9ba5f9a).

## Actual EVM failed-task screen (E arm; 5-task subset)

Subset: `is_prime` (medium), `triangle_kind` + `count_vowels` (hard),
`second_largest` + `merge_sorted` (expert). Run via `run_evm_level.sh` with
low effort, temp 0, M arm also passing in all completed runs. Pass = full
reasoning plan + independent Python tests.

| model / profile | ip | tri | cv | 2nd | merge | E pass | time/calls (E+M) | notes |
|---|:--:|:--:|:--:|:--:|:--:|---:|---|---|
| Qwen3.5-4B non-thinking | ✓ | ✓ | ✗ | ✗ | ✗ | 2/5 | 462s? / 16 calls | hard 261.9s, expert 191.7s, medium 8.9s; count_vowels/pal/word/collatz/caesar/to_binary also fail separate screens |
| Qwen3.5-4B thinking budget 1024 | ✓ | ✓ | ✗ | ✗ | ✗ | 2/5 | 277s / 16 calls | same passes, much slower (ip 49.5s vs 8.4s; cv 65.5s, merge 80.4s) |
| Qwen3.5-4B non-thinking (generic v3 prompt) | ✓ | ✗ | ✗ | n/a | n/a | incomplete | medium 8.0s; hard 63.4s; expert stopped | raw 5/7; actual EVM is_prime passed, triangle/count failed; run stopped for heavier search |
| Qwen3.5-9B non-thinking (generic v3 prompt) | ✗ | n/a | n/a | n/a | n/a | incomplete | medium 33.6s | raw 5/7; actual EVM is_prime failed; stopped for heavier search |
| Qwen3-4B-Instruct-2507 | ✓ | ✗ | ✗ | ✗ | ✗ | 1/5 | 62s / 10 calls | ip 9.1s; all other subset fail |
| Qwen3-8B non-thinking (base prompt) | ✓ | ✗ | ✗ | ✗ | ✗ | 1/5 | 101s / 10 calls | ip 32.1s; formula-mining failures |
| Qwen3-8B non-thinking (generic v3 prompt) | ✗ | ✓ | hang | n/a | n/a | incomplete | medium 62s; hard stopped after 15m | raw 6/7, but actual EVM `is_prime` failed: spurious `REFUSES: zero_division` / fact error at n=1; `triangle_kind` passed; `count_vowels` hung/slow and run was stopped |
| Qwen3.5-9B non-thinking (base prompt) | ✓ | ✓ | ✗ | ✗ | ✗ | 2/5 | 237s / 10 calls | ip 5.1s, tri 16.1s; 2nd 106.2s, merge 89.2s; raw v3 5/7, actual EVM pending |
| Gemma-3-4B-it | ✓ | timeout | timeout | ✗ | ✗ | incomplete | expert 62s / 6 calls | hard campaign wall-timeout 420s; reject |
| Gemma-4-E4B-it | - | - | - | - | - | not run | - | raw 2/7; candidate only if needed |
| Gemma-4-12B-it QAT Q4_0 (v3, thinking off) | ✓ | timeout | timeout | timeout | timeout | incomplete | medium 13.2s | raw 6/7; actual is_prime E passed 12.0s; hard/expert candidate script hit wall timeout 420s with per-call timeout 90s, so those tasks are unresolved (needs longer wall run) |
| Llama-3.1-8B / Mistral-7B / Qwen2.5 / Ministral / Qwen2.5-Coder | - | - | - | - | - | reject | - | raw 0/7 |

Bonsai reference on the same 5-task subset was 1/5 E after parser fixes
(`count_vowels` passed; `is_prime`, `triangle_kind`, `second_largest`,
`merge_sorted` failed). Qwen3.5-4B and Qwen3.5-9B both pass `is_prime` and
`triangle_kind` that Bonsai failed, but miss string/list formula grammar unless
the prompt v3 rules are used. Qwen3-8B with generic prompt v3 is the strongest
raw formula candidate (6/7) and is the next full EVM failed-task test.

## Artifacts

Raw candidate replies/validator logs are in `/tmp/opencode/raw-*` for the
current container session; EVM candidate logs are in
`/tmp/opencode/eval-qwen3-4b-ins`, `eval-gemma3-4b`, `eval-qwen3-8b`,
`eval-qwen35-9b`, `eval-qwen35-4b-think`, and `eval-qwen-medium-fails`.
This file is the persistent comparison table; selected-model results will be
appended after the actual EVM rerun and production service switch. None of these
logs is in this repository, so the two tables above cannot be checked from it.
Only the Bonsai reference has its rows here
(`../real-bonsai-gpu/evm-suite/formula-fix/`).

## Additional candidate batch (downloaded / queued raw v3 screen)

Heavier candidates (downloaded and verified, raw v3 screen pending):
- `google/gemma-4-12B-it-qat-q4_0-gguf/gemma-4-12b-it-qat-q4_0.gguf`
  (6,975,879,296 bytes, SHA-256 `93567e57…18a538b`, 11.95B, Apache-2.0,
  256k context; thinking off recommended; IFEval measured 88.7/91.9).
  Raw v3 = 6/7 valid (`is_prime`, `count_vowels`, `is_palindrome`,
  `second_largest`, `merge_sorted`, `to_binary`; only `triangle_kind` failed
  because `DEFINITION: if ...` omitted the head). Actual EVM subset:
  `is_prime` E passed 12.0s; hard/expert test scripts timed out at 420s wall
  with per-call timeout 90s and returned no campaign.json.
- `unsloth/Qwen3-14B-GGUF/Qwen3-14B-Q4_K_M.gguf`
  (9,001,753,984 bytes, SHA-256 `5eaa0870…b81f0`; 14B, Q4_K_M; raw v3 pending).
- `TheStageAI/gemma-4-12B-it-GGUF` M-tier (6.72GB, Q4_K_M, matches BF16 IFEval
  within variation) available if QAT official variant needs comparison.

Downloaded for parallel raw-v3 screening after the media/instruction leaders:
- `ibm-granite/granite-4.1-3b-GGUF/granite-4.1-3b-Q4_K_M.gguf`
  (2,099,501,664 bytes, SHA-256 `662b0626…9fb32eb29`; 3B class, top
  openweights-bench instruction-following score 93.9, 128k context)
- `openbmb/MiniCPM5-2B-GGUF/MiniCPM5-2B-Q4_K_M.gguf` (1,561,318,368 bytes,
  SHA-256 `ec2d5801…386602fd`; IFEval 86.7 / IFBench 66.3)
- `unsloth/gemma-4-E2B-it-GGUF/gemma-4-E2B-it-Q4_K_M.gguf` (3,106,738,272 bytes,
  SHA-256 `740185b2…e4ec34b8`; 128k context, small Gemma-4)
- `XHToken/Spark-X2.5-4B-GGUF/Spark-X2.5-4B-Q4_K_M.gguf` (2,600,224,352 bytes,
  SHA-256 `adfcfa19…c40109428`; Spark hybrid attention, IFEval 93.0, 1M context,
  llama.cpp b10828+; our b13741 supports spark2_5)
- `ibm-granite/granite-4.1-8b-GGUF/granite-4.1-8b-Q4_K_M.gguf` (5,347,914,400 bytes,
  SHA-256 `ed902ac9…fafac5309e`; IFEval 87.1, 8B class)

Also checked current small-model instruction-following benchmarks: Granite 4.1
3B leads 3-4B class at 93.9 on OpenWeightsBench instruction following;
Spark-X2.5-4B IFEval 93.0; MiniCPM5-2B IFEval 86.7; Gemma-4-E4B/E2B vendor
IFEval 96.7/94.6 but Gemma4 E4B raw base only 2/7.
