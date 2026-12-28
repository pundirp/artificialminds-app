892a6d76 is ready for App Review: yes.

All eleven steps of the review notes hold on all four devices, and both faults of WALK-8 are gone. I found two new faults. Neither shows in the eleven steps, neither stops the app, and both can wait for the next build.

I walked `main` at `892a6d76` on 27 and 28 December 2026, on simulators. I made the build myself from that commit. The site's copy stood at `ec7846c`.

## The faults

1. **Turn the device right after a swipe, and the essay can count as read. It can wait for the next build, and I would mend it first there.** On iPhone 17 Pro, iPhone SE, iPad mini and the open iPhone Duo. These are the steps on iPhone 17 Pro:
   1. Hold the phone upright. Search for "Lobsters, octopus" and open the first line found. It stands past the middle of "Artificial Minds and the Law".
   2. Read for twenty seconds, then swipe once.
   3. Turn the phone on its side within a second, and go Home.

   Home now offers "Who Learns Faster, a Toddler or a Chatbot?", as if the first essay were finished. The essay itself still opens at the reader's line. [iPhone 17 Pro: the essay, turned, Home, the essay opened again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/turn-after-swipe.jpg).

   With a part of the appendix open the place is lost too. I opened "Sources" by Contents near the start of "A Likely Story", scrolled in it, turned the phone and went Home. The next time the essay opened at its end. [iPhone 17 Pro: the place, the part, turned, Home, Home upright, the essay opened again and scrolled](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/turned-place.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52204192351/round-1/mini/009-h1-home.jpg), [the open Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52204192351/round-1/duo/009-h1-home.jpg).

   | What I did | Home no longer offered the essay |
   |---|---|
   | In the essay, a turn up to a second after a swipe | 9 of 9 |
   | In the essay, a turn three seconds or more after a swipe | 0 of 21 |
   | In the essay, a swipe and no turn | 0 of 12 |
   | In a part, a turn one or two seconds after a swipe: iPhone 17 Pro and SE | 4 of 10 |
   | The same on iPad mini | 5 of 12 |
   | The same on the open Duo | 5 of 9 |
   | The same on iPad Pro 13 | 0 of 5 |

   The script in `Contract/reader.js` explains it. A place that is still waiting from the swipe is worked out after the turn (`flushPlace` in `retainThroughLayout`). The page is then shorter or longer, and the old scroll position can already stand at the essay's end. So `atEnd` answers yes for a moment. Both are older than the fold, so the build of WALK-8 probably has this fault too.

   Two notes on the counts. I left out six tries in which my own fast swipes may have shown the essay's end. And without a turn in the part the place was kept eight times out of nine. The ninth was on the open Duo.
2. **The link "Appendix" makes an essay count as read. It can wait for the next build.** On iPhone 17 Pro and iPad mini. These are the steps:
   1. Open "Your Order Is on the Truck" and read a little. Go Home, and Home offers that essay.
   2. Go back to the essay. In the list of contents on the page tap the word "Appendix".
   3. Go Home.

   Home now offers "Folding a Protein, Folding a Shirt". The essay from the first step opens at its appendix, and the reader's place in it is gone. [iPhone 17 Pro: Home before, the link, after the tap, Home after, the essay opened again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/appendix-link.jpg). "Folding a Protein, Folding a Shirt" did the same on iPad mini, also after I quit the app. [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52204192351/round-2/mini/007-lb-start.jpg). "A Likely Story" did it on iPad mini. "How Attention Works in a Transformer" has the same link, and I did not try it. The links to a single part, like "B. Words to know", do not do this. The app's script tells a look at the appendix from reading by the part that the link leads to, and this link leads to the heading above the parts (`look` in `Contract/reader.js`).

## The eleven steps on four devices

Each step ran on a fresh install, by the words of the review notes at this commit.

