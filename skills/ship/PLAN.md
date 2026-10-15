# Plan

Ship's first phase: grill the user about the task until every decision is settled, then write the
plan file. Ship's [Questions](SKILL.md#questions) decide how each question and the approval are
handled, so in autopilot the user isn't asked.

## Grill

Call the Skill tool with `grilling` and follow it. The approval below is grilling's confirmation,
so go on to the plan once the frontier is empty.

## Write the plan

Outside the task's worktree, first move into one as ship's
[Worktree, branch and checkpoints](SKILL.md#worktree-branch-and-checkpoints) describes. Write the
plan file as [plan-template.md](plan-template.md) describes, with Phase `plan` and the run's
options.

Acceptance criteria are what the implementation is checked against, so make each one checkable.

## Check the plan

Run [ultracheck](../ultracheck/SKILL.md) only on a large or complex plan, where building on a
wrong premise is costly to undo.
Put every decision it changes back to the user in grilling's question format.

## Approve

Show the goal, decisions and acceptance criteria, say whether ultracheck ran, and ask the user to
approve the plan by choosing how the rest of the run goes, recommending the mode it runs in now:

- **Interactive**, which asks as decisions come up.
- **Autopilot**, which asks nothing until the report.
- **Autopilot with a PR**, which also delivers the report as a pull request once the user types
  the go-ahead the report's session asks for.
- **Stop here**, which keeps the plan for a `/ship` started later in this worktree.

On approval, set Phase to `build`, and Mode to the choice and Delivery to `pr` for a PR. Then go
on to Implement. For Stop here, which leaves Mode to the later run, tell the user to continue
with `/vrohak-skills:ship <work branch>` from any session in the repository, leave the worktree
with the ExitWorktree tool's `keep` action and stop.
