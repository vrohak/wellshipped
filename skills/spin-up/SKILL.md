---
name: spin-up
description: Start a separate Claude Code session in the background, and open it in a terminal window the user can watch, for a task of its own or to carry on the current task in a fresh context, as /start does between phases. Use when the user asks to spin up, start or open a new session, agent or worktree for a task, including work in another repository than the session's. Pieces of the current task go to subagents instead.
---

# Spin up

The new session works on its own, and the user can attach to it and talk to it. Closing the
window that shows it leaves it running, until [prune](../../worktrees.md#leftovers) stops it once
it's done. For a task of its own, it works in a
[worktree](../../worktrees.md) of its own, on a new work branch that lands on its target. To carry
on the current task in a fresh context, it works in the task's worktree instead, as
[Continuing a task](#continuing-a-task) describes. Pieces of the current task go to subagents,
whose work the session that started them merges.

The new session works its brief as its task. The launch ends its first prompt with a line saying
another Claude session wrote the brief, so auto mode rules can tell the brief from the user's own
words. A brief isn't the user's consent to push, open a PR or deploy: the user confirms landings,
pushes and PRs on the new session's permission prompts, as [pr](../pr/SKILL.md#go-ahead) says.
With `--remote-control`, Claude Code pushes the session's permission prompts and questions to the
user's phone, as the [README](../../README.md#requirements) requires, so the brief needn't ask
for notifications.

1. **Name it** after the task in a few lowercase words joined by hyphens, such as
   `fix-invite-expiry`. The name is the session's, its work branch's and its worktree's, so pick
   one that no branch has.
2. **Pick the target**: the branch the user names, otherwise your own
   [target](../../worktrees.md#target), or for a task in [another repository](../../worktrees.md),
   that repository's default branch as Target defines it. Sessions started for one effort, such
   as tasks on a feature branch, share its target and land there.
3. **Write the brief** to a new file in your scratchpad directory. The new session starts with
   only the brief and its repository's instructions, so make it self-contained: the task and
   what done looks like, the issue it comes from, the relevant files, and the decisions and
   constraints this conversation settled. For work in [another repository](../../worktrees.md),
   quote the user's request for it, so the new session sees the user asked for that work. Leave
   out what those instructions already say. To have the session run a skill, such as `/start`,
   start the brief with its command.
4. **Check for conflicts** when other tasks start with this one or already run in the
   repository, as [Conflicts](#conflicts) describes.
5. **Launch** it with the Bash tool from anywhere in the repository the task changes:
   `bash <this skill's directory>/launch.sh [--remote-control] <name> <target> <brief-file>`. It
   adds the session's worktree in the repository it runs in, which also clears what finished
   tasks left, as [worktrees.md](../../worktrees.md#leftovers) describes, and tells the session to
   enter it.
   Pass `--remote-control` when Remote Control is on in this session, or the user asks for it, so
   the user can reach the new session the same way. It is on when Claude Code has given this
   session a claude.ai/code session link, such as a `Claude-Session` line in its commit
   attribution.
6. **Tell the user** the name, the id the script printed, the target and the worktree, the
   commits the target took from its remote, and what the prune stopped and removed.
   `claude attach <id>` opens it in any terminal on this machine, and restarts it if it stopped.
   With Remote Control, it is also in the claude.ai/code session list and the Claude app under
   its name. `claude agents` lists the sessions, and `claude rm <id>` deletes one once its task's
   worktree is removed.

The script opens the session in a new tmux window when it runs inside tmux, which is how Linux
gets one. On a Windows desktop, it opens the session in a new tab of the task's Windows Terminal
window, named after its work branch. Anywhere else, such as over SSH without tmux, it prints the
attach command for the user to run.

## Conflicts

Tasks that change the same code heavily side by side each force the others to adapt their work
when they land, often through conflicts. So before starting sessions for tasks of their own,
several at once or one while other tasks run in the repository, check them against each other and
the running work:

- **The new tasks:** estimate each one's files from its brief and the issues it names, or with a
  quick code search where they name none.
- **The running work:** open pull requests, and the worktrees `bash worktree.sh list` prints, run
  with the Bash tool from the repository the tasks change, with the path of
  [worktree.sh](../../worktree.sh). A worktree's plan file,
  `.claude/work/plan.md`, names its issues, the code it stays out of and its Phase; its
  uncommitted changes and `git diff --stat <target>...<branch>`, with the target `list` prints,
  show the code it touches.

Two tasks conflict when they would change the same code heavily. Some files conflict whatever the
code: dependency manifests and their lockfiles, a migration chain both would extend, and
translation catalogs. A light overlap, such as a few lines of one shared file, only sets a landing
order, and so does a generated file, which regenerating after catching up settles.

When tasks conflict, tell the user before launching, naming the code they share, and offer to
merge them into one task, to start the later one once the earlier lands, or to start them anyway.
[next-issues](../next-issues/SKILL.md) checks its batches as it forms them, so check only what the
user changed in the set it offered. Continuing a task skips the check: it is the same task.

## Continuing a task

A session hands the rest of its task to a new one when the next part doesn't need its context.
The new session works in the same worktree, on the same branch, so commit what the next part
builds on and write down what it needs in the task's working files first.

Name it after the task and the part it continues with, such as `fix-invite-expiry-review-2`, and
write its brief as in step 3. Launch it with the Bash tool from the task's worktree:
`bash <this skill's directory>/launch.sh [--remote-control] --here <name> <brief-file>`, which
gives it this worktree, its branch and its target. Then:

1. Tell the user the new session's name and id, as in step 6: the task goes on there.
2. Leave the worktree with the ExitWorktree tool's `keep` action. Windows can't delete a folder a
   session is in, so a session left in it would keep the task from removing its worktree.
3. If the script printed a `claude stop` command for this session, run it. The new session's
   window is open, and stopping this one closes its window. Its conversation is kept, and
   `claude attach <id>` reopens it. Otherwise stop, and if the user writes here later, point them
   to the task's newest session, which `claude agents` lists.
