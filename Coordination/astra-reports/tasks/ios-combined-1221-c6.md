# C6 | Isolated iOS test assembly

Astra / Test assembly C6 · ios-combined-1221-c6 · 21 December 2026

[Combined test head 217491805848d49985c7ee95b86d460be9b12683](https://github.com/pundirp/artificialminds-app/tree/217491805848d49985c7ee95b86d460be9b12683) on astra/ios-combined-1221-c6 for independent QA. [Changes since C5](https://github.com/pundirp/artificialminds-app/compare/d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe...217491805848d49985c7ee95b86d460be9b12683).

C5 d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe preserves the latest work under test. It was 97 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-resume-1221-r7](ios-resume-1221-r7.md) | 753940376c2f18ce99f41a59e8fc8544b37bed3f | 76d3f7f246191b79a729ffc49fcab0790309c22a | retain explicit chapter identity after site map navigation |
| [ios-search-1221-k6](ios-search-1221-k6.md) | 5c1efdacd8319becfa56cae9fcb485224ccde625 | 9f156d85d2ca07fbf4751c815af0e000b905d75a | reset scroll position for a changed query |
| [ios-latest-1221-d5](ios-latest-1221-d5.md) | 119a6c763b61a7404a7b0b4f3bacc772992f9e9d | 217491805848d49985c7ee95b86d460be9b12683 | keep the selected Latest row visible on return |

All three owners approved their source tips for isolated testing. Each works from C5. R7 stores the resolved chapter on a direct jump, K6 resets search scroll on a query change and D5 records the Latest row to revisit after a layout change. Six disjoint paths. The reader contract change is confined to internal JavaScript, with no native schema change. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, six changed paths, on-branch byte contents and Git blobs against the approved sources. Parsed four Swift and two JavaScript files. Ran all 78 reader fixture checks in memory with zero failures or skips. Both complete UI test sources type-checked against iOS Simulator SDK 27.3, deployment target iOS 26 and Swift language mode 5. Checked AppModel fields and project source inclusion. The local sandbox blocked the default module cache, then SwiftUI macro expansion. Repeated the SDK probe using a temporary module cache and explicit Binding instead of the State macro. The scrollPosition, scrollTo, Task and layout API checks passed. The two production views still need a complete build. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run SearchSubmissionTests.testNewQueryStartsAtFirstArticle and LatestReturnTests.testBackAfterLayoutChange and testBackWithoutLayoutChange. Independently retest the Law chapter 3 jump from the site map on SE, including delayed scroll, rotation and a manual move. Check repeated and changed searches, expanded results, a reader round trip, Latest reflow with Large and AX5, phone and grid widths, Back without reflow and tab reselect. The synthetic overlap does not establish actual SE geometry.

## Git blobs

| Path | Blob |
|---|---|
| App/Latest/LatestView.swift | 47cfb70d9241e6e40619fb38b76e1ec961408356 |
| App/Search/SearchView.swift | d6fe9ec4af412732123261eb1a2ae988fc14af9f |
| Contract/reader.js | 9070f34abc93647ca8130e300308a50f2fa6419d |
| UITests/LatestReturnTests.swift | fd946640d114c405234f90190de2b3d6c8cdbbb2 |
| UITests/SearchSubmissionTests.swift | e3fef689f405d8cab5459fd4dc22b5372162942b |
| tools/test-reader-place.js | d7f19b83e0ddfaa4775dd00d239043e0921c5dd6 |
