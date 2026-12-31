**Yes.** These pages may go into build 66 as they are. I found three small faults, and none of them holds build 66.

# WALK-16: the five experiments again, live (brief 16)

I walked them on artificial-minds.org at commit `e2a408e`, in Safari in the Simulator on iPhone SE, iPhone 17 Pro Max, the closed iPhone Duo and iPad mini. That commit is newer than the `308dd66` in your brief. It has the new menu, and two small changes in the experiments themselves: how Human or Machine? is set on a low, wide screen, and when The Stitched Movie measures its board again. Before each walk I compared the live files with that commit, and they were the same.

## Faults, the worst first

| | What | Where | Picture | Holds build 66? |
|---|---|---|---|---|
| 1 | On step 7 the lower edge of "See both lines" is cut off while one writes: by two fifths of its height with one line, a quarter with two and a tenth with more. The words can be read, and the first press counts | The Mirror Search on the closed Duo in a web view like the app's, at every length. In Safari it stands free there. My web view has a bar with Done on top, and the app's own bar may leave more or less room | [one, two, three and more lines](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/step7-duo-app-view.jpg) | No |
| 2 | A second tap on "Next picture", half a second after the first, lands on "Show me" and gives the answer of the new picture away. "Show me" stands there by then, and your guard ends at 0.4 seconds | The Stitched Movie on iPhone SE and the closed Duo, 4 of 4 times on each, 0.5 to 0.8 seconds after the first tap. On iPhone 17 Pro Max and iPad mini both buttons stay in their places, and the second tap only brings the line that asks for the change first | [before, after the first tap, after the second](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/next-twice.jpg) | No |
| 3 | On step 7 "See both lines" lies behind the keyboard while one writes. One has to close the keyboard first | The Mirror Search on iPhone 17 Pro Max with Safari's Page Zoom at 150 percent, at every length. At 100 percent it is free | [one, four and six lines](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/step7-at-150.jpg) | No |

## Job 1. What I found last time, once more

| | How often | What came out |
|---|---|---|
| 1. Two quick taps on Start, Show me and Go to part 2, in Safari | Ten times each on iPhone SE, iPhone 17 Pro Max and the closed Duo, 90 in all. The second tap came 0.07 to 0.39 seconds after the first | The page never zoomed, and it stood at the same width each time |
| The same in a web view like the app's | As above, 90 in all | The same, no zoom |
| Two fingers that go apart | Once on each phone, in both | The page grows a little more than twice |
| 2. The same place twice in The Mirror Search | After 0.35, 0.45, 0.55, 0.7 and 0.9 seconds on iPhone 17 Pro Max, the closed Duo and iPad mini | The second tap counts from 0.9 seconds on. Up to 0.7 it does nothing, because the next question has only just arrived. That is the wait you call meant |
| A guess and then Next in Human or Machine? | After 0.4, 0.45, 0.5, 0.55 and 0.6 seconds on the same three | Next counts from 0.45 seconds on |
| Three taps on Pause, and three on the strip of the two days | With 0.45, 0.5, 0.55, 0.6 and 0.8 seconds between them on the same three | From half a second on no tap was lost, 24 of 24 rounds. At 0.45 one was lost on iPad mini, once on Pause and once on the strip |
| 3. Step 7 with one line, two, three and more | iPhone SE, the closed Duo and iPhone 17 Pro Max, up to the full 140 letters, in Safari and in the web view | "See both lines" stands free above the keyboard at every length, and a single press on it was enough both times on each device, [six moments](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/step7-lines.jpg). The page follows the writing by one line at a time and does nothing else. In the web view it is free on iPhone SE and iPhone 17 Pro Max. Faults 1 and 3 are the exceptions |
| 4. The row of numbers in Human or Machine? on iPhone SE | Three right guesses, a wrong one, a tap on the first portrait, a new guess there, and back to card 4 | The whole row can be seen each time, just below the clock, [three moments](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/row-se.jpg) |

## Job 2. The two movements

Both run smoothly on iPhone SE and on iPad mini, in Safari. The films hold 50 to 61 pictures a second while something moves, and no picture stands still in between for longer than 0.1 seconds. Films: The Mirror Search on [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/se-mirror.mp4) and [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/ipad-mini-mirror.mp4), Human or Machine? on [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/se-cards.mp4) and [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/ipad-mini-cards.mp4). Here are [single moments of both](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-16/motion.jpg).

I tried to break them on iPhone SE, iPhone 17 Pro Max, the closed Duo and iPad mini, 36 times on each.

| | On each device | What came out |
|---|---|---|
| A second tap on the same answer while the first one flies | 4 times, 0.57 to 1 second after it | Up to 0.72 seconds nothing more happens. From 0.86 on the next question is there, and the tap answers it |
| The page's own Back while it flies | 3 times | At first it does nothing. From 0.8 seconds, or from 1.0 on the Duo, it goes back one step, and the old answer still has its ring |
| Safari's Back while it flies | 2 times | One step back, with its ring |
| A scroll while it flies | 2 times | One step, one tick |
| A turn to the side and back | 2 times in flight, 3 times while the number bounces | One step, one tick |
| To the Home Screen, or to another app, and back | 3 times in flight, once while the number bounces | One step, one tick |
| Next, and then a guess, Next again, or an earlier card | 9 times, 0.12 to 0.6 seconds later | One card forward every time. A guess counts from about 0.6 seconds on |
| Next picture, and then Back or Next picture again | 4 times | One picture forward every time. Fault 2 comes from here |
| The box of step 7, pressed while the last answer flies | 3 times | The keyboard comes and the letters arrive, all of them |

After each try I looked at the page: one step forward, one tick, and nothing left lying on it.

The number keeps still where it should. I read it off a film from iPad mini, at 30 pictures a second, in eleven cases: the page's Back in The Mirror Search and in The Stitched Movie, Safari's Back, a look at an earlier step and at an earlier card, the way back from it, an edit, Change on the results, a new start, a hint, a pause and the way on after it. With Reduce Motion nothing bounces and nothing flies on iPad mini, one whole round of three experiments, filmed as well.

## Job 3. The way in and out

On iPhone SE, once each. The cards of experiments 1 to 4 under "Four experiments a reader can run on themselves" open the right experiment in the same tab, and Safari's Back leads to the same place in the essay. Experiment 5 I opened from its card in the essay's Contents, and Back led to the same place too. Its second card, far down in chapter four of the essay, I did not press.

Who Killed Aldous Finch?, chapter four: the live page has "He came down ten minutes later.", once.

## What I could not test

- A real iPhone, iPad or finger. The Simulator shows how the pages move on a Mac, and an old iPhone may be slower.
- The app itself. The web view here is set up like the app's own, and the app is walked in a task of its own.

A few visits of today in the site's counter are mine.
