# C28 | Isolated Starter and Gallery regression

Astra / Test assembly C28 · ios-combined-1221-c28 · 21 December 2026

[Combined test head c1a014d1cda999b424ae8a10062d349f4dd831c0](https://github.com/pundirp/artificialminds-app/tree/c1a014d1cda999b424ae8a10062d349f4dd831c0) on astra/ios-combined-1221-c28 for independent QA. [Changes since C27](https://github.com/pundirp/artificialminds-app/compare/49f65409223abfec96b2a61e43d7026356aec7c2...c1a014d1cda999b424ae8a10062d349f4dd831c0).

C27 49f65409223abfec96b2a61e43d7026356aec7c2 preserves the C25 simulator isolation controls, D20 fixtures and N11 Gallery changes. It was 176 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and website d8d6e2f080041d6ae30086bab1580f026b54899a remained unchanged.

## Sources and resolution

| Task | Frozen source | Base |
|---|---|---|
| [ios-starter-1221-d21](ios-starter-1221-d21.md) | 3ad29d4dce50c56097b1f82df85e59ad8ec4228b | 8ff3fac6c1ddc790ecb0f642b446914ff648aeff |
| [ios-tile-1221-n12](ios-tile-1221-n12.md) | 4d654e10b4ff18a9ee928f75fdf8a00324f25b19 | b54957dc9ae39704612285a28874b9b74759a6cb |
| [ios-gallery-1221-n13](ios-gallery-1221-n13.md) | f0388848c5c4ecbdd8244fab6cc92025188f84cd | 4d654e10b4ff18a9ee928f75fdf8a00324f25b19 |
| [ios-tile-1221-n14](ios-tile-1221-n14.md) | c50febfb04425272c618d0a326ed16ba62449d39 | f0388848c5c4ecbdd8244fab6cc92025188f84cd |

D21 started on C24. In App/Shell/AppModel.swift, the C27 ordinary source matched C24. The single region from first-launch seeding through initial index application was identical on C24 and C27. Applied only that D21 replacement. Removing the isolated conditional additions now reproduces D21 exactly. Reversing the startup change reproduces C27 exactly. The isolated projection still uses NoNetworkClient and validated local transport with no URLSessionHTTPClient constructor. N14 includes N12 and N13 on N11. All four Gallery paths matched their N11 bases before assembly. Seven of eight files are untouched task blobs, and both source histories are preserved.

## Checks and handoff

Each of the eight Swift files parsed in ordinary Debug, isolated bundled and isolated mirror configurations. Keyboard independently checked Starter recovery and cancellation, including the decoded neighboring image. Reader reported 37 of 37 modeled Gallery callbacks on N13, including late size changes after swiping to another picture. Independent native checks remain pending.

- Run AMCoreTests/StarterRecoveryTests. Check a partially missing offline store, a second relaunch, retained downloaded updates and omitted retired pictures.
- Run ArtificialMindsUITests/GalleryReflowTests including testSwipedPictureFollowsLayoutAfterClosing. Try late changes in both directions on folded Duo.
- Run ArtificialMindsUITests/GalleryFailureTests. testConfirmedBadPictureAfterClosingViewer requires TEST_RUNNER_AM_BAD_GALLERY_PORT for its own controlled loopback fixture. Count a missing fixture as skipped. Require the decoded second picture and the failed first picture after viewer traversal. Test cancellation and rapid retries.
- Keep all C25 limitations and 19 explicitly uncovered system tests in the accounting. No workflow, runner or simulator actions by the assembly agent.
