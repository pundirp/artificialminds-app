# The tests of the website

These tests open the website the way a reader does. They press, drag, type and scroll, and they check that each page
then shows what it promises. They read a copy of the site from a folder. They never open the live site, and the message
form's address is answered inside the test, so no message leaves.

## Before a publish

Install the browsers once, from the top of a fresh clone of this repository. Node 22 and Python 3 must be there.

    cd Tests/pages && npm ci --ignore-scripts --no-audit --no-fund && npx playwright install --with-deps webkit chromium firefox && cd ../..

Then one command for each publish:

    python3 tools/test.py site-prepublish --base CLONE --overlay CHANGED --deleted deleted.txt

`CLONE` is a clone of the published site. `CHANGED` holds the changed files alone, each at its path in the site, for example
`about/about.html`. `deleted.txt` names the files that go, one on each line; leave the option out when none goes. The command
changes neither folder. It lays one over the other in a scratch folder, opens the pages that changed and the pages that use a
changed shared file, and always Home, About and the site map.

It prints at most fifteen lines.

- The first line says `PASS` or `FAIL`. Publish on `PASS` alone. Exit status 0 is a pass, 1 is a fault of the site, 2 means that
  the test itself could not run.
- Each line after `FAIL` is one fault: the page, the width, the browser, and what a visitor would see.
- All faults, with pictures, are in `artifacts/test-results/site/`.

When the site changed on purpose, some lines tell what a reader sees now and what was there before: `now opens "A Likely Story" (was:
opens "Who Learns Faster, a Toddler or a Chatbot?")`. Ask the person who made the change. If all of it is meant, one more command makes
the new recording of the changed pages. It prints every outcome that changes, in full, which is the list of what the publish changes
for a reader:

    python3 tools/test.py site-prepublish --base CLONE --overlay CHANGED --deleted deleted.txt --accept

It writes `Tests/site/outcomes/` and `Tests/site/truth.json`. Give both to this repository with the publish: until then the hourly run
is red. Where a page does not agree with the site's own data, nothing is written and the command ends with status 1. It needs all three
browsers and takes three to eight minutes for one essay. When it was cut off, put `SITE_RESUME=1` before it: finished pages are kept.

TIMES

The same cut for a whole folder of the site, and the whole run:

    python3 tools/test.py site --site FOLDER --pages changed.txt     `changed.txt` holds the changed files, one on each line
    python3 tools/test.py site --site FOLDER                         every page and every test, in three browsers

In `changed.txt` a file that was taken away stands as `D about/old.html`, and a page in which a script changed the menu alone
as `S about/about.html`. A name that is not in the folder, in the wrong case for example, and an empty list stop the run: such a
list would test nothing that changed.

**What the cut is.** `lib/chosen.mjs` holds it.

- Every check of the files, for the whole site: links, lists, facts, the files at the root, heads, private things. Seconds.
- Each changed page at 375 and 1280 points in Safari's engine and in Chrome's: layout, pictures, words out of sight, names,
  contrast, links, script errors, outside requests.
- The changed page's own things to press, once as a phone in Safari's engine and once as a computer in Chrome's.
- Menu, bar and share card on one of the pages. One search. Home, About and the site map as pages, whatever changed.
- When a shared file changed, such as `fonts.css` or `search.js`, every page that uses it is opened.

**What the cut gives up against the whole run,** which GitHub makes within the hour after the publish: Firefox; the width of
768 points, five other window sizes and a phone on its side; the menu on every page, every row of it followed; scripts off; the
mark of the Tab key; the old addresses; the page for a wrong address; the search field's own buttons; Load more; the moving
drawings; ten minutes later and a device set to dark; three of the four searches.

The run ends with one summary. Exit status 0 means that every test ran and found nothing new. A browser that is not
installed is a failure and never a skip.

Each fault names the page, the width, the browser and what a reader would see, and most have a picture in
`artifacts/test-results/site/`.

While you work on one test:

    python3 tools/test.py site --site FOLDER --engines chromium --only site-canon-book
    node Tests/site/run.mjs --site FOLDER --engines chromium --only site-canon-book --page AI-future-canon/ai-future-canon.html --widths 375

## On GitHub

`.github/workflows/site.yml` looks once an hour whether the public website has a new commit. When it has, the workflow
tests every page, with three machines for each browser. When it has not, the run ends in seconds and says so. A red run
means that a reader can see a fault on the published site.

