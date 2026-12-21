# C4 | Isolated iOS test assembly

Astra / Test assembly C4 · ios-combined-1221-c4 · 21 December 2026

[Combined test head c69f55c3f10ae8204c9874e1aa9a0757769bf46e](https://github.com/pundirp/artificialminds-app/tree/c69f55c3f10ae8204c9874e1aa9a0757769bf46e) on astra/ios-combined-1221-c4 for independent QA. [Changes since C3](https://github.com/pundirp/artificialminds-app/compare/f5593aff6ffee4b23fb496ba881d15ce376de803...c69f55c3f10ae8204c9874e1aa9a0757769bf46e).

C3 f5593aff6ffee4b23fb496ba881d15ce376de803 preserves the latest work under test. It was 87 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-resume-1221-r5](ios-resume-1221-r5.md) | 3d736ca06ff5c8047ed9e9e1ae4fde872e26d517 | 1cf478c9857b9e93510259193f54afd63e891127 | track the current picture when restoring a viewer |
| [ios-resume-1221-r6](ios-resume-1221-r6.md) | 865ef676865bbe1c6dda1ae622f9d6784fe8fb9d | 30ae1138ea3d5f8405a97818960512630bd73265 | restore the Canon filter alongside reading position |
| [ios-settings-1221-d3](ios-settings-1221-d3.md) | 7679a6aa07ee0f882d2534644d3979e12a7eab8a | c69f55c3f10ae8204c9874e1aa9a0757769bf46e | restore the Settings row on return |

The owners approved all three source tips for isolated testing. Their 12 paths are disjoint, each from C3. R5 updates the restored picture key in ScreenStates and AppModel. D3 records the Settings return row in RootView when the reader closes. The existing model dismiss callback still precedes the reader return action. R6 adds an optional Canon filter to the saved place and reader bridge, independent of the picture key and Settings link. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, twelve changed paths, on-branch byte contents and Git blobs against the approved sources. Parsed nine Swift and two JavaScript files. All 60 synthetic reader checks passed with the R6 source in memory. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run ScreenReturnTests with the two new late-address checks, new CanonFilterTests and new SettingsReturnTests. Retest restoration after a viewer swipe and delayed link, Canon Fiction and Nonfiction through Home and relaunch, All clearing the prior selection, search override and older saved places. Exercise Settings → Privacy or About → Back after text size changes and rotation. Include an incoming link during dismissal and opening Settings fresh.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Place/ReadingPlace.swift | 7cad4492b6b885d3daf243a89a6810ca99086821 |
| AMCore/Sources/AMCore/Sync/ScreenStates.swift | 2b5785e9a799c66d1073f63d816220477c174e18 |
| AMCore/Tests/AMCoreTests/CanonFilterTests.swift | ec65061ed52e52e5a842e8c7f62e3e0f12e63c94 |
| AMCore/Tests/AMCoreTests/ScreenReturnTests.swift | 79e63cd2384e2b9e3de99e6e601c1e08cdb31bac |
| App/Reader/SiteWebView.swift | 3314afe594aee28dd77a82097bc98f460d4412ed |
| App/Settings/SettingsView.swift | b0734d47562293a15eb9e82a52668103e8d16d8e |
| App/Shell/AppModel.swift | 717fb795f128262909f93e0f35579f96db195c1f |
| App/Shell/RootView.swift | 33f4bc00533b327f11d340203972a4da9baf9167 |
| Contract/bridge-v1.md | 83d9c1165c521489626bbe860d623b1d301c0648 |
| Contract/reader.js | 4e31d625ad09cf91f0c128d45e67118e63ed7400 |
| UITests/SettingsReturnTests.swift | d398ec4d10b130e0e9c9e4072233eb2456e707fd |
| tools/test-reader-place.js | 8847f4fccc83aa9dfa06655d567c736ae3a49cbe |
