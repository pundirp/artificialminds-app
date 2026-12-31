**Yes.** This build may go to Apple once the known things are fixed. Before the notes for the reviewer go with it, step 7 needs another word than "thermostat" (fault 1), and step 9 speaks of a marker that is gone.

# WALK-18: the whole app, build 66 (`e26bbc9c`)

I built the app from that commit and walked it in the Simulator with iOS 27.3: iPhone SE, iPhone 17 Pro Max, iPhone Duo closed and open, iPad mini upright and on its side, and iPad Pro 13-inch. The site's copy stood at `e2a408eb`. No real device was here.

## Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | Search does not know the words inside the five experiments. For "thermostat" it says "Nothing on Artificial Minds has this word.", while the word stands on the first screen of Where the Light Begins. "Blackmore", whose lines stand in Human or Machine?, gets the same answer. The search list holds only three to five lines of each experiment. **Step 7 of the notes for Apple tells the reviewer to type "thermostat"**, so the reviewer gets that sentence. "octopus" is in the list. | Search, everywhere | Tap the magnifying glass on Home and type "thermostat". | 8 of 8, on iPhone SE, iPhone 17 Pro Max, iPad mini and iPad Pro 13-inch | [Search, the experiment, Search on Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/5-thermostat.jpg) | The build can wait. The word in step 7 has to change before the notes go to Apple |
| 2 | The first half of a sentence stands behind the top bar. "Your line is empty. Write a few words, or press Keep it to myself." shows from "words" on. | iPhone SE, The Mirror Search, step 7. It is whole on iPhone 17 Pro Max and iPad mini. | Come to step 7, leave the field empty, press "See both lines". | 4 of 4 | [SE and Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/1-empty-line-se.jpg) | Can wait |
| 3 | With the keyboard up, one cannot see what one writes. On iPhone SE on its side a strip of about 30 points is free, and the field stands behind the keyboard's bar: the first line shows its upper half, the second line does not show. On the closed Duo the field stands above the top bar after the phone was turned to its side and back, with white room under it, and the next letter brings it back. | The Mirror Search, step 7, on iPhone SE and iPhone Duo. iPhone 17 Pro Max keeps the field in sight | iPhone SE: turn it to its side, go to step 7, write a line, then more. Duo: write a few words, turn the phone, turn it back. | 6 of 6 on iPhone SE, 3 of 3 on the Duo | [SE on its side, writing](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/2-side-se.jpg), [turned while the keyboard is up](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/2-turned-keyboard.jpg) | Can wait |
| 4 | A finger held for a second on a button marks a word in red, with two handles, and the press is lost. The mark stays when the finger is gone. Often it is a word beside or below the button. A quick tap is right everywhere, and the buttons of the five experiments do not do this. | "Sources" in the appendix, "Load more" and "Share this article" at the end of an article, on iPhone SE, iPhone 17 Pro Max, iPhone Duo and iPad mini. "Separate Twain", "Humanize" and "Next move" in A Likely Story, on the three iPhones | Open "Your Order Is on the Truck", go to its end, hold "Sources" for a second, let go. | 29 of 29 at the end of an article. In A Likely Story 13 of 20 on the iPhones, 0 of 9 on iPad mini | [Sources and Load more](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/3-held-button.jpg), [Share this article](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/3-held-share.jpg), [A Likely Story](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/3-held-likely-story.jpg) | Can wait |
| 5 | A second press on "Load more" opens an article that nobody chose. After the first press the button is gone, and an article stands under the finger. | The Menu, iPhone SE, iPhone Duo and iPad Pro 13-inch | Open the Menu, press "Load more" twice, 0.3 to 0.7 seconds apart. Two presses within 0.2 seconds do no harm. | 5 of 5 on iPhone SE, 1 of 1 on the Duo and on the iPad | [before and after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/4-load-more-twice.jpg) | Can wait |

## Ideas, no faults

