# Artificial Minds • Interactive QA register

Owner Astra / Lead iOS QA · ios-lead-1221 · 21 December 2026

[Board](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/board.json) · [Baseline](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79) · [First walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/50827665457)

The baseline is 43 commits ahead of main dd24f65 and none behind. Keep it frozen. Each finding below uses that build and iOS 27.3 unless otherwise marked. A remote command receipt or green workflow is insufficient for a pass.

## Findings

### QA-001 · High · Reader moves to another chapter on rotation
- **Device** iPad Pro 13-inch M5, portrait → landscape left → portrait.
- **Reproduce** Offline launch. Experiments → Search → enter folding → choose essay title. Change Large to maximum accessibility size, scroll to top, restore Large. In Contents tap Predict how a protein folds. Confirm network 8, rotate left and back.
- **Expected** Keep network 8 visible and Contents synchronized.
- **Observed** Landscape showed the end of network 9 and start of 10. Portrait showed MuZero-RC, network 9. Both highlighted network 8. Reselecting 8 eventually restored it. See QA-005 for timing.
- **Screenshot evidence** Live frames inspected in job 156866407518, commands 21–24. No saved still yet. Recapture both orientations, also without prior size change.
- **Agent** ios-place-1221-r1 · **Fix commit** pending · **Independent retest** pending.

### QA-002 · Medium · Untouched essay jumps on text size change
- **Devices** iPhone 17 Pro Max and iPad Pro 13-inch M5, portrait.
- **Reproduce** Open Folding a Protein, Folding a Shirt at its illustrated opening. Without scrolling, change system Large to accessibility-extra-extra-extra-large. Refresh, scroll to the top, restore Large.
- **Expected** Top stays at top. Illustration and heading remain together.
- **Observed** iPhone jumped to the title below the art. iPad jumped into the introduction below both art and title. Scrolling back recovered both. Switching back cropped part of the iPad art.
- **Screenshot evidence** Live frames inspected in both jobs, iPad commands 18–20. Recapture required.
- **Agent** ios-place-1221-r1 · **Fix commit** pending · **Independent retest** pending.

### QA-003 · Low · Offline Canon position drift, investigate
- **Device** iPhone 17 Pro Max, portrait.
- **Reproduce** Open The AI-Future Canon, scroll one screen, open The Lifecycle of Software Objects. Back, rotate left and back, leave the essay, offline relaunch, reopen the expanded red title.
- **Expected** Same visible portion of the shelf.
- **Observed** Book Back preserved position. After relaunch the second card began about 100 pixels lower in the scaled remote image. Same two books visible. Check sticky headings and offline banner separately.
- **Screenshot evidence** Live comparison in job 156866406869, saved pair pending.
- **Agent** ios-place-1221-r1 · **Fix commit** pending · **Independent retest** pending.

### QA-004 · Medium · Escape delivery unverified after filing
- **Devices** Both Pro devices above, portrait. Test limitation until delivered input is demonstrated.
- **Reproduce** Experiments → The Mirror Search → Begin → Skip → type one line → File it. Wait for keyboard dismissal. Send Escape from remote. On iPhone also open and dismiss Share before Escape.
- **Expected** A delivered Escape dismisses the experiment.
- **Observed** Report stayed open. iPad app trace showed no Escape or code 41. Close worked. A physical keyboard remains untested.
- **Screenshot evidence** Live frames in both jobs. Recapture with delivery trace needed.
- **Agent** ios-keys-1221-k1 · **Fix commit** pending · **Independent retest** pending.

### QA-005 · High testing risk · Remote stalls during iPad rotation
- **Device** iPad Pro 13-inch M5, landscape left → portrait.
- **Reproduce** Follow QA-001. Request portrait, wait for acknowledgement, then tap network 8 again.
- **Expected** Each action completes promptly and displayed orientation agrees with the remote.
- **Observed** Remote commands c23 and c24 timed out at 60,004 and 60,005 ms. Device eventually acted. Cause unresolved. Do not count this as a confirmed app freeze.
- **Screenshot evidence** Session command log inspected live in job 156866407518. No durable screenshot. Recheck using separate timestamps for visible response and acknowledgement.
- **Agent** ios-lead-1221 · **Fix commit** pending diagnosis · **Independent retest** pending.
## Folded Duo · run 50833246853 · portrait

The remote's live image was unavailable here. I used the remote's coordinate controls and iOS accessibility tree. A second agent reviewed all 22 saved frames. [Capture index](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/index.md). All fixes and independent retests below remain pending unless marked.

