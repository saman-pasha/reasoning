#!/bin/sh
# coding/workflow/bugyguard_local.sh -- run Bugyguard with a local,
# zero-provider-cost OpenAI-compatible model server (llama.cpp / Bonsai q2).
#
#   sh coding/workflow/bugyguard_local.sh --model /models/bonsai-9b-q2.gguf -- \
#       /root/work/cocolog/cocolog -s coding/workflow/run.pl -- --problem counter --out /tmp/c
#
#   sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 -- \
#       sh coding/workflow/goals-amd/goal_a/run.sh -- --tag local --arms E,M \
#       --tasks textops_join_words --review on
#
# Managed mode starts llama-server on loopback, waits for /health, exports the
# library(reasoning/live) local-backend environment, runs COMMAND, and cleans
# the server up. External mode (--server) uses an already running loopback
# OpenAI-compatible server and never kills it. Only loopback http:// URLs are
# accepted; no external service provider or API key is used.

set -eu

usage() {
    cat <<'EOF'
usage: bugyguard_local.sh [OPTIONS] [--] COMMAND ...

  --model PATH          GGUF model file for managed llama-server (or LOCAL_MODEL)
  --llama-server PATH   llama-server executable (or LLAMA_SERVER, or PATH)
  --model-name NAME     OpenAI model field (default bonsai-9b-q2)
  --server URL          use an already running loopback OpenAI-compatible server
  --port N              managed server port (default 8081)
  --host HOST           managed bind host (default 127.0.0.1)
  --ctx N               llama-server context size (default 8192)
  --gpu-layers N        llama-server -ngl value (default 99)
  --max-tokens N        REASON_LIVE_MAX_TOKENS for Bugyguard (default 4096)
  --effort LEVEL        REASON_LIVE_EFFORT: none/low/medium/high (default
                        none, or LOCAL_REASONING_EFFORT)
  --timeout SECONDS     REASON_LIVE_TIMEOUT per model call (default 600,
                        or LOCAL_TIMEOUT; master tasks may use 3600+)
  --health-timeout N    seconds to wait for managed /health (default 180)
  --log PATH            managed llama-server log (default /tmp/bugyguard-local-llama.log)
  --vram-mb N           GPU VRAM in MB for fit preflight (or LOCAL_VRAM_MB;
                        otherwise nvidia-smi is queried when available)
  --strict-fit          fail preflight if the model file exceeds the VRAM budget
  --preflight           validate configuration and print it; do not run
  --print-env           validate configuration and print shell exports
  --help                show this help

Environment alternatives: LOCAL_MODEL, LLAMA_SERVER, LOCAL_MODEL_NAME,
LOCAL_PORT, LOCAL_HOST, LOCAL_CTX, LOCAL_GPU_LAYERS, LOCAL_MAX_TOKENS,
LOCAL_HEALTH_TIMEOUT, LOCAL_SERVER_LOG, LOCAL_LLAMA_ARGS, LOCAL_TIMEOUT,
LOCAL_RETRIES, LOCAL_RETRY_WAIT, LOCAL_VRAM_MB,
LOCAL_VRAM_MODEL_PERCENT (default 75, headroom for KV cache/runtime),
LOCAL_REASONING_EFFORT (default none), LOCAL_API_KEY (optional; loopback needs none).
EOF
}

die() {
    printf 'bugyguard_local: %s\n' "$*" >&2
    exit 2
}

mode=run
server=${LOCAL_SERVER_URL:-}
port=${LOCAL_PORT:-8081}
host=${LOCAL_HOST:-127.0.0.1}
model=${LOCAL_MODEL:-}
llama=${LLAMA_SERVER:-}
model_name=${LOCAL_MODEL_NAME:-bonsai-9b-q2}
ctx=${LOCAL_CTX:-8192}
gpu_layers=${LOCAL_GPU_LAYERS:-99}
max_tokens=${LOCAL_MAX_TOKENS:-4096}
effort=${LOCAL_REASONING_EFFORT:-none}
timeout=${LOCAL_TIMEOUT:-600}
retries=${LOCAL_RETRIES:-1}
retry_wait=${LOCAL_RETRY_WAIT:-2}
health_timeout=${LOCAL_HEALTH_TIMEOUT:-180}
log=${LOCAL_SERVER_LOG:-/tmp/bugyguard-local-llama.log}
vram_mb=${LOCAL_VRAM_MB:-}
vram_percent=${LOCAL_VRAM_MODEL_PERCENT:-75}
strict_fit=no

