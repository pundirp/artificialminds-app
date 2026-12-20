# Reader walk

**Hold for review.** Current reader [28d1c59](https://github.com/pundirp/artificialminds-app/commit/28d1c59bf3069f3e27fd8b834ee024ac0f726ff9). Title fix [73d7ca1](https://github.com/pundirp/artificialminds-app/commit/73d7ca1ec81a6ffbd273ec853e48e04b968a7a81) on `astra/reader`. No merge, release or submission. All new simulator work used the owner's Mac, iOS 27.3 and the offline build.

## Final check

[Phone 50635531415](https://github.com/pundirp/artificialminds-app/actions/runs/50635531415) passed all five focused tests on the same revision. [Folding](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0007.jpg) and [LoRA](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0013.jpg) return with their drawings visible. The [definition before rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0015.jpg) stays in view [after rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0019.jpg). Reopening from Home shows the correct title but begins below the illustration in [step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0026.jpg). Check that separately from rotation.

The iPad test for the first Contents drag took 25.46 seconds before the rotation fix, then 323.02 and 323.52 seconds on 9f2f8f6. XCTest repeatedly waited for idle after turning the device. 28d1c59 avoids asking WebKit to scroll to zero when it is already there. The next run passed in 25.84 seconds. This is test elapsed time, not measured user latency. All five focused checks passed on [iPad](https://github.com/pundirp/artificialminds-app/actions/runs/50634906789). See [the complete opening after rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0008.jpg) and [Contents after dragging](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0012.jpg). Repeat the timing during the full gate.

## What changed

At maximum system text size the iPad showed “Folding a Pr” and “Folding a Sh”. The page reserved 25 rem for the drawing while forbidding both phrases from wrapping. Above 1000 CSS pixels the app now limits that column to 45% or 25 rem, whichever is smaller, and lets the title wrap. Only the Folding page uses this layout in the bundle. No words, illustrations, phone layout or website files changed.

Before at maximum size | After at maximum size
---|---
![Title covered on reopen](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0055.jpg) | ![Complete title at rest](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0005.jpg)

The title now fits in three lines in portrait and two in landscape. On 73d7ca1 rotation still shifted the page up. The reader used the first text block to restore a page even when the reader had never scrolled. 9f2f8f6 keeps the actual top on width changes. In the middle it still uses the saved block and fraction. On iPad compare [the paragraph before turning](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0032.jpg), [landscape](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0034.jpg) and [the return to portrait](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0036.jpg).

Earlier return to portrait | Fixed return at the same size
---|---
![Arm cropped](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0010.jpg) | ![Arm fully visible](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0008.jpg)

On iPhone 17 Pro at standard size, compare [Folding on entry](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0003.jpg) with [Folding after rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0007.jpg), and [the camera](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0009.jpg) with [the camera after rotation](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0013.jpg). Phone landscape shows only the top of the drawing in its shorter viewport. The return to portrait matches the start. The [definition box before turning](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0015.jpg) remains between the same passages [sideways](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0017.jpg) and [in portrait again](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0019.jpg).

## Ten pictures to review first

1. [50591441511 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0049.jpg) The original clipping survived a passing Back test.
2. [50632128231 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0005.jpg) The full title now clears the robot.
3. [50632128231 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0008.jpg) Landscape keeps both phrases intact.
4. [50632635537 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0008.jpg) The whole illustration returns in portrait.
5. [50591441511 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0012.jpg) About is centered. The copy still needs refreshing.
6. [50591441511 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0047.jpg) Experiments wraps inside a word at maximum size.
7. [50589915155 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0035.jpg) Phone Sources is closed above the two suggested essays.
8. [50590158370 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0037.jpg) The typed report clears the iPad keyboard.
9. [50633784581 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0024.jpg) The footer reveals all five choices.
10. [50591441511 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0028.jpg) Continue Reading returns to Folding.

## How to read the 1,002 pictures

The earlier 470 rows are retained below. Another 296 pictures came from the three walks that finished after the previous report. I reviewed them as labeled contact sheets, then enlarged selected frames. Each row records the visible state. A good frame alone cannot prove a gesture, a saved position, a hardware key or a link destination. Launch pictures often still show Home. The app deliberately uses a light appearance even when the system is dark.

The first retry, 50631811503, stopped on the return from landscape About. Its final image shows portrait, but the remote command timed out and the focused suite never ran. Run 50632128231 puts the maximum-size page first. All links point to the individual captures on `astra/shots`.

Run 50632128231 passed all five focused tests. The follow-up 50632635537 passed all five on iPad, including Contents. The latter took 323 seconds compared with 25 seconds previously. XCTest waited repeatedly for idle and reported accessibility hierarchy errors. The pictures confirm movement. Investigate latency separately before attributing it to app code. Physical Escape and full regression remain open.

The phone run 50632766942 and the independent tablet retry 50633784581 also passed five checks each on 9f2f8f6. The iPad Contents test took 323.5 seconds on retry. The earlier fast runs had similar accessibility warnings. These timings measure XCTest, not the duration of a reader's swipe.

On iPad, [dragging the line](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0004.jpg) to the gap between infant and dog changes the first explanation. [Placing AI between fish and bee](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0006.jpg) changes the second. [Human highlights on tap](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0009.jpg) and [early reveal gives a score](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0011.jpg). The [closed Share row](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0021.jpg) opens to [five choices](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0024.jpg). Previous misses were outside the target. No message was sent. The iPhone chart drag remains unconfirmed.

## Additional pictures


### 50635531415 · iPhone 17 Pro · 28d1c59

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50635531415 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0001.jpg) | Home | Illustrated Home bands and offline banner. | good | None
[50635531415 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0002.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50635531415 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0003.jpg) | Read 9 | Complete robot and title above contents. | good | None
[50635531415 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0004.jpg) | Rotate to landscapeLeft | Landscape shows top of robot. | good | None
[50635531415 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0005.jpg) | Folding landscape settled | Start retained, title below short viewport. | good | None
[50635531415 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0006.jpg) | Rotate to portrait | Robot and title return. | good | None
[50635531415 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0007.jpg) | Folding portrait settled | Full opening settles in portrait. | good | None
[50635531415 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0008.jpg) | Launch offline for 10 | Home now offers Folding. | transition | See next picture
[50635531415 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0009.jpg) | Read 10 | Camera above complete LoRA title. | good | None
[50635531415 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0010.jpg) | Rotate to landscapeLeft | Top of camera appears below toolbar. | good | None
[50635531415 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0011.jpg) | LoRA landscape settled | Start retained with headline below fold. | good | None
[50635531415 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0012.jpg) | Rotate to portrait | Camera and headline return. | good | None
[50635531415 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0013.jpg) | LoRA portrait settled | Original margins restored. | good | None
[50635531415 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0014.jpg) | Read below opening | Words to know above fine-tuning paragraph. | good | None
[50635531415 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0015.jpg) | Before turn in text | LoRA and adapter definitions visible. | good | None
[50635531415 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0016.jpg) | Rotate to landscapeLeft | Same definitions between paragraphs. | good | None
[50635531415 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0017.jpg) | Check same text in landscape | Definition box remains below the same opening lines. | good | None
[50635531415 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0018.jpg) | Rotate to portrait | Original text and bulb return. | good | None
[50635531415 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0019.jpg) | Check same text in portrait | Definitions and fine-tuning paragraph still visible. | good | None
[50635531415 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0020.jpg) | Build 9 01-sustained | Back bar and full title after sustained reversal. | good | None
[50635531415 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0021.jpg) | Build 9 01-short-reversal | Title intact below bottom of illustration. | good | None
[50635531415 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0022.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50635531415 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0023.jpg) | Build 9 08-after | Make a picture from text first, appendix visible below. | good | None
[50635531415 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0024.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50635531415 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0025.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50635531415 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0026.jpg) | Build 9 06-reopened | Reopens at title and Contents with art above viewport. | review | Right essay. Check whether an unscrolled opening should include the drawing
[50635531415 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0027.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50635531415 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0028.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50635531415 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0029.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50635531415 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0030.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50635531415 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0031.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50635531415 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0032.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50635531415 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0033.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50635531415 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50635531415-1/0034.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None



### 50634906789 · iPad Pro 13-inch (M5) · 28d1c59

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50634906789 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0001.jpg) | Home | Gallery card on Home. | good | None
[50634906789 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0002.jpg) | Maximum size | Offline notice and gallery text enlarge. | good | None
[50634906789 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0003.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50634906789 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0004.jpg) | Read 9 | Full title and uncropped robot. | good | None
[50634906789 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0005.jpg) | Rotate to landscapeLeft | Both lines and upper arm in landscape. | good | None
[50634906789 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0006.jpg) | Folding landscape settled | Top margin and whole robot persist. | good | None
[50634906789 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0007.jpg) | Rotate to portrait | Original three lines and whole robot return. | good | None
[50634906789 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0008.jpg) | Folding portrait settled | Same opening after settling. | good | None
[50634906789 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0009.jpg) | Build 9 01-sustained | Full title clear of illustration after sustained reversal. | good | None
[50634906789 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0010.jpg) | Build 9 01-short-reversal | Top of title above viewport during scroll. Back remains visible. | good | None
[50634906789 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0011.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50634906789 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0012.jpg) | Build 9 08-after | First visible chapter changes to eye disease. | good | None
[50634906789 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0013.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50634906789 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0014.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50634906789 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0015.jpg) | Build 9 06-reopened | Resume displays complete title beside robot. | good | None
[50634906789 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0016.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50634906789 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0017.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50634906789 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0018.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50634906789 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0019.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50634906789 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0020.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50634906789 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0021.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50634906789 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0022.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50634906789 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50634906789-1/0023.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None



### 50633784581 · iPad Pro 13-inch (M5) · 9f2f8f6

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50633784581 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0001.jpg) | Home | Home gallery strips under offline banner. | good | None
[50633784581 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0002.jpg) | Launch offline for where-the-light-begins | Home before chart. | transition | See next picture
[50633784581 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0003.jpg) | Read where-the-light-begins | Unset chart and two instructions. | good | None
[50633784581 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0004.jpg) | Move red line up the left rail | Line now between infant and dog, upper explanation changes. | good | None
[50633784581 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0005.jpg) | Position AI on the right rail | AI marker between fish and bee, second explanation appears. | good | None
[50633784581 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0006.jpg) | Read both explanations | Two independent explanations remain visible. | good | None
[50633784581 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0007.jpg) | Launch offline for human-or-machine | Home before Human or Machine. | transition | See next picture
[50633784581 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0008.jpg) | Read human-or-machine | Unanswered cards in three columns. | good | None
[50633784581 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0009.jpg) | Choose Human for the first card | First Human button is filled. | good | None
[50633784581 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0010.jpg) | Reveal responses | First answer outlined and all cards reveal labels. | good | None
[50633784581 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0011.jpg) | Read result cards | Score of one out of ten after one choice and early reveal. | good | None
[50633784581 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0012.jpg) | Maximum size | Same result visible at text size change. | good | None
[50633784581 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0013.jpg) | Launch offline for 2a | Home notice and gallery description enlarged. | transition | See next picture
[50633784581 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0014.jpg) | Read 2a | Train scene above question. | good | None
[50633784581 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0015.jpg) | Toward article footer | Human and AI timeline. | good | None
[50633784581 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0016.jpg) | Toward article footer | Quotations with portraits. | good | None
[50633784581 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0017.jpg) | Toward article footer | Social sites paragraph and margin notes. | good | None
[50633784581 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0018.jpg) | Toward article footer | Suffering discussion. | good | None
[50633784581 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0019.jpg) | Toward article footer | Final quotation above closed Sources. | good | None
[50633784581 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0020.jpg) | Toward article footer | Two related essays with Copy link and Share. | good | None
[50633784581 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0021.jpg) | Check footer | Share closed at bottom of page. | good | None
[50633784581 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0022.jpg) | Tap Share in the footer | Disclosure points down. Email and part of WhatsApp visible. | good | None
[50633784581 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0023.jpg) | Reveal options | Email, WhatsApp, LinkedIn, X and Bluesky all visible. | good | None
[50633784581 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0024.jpg) | Read destinations without sharing | All five choices still visible. None selected. | good | None
[50633784581 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0025.jpg) | Build 9 01-sustained | Full title clear of illustration after sustained reversal. | good | None
[50633784581 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0026.jpg) | Build 9 01-short-reversal | Top of title above viewport during scroll. Back remains visible. | good | None
[50633784581 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0027.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50633784581 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0028.jpg) | Build 9 08-after | First visible chapter changes to eye disease. | slow | 323.5 seconds in XCTest. Visible swipe succeeded
[50633784581 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0029.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50633784581 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0030.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50633784581 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0031.jpg) | Build 9 06-reopened | Resume displays complete title beside robot. | good | None
[50633784581 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0032.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50633784581 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0033.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50633784581 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0034.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50633784581 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0035.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50633784581 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0036.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50633784581 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0037.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50633784581 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0038.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50633784581 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0039.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None


### 50632766942 · iPhone 17 Pro · 9f2f8f6

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50632766942 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0001.jpg) | Home | Illustrated Home bands and offline banner. | good | None
[50632766942 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0002.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50632766942 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0003.jpg) | Read 9 | Complete robot and title above contents. | good | None
[50632766942 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0004.jpg) | Rotate to landscapeLeft | Landscape shows top of robot. | good | None
[50632766942 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0005.jpg) | Folding landscape settled | Start retained, title below short viewport. | good | None
[50632766942 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0006.jpg) | Rotate to portrait | Robot and title return. | good | None
[50632766942 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0007.jpg) | Folding portrait settled | Full opening settles in portrait. | good | None
[50632766942 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0008.jpg) | Launch offline for 10 | Home now offers Folding. | transition | See next picture
[50632766942 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0009.jpg) | Read 10 | Camera above complete LoRA title. | good | None
[50632766942 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0010.jpg) | Rotate to landscapeLeft | Top of camera appears below toolbar. | good | None
[50632766942 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0011.jpg) | LoRA landscape settled | Start retained with headline below fold. | good | None
[50632766942 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0012.jpg) | Rotate to portrait | Camera and headline return. | good | None
[50632766942 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0013.jpg) | LoRA portrait settled | Original margins restored. | good | None
[50632766942 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0014.jpg) | Read below opening | Words to know above fine-tuning paragraph. | good | None
[50632766942 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0015.jpg) | Before turn in text | LoRA and adapter definitions visible. | good | None
[50632766942 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0016.jpg) | Rotate to landscapeLeft | Same definitions between paragraphs. | good | None
[50632766942 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0017.jpg) | Check same text in landscape | Definition box remains below the same opening lines. | good | None
[50632766942 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0018.jpg) | Rotate to portrait | Original text and bulb return. | good | None
[50632766942 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0019.jpg) | Check same text in portrait | Definitions and fine-tuning paragraph still visible. | good | None
[50632766942 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0020.jpg) | Build 9 01-sustained | Back bar and full title after sustained reversal. | good | None
[50632766942 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0021.jpg) | Build 9 01-short-reversal | Title intact below bottom of illustration. | good | None
[50632766942 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0022.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632766942 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0023.jpg) | Build 9 08-after | Make a picture from text first, appendix visible below. | good | None
[50632766942 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0024.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50632766942 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0025.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632766942 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0026.jpg) | Build 9 06-reopened | Reopens at title and Contents with art above viewport. | review | Right essay. Check whether an unscrolled opening should include the drawing
[50632766942 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0027.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50632766942 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0028.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632766942 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0029.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50632766942 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0030.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50632766942 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0031.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50632766942 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0032.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50632766942 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0033.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50632766942 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632766942-1/0034.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None



### 50632635537 · iPad Pro 13-inch (M5) · 9f2f8f6

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50632635537 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0001.jpg) | Home | Gallery card on Home. | good | None
[50632635537 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0002.jpg) | Maximum size | Offline notice and gallery text enlarge. | good | None
[50632635537 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0003.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50632635537 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0004.jpg) | Read 9 | Full title and uncropped robot. | good | None
[50632635537 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0005.jpg) | Rotate to landscapeLeft | Both lines and upper arm in landscape. | good | None
[50632635537 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0006.jpg) | Folding landscape settled | Top margin and whole robot persist. | good | None
[50632635537 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0007.jpg) | Rotate to portrait | Original three lines and whole robot return. | good | None
[50632635537 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0008.jpg) | Folding portrait settled | Same opening after settling. | good | None
[50632635537 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0009.jpg) | Launch offline for 2a | Resume strip names Folding. | transition | See next picture
[50632635537 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0010.jpg) | Read 2a | Full illustration and question. | good | None
[50632635537 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0011.jpg) | Toward article footer | Timeline and diagram within column. | good | None
[50632635537 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0012.jpg) | Toward article footer | Quotation aligned beside margin text. | good | None
[50632635537 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0013.jpg) | Toward article footer | Margin headings beside paragraphs. | good | None
[50632635537 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0014.jpg) | Toward article footer | Suffering section and portrait. | good | None
[50632635537 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0015.jpg) | Toward article footer | Two suggestions and Share. | good | None
[50632635537 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0016.jpg) | Toward article footer | Sources and Share both closed. | good | None
[50632635537 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0017.jpg) | Check footer | Share is above the lower margin. | good | None
[50632635537 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0018.jpg) | Tap Share disclosure | Tap landed below visible label. | missed | Tap below the row
[50632635537 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0019.jpg) | Bring choices into view | Triangle still points right. | unverified | Retarget the disclosure
[50632635537 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0020.jpg) | Read choices | No choices visible. | unverified | Closed only
[50632635537 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0021.jpg) | Launch offline for 2b | Gallery before Law. | transition | See next picture
[50632635537 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0022.jpg) | Read 2b | Law coin and full heading. | good | None
[50632635537 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0023.jpg) | Read Law | Air Canada passage after scrolling. | good | None
[50632635537 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0024.jpg) | Law after scrolling | Same passage after settling. | good | None
[50632635537 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0025.jpg) | Launch offline for 10 | Resume strip names Law. | transition | See next picture
[50632635537 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0026.jpg) | Read 10 | Full camera and title. | good | None
[50632635537 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0027.jpg) | Rotate to landscapeLeft | Entire camera in landscape. | good | None
[50632635537 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0028.jpg) | LoRA landscape settled | Camera stays above title. | good | None
[50632635537 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0029.jpg) | Rotate to portrait | Camera returns in portrait. | good | None
[50632635537 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0030.jpg) | LoRA portrait settled | Full camera still visible. | good | None
[50632635537 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0031.jpg) | Read below opening | Adapter definition and bulb in view. | good | None
[50632635537 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0032.jpg) | Before turn in text | Fine-tuning paragraph beside LoRA definition. | good | None
[50632635537 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0033.jpg) | Rotate to landscapeLeft | Same paragraph and margin notes in landscape. | good | None
[50632635537 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0034.jpg) | Check same text in landscape | Bulb and three dictionaries passage remain. | good | None
[50632635537 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0035.jpg) | Rotate to portrait | Portrait returns to the same text. | good | None
[50632635537 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0036.jpg) | Check same text in portrait | Same paragraph and first Contents row after settling. | good | None
[50632635537 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0037.jpg) | Build 9 01-sustained | Full title clear of illustration after sustained reversal. | good | None
[50632635537 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0038.jpg) | Build 9 01-short-reversal | Top of title above viewport during scroll. Back remains visible. | good | None
[50632635537 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0039.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632635537 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0040.jpg) | Build 9 08-after | First visible chapter changes to eye disease. | slow | Passed after idle waits. Investigate if reproducible
[50632635537 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0041.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50632635537 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0042.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632635537 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0043.jpg) | Build 9 06-reopened | Resume displays complete title beside robot. | good | None
[50632635537 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0044.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50632635537 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0045.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632635537 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0046.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50632635537 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0047.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50632635537 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0048.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50632635537 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0049.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50632635537 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0050.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50632635537 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632635537-1/0051.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None



### 50632128231 · iPad Pro 13-inch (M5) · 73d7ca1

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50632128231 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0001.jpg) | Home | Home at default size. | good | None
[50632128231 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0002.jpg) | Maximum size | Accessibility text enlarges notice and title. | good | None
[50632128231 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0003.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50632128231 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0004.jpg) | Read 9 | Full title visible on three lines beside the arm. | good | None
[50632128231 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0005.jpg) | Folding after layout | Same complete title after settling. | good | None
[50632128231 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0006.jpg) | Folding at full width | Illustration stays clear of the last word. | good | None
[50632128231 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0007.jpg) | Rotate to landscapeLeft | Two lines and cropped top of robot. | review | 9f2f8f6 preserves the opening on width changes
[50632128231 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0008.jpg) | Wide Folding | Top of robot still outside viewport. | review | 9f2f8f6 preserves the opening on width changes
[50632128231 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0009.jpg) | Rotate to portrait | Title complete but arm still partly above screen. | review | 9f2f8f6 preserves the opening on width changes
[50632128231 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0010.jpg) | Portrait Folding | Portrait does not recover opening margin. | review | 9f2f8f6 preserves the opening on width changes
[50632128231 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0011.jpg) | Reopen offline | Continue Reading shows Folding. | good | None
[50632128231 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0012.jpg) | Latest | Latest starts with Law, LoRA and Folding. | good | None
[50632128231 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0013.jpg) | Latest lower rows | Toddler, A Likely Story and Feel visible. | good | None
[50632128231 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0014.jpg) | Latest lower rows | Finch and Talking Machine above Still Point. | good | None
[50632128231 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0015.jpg) | Latest lower rows | Gallery is last in May. | good | None
[50632128231 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0016.jpg) | Latest lower rows | Bottom of Latest stable. | good | None
[50632128231 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0017.jpg) | Reopen offline | Home with Folding strip. | good | None
[50632128231 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0018.jpg) | Launch offline for 2a | Home before Feel. | transition | See next picture
[50632128231 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0019.jpg) | Read 2a | Train illustration above full heading. | good | None
[50632128231 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0020.jpg) | Toward article footer | Instances timeline fits text column. | good | None
[50632128231 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0021.jpg) | Toward article footer | Quotations with portraits in the margin. | good | None
[50632128231 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0022.jpg) | Toward article footer | Social sites paragraph and margin notes. | good | None
[50632128231 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0023.jpg) | Toward article footer | Body and suffering sections. | good | None
[50632128231 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0024.jpg) | Toward article footer | Sources folded and two suggestions. | good | None
[50632128231 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0025.jpg) | Check footer | Share triangle points right. | good | None
[50632128231 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0026.jpg) | Expand Share at foot | Triangle still points right. Tap was above the disclosure. | unverified | Retarget the visible triangle
[50632128231 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0027.jpg) | Check choices | Share remains collapsed. | unverified | Retarget the visible triangle
[50632128231 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0028.jpg) | Build 9 01-sustained | Full title clear of illustration after sustained reversal. | good | None
[50632128231 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0029.jpg) | Build 9 01-short-reversal | Top of title above viewport during scroll. Back remains visible. | good | None
[50632128231 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0030.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632128231 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0031.jpg) | Build 9 08-after | First visible chapter changes to eye disease. | good | None
[50632128231 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0032.jpg) | Build 9 08-before | First chapter under fixed Contents heading. | good | None
[50632128231 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0033.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632128231 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0034.jpg) | Build 9 06-reopened | Resume displays complete title beside robot. | good | None
[50632128231 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0035.jpg) | Build 9 06-home | Home strip names Folding. | good | None
[50632128231 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0036.jpg) | Build 9 20-Folding | Latest shows Folding card. | good | None
[50632128231 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0037.jpg) | Build 9 14-4-after-file-it | Test recorded in first report. | good | None
[50632128231 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0038.jpg) | Build 9 14-3-after-typing | Test visible above keyboard. | good | None
[50632128231 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0039.jpg) | Build 9 14-2-after-tap | Keyboard opens below empty input. | good | None
[50632128231 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0040.jpg) | Build 9 14-1-report-panel | Report panel before editing. | good | None
[50632128231 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0041.jpg) | Build 9 14-keys-next | Sky in the Hollow and next arrow. | good | None
[50632128231 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50632128231-1/0042.jpg) | Build 9 14-keys-start | Refrigerator Blue with viewer controls. | good | None


### 50589915155 · iPhone 17 Pro · e64f40f

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50589915155 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0001.jpg) | Home | Offline notice above the list of illustrated bands. | good | None
[50589915155 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0002.jpg) | Launch offline for human-or-machine | Home still visible during launch. | transition | See next picture
[50589915155 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0003.jpg) | Read human-or-machine | First quotation with two unselected answers. | good | None
[50589915155 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0004.jpg) | Choose Human | Human fills black. Chosen count changes. | good | None
[50589915155 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0005.jpg) | Reveal | Portrait appears and first answer is outlined. | good | None
[50589915155 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0006.jpg) | Read results | Closing question and experiment cards. | good | None
[50589915155 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0007.jpg) | Launch offline for grammar-trap | Home between experiments. | transition | See next picture
[50589915155 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0008.jpg) | Read grammar-trap | It is raining with It underlined. | good | None
[50589915155 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0009.jpg) | Lift It | It moves out and Raining remains. | good | None
[50589915155 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0010.jpg) | Read lifted sentence | Explanation stays under Raining. | good | None
[50589915155 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0011.jpg) | Launch offline for where-the-light-begins | Offline list before launch. | transition | See next picture
[50589915155 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0012.jpg) | Read where-the-light-begins | Opening paragraph and chart heading. | good | None
[50589915155 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0013.jpg) | Bring chart into view | Boundary near crow. AI not placed. | good | None
[50589915155 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0014.jpg) | Drag experience line | Chart scrolls. No clear new placement. | unverified | Repeat drag with a visible change
[50589915155 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0015.jpg) | Drag marker | Marker still reads not placed. | unverified | Repeat drag with a visible change
[50589915155 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0016.jpg) | Inspect placements | Expert explanations and five experiment links. | good | None
[50589915155 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0017.jpg) | Reopen offline | Home without a resume strip. | good | None
[50589915155 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0018.jpg) | Menu | Two-column illustrated menu. | good | None
[50589915155 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0019.jpg) | Settings | Four choices with Standard selected. | good | None
[50589915155 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0020.jpg) | Lower links | Privacy now visible under message link. | good | None
[50589915155 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0021.jpg) | Privacy | Scale illustration and policy title. | good | None
[50589915155 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0022.jpg) | Rotate to landscapeLeft | Landscape shows the scales. | good | None
[50589915155 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0023.jpg) | Rotate to portrait | Title and first policy bullets return. | good | None
[50589915155 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0024.jpg) | Reopen offline | Offline list, no essay resumed. | good | None
[50589915155 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0025.jpg) | Resume (target missing) | No Continue Reading target after experiments. | unverified | No preceding essay in this sequence
[50589915155 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0026.jpg) | Launch offline for 2a | Home before Feel. | transition | See next picture
[50589915155 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0027.jpg) | Read 2a | Group illustration and question. | good | None
[50589915155 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0028.jpg) | Rotate to landscapeLeft | Heading and introduction in landscape. | good | None
[50589915155 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0029.jpg) | Rotate to portrait | Portrait returns below most of the illustration. | review | Check position after rotation
[50589915155 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0030.jpg) | Read 2a section 1 | Timeline separates instances. | good | None
[50589915155 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0031.jpg) | Read 2a section 2 | Two attributed quotations. | good | None
[50589915155 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0032.jpg) | Read 2a section 3 | Paragraphs about model behaviour. | good | None
[50589915155 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0033.jpg) | Read 2a section 4 | Chapter IV opener. | good | None
[50589915155 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0034.jpg) | Read 2a section 5 | Fifth experiment link and quotation. | good | None
[50589915155 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0035.jpg) | Read 2a section 6 | Sources closed above Law and Talking Machine. | good | None
[50589915155 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0036.jpg) | Check end 2a | Read next and collapsed Share remain. | good | None
[50589915155 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0037.jpg) | Launch offline for 2b | Home before Law. | transition | See next picture
[50589915155 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0038.jpg) | Read 2b | Coin and two-line title. | good | None
[50589915155 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0039.jpg) | Rotate to landscapeLeft | Coin in landscape. | good | None
[50589915155 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0040.jpg) | Rotate to portrait | Coin and title back in portrait. | good | None
[50589915155 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0041.jpg) | Read 2b section 1 | River and courthouse drawing. | good | None
[50589915155 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0042.jpg) | Read 2b section 2 | Quotation and sentience definition. | good | None
[50589915155 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0043.jpg) | Read 2b section 3 | State comparison table within column. | good | None
[50589915155 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0044.jpg) | Read 2b section 4 | Switzerland and China sections. | good | None
[50589915155 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0045.jpg) | Read 2b section 5 | Microscope under section 4.3. | good | None
[50589915155 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0046.jpg) | Read 2b section 6 | Doorway under conclusion. | good | None
[50589915155 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0047.jpg) | Read 2b section 7 | Numbered references fill screen. | good | None
[50589915155 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0048.jpg) | Read 2b section 8 | References continue through the final entries. | good | None
[50589915155 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0049.jpg) | Read 2b section 9 | Feel and A Likely Story suggested. | good | None
[50589915155 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0050.jpg) | Check end 2b | Share still folded at foot. | good | None
[50589915155 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0051.jpg) | Launch offline for 3 | Resume strip names Law. | transition | See next picture
[50589915155 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0052.jpg) | Read 3 | Child and papers over title. | good | None
[50589915155 step 53](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0053.jpg) | Rotate to landscapeLeft | Same drawing in landscape. | good | None
[50589915155 step 54](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0054.jpg) | Rotate to portrait | Portrait heading and opening paragraph. | good | None
[50589915155 step 55](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0055.jpg) | Read 3 section 1 | Weights definition in grey box. | good | None
[50589915155 step 56](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0056.jpg) | Read 3 section 2 | Words versus tokens diagram. | good | None
[50589915155 step 57](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0057.jpg) | Read 3 section 3 | Book sequence and context definition. | good | None
[50589915155 step 58](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0058.jpg) | Read 3 section 4 | Monday lesson heading. | good | None
[50589915155 step 59](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0059.jpg) | Read 3 section 5 | Four abilities heading. | good | None
[50589915155 step 60](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0060.jpg) | Read 3 section 6 | Slow to learn section with numbered list. | good | None
[50589915155 step 61](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0061.jpg) | Read 3 section 7 | Two closed references above suggestions. | good | None
[50589915155 step 62](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0062.jpg) | Check end 3 | Talking Machine and Finch stay visible. | good | None
[50589915155 step 63](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0063.jpg) | Launch offline for 4 | Home still offers Law. | transition | See next picture
[50589915155 step 64](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0064.jpg) | Read 4 | Two writing hands and guessing game. | good | None
[50589915155 step 65](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0065.jpg) | Rotate to landscapeLeft | Writing hands in landscape. | good | None
[50589915155 step 66](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0066.jpg) | Rotate to portrait | Portrait introduction and game prompt. | good | None
[50589915155 step 67](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0067.jpg) | Read 4 section 1 | Sepia author comparison graph. | good | None
[50589915155 step 68](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0068.jpg) | Read 4 section 2 | Word probability bars. | good | None
[50589915155 step 69](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0069.jpg) | Read 4 section 3 | Detector rates table. | good | None
[50589915155 step 70](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0070.jpg) | Read 4 section 4 | Sentence scores and watermark heading. | good | None
[50589915155 step 71](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0071.jpg) | Read 4 section 5 | Numbered paragraphs on detection. | good | None
[50589915155 step 72](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0072.jpg) | Read 4 section 6 | Highlighted passage above Run Pangram. | good | None
[50589915155 step 73](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0073.jpg) | Read 4 section 7 | Detector timeline controls and summary. | good | None
[50589915155 step 74](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0074.jpg) | Read 4 section 8 | Three closed sections over Law and LoRA. | good | None
[50589915155 step 75](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0075.jpg) | Check end 4 | Share remains closed at foot. | good | None
[50589915155 step 76](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0076.jpg) | Launch offline for 5 | Resume strip now names A Likely Story. | transition | See next picture
[50589915155 step 77](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0077.jpg) | Read 5 | Brain and network illustration. | good | None
[50589915155 step 78](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0078.jpg) | Rotate to landscapeLeft | Paired illustration in landscape. | good | None
[50589915155 step 79](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0079.jpg) | Rotate to portrait | Portrait heading back in view. | good | None
[50589915155 step 80](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0080.jpg) | Read 5 section 1 | Conversation and confidence text. | good | None
[50589915155 step 81](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0081.jpg) | Read 5 section 2 | Training graphic and body text. | good | None
[50589915155 step 82](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0082.jpg) | Read 5 section 3 | Train question example. | good | None
[50589915155 step 83](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0083.jpg) | Read 5 section 4 | Illustrated example inside box. | good | None
[50589915155 step 84](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0084.jpg) | Read 5 section 5 | Tokenizer cards and case illustration. | good | None
[50589915155 step 85](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0085.jpg) | Read 5 section 6 | Software flow chart. | good | None
[50589915155 step 86](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0086.jpg) | Read 5 section 7 | Nested AI categories. | good | None
[50589915155 step 87](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0087.jpg) | Read 5 section 8 | Robot and protein example. | good | None
[50589915155 step 88](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0088.jpg) | Read 5 section 9 | Small glossary closed above two links. | good | None
[50589915155 step 89](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0089.jpg) | Check end 5 | Toddler and Attention stay visible. | good | None
[50589915155 step 90](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0090.jpg) | Launch offline for 6a | Resume still names A Likely Story. | transition | See next picture
[50589915155 step 91](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0091.jpg) | Read 6a | Manor under Finch headline. | good | None
[50589915155 step 92](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0092.jpg) | Rotate to landscapeLeft | Landscape manor below title. | good | None
[50589915155 step 93](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0093.jpg) | Rotate to portrait | Portrait manor and first paragraph. | good | None
[50589915155 step 94](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0094.jpg) | Read 6a section 1 | Investigation text above scene. | good | None
[50589915155 step 95](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0095.jpg) | Read 6a section 2 | Chapter Four and dining room. | good | None
[50589915155 step 96](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0096.jpg) | Read 6a section 3 | Reveal begins with large initial. | good | None
[50589915155 step 97](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0097.jpg) | Read 6a section 4 | Open book and two related links. | good | None
[50589915155 step 98](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0098.jpg) | Check end 6a | Attention and Toddler above Share. | good | None
[50589915155 step 99](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0099.jpg) | Launch offline for 6b | Offline home with resume strip. | transition | See next picture
[50589915155 step 100](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0100.jpg) | Read 6b | Open book and fisherman. | good | None
[50589915155 step 101](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0101.jpg) | Rotate to landscapeLeft | Book fits landscape width. | good | None
[50589915155 step 102](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0102.jpg) | Rotate to portrait | Portrait title and drop cap. | good | None
[50589915155 step 103](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0103.jpg) | Read 6b section 1 | Token table diagram. | good | None
[50589915155 step 104](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0104.jpg) | Read 6b section 2 | Two steps and attention layers. | good | None
[50589915155 step 105](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0105.jpg) | Read 6b section 3 | Golden Gate attention matrix. | good | None
[50589915155 step 106](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0106.jpg) | Read 6b section 4 | Intuition inset and next heading. | good | None
[50589915155 step 107](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0107.jpg) | Read 6b section 5 | Attention bars and hands illustration. | good | None
[50589915155 step 108](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0108.jpg) | Read 6b section 6 | Glossary entries. | good | None
[50589915155 step 109](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0109.jpg) | Read 6b section 7 | Stack of layers diagram. | good | None
[50589915155 step 110](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0110.jpg) | Read 6b section 8 | Finch and LoRA links. | good | None
[50589915155 step 111](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0111.jpg) | Check end 6b | References end above Read next. | good | None
[50589915155 step 112](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0112.jpg) | Launch offline for 7 | Resume names Attention. | transition | See next picture
[50589915155 step 113](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0113.jpg) | Read 7 | Canon chair and shelf totals. | good | None
[50589915155 step 114](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0114.jpg) | Rotate to landscapeLeft | Canon heading in landscape. | good | None
[50589915155 step 115](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0115.jpg) | Rotate to portrait | Chair and shelf introduction restored. | good | None
[50589915155 step 116](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0116.jpg) | Read 7 section 1 | Service Model card with score bars. | good | None
[50589915155 step 117](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0117.jpg) | Read 7 section 2 | Nonfiction cover and scores. | good | None
[50589915155 step 118](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0118.jpg) | Read 7 section 3 | Alone Together and next cover. | good | None
[50589915155 step 119](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0119.jpg) | Read 7 section 4 | Book 29 and scores. | good | None
[50589915155 step 120](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0120.jpg) | Read 7 section 5 | Prediction Machines and scores. | good | None
[50589915155 step 121](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0121.jpg) | Read 7 section 6 | Race Against the Machine cover. | good | None
[50589915155 step 122](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0122.jpg) | Read 7 section 7 | Rise of the Robots and next card. | good | None
[50589915155 step 123](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0123.jpg) | Read 7 section 8 | Doppelganger above card 57. | good | None
[50589915155 step 124](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0124.jpg) | Read 7 section 9 | Card 63 and following entry. | good | None
[50589915155 step 125](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0125.jpg) | Read 7 section 10 | Book 70 above Advice From the Elders. | good | None
[50589915155 step 126](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0126.jpg) | Read 7 section 11 | Canon notes and two suggested essays. | good | None
[50589915155 step 127](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0127.jpg) | Check end 7 | Feel and A Likely Story above Share. | good | None
[50589915155 step 128](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0128.jpg) | Launch offline for 8 | Resume still names Attention. | transition | See next picture
[50589915155 step 129](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0129.jpg) | Read 8 | Truck and bakery opening. | good | None
[50589915155 step 130](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0130.jpg) | Rotate to landscapeLeft | Truck and doorway in landscape. | good | None
[50589915155 step 131](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0131.jpg) | Rotate to portrait | Title and first message return. | good | None
[50589915155 step 132](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0132.jpg) | Read 8 section 1 | Numbered contents under bakery example. | good | None
[50589915155 step 133](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0133.jpg) | Read 8 section 2 | Memory diagram inside margins. | good | None
[50589915155 step 134](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0134.jpg) | Read 8 section 3 | Ontology definition inset. | good | None
[50589915155 step 135](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0135.jpg) | Read 8 section 4 | Scales above semantic layer explanation. | good | None
[50589915155 step 136](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0136.jpg) | Read 8 section 5 | RAG example paragraphs. | good | None
[50589915155 step 137](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0137.jpg) | Read 8 section 6 | Retrieval definition. | good | None
[50589915155 step 138](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0138.jpg) | Read 8 section 7 | Knowledge graph case study. | good | None
[50589915155 step 139](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0139.jpg) | Read 8 section 8 | Workflow definitions. | good | None
[50589915155 step 140](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0140.jpg) | Read 8 section 9 | MCP diagram and utensils. | good | None
[50589915155 step 141](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0141.jpg) | Read 8 section 10 | Access tokens and glossary. | good | None
[50589915155 step 142](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0142.jpg) | Read 8 section 11 | White text button and prompt injection definition. | good | None
[50589915155 step 143](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0143.jpg) | Read 8 section 12 | Mail card ends above body copy. | good | None
[50589915155 step 144](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0144.jpg) | Read 8 section 13 | Three closed entries above related reading. | good | None
[50589915155 step 145](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0145.jpg) | Check end 8 | Folding and Talking Machine above Share. | good | None
[50589915155 step 146](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0146.jpg) | Launch offline for 9 | Resume names Truck. | transition | See next picture
[50589915155 step 147](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0147.jpg) | Read 9 | Arm and shirt above full title. | good | None
[50589915155 step 148](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0148.jpg) | Rotate to landscapeLeft | Title beneath part of the arm. | good | None
[50589915155 step 149](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0149.jpg) | Rotate to portrait | Portrait returns to title with hero above viewport. | review | Check position after rotation
[50589915155 step 150](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0150.jpg) | Read 9 section 1 | Training modes and cards. | good | None
[50589915155 step 151](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0151.jpg) | Read 9 section 2 | U-Net and embedding cards. | good | None
[50589915155 step 152](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0152.jpg) | Read 9 section 3 | Training figure and uses. | good | None
[50589915155 step 153](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0153.jpg) | Read 9 section 4 | Book drawing beside text. | good | None
[50589915155 step 154](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0154.jpg) | Read 9 section 5 | Eye screening example. | good | None
[50589915155 step 155](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0155.jpg) | Read 9 section 6 | Training data and loops. | good | None
[50589915155 step 156](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0156.jpg) | Read 9 section 7 | Two network examples. | good | None
[50589915155 step 157](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0157.jpg) | Read 9 section 8 | Prediction paragraph. | good | None
[50589915155 step 158](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0158.jpg) | Read 9 section 9 | Protein diagram with amino acid strip. | good | None
[50589915155 step 159](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0159.jpg) | Read 9 section 10 | DINOv3 card with cat. | good | None
[50589915155 step 160](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0160.jpg) | Read 9 section 11 | Red ribbon and task facts. | good | None
[50589915155 step 161](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0161.jpg) | Read 9 section 12 | Answer probabilities graph. | good | None
[50589915155 step 162](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0162.jpg) | Read 9 section 13 | Final three network cards. | good | None
[50589915155 step 163](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0163.jpg) | Read 9 section 14 | Closed sections above Truck and Attention. | good | None
[50589915155 step 164](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0164.jpg) | Check end 9 | Two intact rows above Share. | good | None
[50589915155 step 165](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0165.jpg) | Launch offline for 10 | Resume names Folding. | transition | See next picture
[50589915155 step 166](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0166.jpg) | Read 10 | Camera above LoRA title. | good | None
[50589915155 step 167](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0167.jpg) | Rotate to landscapeLeft | Landscape starts at headline. | good | None
[50589915155 step 168](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0168.jpg) | Rotate to portrait | Portrait begins at headline without camera. | review | Check position after rotation
[50589915155 step 169](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0169.jpg) | Read 10 section 1 | Three-stage adapter diagram. | good | None
[50589915155 step 170](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0170.jpg) | Read 10 section 2 | Weights grid. | good | None
[50589915155 step 171](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0171.jpg) | Read 10 section 3 | Two dictionary examples. | good | None
[50589915155 step 172](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0172.jpg) | Read 10 section 4 | Adapter strengths and definitions. | good | None
[50589915155 step 173](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0173.jpg) | Read 10 section 5 | Repeated closing tags are explained in the caption. | good | None
[50589915155 step 174](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0174.jpg) | Read 10 section 6 | Training runs table. | good | None
[50589915155 step 175](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0175.jpg) | Read 10 section 7 | Sources paragraphs. | good | None
[50589915155 step 176](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0176.jpg) | Read 10 section 8 | Closed glossary and references above related links. | good | None
[50589915155 step 177](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589915155-1/0177.jpg) | Check end 10 | Attention and Talking Machine above Share. | good | None


### 50590158370 · iPad Pro 13-inch (M5) · e64f40f

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50590158370 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0001.jpg) | Home | Still Point is legible, closed strips show isolated fragments. | good | None
[50590158370 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0002.jpg) | Launch offline for human-or-machine | Home remains during launch. | transition | See next picture
[50590158370 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0003.jpg) | Read human-or-machine | Three answer columns and fixed Reveal bar. | good | None
[50590158370 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0004.jpg) | Read down | Middle cards above fixed actions. | good | None
[50590158370 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0005.jpg) | Read down | Card ten and experiment links. | good | None
[50590158370 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0006.jpg) | Read down | No selection made. | good | None
[50590158370 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0007.jpg) | Read down | Reveal bar remains available. | unverified | No answer tapped
[50590158370 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0008.jpg) | Rotate to landscapeLeft | Five columns in landscape. | good | None
[50590158370 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0009.jpg) | Rotate to portrait | Three columns return in portrait. | good | None
[50590158370 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0010.jpg) | Read explanation | Experiment links with zero choices. | good | None
[50590158370 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0011.jpg) | Launch offline for grammar-trap | Home before Grammar. | transition | See next picture
[50590158370 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0012.jpg) | Read grammar-trap | It is raining with underlined subject. | good | None
[50590158370 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0013.jpg) | Try grammar-trap | Raining remains and It moves to right. | good | None
[50590158370 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0014.jpg) | Rotate to landscapeLeft | Lifted subject retained in landscape. | good | None
[50590158370 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0015.jpg) | Rotate to portrait | Changed sentence retained on return. | good | None
[50590158370 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0016.jpg) | Read explanation | Explanation and quote. | good | None
[50590158370 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0017.jpg) | Launch offline for stitched-movie | Home before Movie. | transition | See next picture
[50590158370 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0018.jpg) | Read stitched-movie | Movie contents box. | good | None
[50590158370 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0019.jpg) | Read down | Bookshelf and table before start. | good | None
[50590158370 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0020.jpg) | Try stitched-movie | Blank interval with Pause visible. | transition | See the next frame
[50590158370 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0021.jpg) | Observe change | Window and picture appear. | good | None
[50590158370 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0022.jpg) | Pause | Shorter shelf and Resume button. | good | None
[50590158370 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0023.jpg) | Rotate to landscapeLeft | Paused scene in landscape. | good | None
[50590158370 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0024.jpg) | Rotate to portrait | Resume still visible in portrait. | good | None
[50590158370 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0025.jpg) | Read explanation | Explanation and callout. | good | None
[50590158370 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0026.jpg) | Launch offline for where-the-light-begins | Home before chart. | transition | See next picture
[50590158370 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0027.jpg) | Read where-the-light-begins | Boundary and marker instructions. | good | None
[50590158370 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0028.jpg) | Move boundary | Chart shifted up, boundary near crow. | unverified | Repeat drag with a visible change
[50590158370 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0029.jpg) | Rotate to landscapeLeft | Chart beside instructions in landscape. | unverified | Repeat drag with a visible change
[50590158370 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0030.jpg) | Rotate to portrait | Marker still unplaced. | unverified | Repeat drag with a visible change
[50590158370 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0031.jpg) | Read explanation | Experts and experiment links. | good | None
[50590158370 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0032.jpg) | Launch offline for mirror-search | Home before Mirror. | transition | See next picture
[50590158370 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0033.jpg) | Read mirror-search | Begin button below opening text. | good | None
[50590158370 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0034.jpg) | Begin | Notice prompt and Skip. | good | None
[50590158370 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0035.jpg) | Skip | Empty one-line report. | good | None
[50590158370 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0036.jpg) | Type blue sky | Blue sky above keyboard. | good | None
[50590158370 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0037.jpg) | Keyboard | Typed phrase remains visible. | good | None
[50590158370 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0038.jpg) | File it | Filed report quotes blue sky. | transition | First report only
[50590158370 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0039.jpg) | Rotate to landscapeLeft | Two reports visible in landscape. | good | None
[50590158370 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0040.jpg) | Rotate to portrait | Text below reports still fading in. | transition | Wait longer for text
[50590158370 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0041.jpg) | Launch offline for 2a | Home before Feel. | transition | See next picture
[50590158370 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0042.jpg) | Read 2a | Hero and four Contents entries. | good | None
[50590158370 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0043.jpg) | Rotate to landscapeLeft | Text and rail side by side. | good | None
[50590158370 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0044.jpg) | Rotate to portrait | Portrait starts below illustration. | review | Check position after rotation
[50590158370 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0045.jpg) | Read 2a section 1 | Second chapter highlighted. | good | None
[50590158370 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0046.jpg) | Read 2a section 2 | Third chapter highlighted. | good | None
[50590158370 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0047.jpg) | Read 2a section 3 | Fourth chapter highlighted beside illustration. | good | None
[50590158370 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0048.jpg) | Read 2a section 4 | Sources closed above two related links. | good | None
[50590158370 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0049.jpg) | Check end 2a | Copy link and Share visible. | good | None
[50590158370 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0050.jpg) | Expand sharing options (target missing) | Share still closed after attempted tap. | unverified | Retry the disclosure directly
[50590158370 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0051.jpg) | Footer controls | No destinations visible. | unverified | Closed state only
[50590158370 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0052.jpg) | Launch offline for 2b | Home before Law. | transition | See next picture
[50590158370 step 53](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0053.jpg) | Read 2b | Coin and title beside Contents. | good | None
[50590158370 step 54](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0054.jpg) | Rotate to landscapeLeft | Coin and rail fit landscape. | good | None
[50590158370 step 55](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0055.jpg) | Rotate to portrait | Portrait title and rail restored. | good | None
[50590158370 step 56](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50590158370-1/0056.jpg) | Command stalled | Same Law opening. No further action recorded. | stalled | Repeat Law scrolling separately


