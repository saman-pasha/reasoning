#!/bin/sh
# coding/repo/same_prove.sh -- pairs of programs, the second what a rule makes of the first: does the reference say that
#   they are one? (same_prove.pl)
#     same_prove.sh WORK LIST JOBS      LIST: N TAB A TAB B TAB DIR TAB COMPILER TAB FLAGS a line
#   N TAB same, differs (B prints something else), refused (B alone does not build), or skip (A does not
#   build, or not end, or its behaviour is not defined)
if [ "$1" = --one ]; then
  W=$2; T=$(printf '\t')
  run() { ( cd "$1" && timeout 10 "$2" < /dev/null > "$3" 2>/dev/null; echo "exit $?" >> "$3" ) 2>/dev/null; }
  while IFS="$T" read -r n a b d c fl; do
    v=skip
    if timeout 60 $c $fl -w -fuse-ld=lld -I "$d" "$a" -o "$W/a$n" -lm -lpthread > /dev/null 2>&1 < /dev/null; then
      run "$d" "$W/a$n" "$W/a$n.out"
      if ! tail -n 1 "$W/a$n.out" | grep -q 'exit 124'; then
        if timeout 60 $c $fl -w -fuse-ld=lld -I "$d" "$b" -o "$W/b$n" -lm -lpthread > /dev/null 2>&1 < /dev/null; then
          run "$d" "$W/b$n" "$W/b$n.out"
          if cmp -s "$W/a$n.out" "$W/b$n.out"; then v=same
          # a program whose behaviour is not defined says nothing: it prints another thing optimised, or a format is not its value's
          elif timeout 60 $c $fl -w -Werror=format -O2 -fuse-ld=lld -I "$d" "$a" -o "$W/a$n" -lm -lpthread > /dev/null 2>&1 < /dev/null && { run "$d" "$W/a$n" "$W/b$n.out2"; cmp -s "$W/a$n.out" "$W/b$n.out2"; }; then v=differs; else v=skip; fi
        else v=refused; fi
      fi
    fi
    printf '%s\t%s\n' "$n" "$v"; rm -f "$W/a$n" "$W/b$n" "$W/a$n.out" "$W/b$n.out" "$W/b$n.out2"
  done < "$3"; exit 0
fi
mkdir -p "$1/l"; rm -f "$1"/l/l.*
awk -v d="$1/l/l." '{ print > (d int((NR - 1) / 6)) }' "$2"
ls "$1"/l/l.* 2>/dev/null | nice -n 5 xargs -P "$3" -n 1 sh "$0" --one "$1"
