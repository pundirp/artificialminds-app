# QA-071 | Canon ranking across phone and tablet widths

This replaces i16 and i17. Apply only i19 to the original [site source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/AI-future-canon/ai-future-canon.html). QA-076 i18 is independent and may be applied in either order.

The original ranking panned horizontally with its disclosure. On wide tablets i17 restored the eight-column layout above 52rem and left extra labels visible beneath the score headings. The table divided years and labels across lines. The earlier width proxy skipped that range.

The new proposal uses labeled fields at every width. It preserves the disclosure, table, row and cell paths, exact text, original data order, table roles and header associations. Each field has one visible label copied from its heading via CSS on an empty, accessibility-hidden span appended after the original value. The original headings remain available for assistive navigation. There is no sticky header to intercept the reading line. Only title and author values can break within a word.

- Below 14rem, each field gets its own line and label.
- From 14rem, fields pair up with full-width title and author.
- From 32rem, labels sit alongside their values.
- From 54rem, the first four fields each span two tracks. Year, kind and both scores share a four-track line below them. Each value has at least 6.43rem at this boundary.

## Independent checks

Use a disposable site checkout at d8d6e2f080041d6ae30086bab1580f026b54899a and set PROPOSAL to the absolute folder path.

```sh
git show HEAD:AI-future-canon/ai-future-canon.html > "$TMPDIR/qa071-original.html"
git apply --check --whitespace=error "$PROPOSAL/QA-071.patch"
git apply --whitespace=error "$PROPOSAL/QA-071.patch"
python3 "$PROPOSAL/check-ranking.py" "$TMPDIR/qa071-original.html" AI-future-canon/ai-future-canon.html
swift "$PROPOSAL/measure-ranking.swift" AI-future-canon/ai-future-canon.html
```

The AppKit estimate covers all width ranges, including both sides of the previous 52rem boundary. It measures every heading, all non-title and non-author words, and numeric values. It cannot measure WebKit, assistive technology or reading position.

On iPad Pro 13-inch open Canon, Contents, Advice From the Elders, scroll down and expand See the full ranking as a table. Start in landscape left at Large. Test with the sidebar open and closed. Confirm the first book's 2019 and fiction are intact and the two 87% scores have one label each. Repeat with maximum text in portrait, rotate to landscape left with the sidebar closed, toggle the sidebar, then rotate back. Check the first, eleventh, twenty-first and last entries. Resize through 14, 32, 52 and 54rem as available. Test default and 135% reader sizes.

Repeat the original Pro Max horizontal pan attempt, scroll down and return to the disclosure. Check both Duo postures, SE and iPad mini. Verify VoiceOver row/column associations, long title and author wrapping, search and restoration at rows 10, 30, 50 and 68. Check traversal time with 70 labeled rows. Capture the exact preview SHA and screenshots before drawing conclusions.
