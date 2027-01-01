#!/bin/sh
# coding/workflow/bonsai_gpu_service.sh -- local llama-server service for
# Bonsai 2 Ternary 9B (GGUF) on AMD/ROCm.
#
#   sh coding/workflow/bonsai_gpu_service.sh start|stop|status|logs
#
# Profile: Ternary-Bonsai-2-9B-Q2_0.gguf (2.56GB file), 262144 (256k) context,
# 128 batch/ubatch, q4_0 K/V cache, ALL GPU layers (-ngl 999: model fully in
# VRAM), one slot, reasoning on with effort low, greedy temp 0. This default
# needs a GPU with more than 8GB: ROCm reports ~8.2GB idle and ~8.6GB active
# VRAM on the container's MI300X. A 4GB GPU needs LOCAL_GPU_LAYERS=0, the
# profile with its layers on the CPU (~2.6GB idle, ~2.8GB active). Runs via
# the available llama.cpp ROCm container image on 127.0.0.1:8081. No external
# provider/key.
#
# A start whose server ends, or that a signal ends, shows the server's log and
# leaves no container. A server that is not healthy after BONSAI_HEALTH_TIMEOUT
# seconds (90) may still load its model: its log is shown and it goes on. The
# restart policy (BONSAI_RESTART) is set only once the server is healthy:
# docker restarts a container that ends at once without end, and lists it as
# running while it does. Only a container that this script made is removed.

set -eu

ACTION=${1:-status}
NAME=${BONSAI_SERVICE_NAME:-bugyguard-bonsai}
IMAGE=${BONSAI_IMAGE:-ghcr.io/ggml-org/llama.cpp:server-rocm}
MODEL=${LOCAL_MODEL:-/models/bonsai-9b-q2/Ternary-Bonsai-2-9B-Q2_0.gguf}
PORT=${LOCAL_PORT:-8081}
NGL=${LOCAL_GPU_LAYERS:-999}
CTX=${LOCAL_CTX:-262144}
BATCH=${BONSAI_BATCH:-128}
MAX_TOKENS=${LOCAL_MAX_TOKENS:-1024}
ALIAS=${LOCAL_MODEL_NAME:-bonsai-9b-q2}
RESTART=${BONSAI_RESTART:-unless-stopped}
REASONING_BUDGET=${BONSAI_REASONING_BUDGET:-1024}
HEALTH_TIMEOUT=${BONSAI_HEALTH_TIMEOUT:-90}

die() { printf 'bonsai_gpu_service: %s\n' "$*" >&2; exit 2; }

# listed [-a]: docker lists the container as running (-a: or as ended)
listed() {
    names=$(docker ps "$@" --format '{{.Names}}') || die 'docker does not answer'
    printf '%s\n' "$names" | grep -qxF -- "$NAME"
}

# remove: no container of this name, or an error where it is not this script's
remove() {
    listed -a || return 0
    [ "$(docker inspect -f '{{index .Config.Labels "bugyguard.bonsai"}}' "$NAME")" = yes ] ||
        die "this script did not make the container $NAME: remove it yourself, or give another BONSAI_SERVICE_NAME"
    docker rm -f "$NAME" >/dev/null || die "the container $NAME is not removed"
}

# health ADDRESS: what the server at ADDRESS (host:port) says of itself
health() { curl -fsS --noproxy '*' --max-time 2 "http://$1/health" 2>/dev/null; }

# failed WHY: the log of a server that did not start, and no container
failed() {
    trap '' HUP INT QUIT PIPE TERM
    docker logs --tail 40 "$NAME" >&2 || true
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    ! listed -a || die "$1; the container $NAME is still there"
    die "$1; the container is removed"
}

vr() {
    if command -v rocm-smi >/dev/null 2>&1; then
        rocm-smi --showpids 2>/dev/null | awk -v n="$NAME" '/llama-server/ {print}' || true
    else
        echo 'rocm-smi unavailable'
    fi
}

