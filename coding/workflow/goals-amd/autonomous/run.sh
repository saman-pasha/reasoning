#!/bin/sh
# autonomous/run.sh [DIR] -- reproduce the bounded autonomous reasoner run on a
# copy of the toy test field. No model call and no edit to coding/repo/toy or
# cicilang/cocolog repositories.
#
# DIR (default coding/workflow/runs/autonomous-demo) gets repo/, evidence/ and
# rules_wide.pl. It is made; one that is there is taken only where it is empty or
# holds an earlier run of this script, whose three parts are then made again. The
# binary is COCOLOG, else the cocolog checkout beside this repository, else the
# cocolog on PATH.
set -eu
# an exported CDPATH makes cd say its directory, which would stand in a path twice
unset CDPATH
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
PARENT=$(dirname "$ROOT")
OUT=${1:-$ROOT/coding/workflow/runs/autonomous-demo}
case "$OUT" in /*) ;; *) OUT=$PWD/$OUT ;; esac
if [ -f "${COCOLOG:-}" ] && [ -x "${COCOLOG:-}" ]; then
    :   # the caller's binary (a directory is cicilang's own COCOLOG)
elif [ -x "$PARENT/cocolog/cocolog" ]; then
    COCOLOG=$PARENT/cocolog/cocolog
elif command -v cocolog >/dev/null 2>&1; then
    COCOLOG=$(command -v cocolog)
else
    echo 'autonomous/run.sh: no cocolog binary: set COCOLOG' >&2
    exit 2
fi
COCOLOG_DIR=$(cd "$(dirname "$COCOLOG")" && pwd)
BIN=$COCOLOG_DIR/$(basename "$COCOLOG")
export COCOLOG_LIBRARY="$PARENT:$COCOLOG_DIR/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"
MARK=$OUT/.bugyguard-autonomous-run
if [ -e "$OUT" ] && [ ! -f "$MARK" ] && { [ ! -d "$OUT" ] || [ -n "$(ls -A "$OUT")" ]; }; then
    printf 'autonomous/run.sh: %s is there and holds no earlier run: nothing is written\n' "$OUT" >&2
    exit 2
fi
# In a git hook GIT_DIR names the outer repository. The copy's commits have no
# signature and run no hook, whatever the user's git configuration says.
unset $(git rev-parse --local-env-vars)
export GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=false \
    GIT_CONFIG_KEY_1=core.hooksPath GIT_CONFIG_VALUE_1=/dev/null
mkdir -p "$OUT"
: > "$MARK"
rm -rf "$OUT/repo" "$OUT/evidence" "$OUT/rules_wide.pl"
sh "$ROOT/coding/repo/toy/history.sh" "$OUT/repo" >/dev/null
# Remove the absent guard from its rule forms so the loop must re-learn it by experiment.
sed 's/\\+ \[a_rival(T)\], //g' "$ROOT/coding/repo/same_rules.pl" > "$OUT/rules_wide.pl"
if cmp -s "$ROOT/coding/repo/same_rules.pl" "$OUT/rules_wide.pl"; then
    echo 'autonomous/run.sh: same_rules.pl has no guard a_rival(T) to remove' >&2
    exit 1
fi
export TOY_COCOLOG="$BIN"
cd "$ROOT"
"$BIN" -s coding/workflow/bugyguard_autonomous.pl -- \
  --repo "$OUT/repo" --out "$OUT/evidence" --rounds 2 --jobs 4 \
  --review-secs 15 --rules-file "$OUT/rules_wide.pl"
