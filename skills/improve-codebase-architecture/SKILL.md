---
name: improve-codebase-architecture
description: Scan a codebase for deepening opportunities, present them as a visual HTML report, then grill through whichever one you pick.
disable-model-invocation: true
---

# Improve Codebase Architecture

Surface architectural friction and propose **deepening opportunities**: refactors that turn shallow modules into deep ones. The aim is testability and AI-navigability.

This command is _informed_ by the project's own language and constraints and built on a shared design vocabulary:

- Call the Skill tool with "codebase-design" for the architecture vocabulary (**module**, **interface**, **depth**, **seam**, **adapter**, **leverage**, **locality**) and its principles (the deletion test, "the interface is the test surface", "one adapter = hypothetical seam, two = real"). Use these terms exactly in the architectural analysis, and don't use "component," "service," "API," or "boundary" as loose stand-ins for them. Things the project itself names keep their names: a React component is still a component, and a lint-enforced import boundary is still a boundary.
- The domain terms are the ones the code and specs already use, and they give names to good seams. The constraints live in the project's instruction file (`CLAUDE.md` or `AGENTS.md`), the specs and architecture docs it points to, and any lint config that restricts imports between modules. There is no glossary or ADR folder; don't create one.

## Process

### 1. Explore

**Scope before you scan: YAGNI.** Deepening a module pays off by making future changes to it easier, so put extra weight on the parts of the codebase that have recently changed. Decide *where* to look before you look:

- If the user named a direction (a module, a subsystem, a pain point), take it, and skip the inference below.
- Otherwise, walk back a good stretch of the commit history (`git log --oneline`) to find the codebase's hot spots, the files and areas that keep coming up, and let those paths pull your attention first. If the changes are scattered with no clear hot spot, widen the net.

First read the instruction file and the docs it points to for the area you're touching. If a lint config restricts imports, read it too: it is the dependency graph the project actually allows, and its rules mark seams someone already chose.

Then spawn a sub-agent to walk the codebase. Don't follow rigid heuristics; explore organically and note where you experience friction:

- Where does understanding one concept require bouncing between many small modules?
- Where are modules **shallow**, with an interface nearly as complex as the implementation?
- Where have pure functions been extracted just for testability, but the real bugs hide in how they're called (no **locality**)?
- Where do tightly-coupled modules leak across their seams?
- Which parts of the codebase are untested, or hard to test through their current interface?

Apply the **deletion test** to anything you suspect is shallow: would deleting it concentrate complexity, or just move it? A "yes, concentrates" is the signal you want.

### 2. Present candidates as an HTML report

Write a self-contained HTML file to the OS temp directory so nothing lands in the repo. Resolve the temp dir from `$TMPDIR`, falling back to `/tmp` (or `%TEMP%` on Windows), and write to `<tmpdir>/architecture-review-<timestamp>.html` so each run gets a fresh file. Open it for the user (`xdg-open <path>` on Linux, `open <path>` on macOS, `start <path>` on Windows) and tell them the absolute path.

The report uses **Tailwind via CDN** for layout and styling, and **Mermaid via CDN** for diagrams where a graph/flow/sequence reliably communicates the structure. Mix Mermaid with hand-crafted CSS/SVG visuals: use Mermaid when relationships are graph-shaped (call graphs, dependencies, sequences), and hand-built divs/SVG when you want something more editorial (mass diagrams, cross-sections, collapse animations). Each candidate gets a **before/after visualisation**. Be visual.

For each candidate, render a card with:

- **Files**: which files/modules are involved
- **Problem**: why the current architecture is causing friction
- **Solution**: plain English description of what would change
- **Benefits**: explained in terms of locality and leverage, and how tests would improve
- **Before / After diagram**: side-by-side, custom-drawn, illustrating the shallowness and the deepening
- **Recommendation strength**: one of `Strong`, `Worth exploring`, `Speculative`, rendered as a badge

End the report with a **Top recommendation** section: which candidate you'd tackle first and why.

**Use the project's own terms for the domain, and the `/codebase-design` vocabulary for the architecture.** If the code and specs call it an "Order," talk about "the Order intake module," not "the FooBarHandler," and not "the Order service."

**Constraint conflicts**: documented constraints are revisable, but changing one has a cost. If a candidate crosses one (an architectural rule in the instruction file, a spec or protocol invariant, a lint-enforced import rule), surface it only when the friction is real enough to warrant changing the rule. Mark it clearly in the card (e.g. a warning callout: _"crosses the rule that only hooks read the database, but worth changing because…"_) and say what else has to change with it, such as the rule's enforcement and tests. Don't list every theoretical refactor a constraint forbids. If a candidate would change product behaviour or a security or privacy guarantee, present it as a product decision, not as a refactor.

See [HTML-REPORT.md](HTML-REPORT.md) for the full HTML scaffold, diagram patterns, and styling guidance.

Do NOT propose interfaces yet. After the file is written, ask the user: "Which of these would you like to explore?"

### 3. Grilling loop

Once the user picks a candidate, call the Skill tool with "grilling" to walk the decision tree with them: constraints, dependencies, the shape of the deepened module, what sits behind the seam, what tests survive.

Call the Skill tool with "domain-modeling" to keep names and rules consistent as decisions crystallize:

- **Naming a deepened module?** Take the name from the terms the code and specs already use. If the concept is new, the module and its exported types are where the name is defined, so make it precise.
- **Sharpening a fuzzy term during the conversation?** Settle it and use it from then on; when the change is made, the code's names and the owning spec's wording follow it.
- **User rejects the candidate with a load-bearing reason?** Offer to record the reason where a future review will meet it: a test if the constraint is checkable, otherwise the doc section that owns the constraint, or a short _why_ comment at the seam. Only offer when the code doesn't already show the reason and a future explorer would otherwise re-suggest the same thing; skip ephemeral reasons ("not worth it right now") and self-evident ones.
- **Want to explore alternative interfaces for the deepened module?** Call the Skill tool with "codebase-design" and use its design-it-twice parallel sub-agent pattern.
