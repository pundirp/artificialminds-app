# WALK-22: the slow looks

## Job 1. The logo and the Home tab

**Yes, this mend may go into the app.** Home came to its top after every tap I made on the logo and, on a phone, after every tap on the Home tab, as long as I did not turn the device in that half second. I found two faults beside it. Both are older than the mend, and both can wait.

I built main at `4a9df21c`, and `035b44c8` before it. I built build 67 (`78078c6f`) for comparison. I walked them in the Simulator with iOS 27.3 on iPhone SE, iPhone 17 Pro Max, the iPhone Duo closed and open, and iPad mini. No real device was here. A small library ran beside the unchanged app and wrote down where Home's list stood at every picture of the screen. I repaired nothing.

### Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | Home stands at its foot after the logo when the device is turned while the list is still on its way up. It stays there after the turn back. The Home tab can end the same way, at the open card. | iPhone 17 Pro Max with the logo. iPhone SE and iPhone 17 Pro Max with the tab | Scroll down, open a low card, tap the logo, turn the phone within the first half second | Logo: iPhone 17 Pro Max 5 of 8, iPhone SE 0 of 8, closed Duo 0 of 4, iPad mini 0 of 4, Duo opened or closed on the way 0 of 5. Tab, turned after 0.1 s: iPhone SE 1 of 4, iPhone 17 Pro Max 1 of 4, closed Duo 0 of 4 | [Pro Max, wrong and right](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/home-turn-max.jpg) | Can wait. Build 67 has it too, on more devices |
| 2 | A tap on the Home tab does nothing when Home is already in front. The logo goes to the top there. | iPad mini on its side and upright, and the open Duo. By the code also a phone on its side | Scroll Home down, tap Home in the bar or the side bar | iPad mini 46 of 46, the open Duo 4 of 4 | [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/home-tab-mini.jpg) | Can wait. Build 67 does the same |

By the code, for fault 1: the turn makes a new list while the old one is still moving. The end of the way is then never told, so the app still holds the card that it noted on the way, and the new list goes to that card. For fault 2: the layout with the article beside the list answers the logo alone (`HomeSplit` in `App/Home/HomeView.swift`).

### What I tried

| What I did | How often | What I saw |
|---|---|---|
| Scrolled Home down, opened a low card, tapped the logo 0.3, 0.5 and 2 s after the tap on the card (`4a9df21c`) | 30 each on iPhone SE, iPhone 17 Pro Max, the closed Duo and iPad mini on its side, 26 on the open Duo | At the top in one movement, 146 of 146 |
| The same with the Home tab | 30 each on iPhone SE, iPhone 17 Pro Max and the closed Duo | At the top in one movement, 90 of 90 |
| Tapped the logo or the Home tab at the same moment as the card, 1 or 2 thousandths of a second after it | 40 with the logo and 40 with the tab on iPhone SE, iPhone 17 Pro Max and the closed Duo, on `4a9df21c` and once more on `035b44c8`. 12 with the logo on iPad mini upright | At the top, 492 of 492 |
| The same on `035b44c8` after 0.3, 0.5 and 2 s | 30 with the logo and 30 with the tab on iPhone SE, iPhone 17 Pro Max and the closed Duo, 30 with the logo on iPad mini on its side | At the top, 210 of 210 |
| Opened the article from a low card, then tapped the logo in the article after 0.3, 0.8 and 2 s | `035b44c8`: 12 each on iPhone SE, iPhone 17 Pro Max and the closed Duo. `4a9df21c`: 9 each on these and iPad mini | Home stands at its top |
| Scrolled with a finger after it, tapped the status bar, pulled the list past its top, opened a card | 4 on iPhone SE and 4 on iPhone 17 Pro Max | No jump. The list comes back from the pull, and the card opens at its place, 8 of 8 |
| Put a finger on the list 0.25, 0.35 and 0.45 s after the tap | 7 each on iPhone SE, iPhone 17 Pro Max, the closed Duo and iPad mini | The list stops within one picture and stays with the finger |
| Went to the Home Screen 0.35 to 1 s after the tap, ended the app, opened it again | 21 on iPhone SE, iPhone 17 Pro Max and the Duo | Right, 21 of 21. After the logo Home is at its top with the card closed. After the tab it is at its top with the card open |
| Made the text larger while the list was moving | 4 on iPhone SE, 4 on iPhone 17 Pro Max | At the top, 8 of 8 |
| Reduce Motion on | `4a9df21c`: 6 with the logo on iPhone SE, iPhone 17 Pro Max and iPad mini, 6 with the tab on the two phones, 3 out of an article on each of the 3 | Home stands at its top at once, with no movement |
| Took the first tap on a card right after a start, 0 to 1.5 s after Home showed | 12 on iPhone SE, 12 on iPhone 17 Pro Max | The card opens, 24 of 24. Build 67 the same, 24 of 24. I could not bring back the tap that Claude saw fail after a start |
| Took the first tap on a card after a turn | 8 on iPhone SE, 8 on iPhone 17 Pro Max | After 0.6 and 1.2 s the card opens, 8 of 8. After 0.1 and 0.3 s it does not, 8 of 8: the screen is still turning, and iOS gives the app no touch. Build 67 is the same, 8 of 8 and 8 of 8. This may be what Claude saw after a turn |

