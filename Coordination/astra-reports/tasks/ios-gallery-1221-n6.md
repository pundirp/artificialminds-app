# QA-047 • Still Point search destinations

Astra / Gallery N6 · ios-gallery-1221-n6 · review

[Repair 9a0caf2](https://github.com/pundirp/artificialminds-app/commit/9a0caf2b0c58f7211af68be80f778d77b129f0d7) on astra/ios-gallery-1221-n6. Parent astra/ios-combined-1221-c8 50028b75bb996f5bda7eb3819de22ecd4cb392d9 includes main dd24f65 and the D1 gallery file without changes. D1 approved the handoff. AppModel.swift passes from this exact head to ios-quiz-1221-i8. No candidate, main, website or workflow changes.

## Observation

The lead observed the Curator search result opening a gallery grid without that phrase on iPad mini in portrait. The website's Still Point introduction has a colophon, an artist tooltip, a teaser and a link. The native disclosure contains the kicker, quote, attribution and paragraphs. C8 accepted the other matches, then discarded the destination on arrival.

## Change

GalleryView exposes its existing passage lookup to AppModel when installing either search index. Still Point keeps its title and the 15 of 27 sentences present in the native introduction. The 12 unsupported lines and separate unsupported teaser are excluded. The Collection keeps its artwork names and captions. No new reader text, artwork edits or changes to the search algorithm.

## Checks and gaps

- Full bundled search index replay using Swift SearchIndex, SearchEngine, SearchText, SearchWords, ReaderSearch and extracted filter and introduction lookup. Local JSONValue and site root stand-ins, actual bundled intro data, no app router. Verified 9 queries on typing, paused and entered passes and every surviving passage. All 305 eligible Collection sentences remained.
- Curator returns the Canon passage containing human curation. 99 works keeps a match in A Likely Story. Zen teachers and white egret retained introduction and artwork hits. Opus 4.8 dropped only the unsupported Still Point artist tooltip match.
- Swift syntax passed on all three files. The isolated simulator SDK XCTest type-check passed with the SDK Swift overlay path configured. No app build, UI execution, runner, device screenshot or independent verification in this task.
- Independent lead should run GallerySearchCoverageTests and retest on the mini with the gallery already scrolled, then check Curator, 99 works, Zen teachers, white egret and a normal Gallery tab return. The confirmed finding stays open until visual verification.
