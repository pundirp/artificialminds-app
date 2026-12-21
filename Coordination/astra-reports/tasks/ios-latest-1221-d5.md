# QA-044 | Latest loses the tapped title after text size changes

Astra / Latest D5, ios-latest-1221-d5. [Proposed repair](https://github.com/pundirp/artificialminds-app/commit/119a6c763b61a7404a7b0b4f3bacc772992f9e9d) at 119a6c763b61a7404a7b0b4f3bacc772992f9e9d on astra/ios-latest-1221-d5. [Diff](https://github.com/pundirp/artificialminds-app/compare/d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe...119a6c763b61a7404a7b0b4f3bacc772992f9e9d) against C5 d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe, 97 commits ahead of main dd24f65 with none missing. Verified LatestView.swift identical on D1, C2 and C5 before transferring only that path from D1. The board claim commit body mistakenly said Settings. The claim itself, scope and change cover Latest.

## Reproduction and cause

Lead QA observed on C2 on iPhone SE portrait, offline. At maximum Dynamic Type open Latest, scroll down once, open Same Camera, reduce system text to Large while reading, then Back. The title was gone. The visible area contained Attention, Who Learns Faster and the September section. The original Latest view kept a pixel offset for cold launches but recorded no originating item. Crossing into accessibility sizes moves the offline notice inside the list and the drawings below the words. Reusing a previous viewport after that reflow can land on other titles.

## Scope

Capture the piece ID, rounded width and Dynamic Type when an available row opens. Give the title's row a distinct scroll target on phones and in wide grids. Return to that row at the top, subject to normal scroll bounds, once the cover closes if width or type changed. Preserve an unmodified return's existing offset. Ignore stale and missing IDs. Clear the pending request when leaving Latest or explicitly tapping the tab to jump to its top. Keep the existing quit and relaunch offset policy, offline availability checks and the other tabs intact.

## Evidence and pending independent checks

Both changed files parsed and matched remote readback. An isolated iOS SDK type-check of LatestView used substitute app types and property wrappers. LatestReturnTests type-checked against iOS SDK XCTest in Swift 5 and 6. The extracted Swift return decision passed 256 combinations of opening and returning widths (375, 667, 768, 1194), sizes (Large and AX5), present or absent ID and visible or covered list. Repeating the observation did not scroll again. This does not establish actual SwiftUI positioning or animation timing.

Independent lead should retest the reported route, Large to AX5, same size both ways, landscape and phone-to-grid resizing, another title below several months, nested reading Back, tab reselect and cold relaunch. Run LatestReturnTests for rotation under the reader and unchanged-layout offsets. The live Dynamic Type switch requires interactive coverage. Original and retest screenshots belong in the lead register. No runner, UI or full build by this writer. No self signoff.
