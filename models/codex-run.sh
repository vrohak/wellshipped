#!/usr/bin/env bash
# Runs one GPT seat (see roles.md) through Codex CLI and writes its final message to <output-file>.
# Usage: codex-run.sh <read-only|scratch> <workdir> <prompt-file> <output-file>
# GPT never changes real files: `read-only` cannot write at all, and `scratch` can write only inside
# a <workdir> under the temp directory. Codex's own transcript goes to a temp file, kept only when the
# run fails, so it never lands next to <output-file> where a reader of the seat's answers would find it.
set -euo pipefail

if [ $# -ne 4 ]; then
  echo "usage: codex-run.sh <read-only|scratch> <workdir> <prompt-file> <output-file>" >&2
  exit 2
fi
mode=$1 workdir=$2 prompt=$3 out=$4
tmp=${TMPDIR:-${TEMP:-/tmp}}

canonical() {
  (cd "$1" && if command -v cygpath >/dev/null 2>&1; then cygpath -m "$(pwd -P)"; else pwd -P; fi) |
    tr '[:upper:]' '[:lower:]'
}

case $mode in
  read-only) sandbox=read-only ;;
  scratch)
    sandbox=workspace-write
    temp_root=$(canonical "$tmp")
    case "$(canonical "$workdir")/" in
      "$temp_root"/*) ;;
      *) echo "scratch workdir must be under $temp_root, got: $workdir" >&2; exit 2 ;;
    esac
    ;;
  *) echo "mode must be read-only or scratch, got: $mode" >&2; exit 2 ;;
esac

codex=codex
if ! command -v codex >/dev/null 2>&1; then
  # Windows installs the CLI here, but a shell started before the install may not have it on PATH.
  codex=
  if [ -n "${LOCALAPPDATA:-}" ] && command -v cygpath >/dev/null 2>&1; then
    codex="$(cygpath -u "$LOCALAPPDATA")/Programs/OpenAI/Codex/bin/codex.exe"
  fi
  [ -n "$codex" ] && [ -x "$codex" ] || { echo "Codex CLI not found" >&2; exit 127; }
fi

log=$(mktemp "$tmp/codex-run.XXXXXX")

# A seat gets only the shell and file edits, which the sandbox confines. Ignoring the user's config drops
# its MCP servers and plugins, and the disabled features cover the default-on tools that act outside
# the sandbox: ChatGPT apps on the account, computer use and the browser. Auth still comes from
# CODEX_HOME. The Windows sandbox mode is pinned because the ignored config was what set it.
# The timeout turns a hung seat into a failure, so the skill falls back to Opus.
if ! timeout 60m "$codex" exec --ignore-user-config -c 'windows.sandbox="elevated"' \
  --disable apps --disable plugins --disable computer_use --disable browser_use \
  -m gpt-6.3-astra -c 'model_reasoning_effort="xhigh"' -s "$sandbox" --ephemeral \
  --skip-git-repo-check -C "$workdir" -o "$out" - <"$prompt" >"$log" 2>&1; then
  echo "codex exec failed or timed out; last lines of $log:" >&2
  tail -n 20 "$log" >&2
  exit 1
fi
if [ ! -s "$out" ]; then
  echo "codex exec wrote no final message; see $log" >&2
  exit 1
fi
rm -f "$log"
echo "done: $out"
