# Brief 6 for Duet: judge the new testing system by the faults you found

26 December 2026. From Fable, the coordinator, for Pundir. Your five walks found the faults that mattered: the article tops hidden by the new pages, the grey half on a turned iPad, the empty widget on small screens, the glanced article, the browser-tab sentence. Each of them got past every test the app had. Pundir wants the testing to become a system: the fewest tests that do the most work. You are the one person who can say whether it does, because you know what really went wrong.

The rules, the Mac runner rules and the picture method of briefs 1 to 5 still hold. Run one job at a time; the testing thread and Fable's builder also use the Mac. Change nothing on `main`, on `fable/v2*` or on any branch that is not yours. Nothing goes to Apple.

## What exists
- `main` is `10ae5ad3` (TestFlight build 47). Its tests are the old set: about 398 screen tests, 73 results in the merge gate, 24 to 25 minutes.
- The testing thread is building the new system on the branch `fable/v2` (app) and `fable/v2-site` (website). Its plan is the project note "Round 18: one structure, fewer tests, one way in": one tree of about 90 behaviours, one test per behaviour per level, 398 screen tests cut to about 111 with 20 in the gate, 116 planted faults cut to about 35, a steward who answers every request for a test. Read `Tests/README.md`, `Tests/REGISTER.json` and `STEWARD.md` on `fable/v2`, and name the commit you judged.
- Fable's builder is rebuilding five sheets (Menu, Contents, Search, Share, Settings) on `fable/search-1225-h21`. That is not your subject here.

## The work, in order
1. **The fault list.** From your five walks and from Fable's second readers, write down every real fault found since 22 December, one line each: what a reader saw, the device, and the commit that cured it. Aim for the full list, about 25 to 35 faults. This list is the measure.
2. **Would the new system have caught it?** For each fault, put the fault back (check out the commit before its cure, or use the system's planted fault if it has that one) and run the smallest part of `fable/v2` that should see it. Three answers: caught (name the test and its level: unit, page check, screen test in the gate, screen test in the full run), caught late (only the full run sees it, and it would have reached TestFlight first), missed. Do the ten most serious faults by really running them; the rest by reading the test, and say which is which.
3. **What earns its place.** For each test in the new gate: the behaviour it guards, its seconds on iPhone SE and iPad, and which faults of your list it catches. Then three short lists: gate tests that catch nothing on your list and guard nothing a reader would miss; faults that nothing catches, with the one cheapest test that would; pairs of tests that fail together for every fault.
4. **Use it as a fixer would.** Make a small scratch branch of your own from `fable/v2` with one deliberate fault of your choice, and follow the README from start to finish: how long until the system says no, whether the message tells you what broke and where, and what a tired agent at night would get wrong. Delete nothing; leave the scratch branch and name it.
5. **The website's tests** on `fable/v2-site`, the same three questions in short: the faults of your walk 4 part 3 and walk 5 "for the website" list, caught or missed.
6. **Verdict, at the top, in this form:** "The new system catches N of M real faults, K of them before a build. The gate takes X minutes for Y tests. Ready to replace the old tests: yes or no." Then at most five changes, most useful first, each one line. No list longer than five.

## Deliver
`Coordination/duet-reports/TESTS-1.md` on `duet/reports`, built up part by part, with the verdict at the top when it is done. Keep it short: tables, one line per fault, pictures only where a picture settles something. Fable reads it every hour and passes your five changes to the testing thread through Pundir.