| Step | iPhone 17 Pro | iPhone SE | iPad Pro 13 | iPad mini | The words |
|---|---|---|---|---|---|
| 1. Offline | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/pro/004-r1-essay-open.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/se/004-r1-essay-open.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/ipad/004-r1-essay-open.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/mini/004-r1-essay-open.jpg) | fit |
| 2. Home | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/pro/012-r2-band.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/se/012-r2-band.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/ipad/012-r2-band.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/mini/012-r2-band.jpg) | fit |
| 3. Reader | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/pro/020-r3-down-2.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-1/se/020-r3-down-2.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/ipad/022-r3-contents.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-1/mini/022-r3-contents.jpg) | fit, one small remark below |
| 4. Share | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/pro/005-r4-share.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/se/005-r4-share.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/ipad/005-r4-share.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/mini/005-r4-share.jpg) | fit |
| 5. Menu | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/pro/013-r5-menu.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/se/013-r5-menu.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/ipad/013-r5-menu.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/mini/013-r5-menu.jpg) | fit |
| 6. Settings | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/pro/024-r6-settings.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-2/se/025-r6-settings.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/ipad/023-r6-settings.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-2/mini/023-r6-settings.jpg) | fit |
| 7. Search | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/pro/003-r7-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/se/003-r7-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/ipad/003-r7-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/mini/003-r7-typed.jpg) | fit |
| 8. Gallery | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/pro/010-r8-note.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/se/010-r8-note.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/ipad/010-r8-note.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/mini/010-r8-note.jpg) | fit |
| 9. Experiments | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/pro/024-l9-marker.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-3/se/024-l9-marker.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/ipad/024-l9-marker.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-3/mini/024-l9-marker.jpg) | fit |
| 10. Widget | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-4/pro/013-r10-done.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-4/se/012-r10-placed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-4/ipad/012-r10-placed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-4/mini/012-r10-placed.jpg) | fit |
| 11. Spotlight | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-4/pro/018-r11-typed.jpg), see below | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193095209/round-4/se/018-r11-typed.jpg), see below | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-4/ipad/018-r11-typed.jpg) | [holds](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52193426674/round-4/mini/018-r11-typed.jpg) | fit, one small remark below |

**Step 3.** "The list button opens and closes Contents." These words were my own proposal, and they fit an iPad only. On an iPhone Contents is a sheet that covers the button, and the X closes it. A reviewer will find the X, so the words can stay. "The list button opens Contents" would be true on both.

**Step 11.** On an iPhone iOS puts its own suggestions and three websites first. The essay stands below them, under the heading "Artificial Minds" and behind the keyboard, so on an iPhone a reviewer must scroll to see it. On both iPads it stands in sight. "Scroll below the websites" would help.

## The two faults of WALK-8

1. **The back arrow in an iPad's window: gone.** I took the same steps on iPad Pro 13 and iPad mini: the app in the left half of the screen, Search, "memory", the first line found. The arrow and the app's name now start to the right of the window's three buttons. One tap on the arrow led back to Search, with the word still there. A tap on the name led Home. The same holds in a wide window, and on Latest, Gallery and Home. [Both iPads: the essay, and after one tap on the arrow](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/window-arrow.jpg), [the wide window](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52195232848/round-1/ipad/016-fw-essay-wide.jpg).
2. **One Escape: gone.** With the Menu over an essay, one Escape closed the Menu, and the essay stayed at its place. A second Escape left the essay. The same held for Share, for Settings, for the system's own share sheet, for Share over an experiment and for a picture's share sheet. With a part of the appendix open and the Menu over it, three presses closed the Menu, then the part, then the essay. [Both iPads: the Menu, and after one Escape](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/escape-menu.jpg), [the part still open after the Menu has gone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52195232848/round-2/ipad/018-ep-1.jpg).

## The folded appendix as a reader meets it

I walked it on iPhone 17 Pro, on iPad mini upright and on its side, on iPhone Duo folded and open, and on iPhone SE and iPhone 17 Pro Max. I read "Same Camera, New Lens" screen by screen from its title to its end and through all four parts. I read sixty screens each of "A Talking Machine of Your Own" and "Folding a Protein, Folding a Shirt". I came to the ends of the other essays by fast swipes, and opened, read and closed their parts there.

