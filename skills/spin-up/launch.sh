#!/usr/bin/env bash
# Starts a Claude Code background session for a task of its own in the current repository: adds the
# task's worktree on a new work branch that lands on the target, starts the session in the main
# checkout with the brief and where to work as its first prompt, and opens it where the user can
# watch: a tmux window when this runs inside tmux, otherwise a Windows Terminal window on a Windows
# desktop. Elsewhere it prints how to open it.
# Usage: launch.sh [--remote-control] <name> <target> <brief-file>
set -euo pipefail

remote_control=
if [ "${1:-}" = --remote-control ]; then
  remote_control=1
  shift
fi
if [ $# -ne 3 ]; then
  echo "usage: launch.sh [--remote-control] <name> <target> <brief-file>" >&2
  exit 2
fi
name=$1 target=$2 brief=$3
case $name in
  '' | -* | *[!a-z0-9-]*) echo "name must be lowercase letters, digits and hyphens, got: $name" >&2; exit 2 ;;
esac
[ -s "$brief" ] || { echo "brief file is missing or empty: $brief" >&2; exit 2; }

worktree_sh="$(cd "$(dirname "$0")/../.." && pwd)/worktree.sh"
worktree=$(bash "$worktree_sh" add "$name" "$target")
# Windows can't delete a folder a process runs in. The session runs where it is launched, and so
# does the background daemon the first launch starts, for as long as it runs. Launching from the
# main checkout lets the session leave its worktree and remove it when done.
cd "$(git worktree list --porcelain | sed -n '1s/^worktree //p')"

# Where to work goes after the brief, so a brief that starts with a slash command still runs it.
prompt=$(mktemp)
trap 'rm -f "$prompt"' EXIT
{
  cat "$brief"
  cat <<EOF

Work in the worktree $worktree, on the work branch $name that lands on $target. Enter it with the EnterWorktree tool's \`path\` before anything else.
EOF
} > "$prompt"

# Claude Code marks the processes a session starts as its children, and a child doesn't save its
# transcript. A launch from inside a session would pass these markers on.
markers=(CLAUDECODE CLAUDE_CODE_CHILD_SESSION CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID
  CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_MESSAGING_SOCKET CLAUDE_CODE_MESSAGING_TOKEN CLAUDE_PID)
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
    SPIN_UP_FLAGS="${flags[*]}" SPIN_UP_BRIEF=$(cygpath -w "$prompt") pwsh -NoProfile -NonInteractive -Command '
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
  bash "$worktree_sh" remove "$worktree" >/dev/null
  echo "the session didn't start, so $worktree is removed" >&2
  exit 1
fi
printf '%s\n' "$out"
echo "worktree: $worktree"

# Attach by id: `claude attach <name>` also matches other sessions whose task text mentions the
# name, such as briefs of sessions started together, and then refuses as ambiguous.
id=$(printf '%s\n' "$out" | awk '$1 == "backgrounded" { print $3; exit }')
if [ -z "$id" ]; then
  echo "Couldn't read the session's id above. Open it from: claude agents"
elif [ -n "${TMUX:-}" ]; then
  # A tmux window gets the tmux server's environment, not this script's.
  clean=()
  for marker in "${markers[@]}"; do clean+=(-u "$marker"); done
  tmux new-window -n "$name" -c "$PWD" env "${clean[@]}" claude attach "$id"
elif command -v wt.exe >/dev/null 2>&1 && [ -z "${SSH_CONNECTION:-}" ]; then
  wt.exe -d "$(cygpath -w "$PWD")" claude attach "$id"
else
  echo "Open it with: claude attach $id"
fi
