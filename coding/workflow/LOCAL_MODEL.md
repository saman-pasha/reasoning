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
    `REASON_LIVE_EFFORT=none`, `REASON_LIVE_STREAM=no`, `REASON_API_CACHE=off`.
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
quantized 8–9B Bonsai-class model; check the model card for llama.cpp support):

```sh
export LLAMA_SERVER=/path/to/llama.cpp/build/bin/llama-server
export LOCAL_MODEL=/models/bonsai-9b-q2.gguf
# For 4 GB VRAM keep context/output modest; raise only if memory allows:
export LOCAL_CTX=4096 LOCAL_MAX_TOKENS=2048 LOCAL_GPU_LAYERS=99
# Optional extra llama-server flags, e.g. flash attention/batch:
# export LOCAL_LLAMA_ARGS="-fa -b 512"
```

Use Goal B / general Bugyguard reasoning coding:

```sh
sh coding/workflow/bugyguard_local.sh -- \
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

Verified in this repository without a GPU or real model weights:

- offline loopback stub protocol: live `lv_ask` works, request omits
  `reasoning_effort`, uses local Authorization and no provider key;
- canary: local plan facts -> reasoning writes `double.py`, test passes,
  `knowledge_source=model`, `provider_cost_usd=0`;
- managed launcher path (using a fake `llama-server` script that launches the
  loopback stub): starts on 127.0.0.1:8098, waits `/health`, runs canary, and
  cleans the server up;
- Goal A local backend: E generated full reasoning `join_words` code and passed
  public/hidden/context with cost 0; M code passed public/hidden/context with
  cost 0; metadata reports `bonsai-9b-q2`, loopback endpoint, effort `none`,
  pricing 0;
- wrapper refuses non-loopback `--server` URLs and missing model/server setup.
- 4 GB VRAM fit preflight: `--vram-mb 4096`/`LOCAL_VRAM_MB=4096` reports the
  model MiB against a 75% VRAM budget (default `LOCAL_VRAM_MODEL_PERCENT=75`,
  leaving KV/runtime headroom); a 3338 MiB model on 4096 MiB warns
  `fit=too_large`, and `--strict-fit` exits 2; nvidia-smi is auto-queried when
  `LOCAL_VRAM_MB` is unset.

Boundary: this container has no CUDA/4 GB GPU, no `llama-server` binary and no
Bonsai weights, so actual 9B-weight inference, VRAM usage, speed and model
answer quality on a 4 GB GPU were **not** measured here. The evidence proves
the local integration, protocol, managed lifecycle, zero-provider cost path
and reasoning-owned coding path; a developer must validate the real quantized
weights and VRAM fit on their hardware. Local electricity/hardware is not an
API invoice; provider cost is zero.
