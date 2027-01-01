#!/bin/sh
# coding/endpoint/tools/look.sh -- many look-ups in one call (2.93.0).
#
#   look.sh NAME...           each name's definition and the lines that use it
#   look.sh --text 'TEXT'     an item's commits, its names, their definitions
#   look.sh --rules WORD...   the paragraphs of CLAUDE.md that hold each word
#
# The repository is the git top level of the current directory
# (LOOK_REPO overrides it); where there is none it says so, exit 2. look.pl
# says what each mode prints.
set -eu
unset CDPATH
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
PARENT=$(dirname "$ROOT")
# Find a sibling cocolog checkout, a checkout under the parent's projects, or
# a cocolog on PATH when no explicit binary is given.
if [ -n "${REASON_COCOLOG:-}" ]; then
    COCOLOG=$REASON_COCOLOG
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
REPO=${LOOK_REPO:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}
COCOLOG_LIBRARY="$PARENT:$COCOLOG_DIR/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"
export COCOLOG_LIBRARY
exec "$COCOLOG" -s "$HERE/look.pl" -- "$REPO" "$@"
