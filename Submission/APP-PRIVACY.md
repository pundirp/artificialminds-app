# App Privacy answers for App Store Connect

For the owner to enter under App Store Connect > the app > App Privacy. Sections B and C were justified from the code at commit 668367a. Section A is the answer for version 1: counting is off (the owner's decision of 15 December 2026). Section D keeps the answers written on 15 December 2026 for the release that turns counting on; it is not the answer for version 1.

Apple's definitions used ([App privacy details](https://developer.apple.com/support/app-privacy-on-the-app-store)):
- "'Collect' refers to transmitting data off the device in a way that allows you and/or your third-party partners to access it for a period longer than what is necessary to service the transmitted request in real time."
- Data processed only on the device is not collected; data sent to a server and discarded after the request (such as an IP address) need not be disclosed.
- "Data collected via web traffic must be declared, unless you are enabling the user to navigate the open web."

**Checked again on 23 December 2026 against `main` 52eec054.** Section A stands: counting is off (`BuildFlags.swift:23`), both manifests list no collected data, and the app runs no third-party code. One unused script, the website's visit counter (`Contract/counter/count.js`), ships with it and is switched off. The policy at the address below is live, dated 15 December 2026, and has a section on the app. The share panel changes nothing here: it opens each service's own address after the reader's tap, adds no service's code and sends nothing before the tap.

## A. The answers for 1.0: the app counts no visits (owner's decision, 15 December 2026, 10:46 New York)

The owner's words: "Lets turn off the counting for version 1. Don't take the code out, just use a flag to turn it off. We can turn it on in later releases." The counter's code stays in the app, and every build of version 1 runs it in mode "off" (`BuildFlags.countVisitsOnDevices` is false in `AMCore/Sources/AMCore/Util/BuildFlags.swift`). So this section is again the answer of 668367a: **Data Not Collected**. Send a message still opens the About page in Safari on a device (section B covers the in-app form).

**Privacy Policy URL:** `https://artificial-minds.org/privacy/privacy.html` (live).

**Do you or your third-party partners collect data from this app?** **No, we do not collect data from this app.**

The label then reads "Data Not Collected". Why each part of the app qualifies:

| What the app does | Where in the code | Why it is not "collected" |
|---|---|---|
| Downloads `app.json`, `search-index.json`, pages and pictures from artificial-minds.org | `AMCore/Sources/AMCore/Sync/HTTP.swift` (ephemeral URLSession, no cookies); `App/Shell/AppModel.swift` | Plain requests for public files. No identifier, account or body is sent. The host (GitHub Pages) sees an IP address for the request; the owner cannot access it, and Apple says such data need not be disclosed. |
| Asks for the site's small icon, `favicon-brain.ico`, while the site does not answer: at once, again after 5 seconds, then with a growing pause of up to a minute | `App/Shell/AppModel.swift` | The same plain request for a public file. It tells the app that the site answers again. |
| Shows the site's pages in the reader | `App/Reader/SiteWebView.swift`; `AMCore/Sources/AMCore/Util/VisitCounter.swift` | The page's visit counter **does not run in the app**. The counter is in mode "off" in every build of version 1: the content rule list blocks every host but the site, the counter's script address and its count address among them, and the scheme handler refuses them (`App/Reader/SchemeHandler.swift`). The page script also sets the counter's own `no_onload`. The web data store is non-persistent. So no "web traffic" data leaves the app. The page script sets the counter's source to the app's label, which stays in the page because no count is sent. |
| Remembers the text size, what is kept, the last visit to Latest and the closed introduction; the last open tab, card, article, experiment or picture and the place in each list; the place in each article, with how far it was read, when it was last read and whether it was finished; which pictures were saved to Photos | `App/Shell/AppModel.swift`; `App/Latest/LatestView.swift`; `App/Home/HomeView.swift`; `App/Viewer/PictureViewer.swift`; `AMCore/Sources/AMCore/Store/Ledger.swift`; `AMCore/Sources/AMCore/Place/ReadingPlace.swift` | Stays on the device (UserDefaults and files in the App Group). Never sent. |
| Puts essays and pictures in Spotlight | `App/Spotlight/SpotlightIndexer.swift` | The site's own public content, indexed on the device. |
| Saves a picture to Photos | `App/Viewer/PictureViewer.swift` | Add-only permission; the app reads nothing from the library. |
| Widget | `Widget/` | Reads the app's stored pictures on the device; no network of its own. |
| Links to other sites, sharing, and Send a message | `App/Shell/AppModel.swift`; `App/Support/SharePanel.swift`; `App/Settings/SettingsView.swift` | Open in Safari or in the service's own app, after a tap. A visit there is the website's, under the website's policy. |
| Analytics, crash reporting, ads, sign-in, push | none that runs (the counter's code is off, see above) | No third-party SDK at all (`AMCore/Package.swift` has no dependencies). Apple's own crash reports, shared by users with developers, are Apple's and are not declared by the developer. |

**Tracking:** No. `NSPrivacyTracking` is false and `NSPrivacyTrackingDomains` is empty in both manifests (`App/Resources/PrivacyInfo.xcprivacy`, `Widget/PrivacyInfo.xcprivacy`). Both list no collected data. The app shows no App Tracking Transparency prompt, and needs none.

## B. If the owner turns the in-app Send a message on (`MessageView.sendingEnabled = true`)

The form sends the fields of the website's About form (`App/Settings/MessageView.swift:18-22`): email, optional phone with country code, the message, and whether it may be published. The website's service also records an approximate location (city, region, country), per the approved privacy policy. Apple's optional-disclosure exception does not fit: it needs, among other things, "the user's name or account name is prominently displayed" in the form, and the form has no name field. So the answers become:

**Do you collect data?** Yes.

| Data type (Apple's list) | Collected | Linked to the user | Used for tracking | Purpose |
|---|---|---|---|---|
| Contact Info > Email Address | Yes | Yes | No | App Functionality (to reply) |
| Contact Info > Phone Number | Yes (optional field) | Yes | No | App Functionality |
| User Content > Customer Support, or Other User Content | Yes | Yes | No | App Functionality; add "Other Purposes" only if messages are published (anonymously, with consent) |
| Location > Coarse Location | Yes, if the service derives city/region from the request | Yes | No | App Functionality |

Everything in section A stays true. If counting is on as well (section D), App Store Connect asks once per data type whether it is linked, so Coarse Location would then be one entry: linked, with the purposes App Functionality and Analytics. The privacy policy and these answers must change the same day the switch goes on (plan, risk 9). Guideline 5.1.2(i) also asks that the user is told "how and where the data will be used": the form's "What happens to your message" link does this once the policy is live.

## C. Privacy manifest check (for the engineer)

- App: `NSPrivacyAccessedAPICategoryUserDefaults` with `CA92.1` (the app's own defaults). Right for the code today.
- Widget: no required-reason API. Right.
- No file timestamp, disk space, system boot time or active keyboard API in the app, the widget or AMCore (searched; file sizes use `.fileSizeKey` only, `AMCore/Sources/AMCore/Store/FileStore.swift:71`).
- `NSPrivacyCollectedDataTypes` must stay in step with this form. For section A (version 1, counting off): empty, as `App/Resources/PrivacyInfo.xcprivacy` is again since 15 December 2026. AMCore's `BuildFlagsTests.testPrivacyManifestMatchesTheLine` fails if the manifest and `BuildFlags.countVisitsOnDevices` disagree. For section D (the release that turns counting on): `NSPrivacyCollectedDataTypeProductInteraction`, `NSPrivacyCollectedDataTypeCoarseLocation` and `NSPrivacyCollectedDataTypeOtherDiagnosticData`, each with `NSPrivacyCollectedDataTypeLinked` false, `NSPrivacyCollectedDataTypeTracking` false and the purpose `NSPrivacyCollectedDataTypePurposeAnalytics`. If the owner picks Other Data Types over Other Diagnostic Data, the key is `NSPrivacyCollectedDataTypeOtherDataTypes`. For section B add the contact and content types above with `NSPrivacyCollectedDataTypeLinked` true, `NSPrivacyCollectedDataTypeTracking` false and purpose `NSPrivacyCollectedDataTypePurposeAppFunctionality`, and if section D applies too, turn Coarse Location to linked with both purposes.
- Widget: it has no network and runs no page, so it collects nothing; its manifest stays empty.

## D. NOT FOR VERSION 1: the answers for the release that turns counting on

**Kept for later. Version 1 counts no visits, and its answer is section A.** This section is the answer written on 15 December 2026 for the owner's decision of 14 December 2026, 21:42 New York (the reader counts visits on real devices). It becomes the answer only when a release sets `BuildFlags.countVisitsOnDevices` to true. That release changes `App/Resources/PrivacyInfo.xcprivacy` in the same commit (section C), and the owner reads the judgement calls below again. Where the text says "now", read "once counting is on".

Rewritten on 15 December 2026 on branch `step2/visit-label`. Before the decision the reader blocked the site's visit counter and the answer was "Data Not Collected". Now the site's own counter runs in the reader on real devices and the label becomes **Data Not Linked to You**. Send a message still opens Safari (section B covers the in-app form).

**Privacy Policy URL:** `https://artificial-minds.org/privacy/privacy.html` (enter it only once it is live; AUDIT #1, and the app paragraph, AUDIT #2).

**Do you or your third-party partners collect data from this app?** **Yes.**

Why "yes": Apple says "Your app has web views. Data collected via web traffic must be declared, unless you are enabling the user to navigate the open web." The reader shows only the site's own pages, so its counts are declared. The counter's script is now part of the app (`Contract/counter/count.js`), so the counter is also a third-party partner in Apple's sense: "analytics tools, advertising networks, third-party SDKs, or other external vendors whose code you've added to your app."

### What one count holds

When a page is shown in the reader, the page's count.js sends one request to `https://artificialminds.goatcounter.com/count` (`AMCore/Sources/AMCore/Util/VisitCounter.swift`; read in `Contract/counter/count.js`, `get_data`). It holds:

| Field | What it is | From |
|---|---|---|
| `p` | the page's path on the site, such as `/about/about.html` | the page's canonical link, as in Safari |
| `t` | the page's title | the page |
| `r` | the source: the app's label, such as "Artificial Minds iPhone App 1.0" (device kind and app version) | `App/Support/AppVisitLabel.swift` |
| `s` | the screen's width in points | the system |
| `b` | 0 (count.js's own robot check) | count.js |
| `q` | the page address's query, empty in the app | the page |
| `rnd` | five random characters against caching | count.js |

The request itself also carries what every web request carries: the IP address and the browser's User-Agent (browser and system version). The counter works out the country (and the region, if the site's settings ask for it) from the IP address, and the browser and system from the User-Agent, and records the time. GoatCounter's own help pages say it never stores the IP address or the User-Agent: "The IP address and User-Agent are never stored to the database or disk" (goatcounter.com/help/sessions, as read on 15 December 2026), and it stores "computed" data only, "not the source it came from, such as the IP address or User-Agent header" (goatcounter.com/help/gdpr). To tell a new visit from a repeat, it keeps a random number for 8 hours, made from the site, the User-Agent and the IP address in memory; only the random number reaches its database. No cookie is set, the reader's data store is non-persistent (`App/Reader/SiteWebView.swift`, `dataStore`), and the app adds no identifier.

Simulator builds send nothing in any release (the counter is fully stopped; AUDIT #20).

### The answers, data type by data type

Apple's wording for each choice is quoted from [App privacy details](https://developer.apple.com/support/app-privacy-on-the-app-store), read on 15 December 2026.

| Apple's data type | Collected | Linked to the user | Tracking | Purpose | Why, in Apple's words |
|---|---|---|---|---|---|
| Usage Data > **Product Interaction** | Yes | No | No | Analytics | The page shown and when. Apple: "Such as app launches, taps, clicks, scrolling information, music listening data, video views, saved place in a game, video, or song, or other information about how the user interacts with the app." A page opened in the app's reader is information about how the user interacts with the app. |
| Location > **Coarse Location** | Yes | No | No | Analytics | The country (or region) the counter works out from the IP address. Apple: "Information that describes the location of a user or device with lower resolution than a latitude and longitude with three or more decimal places", and on IP addresses: "Declare the relevant data types based on how you use IP address, such as precise location, coarse location, device ID, or diagnostics." **For the owner to confirm** (judgement call: Apple's page has no sentence on a country derived from an IP address; declaring it is the careful reading). Check too whether "collect regions" is on in the site's GoatCounter settings; either way the type is Coarse Location. |
| Diagnostics > **Other Diagnostic Data** | Yes | No | No | Analytics | The browser and system version, the screen size, and the label's device kind and app version. Apple: "Any other data collected for the purposes of measuring technical diagnostics related to the app." **For the owner to confirm** (judgement call). The other fitting choice is Other Data > Other Data Types: "Any other data types not mentioned." The engineer proposes Other Diagnostic Data, because these are technical facts about the device and the app. |

Considered and not chosen:
- **Browsing History**: Apple: "Information about content the user has viewed that is not part of the app, such as websites." The counted pages are the app's own content (they ship inside the app), so they are not browsing history. **For the owner to confirm** (judgement call: the same pages are also a website).
- **Device ID**: Apple: "Such as the device's advertising identifier, or other device-level ID." The app sends no identifier. GoatCounter's random number lives 8 hours, is made fresh, and is not tied to the device. **For the owner to confirm.**
- **Precise Location**: no. Nothing finer than a country or region.
- **Crash Data, Performance Data**: no. Nothing about crashes, launch time or energy is sent.

**Linked to the user: No, for every type.** Apple: data is not linked when there are "privacy protections ... put in place before collection to de-identify or anonymize it, such as: Stripping data of any direct identifiers, such as user ID or name, before collection." A count holds no name, account, email or identifier, and the counter keeps neither the IP address nor the User-Agent. Apple also asks that "You must not attempt to link the data back to the user's identity" and "You must not tie the data to other datasets that enable it to be linked to a particular user's identity." **For the owner to confirm** that he does neither with the dashboard's data.

**Used for tracking: No.** Apple: "'Tracking' refers to linking data collected from your app about a particular end-user or device ... with Third-Party Data for targeted advertising or advertising measurement purposes, or sharing data collected from your app about a particular end-user or device with a data broker." The counts are used for neither. `NSPrivacyTracking` stays false and `NSPrivacyTrackingDomains` empty: the counter's domain is not a tracking domain.

**Purpose: Analytics.** Apple: "Using data to evaluate user behavior, including to understand the effectiveness of existing product features, plan new features, or measure audience size or characteristics." The owner reads the counts to see how many people read through the app, on which devices.

**Optional disclosure does not apply.** One of Apple's criteria is "The data is provided by the user in your app's interface ... and the user affirmatively chooses to provide the data for collection each time." A count is sent without the user's choice.

The label on the App Store then reads: **Data Not Linked to You**: Location, Usage Data, Diagnostics. (No "Data Used to Track You", no "Data Linked to You".)

### Everything else the app does (unchanged)

| What the app does | Where in the code | Why it is not "collected" |
|---|---|---|
| Downloads `app.json`, `search-index.json`, pages and pictures from artificial-minds.org | `AMCore/Sources/AMCore/Sync/HTTP.swift` (ephemeral URLSession, no cookies); `App/Shell/AppModel.swift` | Plain requests for public files. No identifier, account or body is sent. The host (GitHub Pages) sees an IP address for the request; the owner cannot access it, and Apple says such data need not be disclosed. |
| Asks for the site's small icon, `favicon-brain.ico`, while the site does not answer: at once, again after 5 seconds, then with a growing pause of up to a minute | `App/Shell/AppModel.swift` | The same plain request for a public file. It tells the app that the site answers again. |
| Shows the site's pages in the reader | `App/Reader/SiteWebView.swift` | Every outside host is blocked by a content rule list and refused by the scheme handler (`App/Reader/SchemeHandler.swift`), except the counter's two addresses above. The web data store is non-persistent. |
| Remembers the text size, what is kept, the last visit to Latest and the closed introduction; the last open tab, card, article, experiment or picture and the place in each list; the place in each article, with how far it was read, when it was last read and whether it was finished; which pictures were saved to Photos | `App/Shell/AppModel.swift`; `App/Latest/LatestView.swift`; `App/Home/HomeView.swift`; `App/Viewer/PictureViewer.swift`; `AMCore/Sources/AMCore/Store/Ledger.swift`; `AMCore/Sources/AMCore/Place/ReadingPlace.swift` | Stays on the device (UserDefaults and files in the App Group). Never sent. |
| Puts essays and pictures in Spotlight | `App/Spotlight/SpotlightIndexer.swift` | The site's own public content, indexed on the device. |
| Saves a picture to Photos | `App/Viewer/PictureViewer.swift` | Add-only permission; the app reads nothing from the library. |
| Widget | `Widget/` | Reads the app's stored pictures on the device; no network of its own. Its manifest declares nothing. |
| Links to other sites, and Send a message | `App/Shell/AppModel.swift`; `App/Support/Provisional.swift` | Open in Safari, outside the app. A visit there is the website's, under the website's policy. |
| Crash reporting, ads, sign-in, push | none in the code | No third-party SDK (`AMCore/Package.swift` has no dependencies). Apple's own crash reports, shared by users with developers, are Apple's and are not declared by the developer. |
