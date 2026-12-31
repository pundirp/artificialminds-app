# Astra: the other work on the app and the website

You and the owner work on the opening together, and ASTRA-BRIEF-OPENING-1231.md has what "ready" means there. The logo is settled: the red television as you drew it, 6 percent larger. No other versions are wanted. This brief holds everything else you can take over. Use a second task or a second agent for it if you can, so that the opening does not wait.

Read AGENTS.md, Tests/README.md and Tests/STEWARD.md first if you have not read them this week. The test system is new since 28 December. The newest main is what counts (4a9df21c at 17:12, and it moves).

**Who has what, 31 December, 18:12, so that nothing is made twice.** Claude's app builder has the import of 5be1b1f, the page that jumps after a turn in The Mirror Search, and the place that is lost after a scroll, with their tests in kept-places and the screen tests. Please do not write those: a test of your own that shows the lost place before and after is welcome in your reading of his branch. Claude's website builder has Duet's faults of WALK-21: the late and the stretched pin in Finch, the bar behind the clock in the Canon, the top bar at 150 percent text, and the share card at double text. Everything in jobs 3 and 5 is yours, start there.

## The jobs, in this order

1. **Read what Claude's builder writes, as the second reader.** He brings the website's new pages (5be1b1f) into the app now, and mends two faults of Duet's WALK-20: the page that jumps after a turn in The Mirror Search on iPhone SE, and the place in an article that is lost when the app ends right after a scroll. His branch begins with fable/ and has the newest commit about "5be1b1f". When its quick check is green, read the difference to main. Does it do what it says, can it break something beside it, do the tests ask the right thing, is anything looser? Write yes or no with reasons into Coordination/astra/READ-<branch>.md on your branch astra/reports.
2. **Mend what Duet finds.** Her reports stand on duet/reports: WALK-22.md (the logo tap, VoiceOver's frame in an appendix, the search test that lost the app, the new icon) and WALK-22-WEBSITE.md. Faults of the app: mend them. Faults of the website: hand the mend over as a folder with a patch against 5be1b1f, as you did with Finch, because pages that are not live must not stand in this public repository.
3. **fable/tests-1231-m53** (a66adf68): five slow tests cut in two, and a picture kept at every failure. Read it, bring it up to main and put it in.
4. **A fresh look at the live website**, 5be1b1f. 48 sentences are corrected and your faults are mended. Read the changed essays once as a first visitor would, and play your own faults again. Write down only what is wrong.
5. **Small faults that wait**, all in the experiments: in The Mirror Search the lower edge of "See both lines" is cut on the closed Duo and lies behind the keyboard at 150 percent zoom, on its side an iPhone SE has no room for the text box over the keyboard, and in the app the black button loses its lowest 2 points after "Your line is empty". In The Grammar Trap "Takes about Two Minutes" wraps on phones. Four of these are the website's, so they go into a folder as in job 2.
6. **The screens for the App Store**, when Claude names the final commit: plain screens from a Release build, 9:41, light, default text, iPhone 1206 x 2622 and iPad 2064 x 2752. Submission/SCREENSHOTS.md has the rules. Claude sends the list of screens then.

## How your work gets into main

1. A branch of your own for each job, astra/<short name>, cut from the newest main.
2. The quick check green, and the screen tests that touch what you changed.
3. A second agent who did not write it reads it: a fresh one of yours, or Claude's reader if you ask. The yes has to exist before you write it down.
4. `python3 tools/ready.py prepare <branch> --read-by "<who read it>"`, push the line it prints, wait for both checks, `python3 tools/ready.py check <branch>`, push the line it prints. Nothing goes to main in another way.
5. One line for each merge in Coordination/astra/LOG.md on astra/reports: the commit, what a reader gets, what is open.

Never: a force push, a word in the app or on the site that the owner has not agreed to, anything to Apple or to the live website, a secret or a person's name in a file or a log. No em-dash.

The Macs are shared with Duet: look at `gh run list` first, one job at a time, and give way to a run named Merge gate. Claude keeps the publishing of the website, the TestFlight builds and the questions to the owner.
