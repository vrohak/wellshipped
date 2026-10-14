---
name: grilling
description: Grill the user relentlessly about a plan, decision, or idea. Use when the user wants to stress-test their thinking, or uses any 'grill' trigger phrases.
---

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

## Challenge the approach first

Before the first round, find out whether the obvious approach is the right one, because every later answer builds on it. Look up the facts that bear on it yourself, then ask: is this the real problem, does the surrounding design need fixing first, and is there a simpler way, including doing less or deleting something?

For a non-trivial task, start one read-only seat on the `grilling alternatives` role in [roles.md](../../models/roles.md). Its prompt carries the goal and the facts you found, not your preferred approach, and asks for one to three genuinely different approaches, each with its main trade-off. For a small task, ask yourself the same questions.

The approach is the first question of the first round: your default, each credible alternative and a recommendation. When no alternative is credible, say so in one line and go on. The answer is the root of the design tree.

## Rounds

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask each round with the AskUserQuestion tool, at most three questions per round; when the frontier holds more, ask first the three whose answers unblock the most other decisions. Then wait for the user's answers before the next round.

- Give each question two to four options. Put the recommended option first and end its label with "(Recommended)".
- An open question still gets options: your best candidate answers. The user can write their own in Other.
- Context that doesn't fit the option descriptions goes in a short message before the call.

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), find it yourself or with a sub-agent; don't ask the user for anything you could look up. Don't block on a sub-agent: a running exploration is an unsettled prerequisite, so only the questions downstream of it wait for its report; ask the others now. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch of the design tree visited, nothing left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.
