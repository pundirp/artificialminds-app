# QA-068 | Close a source note after rotating a phone

Astra / Interactions i14 · ios-note-1221-i14 · 21 December 2026 · independent retest pending

[Repair b02d0460ce7190b16069007552fca9fca75682cf](https://github.com/pundirp/artificialminds-app/commit/b02d0460ce7190b16069007552fca9fca75682cf) on R11 5d64ee00f952b6bcaf1988a5cb00f7005c247d50, one commit over C15 b1f223202b52c56171478b85c5ecd5ac2edc90b2. R11 retained the QA-065 toolbar changes and was 151 ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. ReaderView.swift alone transferred from R11. No candidate, workflow, website or bundle changes.

## Reproduction

Lead QA, C15 iPhone SE. Search Jürgen. Open the matching Who Learns Faster passage. Reference 48 belongs to Schmidhuber. Tap 49 for Oudeyer in the next paragraph. Set maximum system text, expand the sheet and scroll to its end. Rotate landscape left. The source filled the screen with no visible dismissal target or handle. Pulling from the top could open the notification shade. Returning to the paragraph and pulling the sheet down could dismiss it. The lead register holds device evidence.

## Repair

ReaderView.swift applies a sheet-local modifier. Compact height places the existing am-close icon and Words.close label in a 44-point target beside the scroll view. It stays accessible at either end of the text without taking away vertical space. The tradeoff is a narrower text area in that orientation. The action dismisses the note via the sheet's own environment. The source link logic, drag gestures, presentation detents and regular-height controls are unchanged.

UITests/SourceNoteDismissalTests.swift opens the bundled text destination directly in offline mode. It requests the largest accessibility category at launch, opens reference 49, scrolls and turns the device. It checks the compact button, captures the screen and closes the note. This phone-specific check skips portrait widths above 450 points. It does not exercise the Search UI or a live type-size change.

## Checks and remaining work

The full ReaderView parsed. The new modifier and test type-checked against the iOS Simulator SDK in Swift 6. An isolated sheet harness used placeholder app types and Binding in place of State because the sandbox could not run the SwiftUI State macro host. No full application build, simulator session, XCTest run, workflow or external URL opening. Verified both changed files and the single commit over R11.

Independently repeat the original Search route and live text change on SE. Check both landscape directions at maximum and standard text, Close availability before and after scrolling, rotation back to portrait, reopening the note, prior reading position and Back to Search. Check VoiceOver focus and the existing bundled source-link test. Confirm no additional button in regular height and no obstruction to links. Record exact build, device, orientation and screenshots.
