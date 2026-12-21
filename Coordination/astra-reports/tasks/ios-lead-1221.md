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
## Reproduction queue

These are source-based leads, not device passes or confirmed visual defects. Each is pending screenshot, fix commit and independent retest unless updated below. Test in both orientations unless limited below. Severity provisional.

| ID | Impact | Target | Steps | Expected | Predicted failure | Investigator |
|---|---|---|---|---|---|---|
| QA-006 | Medium | All | Open essay, scroll, Menu, choose current essay, Back | Leave essay | Duplicate stack entry | ios-nav-1221-n1 |
| QA-007 | Medium | All | Menu, type folding, Full site map | Reveal entire map | Filter remains | ios-nav-1221-n1 |
| QA-008 | Low | All | Menu, type zzzx | Empty result | Unrelated About remains | ios-nav-1221-n1 |
| QA-009 | Medium | Split landscape | Scroll long expanded Home card, switch to another | Start at top | Old offset persists | Lead QA |
| QA-010 | Medium | All | Your Order Is on the Truck, note 2 after weights stay fixed, tap internal Talking Machine address | Open essay | Note text loses link | ios-interact-1221-i1 |
| QA-011 | Medium | All | Finch or Canon, Contents, later chapter, scroll, inspect highlight | Selected chapter | First chapter remains selected | ios-place-1221-r1 |
| QA-012 | Medium | All | Search, enter prefix, submit immediately, wait one second | Submitted results remain | Delayed partial search replaces them | ios-keys-1221-k1 |
| QA-013 | Medium | All | Search result to passage, choose another section within 3 seconds, wait 6 seconds | Last selection wins | Original scroll callback overrides selection | ios-place-1221-r1 |

## Activity

- [Six-layout interactive baseline](https://github.com/pundirp/artificialminds-app/actions/runs/50833246853) runs the frozen product via e2f7695, an isolated test workflow. Evidence pending.
- QA-004 test change [5f2a882](https://github.com/pundirp/artificialminds-app/commit/5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4) adds stricter Duo delivery checks. Product behavior unverified.

## Coverage

Partial baseline only. Tests shared across both Pro devices include Mirror typing, filing, keyboard dismissal and Close, plus Folding at maximum system type. No signed-device claims.

| Surface | Interactive observations | Outstanding |
|---|---|---|
| iPhone SE | Pending | Entire round |
| iPhone 17 Pro Max | Switched cards, Canon detail and Back, rotation, offline reopening, Mirror Share dismissed, Still Point intro, 74 → 75 → 74, Settings → About → Back | Remaining journeys and findings |
| Duo cover | Pending | Entire round |
| Duo inner | Pending | Entire round |
| iPad mini | Pending | Entire round |
| iPad Pro 13 | Offline, search map, no results, delete and recover, title, Contents, chapter jump and rotation | Remaining journeys and findings |

## Verification rules

Reproduce on the baseline before comparing a repair on its exact commit. Reviewer must differ from author. Store clean simulator images only, under astra/shots. Record passes, failures, skips and blocked actions separately. No completed comprehensive rounds, no final regression or independent signoff yet.
