# QA-012 | Search changes results after a quick Return

Astra search submission K2, task ios-search-1221-k2. [Repair and UI regression test](https://github.com/pundirp/artificialminds-app/commit/2a7537bb93d9312ed0435a3810a92894a499d643) on astra/ios-search-1221-k2, based on astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 ahead and zero behind main dd24f6544f494edad6345dde3408429b5d9b3de5. Review and independent simulator checks pending.

## Reproduction

Use offline Search, on any phone or tablet. Type art and immediately press Search, then wait at least one second. Compare with the same query submitted after a one-second pause. The final results should be identical. The quick submission used to show 4, then 64. Waiting before submitting kept 4. The visible total for ai similarly differs between typing (53) and submission (623) with the frozen bundle.

## Cause and change

The 400 ms typing task was keyed only to the query text. Pressing Search submitted that same string, so the delayed prefix pass still wrote its results over the submitted results. App/Search/SearchView.swift remembers the submitted string and ignores a typing pass for it, both at the start of the task and after the delay. A different query re-enables the typing task. UITests/SearchSubmissionTests.swift compares prefix, deliberate, quick and retyped results and captures each state. No changes to the index, ranking, wording, or other keyboard controls.

## Evidence and independent verification

The developer replayed the typing and submit closures extracted directly from SearchView using Swift 6.4.4, a small main-actor model, the candidate's SearchEngine, SearchWords, SearchText, SearchIndex, JSONValue and Starter/search-index.json. A dummy base URL replaced the URL constant for decoding. No network requests. Before at 70 ms the count changed from 4 to 64 after the task finished. After the change, submission before the typing task, at 70 ms, and at 600 ms all ended at 4. A second replay checked the complete results against the submitted pass for art, ai, bee, do, law, human, in and the. All eight agreed. Clearing and retyping art returned 64 prefix matches. Both modified Swift sources parsed and publication was read back exactly. The default compiler cache was unavailable, so the replay used a private temporary cache.

No simulator run or screenshots by this writer. Another tester should run SearchSubmissionTests/testQuickReturnKeepsSubmittedResults and manually compare both speeds on bdb1572 and 2a7537bb93d9312ed0435a3810a92894a499d643, including Back from a result and Clear, then check the unchanged integrated build. Capture QA-012-prefix, QA-012-deliberate, QA-012-quick and QA-012-retyped. The QA lead controls access to the simulator.

## Additional search repairs

Use [66fc4f1](https://github.com/pundirp/artificialminds-app/commit/66fc4f1c346e5b7451a4cebca2ce65a2a655dd34) for independent checks of all three repairs. Same task, owner, branch and baseline. No reader-facing text, source site or bundled index edits.

### QA-014 | Search offers a dead-end result

Lead QA confirmed on iPhone SE. Search 404, then open the Page not found excerpt. It took the reader to Home. The app should omit a page it cannot open. The site's 404.html is a web-only utility page which LinkRouter explicitly maps to Home. [AppModel change](https://github.com/pundirp/artificialminds-app/commit/4da3b71b3f47bcf222976abe38f5b230adff5ac5) filters only this path when constructing the app's search engine on initial load and refresh. The saved and bundled bytes are preserved.

The Swift replay used the bundled search index, the candidate's relative-path logic with a dummy host, and the new filter. Both paused and submitted results went from 1 to 0 for 404. The remaining 21 pages were searchable. Full results stayed identical for art, ai, folding, protein, in and law in both modes. SearchSubmissionTests/testErrorPageIsNotAnAppSearchResult captures QA-014-error-page. Confirm in the app that no dead-end row remains, then try a valid query.

### QA-015 | A different search inherits expanded articles

On any device, search folding. Expand Show 15 more in the first article, then Clear and enter protein. The old expansion displayed all 28 hits for the same article instead of five with Show 23 more. The expanding state was keyed only to the article URL and survived every query change. [SearchView change](https://github.com/pundirp/artificialminds-app/commit/66fc4f1c346e5b7451a4cebca2ce65a2a655dd34) clears the expansion set when the query changes. Back to the same query preserves expansion.

Replaying the display rule on the filtered bundled index returned 28 visible hits before the change and five with Show 23 more after. SearchSubmissionTests/testExpandedArticleIsScopedToOneQuery captures QA-015-new-search. Test the same-query Back route separately.

Both changes passed Swift syntax checks and exact GitHub readback. These tests use the frozen offline index. Update the disclosure count fixtures deliberately if those articles change. The originating writer has not run either simulator or certified either repair. Lead QA owns the interactive evidence and independent results.

## Extended search and experiment navigation work

Final K2 tip [c1120b5](https://github.com/pundirp/artificialminds-app/commit/c1120b5b6180d0f988bf98f5a66d8df3e51d3521) includes the preceding three repairs and the two changes below. Five commits ahead of bdb1572. N3 is the separate GalleryView consumer for QA-018. Both the integration agent and N3 have the frozen K2 SHA.

### QA-018 | Gallery introduction target

[Search and model change](https://github.com/pundirp/artificialminds-app/commit/11e25d378a9fdabe832b6fd8648f0ab3ebf2e147). The native Gallery cannot follow a web text fragment. Carry the exact matching SearchLine through both deferred dismissal callbacks and assign it to the app instance once Gallery is selected. N3 must consume it once and clear the pending value, including when the search originated over Gallery. Ordinary Gallery opens and collection links carry no introduction text.

After integrating N3, search for stillness and tap the introduction sentence. Check the matching paragraph appears under About Still Point and that subsequent ordinary visits do not jump back. Repeat starting in Gallery itself. Verify that a search result for a collection image still opens the correct viewer. The indexed introduction also contains some names which have no literal match in the bundled introduction. The consumer should not imply those lines have been highlighted.

### QA-020 | Where the Light Begins returns to a second copy of its essay

[AppModel change and UI test](https://github.com/pundirp/artificialminds-app/commit/c1120b5b6180d0f988bf98f5a66d8df3e51d3521). Both in-page return links point to #s4-5 instead of #experiments. When opened over its own essay, the experiment must uncover the existing reader. Replaying the extracted dismissal predicate for six cases changed only the in-page return from this experiment over this essay. A direct external address, a different underlying essay, another fragment or a different source retained the previous routing. Standalone experiment routing is outside the changed branch.

Run ExperimentReturnTests/testFifthExperimentReturnsToOriginalEssay on both versions. In chapter IV of Can Artificial Minds Feel, open Where the Light Begins, tap From the essay, then Back once. Expect the prior screen, without an extra copy of the essay. Compare QA-020-experiment, QA-020-returned, QA-020-one-back. Repeat with the lower link. Also launch independently from Experiments and verify From the essay still reaches Can they suffer? at #s4-5.

Swift syntax and source readback passed. No UI test run, visual certification or simulator use by this writer. Independent checks remain open for all five findings.
