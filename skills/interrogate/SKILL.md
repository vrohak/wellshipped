---
name: interrogate
description: Adversarial review of code changes by one reviewer per configured model, for each area of a big change, merged and judged with triage-findings.
disable-model-invocation: true
---

# Interrogate

Spawn one reviewer per configured model to adversarially review code changes. Reviewers of the same code get the same prompt. The adversarial signal comes from model diversity, not assigned personas. A change too big for one reviewer to read closely is split into areas, each with reviewers of its own, and one more reviewer looks at how they fit together (Step 3).

The deliverable is a synthesized verdict. Do NOT auto-apply changes.

## Step 1, Determine Scope

Identify what to review from context:

- If the user points at specific files or a diff, use that
- If the work is uncommitted, review `git diff HEAD` plus untracked files
- If on a work branch, review `git diff <target>...HEAD` against its [target](../../worktrees.md#target) for the full changeset
- If the user's message references recent work, find the relevant files

Reviewers read the code themselves, so give them the scope, not its contents: a command that runs from anywhere and always shows the same change, such as `git -C <repo> diff <commit>..<commit>` with commit ids, or the files' paths. Snapshot anything else, such as uncommitted work or a pull request, into a file in the scratchpad with a shell redirect (`git diff HEAD > <file>`), so every reviewer reads the same change, and give reviewers its path and the paths of untracked files.

## Step 2, State the Intent

Before spawning reviewers, state the intent explicitly: the outcome the change is for and the criteria it must meet, not how it gets there. Leave out design decisions, such as those in a plan, so reviewers judge the approach on its merits instead of anchoring on the author's. Derive the intent from:

- The user's message
- Commit messages
- PR description if one exists
- The code itself

Write one clear paragraph, plus the acceptance criteria when there are some. If you're unsure about the intent, ask the user before proceeding.

## Step 3, Spawn Reviewers

Launch all reviewers in a single message. Read [roles.md](../../models/roles.md) and start one read-only seat per entry of the caller's role, or of `interrogate reviewers` when it names none, labeled Reviewer A, B, and so on.

With `interrogate reviewers`, split a change too big for one reviewer to read closely, such as several features or thousands of changed lines of code and tests (not counting lockfiles and data files), into areas, such as the features or subsystems it changes. Every changed file belongs to one area. Each area gets one seat per entry of the role, with the area as its scope, such as the diff limited to the area's paths, and the rest of the change as context. One more seat, on the `interrogate whole-change reviewer` role, reviews the whole change for what no area's reviewers can see: the seams between areas and the design as a whole. Keep the seats within the fan-out limit in `roles.md`, merging areas when there are too many.

Read `references/reviewer-prompt.md` and fill in the template with:
1. The brief: the caller's when it passes one, otherwise the text of `references/full-review-brief.md`, with the absolute paths of `references/rubric.md` and `references/code-quality-review.md` filled in. The whole-change reviewer's brief continues with the text of `references/whole-change-brief.md`, with each area's name and paths filled in
2. The stated intent
3. The repo path and the scope from Step 1, or the area's
4. The context, as a command like the scope: the already-reviewed context when the caller provides it, and for an area, the rest of the change
5. The findings judged in earlier reviews, when the caller provides them

Drop a section with nothing to fill. Reviewers of the same scope get the filled template as one shared prompt file, as `roles.md` describes.

When the caller names an output directory, each reviewer's findings go to `<dir>/<label>.md`: a GPT seat's through the output file of `codex-run.sh`, and an Opus seat's by writing that file itself and replying with only its path.

## Step 4, Synthesize

When `/start` runs this skill, stop before this step: its Triage step merges and judges the reviewers' files.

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
- Reviewer [label]: [model name], [its area or the whole change, when the change was split], [N findings] (one bullet per reviewer)

### Findings
[The triage-findings report.]

### Agreement Map
[Where did models agree, where did they diverge, and what does the pattern of agreement/disagreement tell us?]
