# Step 6 tester reviewer: Part G, Apple's reviewer

Status: final

- Branch: `step6/test-reviewer`, cut from `main` at a7b615f. `main` was still at a7b615f before every run (checked with
  `git fetch --depth 1 origin main` before each push), so every row tests the app of a7b615f; my commits add only my own
  files (UITests/Step6Reviewer, .github/step6-reviewer, .github/workflows/step6-reviewer.yml, this report and
  Testing/evidence/reviewer).
- Devices: iPhone 17 Pro and iPad Pro 13-inch (M5), simulators on the `xcode-27` runner (Xcode 27.2), default text
  size (rows that change it say so).
- Build: the Release configuration for the simulator, unsigned (CODE_SIGNING_ALLOWED=NO). It built in every run (about
  14 minutes), so no Debug fallback was needed. The workflow writes a small XcodeGen spec at run time that includes the
  app's own `project.yml` unchanged and adds one scheme, `S6RRelease`, whose test action builds the app and the UI tests
  in Release. Nothing of the app is changed. No launch argument is passed, except in row R04, which passes the test
  switches on purpose to see that the Release build ignores them. Because Release has no test switch, every wait in my
  tests is explicit (the app is launched as a reviewer launches it and the tests wait for what the screen shows).
- Evidence: screenshots on the orphan branch `step6/shots-reviewer`, folder `run-<n>-<run id>/<device>-<phase>/`
  (600 px JPEG); every picture cited was opened with the Read tool. Log lines with the prefix `S6R` are in each job's
  log. Shorthand in the tables: `r6/iphone17pro-q3-notes/0009` is
  `run-6-49795071545/iphone17pro-q3-notes/0009__...jpg` on the shots branch.
- "Offline" in a Release build: the site is cut on the runner (`.github/step6-reviewer/net.sh`: /etc/hosts entries and
  a pf rule for artificial-minds.org's addresses, as yesterday's step4/test-iphones driver did), checked by a name
  lookup and a TCP connect only (no HTTP), and restored at the end of each phase and again at the end of the job
  (`S6R net restored` in every log). This is not Airplane Mode: the system still reports a network path, so the app's
  "no network at all" path is not what these rows see.
- No step visited the live site in Safari, no simctl openurl was used, no `-flag.` or `-uiTestingOld` argument and no
  `AM_FLAG_` variable was set. The only outside link opened was the law essay's "KSL reported" (www.ksl.com).
- Submission/REVIEW-NOTES.md was read (I am the one tester allowed to) and followed step by step. Nothing else under
  Submission/ and nothing on the brief's blindness list was read.
- Apple's App Review Guidelines were read with WebFetch on 16 Dec 2026; the sentences quoted are kept in
  `Testing/evidence/reviewer/apple-guidelines-quotes.txt`.

## Runs

| Run | Commit tested | Run id | What |
|---|---|---|---|
| 1 | c0b409c (app of main a7b615f) | 49721760917 | Smoke: Release build, 3 pictures, tree census, test switches |
| 2 | 3453032 (app of main a7b615f) | 49737644868 | iPhone 17 Pro: Release checks, notes online, Keep, the site cut after Keep and before the first launch |
| 3 | 058a4ed (app of main a7b615f) | 49763902667 | iPad Pro 13-inch (M5): Release checks, notes online, Keep, the site cut after Keep |
| 4 | 6126687 (app of main a7b615f) | 49773415553 | iPhone: notes steps 1, 2, 3, 7 again, widget, Spotlight, Reduce Motion, Keep and the site cut again |
| 5 | 62e7263 | 49778341685 | Cancelled by me while queued, before it started (replaced by run 6) |
| 6 | baed5c7 (app of main a7b615f) | 49795071545 | One job, iPhone then iPad: Save to Photos, pinch and swipe, reader again with slow scrolls, outside link, widget tap, Reduce Motion |
| 7 | e3566fb | 49806894501 | No runner acquired ("The job was not acquired by Runner of type hosted even after multiple attempts"); nothing ran |
| 8 | 3a33561 (app of main a7b615f) | 49809934549 | One job, the run 7 plan: iPhone selection Share (cut by the phase alarm after a slow build), iPad first launch with the site cut, Reduce Motion, widget, selection, landscape |

