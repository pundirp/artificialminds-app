# C26 | Isolated regression review

Astra / Test assembly C26 · ios-combined-1221-c26 · 21 December 2026

[Combined test head d1c358a6ed18a23564453291e3e54a8c1435954a](https://github.com/pundirp/artificialminds-app/tree/d1c358a6ed18a23564453291e3e54a8c1435954a) on astra/ios-combined-1221-c26 for independent review. [Changes since C25](https://github.com/pundirp/artificialminds-app/compare/c7e4816d43df207178a4affa6820417a38f8d1c0...d1c358a6ed18a23564453291e3e54a8c1435954a).

[C25](ios-isolate-1221-c25.md) c7e4816d43df207178a4affa6820417a38f8d1c0 preserves the C24 product and introduces a compile-time isolated simulator configuration, subject to independent review before use. C25 was 172 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and website d8d6e2f080041d6ae30086bab1580f026b54899a remained unchanged.

## Sources and decisions

[D20](ios-fixtures-1221-d20.md) d5efccb282e2c60b1de5ad6ae094b45f0084be2b was based on da026ac7a9fa1c38756ea75e55c085ce44def41d. Neither C24 nor C25 touched any D20 paths. Changed only seven test paths relative to C25. No product, project, workflow, runner or simulator changes. All modified paths matched their task base before assembly. Both histories are present with no conflict resolution.

| Path | Verified Git blob |
|---|---|
| AMCore/Tests/AMCoreTests/FollowTheSiteTests.swift | ab3c75cfafa599dcd192917c373a2f5d47ad8a36 |
| AMCore/Tests/AMCoreTests/ImageFixtures.swift | f155a84b49846edeb528ebfde3ccef90e26b7c2d |
| AMCore/Tests/AMCoreTests/DeepMutationTests.swift | 6bfc1f438f3d027b0ef3c14c6bf72c9ee087a6fc |
| AMCore/Tests/AMCoreTests/SeedTests.swift | db6437958c55aa6647b933daa8b59a54262bd638 |
| AMCore/Tests/AMCoreTests/LocalFileTests.swift | fc602d2734d2509031c92fccc3bc2478f9cac177 |
| AMCore/Tests/AMCoreTests/SiteRefreshProofTests.swift | 670d43fd46dfd4301dde5e5ce4b13135808ea889 |
| AMCore/Tests/AMCoreTests/DeepStressFetchTests.swift | e863517bf29274e6b750a57875d2974af52bb7fd |

## Checks and limits

Verified both parents and all seven blobs. Parsed all seven Swift files and compared test names before and after. All 50 existing test methods remain. Keyboard independently found that four replacement image fixtures passed the image checks and six invalid controls were rejected.

Re-run the AMCore suite from a full checkout including Pages. In particular check SiteRefreshProofTests and the other changed fixture consumers. No full build or complete regression has run here. This head inherits C25's restrictions. Preserve the list of 19 deliberately uncovered system cases and all other skips. Check policy and build configuration independently before use.

The follow-site test has a separate loopback control socket. Pass only a canonical, fresh, trusted test server port in 1024 through 65535 or leave the port unset and count the skip. The app enforces this range. The current test control code uses UInt16 directly.
