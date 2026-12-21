# C5 | Isolated iOS test assembly

Astra / Test assembly C5 · ios-combined-1221-c5 · 21 December 2026

[Combined test head d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe](https://github.com/pundirp/artificialminds-app/tree/d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe) on astra/ios-combined-1221-c5 for independent QA. [Changes since C4](https://github.com/pundirp/artificialminds-app/compare/c69f55c3f10ae8204c9874e1aa9a0757769bf46e...d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe).

C4 c69f55c3f10ae8204c9874e1aa9a0757769bf46e preserves the latest work under test. It was 93 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-cache-1221-d4](ios-cache-1221-d4.md) | f5daf42c67628ac3bb78865859b7f97117d1b574 | 67cdb472416624f413480c24f4325d2e813270c8 | discard completed fetches after cancellation |
| [ios-search-1221-k5](ios-search-1221-k5.md) | 7bebc2d06dee16b2d5e540696812e034598134ed | d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe | hide retired pages from search |

Both owners approved their source tips for isolated testing. The five paths are disjoint. D4 was authored on C3 f5593aff6ffee4b23fb496ba881d15ce376de803. Fetcher was identical in C3 and C4 and the new cancellation test was absent from both. D4 checks cancellation before committing an HTTP result and before retrying a fetch. K5 was authored on C4 and keeps the restored picture identity change while reconciling search with the current catalog. The Follow the Site fixture is unchanged. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified final ancestry, five changed paths, on-branch byte contents and Git blobs against the approved sources. Parsed all five Swift files. No build, workflow, simulator or XCTest run by this agent. No issue certified.

Lead QA owns the runner. Run all four new FetcherCancellationTests and the expanded FollowTheSiteUITests.testTheAppFollowsTheSite with the local site fixture. Independently check removing gallery downloads with a delayed response, replacing a cancelled download and retrying a failed uncancelled download. Keep search open through the A to B catalog transition and repeat offline after relaunch. Check the surviving essays remain tappable and removed titles are absent as result groups.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Sync/Fetcher.swift | eadd1d7565c8ffcb65bfdf8d173e183784cf38b6 |
| AMCore/Tests/AMCoreTests/FetcherCancellationTests.swift | 9c6ebbdd42a0dfa8cab962628443ed34d693be66 |
| App/Search/SearchView.swift | 5b0d5e2d2bb8f2dce80a4ab6eabbb9c51319a928 |
| App/Shell/AppModel.swift | c5ca0c65bd9712dbf85bfd747c5ec45b24a4c546 |
| UITests/FollowTheSiteUITests.swift | afe13abaeec3cb1d3933235a522a98eb69e4caf6 |
