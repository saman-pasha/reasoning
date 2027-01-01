#!/bin/sh
# coding/workflow/bugyguard_local.sh -- run Bugyguard with a local,
# zero-provider-cost OpenAI-compatible model server (llama.cpp / Bonsai q2).
#
#   sh coding/workflow/bugyguard_local.sh --model /models/bonsai-9b-q2.gguf -- \
#       ../cocolog/cocolog -s coding/workflow/run.pl -- --problem counter --out /tmp/c
#
#   sh coding/workflow/bugyguard_local.sh --server http://127.0.0.1:8081 -- \
#       sh coding/workflow/goals-amd/goal_a/run.sh -- --tag local --arms E,M \
#       --tasks textops_join_words --review on
#
# Managed mode starts llama-server on loopback, waits for /health, exports the
# library(reasoning/live) local-backend environment, runs COMMAND, and cleans
# the server up, also when a signal ends this script. A port on which another
# server listens is refused. External mode (--server) uses an already running
# loopback OpenAI-compatible server and never kills it. Only loopback http://
# URLs and hosts are accepted; no external service provider or API key is used,
# and no proxy is asked for the loopback.

set -eu

usage() {
    cat <<'EOF'
usage: bugyguard_local.sh [OPTIONS] [--] COMMAND ...

  --model PATH          GGUF model file for managed llama-server (or LOCAL_MODEL)
  --llama-server PATH   llama-server executable (or LLAMA_SERVER, or PATH)
  --model-name NAME     OpenAI model field (default bonsai-9b-q2)
  --server URL          use an already running loopback OpenAI-compatible server
  --port N              managed server port (default 8081)
  --host HOST           managed bind host: 127.0.0.1 (default) or localhost
  --ctx N               llama-server context size (default 8192)
  --gpu-layers N        llama-server -ngl value (default 99)
  --max-tokens N        REASON_LIVE_MAX_TOKENS for Bugyguard (default 4096)
  --effort LEVEL        REASON_LIVE_EFFORT: none/low/medium/high (default
                        none, or LOCAL_REASONING_EFFORT; the default is for
                        the local server alone: other backends are asked with
                        effort low)
  --timeout SECONDS     REASON_LIVE_TIMEOUT per model call (default 600,
                        or LOCAL_TIMEOUT; master tasks may use 3600+)
  --health-timeout N    seconds to wait for managed /health (default 180)
  --log PATH            managed llama-server log (default
                        bugyguard-local-llama-PORT.log in TMPDIR or /tmp)
  --vram-mb N           GPU VRAM in MB for fit preflight (or LOCAL_VRAM_MB;
                        otherwise nvidia-smi is queried when available)
  --strict-fit          fail preflight if the model file exceeds the VRAM budget
  --preflight           validate configuration and print it; do not run
  --print-env           validate configuration and print shell exports
  --help                show this help

Environment alternatives: LOCAL_MODEL, LLAMA_SERVER, LOCAL_SERVER_URL (--server),
LOCAL_MODEL_NAME, LOCAL_PORT, LOCAL_HOST, LOCAL_CTX, LOCAL_GPU_LAYERS,
LOCAL_MAX_TOKENS, LOCAL_HEALTH_TIMEOUT, LOCAL_SERVER_LOG, LOCAL_LLAMA_ARGS,
LOCAL_TIMEOUT, LOCAL_RETRIES, LOCAL_RETRY_WAIT, LOCAL_VRAM_MB,
LOCAL_VRAM_MODEL_PERCENT (default 75, headroom for KV cache/runtime),
LOCAL_REASONING_EFFORT (default none), LOCAL_API_KEY (optional; loopback needs none).
EOF
}

die() {
    printf 'bugyguard_local: %s\n' "$*" >&2
    exit 2
}

# print_export NAME VALUE: a line that gives NAME this VALUE in a shell
print_export() {
    printf "export %s='%s'\n" "$1" "$(printf '%s' "$2" | sed "s/'/'\\\\''/g")"
}

