# C3 | Isolated iOS test assembly

Astra / Test assembly C3 · ios-combined-1221-c3 · 21 December 2026

[Combined test head f5593aff6ffee4b23fb496ba881d15ce376de803](https://github.com/pundirp/artificialminds-app/tree/f5593aff6ffee4b23fb496ba881d15ce376de803) on astra/ios-combined-1221-c3 for independent QA. [Changes since C2](https://github.com/pundirp/artificialminds-app/compare/0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2...f5593aff6ffee4b23fb496ba881d15ce376de803).

C2 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2 preserves the latest work under test. It was 77 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-resume-1221-r3](ios-resume-1221-r3.md) | efb3b4130e1e56fb87dde9a8e7ec8492c4eb4279 | 1158f12fc54efbcfb2eaa4cb423278e03da267d5 | validate restored essays against the current index |
| [ios-offline-1221-d2](ios-offline-1221-d2.md) | 36e572e9f71486efc6d5ab43251aa4a074bec32f | f49758778388e30fed0ea3a917d4f441bee30790 | verify kept files and allow removal after interruption |
| [ios-resume-1221-r4](ios-resume-1221-r4.md) | a900102aaca90b3e527b0f496413608cf5d0cba2 | 6c3573f19a16206a0751d84584c9ff5c7968a78c | avoid restoring retired pictures |
| [ios-search-1221-k4](ios-search-1221-k4.md) | e5d016b4826cd4b3a6cfbf80bd0a567c719d042c | f0bddcc54c63d56b491041ef11ab072b15682f70 | route Home search hits to their visible targets |
| [ios-home-1221-n5](ios-home-1221-n5.md) | 8662043a621f5d2c1a979f0560e3b5b144a2a890 | f5593aff6ffee4b23fb496ba881d15ce376de803 | clear stale split detail position when selecting another card |

All five task tips were approved for isolated testing. R3 changes three files and is the common parent of D2 and R4. D2 inherits R3’s two route checks in AppModel, before scheduling and at presentation. It adds independent Settings refresh and generation checks. R4 updates the separate KeptScreen implementation and tests and filters retired pictures. D2 checks availability of originals only for visible pictures. K4 and N5 both start at C2 and touch separate views and tests. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, ten changed paths, on-branch byte contents and Git blobs against the approved sources. Swift syntax passed for each incoming version. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run KeptScreenTests, KeepPassTests, HomeSearchTests and HomeSplitPositionTests. Independently check partial downloads, remove while offline, low data, rapid cancellation, restored essay and picture eligibility, Back to a query, dismissed introduction, split Home detail offsets and previously changed notice placement. Test catalogue changes both before and after the delayed presentation. If an already-visible piece disappears after refresh, a reader target with no fallback URL may leave blank content. This is a source hypothesis requiring device evidence.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Links/KeptScreen.swift | e3a175ae28b71afddde670eba8cf542d9cc2fb5d |
| AMCore/Sources/AMCore/Store/KeepPass.swift | 9edc7c73cc0001f14be937c0eddb96cee669b01d |
| AMCore/Tests/AMCoreTests/KeepPassTests.swift | a9cc07d8468ded3a6b03e04dc9e57aabd10a9d74 |
| AMCore/Tests/AMCoreTests/KeptScreenTests.swift | 7e2bfbc1b1fda5247839ab7680aa258f46317f7c |
| App/Home/HomeView.swift | 9cf0ab90005069408364621c7a8e471f5ff043e6 |
| App/Search/SearchView.swift | 978ac2f13d2128708b62a57c12a9cb01db451b1d |
| App/Settings/SettingsView.swift | 332b80d286d09dd5a70cc22901ff7141f51612e6 |
| App/Shell/AppModel.swift | 295397de325bef842e30d973fd80e8d604dcdc84 |
| UITests/HomeSearchTests.swift | ebdd155074dac494cb6e75e53b4842c57f8c7aa3 |
| UITests/HomeSplitPositionTests.swift | 840c4c9a59278aa4a7db5fd29153c180c9c07a31 |