Harness faults on the way (mine, not the app's): stale element queries (runs 2, 4), a swipe that closed the viewer with
the share sheet (run 2), the iPad's column Home carries no `band-N` identifiers so run 3 waited 60 s per test, and the
Spotlight field is not in SpringBoard's tree (runs 4, 6). Each was fixed or the item is marked NOT TESTED.

## Findings

| Id | Verdict | Whose | One line |
|---|---|---|---|
| S6-reviewer-01 | FIX | APP (Notes for App Review) | Step 4 and the offline bullet are out of date: there is one Keep, not two, and the app does not "keep the newest essays by itself" (every essay ships inside it) |
| S6-reviewer-02 | FIX | APP | Step 7's "Scroll: the bars hide and come back" does not happen: the reader's top bar stays in place through quick and slow scrolls, on both devices |
| S6-reviewer-03 | POLISH | APP | With no connection, Home offers "Keep for offline" even when everything is already kept |
| S6-reviewer-04 | POLISH | APP (Notes for App Review) | The notes say "Settings > Privacy Policy"; the row reads "Privacy policy" |

## Rows

| Row | Device | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|
| R01 | both | Build the Release configuration for the simulator, unsigned | It builds | Built in runs 1 to 7, 7.35 MB binary, no `*.debug.dylib` in the bundle (`S6R debug dylib: 0`) | 7 of 7 | OK | | job logs, step "What the built app holds" |
| R02 | both | `strings` on the binary and grep on the bundle for test and platform words | No test switch, trace, TestFlight, beta, Android, Google Play, price, lorem, TODO, localhost | Binary: every test word 0, while the two control lines the app does hold ("No connection. What is kept still opens.", "The first visit needs a connection.") count 1, so the scan works. Bundle: "Android" and "Windows" only in the essay "A Talking Machine of Your Own" and the search index built from it ("every Android phone", "Task Manager on Windows"); no TestFlight, beta, Google Play, Play Store | 4 of 4 runs scanned | OK | | logs of runs 2, 3, 4, 6 |
| R03 | iPhone | Accessibility tree on every screen (snapshot walk): Home, Latest, Gallery, Experiments, Settings, Search, a search result, the law essay, Contents, an experiment, the viewer | No test identifier, label or value | Identifiers only band-N, band-title-N, bar-title, intro-close, gallery-today, keep-carried, kept-size, search-*, viewer-*; the only word hits are content (the picture "A Trace of Earth", a source address "...how-to-count-them") | 2 of 2 | OK | | r2/iphone17pro-p1-release/0007 to 0021; log `tree` lines |
| R04 | both | Launch with every test switch (-uiTesting, -uiTestingTrace, -uiTestingOffline, -uiTestingFirstLaunch, -uiTestingFreshFolder, -uiTestingForgetPlace, -uiTestingSiteDown, -uiTestingNetFail, -uiTestingNetSlow, -uiTestingWidgets, -uiTestingPlainTabs, -uiTestingPicturesSlow, -uiTestingKillWebOnce, -uiTestingRestore) | All ignored | No "No connection" line online, no first-visit screen, no plain tabs, no widget previews, the law essay in 6.2 s (iPhone) and 7.2 s (iPad) where NetSlow would take 20 s, the tree identical to a launch with no argument | 3 of 3 (runs 1, 2, 3) | OK | | r2/iphone17pro-p1-release/0022 to 0025, r3/ipadpro13-p1-release/0022 to 0025 |
| R05 | both | Look at every picture of the Release build for test labels, traces or debug text | None | None seen in any of the pictures of runs 2 to 7 | every picture | OK | | all folders |
| R06 | both | First launch from a fresh install, no notes | Something useful quickly | A plain white screen with "Artificial Minds" for about 3 s, then Home with grey placeholders, then the drawings; Home usable about 6 s after the app shows | 3 of 3 | OK | | r2/iphone17pro-p1-release/0001 to 0007, r3/ipadpro13-p1-release/0001 to 0007 |
| R07 | iPad | Is it a real iPad layout? | Not a stretched phone | Home is ten vertical columns with the open card wide; a top tab bar with a sidebar button; in landscape a sidebar (Home, Latest, Gallery, Experiments); the reader keeps Contents in a column beside the text; Settings is a form sheet; Search a sheet; the share sheet a popover | 3 of 3 | OK | | r3/ipadpro13-p1-release/0007, 0014, 0018; r3/ipadpro13-p2-notes/0006, 0036 |
| R08 | iPhone | Landscape | Usable | Home in two columns, the tab bar floats, the reader and Contents fine | 1 of 1 | OK | | r2/iphone17pro-p2-notes/0031 to 0037 |
| R09 | both | Settings > Privacy policy | Opens, shows the app's own section | Opens in the reader in 4 s, the section "The app for iPhone and iPad" is there (no data collected, no account, ads or purchases, Photos add-only, Send a message opens Safari); Back returns to Settings | 2 of 2 | OK | | r2/iphone17pro-p2-notes/0025 to 0028, r3/ipadpro13-p2-notes/0030 to 0033 |
| R10 | both | Save to Photos, first time | The system asks with a purpose text | "Allow "Artificial Minds" to add photos and videos to your photo library? Saves the picture you chose to your photo library." Allow: "Saved to Photos" (iPhone). Don't Allow: "Not saved: Photos access is off." with Cancel and Settings (iPad) | 4 of 4 asked, 2 answered | OK | | r6/iphone17pro-q3-notes/0008, 0009; r6/ipadpro13-q3-notes/0013, 0014; r3/ipadpro13-p2-notes/0009 |
| R11 | both | An outside link in an essay ("KSL reported") | Opens in Safari, not in an in-app browser; the way back is plain | Safari comes to the front; its status bar shows "◀ Artificial Minds"; back in the app the reader is where it was. Safari's page itself stayed black in the simulator (Safari's first start; SIMULATOR) | 3 of 3 (iPad r3, r6; iPhone r6) | OK | | r6/iphone17pro-q3-notes/0027 to 0029, r3/ipadpro13-p2-notes/0022 to 0024, r6/ipadpro13-q3-notes/0031 to 0033 |
| R12 | both | Look for anything that roams the web inside the app | No in-app browser | None found: outside links go to Safari, the share sheet's "Open in Safari" is the system's | all runs | OK | | as R11 |
| R13 | both | Nothing mentions another platform, a price, a beta or a test | None in the app's own words | None in the app's own screens; essay prose mentions Android and Windows once each (R02) and essay facts carry prices (C$1,630) | all runs | OK | | R02, r3/ipadpro13-p1-release/0018 |
| R14 | iPhone | First launch with the site cut before the app ever ran (fresh install) | Usable | Home, the "No connection. What is kept still opens." line, essays (toddler, law) whole, gallery and viewer pictures, experiments all open | 1 of 1 | OK | | r2/iphone17pro-p5-offline-first/0007 to 0017 |
| R15 | iPad | First launch with the site cut before the app ever ran (fresh install) | Usable | Home with "No connection. What is kept still opens.", Latest, the toddler and law essays whole, Gallery, viewer, Experiments and an experiment, Search "law" and its result, Settings and the privacy policy all open | 1 of 1 | OK | | r8/ipadpro13-p5-offline-first/0001 to 0022 |
| R16 | both | Online, no Keep yet: Settings | | "All essays and experiments: Kept on this device, 33 MB" (no button); "The gallery's pictures: 44 MB" with Keep; "On this device now: 43 MB" | 5 of 5 | see S6-reviewer-01 | | r4/iphone17pro-p3-keep/0001, r3/ipadpro13-p3-keep/0001 |
| R17 | both | Keep on the gallery row | Size first, then it keeps | "Keeping, 10 of 99 files", done in 8 to 12 s, row "Kept on this device, 44 MB" and Remove, "On this device now: 87 MB" | 3 of 3 | OK | | r4/iphone17pro-p3-keep/0002, 0003; r3/ipadpro13-p3-keep/0002, 0003 |
| R18 | both | After Keep, the site cut: Home, Gallery, viewer (swipe, zoom), an essay, Search "law", Settings | All open | All open; Home shows "No connection. What is kept still opens."; full-size pictures in the viewer, swipes and zoom work; Home keeps "continue reading: Artificial Minds and the Law" | 3 of 3 | OK | | r4/iphone17pro-p4-offline-kept/0001 to 0012, r3/ipadpro13-p4-offline-kept/0001 to 0012 |
| R19 | both | The same offline Home, the line under "No connection" | Nothing to do when everything is kept | A "Keep for offline" link is offered although both rows say "Kept on this device" | 3 of 3 (iPhone r2, r4; iPad r3) | POLISH S6-reviewer-03 | APP | r4/iphone17pro-p4-offline-kept/0003, r3/ipadpro13-p4-offline-kept/0003 |
| R20 | both | Settings > Send a message | Opens nothing in the simulator build (brief) | The app stays in front, Safari does not open | 2 of 2 | OK | | r2/iphone17pro-p2-notes/0024, r3/ipadpro13-p2-notes/0029 |

