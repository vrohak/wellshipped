---
name: planning
description: Plan a change with the user, grilling until every decision is settled, then write the plan file that /ship builds from. Use for /planning.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file. When
ship runs this skill, ship's Questions section decides how each question and the approval are
handled, so in autopilot the user isn't asked.

## Grill

Call the Skill tool with `grilling` and follow it.

## Write the plan

Write the plan file as [plan-template.md](plan-template.md) describes, with Status `planning`.

Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Check the plan

Run `~/.claude/skills/ultracheck/SKILL.md` only on a large or complex plan, where building on a
wrong premise is costly to undo: it spans many modules across apps or services, or has many
interdependent steps, or its design rests on how code you haven't read behaves. Skip it for a
contained change, even in a sensitive area; ship's review loop and verification check the diff.
Put every decision it changes back to the user in grilling's question format.

## Approve

Show the goal, decisions and acceptance criteria, say whether ultracheck ran, and ask the user to
approve the plan by choosing how to build it:

- **Interactive**: `/ship`, which asks as decisions come up.
- **Autopilot**: `/ship auto`, which asks nothing until the final report.
- **Autopilot with a PR**: `/ship auto pr`, which asks nothing and delivers the report as a pull
  request.
- **Later**: build in another session with `/ship` and the options in its Arguments.

On approval, set Status to `approved`, set Delivery to `pr` for a PR, and follow
`~/.claude/skills/ship/SKILL.md` here in the chosen mode. When ship runs this skill, its mode and
Delivery are already chosen: approval continues ship.
