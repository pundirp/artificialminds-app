# Walk 3, for brief 3: the app as App Review would see it

**No. I would not hand this commit, `2fce9d7`, to App Review yet.** The app is close. It never crashed, no screen came up blank and every tab, sheet and article opened. Four things stand in the way, listed below. The share panel, "Continue reading" and the back arrow are not on `main` yet. I walked them on the version that was up for the merge, and they add nothing to this list.

## What must be fixed first

1. **On an iPad, half the screen turns grey after a turn.** Type in Search, close it, turn the iPad, open the Menu or Search: the lower part of the sheet is grey and the list stops in the middle of a line. I saw it on simulators, on two kinds of iPad, and it is still there on the version waiting for the merge. [Search on iPad Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/013-k2-left-search.jpg), [the Menu on iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/042-reader-menu-miniside.jpg). The steps are in part 3.
2. **Two steps of the review notes don't hold.** Step 8 promises an "i" on a picture, and [today's picture has none](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/mini/021-viewer-labels-mini.jpg), as 19 of the 99 don't. Step 11 promises "Aldous Finch" in Spotlight, and [the simulator shows web results alone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-2/pro/045-r11-full-lower-labels.jpg). The first needs other words. The second needs one try on a real iPhone, and the step has to go if it fails there.
3. **Experiment 1 calls the app a browser tab.** "What you write stays in this browser tab and is gone when you close it" is the sentence guideline 4.2 is about, and step 9 of the notes sends the reviewer to this tab: [the sentence](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/005-x1-c8.jpg).
4. **An article you only glanced at opens deep inside the next time.** A reviewer who opens an article from Search, goes back and opens it again from the Menu lands in the middle of it, with no word why: [the article as it opened](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/pro/001-attention-open.jpg). The branch `fable/walk3-1223-h10` carries a fix, and I have not tested it.

One more thing must not slip in: the website's pages of today hide the top of every article in the app. The next section has the details.

## The ten pictures to look at first

