# Notes for App Review, version 1.0 (draft for the owner)

Not approved copy. A plain draft for the owner to edit in his own words, written with guideline 4.2 in mind. It replaces the earlier draft in this file and the one in `LISTING-DRAFT.md` section 14.

Apple (Platform version information, read 16 December 2026): "The Notes field can contain up to 4000 bytes." The block below is plain ASCII with no Markdown: 2999 of 4000 bytes. Tick "Sign-in required: No"; no demo account exists or is needed. The owner types his contact details only in App Store Connect's own contact fields, never in this repository.

Guideline 4.2, the reason these notes exist: "Your app should include features, content, and UI that elevate it beyond a repackaged website." And 4.2.2: "Other than catalogs, apps shouldn't primarily be marketing materials, advertisements, web clippings, content aggregators, or a collection of links." The notes answer that with the four things the approved direction names: the interactive experiences, the original content, the native functions and the educational value.

```text
Artificial Minds is the app of artificial-minds.org, a small independent publication about artificial intelligence: illustrated essays, interactive experiments and Still Point Gallery, 99 pictures made by AI models. Everything in it is original and written for this publication. The app is free. It needs no account, has no purchases and no ads, and collects no data.

Why it is more than the website (guideline 4.2):
- Native screens: Home, Latest, Gallery and Experiments are built by the app from the site's index, with their own illustrations and motion.
- Interactive experiments: five experiments on consciousness that the reader does, not just reads.
- Offline: every essay and experiment ships inside the app and opens with no connection.
- Search across every essay, chapter and picture on the device, also offline.
- A reader with Contents, text size, your place kept in each essay and footnotes in a sheet.
- A picture viewer with zoom, swipe, Share, Copy link and Save to Photos (add-only).
- A Today's picture widget in three sizes, and Spotlight search of essays, chapters and pictures.

Educational value: the essays explain how chatbots work through a murder mystery (Who Killed Aldous Finch?), why a toddler needs far fewer words than a chatbot, how AI detectors and watermarks work, and what the law says about AI. For one essay a language model was run step by step, for another three fine-tuned versions were trained, and the essays list their sources.

How to see each feature:
1. Home: tap any band to open it, then Read. The open card's illustration moves (Reduce Motion stops it).
2. Experiments tab: open Where the Light Begins and drag the red line, then the marker. Open Human or Machine? and choose Human or Machine for each sentence.
3. Gallery: tap Today's picture or any picture to open the viewer. "..." gives Share, Copy link and Save to Photos.
4. Search: tap the magnifying glass and type "thermostat" or "toddler".
5. Offline: turn on Airplane Mode and open Home, an essay, an experiment, Search and the gallery.
6. Reader: open "Artificial Minds and the Law" from Latest. Tap the list button for Contents. Links to other websites open in Safari.
7. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture. Open the app once first.
8. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch".
9. Settings (gear, top left): Keep for offline keeps the gallery's full-size pictures. Send a message opens the contact form on my site in Safari. Privacy Policy opens the policy.

The essays are pages from my own site, shown in the app's reader so they keep their figures, maps and interactive parts. The reader loads only my site and blocks every other host.

The app runs on iPhone and iPad (including Split View and Stage Manager). It is light mode only.

Privacy policy: https://artificial-minds.org/privacy/privacy.html
Support: https://artificial-minds.org/app/app-support.html
```

## Each statement against `main` a7b615f

| Statement | True on main? | Evidence |
|---|---|---|
| Free, no account, no purchases, no ads, collects no data | Yes | No StoreKit, AdSupport, AppTrackingTransparency or sign-in import in `App`, `AMCore/Sources`, `Widget`. `BuildFlags.swift:23` `countVisitsOnDevices = false`. `PrivacyInfo.xcprivacy` lines 11 to 16. |
| Native Home, Latest, Gallery and Experiments | Yes | `App/Shell/RootView.swift` tabs; `App/Home/HomeView.swift` draws Home from the index; `JourneyTests.testHome`, `testTabsAndViewer`. |
| Five interactive experiments | Yes | `App/Experiments/ExperimentsView.swift` lists them under "The five experiments" and opens each in `ExperimentScreen`. The pages: "Drag the red line up or down to where experience begins. Then drag the marker" (`c08-where-light-begins.html`); "For each, choose Human or Machine, then reveal" (`c03-two-reports.html`). |
| Every essay and experiment ships in the app | Yes | Settings row "All essays and experiments", Kept, no button (`SettingsView.swift`); `OfflineTests.test4FirstLaunchOfflineWithTheBundle`. |
| Search on the device, also offline | Yes | `App/Search/SearchView.swift`; `JourneyTests.testSearch` ("thermostat", "toddler"); `OfflineTests.test2EverythingOpensWithNoConnection`. |
| Reader: Contents, text size, place kept, footnotes | Yes | `ReaderView.swift` (Contents; More holds Smaller and Larger); `LastPlace`; `Contract/reader.js` note sheet; `JourneyTests.testReader`. |
| Viewer: zoom, swipe, Share, Copy link, Save to Photos | Yes | `PictureViewer.swift`; `ShellTests.testC11SaveToPhotos`. |
| Widget in three sizes; Spotlight | Yes | `Widget/TodaysPictureWidget.swift:22`; `SpotlightIndexer.swift`; `WidgetAndSpotlightTests`. |
| Educational value: the essays named | Yes | See `COPY-FACTCHECK.md` rows 3 to 5, 10 to 12, 20 to 23. |
| Step 6, links to other websites open in Safari; the reader blocks other hosts | Yes | `SiteWebView.swift` rule list; `LinkRouter.swift`; rejection audit R17. Counting is off, so no counter address is allowed. |
| Step 9, Send a message in Safari; Privacy Policy | Yes | `SettingsView.swift:73` opens the About form when `openMessageForm` is on, which it is on every device build. |
| iPhone and iPad, Split View and Stage Manager, light only | Yes | No `UIRequiresFullScreen`; `UISupportedInterfaceOrientations~ipad` in `project.yml`; `UIUserInterfaceStyle: Light` (project.yml line 88). |

Left out on purpose: universal links (not confirmed on the live site in this kit), and the iPhone Duo (not shot in this round; the owner can add a line after his own device check).

The owner walks each numbered step on the submitted build before he pastes the notes (CHECKLIST step 18).
