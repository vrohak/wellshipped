---
name: implement
description: Build a planned change, check it against the plan, then sweep the codebase for what the change made unnecessary. Use for /implement; /ship runs it.
disable-model-invocation: true
---

# Implement

Build from the plan file `.claude/work/<task>/plan.md` (format:
[plan-template.md](../planning/plan-template.md)), or from the request in the conversation when
there is none. Seats follow [roles.md](../../models/roles.md).

When a decision comes up that the plan doesn't settle, follow the Questions section of
[ship](../ship/SKILL.md) if ship is running this skill; otherwise ask the user.

## Build

Write the code in this session: one author keeps a change coherent. Fan out only for pieces that
share no files, such as separate packages, or for one mechanical edit across many files. Writers
run on the `implement writers` role, each in its own worktree. Commit the work so far before
starting them, since a worktree starts from the last commit, and merge their results here.

Update tests and docs with the change, as the project's instructions say. Run the project's
checks and fix what the change broke. In the plan file, record each with the reason: a failure
the change didn't cause under Out-of-scope findings; a check that can't run under Verification,
and also under Out-of-scope findings when the repo itself keeps it from running, such as a broken
harness. Never weaken a test to make it pass.

## Check coverage

Start one read-only seat on the `implement checkers` role with the plan file, the repo and the
change so far: `git diff <Base>` under ship, otherwise `git diff HEAD`, plus untracked files. It reports acceptance criteria and decisions the diff misses or gets wrong, and
changes the plan didn't ask for. Fix what holds up.

## Sweep

Find what the change made unnecessary or stale anywhere in the repo, not only in the diff. Start
read-only seats on the `implement checkers` role in one message, one per area:

- **Code**: dead functions, exports, types, branches, flags, dependencies, compatibility paths.
- **Tests**: tests of removed behavior, duplicate coverage, fixtures nothing uses.
- **Docs, specs and comments** that describe the old behavior or restate the new code.
- **Features** the plan's decisions made redundant.

When the change stays in one part of the codebase, one seat covers all four areas. Each finding needs `file:line` and evidence, such
as a search that finds no remaining references. Check each finding and apply the ones that hold
up within the task. Removing a user-facing feature is a decision for the user. Record findings
outside the task under Out-of-scope findings in the plan file.

Run the project's checks again, as in Build.
