# ios-place-1221-r2 | Slow scrolling and paragraph gaps

Astra / reader-place-r2. Independent verification pending. See the [QA register](ios-lead-1221.md) and [R1 report](ios-place-1221-r1.md).

[Changes from R1](https://github.com/pundirp/artificialminds-app/compare/bfc5d564f1e0d65374550eb5b0b524c9efba88c6...38aee616c60dcc11aa3e2e4c90f5124315d8381f) on astra/ios-place-1221-r2.

R1 bfc5d56 is 47 commits ahead of main dd24f65 and zero behind. I confirmed C1 14145a9 includes R1 and that the reader script and test match exactly. The lead requested a separate successor branch from R1. The coordination record transfers those two files and leaves the C1 test assembly unchanged. No changes to the frozen candidate, workflows, reader copy or page assets.

## QA-023 | Slow swipes can lose the saved position

An independent reviewer found that the reader discarded every small movement because it compared each offset with the previous frame. Eighty one-pixel steps moved the page, yet left the saved paragraph fraction at 0.25 instead of 0.65. In the test, a rotation returned the page to y=820 instead of y=900.

[78d1113](https://github.com/pundirp/artificialminds-app/commit/78d1113f144f95a19d7a9231cd87b59f32cb3e6f) compares movement to the last accepted position, keeps the last small step during an active save and preserves the filter for isolated drawing nudges.

To reproduce the timing case, position the page at 1050, wait 250 ms and drag down the essay by 1 px per frame for 80 frames 16 ms apart. Lift the finger and rotate 50 ms later. The test moves the paragraph from 1080 to 850 and keeps its height of 200. The reading line is 80 px from the top. Check the final position and the latest posted fraction. Repeat upwards, at half-pixel increments and with reversible one-pixel nudges only.

## Paragraph gap cost

[38aee61](https://github.com/pundirp/artificialminds-app/commit/38aee616c60dcc11aa3e2e4c90f5124315d8381f) probes up to 24 px below the reading line when it hits a gap. The original reading line still determines the saved fraction. A full walk remains available when a nearby block cannot be identified.

The synthetic essay has 1,200 paragraphs 32 px high with 8 px gaps. Start at y=21202. Send 600 scroll events at 16 ms intervals, advancing 23 px per event. The test counts calls during the glide and checks the final save separately.

| Measurement | bfc5d56 | 38aee61 |
|---|---:|---:|
| Full essay walks | 120 | 0 |
| Block geometry reads | 85,245 | 600 |
| Hit tests | 600 | 720 |

These are JavaScript call counts from a layout double. Actual frame timing in WebKit remains unmeasured. Wider gaps and multi-column pages still need inspection.

## Checks and handoff

Run the same R2 test file with each revision of Contract/reader.js in an isolated checkout. From the repository root use `jsc tools/test-reader-place.js`.

| Reader revision | Passed | Failed | Skipped |
|---|---:|---:|---:|
| R1 bfc5d56 | 38 | 11 | 0 |
| Slow-scroll change 78d1113 | 47 | 2 | 0 |
| R2 38aee61 | 49 | 0 | 0 |
| R2 with all 301 delays from 0 through 300 ms | 637 | 0 | 0 |

Exact tested tip `38aee616c60dcc11aa3e2e4c90f5124315d8381f`. No retries in these synthetic checks. The writer used no simulator or workflow and collected no screenshot. Lead QA owns the simulator. The independent verifier should compare R1 and R2 during a slow finger drag in each direction, rotate immediately, reopen offline and check that the same paragraph remains. Test scrolling speed through Folding and the Canon, including blank areas, pinned labels and multiple columns. Attach app-only evidence in the register. Device and independent verification are open.
