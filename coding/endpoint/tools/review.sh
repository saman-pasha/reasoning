#!/bin/sh
# coding/endpoint/tools/review.sh -- the review (coding/repo/review.pl) from a shell, in the checkout it judges:
#   review.sh [BASE] [--seconds S] [--jobs J] [--text FILE] [--seed N] [--most N] [--no-gates]
# BASE is the commit the work began at (HEAD). Exit 0 with no finding and no RED gate, 1 with one, 2 where it could not run.
unset CDPATH
D=$(cd "$(dirname "$0")/../../.." && pwd); R=$(pwd); P=$(dirname "$D")
BIN=${COCOLOG_BIN:-$P/cocolog/cocolog}   # COCOLOG is a variable of the repository's own (cicilang's)
COCOLOG_LIBRARY="$P:$P/cocolog/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"; export COCOLOG_LIBRARY
cd "$D" && exec "$BIN" -s coding/repo/review_main.pl -- "$R" "$@"
