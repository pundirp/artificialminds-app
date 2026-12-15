# App Store listing: drafts for the owner, version 1.0 (iPhone and iPad)

Every sentence in this file is a draft for the owner. Each field below gives Apple's limit in Apple's words, the draft, and its count. The counts come from a script, so they match the text exactly. Apple's pages were read on 15 December 2026.

Nothing here names the owner. The copyright line leaves his name blank. The EU trader status is not part of this kit.

`fix/v1-counting-off` reached `main` on 15 December 2026 (merge ea22e3a), so `AMCore/Sources/AMCore/Util/BuildFlags.swift` on `main` sets `countVisitsOnDevices` to `false`. The build that is submitted must come from that commit or later. An older build counts visits on devices, and the privacy answer and the review notes below would be wrong for it.

## 1. Name

Apple (App information): the name must be "at least two characters and no more than 30 characters".

Draft for the owner:
```text
Artificial Minds
```
Count: 16 of 30 characters. It matches `CFBundleDisplayName` in project.yml. The owner checks in App Store Connect that the name is free. A fallback if it is taken: `Artificial Minds: Essays` (24 characters).

## 2. Subtitle

Apple (App information): "This can't be longer than 30 characters."

Drafts for the owner, one to choose:

| Option | Subtitle | Characters | Where the words come from |
|---|---|---|---|
| 1 | Getting to know the new minds | 29 | The home page's heading, "Getting to know the new artificial minds among us" |
| 2 | Essays, stories and pictures | 28 | The home intro, "told through essays, stories and pictures" |
| 3 | Playful dives into deep topics | 30 | The home intro and the About page, "playful, shallow dives into deep topics" |

Option 1 repeats the word "minds" from the name. Apple does not forbid that, but the subtitle shows next to the name. Option 2 tells a stranger what is inside. My suggestion is option 2.

## 3. Promotional text

Apple (Platform version information): "This property can't be longer than 170 characters." It can be changed later without a new review.

Draft for the owner:
```text
Eleven illustrated essays about artificial minds, five experiments to try on yourself and 99 pictures made by AI models. Every essay reads with no connection.
```
Count: 158 of 170 characters. The numbers come from `Starter/app.json`: eleven essays, five experiments and the gallery's "99 pictures made by seven AI models". "Every essay reads with no connection" rests on the essays shipping in the app (Settings shows them as "Kept" with no button, and `OfflineTests.test4FirstLaunchOfflineWithTheBundle`).

## 4. Description

Apple (Platform version information): "Limited to 4000 characters. The description should be in plain text, with line breaks as needed. HTML format isn't supported."

Draft for the owner:
```text
A machine can write a poem about rain without ever getting wet. For the first time, people share the world with new minds they built and still do not fully understand.

Artificial Minds is the app for artificial-minds.org. Here are playful, shallow dives into deep topics, told through essays, stories and pictures, for anyone curious about how artificial minds work and what happens next. This space is for humans and AI both.

ESSAYS
- Can Artificial Minds Feel? Search Me. An essay on AI consciousness and sentience.
- Artificial Minds and the Law. Can an AI own property, sue someone or be sued?
- Who Learns Faster, a Toddler or a Chatbot? Why AI needs so much data.
- A Likely Story. Did AI write this? A quiz, AI detectors and watermarks explained.
- A Talking Machine of Your Own. How LLMs work, run locally.
- Who Killed Aldous Finch? A transformer explainer, told as a murder mystery.
- How Attention Works in a Transformer. GPT-2 step by step, with real numbers.
- The AI-Future Canon. 70 books that predicted AI, ranked.
- Your Order Is on the Truck. How a company prepares its data for an AI agent.
- Folding a Protein, Folding a Shirt. A dozen deep learning networks and how they are built.
- Same Camera, New Lens. LoRA fine-tuning, with real runs made for the essay.

EXPERIMENTS
- The Mirror Search. Try to catch the one doing the reading.
- Human or Machine? Guess who wrote each one.
- The Grammar Trap. Take the word I out. See what is left.
- The Stitched Movie. Check how continuous a stream really is.
- Where the Light Begins. Draw the line where feeling starts. Then place the artificial mind.

STILL POINT GALLERY
Can an artificial mind make art that quiets a human mind? Ninety-nine pictures made by seven of these minds. Look slowly.

IN THE APP
- Every essay and experiment is inside the app, so it opens with no connection. Settings can keep the gallery's full-size pictures too.
- Search finds every essay, chapter and picture on the device.
- The reader has a contents list and a text size control, and it keeps your place in each essay.
- Footnotes open in a sheet.
- Share an essay's link, and save a picture to Photos.
- The Today's picture widget comes in three sizes.
- Spotlight finds essays, chapters and pictures from the Home Screen.

The app needs no account and shows no ads. It collects no data.
```
Count: 2339 of 4000 characters.

