#!/usr/bin/env bash
# Checks how worktree.sh add catches the target up with the remote branch it tracks, in scratch
# repositories under a new temporary directory: in each case, a bare origin, the main checkout and
# a peer that pushes to origin as another machine does. Prints a line for each case and exits 1 when
# one fails.
set -euo pipefail

script="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd)/worktree.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Git reads the repository it runs in, such as a worktree another system's git can't read.
cd "$tmp"

# add runs prune, which stops idle background sessions anywhere on the machine. A claude that
# always fails makes it stop none and remove nothing.
mkdir "$tmp/bin"
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/claude"
chmod +x "$tmp/bin/claude"
PATH="$tmp/bin:$PATH"
[ "$(command -v claude)" = "$tmp/bin/claude" ] || { echo "couldn't shadow claude, so nothing ran" >&2; exit 1; }

# The user's and the system's git config stay out, such as hooks and line-ending conversion.
export GIT_CONFIG_GLOBAL="$tmp/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global init.defaultBranch main
git config --global user.name worktree-test
git config --global user.email worktree-test@example.com

failures=0

# Starts a case in a directory of its own.
setup() {
  name=$1
  dir="$tmp/$1"
  origin="$dir/origin.git" peer="$dir/peer" here="$dir/here"
  mkdir "$dir"
  git init --quiet --bare "$origin"
  git clone --quiet "$origin" "$peer" 2>/dev/null
  commit "$peer" base
  git -C "$peer" push --quiet origin main
  git clone --quiet "$origin" "$here"
}

# Commits the file $3, or one named after the subject $2, in the checkout $1.
commit() {
  local file=${3:-$2.txt}
  echo "$2" > "$1/$file"
  git -C "$1" add -- "$file"
  git -C "$1" commit --quiet -m "$2"
}

push_from_peer() {
  commit "$peer" "$@"
  git -C "$peer" push --quiet origin main
}

rev() { git -C "$1" rev-parse "$2"; }
not() { ! "$@"; }

# Runs add in the main checkout, leaving its exit status, stdout and stderr in status, out and err.
add() {
  status=0
  out=$(cd "$here" && bash "$script" add "$1" main 2>"$dir/err") || status=$?
  err=$(cat "$dir/err")
}

# Checks that the command after the description succeeds.
check() {
  local what=$1
  shift
  if "$@"; then return 0; fi
  echo "FAIL $name: $what"
  printf '%s\n' "$err" | sed 's/^/    /'
  failures=$((failures + 1))
}

setup behind
push_from_peer one
push_from_peer two
add task
check "add succeeds" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "the main checkout's files follow" [ -f "$here/two.txt" ]
check "the work branch starts from origin's commits" [ "$(rev "$here" task)" = "$(rev "$peer" main)" ]
check "add names the commits it took" grep -q '^  [0-9a-f]* two$' <<<"$err"
check "stdout ends with the worktree's path" [ "${out%/.claude/worktrees/task}" != "$out" ]
check "stdout holds one line" [ "$out" = "${out%%$'\n'*}" ]
echo "ran $name"

setup equal
before=$(rev "$here" main)
add task
check "add succeeds" [ "$status" = 0 ]
check "main stays" [ "$(rev "$here" main)" = "$before" ]
check "add names no commits" not grep -q took <<<"$err"
echo "ran $name"

setup ahead
commit "$here" unpushed
before=$(rev "$here" main)
add task
check "add succeeds" [ "$status" = 0 ]
check "main keeps its unpushed commit" [ "$(rev "$here" main)" = "$before" ]
check "the work branch starts from it" [ "$(rev "$here" task)" = "$before" ]
echo "ran $name"

setup diverged
commit "$here" unpushed
push_from_peer pushed
before=$(rev "$here" main)
add task
check "add fails" [ "$status" != 0 ]
check "add names origin's commit" grep -q '^  [0-9a-f]* pushed$' <<<"$err"
check "add names main's commit" grep -q '^  [0-9a-f]* unpushed$' <<<"$err"
check "main stays" [ "$(rev "$here" main)" = "$before" ]
check "no worktree is added" not git -C "$here" rev-parse --quiet --verify refs/heads/task
echo "ran $name"

setup offline
push_from_peer fetched
fetched=$(rev "$peer" main)
git -C "$here" fetch --quiet
push_from_peer unfetched
git -C "$here" remote set-url origin "$dir/gone.git"
add task
check "add succeeds" [ "$status" = 0 ]
check "add warns that it couldn't fetch" grep -q "couldn't fetch origin/main" <<<"$err"
check "main takes what was fetched before" [ "$(rev "$here" main)" = "$fetched" ]
echo "ran $name"

