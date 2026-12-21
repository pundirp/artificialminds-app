# C7 | Isolated iOS test assembly

Astra / Test assembly C7 · ios-combined-1221-c7 · 21 December 2026

[Combined test head f6d67e2090288f9c01b5e27ed8fc130cf9037ab9](https://github.com/pundirp/artificialminds-app/tree/f6d67e2090288f9c01b5e27ed8fc130cf9037ab9) on astra/ios-combined-1221-c7 for independent QA. [Changes since C6](https://github.com/pundirp/artificialminds-app/compare/217491805848d49985c7ee95b86d460be9b12683...f6d67e2090288f9c01b5e27ed8fc130cf9037ab9).

C6 217491805848d49985c7ee95b86d460be9b12683 preserves the latest work under test. It was 103 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-resume-1221-r8](ios-resume-1221-r8.md) | b5799c8075d1492a5148b7d8c56fab7b5c0f7d77 | d912de4d33f05e52e0582be8d04c0fcc43838ae9 | restore chapter highlighting with the saved reading place |
| [ios-expreturn-1221-k7](ios-expreturn-1221-k7.md) | 81e05408f5bb509dfb5f6977c2c6a5538dacffc2 | f6d67e2090288f9c01b5e27ed8fc130cf9037ab9 | distinguish the experiment Close from the Contents control |

Both owners approved their source tips for isolated testing from C6. R8 adds restoredPosition in the native reader, its JavaScript bridge and contract. This reports the resolved chapter and progress after a saved-place jump without writing a new place. K7 changes only the experiment return UI test to compare the reader controls before and after the round trip and require one Back. The six paths are disjoint. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, six changed paths, on-branch byte contents and Git blobs against the approved sources. Parsed three Swift and two JavaScript files. Ran the same R8 reader fixture in memory on the C6 and R8 JavaScript. C6 passed 107 checks and failed 11 for chapter and progress on restoration and fallback. R8 passed all 118 with no skips or retries. Verified the native event name and handler and type-checked ExperimentReturnTests against iOS Simulator SDK 27.3 targeting iOS 26 in Swift language mode 5. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run ExperimentReturnTests.testFifthExperimentReturnsToOriginalEssay on narrow and wide screens. Watch the Contents column, the original essay and the single Back to Home. Independently verify chapter IV on Continue Reading before touching the page for both s4-5 and s4-6, then rotate, scroll manually during restoration and choose a new chapter while layout retries are pending. Check progress, the restored Canon filter and the Law section 3 site map route. Simulated reader geometry leaves WebKit timing and device presentation unverified.

## Git blobs

| Path | Blob |
|---|---|
| App/Reader/ReaderView.swift | 7644c6ffd9858bde0471e4a7a198a927a7f5b509 |
| App/Reader/SiteWebView.swift | 8e36ca1d7b6243a3950f875aa49dd249b3ab425c |
| Contract/bridge-v1.md | 3a4021eed60cbb722f321e00107f6b2331f8e9e9 |
| Contract/reader.js | b2593fb41f618beaf0c0fda0f479799bf5133db2 |
| UITests/ExperimentReturnTests.swift | 97ce17108343f45b48aacaaa2436738f40186a42 |
| tools/test-reader-place.js | 013fde53f453e593d9e84269f8d90b80f1bd46f5 |