1. [iPad: Search after a turn, grey below](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/013-k2-left-search.jpg)
2. [iPad mini: the Menu after a turn, cut by a hard line](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/042-reader-menu-miniside.jpg)
3. [iPhone: an article that opened at its Conclusion](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/pro/001-attention-open.jpg)
4. [Experiment 1: "this browser tab"](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/005-x1-c8.jpg)
5. [Today's picture without the "i" the notes promise](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/mini/021-viewer-labels-mini.jpg)
6. [Spotlight for "Aldous Finch": web results alone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-2/pro/045-r11-full-lower-labels.jpg)
7. ["The AI-Future Canon" with the website's new page: its title is gone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51407990593/top/ai-future-canon-site-new.jpg)
8. [iPad: the cat and mouse figure, an almost empty grey box](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/035-cat-next.jpg)
9. [iPhone SE: the large widget with a white band on each side](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-4/se/017-r11-home.jpg)
10. [The new Menu with the site's cards, on iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-2/mini/022-menu-calm.jpg)

## The website's new pages must not go into a build as they are

The update of 17:57 UTC today (website commit `a1e5db7`) hides the top 108 points of every article behind the app's bar. The title of "The AI-Future Canon" disappears whole. `main` and build 26 are safe today, because they show the pages they were built with and the website has no `app.json` that would bring newer ones.

- **Seen in** WebKit with the app's own `reader.css` and `reader.js`, at 402 by 874 points, run 51407990593: all eleven articles and the privacy policy move up by 108 points, and the experiments don't. The pink band in these pictures stands where the app's bar is: [the Canon today](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51407990593/top/ai-future-canon-bundle.jpg) and [with the new page](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51407990593/top/ai-future-canon-site-new.jpg), ["Who Killed Aldous Finch?" with the new page](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51407990593/top/who-killed-aldous-finch-site-new.jpg).
- **Why:** `Contract/reader.css` line 9 makes room under the bar with `body::before`. The website now uses the same `body::before` for the white paper behind the page, with `position: absolute`, so it takes no room any more. The waiting branch `fable/match-site-1223-h8` still has the old line.
- **A cure in the app:** make the room in a way a page can't take over, such as `padding-top` on `html`, and measure it on a page of the new kind.

## What was tested, and how

- **Commit:** `12a3e0d` on `main`, an unchanged Debug build. It holds `2a37bc87` (TestFlight build 26). Between the two, the app's own code changed in four lines of three files. The runs from 51432639419 on test `2fce9d7`, which adds the Menu's cards and thirteen new pictures, and the last ones test `5300df4`. `main` moved once more at 21:55 UTC, to `c771be6`. That change touched the tests alone, and the app in it is the one of `2fce9d7`.
- **Machine:** the owner's Mac runner, Xcode 27.3, iOS 27.3, simulators made for each run and deleted after it.
- **The site:** a copy of the public site repository on the same Mac, at `017b590` and in the later runs at `a1e5db7`. The live site was not visited.
- **Runs:** 51390461802 (blind half hour, iPhone 17 Pro and iPad Pro 13-inch), 51392251870 (the review steps, iPhone SE and iPhone 17 Pro), 51400889901 (iPhone Duo and iPad mini), 51411538784 (the leftovers and a second try at the review steps), 51427389106 (iPad and iPhone on their sides), 51432639419 (the largest text and Reduce Motion, on `2fce9d7`), 51434632395 (the Menu's cards beside the website, saving a picture, the marker), 51441547114 and 51443672215 (the website's share panel, and one figure on an open iPhone Duo), 51446486857 (the four newest changes beside the website, on `5300df4`), 51449090416 and 51451457481 (the same at the largest text, on an iPad's side and on the Duo), 51407990593 (the website's new pages in WebKit on Linux).

## 1. The fresh blind half hour

iPhone 17 Pro and iPad Pro 13-inch, a fresh install, run 51390461802. I froze this list before I opened any earlier report, and I had read only brief 3, the rules of the first two briefs, the review notes and the code that names the buttons. The marks N1 to N9 are new.

| | What a new reader would notice | Picture |
|---|---|---|
| N1 | iPhone: I opened "How Attention Works in a Transformer" from a search result and left after about two seconds. Later I opened the same article from the menu. It opened at its Conclusion, just before the appendix, and nothing says why. | [the article as it opened](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/pro/001-attention-open.jpg) |
| N2 | Experiment 1 says "What you write stays in this browser tab and is gone when you close it." The app has no browser tab. A reviewer who looks for a repackaged website will read that line as proof. | [iPhone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/005-x1-c8.jpg) |
| N3 | In "Same Camera, New Lens" the page numbers its parts 1 to 4. The Contents column beside it shows the same parts with no numbers, and its appendix with letters. | [iPad](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-2/ipad/026-camera-002.jpg) |
| N4 | A row in an article's own list of contents stays underlined after a finger has scrolled over it. In experiment 4 the row also stays red. It looks like a chosen row. | [article 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-1/pro/018-read-law-or-likely-008.jpg), [article 12](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-2/pro/032-camera-006.jpg), [experiment 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/044-x4-001.jpg) |
| N5 | iPad, Still Point: pinching a picture did not enlarge it, and the same pinch did on the iPhone. One try. **Taken back:** in run 51427389106 a wider pinch and a double tap both enlarged it on the iPad ([pinch](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/029-z-pinch-again.jpg)). | [iPad after the pinch](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-2/ipad/016-pic-pinched.jpg), [iPhone after the pinch](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-2/pro/018-pic-pinched.jpg) |
| N6 | The card at the top of Contents shows its drawing very small and pale on a pink tile. It is hard to see what it is. The version waiting for the merge has a larger card there. | [iPhone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-1/pro/021-read-contents.jpg) |
| N7 | iPad, Latest: a card across the whole width has two lines about the article, and two cards side by side have none. The page looks half filled in. | [iPad](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-1/ipad/029-latest.jpg) |
| N8 | iPad, Home: the open card for Still Point draws its pictures over two thirds of the column, and the lower quarter of the screen is empty. | [iPad](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-1/ipad/001-first-open.jpg) |
| N9 | The bar slides away in an article and stays in an experiment. | [an experiment scrolled](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/039-x3-005.jpg) |

**What an App Review reader would mark:** N2 first, because of guideline 4.2. The rest are matters of finish. Nothing crashed, no screen came up blank, every tab and every sheet opened, and with no connection the essay, the gallery and Home all opened with a clear line about it: [Home with no connection](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/pro/030-off-home.jpg).

**What works well:** the bar that slides away and comes back, Search as one list that shrinks as you type, a swipe back that returns to the search with its words kept, and the gallery that comes back at the picture you closed.

## 2. The eleven review steps, exactly as written

iPhone SE and iPhone 17 Pro, runs 51392251870, 51411538784 and 51434632395. Nine of the eleven steps work as written, step 8 holds for most pictures and step 11 can't be shown on a simulator.

| Step | iPhone SE | iPhone 17 Pro | What I saw |
|---|---|---|---|
| 1. Offline | works as written | works as written | With no connection an essay, an experiment, Search and the gallery all open, and Home says "No connection. What is kept still opens.": [essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-1/pro/004-r1-essay-000.jpg), [experiment](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/008-r1x-begun.jpg), [Search](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/011-r1-search-typed-2.jpg), [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/006-r1-airplane-2.jpg). I used the app's own switch for tests, because a simulator has no Airplane Mode. |
| 2. Home | works as written | works as written | [the card](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/015-r2-band-2.jpg), [a tap on it opens the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/016-r2-card-tapped-2.jpg), [the logo returns to Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/017-r2-logo-2.jpg) with every card closed. |
| 3. Reader | works as written | works as written | The bar slides away, a small scroll up brings it back, the list button opens Contents and the swipe from the left edge goes back: [down](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-1/se/022-r3-down-2.jpg), [up](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-1/se/023-r3-up.jpg), [Contents](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-1/se/024-r3-contents.jpg). |
| 4. Share | works as written | works as written | The menu has the seven entries in the order of the notes, and the same menu opens at the end of the essay: [the menu](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/se/002-r4-share.jpg), [the system sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/pro/006-r4-more.jpg), [at the end](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/pro/010-r4-end-share-menu.jpg). I did not press Email, WhatsApp, LinkedIn, X or Bluesky. |
| 5. Menu | works as written | works as written | [the menu](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/se/013-r5-menu.jpg), [the site map](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/pro/018-r5-map.jpg). |
| 6. Settings | works as written | works as written | "44 MB" stands beside the button before anything is fetched: [Settings](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/pro/020-r6-settings.jpg). The privacy policy opens in the app and a swipe returns to Settings: [the policy](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-2/pro/027-r6-privacy.jpg). I did not press Send a message, because it opens the live site. |
| 7. Search | works as written | works as written | "thermostat" gives one result, in "Where the Light Begins", and it opens there: [the result](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-3/se/004-r7-list.jpg). |
| 8. Gallery | differs for some pictures | differs for some pictures | **19 of the 99 pictures have no note, so they have no "i".** Today's picture, the first one a reviewer taps, is one of them: [no "i"](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/mini/021-viewer-labels-mini.jpg). True words: "On a picture that has a note, the 'i' shows it." The introduction, the note, Copy link and the question for Photos all appear: [the note](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-3/se/011-r8-note.jpg), [the question](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-3/se/016-r8-permission.jpg). With "Allow", "Saved to Photos" stands under the picture: [saved](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/051-r8c-saved.jpg). With "Don't Allow", the app says so clearly and offers Settings: [the refusal](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-3/se/018-r8-saved.jpg). |
| 9. Experiments | works as written | works as written | [the red line dragged](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/056-r9c-line.jpg), [then the marker](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/057-r9c-marker.jpg). |
| 10. Widget | works as written | works as written | Three sizes, called "Today's picture", and the large one sits on the Home Screen: [in the gallery of widgets](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-4/pro/013-r10-large.jpg), [on the Home Screen](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-4/pro/016-r10-on-screen.jpg). On the iPhone SE the large picture has a white band on each side, and on the iPhone 17 Pro it fills the widget: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51392251870/round-4/se/017-r11-home.jpg). |
| 11. Spotlight | cannot be shown on a simulator | cannot be shown on a simulator | "Aldous Finch" and the whole title "Who Killed Aldous Finch" give web results alone, on two runs and with ten seconds to wait: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-2/pro/045-r11-full-lower-labels.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/se/050-r11-full-lower-labels.jpg). The app's code does hand its items to Spotlight. **A person has to try this step on a real iPhone before the notes promise it to Apple**, because nobody has yet seen it work. |

**A slip of mine:** at step 11 my tool tapped the first line that held "aldous finch". That line was a web suggestion, so the simulator's Safari opened a web search for those two words, once on each phone. It did not open the live site. The tool now refuses every web line in Spotlight.

## 3. The night's changes on the sizes nobody had tested

Run 51400889901: iPhone Duo folded and unfolded, iPad mini upright and on its side. Run 51427389106: iPad Pro 13-inch and iPhone 17 Pro on their sides. Run 51432639419, on `main` at `2fce9d7` with the new menu cards: the largest system text on the folded iPhone Duo, iPad mini and iPhone 17 Pro Max, and Reduce Motion on the Duo and the iPad mini.

**One real fault, on both iPads: type in Search, close it, then turn the iPad.** From then on the lower part of the screen is drawn as if a keyboard still stood there, though none is shown.

How to see it, on an iPad held upright: open Search and type "mem", tap Done, turn the iPad on its side, and open the Menu or Search. It comes right when you type in Search again on that side. Without typing first, or with typing done after the turn, nothing goes wrong: [turned without typing](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/003-k1-left-menu.jpg), [typed, then turned](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/012-k2-left-menu.jpg). I saw it on simulators alone, so a try on a real iPad is needed too.

| Where | What I saw | Picture |
|---|---|---|
| Search | The results stop in the middle of a line and the rest of the sheet is empty and grey. | [iPad Pro 13-inch](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/013-k2-left-search.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/012-search-labels-miniside.jpg) |
| Menu | The sheet is white above and grey below, with a hard line across it. | [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/042-reader-menu-miniside.jpg), [iPad Pro 13-inch](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/ipad/012-menu-left.jpg) |
| Contents column in an article | The line between the column and the article ends halfway down. | [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/025-rd-miniside-open.jpg) |

What holds up:

| What | iPhone Duo folded | iPhone Duo unfolded | iPad mini upright | iPad mini on its side |
|---|---|---|---|---|
| Logo alone at the top left, a tap closes the cards | yes | yes | yes | yes |
| Bar slides away and returns | the bar stays, see below | the bar stays, see below | yes | yes |
| Swipe from the left edge with the share menu open closes the menu and keeps the article | yes | yes | yes | yes |
| A finger that slides or rests on a row opens nothing (Menu, Search) | yes | yes | yes | yes |
| Menu opens at the article you are in, with Back to top above it | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/duo/042-reader-menu-fold.jpg) | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-2/duo/042-reader-menu-open.jpg) | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/mini/042-reader-menu-mini.jpg) | yes, with the fault above |
| A tap at the clock goes to the top | yes | yes | yes | yes |
| Viewer: arrows and count in one row, name under the picture | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/duo/020-viewer-fold.jpg) | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-2/duo/020-viewer-open.jpg) | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-1/mini/020-viewer-mini.jpg) | [yes](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/mini/020-viewer-miniside.jpg) |
| Last screen of all twelve articles | not walked | clean | clean | not walked |

