This change is too big for one reviewer to read closely, so it is split into the areas below, and other reviewers each read one area closely for the problems inside it. Review the whole change for what none of them can see:

- **Seams between areas:** where one area changes something another relies on, or several change the same thing, such as a contract, a type, shared state, data one writes and another reads, a screen or flow, or the order things happen in. Trace each problem through the code on both sides.
- **The design as a whole:** whether the areas reach the goal in one coherent way, or duplicate a mechanism, do the same thing in different ways, or carry complexity that a different overall approach would remove.

Don't hunt for problems that sit inside one area: its reviewers cover them.

The areas:

{AREAS}
