# Walk 5, for brief 5: the things nobody had checked before submission

**Hand this commit to App Review: no, not yet. One fault stands in the way, and its cure is small.** The commit is `main` at `3b23f26`, with h12, h13, h14 and h15 in it. On iPhone SE and iPad mini the small widget "Today's picture" stays empty, so step 10 of the review notes is not true there. The other ten steps are true on iPhone SE and iPhone 17 Pro. I found nothing that crashes or stops a reader, and no wrong answer on Apple's privacy form. With the widget mended, my answer is yes.

**The widget, in short** (all of it in part 6):

- **What a reader sees:** a plain grey square in place of the picture: [while adding it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/011-after-a.jpg), [on the Home Screen](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/017-on-after-a.jpg).
- **Where:** the small size on both. The medium and large ones show the picture on iPhone SE once they stand on the Home Screen. iPhone 17 Pro and iPad Pro are fine.
- **Why:** iOS refuses the picture. Its own log on the iPhone SE says "Widget archival failed due to image being too large (560, 700), totalArea: 392000 > max 375161.6".
- **How often:** 35 of the 99 pictures are over that limit, and on the iPad mini 58 are. The widget hands iOS seven days at once, and as I read the log, one refused picture fails the whole week.
- **Cure:** `maxPixels: 700` in two lines of [TodayViews.swift](https://raw.githubusercontent.com/pundirp/artificialminds-app/3b23f26c6ed8f0b1134660c36c79d2d49a8d4663/Widget/TodayViews.swift). With 560 no picture has more than 313,600 pixels, and that is under the limit of both.

**What I would mend after that. None of it has to come before review:**

1. **Privacy papers.** "Data Not Collected" is true, and seven sentences in the papers need better words. One of them is public: the policy says that the app downloads new essays, and that starts only when `app.json` is on the site (part 2).
2. **A lost reading place.** After an update with a changed article, the law article opens at its top. A first version has no older readers, so this matters for TestFlight today and for the second version (part 1).
3. **VoiceOver.** The two arrows of the picture viewer say only a number, and Search does not speak how many results it found (part 3).
4. **The blue emoji arrow** on "Find on Amazon" in The AI-Future Canon. The website has it too (part 3).

**What nobody has seen yet** is on the list below, because it needs a real iPhone or iPad.

**Slips:** none that I know of in this walk. My simulators read a copy of the site on the Mac itself, and I found no name, address or path in the public files.

## For Pundir's ten minutes with a real iPhone

1. **Spotlight (step 11).** Open the app once, wait a minute, swipe down on the Home Screen and type "Aldous Finch". The article stands under the heading "Artificial Minds", below a few websites. Tap it there and see that it opens in the app.
2. **A turned iPad.** Tap Search, type three letters and turn the iPad left, then right, with the keyboard up and with it down. No part of the sheet may be grey. The cure for that fault, h13, is in this commit.
3. **One share row into a real app.** Tap Share in an article, then Email or WhatsApp, and see that the link is in the message.
4. **VoiceOver by ear on Home.** Turn VoiceOver on, swipe right through Home, open an article, open Contents and close it.
5. **A slider by VoiceOver.** In experiment 5, move to the red line and swipe up with one finger. The line should move and its new place should be spoken.
6. **After the share panel.** Open Share with VoiceOver and close it. VoiceOver should stand on the Share button again.
7. **Send a message.** Tap the row in Settings and see that Safari opens with the form, and not the app again.
8. **The small widget.** After the cure, add it on the smallest iPhone or iPad you have. It should show the picture of the day.
9. **Load more after a fast swipe.** Swipe fast to the end of an article and tap Load more as soon as the page stands still. The rest of the cards should open at the first tap.

## Part 1. An update over an older build

I installed the app from `2a37bc87` (build 26), used it like a reader, and installed a newer build over it without deleting anything. The iPhone SE went to build 32 (`ae3e337`), and the iPhone 17 Pro went to `main` with the newer website pages (`13c8a33`, h12). The reader on build 26 had read a part of two articles, kept the gallery, saved a picture, chosen the largest text and added the widget. Each step was checked twice: on the screen and in the app's own files, which name the installed build. The run is 51522795406, rounds 3 and 4.

**Everything that a reader made on build 26 survives, with one exception: a reading place can be lost when the article itself has changed.**

| What | iPhone SE, 26 to 32 | iPhone 17 Pro, 26 to h12 |
|---|---|---|
| Reading place in A Likely Story | kept | [kept](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/015-b-likely-2-open.jpg) |
| Reading place in the law article | [kept](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/se/014-b-strip-open-2.jpg) | **lost**: the article opens [at its top](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/014-b-strip-open-2.jpg) |
| Home's "Continue reading" strip | kept, with the right article and line | [kept](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/013-b-strip-2.jpg), and it still shows the old progress |
| Text size | kept at 135% | [kept at 135%](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/019-b-settings-2.jpg) |
| The gallery, kept for offline | kept, 44 MB, and it opens with no connection | [kept](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/033-c-gallery-2-002.jpg), and it opens with no connection |
| The note that a picture was saved to Photos | kept: a second save asks first | [kept](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/023-b-2-save.jpg) |
| The widget | still on the Home Screen | [still there, with today's picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/pro/027-b-2-widget.jpg) |

**What a returning reader sees first.** Someone who left the app on Home comes back to Home, with nothing new to read or close. Someone who left it inside an article comes back into that article. Its opening picture and title stand for about a second, and then the page fades to the place where the reader stopped: [first](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/se/002-b-first-open-2-b01.jpg), [then](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51522795406/round-4/se/006-b-first-open-2-b05.jpg).

### The lost place

The law article opened at its top although Home's strip still said that about a fifth was read. It did so from the strip and from the Menu. The reader had stopped at the small heading "Tennessee".

I found the cause in the code. When an article's file has changed, the app looks for the words where the reader stopped and takes the first element of the page that has them. In the law article the first "Tennessee" stands in the closed list of all 50 states, which has no position on the screen, so the page goes to its top. The function is `findBy` in [reader.js](https://raw.githubusercontent.com/pundirp/artificialminds-app/13c8a334bd64648d44b2bad1d535ddf3678d6ced/Contract/reader.js), near line 728. It has no check that the element can be seen, and the same file already has one, `seen`.

The same rule can land a reader in the wrong section where a page repeats a short heading. "Folding a Protein, Folding a Shirt" has "The job" and "In use" once for each of its twelve networks, and all of them lead to the first. I counted this in the files and did not walk it.

**What this means for the submission:** nothing for a first version, because a new reader has no older place. It will matter with the second version, and today for people who test through TestFlight.

### What I could not see

- On the iPhone SE the widget's square stays blank, before and after the update. The same widget shows its picture on the iPhone 17 Pro. Earlier walks saw it on the SE as well, with another picture. The last walk found the reason: iOS refuses today's picture on that phone. It is at the top of this report.
- The first open after the update had a connection. I did not try an update whose first open is offline.

## Part 2. What the app tells Apple about privacy, against the code

Read at `main` `ae3e337`, with `Submission/APP-PRIVACY.md`, both privacy manifests, the bundled pages and the live policy's text. The newer papers on `ready/refresh-1223-h12` (`13c8a33`) were read too.

**"Data Not Collected" is true for this code.** Nothing about the reader leaves the device unless the reader taps something that says so. I found no address that the papers hide and no wrong answer for Apple's form. The seven differences below are all in the wording of the papers, and none changes an answer.

### Every address the app can contact

| Address | When | What is sent |
|---|---|---|
| `artificial-minds.org/app.json` | At every launch, when the app comes back after ten minutes or more, when the connection returns, and on a pull down on Home. The file is not on the site, so the answer today is 404. | A plain request. No account, no cookie, no identifier. If the site ever gives the file a version mark, that mark goes back with the next request. |
| `artificial-minds.org/search-index.json`, Home's pictures and the widget's next seven pictures | After each of the above, for what the device does not hold | A plain request for each file |
| `artificial-minds.org/favicon-brain.ico` | While the site does not answer: again after 5 seconds, then with a growing pause up to a minute | A plain request |
| `artificial-minds.org`, a page or a picture | When the reader opens something the app does not carry in its newest state, opens a gallery picture at full size, or taps Keep for the gallery | A plain request for each file |
| `artificial-minds.org/about/about.html#write-h`, in Safari | A tap on Send a message in Settings, or on "About page" in the privacy policy | The visit is Safari's and the website's own counter counts it |
| `wa.me`, `www.linkedin.com`, `x.com`, `bsky.app`, or the mail app | A tap on that row of the share panel | The article's title and address |
| The system's share sheet | A tap on More options | The article's address, to the app that the reader picks |
| Any other website that an article links to | A tap on the link. It opens in Safari. | The visit is Safari's |

The website's host sees an IP address with each request to `artificial-minds.org`, and the policy says so. By the system's habit it also sees the app's name and build. That last point is from the code and not from a recorded request, because my simulators never ask the live site.

**What cannot be contacted.** The reader's web view has a rule list that blocks every other host, and no page loads before that list is ready ([code](https://github.com/pundirp/artificialminds-app/blob/ae3e337b26fe91d6075288980e9c267b8962849f/App/Reader/SiteWebView.swift#L627)). The app's own handler refuses every other host as well. The website's visit counter is off in every build ([one line](https://github.com/pundirp/artificialminds-app/blob/ae3e337b26fe91d6075288980e9c267b8962849f/AMCore/Sources/AMCore/Util/BuildFlags.swift#L23)). The contact form's service (`workers.dev`) is on the bundled About page, but the form is hidden there and the rule list blocks its address. The widget has no network code.

### Everything the app stores on the device

| What | Where |
|---|---|
| Text size, the last visit to Latest, the closed introduction | The app's settings |
| The tab, the Home card, the gallery row and the article or picture that was open last | The app's settings |
| The numbers of the pictures saved to Photos, so that a second save asks first | The app's settings |
| The place in each article, how far it was read, when it was last read and whether it was finished | `places.json` in the folder shared with the widget |
| The list of kept files, the kept pictures and pages, the last index | The same folder. The kept files are left out of the phone's backup. |
| Titles, summaries and words of the articles and pictures | The phone's own Spotlight index |

### Where the papers and the code disagree

1. **"The app uses no third-party code"** (APP-PRIVACY.md, the paragraph "Checked again"). The counter's script `count.js` by GoatCounter ships inside the app with its licence. It never runs in version 1, and section D of the same paper calls it third-party code. True words: "The app runs no third-party code. One unused script, the website's visit counter, ships with it and is switched off."
2. **The list of what the app remembers is short.** Section A names the text size, reading places, what is kept, the last visit to Latest and the closed introduction. The code also keeps the last open screen, the pictures saved to Photos, and the date each article was last read. All of it stays on the device.
3. **The manifest's comment** says that the app's settings hold "the reader's own text size and two small switches". There are more, as listed above. The reason code CA92.1 is still the right one.
4. **The table of requests** leaves out the small icon that the app asks for while the site does not answer.
5. **The policy says "The app downloads new essays".** It cannot today, because `app.json` is not on the site. This becomes true on the day that file goes live.
6. **AUDIT.md, row 20,** says that a page still loads if the rule list fails. The code no longer does that: with no list there is no page. The paper is stricter on the app than the app deserves.
7. **The policy's "stay on your device"** leaves out the phone's own backup. The reading places are part of an iCloud or computer backup, like those of any app. Apple does not count that as collecting.

### The About message form and the links that leave the app

- **The form is not in the app.** The bundled About page carries it, and the reader hides it. The three links in the privacy policy that lead to it open Safari, as Send a message does.
- **An unused form screen is still in the code** (`MessageView`). No button leads to it, and it can send nothing. If a later version turns it on, section B of the paper has the answers.
- **Links to other sites** go to Safari through one table. The bundled pages hold 703 https links, one plain http link and 30 mail links. The mail links belong to the website's own share panel, which the app hides.
- **No loop back into the app.** The website's link file opens the About page in the app, and it leaves out the form's address on purpose. So a tap on Send a message should stay in Safari. That can only be seen on a real iPhone, and it is on the short list at the top.

## Part 3. A reader who cannot see, and a reader who needs the largest text

I walked `main` `13c8a33` on simulators of the iPhone SE, the iPhone 17 Pro and the 13-inch iPad Pro. On each screen I wrote down every element that VoiceOver stops at, in its order, with the name it would read. I also ran Apple's own accessibility check on each screen and read the code. A simulator does not speak, so how it sounds is still for a real iPhone.

### VoiceOver on the app's own screens

**Every button, link and field has a name.** That holds for Home, a Home card, Latest, Gallery, Experiments, Menu, the full site map, Search with and without results, Settings, the privacy policy, Contents, the share panel and the picture viewer. The order is the order on the screen: the top bar, the page from top to bottom, then the four tabs. The small drawings inside buttons are silent, as they should be. Apple's check reported no control without a name.

I would change these. None of them stops a reader, and I see no reason in them for Apple to say no.

1. **The two arrows under a gallery picture say "Picture 83" and "Picture 85".** Nothing in those words says which one goes back and which goes on. "Previous picture, 83 of 99" and "Next picture, 85 of 99" would. ([code](https://raw.githubusercontent.com/pundirp/artificialminds-app/13c8a334bd64648d44b2bad1d535ddf3678d6ced/App/Viewer/PictureViewer.swift))
2. **After an arrow changes the picture, the app does not speak the new title.** The reader has to move up to find it. This is from the code.
3. **Search does not speak how many results it found.** The count is on the screen and a reader can move to it. Nothing is spoken while they type, also when nothing was found. This is from the code.
4. **A gallery picture is described by its title alone.** Someone who cannot see "The Distance Between" hears those three words. The pictures with a note have more under the "i", and 17 of the 99 pictures have no note.

### VoiceOver in the articles and experiments

I read the element lists of ten of the eleven articles, one book card of The AI-Future Canon and the first screens of all five experiments. The files of all 19 bundled pages were checked too. Every button, link and field has a name, and every page has one main heading. The law article alone has 245 links, 50 states on its map and 13 drawings, and each has a name.

5. **Sixteen small pictures have no name.** Seven are in figure 1 of "Your Order Is on the Truck", and nine are the portraits of the numbered people in "Who Killed Aldous Finch?" ([picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51536036465/round-1/sea/015-finch-b-011.jpg)). The person's name stands beside each portrait, so nothing is lost there. In the Truck VoiceOver stops at the clipboard's clip and at each of the six small drawings beside the rows and has nothing to read there. The page marks them as decoration with an empty `alt`, and the system still counts them. `aria-hidden="true"` on all sixteen would silence them. [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51521562471/round-2/sec/015-truck-b-012.jpg)
6. **Experiment 3 gives its answers away.** Under each sentence of The Grammar Trap sits a line that appears after the reader taps the red word, for example "There was never an it." The page hides that line by making it transparent, and VoiceOver reads it before the tap. The line needs `visibility: hidden` until it is shown.
7. **Experiment 5 tells the reader to "use the up and down arrow keys".** Its two sliders have good names and values, but an iPhone has no arrow keys. VoiceOver moves a slider with a swipe up or down, and "swipe up or down" would be true there. Whether that swipe moves the red line needs a real iPhone, so it is on the ten-minute list.

### When a sheet closes

The Menu, Search, Settings and Contents are the system's own sheets, so the system decides where VoiceOver stands after they close. The share panel is the app's own. It holds VoiceOver inside while it is open, closes with the two-finger scrub and says "Link copied". A simulator cannot show me where VoiceOver lands, so this is on the ten-minute list.

### The largest text on iPhone SE

I set the system's largest accessibility text and walked the four tabs, an open Home card, Menu, Search, Settings, Contents, the share panel, the viewer, the privacy policy, eleven articles and the five experiments. **No word is cut and no two words overlap.** Titles wrap by whole words, the sheets scroll, and every button stays within reach. The articles stop growing at 135%, which was the owner's decision after the first walk.

I read the first 90 screens of ten articles, which is between a quarter and two thirds of each. The rest was read at 135% in the second and third walks, on larger devices and with older pages. "Who Killed Aldous Finch?" I read from its first screen to Continue reading, and all five experiments after it. The Mirror Search was done to its end with a typed line at this size. The other four were read for their first twelve screens. Nothing is cut there either.

- **The words inside some drawings stay small.** In "How Attention Works in a Transformer" the letters in figures 7, 8 and 10 are far smaller than the text around them: [figure 10](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51521562471/round-1/sec/091-attention-b-087.jpg). The page allows a pinch to enlarge it, and I have not tried that here.
- **The AI-Future Canon is set smaller than the other articles.** Its paragraphs are clearly smaller than an essay's at the same setting: [the Canon](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51521562471/round-1/sec/098-canon-b-001.jpg), [an essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51521562471/round-1/seb/006-feel-b-002.jpg).

### One fault that every reader sees

**The arrow on "Find on Amazon" is a blue emoji.** On a book's card in The AI-Future Canon, the arrow after the words shows as a blue picture button. The rest of the card is black and grey. Apple's devices draw that character as an emoji unless the page asks for the plain form (`&#8599;` followed by `&#xFE0E;`). The website's page has the same character, so the cure belongs there. [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51515328846/round-2/pro/014-book-open.jpg)

## Part 4. The tap on "Load more" that did nothing

**I made it happen twice in 52 taps, and the fault is in the test tool. The app has no fault here that I could find.** When the page reaches its end it bounces for about 0.8 seconds. During that time the tool is told a wrong place for the button, 39 points too low. Both dead taps came down there, on the white space under the button. A second tap worked both times.

I tapped "Load more" under "Continue reading" on three iPhone SE at once, at `main` `13c8a33`. The taps came at once after a swipe and after waits up to 0.9 seconds, some single and some double, some while the three pictures were still loading, in nine articles. Another 13 tries do not count, because the test's own last swipe moved the button off the screen.

| | Where the tool said the button was | Where the button stood at rest | What the tap did |
|---|---|---|---|
| [A Talking Machine of Your Own](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51531132176/round-1/seb/006-t204-tap.jpg) | 491 points down | 452 | Nothing |
| [Artificial Minds and the Law](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51531132176/round-1/sec/013-t311-tap.jpg) | 491 points down | 452 | Nothing |
| Five other taps during the bounce | 475 to 486 points down | about 452 | The cards opened |
| The other 45 | At its place at rest, or up to 14 points off | 438 to 454 | The cards opened |

**Then I filmed the bounce and asked the tool for the button's place at the same time.** On the film the button moves up by 64 points and comes back from above. It never stands lower than its place at rest. In the same half second the tool said 485 to 491 again and again, in all six bounces that I filmed: [film](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51546488548/round-1/sea/home-probe-700.mp4). A reader's finger goes to the button on the screen, so a reader does not meet this fault.

- **To see it again:** on iPhone SE, swipe fast to the end of an article, read the button's frame within 0.6 seconds and tap the middle of that frame.
- **For the tests:** wait 0.8 seconds after the last swipe before the button's place is read. Two equal readings in a row are not enough, because the wrong place was read twice in a row as well (490 and 491). `MatchSiteTests/test3` on the iPad may fail for the same reason. I infer that and have not tested it.
- **Not tested:** a tap that comes down while the page still moves, with a finger's own timing. I built that event twice, and the tool played something else both times. On any iPhone page the first touch during a glide stops the page. It is item 9 on the ten-minute list.

## Part 5. The two changes that came to `main` tonight

### The Menu with its rows on top (h14)

Walked at `main` `0167f13` on iPhone SE, iPhone 17 Pro and iPad Pro 13-inch, beside the website's own menu at the same widths (375, 402 and 1032 points, WebKit, website at `ddf9097`; the later `9e15eb2` changes no line of the menu's layout).

**It is the website's menu, and review step 5 is true as written.** The notes on `main` already have the new step 5. Full site map, About Artificial Minds and Settings stand at the top, the articles below, and Load more shows all twelve. Every row opens what it names, on both iPhones.

| | Website | App |
|---|---|---|
| On Home | Full site map, About Artificial Minds: [402](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51512846338/web/m5-home-webkit-402.jpg) | The same two, then Settings: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/pro/002-m-home.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/se/002-m-home.jpg) |
| In an article | Contents, Full site map, About; and Top of page above them once the reader has scrolled: [402](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51512846338/web/m5-law-far-webkit-402.jpg) | Top of page, Contents, Full site map, About, Settings: [iPhone 17 Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/pro/010-m-law-far.jpg) |
| Height of a row | 49 points | 49 points |
| Cards at first | Four on a phone, one row of four on a wide page | Four on an iPhone, one row of three [on the iPad](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/ipad/002-m-home.jpg), because its sheet is narrower than the website's page |
| The open article | A red folded corner on its card | A grey ground behind its drawing. The corner comes with h15. |
| Load more | Shows all twelve and goes | The same: [after the tap](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/pro/004-m-home-more.jpg) |

Three small things:

- **"Contents" does nothing on an iPad whose Contents column is open.** The Menu closes and the page stays as it was: [before](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51536036465/round-1/ipad/012-m-law-again.jpg), [after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51536036465/round-1/ipad/013-m-contents.jpg). The code opens the column and never closes it. The row could be left out while the column stands there.
- **"Top of page" also shows when the page is at its top.** The website leaves the row out there.
- **Typing in the Menu's field finds titles alone.** "mem" gives [one red word, "Search", and an empty sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51528126169/round-1/se/021-m-typed.jpg), while the Search screen finds "memory" 33 times. A tap on that word leads on to the full search. This was so before h14.

For VoiceOver the rows, the heading "Articles", the cards and Load more all have names and stand in the order of the screen.

### The icon motions (h15)

Filmed on iPhone SE and iPhone 17 Pro at `main` `3b23f26`, first as the app comes and then with the system's Reduce Motion on. I read the films moment by moment.

**Each icon moves once, the tap acts at once, and with Reduce Motion on no icon moves.** The new screen starts to come while the icon still moves, or before it. No motion lasts longer than half a second, and none came back a second time.

| Icon | What it does once | On film |
|---|---|---|
| Latest, Gallery, Experiments, Home | The clock's hand turns, the sun crosses the hill, a bubble goes up the flask, the door opens | [SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-se-1.jpg), [Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-pro-1.jpg) |
| Load more, the arrow after Read | Presses and springs back | The same two sheets |
| Contents in the reader's bar | Its three lines slide one after the other | [SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-se-2.jpg), [Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-pro-2.jpg) |
| The lens in the search field, when the last result goes | A red pupil looks left, then right | The same two sheets |
| The name Artificial Minds | The three dots of the i's hop one after the other | The same two sheets |
| Share | Its arrow rises while the panel is open | The same two sheets |
| Save to Photos | A small picture falls into a tray where the three dots are | The same two sheets |

With Reduce Motion on the same taps give the same screens as soon, and the icons only change their color: [SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/still-se-1.jpg), [and its second sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/still-se-2.jpg), [Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/still-pro-1.jpg), [and its second sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/still-pro-2.jpg).

The two arrows of the picture viewer reach out by about 3 points and come back within 0.4 seconds, while the next picture is already there: [SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-se-3.jpg), [Pro](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-5/icons-pro-3.jpg). The magnifying glass in the bar turns once as Search rises. In the Menu the rows Contents and Settings hardly show their motion, because the Menu closes on the tap. The open article has its red folded corner in the Menu: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/se/011-ar-menu.jpg). A second save of the same picture asks first and shows no falling picture, which is right. With Reduce Motion on, both arrows stand still to the tenth of a point.

Two small things:

- **The arrow of Load more stands on a new card for a quarter of a second.** The words go at once and the cards come, and the arrow stays on top of card 6 until its motion ends. [Film](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51549684250/round-1/pro/home-ink-more.mp4), from 2.6 seconds.
- **On the first save the falling picture is partly hidden.** iOS asks for the Photos permission at that moment, and the question covers part of it on iPhone SE. It happens once in the life of the app.

## Part 6. The last walk, with all four changes on `main`

`main` is `3b23f26` and holds h12, h13, h14 and h15. I walked the eleven steps of `Submission/REVIEW-NOTES.md` on a fresh install, on iPhone SE and iPhone 17 Pro, with the website's public copy of today (`3831353`).

**Ten steps are true as written on both phones, and step 10 is not true on iPhone SE.** So the answer is no, until the widget is mended.

| Step | What it asks | What I saw | Pictures |
|---|---|---|---|
| 1 | Offline | **Holds.** An essay, an experiment and Search open with no connection, and Home says so at the top. I used the app's own offline switch, because a simulator has no Airplane Mode. | SE [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/se/002-r1-airplane.jpg) [Search](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/se/012-r1-search-typed.jpg), Pro [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/pro/002-r1-airplane.jpg) [Search](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/pro/012-r1-search-typed.jpg) |
| 2 | Home | **Holds.** A tap on a band opens its card, a tap on the card opens the essay at its title, and the logo brings Home back with the card shut. | SE [card](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/se/003-r2-band.jpg) [essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/se/004-r2-card-tapped.jpg) [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/se/005-r2-logo.jpg), Pro [card](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/pro/003-r2-band.jpg) [essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/pro/004-r2-card-tapped.jpg) [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51554701487/round-1/pro/005-r2-logo.jpg) |
| 3 | Reader | **Holds.** The bar goes on the way down and comes back on the way up. Contents opens. The swipe from the left edge goes back, and the back arrow stands before the logo when the page behind is the Gallery. | SE [no bar](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/se/023-r3-down-2.jpg) [Contents](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/se/025-r3-contents.jpg), Pro [no bar](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/pro/023-r3-down-2.jpg) [Contents](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-1/pro/025-r3-contents.jpg) |
| 4 | Share | **Holds.** All seven rows are there, Copy link says "Link copied", More options opens the system's sheet, and "Share this article" at the end opens the same panel. I did not tap the rows that lead to other services. | SE [panel](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/002-r4-share.jpg) [system sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/006-r4-more.jpg), Pro [panel](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/002-r4-share.jpg) [system sheet](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/006-r4-more.jpg) |
| 5 | Menu | **Holds.** The three rows stand at the top, the articles below, and Load more shows all twelve. | SE [first](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/013-r5-menu.jpg) [all twelve](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/019-r5-menu-003.jpg), Pro [first](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/013-r5-menu.jpg) [all twelve](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/018-r5-menu-002.jpg) |
| 6 | Settings | **Holds.** The text size changes at once, Keep for offline shows 44 MB first, and Send a message and Privacy policy are there. I did not tap Send a message, because it opens the live website. | SE [Settings](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/023-r6-settings.jpg) [120%](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/se/025-r6-size-120.jpg), Pro [Settings](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/022-r6-settings.jpg) [120%](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-2/pro/024-r6-size-120.jpg) |
| 7 | Search | **Holds.** "thermostat" gives one result, and a tap opens the experiment at that word. | SE [result](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/se/003-r7-typed.jpg) [opened](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/se/005-r7-open.jpg), Pro [result](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/pro/003-r7-typed.jpg) [opened](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/pro/005-r7-open.jpg) |
| 8 | Gallery | **Holds.** About Still Point opens. The "i" shows the note. Share, Copy link and Save to Photos work, and the app asks iOS once for permission to add pictures. | SE [note](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/se/011-r8-note.jpg) [saved](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/se/016-r8-allowed.jpg), Pro [note](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/pro/011-r8-note.jpg) [saved](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-3/pro/016-r8-allowed.jpg) |
| 9 | Experiments | **Holds.** The red line moves under the finger, then the marker, and the text under them changes with each. | SE [line](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51556576065/round-1/se/003-r9d-line.jpg) [marker](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51556576065/round-1/se/004-r9d-marker.jpg), Pro [line](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51556576065/round-1/pro/003-r9d-line.jpg) [marker](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51556576065/round-1/pro/004-r9d-marker.jpg) |
| 10 | Widget | **Holds on iPhone 17 Pro. The small size fails on iPhone SE and iPad mini.** Edit, Add Widget and the search find the app on both. On iPhone SE the previews and the small widget stay empty. The large one showed the picture once it stood on the Home Screen. | SE [preview](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/011-after-a.jpg) [small](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/017-on-after-a.jpg) [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/se/017-r11-home.jpg), Pro [preview](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51556576065/round-1/pro/012-r10b-large.jpg) [large](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/pro/016-r10-on-screen.jpg) |
| 11 | Spotlight | **Holds, for the first time on a simulator.** Under the heading "Artificial Minds" both lists hold "Who Killed Aldous Finch? A Transformer Explainer". It stands below three websites, so a reviewer has to scroll. The keyboard covers it in the pictures, and I read it in the screen's own list of elements. I did not tap it, because a missed tap there opens a website. | SE [list](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/se/021-r11-results.jpg) [elements](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/se/021-r11-results.txt), Pro [list](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/pro/021-r11-results.jpg) [elements](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51550616584/round-4/pro/021-r11-results.txt) |

### The empty widget on iPhone SE

I put the small widget on two iPhone SE and one iPhone 17 Pro, twice each, waited half a minute at each look, opened the app and looked again. On both iPhone SE it stayed empty every time. On the iPhone 17 Pro it showed the picture every time: [there](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/proa/017-on-after-a.jpg).

Then I read what iOS writes down when it draws a widget. On both iPhone SE it says for the small size: `imageTooLarge(size: (560.0, 700.0), maximumSize: (642.4, 584.0))`, then "Reload failed". On the iPhone 17 Pro there is no such line. [The lines of one phone](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/widgetlog-placed-a.txt).

- **The limit depends on the phone.** On the iPhone SE it is 375,161 pixels for the small widget. The app cuts each picture to 700 pixels on its longer side, so a picture of 4 by 5 comes to 392,000.
- **35 of the 99 pictures are over the limit.** I counted that in the files that ship with the app. Yesterday's picture had 300,000 pixels, and that is why the fourth walk saw it.
- **One refused picture takes the whole week with it.** The widget gives iOS seven days in one piece, and iOS refuses the piece. Only 2 of the 99 days start a week without such a picture. The refusal is in the log. That it counts for every later day of the week is my reading of it.
- **Why the app's own tests miss it.** They draw the widget's view inside the app (`WidgetPreview.swift`), and iOS checks no size there.
- **After the cure** a test can hold it: no picture that the widget hands over may have more than 349,905 pixels.

**The other sizes and the iPads:**

| | While adding it | On the Home Screen |
|---|---|---|
| iPhone SE, small | Empty | [Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/sea/017-on-after-a.jpg) |
| iPhone SE, medium | [Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/sea/006-size-medium.jpg) | [Picture and title](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/sea/009-on-medium.jpg) |
| iPhone SE, large | [Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/seb/007-size-large.jpg) | [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/seb/010-on-large.jpg) |
| iPad mini, small | [Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/mini/005-size-mini.jpg) | [Empty](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/mini/008-on-mini.jpg) |
| iPad Pro 13-inch, small | [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/ipad/005-size-ipad.jpg) | [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51565398448/round-1/ipad/008-on-ipad.jpg) |
| iPhone 17 Pro, small | Picture | [Picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51563140278/round-1/proa/017-on-after-a.jpg) |

The iPad mini allows even less, 349,905 pixels, and 58 of the 99 pictures are over that. With `maxPixels: 560` no picture has more than 313,600, so the cure fits both. I have not looked at the medium and large sizes on the iPad mini or at any other iPad.
