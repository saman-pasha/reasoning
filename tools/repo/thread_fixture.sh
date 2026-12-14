#!/bin/sh
# Builds the thread_create/3 fixture of REPOSITORY-PLAN.md's stage 1: the
# library(thread) an OpenCode agent wrote (coding/repo/fixtures/
# thread-agent.patch), beside the Cocolog it was corrected into.
#
#   sh tools/repo/thread_fixture.sh CHECKOUT OUT
#
# CHECKOUT  a Cocolog checkout at db360be (the branch reasoning-coding-test,
#           3.82.3), built: its ./cocolog and library/thread.so
# OUT       where the fixture goes: OUT/library, a copy of CHECKOUT's
#           library/ whose thread.so is built from the agent's version
# CICILI    a Cicili checkout (default $HOME/cicili)
#
# The agent's other changes, to lib/, are in db360be, so CHECKOUT's binary
# runs both. Then, from this repository's root:
#
#   REPO_FIXTURE_COCOLOG=CHECKOUT REPO_FIXTURE_AGENT=OUT/library \
#       cocolog -s coding/endpoint/test.pl
set -e
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
[ $# -eq 2 ] || { echo "usage: thread_fixture.sh CHECKOUT OUT" >&2; exit 2; }
CHECKOUT=$(cd "$1" && pwd)
WANT=db360be63cb0687e119a1cf36dfdc16e214d58aa
[ "$(git -C "$CHECKOUT" rev-parse HEAD)" = "$WANT" ] || {
    echo "thread_fixture: $CHECKOUT is not at db360be" >&2; exit 1; }
"$CHECKOUT/cocolog" --version 2>/dev/null | grep -q '^cocolog 3\.82\.3' || {
    echo "thread_fixture: $CHECKOUT/cocolog is not built (3.82.3)" >&2; exit 1; }
mkdir -p "$2"
OUT=$(cd "$2" && pwd)
SRC="$OUT/src"
[ ! -e "$SRC" ] || { echo "thread_fixture: $SRC is there already" >&2; exit 1; }
git -C "$CHECKOUT" worktree add --detach "$SRC" "$WANT" >/dev/null 2>&1
trap 'git -C "$CHECKOUT" worktree remove --force "$SRC"' EXIT
git -C "$SRC" apply "$ROOT/coding/repo/fixtures/thread-agent.patch"
[ ! -e "$OUT/library" ] || mv "$OUT/library" "$OUT/library.old.$$"
cp -r "$CHECKOUT/library" "$OUT/library"
CICILI=${CICILI:-$HOME/cicili} OUT="$OUT/library" sh "$SRC/modules/thread/build.sh"
echo "fixture: REPO_FIXTURE_COCOLOG=$CHECKOUT REPO_FIXTURE_AGENT=$OUT/library"
