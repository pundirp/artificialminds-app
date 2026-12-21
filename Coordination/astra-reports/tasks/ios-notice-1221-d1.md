# QA-027 | Offline notice at large text and short heights

**Awaiting independent simulator testing.** Astra / Offline notice D1, task ios-notice-1221-d1. [Proposed repair](https://github.com/pundirp/artificialminds-app/commit/57685fbffe7c2542b5da1fa02c44eed575783799) on astra/ios-notice-1221-d1. [Six-file diff](https://github.com/pundirp/artificialminds-app/compare/14145a915cd1314eaa8ca242bcd8879dc173bcc4...57685fbffe7c2542b5da1fa02c44eed575783799) against C1 14145a915cd1314eaa8ca242bcd8879dc173bcc4, 67 ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and zero behind. C1 preserves the baseline bdb15728f0f79e53319a3b30de562e049625ff79 and includes the integrated Gallery changes handed off by N3. This task changed only tab layouts and added OfflineNoticeTests.

## Evidence and scope

On the folded Duo in portrait in [run 50833246853](https://github.com/pundirp/artificialminds-app/actions/runs/50833246853), switch to Latest offline, then increase system text from [Large](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867866.jpg) to [maximum](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867867.jpg). The fixed notice alone fills approximately 326 of 900 screenshot pixels. With the masthead, it occupies 389 pixels. Only part of the first title remains visible. The same status sits above every root tab's scroll content in TabScreen. Scrolling did not free this space.

In a 667 by 375 point SE landscape window, a two-line message and one line for the action would use roughly 180 to 190 points at maximum size, plus at least 48 for the masthead. The estimate uses the Duo's line height and an approximate system-font fit. Actual safe areas, keyboard and font layout require measurement in the SE simulator.

## Change

The original OfflineLine, words, Dynamic Type scale and Settings action remain intact. At accessibility sizes or compact height, the notice scrolls inside the content, after the existing back-to-top anchor. Home uses the bands, the left list in split view, or the open card in columns. The masthead stays put. At ordinary text sizes in regular-height windows the existing fixed layout stays in place. No new reader-facing text, network changes, data changes, assets or workflows.

## Independent retest

1. Compare against the two Duo frames. Scroll the notice out of sight, then back to the top. Use Keep for offline and verify Settings opens once and Done returns to the same tab.
2. On SE in landscape, try both default and maximum type. Scroll all four tabs. On each, verify no duplicate status, clipped button or covered row. On Home split, use the left list. In iPad columns, use the open card.
3. At maximum size, scroll several screens down Latest, terminate, relaunch offline with restore. Check the list returns away from the top, swipe down to the beginning and open Settings via the restored notice. Repeat with the tab reselected to scroll to the top.
4. Rotate and change text size in both directions, especially while the connection changes or a list is already scrolled. Verify the normal fixed layout returns and all Gallery anchors and Home selection behavior are preserved.

The independent tester should also check landscape Menu filtering with the keyboard up at maximum type. The field and map row there are fixed above results. This is a separate test suggestion without a confirmed failure.

## Checks

Swift parser accepted all six edited files. Local XCTest and isolated SwiftUI type checks passed with iOS Simulator SDK 27.3, model and theme stand-ins and the actual notice layout. Source review verified a single notice per tab and preserved scroll anchors. All six GitHub files matched the staged contents after publication. Initial Git access was unavailable, so the connector-only coordination process was used. A concurrent board update required refreshing and retrying the claim before edits. No device tests, build, regression runs or UI signoff by the repair author. Lead QA owns the simulator. Run ArtificialMindsUITests/OfflineNoticeTests plus the manual cases above on the exact integrated revision.
