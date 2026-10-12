# Worktree slots

Sessions change a repo only in a slot: a linked worktree named `slot-<n>` under
`.claude/worktrees/` of the main checkout. A task holds a slot from its first change until it is
done, then releases it to the next task, which finds its dependencies and build caches already
there. A repo has as many slots as it has had tasks running at once.

A checkout that work lands on, such as the main checkout, stays clean: a landing updates its files
and is refused while it has uncommitted changes. Sessions never write in the main checkout.

A subagent works where it is started and leaves landing to the session that started it.

## Target

Each task works on its own branch and lands it on its target: the branch the user names, otherwise
the branch checked out where the session started, or the default branch where none is. The target
is recorded as `branch.<work branch>.target` in git config; a work branch without one lands on the
default branch. A session keeps its target for its later tasks unless the user names another.

## Taking a slot

A session that starts on a work branch in a slot, or in a worktree Claude Code made for it, carries
on there. Any other session takes a slot before its first change to the repo or its first working
file:

1. Name the work branch after the task, in a few lowercase words joined by hyphens.
2. Run `bash slot.sh take <work branch> <target>` from anywhere in the repo, with the path of the
   `slot.sh` beside this file. It takes a free slot, preferring the one it runs from, or creates
   one when every slot is busy, checks out the work branch there from the target and prints the
   slot's path.
3. Move into the slot with the EnterWorktree tool's `path`, unless it is the slot you are in.

In a slot, bring dependencies up to date with the project's install commands before running
anything. A slot that has them takes seconds.

A slot is free when it is unlocked, has no branch checked out and has no uncommitted changes.
Taking one locks it, with the work branch in the lock's reason, which `git worktree list` shows.
Claude Code's own worktrees beside the slots are never taken.

## Working files

A task's working files, such as its plan, reviews and verification evidence, go in `.claude/work/`
at the root of its slot. A slot holds one task, so everything there is that task's. `slot.sh` keeps
the folder out of git and deletes it on release. Files the user asks to keep go where the user
says.

## Releasing a slot

A task keeps its slot and its work branch until it is done, which for a task without commits is
when the user says so. Work that comes up before then, such as a fix the user asks for after the
landing, goes on the same branch and lands again. Then run `bash slot.sh release` in the slot: it
leaves the work branch, which has landed, deletes the working files, so the slot's next task can't
take a finished plan as current, and unlocks the slot. It refuses while the slot has uncommitted
changes or while the work hasn't landed. To release a slot whose work the user dropped, detach it
at the target and delete the branch with `git branch -D` first.

Once released, the slot can go to another task at any time, so a session's next task takes a slot
again. A worktree Claude Code made isn't released: Claude Code offers to remove it, working files
included, when the session ends.
