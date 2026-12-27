53556c3c is ready for App Review: no, 1 fault. It shows only when an iPad reader puts the app in a small window.

I am still walking. This is the report after the first two jobs; the later jobs are added as they end.

I walk `main` at `53556c3c` on 27 December 2026, on simulators. I made the build myself from that commit. Both cures hold. The eleven steps of the review notes work on an upright iPad Pro 13 and iPad mini. Two sentences of step 3 describe the iPhone and are not true on an iPad.

## The faults

**1. In half of an iPad's screen, an essay's back arrow lies under the window's own buttons, and two taps on it close the app.** The app's fault. I would mend it before review.
Devices: iPad Pro 13 and iPad mini, both on iOS 27.3. Steps: put the app in the left half of the screen, open Search, type "memory" and open the third result. The system draws its three window dots (close, minimise, arrange) at the top left of every window, on the exact place of the app's back arrow. Tap the arrow: the page stays, and the dots grow. Tap the same place again: the red dot is now there, and the app closes. The part of the app's name that still shows beside the dots leads to Home. The page that the reader came from can no longer be reached by a button. [Both iPads: a tab, the essay, and the essay after one tap](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/window-back-arrow.jpg).
On Home, Latest, Gallery, Experiments and over the Menu the same dots cover the first letters of "Artificial Minds", in every window narrower than about 700 points: [half of the screen](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/window-dots-half.jpg), [the dots opened](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/window-dots-open.jpg). In a wide window the dots stand in the row of tabs and cover nothing.
Windows are how a new iPad on iOS 27 is set, so a reader meets this without looking for it. The app fills the screen when a reviewer first opens it, and none of the eleven steps needs a window. A reviewer meets the fault only after making the window smaller. The cure I would try is to start the top bar to the right of the dots: the code has no line yet that asks iOS where they are.

## The two cures

1. **Home remembers its top after a tap on the clock: yes.** I scrolled Home down to the last articles, tapped the clock, closed the app and opened it, and did it once more with a turn to the side and back. Home stood at its top each time. A place further down is still kept at the next start. [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/clock-se.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/clock-pro.jpg). On an upright iPad Home does not scroll, so there is nothing to forget.
2. **A turned Gallery keeps the reader's row: yes.** I turned each device to both sides, one, three and nine screens down, and then closed and opened the app. The same row stood at the top every time. [Folded iPhone Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/gallery-duo.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/gallery-se.jpg), [iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-8/gallery-ipad.jpg).

## The eleven steps on two iPads

Each step ran on a fresh install.

| Step | iPad Pro 13, upright | iPad mini, upright | On its side | The words on an iPad |
|---|---|---|---|---|
| 1. Offline | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/ipad/004-r1-essay-open.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/mini/004-r1-essay-open.jpg) | to come | fit |
| 2. Home | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/ipad/012-r2-band.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/mini/012-r2-band.jpg) | to come | fit. The card opens beside the list |
| 3. Reader | [holds in part](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/ipad/020-r3-down-2.jpg) | [holds in part](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/mini/020-r3-down-2.jpg) | to come | **do not fit**, see below |
| 4. Share | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/ipad/005-r4-share.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/mini/005-r4-share.jpg) | to come | fit |
| 5. Menu | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/ipad/016-r5-all-001.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/mini/016-r5-all-001.jpg) | to come | fit |
| 6. Settings | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/ipad/023-r6-settings.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-2/mini/023-r6-settings.jpg) | to come | fit |
| 7. Search | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-3/ipad/003-r7-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-3/mini/003-r7-typed.jpg) | to come | fit |
| 8. Gallery | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-3/ipad/010-r8-note.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-3/mini/010-r8-note.jpg) | to come | fit |
| 9. Experiments | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52139034271/round-1/ipad/008-l9-marker.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52139034271/round-1/mini/008-l9-marker.jpg) | to come | fit, see below |
| 10. Widget | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-4/ipad/014-r10-on-screen.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-4/mini/014-r10-on-screen.jpg) | not asked | "tap Edit" is a button with a paintbrush and no word |
| 11. Spotlight | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-4/ipad/018-r11-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-4/mini/018-r11-typed.jpg) | not asked | fit |

**Step 3.** "The top bar slides away as you scroll down and returns as you scroll up." On an iPad the bar stays. "The list button opens Contents." On an iPad Contents is open from the start, as a column at the left, so [the first tap closes it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/ipad/022-r3-contents.jpg) and [the second opens it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52136041862/round-1/ipad/023-r3-contents-again.jpg). The swipe from the left edge and the back arrow work as written. A reviewer on an iPad could take the first two for faults. I suggest these words: "On iPhone the top bar slides away as you scroll down and returns as you scroll up. The list button opens and closes Contents; on iPad, Contents is open at the start."

**Step 9.** The line moves when the finger starts on its red handle, and the marker moves too. A finger that starts on the dotted line itself scrolls the page, on both iPads. A reviewer who takes the line by its middle sees nothing move. "Drag the red handle of the line" would be safer.

**Step 10.** On iOS 27.3 the button that the step calls Edit shows a paintbrush, on iPhone and on iPad. "Tap the paintbrush (Edit), then Add Widget" would fit both.
