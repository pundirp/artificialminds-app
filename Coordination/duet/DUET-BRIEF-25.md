# Duet, brief 25: fresh screens for every App Store picture

Thank you for walks 23 and 24. The owner has decided that no store picture goes to Apple with an old screen in it. So we need today's screens, and Astra rebuilds the pictures from them. This is one task for one Duet. Write into Coordination/duet-reports/WALK-25.md on duet/reports. Repair nothing.

**First line: are all the screens below taken, yes or no.**

Take them from the app at main, `4b311d11`, build 70. Write the commit into the report.

## How each screen must look

- The app's own screen at full size, a PNG in RGB with no alpha. Nothing scaled, cropped or redrawn.
- 9:41, full battery, full signal (`simctl status_bar`). No finger, no test label, no scroll bar.
- The same scroll place as the old picture where there is one. No line of text cut by the top bar, and no card or line half shown at the lower edge when a few points of scrolling avoid it.
- Name each file as in the tables. Put them on your branch for shots under `walk-25/store`.

The old screens of the Duo are on the branch `submission/kit`, under `Submission/screenshots/library/iphone-duo-inner/store-tiles-inner` and `Submission/screenshots/library/iphone-duo-outer`. The finished old pictures are there under `Submission/screenshots/app-store`.

## A. iPhone Duo

| File | Screen | Old one |
|---|---|---|
| duo-open-light.png | Open, wide, 2853 x 2007. Where the Light Begins with both lines placed: the black line below the bee, the red line right below the crow. Move the black line last, so that its text about the worm shows | 10-light-marker-on-the-line |
| duo-open-light-rest.png | The same before the first move | 17-light-marker-at-rest |
| duo-open-light-tall.png | The same as the first, open and upright, 2007 x 2853 | 30-light-marker-on-the-line-tall |
| duo-open-gallery.png | Open, wide. The Collection, at the same place | 02-gallery-collection |
| duo-open-attention.png | Open, wide. How Attention Works, at the same place as the picture 07-a-lesson-in-AI | 05-attention-top |
| duo-closed-home.png | Closed and turned, as in the picture 01-cover: Home with the card of Who Learns Faster open | The screen in 01-cover |
| duo-closed-networks.png | Closed, 1398 x 2034. Folding a Protein, part II, the dozen networks | The screen in 05-folding-a-shirt |

If a whole word of the title stands right on the fold of the open Duo, say so. The gap between two store pictures runs through that place.

## B. iPhone 17 Pro, 1206 x 2622

| File | Screen |
|---|---|
| iphone-feel.png | Can Artificial Minds Feel? Search Me., the top |
| iphone-finch.png | Who Killed Aldous Finch?, the top |
| iphone-likely-story.png | A Likely Story, passage B with both Pangram results in sight |
| iphone-talking-machine.png | A Talking Machine of Your Own, the top |
| iphone-networks.png | Folding a Protein, the cards 5 to 12 |
| duo-closed-gallery.png | On the closed Duo, 1398 x 2034: The Collection, as in the iPhone picture 02-gallery |

## C. iPad Pro 13-inch, upright, 2064 x 2752, and once on its side

| File | Screen |
|---|---|
| ipad-gallery.png | The Collection on its side, 2752 x 2064, as in the iPad picture 02-gallery |
| ipad-attention.png | How Attention Works, figure 3 and the two most common operations |
| ipad-likely-story.png | A Likely Story, passage B and the questions under it |
| ipad-networks.png | Folding a Protein, the cards 5 to 12 |
| ipad-network-11.png | Folding a Protein, network 11 open |

## D. One comparison

Put each new screen beside the screen inside the old store picture. For each one write one line: the same, or what is different. A changed word, a changed bar and a changed drawing all count.

**Leave out the law essay.** Its map may change in the next days, and its three screens come in a brief of their own.

The repository is public: no name, address, place or home folder in a picture or a file. No em-dash. One job at a time on the Macs, and when a Full run is playing, wait until it ends. Push and report after part A, because Astra starts with those. When all four parts are done, stop.
