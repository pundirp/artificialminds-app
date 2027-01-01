> History, kept as it was written. Its tests, workflows and commands may be gone. How to work here today: `AGENTS.md`. Still in use: the order for refreshing the app's bundled pages, under "The pages of 22 December 2026".

# Artificial Minds iOS app: lead engineer's notes, sitting 1 (9 December 2026)

Everything is in `/home/claude/app/ArtificialMinds/`, laid out as the app's repository. Nothing was pushed, published or created outside this folder and `/tmp`.

## In one paragraph

`AMCore`, the app's logic without UI, is a Swift package that builds and passes 48 tests on this Linux machine (Swift 6.4.3, official tarball), with fixtures from the real `app.json`, the real search index and three real pages. The SwiftUI app (four native tabs, Home in three layouts, the reader as a WKWebView with the app's own bar and scheme), the widget and the Spotlight code are written but **have never met a compiler**: every UI file passes `swiftc -parse` (syntax only). The project is generated from `project.yml` by XcodeGen. Recommended build route: **GitHub Actions on GitHub's `xcode-27` runner for every build, test and screenshot (route a), with Xcode Cloud added for TestFlight at the first beta**. The owner's Mac stays the fallback and the only place for the Duo's Device Hub.

## What compiles and passes here

- Toolchain: `swift-6.4.3-RELEASE-ubuntu24.04.tar.gz` from download.swift.org, unpacked to `/tmp/swift`. No refusal from the network.
- `cd AMCore && swift build --build-tests`: clean build, **0 warnings** (Swift 6 language mode, strict concurrency).
- `swift test`: **48 tests, 0 failures**. Suites, as printed:

```
HashTests            3 passed   SHA-256 vectors; the real gallery page hashes to its app.json hash
IndexDecodingTests   8 passed   real index; unknown fields and kinds; newer schema refused; broken files; held/withdrawn/unknown status; future fields
LinkRouterTests      5 passed   the link table; moved and old addresses; amsite round trip; all links of the real law essay
ListsTests           6 passed   Home's 10 cards and "Also in this project"; Latest; undated last; Experiments; Spotlight = 188 items; layouts
OfflinePolicyTests   5 passed   three newest; Low Data; Keep sets; 50 MB cap; withdrawn removed; orphans dropped
PlaceTests           4 passed   place key equals reader.js's; restore ladder; Continue reading; a moved essay keeps its place
SearchParityTests    4 passed   30 queries against the website's own search.js on the real 593 KB index: totals, order, counts, marked spans
SyncTests            7 passed   starter, conditional GET, 10-minute rule, 304, bad index never replaces good, offline, hash mismatch retry, stale copy
TodayTests           4 passed   equals the mock's JavaScript bit for bit (8 Dec 2026 = "Another Hour Inside"); local midnight; UTC+14; daylight saving
WidgetFitTests       2 passed   the 75% rule on the shapes the outside notes name; the egret's focus
Executed 48 tests, with 0 failures (0 unexpected) in 3.393 seconds
law essay links by route: outside 219, samePage 24, reader 17, home 3, search 2, gallery 1, about 1  (217 of them open new windows; none goes nowhere)
```

