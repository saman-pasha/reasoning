#!/bin/sh
# coding/endpoint/run-httpd.sh -- the cocolog httpd endpoint.
#
#   export CODING_ENDPOINT_KEY_ENV=...
#   export CODING_ENDPOINT_TOKEN=...
#   coding/endpoint/run-httpd.sh
#
# This version asks the backend for one whole reply: no SSE pass-through.
# It binds every interface (library(tcp) has no host argument), so the
# bearer token is the guard. Without one the chat is open to every client of
# the port: so no claim of a reply is run, nothing is looked up in
# CODING_ENDPOINT_REPO, and the routes of bugyguard are refused. Set
# CODING_ENDPOINT_PORT to move it.
#
# The endpoint adds one note after the task: the programs method B
# derived for the functions the task names by a signature line (README,
# "The derived functions (method B)"), or, where it derives none, the
# task said again in controlled English (README, "The controlled English
# note"). Four models: c, cocolog, python and auto, the languages the task
# names. Where it derives none, the agent's last reply of a turn is
# followed by the claim check (README, "The claim check"): the reasoner
# runs the claims the work depends on as Prolog checks, and
# CODING_ENDPOINT_CLAIMS_LOG=FILE keeps each check; with
# CODING_ENDPOINT_COMPARE=the repository's cocolog binary, a claim about
# what swipl does is run in that build and in swipl 9.0.4 (README, "The
# comparison"). A model helps once
# a task (REASON_LIVE_*,
# or the IR repair's model and key where REASON_LIVE_KEY is unset).
#
# The knowledge base is an embedded store, CODING_ENDPOINT_STORE
# (coding/endpoint/store unless set): each task's restatement, and the
# template rows, rewrites and verdicts the model gives the translator
# (ir_repair.pl, live_ir.pl), are kept there, and the next process reads
# them. coding/endpoint/store is COMMITTED, so what one machine learned is
# the next one's start: it holds every task this endpoint restated, word
# for word, so a server whose requests are private names a store of its
# own. Commit it only while no
# endpoint runs on it. CODING_ENDPOINT_STORE=local keeps everything in the
# process alone.
set -eu
unset CDPATH
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
PARENT=$(dirname "$ROOT")
# Find a sibling cocolog checkout, a checkout under the parent's projects, or
# a cocolog on PATH when no explicit binary is given.
if [ -n "${REASON_COCOLOG:-}" ]; then
    COCOLOG=$REASON_COCOLOG
elif [ -f "${COCOLOG:-}" ] && [ -x "${COCOLOG:-}" ]; then
    :   # the caller's binary, as through 3.0.0 (a directory is cicilang's own COCOLOG)
elif [ -x "$PARENT/cocolog/cocolog" ]; then
    COCOLOG=$PARENT/cocolog/cocolog
elif [ -x "$PARENT/Projects/GitHub/cocolog/cocolog" ]; then
    COCOLOG=$PARENT/Projects/GitHub/cocolog/cocolog
elif [ -x "${HOME:-}/Projects/GitHub/cocolog/cocolog" ]; then
    COCOLOG=$HOME/Projects/GitHub/cocolog/cocolog
elif command -v cocolog >/dev/null 2>&1; then
    COCOLOG=$(command -v cocolog)
else
    echo "$(basename "$0"): no cocolog binary: set REASON_COCOLOG" >&2
    exit 2
fi
COCOLOG_DIR=$(cd "$(dirname "$COCOLOG")" && pwd)
COCOLOG_LIBRARY="$PARENT:$COCOLOG_DIR/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"
export COCOLOG_LIBRARY
cd "$ROOT"
STORE=${CODING_ENDPOINT_STORE:-$ROOT/coding/endpoint/store}
if [ "$STORE" = local ]; then
    exec "$COCOLOG" -s coding/endpoint/httpd.pl
fi
mkdir -p "$STORE"
exec "$COCOLOG" --embed "$STORE" -s coding/endpoint/httpd.pl