- **The sentence over an empty search.** When nothing is found, the whole list of the publication follows at once under "Nothing on Artificial Minds has this word." It looks like a list of results. A small heading such as "Everything there is" would tell the two apart.
- **"Runs in the browser".** The essay says "Each experiment takes a few minutes and runs in the browser." In the app the experiment runs in the app.
- **From The Stitched Movie to the gallery.** The box "Still Point Gallery" at the foot of the first screen opens the Gallery tab, and the swipe from the edge does not lead back to the experiment. I met it on iPhone SE, iPhone 17 Pro Max and iPad mini. A reader who only wanted a look has to find the experiment again.
- **Human or Machine? with very large text on iPhone SE.** The two answers stand under the edge of the screen. A reader has to find out that there is something to press.
- **Home on an iPad at the largest text size.** "Continue reading" and "Still Point Gallery" grow to twice their size, while the names of the articles on the left and the welcome keep theirs.
- **The Menu at the largest text size.** In "Where the Light Begins" the second line starts under the number, and in a row with one line the name starts beside it.

## What I tried

### Job 1: the five new experiments

| What the brief asks | How often | What I saw |
|---|---|---|
| Careful, first screen to last | All five on 4 devices, on the open Duo and the iPad mini on its side, and once on iPad Pro 13-inch upright and on its side | Every screen says what to do, no word is cut, every button is in reach |
| Fast and careless | 27 kinds of clumsy finger on each of 4 devices | Two quick taps count once. A scroll that begins on a button presses nothing. Two fingers zoom the page and bring it back |
| Turned in the middle and at the end | 14 turns on each of 4 devices | Every page keeps its step and its answers |
| Another app, the lock, the Home Screen | 15 times on each of 4 devices | Every experiment stands as it was left. [The Stitched Movie pauses by itself](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/left-and-back.jpg) and waits for a tap |
| The system ends the page | 6 times on 3 devices | The page comes back by itself at its first screen |
| The system ends the app | 9 times on 3 devices | The same experiment is open again, at its first screen |
| No connection from the start | All five on iPhone SE and the Duo | All open and run to the end |
| Connection lost in the middle | Twice on the Duo | They go on |
| Back, the X, the edge swipe, Escape | 11 ways out on each of 4 devices, 14 on iPad Pro 13-inch | Back shows the earlier step with the old answer in its red ring. Each way out leads to [the essay at the same line](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/ways-back.jpg), or to the list of the tab |
| The movements on iPhone SE | Filmed: 6 answers, 3 cards | [They run at 60 pictures a second](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/moves-se.jpg) |
| The keyboard on step 7 | 5 lines each on iPhone SE, Pro Max and iPad mini | [One line, four lines and emoji](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/keyboard-se.jpg) stay in sight, and the box stops at 140 letters. Faults 2 and 3 are the exceptions |
| The Stitched Movie | iPhone 17 Pro Max and iPad mini | Pause holds the picture and the clock. The blinks are 0.53 seconds apart and even, also on iPhone SE |
| Larger text | xxxLarge and the largest accessibility size on iPhone SE, a middle accessibility size on Pro Max | [Every word is whole and every button can be reached](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/large-text-se.jpg). In Human or Machine? the two answers then stand under the edge of iPhone SE's screen, one scroll away |

### Job 2: the experiment cards

| What the brief asks | How often | What I saw |
|---|---|---|
| Three and two on iPhone | iPhone 17 Pro Max, the Duo, upright and on its side | Right in Contents and in the Menu |
| Three in the Menu of an iPad | iPad Pro 13-inch, upright | Right, [iPad and iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/menu-ipad.jpg) |
| Two in a row in the Contents of an iPad | iPad Pro 13-inch, upright | Right. All five open their own experiment and lead back to the same line |
| A finger held on a card | iPhone SE, three cards | Each opens its own experiment, 3 of 3 |
| Each card opens its own experiment | 26 cards on 2 iPhones, 26 more on iPhone SE and iPad Pro 13-inch: from Contents, and from the Menu over Home, Latest, the gallery, an essay, a page from Search and About | 52 of 52 |
| The way back | The X, the swipe and Escape | Each leads to the place where I had been, at the same line |
| Larger text | xxxLarge, a middle and the largest accessibility size, on 2 phones and iPad Pro 13-inch | Cards up to xxxLarge, plain rows above it, every name whole |
| Clumsy taps | Two quick taps, two cards at once, a scroll that begins on a card, a finger that slides off | One experiment opens, or none |
| VoiceOver | Contents and the Menu on Pro Max and iPad Pro 13-inch | It finds name and number of all five. On iPad I read them at the largest text size |

### Job 3: the soft press and the widget

