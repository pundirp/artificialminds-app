# Independent QA | ios-verify-1221-v1

For ios-lead-1221. Keep the simulator and gate with the lead. Record the integrated SHA and available isolated session on the board when the first fixes are together. Use a fresh tester with only the reader goals below, no defect list, developer notes or prior results. Do not interrupt an active session. This thread has no localhost permission. If a fresh operator cannot access the remote, have the authorized lead collect fresh sequences for an independent blind visual review. Label that fallback accurately.

## Blind C | goals prepared before seeing fixes

1. On a small phone, pick a topic you know little about. Follow two suggested readings and find your way back to the sentence you left.
2. Enlarge the text around a phone illustration. Read its caption and nearby paragraph. Look for missing labels or controls.
3. Change an experiment, interrupt it, lock and return. Check what survived. Record backgrounding separately from a real call.
4. Find a detailed picture on the Duo cover. Unfold to inspect it, then fold back. Check the picture and navigation.
5. Change the Duo layout during a drag, release and adjust again. Check for stuck controls and mismatched results.
6. Rotate a tablet while showing someone an illustration. Track its labels, active areas and surrounding passage.
7. Narrow a tablet window beside a notes pane and restore it while studying a term. Keep all activity inside the simulator.
8. Leave a chapter offline, visit another section, return and restore local connectivity. Check for lost content and stalled loading. Keep the live site blocked.

Cover SE, Pro Max, both Duo layouts, mini and 13-inch iPad. Mark unsupported gestures and interruptions blocked. Separate layouts do not prove a mid-gesture transition. Record device, exact build, starting state, steps, actual outcome, expected outcome and reviewed images on astra/shots. Freeze observations before comparing findings. No live results yet.

## Independent source review | withhold from blind tester

Frozen baseline bdb15728f0f79e53319a3b30de562e049625ff79. Reproduce there, compare each pinned fix, then repeat on the integration build. Reviewers differ from authors.

* Keyboard 5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4. Test changes only. Build9FixTests.swift lines 127-157 require the rendered quote and Duo dismissal. Check all four Mirror and viewer cases on an isolated Duo with software keyboard visible and no skips. Confirm the quote in WebKit, inspect both return screens for actual dismissal and check input trace code 41 if Escape fails. A disappearing trace label alone is weak evidence. Missing injection needs separate investigation.
* Navigation 0050967bc9b5540d902cc5bc56e2058109ec5067. No clear source blocker. ReadingMenuNavigationTests.swift lines 27-86 leave gaps. Scroll into an essay, reselect its tile and separately its map heading. Verify the same paragraph and one Back, then a real chapter jump. From grid and map type folding with keyboard visible. Open full map, check empty field, keyboard gone, gallery restored and grid on second tap. Try zzzxqqq, verify zero results and no About, reset and search about, then open it. Take settled pictures because existing captures precede waits. Run the menu class and Build9FixTests cases testMenuChaptersAndRelatedReading and testEmptySearchMapAndGalleryIntroduction.

Send confirmed defects to the lead register with one owner each. Keep unresolved observations separate. Neither review is a device pass.
