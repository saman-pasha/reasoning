#!/bin/sh
# coding/endpoint/tools/step.sh -- a repair of mend.sh's made a step of its repository, with no model (coding/repo/mend_step.pl):
#
#   cd CHECKOUT && sh .../coding/endpoint/tools/step.sh --work DIR [--jobs N] [--gate SCRIPT]... [--no-gates] [--review S] [--no-commit]
#
# DIR is the --work directory of a run of mend.sh over this checkout, nothing changed since. The form of a step is read from
# the last five commits. In a clone, DIR/step: the mended programs in the tests with a check a rule, each rule shown to be
# needed, the versions, the entry, the row, the rules and what is left; the loop's own review of the change (review.pl: S
# seconds of programs beside it, 120; 0 for none); the gates (those that the last step's own words name, or else each that
# the instructions name and that ends in four minutes, the changed test script whole, and each --gate; no chain of them);
# one commit. Then the checkout is moved on to that commit, unless --no-commit. Nothing is pushed.
# Exit: 0 the step is made, 1 it is not, and DIR/step says how far it came, 2 it cannot run.
unset CDPATH
R=$(cd "$(dirname "$0")/../../.." && pwd); W=; J=4; C=yes; G=; V=120; HERE=$(pwd)
while [ $# -gt 0 ]; do case $1 in
  (--work) W=$2; shift 2 ;;
  (--jobs) J=$2; shift 2 ;;
  (--gate) G=$G${G:+,}$2; shift 2 ;;
  (--no-gates) G=none; shift ;;
  (--review) V=$2; shift 2 ;;
  (--no-commit) C=no; shift ;;
  (*) echo "step.sh: no option $1" >&2; exit 2 ;; esac; done
B=${COCOLOG_BIN:-$(dirname "$R")/cocolog/cocolog}; command -v "$B" > /dev/null 2>&1 || { echo "step.sh: no cocolog ($B): set COCOLOG_BIN" >&2; exit 2; }
W=$(cd "$W" 2>/dev/null && pwd); [ -f "$W/mended.pl" ] || { echo "step.sh: --work DIR: a directory of mend.sh's" >&2; exit 2; }
P=$(dirname "$R"); COCOLOG_LIBRARY="$P:$P/cocolog/library${COCOLOG_LIBRARY:+:$COCOLOG_LIBRARY}"; export COCOLOG_LIBRARY
cd "$R" && exec "$B" -s coding/repo/mend_step_main.pl -- "$HERE" "$W" "$J" "$C" "${G:-usual}" "$V"