On the **iPad Pro on its side** all of these hold too. On the **iPhone 17 Pro on its side** they hold as well, and the bar stays in view there. The share menu is taller than that screen, so "More options" is cut in half until you scroll it: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/pro/048-share-side.jpg). My tool did not reach the picture viewer on the iPhone's side. The last screens of the twelve articles are clean on both, except that I stopped in the sources of "Artificial Minds and the Law" on the iPhone: [iPad Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-2/ipad/020-likely-end-side-up-001.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-2/pro/018-likely-end-side.jpg).

**The other seams the brief names:**

- **The reading place holds.** I read a third of an article, went back, quit the app and opened it again. It came back at the same line: [left](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/pro/008-place-left.jpg), [after quitting](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/pro/017-place-relaunch-later.jpg). A change of pages inside a new build needs two builds in a row, so I could not walk that.
- **The swipe back and sideways drags don't mix.** Over a wide list, a sideways drag inside the page moves nothing and leaves nothing, and a drag from the very edge goes back.

Smaller things:

- On the iPhone Duo the bar never slid away in an article, folded or unfolded. The code keeps it there on purpose, because the clock stands beside the page on this phone.
- On an iPad the bar stays while the Contents column is open and slides away once the column is closed.
- An article first met through Search still opens at that place from the Menu, on the iPad mini and the iPhone Duo as on the iPhone (N1): [the iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-2/mini/005-feel-end-mini-open.jpg).
- "Read next" at the end of an article is bold in most articles and plain in "How Attention Works in a Transformer", "Your Order Is on the Truck" and "Folding a Protein, Folding a Shirt": [bold](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/duo/006-feel-end-open.jpg), [plain](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-3/duo/038-truck-end-open.jpg). The coming "Continue reading" replaces it.

