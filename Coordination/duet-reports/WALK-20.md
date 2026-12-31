**Yes, this build may become the one for Apple, as far as I can see. The five new things work. I found two small faults, and both can wait.**

# WALK-20: what is new in build 67 (`78078c6f`)

I built the app from that commit and walked it in the Simulator with iOS 27.3: iPhone SE, iPhone 17 Pro Max, iPhone Duo closed, iPad mini and, for the window of an iPad and the Menu, iPad Pro 13-inch. The site's copy stood at `2c2e358`. No real device was here. I repaired nothing.

## Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | The page jumps up and down after the turn. The box first stands right. About a quarter of a second later it slides under the top bar, and then it comes back. It is away for 0.15 to 0.5 seconds. With four lines in it the whole box is gone for that time. | The Mirror Search, step 7, on iPhone SE. iPhone 17 Pro Max, the Duo and iPad mini stand still | Tap the box, turn the phone to its side and back, touch nothing. | 30 of 30, with the empty box, one line and four lines | [Four moments after one turn](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-20/1-jump-se.jpg) | Can wait |
| 2 | The place in an article is lost when the app ends while it still stands in front and the page has just been scrolled. The article opens again at the top, or at an older place. I know no way for a reader to end the app like this: over the App Switcher and over the Home Screen the place is kept. It can happen when the app crashes. By the code, the place is told only when the page stands still. It is written at most every 2 seconds, and once more when the app has left the screen. | Every article I tried, on iPhone SE, iPhone 17 Pro Max, the Duo and iPad mini | Open "Same Camera, New Lens", flick six times, end the app from the computer within 2 seconds, open it again. | 68 of 68. After 3 seconds of rest the place is kept, 4 of 4. It is lost too when the app ends within about 1.5 seconds after it left the screen, 4 of 4 | [Before the end, and opened again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-20/2-place-front.jpg) | Can wait |

## Ideas, no faults

- **The page stands higher after a turn than it has to.** [On iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-20/3-higher.jpg) the box ends about 245 points higher than before the turn, and the question above it goes behind the top bar, although there is room under the buttons for all of it. On iPhone 17 Pro Max the question goes too.
- **Four lines on a phone or iPad on its side.** After the turn the box shows its first line while the cursor stands in the fourth. The next letter brings the cursor's line into sight. I saw it on iPhone 17 Pro Max, the Duo and iPad mini. It belongs to fault 3 of WALK-18.
- **The first quarter second after "Load more".** A finger that scrolls in that moment does not move the Menu. Half a second after the press it does.
- **The very end of an article.** Who has scrolled down to "Share this article" and quits finds the article open at its appendix, about half a screen higher. The app counts the end of the article's own text as the place, so I take this as meant.

## What I tried

### Job 1, point 1: the box on step 7 after a turn

| What I did | How often | What I saw |
|---|---|---|
| Turned to its side and back with the keyboard up, then touched nothing. Box empty, with one line, with four lines | 10 turns each on iPhone SE, iPhone 17 Pro Max, the Duo and iPad mini | The box and both buttons stand in sight within two seconds, 120 of 120. Fault 1 is the way there on iPhone SE |
| Watched the film after the turn | All turns on iPhone SE, iPhone 17 Pro Max and iPad mini. The Duo in quick pictures, 3 times | Steady, apart from iPhone SE |
| Turned there and back within a second | 3 on each of the 4 | Right, 12 of 12 |
| Turned back and moved the page by hand at once | iPhone SE, iPhone 17 Pro Max, iPad mini | The page stays where the hand put it, 3 of 3 |
| Turned back and typed a letter at once | 2 on each of the 4 | Right, 8 of 8 |
| Made the app's window narrow, wide, low and full again with the cursor in the box and one line written | 6 sizes each on iPad mini and iPad Pro 13-inch | [The box stands in sight with the cursor in it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-20/4-window-ipad.jpg) 12 of 12, and the next letter goes into it |

### Job 1, point 2: "Load more" in the Menu