## Notes for App Review, sentence by sentence

Each row quotes the note, then what the Release build did when I followed it on the simulators. Steps 1 to 7 are
followed online first; step 4 is the offline pass (the site cut, R16 to R19).

| Row | Device | The note says | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|
| N01 | both | "The app needs no account, has no purchases, no ads and no tracking, and sends no data anywhere." | No account, purchase or ad anywhere; the privacy page says the same (R09). Network use itself was not traced | all runs | OK | | R09 |
| N02 | both | "Home, Latest, Gallery and Experiments are native screens built from the site's index, with native illustrations and motion." | Four native tabs (top tab bar and sidebar on iPad) | all runs | OK | | r2/iphone17pro-p1-release/0007 to 0013, r3/ipadpro13-p1-release/0007 to 0013 |
| N03 | both | "Search (magnifying glass, top right) searches every essay, chapter and picture on the device, also offline." | Top right on both (x 348 of 402, x 984 of 1032); "law" finds the essay's chapters with the site cut | 2 of 2 online, 3 of 3 offline | OK | | r4/iphone17pro-q2-notes-again/0016, r4/iphone17pro-p4-offline-kept/0010, 0011 |
| N04 | both | "Offline reading: the app keeps the newest essays by itself. Settings (gear, top left) > Keep for offline keeps everything, with the size shown first." | Gear top left: yes. But every essay and experiment is already in the app ("Kept on this device, 33 MB", no button), and Keep is only on the gallery row. The notes flag this bullet themselves as out of date | 5 of 5 | FIX S6-reviewer-01 | APP (notes) | r4/iphone17pro-p3-keep/0001, r3/ipadpro13-p3-keep/0001 |
| N05 | both | "A reader with its own bar: Contents, text size (the ... button), your place kept in each essay, footnotes in a sheet, and sharing a selected passage with a link to it." | Contents: yes. "..." holds Text size Larger and Smaller and Copy link, Larger works. Place kept: Home shows "continue reading: Artificial Minds and the Law". Footnote "1" opens a sheet with the source. Selected passage: the reader shows a selection menu (Copy, AutoFill, Look Up and an arrow; the tree also lists Share), but my test never reached the share sheet of a selected passage, so "with a link to it" is not checked | menu 2 of 2 (iPhone r4, r6); share 0 of 3 tries | OK for Contents, text size, place and footnotes; NOT TESTED (HARNESS) for the selected passage | | r6/iphone17pro-q3-notes/0017, 0024, 0025; r4/iphone17pro-p4-offline-kept/0001; r4/iphone17pro-q2-notes-again/0004; r6/ipadpro13-q3-notes/0004; r6/iphone17pro-q3-notes/0026 |
| N06 | both | "A picture viewer: pinch to zoom, swipe through the collection, Share, Copy link and Save to Photos (add-only)." | Pinch: the picture grows from 378 to 1512 points wide (iPhone), 869 to 2225 (iPad); swipes move 38 to 39 to 40 of 99; Share opens the share sheet with the picture's title and artificial-minds.org; Copy link shows "Link copied"; Save to Photos asks add-only (R10) | 2 of 2 each | OK | | r6/iphone17pro-q3-notes/0002 to 0015, r6/ipadpro13-q3-notes/0007 to 0020 |
| N07 | both | "A Today's picture widget in three sizes." | Three sizes in the widget gallery, "Today's picture, See one picture from the Still Point Gallery each day." Same on the iPad. | 3 of 3 (iPhone r4, r6; iPad r8) | OK | | r4/iphone17pro-p6-springboard/0006 to 0008, r6/iphone17pro-p6-springboard/0006 to 0008, r8/ipadpro13-p6-springboard/0006 to 0008 |
| N08 | both | "Spotlight: essays, chapters and pictures can be found from the Home Screen search." | The simulator's Spotlight field opened (r4 picture) but is not in SpringBoard's tree, so nothing could be typed; the simulator also never lists an app's items (brief 4.6) | 2 tries | NOT TESTED | SIMULATOR | r4/iphone17pro-p6-springboard/0011, r6/iphone17pro-p6-springboard/0012 |
| N09 | both | "1. Home: tap any band to open it, then Read." | Band 3 opens to its card with Read; Read opens "Who learns faster, a toddler or a chatbot?"; Back returns to Home | 2 of 2 | OK | | r4/iphone17pro-q2-notes-again/0002, 0003, 0005; r6/ipadpro13-q3-notes/0002, 0003, 0005 |
| N10 | both | "The open card's illustration moves (Reduce Motion stops it)." | My measure (mean difference of three pictures 0.8 s apart, drawn at 48 by 48) gives 0.01 on the iPad's open card and 0.00 with Reduce Motion on (iPhone  r6 and iPad r8): too coarse to tell a slow drawing from a still one, and still pictures cannot show motion | 1 without, 2 with Reduce Motion | NOT TESTED | HARNESS | r6/iphone17pro-p7-reduce-motion/0002, 0003, r8/ipadpro13-p7-reduce-motion/0002, 0003 |
| N11 | both | "2. Gallery: tap Today's picture or any picture to open the viewer. "..." gives Share, Copy link and Save to Photos." | Both open the viewer ("Two Families Under the Elm's Bark" from the grid); "..." shows Save to Photos, Copy link, Share | 4 of 4 | OK | | r6/iphone17pro-q3-notes/0002, 0003, 0015; r3/ipadpro13-p2-notes/0004 |
| N12 | both | "3. Search: tap the magnifying glass and type "thermostat" or "law"." | "thermostat": 1 result, "Where the Light Begins, Experiment 5", its row showing "Thermostat"; it opens the experiment at its top, where the Thermostat line is in view on the iPad and below the fold on the iPhone. "law": 205 results, the first opens the law essay at "Nonsentient, by law" | 3 of 3 | OK | | r4/iphone17pro-q2-notes-again/0014 to 0017, r3/ipadpro13-p2-notes/0010 to 0013 |
| N13 | both | "4. Offline: Settings > Keep for offline > Keep on both rows." | Only one row has Keep (N04) | 5 of 5 | FIX S6-reviewer-01 | APP (notes) | r4/iphone17pro-p3-keep/0001 |
| N14 | both | "When "On this device now" has grown, turn on Airplane Mode and open Home, Gallery, an essay and Search." | It grows from 43 MB to 87 MB. Airplane Mode does not exist on the simulator, so the site was cut instead; Home, Gallery, an essay and Search all open (R18) | 3 of 3 | OK | | r4/iphone17pro-p3-keep/0003, r4/iphone17pro-p4-offline-kept/0001 to 0012 |
| N15 | both | "5. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture. Open the app once first. Tapping the widget opens that picture." | Every step works as written on the iPhone: hold, Edit, Add Widget, search, the three sizes, Add Widget; a tap on the widget opens the app's viewer on "What the Knot Was Holding", the widget's picture ; the same on the iPad | 2 of 2 (iPhone r6, iPad r8); run 4 added the widget but my tap went stale | OK | | r6/iphone17pro-p6-springboard/0001 to 0011, r8/ipadpro13-p6-springboard/0001 to 0011 |
| N16 | both | "6. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch"." | As N08 | 2 tries | NOT TESTED | SIMULATOR | as N08 |
| N17 | both | "7. Reader: open "Artificial Minds and the Law" from Home or Latest. Tap the list button for Contents." | Opens from Latest in 6 to 12 s; the list button shows Contents (a sheet on iPhone, a column on iPad); a row jumps to its chapter ("Outside the United States" at the top) | 6 of 6 | OK | | r6/iphone17pro-q3-notes/0016 to 0018, r3/ipadpro13-p2-notes/0015, 0016 |
| N18 | both | "Scroll: the bars hide and come back." | The top bar (Back, Contents, Share, More) stays in place: after three quick flicks down, after three slow steady drags down, 2 s later, and after scrolling back up. The `Back` button's top stays at 66 points (iPhone) and 36 (iPad) through all of them. The bar hides in neither direction. (These are XCUITest drags; if the app hides its bars only for some other kind of touch, a hand check on a device settles it) | 7 of 7 (iPhone runs 2, 4, 6 quick, run 6 slow; iPad runs 3, 6 quick, run 6 slow) | FIX S6-reviewer-02 | APP | r6/iphone17pro-q3-notes/0019 to 0023, r6/ipadpro13-q3-notes/0023 to 0027, r4/iphone17pro-q2-notes-again/0022, 0023, r3/ipadpro13-p2-notes/0017, 0018 |
| N19 | both | "Links to other websites open in Safari." | Yes (R11) | 3 of 3 | OK | | as R11 |
| N20 | both | "[8. Universal links: only if the links file is live. ...]" | Not tried: it needs the live site, which no tester may visit (brief 4.7) | | NOT TESTED | SIMULATOR | |
| N21 | both | "[9. Send a message, Settings: decided, it opens the contact form on the About page in Safari ...]" | In the simulator build it opens nothing, as the brief says it must (R20); the Safari form could not be seen | 2 of 2 | NOT TESTED | SIMULATOR | r2/iphone17pro-p2-notes/0024 |
| N22 | both | "The reader loads only my site: every other host is blocked" | Consistent with what shows: outside links leave for Safari (R11); blocking itself was not traced | 3 of 3 | OK | | as R11 |
| N23 | iPad | "The app runs on iPhone, iPad (including Split View and Stage Manager) and iPhone Duo, folded and unfolded." | iPhone and iPad full screen yes (R07, R08); the iPad pictures show the window grip of iPadOS windowing; Split View, Stage Manager and iPhone Duo were not tried | | NOT TESTED | SIMULATOR | r3/ipadpro13-p1-release/0007 |
| N24 | both | "It is light mode only." | Info.plist UIUserInterfaceStyle Light; every picture is light | all runs | OK | | job logs `S6R plist` |
| N25 | both | "Privacy policy: Settings > Privacy Policy" | The row reads "Privacy policy" (lower-case p); it opens the policy (R09) | 2 of 2 | POLISH S6-reviewer-04 | APP (notes) | r3/ipadpro13-p1-release/0014 |

