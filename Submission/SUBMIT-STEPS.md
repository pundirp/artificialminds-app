# Submitting version 1.0 in App Store Connect: the owner's steps

Every step below is a draft for the owner. The steps follow CHECKLIST.md steps 23 to 33, in the order App Store Connect shows its pages. Each step names the field, where its draft is in this kit, and what only the owner can decide.

Before step 1:

- `fix/v1-counting-off` is on `main`, and `AMCore/Sources/AMCore/Util/BuildFlags.swift` there sets `countVisitsOnDevices` to `false`.
- TestFlight build 8, or the build that replaces it, comes from that commit or later, and it passed the owner's own checks in CHECKLIST.md section 4.
- The screenshots in `Submission/screenshots/` were taken on that commit or later. KIT-REPORT.md names the commit. To retake them, see KIT-REPORT.md, "How to retake".

| # | Page and field | Draft in this kit | The owner decides |
|---|---|---|---|
| 1 | Apps > Artificial Minds. The record lists iOS and macOS. Work only on the iOS version. (CHECKLIST 23) | None | Nothing. macOS stays empty until 1.1. |
| 2 | Business > Agreements: no agreement waits for acceptance. (CHECKLIST 24) | None | Accepting any pending agreement is his. |
| 3 | App Information > Name | LISTING-DRAFT.md section 1 | Whether the name is free, or which fallback to use. |
| 4 | App Information > Subtitle | LISTING-DRAFT.md section 2 | One of the three options, or his own words. |
| 5 | App Information > Category, primary and secondary | LISTING-DRAFT.md section 9 | Books and Education are proposed. The secondary is his choice. |
| 6 | App Information > Content Rights | LISTING-DRAFT.md section 11 | Whether he holds the rights to the book covers and the redrawn figure. |
| 7 | App Information > Age Rating > Edit, then each question, then Save (CHECKLIST 25) | LISTING-DRAFT.md section 10 | The content answers. The drafts give 13+; CHECKLIST 25 expected 9+. He checks the rating App Store Connect shows before he saves. |
| 8 | App Privacy > Privacy Policy > Edit: the policy URL (CHECKLIST 26) | LISTING-DRAFT.md sections 7 and 12 | Whether to add the app paragraph to the policy page first. |
| 9 | App Privacy > Data Types > Get Started: "No, we do not collect data from this app", Save, then Publish | LISTING-DRAFT.md section 12 | Nothing, once counting is off on `main`. |
| 10 | App Accessibility > Get Started: iPhone and iPad, then the labels, then Publish (CHECKLIST 27) | LISTING-DRAFT.md section 13 | Which labels passed his device check (CHECKLIST 22). Larger Text, Dark Interface, Captions and Audio Descriptions are No. |
| 11 | Pricing and Availability: Free, and the countries (CHECKLIST 28) | None | The countries, and any question that page asks. |
| 12 | iOS App 1.0 > Previews and Screenshots: iPhone with Dynamic Island (medium display) | `Submission/screenshots/iphone-dynamic-island-medium/`, files 01 to 08 in order | Which of the eight to keep (up to 10 are allowed). |
| 13 | Same page: iPad 13" | `Submission/screenshots/ipad-13-inch/`, files 01 to 08 | The same. |
| 14 | Same page: iPhone Duo outer display, if the slot shows | `Submission/screenshots/iphone-duo-outer/`, if KIT-REPORT.md lists it | Apple requires the Duo set only from April 2027, so it can wait. |
| 15 | Promotional Text | LISTING-DRAFT.md section 3 | The wording. |
| 16 | Description | LISTING-DRAFT.md section 4 | The wording. |
| 17 | Keywords | LISTING-DRAFT.md section 5 | The list. |
| 18 | Support URL | LISTING-DRAFT.md section 7 | Whether the About page's form is enough contact information. |
| 19 | Marketing URL | LISTING-DRAFT.md section 7 | Nothing, or leave it empty. |
| 20 | Version (1.0) and Copyright | LISTING-DRAFT.md section 8 | His name in the blank. |
| 21 | Build: + and choose the build (CHECKLIST 30) | KIT-REPORT.md, the `main` commit | Which build. It must contain `fix/v1-counting-off`. |
| 22 | App Review Information: Sign-in required No; contact first name, last name, phone, email (CHECKLIST 31) | None for the contact fields | His contact details, typed only in App Store Connect. |
| 23 | App Review Information > Notes | LISTING-DRAFT.md section 14 | The wording. He walks each step on the submitted build first. |
| 24 | Version Release: "Manually release this version" (CHECKLIST 31) | None | Nothing, as planned. |
| 25 | TestFlight > the build > What to Test (any time before testers get it) | LISTING-DRAFT.md section 6 | The wording. |
| 26 | Freeze content: new essays stay `held` in `app.json` until approval (CHECKLIST 32) | None | Nothing, as planned. |
| 27 | Add for Review, then Submit for Review. Check the status reads "Waiting for Review". (CHECKLIST 33) | None | The moment to submit. |
