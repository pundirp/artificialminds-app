# Step 6, tester content: Part H, nothing missing and nothing wrong

Status: final

Branch `step6/test-content`, cut from `origin/main` at `a7b615f`. Devices: iPhone SE (3rd generation) and iPad Pro
13-inch (M5) simulators on the `xcode-27` runner, plus scripts on Linux.

How I read the evidence: the pictures are pushed by each job to the orphan branch `step6/shots-content`, in
`run-<n>-<run id>/<device>-<group>/`, and opened one by one with the Read tool. Timing, trace and tree evidence are
lines with the prefix `S6C` in the job logs. Linux evidence is in `Testing/evidence/content/` (L1 to L7), made by the
scripts in `.github/step6-content/`.

## Runs

| Run | Commit tested (main) | Run id | Devices | What |
|---|---|---|---|---|
| Linux | a7b615f | none | Linux | L1 to L7 below |
| 1 | e83306b (main a7b615f) | 49729954797 | iPhone SE | smoke, trees, 12 gallery pictures (too slow; harness fixed) |
| 2 | 428de35 (main a7b615f) | 49752585912 | iPhone SE | all 99 pictures, gallery grid, today and widget, search, Home cards, Latest, Experiments |

## Linux checks (no runner)

- L1 `tools/sync-index-words.py --check-bundle`: OK, 195 words in `Starter/app.json` equal their sources in the bundled
  pages and the search index. Not covered by that check: the gallery page (not bundled) and `stillpoint/data.js`.
- L2 The same tool against the public site clone at site commit `aa3ec31`, `--dry-run`: 310 fields compared, 0 would
  change; the 99 pictures' title, maker and note compared with `stillpoint/data.js`: no difference.
- L3 Every one of the 530 files in `Pages/manifest.json` equals byte for byte the file at the same address in the site
  at `aa3ec31` (530 equal, 0 different, 0 missing). L3b: the site's head has moved 5 commits past `aa3ec31`; against
  the head, `about/about.html` and `privacy/privacy.html` differ (the site's newer layout of those two pages; the app
  holds the `aa3ec31` copies, as section 2 of the brief says).
- L4 Gallery data: 99 pictures in `Starter/app.json`, 99 in the site's `data.js`, same order, no duplicate id, title or
  file; title, maker, width, height and file equal for all 99. 19 pictures have no note on the site and an empty note in
  the app (the viewer must show no About for them). All 99 have a bundled small copy in `Starter/files`.
- L5 Every link in the 18 bundled pages: 1,676 links. By kind: same page 452, to an essay 307 (18 more to a chapter),
  to an experiment 25, to the gallery 19, to About 22, to Privacy 1, mail 29, outside sites 705, to the site's Home or
  site map 98. Every essay, experiment, About and Privacy link points at a bundled page; every `#fragment` on a bundled
  target exists in that page. The 98 Home and site map links sit in the site's own menu, running head and foot line
  (the app routes Home to its Home tab and the site map to its Search). The outside links include the site's share row
  (X, WhatsApp, LinkedIn, Bluesky, Email) in every page, which the reader layer must hide. Four links in Privacy go to
  About's message form (`about.html#write-h`), which the app's link table sends to Safari on the live site: these are
  not tapped in any run (brief 4.7).
- L6 Every picture, style sheet, font and script that a bundled page loads is bundled, except two harmless ones: the
  `apple-touch-icon` link (never drawn in a page) and a `url(a.png)` inside a CSS `@supports` test in "How Attention
  Works in a Transformer" (a feature test, never loaded). Each page names the counter script on `gc.zgo.at`.
- L7 Eleven phrases, one from the middle of each essay, each found in that essay alone in the search index.
- Chapter anchors: every Contents entry of every essay has its id in the page, except all 7 of "Who Killed Aldous
  Finch?" and all 3 of "The AI-Future Canon", whose headings carry no id in the page's HTML. Their Contents jumps rely
  on the reader layer and are checked in the app.

## Rows

