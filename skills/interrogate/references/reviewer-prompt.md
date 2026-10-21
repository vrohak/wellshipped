# Reviewer Prompt Template

Fill in this template's placeholders as Step 3 of [SKILL.md](../SKILL.md) describes, including which brief goes in `{BRIEF}` and which reviewers share a filled copy.

---

{BRIEF}

## Intent

What this change is for:

> {INTENT}

Assume this goal is correct.

## Code Under Review

The repository is at `{REPO}`. The code under review is what this shows:

{SCOPE}

Read all of it before you start, then read the code around it as you need. Tool output gets cut off, so one command won't show a large change: list its files first, such as with `--stat`, then read it file by file, in parts where one file's diff is long.

## Context, Not Under Review

The rest of the change, which other reviews cover, is what this shows. Read it to understand the code under review. Raise a finding in it only when the code under review breaks it.

{CONTEXT}

## Already Judged

These findings were judged in an earlier review as not real, not worth fixing or outside the change, with the reason. Do not raise them again unless the code under review changes that reasoning.

{JUDGED_FINDINGS}

## Instructions

For each finding, provide:

1. **Severity**: `critical` | `warning` | `nit`
   - `critical`: Would cause bugs, data loss, security issues, or fundamentally broken behavior
   - `warning`: Design concern, maintainability risk, or correctness issue that isn't immediately broken but will cause pain
   - `nit`: Style, naming, minor improvement.
2. **Finding**: What the problem is, in concrete terms. Reference specific lines/functions.
3. **Evidence**: Why you believe this is a problem. Show your reasoning. Don't just assert.
4. **Suggestion** (optional): What you'd do instead, if you have a concrete alternative. Skip this if you don't have a clear fix.

## What Makes a Good Finding

- It references specific code, not vague concerns ("this could be better")
- It explains WHY something is a problem, not just THAT it is
- It distinguishes between "this is broken" and "I would have done this differently"
- It considers the stated intent. A finding that ignores the context of what's being built is a bad finding

## What to Avoid

- Restating what the code does without identifying a problem
- Praising the code. If you find nothing wrong, say "no findings" and stop.

## Output

Start with one line that says whether you read every file this prompt tells you to read and every file of the code under review, naming anything you couldn't read. Then return your findings as a structured list. If you have zero findings, say so. An empty review is a valid outcome.

```
## Findings

### 1. [Severity] Short title
**Location**: file:line or function name
**Finding**: What's wrong
**Evidence**: Why this matters
**Suggestion**: (optional) What to do instead

### 2. [Severity] Short title
...
```
