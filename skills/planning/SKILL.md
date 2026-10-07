---
name: planning
description: Plan a change with the user in rounds of up to three multiple-choice questions, then write the plan file that /ship builds from. Use for /planning.
disable-model-invocation: true
---

# Planning

Grill the user about the task until every decision is settled, then write the plan file.

## Grill

Call the Skill tool with `grilling` and follow it, in this format:

- Ask each round with the AskUserQuestion tool, at most three questions per round. When the
  frontier holds more, ask first the three whose answers unblock the most other decisions.
- Give each question two to four options. Put the recommended option first and end its label
  with "(Recommended)". Context that doesn't fit the option descriptions goes in a short message
  before the call.
- Read the code before asking, yourself or with subagents. Ask the user only for decisions.

Once the shape of the change is clear, ask its size, with your proposal recommended:

- **small**: one area of the code; no change to stored data, wire formats, crypto, security or a
  product rule.
- **medium**: several areas, or behavior users notice.
- **large**: crosses apps or services, or changes stored data, wire formats, crypto, security or
  a product rule.

## Write the plan

Write the plan file as [plan-template.md](plan-template.md) describes, with Status `planning`.
If git doesn't ignore `.claude/work/`, add it to `.git/info/exclude`.

Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Large tasks

Run `~/.claude/skills/ultracheck/SKILL.md` on the plan. Put every decision it changes back to the
user in the same question format.

## Approve

Show the goal, decisions and acceptance criteria, and ask the user to approve the plan. On
approval, set Status to `approved` and point the user at `/ship`, which asks as decisions come
up, `/ship-autopilot`, which asks nothing until the final report, or `/afk`, which asks nothing
and delivers the report as a pull request.