| What the brief asks | How often | What I saw |
|---|---|---|
| The quiz and Run Pangram in A Likely Story | A quick tap, a finger held for 1.3 seconds, a finger that slides off, a scroll that begins on the button, two fast taps. iPhone SE, iPhone 17 Pro Max, iPad mini, and the Duo with Reduce Motion | Each acts once or not at all, and nothing stays pressed |
| Separate Twain, Humanize and Next move in A Likely Story | The same | A quick tap is right, and two fast taps count once. A held finger is right on iPad mini. On the iPhones it is fault 4 |
| Appendix, "Load more", "Share this article" | The same, on iPhone SE, iPhone 17 Pro Max, the Duo and iPad mini | A quick tap is right, and two fast taps on "Share this article" open one panel. A held finger is fault 4 |
| "Try again" on a page that did not load | A finger that slides off, a finger held, on iPad mini and the Duo, and three times a finger that slides off on iPhone SE | Sliding off does nothing. The held press loads the page |
| "Send" | Not tried | "Send a message" opens the form on the website in Safari, and the brief says that nothing may be sent |
| The widget on its first day | iPhone SE in 2 sizes, iPhone 17 Pro Max in 3, iPad mini in 4 | "Before It Falls" in all nine, [six of them cut out](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/widget-first-day.jpg). Each tap opens that picture, and the Gallery shows the same one |

### Job 4: the whole app once more

| What the brief asks | How often | What I saw |
|---|---|---|
| Articles opened, scrolled, left, opened again | All 11 articles and the gallery, each on an iPhone and an iPad, in the middle and at the end | 24 of 24 stand at the same line. I measured it: on iPad Pro they stand half a line lower, on the others the difference is nothing. An article that was read to its end opens at its appendix |
| The four tabs | Scrolled, left and opened again on iPhone SE, iPhone 17 Pro Max, iPad mini and iPad Pro 13-inch | Each stands where it stood, 16 of 16 |
| Search | Eight words and names, one that does not exist, a question of 200 letters | Titles, words of the articles and of each experiment's first lines are found, and a tap opens the right place. Words from inside the experiments are fault 1. For the long question it says that nothing has all these words and shows the articles that have the most of them |
| The gallery | Swipe, the marker to both ends and beyond, zoom, a turn, the note, Copy link, Share, on the same four | Right. Picture 1 and picture 99 are the ends, and the gallery stands where the picture is |
| Settings | Text size at its smallest and largest, then an article and an experiment, on iPhone SE and iPad Pro 13-inch | The size reaches the articles and the experiments at once, and stays |
| Keep the gallery offline | Switched on, waited 20 seconds, then the app closed and opened with no connection | Every row of the gallery shows its pictures, and the pictures I opened were there, 89 and 99 among them. Switched off, the size stands there again |
| The first start with no connection | iPhone 17 Pro Max and iPad mini, right after installing | Home, Latest, the experiments, the gallery with its pictures, an article and an experiment open. The line "No connection. What is kept still opens." is true |
| Share | From an article, an experiment and a picture, Copy link and More options, on iPhone SE and iPad mini, a tab on iPhone 17 Pro Max | Each names the right thing, "Link copied" shows, the system's own sheet opens |
| Windows on iPad Pro 13-inch and iPad mini | Half, a third and a small window: every tab, an article, Contents, a picture with its note, Search, Settings. Three experiments while the window changes its size | Nothing cut, nothing lost |
| High contrast and dark mode | iPhone 17 Pro Max and iPhone SE: every tab, a card, the Menu, Search, Settings, Share, an article, an experiment, a picture | Everything can be read. The app stays light in dark mode, as the notes for Apple say |
| A hardware keyboard | iPad Pro 13-inch: space, arrows, Page Down, Return and Escape on Home, in an article, over the Menu, a picture, Search, Settings and an experiment | One Escape closes the uppermost thing alone. The arrows turn the pictures, space moves the page. Tab moves nothing in the simulator, as in walk 8, so it has to be tried on a real iPad |
| VoiceOver | All stops of three articles: 425 in "A Likely Story" on iPhone SE, 225 in "Can Artificial Minds Feel?" and 762 in "Your Order Is on the Truck" on iPhone 17 Pro Max. The Menu on iPhone 17 Pro Max, iPhone SE and iPad mini | The order is the order of the page, and every text, link and button has a name. My tool also lists seven small drawings in the figure "What to get right" and the thin line in the bar without a name. The page and the app mark them as hidden, so VoiceOver on a real device should pass them by |
| Bold text, with less transparency | iPhone 17 Pro and iPad mini: every tab, a card, the Menu, Search, Settings, Share, an article, Contents, a picture, four experiments | No word is cut |
| Spotlight | Four articles and two experiments, seven searches each on iPhone SE, iPhone 17 Pro and iPad mini | 20 of 21 list the page under "Artificial Minds", and a tap opens the right one. The first search for "Same Camera, New Lens" within a minute of installing shows websites alone. Later the article stands there too, so the system needs a moment |