| What I did | How often | What I saw |
|---|---|---|
| Two presses, 0.2, 0.4 and 0.6 seconds apart | 9 on each of the 4 devices | No article opens, 36 of 36 |
| Four presses within 0.6 seconds | Once on each | No article opens |
| One press on a new card after 0.85 seconds | 8 | The card does not take it yet |
| One press on a new card after 0.95, 1.0 and 1.1 seconds | 28 | It opens the card under the finger the first time, 28 of 28 |
| "Load more", then Close after 0.3 seconds, the Menu again, a card | 2 on each | The card opens, 8 of 8 |
| VoiceOver: its own press on "Load more", then its own press on the new card "A Likely Story" | iPad mini and iPad Pro 13-inch, once each | The card opens. VoiceOver lists all twelve articles and all five experiments after "Load more", also on iPhone SE |

### Job 1, point 3: the place in an article

| What I did | How often | What I saw |
|---|---|---|
| Three to twelve quick flicks, then the app ended 0 to 2 seconds later while it still stood in front. The camera essay | 32 on the 4 devices | It opens at the top or at an older place, 32 of 32 |
| The same in eight other articles: A Likely Story, Artificial Minds and the Law, A Talking Machine of Your Own, Who Learns Faster, The AI-Future Canon, Your Order Is on the Truck, Folding a Protein, Who Killed Aldous Finch? | 36 on the 4 devices | The same, 36 of 36 |
| Flicks, then the App Switcher while the page still moved, then the card thrown up. Camera essay and A Likely Story | 4 on iPhone 17 Pro Max | [It opens at the place](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-20/5-app-switcher.jpg), 4 of 4 |
| Flicks, 3 seconds of rest, then ended while it stood in front | 4 | It opens at the place, 4 of 4 |
| Flicks, then the Home Screen or another app within 1.5 seconds, then ended when the app was away for more than 1.5 seconds. The camera essay and six others | 32: 7 on iPhone SE, 8 on iPhone 17 Pro Max, 11 on iPad mini, 6 on the Duo | It opens at the place where the page was when I left, 32 of 32 |
| The same, but ended within 1.5 seconds after I left | 1 on iPad mini, 3 on the Duo | It opens at the top, 4 of 4 |

### Job 2: the five experiments

| What I did | How often | What I saw |
|---|---|---|
| All five from Start to the last page, calmly | Once each on iPhone SE and iPad mini | All reach their end. Every press counted, and the scores are the ones I played for |
| All five again, each button pressed as soon as it stood there | Once each on iPhone SE and iPad mini | The same. The only press that did nothing is the second tap in The Mirror Search, which you know |
| Looked for grey buttons and empty places | Every page of the calm round | The answer not chosen in Human or Machine? is the only grey button. I found no empty place that looks like a mistake |
| Black buttons, on film | Start, Next, See results, Next picture, Go to part 2 and "What does this mean?" on both devices | The black turns to grey under the finger, before the page changes |
| "Share this article" at the end of the camera essay, on film | 3 each on iPhone SE and iPad mini | The letters draw together 0.1 to 0.2 seconds before the sheet comes, 6 of 6 |
| The new heads | Both devices | iPad mini says "Card 2 of 8" at the left. iPhone SE says "Who wrote this? Card 1 of 8" on the first card, and the row of numbers above tells the rest. The clock and "Picture 1 of 3" stand in one type |

## What I could not test

- A real iPhone or iPad. How long the box is away in fault 1 can differ there.
- The film of the Duo. The Simulator does not film it, so I took quick pictures.
- The App Switcher on iPhone SE, the Duo and iPad mini. On iPad mini my finger did not throw the card far enough.
- The press on "Load more" and "Sources" at the end of an article, on film. I filmed the black buttons and "Share this article".
- VoiceOver's voice. I read the list of its stops and used its own press.
- An iPad window that stands so low that the keyboard covers part of it. In my tries the window ended above the keyboard. My tries with the empty box and with four lines failed because my finger missed the box in a window that stood in the middle of the screen.
