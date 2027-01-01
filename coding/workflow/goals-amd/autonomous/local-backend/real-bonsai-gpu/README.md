# Real Bonsai 9B local GPU service — 256k context / low effort

What these records show for a 4 GB card: with all layers on the GPU the model
takes 8.2 to 8.6 GB, and every score in `evm-suite/` is from that profile. Below
4 GB (`-ngl 0`) all model layers run on the CPU; the records of that profile are
one canary task and the easy level. Nothing here ran on a 4 GB card.

The service was stopped and removed on 2027-01-01 (`../model-search/RESULTS.md`).
What follows tells it as it ran.

## Service (the configuration of the runs)

- Host GPU: AMD Instinct MI300X VF (ROCm), container has enough VRAM.
- Model: `prism-ml/Ternary-Bonsai-2-9B-gguf/Ternary-Bonsai-2-9B-Q2_0.gguf`,
  2,556,640,128 bytes (~2.56GB), SHA-256
  `1f884aa56aacd2bbbb2e4b7abaead2b1102b74a9c75a23fc33dab916813a384d`
  matches Hugging Face SHA256SUMS.
- Runtime image: `ghcr.io/ggml-org/llama.cpp:server-rocm` (build 13741).
- Service: `bugyguard-bonsai`, loopback `127.0.0.1:8081`, restart policy
  `unless-stopped`, managed by `coding/workflow/bonsai_gpu_service.sh`.
- **Profile of the runs (all layers in VRAM):** `-c 262144` (**256k
  context**), `--reasoning on --reasoning-effort low --reasoning-budget 1024`,
  `--temp 0`, **`-ngl 999`** (all model layers in VRAM), `-b 128 -ub 128`,
  q4_0 K/V cache, `-np 1`, `--no-warmup`. Set `LOCAL_GPU_LAYERS=0` to use the
  earlier <4GB CPU-layer profile.
- **Measured ROCm process VRAM (full VRAM profile):**
  - idle/load: **8,224,043,008 bytes** (8.224 GB)
  - active after Bugyguard request: **8,611,770,368 bytes** (8.612 GB)
  - fits the container MI300X's available VRAM alongside the existing
    DeepSeek server, and not a card of 4 or 8 GB; `--props` reports
    `n_ctx=262144`, one slot, temp 0.
  - Earlier `-ngl 0` 4GB profile measured 2.593GB idle / 2.792GB active
    (`vram-active.txt`).
- In that earlier `-ngl 0` profile all model layers run on 20 CPU threads,
  because 256k context plus a 4GB VRAM budget leaves no safe headroom for
  full model layer offload; the service still allocates attention/context
  buffers on the GPU and stays under 3GB VRAM.

## Bugyguard tests

- `canary-256k/`: earlier 256k / low-effort CPU-layer profile: pass, 1 call,
  2563+1069 tokens, 42.0 s, cost 0.
- `canary-fullvram/`: same canary with Bonsai fully in VRAM: **pass**, 1 call,
  2563 prompt + 747 completion tokens, **4.49 s**, cost 0; active VRAM
  8.612GB.
- `evm-suite/easy-repaired/` (not in this repository's tree, only in its history
  before 2ad368fb; `-ngl 0` profile): Bugyguard E-vs-M campaign over all six
  **easy** EVM tasks (`double`, `square`, `absolute`, `is_even`, `is_positive`,
  `max_of_two`), both E (reasoning from model facts) and M (model code),
  12 runs total, no review. The exported suite of that time gave E tasks
  `test_repairs: 2` (0 by default since 3.1.0), and `wp_bundle_options` propagates
  that option so external test failures trigger a model fact-sheet repair round
  before final rejection. Arm M had no such try, and arm E's prompt held the
  definitions of `double` and `max_of_two`: no fair comparison.
  - **12/12 passed** (E 6/6, M 6/6) in 524.9 s, 13 calls, 16,455 prompt +
    14,913 completion tokens, **cost 0**.
  - `max_of_two` E needed 2 calls (initial wrong plan, then test repair) and
    passed; M passed in 1 call. All other E tasks passed in 1 call.
  - Earlier run without test repair was 11/12 (E `max_of_two` failed from
    wrong iterate plan; only in the history, `evm-suite/easy-256k/` before
    efb5b251); enabling test repair fixed the external failure.
- `evm-suite/master-export2/` (not in this repository's tree, only in its history
  before 2ad368fb): exported the two **master** tasks
  (`btree_master`, `mvcc_acid`) with `test_repairs: 2` and m-only/e-only
  test suites.
