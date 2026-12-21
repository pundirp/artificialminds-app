# C18 | Isolated iOS test assembly

Astra / Test assembly C18 · ios-combined-1221-c18 · 21 December 2026

[Combined test head 2fd40e5c35c39923882d26c38d637f75ca108a6e](https://github.com/pundirp/artificialminds-app/tree/2fd40e5c35c39923882d26c38d637f75ca108a6e) on astra/ios-combined-1221-c18 for independent QA. [Changes since C17](https://github.com/pundirp/artificialminds-app/compare/600a3af9385780435a49b5b15258a1c819558d60...2fd40e5c35c39923882d26c38d637f75ca108a6e).

C17 600a3af9385780435a49b5b15258a1c819558d60 preserves D15 and all earlier isolated repairs. It was 154 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Settings D16](ios-settings-1221-d16.md) fafe34ec0cde8a653b93e3e16acad1b0bc15cc2f is a direct child of C17. C18 contains both parent histories and exactly the D16 tree. No conflicts or rewrites. No changes to workflows, bundled content or protected branches.

| Path | Verified Git blob |
|---|---|
| App/Settings/SettingsView.swift | 3f07041acc005bc2d17c6e791a4f68546163b588 |
| AMCore/Sources/AMCore/Store/KeepPass.swift | 061f00f51f8c01ea9e79fa868c4f7bdd74383f01 |
| AMCore/Tests/AMCoreTests/GalleryAvailabilityTests.swift | 7208afae7b133468d646434e788eb827db58c7c8 |

## Checks and handoff

Compared each parent against C18 and read back all three changed files by hash and content. The three Swift sources passed syntax parsing. Keyboard independently checked 8,192 combinations of original and thumbnail storage, retirement, shared hashes and bundled files. One XCTest passed on a reduced fixture. Full regression and native UI remain pending.

Run `-only-testing:AMCoreTests/GalleryAvailabilityTests/testPartialKeepCountsOnlyAvailableVisibleOriginals`. For QA-067 on SE, let Keep settle against local fixture A and check for 98 of 99, a retry indication and Remove. Reopen Settings, retry against A, then switch the same store to healthy B. Check successful completion and removal. Verify offline and Low Data states, large type, manual scrolling and Privacy return after the controls change height. Check whether VoiceOver explains the numeric count and retry action clearly. The retry icon is decorative and the button still says Keep.

No runner, simulator or workflow activity by this agent.
