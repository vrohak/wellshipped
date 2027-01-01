---
name: start
description: Take a task end to end. Plan it with the user and build it, review new work in full once and check the fixes, verify, report, file follow-up issues and land the commit. Each review, fix check and verification runs in a session of its own. Asks as decisions come up; `auto` asks nothing until the report. `pr` delivers the report as a pull request once the user approves its permission prompt. `noverify` skips the verification, leaving the project's checks.
argument-hint: "[auto] [pr] [noverify] [task]"
disable-model-invocation: true
---

# Start

Take a task to a plan, a verified change, a report and a landed commit. The run keeps its state
in the plan file, `.claude/work/plan.md` in the task's worktree (format:
[plan-template.md](plan-template.md)). It carries the run from one session to the next and across
context compaction, and the report reads it, so keep it current as you go.
Seats follow [roles.md](../../models/roles.md).

## Arguments

`/start [auto] [pr] [noverify] [task]`. The options are leading words, in any order; the task
starts at the first other word, so a task that mentions "pr" sets no option. Options go into the
plan file and hold for the rest of the run, in every session it runs in. A run that continues
without them keeps the plan's.

- `auto` sets Mode to `auto`, which runs in autopilot (see Questions). A new run without it is
  interactive.
- `pr` sets Delivery to `pr`: the report goes into a pull request instead of a page, opened once
  the user approves its permission prompt.
- `noverify` sets Verify to `skip`, which leaves the verification out of the Verify step (see
  Phases). A new run without it verifies.

No option stands in for the user's go-ahead to land, push or open a PR: that is their answer on
its permission prompt, as [pr](../pr/SKILL.md) says.

## Continuing a run

In a task's worktree that has a plan file, `/start` continues that run. A request that names a
task's worktree or its work branch means that worktree: enter it with the EnterWorktree tool's
`path` before anything else. The line spin-up adds to a continuing session's brief is such a
request, not a task. The run continues:

- with Answers in [CLOSE.md](CLOSE.md), at Phase `report` or `shipped`, when the user has
  answered, in the plan file or with the request;
- with Land and push there, at Phase `shipped` without answers;
- otherwise at the plan's Phase. A phase that started before goes on from its first step not
  done, as its files and the branch show, such as a fix check's review files.

Anywhere else, the request describes a task, which starts at Plan; without one, ask what the task is.

## Questions

**Interactive**: ask as soon as a decision comes up, in the grilling skill's question format, and
continue with the answer. Decisions that come up together go in one round.

**Autopilot**: ask nothing until the report. Decide as Autopilot decisions says, and approve a
plan this run wrote unless a Blocking decision stops planning.

