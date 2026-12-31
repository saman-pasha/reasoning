#!/bin/sh
# coding/workflow/bonsai_gpu_service.sh -- local 4GB-VRAM llama-server
# service for Bonsai 2 Ternary 9B (GGUF) on AMD/ROCm.
#
#   sh coding/workflow/bonsai_gpu_service.sh start|stop|status|logs
#
# Profile: Ternary-Bonsai-2-9B-Q2_0.gguf (2.56GB file), 262144 (256k) context,
# 128 batch/ubatch, q4_0 K/V cache, ALL GPU layers (-ngl 999: model fully in
# VRAM), one slot, reasoning on with effort low, greedy temp 0. ROCm reports
# ~8.0GB idle and ~8.45GB active VRAM on the container's MI300X. Set
# LOCAL_GPU_LAYERS=0 for the earlier <4GB CPU-layer profile. Runs via the
# available llama.cpp ROCm container image on 127.0.0.1:8081. No external
# provider/key.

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

die() { printf 'bonsai_gpu_service: %s\n' "$*" >&2; exit 2; }

health() { curl -fsS --max-time 2 "http://127.0.0.1:$PORT/health" 2>/dev/null; }

vr() {
    if command -v rocm-smi >/dev/null 2>&1; then
        rocm-smi --showpids 2>/dev/null | awk -v n="$NAME" '/llama-server/ {print}' || true
    else
        echo 'rocm-smi unavailable'
    fi
}

case "$ACTION" in
    start)
        command -v docker >/dev/null 2>&1 || die 'docker is required for the service'
        [ -f "$MODEL" ] || die "model file not found: $MODEL"
        docker rm -f "$NAME" >/dev/null 2>&1 || true
        docker run -d --name "$NAME" --restart "$RESTART" \
            --device=/dev/kfd --device=/dev/dri --group-add video \
            --security-opt seccomp=unconfined --security-opt apparmor=unconfined \
            --ipc=host --shm-size=16g \
            -p "127.0.0.1:$PORT:8080" \
            -v "$(dirname "$MODEL"):/models:ro" \
            "$IMAGE" \
            -m "/models/$(basename "$MODEL")" \
            -ngl "$NGL" -c "$CTX" -fa on -np 1 -b "$BATCH" -ub "$BATCH" \
            --no-warmup --cache-type-k "${BONSAI_CACHE_K:-q4_0}" --cache-type-v "${BONSAI_CACHE_V:-q4_0}" \
            --host 0.0.0.0 --port 8080 --alias "$ALIAS" \
            --jinja --reasoning on --reasoning-effort "${BONSAI_REASONING_EFFORT:-low}" \
            --reasoning-budget "$REASONING_BUDGET" --temp 0 >/dev/null
        i=0
        while [ "$i" -lt 90 ]; do
            if health >/dev/null; then
                printf 'service ready: %s http://127.0.0.1:%s/v1/chat/completions model=%s\n' "$NAME" "$PORT" "$ALIAS"
                health; printf '\n'
                vr
                exit 0
            fi
            if ! docker ps --format '{{.Names}}' | grep -qx "$NAME"; then
                docker logs --tail 40 "$NAME" >&2 || true
                die 'container exited while starting'
            fi
            sleep 1; i=$((i+1))
        done
        die 'health timeout'
        ;;
    stop)
        docker rm -f "$NAME" >/dev/null 2>&1 || true
        printf 'stopped %s\n' "$NAME"
        ;;
    status)
        if docker ps --format '{{.Names}}' | grep -qx "$NAME"; then
            printf 'container: running (%s)\n' "$NAME"
            if health; then printf '\n'; fi
            printf 'endpoint: http://127.0.0.1:%s/v1/chat/completions\n' "$PORT"
            printf 'model: %s ctx=%s ngl=%s batch=%s effort=%s reasoning_budget=%s\n' "$ALIAS" "$CTX" "$NGL" "$BATCH" "${BONSAI_REASONING_EFFORT:-low}" "$REASONING_BUDGET"
            printf 'vram:\n'; vr
        else
            printf 'container: stopped (%s)\n' "$NAME"
        fi
        ;;
    logs)
        docker logs --tail 80 "$NAME" 2>&1 || true
        ;;
    *)
        die 'usage: bonsai_gpu_service.sh start|stop|status|logs'
        ;;
esac
