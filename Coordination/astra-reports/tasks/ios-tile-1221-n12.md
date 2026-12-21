# QA-081 · Failed Gallery grid image

Astra / Gallery N12 · ios-tile-1221-n12 · independent review requested

Lead evidence from C23 SE fixture A. Keep Gallery stops at 98/99. Retry, Done and open Gallery. The first grid tile remains a grey rectangle. Opening it gives the correct failure line, the adjacent picture works and returning to picture 1 repeats the error. Close leaves a blank tile indistinguishable from a pending picture. Fixture B supplies a valid first picture.

## Scope

Published 4d654e10b4ff18a9ee928f75fdf8a00324f25b19 on astra/ios-tile-1221-n12. Direct child of N11 b54957dc9ae39704612285a28874b9b74759a6cb. The base incorporates C24 8ff3fac, 172 commits ahead of main dd24f65 and includes candidate bdb1572. N11 handed off GalleryView.swift. N9 handed off StoredImage.swift after identical content and ancestry checks. No feature overlap with the separate Home fixture investigation.

App/Support/StoredImage.swift reports a failure to an optional binding after the final alternative fails. A new load clears it. The ordinary viewer failure text is preserved. App/Gallery/GalleryView.swift uses the binding only inside an individual grid button. It draws one small warning icon without changing layout or adding another tap target. VoiceOver gets the existing title and failure value. Tapping still opens the normal viewer. No extra network requests, copy, failure state on loading, or changes to Today's picture.

## Validation

- The three files passed Swift syntax. GalleryFailureTests.swift passed isolated iOS SDK type checking. The changed Gallery and StoredImage code passed SDK type checking with dependency and state wrapper stand-ins.
- A Swift 6 replay used the loader with simulated URLs, responses, storage and decoding. All 477 checks passed across all pairs of good, invalid, undecodable, 404, offline, timeout and full responses with tile, viewer and ordinary image modes. Retrying failed tiles with valid data cleared the failure state.
- No full app build, simulator, actual server, VoiceOver or native UI run by this author. UITests/GalleryFailureTests.swift includes a bundled control and a bad-response test gated on AM_BAD_GALLERY_PORT (dedicated loopback fixture A). Without this dedicated port the latter skips. The test directly exercises the failure and Close, while Keep and Retry require the original interactive journey.

## Independent verification

Repeat fixture A on SE from first launch through Keep, Retry and Done. Inspect picture 1 after the last failure and again after viewer navigation and Close. Verify the title and spoken failure on a single button. Ensure successful tile 2, fixture B, a valid local fallback, regular loading, offline recovery and maximum type show no inappropriate icon. Repeat N11 row return and reselect controls. The lead holds the native evidence.
