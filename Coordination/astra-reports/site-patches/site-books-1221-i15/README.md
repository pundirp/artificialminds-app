# QA-069 | Appendix A book table

Proposal for Claude. [Website source](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/lora-fine-tuning/same-camera-new-lens.html) at 756d1448096724332f2d19f2705afa64ab41d14d. No website, bundle or app code changes.

At table container widths through 28rem, each book and its entry description occupy separate full-width rows. The two counts follow side by side. Each value repeats its existing heading visually, including when the original header has scrolled away. Empty aria-hidden spans display the existing labels through CSS data attributes. The original column headers stay in the accessibility tree and the cells refer to them by ID. Explicit roles preserve table structure when CSS changes the layout. The wide layout remains a four-column table. The adjacent runs and answers tables are unchanged.

## Review

In a disposable copy of the pinned website source, set PROPOSAL to the absolute path of this folder. Run from the copy root on macOS.

```sh
page=lora-fine-tuning/same-camera-new-lens.html
cp "$page" original.html
git apply --check --whitespace=error "$PROPOSAL/QA-069.patch"
git apply --whitespace=error "$PROPOSAL/QA-069.patch"
python3 "$PROPOSAL/check-books.py" original.html "$page"
swift "$PROPOSAL/measure-books.swift" "$page"
```

The Python fixture checks text, scope, header references and unaffected page regions. The Swift fixture estimates text fit with AppKit. Neither test measures actual WebKit rendering or accessibility behavior.

On iPhone SE at 135% reader size and Large system text, open Appendix A, scroll through The three books and verify the counts and their labels remain grouped with each entry. Check portrait, landscape, folded and unfolded Duo and wide iPad. Test VoiceOver table navigation, search, selection and appendix collapse and reopening. Confirm there are no duplicate spoken labels or extra search results and verify the neighboring tables retain their existing behavior.
