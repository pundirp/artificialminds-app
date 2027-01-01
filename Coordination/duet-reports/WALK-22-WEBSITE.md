**Yes, the app may take these pages in. I found two faults, both in Safari when the phone or the iPad is turned, and inside the app neither of them shows.**

# WALK-22-WEBSITE: the website's new version, and the Menu button that did not answer

This is job 4 of brief 22. I walked the version `5be1b1f`, live since 31 December, in Safari in the Simulator on iPhone SE, the closed iPhone Duo and iPad mini, and in real Safari on the Mac. The Simulator ran iOS 27.3 on the owner's Mac and iOS 27.2 on rented, slower Macs. For a part of it I used a copy of the site, compared byte for byte with the live pages, with a small script in it that wrote down every touch and every scroll. No real phone was here. I repaired nothing.

## The Menu question of WALK-21: it is Safari

**A tap that comes while the page still glides after a pull only stops the page. Safari keeps that tap for itself, and the button never hears of it. A second tap opens the Menu.** WALK-21 pulled the page a little before each tap, to bring the top bar out, and tapped while the page was still moving. So the page is right, and the tool's finger landed where it should. It came too early.

[One second after the tap, after a second tap, and the same on a plain page](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22-website/menu-tap-in-a-glide.jpg)

| What I tried on iPhone SE | How often the Menu answered |
|---|---|
| WALK-21's taps again, page at rest, two thirds down in Still Point, live and copy, iOS 27.2 | 60 of 60 |
| WALK-21's whole order on iOS 27.2, where the tap came late enough: another page, Back, a pull, a tap. Still Point and the Canon, old version and new | 64 of 64 |
| The same order on iOS 27.3, where WALK-21 had its 17 misses, old Still Point | 7 of 16. None of the nine others reached the page. The seven came 0.09 to 0.27 seconds after the page's last movement |
| A finger that lands 0.9 seconds after the pull, as a point and as a rolling thumb, Still Point and the Canon | 1 of 32. The second tap opened the Menu |
| A press 0.15 seconds after the pull, and 3 seconds after it, the Canon, iOS 27.2 | 0 of 6, and 6 of 6 |
| The same in the old Still Point, iOS 27.3: 0.15, 0.9 and 3 seconds after the pull | 0 of 6, 0 of 6, 6 of 6 |
| **A plain page with one button and nothing of the site in it**: 0.15, 0.9 and 3 seconds | 0 of 4, 0 of 4, 4 of 4 |
| The test tool's own tap on the button, which waits until the page rests | 6 of 6 |
| Finger heights of 23 to 64 points from the top, and 327 to 367 from the left, page at rest | Every tap that fell on the button worked, 40 of 40 in the Canon |
| Safari's bar small, and large, page at rest | 18 of 18 with the small bar, and every time with the large one |

- **Why it looked like the depth.** After a short pull the page glides on for about two seconds. At the end it moves 10 to 30 points a second, and one hardly sees it. Near the top of a page the bar is in sight anyway, so I take it that no pull came just before the tap.
- **Would a reader meet it?** Yes, on any website in Safari, by tapping within about two seconds of a pull. The page stops under the finger, and the next tap works. People know this from every list on the phone.
- **Does it have to be mended before the app takes the pages in?** No. There is nothing in the page to mend.
- **The button's place.** After a scroll, the list that the test tool reads had the button 30 points lower than the picture showed it. The list was wrong. The finger went to the place in the picture.

## The faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | The place is lost when the iPad is turned back. The right books are there for a moment, then the page moves on by one or two screens, or past the end of the list. Each further turn can carry the reader on. | AI-Future Canon, iPad mini in the Simulator, iOS 27.3 | Go to books 63 to 68. Turn the iPad on its side: the same books. Turn it back. | Turned back: 23 of 23, live and copy. Turned to the side: 7 of 23. With iOS 27.2 on a slower Mac it was right, 8 of 8 | [Books 63 to 68, on its side, and turned back](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22-website/canon-turned-ipad-mini.jpg) | Not in the app, see below. Please mend it on the website |
| 2 | The place is lost when the phone is turned, now and then. The page jumps by 10 to 37 pictures. | The Still Point collection, far down. iPhone SE, once on the closed Duo | Go to picture 88. Turn the phone on its side and back, a few times. | iPhone SE: 9 of 64 turns with iOS 27.2 on a slow Mac, 2 of 46 with iOS 27.3. Closed Duo: 1 of 46. All but one of them beyond picture 75, none at picture 33 | [Picture 88, then 76, then 49](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-22-website/still-point-turned.jpg) | Not in the app, which shows its own gallery in place of this page. Can wait |

**The cause of both.** The page puts the kept book or picture back to the middle at the turn, in the next two frames, and for the last time 0.3 seconds later. Safari also moves the page by itself after a turn. In my lists Safari's own move often came within 0.13 seconds, and the page then mended it. On iPad mini it also came after 0.37 to 0.42 seconds, and on iPhone SE once after 1.6 seconds. Nothing answers it then. In some of the jumps in Still Point the same correction seems to be made twice: the page asks Safari to move by so many points, and asks again before the first move has shown. I take that from the numbers, and did not prove it.

