---
name: issues
description: Pick, start, finish and file work on a repo's GitHub issues and the project board linked to it. Use in repos that track work in GitHub issues, when the user asks what to work on, when a task names an issue, before committing a fix, or when a task ends with a bug or follow-up work outside its scope.
---

# Issues and the board

Find the repo's board with `gh repo view --json projectsV2`; when several are linked, ask which
one. Its README defines the columns, triage and where specs live; read it once per session with
`gh project view <number> --owner <owner> --format json --jq .readme`. An issue links the spec
section it concerns instead of restating it. Without a board, skip the board steps.

People triage; agents only carry out what the user decides. Unless the user or the README decided
it, never set priority, a milestone or another board field, move an item anywhere but In
progress, or close an issue except by fixing it. Start and finish without asking; file only what
the user picks:

- **Pick:** when the user asks what to work on, list the board's Ready issues with the command
  below and offer them in the order the README gives, leaving out any it says aren't next.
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
  adding `--type Bug|Task|Feature` when the repo's owner defines issue types, `--parent <n>`
  when it belongs to a larger issue, `--label` for each existing label whose description fits, and
  `--milestone <title>` when the README's triage gives new issues one. Never create a label unless
  the user asks for it; if a new one seems useful, say so in your report. Keep it short and about
  the problem only: the title names the problem, and the body says what is wrong or missing, how
  it affects people, and the evidence. Never suggest a fix or how to build it. Give the evidence
  as text, such as the steps, the failing assertion or the error, never as a local path: other
  machines can't open it, and working files get deleted. Suggest each filed issue's priority, as
  below, with a one-sentence rationale from the README's priority definitions. Report each
  issue's link to the user.
- **Triage:** when the user decides an issue's priority, milestone, column or that it won't be
  done, apply that and whatever the README's triage says follows from it, such as moving the issue
  to Ready once it has a priority. Close what won't be done with
  `gh issue close <n> --reason "not planned"`, adding the user's reason as `--comment` when they
  give one. When the user asks to triage, suggest a priority for each issue in the untriaged
  column that has none and no pending suggestion, and move on, as the README's triage says, any
  issue in that column that now has a priority.

## Board commands

These need the token's `project` scope; if they fail on scope, ask the user to run
`gh auth refresh -s project`.

List a column's open issues with their milestone and priority, which `gh project item-list` leaves
out when priority is an issue field:

```sh
owner=$(gh repo view --json owner --jq .owner.login)
number=<board number>
column=Ready
gh api graphql -f owner="$owner" -F number="$number" -f filter="status:\"$column\" is:open" \
  -f query='query($owner: String!, $number: Int!, $filter: String!) {
  repositoryOwner(login: $owner) { ... on ProjectV2Owner { projectV2(number: $number) {
    items(first: 100, query: $filter) { nodes {
      board: fieldValueByName(name: "Priority") {
        ... on ProjectV2ItemFieldSingleSelectValue { name } }
      content { ... on Issue { number title milestone { title }
        issueFieldValues(first: 20) { nodes { ... on IssueFieldSingleSelectValue {
          name field { ... on IssueFieldSingleSelect { name } } } } } } } } } } } } }' \
  --jq '.data.repositoryOwner.projectV2.items.nodes[]
    | (.board.name // ([.content.issueFieldValues.nodes[]
        | select(.field.name == "Priority") | .name] | first)) as $p
    | "#\(.content.number)\t\(.content.milestone.title // "-")\t\($p // "-")\t\(.content.title)"'
```

Move an item to a column:

```sh
owner=$(gh repo view --json owner --jq .owner.login)
number=<board number>
column='In progress'
project=$(gh project view "$number" --owner "$owner" --format json --jq .id)
status='.fields[] | select(.name=="Status")'
field=$(gh project field-list "$number" --owner "$owner" --format json --jq "$status | .id")
option=$(gh project field-list "$number" --owner "$owner" --format json \
  --jq "$status | .options[] | select(.name | ascii_downcase == (\"$column\" | ascii_downcase)) | .id")
item=$(gh project item-add "$number" --owner "$owner" --url <issue-url> --format json --jq .id)
gh project item-edit --project-id "$project" --id "$item" --field-id "$field" --single-select-option-id "$option"
```

A board's single-select field is set the same way with its name in place of Status. A field the
board lists with no options, such as Priority in an organization, is the organization's issue
field and is set on the issue:

```sh
name=Priority
value=High
ids=$(gh api graphql -f owner="$owner" -f query='query($owner: String!) {
  organization(login: $owner) { issueFields(first: 50) { nodes {
    ... on IssueFieldSingleSelect { id name options { id name } } } } } }' \
  --jq ".data.organization.issueFields.nodes[] | select(.name == \"$name\")
    | \"\(.id) \(.options[] | select(.name == \"$value\") | .id)\"")
issue=$(gh issue view <n> --json id --jq .id)
gh api graphql -f issue="$issue" -f field="${ids% *}" -f option="${ids#* }" -f query='
  mutation($issue: ID!, $field: ID!, $option: ID!) { setIssueFieldValue(input: {
    issueId: $issue, issueFields: [{ fieldId: $field, singleSelectOptionId: $option }] }) {
    issue { number } } }'
```

To suggest a value instead of setting it, add `suggest: true, confidence: LOW|MEDIUM|HIGH,
rationale: "<why>"` to the field input; the user accepts or declines it on the issue. Suggesting
isn't setting: it needs no decision from the user. Where priority is a board field rather than an
issue field, there are no suggestions; give it in your report instead.
