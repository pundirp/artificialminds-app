**No for `a34afa25`: on a clear or tinted Home Screen letters of the words are cut (1 below).** Nothing else that I found holds it. `834aa6e` mends the cut letters, and I walked it for that. **Yes for `834aa6e`.**

# WALK-13: the Still Point widget (job 1 of brief 13)

**What the brief asks, one by one**

| Part of job 1 | State |
|---|---|
| The first day | Done: right in every case of the brief. |
| 1. The four sizes | Done: right on iPhone SE, iPhone 17 Pro, iPhone 17 Pro Max, the Duo and both iPads. The Duo closed, open and on its side, the iPads upright and on their side. Three small things are under 1, 6 and 7. |
| 2. Home Screens | Readable on plain, dark, clear and tinted, with small and large icons, on a quiet and a busy wallpaper. Cut letters are under 1, empty widgets under 2. |
| 3. A tap | Done: 86 taps, every one opened the right picture. One thing about the way back is under 4. |
| 4. Midnight | Done: a real midnight on four devices, ten short days with the app closed and no connection, a restart and two changes of time zone. All right. |
| 5. Coming from build 65 | Done: the old widget turns into the new one by itself, on three devices. |
| 6. Where people add widgets | Done: the name and the sentence are whole, and every size shows "Before It Falls". |
| 7. StandBy and VoiceOver | VoiceOver: what it finds is right. StandBy: a simulator does not show it. |
| 8. All 99 pictures | Done: none empty, blurred or wrong. |

The builder has gone on since: `834aa6e` changes the second day and the words on a clear Home Screen. I walked `a34afa25`, as line 1 of the brief says, and the words on a clear Home Screen on `834aa6e` as well. Apart from these two changes the widget's code is the same in both.

## What I found

| | What | |
|---|---|---|
| 1 | Letters are cut on a clear or tinted Home Screen | **Holds `a34afa25`.** Mended in `834aa6e` |
| 2 | On iPads a widget can stand empty for a while after the Home Screen changes its color | Can wait, build 65 does it too |
| 3 | The order is tied to the number of pictures | Can wait until the first list goes up |
| 4 | A tap on the widget takes away an open experiment | Can wait, build 65 does it too |
| 5 | On two dates a new widget shows one picture two days running | Can wait. Mended in `834aa6e` |
| 6 | "Still Point" touches the edge of the poster in two pictures on iPad mini | Can wait |
| 7 | The top of "The Black Meridian" is cut in the large widget on iPads and iPhone SE | Can wait |
| 8 | The list where people add widgets once showed a white block for five seconds | Can wait |
| 9 | One line of REVIEW-NOTES.md speaks of three sizes | Before the next review |

**1. On a clear or tinted Home Screen letters are cut.** There the words are drawn as a picture that is as wide as their field, and what is wider is cut off. On iPad mini it hit 7 of the 8 small widgets that I looked at: "The Stones Go Unde", "What the Mirror See", "Still Poi". It also cuts "Still Point" in "Suds" in the medium and the large widget there. On iPhone SE it cuts "Still Point" in "Suds" and in "One Thread of Quiet": [the clearest five](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/clear-cut-letters.jpg), [iPad mini, twelve small widgets](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/clear-ipad-mini-a34afa25.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/clear-iphone-se-a34afa25.jpg). By my count 81 of the 99 small widgets have a line that is wider than its field on iPad mini. The builder found this on iPad mini too and mended it in `2d8912c`. I walked the same pictures again at `834aa6e` on iPad mini and iPhone SE, clear and tinted, and three of them on the closed Duo, clear. Every word is whole now: [the same widgets at 834aa6e](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/clear-834aa6e.jpg).

**2. On iPads a widget can stand empty for a while after the Home Screen changes its color.** I changed the color 22 times on two iPads. After 7 of these changes one or two of our widgets were blank, while Apple's own beside them had their pictures. On iPad mini they were still blank 24 seconds after the change: [new build in the upper row, build 65 below](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/empty-timed-ipad-mini.jpg), [iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/empty-after-clear.jpg). Where I kept looking, the picture came back by itself, within about a minute. On the iPhones it never came in 22 changes. Build 65 does the same on iPad mini, after 2 of 4 changes, so it is not new. On the Duo Apple's own Maps and Calendar widgets were blank in the same way right after it was closed: [Maps and Calendar blank, ours there](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/duo-apple-widgets-blank.jpg). The Mac ran several simulators at that time, and a real iPad may be faster. It can wait, and one look on a real iPad would settle it.