while [ "$#" -gt 0 ]; do
    case "$1" in
        --model)
            [ "$#" -ge 2 ] || die '--model requires a path'
            model=$2; shift 2 ;;
        --llama-server)
            [ "$#" -ge 2 ] || die '--llama-server requires a path'
            llama=$2; shift 2 ;;
        --model-name)
            [ "$#" -ge 2 ] || die '--model-name requires a value'
            model_name=$2; shift 2 ;;
        --server)
            [ "$#" -ge 2 ] || die '--server requires a loopback URL'
            server=$2; shift 2 ;;
        --port)
            [ "$#" -ge 2 ] || die '--port requires a number'
            port=$2; shift 2 ;;
        --host)
            [ "$#" -ge 2 ] || die '--host requires a value'
            host=$2; shift 2 ;;
        --ctx)
            [ "$#" -ge 2 ] || die '--ctx requires a number'
            ctx=$2; shift 2 ;;
        --gpu-layers)
            [ "$#" -ge 2 ] || die '--gpu-layers requires a number'
            gpu_layers=$2; shift 2 ;;
        --max-tokens)
            [ "$#" -ge 2 ] || die '--max-tokens requires a number'
            max_tokens=$2; shift 2 ;;
        --effort)
            [ "$#" -ge 2 ] || die '--effort requires a level'
            effort=$2; shift 2 ;;
        --timeout)
            [ "$#" -ge 2 ] || die '--timeout requires seconds'
            timeout=$2; shift 2 ;;
        --health-timeout)
            [ "$#" -ge 2 ] || die '--health-timeout requires a number'
            health_timeout=$2; shift 2 ;;
        --log)
            [ "$#" -ge 2 ] || die '--log requires a path'
            log=$2; shift 2 ;;
        --vram-mb)
            [ "$#" -ge 2 ] || die '--vram-mb requires a number'
            vram_mb=$2; shift 2 ;;
        --strict-fit)
            strict_fit=yes; shift ;;
        --preflight)
            mode=preflight; shift ;;
        --print-env)
            mode=printenv; shift ;;
        --help|-h)
            usage; exit 0 ;;
        --)
            shift; break ;;
        -*)
            die "unknown option $1 (use --help)" ;;
        *)
            die "COMMAND must follow -- (got $1)" ;;
    esac
done

if [ "$mode" = run ] && [ "$#" -eq 0 ]; then
    die 'no COMMAND given (use -- COMMAND ...)'
fi

if [ -n "$server" ]; then
    case "$server" in
        http://127.0.0.1:*|http://localhost:*|http://\[::1\]:*) ;;
        *) die '--server must be a loopback http://127.0.0.1/localhost/[::1] URL' ;;
    esac
    case "$server" in
        */v1/chat/completions) chat_url=$server ;;
        *) chat_url="${server%/}/v1/chat/completions" ;;
    esac
else
    chat_url="http://$host:$port/v1/chat/completions"
    if [ -z "$llama" ]; then
        llama=$(command -v llama-server 2>/dev/null || true)
    fi
    if [ -z "$llama" ] || [ ! -x "$llama" ]; then
        die 'managed mode needs an executable llama-server (--llama-server, LLAMA_SERVER, or PATH)'
    fi
    if [ -z "$model" ] || [ ! -f "$model" ]; then
        die 'managed mode needs a GGUF model file (--model or LOCAL_MODEL)'
    fi
    bytes=$(wc -c < "$model" | tr -d ' ')
    model_mb=$(( (bytes + 1048575) / 1048576 ))
    if [ -z "$vram_mb" ] && command -v nvidia-smi >/dev/null 2>&1; then
        vram_mb=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n 1 | tr -d ' \r')
    fi
    fit_status=unknown
    budget_mb=
    if [ -n "$vram_mb" ]; then
        case "$vram_mb" in ''|*[!0-9]*) die "VRAM size must be an integer MB value, got '$vram_mb'" ;; esac
        case "$vram_percent" in ''|*[!0-9]*) die "LOCAL_VRAM_MODEL_PERCENT must be an integer 1..95" ;; esac
        if [ "$vram_percent" -lt 1 ] || [ "$vram_percent" -gt 95 ]; then
            die "LOCAL_VRAM_MODEL_PERCENT must be 1..95 (got $vram_percent)"
        fi
        budget_mb=$(( vram_mb * vram_percent / 100 ))
        if [ "$model_mb" -le "$budget_mb" ]; then
            fit_status=fit
        else
            fit_status=too_large
            if [ "$strict_fit" = yes ]; then
                die "model is ${model_mb} MiB > ${budget_mb} MiB budget (${vram_percent}% of ${vram_mb} MiB VRAM); use a smaller quantization or allow partial CPU offload"
            fi
            printf 'bugyguard_local: warning: model is %s MiB > %s MiB budget (%s%% of %s MiB VRAM); use a smaller quantization or partial CPU offload\n' \
                "$model_mb" "$budget_mb" "$vram_percent" "$vram_mb" >&2
        fi
    elif [ "$bytes" -gt 3800000000 ]; then
        printf 'bugyguard_local: warning: model is %s bytes; a 4GB GPU needs a <=~2-3GB 1-2 bit quantized model or partial CPU offload\n' "$bytes" >&2
    fi
