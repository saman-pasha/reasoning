#!/bin/sh
# coding/repo/review_batch.sh -- many programs at once, fast (review.pl): ID invalid|ok|suspect, or ID refused MESSAGE, a line.
#   review_batch.sh DIR EXT REF NEW FLAGS -- ID...     (SLOT from xargs)
# The compiler that is judged takes them all in one call (a start of 0.3 s, then 0.025 s a program, in cicilang's); what is
# not right here is `suspect', and review_one.sh judges it alone.
D=$1; X=$2; REF=$3; NEW=$4; shift 4; FL=; while [ "$1" != -- ]; do FL="$FL $1"; shift; done; shift
cd "$D" || exit 1
H=$D/home${SLOT:-0}/new; mkdir -p "$H"; ok=
for i; do
  if timeout 30 $REF $FL -w -O0 -ftrivial-auto-var-init=pattern "$i.$X" -o "$i.r" > /dev/null 2>&1; then
    timeout 5 "./$i.r" < /dev/null > "$i.want" 2>&1; r=$?; echo "exit $r" >> "$i.want"
    if [ $r -lt 124 ]; then ok="$ok $i"; else echo "$i invalid"; rm -f "$i.want"; fi
  else echo "$i invalid"; fi; rm -f "$i.r"; done
[ -n "$ok" ] || exit 0
fs=; for i in $ok; do fs="$fs $i.$X"; done
L=$H/../log${SLOT:-0}; HOME=$H timeout 90 $NEW $FL -w -c $fs > "$L" 2>&1
for i in $ok; do
  v=suspect
  if [ -f "$i.o" ] && timeout 30 $REF "$i.o" -o "$i.b" > /dev/null 2>&1; then
    timeout 5 "./$i.b" < /dev/null > "$i.got" 2>&1; echo "exit $?" >> "$i.got"
    cmp -s "$i.want" "$i.got" && { v=ok; rm -f "$i.want"; }; fi
  [ -f "$i.o" ] || { m=$(grep -a "^$i\.$X:.*error: " "$L" | head -n 1 | sed 's/.*error: //' | tr -d '\r' | cut -c1-200); [ -z "$m" ] || v="refused $m"; }
  rm -f "$i.o" "$i.b" "$i.got"; echo "$i $v"; done