**The largest system text.** Every control stays reachable, no word breaks and nothing overlaps on the three devices.

- Search shows the title and little else above the keyboard on a folded Duo: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-1/duo/011-search-typed-ax5.jpg).
- The Menu's cards stand one below the other, and on the iPad mini one card fills the sheet. About and the site map are then twelve cards down: [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-1/mini/006-menu-ax5.jpg), [iPhone 17 Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-2/max/005-menu-ax5.jpg).
- The share menu shows three of its seven rows, and the rest scroll: [iPhone 17 Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-2/max/036-share-ax5.jpg).

- The last screens of the twelve articles are clean at that size too: [iPhone Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-3/duo/010-law-end-ax5.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-3/mini/018-likely-end-ax5.jpg), [iPhone 17 Pro Max](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-3/max/018-likely-end-ax5.jpg). On the iPad mini my tool missed articles 6, 7 and 11, and on the Duo it stopped short of the end of 11.

**Reduce Motion on.** Everything in the table above works the same with it: [the Menu's cards on the Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-2/duo/022-menu-calm.jpg), [on the iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-2/mini/022-menu-calm.jpg). My pictures are stills, so I can't say whether every movement is gone.

**What VoiceOver would read** (from the names the app gives its controls): the logo is "Artificial Minds" on the tabs and "Home" in an article. The share rows, "Back to top", "Settings", "Close" and the Menu's rows ("3, Artificial Minds and the Law") have plain names. The viewer's arrows say where they lead ("Picture 86"). "Show 2 more" and "Show 11 more" in Search don't say which article they belong to.

## 4. The eleven leftovers of the second walk

Run 51411538784 on iPhone SE, iPhone 17 Pro and iPad Pro 13-inch, with run 51400889901 for the iPad mini and the iPhone Duo.

| No. | The leftover | Now | Picture |
|---|---|---|---|
| 1 | An article glanced at from a search result opens there later | **still there** on iPhone, iPad mini and iPhone Duo. The search row was open for three seconds. | [iPhone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-4/pro/001-attention-open.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-2/mini/005-feel-end-mini-open.jpg) |
| 2 | Drawings missing in the timeline of "A Likely Story" | **fixed** on every screen I saw | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/se/010-l2-1-rested.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/pro/012-l2-2-rested.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51400889901/round-2/mini/020-likely-end-mini-up-001.jpg) |
| 3 | On an iPad, Contents marks the wrong chapter while the page moves | **fixed while it moves.** One case is left: at the very end of "How Attention Works in a Transformer" on iPad Pro, "More advanced topics" is marked while Sources fills the screen. | [moving](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-2/ipad/033-l3att-up-7.jpg), [the end](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-2/ipad/020-l3att-end-rested.jpg) |
| 4 | Experiment 4 gives its result away before the press | **fixed** | [before the press](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/pro/029-l4-before.jpg) |
| 5 | The cat and mouse figure is a large grey box | **good on iPhone, still there on iPad Pro and on the open iPhone Duo.** The box is almost empty until "Next move" or "Show all moves" fills it. The page is the website's own. | [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/pro/020-l5-cat-005.jpg), [iPad Pro after one move](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/035-cat-next.jpg), [all moves](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51427389106/round-1/ipad/036-cat-all.jpg), [open iPhone Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51443672215/round-1/duo/006-cat-whole-2.jpg) |
| 6 | Years cross the edge of the Canon's cards at Extra large on iPad Pro | **fixed**, the cards stand two in a row | [iPad Pro at Extra large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/ipad/023-canon-135-020.jpg) |
| 7 | The Canon's "full ranking" table opens by itself | **fixed**: closed after 20 seconds at the end and a return | [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-4/pro/007-l7-canon-return.jpg) |
| 8 | Words that don't fit the app | **partly fixed.** "The companion article" is gone. "What you write stays in this browser tab" is still in experiment 1. "Click any book for its full story" and seventy times "Click for the full story" are still in the Canon. "Can Artificial Minds Feel?" says that each experiment "runs in the browser". | [experiment 1](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51390461802/round-3/pro/005-x1-c8.jpg), [the Canon](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/se/016-canon-002.jpg) |
| 9 | A pin lies on the words of a placard in "Who Killed Aldous Finch?" | **fixed** on iPhone 17 Pro Max at Extra large, and good on iPhone SE, iPhone 17 Pro, iPad mini and iPad Pro | [iPhone 17 Pro Max at Extra large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-1/max/042-pins-135-017.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/se/073-finch-027.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51432639419/round-3/mini/064-pins-mini-014.jpg) |
| 10 | Words break inside in the Canon | **fixed** on iPhone SE and on iPad at the largest system text | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-4/se/010-canon-ax5-008.jpg), [iPad Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-3/ipad/028-canon-ax5-000.jpg) |
| 11 | Turning the iPad in the gallery shows the top | **fixed**: the same pictures stay in view | [before](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/ipad/037-l11-3.jpg), [turned](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51411538784/round-1/ipad/038-l11-left.jpg) |

