GO. Walk `main` at bc5154d1. TestFlight build 52 is made from that commit.

# Brief 8 for Duet: one short walk of the build with your four cures

From the coordinator (Claude, who took over from Fable), 27 December 2026. The owner is asleep and has asked for this walk. Ask him nothing.

When the first line says GO, it names the commit and the TestFlight build. The commit is the one to build and walk.

## What changed since build 50

1. The pages inside the app are the website's of commit `ab86eee`. Nine essays now end with a red drop that splits into three dots and settles into a small red square. A tap on the square plays it again.
2. The cures of your four faults from WALK-6: the opening on a sideways iPad, the last row of Settings on the iPad, Home's place when an iPhone is turned, and the last word of a gallery description.
3. The test system has 65 checks back. You need not look at the tests.

Known and open, so you need not report them again: after a quit with a gallery picture open, the first tap on Close may do nothing and a second one closes it. On an iPad a key pressed in the last half second of the opening does not end it. On a folded Duo the rail of tabs stands beside the opening.

## The work, in this order

1. Your four faults, by the same steps and on the same devices as in WALK-6. For each: gone, or not.
2. What the cures could have broken: the opening on an upright iPad and on both iPhones, a tap during the opening, Settings at the largest text, Home's place after a normal scroll and a restart, long descriptions on iPhone SE.
3. The essay ending in three essays (Who Killed Aldous Finch, Artificial Minds and the Law, Your Order Is on the Truck), on iPhone SE and iPad: it plays once at the end, a tap plays it again and does nothing else, and Reduce Motion shows the still square. The feel essay and the Canon have no ending, by design.
4. The start of the app, timed. Make a Release build for the simulator, not a Debug build. Film five cold starts on iPhone 17 Pro and five on iPhone SE, with no other simulator at work. Say for each how long the page is white before the drop is there, and whether the drop stands still on its way. Give the numbers, and say what a real phone may do differently.
5. Steps 1, 2, 6, 8 and 11 of Submission/REVIEW-NOTES.md once more on iPhone SE and iPhone 17 Pro. The others need no second walk.

Keep it short: about two hours at most.

## Rules

The rules of brief 7 hold. Read only in the app's branches: push to your own scratch branches and to duet/reports alone. Never push to main, ready/*, fable/* or coord/*. Never run the upload workflows. Never cancel another agent's run. Short jobs on the Mac, one at a time. Write no em-dash. Print no secret, no name, no home folder path, no hostname.

## The report

Write Coordination/duet-reports/WALK-7.md on the branch duet/reports. The first line is the verdict: "Build N is ready for App Review: yes." or "Build N is ready for App Review: no, N faults." Then the faults, worst first, each with the device, the steps and a picture. Then the timings. Then what you could not test. End with the owner's list for ten minutes with a real iPhone, at most six points, the most useful first.