### Does it look as before?

Yes. [The two builds beside each other](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/home-curves.jpg): the logo takes 0.68 s in both, the tab takes 0.30 s in both, and the curve is the same. What the mend changes is the end.

| Build 67 in the same test | How often it went wrong |
|---|---|
| Home tab 0.3 or 0.5 s after the tap on a card: the list goes up and comes back down to the card | 22 of 22 on iPhone SE, iPhone 17 Pro Max and the closed Duo |
| Logo 0.3, 0.5 or 2 s after the tap on a card: the list stops half way | 1 of 24 |
| Logo, then a turn | iPhone SE 4 of 8, iPhone 17 Pro Max 4 of 8, closed Duo 1 of 4, Duo opened or closed on the way 2 of 5 |
| Home tab, then a turn | iPhone SE 4 of 4, iPhone 17 Pro Max 4 of 4, closed Duo 4 of 4 |

### What I could not see

- 120 pictures a second. The Simulator draws 60.
- VoiceOver's own scroll with three fingers. The Simulator has no VoiceOver.
- A real hand, and a real hinge. I folded the Duo with the Simulator's own fold.
- Taps between 0.02 and 0.27 s after the tap on the card. The test tool cannot send two taps so close together.
- A scroll wheel and a key while the list is moving. The tool sends the wheel about a second too late, and my key press opened "Latest", as it should.

## Job 2. VoiceOver in an appendix

**The frames stand about 22 points too low in one start of three, in the app and in Safari alike. VoiceOver's double tap still opens the named row every time.** The cause sits in iOS. After a scroll by finger it sometimes takes the whole page as 1.001 times as tall.

The Simulator has no VoiceOver to switch on. I read the frames that iOS hands to VoiceOver, drew them on the picture, and sent the same press that a double tap sends.

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | The frames of the four rows stand 21.5 to 22.5 points too low, almost half a row. Who moves a finger over the screen with VoiceOver hears the row above the one they touch when the finger is in the upper half of a row. A swipe from row to row and a double tap work. | "Same Camera, New Lens" in the app and in Safari, iPhone SE and iPhone 17 Pro Max. "A Likely Story" in both, 27 to 30 points too low | Open the article, scroll to the appendix with the finger | In the app: iPhone SE 4 of 20 starts, iPhone 17 Pro Max 8 of 16. In Safari on the live page: iPhone SE 4 of 5, iPhone 17 Pro Max 1 of 5 | [In the app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/rows-off.jpg), [in Safari](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/rows-safari.jpg), [A Likely Story](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/rows-likely.jpg) | Can wait |

### The three questions

1. **Which part opens?** The named one, 50 of 50 presses in the app and 30 of 30 in Safari. The frame stands over the lower half of its own row and the upper half of the next.
2. **Safari and A Likely Story?** Yes in Safari, 5 of 10 on the live page. Yes in "A Likely Story" too: in Safari on the live page 3 of 6 on iPhone 17 Pro Max and 4 of 6 on iPhone SE, in the app 4 of 7 starts on iPhone 17 Pro Max, 0 of 6 on iPhone SE and 0 of 1 on the closed Duo. There the error is larger than half a row: a finger on the middle of the frame of "Sources" opened "Timeline", 3 of 3 times.
3. **From which heading on?** From none. The places are off from the very top of the page, and the error grows evenly with the way down: 2 points at 2,000, 8 at 8,000, 14 at 13,000 and 22 at the rows. I measured 81 pieces of text, and all lie on one straight line with a slope of 0.00100. The frames are 1.001 times as high, too.

