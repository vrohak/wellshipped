#!/usr/bin/env bash
# Adds and removes task worktrees: a linked worktree for each task under .claude/worktrees/ of the
# main checkout, named after its work branch. worktrees.md beside this script says when to use them.
#
#   worktree.sh add <work-branch> <target-branch>
#     Catches the target up with the remote branch it tracks, naming on stderr the commits it took,
#     creates the work branch from the target in a new worktree, records the target, copies the
#     git-ignored files .worktreeinclude names, naming each on stderr as `copied <file>`, prints the
#     worktree's path, and then runs prune with its output on stderr.
#   worktree.sh target <work-branch>
#     Prints the branch the work branch lands on: the target add recorded, or the default branch.
#   worktree.sh list
#     Prints each task and subagent worktree with its branch, its target, whether its work has
#     landed there, whether it has uncommitted changes and the Claude Code sessions in it,
#     separated by tabs. A detached worktree has only `detached` and its sessions.
#   worktree.sh remove <path>
#     Run outside the worktree once its work has landed: deletes it with everything in it, and its
#     branch. Also removes a subagent's worktree, which Claude Code adds beside the task worktrees,
#     run from the worktree its work was merged into. Refuses while the worktree is locked, has a
#     Claude Code session in it, has uncommitted changes, has a branch other work lands on or holds
#     another worktree, which has to go first.
#   worktree.sh prune
#     Stops each idle background session on the machine in state done that no running claude attach
#     shows, other than the one running prune, printing `stopped <session> in <directory>: claude
#     attach <id> reopens it`, or `left <session> in <directory> running: <why>` when the stop
#     fails, or one `stopped no session` line when it can't read which sessions a window shows.
#     Then removes each task and subagent worktree that remove, run from the main checkout, would
#     take, except one with a Claude Code session in it, a detached one and one whose branch's
#     reflog shows no commit of its own, printing `removed <path>` or `left <path>: <why>` for each.
set -euo pipefail

fail() { echo "worktree.sh: $*" >&2; exit 1; }

# prune runs remove, and add runs prune, each as a process of its own. basename also takes a path
# with backslashes, as Windows gives a skill's directory.
self="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null && pwd)/$(basename -- "${BASH_SOURCE[0]}")"

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$main" ] || fail "not in a git repository"
worktrees="$main/.claude/worktrees"

# Copies the git-ignored files .worktreeinclude names, as Claude Code does for its worktrees. It
# names them on stderr, since callers take stdout as the worktree's path.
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
      printf 'copied %s\n' "$file" >&2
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

# Names the commits in the range $1, the latest first and ten at most. They're indented, so add's
# callers can't take one for another of its lines, such as `copied <file>`.
commits() {
  local count
  count=$(git -C "$main" rev-list --count "$1")
  git -C "$main" --no-pager log --format='  %h %s' -10 "$1"
  [ "$count" -le 10 ] || echo "  and $((count - 10)) more"
}

# Fast-forwards the branch $1 from $2 to $3, and the files of the checkout $4 that has it checked
# out, if one does. Merge keeps uncommitted changes there and refuses ones the commits would
# overwrite, without git's advice to stash them, which sessions mustn't do in another checkout. It
# runs the checkout's post-merge hook, as a pull there would.
fast_forward() {
  if [ -n "$4" ]; then
    git -C "$4" -c advice.commitBeforeMerge=false merge --ff-only --no-autostash --quiet "$3"
  else
    git -C "$main" update-ref -m "worktree.sh add: fast-forward" "refs/heads/$1" "$3" "$2"
  fi
}

