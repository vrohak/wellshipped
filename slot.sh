#!/usr/bin/env bash
# Takes and releases worktree slots: linked worktrees named slot-<n> under .claude/worktrees/ of
# the main checkout that tasks reuse, so a new task doesn't install dependencies from scratch.
# worktrees.md beside this script says when to use them.
#
#   slot.sh take <work-branch> <target-branch>
#     Locks a free slot, preferring the one it runs from, or creates one when every slot is busy,
#     checks out the new work branch there from the target, records the target and prints the
#     slot's path.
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

# Prints the slots that are unlocked and have no branch checked out, the one at $1 first. Claude
# Code's own worktrees, beside the slots or nested in one, are never slots: it doesn't lock all of
# them, so one whose session has landed would look free.
candidates() {
  git -C "$main" worktree list --porcelain | awk -v prefix="$slots/slot-" -v first="$1" '
    function emit() {
      if (path == "" || !detached || locked || index(path, prefix) != 1) return
      if (substr(path, length(prefix) + 1) !~ /^[0-9]+$/) return
      if (path == first) print path; else rest = rest path "\n"
    }
    /^worktree / { emit(); path = substr($0, 10); detached = 0; locked = 0 }
    /^detached$/ { detached = 1 }
    /^locked/ { locked = 1 }
    END { emit(); printf "%s", rest }'
}

# Whether the slot at $1 is a checkout of its own with no branch checked out and no uncommitted
# changes. Without its .git, git commands there would act on the main checkout around it.
idle() {
  [ "$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" = "$1" ] &&
    ! git -C "$1" symbolic-ref -q HEAD >/dev/null &&
    [ -z "$(git -C "$1" status --porcelain)" ]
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
  local work=$1 target=$2 reason="$lock_prefix$1" path slot="" n=1 tries=0 exclude
  git check-ref-format --branch "$work" >/dev/null 2>&1 || fail "not a branch name: $work"
  git -C "$main" rev-parse --verify --quiet "refs/heads/$target" >/dev/null || fail "no local branch $target"
  if git -C "$main" rev-parse --verify --quiet "refs/heads/$work" >/dev/null; then
    fail "branch $work already exists"
  fi

  # Two takes at once can both pass git's check that a slot is unlocked; only the one whose
  # reason the lock keeps goes on.
  while IFS= read -r path; do
    git -C "$main" worktree lock --reason "$reason" "$path" 2>/dev/null || continue
    [ "$(lock_reason "$path")" = "$reason" ] || continue
    if idle "$path"; then
      slot=$path
      break
    fi
    git -C "$main" worktree unlock "$path"
  done < <(candidates "$(git rev-parse --show-toplevel)")

  if [ -z "$slot" ]; then
    git -C "$main" check-ignore -q .claude/worktrees/slot || {
      exclude=$(git -C "$main" rev-parse --path-format=absolute --git-path info/exclude)
      mkdir -p "$(dirname "$exclude")"
      echo '.claude/worktrees/' >> "$exclude"
    }
    # Creating the folder claims the name, so two takes at once don't create the same slot.
    mkdir -p "$slots"
    until mkdir "$slots/slot-$n" 2>/dev/null; do
      [ -e "$slots/slot-$n" ] || fail "could not create $slots/slot-$n"
      n=$((n + 1))
    done
    slot="$slots/slot-$n"
    git -C "$main" worktree add --quiet --detach --lock --reason "$reason" "$slot" "$target" ||
      { rmdir "$slot"; fail "could not create $slot"; }
    copy_included "$slot"
  fi

  if ! git -C "$slot" switch --quiet --create "$work" "$target"; then
    git -C "$main" worktree unlock "$slot"
    fail "could not check out $work in $slot"
  fi
  # git config fails rather than waits while another take writes the config.
  until git -C "$main" config "branch.$work.target" "$target" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -le 100 ] || fail "could not record $target as the target of $work"
    sleep 0.1
  done
  printf '%s\n' "$slot"
}

release() {
  local here work target folder
  here=$(git rev-parse --show-toplevel)
  # Only slot-<n> itself, not a worktree nested in one.
  case ${here#"$slots/slot-"} in "$here" | '' | *[!0-9]*) fail "not in a slot: $here" ;; esac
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
  # Unlock only a slot's own lock, not one someone else set.
  case $(lock_reason "$here") in "$lock_prefix"*) git -C "$main" worktree unlock "$here" ;; esac
  echo "released $here"
}

case "${1:-}" in
  take) [ $# -eq 3 ] || fail "usage: slot.sh take <work-branch> <target-branch>"; take "$2" "$3" ;;
  release) [ $# -eq 1 ] || fail "usage: slot.sh release"; release ;;
  *) fail "usage: slot.sh take <work-branch> <target-branch> | slot.sh release" ;;
esac
