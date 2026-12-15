# Step 4 summary: final blind tests of Artificial Minds 1.0 before TestFlight build 8

This file gathers the four final tester reports of step 4. It copies their findings and adds none. Every verdict below is the tester's own.

## 1. What was tested, and by whom

Every tester reports that every one of its runs tested `main` at 94e6b4282a4aaa40277f8a23270d40b3fd62df5e (94e6b42). All four reports say "Status: final".

| Family | Branch | Last commit | Devices | Runs used |
|---|---|---|---|---|
| webkit | `step4/test-webkit` | f513a5d4f9aad2e4bfd6123604cca39e04fd1494 | Playwright 1.66.0 WebKit on Linux (GitHub `ubuntu-24.04`), 34 sizes, text at xs, default and xxxl | 3 of 5: 49464294998, 49467149696, 49471221175 |
| iphones | `step4/test-iphones` | 4cf034c42afdcb94f8e8374120005953c0880b0c | iPhone SE (3rd generation), iPhone 17 Pro Max simulators | 5 of 5: 49464684023, 49473856526, 49485420996, 49505807029, 49517147347 |
| ipads | `step4/test-ipads` | 6695f588ce1ea3a1e397be30cdd106cef1669d86 | iPad mini, iPad Pro 13-inch (M5) simulators | 5 of 5: 49464602342, 49472199028, 49480415125, 49499452474, 49511957348 (a sixth start, 49500135102, was cancelled before any job began and used no runner) |
| duo | `step4/test-duo` | d352093e82b5da96ae1c11f861ce1b216c5580a6 | iPhone Duo (cover display), iPhone 17 simulators | 5 of 5: 49464818951, 49477857317, 49491921080, 49506676108, 49517959945 |

All four used the site repository at b0ae0ab as the site copy.

## 2. Counts per verdict

Counted from the verdict tables: one count per table row, by the verdict word the row starts with. A row such as "POLISH (network back: NOT TESTED)" counts as POLISH, and "NOT TESTED (real widget); preview OK" counts as NOT TESTED.

| Family | Table rows | STOP | FIX | POLISH | OK | NOT TESTED |
|---|---|---|---|---|---|---|
| webkit | 37 | 0 | 9 | 13 | 13 | 2 |
| iphones | 70 | 0 | 8 | 8 | 41 | 13 |
| ipads | 61 counted (64 in the table) | 0 | 8 | 14 | 36 | 3 |
| duo | 50 | 0 | 7 | 7 | 27 | 9 |
| Total | 218 counted | 0 | 32 | 42 | 117 | 27 |

The webkit, iphones and duo header counts match these counts. The ipads header counts per row id (FIX 7, POLISH 14, OK 28, NOT TESTED 7) differ from its table, so the table count is used here: three ipads rows say only "superseded" and carry no verdict, so they are not counted.

## 3. STOP and FIX entries

There are no STOP rows. There are 32 FIX rows; after merging the rows that describe the same defect, there are 22 FIX entries. Eight entries below merge rows: five merge rows from two or three families, and three merge rows that one report itself ties together (webkit's canon rows, and ipads' two rows on one end link). Evidence paths are on the branch of the family named. Paths under `shots/` are in the run's artifact, not on the branch.

### 3.1 Found by more than one family (merged)

**F1. A search result landing shows the screen under the search before the reader (merged: iphones H5-R2a02, ipads R2-a-02, duo H5-R2a02).**

