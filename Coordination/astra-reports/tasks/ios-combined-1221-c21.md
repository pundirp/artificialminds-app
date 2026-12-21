# C21 | Isolated iOS test assembly

Astra / Test assembly C21 · ios-combined-1221-c21 · 21 December 2026

[Combined test head 3d9140ba734a401be7ce35a9c4a7330f60285b91](https://github.com/pundirp/artificialminds-app/tree/3d9140ba734a401be7ce35a9c4a7330f60285b91) on astra/ios-combined-1221-c21 for independent QA. [Changes since C20](https://github.com/pundirp/artificialminds-app/compare/204a9dc8a668020b11fbef5feeb7eebab4a9409b...3d9140ba734a401be7ce35a9c4a7330f60285b91).

C20 204a9dc8a668020b11fbef5feeb7eebab4a9409b preserves R12 and earlier fixes. It was 160 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Settings D17](ios-settings-1221-d17.md) 339268756860cb7579b27a8e5bc8025b880ed650 is a direct child of C20. C21 preserves both histories with exactly the D17 tree. The Settings return now responds to delayed changes in content and viewport height, ignores offset changes, and stops following Privacy when manual tracking starts. No rewrites, workflow, site, bundled resource or protected branch changes.

| Path | Verified Git blob |
|---|---|
| App/Settings/SettingsView.swift | 7b5e75f76364d88b026b6893ef0fc41a69896f72 |
| UITests/SettingsReturnTests.swift | f732738982462aff35dac99591641206fd40fa6b |

## Checks and handoff

Verified both parent comparisons and both D17 files by hash and content. Both Swift files passed syntax checks. Navigation independently modeled delayed reflow and manual interaction. The earlier C19 manual failure occurred with fixture A, fixture B and ordinary bundled offline content. QA-038 stays open pending native checks.

Run `-only-testing:ArtificialMindsUITests/SettingsReturnTests/testPrivacyAtMaximumType` on SE. The test forces offline mode. Repeat manually against both isolated fixtures and ordinary bundled offline content. Return from Privacy twice and wait for Keep rows to settle each time. Check the entire original row remains visible, manual scrolling reaches Reading without snapping back and a fresh Settings visit starts at Reading. Check About and offline targets separately. Record exact device, build and screenshots. The two test selectors are unchanged.

No runner, browser, simulator or workflow activity by this agent.
