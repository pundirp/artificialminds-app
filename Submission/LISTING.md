# App Store listing, version 1.0 (iPhone and iPad)

Brought over from branch `submission/kit` on 23 December 2026 and checked against `main` 52eec054. The name, subtitle, promotional text and description are the owner's approved copy, set character for character. Nobody edits them here. The claims were checked one by one in `Submission/COPY-FACTCHECK.md` on that branch. The rest of this file is a draft for the owner.

The owner changed the description on 28 December 2026: it is a literary publication, the numbers of experiments, pictures and artificial minds are out because they will change, and "Why an app" is new.

## 1. Name (approved)

Apple: "The name must be at least two characters and no more than 30 characters."

```text
Artificial Minds
```
Count: 16 of 30 characters. It matches `CFBundleDisplayName` in project.yml.

## 2. Subtitle (approved)

Apple: "A summary of your app that appears under your app's name on your App Store product page. This can't be longer than 30 characters."

```text
An illustrated guide to AI
```
Count: 26 of 30 characters.

## 3. Promotional text (approved)

Apple: "This property can't be longer than 170 characters." It can change later without a new review.

```text
A machine can write a poem about rain without ever getting wet. Get to know the new minds among us through interactive essays, experiments, stories and original art.
```
Count: 165 of 170 characters.

## 4. Description (approved)

Apple: "Limited to 4000 characters. The description should be in plain text, with line breaks as needed. HTML format isn't supported."

```text
How does a machine learn to write a poem? Could it ever understand what it has written? And how would we know if it did?

Artificial Minds is an interactive literary publication about humans and artificial minds living side by side. It is for anyone curious about the extraordinary minds we have built and still don't entirely understand. It has illustrated essays, stories, experiments and an original collection of art.

ESSAYS AND STORIES

Solve a murder mystery and discover how chatbots work. Find out why a toddler needs so few words to learn a language and a chatbot needs trillions. Follow a late order of flour to a bakery to understand how an artificial mind can tell a perfectly convincing lie.

Along the way, wander into philosophy, neuroscience, literature and the law. Much of what is interesting about artificial intelligence lies outside the computer science department.

EXPERIMENTS AND INTERACTIVE FEATURES

Can you tell which of two passages was written by an AI? How good are the machines at telling them apart? And before deciding whether an artificial mind might be conscious, try a few experiments on your own consciousness.

Throughout the essays, you are invited to make predictions, test your intuitions and discover things for yourself.

STILL POINT GALLERY

Can an artificial mind make art that quiets a human mind?

Artificial minds were given a deceptively simple question. What would make someone stop and look?

Still Point brings together original works of art, selected from the many hundreds created in pursuit of an answer. The collection is an exploration of stillness, of the fleeting moment between seeing something and giving it a name.

There is no particular order in which to visit the gallery, and no hurry to leave.

WHY AN APP

Every essay and experiment opens without a connection. The app keeps your place, so you can stop in the middle of an essay and pick it up later. Zoom into a picture with two fingers, swipe to the next one, and save the ones you love to Photos. A widget brings a new picture to your Home Screen each day.

A NOTE ON HOW WE WORK

We like our essays playful and our facts painstakingly checked.

In the course of writing them, we have installed and run AI models, fine-tuned them, conducted experiments and examined their actual responses. We follow claims back to their original sources, check every quotation three times and credit the people whose work we draw upon. Where experts disagree, we explore why. Where an answer remains elusive, we say so.

Most illustrations, from the smallest drawing in the margins to the works in Still Point Gallery, were created expressly for Artificial Minds.

YOUR PRIVACY

Read everything without creating an account. There are no advertisements, subscriptions or tracking across other apps and websites.

We are curious about artificial minds. Your own is your business.
```
Count: 2881 of 4000 characters, line breaks included (2881 bytes; every character is ASCII). The headings in capitals are plain text, as Apple asks.

## 5. Keywords

Apple: "One or more keywords (each greater than two characters) describing your app. You can provide up to 100 bytes of content. Your app is searchable by app name and company name, so you shouldn't duplicate these values in the keyword list. Names of other apps or companies aren't allowed."

Proposal for the owner:
```text
chatbot,LLM,machine learning,consciousness,sentience,transformer,philosophy,essays,art,gallery,law
```
Count: 98 of 100 bytes, 11 keywords, each longer than two characters, commas with no spaces.

- No word from the name ("Artificial", "Minds") or the subtitle ("illustrated", "guide", "AI"). Apple already searches the name, and the subtitle shows beside it.
- No other company's or product's name. The essays name ChatGPT, Claude, Gemini, GPT-2, Llama and Qwen, and the gallery credits Nano Banana; none of these goes in the field.
- What each word reaches: "chatbot", "LLM", "transformer" and "machine learning" (the Finch mystery, attention, the toddler essay, the local-model and LoRA essays); "consciousness" and "sentience" (the essay and its five experiments); "philosophy" and "law" (the consciousness and law essays); "essays", "art" and "gallery" (the publication and Still Point).
- A possible swap: "neural network" (14 bytes) in place of "sentience" and "law" would need 1 more byte than is free, so it is left out.

## 6. TestFlight: What to Test

Optional, and only for testers. The review does not read it. Use steps 1 to 11 of `REVIEW-NOTES.md`.

## 7. Support URL, marketing URL and privacy policy URL

