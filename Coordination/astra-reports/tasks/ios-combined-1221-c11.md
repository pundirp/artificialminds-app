# C11 | Isolated iOS test assembly

Astra / Test assembly C11 · ios-combined-1221-c11 · 21 December 2026

[Combined test head 452883e164e271bd618d6a444f525b601e2e5a70](https://github.com/pundirp/artificialminds-app/tree/452883e164e271bd618d6a444f525b601e2e5a70) on astra/ios-combined-1221-c11 for independent QA. [Changes since C10](https://github.com/pundirp/artificialminds-app/compare/293c1a2cd8802e1ad4def850649124beb5738f75...452883e164e271bd618d6a444f525b601e2e5a70).

C10 293c1a2cd8802e1ad4def850649124beb5738f75 preserves the latest work under test. It was 126 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-back-1221-n7](ios-back-1221-n7.md) | 3c2b25a98cdbf5c72e39e78a6550e80472bdc396 | b60a32bfd8f92599fb53ce48a948f6f3ef7a105b | preserve nested Settings return origin |
| [ios-search-1221-k10](ios-search-1221-k10.md) | 3f2d909c1c104b0216b861e62bc232c8a10b6593 | b60a32bfd8f92599fb53ce48a948f6f3ef7a105b | restore search state on Back |
| [ios-search-1221-k9](ios-search-1221-k9.md) | 7de484aa7e5eb93a09d8bd1023bda78b0f4825b4 | 452883e164e271bd618d6a444f525b601e2e5a70 | recover decomposed text in updated indexes |
| [ios-search-1221-k11](ios-search-1221-k11.md) | f17d324da9df4a3fc57ce02bad6b3cb71c9b6655 | 452883e164e271bd618d6a444f525b601e2e5a70 | normalize mixed text with original match ranges |

All four task tips were approved for isolated testing. N7 on C10 transfers AppModel to K10. K10 passes that file to D10 for separate work. The C11 assembly takes only the exact K10 version. N7 preserves the Settings origin and K10 remembers whether the last query was submitted. K9 on K8 6809bc5717e8cda63025cfc711ebf1fe67a0faec transfers ReaderSearch and its tests to K11. K11 extends normalization to mixed source text while preserving original match offsets. Each chain was integrated through its final tip with both source commits as ancestors. No D8 or D10 changes. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified ancestry and read back all seven changed files against the source blobs. Parsed all ten incoming Swift file versions. NestedSettingsReturnTests and SearchSubmissionTests type-checked with the iOS simulator SDK. All seven ReaderSearchTests passed locally with same-module imports and a substitute JSONValue decoder. No app build, UI, workflow or runner. No issue certified.

Independent comparison used the K9 and K11 search sources, six synthetic mixed Unicode cases, two input forms and three search modes. K9 omitted decomposed lines across pages and within a page, missed the mixed Jürgen stays in São phrase with and without quotes, highlighted only one occurrence in a repeated line and dropped the exact accented match when plain cafe appeared. K11 returned the intended results in all 36 cases. Repeated occurrences kept scalar spans [5,11) and [16,23). The quoted mixed phrase kept [0,20).

Lead QA owns the runner. Retest NestedSettingsReturnTests.testCloseExperimentThenBackFromAboutReturnsToSettings, including edge Back, then SearchSubmissionTests.testReopeningPreservesSubmittedAndUnsubmittedSearches on iPad mini. Confirm art yields four submitted results after reopening, then 63 when cleared and typed without submitting in the original bundle. Run the full search and reader regressions and check title and body highlights visually.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Search/ReaderSearch.swift | 8d055353657a9e2eb0c07cd74de85034e6d0f953 |
| AMCore/Sources/AMCore/Search/SearchEngine.swift | dc4a9c623ac933bf972b2a2606fd87b718e74424 |
| AMCore/Tests/AMCoreTests/ReaderSearchTests.swift | 5e589c073aacedc404210a51c852c308711bdcf1 |
| App/Search/SearchView.swift | 7694fc551ae5db304336422e440669eacb515946 |
| App/Shell/AppModel.swift | bcd8d89f36bef014f813748113fb804c1e327945 |
| UITests/NestedSettingsReturnTests.swift | a6f17f1a3b48b780298f40d5bbeb0f8bb24e3b1d |
| UITests/SearchSubmissionTests.swift | a0f90f11017f22ebb7a824f5749a2bfe0eeda11b |
