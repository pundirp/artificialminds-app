# WALK-22: the slow looks

## Job 1. The logo and the Home tab

**Yes, this mend may go into the app.** Home came to its top after every tap I made on the logo and, on a phone, after every tap on the Home tab, as long as I did not turn the device in that half second. I found two faults beside it. Both are older than the mend, and both can wait.

I built main at `4a9df21c`, and `035b44c8` before it. I built build 67 (`78078c6f`) for comparison. I walked them in the Simulator with iOS 27.3 on iPhone SE, iPhone 17 Pro Max, the iPhone Duo closed and open, and iPad mini. No real device was here. A small library ran beside the unchanged app and wrote down where Home's list stood at every picture of the screen. I repaired nothing.

### Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | Home stands at its foot after the logo when the device is turned while the list is still on its way up. It stays there after the turn back. The Home tab can end the same way, at the open card. | iPhone 17 Pro Max with the logo. iPhone SE and iPhone 17 Pro Max with the tab | Scroll down, open a low card, tap the logo, turn the phone within the first half second | Logo: iPhone 17 Pro Max 5 of 8, iPhone SE 0 of 8, closed Duo 0 of 4, iPad mini 0 of 4, Duo opened or closed on the way 0 of 5. Tab, turned after 0.1 s: iPhone SE 1 of 4, iPhone 17 Pro Max 1 of 4, closed Duo 0 of 4 | [Pro Max, wrong and right](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/home-turn-max.jpg) | Can wait. Build 67 has it too, on more devices |
| 2 | A tap on the Home tab does nothing when Home is already in front. The logo goes to the top there. | iPad mini on its side and upright, and the open Duo. By the code also a phone on its side | Scroll Home down, tap Home in the bar or the side bar | iPad mini 42 of 42, the open Duo 4 of 4 | [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22/home-tab-mini.jpg) | Can wait. Build 67 does the same |

By the code, for fault 1: the turn makes a new list while the old one is still moving. The end of the way is then never told, so the app still holds the card that it noted on the way, and the new list goes to that card. For fault 2: the layout with the article beside the list answers the logo alone (`HomeSplit` in `App/Home/HomeView.swift`).

### What I tried

| What I did | How often | What I saw |
|---|---|---|
| Scrolled Home down, opened a low card, tapped the logo 0.3, 0.5 and 2 s after the tap on the card (`4a9df21c`) | 30 each on iPhone SE, iPhone 17 Pro Max, the closed Duo and iPad mini on its side, 26 on the open Duo | At the top in one movement, 146 of 146 |
| The same with the Home tab | 30 each on iPhone SE, iPhone 17 Pro Max and the closed Duo | At the top in one movement, 90 of 90 |
| Tapped the logo or the Home tab at the same moment as the card, 2 thousandths of a second after it (`035b44c8`) | 40 with the logo and 40 with the tab, each on iPhone SE, iPhone 17 Pro Max and the closed Duo | At the top, 240 of 240 |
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

## Jobs 2, 3 and 5

They are still running. Job 4 is in WALK-22-WEBSITE.md.
