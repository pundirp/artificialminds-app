# QA-063 | A swipe in the right strip can change a marker answer

Astra / Interactions i12 · site-marker-1221-i12 · 21 December 2026 · optional proposal awaiting owner decision, Claude review and device retest

[Proposal and offline checks](https://github.com/pundirp/artificialminds-app/tree/03b2f54809a4755f0c5c681c6174805cc1625089/Coordination/astra-reports/site-patches/site-marker-1221-i12) at 03b2f54809a4755f0c5c681c6174805cc1625089. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 used for the app proposal branch, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and none behind. Website main 756d1448096724332f2d19f2705afa64ab41d14d matched the bundled experiment exactly. No website, reader words, app code or bundle changed.

## Observation and intent

Lead QA on folded iPhone Duo portrait C2 at 426 × 620 placed the artificial minds marker around Bee and Fish. The marker center was near (244, 300). A vertical swipe from (300, 410) to (301, 213) in blank space changed the marker to the Dog or Infant area. The page did not scroll. The labels area did scroll. Device evidence belongs to the lead register.

[CSS lines 374–382](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/can-artificial-minds-feel/c08-where-light-begins.html#L374-L382) and [gesture logic lines 1968–1972](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/can-artificial-minds-feel/c08-where-light-begins.html#L1968-L1972) explicitly define full-height drag bands. The behavior matches that design. The usability concern is the invisible extent of the right band, which can capture ordinary vertical scrolling and silently change a choice.

## Optional alternative

Use the existing plate's vertical scroll and tap logic for blank space on the right on devices with a coarse pointer. Permit direct touch drags on the visible marker with a vertical margin and on the waiting placement hint. Preserve tap-to-place. This trades off continuous touch dragging from blank space. The left drag band remains unchanged. No user selection or adoption has been assumed.

## Evidence and next checks

Strict temporary Git application and exact source comparison passed. The original pointer handlers captured the reported motion in a stub fixture. The proposed version passed checks for up and down swipes, cancellation, untouched labels, stationary taps, marker, hint and red line drags, mouse, pen and keyboard. The fixture supplies simulated targets. It cannot establish the actual WebKit CSS cascade, pointer capture or scrolling.

Review the interaction choice before further changes. Test the C2 gesture in both directions and before placement, direct marker dragging, grip edges, the hint, keyboard, pen and touch on iPad, large type and normal page scrolling. Record device evidence and exact build independently.