| Field | Address | Apple's rule | The page (read from the public site repository on 16 December) |
|---|---|---|---|
| Support URL | https://artificial-minds.org/app/app-support.html | "This URL must lead to actual contact information (legal address, email address, telephone number), as may be required by local law, so that users can reach you regarding app issues, general feedback, and feature enhancement requests." | Live (200 on 23 December), and up to date: see below. |
| Marketing URL | https://artificial-minds.org/ (draft for the owner; optional) | "The website where users get more information about the app." | The site's home page. |
| Privacy Policy URL | https://artificial-minds.org/privacy/privacy.html | Required for iOS apps. | Last updated 15 December 2026. It has the section "The app for iPhone and iPad": the app collects no data, needs no account, shows no ads, has no purchases or subscriptions, and does not count visits. It names no counter service. |

The support page was read again on 23 December against `main` 52eec054. Its steps for Settings, text size, Save to Photos, the widget and freeing up space are true of the app. If the "..." menu changes again before the build is submitted, its Settings step needs one more look.

The page is on the website, so the website's own process changes it, in the owner's words. Contact is by the About form. Guideline 1.5 asks for "an easy way to contact you", and the form is one. Whether local law asks for more is the owner's question.

## 8. Copyright

Apple (Platform version information): "The name of the person or entity that owns the exclusive rights to the app, preceded by the year the rights were obtained (for example, 2014 Example, Inc.). The copyright symbol is added automatically."

Draft for the owner (the owner fills in the blank):
```text
2026 ______
```

## 9. Category

Proposed in the approved direction: primary **Education**, secondary **Books**. I agree with both. The reasoning, against Apple's descriptions on "Categories and Discoverability" (read 16 December 2026):

- Education: "Apps that provide an interactive learning experience on a specific skill or subject." The app's subject is artificial intelligence, and the subtitle calls it a guide. The essays explain how chatbots and transformers work, with real runs of GPT-2 and LoRA adapters, and the five experiments and the passage quiz are interactive. That is the app's purpose, which Apple names first for the primary category: "Your primary category should be the one that best describes the main function or subject matter of your app."
- Books: "Apps that provide extensive interactivity for content that is traditionally offered in printed form ... stories, comics, eReaders, coffee table books, graphic novels." The illustrated essays, the Finch story and Still Point fit this well as a second home, close to a coffee table book.
- Why Books should not be primary: Apple's Books text adds "If you're planning a more traditional reading experience, you may want to look at publishing an iBook instead", and guideline 4.2 says "Apps that are simply a book or game guide should be submitted to the Apple Books Store." Education as the primary puts the interactive learning first, which suits the reviewer notes' case under 4.2.
- For the record: `LSApplicationCategoryType` in project.yml is `public.app-category.books`. For iOS it does not have to match. Apple's App information page says that for macOS apps "The primary category you set in App Store Connect should match the category you set in Xcode". This app has no macOS version.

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

The form changed this autumn. Social Media is required since September 2026. Shared Location and Dating and Relationships were added on 19 November 2026 ([release notes](https://developer.apple.com/help/app-store-connect/release-notes/)). The table has all three.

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

The product page then shows "Data Not Collected". The privacy policy (updated 15 December 2026) now has a section on the app that says the same. This is true for builds from `main` at merge ea22e3a or later: `BuildFlags.countVisitsOnDevices` is false, the reader keeps the counter's addresses blocked, and `App/Resources/PrivacyInfo.xcprivacy` declares no collected data. Apple's privacy details page says web traffic in the app counts as collection: "Data collected via web traffic must be declared, unless you are enabling the user to navigate the open web." With counting off, the app only fetches pages and pictures from the owner's site, and it sends no counts.

## 13. Accessibility Nutrition Labels

Optional. Publish none for 1.0 unless the owner has done the common tasks (open an essay, use Contents, search, open a picture, change a setting) with the feature on, on a device. Never claim Larger Text (essays stop at 135 percent, and Apple asks for 200) or Dark Interface (the app is light only).

## 14. Notes for App Review

In `REVIEW-NOTES.md`.

## Counts against Apple's limits

| Field | Status | Count | Limit | Result |
|---|---|---|---|---|
| Name | approved | 16 characters | 30 characters | within |
| Subtitle | approved | 26 characters | 30 characters | within |
| Promotional text | approved | 165 characters | 170 characters | within |
| Description | approved | 2588 characters | 4000 characters | within |
| Keywords | proposal | 98 bytes | 100 bytes | within |
| Review notes | draft for the owner | see REVIEW-NOTES.md | 4000 bytes | within |

## 15. Availability

- **Countries.** For China mainland, Apple asks for an internet publishing permit for "apps with books and magazine content" and an ICP filing number for some apps ([App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)). Without those papers, leave China mainland out. The secondary category Books makes the question more likely.
- **Macs with Apple silicon.** The iPad version is offered there by default. Leave "Make this app available" ticked in Pricing and Availability. The app no longer blocks it, since build 17. Nobody has tried the app on a Mac yet, so leave "Verify Compatibility" alone until someone has ([Apple](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-of-iphone-and-ipad-apps-on-macs-with-apple-silicon/)). If that section is missing, look for a macOS platform on the app record.
- **Apple Vision Pro.** The project turns this off in the build (`SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD: NO`), and nobody has tested it. Untick "Make this app available on Apple Vision Pro" as well, because the store offers iPad apps there by default.
