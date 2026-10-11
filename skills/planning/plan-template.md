# Plan file template

The plan file is `.claude/work/<task-slug>/plan.md` in the repo root. `planning` writes it,
first adding `.claude/work/` to `.git/info/exclude` when git doesn't ignore it; ship reads it and
keeps the lower sections current as it works. Leave a section empty rather than deleting it.

Out of scope, Out-of-scope findings and Follow-ups hold the items ship can file as issues. In a
repo that tracks work in GitHub issues, each item has an id (F1, F2... across the three sections)
that it keeps, so a new item takes the next number; a recommendation, file or leave, with the
reason; and once decided, its outcome: the issue's link, or `left`.

```markdown
# <Task title>

Status: planning | approved | shipped
Delivery: page | pr
Report: <link to the page or PR the report went to, or chat>
Base: <commit ship started from>
Last reviewed: <last commit the review loop covered>

## Goal

What users get, in a few lines.

## Decisions

One line each: the decision, and the reason a later reader needs.

## Acceptance criteria

Checkable outcomes: what a user can do or see, and the test or check that proves it.

## Out of scope

Work the task leaves out.

## Waiting for you

Decisions only the user can make. Each has an id (D1, D2...), lettered options with the
recommended one marked, and what each option means.

## Decided for you

Choices autopilot made: the option taken, why, and what to change to undo it.

## Out-of-scope findings

Real problems this change leaves unfixed: found outside the task, or declined by the user. What
goes wrong, and whether it was declined.

## Follow-ups

Next features or improvements after this change, as the user's or project's instructions define
them.

## Not worth fixing

Real findings left unfixed on purpose, one line each: what goes wrong, then why it isn't worth
fixing.

## Dismissed findings

Findings judged not real or already fixed, one line each with the reason.

## Verification

What was checked, how and with what result; what remains unverified and why.
```
