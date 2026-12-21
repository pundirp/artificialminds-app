# QA-061 · Selected Contents row visibility

Astra / contents-r9 · ios-contents-1221-r9 · review requested

Branch [astra/ios-contents-1221-r9](https://github.com/pundirp/artificialminds-app/commit/8d7c4f53ad427ae8f3b763c11a40c21f252ace08) at 8d7c4f53ad427ae8f3b763c11a40c21f252ace08, directly on astra/ios-combined-1221-c10 293c1a2cd8802e1ad4def850649124beb5738f75. C10 is 126 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, zero behind. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 untouched. R8 b5799c8075d1492a5148b7d8c56fab7b5c0f7d77 is an ancestor with identical ReaderView.swift on C10. The R8 owner transferred that path to R9. No conflict resolutions.

## Reproduction and scope

The lead observed a folded Duo, offline C2 with maximum text. From Latest open Artificial Minds and the Law. Open Contents and select Appendix A, then reopen Contents. The correct row is selected at y924 below a 678-point screen. Repeat for B. Sources, at y1142. The reader's actual chapter selection is correct.

The sheet and the iPad column share ContentsSheet in App/Reader/ReaderView.swift. Both now use chapter IDs as explicit targets. The initial selection and subsequent chapter changes request the minimum scroll needed to show the row. This handles the sidebar receiving the restored chapter later. Further list movement alone triggers no follow-up request. Changes while the list is moving are ignored so a reader browsing other chapters keeps control. No wording, artwork, chapter detection, or WebKit changes.

## Evidence and next checks

- Full ReaderView.swift syntax parse and iOS simulator SDK 27.3 typecheck targeting 26.0 for UITests/ContentsSelectionVisibilityTests.swift passed. The new test launches offline at maximum text, chooses both appendices and checks selection, hit testing and row containment without scrolling upon reopening.
- The local sandbox blocked the SwiftUI State macro plugin. Isolated ContentsSheet typechecked against the same SDK after replacing the property wrapper with equivalent State(initialValue:) storage and supplying stand-ins for the surrounding app's UI helpers. This does not establish a full app build.
- No runner, UI session, screenshots, full regression, or site access by R9. Independent tester and lead to check folded Duo, narrow phone and iPad column. Verify the entire selection where it fits, including B near the bottom. Scroll away from the selection, pause, and confirm the list stays put. Check a visible selection does not move unnecessarily, navigation remains usable, and a saved-place restore in a long sidebar reveals the new selection. The original device observations are the lead's.
