# Native QA 1227-a6 — isolated follow-up walk

Status: WALK COMPLETE AND EVIDENCE REVIEWED (partial campaign coverage only). Owner authorised using whichever of the three Mac runners is available. No change to product code, main, or any existing runner job.

- App under test: `d7e202b357313a8b37a3b161c9a9805bd2ed1f89` (frozen).
- Walk automation: `e591e290f4f3f1fafbb2d3753758a4301cc48584`; fixture `ab86eee16c22bc9bf7bda709c423618e6df7e4e4`.
- Isolated task branch: `astra/ios-native-1227-a6`, workflow commit `86e888d2cb1416e4ece2816d6d9529cd678d8b62`.
- [Native walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615): Both jobs completed sequentially on authorised Mac runners. Each uses a disposable simulator, distinct loopback fixture port and its own workspace.
- Plan: 31 Pro Max steps and 37 Duo steps, including folded and unfolded transitions, reader search, rotation and app interruption/resume, then Mirror Search with native typing.
- This is a scripted native UI walk with screenshot evidence, **not** a live browser-manual session. The 32 screenshots and 68 action log entries were inspected after the run. No new significant defect was confirmed on these narrow routes; no named fix independently retested.
- Browser remote at 127.0.0.1:18763 was unreachable from the internal cloud browser. No desktop or personal browser was touched.
- Existing iPad window repair is Fable's ownership, not duplicated. No merge, release, signing for distribution or upload to Apple.

## Pro Max — executed and visually reviewed

- iPhone 17 Pro Max, iOS 27.3; native XCUITest taps, rotation, keyboard, system home and foreground. [Job 161279658339](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615/job/161279658339); completed in 159 seconds of walking; 31 logged actions, 15 screenshots. [Screenshot and action log artifact](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615/artifacts/17995211266).
- Fresh launch, intro Close, Search, keyboard typed `thermostat`, tap the experiment result. The screenshot shows the matching Thermostat in Where the Light Begins. `001`–`003`.
- Rotate landscape, go to system Home, activate app, rotate back. The same portion of the experiment remains visible. Portrait before/after images `002`, `003`, `006` are byte-identical; landscape `004`, `005` are byte-identical.
- Back returned to the search sheet, retained `thermostat`, and no keyboard was covering results. `007`.
- Experiments → Mirror Search → Begin; all nine timed Continue taps succeeded; the report entry and iOS keyboard remained visible, entered synthetic text exactly, File it removed the keyboard and displayed the input, No revealed the second report. `008`–`015`.
- No new significant issue confirmed on these narrow paths. Search's "1 RESULT" label is above the article results, with a separate Experiments section; could be clearer but not logged as a confirmed defect. Not a comprehensive journey pass, nor an independent reproduction of a named fix.
- Reviewed all 15 JPEGs visually and the full scrubbed action log. Job log passed the repository's path/machine-name/alarm-clock pattern checks; artifacts contained no matching log paths. Its disposable simulator was deleted. Duo is next.

## Duo — executed and visually reviewed

- iPhone Duo, iOS 27.3. Hinge requests at 0° (466 × 678 window reported by walker) and 180° (669 × 951 reported immediately after hinge request). Actual captured screen layouts confirm the cover and expanded screens. [Job 161279657663](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615/job/161279657663); 224 seconds of walking; 37 logged actions, 17 screenshots. [Screenshot and action log artifact](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615/artifacts/17994333536).
- Cover: open Search, type synthetic query, open Thermostat experiment match, matching row and instructions visible (`001`–`003`).
- Unfold while reading, press system Home, reactivate: the matching section remained visible, before/after interruption screenshots `004` and `005` byte-identical.
- Search was reopened after leaving the reader, preserving its earlier query. The walk deliberately typed again without clearing; screenshot `006` shows `thermostatthermostat`, which the search interpreted as two words. Not a keyboard delivery fault: both typing actions were requested, and the content match was still present. Run next time with clear-and-replace and no-match queries. This pass does not claim new-query reset behavior.
- Open Thermostat in expanded layout, matching content visible (`007`–`008`); then open Mirror Search, Begin, nine Continues, type report using expanded keyboard, File it, choose No. All actions completed with result and keyboard screenshots `009`–`016`. Fold back while reports are visible: both reports and the typed input survive (`017`).
- Visually reviewed all 17 JPEGs plus the full action log, no new significant product fault confirmed. Both log and artifact text passed repository privacy patterns. The isolated simulator was deleted. No existing job or device was cancelled or reused.

## Remaining

This is native, screenshot-backed scripted exploration, **not browser-manual verification**. It expanded current-build evidence for Pro Max, Duo cover and Duo expanded on these narrow paths; no evidence for SE, mini, or Pro 13 on this particular run. No comprehensive journey closure, named-fix closure, or final regression claim. Follow-up priorities: iPad multiwindow/back after Fable's fix, all alternative experiment paths and state resets, dynamic type, offline cold start, relaunch, bookmarks and chapter highlighting; then perform complete device-matrix manual rounds. The local interactive browser bridge was unavailable; no desktop control. Evidence is in the two run artifacts (three-day retention). Thirteen individually reviewed representative screenshots were also published permanently in [the evidence index](https://github.com/pundirp/artificialminds-app/blob/astra/shots/astra-native-1227-a6-52156616615/index.md) on astra/shots; commit `a39f3b295c8fe89bc450c20dc7705fc410d2a835`. All 13 uploaded blob SHAs were checked against the original JPEGs.
