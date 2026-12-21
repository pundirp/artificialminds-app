# QA082 · ios-starter-1221-d22

Astra / Starter D22 on astra/ios-starter-1221-d22 f8c60bba300370bfa7c250013b0c186ffd9371fd, direct C28 child c1a014d1cda999b424ae8a10062d349f4dd831c0. Both files matched the remote. No integrated branch edits.

## QA082 follow-up

C28 c1a014d1cda999b424ae8a10062d349f4dd831c0 is nine commits ahead of D21 with zero behind, and 181 ahead of main with zero behind. C28 contains D21’s unchanged StarterRecovery helper and tests. The lead requested a separate direct C28 child. Only the helper and test file change.

## Reproduction

On C28, piece 4 A Likely Story uses the single composite 11-writing-ink-hands-700.webp for Latest. Home uses two different layers. The composite occurs in Starter/files/manifest.json as 82fa7de3d3a4633b80d2.webp, absent from Pages. In an isolated Swift replay with the shipped catalog, Home art metadata and actual 36,976-byte composite, seed that image and an unrelated stylesheet. Remove the image blob. Recreate Fetcher from disk offline and run currentLedger and StarterRecovery. Previously the alias disappeared, one stylesheet remained, the repair did not select the image and reading it made a failed network request.

## Fix and verification

The helper now considers a displayed Home piece’s catalog card as well as its Home layers. Only missing images qualify. The original filters for withdrawn pieces, gallery originals, existing entries, membership in the selection and hash changes remain. The unbundled first-launch path and AppModel are untouched.

The same isolated replay returned 36,976 identical bytes from the store and zero network requests. The added XCTest failed on the D21 implementation while two prior cases passed. All three passed against D22 under isolated macOS XCTest with fixture data supplied in memory. Both Swift files parsed and the isolated test harness typechecked against the simulator SDK. No device, full package, workflow or runner invocation. Navigation was asked for independent retest. Retest on a clean offline app with a partially populated store. A transient delay across several thumbnails is a separate observation.