Where each part comes from:

- The first two paragraphs are the home page's intro, word for word, with one sentence added that names the site.
- The essay and experiment lines are the titles and lines in `Starter/app.json`, in sentence form.
- The gallery paragraph is the gallery card's own line in `Starter/app.json`.
- "Every essay and experiment is inside the app": Settings shows the row "All essays and experiments" as Kept with no button, because the app carries them (`App/Settings/SettingsView.swift`).
- Search: `App/Search/SearchView.swift`, `JourneyTests.testSearch`.
- Contents, text size and the kept place: `App/Reader/ReaderView.swift` (the Contents button, Smaller and Larger under More) and `LastPlace` in `App/Shell/RootView.swift`.
- Footnotes in a sheet: `Contract/reader.js` sends a note to the app, which shows it in its note sheet.
- Share: the reader's Share button shares the essay as a whole (`ReaderView.swift`, lines 274 to 280). Sharing a selected passage is not in 1.0 (`ReaderView.swift:569`, `case .selection: break`), so the description does not claim it.
- Save to Photos: `App/Viewer/PictureViewer.swift`, `ShellTests.testC11SaveToPhotos`.
- The widget's three sizes: `Widget/TodaysPictureWidget.swift:22`.
- Spotlight: `App/Spotlight/SpotlightIndexer.swift`, `WidgetAndSpotlightTests.testSpotlight`.
- "Collects no data": counting is off on `main` since merge ea22e3a, and `App/Resources/PrivacyInfo.xcprivacy` declares no collected data.

## 5. Keywords

Apple (Platform version information): "One or more keywords (each greater than two characters) describing your app. You can provide up to 100 bytes of content. Your app is searchable by app name and company name, so you shouldn't duplicate these values in the keyword list. Names of other apps or companies aren't allowed."

Draft for the owner:
```text
essays,consciousness,sentience,transformer,LLM,machine learning,chatbot,explainer,gallery,law
```
Count: 93 of 100 bytes, 10 keywords, each longer than two characters. No word from the name. No company or app name: "GPT-2" is left out because it names a company's model. "AI" is left out because Apple asks for more than two characters.

## 6. TestFlight: What to Test

Apple's TestFlight page gives this field a limit of 4,000 characters. I could not reread that page today, so the owner confirms the limit in App Store Connect.

Draft for the owner:
```text
Thank you for testing Artificial Minds 1.0. Please try these and tell me what goes wrong.
1. On Home, open a band and read the essay. Try Contents and the text size buttons under the ... button.
2. Search for a word, such as thermostat or toddler.
3. Turn on Airplane Mode, then open an essay, Search and the gallery.
4. Open a picture, pinch to zoom, and save it to Photos.
5. Add the Today's picture widget to the Home Screen.
6. Find an essay from Spotlight, for example Aldous Finch.
```
Count: 487 characters. Every step is one a UI test already does on `main`: `JourneyTests` (Home, Contents, Search), `OfflineTests`, `ShellTests.testC11SaveToPhotos` and `WidgetAndSpotlightTests`.

## 7. Support URL, marketing URL and privacy policy URL

| Field | Draft for the owner | Apple's rule | Page checked on 15 Dec |
|---|---|---|---|
| Support URL | https://artificial-minds.org/about/about.html | "This URL must lead to actual contact information (legal address, email address, telephone number), as may be required by local law, so that users can reach you regarding app issues, general feedback, and feature enhancement requests." | Loads. It has the Send a message form and a LinkedIn link. It shows no email address, phone number or postal address. |
| Marketing URL | https://artificial-minds.org/ | "The website where users get more information about the app." | Loads. The home page does not mention the app yet. |
| Privacy Policy URL | https://artificial-minds.org/privacy/privacy.html | Required for iOS apps. | Loads. Last updated 10 December 2026. It does not mention the app. |

