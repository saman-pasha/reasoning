#!/bin/sh
# coding/endpoint/tools/look.sh -- many look-ups in one call (2.93.0).
#
#   look.sh NAME...           each name's definition and the lines that use it
#   look.sh --text 'TEXT'     an item's commits, its names, their definitions
#   look.sh --rules WORD...   the paragraphs of CLAUDE.md that hold each word
#
# The repository is the git top level of the current directory
# (LOOK_REPO overrides it); look.pl says what each mode prints.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
PARENT=$(dirname "$ROOT")
COCOLOG=${REASON_COCOLOG:-$PARENT/cocolog/cocolog}
REPO=${LOOK_REPO:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}
COCOLOG_LIBRARY="$PARENT:$PARENT/cocolog/library" exec "$COCOLOG" -s "$HERE/look.pl" -- "$REPO" "$@"
