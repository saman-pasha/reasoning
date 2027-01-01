#!/bin/sh
# coding/endpoint/tools/pick.sh -- the loop selects its own task from a repository's list of open work, with no model (coding/repo/pick.pl):
#
#   cd CHECKOUT && sh .../coding/endpoint/tools/pick.sh [--work DIR] [--jobs N] [--do [--rounds N] [--gate SCRIPT]... [--no-gates] [--review S] [--no-commit]]
#
# The checkout is a translator of C or C++ that is written in Prolog (mend.sh). Its lists are the sections of its Markdown files whose
# heading speaks of open work; the pieces of code in their items are made programs, and clang and the checkout's own compiler
# say which are open. For each of these the loop's rules are tried, and rules made wider by the reference's word: the task is all that
# one change makes right. Of each program that is left it says why. The task's programs are written to DIR/task_* (DIR/1/task_*).
# --do goes on: the repair (mend.sh) and the step of the repository (step.sh, whose options these are), in DIR/1. With --rounds N
# the loop then reads the list that its step has left and selects the next task, in DIR/2, N times at most, until there is none
# that it can do. Nothing is pushed.
# Exit: 0 there is a task, and with --do its first step is made; 1 there is none, or it is not made; 2 it cannot run.
#   COCOLOG_BIN    cocolog's binary (the checkout beside this one)       LLVM    clang's prefix (clang on the path)
unset CDPATH
R=$(cd "$(dirname "$0")/../../.." && pwd); W=; J=4; D=say; N=1; C=yes; G=; V=120; HERE=$(pwd)
while [ $# -gt 0 ]; do case $1 in
  (--work) W=$2; shift 2 ;;
  (--jobs) J=$2; shift 2 ;;
  (--do) D=do; shift ;;
  (--rounds) N=$2; shift 2 ;;
  (--gate) G=$G${G:+,}$2; shift 2 ;;
  (--no-gates) G=none; shift ;;
  (--review) V=$2; shift 2 ;;
  (--no-commit) C=no; shift ;;
  (*) echo "pick.sh: no option $1" >&2; exit 2 ;; esac; done
B=${COCOLOG_BIN:-$(dirname "$R")/cocolog/cocolog}; command -v "$B" > /dev/null 2>&1 || { echo "pick.sh: no cocolog ($B): set COCOLOG_BIN" >&2; exit 2; }
command -v "${LLVM:+$LLVM/bin/}clang++" > /dev/null 2>&1 || { echo "pick.sh: no clang++: set LLVM" >&2; exit 2; }
[ -n "$W" ] || W=$(mktemp -d "${TMPDIR:-/tmp}/pick.XXXXXX"); mkdir -p "$W" || exit 2; W=$(cd "$W" && pwd)
[ -z "$(ls -A "$W")" ] || { echo "pick.sh: $W is not empty: give an empty directory" >&2; exit 2; }
case "$HERE$W" in (*[[:space:]]*) echo "pick.sh: the paths of the checkout and of the work directory may have no blank in them" >&2; exit 2 ;; esac
P=$(dirname "$R"); COCOLOG_LIBRARY="$P:$P/cocolog/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"; export COCOLOG_LIBRARY
cd "$R" || exit 2; if [ $D = say ]; then exec "$B" -s coding/repo/pick_main.pl -- "$HERE" "$W" "$J" say; fi
exec "$B" -s coding/repo/pick_main.pl -- "$HERE" "$W" "$J" do "$N" "$C" "${G:-usual}" "$V"