## 5. The four newest changes beside the website

**Where they are:** the Menu's cards are on `main`. The share panel, "Continue reading" and the back arrow were not there by 22:20 UTC, because the merge check for them had failed. I walked the exact version that was up for the merge, `5300df4` on `ready/match-site-1223-h8`, which is `2fce9d7` with those three added.

**In one line:** on the iPhones the four look like the website, down to the drawing on the card and the order of the rows. On the iPad two of them are laid out in another way.

**The Menu's cards** (run 51434632395, commit `2fce9d7`). The website's own files, at `a1e5db7`, were shown in the simulator's Safari from a copy on the Mac. The live site was not visited.

| | iPhone SE | iPhone 17 Pro | iPad Pro 13-inch |
|---|---|---|---|
| App | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/002-cards.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/pro/002-cards.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/ipad/002-cards.jpg) |
| Website | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/027-site-menu.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/pro/026-site-menu.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/ipad/025-site-menu.jpg) |
| Cards in a row | two and two | two and two | **three in the app, four on the website** |

**The same on both:** the twelve articles and their order, the numbers, the drawings on their pale tiles, the rounded border, the grey tile of the article you are in ([app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/pro/019-law-cards.jpg), [website](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/pro/026-site-menu.jpg)), and "Full site map" with "About Artificial Minds" in one line at the end.

