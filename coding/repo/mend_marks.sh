#!/bin/sh
# coding/repo/mend_marks.sh -- stands in cocolog's place while a translator's own command runs a program of marks (mend.pl):
# the goal that the command gives to cocolog is run with each clause of the library looking at what it is given
# (pipeline.pl), and what was seen goes to $MEND_NOTES. MEND_COCOLOG is cocolog itself, MEND_HERE this directory,
# MEND_MARKS the marks, MEND_WATCH the predicates whose calls are told apart, MEND_NAMES names to follow through its calls.
# The goal itself goes to $MEND_NOTES.goal
last=; for a; do last=$a; done
case "$last" in
  *use_module*)
    printf '%s\n' "$last" > "$MEND_NOTES.goal"
    n=$#; i=0
    for a; do i=$((i + 1)); shift
      [ $i = $n ] && a="ensure_loaded('$MEND_HERE/pipeline.pl'), pl_on, pl_marks([$MEND_MARKS]), pl_watching([$MEND_WATCH]), pl_names([$MEND_NAMES]), ( catch(( $a ), E__, ( pl_note('$MEND_NOTES'), throw(E__) )) -> true ; true ), pl_note('$MEND_NOTES')"
      set -- "$@" "$a"
    done ;;
esac
exec "$MEND_COCOLOG" "$@"
