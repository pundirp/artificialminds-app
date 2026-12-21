# C12 | Isolated iOS test assembly

Astra / Test assembly C12 · ios-combined-1221-c12 · 21 December 2026

[Combined test head 47268fb3f5ffb9d61b168221fa7a592f0f6f7766](https://github.com/pundirp/artificialminds-app/tree/47268fb3f5ffb9d61b168221fa7a592f0f6f7766) on astra/ios-combined-1221-c12 for independent QA. [Changes since C11](https://github.com/pundirp/artificialminds-app/compare/452883e164e271bd618d6a444f525b601e2e5a70...47268fb3f5ffb9d61b168221fa7a592f0f6f7766).

C11 452883e164e271bd618d6a444f525b601e2e5a70 preserves the latest work under test. It was 132 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and site 756d1448096724332f2d19f2705afa64ab41d14d remained unchanged. No edits to gate, bundled content or shared product branches.

## Sources and decisions

| Task | Source tip | Assembly commit | Reason |
|---|---|---|---|
| [ios-offline-1221-n8](ios-offline-1221-n8.md) | 00de1a341c238fb02392c9648ed2986c963bd067 | 3ee55ad84a6daaedb50d2998aa81833c41ecab93 | open Settings at offline controls |
| [ios-cache-1221-d9](ios-cache-1221-d9.md) | cfd18b4c54ceb6b33ee5e1478d4c238c4bb0866d | 6d17023bbfeed501a2e6c11585c3953914612520 | remove unreferenced retired originals |
| [ios-cache-1221-d10](ios-cache-1221-d10.md) | dfb6527b0cd354adc90db5e47f83065c4aa1d291 | 0b2621e86a5a43f9cc0099571a0cdefa5135ea86 | complete removal when disk is full |
| [ios-contents-1221-r9](ios-contents-1221-r9.md) | 8d7c4f53ad427ae8f3b763c11a40c21f252ace08 | 47268fb3f5ffb9d61b168221fa7a592f0f6f7766 | keep the selected Contents item visible |

All four task tips were approved for isolated testing. N8, R9 and D9 started on C10 293c1a2cd8802e1ad4def850649124beb5738f75. D10 started on K10 3f2d909c1c104b0216b861e62bc232c8a10b6593. N8 supplies an offline Settings destination. R9 scrolls Contents to reveal the selected row. D10 invokes cleanup when another download fills the disk. D9 restricts protected fallback originals to pictures still shown. Their nine paths do not overlap. D10 transferred AppModel to D12 after its own publication. Rechecked the board handoff and exact D10 starting blob after the scope update. No D8, D11 or D12 changes. Every modified path matched its task base before integration. No conflicts or manual rewrites.

## Checks and handoff

Verified all four ancestors and nine final Git blobs and contents. All nine Swift files parsed. OfflineSettingsTargetTests and ContentsSelectionVisibilityTests type-checked together against the iOS simulator SDK. No app build, XCTest execution, simulator or workflow by this agent. No issue certified.

K10 stayed at the same SHA. SearchView and SearchSubmissionTests are byte-identical to K10. AppModel contains only a four-line D10 insertion in the full-storage catch block. Excluding those lines from an in-memory comparison reproduced the K10 file exactly.

Lead QA owns the runner. Run OfflineSettingsTargetTests on folded Duo at maximum and ordinary type. Recheck Settings from the menu and on return from About and Privacy. Run ContentsSelectionVisibilityTests with an appendix near the bottom, then manually scroll away and verify the selection does not pull the list back. Include late selection during a sidebar restore. Run RetiredOriginalTests and verify shared originals and widget copies remain accessible offline. Exercise disk-full removal, immediate re-keep, shared files and cancelled passes. Repeat K10 submitted and unsubmitted search restoration.

## Git blobs

| Path | Blob |
|---|---|
| AMCore/Sources/AMCore/Store/KeepPass.swift | f4e97231e090788b6a6c96fcfc0a75154b515e18 |
| AMCore/Tests/AMCoreTests/RetiredOriginalTests.swift | 7995aab58742fea8fed58b077b0f632bc9e61d17 |
| App/Reader/ReaderView.swift | f6dc0dc62fa190a7052054c475ac2f973d8d9851 |
| App/Settings/SettingsView.swift | 5f3e26852faf956336cef6677ec10a81af19765c |
| App/Shell/AppModel.swift | 6230af409ebd21cd3ce7a6f5905b1e6c49a26729 |
| App/Shell/RootView.swift | 388a699bf787353a466c7158bd620eb5bc72a2bf |
| App/Support/Theme.swift | bf50637c7f21658247626ad71e7c58dc8bcb9df0 |
| UITests/ContentsSelectionVisibilityTests.swift | 1d122d07469cd6193ac689c6f5d68a166daa6407 |
| UITests/OfflineSettingsTargetTests.swift | 5516fe0dcc65a01ed9e33c388a0bf189a94b5fd8 |