**Where the app differs:**

1. **On the iPad the Menu is a small window.** The website shows all twelve cards at once, over the full width. The app shows three rows of three, cuts the third row and hides the last three articles until you scroll.
2. **Some names break at other places.** The website writes "Artificial Minds / and the Law" and keeps "A Transformer Explainer" together. The app writes "Artificial Minds and / the Law", and on iPhone SE it breaks "Finch? A / Transformer / Explainer": [app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/006-cards-002.jpg), [website](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/se/029-site-menu-down.jpg).
3. **The top line is the app's own.** It has the search field, Settings and Close, where the website keeps its logo, Search, Share and Close. "Back to top" stands over the cards in an article, and the website has no such row in its menu.

A finger that slid over the cards or rested on them opened nothing, and the way from the site map back to the articles works: [site map](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/pro/011-cards-map.jpg).

**The share panel** (run 51446486857).

| | iPhone SE | iPhone 17 Pro | iPad Pro 13-inch |
|---|---|---|---|
| App | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/017-law-share.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/016-law-share.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/ipad/015-law-share.jpg) |
| Website | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-2/se/002-site-share.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-2/pro/002-site-share.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-2/ipad/002-site-share.jpg) |

The heading, the card with its drawing, the seven rows, their signs and "Close" are the same on both. The share sign turns red while the panel is open on both. On the phones it is a sheet at the bottom, and on the iPad a card under the button. "Copy link" answers with "Link copied" in its row: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/019-law-copied.jpg). A tap outside closes the panel and keeps the article. From a tab the panel says "Share this page" and shows the brain: [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/005-tab-share.jpg). "More options" opens the system's sheet, and that sheet shows the article's other drawing, the cookie cutter: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/020-law-more.jpg).

