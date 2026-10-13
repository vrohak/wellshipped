---
name: spin-up
description: Start a separate Claude Code session in the background for a task of its own, and open it in a terminal window the user can watch. Use when the user asks to spin up, start or open a new session, agent or worktree for a task. Pieces of the current task go to subagents instead.
---

# Spin up

The new session works on its own: in a [worktree](../../worktrees.md) of its own, on a new work
branch that lands on its target, and the user can attach to it and talk to it. Closing the window
that shows it leaves it running. Pieces of the current task go to subagents instead, whose work
the session that started them merges.

1. **Name it** after the task in a few lowercase words joined by hyphens, such as
   `fix-invite-expiry`. The name is the session's, its work branch's and its worktree's, so pick
   one that no branch has.
2. **Pick the target**: the branch the user names, otherwise your own
   [target](../../worktrees.md#target). Sessions started for one effort, such as tasks on a
   feature branch, share its target and land there.
3. **Write the brief** to a new file in your scratchpad directory. The new session starts with
   only the brief and the repository's instructions, so make it self-contained: the task and
   what done looks like, the issue it comes from, the relevant files, and the decisions and
   constraints this conversation settled. Leave out what the repository's instructions already
   say. To have the session run a skill, such as `/ship`, start the brief with its command.
4. **Launch** it from anywhere in the repository with
   `bash <this skill's directory>/launch.sh [--remote-control] <name> <target> <brief-file>`. It
   adds the session's worktree and tells the session to enter it. Pass `--remote-control` when
   Remote Control is on in this session, or the user asks for it, so the user can reach the new
   session the same way. It is on when Claude Code has given this session a claude.ai/code
   session link, such as a `Claude-Session` line in its commit attribution.
5. **Tell the user** the name, the id the script printed, the target and the worktree.
   `claude attach <id>` opens it in any terminal on this machine, and restarts it if it stopped
   after an hour unattended or a reboot. With Remote Control, it is also in the claude.ai/code
   session list and the Claude app under its name. `claude agents` lists the sessions, and
   `claude rm <id>` deletes one once it has removed its worktree.

The script opens the session in a new tmux window when it runs inside tmux, which is how Linux
gets one, and in a new Windows Terminal window on a Windows desktop. Anywhere else, such as over
SSH without tmux, it prints the attach command for the user to run.
