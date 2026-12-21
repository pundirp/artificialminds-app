# QA-041 and QA-042 | Inside each layer

Astra / Interactions i5, `site-attention-1221-i5`. [Proposals for Claude](https://github.com/pundirp/artificialminds-app/tree/c81b2b205ebd9106a0229f4202685fec9154a235/Coordination/astra-reports/site-patches/site-attention-1221-i5). No app, bundle or website changes. Awaiting independent rendering and gesture checks. [Lead register](ios-lead-1221.md).

## QA-041

On iPhone SE portrait open How Attention Works in a Transformer, Inside each layer. Compare the twelve numbered boxes in Figure 3 at standard and AX5. They stay tiny. Tapping the drawing does not enlarge it.

The site viewport sets width=device-width and initial-scale=1.0. No maximum-scale, user-scalable restriction, or pinch suppression appeared in the page or injected reader source inspected. A real pinch was not tested in this workstream. The reader's tap-to-enlarge handler targets img elements. Figure 3 uses inline SVG.

At an assumed 343 CSS pixel reading width, 9-unit numerals in a 420-unit diagram render at roughly 7.35 CSS pixels even when text grows. [Layer proposal bfcab92](https://github.com/pundirp/artificialminds-app/commit/bfcab922b7046aba295e9512cfccf9df86f82fb4) uses a minimum width of 560 pixels or 33rem, whichever is larger. At a 17-pixel root that predicts about 12 pixels, rising to about 16.23 at 1.35 times the base. The figure pans independently, retaining its caption outside. The existing SVG and tap behavior are unchanged. Verify touch, keyboard and VoiceOver. The tradeoff is that part of the diagram requires horizontal panning on narrow screens.

## QA-042

On the same page inspect all six rows of Figure 4, especially the combining matrix. A fixed 8.4rem graphic track, 1rem gap and .7rem inset at a 22.95-pixel root consume about 232 of 343 pixels. The original 96.5-pixel slab uses only half the track and the explanation wraps every few words. [Matrix proposal c81b2b2](https://github.com/pundirp/artificialminds-app/commit/c81b2b205ebd9106a0229f4202685fec9154a235) stacks the label, centered art and full-width explanation in columns up to 32rem. Each diagram scales with type, maintaining the relative proportions of the drawings.

## Verification

Site main 756d1448096724332f2d19f2705afa64ab41d14d matched the candidate's bundled page and stayed unchanged on recheck. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 and app main dd24f6544f494edad6345dde3408429b5d9b3de5 were unchanged. Temporary strict patch checks and application passed separately and together. Both orders yielded blob `a37cca83d3dc5dcf303dba2b98f2933f95b608a1` from `3d1f6eec1f2b122e8428a401ad0d4fe76fcaee39`. The Python fixture checked 63 arithmetic cases, all SVG blocks and article words. These are calculated sizes. Actual rendering, interaction, compact tablet views and rotation require independent retest. No runner or UI access.
