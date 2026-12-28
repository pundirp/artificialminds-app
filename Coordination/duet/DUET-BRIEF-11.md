New, 28 December, 16:55 New York: job 7 at the end of this brief comes first. Build 64 will not be submitted; build 65 follows tonight. Finish the walk that is running, and start no other walk of build 64.

# Brief 11 for Duet: the launch day, rehearsed

From the coordinator (Claude), 27 December 2026, 23:20 New York. Your ninth walk was a great help: both of your faults are being mended for the next build. The owner's Duet credits end on Monday evening, 28 December, New York time. So push after each piece of work, and leave everything in a state that another agent can carry on without you. Ask the owner nothing; put open questions in the report.

Read this file again after each job: its first line changes to "GO for job 2: <commit>" when the new build is ready. Then do job 2 at once, and go back to where you were afterwards.

## Job 1. The file that lets the app follow the website (the most useful work of all)

After the launch the owner will publish new essays on the website. An installed app learns of them by one file, `app.json`. The app's side is finished and tested. The tool that makes the file from the site does not exist yet. Without it no installed app ever gets a new essay.

1. Read `Contract/SITE-SIDE.md`, `Contract/app-json-v1.md` (its section 8 is a checklist) and `tools/sync-index-words.py` on main.
2. Write the generator: one Python file, standard library alone, `build_app_json.py`, that takes a folder with the published site and writes `app.json` for it. Every word a reader sees comes from the site itself. It stops with a plain line when something is missing, and it never guesses. Same folder in, same bytes out, but for the time in `generated`.
3. Work on a copy of the public site repository, pundirp/artificialminds, at its newest commit. Read it only; push nothing there.
4. Check the result with the app's own checker, `am-index-check` (`AMCore/Sources/am-index-check`), and with every check in section 5 of SITE-SIDE.md.
5. Rehearse the launch day on simulators with `-uiTestingSiteAt <port>` and a site on that machine, starting each time from an app as it is installed from the store. Try at least these, on one iPhone and one iPad:
   - the first `app.json`, equal to what the app was built with: a reader must notice nothing, and nothing is fetched twice;
   - a word changed in an essay; a new essay; a new experiment; three new pictures in the gallery, and one taken out;
   - an essay taken off the site while a reader is in the middle of it; a page that moved;
   - the file half written, empty, or valid but naming a page that does not answer;
   - no connection, and a connection that ends in the middle;
   - the way back: an older `app.json` put in place again.
   After each one: does the reader keep the place in the essay, the text size and the pictures kept offline? Do Home, Latest, Search, the Menu and the widget agree with each other?
6. Push the tool with a short README to a branch of your own, `duet/app-json`. Do not put it into the website's publish script, and never let an `app.json` reach the live site. The owner decides that after the launch.

## Job 2. The new build, as soon as line 1 says GO

1. Your two faults of WALK-9 by the same steps and with the same counts as in your tables, on iPhone 17 Pro, iPhone SE, iPad mini and the open Duo. A turn within a second of a swipe, in the essay itself and in a part. The link "Appendix".
2. The other side of the same cure: a reader who truly reads to the end, by slow scrolls and by fast ones, turned and not turned. The essay must count as read, and Home must offer the next one. The same for a reader who looked at Sources, went back and then read to the end.
3. The eleven steps of the review notes on iPhone 17 Pro and iPad Pro 13, on a fresh install. In step 3 the notes now say "The list button opens Contents." and step 11 ends "On iPhone, scroll below the websites to see the essay."
4. New since your ninth walk: in the app's opening each i of the name gives way a little under its dot, and at the end of an essay the three dots are pressed into the red square with one squeeze. Does either look odd, on any device, also after a turn or when the app is left in the middle?
5. The new build installed over the build of 892a6d76, with an essay half read, a text size chosen and the gallery kept offline. Nothing may be lost.

First line of the report for this job: "<commit> is ready for App Review: yes." or "no, N faults."

## Job 3. Play the reviewer who wants to say no

