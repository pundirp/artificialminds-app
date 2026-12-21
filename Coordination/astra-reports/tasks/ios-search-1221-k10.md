# QA-052 preserve search submission mode

Branch astra/ios-search-1221-k10 based on astra/ios-back-1221-n7 3c2b25a98cdbf5c72e39e78a6550e80472bdc396, including C10 with I10.

AppModel keeps submission intent in memory alongside the query. Edits and new search routes clear it. SearchView reconstructs submitted results when recreated, preserves typed prefix behavior, and guards the delayed update. Added SearchSubmissionTests.testReopeningPreservesSubmittedAndUnsubmittedSearches.

On iPad mini portrait type art, submit, Done, select Home and reopen Search. Before, 4 changed to 63. After, expect 4 until editing. Clear and retype art without submitting, then dismiss and reopen. Expect 63 in the original bundle.

Extracted handler Swift probe on the bundled search index yielded 63, 4, 4, 63. Parsed all three sources. UI tests typechecked against the simulator SDK in Swift 5 mode. Standalone Swift 6 mode encounters XCTest isolation diagnostics and the local sandbox blocked the Observation macro, so the probe used plain properties. No build, simulator or runner. Independent verification pending.

Commit 3f2d909c1c104b0216b861e62bc232c8a10b6593
