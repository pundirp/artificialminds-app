# QA-084 | Law map legend sheet

For Claude to review against [the Law source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/artificial-minds-and-the-law/artificial-minds-and-the-law.html). This proposal changes only the map script. It can be applied alone or together with [QA-066 i13](https://github.com/pundirp/artificialminds-app/tree/3efaf35a51a006c545eff4cfc47d4d23367d5391/Coordination/astra-reports/site-patches/site-lawkey-1221-i13).

The map comes before the legend on a phone. The page opens a bottom sheet, then raises the chosen tile above it. If this scroll takes the map offscreen, the previous observer closes the sheet even when the tile remains visible. Opening again with the map already out of view avoids the crossing. A direct map selection should still close when the map leaves the screen.

The proposal observes the selected legend tile for tile selections and the map for map selections. Closing or switching cancels pending repositioning and disconnects the previous observer. A callback already queued for the previous choice cannot dismiss the new one. Keyboard map activation clears any previous tile anchor. Text, state data, geometry and the reduced motion setting are unchanged.

## Independent checks

In an isolated site checkout at d8d6e2f080041d6ae30086bab1580f026b54899a, use the absolute folder path for PROPOSAL. Review before applying.

```sh
git show HEAD:artificial-minds-and-the-law/artificial-minds-and-the-law.html > "$TMPDIR/qa084-before.html"
git apply --check --whitespace=error "$PROPOSAL/QA-084.patch"
git apply --whitespace=error "$PROPOSAL/QA-084.patch"
node "$PROPOSAL/check-law.cjs" "$TMPDIR/qa084-before.html" artificial-minds-and-the-law/artificial-minds-and-the-law.html
```

The test executes the map interaction functions with mocked targets, events, clock and visibility. Model geometry is illustrative. A 621-unit viewport, 381-unit sheet and 44-unit tile place the selected center at 194 after the page's own repositioning calculation. The test does not reproduce WebKit animation, device layout, assistive focus, gesture timing or actual shape hit detection.

On SE portrait start at Large with 135% reader text. Open Law via Contents A, set maximum system text, then use Contents to open In the United States. Scroll down one screen. Tap CA near y466 of 621. Repeat near y394. Confirm California opens and remains readable on one tap. Check MO via both the map and legend near y567. Try every tile, scroll the sheet to the end, change selections rapidly, close before the delayed movement, press Escape and tap outside. Scroll the active tile out of view. Verify a direct map sheet still dismisses when the map leaves the viewport. Repeat with reduced motion and across rotation. Check VoiceOver, hardware keyboard, the large-screen inline state story and the QA-066 legend on Duo. Capture screenshots and record the exact preview revision.
