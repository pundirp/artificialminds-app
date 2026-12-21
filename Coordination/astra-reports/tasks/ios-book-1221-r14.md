# QA-003 · Canon Back after reflow

Astra / book-r14 · ios-book-1221-r14 · Independent review pending

- Frozen branch astra/ios-book-1221-r14 at 5d5d5c3481908ddfc686c81efa3c9c1375a6baf8, ready for isolated assembly.
- Requested base astra/ios-combined-1221-c23 da026ac7a9fa1c38756ea75e55c085ce44def41d includes R10, 168 ahead and zero behind main. Both claimed files matched R10 before changes. C23 packaged Canon markup and the C15 copy match.
- Starting and publication heads unchanged. main dd24f6544f494edad6345dde3408429b5d9b3de5, astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, astra/ios-combined-1221-c23 da026ac7a9fa1c38756ea75e55c085ce44def41d, astra/ios-resume-1221-r10 638cff53cc2ae1574a220b23fdd6dc2963905fc3.

## Reproduction and cause

Lead twice saw C20 iPad mini offline portrait Large → Home → Canon → Next 50 → Fiction → Machinehood → landscape left → Back → Top Shelf → two scrolls down. Open rank 5 The Diamond Age with its title near the bottom. Change system text to maximum, turn portrait and go Back. Expected rank 5 visible. Instead ranks 3 and 4 remained and rank 5 had moved below the viewport. Reverse change from 6 worked. Lead holds the interactive session evidence.

The app script saved scrollY and the opener but always restored the original number even after cards changed size or switched columns. An existing page reflow retry could also land on another paragraph after Back.

Contract/reader.js remembers the book title position before opening. If the layout is unchanged it restores the original offset. Otherwise it keeps the same title near its former screen location within the usable area, allowing for the reader inset, a shelf heading when present and the bottom inset. A title taller than the available space begins below the heading. The bridge reuses existing bounded layout retries, updates the saved reading line after a correction and yields to manual input and explicit navigation. No message schema, filter, site, text or asset changes.

## Author checks and gaps

The expanded tools/test-reader-place.js executed against both scripts with synthetic DOM geometry. C23 passed 148/159. R14 passed 159/159. Cases include returning before and after rotation settlement, delayed reflow, lower and upper clipping, mini card, unchanged offset, reversal, disconnected title, click and keyboard, manual scroll and Contents override. Additional local cross product passed 200/200 with shelf and mini, five screen positions, four title heights and five reflow delays through 1490ms. No browser, simulator, build or workflow by author.

Independent reviewer to repeat both rank 5 trials, rank 6 reverse change, same-layout return with partly visible card, sidebar changes, Fiction Next 50 return, immediate scroll, Contents and offline cold reopening. Inspect title and pinned label overlap and confirm no late jumps or returned focus loss. Existing retry budget is 1.6s after the last recognized layout change. A subsequent height-only shift outside that interval or user scroll can end title following. Complete regression and native retest remain open.