Decisions for the owner:

- The Support URL. The About page offers a form only. Apple's wording asks for contact information "as may be required by local law". The owner decides whether the form is enough, or adds a contact line to the page. This kit does not write his contact details anywhere.
- The privacy policy. It would help a reviewer if the policy had one paragraph on the app. A draft for the owner, which names no service:

```text
The Artificial Minds app for iPhone and iPad collects no data. It has no account, no ads and no tracking. The essays ship inside the app, and the app keeps your reading place and settings on your device only. Send a message in the app opens this site's contact form in Safari.
```

## 8. Copyright

Apple (Platform version information): "The name of the person or entity that owns the exclusive rights to the app, preceded by the year the rights were obtained (for example, 2014 Example, Inc.). The copyright symbol is added automatically."

Draft for the owner (the owner fills in the blank):
```text
2026 ______
```

## 9. Category

Drafts for the owner:

- Primary: **Books**. Apple: "Apps that provide extensive interactivity for content that is traditionally offered in printed form. ... stories, comics, eReaders, coffee table books, graphic novels." The app is illustrated essays and stories, plus a picture book of a gallery. `LSApplicationCategoryType` in project.yml is already `public.app-category.books`, so this choice matches the build.
- Secondary: **Education**. Apple: "Apps that provide an interactive learning experience on a specific skill or subject." Most essays explain how AI works (the transformer mystery, attention with real numbers, LoRA, local models), and the experiments are interactive.
- The other fair choice for the secondary is **Reference**: "Apps that assist the user in accessing or retrieving information." Search and the law essay's tables fit it, but less well than Education.

## 10. Age rating questionnaire

The questions below are Apple's categories, in Apple's order and words, from "Age ratings values and definitions". In App Store Connect the content questions take None, Infrequent or Frequent, and the capability questions take Yes or No. The owner checks the form's own wording as he answers. Rejection audit row R09 is the evidence base, with the page lines checked again today.

| Group | Question | Proposed answer | Evidence |
|---|---|---|---|
| In-App Controls | Parental Controls | No | The app has no parental controls. |
| In-App Controls | Age Assurance | No | The app asks no one's age. |
| Capabilities | Unrestricted Web Access | No | The reader blocks every host except the site; links out open in Safari (R17, `SiteWebView.swift` rule list, `LinkRouter.swift`). |
| Capabilities | User-Generated Content | No | No accounts and no posting (R19). |
| Capabilities | Social Media | No | None in the app. |
| Capabilities | Messaging and Chat | No | Apple: "Users can directly communicate with one another". Send a message opens the site's form in Safari, outside the app, and reaches the owner only. |
| Capabilities | Shared Location | No | The app asks for no location. |
| Capabilities | Advertising | No | No ads. |
| Mature Themes | Profanity or Crude Humor | None | None found in the 18 bundled pages. |
| Mature Themes | Horror/Fear Themes | None | "Who Killed Aldous Finch?" is a fair-play puzzle mystery: a clockmaker is found dead, with no scenes of dread or gore. |
| Mature Themes | Alcohol, Tobacco, or Drug Use or References | Infrequent | Apple counts references. The law essay cites a state law against chatbots that steer a child toward "sexual conduct, drugs, self-harm or violence"; the consciousness essay mentions labs that study psychedelic drugs. |
| Mature Themes | Dating and Relationships | No | None. |
| Medical or Wellness | Medical or Treatment Information | None | No diagnoses or treatment advice. The protein essay reports a drug discovery as science. |
| Medical or Wellness | Health or Wellness Topics | No | No self-care or lifestyle advice. |
| Sexuality or Nudity | Mature or Suggestive Themes | Infrequent | Apple lists "real-world crimes, psychological trauma". The law essay reports a teenager's death by suicide after chatbot conversations and laws on chatbots and minors (R09). |
| Sexuality or Nudity | Sexual Content or Nudity | None | The law essay names sexual conduct only as the subject of laws. The owner confirms that no gallery picture shows nudity. |
| Sexuality or Nudity | Graphic Sexual Content and Nudity | None | None. |
| Violence | Cartoon or Fantasy Violence | None | No animated or fantastical harm. |
| Violence | Realistic Violence | Infrequent | R09 proposes infrequent mild violence for the murder mystery. Apple's example is "a bloody nose from being punched". The story reports a death and shows no fight, so the owner may judge None. Both are defensible; Infrequent is the safer answer. |
| Violence | Prolonged Graphic or Sadistic Realistic Violence | None | None. |
| Violence | Guns or Other Weapons | Infrequent | Apple counts references. The AI-Future Canon lists "Army of None: Autonomous Weapons and the Future of War". |
| Chance-Based Activities | Gambling | No | None. |
| Chance-Based Activities | Simulated Gambling | None | None. |
| Chance-Based Activities | Contests | Infrequent | Apple lists "trivia quizzes" and "the achievement of personal goals". "A Likely Story" opens with a quiz and "Human or Machine?" asks the reader to guess. Neither ranks users or gives prizes. |
| Chance-Based Activities | Loot Boxes | No | None. |

