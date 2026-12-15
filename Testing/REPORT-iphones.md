# Step 4 report, family iphones

Status: in progress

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
| 5 | (pending) | 94e6b42 | SE: Canon ways back, Figure 9, Light, Stitched, plain; Pro Max: return, law essay end, share, viewer, Figure 9 |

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

## Verdict table

(filled after each run)

## Could not test on simulators

(filled after the runs)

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
