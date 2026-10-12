# Work folders

Skills keep a task's working files in the repo, out of git, and delete them when the task is done.

- **Task folder**: `.claude/work/<task-slug>/` at the root of the checkout the task runs in. It
  holds the plan, review files and anything else the task writes for itself. Every folder in
  `.claude/work/` except `keep/` belongs to one task.
- **Moving**: a task's folder stays with its work. A session that moves to another checkout, such
  as a linked worktree, or takes over a task whose folder is in another checkout, moves the
  folder there before going on.
- **Keep folder**: files meant to outlive the task, such as evidence a report links to or files
  the user asked to keep, go in `.claude/work/keep/` of the main checkout, the first path
  `git worktree list` prints. A linked worktree's own folder goes when the worktree does.
- **Ignore**: before writing the first file, add `.claude/work/` to the exclude file that
  `git rev-parse --git-path info/exclude` names, unless git already ignores it. In a linked
  worktree `.git` is a file, so `.git/info/exclude` doesn't exist there.
- **Cleanup**: delete a task's folder once its commits are on the default branch, or once the user
  says a task without commits is finished. A finished task's plan and reviews describe old work,
  and a later agent that finds them could take them as current. Never delete another task's
  folder or anything in `keep/`.
