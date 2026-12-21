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
# (LOOK_REPO overrides it).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
PARENT=$(dirname "$ROOT")
COCOLOG=${REASON_COCOLOG:-$PARENT/cocolog/cocolog}
REPO=${LOOK_REPO:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}
COCOLOG_LIBRARY="$PARENT:$PARENT/cocolog/library" exec "$COCOLOG" -s "$HERE/checks.pl" -- "$REPO" "$@"
