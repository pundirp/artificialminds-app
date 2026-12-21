# C2 | Isolated iOS test assembly

Astra / Test assembly C2 · ios-combined-1221-c2 · 21 December 2026

[Combined test head 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2](https://github.com/pundirp/artificialminds-app/tree/0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2) on astra/ios-combined-1221-c2 for independent QA. [Changes since C1](https://github.com/pundirp/artificialminds-app/compare/14145a915cd1314eaa8ca242bcd8879dc173bcc4...0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2).

The lead requested C1 14145a915cd1314eaa8ca242bcd8879dc173bcc4 as the base to retain the seven repairs under test. C1 was 67 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Parents and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-notice-1221-d1](ios-notice-1221-d1.md) | 57685fbffe7c2542b5da1fa02c44eed575783799 | 5c8c4c33210cf08c0a7130b8e380189ff0de8909 | keep offline details reachable on small layouts |
| [ios-place-1221-r2](ios-place-1221-r2.md) | 38aee616c60dcc11aa3e2e4c90f5124315d8381f | 47e697967fd51b85026473e64889ffde2f4cf892 | retain slow scroll changes and avoid repeated paragraph scans |
| [ios-menu-1221-n4](ios-menu-1221-n4.md) | cb1a68b601ebd4be67c7989daa2130d4264b11b0 | c93d08ed6c9109993005b49be4b061842c1d0e6d | scope menu checks to their actual sheet |
| [ios-search-1221-k3](ios-search-1221-k3.md) | 710bfdf358f6a20b5374405345b596c7b6d6856d | 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2 | route gallery matches and exclude transient and utility hits |

Owners approved these immutable task heads for isolated testing. No conflicts. D1, N4 and K3 descend from C1. R2 branched from R1 bfc5d56, already present in C1, and both affected blobs were identical at the two bases. The twelve paths are disjoint. N4 changes a test selector only. K3 supersedes 08f2632. AppModel.swift was in K3 scope at coordination 1545f9c, then explicitly released for downstream QA-033. C2 keeps the exact 710bfdf blob. Offline leads QA-031 through QA-033 remain outside this assembly.

## Checks and handoff

Verified the twelve changed paths, byte content, Git blobs and ancestry of all four parents after publication. Swift syntax passed on 10 files and JS syntax on 2. Reader bridge fixture replay in V8 passed all 49 checks, including 600 layout reads, zero whole-essay scans and 720 hit tests on the synthetic glide. No failed or skipped checks in this replay. No device, build or workflow run by this agent.

Lead QA owns runner and independent device tests. Run OfflineNoticeTests, ReadingMenuNavigationTests and SearchRoutingTests. Record skips on short landscape separately, verify doubled menu titles against the sheet, inspect gallery searches and Keep access at largest type, and stress slow scrolling, rotations and relaunch. No issue certified.

## Git blobs

| Path | Blob |
|---|---|
| App/Experiments/ExperimentsView.swift | e253945c29a007f6223e43727fba650f5da1aca5 |
| App/Gallery/GalleryView.swift | ec68b021a47fb0ebfaeeb99a8627e6d853db4927 |
| App/Home/HomeView.swift | 5326f7511587efbc34fb8cd5be38144da4186d8e |
| App/Latest/LatestView.swift | 959284443a0f132d70273c2e7897e3af2ea05c09 |
| App/Search/SearchView.swift | 81e1a2f7f2d7180f9ccf46a1b6f33b7755038adb |
| App/Shell/AppModel.swift | b7fc3450154480dd9ec23a1e5eb6fb4791f0fe62 |
| App/Shell/RootView.swift | 8ade56fd48fd4c8802015139e6663c1ca0c05287 |
| Contract/reader.js | de360d45866b27399a5bd23b7d56222d96223d32 |
| UITests/OfflineNoticeTests.swift | c28af5afac72151d61e4b4a6d95b3a9db92bf83f |
| UITests/ReadingMenuNavigationTests.swift | bbea01cead363817f338b21bfd33eacd2f6746b1 |
| UITests/SearchRoutingTests.swift | 95d4c86bf4e2fbedcd93b50f3af016f777ca1da1 |
| tools/test-reader-place.js | a1c8956c06696ab6b0409ed93f4313d6da3a26d8 |
