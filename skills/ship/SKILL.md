---
name: ship
description: Build an approved plan, or plan a described task first, end to end. Implement, review in rounds until no findings to act on are left, verify, report, file follow-up issues and land the commit. Asks as decisions come up; `auto` asks nothing until the report. `pr` delivers the report as a pull request. `push` also pushes the landed commit.
argument-hint: "[auto] [pr|push] [plan or task]"
disable-model-invocation: true
---

# Ship

Take an approved plan, or a task to plan first, to a verified change, a report and a landed commit.
The plan is `.claude/work/plan.md` in the task's worktree (format: [plan-template.md](../planning/plan-template.md)).
Seats follow [roles.md](../../models/roles.md). Keep the plan file current as you go: it carries the work
across context compaction, and the triage seat and the report read it.

## Arguments

`/ship [auto] [pr|push] [plan or task]`. The options are leading words, in any order; the plan
or task starts at the first other word, so a task that mentions "pr" sets no option.

- `auto` runs in autopilot (see Questions) for this run only; without it the run is interactive.
- `pr` sets the plan's Delivery to `pr`, including a plan this run writes: the report goes into a
  pull request instead of a page.
- `push` answers the closing round's Push question with **Push**, for this run only
  ([CLOSE.md](CLOSE.md)). It is the user's go-ahead for that push and for whatever the push
  triggers, such as a deploy. With `pr` it changes nothing: the user lands a PR by merging it.

A described task, or a named plan at Status `planning`, starts at Plan. Otherwise use the named
plan, or the only plan at Status `approved`; without one, stop and point the user at `/planning`.
A plan that has a Base was started before: resume where the plan file and the branch show the work
stopped. When the user has answered, in the plan file or with the request, start with Answers in
[CLOSE.md](CLOSE.md); with a `shipped` plan and no answers, start with Land there.

## Questions

**Interactive**: ask as soon as a decision comes up, in the grilling skill's question format, and
continue with the answer. Decisions that come up together go in one round.

**Autopilot**: ask nothing until the report. Decide as Autopilot decisions says, and approve a
plan this run wrote unless a Blocking decision stops planning.

In both modes, look up facts instead of asking. A finding the user decides not to fix in this
change, such as a Consider finding or one left at a cap, moves to Left to fix, marked declined,
so File can offer it.

### Autopilot decisions

- A choice that can be undone and stays inside what the user asked for, a plan they approved or
  the task they described: take the recommended option and record it under Decided for you.
- Any other choice, and every stop condition: don't decide. Record it under Waiting for you and go
  on with the work it doesn't block. Never decide on data loss beyond what is authorized, a security or
  privacy change, a product change the user didn't ask for, or a conflict with the project's
  instructions.

### Stop conditions

- **Tangled changes**: uncommitted changes that aren't the task's, in files the task changes.
  Interactive: ask whether to commit, stash or leave them. Autopilot: nothing can start, so go
  straight to the report. Unrelated changes in other files just stay out of the
  [checkpoints](../commit/SKILL.md#checkpoints).
- **Review cap**: the last round of a loop still has an Act on finding whose fix changes more
  than tests, comments or docs. Don't fix it: serious findings that keep coming point to the
  design. Interactive: ask whether to run more rounds, rethink the design with `/planning` or stop here.
  Autopilot: go on to verification.
- **Blocking decision**, autopilot only: while planning, a decision autopilot may not take holds up
  the core of the task. Leave the plan at Status `planning` and go straight to the report; with
  nothing committed, a `pr` report goes on a page.

## Worktree, branch and checkpoints

Ship works in the task's worktree, entered or added as
[worktrees.md](../../worktrees.md#adding-a-worktree) describes. A plan written earlier is in its
task's worktree, so the worktree that holds the plan is the one to enter. While the work branch
has no commits of its own, update the target as step 1 of [Land](../commit/LAND.md#land)
describes and fast-forward the work branch to it. Once the plan file exists, record the current
commit as its Base if it has none.
After each phase, commit the task's changes as a `wip(<phase>): <what it did>` checkpoint
([commit](../commit/SKILL.md)), so later review rounds see only what changed.
Push only to deliver a PR when Delivery is `pr`, or when the user chose a push as CLOSE.md describes.

## Phases

In a repo that tracks work in GitHub issues, start the issues the task works on, as Start in
[issues](../issues/SKILL.md) says, once the request or the plan names them.

1. **Plan**, for a described task or a plan at Status `planning`: follow
   [planning](../planning/SKILL.md). Its questions and its approval are decisions, handled as
   in Questions.
2. **Implement**: follow [implement](../implement/SKILL.md).
3. **Review loop**, below.
4. **Verify**: follow [verification](../verification/SKILL.md), then triage its issues and handle
   them as in the review loop, with the verifier's report in place of the review files. If that
   changed code, run the review loop again and verify what the fixes touched. Verification runs
   at most twice; Act on issues left go under Waiting for you.
5. **Report**: do what File says comes before the report, then follow
   [report](../report/SKILL.md). Set Status to `shipped` only when Waiting for you is empty.
6. **Close**: follow [CLOSE.md](CLOSE.md).

## Review loop

Each start of the loop has up to four rounds, numbered across the run. A round:

1. **Review**: follow [interrogate](../interrogate/SKILL.md) on the commits after Last reviewed,
   with the diff from Base as context, or on the diff from Base while Last reviewed is empty. The
   intent is the plan's goal and acceptance criteria, not its decisions. Pass the plan's Left to
   fix, Not worth fixing and Dismissed findings so reviewers don't raise them again. When the
   commits only fix findings from review or verification, it is a fix round: also pass the
   findings they fix. The output directory is `.claude/work/reviews/<round>/`. Set Last
   reviewed to HEAD.
2. **Triage**: when every review file exists and reports no findings, skip Triage and Record: the
   round has no Act on finding. Otherwise start one read-only seat on the `ship triage` role. It
   follows [triage-findings](../triage-findings/SKILL.md) and returns dismissed findings as a
   separate list. Its prompt carries the plan file path, the round's review files, the diff range
   and the task's scope. It hasn't seen this conversation and didn't write the code, so it judges
   the code on its merits. Read its report, not the review files.
3. **Record**: add the Out of scope findings to Left to fix, and the Not worth fixing and
   Dismissed findings to their sections.
   Consider findings are decisions, handled as in Questions.
4. **Fix**: fix the Act on findings, run the project's checks and commit.

The loop ends when a round has no Act on finding, when its fixes change only tests, comments or
docs, or at the review cap.

## File

In a repo that tracks work in GitHub issues, ship can file the plan's Follow-ups and Left to fix
findings; elsewhere the report lists them, and nothing is asked or filed. A run that stops before
Implement files nothing. Out of scope work and Not worth fixing findings are never offered, but
ship files one the user names, for example "file the one about the cleanup cron", and adds the
issue's link to its line.

Each item gets an id and a recommendation when it is recorded, as the plan template describes.
Before the report, write Follow-ups, counting the plan's Out of scope work among the candidates.
Autopilot then files the recommended items, so the report links them, except an item a Waiting
for you decision could change, which waits for that answer.
The closing round asks about the items still undecided. File an item with [issues](../issues/SKILL.md) and
record its outcome: the issue's link, or `left` for an item the user chose not to file.
