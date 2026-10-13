---
name: planning
description: Plan a change with the user, grilling until every decision is settled, then write the plan file that /ship builds from.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file. The
author that will build the change does the research and the writing, as
[The author](../ship/SKILL.md#the-author) in ship describes, so this session never reads the code.
When ship runs this skill, ship's Questions section decides how each question and the approval are
handled, so in autopilot the user isn't asked.

## Start the author

Outside the task's worktree, first move into one as ship's
[Worktree, branch and checkpoints](../ship/SKILL.md#worktree-branch-and-checkpoints) describes.
Start the author there with the task and the paths of [grilling](../grilling/SKILL.md), this
skill and [plan-template.md](plan-template.md). Outside an autopilot ship run, it plans
interactively.

## Grill

The author follows grilling, looking up every fact itself, and hands each round's questions back.
Ask them as grilling says, send the answers back, and go on until the author reports the frontier
empty.

## Write the plan

The author writes the plan file as plan-template.md describes, with Status `planning`.
Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Check the plan

Run [ultracheck](../ultracheck/SKILL.md) only on a large or complex plan, where building on a
wrong premise is costly to undo. Send its report to the author, and put every decision it changes
back to the user in grilling's question format.

## Approve

Show the goal, decisions and acceptance criteria from the plan file, say whether ultracheck ran,
and ask the user to approve the plan by choosing how to build it:

- **Interactive**: `/ship`, which asks as decisions come up.
- **Autopilot**: `/ship auto`, which asks nothing until the final report.
- **Autopilot with a PR**: `/ship auto pr`, which asks nothing and delivers the report as a pull
  request.

On approval, set Status to `approved`, set Delivery to `pr` for a PR, and follow
[ship](../ship/SKILL.md) here in the chosen mode, with the same author. When ship runs this skill,
its mode and Delivery are already chosen: approval continues ship.
