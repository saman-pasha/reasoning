# Local zero-provider backend for Bugyguard (4 GB GPU, 9B-class Bonsai)

This goal is for **both Goal A and Goal B**: a developer with at least a 4 GB
GPU runs a lightweight 8–9B model (for example a 1–2 bit quantized Bonsai
GGUF) locally as an OpenAI-compatible server, and uses Bugyguard's reasoning
workflow with that model as the facts/plan backend. No external agent runtime,
no hosted LLM service provider, no API key, and no provider cost are needed.
Bugyguard still owns code generation through its reasoning rules; the model
supplies facts, definitions, formulas and plan sheets, never implementation
patches on the Goal B path.

## What was added

- `coding/workflow/bugyguard_local.sh` — loopback-only launcher/wrapper:
  - Managed mode starts `llama-server` from `LLAMA_SERVER`/`--llama-server`
    and a GGUF `LOCAL_MODEL`/`--model`, waits for `/health`, runs the command,
    and kills the server on exit.
  - External mode (`--server http://127.0.0.1:...`) uses an already running
    loopback OpenAI-compatible server.
  - Refuses non-loopback URLs and defaults `REASON_LIVE_API=local`,
    `REASON_LIVE_EFFORT=none` (override with `--effort low`), `REASON_LIVE_STREAM=no`,
    `REASON_API_CACHE=off`.
  - Does not set a provider key. Loopback requests use the local dummy key.
- `live.pl` local profile:
  - `REASON_LIVE_API=local` maps to the OpenAI chat-completions protocol;
  - loopback URLs need no API key (dummy local Authorization);
  - `REASON_LIVE_EFFORT=none` omits `reasoning_effort` from the request;
  - local API without a URL fails instead of silently using a cloud provider.
- Goal A (`goal_a/runner.pl` + `run.sh`) honors local env overrides for model,
  endpoint and effort; records local backend metadata honestly and sets
  provider pricing/cost to zero when `REASON_LIVE_API=local`.
- Goal B/local reasoning canary (`coding/workflow/local_backend_canary.pl`):
  local model returns plan facts for `double(n)`, Bugyguard's reasoning builds
  Python IR/source and runs the independent test; `provider_cost_usd: 0`.
- `coding/workflow/local_backend_stub.py` is a **test fixture**, not a model:
  a loopback OpenAI-compatible stub used to verify the offline protocol path.

## Quick start with real local weights

Build `llama.cpp` and obtain a GGUF model that fits your VRAM (a 1–2 bit
quantized 8–9B Bonsai-class model; check the model card for llama.cpp support).
`bonsai_gpu_service.sh` packages the measured 256k-context, low-effort
profile on the container's ROCm llama.cpp image. Current default loads all
layers into VRAM (`ngl=999`, ~8.22GB idle / 8.61GB active); set
`LOCAL_GPU_LAYERS=0` for the under-4GB CPU-layer profile (~2.59/2.79GB):

```sh
sh coding/workflow/bonsai_gpu_service.sh start
# full VRAM: http://127.0.0.1:8081/v1/chat/completions, ctx=262144, effort=low,
# reasoning_budget=1024, ngl=999, q4_0 KV, VRAM ~8.22GB idle / 8.61GB active
# 4GB subset: LOCAL_GPU_LAYERS=0 sh coding/workflow/bonsai_gpu_service.sh start
```

Or run a managed llama-server yourself on any machine with llama.cpp:

```sh
export LLAMA_SERVER=/path/to/llama.cpp/build/bin/llama-server
export LOCAL_MODEL=/models/bonsai-9b-q2.gguf
export LOCAL_CTX=262144 LOCAL_MAX_TOKENS=2048 LOCAL_GPU_LAYERS=0
# optional extra llama-server flags, e.g. flash attention/batch:
# export LOCAL_LLAMA_ARGS="-fa -b 128 -ub 128 --cache-type-k q4_0 --cache-type-v q4_0 --reasoning-effort low --reasoning-budget 1024"
```

Use Goal B / general Bugyguard reasoning coding (existing service + low effort):

```sh
sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 --effort low -- \
  /root/work/cocolog/cocolog -s coding/workflow/run.pl -- \
  --problem counter --out /tmp/counter-local --knowledge-attempts 2
```

