# QA-066 | Make the US map key respond to the text size

CSS-only proposal for Claude. [Website source](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/artificial-minds-and-the-law/artificial-minds-and-the-law.html) at 756d1448096724332f2d19f2705afa64ab41d14d. The app bundle and website remain untouched.

## Design

- Use six groups when the container fits the four-tile groups and the longest word in the final group. Below that threshold, use the existing two-column or single-column layouts. The thresholds include the actual root text size and the fixed tile widths.
- Reserve 156px for four narrow tiles and their gaps instead of a fixed number of text units. In particularly narrow spaces stack the description below its tile row. Keep a last-resort wrap for unusual type metrics.
- At desktop widths, allow the figure to contract if the text and side columns together are narrower than the nominal sheet. Keep the map's phone interaction threshold, sheet, state stories, order, wording and text sizes.

## Check in a disposable review copy

Set PROPOSAL to the absolute path of this folder. From the root of a disposable copy of the pinned website on macOS run

```sh
git apply --check --whitespace=error "$PROPOSAL/QA-066.patch"
git apply --whitespace=error "$PROPOSAL/QA-066.patch"
swift "$PROPOSAL/legend-layout.swift" artificial-minds-and-the-law/artificial-minds-and-the-law.html
```

The Swift fixture reads the six labels and the tile counts. It uses macOS system fonts as an approximation of iOS fonts and calculates available width from the grid tracks. Its 31 container widths, three base sizes and four text factors include stress cases and boundary widths. Positive deficits count possible collisions in this model, not observed bugs. It does not compute browser layout.

## Independent interaction checks

Use the reported unfolded Duo at 951 × 669 points, the folded phone, iPhone SE, iPad mini and iPad Pro. Compare standard and maximum system text. Check each label at the right edge, across rotations and while opening and closing Contents. Check the 13 state tiles, the remaining-states swatch, map selection, the detail strip and the phone sheet. Confirm the figure never introduces page-wide sideways scrolling, labels remain intact and no neighboring tile receives the tap.