### Job 5: what Apple will do

I followed the eleven steps of `Submission/REVIEW-NOTES.md` after a fresh install, on iPhone 17 Pro and iPad Pro 13-inch.

| Step | iPhone | iPad | |
|---|---|---|---|
| 1. Offline | holds | holds | With no connection an article, an experiment and Search open |
| 2. Home | holds | holds | |
| 3. Reader | holds | holds | |
| 4. Share | holds | holds | I pressed Copy link and More options, and none of the services |
| 5. Menu | holds | holds | |
| 6. Settings | holds | holds | I left "Send a message" alone |
| 7. Search | **fails** | **fails** | Fault 1. "Nothing on Artificial Minds has this word." With "octopus" the step holds |
| 8. Gallery | holds | holds | The question about Photos comes, then "Saved to Photos" shows |
| 9. Experiments | **half true** | **half true** | The red handle moves its line. There is no marker to drag any more |
| 10. Widget | holds | holds | |
| 11. Spotlight | holds | holds | On the iPhone the article stands below the websites, as the note says |

**Sentences that are not true of this build**

| Where | The sentence | What is so |
|---|---|---|
| Notes, step 7 | Type "thermostat" | [Search finds nothing](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/6-apple-steps.jpg) |
| Notes, step 9 | "Drag the red handle on the line up or down, then drag the marker." | The page has [two lines, a black one and a red one](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/6-apple-steps.jpg), and no marker |
| Notes, the list at the top | "A Today's picture widget in three sizes" | The system shows it as ["Artificial Minds: Still Point"](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-18/6-apple-widget.jpg). An iPad offers four sizes, an iPhone three |
| Listing, the note on rights | "one essay shows a redrawn figure from Apple" | "A Likely Story" shows a second redrawn figure, "Redrawn from The Economist, 23 September 2026" |
| Listing, the table of lengths | Description, 2588 characters | The description above it is 2881 long, as its own line says. This is for you and does not go to Apple |

Everything else in both texts agreed with what I saw. I counted the covers in The AI-Future Canon, and there are 70. I cannot judge the sentences on how the essays are made. Nor did I look for a network connection that the app might make unseen.

### Job 6: an hour without a plan

I wandered through the app on iPhone SE, iPhone 17 Pro Max and iPad mini: up and down on Home, a card, another card, an article, back, Search, a picture zoomed with two taps, the Menu, Share, Settings. Then I went from the first experiment to the fourth by the black buttons at their feet, took "Back to the essay", and played three of them again from the essay. I opened "Your exact steps and answers" and the Sources under The Mirror Search and under Where the Light Begins. Nothing broke, nothing stood empty and nothing was lost.

What made me stop, wait or wonder:

- The gallery without a way back to The Stitched Movie, which stands under the ideas.
- "Continue reading" after an article read to its end names the next one, and I did not notice that at first. It is right, and the notes say so.
- A clipping in "A Talking Machine of Your Own" opens large on iPad mini with a tap. Its "Close" stands at the top right, where the bar's buttons were a moment ago.

## What I could not test

- **A real device.** Everything above comes from the Simulator with iOS 27.3. How a press feels, the heat, the battery, the sound of VoiceOver and the speed of an old phone need a hand and a real iPhone.
- **"Send" in the message form.** The form opens on the website in Safari, and nothing may be sent.
- **Email, WhatsApp, LinkedIn, X and Bluesky in Share.** They would leave the app for somebody else's service.
- **Tab on a hardware keyboard.** The Simulator does not pass it on.
- **The system ending the app for want of memory.** I ended the page and the app myself.
- **iPhone Duo with a real fold.** The Simulator shows it closed and open, and I did not fold it in the middle of an experiment.
