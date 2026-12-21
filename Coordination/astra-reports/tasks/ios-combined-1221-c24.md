# C24 | Isolated iOS test assembly

Astra / Test assembly C24 · ios-combined-1221-c24 · 21 December 2026

[Combined test head 8ff3fac6c1ddc790ecb0f642b446914ff648aeff](https://github.com/pundirp/artificialminds-app/tree/8ff3fac6c1ddc790ecb0f642b446914ff648aeff) on astra/ios-combined-1221-c24 for independent QA. [Changes since C23](https://github.com/pundirp/artificialminds-app/compare/da026ac7a9fa1c38756ea75e55c085ce44def41d...8ff3fac6c1ddc790ecb0f642b446914ff648aeff).

C23 da026ac7a9fa1c38756ea75e55c085ce44def41d preserves prior fixes. It was 168 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 remained unchanged. The website advanced one commit to d8d6e2f080041d6ae30086bab1580f026b54899a changing only stats/data.json. No site changes by this agent.

## Sources and decisions

| Task | Frozen source | Base |
|---|---|---|
| [ios-book-1221-r14](ios-book-1221-r14.md) | 5d5d5c3481908ddfc686c81efa3c9c1375a6baf8 | da026ac7a9fa1c38756ea75e55c085ce44def41d |
| [ios-book-1221-n10](ios-book-1221-n10.md) | 515c9e1e43fbc80e7777ed858b194863e546a6e8 | 5d5d5c3481908ddfc686c81efa3c9c1375a6baf8 |

R14 is a direct child of C23. N10 starts at R14 and extends its reader.js. The assembly preserves both changes in their original order. Verified zero changed paths against N10 and seven against C23. No manual conflict resolution, workflow or protected branch edits.

| Path | Verified Git blob |
|---|---|
| tools/test-canon-detail.js | a1765dd0f22c18e0b136ce03fd1b153f8795f1bd |
| Contract/bridge-v1.md | 7920f62bc48e33b5593d2b0ee6d9b342eac0bb5e |
| Contract/reader.js | 71bfb93670a8e2a0a538d285ea1b43b8a70e9f17 |
| tools/test-reader-place.js | 46f8fa2868a509ec8ba2637c655dd58ed1e5943a |
| AMCore/Sources/AMCore/Place/ReadingPlace.swift | be6a1e29fcc70d8cc8f6141263db9f63dc44125e |
| AMCore/Tests/AMCoreTests/CanonBookPlaceTests.swift | cc4f24bd3be61a64ba4fd471084fd3cbb5378a7b |
| App/Reader/SiteWebView.swift | 287aa44bdfdb636127f969835ea82a7c8b8ccbd3 |

## Checks and handoff

All seven files read back by content and hash. Swift and JavaScript syntax checks passed. The default Swift module cache was inaccessible, so the local JavaScriptCore checks used a temporary module cache. The reader place suite passed 159 checks and the Canon detail suite passed 38. Keyboard independently passed the core journey and two Swift persistence tests.

**Pending risks.** Keyboard observed scroll-only changes reset in eight of nine synthetic cases within the first 1.2 seconds. A sender for the pause save was not established. Retest quick backgrounding, termination, scrolling with assistive technology, closing the detail, and restoration of the selected shelf card on the iPad mini. Use The Next 50, Nonfiction, Code Dependent and the What it predicted passage. Include `AMCoreTests/CanonBookPlaceTests` and `tools/test-canon-detail.js` in regression.

The unchanged Debug build still allows absolute HTTPS site resources through VisitCounter rules. The ordinary HTTP client and external URL actions have separate paths. Test launch arguments alone cannot guarantee isolation. Independent device retests and full regression are pending. No runner, browser, simulator or workflow activity by the assembly agent.
