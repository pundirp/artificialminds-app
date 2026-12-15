# Notes for App Review (draft)

Proposals for the owner to edit, in his own words. App Store Connect's "Notes" field takes plain text: paste the block below without the Markdown, keep it in plain ASCII (straight quotes, no dashes other than hyphens), and keep it under about 3,600 bytes (the plan's own limit; Apple's field allows 4,000 characters). Lines in [brackets] are for the owner to decide or fill in, then delete.

Sign-in information: tick "Sign-in required: No". No demo account exists or is needed.

---

```
Artificial Minds is the companion app to artificial-minds.org, a small independent site of illustrated essays about artificial intelligence and a gallery of pictures made by AI models. I write and publish everything in it myself. The app needs no account, has no purchases, no ads and no tracking, and sends no data anywhere.

What the app adds to the website:
- Home, Latest, Gallery and Experiments are native screens built from the site's index, with native illustrations and motion.
- Search (magnifying glass, top right) searches every essay, chapter and picture on the device, also offline.
- Offline reading: the app keeps the newest essays by itself. Settings (gear, top left) > Keep for offline keeps everything, with the size shown first.
[Out of date: every essay and experiment now ships inside the app, and only the gallery's full-size pictures are kept by Keep (NOTES, sitting 16; REJECTION-AUDIT R05). This bullet and step 4 need the owner's wording.]
- A reader with its own bar: Contents, text size (the ... button), your place kept in each essay, footnotes in a sheet, and sharing a selected passage with a link to it.
- A picture viewer: pinch to zoom, swipe through the collection, Share, Copy link and Save to Photos (add-only).
- A Today's picture widget in three sizes.
- Spotlight: essays, chapters and pictures can be found from the Home Screen search.

How to see each feature:
1. Home: tap any band to open it, then Read. The open card's illustration moves (Reduce Motion stops it).
2. Gallery: tap Today's picture or any picture to open the viewer. "..." gives Share, Copy link and Save to Photos.
3. Search: tap the magnifying glass and type "thermostat" or "law".
4. Offline: Settings > Keep for offline > Keep on both rows. When "On this device now" has grown, turn on Airplane Mode and open Home, Gallery, an essay and Search.
5. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture. Open the app once first. Tapping the widget opens that picture.
6. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch".
7. Reader: open "Artificial Minds and the Law" from Home or Latest. Tap the list button for Contents. Scroll: the bars hide and come back. Links to other websites open in Safari.
[8. Universal links: only if the links file is live. Open https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html in Notes or Messages; it opens in the app.]
[9. Send a message, Settings: decided, it opens the contact form on the About page in Safari (NOTES, sitting 7). The step needs the owner's wording.]

Essays are web pages from my own site, shown inside the app's reader so they keep their maps, figures and footnotes. The reader loads only my site: every other host is blocked, so the site's anonymous visit counter does not run in the app.

The app runs on iPhone, iPad (including Split View and Stage Manager) and iPhone Duo, folded and unfolded. It is light mode only.

Privacy policy: Settings > Privacy Policy, and https://artificial-minds.org/privacy/privacy.html.

[Contact for the review: the owner's phone or email goes in App Store Connect's own contact fields, not here, since these notes may be copied into a public repository.]
```

---

Checks before pasting:
- Every step above was done by hand on the TestFlight build that is submitted, with a fresh install, online and in Airplane Mode.
- No step names a feature that is not in the build (the "New essays" switch is gone, AUDIT #3).
- The essay titles and the search words still exist on the live site the day of submission (the plan freezes new essays as `held` during review).
