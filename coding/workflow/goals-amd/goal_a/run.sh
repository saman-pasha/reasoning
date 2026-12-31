#!/bin/sh
# run.sh -- launch the Cocolog Goal A repository benchmark runner.
#
#   coding/workflow/goals-amd/goal_a/run.sh -- --tag smoke --repeats 1 \
#       --arms E,M --tasks winstats_running_max,textops_join \
#       --review on --verify-repros on
#
# The endpoint key is read at run time from /root/llm/api-key; no key is
# written into the repository.  The runner itself is pure Cocolog
# (coding/workflow/goals-amd/goal_a/runner.pl); this script only sets the
# endpoint environment and the library path.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
COCOLOG=${COCOLOG:-/root/work/cocolog/cocolog}
export COCOLOG_LIBRARY=/root/work:/root/work/cocolog/library
export REASON_LIVE_API=${REASON_LIVE_API:-openai}
export REASON_LIVE_URL=${REASON_LIVE_URL:-http://127.0.0.1:8080/v1/chat/completions}
if [ -z "${REASON_LIVE_KEY:-}" ]; then
    if [ -r /root/llm/api-key ]; then
        export REASON_LIVE_KEY="$(cat /root/llm/api-key)"
    else
        export REASON_LIVE_KEY=local
    fi
else
    export REASON_LIVE_KEY
fi
export REASON_LIVE_MODEL=${REASON_LIVE_MODEL:-deepseek-v41-flash-1214}
export REASON_LIVE_EFFORT=${REASON_LIVE_EFFORT:-low}
export REASON_LIVE_MAX_TOKENS=${REASON_LIVE_MAX_TOKENS:-16384}
export REASON_LIVE_TIMEOUT=${REASON_LIVE_TIMEOUT:-1800}
export REASON_LIVE_RETRIES=${REASON_LIVE_RETRIES:-2}
export REASON_LIVE_RETRY_WAIT=${REASON_LIVE_RETRY_WAIT:-5}
export REASON_API_CACHE=${REASON_API_CACHE:-off}
cd "$ROOT"
# Accept either "-- --flag" or "--flag" after the script; cocolog gets one "--".
if [ "${1:-}" = "--" ]; then shift; fi
exec "$COCOLOG" -s coding/workflow/goals-amd/goal_a/runner.pl -- "$@"
