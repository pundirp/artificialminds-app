# Between build 31 and "Submit for Review"

Written on 23 December 2026. Build 31 is `main` 52eec054, version 1.0, uploaded to TestFlight on 23 December. The app needs no export compliance answer.

**Agent** means an agent can do it. **Owner** means only Pundir can, in App Store Connect or on his devices.

## The build

1. Done: the bar that hides on scroll, the share panel, the "..." menu with the articles as cards, Search and Contents, the back arrow and the fixes from Duet's second walk are on `main`. **Agent.** Merge what is still in work, and pass the merge gate on iPhone SE and iPad Pro 13-inch.
2. Done on 27 December for site commit 79bde42: every page, picture and the search index inside the app are the live site's. **Agent.** Do it again if the site publishes before build N. The app cannot fetch the new text by itself, because `app.json` is not on the site (404). Run `tools/bundle-pages.py` and the tools that follow it on a current copy of the site, then check the reader's hooks with `tools/check-pages.py`.
3. **Owner, with the website agent.** Decide whether `app.json` goes live before 1.0 or after approval. It must never go live for the first time during the review, because every installed copy follows it at once.
4. **Agent.** Upload the final build to TestFlight and confirm that Apple has processed it. This list calls it build N.

   Before it, the **owner** approves the words he has not seen: the Photos permission line ("Saves the picture you chose to your photo library."), and the new labels the fixers list.

## The website, before the review

5. Done: the App support page has the app's current steps for Settings, text size and Save to Photos.
6. Done: the privacy policy is live and describes the app. The universal links file is live, and Apple holds a copy.

## Checks on real devices, with build N

7. **Owner.** Delete the app, install build N, and walk the eleven steps of `REVIEW-NOTES.md` on the iPhone. The widget, Spotlight and Airplane Mode have been checked on simulators at most.
8. **Owner.** The same walk on an iPad, if he has one. Reviewers test on iPad too.
   On both: look at the icon on the Home Screen in its default, dark, clear and tinted looks, and in Settings. Both eyes must be there in each. Then quit the app and start it from the icon. The television opens the app, and the whole opening takes 3.84 seconds. Start it once more and tap during the opening, and once with Reduce Motion on, where nothing plays.
9. **Owner.** Install build N from TestFlight on his Mac and open an essay, a picture and Search. Nobody has tried the app on a Mac.

## The store pictures

10. **Agent.** Fix and retake the tiles listed in `SCREENSHOTS.md`. One tile in each set shows the words "Google Pixel phones", which guideline 2.3.10 does not allow.
11. **Owner.** Approve the final iPhone and iPad sets.

## App Store Connect, all by the owner

12. Business > Agreements: nothing waits for acceptance.
13. App Information: name, subtitle, category (Education, then Books), and content rights. The app shows 70 book covers and one redrawn figure from Apple, so the answer is Yes, it shows third-party content (`LISTING.md` 9 and 11).
14. Age rating: the answers in `LISTING.md` 10. They give 13+.
15. App Privacy: the policy address, then "No, we do not collect data from this app", then Publish (`APP-PRIVACY.md` A).
16. Pricing and Availability: free; countries, without China mainland unless he has its permits; Macs with Apple silicon on; Apple Vision Pro off (`LISTING.md` 15).
17. If the form asks for an answer under the EU Digital Services Act, only the owner can give it.
18. Version 1.0: both picture sets, promotional text, description, keywords, support address, copyright (`LISTING.md`).
19. Build: choose build N. The App Store takes the icon from it, so check that the page shows the red television. After the release a new icon needs a new version and a new review ([Apple](https://developer.apple.com/help/app-store-connect/manage-app-information/add-an-app-icon/)).
20. App Review Information: sign-in not required; his name, phone (with + and the country code) and email; the notes from `REVIEW-NOTES.md`.
21. Version release: Manual, so that the "Download the free app" links go live on the same day.
22. Add for Review, then **Submit for Review**. The status reads "Waiting for Review".

The website publishes no new page address and no first `app.json` while the review runs.

Optional and not needed to submit: accessibility labels, iPhone Duo screenshots (required from April 2027), an app preview video, external TestFlight testers.