- QA-024 · Medium usability · A Likely Story → Contents → Humanizers → Humanize → Run Pangram. Expected to compare both complete passages. The 161-word rewrite fades after four lines without a visible expansion control. Independent source review confirms overflow is hidden and no expansion exists. [cover 13](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867843.jpg) · [cover 14](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867850.jpg) · [cover 15](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867856.jpg). Interactions agent, site review.
- QA-025 · Low vision · Same route, pause after Humanize. Expected legible status. NOT RUN is very pale against gray, approximately 2.1 to 1. [cover 14](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867850.jpg). Interactions agent, site review.
- QA-026 · Low editorial · Same essay, first quiz. Choose A → Not sure then B → Sure. Expected a single verdict and explanation. Feedback states right twice and wrong twice respectively. [cover 8](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867812.jpg) · [cover 10](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867822.jpg). Interactions agent. Reader wording requires approval.
- QA-027 · Medium usability probe · Offline → Latest, change Large to maximum accessibility text. Expected room to scan titles. Masthead and connection notice occupy 389 of 900 vertical image pixels. First title no longer fits. Check scrolling and smaller heights before classifying. [cover 17](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867866.jpg) · [cover 18](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867867.jpg). Devices agent.
- Also exercised intro dismissal, expanded card, Back, Law → Contents → chapter 2 → New York. The state detail updated. [cover 1](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867760.jpg) · [cover 2](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867768.jpg) · [cover 3](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867775.jpg) · [cover 4](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867781.jpg) · [cover 16](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867859.jpg) · [cover 19](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867874.jpg) · [cover 20](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867878.jpg) · [cover 21](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867885.jpg) · [cover 22](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-cover/walk-1797867893.jpg).
- QA-023 · Medium persistence probe · C1 reader bridge, device and orientation pending. Scroll in sub-2px increments, stop beyond debounce and reopen. Expected updated saved offset. Independent bridge replay found movement lost. Reader agent reproduced over 80 px at 1 px/frame. Proposed 78d1113 and performance follow-up 38aee61. Screenshot pending, no device claim.
- QA-022 separate site patch 127c0ff for Claude's review. No app bundle change. [Focused C1 checks](https://github.com/pundirp/artificialminds-app/actions/runs/50837085959) on the Mac are separate from interactive retests.

## Mini observations · run 50833246853 · portrait unless noted

All below await independent interactive retest on a repaired build. [Combined test head 14145a9 and branch manifest](ios-combined-1221-c1.md). Baseline bdb1572 remains unchanged.

- QA-016 reproduced · Medium. With offline restore enabled, Gallery → Today 74 → next 75 → Close. Reopen 75 via relaunch, close, open the first tile directly. With 1 visible, relaunch. Expected 1, got 75. [mini 2](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867228.jpg) · [mini 3](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867235.jpg) · [mini 4](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867255.jpg) · [mini 5](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867265.jpg). N2 proposed 2c8423c.
- QA-020 reproduced · Medium. Experiments → Where the Light Begins → From the essay → tap the fifth card in Can they suffer? → From the essay → Back. Expected the list. Actual first Back stays on the essay. Second returns to list. [mini 11](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867494.jpg) · [mini 12](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867509.jpg) · [mini 13](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867516.jpg) · [mini 14](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867523.jpg) · [mini 15](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867525.jpg) · [mini 16](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867532.jpg). K2 proposed c1120b5.
- QA-010 reproduced · Medium. Truck → chapter 1 → small 2 after weights stay fixed. Tap the Talking Machine URL. Sheet remains unchanged, iOS tree reports Text. Expected the linked essay. [mini 18](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867565.jpg) · [mini 19](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867570.jpg) · [mini 20](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867578.jpg). I1 proposed e6e8e56.
- QA-021 · High · Rapid scroll and rotate. Independent simulated bridge on 75242fb lost 0–115 ms scroll changes and 125–145 ms place messages. Expected visible position and persisted place to agree. R1 proposed bfc5d56. Device reproduction and screenshot pending.
- QA-022 · Low · Stitched Movie → section III reading estimate → background simulator at 0:42 → resume after 21 seconds. Expected reading estimates to pause while hidden. Actual 1:04 on return. Commands c43 and c44 at 10:37:09 and 10:37:30. [mini 10](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867428.jpg) before backgrounding. The 1:04 reading was seen live only. site-stitched-1221-i2 proposed 127c0ff for Claude. No bundle edit.
- Grammar Trap removed all four subjects and restored them via Put them back. Movie Contents II, Start, Pause, Swap with no blank, Resume worked. Light's two markers moved and changed the explanations. Truck switched from DeepSeek to Qwen. Chapter 4 stayed selected and visible through both rotations. Restoration and playback were observed live. The landscape still is cropped, so repeat the layout check. [mini 6](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867323.jpg) · [mini 7](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867329.jpg) · [mini 8](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867400.jpg) · [mini 11](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867494.jpg) · [mini 21](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867597.jpg) · [mini 22](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867605.jpg) · [mini 23](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867610.jpg) · [mini 24](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867626.jpg) · [mini 25](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-mini/walk-1797867637.jpg)
- QA-019 proposed 12c2541, QA-018 producer 11e25d3 plus consumer 6cd9b93. Both unverified.

