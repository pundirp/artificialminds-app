# From today to "Submitted for review"

In order. **O** = owner (Pundir), **E** = engineer. "AUDIT #n" points to `Submission/AUDIT.md`. A step is done only when its check is true.

## 1. Website (before any build meant for review)

1. **O** Publish the privacy policy at `/privacy/privacy.html`, with a short paragraph about the app added (AUDIT #1, #2). Check: the address gives 200 in Safari.
2. **O** Publish batch 2: `app.json` (built last, so every hash matches), `search-index.json` at the site root, and the gallery's small picture sizes (AUDIT #5, #18). Check: both JSON files give 200; a `-600w` picture opens.
3. **O** Publish `/.well-known/apple-app-site-association` from `Website/apple-app-site-association`, served as JSON with no redirect (AUDIT #16). Or decide to leave universal links out of 1.0 and its review notes.
4. **O** Decide Send a message: Safari or in-app (AUDIT #4; APP-PRIVACY.md, section B). Approve the draft words (NOTES decision 15) and the Photos permission line.

## 2. Code (the engineer, one commit each, CI green after each batch)

5. **E** Remove the "New essays" switch (AUDIT #3).
6. **E** Send a message as the owner decided in step 4 (AUDIT #4). Hide the About page's form in the reader (AUDIT #7).
7. **E** Run `tools/bundle.py` against the live site and extend it to bundle Home's pictures, the widget's pictures and the newest essay; commit `Starter/`; add the offline-first-launch-with-bundle UI test (AUDIT #6, #26).
8. **E** Dynamic Type for every text, `Theme.sans` fixed, 44-point hit areas, the reader's "..." label, the iPad column trait, the viewer's "i" colour (AUDIT #9 to #11, #13).
9. **E** Card motions stop after a few cycles, off screen and in the background (AUDIT #12).
10. **E** Test switches behind `#if DEBUG`; regenerate and commit Info.plist; delete the two stray logs; Spotlight thumbnails or none (AUDIT #17, #22, #23, #25).
11. **E** Add a CI job on the 13-inch iPad simulator for screenshots (SCREENSHOTS.md). One green CI run on `main` with all of the above.

## 3. TestFlight

12. **O** In GitHub, create an Environment named `testflight` (repository Settings > Environments) with yourself as required reviewer. This matters because the repository is public (AUDIT #25).
13. **O** Make the App Store Connect API key ([Apple's steps](https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api)): App Store Connect > Users and Access > Integrations > App Store Connect API > Team Keys > Generate API Key. Name it "GitHub TestFlight"; role Admin (NOTES, sitting 4: cloud-managed signing needs it). Click Generate. Download the .p8 at once: "The private key is available for download a single time." Note the Key ID beside the key and the Issuer ID above the list.
14. **O** In GitHub, in the `testflight` Environment's secrets (or repository secrets if no Environment): `ASC_KEY_ID` = the Key ID; `ASC_ISSUER_ID` = the Issuer ID; `ASC_KEY_P8` = the whole text of the .p8 file, BEGIN line to END line. Then delete the .p8 from the computer. Never paste it anywhere else; Apple: "Don't share your keys, store keys in a code repository".
15. **E** If step 12 was done, add `environment: testflight` to the job in `.github/workflows/testflight.yml`; stop uploading the archive logs on success (AUDIT #25).
16. **O** Run it: GitHub > Actions > TestFlight > Run workflow (and approve the Environment). Check: the build appears in App Store Connect > TestFlight after processing. If asked about encryption, answer that the app uses only exempt encryption (Info.plist already says NO, AUDIT #21).
17. **O** Add yourself as an internal tester; install from TestFlight on an iPhone and, if possible, an iPad.

## 4. Checks on real devices (the build that will be submitted)

18. **O** Fresh install, online: every step of REVIEW-NOTES.md works, word for word.
19. **O** Delete the app, turn on Airplane Mode, install again from TestFlight (download it first, then go offline), open it: Home shows pictures and one essay opens (AUDIT #6).
20. **O** Widget at three sizes shows today's picture; a tap opens the viewer (App Group working, AUDIT #15). Spotlight finds "Aldous Finch" (AUDIT #17).
21. **O** On the Mac (Device Hub): the Duo folded and unfolded, each tab, the reader, a fold with an essay open. On an iPad: Split View at one-third and half, a small Stage Manager window (AUDIT #14). Report what breaks; **E** fixes; back to step 16.
22. **O** VoiceOver on: open an essay from Home, use Contents, open a picture and save it, search. Reduce Motion on: Home cards stand still. Note which tasks pass; they decide the accessibility labels (step 27).

## 5. App Store Connect, the version page (the app record exists: bundle ID `org.artificial-minds.app`, SKU AM-001)

23. **O** The record lists iOS and macOS. Fill in and submit only the iOS version; leave macOS empty until 1.1.
24. **O** Agreements: in Business > Agreements, check that no agreement is pending acceptance (the free apps terms must be active).
25. **O** App Information: name, subtitle, category (the build says Books; Primary category is chosen here), content rights (whether the app shows third-party content: the owner's call for AI-made pictures). Age rating questionnaire: Unrestricted Web Access No, User-Generated Content No (or Yes if published messages count, with in-app sending), Messaging and Chat No, Advertising No, Parental Controls and Age Assurance No; then each content question for the essays as written (violence, mature themes, medical topics) ([age ratings](https://developer.apple.com/help/app-store-connect/reference/age-ratings)). The plan expects 9+.
26. **O** App Privacy: privacy policy URL, then the answers in APP-PRIVACY.md (section A, or B if in-app sending).
27. **O** Accessibility (App Store Connect > the app > Accessibility): claim only what passed in step 22 ([overview](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels)). Never Dark Interface; Larger Text only if essays reach 200 percent.
28. **O** Pricing and Availability: Free; countries. If App Store Connect asks for EU trader status, answer it (a personal choice with legal weight).
29. **O** Version 1.0: screenshots (SCREENSHOTS.md: iPhone medium and iPad 13-inch at least), description, keywords, promotional text, support URL (required; for example the About page), marketing URL (optional), copyright line. All in the owner's words.
30. **O** Build: choose the TestFlight build from step 16 that passed section 4.
31. **O** App Review Information: no sign-in required; the owner's contact fields; the notes from REVIEW-NOTES.md, edited. Version release: "Manually release this version" (so the website patch and the release can be timed).
32. **O** Freeze content: new essays stay `held` in `app.json` until approval (plan, risk table).
33. **O** Add for Review, then Submit for Review. Check: status "Waiting for Review".
