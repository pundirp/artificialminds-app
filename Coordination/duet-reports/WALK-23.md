**Yes, this build may go to Apple.** I found nothing that should hold it back.

# WALK-23: a last look at build 69

Build 69 is the commit `984a6a04`. I walked that commit in the Simulator with iOS 27.3, because no real iPhone or iPad is here. The website in the test was a copy of `4eb11f3` beside the Simulator, so the live site was not asked. I repaired nothing.

| Part | Result |
|---|---|
| 1. The opening | 232 undisturbed starts on six screens, all on Home, no white or black flash, no jump of the name. Home was clear 6.5 s after the red began at the latest |
| 2. Home under a turn | At its top after 60 of 60 turns and folds. An open card stayed open 48 of 48 times |
| 3. Your place | Kept in every try from the App Switcher whose essay had loaded, 15 of 15 |
| 4. The new pages | All 11 essays and all five experiments look right |
| 5. First start with no network | Right on three devices. "octopus" finds "Artificial Minds and the Law" |
| 6. Icon and widget | Right in every look and every size |
| 7. Store pictures | Two screens with the lines placed, and two at rest |

**What can wait:** six small things in the opening, and the ones named in parts 2, 3 and 4. The one I would mend first is fault 1 of part 1. Main has moved to `4b311d11` since I began, and that commit changes what a tap does during the opening. By its code it mends fault 1. I did not walk it. If a build made from it goes to Apple in place of build 69, a short look at the opening there is enough.

**What I could not test:**

- A real iPhone or iPad. So I did not see a hot device, 120 pictures a second, the light that follows the tilt, or the real colors.
- VoiceOver itself. The Simulator has none. I read what iOS hands to it.
- Airplane Mode itself. I used the app's own switch for no connection.
- The App Switcher on iPhone SE, and the medium and large widget on the Duo by a tap.
- A tint of another color for the icon.

## Part 1. The opening

**No flash, and the name lands without a jump.** I started the app from rest 232 times with nothing done in between. Every start ended on Home.

### Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | A tap while the three dots bounce on white opens something that the reader cannot see. In the middle of the screen it is an essay. Lower down it is a card of Home. The opening ends, Home shows for a tenth of a second, and the essay comes up over it. While the television is in sight the same tap only ends the opening. | iPhone 17 Pro Max, where "Continue reading" stands in the middle of Home | Start the app. Tap the middle 3.2 to 4.4 s after the tap on the icon | The essay 6 of 6. A card 5 of 5 with the tap at three quarters of the height. iPhone SE 0 of 12, because no button lies there | [From the dots to the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-tap-white.jpg) | Can wait |
| 2 | A turn while the television is in sight shows a torn picture for 0.3 to 0.9 s. The television is pulled long on iPad mini and the closed Duo, a part of the screen is black on the iPhones, and a white corner stands beside the red on all. Then the opening plays on as it should. | iPhone SE, iPhone 17 Pro Max, closed Duo, iPad mini | Start the app. Turn the device 0.7 to 2.6 s after the tap on the icon | 11 of 14. Later than that 0 of 7 | [Six pictures of it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-turn.jpg) | Can wait |
| 3 | The way back to an essay shows four screens in two seconds: the television, the name alone in the middle, Home, and then the essay from below. The television fades through the name, so the name stands on the eyes for a moment. | Every device | End the app in an essay. Start it again | 12 of 12 on iPhone 17 Pro Max | [Back to an essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/back-to-essay.jpg) | Can wait. The essay and its place are right |
| 4 | The television stands double for 0.05 to 0.15 s. The system's launch picture fades out while the app's own television already moves. | iPhone SE, iPhone 17 Pro Max, iPad mini upright | Start the app | 5 of about 110 starts that I could measure, 0 of 20 on iPad mini on its side, 1 of 32 on the Duo | [Double](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-double.jpg) | Can wait |
| 5 | The column of tabs stands on the white from the moment the white comes up, while the dots still bounce and the name is not there yet. On an iPhone and an iPad the white covers the tabs until Home comes. | The Duo, closed and open | Start the app | Every start | [The closed Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-duo-tabs.jpg) | Can wait. It looks tidy, and only Astra can say whether it is meant |
| 6 | The red gets a little darker when the app takes over from the launch picture, from 185 to 169 of 255, within a tenth of a second. | Every device | Start the app | Every start | The picture of fault 4 | Can wait. It may be the Simulator's colors |

### What I tried

