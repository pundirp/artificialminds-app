# Screenshots for App Store Connect

Source: Apple's [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications), read 10 December 2026.

Apple's rules that apply:
- "You must include at least one screenshot and can upload up to 10 screenshots per device size in .jpeg, .jpg, or .png formats."
- "Images can't include alpha channels or transparencies."
- "If your app's user interface is consistent across multiple device sizes and localizations, you only need to provide screenshots for the highest required resolution. App Store Connect automatically scales them down for smaller device sizes."
- Guideline 2.3.3: "Screenshots should show the app in use, and not merely the title art, login page, or splash screen." ([guidelines](https://developer.apple.com/app-store/review/guidelines/))

## What is required for this app today

| Slot in App Store Connect | Required? | Accepted pixel sizes (portrait) | Simulator that makes it (points x 3 or x 2) |
|---|---|---|---|
| iPhone with Dynamic Island (medium display) | **Required**: "At least one screenshot for iPhone with Dynamic Island (medium display)." | 1206 x 2622 or 1179 x 2556 | **iPhone 17 Pro**, iPhone 17 or iPhone 18 Pro (402 x 874 points at 3x = 1206 x 2622). This is CI's iPhone already (`.github/workflows/ci.yml:54`). |
| iPad 13-inch | **Required** (the app runs on iPad): "At least one screenshot for iPad 13-inch display." | 2064 x 2752 or 2048 x 2732 | **iPad Pro 13-inch (M5)** or iPad Air 13-inch (M4) (1032 x 1376 points at 2x = 2064 x 2752). **Not** CI's iPad: CI picks 11-inch models (`ci.yml:57`), whose screenshots do not fit this slot. |
| iPhone with Dynamic Island (large display) | Optional; if absent, the Face ID large display set is scaled, and that set is "Required if app runs on iPhone and screenshots for iPhone with Dynamic Island (large display) aren't provided". In practice App Store Connect fills both from the medium set when the interface is the same; check the media manager after upload. | 1320 x 2868, 1290 x 2796 or 1260 x 2736 | iPhone 17 Pro Max (440 x 956 points at 3x = 1320 x 2868), if the owner wants it exact. |
| iPhone Duo, outer display | Optional now. "Starting in April 2027, screenshots will be required for any app using the iOS 27.1 SDK or later." The app builds with Xcode 27.2, so updates after April 2027 will need them. Giving them earns the "made for iPhone Duo" badge. | 1398 x 2034 | iPhone Duo simulator, folded (466 points wide at 3x). CI has it (`ci.yml:60`). |
| iPhone Duo, inner display | As above | 2007 x 2853 | iPhone Duo, unfolded (669 points wide at 3x). **Only on the owner's Mac** (Device Hub): no command unfolds the simulator in CI (NOTES, sitting 4). |

Note: a developer forum post reports that the iPhone Duo slot may not yet appear in App Store Connect's device list ([thread 845505](https://developer.apple.com/forums/thread/845505)). If it is missing, skip the Duo set for 1.0.

Landscape sizes are accepted too, but portrait is the app's natural shape; use portrait everywhere.

## Which screens, in order (the first three carry the listing)

The order shows the native app first, so the listing itself answers the 4.2 question.

1. **Home** with one band open: the illustration, the title, Read. (CI test `testHome`.)
2. **Search** with results for a common word, showing chapters and pictures. (`testSearch`.)
3. **The reader** on "Artificial Minds and the Law", with the app's bar and the Contents sheet open. (`testReader`, plus a Contents tap.)
4. **Gallery**: Today's picture and The Collection. (`testTabsAndViewer`.)
5. **Picture viewer** on one picture, with its name and "n of 99". (`testTabsAndViewer`.)
6. **Offline**: Settings with both "Keep for offline" rows kept and "On this device now" showing the size, or Home with the "No connection" line and pictures still there. (OfflineTests.)
7. **Latest**, with NEW on the newest essay. (`testTabsAndViewer`.)
8. **Experiments**. (`testTabsAndViewer`.)
9. Optional: **the widget** on a real Home Screen, from the owner's device or Mac simulator. The in-app preview drawn under `-uiTestingWidgets` is a test picture, not the widget in use; do not upload it.

On iPad use the same screens; Home with the list beside the open card shows the iPad layout best. On the Duo outer display, Home and the reader; on the inner display, Home with the list beside the card.

## How to make them

1. Use a TestFlight-equivalent Release build, online, after the website's batch 2 is live (so pictures are not grey and the content is current).
2. Before each capture: `xcrun simctl status_bar <device> override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 --batteryState charged --batteryLevel 100`.
3. Light appearance only (the app forces light). Default text size.
4. Capture with `xcrun simctl io <device> screenshot --type=png file.png`, or export the UI tests' attachments as CI does. Check the size with `sips -g pixelWidth -g pixelHeight file.png`.
5. Remove any alpha channel: `sips -s format jpeg file.png --out file.jpg` (JPEG has none), or re-save the PNG without alpha.
6. No device frames or text overlays are needed; if the owner adds captions, they are his own words.
7. Nothing in a screenshot may show the test traces, test switches or draft placeholder lines ("This test build does not send messages yet.").

## The library: many more plain screens, for previews and later work

The workflow `store-screenshots.yml` also takes a library of plain screens on each device: the iPhone 17 Pro, the iPad Pro 13-inch and the iPhone Duo folded (its outer display, 1398 x 2034). The test is `testStoreScreenshotsLibrary` in `Submission/screenshot-driver/StoreScreenshots.swift`. It covers Home with each card open, Latest, Experiments, Search, Settings, every experiment in a few states, the gallery and the viewer on chosen works, and every essay at its top, with Contents open and at several chapters.

- The pictures are in `Submission/screenshots/library/<device>/<section>/NN-name.png`. The devices are `iphone-dynamic-island-medium`, `ipad-13-inch` and `iphone-duo-outer`.
- `Submission/screenshots/library/INDEX.md` lists every picture with its device, section, screen and pixel size. It also lists each screen the test could not reach, with the reason.
- A screen that is not taken never stops the others from being committed. The checks on `plain/` and `sources/` stay as strict as before.
- The library is not the App Store set. Any of its screens can go into a composed screenshot later.

To add a screen, add one call to the test: `libShot("<section>", "NN-name")` after the steps that reach the screen, and `libSkip("<section>", "NN-name", "<reason>")` on the path where it cannot be reached. Section and name use lower-case letters, digits and hyphens, and NN is two digits. For a new essay, add one `EssayPlan` to `essayPlans`. Then push any commit to `submission/kit` whose message does not contain `[skip ci]`.

The test stops taking screens after 55 minutes on a device and lists the rest as not taken, so the job stays inside its time limit.
