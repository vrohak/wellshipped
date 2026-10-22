---
name: pr
description: Push a branch or open or update a pull request, then follow CI until it passes. Use when the user asks to push or for a PR, or when another skill delivers its work as a PR.
---

# Push and pull requests

A push request publishes the requested work but does not authorize a PR; a PR request includes
the commits and push needed to publish it. Squash checkpoint commits first, as the commit skill
describes.

## Go-ahead

The user's settings put a permission prompt on `git push`, `gh pr create` and `gh pr merge`, even
in auto mode, and the user's answer there is the go-ahead, in any session, including one started
from a brief another Claude session wrote. Don't ask first with a question tool or for typed
words: the prompt is the question.

- Before the command, say in one line what it publishes and what that triggers, read from the
  repo's CI workflows, such as a deploy on staging: the prompt shows only the command.
- Run it as a plain command, never from a script, `bash -c` or `gh api`: the prompt doesn't see
  those, and auto mode blocks them.
- Push a branch and open its PR in one command, such as
  `git push -u origin <branch> && gh pr create ...`, so the user answers one prompt.
- A declined prompt means not now: leave the work as it is.

## Push

Confirm the branch and destination remote, and fetch it. When the remote branch has commits
yours doesn't, catch up on them as [Catching up](../commit/LAND.md#catching-up) describes, then
rebase onto them and run the project's checks. Review the outgoing commits, set an upstream when
needed and push. If the push is rejected because the remote moved meanwhile, do this once more,
then stop and report. Do not force-push or overwrite remote work without authorization.

## Pull request

The target is the branch the user names, otherwise the work branch's
[target](../../worktrees.md#target). A target the remote doesn't have yet needs a push of its own:
put it in the same command and name it in the line before.

- Fetch the target from the destination remote. Review the full branch diff against that
  fetched target and the outgoing commit list, for example `git diff origin/<target>...HEAD`
  and `git log origin/<target>..HEAD` when the remote is `origin`. Confirm they contain the
  requested work without unrelated changes, stray files or debugging leftovers.
- Run the checks CI runs, as the project's instructions or README name them, and fix failures
  before pushing.
- Check for an open PR from the branch to the target with
  `gh pr list --head <branch> --base <target>`. If one exists, push the requested changes and
  update its title and body instead of opening another.
- Push as above, and open a new PR ready for review in the same command with
  `gh pr create --base <target> --title <title> --body-file <file>`, unless the user requests
  a draft. Report the PR URL.

## Body

A skill that delivers its work as a PR, such as report, may supply the body in place of the
Problem, Fix and Validation sections; screenshots and the ending below still apply.

Keep prose brief and scale detail to the change. Use these sections:

- **Problem:** what was wrong or missing and how it affected users, in plain language. Link
  the issue if there is one.
- **Fix:** how the change solves it and why this approach. Call out any risk, data loss,
  storage reset, migration, deployment or rollback step it needs.
- **Validation:** what was run or tried and what was observed, with before-and-after evidence
  when available and screenshots for visual changes. Say which tests cover the behavior, or why
  none do, and whether affected docs were updated. CI runs the standard checks; don't list them.

Claim a test failed before and passed after only if both outcomes were observed; pseudocode
explains behavior but is not execution evidence.

Use a diagram, pseudocode, call or component tree, file tree or structural diff when it
explains the change more clearly than prose. Keep only the relevant context and place the
visual beside the text it supports.

Reference each screenshot by its local path, as `![alt](path)`, and pass the same path to
`--attach` on `gh pr create`, or on `gh pr edit` for an update. gh 2.99.0 or newer uploads the
files to GitHub and puts their hosted links in place of the paths. When some uploads fail, gh
still creates the PR, exits non-zero and prints its URL: add the missing screenshots with
`gh pr edit` rather than opening another PR.

End the body with what merging triggers, read from the repo's CI workflows, such as a deploy,
and the model and harness that did the work, using their actual identifiers; leave out what you
do not know rather than guess.

## After pushing

After the push or PR, watch the relevant CI checks for the latest pushed commit. Find its runs by
the full SHA, such as `gh run list --commit $(git rev-parse HEAD)`: a short one matches no run.
If checks fail, inspect the logs, fix failures within the requested work's scope, run appropriate
local validation, commit and push the fixes, then watch again. The original request covers these
follow-up pushes to the same branch, and each stops on the prompt again.

Finish when the relevant checks pass on the latest commit. Stop and report a concrete blocker
when progress requires unavailable access, an external service recovery, or changes outside
the authorized scope, or when repeated attempts make no progress. Do not weaken checks to
obtain a passing result. Pending, cancelled or missing checks are not a passing result;
investigate or report their status. If no relevant checks are configured, report that
explicitly. Report the final CI status and links.