- **The list.** It is short and easy to take in: a letter, a title and a plus on a line of its own. It fits on one screen of an iPhone. [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/pro/075-rd-list.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/037-wt-appendix.jpg), [folded Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/duo/055-sw-list.jpg).
- **Open, read, close.** The row I tapped stayed under my finger, the plus turned into a red X, and a thin box stood round the part. When the app's bar goes away the slim bar takes its place, and when the app's bar returns the slim bar hangs under it. Its line shows how far the reader is in the part. The X and the row itself both close the part, and the row comes back into sight. [Open](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/pro/076-rd-a-opened.jpg), [the slim bar alone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/pro/077-rd-a-d3.jpg), [under the app's bar](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/pro/078-rd-a-bar-back.jpg), [closed](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/pro/079-rd-a-shut.jpg).
- **A second part.** With one part open I tapped the next row at its end. The first part closed, the second opened, and the row stayed where my finger was. [Before](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/duo/057-sw-before.jpg), [after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/duo/058-sw-next.jpg).
- **By a link in the text.** The part opens at its top and offers "Back to the essay", in the part and in the slim bar. That button leads back to the very line. [The part](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/003-wl-tapped.jpg), [back in the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/008-wl-back.jpg).
- **By Contents.** The part opens at its top, and the dot in Contents moves to it. [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/015-wc-to-sources.jpg).
- **By Search.** I searched for "Lobsters, octopus" and tapped the line under "Sources". The part opened at that very line, with the line marked, on iPhone 17 Pro and iPad mini. After a turn and back, and the X, Home offered the essay. [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52215524473/round-1/pro/004-s3-open.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52215524473/round-1/mini/004-s3-open.jpg). One small thing can wait. On iPhone 17 Pro the X left me under the list this once, at the foot of the page. [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52215524473/round-1/pro/009-s3-shut.jpg). In my other tries the row came back into sight.
- **Turned in the middle of a part.** The same lines stay at the top of the screen, and they are still there after the turn back. [Before](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/017-wc-down2.jpg), [on its side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/018-wc-turned.jpg), [turned back](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/019-wc-turned-back.jpg).
- **Quit in the middle of a part.** The app starts again in the same essay, at the line where the reader left the essay itself, and the list is closed. Home offers the same essay. The two faults above are the exceptions. [Started again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/011-wl-start.jpg), [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52197047122/round-1/mini/012-wl-home.jpg).
- **In half of an iPad's screen.** With the app's bar away, the slim bar starts to the right of the window's three buttons, on both iPads. One tap on its X closes the part. Two small things can wait. In half of an iPad mini's screen the bar has so little room beside "Back to the essay" that the title is cut to "H..". And when a link opens a part while the app's bar is away, the word "Appendix" stands under the window's buttons until the reader scrolls. [iPad mini twice, with the app's bar, and iPad Pro 13](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-9/slim-half.jpg).
- **One row that Contents does not list.** The appendix of "Can Artificial Minds Feel? Search Me." has a row "Sources", and Contents shows no appendix for this essay. The website has the same gap in its site map. It is small and it can wait. [The row](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52198460578/round-2/pro/001-fe-list.jpg).

## A reader who cannot see

I read the lists of what VoiceOver is given, on the closed list, on open parts and with the slim bar in sight. VoiceOver itself does not run on a simulator.

- **The closed list.** The order is right: the heading "Appendix", then each row, then "Continue reading". Each row is a heading of the third level that holds one button, named by its letter and title, like "B Sources". The page marks the button as collapsed or expanded, and my tool cannot show how VoiceOver says it.
- **A closed part is silent.** None of its words are in the list. When a part opens, its words come right after its row, and the other parts stay silent.
- **The slim bar.** It gives its letter, its title, "Back to the essay" when there is one, and a button "Close". These stand after the page's last line, so a reader who swipes from the row goes into the part and reaches the bar only at the very end. The row itself closes the part too, so nobody is shut in. The name "Close" alone does not say what it closes, and on an iPad Contents has a "Close" too. "Close Sources" would be clearer. It is the website's, it is small, and it can wait.
- **The place of a row.** After some fast swipes to the end of an essay, the system told my tool that the three rows stand about 48 points lower than they are drawn. That was so on iPhone 17 Pro Max and on the folded Duo, also after eight seconds at rest, and on iPhone 17 Pro Max it was right again after one longer scroll. At the start and in the middle of the essay the places were right. A finger on a drawn row always opened that row. VoiceOver draws its frame by the same numbers, so its frame may stand too low there. That has to be looked at on a real iPhone, and it can wait.

## The words that Apple reads

I held `Submission/LISTING.md`, `Submission/REVIEW-NOTES.md` and `Submission/APP-PRIVACY.md` against this build. I found no untrue sentence.

- **The listing.** The counts are right: twelve articles, five experiments, 99 pictures from eight makers, a canon of 70 books and three sizes of widget. The drawings on Home do move. The app is for iPhone and iPad with iOS 26, and it is light only.
- **The review notes.** The block for Apple holds 3,355 characters, under the limit of 4,000, all of them plain. Every step holds, as the table shows. The one loose phrase is the list button of step 3 on an iPhone.
- **Privacy.** The counting is off in this build, the app holds nobody else's code, and its privacy lists name no data that is collected. So "no data collected" is true. "Send a message" opens the site's form in Safari. I read that in the code and did not press it.

Three lines in the folder are out of date. Apple sees none of them, so they can wait. `LISTING.md` says 18 bundled pages, and there are 19. The head of `REVIEW-NOTES.md` says it was checked against `53556c3c`. `CHECKLIST.md` says the pages come from the site's commit `79bde42`, and they come from `ec7846c`.

## The three newer pages

I walked them on iPhone SE in this build, and two of them on iPhone 17 Pro Max too. All three are right.

- **Human or Machine?** With all ten chosen the page gave "Your score: 6 of 10", and with nine chosen it counted nine. With nothing chosen, "Reveal anyway" shows every answer and the bar says "Answers revealed". [All ten](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/max/042-hpm-after-001.jpg), [nine](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/se/018-hp-after-001.jpg), [nothing chosen](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/se/009-hm-reveal.jpg).
- **Where the Light Begins.** The line and the marker follow the finger, the words under them change, and both stay where I left them. [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/se/027-l9-marker.jpg).
- **A Likely Story.** The two passages and the question under them fit iPhone SE. On iPhone 17 Pro I answered both questions, and the page said which passage the machine wrote. [The question](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/se/038-lk-ns.jpg), [the answer](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52211672732/round-1/pro/014-q-answer2.jpg).

## iPhone 17 Pro Max and iPhone Duo

I walked every tab, a card on Home, one essay, one experiment, a picture with its note and its menu, Search, the Menu, Settings and Share. I turned the device to the left, to the right and back on each of the first seven. Nothing was cut or lost, and a sheet that was open stayed open.

- **iPhone 17 Pro Max:** [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/002-x-home.jpg), [Home on its side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/004-x-home-left.jpg), [a card](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/023-x-card-left.jpg), [the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/029-xe-left.jpg), [the experiment](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/046-xx-left.jpg), [the viewer](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/max/051-x-note-left.jpg).
- **iPhone Duo, folded:** [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/duo/002-x-home.jpg), [a card on its side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/duo/023-x-card-left.jpg), [Contents on its side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/duo/040-xe-contents-left.jpg), [the experiment](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/duo/046-xx-left.jpg), [the viewer](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-1/duo/051-x-note-left.jpg).
- **iPhone Duo, open:** [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/002-x-home-open.jpg), [a card](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/022-x-card-open.jpg), [Contents](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/039-xe-open-contents.jpg), [the experiment](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/048-xx-up-open.jpg), [the viewer](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/050-x-note-open.jpg), [Share](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52201236625/round-2/duo/060-x-share-open.jpg).

## What I could not test

- **A real iPhone or iPad.** Everything ran on simulators with my own build. I did not see a build from TestFlight.
- **VoiceOver itself.** I read the list of what it is given. I did not hear it.
- **Real airplane mode.** Step 1 ran with the app's own switch for tests, which cuts its network.
- **The live website.** The app showed the public copy of the site at `ec7846c`, served from the same Mac.
- **What leaves the app.** I did not press Send a message, the rows of Share that open another app, or the links to other websites.
- **Full Keyboard Access.** The simulator does not pass my Tab key to it, as in WALK-8.

## Open questions

1. Should the two faults above wait for the next build, as I suggest, or be mended first?
2. Should the review notes say "The list button opens Contents" in step 3 and "Scroll below the websites" in step 11? Both would help a reviewer with an iPhone.
3. Should the button of the slim bar say what it closes, like "Close Sources"? This is for the website.

## For the owner's ten minutes with a real iPhone

1. **The opening.** Close the app fully and open it, three times. Look for a white page before the drop falls.
2. **The folded appendix.** Open "Same Camera, New Lens" and scroll to its end. Open part A, read down in it, close it with the X, and see that the list comes back under your eye.
3. **A turn after a swipe.** Read past the middle of an essay that you have not finished. Swipe once, turn the phone on its side at once and go Home. This is fault 1. Decide whether it waits for the next build.
4. **VoiceOver.** Turn it on, open one part of an appendix and swipe through the first lines. Listen for "collapsed" and "expanded" on the rows, and see whether the frame stands round the row it speaks.
5. **Spotlight.** Open the app once, wait a minute, swipe down on the Home Screen and type "Aldous Finch". Scroll below the websites and tap the article.
6. **The gallery with no connection.** Turn on "Keep the gallery's pictures offline" in Settings, wait until it is done, turn on airplane mode and open a picture that you have not opened before.
7. **Send a message.** Tap the row in Settings and see that Safari opens with the form.
