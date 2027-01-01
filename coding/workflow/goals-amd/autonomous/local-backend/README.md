# Local zero-provider backend evidence (2026-12-31)

Goal: a developer with a >=4 GB GPU can run a quantized 8–9B model
(Bonsai-class) on loopback as an OpenAI-compatible backend for Bugyguard's
reasoning coding, for both Goal A and Goal B, with no agent runtime, no hosted
LLM service provider, no API key and zero provider cost.

The evidence listed here uses the loopback OpenAI-compatible **test stub**
(`coding/workflow/local_backend_stub.py`), not real weights; actual 4 GB GPU
inference was unavailable in this container and is a documented hardware
validation boundary in `coding/workflow/LOCAL_MODEL.md`. `real-bonsai-gpu/` has
runs of real weights on a server card: 8.6 GB with all layers on the GPU, or all
model layers on the CPU below 4 GB.

- `wrapper-guards.txt`: wrapper refuses non-loopback `--server` URLs and
  missing managed-server configuration (exit 2).
- `fit-preflight.txt`: 4 GB VRAM fit checks: a tiny model fits the 3072 MiB
  (75% of 4096) budget; a sparse 3338 MiB model warns `fit=too_large` and
  `--strict-fit` exits 2. The check compares the size of the model file alone, not
  the memory of the context: the 2.56 GB model of `real-bonsai-gpu/` takes 8.2 GB
  with 256k context and all layers on the GPU.
- `offline-canary/`: external loopback server mode (`--server`); local stub
  supplied plan facts, reasoning wrote `double.py`, independent test passed;
  **1 call, 2304 prompt + 57 completion tokens, provider_cost_usd=0**;
  `request-log.jsonl` shows loopback `/v1/chat/completions`, model
  `bonsai-9b-q2`, no `reasoning_effort`, local dummy Authorization.
- `managed-canary/`: managed mode with a temporary fake `llama-server` that
  launches the local stub; wrapper started it on `127.0.0.1:8098`, waited for
  `/health`, ran canary successfully, and killed it (port closed after exit).
- `goal-a-e/`: Goal A E arm in local mode; reasoning generated `join_words`
  Python code from local plan facts; public/hidden/context passes; 1 call,
  2342+150 tokens; cost 0; model/endpoint/effort recorded as
  `bonsai-9b-q2`, `http://127.0.0.1:8099/v1/chat/completions`, `none`.
- `goal-a-m/`: Goal A M arm in local mode; direct code passes
  public/hidden/context; 1 call, 535+27 tokens; cost 0; metadata local.
  No review ran in `goal-a-e/` and `goal-a-m/`: the line of their `report.md`
  that no reviewer reported findings says nothing of the code.
- `print-env.txt`: wrapper exports local profile (`REASON_LIVE_API=local`,
  effort none, no provider key).

With real hardware, use `coding/workflow/bugyguard_local.sh` with
`LLAMA_SERVER`/`LOCAL_MODEL` pointing to llama.cpp + a quantized Bonsai-class
GGUF (see `coding/workflow/LOCAL_MODEL.md`). Provider cost stays zero because
the endpoint is loopback; no external service is contacted by Bugyguard.