# Catches the target up with the remote branch it tracks, as worktrees.md describes. It fails
# rather than going on from a target it knows is behind. The marker counts only in the target's
# own commit, so commits from the remote can't remove it before they're taken.
catch_up() {
  local target=$1 upstream name remote merge head tip checkout err tries=0
  upstream=$(git -C "$main" for-each-ref --format='%(upstream)' "refs/heads/$target")
  case $upstream in refs/remotes/?*) ;; *) return 0 ;; esac
  name=${upstream#refs/remotes/}
  remote=$(git -C "$main" config "branch.$target.remote")
  merge=$(git -C "$main" config "branch.$target.merge")
  # A fetch that would ask for credentials fails rather than waits for an answer no one gives.
  GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never git -C "$main" fetch --quiet --no-write-fetch-head "$remote" "$merge" ||
    echo "couldn't fetch $name, so $target catches up only with what was fetched before" >&2
  git -C "$main" rev-parse --quiet --verify "$upstream" >/dev/null || return 0
  while :; do
    head=$(git -C "$main" rev-parse "refs/heads/$target")
    tip=$(git -C "$main" rev-parse "$upstream")
    [ -n "$(git -C "$main" rev-list -1 "$head..$tip")" ] || return 0
    [ -z "$(git -C "$main" rev-list -1 "$tip..$head")" ] ||
      fail "$target and $name have diverged. Only $name has:"$'\n'"$(commits "$head..$tip")"$'\n'"Only $target has:"$'\n'"$(commits "$tip..$head")"
    ! git -C "$main" cat-file -e "$head:.worktree-no-pull" 2>/dev/null ||
      fail "$name has new commits, and .worktree-no-pull keeps add from taking them into $target:"$'\n'"$(commits "$head..$tip")"
    # awk reads all of the list, since leaving early would fail the pipe under pipefail. A worktree
    # whose folder or .git file was deleted by hand has no files to update, and git -C there would
    # find the repository around it.
    checkout=$(git -C "$main" worktree list --porcelain | awk -v branch="branch refs/heads/$target" '
      /^worktree / { path = substr($0, 10) }
      $0 == branch && !found { print path; found = 1 }')
    [ -z "$checkout" ] || [ "$(git -C "$checkout" symbolic-ref -q HEAD 2>/dev/null)" = "refs/heads/$target" ] ||
      checkout=
    if err=$(fast_forward "$target" "$head" "$tip" "$checkout" 2>&1); then
      { echo "$target took $name's new commits:"; commits "$head..$tip"; } >&2
      return 0
    fi
    # Another add, a landing or any git command holding a lock git needs here, or moving the
    # target, fails a try, and the next try reads the branches again. git names the lock file in
    # any language. Anything else, such as uncommitted changes the commits would overwrite, fails
    # add at once.
    tries=$((tries + 1))
    if [ "$tries" -gt 20 ] ||
      { [ "${err#*.lock}" = "$err" ] && [ "$(git -C "$main" rev-parse "refs/heads/$target")" = "$head" ]; }; then
      fail "couldn't take $name's new commits into $target${checkout:+ in $checkout}:"$'\n'"$(commits "$head..$tip")"$'\n'"$err"
    fi
    sleep 0.1
  done
}

add() {
  local work=$1 target=$2 worktree="$worktrees/$1" exclude dir tries=0
  case $work in
    '' | -* | *[!a-z0-9-]*) fail "work branch must be lowercase letters, digits and hyphens, got: $work" ;;
  esac
  git -C "$main" rev-parse --verify --quiet "refs/heads/$target" >/dev/null || fail "no local branch $target"
  catch_up "$target"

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
  # New work starts here, so this is where what finished tasks left gets cleared. It runs last, so
  # an add stopped during it has a complete worktree, and with the target recorded, prune keeps the
  # branch this work lands on. The new worktree is left too, which needn't be said. A failed prune
  # has said why on stderr and doesn't stop the add.
  bash "$self" prune 2>&1 | grep -vF "left $worktree: " >&2 || true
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

# True when the branch's reflog shows a commit made on it. A branch that never had one counts as
# landed, since it is still on its target, such as one whose session hasn't entered its worktree
# yet or a plan stopped before building. Taking its target's commits, by a fast-forward or a merge,
# isn't a commit of its own, so merge commits don't count. It errs toward false, such as for a
# branch whose reflog expired, which leaves a worktree that could go. grep reads all of the reflog,
# since -q would end the pipe early and fail it under pipefail.
committed() {
  git -C "$main" reflog show --format=%gs "refs/heads/$1" -- 2>/dev/null |
    grep -E '^(commit|cherry-pick|revert|am)( \((initial|amend)\))?: ' >/dev/null
}

# Prints each Claude Code session claude agents lists as the directory it works in, a tab and its
# name, with the id claude stop takes and the state of a background session, then its kind, state,
# id, status, name and full session id, separated by tabs. claude agents shows where a session is
# now, such as a worktree it entered with EnterWorktree, which Claude Code doesn't lock, and gives
# a status only while the session's process runs. It prints JSON.stringify's layout, one field to a
# line, and the session's fields sit two levels deep.
sessions() {
  command -v claude >/dev/null 2>&1 || return 0
  claude agents --json | awk '
    function value(line) { sub(/^[^:]*: *"/, "", line); sub(/",?[ \t\r]*$/, "", line); return line }
    /"cwd":/ { seen = 1 }
    depth == 2 && /^[ \t]*"cwd": *"/ { cwd = value($0); gsub(/\\\\/, "/", cwd) }
    depth == 2 && /^[ \t]*"name": *"/ { name = value($0) }
    depth == 2 && /^[ \t]*"id": *"/ { id = value($0) }
    depth == 2 && /^[ \t]*"kind": *"/ { kind = value($0) }
    depth == 2 && /^[ \t]*"state": *"/ { state = value($0) }
    depth == 2 && /^[ \t]*"status": *"/ { status = value($0) }
    depth == 2 && /^[ \t]*"sessionId": *"/ { sid = value($0) }
    {
      bare = $0
      gsub(/"([^"\\]|\\.)*"/, "", bare)
      depth += gsub(/[[{]/, "", bare) - gsub(/[]}]/, "", bare)
    }
    depth == 1 {
      if (cwd != "") {
        about = id (id != "" && state != "" ? ", " : "") state
        print cwd "\t" name (about == "" ? "" : " (" about ")") "\t" kind "\t" state "\t" id "\t" status "\t" name "\t" sid
        found = 1
      }
      cwd = name = id = kind = state = status = sid = ""
    }
    END { exit seen && !found }'
}