setup no-upstream
git -C "$here" branch --quiet --unset-upstream main
push_from_peer pushed
before=$(rev "$here" main)
add task
check "add succeeds" [ "$status" = 0 ]
check "main stays" [ "$(rev "$here" main)" = "$before" ]
check "add doesn't fetch" [ "$(rev "$here" origin/main)" = "$before" ]
echo "ran $name"

setup marker
push_from_peer marker .worktree-no-pull
git -C "$here" pull --quiet --ff-only
add task
check "add succeeds without incoming commits" [ "$status" = 0 ]
echo "ran $name"

setup marker-incoming
push_from_peer marker .worktree-no-pull
git -C "$here" pull --quiet --ff-only
# An incoming commit that removes the marker is held back like any other.
git -C "$peer" rm --quiet .worktree-no-pull
git -C "$peer" commit --quiet -m unmark
git -C "$peer" push --quiet origin main
before=$(rev "$here" main)
add task
check "add fails" [ "$status" != 0 ]
check "add names the incoming commit" grep -q '^  [0-9a-f]* unmark$' <<<"$err"
check "main stays" [ "$(rev "$here" main)" = "$before" ]
echo "ran $name"

setup not-checked-out
git -C "$here" switch --quiet -c other
push_from_peer pushed
add task
check "add succeeds" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "the main checkout stays on its branch" [ "$(git -C "$here" branch --show-current)" = other ]
check "the main checkout's files stay" [ ! -e "$here/pushed.txt" ]
echo "ran $name"

setup other-worktree
git -C "$here" switch --quiet -c other
git -C "$here" worktree add --quiet "$dir/side" main
push_from_peer pushed
add task
check "add succeeds" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "the worktree that has main follows" [ -f "$dir/side/pushed.txt" ]
check "that worktree is clean" [ -z "$(git -C "$dir/side" status --porcelain)" ]
echo "ran $name"

setup broken-worktree
git -C "$here" switch --quiet -c other
git -C "$here" worktree add --quiet "$here/side" main
# Without its .git file, git -C in the folder finds the main checkout's repository.
rm "$here/side/.git"
before=$(rev "$here" other)
push_from_peer pushed
add task
check "add succeeds" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "the main checkout's branch stays" [ "$(rev "$here" other)" = "$before" ]
echo "ran $name"

setup locked
push_from_peer pushed
lock=$(git -C "$here" rev-parse --path-format=absolute --git-path index.lock)
: > "$lock"
(sleep 1; rm "$lock") &
add task
wait
check "add succeeds once the lock is gone" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
echo "ran $name"

setup dirty
echo uncommitted >> "$here/base.txt"
push_from_peer pushed
add task
check "add succeeds" [ "$status" = 0 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "the main checkout's files follow" [ -f "$here/pushed.txt" ]
check "its uncommitted change stays" grep -q uncommitted "$here/base.txt"
echo "ran $name"

setup dirty-overlap
echo uncommitted > "$here/base.txt"
push_from_peer pushed base.txt
before=$(rev "$here" main)
add task
check "add fails" [ "$status" != 0 ]
check "add names the incoming commit" grep -q '^  [0-9a-f]* pushed$' <<<"$err"
check "add doesn't suggest stashing" not grep -q stash <<<"$err"
check "main stays" [ "$(rev "$here" main)" = "$before" ]
check "the uncommitted change stays" grep -q uncommitted "$here/base.txt"
echo "ran $name"

setup concurrent
push_from_peer pushed
(cd "$here" && bash "$script" add one main >/dev/null 2>"$dir/err-one") & one=$!
(cd "$here" && bash "$script" add two main >/dev/null 2>"$dir/err-two") & two=$!
status_one=0 status_two=0
wait "$one" || status_one=$?
wait "$two" || status_two=$?
err=$(cat "$dir/err-one" "$dir/err-two")
check "both adds succeed" [ "$status_one$status_two" = 00 ]
check "main takes origin's commits" [ "$(rev "$here" main)" = "$(rev "$peer" main)" ]
check "both work branches start from them" [ "$(rev "$here" one)" = "$(rev "$here" two)" ]
check "the main checkout is clean" [ -z "$(git -C "$here" status --porcelain)" ]
check "the repository is intact" git -C "$here" fsck --no-progress
echo "ran $name"

[ "$failures" = 0 ] || { echo "$failures checks failed"; exit 1; }
echo "all checks passed"
