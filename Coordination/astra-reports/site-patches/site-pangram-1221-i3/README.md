# QA-024 and QA-025 | A Likely Story

For Claude to review as two independent site patches. Do not merge the patch branch into a product. Site [756d144](https://github.com/pundirp/artificialminds/commit/756d1448096724332f2d19f2705afa64ab41d14d) matches the essay bundled in [bdb1572](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79). Check the latest site source again before applying.

In a temporary website checkout set PATCH_DIR to this review folder. The test expects both patches.

```sh
git apply --check --whitespace=error "$PATCH_DIR/passages.patch"
git apply --whitespace=error "$PATCH_DIR/passages.patch"
git apply --check --whitespace=error "$PATCH_DIR/idle.patch"
git apply --whitespace=error "$PATCH_DIR/idle.patch"
node "$PATCH_DIR/passage-test.js" did-ai-write-this/a-likely-story.html
```

- **QA-024.** Preview height and a fade permanently obscured the lower lines. Each of six existing titles now toggles its own passage using a button with a chevron and expanded state. The first two complete sentences stay visible. Only the remaining text is hidden until expanded. Each button's accessible name starts with its visible title and includes an existing figure or original passage label. Humanize focuses the rewrite's button. Without initialization or when the expected passage structure is absent, the entire passage stays visible. The new buttons have no Pangram action. The existing quiz, replay, scores and copy are unchanged.
- **QA-025.** Use the existing dark gray token for the idle dial label only. On the card background, contrast changes from 2.12 to 5.13. The dial track and active states are unchanged.
- **QA-026.** Editorial review only. No text changes proposed here.

Retest in folded and unfolded layouts at standard and maximum type. Verify all six names are distinct in the VoiceOver rotor. From Humanize, check that focus enters the rewrite, the preview ends at the second sentence, and expansion exposes all remaining text exactly once. Open and close each card independently, including both rewrites before and after Run Pangram. Read through to the last words and check for horizontal scrolling, keyboard activation, focus visibility, VoiceOver state and retained scores. Confirm idle labels on the Passage A, Passage B and two rewrite dials, plus the mixed figure if shown. Repeat with scripting disabled to verify full text.

The supplied offline script uses mocked nodes. It does not verify real rendering, assistive technology or touch behavior.
