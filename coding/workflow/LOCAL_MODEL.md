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
    and a GGUF `LOCAL_MODEL`/`--model`, waits for `/health` (for
    `--health-timeout` seconds at most), runs the command, and ends the server
    with it. HUP, INT, QUIT, PIPE and TERM end the command and the server with
    all their child processes (status 129, 130, 131, 141, 143); one that has not
    ended 5 s after its TERM is killed. KILL ends the script with no word: the
    server ends a second later, and the command goes on. Where there is no
    `ps`, the child processes are not found.
  - A port on which another server listens is refused, as that server would
    answer for the new one. `bonsai_gpu_service.sh` has the same default port,
    8081: use its server with `--server`, or give `--port`.
  - External mode (`--server http://127.0.0.1:...`) uses an already running
    loopback OpenAI-compatible server. The URL may end before `/v1`, with it, or
    with `/v1/chat/completions`.
  - The loopback stands first in `no_proxy`, so no prompt goes to a proxy that
    `http_proxy` names.
  - The host of a `--server` URL must be exactly `127.0.0.1`, `localhost` or
    `[::1]` (the rule of `live.pl`; `http://127.0.0.1:8081@other.host` names
    `other.host`), and the managed server is bound to `127.0.0.1` or
    `localhost` alone.
  - Defaults `REASON_LIVE_API=local`, `REASON_LIVE_EFFORT=none` (override with
    `--effort low`), `REASON_LIVE_STREAM=no`, `REASON_API_CACHE=off`. The effort
    `none` is the setting of the local server alone: every other backend is
    asked with effort `low`. `--print-env` prints these as `export` lines for
    `eval`.
  - Does not set a provider key. Loopback requests use the local dummy key, or
    `LOCAL_API_KEY`, which the command gets as `REASON_LIVE_KEY` alone: the
    tools keep that name from the programs that they test.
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
  Python IR/source and runs the independent test on three inputs;
  `provider_cost_usd: 0`.
- `coding/workflow/local_backend_stub.py` is a **test fixture**, not a model:
  a loopback OpenAI-compatible stub used to verify the offline protocol path.

## Quick start with real local weights

Build `llama.cpp` and obtain a GGUF model that fits your VRAM (a 1–2 bit
quantized 8–9B Bonsai-class model; check the model card for llama.cpp support).
`bonsai_gpu_service.sh` packages the measured 256k-context, low-effort
profile on the container's ROCm llama.cpp image. Its default loads all layers
into VRAM (`ngl=999`, ~8.22GB idle / 8.61GB active), so a 4 GB GPU needs
`LOCAL_GPU_LAYERS=0`, the profile with its layers on the CPU (~2.59/2.79GB). A
start whose server ends, or that is interrupted, shows the server's log and
leaves no container. A server that is not healthy after `BONSAI_HEALTH_TIMEOUT`
seconds (90) may still load the model: `start` shows its log, ends with status 2
and lets it go on. The restart policy is set once the server is healthy. `start`
and `stop` remove only a container that this script made. `status` shows the
running container's own port and arguments:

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

The commands below run from this repository's root, with `COCOLOG_LIBRARY` as in
`coding/workflow/README.md` ("Run") and the cocolog checkout beside it.

Use Goal B / general Bugyguard reasoning coding (existing service + low effort):

```sh
sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 --effort low -- \
  ../cocolog/cocolog -s coding/workflow/run.pl -- \
  --problem counter --out /tmp/counter-local --knowledge-attempts 2
```

Reasoning canary (the configured model gives the facts of one small function):

```sh
sh coding/workflow/bugyguard_local.sh -- \
  ../cocolog/cocolog -s coding/workflow/local_backend_canary.pl -- \
  --out /tmp/local-canary
```

Use Goal A E/M repository benchmark (`run.sh` finds the cocolog beside the
repository or on `PATH`, or takes `COCOLOG`, and gives a local server no
provider key):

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
  exits 2. It compares the size of the model file alone: `fit=fit` does not say
  that the context fits beside it. The 2.56 GB model takes 8.2 GB with 256k
  context and all layers on the GPU.