A commit of the website that failed stays red: every later run ends red in seconds, with the same faults, until a newer
commit passes or these tests change. A commit that one run passed and another failed is red as well: one of the two saw a
fault. A run that lost a machine says nothing about the site, so the next hour tries again.

There is one issue, and never a second open one: the first failed run opens it, later runs bring it up to date, also for a
newer commit, and the first commit that passes closes it with a comment. `issue.py` does this, from the default branch alone.

All nine machines of a run test one commit, which the first job picks. A website that is published while a run is under way does
not touch that run, and the next hour takes the commit that is newest then. A push of the tests themselves tests the commit in
`pinned.txt`, so that a new version of the site cannot turn a change of the tests red. When `truth.json` or `known-faults.json`
is brought up to date with the site, write the same commit of the site into `pinned.txt`. A run by hand takes a commit or, when
none is typed, the newest. A commit that was typed never opens or closes the issue.

## What a reader sees after each act: outcomes/

`site-outcomes` does not ask for answers that somebody thought of. It walks through each page as a curious reader and compares what it
sees with a recording of the same walk, made from the site as the owner published it. A wrong result that nobody foresaw is found, as
long as the walk acts on the thing.

- **The walk** (`crawl/walk.mjs`) finds everything that can be pressed, typed in, dragged or pointed at: links, buttons, fields,
  lists, sliders, and whatever a script listens to. It acts on each, on what each opens, and on each again while something new comes, so
  a sequence is walked to its end. A slider goes to every place, by key, by a press on its track and by a drag. Controls that change the
  same part of a page are pressed in every order of two, up to 14 of them. What a page keeps for the reader is looked at after a
  reload. `crawl/pages.mjs` holds the words to type and the whole games to play.
- **Time** stands still between two acts (`crawl/clock.js`): the test lets it run, ends every movement and waits until nothing is on
  its way. Chance is always the same. So the same site gives the same outcomes in every run.
- **An outcome** is written in lines: the words that came or went and where they stand, looks that changed, the file of a picture, the
  shapes of a drawing that moved, what follows by itself and after how long, where a link leads, what would leave the page.
- **The recording** is `outcomes/<page>.json`, one act after another. An act like an earlier one names it and the lines that differ. Where
  a browser or a width shows something else, its lines stand beside. Numbers of places in a drawing may differ by a point.
- **Addresses.** `site-landings` opens every address that a link or the search leads to, and compares the heading and the first words
  where the reader comes out. They stand under `places` in the recording of the page they lead to.
- **Nothing is left out in silence.** `site-reach` fails for a thing that the walk found and could not use. What is left alone has its
  reason in `crawl/pages.mjs`, and each recording counts what was found and used under `reach`. A new control fails with "new control,
  no recording". A new thing to press needs no new test: run the accept step.

A recording cannot know that the site was wrong on the day it was made. These rules need no recording:

- `site-link-words`: the words of a link in a list, card, menu or row against the heading where it leads, and the number of a note
  against the place of its source. Links that differ for a good reason stand in `crawl/honest.json`, each read by a person.
- `site-cross` (`crawl/checks.mjs`), after each act: the open book against `canon-data.json`, the large picture against the gallery's
  list, the state against the list of all fifty, the score against the marked answers, the line and the marker against the page's own
  table, Pangram's dials, the share of the weights, the number of results, the country codes, the title of a card closed and open.
- `site-facts-agree` and `site-facts`, in the files. `truth.json` stays beside the recording: it holds what no file of the site can say
  (`fixed`), and its check of captions, books and laws covers the whole site in a second, also the pages that a publish did not touch.

**What the walk does not see:** the width of 768 points; two presses within a tenth of a second; a second and third visit, beyond the one
reload; another day than 24 December 2026; the printed page; a wrong picture under a right name of a file; three acts that go wrong in one order alone; pinches.
The stats page is walked with a fixed file of numbers (`crawl/stats-data.json`), because its own is new every day.

## The right answers: truth.json

A page cannot say whether its own answer is right: two captions that changed places agree with themselves. So the facts stand
a second time in `truth.json`: which caption belongs to which picture, which story, score and cover to which book, which law to
which state, who wrote which sentence, what each step of an experiment says, the titles, and how many there are of each.

- `site-facts` reads the same facts from the site's files (`lib/facts.mjs`) and compares. A fact that became another fails. A
  longer text that kept most of its words, such as a mended typing mistake, is told and passes. A new picture or book is told
  as not yet reviewed.
