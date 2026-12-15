# Step 4 final blind recheck: family ipads

- Family: ipads (tester "ipads", blind)
- Devices: iPad mini and iPad Pro 13-inch (M5) simulators, iPadOS 27.x, Xcode 27.2, GitHub `xcode-27` runners, unsigned Debug simulator builds
- Branch: `step4/test-ipads` (harness: `.github/workflows/step4-ipads.yml`, `.github/step4-ipads/`, `UITests/Step4Ipads/`)
- Site copy: `pundirp/artificialminds` at b0ae0ab
- Runs: run 1 = 49464602342 (branch head 3727038, main 94e6b42); run 2 pending
- Status: in progress

## How the evidence reaches the tester (read this first)

The run artifacts (screenshots) cannot be fetched from this tester's session: the artifact download redirects to the
Azure blob host of GitHub's result storage, and the session's network proxy refuses that host (HTTP 403, "no rule or
network setting allows this host"). A proxy refusal is final (brief section 6), so it was not worked around. The job
logs do reach the tester. From run 2 on, every journey prints its evidence into the job log as text lines
`S4N|<attachment name>|<line>`: element frames and states, the app's own traces (reader, counter, settings), and for
each screen a "look": the screenshot read on the device by Apple's Vision text recognition (each line of text with its
place in points) and a coarse colour map (12 to 16 pt per cell: ` ` white, `-` paper, `+` light grey, `=` mid grey,
`#` dark, `R` red, `b` blue, `o` other). The screenshots themselves are still attached to the run's artifacts under the
same names, for anyone who can open them. Verdicts below rest on those text lines; a row that needs a judgment by eye
that text cannot carry is marked NOT TESTED with this reason.

## Run 1 (49464602342): harness result

Both builds compiled. Several journeys were too long: web view queries on the long pages ran past the per-test limit
and were stopped with no evidence (counter, canon, figure 9), and two experiment journeys stopped at an XCTest error on
a page link's hittability. Run 1 gives no verdicts; the journeys were split and rewritten for run 2.

Verdict table and findings follow after run 2.