### 50591441511 · iPad Pro 13-inch (M5) · 84d524d

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50591441511 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0001.jpg) | Home | Illustration strips beside gallery card. | good | None
[50591441511 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0002.jpg) | Reopen offline | Offline notice persists. | good | None
[50591441511 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0003.jpg) | Menu | Three-column menu above dimmed Home. | good | None
[50591441511 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0004.jpg) | Settings | Standard selected. | good | None
[50591441511 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0005.jpg) | Size 110 | Medium highlighted and preview grows. | good | None
[50591441511 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0006.jpg) | Size 120 | Large selected. | good | None
[50591441511 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0007.jpg) | Size 135 | Extra large wraps sample into more lines. | good | None
[50591441511 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0008.jpg) | Size 100 | Standard restored. | good | None
[50591441511 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0009.jpg) | Reveal storage and links | Lower links visible. | good | None
[50591441511 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0010.jpg) | About | Single column above globe. | layout good | Earlier copy still bundled
[50591441511 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0011.jpg) | About layout | About column centered with earlier copy. | layout good | Earlier copy still bundled
[50591441511 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0012.jpg) | Rotate to landscapeLeft | Centered text in landscape. | layout good | Earlier copy still bundled
[50591441511 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0013.jpg) | Rotate to portrait | Centered portrait column after return. | layout good | Earlier copy still bundled
[50591441511 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0014.jpg) | Reopen offline | Offline gallery card. | good | None
[50591441511 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0015.jpg) | Menu | Menu above Home. | good | None
[50591441511 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0016.jpg) | Settings | Standard remains selected. | good | None
[50591441511 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0017.jpg) | Reveal storage and links | Policy link visible. | good | None
[50591441511 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0018.jpg) | Privacy policy | Scales and policy introduction. | good | None
[50591441511 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0019.jpg) | Policy text | Bullets below centered scales. | good | None
[50591441511 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0020.jpg) | Rotate to landscapeLeft | Landscape heading and scales. | good | None
[50591441511 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0021.jpg) | Rotate to portrait | Portrait policy rows restored. | good | None
[50591441511 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0022.jpg) | Launch offline for 9 | Home before Folding. | transition | See next picture
[50591441511 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0023.jpg) | Read 9 | Title below arm beside chapter rail. | good | None
[50591441511 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0024.jpg) | Scroll chapters | All chapter links fit without moving. | unverified | Short rail needs no scrolling
[50591441511 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0025.jpg) | Rotate to landscapeLeft | Arm right of complete title. | good | None
[50591441511 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0026.jpg) | Rotate to portrait | Portrait resumes lower with network cards. | review | Check position after rotation
[50591441511 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0027.jpg) | Reopen offline | Resume strip names Folding. | good | None
[50591441511 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0028.jpg) | Continue Reading | Folding opens with illustration. | good | None
[50591441511 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0029.jpg) | Resume text | Folding title and rail persist. | partial | Right essay, exact position unverified
[50591441511 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0030.jpg) | Reopen offline | Resume strip remains. | good | None
[50591441511 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0031.jpg) | Search | Search field and site map above keyboard. | good | None
[50591441511 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0032.jpg) | Type camera | Camera gives LoRA and Gallery. | good | None
[50591441511 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0033.jpg) | Rotate to landscapeLeft | Query and results stay above keyboard. | good | None
[50591441511 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0034.jpg) | Rotate to portrait | Query survives return to portrait. | good | None
[50591441511 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0035.jpg) | Reopen offline | Gallery and resume strip. | good | None
[50591441511 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0036.jpg) | Dark system | Surface remains light in dark system. | good | App intentionally uses light appearance
[50591441511 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0037.jpg) | Minimum size | Small header and resume text. | good | None
[50591441511 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0038.jpg) | Menu | Compact menu still has three columns. | good | None
[50591441511 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0039.jpg) | Settings | Four small size choices. | good | None
[50591441511 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0040.jpg) | Rotate to landscapeLeft | Settings above sidebar in landscape. | good | None
[50591441511 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0041.jpg) | Rotate to portrait | Settings returns centered. | good | None
[50591441511 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0042.jpg) | Maximum size | Preview fills sheet at maximum size. | good | None
[50591441511 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0043.jpg) | Reveal storage and links | Standard choice and storage visible. | good | None
[50591441511 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0044.jpg) | Reveal storage and links | About, message and policy links reachable. | good | None
[50591441511 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0045.jpg) | Light system | Same lower links in light system. | good | None
[50591441511 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0046.jpg) | Reopen offline | Large offline notice and resume title. | good | None
[50591441511 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0047.jpg) | Rotate to landscapeLeft | Experiments breaks across two lines in sidebar. | review | Sidebar wraps inside Experiments
[50591441511 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0048.jpg) | Rotate to portrait | Gallery and resume strip in portrait. | good | None
[50591441511 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0049.jpg) | Build 9 01-sustained | Arm obscures both title lines. | broken | 73d7ca1 limits the image width and allows wrapping
[50591441511 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0050.jpg) | Build 9 01-short-reversal | Title remains cut off after reversal. | broken | 73d7ca1 limits the image width and allows wrapping
[50591441511 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0051.jpg) | Build 9 20-Folding | December and November Latest cards. | partial | Latest only
[50591441511 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0052.jpg) | Build 9 08-after | Contents starts at eye disease after drag. | good | None
[50591441511 step 53](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0053.jpg) | Build 9 08-before | Before drag first chapter visible. | good | None
[50591441511 step 54](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0054.jpg) | Build 9 20-Folding | Latest cards visible. | partial | Latest only
[50591441511 step 55](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0055.jpg) | Build 9 06-reopened | Arm hides ends of both lines again. | broken | 73d7ca1 limits the image width and allows wrapping
[50591441511 step 56](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0056.jpg) | Build 9 06-home | Resume strip visible on Home. | good | None
[50591441511 step 57](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0057.jpg) | Build 9 20-Folding | Latest cards rather than an open essay. | partial | Latest only
[50591441511 step 58](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0058.jpg) | Build 9 14-4-after-file-it | Filed report quotes Test. | transition | Filed response visible
[50591441511 step 59](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0059.jpg) | Build 9 14-3-after-typing | Test appears above keyboard. | good | None
[50591441511 step 60](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0060.jpg) | Build 9 14-2-after-tap | Focused field above keyboard. | good | None
[50591441511 step 61](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0061.jpg) | Build 9 14-1-report-panel | Empty report with File it button. | good | None
[50591441511 step 62](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0062.jpg) | Build 9 14-keys-next | Sky in the Hollow and navigation controls. | good | None
[50591441511 step 63](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50591441511-1/0063.jpg) | Build 9 14-keys-start | Refrigerator Blue and navigation controls. | good | None


