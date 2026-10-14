#!/usr/bin/env bash
# Adds and removes task worktrees: a linked worktree for each task under .claude/worktrees/ of the
# main checkout, named after its work branch. worktrees.md beside this script says when to use them.
#
#   worktree.sh add <work-branch> <target-branch>
#     Creates the work branch from the target in a new worktree, records the target, copies the
#     git-ignored files .worktreeinclude names and prints the worktree's path.
#   worktree.sh target <work-branch>
#     Prints the branch the work branch lands on: the target add recorded, or the default branch.
#   worktree.sh list
#     Prints each task and subagent worktree with its branch, its target, whether its work has
#     landed there and whether it has uncommitted changes, separated by tabs.
#   worktree.sh remove <path>
#     Run outside the worktree once its work has landed: deletes it with everything in it, and its
#     branch. Also removes a subagent's worktree, which Claude Code adds beside the task worktrees,
#     run from the worktree its work was merged into. Refuses while the worktree is locked, has
#     uncommitted changes or holds another worktree, which has to go first.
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

target() {
  git -C "$main" config "branch.$1.target" || default_branch
}

# True when merging the work into the target would change nothing, so its work is there whether it
# landed as it is, squashed or cherry-picked.
landed() {
  local tree
  tree=$(git -C "$main" merge-tree --write-tree "$2" "$1" 2>/dev/null) || return 1
  [ "$tree" = "$(git -C "$main" rev-parse "$2^{tree}")" ]
}

# The upstream counts for a pull request merged there while the target has commits it doesn't.
on_target() {
  landed "$1" "$2" || landed "$1" "$2@{upstream}"
}

# Refuses a worktree that can't go: one that something holds, that has uncommitted changes, or
# whose work isn't on its target yet: the target add recorded, or the default branch for a branch
# without one. A subagent's worktree has none either and is removed from the task worktree its
# work was merged into, so when this runs in a worktree other than the main checkout, the target is
# that worktree's branch.
check() {
  local path=$1 here=$2 work target
  # A lock means something else holds the worktree, such as Claude Code for a session or subagent
  # running there.
  if git -C "$main" worktree list --porcelain | awk -v path="$path" '
    /^worktree / { current = substr($0, 10) }
    current == path && /^locked/ { found = 1 }
    END { exit !found }'; then
    fail "$path is locked"
  fi
  [ -z "$(git -C "$path" status --porcelain)" ] || fail "uncommitted changes in $path"
  work=$(git -C "$path" symbolic-ref --short -q HEAD) || return 0
  if git -C "$main" config "branch.$work.target" >/dev/null || [ "$here" = "$main" ]; then
    target=$(target "$work")
  else
    target=$(git -C "$here" symbolic-ref --short -q HEAD) ||
      fail "run it from the worktree $work was merged into, on its branch"
  fi
  on_target "$work" "$target" || fail "$work hasn't landed on $target"
}

# Unregisters the worktree before deleting its files, so a file something has open can't leave it
# registered and half deleted. git worktree remove would also stop at pnpm's links on Windows.
delete() {
  local path=$1 work
  work=$(git -C "$path" symbolic-ref --short -q HEAD) || work=
  rm "$path/.git"
  git -C "$main" worktree prune
  [ -z "$work" ] || git -C "$main" branch --quiet -D "$work"
  rm -rf "$path" || fail "removed the worktree but not all its files; delete $path once nothing has it open"
  echo "removed $path"
}

list() {
  local path work target state changes
  git -C "$main" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r path; do
    case $path in "$worktrees"/?*) ;; *) continue ;; esac
    work=$(git -C "$path" symbolic-ref --short -q HEAD) || { printf '%s\tdetached\n' "$path"; continue; }
    target=$(target "$work")
    if on_target "$work" "$target"; then state=landed; else state="not landed"; fi
    if [ -z "$(git -C "$path" status --porcelain)" ]; then changes=clean; else changes="uncommitted changes"; fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$path" "$work" "$target" "$state" "$changes"
  done
}

remove() {
  local top here trees
  top=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null) || fail "not a worktree: $1"
  [ -z "$(git -C "$1" rev-parse --show-prefix)" ] || fail "not the root of a worktree: $1"
  # Older Claude Code versions put a subagent's worktree inside the session's.
  case $top in "$worktrees"/?*) ;; *) fail "not a task or subagent worktree: $top" ;; esac
  [ "${top%/.claude/worktrees/*}/.claude/worktrees/${top##*/}" = "$top" ] ||
    fail "not a task or subagent worktree: $top"
  # Windows can't delete a folder a process runs in, so removing from inside would leave it behind.
  here=$(git rev-parse --show-toplevel)
  case $here/ in "$top"/*) fail "run it from outside $top, such as the main checkout" ;; esac

  trees=$(git -C "$main" worktree list --porcelain | sed -n 's/^worktree //p')
  printf '%s\n' "$trees" | grep -qxF "$top" || fail "not a worktree of this repository: $top"
  # Deleting the folder would also delete a worktree inside it without checking that one's work.
  trees=$(printf '%s\n' "$trees" | awk -v top="$top" 'index($0, top "/") == 1')
  [ -z "$trees" ] || fail "remove the worktrees inside $top first: $trees"
  check "$top" "$here"
  delete "$top"
}

case "${1:-}" in
  add) [ $# -eq 3 ] || fail "usage: worktree.sh add <work-branch> <target-branch>"; add "$2" "$3" ;;
  target) [ $# -eq 2 ] || fail "usage: worktree.sh target <work-branch>"; target "$2" ;;
  list) [ $# -eq 1 ] || fail "usage: worktree.sh list"; list ;;
  remove) [ $# -eq 2 ] || fail "usage: worktree.sh remove <path>"; remove "$2" ;;
  *) fail "usage: worktree.sh add <work-branch> <target-branch> | worktree.sh target <work-branch> | worktree.sh list | worktree.sh remove <path>" ;;
esac