**"Continue reading" at the end of an article.**

| | iPhone | iPad Pro 13-inch |
|---|---|---|
| App | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/030-law-continue-001.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/025-law-end.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/ipad/025-law-continue.jpg) |
| Website | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-2/se/004-site-continue-up.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/pro/004-site-continue-up.jpg) | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-2/ipad/009-site-continue.jpg) |

The four articles, their order, the dates, "Load more" and "Share this article" are the same. "Load more" shows the other seven: [app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/ipad/032-law-loaded-002.jpg), [website](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51434632395/round-1/ipad/037-site-loaded-1.jpg).

**Where the app differs:** on the iPad the website sets four cards in one row over the full width. The app sets two rows of two in the narrower column of the article. On every device the website also has a link back to its Home at the left of the last line. The app leaves it out, and its logo in the bar does that.

**"Continue reading" on Home.** It stands under the introduction with the name of the article you were reading: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/047-strip-after.jpg), [iPad](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/ipad/041-strip-after.jpg). On a fresh install it names "Can Artificial Minds Feel? Search Me." The website's Home has no such line: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-2/pro/004-site-home.jpg). "Read next" is gone from every place I looked.

**The back arrow.** An article opened from Home has no arrow. One opened from a card at the end of another article has it, left of the logo, and it leads back to the card you tapped: [the arrow](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/040-law-card.jpg), [after it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/se/044-second-back.jpg). It slides away with the bar and returns with it. From a search result it leads back to the list with your words kept: [the arrow](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/050-arrow-from-search.jpg), [the list](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51446486857/round-1/pro/051-arrow-back.jpg). An experiment's bar is spaced in another way: beside the arrow the logo stands 14 points further to the right than in an article. The experiment keeps its Close cross too, so there are two ways out. The website has no arrow, because the browser has one.

**The same three on other sizes** (run 51449090416, on `5300df4`):

- **iPhone SE at the largest text:** the panel fills the screen and scrolls, every row can be reached and Close stays in view at its top: [top](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/se/003-share-ax5.jpg), [foot](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/se/005-share-lower-ax5.jpg). The cards stand one below the other with whole words: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/se/014-card-found-ax5.jpg).
- **iPad Pro on its side:** the panel hangs under its button, and "Continue reading" has two rows of two: [panel](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/ipad/027-share-side.jpg), [cards](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/ipad/032-end-side.jpg).
- **iPhone Duo:** a sheet when folded and a card under the button when open: [folded](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/duo/003-share-fold.jpg), [open](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/duo/019-share-open.jpg). "Load more" works there too: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51451457481/round-1/duo/006-ld-tap.jpg).
- **The grey half on an iPad is still there** on this version: [Search after the turn](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51449090416/round-1/ipad/014-k2-left-search.jpg).

## 6. What I could not check

- **A real iPhone or iPad.** Everything here ran on simulators. Spotlight (step 11) and the grey half on an iPad need a try on a device.
- **The places a share row leads to.** I did not press Email, WhatsApp, LinkedIn, X, Bluesky or Send a message, because they leave the app and the last one opens the live site.
- **VoiceOver as a person hears it.** I read the names the app gives its controls. Nobody listened to them.
- **Whether every movement stops with Reduce Motion on.** My pictures are stills.
- **A change of pages inside a new build.** That needs two builds in a row.
- **The run logs.** `Tests/pipeline/scan_log.py` can't run where I work, because the address that serves the logs is refused there. I read the logs through the pictures branch, where each round's log is kept without the machine's name or paths.

## Added earlier, for the third walk of 22 December: the three faults before any fix

These pictures were made on `e556ef3`, before the fixes were merged. The branch `coord/candidate-1` that the second half of that walk waited for never came. Its three fixes went to `main`, and the parts above test them there.

Commit tested: `e556ef3` on `main`, an unchanged Debug build. Machine: the owner's Mac runner. System: iOS 27.3. Devices: iPhone SE (3rd generation) and iPhone 17 Pro. Pictures came from a copy of the site on the same Mac that answers as slowly as a phone's network: 0.15 seconds before each file, then 1,200 KB a second. All three faults show on both iPhones.