In both modes, look up facts instead of asking. A finding the user decides not to fix in this
change, such as a Consider finding or one left at the review cap, moves to Left to fix, marked
declined, so File can offer it.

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
- **Review cap**: a fix check's or a verification's triage has an Act on finding whose fix
  changes behavior (see [Reviews](#reviews)), either at or after the run's fourth fix check, or
  in the same mechanism as such a finding of the fix check or verification before it. Don't fix
  it: serious findings that keep coming point to the design. Its question offers fixing it with
  another fix check, going back to Plan to rethink the design or leaving it under Left to fix,
  and the recommendation weighs how often users would hit the finding and how badly. Recommend
  going back to Plan when the findings keep coming from the mechanism's design rather than from
  paths into it an earlier fix missed. Otherwise recommend fixing it when users hit it on a
  common path, or when it loses data or breaks privacy or security, and leaving it when it takes
  a rare chain of events and the harm is recoverable. Interactive: ask it. Autopilot: go on
  without fixing it.
- **Blocking decision**, autopilot only: while planning, a decision autopilot may not take holds up
  the core of the task. Leave the plan at Phase `plan` and go straight to the report; with
  nothing committed, a `pr` report goes on a page.

## Worktree, branch and checkpoints

`/start` works in the task's worktree, entered or added as
[worktrees.md](../../worktrees.md#adding-a-worktree) describes. While the work branch has no
commits of its own, a session that starts updates the target as step 1 of
[Land](../commit/LAND.md#land) describes and fast-forwards the work branch to it. Once it has
commits, the run takes in the target's new commits by [catching up](#catching-up). The plan's
Base is the target's commit the work sits on: record it when writing the plan, and again after a
later fast-forward or catch-up.
After each phase, commit the task's changes as a `wip(<phase>): <what it did>` checkpoint
([commit](../commit/SKILL.md)), so each review sees only what changed since the last one.
Push only to deliver a PR when Delivery is `pr`, or to push landed work as [CLOSE.md](CLOSE.md)
describes.

## Catching up

The run catches up on its target at the start of each Verify step, so a verification covers the
code that will land and landing usually finds nothing new. Landing and pushing catch up on what
came in since, as [CLOSE.md](CLOSE.md#land-and-push) describes. The timing is this rule's, so
don't ask the user when to catch up.

At Verify, unless the work has an open pull request, which the user lands by merging, update the
target and catch up on it as steps 1 and 2 of [Land](../commit/LAND.md#land) describe. When it
has commits the work doesn't, rebase the work's own commits onto it as step 3 there does, keeping
the checkpoints. Record the calls the catch-up made without asking under Decisions, with the
user's message each rests on, so the report shows them.

Each catch-up that rebases the work, at Verify, landing or pushing, sets Base to the target's
commit the work now sits on, and:

- When it adapted the work, clear Last reviewed, so a full review covers the work against the
  new code: go through [Reviews](#reviews), then Verify again. When the rebase resolved conflicts
  in commits that aren't the work's, that full review also covers how those commits changed,
  from their range-diff. Verified's commit stays as it was, off the branch, so that
  verification covers the whole change.
- Otherwise the rebase changed nothing the work does: set Last reviewed and Verified's commit to
  the commits that took their places, as `git range-diff` pairs them, keeping Verified's count.
  A squash, such as landing's, moves them the same way.

## Phases

In a repo that tracks work in GitHub issues, start the issues the task works on, as Start in
[issues](../issues/SKILL.md) says, once the request or the plan names them.

The session the run starts in plans and builds. Each review, fix check and verification runs in
a new session, so no session carries the planning, the build or an earlier review into the next
phase: see Handing off. Report and Close run in the session that reaches them.

1. **Plan**: follow [PLAN.md](PLAN.md). Its questions and its approval are decisions, handled as
   in Questions.
2. **Implement**: follow [implement](../implement/SKILL.md).
3. **Reviews**: a full review of the build, then fix checks of its fixes, as
   [Reviews](#reviews) describes. When they end, go on to Verify.
4. **Verify**: first [catch up](#catching-up) on the target, which sends work it adapts through
   Reviews before this step goes on. Then go on to Report in this session when one of these
   holds, with the note it names under the plan's Verification:
   - Verify is `skip`. Note that the user skipped verification and the only checks were the
     project checks the build and its fixes ran.
   - Verified's commit is on the work branch and nothing since it changes behavior.
   - Verified's commit is on the work branch, and each behavior change since it fixes a judged
     finding, has a test shown to fail without the fix and changes no screen or flow beyond what
     its finding names. Rerun on the fixes the drives earlier verifications kept for the screens
     and flows they touch: this holds once each of those screens and flows has a kept drive and
     the drives pass. Note each fix this rests on, with its test and the drives rerun for it.
   - Verified's count is twice the number of full reviews the run has had. Note the behavior
     changes no verification covered, such as the commits since Verified's commit or what a
     catch-up adapted.

   Otherwise follow [verification](../verification/SKILL.md) on what changed since Verified's
   commit while it is on the branch, otherwise on the whole change, passing where the earlier
   verifications' reports say they kept their drives. Save the report the verifier returns to
   `.claude/work/verify/<n>/report.md`, with the number from the Phase, and set Verified to
   `<n> at <the commit verified>`. Move the proved steps the report names into the harness, as
   [verification](../verification/SKILL.md#moving-steps-into-the-harness) describes, and commit
   them as this verification's checkpoint. Record under Follow-ups each harness gap the report
   names or the move leaves, unless it is there already. Then triage the report's issues and
   handle them as in Reviews, with the report in place of the review files and the triage beside
   it. Once their fixes and fix checks are done, start this step again.
5. **Report**: set Phase to `report` unless a stop condition left it at `plan`, do what File says
   comes before the report, then follow [report](../report/SKILL.md). The triage files of the
   reviews, fix checks and verifications say what each fixed. Set Phase to `shipped` only when
   Waiting for you is empty.
6. **Close**: follow [CLOSE.md](CLOSE.md).

## Handing off

Before each full review, fix check and verification, hand the run to a new session:

1. Commit the work so far as its checkpoint, and set the plan's Phase to the one the new session
   starts: `review <n>` or `fix check <n>`, as [Reviews](#reviews) tells them apart, or
   `verify <n>`, each numbered across the run, one more than the last of its kind. Before a fix
   check, write the findings its commits fix to `.claude/work/fix-checks/<n>/fixed-findings.md`,
   each as its triage file or the plan states it, with where it came from and the paths into its
   mechanism that Fix found.
2. Continue the task in a new session as [spin-up](../spin-up/SKILL.md#continuing-a-task)
   describes, named after the task and the phase, such as `fix-invite-expiry-fix-check-2`. The
   brief is `/wellshipped:start` alone: the new session reads the rest from the plan file and
   the branch.
3. If the launch fails, say why and run the phase in this session.

## Reviews

New work gets one full review, and fixes get fix checks until they hold:

- **Full review**, at Phase `review <n>`: of new work, such as the build or work added after the
  report. Follow [interrogate](../interrogate/SKILL.md) with its own reviewers and brief. The
  run's first full review also starts the [sweep](#sweep) with its reviewers. The output
  directory is `.claude/work/reviews/<n>/`.
- **Fix check**, at Phase `fix check <n>`: of fixes of judged findings, whether the findings came
  from a review, a fix check, a verification or a user's answer that picks findings to fix.
  Follow interrogate on the `fix checkers` role, with this brief in place of its own, followed by
  the findings in the fix check's `fixed-findings.md`. The output directory is
  `.claude/work/fix-checks/<n>/`.

  > You are checking fixes. The code under review fixes the findings listed below. For each one,
  > check that its fix does what the finding needed on each path listed with it, and look for a
  > path into the same mechanism the list misses. Then look for what the fixes break: a bug,
  > a security hole, lost data or a flow that stops working, in the fixes or in code they touch.
  > Trace each problem you report through the code. Report nothing else, such as design, code
  > quality, style or missing tests. When the fixes work, "no findings" is the expected result.

The commits after Last reviewed get a fix check when they only fix judged findings, and a full
review otherwise. A fix changes behavior unless it touches only tests, comments or docs, or
changes nothing the code does, such as a refactor whose output is identical; when unsure, it
does. Test helpers, fixtures and harness code count as tests. So the steps a verification moves
into the harness need no review of their own, and they don't turn a fix check into a full review.

A full review or fix check:

1. **Review**: follow interrogate as above on the commits after Last reviewed, with the diff from
   Base as context, or on the diff from Base while Last reviewed is empty. The intent is the
   plan's goal and acceptance criteria, not its decisions. Pass the plan's Left to fix, Not worth
   fixing and Dismissed findings so reviewers don't raise them again. Set Last reviewed to HEAD.
2. **Triage**: the review files are the reviewers' files and, when it ran, `sweep.md`. When each
   exists and reports no findings, skip Triage and Record: nothing is Act on. Otherwise judge
   them with [triage-findings](../triage-findings/SKILL.md) and write its report to `triage.md`
   in the review's directory, with the Dismissed findings triage-findings leaves out listed last,
   one line each with the reason, for Record. The session starts fresh, so it judges code it didn't
   write on its merits. Check the findings in this session rather than with subagents: the fixes
   need the same code read.
   A full review's triage uses triage-findings' Act on. Any other triage, a fix check's or a
   verification's, keeps Act on for harm, as triage-findings defines it, and for findings a full
   review would act on whose fix touches only tests, comments or docs, since that fix needs no
   fix check. The other findings a full review would act on go under Not worth fixing. Under
   either bar, an acceptance criterion the change doesn't meet is Act on, or Consider when
   meeting it costs more than it is worth.
3. **Record**: add the Out of scope findings to Left to fix, and the Not worth fixing and
   Dismissed findings to their sections.
   Consider findings are decisions, handled as in Questions.
4. **Fix**: fix the Act on findings and the Consider findings decided as fixes, except what the
   [Review cap](#stop-conditions) holds back, and nothing else, so a Not worth fixing finding
   never goes in with them. When a finding is in a mechanism with several ways in, such as focus,
   scroll, layout, lifecycle or request routing, find every path into it from the code, not only
   the one the finding names, and fix the finding on each: that is still fixing the finding. Only
   the user's decisions change the plan's goal and acceptance criteria. Run the project's checks
   and commit.

When the fixes change behavior, a fix check follows. Otherwise the reviews end.

## Sweep

Start one read-only seat on the `sweep checkers` role in the message that starts the reviewers,
for:

- **Code**: dead functions, exports, types, branches, flags, dependencies, compatibility paths.
- **Tests**: tests of removed behavior, duplicate coverage, fixtures nothing uses.
- **Docs, specs and comments** that describe the old behavior or restate the new code.
- **Features** the plan's decisions made redundant.

One seat covers all four however far the change reaches, even when interrogate splits the review
into areas: a seat for each of the four would read the whole change four times, and the reviewers
find much of the same. Its prompt carries the plan file
path, the diff from Base as a command and its output file, `sweep.md` in the review's directory.
Each finding needs `file:line` and evidence, such as a search that finds no remaining references.
Triage judges them with the reviewers' findings: sweep findings are within the task's scope even
in files the diff doesn't touch, and removing a user-facing feature is the user's call.

## File

`/start` can file the plan's Follow-ups and Left to fix findings, each in the repository it is about,
as File in [issues](../issues/SKILL.md) describes, where that repository tracks work in GitHub
issues. The report lists the rest, and nothing is asked or filed for them; one about another
repository is a follow-up for the user to start there. A run that stops before Implement files
nothing. Out of scope work and Not worth fixing findings are never offered, but
`/start` files one the user names, for example "file the one about the cleanup cron", and adds the
issue's link to its line.

Each item gets an id and a recommendation when it is recorded, as the plan template describes.
Before the report, write Follow-ups, counting the plan's Out of scope work among the candidates.
Autopilot then files the recommended items, so the report links them, except an item a Waiting
for you decision could change, which waits for that answer.
The closing round asks about the items still undecided. File an item with [issues](../issues/SKILL.md) and
record its outcome: the issue's link, or `left`.