## SE observations · run 50833246853 · portrait

All observations below are on bdb1572. Baseline image numbers refer to capture order within the SE job, exported in [this index](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/index.md). No fixes have been accepted.

- QA-008 and QA-007 reproduced in sequence with zzzx. About alone before and after Full site map. [se 1](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866716.jpg) · [se 2](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866717.jpg). Proposed 0050967, independent retest pending.
- QA-012 reproduced. Submit art immediately for a displayed count of 64, tap the unchanged field and Return again for 4. [se 3](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866734.jpg) · [se 4](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866737.jpg). Proposed 2a7537b, independent retest pending.
- QA-006 reproduced. Open Feel, swipe to the Wittgenstein passage, open Menu and reselect active essay tile 2. First Back stays in the essay. Second Back reaches Home. [se 5](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866758.jpg) · [se 6](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866769.jpg) · [se 7](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866775.jpg). Proposed 4ee8d26, independent retest pending.
- QA-014 · Medium · SE portrait. Search → Clear → 404 → tap the lone Page not found excerpt. Expected no error-page listing. Actual Home opens. [se 8](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866805.jpg) · [se 9](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866812.jpg). Assigned ios-search-1221-k2. Proposed 4da3b71, independent retest pending.
- QA-011 reproduced. Open Finch → Contents → Verity’s rule → scroll a screen → Contents. The people in this story is underlined instead of Verity’s rule. [se 11](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866848.jpg) · [se 12](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866853.jpg). Proposed 47e33cf, independent retest pending.
- QA-001/002/003 proposed 5d9aa90, QA-013 proposed 75242fb, QA-010 proposed e6e8e56. All await independent retest.
- First visit under the no-connection fixture showed Try again. Tapping it produced a spinner and returned to the prompt. Restoring the normal fixture showed the introduction and allowed dismissal. No inference about live connectivity.

