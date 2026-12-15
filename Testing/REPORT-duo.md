# Step 4 blind test report: family "duo"

Status: in progress

- Family: duo. Devices: iPhone Duo simulator (cover display) and iPhone 17 simulator, iOS 27 runtime on GitHub's `xcode-27` runners, Debug simulator build made as ci.yml makes it (unsigned).
- Branch: `step4/test-duo`. Harness: `.github/workflows/step4-duo.yml`, helpers in `.github/step4-duo/`, journeys in `UITests/Step4Duo/` (copied from `blind/c` and renamed).
- Site copy used as the truth: `pundirp/artificialminds` at b0ae0ab.
- Safety: the live counter's hosts (artificialminds.goatcounter.com, gc.zgo.at) are blocked in the runner's hosts file for the whole job; the site itself is cut from the Mac while addresses are handed to the app and while Safari is open; `-flag.countVisits YES` is only ever used with the dry run on (its default in a simulator build); Send a message is tapped only in the default launch.

## Runs

| Run | id | main commit tested | jobs | counted |
|---|---|---|---|---|
| 1 | 49464818951 | 94e6b42 | Duo (job 152270567010), iPhone 17 (job 152270566442) | yes |
| 2 | 49477857317 | 94e6b42 | Duo (job 152313741361), iPhone 17 (job 152313741023) | yes |
| 3 | 49491921080 | 94e6b42 | Duo, iPhone 17 | yes |

Run 1: the build compiled and the journeys ran (iPhone 17: Canon, addresses and Keep passed; Duo: the counter with counting off and the Canon passed; others hit their own time limits or an element that left the screen). Its screenshots could not be looked at: the artifact download is redirected to a storage host that this tester's network proxy refuses, and that refusal is final. From run 2 on, every note, element frame, trace and an on-device measurement of each screenshot (paper colour, how much of the screen is ink, where the ink is, red ink, a coarse map of the screen) are printed into the job log, which can be read. Rows that need an eye on a picture and cannot be decided from those measurements are marked NOT TESTED with that reason.

## Verdict table

(interim: run 2 read; runs 3 and later are being read)

Evidence files are text: the notes, traces, element frames and screenshot measurements the tests printed into the job log, saved under `Testing/evidence/duo/`.

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| NEW-counter | Duo cover | `-flag.countVisits YES` (dry run): Home 8 s, Law essay, companion link, Mirror Search card, Close, Back, Contents chapter jump, Home, Human or Machine from the tab, Close, Law again, search landing, About | one count per page view, path of the page, label "Artificial Minds iPhone Duo App 1.0, simulator" | Home 0; each page view 1 count with its own path (law, feel, c01, c03, law again, toddler from search, about); Close, Back to a page already open, and a chapter jump add none; every line r=Artificial Minds iPhone Duo App 1.0, simulator, s=466 | OK | test02Counter, run 49477857317; NEW-counter-duo.txt |
| NEW-counter (default) | Duo cover | default launch; Law essay; Settings > Send a message | header "counts: 0, count.js served: 0, mode: off"; Safari does not open | as expected; settings-trace "send a message: not opened, counter off"; app stays in front, Safari not running | OK | test03CounterOff, run 49477857317; NEW-counter-duo.txt |
| NEW-fig9 | Duo cover | toddler essay, Figure 9, default size, then AX XXXL with Larger to its end | the pen drawing of two loops, whole, with the take line and caption "Figure 9." | image 350x351 pt (square, 1:1 like the site's 1254x1254), inside the window, alt text begins "A pen drawing of two loops"; its pixels hold dark line drawing over the whole frame (ink 10.8 percent) and the coarse map matches the site's picture; at the largest size the take line wraps to 2 lines and the caption grows, the picture stays whole; a sideways drag does not move it | OK | test05Fig9, run 49477857317; NEW-fig9-duo.txt |
| H5-C13 / C-13 | Duo cover | app on Home and in the reader, the system's own tab view (`-uiTestingPlainTabs`), the home screen: turned left and right | | the device reports each turn, but the window stays 466x678 pt and every screenshot is the same as upright, for the app, for the system's plain tab view and for the home screen; the simulator lists the cover ("primary", 1398x2034 px) with UI Orientation Portrait after the turn | (see the final row) | test01Turning, run 49477857317; H5-C13-duo-turning.txt |
| R2-a-06 / B-08 | Duo cover, iPhone 17 | viewer: double tap, then pinch | the picture zooms | double tap: picture frame 358x275 to 895x687 pt (Duo), 378x290 to 945x725 (iPhone 17); pinch also zooms | OK (gone) | test06Specifics / test05Specifics, run 49477857317; specifics-run2.txt |
| R2-C-01 / R2-a-05 | Duo cover, iPhone 17 | viewer More; reader More | a menu, no keyboard | no keyboard in either (menu Save to Photos, Copy link, Share; reader: Text size, Larger, Smaller, Copy link) | OK (gone) | same |
| R2-C-07 / B-05 | Duo cover | Law essay > Share | the sheet at once | the sheet came after 9.8 s (timed by the test) | FIX (still) | test06Specifics, run 49477857317; specifics-run2.txt |
| R2-C-11 / R2-a-12 | Duo cover | reader, swipe in from the left edge | back to the list | Back and Share gone, the Latest list shown | OK (gone) | same |
| R2-a-01 / R2-B-01 | Duo cover, iPhone 17 | Experiments > Mirror Search, Grammar Trap (Duo); Mirror Search, Human or Machine, Stitched Movie (iPhone 17) > "From the essay Can artificial minds feel? Search me." | the essay opens | the essay opens in every case (Back shown, reader trace of the essay) | OK (gone) | same |
| B-23 / A14 | Duo cover, iPhone 17 | Experiments tab > an experiment, measured at 0.5, 1, 2, 3, 5 s | drawn at once | at 0.5 s and 1 s only the bar is drawn (ink 0.4 percent, the rest white); drawn by 2 s; the experiment's trace says "state: shown" at 1.4 to 1.7 s; Human or Machine drawn at 0.5 s on the iPhone 17 | POLISH (changed: white about 1.5 s) | experiments-open-white.txt |

## Could not test on simulators

(filled in as the runs are read)

## Could not test on simulators

(filled in as the runs are read)
