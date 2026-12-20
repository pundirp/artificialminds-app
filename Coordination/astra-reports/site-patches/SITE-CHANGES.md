# Site patches for Claude

**Illustrations** · [Review the 318 changes and before/after pictures](illustrations/SITE-CHANGES.md). The 31 independent patches are in [illustrations/patches](illustrations/patches). The two revised CSS patches do not overlap the illustration edits. The two sets can be reviewed separately.

Review only. Site base [pundirp/artificialminds at b48584598d79593a4a684ac5905bf4ccfe0bc133](https://github.com/pundirp/artificialminds/commit/b48584598d79593a4a684ac5905bf4ccfe0bc133). Each diff applies independently at the site root. Check with `git apply --check path/to/file.patch`. Nothing has been published.

**Scope is inferred.** The build 9 owner findings cover 20 app items without identifying seven site faults. These seven candidates come from the reader sweeps in NOTES.md and the matching app code. Items 5 to 7 concern embedded pages. Retain the app workarounds until the bundled pages and older copies are tested. The separate round 24 navigation preview is outside this set.

**Visual review.** [WebKit capture run 50631866322](https://github.com/pundirp/artificialminds-app/actions/runs/50631866322) on the self-hosted Mac. These are snapshots of full pages in an offline macOS WKWebView. The bundled HTML matched the five site blobs before patching. The right side includes the seven patches together. The test selects the pages’ reduced-motion styles to avoid capturing a transition. Gray bars simulate 64 px above and 34 px below the reader. They are test overlays. These are not iOS device captures. The optional [offline comparison](Comparison.html) shows simplified examples.

**20 December recheck.** All seven archived patches apply individually and together with whitespace errors rejected. [Site 3a3cee6](https://github.com/pundirp/artificialminds/commit/3a3cee61f3b16c86604e4a91d391ee0ea5a92e88) changed only statistics since the base. The five target files are unchanged. No site writes.

**Checks.** The five page blobs matched the named site commit. All seven git diffs passed individual application checks and applied in sequence. The combined diff passed whitespace checks. Reader text and protected style and menu blocks stayed unchanged. No app source changes. Test in full pages before publishing.

## 1. [Chapter links](01-chapters.patch)

**Who Killed Aldous Finch? and The AI-Future Canon** · D2-01, Contract/reader.js headingBySlug

The index links to ten headings that lack IDs. The reader guesses from heading text. Added the seven Finch and three Canon IDs from Starter/app.json. Check each fragment directly, including the apostrophe in Verity’s heading.

All ten IDs occur exactly once. The test looked for the named heading and scrolled to it if present. The original pages stayed at the opening. The patched pages reached the cast and the second list of books.

| Before | After |
| --- | --- |
| ![Original page](screens/1-original.jpg) | ![Patched page](screens/1-patched.jpg) |

The Next 50 in the Canon

| Before | After |
| --- | --- |
| ![Original page](screens/10-original.jpg) | ![Patched page](screens/10-patched.jpg) |

## 2. [Book titles](02-shelves.patch)

**The AI-Future Canon** · D2-02, Contract/reader.css

On narrow shelves, the rank and cover leave very little room for titles and scores. When the card content is at most 17rem wide, the title and scores move below the cover. Check 320 and 390 px at ordinary and enlarged text.

At 320 px with 135% text, Exhalation ran down the card a letter at a time. It now fits below the cover with both scores. Document width fell from 347 px to 320 px. At 390 px with ordinary text the title stays beside the cover.

| Before | After |
| --- | --- |
| ![Original page](screens/2-original.jpg) | ![Patched page](screens/2-patched.jpg) |

Normal text at 390 px

| Before | After |
| --- | --- |
| ![Original page](screens/9-original.jpg) | ![Patched page](screens/9-patched.jpg) |

## 3. [Network links](03-networks.patch)

**Folding a Protein, Folding a Shirt** · D2-03, Contract/reader.css

An enlarged thumbnail and number squeeze the words. The phone layout now lets the text move below the picture when its 10rem allocation will not fit. Check the twelve links at 320 px with 135% text.

At 320 px with 135% text, the first title ran off the right edge. Both visible titles now wrap within their cards.

| Before | After |
| --- | --- |
| ![Original page](screens/3-original.jpg) | ![Patched page](screens/3-patched.jpg) |

## 4. [Answer buttons](04-choices.patch)

**Two Reports** · D2-12, SiteWebView.swift

At larger text sizes Machine can run outside its card. Allow the existing flex row to wrap. Check all ten pairs, then reveal the answers and reset.

At 320 px with 135% text, Machine ran into the card border. At 280 px it extended off screen. The stacked choices keep the document at 280 px instead of 294 px.

| Before | After |
| --- | --- |
| ![Original page](screens/4-original.jpg) | ![Patched page](screens/4-patched.jpg) |

At 280 px

| Before | After |
| --- | --- |
| ![Original page](screens/8-original.jpg) | ![Patched page](screens/8-patched.jpg) |

## 5. [Clipping controls](05-clipping.patch)

**A Talking Machine of Your Own** · D2-06, Contract/reader.css

The fixed Close button can sit under an embedded reader toolbar. The button clears the top bar and the clipping viewport reserves room for both bars. With zero insets the original padding remains.

At 375 px the Close button moved from 13 px to 77 px from the top. It clears the simulated top bar and the image viewport ends above the lower bar.

| Before | After |
| --- | --- |
| ![Original page](screens/5-original.jpg) | ![Patched page](screens/5-patched.jpg) |

## 6. [Book dialog](06-book-dialog.patch)

**The AI-Future Canon** · D-F08, N3-04 and NEW-canon, Contract/reader.css

A 90vh dialog can extend under reader controls. Account for both supplied insets and cap the scrollable dialog at the available height. Check Close and the last paragraph in portrait and landscape. This keeps the site’s dialog design.

At 375 px the X moved from 43 px to 97 px from the top. The full button is visible. The book details still require scrolling.

| Before | After |
| --- | --- |
| ![Original page](screens/6-original.jpg) | ![Patched page](screens/6-patched.jpg) |

## 7. [Pinned network cards](07-side-card.patch)

**Folding a Protein, Folding a Shirt** · Reader sweep D3, Contract/reader.js fixSticky

A tall card can extend past the available space while pinned. Subtract both insets from its height limit and allow internal vertical scrolling. The reader still sets the sticky top position. Check the last fact at 1100 by 700 with enlarged text, and check the static layout below 670 px high.

At 1100 by 700 with 135% text, the test tried to scroll the first side card to its end. Only the patched card reaches the final Google, 2017 line while the essay stays in place. The test supplies the same sticky offset in both views.

| Before | After |
| --- | --- |
| ![Original page](screens/7-original.jpg) | ![Patched page](screens/7-patched.jpg) |