## A reviewer's first two minutes, with no notes

"Is this more than a website in a wrapper?" In the first two minutes (runs 2 and 3, `testA`, a frame every 0.7 s and
every tab) a reviewer sees native screens: Home's bands (iPhone) or columns (iPad) with drawings that unroll, a Latest
list with dates, a Gallery grid of 99 pictures, Experiments, a native Settings sheet with text size, Keep for offline
with sizes, About and Privacy policy; Search finds "toddler" in 8 rows while typing; the picture viewer is native (pinch,
swipe, 38 of 99, More with Share, Copy link and Save to Photos); the reader has its own bar with Contents, Share and More.
The widget (three sizes) and offline reading are there; Spotlight could not be seen in the simulator. Nothing on screen
looks like a web page with a browser bar. The essays themselves are web pages in the reader, which a reviewer may notice
by their typography; the native screens around them answer 4.2.

## Apple's guidelines against what the build shows

| Guideline | Apple's sentence | What the build shows | Verdict |
|---|---|---|---|
| 2.1 (a) | "placeholder text, empty websites, and other temporary content should be scrubbed before submission." | No placeholder or test text in the app (R02 to R05). The review notes still hold bracketed lines for the owner ([Out of date ...], [8.], [9.], [Contact ...]); they must go before pasting | OK for the build; notes see S6-reviewer-01 |
| 2.3.1 (a) | "All new features, functionality, and product changes must be described with specificity in the Notes for Review section of App Store Connect (generic descriptions will be rejected) and accessible for review." | The notes are specific, but two of their sentences do not match the build (S6-reviewer-01, -02) | FIX (notes or app) |
| 2.3.10 | "don't include names, icons, or imagery of other mobile platforms or alternative app marketplaces in your app or metadata, unless there is specific, approved interactive functionality." | Only essay prose names Android once ("every Android phone", about Linux); no icon or imagery, nothing in the app's own words | OK (low risk; the owner may want to know) |
| 4 | "Apps that stop working or offer a degraded experience may be removed from the App Store at any time." | Works with the site cut, from a fresh install too (R14, R18) | OK |
| 4.2 | "Your app should include features, content, and UI that elevate it beyond a repackaged website." | Native Home, Latest, Gallery, Experiments, Search, viewer, widget, offline, Save to Photos, iPad layout | OK |
| 4.2.2 | "apps shouldn't primarily be marketing materials, advertisements, web clippings, content aggregators, or a collection of links." | The essays ship inside the app and read offline; outside links go to Safari | OK |
| 4.2.3 (ii) | "If your app needs to download additional resources in order to function on initial launch, disclose the size of the download and prompt users before doing so." | Nothing is needed at first launch (R14); Keep shows "44 MB" before the button | OK |
| 5.1.1 (i) | "All apps must include a link to their privacy policy in the App Store Connect metadata field and within the app in an easily accessible manner." | Settings > Privacy policy, with the app's own section (R09) | OK |
| 5.1.1 (ii) | "Ensure your purpose strings clearly and completely describe your use of the data." | "Saves the picture you chose to your photo library." (R10) | OK |
| 5.1.1 (iii) | "Where possible, use the out-of-process picker or a share sheet rather than requesting full access to protected resources like Photos or Contacts." | Add-only permission, asked at the first Save | OK |
| 5.1.1 (iv) | "Where possible, provide alternative solutions for users who don't grant consent." | After Don't Allow: "Not saved: Photos access is off." with Settings; Share still offers the picture | OK |
| 5.1.1 (v) | "If your app doesn't include significant account-based features, let people use it without a login." | No login anywhere | OK |

