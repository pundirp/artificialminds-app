# QA-071 | Canon full ranking on phones

Replaces site-canon-1221-i16 after navigation review. Apply only this proposal to the original source. Do not stack it on i16.

Proposal for Claude against [the Canon page](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/AI-future-canon/ai-future-canon.html). Only this page changes in the proposed patch. The app bundle, app code and website have not been edited.

The original disclosure was itself a horizontal scroll area. Below 761 CSS px the table required at least 34rem and all eight columns could slide together. At the right edge the title, rank and disclosure moved out of sight. Farther down the score headings had scrolled away too. Enlarging the text makes the horizontal distance greater.

The original disclosure contains the table directly and provides its container width. No extra parent is inserted. At 52rem or less of available width, each row becomes a group with its own labels. The title and author each have a full line. A two-column grid keeps the scores together, with labels alongside values from 32rem upward. At 12rem and below the row becomes a single column. Above 52rem the table keeps all eight columns. The two score labels repeat beneath the percentages. The column headings scroll normally. A pinned heading risks intercepting the app’s reading line and losing the current row during restoration. Browsers without container queries use the table itself as the overflow area.

All 70 records remain in one table. Scope, IDs, headers and explicit table roles preserve relationships when the narrow layout uses grid. The repeated visual labels copy the original headings using CSS on empty spans appended after the original text and hidden from assistive technology. No repeated labels enter the text nodes or search index. No new script. The original one-line table body makes the diff look large.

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

Open Canon, Contents, Advice From the Elders and expand See the full ranking as a table. Compare the first, eleventh, twenty-first and last records against the source. Verify original labels and values, especially the adjacent percentages. Try to scroll horizontally from each score. Scroll down, return to the disclosure and collapse it. Repeat at Large and maximum system text with default and 135% reading size. Rotate with the table open, including a transition across 52rem. Confirm no stuck header, exposed card strip, excessive line height or obscured disclosure. Test the SE, Pro Max, both Duo postures, iPad mini and Pro with and without a sidebar in both orientations. Check VoiceOver row and column associations, rank, title and each score, search and saved-position restoration. In particular, capture separate positions at rows 10, 30, 50 and 68. Check restoration after width changes, a relaunch and a transition from legacy saved paths. A 70-row vertical layout is longer, so confirm traversal and return remain usable. Legacy browser fallback still needs sideways panning.
