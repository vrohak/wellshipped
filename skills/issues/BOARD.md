# Board commands

These are the commands for the board steps in [SKILL.md](SKILL.md), which says when each may
run. They need the token's `project` scope; if they fail on scope, ask the user to run
`gh auth refresh -s project`. For an issue in another repository, name it: `gh repo view
<owner/repo>` and `gh issue view <n> --repo <owner/repo>`.

List a column's open issues in board order, with their milestone, priority and number of
sub-issues. `gh project item-list` leaves out priority when it is an issue field:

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
      content { ... on Issue { number title milestone { title } subIssuesSummary { total }
        issueFieldValues(first: 20) { nodes { ... on IssueFieldSingleSelectValue {
          name field { ... on IssueFieldSingleSelect { name } } } } } } } } } } } } }' \
  --jq '.data.repositoryOwner.projectV2.items.nodes[]
    | (.board.name // ([.content.issueFieldValues.nodes[]
        | select(.field.name == "Priority") | .name] | first)) as $p
    | "#\(.content.number)\t\(.content.milestone.title // "-")\t\($p // "-")\tsub-issues: \(.content.subIssuesSummary.total)\t\(.content.title)"'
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
board lists with no options, such as Priority or Effort in an organization, is the
organization's issue field and is set on the issue, one field per run:

```sh
owner=$(gh repo view --json owner --jq .owner.login)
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

Suggest a value instead of setting it with this, where `confidence` is `LOW`, `MEDIUM` or `HIGH`;
the user accepts or declines it on the issue. Suggesting isn't setting: it needs no decision from
the user. Where priority or effort is a board field rather than an issue field, there are no
suggestions; give it in your report instead.

```sh
owner=$(gh repo view --json owner --jq .owner.login)
name=Priority
value=High
confidence=MEDIUM
rationale='<why, in 280 characters at most>'
ids=$(gh api graphql -f owner="$owner" -f query='query($owner: String!) {
  organization(login: $owner) { issueFields(first: 50) { nodes {
    ... on IssueFieldSingleSelect { id name options { id name } } } } } }' \
  --jq ".data.organization.issueFields.nodes[] | select(.name == \"$name\")
    | \"\(.id) \(.options[] | select(.name == \"$value\") | .id)\"")
issue=$(gh issue view <n> --json id --jq .id)
gh api graphql -f issue="$issue" -f field="${ids% *}" -f option="${ids#* }" \
  -f confidence="$confidence" -f rationale="$rationale" -f query='
  mutation($issue: ID!, $field: ID!, $option: ID!, $confidence: IssueEventConfidenceLevel!,
    $rationale: String!) { setIssueFieldValue(input: { issueId: $issue, issueFields: [{
    fieldId: $field, singleSelectOptionId: $option, suggest: true, confidence: $confidence,
    rationale: $rationale }] }) { issue { number } } }'
```
