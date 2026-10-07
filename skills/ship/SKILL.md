---
name: ship
description: Build an approved plan end to end. Implement, review in rounds until no high or medium findings are left, verify, then report. Asks the user as soon as a decision comes up. Use for /ship.
disable-model-invocation: true
---

# Ship

Take an approved plan from `.claude/work/<task>/plan.md` (format:
`~/.claude/skills/planning/plan-template.md`) to a verified change and a report. The arguments may name
a plan and may say `pr`, which sets the plan's Delivery to `pr`: the report then goes into a pull
request instead of a page. Use the named plan, or the only plan with Status `approved`. Without one, stop and point the
user at `/planning`. A plan that already has a Base was started before: resume where the plan
file and the branch show the work stopped, starting with Answers when Waiting for you has
answered items. Seats follow `~/.claude/pstack/models.md`.

Keep the plan file current as you go: it carries the work across context compaction, and the
triage seat and the report read it.

## Questions

`/ship` (interactive) and `/ship-autopilot` differ only in this section.

**Interactive**: ask the user as soon as a decision comes up, in the planning skill's question
format, and continue with the answer. Decisions that come up together go in one round.

**Autopilot**: ask nothing until the report.

- A choice that can be undone and stays inside the plan: take the recommended option and record
  it under Decided for you.
- Any other choice, and every stop condition: don't decide. Record it under Waiting for you and
  go on with the work it doesn't block. Never decide on data loss beyond what is authorized, a
  security or privacy change, a product change the plan doesn't cover, or a conflict with the
  project's instructions.

Stop conditions:

- **Tangled changes**: uncommitted changes that don't belong to the task touch files the task
  changes. Interactive: ask whether to commit, stash or leave them. Autopilot: nothing can start,
  so go straight to the report. Unrelated changes in other files just stay out of the
  checkpoints.
- **Review cap**: the third round of a loop still has a high or medium finding worth fixing. Don't
  fix it: serious findings that keep coming point to the design. Interactive: ask whether to run
  more rounds, rethink the design with `/planning` or stop here. Autopilot: go on to verification.

In both modes, look up facts instead of asking. Information that needs no decision, such as
out-of-scope findings and findings not worth fixing, goes in the plan file for the report.

## Branch and checkpoints

On the default branch, create `work/<task-slug>`. If the plan has no Base, record the current
commit as Base.

After each phase, commit the task's changes with a `wip(<phase>): <what it did>` title, so later
review rounds see only what changed. Push only to deliver a PR when Delivery is `pr`. Squash the
checkpoints when the work leaves the branch.

## Phases

1. **Implement**: follow `~/.claude/skills/implement/SKILL.md`.
2. **Review loop**, below.
3. **Verify**: follow `~/.claude/skills/verification/SKILL.md`. Triage its issues as in the
   review loop and fix the high and medium ones worth fixing. If that changed code, run the
   review loop again, then verify what the fixes touched. Verification runs at most twice;
   issues left go under Waiting for you or Not fixed.
4. **Report**: follow `~/.claude/skills/report/SKILL.md`. Set Status to `shipped` only when
   Waiting for you is empty.

## Review loop

Each start of the loop has up to three rounds. A round:

1. **Review**: follow `~/.claude/skills/interrogate/SKILL.md`. Review the commits after Last
   reviewed, with the diff from Base as context; while Last reviewed is empty, review the diff
   from Base. The intent is the plan's goal and decisions. Pass the plan's Dismissed findings.
   Then set Last reviewed to HEAD.
2. **Triage**: start one read-only seat on the `ship triage` role. It follows the project's
   `triage-findings` skill. Without one, it follows
   `~/.claude/skills/interrogate/references/lead-judgment.md` and counts Act on as high or
   medium and worth fixing, and Consider and Noted as not worth fixing. It returns dismissed
   findings as a separate list. Its prompt carries the plan file path, the merged findings, the
   diff range and the task's scope. It hasn't seen this conversation and didn't write the code,
   so it judges the code on its merits.
3. **Record**: add the triage results to Dismissed findings, Not fixed and Out-of-scope findings.
4. **Fix**: fix the high and medium findings worth fixing, run the project's checks and commit.

The loop ends when a round has no high or medium finding worth fixing, or at the review cap.

## Answers

When the user answers Waiting for you items, after the report or on a later run, apply each
answer: do the work it unblocks, run the review loop on the new commits, verify what changed,
move the item out of Waiting for you and update the report. With Delivery `pr`, answers also come
as comments on the PR (`gh pr view <pr> --comments`). Push the follow-up work to the same PR as
new commits, never rewriting pushed ones, and update its body.
