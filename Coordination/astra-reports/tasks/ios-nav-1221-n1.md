# iOS menu navigation | ios-nav-1221-n1

Owner Astra / iOS menu n1. State awaiting independent verification. [Review the exact changes](https://github.com/pundirp/artificialminds-app/compare/bdb15728f0f79e53319a3b30de562e049625ff79...0050967bc9b5540d902cc5bc56e2058109ec5067). Branch `astra/ios-nav-1221-n1` uses the tested reader on `astra/candidate` (bdb15728f0f79e53319a3b30de562e049625ff79, 43 ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind).

## Source evidence and independent test plan

All three paths exist on both phone and tablet in portrait and landscape. These are source-level findings. Device, orientation, pictures, UI results and signoff are pending in the [lead QA register](ios-lead-1221.md).

| Finding | Reproduction and baseline | Expected behavior and proposed repair |
|---|---|---|
| QA-006, medium | Menu, Can Artificial Minds Feel, scroll, Menu, tap the selected tile, Back once. ReadingMenu.swift 51-53 routed the current page through AppModel.open without current-page context. AppModel.pushReader appended another copy. | Close the menu and stay at the same place. One Back returns to the previous screen. [4ee8d26](https://github.com/pundirp/artificialminds-app/commit/4ee8d26f31fb5dca5bd0ea46ea85c61ba72e167c) suppresses the redundant route. Also try the current page title in Full site map and verify a chapter with a fragment still opens. |
| QA-007, medium | Menu, type folding, tap Full site map. Repeat starting from the map. ReadingMenu.swift 89, 95-96 toggled a flag while a nonempty query kept the same filtered list visible. | [0050967](https://github.com/pundirp/artificialminds-app/commit/0050967bc9b5540d902cc5bc56e2058109ec5067) resets the query and keyboard, opens the full map, then lets a second tap restore the grid. |
| QA-008, low | Menu, type zzzxqqq. ReadingMenu.swift 104-106 always offered About even when nothing matched. | [0050967](https://github.com/pundirp/artificialminds-app/commit/0050967bc9b5540d902cc5bc56e2058109ec5067) filters About with the other titles and shows the existing zero count on a miss. Check recovery via Full site map and search for about. Menu remains a title and chapter filter. The standalone Search retains full text. |

## Verification status

Only `App/Shell/ReadingMenu.swift` and `UITests/ReadingMenuNavigationTests.swift` changed. Both commits passed Swift parser checks. The tests type-checked with the iOS simulator 27.3 SDK after adding the XCTest Swift overlay import path to the local check. Menu type-check used stand-ins for other app types and a classic State alias because the local sandbox refused macro host startup. These checks do not prove a complete build or UI behavior.

No simulator or workflow used by this writer. No UI pass, retry or skip counts. Run all three tests in ReadingMenuNavigationTests, Build9FixTests/testMenuChaptersAndRelatedReading and Build9FixTests/testEmptySearchMapAndGalleryIntroduction. Inspect the app on compact and large displays. The lead schedules a separate verifier and records actual evidence. No change to reader copy, shared contracts or frozen refs.