| What I did | How often | What I saw |
|---|---|---|
| Ended the app, tapped its icon and filmed until Home was still | 20 each on iPhone SE, iPhone 17 Pro Max, iPad mini upright and iPad mini on its side | Home, 80 of 80. No white and no black picture between the icon and Home. Home is still 5.2 to 6.2 s after the red begins |
| The same on the Duo | 60 closed, 32 open | Home, 92 of 92. I have films of 20 closed and 12 open starts, and quick pictures of 20 more closed ones. No white and no black picture |
| The same with a start by the test tool | 20 each on iPhone SE, iPhone 17 Pro Max and iPad mini upright | Home, 60 of 60. No flash |
| Measured where the name stands in each picture at the end | The 140 films of the iPhones and iPad mini, and the 32 films of the Duo | Its last steps get smaller and smaller, for example 14, then 7, then 2 points, and then it rests. No jump |
| Tapped the middle, or lower down, 0.6 to 4.4 s after the tap on the icon | 23 on iPhone SE, 19 on iPhone 17 Pro Max, 8 on iPad mini, 4 on the closed Duo | The opening ends and Home stands there. Fault 1 is the one exception |
| Left for the Home Screen 0.5 to 4.2 s after the tap on the icon and came back | 6 on iPhone SE, 6 on iPhone 17 Pro Max, 4 on iPad mini, 3 on the closed Duo | Home at once, without the opening, 19 of 19 |
| Turned the device 0.7 to 4.1 s after the tap on the icon | 6 each on iPhone SE, iPhone 17 Pro Max and iPad mini, 3 on the closed Duo | The opening plays on and ends on Home, right on its side and upright again, 21 of 21. Fault 2 shows on the way |
| Opened the closed Duo 1, 2 and 3.3 s after the tap on the icon | 3 | Home stands right on the open screen, 3 of 3 |
| Looked at what VoiceOver could find 1, 3 and 6.5 s after the tap | iPhone SE, iPhone 17 Pro Max | Home's own words and buttons from the first look on. The opening does not hide them |
| Reduce Motion on | 3 each on iPhone SE, iPhone 17 Pro Max and iPad mini | No opening. The television fades through the name to Home in about 2 s |
| The largest text | 3 each on the same | The opening ends on Home with the large text, 9 of 9 |
| Kept the Mac's processor busy | 4 each on the same | The opening takes up to a second longer and ends on Home, 12 of 12 |
| Made the app take 8 s to load | 2 each on the same | The name waits in the middle until Home is there, and Home is clear 11 to 12 s after the red began, 6 of 6. The opening did not stand over a Home that was ready |
| Started the app by a link to an essay, to the gallery and to an experiment | 3 each on the same | No opening, and the named page each time |

## Part 2. Home under a turn

**The mend holds.** Home came to its top every time, and an open card stayed open.

| What I did | How often | What I saw |
|---|---|---|
| Scrolled Home down, tapped the logo, and turned the device 0.10, 0.25, 0.40 or 0.55 s later, while the list still ran | 10 each on iPad mini, the closed Duo, the open Duo, iPhone SE and iPhone 17 Pro Max | At the top after the turn and after the turn back, 50 of 50 |
| The same, and opened or closed the Duo in place of the turn | 10 | At the top, 10 of 10 |
| Opened a card low on Home, then turned the device and turned it back | 10 each on iPad mini, the closed Duo, the open Duo and iPhone 17 Pro Max, 8 on iPhone SE | The card stays open and comes back to the same place, 48 of 48. On the open Duo the list beside it comes back 151 points higher, so the red row of the open card stands just below the screen, 10 of 10. It can wait |
| Opened a card low on Home on the closed Duo, then opened the Duo and closed it | 1 | The card stays open, and its row shows in the list beside it |

## Part 3. Your place in a long essay

**The place is kept.** After the App Switcher the essay comes back at the same point.

| What I did | How often | What I saw |
|---|---|---|
| Threw the page with two to seven flicks, opened the App Switcher while it still glided, and threw the app away there. Then started it again | 10 on iPad mini | Back at the same point 9 of 10. At the very end of an essay 183 points higher, 1 of 1 |
| The same | 6 on iPhone 17 Pro Max | Back at the same point, 5 of 5. Once I ended the app before the essay had loaded, so I could not see its place |
| The same flicks, then the Home button while the page glided, and the app ended 0.9 to 1.9 s later. iPhone SE has a button, and my test cannot press it twice fast enough for the App Switcher | 5 on iPhone SE | Back within 90 points, 5 of 5 |
| The app ended at once in front, in the middle of the glide. A reader cannot do this, but the system can | 5 on iPhone SE | Back 90, 143, 350, 1,046 and 1,761 points above the last picture. The two large ones were at 3,000 points a second and more, so the app keeps the place about twice a second |
| Left by a swipe up to the Home Screen while the page still glided, then ended the app | 10 on iPad mini, 6 on iPhone 17 Pro Max | Within 64 points 15 of 16, and 183 points higher at the very end of an essay once |

