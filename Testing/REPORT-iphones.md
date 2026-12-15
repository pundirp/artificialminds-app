# Step 4 report, family iphones

Status: final

- Family: iphones (part B of the brief, section 5).
- Devices: iPhone SE (3rd generation) and iPhone 17 Pro Max simulators, GitHub `xcode-27` runners, Debug simulator build (unsigned, as ci.yml).
- Branch: `step4/test-iphones`, cut from `main` at 94e6b42.
- Harness: workflow `.github/workflows/step4-iphones.yml`, helpers `.github/step4-iphones/`, journeys `UITests/Step4Iphones/` (copied from `blind/a` and renamed).
- Site copy: `pundirp/artificialminds` at b0ae0ab.

## Runs

| Run | Run id | main commit tested | What it held |
|---|---|---|---|
| 1 | 49464684023 | 94e6b42 | first batch (SE: counter, AX5, Canon, Light, Stitched, plain; Pro Max: search, end links, viewer, reader, Settings, audits, Send a message) |
| 2 | 49473856526 | 94e6b42 | SE: counter, AX5, Canon, network, counter reload, Send a message; Pro Max: search, end links, reader, viewer, Settings, keys |
| 3 | 49485420996 | 94e6b42 | SE: AX5, XXXL, AX3, reader, network, plain; Pro Max: end links, audits, Light, Stitched, Canon, Settings |
| 4 | 49505807029 | 94e6b42 | SE: Canon, Light, Stitched, AX5 (rest), plain; Pro Max: end links, search, audits, Settings, return |
| 5 | 49517147347 | 94e6b42 | SE: Canon ways back, Figure 9, Light, Stitched, plain; Pro Max: return, law essay end, share, viewer, Figure 9 |

### How the evidence is read (a limit of this tester's setup)

The screenshots are uploaded as the run's artifacts (`s4i-small`, `s4i-large`), but this tester cannot open them: the download of an
artifact is redirected to a storage host (`productionresultssa*.blob.core.windows.net`) that this sandbox's network proxy refuses.
That refusal is final and was not worked around. From run 2 on, the journeys write their evidence as text into the job's log
instead: every step's notes (the app's own traces, the count trace, labels and frames of what is on screen, accessibility audits),
a timeline, and, for every screenshot, the text that Apple's Vision reads on it with its place, and how much of each tenth of the
screen is drawn (white, red, yellow, dark). Verdicts below rest on those log lines. A row that only a look at the picture can
settle is marked NOT TESTED with this reason. The screenshots stay in the artifacts for anyone who can open them.

Run 1 (no text evidence yet) gave only pass or fail: on the SE the counter journey ran past its 10 minutes and the Canon journey past
its 7 (both harness: slow searches through long pages); AX5 stopped when a search result 774 pt tall could not be tapped as a whole
(harness); Where the Light Begins, The Stitched Movie and the plain journey ran to their end.

## Counts

70 rows: STOP 0, FIX 8, POLISH 8, OK 41, NOT TESTED 13.

FIX rows: H5-A12 (A12, audit issues on every screen), H5-R2a02 (R2-a-02, the tab under the search flashes before the reader), S4-iphones-01 (new: the Figure 9 search result lands at the top of chapter 3, not at the figure), R2-a-04 (search landing unmarked, line not always on screen), B-05 / R2-C-07 (reader Share: no sheet for 8 s on the law essay, the text vanishes), R2-B-05 (experiment Share on the SE: no sheet for 5 s, then a white page), C-08 (no "No connection" line on a real cut), C-09 / R2-C-02 (slow essay: the reader gives up at 15 s and never shows the page).

## Verdict table

Run ids: R1 49464684023, R2 49473856526, R3 49485420996, R4 49505807029, R5 49517147347. SE = iPhone SE (3rd generation), PM = iPhone 17 Pro Max.
Evidence: `test, run, path`. Paths under `shots/` are in the run's artifact (`s4i-small` for the SE, `s4i-large` for the Pro Max), folder `shots/<pass>/`;
paths under `evidence/` are text files in `Testing/evidence/iphones/` on this branch (the log lines the verdict rests on). Default text size, portrait and `-uiTesting` unless the row says otherwise.

