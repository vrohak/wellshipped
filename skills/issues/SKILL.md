---
name: issues
description: Start, finish and file work on a repo's GitHub issues and the project board linked to it. Use in repos that track work in GitHub issues, when a task names an issue, before committing a fix, or when a task ends with a bug or follow-up work outside its scope.
---

# Issues and the board

Find the repo's board with `gh repo view --json projectsV2`; when several are linked, ask which
one. Its README defines the columns, triage and where specs live; read it once per session with
`gh project view <number> --owner <owner> --format json --jq .readme`. An issue links the spec
section it concerns instead of restating it. Without a board, skip the board steps.

People triage; agents do not. Never set priority, a milestone or another board field, move an
item anywhere but In progress, or close an issue except by fixing it. Start and finish without
asking; file only what the user picks:

- **Start:** when a task works on an issue, move it to In progress, following what the README
  says about parent issues.
- **Finish:** before committing a fix, search open issues for the problem it solves
  (`gh issue list --search "<words>"`), since the task may not have named one. End the body of a
  commit that resolves an issue with `Fixes #<n>`; the issue closes when the commit reaches the
  default branch on GitHub. Partial work references it as `Refs #<n>`, which closes nothing.
  Before the issue closes, comment what changed and how it was verified if the commit does not
  say it.
- **File:** a bug you found, or follow-up work the task's scope left out, can become an issue.
  Search for each first (`gh issue list --state all --search "<words>"`); a match gets a comment
  instead of a new issue. Then ask the user which to file, recommending file or leave for each
  with the reason, and file only those. Under ship, its File section decides which items get
  filed and when. Create an issue with `gh issue create --title <title> --body-file <file>`,
  adding `--type Bug|Task|Feature` when the repo's owner defines issue types and `--parent <n>`
  when it belongs to a larger issue. Keep it short and about the problem only: the title names
  the problem, and the body says what is wrong or missing, how it affects people, and the
  evidence. Never suggest a fix or how to build it. Give the evidence as text, such as the steps,
  the failing assertion or the error, never as a local path: other machines can't open it, and
  working files get deleted. Report each issue's link to the user.

## Moving an item

These commands need the token's `project` scope; if they fail on scope, ask the user to run
`gh auth refresh -s project`.

```sh
owner=$(gh repo view --json owner --jq .owner.login)
number=<board number>
project=$(gh project view "$number" --owner "$owner" --format json --jq .id)
status='.fields[] | select(.name=="Status")'
field=$(gh project field-list "$number" --owner "$owner" --format json --jq "$status | .id")
option=$(gh project field-list "$number" --owner "$owner" --format json \
  --jq "$status | .options[] | select(.name | ascii_downcase == \"in progress\") | .id")
item=$(gh project item-add "$number" --owner "$owner" --url <issue-url> --format json --jq .id)
gh project item-edit --project-id "$project" --id "$item" --field-id "$field" --single-select-option-id "$option"
```
