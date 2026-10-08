---
name: commit
description: Commit work in a git repo, including checkpoint commits and squashing them. Use whenever committing; pushing and pull requests belong to the pr skill.
---

# Commit

Stage only the task's changes, and review the staged diff before committing.

Use a Conventional Commit title in plain language that says why the change matters, for
example `fix(pwa): tiles no longer flash when replaced`. The scope is the app, package or
feature the change is about. Follow the repo's own convention when its history uses another.

Before committing a fix in a repo that tracks work in GitHub issues, follow Finish in the issues
skill: it finds the issue the fix resolves and says how the commit references it.

## Checkpoints

Commits titled `wip(...)` are checkpoints, not history. Before the work leaves the branch, by
a push, a PR, ship's Land or a request for a final commit, squash them into commits that stand
on their own, usually one: `git reset --soft` to the commit before the first checkpoint, then
commit. Never squash past a commit that was pushed.
