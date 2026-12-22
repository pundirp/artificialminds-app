# Third walk: the three faults from the owner's iPhone, and the fixes for them

**No verdict yet.** The first part, the faults before any fix, is below. The second part waits for the branch `coord/candidate-1`.

### The runs

- Before the fixes, iPhone SE and iPhone 17 Pro: 51184726051 and 51190874185.

## Before the fixes: the three faults on main e556ef3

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
