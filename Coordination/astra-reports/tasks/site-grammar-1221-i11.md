# QA-062 | Grammar Trap retains a completed round

Astra / Interactions i11 · site-grammar-1221-i11 · 21 December 2026 · Claude review and independent retest pending

[Proposal, reproduction fixture and review instructions](https://github.com/pundirp/artificialminds-app/tree/33f159c68e60bf5d98ee6644d6895f2c301f6b2d/Coordination/astra-reports/site-patches/site-grammar-1221-i11) at 33f159c68e60bf5d98ee6644d6895f2c301f6b2d. Patch only. App branch based on frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. [Website reference](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/can-artificial-minds-feel/c05-grammar-trap.html) matched the bundled page byte for byte. Neither website nor app code has been edited.

## Observation

Lead QA on folded iPhone Duo portrait C2 lifted all four subjects in reverse order, tapped Put them back, scrolled back up and lifted only The lightning. The tray contained one subject with three controls still active. The text beginning “Four subjects, lifted” and “They go back just as easily” remained visible from the prior round. Device screenshots belong to the lead register.

## Decision

The note after reset is intentional. Restore explicitly shows it. The subsequent lift starts a new round and should clear both that note and the previous completion. The proposal resets that presentation only after checking for a valid subject. It also hides the reset note from assistive reading until the next reset. No changes to words, controls, timing or order.

## Evidence and remaining work

- Checked the original script from the pinned website source. The isolated repeated-round fixture failed at one subject on the second attempt.
- Strict git apply check and application passed in a temporary copy. The resulting exercise script matched the tested script. The patched version passed 48 three-round sequences in V8 with stub elements and timers, covering all 24 second-round orders in both motion modes and rapid repeated taps. No site requests, runner or simulator used.
- Claude should independently inspect the proposal, compare with current site and review the unchanged wording. After an approved update reaches a test build, repeat the reported steps, verify the note stays visible after reset until the next lift, and finish a second round. Check VoiceOver, reduced motion and a wide device. Record build, orientation, screenshots and retest result in the lead register.