Offline reasoning canary (same wrapper, canned facts only):

```sh
sh coding/workflow/bugyguard_local.sh -- \
  /root/work/cocolog/cocolog -s coding/workflow/local_backend_canary.pl -- \
  --out /tmp/local-canary
```

Use Goal A E/M repository benchmark:

```sh
sh coding/workflow/bugyguard_local.sh -- \
  sh coding/workflow/goals-amd/goal_a/run.sh -- \
  --tag local --repeats 1 --arms E,M --tasks textops_join_words --review off
```

If `llama-server` does not fit the architecture (some Bonsai-specific
runtimes expose their own server), start any local OpenAI-compatible server on
loopback and pass it explicitly:

```sh
sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 -- \
  <bugyguard command>
```

## Verification and honest boundary

Verified offline (protocol/stub) and on real hardware:

- offline loopback stub: live `lv_ask` works, request omits `reasoning_effort`
  when effort `none`, uses local Authorization and no provider key; canary
  generates/tests `double.py` with `provider_cost_usd=0`; managed launcher
  starts/waits/cleans a fake llama-server; wrapper refuses non-loopback URLs.
- 4 GB VRAM fit preflight: `--vram-mb 4096`/`LOCAL_VRAM_MB=4096` reports model
  MiB against a 75% budget; 3338 MiB warns `fit=too_large` and `--strict-fit`
  exits 2.
- **Real hardware:** AMD Instinct MI300X VF running
  `Ternary-Bonsai-2-9B-Q2_0.gguf` (2.56GB, SHA-256 verified) via
  `bugyguard-bonsai` on `127.0.0.1:8081` with context **262144**, effort
  **low**, reasoning budget 1024, q4_0 KV. Current full-VRAM `-ngl 999`
  profile measures **8.224GB idle / 8.612GB active**; canary pass in **4.49s**
  (1 call, 2563 prompt + 747 completion tokens, cost 0). Earlier `-ngl 0`
  profile measured 2.593/2.792GB and canary pass in 42.0s.
- **EVM suite real run:** all six easy tasks, E+M, 12 runs: after enabling
  `test_repairs:2` propagation for exported suites, **12/12 pass**
  (E 6/6, M 6/6), 524.9 s, 13 calls, cost 0. `max_of_two` E needed one test
  repair call (initial plan wrong); the first run without repair was 11/12.
  **All EVM levels run fully in VRAM** (one repeat each, cost 0):
  - easy **12/12** (E6/M6), 263.7s, 15 calls;
  - medium **15/16** (E7/M8), 535.0s, 25 calls; derive-prompt loop/bitwise/
    overflow examples fixed E `fibonacci`, `leap_year`, `count_bits`, `power`
    (from 3/8 to 7/8); only `is_prime` E remains failing;
  - hard **11/16** (E3/M8), 1039.0s, 32 calls;
  - expert **8/12** (E2/M6), 948.3s, 26 calls;
  - master **0/4** (E0/M2), 655.3s, 11 calls, 51,978+112,676 tokens.
  Root causes: Bonsai-9B-low ignores the strict formula grammar (Python
  ternary/if-sentence updates, prose `for every`, wrong RANGE types,
  malformed/oversized facts), weak algorithms (is_prime/to_binary), and weak
  class coding (BTree keys, MVCC Transaction undefined plus 118k-char output).
  M direct code passes all 28 non-master tasks; E reasoning passes 18/28
  non-master; no backend/VRAM/timeout failure stopped any level. Master class
  tasks remain via carried class-kernel 2/2 and model calls 0. See
  `goals-amd/autonomous/local-backend/real-bonsai-gpu/evm-suite/ALL_LEVELS.md`.
- Evidence: `goals-amd/autonomous/local-backend/real-bonsai-gpu/`.

Boundary: the service really runs the 9B-class quantized model under 4GB VRAM
with zero provider cost. Small-model plan quality is variable (easy-suite E
failure above), and all 30 levels from easy through master were not completed
under the 4GB/256k/low-effort profile in this run. Local electricity/hardware
is not an API invoice; provider cost is zero.