### 1. Still Point, one picture open

**Shown.** The title is squeezed between an empty box and two buttons, so it breaks into two lines. When you press the "i", the caption opens between the two arrows, in a window that is 112 points high on iPhone SE. The text scrolls inside that window, with a scroll bar of its own, and the last line is cut.

| | iPhone SE | iPhone 17 Pro |
|---|---|---|
| Width of the caption, on a screen of | 191 of 375 points | 212 of 402 points |
| Height of the text in its window | 203 points | 177 points |
| Width at the largest text size | 163 points | 190 points |
| The title alone | [picture 60 of 99](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51190874185/round-2/se/002-viewer.jpg) | [picture 60 of 99](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-3/pro/030-viewer-largest.jpg) |
| The caption | [with its scroll bar, as a finger moves it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-3/se/025-62-note-dragged-b02.jpg) | [with its scroll bar](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-3/pro/019-62-note-b03.jpg) |
| At the largest text size | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-3/se/049-62-note-largest.jpg) | [picture 60 of 99, with its scroll bar](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-3/pro/036-note-largest.jpg) |

### 2. The white film over pictures

**Shown in all four places:** the gallery grid, the opening of a picture, a swipe, and Home. Each strip below is a row of moments from one film, with the seconds written over them.

- **The gallery grid:** the first picture is an empty pale box as the tab opens, and then it comes in under the film: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-grid-se.jpg). When the grid moves fast, as after a second press of the Gallery tab, whole screens of tiles are pale or empty as they pass: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-grid-pro.jpg). With slow scrolls and five quick flings every tile was already drawn when it came into sight, so the grid needs speed to show it. I kept the site copy at 250 KB a second for one of those films, and it made no difference: the grid's small pictures are read from the phone, so this film is there without any slow network.
- **A picture opens:** it comes up under a white film, clears, and then turns pale a second time when the larger copy arrives. The whole of it takes about 0.6 seconds: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-open-se.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-open-pro.jpg).
- **A swipe to the next picture:** the new picture slides in almost white, clears, and then turns pale again: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-swipe-se.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-swipe-pro.jpg).
- **Home, a card opens:** its row fades to white and leaves an empty gap for a moment, and then the drawing comes in under a white film: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-home-card-se.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-home-card-pro.jpg).
- **Home, at a start:** every card stands without its picture for about 0.3 seconds, and the pictures then unroll from the top: [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-home-start-se.jpg), [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-home-start-pro.jpg). The unrolling is drawn on purpose, so the owner decides whether it belongs to this fault.

The films themselves: [opening and swiping on iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-2/se/viewer-first.mp4), [the same on iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-2/pro/viewer-first.mp4), [Home on iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-1/se/home-cards.mp4), [Home on iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-1/pro/home-cards.mp4).

### 3. The About page moves

**Shown.** The page jumps up by exactly one point and is back 0.05 seconds later. It does this five times: about 0.5, 0.8, 1.0, 1.8 and 3.2 seconds after it has come to rest. I opened it twice on each iPhone.

The page holds the owner's name and city, so no picture or film of it was kept. The Mac measured the films itself and then deleted them. What is left is a strip four points wide from the left edge of the text, one strip for each frame, side by side. Each small step in the lines is one jump: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-about-pro.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-3/before-about-se.jpg). The numbers: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-4/pro/about-1-moves.csv), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51184726051/round-4/se/about-2-moves.csv).

It is not only the About page:

| Page | iPhone SE | iPhone 17 Pro |
|---|---|---|
| About | 5 jumps, both times | 5 jumps, both times |
| Essay "Can Artificial Minds Feel?" | 5 jumps | 5 jumps |
| Essay "Same Camera, New Lens" | 3 or more jumps | 5 jumps |
| Experiment 1, "The Mirror Search" | none seen | 1 jump |
| Experiment 5, "Where the Light Begins" | 1 jump | 1 jump |

Where it comes from, as I read the code: `SiteWebView.nudge` moves every page by one point and back, to make a page that loaded blank draw itself. It is asked for at 0.9, 1.4, 2.2 and 3.5 seconds after a page is ready, and at 0.3 and 1.2 seconds after it has loaded.
