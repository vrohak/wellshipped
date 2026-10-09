---
name: ultracheck
description: Check a plan against the codebase before building it, for work it misses and claims about the code that are false. Use for /ultracheck; /planning also runs it on large or complex plans.
disable-model-invocation: true
---

# Ultracheck

Check the plan in `.claude/work/<task>/plan.md`, or the plan in the conversation, before anything
is built. Seats follow [roles.md](../../models/roles.md). Every seat is read-only and gets the plan,
the repo path and what it must return.

## 1. List the claims

Extract every claim the plan makes or relies on about the code, docs, tooling and libraries:
what exists and where, who calls it, how it behaves, what tests cover, what a dependency's
version supports. Unstated assumptions count, such as "nothing else reads this table". Number
the claims.

## 2. Check in parallel

Start in one message:

- **Scout**, on the `ultracheck scout` role. It follows steps 1-4 of
  [blast-radius](../blast-radius/SKILL.md) with the plan in place of a diff, writing probes only
  in a scratch directory, and returns what the plan misses: callers, stored data, wire formats,
  other apps, tests, docs and specs that would also have to change, each with `file:line`.
- **Fact-checkers**, on the `ultracheck fact-checkers` role. Every seat of the panel checks the
  same claims independently; with many claims, split them into groups and give each group a
  full panel. Every claim gets true, false or unclear, with the `file:line` or command output
  that settles it.

## 3. Settle

Accept a verdict when the fact-checkers agree and cite evidence. Check yourself, against the
code, every disagreement, every unclear claim and every scout finding.

## 4. Update the plan

Correct false claims and add missing work to the plan. Report the number of claims checked,
the wrong ones and what changed, the work added, and decisions that now need the user.