**3. The order is tied to the number of pictures.** The website publishes no list yet, and the app's own list has no `rotation`, so app and widget shuffle the pictures themselves. One picture more, or one taken out, shuffles all days anew. I worked it out with the app's own rule: with one more picture at the end of the list 0 of the next 99 days keep their picture. A reader who gets the new list on day 30 sees 15 of the 99 not at all in that round and others twice, and a phone that has not fetched the new list shows another picture on the same date. Nothing is wrong today. The app can already read a `rotation` from the website's `app.json`. The tool on `duet/app-json` does not write one yet, and it should before the first list goes up.

**4. A tap on the widget takes away an open experiment.** With "The Mirror Search" open, the tap shows the picture, and Close then leads to the list of experiments: [before, the picture, after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/experiment-gone.jpg). An essay comes back in the same case. The code does this on purpose for every link from outside, and that code is the same in build 65. A reader who is in the middle of an experiment has to open it again. I did not try whether their answers are still there. In the same way, an essay that was open when the system closed the app does not come back after a tap on the widget. Home still offers it under "Continue reading". It can wait.

**5. A widget added on 27 February or 6 June 2027 shows "One Came Undone" two days running.** The order has "Before It Falls" on the next day, so the picture after it comes a day early and then again on its own day. In `834aa6e` the second day shows the picture that the first day pushed aside. I read that rule and did not play it.

**6. On an iPad mini "Still Point" touches the edge of the poster in two pictures.** In the small widget "One Thread of Quiet" and "Suds" have their words at the right. The smallest letters are 11 points on every device, so on the smallest widget the line ends about 2 points from the edge, where the corner is round: [One Thread of Quiet, beside two that are right](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/mini-still-point-edge.jpg). On iPhone SE 4 points are left. It is the same on the Home Screen: [Suds and One Thread of Quiet, first and second](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/clear-ipad-mini-a34afa25.jpg). It can wait.

**7. In the large widget on iPads and iPhone SE the top of "The Black Meridian" is cut.** The poster shows the spindle whole, with its fine hairs at the top. Those devices have a square large widget, so about 2.5 percent goes at the top and at the bottom, and the hairs are gone: [poster above, widget below](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/large-against-poster.jpg). The other posters that show something whole keep it. It can wait: a `hold` of `top` for this one poster would do.

**8. The list where people add widgets once showed a white block for more than five seconds.** That was on iPhone SE, right after the app was installed: [the small widget is white, the medium one is there](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/list-white.jpg). I then took a picture every second, nine openings on three devices, six of them right after an install. A white or gray block was there while the page came up, and the picture stood there one second later each time. So I saw the long wait once in twelve openings. It can wait.

**9. Submission/REVIEW-NOTES.md, line 13,** says "in three sizes". On an iPad there are four.

## How I moved the clock

Each simulator starts in a time zone of its own, so that its midnight comes a few minutes later. The Mac's clock stays as it is. The app is `a34afa25` with one line of test code changed: when the system starts the app, it asks the site's copy on the same machine and never the live site.

## The first day and midnight

On iPhone SE, iPhone 17 Pro Max and iPad mini the app was started before any widget was there. Its Gallery showed "Nothing Was Poured Here", the picture that the order has for 29 December.

| What I did | What the widget and the Gallery showed |
|---|---|
| Small and medium on iPhone SE, extra-large on iPad mini, five minutes before midnight | "Before It Falls" on each widget, and in the Gallery |
| Small on iPhone 17 Pro Max, 47 seconds before midnight | "Before It Falls" |
| Midnight, with the app closed on both iPhones | "Sky in the Hollow" on every widget and in the Gallery, 6 to 25 seconds later. That is the picture of the order |
| Midnight on iPad mini, with the Gallery open | the open Gallery had changed 6 seconds later, and so had the widget |
| The device switched off and on again | "Sky in the Hollow" |
| The same evening, three hours further west, where it is still 29 December | "Before It Falls" again, on the widget and in the app |
| Back in the first time zone | "Sky in the Hollow" |

[The same two widgets before and after midnight](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/first-midnight.jpg).

## Ten days with the app closed and no connection

