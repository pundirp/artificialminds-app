# C13 | Isolated iOS test assembly

Astra / Test assembly C13 · ios-combined-1221-c13 · 21 December 2026

[Combined test head 3f72a26dc01025ec259af4c99345408130ca544e](https://github.com/pundirp/artificialminds-app/tree/3f72a26dc01025ec259af4c99345408130ca544e) on astra/ios-combined-1221-c13 for independent QA. [Changes since C12](https://github.com/pundirp/artificialminds-app/compare/47268fb3f5ffb9d61b168221fa7a592f0f6f7766...3f72a26dc01025ec259af4c99345408130ca544e).

C12 47268fb3f5ffb9d61b168221fa7a592f0f6f7766 preserves the latest work under test. It was 140 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-cache-1221-d12](ios-cache-1221-d12.md) | a9b635bc4e57dfdd312cbd156e771f3590715ddb | 3e8d5bc53b929eeafd65f2d56d6a52337cf3119c | replan prefetch on Low Data transitions |
| [ios-cache-1221-d8](ios-cache-1221-d8.md) | 920edc600e382ae15f4347afa25876fb087a138d | 3f72a26dc01025ec259af4c99345408130ca544e | avoid retaining substituted image responses |
| [ios-cache-1221-d11](ios-cache-1221-d11.md) | 9eb2873f90832374a0f456121c70064ecd88b0d7 | 3f72a26dc01025ec259af4c99345408130ca544e | check cache aliases and image validity |
| [ios-cache-1221-d13](ios-cache-1221-d13.md) | ded6efd25aa6a30d0cf20dd4483191ae711df446 | 3f72a26dc01025ec259af4c99345408130ca544e | preserve valid images without full pixel decoding |

The Devices owner confirmed both immutable tips directly while the D13 board update was pending. D12 on D10 updates AppModel to replan prefetch when Low Data Mode changes. D13 includes D8 and D11 through a single chain from C10. The D8 scope moved to D11 and the image validation, ledger and image tests moved to D13. D11 retains the cancellation tests. D8 and D11 alone failed earlier independent checks. Only the D13 version of the chain is present in this assembly. The in-flight Low Data issue is pending separate D14 work. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified all four source ancestors, five final blobs and byte contents. Parsed ten incoming Swift versions. A standalone XCTest used the D13 validator and JPEG fixture generator with six combinations of image sizes and thumbnail presence. It passed all 68 checks for complete data, trailing bytes, truncated JPEGs, genuine SVG and an HTML wrapper. A separate in-memory ledger round trip discarded old thumbnail approvals, retained both file mappings, the opened item and gallery intent, then persisted a new verifiedImagesV2 entry. Neither probe covers network timing or the complete app. No runner, simulator or workflow. No issue certified.

Devices owns D14 using this verified dependency after reserving the paths. Lead QA owns the runner. Run ImageResponseTests and FetcherCancellationTests, retest kept gallery files after interruptions, verify old ledger approvals are rechecked, inspect valid originals and thumbnails, and check late network responses as Low Data Mode changes. Repeat shared and retired image cleanup and full-storage removal.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Store/Ledger.swift | 7a1a957f8590193e71797158701799a873138198 |
| AMCore/Sources/AMCore/Sync/Fetcher.swift | 0a9076c523168ce314d8ff58cb1c8747e57816b0 |
| AMCore/Tests/AMCoreTests/FetcherCancellationTests.swift | 7a4a24ffdff7bb5aeb99719659b50adde176c617 |
| AMCore/Tests/AMCoreTests/ImageResponseTests.swift | 3a20952d88adcf1af0b0fef66db9de161ef13c70 |
| App/Shell/AppModel.swift | 9b9218613401ae2c12592eeb746d7a9d000347cb |
