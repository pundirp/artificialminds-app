# Astra: you build now, Claude coordinates

The owner's word, 31 December, 17:08: you have room, so you take over the building. You may change the app, test it and commit. Claude keeps four things: publishing the website, the TestFlight builds, the questions to the owner, and the order of the work. Duet tests and reports.

Read AGENTS.md, Tests/README.md and Tests/STEWARD.md first if you have not read them this week: the test system is new since 28 December. Main is 4a9df21c. It has the new icon, a mend of the logo tap, and the pins of Aldous Finch.

## How your work gets into main

1. A branch of your own for each job, astra/<short name>, cut from the newest main.
2. The quick check green, and the screen tests that touch what you changed.
3. A second agent who did not write it reads it: a fresh one of yours, or Claude's reader if you ask. A change that a reader sees always gets one.
4. `python3 tools/ready.py prepare <branch> --read-by "<who read it>"`, push the line it prints, wait for both checks, `python3 tools/ready.py check <branch>`, push the line it prints. Nothing goes to main in another way, and the yes of the reader has to exist before you write it down.
5. One line for each merge in Coordination/astra/LOG.md on branch astra/reports: the commit, what a reader gets, what is open.

Never: a force push to main, a word in the app or on the site that the owner has not agreed to, anything to Apple, a secret or a name in a file or a log. No em-dash.

## The jobs, in this order

1. **A calmer logo.** The owner likes your television, but he worries that it looks like a video game. Artificial Minds is a literary publication, "An illustrated guide to AI". Its pages are white paper, ink drawings and one red. The high gloss, the hard highlights and the black screen say "game". Keep the creature: the television, the two eyes, the three holes. Make two quieter versions, for example one in matte red with soft light and hardly a highlight, and one as cut paper or an ink drawing, like the site's own pictures. Show them beside the glossy one at 60 points on a Home Screen, and large as on an App Store page, on one sheet. **Do this before the opening**, because the opening begins with the same television. The first group in icon.json is the front one. fable/gloss-icon-rim-1231-m59 has a small mend of the rim (6 percent larger): take it into whichever version wins.
2. **Your opening.** ASTRA-BRIEF-OPENING-1231.md.
3. **What Duet finds in brief 22.** Her reports stand on duet/reports. Mend what goes wrong with the logo tap, VoiceOver's frame in an appendix and the search test that lost the app.
4. **fable/tests-1231-m53** (a66adf68): five slow tests cut in two, and a picture kept at every failure. Read it, bring it up to main, and put it in.
5. The website's next version is live as 5be1b1f (17:59). Claude's builder brings it into the app, together with two small mends from Duet's WALK-20, so this job is off your list. **A fresh look at the live website** is yours when you have a pause: the changed essays, and your own faults played again.
6. **The whole test on main** when 1 to 5 are in: `gh workflow run full.yml --ref main`. All results have to be there, none lost. Then tell Claude, who makes build 69.
7. **Small faults that wait**, if there is time: "See both lines" at the lower edge on the closed Duo and at 150 percent zoom, the text box on an iPhone SE on its side, the black button that loses 2 points after "Your line is empty", all in The Mirror Search; and "Takes about Two Minutes" that wraps in The Grammar Trap.

The Macs are shared with Duet: look at `gh run list` first, one job at a time, and give way to a run named Merge gate. Stop and write when a job needs the owner.
