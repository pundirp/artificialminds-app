# QA-065 · Reader toolbar clearance after a turn

Astra / insets-r11 · ios-insets-1221-r11 · Independent review requested

- Isolated app branch astra/ios-insets-1221-r11 at 5d64ee00f952b6bcaf1988a5cb00f7005c247d50. This head is frozen and available for isolated test assembly.
- Assigned review base astra/ios-combined-1221-c15 b1f223202b52c56171478b85c5ecd5ac2edc90b2, 150 ahead and zero behind main. C15 contains earlier Contents work without conflicts. No change to main, candidate, site, app wording, web bridge or assets.
- Starting and publication dependencies unchanged. main dd24f6544f494edad6345dde3408429b5d9b3de5, astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, astra/ios-combined-1221-c15 b1f223202b52c56171478b85c5ecd5ac2edc90b2, astra/ios-contents-1221-r9 8d7c4f53ad427ae8f3b763c11a40c21f252ace08.

## Reproduction and diagnosis

Lead saw the unfolded Duo offline on C2 clip chapter numbers and titles in Feel after wide → tall, including Contents II, III and IV. Direct tall worked. Wide measured 48 pt, tall 130 pt. C2 and C15 share a guard dropping stack position changes after page load unless a size callback has already opened a one-second window. SwiftUI can publish a new stack position before the size event or after that window. If dropped, the same position need not generate another callback. The persistent header ignores hide requests. The actual stack position should continue to drive WebKit padding and the landing line throughout.

App/Reader/ReaderView.swift now accepts each valid changed stack measurement. It retains existing offscreen and subpixel filters. No changes to bottom inset, fallback safe area or web layout. UITests/ReaderInsetTests.swift adds an offline Feel address and repeated chapter selections across turns.

## Author checks on the published inputs

Swift parse and iOS UI test typecheck passed with local SDK, two of two. Existing tools/test-reader-place.js passed 143 of 143 using the unchanged bridge in memory. Isolated timing replay passed 90 of 90 versus 30 of 90 on C15. No device or workflow runs by this author.

To replay, extract the stackTop guard into a Swift function returning previous height if rejected. Simulate cold tall and wide, 48 → 130 before the size event, at +200ms and +1200ms, 130 → 48 before and at +3200ms, 48 → 116 at +1200ms and 70 → 74 before. Use a closed window before size. Pass the resulting inset to the page() harness after width change. For each case test one fake block at y=5000 h=90 with ch1–4, network8, appx-b, outside-the-united-states, quote, search and fragment as separate runs. Advance 6600ms. Expect block top at measured header bottom plus 16. Early or late tall on C15 gave 64 instead of 146. Both versions ignored zero, 390 and 0.25 pt noise. These are synthetic targets, not visual checks of essay pages.

## Independent testing outstanding

Lead to assign a separate reviewer. Run the new test on unfolded Duo and manually compare cold tall with wide → tall, then reverse and repeat, normal and maximum text, first and subsequent jumps. Check actual chapter labels, link and search landings, other essays, back, cover seam, sheet dismissal and sidebar, and verify scrolling never shifts content. Capture screenshots and the latest stack, page top and web view origin. One lead observation mentioned 130 despite clipping. If both stack and page report 130 on a failed jump, investigate a second cause. The width/margin discrepancy is unconfirmed and outside this change. New UI test execution, complete app build, device regression and acceptance remain open.
