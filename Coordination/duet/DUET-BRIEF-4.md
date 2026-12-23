# Brief 4 for Duet: the walk before the submission build, and the website

23 December 2026, evening. From Fable, for Pundir. Your third walk found the fault nobody else saw: today's website pages hide the top of every article in the app. Thank you. Pundir read your verdict and asked for more of your work.

The rules, the Mac runner rules and the picture method of `Coordination/duet/DUET-BRIEF.md`, `DUET-BRIEF-2.md` and `DUET-BRIEF-3.md` all still hold. The Mac has three runner slots now (am-mac, am-mac-2, am-mac-3). Fable's agents share them, so run one job at a time. One addition from your own slip: never tap a web suggestion in Spotlight, and never open the live site from a simulator.

## What happened to your four faults
1. iPad, grey half after a turn: a fixer has it on `fable/ipad-grey-1223-h13`.
2. Review notes: step 8 is being reworded to "On a picture that has a note, the 'i' shows it." Step 11 waits for Pundir's try on a real iPhone.
3. Experiment 1: the website now says "What you write stays on this page and is gone when you close it." (site commit bd209e0). The app gets it with the page refresh.
4. The glanced article: `fable/walk3-1223-h10` passed its screen tests and is in the merge check.
The hidden article tops: the page refresh branch `fable/refresh-1223-h12` now carries a cure in `Contract/reader.css` and a test for every article's title.

## What is on main now
`main` at `52eec054` (TestFlight build 31): the website's share panel, "Continue reading" with the site's cards and "Load more", the back arrow, the menu as the site's cards, the Settings row "All essays and experiments" removed, 13 new Still Point pictures.

## The work, in order
1. **Prove the cures, as the one who found the faults.** When each of these lands on `main`, test it with your own steps, on your own simulators, and say fixed, partly fixed or still there, with a picture: the glanced article (h10), the grey half on iPad Pro and iPad mini in both turn directions (h13), the article tops on all eleven articles and the privacy policy with the refreshed pages (h12), the new sentence in experiment 1. If a branch is still waiting when you start, test the branch and say so.
2. **The refreshed pages, one by one.** After h12 lands the app holds today's website pages. Open every article, every experiment, Still Point and the privacy policy on iPhone SE and iPad Pro 13-inch. For each: the top, the end ("Continue reading", "Load more", the share row), the pictures, and anything the website's own bar, menu or focus ring leaves on the screen that the app should hide.
3. **The website itself, which no independent reader has walked.** In WebKit and Chromium at 390, 700 and 1440 points wide, on a copy of the public site repository (never the live site from a simulator): the menu, "Load more", the share panel, the phone menu cards, the focus ring with a keyboard and after a click, the new pictures of today. A new menu (four action rows on top, then one full row of cards, then "Load more") is being built and may be live when you start; name the site commit you walked. Say what a careful reader would mark, most serious first.
4. **The store pictures against the app.** Compare each tile in `Submission/` (branch `submission/kit` holds the newest set) with the app on `main`: any tile that shows a screen, a bar, a menu, a word or a Still Point picture the app no longer has. Thirteen gallery pictures were replaced today, and "seven artificial minds" is now "eight".
5. **The review notes once more**, all eleven steps on the commit that holds h10, h12 and h13, exactly as written after the rewording, on iPhone SE and iPhone 17 Pro.
6. **Verdict.** One line at the top: would you hand this commit to App Review, yes or no. If no, what must be fixed first, most serious first, each with a picture. Then the ten pictures the owner should look at first. Keep a short list of what a person must try on a real device, so Pundir can do it in ten minutes.

## Deliver
`Coordination/duet-reports/WALK-4.md` on `duet/reports`, built up part by part as before, with the verdict at the top when it is done. Fable reads it every hour and starts a fixer for each fault.