A simulator cannot move its clock ten days on. So I made a scratch build in which a day of the widget and of the Gallery lasts 75 seconds, and nothing else is changed. On iPhone 17 Pro stood a small, a medium and a large widget, on iPad Pro 13 a large and an extra-large one. The app was closed before the first widget was added. The site's copy gave no answer the whole time, as in Airplane Mode. The app was opened again after the tenth day.

Ten midnights passed on each device. I looked 9 seconds after each one. Every widget had the picture that the order gives for that day, 50 looks out of 50. None was empty and none was a day behind. The large sizes have three days in hand and the small ones seven, so both went past what they had been given at the start. When the app was opened after the ten days, its Gallery had the same picture as the widgets.

[The ten days on iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/ten-days-iphone-17-pro.jpg), [the ten days on iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/ten-days-ipad-pro-13.jpg).

## The first day, the other cases

On iPhone SE, with the same short days:

| What I did | What the widget and the Gallery showed |
|---|---|
| A small widget on day 1 | "Before It Falls" |
| Day 2 | "Black Noon", the picture of the order |
| A second widget, medium, on day 3 | "Nothing Caught Yet" on both widgets. The second one does not begin with "Before It Falls" |
| Both taken off on day 4, a large one added on day 5 | "The Egret, Listening", the picture of the order |
| The app deleted and installed again on day 6 | "Before It Falls" on the widgets and in the Gallery: a new first day |
| Two days later | "Nearer Now" on both, and in the Gallery |

After the app was deleted and at once installed again, the old large widget was still on the Home Screen, with "Before It Falls". The system keeps the place for a moment. That is right for a new first day.

## The sizes on their Home Screens

On iPad mini and iPad Pro 13 all four sizes stood on the Home Screen, upright, on the left side and upright again. I looked at "Eight Hundred Years on One Stone", which has one of the longest titles, and at "It Will Not Be Filled". No title is cut or outside its poster, and the art is whole. A widget keeps its size when the iPad is turned. The picture of the app changed while the iPad was on its side, and all four sizes followed. A tap in that position opened the right picture: [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sides-ipad-mini.jpg), [iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sides-ipad-pro-13.jpg). On iPhone 17 Pro Max the three sizes are right too, and so they are on the Duo, closed, open, open on its side and closed again: [the Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/duo-open.jpg).

## Home Screens in every color

On iPhone SE, iPhone 17 Pro and iPad Pro 13 I took the Home Screen through plain, dark, clear and tinted. I looked at "Held Up to the Window" first, then at "The Sea, as I Know It" and "Black Noon". Every word can be read in all of them, on the pale posters and on the dark ones. The poster keeps its own colors in each. The gray frame around it stays pale on a dark Home Screen, and turns to glass on a clear or tinted one. I also set large icons, a busy and a quiet wallpaper on iPhone 17 Pro and iPad Pro 13, the busy one on iPhone SE, and large icons on iPad mini. All are right: [iPhone 17 Pro with large icons, busy and quiet, iPad mini with large icons](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/large-icons-and-wallpapers.jpg), [iPhone SE: plain, dark, clear, tinted, busy, busy and clear, Black Noon](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/home-screens-iphone-se.jpg), [the words close up](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/words-close-up.jpg).

## VoiceOver and StandBy

VoiceOver itself does not run on a simulator, so I read the list of things that it would find. Each widget is one thing with one name: "Today's picture: Eight Hundred Years on One Stone". The Gallery uses the same words. The name has no "Still Point" in it.

StandBy did not come. I turned iPhone 17 Pro Max on its side, locked it and waited 18 seconds, with the simulator showing a charger. The lock screen stayed upright. This needs a real iPhone.

## A tap

I tapped the widget 86 times: the small one on iPhone SE, the medium one on iPhone 17 Pro Max, the large one on iPad mini and the extra-large one on iPad Pro 13, each from 14 states of the app. The other sizes I tapped on the same devices with the app closed, in an essay and with another picture open. Every tap opened the right picture. It took about 2 seconds with the app open and 3 to 5 with the app closed, on a Mac that ran four simulators at once.