# loopback_url URL: the rule of live.pl's lv_loopback_url/1. The host is
# exactly 127.0.0.1, localhost or [::1]; after it the URL ends, its path
# begins, or a port of digits stands. The host of http://127.0.0.1:80@HOST
# is HOST.
loopback_url() {
    lu=${1#[Hh][Tt][Tt][Pp]://}
    [ "$lu" != "$1" ] || return 1
    case "$lu" in
        127.0.0.1*) lu=${lu#127.0.0.1} ;;
        [Ll][Oo][Cc][Aa][Ll][Hh][Oo][Ss][Tt]*) lu=${lu#?????????} ;;
        '[::1]'*) lu=${lu#?????} ;;
        *) return 1 ;;
    esac
    case "$lu" in
        :*) lu=${lu#:}; lu=${lu%%[/?#]*}
            case "$lu" in *[!0-9]*) return 1 ;; esac ;;
        ''|[/?#]*) ;;
        *) return 1 ;;
    esac
}

# curl and library(curl) send a request for the loopback to the proxy that the
# environment names, unless no_proxy names the loopback. `*' names every host.
np=${no_proxy:-${NO_PROXY:-}}
[ "$np" = '*' ] || np="127.0.0.1,localhost,::1${np:+,$np}"
export no_proxy="$np" NO_PROXY="$np"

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
log=${LOCAL_SERVER_LOG:-}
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
    loopback_url "$server" ||
        die "--server must be an http:// URL whose host is 127.0.0.1, localhost or [::1] (got '$server')"
    case "$server" in
        */v1/chat/completions) chat_url=$server ;;
        */v1|*/v1/) chat_url="${server%/}/chat/completions" ;;
        *) chat_url="${server%/}/v1/chat/completions" ;;
    esac
else
    case "$host" in
        127.0.0.1|localhost) ;;
        *) die "--host must be 127.0.0.1 or localhost (got '$host'): the model server has no key" ;;
    esac
    case "$port" in ''|*[!0-9]*) die "--port must be a number (got '$port')" ;; esac
    { [ "$port" -ge 1 ] && [ "$port" -le 65535 ]; } 2>/dev/null ||
        die "--port must be 1..65535 (got '$port')"
    case "$health_timeout" in ''|*[!0-9]*) die "--health-timeout must be a number of seconds (got '$health_timeout')" ;; esac
    chat_url="http://$host:$port/v1/chat/completions"
    # two servers at one time have two logs: a failed start shows its own
    [ -n "$log" ] || log=${TMPDIR:-/tmp}/bugyguard-local-llama-$port.log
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
        # no driver (a sentence) or a card that does not say it ([N/A]): unknown
        case "$vram_mb" in *[!0-9]*) vram_mb= ;; esac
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
        # the environment of a run, for eval; a local key is named, not shown
        print_export REASON_LIVE_API local
        print_export REASON_LIVE_URL "$chat_url"
        if [ -n "${LOCAL_API_KEY:-}" ]; then
            printf 'export REASON_LIVE_KEY="$LOCAL_API_KEY"\n'
        else
            printf 'unset REASON_LIVE_KEY\n'
        fi
        print_export REASON_LIVE_MODEL "$model_name"
        print_export REASON_LIVE_EFFORT "$effort"
        print_export REASON_LIVE_MAX_TOKENS "$max_tokens"
        print_export REASON_LIVE_TIMEOUT "$timeout"
        print_export REASON_LIVE_RETRIES "$retries"
        print_export REASON_LIVE_RETRY_WAIT "$retry_wait"
        print_export REASON_LIVE_STREAM no
        print_export REASON_LIVE_JSON no
        print_export REASON_API_CACHE off
        print_export no_proxy "$np"
        print_export NO_PROXY "$np"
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
cmd_pid=
watch_pid=

# family PARENT PID ...: each PID that is a child of PARENT (- for any parent),
# and all that stands below it, a parent before its children. The PIDs as they
# are where ps does not list the processes.
family() {
    of=$1; shift
    all=$(ps -A -o pid= -o ppid= 2>/dev/null) || { echo "$@"; return 0; }
    printf '%s\n' "$all" | awk -v of="$of" -v tops=" $* " '
        { pid[NR] = $1; up[NR] = $2
          if (index(tops, " " $1 " ") && (of == "-" || of == $2)) { got[$1] = 1; print $1 } }
        END { do { more = 0
                   for (i = 1; i <= NR; i++)
                       if (got[up[i]] && !got[pid[i]]) { got[pid[i]] = more = 1; print pid[i] }
              } while (more) }'
}

