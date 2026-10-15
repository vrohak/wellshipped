---
name: ship
description: Take a task end to end. Plan it with the user and build it, review in rounds until no findings to act on are left, verify, report, file follow-up issues and land the commit. Each review round and each verification runs in a session of its own. Asks as decisions come up; `auto` asks nothing until the report. `pr` delivers the report as a pull request once the user types the go-ahead.
argument-hint: "[auto] [pr] [task]"
disable-model-invocation: true
---

# Ship

Take a task to a plan, a verified change, a report and a landed commit. The run keeps its state
in the plan file, `.claude/work/plan.md` in the task's worktree (format:
[plan-template.md](plan-template.md)). It carries the run from one session to the next and across
context compaction, and the report reads it, so keep it current as you go.
Seats follow [roles.md](../../models/roles.md).

## Arguments

`/ship [auto] [pr] [task]`. The options are leading words, in any order; the task starts at the
first other word, so a task that mentions "pr" sets no option. Options go into the plan file and
hold for the rest of the run, in every session it runs in. A run that continues without them
keeps the plan's.

- `auto` sets Mode to `auto`, which runs in autopilot (see Questions). A new run without it is
  interactive.
- `pr` sets Delivery to `pr`: the report goes into a pull request instead of a page. The report
  runs in a session started from a brief, which opens the PR only once the user types the
  go-ahead, as [pr](../pr/SKILL.md) says.

No option stands in for the user's go-ahead to push: a later session reads the plan file, which an
agent can write.

## Continuing a run

In a task's worktree that has a plan file, ship continues that run. A request that names a
task's worktree or its work branch means that worktree: enter it with the EnterWorktree tool's
`path` before anything else. The line spin-up adds to a continuing session's brief is such a
request, not a task. The run continues:

- with Answers in [CLOSE.md](CLOSE.md), at Phase `report` or `shipped`, when the user has
  answered, in the plan file or with the request;
- with Land there, at Phase `shipped` without answers;
- otherwise at the plan's Phase. A phase that started before goes on from its first step not
  done, as its files and the branch show, such as the review files of a round.

Anywhere else, the request describes a task, which starts at Plan; without one, ask what to ship.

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
  design. Interactive: ask whether to run more rounds, go back to Plan to rethink the design or
  stop here. Autopilot: go on to verification.
- **Blocking decision**, autopilot only: while planning, a decision autopilot may not take holds up
  the core of the task. Leave the plan at Phase `plan` and go straight to the report; with
  nothing committed, a `pr` report goes on a page.

## Worktree, branch and checkpoints

