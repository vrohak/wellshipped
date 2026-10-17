---
name: triage-findings
description: Judge code-review findings, pasted from other agents or produced in this session, and report which are real and what to do about each. Use when the user asks if findings are real, true, severe or worth fixing, or asks to group, rate or filter them.
---

# Triage review findings

Report first. Change code only for the findings the user picks, unless the request already says
to fix.

Reviewers are useful because they're aggressive, but they saw a slice of the code and a short
statement of intent. Use what they lacked: the task or plan, the whole codebase and, when you
have it, the conversation. Filter and decide; don't aggregate.

Judge impact by who the project's users really are and what stage it is at. Find that in the
project's instructions and docs before rating anything.

## Check each finding

- Verify it against the current code, not the reviewer's line numbers or claims. It may already
  be fixed, point at code that no longer exists or simply be wrong. When a quick test or probe
  settles a doubt, run it.
- Trace hypotheticals: "what if this is null?" is a finding only if a caller can pass null, and
  "a later change would break this" only if that change is likely, not just one someone might
  make.
- Merge findings that describe the same problem, including across reviewers, and note which
  reviewers raised it. Reviewers raising it independently, or a concrete execution path, is
  strong signal.
- Treat reviewer labels such as [P1], `critical` or `nit` as opinions.
- Weigh the fix: the code it adds or removes and its effect on maintainability. A rare, minor
  problem does not justify a complex fix.
- When several findings share a cause, say whether redesigning that part beats patching each.
- A finding that proposes a different approach may contradict a decision the task or plan
  records. When the decision's recorded reason answers it, dismiss it. When it doesn't, the call
  is the user's: put it under Consider.
- A fix that would widen what the task or plan promises, such as a stricter limit or a broader
  guarantee, is the user's call too: put the widening under Consider.

Common false positives:

- **Preference**: "I'd have done it differently" without a concrete problem in the current code.
- **Premature abstraction**: extracting or generalizing code that has no second way to change.
- **Missing context**: flagging code the change didn't touch, patterns the rest of the codebase
  follows, or approaches that break constraints the reviewer didn't know.
- **Nitpick gravity**: reviewers fill their review. When all a reviewer found is nits, the code
  is probably fine; say so.

Be slow to dismiss security and correctness findings, even from a single reviewer.

With many findings, verify them in parallel with subagents, one per finding or group.

## Sort into buckets

- **Act on**: worth fixing in this change. It does harm (users lose data, privacy or security
  breaks, a core flow fails or a feature misbehaves noticeably) or it makes the code materially
  harder to change safely, and the fix is worth its cost.
- **Consider**: the call is the user's, such as a product, security, privacy or scope trade-off.
  Decide everything else as Act on or Not worth fixing.
- **Not worth fixing**: real, but rare, cosmetic or minor, or the fix costs more than it buys.
- **Out of scope**: real, but outside the change. A problem that predates the change is outside
  it, unless the change makes it worse or the task sets out to fix it.
- **Dismissed**: not real, already fixed, a preference, or the reviewer missed context.

More than five problems under Act on, however you group them, usually means you aren't filtering
hard enough.

## Report

Keep each finding's number or title from the source so the user can answer "fix 3, 7".

**Act on**, most harmful first, in plain language:

```
**#3 Title** · raised by A, B
What goes wrong: what the user sees or loses, under which conditions and how often.
Fix: the recommended fix and its complexity cost; a cheaper alternative if one exists.
```

**Consider**: the same shape, with the options and what each costs in place of one fix.

**Not worth fixing**: one line each: what goes wrong in plain words, then why it isn't worth
fixing.

```
**#5** A failed save leaves the editor open with no message. Not worth fixing: writes rarely
fail, and the profile editor behaves the same.
```

**Out of scope**: each with what goes wrong and a recommendation, file it as an issue or leave
it, with the reason.

Omit Dismissed findings, including counts and summaries. If no findings remain, say "No findings
to report."
