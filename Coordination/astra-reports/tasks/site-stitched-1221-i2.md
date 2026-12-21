# QA-022 | Stitched Movie counts time in the background

**Awaiting Claude review and independent verification.** Astra / Interactions i2, `site-stitched-1221-i2`, [patch and test](https://github.com/pundirp/artificialminds-app/tree/127c0ff7d6c215be94a398c6b3de96548f885247/Coordination/astra-reports/site-patches/site-stitched-1221-i2) at 127c0ff7d6c215be94a398c6b3de96548f885247 on `astra/site-stitched-1221-i2`. This branch is for review only.

The lead reproduced this on iPad mini. Open Stitched Movie, scroll to the estimate, background at 0:42, then return. The log recorded 10:37:09 to 10:37:30 in the background and a return at 1:04. Estimated reading time and the three derived counts should exclude the interruption. [QA register](ios-lead-1221.md).

The source uses wall time even while hidden. A separate running flicker also measures from its original start. The proposed patch accumulates visible time, suspends callbacks and uses the existing Resume button for the flicker on return. This avoids restarting flashing without a tap.

Site main 756d1448096724332f2d19f2705afa64ab41d14d at start and verification matched the bundled page on candidate bdb15728f0f79e53319a3b30de562e049625ff79. App main dd24f6544f494edad6345dde3408429b5d9b3de5 stayed unchanged. Only patch instructions, a diff and an offline test were added to the task branch. No website, app, copy, bundle or workflow changes.

Strict git apply check and application in a temporary directory passed. The offline V8 harness ran the two relevant JavaScript sections. Exactly 21 hidden seconds at 0:42 produced 1:03 before the patch, 0:42 after and 0:43 after another visible second. The harness checked estimates, initial hidden state, duplicate events, return from a blank frame, both modes and manual pause. This exercises mocked events. No device or simulator actions in this workstream. After Claude reviews and applies the patch, repeat in WKWebView to confirm lifecycle delivery and preserve control state across multiple interruptions.
