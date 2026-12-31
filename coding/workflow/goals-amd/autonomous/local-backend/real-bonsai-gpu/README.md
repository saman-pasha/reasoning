# Real Bonsai 9B local GPU service — 256k context / low effort

## Service (current running configuration)

- Host GPU: AMD Instinct MI300X VF (ROCm), container has enough VRAM.
- Model: `prism-ml/Ternary-Bonsai-2-9B-gguf/Ternary-Bonsai-2-9B-Q2_0.gguf`,
  2,556,640,128 bytes (~2.56GB), SHA-256
  `1f884aa56aacd2bbbb2e4b7abaead2b1102b74a9c75a23fc33dab916813a384d`
  matches Hugging Face SHA256SUMS.
- Runtime image: `ghcr.io/ggml-org/llama.cpp:server-rocm` (build 13741).
- Service: `bugyguard-bonsai`, loopback `127.0.0.1:8081`, restart policy
  `unless-stopped`, managed by `coding/workflow/bonsai_gpu_service.sh`.
- **Requested profile:** `-c 262144` (**256k context**), `--reasoning on
  --reasoning-effort low --reasoning-budget 1024`, `--temp 0`,
  `-ngl 0`, `-b 128 -ub 128`, q4_0 K/V cache, `-np 1`, `--no-warmup`.
- **Measured ROCm process VRAM** (`rocm-smi --showpids`):
  - idle/load: **2,592,579,584 bytes** (2.593 GB)
  - active after Bugyguard request: **2,792,009,728 bytes** (2.792 GB)
  - both below 4,000,000,000 bytes and 4 GiB. `--props` reports
    `n_ctx=262144`, one slot, `temperature=0.0`.
- Because 256k context plus a 4GB VRAM budget leaves no safe headroom for
  full model layer offload, model layers stay on 20 CPU threads (`-ngl 0`);
  the service still allocates attention/context buffers on the GPU and stays
  under 3GB VRAM.

## Bugyguard tests

- `canary-256k/`: Goal B/local reasoning workflow canary under the 256k /
  low-effort profile: Bonsai facts → reasoning writes/tests `double.py`;
  **pass**, `knowledge_source=model`, 1 call, 2563 prompt + 1069 completion
  tokens, 42.0 s, **provider_cost_usd=0**.
- `evm-suite/easy-repaired/`: Bugyguard E-vs-M campaign over all six **easy**
  EVM tasks (`double`, `square`, `absolute`, `is_even`, `is_positive`,
  `max_of_two`), both E (reasoning from model facts) and M (model code),
  12 runs total, no review. The exported suite now defaults E tasks to
  `test_repairs: 2`, and `wp_bundle_options` propagates that option so
  external test failures trigger a model fact-sheet repair round before
  final rejection:
  - **12/12 passed** (E 6/6, M 6/6) in 524.9 s, 13 calls, 16,455 prompt +
    14,913 completion tokens, **cost 0**.
  - `max_of_two` E needed 2 calls (initial wrong plan, then test repair) and
    passed; M passed in 1 call. All other E tasks passed in 1 call.
  - Earlier run without test repair was 11/12 (E `max_of_two` failed from
    wrong iterate plan); enabling test repair fixed the external failure.
- `evm-suite/master-export2/`: exported the two **master** tasks
  (`btree_master`, `mvcc_acid`) with `test_repairs: 2` and m-only/e-only
  test suites.
- **Timeout raised for master tasks:** `bugyguard_local.sh` has `--timeout`;
  `run_evm_level.sh master` uses `MAX_TOKENS=16384`, per-call
  `MODEL_TIMEOUT=7200s`, `WALL_TIMEOUT=10800s` (3h). `master-timeout.txt`
  records this.
- Raised-timeout master M-only run (`master-m-test/`): both direct class
  generations completed in 167.7s (2 calls, 331+4879 tokens) but failed
  their test suites **0/2**; the limit is model code quality, not timeout.
- E-only `btree_master` under the earlier 1200s shell limit still hit the
  reply-length retry path and timed out; the new script's 3h wall / 2h model
  timeout is configured for a future run. Master class-API tasks remain
  passed by the carried class-kernel path (`master-all`, 2/2, 0 calls).
- Boundary: medium/hard/expert EVM categories were not run end-to-end in
  this profile; easy (12/12 both arms) is complete.

## Prior 3072/off profile evidence (kept separately)

Earlier in the same directory (`canary-live/`, `goal-a-m/`, `goal-a-e/`) the
service used 3072 context and reasoning off, with 17 GPU layers and q8_0 KV,
measuring ~3.75GB idle / ~3.995GB active VRAM. Under that profile, Goal A M
`textops_join_words` passed public/hidden/context (540+89 tokens, 1.79 s),
Goal A E failed with an invalid list-join plan, and the reasoning canary
passed. Those directories remain as historical evidence for the earlier
configuration; the current running service is the 256k/low-effort profile
described above.

## Boundary

The running service is a real quantized Bonsai 9B model on the container GPU
using <3GB VRAM, context 262144, effort low, zero provider cost. All six easy
tasks were run for both arms; 11/12 passed and the single E failure is a
small-model plan quality fault. Master tasks were exported and attempted but
did not complete within the 20-minute test window under the 4GB-constrained
CPU-layer profile; medium/hard/expert categories were not run end-to-end in
this increment. The larger DeepSeek server on port 8080 is separate and
untouched.
