---
name: commit
description: Commit work in a git repo, including checkpoint commits, squashing them and landing a work branch on the default branch. Use whenever committing or landing; pushing and pull requests belong to the pr skill.
---

# Commit

Stage only the task's changes, and review the staged diff before committing.

Use a Conventional Commit title in plain language that says why the change matters, for
example `fix(pwa): tiles no longer flash when replaced`. The scope is the app, package or
feature the change is about. Follow the repo's own convention when its history uses another.

Mark a change that breaks what is already installed or deployed, such as stored data that needs
a reset, apps on an older version or an API's callers, with `!` after the scope
(`feat(api)!: ...`), and add a `BREAKING CHANGE:` footer, beside any `Fixes #<n>`, that says
what breaks and the reset, migration or deployment step it needs.

Before committing a fix in a repo that tracks work in GitHub issues, follow Finish in the issues
skill: it finds the issue the fix resolves and says how the commit references it. Checkpoints skip
it; the commit that squashes them doesn't.

## Checkpoints

Commits titled `wip(...)` are checkpoints, not history. Before the work leaves the branch, by
a push, a PR, a landing or a request for a final commit, squash them into commits that stand
on their own, usually one: `git reset --soft` to the commit before the first checkpoint, then
commit. Never squash past a commit that was pushed.

## Landing and catching up

To land a work branch on the default branch, or to catch up on commits the work doesn't have
before a landing or a push, follow [LAND.md](LAND.md).
