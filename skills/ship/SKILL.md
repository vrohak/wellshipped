---
name: ship
description: Build an approved plan, or plan a described task first, end to end. Implement, review in rounds until no findings to act on are left, verify, then report. Asks the user as soon as a decision comes up. Add `fast` for a lighter run reported in the chat. Use for /ship.
disable-model-invocation: true
---

# Ship

Take an approved plan, or a task to plan first, to a verified change and a report. Plans live in
`.claude/work/<task>/plan.md` (format: `~/.claude/skills/planning/plan-template.md`). The
arguments may name a plan or describe a task, and may say `pr`, which sets the plan's Delivery to
`pr`: the report then goes into a pull request instead of a page. They may also say `fast`, which
sets Pace to `fast` (see Fast). A described task, or a named plan still at Status `planning`,
starts at Plan. Otherwise use the named plan, or the only plan with Status `approved`; without
one, stop and point the user at `/planning`. A plan that already has a Base was started before:
resume where the plan file and the branch show the work stopped, starting with Answers when
Waiting for you has answered items. Seats follow `~/.claude/models/roles.md`.

Keep the plan file current as you go: it carries the work across context compaction, and the
triage seat and the report read it.

## Questions

`/ship` (interactive) and `/ship-autopilot` differ only in this section.

**Interactive**: ask the user as soon as a decision comes up, in the planning skill's question
format, and continue with the answer. Decisions that come up together go in one round.

**Autopilot**: ask nothing until the report.

- A choice that can be undone and stays inside what the user asked for, a plan they approved or
  the task they described: take the recommended option and record it under Decided for you.
- Any other choice, and every stop condition: don't decide. Record it under Waiting for you and
  go on with the work it doesn't block. Never decide on data loss beyond what is authorized, a
  security or privacy change, a product change the user didn't ask for, or a conflict with the
  project's instructions.
- A plan this run wrote: approve it yourself unless a Blocking decision stops planning.

Stop conditions:

- **Tangled changes**: uncommitted changes that don't belong to the task touch files the task
  changes. Interactive: ask whether to commit, stash or leave them. Autopilot: nothing can start,
  so go straight to the report. Unrelated changes in other files just stay out of the
  checkpoints.
- **Review cap**: the last round of a loop still has an Act on finding. Don't fix it: serious
  findings that keep coming point to the design. Interactive: ask whether to run more rounds,
  rethink the design with `/planning` or stop here. Autopilot: go on to verification.
- **Blocking decision**, autopilot only: while planning, a decision autopilot may not take holds
  up the core of the task. Leave the plan at Status `planning` and go straight to the report;
  with nothing committed, a `pr` report goes on a page.

In both modes, look up facts instead of asking. Information that needs no decision, such as
Noted and Out-of-scope findings, goes in the plan file for the report.

## Branch and checkpoints

On the default branch, create `work/<task-slug>`. If the plan has no Base, record the current
commit as Base.

After each phase, commit the task's changes as a `wip(<phase>): <what it did>` checkpoint
(`~/.claude/skills/commit/SKILL.md`), so later review rounds see only what changed. Push only to
deliver a PR when Delivery is `pr`.

## Fast

Pace `fast` is a lighter run for a change that doesn't need every check. It changes these steps,
in the phases and in Answers:

- **Implement**: skip its Sweep.
- **Review loop**: one round. Its fixes aren't reviewed again, and the review cap doesn't apply.
- **Verify**: instead of the verification skill, drive the change's main user path once in this
  session, with the project's verification skill (`.claude/skills/verify-*`), or else its e2e
  harness or run instructions. A failed drive is an Act on finding: fix it, run the checks and
  drive again, at most twice in all; what still fails goes under Waiting for you. A change that
  isn't user-facing has no drive: the project's checks from Implement cover it.
- **Report**: in the chat. Set Delivery to `chat` unless it is `pr`.

Record under Verification what fast skipped, so the report says so.

Fast doesn't apply to a risky change, as planning's Check the plan defines it. When the plan or
the work shows the change is risky, set Pace to `full` and say why: interactive, right away;
autopilot, in the report.

## Phases

1. **Plan**, for a described task or a plan at Status `planning`: follow
   `~/.claude/skills/planning/SKILL.md`. Its questions and its approval are decisions: handle
   them as in Questions.
2. **Implement**: follow `~/.claude/skills/implement/SKILL.md`.
3. **Review loop**, below.
4. **Verify**: follow `~/.claude/skills/verification/SKILL.md`. Triage and handle its issues as
   in the review loop. If that changed code, run the review loop again, then verify what the
   fixes touched. Verification runs at most twice; Act on issues left go under Waiting for you.
5. **Report**: follow `~/.claude/skills/report/SKILL.md`. Set Status to `shipped` only when
   Waiting for you is empty.

## Review loop

Each start of the loop has up to four rounds. A round:

1. **Review**: follow `~/.claude/skills/interrogate/SKILL.md`. Review the commits after Last
   reviewed, with the diff from Base as context; while Last reviewed is empty, review the diff
   from Base. The intent is the plan's goal and decisions. Pass the plan's Noted, Out-of-scope
   and Dismissed findings so reviewers don't raise them again. Then set Last reviewed to HEAD.
2. **Triage**: start one read-only seat on the `ship triage` role. It follows
   `~/.claude/skills/triage-findings/SKILL.md` and returns dismissed findings as a separate list.
   Its prompt carries the plan file path, the merged findings, the diff range and the task's
   scope. It hasn't seen this
   conversation and didn't write the code, so it judges the code on its merits.
3. **Record**: add the Noted, Out-of-scope and Dismissed findings to their sections. Consider
   findings are decisions: handle them as in Questions.
4. **Fix**: fix the Act on findings, run the project's checks and commit.

The loop ends when a round has no Act on finding, or at the review cap.

## Answers

When the user answers Waiting for you items, after the report or on a later run, apply each
answer: do the work it unblocks, run the review loop on the new commits, verify what changed,
move the item out of Waiting for you and update the report. With Delivery `pr`, answers also come
as comments on the PR (`gh pr view <pr> --comments`). Push the follow-up work to the same PR and
update its body, as `~/.claude/skills/pr/SKILL.md` describes.
