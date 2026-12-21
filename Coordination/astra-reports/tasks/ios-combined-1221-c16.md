# C16 | Isolated iOS test assembly

Astra / Test assembly C16 · ios-combined-1221-c16 · 21 December 2026

[Combined head 2b89722e85efbfe382ef6e890e3aa50a64e91b27](https://github.com/pundirp/artificialminds-app/tree/2b89722e85efbfe382ef6e890e3aa50a64e91b27) on astra/ios-combined-1221-c16 for independent QA. [Changes since C15](https://github.com/pundirp/artificialminds-app/compare/b1f223202b52c56171478b85c5ecd5ac2edc90b2...2b89722e85efbfe382ef6e890e3aa50a64e91b27).

C15 b1f223202b52c56171478b85c5ecd5ac2edc90b2 preserves all earlier fixes under test. It was 150 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remain unchanged.

## Sources and decisions

[Reader R11](ios-insets-1221-r11.md) 5d64ee00f952b6bcaf1988a5cb00f7005c247d50 is a direct child of C15. The reader owner handed off QA-065 for independent testing. Both files matched the approved source after assembly. No conflicts, rewrites or other paths changed.

| Path | Verified Git blob |
|---|---|
| UITests/ReaderInsetTests.swift | 04c1a67ec3d974f6ffce5addb832598d96791c74 |
| App/Reader/ReaderView.swift | 636650c7a24dc497cb55c3e5e4f14f759f09a813 |

## Checks and handoff

Both Swift files passed syntax parsing. Navigation independently modeled 210 jumps per revision using reader.js and reported 150 successful cases on C15 and 210 on R11. This checks the geometry logic. Native rendering and timing remain unverified.

Run `-only-testing:ArtificialMindsUITests/ReaderInsetTests/testChapterLabelsClearPersistentHeaderAfterTurns` on the unfolded Duo. Check repeated turns, chapter destinations after dismissing Contents, in-page links and search results with the persistent header at normal and enlarged type. Compare against C15. Record any overlap or unexpected page movement. The new test adds one UI case. Full regression and independent device checks remain pending.

No workflow, simulator, gate, site or protected product branch changes by the assembly agent.