### The cause

Claude's guess does not hold. I watched every heading, paragraph, picture and row of the page from its first second on. The appendix folds itself up at the start, and apart from that no line changed its height. The page kept its full height, its own zoom stayed at exactly 1, and so did the app's. The fonts had arrived before I measured.

- With the page at its top the places are right, 72 of 72 looks.
- After a jump by the page's own script they are right, 20 of 20.
- After a scroll by finger they can be wrong. I flicked through the article and looked after each flick: wrong after 14 of 24 flicks on iPhone SE and 14 of 24 on iPhone 17 Pro Max. When the finger stayed down at the end of its way it was wrong 4 of 12 times. On the closed Duo it was right 30 of 30 times.
- It does not heal while the page rests: 4 seconds later it was still wrong, 32 of 32. A scroll of 300 points by the page's own script put it right, 6 of 6. It can also change when a part of the appendix is opened and closed, 4 of 9 on iPhone 17 Pro Max.

So neither the app nor the page causes it. An idea for Astra, which I did not try as a mend: a very small scroll by script after the finger's scroll has ended might put the frames right.

## Job 3. The search test that lost the app

**All 27 rounds passed, and the app never ended in the middle of one.** So I have no reason to show for the lost app of run 53000864087.

- I played `SpokenTests/testSearchSaysHowManyResultsItFound` on main `98d64d3d`, nine times on each of three iPad Pro 13-inch in the Simulator with iOS 27.3, side by side on the owner's Mac.
- Each round said "52 results" once and opened the article of the result. The article showed within 1.5 seconds.
- The system's log was recorded for every iPad. I looked in it for a reason whenever a round failed, and no round failed. Its last lines show only the test's own program ending of its own will.
- The run is 53064729362 on the branch `fable/app-1231-m46-duet-spoken`. That branch is for this test alone and must not be merged.

In the full run many more simulators worked at the same time. I did not try the test under that load. If the app is lost again, the same branch shows the system's reason in the log of the job.

## Job 4. The website

Another session does this whole job, the question about the Menu on iPhone SE included. Its answer comes in [WALK-22-WEBSITE.md](WALK-22-WEBSITE.md) in this folder.

## Job 5. The new icon

**The face is clear in every setting I tried, and the brain is gone everywhere I looked.** One small fault: thin cut lines at the edge of the icon. The branch `fable/gloss-icon-rim-1231-m59` already mends it.

I looked at main `4a9df21c` on iPhone 17 Pro Max, iPad mini and the open Duo, and at the branch (`cd6aa4a2`) on the first two.

| | What | Where | How often | Picture | |
|---|---|---|---|---|---|
| 1 | The red shell ends a little inside the icon's own shape on all four sides. Close up, a thin dark line and a light line run along each side and stop with a small step near the corners. At the icon's real size I see it as a slightly uneven edge. In the larger drawing on the branch the lines and the steps are gone. | Default and dark, on iPhone 17 Pro Max and iPad mini | In every picture | [Main and the branch side by side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/icon-edge.jpg) | Can wait, but the mend is there |

| What I looked at | Where | What I saw |
|---|---|---|
| Dark | iPhone 17 Pro Max, iPad mini | The same red set with the same face as in default |
| Clear, light and dark | The same, dark on the phone alone | The eyes are white, and the wallpaper shows through the set. The face is clear |
| Tinted blue, tinted green on dark, tinted grey on light and dark | The same | [The eyes are the brightest part, and the face is clear in all of them](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/icon-colours.jpg) |
| Home Screen of the open Duo | The open Duo | The new icon in default. I did not try the other styles there |
| Settings, the list of apps and the app's own page | All three | The new icon, no brain |
| App Switcher | iPhone 17 Pro Max, iPad mini | The new icon, no brain |
| Spotlight, the app and its articles | iPhone 17 Pro Max, iPad mini | The new icon, no brain |
| The list for adding a widget | iPhone 17 Pro Max, iPad mini | The new icon, no brain |

What I could not see: the light that moves along the edge when the device is tilted, because the Simulator has no tilt. "At arm's length" is my guess from pictures at real size. Please look at both on a real iPhone and iPad.
