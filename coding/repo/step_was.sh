#!/bin/sh
# coding/repo/step_was.sh -- what a compiler and the reference say of small programs, in words (mend_step.pl): a line a program
#   ID TAB refused TAB its first error's words;  ID TAB says TAB what it prints and its exit TAB the reference's
#   step_was.sh TREE CC CXX REF REFXX DIR LIST JOBS      LIST: ID TAB FILE TAB FLAGS a line
[ "$1" = --one ] && {
  T=$(printf '\t'); TREE=$2; H=$7/h${SLOT:-0}; mkdir -p "$H"; cd "$H" || exit 1   # a compiler may leave files where it runs
  IFS="$T" read -r id f fl < "$8"; case $f in *.c) c=$3 r=$5 ;; *) c=$4 r=$6 ;; esac; o=$8.x
  run() { timeout 10 "$1" < /dev/null 2>&1 | head -c 200 | tr '\n\t' '  '; }
  told() { timeout 10 "$1" < /dev/null > /dev/null 2>&1; e=$?; [ $e -eq 0 ] || printf 'exit %s' "$e"; }
  # an object first, linked by the reference: the way each program is judged
  HOME=$H timeout 100 "$TREE/$c" $fl -w -c "$f" -o "$o.o" > "$o.log" 2>&1 < /dev/null
  [ -f "$o.o" ] && { $r $fl -w "$o.o" -o "$o" -lm -lpthread > /dev/null 2>&1 || HOME=$H timeout 100 "$TREE/$c" $fl -w "$o.o" -o "$o" -lm -lpthread >> "$o.log" 2>&1 < /dev/null; }
  if [ -x "$o" ]; then $r $fl -w "$f" -o "$o.r" -lm > /dev/null 2>&1; printf '%s\tsays\t%s\t%s\n' "$id" "$(run "$o")$(told "$o")" "$(run "$o.r")$(told "$o.r")"
  else printf '%s\trefused\t%s\n' "$id" "$(grep -a -m 1 'error: ' "$o.log" | sed 's/^.*error: //' | tr '\t' ' ' | cut -c1-200)"; fi; rm -f "$o" "$o.o" "$o.r" "$o.log"; exit 0; }
mkdir -p "$6/w"; rm -f "$6"/w/w.*; awk -v d="$6/w/w." '{ print > (d NR) }' "$7"
ls "$6"/w/w.* 2>/dev/null | nice -n 5 xargs -P "$8" --process-slot-var=SLOT -n 1 sh "$0" --one "$1" "$2" "$3" "$4" "$5" "$6"
