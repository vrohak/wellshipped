# Worktrees

Sessions change a repo only in a task's worktree: a linked worktree of its own for each task,
under `.claude/worktrees/` of the main checkout and named after the task's work branch. A task
adds its worktree before its first change and removes it when it is
[done](#when-a-task-is-done). Worktrees aren't reused: installing dependencies in a new one takes
well under a minute from the package managers' caches, and a new one never carries a previous
task's state, such as old env files.

A session changes only the repository it started in, since the EnterWorktree tool accepts only
that repository's worktrees. Work in another repository, such as this plugin from a project's
session, starts in a session launched in that repository with [spin-up](skills/spin-up/SKILL.md),
which adds the worktree there. A session launches it only when the user asked for that work: the
new session works its brief as its task and lands it, so it would build and land a change the user
never asked for, such as one to this plugin, which steers every later session. Other work a
session finds there goes to the user as a follow-up, as `/start` does with work outside its task. The
launching session goes on with its own task, and when that task depends on the other work, it
tells the user so instead of going on as if that work were done.

A checkout that work lands on, such as the main checkout, stays clean: a landing updates its files
and is refused while it has uncommitted changes. Sessions never write in the main checkout.

Auto mode refuses a change when it can't tell where the change writes, such as a Bash heredoc, a
Python edit script or `git -C "$(…)"`, even where other instructions suggest those. So edit files
with Edit or Write, run git as plain commands in the worktree, one at a time, and write a script to
a file with Write, such as in `.claude/work/`, before running it.

A subagent works where it is started and leaves landing to the session that started it. One that
works in a worktree of its own, which Claude Code adds beside the task worktrees, leaves removing
it to that session too.

## Target

Each task works on its own branch and lands it on its target: the branch the user names, otherwise
the branch checked out where the session started, or the default branch where none is. The target
is recorded as `branch.<work branch>.target` in git config; a work branch without one lands on the
default branch. The default branch is the one `origin/HEAD` points to, or the main checkout's
branch when there is no `origin/HEAD`. A session keeps its target for its later tasks unless the
user names another.

## Adding a worktree

A session that starts on a work branch in a task's worktree, or in a worktree Claude Code made for
it, carries on there, and one given a task's worktree enters it with the EnterWorktree tool's
`path`. Any other session adds one before its first change to the repo or its first working file:

1. Name the work branch after the task, in a few lowercase words joined by hyphens.
2. Run `bash worktree.sh add <work branch> <target>` with the Bash tool from anywhere in the repo,
   with the path of the `worktree.sh` beside this file. It catches the target up with its remote,
   as [Catching up](#catching-up) describes, creates the work branch from the target in a new
   worktree, copies the git-ignored files `.worktreeinclude` names, such as env files, and prints
   the worktree's path. It names each file it copied, so sessions working there don't need to look
   for those files. Then it clears what finished tasks left, as [Leftovers](#leftovers) describes.
3. Move into it with the EnterWorktree tool's `path`.

Then install dependencies with the project's install commands before running anything.

### Catching up

A task starts from the latest work on its target, wherever that work was made, such as a pull
request merged on GitHub, which never reaches a machine's local target otherwise. So `add`
fetches the remote branch the target tracks, and when the target only lacks commits from it,
fast-forwards the target to them, along with the files of a checkout that has the target checked
out. It names the commits it took; tell the user. A target ahead of its remote, such as one with
landings not pushed yet, stays as it is, and one without a remote branch isn't fetched. When the
fetch fails, such as offline, `add` warns and catches up only with what was fetched before.

`add` never starts a task from a target it knows is behind. It fails and names the commits when
the target and its remote branch have each moved on, when the commits would overwrite uncommitted
changes in a checkout that has the target checked out, and when the target has a
`.worktree-no-pull` file committed at the repository's root, where `add` never takes commits
from the remote, even ones that remove the file. That file goes in a repository whose own rules
say commits from its remote must never arrive unseen. Show the user the commits and leave the
target as it is: whether and how to take them is the user's call.

## Working files

A task's working files, such as its plan, reviews and verification evidence, go in `.claude/work/`
at the root of its worktree. A worktree holds one task, so everything there is that task's.
`worktree.sh` keeps the folder out of git, and it goes with the worktree. Files the user asks to
keep go where the user says.

## When a task is done

A task is done once its work has landed and nothing waits on it. Work has landed when merging it
into the task's target, or into the remote branch the target tracks, would change nothing, so a
squash-merged pull request counts. Something waits on it while the landed change still needs the
user's go-ahead to push it, the CI that push runs, or an answer that would change it. Work that
comes up while it waits goes on the same branch and lands again. Offering optional follow-ups,
such as "want me to…?", isn't waiting. A task without commits is done only when the user says so.

Once its task is done, a session removes the task's worktree rather than keeping it in case
something comes up: later work, such as a fix the user asks for after the report, is a new task
in a new worktree. So a session stays in its task's worktree only while the task isn't done.

## Removing a worktree

Leave the worktree with the ExitWorktree tool's `keep` action and run `bash worktree.sh remove
<path>` with the Bash tool: it deletes the worktree with everything in it, and its branch. It
refuses while a Claude Code session is in the worktree, while it has uncommitted changes or work
that hasn't landed on the task's target, or while other work lands on its branch.

Remove a subagent's worktree the same way once its work is merged, running the script from the
worktree it was merged into: a subagent's worktree has no target, so its work must have landed on
that worktree's branch. To remove a worktree whose work was dropped, such as a task the user
dropped or a subagent's work that wasn't merged as it is, detach it and delete its branch with
`git branch -D` first.

Claude Code offers to remove a worktree it made, working files included, when the session ends.

## Leftovers

`worktree.sh add` runs `worktree.sh prune`, so what finished tasks left goes whenever new work
starts, whether or not the repo has a project board.

Prune first stops each background session on the machine, in any repository, whose state in
`claude agents` is done and that no window shows. A window that shows a session runs
`claude attach` for it, as the windows [spin-up](skills/spin-up/SKILL.md) opens do, so a done
session without one is usually finished and unwatched, such as one whose window the user closed.
Left running, it would keep using memory for hours or days, since Claude Code's own idle stop is
slow and skips a session that watches its report page for comments. Prune never stops a session
that is working, waits on the user or is interactive, and stops none while it can't read a
`claude` process's command line, such as an elevated window's. Stopping keeps the conversation,
and `claude attach <id>` reopens it; until then, comments on its report page and Remote Control
don't reach it. A window counts only for the session its `claude attach` names: one the user
opened from the agent view, of `claude agents` or with ← in a window, has no `claude attach` of
its own, so prune can stop it while the user reads it.

Then prune removes each task or subagent worktree that `remove` would take from the main
checkout, but never one with a running session in it, since its task isn't done; one whose branch
never had a commit, which looks landed too, such as one whose session hasn't entered it yet or a
plan stopped before building; or a detached one. A session that was stopped, by prune or
`claude stop`, no longer holds its worktree. So the same prune removes a landed worktree that a
session it stopped sat in, and a landed task whose session the user stopped while it waited
loses its working files and branch; its commit stays on the target. Tell the user what prune
stopped and removed.
