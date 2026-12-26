# The tests of the website

They open a copy of the website the way a reader does: they press, drag, type and scroll, and check what each page then shows. They never
open the live site, and no message leaves. What is tested stands in `Tests/tree/site/`, one file for each area. `Tests/STEWARD.md` says how
a test gets in.

## Before a publish

Install the browsers once, from the top of a fresh clone of this repository (Node 22 and Python 3 must be there):

    cd Tests/pages && npm ci --ignore-scripts --no-audit --no-fund && npx playwright install --with-deps webkit chromium && cd ../..

Then one command for each publish:

    python3 Tests/site/test.py prepublish --base CLONE --overlay CHANGED --deleted deleted.txt

`CLONE` is a clone of the published site. `CHANGED` holds the changed files alone, each at its path in the site. `deleted.txt` names the files
that go, one on each line; leave the option out when none goes. Neither folder is changed. The first line is the answer:

- `PASS`, exit status 0: nothing is broken, and nothing is other for a reader. Publish.
- `READ`, 3: nothing is broken, and the lines below tell what a reader will find changed, with what was there before. Show them to the person
  who made the change. Publish when each line is meant.
- `FAIL`, 1: something is broken. Do not publish. Each line is one fault: the page, what a reader would see, the browser and the width.
- `STOP`, 2: the test itself could not run. The line says why.

What is certainly broken is a `FAIL`: a link or a share button that leads to a wrong place, Menu or Copy link that answers late or wrongly,
a key that does nothing where a press works, letters in a typeface that is not the site's, lines or paragraphs pressed together, a picture
that does not load or stands on its head, a page that a finger cannot scroll, words that a phone does not get. `READ` is for what nobody but a person can
judge: other words, another picture, another order.

After `PASS` or a read `READ`, put the line `Short test: read` into the commit message of the site.

Measured on a machine with two cores: one essay takes 252 seconds, and 184 while the walk of the published page is still kept. A new menu on
all 24 pages takes 356. A publish that changed the canon, the collection and the share card took 702. A Likely Story, the longest essay,
takes about ten minutes.

It runs every check of the files (seconds), and opens only the pages that are other than on the published site, whatever made them so: the
page's own file, a style, a script, a picture. When a script changed the menu on every page, each page is looked at, and one is walked. The
hourly run has the rest: Firefox, the other window sizes, scripts off, the keyboard, the search, the moving drawings.

## On GitHub

`.github/workflows/site.yml` looks once an hour whether the public site has a new commit, and tests every page of it on five machines. A
commit that changed `stats/data.json` alone starts nothing. A visit that gets no answer from the page is made
once more, and the summary names it: 1 of about 1,300 visits on 26 December 2026. There is one issue and never a second: a failed run opens it, later runs bring
it up to date, a pass closes it. A push of the tests themselves tests the commit of the site that stands in `pinned.txt`.

    python3 Tests/site/test.py whole --site FOLDER                    every page and every test, here
    node Tests/site/run.mjs --site FOLDER --only site-form --engines chromium       while you work on one test

## No recording is kept

A change of the site is judged against the site as it was, and not against files in this repository.

1. The walk (`crawl/walk.mjs`) finds everything on a page that can be pressed, typed in, dragged or pointed at, uses each, and writes down what
   the page then shows. It walks each page twice: in Chrome's engine as a computer (1280), and in Safari's as a phone (375).
2. Time stands still between two acts, and chance is always the same (`crawl/clock.js`), so the same page gives the same lines.
3. Before a publish the short test walks a changed page as published and as it will be. The lines that differ are the list to read.
4. The hourly run does the same with the last commit that passed and the newest one.
5. Nothing can tell a wrong result from a change that is meant, but a person. So the list needs a reader. "Short test: read" in the
   commit message says that it had one.
6. When a publish has no such line and something is other for a reader, the hourly run is red, and the issue holds the list.
7. To clear it, read the list, then start the workflow by hand with `read` set to `yes`, or publish the cure.
8. So a normal publish is never red for being new, and one that skipped the short test cannot pass unseen.
9. Nothing has to be updated after a publish: the published site is the next yardstick.
10. Finished walks are kept in a cache under a sum of all that the page uses. When the cache is gone they are made again.

A fault that stood on the site before is the same in both walks. These rules need no yardstick: the words of a link against its place
(`site-link-words`), what a press shows against the site's own data (`site-cross`, in `crawl/checks.mjs`), the place where a link comes out
(`site-landings`), a control that cannot be used (`site-reach`), a key or a button that is dead (`site-cross`, in `crawl/walk.mjs`), a word that no act brings out (`site-hidden-text`), and a box that does not
fit (`site-fits`).

Two walks of the same page on two machines are not always alike: 5 of 7,383 acts differed over three runs, on the law's map in Safari's engine
and in the gallery's zoom. So a page that changed can show such a line among its changes. A page that did not change is not compared.

**What a green run does not tell.** Two presses within a tenth of a second; a third visit; another day than 24 December 2026; the printed
page; text at 200 percent; pinches; a wrong picture under the right name of a file; three acts that go wrong in one order alone; a fault of
logic in Firefox alone; words that a window of 768 points alone shows wrong; the Workers as deployed; real Safari on a real iPhone.

## Where things are

- `test.py` is the command, `run.mjs` runs the tests in the browsers, `issue.py` keeps the issue. `test_own.py` tests the first and the last.
- `files.mjs`, `files-more.mjs`: checks of the files, with no browser. `visit.mjs`: what holds for every page. `shared.mjs`: the keyboard, the
  bar, the search. `pieces.mjs`: acts that the walk cannot make, such as a finger's drag.
- `crawl/`: the walk. `clock.js`, `eyes.js` and `diff.js` run in the page. `pages.mjs` holds what the walk must be told of a page: words to type,
  games to play, what is left alone and why. `compare.mjs` puts two walks side by side.
- `known-faults.json`: broken rules that the owner knows of, one row for one cause. They are printed and do not fail. One more of the same kind
  or a larger one is new. Never a row for what an act shows. `lib/known.mjs` explains the fields.
- `crawl/honest.json`: links whose words and place differ for a good reason, each read by a person. `fixed.json`: what no file of the site can
  be asked, such as its domain and who wrote Twain's sentences.
- `plants.py`: faults planted one at a time in a scratch copy, and whether each gives `FAIL`, `READ` or nothing. Run those of a test after you
  change it. All of them on GitHub: `gh workflow run site.yml --ref BRANCH -f plants=yes`, about 20 minutes on ten machines.
- `fixed.json` also names the site's typefaces, the services of the share card, and the pages that have no menu or no share card.

**A new interactive needs no test.** The walk finds it, and the short test tells what it shows. When the page's own data can say what is
right, add a rule to `crawl/checks.mjs`. A test of its own is for an act that the walk cannot make.

Each test names where it runs with `on: ['chromium 1280', 'webkit 375']`: the fewest places that can show its faults, never a grid.