# Prints what each running claude attach, which a window showing a background session runs, asks
# for, in lowercase, one to a line: the word after attach, an id or part of a name, without
# backslashes. The first claude among a command line's words decides, after env as in a tmux window
# launch.sh opens, since a session's own process has its first prompt among its arguments, where
# claude attach can come up. A quoted part, such as a Windows path with spaces, stays one word.
# Git Bash's ps doesn't show Windows command lines, so pwsh prints claude.exe's, each on one line,
# and fails when it can't read one, such as an elevated window's. procps warns about the screen
# size without a terminal, as in Claude Code's Bash tool.
attached() {
  if command -v cygpath >/dev/null 2>&1; then
    pwsh -NoProfile -NonInteractive -Command '
      $ErrorActionPreference = "Stop"
      foreach ($process in Get-CimInstance Win32_Process -OperationTimeoutSec 30 | Where-Object Name -eq claude.exe) {
        if ($null -eq $process.CommandLine) { exit 3 }
        $process.CommandLine -replace "[\r\n]+", " "
      }'
  else
    ps -ww -eo args 2>/dev/null
  fi | awk '
    index($0, "attach") {
      sub(/\r$/, "")
      n = 0; word = ""; quoted = 0
      for (c = 1; c <= length($0); c++) {
        char = substr($0, c, 1)
        if (char == "\"") quoted = !quoted
        else if (!quoted && (char == " " || char == "\t")) { if (word != "") words[++n] = word; word = "" }
        else word = word char
      }
      if (word != "") words[++n] = word
      for (i = 1; i < n; i++) {
        base = tolower(words[i]); sub(/.*[\/\\]/, "", base)
        if (base == "claude" || base == "claude.exe") break
      }
      if (i + 2 <= n && words[i + 1] == "attach") { word = words[i + 2]; gsub(/\\/, "", word); print tolower(word) }
    }'
}