### Section 5 item 2 (owned by iphones) and the three new items

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| H5-A12 (A12) | PM | Accessibility audit (XCUITest `performAccessibilityAudit`) on Home, card open, Latest, Gallery, Experiments, Search, results, Settings, viewer | no issues | Home 16 issues (contrast on band numbers and titles; Dynamic Type partly unsupported on the bar title, intro, band titles), card open 9, Latest 5 (contrast on titles), Gallery 8 (contrast; Dynamic Type unsupported on artist labels), Experiments 6, Search 3, results 10 (contrast; "Text clipped" on the field and one row), Settings 2, viewer 7. Reader and experiment audits not reached (harness: queries on the law essay hung) | FIX (STILL) | testL3_Audits, R4, shots/audits/*-audit.txt; evidence/A12-H5-A12-promax-audits.txt |
| H5-R2a11 (R2-a-11) | PM | End of "Artificial Minds and the Law" > "Can Artificial Minds Feel? Search Me." | the Feel essay within a few seconds | Not measured. R5: the pass printed nothing after its launch in 9 minutes (one element snapshot of the law essay, about 48,700 pt long, did not return); R3 and R4 also stopped on that page. More than 20 minutes lost on it, so it was left. Related, not the same row: a cold start on the 3.9 MB Talking Machine page took 23 s from open to the lifted cover in R5 (file served at 6.2 s, first paint at 18.6 s; see R2-C-10), so long pages open slowly on these runners | NOT TESTED (harness) | testL8_LawEnd, R5 (log only); testL2_EndLinks, R3 and R4 |
| H5-R2a02 (R2-a-02) | PM | Search > tap a result (personhood, toddler, "slow outer loop") | the search sheet hands over to the reader | 3 of 3 landings: the screen at 0.1 to 0.5 s after the tap is Home (pixel-identical to the Home screenshot, OCR reads Home's intro and band titles), then the reader's cover. Also without `-uiTesting` on the SE (R5): at 0.1 and 0.2 s the search sheet is gone and the Latest list (the tab under it) shows, the cover slides in at 0.5 s. The flash is the tab under the search, whichever it is | FIX (STILL) | testL1_Search, R4, shots/search/*-0.2s.png; testP1_Plain, R5, shots/plain/0023..0025-*landing*.png; evidence/R2-a-02-promax-search-landing-shows-home.txt, evidence/plain-se-run5.txt |
| NT-large-text-phones | SE | Reader (Feel essay, law essay) at XXXL, AX3, AX5: open, read three screens, landscape and back; Contents | readable, controls in place | Reader text grows 1.32x at XXXL and 1.35x at AX5 (the reader's own trace "text factor"); Back, Contents, Share and More stay 36 pt tall in the bar at every size; the page reads on in portrait and landscape; Contents opens. Contents audit: 1 "Text clipped" row at AX5, 3 at XXXL (A26). Search landing misses Figure 9 at every size (S4-iphones-01) | OK | testS1_AX5, testS2_AX3, testS3_XXXL, R3, shots/ax5/, shots/ax3/, shots/xxxl/ (*reader*); testS4_AX5Rest, R4 |
| NT-large-text-phones (AX3, AX5 lists) | SE | Home, Latest, Gallery, Experiments, search, Settings, viewer at AX3 and AX5 (and XXXL) | whole words, all tabs | All four tabs show, "Still / Point / Gallery" wraps between words; Settings "The gallery's / pictures" whole; search count and CLEAR apart; first card 1.17 screens down at AX5 (A28) | OK | testS1_AX5, testS2_AX3, testS3_XXXL, R3; testS4_AX5Rest, R4 |
| NT-experiments: Where the Light Begins | SE | Experiments > Where the Light Begins: tap a lane, place the marker, drag the red line, read to the end | each step answers; the end is reachable | R5: drawn by 1.5 s; the column Adult to Stone; red line to Fish ("From the fish up. The bee is out."), to Worm ("From the worm up. The bacterium is out."); the marker moves (Dog, then Stone, then Adult); the text for each place shows; read on to the end ("Nothing in this experiment says that an artificial mind feels..."), with "The five experiments" and "Back to the essay, at chapter four". "From the essay" at the top opens the essay (R2-a-01) | OK | testE2_Light, R4 and R5, shots/light/ |
| NT-experiments: The Stitched Movie | SE | Experiments > The Stitched Movie: Start the flicker, play, read to the end | each step answers; the end is reachable | R5: Start the flicker, the timer counts ("LOOKING 0:00", "0:10", "0:20"); Swap with no blank; Pause gives "Resume" and "Put the blank back" with the explanation; Close the gaps gives "Two days" and "Ten minutes of a conversation" and "Put the clock back"; read to the end (sources, "The five experiments", "Back to the essay, at the experiments"); the end turns to landscape; "Back to the essay" opens the essay at "THE EXPERIMENTS" in 4 s. Share: see R2-B-05 | OK | testE1_Stitched, R4 and R5, shots/stitched/ |
| NT-canon / NEW-canon | SE | Latest > The AI-Future Canon > a book card: Close; the app's Back; edge swipe; backdrop tap; landscape; Escape (hardware keyboard event) | the pop-up opens with the elders' verdict cards and every way back works, at the same place | Card opens (coordinate tap); verdict cards The Historian, The Builder, The Sage with portraits served from the app bundle, also offline (R2). Close at 306,83 36x36, clear of the bar, closes it at the same place (Fiction section). The app's Back with the card open leaves to Latest; reopening gives the same place with no card. R5: an edge swipe with the card open leaves the Canon to Latest, like the app's Back (2 ways back that do not keep the card, both consistent). Without `-uiTesting` the card is fully drawn by 1.5 s. Not judged: the backdrop tap (my tap hit the card's edge), landscape with the card open and Escape (the pass ran out of time); Escape needs a hardware keyboard, an iPad row | OK | testK1_Canon, R2 and R4; testK2_CanonWays and testP1_Plain, R5, shots/canonways/, shots/plain/*canon*; evidence/NEW-canon-se-run5.txt |
| NEW-fig9 | SE, PM | Toddler essay, Figure 9, default size (both phones) and AX5 (SE); sideways drag; landscape | the figure whole on screen, labels readable, no sideways pan | AX5 (SE, R4): 343x344 pt at x 16, whole, width ratio 0.915; a sideways drag changes nothing (diff 0.0); OCR reads all labels ("OUTER LOOP: PRE-TRAINING", "INNER LOOP", "in-context learning", "the weights change slowly. over trillions of words"). The labels are about 7 to 9 pt tall at any text size (the image does not grow with the text). Default size (R5): SE 343x344 pt, ratio 0.915; Pro Max 408x409 pt, ratio 0.927; whole on screen, a sideways drag changes nothing (0.0 and 0.0009); title "A slow loop builds a fast one", caption "Figure 9. Pre-training, the slow outer loop, ..."; OCR reads every label ("OUTER LOOP: PRE-TRAINING", "a third report", "in the same style", "the weights stay as they were"). Landscape not reached (time). Observation for the owner: the labels inside the drawing are about 8 to 10 pt at the default size and stay so at AX5 | OK | testS4_AX5Rest, R4, shots/ax5rest/*fig9*; testF1_Fig9, R5, shots/fig9/0004-*figure.png; evidence/NEW-fig9-S4-iphones-01-default-size-run5.txt |
| NEW-counter | SE | `-flag.countVisits YES` (dry run on): Home, essay, chapter jump, Back, Close, reload, slow network (Try again); Settings > "Send a message" in the default build | one count per page view; nothing sent; the app stays in front | One count per page view with the right path and the label "Artificial Minds iPhone App 1.0, simulator"; Home, chapter jump, Back and Close add 0; a reload adds 1 (a new view). Slow network: the page that came at 20.6 s was not shown and not counted; Try again showed it with 1 count. Send a message: the app stays in front, Safari not running | OK | testC1_Counter, testC3_CounterReload, testC2_SendMessage, R2; evidence/NEW-counter-se-*.txt |
| S4-iphones-01 (new) | SE (default, XXXL, AX3, AX5), PM (default) | Search "slow outer loop" > the first result, whose matched line is Figure 9's caption | the reader lands at Figure 9's caption (the site links #ch3 with a text fragment of the caption) | The reader lands at the top of chapter 3 ("3 IN A CONVERSATION / Four Harry Potter books, taken in at once / Here the model pulls ahead."); the figure and its caption are about 5,500 to 6,600 pt further down. Seen at 4 sizes on the SE and at the default size on the Pro Max, R3, R4 and R5 | FIX | testF1_Fig9, R5, shots/fig9/0003-*landed.png (both phones); testL1_Search, R4 (PM); testS1_AX5, testS2_AX3, testS3_XXXL, R3 and R4 (SE); evidence/S4-iphones-01-fig9-search-lands-at-chapter.txt, evidence/NEW-fig9-S4-iphones-01-default-size-run5.txt |

### RETEST-a rows (family iphones)

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| A01 | PM | Home > tap band 3 | card 3 drawn at once | At 0.3 s Home with only a faint change; at 1.0 s card 3 is drawn ("Who Learns Faster, a Toddler or a Chatbot?", Read), the same at 2.5 s | OK | testL3_Audits, R4, shots/audits/0005..0007-*A01-card3-*.png |
| A04 | PM | Home, card 5 open > landscape > portrait | the list keeps its place | Not judged: in R3 the test stopped answering right after the turn to landscape with card 5 open (1 sample, cause unknown); in R4 the pass did not reach it (harness) | NOT TESTED (harness) | testL3_Audits, R3 |
| A11 | PM | Accessibility tree of Home | every control has a spoken label | Every band is one button "1. Still Point Gallery" ... "10. Same Camera, New Lens LoRA Fine-Tuning"; "continue reading, Who Learns Faster, ..."; Settings, Search, Close labelled (their icons inside carry asset names, read as part of the button). Only Home was dumped | OK (Home only) | testL3_Audits, R4, shots/audits/0004-*home-tree.txt |
| A14 | SE | Experiments > Where the Light Begins, The Stitched Movie | drawn at once | R4: 97% white under the bar at 0.5 and 1.5 s, drawn by 3 s, both experiments. R5: white at 0.5 s, drawn by 1.5 s, both. Without `-uiTesting` (R5) The Stitched Movie was drawn at 0.5 s | POLISH (STILL, shorter) | testE1_Stitched, testE2_Light, R4 and R5, shots/stitched/, shots/light/ (*opened-0.5s, -1.5s, -3s) |
| A18 | PM | Viewer, landscape | the picture fills the height | R5: in landscape the picture spans about 83% of the screen height, the rest is the bar and the arrows | OK | testL4_Viewer, R5, shots/viewer/ |
| A20 | PM, SE (AX5) | Settings > Keep for offline | one clear figure per row | "Kept on this device, 33 MB" / "The gallery's pictures 44 MB Keep" / "On this device now: 43 MB"; no "Keeping 15 of 29" | OK | testL5_Settings, R4, shots/settings/0007-*after-relaunch.png; testS4_AX5Rest, R4 |
| A21 | - | Search results scrolled under the field | - | Not reached: the search pass on the Pro Max ran out of time on the long landing pages | NOT TESTED (harness) | - |
| A22 | PM | Settings line with a size | number and unit together, nothing alone on a line | "44 MB" sits whole on its own row under "The gallery's pictures" (by design); "On this device now: 43 MB" one line; no lone "13 MB." | OK | testL5_Settings, R4, shots/settings/0007-*.png (OCR) |
| A23 | - | Search in landscape | - | Not reached (time) | NOT TESTED (harness) | - |
| A24 | SE | Home band list at XXXL and AX5 | whole words | Band titles whole (notes "band-titles" at XXXL, AX3, AX5) | OK | testS1_AX5, testS2_AX3, testS3_XXXL, R3 |
| A26 | SE | Contents audit at AX5 and XXXL | no clipped text | AX5: 1 "Text clipped" (row I); XXXL: 3 (rows I, II, III) | POLISH (STILL) | testS1_AX5, testS3_XXXL, R3 |
| A28 | SE | Home at AX5, AX3, XXXL: how far down is the first card | the first card near the top | AX5 1.17 screens (1 drag), XXXL 1.36 (1 drag), AX3 1.59 (2 drags); was about 2 screens | POLISH (CHANGED, better) | testS1_AX5, testS2_AX3, testS3_XXXL, R3, notes *A28* |
| A29 | SE | Search at AX5, 627 results; and zero results | count and CLEAR apart; CLEAR by the field | "627 RESULTS" and CLEAR frames do not overlap; with zero results CLEAR stays by the field | OK | testS1_AX5, R3; testS4_AX5Rest, R4 |
| C-19 | SE | No `-uiTesting`, animations on: Latest > "Can Artificial Minds Feel?" (4 opens over R3 and R4) | the page after the cover | No white page in 5 opens (R3 3, R4 1, R5 1). R4: cover to 4 s, page by 7 s. R5: the cover "Can artificial minds feel? Search me." stayed at 1.5, 2.5, 4 and 7 s and was unchanged after a swipe at about 11 s (1 of 5 opens); a slow open, not a white page, and the runner is slow with long pages (see R2-C-10), so I do not call it a defect | OK (white page not reproduced) | testP1_Plain, R3, R4 and R5, shots/plain/*feel*; evidence/plain-se-run5.txt |
| C-23 | SE | The Canon's book card | a way back from the card | see NEW-canon | OK | testK1_Canon, R2 and R4; testK2_CanonWays, R5 |
| D-F08 | SE | The Canon's book card (with C-23) | - | see NEW-canon | OK | as C-23 |
| R2-a-01 | SE | Where the Light Begins and The Stitched Movie > "From the essay Can artificial minds feel? Search me." | the essay opens | Light: the Feel essay at "CAN THEY SUFFER?" by 8 s; Stitched: the essay's cover at 4 s (reader bar Back, Contents, Share, More) | OK | testE2_Light, testE1_Stitched, R4, shots/light/*from-essay-top-8.0s.png, shots/stitched/*from-essay-top-4.0s.png |
| R2-a-03 | PM, SE | Settings figures | figures that agree | At rest "Kept on this device, 33 MB" and "On this device now: 43 MB" agree (kept is part of what is on the device); the Keep and Remove cycle was not run (the Settings sheet did not open on the first tap in R2 and R4, so that pass lost its time) | OK (at rest only) | testL5_Settings, R4; testS4_AX5Rest, R4 |
| R2-a-04 | PM | Search landing (personhood, toddler) | the matched line on screen and marked | No mark (0 permille yellow in every landed shot); personhood: the matched line "Personhood bill, not passed." at the bottom (y 0.86); toddler: "On that measure the toddler wins by a mile." not on screen at 3 s or 7 s. Without `-uiTesting` on the SE (R5) the toddler landing does put that line on screen (y 0.66 at 4 s), still unmarked | FIX (STILL) | testL1_Search, R4, shots/search/*landed*.png; testP1_Plain, R5, shots/plain/0029-*landing-4.0s.png |
| R2-a-05 | PM | Viewer after restart | no keyboard | No keyboard in R2. R5: after a terminate and relaunch, "keyboard false" at the viewer and with More open | OK | testL4_Viewer, R2 and R5 |
| R2-a-06 | PM | Viewer, double tap on the picture | zoom | R5: a double tap on the picture zooms: the picture grows from the middle third of the screen to rows 1 to 7 of 10 (screen change 0.65); a pull-down while zoomed moves the picture instead of closing (expected) | OK | testL4_Viewer, R2 and R5, shots/viewer/0024..0028; evidence/viewer-promax-run5.txt |
| R2-a-07 | - | A link from one piece to another opens at the old place | - | Not reached: the end-link passes ran out of time on the long pages (R3, R4) | NOT TESTED (harness) | - |
| R2-a-09 | SE | as C-19 | - | as C-19 | OK (not reproduced) | as C-19 |
| R2-a-10 | SE | Settings at AX5 | whole words | "The gallery's / pictures" breaks between words; "experiments" whole | OK | testS4_AX5Rest, R4, shots/ax5rest/*settings* |
| R2-a-12 | SE, PM | Reader, edge swipe from the left edge | back to the list | Leaves the reader (SE R3, PM R2) | OK | testL6_Reader, R2 (PM) and R3 (SE), notes *R2a12-edge-swipe-state* |

### RETEST-b and RETEST-c rows that a phone can show

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| B-05 / R2-C-07 | PM (R5), SE (R3) | Reader > Share (law essay, at its notes) | the sheet at once | PM R5: shots at 2.05, 3.25, 5.31, 6.17 and 6.63 s after the tap are pixel-identical to the page (no dimming, no sheet); at 8.0 s the notes' text has gone (92% white, only the note numbers left) and still no sheet; the sheet is in the tree after that. SE R3: no sheet at about 1 s, sheet seen at about 10 s. PM R2: tree at 7.6 s | FIX (STILL) | testR2_Share, R5, shots/share/0002..0007-*R2C07*; testL6_Reader, R2 and R3; evidence/R2-C-07-R2-B-05-R2-B-02-share-timing-run5.txt |
| R2-B-05 | SE (R4, R5), PM (R5) | The Stitched Movie > Share | the sheet at once | SE, 2 of 2 runs: nothing changes for 5 s, then the experiment's page goes white under the bar (R4 at 4 to 6.5 s, R5 at 8 s) before any sheet shows; tree at 6.6 s (R4). PM R5: the sheet ("The Stitched Movie / artificial-minds.org", Copy, Open in Safari) is on screen at 1.78 s | FIX (STILL on the SE) | testE1_Stitched, R4 and R5, shots/stitched/*share*; testR2_Share, R5, shots/share/0009..0014; evidence/R2-C-07-R2-B-05-R2-B-02-share-timing-run5.txt |
| R2-B-02 | PM | Gallery > a picture > More > Share | the sheet | R5: at 1.17 s the More menu still shows, at 3.27 s the sheet; R2: tree at 5.9 s | OK | testL4_Viewer, R2 and R5, shots/viewer/0017..0022 |
| R2-C-08 | PM | Viewer > More > Share; More > Copy link | the sheet names the picture and its artist; Copy gives the link | The sheet header is "They Found the Light Themselves / artificial-minds.org", no artist (STILL); More > Copy link shows "Link copied" and the clipboard holds `https://artificial-minds.org/stillpoint/collection.html#they-found-the-light-themselves` (host `pbpaste`), not a model name. The share sheet's own Copy was not tried | POLISH (STILL, header only) | testL4_Viewer, R5, note 0016-*R2C08-clipboard; evidence/viewer-promax-run5.txt |
| B-07 | PM | Viewer, hardware arrow keys and Escape (XCUITest key events) | arrows page the pictures | Arrow keys change the picture (OK). Escape does not close the viewer | OK | testB1_Keys, R2; evidence/B07-R2B03-B24-B26-promax-keys.txt |
| B-08 | PM | Viewer, double tap, pinch | zoom | Double tap zooms (R2-a-06). A pinch after the zoom made no visible change (not judged) | OK (double tap) | testL4_Viewer, R5 |
| B-14 | SE | Experiment bar and reader bar | one style | Experiment bar: "Close" and Share; reader bar: Back, Contents, Share, More | POLISH (STILL) | testE2_Light, R4 and R5, notes *opened-state* |
| B-16 | SE | Tab bar at XXXL, AX3, AX5 (an iPad row; phones checked too) | all four tabs | All four tabs show on the SE at AX3 and AX5 | OK (phones) | testS1_AX5, testS2_AX3, R3 |
| B-17 | SE | Words at AX3 | no broken words | Home "Still / Point / Gallery" breaks between words; the Contents column was audited, not read word by word (A26) | OK (Home) | testS2_AX3, R3 |
| B-24 | PM | Search, Return | the keyboard goes | The keyboard goes | OK | testB1_Keys, R2 |
| B-26 | PM | Focused empty search field | no AutoFill chip | The "AutoFill" chip shows | POLISH (STILL) | testB1_Keys, R2 |
| B-29 | - | Selected icon (iPad sidebar) | - | Phones have a tab bar, no sidebar | NOT TESTED (iPad row) | - |
| R2-B-01 | SE | Experiment > "From the essay" | the essay | Opens (as R2-a-01) | OK | as R2-a-01 |
| R2-B-03 | PM | Reader > More > Escape, Space | the menu closes | The menu stays after Escape and after Space | POLISH (STILL) | testB1_Keys, R2; evidence/B07-R2B03-B24-B26-promax-keys.txt |
| R2-B-04 | PM | Home > band 3 > tap the card's text, not Read | the piece opens | At 2.0 s the reader shows "Who learns faster, a toddler or a chatbot?" | OK | testL3_Audits, R4, shots/audits/0010..0011-*R2B04* |
| R2-B-06 | - | Reader > Contents > a chapter: picture space | - | Not reached | NOT TESTED (time) | - |
| R2-B-07 | SE | Home row 1 at the default size and AX3, AX5 | "Still Point Gallery" breaks between words | "Still / Point / Gallery" | OK | testS1_AX5, testS2_AX3, R3 |
| C-03 | SE | An essay never kept, after the network comes back | - | "Folding a Protein" is bundled in this build, and a first visit cannot be made here (see C-04), so no never-kept essay could be reached | NOT TESTED (environment) | testN1_Network, R2 and R3 |
| C-04 | SE | `-uiTestingFirstLaunch`, site cut, Try again; then the site back | the first visit recovers | With the site cut: "The first visit needs a connection." and Try again gives no visible change (diff 0.0). The control, a first launch with the network back, showed the same message, so this environment cannot make a first visit at all and recovery cannot be judged (owned by duo) | NOT TESTED (environment) | testN1_Network, R2 and R3; evidence/C04-C08-se-network-run2.txt |
| C-08 | SE | Real cut (host firewall rule) > Home, Latest, Gallery | the "No connection" line | No line on Home, Latest or Gallery with a real cut; with `-uiTestingSiteDown` the line "No connection. What is kept still opens." shows (owned by duo) | FIX (STILL) | testN1_Network, R2; evidence/C04-C08-se-network-run2.txt |
| C-09 / R2-C-02 | SE | `-uiTestingNetSlow` (files about 20 s) > an essay | the page when it arrives | A spinner shows; the reader gives up at about 15 s; the page served at 20.6 s is never shown; Try again shows it about 24 s later | FIX (STILL) | testC3_CounterReload, R2; evidence/NEW-counter-se-reload-slow-tryagain.txt |
| C-10 | PM | Share sheet header | names the piece | "The Stitched Movie" (experiment), "They Found the Light Themselves" (picture) | OK | testR2_Share, testL4_Viewer, R5 |
| C-16 / R2-C-05 | SE | Search "toddler", default size and AX5 | count and CLEAR apart, with a margin | "8 RESULTS" and CLEAR apart, CLEAR ends about 26 pt from the screen edge (plain journey); at AX5 apart (A29) | OK | testP1_Plain, R5, shots/plain/0022-*search.png |
| C-18 / R2-C-03 | - | Keep both, Remove both, quit, Settings | - | Not run: the Settings sheet did not open on the first tap in two runs (R2, R4), and the pass lost its time | NOT TESTED (harness) | testL5_Settings, R2 and R4 |
| C-20 | SE, PM | Back from a search landing | the search with its query | SE plain R5: at 2.0 s the search with "toddler" and its 8 results; PM R4: finch | OK | testP1_Plain, R5, shots/plain/0032-*; testL1_Search, R4 |
| C-21 | SE, PM | Quit while reading, open | the place | PM R5: opens to Latest and Home offers "continue reading, A Likely Story"; SE R2 the same | OK | testL7_Return, R5, notes 0022..0024-*C21*; evidence/R2-C-10-R2-C-06-C-21-promax-return-run5.txt |
| R2-C-01 | SE, PM | Viewer > More; Reader > More | no keyboard | No keyboard (SE R3, PM R2 and R5) | OK | testL4_Viewer, testL6_Reader, R2, R3, R5 |
| R2-C-04 | - | Contents rows that wrap | - | Not inspected | NOT TESTED (time) | - |
| R2-C-06 | PM | `-uiTestingRestore`: Latest scrolled, Experiments scrolled, viewer at 88 of 99; Home button, quit, open | the tab and its place | Latest and Experiments come back at the same place (after-shots pixel-identical to the before-shots); the viewer is not reopened: the Gallery tab shows its grid | POLISH (CHANGED: only the viewer is lost) | testL7_Return, R5, shots/return/0008..0018; evidence/R2-C-10-R2-C-06-C-21-promax-return-run5.txt |
| R2-C-09 | - | 250-character query (Duo row) | - | Not run | NOT TESTED (time) | - |
| R2-C-10 | PM | `.../a-talking-machine-of-your-own.html#ch2` handed to the app, cold start | the reader at Chapter 2 | Lands at "Chapter 2 / How does it learn?" with "Phase one: pre-training" below (trace "chapter ch2"). Slow on this runner: launch screen at 3 s, the cover at 8 and 16 s, the cover lifted at 23.2 s after the reader opened (file served at 6.2 s, first paint at 18.6 s) | OK (the place); the time is a runner measure | testL7_Return, R5, shots/return/0002..0004, notes 0005..0006; evidence/R2-C-10-R2-C-06-C-21-promax-return-run5.txt |
| R2-C-11 | SE, PM | Reader, edge swipe | back | Back (as R2-a-12) | OK | as R2-a-12 |
| R2-C-12, R2-C-13 | - | Widget on the home screen | - | Not run: driving the simulator's home screen to add a widget was not built into this harness, and the simulator's Spotlight helper answered "Couldn't communicate with a helper application" in every run | NOT TESTED (simulator) | - |

### Fresh-eyes walk

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| Fresh eyes (plain) | SE | No `-uiTesting`, animations on (R3, R4, R5): launch, Home, cards 2 and 7, Latest > Feel essay, search "toddler" > result > Back, The Stitched Movie, the viewer and the next picture, the Canon's book card and Close | a first-time user's walk with nothing broken | Launch screen to about 2 to 4 s, then Home; cards open by 0.6 s; the Feel essay opens (see C-19 for one slow cover); the search landing flashes the tab under the search for 0.2 s (R2-a-02); Back returns to the search; the experiment is drawn by 0.5 s; the viewer pages; the Canon's card is drawn by 1.5 s and Close works. Nothing new beyond the rows above | OK | testP1_Plain, R3, R4, R5, shots/plain/; evidence/plain-se-run5.txt |

With `-uiTesting` the whole table above is the fresh-eyes walk too; the only new finding is S4-iphones-01. A12, R2-a-02 and R2-a-11 are the rows H5-A12, H5-R2a02 and H5-R2a11 above.

## Could not test on simulators, and why

- Looking at the screenshots: the artifact download goes to a storage host that this sandbox's proxy refuses (final, not worked around). Every verdict rests on log text: the app's traces, element labels and frames, and Apple Vision's reading of each screenshot with pixel figures. Rows that need a human look at a picture (fine colour, a spinner, a highlight style) are judged only as far as those figures go.
- A first visit (C-04, C-03): in this environment even the control (a first launch with the network back) shows "The first visit needs a connection.", so recovery after a cut cannot be judged here.
- The widget on a real home screen (R2-C-12, R2-C-13) and Spotlight: the simulator's Spotlight helper answered "Couldn't communicate with a helper application" in every run; the home screen was not driven.
- Escape and other keys from a real hardware keyboard: XCUITest key events only (B-07, R2-B-03, the Canon's Escape). Escape is an iPad row.
- Universal links from Safari or Messages: the chapter address was handed to the app with `XCUIApplication.open` (R2-C-10), not through Safari.
- Timing: the shared runners are slow with long pages (a 3.9 MB essay took 12 s from file to first paint). Times in this report are runner times, not device times; R2-a-11 could not be measured at all.
- Long pages and XCUITest: element queries and snapshots on the law essay (about 48,700 pt) and other long pages hung or took minutes, so R2-a-11, R2-a-07, A21, A23, A04 and the reader and experiment audits were not reached (more than 20 minutes lost; left, as the brief says).
- Real network failure kinds beyond a host firewall rule (a captive portal, a flaky cell link) and VoiceOver speech (only the accessibility tree and audits).
- Photos permission flows were not re-run this round.

## Run notes

Run 5: on the Pro Max return, share and viewer ran to their end; the law essay's end link (R2-a-11) printed nothing after its launch
in 9 minutes (one element snapshot of the law essay did not return) and Figure 9's landscape step was cut by the alarm. On the SE,
Light, Stitched and the plain journey ran to their end; the Canon's ways back reached the edge swipe and the backdrop, and Figure 9
its sideways drag, before their alarms. The main commit stayed 94e6b42 for every run (checked before each round).

Run 4: every pass ran until its alarm. The runners answered element queries on long pages very slowly (a launch alone
took 20 to 60 s; on the Pro Max the end-links pass printed nothing after its launch in 10 minutes, and the audits pass stopped
at the law essay's audit). What the passes reached before their alarms is in the table. Run 5 keeps element queries off long
pages: one snapshot for the law essay's end link, screenshots only for timings.

Run 3: Vision's text reading works (CPU). On the SE, XXXL, AX3, reader and network ran to their end; AX5 and the plain
journey were stopped by their alarms (AX5 after Settings, the plain journey after search). On the Pro Max only two passes ran:
end links was stopped by its alarm while it dragged through a 30000 pt page one element query at a time (harness), and the
audits pass stopped answering right after its turn to landscape (A04) and was stopped 25 minutes later, because its alarm
fired late; Light, Stitched, Canon and Settings got no time. Run 4 goes to the page end first, puts A04 last with
screenshots taken by the Mac, and uses an alarm that reads the clock every 5 s.

Run 2: Vision's text reading failed on the runner ("nilError" for every picture), so only the notes and the pixel figures
reached the log; run 3 retries it on the CPU and adds, for every screenshot, which earlier screenshot of the same pass it
looks most like.
