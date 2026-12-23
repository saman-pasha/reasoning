#!/bin/sh
# coding/repo/review_batch.sh -- many programs at once, fast (review.pl): ID invalid|ok|suspect, or ID refused MESSAGE, a line.
#   With REVIEW_REFUSED=1 the judged compiler has those too that the reference refuses: ID taken where it builds one, ID told
#   where it refuses it with an error in the reference's own words, ID invalid where it does for another reason
#   review_batch.sh DIR EXT REF NEW FLAGS -- ID...     (SLOT from xargs)
# The compiler that is judged takes them all in one call (a start of 0.3 s, then 0.025 s a program, in cicilang's); what is
# not right here is `suspect', and review_one.sh judges it alone.
D=$1; X=$2; REF=$3; NEW=$4; shift 4; FL=; while [ "$1" != -- ]; do FL="$FL $1"; shift; done; shift
cd "$D" || exit 1
H=$D/home${SLOT:-0}/new; mkdir -p "$H"; ok= no=
# a link: with C's library alone where that is enough (it is two times as fast), then the reference's own, then the judged
# compiler's, whose C++ library is another one (cicilang's is libc++). Not by lld: it runs no .ctors, which cicilang's
# objects have for what is made at the start
lk() { timeout 30 "${REF%++}" "$1" -o "$2" > /dev/null 2>&1 || timeout 30 $REF "$1" -o "$2" > /dev/null 2>&1 || { [ "$3" = new ] && HOME=$H timeout 30 $NEW "$1" -o "$2" > /dev/null 2>&1; }; }
for i; do
  # a value that its conversion in a format is not for has no answer of its own: no program (-Werror=format)
  if timeout 30 $REF $FL -Wno-everything -Werror=format -O0 -ftrivial-auto-var-init=pattern -c "$i.$X" -o "$i.ro" > /dev/null 2>&1 && lk "$i.ro" "$i.r" ref; then
    timeout 1 "./$i.r" < /dev/null > "$i.want" 2>&1; r=$?; echo "exit $r" >> "$i.want"
    if [ $r -lt 124 ]; then ok="$ok $i"; else echo "$i invalid"; rm -f "$i.want"; fi
  elif [ "${REVIEW_REFUSED:-0}" = 1 ] && ! timeout 30 $REF $FL -w -fsyntax-only "$i.$X" > /dev/null 2>&1; then no="$no $i"
  else echo "$i invalid"; fi; rm -f "$i.r" "$i.ro"; done
[ -n "$ok$no" ] || exit 0
fs=; for i in $ok $no; do fs="$fs $i.$X"; done
L=$H/../log${SLOT:-0}; HOME=$H timeout 90 $NEW $FL -w -c $fs > "$L" 2>&1
errs() { sed -n 's/^.*error: //p' | tr -d '\r' | sort -u; }
for i in $no; do
  if [ -f "$i.o" ]; then echo "$i taken"; else
    $REF $FL -w -fsyntax-only "$i.$X" 2>&1 | errs > "$i.e1"; grep -a "^$i\.$X:" "$L" | errs > "$i.e2"
    if [ -n "$(comm -12 "$i.e1" "$i.e2")" ]; then echo "$i told"; else echo "$i invalid"; fi; rm -f "$i.e1" "$i.e2"; fi; rm -f "$i.o"; done
for i in $ok; do
  v=suspect
  if [ -f "$i.o" ] && lk "$i.o" "$i.b" new; then
    timeout 2 "./$i.b" < /dev/null > "$i.got" 2>&1; echo "exit $?" >> "$i.got"
    # the judged compiler's own link has the last word: it is what its user runs
    cmp -s "$i.want" "$i.got" || { HOME=$H timeout 30 $NEW "$i.o" -o "$i.b" > /dev/null 2>&1 && timeout 2 "./$i.b" < /dev/null > "$i.got" 2>&1; echo "exit $?" >> "$i.got"; }
    cmp -s "$i.want" "$i.got" && { v=ok; rm -f "$i.want"; }; fi
  [ -f "$i.o" ] || { m=$(grep -a "^$i\.$X:.*error: " "$L" | head -n 1 | sed 's/.*error: //' | tr -d '\r' | cut -c1-200); [ -z "$m" ] || v="refused $m"; }
  rm -f "$i.o" "$i.b" "$i.got"; echo "$i $v"; done
