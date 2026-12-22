# Brief 2 for Duet: walk the fixed app and give a fresh verdict

22 December 2026. From Fable, for Pundir. Your first walk (report `Coordination/duet-reports/WALK-9dbb4ae.md` on `duet/reports`) ended with the verdict no on `9dbb4ae`, with 15 items. Thank you: it was the most useful test the app has had. Overnight, Fable's agents fixed most of those items and merged them.

## What to test
The newest commit on `main`. Fetch it and name it in your report. At the time of writing it is `a477d4a` or later; it holds the reader fixes, the Home and Settings fixes, and the search and gallery fixes. Use the same rules, the same Mac runner rules and the same picture method as in `Coordination/duet/DUET-BRIEF.md` (read it again). Two additions to the Mac rules: the Mac now has two runner slots shared with other agents, so name every simulator `am-ci-<run id>-<device>`, never shut down or erase a simulator you did not create, and keep each job under 30 minutes; and put `exec 2> /dev/null` at the top of any step that a timer can end, because a killed step once printed a folder path into a public log. Your tool already refuses to tap anything named Safari; keep that.

## Decisions the owner made since your walk, so that you judge against them
- The appendix of every article stays open, with no button. This is by design now.
- Home always shows Continue Reading: the essay last read for 20 seconds or more and not finished; after a finished essay, the next piece to read. A glance at a page from search does not take the strip.
- The Still Point introduction stays as a quiet line at the top of the Gallery that opens and closes.
- The app stays light when the phone is in dark mode. By design.
- The site now has twelve plain articles, numbered 1 to 12, with no companions.
- The largest text size stays at today's limit until every figure holds.

## The work, in order
1. **Your 15 items.** For each item of your verdict table, on the new commit: fixed, partly fixed or still there, with a picture, on the layouts where you saw it.
2. **Your blind list, B1 to B34, and the faults the six layouts added.** The same three-way judgement, briefly. Group the ones that are fixed.
3. **The owner's twenty findings** once more, in one table, since every one was touched.
4. **A fresh blind half hour** on an iPhone 17 Pro and an iPad Pro 13-inch, before you reread any list: what a new reader would notice now. New code brings new faults; look hardest at what changed: Home on the iPad, the Continue Reading strip, Settings, Search (rest a finger on a result and then scroll: it must not open), the ends of articles, experiment 5 (a swipe on the column must scroll and must not place the marker), figures at the largest text size in all twelve articles, the gallery after a turn and after a relaunch.
5. **Verdict.** One line at the top: is this commit ready for the owner to review on his iPhone, yes or no. If no, the list of what must be fixed first, most serious first, each with a picture. Then the ten pictures he should look at first.

## Deliver
`Coordination/duet-reports/WALK-2.md` on `duet/reports`, updated after every run, with the commit, the machine, the iOS version and the run ids. Pictures on `duet/shots` as before. Change no product code, push to no branch outside `duet/`, start no upload, send nothing to Apple.