fi

if [ "$mode" = preflight ] || [ "$mode" = printenv ]; then
    if [ "$mode" = printenv ]; then
        printf "REASON_LIVE_API='local'\n"
        printf "REASON_LIVE_URL='%s'\n" "$chat_url"
        printf "REASON_LIVE_MODEL='%s'\n" "$model_name"
        printf "REASON_LIVE_EFFORT='%s'\n" "$effort"
        printf "REASON_LIVE_MAX_TOKENS='%s'\n" "$max_tokens"
        printf "REASON_LIVE_TIMEOUT='%s'\n" "$timeout"
        printf "REASON_LIVE_RETRIES='%s'\n" "$retries"
        printf "REASON_LIVE_RETRY_WAIT='%s'\n" "$retry_wait"
        printf "REASON_LIVE_STREAM='no'\n"
        printf "REASON_LIVE_JSON='no'\n"
        printf "REASON_API_CACHE='off'\n"
    else
        if [ -n "$model" ] && [ -f "$model" ]; then
            model_mb_check=$(( ($(wc -c < "$model" | tr -d ' ') + 1048575) / 1048576 ))
        else
            model_mb_check=unknown
        fi
        printf 'local backend: api=local url=%s model=%s effort=%s max_tokens=%s ctx=%s gpu_layers=%s model_mb=%s vram_mb=%s model_budget_mb=%s fit=%s provider_cost=0\n' \
            "$chat_url" "$model_name" "$effort" "$max_tokens" "$ctx" "$gpu_layers" "$model_mb_check" "${vram_mb:-unknown}" "${budget_mb:-unknown}" "${fit_status:-unknown}"
    fi
    exit 0
fi

pid=
cleanup() {
    if [ -n "${pid:-}" ]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
}
trap cleanup EXIT INT TERM HUP

if [ -z "$server" ]; then
    printf 'bugyguard_local: starting llama-server on %s:%s model=%s ctx=%s gpu_layers=%s log=%s\n' \
        "$host" "$port" "$model" "$ctx" "$gpu_layers" "$log" >&2
    if [ -n "${LOCAL_LLAMA_ARGS:-}" ]; then
        # shellcheck disable=SC2086
        "$llama" -m "$model" --host "$host" --port "$port" -c "$ctx" -ngl "$gpu_layers" ${LOCAL_LLAMA_ARGS} > "$log" 2>&1 &
    else
        "$llama" -m "$model" --host "$host" --port "$port" -c "$ctx" -ngl "$gpu_layers" > "$log" 2>&1 &
    fi
    pid=$!
    command -v curl >/dev/null 2>&1 || die 'managed mode needs curl to wait for /health'
    waited=0
    ready=no
    while [ "$waited" -lt "$health_timeout" ]; do
        if ! kill -0 "$pid" 2>/dev/null; then
            printf 'bugyguard_local: llama-server exited early; log tail:\n' >&2
            tail -n 20 "$log" >&2 2>/dev/null || true
            exit 1
        fi
        if curl -fsS "http://$host:$port/health" >/dev/null 2>&1; then
            ready=yes
            break
        fi
        sleep 1
        waited=$((waited + 1))
    done
    if [ "$ready" != yes ]; then
        printf 'bugyguard_local: llama-server did not become healthy in %s s; log tail:\n' "$health_timeout" >&2
        tail -n 20 "$log" >&2 2>/dev/null || true
        exit 1
    fi
    printf 'bugyguard_local: llama-server ready (pid %s)\n' "$pid" >&2
fi

export REASON_LIVE_API=local
export REASON_LIVE_URL="$chat_url"
if [ -n "${LOCAL_API_KEY:-}" ]; then
    export REASON_LIVE_KEY="$LOCAL_API_KEY"
else
    unset REASON_LIVE_KEY 2>/dev/null || true
fi
export REASON_LIVE_MODEL="$model_name"
export REASON_LIVE_EFFORT="$effort"
export REASON_LIVE_MAX_TOKENS="$max_tokens"
export REASON_LIVE_TIMEOUT="$timeout"
export REASON_LIVE_RETRIES="$retries"
export REASON_LIVE_RETRY_WAIT="$retry_wait"
export REASON_LIVE_STREAM=no
export REASON_LIVE_JSON=no
export REASON_API_CACHE=off

status=0
"$@" || status=$?
exit "$status"
