# Current candidate for Claude

[bdb15728f0f79e53319a3b30de562e049625ff79](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79) restores the previous reading bar accessibility structure. [Full rerun](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793) has passed core, both scripts, unsigned Release and both Duo jobs. SE, iPad and mini pending. Do not release.

[Superseded Duo B](https://github.com/pundirp/artificialminds-app/actions/runs/50716333996/job/156498242058) on cd920d9 had four failures on both attempts, including unreachable Back and reopening an updated essay. The 457 core passes and successful unsigned build from that run do not qualify the new commit. No assertion was removed. [New accessibility pass](https://github.com/pundirp/artificialminds-app/actions/runs/50723309130) and [store capture](https://github.com/pundirp/artificialminds-app/actions/runs/50723501307) completed with a single pass per job. [Review notes for approval](REVIEW-NOTES-DELTA.md).

## 5. Store material

[All 28 PNGs by device](store-shots/README.md) from bdb1572. No upload. Review the [line-by-line corrections](REVIEW-NOTES-DELTA.md) before submission.

## Ten pictures to see first

1. [Home (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/01-home.png)
2. [Essay opening (iPad)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storepad/08-contents.png)
3. [Golden Gate diagram (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/03-diagram-2.png)
4. [The Mirror Search (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/04-filed.png)
5. [Still Point collection (iPad)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storepad/05-collection.png)
6. [Picture viewer (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/06-picture.png)
7. [Search results (iPad)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storepad/07-search.png)
8. [Contents (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/08-contents.png)
9. [Settings (iPhone)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storephone/09-settings.png)
10. [Duo unfolded (Duo)](https://github.com/pundirp/artificialminds-app/blob/astra/shots/Coordination/astra-reports/store-shots/50723501307-1-storeduo/10-unfolded.png)

## 2. Owner findings

[Twenty paired comparisons](TWENTY.md). The book opens with Back and returns to the same shelf position. The appendix disclosure names its sections. Contents counts distinct chapters. The existing Read next links were retained and exercised.

Reader comparisons from job 2

1. [16-book](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/16-book_0_4B4B7DC4-7192-4B90-88B4-FEFBF91B8730.jpg)
2. [16-back](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/16-back_0_FD7F9297-E4C1-499F-B111-9AEDA28D056E.jpg)
3. [18-appendix](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/18-appendix_0_412FEDDA-4F1A-4361-90C9-B92427C0AD7F.jpg)
4. [18-open](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/18-open_0_39AA8787-DB73-4400-B906-6D20C6E4E235.jpg)
5. [19-end](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/19-end_0_5416B214-67A0-4A24-A9B1-E5601343881E.jpg)
6. [02-about](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/02-about_0_D57E043E-9B76-43AD-BD2E-FEF05929903F.jpg)
7. [13-intro](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/13-intro_0_A0B5A7CA-64BB-45B9-96DC-BC5A7006B426.jpg)
8. [10-search](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/10-search_0_3D05E3CD-2599-4705-B1CB-7DD9480E1E58.jpg)
9. [14-field](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/14-field_0_D2A5EA48-0E69-40CB-A2A8-73D23F6CA7C6.jpg)
10. [20-latest](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50712476924-1-after/20-latest_0_EE4AE73A-74F8-46BD-A85E-728E52716E6C.jpg)

# Candidate verification for Claude

[astra/candidate](https://github.com/pundirp/artificialminds-app/tree/astra/candidate) at [5a52c5744330e49cc9d482c3cb87dce2b4f8c9e7](https://github.com/pundirp/artificialminds-app/commit/5a52c5744330e49cc9d482c3cb87dce2b4f8c9e7). **First complete regression finished.** [Full Mac run](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611).

## 1. Viewer keyboard

The active window still received no arrow from XCTest in [50688502197](https://github.com/pundirp/artificialminds-app/actions/runs/50688502197). Both tests failed twice. A simulator-only virtual keyboard in the UI test target sends the three keys through the system in the isolated am-ci Duo. It cannot run on a device or in the shipping app. The assertions require a different picture, a return to the original and dismissal with Escape. No dismissal skip on Duo. [50688788903](https://github.com/pundirp/artificialminds-app/actions/runs/50688788903) passed both with zero retries or skips. Physical hardware is unverified.

[Previous ten pictures](CANDIDATE-REVIEW.md#ten-pictures-to-look-at-first). The next evidence set will replace this selection.

Mac Xcode 27.3, iOS 27.3. Each link opens a job in run 50689046611. Counts are passed / failed / skipped.

Suite | Result
---|---
[Core, privacy, bundle and unsigned Release](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745196) | 457 / 0 / 0. Both scripts passed. Unsigned build succeeded without the test switch.
[SE A](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745226) | 48 / 0 / 4. Canon Back passed on retry. The first attempt moved the card by 59 points.
[SE B](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745357) | 516 / 0 / 38 including core
[Duo A](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745321) | 49 / 0 / 3
[Duo B](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745225) | 61 / 0 / 36. Both viewer tests passed without retry. Mirror Escape after filing skipped.
[iPad A](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411744957) | 46 / 0 / 9
[iPad B and mini](https://github.com/pundirp/artificialminds-app/actions/runs/50689046611/job/156411745264) | 38 / 0 / 28 and 3 / 0 / 0 respectively

This run covers 5a52c57 only. Repeat the entire matrix after candidate changes.

## 3. Website generator

[Script, tests and instructions](site-patches/app-json-generator/) at 6413954 plus README. Nine Python tests passed, including all three exact byte counts and hashes in SITE-SIDE.md, missing page, stale hash and loss of over half the live pieces. The rebuilt snapshot passed check-pages and am-index-check (17 pieces, 99 pictures, 1196 files). Use a separate last-good baseline for every publish. Review the date changes across 17 records before connecting the script. No website or publish script edits.

[Mac proof on 25077a0](https://github.com/pundirp/artificialminds-app/actions/runs/50713933373/job/156490545783) passed once, no retry. Local A and B were both generated and Swift checked (1196 and 1199 hashes). FollowTheSiteUITests exercised replacement, a new essay, About on reopen and retention after bad responses.

## 4. Accessibility

[Review and draft answers](ACCESSIBILITY-CANDIDATE.md) with baseline and final pictures indexed. Captures and trees passed once per device on both revisions. The new controls have larger targets, named chapter buttons, stronger contrast and reduced tab motion. iPad system tabs and sidebar still report 36 to 41 points. Essay content precedes Back in the final tree. Verify actual hit regions and assistive technology on hardware before making claims.

<!-- Previous round -->
# Artificial Minds candidate · 20 December

**HOLD** for [a2b387d](https://github.com/pundirp/artificialminds-app/commit/a2b387dff1458bd76d48b7c45e1db43dbc3f98cb) on `astra/candidate`. 2732102 and a2b387d change only the newspaper CSS following three test-only commits. See the [completed candidate review, ten pictures and five-minute checklist](CANDIDATE-REVIEW.md) and [verification summary](FINAL-VERIFICATION.md). They supersede the earlier results below. No release, submission or main change. Keep diagnostic branches separate.

## What is in the candidate

- 8d05bc2 merges feature/follow-the-site into the reader. The debug switches in TestSwitch.swift keep the late-address path and the site fixture port and watched file. All three are inert in Release. ReaderView, AppModel and PictureViewer include both lines of development.
- 540253f bundles site b485845. About, Privacy and Where the Light Begins changed. Still Point was added and its introduction appears above Today. The 198 index words and required-reason privacy manifests passed. The bundle word check excludes gallery metadata in stillpoint/data.js.
- 5020f15 qualifies AMCore.Picture in DeepHomeListsTests, DeepIndexDataTests, DeepListsPlaceTests, DeepOfflinePolicyTests, EdgeCaseTests and WidgetFitTests for the Mac SDK.
- d4d3552 isolates the local test site by UUID across launches. FollowTheSiteUITests.testTheAppFollowsTheSite opens Menu before Settings.
- 09ae5bd moves experiment Share clear of the Duo side rail and adds arrow shortcuts in the viewer. Build9FixTests.testViewerTitleCentredAndButtonsFixed measures against the picture centre on the folded Duo.
- 9c5d360 updates ShellTests.testA01CardAfterCardAfterAScroll on iPad. The open title became a button. Check the Read control's title and hit target. The old static-text check failed twice.
- 4480d9a starts Build9FixTests.testHomeBeforeFirstScroll with a fresh folder. The previous run finished Folding before the test started. A finished essay is excluded from Continue Reading. 378f7c8 checks the open Read title in the compact layout of ShellTests.testA01CardAfterCardAfterAScroll too.
- [Seven site patches, proofs and application instructions](site-patches/SITE-CHANGES.md). The target pages are unchanged through site 3a3cee6. Patches remain separate.

## Mac results so far

Counts are passed, failed, skipped. Each line describes its own revision. Targeted checks do not replace a complete run.

Run | Device | Evidence
---|---|---
[50639390089](https://github.com/pundirp/artificialminds-app/actions/runs/50639390089) | SE | A 48, 0, 4 including one retry on Canon Back. B 514, 2, 38. Site following and rapid taps failed.
[50648404348](https://github.com/pundirp/artificialminds-app/actions/runs/50648404348) | SE | Both failing cases passed after isolating the site and fixing the Settings path.
[50639820888](https://github.com/pundirp/artificialminds-app/actions/runs/50639820888) | Mac and unsigned Release | 457 AMCore tests, no errors or failures. Release built, no test switch in binary.
50639390089 | Duo | A 49, 0, 3. B 55, 6, 36.
[50657863286](https://github.com/pundirp/artificialminds-app/actions/runs/50657863286) | Duo | 5, 2, 1. Alignment, both experiment shares, Mirror typing, site updates and rapid taps passed. The three viewer frames all show Refrigerator Blue, picture 21. testEscapeAfterArrows and testViewerHardwareKeysWithoutEditing failed twice. Escape after filing skipped.
50639390089 | iPad | A 46, 0, 9. B 36, 2, 28. Mini 3, 0, 0. The Settings and open title failures passed in targeted reruns.
50657863286 | SE, iPad and Release | SE 4, 0, 2. iPad 5, 0, 2. Both skip Escape after arrows and after filing. Unsigned Release succeeded, no test switch.
50663100977 | iPad | Open title passed on 9c5d360.
50668590020 | Three devices | Unread essay passed on all three. Open title passed on tablet and failed on both compact layouts.
50676537343 | Three devices | SE, iPad and Duo each passed both checks on 378f7c8 with no skips.

## Reader observations

I inspected contact sheets of all 1,162 captures from the following seven runs, with selected frames enlarged. The walks sample the screen after each gesture. They can skip text between stops.

- 50662808870, iPad, 288 frames. All eleven essays reached Read next. Folding resumed in section one after the text-size walk, so the next run repeated the opening through the end. Four of five focused tests passed. The fifth was the completed-essay issue above.
- 50666273348, iPad, 74 frames. About and Gallery expanded correctly. Mirror accepted text, Human revealed the answer, Grammar removed the subject, the room flickered and paused, and the chart gave both explanations. Folding reached the end.
- 50666320719, iPad, 61 frames. All ten Human or Machine answers registered and the score appeared. A second attempt at the AI handle scrolled the page. All five focused tests passed.
- 50668541485, Duo, 519 frames. All eleven essays reached the end on the cover. Home reopened offline with LoRA in Continue Reading. Restore was enabled only on relaunch in the first iPad follow-up. Check exact passage restoration separately. The app stayed light in dark system appearance. Mirror and Stitched Movie responded. Reveal showed zero choices, Grammar did not lift a subject, and the chart marker moved but the line needs confirmation.

- 50676832544, Duo, 172 frames. After the cover checks the window measured 669 × 951 points, Home used two columns and the extreme text sizes produced different layouts. All eleven essays opened. The scroll commands stayed at the opening on the inner display. The five experiment pages opened but taps did not reliably register. Offline relaunch showed Home.
- 50677134042, Duo cover, 33 frames on 2732102. Frame 9 still has a blank archive image after removing isolation and multiply. Frames 10 and 11 show the actual article in the enlarged view. The chart markers moved. The quiz still reported zero responses and the lightning subject stayed in place.

- 50677214263, iPad, 15 frames on 2732102. The preview was blank but the enlarged article opened. Both light chart controls responded.

## Earlier pictures before the clipping fix

1. [50662808870 · 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50662808870-1/0006.jpg) Folding clears the robot at maximum text.
2. [50666273348 · 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50666273348-1/0004.jpg) Still Point expanded above Today.
3. [50666273348 · 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50666273348-1/0008.jpg) Refreshed About with the octopus.
4. [50666320719 · 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50666320719-1/0023.jpg) Ten responses selected before Reveal.
5. [50666273348 · 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50666273348-1/0039.jpg) Both rails placed and both explanations changed.
6. [50662808870 · 130](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50662808870-1/0130.jpg) The archive frame is blank on iPad.
7. [50668541485 · 220](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50668541485-1/0220.jpg) The same archive frame on the Duo cover.
8. [50668541485 · 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50668541485-1/0006.jpg) The full title wraps but the masthead truncates on the Duo at maximum text.
9. [50668541485 · 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50668541485-1/0032.jpg) Mirror Search shows the two reports.
10. [50668541485 · 517](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50668541485-1/0517.jpg) LoRA ends with two suggestions, Copy link and Share.

## Open work

- 50661140995 confirmed first responder focus on the Duo but no arrow event in the trace. 50665618343 could power the larger panel, then the test runner failed to launch. The later walk 50678141074 reached all eleven footers on the inner display. Check both arrows and Escape with hardware.
- The 1958 newspaper is a valid 298,250 byte WebP embedded in the page. At both scroll stops the paper and caption were visible but the inset was blank. The iPad diagnostic 50676864105 captured the same blank rectangle at rest before and after switching off multiply. Removing multiply and isolation alone did not fix the inline preview on the Duo cover. In 50678481181 WebKit reported a loaded 2,396 px wide scan with opaque, visible styling. The scan appeared at stage one after disabling transform and will-change on #fig-clipping. a2b387d applies just this additional override. The scan now appears on all three screens in the [final checks](REVIEW-50679047314.md).

## Five minutes on a phone

1. Open Home offline. Switch cards twice and tap the red title. Look for the whole illustration.
2. Scroll into the essay, turn sideways, then turn back. Find the same paragraph. Return and reopen.
3. In Mirror Search, type a line and file it. Open Share, check the correct title and dismiss without sending.
4. Read the Still Point introduction above Today. Open a picture, use both arrows and close. If a keyboard is attached, repeat with arrows and Escape.
5. Switch to the largest text size. Check Folding and the Menu, Settings, About path. Restore the original size.

## Earlier reader evidence



<!-- history -->**HOLD · 20 December 2026**  
Review [astra/reader at 28d1c59](https://github.com/pundirp/artificialminds-app/commit/28d1c59bf3069f3e27fd8b834ee024ac0f726ff9). This includes Claud’s four original fixes. Do not cherry-pick them twice. Keep `astra/visual-walk`, `astra/reports` and `astra/shots` out of the app. Main and release workflows were untouched.

[Visual walkthrough and twenty findings](WALK-REPORT.md) · [Problems with photographs](by-hand-findings.md)

## Findings since the earlier handoff

- **Large text.** Five checks passed in 50591441511 even though the robot covered both title lines. The app now caps the picture column and allows wrapping. [73d7ca1](https://github.com/pundirp/artificialminds-app/commit/73d7ca1ec81a6ffbd273ec853e48e04b968a7a81) passed the same five checks on the 13-inch M5 iPad in [50632128231](https://github.com/pundirp/artificialminds-app/actions/runs/50632128231). The full heading is visible in the reopened view, step 34.
- **Rotation.** The reader was aligning the first text block even at the very top. 9f2f8f6 keeps zero scroll offset at the top and otherwise uses the existing block and fraction. In [50632635537](https://github.com/pundirp/artificialminds-app/actions/runs/50632635537) compare steps 4, 6 and 8 for Folding, 26 to 30 for LoRA, then 32, 34 and 36 for the same passage mid-page.
- **About and Still Point.** About sits in a centered column after 84d524d. Its earlier copy and the short gallery introduction remain. Use the approved next bundle. No new reader-facing words in this round.
- **Evidence.** The Mac ran Xcode 27.3 and iOS 27.3 offline. Simulator gestures were scripted and screenshots inspected visually. The earlier download obstacle is resolved by the indexed JPEGs on astra/shots. The earlier queue was reconciled in 50584417219. Run 50631811503 ended early after a rotation command timeout.
- **Gate.** Run the complete suite before release, including hardware Escape on a real keyboard. The 438 earlier core tests are historical. No physical-key confirmation. The app is intentionally light. An external share was never sent. A picture of a closed disclosure is not proof of destination behavior.

## Verification at 28d1c59

[Phone 50635531415](https://github.com/pundirp/artificialminds-app/actions/runs/50635531415) passed all five focused tests on the same revision. [Folding](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0007.jpg) and [LoRA](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0013.jpg) return with their drawings visible. The [definition before rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0015.jpg) stays in view [after rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0019.jpg). Reopening from Home shows the correct title but begins below the illustration in [step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0026.jpg). Check that separately from rotation.

[Tablet 50634906789](https://github.com/pundirp/artificialminds-app/actions/runs/50634906789) passed all five checks. The first Contents swipe took 25.84 seconds in XCTest, compared with 323.02 and 323.52 on the preceding two runs. This revision skips redundant scroll requests at zero. Visual check: full illustration and title on returning to portrait. Verify timing again during the full gate.

## Earlier verification at 9f2f8f6

[Phone 50632766942](https://github.com/pundirp/artificialminds-app/actions/runs/50632766942) and [tablet 50632635537](https://github.com/pundirp/artificialminds-app/actions/runs/50632635537) each passed five focused tests with no skips. They cover the fixed Back bar, first Contents swipe, Continue Reading before a scroll, Mirror Search typing and viewer arrow keys. Tablet Contents took 323 seconds during repeated waits for idle. No claim of a clean full regression run.

Phone steps 3 to 7 and 9 to 13 preserve illustrated openings through rotation. Steps 15 to 19 keep the adapter definition visible after scrolling. Step 26 reopens Folding at its heading, below the artwork. Correct essay, but check whether a reader who did not scroll should see the drawing on reopening.

On the final tablet walk [50633784581](https://github.com/pundirp/artificialminds-app/actions/runs/50633784581), the two rails changed separate explanations in Where the light begins. The first Human answer registered and Reveal showed a score. The article footer opened all five Share choices. No destination was selected. Earlier missed taps were not sufficient evidence of a defect.

Testing only: `astra/visual-walk` at f086c3b. The test branch `astra/rotation-check` points to the same commit as the reader. Do not merge it separately. Evidence: `astra/shots` folders named by run and attempt. Use the linked pictures in WALK-REPORT.md, as the evidence branch also receives unrelated runs. Gaps remain in the complete iPad essay walk, precise phone chart gesture, physical Escape and full regression. No change to the approved copy or release state.

## Earlier work, retained for traceability

The old branch recommendations and queue, visual access and testing status below refer to earlier builds. Use the current summary above.

## Chronological notes

Earlier statuses below are historical. The summary above supersedes them.

# Build 9 handoff

Read all six files at coord/briefs 7f9b67a. Main is dd24f65. Preserve the existing app and its tests. The owner subsequently approved the persistent bar and the second design review. These supersede the earlier proposal-only direction for those designs.

Baseline 50339846122, iOS 27.3 on the Mac. Claud recorded the disappearing software keyboard on SE, 17 Pro and 13-inch M5 iPad, plus the old card heading and grid credits. The second run was cancelled. No candidate pass yet.

Run 50340154276 stopped because argparse interpreted the dash-prefixed launch argument as another option. Use the equals form for --args. No simulator evidence from this run.

astra/first-four 9c2fef0 inherits Claud's 28d2abf and adds keyboard regression coverage. astra/checks run 50563773267 core passed on Linux. Phone and tablet queued. astra/sim-remote 50563888469 had an incorrect staging path on inspection, superseded by 50564156366 with the corrected staging path. Both queued. No manual pass.

astra/faults-2 4841c75 builds on first-four. Latest fits the illustration, Settings bounds the stored value, Contents prefers scrolling, Continue Reading tracks the last opened page and the bar stays fixed. Review as an incremental diff. Tests pending.

## Reader review
astra/reader 56a3ee2 includes faults-2 and first-four. Test-only astra/reader-checks 4bc00a5, run 50564758232 on hosted Xcode. astra/walk 535165d runs the corrected tool on hosted Xcode, run 50564838254. The self-hosted queue exceeded ten minutes. No results inferred from queued or in-progress jobs.

Passed locally on the Mac with the simulator service inaccessible: check-privacy, sync-index-words --check-bundle (195 entries, Still Point excluded by the tool), JavaScriptCore syntax, a legacy PlaceBook round trip and open/save/restore checks on all eleven essays, and Build9FixTests type checking. Temp copies with the classic SwiftUI state wrapper and an Observable conformance type-checked. Macro expansion is blocked locally. This does not establish that the app builds.

Reference: design-v2/README.md and the owner's Artificial-Minds-Reader.html. The review branch uses the approved labels in that walkthrough. No new article prose. The short existing gallery description stands in for the missing introduction. About still uses the bundled copy. Keep both open. Further reading pairs are editorial proposals selected from the existing titles. All external share actions except Copy link are disabled in offline tests.

Hosted 50564758232 Linux passed, both iPhone 17 Pro and iPad Pro 13-inch M5 builds stopped at ReaderView.swift:320 on iOS 27.2 with a Swift compiler diagnostic failure. No runtime result. Split the view and moved the bar outside the tablet column on astra/reader 9760024. Retest 50565016033 on astra/reader-checks a0e0ed0.

Run 50565016033 core passed again and both hosted simulators built. The same compiler failure affected the old walk 50564838254, replaced by 50565095272 (astra/walk 0487ea8) and iPad 50565293575 (astra/walk-tablet fd76d51). UI source type-check passed locally. Updated legacy Settings routes in f0be094. Latest reader 5d4e072, navigation checks 50565498190 (astra/navigation-checks eb35f4f), comparison 50565562899 (astra/before 37b15e8). The first reader run logged 438 XCTest cases.

## Findings and verification matrix

The original baseline is dd24f65, run 50339846122 on the owner's Mac with iOS 27.3. Its coverage is limited to the first four. For the second group, use astra/before with the unchanged main app and only the new tests. The hosted candidates are iPhone 17 Pro and iPad Pro 13-inch M5, iOS 27.2 where confirmed by logs. Unless a result below explicitly says passed, these are changes awaiting proof.

| No. | Cause and candidate | Evidence required |
| --- | --- | --- |
| 1 | Tiny reversals and taps toggled chrome. 4841c75 stops toggling. 9760024 pins the header outside the column. | testBackStaysFixedThroughReversals, inspect margins and rotation |
| 2 | About is an older bundled page. No content refresh in scope. | Compare with the next approved site bundle |
| 3 | Only native sharing existed. 56a3ee2 adds Copy link and five destinations. | Verify disclosure, copy and native popover. No external sends during tests |
| 4 | 2.0 stored vs 1.35 displayed. 4841c75 clamps, 5d4e072 shows named choices with preview. | testSizeLimitAfterOldOvershoot, testLargerKeepsBars |
| 5 | Storage mixed with Settings links. 5d4e072 groups and labels Safari. | Menu, Settings, About, Back |
| 6 | Only scroll saves counted. 4841c75 tracks opened addresses separately. | PlaceTests and testHomeBeforeFirstScroll. Retain 97% rule now. Propose keeping the last title with a restart action after completion |
| 7 | Old label. 28d2abf uses Companion article. | testHomeCompanionArticle |
| 8 | Sheet expanded first. 4841c75 prioritizes scrolling. 5d4e072 marks current section. | testContentsFirstDrag, testContentsJumpFarDown |
| 9 | Oversized Read pill. 56a3ee2 makes title and drawing open the essay. | Check expanded projects 2 and 6 separately |
| 10 | Blank search. 56a3ee2 lists pieces and chapters before excerpts. | testEmptySearchMapAndGalleryIntroduction |
| 11 | Grid showed credits. 28d2abf keeps them in detail. | testGalleryShowsNoModelNames and pictures |
| 12 | Variable controls displaced title. 28d2abf reserves control positions. | testViewerTitleCentredAndButtonsFixed |
| 13 | Full gallery introduction absent from bundle. 5d4e072 uses a disclosure with the existing description. Partial. | Obtain approved text and assets at next bundle refresh |
| 14 | KeyCatcher reclaimed WebKit input. 28d2abf checks editable focus. 9c2fef0 extends coverage. | testMirrorSearchOneLineTakesTyping and testViewerHardwareKeysWithoutEditing |
| 15 | Old root masthead too large. 56a3ee2 uses 20 pt type and icons, 44 pt targets. | Verify narrow window, accessibility and iPad |
| 16 | Canon used a floating modal. 56a3ee2 styles it full-screen with compact art and handles Back using its existing dismissal. Partial, still web-backed. | testCanonCardKeepsBack |
| 17 | Contents eligibility differed by page. 56a3ee2 requires essay with at least three chapters. | All eleven bundled essays, exclude utilities and experiments |
| 18 | Always open appendices. 56a3ee2 folds recognized sections and reveals targets. | Check citation, search, chapter jump and old saved places across page structures |
| 19 | Missing related links. 56a3ee2 adds pairs keyed by canonical path. | testMenuChaptersAndRelatedReading. Check selections against site source before release |
| 20 | Latest used aspect fill. 4841c75 fits whole image. | testLatestArtworkForVisualComparison on both orientations |

No owner changes to the site, release or upload workflows. No PR. No changes requested to email settings. GitHub's connected account records the commits with an [Astra] subject. Only the reader branch is the combined candidate. Do not merge test workflows, the report, or baseline branches into the app.

## Hosted results
50565498190 on both hosted devices: 3 of 4 passed per device. Empty map, search, no result and gallery disclosure passed, as did size recovery and Back to Settings. The companion link check failed after Copy link became hittable. Explicit related link labels and a tap plus selected-destination assertion in 4503d1e. Retest 50566927244 on fa458e1. No visual result inferred. JavaScriptCore with a DOM test double verified two links, one footer, disclosure, opening a citation, six destinations and rejection of scripted clicks.

50565293575 hosted iPad succeeded, ten distinct shots, zero network page loads. See by-hand-findings.md for the missing Close probe. GitHub supplied the navigation artifact reference, but the approved workspace transfer failed at DNS. No manual screenshot review.

50565016033 completed on iOS 27.2, 9/13 phone and 8/13 tablet cases passed. Both passed the fixed bar, grid interaction, Companion article, Latest screenshot capture, size ceiling, viewer position, Contents jump and bar after resizing. Continue passed only on phone. Both typed Test with software keys, kept the keyboard up and dismissed it on File it. Viewer arrows changed and restored the title. Both composite tests failed on Escape. Neither Contents first drag nor Canon targeting passed. No credit for a partial case in the counts.

Reader b2b2298 includes Continue outside the missing heading column and in the split detail, explicit VoiceOver label, SwiftUI Escape handling in addition to UIKit and more precise checks. Recheck 50567677005, test-only astra/recheck 7527200. The new Contents probe targets the native row by ID, uses 110 points instead of 62 and turns the iPad to landscape to ensure overflow. Canon now uses the existing controlled scroll helper and checks that book details appear. Check the original short gesture too before acceptance.

50565095272 hosted iPhone 17 Pro, iOS 27.2 completed. Script and simulator self-test passed. 11 screenshots, 10 distinct, zero network page loads. This covers a scripted path and does not clear visual acceptance.

50566927244 passed both devices (iOS 27.2) for reader 4503d1e. Confirmed why 50565498190 failed. The prior locator chose the last match from two links with the same label, at y -24205 on phone and -18616 on tablet. The displayed links were at y 546 and 982. Tapping the visible title selected tile 2b. Back restored the article ending on both.

50567677005 finished. See by-hand-findings.md. Canon passed both. Continue passed only on phone. Gesture check was unreliable and Escape delivery unconfirmed. Latest candidate 4116ea0 expands the tappable region of Continue and uses a single large sheet for Contents to eliminate expansion competition. Test the list's own swipe and require the sheet stays visible. Rotate after loading for tablet. 50569601009 (astra/recheck 1553b55) runs these and separates typing and arrow tests from Escape probes. Following the pre-existing B-07 limitation, an undelivered simulator Escape with no logged Escape event is an explicit skip and remains outstanding. A received event that fails still fails. Physical devices keep strict checks.

50569601009 iPad Pro 13-inch M5 iOS 27.2, latest reader: 4 passed, 2 skipped, 0 failures. First swipe moved the chapter from y 222.5 to 76.5 while the heading stayed at 107.5. Continue reopened, Mirror Search typed and filed, arrows changed and restored the picture. Escape probes skipped because the simulator recorded no Escape. Phone baseline job 156025620578 on 50565562899 was cancelled without a usable result. Checked that the reader and recheck git trees differ only under .github. The hosted job separately forces offline mode in the disposable build directory.

50569601009 iPhone 17 Pro iOS 27.2, 4 passed and 2 skipped with no failures. Contents chapter y 181.33 to -93.33, heading y 89.5 unchanged. Continue opened the right title, Mirror Search and viewer arrows passed. Same two Escape skips. Exact latest state on astra/reader also passed local privacy, 195-word sync, 11-essay recency and JavaScriptCore checks. Full suite and visual acceptance pending.
