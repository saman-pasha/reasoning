#!/bin/sh
# setup_repos.sh -- materialize the two synthetic git repositories used by
# goal_a from their tracked fixture sources.  Idempotent: an existing clean
# repo at the expected initial commit is left alone; a missing or dirty repo
# is recreated.  No network, no commits to the outer reasoning repository.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
TASKS="winstats textops"
for T in $TASKS; do
  SRC="$HERE/fixtures/$T"
  DST="$HERE/repos/$T"
  if [ -d "$DST/.git" ] && [ -z "$(git -C "$DST" status --porcelain)" ]; then
    echo "repo $T already clean at $(git -C "$DST" rev-parse --short HEAD)"
    continue
  fi
  rm -rf "$DST"
  mkdir -p "$DST"
  cp -a "$SRC/." "$DST/"
  git -C "$DST" init -q -b main
  git -C "$DST" config user.name "goal-a-benchmark"
  git -C "$DST" config user.email "goal-a@example.invalid"
  git -C "$DST" add -A
  git -C "$DST" commit -q -m "initial fixture with failing tests"
  echo "created repo $T at $(git -C "$DST" rev-parse --short HEAD)"
done
