# C23 | Isolated iOS test assembly

Astra / Test assembly C23 · ios-combined-1221-c23 · 21 December 2026

[Combined test head da026ac7a9fa1c38756ea75e55c085ce44def41d](https://github.com/pundirp/artificialminds-app/tree/da026ac7a9fa1c38756ea75e55c085ce44def41d) on astra/ios-combined-1221-c23 for independent QA. [Changes since C22](https://github.com/pundirp/artificialminds-app/compare/127c933421f5fcea6c45aa685ed77e4516c0567f...da026ac7a9fa1c38756ea75e55c085ce44def41d).

C22 127c933421f5fcea6c45aa685ed77e4516c0567f preserves R13 and earlier fixes. It was 164 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

| Task | Frozen source | Base |
|---|---|---|
| [ios-cache-1221-d18](ios-cache-1221-d18.md) | 9b86cfa9db7d40e268d964a71b698c4f8c56cc8b | 3d9140ba734a401be7ce35a9c4a7330f60285b91 |
| [ios-image-1221-n9](ios-image-1221-n9.md) | 7eb1cc9b31efd5e2991db8e766f5e8ca33299fcf | 3d9140ba734a401be7ce35a9c4a7330f60285b91 |
| [ios-experiments-1221-d19](ios-experiments-1221-d19.md) | a6d9aa0858b237f457685c70bbf7e70fc91e8911 | 127c933421f5fcea6c45aa685ed77e4516c0567f |

D18 and N9 started on C21. C22 changed only ReaderView and ContentsSelectionVisibilityTests. D19 started on C22 and edits only the experiments list and its new test. All task paths matched their original bases before assembly and were disjoint. All four histories are present, with no rewrites, workflow, site, bundled resource or protected branch changes.

| Path | Verified Git blob |
|---|---|
| AMCore/Tests/AMCoreTests/ImageResponseTests.swift | 2776784e610f8c4c6d1eba826c00fad904c9b064 |
| AMCore/Sources/AMCore/Sync/Fetcher.swift | e8d598a2a3f0895a00dcc75be1e4ca1969ec79c4 |
| App/Support/StoredImage.swift | ab8acab11ace6d8d23777320da2977d53e788f68 |
| App/Viewer/PictureViewer.swift | 87f0ea965cc34ba276de4de1279d656e4c38343c |
| UITests/ExperimentsReturnTests.swift | 0b847f3fee6c28704c04abb1c655bdea2568d0a7 |
| App/Experiments/ExperimentsView.swift | 5b32935e245fe6862109696f6dedac21177329f3 |

## Checks and handoff

Verified ancestry, six-file delta and all six approved blobs by hash and content. Swift syntax passed. Keyboard reported D18 accepted all 19 valid AVIFs and rejected 285 ordinary prefixes. Interactions reported 2,497 isolated assertions for the D18 and N9 combination, using test doubles for transport, store and image handling. These checks leave the native results open.

**Residual AVIF case.** Keyboard found that a crafted Privacy AVIF with a media data box of declared size zero or nine and one payload byte still passed. ImageIO accepted the data despite the missing referenced payload. Retain this for follow-up even though unmodified fixture prefixes were rejected.

- QA-073. From the full checkout on macOS run `swift test --package-path AMCore --filter ImageResponseTests.testPublishedPrivacyAVIFDownloadsAndSurvivesRelaunch`. The macOS-only test reads the bundled Pages manifest and Privacy AVIF. Check native offline persistence and relaunch after a valid download.
- QA-074. Check the error on the invalid local picture, a successful neighboring picture, viewer fallback, Save to Photos in an isolated simulator, offline behavior and recovery.
- QA-075. Run `-only-testing:ArtificialMindsUITests/ExperimentsReturnTests` for Close without reflow, Close after rotation and return from an essay. Check the originating card and subsequent manual scrolling.

No runner, browser, simulator or workflow activity by the assembly agent. Full regression and independent native verification remain pending.
