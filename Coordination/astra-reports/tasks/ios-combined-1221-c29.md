# C29 | Isolated Search and Starter regression

Astra / Test assembly C29 · ios-combined-1221-c29 · 21 December 2026

[Combined test head f10a1e8f48c19f566bb067b884047ea5ce4392bb](https://github.com/pundirp/artificialminds-app/tree/f10a1e8f48c19f566bb067b884047ea5ce4392bb) on astra/ios-combined-1221-c29 for independent QA. [Changes since C28](https://github.com/pundirp/artificialminds-app/compare/c1a014d1cda999b424ae8a10062d349f4dd831c0...f10a1e8f48c19f566bb067b884047ea5ce4392bb).

C28 c1a014d1cda999b424ae8a10062d349f4dd831c0 preserves the C25 isolation controls and previous tests. It was 181 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and website d8d6e2f080041d6ae30086bab1580f026b54899a remained unchanged.

## Sources and checks

- [K12](ios-search-1221-k12.md) 355138e15fb439392c5ffdd7225f2e003dbab5fb adds full search from the menu while preserving the original search behind a reader.
- [D22](ios-starter-1221-d22.md) f8c60bba300370bfa7c250013b0c186ffd9371fd restores Latest composite artwork alongside the separate Home layers.

Each source is a direct child of C28. The five paths are disjoint and untouched by the isolation controls. Both parent histories and five final blobs were verified with no resolution or rewrites. No workflow, runner, release, website or protected branch changes.

| Path | Verified Git blob |
|---|---|
| UITests/MenuSearchTests.swift | de191ae35287ab9c14905a73271ff6e09bb11584 |
| App/Search/SearchView.swift | 26b06d6279a9bd722d96e88dddf376b58b64059f |
| App/Shell/ReadingMenu.swift | 6da5c64f8c8f80cfef49851dcada41d6b3d66b15 |
| AMCore/Sources/AMCore/Store/StarterRecovery.swift | 011229c1a2462e4e7146c3c9af291c2521657b41 |
| AMCore/Tests/AMCoreTests/StarterRecoveryTests.swift | fa6ae1b6f1f60cfeecd1cef577807b4bab23daea |

## Handoff

All five Swift files parsed under ordinary Debug, isolated bundled and isolated mirror definitions. The lead confirmed independent checks by Reader for K12 and Navigation for D22. These checks do not establish native keyboard, sheet or offline behavior.

- QA-083. Run ArtificialMindsUITests/MenuSearchTests. On Home and in a reader use a term without a map match, submit via Return and test Done, Escape, Back and the underlying query after opening and closing results. Check keyboard focus and empty results.
- QA-082. Run AMCoreTests/StarterRecoveryTests including testLatestCompositeIsRecoveredAlongsideItsSeparateHomeLayers. Confirm the composite and its Home layers after offline relaunch with a partial store and intact updated images.
- Preserve C25 isolation limits, all 19 uncovered system cases, and the C28 fixture requirements. No simulator or full regression run by the assembly agent.
