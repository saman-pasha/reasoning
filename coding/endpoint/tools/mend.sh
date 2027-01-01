#!/bin/sh
# coding/endpoint/tools/mend.sh -- the loop mends a translator of C and C++ by itself, with no model (coding/repo/mend.pl):
#
#   cd CHECKOUT && sh .../coding/endpoint/tools/mend.sh [--work DIR] [--jobs N] [--rules A,B] [--seek S] [--seed N] [FILE...]
#
# FILE is a C or C++ program that the checkout's compiler gets wrong or refuses and clang takes; `// FLAGS: ...' in its
# first line gives flags. With no FILE the loop looks for such programs beside the checkout's own for S seconds (60; another
# seed N, others). The checkout is not changed: DIR/mend.patch is the change (cd CHECKOUT && patch -p1 < DIR/mend.patch),
# DIR/tree the changed copy, built and tested, DIR/found the other faults that the rules uncovered. Exit: 0 some program is mended, 1 none is, 2 it cannot run.
#   COCOLOG_BIN    cocolog's binary (the checkout beside this one)       LLVM    clang's prefix (clang on the path)
#   MEND_CACHE     a directory: what the unchanged compiler makes of its own programs is kept there by its commit
# The check of a change is the repository's own programs, forms beside the faults, these with a word taken out, and the test
# script that its last steps have their checks in, once in full
unset CDPATH
R=$(cd "$(dirname "$0")/../../.." && pwd); W=; J=2; RULES=; HERE=$(pwd)
while [ $# -gt 0 ]; do case $1 in
  (--work) W=$2; shift 2 ;;
  (--jobs) J=$2; shift 2 ;;
  (--rules) RULES=$2; shift 2 ;;
  (--seek) MEND_SEEK=$2; export MEND_SEEK; shift 2 ;;
  (--seed) MEND_SEED=$2; export MEND_SEED; shift 2 ;;
  (--*) echo "mend.sh: no option $1" >&2; exit 2 ;;
  (*) break ;; esac; done
B=${COCOLOG_BIN:-$(dirname "$R")/cocolog/cocolog}; command -v "$B" > /dev/null 2>&1 || { echo "mend.sh: no cocolog ($B): set COCOLOG_BIN" >&2; exit 2; }
command -v "${LLVM:+$LLVM/bin/}clang++" > /dev/null 2>&1 || { echo "mend.sh: no clang++: set LLVM" >&2; exit 2; }
[ -n "$W" ] || W=$(mktemp -d "${TMPDIR:-/tmp}/mend.XXXXXX"); mkdir -p "$W" || exit 2; W=$(cd "$W" && pwd)
[ -e "$W/base" ] && { echo "mend.sh: $W holds a run already: give an empty directory" >&2; exit 2; }
n=$#; for f; do shift; case $f in (/*) ;; (*) f=$HERE/$f ;; esac; [ -f "$f" ] || { echo "mend.sh: no file $f" >&2; exit 2; }; set -- "$@" "$f"; done
P=$(dirname "$R"); COCOLOG_LIBRARY="$P:$P/cocolog/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}" MEND_RULES=$RULES; export COCOLOG_LIBRARY MEND_RULES
cd "$R" && exec "$B" -s coding/repo/mend_main.pl -- "$HERE" "$W" "$J" "$@"
