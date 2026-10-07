---
name: domain-modeling
description: Build and sharpen a project's domain model. Use when discussing codebase terminology, naming a domain concept, or settling what a term or rule means.
---

# Domain Modeling

Actively build and sharpen the project's domain model as you design: challenge terms, invent edge-case scenarios, and settle what each concept means. This skill is for when you're changing the model, not just consuming it.

## Where the model lives

There is no glossary file and no decision log. The model lives where it is owned or enforced:

- **Names** live in the code: module, type and function names, and the schemas that validate data.
- **Rules** live in what checks them (types, validation, tests, lint config) and in the spec that owns the user outcome.
- **History** lives in Git.

Find the owners before challenging anything: read the project's instruction file (`CLAUDE.md` or `AGENTS.md`) and the specs, architecture docs and READMEs it points to, then the code in the area under discussion. Where the project's own documentation rules are stricter than this skill, follow them.

## During the session

### Challenge against code and specs

When the user uses a term that conflicts with how the code or the owning spec uses it, call it out immediately. "The spec calls this a 'cancellation', but `cancelOrder` only voids unpaid orders, and you seem to include refunds. Which is it?"

### Sharpen fuzzy language

When the user uses vague or overloaded terms, propose a precise canonical term. "You're saying 'account': do you mean the Customer or the User? Those are different things." Prefer a term the code already uses over inventing one.

### Discuss concrete scenarios

When domain relationships are being discussed, stress-test them with specific scenarios. Invent scenarios that probe edge cases and force the user to be precise about the boundaries between concepts.

### Cross-reference with code

When the user states how something works, check whether the code agrees. If you find a contradiction, surface it: "Your code cancels entire Orders, but you just said partial cancellation is possible. Which is right?"

### Settle terms where they are owned

Once a term is resolved, use it consistently, and apply it at its owner when the change is made: the module, type and function names, and the wording of the spec section that owns the behaviour. One word, one meaning: when code, specs and docs use different words for one concept, converge them instead of recording the mapping somewhere new. User-facing copy may use plainer words, as long as code and specs agree with each other.

Never create a glossary, a terms section or a definitions file. If a term needs more than its name and type to be understood, give it one sentence where the concept is introduced: a doc comment on the type, or the spec that owns it.

### Record the why sparingly, where it will be read

Most decisions need no write-up: code, tests and specs show what was decided, and the commit message says why. Record rationale anywhere else only when all three are true:

1. **Hard to reverse**: the cost of changing your mind later is meaningful
2. **Surprising without context**: a future reader will wonder "why did they do it this way?"
3. **The result of a real trade-off**: there were genuine alternatives and you picked one for specific reasons

Then put it where the next reader will meet it, preferring the first that fits:

- a test or validation rule, when the decision is checkable;
- the spec or architecture doc that owns that rule, written as current guidance rather than a dated decision entry;
- a short _why_ comment at the code that would otherwise look wrong.

Never start an ADR folder or a decision log. When a later decision overturns an earlier one, rewrite or delete the old text instead of appending to it.
