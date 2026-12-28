#!/bin/sh
# Runs the reasoning test cases from this repository's root.
#
#   sh run-tests.sh              all nineteen: version, reason, live, neural, typology, logic, explain, code, program, plan, derive, infer, mine, expand, answer, coding, workflow, repo, mend
#   sh run-tests.sh reason       one of them
#
# `version` is first on purpose: it fails when reason.pl is changed and
# reason_version/3 is not moved, which is cheaper to hear before the four
# long cases than after them.
#
# The module names are library(reasoning/...), so the repository's PARENT
# directory goes on the library path; the cocolog checkout beside it (or a
# running cocolog's own library/) supplies the tier-2 libraries the cases
# use. COCOLOG names the binary to use, when it is not ../cocolog/cocolog.
set -e
ROOT=$(cd "$(dirname "$0")" && pwd)
PARENT=$(dirname "$ROOT")
if [ -z "${COCOLOG:-}" ]; then
    for C in "$PARENT/cocolog/cocolog" \
             "$PARENT/Projects/GitHub/cocolog/cocolog" \
             "$HOME/Projects/GitHub/cocolog/cocolog"; do
        [ -x "$C" ] && { COCOLOG=$C; break; }
    done
fi
if [ -z "${COCOLOG:-}" ] || [ ! -x "$COCOLOG" ]; then
    COCOLOG=$(command -v cocolog) || {
        echo "run-tests: no cocolog binary: set COCOLOG" >&2
        exit 1
    }
fi
COCOLOG_DIR=$(cd "$(dirname "$COCOLOG")" && pwd)
LIBS="$PARENT"
[ -d "$PARENT/cocolog/library" ] && LIBS="$LIBS:$PARENT/cocolog/library"
[ -d "$COCOLOG_DIR/library" ] && LIBS="$LIBS:$COCOLOG_DIR/library"
[ -n "${COCOLOG_LIBRARY:-}" ] && LIBS="$LIBS:$COCOLOG_LIBRARY"
export COCOLOG_LIBRARY="$LIBS"
cd "$ROOT"
CASE=${1:-all}
case "$CASE" in
    all)      CASES="version reason live neural typology logic explain code program plan derive infer mine expand answer coding workflow repo mend" ;;
    version|reason|live|neural|typology|logic|explain|code|program|plan|derive|infer|mine|expand|answer|coding|workflow|repo|mend) CASES=$CASE ;;
    *) echo "run-tests: no such case: $CASE" >&2; exit 1 ;;
esac
RED=0
for C in $CASES; do
    case "$C" in
        coding) FILE=coding/test.pl ;;
        mend)   FILE=coding/repo/test.pl ;;
        *)      FILE=test/$C.pl ;;
    esac
    printf '%s\n' "===== $C ====="
    if "$COCOLOG" -s "$FILE"; then :; else RED=$((RED + 1)); fi
done
exit "$RED"
