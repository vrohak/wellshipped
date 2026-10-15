# Plan file template

The plan file is `.claude/work/plan.md` in the task's worktree, with the task's other
[working files](../../worktrees.md#working-files). Ship writes it in its [Plan](PLAN.md) phase
and keeps it current as the run goes on, from one session to the next. Leave a section empty
rather than deleting it.

Follow-ups and Left to fix hold the items ship can file as issues, each in the repository it is
about, which an item about another repository than the task's names. Each item whose repository
tracks work in GitHub issues has an id (F1, F2... across both sections) that it keeps, so a new
item takes the next number; a recommendation, file or leave, with the reason; and once decided,
its outcome: the issue's link, or `left`.

```markdown
# <Task title>

Phase: <where the run goes on: plan | build | review <round> (cap <round>)[, fixing <triage file>] | verify <count> | report | shipped>
Mode: interactive | auto
Delivery: page | pr
Report: <link to the page or PR the report went to, or chat>
Base: <commit the work branch was last fast-forwarded to>
Last reviewed: <last commit the review loop covered>
Verified: <times verification ran> at <last commit it covered>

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

## Follow-ups

Next features or improvements after this change, as the user's or project's instructions define
them.

## Left to fix

Real problems this change leaves unfixed: found outside the task, or declined by the user. What
goes wrong, and whether it was declined.

## Not worth fixing

Real findings left unfixed on purpose, one line each: what goes wrong, then why it isn't worth
fixing.

## Dismissed findings

Findings judged not real or already fixed, one line each with the reason.

## Verification

What was checked, how and with what result; what remains unverified and why.
```
