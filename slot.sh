#!/usr/bin/env bash
# Takes and releases worktree slots: linked worktrees under .claude/worktrees/ of the main
# checkout that tasks reuse, so a new task doesn't install dependencies from scratch.
# worktrees.md beside this script says when to use them.
#
#   slot.sh take <work-branch> <target-branch>
#     Locks a free slot, or creates one when every slot is busy, checks out the new work branch
#     there from the target, records the target and prints the slot's path.
#   slot.sh release
#     Run in a slot whose task is done: leaves a work branch that has landed, detaching at its
#     target, and unlocks the slot. Refuses while the slot has uncommitted changes or a task folder.
set -euo pipefail

fail() { echo "slot.sh: $*" >&2; exit 1; }

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$main" ] || fail "not in a git repository"
slots="$main/.claude/worktrees"
lock_prefix="slot taken for "

lock_reason() {
  git -C "$main" worktree list --porcelain |
    awk -v path="$1" '/^worktree / { current = substr($0, 10) } current == path && /^locked/ { print substr($0, 8) }'
}

# Prints the slots that are unlocked and have no branch checked out.
candidates() {
  git -C "$main" worktree list --porcelain | awk -v prefix="$slots/" '
    function emit() { if (path != "" && detached && !locked && index(path, prefix) == 1) print path }
    /^worktree / { emit(); path = substr($0, 10); detached = 0; locked = 0 }
    /^detached$/ { detached = 1 }
    /^locked/ { locked = 1 }
    END { emit() }'
}

# Copies the git-ignored files .worktreeinclude names, as Claude Code does for its worktrees.
copy_included() {
  local slot=$1 line file
  [ -f "$main/.worktreeinclude" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case $line in '' | '#'*) continue ;; esac
    { (cd "$main" && compgen -G "${line#/}") || true; } | while IFS= read -r file; do
      [ -f "$main/$file" ] || continue
      mkdir -p "$(dirname "$slot/$file")"
      cp -p "$main/$file" "$slot/$file"
    done
  done < "$main/.worktreeinclude"
}

take() {
  local work=$1 target=$2 reason="$lock_prefix$1" path slot="" n=1 exclude
  git check-ref-format --branch "$work" >/dev/null 2>&1 || fail "not a branch name: $work"
  git -C "$main" rev-parse --verify --quiet "refs/heads/$target" >/dev/null || fail "no local branch $target"
  if git -C "$main" rev-parse --verify --quiet "refs/heads/$work" >/dev/null; then
    fail "branch $work already exists"
  fi

  # Locking first makes two sessions taking slots at once pick different ones.
  while IFS= read -r path; do
    [ -d "$path" ] || continue
    git -C "$main" worktree lock --reason "$reason" "$path" 2>/dev/null || continue
    if [ -z "$(git -C "$path" status --porcelain)" ] && ! git -C "$path" symbolic-ref -q HEAD >/dev/null; then
      slot=$path
      break
    fi
    git -C "$main" worktree unlock "$path"
  done < <(candidates)

  if [ -z "$slot" ]; then
    git -C "$main" check-ignore -q .claude/worktrees/slot || {
      exclude=$(git -C "$main" rev-parse --path-format=absolute --git-path info/exclude)
      mkdir -p "$(dirname "$exclude")"
      echo '.claude/worktrees/' >> "$exclude"
    }
    while [ -e "$slots/slot-$n" ]; do n=$((n + 1)); done
    slot="$slots/slot-$n"
    git -C "$main" worktree add --quiet --detach --lock --reason "$reason" "$slot" "$target"
    copy_included "$slot"
  fi

  if ! git -C "$slot" switch --quiet --create "$work" "$target"; then
    git -C "$main" worktree unlock "$slot"
    fail "could not check out $work in $slot"
  fi
  git -C "$main" config "branch.$work.target" "$target"
  printf '%s\n' "$slot"
}

release() {
  local here work target folder
  here=$(git rev-parse --show-toplevel)
  case $here in "$slots/"*) ;; *) fail "not in a slot: $here" ;; esac
  [ -z "$(git status --porcelain)" ] || fail "uncommitted changes in $here"
  for folder in "$here"/.claude/work/*/; do
    if [ -d "$folder" ] && [ "$(basename "$folder")" != keep ]; then
      fail "a task folder is left: $folder"
    fi
  done
  if work=$(git symbolic-ref --short -q HEAD); then
    target=$(git config "branch.$work.target") || target=$(git -C "$main" symbolic-ref --short HEAD)
    git merge-base --is-ancestor "$work" "$target" || fail "$work hasn't landed on $target"
    git switch --quiet --detach "$target"
    git branch --quiet -D "$work"
  fi
  # Unlock only a slot's own lock, not the one Claude Code holds for a live session it started here.
  case $(lock_reason "$here") in "$lock_prefix"*) git -C "$main" worktree unlock "$here" ;; esac
  echo "released $here"
}

case "${1:-}" in
  take) [ $# -eq 3 ] || fail "usage: slot.sh take <work-branch> <target-branch>"; take "$2" "$3" ;;
  release) [ $# -eq 1 ] || fail "usage: slot.sh release"; release ;;
  *) fail "usage: slot.sh take <work-branch> <target-branch> | slot.sh release" ;;
esac
