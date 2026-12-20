Status: In progress. No release approval. No branches cleared for merge.

# Build 9 handoff

Read all six files at coord/briefs 7f9b67a. Main is dd24f65. Preserve the existing app and its tests. The owner subsequently approved the persistent bar and the second design review. These supersede the earlier proposal-only direction for those designs.

Baseline 50339846122, iOS 27.3 on the Mac. Claud recorded the disappearing software keyboard on SE, 17 Pro and 13-inch M5 iPad, plus the old card heading and grid credits. The second run was cancelled. No candidate pass yet.

Run 50340154276 stopped because argparse interpreted the dash-prefixed launch argument as another option. Use the equals form for --args. No simulator evidence from this run.

astra/first-four 9c2fef0 inherits Claud's 28d2abf and adds keyboard regression coverage. astra/checks run 50563773267 core passed on Linux. Phone and tablet queued. astra/sim-remote 50563888469 had an incorrect staging path on inspection, superseded by 50564156366 with the corrected staging path. Both queued. No manual pass.

astra/faults-2 4841c75 builds on first-four. Latest fits the illustration, Settings bounds the stored value, Contents prefers scrolling, Continue Reading tracks the last opened page and the bar stays fixed. Review as an incremental diff. Tests pending.

## Reader review
astra/reader 56a3ee2 includes faults-2 and first-four. Test-only astra/reader-checks 4bc00a5, run 50564758232 on hosted Xcode. astra/walk 535165d runs the corrected tool on hosted Xcode, run 50564838254. The self-hosted queue exceeded ten minutes. No results inferred from queued or in-progress jobs.

Passed locally on the Mac with the simulator service inaccessible: check-privacy, sync-index-words --check-bundle (195 entries, Still Point excluded by the tool), JavaScriptCore syntax, a legacy PlaceBook round trip and open/save/restore checks on all eleven essays, and Build9FixTests type checking. Temp copies with the classic SwiftUI state wrapper and an Observable conformance type-checked. Macro expansion is blocked locally. This does not establish that the app builds.

Reference: design-v2/README.md and the owner's Artificial-Minds-Reader.html. The review branch uses the approved labels in that walkthrough. No new article prose. The short existing gallery description stands in for the missing introduction. About still uses the bundled copy. Keep both open. Further reading pairs are editorial proposals selected from the existing titles. All external share actions except Copy link are disabled in offline tests.

Hosted 50564758232 Linux passed, both iPhone 17 Pro and iPad Pro 13-inch M5 builds stopped at ReaderView.swift:320 on iOS 27.2 with a Swift compiler diagnostic failure. No runtime result. Split the view and moved the bar outside the tablet column on astra/reader 9760024. Retest 50565016033 on astra/reader-checks a0e0ed0.
