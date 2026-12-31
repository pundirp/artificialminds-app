**No.** Nothing here has to be mended before the app takes these pages in. I found three small faults in the new menu, and all of them can wait.

# WALK-17: the website's new menu, live (brief 17)

I walked artificial-minds.org at commit `e2a408e`. On the phones and iPads I used Safari in the Simulator: iPhone SE, iPhone 17 Pro Max, iPhone Duo closed and open, iPad mini and iPad Pro 13. On the Mac I used real Safari 27.0.1 on a rented Mac, and the Mac's bare web engine for the pictures and the widest windows, because Safari takes only white pictures there. Before each walk I compared eleven live files with the files of that commit, and they were the same.

## Faults, the worst first

| | What | Where | Picture | Before the app? |
|---|---|---|---|---|
| 1 | The experiment cards are larger than the article cards. They stand three and two, as wide as an article's card and a quarter to a third taller. The brief wants them smaller | Menu in windows from 561 to 640 points wide. That is the closed Duo on its side, and a small window on a Mac or an iPad | [a window 575 wide, then the Duo with its articles and with its experiments](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-17/1-larger-than-articles.jpg) | Can wait |
| 2 | What a finger touched last goes on looking pointed at. A scroll that begins on Contents leaves that row underlined. The line Experiments is gray before the first press and black after it, also when it is closed again | Contents: iPad mini. The line: every device | [before and after, both](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-17/3-stays-pointed-at.jpg) | Can wait |
| 3 | The menu can be pushed 17 points sideways, and its left edge no longer stands under the logo. It happens when the window is drawn narrower with the menu open, and stays until the menu is closed | Front page on the Mac with scroll bars that always show, and only while the window is up to three points lower than the menu. I got it at 1836, 1822 and 1612 points wide, 9 times. A menu that is opened at such a size is right | [the menu beside the logo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-17/2-seventeen-points.jpg) | Can wait |

## Job 1. The menu, by finger

| | How often | What came out |
|---|---|---|
| Front page, the essay, The Mirror Search, Artificial Minds and the Law, Your Order Is on the Truck: open, down to the foot, Load more, down again, a pull past the end, X, open again | 20 rounds: once each on iPhone SE, iPhone 17 Pro Max, the closed Duo and iPad mini | On the phones two rows of two articles, and three and two experiments. On the iPad three articles and five experiments in one row. Nothing slides sideways. The last card stands free above Safari's bar everywhere, on iPhone SE by 33 points |
| The line Experiments | Opened, closed and opened again on both articles, on the same four devices | Plus, red X, plus. When it opens, the menu scrolls until the cards show. Each time the menu opens anew, the line is closed and Load more is back, 20 of 20 |
| The open Duo | Front page to the end, an article and The Mirror Search in part | Four articles and five experiments in a row, and the last card can be reached |
| An experiment from the menu, then Back | 16 times on the same four devices, from four pages | The right one opened in the same tab, and Back led to the same place with the menu closed. The 16th is the odd moment below |
| An article from the menu, then Back | 8 times | The same |
| Turned with the menu open: to the left, upright, to the right, with Load more pressed and with the line open | 24 turns, front page and one article on the same four devices | Load more stays pressed and the line stays open. The rows change to the right number of cards, and the last one can be reached |
| Closed with the X | 40 times | Always |
| Closed with a press beside it | iPad mini, and the Mac | Closes. On the phones the open menu fills the window, so there is nothing beside it |
| Closed with Back | Once on each of the four devices, and on the Mac | Back leaves the page, and the menu is closed with it. No Back closes the menu alone |
| Does the page behind move? | I laid the pictures from before and after over each other, 36 times | No. On iPhone SE I first saw five points. That was the page coming to rest after my own scroll, and after a wait of three seconds it was the same to the point in eight more openings |
| Safari's Page Zoom at 150 percent | iPhone 17 Pro Max: front page, one article, the essay's cards | Everything can be read and pressed. The articles then stand one to a row, so on the front page the first experiment comes after about three screens |
| The largest system text | iPhone SE and iPad mini | The site's text does not follow it. Safari's own bar grows, and the last card still stands free above it |
| Reduce Motion | iPhone SE and iPad mini, filmed | The menu, the line and Load more open at once, with no movement |
| VoiceOver's reading order and its press | iPhone SE and iPad mini | The cards are read with number and name, "1 The Mirror Search", as links. "Experiments" is a button. In real Safari on the Mac its state changes between open and closed with each press. Whether VoiceOver speaks that state I could not hear |

**One odd moment, not in the table of faults.** On iPhone SE, with the essay still loading, eight drags on the open menu moved the page behind it and left the menu where it was. That was once. In 26 more tries on the same phone, 18 of them on the essay, the menu moved every time.

**One thing that is Safari's own.** When a scrolled page on the closed Duo is turned to the left and then upright again, the page stands too far to the right, and Safari's buttons lie over the last words and over the site's own menu button, [four pages after the turn](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-17/4-duo-turned.jpg). A pull down puts it right. I saw it 8 of 8 times on the site. A bare page of mine, with no script and no styles, does the same, 3 of 3 times. So it is nothing to mend on the site.

**For the Duo.** The pink paper that shows when a page is pulled past its end also fills the strip beside the page, where the clock and Safari's buttons are. It lasts as long as the pull. I take it for meant.

## Job 2. The menu on the Mac

| | How often | What came out |
|---|---|---|
| Widths 575, 820, 1024, 1280, 1440, 1920, 2560, 3200 and 3840 | Front page, two articles, one experiment | On the front page one row of 3, 3, 4, 6, 6, 8, 11, 12 and 12 articles. No card is wider than 230 points from 1024 on, and Load more is gone when all twelve fit. On the other pages six stay in a row, 229 wide. Always five experiments in one row, apart from fault 1 |
| The width drawn slowly with the menu open | 245 widths, three times each | Nothing cut and nothing sideways, apart from fault 3 |
| The mouse over the cards | All cards of the menu on an article and on the front page, the five in the essay's Contents, and the four at the end of each experiment | They all lift in the same way. The card of the page one is on does not lift, because it leads nowhere |
| Tab, Enter and Escape alone | Once, on an article | The order is right and the ring can be seen everywhere. Enter opens the menu, the line, Load more and a card. After Load more the ring goes to the first new article. Escape closes the menu, and the ring returns to its button. Safari reaches links only with Option and Tab, unless its own setting is on |
| X, a press beside it, Escape, Back, the wheel | Once each | All close it but the wheel, which scrolls the menu and leaves the page still |

## Job 3. The Contents, and two mended things

| | How often | What came out |
|---|---|---|
| The five cards under the chapters | Each pressed once on five devices and at two widths on the Mac, 35 in all | Three and two on the phones, one row on the iPads and the Mac. Each opens its own experiment in the same tab. Back leads to the same place, to the point |
| The cards at the end of each experiment | All five on the Mac, and by finger on iPhone SE, the closed Duo and iPad mini | They lift under the mouse again. Three and two on the phones, one row on the iPads |
| Where the Light Begins with larger text, the Sources open | 48 times: 744, 820, 834, 1024 and 1032 wide, text from 100 to 200 percent, in real Safari and in the web engine. Once by finger on iPad Pro 13 | The gray frame stands round the words every time, [three of them](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-17/6-frame.jpg) |

## What I could not test

- A real iPhone, iPad or finger, and VoiceOver's own voice.
- The Mac at 3200 and 3840 in real Safari. The rented Mac stopped twice there, so those two widths are from the bare web engine.
- Larger text on an iPad by Safari's own Page Zoom. I made the text larger in the page itself.

A few visits of today in the site's counter are mine.
