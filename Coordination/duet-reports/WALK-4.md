# Walk 4, for brief 4: the walk before the submission build, and the website

**The walk is still running, so there is no verdict yet.** The parts below are finished one by one.

## 1. Are the cures good?

None of the three cures is on `main` yet. I tested h10 on `ready/walk3-1223-h10` (`c00d476`), and then all three together: h10, h12 (`c965c0c`) and h13 (`c618b57`) on `main` `52eec054`.

| What | State |
|---|---|
| A row that a finger scrolled over keeps no mark (h10) | **Fixed** |
| A place you had in an article survives a look at a search result (h10) | **Fixed** |

**The row that kept a mark.** In article 4 and in experiment 4 I put a finger on a row of the contents and scrolled, twice each. Before, the row stayed red and underlined. Now it looks like the others: [article 4 after the first drag](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51466423170/round-1/pro/030-n4-dragged.jpg), [after the second](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51466423170/round-1/pro/031-n4-dragged-2.jpg), [experiment 4](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51466423170/round-1/pro/035-n4x-dragged-2.jpg).

**The glanced article.** I read A Likely Story for half a minute and [left it at its contents](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468357655/round-1/pro/018-h4-left.jpg). Then I searched for "watermark", [looked at a result further down](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468357655/round-1/pro/020-h4-result.jpg) for two seconds and went back. The article [opened where I had left it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468357655/round-1/pro/023-h4-later.jpg). A look at another article followed by quitting the app left no trace: Home still [offered A Likely Story](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468357655/round-1/pro/029-h5-strip.jpg), at [the right place](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468357655/round-1/pro/030-h5-strip-open.jpg). iPad Pro did the same.

## 3. The website itself

I walked a copy of `pundirp/artificialminds` on GitHub's Linux machine, in WebKit (Safari's engine) and Chromium, at 390, 700 and 1440 points wide. The live site was never asked for anything. The first two runs held site commit `631d9d5`. The new menu went live during the walk, so a third run held `ad83162`, and everything about the menu below comes from that commit.

**Nothing on the site is broken.** Every page loads with no script error, no missing picture and no sideways scroll. Every picture has a description. A careful reader would mark these, most serious first:

1. **In Safari, a tap on Contents in the new menu leaves the first entry of the list underlined, as if someone had picked it.** [The law article at 390](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-contents-webkit-390.jpg), [A Likely Story](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-likely-contents-webkit-390.jpg), and [the law article at 1440](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-contents-webkit-1440.jpg). [Chromium shows none](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-contents-chromium-1440.jpg). The cause: the menu hands the focus to that entry, and the focus ring guard hides `outline` alone, while `nav.contents a:focus-visible` draws an underline. The guard needs the underline and the color too.
2. **The Canon's full table loses the end of its last column at 700.** "Preparation" is cut by 23 points and the page cannot scroll to it: [WebKit at 700](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468782400/web/canon-table-webkit-700.jpg). [Chromium fits it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468782400/web/canon-table-chromium-700.jpg). The Linux machine has a wider stand-in font, so look at this once in Safari on an iPad held upright before changing anything.
3. **Two names on Home are smaller than the other ten on a phone.** "Who Killed Aldous Finch? A Transformer Explainer" and "Same Camera, New Lens LoRA Fine-Tuning" stand at 13 points and the others at 16: [the list at 390](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51468782400/web/home-end-webkit-390.jpg).
4. **At 1440 the open menu starts 140 points left of the logo above it** on the article pages: [the law article](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-webkit-1440.jpg). On [Home](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-home-webkit-1440.jpg) the two line up.
5. **The menu on the site map page still offers "Full site map"**, which leads to the page the reader is on: [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-sitemap-webkit-390.jpg).
6. **Words about a mouse on a page read by touch:** the Canon says "Click any book for its full story" and has "Click for the full story" seventy times. The law article's map says "Point at a state or a tile, or tap it", which serves both.
7. **Two spellings of English.** A Likely Story writes "favoured words", "recognised" and "colours", Folding a Protein writes "data centre", "neighbours" and "Recognise a song", and the Finch story writes "practised". The law article writes "recognizes", and the talking machine and the Canon write "behavior". The gallery's notes have "colour" twelve times. The same words are in the app.

### What works, by name

- **The new menu.** The rows Top of page, Contents, Full site map and About stand on top. One full row of cards follows, with the open article always among them and marked by a red corner: four cards at 390, three at 700, six at 1440. Load more shows all twelve and moves the keyboard to the first new one. Contents is absent on the pages that have no such list. [390](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-webkit-390.jpg), [700](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-law-webkit-700.jpg), [1440](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-camera-webkit-1440.jpg), [all twelve](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/51469998238/web/nm-camera-loaded-844-webkit-390.jpg).
- **Closing it.** The button and Escape close the menu, and Escape hands the keyboard back to the Menu button. I tried the change from the menu to Share on `631d9d5` alone, where it closed the menu.
- **The share panel.** Every row, "Link copied", Close and a tap outside do what they say. "Share this article" at the foot opens it on all eleven articles.
- **Load more at the foot of an article** shows the other articles, moves to the first new card, and Back brings the same place and the same rows.
- **The focus ring.** A reader on the keyboard sees it at every stop. A click leaves none, also after Shift or Escape. Item 1 is an underline and no ring.
- **The new pictures.** All thirteen of 23 December are on the page, open large, and carry the right number and name. "Nothing Caught Yet" is grey since `ad83162`.
- **Links.** Every link between the site's own pages, and every link to a chapter, leads to something that is there.
- **Search** opens with the cursor in the field, and "memory" finds 33 lines.

