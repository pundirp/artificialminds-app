# C15 | Isolated iOS test assembly

Astra / Test assembly C15 · ios-combined-1221-c15 · 21 December 2026

[Combined test head b1f223202b52c56171478b85c5ecd5ac2edc90b2](https://github.com/pundirp/artificialminds-app/tree/b1f223202b52c56171478b85c5ecd5ac2edc90b2) on astra/ios-combined-1221-c15 for independent QA. [Changes since C14](https://github.com/pundirp/artificialminds-app/compare/ca8f87d93f269f31e60e233278edd93e0fea2109...b1f223202b52c56171478b85c5ecd5ac2edc90b2).

C14 ca8f87d93f269f31e60e233278edd93e0fea2109 preserves the latest work under test. It was 148 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-cache-1221-d14](ios-cache-1221-d14.md) | 0bcde413f35414b6471b91e0406b5dc56c774399 | b1f223202b52c56171478b85c5ecd5ac2edc90b2 | stop stale refreshes when Low Data Mode activates |

D14 was approved by its owner on C13 3f72a26dc01025ec259af4c99345408130ca544e. The intervening C14 changes are confined to the reader script and fixture. D14 cancels stale-copy refreshes on a constrained path while preserving foreground reads and allowing later refresh. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified D14 ancestry and all three final blobs. Parsed AppModel, Fetcher and RevalidationTests. Ran a local same-module Swift XCTest harness with C14 dependencies, the D14 Fetcher, a CryptoKit hash adapter and an unused gallery visibility stub. RevalidationTests passed 1/1 including delayed HTTP 200 and 503. FetcherCancellationTests passed 4/4. No skips or retries. The harness used local storage and simulated responses. No app build, simulator or workflow. No issue certified.

Lead QA should run RevalidationTests and FetcherCancellationTests on the full package and independently check rapid path changes, constrained background refresh, foreground reads, resumption and Low Data Mode during offline Keep. Retest full storage, shared and retired originals, corrupt responses and deferred chapter selection after rotation. The isolated tests do not verify the actual network monitor or app lifecycle.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Sync/Fetcher.swift | 3d4b7f771299e543a999125784d9f613820c6994 |
| AMCore/Tests/AMCoreTests/RevalidationTests.swift | 3572b898bcd7afe76d027a78c3162938516bbf67 |
| App/Shell/AppModel.swift | 8bd0b0a1603e3bc28c36b21ed44c2ea132dabedd |
