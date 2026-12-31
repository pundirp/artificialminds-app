# Notes for App Review, version 1.0

A draft for the owner to edit. Checked against `main` 53556c3c on iPhone and iPad by Duet's walks 7 and 8 on 27 December 2026, and written for the build that is submitted.

The block is plain ASCII with no Markdown. App Store Connect's Notes field takes up to 4000 bytes ([Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)). Leave "Sign-in required" unticked: there is no account. The contact name, phone and email go in App Store Connect's own fields and never in this repository.

```text
Artificial Minds is a literary publication about humans and artificial minds living side by side. It appears on the web at artificial-minds.org, and now as this app. The app has illustrated essays, interactive experiments and Still Point Gallery, with original works of art made by AI models. The app is free, and it makes the publication more interactive and easier to come back to. It requires no account today, and it is not meant for purchases or additional revenue. It has no ads and collects no data.

What the app does that the website does not (guideline 4.2):
- Offline: every essay and experiment ships inside the app and opens with no connection.
- Native screens: Home, Latest, Gallery and Experiments are drawn by the app. Home's illustrations move.
- A Today's picture widget in three sizes, with a new picture each day.
- Spotlight finds essays, chapters and pictures from the Home Screen.
- A picture viewer with pinch to zoom, swipe between pictures, Share, and Save to Photos (add-only permission).
- The app keeps your place in each essay. Home offers Continue reading: the essay you are in, or the next one after you finish it.
- Search covers every essay, chapter and picture on the device, also offline.

How to see each feature:
1. Offline: open the app once, turn on Airplane Mode, then open an essay, an experiment and Search.
2. Home: tap a band to open its card. Tap the card to open the essay. The Artificial Minds logo at the top left always returns to Home.
3. Reader: open "Artificial Minds and the Law". On iPhone the top bar slides away as you scroll down and returns as you scroll up. The list button opens Contents. On iPad, Contents is open at the start. Swipe from the left edge to go back. When the page behind is not Home, a back arrow also stands before the logo.
4. Share: tap the share button at the top of an essay, an experiment or a tab. The panel has Copy link, Email, WhatsApp, LinkedIn, X, Bluesky, and More options for the system share sheet. "Share this article" at the end of each essay opens the same panel. The app holds no social accounts and posts nothing itself.
5. Menu: on Home, tap "..." at the top right. Full site map, About Artificial Minds and Settings are rows at the top, with the articles below. Load more shows the rest.
6. Settings: text size on a slider, one switch that keeps the gallery's pictures offline (the size stands under it, before anything is downloaded), About Artificial Minds, Privacy policy and Send a message. Send a message opens the contact form on the Artificial Minds site in Safari.
7. Search: tap the magnifying glass on Home and type "thermostat".
8. Gallery: "About Still Point" at the top opens the introduction. Tap a picture to open it. On a picture that has a note, the "i" shows it, and "..." has Share, Copy link and Save to Photos.
9. Experiments: open "Where the Light Begins". Drag the red handle on the line up or down, then drag the marker.
10. Widget: touch and hold the Home Screen, tap Edit (a paintbrush on newer systems), then Add Widget, and search for Artificial Minds.
11. Spotlight: swipe down on the Home Screen and type "Aldous Finch". On iPhone, scroll below the websites to see the essay.

Essays are pages from the Artificial Minds site, shown in the app's reader so that they keep their maps, figures and interactive parts. The reader loads only that site. Links to other websites open in Safari. The covers in the essay "The AI-Future Canon" identify the books that it discusses. New essays from the Artificial Minds site will appear in the app, as pages in the same reader.

The app runs on iPhone and iPad and is light mode only.

Privacy policy: https://artificial-minds.org/privacy/privacy.html
Support: https://artificial-minds.org/app/app-support.html
```

No line of the block waits on a change. The four changes that an earlier version of this file called W1 to W4 (the bar that hides on scroll, the share panel, the "..." menu, Search and Contents) are all on `main`. If the "..." menu changes again before the build is submitted, read step 5 again.

## Where each line comes from (52eec054)

| Line | Evidence |
|---|---|
| Collects no data | `BuildFlags.countVisitsOnDevices = false`; `PrivacyInfo.xcprivacy` lists no collected data |
| Essays and experiments ship in the app | `Pages/manifest.json`; tested offline on simulators with the app's test switch |
| Logo to Home; card opens the essay | `BarLogo`, `OpenCardPanel`; `LogoHomeTests` |
| Contents, edge swipe, back arrow | `ReadingBar`, `BarBack`, `ReaderView`. An article shows the Contents button where Home shows Search |
| Continue reading | `ContinueStrip`, `ReadingPlace.strip`. Its one label is "Continue reading", as on the website |
| Share targets | `SharePanel`: each choice opens the service's own web address, as the website's panel does |
| Menu | `ReadingMenu` (the rows at the top: Full site map, About Artificial Minds, Settings; on the About page the row to it is not there), `MenuCards` (the articles, Load more); `MenuTests` |
| "About Still Point", picture viewer | `GalleryView`, `PictureViewer` |
| Widget in three sizes, Spotlight | `TodaysPictureWidget`, `SpotlightIndexer`. Neither has a recorded check on a real iPhone or iPad |
| Reader loads only the site | The rule list in `SiteWebView` and the refusals in `SchemeHandler` |

Left out of the block:
- Universal links. The links file is live, and Apple's own copy of it answered on 23 December. If the owner sees a link open the app on his iPhone, this line can be added: "A link to an essay on artificial-minds.org, tapped in Messages or Notes, opens in the app."
- The opening. The block says nothing about what a reviewer sees at the start, so no line of it became untrue on 31 December 2026, when the opening got the television of the app icon and went from 2.56 to 3.84 seconds. It plays on a cold start that comes to Home. A tap, a scroll or a key ends it, and with Reduce Motion it does not play (`Opening`). A sentence for it waits for the owner's word.
- Macs with Apple silicon and the iPhone Duo. Neither has been tried on a real device.

Before pasting, the owner or a tester walks all eleven steps on the submitted build after a fresh install.
