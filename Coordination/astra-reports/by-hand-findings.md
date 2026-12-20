# Simulator review

## Visual findings on the Mac

The images below are actual offline simulator frames on iOS 27.3. Interactions were scripted and the images reviewed visually. See [the walk](WALK-REPORT.md) for individual steps and [the handoff](NIGHT-REPORT.md) for scope.

Screen | Steps | Actual | Expected | Priority | Evidence
---|---|---|---|---|---
Folding, iPad | Set the largest system text size and reopen from Home | The drawing covered the ends of both title lines. The fixed version fits in three lines. | Read every word and keep the drawing intact | High, fixed in 73d7ca1 | [Before](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0055.jpg) · [After](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0034.jpg)
Illustrated openings, iPad | Turn the tablet and return before scrolling | Restoring the first text block cropped the drawing. The new version returns to the top. | Keep the first screen at the top | High, fixed in 9f2f8f6 | [Before](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0010.jpg) · [After](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0008.jpg)
LoRA, iPad | Scroll to the adapter definition, turn twice | The same text and bulb illustration return | Keep the reading position away from the top | Regression check passed | [Before](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0032.jpg) · [Landscape](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0034.jpg) · [After](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0036.jpg)
About, iPad | Open from Settings and rotate | Single column is centered. Earlier copy remains | Apply approved copy in the next bundle | Content pending | [Landscape](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0012.jpg)
Home, iPad | Set maximum type and turn sideways | Experiments wraps inside the word in the sidebar | Give the label sufficient width | Medium, open | [Sidebar](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0047.jpg)
Where the light begins, phone | Drag the line and then the AI marker | Chart scrolled. AI still reads not placed | Both rails responded in the iPad retry. Repeat on phone | Phone only | [Tablet result](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0006.jpg) · [After gesture](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0015.jpg)
Share, iPad | Scroll Feel to the bottom | Earlier taps missed. A tap on the disclosure opened all five choices after scrolling | Open options without sending anything | Verified, no sends | [Closed](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0021.jpg) · [Open](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0024.jpg)

## Historical notes before screenshot access

Incomplete. Scripted walkthrough and XCTest results only. No visual sign-off. The local simulator connection failed. GitHub returned an artifact reference but the workspace download helper failed at DNS. No local inspection or public reproduction of the images. Keep the original artifacts.

| Screen | Steps | Actual | Expected | Priority | Evidence |
| --- | --- | --- | --- | --- | --- |
| Can Artificial Minds Feel | Open tile 2, close the menu, scroll to Copy link, locate the companion | XCTest could reach Copy link but did not find a hittable Law link on either device | Open Artificial Minds and the Law and return to the same ending | High, may be an accessibility query issue | 50565498190, iphone-B9-19-ending and ipad-B9-19-ending, artifact IDs 17341940803 and 17341751341 |
| Contents on iPad | Open a page, tap Contents, look for Close | The scripted client did not find Close after tapping. The regular-width sidebar may have closed on that tap | Toggle the column and keep the same page | Check visually before calling this a bug | 50565293575, shot-8-contents.jpg |
| Home, iPad portrait | Open Folding a Protein from Latest and return without scrolling | No Continue button when the left heading column disappears | Continue should show the last essay | High, patched after the run | 50565016033, ipad-B9-06-home |
| Mirror Search | Type test, File it, Escape | Software keyboard and File it passed on both. Escape left experiment visible | Return to Experiments | High, distinguish key delivery from handling | 50565016033, 14-3-after-typing, 14-4-after-file-it and 14-5-escape |
| Viewer | Right or left then reverse and Escape | Arrows changed and restored the title. Escape did not dismiss | Return to Gallery | High | 50565016033, 14-keys-start, 14-keys-next, 14-keys-return |
| Contents | Drag chapter II upwards 62 points | Heading stayed fixed but row movement was not established on either device | First drag should move an overflowing list | High | 50565016033, 08-before and 08-after |
| Canon | Find Exhalation on the first shelf | Original test could not tap the card after repeated fast swipes. No conclusion about modal | Open book, Back restores its rank | High | 50565016033, 27-canon-card-open and 27-canon-after-back |

[Phone test attachments](https://github.com/pundirp/artificialminds-app/actions/runs/50565016033/artifacts/17341593778) and [tablet test attachments](https://github.com/pundirp/artificialminds-app/actions/runs/50565016033/artifacts/17341282923). Names are XCTest attachment stems, not confirmed filenames.

iPad Pro 13-inch M5, iOS 27.2 hosted. [Walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/50565293575/artifacts/17341676728) recorded ten distinct app images, typed toddler, turned to landscape and back, changed system size and returned from the background. No network page loads. The deliberately invalid command and alert probes in the self-test are expected.

Manual coverage still needed: all twenty original findings with the before and after images, every essay and experiment, each Settings row, sharing without sending, smallest and largest text, both appearances and rotations in every screen. Do not treat a screenshot count as a pass.

[Phone walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/50565095272/artifacts/17342256092) on iOS 27.2 recorded 11 shots, 10 distinct. The app returned from Contents, accepted the word toddler using the software keyboard and turned to landscape. The post-Contents shot was not distinct from the earlier screen, as expected on dismissal. No network page loads.

Resolution for the Law link: run 50566927244 passed on both form factors. The locator selected an off-screen duplicate. The test now uses visible geometry, selects by touch, checks tile 2b, then verifies Back. No manual pass inferred.

Update 50567677005, reader b2b2298. Canon book, dismissal and restored shelf position passed on both using controlled scroll. Continue visible on both but tablet tap did not return to reader, phone passed. Phone drag appears to have navigated to the chapter, with the header locator changing from 441 to -8169. iPad rotated before Latest opened and lost the tab locator, no evidence from the gesture on that device. Escape still failed twice per device. Trace recorded arrow codes 79 and 80 but no 41. See ShellTests B-07 for prior simulator delivery limitation. Require a real keyboard before clearance.

[Latest tablet](https://github.com/pundirp/artificialminds-app/actions/runs/50569601009/artifacts/17343546167) passed Continue, typing and File it, arrows, and first swipe in landscape. Both Escape probes skipped. The two synthetic Escape failures remain open for physical keyboard review. The list test now swipes the list itself instead of holding down on a button.

[Latest phone](https://github.com/pundirp/artificialminds-app/actions/runs/50569601009/artifacts/17343805594) passed the same four checks as the tablet, including first swipe in portrait. No Escape event on either path, both explicitly skipped. Download these temporary attachments before expiry for visual inspection. No images have been copied into shots/.

[Build 9 iPad baseline](https://github.com/pundirp/artificialminds-app/actions/runs/50565562899/artifacts/17344037152) reproduced the missing Continue control, size overshoot and unsuccessful first drag probe. The reversal assertion passed on the old build too. Phone comparison cancelled. Historical screenshots remain on Actions only.
