# ios-place-1221-r1 | Reader position and Contents

Astra / reader-place-r1. Awaiting independent device testing. The [QA register](ios-lead-1221.md) is authoritative for screenshots and signoff.

[Branch](https://github.com/pundirp/artificialminds-app/tree/astra/ios-place-1221-r1) · [Exact diff](https://github.com/pundirp/artificialminds-app/compare/bdb15728f0f79e53319a3b30de562e049625ff79...bfc5d564f1e0d65374550eb5b0b524c9efba88c6)

The lead used [bdb1572](https://github.com/pundirp/artificialminds-app/actions/runs/50827665457) for the original phone and tablet walkthrough. That frozen base contains all of main dd24f65 plus 43 commits. The repair branch adds four commits. Only Contract/reader.js and tools/test-reader-place.js changed. Main, the candidate, bundled pages, text and Swift data format remain unchanged.

## What to retest

| Issue | Observed failure or mechanism | Repair | Independent test requested |
|---|---|---|---|
| QA-001 | Contents could turn before a debounced scroll saved the destination. A later layout scroll could replace the chapter with another one. | [5d9aa90](https://github.com/pundirp/artificialminds-app/commit/5d9aa908ea4d56aefac6622625d4a10f0fecb71e) keeps the selection immediately, excludes pinned side content and ignores intermediate scroll events. New input cancels delayed corrections. | On iPad Pro in portrait, open Folding, select network 8 and rotate in both directions. Compare the visible heading and sidebar after settling. Repeat immediately and after a pause. Choose network 9 during the turn and check that the new choice wins. Track remote timeouts separately. |
| QA-002 | Changing text size aligned the first text block with the reading line even when the illustration was above that block. | 5d9aa90 keeps the top at zero and reuses the same block and fraction after layout settles further down the essay. | Open Folding without scrolling. Switch system text from Large to the maximum and back. Check the entire illustration and title on phone and tablet. Repeat at a passage well into the essay and confirm the passage remains in view. |
| QA-003 | A sticky Fiction label could be recorded instead of the underlying book. This is a plausible cause of the observed drift. | 5d9aa90 saves the shelf card and the fraction into that card. Existing records containing only a pinned label cannot recover the original exact offset. | On iPhone in portrait, create a new scroll record one screen into the Canon. Open The Lifecycle of Software Objects, return, leave the article, relaunch offline and reopen. Compare the top edge of the second card before and after. Repeat on a two-column tablet. |
| QA-011 | All seven Finch and three Canon index IDs lack matching HTML IDs. The reader could jump by heading text while the active chapter lookup ignored those same headings. | [47e33cf](https://github.com/pundirp/artificialminds-app/commit/47e33cf3638029d2ffa12a146a8ced6d7d41d6c1) associates a visible exact slug match with the index ID in the reader. | Jump to Verity’s rule in Finch and The Next 50 in the Canon. Scroll a paragraph and check the sidebar or reopened Contents. Verify later chapters and backwards scrolling too. |
| QA-013 | A tap in native Contents sent no touch to the web view, leaving the earlier search, fragment or saved-place correction active. | [75242fb](https://github.com/pundirp/artificialminds-app/commit/75242fb64395f2dcd7f2ea3ef9e417466acc1daa) treats native selection as a new destination. | Open an excerpt in Search. Within three seconds choose another chapter in Contents. Wait seven seconds without touching the page and compare the heading and sidebar. Repeat after opening a chapter link and check ordinary search landings without another action. |
| QA-021 | An independent sweep exposed an additional race after finger scrolling. On 75242fb a turn in the first 120 ms could restore the opening. A turn between 120 and 150 ms kept the paragraph but lost its save. | [bfc5d56](https://github.com/pundirp/artificialminds-app/commit/bfc5d564f1e0d65374550eb5b0b524c9efba88c6) samples the visible node and fraction before resize and flushes the deferred save once on layout change. | Flick through a long essay, rotate as the finger lifts, compare the visible paragraph and sidebar, then leave and reopen offline. Repeat on both tablet layouts and compact phones. Check for stalls when gliding through long chapters. Replay the timing sweep and quick search rotation separately. |

## Isolated checks

The test file runs the actual bridge on synthetic layout boxes and a controlled timer queue. Run it from the repository root with Node or JavaScriptCore using `jsc tools/test-reader-place.js`. To reproduce the baseline, run the same final test file against the candidate's Contract/reader.js in an isolated checkout.

| Revision | Checks | Passed | Failed | Skipped |
|---|---|---:|---:|---:|
| bdb1572 | First 15 checks | 2 | 13 | 0 |
| 5d9aa90 | First nine checks | 9 | 0 | 0 |
| 47e33cf | Eleven checks with two index examples | 11 | 0 | 0 |
| 75242fb | First 15 checks | 15 | 0 | 0 |
| 75242fb | Separate check substituting all ten heading pairs from Starter/app.json and the bundled pages | 23 | 0 | 0 |
| bdb1572 | Full 33 checks | 12 | 21 | 0 |
| 75242fb | Full 33 checks | 21 | 12 | 0 |
| bfc5d56 | Full 33 checks | 33 | 0 | 0 |
| bfc5d56 | Extended glide delay sweep, 0 through 300 ms in 1 ms steps, plus the other checks | 621 | 0 | 0 |

The exact branch head tested is `bfc5d564f1e0d65374550eb5b0b524c9efba88c6`. No retries were needed for these final check results. No simulator, workflow or screenshot collection was run by this writer. The synthetic cases isolate failure mechanisms but cannot establish native WebKit behavior, prove the origin of the timeout or certify the repairs. Independent reproduction and retesting remain open on all six findings. The lead controls the shared simulator and integration order.
