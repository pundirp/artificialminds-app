# Search (AMCore)

The app's search gives the same answers as the website's search: `site-map/search.js` and `search-index.json` (format 2) as frozen on 10 December 2026, with the rules written out in the website's notes (`notes/f-search/NOTES.md`, "How matching and ranking work (exact, for the app)"). The Swift code is a port of search.js's `Engine`, rule for rule; strings are compared as JavaScript compares them (UTF-16 code units).

## Files

- `SearchIndex.swift`: reads search-index.json, format 2 (stems, card lines, anchors, sentence prefixes). Format 1 is refused.
- `SearchText.swift`: folding (rule 1), words (rule 2), the text link of a sentence (rule 11).
- `SearchEngine.swift`: the port: vocabulary, common words, spellings, endings, prefixes, typos and splits, the query, scoring, what shows, the order. `search(_:pass:)` is the one entry point.
- `SearchWords.swift`: `SearchStatus` (which case applies, as data) and `SearchWords` (every sentence search shows, the one place to change wording).

## The passes (rule 4)

`search(q, pass: .typing)` after each key, `.paused` after 400 ms without a key (or Clear, Escape, an address), `.entered` on Enter or the Search key. The typing pass never corrects the word being typed and never says a partial-match line; the later passes only add to what it showed.

## Proof

`swift test` (SearchParityTests):
- **446 of 446** queries of the website's queries.json pass the website test's own checks (tests/queries-node.js, every field: page and its place, chapter, correction, no correction, no match and its sentence, some, first line, not first, max, sameAs, quiet, lines, notes, count, duplicates, marked word). As in that test, a query is run as typed (typing rows) or as after Enter.
- The website's own answer for each of the 446 queries (`Tests/AMCoreTests/Fixtures/search-expected.json`, made by `Tests/tools/search-expected.mjs` from the frozen search.js): status kind, both status lines, count, every page in order, lines per page, whether each page is named, and for the first three lines of each page the text, the link and the marked places. **No query differs.**
- Fixtures: `search-index.json` and `queries.json` are byte-for-byte copies of the frozen files.

## What is left out, and why

- Where a link lands on the page: the app gets the same link (`SearchLine.fragment`, compared in the test), but where a browser or the reader scrolls to it is the browser's (it centres a text link; a drop cap or late-loading pictures move it).
- The website's drawing: cutting a long sentence around its first match (240 characters), a chapter's name drawn once above its lines, the status lines' constant height, when a screen reader hears them, the 60 ms and 400 ms timers. These are the view's; the data for them is here (`chapter`, `chapterFragment`, spans, `SearchWords.more`).
- The `.paused` pass is ported but not covered by queries.json (the website's test runs only typing and Enter).

## Faithful oddities, kept on purpose

- search.js remembers query words in a plain object, so the query word "constructor" is always skipped (it finds what the website finds: nothing). Kept for identical answers.
- Swift dictionary keys compare strings by canonical equivalence, JavaScript by code units. They differ only for text that is not normalised (such as Korean written in loose jamo); the index has none.
- Marked places (`MatchSpan`) are counted in Unicode scalars, as before, so the app's marking code is unchanged.

## Speed (this Linux VM: 2 vCPU Xeon at 2.3 GHz, release build)

- Reading the index: about 300 ms, once (the vocabulary, word lists and letter-pair table).
- 446 queries, each on a fresh engine: mean 0.6 ms, **slowest 21 to 25 ms ("the", and "the the the": every line holding a common word)**. Every typo query is faster than that, the first time too (the nearest word is then kept).
- Phone estimate: a recent iPhone core is about as fast as or faster than this VM's, so the slowest query should take some 15 to 40 ms on the oldest iPhone the app supports, inside the 50 ms budget. Debug builds are about 5 times slower (125 ms here). To be measured on a device.

## Working notes

- Toolchain: swift-6.4.3-RELEASE-ubuntu24.04 unpacked to /tmp/swift (`export PATH=/tmp/swift/usr/bin:$PATH`). Release timing: `swift test -c release -Xswiftc -enable-testing --filter SearchParityTests.testSpeed`.
- Regenerate the expected answers: `node AMCore/Tests/tools/search-expected.mjs <search.js> <search-index.json> <queries.json> AMCore/Tests/AMCoreTests/Fixtures/search-expected.json`.

## For the app engineer

The API changed: `SearchEngine` is now a class; `search(_:pass:)` takes a pass; `SearchResults` has `status`, `noteLine` and `countLine` (the no-match sentence moved from `countLine` to `noteLine`); `SearchGroup` adds `contextSpans`; `SearchLine` adds `isCard` and `chapterFragment` and drops `folded`. These changes outside this folder are needed (not made):

1. `App/Search/SearchView.swift`, replace the line
   `.onChange(of: model.searchQuery, initial: true) { _, q in results = model.search?.search(q) ?? .empty }`
   with
   ```swift
   .task(id: model.searchQuery) {
       let q = model.searchQuery
       results = model.search?.search(q, pass: .typing) ?? .empty
       try? await Task.sleep(for: .milliseconds(400))
       if !Task.isCancelled { results = model.search?.search(q, pass: .paused) ?? .empty }
   }
   .onSubmit(of: .search) { results = model.search?.search(model.searchQuery, pass: .entered) ?? .empty }
   ```
2. Same file, replace the block `if !model.searchQuery.isEmpty, model.searchQuery.count >= 2 { Text(results.countLine) ... }` with
   ```swift
   let status = model.search == nil && model.searchQuery.count >= 2 ? SearchStatus.loading : results.status
   ForEach([SearchWords.note(status), SearchWords.count(status)].filter { !$0.isEmpty }, id: \.self) { line in
       Text(line).font(.system(size: 15)).foregroundStyle(Theme.grey).accessibilityAddTraits(.updatesFrequently)
   }
   ```
3. Same file: `prompt: Text("Search Artificial Minds")` becomes `prompt: Text(SearchWords.placeholder)`. When a group has more than 7 lines, show the first 5 and a button `SearchWords.more(g.hits.count - 5)` that shows the rest (the view now cuts at 5 with no button).
4. `Starter/search-index.json` is still format 1, which the engine refuses, so search stays off until a format 2 index is downloaded. Bundle the frozen format 2 index (`tools/bundle.py` once the website publishes it). The live site serves format 1 until then.
5. `AMCore/Package.swift`: `.target(name: "AMCore", exclude: ["Search/README.md"])`, to silence SwiftPM's "unhandled file" warning for this README.
6. `tools/search-vectors.mjs` and its fixture are replaced by `AMCore/Tests/tools/search-expected.mjs`; the script can go. NOTES.md's "SEARCH RULES SEAM" paragraph is out of date (the seam is gone; the port is the rules).