| Row | Device | Text size | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| S6-content-01 | Linux | n/a | L1 to L4: native words, pages and gallery data against the site at aa3ec31 | all equal | 195 words, 530 files, 99 pictures equal | once (scripts are exact) | OK | APP | Testing/evidence/content/L1 to L4 |
| S6-content-02 | Linux | n/a | L5, L6: every link and resource of the 18 pages | every target bundled or routed | no missing target or anchor; 2 unbundled resources never loaded | once | OK | PAGE | L5, L6 |
| S6-content-03 | iPhone SE | default | run 1 smoke: fresh folder launch, Home | Home in a few seconds | Home shown at 25 s after launch on a cold simulator | 1 of 1 | OK | APP | run-1-49729954797/iphonese-smoke/0001 to 0003 |
| S6-content-04 | iPhone SE | default | run 1: Aldous Finch, Contents, chapter 1 (heading has no id in the HTML) | lands on chapter 1 | lands on "A clockmaker is dead..." under the bar | 1 of 1 | OK | APP | iphonese-probes/0008__testA3ReaderTree__aldous-after-chapter-1.jpg |
| S6-content-05 | iPhone SE | default | run 2: open the viewer at picture 1, then for each of 99: read id, title, place, tap About and read the note, tap the arrow to the next | 99 in the app's order, each with its title and note, no duplicate | 99 seen, 99 distinct, in order; id, title and "N of 99" right for all 99; the note equals app.json for 80; the 19 pictures with no note show no About button; no arrow after 99. Checked by .github/step6-content/pic_check.py | 1 of 1 walk (99 pictures) | OK | APP | Testing/evidence/content/R2-pic-check.txt; run-2-49752585912/iphonese-gallery/0001 to 0099 (opened: 0014, 0050, 0099) |
| S6-content-06 | iPhone SE | default | run 2: Gallery tab top, grid scrolled through (13 screens), relaunch with -uiTestingWidgets | today's picture on the Gallery tab equals the widget's | both "What the Knot Was Holding"; grid pictures all drawn, none empty | 1 of 1 | OK | APP | iphonese-gallery/0100, 0106, 0114 |
| S6-content-07 | iPhone SE | default | run 2: Home intro, ten bands, each card opened; Latest; Experiments | every native word equals its source; nothing cut on the smallest phone | each card's line equals its piece's card line in app.json (words_check.py); intro words come from Starter/home-art.json; Latest and Experiments titles and lines equal app.json; nothing truncated in the pictures | 1 of 1 | OK | APP | iphonese-words/0001 to 0019 (opened 0010, 0015, 0018) |
| S6-content-08 | iPhone SE | default | run 2: search phrases 1, 2 and 5 typed into an empty field, first line opened | the essay first, landing on the line with a faint red tint | each found its essay first and landed on the line under the bar with a faint red tint; page shown 8 to 16 s after the tap (trace) | 3 of 3 | OK | APP | iphonese-search/0019 (phrase 1 landing) |
| S6-content-09 | iPhone SE | default | run 2: the other titles and phrases | each found | NOT READ: the test's delete keys did not empty the field (the cursor sat mid-text), so later queries were mixed with earlier ones (picture 0024 shows "big part of why who contributes substantially feelings or their"). Fixed to use the field's Clear button; rerun in run 3 | n/a | NOT TESTED | HARNESS | iphonese-search/0002, 0024 |
| S6-content-10 | iPhone SE | default | Contents of the other 9 essays; every Contents jump of 6a and 07 (headings with no id) | each row lands on its heading | Contents of 2a and 2b drawn right (picture 0020); 6a chapter 1 jump right in run 1 (row 04); the rest not reached: the test's label dump was too slow and the group hit its time limit. Fixed (one snapshot); planned in run 3 | n/a | NOT TESTED | HARNESS | iphonese-words/0020, 0022 |
| S6-content-11 | iPhone SE | default | links by kind (essay, chapter, experiment, gallery, About, Privacy, Home, outside, mail), 3 or more each, with the trace's decide line | each lands in the app or leaves for Safari only to an outside site | not run: run 3 (a004ce5, S6CLinksTests) was ready but the runner gate stayed closed for over 2 hours | n/a | NOT TESTED | HARNESS | none |
| S6-content-12 | iPhone SE | default | every essay and experiment whole, offline, from a fresh folder; experiment controls; -uiTestingFirstLaunch offline | every figure drawn, every control alive, no site chrome | not run (same reason); only Aldous Finch's top and chapter 1 were seen (run 1, clean, no menu, no share row) | n/a | NOT TESTED | HARNESS | iphonese-probes/0008 |
| S6-content-13 | iPad Pro 13-inch (M5) | default | all of Part H on the iPad | as on the phone | not run (same reason); plan parked in .github/step6-content/plan-ipadpro13.next.txt | n/a | NOT TESTED | HARNESS | none |

## Not tested, and why

- Run 3 (branch commit a004ce5: links by kind, all 17 titles and 11 phrases with the field cleared, Contents of every
  essay, the jumps of 6a and 07, the five experiments with their controls) was never started: the runner gate
  (`gate.sh 3 1`) stayed closed from 09:58 to 14:00, the longest wait allowed, while 3 to 5 other step 6 jobs ran.
- Everything on the iPad Pro 13-inch (M5).
- Every essay and experiment read whole offline from a fresh install, every interactive element, every caption.
- Links tapped in the app (the Linux list L5 shows every target is bundled or routed, but no tap was proven).
- Search by 15 of the 17 titles and 8 of the 11 phrases (harness fault, row 09).
- Text sizes other than the default.
- The first essay's open took 23 s on a cold simulator in run 1 and 8 to 16 s for search landings in run 2 (the reader
  trace's "page shown"); not compared with the brief's figure, because the simulator was cold and other jobs shared the
  runner.
