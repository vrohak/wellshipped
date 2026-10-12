# Code Quality Review

Each reviewer applies this code-quality lens to the code under review, in addition to the rubric. It is a strict standard focused on implementation quality, maintainability, abstraction quality, and codebase health. When a problem under this lens makes the codebase harder to change, report it as a `warning`, not a `nit`, and name the structural issue rather than suggesting a rename.

## Dimensions

Each dimension is stated once. Apply the ones that are relevant.

1. **Be ambitious about structural simplification.** Do not stop at "this could be a bit cleaner." Look for "code judo" moves: restructurings that keep behavior the same and use the existing architecture better, so whole branches, helpers, modes, conditionals, or layers disappear. Prefer simplifications that remove moving pieces over refactors that spread the same complexity around. If you can delete complexity rather than rearrange it, push hard for that.

2. **Do not let the change push a file from under 1,000 lines to over 1,000 lines without a very strong reason.** Ask whether the code should be decomposed first, by extracting helpers, subcomponents, or modules. Waive this only for a compelling structural reason where the resulting file stays clearly organized.

3. **Do not allow spaghetti growth in existing code.** Be suspicious of new ad-hoc conditionals, scattered special cases, one-off branches inserted into unrelated flows, and feature checks spread across shared code. Treat them as a design problem, not a style nit. Prefer pushing the logic into a dedicated helper, state machine, or module instead of tangling an existing path.

4. **Prefer direct, boring, maintainable code over hacky or magical code.** Treat brittle, ad-hoc, or "magic" behavior as a problem. Be skeptical of generic mechanisms that hide simple data-shape assumptions. Flag thin abstractions, identity wrappers, or pass-through helpers that add indirection without buying clarity.

5. **Push on type and boundary cleanliness when it affects maintainability.** Question unnecessary optionality, `unknown`, `any`, or cast-heavy code when a clearer type boundary could exist. Prefer explicit typed models over loosely-shaped ad-hoc objects. If a branch leans on a silent fallback to paper over an unclear invariant, ask whether the boundary should be made explicit.

6. **Keep logic in the canonical layer and reuse existing helpers.** Call out feature logic leaking into shared paths or implementation details leaking through APIs. Prefer existing canonical utilities over bespoke one-offs. Push code toward the right package, service, or module instead of normalizing drift.

7. **Treat unnecessary sequential orchestration and non-atomic updates as design smells when the cleaner structure is obvious.** If independent work is serialized for no reason, ask whether it should run in parallel. If related updates can leave state half-applied, push for a more atomic structure. Do not over-index on micro-optimizations, but do flag avoidable orchestration complexity that makes the code more brittle.
