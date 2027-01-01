#!/bin/sh
# Runs the reasoning test cases from this repository's root.
#
#   sh run-tests.sh              all twenty: version, reason, live, neural, typology, logic, explain, code, program, plan, derive, infer, mine, expand, answer, coding, workflow, bugyguard, repo, mend
#   sh run-tests.sh reason       one of them
#
# `version` is first on purpose: it fails when reason.pl is changed and
# reason_version/3 is not moved, which is cheaper to hear before the four
# long cases than after them.
#
# `bugyguard' is every program of test/bugyguard/, REASON_JOBS of them at
# one time (3). Each is a case of its own too:
#   sh run-tests.sh bugyguard/review
#
# The module names are library(reasoning/...), so the repository's PARENT
# directory goes on the library path; the cocolog checkout beside it (or a
# running cocolog's own library/) supplies the tier-2 libraries the cases
# use. COCOLOG names the binary to use, when it is not ../cocolog/cocolog.
set -e
unset CDPATH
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
    all)      CASES="version reason live neural typology logic explain code program plan derive infer mine expand answer coding workflow bugyguard repo mend" ;;
    version|reason|live|neural|typology|logic|explain|code|program|plan|derive|infer|mine|expand|answer|coding|workflow|bugyguard|repo|mend) CASES=$CASE ;;
    bugyguard/*) [ -f "test/$CASE.pl" ] || { echo "run-tests: no such case: $CASE" >&2; exit 1; }; CASES=$CASE ;;
    *) echo "run-tests: no such case: $CASE" >&2; exit 1 ;;
esac
# every program of a directory, some at one time; their output in order
run_dir() {
    T=$(mktemp -d) || return 1
    for F in "$1"/*.pl; do printf '%s\n' "$F"; done |
        COCOLOG=$COCOLOG T=$T xargs -P "${REASON_JOBS:-3}" -I '{}' sh -c \
            'B=$(basename "$1" .pl); "$COCOLOG" -s "$1" > "$T/$B.log" 2>&1; echo $? > "$T/$B.exit"' sh '{}'
    R=0
    for F in "$1"/*.pl; do
        B=$(basename "$F" .pl)
        printf '%s\n' "----- $F -----"
        cat "$T/$B.log"
        if [ "$(cat "$T/$B.exit" 2>/dev/null)" != 0 ]; then
            echo "RED: $F"
            R=1
        fi
    done
    rm -rf "$T"
    return $R
}
RED=0
for C in $CASES; do
    if [ "$C" = bugyguard ]; then
        printf '%s\n' "===== $C ====="
        run_dir test/bugyguard || RED=$((RED + 1))
        continue
    fi
    case "$C" in
        coding) FILE=coding/test.pl ;;
        mend)   FILE=coding/repo/test.pl ;;
        *)      FILE=test/$C.pl ;;
    esac
    printf '%s\n' "===== $C ====="
    if "$COCOLOG" -s "$FILE"; then :; else RED=$((RED + 1)); fi
done
exit "$RED"
