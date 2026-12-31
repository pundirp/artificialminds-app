# Screenshots for App Store Connect

Apple's page was read again on 22 December 2026: [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications).

## What Apple requires

| Slot | Needed to submit | Pixels, portrait |
|---|---|---|
| iPhone with Dynamic Island, medium display | Yes, at least one | 1206 x 2622 or 1179 x 2556 |
| iPad 13-inch | Yes, at least one, because the app runs on iPad | 2064 x 2752 or 2048 x 2732 |
| iPhone Duo, outer display | From April 2027 | 1398 x 2034 |
| iPhone Duo, inner display | From April 2027 | 2007 x 2853 |
| Every other size | No. App Store Connect scales the sets above | |

Each slot takes 1 to 10 files, PNG or JPEG, with no alpha channel. A Duo set adds a "made for iPhone Duo" badge to the product page.

## The sets that exist

1. **The owner's tiles**, the set to upload. They are in his Artificial Minds folder and not in this repository: `iphone-round-28-ten-tiles-current` (ten files, 1206 x 2622) and `ipad-round-22-ten-tiles-current` (ten files, 2064 x 2752). All twenty are RGB with no alpha, so App Store Connect will take the files.
2. **The kit's composed set** on branch `submission/kit`, `Submission/screenshots/app-store/` (eight iPhone, eight iPad). It shows the app of 16 December and is superseded.
3. **The kit's source screens and library** on the same branch. The workflow "Store screenshots" takes them and commits them there. The iPad set is from main 33c894a, the iPhone set from c1eb05f, and the Duo set from 81d3831 with some tiles retaken from cb65cb7. The viewer changed after the first three.

## What to change in the owner's tiles before upload

Guideline 2.3 asks that screenshots reflect the app, 2.3.3 that they show the app in use, and 2.3.10 bars the names of other mobile platforms in metadata ([guidelines](https://developer.apple.com/app-store/review/guidelines/)).

| Tile | What it shows | Change | When |
|---|---|---|---|
| iPhone 08, iPad 08 | The words "Google Pixel phones" on the first network card | Crop that card out or show other cards | Now |
| iPhone 04, iPad 04 | "Companion to ..." lines. The twelve articles have no companions now | Retake, and drop the line under iPad 04's headline | Now |
| iPhone 04, 05, 07, 10; iPad 04, 07, 10 | The old bar with a back arrow | Retake. An essay opened from Home has the logo alone, and one opened from elsewhere has the arrow before the logo | Now |
| iPad 06 | The old "Close" word on the experiment | Retake | Now |
| iPhone 02 | The old gear on the Duo, and a straight break in the brush stroke behind it | Retake the screen, mend the stroke | Now |
| iPhone 01, 03; iPad 01, 03 | Artwork and words, with no screen of the app | The owner's choice. Guideline 2.3.3 asks for the app in use | Before upload |

The changes these tiles waited for (the bar that hides on scroll, the share panel, the "..." menu, Search and Contents) are on `main` since 23 December. A tile that shows the "..." menu, the share panel or the end of an essay needs a retake too, since all three look different now. Thirteen gallery pictures were also swapped on 23 December, so look for the old ones.

**The new icon and opening, 31 December 2026.** No tile has to change for them. All thirty were looked at (`iphone-round-29-ten-tiles-current`, `ipad-round-23-ten-tiles-current`, `duo-round-2-ten-tiles-current`): none shows the app icon or the opening. The brain on iPhone 07 is a drawing from an essay. Make no tile of the opening alone: guideline 2.3.3 asks for the app in use, and names the splash screen as what does not count.

## How to take a screen

- Push to `submission/kit`, or ask the agent who works there. That agent was active on 23 December. The workflow runs on the owner's Mac and checks the size, the format and the hidden test labels of each file.
- Use a Release build of the commit that is submitted, the 9:41 status bar, light appearance and the default text size.
- No screenshot may show a test trace or a placeholder.
