# C10 | Isolated iOS test assembly

Astra / Test assembly C10 · ios-combined-1221-c10 · 21 December 2026

[Combined test head 293c1a2cd8802e1ad4def850649124beb5738f75](https://github.com/pundirp/artificialminds-app/tree/293c1a2cd8802e1ad4def850649124beb5738f75) on astra/ios-combined-1221-c10 for independent QA. [Changes since C9](https://github.com/pundirp/artificialminds-app/compare/34570812cbfbb9dbf6519ec293e32f270f7a812a...293c1a2cd8802e1ad4def850649124beb5738f75).

C9 34570812cbfbb9dbf6519ec293e32f270f7a812a preserves the latest work under test. It was 124 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-panel-1221-i10](ios-panel-1221-i10.md) | f4a6d87c38a6a530137d565c394123d38aa1c0a2 | 293c1a2cd8802e1ad4def850649124beb5738f75 | exclude hidden Mirror steps and scope label matches to their rows |

The I10 owner approved this immutable source tip on the board. Its parent I9 d5122023607bc259b49a78612517c6afaa30b7d3 handed over AppModel. I9 to C9 differs only in three Settings-related files, all retained. I10 adds a search filter for the visible Mirror introduction and scopes column labels to the correct row. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified I10 ancestry and read back all three changed files against the approved source blobs. Parsed all three Swift sources. Type-checked the new core source and tests with the search dependencies against the simulator SDK. The local Swift interpreter could not link XCTest directly. Compiled an isolated local Swift harness with XCTest, same-module imports and a substitute JSONValue decoder. All four ExperimentPanelSearchTests passed without failures or skips, including repeat runs. No app build, UI, runner or workflow. No issue certified.

The five bundled experiment records were replayed without the full stem table. After the panel, quiz and movie filters the sentence counts were 6 Mirror, 20 quiz, 52 grammar, 71 movie and 36 column. Ninety returned Mirror. Your report and Catch the finder did not include Mirror, though other experiments matched. Stone and Adult returned row-scoped label fragments separately from the introduction. Bahiya returned no experiment match.

Lead QA owns the runner. Run ExperimentPanelSearchTests in the full package. On SE check quoted and unquoted hidden phrases, the visible introduction, timed Mirror sequence and report entry. On phone and iPad check Stone and Adult in both introduction and labels, larger text and sliders. A missing introduction boundary hides Mirror body results by design until reviewed. Retest unrelated gallery, quiz and movie links.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Search/ExperimentPanelSearch.swift | 581480d80d175d3aae4d7c8ea83df134cb6b33f2 |
| AMCore/Tests/AMCoreTests/ExperimentPanelSearchTests.swift | d7ae3e3ebf5227f6672fe228a1eded41b65baf13 |
| App/Shell/AppModel.swift | fe8a128c28fa5e81d7bfef8c01e7c3010a509e31 |
