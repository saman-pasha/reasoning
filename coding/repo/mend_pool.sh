#!/bin/sh
# coding/repo/mend_pool.sh -- a repository's own programs by one version of its compiler (mend.pl): a line a program,
#   FILE TAB what it prints and its exit status, as one number, a slash, and the names that another file sees in its object, as
#   another; or refused, link, or late (it or its compilation does not end)
#   mend_pool.sh OUT TREE CC CXX REF REFXX LIST JOBS      LIST: FILE TAB FLAGS a line
# MEND_SRC: where the programs stand (TREE): one place for two trees, as a name that is one file's own may be made of its path
# The link is the system's own: lld runs no .ctors, so the objects of a namespace that cicilang makes were 0 with it
[ "$1" = --one ] && {
  shift; link() { timeout 60 "$r" $lib "$o" -o "$o.x" -lm -lpthread > /dev/null 2>&1; }; own() { HOME=$h timeout 60 "$TREE/$c" "$o" -o "$o.x" > /dev/null 2>&1; }
  # a program alone: of its names those that the reference's object has too. The others are the compiler's own, such as those of
  # unnamed classes, and by the language no other file can say them
  shown() { if [ "${MEND_ALONE:-0}" = 1 ] && timeout 60 "$r" $lib $fl -w -c "$1" -o ref.obj > /dev/null 2>&1; then nm -g ref.obj | awk '{ print $NF }' > ref.names; awk 'NR == FNR { k[$1] = 1; next } $2 in k' ref.names -; else cat; fi; }
  OUT=$1; TREE=$2; CC=$3; CXX=$4; REF=$5; REFXX=$6; B=$7; h=$OUT/h${SLOT:-0}; w=$h/w; rm -rf "$w"; mkdir -p "$w"; cd "$w" || exit 1
  fl=$(sed -n 1p "$B" | cut -f2); f1=$(sed -n 1p "$B" | cut -f1); case $f1 in *.c) c=$CC; r=$REF; lib=;; *) c=$CXX; r=$REFXX; lib=-stdlib=libc++;; esac
  fs=; S=${MEND_SRC:-$TREE}; while IFS='	' read -r f _; do fs="$fs $S/$f"; done < "$B"
  HOME=$h timeout 100 "$TREE/$c" $fl -w -c $fs > log 2>&1; st=$?; none=refused; [ $st -eq 124 ] && none=late
  # what is refused is asked for once more, as the changed command does by itself (review_batch.sh)
  if [ -n "$REVIEW_AGAIN" ]; then
    f2=; for f in $fs; do o=${f##*/}; [ -f "${o%.*}.o" ] || f2="$f2 $f"; done
    [ -z "$f2" ] || { env "$REVIEW_AGAIN" HOME="$h" timeout 100 "$TREE/$c" $fl -w -c $f2 > /dev/null 2>&1; [ $? -eq 124 ] && none=late; }; fi
  while IFS='	' read -r f _; do
    b=${f##*/}; o=${b%.*}.o
    if [ -f "$o" ]; then
      if { [ "${MEND_ALONE:-0}" = 1 ] && own; } || link || own; then
        ( cd "$S/${f%/*}" && { ( ulimit -f 40000; exec timeout 10 "$w/$o.x" < /dev/null > "$w/$o.out" 2>/dev/null ); r1=$?; } 2>/dev/null; echo "exit $r1" >> "$w/$o.out" )
        # one that prints without an end is stopped at 20 MB (153)
        if tail -n 1 "$o.out" | grep -q -e 'exit 124' -e 'exit 153'; then v=late; else v=$(cksum < "$o.out" | tr ' ' '-')/$(nm -g "$o" 2>/dev/null | awk '{ print $(NF - 1), $NF }' | shown "$S/$f" | sort | cksum | cut -d' ' -f1); fi
      else v=link; fi
    else v=$none; fi
    printf '%s\t%s\n' "$f" "$v"; rm -f "$o" "$o.x" "$o.out"
  done < "$B"; exit 0; }
OUT=$1; LIST=$7; JOBS=$8; mkdir -p "$OUT/b"; rm -f "$OUT"/b/b.*
# the programs of one directory, one language and the same flags go together: sixteen a call, five where the standard's
# headers are read, one where many are; those calls first, so that none is left alone at the end. MEND_ALONE=1: one a call,
# and its link the compiler's own
n=0; while IFS= read -r l; do n=$((n + 1)); f=${l%%	*}; i=$(grep -c '# *include *<' "$2/$f" 2>/dev/null); if [ "${i:-0}" -ge 5 ]; then w=0; elif [ "${i:-0}" -gt 0 ]; then w=1; else w=2; fi; echo "$w	$n	$l"; done < "$LIST" | sort -t '	' -k1,1n -k2,2n | cut -f1,3- |
awk -F '\t' -v alone="${MEND_ALONE:-0}" -v d="$OUT/b/b." '{ n = $2; sub(/\/[^\/]*$/, "", n); e = $2; sub(/^.*\./, "", e); k = $1 "|" n "|" e "|" $3; if (k != p || c >= (alone || $1 == 0 ? 1 : $1 == 1 ? 5 : 16)) { i++; c = 0; p = k } c++; printf "%s\t%s\n", $2, $3 > (d sprintf("%05d", i)) }'
ls "$OUT"/b/b.* | nice -n 5 xargs -P "$JOBS" --process-slot-var=SLOT -n 1 sh "$0" --one "$1" "$2" "$3" "$4" "$5" "$6"
