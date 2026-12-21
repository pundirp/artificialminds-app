# QA-001 · Attention rotation with maximum text

Astra / resume-r10 · ios-resume-1221-r10 · independent retest requested

[astra/ios-resume-1221-r10](https://github.com/pundirp/artificialminds-app/commit/638cff53cc2ae1574a220b23fdd6dc2963905fc3) at 638cff53cc2ae1574a220b23fdd6dc2963905fc3 based directly on astra/ios-combined-1221-c12 47268fb3f5ffb9d61b168221fa7a592f0f6f7766. C12 is 140 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, zero behind. C10 293c1a2cd8802e1ad4def850649124beb5738f75 and C12 have identical Contract/reader.js and tools/test-reader-place.js. Verified I7 0df740f0781597d5bc850b7b1df1bb0d3ffb7f9a and R8 b5799c8075d1492a5148b7d8c56fab7b5c0f7d77 ancestry and received the two scopes. The candidate remains frozen. No website changes.

## Observed by lead

SE portrait, C10 with Attention preview patches bfcab922b7046aba295e9512cfccf9df86f82fb4 and c81b2b205ebd9106a0229f4202685fec9154a235. Open How Attention Works from the companion link. Use Contents to jump to §2 and scroll about four screens to Figure 4, up-projection. Increase system text to the maximum. Rotate left and wait. Figure 7 was visible instead. The lead reported a steady scrollY of 16349 in both orientations across repeated rotations. Portrait or a return to normal text in landscape recovered Figure 4. The exact sequence of WebKit events is unknown.

## Diagnosis and change

C10 sampled innerWidth on a window resize. If layout moved on to a different width without another resize, every scheduled correction returned early. A resize delivered too early or missed altogether could leave the old offset indefinitely. The existing body observer only reported height. Both site proposals change presentation. Neither adds a vertical scroll routine. Modeled layouts using different figure heights reproduced the width problem with and without the larger preview figures. This is a plausible mechanism for the device symptoms. It does not establish that the preview caused the problem.

Contract/reader.js now checks the actual document and viewport widths on body layout, after a native inset update and during active restoration. A newly discovered width uses the existing saved reading block and fraction. Later touch input takes priority. Height-only notifications do not trigger a position change. Large-type overflow checks now skip internal SVG geometry before measuring boxes, since the existing logic already excludes the drawings' individual paths and labels.

## Checks

- Local JavaScriptCore, same updated tools/test-reader-place.js against C12 and R10. C12 passed 134 checks and failed eight. R10 passed 142, no failures. The modeled geometry starts with the observed enlarged portrait scroll offset. The suite covers a regular turn, missing and early resize, intermediate width, only the document width changing, later touch and height-only layout. It also compares 3,000 SVG descendant measurements with zero while retaining HTML measurements.
- Local JavaScriptCore, 33 clipping checks passed on R10 using the bundled viewer script. No shared runner, simulator, full regression or site access. The harness models positions and time. It cannot establish device responsiveness or exact visual placement inside the figure.
- Lead and independent reviewer to repeat on SE with maximum and regular type, in both directions, stock and preview. Wait until settled and check for the same matrix. Interrupt a turn by scrolling or choosing another chapter, and confirm no delayed correction reverses the choice. Check narrow-to-wide iPad and Duo transitions and the Canon and Folding routes in regression.
