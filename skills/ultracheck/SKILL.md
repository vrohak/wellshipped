---
name: ultracheck
description: Check a plan against the codebase before building it, for work it misses and claims about the code that are false. /planning runs it on large or complex plans.
disable-model-invocation: true
---

# Ultracheck

Check the plan in `.claude/work/plan.md`, or the plan in the conversation, before anything
is built. Seats follow [roles.md](../../models/roles.md). Every seat is read-only and gets the plan,
the repo path, the folder below and what it must return.

Seats read the code, and this session passes on only the paths of their files, so the code stays
out of its context. The files go in a folder for this check: `.claude/work/ultracheck/` in the
task's worktree, otherwise a new folder in the scratchpad.

## 1. List the claims

Extract every claim the plan makes or relies on about the code, docs, tooling and libraries:
what exists and where, who calls it, how it behaves, what tests cover, what a dependency's
version supports. Unstated assumptions count, such as "nothing else reads this table". Number
the claims and write them to `claims.md` in the folder.

## 2. Check in parallel

Start in one message, each seat writing its reply to its own file in the folder and replying
with only that path:

- **Scout**, on the `ultracheck scout` role. It follows steps 1-4 of
  [blast-radius](../blast-radius/SKILL.md) with the plan in place of a diff, writing probes only
  in a scratch directory, and returns what the plan misses: callers, stored data, wire formats,
  other apps, tests, docs and specs that would also have to change, each with `file:line`.
- **Fact-checkers**, on the `ultracheck fact-checkers` role. Every seat of the panel checks the
  same claims independently; with many claims, split them into groups and give each group a
  full panel. Every claim gets true, false or unclear, with the `file:line` or command output
  that settles it.

## 3. Settle

Start one seat on the `ultracheck judge` role with the folder. It accepts a verdict when the
fact-checkers agree and cite evidence, and checks against the code every disagreement, every
unclear claim and every scout finding. It writes each claim's verdict and the missing work to
`verdicts.md` in the folder.

## 4. Update the plan

When planning runs this skill, send the plan's author the path of `verdicts.md`: the author
wrote the plan, so it makes this step's changes and reports back. Otherwise make them yourself.
Correct false claims and add missing work to the plan. Report the number of claims checked,
the wrong ones and what changed, the work added, and decisions that now need the user.
