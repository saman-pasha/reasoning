#!/bin/bash
# repo.sh CHECKOUT OUT -- the repository's own checks over an arm's result, the same for each: a
# rebuild from its sources, the version, the lint case, the card, the index, the arm's own test
# case and lesson, the green threads' case, and the files the change touches. The parts that do
# not depend on each other run at the same time (two at most, the async case alone).
R=$(cd "$1" && pwd); O=$2; mkdir -p $O; cd $R
export CICILI=${CICILI:-/home/user/cicili} ZIGURATIP=${ZIGURATIP:-/home/user/ZiguratIP}; export CL_SOURCE_REGISTRY=$CICILI/: COCOLOG_LIBRARY=$R/library
say() { echo "$*" | tee -a $O/repo.txt; }; : > $O/repo.txt
b=$(git show HEAD:cocolog.cicili | grep -A3 'coco_version_text' | grep -o '"[0-9.]*"' | head -1); n=$(grep -A3 'coco_version_text' cocolog.cicili | grep -o '"[0-9.]*"' | head -1)
say "version: $b -> $n; the binary says $(./cocolog --version)"
say "files: $(git status --short | awk '{print $1":"$2}' | tr '\n' ' ')"
say "diff: $(git add -N . ; git diff --shortstat; git reset -q)"
part() { local n=$1; shift; local s=$(date +%s); timeout 900 "$@" > $O/$n.out 2>&1; echo "$n: exit $?, $(( $(date +%s) - s )) s, $(grep -a -v '^$' $O/$n.out | tail -1 | cut -c1-160)" >> $O/parts.txt; }
: > $O/parts.txt
part lint ./cocolog -s test/run.pl -- lint &
( part card sh tools/cocolint/tool.sh card --check; part index sh tools/cocolint/tool.sh index --check; part own ./cocolog -s test/run.pl -- andpar
  L=$(ls tutorials/library/*andpar* tutorials/library/*parallel* 2>/dev/null | head -1); [ -n "$L" ] && part lesson ./cocolog -s $L; [ -f test/andpar.pl ] && part own_direct ./cocolog -s test/andpar.pl ) &
wait
sort $O/parts.txt | tee -a $O/repo.txt
grep -a "thin\|unrouted" $O/index.out | head -5 | tee -a $O/repo.txt
say "in test/run.pl's list: $(grep -c 'andpar' test/run.pl); lesson: ${L:-$(ls tutorials/library/*andpar* 2>/dev/null)}; its last line: $(tail -1 $O/lesson.out 2>/dev/null)"
say "notes: $(for f in README.md MODULES.md STATUS.md NOTDONE.md COMPAT.md CLAUDE.md tutorials/README.md library/README.md; do git diff --quiet -- $f 2>/dev/null || echo -n "$f "; done)"
say "NOTDONE.md still says No AND-parallelism: $(grep -c 'No AND-parallelism' NOTDONE.md)"