## What could not be tested

- Spotlight (notes N08, N16): the simulator's Spotlight field cannot be typed into from XCUITest and never lists an
  app's items (SIMULATOR). A hand check on a device is needed.
- Universal links (notes step [8]): need the live site, which testers may not visit (brief 4.7).
- "Send a message" opening the About form in Safari: the simulator build opens nothing by design (brief); the Safari
  form could not be seen.
- Airplane Mode: not on the simulator; the site was cut on the runner instead, so the app's "no network path at all"
  case is untested.
- Sharing a selected passage "with a link to it": the selection menu shows, its share sheet was never reached by my
  harness (HARNESS).
- Whether the open card's illustration moves, and that Reduce Motion stops it: my picture difference was too coarse
  (0.01 without, 0.00 with Reduce Motion); pictures cannot show motion (HARNESS).
- Split View, Stage Manager and iPhone Duo (folded and unfolded): not tried on these simulators.
- Larger text sizes: only the app's own Larger and Smaller were tried; the system's text sizes are other testers' parts.
- Safari's page after an outside link stayed black in the simulator (Safari's first start); the switch to Safari and
  the way back were seen, the page itself was not.
- Whether the app sends any data (N01): network traffic was not traced.

## Counts

Rows R01 to R20 and N01 to N25 (45 rows): STOP 0, FIX 3 (N04, N13, N18; findings S6-reviewer-01 and -02),
POLISH 2 (R19, N25; findings -03 and -04), OK 33 (N05 counted OK, its selected-passage part listed under What could not be
tested), NOT TESTED 7 (N08, N10, N16, N20, N21, N23, and N05's selected passage counted once), the remaining row R16 is
evidence for S6-reviewer-01 and carries no verdict of its own.

The owner, following his own notes in his first ten minutes, would meet 2 findings: the one Keep where step 4 says
"both rows" (S6-reviewer-01) and the bars that do not hide in step 7 (S6-reviewer-02). The "Keep for offline" link
(-03) shows only with no connection; the "Privacy policy" case (-04) is in the notes' text.
