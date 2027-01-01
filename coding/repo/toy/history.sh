#!/bin/sh
# coding/repo/toy/history.sh DIR -- the small translator as a repository with three steps behind it, each finished as the last (the
# test of step.pl and mend_step.pl): a version and a counter that go up, a row, an entry, a rule, what it leaves, its programs and
# the test script's lines about them
unset CDPATH
R=$(cd "$(dirname "$0")" && pwd); D=$1; mkdir -p "$D" && cd "$D" || exit 1
git init -q . && git config user.name toy && git config user.email toy@example.org
cp -r "$R/bin" "$R/library" "$R/module" "$R/test" . && printf '*.toy.*\n' > .gitignore
cat > CLAUDE.md <<'X'
# the small translator

At 1.0.0 the tool is 1.0.0 (`tool_version/1`)
and its store 3 (`store_version/1`).

Prove with `sh test/run.sh`, `sh test/quick.sh` and `sh test/old.sh`;
the suite, `sh test/all.sh`, is the owner's.
X
printf 'tool_version(%s).\n' "'1.0.0'" > library/tool.pl
printf 'store_version(3).   %% 3 (1.0.0): the words are kept with their lines, so what an older store has is no word of it\n' > library/store.pl
printf '#!/bin/sh\n[ -z "$TOY_USER" ] || echo later > "$TOY_USER"\necho GREEN\n' > test/quick.sh; printf '#!/bin/sh\necho RED\nexit 1\n' > test/old.sh
printf '#!/bin/sh\nfor g in 1; do\nsh test/run.sh; sh test/quick.sh; sh test/old.sh\ndone; echo GREEN; touch ran\n' > test/all.sh
cat > HISTORY.md <<'X'
# the steps

| version | what | proof |
|---|---|---|
| 1.0.0 | the first step | one check; THE SUITE DID NOT RUN YET |

## 1.0.0 — the first step

It takes a file's words whole. THE SUITE DID NOT RUN YET: the owner runs it.
X
cat > RULES.md <<'X'
# the rules

## The words

- A word has its line. (1.0.0)

## The reader

- A file's words are one unit (`toy_unit/2`), a header's before the
  file's own. (1.0.0)

## Not done

- WHAT 1.0.0 LEAVES: `namespace n { int t = 3; } int main() { int t = 1; return n::t - 3; }`
  ends with 254, `typedef struct { int a; } * P;` is refused, and a
  macro is not looked into. (1.0.0)
X
cat > test/run.sh <<'X'
#!/bin/sh
# the checks: each group's files by the translator and by clang
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd); D=$(mktemp -d "${TMPDIR:-/tmp}/toy.XXXXXX"); trap 'rm -rf "$D"' EXIT; failures=0; N=$ROOT/bin/cicilang
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; echo "     got  $2"; echo "     want $3"; failures=$((failures + 1)); fi; }
# 1.0.0: its files
g0_r() { c=$1; shift; for f in "$@"; do rm -f "$D/o.o" "$D/x"; (cd "$HERE/g0" && "$c++" -c $f -o "$D/o.o" 2>&1 | cut -d: -f3-); [ -f "$D/o.o" ] && clang++ "$D/o.o" -o "$D/x" 2>/dev/null; [ -x "$D/x" ] && { "$D/x"; echo "[$f] $?"; }; done; }
check "C++: a file with an object (1.0.0; toy_unit/2)" "$(g0_r "$N" p1.cpp)" "$(g0_r clang p1.cpp)"
if [ $failures -eq 0 ]; then echo "GREEN: run"; else echo "RED: $failures"; exit 1; fi
X
mkdir test/g0; printf 'int t = 3;\nint main() { return t; }\n' > test/g0/p1.cpp
end() { printf '\nWritten-By: the small hand <toy@example.org>\nPlace: here\n'; }
{ printf '1.0.0: the first step\n\nIt takes a file whole.\n'; end; } > .git/m; git add -A && git commit -q -F .git/m
step() {   # step N WHAT CODE: the N-th
  p=$(($1 - 1)); s=$(($1 + 3)); o=$(($1 + 2))
  sed -i "s/1\\.0\\.$p/1.0.$1/g; s/store $o /store $s /" CLAUDE.md; sed -i "s/1\\.0\\.$p/1.0.$1/" library/tool.pl
  sed -i "s/^store_version($o)\\.   % /store_version($s).   % $s (1.0.$1): $2, so a kept unit is other. /" library/store.pl
  sed -i "/^| 1\\.0\\.$p |/a | 1.0.$1 | $2 | one check, GREEN; THE SUITE DID NOT RUN YET |" HISTORY.md
  printf '\n## 1.0.%s — %s\n\nWhat was refused is taken, `%s` among it. THE SUITE DID NOT RUN\nYET: the owner runs it.\n' "$1" "$2" "$3" >> HISTORY.md
  l=$(grep -n '^## Not done' RULES.md | cut -d: -f1); head -n $((l - 2)) RULES.md > .git/r; printf -- '- THE STEP %s: %s\n  is taken as it stands, and the words after it keep their lines. (1.0.%s)\n\n' "$1" "$2" "$1" >> .git/r; tail -n +"$l" RULES.md >> .git/r
  printf -- '- WHAT 1.0.%s LEAVES: `typedef struct { int a; } T;` in a file is refused, and\n  a `#define` is no word. (1.0.%s)\n' "$1" "$1" >> .git/r; cat .git/r > RULES.md
  mkdir "test/g$1"; printf '%s\nint main() { return 0; }\n' "$3" > "test/g$1/q1.cpp"; printf '%s\nint main() { return 1; }\n' "$3" > "test/g$1/q2.cpp"
  sed -n '/^g0_r/p' test/run.sh | sed "s/g0/g$1/g" > .git/h; { echo "# 1.0.$1: its files"; cat .git/h; echo "check \"C++: $2 (1.0.$1; toy_unit/2)\" \"\$(g$1_r \"\$N\" q1.cpp q2.cpp)\" \"\$(g$1_r clang q1.cpp q2.cpp)\""; } > .git/c
  l=$(grep -n '^check "' test/run.sh | tail -n 1 | cut -d: -f1); sed -i "${l}r .git/c" test/run.sh
  { printf '1.0.%s: %s\n\nOne check, GREEN.\n' "$1" "$2"; end; } > .git/m; git add -A && git commit -q -F .git/m; }
step 1 'a struct with a name' 'struct A { int a; } a;'
step 2 'an enumeration with a name' 'enum E { e = 1 };'
rm -f .git/m .git/r .git/h .git/c; git log --oneline | wc -l