- **Master E-vs-M run, fully in VRAM (`evm-suite/master-full-vram/`):**
  with raised timeout (16384 max tokens, 7200s/call, 10800s wall) and
  `test_repairs: 2`, the full master suite completed in **655.3 s**, 11
  calls, 51,978 prompt + 112,676 completion tokens, cost 0, **0/4 pass**:
  - E `btree_master`: definitions rejected (prose formula "the integer
    representing ..."), 5 calls, 66.8s.
  - M `btree_master`: BTree code test failed at `keys()`, 1 call, 25.6s.
  - E `mvcc_acid`: definitions rejected ("transaction_id != empty ..."),
    4 calls, 301.3s.
  - M `mvcc_acid`: 118k-char code failed `NameError: Transaction is not
    defined`, 1 call, 261.6s, reply-length retries at 32000 tokens.
  - This completes the master E-vs-M run with no timeout stop; the limit is
    Bonsai-9B-low code/definition quality, not VRAM or bandwidth.
- **Timeout raised:** `bugyguard_local.sh --timeout`; `run_evm_level.sh master`
  uses 16384 max tokens / 7200s per call / 10800s wall. `master-timeout.txt`
  records this.
- Master class-API tasks remain passed by the stored class libraries of the class
  kernel (`master-all`, 2/2, 0 calls), which are adapted from the bank's
  reference solutions.
- Boundary: medium/hard/expert EVM categories were not run end-to-end in
  the `-ngl 0` profile; easy (12/12 both arms) is complete there. Master E/M ran
  0/4 with all layers on the GPU.

## Prior 3072/off profile (no record in this repository)

Earlier (`canary-live/`, `goal-a-m/`, `goal-a-e/` of this directory) the
service used 3072 context and reasoning off, with 17 GPU layers and q8_0 KV,
measuring ~3.75GB idle / ~3.995GB active VRAM. Under that profile, Goal A M
`textops_join_words` passed public/hidden/context (540+89 tokens, 1.79 s),
Goal A E failed with an invalid list-join plan, and the reasoning canary
passed. These three directories are not in this repository, nor in its history,
so these figures cannot be checked. The service measured above is the
256k/low-effort profile.

## Boundary

The service was a real quantized Bonsai 9B model on the container GPU
with `-ngl 999` (8.224GB idle / 8.612GB active), context 262144, effort low,
zero provider cost. All E-vs-M EVM levels were run end-to-end (see
`evm-suite/ALL_LEVELS.md` and the formula-fix rerun summary). The earlier <3GB
and 4GB-constrained CPU-layer notes above describe the prior `-ngl 0` profile;
the larger DeepSeek server on port 8080 is separate and untouched.


## Full all-level E-vs-M run and fixes

`evm-suite/ALL_LEVELS.md` records all categories under full-VRAM service:
easy 12/12, medium 15/16, hard 11/16, expert 8/12, master 0/4 (46/60 total,
E18/30, M28/30, cost 0). `coding/plan/derive.pl` prompt gained loop/bitwise/
overflow examples, lifting medium E from 3/8 to 7/8; four of these examples are
the definitions of tasks of the medium level, and six of the 28 function tasks
stand in that prompt (`evm-suite/ALL_LEVELS.md`). Remaining E failures are
model formula-grammar/instruction failure and algorithms, while M passes all
28 non-master function tasks and fails master classes. No VRAM/backend/timeout
failure stopped any level.

NO FAIR COMPARISON of the arms: the examples were the answers of four tasks of the
medium level (`fibonacci`, `is_prime`, `power` and, as `count_ones`,
`count_bits`), and arm E was allowed two more tries with the output of its failed
hidden test. The bank was version 1.

## Bonsai formula support and failed-task reruns (2027-01-01)

`coding/plan/derive.pl` now normalizes Bonsai formula variants: quantifier
order (`for every v from A to B, C`, optional `true when`), integer range `/`
to `quot`, string/list RANGE endpoints to lengths, two-arg `char(s,i)` to
standard `code(s,i)` (unary `char(n)` unchanged), chained equality
alternatives (`x is 'a' or 'e'`), `is even/odd`, update `=` assignments,
comma-style `if C, ... else ...`, iteration `/` to `quot`, and nested
`else if`/semicolon update chains. `prompt_workflow.pl` converts derive
exceptions/failures into explicit faults; `campaign.pl` fixes the JSON
`task-failed` kind so pre-report failures are recorded. Regression checks were
added in `test/derive.pl`.

Failed EVM tasks were rerun (one repeat, same full-VRAM service/timeout
profile): **fixed E** `count_vowels`, `is_palindrome`, `collatz_steps` (hard E
3/8 -> 6/8, hard 11/16 -> 14/16, overall 49/60, E 21/30, M 28/30, cost 0; 49/60
is a merge with the earlier passes and not the score of a run: it keeps every pass
of the first run and takes the later runs for the failed tasks alone, after the
reader had been changed for arm E's answers).
Still failing: medium `is_prime` (algorithm/formula logic), hard
`triangle_kind` and `word_count`, expert `caesar`, `to_binary`,
`second_largest`, `merge_sorted` (last two nested updates now parse, residual
oversized/truncated FACT lines), and master 0/4 (rerun 1391.9 s, 11 calls,
155,517+206,040 tokens, no timeout stop). Evidence and details:
`evm-suite/formula-fix/SUMMARY.md`.
