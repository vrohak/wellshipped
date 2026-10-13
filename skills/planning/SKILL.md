---
name: planning
description: Plan a change with the user, grilling until every decision is settled, then write the plan file that /ship builds from.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file. The
author that will build the change does the research and the writing, as its brief,
[AUTHOR.md](../ship/AUTHOR.md), describes, so this session never reads the code.
When ship runs this skill, ship's Questions section decides how each question and the approval are
handled, so in autopilot the user isn't asked.

## Start the author

Outside the task's worktree, first move into one as ship's
[Worktree and branch](../ship/SKILL.md#worktree-and-branch) describes. Start the author there
with the task, as [The author](../ship/SKILL.md#the-author) in ship describes. Its mode is
autopilot only in an autopilot ship run.

## Grill and write the plan

Outside autopilot, the author hands back each round's questions: ask them as
[grilling](../grilling/SKILL.md) says and send the answers back. Go on until the author reports
the plan file written.

## Check the plan

Run [ultracheck](../ultracheck/SKILL.md) only on a large or complex plan, where building on a
wrong premise is costly to undo. Put every decision its report changes back to the user in
grilling's question format.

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
