# QA082 · ios-starter-1221-d21

Astra / Starter D21 on astra/ios-starter-1221-d21 3ad29d4dce50c56097b1f82df85e59ad8ec4228b, direct C24 child 8ff3fac6c1ddc790ecb0f642b446914ff648aeff. All four files matched the remote. No integrated branch edits.

## Scope and reproduction

QA080 and QA082 are separate. The C23 follow-site generator builds versions A and B from Pages, not Starter/files. The unbundled -uiTestingFirstLaunch switch suppresses Starter copies. Of 17 active WebPs referenced by Starter/home-art.json, only six occur in Pages. Missing are the six Still Point mosaic photos plus Feel, Mind lattice, Canon, Truck and Lora. The apparent Feel spinner matches the drawing's PhoneGlow overlay. The gallery small copies and essay heroes have different addresses. C23 ImageIO checks accepted all 17 actual Home assets and all 19 AVIFs. The generator and fixture remain untouched.

QA082 reproduces in the ordinary startup logic. Seed the offline store with the shipped Feel artwork and CSS, then remove the Feel blob while retaining the ledger and CSS, and relaunch offline. Fetcher removes the missing alias during migration. Previously one remaining entry suppressed all seeding, localFile returned nil and file threw offline despite a 42,058-byte bundled Home image. A partial seed or an upgrade can also leave missing mappings.

## Repair and checks

The startup path loads the saved catalog before deciding which images to recover. A clean store with the Starter catalog keeps its full first seed. Recovery checks only the currently shown pieces' Home art and nonretired small pictures. Original gallery URLs, including shared or size-less originals, are excluded. Existing mappings are left alone. A listed hash must match before recovery. The existing seed method also checks for a concurrent write. Complete caches need no manifest read. The unbundled first-launch switch bypasses all seeding. The existing offline policy treats Home artwork and visible gallery thumbnails as always kept.

Four Swift files parsed. Simulator SDK Swift 6 typechecking covered the new AMCore logic, AppPaths and extracted startup block with test stand-ins. Two isolated macOS XCTest methods passed with the AMCore fixture index and Starter home-art supplied in memory, real Fetcher and FileStore, and temporary offline network client. An extracted startup replay restored a 42-byte test image from a partial cache under either catalog source with zero HTTP calls. A complete catalog selected 17+99 eligible keys and avoided reading the manifest. In 100 isolated warm-cache checks the selector averaged approximately 0.83 ms locally, not a device launch measurement.

## Coordination and independent verification

C24 production was 171 commits ahead of main with zero behind. Integration approved transfer of only AppModel.swift from C25. The non-isolated AppModel projection in C25, C26 and C27 matched C24 byte for byte. For isolated builds apply the D21 startup delta while retaining the isolated transport guard. Do not replace that file wholesale.

Reproduce the partial-cache sequence independently on C24 and D21, verify the actual bundled image and zero requests offline, then cover an updated catalog, retired thumbnail, complete store, removed originals and -uiTestingFirstLaunch. Confirm bundled Home with -uiTestingFreshFolder. No simulator, runner, live site or workflow run here. Full app build and device checks remain pending.
