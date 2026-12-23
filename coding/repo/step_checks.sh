#!/bin/bash
# coding/repo/step_checks.sh -- some of a test script's checks (step.pl, step_run/6). A check is a command by itself whose first
#   word is CHECK, and bash skips it before its words run (extdebug); all else of the script runs as it stands
#   step_checks.sh TREE SCRIPT CHECK I N          the I-th of N parts of the checks, one after the other as they stand; the
#                                                 four before a part run too, as a check may need what the ones before it made,
#                                                 and the line `== here' stands where the part itself begins
#   step_checks.sh TREE SCRIPT CHECK I N WORD     the I-th, the I+N-th ... of those whose words hold WORD; of the lines from the
#                                                 first check to the last, only these and what defines a function
# The copy that runs stands beside the script for as long, since a script finds its files by its own place
T=$1; S=$2; export STEP_CHECK=$3 STEP_I=$4 STEP_N=$5 STEP_WORD=$6; C=${S%.sh}_step$$_$4.sh
cd "$T" || exit 2; trap 'rm -f "$T/$C"' EXIT
a=$(grep -n -m 1 "^$3 " "$S" | cut -d: -f1); z=$(grep -n "^$3 " "$S" | tail -n 1 | cut -d: -f1); [ -n "$a" ] || exit 2
all=$(grep -c "^ *$3 " "$S"); export STEP_FROM=$((($4 - 1) * all / $5 + 1)) STEP_TO=$(($4 * all / $5))
{ head -n $((a - 1)) "$S"; cat <<'X'
_step_k=0
_step_only() {
  [ "${FUNCNAME[1]:-main}" = main ] && [ "${BASH_SUBSHELL:-0}" -eq 0 ] || return 0
  case $BASH_COMMAND in "$STEP_CHECK "*) ;; *) [ -z "$STEP_WORD" ] || [ "${BASH_LINENO[0]}" -lt "$STEP_A" ] || [ "${BASH_LINENO[0]}" -gt "$STEP_Z" ]; return ;; esac
  if [ -n "$STEP_WORD" ]; then case $BASH_COMMAND in *"$STEP_WORD"*) ;; *) return 1 ;; esac; _step_k=$((_step_k + 1)); [ $(((_step_k - 1) % STEP_N + 1)) -eq "$STEP_I" ]; return; fi
  _step_k=$((_step_k + 1)); [ $_step_k -ne "$STEP_FROM" ] || echo "== here"
  [ $_step_k -ge $((STEP_FROM - 4)) ] && { [ $_step_k -le "$STEP_TO" ] || [ "$STEP_I" -eq "$STEP_N" ]; }
}
shopt -s extdebug; trap _step_only DEBUG
X
tail -n +"$a" "$S"; } > "$C" || exit 2
h=$(grep -n -m 1 '^trap _step_only DEBUG\|trap _step_only DEBUG$' "$C" | cut -d: -f1); export STEP_A=$((a + h - a + 1)) STEP_Z=$((z + h - a + 1))
bash "$C" < /dev/null