One small thing beside it: who stands at the very end of an essay comes back 183 points higher on iPad mini and 475 points higher on iPhone SE. That was 3 of 3 times. The list "Continue reading" is still in sight. It can wait.

## Part 4. The new pages in the app

**All 11 essays and all five experiments look right.** No picture is missing, no text is cut, and every page reaches its end.

| What I did | Where | What I saw |
|---|---|---|
| Opened each of the 11 essays, looked at its top, at four places further down and at its end | iPhone SE, iPhone 17 Pro, iPad Pro 13-inch. The opening essay, "Folding a Protein" and "Same Camera" on the closed Duo too | Right, 36 of 36 |
| Played each of the five experiments to its last page | iPhone SE, iPhone 17 Pro, iPad Pro 13-inch, the closed Duo | Each step works. One press in The Mirror Search was lost, see below |

One press was lost, and I could not bring it back. In The Mirror Search, step 7, I typed a line and pressed "See both lines" while the keyboard was up. On iPhone 17 Pro the press closed the keyboard and did nothing else: [before and after the press](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/mirror-press-lost.jpg). In all the other tries the first press counted, 29 of 29: 8 on iPhone 17 Pro, 8 on iPhone 17 Pro Max, 7 on iPhone SE, 5 on the closed Duo and 1 on iPad Pro 13-inch. A second press would have done it. It can wait.

## Part 5. The first start with no network

**It works.** I removed the app, installed it, cut it off from the network before its first start, and started it by its icon. The app sent no request, and the log of the website's copy shows none.

| What I did | Where | What I saw |
|---|---|---|
| First start | iPhone SE, iPhone 17 Pro Max, iPad mini, once each | The opening, then Home with its drawings and the line "No connection. What is kept still opens." |
| Artificial Minds and the Law, from top to end | The same | Whole, with its pictures |
| Folding a Protein, Folding a Shirt, the top and the contents | The same | Whole |
| All five experiments, played to the end | iPhone 17 Pro Max, iPad mini. The first three on iPhone SE, where my finger missed the other two | Each works to its last page |
| Search for "octopus" | The same three devices | 2 results, and the first is "Artificial Minds and the Law", 3 of 3 |
| Gallery, Latest, Experiments | The same | All three are there, and the Gallery has today's picture |

The Simulator has no Airplane Mode. I used the app's own switch for no connection and turned off the website's copy as well.

## Part 6. The icon and the widget

**Both are right.** Each widget opens the picture that it shows.

| What I did | Where | What I saw |
|---|---|---|
| Set the icons to default, dark, clear and tinted | iPhone SE, iPhone 17 Pro Max, iPad mini | [The television in all four](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/icon-styles.jpg). The rim is whole, the eyes read well, and no loose line stands at the edge. Dark looks like default. The tint was the gray that the Simulator starts with, because my test found no slider for its color |
| Added the widget in small, medium and large | iPhone SE, iPhone 17 Pro Max, the closed Duo | "Before It Falls" in each, whole, with its name |
| Added it in small, medium, large and extra-large | iPad mini | The same |
| Tapped it with the app closed and with the app running | Each size twice on iPhone SE, iPhone 17 Pro Max and iPad mini, the small one once on the closed Duo | "Before It Falls" opens, 21 of 21, after about 2.6 s closed and 1.5 s running |
| Looked at it with dark, clear and tinted icons | iPhone SE, iPhone 17 Pro Max, iPad mini | The picture keeps its colors. Its border is light in default and dark, and glass in clear and tinted |

My test could not tap the medium and the large widget on the Duo.

## Part 7. Two screens for the store pictures

Where the Light Begins in the app at `984a6a04`, with the black line below the bee and the red line right below the crow. Each is the whole screen at full size, a PNG in RGB with no alpha, at 9:41 with a full battery and full signal. No finger and no test label is in sight.

| Screen | With both lines placed | Before the first move |
|---|---|---|
| iPhone 17 Pro, 1206 x 2622 | [iphone-lines.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/iphone-lines.png) | [iphone-rest.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/iphone-rest.png) |
| iPad Pro 13-inch upright, 2064 x 2752 | [ipad-lines.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/ipad-lines.png) | [ipad-rest.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/ipad-rest.png) |

Three things for Astra:

- "Beside the crow" can also mean the line above it. These two have it there: [iphone-lines-red-above-crow.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/iphone-lines-red-above-crow.png) and [ipad-lines-red-above-crow.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/ipad-lines-red-above-crow.png). The text is the same.
- The iPhone shows one text at a time, the one of the line that moved last. In iphone-lines.png it belongs to the red line. [iphone-lines-text-of-black.png](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/store/iphone-lines-text-of-black.png) has the text of the black line. The iPad shows both texts.
- iPadOS draws a small curved mark in the lower right corner of the iPad screen and the app's name in its status bar. Both belong to the system, and both are in the pictures.