- QA-018 · Medium · SE portrait. Search Zen teachers, tap the single excerpt. Expected the matching introduction in view. Actual Gallery opens with About Still Point closed. [se 16](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866999.jpg) · [se 17](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867008.jpg). K2 and N3 proposed 11e25d3 and 6cd9b93, independent retest pending.
- QA-019 · Medium · SE portrait. Human or Machine, swipe, select Human then Machine on item 2, switch system text from Large to maximum. Body and controls stay small. Reopen at maximum and both enlarge. Switch to Large, body stays large. Expected live scaling with answers retained. [se 18](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867040.jpg) · [se 19](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867041.jpg) · [se 21](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867071.jpg) · [se 22](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867076.jpg) · [se 23](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797867083.jpg). I1 proposed 12c2541, independent retest pending.
- Verified Finch footer Share expands to five choices and collapses. Attention → Contents → Glossary opened and highlighted B. Inside each layer → Back restored Finch footer. [se 13](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866938.jpg) · [se 14](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866942.jpg) · [se 15](https://github.com/pundirp/artificialminds-app/blob/astra/shots/ios-lead-1221/50833246853-1-se/walk-1797866969.jpg). No external destination used.
- QA-015 · Low · All sizes, pending device evidence. Search folding, expand results, Clear, search protein. Expected 5 with Show 23 more, source replay reports 28. ios-search-1221-k2 proposed 66fc4f1. Independent retest pending.
- QA-016/017 · Medium · See mini for QA-016, QA-017 pending device evidence. Gallery, advance one picture, close. Open another, relaunch with restore enabled, or tap Gallery again to return to top and relaunch. Expected current picture or top respectively. State replay picks the previous picture. ios-gallery-1221-n2, QA-016 proposed 2c8423c. Independent retest pending.
- QA-020 · Medium · All sizes, pending device evidence. Feel chapter IV → Where the Light Begins → return to chapter four → Back. Expected Home after one Back. Source suggests another copy of Feel. K2 proposed c1120b5, mini reproduced via Experiments. Home path and retest pending.

[Per-essay interaction inventory](ios-interact-1221-i1.md)
## Reproduction queue

These are source-based leads, not device passes or confirmed visual defects. Each is pending screenshot, fix commit and independent retest unless updated above. Test in both orientations unless limited below. Severity provisional.

| ID | Impact | Target | Steps | Expected | Predicted failure | Investigator |
|---|---|---|---|---|---|---|
| QA-006 | Medium | All | Open essay, scroll, Menu, choose current essay, Back | Leave essay | Duplicate stack entry | ios-nav-1221-n1 |
| QA-007 | Medium | All | Menu, type folding, Full site map | Reveal entire map | Filter remains | ios-nav-1221-n1 |
| QA-008 | Low | All | Menu, type zzzx | Empty result | Unrelated About remains | ios-nav-1221-n1 |
| QA-009 | Medium | Split landscape | Scroll long expanded Home card, switch to another | Start at top | Old offset persists | Lead QA |
| QA-010 | Medium | All | Your Order Is on the Truck, note 2 after weights stay fixed, tap internal Talking Machine address | Open essay | Note text loses link | ios-interact-1221-i1 |
| QA-011 | Medium | All | Finch or Canon, Contents, later chapter, scroll, inspect highlight | Selected chapter | First chapter remains selected | ios-place-1221-r1 |
| QA-012 | Medium | All | Search, enter prefix, submit immediately, wait one second | Submitted results remain | Delayed partial search replaces them | ios-search-1221-k2 |
| QA-013 | Medium | All | Search result to passage, choose another section within 3 seconds, wait 6 seconds | Last selection wins | Original scroll callback overrides selection | ios-place-1221-r1 |

## Additional source checks

- Independent reviewer replayed the search handlers with the bundled index. QA-012 went from 4 → 64 on the baseline to 4 → 4 on C1. QA-014 went from one result to zero. QA-015 correctly clears expansion in replay. Simulator retests pending.
- QA-028 · High routing probe · All devices, start portrait. Search white egret. Compare the title with the descriptive result. Expected both to open The Egret, Listening. Source replay predicts that adding a web text fragment prevents recognition of the artwork ID. Navigation agent, screenshot, fix and device retest pending.
- QA-029 · Medium routing probe · All devices, start portrait. Dismiss the Home introduction, search getting wet, tap Home excerpt. Expected the introduction containing the excerpt to appear. Source review suggests Home keeps it closed. Navigation agent, screenshot, fix and device retest pending.

- QA-030 · Medium index probe · All devices, portrait. Search 10where. Expected no match. Bundled index replay yields an inactive Two Reports score with words joined. Also check browser tab and free to use under CC BY against native content. Navigation agent, screenshot, fix and device retest pending.

## Offline and recovery probes

All three require screenshots, an assigned repair after reproduction, and independent retest. Initial source reviews by Integration. Test on the SE in portrait first, then repeat in landscape and on larger devices. [Isolated baseline fixture job](https://github.com/pundirp/artificialminds-app/actions/runs/50840382378).

- QA-031 · High · Begin keeping gallery pictures with slow requests. Terminate while Keeping, launch offline into the same store, reopen Settings. Expect an incomplete set until all files arrive. The persisted preference outlives the in-memory missing-file flag, risking a false Kept label. Devices agent verifying.
- QA-032 · Medium · Interrupt connectivity during Keep. Check Settings while the store is incomplete. Expect a way to remove partial data. A failed download appears to offer only a disabled Keep button while offline. Devices agent verifying.
- QA-033 · High · Open A Likely Story on test site A, terminate with reader visible, switch to test site B where it is absent, delay reopening by six seconds. Compare against the normal launch delay. Expect recovery to available content. A route captured before refresh can outlive the removed piece. Reader agent verifying.

## Repair checks

- [C1 SE focused job](https://github.com/pundirp/artificialminds-app/actions/runs/50837085959/job/156899148385) on 14145a9. 14 passed, 1 failed, 2 skipped. QA-007 failed at ReadingMenuNavigationTests.swift line 61 checking Gallery absence while filtered. Investigate before attributing cause. Escape after arrows and Escape after filing skipped.
- QA-023 independent synthetic check on 38aee61 restored all three slow glides with zero measured offset error. Very wide gaps still trigger fallback scans. Device checks pending.
- QA-024 and QA-025 [proposed site patches](site-pangram-1221-i3.md) bb31a94 and 11b05b5. Independent review found focus order, duplicate names and collapsed preview accessibility concerns. Revised fc521f5 passed independent fixture review for all three concerns. Live review remains open. QA-022 independent simulated lifecycle replay passed 800 cycles. Neither is changed in the app bundle.
- QA-027 [notice reflow](ios-notice-1221-d1.md) proposed 57685fb. Independent retest pending.

- QA-028 proposed 08f2632. Agent replay now resolves 305 caption routes across 99 artworks. Needs independent device check.
- QA-007 proposed test correction cb1a68b scopes the Gallery check to the menu instead of the entire window. Do not close based on the test change.
- The first unfolded job stopped at link time. The workflow generated a second helper with the same name as the one in the remote. [Retry](https://github.com/pundirp/artificialminds-app/actions/runs/50839980975) separates them. Test infrastructure only.

## Activity

- [Six-layout interactive baseline](https://github.com/pundirp/artificialminds-app/actions/runs/50833246853) runs the frozen product via e2f7695, an isolated test workflow. SE, mini and folded Duo evidence linked above.
- QA-004 test change [5f2a882](https://github.com/pundirp/artificialminds-app/commit/5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4) adds stricter Duo delivery checks. Product behavior unverified.

## Journey coverage on bdb1572

P means partially exercised by hand. A dash means no recorded walkthrough. Neither mark means a pass. Track the repaired builds separately. The test harness substitutes local content and blocks external openings. No live service or actual message delivery is covered.

| Journey | SE | 17 Pro Max | Folded | Open | mini | Pro 13 |
|---|---|---|---|---|---|---|
| Initial launch and introduction | P | - | P | - | - | - |
| Home and expanded cards | P | P | P | - | P | - |
| Latest and offline banner | - | - | P | - | - | - |
| Search | P | - | - | - | - | P |
| Reading menu and map | P | - | - | - | - | - |
| Settings and About | - | P | - | - | - | - |
| Keep for offline and interrupted download | - | - | - | - | - | - |
| Can Artificial Minds Feel? | P | - | - | - | P | - |
| Artificial Minds and the Law | - | - | P | - | - | - |
| Who Learns Faster | - | - | - | - | - | - |
| A Likely Story | - | - | P | - | - | - |
| A Talking Machine of Your Own | - | - | - | - | - | - |
| Who Killed Aldous Finch? | P | - | - | - | - | - |
| How Attention Works | P | - | - | - | - | - |
| The AI-Future Canon | - | P | - | - | - | - |
| Your Order Is on the Truck | - | - | - | - | P | - |
| Folding a Protein, Folding a Shirt | - | P | - | - | - | P |
| Same Camera, New Lens | - | - | - | - | - | - |
| Still Point introduction and viewer | P | P | - | - | P | - |
| Mirror Search | - | P | - | - | - | P |
| Human or Machine? | P | - | - | - | - | - |
| Grammar Trap | - | - | - | - | P | - |
| Stitched Movie | - | - | - | - | P | - |
| Where the Light Begins | - | - | - | - | P | - |

## Coverage

Partial baseline only. Tests shared across both Pro devices include Mirror typing, filing, keyboard dismissal and Close, plus Folding at maximum system type. No signed-device claims.

| Surface | Interactive observations | Outstanding |
|---|---|---|
| iPhone SE | See SE observations | Partial |
| iPhone 17 Pro Max | Switched cards, Canon detail and Back, rotation, offline reopening, Mirror Share dismissed, Still Point intro, 74 → 75 → 74, Settings → About → Back | Remaining journeys and findings |
| Duo cover | See folded Duo | Partial |
| Duo inner | Pending | Entire round |
| iPad mini | See mini observations | Partial |
| iPad Pro 13 | Offline, search map, no results, delete and recover, title, Contents, chapter jump and rotation | Remaining journeys and findings |

## Verification rules

Reproduce on the baseline before comparing a repair on its exact commit. Reviewer must differ from author. Store clean simulator images only, under astra/shots. Record passes, failures, skips and blocked actions separately. No completed comprehensive rounds, no final regression or independent signoff yet.