# Ends the command and the managed server with all that stands below them: a
# shell leaves its children when it ends, and a launcher of llama-server may be
# one. Each process gets TERM, and KILL if it is still there after 5 s, so this
# function always comes to its end. Only what this script started is taken: the
# number of a process that has ended can be another program's.
cleanup() {
    trap - EXIT
    trap '' HUP INT QUIT PIPE TERM
    [ -n "$pid$cmd_pid" ] || return 0
    # shellcheck disable=SC2086
    procs=$(family "$$" $cmd_pid $pid $watch_pid)
    # shellcheck disable=SC2086
    [ -z "$procs" ] || kill $procs 2>/dev/null || true
    left=50
    while :; do
        still=
        for p in $procs; do
            # an ended process that nobody has waited for yet has the state Z
            case $(ps -o stat= -p "$p" 2>/dev/null) in Z*) continue ;; esac
            ! kill -0 "$p" 2>/dev/null || still="$still $p"
        done
        procs=$still
        [ -n "$procs" ] && [ "$left" -gt 0 ] || break
        sleep 0.1 2>/dev/null || { sleep 1; left=$((left - 9)); }
        left=$((left - 1))
    done
    # shellcheck disable=SC2086
    [ -z "$procs" ] || kill -9 $procs 2>/dev/null || true
}
trap cleanup EXIT
trap 'cleanup; exit 129' HUP
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 131' QUIT
trap 'cleanup; exit 141' PIPE
trap 'cleanup; exit 143' TERM

if [ -z "$server" ]; then
    command -v curl >/dev/null 2>&1 || die 'managed mode needs curl to wait for /health'
    # curl's status 7 is a refused connection: nothing listens on the port.
    # Any other server there would answer /health for the new one.
    taken=0
    curl -s --noproxy '*' --max-time 2 -o /dev/null "http://$host:$port/health" || taken=$?
    [ "$taken" -eq 7 ] ||
        die "another server listens on $host:$port: stop it, take another --port, or use it with --server http://$host:$port"
    printf 'bugyguard_local: starting llama-server on %s:%s model=%s ctx=%s gpu_layers=%s log=%s\n' \
        "$host" "$port" "$model" "$ctx" "$gpu_layers" "$log" >&2
    if [ -n "${LOCAL_LLAMA_ARGS:-}" ]; then
        # shellcheck disable=SC2086
        "$llama" -m "$model" --host "$host" --port "$port" -c "$ctx" -ngl "$gpu_layers" ${LOCAL_LLAMA_ARGS} > "$log" 2>&1 &
    else
        "$llama" -m "$model" --host "$host" --port "$port" -c "$ctx" -ngl "$gpu_layers" > "$log" 2>&1 &
    fi
    pid=$!
    # KILL runs no trap: this watcher ends the server of a script that is gone
    (   while kill -0 "$$" && kill -0 "$pid"; do sleep 1; done
        kill -0 "$$" || kill $(family - "$pid")
    ) < /dev/null > /dev/null 2>&1 &
    watch_pid=$!
    deadline=$(( $(date +%s) + health_timeout ))
    ready=no
    while [ "$(date +%s)" -lt "$deadline" ]; do
        if ! kill -0 "$pid" 2>/dev/null; then
            printf 'bugyguard_local: llama-server exited early; log tail:\n' >&2
            tail -n 20 "$log" >&2 2>/dev/null || true
            exit 1
        fi
        if curl -fsS --noproxy '*' --max-time 2 "http://$host:$port/health" >/dev/null 2>&1; then
            ready=yes
            break
        fi
        sleep 1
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
# The tools keep REASON_LIVE_KEY from the programs that they test: it is the
# key's only name.
unset LOCAL_API_KEY
export REASON_LIVE_MODEL="$model_name"
export REASON_LIVE_EFFORT="$effort"
export REASON_LIVE_MAX_TOKENS="$max_tokens"
export REASON_LIVE_TIMEOUT="$timeout"
export REASON_LIVE_RETRIES="$retries"
export REASON_LIVE_RETRY_WAIT="$retry_wait"
export REASON_LIVE_STREAM=no
export REASON_LIVE_JSON=no
export REASON_API_CACHE=off

# The command runs in the background, with this script's own stdin: a shell
# runs a trap only when its foreground command has ended, but at once while it
# waits for a background one. A closed stdin is /dev/null for the command.
if (: 9<&0) 2>/dev/null; then exec 9<&0; else exec 9</dev/null; fi
"$@" <&9 9<&- &
cmd_pid=$!
exec 9<&-
status=0
wait "$cmd_pid" || status=$?
cmd_pid=
if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
    printf 'bugyguard_local: llama-server ended before the command did; log tail:\n' >&2
    tail -n 20 "$log" >&2 2>/dev/null || true
fi
exit "$status"