**Seen on the way, no fault in my eyes.** On iPad mini on its side the Still Point collection has two columns, and the page remembers the picture in the left one. Who looks at picture 51 in the right column, scrolls a little and turns back stands at picture 2, which was beside it. 4 of 4.

## Inside the app: the place stays

**The page's new part for the turn does not rest inside the app, as its comment says, and it does no harm there.** The page looks for the app's message handler `am` and rests when it finds it. The app adds that handler in a script world of its own (`App/Reader/SiteWebView.swift`, `contentWorld: Self.world`), and a page cannot see into that world. I read that in the code. So after a turn the page and the app both put the place back. The app does it for the last time 1.6 seconds after the turn, after everything that Safari and the page do, and so the app has the last word.

To see it, I put the new pages into the app at `4a9df21c` for this walk alone and turned the Canon 30 times each on iPhone SE, the closed Duo and iPad mini with iOS 27.3, at books 25, 49 and 65, also there and back within half a second. The same books were there after 90 of 90 turns. With the old pages it was 90 of 90 as well. I also opened the 11 articles with their new pages once on each device, and looked at Figure 9 there. All came up right. The five experiments have new pages too, and I did not open those in the app.

The comment in the page is wrong all the same. If the app's own part is ever taken out because of it, fault 1 comes into the app.

## What I tried

| What is new | What I did | How often | What I saw |
|---|---|---|---|
| The 48 corrected sentences | Compared the words of both versions, then looked at each of the 77 places where they stand, at 375, 600, 744 and 1100 points wide in Safari's engine on the Mac, and on the three devices | Once at each width | They lie right, none is wider than the window, and I found no old wording left over in the pages or in the search. Three places are not on the page itself: two in the description of a drawing, one in the closed panel for sharing |
| Figure 9 in the toddler essay | Looked at it on the three devices and on the Mac, scrolled to it and tapped it | Once each | Right. Only the lettering in the drawing is new, and it is clear. The caption fits |
| The held icon in the top bar | A finger for 1.1 seconds on the share icon, the magnifying glass and the Menu button, in three articles | 42 times on iPhone SE, 24 on the closed Duo, 18 on iPad mini | Nothing is marked in blue any more. The share panel opens 24 of 24. The Menu opens 23 of 24, and the one miss fell into 38 seconds in which that Mac stood still. The magnifying glass opens the search 6 of 6 on iPhone SE. On the Duo it did so 1 of 6 within six seconds, on a Mac that was very slow, so I can't say whether that is the page |
| Fiction and Nonfiction pressed twice | By finger, 0.2 to 0.9 seconds apart | iPhone SE 20, closed Duo 10, iPad mini 10 | No book opens, 40 of 40 |
| | With the mouse in real Safari, a double and a triple click | 12 | No book opens, 12 of 12 |
| | An honest press on a book 1.35 seconds after the jump | iPhone SE 4, closed Duo 2, iPad mini 2 | The book opens, 8 of 8 |
| The second tap on Humanize | By finger, 0.2 to 0.8 seconds apart | Passage A: iPhone SE 7, closed Duo 3, iPad mini 4. The mixed paragraph: 4 on each | One text comes, it stays folded, and nothing zooms, 26 of 26 |
| | With the mouse in real Safari, a double and a triple click | 16 | Right, 16 of 16 |
| | An honest press on the new text 1.35 seconds later | iPhone SE 2, closed Duo 1 | The text unfolds, 3 of 3 |
| The second mouse button in a drag | Real Safari on the Mac, one picture of Still Point large | 8 | The marker goes on with the hand, and the view goes to the picture where the hand let go. 8 of 8 |
| The name "Human or Machine?" | All eight cards with their answers | Closed Duo once, iPad mini once, iPhone SE twice | On the closed Duo and on iPhone SE the page now moves up as far as the row of numbers, so the name is out of sight and no longer cut. On iPad mini the whole name is in sight |
| The place in the Canon | Turned to the side and back, at two to three depths, also after a pull on the side | iPhone SE 48 turns, closed Duo 16 | The same book or the one next to it is there, 64 of 64 |
| | The same | iPad mini, 46 turns with iOS 27.3, 8 with iOS 27.2 | Fault 1 |
| | The window made narrow and wide in real Safari | 4 depths, 4 changes each | The same row, 16 of 16 |
| The place in Still Point | Turned in the same way | iPhone SE 110 turns, closed Duo 46, iPad mini 46 | Fault 2 on the two phones. iPad mini 46 of 46, apart from the note on its two columns |
| | The window made narrow and wide in real Safari | 4 depths, 4 changes each | Right, 16 of 16 |
| | Turned with one picture large | Once on each device | The same picture stays |

## What I could not test

- **A real iPhone or iPad.** So neither its speed nor a real finger. A turned phone with other work to do is slower than one at rest, and fault 2 came more often on the slow Mac.
- **The second mouse button on an iPad or in the Simulator.** My tool's mouse did not reach the Simulator's window. I tried it in Safari on the Mac alone.
- **The open Duo.** The brief asked for the closed one, and I kept to it.
- **VoiceOver and larger text** on the new pages.
- **Two runs that I leave out.** On the closed Duo and iPad mini two rented Macs were so slow that my pictures came before the page had answered. I did the same tries again on a faster Mac, and the numbers above are from there.