- The tests of the interactives then ask the page for what the files say: the open book, the pressed state, the dragged line.
- The part `fixed` is kept by hand: what no file of the site can be asked, such as the domain and who wrote Twain's sentences.

When a caption, a book, a state or a figure changed on purpose:

    node Tests/site/truth.mjs --site FOLDER            prints every fact that differs
    node Tests/site/truth.mjs --site FOLDER --write    writes them

Read each line it prints before you write: a line that nobody meant is a fault of the site. Whoever publishes the change does
this in the same publish, before it, and sends `truth.json` to this repository: until then the hourly run is red.

## Words that wait: waiting.json

`site-hidden-text` counts the letters that a page holds and the letters a reader can see. Words that wait for a press, or for
another width of the window, are named in `waiting.json`, each with the test that brings them out. A new answer that opens on a
press needs a row there.

## What is tested

- `files.mjs` and `files-more.mjs` read the files with no browser: links, the search's list, the lists for machines, private
  things, code from other sites, the note for machine readers, one mode for each page, the facts, the files at the root
  (`.nojekyll`, `CNAME`, `robots.txt`, the file for links into the app), titles, cards and structured data, and the sizes of
  the pictures. They also count long dashes. That count never fails.
- `visit.mjs` opens every page at 375, 768 and 1280 points: errors, layout, pictures, names for a screen reader,
  headings, contrast, words out of sight, purple, the way back, and the tab each link opens in. It also tests five more
  window sizes, the mark of the Tab key, ten minutes later, a device set to dark, and every page with scripts off. The layout is measured with `Tests/pages/lib/measure.js`, the same as in the app's page
  checks.
- `shared.mjs` tests what many pages share: the menu, the bar, the share card, the search, the appendix, Load more, the
  old addresses and the page for a wrong address.
- `crawl/` holds the walk, its recording and the rules that go with it.
- `pieces/` holds what a recording cannot tell of one page: fits, fingers, the form, moving drawings.

After every test, whatever it pressed, `run.mjs` reports script errors, lost files and requests to anybody outside
(`site-after-a-press`).

`Tests/REGISTER.json` has a row for each of them, with its widths and browsers: a test that is cut down to fewer stops the run. The rule checker fails when a test has no row or a row has no test.

## When a page changes on purpose, or gains something to press

Run the accept step. A test of its own in `pieces/` is for what a recording cannot hold: whether something fits in the window, a real
finger, the message form, a drawing that moves. Such a test needs a row in `Tests/REGISTER.json` and a planted fault in `plants.py`:

    python3 Tests/site/plants.py --site FOLDER "words of its name"

## Faults that are known

`known-faults.json` holds faults that wait for their cure. Every run prints them, and they do not turn it red. A row stands
for one fault: the same test, page, thing and words, at its widths, in its browsers, and of the same size within a hair. A
fault that grew, moved to another width or has a second one beside it fails. When one is cured the run says so, and its row can
go. The website lives in another repository, so a cure there does not turn these tests red.

A row has `id` (the test), `page`, `key` (copy it from the results file), `widths`, `engines`, `date` (first seen), `says`
(what a reader sees), and `by` when the fault has a size. `within` is for a size that differs from machine to machine, and
`sometimes` says why a fault does not show on every machine. Before a merge, a person reads what the list lets through now:

    python3 Tests/site/known_faults_diff.py origin/main

## What this cannot tell

- The browsers run on Linux. WebKit here is Safari's engine without Safari: no address bar that shrinks, no rubber band
  at the end of a page, no notch, no share sheet, no reader view.
- At phone width WebKit and Chromium get real taps. A finger's drag is real in Chromium alone, for the red line, the marker and
  the gallery. WebKit gets the events of one, and the test asks for the page's rule about scrolling. Pinches are not made.
  Firefox has no phone mode here, so it gets a narrow window and the mouse.
- Whether a caption describes its picture. truth.json and the recording hold the pairs as they stood when a person looked at them.
- The letters are stand-ins with the widths of Apple's letters, not the letters themselves.
- Larger text set on the device, a slow network, a lost connection in the middle of a page, and a real screen reader are
  not tested.
- Whether a drawing or a sentence is good. A person looks at that.
- The two Workers on Cloudflare. The form is tested up to the message it hands over.
