#!/bin/sh
# Reproduce the bounded autonomous reasoner run on a copy of the toy test field.
# No model call and no edit to coding/repo/toy or cicilang/cocolog repositories.
set -eu
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
OUT=${1:-/root/work/goals-amd/autonomous-demo}
BIN=${COCOLOG:-/root/work/cocolog/cocolog}
export COCOLOG_LIBRARY="/root/work:/root/work/cocolog/library"
rm -rf "$OUT"
mkdir -p "$OUT"
sh "$ROOT/coding/repo/toy/history.sh" "$OUT/repo" >/dev/null
# Remove the absent guard from five rule forms so the loop must re-learn it by experiment.
perl -0777 -pe 's/\\\+ \[a_rival\(T\)\], //g' \
  "$ROOT/coding/repo/same_rules.pl" > "$OUT/rules_wide.pl"
export TOY_COCOLOG="$BIN"
cd "$ROOT"
"$BIN" -s coding/workflow/bugyguard_autonomous.pl -- \
  --repo "$OUT/repo" --out "$OUT/evidence" --rounds 1 --jobs 4 \
  --review-secs 15 --rules-file "$OUT/rules_wide.pl"
