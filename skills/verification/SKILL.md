---
name: verification
description: Verify a change by every means that fits it, from the project's checks to driving the affected features in the running app, and report with evidence. /ship runs it.
disable-model-invocation: true
---

# Verification

Start one seat on the `verifier` role ([roles.md](../../models/roles.md)). It must not edit
tracked files. Probes go in a scratch directory. Evidence goes where the project's verification
skill puts it, otherwise in `<task-slug>/` in the keep folder
([work-folders.md](../../work-folders.md)), so a report's links to it outlive the session and the
task folder. Its prompt carries the change's intent and acceptance criteria (the plan file, if
there is one), the diff range, the repo path, where evidence goes and this brief:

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
  and why.

Run on its own, report the results to the user and judge the issues with the `triage-findings`
skill. Under ship, hand them back to ship.
