# Step 6 tester firstrun: Part A, the owner's first ten minutes

Status: in progress

Tester: firstrun. Branch: step6/test-firstrun. Devices: iPhone 17 Pro, iPad Pro 13-inch (M5).

## Runs

| Run | Run id | Commit tested (main + harness) | What it did |
|---|---|---|---|
| 1 | 49718568045 | 8a022dd (main a7b615f + smoke files) | Smoke run: build, one launch with no argument, three pictures pushed to step6/shots-firstrun under run-1-49718568045/iphone17pro/. The loop is proven. |
| 2 | 49728146135 | a6ccb5f (main a7b615f + harness) | iPhone 17 Pro, repetition 1 (Photos: Allow planned). Video and frame cutting proven (23089 frames decoded, 150 kept). Harness fault: the experiment opened from the essay is closed by Close, not Back, so steps 4 to 7 ran inside the experiment (HARNESS, those steps not counted); the frame cap was reached in step 8. Steps 1, 2, 3, 8, 9 and the start of 10 count. |
| 3 | 49748182434 | f832a93 (main a7b615f + harness) | iPhone 17 Pro repetition 2 (Photos: Don't Allow) and iPad Pro 13-inch (M5) repetition 1 (Photos: Allow), each from a fresh erase. All ten steps ran on both. Harness faults: the Photos answer lost the alert (test_t04 stopped after the question, Share not reached, answer not confirmed); Latest found no row; iPad Home's first card is already open (no tap), iPad Contents is a column (the tap hid it), iPad Privacy policy row missed (my swipe down closed the sheet); the frame cap ran out in step 5, so later windows have timing lines only. |

## How the evidence is read

Pictures are pushed by each job to the orphan branch `step6/shots-firstrun`, one folder per run, device and repetition
(`run-<n>-<id>/<device>/<rep>/`). The labelled pictures are the test's own screenshots; `frames/` holds frames cut from a
screen video of the whole repetition (`xcrun simctl io recordVideo`, cut with AVFoundation by
`.github/step6-firstrun/cut-frames.swift`) around every marked transition: the frame on screen at +0.0 s, then every
0.25 s to 2.5 s, then every 0.5 s, skipping frames equal to the last one kept, plus every dark frame and the first frame of
every blank stretch. From run 4 the frames are cut without a cap and then thinned to about 110 per repetition by
`.github/step6-firstrun/prune.py`, which keeps each window's first frame, first blank, first dark, first changed and last
frame before the rest; the S6V timing lines always cover every window. Timing and state come from the job log lines `S6F` (test steps), `S6V` (video windows: blank and dark
stretches in ms and frames) and `S6R` (repetition). I fetch the branch with git and open each picture with the Read tool.

Run 1 pictures (smoke): `run-1-49718568045/iphone17pro/0001__testSmokeThreeShots__launch-plus-0s.jpg` shows the
launch screen (the name "Artificial Minds" alone on white); `0003__...launch-plus-8s.jpg` shows Home complete at 8 s.

## Rows

Device names: P = iPhone 17 Pro, D = iPad Pro 13-inch (M5). Text size: default throughout. Picture paths are on
`step6/shots-firstrun`; R2 = `run-2-49728146135/iphone17pro/rep1/`, R3P = `run-3-49748182434/iphone17pro/rep2/`,
R3D = `run-3-49748182434/ipadpro13/rep1/`. "Count" is out of the fresh-install repetitions that reached that step with a
working harness (target five per device; the count so far is given until the runs are done).

| Id | Dev | Step | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|
| S6-firstrun-01 | P, D | 1 Launch | First screen, then Home soon | First the system's launch picture is a plain white screen with nothing on it, then the name "Artificial Minds" alone on white, then Home. On the CI simulator the plain white lasted 10.8 s (P) and 15.6 s (D) and Home was complete about 30 s after the app's first frame; band pictures arrive after Home has appeared (grey blocks, then the pictures). Same on every relaunch: 10.0 s (P) and 14.9 s (D) of plain white after a quit, 10.6 s and 11.4 s on the offline launch. The smoke run (run 1) reached Home in 8 s, so most of this time is the runner's simulator; the two different first screens (empty white, then the name) and the grey blocks filling in are the app's. | P 2 of 2, D 1 of 1 | POLISH | SIMULATOR (time), APP (empty launch screen, then name) | R3P frames/v0005, v0007, v0008, v0010, v0011; R3D frames/v0002, v0004, v0005, v0006; log S6V win s01-launch, s09-relaunch, s10-offline-launch |
| S6-firstrun-02 | P, D | 2, 3, 5, 7, 8, 10: Back from a reader to Home | The reader slides away and Home is there | On Back, the whole screen turns plain white (no bars, no tab bar, no content) for 65 to 175 ms, then Home's bar appears over an empty page and its content draws in during the next 300 ms. It happens on nearly every Back to Home: P run 3: Finch 78 ms, essay 112 ms, rotation essay 83 ms, offline toddler 65 ms, About 125 ms, Privacy 27 ms; P run 2: Finch 175 ms; D run 3: essay 122 ms, rotation essay 95 ms, search result 87 ms, toddler 95 ms. At 60 frames a second that is 4 to 10 white frames: a visible blink. | P 2 of 2 repetitions (7 of 8 Backs), D 1 of 1 (5 of 7 Backs) | FIX | APP | R3P frames/v0045 to v0052 (Finch Back: v0046, v0047 white, v0048 bar over empty page), v0099 to v0106 (v0100, v0101 white); R2 frames/v0047 to v0050; log S6V win s02-finch-back, s03-essay-back |
| S6-firstrun-03 | P, D | 2 Open the first essay (Who Killed Aldous Finch?) | The page within about 2.5 s, as fast as later essays (brief 3, item 8) | Run 3, both devices: after Read, the title and cover show alone (from about 3.7 s on P, 2.8 s on D after the step began), stay for about 4 s, then fade to an almost white page at 7.4 s before the essay arrives; the next essay (Feel) showed its text at 3.5 s. Run 2 (P): the first essay was there at 2.9 s. The step's time includes XCUITest's own tap delay (about 1 to 2 s; measured from run 4 on). | P 1 of 2, D 1 of 1 so far | FIX (pending count) | APP | R3P frames/v0035 to v0043 (v0042 the near-white page); R3D frames/v0018 to v0027; R3P 0010__test_t02_Home__s02-finch-opened.jpg; log S6V win s02-finch-open |
| S6-firstrun-04 | P | 2 Open "Can Artificial Minds Feel? Search Me." | The cover picture stays put while the page arrives | Run 2: the cover shows large at 3.0 s, nearly vanishes at 4.0 s as the page arrives, and comes back smaller in a new place at 5.0 s. Run 3 (P and D): the page rose with its cover in one movement, no blink. | P 1 of 2, D 0 of 1 | POLISH | APP | R2 frames/v0058, v0059, v0060; R3P frames/v0057 to v0066 |
| S6-firstrun-05 | P, D | 3 Contents, chapter jump | Contents opens, the chapter shows | Contents opens as a panel (P) or a column (D); the jump to chapter III lands on the chapter title. Run 2 (P) showed a blank page for 160 ms before the chapter; run 3 (P) none. | P 1 of 2 | POLISH | APP | R3P 0016__test_t03_Essay__contents-open.jpg, 0017__...after-chapter-jump.jpg, frames/v0076 to v0078; R2 frames/v0068 |
| S6-firstrun-06 | P, D | 3 Text size up twice, down twice | Text grows and shrinks in place | The text grows and shrinks at once, the reading place kept. | P 2 of 2, D 1 of 1 | OK | | R3P 0018 to 0022 |
| S6-firstrun-07 | P, D | 3 and 6: open an experiment | The experiment opens | It rises as a sheet with Close at the top left; its body is white for 0.5 s (D) to 0.9 s (P, run 2) under its bar before the page draws; from the Experiments tab on D the body stayed white for 3.7 s. Close slides it down and the essay is at its place. | P 2 of 2, D 2 of 2 openings | POLISH | APP | R3P frames/v0087 to v0098; R3D frames/v0064 to v0074; log S6V win s03-experiment-open, s06-experiment-open |
| S6-firstrun-08 | P, D | 4 Gallery, viewer, swipes, zoom | Smooth | Gallery opens and scrolls; the picture grows from its cell into the viewer; swipes and double-tap zoom in and out work; dark frames counted are the dark pictures themselves (Interior Dimension), not black screens. | P 2 of 2, D 1 of 1 | OK | | R3P frames/v0111 to v0127; R3D 0029 to 0034 |
| S6-firstrun-09 | P, D | 4 Save to Photos | The system asks once; the answer is respected | D, Allow: the system question names the purpose ("Saves the picture you choose to your photo library"). P, Don't Allow: the app then shows its own alert "Not saved: Photos access is off." with Cancel and Settings. What follows Allow (a confirmation) is still to be seen: the harness lost the alert in run 3. | P 1, D 1 | OK so far | | R3P 0038__test_t04_Gallery__system-alert.jpg, 0039 (app alert); R3D 0036 |
| S6-firstrun-10 | P, D | 4 Share and close | Sheet opens and closes | Not reached in run 3 (harness). | | NOT TESTED yet | HARNESS | |
| S6-firstrun-11 | D | 5 Search "toddler" and a phrase | No Home flash; a short blank measured; the landing on the line with a faint red tint | No Home and no tab between the search and the reader. The sheet slides down over a blank page: 1130 ms + 72 ms (toddler), 827 ms (Smallville phrase) of blank before the reader. Both landings arrive at the line with the tint (by design, 4.6). | D 1 of 1 (P: harness, the app alert of row 09 was still up) | OK (blank measured) | | R3D frames/v0134 to v0140; 0038__test_t05_Search__result-1-landing.jpg, 0041__...result-2-landing.jpg; log S6V win s05-result-1-open, s05-result-2-open |
| S6-firstrun-12 | P, D | 7 About Artificial Minds | The page shows | A white page with only a small spinner: 4.9 s on P before the page drew; still only the spinner when the 8 s window ended on D (the picture at about 8 s shows the spinner). Privacy policy opened in 0.7 s. | P 1 of 1, D 1 of 1 | FIX (pending count) | APP | R3D 0053__test_t07_Settings__about-open.jpg; log S6V win s07-about-open, s07-privacy-open |
| S6-firstrun-13 | P, D | 7 Settings rows, Send a message | Every row works; Send a message opens nothing in this build | Settings reads cleanly; Privacy policy has "The app for iPhone and iPad"; Keep starts keeping the gallery (65 of 99 files, the pill turns to Remove); Send a message leaves the app in front and Safari not running. | P 1, D 1 | OK | | R3P 0044 to 0055; log "after Send a message: app state 4 (4 = foreground), Safari state 1" |
| S6-firstrun-14 | P, D | 8 Rotation on Home, essay, viewer | Layout follows | Home, the essay and the viewer turn and come back cleanly; the iPad's Home gets its sidebar in landscape. Dark frames during the turn are the corners of the turning window. | P 2 of 2, D 1 of 1 | OK | | R3D 0057__test_t08_Rotation__s08-home-landscape.jpg, 0062 to 0065; R3P 0056 to 0065 |
| S6-firstrun-15 | P, D | 9 Background 10 s; quit and relaunch | The essay at its place both times (item 4) | Both times the essay is back at the same paragraph. | P 2 of 2, D 1 of 1 | OK | | R3P 0068 to 0071; R3D 0070 to 0072 |
| S6-firstrun-16 | P, D | 10 Offline second launch: essay, gallery, picture | All open; the line "No connection. What is kept still opens." on the tabs | The line shows on Home and the Gallery tab; the toddler essay, the gallery and two pictures open from the device. | P 2 of 2, D 1 of 1 | OK | | R3P 0072 to 0080; R3D 0073 to 0081 |

Harness rows (not counted): the first iPhone offline launches came back to Home because the test stopped the app in the
foreground rather than from the app switcher (fixed in run 4); run 2's steps 4 to 7 ran inside the experiment; run 3's
Photos answer lost its alert after the tap, so Share was not reached.