### 50631811503 · iPad Pro 13-inch (M5) · 73d7ca1

Picture | Action | What is visible | Verdict | Change or follow-up
---|---|---|---|---
[50631811503 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0001.jpg) | Home | Illustration strips beside gallery card. | good | None
[50631811503 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0002.jpg) | Reopen offline | Offline notice persists. | good | None
[50631811503 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0003.jpg) | Menu | Three-column menu above dimmed Home. | good | None
[50631811503 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0004.jpg) | Settings | Standard selected. | good | None
[50631811503 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0005.jpg) | Size 110 | Medium highlighted and preview grows. | good | None
[50631811503 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0006.jpg) | Size 120 | Large selected. | good | None
[50631811503 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0007.jpg) | Size 135 | Extra large wraps sample into more lines. | good | None
[50631811503 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0008.jpg) | Size 100 | Standard restored. | good | None
[50631811503 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0009.jpg) | Reveal storage and links | Lower links visible. | good | None
[50631811503 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0010.jpg) | About | Single column above globe. | layout good | Earlier copy still bundled
[50631811503 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0011.jpg) | About layout | About column centered with earlier copy. | layout good | Earlier copy still bundled
[50631811503 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0012.jpg) | Rotate to landscapeLeft | Centered text in landscape. | layout good | Earlier copy still bundled
[50631811503 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50631811503-1/0013.jpg) | Command stalled | Centered portrait column after return. | stalled | Portrait visible but command timed out. No focused tests


