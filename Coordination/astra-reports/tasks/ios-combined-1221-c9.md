# C9 | Isolated iOS test assembly

Astra / Test assembly C9 · ios-combined-1221-c9 · 21 December 2026

[Combined test head 34570812cbfbb9dbf6519ec293e32f270f7a812a](https://github.com/pundirp/artificialminds-app/tree/34570812cbfbb9dbf6519ec293e32f270f7a812a) on astra/ios-combined-1221-c9 for independent QA. [Changes since C8](https://github.com/pundirp/artificialminds-app/compare/50028b75bb996f5bda7eb3819de22ecd4cb392d9...34570812cbfbb9dbf6519ec293e32f270f7a812a).

C8 50028b75bb996f5bda7eb3819de22ecd4cb392d9 preserves the latest work under test. It was 116 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-settings-1221-d7](ios-settings-1221-d7.md) | ae167154a4386d8f5c44c4723062c7f76d73f628 | c2c245c05bddc684319b9557a3e68eede840fe63 | restore Settings after leaving an article |
| [ios-gallery-1221-n6](ios-gallery-1221-n6.md) | 9a0caf2b0c58f7211af68be80f778d77b129f0d7 | cc35f6bd76633546299dac748566a59b14885f0c | route gallery search into the visible introduction |
| [ios-quiz-1221-i8](ios-quiz-1221-i8.md) | 2bb494096e55c5263021e1781ec01aa82aae6e34 | 661418f6c1d02785ae7f2412381ad73ee7f277f8 | exclude unrevealed quiz answers from search |
| [ios-expland-1221-i9](ios-expland-1221-i9.md) | d5122023607bc259b49a78612517c6afaa30b7d3 | 34570812cbfbb9dbf6519ec293e32f270f7a812a | land experiment search links at the selected text |

The owners approved all four source tips. D7 starts at C7 f6d67e2090288f9c01b5e27ed8fc130cf9037ab9. All three paths match their original versions on C8. D7 updates the binding used when the reader reopens Settings. I9 descends from C8 through N6 and I8. N6 transfers AppModel to I8, then I8 transfers it to I9. Each version matched the prior file exactly before its own change. The I9 version retains N6 gallery filtering, I8 quiz reveal exclusion and I9 experiment search fragments. Each task has a separate assembly commit. No paths outside these approved changes were included. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified ancestry, 11 changed paths and final blobs against the approved source tips. Parsed all 12 incoming Swift file versions and one JavaScript fixture. SettingsReturnTests and GallerySearchCoverageTests type-checked against iOS Simulator SDK 27.3 targeting iOS 26. QuizSearch and QuizSearchTests type-checked with the C8 search sources in a single module and a substitute JSONValue declaration. Ran the experiment landing fixture in memory using the actual I9 script and C8 search index. All ten checks passed without skips or retries. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run SettingsReturnTests, GallerySearchCoverageTests and QuizSearchTests. Independently verify Privacy and About returns on SE and wide Duo, gallery results with a previously scrolled gallery on mini, and quiz search before and after a partial answer. Check stitched movie text and section destinations, larger type and rotation. Confirm a fresh experiment launched from its tab starts at the top. Simulated script geometry cannot establish WebKit paint timing or visible native placement.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Search/QuizSearch.swift | 7cf088c088ee38049fea21a26540c6be548e0c00 |
| AMCore/Tests/AMCoreTests/QuizSearchTests.swift | 6eab4f468806b0f360024785939a239cf9c438af |
| App/Experiments/ExperimentsView.swift | 9b714cec8235ba91309adfd243cef35971f71ca6 |
| App/Gallery/GalleryView.swift | 4d983a281604340dbc145a312fa37a7009ee1d7e |
| App/Reader/SiteWebView.swift | 116a0c14191d41793cd0ffd93603cb985f09f9d0 |
| App/Settings/SettingsView.swift | 40e4de269c6b4ec7d657e8a3aa51a9bdf5c3e89f |
| App/Shell/AppModel.swift | 05829805dc2cd451eff61c52b35138b38ad746c1 |
| App/Shell/RootView.swift | f35563d97d52e5ac902f03098247e9f5b3e7af2b |
| UITests/GallerySearchCoverageTests.swift | 95fc3b954c7069d802fbb08bae393330d11e9935 |
| UITests/SettingsReturnTests.swift | 9d300d6d70098f2f75b2e0873fc13226a8068a09 |
| tools/test-experiment-landing.js | abf6ea780c090a02eab33ff76f526a4489acbad2 |