# Prints the sessions from sessions() that work in the worktree $1 or below it, separated by commas.
sessions_in() {
  printf '%s\n' "$2" | awk -F '\t' -v path="$1" '
    BEGIN { path = tolower(path) }
    tolower($1) == path || index(tolower($1), path "/") == 1 { out = out (out == "" ? "" : ", ") $2 }
    END { print out }'
}

# Refuses a worktree that can't go: one that something holds, that has uncommitted changes, whose
# branch other work lands on, or whose work isn't on its target yet: the target add recorded, or the
# default branch for a branch without one. A subagent's worktree has none either and is removed
# from the task worktree its work was merged into, so when this runs in a worktree other than the
# main checkout, the target is that worktree's branch.
check() {
  local path=$1 here=$2 work target all who landers
  # A lock means something else holds the worktree on purpose.
  if git -C "$main" worktree list --porcelain | awk -v path="$path" '
    /^worktree / { current = substr($0, 10) }
    current == path && /^locked/ { found = 1 }
    END { exit !found }'; then
    fail "$path is locked"
  fi
  # A session's task may still need the worktree, such as its plan before the first commit, and
  # Windows can't delete a folder a session is in.
  all=$(sessions) || fail "couldn't read Claude Code's sessions from claude agents --json"
  who=$(sessions_in "$path" "$all")
  [ -z "$who" ] || fail "$path has Claude Code sessions in it: $who. A session leaves with the ExitWorktree tool's keep action, and claude stop <id> stops a background one"
  [ -z "$(git -C "$path" status --porcelain)" ] || fail "uncommitted changes in $path"
  work=$(git -C "$path" symbolic-ref --short -q HEAD) || return 0
  # Deleting the branch would leave the tasks that land on it, such as parts of a feature, without
  # a target. git config finds nothing when no branch records one, and a branch deleted while
  # another process held the config can leave its entry behind.
  landers=$({ git -C "$main" config --get-regexp '^branch\..*\.target$' || true; } | awk -v work="$work" '
    $2 == work { sub(/^branch\./, "", $1); sub(/\.target$/, "", $1); print $1 }' |
    while IFS= read -r lander; do
      if git -C "$main" show-ref --verify --quiet "refs/heads/$lander"; then printf '%s\n' "$lander"; fi
    done | awk '{ out = out (NR > 1 ? ", " : "") $0 } END { print out }')
  [ -z "$landers" ] || fail "other work lands on $work: $landers"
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
  local all path who work target state changes
  all=$(sessions) || fail "couldn't read Claude Code's sessions from claude agents --json"
  git -C "$main" worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r path; do
    case $path in "$worktrees"/?*) ;; *) continue ;; esac
    who=$(sessions_in "$path" "$all")
    who=${who:+sessions: $who}
    who=${who:-no session}
    work=$(git -C "$path" symbolic-ref --short -q HEAD) || { printf '%s\tdetached\t%s\n' "$path" "$who"; continue; }
    target=$(target "$work")
    if on_target "$work" "$target"; then state=landed; else state="not landed"; fi
    if [ -z "$(git -C "$path" status --porcelain)" ]; then changes=clean; else changes="uncommitted changes"; fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$path" "$work" "$target" "$state" "$changes" "$who"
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