## Evidence for the twenty findings

A gap means the matched view is outstanding. These links show individual states, not full acceptance tests.

Finding | iPhone main | iPhone reader | iPad main | iPad reader | Assessment
---|---|---|---|---|---
1 | [50586122186 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0009.jpg) | [50585042268 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0008.jpg) | [50585207895 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0016.jpg) | [50585431526 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0017.jpg) | Bar held through small reversal. Baseline did not toggle in this pair either.
2 | [50586122186 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0029.jpg) | [50586681274 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0031.jpg) | [50589321919 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0018.jpg) | [50589637045 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0019.jpg) | Centered About verified at 50591441511 steps 10 to 13. Bundled copy still old.
3 | [50584872472 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0021.jpg) | [50585042268 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0024.jpg) | [50585207895 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0030.jpg) | [50585431526 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0032.jpg) | Native panel seen. [The footer opens all five choices](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50633784581-1/0024.jpg). No destinations launched.
4 | [50584872472 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0015.jpg) | [50585042268 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0019.jpg) | [50585207895 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0025.jpg) | [50585431526 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0027.jpg) | Preview grows. Phone 100% now fits at accessibility size.
5 | [50584872472 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0017.jpg) | [50585042268 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0020.jpg) | [50589321919 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0016.jpg) | [50589637045 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0036.jpg) | Grouping improved. All tablet rows visible after scroll.
6 | [50584872472 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0022.jpg) | [50585042268 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0026.jpg) | [50585207895 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0020.jpg) | [50585431526 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0020.jpg) | The iPad strip reopens Folding in 50591441511 steps 27 to 29. Exact scroll restoration remains open.
7 | [50584872472 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0002.jpg) | [50585042268 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0002.jpg) | [50589321919 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0004.jpg) | [50589637045 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0004.jpg) | Phone heading visible. Baseline partially hidden.
8 | [50586122186 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0005.jpg) | [50585042268 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0010.jpg) | [50585207895 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0007.jpg) | [50585431526 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0007.jpg) | Tablet list moves below its fixed heading at maximum size, 50591441511 steps 53 to 52.
9 | [50584872472 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0003.jpg) | [50585042268 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0005.jpg) | [50589321919 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0002.jpg) | [50589637045 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0002.jpg) | Phone title opens. Tablet expanded train card has red title. See 50586395471 step 3 for open.
10 | [50584872472 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0012.jpg) | [50585042268 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0014.jpg) | [50585207895 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0022.jpg) | [50585431526 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0022.jpg) | Map replaces blank space.
11 | [50584872472 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0027.jpg) | [50585042268 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0032.jpg) | [50585207895 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0037.jpg) | [50585431526 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0040.jpg) | Credits removed from grid.
12 | [50584872472 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0024.jpg) | [50585042268 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0029.jpg) | [50585207895 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0034.jpg) | [50585431526 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0037.jpg) | Title centred. Compare subsequent picture as well.
13 | [50584872472 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0023.jpg) | [50585042268 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0028.jpg) | [50585207895 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0033.jpg) | [50585431526 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0036.jpg) | Only short description.
14 | [50584872472 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0034.jpg) | [50585042268 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0039.jpg) | [50585207895 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0044.jpg) | [50585431526 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0047.jpg) | Filed blue sky on both devices. Keyboard clearance verified.
15 | [50584872472 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0001.jpg) | [50585042268 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0001.jpg) | [50585207895 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0001.jpg) | [50585431526 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0001.jpg) | Smaller wordmark. Tablet strips hard to identify.
16 | [50586122186 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0025.jpg) | [50586681274 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0026.jpg) | [50589321919 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0014.jpg) | [50589637045 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0014.jpg) | Back exits on main.
17 | [50584872472 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0029.jpg) | [50585042268 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0034.jpg) | [50589321919 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0018.jpg) | [50589637045 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0019.jpg) | Experiment header has no Contents. About has no Contents.
18 | [50586122186 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0020.jpg) | [50586681274 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0016.jpg) | [50589321919 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0008.jpg) | [50589637045 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0008.jpg) | Closed on both. See 50589915155 step 35 on phone. Law still has inline references.
19 | [50586122186 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0020.jpg) | [50586681274 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0020.jpg) | [50589321919 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0010.jpg) | [50589637045 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0010.jpg) | Candidate shows Law and Talking Machine.
20 | [50584872472 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0019.jpg) | [50585042268 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0022.jpg) | [50585207895 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0006.jpg) | [50585431526 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0006.jpg) | Visible Latest drawings fit. Need complete list.

