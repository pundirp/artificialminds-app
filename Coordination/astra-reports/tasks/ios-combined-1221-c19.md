# C19 | Isolated iOS test assembly

Astra / Test assembly C19 · ios-combined-1221-c19 · 21 December 2026

[Combined test head 57fcc121933d39153fcce2586ee906c4786c552c](https://github.com/pundirp/artificialminds-app/tree/57fcc121933d39153fcce2586ee906c4786c552c) on astra/ios-combined-1221-c19 for independent QA. [Changes since C18](https://github.com/pundirp/artificialminds-app/compare/2fd40e5c35c39923882d26c38d637f75ca108a6e...57fcc121933d39153fcce2586ee906c4786c552c).

C18 2fd40e5c35c39923882d26c38d637f75ca108a6e preserves D16 and all earlier isolated repairs. It was 156 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Source notes I14](ios-note-1221-i14.md) b02d0460ce7190b16069007552fca9fca75682cf started from R11 5d64ee00f952b6bcaf1988a5cb00f7005c247d50. ReaderView was identical on R11 and C18. The new test path was absent on both. C18's four intervening Settings and offline changes are preserved. No conflicts, rewrites, workflow, bundled content or protected branch changes.

| Path | Verified Git blob |
|---|---|
| App/Reader/ReaderView.swift | 8aff5c5de9c47520114ec23a47175d08869cbde6 |
| UITests/SourceNoteDismissalTests.swift | 9157e96ca4f87cda1db3638cbbc399dc50659c3f |

## Checks and handoff

Compared each parent against C19 and read back both I14 files by hash and content. Both Swift sources passed syntax parsing. Reader independently checked the R11 baseline and type-checked the test and isolated modifier with Swift 6 using dependency substitutes. Full regression and native UI remain pending.

Run `-only-testing:ArtificialMindsUITests/SourceNoteDismissalTests/testCloseAfterScrollingAndTurningPhone` and the existing SourceNoteTests. The new test skips portrait widths over 450 points and starts at maximum type using an offline late address. On SE independently repeat Search for Schmidhuber, note 49, live text changes, both landscape directions, scrolling and closing. Verify visible Close and VoiceOver activation, no link obstruction, portrait behavior, reopening, reading position and Back to Search. Record screenshots and exact test revision.

No runner, simulator or workflow activity by this agent.
