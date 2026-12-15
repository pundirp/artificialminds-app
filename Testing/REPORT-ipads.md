# Step 4 final blind recheck: family ipads

- Family: ipads (tester "ipads", blind)
- Devices: iPad mini and iPad Pro 13-inch (M5) simulators, iPadOS 27.x, Xcode 27.2, GitHub `xcode-27` runners, unsigned Debug simulator builds
- Branch: `step4/test-ipads` (harness: `.github/workflows/step4-ipads.yml`, `.github/step4-ipads/`, `UITests/Step4Ipads/`)
- Site copy: `pundirp/artificialminds` at b0ae0ab
- Runs: run 1 = 49464602342 (branch head 3727038, main 94e6b42); run 2 = 49472199028 (branch head 9b1a047, main 94e6b42); run 3 pending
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

## Run 2 (49472199028)

Mini: all eight journeys passed (counter x3, Human or Machine?, Grammar Trap, tabs, large words). 13-inch: the canon,
figure 9 and keys journeys each ran into the 9 minute limit (every element query on the long pages takes about 10 s on
the 13-inch), but their notes up to that point are in the log; the rest moves to runs 3 and 4.

## Verdict table

Evidence: `test / run / note` names the `S4N|` lines in that run's job log (attachment names `i-<dev>-<test>-<seq>-<step>`).

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| NEW-counter | mini | default build: Home, Settings > Send a message, About; then `-flag.countVisits YES`: Home 8 s, the law essay, a Contents jump, More > Larger, Back, the law essay again, The Grammar Trap and its essay line, a search landing, Gallery viewer, A Likely Story, 15 s in the background, rotation | Nothing sent by default; Send a message keeps the app in front; dry run: one count per page view, site path, label `Artificial Minds iPad App 1.0, simulator` | Default: `counts: 0`, `mode: off` on Home and About; Send a message: app state 4 (front), Safari state 1 (not running), trace `send a message: not opened, counter off`. Dry run: Home 0 counts; law essay 1 count `p=/artificial-minds-and-the-law/artificial-minds-and-the-law.html r=Artificial Minds iPad App 1.0, simulator`, every line `count dropped (dry run)`; the chapter jump, Larger, Back and leaving the reader add nothing; opening the essay again adds one (2); Grammar Trap 1, its essay line 1 more (`/can-artificial-minds-feel/can-artificial-minds-feel.html`), Back adds nothing; search landing on the toddler essay 1; the native viewer 0; A Likely Story 1; background and rotation 0. `count.js served` always equals counts. | OK | testE1CounterDefault, testE2CounterDry, testE3CounterMore / 49472199028 / `-counts`, `-send-a-message` |
| H5-B16, B-16 | mini | XXXL and AX3, portrait and landscape: the app beside `-uiTestingPlainTabs` (a bare system tab view with the same four tab names, no app code in the bar) | Prove whether hiding a tab is the system's | The bare system tab view at XXXL and at AX3 in portrait reads `Home Latest Gallery >` (OCR, y 42), Experiments behind the chevron, exactly as the app (`Home`, `Latest Gallery`, Experiments clipped). In landscape both show all four in the sidebar. So the hidden tab is the system's own behaviour. The other half of B-16 is gone: `Still / Point / Gallery`, Gallery whole, at XXXL and AX3. | OK (system behaviour) | testA1Tabs / 49472199028 / `xxxl-plain-P-look`, `xxxl-app-P-look`, `ax3-plain-P-look`, `ax3-app-P-look`, `-tabs` |
| R2-B-07 | mini | Home, default size, full screen | Still Point Gallery wraps between words | `Still` / `Point` / `Gallery` (OCR y 172, 195, 214), Gallery whole. The 628 pt window was not tried. | OK | testA1Tabs / 49472199028 / `default-app-P-look` |
| B-17 | mini (and 13-inch at AX5) | AX3 and AX5, Your Order Is on the Truck, Contents open | Words wrap between words | Mini AX3: `Conte` / `nts`; mini AX5: `Cont` / `ents`, `Ontolog` / `y: write`; 13-inch AX5: `Content` / `S`. Home titles whole. | FIX | testA2LargeWords / 49472199028 / `ax3-truck-contents-look`, `ax5-truck-contents-look`; testH1Fig9 / 49472199028 / `ax5-fig9-P-look` (13-inch) |
| NT-experiments (The Grammar Trap) | mini | Open, tap the four red words, read the summary, Put them back, play to the end, end link | Each tap lifts a subject; summary; end link to the essay | Four taps lift `It`, `The lightning`, `I`, `I` (4, 3, 2, 1, 0 left); summary `Four subjects, lifted. Nothing described got smaller...`; Put them back restores 4; the end reads `Lift the word and nothing falls...`, `THE FIVE EXPERIMENTS`, `You are here`; `BACK TO THE ESSAY, AT THE EXPERIMENTS` opens the essay at the experiments in 3.1 s with Back and Contents. | OK | testC2GrammarTrap / 49472199028 / `gt-lifts`, `gt-put-back`, `gt-summary-look`, `gt-end-look`, `gt-end-link` |
| R2-B-01 | mini | Human or Machine? > the essay line under the title | The essay opens | Back after 3.4 s, the essay drawn; from The Grammar Trap the same line opens the essay too (its count is in the counter trace). | OK | testC1HumanOrMachine / 49472199028 / `hm-top-line`; testE3CounterMore / `gt-top-line-counts` |
| B-23 | mini | Human or Machine? from the Experiments tab, portrait | Drawn at once | At 3 s the page is drawn: title, intro, the first pairs with `Human` / `Machine` (OCR). | OK | testC1HumanOrMachine / 49472199028 / `hm-open-3s-look` |
| B-14 | mini | Experiment bar vs reader bar | One bar style | Experiment: `Close` text at left and small-caps title `HUMAN OR MACHINE?`; reader: round Back arrow, no title. Unchanged. | POLISH | testC1HumanOrMachine / 49472199028 / `hm-open-3s-look`, `hm-bar-top-buttons` |
| R2-B-05 | mini | Human or Machine? > Share | Share sheet at once at the button | About 4 s after Share the screen is unchanged (same colour map and OCR as before, no dimming, no sheet, no Copy button). Rechecked with 1, 3, 6 s looks in run 3. | FIX (run 3 recheck) | testC1HumanOrMachine / 49472199028 / `hm-share-6s-look`, `hm-share-esc` |
| NEW-canon | 13-inch | The AI-Future Canon > coordinate tap on the Exhalation card; scroll to the verdicts; Close; reopen, Escape; reopen, rotate, the app's Back | Pop-up with elders' verdict cards and portraits; Close clear of the bar and working; Escape closes; back at the same place | The tap opens the pop-up (title `Exhalation: Stories`, `FIND ON AMAZON` not tapped, reviews); `THE ARTIFICIAL ELDERS' VERDICTS` shows three cards `The Historian`, `The Builder`, `The Sage`, each with its verdict text and a picture above the name. The pop-up Close sits at y 125 to 163, below the app bar; Close closes it and the card is at the same place (frame y 844 before and after). Escape left the pop-up open, but it also left the system's own More menu open (see R2-B-03), so the synthetic key does not seem to reach the app. Rotation keeps the pop-up (Close at 1200,107 in landscape). The app's Back with the pop-up open leaves the essay for the Latest list. Edge swipe and offline portraits: run 3. | OK so far (Escape: see limits) | testG1Canon / 49472199028 / `def-a-open-look`, `def-a-verdicts-look`, `def-a-open-modal`, `def-a-closed-modal`, `def-a-place`, `def-b-esc-modal`, `def-c-L-modal`, `def-c-after-back-bar` |
| NEW-fig9 | 13-inch | Who Learns Faster > Contents > ch. 4, up to Figure 9; default size portrait and landscape, and AX5 | Whole, nothing clipped, no sideways pan, labels readable | Default: the picture 596 x 596 pt at x 373 to 969 in a 1032 pt window; landscape x 657 to 1253 of 1376; AX5 692 x 693 pt at x 325 to 1017. The colour map shows the square outer loop with straight sides. OCR reads every label: `OUTER LOOP: PRE-TRAINING`, `reads text, guesses each next word,`, `adjusts the weights a little after every guess`, `INNER LOOP`, `in-context learning`, `style guide`, `two good reports`, `a third report in the same style`, `the weights stay as they were`, `the weights change slowly, over trillions of words`; caption `FIGURE 9. Pre-training, the slow outer loop...` whole. | OK | testH1Fig9 / 49472199028 / `def-fig9`, `def-fig9-P-look`, `def-fig9-L-look`, `ax5-fig9`, `ax5-fig9-P-look` |
| H5-B19 | 13-inch | Truck essay at ch. 1, tap in the page, then keys | Space and arrows move the page | Space pages down (probe y 2686 > 1444 > 202), Shift-Space back up (1444); Down arrow x3 moves 144 pt, Up arrow x2 moves 96 pt. | OK (Space and arrows) | testI1Keys / 49472199028 / `key-space`, `key-shift-space`, `key-down-x3`, `key-up-x2` |
| B-19 | 13-inch | Other keys | Keyboard parity | Page Down, Page Up, Command-Down, Command-Up, End, Home: no move at all (probe stays at 1396). Command-F right after launch on Home: no search. Escape: no effect anywhere tried (reader, More menu, share sheet). | POLISH (Escape: limit) | testI1Keys / 49472199028 / `key-page-down` to `key-home`, `cmd-f-home` |
| R2-B-03 | 13-inch | Reader > More > Escape, then Space | Menu closes | Escape: menu stays (`Larger shown after Escape: true`). Space: the menu closes but the page under it also jumps a screen (probe 1396 > 154). | POLISH | testI1Keys / 49472199028 / `more-esc`, `more-space` |
| B-05 | 13-inch | Truck essay > Share | Sheet at once, at the button | At 10 s the sheet is a popover at the top right under Share with the piece's title, `artificial-minds.org`, Copy, Open in Safari, Add to Reading List (OCR; nothing was tapped). No sheet element was found at 1, 3 and 6 s; timing is rechecked by OCR in run 4. | pending | testI1Keys / 49472199028 / `share-10s-look` |

Rows still to come: NT-network-ipad and C-02, C-04, C-06 to C-09 (network failure states), Human or Machine? to its
end, B-07, B-08, R2-B-02 (viewer), B-10, B-29, B-12, R2-B-04, A01, A04 (lists), B-26, B-24 (search), B-02, R2-B-06 (Contents),
B-27 (audit), C-21 (relaunch place), R2-a-03 and C-18 (Keep), fresh eyes without `-uiTesting`, and the rest of the
section 5 item 1 rows.
