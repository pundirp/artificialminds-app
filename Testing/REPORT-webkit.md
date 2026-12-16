# Step 6 tester "webkit": Part I, the reader in WebKit

Status: final

- Tester: webkit (9 of 9). Branch: `step6/test-webkit`, cut from `origin/main` at a7b615f.
- Runs (all on main a7b615f; main did not move during the work):
  - run-1: run 49723764893, commit 409aeac. Linux jobs and the macOS job (runner xcode-27, Playwright WebKit on macOS
    with Iowan Old Style).
  - run-2: run 49727744117, commit de2ec3f. Linux; the "turns" job failed before any test (apt could not read a
    third-party package source, HTTP 403: HARNESS), every other job ran.
  - run-3 (last): run 49730284202, commit a3d875b. Linux, every job.
- Deviation from the runner gate: run-1's commit message held the text that switches the macOS job on, so its one macOS
  job was queued while the gate showed 4 macOS step6 jobs active (MAX 3). It waited in the queue and ran 05:40 to about
  06:00 UTC. No other macOS job was started; the gate stayed closed (6 active) when a second macOS confirmation was
  considered, so none was made.
- Fonts: Linux WebKit has none of the pages' serif faces (Iowan Old Style, Palatino, Georgia); its fallback serif sets
  the same sample 14% wider than macOS (824 against 724). Every cut-text finding was checked on the macOS job; findings
  seen only on Linux are marked LINUX ONLY.
