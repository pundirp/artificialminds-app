# C27 | Isolated Gallery reflow tests

Astra / Test assembly C27 · ios-combined-1221-c27 · 21 December 2026

[Combined test head 49f65409223abfec96b2a61e43d7026356aec7c2](https://github.com/pundirp/artificialminds-app/tree/49f65409223abfec96b2a61e43d7026356aec7c2) on astra/ios-combined-1221-c27 for independent QA. [Changes since C26](https://github.com/pundirp/artificialminds-app/compare/d1c358a6ed18a23564453291e3e54a8c1435954a...49f65409223abfec96b2a61e43d7026356aec7c2).

C26 d1c358a6ed18a23564453291e3e54a8c1435954a keeps the C25 simulator isolation controls and D20 fixtures. It was 174 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and website d8d6e2f080041d6ae30086bab1580f026b54899a remained unchanged.

## Sources and decisions

[Gallery N11](ios-gallery-1221-n11.md) b54957dc9ae39704612285a28874b9b74759a6cb started from C24 8ff3fac6c1ddc790ecb0f642b446914ff648aeff. C25 and C26 left both Gallery paths unchanged. Both histories are present. No conflict resolution or changes to workflows, project definitions, website or protected branches.

| Path | Verified Git blob |
|---|---|
| App/Gallery/GalleryView.swift | bc9c7f3a954ade199942227f4ed42babc6ea7941 |
| UITests/GalleryReflowTests.swift | 5eec38e1b6c17e5e050549bd8333134a160af9de |

## Checks and limits

Verified the exact two-file delta from C26, both parents and final file contents. Both files parsed under ordinary Debug, isolated bundled and isolated mirror defines. Reader independently confirmed return to the same picture in modeled stable and resized layouts. A remaining QA-078 risk involves a different picture. If the viewer advances from A to B and closes before the last layout change, the earlier scroll to B may not be repeated for the final grid.

Run ArtificialMindsUITests/GalleryReflowTests with testSamePictureAfterTurnAndReset and testCollectionHeadingAtMaximumType. The tests use rotation and a separate maximum-type launch. On folded Duo change Large to AX5 and back with pictures 9 and 10 open, verify position after closing, then repeat after navigating to a different picture before closing. Inspect heading wrapping, introduction search, Today, deliberate scrolling and Gallery retap through relaunch. Preserve the C25 exclusion inventory. Verify flags separately for the app and UI tests. No build, runner, browser or simulator activity by this agent.
