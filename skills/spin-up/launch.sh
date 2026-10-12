#!/usr/bin/env bash
# Starts a Claude Code background session in a worktree slot of the current repository, on a new
# work branch that lands on the target, with the brief as its first prompt, and opens it where the
# user can watch: a tmux window when this runs inside tmux, otherwise a Windows Terminal window on
# a Windows desktop. Elsewhere it prints how to open it.
# Usage: launch.sh <name> <target> <brief-file>
set -euo pipefail

if [ $# -ne 3 ]; then
  echo "usage: launch.sh <name> <target> <brief-file>" >&2
  exit 2
fi
name=$1 target=$2 brief=$3
case $name in
  '' | -* | *[!a-z0-9-]*) echo "name must be lowercase letters, digits and hyphens, got: $name" >&2; exit 2 ;;
esac
[ -s "$brief" ] || { echo "brief file is missing or empty: $brief" >&2; exit 2; }

slot_sh="$(cd "$(dirname "$0")/../.." && pwd)/slot.sh"
slot=$(bash "$slot_sh" take "$name" "$target")
cd "$slot"

# Claude Code marks the processes a session starts as its children, and a child doesn't save its
# transcript. A launch from inside a session would pass these markers on.
markers=(CLAUDECODE CLAUDE_CODE_CHILD_SESSION CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID
  CLAUDE_CODE_SESSION_ATTENDED CLAUDE_CODE_MESSAGING_SOCKET CLAUDE_CODE_MESSAGING_TOKEN CLAUDE_PID)
unset "${markers[@]}"

# Git Bash would rewrite a brief that starts with a slash command into a Windows path.
if ! MSYS_NO_PATHCONV=1 claude --bg -n "$name" "$(cat "$brief")"; then
  bash "$slot_sh" release >/dev/null
  echo "the session didn't start; $slot is free again" >&2
  exit 1
fi
echo "slot: $slot"

if [ -n "${TMUX:-}" ]; then
  # A tmux window gets the tmux server's environment, not this script's.
  clean=()
  for marker in "${markers[@]}"; do clean+=(-u "$marker"); done
  tmux new-window -n "$name" -c "$slot" env "${clean[@]}" claude attach "$name"
elif command -v wt.exe >/dev/null 2>&1 && [ -z "${SSH_CONNECTION:-}" ]; then
  wt.exe -d "$(cygpath -w "$slot")" claude attach "$name"
else
  echo "Open it with: claude attach $name"
fi
