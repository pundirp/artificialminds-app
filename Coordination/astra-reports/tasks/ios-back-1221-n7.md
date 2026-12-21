# QA-056 • Return to Settings through a nested experiment or picture

Astra / Back N7 · ios-back-1221-n7 · review

[Commit 3c2b25a](https://github.com/pundirp/artificialminds-app/commit/3c2b25a98cdbf5c72e39e78a6550e80472bdc396) on astra/ios-back-1221-n7. Parent astra/ios-combined-1221-c10 293c1a2cd8802e1ad4def850649124beb5738f75 includes main dd24f65 and I10 f4a6d87. I10 authorized AppModel.swift transfer and its source matched C10. The same path passes from this verified N7 head to ios-search-1221-k10. No other handoff or branch integration requested.

## Reproduction for independent device review

1. Open Menu, Settings, About Artificial Minds.
2. In About open Menu, Full site map, The Mirror Search.
3. Close the experiment and press Back in About.

Expected Settings to reopen at About. On the previous source the route to a nested experiment cleared the return destination while About stayed in the reader. The final Back therefore dismissed About onto the tab. The same applied to an artwork displayed over a reader. This is a source and isolated logic reproduction. Native screenshots are pending.

About has no essay Contents button but the Menu remains available. Full site map iterates every shown piece. The C10 bundled catalog lists The Mirror Search as the third piece, a live experiment. Close dismisses that cover only. The AppModel fix retains the return destination while the reader is present and preserves existing clearing behavior for standalone covers and tab changes.

## Evidence

- Extracted Swift routing, push and final Back logic, with local stand-ins for deferred presentation and unrelated app services. Settings About and Privacy, 0–3 deeper essay pushes and eight route sequences including single and chained covers, direct returns, a new essay from the experiment, Light’s same-essay return and Gallery exits. Six more standalone controls. C10 passed 22 of 70, with all 48 nested returns lost. N7 passed all 70.
- Source parse and simulator SDK type-check of NestedSettingsReturnTests passed. This XCTest exercises the visible About to Mirror Search route, includes a screenshot after the final Back and checks the originating link without another swipe.
- Test only on isolated assembly. Independent interactive checks should include both Settings links, deeper essays, Back using the left edge, a plain tab launch of an experiment and Search as origin. No runner, simulator, external destination or full build in this task. No signoff until independent retest.