- **Real hardware:** AMD Instinct MI300X VF running
  `Ternary-Bonsai-2-9B-Q2_0.gguf` (2.56GB, SHA-256 verified) via
  `bugyguard-bonsai` on `127.0.0.1:8081` with context **262144**, effort
  **low**, reasoning budget 1024, q4_0 KV. The full-VRAM `-ngl 999`
  profile measured **8.224GB idle / 8.612GB active**; canary pass in **4.49s**
  (1 call, 2563 prompt + 747 completion tokens, cost 0). The earlier `-ngl 0`
  profile measured 2.593/2.792GB and canary pass in 42.0s. That service was
  stopped and removed on 2027-01-01
  (`goals-amd/autonomous/local-backend/model-search/RESULTS.md`).
- **EVM suite real run, the `-ngl 0` profile:** all six easy tasks, E+M, 12 runs:
  after enabling
  `test_repairs:2` propagation for exported suites, **12/12 pass**
  (E 6/6, M 6/6), 524.9 s, 13 calls, cost 0. `max_of_two` E needed one test
  repair call (initial plan wrong); the first run without repair was 11/12. (Both
  records are only in this repository's history: `evm-suite/easy-repaired/` before
  2ad368fb and `evm-suite/easy-256k/` before efb5b251.)
  **All EVM levels run fully in VRAM** (one repeat each, cost 0):
  - easy **12/12** (E6/M6), 263.7s, 15 calls;
  - medium **15/16** (E7/M8), 535.0s, 25 calls; derive-prompt loop/bitwise/
    overflow examples fixed E `fibonacci`, `leap_year`, `count_bits`, `power`
    (from 3/8 to 7/8; the examples are the definitions of `fibonacci`, `power` and,
    as `count_ones`, `count_bits`, so this does not measure the model, and the 3/8
    run has no record in this repository); only `is_prime` E remains failing;
  - hard **11/16** (E3/M8), 1039.0s, 32 calls;
  - expert **8/12** (E2/M6), 948.3s, 26 calls;
  - master **0/4** (E0/M0), 655.3s, 11 calls, 51,978+112,676 tokens.

  NO FAIR COMPARISON of the arms, in both profiles: arm E was allowed two more
  tries after it had seen the output of its failed hidden test, and its prompt held
  definitions of the bank's own tasks (`double` and `max_of_two` in all runs, and in
  the runs easy to expert of the full-VRAM profile `fibonacci`, `is_prime`, `power`
  and, as `count_ones`, `count_bits`); arm M had one call.
  Since 3.1.0 `test_repairs` is 0 by default and no example solves a task of the
  bank. All these numbers were measured with bank version 1 and cannot be compared
  with results of version 2 (`coding/workflow/README.md`).

  Root causes: Bonsai-9B-low ignores the strict formula grammar (Python
  ternary/if-sentence updates, prose `for every`, wrong RANGE types,
  malformed/oversized facts), weak algorithms (is_prime/to_binary), and weak
  class coding (BTree keys, MVCC Transaction undefined plus 118k-char output).
  M direct code passes all 28 non-master tasks; E reasoning passes 18/28
  non-master; no backend/VRAM/timeout failure stopped any level. Master class
  tasks remain via carried class-kernel 2/2 and model calls 0. See
  `goals-amd/autonomous/local-backend/real-bonsai-gpu/evm-suite/ALL_LEVELS.md`.
- Evidence: `goals-amd/autonomous/local-backend/real-bonsai-gpu/`.

Boundary: the service runs the 9B-class quantized model at zero provider cost.
Under 4GB VRAM it runs with `LOCAL_GPU_LAYERS=0` alone, and then all model layers
run on the CPU; the default profile, with which all the EVM levels above ran, needs
8.6GB. The records of the profile below 4 GB are one canary task (42.0 s) and the
easy level (12/12 in 524.9 s); the levels medium to master have no score for it. No
GPU of 4 GB was used: the 2.593/2.792GB are the measured use on the MI300X.
Small-model plan quality is variable (easy-suite E failure above).
Local electricity/hardware is not an API invoice; provider cost is zero.
