---
name: issues
description: Start, finish, file and triage work on a repo's GitHub issues and the project board linked to it. Use in repos that track work in GitHub issues, when a task names an issue, before committing a fix, when a task ends with a bug or follow-up work outside its scope, or when the user triages. Picking what to work on next belongs to next-issues.
---

# Issues and the board

Find the repo's board with `gh repo view --json projectsV2`; when several are linked, ask which
one. Its README defines the columns, triage and where specs live; read it once per session with
`gh project view <number> --owner <owner> --format json --jq .readme`. An issue links the spec
section it concerns instead of restating it. Without a board, skip the board steps; with one,
run them with the commands in [BOARD.md](BOARD.md).

People triage; agents only carry out what the user decides. Unless the user or the README decided
it, never set priority, a milestone or another board field, move an item anywhere but In
progress, or close an issue except by fixing it. Start and finish without asking; file only what
the user picks:

- **Pick:** [next-issues](../next-issues/SKILL.md) picks what to work on next.
- **Start:** when a task works on an issue, move it to In progress, following what the README
  says about parent issues.
- **Finish:** before committing a fix, search open issues for the problem it solves
  (`gh issue list --search "<words>"`), since the task may not have named one. End the body of a
  commit that resolves an issue with `Fixes #<n>`; the issue closes when the commit reaches the
  default branch on GitHub. Partial work references it as `Refs #<n>`, which closes nothing.
  Before the issue closes, comment what changed and how it was verified if the commit does not
  say it.
- **File:** a bug you found, or follow-up work the task's scope left out, can become an issue in
  the repository it is about, which isn't always the session's: one about this plugin, found
  during a project's task, belongs to the plugin's repository. For another repository, run the
  steps below there: find its board with `gh repo view <owner/repo> --json projectsV2` and read
  its README, and pass `--repo <owner/repo>` to each `gh issue` command. `gh repo view --json
  nameWithOwner`, run in a checkout of it, names it. When it doesn't track work in GitHub issues,
  such as one with no issues filed, file nothing there: tell the user about the item as a
  follow-up to start in that repository with [spin-up](../spin-up/SKILL.md).
  Search for each first (`gh issue list --state all --search "<words>"`); a match gets a comment
  instead of a new issue. Then ask the user which to file, recommending file or leave for each
  with the reason, and file only those. Under `/start`, its File section decides which items get
  filed and when. Create an issue with `gh issue create --title <title> --body-file <file>`,
  adding `--type Bug|Task|Feature` when the repo's owner defines issue types, `--parent <n>`
  when it belongs to a larger issue, `--label` for each existing label whose description fits, and
  `--milestone <title>` for the milestone the README's triage puts the issue in, judged issue by
  issue; leave it off when the issue can wait or you're unsure. Never create a label unless
  the user asks for it; if a new one seems useful, say so in your report. Keep it short and about
  the problem only: the title names the problem, and the body says what is wrong or missing, how
  it affects people, and the evidence. Never suggest a fix or how to build it. Give the evidence
  as text, such as the steps, the failing assertion or the error, never as a local path: other
  machines can't open it, and working files get deleted. Suggest each filed issue's priority and
  effort, skipping a field neither the owner nor the board has, as BOARD.md describes, each with
  a one-sentence rationale from the README's definitions. Report each issue's link to the user.
- **Triage:** when the user decides an issue's priority, milestone, column or that it won't be
  done, apply that and whatever the README's triage says follows from it, such as moving the issue
  to Ready once it has a priority. Close what won't be done with
  `gh issue close <n> --reason "not planned"`, adding the user's reason as `--comment` when they
  give one. When the user asks to triage, suggest a priority and effort, as File does, for each
  issue in the untriaged column, skipping a field that has a value or a pending suggestion, and
  move on any issue there that now has what the README's triage asks for, such as a priority.
