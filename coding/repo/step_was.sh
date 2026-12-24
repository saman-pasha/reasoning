#!/bin/sh
# coding/repo/step_was.sh -- what a compiler and the reference say of small programs, in words (mend_step.pl): a line a program
#   ID TAB refused TAB its first error's words;  ID TAB says TAB what it prints and its exit TAB the reference's
#   step_was.sh TREE CC CXX REF REFXX DIR LIST JOBS      LIST: ID TAB FILE TAB FLAGS a line
[ "$1" = --one ] && {
  T=$(printf '\t'); TREE=$2; H=$7/h${SLOT:-0}; mkdir -p "$H"; cd "$H" || exit 1   # a compiler may leave files where it runs
  IFS="$T" read -r id f fl < "$8"; case $f in *.c) c=$3 r=$5 ;; *) c=$4 r=$6 ;; esac; o=$8.x
  run() { timeout 10 "$1" < /dev/null 2>&1 | head -c 200 | tr '\n\t' '  '; }
  told() { timeout 10 "$1" < /dev/null > /dev/null 2>&1; e=$?; [ $e -eq 0 ] || printf ' exit %s' "$e"; }
  # a word that is another in a second run, such as what a place of memory held by chance
  twice() { a=$(run "$1")$(told "$1"); b=$(run "$1")$(told "$1"); if [ "$a" = "$b" ]; then printf '%s' "$a"; else A=$a B=$b awk 'BEGIN { n = split(ENVIRON["A"], x, " "); m = split(ENVIRON["B"], y, " "); for (i = 1; i <= n; i++) printf("%s%s", (i > 1 ? " " : ""), (x[i] == y[i] ? x[i] : "<varies>")) }'; fi; }
  # the first error, without this directory's names; one that ends with a colon goes on in the next line
  first() { sed "s|$o|file|g" "$o.log" | awk '/error: / || go { if (!go) sub(/^.*error: /, ""); else sub(/^.*note: /, " "); t = t $0; go = 1; if (t !~ /:$/) exit } END { print t }' | tr '\t' ' ' | cut -c1-200; }
  # STEP_ONE=1: one command, as a check of a test script asks, with nothing that a compiler may have kept (STEP_ASIDE). Else an object first, linked by the reference: the way each program
  # is judged
  if [ -n "$STEP_ONE" ]; then env $STEP_ASIDE HOME="$H" timeout 100 "$TREE/$c" $fl -w "$f" -o "$o" > "$o.log" 2>&1 < /dev/null; else HOME=$H timeout 100 "$TREE/$c" $fl -w -c "$f" -o "$o.o" > "$o.log" 2>&1 < /dev/null
  [ -f "$o.o" ] && { $r $fl -w "$o.o" -o "$o" -lm -lpthread > /dev/null 2>&1 || HOME=$H timeout 100 "$TREE/$c" $fl -w "$o.o" -o "$o" -lm -lpthread >> "$o.log" 2>&1 < /dev/null; }; fi
  if [ -x "$o" ]; then $r $fl -w "$f" -o "$o.r" -lm > /dev/null 2>&1; printf '%s\tsays\t%s\t%s\n' "$id" "$(twice "$o")" "$(run "$o.r")$(told "$o.r")"
  else printf '%s\trefused\t%s\n' "$id" "$(first)"; fi; rm -f "$o" "$o.o" "$o.r" "$o.log"; exit 0; }
mkdir -p "$6/w"; rm -f "$6"/w/w.*; awk -v d="$6/w/w." '{ print > (d NR) }' "$7"
ls "$6"/w/w.* 2>/dev/null | nice -n 5 xargs -P "$8" --process-slot-var=SLOT -n 1 sh "$0" --one "$1" "$2" "$3" "$4" "$5" "$6"
