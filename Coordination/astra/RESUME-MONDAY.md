# Artificial Minds iOS app: where to pick up on Monday

Written Friday 18 December 2026, 12:15 New York. Work is paused on the owner's word to save tokens. Nothing is running. No hourly check is scheduled.

## State
- TestFlight holds version 1.0 build 9, from main dd24f65 of pundirp/artificialminds-app. Only the owner sees it. Nothing has gone to Apple for review. (Build 9 is the build called "build 8" in earlier notes; the upload tool numbered it 9.)
- The owner used build 9 on his iPhone on 18 December and judged it poor: twenty findings, in his own words, in `reports/owner-findings-build9.md` (items 1 to 14 diagnosed with file and line; 15 to 20 recorded, not yet diagnosed).
- The loading and drawing layer is sound and tested (reports `step7b-firstrun.md`, `gate-dd24f65.md`). The design layer and several controls are not.

## Rules from the owner for the next round
- Opus agents do the work. The main session coordinates and writes little. Short messages.
- He sends no screenshots. An agent must use the app by hand in a simulator and take its own.
- He refused control of his whole Mac. The simulator is to be used through a local web page in the Claude desktop app's browser pane.
- His Mac is the test machine: self-hosted runner `am-mac`, label `pundir-mac`, Xcode 27.3, iOS 27.3. Start it with `./run.sh` in the runner folder and `caffeinate -dims`. Rules for jobs there are in `reports/fix-step7e-start.md` ("Recipe for the owner's Mac") and the working pattern is branch `gate/dd24f65` at commit 6362b7a. Never ci.yml or the TestFlight workflows on it. No path, hostname or account name in a public log.
- Nothing goes to Apple, and no new words reach a reader, without his yes.

## Branches (all pushed; none merged)
| Branch | Head | What | State |
|---|---|---|---|
| main | dd24f65 | build 9 | green |
| fix/build9-first-four | 28d2abf | findings 14 (cannot type in an experiment), 12 (viewer label and icons), 11 (artist names off the collection), 7 ("Companion article") | stopped mid-work; run 1 (50339846122, reproducing item 14) ended in failure and is unread; run 2 was cancelled; fixes not proven; a temporary workflow is on the branch; report `reports/fix-build9-first-four.md`; worktree /home/claude/wt-b9-four may hold uncommitted edits |
| tool/sim-remote | da25288 | the simulator page (server on 127.0.0.1:8765, a UI test that carries taps and typing) | built and checked locally; its first self-test on the Mac (run 50340154276) ended in failure and nobody has read why; report `reports/sim-remote.md` has the start command |
| feature/follow-the-site | d6dd955 | app side of "1.0 follows the website" | READY TO MERGE, proven on the Mac; report `reports/follow-the-site-app.md`; site-side instructions in Contract/SITE-SIDE.md on that branch |
| proof/site-refresh | 3ed93dd | 8 tests, already inside feature/follow-the-site | no action |

## Monday, in this order
1. Runner on. Finish `tool/sim-remote`: read why its first self-test failed, get it to pass on the Mac, then one Opus agent uses the app by hand through http://localhost:8765/ in the browser pane: the twenty findings first, then every screen, with its own screenshots. Output: one list.
2. One Opus fixer finishes `fix/build9-first-four` (item 14 first: reproduce with the software keyboard, then fix), then takes item 20 (hero pictures cropped on Latest) and the fault parts of 4 (text size stored past what the page shows) and 8 (Contents list must scroll before the sheet grows).
3. The owner's decisions, one line each, still open: 1 reader bar (floating glass controls, always visible or hidden after a long scroll); 2 About (has the site's About changed since 15 December; does the message form show in the app); 3 share (the site's share panel back at the end of each article); 4 text size (in Settings alone; how many sizes); 6 Continue Reading (what a finished essay shows); 10 search (every piece and its chapters under the empty field; the site map); 13 Still Point intro (first screen of the Gallery tab, or a row); 18 and 19 (appendix collapsed, further reading: on the website too, or in the app alone); who builds the app.json generator in the site's publish script.
4. Design round by two Opus agents, as phone-sized pictures for him to choose from: reader controls (1), Settings (5), Contents (8, 17), the Read button (9), Home's top row (15), the Canon's book page (16), search and site map (10), appendix button wording (18), further reading (19), the gallery detail (12) if the fix is not enough. Read design-guide/README.md and rules/type-and-palettes.md on the Mac first.
5. Then build, gate on the Mac (pattern of `gate/dd24f65`), merge `feature/follow-the-site`, upload the next build, and only then ask him to look again.

## Testing lesson to carry over
The scripted tests checked that controls exist, never what a reader then sees. No test typed into a page. Every fix from now on needs a test that does what a finger does, and each round ends with a by-hand pass in the simulator before the owner is asked to look.

## Where things are
- Reports: /home/claude/reports/ in the session's cloud workspace (kept up to 30 days; copy what matters). The same notes are in this folder on the Mac under `reports-2026-12-18/`.
- The page for the owner: `build-9-everything-for-apple.html` (seven slots need his words; reviewer notes need Astra).
- After shipping: set the Mac's name back, remove the runner in the repo's settings, delete the `_transfer` folder in the screenshots package.
