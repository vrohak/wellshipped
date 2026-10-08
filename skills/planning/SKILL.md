---
name: planning
description: Plan a change with the user in rounds of up to three multiple-choice questions, then write the plan file that /ship builds from. Use for /planning.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file. When
ship runs this skill, ship's Questions section decides how each question and the approval are
handled, so in autopilot the user isn't asked.

## Grill

Call the Skill tool with `grilling` and follow it, in this format:

- Ask each round with the AskUserQuestion tool, at most three questions per round. When the
  frontier holds more, ask first the three whose answers unblock the most other decisions.
- Give each question two to four options. Put the recommended option first and end its label
  with "(Recommended)". Context that doesn't fit the option descriptions goes in a short message
  before the call.
- Read the code before asking, yourself or with subagents. Ask the user only for decisions.

## Write the plan

Write the plan file as [plan-template.md](plan-template.md) describes, with Status `planning`.

Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Check the plan

A change is risky when it changes stored data, wire formats, crypto, security or a product rule.
Run `~/.claude/skills/ultracheck/SKILL.md` on a plan that is risky or crosses apps or services.
Put every decision it changes back to the user in the same question format.

## Approve

Show the goal, decisions and acceptance criteria, say whether ultracheck ran, and ask the user to
approve the plan by choosing how to build it:

- **Interactive**: `/ship`, which asks as decisions come up.
- **Autopilot**: `/ship auto`, which asks nothing until the final report.
- **Autopilot with a PR**: `/ship auto pr`, which asks nothing and delivers the report as a pull
  request.
- **Later**: build in another session with `/ship` and the options in its Arguments.

Unless the change is risky, ask in the same call whether to build it at Pace `full` or `fast`
(Fast in `~/.claude/skills/ship/SKILL.md`), and set Pace from the answer.

On approval, set Status to `approved`, set Delivery to `pr` for a PR, and follow
`~/.claude/skills/ship/SKILL.md` here in the chosen mode. When ship runs this skill, its mode,
pace and Delivery are already chosen: approval continues ship.
