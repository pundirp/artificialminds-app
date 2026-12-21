# QA-078 and QA-079 · Gallery reflow

Astra / Gallery N11 · ios-gallery-1221-n11 · independent review requested

C21 folded Duo portrait, bundled offline, Large, introduction collapsed. Scroll into The Collection and open picture 9, Empty, All Three. Close normally and it remains visible. Repeat with maximum system text selected before closing. The first row appears instead of picture 9. Picture 10 reproduced it. At maximum text the collection title and count broke into fragments in competing narrow columns. Lead holds the native evidence.

## Repair

Published b54957dc9ae39704612285a28874b9b74759a6cb on astra/ios-gallery-1221-n11, a single child of C24 8ff3fac6c1ddc790ecb0f642b446914ff648aeff. Main dd24f65, candidate bdb1572 and N6 9a0caf2 are ancestors. C24 is 171 ahead of main with zero missing. GalleryView.swift matched N6 before its scope transfer. No conflicts.

App/Gallery/GalleryView.swift tracks the tapped grid picture, viewport size and Dynamic Type. On changed layout the task resolves the picture ID in the latest rows, including a size change after the cover disappears. An unchanged same-picture return keeps the original offset. A different picture viewed takes precedence. Tracking, manual scrolling, changing tabs or disclosure, an introduction search and Gallery reselect all relinquish the grid target. No persistent fields were added.

The heading uses its original baseline arrangement only at sufficient width. Otherwise it grants each label the full width. The heading can use a deliberate word boundary with limited scaling if needed. Copy, count and heading semantics remain intact. PictureViewer.swift describes the position triangle as a marker for a future slider. It is presently read-only and unchanged.

## Checks

- Swift 6 extracted callbacks with a simulated scroll proxy passed 240 assertions across 60 orderings including normal Close, changed viewport, later reflow, duplicate geometry, manual scroll, search and reselect.
- Both files passed Swift syntax. UITests/GalleryReflowTests.swift passed iOS SDK type checking. The changed Gallery view and heading passed isolated iOS type checking with dependencies and a property wrapper stand-in. The local sandbox prevented the SDK macro host from expanding State and Observable. No full app compilation or native run by the author.
- Local Iowan Old Style Roman widths at 54, 60, 66 and 72 points gave roughly 247, 274, 301 and 329 points for Collection. These checks cannot verify actual SwiftUI text scaling, small caps, safe areas or lazy scrolling.

## Next review

Retest 9 and 10 on folded Duo, Large to AX5 with the viewer open. Verify the two headings are readable without broken words and take accessibility screenshots. Test unchanged Close, AX5 back to Large, both rotation directions, viewer navigation to a different picture, an explicit scroll followed by reflow and a Gallery retap followed by relaunch. Recheck the introduction search, Today's picture and existing N2 tests. The new UI tests use a rotation for live layout change and a separate AX5 launch. The precise system text change while the viewer is open still needs interactive verification.
