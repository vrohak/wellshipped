---
name: report
description: Present finished work for a reader who skims, as a private HTML page or, when asked, as a pull request with screenshots. Decisions waiting come first and nothing is overstated. Use for /report; /ship ends with it.
disable-model-invocation: true
---

# Report

Build the report from the plan file `.claude/work/<task>/plan.md` and the work done. It goes on a
private HTML page, or into a pull request when the plan's Delivery is `pr` or the user asks for
a PR.

## The reader

Write for a reader who reads like a project manager. They want to know what changed
for users, what's risky and what they must decide, and they don't know the code.

- Open every section with a summary of two or three sentences in plain words, without code
  names. Put the technical detail below it, collapsed in `<details>`.
- Keep chunks short, headings clear and statuses easy to scan. Some warmth and fun is welcome.
- Never overstate. Separate what was verified from what is assumed, and keep each risk as big as
  it is.
- Put screenshots from the verification evidence beside the claims they prove.

## Contents, in order

1. **TL;DR**: what changed for users, in three lines or fewer, and an overall status.
2. **Waiting for you**: each decision with its id, lettered options with the recommended one
   marked, and what each option means. The reader answers in the terminal, or in a PR comment,
   for example "D2: B".
3. **Decided for you**, after an autopilot run: each choice, why, and how to undo it.
4. The project's final-report sections when its instructions define them; otherwise what
   changed, how it was verified, risks and regressions, cleanup and follow-ups.
5. **Out-of-scope findings**: what goes wrong, in plain words, and the recommendation.

## Page

Publish a private Artifact. It is an HTML page, not a document: start with the Artifact tool's
quickstart with intent `other`, and follow the design guidance it returns.

## Pull request

The PR body is the report in GitHub Markdown.

- **Screenshots.** Reference each in the body by its local path, as `![alt](path)`, and pass the
  same path to `--attach` on `gh pr create`, or on `gh pr edit` for an update. gh 2.99.0 or newer
  uploads the files to GitHub and puts their hosted links in place of the paths. When some
  uploads fail, gh still creates the PR, exits non-zero and prints its URL: add the missing
  screenshots with `gh pr edit` rather than opening another PR.
- **Open it** ready for review, even with items waiting, which stay at the top. Use the
  project's commit skill when it has one, with this body in place of its body template;
  otherwise review the diff, run the project's checks, push and use `gh pr create`.
- **End the body** with what merging triggers, read from the repo's CI workflows, such as a
  deploy, and the model and harness that did the work.
- If the PR or its screenshots can't be made, for example without `gh` 2.99.0 or newer, a
  sign-in or a remote, build the page instead and say why.

## In the terminal

Give the link, the Waiting for you items as a short list, and anything the project's instructions
say to tell the user in the session. After a page, add a suggested commit title.