Ship works in the task's worktree, entered or added as
[worktrees.md](../../worktrees.md#adding-a-worktree) describes. While the work branch has no
commits of its own, a session that starts updates the target as step 1 of
[Land](../commit/LAND.md#land) describes and fast-forwards the work branch to it. The plan's Base
is the commit the work branch was last fast-forwarded to: record it when writing the plan, and
again after a later fast-forward.
After each phase, commit the task's changes as a `wip(<phase>): <what it did>` checkpoint
([commit](../commit/SKILL.md)), so later review rounds see only what changed.
Push only to deliver a PR when Delivery is `pr`, or when the user chose a push as CLOSE.md describes.
A session that started from another session's brief, as a run's later sessions do, asks the user
first, as [pr](../pr/SKILL.md) says, autopilot included.

## Phases

In a repo that tracks work in GitHub issues, start the issues the task works on, as Start in
[issues](../issues/SKILL.md) says, once the request or the plan names them.

The session the run starts in plans and builds. Each review round and each verification runs in
a new session, so no session carries the planning, the build or an earlier round into the next
phase: see Handing off. Report and Close run in the session that reaches them.

1. **Plan**: follow [PLAN.md](PLAN.md). Its questions and its approval are decisions, handled as
   in Questions.
2. **Implement**: follow [implement](../implement/SKILL.md).
3. **Review loop**, below. When it ends, the run goes on to Verify, or to Report once
   verification has run twice.
4. **Verify**: follow [verification](../verification/SKILL.md) on the whole change, or on what
   changed since Verified's commit when it has one. Save the report the verifier returns to
   `.claude/work/verify/<count>/report.md`. Set Verified to `<count> at <the commit verified>`.
   Then triage the report's issues and handle them as in the review loop, with the report in
   place of the review files and the triage beside it. If that changed code, the review loop runs
   again on the fixes. Verification runs at most twice; Act on issues left go under Waiting for
   you.
5. **Report**: set Phase to `report` unless a stop condition left it at `plan`, do what File says
   comes before the report, then follow [report](../report/SKILL.md). The triage files of the
   rounds and verifications say what review and verification fixed. Set Phase to `shipped` only
   when Waiting for you is empty.
6. **Close**: follow [CLOSE.md](CLOSE.md).

## Handing off

Before each review round and each verification, hand the run to a new session:

1. Commit the work so far as its checkpoint, and set the plan's Phase to the one the new session
   starts: `verify <count>`, one more than Verified's count, or `review <round> (cap <round>)`
   with the round that ends the current loop as its cap. When the commits after Last reviewed only fix the Act on findings of
   one triage file, add `, fixing <that file>`.
2. Continue the task in a new session as [spin-up](../spin-up/SKILL.md#continuing-a-task)
   describes, named after the task and the phase, such as `fix-invite-expiry-review-2`. The brief
   is `/vrohak-skills:ship` alone: the new session reads the rest from the plan file and the
   branch.
3. If the launch fails, say why and run the phase in this session.

## Review loop

Each start of the loop has up to four rounds, numbered across the run. A round:

1. **Review**: follow [interrogate](../interrogate/SKILL.md) on the commits after Last reviewed,
   with the diff from Base as context, or on the diff from Base while Last reviewed is empty. The
   intent is the plan's goal and acceptance criteria, not its decisions. Pass the plan's Left to
   fix, Not worth fixing and Dismissed findings so reviewers don't raise them again. When the
   plan's Phase names a triage file the commits fix, it is a fix round: also pass that file's Act
   on findings. The run's first round also starts the [sweep](#sweep) with its reviewers. The
   output directory is `.claude/work/reviews/<round>/`. Set Last reviewed to HEAD.
2. **Triage**: when every review file exists and reports no findings, skip Triage and Record: the
   round has no Act on finding. Otherwise judge the round's review files with
   [triage-findings](../triage-findings/SKILL.md) and write its report to `triage.md` in the
   round's directory, with the Dismissed findings triage-findings leaves out listed last, one line
   each with the reason, for Record. The round's session starts fresh, so it judges code it didn't
   write on its merits. Check the findings in this session rather than with subagents: the fixes
   need the same code read.
3. **Record**: add the Out of scope findings to Left to fix, and the Not worth fixing and
   Dismissed findings to their sections.
   Consider findings are decisions, handled as in Questions.
4. **Fix**: fix the Act on findings, run the project's checks and commit.

The loop ends when a round has no Act on finding, when its fixes change only tests, comments or
docs, or at the review cap.

## Sweep

Start one read-only seat on the `sweep checkers` role in the message that starts the reviewers,
for:

- **Code**: dead functions, exports, types, branches, flags, dependencies, compatibility paths.
- **Tests**: tests of removed behavior, duplicate coverage, fixtures nothing uses.
- **Docs, specs and comments** that describe the old behavior or restate the new code.
- **Features** the plan's decisions made redundant.

One seat covers all four however far the change reaches: a seat per area reads the whole change
once for each area, and the reviewers find much of the same. Its prompt carries the plan file
path, the diff from Base as a command and its output file, `sweep.md` in the round's directory.
Each finding needs `file:line` and evidence, such as a search that finds no remaining references.
Triage judges them with the reviewers' findings: sweep findings are within the task's scope even
in files the diff doesn't touch, and removing a user-facing feature is the user's call.

## File

Ship can file the plan's Follow-ups and Left to fix findings, each in the repository it is about,
as File in [issues](../issues/SKILL.md) describes, where that repository tracks work in GitHub
issues. The report lists the rest, and nothing is asked or filed for them; one about another
repository is a follow-up for the user to start there. A run that stops before Implement files
nothing. Out of scope work and Not worth fixing findings are never offered, but
ship files one the user names, for example "file the one about the cleanup cron", and adds the
issue's link to its line.

Each item gets an id and a recommendation when it is recorded, as the plan template describes.
Before the report, write Follow-ups, counting the plan's Out of scope work among the candidates.
Autopilot then files the recommended items, so the report links them, except an item a Waiting
for you decision could change, which waits for that answer.
The closing round asks about the items still undecided. File an item with [issues](../issues/SKILL.md) and
record its outcome: the issue's link, or `left`.
