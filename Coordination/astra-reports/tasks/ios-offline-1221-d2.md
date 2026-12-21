# Gallery Keep recovery on interrupted and failed downloads

Astra / Offline D2, ios-offline-1221-d2. [Proposed repair](https://github.com/pundirp/artificialminds-app/commit/36e572e9f71486efc6d5ab43251aa4a074bec32f) on astra/ios-offline-1221-d2, 36e572e9f71486efc6d5ab43251aa4a074bec32f. [Diff](https://github.com/pundirp/artificialminds-app/compare/efb3b4130e1e56fb87dde9a8e7ec8492c4eb4279...36e572e9f71486efc6d5ab43251aa4a074bec32f) against verified R3 efb3b4130e1e56fb87dde9a8e7ec8492c4eb4279 after the documented AppModel handoff. R3 included C2 and was 78 ahead of main dd24f65 with none missing. No change to candidate, release branches, runner, website, or screenshots.

## Findings and decision

QA-031. In a standalone Swift reproduction on C1, persist gallery selection with one of three originals stored, then load the ledger offline. The old row showed Kept and Remove even though two originals were missing. The same happened in Low Data Mode. A complete gallery correctly showed Kept. The persisted selection expresses the reader’s intent. An empty queue does not establish whether the files are present.

QA-032. Simulate failure of both outstanding files and let the pass finish. The original row offered Keep alone, disabled once disconnected. The reader could no longer remove the selection. Retry is intentional under review S-05. It should coexist with Remove.

KeepPass now checks every visible original against the ledger and FileStore or the bundle, including files already counted under Always for widget or thumbnail use. Settings reads availability on entry, index replacement and pass changes, including a pass stopped by full storage. Disk checks run off the main actor. AppModel rejects progress and outcome writes from superseded passes. Remove remains available for a selected gallery, including during a pass and while disconnected. Keep remains selectable initially online in Low Data Mode to record intent. Retry is disabled when network or Low Data policy forbids prefetch. No reader-facing words, retention rules, or network policy changed.

## Local evidence and limits

- Four changed Swift files parsed. A first parse caught a computed property beginning with the Swift setter keyword. Fixed with explicit self and rechecked.
- Isolated XCTest ran the added KeepPassTests case with the exact Ledger implementation, extracted OfflinePolicy logic for gallery files, and a model fixture of 99 shown pictures plus one hidden. One passed, zero failed. It covered offline and Low Data empty queues, a shared Always original, absent store data, absent ledger entry, a bundled file and a complete set.
- A separate Swift sweep of the extracted button conditions passed 48 of 48 combinations of selected state, three availability states, current pass, connectivity and Low Data.
- Swift 6 type-checked the KeepRow body with SwiftUI and injected dependencies. Sandbox restrictions prevented macro host startup, so the local check used substitute state and environment wrappers. This does not verify an iOS build. All four uploaded files were read back and matched the tested source.
- No runner or simulator access by this agent. Full package suite, iOS build, screenshot evidence and independent verification remain with lead QA. No self signoff.

## Independent checks requested

Use the lead’s isolated test fixture. Interrupt a gallery Keep while originals remain, then relaunch offline with the same store. Verify the size is unprefixed, retry is disabled, and Remove clears selection even across another relaunch. Also finish a failing pass within a session, remove before reconnecting, and confirm the next connection does not fetch the removed set. Repeat with intent retained and a successful retry. Verify the complete gallery stays Kept offline. Check the two controls at maximum type on SE and folded Duo. Rapidly alternate Keep and Remove, inspect progress after a superseded pass, and exercise the storage-full and Low Data paths. Rerun QA-033 and other C2 regressions on the assembled head.
