# Submission kit report, version 1.0 (iPhone and iPad)

The kit is not complete. The screenshots in this branch were taken on `main` at 94e6b42. `main` has moved to 417334c since, with counting off and the reader fixes, so one retake on the new `main` is under way.

## The `main` commit the pictures show

`94e6b4282a4aaa40277f8a23270d40b3fd62df5e`. The workflow checks out the newest `main` on every run, so a retake shows whatever `main` holds then.

## The pictures and their check

The check below is the file the workflow wrote (`Submission/screenshots/CHECK.md`), copied here unchanged.

 Screenshot check

Written by `Submission/screenshot-driver/finish.py` in the workflow `store-screenshots.yml`. Do not edit by hand.

`main` commit the app was built from: duo 94e6b4282a4aaa40277f8a23270d40b3fd62df5e, ipad 94e6b4282a4aaa40277f8a23270d40b3fd62df5e, iphone 94e6b4282a4aaa40277f8a23270d40b3fd62df5e

Each file was re-saved as 8-bit RGB PNG. Colour type 2 is RGB with no alpha channel. The last column but one counts elements whose identifier holds "trace" at the moment of the picture.

| File | Pixels | Format | Colour | Bytes | Hidden labels | Result |
|---|---|---|---|---|---|---|
| ipad-13-inch/01-home.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 1,239,686 | 0 | OK |
| ipad-13-inch/02-search.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 562,259 | 0 | OK |
| ipad-13-inch/03-reader.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 1,311,030 | 0 | OK |
| ipad-13-inch/04-gallery.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 3,056,207 | 0 | OK |
| ipad-13-inch/05-viewer.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 378,807 | 0 | OK |
| ipad-13-inch/06-settings-offline.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 2,507,023 | 0 | OK |
| ipad-13-inch/07-latest.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 672,180 | 0 | OK |
| ipad-13-inch/08-experiments.png | 2064 x 2752 | PNG | RGB, bit depth 8, colour type 2 | 493,287 | 0 | OK |
| iphone-dynamic-island-medium/01-home.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 570,023 | 0 | OK |
| iphone-dynamic-island-medium/02-search.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 220,769 | 0 | OK |
| iphone-dynamic-island-medium/03-reader.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 896,738 | 0 | OK |
| iphone-dynamic-island-medium/04-gallery.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 1,430,961 | 0 | OK |
| iphone-dynamic-island-medium/05-viewer.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 223,261 | 0 | OK |
| iphone-dynamic-island-medium/06-settings-offline.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 109,735 | 0 | OK |
| iphone-dynamic-island-medium/07-latest.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 699,126 | 0 | OK |
| iphone-dynamic-island-medium/08-experiments.png | 1206 x 2622 | PNG | RGB, bit depth 8, colour type 2 | 409,991 | 0 | OK |

Pictures: 16. Result: all OK.

- iphone-dynamic-island-medium: 8 pictures from the iPhone 17 Pro simulator
- ipad-13-inch: 8 pictures from the iPad Pro 13-inch (M5) simulator
- iphone-duo-outer: none taken in this run

How the pictures were made:

- A Release build of `main`, so the test switches (`-uiTesting` and the hidden trace labels) are not in the app. The workflow fails if the string `-uiTesting` is in the binary.
- The driver also counts every element whose identifier holds "trace" before each picture, and fails at any count above 0. The count for every picture is in the table above.
- Light appearance, status bar set to 9:41 with full battery and full signal, portrait.
- Launch settings: the Home intro is dismissed (`-introDismissed YES`), and Latest's last visit is empty, so the NEW marks show. The owner decides whether Home should show the intro instead.
- No frames, captions or added text. Alpha is removed by flattening onto white, and each file is saved as 8-bit RGB PNG.
- Apple's screenshot page, read on 15 December 2026, matches SCREENSHOTS.md. It states no file size limit; the check uses 10 MB as a safe ceiling.

The offline screen: Settings as the app shows it on a fresh install, with nothing tapped. The header "Keep for offline", the row "All essays and experiments" marked Kept with no button (the app carries them), the row "The gallery's pictures" with its size and a Keep button, and the line "On this device now".

## What was not taken, and why

- Screen 9, the Today's picture widget on a Home Screen. A UI test cannot place a widget on the Home Screen, and SCREENSHOTS.md rules out the test-only widget screen (`-uiTestingWidgets`). The owner can take it on his own device after adding the widget.
- The iPhone Duo inner (unfolded) display, 2007 by 2853. No command unfolds the Duo simulator in CI. Apple requires Duo pictures only from April 2027 for apps on the iOS 27.1 SDK or later.
- The large Dynamic Island iPhone sizes. Apple scales them from the medium set when they are absent.

## Counts against Apple's limits

| Field | Draft | Limit | Result |
|---|---|---|---|
| Name | 16 characters | 30 characters | within |
| Subtitle option 1 | 29 characters | 30 characters | within |
| Subtitle option 2 | 28 characters | 30 characters | within |
| Subtitle option 3 | 30 characters | 30 characters | within |
| Promotional text | 158 characters | 170 characters | within |
| Description | 2339 characters | 4000 characters | within |
| Keywords | 93 bytes | 100 bytes | within |
| What to Test | 487 characters | 4000 characters | within |
| Review notes | 2770 bytes | 4000 bytes | within |

## The owner's open decisions

1. Submit a build from `main` at merge ea22e3a or later. That merge turned counting off, and Data Not Collected, the review notes' step 8 and the description's last sentence rest on it. Rejection audit R01 is fixed on `main` too (6669010).
2. Check every review-notes step by hand on the submitted build, as CHECKLIST step 18 says. The evidence table in LISTING-DRAFT.md section 14 comes from the code and the UI tests.
3. The Support URL: the About page has a form and no email, phone or address. Apple asks for contact information "as may be required by local law".
4. The subtitle, from three options. I suggest "Essays, stories and pictures".
5. The categories: Books and Education are proposed.
6. Content rights: whether he holds the rights to the 70 book covers and the redrawn Apple figure.
7. The age rating: the drafts give 13+, because of infrequent drug references and infrequent realistic violence. CHECKLIST 25 expected 9+. Answering None to those two gives 9+.
8. Accessibility labels: VoiceOver, Voice Control, Differentiate Without Color Alone and Reduced Motion only after his device check (CHECKLIST 22). Sufficient Contrast needs one colour fixed on "Your Order Is on the Truck" (#7d7d7d, about 4.1:1) or the answer No. Larger Text is No, because the reader stops at 135%.
9. Whether to add the app paragraph in LISTING-DRAFT.md section 7 to the privacy policy page.
10. Whether the Home picture should show the intro, which the set leaves dismissed.
11. The name in the copyright line.

## How to retake the pictures

One empty commit on `submission/kit` starts the workflow, which takes the set again on the newest `main` and commits it here:

```sh
git commit --allow-empty -m "Retake the store screenshots" && git push origin submission/kit
```

Commits whose message holds `[skip ci]` do not start it. The run uses two macOS jobs, iPhone (with the Duo outer display when that simulator exists) and iPad.