## Sources and Read next

Before | After
---|---
![50589321919 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0008.jpg) | ![50589637045 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0008.jpg)

## Tablet Back

Before | After
---|---
![50589321919 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0014.jpg) | ![50589637045 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0014.jpg)

## Keyboard clearance

Before | After
---|---
![50585789622 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0012.jpg) | ![50586681274 step 61](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0061.jpg)

## Accessibility size

Before | After
---|---
![50585789622 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0040.jpg) | ![50586681274 step 69](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0069.jpg)

## Canon Back

Before | After
---|---
![50586122186 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0025.jpg) | ![50586681274 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0026.jpg)

## iPad Collection

Before | After
---|---
![Two tiny pictures](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0035.jpg) | ![Four across](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0010.jpg)

## Mirror Search

Phone main | Phone candidate
---|---
![Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0034.jpg) | ![Filed](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0039.jpg)

## 50584511535 iPhone 17 Pro at 4116ea042551d4e5b9ceaf3a38b0f616379b15e8

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50584511535 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584511535-1/0001.jpg) | Open Home offline | Home titles and drawings are paired cleanly. The floating tabs mask the protein title at this offset. | needs work | None
[50584511535 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584511535-1/0002.jpg) | Open Latest | Latest has a whole puzzle and camera. The tabs sit across the next title. | needs work | None
[50584511535 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584511535-1/0003.jpg) | Open menu | Menu has six complete numbered cards in two aligned columns. Search, close and Settings have clear space. | good | None

## 50584872472 iPhone 17 Pro at dd24f6544f494edad6345dde3408429b5d9b3de5

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50584872472 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0001.jpg) | Home | Centred masthead. Floating tabs obscure row nine. | needs work | None
[50584872472 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0002.jpg) | Expand Feel | Read pill sits behind Home tab. | broken | None
[50584872472 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0003.jpg) | Read Feel | Tap shifts the drawing down a row. Still on Home. | broken | None
[50584872472 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0004.jpg) | Reader | Read remains below the tabs after waiting. | broken | None
[50584872472 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0005.jpg) | Swipe up | Last camera row clears tabs after drag. | good | None
[50584872472 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0006.jpg) | Reverse slightly | Small reversal moves rows down a little. | good | None
[50584872472 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0007.jpg) | Contents (target missing) | Still on Home. No Contents here. | needs work | None
[50584872472 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0008.jpg) | Scroll contents | Camera clears the tabs again. | good | None
[50584872472 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0009.jpg) | Return towards first section | Expanded row returns with Read clipped at bottom. | needs work | None
[50584872472 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0010.jpg) | Reopen offline | Home restarts at top with no selection. | good | None
[50584872472 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0011.jpg) | Home | Retapping Home keeps the top stable. | good | None
[50584872472 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0012.jpg) | Search | Empty white field area above keyboard. No map. | needs work | None
[50584872472 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0013.jpg) | Reopen offline | Home resets cleanly. | good | None
[50584872472 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0014.jpg) | Menu (target missing) | Gear at left. No menu in this build. | needs work | None
[50584872472 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0015.jpg) | Settings | Two A buttons give no selected value. | needs work | None
[50584872472 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0016.jpg) | Increase size (target missing) | Same A buttons. No named size. | needs work | None
[50584872472 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0017.jpg) | More settings | Storage and links grouped together. External icon alone beside Send. | needs work | None
[50584872472 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0018.jpg) | Reopen offline | Offline banner and first row return. | good | None
[50584872472 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0019.jpg) | Latest | Cam­era fits. Truck partly under tabs. | needs work | None
[50584872472 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0020.jpg) | Open Law | Law puzzle intact. Back and controls above. | good | None
[50584872472 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0021.jpg) | Share | Share panel has correct article, Copy and Safari. No send. | good | None
[50584872472 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0022.jpg) | Reopen offline | No Continue strip above gallery after Law. | needs work | None
[50584872472 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0023.jpg) | Gallery | Opus 4.8 on blue and red picture. No intro. | needs work | None
[50584872472 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0024.jpg) | Today | Refrigerator Blue left of centre between margins, controls on right. | needs work | None
[50584872472 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0025.jpg) | Next picture (target missing) | Same picture 21. Next target missed. | needs work | None
[50584872472 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0026.jpg) | Close picture | Credit returns on Today after close. | needs work | None
[50584872472 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0027.jpg) | Gallery grid | Tiny credits on several tiles. | needs work | None
[50584872472 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0028.jpg) | Experiments | Fourth experiment under tabs. First three clear. | needs work | None
[50584872472 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0029.jpg) | Mirror Search | Mirror introduction has space around Begin. | good | None
[50584872472 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0030.jpg) | Experiment ready | No shift after wait. | good | None
[50584872472 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0031.jpg) | Begin | Advance and Skip aligned below first prompt. | good | None
[50584872472 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0032.jpg) | Skip | One line shows grey placeholder above File it. | good | None
[50584872472 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0033.jpg) | Type blue sky | After typing the placeholder remains. No keyboard. | broken | None
[50584872472 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50584872472-1/0034.jpg) | File it | Report reads (nothing was written). | broken | None

