# Notes for App Review, version 1.0

A draft for the owner to edit. Checked against `main` cb65cb7 (TestFlight build 17) on 23 December 2026, and written for the build that is submitted, which also holds the four changes W1 to W4 below.

The block is plain ASCII with no Markdown. App Store Connect's Notes field takes up to 4000 bytes ([Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)). Leave "Sign-in required" unticked: there is no account. The contact name, phone and email go in App Store Connect's own fields and never in this repository.

```text
Artificial Minds is the app of artificial-minds.org, a small publication of illustrated essays about artificial intelligence, with five interactive experiments and Still Point Gallery, 99 pictures made by AI models. I publish the site and the app. The app is free. It needs no account, has no purchases and no ads, and collects no data.

What the app does that the website does not (guideline 4.2):
- Offline: every essay and experiment ships inside the app and opens with no connection.
- Native screens: Home, Latest, Gallery and Experiments are drawn by the app. Home's illustrations move.
- A Today's picture widget in three sizes, with a new picture each day.
- Spotlight finds essays, chapters and pictures from the Home Screen.
- A picture viewer with pinch to zoom, swipe between pictures, Share, and Save to Photos (add-only permission).
- The app keeps your place in each essay. Home offers Continue reading, or Read next after you finish one.
- Search covers every essay, chapter and picture on the device, also offline.

How to see each feature:
1. Offline: open the app once, turn on Airplane Mode, then open an essay, an experiment and Search.
2. Home: tap a band to open its card. Tap the card to open the essay. The Artificial Minds logo at the top left always returns to Home.
3. Reader: open "Artificial Minds and the Law". The top bar slides away as you scroll down and returns as you scroll up. The list button opens Contents. Swipe from the left edge to go back.
4. Share: tap the share button in an essay for Copy link, Email, WhatsApp, LinkedIn, X, Bluesky, or More options for the system share sheet. The same menu is at the end of each essay. The app holds no social accounts and posts nothing itself.
5. Menu: tap "..." at the top right for all articles, the site map, About and Settings (the gear icon).
6. Settings: text size, Keep for offline (the gallery's full-size pictures, with the size shown first), Send a message and Privacy policy. Send a message opens the contact form on my website in Safari.
7. Search: tap the magnifying glass on Home and type "thermostat".
8. Gallery: "About Still Point" at the top opens the introduction. Tap a picture to open it. The "i" shows its note, and "..." has Share, Copy link and Save to Photos.
9. Experiments: open "Where the Light Begins". Drag the red line, then the marker.
10. Widget: touch and hold the Home Screen, tap Edit, Add Widget, and search for Artificial Minds.
11. Spotlight: swipe down on the Home Screen and type "Aldous Finch".

Essays are pages from my own site, shown in the app's reader so that they keep their maps, figures and interactive parts. The reader loads only my site. Links to other websites open in Safari.

The app runs on iPhone and iPad and is light mode only.

Privacy policy: https://artificial-minds.org/privacy/privacy.html
Support: https://artificial-minds.org/app/app-support.html
```

## Lines that wait on a change

These lines are not true of build 17. Paste them only when the named change is in the submitted build. If a change does not make it, use the wording at the right.

| Mark | Change, not merged on 23 December | Line | Wording true of build 17 |
|---|---|---|---|
| W1 | The top bar hides on scroll | Step 3, second sentence | Delete the sentence |
| W2 | The share menu | Step 4 | "Share: the share button at the top opens the system share sheet. At the end of each essay, Copy link and Share offer Email, WhatsApp, LinkedIn, X and Bluesky. The app holds no social accounts and posts nothing itself." |
| W3 | The new "..." menu | Step 5, "(the gear icon)" and the order of the list | "Menu: tap "..." at the top right for the site map, Settings, all articles and About." |
| W4 | The new Search and Contents | None. The steps name no layout | The steps stay as they are. Walk 3 and 7 again after the merge |

## Where each line comes from (cb65cb7)

| Line | Evidence |
|---|---|
| Collects no data | `BuildFlags.countVisitsOnDevices = false`; `PrivacyInfo.xcprivacy` lists no collected data |
| Essays and experiments ship in the app | `Pages/manifest.json`; Settings shows "All essays and experiments" as kept; tested offline on simulators with the app's test switch |
| Logo to Home; card opens the essay | `BarLogo`, `OpenCardPanel`; `LogoHomeTests` |
| Contents, edge swipe | `ReadingBar`, `ReaderView`. An article shows the Contents button where Home shows Search |
| Continue reading, Read next | `ContinueStrip`. Its "Read next" label still waits for the owner's yes |
| Share targets | `SiteWebView.shareArticle` opens each service's own web address |
| "About Still Point", picture viewer | `GalleryView`, `PictureViewer` |
| Widget in three sizes, Spotlight | `TodaysPictureWidget`, `SpotlightIndexer`. Neither has a recorded check on a real iPhone or iPad |
| Reader loads only the site | The rule list in `SiteWebView` and the refusals in `SchemeHandler` |

Left out of the block:
- Universal links. The links file is live, and Apple's own copy of it answered on 23 December. If the owner sees a link open the app on his iPhone, this line can be added: "A link to an essay on artificial-minds.org, tapped in Messages or Notes, opens in the app."
- Macs with Apple silicon and the iPhone Duo. Neither has been tried on a real device.

Before pasting, the owner or a tester walks all eleven steps on the submitted build after a fresh install.
