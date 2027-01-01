#!/bin/sh
# run.sh -- launch the Cocolog Goal A repository benchmark runner.
#
#   coding/workflow/goals-amd/goal_a/run.sh -- --tag smoke --repeats 1 \
#       --arms E,M --tasks winstats_running_max,textops_join \
#       --review on --verify-repros on
#
# The runner itself is pure Cocolog (coding/workflow/goals-amd/goal_a/runner.pl);
# this script only sets the endpoint environment and the library path, each
# where the caller leaves it out. The binary is COCOLOG, else the cocolog
# checkout beside this repository, else the cocolog on PATH.
#
# The default endpoint's key is read at run time from /root/llm/api-key; no key
# is written into the repository. A local backend (REASON_LIVE_API=local) and
# any other URL are not given that key: they get REASON_LIVE_KEY, or `local'.
# A loopback server is asked with no proxy, whatever http_proxy names.
set -e
# an exported CDPATH makes cd say its directory, which would stand in a path twice
unset CDPATH
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
PARENT=$(dirname "$ROOT")
if [ -f "${COCOLOG:-}" ] && [ -x "${COCOLOG:-}" ]; then
    :   # the caller's binary (a directory is cicilang's own COCOLOG)
elif [ -x "$PARENT/cocolog/cocolog" ]; then
    COCOLOG=$PARENT/cocolog/cocolog
elif command -v cocolog >/dev/null 2>&1; then
    COCOLOG=$(command -v cocolog)
else
    echo 'goal_a/run.sh: no cocolog binary: set COCOLOG' >&2
    exit 2
fi
COCOLOG_DIR=$(cd "$(dirname "$COCOLOG")" && pwd)
COCOLOG=$COCOLOG_DIR/$(basename "$COCOLOG")
export COCOLOG_LIBRARY="$PARENT:$COCOLOG_DIR/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"
DEFAULT_URL=http://127.0.0.1:8080/v1/chat/completions
export REASON_LIVE_API=${REASON_LIVE_API:-openai}
export REASON_LIVE_URL=${REASON_LIVE_URL:-$DEFAULT_URL}
if [ -z "${REASON_LIVE_KEY:-}" ]; then
    REASON_LIVE_KEY=local
    case "$REASON_LIVE_API" in
        [Ll][Oo][Cc][Aa][Ll]) ;;
        *)  if [ "$REASON_LIVE_URL" = "$DEFAULT_URL" ] && [ -r /root/llm/api-key ]; then
                REASON_LIVE_KEY=$(cat /root/llm/api-key)
            fi ;;
    esac
fi
export REASON_LIVE_KEY
export REASON_LIVE_MODEL=${REASON_LIVE_MODEL:-deepseek-v41-flash-1214}
export REASON_LIVE_EFFORT=${REASON_LIVE_EFFORT:-low}
export REASON_LIVE_MAX_TOKENS=${REASON_LIVE_MAX_TOKENS:-16384}
export REASON_LIVE_TIMEOUT=${REASON_LIVE_TIMEOUT:-1800}
export REASON_LIVE_RETRIES=${REASON_LIVE_RETRIES:-2}
export REASON_LIVE_RETRY_WAIT=${REASON_LIVE_RETRY_WAIT:-5}
export REASON_API_CACHE=${REASON_API_CACHE:-off}
NP=${no_proxy:-${NO_PROXY:-}}
[ "$NP" = '*' ] || NP="127.0.0.1,localhost,::1${NP:+,$NP}"
export no_proxy="$NP" NO_PROXY="$NP"
cd "$ROOT"
# Accept either "-- --flag" or "--flag" after the script; cocolog gets one "--".
if [ "${1:-}" = "--" ]; then shift; fi
exec "$COCOLOG" -s coding/workflow/goals-amd/goal_a/runner.pl -- "$@"
