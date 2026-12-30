**Yes, these pages may go live.** I found four small faults, and none of them holds the publish.

# WALK-15: the five experiments, before they go live (brief 15, the files "first")

An earlier version of this report said no, because the score in Human or Machine? counts the last guess. I had walked by the first version of the brief, which said that the first guess counts. The brief was corrected on 30 December at 15:40. It now says that the guess that stands at the end counts, and the pages do that. I missed the correction, because I had read only the first line of the brief again before I finished.

## The empty print is not real

Safari prints the first screen of all five pages right, also in the first second after opening. On a rented Mac I asked Safari 27 for 35 prints, with Command+P and with File, Print, between 0.6 and 11 seconds after the page was asked for. [None was empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/6-print-safari.jpg). The first sheet shows the site's name, the title, the first screen and the address with its code.

On the same Mac my own tool from the last walk gave the empty sheet again, on four of the five pages. So the empty sheet comes from my tool, and I take back fault 6 of WALK-14. That rented Mac had the live pages, because the new ones may not leave this Mac. The part of the page that makes the print is the same in the five new files.

## Faults, the worst first

| | What | Where | Picture | Holds the publish? |
|---|---|---|---|---|
| 1 | The Stitched Movie: a double tap on "Show me" still zooms the page, 12 of 12 tries. I now see the same on "Start", on iPhone SE and the closed Duo, and once on "Go to part 2" on the Duo, which WALK-14 does not name. In the web view like the app's "Start" does not zoom | "Show me": iPhone SE, iPhone 17 Pro Max, closed Duo, in Safari and in a web view like the app's | [Show me](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/1-zoom.jpg), [Start and Go to part 2](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/1-zoom-start.jpg) | Can wait. "Show me" does it on the live page too |
| 2 | The Mirror Search, step 7: from the second line of text on, "See both lines" lies behind the keyboard. With one line the page now keeps still and the button is free | Safari on iPhone SE and the closed Duo. On iPhone 17 Pro Max it is half covered at four lines. Free on the iPad, and in the web view like the app's | [six screens](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/2-keyboard.jpg) | Can wait |
| 3 | **New.** Human or Machine?: the row of numbers above the card lies behind the clock, and only the ticks can be seen. A tap on a small portrait, which opens an earlier card, scrolls to the top there. On the live page the row stands free | Safari on iPhone SE. On the closed Duo only the tops of the portraits are cut. In the web view like the app's the row stands free | [live, new, and the Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/3-numbers.jpg) | Can wait |
| 4 | The Stitched Movie, part 2: Safari's own buttons at the left lie on the words and on "Close all the gaps". I missed this in WALK-14, the live page has it too | Safari on the closed Duo on its side | [two screens](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/4-side.jpg) | Can wait |

**What I think is behind them.** This is a guess from outside.

- **1:** the button goes away or moves with the first tap. The second tap then lands on the empty strip `#under` below the picture, and that strip has no `touch-action: manipulation`. In the Mac's engine I looked at what lies there.
- **2:** the page reckons with a field of one line.

## A. The faults of WALK-14

| | Now |
|---|---|
| 1. Zoom by a double tap | "Keep it to myself" is mended. "Show me" is not, see fault 1. I tried 22 buttons and places on three phones. Two fingers still zoom |
| 2. The keyboard in step 7 | Mended for one line, see fault 2. Mended in a web view like the app's, also with 140 letters |
| 3. Holes on the closed Duo | Gone. The Grammar Trap turned twice, The Stitched Movie five times |
| 4. Safari's bar | Every button can be pressed. At its usual size it half covers three of them at first, and a short scroll frees them: "Close all the gaps" and the third "I" of The Grammar Trap on iPhone SE, and the fourth "I" on the closed Duo |
| 5. The swipe | Not tested, as the brief says |
| 6. The empty print | Not real, see above |
| 7. A strip that is held | No menu for pictures comes up any more, held twice on each of three phones, in Safari and like the app |

## B. What is new

| | How often | What came out |
|---|---|---|
| All five pages, first screen to last | Once on each of four devices, and in three window sizes in the Mac's engine | All finished |
| Human or Machine?, eight cards | Twice to the end on each device, three times on the Mac | The whole passage can be read before and after the guess, and Next is in view after each one. A tap on the card shows the passage again. The black band comes up smoothly in about half a second |
| Fast taps there | Two buttons at once, Next at once, a tap on the card in mid-movement, three quick taps on the card, nine quick rounds on the Mac | Nothing is counted twice and no card is skipped. Next waits 0.4 seconds |
| An earlier card, the review at the end, another app for 5 seconds | Once on each device | All right |
| The score there | On each of four devices twice, and once in the Mac's engine | It counts the guess that stands at the end, as the corrected brief says. Eight wrong guesses with seven of them mended gave ["You got 7 of 8 right"](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/0-score.jpg). A right guess that is changed to a wrong one counts as wrong |
| Turning there | Four times on iPhone SE, iPhone 17 Pro Max and iPad mini, once on the Duo | Nothing is lost |
| The warning | All devices | It stands above Start on the phones and the iPad, whole on the first screen |
| The pause | On each device: on the answer screen, before the answer, and with another app in between | The picture stays paused until "Go on" or a change of the blinks |
| "Put them back" | Five times on each device, once pressed twice quickly | A link at every width, and the words come out again each time |
| Where the Light Begins | Black first and red first on each device | The sentence about the other line stands beside the button and is in view |
| The two links at the end of The Stitched Movie | Once each on iPhone 17 Pro Max, on iPad mini and in the Mac's engine | Both open in a new tab. On iPhone SE and the closed Duo they lay at the lower edge of the screen, and my tap there only brought Safari's bar back, so I did not open them on those two |
| Text at 150 percent in Safari | All five pages once, on iPhone 17 Pro Max | All finished. "Start" and "Show me" in The Stitched Movie lie under Safari's bar at first, and [a short scroll frees them](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-15/5-text150.jpg) |
| VoiceOver in Human or Machine? | One whole round each on iPhone SE and iPad mini, with the press that VoiceOver's double tap makes | The round can be finished. "Hide author" and "Show author" work and always carry the right name. After a guess the answer and the author come right after the passage, and they are announced too. While the author shows, "Human" and "Machine" are off, and "Hide author" turns them on again |

## What I could not test

- The new pages in Safari's print on a Mac. I walked the part that prints with the live pages.
- A real finger, a real iPhone, a real printer, and VoiceOver's own voice.
- Safari itself on this Mac. It does not let itself be steered, so I used the Mac's web engine.
- Text at 150 percent on the other devices than iPhone 17 Pro Max.
