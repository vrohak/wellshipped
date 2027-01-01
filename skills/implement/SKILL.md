---
name: implement
description: Build a planned change and check it against the plan. /start runs it.
disable-model-invocation: true
---

# Implement

Build from the plan file `.claude/work/plan.md` (format:
[plan-template.md](../start/plan-template.md)), or from the request in the conversation when
there is none. Seats follow [roles.md](../../models/roles.md).

When a decision comes up that the plan doesn't settle, follow the Questions section of
[start](../start/SKILL.md) if `/start` is running this skill; otherwise ask the user.

## Build

Write the code in this session: one author keeps a change coherent. Fan out only for pieces that
share no files, such as separate packages, or for one mechanical edit across many files. Writers
run on the `implement writers` role, each in its own worktree. Commit the work so far before
starting them, since a worktree starts from the last commit, and merge their results here.

Update the tests and docs the change affects. Run the project's checks and fix what the change
broke. In the plan file, record each with the reason: a failure the change didn't cause under
Left to fix; a check that can't run under Verification, and also under Left to fix when the repo
itself keeps it from running, such as a broken harness. Never weaken a test to make it pass.

To show that a test fails without the change, commit the work as a checkpoint, since restoring
over uncommitted work loses it. Put the old code back with
`git restore --source=<commit before the change> -- <files>`, leaving the test out, run the test,
then bring the change back with `git restore -- <files>`. Don't write the old code from
`git show` through PowerShell, which rewrites its line breaks, or set the change aside with
`git stash`, whose stack every worktree of the repo shares.

Then check the diff against each acceptance criterion and decision in the plan, and finish what
it misses.