## 50585042268 iPhone 17 Pro at 4116ea042551d4e5b9ceaf3a38b0f616379b15e8

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50585042268 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0001.jpg) | Home | Compact wordmark and aligned icons. Floating tabs mask lower rows. | needs work | None
[50585042268 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0002.jpg) | Expand Feel | Red essay title clear above companion heading. No Read pill. | good | Title replaces Read
[50585042268 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0003.jpg) | Companion | Camera row clears tabs at bottom. | good | None
[50585042268 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0004.jpg) | Return to title | Essay title stays tappable after scroll back. | good | None
[50585042268 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0005.jpg) | Read Feel | Whole train illustration, two-line title and persistent header. | good | Pinned header
[50585042268 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0006.jpg) | Reader | No movement after wait. | good | None
[50585042268 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0007.jpg) | Swipe up | Quotation below fixed header. Body readable. | good | None
[50585042268 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0008.jpg) | Reverse slightly | Header stays level. Quote shifts down as expected. | good | Removed toggle
[50585042268 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0009.jpg) | Contents | Four sections fit. Current one red and underlined. | good | Current section marked
[50585042268 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0010.jpg) | Scroll contents | List fits so drag cannot prove scrolling. | needs work | None
[50585042268 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0011.jpg) | Return towards first section | Pull down returns to same quotation. | good | None
[50585042268 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0012.jpg) | Reopen offline | Continue Reading now names Feel. | good | Save on open
[50585042268 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0013.jpg) | Home | Same title and progress after Home tap. | good | None
[50585042268 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0014.jpg) | Search | Search shows gallery, essays and five experiment titles above keyboard. | good | Show map
[50585042268 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0015.jpg) | Search ready | Map stays in place. | good | None
[50585042268 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0016.jpg) | Reopen offline | Continue Reading survives offline launch. | good | None
[50585042268 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0017.jpg) | Menu | Six cards complete, close on right. | good | None
[50585042268 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0018.jpg) | Settings | Preview above four choices. Standard selected. | good | Named sizes
[50585042268 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0019.jpg) | Increase size | Large underlined at 120 percent, preview wraps further. | good | Preview scales
[50585042268 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0020.jpg) | More settings | Storage separated from links. Safari notice visible. | good | Grouped links
[50585042268 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0021.jpg) | Reopen offline | Continue strip stays level. | good | None
[50585042268 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0022.jpg) | Latest | Whole puzzle and camera, truck above floating bar. | good | None
[50585042268 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0023.jpg) | Open Law | Law title grows to two lines under full puzzle. | good | None
[50585042268 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0024.jpg) | Share | Share card matches Law. | good | None
[50585042268 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0025.jpg) | Share sheet | Popover stays clear of header. | good | None
[50585042268 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0026.jpg) | Reopen offline | Law replaces Feel before any reading swipe. | good | None
[50585042268 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0027.jpg) | Gallery | Today has no credit and title sits below it. | good | Removed credit
[50585042268 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0028.jpg) | Introduction | Short catalogue paragraph only, full introduction absent. | needs work | Added disclosure
[50585042268 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0029.jpg) | Today | Refrigerator Blue centred. Credit visible in detail. | good | Fixed title position
[50585042268 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0030.jpg) | Next picture | Two-line title centred and arrows stable. Left arrow moved to picture 20. | good | Reserved two lines
[50585042268 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0031.jpg) | Close picture | Open disclosure retained. | good | None
[50585042268 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0032.jpg) | Gallery grid | Grid clean without model labels. | good | Removed credits
[50585042268 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0033.jpg) | Experiments | Fourth row continues behind tabs. | good | None
[50585042268 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0034.jpg) | Mirror Search | Mirror title and Begin fit at 120 percent. | good | None
[50585042268 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0035.jpg) | Experiment ready | Introduction stable after wait. | good | None
[50585042268 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0036.jpg) | Begin | Progress dots crowd right edge. | needs work | None
[50585042268 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0037.jpg) | Skip | Report field and two actions fit. | good | None
[50585042268 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0038.jpg) | Type blue sky | Blue sky visible with caret. Keyboard clips lower edge of File it. | needs work | Preserve web focus
[50585042268 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585042268-1/0039.jpg) | File it | Filed report quotes blue sky. | good | Preserve web focus

## 50585207895 iPad Pro 13-inch (M5) at dd24f6544f494edad6345dde3408429b5d9b3de5

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50585207895 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0001.jpg) | Home | Open Gallery panel left. Nine narrow numbered strips have no visible titles. | needs work | None
[50585207895 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0002.jpg) | Expand Feel (target missing) | Phone band target absent. First panel unchanged. | needs work | None
[50585207895 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0003.jpg) | Read Feel (target missing) | Still on gallery panel. | needs work | None
[50585207895 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0004.jpg) | Reader | Waiting did not open essay. | needs work | None
[50585207895 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0005.jpg) | Reopen offline | Gallery panel returns on restart. | good | None
[50585207895 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0006.jpg) | Latest | Latest has date groups with two columns. | good | None
[50585207895 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0007.jpg) | Open Law | Law opens with left contents and puzzle on right. | good | None
[50585207895 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0008.jpg) | Law ready | No shift while loading. | good | None
[50585207895 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0009.jpg) | Contents | Contents button hides open sidebar. Puzzle moves to centre. | good | None
[50585207895 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0010.jpg) | First contents drag | Inline chapter list comes into view. | good | None
[50585207895 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0011.jpg) | Return to start | Title returns above body. | good | None
[50585207895 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0012.jpg) | Reopen offline | No Continue strip after opening Law. | needs work | None
[50585207895 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0013.jpg) | Latest | Latest returns without New. | good | None
[50585207895 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0014.jpg) | Read law | Sidebar and Law visible again. | good | None
[50585207895 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0015.jpg) | Law ready | Title stays in place. | good | None
[50585207895 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0016.jpg) | Swipe up | Inline contents and sidebar both visible. | good | None
[50585207895 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0017.jpg) | Reverse slightly | Sidebar fixed on slight reversal. | good | None
[50585207895 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0018.jpg) | Rotate to landscapeLeft | Landscape keeps place with generous margins. | good | None
[50585207895 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0019.jpg) | Rotate to portrait | Portrait restores same paragraph. | good | None
[50585207895 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0020.jpg) | Reopen offline | Home columns have no visible resume strip. | needs work | None
[50585207895 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0021.jpg) | Home | Home tap unchanged. | needs work | None
[50585207895 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0022.jpg) | Search | Empty search panel above keyboard. | needs work | None
[50585207895 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0023.jpg) | Search ready | Still blank after wait. | needs work | None
[50585207895 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0024.jpg) | Reopen offline | Home restored. | good | None
[50585207895 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0025.jpg) | Settings | Tiny A buttons lack current size. | needs work | None
[50585207895 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0026.jpg) | More settings | Links and storage together after drag. | needs work | None
[50585207895 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0027.jpg) | Reopen offline | First panel returns. | good | None
[50585207895 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0028.jpg) | Latest | Latest rows visible. | good | None
[50585207895 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0029.jpg) | Open Law | Law reopens near inline contents. | good | None
[50585207895 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0030.jpg) | Share | Share panel anchored on right. | good | None
[50585207895 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0031.jpg) | Share sheet | Share panel stable. | good | None
[50585207895 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0032.jpg) | Reopen offline | Home restored. | good | None
[50585207895 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0033.jpg) | Gallery | First two grid pictures are tiny. Rest of first row blank. Credit on Today. | broken | None
[50585207895 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0034.jpg) | Today | Blue picture fills width with detail controls below. | good | None
[50585207895 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0035.jpg) | Next picture | Picture 20 opens. Arrows remain level. | good | None
[50585207895 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0036.jpg) | Close picture | Two miniature tiles still below Collection. | broken | None
[50585207895 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0037.jpg) | Gallery grid | Grid lower down fills width with tiny credits. | needs work | None
[50585207895 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0038.jpg) | Experiments | Four experiments fully visible. | good | None
[50585207895 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0039.jpg) | Mirror Search | Begin and title clear. | good | None
[50585207895 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0040.jpg) | Experiment ready | Intro stays in place. | good | None
[50585207895 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0041.jpg) | Begin | Advance and Skip have room beside meter. | good | None
[50585207895 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0042.jpg) | Skip | Report field and actions centred in column. | good | None
[50585207895 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0043.jpg) | Type blue sky | Typing leaves placeholder and no keyboard. | broken | None
[50585207895 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585207895-1/0044.jpg) | File it | Filed report says nothing was written. | broken | None

## 50585431526 iPad Pro 13-inch (M5) at 4116ea042551d4e5b9ceaf3a38b0f616379b15e8

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50585431526 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0001.jpg) | Home | Gallery title red. Adjacent strips have no visible numbers or titles. | needs work | None
[50585431526 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0002.jpg) | Expand Feel (target missing) | Phone route did not select a column. | needs work | None
[50585431526 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0003.jpg) | Read Feel (target missing) | Gallery still selected. | needs work | None
[50585431526 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0004.jpg) | Reader | Waiting left first panel open. | needs work | None
[50585431526 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0005.jpg) | Reopen offline | Home stable on restart. | good | None
[50585431526 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0006.jpg) | Latest | Puzzle and camera drawings whole in dated grid. | good | None
[50585431526 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0007.jpg) | Open Law | Legal person marked in red, hero fits. | good | None
[50585431526 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0008.jpg) | Law ready | Sidebar and column stable. | good | None
[50585431526 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0009.jpg) | Contents | Sidebar closed. Law title reflows onto two lines. | good | None
[50585431526 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0010.jpg) | First contents drag | Inline contents list in view. | good | None
[50585431526 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0011.jpg) | Return to start | Hero returns to centre. | good | None
[50585431526 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0012.jpg) | Reopen offline | Continue Reading names Law. | good | None
[50585431526 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0013.jpg) | Latest | Latest remains aligned. | good | None
[50585431526 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0014.jpg) | Read law | Sidebar current item underlined. | good | None
[50585431526 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0015.jpg) | Law ready | No load jump. | good | None
[50585431526 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0016.jpg) | Swipe up | Article moves independently of sidebar. | good | None
[50585431526 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0017.jpg) | Reverse slightly | Header fixed through reversal. | good | None
[50585431526 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0018.jpg) | Rotate to landscapeLeft | Landscape keeps sidebar and paragraph. | good | None
[50585431526 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0019.jpg) | Rotate to portrait | Portrait keeps section in view. | good | None
[50585431526 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0020.jpg) | Reopen offline | Progress line above columns. | good | None
[50585431526 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0021.jpg) | Home | Continue strip stays on Home tap. | good | None
[50585431526 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0022.jpg) | Search | Map visible above keyboard. | good | None
[50585431526 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0023.jpg) | Search ready | All titles fit after wait. | good | None
[50585431526 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0024.jpg) | Reopen offline | Resume strip retained. | good | None
[50585431526 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0025.jpg) | Menu | Three-column menu fits two full rows. | good | None
[50585431526 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0026.jpg) | Settings | Three size choices on first row and one orphan below. | needs work | None
[50585431526 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0027.jpg) | Increase size | Preview enlarges. Extra large alone below. | needs work | None
[50585431526 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0028.jpg) | More settings | Drag misses sheet. Lower links remain hidden. | needs work | None
[50585431526 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0029.jpg) | Reopen offline | Home with progress restored. | good | None
[50585431526 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0030.jpg) | Latest | Latest follows same layout. | good | None
[50585431526 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0031.jpg) | Open Law | Larger text wraps inside reader. | good | None
[50585431526 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0032.jpg) | Share | Share panel sits below right control. | good | None
[50585431526 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0033.jpg) | Share sheet | Share panel stable. | good | None
[50585431526 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0034.jpg) | Reopen offline | Progress still present. | good | None
[50585431526 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0035.jpg) | Gallery | Tiny first two tiles and large gap remain. Today has no credit. | broken | 98c69db. See 50586395471 step 10
[50585431526 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0036.jpg) | Introduction | Short intro fits but miniature row remains. | needs work | 98c69db. See 50586395471 step 10
[50585431526 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0037.jpg) | Today | Picture 21 centred with credit. | good | None
[50585431526 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0038.jpg) | Next picture | Picture 20 centred at same control height. | good | None
[50585431526 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0039.jpg) | Close picture | Return still shows malformed first row. | broken | 98c69db. See 50586395471 step 10
[50585431526 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0040.jpg) | Gallery grid | Later grid clean without credits. | good | None
[50585431526 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0041.jpg) | Experiments | Four full cards in view. | good | None
[50585431526 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0042.jpg) | Mirror Search | Text and Begin have room. | good | None
[50585431526 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0043.jpg) | Experiment ready | Intro stable after pause. | good | None
[50585431526 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0044.jpg) | Begin | Prompt and dots fit. | good | None
[50585431526 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0045.jpg) | Skip | Both report actions fit. | good | None
[50585431526 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0046.jpg) | Type blue sky | Blue sky with caret and unobstructed actions above keyboard. | good | None
[50585431526 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585431526-1/0047.jpg) | File it | Filed report quotes blue sky. | good | None

## 50585789622 iPhone 17 Pro at f2d164e75b4729e5f0d327e6e6ef26d246cc610d

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50585789622 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0001.jpg) | Home | Home offline with all header icons. | good | None
[50585789622 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0002.jpg) | Menu | Six upper tiles align. | good | None
[50585789622 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0003.jpg) | Settings | Preview and four sizes. | good | None
[50585789622 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0004.jpg) | Large | Large highlighted and preview grows. | good | None
[50585789622 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0005.jpg) | Done | Home stable after Done. | good | None
[50585789622 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0006.jpg) | Experiments | First three experiments clear. | good | None
[50585789622 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0007.jpg) | Mirror Search | Mirror introduction readable. | good | None
[50585789622 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0008.jpg) | Experiment ready | No movement while waiting. | good | None
[50585789622 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0009.jpg) | Begin | Dots now inset on right. | good | f2d164e shrinks meter
[50585789622 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0010.jpg) | Skip | Both actions fit before typing. | good | None
[50585789622 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0011.jpg) | Type blue sky | Blue sky typed. File it still cut at bottom. | needs work | None
[50585789622 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0012.jpg) | Check keyboard | Clip persists after wait. | needs work | 80b5c5f verified at 50586681274 step 61
[50585789622 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0013.jpg) | File it | Filed text is correct. | good | None
[50585789622 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0014.jpg) | Rotate to landscapeLeft | Landscape shows first report. | good | None
[50585789622 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0015.jpg) | Rotate to portrait | Portrait shows both reports. | good | None
[50585789622 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0016.jpg) | Reopen offline | Home restored offline. | good | None
[50585789622 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0017.jpg) | Search | Map ready. | good | None
[50585789622 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0018.jpg) | Type toddler | Toddler returns eight hits. | good | None
[50585789622 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0019.jpg) | Hits for toddler | Hits stable after pause. | good | None
[50585789622 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0020.jpg) | Done | Home returns. | good | None
[50585789622 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0021.jpg) | Search | Previous query retained. | good | None
[50585789622 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0022.jpg) | Type camera | Test appended camera to toddler. | needs work | None
[50585789622 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0023.jpg) | Hits for camera | No results for compound word. | needs work | None
[50585789622 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0024.jpg) | Done | Home stable. | good | None
[50585789622 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0025.jpg) | Search | Previous query retained. | good | None
[50585789622 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0026.jpg) | Type shirt | Test appended shirt. | needs work | None
[50585789622 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0027.jpg) | Hits for shirt | Compound word has no hit. | needs work | None
[50585789622 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0028.jpg) | Done | Home returns. | good | None
[50585789622 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0029.jpg) | Search | Compound query retained. | good | None
[50585789622 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0030.jpg) | Type zzyyqq | Nonsense suffix appended. | needs work | None
[50585789622 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0031.jpg) | Hits for zzyyqq | No match message readable. | good | None
[50585789622 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0032.jpg) | Done | Home stable. | good | None
[50585789622 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0033.jpg) | Dark mode | Paper stays white with dark system setting. | needs work | None
[50585789622 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0034.jpg) | Smallest | Small labels fit. | good | None
[50585789622 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0035.jpg) | Rotate to landscapeLeft | Landscape split. Tabs overlap introduction. | needs work | None
[50585789622 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0036.jpg) | Rotate to portrait | Portrait list restored. | good | None
[50585789622 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0037.jpg) | Largest | Offline banner dominates upper third. | needs work | None
[50585789622 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0038.jpg) | Menu | Full site map wraps beside Settings. | needs work | None
[50585789622 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0039.jpg) | Settings | Large preview readable but long. | good | None
[50585789622 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0040.jpg) | Swipe up | Standard awkwardly split in selected capsule. | broken | b46728f verified at 50586681274 step 69
[50585789622 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0041.jpg) | Swipe up | Storage readable. Keep faint offline. | good | None
[50585789622 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0042.jpg) | Rotate to landscapeLeft | Landscape shows storage. | good | None
[50585789622 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0043.jpg) | Rotate to portrait | Rotation loses place, returns to split Standard. | needs work | None
[50585789622 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0044.jpg) | Light mode | Same split after light setting. | needs work | None
[50585789622 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50585789622-1/0045.jpg) | Reopen offline | Large banner persists on relaunch. | needs work | None

