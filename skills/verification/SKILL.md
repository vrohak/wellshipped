---
name: verification
description: Verify a change by every means that fits it, from the project's checks to driving the affected features in the running app, and report with evidence. The steps it writes for later verifications go into the project's verification harness. /start runs it.
disable-model-invocation: true
---

# Verification

Start one seat on the `verifier` role ([roles.md](../../models/roles.md)). It must not edit
tracked files. Probes go in a scratch directory. Evidence goes where the project's verification
skill puts it, otherwise in `.claude/work/evidence/` with the task's
[working files](../../worktrees.md#working-files). Its prompt carries the change's intent and
acceptance criteria (the plan file, if there is one), the diff range and whether it is the whole
change or what changed since an earlier verification of it, the repo path, where evidence goes,
where earlier verifications of the change kept their drives, if any ran, and this brief:

- When earlier verifications of the change kept drives, first rerun those that cover what the
  diff range touches. When the range is what changed since an earlier verification, the rest of
  this brief applies to what changed: features and acceptance criteria it doesn't touch keep the
  earlier results and get no fresh drives.
- Use every kind of verification the change can affect, and name the kinds skipped and why:
  the project's checks and tests, the build, API contracts, migrations against existing data,
  and the running app.
- Drive each user-facing feature the change touches the way a user would. Use the project's
  verification skill (`.claude/skills/verify-*`) when there is one; otherwise use its e2e
  harness or its run instructions. Capture the action and the resulting state, side effects
  included.
- Check each acceptance criterion and say how it was proved, or that it couldn't be.
- Try the cases the change makes likely to break: edge inputs, failure and retry paths, old
  stored data and concurrent use.
- Report PASS, ISSUES or BLOCKED for each check, with evidence, and list what remains unverified
  and why. The report is your reply, not a file: Claude Code refuses a subagent's report file.
- Write each step or helper your drives need that the project's verification harness lacks, and
  that later verifications would need again, where the project's verification skill says,
  otherwise beside your drives. Write it as it would sit in the harness, and use it in your
  drives. Keep your drives and those steps where that skill keeps drives after cleanup,
  otherwise with the evidence, so later verifications can rerun them. In the report, say where
  they are kept and which screens and flows each drive covers, and name each such step a drive
  proved, with that drive.
- Name a step you couldn't write that way, such as one that needs product code or a change to an
  existing step or fixture that was already wrong, as a harness gap: a follow-up, not an issue
  with the change.
- Report an existing step or fixture that fails because of the change as an issue with the
  change, whether the step or the change is wrong. It fails because of the change when it relies
  on a label, route or flow the change altered, or passes on the commit before the change.

Run on its own, report the results to the user, judge the issues with the `triage-findings`
skill and offer to move the proved steps the report names into the harness, as below. Under
`/start`, hand the results back to it: it moves the steps itself.

## Moving steps into the harness

The session that started the verifier moves each proved step the report names into the project's
verification harness, as additions only: existing steps and fixtures stay as they are, and the
project's checks and the suites that import the harness must pass, apart from the failures the
report names as issues with the change. A step that can't move that way is a harness gap too.
Verification must not change what it verifies, and additions that break none of those suites
don't.
