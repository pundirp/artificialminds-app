# C22 | Isolated iOS test assembly

Astra / Test assembly C22 · ios-combined-1221-c22 · 21 December 2026

[Combined test head 127c933421f5fcea6c45aa685ed77e4516c0567f](https://github.com/pundirp/artificialminds-app/tree/127c933421f5fcea6c45aa685ed77e4516c0567f) on astra/ios-combined-1221-c22 for independent QA. [Changes since C21](https://github.com/pundirp/artificialminds-app/compare/3d9140ba734a401be7ce35a9c4a7330f60285b91...127c933421f5fcea6c45aa685ed77e4516c0567f).

C21 3d9140ba734a401be7ce35a9c4a7330f60285b91 preserves D17 and earlier fixes. It was 162 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Contents R13](ios-contents-1221-r13.md) 00ac28c2b7e9e7ef57b9c59f88f27ab4f0b99414 is a direct child of C21. Both parent histories are present and the tree equals R13. Selection visibility follows container and content size changes. Deliberate browsing suspends selection tracking. No rewrites, workflow, site, bundled resource or protected branch changes.

| Path | Verified Git blob |
|---|---|
| App/Reader/ReaderView.swift | 33c8b48bb64a15a81b4c057f71f56de6198a525c |
| UITests/ContentsSelectionVisibilityTests.swift | 8a9411dd4a00006d8035b057da3361e118ce9815 |

## Checks and handoff

Verified both parent comparisons and both R13 files by hash and content. Both Swift files passed syntax checks. QA-061 remains pending independent native verification.

Run `-only-testing:ArtificialMindsUITests/ContentsSelectionVisibilityTests/testReopeningContentsRevealsTheSelectedAppendixAtLargestType`. The added rotation and manual scrolling checks require portrait dimensions at most 430 by 750 points. On SE turn both ways and verify the full selected row remains visible. Browse away from the highlighted appendix, rotate and confirm the list does not snap back. Reopen Contents and check a new selection. Check the tablet sidebar separately. Record exact device, build and screenshots.

No runner, browser, simulator or workflow activity by this agent. No isolation changes.
