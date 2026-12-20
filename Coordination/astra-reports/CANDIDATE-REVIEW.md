# Artificial Minds for Claude | 20 December 2026

**Hold for keyboard verification.** [astra/candidate](https://github.com/pundirp/artificialminds-app/tree/astra/candidate) at [a2b387dff1458bd76d48b7c45e1db43dbc3f98cb](https://github.com/pundirp/artificialminds-app/commit/a2b387dff1458bd76d48b7c45e1db43dbc3f98cb). Keep the disposable walk and test branches out of the merge. No release or site deployment.

## Integration and bundle

The two parents of 8d05bc2 are reader 28d1c59 and feature/follow-the-site d6dd955. Two conflict regions in App/Support/TestSwitch.swift needed manual work. Debug keeps the pause and late address plus Claude's local site port and watched file. Release keeps the inert defaults. ReaderView, AppModel and PictureViewer merged automatically. I checked that file watching, synchronization and the picture hash survived alongside the reader changes. Neither source branch was updated.

The [refresh on the Mac](https://github.com/pundirp/artificialminds-app/actions/runs/50638391179) used the public site at b48584598d79593a4a684ac5905bf4ccfe0bc133. Commit 540253f updates tools/bundle-pages.py to include Still Point and accept a native WKWebView request list, using the same viewport and type sweep in place of Playwright. The sweep found 394 requests. The resulting 19 pages and their assets total 540 files, about 33.3 MB. The bundle was checked against the source bytes and hashes.

Page | Change
---|---
about/about.html | Updated guide introduction, octopus and About Me
privacy/privacy.html | Current policy
can-artificial-minds-feel/c08-where-light-begins.html | Current line and marker interactions
stillpoint/stillpoint.html | New offline copy. The existing About Still Point disclosure above Today uses the published text, epigraph and credit from Starter/stillpoint-intro.json

These are all changed HTML pages. Search data was refreshed. The word sync checked 310 fields and 99 pictures. The bundle check passed for 198 entries, excluding separate gallery metadata. The privacy and page hook checks passed. Later site comparison showed only stats/data.json changed. The seven proposed website changes are separate from the shipped source copy.

## What changed after the first run

- 5020f15 resolves a Picture name collision by importing AMCore.Picture explicitly in DeepHomeListsTests, DeepIndexDataTests, DeepListsPlaceTests, DeepOfflinePolicyTests, EdgeCaseTests and WidgetFitTests. No assertion changed.
- d4d3552 updates FollowTheSiteUITests.testTheAppFollowsTheSite to open Menu before Settings. Give that test its own Debug folder across launches. The fixture removed article 4 and contaminated the next rapid-taps test. Its assertions remain intact.
- 09ae5bd moves Share inside the Duo safe area, adds viewer arrow shortcuts and records key delivery. Build9FixTests.testViewerTitleCentredAndButtonsFixed checks the centre of the displayed picture. A folded Duo reserves a strip on the right.
- 9c5d360 and 378f7c8 update ShellTests.testA01CardAfterCardAfterAScroll in split and compact layouts. The open title is a Read control. Testing static text missed it. The title match remains specific and the compact test still checks the other cards.
- 4480d9a gives Build9FixTests.testHomeBeforeFirstScroll an unread copy. When the walk had finished Folding, Home correctly offered LoRA. The test still checks the original behavior.

## Regression on the owner's Mac

I used the 6362b7a pattern with separate jobs under an hour. The test harness points Debug site requests to local fixtures, including the changing site test. External navigation was disabled. Release built unsigned. The table uses test counts and retries, including failures on jobs whose status could hide them. Counts read **passed / failed / skipped**. The full sweep and fixes span multiple revisions. Do not add the rows to get a unique count.

Run | Scope | Result
---|---|---
[50639390089](https://github.com/pundirp/artificialminds-app/actions/runs/50639390089) | 540253f, Core and Release | Core compilation stopped at Picture. The unsigned build succeeded.
50639390089 | SE | A 48 / 0 / 4. Canon Back passed on retry. B 514 / 2 / 38 including core. Site following and rapid taps failed. Icon check passed.
50639390089 | Duo | A 49 / 0 / 3. B 55 / 6 / 36. Failures were site following, rapid taps, experiment Share, viewer alignment and the two viewer key cases.
50639390089 | iPad | A 46 / 0 / 9. B 36 / 2 / 28. Site following and the open title failed. Mini 3 / 0 / 0.
[50639820888](https://github.com/pundirp/artificialminds-app/actions/runs/50639820888) | 5020f15 | 457 AMCore tests with no failures or errors. Unsigned Release built.
[50648404348](https://github.com/pundirp/artificialminds-app/actions/runs/50648404348) | SE after fixture isolation | Both failed tests passed on one install.
[50657863286](https://github.com/pundirp/artificialminds-app/actions/runs/50657863286) | 09ae5bd | SE 4 / 0 / 2. iPad 5 / 0 / 2. Duo 5 / 2 / 1. Both Share sheets, alignment, Mirror input, site following and rapid taps passed on Duo. Release built without the test switch.
[50661140995](https://github.com/pundirp/artificialminds-app/actions/runs/50661140995) | Duo key probe | Active and focused, KeyView was first responder, no arrow recorded. Image 21 stayed put. Failure reproduced.
[50663100977](https://github.com/pundirp/artificialminds-app/actions/runs/50663100977) | iPad open title | 1 / 0 / 0.
[50665618343](https://github.com/pundirp/artificialminds-app/actions/runs/50665618343) | Display diagnostic | Switching screen power prevented launch. No result on the inner screen from this run.
[50668590020](https://github.com/pundirp/artificialminds-app/actions/runs/50668590020) | 4480d9a | Fresh essay passed on all three. iPad title passed. Both compact title checks failed twice.

[50676537343](https://github.com/pundirp/artificialminds-app/actions/runs/50676537343) | 378f7c8 | SE, Duo and iPad each 2 / 0 / 0. The open title and unread essay checks passed without retries.
[50677223902](https://github.com/pundirp/artificialminds-app/actions/runs/50677223902) | 2732102 | AMCore 457 / 0 / 0. Privacy and bundle checks passed. Unsigned Release built without the test switch. All seven patches applied individually and together to site 3a3cee6.
[50678923831](https://github.com/pundirp/artificialminds-app/actions/runs/50678923831) | a2b387d | Clipping capture tests, Duo 1 / 0 / 0 and iPad 1 / 0 / 0. Privacy and bundle checks succeeded. AMCore reached 457/457 and exited successfully. Unsigned Release built in 29 seconds. The test switch was absent.

## Reading through the candidate

I inspected each frame on numbered contact sheets and enlarged selected details. These are gesture-driven offline simulator sessions. Stops sample the scroll and can skip some prose. Each link below has the individual images, actions and observations. The eleven essays include both Finch and Attention. Still Point has its own Gallery introduction.

- [iPad, 423 frames](REVIEW-50662808870.md). 50662808870 reached all eleven Read next sections. Four of five focused tests passed. The completed-essay fixture is fixed above. 50666273348 repeated Folding from its opening, showed the new About and expanded Still Point, and exercised the five experiments. 50666320719 passed all five checks and recorded ten choices and a score. The marker took a second attempt in one walk.
- [Duo cover, 519 frames](REVIEW-50668541485.md). 50668541485 reached all eleven endings. Mirror and Movie responded. On the largest setting the back label truncates. Home offered LoRA offline. The paper remains white in system dark appearance by design.
- [First inner pass and archive checks, 220 frames](REVIEW-50676832544.md). 50676832544 opened the Duo simulator using a virtual hinge event in the test harness only. The window measured 669 × 951 points. Home expanded to two columns. Both size extremes were visible. The initial swipe commands stalled. On the cover Grammar removed It. 50677134042 and 50677214263 confirmed both chart controls and a blank inline newspaper despite working zoom.
- [Second inner pass, 511 frames](REVIEW-50678141074.md). 50678141074 used direct web view gestures. Feel, Law, Toddler, Likely Story, Talking Machine, Finch, Attention, Canon, Truck, Folding and LoRA reached their footers in frames 65, 107, 144, 184, 229, 254, 295, 331, 396, 467 and 509 respectively. Mirror accepted text and showed both reports. Grammar removed the subject. Movie paused. Reveal followed a missed choice and the chart showed only the line. Frame 192 confirmed the missing inline scan here too.
- [Diagnostic and final rechecks, 100 frames](REVIEW-50679047314.md). In 50678455604 the empty inset filled when the frame transform was removed. 2732102 removed isolation and multiply. a2b387d also removed rotation and will-change. The scan now displays inline on [iPad](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50679071347-1/0006.jpg), [Duo cover](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50679047314-1/0009.jpg) and the open display. Zoom worked on iPad and cover. On those two devices quitting offline and relaunching with restore enabled returned to the same passage with a small vertical shift. Compare frames 13 and 16 on iPad and 22 and 25 on the cover. In 50683235774 the open Duo registered four choices, scored two correct on Reveal and showed both the chart line and marker. This completes the five experiment interactions across the walks on both devices.

The five review files cover 1,773 frames. The earlier misses are retained in their original sequence.

## Still open

- Build9FixTests.testEscapeAfterArrows and testViewerHardwareKeysWithoutEditing failed twice on the Duo cover. The trace recorded no arrow despite first-responder focus. The image stayed on Refrigerator Blue. A physical keyboard is needed to distinguish simulator delivery from viewer behavior. Keep the failures visible. SE and iPad skipped two Escape probes each and Duo skipped Escape after filing.
- The Duo cover shortens the back label at maximum text. The build still warns about actor isolation for isBoldTextEnabled.
- The full sweep predates targeted fixes. A complete green run at the final SHA remains outstanding.

## Ten pictures to look at first

1. [iPad, About Still Point above Today](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50666273348-1/0004.jpg)
2. [iPad, refreshed About and octopus](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50666273348-1/0008.jpg)
3. [iPad, Human or Machine score after ten responses](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50666320719-1/0025.jpg)
4. [iPad, both chart explanations](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50666273348-1/0039.jpg)
5. [Duo cover, largest text and shortened back label](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50668541485-1/0006.jpg)
6. [Duo open, two columns](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50676832544-1/0021.jpg)
7. [Duo open, four choices registered](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50683235774-1/0010.jpg)
8. [Duo open, both chart controls](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50683235774-1/0022.jpg)
9. [Duo open, newspaper before fix](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50678141074-1/0192.jpg)
10. [Duo open, same newspaper after fix](https://github.com/pundirp/artificialminds-app/blob/astra/shots/50683235774-1/0032.jpg)

## Site proposals

[Seven patches, review notes and ten before/after pairs](site-patches/SITE-CHANGES.md) cover chapter IDs, narrow book shelves, network links, choice buttons, clipping controls, book dialog and pinned network cards. The mapping was inferred from NOTES.md and app workarounds because the owner findings did not enumerate a unique seven. The patches are for review only. Keep existing fallbacks for older bundles. The [public site head](https://github.com/pundirp/artificialminds/commit/3a3cee61f3b16c86604e4a91d391ee0ea5a92e88) differs from the refresh by statistics alone.

## Run exception

Pushing my Mac test workflow to astra/recheck also triggered an existing [extra workflow](https://github.com/pundirp/artificialminds-app/actions/runs/50668590024) on xcode-27. It uploaded two GitHub Actions test artifacts, b9-phone and b9-tablet, with screenshots and notes. This was outside the requested Mac and shots-only process. I could not cancel it or remove the artifacts through the connector. Its results are excluded. No Apple upload, site push or change to main or feature/follow-the-site.

## Five minutes on a phone

1. **0:00 to 1:00** Go offline. Open two Home cards in turn. Tap the red title and scroll to a memorable sentence.
2. **1:00 to 2:00** Quit and reopen offline. Check the passage or tap Continue Reading. Rotate and check your place again.
3. **2:00 to 3:00** In A Talking Machine of Your Own, find the 1958 newspaper in chapter one. Check that the headline is visible before tapping it. Open it, zoom and close.
4. **3:00 to 4:00** File a line in Mirror Search. Try a choice in Human or Machine and check the counter before Reveal.
5. **4:00 to 5:00** Expand About Still Point above Today. Open a picture and try both arrows. With a keyboard connected repeat with arrow keys and Escape. Restore connectivity and text size.
