# QA-076 | Keep Canon card dates in view

For Claude to review against [the Canon source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/AI-future-canon/ai-future-canon.html). This CSS-only proposal is independent of QA-071 i17. The two patches apply in either order. The earlier i16 table proposal is superseded.

On iPad mini in portrait with maximum system text, open Canon, Contents, The Next 50 and Nonfiction. Scroll to ranks 24 through 32. The year crosses the card border. In the last column it reaches the edge of the screen. At Large the lead saw two columns and complete dates.

The current row forces the rank, category and year onto one line. The existing grid selects a column count from viewport width alone. Larger letter sizes and spacing leave less room inside the same cards. The revision lets whole fields wrap without shrinking the numbers or changing their order. Only the category can break internally on a very narrow card. Grid tracks request 10rem where available, with a single full-width track below that. The existing one, two, three and five-column limits remain upper bounds. The grid can use fewer columns as type grows, including four at intermediate widths on a large display.

## Independent checks

Use a disposable checkout at d8d6e2f080041d6ae30086bab1580f026b54899a with PROPOSAL set to the absolute path of this folder.

```sh
git show HEAD:AI-future-canon/ai-future-canon.html > "$TMPDIR/qa076-before.html"
git apply --check --whitespace=error "$PROPOSAL/QA-076.patch"
git apply --whitespace=error "$PROPOSAL/QA-076.patch"
python3 "$PROPOSAL/check-cards.py" "$TMPDIR/qa076-before.html" AI-future-canon/ai-future-canon.html
swift "$PROPOSAL/measure-cards.swift" AI-future-canon/ai-future-canon.html
```

The Swift proxy requires macOS and AppKit. It tests individual fields and whole-field wrapping using the widest values in the data, full capitals as a conservative estimate for small caps, and integer viewport widths from 320 through 1400 points. It cannot check actual WebKit layout, font loading or reading restoration.

On the mini, confirm all dates sit within the card border at Large and maximum in both orientations. The expected years in rank order from 24 through 32 are 2016, 2018, 2023, 2021, 1984, 1950, 2019, 2023 and 2024. Repeat with Fiction and All 50. Inspect cover proportions, labels, percentage bars, long titles, neighboring cards and the last column. Tap a year to open details, close, rotate and check the filter, position and row count. Check on SE, Pro Max, both Duo postures and iPad Pro with and without a sidebar, including 135% reader size. Check VoiceOver order, the separate top shelves and the full ranking disclosure. Capture evidence on the exact tested build.
