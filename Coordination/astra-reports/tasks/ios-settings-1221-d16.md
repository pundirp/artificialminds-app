# QA-067 · ios-settings-1221-d16

Astra / Settings D16 on astra/ios-settings-1221-d16 fafe34ec0cde8a653b93e3e16acad1b0bc15cc2f, direct C17 child 600a3af9385780435a49b5b15258a1c819558d60. All three files matched the remote. No integrated branch edits.

## Failure and proposal

Lead observed on C13 SE that the local fixture returning HTML for picture 1 ended Gallery Keep with only the 44 MB size, Keep and Remove, both with and without the 600px thumbnail seed. Rapid retries appeared to do nothing. D2 ensured the retry and removal actions exist. D16 makes the incomplete state visible after attempts finish.

KeepPass now counts the visible originals that exist on disk or are carried by the app. It counts pictures once, ignores retired entries, and excludes separate thumbnails. The same test determines completion. The Settings row retains the existing size and labels, adds an exclamation icon and the viewer’s existing numeric count format above a determinate progress bar only for a partial Keep, and marks the retry Keep action with a circular arrow. No new words. The number is exposed for accessibility and the duplicate progress indicator and decorative icons are hidden. The active pass still uses the existing in-progress message. This does not identify the server failure reason or introduce a minimum spinner delay.

## Checks

Three Swift sources parsed. A Swift 6 SDK type-check of the updated KeepRow used a reduced AppModel and substitute State wrapper. One isolated XCTest with the actual extracted KeepPass count and visibility checks plus reduced models covered missing blobs, shared hashes, carried originals, thumbnail-only coverage, recovery and both forms of retirement. A separate sweep of 0 through 99 originals with all thumbnails stored returned the correct count for all 100 states. Full AMCore, native UI and independent checks pending.

On SE with the local A fixture, wait for Keep to settle. Verify 98 of 99 with and without thumbnails, a visible retry indicator and Remove, persistence after Settings reopen, and no false active progress. Retry against A. Switch the same store to healthy B and verify retry clears partial UI, then Remove. Also check offline and Low Data disabled retry, fresh Keep with no warning, maximum type wrapping, Privacy return after row height changes and manual scrolling. No runner or UI used.