| Where the app was | Where Close leads |
|---|---|
| Closed | Home |
| Home, Latest, Gallery, Experiments | the same tab, at the same place |
| In an essay, some screens down | the essay, at the same line |
| In an essay, with Settings or Share open | the essay, at the same line. The panel is closed |
| With the Menu open | the tab under it |
| In something opened from Search | the results, with the words still there |
| On About Artificial Minds | About |
| With another picture open | the Gallery, at the same place |
| Closed while an essay was open | the tab under the essay |
| In an experiment | the Experiments tab. The experiment is gone (4) |

Pulling the picture down leads to the same places as Close, 30 times out of 30. The arrow beside the name is missing in an essay that was opened from Home, and that is the app's own rule.

[iPhone SE: before, the picture, after Close](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/taps-iphone-se.jpg), [iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/taps-ipad-pro-13.jpg).

## Coming from build 65

On iPhone SE, iPhone 17 Pro and iPad mini I installed build 65 (`d01942d0`), added its small and its medium widget and closed the app. Then the new build was installed over it, and I opened nothing. When I looked, 12 seconds later, both widgets were the new ones on all three devices, in the same place and with "Before It Falls". The Gallery had the same picture. A tap opened the right one. At midnight, with the app closed, both changed to "Sky in the Hollow", and so did the Gallery: [build 65, the new build, the day after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/from-build-65.jpg).

An update counts as the first day. So on that one day the picture changes once in the middle of the day, from the picture of the order to "Before It Falls".

## Where people add widgets

On iPhone SE, iPhone 17 Pro and iPad Pro 13 I opened the list right after the app was installed, once more a little later, and again after the app was deleted and installed anew and never opened. The name "Artificial Minds: Still Point" stands whole on one line. The sentence is whole: two lines on the iPhones, one on the iPad. Every size shows "Before It Falls", three sizes on an iPhone and four on an iPad: [iPhones](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/list-iphones.jpg), [iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/list-ipad-pro-13.jpg). A widget added before the app was ever opened shows "Before It Falls" too.

## All 99 pictures

I looked at all 396 poster files. Then I looked at every poster in the widget's own view, at the sizes that five devices give it. None is empty, blurred or wrong, and no title is cut or broken. The weakest contrast is in "The Sea, as I Know It", where single threads of the cloth come near the color of the letters. It can still be read.

- iPhone SE: [small](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-se-small.jpg), [medium](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-se-medium.jpg) and [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-se-large.jpg)
- iPhone 17 Pro Max: [medium](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-pro-max-medium.jpg) and [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-pro-max-large.jpg)
- Duo: [medium](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-duo-medium.jpg)
- iPad mini: [small](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-mini-small-b.jpg), [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-mini-large.jpg) and [extra-large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-mini-extra-large.jpg)
- iPad Pro 13: [medium](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-ipad-medium.jpg), [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-ipad-large.jpg) and [extra-large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-13/sheet-ipad-extra-large.jpg)
- [All sheets in full size](https://github.com/pundirp/artificialminds-app/tree/duet/shots/52634231978/round-1/ipad), with [the rest here](https://github.com/pundirp/artificialminds-app/tree/duet/shots/52634231978/round-2/ipad)

## What I could not try

- A real iPhone or iPad. All of this is from simulators with iOS 27.3.
- StandBy, and VoiceOver's own voice.
- Ten real days. The ten days here are short ones, in a build whose clock runs faster.
- A change of time zone while the device is on. Each simulator got its new time zone with a restart.
- The switch of Airplane Mode itself. The site's copy gave no answer instead, and the widget needs no connection for its posters.
- A tap on the widget on the Duo. When it is open, its Home Screen takes no finger from the test. When it is closed, I did not try it.

# Job 2 of brief 13: moved to brief 18

I stopped before the first walk of the app, because a second Duet walks it now by brief 18. So there is no finding from a device here, and no picture. These three things I saw while I read the papers of `e26bbc9c`. They are for the list of WALK-18, and I tried none of them in the app.

| | What | Where |
|---|---|---|
| 1 | The widget is still described as it was: "A Today's picture widget in three sizes". Build 66 has the Still Point widget, in four sizes | Submission/REVIEW-NOTES.md, line 13 and the table near its end |
| 2 | Step 9 asks Apple's reviewer to drag "the red handle on the line up or down, then drag the marker" in Where the Light Begins. The new page has a black line and a red line | Submission/REVIEW-NOTES.md, step 9 |
| 3 | The count of the description: 2588 characters in one table, 2881 under the text itself | Submission/LISTING.md, "Counts against Apple's limits" and section 4 |
