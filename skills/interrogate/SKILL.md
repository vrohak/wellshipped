---
name: interrogate
description: Adversarial review of code changes by one reviewer per configured model, merged and judged with triage-findings.
disable-model-invocation: true
---

# Interrogate

Spawn one reviewer per configured model to adversarially review code changes. Each model gets the same prompt and rubric. The adversarial signal comes from model diversity, not assigned personas.

The deliverable is a synthesized verdict. Do NOT auto-apply changes.

## Step 1, Determine Scope

Identify what to review from context:

- If the user points at specific files or a diff, use that
- If the work is uncommitted, review `git diff HEAD` plus untracked files
- If on a work branch, run `git diff <target>...HEAD` against its [target](../../worktrees.md#target) for the full changeset
- If the user's message references recent work, gather the relevant files

Package the diff (or file contents) plus any surrounding context files the reviewers need to understand the code.

## Step 2, State the Intent

Before spawning reviewers, state the intent explicitly: the outcome the change is for and the criteria it must meet, not how it gets there. Leave out design decisions, such as those in a plan, so reviewers judge the approach on its merits instead of anchoring on the author's. Derive the intent from:

- The user's message
- Commit messages
- PR description if one exists
- The code itself

Write one clear paragraph, plus the acceptance criteria when there are some. If you're unsure about the intent, ask the user before proceeding.

## Step 3, Spawn Reviewers

Launch all reviewers in a single message. Read [roles.md](../../models/roles.md) and start one read-only seat per `interrogate reviewers` entry, labeled Reviewer A, B, and so on.

Read `references/reviewer-prompt.md` and fill in the template with:
1. The stated intent
2. The diff or file contents
3. The review rubric from `references/rubric.md`
4. The code-quality lens from `references/code-quality-review.md`, except in a fix round
5. Already-reviewed context, findings judged in earlier rounds and, in a fix round, the findings the code fixes, when the caller provides them; otherwise drop those sections

The same filled template goes to all reviewers.

A fix round reviews code that only fixes findings from an earlier round. Its reviewers check that each fix works and what it breaks, not the design of the whole change again, so they get no code-quality lens.

When the caller names an output directory, each reviewer's findings go to `<dir>/<label>.md`: a GPT seat's through the output file of `codex-run.sh`, and an Opus seat's by writing that file itself and replying with only its path.

## Step 4, Synthesize

When `ship` runs this skill, stop before this step: its triage seat merges and judges the reviewers' files.

As results come back, build a unified picture:

1. **Parse all findings** from the reviewers
2. **Identify consensus**. Findings raised by 2+ models independently are highest signal.
3. **Identify lone-model findings**. Still worth reading, but weight accordingly.
4. **Deduplicate**. Different models may describe the same issue differently. Merge these and note which models raised it.
5. **Note disagreements**. If one model flags something and another explicitly says the opposite, that's useful context for the verdict.

## Step 5, Lead Judgment

Judge the merged findings with the `triage-findings` skill.

## Output Format

Present the verdict in this structure:

### Intent
> [The stated intent paragraph from Step 2]

### Reviewers
- Reviewer [label]: [model name], [N findings] (one bullet per reviewer)

### Findings
[The triage-findings report.]

### Agreement Map
[Where did models agree, where did they diverge, and what does the pattern of agreement/disagreement tell us?]