- Pictures: `step6/shots-webkit:<run>/<linux|mac>/...`. Data and logs: `Testing/webkit-data/<run>/<linux|mac>/` on this
  branch. Text sizes: xs = 14/17, d = default, xxxl = 1.35 (the app's largest, no piece sets textMax).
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

Counts (HARNESS rows left out): STOP 0, FIX 2, POLISH 13, OK 23, NOT TESTED 4. All rows on main a7b615f.

### Yesterday's rows (REPORT-webkit.md of step 4 and WEBKIT-SWEEP-4.txt)

| Row | Device | Text | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| D2-02 | p320 | xxxl | Open 7, the small cards | Cover above the words | As expected. | runs 1-3 | OK | | run-1/linux/evidence/D2-02_7_cards_p320_xxxl.jpg |
| D2-03 | p320 | xxxl | Open 9, the Contents cards | Picture above, words full width of the card | As expected in the reader. The plain page at the same text breaks the card (picture beside, words cut at the screen); the reader fixes it. The 112 pt left margin is the Contents numeral column, the same on the plain page. | runs 1-3 | OK | | run-2/linux/evidence/D2-03_9_cards_p320_xxxl.jpg and __web.jpg |
| D2-05 | i1024, c1366 | xxxl | Open 5, the clipping sheet | Sheet whole, no squeezed column | One column, words whole inside the torn edge, on Linux and macOS. | runs 1-3, mac | OK (fixed) | | run-1/linux/evidence/D2-05_5_clip_i1024_xxxl.jpg; run-1/mac/evidence/D2-05_5_clip_i1024_xxxl.jpg |
| D2-08 | p390 to l844 to p390 | d | Open 2a, scroll by wheel to 42% of the page ("Do them in this order if possible"), turn to landscape, turn back | The same paragraph at the reading line | Lands at the essay's title in landscape and stays there on turning back. The reader posted no `place` for that spot before the turn, so the place is worked out after the width changed. From 20, 30, 50, 60 and 70% of 2a, and on 7 and 9 from six places each, the paragraph stays in view (7's card grid moves by one card, still in view). iPad turn, Contents column and fold keep the place on 2a. | 2 of 2 runs (1 and 3) at that place; 0 of 4 other places | FIX (still, narrower) | APP | run-3/linux/rotate/2a__phone-turn__1.jpg, __2.jpg (title after the turn); run-3/linux/rotate/2a__phone-turn__60__2.jpg (held); log turns: `S6W rotate 2a 0.42 phone-turn MOVED ... kept:-` |
| D2-10/N3-03 | p393, c1024 | d | 104 search lines per width, spread over every page | The line marked and in view | 173 of 208 landings (run 1) passed the check: marked and in view at 0.3, 2 and 6.5 s; none was lost while pictures loaded. The other 35, by their pictures: marked and in view but missed by the check (HARNESS), one-word lines (N4-04), 7's clamped synopsis (S6-webkit-03), a link inside 7's closed pop-up ("Find on Amazon"), and lines that land on nothing (S6-webkit-01). | runs 1-3 | POLISH (still, smaller) | APP | data-search-p393.json, data-search-c1024.json (run-3) |
| D2-12 | c820, l568 | xxxl | Open Human or Machine | No button past the edge | Nothing past the edge, no pan (by measure). Cards are mirrored in Linux WebKit (D-F02), so not judged by eye. | runs 1-3 | OK (by measure) | | data-probe-b.json; run-1/linux/evidence/D2-12_hm_c820_xxxl.jpg |
| D2-13 | p390 | d | Scroll to the end of 3 | No lone hairline at the end | Still ends on a lone rule. The plain page has "Artificial Minds, the main site" and "Share this article" under that rule; the reader hides the two links and leaves the rule. Smallest fix: hide the rule with the links. | runs 1-3 | POLISH (still) | APP | run-2/linux/evidence/D2-13_3_end_p390_d.jpg and __web.jpg |
| N3-01 | i1024 | d | Open the Grammar Trap | Title on one line | On one line. | runs 1-3 | OK | | run-1/linux/evidence/N3-01_gt_i1024_d.jpg |
| N3-02 | i1133, c1133 | all | 9's pinned cards | Card fits | No overflow or off-screen row (by measure). | runs 1-3 | OK (by measure) | | summary.txt |
| N3-04 | 34 sizes | xs, d, xxxl | Open a book pop-up on 7 | Close clear of the bar, works | Clear of the bar and works everywhere, also while the pop-up scrolls. It is 29 to 37 pt on phones at xs and d (36 on macOS at d), 48 to 54 at xxxl. | runs 1-3, mac | POLISH (still, 44 pt) | PAGE (the pop-up's own Close) | data-special.json ("close") |
| N3-05 | p320, p390, c820, i1024 | d, xxxl | The experiments' companion link | 44 pt target | The link's box is 58 to 76 pt high. | runs 1-3 | OK (fixed) | | data-special.json ("belongs") |
| D-F01 | 34 sizes | xs, d, xxxl | Open 6a at the top | Title clear of the bar | 0 cut, 0 under the bar at every size and text size, Linux and macOS. | runs 1-3, mac | OK (fixed) | | run-1/linux/evidence/D-F01_6a_top_p320_d.jpg, _p320_xxxl.jpg, _l667_d.jpg, _duoCL_d.jpg; verify.log f01 |
| D-F02 | c820 | xxxl | Open c03 | Cards readable | Linux WebKit mirrors the cards (plain page too). Not run on macOS. | | NOT TESTED | | run-1/linux/evidence/D2-12_hm_c820_xxxl.jpg |
| D-F06 | p393, c1024, all lines | d | Search landings | Never a whole section marked | No section or column marked. A line in a caption that is not a block marks its figure (6b "Llama 3.1 has no position table", 6a's cast card facts). | runs 1-3 | OK | | run-1/linux/search/6b__p393__67.jpg |
| D-F07 | 34 sizes | xs, d, xxxl | Wide content | No page pan | scrollTo(left 400) leaves scrollX at 0 in every reader state (612 per run) and in 288 probed states on Linux and 288 on macOS. The plain page pans at xxxl on 2b, 3, 4, 5, 6a, 6b, 7, 10; the reader holds all of them. | runs 1-3, mac | OK | | sweep logs; data-probe-a.json, data-probe-b.json, data-probe-mac.json |
| D-F10 | all | 1 to 1.35 | Text follows the reader's size | | Still fixed in px on 5 (23 kinds), 7 (10), 6b (2), 4 (1). | runs 1-3 | POLISH (still) | PAGE | data-textscale.json |
| D-F12 | all | all | Tap targets | 44 pt | The site's own small controls (55 kinds), and N3-04. | runs 1-3 | POLISH (still) | PAGE | summary.txt ("tap-small") |
| D-F13 | | | app.json on the site | | Nothing changed to check. | | NOT TESTED | | |
| D-P01 | p390 | d | 7's companion line | | Where it was (below the counts, y 729). | runs 1-3 | POLISH (still) | APP | run-1/linux/evidence/D-P01_7_top_p390_d.jpg |
| D-P02 | all | d | Experiments' first gap | | Unchanged; the same gap on the plain page (where-the-light-begins 81 to 112 pt above the stage). | runs 1-3 | POLISH (still) | PAGE | run-2/linux/evidence/S4-01_light_top_p390_d.jpg and __web.jpg |
| D-P05 | 7 | | href="#" | | Still there, harmless. | | OK | | |
| D-P07 | 3 | all | SVG labels grow with the text | | Still do not grow. | runs 1-3 | POLISH (still) | PAGE | |
| N4-01 | p390, i1024 | d | Every page with the bundle only, to the end | Every picture loads | 18 pages: 0 files outside the bundle, 0 broken pictures, no console or page errors. The only request refused is the pages' own counter script (S6-webkit-06). | runs 1-3 | OK | | offline.log |
| N4-02 | 34 sizes | xxxl | Wide boxes | No pan, nothing cut | No pan. 4's paper sheets whole in the pictures (Linux) and 0 cut on macOS. What remains on Linux: S6-webkit-02. | runs 1-3, mac | OK | | run-1/linux/evidence/N4-02_4_paper_i1024_xxxl.jpg, N4-02_4_aside_p390_xxxl.jpg; data-probe-mac.json |
| N4-03 | p393 | d | 2a's lines | Not a whole section marked | All 387 of 2a's lines find a block of their own (by measure). | runs 2-3 | OK | | data-searchall-p393.json |
| N4-04 | p393, c1024 | d | One-word lines ("brain", "Pundir", 6b's "Parameters") | | "brain" and "Pundir" open at the top with nothing marked (by design: one word, no block named). "Parameters" lands on the glossary's "Matrix" entry (the first block in the glossary holding the word), not on its own entry. | runs 1-3 | POLISH (still) | APP | run-1/linux/search/6b__p393__337.jpg |
| NEW-fig9 | 14 sizes | d, xxxl | 3, Figure 9 | Whole | Whole, inside the column, loaded, in all 28 states, Linux and macOS. | runs 1-3, mac | OK | | data-special.json ("fig9") |
| NEW-canon | 34 sizes | xs, d, xxxl | 7, a book pop-up, the verdicts, Close, Escape, a tap outside | Cards with portraits, offline too; Close works; Escape closes | All 102 states: portraits loaded, no part of a card past the card or the screen, Close clear of the bar and works, a tap outside closes, the dialog's end above the inset. Offline portraits load (p390, i1024). macOS d and xxxl the same. | runs 1-3, mac | OK (fixed) | | run-1/linux/sheets/canon-verdicts__1.jpg to __9.jpg; run-1/mac/sheets/canon-verdicts__7.jpg |
| NT-canon | as above | | Escape | Closes, does not go Back | The key in the page closes the pop-up and posts nothing; `__amEscape()` (the app's key command) answers true and closes it; with no pop-up it answers false and the key posts `key:escape`. Same on macOS. | runs 1-3, mac | OK (fixed) | | data-special.json ("am", "escMsgs") |
| S4-webkit-01 | all | d, xxxl | Experiments' companion line | Space below it | 12.5 to 17 pt below it (mirror search 13 pt to the next line). | runs 1-3 | OK (fixed) | | run-2/linux/evidence/S4-01_mirror_top_p390_d.jpg |
| S4-webkit-02 | 34 sizes | | Escape in a book pop-up | Closes only | See NT-canon. | runs 1-3, mac | OK (fixed) | | data-special.json |
| S4-webkit-03 | 34 sizes | xs, d, xxxl | Verdict cards at the largest text | Whole | Whole everywhere (p320, m320, l852, c1024 included), Linux and macOS. | runs 1-3, mac | OK (fixed) | | run-1/linux/sheets/canon-verdicts__1.jpg, __7.jpg; run-1/mac/sheets/canon-verdicts__7.jpg |
| S4-webkit-04 | p320, m320, m375 | xxxl | 6b, "GPT-2 small, as downloaded" | Labels whole | macOS: every label whole, "everything else" on screen and clear of "position table". Linux: the "attention" tile still cuts its last line ("23%"), the same on the plain page (font width). | runs 1-3, mac | OK (fixed); the cut line LINUX ONLY | | run-1/mac/evidence/S4-04_6b_pm_p320_xxxl.jpg and __web.jpg; run-2/linux/evidence/S4-04_6b_pm_m320_xxxl.jpg |
| S4-webkit-05 | foldP | xxxl | 7, the small cards | Year whole | macOS and Linux: the year does not fit beside "nonfiction" and runs about 22 pt past the card on the plain page; the reader turns two of the first six years into 6 pt scrollers, so "2022" shows as "2" (Linux) or not at all (macOS), and the others run over the card's edge. Page fix: let `.mini-top` wrap. | runs 1-3, mac | POLISH (still) | PAGE (the reader's wide-box rule makes it worse) | run-1/mac/evidence/S4-05_7_year_foldP_xxxl.jpg and __web.jpg; evidence-b.log measure (runs 2, 3) |
| S4-webkit-06 | c744, c820 d; c1024, foldP, l852 xxxl | d, xxxl | 3, Figure 1, stage 3's title | Inside the figure | Linux: runs past the card and the screen edge, the same on the plain page. macOS: 0 cut at every probed state (by measure). | runs 1-3, mac | OK on macOS; LINUX ONLY | | data-probe-mac.json; run-1/linux/evidence/S4-06_3_spine_c744_d.jpg and __web.jpg |
| S4-webkit-07 | | | reader.js | | The "From the essay" line still carries the comment `/* draft words */`. | | POLISH (still) | APP | Contract/reader.js line 497 |

### New rows

| Row | Device | Text | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| S6-webkit-01 | p393 (measure), p393 and c1024 (pictures) | d | Open a search line whose words reader.js find cannot land on | The line in view and marked (brief 3.10) | The essay opens at its top with nothing marked, for 311 of the index's 6,584 lines on essays and About (4.7%). 2b: 199 lines of the state-by-state notes; the first block holding the words is a hidden copy inside the map figure (`p.r-fig-text`), not the visible entry under "All 50 states, in a list". 4: 79 lines of the quiz answers and rewrites, hidden until the reader presses. 6a: 26 lines whose words sit in elements outside reader.js's block list (the witness placards `div.placard`, the cast cards' facts, the "Chapter one" eyebrows). 7: 4, 10: 3. Smallest fix in reader.js find: pass over a block with no box (or use its nearest shown ancestor), and when no block holds the words, land on the innermost shown element that does. | runs 1-3 (pictures), runs 2-3 (measure, identical counts) | FIX | APP | run-1/linux/search/6a__p393__94.jpg, 6a__c1024__126.jpg, 2b__p393__128.jpg; run-3/linux/search/2b__p393__128.jpg; data-searchall-p393.json (runs 2, 3) |
| S6-webkit-02 | p320 | xxxl | 4, "Run Pangram on both passages" and "Sample rates for a made-up AI detector" | Button and table whole | The reader puts both in boxes that scroll sideways: the "Run Pangram" button spans 211 to 358 in a box ending at 286, the table's "not flagged" column 261 to 381 in a box ending at 304. Reachable by a sideways swipe in the box; on the plain page both run past the screen. Not checked on macOS (gate closed). | runs 2-3 | POLISH | PAGE | run-2/linux/evidence/N4-pangram_4_p320_xxxl.jpg, N4-ratefig0_4_p320_xxxl.jpg and __web.jpg; evidence-b.log measure. LINUX ONLY (not run on macOS) |
| S6-webkit-03 | p393, c1024 | d | Search "Mitchell doubts the hype and the doom in equal measure." | The line in view | The card's synopsis is marked and in view, but the line itself is in the part the page's three-line clamp hides. | runs 1-3 | POLISH | PAGE (clamp), APP (find could open it) | run-1/linux/search/7__p393__217.jpg |
| S6-webkit-04 | p390 | d | Brief 3.13: "A Talking Machine of Your Own" lost the thin grey frames around nine figures | | Four figures on 5 still draw a thin frame on the figure itself (fig-stages, fig-human-feedback, fig-ai-feedback, fig-checkable). Which nine are meant cannot be told from here. | | NOT TESTED | | run-2/linux/evidence/313_5_stages_p390_d.jpg, 313_5_checkable_p390_d.jpg; verify.log c13 |
| S6-webkit-05 | p390, p393, c1024 | d | Brief 3.13: privacy section, toddler chapter 2, four essays at enlarged text and narrowest width | | Privacy has "The app for iPhone and iPad". 3's second chapter is "45 million words against 11.7 trillion". 6a, 5, 6b hold at p320/m320 xxxl on macOS (6b's tile LINUX ONLY, S4-webkit-04); 7 holds at p320 (D2-02), its foldP xxxl year is S4-webkit-05. | runs 1-3, mac | OK | | verify.log c13; run-1/linux/evidence/top_privacy_p390_d.jpg |
| S6-webkit-06 | all | | Brief 3.11: no request except artificial-minds.org | | Every page asks for `https://gc.zgo.at/count.js`; the scripts refuse it, so the page model cannot say whether the app lets it out (the app's own blocking is not modelled in Playwright). | runs 1-3 | NOT TESTED | | offline.log ("blocked") |

HARNESS (not counted): 12 Canon states where the page y differs after Close (Playwright's click scrolls the page first);
9 search lines marked and in view that the check called unmarked (the sentence starts past the first 300 characters of
the marked block, or a small-caps label splits it); 9's iPad turn where the reading line falls on an empty figure block;
run-2's failed "turns" job (apt, HTTP 403).

## First ten minutes

Of the two FIX rows, the owner is unlikely to meet either in a first ten minutes of reading: D2-08 needs a turn at one
spot of 2a, and S6-webkit-01 a search for a line in 2b's state notes, 4's hidden answers or 6a's placards. Count: 0.

## Could not be tested, and why

- The app itself (WKWebView, its content world, its key command, its content rules): this part models the reader in
  Playwright WebKit with main's reader.js and reader.css; Playwright cannot be installed in this workspace (download
  refused, final), so all runs are on GitHub Actions.
- A second macOS confirmation (for S6-webkit-02 and S4-webkit-05's measure): the runner gate stayed closed.
- D-F02 (mirrored cards) and judging c03's buttons by eye: Linux WebKit draws them mirrored; not on the macOS job.
- Whether the counter script request leaves the app (S6-webkit-06).
- Which nine figures of 5 lost their frames (S6-webkit-04).
