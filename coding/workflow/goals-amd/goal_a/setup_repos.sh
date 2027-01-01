#!/bin/sh
# setup_repos.sh -- materialize the two synthetic git repositories used by
# goal_a from their tracked fixture sources.  Idempotent: a repository that is
# clean, holds exactly the fixture's files and has the initial commit alone is
# left alone; any other is recreated, so the bank that runs is the bank in git.
# No network, no commits to the outer reasoning repository.
set -e
# an exported CDPATH makes cd say its directory, which would stand in a path twice
unset CDPATH
HERE=$(cd "$(dirname "$0")" && pwd)
TASKS="winstats textops"

# In a git hook GIT_DIR names the outer repository, and every git command below
# would change that one.
unset $(git rev-parse --local-env-vars)

# The repository at $2 is the fixture at $1, committed once. Its git directory
# is its own: git in a directory with a damaged .git answers for the outer one.
is_initial() {
  [ "$(git -C "$2" rev-parse --git-dir 2>/dev/null)" = .git ] || return 1
  [ "$(git -C "$2" rev-list --count --all 2>/dev/null)" = 1 ] || return 1
  ST=$(git -C "$2" status --porcelain 2>/dev/null) && [ -z "$ST" ] || return 1
  diff -r -x .git "$1" "$2" >/dev/null
}

for T in $TASKS; do
  SRC="$HERE/fixtures/$T"
  DST="$HERE/repos/$T"
  if is_initial "$SRC" "$DST"; then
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
  # no signature and no hook that the user's configuration asks for
  git -C "$DST" -c commit.gpgsign=false -c core.hooksPath=/dev/null \
    commit -q -m "initial fixture with failing tests"
  echo "created repo $T at $(git -C "$DST" rev-parse --short HEAD)"
done
