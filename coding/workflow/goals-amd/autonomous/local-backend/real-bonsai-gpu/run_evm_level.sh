#!/bin/sh
# Run one EVM difficulty level with the Bonsai 256k/low-effort service.
# Master tasks use raised per-call/wall timeouts and larger output budgets.
#
#   sh run_evm_level.sh master OUT_DIR [extra bugyguard_bench args ...]
#   sh run_evm_level.sh easy   OUT_DIR [extra bugyguard_bench args ...]

set -eu
DIFF=${1:?difficulty required: easy|medium|hard|expert|master}
OUT=${2:?output directory required}
shift 2
unset CDPATH
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../../.." && pwd)
COCOLOG=${COCOLOG:-/root/work/cocolog/cocolog}
LIB=${COCOLOG_LIBRARY:-/root/work:/root/work/cocolog/library}
PORT=${LOCAL_PORT:-8081}

case "$DIFF" in
    master)
        MAX_TOKENS=${MASTER_MAX_TOKENS:-16384}
        MODEL_TIMEOUT=${MASTER_MODEL_TIMEOUT:-7200}
        WALL_TIMEOUT=${MASTER_WALL_TIMEOUT:-10800}
        ;;
    easy|medium|hard|expert)
        MAX_TOKENS=${TASK_MAX_TOKENS:-4096}
        MODEL_TIMEOUT=${TASK_MODEL_TIMEOUT:-600}
        WALL_TIMEOUT=${TASK_WALL_TIMEOUT:-3600}
        ;;
    *)
        echo "run_evm_level: difficulty must be easy|medium|hard|expert|master" >&2
        exit 2
        ;;
esac

mkdir -p "$OUT/export"
export COCOLOG_LIBRARY="$LIB"
cd "$ROOT"
"$COCOLOG" -s coding/workflow/bugyguard_suite.pl -- \
    --action export --difficulty "$DIFF" \
    --name "bonsai-evm-$DIFF" --out "$OUT/export" \
    > "$OUT/export.out" 2> "$OUT/export.err"

cd "$ROOT"
timeout "$WALL_TIMEOUT" sh coding/workflow/bugyguard_local.sh \
    --server "http://127.0.0.1:$PORT" --effort low \
    --max-tokens "$MAX_TOKENS" --timeout "$MODEL_TIMEOUT" -- \
    "$COCOLOG" -s coding/workflow/bugyguard_bench.pl -- \
    --file "$OUT/export/suite.json" --out "$OUT/campaign" \
    --no-review --no-history "$@" \
    > "$OUT/campaign.out" 2> "$OUT/campaign.err"
