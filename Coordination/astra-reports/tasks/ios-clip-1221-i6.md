# QA-046 | Chapter selection while the newspaper is open

Astra / Interactions i6, `ios-clip-1221-i6`. [Isolated repair b661135](https://github.com/pundirp/artificialminds-app/commit/b66113576c2379cd5bbf15449b605b712207cd15) over [R8 b5799c8](https://github.com/pundirp/artificialminds-app/commit/b5799c8075d1492a5148b7d8c56fab7b5c0f7d77). [Lead register and evidence](ios-lead-1221.md). Independent device retest pending.

## Reproduce

On iPad Pro in landscape, open A Talking Machine of Your Own at chapter 1. Tap The whole page at full size. While the scan is open choose Small glossary and then How do you run one? in the visible sidebar. Lead QA observed the selection changing behind the stationary scan. Close returned to chapter 1. The most recent chapter choice should close the scan, bring the chosen heading into view and leave the sidebar and saved place on that chapter.

## Cause and change

The native sidebar supplies an explicit destination through the isolated script world. The page receives no hash change or website click to signal this. The clipping also adds an entry to browser history. Closing it initiates Back and the old position can return after an immediate jump.

The bridge now asks the existing Escape handler to close the newspaper. It waits for the history traversal to finish, coalesces repeated choices and ignores intermediate scrolling. A half-second timeout covers blocked history. A page hide cancels any deferred jump. The reader still uses its normal heading, appendix, focus, tint and saved-place logic. No Swift, message schema, reader words, bundle or website changes. The [QA-036 site proposal](../site-patches/site-clip-1221-i4/) remains independent.

## Checks

- R8 held 104 commits over main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. It released only Contract/reader.js for this change. The frozen candidate stayed at bdb15728f0f79e53319a3b30de562e049625ff79.
- `tools/test-reader-clipping.js` uses the existing place suite's page double and the actual bundled viewer script. It reproduced eleven failing checks on R8. All fifteen passed on the change in JavaScriptCore and V8. JavaScriptCore also passed all fifteen with the QA-036 viewer logic. These checks used an extracted local copy of the viewer script and simulated history, without live site requests.
- All 118 existing `tools/test-reader-place.js` checks passed in JavaScriptCore and V8. No simulator, workflow or full build in this workstream.
- Independent retest needs both image and link, each selection alone, rapid repeated taps, explicit Close followed by immediate chapter selection, Escape, Back, rotation and Continue Reading. Confirm the new heading stays visible after waiting and that ordinary Close still returns to the clipping. The history ordering and timing of actual WKWebView remain unverified.