Line breaks in these pictures can differ from Apple's devices, because the Linux machine has stand-in fonts.

## 4. The store pictures against the app

I compared all thirty tiles in `Submission/screenshots/app-store/` on `submission/kit` (commit `57df726`) with the app on `main` at `52eec054`. **Seventeen tiles show something the app no longer has.** Nobody has written down the first two faults yet.

1. **The gallery tiles show the pictures in other colors.** On the tiles every Still Point picture is black, white and red. In the app they have their own colors: "Refrigerator Blue" is a blue field over red, and the tile shows it black over red. "The Twelve Wells" is straw, and the tile shows it red. Someone who buys the look on the tile finds another gallery in the app, and guideline 2.3.3 asks for the app as it is. Tiles: [iPhone 02](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/02-gallery.png), [iPad 02](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/02-gallery.png), [iPhone Duo 08](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-duo/08-gallery.png), [iPhone Duo 09](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-duo/09-ninety-nine-pictures.png).
2. **Three of those tiles show pictures that left the gallery today.** The dark room with 5'11" is "Interior Dimension", on iPad 02 and across iPhone Duo 08 and 09. The grey cells at the foot of iPad 02 are "The Wall Beneath the Water".
3. **"Seven artificial minds" is on three tiles:** iPhone 02 under the headline, iPad 02 on the small card, iPhone Duo 09 as the headline. The app and the website say eight.
4. **The old bar, with a round back button and a glass pill:** iPhone [04](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/04-octopus-right.png), [05](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/05-mystery.png), [07](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/07-birds.png), [10](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/10-law.png), iPad [04](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/04-transformer.png) and [07](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/07-can-you-tell-if-AI-wrote-this.png). iPad [10](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/10-law.png) has the newer bar with an arrow that has a tail. The app's arrow is a plain angle with a fine line after it.
5. **"Companion to":** iPhone 04 shows "Companion to Artificial Minds and the Law" inside the page, and iPad 04 says "a companion to Who Killed Aldous Finch?" under its headline. The twelve articles have no companions now.
6. **An experiment's old top:** iPad [06](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/06-light.png) has the word "Close" at the left. The app has the logo at the left and a cross at the right. The iPhone Duo pair [02](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-duo/02-can-artificial-minds-feel.png) and [03](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-duo/03-where-the-light-begins.png) has that bar, without the arrow that the app now sets before the logo.
7. **"Google Pixel phones"** stands on the first network card of iPhone [08](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-6.3/08-networks.png), iPad [08](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/ipad-13/08-networks.png) and also iPhone Duo [05](https://raw.githubusercontent.com/pundirp/artificialminds-app/57df726/Submission/screenshots/app-store/iphone-duo/05-folding-a-shirt.png). `Submission/SCREENSHOTS.md` names the first two because of guideline 2.3.10. The third is missing from its list.
8. **iPhone 02 shows an iPhone Duo in the slot for the iPhone.** The phone in it has the old gear among its buttons, and the brush stroke behind it breaks in a straight line.

**Tiles that still hold:** iPhone 01, 03, 06 and 09, iPad 01, 03, 05 and 09, iPhone Duo 01, 04, 06, 07 and 10. The words on them are in the app's pages. iPhone 01 and 03, iPad 01, 03 and 05 and iPhone Duo 04 and 06 show drawings and no screen of the app.

## 6. For a person with the real devices

Ten minutes, on the build that goes to Apple.

1. **iPhone, Spotlight (step 11).** Open the app once, wait a minute, swipe down on the Home Screen and type "Aldous Finch". The article should show under the app's name and open in the app. A simulator lists the site's web pages and leaves the app's own out, so nobody has seen this step work there.
2. **iPhone, Airplane Mode (step 1).** Open an essay, an experiment and Search with the radio really off. I used the app's own test switch.
3. **iPhone, sharing (step 4).** Tap Email and then WhatsApp in the panel and see that each opens with the link in it. I never leave the app from a simulator.
4. **iPad, the turn.** Tap Search, type three letters, turn the iPad left, then right, with the keyboard up and with it down. No part of the sheet may be grey.
5. **iPad with a mouse or trackpad.** Move the pointer over the contents of an article. A row under the pointer should be marked and lose the mark when the pointer leaves.
6. **iPhone, one long read.** Scroll an article fast for half a minute with a thumb. A simulator cannot show whether a real screen stays smooth.
7. **Send a message (step 6)** opens the contact form in Safari. I looked at the row and never tapped it, because it visits the live site.
