**No.** Nothing here has to be mended before the app takes these pages in.

# WALK-19: the buttons that answer, and the marker of Still Point

The marker is right in real Safari on the Mac. It stood exactly under the mouse in each of more than 11,000 drawn pictures I measured, and every drag ended on the picture where the hand let go. I could not make it "janky" with the main button alone. The second mouse button is the one thing that stops it, and that is fault 4.

I walked the pages at `4792923`. The live site and that commit were the same on every page I walked, 15 files compared from the phones and 11 from the Mac. The Macs were GitHub's, with Safari 27.0.1 and Safari 27.2, and their mouse and keys were sent by the system as a hand would send them. Those Macs opened the commit's own copy of the pages, because Safari there asks for a permission that nobody could give. The phones and the iPad were simulators with iOS 27.3 and the live site: iPhone SE, iPhone 17 Pro Max, iPhone Duo closed and open, iPad mini.

## Faults, the worst first

| | What | Where | How often | Picture | Before the app? |
|---|---|---|---|---|---|
| 1 | A second quick press opens a book nobody chose. The links Fiction and Nonfiction at the top jump down to the list, and the second press falls on the card that now lies there. Load more had the same fault until this morning. | AI-Future Canon, the two links under the title. Safari on the Mac, iPhone SE, closed Duo, iPad mini | With the mouse 4 of 4 for a double and a triple click. By finger 12 of 12 when the second tap comes 0.35 or 0.5 seconds later, and 0 of 6 at 0.2 seconds | [Right after one, and the book after two](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/canon-second-tap.jpg) | Can wait |
| 2 | A finger held for a second on the share icon marks the magnifying glass and the share icon in blue, with two handles. The panel does not open, and the mark stays when the finger is gone. The buttons mended this morning do not do this, but this one was left out. | The bar at the top, on Artificial Minds and the Law. The same bar stands on every page. iPhone SE, closed Duo, iPad mini | 11 of 11 | [All three](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/share-icon-held.jpg) | Can wait |
| 3 | A second tap on Humanize falls on the text that has just come. After 0.35 seconds the page zooms in, after 0.5 seconds the new text unfolds. | A Likely Story, iPhone SE and closed Duo. iPad mini is right, 3 of 3 | 4 of 4 at 0.35 and 0.5 seconds, 0 of 2 at 0.2 seconds | [One tap's result, zoomed, unfolded](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/humanize-second-tap.jpg) | Can wait |
| 4 | The second mouse button in the middle of a drag opens Safari's own menu, and the marker stops. It stays black where it was, also after the main button is let go. When the menu is shut, the view goes to the picture where the marker stopped, and the next drag is right. | Still Point, one picture large, Safari 27.0.1 and 27.2 on the Mac | 22 of 22 | [The menu over Safari](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/second-button-menu.jpg). The page is white in that picture, see the end of this report | Can wait |

## Job 1: the marker of Still Point

| What the brief asks | How often | What came out |
|---|---|---|
| Small window, 760 points wide | 32 drags in Safari 27.0.1, and 32 in Safari 27.2 on a Mac with macOS 26.7 | 64 right |
| Full width, 1024 points and 1728 points | 32 drags each | 64 right |
| By finger on iPhone SE, iPhone 17 Pro Max, the closed and the open Duo, iPad mini, upright and on its side | 127 drags, about a quarter of them past an end | 127 right. [Four of them](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/marker-finger-max.jpg) |
| The device turned with the finger down | 9 turns: iPhone SE 2, Pro Max 3, closed Duo 1, iPad mini 3 | The marker goes to where the finger then is, near the end of the line. Picture, name, number and marker fit, and the next drag is right. [Before, during and after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/marker-turned.jpg) |
| Another window, another app, a notification, Command and Tab, in the middle of a drag | 6, 6, 6 and 3 times | 21 of 21 right. The marker stays in the hand, and it follows the next move |
| The second mouse button in the middle of a drag | 22 times | The marker stops 22 times. Fault 4 |
| An arrow key right after a drag, 0.02 to 0.9 seconds later | 48 times | 48 right |
| A drag right after an arrow key, 0.02 to 0.9 seconds later | 48 times | 48 right. I never met the known slip of one to four pictures |
| Five quick arrow keys, then a press on the marker | 48 times | 48 right |
| A two-finger scroll beside the marker and on its line, sent as wheel events | 10 scrolls of 30 events | Nothing moves and the view stays open. A scroll in the middle of a drag does no harm, 3 of 3 |
| A plain press on the empty ground | 3 places, twice each | It closes the view. A drag that begins or ends there does not |

Each set of 32 on the Mac held slow and fast drags, a few pictures and the whole way, past both ends, up over the picture, and down, up, left and right out of the window with the button let go outside. They began on the middle of the marker, on its four edges and up to 12 points beside it, on picture 1, on picture 50 and on picture 99. A drag past an end stayed at picture 1 or 99 and never closed the view. The pause between two drawn pictures stayed under 34 thousandths of a second in 127 of the 128 drags, and was once 61. When a window or another app came to the front it was once 128.

After each round I compared the picture, its name, its number and the place of the marker with the site's own list. They fit every time.

## Job 2: the black buttons on the Mac

| What the brief asks | How often | What came out |
|---|---|---|
| The mouse on a black button | All 18 black presses of the five experiments | Seen 18 of 18. The face goes from almost black to dark grey, and the letters grow bolder |
| The press, with care | 18 presses | Seen 18 of 18, within 15 thousandths of a second. It showed for 7 to 10 drawn pictures before the screen changed. The screen changed after 0.13 to 0.18 seconds, and once after 0.38 |
| The press, as fast as the page takes it | 25 presses, plus 18 in a round that never waited | All 25 counted at the first press. In the other round 17 of 18 were seen before the screen changed |
| A button that comes up under the resting mouse | Every black button of the round with care | It shows the mouse with the next small move |
| A double click and a triple click at every black button | All five experiments, once each | No screen is skipped. Each walk ends on the same last screen as the walk with care |
| Tab, Enter and Space alone | All five from Start to the last screen, once with Enter and once with Space | Every button is reached and shows its ring. The press is seen 36 of 36 times, and the screen changes after 0.13 to 0.18 seconds |
| Reduce Motion on | 18 presses | The face does not move. The screen changes after about 0.11 seconds |
| The last button of each experiment | 5 | Four open the next experiment, the last leads back to the essay at the same place |

Safari on the Mac reaches links and buttons only with Option and Tab, unless its own setting is on. When Option is still held while Enter goes down, the page acts at once and no press is seen. That is as the page's own rule has it.

## Job 3: the five experiments on phones

| What the brief asks | How often | What came out |
|---|---|---|
| Start to the last screen | All five on iPhone SE, the closed Duo and iPad mini, once each | Every screen says what to do, and every button can be reached |
| Grey buttons | Every screen | None but the answer that was not chosen in Human or Machine? With Reduce Motion there is also "Changing", which you know |
| "Who wrote this? Card 1 of 8" | All eight cards on three devices | On iPad mini it is there on card 1, and "Card 2 of 8" stands at the left from then on. On iPhone SE and the Duo the row of numbers stands there |
| The clock and "Picture 1 of 3" | Three devices | Same type as "Part 1 of 2" |
| Back from each screen | The Mirror Search 6 times on each device, The Stitched Movie 4 times, and Safari's own Back from the last screens | The Mirror Search shows the step before with the old answer in its red ring. In The Stitched Movie Back leads to the picture before, and its clock starts again |
| "Another hint" right after the first hint | Once on each device, and once more with Reduce Motion | It works. The button is away for a second, then it comes back as "Another hint" |
| "Show the other version" with Reduce Motion right after a new picture | Twice on each device | It works 6 of 6 times |

Pictures: [cards 1 and 2 on iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/card-1-and-2.jpg), [the hint on iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/hint-button-away.jpg), [the second part of The Stitched Movie](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/movie-part-2.jpg).

## Job 4: the same button on the other pages

On the Mac, with the mouse. Each line was one press, two quick presses and three quick presses, each from a fresh page.

| Button | Where | What came out |
|---|---|---|
| Load more at the end | A Likely Story, A Talking Machine of Your Own, Who Killed Aldous Finch?, AI-Future Canon | 12 of 12 right. The seven other articles come once, and no quick second or third press opens one |
| Load more in the menu | The same four | 12 of 12 right, the same way |
| Share this article at the end, and the share icon in the bar | The same four | 24 of 24 right. One press opens the panel, the second closes it, the third opens it |
| Experiments in the menu | The same four | 12 of 12 right. It opens, closes and opens |
| Humanize | A Likely Story | By mouse one press counts once, 2 of 2. By finger see fault 3 |
| "The whole page at full size" and its Close | A Talking Machine of Your Own | 6 of 6 right |
| Copy link | Who Killed Aldous Finch?, which has no button of its own | 3 of 3 right |
| Fiction, Nonfiction, and "See the full ranking as a table" | AI-Future Canon, over The Next 50 | 9 of 9 right |
| Fiction and Nonfiction, the two links at the top | AI-Future Canon | One press is right, 2 of 2. Two or three quick presses open a book nobody chose, 4 of 4. Fault 1 |

## Job 5: this morning's repairs, by finger

| What the brief asks | How often | What came out |
|---|---|---|
| Next picture and a second tap, 0.3 to 0.9 seconds later | 10 times each on iPhone SE, the closed Duo and iPad mini | 30 of 30 harmless. The next picture stays as it is |
| Show me and a second tap | 10 times each on the same three | 30 of 30 harmless |
| Does the second without the button feel like a fault? | [Pictures of both moments](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/film-button-away.jpg) | No. The new picture draws the eye, and the button is back before one looks for it |
| The Mirror Search at my own pace | 6 answers on each device | 18 of 18 count |
| The Mirror Search as fast as one can read | All six answers, one every 1.6, 1.4, 1.3, 1.2, 1.1, 1.0, 0.9 and 0.8 seconds, on each device | No press is lost at 1.2 seconds a step or slower. iPad mini loses one of six at 1.1, the Duo loses one of six at 1.0, iPhone SE loses two of six at 0.8. Reading a question takes longer than that |
| A second tap on the same place in The Mirror Search | 0.3 to 1.1 seconds later, 11 times on each device | It does not count until 1.05 seconds on any of them. At 1.1 it counts on iPhone SE and the Duo |
| Load more at the end of an article, two taps | 0.3 to 0.9 seconds apart, on three devices | 19 of 19 harmless |
| Load more in the menu, two taps | 0.3 to 0.9 seconds apart, on three devices | 31 of 31 harmless |
| One honest press on a new card, as soon as possible | 1.0 seconds after the first tap and later, 9 times at the end of an article and 10 times in the menu | 19 of 19 open the card. So the wait is one second, counted from the first tap |
| A finger held for a second on Experiments and on Load more in the menu | 4 times each on three devices | 24 of 24 right: no word is marked, and the button acts when the finger goes |
| Held on Load more at the end of an article | iPhone SE 6, Duo 5, iPad mini 2 | 13 of 13 right |
| Held on Share this article at the end | Duo 3, iPad mini 3 | 6 of 6 right. On iPhone SE my finger did not reach it |
| Held on Sources | iPhone SE 3, Duo 2, iPad mini 1 | 6 of 6 right |
| Held on a state of the map of the law | 8 times on the map itself, 11 times on the small tiles | 19 of 19 right, and the state's text opens |
| Held on Humanize | iPhone SE 4, Duo 3, iPad mini 6 | 13 of 13 right |
| Held on the share icon in the bar at the top | iPhone SE 4, Duo 4, iPad mini 3 | Wrong 11 of 11. Fault 2 |
| Held on a sentence of an essay | 3 times on each device | The word is marked 9 of 9 times, with Copy and Look Up |

## Remarks, no faults

- **On the closed Duo the top edge of the screen cuts the name "Human or Machine?" through its middle**, on all eight cards. The page moves up a little so that the card and Next fit. It is the one place on the phones that looks like a mistake. [Card 1 and its answer](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/duo-title-cut.jpg)
- **Give me a hint on iPhone SE.** After a tap on it "Show me" stands alone on the right for a second, with an empty place at its left. It is the least natural of the seconds without a button, and I would still leave it.
- **The Grammar Trap.** When the last word is out, the lines at the top close and the four sentences move up by 85 points, just as "What does this mean?" comes. The brief says that nothing moves then. The button itself moves nothing.
- **Human or Machine? takes no answer in the first second of a new card.** With the mouse the first press that counted came 0.8 to 1.2 seconds after Next. Nobody has read the card by then.
- **Just below a button.** A finger that rests up to 26 points under Humanize marks a word of the next passage, 5 of 5 on iPhone SE and the Duo. Under Load more at the end of an article it marks the year on the card above, 4 of 4 on the Duo. [Before, the finger under Humanize, and the finger on it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-19/just-below-humanize.jpg). Some of what I called fault 4 in walk 18 may have been this.
- **The Mirror Search gives no sign when it leaves out a press.** Below about 1.2 seconds a step an answer can be lost, and the button looks as always.

## What I could not test

- **A real trackpad.** A drag with a firm press and a drag with three fingers need one. I sent the scroll with two fingers as wheel events.
- **A real iPhone, a real iPad and a real finger.** All of them were simulators. Safari on the Mac was the real one, on rented Macs.
- **The open Duo turned with the finger down.** The simulator does not turn the open Duo while a finger rests on it. I turned it between the drags, and all 10 after the turn were right.
- **Pictures of the page in Safari on the Mac.** The rented Macs draw every page white in a screenshot. So the places and colors there come from the page itself, and the pictures in this report come from the simulators.
- **Share this article at the end, held, on iPhone SE.** My finger did not reach it there. The same button is right on the Duo and on iPad mini.
- **VoiceOver.** I did not listen to it.
- **The frame of the Sources in Where the Light Begins at larger text.** No job asks for it, and I did not look at it.
