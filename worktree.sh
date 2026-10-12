#!/usr/bin/env bash
# Adds and removes task worktrees: a linked worktree for each task under .claude/worktrees/ of the
# main checkout, named after its work branch. worktrees.md beside this script says when to use them.
#
#   worktree.sh add <work-branch> <target-branch>
#     Creates the work branch from the target in a new worktree, records the target, copies the
#     git-ignored files .worktreeinclude names and prints the worktree's path.
#   worktree.sh remove <path>
#     Run outside the worktree once its task is done: deletes the work branch, which must have
#     landed, and the worktree with everything in it. Refuses while it has uncommitted changes.
set -euo pipefail

fail() { echo "worktree.sh: $*" >&2; exit 1; }

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$main" ] || fail "not in a git repository"
worktrees="$main/.claude/worktrees"

# Copies the git-ignored files .worktreeinclude names, as Claude Code does for its worktrees.
copy_included() {
  local worktree=$1 line file
  [ -f "$main/.worktreeinclude" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case $line in '' | '#'*) continue ;; esac
    { (cd "$main" && compgen -G "${line#/}") || true; } | while IFS= read -r file; do
      [ -f "$main/$file" ] || continue
      mkdir -p "$(dirname "$worktree/$file")"
      cp -p "$main/$file" "$worktree/$file"
    done
  done < "$main/.worktreeinclude"
}

# The default branch, as worktrees.md defines it.
default_branch() {
  local ref
  if ref=$(git -C "$main" symbolic-ref --short -q refs/remotes/origin/HEAD); then
    printf '%s\n' "${ref#origin/}"
  else
    git -C "$main" symbolic-ref --short HEAD
  fi
}

add() {
  local work=$1 target=$2 worktree="$worktrees/$1" exclude dir tries=0
  case $work in
    '' | -* | *[!a-z0-9-]*) fail "work branch must be lowercase letters, digits and hyphens, got: $work" ;;
  esac
  git -C "$main" rev-parse --verify --quiet "refs/heads/$target" >/dev/null || fail "no local branch $target"

  # Keeps worktrees and working files out of git in a repo that doesn't ignore them.
  exclude=$(git -C "$main" rev-parse --path-format=absolute --git-path info/exclude)
  for dir in .claude/worktrees/ .claude/work/; do
    git -C "$main" check-ignore -q "${dir}x" || { mkdir -p "$(dirname "$exclude")"; echo "$dir" >> "$exclude"; }
  done

  # Refuses a branch or folder that exists, so of two adds for one task only one goes on.
  git -C "$main" worktree add --quiet -b "$work" "$worktree" "$target" || fail "could not add $worktree"
  # git config fails rather than waits while another add writes the config.
  until git -C "$main" config "branch.$work.target" "$target" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -le 100 ] || fail "could not record $target as the target of $work"
    sleep 0.1
  done
  copy_included "$worktree"
  printf '%s\n' "$worktree"
}

remove() {
  local top work target
  top=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null) || fail "not a worktree: $1"
  [ -z "$(git -C "$1" rev-parse --show-prefix)" ] || fail "not the root of a worktree: $1"
  # Only a task worktree itself, not the main checkout or a worktree nested in one.
  case ${top#"$worktrees/"} in "$top" | '' | */*) fail "not a task worktree: $top" ;; esac
  # Windows can't delete a folder a process runs in, so removing from inside would leave it behind.
  [ "$(git rev-parse --show-toplevel)" != "$top" ] || fail "run it from outside $top, such as the main checkout"
  # A lock means something else holds the worktree, such as Claude Code for a session running there.
  if git -C "$main" worktree list --porcelain | awk -v path="$top" '
    /^worktree / { current = substr($0, 10) }
    current == path && /^locked/ { found = 1 }
    END { exit !found }'; then
    fail "$top is locked"
  fi
  # Deleting the folder would also delete a worktree nested in it, such as a subagent's.
  if git -C "$main" worktree list --porcelain | grep -F "worktree $top/" >/dev/null; then
    fail "a worktree is nested in $top; remove it first"
  fi
  [ -z "$(git -C "$top" status --porcelain)" ] || fail "uncommitted changes in $top"
  if work=$(git -C "$top" symbolic-ref --short -q HEAD); then
    target=$(git -C "$main" config "branch.$work.target") || target=$(default_branch)
    git -C "$main" merge-base --is-ancestor "$work" "$target" || fail "$work hasn't landed on $target"
  fi

  # Unregisters the worktree before deleting its files, so a file something has open can't leave it
  # registered and half deleted. git worktree remove would also stop at pnpm's links on Windows.
  rm "$top/.git"
  git -C "$main" worktree prune
  [ -z "$work" ] || git -C "$main" branch --quiet -D "$work"
  rm -rf "$top" || fail "removed the worktree but not all its files; delete $top once nothing has it open"
  echo "removed $top"
}

case "${1:-}" in
  add) [ $# -eq 3 ] || fail "usage: worktree.sh add <work-branch> <target-branch>"; add "$2" "$3" ;;
  remove) [ $# -eq 2 ] || fail "usage: worktree.sh remove <path>"; remove "$2" ;;
  *) fail "usage: worktree.sh add <work-branch> <target-branch> | worktree.sh remove <path>" ;;
esac