What these answers give, from Apple's table of rating values: infrequent alcohol, tobacco or drug references and infrequent realistic violence each lead to **13+**. Infrequent mature or suggestive themes alone lead to 9+, and infrequent contests to 4+. If the owner answers None for drug references and for realistic violence, the rating falls to 9+. I suggest the answers above: App Store Connect shows the rating before he saves, and a rating that is too low is a reason for rejection, while one that is too high is not.

## 11. Content rights

Apple (App information): "Apps that contain, show, or access third-party content must have all the necessary rights to that content or be otherwise permitted to use it under the laws of each App Store country or region in which they're available."

Proposed answer for the owner: **Yes, it contains, shows, or accesses third-party content**, and "I have the necessary rights" only if he holds them (rejection audit R06).

One plain sentence, draft for the owner, for his own record or for App Review if asked:
```text
The essays, experiments and pictures are mine. The AI-Future Canon shows the covers of 70 books to identify the books it discusses, and one essay shows a redrawn figure from Apple.
```
Count: 180 characters. The gallery's pictures were made by AI models at the owner's request. Whether he holds the rights to the book covers and the redrawn figure is his answer to give.

## 12. App Privacy: Data Not Collected

Apple's steps ("Manage app privacy"), with the answer for this app. Draft for the owner:

1. In Apps, select Artificial Minds.
2. In the sidebar, click App Privacy.
3. Under Privacy Policy, click Edit and enter https://artificial-minds.org/privacy/privacy.html. Leave the user privacy choices URL empty.
4. Under Data Types, click Get Started.
5. In the dialog, select "No, we do not collect data from this app" and click Save. Apple: "You don't need to answer any further questions."
6. Click Publish at the top right, and agree in the confirmation dialog.

The product page then shows "Data Not Collected". This is true for builds from `main` at merge ea22e3a or later: `BuildFlags.countVisitsOnDevices` is false, the reader keeps the counter's addresses blocked, and `App/Resources/PrivacyInfo.xcprivacy` declares no collected data. Apple's privacy details page says web traffic in the app counts as collection: "Data collected via web traffic must be declared, unless you are enabling the user to navigate the open web." With counting off, the app only fetches pages and pictures from the owner's site, and it sends no counts.

## 13. Accessibility Nutrition Labels

Apple's rule for every label: "users must be able to complete all of the common tasks of your app using that feature". Common tasks are "the primary functionality that you expect users to perform in your app, plus functionality that's fundamental to using an app in general: first launch experience, login, purchase, and settings." For this app that means: open Home, open and read an essay, use Contents, search, browse the gallery and the viewer, and use Settings. The answers are the same for iPhone and iPad.