- iphones, H5-R2a02 (R2-a-02), iPhone 17 Pro Max (and the SE without `-uiTesting`). Steps: Search, tap a result (personhood, toddler, "slow outer loop"). Expected: the search sheet hands over to the reader. What happened: 3 of 3 landings: the screen at 0.1 to 0.5 s after the tap is Home (pixel-identical to the Home screenshot, OCR reads Home's intro and band titles), then the reader's cover. Also without `-uiTesting` on the SE (R5): at 0.1 and 0.2 s the search sheet is gone and the Latest list (the tab under it) shows, the cover slides in at 0.5 s. The flash is the tab under the search, whichever it is. Verdict: FIX (STILL). Evidence: `Testing/evidence/iphones/R2-a-02-promax-search-landing-shows-home.txt`, `Testing/evidence/iphones/plain-se-run5.txt`; testL1_Search, run 49505807029, `shots/search/*-0.2s.png`; testP1_Plain, run 49517147347, `shots/plain/0023..0025-*landing*.png`.
- ipads, R2-a-02, iPad Pro 13-inch. Steps: Search toddler, third result. Expected: no Home between search and reader. What happened: at 0.1 s Home (bands, Still Point Gallery) is on screen; at 0.4 s the reader at the line. Verdict: FIX. Evidence: no file on the branch; testK1Search, run 49480415125, job log notes `landing-0.1s-look`, `landing-0.4s-look`.
- duo, H5-R2a02 (R2-a-02), iPhone 17 (also seen on the Duo cover). Steps: Search "toddler", tap the first result, measured at 0.2, 0.5, 0.9, 1.5, 3, 6 s. Expected: the reader opens over the search. What happened: at 0.2 s and 0.5 s the screen is Home (its bands and pictures, ink 20 percent, the same map both times); at 0.9 s the reader. On the Duo cover (run 5) the search was opened from the Gallery tab and at 0.2 s the Gallery shows, the reader's cover at 0.5 s; without any test switch on the iPhone 17 the Experiments list shows at 0.2 s. A flash of the screen under the search, on both devices. Verdict: FIX (still). Evidence: `Testing/evidence/duo/search-landing-iphone17-run4.txt` (-005 to -007), `Testing/evidence/duo/specifics-duo-run5.txt` (-013, -018, -019), `Testing/evidence/duo/live-iphone17-run5.txt` (-047, -059).

**F2. A slow page is never shown: the reader gives up at about 15 s (merged: iphones C-09 / R2-C-02, ipads R2-C-02 / C-09, duo C-09 / R2-C-02).**

- iphones, iPhone SE. Steps: `-uiTestingNetSlow` (files about 20 s), open an essay. Expected: the page when it arrives. What happened: a spinner shows; the reader gives up at about 15 s; the page served at 20.6 s is never shown; Try again shows it about 24 s later. Verdict: FIX (STILL). Evidence: `Testing/evidence/iphones/NEW-counter-se-reload-slow-tryagain.txt`; testC3_CounterReload, run 49473856526.
- ipads, iPad mini. Steps: `-uiTestingNetSlow -flag.countVisits YES`, How Attention Works, wait, Try again. Expected: the page when it arrives. What happened: spinner state to 10 s; "This did not load." from 17 s. The trace shows the page committed at 21.3 s, yet at 25 s the failure line is still shown. Try again: failure line again at 15 s; the page commits at about 21 s after it and is still not shown at 30 s. The page that arrives late is never shown. Verdict: FIX. Evidence: `Testing/evidence/ipads/r3-mini-netslow-and-reload.txt`; testE4CounterReload, run 49480415125, notes `slow-3s` to `slow-25s`, `slow-25s-look`, `slow-again-30s-look`, `slow-trace`.
- duo, iPhone 17. Steps: `-uiTestingNetSlow`, Latest, How Attention Works, Try again. Expected: the page when it arrives, or a failure with a Try again that works. What happened: spinner, then "This did not load. / Try again" at 15.7 s; Try again: spinner, the failure again at 16.8 s, then the page shown at 48.6 s (one count). The reader still gives up before a slow page arrives. Verdict: FIX (still). Evidence: `Testing/evidence/duo/NEW-counter-iphone-reload-tryagain.txt`; Step4DuoPhoneTests.test12CounterMore, run 49477857317.

**F3. No "No connection" line when the network is really cut (merged: iphones C-08, duo H5-C08 / C-08 on the iPhone 17).**

- iphones, C-08, iPhone SE. Steps: real cut (host firewall rule), then Home, Latest, Gallery. Expected: the "No connection" line. What happened: no line on Home, Latest or Gallery with a real cut; with `-uiTestingSiteDown` the line "No connection. What is kept still opens." shows. Verdict: FIX (STILL). Evidence: `Testing/evidence/iphones/C04-C08-se-network-run2.txt`; testN1_Network, run 49473856526.
- duo, H5-C08 / C-08, iPhone 17. Steps: site cut from the Mac (pf and hosts, curl check 000), fresh folder: Home, Latest, Gallery, Experiments; again after opening pieces. Expected: a line telling the user there is no connection. What happened: no offline line on any tab, before or after opening pieces, in runs 2 and 3 (the cut was checked: 000); every piece opened came from the app's copy, so nothing failed in front of the user, but the user is never told. Verdict: FIX (still on the iPhone 17). Evidence: `Testing/evidence/duo/network-run2-iphone.txt`, `Testing/evidence/duo/network-run3-duo-iphone17.txt`; Step4DuoPhoneTests.test02Network, runs 49477857317 and 49491921080.
- For reference, the same row elsewhere: duo found the line on all four tabs of the Duo cover with the real cut (OK), and ipads found it on the iPad mini with `-uiTestingSiteDown` and `-uiTestingOffline` (OK).

**F4. The reader's Share sheet is late (merged: iphones B-05 / R2-C-07, ipads B-05).**

- iphones, iPhone 17 Pro Max (run 5), iPhone SE (run 3). Steps: reader, Share (law essay, at its notes). Expected: the sheet at once. What happened: Pro Max run 5: shots at 2.05, 3.25, 5.31, 6.17 and 6.63 s after the tap are pixel-identical to the page (no dimming, no sheet); at 8.0 s the notes' text has gone (92% white, only the note numbers left) and still no sheet; the sheet is in the tree after that. SE run 3: no sheet at about 1 s, sheet seen at about 10 s. Pro Max run 2: tree at 7.6 s. Verdict: FIX (STILL). Evidence: `Testing/evidence/iphones/R2-C-07-R2-B-05-R2-B-02-share-timing-run5.txt`; testR2_Share, run 49517147347, `shots/share/0002..0007-*R2C07*`; testL6_Reader, runs 49473856526 and 49485420996.
- ipads, B-05, iPad Pro 13-inch and iPad mini. Steps: Truck essay, Share, then the law essay, Share, in one launch; looks as soon as the tap returns, then every few seconds. Expected: the sheet at once, as a popover at the button. What happened: now a popover at the top right under Share (title, `artificial-minds.org`, Copy, Open in Safari, Add to Reading List), no bottom sheet. 13-inch: the first Share after launch shows nothing at 2.5 s and the popover by 11.2 s; the second (law) is up at 2.0 s. Mini: both up at the first look (4.4 s and 3.5 s after the tap; the tap itself returns slowly on the mini). Verdict: FIX (first Share of a launch: 2.5 s and more with nothing on screen). Evidence: `Testing/evidence/ipads/r4-13in-share-timings.txt`; testS1Shares, run 49499452474, notes `truck-share-2.5s-look`, `truck-share-11.2s-look`, `law-share-2.0s-look`, `truck-share-4.4s-look`.
- For reference: duo gave R2-C-07 OK (gone) on the Duo cover and the iPhone 17, where the sheet was on screen 1 s after the tap.

**F5. An experiment's Share is late and the experiment's page goes white (merged: iphones R2-B-05, duo S4-duo-02).**

- iphones, R2-B-05, iPhone SE (runs 4 and 5), iPhone 17 Pro Max (run 5). Steps: The Stitched Movie, Share. Expected: the sheet at once. What happened: SE, 2 of 2 runs: nothing changes for 5 s, then the experiment's page goes white under the bar (run 4 at 4 to 6.5 s, run 5 at 8 s) before any sheet shows; tree at 6.6 s (run 4). Pro Max run 5: the sheet ("The Stitched Movie / artificial-minds.org", Copy, Open in Safari) is on screen at 1.78 s. Verdict: FIX (STILL on the SE). Evidence: `Testing/evidence/iphones/R2-C-07-R2-B-05-R2-B-02-share-timing-run5.txt`; testE1_Stitched, runs 49505807029 and 49517147347, `shots/stitched/*share*`; testR2_Share, run 49517147347, `shots/share/0009..0014`.
- duo, S4-duo-02, iPhone 17. Steps: Experiments, The Mirror Search, Share (top right). Expected: the share sheet. What happened: screenshots at 1 s and 3 s after the tap are identical to the experiment before the tap (no sheet); the sheet's elements are found only at 3.9 s, and the shot after that shows the experiment's page gone white with no sheet drawn where its frame is (9,97 384x376). Seen once. On the Duo cover the same steps show the sheet at once. Verdict: FIX (needs a look on a device: measurements only, one sample). Evidence: `Testing/evidence/duo/experiments-iphone17-run5.txt` (-009, -010, -011); Step4DuoPhoneTests.test17Experiments, run 49517959945.
- For reference: ipads gave R2-B-05 POLISH (the popover now at the button; the first one of a launch is 1 to 3 s late).

### 3.2 webkit

**F6. Escape in a Canon book pop-up also takes the reader Back (S4-webkit-02, merged with NT-canon and the Escape part of NEW-canon, which the report itself ties to S4-webkit-02).**

- Device: all 12 sizes. Steps: open a book pop-up on 7 (The AI-Future Canon), press Escape. Expected: the pop-up closes and nothing else happens. What happened: the pop-up closes, and reader.js also posts `key: escape` (the site's handler does not call preventDefault). SiteWebView passes that to the reader, which goes Back: the reader would leave the essay. 5's clip box calls preventDefault and posts nothing. NT-canon adds: portraits offline OK; the app's own Escape key command on device could not be modelled. Verdict: FIX. Evidence: `Testing/webkit-data/data/data-special-canon.json` ("msgsOnEscape": ["key:escape"]).

**F7. The Canon pop-up's verdict cards break at the largest text (S4-webkit-03, merged with the verdict-card part of NEW-canon).**

- Device: p320, m320, l852, c1024 at xxxl. Steps: open a book pop-up on 7 at the largest text, scroll to the verdicts. Expected: verdict cards whole. What happened: p320 and m320: "The Builder" is cut at its card's right edge. l852: the cards are squeezed into narrow columns and Close covers "The Builder". c1024: the row of three runs past the screen (to 862 on a 717 screen); the second card is cut and the third is off screen. At default text every size is fine. NEW-canon adds: the pop-up opens everywhere, the three portraits load from the bundle on every size and offline, Close is clear of the bar and works, a tap outside closes too; the pop-up runs to the screen's bottom edge, so its last card ends in the home-indicator strip (bottom 852 on an 844 screen). Verdict: FIX. Evidence: `Testing/evidence/webkit/S4-03_canon_verdicts_xxxl.jpg`, `Testing/evidence/webkit/NEW-canon_portraits_offline.jpg`.

**F8. D2-05: the clipping sheet on 5 at the largest text on iPads.**

- Device: i1024, i1133, i1180, c1366 at xxxl. Steps: open 5, scroll to the clipping sheet. Expected: sheet whole, page does not pan. What happened: the page no longer pans (the sheet scrolls in its own box). But the sheet's right column is squeezed to one word a line and the words run over the paper's torn right edge ("Rosenblatt", "psychologist", "Aeronautical"). Verdict: FIX. Evidence: `Testing/evidence/webkit/D2-05_5_clip_i1024_xxxl.jpg`.

**F9. D2-08: 2a loses the reading place on a turn.**

- Device: p390/l844, i1024/i1366, c1024/i1024, foldP/foldL, l844 then p390. Steps: read mid-page, turn or open/close Contents, turn back. Expected: the same paragraph stays at the reading line. What happened: much better. The place stays in view after every change on 12 of 13 pages. 2a loses it: iPad turn and back lands at the essay's top (title); the phone turn to landscape leaves the paragraph 2,194 pt above the screen (it comes back on turning to portrait). Column 13 of 13, fold 13 of 13, landscape then portrait 13 of 13. Verdict: FIX (2a only). Evidence: `Testing/evidence/webkit/D2-08_2a_ipad_turn_back_at_top.jpg`, `Testing/webkit-data-3/data/data-rotate.json`.

**F10. D-F01: 6a's title is cut by the bar.**

- Device: 34 sizes. Steps: open 6a at the top. Expected: title clear of the bar. What happened: cut by 23 pt at p320 and m320 (default and largest text); by 4 to 10 pt in phone landscape (l667 to l956, duoCL) at default. Clean on every other size. The previous sweep (D4): 20 to 97 pt at 15 sizes. Verdict: FIX (still, smaller). Evidence: `Testing/evidence/webkit/D-F01_6a_top_p320_vs_p390_xxxl.jpg`, `Testing/webkit-data/logs/verify.log`.

**F11. S4-webkit-01: the experiments' companion line has no space below it.**

- Device: every size, both text sizes. Steps: open any of the five experiments. Expected: the companion line "From the essay ..." has space below it (the experiment style's `.am-belongs { margin-bottom: .9em }`). What happened: the line sits on the lede with no space (mirror search: 0 where 13 to 17 pt was meant; grammar trap at i1024: 0 where 14 was meant). Cause given by the tester: in SiteWebView.swift's experiment style the text `// 44 points (sweep N3-05)` is inside the CSS string, so the CSS parser drops the next rule, which is the margin rule. Computed margin-bottom is 0, and the style sheet holds 4 rules where 5 are written. Verdict: FIX. Evidence: `Testing/evidence/webkit/S4-01_companion_gap_mirror_p390.jpg`, `Testing/webkit-data/data/data-special-exp.json` ("belongs").

**F12. S4-webkit-04: the "GPT-2 small, as downloaded" figure on 6b at the largest text.**

- Device: p320 xxxl (the box also at m320, p375, m375, duoC xxxl). Steps: open 6b, scroll to "GPT-2 small, as downloaded". Expected: labels whole. What happened: at the largest text the "attention" box cuts its own text ("12 layers x 4 matrices of d x d" loses its last line), and at p320 the label "everything else, 0.1 million, 0.1%" starts 44 pt left of the screen and overlaps "position table". Verdict: FIX. Evidence: `Testing/evidence/webkit/S4-04_6b_attention_fig_p320_xxxl.jpg`.

### 3.3 iphones

**F13. H5-A12 (A12): accessibility audit issues on every screen.**

- Device: iPhone 17 Pro Max. Steps: accessibility audit (XCUITest `performAccessibilityAudit`) on Home, card open, Latest, Gallery, Experiments, Search, results, Settings, viewer. Expected: no issues. What happened: Home 16 issues (contrast on band numbers and titles; Dynamic Type partly unsupported on the bar title, intro, band titles), card open 9, Latest 5 (contrast on titles), Gallery 8 (contrast; Dynamic Type unsupported on artist labels), Experiments 6, Search 3, results 10 (contrast; "Text clipped" on the field and one row), Settings 2, viewer 7. Reader and experiment audits not reached (harness: queries on the law essay hung). Verdict: FIX (STILL). Evidence: `Testing/evidence/iphones/A12-H5-A12-promax-audits.txt`; testL3_Audits, run 49505807029, `shots/audits/*-audit.txt`.
- For reference: ipads gave the iPad audit rows B-27 / H5-B27 POLISH, and duo gave A12 as seen on the Duo POLISH.

**F14. S4-iphones-01 (new): the Figure 9 search result lands at the top of chapter 3, not at the figure.**

- Device: iPhone SE (default, XXXL, AX3, AX5), iPhone 17 Pro Max (default). Steps: Search "slow outer loop", the first result, whose matched line is Figure 9's caption. Expected: the reader lands at Figure 9's caption (the site links #ch3 with a text fragment of the caption). What happened: the reader lands at the top of chapter 3 ("3 IN A CONVERSATION / Four Harry Potter books, taken in at once / Here the model pulls ahead."); the figure and its caption are about 5,500 to 6,600 pt further down. Seen at 4 sizes on the SE and at the default size on the Pro Max, runs 3, 4 and 5. Verdict: FIX. Evidence: `Testing/evidence/iphones/S4-iphones-01-fig9-search-lands-at-chapter.txt`, `Testing/evidence/iphones/NEW-fig9-S4-iphones-01-default-size-run5.txt`; testF1_Fig9, run 49517147347, `shots/fig9/0003-*landed.png`.

**F15. R2-a-04: the search landing is not marked, and the line is not always on screen.**

- Device: iPhone 17 Pro Max (and the SE without `-uiTesting`). Steps: search landing (personhood, toddler). Expected: the matched line on screen and marked. What happened: no mark (0 permille yellow in every landed shot); personhood: the matched line "Personhood bill, not passed." at the bottom (y 0.86); toddler: "On that measure the toddler wins by a mile." not on screen at 3 s or 7 s. Without `-uiTesting` on the SE (run 5) the toddler landing does put that line on screen (y 0.66 at 4 s), still unmarked. Verdict: FIX (STILL). Evidence: no file on the branch for this row; testL1_Search, run 49505807029, `shots/search/*landed*.png`; testP1_Plain, run 49517147347, `shots/plain/0029-*landing-4.0s.png`.
- For reference: duo gave R2-a-04 OK (gone) on the iPhone 17 and the Duo cover, where it measured a pink tint on the landed line.

### 3.4 ipads

**F16. B-17: Contents words break inside the word at AX3 and AX5.**

- Device: iPad mini (and the 13-inch at AX5). Steps: AX3 and AX5, Your Order Is on the Truck, Contents open. Expected: words wrap between words. What happened: mini AX3: `Conte` / `nts`; mini AX5: `Cont` / `ents`, `Ontolog` / `y: write`; 13-inch AX5: `Content` / `S`. Home titles whole. Verdict: FIX. Evidence: no file on the branch; testA2LargeWords, run 49472199028, notes `ax3-truck-contents-look`, `ax5-truck-contents-look`; testH1Fig9, run 49472199028, `ax5-fig9-P-look`.

**F17. B-08, R2-a-06: the viewer does not zoom on the iPad mini.**

- Device: iPad mini. Steps: viewer, double tap, pinch 2.5x. Expected: zoom. What happened: the colour map of the screen is identical before and after the double tap and the pinch (same checksum): no zoom. Verdict: FIX. Evidence: no file on the branch; testB1Viewer, run 49480415125, notes `open-look`, `double-tap-look`, `pinch-look`.
- For reference: iphones (double tap) and duo gave this row OK.

**F18. C-21, R2-C-06: quitting in an essay brings back the Latest list, and an open viewer is not reopened.**

- Device: iPad mini and 13-inch. Steps: `-uiTestingRestore` (mini) and no switches (13-inch): quit in Latest scrolled, in the viewer, in an essay. Expected: back at the same place. What happened: Latest comes back scrolled to the same place (both). The viewer is not reopened (Gallery at its top). Quitting in an essay brings back the Latest list, not the essay (both). Verdict: FIX. Evidence: no file on the branch; testL1Settings, run 49480415125, notes `restore-latest-*`, `restore-viewer-after`, `restore-reader-after`; testF2Live, run 49480415125, `relaunch-latest-look`, `relaunch-reader-look`.
- For reference: iphones gave C-21 OK and R2-C-06 POLISH; duo gave R2-C-06 / C-21 POLISH.

**F19. S4-ipads-04 (merged with the ipads row "NT-experiments (Human or Machine?, end link)", the same finding): Human or Machine?'s end link takes about 10 s.**

- Device: iPad mini. Steps: Human or Machine?, `Back to the essay, at the experiments`, three times over runs 2 to 4. Expected: the essay at the experiments promptly (The Grammar Trap's link: 3.1 s). What happened: 7.7 s, 9.9 s and 10.0 s until the reader's Back shows; the trace has `cover lifted` at 10.4 s. The essay comes, at the experiments. Verdict: FIX (the second row: "FIX (10 s with the cover)"). Evidence: `Testing/evidence/ipads/r4-mini-hm-end-link-and-share.txt`; testC1HumanOrMachine, runs 49472199028, 49480415125, 49499452474, notes `hm-end-link`, `hm-end-link-bar`.

### 3.5 duo

**F20. H5-C04 / C-04: the first visit's Try again gives no sign of trying and never recovers on the runner.**

- Device: Duo cover, iPhone 17. Steps: `-uiTestingFirstLaunch` with the site cut: Try again while cut; site back, 5 s, Try again; and a control launch with the site reachable. Expected: the first visit loads once the site answers, and Try again shows that it is trying. What happened: "Artificial Minds / The first visit needs a connection. / Try again"; Try again while cut: the screen does not change at all for 20 s (identical measurements at 0.7, 1.7, 3.3, 8 and 20 s: no spinner, no sign of trying); site back (curl 200), Try again: the same screen 45 s later, Home never comes, on both devices. Control (Duo, run 5): with the site reachable from the start, the same "needs a connection" screen at 1, 3 and 8 s. So whether the app can reach the site from the runner at all is not proven, and the recovery itself cannot be judged here; the missing feedback on Try again is visible either way. Verdict: FIX (still: Try again gives no sign of trying and never recovers on the runner). Evidence: `Testing/evidence/duo/network-run3-duo-iphone17.txt`, `Testing/evidence/duo/launch-and-first-visit-online-duo-run5.txt`; test10Network / test02Network, run 49491921080; test12Launch, run 49517959945.
- For reference: ipads gave C-04 POLISH (no sign that it tried; network back NOT TESTED), and iphones gave C-04 NOT TESTED (environment).

**F21. R2-C-13: a tap on the widget opens the viewer without its picture.**

- Device: iPhone 17. Steps: app not running; tap the widget; measure at 1, 3, 6, 10 s. Expected: the app opens on today's picture. What happened: 1 s and 3 s: an all-white screen (ink 0.2 percent); 6 s and 10 s: the viewer's controls (Close, "Opus 5.5", "They Found the Light Themselves", 88 of 99, arrows) but the picture area is still white (ink 0.8 percent over the whole screen; the same viewer with its picture measures 32 percent). Verdict: FIX (changed: the viewer now opens, still without its picture 10 s after the tap). Evidence: `Testing/evidence/duo/widget-iphone17-run4.txt` (-008 to -011); test09Widget, run 49506676108.

**F22. S4-duo-03: the screen goes black when a Home band is opened, without test switches.**

- Device: iPhone 17, no test switch (animations on). Steps: Home, tap the "Same Camera, New Lens" band (after the Feel and Aldous Finch bands), shots every 0.6 s, then two fast swipes up. Expected: the card opens. What happened: 0.6 s: a black panel over most of the screen; 1.2 s and 1.8 s: the whole screen black (paper 4,4,4, mean luma 0) with only the status bar; about 5 s later, after two swipes, still all black; a tap on Latest then shows Latest normally. Seen once. The Duo cover with the same journey (run 3) opened the card normally. Verdict: FIX (needs a look on a device: measurements only, one sample). Evidence: `Testing/evidence/duo/live-iphone17-run5.txt` (-016 to -021); Step4DuoPhoneTests.test10Live, run 49517959945.

## 4. POLISH rows (42)

### webkit (13)

- D2-10/N3-03 (p393, c1024): of 104 search lines per width, 63 marked and 41 not; on 3 a line linked to its chapter lands on the chapter header with the line below the screen; "brain" (5) opens at the top unmarked. POLISH (as D4's "as designed", slightly more marked).
- D2-13 (p390): the end of 3 still ends on a lone rule. POLISH (still).
- N3-04 (12 sizes): the book pop-up's Close is clear of the bar and works, but it is 36 x 36 pt on phones at default text. POLISH (36 pt Close, see D-F12).
- N3-05 (p320, p390, c820, i1024): the experiments' companion link is 39 to 42 pt high on one line where 44 was asked. POLISH (still).
- D-F10 (all): text still fixed in px on 5, 7, 6b and 4, so it does not follow the reader's size. POLISH (still, site).
- D-F12 (all): the site's own small tap targets (55 kinds) plus the pop-up's 36 pt Close. POLISH (still, site).
- D-P01 (p390): 7's companion line where it was in D4. POLISH (still).
- D-P02 (all): the experiments' first gap unchanged. POLISH (still, site).
- D-P07 (3): SVG labels still do not grow with the text. POLISH (still).
- N4-04 (p393, c1024): "brain" (5) and the About signature line open at the top with nothing marked. POLISH (still, by design).
- S4-webkit-05 (foldP xxxl): reader.js made each small card's year on 7 a 6 pt wide scroller, so a year shows only "2" (14 cards). POLISH.
- S4-webkit-06 (18 states): on 3, Figure 1's stage 3 title runs past its card and the "?" is cut 4 to 16 pt at the screen's edge; the website draws it the same, so likely the site's. POLISH.
- S4-webkit-07 (experiments): reader.js marks the companion words "From the essay ..." as `/* draft words */` in its source; the words read fine. POLISH.

### iphones (8)

- A14 (SE): Where the Light Begins and The Stitched Movie are white under the bar at 0.5 s and drawn by 1.5 to 3 s. POLISH (STILL, shorter).
- A26 (SE): Contents audit finds 1 "Text clipped" at AX5 and 3 at XXXL. POLISH (STILL).
- A28 (SE): the first Home card is 1.17 screens down at AX5, 1.36 at XXXL, 1.59 at AX3 (was about 2). POLISH (CHANGED, better).
- R2-C-08 (Pro Max): the viewer's share sheet header names the picture but not its artist; Copy link gives the right address. POLISH (STILL, header only).
- B-14 (SE): the experiment bar ("Close" and Share) and the reader bar (Back, Contents, Share, More) differ in style. POLISH (STILL).
- B-26 (Pro Max): the "AutoFill" chip shows on the focused empty search field. POLISH (STILL).
- R2-B-03 (Pro Max): Reader, More: the menu stays after Escape and after Space. POLISH (STILL).
- R2-C-06 (Pro Max): Latest and Experiments are restored after a quit, but the open viewer is not. POLISH (CHANGED: only the viewer is lost).

### ipads (14)

- B-14 (mini): the experiment bar (Close text, small-caps title) and the reader bar (round Back arrow, no title) are unchanged. POLISH.
- B-19 (13-inch): Page Down, Page Up, Command-Down, Command-Up, End and Home do not move the page; Command-F on Home gives no search; Escape has no effect anywhere tried. POLISH (Escape: limit).
- R2-B-03 (13-inch): Reader, More: Escape leaves the menu open; Space closes it but the page under it also jumps a screen. POLISH.
- R2-B-04 (mini): Home, card 3, a tap on the card's text above Read opens nothing. POLISH.
- R2-a-03, C-18, R2-C-03, A20, A22 (mini), also new finding S4-ipads-01: Keep and Remove are exact (44 MB), but "On this device now" is always 10 MB more than the kept rows, with no line that says what the 10 MB is. POLISH.
- B-26 (13-inch): the "AutoFill" chip shows under the focused empty search field. POLISH.
- S4-ipads-02 (13-inch, and the mini in B-24): Search `machine` shows 137 results while typing and 126 after Return for the same text. POLISH.
- B-27, H5-B27 (13-inch): audit issues on Home 23, Latest 12, Experiments 6 (run 2 earlier: 25, 20, 8). POLISH.
- R2-B-05 rerun (13-inch, mini): the experiment share popover is now at the button; the first one of a launch is 1 to 3 s late. POLISH.
- NEW-canon edge swipe (13-inch), new finding S4-ipads-03: with a book pop-up open, the edge swipe (and the app's Back in run 2) leaves the essay for the Latest list instead of closing the pop-up. POLISH.
- B-27 other screens (13-inch): audit issues on Gallery 32, viewer 9, Settings 7, Search 11 (run 2 kit: 15, 10, 6, 8). POLISH.
- C-04 (mini): first visit with the site down: after Try again the screen is the same at 1 s and 9 s, no sign that it tried. POLISH (network back: NOT TESTED).
- B-24, A23 (mini landscape): with the keyboard up, two to three result blocks show above it; counts again 137 then 126. POLISH (as the kit: 2 to 3 lines).
- B-10 (13-inch landscape): the selected sidebar row is a red pill on the 13-inch and a grey pill with a coloured icon on the mini; each is consistent in itself. POLISH.

### duo (7)

- S4-duo-01 (Duo cover, iPhone 17): an experiment's "From the essay ..." opens the essay inside the Experiments tab, and Back then shows the Experiments list, so the experiment is closed and its state lost. POLISH.
- B-14 (Duo cover, iPhone 17): the experiment's text "Close" and small-caps title against the reader's round icon buttons (a right rail on the Duo). POLISH (still, as before).
- B-23 / A14 (Duo cover, iPhone 17): an experiment opened from the tab is white under the bar for 1.5 to 5 s. POLISH (changed: a white sheet under the bar for 1.5 to 5 s).
- B-26 (Duo cover, iPhone 17): the "AutoFill" chip shows above the keyboard on the focused empty search field. POLISH (still; it is the system keyboard's own bar for a field the system thinks fillable).
- R2-C-09 (Duo cover, iPhone 17): the field keeps 200 of 256 characters and gives 223 results where the website gives 177, with nothing telling the user the query was cut. POLISH (changed numbers, same cause).
- R2-C-06 / C-21 (iPhone 17): tabs and places are restored after a quit; an open viewer or experiment is not. POLISH (changed).
- A12 seen on the Duo (Duo cover): Home audit finds Dynamic Type "partially unsupported" on the bar title, intro and band texts. POLISH (still; the iphones own A12).

## 5. What could not be tested

### 5.1 Limits of the simulators, the runners and the setup (merged)

- Screenshots by eye: the three device testers (iphones, ipads, duo) could not download the run artifacts, because the network proxy of their sessions refused the artifact storage host. The webkit tester lost run 1's artifacts the same way. See section 6.
- The Duo's inner display and folding (duo): the runner's simulator has no fold or posture command and no Simulator app to use its menu; the Duo profile's second display could not be turned on with the app on it. Round 2 found that powering it with simctl crashed SpringBoard; not retried.
- The widget on a real home screen: iphones did not drive the home screen (R2-C-12, R2-C-13 NOT TESTED); ipads checked only the app's own preview (preview OK, real widget NOT TESTED); duo added and tapped it on the iPhone 17 (R2-C-12 OK, R2-C-13 FIX, see F21), but on the Duo cover SpringBoard exposes no labels, so it could not be placed there.
- Spotlight: on the iPhone simulators the Spotlight helper answered "Couldn't communicate with a helper application" in every run (iphones); duo did not try it this round.
- Universal links from Safari or Messages: an unsigned simulator build has no associated-domains entitlement, so the system hands https addresses to Safari (duo). The app's own routing was tested instead: C-01 OK (duo), and R2-C-10 by `XCUIApplication.open` (iphones OK, duo OK); ipads left R2-C-10 out because it needs the live site.
- Save to Photos after Allow: changing the Photos permission from the Mac ends the app (duo); iphones did not re-run the Photos flows.
- Escape on a real keyboard: on the iPads the synthetic Escape, as a key and as the escape character, closed nothing anywhere, the system's own More menu included (ipads, counted as a simulator limit for NEW-canon, B-19, B-07, R2-B-03); the typed Escape did not close the Canon pop-up on the iPhone 17 (duo); iphones used XCUITest key events only. The webkit sweep could not exercise the app's own Escape key command (see F6).
- The first visit (C-03, C-04): even a control launch with the network reachable showed "The first visit needs a connection." (iphones on the SE, duo on the Duo cover), so recovery after a cut could not be judged; on the iPads the switches are fixed for a launch, so the network cannot come back within one launch.
- Runner speed and long pages (iphones, ipads): element queries and snapshots on the law essay (about 48,700 pt) and other long pages hung or took minutes; times are runner times, not device times.
- Real network failure kinds beyond a host firewall rule (a captive portal, a flaky cell link) and VoiceOver speech (iphones).
- Linux WebKit is not iOS (webkit): bar heights, the turn and the Contents column are modelled; c03's cards and buttons are mirrored in Linux WebKit; mobile WebKit has no mouse wheel, so run 3 measured the pan by scrollTo and `overflow-x`; search links were built as at 3336efd because the search source on main was not read.

### 5.2 Rows left NOT TESTED, with the reason (merged by row)

| Row | Family | Reason given | Tested by another family |
|---|---|---|---|
| R2-a-11 (H5-R2a11), the end link of the law essay | iphones, ipads | harness: one element snapshot of the law essay did not return (iphones); the `Search Me` link was not found and the search stopped on `APPENDIX` (ipads, budget) | no |
| R2-a-07 | iphones, ipads, duo | harness (iphones); budget, no run left (ipads); budget (duo) | no |
| R2-a-01 end line | duo | the end link was not found within 60 scroll steps | the essay line at the top: OK by iphones, ipads, duo |
| A04 | iphones | harness: the test stopped answering after the turn (run 3), not reached (run 4) | ipads OK |
| A21 | iphones, duo | harness, time (iphones); budget (duo) | no |
| A23 | iphones, duo | harness, time (iphones); budget (duo) | ipads OK (13-inch), POLISH (mini) |
| A01, A11, A26, A28, A29, B-24, R2-B-07 on the Duo | duo | budget | iphones gave verdicts on all of them, ipads on A01, A29, B-24 and R2-B-07 |
| B-29 | iphones | an iPad row; phones have no sidebar | no ipads row by this id |
| R2-B-06 | iphones | time | ipads OK |
| C-03 | iphones | environment: "Folding a Protein" is bundled and a first visit cannot be made here | duo OK |
| C-04 | iphones; ipads (network back) | environment (iphones); switches fixed for a launch (ipads) | duo FIX (F20), ipads POLISH |
| C-07 | ipads | not attempted for time (listed in its "Could not test", not in its table) | no |
| C-18 / R2-C-03 | iphones | harness: the Settings sheet did not open on the first tap in two runs | ipads POLISH, duo OK |
| R2-C-04 | iphones, duo | time (iphones); the spacing is visual and needs an eye (duo) | ipads OK |
| R2-C-05 | duo | visual: the drawn margin needs an eye | iphones OK |
| R2-C-08 (Copy) | duo | the copy could not be proven: the clipboard read from the Mac came back empty | iphones checked More, Copy link (header POLISH) |
| R2-C-09 | iphones | time | ipads OK, duo POLISH |
| R2-C-10 | ipads | needs the live site, not done under the visit counter rules (listed in its "Could not test") | iphones OK, duo OK |
| R2-C-12, R2-C-13 | iphones, ipads | simulator: the home screen was not driven (iphones); a real home-screen widget cannot be placed by XCUITest, preview OK (ipads) | duo R2-C-12 OK, R2-C-13 FIX |
| A22 | duo | visual: whether "MB" wraps alone needs an eye | iphones OK, ipads POLISH |
| NEW-canon (Escape) | duo | an iPad keyboard item; whether a typed Escape reaches the page on a phone simulator is unknown | ipads: synthetic Escape a simulator limit; webkit F6 |
| NEW-canon (portrait, offline, Duo) | duo | harness: the simulator could not start the test runner in run 5 | ipads OK offline, webkit OK offline |
| NEW-fig9 at the reader's Larger maximum | ipads | the journey could not reach the Latest tab at AX5, so Larger was pressed 0 times | iphones OK at AX5, duo OK at the largest size, webkit OK |
| H5-C08 (site-down switch) | duo | not judged as a defect: the switch may model a slow site, not a cut | see F3 |
| D-F02 | webkit | Linux WebKit mirrors c03's card text | no |
| D-F13 | webkit | nothing changed to check | no |

## 6. How the verdicts were made

- webkit: Playwright WebKit on a Linux GitHub job (`ubuntu-24.04`) modelled the reader by putting `Contract/reader.js` and the chrome CSS and JS from `App/Reader/SiteWebView.swift` in each bundled page, with every other host refused and the site and counter hosts pointed at 127.0.0.1. Run 1's artifacts could not be fetched (the workspace's proxy refuses the artifact storage host), so only its log tails were read. The tester reports that its workflow's last job committed a copy of its results to its branch (`Testing/webkit-data/` and `Testing/webkit-data-3/`), and that the pictures in its report come from those committed copies. Some rows are judged by measure (D2-12, N3-02).
- iphones: the tester reports that the artifact download was redirected to a storage host that its proxy refused, so it never opened a screenshot. From run 2 on, the journeys wrote their evidence as text into the job log: the app's traces, the count trace, labels and frames of what is on screen, accessibility audits, the text Apple's Vision reads on each screenshot with its place, and how much of each tenth of the screen is drawn (white, red, yellow, dark). Vision failed on the runner in run 2 and worked from run 3. Verdicts rest on those log lines; rows that need a look at a picture are NOT TESTED with that reason.
- ipads: the tester reports the same refusal (HTTP 403 from its proxy for the artifact host), so it never viewed a screenshot. Each journey printed `S4N|` lines into the job log: element frames and states, the app's own traces, Vision's reading of each screenshot with places in points, and a coarse colour map. `Testing/evidence/ipads/` holds text extracts of those lines for the main rows.
- duo: the tester reports the same refusal, so no screenshot file was opened. From run 2 on, each test printed its notes, element frames, the app's traces and an on-device measurement of each screenshot (paper colour, share of ink, where the ink is, red ink, a coarse 20-column map). `Testing/evidence/duo/` holds those log extracts as text. Two FIX rows in its table, S4-duo-02 and S4-duo-03, are marked "needs a look on a device: measurements only, one sample".
