**Not finished yet: jobs 1 and 2 of six are walked. Nothing that I found so far holds build 66.** The first line says yes or no when all six jobs are done.

# WALK-18: the whole app, build 66 (`e26bbc9c`)

I built the app from that commit and walked it in the Simulator with iOS 27.3: iPhone SE, iPhone 17 Pro Max, iPhone Duo closed and open, iPad mini upright and on its side. The site's copy stood at `e2a408eb`. No real device was here.

## Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | The first half of a sentence stands behind the top bar. "Your line is empty. Write a few words, or press Keep it to myself." shows from "words" on. | iPhone SE, The Mirror Search, step 7. It is whole on iPhone 17 Pro Max and iPad mini. | Come to step 7, leave the field empty, press "See both lines". | 4 of 4 | [SE and Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/1-empty-line-se.jpg) | Can wait |
| 2 | With the keyboard up, the field goes out of sight when the phone is turned. On iPhone SE it stands behind the keyboard's bar. On the closed Duo it stands above the top bar after turning back, with white room under it. The next letter brings it back. | iPhone SE and iPhone Duo, The Mirror Search, step 7. iPhone 17 Pro Max keeps it in sight. | On step 7 type a few words, turn the phone to its side, turn it back. | 3 of 3 on each | [SE, then the Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/2-turned-keyboard.jpg) | Can wait |
| 3 | A finger held for a second on a heading of the appendix, or on "Load more", marks the word under it in red, with two handles. The mark stays when the finger is gone. The buttons of the experiments do not do this. | The end of an article, iPhone 17 Pro Max and iPhone Duo | Open "Your Order Is on the Truck", go to its end, hold "Sources" for a second, let go. | 7 of 7 | [Sources and Load more](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/3-held-button.jpg) | Can wait |

## What I tried

### Job 1: the five new experiments

| What the brief asks | How often | What I saw |
|---|---|---|
| Careful, first screen to last | All five on 4 devices, and on the open Duo and the iPad mini on its side | Every screen says what to do, no word is cut, every button is in reach |
| Fast and careless | 27 kinds of clumsy finger on each of 4 devices | Two quick taps count once. A scroll that begins on a button presses nothing. Two fingers zoom the page and bring it back |
| Turned in the middle and at the end | 14 turns on each of 4 devices | Every page keeps its step and its answers |
| Another app, the lock, the Home Screen | 15 times on each of 4 devices | Every experiment stands as it was left. [The Stitched Movie pauses by itself](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/left-and-back.jpg) and waits for a tap |
| The system ends the page | 6 times on 3 devices | The page comes back by itself at its first screen |
| The system ends the app | 9 times on 3 devices | The same experiment is open again, at its first screen |
| No connection from the start | All five on iPhone SE and the Duo | All open and run to the end |
| Connection lost in the middle | Twice on the Duo | They go on |
| Back, the X, the edge swipe, Escape | 11 ways out on each of 4 devices | Back shows the earlier step with the old answer in its red ring. Each way out leads to [the essay at the same line](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/ways-back.jpg), or to the list of the tab |
| The movements on iPhone SE | Filmed: 6 answers, 3 cards | [They run at 60 pictures a second](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/moves-se.jpg) |
| The keyboard on step 7 | 5 lines each on iPhone SE, Pro Max and iPad mini | [One line, four lines and emoji](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/keyboard-se.jpg) stay in sight, and the box stops at 140 letters. Faults 1 and 2 are the exceptions |
| The Stitched Movie | iPhone 17 Pro Max and iPad mini | Pause holds the picture and the clock. The blinks are 0.53 seconds apart and even, also on iPhone SE |
| Larger text | xxxLarge and the largest accessibility size on iPhone SE, a middle accessibility size on Pro Max | [Every word is whole and every button can be reached](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/large-text-se.jpg). In Human or Machine? the two answers then stand under the edge of iPhone SE's screen, one scroll away |

### Job 2: the experiment cards (iPad and iPhone SE still to come)

| What the brief asks | How often | What I saw |
|---|---|---|
| Three and two on iPhone | iPhone 17 Pro Max, the Duo, upright and on its side | Right in Contents and in the Menu |
| Each card opens its own experiment | 26 cards: from Contents, and from the Menu over Home, Latest, the gallery, an essay, a page from Search and About | 26 of 26 |
| The way back | The X, the swipe and Escape | Each leads to the place where I had been, at the same line |
| Larger text | xxxLarge, a middle and the largest accessibility size, on 2 phones | Cards up to xxxLarge, plain rows above it, every name whole |
| Clumsy taps | Two quick taps, two cards at once, a scroll that begins on a card, a finger that slides off | One experiment opens, or none |
| VoiceOver | Contents and the Menu on Pro Max | It finds name and number of all five |