## 50586122186 iPhone 17 Pro at dd24f6544f494edad6345dde3408429b5d9b3de5

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50586122186 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0001.jpg) | Home | Numbered Home visible. | good | None
[50586122186 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0002.jpg) | Launch offline for 2a | Home during offline launch. | good | None
[50586122186 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0003.jpg) | Read 2a | Full train drawing and large title. | good | None
[50586122186 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0004.jpg) | Contents | Half sheet with four sections. | good | None
[50586122186 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0005.jpg) | First Contents drag | Drag expands sheet with blank lower half. | needs work | None
[50586122186 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0006.jpg) | Return to start | Drag shrinks sheet again. | needs work | None
[50586122186 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0007.jpg) | Launch offline for 2a | Home returns. | good | None
[50586122186 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0008.jpg) | Read 2a | Hero stable. | good | None
[50586122186 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0009.jpg) | Read down | Opening paragraphs legible. | good | None
[50586122186 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0010.jpg) | Reverse slightly | Small reversal retains controls in this pair. | good | None
[50586122186 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0011.jpg) | Fast swipe | Memory diagram fits width. | good | None
[50586122186 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0012.jpg) | Fast swipe | Portrait quotation inset cleanly. | good | None
[50586122186 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0013.jpg) | Fast swipe | Social stories heading readable. | good | None
[50586122186 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0014.jpg) | Fast swipe | Evidence section wraps cleanly. | good | None
[50586122186 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0015.jpg) | Fast swipe | Venn diagram fits. | good | None
[50586122186 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0016.jpg) | Fast swipe | Dense sources through 22. No next pair. | needs work | None
[50586122186 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0017.jpg) | Fast swipe | Same final citation. | needs work | None
[50586122186 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0018.jpg) | Fast swipe | Same end position. | needs work | None
[50586122186 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0019.jpg) | Fast swipe | Same sources after swipe. | needs work | None
[50586122186 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0020.jpg) | End of essay | End unchanged after waiting. | needs work | None
[50586122186 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0021.jpg) | Launch offline for 7 | Home between essays. | good | None
[50586122186 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0022.jpg) | Read 7 | Canon header, chairs and introduction fit. | good | None
[50586122186 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0023.jpg) | Read down | Exhalation cover and scores above second book. | good | None
[50586122186 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0024.jpg) | Exhalation | Floating card. Large cover pushes description below fold. | needs work | None
[50586122186 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0025.jpg) | Back | Back exits to Home instead of restoring book list. | broken | None
[50586122186 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0026.jpg) | Reopen offline | Canon progress on Home. | good | None
[50586122186 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0027.jpg) | Settings | Settings links clear. | good | None
[50586122186 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0028.jpg) | About | Old About copy above globe. No Contents. | needs work | None
[50586122186 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586122186-1/0029.jpg) | About text | Old copy stable after wait. | needs work | None

## 50586395471 iPad Pro 13-inch (M5) at b46728fc623f28732207f286e075325c334a51c9

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50586395471 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0001.jpg) | Home | Gallery panel open, slivers on right. | good | None
[50586395471 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0002.jpg) | Open second column | Train illustration and companion visible together. | good | None
[50586395471 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0003.jpg) | Read title | Feel opens with four sidebar choices. | good | None
[50586395471 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0004.jpg) | Check essay | Red current chapter stays level. | good | None
[50586395471 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0005.jpg) | Reopen offline | Resume visible for Feel. | good | None
[50586395471 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0006.jpg) | Menu | Menu opens in three columns. | good | None
[50586395471 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0007.jpg) | Settings | Four sizes balanced in two rows. | good | b46728f two columns
[50586395471 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0008.jpg) | Scroll settings | All lower links including Safari notice fit. | good | None
[50586395471 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0009.jpg) | Done | Done restores columns. | good | None
[50586395471 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0010.jpg) | Gallery | Four equal-height tiles fill first row. | good | 98c69db resets lazy grid
[50586395471 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0011.jpg) | First collection row | No shrink after wait. | good | None
[50586395471 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0012.jpg) | Rotate to landscapeLeft | Landscape sidebar and five tiles fit. | good | None
[50586395471 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0013.jpg) | Rotate to portrait (not completed) | Portrait restored despite session timeout. | needs work | None
[50586395471 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0014.jpg) | Today (not completed) | Picture visible despite timeout. | needs work | None
[50586395471 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0015.jpg) | Rotate to landscapeLeft (not completed) | Landscape title centred despite timeout. | needs work | None
[50586395471 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0016.jpg) | Rotate to portrait (not completed) | Sideways capture, orientation timing inconclusive. | needs work | None
[50586395471 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0017.jpg) | Close picture (not completed) | Gallery restored but session delayed. | needs work | None
[50586395471 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0018.jpg) | Swipe up (not completed) | Grid did not move. | needs work | None
[50586395471 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0019.jpg) | Reopen offline | Home restored after relaunch. | good | None
[50586395471 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0020.jpg) | Latest | Latest has two even columns. | good | None
[50586395471 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0021.jpg) | Rotate to landscapeLeft | Sidebar appears. Drawings still fit. | good | None
[50586395471 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0022.jpg) | Rotate to portrait | Portrait reinstates top tabs. | good | None
[50586395471 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0023.jpg) | Experiments (not completed) | Cards visible despite timeout. | needs work | None
[50586395471 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0024.jpg) | Rotate to landscapeLeft (not completed) | Sidebar left and landscape cards visible despite timeout. | needs work | None
[50586395471 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0025.jpg) | Rotate to portrait (not completed) | Portrait capture sideways. | needs work | None
[50586395471 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0026.jpg) | Reopen offline | Resume strip visible. | good | None
[50586395471 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0027.jpg) | Search | Map above keyboard. | good | None
[50586395471 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0028.jpg) | Type toddler | Toddler returns eight results. | good | None
[50586395471 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0029.jpg) | Hits for toddler | Same hits after pause. | good | None
[50586395471 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0030.jpg) | Done | Home restored. | good | None
[50586395471 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0031.jpg) | Search | Previous hits retained. | good | None
[50586395471 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0032.jpg) | Type camera | Script appended camera. | needs work | None
[50586395471 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0033.jpg) | Hits for camera | No compound hits. | needs work | None
[50586395471 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0034.jpg) | Done | Done restores Home. | good | None
[50586395471 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0035.jpg) | Search | Retains compound word. | good | None
[50586395471 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0036.jpg) | Type shirt | Script appended shirt. | needs work | None
[50586395471 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0037.jpg) | Hits for shirt | No compound hits. | needs work | None
[50586395471 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0038.jpg) | Done | Home restored. | good | None
[50586395471 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0039.jpg) | Search | Previous text retained. | good | None
[50586395471 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0040.jpg) | Type zzyyqq | Long compound term still fits. | needs work | None
[50586395471 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0041.jpg) | Hits for zzyyqq | No match message readable. | good | None
[50586395471 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0042.jpg) | Done | Home restored. | good | None
[50586395471 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0043.jpg) | Dark mode | White paper despite system dark. | needs work | None
[50586395471 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0044.jpg) | Smallest | Small Home labels fit. | good | None
[50586395471 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0045.jpg) | Rotate to landscapeLeft | Simulator launcher at session deadline. Cannot infer crash. | broken | None
[50586395471 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0046.jpg) | Rotate to portrait (not completed) | Launcher persists. | broken | None
[50586395471 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0047.jpg) | Largest | System background only. | broken | None
[50586395471 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0048.jpg) | Menu (target missing) | No menu because app absent. | broken | None
[50586395471 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0049.jpg) | Settings (target missing) | No settings because app absent. | broken | None
[50586395471 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0050.jpg) | Swipe up (not completed) | Launcher unchanged. | broken | None
[50586395471 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0051.jpg) | Swipe up (not completed) | Launcher unchanged. | broken | None
[50586395471 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586395471-1/0052.jpg) | Rotate to landscapeLeft (not completed) | Session expired. No app visible. | broken | None

## 50586681274 iPhone 17 Pro at 80b5c5f22c05334c53b8afa90780e17f4230e5ca

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50586681274 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0001.jpg) | Home | Home strips aligned. | good | None
[50586681274 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0002.jpg) | Launch offline for 2a | Home between launches. | good | None
[50586681274 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0003.jpg) | Read 2a | Feel opens with full train. | good | None
[50586681274 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0004.jpg) | Contents | Full-height sheet, first chapter red. | good | None
[50586681274 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0005.jpg) | First Contents drag | Four rows fit without scroll. | good | None
[50586681274 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0006.jpg) | Return to start | Dismiss returns to top. | good | None
[50586681274 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0007.jpg) | Launch offline for 2a | Resume visible for Feel. | good | None
[50586681274 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0008.jpg) | Read 2a | Train and title stable. | good | None
[50586681274 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0009.jpg) | Read down | Quotation under fixed bar. | good | None
[50586681274 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0010.jpg) | Reverse slightly | Bar stable during reversal. | good | None
[50586681274 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0011.jpg) | Fast swipe | Time diagram fits. | good | None
[50586681274 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0012.jpg) | Fast swipe | Two portrait quotations inset. | good | None
[50586681274 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0013.jpg) | Fast swipe | Palisade text wraps cleanly. | good | None
[50586681274 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0014.jpg) | Fast swipe | Chapter IV starts clear of header. | good | None
[50586681274 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0015.jpg) | Fast swipe | Buddhaghosa inset portrait clear. | good | None
[50586681274 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0016.jpg) | Fast swipe | Sources still fully expanded. | needs work | None
[50586681274 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0017.jpg) | Fast swipe | Two drawings above Copy link and Share. | good | None
[50586681274 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0018.jpg) | Fast swipe | Footer stable after swipe. | good | None
[50586681274 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0019.jpg) | Fast swipe | Footer unchanged. | good | None
[50586681274 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0020.jpg) | End of essay | Law and Talking Machine both fit. | good | None
[50586681274 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0021.jpg) | Share options (target missing) | Share disclosure still closed. Missed target. | needs work | None
[50586681274 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0022.jpg) | Launch offline for 7 | Home returns. | good | None
[50586681274 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0023.jpg) | Read 7 | Canon heading, paired chairs and explanation. | good | None
[50586681274 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0024.jpg) | Read down | Rank one title partly beneath Fiction heading. | needs work | None
[50586681274 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0025.jpg) | Exhalation | Compact book and visible description. | good | None
[50586681274 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0026.jpg) | Back | Back restores same book. Top of title still partly covered. | needs work | None
[50586681274 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0027.jpg) | Reopen offline | Canon progress strip appears. | good | None
[50586681274 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0028.jpg) | Menu | Tiles align. | good | None
[50586681274 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0029.jpg) | Settings | Size grid aligned. | good | None
[50586681274 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0030.jpg) | About | Older About copy above globe. | needs work | None
[50586681274 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0031.jpg) | About text | No Contents. About copy needs refresh. | needs work | None
[50586681274 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0032.jpg) | Back | Back restores Settings. | good | None
[50586681274 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0033.jpg) | Privacy (target missing) | Privacy below fold. Target missed. | needs work | None
[50586681274 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0034.jpg) | Privacy text | Still Settings. | needs work | None
[50586681274 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0035.jpg) | Reopen offline | Canon resume preserved. | good | None
[50586681274 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0036.jpg) | Search | Map above keyboard. | good | None
[50586681274 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0037.jpg) | Type toddler | Toddler matches title. | good | None
[50586681274 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0038.jpg) | Hits for toddler | Eight hits persist. | good | None
[50586681274 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0039.jpg) | Clear | Clear restores map. | good | None
[50586681274 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0040.jpg) | Type camera | Camera brings LoRA page. | good | None
[50586681274 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0041.jpg) | Hits for camera | Seventeen results remain. | good | None
[50586681274 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0042.jpg) | Clear | Clear restores titles. | good | None
[50586681274 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0043.jpg) | Type shirt | Shirt brings folding page. | good | None
[50586681274 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0044.jpg) | Hits for shirt | Chapter list stable above keyboard. | good | None
[50586681274 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0045.jpg) | Clear | Map restored. | good | None
[50586681274 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0046.jpg) | Type zzyyqq | No result notice. | good | None
[50586681274 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0047.jpg) | Hits for zzyyqq | No stale results remain. | good | None
[50586681274 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0048.jpg) | Rotate to landscapeLeft | Landscape shows message above keyboard. | good | None
[50586681274 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0049.jpg) | Rotate to portrait | Portrait retains query. | good | None
[50586681274 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0050.jpg) | Reopen offline | Offline Home returns. | good | None
[50586681274 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0051.jpg) | Menu | Menu shows six tiles fully. | good | None
[50586681274 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0052.jpg) | Settings | Two even rows. | good | None
[50586681274 step 53](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0053.jpg) | Large | Large 120 percent selected. | good | None
[50586681274 step 54](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0054.jpg) | Done | Home stable. | good | None
[50586681274 step 55](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0055.jpg) | Experiments | Cards fit. | good | None
[50586681274 step 56](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0056.jpg) | Mirror Search | Intro clear. | good | None
[50586681274 step 57](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0057.jpg) | Experiment ready | Begin stable. | good | None
[50586681274 step 58](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0058.jpg) | Begin | Dots inset. | good | None
[50586681274 step 59](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0059.jpg) | Skip | Blank field visible. | good | None
[50586681274 step 60](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0060.jpg) | Type blue sky | Blue sky typed. Whole button now clear. | good | 80b5c5f reveals full action
[50586681274 step 61](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0061.jpg) | Check keyboard | Both actions remain clear of toolbar. | good | 80b5c5f reveals full action
[50586681274 step 62](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0062.jpg) | File it | Filed text correct. | good | None
[50586681274 step 63](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0063.jpg) | Rotate to landscapeLeft | Wide report readable. | good | None
[50586681274 step 64](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0064.jpg) | Rotate to portrait | Both reports visible. | good | None
[50586681274 step 65](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0065.jpg) | Reopen offline | Canon strip retained. | good | None
[50586681274 step 66](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0066.jpg) | Largest | Offline notice and progress consume most of screen. | needs work | None
[50586681274 step 67](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0067.jpg) | Menu | Full site map wraps. | needs work | None
[50586681274 step 68](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0068.jpg) | Settings | Preview fills height. | good | None
[50586681274 step 69](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50586681274-1/0069.jpg) | Swipe up | Standard 100 percent fits one line. | good | b46728f single column

