---
name: next-issues
description: Find the next issues to tackle on a repo's GitHub project board, as batches of one to three Ready issues, one batch for each worktree session the user wants to run in parallel, and start the batches the user picks with /ship. Use when the user asks what to work on next, or for issues to tackle in one or more sessions or worktrees.
argument-hint: "[number of worktrees]"
---

# Next issues

Offer batches of Ready issues, one for each worktree session the user wants to run, or one when
they don't say. A batch is one to three issues that one `/ship` run takes on together. Give a
recommended set of batches and a few alternative sets, then start the set the user picks.

Find the board and read its README as [issues](../issues/SKILL.md) says. Without a board there is
no Ready column to pick from, so say so and stop.

## Gather

- **Ready issues,** listed with their milestone, priority and sub-issues as
  [BOARD.md](../issues/BOARD.md) shows. Read each one with
  `gh issue view <n> --json title,body,comments`: its evidence names the code it concerns.
- **The next milestone:** the next release's milestone as the README defines it, otherwise the
  open milestone with the lowest version (`gh api 'repos/{owner}/{repo}/milestones' --jq
  '.[].title'`).
- **Running work:** the issues In progress (the same listing with that column), open pull
  requests, and the worktrees `bash worktree.sh list` prints, run with the Bash tool from
  anywhere in the repo with the path of [worktree.sh](../../worktree.sh). A worktree's plan file,
  `.claude/work/plan.md`, names its issues, the code it stays out of and its Phase; its
  uncommitted changes and `git diff --stat <target>...<branch>`, with the target `list` prints,
  show the code it touches.
- **Leftovers,** which don't hold back a batch: each landed worktree with no session in it and
  no uncommitted changes whose plan's Phase is `shipped` or that has no plan, and each
  background session `claude agents --json` lists as `done` that isn't in a worktree, such as a
  run's last session after it removed its worktree.

## Leave out

- Issues the running work already covers, and any the README says aren't next.
- Parent issues: their Ready sub-issues are candidates instead. One with no sub-issues yet whose
  body says to split it when work starts needs that split first, which is design work, not a
  batch.
- What a session can't finish on its own: an issue whose work needs a device, account or access
  it lacks, or whose fix is mainly a change only an admin makes, such as a repository setting. An
  issue whose fix a session can make stays a candidate when only the user can check it on a
  device or put it into effect with a deploy, an apply or a setting.

An Urgent or High issue with no milestone is probably a triage gap: flag it, and don't make it a
main issue.

## Batch

- **Main issue:** each batch has one from the next milestone. Take them highest priority first,
  in the order BOARD.md lists them within a priority. Without an open milestone, main issues are
  simply the highest-priority Ready issues. When fewer qualify than the batches asked for, offer
  fewer and say why.
- **Extras:** up to two more issues of any priority or milestone, each related to the main
  issue's change (the same cause, a shared fix, one blocking the other) or in the same part of
  the code, so taking them together costs less than taking them apart. Issues one fix would
  settle together, such as duplicates, always share a batch.
- **Size:** judge a batch by the change it needs, not by its count. It has to fit one `/ship`
  run's plan, review and verification, so a large main issue goes alone. Size wins over every
  rule that would add to a batch.
- **Conflicts:** estimate each batch's files from its issues' evidence, or with a quick code
  search where an issue names none. No two batches, and no batch and the running work, should
  change the same code heavily. Some files conflict whatever the code: dependency manifests and
  their lockfiles, a migration chain two batches would both extend, and translation catalogs.
  A light overlap, such as a few lines of one shared file, only sets a landing order, and so
  does a generated file, which regenerating after catching up settles. The recommended set takes
  the highest-priority main issues that can run side by side. One that would collide heavily
  with running work waits; one that would collide with a batch above it joins that batch as an
  extra, if its size allows, or waits.

## Offer

1. The running work the batches stay out of, and the leftovers, each worktree with what its
   working files hold.
2. Flags, if any.
3. The recommended set. For each batch:
   - its name in a few lowercase words joined by hyphens, which becomes its session's and
     branch's name;
   - its issues with priority and milestone, main issue first, and a line on why they go
     together, or why the main issue goes alone;
   - the code it touches, and the work it must land after, if any;
   - anything the user decides, applies or checks themselves: an open question the issues
     leave, a deploy or setting the fix needs, or a check no session here can run.
4. Two or three alternative sets, each with a line on what it trades and when it's the better
   pick, such as other main issues, another grouping or other extras.
5. Left out: each issue the Leave out rules removed or that waits on a conflict, one line each,
   then the other Ready issues not offered on one line.

Then ask which set to start, and with leftovers, which to remove. The user may pick a set as it
is or change it. Remove the leftover worktrees the user picked as
[worktrees.md](../../worktrees.md#removing-a-worktree) describes, which deletes their working
files, and stop the picked sessions with `claude stop <id>`, which keeps their conversations.

## Start

Start each picked batch with [spin-up](../spin-up/SKILL.md), under the name offered, with a brief
that starts with `/ship` and any options the user gave for it, such as `auto`. The brief gives:

- each issue with a line on what it needs; the session reads the issue itself;
- why the issues go together, and their order when one builds on another;
- what the user settled while picking;
- what done means: each issue fixed and closed by the commit that lands, and what the user
  decides, applies or checks themselves;
- the code the other batches and the running work touch, to stay out of, and the work this
  batch must land after.

Before starting a batch with `auto`, which asks nothing until the report, settle the questions
its issues leave open with the user. `/ship` moves the issues to In progress when it starts
them.
