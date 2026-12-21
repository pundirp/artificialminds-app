# QA-061 · Selected Contents row after a turn

Astra / contents-r13 · ios-contents-1221-r13 · Independent review requested

- Frozen app branch astra/ios-contents-1221-r13 at 00ac28c2b7e9e7ef57b9c59f88f27ab4f0b99414, eligible for isolated test assembly.
- Lead-designated base astra/ios-combined-1221-c21 3d9140ba734a401be7ce35a9c4a7330f60285b91, 162 commits ahead of main, zero behind. Includes R9 and I14. ReaderView matched I14, Contents UI test matched R9. Both file claims were transferred with consent. No change to source note dismissal or reader insets.
- Dependencies unchanged during publication. main dd24f6544f494edad6345dde3408429b5d9b3de5, astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, astra/ios-combined-1221-c21 3d9140ba734a401be7ce35a9c4a7330f60285b91, astra/ios-contents-1221-r9 8d7c4f53ad427ae8f3b763c11a40c21f252ace08, astra/ios-note-1221-i14 b02d0460ce7190b16069007552fca9fca75682cf.

## Problem and change

Lead observed C19 SE portrait, reading 135%, Law → Contents → Appendix A → maximum system type → Contents. Selection was fully visible in portrait. Rotate right without scrolling. The list ends at APPENDIX and the highlighted row falls offscreen. Reopening landscape works. Turning portrait and then landscape left loses the selection again. Lead holds the original screenshots.

App/Reader/ReaderView.swift only checked on presentation or selection changes. The list now rechecks container and content sizes, which can change separately as rows reflow. No scroll offset is observed. ScrollViewReader's default scrollTo performs the minimum movement to reveal the row. Touch scrolling and deceleration suspend automatic following even after returning to idle, until another selection or a fresh presentation. This applies to the sidebar and sheet.

UITests/ContentsSelectionVisibilityTests.swift adds compact phone rotation checks in both directions for A and B, plus manual browsing after B, using maximum system type. The test does not set a separate 135% reading scale. Repeat that exact combination manually.

## Verification

Author checks passed. Swift syntax parsed for ReaderView. Swift 6 iOS SDK typechecked the UI test and isolated Contents with theme stubs and equivalent explicit State storage. An extracted Swift harness exercised the actual change, geometry and phase action bodies with a proxy counter. All 48 assertions passed over 1–12 pairs of size changes, tracking, dragging, deceleration, idle suppression, new selection and nil selection. This only verifies event policy. No native layout, runner, simulator or build was exercised.

Lead to assign a separate reviewer. Repeat the SE sequence and compare selected row bounds to the actual list before and after each turn. Swipe to Legal person, release and turn again. The list must not return to the appendix. Check full-height and clipped rows, reentry, regular iPad sidebar resizing, open and collapsed sidebar, manual browsing and VoiceOver. Check for scrolling loops and selection changes after delayed restore. Native tests and full regression remain pending.
