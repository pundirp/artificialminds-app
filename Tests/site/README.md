# The tests of the website

These tests open the website the way a reader does. They press, drag, type and scroll, and they check that each page
then shows what it promises. They read a copy of the site from a folder. They never open the live site, and the message
form's address is answered inside the test, so no message leaves.

## Before a publish

Install the browser tools once:

    cd Tests/pages && npm ci && npx playwright install --with-deps webkit chromium firefox

Then, from the top of this repository:

    python3 tools/test.py site --site FOLDER --pages changed.txt     the changed pages, in Safari's engine and Chrome's
    python3 tools/test.py site --site FOLDER                         every page, in those two and in Firefox

`FOLDER` is the folder that goes to GitHub: the one with `index.html` in it. `changed.txt` holds the changed files, one
on each line, written from that folder: `about/about.html`. Home, About and the site map are always added:
their layout, links, menu and search are tested each time, and their own parts, such as the form, when they changed. When a
picture or a data file is in the list, the pages that name it are tested. The links, the lists (`sitemap.xml`,
`feed.xml`, `llms.txt`) and the search's list are always checked for the whole site, because a change on one page can
break a link on another. When the menu, the bar, `fonts.css` or `search.js` changed, run every page.

The run ends with one summary. Exit status 0 means that every test ran and found nothing new. A browser that is not
installed is a failure and never a skip.

Each fault names the page, the width, the browser and what a reader would see, and most have a picture in
`artifacts/test-results/site/`.

While you work on one test:

    python3 tools/test.py site --site FOLDER --engines chromium --only site-canon-book
    node Tests/site/run.mjs --site FOLDER --engines chromium --only site-canon-book --page AI-future-canon/ai-future-canon.html --widths 375

## On GitHub

`.github/workflows/site.yml` looks once an hour whether the public website has a new commit. When it has, the workflow
tests every page, with two machines for each browser. When it has not, the run ends in seconds and says so. A red run
means that a reader can see a fault on the published site.

A commit of the website that failed stays red: every later run ends red in seconds, with the same faults, until a newer
commit passes. A failed run also opens an issue in this repository, one for each commit of the website, or brings it up
to date. When these tests change, for example because a fault went into `known-faults.json`, the commit is tested again.
A run that lost a machine says nothing about the site, so the next hour tries again. The issue is not closed by itself. Somebody who doubts a red result can start the
workflow by hand: that run always tests the commit again.

## What is tested

- `files.mjs` reads the files with no browser: links, the search's list, the lists for machines, private addresses, code
  from other sites, the note for machine readers, one mode for each page. It also counts long dashes. That count never
  fails.
- `visit.mjs` opens every page at 375, 768 and 1280 points: errors, layout, pictures, names for a screen reader,
  headings, contrast, purple, the way back, and the tab each link opens in. It also tests the mark of the Tab key, and
  every page with scripts off. The layout is measured with `Tests/pages/lib/measure.js`, the same as in the app's page
  checks.
- `shared.mjs` tests what many pages share: the menu, the bar, the share card, the search, the appendix, Load more, the
  old addresses and the page for a wrong address.
- `pieces/` holds a test for each thing a reader can press on one page.

`Tests/REGISTER.json` has a row for each of them. The rule checker fails when a test has no row or a row has no test.

## When a page gains something to press

The test `site-controls-known` fails and names the new control. Then:

1. Open the file in `pieces/` for that page, or start one. All files there are read.
2. Write the test. It does what the page's own sentence tells the reader to do, then looks at what the page shows.

       test('site-new-thing', { pages: ['folder/page.html'], covers: ['#thing button'] }, async (t) => {
         await t.open();
         await t.orientation('#thing .orient', '#thing button', /Press the button/);
         await t.press('#thing button');
         await t.expect(await t.sees('#thing .answer'), 'the button was pressed and no answer shows');
         t.did();
       });

   `covers` names the controls that the test presses. The words in `expect` are what a reader would see when it goes
   wrong. `t.did()` says that the test looked at something. A test that never says so fails.
3. Add a row to `Tests/REGISTER.json`: kind `site`, levels `site-quick` and `site-full`, and `tests` with the file and the
   name: `Tests/site/pieces/file.mjs#site-new-thing`.
4. Break the page in a copy of the site and see the test fail with clear words.

## When a page changes on purpose

A test holds the words and the steps of its page. When a button gets a new name or a game gets a new step, the test
fails, and it should. Change the test on the same day as the page. This happened on the first day: the mirror search
gained a question while these tests were being written, and three tests named it within the hour.

## Faults that are known

`known-faults.json` holds faults that wait for their cure. Every run prints them, and they do not turn it red. A larger
one, or the same one at another width or in another browser, does. When one is cured the run says so, and its row can go.
The website lives in another repository, so a cure there does not turn these tests red.

A row has `id` (the test), `page`, `key` (copy it from the results file), `widths`, `engines`, `date`, `says`, and `by`
when the fault has a size.

## What this cannot tell

- The browsers run on Linux. WebKit here is Safari's engine without Safari: no address bar that shrinks, no rubber band
  at the end of a page, no notch, no share sheet, no reader view.
- At phone width WebKit and Chromium get real taps. Pinches, swipes and drags by finger are not made. Drags are made
  with the mouse. Firefox has no phone mode here, so it gets a narrow window and the mouse.
- The letters are stand-ins with the widths of Apple's letters, not the letters themselves.
- Larger text set on the device, a slow network, a lost connection in the middle of a page, and a real screen reader are
  not tested.
- Whether a drawing or a sentence is good. A person looks at that.
- The two Workers on Cloudflare. The form is tested up to the message it hands over.
