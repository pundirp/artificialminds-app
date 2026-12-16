# Step 6 report: tester duo (parts B, C and D on the iPhone Duo, cover display)

Status: in progress

- Branch `step6/test-duo`, cut from `origin/main` at a7b615f. Workflow `.github/workflows/step6-duo.yml`, helpers in `.github/step6-duo/`, journeys in `UITests/Step6Duo/`.
- Evidence: pictures on the orphan branch `step6/shots-duo`, one folder per run and job; log lines with the prefix `S6D`.

## Runs

| Run | id | main commit tested | what ran |
|---|---|---|---|
| 1 | 49721642876 (job 153166378734), commit e46d500 | a7b615f | smoke: build 14 min, launch 16.8 s, three pictures pushed and opened, the displays listed |
| 2 | 49784182794 (job 153374846007), commit b0ad4d1 | a7b615f | part B as the owner; stopped after 18 of 30 band openings: the first group hit its 900 s limit and the step ended (harness: no `set +e`); 76 pictures pushed |
| 3 | (pending) | a7b615f | part B as the owner again, part D cold addresses, site down, failing loads, web process killed; part C Settings |

How the evidence is read: every test writes its screenshots to the runner, the workflow scales them to 600 px JPEGs and pushes them to `step6/shots-duo` (the loop works: run 1 onwards); the tester fetches that branch and opens the pictures. Timing and state come from `S6D` lines in the job log, which is read once the job has ended.

## The Duo in the simulator

- Device: `iPhone Duo` on the iOS 27.1 runtime of the `xcode-27` image, Xcode 27.2, the app's Debug simulator build, unsigned.
- `xcrun simctl io enumerate` (run 1) lists a 1398 x 2034 px display (the cover, 466 x 678 pt) and a 2007 x 2853 px display (the inner display, 669 x 951 pt), both powered on, plus three virtual framebuffers (720 x 480 twice, 7680 x 4320) and a capture service.
- XCUITest sees two screens (`XCUIScreen.screens.count == 2`). The app's window is 466 x 678 pt, on the cover. The second screen, 668.7 x 950.7 pt, is entirely black in its screenshot while the app runs on the cover (`run-2-49784182794/duo-b1/0002__testB01BandsOwner__inner-home-start.jpg`). The simulator has no fold or posture control, so the app could not be shown on the inner display.
- On the cover the app lays out with a column at the right: the status bar, Settings and Search at the top of the column, and the four tabs as a vertical rail lower down (run 1 element frames: Settings 404,180; Search 404,240; Home, Latest, Gallery, Experiments at x 396, y 444 to 594). `run-1-49721642876/duo-smoke/0003__testSmokeThreeShots__launch-plus-8s.jpg`.
