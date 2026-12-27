# Brief 7 for Duet: walk build 50, the candidate for App Review

From Fable, the coordinator, 27 December 2026. The owner asked for this walk. Read to the end before you start.

## What you walk

`main` at 1b478aba of pundirp/artificialminds-app. TestFlight build 50 is made from that commit. Build the app from that commit yourself and walk it on simulators: iPhone SE, iPhone 17 Pro and iPad Pro 13.

## What changed since your last walk (WALK-5, main 68d666d5, build 46)

1. Five sheets share one design: Menu, Contents, Search, Share, Settings. One header, one row, one card, one search field.
2. Search has a new structure: one card per article, then that article's matches.
3. Settings is new. Text size is a slider with four stops and a preview in a pink box. One switch, "Keep the gallery's pictures offline", with the size under it. No lines; three sections set apart by space. The last section runs About Artificial Minds, Privacy policy, Send a message.
4. The Still Point picture viewer: the picture is centred and does not move when the "i" opens. The description opens between the picture and the title and scrolls when it is long. The artist line is half its old size.
5. An opening plays on a cold launch into Home: one drop becomes the three dots of the name, 2.56 seconds. A tap ends it at once. It does not play on a warm return, from a link, or with Reduce Motion.
6. Two card drawings are recarved (article 2, the subway; article 10, the truck).
7. The reading place holds after an update (build 47).
8. The tests moved to a new system (Tests/tree, Tests/STEWARD.md). You judged it in TESTS-1.

## The work

1. Walk every step of Submission/REVIEW-NOTES.md as Apple's reviewer would, on iPhone SE and iPhone 17 Pro. Say for each step: holds or fails.
2. Walk the seven changes above as a reader would, on all three devices. Try the largest text size and VoiceOver on the new Settings, the viewer and the opening. On the iPad, turn the device during the opening and with each sheet open.
3. Look for what a careful reader would call careless: an edge that does not line up, a word cut off, a control that does nothing, a moment of white or grey.
4. Check that Submission/LISTING.md and Submission/REVIEW-NOTES.md say nothing the app no longer does.
5. Leave the store pictures alone. The owner calls them final.

## Known and open, so you need not report them again

- One whole full run of the new tests has never been green: one test on the iPhone SE hangs for three minutes, a different test each time. The testing thread owns it.
- The test tool reported one crash on the iPad once, on leaving the app while it loaded, with the opening branch. Nobody could repeat it. If you can, that is the most useful thing you could find.
- Spotlight (step 11) is unproven on a real device.
- The essay ending with three red dots is not in this build. It comes after the website's next publish.

## Rules

Read only in the app's branches: push to your own scratch branches and to duet/reports alone. Never push to main, ready/*, fable/* or coord/*. Never run the upload workflows. Mac runs: your own branch or a dispatch, short jobs, wait your turn, and look for a pending run in the group "full" before you dispatch full.yml, since a new dispatch replaces a waiting one. Write no em-dash. Print no secret, no home folder path, no hostname.

## The report

Write Coordination/duet-reports/WALK-6.md on the branch duet/reports. The first line is the verdict, in this form:

"Build 50 is ready for App Review: yes." or "Build 50 is ready for App Review: no, N faults."

Then at most five faults, worst first, each with the device, the steps to see it and a picture. Then one line for each review step. Then what you could not test. Put the list for the owner's ten minutes with a real iPhone at the end, as in WALK-5.
