# Submitting version 1.0 in App Store Connect: the owner's steps

Every step below is a draft for the owner. The approved copy (name, subtitle, promotional text, description) is in LISTING.md and goes in exactly as written there. The steps follow CHECKLIST.md steps 23 to 33, in the order App Store Connect shows its pages. Each step names the field, where its draft is in this kit, and what only the owner can decide.

Before step 1:

- `fix/v1-counting-off` is on `main`, and `AMCore/Sources/AMCore/Util/BuildFlags.swift` there sets `countVisitsOnDevices` to `false`.
- TestFlight build 8, or the build that replaces it, comes from that commit or later, and it passed the owner's own checks in CHECKLIST.md section 4.
- The screenshots in `Submission/screenshots/` were taken on that commit or later (this round: `main` a7b615f). KIT-REPORT.md names the commit. To retake them, see KIT-REPORT.md, "How to retake".

| # | Page and field | Draft in this kit | The owner decides |
|---|---|---|---|
| 1 | Apps > Artificial Minds. The record lists iOS and macOS. Work only on the iOS version. (CHECKLIST 23) | None | Nothing. macOS stays empty until 1.1. |
| 2 | Business > Agreements: no agreement waits for acceptance. (CHECKLIST 24) | None | Accepting any pending agreement is his. |
| 3 | App Information > Name | LISTING.md section 1 (approved) | Whether the name is free in App Store Connect. |
| 4 | App Information > Subtitle | LISTING.md section 2 (approved) | Nothing: "An illustrated guide to AI". |
| 5 | App Information > Category, primary and secondary | LISTING.md section 9 | Primary Education, secondary Books, as proposed. |
| 6 | App Information > Content Rights | LISTING.md section 11 | Whether he holds the rights to the book covers and the redrawn figure. |
| 7 | App Information > Age Rating > Edit, then each question, then Save (CHECKLIST 25) | LISTING.md section 10 | The content answers. The drafts give 13+; CHECKLIST 25 expected 9+. He checks the rating App Store Connect shows before he saves. |
| 8 | App Privacy > Privacy Policy > Edit: https://artificial-minds.org/privacy/privacy.html (CHECKLIST 26) | LISTING.md sections 7 and 12 | Nothing: the policy has its app section since 15 December. |
| 9 | App Privacy > Data Types > Get Started: "No, we do not collect data from this app", Save, then Publish | LISTING.md section 12 | Nothing, once counting is off on `main`. |
| 10 | App Accessibility > Get Started: iPhone and iPad, then the labels, then Publish (CHECKLIST 27) | LISTING.md section 13 | Which labels passed his device check (CHECKLIST 22). Larger Text, Dark Interface, Captions and Audio Descriptions are No. |
| 11 | Pricing and Availability: Free, and the countries (CHECKLIST 28) | None | The countries, and any question that page asks. The app stays free: no ads, no subscriptions, no account. |
| 11a | Pricing and Availability > iPhone and iPad Apps on Apple Silicon Mac: turn availability off for now | None | Nothing, as approved: the Mac gets its own version in 1.1 under the same record. |
| 12 | iOS App 1.0 > Previews and Screenshots: iPhone with Dynamic Island (medium display). No app preview video in this release. | `Submission/screenshots/app-store/iphone-6.3/`, files 01 to 08 in order, once he has approved the contact sheet. The fallback: `Submission/screenshots/plain/iphone-dynamic-island-medium/` | The contact sheet first (`Submission/screenshots/contact-sheet.html`), including which treatment of screenshots 1 to 3. |
| 13 | Same page: iPad 13". No app preview video. | `Submission/screenshots/app-store/ipad-13/`, files 01 to 08. The fallback: `Submission/screenshots/plain/ipad-13-inch/` | The same. |
| 14 | Same page: iPhone Duo outer display, if the slot shows | None in this round | Apple requires the Duo set only from April 2027, so it can wait. |
| 15 | Promotional Text | LISTING.md section 3 (approved) | Nothing. |
| 16 | Description | LISTING.md section 4 (approved) | Only the proposals in COPY-FACTCHECK.md, if any. |
| 17 | Keywords | LISTING.md section 5 | The list. |
| 18 | Support URL: https://artificial-minds.org/app/app-support.html | LISTING.md section 7 | Whether the About form is enough contact information. |
| 19 | Marketing URL | LISTING.md section 7 | Nothing, or leave it empty. |
| 20 | Version (1.0) and Copyright | LISTING.md section 8 | His name in the blank. |
| 21 | Build: + and choose the build (CHECKLIST 30) | KIT-REPORT.md, the `main` commit | Which build. It must contain `fix/v1-counting-off`. |
| 22 | App Review Information: Sign-in required No; contact first name, last name, phone, email (CHECKLIST 31) | None for the contact fields | His contact details, typed only in App Store Connect. |
| 23 | App Review Information > Notes | REVIEW-NOTES.md (draft for the owner) | The wording. He walks each step on the submitted build first. |
| 24 | Version Release: "Manually release this version" after approval (CHECKLIST 31) | None | Nothing, as approved. |
| 25 | TestFlight > the build > What to Test (any time before testers get it) | LISTING.md section 6 (draft for the owner) | The wording. |
| 26 | Freeze content: new essays stay `held` in `app.json` until approval (CHECKLIST 32) | None | Nothing, as planned. |
| 27 | Only after he has reviewed the whole package: Add for Review, then Submit for Review. Check the status reads "Waiting for Review". (CHECKLIST 33) | None | The moment to submit. |
