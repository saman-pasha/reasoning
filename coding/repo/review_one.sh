#!/bin/sh
# coding/repo/review_one.sh -- one program judged (review.pl): ID CLASS OLD on standard output, the texts beside it.
#   review_one.sh DIR ID EXT REF NEW OLD FLAGS      (OLD - where there is none; SLOT from xargs)
# CLASS  invalid (the reference refuses it, or its program crashes or never ends), unsure (its output is no fact of the
#        program: another at -O2, or a sanitizer stops it), ok, wrong, crash, refused, hang
D=$1; I=$2; X=$3; REF=$4; NEW=$5; OLD=$6; shift 6
cd "$D" || exit 1
f=$I.$X; H=$D/home${SLOT:-0}; mkdir -p "$H/new" "$H/old" "$H/tmp"
ex() { timeout 5 "$1" < /dev/null 2>&1 | head -c 4000; }
say() { echo "$I $1 ${2:--}"; rm -f "$I.r" "$I.n" "$I.o" "$I.s"; exit 0; }
timeout 30 $REF "$@" -Werror=format -O0 -ftrivial-auto-var-init=pattern "$f" -o "$I.r" > "$I.rlog" 2>&1 || { rm -f "$I.rlog"; say invalid; }
rm -f "$I.rlog"
( ulimit -f 40000; exec timeout 5 "./$I.r" < /dev/null > "$I.want" 2>&1 ); r=$?; echo "exit $r" >> "$I.want"
[ $r -lt 124 ] || say invalid
judge() { # COMPILER HOME OUT
  HOME=$2 TMPDIR=$H/tmp timeout 60 $1 "$F" -o "$I.$3" > "$I.$3log" 2>&1; c=$?
  if [ $c = 124 ]; then echo hang; elif [ $c != 0 ] || [ ! -x "$I.$3" ]; then echo refused
  else ( ulimit -f 40000; exec timeout 5 "./$I.$3" < /dev/null > "$I.$3got" 2>&1 ); e=$?; echo "exit $e" >> "$I.$3got"
    if cmp -s "$I.want" "$I.$3got"; then echo ok; elif [ $e -ge 124 ]; then echo crash; else echo wrong; fi; fi; }
F=$f; [ $# = 0 ] || F="$f"
n=$(judge "$NEW $*" "$H/new" n)
[ "$n" != ok ] || { rm -f "$I.want" "$I".n*; say ok; }
# is the expected output a fact of the program?
timeout 30 $REF "$@" -w -O2 -ftrivial-auto-var-init=zero "$f" -o "$I.s" > /dev/null 2>&1 && { timeout 5 "./$I.s" < /dev/null > "$I.w2" 2>&1; echo "exit $?" >> "$I.w2"; }
cmp -s "$I.want" "$I.w2" || say unsure
timeout 60 $REF "$@" -w -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all "$f" -o "$I.s" > /dev/null 2>&1 && { ASAN_OPTIONS=detect_leaks=0 timeout 10 "./$I.s" < /dev/null > "$I.w2" 2>&1; echo "exit $?" >> "$I.w2"; }
cmp -s "$I.want" "$I.w2" || say unsure
rm -f "$I.w2"
o=-; [ "$OLD" = - ] || o=$(judge "$OLD $*" "$H/old" o)
say "$n" "$o"
