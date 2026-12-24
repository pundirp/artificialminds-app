# Brief 5 for Duet: the things nobody has checked before submission

24 December 2026. From Fable, for Pundir. Your fourth walk said the app is ready once h12 and h13 are merged, and Pundir read it. He asked what else you can take. This brief is the work that no one has done yet and that a submission can fail on. The store pictures are settled by him and are out of scope, apart from one tile being retaken.

The rules, the Mac runner rules and the picture method of briefs 1 to 4 all still hold. The Mac's three slots are full most of the night, so run one job at a time and use the GitHub-hosted Mac where your rules allow it.

## Where things stand
- `main` at `ae3e337b` is TestFlight build 32 (h10 in). `fable/refresh-1223-h12` is in its merge check now. `fable/ipad-grey-1223-h13` follows.
- Two more changes are coming for version 1.0: `fable/app-menu-1223-h14` (the menu with action rows on top: Top of page, Contents, Full site map, About Artificial Minds, Settings; then one full row of cards and "Load more") and `fable/icon-motions-1223-h15` (ten small icon motions on tap, a folded corner on the current card, a pupil in the search lens).

## The work, most useful first
1. **An update over an older build.** You wrote that a change of pages inside a new build needs two builds in a row. Do it: install the app from `2a37bc87` (build 26), read part of two articles, keep the gallery, save a picture, set the largest text, add the widget. Then install `main` over it without deleting the app. What survives: the reading places, the kept pictures, the text size, the widget, Home's "Continue reading" strip. What a returning reader sees on first open. Repeat from build 26 to the commit that holds h12.
2. **What the app tells Apple about privacy, against what the app does.** Read `Submission/APP-PRIVACY.md`, the privacy manifest and the app's code for every address it can contact and everything it stores. List each host, when it is contacted and what is sent. Say where the papers and the code disagree. Check the About message form and "Open outside the app" links.
3. **A reader who cannot see the screen.** With the accessibility inspector's data and your own reading of the labels: every screen's elements in the order VoiceOver would speak them, any control with no name or a wrong one, any picture with no description, any place focus is lost after a sheet closes. Then the largest accessibility text size on iPhone SE on every screen, for cut or overlapping words.
4. **The one flaky thing.** On iPhone SE a tap on "Load more" under "Continue reading" did nothing, once in three runs (`MatchSiteTests/test3` also failed twice on iPad though the right article opened). Try to make it happen: tap at once after the scroll stops, tap while the page still loads pictures, tap twice. If you can make it happen, give the steps.
5. **The two coming changes, when each reaches `main`.** The menu beside the live website's menu at the same widths, and review-note step 5 against it. The icon motions: the tap acts at once, each motion plays once, and with Reduce Motion on nothing moves (take two frames 100 ms apart).
6. **The last walk.** When h12, h13, h14 and h15 are all on `main`, the eleven review steps once more on iPhone SE and iPhone 17 Pro, then one line: hand this commit to App Review, yes or no.

## Also, for Pundir's ten minutes with a real iPhone
Keep the short list from walk 4 current at the top of your report: Spotlight for "Aldous Finch", the turned iPad, one share row into a real app, VoiceOver by ear on Home, and anything this brief adds.

## Deliver
`Coordination/duet-reports/WALK-5.md` on `duet/reports`, part by part, verdict at the top when done. Fable reads it every hour and starts a fixer for each fault.