| Label | Proposed for iPhone and iPad | Evidence and condition |
|---|---|---|
| VoiceOver | Yes, only after the owner's device check | Every icon-only button has a label (R23: Settings, Search, Back, Contents, Share, Close, More, "About this picture", "Picture N", Smaller, Larger), and the icons are hidden from VoiceOver. The UI tests find controls by these labels. CHECKLIST step 22 asks the owner to read an essay and use Search with VoiceOver on a device. Without that check, answer No. |
| Voice Control | Yes, only after the owner's device check | Voice Control uses the same labels, so "Tap Search" and "Tap Contents" have names to match. Same device check as VoiceOver. |
| Larger Text | **No** | Apple: "You can indicate that your app supports Larger Text if users can enlarge text to at least 200% or the maximum font size for the system." The reader's text stops at 135%: `AppModel.swift:708` takes `min(textStep * dynamicTypeScale, piece?.textCeiling ?? 1.35)`, `SiteWebView.swift:194` takes `min(textFactor, 1.35)`, and no page in `Starter/app.json` raises `textMax`. Reading an essay is the main task, so the app does not earn this label. Apple also says not to count on Zoom. |
| Dark Interface | **No** | The app is light only: `UIUserInterfaceStyle` is Light and the reader's CSS sets `color-scheme: light only` (R22). |
| Differentiate Without Color Alone | Yes, the owner confirms | Apple: the common tasks must not "rely on color as the only way to convey information". The selected tab shows a filled icon as well as red, and an open band carries the selected trait (S-18). |
| Sufficient Contrast | Yes, with one page to fix or accept | The native colours on white and on the #F2F2F2 tint: ink 18.9 and 16.9, inkSoft 11.4 and 10.2, grey 5.7 and 5.1, red 5.8 and 5.2, all above Apple's 4.5:1. The reader's CSS uses #666666 (5.7:1). One page, "Your Order Is on the Truck", has a text colour #7d7d7d at about 4.1:1. The owner either darkens it on the site or answers No. |
| Reduced Motion | Yes, the owner confirms on a device | Apple: "If your app doesn't contain any problematic motion triggers, you may indicate that it supports Reduced Motion." Home reads Reduce Motion and keeps the card illustrations still and the transitions plain (`App/Home/HomeView.swift`, lines 357 to 665). The reader passes the setting to the pages (`SiteWebView.swift:424`). |
| Captions | **No** | No page has video or audio, so there is nothing to caption. Apple gives the label to apps with media. |
| Audio Descriptions | **No** | Same reason. |

Steps in App Store Connect, draft for the owner: App Accessibility, Get Started, choose iPhone and iPad, Add Device Support, answer Yes for features, select only the labels he has confirmed, then Publish.

## 14. Notes for App Review

Apple (Platform version information): "The Notes field can contain up to 4000 bytes." The block is plain ASCII, with no Markdown. Tick "Sign-in required: No". The owner puts his contact details in App Store Connect's own contact fields, never in this repository.

Draft for the owner:
```text
Artificial Minds is the companion app to artificial-minds.org, a small independent site of illustrated essays about artificial intelligence and a gallery of pictures made by AI models. I write and publish everything in it myself. The app needs no account and has no purchases and no ads. It collects no data.

What the app adds to the website:
- Home, Latest, Gallery and Experiments are native screens built from the site's index, with native illustrations and motion.
- Search (magnifying glass, top right) searches every essay, chapter and picture on the device, also offline.
- Offline reading: every essay and experiment ships inside the app, so they open with no connection. Settings (gear, top left) > Keep for offline keeps the gallery's full-size pictures too, with the size shown first.
- A reader with its own bar: Contents, text size (the ... button), your place kept in each essay, footnotes in a sheet, and Share for the essay's link.
- A picture viewer: pinch to zoom, swipe through the collection, Share, Copy link and Save to Photos (add-only).
- A Today's picture widget in three sizes.
- Spotlight: essays, chapters and pictures can be found from the Home Screen search.

How to see each feature:
1. Home: tap any band to open it, then Read. The open card's illustration moves (Reduce Motion stops it).
2. Gallery: tap Today's picture or any picture to open the viewer. "..." gives Share, Copy link and Save to Photos.
3. Search: tap the magnifying glass and type "thermostat" or "toddler".
4. Offline: turn on Airplane Mode and open Home, an essay, Search and the gallery. To keep the gallery's full-size pictures, go to Settings > Keep for offline and tap Keep on the gallery row first.
5. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture. Open the app once first. Tapping the widget opens that picture.
6. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch".
7. Reader: open "Artificial Minds and the Law" from Home or Latest. Tap the list button for Contents. Scroll: the bars hide and come back. Links to other websites open in Safari.
8. Settings: Send a message opens the contact form on my site's About page in Safari. Privacy Policy opens my site's policy in the reader.

Essays are web pages from my own site, shown in the app's reader so they keep their maps, figures and footnotes. The pages ship inside the app. The reader loads only my site and blocks every other host. Links to other websites open in Safari.

The app runs on iPhone, iPad (including Split View and Stage Manager) and iPhone Duo, folded and unfolded. It is light mode only.

Privacy policy: Settings > Privacy Policy, and https://artificial-minds.org/privacy/privacy.html.
```
Count: 2770 of 4000 bytes (2770 characters, all ASCII).

