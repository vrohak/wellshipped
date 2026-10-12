---
name: worktree-session
description: Start a separate Claude Code session in a new git worktree to work on a task, and open it in a terminal window the user can watch. Use when the user asks to spin up, start or open a new session or worktree for a task, or for a `claude -w` session.
---

# Worktree session

The new session is a Claude Code background session in its own worktree of the main checkout.
Closing the window that shows it leaves it running.

1. **Name it** after the task in a few lowercase words joined by hyphens, such as
   `fix-invite-expiry`. The name is the worktree's, the branch's and the session's, so pick one
   that `git worktree list` doesn't already show.
2. **Write the brief** to a new file in your scratchpad directory. The new session starts with
   only the brief and the repository's instructions, so make it self-contained: the task and
   what done looks like, the issue it comes from, the relevant files, and the decisions and
   constraints this conversation settled. Leave out what the repository's instructions already
   say. To have the session run a skill, such as `/ship`, start the brief with its command.
   Unless Claude Code's `worktree.baseRef` setting is `"head"`, the worktree branches from the
   remote default branch, so tell the user when the task needs commits that aren't pushed.
3. **Launch** it from anywhere in the repository with
   `bash <this skill's directory>/launch.sh <name> <brief-file>`.
4. **Tell the user** the name, the id the script printed, and where the session opened.
   `claude attach <id>` opens it in any terminal on this machine, and restarts it if it stopped
   after an hour unattended or a reboot. `claude agents` lists the sessions, and `claude rm <id>`
   deletes one and its worktree once its work has landed.

The script opens the session in a new tmux window when it runs inside tmux, which is how Linux
gets one, and in a new Windows Terminal window on a Windows desktop. Anywhere else, such as over
SSH without tmux, it prints the attach command for the user to run.
