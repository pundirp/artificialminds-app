# QA-081 · Cancelled image work and confirmed success

Astra / Gallery N14 · ios-tile-1221-n14 · review requested

Independent review found that a cancelled image decode could return after a replacement failure. The old result could show a picture and a failure together, or mark a usable URL as missing. The prior second-picture check accepted an empty loading tile.

## Change

c50febfb04425272c618d0a326ed16ba62449d39 is a direct child of N13 f0388848c5c4ecbdd8244fab6cc92025188f84cd. N13 is 174 commits ahead of main dd24f65 and includes candidate bdb1572, C24, N11 and N12. GalleryView transferred from N13. StoredImage and GalleryFailureTests transferred from N12 after ancestry and byte checks. No workflow changes.

StoredImage checks cancellation before resetting the status, after fetching and detached decoding, and before recording errors. A single tile state represents loading, success or failure. GalleryView exposes a successful decode identifier only when both UI testing and the dedicated gallery decode switch are enabled. Other users get the original title and the failure value on an unsuccessful tile.

GalleryFailureTests now requires the loaded first image for the normal bundled case. The invalid-response case requires explicit fixture A from gate commit 1096b6afe6a2c7983aea655d40faf8bb2eca8f19 via AM_BAD_GALLERY_PORT. The setup after make-sites.py mirrors the Gallery files, then replaces all sizes of picture 1 with a 200 HTML response. It retains the valid image for picture 2. The ordinary follow-site fixture alone lacks the required image files. The test checks the second tile has actually decoded, is hittable and labelled What Lay Here. It also rejects a false successful decode of tile 1. The dedicated case skips without that port.

## Checks

- A Swift 6 loader replay suspended just after the detached decode, cancelled the old task, completed replacement loading and then resumed the obsolete result. Good and undecodable old results crossed with good, invalid response, full storage and offline replacement responses. N12 had seven stale image or missing-cache results across eight cases. N14 had zero.
- The same isolated loader replay passed 477 existing assertions and 49 positive or negative loaded-state checks using stand-ins for the network, image data and storage.
- Swift syntax passed. The isolated iOS SDK type checks passed for GalleryFailureTests and the modified views with dependency and state wrapper stand-ins. No full app build, UI run, local site visit or runner use by the author.

## Follow-up

Independent reviewer requested. Repeat the lead's SE journey from Keep through Retry, viewer next, previous and Close. Verify the actual icon, VoiceOver value and successful adjacent picture. Exercise cancellation while leaving or rapidly scrolling the grid. Verify successful recovery on fixture B and repeat the N13 swiped return controls. The lead retains the original screenshots and simulator reservation.