case "$ACTION" in
    start|stop|status|logs) ;;
    *) die 'usage: bonsai_gpu_service.sh start|stop|status|logs' ;;
esac
command -v docker >/dev/null 2>&1 || die 'docker is required for the service'

case "$ACTION" in
    start)
        command -v curl >/dev/null 2>&1 || die 'curl is required to wait for /health'
        [ -f "$MODEL" ] || die "model file not found: $MODEL"
        case "$HEALTH_TIMEOUT" in ''|*[!0-9]*) die "BONSAI_HEALTH_TIMEOUT must be a number of seconds (got '$HEALTH_TIMEOUT')" ;; esac
        # docker takes a relative directory as the name of a volume; an exported
        # CDPATH makes cd say its directory
        unset CDPATH
        MODELS=$(cd "$(dirname "$MODEL")" && pwd)
        remove
        trap 'failed "the start was interrupted"' HUP INT QUIT PIPE TERM
        docker run -d --name "$NAME" --restart no --label bugyguard.bonsai=yes \
            --device=/dev/kfd --device=/dev/dri --group-add video \
            --security-opt seccomp=unconfined --security-opt apparmor=unconfined \
            --ipc=host --shm-size=16g \
            -p "127.0.0.1:$PORT:8080" \
            -v "$MODELS:/models:ro" \
            "$IMAGE" \
            -m "/models/$(basename "$MODEL")" \
            -ngl "$NGL" -c "$CTX" -fa on -np 1 -b "$BATCH" -ub "$BATCH" \
            --no-warmup --cache-type-k "${BONSAI_CACHE_K:-q4_0}" --cache-type-v "${BONSAI_CACHE_V:-q4_0}" \
            --host 0.0.0.0 --port 8080 --alias "$ALIAS" \
            --jinja --reasoning on --reasoning-effort "${BONSAI_REASONING_EFFORT:-low}" \
            --reasoning-budget "$REASONING_BUDGET" --temp 0 >/dev/null ||
            failed 'docker run failed'
        deadline=$(( $(date +%s) + HEALTH_TIMEOUT ))
        while :; do
            if health "127.0.0.1:$PORT" >/dev/null; then
                trap - HUP INT QUIT PIPE TERM
                docker update --restart "$RESTART" "$NAME" >/dev/null ||
                    printf 'bonsai_gpu_service: the restart policy %s is not set\n' "$RESTART" >&2
                printf 'service ready: %s http://127.0.0.1:%s/v1/chat/completions model=%s\n' "$NAME" "$PORT" "$ALIAS"
                health "127.0.0.1:$PORT"; printf '\n'
                vr
                exit 0
            fi
            listed || failed 'container exited while starting'
            [ "$(date +%s)" -lt "$deadline" ] || break
            sleep 1
        done
        docker logs --tail 40 "$NAME" >&2 || true
        die "not healthy after $HEALTH_TIMEOUT s (BONSAI_HEALTH_TIMEOUT); the container goes on, with no restart policy: \`status' tells when it answers, \`stop' ends it"
        ;;
    stop)
        remove
        printf 'stopped %s\n' "$NAME"
        ;;
    status)
        if listed; then
            # the container's own address and arguments, not this shell's
            addr=$(docker port "$NAME" 8080/tcp | head -n 1)
            printf 'container: running (%s)\n' "$NAME"
            if health "$addr"; then printf '\n'; fi
            printf 'endpoint: http://%s/v1/chat/completions\n' "$addr"
            printf 'server arguments: %s\n' "$(docker inspect -f '{{join .Config.Cmd " "}}' "$NAME")"
            printf 'vram:\n'; vr
        else
            printf 'container: stopped (%s)\n' "$NAME"
        fi
        ;;
    logs)
        docker logs --tail 80 "$NAME" 2>&1 || true
        ;;
esac
