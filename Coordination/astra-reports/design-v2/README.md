# Artificial Minds | Reader design review 02

Open Artificial-Minds-Reader.html in a browser with JavaScript enabled. Final design is the connected walkthrough. Each study in the index compares two options. Each named HTML file opens at the corresponding comparison. The iPad width option is for a wide desktop browser. There are no outside requests.

These studies supersede the previous design folder only. No app changes, release approval or new words are authorized. Drawings and sample text are bundled excerpts. The galleries, article endings, search results and book shelf demonstrate a subset. Navigation to a chapter shows a heading preview. Sharing and download actions are illustrative.

## What changed after independent review

The first designer kept the primary tabs and a single white bar in the reader. The independent designer proposed a full catalogue with no tabs, a second reader strip and direct access to text size. The third designer asked how readers would find Search and Settings, how article numbers align with project groups, and whether a second row earned its height.

The decision is one persistent 48 pt white bar, plus Home, Latest, Gallery and Experiments tabs only on root screens. Use 20 pt Iowan Old Style and 20 pt ink icons at default scale. Preserve at least 44 pt targets. On root screens show Search, Share and Menu. In the reader add Back, swap Search for Contents when there are three or more body chapters and keep Share and Menu fixed. Search is the first field in the open menu. Restore the exact view on Close. Keep a non-colour current indicator and VoiceOver state.

Home has ten unnumbered projects. Every illustrated band expands. The drawing and title open the essay. Projects 2 and 6 have an independent companion link. The proposed menu uses display numbers 1 through 12, in source order 1, 2a, 2b, 3, 4, 5, 6a, 6b, 7, 8, 9, 10. Keep the original stable addresses and identifiers. Use one column at accessibility sizes. Confirm whether the website adopts the same display order before release.

At 390 pt the live consciousness essay used 16 pt gutters, 36/39 pt heading, 19/29.5 pt introduction and 17/27.5 pt body. Respect each essay’s art direction. Type choices live in Settings with a live preview. Preserve the paragraph under changes. Use visible effective steps 100, 110, 120 and 135 percent, combining duplicates at large Dynamic Type.

## Decisions and sequence

1. Reader A, Menu A, Home A. Prototype on a separate review branch. If accepted, omit scroll-based bar hiding from the earlier candidate patch. The two behaviors conflict. Preserve accessibility, back gesture, safe areas and navigation state. Test first at 320 and 390 pt, wide iPad, landscape and largest text.
2. Cards A, Search B, Contents A, Text A, Settings A. Match titles and chapters before excerpts. Remember query, expanded groups and offsets. Explicit links take priority over saved places. Every one of the eleven bundled essays qualifies for Contents. Exclude utility pages, the five experiments and Still Point. Appendix B should auto-expand on a citation. Next B uses curated illustrated pairs. Share B keeps Copy link and five destinations under a disclosure, with native sharing in the bar.
3. Gallery A with the full offline introduction behind its own row. Canon B with compact cover and Back restoring the shelf and rank. Verify offline, rotation, hardware keys, software typing, assistive technology and dark appearance on both devices. Record real screenshots separately.

## Evidence

Read live Home, site map, consciousness essay, Still Point and Canon. Examined the live expanded project, article, menu and site map at 390 px in the browser. The two owner screenshots supplied the future masthead and tile direction. The offline prototype uses the repository assets at 28d2abf. JavaScriptCore exercised the 26 comparison states and navigation logic with test doubles. The environment refused the local preview server and the browser disallowed local file navigation. Rendered prototype, iOS layout and real interactions remain unverified.
