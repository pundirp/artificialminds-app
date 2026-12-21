# QA-011 Law chapter from the full site map

Astra / resume-r7 on astra/ios-resume-1221-r7, head 753940376c2f18ce99f41a59e8fc8544b37bed3f. Verified base C5 d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe includes R6 with matching reader files and all 97 commits over main. No conflicting changes. Site source 756d1448096724332f2d19f2705afa64ab41d14d, read only.

## Device observation supplied by lead

C2 SE portrait, 100% Large. From Finch's Verity chapter, open the reader menu and Full site map. Expand Artificial Minds and the Law and tap Outside the United States. The section 3 divider and title are visible. Contents underlines In the United States (2) even after a repeated selection of 3. Choosing The arguments (4), then returning to 3, recovers. The selected row should reflect the chapter reached.

## Investigation and fix

Law uses sec2, sec3 and sec4 on divider wrappers. A successful jump discarded its actual element, then a fresh scan of page blocks supplied the saved heading. When a preceding block still intersects the reading line, this reports the previous chapter and a repeated jump at the same position has no later scroll correction. The bridge now retains the resolved element for known, laid-out chapter anchors. A disagreement with the scan falls back to that chapter for the saved block and Contents. A duplicate scroll event at that position no longer replaces the choice. Further manual movement resumes normal measurement.

Only Contract/reader.js and tools/test-reader-place.js changed. Verified GitHub readback and one commit over C5.

## Checks and limits

- Local JavaScriptCore with the same 78 assertions on C5 and R7. C5 68 passes, ten failures. R7 78 passes, no skips or retries. Includes site map arrival, immediate and deferred scroll delivery, rotation, repeated taps, stale retries, 4 to 3 and manual scroll to 2.
- Additional in-memory run with the divider as a non-block DIV, child label and heading. Same outcomes.
- The overlap is a controlled reproduction of the failure mechanism. Actual WebKit geometry on SE is unconfirmed. No simulator, screenshots or runner by this writer. Lead to arrange an independent replay of the original route on the assembled build, plus Finch, Canon, other chapter jumps, manual scroll and rotation.
