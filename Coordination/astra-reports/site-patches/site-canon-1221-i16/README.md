# QA-071 | Canon full ranking on phones

Proposal for Claude against [the Canon page](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/AI-future-canon/ai-future-canon.html). Only this page changes in the proposed patch. The app bundle, app code and website have not been edited.

The original disclosure was itself a horizontal scroll area. Below 761 CSS px the table required at least 34rem and all eight columns could slide together. At the right edge the title, rank and disclosure moved out of sight. Farther down the score headings had scrolled away too. Enlarging the text makes the horizontal distance greater.

The disclosure stays outside the scroll area. At 52rem or less of available width, each row becomes a group with its own labels. The title and author each have a full line. A two-column grid keeps the scores together, with labels alongside values from 32rem upward. At 12rem and below the row becomes a single column. Above 52rem the table retains its eight columns with a sticky header. The app reader can apply its native toolbar inset to the original zero top offset. Browsers without container queries retain a horizontally scrollable table inside a separate wrapper.

All 70 records remain in one table. Scope, IDs, headers and explicit table roles preserve relationships when the narrow layout uses grid. The repeated visual labels copy the original headings using CSS on empty spans hidden from assistive technology. No repeated labels enter the text nodes or search index. No new script. The original one-line table body makes the diff look large.

## Independent checks

In an isolated disposable site checkout at 756d1448096724332f2d19f2705afa64ab41d14d, use an absolute path for PROPOSAL. Review before applying.

```sh
git show HEAD:AI-future-canon/ai-future-canon.html > "$TMPDIR/qa071-original.html"
git apply --check --whitespace=error "$PROPOSAL/QA-071.patch"
git apply --whitespace=error "$PROPOSAL/QA-071.patch"
python3 "$PROPOSAL/check-ranking.py" "$TMPDIR/qa071-original.html" AI-future-canon/ai-future-canon.html
swift "$PROPOSAL/measure-ranking.swift"
```

The Swift check requires AppKit and estimates label and numeric widths only. Neither check certifies a rendered page.

Open Canon, Contents, Advice From the Elders and expand See the full ranking as a table. Compare the first, eleventh, twenty-first and last records against the source. Verify original labels and values, especially the adjacent percentages. Try to scroll horizontally from each score. Scroll down, return to the disclosure and collapse it. Repeat at Large and maximum system text with default and 135% reading size. Rotate with the table open, including a transition across 52rem. Confirm no stuck header, exposed card strip, excessive line height or obscured disclosure. Test the SE, Pro Max, both Duo postures, iPad mini and Pro with and without a sidebar in both orientations. Check VoiceOver row and column associations, rank, title and each score, search and saved-position restoration. A 70-row vertical layout is longer, so confirm traversal and return remain usable. Legacy browser fallback still needs sideways panning.
