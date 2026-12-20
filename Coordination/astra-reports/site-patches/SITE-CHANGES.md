# Site patches for Claude

**Illustrations** · [Review the 318 changes and before/after pictures](illustrations/SITE-CHANGES.md). The 31 independent patches are in [illustrations/patches](illustrations/patches). The seven layout patches below pass an application check after the artwork changes. The two sets can be reviewed separately.

Review only. Site base [pundirp/artificialminds at b48584598d79593a4a684ac5905bf4ccfe0bc133](https://github.com/pundirp/artificialminds/commit/b48584598d79593a4a684ac5905bf4ccfe0bc133). Each diff applies independently at the site root. Check with `git apply --check path/to/file.patch`. Nothing has been published.

**Scope is inferred.** The build 9 owner findings cover 20 app items without identifying seven site faults. These seven candidates come from the reader sweeps in NOTES.md and the matching app code. Items 5 to 7 concern embedded pages. Retain the app workarounds until the bundled pages and older copies are tested. The separate round 24 navigation preview is outside this set.

**Visual evidence.** Download [Comparison.html](Comparison.html) for side-by-side browser examples. The SVG pairs below are illustrative reconstructions using isolated page elements, approximate dimensions and simulated reader bars. They require a browser with SVG foreignObject and CSS scope support. No patched-page screenshots or visual sign-off yet. The [shelf](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0023.jpg), [original dialog](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0024.jpg) and [later compact view](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0025.jpg) are existing app captures for context only.

**Checks.** The five page blobs matched the named site commit. All seven git diffs passed individual application checks and applied in sequence. The combined diff passed whitespace checks. Reader text and protected style and menu blocks stayed unchanged. No app source changes. Test in full pages before publishing.

## 1. [Chapter links](01-chapters.patch)

**Who Killed Aldous Finch? and The AI-Future Canon** · D2-01, Contract/reader.js headingBySlug

The index links to ten headings that lack IDs. The reader guesses from heading text. Added the seven Finch and three Canon IDs from Starter/app.json. Check each fragment directly, including the apostrophe in Verity’s heading.

![Chapter links, before and after illustration](pair-1.svg)

## 2. [Book titles](02-shelves.patch)

**The AI-Future Canon** · D2-02, Contract/reader.css

On narrow shelves, the rank and cover leave very little room for titles and scores. When the card content is at most 19rem wide, the title and scores move below the cover. Check 320 and 390 px at ordinary and enlarged text.

![Book titles, before and after illustration](pair-2.svg)

## 3. [Network links](03-networks.patch)

**Folding a Protein, Folding a Shirt** · D2-03, Contract/reader.css

An enlarged thumbnail and number squeeze the words. The phone layout now lets the text move below the picture when its 10rem allocation will not fit. Check the twelve links at 320 px with 135% text.

![Network links, before and after illustration](pair-3.svg)

## 4. [Answer buttons](04-choices.patch)

**Two Reports** · D2-12, SiteWebView.swift

At larger text sizes Machine can run outside its card. Allow the existing flex row to wrap. Check all ten pairs, then reveal the answers and reset.

![Answer buttons, before and after illustration](pair-4.svg)

## 5. [Clipping controls](05-clipping.patch)

**A Talking Machine of Your Own** · D2-06, Contract/reader.css

The fixed Close button can sit under an embedded reader toolbar. Both the control and the image area now account for the top inset, keeping the existing phone and desktop padding when it is zero.

![Clipping controls, before and after illustration](pair-5.svg)

## 6. [Book dialog](06-book-dialog.patch)

**The AI-Future Canon** · D-F08, N3-04 and NEW-canon, Contract/reader.css

A 90vh dialog can extend under reader controls. Account for both supplied insets and cap the scrollable dialog at the available height. Check Close and the last paragraph in portrait and landscape. This keeps the site’s dialog design.

![Book dialog, before and after illustration](pair-6.svg)

## 7. [Pinned network cards](07-side-card.patch)

**Folding a Protein, Folding a Shirt** · Reader sweep D3, Contract/reader.js fixSticky

A tall card can extend past the available space while pinned. Subtract both insets from its height limit and allow internal vertical scrolling. The reader still sets the sticky top position. Check the last fact at 1100 by 700 with enlarged text, and check the static layout below 670 px high.

![Pinned network cards, before and after illustration](pair-7.svg)

