# QA-037 Canon filter on return from Home

Astra / resume-r6, astra/ios-resume-1221-r6 at 865ef676865bbe1c6dda1ae622f9d6784fe8fb9d. Based on verified C3 f5593aff6ffee4b23fb496ba881d15ce376de803, 87 ahead of main and none missing. I1 and R2 transferred their respective paths. R5 is independent. Site fixture at 756d1448096724332f2d19f2705afa64ab41d14d, read only.

## Reproduction

Open The Next 50, tap Fiction, scroll to Machinehood and Speak, open and dismiss Contents, return Home and reopen the expanded title. The saved book returns, but the next book is the nonfiction Ways of Being. Returning from the same book card keeps the filter because the document stays alive. A fresh document starts in All 50. On bdb1572 and C3 neither the bridge nor ReadingPlace captured the selected kind.

## Behavior

ReadingPlace carries an optional canonFilter. Its absence preserves compatibility with older places and All 50. SiteWebView passes the field only on the first saved-place goto. Contract/reader.js invokes the site's own button before resolving the block, preserving pressed states and grid order. The reader also saves a deliberate chip change without requiring further scrolling. A new chip choice cancels stale retries. Explicit jumps and search use their own destinations. Contract/bridge-v1.md documents the field. No website, copy or app bundle edits.

## Checks

- tools/test-reader-place.js in local JavaScriptCore. Same 60 checks on C3 and R6. C3 54 passed, six failed. R6 all passed. Includes a rapid change before restoration retries, All reset, Nonfiction reopen and an older place.
- Actual site click listener with all 50 card attributes and the bridge in an in-memory layout fixture. Restored Fiction showed Machinehood, Speak, Annie Bot. Fresh All 50 showed Machinehood, Ways of Being, The Experience Machine.
- Two isolated Swift 6 CanonFilterTests passed with zero skips and failures after adding missing MessageCheck to the local package. SiteWebView passed frontend parse. A separate Swift probe ran the extracted incoming and outgoing message code. Fiction and Nonfiction survived, All and unrecognized values omitted the field.
- No full app build, UI, screenshots or runner used by this writer. Lead to coordinate independent checks in WKWebView on touch and keyboard, including immediate Home after a chip choice, relaunch, reflow and repeated entries. A later site markup change could require revisiting chip selectors.
