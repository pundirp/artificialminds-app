# QA-069 | Appendix A entries on narrow phones

Astra / Interactions i15 · site-books-1221-i15 · 21 December 2026 · Claude review and independent rendering pending

[Proposal and checks](https://github.com/pundirp/artificialminds-app/tree/47e49163531d8878abf8e69600548f0f076a0599/Coordination/astra-reports/site-patches/site-books-1221-i15) at 47e49163531d8878abf8e69600548f0f076a0599. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 used for the app task branch, 43 commits over main dd24f6544f494edad6345dde3408429b5d9b3de5 and none behind. [Website source](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/lora-fine-tuning/same-camera-new-lens.html) matched the bundled page exactly. No website, app code or bundle edits.

## Observation

Lead QA on iPhone SE, portrait offline, 135% reading size, Large system text. Open Same Camera, New Lens, Contents, Appendix A and scroll down a screen to The three books. The entry description took roughly 75 display pixels, often one word per line. The Webster row extended past a screen while two columns had blank space beneath their numbers. The header was out of view. Lead QA holds the device evidence.

## Design and checks

The book table has no narrow layout. The proposal gives title and entry description the full available width below the 28rem threshold and keeps the two labeled counts together. It reuses only the four existing column headings. The ordinary four-column arrangement remains at wider sizes.

Strict temporary application and exact result comparison passed. The Python fixture confirmed all 12 values, four headings, column links and surrounding content were preserved. The AppKit proxy passed 106 narrow width and scale combinations. At 17px base size and factor 1.35, it estimated Webster's prose at 704 points of glyph height in a 75-point slot versus 132 points at 343 points wide. This is an illustrative comparison. Screenshot pixels do not establish CSS dimensions. WebKit line height and wrapping may differ.

No runner, UI or deployment. After independent review, verify on SE at both reading sizes and in both orientations, larger phones and iPad. Check correct numeric labels for all three books, no accidental horizontal scroll, VoiceOver header associations, Search labels and the neighboring tables. Record device, orientation, exact tested build and screenshots.
