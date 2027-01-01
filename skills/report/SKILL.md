---
name: report
description: Present finished work for a reader who skims, as a private HTML page or, when asked, in the chat or as a pull request with screenshots. Decisions waiting come first and nothing is overstated. /start runs it.
disable-model-invocation: true
---

# Report

Build the report from the plan file `.claude/work/plan.md` and the work done. It goes on a
private HTML page, into a pull request when the plan's Delivery is `pr` or the user asks for a PR,
or in the chat when the user asks for it there. Set the plan's Report to where it went, so a later
run updates the same report.

## The reader

Write for the reader the user's instructions describe for reports. Without one, write for a
reader who skims and doesn't know the code. Either way, they want to know what changed for users,
what's risky and what they must decide.

- Open every section with a summary of two or three sentences in plain words, without code
  names. Put the technical detail below it, collapsed in `<details>`.
- Keep chunks short, headings clear and statuses easy to scan.
- Never overstate. Separate what was verified from what is assumed, and keep each risk as big as
  it is.
- Put screenshots from the verification evidence beside the claims they prove. The page and the
  pull request carry their own copies, since removing the task's worktree deletes the evidence.

## Contents, in order

1. **TL;DR**: what changed for users, in three lines or fewer, and an overall status.
2. **Waiting for you**: each decision with its id, lettered options with the recommended one
   marked, and what each option means. The reader answers in the terminal, for example "D2: B".
3. **Decided for you**, after an autopilot run: each choice, why, and how to undo it.
4. The final-report sections the user's or project's instructions define; otherwise what
   changed, how it was verified, risks and regressions, cleanup and follow-ups.
5. **Not in this change**: the plan's Out of scope work, one line each. The reader can name one
   to file.
6. **Left to fix**: the plan's Left to fix findings: what goes wrong, in plain words.
7. **Not worth fixing**: one visible line with the count, such as "10 real findings left unfixed
   on purpose", and every entry collapsed below it, one line each: what goes wrong, then why it
   isn't worth fixing. The reader scans them to check the calls, and can name one to file.
8. **Next step**, for work `/start` lands: the commit title it lands as and, in a repo with a remote,
   the push after it, each waiting for the user to approve its permission prompt.

Show each item `/start` can file, in the follow-ups or Left to fix, with what the plan template gives
it: its id, recommendation and outcome. The reader answers, for example, "F3: file".

## Page

Publish a private Artifact. It is an HTML page, not a document: start with the Artifact tool's
quickstart with intent `other`, and follow the design guidance it returns.

Write the page in `.claude/work/report/`, change it with Edit and publish it by its path, without
the Artifact tool's `edits`, which it refuses in auto mode. Publish screenshots from where the
verification evidence keeps them in the worktree, not copies elsewhere, such as in the job's
`tmp` folder, which the tool refuses.

## Pull request

The PR body is the report in GitHub Markdown. Open or update the PR with
[pr](../pr/SKILL.md), using this body, ready for review even with items waiting, which
stay at the top. If the PR or its screenshots can't be made, for example without a sign-in, a
remote or a recent enough `gh`, build the page instead and say why. When the user declines the
PR's permission prompt, the report waits for their next message, which may ask for the page
instead.

## Chat

The report is the reply in the terminal, in Markdown, with the same contents in the same order.
Without `<details>`, keep the technical detail short. Name evidence files by path instead of
showing screenshots.

## In the terminal

After a page or a PR, give the link; then, as a short list, the Waiting for you items, the
undecided items to file under Follow-ups and Left to fix and, for work `/start` lands, the commit
title; then anything the user's or project's instructions say to tell the user in the session.
