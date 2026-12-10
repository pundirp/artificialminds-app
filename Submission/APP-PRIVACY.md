# App Privacy answers for App Store Connect

For the owner to enter under App Store Connect > the app > App Privacy. Each answer is justified from the code at commit 668367a.

Apple's definitions used ([App privacy details](https://developer.apple.com/support/app-privacy-on-the-app-store)):
- "'Collect' refers to transmitting data off the device in a way that allows you and/or your third-party partners to access it for a period longer than what is necessary to service the transmitted request in real time."
- Data processed only on the device is not collected; data sent to a server and discarded after the request (such as an IP address) need not be disclosed.
- "Data collected via web traffic must be declared, unless you are enabling the user to navigate the open web."

## A. The answers for 1.0 as planned (Send a message opens Safari, or is removed)

**Privacy Policy URL:** `https://artificial-minds.org/privacy/privacy.html` (enter it only once it is live; it gives 404 today, AUDIT #1, and needs an app paragraph, AUDIT #2).

**Do you or your third-party partners collect data from this app?** **No, we do not collect data from this app.**

The label then reads "Data Not Collected". Why each part of the app qualifies:

| What the app does | Where in the code | Why it is not "collected" |
|---|---|---|
| Downloads `app.json`, `search-index.json`, pages and pictures from artificial-minds.org | `AMCore/Sources/AMCore/Sync/HTTP.swift:46-59` (ephemeral URLSession, no cookies); `App/Shell/AppModel.swift:143-148` | Plain requests for public files. No identifier, account or body is sent. The host (GitHub Pages) sees an IP address for the request; the owner cannot access it, and Apple says such data need not be disclosed. |
| Shows the site's pages in the reader | `App/Reader/SiteWebView.swift:45-99` | The page's GoatCounter visit counter **does not run in the app**: other hosts are blocked by a content rule list (`:155-163`) and refused by the scheme handler (`App/Reader/SchemeHandler.swift:26-28`). The web data store is non-persistent (`SiteWebView.swift:47`). So no "web traffic" data leaves the app. |
| Remembers text size, reading places, what is kept, the last visit to Latest, the closed introduction | `App/Shell/AppModel.swift:49`, `195`; `App/Latest/LatestView.swift:7`; `App/Home/HomeView.swift:369`; `AMCore/Sources/AMCore/Store/Ledger.swift` | Stays on the device (UserDefaults and files in the App Group). Never sent. |
| Puts essays and pictures in Spotlight | `App/Spotlight/SpotlightIndexer.swift` | The site's own public content, indexed on the device. |
| Saves a picture to Photos | `App/Viewer/PictureViewer.swift:117-119` | Add-only permission; the app reads nothing from the library. |
| Widget | `Widget/` | Reads the app's stored pictures on the device; no network of its own. |
| Links to other sites | `App/Shell/AppModel.swift:219` | Open in Safari, outside the app. |
| Analytics, crash reporting, ads, sign-in, push | none in the code | No third-party SDK at all (`AMCore/Package.swift` has no dependencies). Apple's own crash reports, shared by users with developers, are Apple's and are not declared by the developer. |

**Tracking:** No. `NSPrivacyTracking` is false and `NSPrivacyTrackingDomains` is empty in both manifests (`App/Resources/PrivacyInfo.xcprivacy`, `Widget/PrivacyInfo.xcprivacy`). The app shows no App Tracking Transparency prompt, and needs none.

## B. If the owner turns the in-app Send a message on (`MessageView.sendingEnabled = true`)

The form sends the fields of the website's About form (`App/Settings/MessageView.swift:18-22`): email, optional phone with country code, the message, and whether it may be published. The website's service also records an approximate location (city, region, country), per the approved privacy policy. Apple's optional-disclosure exception does not fit: it needs, among other things, "the user's name or account name is prominently displayed" in the form, and the form has no name field. So the answers become:

**Do you collect data?** Yes.

| Data type (Apple's list) | Collected | Linked to the user | Used for tracking | Purpose |
|---|---|---|---|---|
| Contact Info > Email Address | Yes | Yes | No | App Functionality (to reply) |
| Contact Info > Phone Number | Yes (optional field) | Yes | No | App Functionality |
| User Content > Customer Support, or Other User Content | Yes | Yes | No | App Functionality; add "Other Purposes" only if messages are published (anonymously, with consent) |
| Location > Coarse Location | Yes, if the service derives city/region from the request | Yes | No | App Functionality |

Everything in section A stays true. The privacy policy and these answers must change the same day the switch goes on (plan, risk 9). Guideline 5.1.2(i) also asks that the user is told "how and where the data will be used": the form's "What happens to your message" link does this once the policy is live.

## C. Privacy manifest check (for the engineer)

- App: `NSPrivacyAccessedAPICategoryUserDefaults` with `CA92.1` (the app's own defaults). Right for the code today.
- Widget: no required-reason API. Right.
- No file timestamp, disk space, system boot time or active keyboard API in the app, the widget or AMCore (searched; file sizes use `.fileSizeKey` only, `AMCore/Sources/AMCore/Store/FileStore.swift:71`).
- `NSPrivacyCollectedDataTypes` must stay in step with this form: empty for section A; for section B add the four types above with `NSPrivacyCollectedDataTypeLinked` true, `NSPrivacyCollectedDataTypeTracking` false and purpose `NSPrivacyCollectedDataTypePurposeAppFunctionality`.
