---
name: planning
description: Plan a change with the user, grilling until every decision is settled, then write the plan file that /ship builds from.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file. When
ship runs this skill, ship's Questions section decides how each question and the approval are
handled, so in autopilot the user isn't asked.

## Grill

Call the Skill tool with `grilling` and follow it. The approval below is grilling's confirmation,
so go on to the plan once the frontier is empty.

## Write the plan

Outside the task's worktree, first move into one as ship's
[Worktree, branch and checkpoints](../ship/SKILL.md#worktree-branch-and-checkpoints) describes.
Write the plan file as [plan-template.md](plan-template.md) describes, with Status `planning`.

Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Check the plan

Run [ultracheck](../ultracheck/SKILL.md) only on a large or complex plan, where building on a
wrong premise is costly to undo.
Put every decision it changes back to the user in grilling's question format.

## Approve

Show the goal, decisions and acceptance criteria, say whether ultracheck ran, and ask the user to
approve the plan by choosing how to build it:

- **Interactive**: `/ship`, which asks as decisions come up.
- **Autopilot**: `/ship auto`, which asks nothing until the final report.
- **Autopilot with a PR**: `/ship auto pr`, which asks nothing and delivers the report as a pull
  request.

On approval, set Status to `approved`, set Delivery to `pr` for a PR, and follow
[ship](../ship/SKILL.md) here in the chosen mode. When ship runs this skill, its mode and
Delivery are already chosen: approval continues ship.
