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
| 2 | (pending) | 94e6b42 | Duo, iPhone 17 | yes |

Run 1: the build compiled and the journeys ran (iPhone 17: Canon, addresses and Keep passed; Duo: the counter with counting off and the Canon passed; others hit their own time limits or an element that left the screen). Its screenshots could not be looked at: the artifact download is redirected to a storage host that this tester's network proxy refuses, and that refusal is final. From run 2 on, every note, element frame, trace and an on-device measurement of each screenshot (paper colour, how much of the screen is ink, where the ink is, red ink, a coarse map of the screen) are printed into the job log, which can be read. Rows that need an eye on a picture and cannot be decided from those measurements are marked NOT TESTED with that reason.

## Verdict table

(filled in as the runs are read)

## Could not test on simulators

(filled in as the runs are read)
