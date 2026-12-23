#!/bin/sh
# coding/repo/same_prove.sh -- pairs of programs, the second what a rule makes of the first: does the reference say that
#   they are one? (same_prove.pl)
#     same_prove.sh WORK LIST JOBS      LIST: N TAB A TAB B TAB DIR TAB COMPILER TAB FLAGS a line
#   N TAB same, differs (B prints something else), refused (B alone does not build), outside (another file sees
#   other names in B's object), both (it refuses A and B), accepted (it refuses A and takes B), or skip (A does not link, or not
#   end, or its behaviour is not defined)
if [ "$1" = --one ]; then
  W=$2; T=$(printf '\t')
  run() { ( cd "$1" && timeout 10 "$2" < /dev/null > "$3" 2>/dev/null; echo "exit $?" >> "$3" ) 2>/dev/null; }
  # the object, the names that another file sees in it, and the program
  build() { timeout 60 $c $fl -w -I "$d" -c "$1" -o "$2.o" > /dev/null 2>&1 < /dev/null && nm -g "$2.o" 2>/dev/null | awk '{ print $(NF - 1), $NF }' | sort > "$2.nm" && timeout 60 $c $fl -w -fuse-ld=lld "$2.o" -o "$2" -lm -lpthread > /dev/null 2>&1 < /dev/null; }
  while IFS="$T" read -r n a b d c fl; do
    v=skip
    if build "$a" "$W/a$n"; then
      run "$d" "$W/a$n" "$W/a$n.out"
      if ! tail -n 1 "$W/a$n.out" | grep -q 'exit 124'; then
        if build "$b" "$W/b$n"; then
          run "$d" "$W/b$n" "$W/b$n.out"
          if cmp -s "$W/a$n.out" "$W/b$n.out"; then if cmp -s "$W/a$n.nm" "$W/b$n.nm"; then v=same; else v=outside; fi
          # a program whose behaviour is not defined says nothing: it prints another thing optimised, or a format is not its value's
          elif timeout 60 $c $fl -w -Werror=format -O2 -fuse-ld=lld -I "$d" "$a" -o "$W/a$n" -lm -lpthread > /dev/null 2>&1 < /dev/null && { run "$d" "$W/a$n" "$W/b$n.out2"; cmp -s "$W/a$n.out" "$W/b$n.out2"; }; then v=differs; else v=skip; fi
        else v=refused; fi
      fi
    # a program that the language refuses must be refused after the rule too
    elif ! timeout 60 $c $fl -w -fsyntax-only -I "$d" "$a" > /dev/null 2>&1 < /dev/null; then
      if timeout 60 $c $fl -w -fsyntax-only -I "$d" "$b" > /dev/null 2>&1 < /dev/null; then v=accepted; else v=both; fi
    fi
    printf '%s\t%s\n' "$n" "$v"; rm -f "$W/a$n" "$W/b$n" "$W/a$n.out" "$W/b$n.out" "$W/b$n.out2" "$W/a$n.o" "$W/b$n.o" "$W/a$n.nm" "$W/b$n.nm"
  done < "$3"; exit 0
fi
mkdir -p "$1/l"; rm -f "$1"/l/l.*
awk -v d="$1/l/l." '{ print > (d int((NR - 1) / 6)) }' "$2"
ls "$1"/l/l.* 2>/dev/null | nice -n 5 xargs -P "$3" -n 1 sh "$0" --one "$1"
