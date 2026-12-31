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
  --health-timeout N    seconds to wait for managed /health (default 180)
  --log PATH            managed llama-server log (default /tmp/bugyguard-local-llama.log)
  --preflight           validate configuration and print it; do not run
  --print-env           validate configuration and print shell exports
  --help                show this help

Environment alternatives: LOCAL_MODEL, LLAMA_SERVER, LOCAL_MODEL_NAME,
LOCAL_PORT, LOCAL_HOST, LOCAL_CTX, LOCAL_GPU_LAYERS, LOCAL_MAX_TOKENS,
LOCAL_HEALTH_TIMEOUT, LOCAL_SERVER_LOG, LOCAL_LLAMA_ARGS, LOCAL_TIMEOUT,
LOCAL_RETRIES, LOCAL_RETRY_WAIT, LOCAL_API_KEY (optional; loopback needs none).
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
timeout=${LOCAL_TIMEOUT:-600}
retries=${LOCAL_RETRIES:-1}
retry_wait=${LOCAL_RETRY_WAIT:-2}
health_timeout=${LOCAL_HEALTH_TIMEOUT:-180}
log=${LOCAL_SERVER_LOG:-/tmp/bugyguard-local-llama.log}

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
        --health-timeout)
            [ "$#" -ge 2 ] || die '--health-timeout requires a number'
            health_timeout=$2; shift 2 ;;
        --log)
            [ "$#" -ge 2 ] || die '--log requires a path'
            log=$2; shift 2 ;;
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
    if [ "$bytes" -gt 3800000000 ]; then
        printf 'bugyguard_local: warning: model is %s bytes; a 4GB GPU needs a <=~2-3GB 1-2 bit quantized model or partial CPU offload\n' "$bytes" >&2
    fi
fi

if [ "$mode" = preflight ] || [ "$mode" = printenv ]; then
    if [ "$mode" = printenv ]; then
        printf "REASON_LIVE_API='local'\n"
        printf "REASON_LIVE_URL='%s'\n" "$chat_url"
        printf "REASON_LIVE_MODEL='%s'\n" "$model_name"
        printf "REASON_LIVE_EFFORT='none'\n"
        printf "REASON_LIVE_MAX_TOKENS='%s'\n" "$max_tokens"
        printf "REASON_LIVE_TIMEOUT='%s'\n" "$timeout"
        printf "REASON_LIVE_RETRIES='%s'\n" "$retries"
        printf "REASON_LIVE_RETRY_WAIT='%s'\n" "$retry_wait"
        printf "REASON_LIVE_STREAM='no'\n"
        printf "REASON_LIVE_JSON='no'\n"
        printf "REASON_API_CACHE='off'\n"
    else
        printf 'local backend: api=local url=%s model=%s effort=none max_tokens=%s ctx=%s gpu_layers=%s provider_cost=0\n' \
            "$chat_url" "$model_name" "$max_tokens" "$ctx" "$gpu_layers"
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
export REASON_LIVE_EFFORT=none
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
