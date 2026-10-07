# Plan file template

The plan file is `.claude/work/<task-slug>/plan.md` in the repo root. `planning` writes it; the
ship skills read it and keep the lower sections current as they work. Leave a section empty
rather than deleting it.

```markdown
# <Task title>

Size: small | medium | large
Status: planning | approved | shipped
Delivery: page | pr
Base: <commit ship started from>
Last reviewed: <last commit the review loop covered>

## Goal

What users get, in a few lines.

## Decisions

One line each: the decision, and the reason a later reader needs.

## Acceptance criteria

Checkable outcomes: what a user can do or see, and the test or check that proves it.

## Out of scope

## Waiting for you

Decisions only the user can make. Each has an id (D1, D2...), lettered options with the
recommended one marked, and what each option means.

## Decided for you

Choices autopilot made: the option taken, why, and what to change to undo it.

## Out-of-scope findings

Real problems found outside the task: what goes wrong and the recommendation.

## Not fixed

Real findings judged not worth fixing, one line each with the reason.

## Dismissed findings

Findings judged not real or already fixed, one line each with the reason. Reviewers get this
list so they don't raise them again.

## Verification

What was checked, how and with what result; what remains unverified and why.
```
