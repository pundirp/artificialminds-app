# QA-007 | Reading menu SE assertion investigation

Task ios-menu-1221-n4. Branch astra/ios-menu-1221-n4 head cb1a68b601ebd4be67c7989daa2130d4264b11b0, based on the exact test assembly C1 14145a915cd1314eaa8ca242bcd8879dc173bcc4. Main dd24f6544f494edad6345dde3408429b5d9b3de5 and the frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. Transfer of only UITests/ReadingMenuNavigationTests.swift from N1 0050967bc9b5540d902cc5bc56e2058109ec5067 recorded in a2af5d888a626f4f6757ec65fcacb905d4630a88. The N1 and C1 test file contents were identical.

## Evidence and limit

[SE job 156899148385](https://github.com/pundirp/artificialminds-app/actions/runs/50837085959/job/156899148385) recorded an XCTAssertFalse failure at ReadingMenuNavigationTests.swift line 61 in testFullMapClearsFilterFromBothGridAndMap, 9.736 seconds, iPhone SE 3rd generation iOS 27.3. Job summary 14 passed, 1 failed, 2 Escape cases skipped. No retries reported. The log does not show the menu image, matching element or which loop iteration failed.

The old global app.buttons["Still Point Gallery"] query is ambiguous. HomeView's closed band exposes a button with the same label and a band number identifier, and the menu is a sheet over Home. The duplicated label can also give false confidence in a successful reset. ArticleMap restricts rows by case-insensitive title and chapter checks. The evidence establishes a test validity problem. It does not prove which button XCUITest saw or rule out a real stale row.

## Change and retest

Test-only patch. After entering folding the chapter must appear inside a ScrollView. Assert Gallery absent in that same list and confirm the chapter still exists. Check the field, Full site map state and hittability. After tapping it, require keyboard dismissal, the restored Gallery hittable in the list containing About, selected Full site map and cleared field. Repeat from full-map mode and confirm another tap returns to the grid. Added distinct screenshots for filtered and restored states plus global gallery query diagnostics for each iteration. No sleeps or weakened absence assertion.

Swift syntax and isolated iOS XCTest SDK type-check passed. Remote readback identical. No device, build or workflow by writer. Independent SE hand test and rerun needed on the combined successor. Verify the menu list and keyboard on each transition. If the list still contains Gallery while the query is folding, treat it as a product failure and preserve both images and accessibility matches. If a new scoped anchor is inaccessible, inspect the XCUI hierarchy before drawing conclusions.
