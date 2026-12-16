# Step 6 tester "webkit": Part I, the reader in WebKit

Status: in progress

- Tester: webkit (9 of 9). Branch: `step6/test-webkit`, cut from `origin/main` at a7b615f.
- Runs: run-1 (run 49723764893, commit 409aeac on main a7b615f): Linux jobs read; its macOS job is still queued.
  run-2: pushed with this commit (Linux only).
- How the evidence is read: Playwright WebKit cannot be installed in this workspace (the browser download is refused,
  final), so the sweep runs on GitHub Actions: Linux jobs (ubuntu-24.04) and one macOS job (runner `xcode-27`) to confirm
  anything about text that does not fit (brief 4.5). Pictures are pushed by the jobs to the orphan branch
  `step6/shots-webkit` (`run-<n>/linux/`, `run-<n>/mac/`), fetched here with git and opened; data and logs go to this
  branch under `Testing/webkit-data/run-<n>/`. Every verdict about what the screen shows cites a picture on the shots
  branch.
- Pages: only from `Pages/` through `Pages/manifest.json` (brief 4.7). The scripts refuse every request that is not in
  the bundle and log it; the runners also point the live site and the counter at 127.0.0.1.

## What changed in the scripts (kit `sweep-scripts/` and step 4's drivers, now `.github/step6-webkit/`)

The kit's scripts read `Contract/reader.js` and `Contract/reader.css` from the checkout, so the layer's own text is
always main's. What had to change is how the scripts model the way main injects that layer:

1. Bundle only. Step 4 fell back to a copy of the site for a file not in the bundle; now such a request is refused and
   logged (`notBundled`), online and offline alike. No site checkout at all.
2. The experiment style: main moved the stray `// 44 points` note out of the CSS string (S4-webkit-01) and changed
   `.am-belongs a` to a 44-point target (`display: inline-block; padding: 12px 0; margin: -12px 0`). The scripts read
   the literals out of `SiteWebView.swift` in order, and the self-test on main gives the full rule list, the margin rule
   included.
3. The visit label script the app now adds to every page in the page's own world (`window.goatcounter.referrer`,
   `no_onload` true: counting off) is added at document start.
4. Escape: main's reader.js has `window.__amEscape()` (the app's own key command asks the page first) and a capture
   listener that keeps Escape from posting `key: escape` while a pop-up is open. special.mjs now tests three cases: the
   key in the page with the pop-up open, the app's key command (`__amEscape`) with the pop-up open, and both with no
   pop-up open.
5. The pages and their chapter counts come from `Starter/app.json` on main (step 4 had them typed in; 2b, 3, 4, 5, 8, 9,
   10 have other chapter counts now). The search index is `Starter/search-index.json`.
6. The Canon pop-up is run at all 34 sizes and all three text sizes (step 4: 12 sizes, two text sizes), with a measure of
   any part of a verdict card that runs past the card.
7. Search landings are read at 0.3 s, 2 s and 6.5 s after the find (brief 3.10: the line stays in view while pictures
   load), and the tint's colour is recorded.
8. The sideways pan in the sweep is measured with scrollTo(left 400) (step 4's run 3 way), not a wheel.
9. probe.mjs and evidence.mjs can render the plain page (no reader layer) at a larger text by growing only its root font
   size, as the reader's setRoot does, so a cut edge can be put down to the page or to the reader.
10. New: fonts.mjs (which fonts this WebKit has), publish.py and push.sh (pictures to the shots branch, data here), a
    check of brief 3.13 in verify.mjs (privacy section, the toddler essay's chapter 2 title, frames on page 5's figures).
11. Run 2: searchall.mjs checks every line of the search index (7,168) against reader.js find's own matching, read out
    of main's reader.js (its BLOCKS list is taken from the file), and says which lines would land on nothing. The
    search link model now sits in searchfrag.mjs, shared by searchland.mjs and searchall.mjs.
12. Run 2: rotate.mjs can start from several places on a page (FRACS) and logs the reader's own `place` message before
    and after each turn; evidence.mjs can log a measure beside a picture (what runs past a box, and the box).

Not changed, and so still modelled as yesterday: bar heights and safe areas per size (config.mjs), a turn as a viewport
resize plus an `insets` message, the search link as SearchEngine (rule 11) and SearchView.openPage build it, and
SiteWebView.restore's words for reader.js find (read on main a7b615f for this: unchanged from the kit's model). The app runs reader.js in its own content world "am"; Playwright runs it in the page's
world. That changes nothing the sweep measures (both share the DOM and its events).

## Verdicts

(rows follow after the first run is read)

## Could not be tested, and why

(after the first run)
