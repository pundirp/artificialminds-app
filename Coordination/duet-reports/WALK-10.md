# WALK-10: the build of 28 December, and the tool for launch day

**Where this report stands**

| Job of brief 11 | State |
|---|---|
| 2. The build meant for App Review | Half done. No fault so far. |
| 1. The file that lets the app follow the website | The tool is written and checked. The rehearsal on simulators is still to come. |
| 3. The reviewer who wants to say no | I have read the texts against Apple's rules. The walk in the app is still to come. |
| 4. The app in other lives of a phone | Not begun. |
| 5. The website on a phone | Not begun. |

**What the next agent has to do first, if I stop here:** nothing waits on a repair. The plans for all walks are in the branch `duet/walk11`, and the branch `duet/app-json` holds the tool.

I walked `main` at `fb0194c2` on 28 December 2026, on simulators. I made the build myself from that commit. The site's copy stood at `9a416fab`.

## Job 2. The build meant for App Review

Not finished yet. So far I have found no fault in `fb0194c2`.

### The two faults of WALK-9

**1. A turn right after a swipe: gone in the essay itself.** I took the same steps on iPhone 17 Pro, iPhone SE, iPad mini and the open iPhone Duo. I searched for "Lobsters, octopus", opened the first line, read for twenty seconds, swiped and turned the device. I did the same with a chapter opened from Contents.

| What I did | Home still offered the essay | WALK-9 |
|---|---|---|
| A turn up to a second after a swipe | 12 of 12 | 0 of 9 |
| A turn three seconds after a swipe | 4 of 4 | 21 of 21 |
| A swipe and no turn | 4 of 4 | 12 of 12 |

The essay opened again at the reader's line. [iPhone 17 Pro: the essay, turned, Home, opened again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-10/turn-kept.jpg), [the open Duo](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-1/duo/014-b-home.jpg), [iPad mini](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-1/mini/012-b-home.jpg), [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-1/se/012-b-home.jpg).

**2. The link "Appendix": gone on three of the four devices.** I read a little, tapped "Appendix" in the page's own list of contents and went Home. Home still offered the same essay, and it opened again at the line where I had left it.

- **iPhone 17 Pro:** "Your Order Is on the Truck" and "How Attention Works in a Transformer". [Home before, the link, after the tap, Home after, opened again](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-10/link-kept.jpg).
- **iPhone SE:** "Folding a Protein, Folding a Shirt". [Home after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-3/se/007-ld-home.jpg). On this phone I did not try a second essay with the link.
- **iPad mini:** "A Likely Story" and "How Attention Works in a Transformer". [Home after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-3/mini/007-lb-home.jpg), [Home after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/52312563134/round-3/mini/015-lc-home.jpg).
- **The open Duo:** my own walker had already read those essays to the end, so this try says nothing. I am doing it again.

**A correction to WALK-9.** I wrote there that a turn inside an open part lost the place in 4 of 10 tries on iPhone 17 Pro and iPhone SE. Those four were my own test's fault. It had tapped the row "Sources" in the page itself, and to reach that row it had scrolled through the essay's last lines. The app was right to count the essay as read. I am repeating the test on all four devices with the row in Contents.

## Job 1. The file that lets the app follow the website

The tool is on the branch `duet/app-json` in `tools/app-json/`, with a README of one page. It is not in the publish script, and no `app.json` is on the live site.

- **What it does.** `python3 build_app_json.py SITE_FOLDER` reads a folder with the published site and writes `app.json` into it. It is one Python file and needs nothing installed. Every word that a reader sees comes from the site.
- **When something is missing** it writes no file and gives one plain line that says what is wrong. An older `app.json` stays as it was.
- **Same folder, same bytes.** Two runs over one folder differ in the field `generated` alone.

I ran it on a copy of the site at `9a416fab`, the newest commit today. These are the checks:

| Check | Result |
|---|---|
| The tool's own test: 34 checks, and 25 planted faults that must stop it | all right |
| `tools/check-pages.py` on the site and on seven changed copies of it | all right |
| `am-index-check` on the first file, after the file the app was built with | accepted, 1,258 hashes match the published files |
| `am-index-check` on a changed word, a new essay, a new experiment, new pictures, an essay taken off, a page that moved, all of these at once, and the way back | accepted each time |
| `am-index-check` on a file cut in half, an empty file and an error page | refused each time |
| `am-index-check` on a file that names a page that does not exist | stopped, and it names the page |

**The first file is not quite the file in the app.** The words, the order and the pictures are the same. Four things differ, and in each the tool follows the site as it stands today:

- The dates of the last change now come from the pages. In the app's copy they are later.
- The home page shows new small drawings for "Artificial Minds and the Law" and "How Attention Works in a Transformer". The app's copy names the old ones.
- The date of "Folding a Protein, Folding a Shirt" differs by one day, 10 November on the site and 11 November in the app.
- The app's copy holds an old check number for the gallery page.
