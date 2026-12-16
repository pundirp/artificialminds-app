# Step 6 tester reviewer: Part G, Apple's reviewer

Status: in progress

- Branch: `step6/test-reviewer`, cut from `main` at a7b615f. Only my own files are added (UITests/Step6Reviewer,
  .github/step6-reviewer, .github/workflows/step6-reviewer.yml, this report and Testing/evidence/reviewer).
- Devices: iPhone 17 Pro and iPad Pro 13-inch (M5), simulators on the `xcode-27` runner (Xcode 27.2).
- Build: the Release configuration for the simulator, unsigned (CODE_SIGNING_ALLOWED=NO). The workflow writes a small
  XcodeGen spec at run time that includes the app's own `project.yml` unchanged and adds one scheme, `S6RRelease`, whose
  test action builds the app and the UI tests in Release. Nothing of the app is changed.
- Evidence: screenshots on the orphan branch `step6/shots-reviewer`, folder `run-<n>-<run id>/<device>-<phase>/`
  (600 px JPEG, opened one by one with the Read tool); log lines with the prefix `S6R` in each job's log.
- "Offline" in a Release build: the site is cut on the runner (`.github/step6-reviewer/net.sh`: /etc/hosts and a pf
  rule for artificial-minds.org, as yesterday's step4/test-iphones driver did), restored at the end of each phase and
  again at the end of the job. This is not Airplane Mode: the system still reports a network path.

## Runs

| Run | Commit tested | Run id | What |
|---|---|---|---|
| 1 | c0b409c (main a7b615f + smoke files) | 49721760917 | Smoke: Release build, 3 pictures, tree census, test switches |
| 2 | 3453032 (main a7b615f + harness) | 49737644868 | iPhone 17 Pro: Release checks, notes online, Keep, the site cut (after Keep and from a fresh install). Springboard and Reduce Motion phases ran out of time; four notes steps lost to harness faults (stale elements, a swipe that closed the viewer with the share sheet) |

Run 1 facts: the Release build for the simulator built (14 minutes) and ran; first launch to Home's first band 26.5 s
including the runner's install; the pictures arrived on the shots branch and open. The binary scan and a launch with
`-uiTesting -uiTestingTrace -uiTestingOffline -uiTestingFirstLaunch` showed no test identifier and no "No connection"
line online (tree: 133 elements, 24 identifiers, 0 hits, same as with no argument).
