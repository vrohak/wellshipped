---
name: implement
description: Build a planned change, check it against the plan, then sweep the codebase for what the change made unnecessary. /ship runs it.
disable-model-invocation: true
---

# Implement

Build from the plan file `.claude/work/plan.md` (format:
[plan-template.md](../planning/plan-template.md)), or from the request in the conversation when
there is none. Seats follow [roles.md](../../models/roles.md).

When a decision comes up that the plan doesn't settle, follow the Questions section of
[ship](../ship/SKILL.md) if ship is running this skill; otherwise ask the user.

## Build

The author writes the code, as [The author](../ship/SKILL.md#the-author) in ship describes: one
author keeps a change coherent. Start one if the task has none.

Fan out only for pieces that share no files, such as separate packages, or for one mechanical
edit across many files. The author names the pieces and commits the work so far, since a worktree
starts from the last commit. This session then starts one writer per piece on the
`implement writers` role, each in its own worktree, and the author merges their results.

The author updates the tests and docs the change affects, runs the project's checks and fixes
what the change broke. In the plan file, it records each with the reason: a failure the change
didn't cause under Left to fix; a check that can't run under Verification, and also under Left to
fix when the repo itself keeps it from running, such as a broken harness. Never weaken a test to
make it pass. Before it hands the change back, it checks the diff against each acceptance
criterion and decision in the plan and finishes what the diff misses.

## Sweep

Find what the change made unnecessary or stale anywhere in the repo, not only in the diff. Start
read-only seats on the `implement checkers` role in one message, one per area:

- **Code**: dead functions, exports, types, branches, flags, dependencies, compatibility paths.
- **Tests**: tests of removed behavior, duplicate coverage, fixtures nothing uses.
- **Docs, specs and comments** that describe the old behavior or restate the new code.
- **Features** the plan's decisions made redundant.

When the change stays in one part of the codebase, one seat covers all four areas. Each finding
needs `file:line` and evidence, such as a search that finds no remaining references. Send the
findings to the author, which checks each one, applies the ones that hold up within the task and
runs the project's checks again, as in Build. Removing a user-facing feature is a decision for
the user. The author records findings outside the task under Left to fix in the plan file.