- Search speed: 52 ms a keystroke for the whole index in a release build on this VM (budget: 50 ms on the oldest iPhone). Must be measured on a device; if slow, precompute word starts per line (sitting 3).
- `swiftc -parse` on every file in `App/`, `Widget/`, `UITests/`: no errors. This proves syntax only, not types.
- `project.yml`, `ci.yml`, `PrivacyInfo.xcprivacy`, `ExportOptions.plist`, the plists, the links file draft: parsed as YAML, plist or JSON. The content rule list JSON inside `SiteWebView.swift` parses as JSON after Swift's unescaping.
- The vectors behind the parity tests are made by running the website's and the mock's own JavaScript: `tools/search-vectors.mjs` (takes search.js's rule functions as text, unchanged), `tools/today-vectors.mjs`, and `Contract/reader.js` run in node for the place key.

## What could not be checked

- **No UI code has been compiled.** No Apple SDK exists on Linux. Lines I could not check carry `UNCHECKED` comments; the likeliest faults are Swift 6 concurrency complaints, which is why the app and widget targets build in Swift 5 mode with minimal concurrency checking until the first build in Xcode (to be lifted in sitting 2).
- **XcodeGen was not run.** Building XcodeGen from source here was refused by this workspace's permission check, so I did not pursue it. `project.yml` is written to XcodeGen 2.49.0's spec by careful reading; the first `xcodegen generate` is the check. Risk points: the local-package test reference `package: AMCore/AMCoreTests` in the scheme, and folder references for `Contract/` and `Starter/`.
- The CI workflow has not run. Simulator names are discovered at run time (`tools/pick-simulator.py`), never hard-coded.
- The WebKit questions stay open: O1 (pages with their scripts under `amsite://`, `localStorage`, secure context), O2 (`WebPage` instead of `WKWebView`), the content rule list compiling, the scheme handler serving whole pages, the bridge in a real page, Smart Invert (O8), VoiceOver after a jump (O6).
- The widget, Spotlight, App Group, universal links and Save to Photos: written, not run.
- The website's `app.json` is not live; everything here was tested against the working copy `web/site-work/app.json`.

## Decisions, with reasons

1. **Repository layout** (`ArtificialMinds/`): `AMCore/` (package: Index, Store, Sync, Place, Today, Search, Links, Lists, Util; tests and fixtures), `App/` (Shell, Home, Latest, Gallery, Experiments, Search, Settings, Reader, Viewer, Spotlight, Support, Resources), `Widget/`, `UITests/`, `Contract/` (reader.js, reader.css, bridge-v1.md: the one copy the website's publish check can also run), `Starter/` (bundled index and search index; `tools/bundle.py` refreshes it from the live site at release), `Website/` (the links file draft, not bundled), `tools/`, `ci_scripts/` (Xcode Cloud), `.github/workflows/ci.yml`, `project.yml`, `ExportOptions.plist`.
2. **XcodeGen, not Tuist.** One YAML file, a single pinned binary from its GitHub release (`tools/install-xcodegen.sh`, version in `tools/xcodegen-version`), no Swift manifest to compile, no account, no cloud service, no lock-in: the generated project is a plain Xcode project. Tuist's strengths (module graphs, caching, its own server) are for large teams; this app has three targets. The `.xcodeproj` is never committed.
3. **AMCore is a local Swift package** (departure: the technical design says "a framework inside the project" and "no packages"). Reason: only a package builds and tests on Linux and on a cheap Linux CI runner. It is local, has no dependencies and adds no third-party code, so the design's intent holds.
4. **Strict where safety needs it, lenient everywhere else.** The index is refused (last good copy kept) for: not JSON, no schema, a newer major schema (`2` or `"2.0"`; `"1.4"` is read), another site, no live piece, a repeated id. A piece is skipped only without id, kind, address on the site, or title. Any malformed optional field is dropped alone. Unknown kinds open in the reader with the share picture. **An unknown status hides the piece** (the website's map build shows it): hiding by mistake is undone by the next publish, showing by mistake cannot be undone on a reader's phone.
5. **Hashes are SHA-256**, CryptoKit on Apple platforms and a small portable implementation elsewhere, checked against the FIPS vectors.
6. **Reading places are keyed by the piece's address, not its id**, because ids are home-card numbers today and can change (w6 notes, F1). Moves are followed through `was` and `moved`.
7. **Today's picture**: the published `rotation` when the website adds it; until then the mock's mulberry32 shuffle, reproduced bit for bit, so testers see the same pictures.
8. **Search**: (updated in sitting 6) AMCore's search is the port of the website's frozen rules, proven on all 446 of its queries. The old seam is gone; see `AMCore/Sources/AMCore/Search/README.md`. Search index and `app.json` are joined by address.
9. **The reader is a full-screen layer over the tabs** with its own navigation stack, as the mock's overlay; Back at the first essay returns to Home with the same card open.
10. **Content rules**: every host but the site is blocked, so the visit counter never runs. (15 December 2026: version 1 counts no visits, the owner's decision of 10:46 New York, so this holds on devices too. The counter's code from the decision of 14 December, 21:42, stays: in mode "on" the rule list also opens the counter's script address `amsite://gc.zgo.at/count.js`, served from the app's copy, and the count address `https://artificialminds.goatcounter.com/count?...`. One line turns that mode on for devices in a later release: `BuildFlags.countVisitsOnDevices`, false in version 1. `VisitCounter` in AMCore, AUDIT #20.) https on the site stays allowed as well as `amsite://`, because a page may hold absolute addresses (those load from the network, not the store; O1 decides whether to rewrite them).
11. **Plan over mock where they differ**: Send a message opens the contact page in Safari (plan v2, settled), not the mock's round 9 form; experiments get no bridge at all (mock round 9, item 4), not the design's narrow `amPage` handler; Handoff off and App Shortcuts not built (plan: wait for 1.1); iPad multiple windows off (plan: 1.1).
12. **Privacy manifest**: no tracking, no collected data (version 1 counts no visits, 15 December 2026; the release that turns counting on lists Product Interaction, Coarse Location and Other Diagnostic Data, not linked, for Analytics, APP-PRIVACY.md section D, and AMCore's BuildFlagsTests check that the manifest follows `BuildFlags.countVisitsOnDevices`), one required-reason API: UserDefaults, CA92.1 (text size and two small switches). File sizes are read with the size key only, so no file-timestamp reason is needed. The widget's manifest declares nothing. `ITSAppUsesNonExemptEncryption` is NO.
13. **Info.plist**: name "Artificial Minds", bundle ID `org.artificial-minds.app`, widget `org.artificial-minds.app.widget`, `UIUserInterfaceStyle` Light, `UILaunchScreen` (required on the iOS 27 SDK), every orientation, iPhone and iPad, App Group `group.org.artificial-minds.shared`, associated domain `applinks:artificial-minds.org`, minimum iOS 26.
14. **Home's slices are cropped centred** and the gallery card shows one picture, because the website's hand framing, the six-picture mosaic, tints and the card motions are not in `app.json` yet.
15. Draft words that are mine and need the owner: "Save to Photos", "Larger", "Smaller", the text size percentage, "About this picture" (VoiceOver name of the i), and the photo permission line "Saves the picture you chose to your photo library."

## Departures from the technical design, in one list

AMCore as a local package (3); places by address (6); unknown status hidden (4); no `amPage` bridge for experiments, no Handoff, no App Shortcuts (11); https on the site allowed in the rule list (10); UI targets in Swift 5 mode and warnings not yet errors, until the first compile (sitting 2 turns both on).

## The build route

Facts read tonight:
- GitHub's Xcode 27 image is generally available under the labels `xcode-27` and `xcode-27-xlarge`, on macOS 27, Apple silicon only, carrying Xcode 27 only ([GitHub changelog, 16 Oct 2026](https://github.blog/changelog/2026-10-16-xcode-27-runner-image-generally-available/)). Simulator names must be discovered on the runner, not copied from a Mac ([itknowledgelab guide](https://itknowledgelab.com/blog/xcode-27-github-actions-guide-2026)).
- Price: a standard macOS runner costs $0.062 a minute against Linux's $0.006 ([GitHub runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing)). The plans include compute as money: GitHub Free $12 and Pro $18 a month; with no payment method, use stops when it runs out ([About billing for GitHub Actions](https://docs.github.com/en/billing/managing-billing-for-github-actions/about-billing-for-github-actions)). That is about 190 macOS minutes on Free, 290 on Pro (my arithmetic). One full run (build, iPhone, iPad, Duo) I estimate at 20 to 30 minutes, so about $1.50 to $2 a run beyond the included amount.
- Xcode Cloud: 25 compute hours a month are included with the membership; paid plans start at 100 hours for $49.99 a month; unused hours do not roll over ([Apple, Get started with Xcode Cloud](https://developer.apple.com/xcode-cloud/get-started)).
- Signing from the command line with an App Store Connect API key uses `-allowProvisioningUpdates -authenticationKeyPath/-KeyID/-IssuerID`; cloud signing for distribution then needs an **Admin** key, because App Manager and Developer keys cannot be given cloud-managed certificate access ([Apple forums 764554](https://developer.apple.com/forums/thread/764554?answerId=807465022), [698117](https://developer.apple.com/forums/thread/698117)).

**(a) GitHub Actions on `xcode-27`. Recommended for every build.** `.github/workflows/ci.yml` is ready to commit. On every push to `main`, every pull request and by hand, it runs:
- `core`: AMCore's tests in the `swift:6.4.3-noble` container on Linux.
- `app`: pins XcodeGen and generates the project, picks the simulators, runs build-for-testing once (unsigned), then the unit and UI tests on an iPhone and an iPad (and the Duo, if the image has one). It exports every screenshot from the `.xcresult` with `xcresulttool export attachments` and uploads them as the `screenshots` artifact (PNG files, downloadable from the run's page).
- It needs no secret, because simulator builds are not signed.
- Needs: a private repository, Actions enabled, a payment method and a budget (suggest $20 a month) or Pro.

**(b) Xcode Cloud from the same repository. Recommended for TestFlight builds, from the first beta.**
- `ci_scripts/ci_post_clone.sh` generates the project after the clone.
- Apple signs with cloud-managed certificates, so no key, certificate or password leaves Apple or the owner.
- The 25 included hours cover dozens of archives a month.
- Setup, once, on his Mac: generate the project, open it in Xcode, Product > Xcode Cloud > Create Workflow, grant access to the GitHub repository, then add an Archive action (iOS, App Store Connect) with TestFlight internal testing.
- Risk: Xcode Cloud must find the generated project after the post-clone script. This is a known pattern for generated projects, but unproven here.

**(c) The owner's Mac.** Clicking Run needs Xcode 27.2 on macOS 26.6 or later, `brew install xcodegen` (or `tools/install-xcodegen.sh`) and `xcodegen generate`, with his Apple ID signed in to Xcode. It is the only place for Device Hub (the Duo, O7) and for the first run on his own phone. `tools/release.sh` does a full manual upload if Xcode Cloud is down.

**Not recommended:** uploading from GitHub Actions with an API key. It would need an Admin key stored in GitHub (`ASC_KEY_P8` base64, `ASC_KEY_ID`, `ASC_ISSUER_ID` as encrypted secrets). Xcode Cloud does the same job with nothing to keep.

**Where secrets live:**
- None are in files. `.gitignore` refuses `*.p8`, `*.p12`, profiles and `.env`.
- The Apple ID password stays in his hands and on his Mac (Xcode's account).
- Xcode Cloud's signing stays at Apple.
- If an API key is ever made, it lives in his Mac's keychain, or as a GitHub encrypted secret only if route (a) is ever asked to upload.
- The team ID in `project.yml` and `ExportOptions.plist` is not a secret.

## Findings for the website (they affect the app)

1. In `web/site-work`, only 1 of the 17 pieces matches its `app.json` hash: the pages were edited after the index was built (02:34, pages 03:28). The app copes, because a mismatched page is served and kept under its real hash. The publish step must build `app.json` last.
2. `partOf` names a project on 2b and 6b (`"2"`, `"6"`) but a piece on the experiments (`"2a"`). The app reads both; the contract should pick one.
3. Ids are home-card numbers and not stable (w6 F1). The search index uses page slugs instead. The app joins everything by address meanwhile.
4. Still missing from `app.json` for the app as designed: `textMax`, `files`, `text`, `rotation`, `focus`, Home's `frame`, `tint` and `motion`, the gallery's six-picture mosaic, `home` (heading and introduction). The app decodes each of them when it arrives. Until then the reader caps text at 1.35, the widget cuts pictures at their centre, Home crops slices at the centre, and the introduction is the website's words, bundled.
5. The links file: `Website/apple-app-site-association`, a draft listing each piece's folder. It is not every `.html`, so the site addresses the app sends to Safari do not loop back into the app. Proposal: future essays go under one folder.

## Needed from the owner, one line each

1. A new **private** GitHub repository named `artificialminds-app` under his account, empty (I created nothing).
2. GitHub Actions allowed on it, and a payment method with a monthly Actions budget of about $20 (or GitHub Pro), since macOS minutes cost ten times Linux minutes.
3. Xcode 27.2 on his Mac, on macOS 26.6 or later; tell me the version that About This Mac shows.
4. His Apple ID signed in to Xcode > Settings > Accounts, with team R4UBQGZ5K9 selected.
5. The App Group `group.org.artificial-minds.shared` and the Associated Domains capability, registered for `org.artificial-minds.app` (Xcode does it on the first signed build if he lets it).
6. The widget's bundle ID `org.artificial-minds.app.widget`, accepted when Xcode offers to register it.
7. One time at the Mac: Xcode Cloud's "Create Workflow" and its GitHub access grant, when the first beta is wanted.
8. No App Store Connect API key for now; if one is ever wanted, he makes it himself under Users and Access > Integrations, and it never goes in a file.
9. Approval of the draft words in decision 15.
10. The app icon (the stand-in is the website's brain icon, scaled to 1024).
11. The website changes listed under "Findings" (through the website builders, then his publish).
12. Later, for the links file: publish `/.well-known/apple-app-site-association` (batch 3).

## The next five sittings

1. **First compile and green CI.** The repository exists; push; fix whatever the first `xcodegen generate` and Xcode build say; move the UI targets to Swift 6 and warnings as errors; look at the screenshots; run O1 and O2 in the simulator (pages with their scripts under `amsite://`, and `WebPage`).
2. **The reader for real.** The scheme handler serving whole pages offline, the bridge in a live page, the restore ladder at four sizes and three text factors, the 217-link test as a UI test, the place across rotation, the Duo fold and a killed web view, Contents, the footnote sheet and passage sharing.
3. **Home to the mock's measurements.** Bands, the list beside the open card and the columns side by side with the mock at 402, 669, 820, 951 and 1280; the opening motion; pull to refresh; long press. Ask the website for `frame`, `tint` and the mosaic. Search speed on a device, then the final search rules dropped in once the website's forgiving search settles.
4. **Offline, Settings, widget, Spotlight.** Keep for offline with progress and Remove, the full-disk line, first launch offline from `Starter/` with `tools/bundle.py`, the widget on every size and the Duo, Spotlight's 188 items with thumbnails, universal links through a test links file.
5. **Accessibility and the first TestFlight build.** VoiceOver order and jumps (O6), Reduce Motion, Smart Invert (O8), larger text, the UI journeys at every size, Xcode Cloud's workflow, internal TestFlight.

## Sitting 2 (10 December 2026): first compile, CI green, first screenshots

CI is green on `main` (runs 48475280208 and 48477026989: Linux tests; macOS build; AMCore's 48 tests, then the UI journeys, on an iPhone and an iPad simulator; the iPhone Duo too, as an optional step). Three macOS runs used of the twelve allowed.

### What CI runs on and what it found

- Runner: `xcode-27` was right. The image has `/Applications/Xcode_27.2.app` and iOS 27.2 simulators (simulator runtime 24.2.8117). The picker chose an iPhone, an iPad and an iPhone Duo (the image has one). XcodeGen 2.49.0 from its release zip, `actions/checkout@v7` and `actions/upload-artifact@v7` all worked as written. Nothing in the workflow had to change.
- `xcodegen generate` and `build-for-testing` passed on the first run, with the local-package test target in the scheme and the folder references for `Contract/` and `Starter/`. The UI code compiled with no Swift errors at all. The build shows three warnings: two from the App Intents metadata step, and one that `UIRequiresFullScreen` is deprecated (the key is now removed).
- With `SWIFT_STRICT_CONCURRENCY: complete` (Swift 5 mode, so the findings are only warnings), the app gives **one** concurrency warning: SearchView's `hit.underlineStyle = .single` "cannot form key path that captures non-Sendable type". That is the only thing standing between the app target and Swift 6 mode. The switch is left for sitting 3, because the fix cannot be compiled here.
- Search speed in the simulator's Debug build: 555 ms a keystroke on the CI iPad (52 ms in a release build on Linux). It must be measured in Release on a device (sitting 3).

### Each failure and its fix

1. Run 1, iPhone: the app never went idle and every UI query timed out. The spindump showed `HomeView.body` re-evaluated without end, with the `onGeometryChange` action among the frames: the width kept in `@State` fed back into the layout. Fix: Home and Gallery now read the width from a `GeometryReader` and keep no width state.
2. Run 1, iPad: "Multiple matching elements" for the "Latest" tab, because iOS 27's floating tab bar exposes each tab as both a cell and a button. Fix: the test's tab queries take `firstMatch`.
3. Run 1, Duo: the reader screenshot was blank white. Fix: the test now waits for the web view, then 6 s. A trace for UI tests only (launch argument `-uiTesting`; `AppModel.readerTrace`, read from a hidden label and attached to the result) records what the scheme handler served and what WebKit did. Run 2 shows the law essay loading whole under `amsite://`: page, CSS and pictures served from the store path; the content rule list compiles; `didFinish` fires; the body is 48,832 characters, visible, at 402x758. That answers the first half of **O1** (a page with its scripts runs under `amsite://`). `localStorage` and the secure context are still unchecked.
4. Run 2: a picture filling its box (Home's bands, Latest's thumbnails) grew its box and spilled over the rows below it. `StoredImage` was a ZStack clipped before its frame. Fix: the tint takes the box and the picture is an overlay, clipped to it.

### The screenshots (`/home/claude/app/shots-sitting-2/`, run 3)

iPhone (402 points wide), iPad (820 points) and Duo: Home, Latest, Gallery, Experiments, the reader on "Artificial Minds and the Law", Search for "thermostat" (1 result, matching the website) and offline Home ("No connection. What is kept still opens."). The `*-03-reader-trace.txt` files hold the reader traces.

### Differences from the mock a person would notice, by priority for sitting 3

1. **The gallery is all grey boxes.** Every `-600w` size listed in `Starter/app.json` gives a 404 on the live site (for example `eight-hundred-years-on-one-stone-600w.jpg`), while the full file is there. The working-copy index is ahead of what is published. Fix on the website (publish the sizes), and make the app fall back to `file` when a size fails.
2. **The reader shows the website's own top bar** ("← Artificial Minds", "A companion to …", the site's "…" menu) above the essay, under the app's bar, with an empty band about 100 points tall between them. `reader.css` hides `[data-site-chrome]`, but the live page carries no such attribute. The page needs it (website), or reader.css needs the page's real selectors. No Contents button appears, so reader.js's "ready" (headings) did not arrive or came with no headings. Check the bridge in a live page.
3. **Home's gallery card** shows one big centred crop of one picture, not the mock's strip of six. The slices are cropped at the centre, not to the hand framing. This waits on `frame` and the mosaic in `app.json`. Since run 3 the pictures stay inside their bands. But they show the whole picture scaled to fill the slice, where the mock shows a tighter, hand-placed crop (the subway figures, the child at the desk).
4. **Bars and tabs:** iOS 27 draws Settings, Search, Back, Share and "…" as glass circles. The mock has plain icons with a hairline under the bar. Tab icons are filled and black. The mock's are outlines, with the selected tab in the app's red (the app's tint is ink, so nothing is red). On the iPad (820), the tabs float at the top as a segmented bar with the screen title on a row below. The mock keeps the tab bar at the bottom at 820 and the title in the bar. Decide whether to accept iOS 27's look or style the bars.
5. **Latest:** no red "NEW" over the newest essay (the mock shows one; the app treats a first visit as having nothing new). "Same Camera, New Lens LoRA Fine-Tuning" runs on as one title. The mock sets "LoRA Fine-Tuning" on a second line in grey.
6. **Home intro:** no hairline between the introduction and the list. On the iPad, the list starts about 80 points lower than in the mock, under the separate title row.
7. **Names:** the app says "Still Point Gallery" (from the index); the mock says "Stillpoint Gallery". The index is the authority, but the owner should confirm.
8. **Experiments and Search** match the mock closely. The Experiments sketches sit in 112x84 boxes on the iPad, where the mock's are larger.

### Still wrong or unchecked

- The app and widget targets are still in Swift 5 mode, and warnings are not errors yet (one warning to fix first, above).
- Not exercised by any test yet: the widget, Spotlight, universal links, Settings' Keep rows, the picture viewer, an experiment's screen, pull to refresh, the reader's place, text size and links.
- The Duo step runs the whole UI journey and completed in every run, but it is `continue-on-error`, so a failure there would not turn CI red.
- The reader trace and `-uiTesting` stay in the code for now (they cost nothing without the flag). Remove them, or keep them behind DEBUG, before the first beta.
- Commits in this sitting carry the attribution lines the brief asked for ("Claude Fable 5.2"); the model that did this sitting was Claude Opus 5.5.

## Sitting 3 (10 December 2026): the app to the mock

Started. The aims, in order: the gallery and picture viewer; the reader (the site's own bar hidden, Contents, the place restored, bars that hide); Home's slices, strip and open card; the bars and tabs; Latest; Search, Settings and the missing states. Each screen is to be compared side by side with the mock in `/home/claude/app/shots-sitting-3/pairs/`.

### Sitting 3, first push (run 1 of 10)

- Gallery: Today's picture, "The Collection", rows with 10-point gaps inside the side margins, the model's name on each picture. A size that gives 404 falls back to the original file and is remembered for the session (`MissingPictures`). The viewer follows the mock: Close, the picture with its maker's name, the name in quotes with the "i" and the dots under it, arrows with numbers, "1 of 99" and the line.
- Reader: the site's top bar and menu are hidden by a style sheet added at document start (`.runhead > a.home`, `.site-menu`, `.menu-open`, `.menu-fallback`, `#site-menu`, and `[data-site-chrome]` for when the website adds the mark). Home links in headers and footers are hidden as the mock hides them. Contents is built from the index's chapters and appendix and jumps in the page. The page's top padding is measured once, so it does not move when the bars hide.
- Home: `Starter/home-art.json` (tools/home-art.py, from the mock's build of the website's files) stands in for `frame`, Home's own pictures and tints, the closed titles and the title lines. `SliceFrame` is the website's `frameB`; its result equals the JavaScript's on 60 vectors (HomeArtTests). Bands crop as the website does, the gallery band shows its six, and the open card shows the website's drawing (one picture, the grid of five, the pair, the two layers).
- Tabs: outline symbols and the selected tab in red. Latest: "New" on the newest piece at a first visit (AMCore), and titles in the website's lines with the second line in the softer ink.
- Search restyled. Settings is the mock's. Send a message is the app's form, with the About page's checks in AMCore (MessageCheck, tested); it sends nothing while `MessageView.sendingEnabled` is false. The slow and failed reader states can be simulated (`-uiTestingNetSlow`, `-uiTestingNetFail`).
- UI tests: one per screen, with screenshots named `<device>-<screen>` as the mock's are (`tools/mock-shots.mjs`); `tools/pairs.py` puts them side by side.

Run 1 (48481102349): green the first time. All 8 UI journeys passed on iPhone, iPad and Duo, and every screen has its screenshot on each of the three. Pairs: `/home/claude/app/shots-sitting-3/pairs/`. What the pairs showed, and what was fixed in the second push:
- The band slices sat in the wrong place: a flexible frame took the picture's size and was centred. Each picture now sits in a fixed frame aligned to its top left before the offset.
- The model's name was unreadable on light pictures. Its colour and shadow now come from the website's data.js (`Starter/gallery-marks.json`, tools/gallery-marks.py).
- Send was a short pill; it is now full width, as in the mock.
- The reader started about 40 points lower than the mock. The page's own top margin is now replaced, as the mock replaces it.
- The open band now has the red line and the red number.

Run 2 (48483753545): green. The band slices now crop as the website's do (checked against the mock at 402: the subway pair, the child at his desk, all six gallery cells). The machine restarted during this run; nothing was lost. On the iPhone the reader screenshot caught the cover: the first network load of the essay took longer than the fixed 6-second wait (the trace ends "state: slow"). The test now waits for the trace to say "state: shown" (up to 45 s).

Run 3 (48486080443): green. The reader is shown on all three devices ("state: shown"). Run 4 adds a trace of the bridge's messages and a test that scrolls the essay, to check that the bars hide and the place is saved.

Run 4 (48488540172): red on the iPhone only, and not because of the app. The simulator's launcher died on the first launch ("Mach error -308 (ipc/mig) server died"). xcodebuild restarted it and the other 7 journeys passed; the iPad and Duo passed all 8. The bridge trace shows reader.js working in the live page: `ready` arrives (so the place is restored) and `bars` arrives on every scroll. On the iPhone the bars hide while scrolling down, as in the mock. Fix for CI: each test step first boots its simulator and waits (`simctl bootstatus -b`), and runs with `-retry-tests-on-failure -test-iterations 2`. Run 5 checks it.

### Sitting 3: what matches the mock now, and what does not (priority order for sitting 4)

Matches (pairs in `/home/claude/app/shots-sitting-3/pairs/`, mock left, app right, 42 pairs on iPhone 402, iPad 820 and Duo 466):
- Home bands on all three: the website's crops for every slice, the gallery's six cells, the closed titles with the website's breaks, the intro with its close control and the hairline. The open card has its red line and number, the website's drawing, the words, the date, Read, and Also in this project; a tap on the drawing or title opens the piece. On the iPad, the list sits beside the open card, as in the mock.
- Gallery: Today's picture, The Collection, the rows, the model's name in the website's colours, no grey boxes (the original file stands in for each missing size).
- Viewer: Close, the picture with its name, the title with the "i" and the dots under it, arrows, "n of 99" and its line.
- Reader: the site's top bar and dots are gone from the first frame, Contents lists the chapters and appendix and jumps, the bars hide on scroll, the slow bar and "This did not load." with Try again.
- Latest: the red NEW and "Same Camera, New Lens" over "LoRA Fine-Tuning". Search, Settings and Send a message are as in the mock (Send is switched off: `MessageView.sendingEnabled = false`).

Still different, in priority order:
1. **Duo reader with the bars hidden:** the text runs under the status bar and the side rail at the right, and the ends of the lines are hidden behind them. The page's side padding should follow the rail (the `side` inset is sent as 0). In run 4 this screenshot was white once; in run 5 the page was there.
2. **Card motions are not played:** the open card fades; it does not glide from the slice (700 ms) or unroll on first paint, and the CardFX animations are not built (the index has no `motion` yet).
3. **iPad and Duo bars are the system's (iOS 27), not the mock's.** On the iPad the tabs float at the top with the screen title on a row below; the mock has them at the bottom with the title in the bar. On the Duo the system puts a rail at the right with icons only, where the mock has labels. Bar buttons are glass circles; the mock has plain icons with a hairline under the bar. Kept as the system draws them, as briefed; the colours and the red selection do match.
4. **The status bar shows** over every screen (the mock, being a web page, has none); and the iPhone's open card scrolls under the bar instead of leaving band 1 in view above it.
5. **Viewer from the Gallery tab** opens at Today's picture (10 of 99) when Today's picture is tapped, as it should. The mock's screenshot is of picture 1, so the pair differs by picture only.
6. **Settings sizes:** "All essays and experiments" reads 4.8 MB and the gallery row shows no size. The index carries page bytes only; the mock's 25 MB and 44 MB count pictures, which `app.json` does not list yet.
7. **Search** shows "1 result" and the page group. The mock has no count line and sorts its groups differently: the app keeps the website's search rules (parity-tested), the mock does not.
8. **Text sizes** in Settings and Latest run about 5 percent larger than the mock (Dynamic Type's default body on the simulator).

Needed from the owner: decide whether Send a message should post from the app (it needs the message service's address and a change to the privacy label) or open Safari as plan v2 says; approve the draft words ("This test build does not send messages yet.", "Appendix", "Save to Photos", "About this picture").

Run 5 (48493710948): green on all three devices (iPhone, iPad, Duo), with the simulator booted first and one retry allowed (none was needed in the log's summary). Five macOS runs were used of the ten for sitting 3. Screenshots of every screen: `/home/claude/app/shots-sitting-3/app/`. Mock screenshots: `.../mock/` (tools/mock-shots.mjs). Pairs: `.../pairs/` (tools/pairs.py, 42 pairs).

## Sitting 4 (10 December 2026): Duo, motions, offline, widget, iPad, TestFlight lane, icon

Started. Answers from the owner, through the coordinator: Send a message posts from the app to the address the website's form uses, behind the switch, which stays off until the words are approved and the website's relay is checked to accept the app. The gallery's name is "Still Point Gallery".

### Sitting 4, step 1: Duo and offline (committed with [skip ci]; not yet built)

- Duo: the reader's web view now ignores only the top and bottom safe areas, so no line runs under the status bar and controls on the side edge. In short, wide windows (440 to 999 wide, under 760 tall: the Duo closed, a phone on its side) the bars stay shown, as in the mock. A new test turns the Duo and takes Home and the reader in each posture. No supported command unfolds the Duo simulator from a test or from simctl (Apple forums thread 847883): the inner display and the fold cannot be shown in CI.
- Offline: the store now learns each page's files (pictures, every srcset size, style sheets, and the fonts they name) when the page is stored (`PageAssets`, `Ledger.assets`). Keeping a page keeps them too. The keep loop runs up to three passes. Opened essays are now recorded (they never were before), and Home's own pictures are kept always. New UI tests (OfflineTests): keep everything, then relaunch with `-uiTestingOffline` (every request fails) and open Home, Latest, the gallery, the law essay and search. `-uiTestingFirstLaunch` (nothing bundled, an empty folder) shows "The first visit needs a connection." Settings shows "On this device now: …" and the keeping progress (draft words).

### Sitting 4, step 2: motions and the cover's hand-over ([skip ci], not yet built)

- Home: a tap opens a band over 700 ms on the website's curve. The slice fades in 300 ms and the words come in after 250 ms; a close starts 120 ms late. On first paint the slices unroll from the top, 45 ms apart. With Reduce Motion it all happens at once.
- CardFX, built natively so far: card 4 (the machine hand slides and its pen bobs; `CardMotion.hand` equals the website's handPose on 11 vectors) and card 6 (the manor's lamp breathes once every 4.444 s). Not yet built: card 2 (the faces' lights and the bubble), 3 (the roots' pulses), 5 (the lattice's red cards), 7 (the foot and lamp), 8 (the WebGL gust), 9 (the WebGL arm shake), 10 (the lenses). With Reduce Motion the hand rests and the lamp stays lit, as on the website.
- Reader: the cover now draws the title and picture where the page will set them, from the mock's measurements (`Starter/covers.json`, tools/covers.py, `CoverPlan`, interpolated between measured widths). The page is drawn under the cover. reader.js says where the title and picture really are (`head`), the cover's glide there in 220 ms, and the cover lifts. The trace records the distance ("seam: …"). With a saved place, a fragment or Reduce Motion the cover only fades.
- CI records a video of the iPhone run (`video` artifact). The UI tests take frame strips of the opening, card 6's lamp and the reader's hand-over (tools/strip.py).

### Sitting 4, steps 4 to 7 ([skip ci] until the next run)

**Widget and Spotlight.** The widget's view, entry and data are now in `Widget/TodayViews.swift`, which both the widget and the app compile. With `-uiTestingWidgets` the app draws that view at the three sizes (small, medium, large) for a screenshot. The simulator cannot be made to put a widget on its home screen from a test, so this is the nearest picture of the widget CI can take; the widget running in WidgetKit on a home screen has not been seen. The widget now finds a picture: with the website's small sizes missing it used to have none. It reads the small copy, or else the original file the app keeps in its place, cut down to 700 px as it reads (ImageIO), so it stays inside the widget's memory limit. The app keeps the widget's next seven pictures. Not testable without a signed build: the App Group (an unsigned simulator build has none, so the app and widget do not share a folder there). Spotlight: the catalogue's rules are unit-tested (188 items, deletions). A UI test now searches the home screen for "Aldous Finch" and records what Spotlight shows; it does not fail when Spotlight finds nothing.

**iPad and the glass buttons: the system's, on purpose.** The iPad keeps iOS 27's tab bar at the top (`.sidebarAdaptable`), with the sidebar from the button at its left. Reasons:
1. iOS 27 offers no way to put an iPad tab bar at the bottom. A bar of our own would lose the sidebar, Stage Manager's resizing and the system's keyboard and pointer behaviour.
2. Apple's guide for iPadOS puts the tab bar at the top, and App Review favours system navigation (Guideline 4.2, the mock's own reason for drawing Home natively).
3. The mock's bottom bar on iPad was there for thumb reach at 600 to 999 points; on an iPad held in two hands the top is within reach.

Made deliberate within it:
- The selected tab is in the app's one red, and the labels are the mock's words.
- The trailing column the mock describes (440 to 999 wide, under 760 tall: the Duo closed, a phone on its side) is what the system already does with `.sidebarAdaptable` on the Duo: a rail on the right. In the reader the bars stay shown there.
- The screen's title sits under the tab bar (the navigation bar's inline title).

The glass buttons (Settings, Search, Back, Contents, Share, More) also stay the system's Liquid Glass, tinted ink. Plain icons with a hairline, as in the mock, would mean replacing every toolbar, and they would look out of date beside the system on iOS 27.

**TestFlight lane.** `.github/workflows/testflight.yml`, run by hand only (`workflow_dispatch`).
- It checks the three secrets and stops with a plain message, before building, if any is missing.
- It writes the key to a private temporary file and prints only its length.
- It archives with automatic signing (`-allowProvisioningUpdates -authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID`), with the run number as the build number.
- It exports with `ExportOptions.plist` (method `app-store-connect`, destination `upload`, team R4UBQGZ5K9), which uploads to App Store Connect, then deletes the key.
- It has not been run.

Sources: Apple's "Upload builds" help page (developer.apple.com/help/app-store-connect/manage-builds/upload-builds), and Apple forums threads 756929 (team keys work for command-line upload, individual keys do not) and 764554 (cloud-managed signing needs an Admin key).

The owner's steps, one line each:
1. In App Store Connect, open Users and Access, then Integrations, then App Store Connect API, and choose Team Keys.
2. Generate a key named "GitHub TestFlight" with the Admin role.
3. Download the .p8 file (it can be downloaded only once) and note the Key ID beside it and the Issuer ID above the list.
4. In GitHub, open pundirp/artificialminds-app, then Settings, then Secrets and variables, then Actions, then New repository secret.
5. Add `ASC_KEY_ID` with the Key ID.
6. Add `ASC_ISSUER_ID` with the Issuer ID.
7. Add `ASC_KEY_P8` with the whole text of the .p8 file, from the BEGIN line to the END line.
8. Create the app record in App Store Connect once (My Apps, New App, bundle ID org.artificial-minds.app, name Artificial Minds), unless it exists.
9. Run Actions, then TestFlight, then Run workflow; the build appears in TestFlight after Apple's processing.
10. Delete the .p8 file from the computer.

**Icon.** The stand-in is now made from the website's full-size brain drawing (`img/home/14-mind-brain-ink-full.webp`), on white at 1024, in RGB with no alpha. It replaces the blurred enlargement of the 192-pixel favicon. Dark and tinted variants are in the same single-size asset (iOS 18 and later). CI checks that the built app's Info.plist names its icon and that it carries an Assets.car.

Run 1 of sitting 4 (48498245826, started by hand): the build failed on one error. Home's band loop was too large for the type checker ("unable to type-check this expression in reasonable time"), and under it BandRow's arguments were out of order. The loop is now split (OpenBand, closedBand, the two transitions). Cancelled at once. Run 2 (48499056303) builds, and the icon check passes.

Run 2 (48499056303): green on all three devices, with no test failing even once. What it showed (`/home/claude/app/shots-sitting-4/`: app/, mock/, pairs/ (63 pairs and the frame strips), video/):
- **Offline works for real.** Keeping both sets took about 57 s and holds 76 MB ("On this device now: 76 MB"). Relaunched with every request failing, Home, Latest, the gallery (pictures included), the law essay with its pictures, and search ("thermostat", 1 result) all open on iPhone, iPad and Duo. The first launch with nothing bundled shows "The first visit needs a connection." with Try again.
- **Widget:** the widget's own view draws Today's picture ("Where the Cold Broke") at small, medium (with its name in the white) and large.
- **Spotlight:** the home screen's search field could not be reached from the test on any device. Spotlight is not shown working; only its catalogue rules are tested. Run 3 records the home screen's element tree to find the field.
- **Cover hand-over:** the picture sits where the page puts it to within a few points. The cover's title broke its lines differently from the page's balanced title, and its line spacing was looser. The cover now balances its lines and sets the title tight. Seam distances from the trace: iPhone offline 0.2 points; iPad 7 and 11 points; iPhone online 24 points (the page's title moved down after its fonts arrived).
- **Duo:** no line now runs under the side edge (the side safe area is kept). The test could not turn the Duo: setting the orientation changed nothing, so "turned" shots are upright. In the reader the controls were hidden after a scroll, against the trailing-column rule; run 3 traces the window size the rule sees.
- **Video:** `simctl io recordVideo` works on the runner. 430 s of the iPhone run, 186 MB (artifact `video`; a 110-second clip of Home and the reader is in `video/`).

Run 3 (48504332572): **not started.** GitHub refused both jobs: "recent account payments have failed or your spending limit needs to be increased". The account's Actions budget is used up, so CI on `main` shows red for this run. Run 2 (48499056303) is the last green build. The commit after it (1043714: the balanced cover title, the side-bars trace, the Spotlight tree) has not been compiled. It changes only ReaderView.swift and WidgetAndSpotlightTests.swift, and both pass `swiftc -parse`. Runs used in sitting 4: 3 of 10 (one cancelled, one green, one refused by billing).

**Needed from the owner before any further run:** raise the Actions spending limit or fix the payment method (GitHub, Settings, Billing and plans). Then re-run CI on `main` (Actions, CI, Run workflow).

### Sitting 4: what is done, and what is left (priority order for sitting 5)

Done and seen running in CI (run 2):
- Offline end to end.
- The first launch offline.
- The widget's view at three sizes.
- Home's opening (frames), card 4's hand and card 6's lamp (frames).
- The reader's cover holding the picture in place.
- The Duo reader clear of the side edge.
- The video.
- The icon check.

Done and not seen running: the TestFlight workflow (it needs the secrets and must not be run by me), and the dark and tinted icons (only the light one shows in screenshots).

Left, in priority order:
1. Re-run CI once billing is fixed, to compile 1043714 and read the side-bars trace and Spotlight's tree.
2. Duo: in the reader, the controls were hidden after a scroll where the mock keeps them on the side edge. Turning the Duo from a test did not work, and nothing can unfold it in CI. Check both by hand on the owner's Mac.
3. Card motions still not native: cards 2, 3, 5, 7, 8, 9, 10. The band's picture fades rather than gliding from the slice to the open drawing.
4. The cover's title: check the balanced lines against the page on the next run. The cover does not draw the page's companion line, which appears at the hand-over.
5. Offline Home against the mock: the mock puts "No connection" above the bar with a "Keep for offline" link, shows Continue reading, and sets back the bands not kept. The app's line is under the bar, with no link and no set-back bands.
6. Spotlight from the home screen, the widget on a real home screen, and the App Group shared between app and widget: these need a signed build on a device or on the owner's Mac.
7. Settings shows no size for the gallery row (app.json has no picture sizes). The progress counts files, not bytes.

## Sitting 5 (10 December 2026): local branch `sitting-5`, no CI

CI is blocked by Actions billing (the owner's decision); no run is started. The work is on a local branch `sitting-5` and is **not pushed**: the standing instruction is to push only to `main`, and `main` is to stay where it is. Only what is proven on Linux (AMCore, `swift test`) is claimed. UI code is written in small commits, checked with `swiftc -parse` only, and marked "written, never compiled".

### Sitting 5, step 2: commit 1043714 re-read (never compiled)

Each line was checked against APIs that compiled in run 48499056303:
- `onGeometryChange(for: CGSize.self) { $0.size } action:` is the same API that compiled with `EdgeInsets` and `Bool`, and two of these were chained on one view in run 2. Settled.
- `Font.leading(.tight)` is the same API as `.leading(.standard)` in Theme.sans, which compiled. Settled.
- `UIFont(name:size:)`, `NSString.size(withAttributes:)` and `ceil` on CGFloat: ReaderView already uses UIKit (UIPasteboard, UIAccessibility), which compiled. Settled.
- `XCUIElement.debugDescription` and `XCTAttachment(string:)`: both are used elsewhere in compiled tests. Settled.
- `String(format:)` with `%@` and Swift `String` arguments works on Darwin through bridging, but it was in no compiled code. Replaced with string interpolation.

Doubt not settled: `balancedWidth` estimates the lines from one measurement, so it can still break where the page's `text-wrap: balance` does not. Only a screenshot will tell.

### Sitting 5, step 1: AMCore (proven here: `swift test`, 64 tests, 0 failures)

- **`PartOf`** reads both meanings of `partOf` by one rule, in this order:
  1. the piece's own project number means the project;
  2. else the id of another shown piece means that piece;
  3. else a project number some shown piece carries means that project;
  4. else unknown, and the piece is shown on its own.

  `PartOf.parentPiece` gives the piece a part belongs under. Home's cards and the Experiments groups now use it instead of two separate guesses. Tested on the real index (2b in project 2 goes under 2a, 6b under 6a, the experiments under 2a), on an ambiguous value (`"3"` is both a piece id and a project number) and on an unknown value.
- **`IndexAudit.check(index, pages:)`**: what the website's publish step could run before going live. It reports a page whose bytes do not hash to its listed `hash` or `bytes` (finding 1: the LoRA page in the fixtures), a `partOf` that names nothing, and a `partOf` that holds a project number. Tested on the fixtures: it finds piece 10's stale page and the project numbers on 2b and 6b, and passes the gallery page.
- Still thin, and not provable here: the gallery's size in Settings (`app.json` lists no picture sizes) and the keeping progress, which counts files rather than bytes.

### Proposal for the website's contract (app.json, schema 1.x): nothing on the website was changed

1. **Build `app.json` last.** Compute every `hash` and `bytes` from the files as published, after every page edit. Run `IndexAudit` (or the same check in the publish script) and refuse to publish on any `staleHash` or `staleBytes`. Today 16 of 17 pieces in the working copy are stale.
2. **`partOf` always names a piece id**, never a project number. 2b becomes `"partOf": "2a"` and 6b becomes `"partOf": "6a"`. The project stays in `project`. The app reads both forms until then, and the audit flags the project-number form.
3. **Ids stay stable and distinct from project numbers.** Today piece "3" and project "3" share a string. The proposal: slugs as ids (as the search index already uses), with the card number moved to a field of its own, `"card": 3`. The app joins by address meanwhile.
4. **The fields the app now carries stand-ins for**, so they can be deleted from the bundle once the index has them:
   - `home.frame` per card, and per picture for the gallery's six (from `FRAMES`);
   - `home.pics` with `tint`;
   - `closed` and `lines` for titles with the website's breaks;
   - `cover`: the title's box and the picture's box per reader width (from covers.js);
   - `motion`: a name per card;
   - per picture `mark` and `lbl` (the colour and shadow of the model's name);
   - `files` per page, with hash and bytes;
   - the gallery's smaller sizes, published at the addresses the index lists (today every `-600w` address gives 404).
5. **A minor version step** (`"schema": "1.1"`): every addition above is optional, so 1.0 readers ignore it. The app refuses only a newer major.

### Sitting 5, step 3: card motions (written, never compiled)

Each card has its timing or signals in AMCore, tested here (`swift test`: 74 tests, 0 failures), and a view in `App/Home/CardFX.swift` (with `App/Home/CardFX.metal` for the shaders). The views are modelled on card 6's Lamp and card 4's MovingHand, which compiled in run 48499056303. **Every view below is written, never compiled.**

| Card | Motion | AMCore, proven here | View | Doubts for the first compile |
|---|---|---|---|---|
| 2 | phone lights, halo, typing bubble with red dots | `CardKeys.phone`: keyframes, phases, the reduced pose | `PhoneGlow`, `Bubble`, `BubbleShape` | none new; checked against the CSS (dot colour, lift, the tail's tip) |
| 3 | red pulses climb the roots | `CardKeys.rootDots`: launch rhythm, at most 3 at once, the reduced pose | `RootPulses` (Canvas) | `GraphicsContext.fill(_:with: .radialGradient(...))` |
| 5 | lattice cards flash red | `CardKeys.latticeLevels`: seeded, 2 to 12 lit, peak 0.8 | `LatticeFlashes` | the red copy is grayscale and colorMultiply, an approximation of the website's 'color' and 'multiply' blending |
| 7 | the foot swings, the lamp glows pink | `CardKeys.footAngle` equals the website's on 7 vectors | `ReaderFoot` | `.blendMode(.multiply)` on a compositing group |
| 8 | the gust | `Gust` equals the website's signals on 6 frames; bounded over 2 minutes; deterministic | `TruckGust`, shader `amGust` | `ShaderLibrary` and `.distortionEffect` on a view that loads asynchronously; the Metal file is grammar-checked only against stub headers |
| 9 | the arm shakes, the cuff swings | `CardKeys.shakeAngles` equals the website's on 8 vectors, and the shake's length matches | `ArmShake`, shader `amArmShake` | as card 8 |
| 10 | the greeting | `CardKeys.greeting` equals the website's pose on 10 vectors | `LensGreeting`, `LightBand` | `ForEach` over a tuple array by index |

While the shop was shut, a stand-in engineer touched card 8 for about three minutes. Both of their edits were reviewed and kept: the website's 6.2832 in place of 2π, and three tests. One of their assertions was wrong (the awning's phase is not zero on the first frame) and is fixed. Not done: the website plays card 8 with up to 4 × 4 samples when the picture is drawn below its own size; the app's shader takes one.

### Sitting 5, step 4: differences in the sitting 4 pairs

| Screen | Difference | Cause | Fix |
|---|---|---|---|
| Reader, all devices | The mock's 2-point black rule under the bar was missing | The app drew only a progress line, of zero width at the top | **Fixed:** a full-width ink rule under the bar (the progress line is gone; the mock has none). Never compiled |
| Reader, all devices | Glass capsules round Back, Contents, Share and More; the mock has bare icons | iOS 27's toolbar | **Fixed:** `.sharedBackgroundVisibility(.hidden)` on both toolbar groups. Never compiled, and the API's presence is unchecked |
| Duo, every tab | The side rail's tab buttons are glass with no labels; the mock's are bare icons with labels under them | `.sidebarAdaptable` on the Duo | Not a plain change: the rail is the system's. Option: a custom rail under 760 points tall. Owner's call |
| Duo, every tab | Search and Settings sit in the rail as glass circles; the mock has labelled buttons | the system's rail | as above |
| Duo, reader | The mock keeps the bar on the side edge with the clock above it; the app's bar is on the side but under the system's status pill | the system | none planned |
| Home, all | The open card fades; the mock glides the slice into the drawing | not built | sitting 6: a matched geometry effect from the slice to the drawing |
| Home offline | The mock's line sits above the bar with "Keep for offline"; it shows Continue reading and sets back the bands not kept | the app's OfflineLine has no link; no set-back on Home | sitting 6 (the line's link is a plain change, but its route into Settings is untested) |
| Latest | The app's text is about 5 percent larger | Dynamic Type default on the simulator | none: kept |
| Contents | Mock and app match (sheet on iPhone and Duo) | – | – |
| Reader cover | The page's title moved 24 points on the iPhone after its fonts arrived | the hand-over waits for fonts.ready, but the measured box came first | check on the next run |
| Spotlight, widget on a home screen | not seen | needs a signed build | owner's Mac |

### When CI returns: the first three things to run

1. **One CI run of this branch's tip, merged to `main`.** It is the first compile of commit 1043714 and of every sitting 5 view. Fix compile errors one commit at a time: each card is its own commit. The doubtful ones are listed above.
2. **The UI tests' Home strips for cards 2 to 10.** Open each card for 3 s and take 4 frames each. Add this to `testHome`; it is not written yet, so the motions are seen, not just compiled.
3. **The reader traces.** The side-bars line ("bars … side=… size=…") on the Duo, the Spotlight tree, and the cover's seam distances with the balanced title. Then decide the Duo rail with the owner.

The branch `sitting-5` is local only and has not been pushed: the standing rule is to push only to `main`, and `main` is to stay where it is until CI is back. To publish it: `git push origin sitting-5:main` (fast-forward; every commit message on it is plain, so the push itself would start CI unless the tip carries [skip ci]).

## Sitting 6 (10 December 2026): CI back (the repository is public)

The repository is public, so everything in it and every CI artifact can be read by anyone. Nothing secret goes in. The TestFlight workflow is left alone.

Run 1: the first compile of sitting 5. It also adds `testCardMotions`, which takes four frames of each of cards 2 to 10.

Run 1 (48553803502): build-for-testing passed. Every view and shader written in sitting 5 compiled at the first try: cards 2, 3, 5, 7, 8, 9 and 10, both Metal shaders, `sharedBackgroundVisibility`, the reader's rule, and commit 1043714.

Run 1 ended at the job's 90-minute cap. The iPhone passed in 19 min (8 before); the iPad failed after 33 min; the Duo was still running. GitHub keeps no log and no artifacts for a job that hits its cap, so the cause is inferred, not seen. Every card on Home now animates without end, so the app never goes idle, and XCUITest waits for idle before each query. Fixes:
1. Under `-uiTesting` each open card's motion plays for 8 s, then holds still (`ArtDrawing.testTimeUp`). The app is unchanged for readers.
2. Each test step has its own 40-minute limit and the job 150, so a hang fails one step and the screenshots are still saved.

Run 2 (48574954030), twice: "The job was not acquired by Runner of type hosted even after multiple attempts". The macOS job waited 15 minutes for a runner and was cancelled, both times. GitHub's docs list `xcode-27` as a free standard label for public repositories (3 CPU M1), so the runners were busy; nothing is wrong in the repository. Run 1 also waited 6 minutes for its runner.

Run 3 (48584129376, run by hand): **iPhone and iPad green.** All 15 UI journeys passed on each; the iPad's offline test passed on its retry. The Duo passed the 9 journeys it reached, then hit its 40-minute step limit, so its screenshots were never exported. The run took 2 h 17 min: the three devices ran one after another, and the 190 MB video upload took 15 minutes.

What it showed:
- **Card motions, cards 2 to 10, iPhone** (strips in `/home/claude/app/shots-sitting-6/pairs/iphone-cardNN-mock-over-app.png`, mock above app):
  - Card 2: the bubble shows over the phone, then goes.
  - Card 3: a red pulse climbs the roots.
  - Card 4: the hand's pose differs between frames.
  - Card 5: the red cards flash as in the mock.
  - Card 7: the shade is pink.
  - Cards 8, 9 and 10 draw with no visible fault. Their motions are a few points in size and cannot be judged from stills; the video is the place for them.
  - Card 6: the manor sat on a grey box (the picture's tint showed through its clear sky), and its lamp glow is fainter than the mock's. Fix: the tint now shows only until the picture is in.
- **Reader seam:** iPhone 0.2 points (16.0,491.9 predicted against 16.0,492.1 on the page). iPad 7 and 11 points: the cover's title is about 7 points too far right and 11 too high, because the measured widths stop short of 820 and the cover falls back to its plain layout.
- **Side bars:** on the iPhone (402 × 778) and iPad (820 × 1128) the rule correctly says "side=no" and the bars hide. The Duo's trace was lost with its screenshots.
- **Spotlight:** the home screen's tree has no search field. iOS 27 opens search from a Search button at the screen's foot. The test now taps that button and falls back to a swipe; the whole tree is attached.

CI rewritten at the coordinator's request:
- Three parallel jobs (iPhone, iPad, Duo), each building for its own simulator, with a 55-minute test step and a 75-minute job.
- The Duo job is `continue-on-error`.
- Artifacts are per device (`screenshots-<device>`, `test-results-<device>`); the iPhone keeps the video.
- A new push no longer cancels a run under way (`cancel-in-progress: false`).

### For the owner: the Duo's side rail (picture: `/home/claude/app/shots-sitting-6/pairs/duo-rail-options.png`)

On the iPhone Duo closed, and on any phone held sideways, the tabs stand in a column at the right edge. There are two ways to draw that column:
- **A. The system's rail (what the app does now).** iOS 27 draws glass circles with icons only, Settings and Search as two more circles, and the clock above them. It costs nothing: it follows the system's look, Dynamic Type, VoiceOver, the pointer and every future iOS change by itself. The tabs carry no words, though their icons are standard.
- **B. The mock's column.** Bare outline icons with their names under them (Home, Latest, Gallery, Experiments), Search and Settings labelled at the top, a hairline at its left edge, the selected tab in red on a pale square. It matches the mock and the website's quiet look, and the words help a first-time reader. But the app must then draw the column itself for windows 440 to 999 points wide and under 760 tall. That means about one day's work, tests at every size, and keeping it right by hand when Apple changes the rail.

My recommendation is A for 1.0 (App Review and future iOS versions favour the system's bars), with B kept as a design option for 1.1. The decision is the owner's.
Run 4 (48611583893): the iPad job tested nothing: `eval` stripped the quotes round the simulator names, and a missing simulator was only a warning. Fixed: no eval, and a missing iPhone or iPad simulator now fails the job.

Search wired to the new AMCore rules (README "For the app engineer", items 1 to 6):
1. `.task(id:)` runs the typing and paused passes, and `.onSubmit` the entered pass.
2. The note and count lines come from SearchWords, with Loading while the index is not in.
3. The placeholder is `SearchWords.placeholder`; a group of more than 7 lines shows 5 and a "Show N more" button.
4. `Starter/search-index.json` is now the live format 2 file: the website serves it since 18:40 UTC. A new AMCore test checks that the bundled index decodes and finds "thermostat", 1 result. `tools/bundle.py` now requires format 2.
5. Package.swift excludes `Search/README.md`.
6. `tools/search-vectors.mjs` is deleted.

App Review audit (Submission/AUDIT.md), engineer items done in sitting 6. All are written; AMCore parts are proven here (79 tests); the app parts are not compiled yet:
- **3:** the "New essays" switch is removed.
- **6:** first launch with no connection. `tools/bundle-files.py` puts Home's pictures, a 600-pixel copy of each of the 99 gallery pictures (the website's own small sizes are still 404) and the newest essay with its pictures, style sheets and fonts into `Starter/files/` (175 files, 7.2 MB). On a first launch, `Fetcher.seed` puts them into the store under their addresses (AMCore, tested: they open with no network, and a kept copy is never replaced). New UI test `test4FirstLaunchOfflineWithTheBundle` uses an empty folder with no network.
- **9:** the system texts follow the reader's text size (`Theme.sans` maps a size to the nearest text style). Left fixed on purpose: the two "A" glyphs of the text size control, and the model's name on gallery pictures (fixed as on the website).
- **10:** 44-point targets for the text size buttons, Keep and Remove, the Contents close button, and the viewer's "i" and dots.
- **11:** the reader's More menu has a label. **13:** the viewer's "i" is now #666 (5.74:1).
- **12:** an open card's motion stops after 30 seconds (8 under UI tests).
- **4:** Send a message is left as it is, until the owner decides.

Run 4 (48611583893), the first parallel run: **iPhone and Duo green, all 15 journeys each; the Duo complete for the first time.** Each job took about 29 minutes. The iPad job tested nothing (the `eval` fault); run 5 has the fix.
- **Duo trace:** the closed Duo's window is 382 × 620 points, narrower than the mock's 440, so the side-bars rule said "side=no" and the bars hid on scroll. The system already stands its bars on the side edge there. The reader now also keeps its bars shown whenever the safe area has a side inset over 20 points. **Seam on the Duo: 0.1 points.**
- **Spotlight:** the home screen's search is an element with the identifier `spotlight-pill` and the label "Search", not a button and not a field. The test now taps it.

Run 5 (48617533369): **green on iPhone, iPad and Duo, 16 journeys each, no retry needed. The whole run took 41 minutes.** It is the first compile of the search wiring, the audit fixes and the bundle, and all of it built and passed.
- **First launch with no connection** (`*-18-fresh-offline-*`): Home shows its pictures, the gallery shows Today's picture and its rows, and the law essay opens with its pictures.
- Settings has no "New essays" switch.
- The reader's bar has bare icons and the black rule.
- Search on the website's rules: "thermostat" gives 1 result.
- Seam: iPhone 0.2 points, Duo 0.1, iPad 7 and 11 (see run 3).

Run 6 (48619645888): **green on all three devices.**
- **Duo:** the reader's bars now stay shown on the side edge while scrolling, with bare icons, as the mock wants.
- **Spotlight:** tapping `spotlight-pill` opens search with its field focused, but the field lives in Spotlight's own process, so the test found none. The test now looks in `com.apple.Spotlight` and otherwise types into the focused field. This is checked by the next run, not yet seen.

Pictures for the owner (`/home/claude/app/shots-sitting-6/pairs/`):
- `OVERVIEW-1-iphone-tour.png`: Home, an open card, Latest, the gallery, the viewer, the reader.
- `OVERVIEW-2-three-devices.png`: Home on iPhone, Duo and iPad.
- `OVERVIEW-3-first-launch-offline.png`: the bundle at work with no connection.
- `iphone-cardNN-mock-over-app.png`: the card motions, mock above and app below.
- `duo-rail-options.png`: the Duo rail question.

## Sitting 7 (10 December 2026)

Scope from the owner, mid-sitting: version 1 is the ten projects, their pages and the gallery as the app ships and reads them today. Picking up new articles, the website's `app.json`, the universal-links file and everything marked LATER in the contract are 1.1. The goal for 1.0 is a beautiful, complete app that passes App Review.

1. **`Contract/app-json-v1.md`**: the `/app.json` contract (every field with its type, meaning, a real example, and NOW or LATER; how a missing field is treated; the hash rule; `partOf` as a piece id; picture sizes; Home's cards; the universal-links file). It stays as the plan for 1.1.
2. **Provisional defaults (the owner has not answered; each is one switch in `App/Support/Provisional.swift`):**
   - Duo: the system's rail (option A). Nothing to change; the switch's comment records it.
   - Send a message opens the About page's form in Safari (`about.html#write-h`). The sentence "This test build does not send messages yet." is gone. To bring back the app's own form, set `Provisional.messageRoute = .inApp`.
   - In the reader, the About page's form (which cannot post from the app) is replaced by one line: "To send a message, open Settings in the app and choose Send a message." (draft words).
3. **Search, in line with the website's concordance (search.js, 10 December 2026), at phone width:**
   - The project number hangs at title size in a 34-point column beside the article's title.
   - The context (an experiment's essay) is in small capitals.
   - Each matching line is a row with its matched words in bold. Its chapter is in small capitals, written once over a run of lines; a matched chapter heading stands alone, in ink.
   - A sentence over 240 characters is cut around its first match.
   - The count and Clear sit inside the field, in grey small capitals.
   - The field is now the app's own `TextField` (identifier `search-field`), not `.searchable`, so the count can sit in it.
   - AMCore: `SearchPage.number` and `SearchLayout` (rows, snippet), proven by SearchLayoutTests and `testProjectNumbers`. 86 tests pass.
4. **Spotlight, run 48631921512:** typing into the home screen's search works, but only web results showed ("Aldous Finch" on Shazam, Apple Music and Spotify), and the keyboard's first-use tip covered the lower half. The test now:
   - dismisses the tip;
   - types the essay's title;
   - records the app's own Core Spotlight query (`app-trace`: "spotlight: indexed N items", "spotlight query Aldous: n found");
   - taps the result and checks that the reader opens.

   This separates "not indexed" from "indexed but not shown by the simulator's Spotlight".
5. **Visual pass, run 48631921512 against the mock** (63 pairs, iPhone, iPad and Duo). Fixed means fixed in the code; it is seen only from the next run on.

| Screen | Difference | Fixed, or why not |
|---|---|---|
| Reader, all | The black rule sat about 52 points below the bar, and the page started 52 points too low, leaving a white band | The paper's safe area reports the bar's bottom 52 points too low (168 against 116 on the iPhone, 138 against 86 on the iPad; traced in run 48699436712). A first fix subtracted the wrong way (the rule crossed the picture in that run). Fixed: the bar's bottom is the reader stack's top, measured on the screen before the page shows (`barTop`) |
| Reader failed | The 5-second shot caught the slow line; "This did not load." came later (the test's 10-second wait passed) | Test now waits for the line, then shoots, and records how long it took |
| Home, Latest, Gallery, Experiments | Settings and Search were glass circles; the mock has bare icons and a hairline under the bar | Fixed: `.sharedBackgroundVisibility(.hidden)`, as on the reader, and a hairline |
| Offline, every tab | The mock's line has "Keep for offline" under it | Fixed: the link opens Settings. Not done: the mock's set-back of bands not kept, and Continue reading on Home |
| Settings | "All essays and experiments 4.8 MB" (pages only) and no size for the gallery | Fixed: sizes measured on the live site and bundled (`Starter/keep-sizes.json`: 29 MB and 44 MB), used until the index lists files |
| About in the reader | Its form could not post | Fixed: hidden in the reader, with one line pointing to Settings |
| Experiments | The mock shows "Next" and each experiment's length ("About a minute") | Not done: the lengths come from the mock's rebuilt experiments, which are not on the live site |
| Tab bar | Labels about 10 points; the mock's are about 13 | The system's bar; kept |
| Latest, Settings | Text about 5 percent larger than the mock | Dynamic Type's default; kept |
| iPad Home | The open band's red line is missing in the list | To check in the next run |
| Duo | The system rail with icons only | Provisional option A |

Also: the stale `UIRequiresFullScreen` key is gone from the committed Info.plist, the two stray `stab-map-*.log` files are deleted, and the iPad's closed Home columns carry the button trait (audit 11).

### Sitting 7: what a TestFlight build the owner can hold needs

What the workflow does (`.github/workflows/testflight.yml`, run by hand only, untouched this sitting):
1. It stops, before building, if any of the three secrets is missing.
2. It generates the project, then archives Release for `generic/platform=iOS` with automatic signing through the API key. The build number is the run number; the version is `MARKETING_VERSION` 1.0 from `project.yml`.
3. It exports with `ExportOptions.plist` (app-store-connect, upload, team R4UBQGZ5K9), which uploads to App Store Connect.
4. It deletes the key.

Needed from the owner:
1. A **team** App Store Connect API key with the **Admin** role, as three repository secrets: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`. The steps are in sitting 4, "TestFlight lane".
2. The app record in App Store Connect (bundle ID `org.artificial-minds.app`, name Artificial Minds), unless it exists.
3. The final app icon (1024 by 1024, no transparency). The stand-in is the website's brain drawing on white. (Since 31 December 2026 it is Gloss: see "The app icon is Gloss".)
4. Then: Actions, TestFlight, Run workflow. The build appears in TestFlight after Apple's processing (internal testers need no review).

Already in place:
- `ITSAppUsesNonExemptEncryption` NO (export compliance).
- `UILaunchScreen`: a plain white launch, which matches the app's first frame.
- Version 1.0, with the build number from the run.
- The privacy manifest.
- The privacy policy URL is live.

Not yet done:
- The test switches (`-uiTesting…`) are not fenced with `#if DEBUG` (audit 23, low).
- The workflow uploads `archive.log` and `export.log` as public artifacts (audit 25): read one before sharing the repository's runs widely.
- No archive has ever been tried: the first run is also the first check of signing, the App Group and the widget's registration.

### Sitting 7: the owner's decisions (final)

1. **The iPhone Duo keeps Apple's own side rail (option A).** No longer provisional.
2. **"Send a message" opens the About page's form in Safari.** Final. The privacy label stays "Data Not Collected" (version 1 counts no visits, the owner's decision of 15 December 2026; "Data Not Linked to You" is kept in APP-PRIVACY.md, section D, for the release that turns counting on). On a device the row opens Safari whatever the counting line says; test builds open nothing (BuildFlags' `openMessageForm`). The app's own form (`MessageView`) stays in the code behind `Provisional.messageRoute = .inApp`, unused.
3. **The brain drawing was the app icon** until Astra's paper brain on red, and since 31 December 2026 it is Gloss (see "The app icon is Gloss"). At that time: approved. The icon set was checked: light, dark and tinted, each 1024 by 1024 RGB with no alpha, in one single-size set (`App/Resources/Assets.xcassets/AppIcon.appiconset`). The dark one is the drawing in light lines on black; the tinted one is grey lines on black, which the system tints. Apple forbids transparency in the light icon only; none of the three has an alpha channel.

**TestFlight, checked against the workflow:**
- Bundle IDs: `org.artificial-minds.app` and `org.artificial-minds.app.widget`.
- Team: R4UBQGZ5K9, automatic signing.
- App Group `group.org.artificial-minds.shared` in both entitlement files; the associated domain is in the app's.
- Version 1.0 for both targets; the build number is the workflow's run number, passed as `CURRENT_PROJECT_VERSION` to both.
- `ITSAppUsesNonExemptEncryption` is NO.
- Export: `app-store-connect`, `upload`.

**Still needed from the owner before the first run:** the app record in App Store Connect (My Apps, New App: iOS, name Artificial Minds, bundle ID `org.artificial-minds.app`; the API cannot create it, and the upload fails without it), and the current agreements accepted under Business.

### Sitting 7: runs

- **CI 48693224362:** the build failed on one line ("ambiguous use of init(name:priority:operation:)": the Spotlight report closure returned the Task). Fixed.
- **CI 48695171127: green on iPhone and iPad.** The Duo failed only `testSpotlight`, because it asked Spotlight's process before it ran (kAXErrorServerNotFound); fixed in the next push. The Duo job is continue-on-error. Seen in this run:
  - Search in the new layout: "2a Where the Light Begins", its context in small capitals, the matched heading, and "1 result" and Clear inside the field.
  - Settings with 29 MB and 44 MB.
  - Send a message opening Safari.
- **Spotlight: built, not shown working.** The app's trace says "spotlight: indexed 188 items": Core Spotlight accepted every item. The simulator's home-screen search, given the essay's exact title, showed only web results and Siri suggestions, with no app section. The app's own `CSSearchQuery` never reported back within 30 s. Showing Spotlight results needs a signed build on a device (TestFlight). No more CI time goes into it; check it by hand on the first TestFlight build.
- **TestFlight 48699202939, 48699435808, 48699836452:** Apple answered 401. The new key-check step (`tools/asc-key-check.py`, which prints facts and never a value) shows the key and Key ID are well formed, but `ASC_ISSUER_ID` holds 10 characters with no hyphens where Apple's Issuer ID is a 36-character UUID. The owner must paste the Issuer ID from Users and Access, Integrations, App Store Connect API. The workflow now trims pasted secrets, lower-cases the issuer, and stops within a minute when Apple refuses the key.
- **CI 48699436712: green on all three devices**, and the new Release build for a device (unsigned, what the TestFlight archive compiles) passed. The Duo's Spotlight test no longer fails. The first reader fix was wrong: the rule crossed the picture.
- **CI 48704051355: green on all three devices.** The reader now sits under its bar as in the mock: the rule is right under the bar, and the companion line right under the rule. Seam: iPhone 0.2 points; Duo 24 (the cover's title, which fades over the page there). "This did not load." comes 8 s after opening with every request failing, and the shot now shows it.

Pictures (`/home/claude/app/shots-sitting-7/pairs/`; all screenshots of the last runs are in `../app/`):
- `OVERVIEW-1-reader-under-its-bar.png`: the mock, the reader at the start and at the end of this sitting, and the failed state.
- `OVERVIEW-2-search-concordance.png`: the mock, the old search, and the new search in the website's layout.
- `OVERVIEW-3-settings-offline-bars.png`: Settings with the measured sizes, the offline line with Keep for offline, the bare bar icons with the hairline, and Send a message in Safari.

Left, in priority order, for sitting 8:
1. TestFlight: the owner fixes `ASC_ISSUER_ID`, then run the workflow and fix whatever signing says.
2. On the first TestFlight build, check what CI cannot: Spotlight, the widget on a home screen, the App Group, and Safari's About page.
3. Offline Home and Latest: set back the pieces not kept, and show Continue reading (the mock's).
4. The iPad's open band in the list: check its red line.
5. Fence the test switches with `#if DEBUG` (audit 23).

## Sitting 8 (11 December 2026)

1. **Search content: the app already gives the website's answers.** The website's own `search.js`, run in node on the live `search-index.json`, finds:
   - "thermostat": 1 line (the Thermostat heading in Where the Light Begins);
   - "toddler": 8 lines on 4 pages;
   - "consciousness": 22 lines.

   AMCore gives the same. The mock's four "thermostat" sentences come from the mock's rebuilt experiment, which is not on the live site; the live index has the word twice.
   - The full index (670 KB, format 2) is bundled as `Starter/search-index.json`, now refreshed from the live file (the privacy page's sentences had changed). It is refreshed from the site with the app's other files when online (`AppModel.baseExtra`), which is existing machinery.
   - The website's next file adds `x` and `xh` to every page. `SearchIndexNextTests` decodes the real next file (`Fixtures/search-index-next.json`) and gets identical answers for 7 queries: the fields are ignored.
   - Landing: a row's link is the website's (`id:~:text=…`). The reader loads the page with that fragment, so WebKit scrolls to the element and marks the text. A bare `:~:text=` link goes through reader.js `find`. The UI test now searches "toddler", taps the first sentence and takes the landing (`04-search-landed`), with its trace.
2. **Bars, decided for consistency with the mock:** the tab screens have bare icons and a hairline (as the mock's). The reader keeps the system's capsules: the mock's reader has Back in one soft white pill and the three tools in another over the page, which iOS 27's grouped glass draws. This reverses sitting 5's bare reader icons.
3. **The keyboard's "Speed up your typing" sheet:** CI marks it seen on each simulator before the tests (`DidShowContinuousPathIntroduction`). On a device it is the system's one-time sheet, shown once in whichever app first opens the keyboard. An app cannot turn it off.
4. **Safari's black screen:** the address answers 200, and the app's link is right (`about.html#write-h`). The test now waits up to 40 s for Safari's web view and records Safari's address and buttons. This tells a slow first launch of Safari in the simulator apart from a wrong link.
5. **Offline set-back and Continue reading** are built (LatestView, HomeView). The offline screenshots show no set-back because that test keeps everything first. They are not missing.
6. **The top of every page, as the owner asked (this overrides the mock):**
   - No line: the reader's black rule is gone. The page's running head, and the hairline under it, are hidden.
   - No space: the page starts at its first element under the bar.
   - The line that says what a page belongs to moves after the date line in small capitals (`.am-belongs`, .82rem, #666, .7em above). On a page with no date line it goes to the end of the title's block, or after the line under the title.
   - The work is done in the reader's layer only (`Contract/reader.js` `tidyTop`, `Contract/reader.css`). The experiment screen, which has no bridge, gets the same function, taken from reader.js between the `am-top` markers.
   - Pages with such a line today:
     - 2a, "Companion to Artificial Minds and the Law": after the standfirst;
     - 2b, "A companion to Can Artificial Minds Feel? Search Me.": after "Updated Dec 2026", the only page with a date line;
     - 6a, "Companion to How Attention Works in a Transformer": after the subtitle;
     - 6b, "A companion to Who Killed Aldous Finch?": after its byline;
     - 7, "A reading list for the age of AI": at the end of the head;
     - the five experiments, whose "← Can artificial minds feel? Search me." becomes "From the essay Can artificial minds feel? Search me." (draft words) after the lede.
   - Checked in a browser on the live pages (before and after) for 2a, 2b, 6a, 6b, 7, 3 and three experiments. The gallery's story page (stillpoint.html) never shows in the reader: the app routes it to the native Gallery tab.
   - Known cost: the cover's predicted title and picture (Starter/covers.json) were measured with the running head present. On the essays that had one, the cover now glides up by that height (about 60 points) at the hand-over. Re-measuring the covers is a 1.1 tidy.
7. **Run 48711485381:** the iPad is green. The iPhone failed only `testSettingsAndMessage`, on the note that listed Safari's buttons (they changed during the query); fixed. Seen:
   - the law essay, 6b and an experiment with no line and no space at the top, and the companion line after the date (`pairs/S8-top-of-page-iphone.png`, `S8-top-of-page-ipad.png`);
   - search: the "toddler" sentences with bold words, and "8 results" in the field.
   - Found there: 6b ran to the screen's edges. Since sitting 1, reader.css had set every body's side padding to `--am-side` (0), and 6b keeps its 16-point margins on the body. Fixed: the rule applies only when the app covers a side edge (`html[data-am-side]`).
   - The search landing in that run opened the first line, which is at the page's top anyway. The landing code did not handle the text link's `prefix-,` form, and an id before `:~:`. Fixed: reader.js `find` gets the start words. The test now taps the third line.
8. **TestFlight 48716542520:** stopped at the key check (401). `ASC_KEY_ID` still holds the 36-character Issuer ID. The owner's update has not reached the repository secret.
9. **Run 48716814620 (376a8ac): green on iPhone, iPad and Duo.**
   - 6b keeps its margins.
   - The search landing opened the toddler essay at its top: the link "On that measure the toddler…" carries the prefix "On that measure the", and only "toddler" was searched, which matched the first paragraph. Fixed: reader.js `find` looks first for the prefix and start words in their order, then for every word anywhere.
   - **About in Safari:** the test's screenshot shows Safari with the address `artificial-minds.org` and its loading bar, and a web view exists. The black and white screens were Safari still loading on a fresh simulator, not our link (the link answers 200).

### Sitting 8: screen-by-screen against the mock (iPhone 402, iPad 820, Duo 382); the owner's words override the mock

| Screen | Device | Difference | Fixed, or why not |
|---|---|---|---|
| Reader top | all | Black rule, running head, hairline, white band, companion line at the top | Fixed: none of them; the companion line comes after the date (the owner's request) |
| Reader bar | all | Mock: Back and the tools in soft white pills; app: bare icons | Fixed: the system's grouped capsules, as the mock draws |
| Tab bars | all | Mock: bare Settings and Search icons with a hairline; app: glass circles | Fixed: bare icons and a hairline |
| Reader failed | Duo | Three-line cover title ran into "This did not load." | Fixed: the message follows the title's height |
| Reader cover | iPhone, iPad | The cover glides about 60 points at the hand-over, because the covers were measured with the running head | Not fixed: re-measure covers.json (1.1) |
| Reader on iPad | iPad | Mock: Contents open as a left column at 820; app: Contents behind its button | Not done: a design addition, about half a day |
| Search | all | Mock: four "thermostat" sentences; app: one heading | Not a fault: the website's own search finds one line; the mock's sentences are from a rebuilt experiment that is not live |
| Search | all | Keyboard tip sheet over the results | Fixed in CI (marked seen); on a device it is the system's once-only sheet |
| Search | iPad | A small form sheet over the keyboard | Fixed: a full page (`presentationSizing(.page)`) |
| Experiments list | all | Mock: "Next" and each experiment's length | Not done: the lengths come from the mock's rebuilt experiments, not the live site |
| Experiment page | all | "← Can artificial minds feel? Search me." above the picture | Fixed: "From the essay …" after the lede (draft words) |
| Settings | all | Gallery size blank; essays 4.8 MB | Fixed: measured, 44 MB and 29 MB |
| Offline | all | Mock's "Keep for offline" link | Fixed. Set-back and Continue reading were already built; the tests keep everything first, so nothing shows set back |
| Viewer | all | Mock at picture 1; app at Today's picture | Not a fault: the test opens Today's picture |
| Tab labels, Latest text | iPhone | Labels smaller; text about 5% larger | The system's sizes; kept |
| Duo rail | Duo | Icons only | The owner's decision (A) |
| Send a message | all | Opens Safari | The owner's decision |
10. **Search landing, proven (run 48726221222, green on all three devices).** The website's link reached the reader encoded twice: `URLComponents.fragment` encoded its `%20` again. So reader.js was asked for one word, and the first "toddler" on the page won. Fixed: the link is set with `percentEncodedFragment` when it is valid as it stands, and the reader decodes until the text stops changing. The trace now says "find 4 words", and the essay opens scrolled to "On that measure the toddler wins by a mile." (`pairs/S8-search-landed-iphone.png`).

Pictures for sitting 8 (`/home/claude/app/shots-sitting-7/pairs/`):
- `S8-top-of-page-iphone.png`: the law essay before and after, 6b, and an experiment before and after;
- `S8-top-of-page-ipad.png` and `S8-top-of-page-duo.png`;
- `S8-search-landed-iphone.png`.

Left:
- TestFlight waits on `ASC_KEY_ID`. The check step last saw 36 characters, the Issuer ID.
- The iPad's Contents column (a design addition).
- Re-measuring the covers.
- `#if DEBUG` for the test switches.

## Sitting 9 (11 December 2026)

1. **Covers re-measured.** `tools/measure-covers.mjs` measures in WebKit on the live pages as the reader shows them (reader.css, the chrome rules and `tidyTop` applied, `--am-top` 0, text at 1), at 17 widths from 320 to 1180, and writes `Starter/covers.json`. It replaces the mock's measures, which were taken with the running head. Checked against the seams the app itself traced: law essay title 259.0 against 259.1 on the iPhone, and 424.1 against 424.4 on the iPad. The old file's widths were also out of order, which broke the interpolation between them; the new file is sorted.
2. **Test switches only in Debug:** `App/Support/TestSwitch.swift`. Every `-uiTesting…` name exists only under `#if DEBUG`; Release has constants set to false. The CI Release build for a device (the TestFlight archive's compile) now fails if `strings` finds "-uiTesting" in the binary.
3. **iPad Contents column, as the mock:** on an iPad at a regular width of 700 points or more, a page with Contents opens with the Contents column at its left (30 percent of the window, 240 to 320 points), with a hairline and a close button. The Contents button opens and closes it. Elsewhere it stays the sheet.

### Sitting 9: result (run 48754412722, abd2ae6: green on iPhone, iPad and Duo)

- **Cover.** Cover frame against page frame for the law essay (`pairs/S9-cover-frame-pairs.png`): the hero picture sits at the same place on all three devices. Title seams from the traces: iPhone 0.1 points, iPad 0.3. On the Duo the trace says 23.9 points, because the page's "head" message is sent before the Duo's 24-point top inset arrives. The page then moves down by that inset to where the cover predicted. Left: on the Duo the cover's title is drawn larger than the page's; the hero is right.
- **Release.** The CI Release build for a device succeeds, and "Release binary holds no test switch."
- **iPad Contents column, matching the mock** (`pairs/S9-ipad-reader-contents-column.png`). What it took, for later:
  - An HStack round the reader moved the page's top inset and broke the seam; the column must be a leading `safeAreaInset`.
  - The reader takes a leading safe-area inset to mean the system's bars stand on a side edge; the column's own width must be subtracted.
  - Whether the column fits must be measured outside its inset. Measured inside, the column shrank the width under 700, closed, opened again, for ever. That kept the iPad's main thread busy and hung two runs at the 55-minute limit.

## Sitting 10 (11 December 2026): the cover's title set as the page sets it

- **Done:**
  - The cover's title is now drawn by `App/Reader/CoverTitle.swift` (a UILabel) with the page's own font size, CSS line height, letter spacing, centring and `text-wrap: balance`. The baseline offset is chosen so each line's glyphs sit where CSS puts them.
  - `tools/measure-covers.mjs` stores those values per width, including 574 (the iPad beside its Contents column) and the Duo's narrow widths.
  - reader.js sends the title's content box and its line tops, and says again where the title is when the bars' inset arrives late. The app skips a title position taken before that inset (the Duo).
- **CI:** runs 48763671516 and 48769367170 are green on all three devices.
- **Traces: the page's line tops against the cover's computed line tops, in points:**

| Essay | Device | Page lines | Cover lines | Largest gap |
|---|---|---|---|---|
| Law (2 lines) | iPhone | 369.6, 408.5 | 369.9, 408.8 | 0.3 |
| Law (1 line, column) | iPad | 440.2 | 440.7 | 0.5 |
| Law (2 lines) | Duo | 266.0, 304.9 | 266.4, 305.3 | 0.4 |
| 6b (subtitle, 2 lines) | iPhone | 412.2, 451.0 | 412.6, 451.5 | 0.5 |
| 6b (2 lines) | iPad | 498.5, 537.3 | 498.9, 537.8 | 0.5 |
| 6b (3 lines) | Duo | 306.8, 345.7, 384.6 | 307.3, 346.2, 385.1 | 0.5 |
| A Likely Story (1 line) | iPhone | 374.0 | 374.8 | 0.8 |
| A Likely Story (1 line) | iPad | 442.5 | 443.1 | 0.6 |
| A Likely Story (1 line) | Duo | 270.7 | 271.5 | 0.8 |

- **The pixels, law essay (`pairs/S10-cover-title-overlay.png`, cover frame and first page frame at 50 percent, and their difference):**
  - The hero is identical on all three devices.
  - The Duo's title agrees within about 0.2 points.
  - On the iPhone the drawn cover title sits about 19.4 points below the page's, though the computed line tops agree. 19.4 is half a line height (38.9 / 2). That points to UILabel centring its text vertically in a frame taller than the text it laid out. The likely cause: UIKit's Iowan line breaking or line count differs from the height `CoverTitle` computes.
  - The iPad's difference image is not clean enough to read to a point.
- **Not done; the next small job (not run, because of the two-run bound):** draw the title from the top, not in a UILabel, so a mismatch in line count can never shift it. That means a UIView whose `draw(_:)` calls `attributed().draw(with:options: .usesLineFragmentOrigin)` in its bounds, with the frame height taken from the same layout. Then check the iPhone frame again.

## Sitting 11 (11 December 2026): the cover's title drawn from the top

- **The change:** `CoverTitle` now draws with `NSAttributedString.draw(with:options: .usesLineFragmentOrigin)` in a plain UIView, the same layout that counts the lines. The iPhone's half-line drop is gone: the cover and the page now break the law essay's title in the same places on every device.
- **Run 48775563883: green on iPhone, iPad and Duo.** Pixels, law essay, cover frame against page frame with the status bar masked (`pairs/S11-cover-title-overlay.png`, the title areas at 2x underneath):
  - iPhone: the cover's first ink row is 5.3 points above the page's.
  - iPad: 5.0 points above.
  - Duo: not read cleanly (the crop window missed the first line).
- **What the numbers say:** Iowan Old Style's ascent plus descent is 1.35 em. The baseline offset the code sets, (line height − 1.35 × size) / 2, is −4.85 points on the iPhone (36 / 38.9) and −5.0 on the iPad (37.1 / 40.1). Those equal the measured gaps. So `draw(with:)` does not apply `.baselineOffset`, which UILabel did (the Duo matched within 0.2 points with UILabel in sitting 10).
- **The fix, not run (the sitting's bound was one run):** in `TitleView.draw`, drop the baseline-offset attribute and translate the drawing down by (1.35 × size − line height) / 2, computed from the font as (ascender − descender − line height) / 2. Expected result: within about 0.5 points on iPhone and iPad.

## Sitting 12 (11 December 2026): the cover's title, within a point

- **The change:** `CoverTitle` draws with no `.baselineOffset` and moves the drawing down by ((ascender − descender) − line height) / 2. Its frame leaves room for the last line's descenders. The UI test now takes the cover of 6b and of A Likely Story 0.4 s after the tap.
- **CI 48781544718: green on iPhone, iPad and Duo.**
- **First-line ink top, cover against page, in points, from the pixels** (`pairs/S12-cover-title-overlay.png`, title areas at 2x, status bar masked; the Duo's screenshots are 466 points wide, not 382 as the earlier crops assumed):

| Essay | iPhone | iPad | Duo |
|---|---|---|---|
| Law (frame 3 of the hand-over) | −0.3 | +0.5 | −0.2 |
| 6b, 2 or 3 lines (0.4 s frame) | 0.0 | 0.0 | −0.2 (3rd line) |
| A Likely Story, 1 line (0.4 s frame) | +0.3 | **+4.0** | +0.2 |

- **iPad, A Likely Story:** in that frame the cover also shows a different crop of the hero, and the Contents column is still sliding in. So the cover was laid out for a wider web view at that instant. The trace taken at the hand-over has the cover 0.6 points from the page. Not proven in pixels at the hand-over moment; the law essay's iPad hand-over frame is +0.5.

### TestFlight attempts, 11 December 2026 (after the owner fixed ASC_KEY_ID)

- **Runs 48799162774, 48802705245, 48803624218:** the key check passes.
  - ASC_KEY_ID has 10 characters, ASC_ISSUER_ID is a 36-character UUID, and the .p8 reads cleanly.
  - The App Store Connect API answers 200 for apps (one record exists for org.artificial-minds.app), bundle IDs, certificates, profiles and users. Only an Admin key can read users, so this key has the access signing needs.
- **The archive still fails:** xcodebuild's own login to Apple (`/xcbuild/.../listTeams.action`) answers 401 "Authentication failed". Then: "No profiles for 'org.artificial-minds.app' were found".
- **Open:**
  - (1) Agreements to accept: the Program License Agreement on developer.apple.com, and the agreements under Business in App Store Connect.
  - (2) Or sign without xcodebuild's login: create the distribution certificate and the App Store profiles through the REST API, which works, and archive with manual signing.
- **The archive step's arguments were checked and are right:** an absolute key path, the file written with a final newline (the API accepts the same file), the Key ID and Issuer ID not swapped, `-allowProvisioningUpdates` present.
- **Way (2) is ready:** `.github/workflows/testflight-api.yml` (dispatch only) and `tools/asc-signing.py`.
  - Mode `check` reads the account and creates nothing.
  - Mode `upload` does the following:
    1. Makes the certificate's private key inside the run.
    2. Creates one Apple Distribution certificate. It stops rather than revoke anything if the team has 3 already.
    3. Creates one App Store profile per bundle ID. The ids are written to `created.json` at once.
    4. Imports the certificate into a temporary keychain.
    5. Archives with manual signing, through `PROVISIONING_PROFILE_SPECIFIER: $(AM_APP_PROFILE)` and `$(AM_WIDGET_PROFILE)` in project.yml, which are empty in every other build.
    6. Exports, and uploads with `altool` and the API key.
    7. Always, even after a failure: deletes those profiles, revokes that certificate, and deletes the keychain.
  - Never dispatched in `upload` mode.
- **Check run 48809953908 found what the owner must register first (in the developer portal, Certificates, Identifiers & Profiles):**
  - `org.artificial-minds.app` (id X4F2W5BKSX) has only In-App Purchase. It needs App Groups, with `group.org.artificial-minds.shared` assigned, and Associated Domains.
  - `org.artificial-minds.app.widget` is not registered. It needs registering with App Groups and the same group.
  - The App Group `group.org.artificial-minds.shared` must exist under Identifiers, App Groups.
- **First TestFlight upload, run 48824741153: passed.** Version 1.0, build 7, uploaded with no errors. Cleanup (HTTP 204 each): deleted profiles NFHX532Y7G and WGJCX63F94, revoked certificate 848ND88RJ8. The earlier upload dispatch 48820907080 never got a runner, so it created nothing. The run's public log printed the certificate's name, which carries the account holder's name; the script now prints ids only.

## Sitting 13 (11 December 2026): Astra's icons, the website's card look, today's site, the reader sweep

- **Icons:** green at 564374d (run 48856300666).
  - `App/Resources/Assets.xcassets/Icons`: 28 template images, copied byte for byte from Astra's 32, 64 and 128 px files by `tools/icons-import.py`. `InkIcon` draws them in boxes of a set point size. In the tab bar and in menus, UIKit draws an image at its own size, so the icon is drawn once at 28 or 24 points (`InkIcon.uiImage`).
  - Tabs: Home, Latest, Gallery and Experiments, with their "current" drawings when selected, tinted red.
  - Settings, Search, the reader's Back (`am-back-short`), Contents, Share and its overflow menu (`am-menu`, which Astra maps to overflow; `am-more-options` is her native-sharing icon), Close, the viewer's i, arrows and position marker, chevrons, and the opens-outside icon on Send a message.
  - Left on the system's: the menus' own row layout, the share sheet, and the system's Done buttons. "Try again" has no icon, so none was added. The widget shows no icon.
- **Cards** (from cards-wip):
  - The Experiments tab: "From the essay" as the menu's short card, then "The five experiments" as the website's cards in 2, 3 or 5 columns.
  - Home's "Also in this project" as the short card.
  - Values come from menu-short.css and the `.xc` rules. The card drawings are bundled (`tools/bundle-cards.py`).
- **Today's site:**
  - The search index is the live one; its new `x`/`xh` links are ported (`SearchIndex.Landing`). The 446 queries were regenerated with today's search.js and all equal the website's answers.
  - Reader layer: the home link is known by its address now that its "←" is a picture. The site's share button and panel are hidden.
  - The viewer's Share uses the system sheet with a `SharePreview` (the picture and its title), and the artist's name goes with the message.
  - The cover measurements did not move.

### Reader sweep D (ROUND1.md): verified, fixed or left

| Item | Verified | Result |
|---|---|---|
| F01 6a title cut, line on the manor | yes (WebKit) | Fixed: tidyTop moves the line out of any clipping or absolutely placed box, lined up with the text column |
| F02 c03 card 1 mirrored | no: the simulator shows card 1 the right way round (run 48781544718) | Left: Linux WebKit only |
| F03 "A&text=B" links | yes | Fixed: only the first directive is read |
| F04 home link moved into the line | yes | Fixed: the link is known by its address; am-hide children are skipped |
| F05 page 7 has no main | yes | Fixed: article() is main, else the only article, else the body |
| F06 the mark on a figure or table; a foreign prefix | yes | Fixed: the innermost block is marked (td, th and figcaption included); the prefix is dropped when the phrase is not found |
| F07 wide content at the largest text | yes | Fixed by scrolling sideways: each box that sticks out scrolls inside itself (`.am-wide`). Law at 1024 and 4 at 390 are clean. Left: 6b's Figure 5 clips its own text vertically in fixed-height boxes (site) |
| F08 page 7 pop-up under the bar | yes | Fixed: `.modal` is padded by the bar's height |
| F09 jumps under the bar | yes | Fixed: scroll padding = the real bar + 12 |
| F10 px-sized text | yes | Left, site change: page 7's title, standfirst, box and numbers, 6b's title, and page 5's chat labels are set in px |
| F11 experiments have no text size | yes | Fixed: the root size times the reader's factor |
| F12 targets under 44 pt | yes | Can be done from the app: Contents rows (44 already in the app's own sheet), the companion line's link (padding added). Site changes: 2b's map tiles, grammar-trap buttons, 9's mini links, 8 and 4's buttons, 7's chips, About's LinkedIn icon |
| F13 no app.json; stale hashes | yes | Fixed: `tools/refresh-hashes.py` sets the bundled index to today's bytes. The 404 for app.json is silent and falls back to the bundle; nothing shows |
| P01 7's line far from the title | yes | Left (cosmetic) |
| P02 experiments' first gap; no space under the line | partly | The space under the line is fixed; the gap is the site's |
| P03 Privacy and About lose their links | yes | Fixed: only the home link is hidden, not its whole line |
| P04 bundle stale | yes | Fixed: today's pages, Home's pictures, and the site's own -600w copies |
| P05 to P08 | n/a | Left: script-filled link; sticky cards not checked; SVG labels (site); a clock (not a defect) |

### Testers A, B, C: my part (reader and loading), on sitting-13 at 41826f8

| Item | Verified | Result |
|---|---|---|
| A02 text under the status bar; A03 text under the floating controls in landscape | yes (A's shots) | Fixed: a paper band under the live top safe area (status bar, plus the bar when shown), with a 10-point fade and no line. Rotation-proof. Not yet seen on a simulator |
| A06 cover jump on the SE | build 7 only | Settled since sitting 9: covers measured on today's pages at 25 widths, 375 and 320 included |
| A07 orphan "Law" | yes | Fixed: `text-wrap: balance` on the moved line |
| A01, A04, A05, A10, A11 | n/a | The second fixer's area. My d605c8a already holds A04, A05, A10, A11 (told the coordinator), plus a UI test for A01 |
| B-01, B-02 place lost on a turn or a column change | yes (code: offset kept) | Fixed: reader.js keeps the place by content (path and fraction) on every width change |
| B-03 white area after a Contents jump on the 13-inch | no | Left: to check on the next run |
| B-04 no bar after a search landing; Escape does nothing | yes (a jump hides the bars) | Fixed: a jump does not hide the bars; at the top they always show; Escape goes back |
| B-05 Share does nothing on iPad | yes (code: ShareLink in a hidden-background toolbar group) | Fixed: Share presents the share sheet as a sheet |
| B-13 experiment off centre on the 13-inch | partly | The line's gap is fixed; the centring is the site's page |
| B-18 essay text at AX3 | no | A trace and a screenshot at AX3 (`testReaderAtAX3`); the factor is capped at 1.35 by design |
| B-23, C-02 experiments blank | yes (no states) | Fixed: the spinner after 2.5 s; "This did not load." and "Try again" on a failure or after 40 s. The 10-second blank online: the first load of an uncached page; the spinner now shows it |
| B-25, C-14 About's sentence | yes: the reader layer wrote it (sitting 7) | Fixed: the sentence is gone; About's write section (heading, form) is hidden in the reader, and its heading is no longer offered in Contents |
| C-01 universal links | yes (no file on the site) | File ready: `Website/apple-app-site-association` (`tools/aasa.py`), listing exactly the app's pages, their old and moved addresses, Home and `/site-map/site-map.html#q=*`. Everything else stays with Safari. Routes: essay → reader; chapter anchor → reader at the anchor; stillpoint.html → Gallery tab; collection.html → Gallery, `#id` → that picture's viewer; experiment → experiment screen; moved or earlier address → the piece; Home → Home; `#q=` or `?q=` → search. An address not listed never opens the app. Not verifiable in CI: needs a signed build, with the file live |
| C-03 cover for good after the network returns | yes (no time limit) | Fixed: after 40 s, "This did not load." and "Try again" |
| C-04 first visit's Try again does not recover | yes | Cause: the site has no app.json (1.1). A Release build always bundles the index, so this screen appears only under the test switch. Left |
| C-08 no offline line on a dead network | yes (only NWPath) | Fixed: a failed page or experiment marks the app offline and asks the site every 5 s |
| C-09 no sign of loading | yes (a linear bar drawn as a still rule) | Fixed: a spinning indicator |
| C-10 share header | yes | Fixed for the reader and experiments: LPLinkMetadata with the title and the piece's picture. The viewer already uses a SharePreview with the picture and the title (cf22332) |

Strings used for these states, all already in the app: "This did not load.", "Try again", "No connection. What is kept still opens.", "Keep for offline". No new words.
- **Universal links:** the website serves `/.well-known/apple-app-site-association` since site commit 911cdfd. Its bytes equal `Website/apple-app-site-association` (sha256 starting 0538c30a). GitHub Pages serves it without a file extension. If links do not open the app on the next signed build, check this file's Content-Type first.
- **Main moved to 918eb44**, green on iPhone, iPad and Duo (run 48899360541). Seen in that run: The Mirror Search drawn on the Duo after 8 s; 6b without the test switch shows a spinner, not a white page; the reader at AX3 uses its full 1.35; a search landing on the iPad keeps Back and the bar. The iPad still showed The Mirror Search and 6b loading at 8 to 9 s. 5ba548d shows a page once it is parsed instead of waiting for every picture.

## Sitting 14 (12 December 2026)

Branch `sitting-14`, cut from `sitting-13` at 58a6d11. `main` stays at 918eb44 until this branch is green on three devices.

### Task 1: what the 8 to 9 s were, and the fix

- **Seen first (run 48909812020, 5ba548d):** iPad green, but The Mirror Search was still all white 8 s after the tap and 6b still showed its cover and spinner 9 s after the tap (screenshots `ipad-22`, `ipad-23`). 5ba548d alone did not fix it.
- **Cause, from the code and the live site:**
  1. Only the law essay was bundled. Every other page, and every picture it loads, came from the network on its first open.
  2. Every page on the live site differed from the bundled index's hash (the site republished; 17 of 17 at 01:20 UTC). A page whose hash is not in the store was fetched twice (the page, then the `?h=` retry that skips the CDN's cache), on every open, for ever, because 1.0 never gets a new index (review R-06).
  3. The reader waited for every picture (`didFinish`), or `ready` + 3 s since 5ba548d, and the cover then waited up to 1.5 s more for the head.
  4. Both screens kept the web view at opacity 0.011 until loaded. WebKit can leave such a view unpainted; the iPad's Mirror Search shot is a white page with no spinner, which fits a page loaded but not drawn.
  5. Each web view had its own data store, so WebKit's processes and the rule list were set up at the tap.
- **Fix:**
  1. `Pages/` (app target only; the widget does not carry it): every live essay and experiment, About and Privacy, with every file they load (pictures at every srcset size, style sheets, fonts): 471 files, 30.5 MB. Made by `tools/bundle-pages.py` from the synced site copy; it also sets each piece's `hash` and `bytes` in `Starter/app.json` to the bundled bytes.
  2. AMCore `Fetcher` has a read-only bundle tier (`BundledFile`, from `Pages/manifest.json`): a file the app carries with the index's hash (or a file with no hash) is served from the app at once, never copied into the store, never dropped by the keep loop, and never fetched by it (`Fetcher.carries`).
  3. A kept or carried copy of a page whose newer hash the device lacks answers at once, and the network is asked behind it, at most every 10 minutes per address (`revalidate`). No page waits on the network when any copy is on the device.
  4. Web views are never hidden by opacity: the reader's cover (paper over the whole web view) hides the page while WebKit draws it underneath; an experiment is white with the spinner over it.
  5. The reader shows the page 0.8 s after `ready` at the latest (was 3 s).
  6. One shared non-persistent data store; `SiteWebView.prewarm()` at launch starts WebKit's process and compiles the rule list.
  7. Timed traces: every line carries the milliseconds since the open (`AppModel.traceOpen`); the scheme handler says where each file came from (app, store, kept copy, network) and how long it took. `-uiTestingTrace` turns the trace on without what `-uiTesting` also does (Home's motions stop after 8 s), so the app can be timed as the owner sees it.
- **Proof:** `testFirstPaintTimes`, on a fresh launch, with and without the test switch, The Mirror Search and 6b, the time from the tap measured by the test, a screenshot 1 s after each tap. Results below.

### Task 4: the bundle refreshed from the synced site (site-new = live, site commit 911cdfd, 01:25 UTC)

- `tools/refresh-hashes.py`, `tools/bundle-files.py` (Home's pictures, the gallery's small copies, the law essay), `tools/bundle-cards.py` (16 drawings), then `tools/bundle-pages.py` (every page). Page bytes equal the live site's (checked on The Mirror Search and 6b: identical SHA-256).
- Search: the site's `search-index.json` is byte-for-byte the bundled one and the test fixture. The expected answers, regenerated with the site's `search.js` (`AMCore/Tests/tools/search-expected.mjs`), equal the fixture: **446 of 446 queries equal**; `swift test` passes all 91 AMCore tests (SearchParityTests included; 3 new in BundleTierTests).
- Covers re-measured in WebKit (`tools/measure-covers.mjs`): only 6a's title moved (15 to 24 points: the site changed 6a); `Starter/covers.json` updated. Every other page within 0.0 points.
- **Decision for 1.0 (owner to know):** with no `app.json` on the site, the bundled index's hashes are the app's only ones, so the app shows the pages as bundled in this build. A later edit on the site reaches readers with the next build (or 1.1's `app.json`). The search index is not refreshed from the site either, so search results and the pages they land in always agree (review R-09: NOTES sitting 8 said otherwise; that was wrong).
- The toddler essay's Figure 11 (new card markup): `testToddlerFigure11` lands on it from search ("harness saves") and takes two screenshots.

### Testers' rows in my area, sitting 14 (commits 9d7087a, 39c2c36 and the next; proof in the run named under "Runs")

| Item | Verified | Result |
|---|---|---|
| A14, B-23, C-02 experiments blank | yes: run 48909812020, iPad, The Mirror Search white at 8 s | Fixed: the page comes from the app, the web view is never hidden, the spinner over a white page while waiting. Proof: `testFirstPaintTimes` |
| C-19 6b: cover 3 s, then white (animations running) | yes: same run, iPad, 6b still a spinner at 9 s | Fixed as above; the cover hides the page while WebKit draws it underneath. Proof: `testFirstPaintTimes` without the switch |
| B-03 white area after a Contents jump (13-inch) | partly: the code jumps with scrollTo and only nudged WebKit after the load | Fixed: WebKit is nudged to draw 0.15 s and 0.6 s after every jump; a jump asked before `ready` waits for it. Proof: `testContentsJumpFarDown` (page 8, "The final reply"; the CI iPad is 11-inch, not 13) |
| B-31 one frame of "← ARTIFICIAL MINDS" over a white gap | yes: the running head was hidden only when tidyTop ran at DOMContentLoaded; a long page can draw before | Fixed: `.runhead`, `nav.topnav`, `p.backnav` hidden by the document-start style (reader and experiments); tidyTop still moves the line they hold. The white gap was the hero not yet loaded: it is in the app now |
| C-23, D-F08 Canon book card: no bar, no Back | yes (918eb44 added "a tap brings the bars back") | Fixed further: reader.js watches the page's dialogs (`aria-modal`, `dialog[open]`) and shows the bars when one opens. Proof: `testCanonCardKeepsBack` |
| A13 More > Larger hides the bars | fixed in 918eb44 (text changes keep the bars) | Proved by `testLargerKeepsBars` (Larger twice, no scroll) |
| C-22 place saved as the reader reads | fixed in 918eb44 (written every 2 s) | Proved by `testPlaceKeptAfterQuitInReader` (scroll, quit in the reader, relaunch: Continue reading) |
| C-03 31 s, 40 s to an error | yes: 10 s per try, one retry, two GETs per stale page, a 40 s watchdog | Fixed: every page is in the app; 7 s to the first byte; "This did not load." with Try again after 15 s (was 40); a Try again or a Back is never counted as a failure (R-04) |
| B-18 essay text at AX3 | yes (run 48899360541: the factor reaches 1.35) | Left as designed: the essay's text grows to the page's ceiling (1.35, from the index); the app's own text follows Dynamic Type further. Owner's call if 1.35 is too little |

### Review of my line (REVIEW.txt, reader), sitting 14

| Item | Verified | Result |
|---|---|---|
| R-01 STOP page process dies: reload routed as a link | yes (code: `.reload` fell to the router) | Fixed: reloads and back-forward of own pages load; the crash count is reset by each finished load; a third crash in a row restarts the reader with its cover, or shows Try again in an experiment. Test hook `-uiTestingKillWebOnce` (Debug only) kills the process; `testReaderSurvivesProcessKill` |
| R-02 a second screen over the reader does nothing | yes (code: all covers on the root view) | Fixed: an experiment or picture opened from a page shows over the reader (ReaderStack presents `readerExperiment`, `readerPicture`); a reader link from an experiment closes it first; "From the essay" over its own essay just closes. `testLinksBetweenEssayAndExperiments` |
| R-03 cold-start link, widget, Spotlight dropped | yes (code: `guard let router`) | Fixed: kept as `pendingURL` and opened when the index is in |
| R-04 cancelled timers run on | yes | Fixed: each wait checks cancellation; a cancelled load is not a failure; only connection errors mark the app offline; no watchdog without a page |
| R-05 stale Back to Search | yes | Fixed: any route that does not open the reader forgets where Back returns |
| R-06 stale hashes: two GETs every open, 20 s on a dead network, keep loop again and again | yes (live site: 17 of 17 pages differed) | Fixed: pages carried in the app with the index's hash; a kept copy answers at once with the network asked behind it; the keep loop skips what the app carries |
| R-07 a turn leaves the page under the bar or a gap | yes (code: measured once) | Fixed: for 1 s after a size change, with the bars shown, the bar's bottom is measured again and sent to the page. Not yet seen in a screenshot |
| R-08 Share only once | yes (code: no completion handler, id = URL) | Fixed: the sheet clears itself when done; each share has a new id. `testShareTwice` |
| R-09 search index never refreshed | yes | Decided: not refreshed in 1.0, on purpose (search and the bundled pages agree); a kept file that does not read falls back to the bundled one |
| R-10 probe gives up, captive portal counts as online | yes | Fixed: probes with a growing pause (to 60 s) without end; online only on a 200 with an image type; probing again when the app comes back |
| R-11 landings on About and Privacy at the top | yes (code) | Fixed: the text link stays with `.sitePage`, and restore finds it without a piece. `testSearchLandsOnPrivacy` ("cookies") |
| R-12 the nudge saves a place | plausible | Fixed: reader.js ignores scrolls of 1.5 points or less |
| R-13 head and insets could ping-pong | yes (code) | Fixed: the insets are sent again once, then the head is taken |
| R-14 tidyTop could stop `ready` | yes | Fixed: try/catch round tidyTop and fitWide |
| R-15 no rule list, no blocking | yes | Fixed: no rule list, no page ("This did not load.") |
| R-16 a link to the open page pushes a copy | yes (AMCore test) | Fixed: `.samePage("")`, and a load of the page itself is cancelled. LinkRouterTests |
| R-17 timers outlive the attempt | yes | Fixed: tied to the attempt |
| R-18 Contents tap before ready lost | yes | Fixed: held until `ready` |
| R-19 find not re-run after fonts and pictures | not run | Left: pages and pictures now come from the app, so the layout settles before `ready` in most cases |
| R-20 Share waits on the picture | yes | Fixed: the picture only if it comes within 1 s |
| R-21 long pasted query | yes (code) | Fixed: the first 200 characters are searched |
| R-22 Escape in an experiment | yes | Fixed: Close has the cancel shortcut |
| R-23 the paper band's fade over the page's top | yes (code) | Fixed: the fade shows only once the page has scrolled |
| R-24 404 page in search results | yes | Fixed: the 404 page routes Home (LinkRouterTests) |
| R-25 store size on the main actor | yes | Left for the merge: fix-shell's `refreshKeptBytes` does it off the main actor |
| R-26 decodeURIComponent throws | yes | Fixed: try/catch |
| Website: `?q=` not in the links file | – | For the website (listed for the coordinator) |

### Runs of sitting 14

- **48914440217 (39c2c36): iPad green** (every journey, the new ones included); iPhone and Duo cancelled for the next push. The timed trace said what the 8 to 9 s are:
  - every file now came from the app in 1 to 27 ms (112 from the app, 2 from the network);
  - but the page's first request reached the app 4.6 s (The Mirror Search) and 6.5 s (6b) after the load was asked for, and `decide` (WebKit's first callback) came 1.9 to 3.7 s after the load;
  - a killed page process took 6.5 s to come back (`testReaderSurvivesProcessKill`).
  So the time is WebKit starting a page process for the site on CI's simulator, not the network and not the main thread. From the tap: The Mirror Search shown at 8.1 s with the switch and 5.7 s without; 6b at 9.3 s and 10.7 s.
- Also seen there: R-01 holds (after the kill the same reader reloads its page; one Back leaves); R-02 holds (The Mirror Search opens over essay 2a, Close returns to the essay); R-08 (Share twice: 2 of 2); R-11 (Privacy, "We do not use cookies.": found, 5 words); A13 (Larger twice, More still there); C-22 ("continue reading, A Likely Story" after a quit in the reader); B-03 (Back present after the far jump).
- **Fix for the process start (e6e6c38): warm web views.** One web view for essays and one for experiments are made at launch, fully set up (scheme handler, rule list), with a blank page of the site's own origin (`amsite://artificial-minds.org/`), so their process is running. An open takes one, installs its scripts and loads its page in the same process; a closed page's web view goes back with a blank page; a new spare is made 2 s after one is taken.
- **Claude Duet's core fixes, merged (12834fe, from `tests/core-all-fixes`):** an empty 200 never replaces a kept page (fd2fc99; kept with my `fetchAndKeep`, the catch serves the kept copy); `?q=` decodes "+" as a space; huge schema numbers refused and store names kept inside the store (2e2e8a6); gallery rows never negative or non-finite, a picture with no usable width is square (532fcf5, 5a57307); their edge, hostile-index and fuzz parity tests. No overlap with my fixes except the router file (different lines). Their workflow `core-edge-tests.yml` removed as its own comment asks. `swift test`: 115 tests, 0 failures.

### Reader sweep D2 (FINDINGS2.txt), sitting 14, commit 0f6e3fd

Checked here in Playwright WebKit on the synced site (`/tmp` script: reader.css, the chrome rules and reader.js as the reader injects them), at 390 and 1024: 2a and 2b keep the line under the title (2a 531 against the title at 254; before: 25,353, the page's end); 6a's line after the hero as before; no `.am-wide` at the page's own text size; the Contents ids of 6a and 7 jump (6a: 847, 2729, 11861; 7: 604, 10852, 39052; before: 0). Covers re-measured with this layer: no change.

| Item | Verified | Result |
|---|---|---|
| D2-01 STOP Contents dead on 6a and 7 | yes (ids not on the pages) | Fixed: a missing id finds the heading whose words make it (reader.js `headingBySlug`). The index's ids are still the site's to fix (listed) |
| D2-02 STOP 7's cards at the largest text on phones | not run here | Left, website: the card's text column beside the cover at 1.35. App option if wanted: a lower `textMax` for 7 in the bundled index |
| D2-03 STOP 9's cards at 320, largest text | not run here | Left, website, as D2-02 (same in build 7) |
| D2-04 companion line at the end of 2a and 2b | yes | Fixed: only a box over a picture, or one that really cuts the line, moves it |
| D2-05 6a's manor shifted and cut | yes | Fixed: fitWide runs only above the page's own text size and never on pictures (also D2-14, 5's torn edge) |
| D2-06 page 5's full-size view: Close under the bar | yes (site CSS: fixed at .75rem) | Fixed: `.clip-box` and `.clip-close` padded by the bar |
| D-F08 7's pop-up Close 6 to 7 pt under the bar on phones | yes (sticky Close at .7rem) | Fixed: pop-up padded by the bar + 12, its Close pinned below the bar |
| D2-07 top under the bar after a turn | = review R-07 | Fixed (R-07) |
| D2-08 place lost on a turn on 2b, 7, 8; D2-09 smooth jumps hide the bars | yes (scroll-behavior: smooth) | Fixed: every jump and restore scrolls instantly |
| D-P06 pinned boxes under the bar (9, 7) | yes | Fixed: sticky boxes pin below the bar (their own top plus the bar), again after a turn |
| D2-10 id-only search landings | yes | Fixed: the line's first six words go with the link, so the reader finds and marks the sentence |
| D2-11 Privacy's links to About's hidden form | yes | Fixed: `about.html#write-h` opens in Safari, as Send a message does (LinkRouterTests) |
| D2-12 c03's buttons past the edge at xxxl | not run | Left, website (the experiment's own layout at a larger root size) |
| D2-13 lone hairline at pages' ends | not run | Left (polish) |
| D-F10, D-P07 px text, SVG labels | – | Website |
| D-F13, D-P04 hashes and bundle stale | – | Fixed by the refresh (task 4) |

### First paint with warm web views (run 48920101749, 7d8daaf: iPhone and iPad green)

From the tap, measured by `testFirstPaintTimes` on a fresh launch; "switch" = `-uiTesting` (Home's motions stop after 8 s), "live" = `-uiTestingTrace` only (every motion running). "Drawn" is the app trace's moment the page committed and began to draw; "shown" is the test's poll seeing the screen's state turn to shown (experiments: the page's load finished or its text is there; the reader: the page shown under the cover).

| Device | Mode | The Mirror Search: committed / shown | 6b: committed / page shown / cover lifted |
|---|---|---|---|
| iPhone | switch | 1.5 s / 2.7 s | 0.7 s / 2.1 s (trace) / 2.4 s |
| iPhone | live | 0.3 s / 3.3 s (poll) | 0.8 s / 1.3 s / 1.6 s |
| iPad | switch | 0.3 s / 2.2 s | 0.9 s / 1.5 s / 2.7 s |
| iPad | live | 0.3 s / 1.3 s | 0.5 s / 0.9 s / 2.1 s |
| Duo | switch | 0.4 s / 1.6 s | 1.4 s / 2.3 s / 2.9 s |
| Duo | live | 0.4 s / 3.6 s (poll) | 0.5 s / 1.0 s / 2.3 s |
| before (48914440217, iPad) | switch / live | 6.7 s / 8.1 s; 4.6 s / 5.7 s | 6.7 s / 9.3 s; – / 10.7 s |

The screenshots 1 s after each tap show every page drawn on both devices (`/tmp/first-paint-1s-sitting14.png` in the workspace). The page's HTML is served from the app in 1 to 85 ms; WebKit's first callback now comes 0.1 to 0.7 s after the load (was 1.9 to 3.7 s), the first request 0.15 to 1.3 s (was 4.6 to 6.6 s). Duo from the same run; its job failed only `testCanonCardKeepsBack` (Latest's Canon row not made on the short screen: the test now scrolls to it, 986c94b).

### Task 3: fix-shell merged (894d0d9)

- Merged `origin/fix-shell` at cb32ef5 (green in run 48925408093 on the iPhone SE, the 13-inch iPad and the Duo; its table is `FIX-SHELL.md`).
- Conflicts and choices:
  - HomeView and `homeTopCard`: fix-shell's whole (band titles wrap and cap, never shrink; the top band saved on change). d605c8a's A04, A05, A10, A11 are fix-shell's now.
  - SearchView: fix-shell's UIKit field (no AutoFill bar, Return puts the keyboard away), with my 200-character cap; the field is focused only when the query is empty.
  - Settings' two `model.readerReturn = .settings` lines (A19) survive.
  - Sharing: the viewer keeps fix-shell's ShareLink with its preview (picture, title, the artist's name in the message); the reader and experiments keep the share sheet (it opens on the iPad, B-05, and clears itself, R-08). Both show the system's sheet with the piece's picture and title.
- Taken over from fix-shell:
  - S-01, cold-start addresses (widget, links, Spotlight): kept until the index is in (`pendingURL`, review R-03).
  - S-02, a screen asked for while Search or Settings is up: the sheet goes, then the screen comes.
  - B-19, the reader's keys through fix-shell's `KeyCatcher` (extended with `page` and `line`): Escape and Command-[ go back; Space, Shift-Space, Page Down and Page Up move a screen; the down and up arrows a line (reader.js `scroll`).
  - B-14, the experiment screen's bar as the tab screens': bare Close and Share, the title in Iowan small capitals 17; Escape closes.
- CI: `ci.yml` now runs on the iPhone SE (3rd generation), the iPad Pro 13-inch (M5) and the Duo, as fix-shell chose (same three jobs; a missing simulator is created; the iPhone's video is off: its upload took 15 minutes). `fix-shell.yml` stays on its own branch's pushes only.

### User-visible strings new since build 7 (253ceab)

- Mine (sitting 13 and 14): none. The states use "This did not load.", "Try again", "No connection. What is kept still opens.", "Keep for offline"; the cards use the website's own "From the essay" and "The five experiments".
- The second fixer's (NEW STRINGS, need Pundir): "Saved to Photos", "Already saved to Photos.", "Save again", "Cancel", "Not saved: Photos access is off.", "Not saved.", "OK", and the first use of "Not enough space on this device.".

### Reader sweep D3 (FINDINGS3.txt, on 0f6e3fd), sitting 14

Sweep D3 confirmed fixed: the companion line under the title on 2a and 2b at all 34 sizes; 6a's manor full width; Contents on 6a and 7 (995 jumps clear of the bar); Close clear of the bar on 5 and 7; the top after landscape to portrait; bars kept after a jump.

| Item | Verified | Result |
|---|---|---|
| STOP 7's book cards and 9's network cards at the largest text | yes (Playwright at 320 and 390, factor 1.0 and 1.35) | Fixed in the reader layer: at a larger text on a narrow screen (≤ 440 pt) the card's words go under its picture (`.shelf-head` to two columns with the title row full width; `.gcard` stacked); at ≤ 340 pt 7's cards always so (the site breaks "Exhalati-on" there even at its own size). Reader.js marks a larger text with `data-am-large`. Website item stays: the cards' own layout at large text |
| 5's clipping sheet on iPads at xxxl, left edge cut | yes (fitWide) | Fixed: a box that bleeds left, or past the right by under 24 pt, is left as the site sets it. The one-word side column at xxxl is the site's layout (listed) |
| NEW search links: punctuation dropped, one-word lines, card lines | yes | Fixed: up to 8 words kept with their punctuation (every sign encoded); the line's id, else its chapter, is the block to look in, and with no match there the page lands on that block with nothing marked; a lone word with no block is not guessed; curly quotes folded both sides |
| The Grammar Trap's header at 700 pt and wider | not run | Left, website (the experiment's own header layout) |
| 9's pinned side cards off the bottom on iPads in landscape | yes (side effect of the sticky fix) | Fixed: a pinned box taller than the room under the bar scrolls inside itself |
| Place on a turn: 8 and 10 land 40 to 90 pt under the bar | not run | Left (polish): the place is restored before the new bar height reaches the page |

Website items for the coordinator (not worked round beyond the above): the index's Contents ids for 6a and 7 are not on the pages; 7's and 9's cards at large text; c03's buttons and The Grammar Trap's header at large text; px-sized text on 7, 6b and 5; SVG labels that do not scale; `?q=` addresses not in the links file.

### The merged line green: run 48933066432 on 0b0e1ca; `main` moved

- **Green on the iPhone SE (3rd generation), the iPad Pro 13-inch and the Duo**, 44 to 45 UI tests each (Journey 23, Shell 15, Offline 4, Widget and Spotlight 2), no failure on the iPhone and the Duo; on the iPad only `testSpotlight` failed once and passed on its retry (the simulator's Spotlight, as since sitting 7). The Release build for a device holds no test switch. AMCore on Linux: 115 tests.
- First paint from the tap (commit = the page began to draw; shown = the test's poll of the screen's state):

| Device | The Mirror Search, switch / live | 6b page shown, switch / live |
|---|---|---|
| iPhone SE | committed 0.4 s, shown 2.4 s / committed 0.2 s, shown 0.7 s | 2.4 s / 2.6 s (committed 0.7 s / 0.5 s) |
| iPad Pro 13-inch | 0.3 s, 4.3 s / 0.2 s, 2.2 s | 3.7 s / 1.8 s (committed 1.9 s / 0.5 s) |
| Duo | 0.3 s, 1.0 s / 0.3 s, 0.9 s | 0.8 s / 0.8 s |

  The 1-second screenshots without the switch show every page drawn on all three (`/tmp/first-paint-1s-merged.png` in the workspace). Before sitting 14: 8 to 10 s.
- `main` moved to this notes commit on top of 0b0e1ca (notes only; 0b0e1ca is the tested code). **Frozen for the testers' retest.**

## Sitting 15 (12 December 2026)

Branch `sitting-15`, cut from `main` at 3336efd (frozen for the testers' retest; `main` does not move in this sitting until the coordinator says so).

### Reader sweep D4 (FINDINGS4.txt, on 3336efd)

Checked here in Playwright WebKit on the synced site copy, with reader.css, the chrome rules and reader.js as the reader injects them.

| Item | Verified | Result |
|---|---|---|
| N4-01 56 files the pages load not bundled (9's SVG figures, 7's and 10's hero layers, About's globe, c09's pictures) | yes (bundle-pages followed only the HTML) | Fixed: `tools/bundle-pages.py` now crawls every page in WebKit (`tools/crawl-pages.mjs`: 5 widths and densities, the page's own text size and 1.35, scrolled to its end) and bundles every file asked for, then every other size of a picture set one of whose sizes is asked for; it stops if a page asks for a file the site copy lacks. All 57 files the sweep listed are now in `Pages/` (534 files, 32.7 MB; was 471, 30.5 MB) |
| N4-02 the page pans sideways at the largest text (2b, 3, 4, 5, 7) | yes (the D3 rule left boxes overflowing) | Fixed: `html, body { overflow-x: clip }` (the page never pans; the experiments too), and every box of words past the right edge scrolls inside itself again; one that also bleeds left starts at the column's edge. Checked at 820, 1024 and 1180 on 2b, 3, 4, 5 and 7 at 1.35: no page scrolls sideways |
| N4-03 a search line across several elements tints a whole section or column | yes | Fixed: a block over 60 percent of the screen, or a section or article, is never tinted; the part where the line starts is marked if small, else nothing, and the page lands there |
| D-F01 6a's title cut at the largest text on phones | yes (the title plate grows in a frame of fixed height) | Fixed: the title plate over the manor keeps the site's own size at a larger text (`zoom` by 1/factor); it is display size already |
| N3-01 The Grammar Trap's header squeezed at 700 pt and wider | yes: **our** layer's fault (the "From the essay" line went into the header's flex row as a third column) | Fixed: in a header laid out as a row the line goes under it, in a grid it spans the row. At 1024 the title is on one line again (53 pt high, was 160) |
| D2-12 c03's "Machine" buttons past the edge at the largest text | yes (site's flex row) | Fixed in the experiment's style: the choices wrap at a larger text; the page is clipped, never panned |
| D2-08 the place lost on a phone turn on 2b, 7, 8 | partly (the page settles after the restore) | Fixed: after a width change the place is put back again at 150, 400, 900 and 1600 ms unless the reader touches the page (also puts the paragraph below the new bar on 8 and 10) |
| N3-04 7's pop-up Close floats down the card | yes (my D2 rule pinned it lower) | Fixed: the pop-up itself starts under the bar, so its sticky Close stays in the card's corner |
| D2-13 pages end on a lone hairline | yes | Fixed: a page end that held only the home link and the share button is hidden with its rule |
| N3-05 the experiments' companion link 33 pt high | yes | Fixed: 44-point target, as in the essays |
| N4-04 "brain" (5) and "Pundir" (About) open at the top | by design | Left: one word with no block named is not guessed |

**Run 48945261632 on 739c5dd: green on the iPhone SE, the 13-inch iPad and the Duo** (44 UI tests each, 0 failures, no retry; the Release build holds no test switch; AMCore 115 tests). `main` stays at 3336efd as asked.

## Sitting 16 (12 December 2026)

Branch `sitting-16`, cut from `origin/sitting-15` at 2e4efa4. `main` stays at 3336efd. Work list: the testers' retests of 3336efd (`blind/c`, `blind/a`, `blind/b` RETEST.txt). From tester B's file on, the work is split: this line keeps the reader, experiments, loading, search, links, share from the reader and experiments, and routing; a second fixer (branch `fix-shell-2`) takes the viewer, Home and lists, Settings, the widget, relaunch places, audits and keys outside the reader. Fixes made here in those areas before the split are listed so the second fixer can take them over.

### What "Keep for offline" means in 1.0 (for the owner and the second fixer)

- Since sitting 14 every essay and experiment, with every file it loads (Pages/, 534 files, about 33 MB), is inside the app. Keeping "All essays and experiments" fetches nothing and Remove frees nothing: that row is redundant in 1.0. The "three newest" and "essays you open" that the app keeps by itself are likewise already in the app.
- What the network still brings: the gallery's 99 pictures at full size (about 44 MB; offline the viewer shows the shipped small copy), and a newer index once the site publishes `app.json` (1.1).
- So the one Keep that means anything in 1.0 is the gallery's. Interim on this branch (no new words): the essays row reads "Kept on this device, 33 MB" with no button; the gallery row keeps Keep and Remove, and Remove now frees its files (cause: the keep loop kept every gallery original as a "stand-in" for missing small sizes, which the site now has); "On this device now" counts what the app carries plus what it fetched, so the rows add up to it; the line "The app also keeps the essays you open and the three newest, …" is not shown (it no longer told the truth).
- Proposal for the owner: Settings > Keep for offline shows one row, "The gallery's pictures" (Keep / Remove, its size), and "On this device now"; the essays row and the "also keeps" line go. Owner's call; nothing removed without his word.

### Verdicts

| Id | Verified how | Result | Commit |
|---|---|---|---|

## Sitting 17 (14 December 2026): every line joined on `main`

No code changed in this sitting. Three lines of work had run side by side for two days and are now one:

- **The retest fixes** (sitting 16 and `fix-shell-2`, 12 December): answers to the three testers' retests of 3336efd. Both fixers stopped mid-work when their allowance ran out, so the verdict tables above and in `FIX-SHELL.md` ("Retest round") were never written. What each commit claims is in its message (8991a70, 9828c8b, faad654, 1f7849c). No tester has checked those claims again.
- **The deep tests of AMCore** (`tests/deep-*`, `fix/deep-*`, joined as `fix/core-deep-all`, on `main` since 14 December at e4c40d9): 192 new tests and the fixes they asked for.
- **The hunts** (`tests/hunt-*`: the live site, mutation testing, sanitizers, a matrix of devices and settings) and their fixes (`fix/hunt-core-assets`, `-core-sync`, `-tests-data`, `-app-model`, `-app-lists`, `-app-reader`), joined with the two lines above as `fix/hunt-all`.

`main` is now `fix/hunt-all` at 2ef74f0 plus this commit. This commit removes the two workflows that existed for one branch each (`hunt-all.yml`, `fix-shell.yml`), sets `ci.yml` back to pushes on `main`, and adds this section. The proof for the code is run 49405681793 on 2ef74f0 (same code, the branch's copy of the workflow).

Kept as branches, not on `main`: `tests/hunt-live-site`, `tests/hunt-mutation`, `tests/hunt-sanitizers` and `tests/hunt-ui-matrix` (the hunting tools and their workflows; each can be run again from its branch).

Open before the next TestFlight build, in order:

1. The pages in `Pages/` and the search index are the website at site commit 911cdfd (12 December). The website has published three times since (the card look on the "All 12 articles" list, menu cards that keep still on hover, and new wording in 32 passages across 12 articles at 5dcf979). Refresh the bundle (`tools/bundle-pages.py`) from the live site.
2. One reader sweep in WebKit and one short recheck on each device family of the retest's rows, by testers who have not seen the fixes.
3. The words: every string new since build 7 listed for the owner.

## Step 5, the index's words (15 December 2026): `tools/sync-index-words.py`

No tool made the words in `Starter/app.json` (the file came from the website's working copy of 9 December; `bundle-pages.py` and `refresh-hashes.py` set only `hash` and `bytes`, `gallery-from-site.py` the picture records). After the pages were refreshed from site commit aa3ec31, seven words lagged. `tools/sync-index-words.py SITE_DIR` now copies every word a reader sees from where the website holds it, verbatim, and changes nothing else in the file. On the site copy at b0ae0ab it changes nothing (310 fields compared), so the mapping reproduces the file as it was; on aa3ec31 it changes exactly the seven.

| Field | Source on the site | Selector or key |
|---|---|---|
| `title` (essay, gallery) | site map | `li.proj h2.pt a` for the piece's address |
| `title` (experiment) | site map | the link to the experiment under its essay's "Experiments" (`span.tx a`) |
| `card.line` | site map (= home card's blurb, = search index `b`) | `li.proj p.blurb` |
| `card.alt` | site map | `div.pic img[alt]`; an experiment: its drawing `span.ic img[alt]` |
| `subtitle` (essay, gallery) | the page | `<title>`, the words after the piece's title, ", by Pundir" and a colon; none left: no subtitle |
| `subtitle` (experiment) | site map (= the essay page's experiment card `span.o`) | `span.sl` beside the link |
| `label` (experiment) | the essay page | experiment card `a.card span.no` ("Experiment 4") |
| `description` | the page | `<meta name="description">` |
| `image.alt` | the page | `<meta property="og:image:alt">` |
| `chapters[]` num, title | site map | `ol.ch > li`: `span.cn` to num, the link's words to title; its `#fragment` must equal `id` (a text fragment, 6a and 7: `id` is the title's slug, as reader.js `slug`) |
| `appendix[]` title | site map | `p.appx a`, in order; `#fragment` = `id` |
| `gallery.title` | site map | the link to `stillpoint/collection.html` |
| `pictures[]` title, maker, note | `stillpoint/data.js` | `GALLERY[]` `title`, `artist`, `note` (written by `gallery-from-site.py`, checked here) |

Words: entities decoded, white space including U+00A0 made one plain space, ends trimmed; curly quotes, U+2011 and other typographic characters kept as the site writes them. A missing source stops the tool; a word with no source on the site would be listed for the owner (none today). Run it after `bundle-pages.py`, on the same site copy.

Drift check: `tools/sync-index-words.py --check-bundle`, a step of the Linux job in `ci.yml`. The site map is not bundled, so it checks the words against what is: the bundled pages through `Pages/manifest.json` (description, share picture's alt, subtitle, the experiment cards) and `Starter/search-index.json`, the site's own file (`t` title, `b` card line, `l` label, top headings `h` for chapter titles in order, any heading for appendix titles). Not covered offline: the gallery's pages and `data.js` (not bundled) and chapter numbers.

## Follow the site (17 December 2026): 1.0 follows the website from its first day

The owner reversed the 1.0 decision of sitting 14 (Task 4, "1.0 shows the pages that shipped"): when the site publishes a new or changed article, installed apps show it with no App Store update. The app already followed `/app.json`; branch `feature/follow-the-site` closes the gaps and adds the guards, because every installed copy follows that file at once.
- Schema 1.1 top-level `files` (Contract/app-json-v1.md, section 3a): About, the privacy policy and any picture or style sheet replaced under the same name refresh when listed with a hash. The app's own picture screens now use the listed hash (`AppModel.listedHash`).
- An index that changes only such hashes, a caption, a move or Home's words is news (`IndexDiff.otherChanged`); before, it was kept on disk and shown only after the next launch.
- A download that does not match its hash never replaces a copy on the device (Fetcher). A file that removes more than half the shown pieces at once is refused (`IndexError.tooManyRemoved`).
- For the site's publish step: `Contract/SITE-SIDE.md`, `tools/check-pages.py` (with `tools/page-hooks.json`), and `am-index-check` (AMCore's `SiteCheck`, the app's own decoder).
- Proof: `FollowTheSiteTests` and `SiteCheckTests` (AMCore, Linux); `FollowTheSiteUITests` against a local test server (`Testing/follow-site/`, Debug switch `-uiTestingSiteAt <port>`), run on the owner's Mac.

## The pages of 22 December 2026 (site commit 7ccaaff)

The bundle was refreshed on 23 December from the live site. That day's site differs in more than its words, so the tools and the reader learned five things:
- One bar over every page (`header.am-band`, `nav#am-mini`) and the site's Continue reading (`nav.cr`) are hidden by `Contract/reader.css`; an experiment, which has no reader.css, by `tidyTop` in `reader.js`.
- The site's script folds the headings marked `data-apx2-part`. Until 27 December `reader.js` took that mark off while the page was parsed, so the appendix stayed open. It is folded in the app too since then: see "The appendix folds" below.
- Five essays lost their Further reading. `tools/sync-index-words.py SITE_DIR --structure` takes such a change of the appendix lists from the site map; without the flag it stops, as before. It reads the site map's named groups.
- The site names the menu drawings by the article's number (`p1` to `p12`), the app asks by the piece's id. `tools/bundle-pages.py` and `tools/bundle-cards.py` keep each drawing under the address the app asks for. Before `app.json` lists these files, `App/Support/SiteCards.swift` must ask by number.
- The site's search index has the numbers 1 to 12 itself, so it is bundled byte for byte.

Order, on one copy of the site: copy `search-index.json`, `gallery-from-site.py`, `bundle-files.py`, `bundle-pages.py`, `bundle-cards.py`, `sync-index-words.py`, `reading-minutes.py`, `list-date.py CLONE COMMIT` (since 31 December 2026), then `check-pages.py Pages --index Starter/app.json --baseline tools/page-hooks.json`.

## Thirteen pictures swapped in the gallery, 23 December 2026 (site commit a1e5db7)

The site put thirteen pictures by Astra 6.3 in the places of thirteen older ones and counts eight artificial minds now.
`tools/gallery-from-site.py --replace` takes such a swap in place; without the flag it stops, as before. This refresh
took the gallery alone: the picture records, their small copies in `Starter/files`, the two gallery entries and the word
stems of `Starter/search-index.json`, the Still Point page and introduction, and its words in `Starter/app.json`. The
other bundled pages are still those of site commit 7ccaaff, so `Starter/search-index.json` is not the site's file byte
for byte until the next full refresh. `tools/bundle-files.py` leaves files behind that its manifest no longer names;
delete them after a swap.

## The pages of 23 December 2026 (site commit f03c21b)

A full refresh in the order above: every bundled page and file and the search index are the site's, byte for byte.
- The site's pages now use `body::before` for the white paper behind them. `Contract/reader.css` made the room under the
  app's bar with the same `body::before`, so every essay would have begun behind the bar. The room is padding on `html` now,
  and `reader.js` (`postHead`) reads it there. `layout-widths` and three screen tests in `ReadingTests` watch the titles; two of them, over every essay, belong to the full run.
- The essay on feeling draws its Figures 1 to 5 as SVG (`svg.ff`) and sizes their lettering by a width of their own.
  `reader.css` keeps that width at a larger text size; `layout-widths` compares the lettering with the caption.
- When a picture's words change on the site, `tools/gallery-from-site.py` stops. Copy the words from `data.js` into the
  picture's record in `Starter/app.json` after `bundle-pages.py` has ended, since that tool writes the file too.
- `Website/apple-app-site-association` is the site's own copy now.
- `link-drift` still lists the menu drawings, on purpose: the app asks for them by the piece's id, the site names them by number.
- `Testing/bad-gallery/server.py` is the test site of `GalleryFailureTests`.

## The pages of 24 December 2026 (site commit 9e15eb2)

A full refresh in the order above, with `reading-minutes.py`. Every page's HTML changed, no picture did.
- An article's last line has the words "Artificial Minds" in type where the site had its drawn logo (`svg.am-mark`, gone).
  The app shows them now: `chromeJS` in `SiteWebView.swift` leaves them, and `ReaderView` takes any link to the site's front
  page Home as the logo in the bar does.
- A number that opens into its digits holds them in `data-full`, which the bundling tools and `check_bundle.py` took for a
  picture's address, and so did `PageAssets`, which would have asked the site for two files that do not exist. They pass
  over a value of digits alone.
- The site's script colours the page pink during a pull past its ends. The page can colour only itself and the app's web
  view is not opaque, so the app gives the room past the ends the same pink (`pastTheEnd`), and white at all other times. A
  selection takes the web view's tint, the site's red: WebKit on iOS draws it without the page's `::selection`.
- Words selected in an article lost their selection, and the system's menu with Copy, within half a second: `KeyCatcher`
  took the keys back from the page. It leaves them there now while words are selected.
- `reader.js` tells the app when the reader goes more than one screen down (`far`), and the Menu offers Top of page there alone.
- `bundle-pages.py` needs Playwright's WebKit. Where it lies elsewhere, set `PLAYWRIGHT_BROWSERS_PATH`.

## The pages of 27 December 2026 (site commit ab86eee)

A full refresh in the order above. Every page's HTML changed, no word of the index did, and the app's layer needed no change.
- The end mark of nine essays is a button now (`.am-ink-end` in `p.am-last`): a drop, three dots, the square, once each time
  the last line comes into view and again on a tap. The essay on feeling and the Canon have none. With Reduce Motion the button
  is away and the static square stands there.
- The site's script moves the dots of its header unless the page comes from `amsite:`. The page tests serve the pages from
  `https:`, so there that code runs on the hidden header. To see what the app does, change the scheme's name in a copy of the pages.
- A card under Continue reading lifts its drawing under a pointer or a finger (`pm-card`, the site's script of 25 December).
- The drawings of articles 2 and 10 are the site's files again; their pixels are those the app had.
- `bundle-files.py` and `bundle-cards.py` read the live site. On a day when the copy and the live site differ, answer their
  reads from the copy. Three files that the first one's manifest no longer names were deleted.

Later that day the site published thirteen pages once more (site commit 79bde42), and the bundle has them, in the same order:
- On twelve pages the cards of Continue reading keep inside a turned iPad (`min-width:0` in one rule).
- Where the Light Begins has the cure for its layout under Reduce Motion, so its row `UNSTEADY` left `known-faults.json`, and it is measured
  under Reduce Motion at all six widths again.

And three pages once more the same evening (site commit ec7846c), in the same order, with no other file changed: Where the Light Begins (the
marker's first key), Human or Machine? (the bar after a reveal with no answers) and A Likely Story (the chosen answers and the result, for VoiceOver).

## Astra's ten movements, 28 December 2026 (the app has three of them)

- Number 02, the juggle after a tap on the logo: see "The logo juggles its dots" below.
- Number 03, the opening: each of the three i's gives way under its dot, at 1273, 1356.6 and 1297.7 ms, less at the second landing, and stands
  still before the name moves at 2010. `LogoOpening.give` has the numbers, from Astra's 03-opening.js, which the vectors come from now. The letters are still the
  app's own drawing: `LogoInk.Letters` leaves the three i's out and `LogoInk.Stem` shows one of them, so at rest nothing is other than before.
- Number 04, the end of an essay: the site's own script, in a full refresh of the pages in the order above. Every page's HTML changed, no word and no
  picture did. The pages are those of the finished website before its publish, so `link-drift` and `release` name them until the site is out. The app draws no end mark of its own.
- The other eight are the website's alone. The header's motion does not run under `amsite:`, as before.
- `tools/refresh-hashes.py` takes the hashes from the live site and has no help text: any call writes them. Do not run it on a day when the pages come from a copy.

## The appendix folds, as on the website (27 December 2026)

The owner, on build 52: the articles are way too long with the appendix open. That takes back his decision of 22 December. The site's own
script and style do the folding, byte for byte. `reader.js` works round them and goes by what they leave on the page:
- A part's heading is never drawn, open or closed. Its row `#apx2-<key>` stands for it, so whatever lands on the heading, or on the box round
  it, lands on the row (`landing`), and Contents knows the part by its row (`addBack`). The index keeps its ids.
- To open a part, the row is sent the event `beforematch`, which the site's script takes from the browser's own search: it opens the part with no movement.
- WebKit gives the words of a closed part a height all the same, as it does in a closed `<details>`. `folded` names the row or box that hides a block.
- An open part does not count in the share of the page that goes to the app (`share`), so Continue reading and "finished" stay as they were. The place kept is the essay's own, and after a quit the list is closed.
- A reader whom Contents, a search result, a link or an address brought into the appendix is having a look (`looking`). Until the reader
  scrolls back into the essay, with its end off the screen, or taps "Back to the essay", no place is the essay's own and none is its end, also with the
  part closed again. The heading "Appendix" over the parts counts as one (`inAppendix`).
- A turn can come while a swipe still glides. The place that waits is then worked out in the new layout, at the old offset. So whether the essay's end
  was on the screen is measured with the sample (`sampleLine`), and never afterwards.
- The site's script copies each heading's grid column to its row as it starts. So `oneColumn` runs before it, as soon as a part is parsed. Run later,
  it left the rows squeezed at the right of a page wider than 1000 points.
- The site's slim bar hangs from the foot of the app's bar and goes up to the clock's band with it (`--am-away` in `reader.css`), beside the buttons of a
  small iPad window (`--am-corner`, measured in `ReaderView`). A landing inside a part leaves room for it.
- The rows are set in pixels on the site. They follow the reader's text size here.
- A table or a figure in a part is fitted to the window when the part opens, since a closed one has no size (`watchParts`).
- A number in the text that opens a source still opens the app's note, and the sources stay closed under it.
- Escape closes the open part first. The reader asks the page before it goes back (`escape` in `ReaderView`).
  Command-[ is Back, and with a part open it has two ways. While the app holds the keys it closes the part first, as Escape does.
  After a tap on the page the page's script (`keydown` in `reader.js`) sends the app back at once, with the part open. Read in the
  code, the second way seen in WebKit too. Nobody has tried it on a device.
- One Escape closes one thing. A sheet or the share panel leaves the keys with the screen under it, so that screen asks first whether
  another stands over it, and hands Escape on (`closesWhatStandsOver` in `KeyCatcher`). A new sheet needs `closesOnEscape`.

## Links to Amazon, 28 December 2026 (the app alone)

The owner: Amazon allows an affiliate's links only in an app that it has accepted, so the app sends none out and earns nothing. The website keeps them, and no file in `Pages/` changes.
- On the page: `plainShop` in `reader.js`, called by `tidyTop`, so essays, other pages and experiments all have it. It takes the affiliate's part out of
  every link to Amazon, also of one that comes or changes later (each book of the Canon sets its link as it opens). A copy of the words, a drag and a source
  note take the address from there. A long press selects words here and shows no menu of the link (`allowsLinkPreview` is off). It also takes out the sentence "As an Amazon Associate, I earn from qualifying purchases.", in that wording.
- On the way out: `LinkRouter.plainShop`, for a tap, a new window, a source note and any address the app opens.
- The two have one list of names (tag, linkCode, ref and so on), written twice. `Fixtures/shop-links.json` holds both to the same answers.
- A short address (amzn.to, a.co) hides what it carries, so nothing can be taken out of it. `check_bundle.py` refuses one in the bundle. It does not see
  a page that comes later by app.json: the website must write the long address.
- The day Amazon accepts the app: take out both functions, their tests and the list.

## The logo juggles its dots (28 December 2026)

The owner: a tap on the logo in the app did not show Astra's new animation. It has the website's juggle now, number 02 of her ten movements, in place of the older hop.
- `LogoJuggle` in AMCore has the numbers of `juggle` and `flex` from her 01-02-header.js, 784 ms. `LogoTap` has the one clock, and `LogoInk` draws.
- The name in Home's bar alone moves, once Home stands: the clock waits until no screen or sheet is over the tabs (3 s at most). The tap itself waits for nothing.
- A tap while it waits or plays changes nothing. Another tab, a sheet, or the app leaving the front ends it at once, with the name at rest. Reduce Motion: it never starts.
- Nothing else starts it: not the start of the app, a swipe, Back, a link, or the words "Artificial Minds" at an essay's foot, which also go Home.
- The dots rise over the name by three quarters of its height. A larger text has less room over the name in the bar, and there the throws are lower (`Juggled`). The website has no such rule.
- At rest the name is drawn as before. While it moves, the letters, the i's and the opening's i's are the same pieces of the same drawing.
- Under test `-uiTestingJuggleAt 300` holds it at that millisecond for 15 s.

## The logo is pressed like an ink stamp (28 December 2026)

The owner: when you press the icon, nothing happens. Astra's ink stamp answers that, on the website and in the app.
- `InkStamp` in AMCore has the numbers of her ink-stamp.js, the website's: down in 61 ms, up in 174, a tenth of the name's height, .967 of its size, a line of 8 in the drawing of 276. Her
  Swift helper starts the press from rest and draws with shadows. The app takes the website's curve, so that both feel alike.
- `InkStampStyle` in `ReadingMenu.swift` is the button style of `BarLogo`, so every bar has it. It takes the place of the system's plain style, whose dim under a finger is gone.
- The name is a picture with no lines to thicken. While it is pressed two more of it lie under it, each moved by half the ink. At rest there is one, drawn as before.
- The frame that a finger can reach is outside the press and never moves.
- Reduce Motion: .55 of its strength while it is pressed, and no motion.
- The juggle runs inside it: `LogoTap` and `Press` know nothing of each other. A press in the middle of a juggle showed a faint grey edge round the
  places of the printed dots, as `LogoInk.Rest` cut them out with less than a pixel to spare. The cut is wider now and leaves about a pixel or more on each side.
- The bundled pages are those of the finished website of that afternoon, before its publish. Nineteen pages changed, by the header's script alone.

## Five things found on build 64 (28 December 2026)

The owner walked the build on his own iPhone.
- **Contents has the page's numbers.** The index took its numbers from the site map, which prints none for articles 3 and 12. `tools/sync-index-words.py` now takes them
  from the page's own Contents where the site map has none, and `--check-bundle` holds every number against the bundled page. A chapter can carry `sections`
  (`Contract/app-json-v1.md`), taken from the page's own Contents too: articles 3, 5, 8 and 12 have them, one step in. The page check `appendix` lands on each of them. `SiteOutline.rows(sections: true)` is for an article's Contents alone; the site map and
  Search keep to the chapters. An index without either field works as before.
- **Copy link's icon moves.** `CopyLinkMotion` in AMCore has the website's style sheet moment by moment, held against WebKit's own answers. `CopyLinkInk` draws it.
  A tap while the clipboard stands there takes it back and plays it again; the website only starts its two seconds anew. The picture viewer's Copy link is in a system menu, which closes, and keeps its line.
- **Back leads to Settings over a page too.** Settings over a page belong to `ReaderStack` and no longer to a page's bar. The page that they open remembers its row (`ReaderTarget.fromSettings`).
- **The Menu's field is Search's.** `SearchContent` stands in both. The Menu gives it what lies under the empty field (`rest`), so the field, the keyboard and the letters stay as the list changes.
  A result over a page comes back to that page. One over a tab comes back to the results, which then stand in Search (`AppModel.openFromTheMenu`).
- **About Still Point** stands in the Menu over the Gallery alone, with the Gallery's icon. It opens the introduction from its own line on.

## Soft Press, and the pages of 29 December 2026 (site commit f3bd638)

Astra's button, on the website since that evening. A full refresh in the order above: every page's HTML changed, and no word did.
- The pictures of articles 3 and 5 are files of their own now (site commit 4cbcc74), so the bundle has 105 files more and is a little smaller.
- The app's layer needed no change. The page's own script shows the press of a button, of a closed row and of Share this article. It goes by `pointerdown`, so it is
  seen after a short tap in the app too. `reader.js` takes the tap on Share for the app's panel, and that leaves the press alone.
- The app's own button is `SoftPressStyle`, in the place of the black pill: Try again in three places, and Send on the message page, which is not in use. All four are the white
  one with the darker line. `SoftPress` in AMCore has every number, those of the website's `soft-press.json`. `Fixtures/soft-press.json` is a copy of that file, and
  SoftPressTests names each number that differs. The motion is held against the site's own script (`AMCore/Tests/tools/press-vectors.mjs`).
- No place in the app asks for the black button, so there is none. If one does: under a pointer and while it is pressed its face is #3a3a3a and its letters gain .7 of ink in 150 ms.
- The button's paddings are whole points. With a part of a point the words "Try again" ended in three dots.
- The site's script had a fault (run 52691779063): its clock ran from the tap, so on a page that stood still the press was over before the first picture of it. It is mended on the
  site since 6c1a41f, and the page check taps on a page that stands still for 0.4 seconds. The app's own button starts its clock with the first picture.

## Five new experiments, 30 December 2026 (site commit 6c1a41f)

A full refresh in the order above. The five experiment pages are new from the ground up; the 12 others changed in the button's lines alone. 37 new pictures came, and the
17 that no page uses any more went out of the bundle by themselves.
- The pages know of the app. They hide `.am-belongs`, the link that `tidyTop` makes of their way back, while an experiment runs on a phone, and leave room over the name because the app
  takes the row above it away, with "Leave the experiment" in it: the app's own Close and Back do that. They measure themselves again for a window, a text size and a keyboard.
- So `experimentLayout` in `SiteWebView.swift` is three rules now. While an experiment runs its last row of buttons has the room for the home indicator, since the pages fit
  themselves into the window by that row. The rules, the script for the keyboard and the one for fingers that served the old pages are gone.
- Search showed the old pages' first screens alone, by three filters. The site's index holds nothing else now, so the filters are gone, and `layout-widths` asks that each line that
  Search finds stands on the first screen.
- `layout-widths` plays each experiment to its last screen (`Tests/pages/lib/experiments.mjs`) and measures each screen at every size.
- The pink past a page's ends shows under a finger's pull alone. The Mirror Search moves its field clear of the keyboard and stood 8 points past its end, with a pink band over the keys.
- Where the Light Begins puts the names of its drawings together in a script. The bundling tool and `PageAssets` took the pieces for addresses. They pass over them.

The same pages once more, later that day (site commit 308dd66), with one line of Who Killed Aldous Finch? The import went as before, and the app's layer needed no change:
- The pages keep room at their foot for Safari's bar, `100lvh - 100svh`. That is nothing in the app, and `experimentLayout` sets the foot anyway. So the room is not double.
- They take away a second tap on one place within 0.4 seconds, by the time of the touch. A screen test waits 1.2 seconds after each press.
- In Human or Machine? the card turns no more: the author comes up under the words. Where the Light Begins moves its page up once in a low window after the first line has moved.
- The warning of The Stitched Movie stands over Start. At the largest text on an iPhone SE Start is under the first screen: the owner's decision, a named row in `known-faults.json`.

And the menu's publish of the same evening (site commit e2a408e). Every page changed in the website's own menu, which the app does not show. The essay of the experiments has
a row of five cards under its Contents now, a `nav.five` of its own outside `data-am-toc`, so the app's Contents does not change. The row needs no style of the app's. Two tests
took the first link to an experiment in that essay: one now takes the lowest, in the chapter, and one the card. The frame of the open Sources and a long name in Human or Machine? are mended.

And the pages of 31 December (site commit 2c2e358): the five experiments, the site's button on every other page, and Still Point's own page, which the app does not show.
- A way on that cannot be pressed yet is not there at all. The page keeps its place free, and the app's room for the home indicator stays with it.
- A quick tap acts up to 0.15 seconds after the finger, so that the press is seen before the screen changes. The app's own button acts at once: what it does leaves it in sight.
- The black button changed in `soft-press.json` (`black-ink`, `black-active`) and two times came, `shown` and `shown-most`. The app has no black button, so the copy alone changed.
- With the keyboard up in The Mirror Search a turn left the field under the app's bar: WebKit moved the page once more after the last resize, 47 points on an iPhone SE.
  `experimentType` in `SiteWebView.swift` brings the field back into sight once all is still. The page does it only now and then: it goes by `visualViewport.pageTop`, which can
  still have an older place there (52918774493). On its side an iPhone SE has 23 points between its bar and the keyboard, so the field cannot stand there.

And the package of the same day (site commit 4792923), another full refresh:
- A second tap does no harm on the pages any more. A card that Load more brings up under the finger rests for a second, an answer of The Mirror Search for 0.6 seconds (0.9 with
  Reduce Motion), and a button of The Stitched Movie for a second. The screen tests wait 1.2 seconds after each press.
- "Your line is empty" scrolls into sight with the box and both buttons, where all of it fits above the keyboard.
- `tools/bundle-files.py` asks the live site for each small picture. When one request fails it makes that picture itself from the large one, and says nothing. The poster check found it
  (`a-few-carry-the-load`). The site's own file is the right one.

After Load more in the Menu no card takes a finger for 0.8 seconds (`MenuCards.swift`). On an iPad the Menu grows from its middle, so one of the first cards comes under the finger.

## The place on the way, and the box after a turn, 31 December 2026

Two faults of Duet's twentieth walk.
- An article's place was told when the page stood still and written at most every two seconds, and what came sooner was not written at all. An app that ended in front within two seconds of
  a scroll had lost it, 68 of 68. `reader.js` now tells the place every 0.4 seconds on the way too (`moving`). `PlaceBook.pass` keeps it and counts nothing as read by it. The app writes at
  most twice a second, the last one always, and at once as it leaves the front (`inactive`).
  No automatic test sees the app drop or delay such a place: XCUITest waits until the page rests. To look again, end the app with `simctl terminate` while it glides.
- In The Mirror Search on an iPhone SE WebKit moves the page once more after a turn back with the keyboard up, and the box went under the bar for up to half a second. The app's script put
  it back when all had been still for 0.4 seconds. A box that stood in sight after the turn is now put back in the same scroll event.
  Since the site's 4eb11f3 the page keeps the box, the warning and the black button above the keyboard by itself, and on the SE the box stood still in one run without this too. The app's
  script acts only when the box is more than a point out of sight, where the page never puts a box that fits, so the two do not pull at the page together.

## Home goes to its top by the clock, 31 December 2026

A tap on the logo closes Home's open card and brings the list to its top. Two times in 100 the card closed and the list stayed at its end. SwiftUI drops a request to scroll now and then
while a card opens or closes and the list changes its length: `ScrollViewReader`, `ScrollPosition` tied to the top edge (7 of 282) and both in one movement (4 of 138) alike, and once with no
movement in the list at all. Asked for again after the close it held, with a second movement that a reader sees.
- `ListHandle.go` moves the list itself: at each picture of the screen the place follows from the time, with the curve and the 0.7 seconds of the card, and from where the goal is then.
  A card that opens goes to its place in the same way. With SwiftUI's way for the one and the clock for the other, the two pulled the list to and fro (2 of 232).
- A tap on the Home tab while a card was opening was undone in 75 of 141 tries: the card asked for its place again once it had opened. A newer way ends an older one now.
- Latest, the Gallery and the experiments still go SwiftUI's way to their tops. No list changes its length there, and 98 quick taps on three devices showed no fault.

## The header of the system's share sheet, 31 December 2026

A picture is shared as an essay is: its name, and under it "artificial-minds.org", which the system writes by itself. The maker's name was in the header until today. Nobody saw it on
iOS 27.3, since the system cuts the title to one line, but VoiceOver read it. By the owner's word it stands on the picture alone.
The second line cannot hold "Still Point Gallery, artificial-minds.org". The one way to words of our own there is a made-up address of a file in `originalURL`, and the system passes that
on to Messages. It was tried and left out: whatever stands in that field may leave the phone.
## The pins of the witness cards, 31 December 2026

The site commit 6239eff changed one page, Who Killed Aldous Finch?. As a card comes into sight a pin is fastened on it, once, and a pencil crosses out Ellen's first time. It is the page's
own script and runs in the app as it is: nothing of it stands in Swift, `reader.js` or `reader.css`. With Reduce Motion it does nothing.
Every page check opens the pages with Reduce Motion, so none of them saw this script. `kept-places.mjs` has one state with motion now (`PINS`).

## The app icon is Gloss, 31 December 2026

`Gloss.icon` at the top of the repository is Astra's red television, in the layered form of Apple's Icon Composer: seven pictures of 1024 by 1024 in four groups, and `icon.json`.
`project.yml` names the file and the icon (`ASSETCATALOG_COMPILER_APPICON_NAME: Gloss`). The old set `AppIcon`, the paper brain on red, is out of the app: Xcode takes one
icon by its name, and git keeps the other. Older drawings that these notes call the app icon are history.
All four groups are drawn 6 percent larger (`position`, scale 1.06): Apple's rounded mask is wider than the painted rim, and at its own size the rim was cut into four loose lines.
- **In `icon.json` the first group, and the first layer of a group, is the front one.** The file came with its lists the other way round. The black screen then lay over the eyes, and
  Apple's tools drew an empty television without a word. The lists were turned round, and no picture was changed.
- To see it as Apple draws it, on a Mac: `ictool`, inside Xcode in `Contents/Applications/Icon Composer.app/Contents/Executables`, takes `Gloss.icon --export-image --platform iOS
  --rendition Default --width 1024 --height 1024 --scale 1 --output-file <file>`. The other renditions are Dark, ClearLight, ClearDark, TintedLight and TintedDark. `--design-generation 26`
  shows iOS 26. The pictures are in Display P3: a viewer that passes over the profile shows the red too pale.
- Xcode makes the rest from the same file: flat pictures of 1024 without transparency for light, dark and tinted, which the App Store takes, and the small ones.
- The system moves the light on the edges of the glass layers when an iPhone is tilted. The highlights that are painted on the shell and the screen, the eyes and the pupils stand still.
  No setting of ours steers it, a simulator does not show it, and Reduce Motion or Low Power Mode may stop it.

## The dates of the list, 31 December 2026

`Starter/app.json` follows the site in two dates more. Its words, hashes and sizes were renewed at each import already.
- `modified` of a piece is the page's `article:modified_time`, when that is later than ours. Sixteen of seventeen pages name an older day (the five experiments say 5 November, and were
  rebuilt on 30 December), so those stay until the website renews its dates. `sync-index-words.py` lists them. Latest shows "Updated" by this field.
- `generated`, the list's own date, is the moment of the site commit that the pages come from. It had stood at 9 December. `tools/list-date.py` sets it, as the last step of an
  import, and writes `Tests/site/pinned.txt` too. It refuses an older commit, and a page that names a later day than the commit has.
- The app takes the later of two lists by this date: its own or the kept one at a start (`loadStored`), and since today the one in use or the website's (`refresh`), so a list
  that the website publishes too late or twice replaces nothing newer. The form is `2026-12-31T13:51:46Z`, with no fraction of a second (Contract/app-json-v1.md). A list
  in use that is dated more than an hour ahead keeps nothing out. "Now" is the Date line of the site's answer with its Age, and the phone's clock only where that line is missing.
- `bundle-words` is red when a page has a later day or another month than the list, `bundle-complete` when the list has changed since it got its date.
- **For the day the website publishes its `app.json`:** `tools/list-date.py` then takes `generated` from that file at the pinned commit, in place of the commit's own moment, or the
  app's list would look later than the website's own. And the website's list takes over our later days of `modified` (sixteen pages, above), or Latest would lose them.
  The website's publish tool stops when `generated` is more than a few minutes from the true UTC time, or is not later than that of the list that is live.

## A place that was never told, 31 December 2026

A page that is busy after the reader's scroll sends its scroll event late. After 2.5 seconds `onScroll` took it for no scroll of the reader's, and if the page then stood still the app
never heard of the place: after a quit the article came back where it was before. Three shadows on one drawing of Same Camera, New Lens keep WebKit busy for up to 1.7 seconds on a slow
machine. The timer in `reader.js` that reads the place for a turn now tells the app too (`tellPolled`). A place that the app put there is not told, and a scroll like any other is told once.
It tells only after a finger that moved, a wheel or a key: after a tap alone the page has moved by itself.

## The experiments as cards, 30 December 2026

`ExperimentCards` in `SheetParts.swift` draws the website's small cards in Contents and at the end of the Menu, always open. Their order and numbers come from `SiteOutline`.
- Three stand in a row and two under them, on an iPhone and in the Menu of an iPad. In the iPad's column of contents two stand in a row. Fewer where the longest word of a name
  would break, and at the accessibility sizes they are rows as before.
- The cards stand 8 points apart and the words 2 points inside the drawing's edge. On an iPhone SE The Grammar Trap takes three lines.
