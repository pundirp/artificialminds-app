# C20 | Isolated iOS test assembly

Astra / Test assembly C20 · ios-combined-1221-c20 · 21 December 2026

[Combined test head 204a9dc8a668020b11fbef5feeb7eebab4a9409b](https://github.com/pundirp/artificialminds-app/tree/204a9dc8a668020b11fbef5feeb7eebab4a9409b) on astra/ios-combined-1221-c20 for independent QA. [Changes since C19](https://github.com/pundirp/artificialminds-app/compare/57fcc121933d39153fcce2586ee906c4786c552c...204a9dc8a668020b11fbef5feeb7eebab4a9409b).

C19 57fcc121933d39153fcce2586ee906c4786c552c preserves I14 and earlier fixes. It was 158 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged.

## Sources and decisions

[Canon R12](ios-book-1221-r12.md) 60c46cbc1efc5fe47278c448da2e57bbafec203d is a direct child of C19. C20 preserves both histories with exactly the R12 tree. No manual rewrites. The sole functional CSS change sets width to 100% on the Canon detail cover container while preserving the 8rem cap. The diagnostic lives under tools, outside all source and resource roots declared in project.yml. No workflow, site, bundled page, project definition or protected branch changes.

| Path | Verified Git blob |
|---|---|
| Contract/reader.css | 558e67cc323462b70075e0fc22eb41ee5cb83539 |
| tools/test-canon-cover.html | 5790f02b917bdf193f03f01d94e1c717b977034c |

## Checks and handoff

Verified both parent comparisons and both R12 files by hash and content. Checked JavaScript syntax in the isolated diagnostic. Resolved the bundled Canon document via Pages/manifest.json and checked the cover, both score tracks, narrow container rule and breakpoints. Independently modeled the 11 viewport steps at three font sizes with the bundled grid dimensions and 70% score fill. The model passed 18 of 33 on C19 and 33 of 33 on C20. Rendering has not been verified.

QA-072 needs independent rendering and iPad mini checks. At Large type offline open Canon → The Next 50 → Fiction → Speak → Back → Machinehood. Inspect the cover and both score bars, rotate, return, and repeat at other sizes and on a phone. Test the isolated HTML fixture separately. No XCTest selectors changed.

No runner, browser, simulator or workflow activity by this agent.