# Clears what finished tasks left, as worktrees.md describes. It stops sessions first, since
# claude agents leaves out a stopped session, which then no longer holds its worktree, so the same
# prune removes a landed worktree that a finished session sat in. A session stays in its task's
# worktree until the task is done, so a worktree with one in it is left, whatever the session's
# state.
prune() {
  local all idle shown trees path who work out
  command -v claude >/dev/null 2>&1 || fail "prune needs claude on PATH to see the sessions in each worktree"
  all=$(sessions) || fail "couldn't read Claude Code's sessions from claude agents --json, so prune left everything"
  # A status says the session's process runs, and idle leaves out one busy or waiting on the user.
  # The session running prune is left too, such as one whose turn ended while launch.sh runs in the
  # background. An attach counts for each session whose id starts with what it asks for or whose
  # name has it, as claude attach takes part of a name, so a match errs toward leaving a session
  # running. claude agents escapes quotes and backslashes in names.
  idle=$(printf '%s\n' "$all" | awk -F '\t' '$3 == "background" && $4 == "done" && $6 == "idle" &&
    $8 != ENVIRON["CLAUDE_CODE_SESSION_ID"]')
  if [ -n "$idle" ] && ! shown=$(attached); then
    echo "stopped no session, since prune couldn't read which ones a window shows"
  elif [ -n "$idle" ]; then
    out=$(printf '%s\n' "$idle" | SHOWN=$shown awk -F '\t' '
      BEGIN { count = split(ENVIRON["SHOWN"], arg, "\n") }
      {
        name = tolower($7)
        gsub(/["\\]/, "", name)
        for (i = 1; i <= count; i++)
          if (arg[i] != "" && (index(tolower($5), arg[i]) == 1 || index(tolower($8), arg[i]) == 1 ||
            index(name, arg[i]))) next
        print $5 "\t" $1 "\t" ($7 == "" ? $5 : $7)
      }' | while IFS=$'\t' read -r id cwd name; do
        if why=$(claude stop "$id" 2>&1); then
          echo "stopped $name in $cwd: claude attach $id reopens it"
        else
          echo "left $name in $cwd running: ${why%%$'\n'*}"
        fi
      done)
    if [ -n "$out" ]; then
      printf '%s\n' "$out"
      all=$(sessions) || fail "couldn't read Claude Code's sessions from claude agents --json, so prune left the worktrees"
    fi
  fi
  # remove, run from the main checkout, takes a subagent's worktree once its work is on the default
  # branch. git worktree prune forgets worktrees whose folders were deleted by hand.
  cd "$main"
  git worktree prune
  trees=$(git worktree list --porcelain | sed -n 's/^worktree //p')
  printf '%s\n' "$trees" | while IFS= read -r path; do
    [ "$path" = "$worktrees/${path##*/}" ] || continue
    who=$(sessions_in "$path" "$all")
    if [ -n "$who" ]; then
      echo "left $path: in use by $who"
    elif ! work=$(git -C "$path" symbolic-ref --short -q HEAD); then
      echo "left $path: detached"
    elif ! committed "$work"; then
      echo "left $path: $work's reflog shows no commit of its own"
    elif out=$(bash "$self" remove "$path" 2>&1); then
      printf '%s\n' "$out"
    else
      echo "left $path: ${out#worktree.sh: }"
    fi
  done
}

case "${1:-}" in
  add) [ $# -eq 3 ] || fail "usage: worktree.sh add <work-branch> <target-branch>"; add "$2" "$3" ;;
  target) [ $# -eq 2 ] || fail "usage: worktree.sh target <work-branch>"; target "$2" ;;
  list) [ $# -eq 1 ] || fail "usage: worktree.sh list"; list ;;
  remove) [ $# -eq 2 ] || fail "usage: worktree.sh remove <path>"; remove "$2" ;;
  prune) [ $# -eq 1 ] || fail "usage: worktree.sh prune"; prune ;;
  *) fail "usage: worktree.sh add <work-branch> <target-branch> | worktree.sh target <work-branch> | worktree.sh list | worktree.sh remove <path> | worktree.sh prune" ;;
esac
