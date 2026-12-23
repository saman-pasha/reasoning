#!/bin/sh
# coding/repo/mend_out.sh -- what a compiler tells of its names beside a program's result (mend.pl): each file is compiled
#   with debug information, and a line for each of its NAMES that the object holds: ID TAB NAME; ID TAB none without an object
#   mend_out.sh TREE CC CXX DIR LIST JOBS     LIST: ID TAB FILE TAB NAME,NAME... TAB FLAGS a line
[ "$1" = --one ] && {
  T=$(printf '\t'); TREE=$2; H=$5/h${SLOT:-0}; mkdir -p "$H"; cd "$H" || exit 1   # a compiler may leave files where it runs
  IFS="$T" read -r id f ns fl < "$6"; case $f in *.c) c=$3 ;; *) c=$4 ;; esac; o=$6.o
  if HOME=$H timeout 100 "$TREE/$c" $fl -w -g -c "$f" -o "$o" > /dev/null 2>&1 < /dev/null && [ -f "$o" ]; then
    for n in $(echo "$ns" | tr , ' '); do if grep -a -q -F -- "$n" "$o"; then printf '%s\t%s\n' "$id" "$n"; fi; done
  else printf '%s\tnone\n' "$id"; fi; rm -f "$o"; exit 0; }
mkdir -p "$4/n"; rm -f "$4"/n/n.*; awk -v d="$4/n/n." '{ print > (d NR) }' "$5"
ls "$4"/n/n.* 2>/dev/null | nice -n 5 xargs -P "$6" --process-slot-var=SLOT -n 1 sh "$0" --one "$1" "$2" "$3" "$4"