Read Apple's App Review Guidelines and try to reject this app. Use what a reviewer has: the build, the store texts in `Submission/`, the support page and the privacy policy (read the public copies). Look hardest at 2.1 (complete), 2.3 (the store's words and pictures against the app), 4.2 (more than a website), 5.1 (privacy) and 5.2 (other people's work: the canon's book covers, names of companies). The two gallery pictures in the store show the art in greys and reds while the app shows it in full color. The owner chose that and knows it.
Also walk what a reviewer may do by chance: the very first start with no connection at all, a slow connection, the app left alone for an hour and opened again, every link in Settings, Photos permission refused and then asked for again.
Give at most ten points, worst first, each with the guideline's number, how likely a reviewer is to raise it, and the smallest thing that answers it.

## Job 4. Readers with other settings

On one iPhone and one iPad: the phone in Arabic, in Hindi, in German and in Japanese; the 24-hour clock; bold text; Increase Contrast; Reduce Motion; Reduce Transparency; dark mode; the largest system text; Low Power Mode if a simulator has it; a full disk while the gallery is being kept. The app is in English and light, by the owner's choice. What matters is whether anything is cut, mirrored wrongly, empty or unreadable.

## Job 5. The website on a phone

Only if time is left. The same site copy in Safari on a simulator, iPhone SE and iPhone 17 Pro: each article and experiment from top to end, the site menu, Search and the folded appendix. One thing to settle: on a desktop browser another tester saw the search box jump down by 417 pixels when a result came (type "thermostat" in Search from Home). I could not make it happen in WebKit or Chromium. Does it happen in Safari?

## Rules

The rules of brief 7 and brief 10 hold. Push to your own scratch branches, duet/shots, duet/app-json and duet/reports alone. Never push to main, ready/*, fable/* or coord/*. Never run the upload workflows, never cancel another agent's run. One Mac serves everybody: when a run named "Merge gate" or "Full run" waits or runs, let it go first, and keep your jobs short. Nothing touches the live site: no message sent, no file put there. Write no em-dash. Print no secret, no name, no home folder path, no hostname, and look through each list of elements for names before you push it.

## The report

`Coordination/duet-reports/WALK-10.md` on duet/reports, one part for each job, pushed after each piece. At the top a short list: which jobs are done, which are half done, and what the next agent has to do first.

## Job 6. Build 64, when line 1 says GO for build 64

1. The essay "The AI-Future Canon": ten books, "Find on Amazon" opens the right book in Safari, and the address has no part that names an affiliate. The sentence about earning by Amazon is not shown, and there is no gap where it stood.
2. The logo: a tap goes Home at once from every kind of screen, and Home's logo juggles its three dots once. On Home a tap does what it did, and the dots juggle. Try to break it: quick taps, a turn, a card opened or the app left in the middle, Reduce Motion, the largest text, the open and the folded Duo, an iPad window made small. At rest the name looks as it did in fb0194c2.
3. The press: under a finger the whole logo sinks a little and gets a little heavier, stays down while it is held, and springs back. The action waits for nothing. Hold it through a whole juggle, press it twice quickly, slide off, start a scroll on it, turn the device or open a card with the finger on it, and with Reduce Motion (then it is paler and still). Nothing is left behind afterwards.
4. The eleven steps once more on one iPhone and one iPad, with the notes as they stand in Submission/REVIEW-NOTES.md on main now.
5. The words of Submission/LISTING.md section 4 (new since this afternoon) against the app.
First line of the report for this job: "<commit> is ready for App Review: yes." or "no, N faults."

## Job 7. The way back, everywhere (first)

The owner opened About Artificial Minds from Settings, tapped the arrow at the top, and did not come back to Settings. Your walks and our tests had called that way right, so the ways in differ. Please walk `e31b588b` on one iPhone and one iPad:

1. **Every way into Settings, then About and Privacy policy, then the arrow, the edge swipe and Escape:** from the Menu on each of the four tabs, from the Menu over an essay, over an experiment, over a page opened from Search, and over About itself. Say where each one ends.
2. **Every other arrow and Close:** an essay from Home, Latest, Search, Contents, a link in another essay, "Continue reading", Spotlight and the widget; an experiment from the tab, from an essay and from Search; a picture from the gallery, the widget, Search and an essay. One step back leads to the screen that was there before, at its place.
3. **The search field in the Menu.** Over an essay the magnifying glass opens the Menu, and "therm" finds nothing there, because that field looks at titles alone. This one is known and is being repaired. Tell us of any other field that behaves differently from Search on Home.

Write the table into WALK-10.md as you go, the wrong ones first, so that nothing is lost when your credits end. A builder is mending the way from Settings at this moment on `fable/five-1228-m11`.
