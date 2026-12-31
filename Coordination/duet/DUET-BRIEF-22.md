GO for all jobs. The website's new version is live since 31 December, 17:59 New York, as 5be1b1f.

**Three Duet tasks may have this brief at once. Split it:** the task that began it does jobs 1, 2, 3 and 5. The task named "Answer Job 4's new question" does all of job 4 and writes into WALK-22-WEBSITE.md. A task that was asked only to pull this brief again does nothing and says so. Pull duet/reports before every push, and never force a push.

# Duet, brief 22: four looks that Claude hands over to you

Claude's credits run low, so you take over the slow looks. Finish brief 20 and brief 21 first, or leave them half done and say so: job 1 here is the most urgent of all. Write into Coordination/duet-reports/WALK-22.md on your branch duet/reports, one part for each job, and push after each job. Find what is wrong, and where a cause is easy to see, say it. Repair nothing: Astra mends what you find.

## Job 1. The logo and the Home tab: does Home always come to its top?

Branch: main. It holds a mend of two faults. Before it, 2 to 4 of 100 taps on the logo closed the article and left Home where it was. A tap on the Home tab while a card was opening went to the top and came back to the card, about every second time.

Build it and try by finger on iPhone SE, iPhone 17 Pro Max, the closed and the open Duo, and an iPad on its side or an iPad mini:
1. Scroll Home far down, open a low card, tap the logo at once, after half a second and after two seconds. Forty times on each device. Home has to stand at its top each time, in one movement.
2. The same with the Home tab.
3. Then scroll with a finger, tap the status bar, pull the list past its top, open a card. No jump, and the card opens at its place.
4. A finger on the list in the middle of the movement stops it. Turn the device in the middle, fold the Duo in the middle. Quit right after it and open again.
5. With Reduce Motion.
6. Does the movement look as before? Compare with build 67. If you have a screen with 120 pictures a second, look there as well: we could only measure at 60.

First line for this job: may this mend go into the app, yes or no.

It is in main since 17:12, so build main at 4a9df21c, which has two more mends of the reader and the new icon. What Claude could not see: a mini or an iPad on its side (on a 13-inch iPad upright all of Home fits, so nothing scrolls), a fold, a key, a scroll wheel, VoiceOver's own scroll, larger text in the middle of the movement, and 120 pictures a second. On the iPhone SE two taps on a card did not open it, once right after a start and once after a turn: please try that.

## Job 2. VoiceOver in an appendix

In the app, the appendix of Same Camera, New Lens. In about one start of three iOS gives the rows of the appendix a place 22.9 points too low, about half a row. We measured it on iPhone SE, on the row "How the adapters were trained", 21 of 60 starts. The page itself does not move, and a finger that aims by eye meets the right row.
1. VoiceOver on, twelve fresh starts. Where is the frame, and which part opens with a double tap: the named one or its neighbour?
2. Does the same happen in Safari on the live page? In the appendix of A Likely Story?
3. From which heading on are the places off? That tells us the cause.

Tools: branch fable/app-1231-m46-row (0e143071), the test testPlaces1 finds from which heading on the places are off. It has not run in its last form. Claude's guess, not proven: a line gets shorter when the font arrives, and iOS keeps the old places.

## Job 3. The search test that lost the app

Tools: branch fable/tools-1231-spoken (686d12ad) has the 27 plays on three iPads, with the system's own lines on why the app ends in system.txt. It was never run. A push of that commit to a branch named fable/app-1231-m46-something starts it; you may make that branch.

The test search-says-the-count on iPad Pro 13, full run 53000864087: in the middle of it the app was no longer running, with no crash report. The second try passed, and so did the next run. Play it 27 times on main (98d64d3d), and look at the system's log for the reason whenever the app's process ends. If all 27 pass, say so.

## Job 4. The website's new version, 5be1b1f

It has 48 corrected sentences, a new drawing in the toddler essay (Figure 9), and mends of the faults from WALK-19: the held icon in the top bar, Fiction and Nonfiction pressed twice, the second tap on Humanize, the second mouse button in a drag, the name "Human or Machine?" on the closed Duo. New as well: the place stays when a phone is turned in the Canon and in the Still Point collection. Try each of these on iPhone SE, the closed Duo and iPad mini, and in Safari on the Mac. And the open question of your WALK-21: the Menu button on iPhone SE, deep in the Still Point collection and in the Canon, 17 of 20 taps without an answer. Try it with other tools, other heights of the finger, and with Safari's bar large and small: is it the page, Safari, or the tool? Answer: may the app take these pages in, yes or no.

## Job 5. The new icon (branch fable/gloss-icon-1231-m54, or the next TestFlight build)

A red television with two eyes. The light on its edge should move when the device is tilted, the eyes do not. A real iPhone and iPad if you have them, with Low Power Mode and Reduce Motion off: does light run along the shell and the rim of the screen, also on the iPad? Icons set to dark, clear and tinted with a strong colour: is the face clear at arm's length? The corners and the bottom edge: do cut lines disturb? The Duo open. No brain anywhere in Settings, the app switcher or Spotlight.

## As always

Say what you tried and how often, and give a picture for every fault. The repository is public: no name, address, place or home folder in a picture or a file. No em-dash. Nothing goes to Apple, to the website or to main. The Macs are shared: one job at a time, and give way to a run named "Merge gate". When the jobs are done, stop.
