# C14 | Isolated iOS test assembly

Astra / Test assembly C14 · ios-combined-1221-c14 · 21 December 2026

[Combined test head ca8f87d93f269f31e60e233278edd93e0fea2109](https://github.com/pundirp/artificialminds-app/tree/ca8f87d93f269f31e60e233278edd93e0fea2109) on astra/ios-combined-1221-c14 for independent QA. [Changes since C13](https://github.com/pundirp/artificialminds-app/compare/3f72a26dc01025ec259af4c99345408130ca544e...ca8f87d93f269f31e60e233278edd93e0fea2109).

C13 3f72a26dc01025ec259af4c99345408130ca544e preserves the latest work under test. It was 146 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-resume-1221-r10](ios-resume-1221-r10.md) | 638cff53cc2ae1574a220b23fdd6dc2963905fc3 | ca8f87d93f269f31e60e233278edd93e0fea2109 | retain the selected figure through delayed layout changes |

R10 was approved by its owner and the lead after Navigation reported independent source checks. It starts at C12 47268fb3f5ffb9d61b168221fa7a592f0f6f7766. The intervening C13 cache edits do not touch either reader file. The script now accounts for delayed width changes and avoids measuring each SVG descendant. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified R10 ancestry and read back both files against the approved source blobs. Both scripts parsed. The R10 fixture on C12 yielded 134 passes and eight failures, including loss of Figure 4 and 3,000 extra SVG measurements. The identical fixture on R10 passed all 142 checks. One additional output line reports glide measurements. All 33 clipping checks passed against the bundled viewer. No runner, simulator, full build or workflow. No issue certified.

Navigation reported no source blocker after another 672 cases. A height-only reflow more than 1.6 seconds after width settles can still miss correction. Lead QA should retest Figure 4 on SE at maximum and regular type, stock and preview, both directions, and after a deliberate scroll or chapter selection during the turn. Check iPad and Duo resizing, Canon, Folding and clipping regressions. D14 remains separate.

## Git blobs

| Path | Blob |
|---|---|
| Contract/reader.js | e9bd56f8186124e7d330e72645b2438469a3c7d3 |
| tools/test-reader-place.js | 55d26e9059baba5cf0484a1032ac74ad1794f10d |
