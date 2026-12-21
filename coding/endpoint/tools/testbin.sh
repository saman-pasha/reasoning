#!/bin/sh
# coding/endpoint/tools/testbin.sh -- one test binary of Cocolog's, built
# and run (2.96.0), for checks.pl, which runs several at once.
#
#   testbin.sh REPO OUT NAME
#
# test/NAME.cicili is built as test/run.pl builds it (Cicili from its own
# checkout, --release, the repository's tools/cc first on PATH), unless
# test/cocolog_NAME_test is newer than that file, each lib/ file it
# imports and the client library: then it is run as it stands. OUT/NAME.log
# holds the output; OUT/NAME.res one line, `VERDICT SECONDS HOW': green,
# red, skip or build, and built or kept. CICILI and ZIGURATIP are in the
# environment.
REPO=$1 OUT=$2 NAME=$3
SRC=$REPO/test/$NAME.cicili
BIN=$REPO/test/cocolog_${NAME}_test
LOG=$OUT/$NAME.log
T0=$(date +%s)
fin() { echo "$1 $(( $(date +%s) - T0 )) $2" > "$OUT/$NAME.res"; exit 0; }

how=kept
[ -x "$BIN" ] || how=built
if [ $how = kept ]; then
  for f in "$SRC" "$REPO/build/libcocologc.a" \
           $(sed -n 's|.*(import "\.\./\(lib/[^"]*\)".*|\1|p' "$SRC" | sed "s|^|$REPO/|"); do
    [ -e "$f" ] && [ "$f" -nt "$BIN" ] && { how=built; break; }
  done
fi
if [ $how = built ]; then
  # a build that fails leaves no old binary to be read as its result
  rm -f "$BIN"
  ( PATH="$REPO/tools/cc:$PATH"; export PATH
    cd "$CICILI" && sbcl --script cicili.lisp --release "$SRC" ) > "$LOG" 2>&1 || fin build $how
  [ -x "$BIN" ] || fin build $how
fi
( cd "$REPO" && "$BIN" ) > "$LOG" 2>&1
rc=$?
# the runner's binary_verdict/3: the exit status, then the last line (or a
# SKIP on the first)
last=$(grep -v '^$' "$LOG" | tail -1)
first=$(head -1 "$LOG")
if [ $rc -ne 0 ]; then fin red $how; fi
case "$last" in
  GREEN*) fin green $how ;;
  SKIP*) fin skip $how ;;
esac
case "$first" in SKIP*) fin skip $how ;; esac
fin red $how
