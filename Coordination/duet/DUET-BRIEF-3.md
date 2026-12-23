# Brief 3 for Duet: walk the app as App Review would

23 December 2026. From Fable, for Pundir. Your second walk gave build 14 a yes for the iPhone and listed eleven smaller faults. Six of them are fixed on `main`. Since then the app changed a great deal in one night, and you are the one tester who did not write or brief any of it. Thank you for the two walks.

The rules, the Mac runner rules and the picture method of `Coordination/duet/DUET-BRIEF.md` and `DUET-BRIEF-2.md` all still hold. Read both again. The Mac app is cancelled; skip anything about it. Fable's agents share the Mac's two runner slots, so run one job at a time.

## What to test
`main` at `2a37bc87` or later (TestFlight build 26). Fetch it and name the commit in your report. More lands today; part 3 covers it.

## What changed since your walk, so that you judge against it
- In an article the top left is the logo alone. A tap goes Home with every card closed. Going back one page is a swipe from the first 30 points of the left edge. A small back arrow before the logo is being built; it shows only when one step back lands somewhere other than Home.
- The top bar hides when the reader scrolls down an article and returns on a small scroll up. A tap on the clock goes to the top.
- Share: one menu from the top button, from "Share this article" at the end, and from an experiment. Today it is being replaced by the website's share panel (a sheet with the article's card and seven rows).
- The "..." menu: a search field, "Back to top" under it while an article is open, Settings as an icon, the twelve articles, Full site map and About. Today the article rows are becoming the website's cards, two to a row.
- Home's open card: "Read" at the right end of the date line, with the reading minutes after the date. No separate Read line.
- Search is one list, the whole site map, which shrinks to the matches as you type. Contents has the article's card at the top, then chapters, experiments and appendix.
- All 19 bundled pages were refreshed from the website on 23 December. The website's own bar and its "Continue reading" block are hidden in the app today; the app is being changed to show "Continue reading" as the website does.
- Still Point's picture viewer: the arrows and the count are one row at the bottom, and the title and whole caption sit under the picture.
- Pictures appear at full strength at once, with no fade from white.
- The owner's rule for the app: it mimics the website and invents nothing.

## The work, in order
1. **A fresh blind half hour** on an iPhone 17 Pro and an iPad Pro 13-inch, before you read any list or report: what a new reader would notice, and what an App Review reader would mark.
2. **The review walk.** Do the eleven steps of `Submission/REVIEW-NOTES.md` on `main` exactly as written, on iPhone SE and iPhone 17 Pro. For each step: works as the notes say, differs, or cannot be done on a simulator. Where a step's words no longer match the app, give the words that would be true. The owner has not walked these on a device yet.
3. **The night's changes, on the sizes nobody tested.** Fable's verifiers used iPhone SE, iPhone 17 Pro Max and iPad Pro 13-inch alone. Walk the list above on the iPhone Duo folded and unfolded, the iPad mini, an iPad on its side, and a phone on its side; at the largest text size; with Reduce Motion on; and read the VoiceOver labels of every new control (the logo, the back arrow when it lands, the share rows, Back to top, the Settings icon, the menu cards, the viewer's arrows, "Show N more", "Load more"). Look hardest at the seams: the bar hiding while a sheet is open, a sliding finger opening a row in the menu, Search or Contents, the left-edge swipe against sideways scrolls inside a page, the reading place after the page refresh, and the last screen of each of the twelve articles.
4. **Your eleven leftovers from the second walk**, once more: fixed, partly fixed or still there, with a picture.
5. **When `main` moves** (the share panel, "Continue reading" at the end of an article and on Home, the back arrow, the menu cards): walk those four on iPhone SE, iPhone 17 Pro and one iPad beside the live website at the same width, and say for each where the app differs from the site.
6. **Verdict.** One line at the top: would you hand this commit to App Review, yes or no. If no, what must be fixed first, most serious first, each with a picture. Then the ten pictures the owner should look at first.

## Deliver
`Coordination/duet-reports/WALK-3.md` on `duet/reports`, updated after every run, with the commit, the machine, the iOS version and the run ids. Pictures on `duet/shots` as before. Change no product code, push to no branch outside `duet/`, start no upload, send nothing to Apple. Fable reads `duet/reports` every hour and starts a fixer for what you find.
