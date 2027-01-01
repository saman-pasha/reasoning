#!/bin/sh
# coding/endpoint/tools/checks.sh -- the checks of a change in one call (2.93.0).
#
#   checks.sh [--no-build] [CASE...]
#
# Builds what the working tree's change needs, the test binaries it
# reaches too (testbin.sh), lints its Prolog files, runs the card check
# and the linter's index check, the cases named and the cases of its test
# files, and says the repository's closing rules it leaves open
# (checks.pl).
# The repository is the git top level of the current directory
# (LOOK_REPO overrides it); where there is none it says so, exit 2.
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
exec "$COCOLOG" -s "$HERE/checks.pl" -- "$REPO" "$@"
