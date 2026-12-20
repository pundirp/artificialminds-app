Status: In progress. No release approval. No branches cleared for merge.

# Build 9 handoff

Read all six files at coord/briefs 7f9b67a. Main is dd24f65. Preserve the existing app and its tests. The owner subsequently approved the persistent bar and the second design review. These supersede the earlier proposal-only direction for those designs.

Baseline 50339846122, iOS 27.3 on the Mac. Claud recorded the disappearing software keyboard on SE, 17 Pro and 13-inch M5 iPad, plus the old card heading and grid credits. The second run was cancelled. No candidate pass yet.

Run 50340154276 stopped because argparse interpreted the dash-prefixed launch argument as another option. Use the equals form for --args. No simulator evidence from this run.

astra/first-four 9c2fef0 inherits Claud's 28d2abf and adds keyboard regression coverage. astra/checks run 50563773267 core passed on Linux. Phone and tablet queued. astra/sim-remote 50563888469 had an incorrect staging path on inspection, superseded by 50564156366 with the corrected staging path. Both queued. No manual pass.

astra/faults-2 4841c75 builds on first-four. Latest fits the illustration, Settings bounds the stored value, Contents prefers scrolling, Continue Reading tracks the last opened page and the bar stays fixed. Review as an incremental diff. Tests pending.
