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

Send the build to the author, which builds as its brief, [AUTHOR.md](../ship/AUTHOR.md), says.
If the task has none, start one as [The author](../ship/SKILL.md#the-author) in ship describes.

When the author hands out pieces, start one writer per piece on the `implement writers` role, each
in its own worktree with the author's description of its piece, and send the author their
branches to merge.

## Sweep

Find what the change made unnecessary or stale anywhere in the repo, not only in the diff. Start
read-only seats on the `implement checkers` role in one message, one per area:

- **Code**: dead functions, exports, types, branches, flags, dependencies, compatibility paths.
- **Tests**: tests of removed behavior, duplicate coverage, fixtures nothing uses.
- **Docs, specs and comments** that describe the old behavior or restate the new code.
- **Features** the plan's decisions made redundant.

When the change stays in one part of the codebase, one seat covers all four areas. Each finding
needs `file:line` and evidence, such as a search that finds no remaining references. Send the
findings to the author.
