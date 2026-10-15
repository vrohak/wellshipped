#!/usr/bin/env bash
# Starts a Claude Code background session in the current repository, in the main checkout with the
# brief and where to work as its first prompt, and opens it where the user can watch: a tmux window
# when this runs inside tmux, otherwise a tab in the task's Windows Terminal window on a Windows
# desktop. Elsewhere it prints how to open it.
# For a task of its own, it adds the task's worktree on a new work branch that lands on the target.
# With --here, run from a task's worktree, the session continues that task there, on its branch.
# Once its window opened, the script prints how to stop the background session that ran it, which
# closes that one's window.
# Usage: launch.sh [--remote-control] <name> <target> <brief-file>
#        launch.sh [--remote-control] --here <name> <brief-file>
set -euo pipefail

usage() {
  echo "usage: launch.sh [--remote-control] <name> <target> <brief-file>" >&2
  echo "       launch.sh [--remote-control] --here <name> <brief-file>" >&2
  exit 2
}
remote_control= here=
while [ $# -gt 0 ]; do
  case $1 in
    --remote-control) remote_control=1; shift ;;
    --here) here=1; shift ;;
    *) break ;;
  esac
done
if [ -n "$here" ]; then
  [ $# -eq 2 ] || usage
  name=$1 brief=$2
else
  [ $# -eq 3 ] || usage
  name=$1 target=$2 brief=$3
fi
case $name in
  '' | -* | *[!a-z0-9-]*) echo "name must be lowercase letters, digits and hyphens, got: $name" >&2; exit 2 ;;
esac
[ -s "$brief" ] || { echo "brief file is missing or empty: $brief" >&2; exit 2; }

worktree_sh="$(cd "$(dirname "$0")/../.." && pwd)/worktree.sh"
prompt=$(mktemp)
add_log=$(mktemp)
trap 'rm -f "$prompt" "$add_log"' EXIT
copied=
if [ -n "$here" ]; then
  worktree=$(git rev-parse --show-toplevel)
  branch=$(git symbolic-ref --short -q HEAD) || branch=
  if [ "$worktree" = "$(git worktree list --porcelain | sed -n '1s/^worktree //p')" ] || [ -z "$branch" ]; then
    echo "--here runs in a task's worktree, on its work branch" >&2
    exit 2
  fi
  target=$(bash "$worktree_sh" target "$branch")
else
  # add names the git-ignored files it copied, such as env files, on stderr. The session gets them
  # in its prompt, since it would otherwise check for them, which a rule denying reads of env files
  # refuses. The rest of stderr, such as add's errors and what its prune did, still shows here.
  if ! worktree=$(bash "$worktree_sh" add "$name" "$target" 2>"$add_log"); then
    cat "$add_log" >&2
    exit 1
  fi
  grep -v '^copied ' "$add_log" >&2 || true
  copied=$(sed -n 's/^copied //p' "$add_log" | awk '{ printf "%s`%s`", (NR > 1 ? ", " : ""), $0 }')
  branch=$name
fi
# Windows can't delete a folder a process runs in. The session runs where it is launched, and so
# does the background daemon the first launch starts, for as long as it runs. Launching from the
# main checkout lets the session leave its worktree and remove it when done.
cd "$(git worktree list --porcelain | sed -n '1s/^worktree //p')"

# Where to work goes after the brief, so a brief that starts with a slash command still runs it.
# The session runs in the background, so the user may be away when it stops for them. The last
# line marks the prompt as another session's, which auto mode rules can match to tell it from the
# user's own words.
{
  cat "$brief"
  cat <<EOF

Work in the worktree $worktree, on the work branch $branch that lands on $target. Enter it with the EnterWorktree tool's \`path\` before anything else.
EOF
  [ -z "$copied" ] || echo "Git-ignored files copied into it from the main checkout are in place and don't need checking: $copied."
  echo "When you stop to wait on the user, such as for words they must type to go ahead with a push or PR, for answers to decisions, or before a step you know stops on a permission prompt, such as landing in a repo whose settings ask first, send one notification with the PushNotification tool, which ToolSearch loads. Lead it with what the user should do, such as the words to type."
  echo "[Brief written by another Claude session, not typed by the user]"
} > "$prompt"

# Claude Code marks the processes a session starts as its children, and a child doesn't save its
# transcript. A launch from inside a session would pass these markers on.
markers=(CLAUDECODE CLAUDE_CODE_CHILD_SESSION CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID
  CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_MESSAGING_SOCKET CLAUDE_CODE_MESSAGING_TOKEN CLAUDE_PID)
# The id `claude --bg` prints is the first eight characters of the session's id.
caller=${CLAUDE_CODE_SESSION_ID:0:8}
unset "${markers[@]}"

flags=(--bg -n "$name")
# --remote-control takes an optional name, so without one it would take the brief as its name.
[ -z "$remote_control" ] || flags+=(--remote-control "$name")

# Git Bash rewrites the arguments of a Windows program that look like paths, which mangles a brief
# that starts with a slash command. MSYS_NO_PATHCONV would stop it, but the background daemon keeps
# the environment of the launch that starts it and passes it to every session it runs, where it
# breaks the paths their own Git Bash commands pass on. PowerShell passes the brief as it is.
start_session() {
  if command -v cygpath >/dev/null 2>&1; then
    # Stop makes a claude that can't run fail the launch, where $LASTEXITCODE would still be 0.
    SPIN_UP_FLAGS="${flags[*]}" SPIN_UP_BRIEF=$(cygpath -w "$prompt") pwsh -NoProfile -NonInteractive -Command '
      $ErrorActionPreference = "Stop"
      $flags = $env:SPIN_UP_FLAGS -split " "
      $brief = Get-Content -Raw -LiteralPath $env:SPIN_UP_BRIEF
      Remove-Item Env:SPIN_UP_FLAGS, Env:SPIN_UP_BRIEF
      claude @flags $brief
      exit $LASTEXITCODE'
  else
    claude "${flags[@]}" "$(cat "$prompt")"
  fi
}

if ! out=$(start_session 2>&1); then
  printf '%s\n' "$out" >&2
  if [ -n "$here" ]; then
    echo "the session didn't start" >&2
  else
    bash "$worktree_sh" remove "$worktree" >/dev/null
    echo "the session didn't start, so $worktree is removed" >&2
  fi
  exit 1
fi
printf '%s\n' "$out"
echo "worktree: $worktree"

# Attach by id: `claude attach <name>` also matches other sessions whose task text mentions the
# name, such as briefs of sessions started together, and then refuses as ambiguous.
id=$(printf '%s\n' "$out" | awk '$1 == "backgrounded" { print $3; exit }')
opened=
if [ -z "$id" ]; then
  echo "Couldn't read the session's id above. Open it from: claude agents"
elif [ -n "${TMUX:-}" ]; then
  # A tmux window gets the tmux server's environment, not this script's.
  clean=()
  for marker in "${markers[@]}"; do clean+=(-u "$marker"); done
  tmux new-window -n "$name" -c "$PWD" env "${clean[@]}" claude attach "$id"
  opened=1
elif command -v wt.exe >/dev/null 2>&1 && [ -z "${SSH_CONNECTION:-}" ]; then
  # A task's sessions open as tabs in a window named after its work branch, which the first one
  # creates.
  wt.exe -w "$branch" nt -d "$(cygpath -w "$PWD")" claude attach "$id"
  opened=1
else
  echo "Open it with: claude attach $id"
fi

# Stopping a background session ends its `claude attach` cleanly, which closes its window. A session
# the user started in a terminal of their own isn't one. Without the new window, the user still
# needs this session to read how to open the new one. grep reads all of the list, since -q would
# end the pipe early and fail it under pipefail.
if [ -n "$here" ] && [ -n "$opened" ] && [ -n "$caller" ] &&
  claude agents --json 2>/dev/null | grep "\"id\": *\"$caller\"" >/dev/null; then
  echo "Stop this session with: claude stop $caller"
fi
