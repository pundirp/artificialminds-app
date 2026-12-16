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

(Filled after the Part A runs.)
