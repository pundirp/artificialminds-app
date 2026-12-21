# C8 | Isolated iOS test assembly

Astra / Test assembly C8 · ios-combined-1221-c8 · 21 December 2026

[Combined test head 50028b75bb996f5bda7eb3819de22ecd4cb392d9](https://github.com/pundirp/artificialminds-app/tree/50028b75bb996f5bda7eb3819de22ecd4cb392d9) on astra/ios-combined-1221-c8 for independent QA. [Changes since C7](https://github.com/pundirp/artificialminds-app/compare/f6d67e2090288f9c01b5e27ed8fc130cf9037ab9...50028b75bb996f5bda7eb3819de22ecd4cb392d9).

C7 f6d67e2090288f9c01b5e27ed8fc130cf9037ab9 preserves the latest work under test. It was 107 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-latest-1221-d6](ios-latest-1221-d6.md) | e9a403aeede930529fc468edf1308a0a4abb1564 | 2709bc4bc5ed205edbb303dc4ed731b8f13d41ce | retain the latest row during a delayed reflow |
| [ios-search-1221-k8](https://github.com/pundirp/artificialminds-app/tree/6809bc5717e8cda63025cfc711ebf1fe67a0faec) | 6809bc5717e8cda63025cfc711ebf1fe67a0faec | ef972664089d311800127ed425d84209fdb45e2c | improve reader search matching |
| [ios-clip-1221-i7](ios-clip-1221-i7.md) | 0df740f0781597d5bc850b7b1df1bb0d3ffb7f9a | 50028b75bb996f5bda7eb3819de22ecd4cb392d9 | prevent the scan viewer from displacing a new reading destination |

The owners approved D6, K8 and I7 for isolated testing. The K8 author gave a direct written handoff of the immutable source SHA, reaffirmed by lead QA. The K8 board entry was still active at integration and the owner retains that scope. The agreed tip was verified again on GitHub. Nine commits since C7 comprise D6 (one), K8 (three), I6 and I7 (two), and three assembly commits. D6 preserves the Latest row when resizing immediately after Back. K8 updates Search and the reading menu for punctuation, quoted titles and Unicode composition. Both start on C7. I7 includes I6 b66113576c2379cd5bbf15449b605b712207cd15, based on R8 b5799c8075d1492a5148b7d8c56fab7b5c0f7d77. These two commits guard against a delayed scan viewer history update overwriting a chapter jump. Both touch only the reader script and clipping test. R8 to C7 changed only ExperimentReturnTests, preserved unchanged. All eight paths are disjoint across the three source tips. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, eight changed paths and contents against the approved source blobs. Parsed six Swift and two JavaScript files. The I7 script passed 118 reader and 33 clipping checks in memory using the C7 fixture and bundled viewer. No skips or retries. LatestReturnTests type-checked against iOS Simulator SDK 27.3. ReaderSearch and its tests passed an isolated same-module SDK type-check with C7 search sources and a substitute JSONValue declaration. The isolated probe initially lacked the shared decoder definitions and is not a full AMCore compile. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run LatestReturnTests including testLayoutArrivesAfterBack and the four ReaderSearchTests. Recheck AX5 and Large changes immediately after Back on SE. Verify both scan openers on iPad Pro, Glossary then chapter 4, manual gestures and Close. Test delayed history beyond two frames and stationary touch during a jump. Check smart punctuation in both menus, quoted titles with body results, and pasted combining marks. The independent search reviewer flagged a risk for decomposed source text. Both decoded Starter/search-index.json on C7 and search-index.json at the recorded site SHA were already NFC. Lead retained the K8 pin and designated a separate follow-up. Device timing and rendering remain unverified.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Search/ReaderSearch.swift | 7823c8c9f949a75d8bae817f467907d1137ae04e |
| AMCore/Tests/AMCoreTests/ReaderSearchTests.swift | ddfbf848b5fa5d29bc37980c9f6a7a621b10caa0 |
| App/Latest/LatestView.swift | 9f851fbd15a474e1c7f0c2d2360b7ba39427fae0 |
| App/Search/SearchView.swift | 9c9e0c71ae66c549bf2840d02b161a42f927ce49 |
| App/Shell/ReadingMenu.swift | bd33965c837505949fa9494708be711c911dfbf5 |
| Contract/reader.js | 09701f2de0315da16d1d912d54effa7c029422cb |
| UITests/LatestReturnTests.swift | 09aa440c37ccd3726adb167736277f65a05332c7 |
| tools/test-reader-clipping.js | 3862fbd5aa17df5ed235d365b9393c13d22bd749 |
