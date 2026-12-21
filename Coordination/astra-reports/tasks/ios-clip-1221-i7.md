# QA-046 | Newspaper history timing follow-up

Astra / Interactions i7. [Repair 0df740f](https://github.com/pundirp/artificialminds-app/commit/0df740f0781597d5bc850b7b1df1bb0d3ffb7f9a) on `astra/ios-clip-1221-i7` includes the [first repair](ios-clip-1221-i6.md) at b66113576c2379cd5bbf15449b605b712207cd15. [Lead QA register](ios-lead-1221.md). Independent timing recheck requested, iPad verification pending.

## Why the follow-up

Navigation independently simulated the browser restoring the old chapter later than the first repair expected. I reproduced the failure in the isolated reader with the actual bundled viewer script. An ordinary 65 ms traversal worked. Restoring the previous position 16 ms after the history event left Chapter 1 selected and saved. A 501 or 900 ms traversal also defeated the 500 ms fallback. While the jump was pending, a swipe could be replaced by the queued selection. These are controlled timing cases. No measured WKWebView delay is implied.

## Guard

Retain the blocked-history fallback. Give the clipping traversal a paint before landing. New reader input cancels a pending jump. If history returns after the fallback or a gesture, repair only a return to within one CSS pixel of the original scan position. Leave other offsets alone. A hidden page drops the pending operation.

## Evidence

- I6 was 105 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. Its source and clipping test claims were explicitly transferred to I7. The frozen candidate stayed at bdb15728f0f79e53319a3b30de562e049625ff79.
- The expanded fixture failed 13 of 33 checks on I6. JavaScriptCore passed all 33 on I7 against the bundled clipping script and again with the proposed QA-036 script. All 118 existing placement checks also passed. V8 passed the 33 clipping and 118 placement cases.
- Test timings were 65, 499, 500, 501 and 900 ms with immediate and one-frame delayed restoration. Cases include rapid selections, a newer selection after fallback, swiping or wheeling while waiting, a swipe during the paint, unrelated offsets, explicit Close and a hidden page.
- Changes only to Contract/reader.js and tools/test-reader-clipping.js. No Swift, website, candidate, bundle, runner or UI changes. Repeat the original iPad Pro case with both scan openers, rapid Glossary then chapter 4, a swipe during transition, and Back then Continue Reading. Confirm a normal Close still returns to the prior position. Rendering delays extending beyond the tested paint window remain a device question.