## 50588855262 iPhone 17 Pro at 80b5c5f22c05334c53b8afa90780e17f4230e5ca

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50588855262 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0001.jpg) | Home | Home list under offline strip. | good | None
[50588855262 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0002.jpg) | Launch offline for human-or-machine | Home persists at relaunch. | good | None
[50588855262 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0003.jpg) | Read human-or-machine | Human and Machine choices visible above 0/10 strip. | good | None
[50588855262 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0004.jpg) | Read down | Cards three and four aligned. | good | None
[50588855262 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0005.jpg) | Read down | Seven and eight still aligned. | good | None
[50588855262 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0006.jpg) | Read down | Tenth card above experiment links. | good | None
[50588855262 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0007.jpg) | Read down | No choice registered. Still at foot. | needs work | None
[50588855262 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0008.jpg) | Rotate to landscapeLeft | Nine and ten side by side. | good | None
[50588855262 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0009.jpg) | Rotate to portrait | Portrait returns to seven and eight. | needs work | None
[50588855262 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0010.jpg) | Read explanation | End again without a vote. | needs work | None
[50588855262 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0011.jpg) | Launch offline for grammar-trap | Home opens offline. | good | None
[50588855262 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0012.jpg) | Read grammar-trap | Red It just clears bottom. | good | None
[50588855262 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0013.jpg) | Read down | Two underlined pronouns and portrait. | good | None
[50588855262 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0014.jpg) | Read down | Explanation fits. | good | None
[50588855262 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0015.jpg) | Read down | Quote fits its box. | good | None
[50588855262 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0016.jpg) | Read down | Possibility Two and Neither one wins legible. | good | None
[50588855262 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0017.jpg) | Rotate to landscapeLeft | Neither one wins fits wide. | good | None
[50588855262 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0018.jpg) | Rotate to portrait | Same section retained. | good | None
[50588855262 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0019.jpg) | Read explanation | Three cards and Back link. | good | None
[50588855262 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0020.jpg) | Launch offline for stitched-movie | Home list loads. | good | None
[50588855262 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0021.jpg) | Read stitched-movie | Movie title and contents visible. | good | None
[50588855262 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0022.jpg) | Read down | Parts I and II visible. | good | None
[50588855262 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0023.jpg) | Read down | Bookcase and table above Start. | good | None
[50588855262 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0024.jpg) | Try stitched-movie | Pause and Swap controls with intended blank interval. | good | None
[50588855262 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0025.jpg) | Observe change | Room returns during flicker. | good | None
[50588855262 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0026.jpg) | Pause | Resume appears with room. | good | None
[50588855262 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0027.jpg) | Rotate to landscapeLeft | Paused controls and timer clear in landscape. | good | None
[50588855262 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0028.jpg) | Rotate to portrait | Room and Resume remain above second section. | good | None
[50588855262 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0029.jpg) | Read explanation | Mirror exercise inset fits. | good | None
[50588855262 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0030.jpg) | Launch offline for where-the-light-begins | Offline list restored. | good | None
[50588855262 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0031.jpg) | Read where-the-light-begins | Light title and instructions fit. | good | None
[50588855262 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0032.jpg) | Read down | Fish through stone visible but marker not placed. | needs work | None
[50588855262 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0033.jpg) | Read down | Skipped chart to evidence boxes. | needs work | None
[50588855262 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0034.jpg) | Read down | Three cards and return link. | good | None
[50588855262 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0035.jpg) | Read down | Footer unchanged, marker interaction missed. | needs work | None
[50588855262 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0036.jpg) | Rotate to landscapeLeft | Two columns of evidence fit. | good | None
[50588855262 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0037.jpg) | Rotate to portrait | Evidence above three cards. | good | None
[50588855262 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0038.jpg) | Read explanation | Back link clear below cards. | good | None
[50588855262 step 39](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0039.jpg) | Reopen offline | Offline list with floating tabs. | good | None
[50588855262 step 40](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0040.jpg) | Latest | Law, camera and shirt under month labels. | good | None
[50588855262 step 41](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0041.jpg) | Rotate to landscapeLeft | Law in left card, horizontal tabs at bottom. | good | None
[50588855262 step 42](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0042.jpg) | Rotate to portrait | Original Latest order restored. | good | None
[50588855262 step 43](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0043.jpg) | Gallery | Refrigerator Blue above Collection. | good | None
[50588855262 step 44](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0044.jpg) | Rotate to landscapeLeft | Tabs obscure lower edge of artwork. | needs work | None
[50588855262 step 45](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0045.jpg) | Rotate to portrait | Full blue and red square again. | good | None
[50588855262 step 46](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0046.jpg) | Open picture | Picture 21 with centred title and arrows. | good | None
[50588855262 step 47](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0047.jpg) | Rotate to landscapeLeft | Picture left, title and controls right. | good | None
[50588855262 step 48](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0048.jpg) | Rotate to portrait | 21 of 99 and both arrows remain. | good | None
[50588855262 step 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0049.jpg) | Close picture | Gallery returns to same painting. | good | None
[50588855262 step 50](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0050.jpg) | Experiments | Essay card then numbered experiments. | good | None
[50588855262 step 51](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0051.jpg) | Rotate to landscapeLeft | Wide essay card, tabs over lower border. | good | None
[50588855262 step 52](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50588855262-1/0052.jpg) | Rotate to portrait | Cards restored in original order. | good | None

## 50589321919 iPad Pro 13-inch (M5) at dd24f6544f494edad6345dde3408429b5d9b3de5

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50589321919 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0001.jpg) | Home | Gallery expanded, nine narrow strips. | good | None
[50589321919 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0002.jpg) | Open second column | Train scene expands beside first strip. | good | None
[50589321919 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0003.jpg) | Launch offline for 2a | Gallery returns while launch settles. | good | None
[50589321919 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0004.jpg) | Read 2a | Full train scene and four Contents links. | good | None
[50589321919 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0005.jpg) | Read on | Small drawings within prose clear of sidebar. | good | None
[50589321919 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0006.jpg) | Read on | Chapter IV starts below rule. | good | None
[50589321919 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0007.jpg) | Read on | Sources already open beneath quotation. | needs work | None
[50589321919 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0008.jpg) | Read on | Dense citations fill reading column. | needs work | None
[50589321919 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0009.jpg) | Read on | Still at citation list. | needs work | None
[50589321919 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0010.jpg) | Closing material | No next cards at bottom. | needs work | None
[50589321919 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0011.jpg) | Launch offline for 7 | Gallery visible before Canon. | good | None
[50589321919 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0012.jpg) | Read 7 | Top Shelf and first cover fully visible. | good | None
[50589321919 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0013.jpg) | Exhalation | Exhalation details with close at upper right. | good | None
[50589321919 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0014.jpg) | Back | Back exits to Gallery instead of list. | broken | None
[50589321919 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0015.jpg) | Reopen offline | Gallery stays open offline. | good | None
[50589321919 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0016.jpg) | Settings | Small settings panel with A controls. | good | None
[50589321919 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0017.jpg) | About | About squeezed to left, most of page empty. | needs work | None
[50589321919 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589321919-1/0018.jpg) | About text | No reflow after settling. | needs work | None

## 50589637045 iPad Pro 13-inch (M5) at e64f40f0928c50eab9153594f8fe8c496f4f7479

Picture | Step | Observation | Verdict | Change
---|---|---|---|---
[50589637045 step 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0001.jpg) | Home | Gallery red title, adjacent slivers lack clear identifiers. | needs work | None
[50589637045 step 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0002.jpg) | Open second column | Train expands with red essay and companion titles. | good | None
[50589637045 step 3](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0003.jpg) | Launch offline for 2a | Gallery briefly reappears before the essay. | good | None
[50589637045 step 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0004.jpg) | Read 2a | Whole train drawing beside highlighted first chapter. | good | None
[50589637045 step 5](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0005.jpg) | Read on | Second link red by quote and portraits. | good | None
[50589637045 step 6](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0006.jpg) | Read on | Third link red by quotation. | good | None
[50589637045 step 7](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0007.jpg) | Read on | Fourth link red, Sources closed. | good | None
[50589637045 step 8](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0008.jpg) | Read on | Two illustrations below folded Sources. | good | e64f40f folds Sources
[50589637045 step 9](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0009.jpg) | Read on | Footer retains both links, Copy link and Share. | good | None
[50589637045 step 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0010.jpg) | Closing material | No jump after settling. | good | None
[50589637045 step 11](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0011.jpg) | Launch offline for 7 | Home briefly visible. | good | None
[50589637045 step 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0012.jpg) | Read 7 | First cover and Fiction heading clear. | good | None
[50589637045 step 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0013.jpg) | Exhalation | Detail has text but no book cover in left column. | needs work | None
[50589637045 step 14](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0014.jpg) | Back | Same Top Shelf and Exhalation card restored. | good | Back closes details
[50589637045 step 15](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0015.jpg) | Reopen offline | Continue Reading names Canon above Gallery. | good | None
[50589637045 step 16](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0016.jpg) | Menu | Three columns of menu cards. | good | None
[50589637045 step 17](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0017.jpg) | Settings | Size pairs aligned, lower rows below fold. | good | None
[50589637045 step 18](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0018.jpg) | About | Article still fills only left side. | needs work | None
[50589637045 step 19](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0019.jpg) | About text | Blank right side persists. | needs work | 84d524d centres About, awaiting check
[50589637045 step 20](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0020.jpg) | Reopen offline | Canon progress preserved offline. | good | None
[50589637045 step 21](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0021.jpg) | Search | Map and keyboard both visible. | good | None
[50589637045 step 22](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0022.jpg) | Type toddler | Toddler results begin with matching essay. | good | None
[50589637045 step 23](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0023.jpg) | Hits for toddler | Eight matches remain visible. | good | None
[50589637045 step 24](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0024.jpg) | Clear | Clearing restores map. | good | None
[50589637045 step 25](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0025.jpg) | Type camera | Camera gives LoRA and Gallery. | good | None
[50589637045 step 26](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0026.jpg) | Hits for camera | Seventeen matches stable. | good | None
[50589637045 step 27](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0027.jpg) | Clear | Clear returns to map. | good | None
[50589637045 step 28](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0028.jpg) | Type shirt | Shirt finds folding essay and section names. | good | None
[50589637045 step 29](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0029.jpg) | Hits for shirt | Twenty-one results persist. | good | None
[50589637045 step 30](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0030.jpg) | Clear | Empty field shows map again. | good | None
[50589637045 step 31](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0031.jpg) | Type zzyyqq | No matches message beneath nonsense word. | good | None
[50589637045 step 32](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0032.jpg) | Hits for zzyyqq | Message persists above keyboard. | good | None
[50589637045 step 33](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0033.jpg) | Reopen offline | Continue Reading unchanged. | good | None
[50589637045 step 34](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0034.jpg) | Menu | Menu top strip and cards align. | good | None
[50589637045 step 35](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0035.jpg) | Settings | Four sizes aligned in two rows. | good | None
[50589637045 step 36](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0036.jpg) | Scroll lower links | About, message and privacy all visible. | good | None
[50589637045 step 37](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0037.jpg) | Privacy | Scales centred over Privacy Policy. | good | None
[50589637045 step 38](https://raw.githubusercontent.com/pundirp/artificialminds-app/astra/shots/50589637045-1/0038.jpg) | Policy ready | Same scales and two-column policy text. | good | None