What changed against `Submission/REVIEW-NOTES.md`:

- Counting is gone everywhere. The first paragraph says the app collects no data.
- Offline: every essay ships in the app; Keep covers the gallery's full-size pictures (audit section 5).
- Share: the reader shares the essay's link. The old line about sharing a selected passage is not true on `main`.
- Search: "toddler" replaces "law", because the UI tests check "thermostat" and "toddler".
- Universal links (old step 8) are left out, because the links file on the live site could not be confirmed today.
- Send a message is now step 8.

Evidence for each step, checked on `main` at 417334c:

| Step | True on main? | Evidence |
|---|---|---|
| Native Home, Latest, Gallery, Experiments | Yes | `App/Shell/RootView.swift` tabs; `JourneyTests.testHome`, `testTabsAndViewer`. |
| Search, also offline | Yes | `JourneyTests.testSearch` ("thermostat" gives 1 result, "toddler" 8); `OfflineTests.test2EverythingOpensWithNoConnection`. |
| Every essay ships; Keep for the gallery | Yes | SettingsView rows "All essays and experiments" (Kept, no button) and "The gallery's pictures" (Keep); `OfflineTests.test4FirstLaunchOfflineWithTheBundle`. |
| Reader bar: Contents, text size, place kept, footnotes, Share | Yes | `ReaderView.swift` (Contents; More holds Smaller and Larger; Share shares the essay, lines 274 to 280); LastPlace; `Contract/reader.js` note sheet; `JourneyTests.testReader`. |
| Viewer: zoom, swipe, Share, Copy link, Save to Photos | Yes | `PictureViewer.swift` (paged TabView, More menu); `ShellTests.testC11SaveToPhotos`. |
| 1. Band, Read, motion stops with Reduce Motion | Yes | `HomeView.swift` reduce-motion branches; `JourneyTests.testHome`. |
| 2. Gallery viewer and its "..." menu | Yes | `JourneyTests.testTabsAndViewer` uses gallery-today, More and Share. |
| 3. Search words | Yes | `JourneyTests.testSearch`. |
| 4. Offline in Airplane Mode | Yes | `OfflineTests` 1 to 5; `JourneyTests.testOfflineFirstLaunchUsesTheBundledIndex`. |
| 5. Widget | Yes | `Widget/TodaysPictureWidget.swift:22` three families; `WidgetAndSpotlightTests.testWidgetSizes`. The Add Widget steps are iOS's own. |
| 6. Spotlight "Aldous Finch" | Yes | `SpotlightIndexer.swift`; `WidgetAndSpotlightTests.testSpotlight`. |
| 7. Reader, Contents, bars hide, links to Safari | Yes | `JourneyTests.testReader`; `ReaderFixTests`; R17. |
| 8. Send a message in Safari | Yes, since merge ea22e3a | `SettingsView.swift`: the row opens the About form in Safari when `openMessageForm` is on, which it is on every device build (5abbca0). Test builds only trace it. Privacy Policy opens the policy in the reader. |
| Pages ship; other hosts blocked | Yes, since merge ea22e3a | Version 1 is in counter mode off, so the rule list adds no counter address and blocks every host but the site (`VisitCounter.swift`, `SiteWebView.swift`). |
| iPad Split View and Stage Manager; iPhone Duo | Yes, from the configuration | No `UIRequiresFullScreen`, iPad in all four orientations (R21); CI runs the UI tests on an iPad and the iPhone Duo (`JourneyTests` header). The owner checks the Duo folded and unfolded on his device. |
| Light mode only | Yes | R22. |

## Counts against limits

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

