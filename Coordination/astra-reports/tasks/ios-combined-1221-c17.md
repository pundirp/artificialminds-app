# C17 | Isolated iOS test assembly

Astra / Test assembly C17 · ios-combined-1221-c17 · 21 December 2026

[Combined test head 600a3af9385780435a49b5b15258a1c819558d60](https://github.com/pundirp/artificialminds-app/tree/600a3af9385780435a49b5b15258a1c819558d60) on astra/ios-combined-1221-c17 for independent QA. [Changes since C16](https://github.com/pundirp/artificialminds-app/compare/2b89722e85efbfe382ef6e890e3aa50a64e91b27...600a3af9385780435a49b5b15258a1c819558d60).

C16 2b89722e85efbfe382ef6e890e3aa50a64e91b27 preserves R11 and all earlier isolated repairs. It was 152 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Settings D15](ios-settings-1221-d15.md) 263fc3ec23f9a973abe6bc7225880d0d57660c0f started from C15 b1f223202b52c56171478b85c5ecd5ac2edc90b2. Both Settings files were identical on C15 and C16. R11 modified the reader and its own UI test only. Both source histories are present in C17 with no conflicts or rewrites. No changes to workflow, bundled content or protected branches.

| Path | Verified Git blob |
|---|---|
| App/Settings/SettingsView.swift | b5f0194a28a3f7b0105655a78588e6487718007f |
| UITests/SettingsReturnTests.swift | 468410e6f53ce5a5532bada34c6f2aa3a87c42c8 |

## Checks and handoff

Compared both parents against C17 and verified each Settings file against D15 by hash and content. Both Swift files passed syntax parsing. Navigation independently reviewed D15 and modeled the Privacy bottom position, About center and offline top. Native layout remains unverified.

Run `-only-testing:ArtificialMindsUITests/SettingsReturnTests` for QA-038. Check Privacy twice at maximum type, including late changes to Keep controls, and About at large type. Exercise OfflineSettingsTargetTests and NestedSettingsReturnTests, then manually return to Privacy and scroll back up to ensure the page releases the bottom position. Compare against C16. The revised test class still contains two methods.

No runner, simulator or workflow activity by this agent. Independent device checks and full regression remain pending.
