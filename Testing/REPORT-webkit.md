# Step 4 blind test: family "webkit" (Playwright WebKit sweep of the reader)

Status: final

- Family: webkit. Devices: none. Playwright 1.66.0 WebKit on Linux (GitHub runner ubuntu-24.04) models the reader at 34
  sizes: phones (320 to 440 wide, portrait and landscape), the Duo, a fold, iPads with and without the Contents column, and
  iPad multitasking widths. Text at the smallest (xs), default (d) and largest (xxxl, factor 1.35) sizes.
- `main` tested: 94e6b4282a4aaa40277f8a23270d40b3fd62df5e (every run).
- Site copy: pundirp/artificialminds at b0ae0abc6aa3ebd22c55963685261a8dc32f68a4.
- Runs (3 of the 5 allowed; each job under 60 minutes):
  - 1: 49464294998 (branch 53a5ee4), the whole sweep. All jobs green, but its artifacts could not be fetched here (the
    workspace's proxy refuses the artifact storage host), so only its log tails were read.
  - 2: 49467149696 (branch 3f3044c), the whole sweep again: 612 loads (18 pages x 34 sizes x 3 text sizes), the Canon
    pop-up, Figure 9, the experiments, the clip box, offline, verify, 208 search landings, width changes, squeezed text,
    Contents jumps, text scale. A last job commits a small copy of the results to this branch: `Testing/webkit-data/`.
  - 3: 49471221175 (branch 1d7eab3), a follow-up: 25 evidence pictures, an edge and pan probe of 124 states, the width
    changes again (see "Changes to the scripts"), Contents jumps on 10, and the 2a and 7 search lines D4 named. Results:
    `Testing/webkit-data-3/`.
- How the reader is modelled: `Contract/reader.js` and the chrome CSS and JS from `App/Reader/SiteWebView.swift` are put in
  each page; the app's messages (env, text, insets, find, goto) are sent through `window.__amReceive`; the page's messages
  are caught by a stand-in `webkit.messageHandlers.am`. Experiments get the experiment style string from SiteWebView.swift.
  Pages come from `Pages/` through `Pages/manifest.json`. Every other host is refused in the scripts, and the job also
  points artificial-minds.org and the counter's hosts at 127.0.0.1: no page reached the live site or the counter.
- Counts (37 rows): 0 STOP, 9 FIX (D2-05, D2-08, D-F01, NEW-canon, NT-canon, S4-webkit-01 to -04; NT-canon repeats
  S4-webkit-02), 13 POLISH, 13 OK, 2 NOT TESTED. Evidence paths below are relative to `Testing/`.

## Verdicts

Devices are written as in the kit: p = phone portrait, l = phone landscape, duoC/duoCL = Duo, foldP/foldL = fold,
i = iPad, c = iPad beside Contents, m = iPad multitasking; then the text size.

### Rows from WEBKIT-SWEEP-4

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| D2-02 | p320, p390 xxxl | Open 7, the cards at the largest text | Cover above the words, no title broken into letters | As expected; narrow.mjs finds nothing on 7. | OK (gone) | webkit-data-3/evidence/ev_7_cards_p320_xxxl.jpg |
| D2-03 | p320 xxxl | Open 9, the cards | Picture above, words full width | As expected. | OK (gone) | webkit-data-3/evidence/ev_9_cards_p320_xxxl.jpg |
| D2-05 | i1024, i1133, i1180, c1366 xxxl | Open 5, scroll to the clipping sheet | Sheet whole, page does not pan | The page no longer pans (the sheet scrolls in its own box). But the sheet's right column is squeezed to one word a line and the words run over the paper's torn right edge ("Rosenblatt", "psychologist", "Aeronautical"). | FIX | evidence/webkit/D2-05_5_clip_i1024_xxxl.jpg |
| D2-08 | p390/l844, i1024/i1366, c1024/i1024, foldP/foldL, l844 then p390 | Read mid-page, turn or open/close Contents, turn back | The same paragraph stays at the reading line | Much better. The place stays in view after every change on 12 of 13 pages. 2a loses it: iPad turn and back lands at the essay's top (title); the phone turn to landscape leaves the paragraph 2,194 pt above the screen (it comes back on turning to portrait). Column 13 of 13, fold 13 of 13, landscape then portrait 13 of 13. | FIX (2a only) | evidence/webkit/D2-08_2a_ipad_turn_back_at_top.jpg; webkit-data-3/data/data-rotate.json |
| D2-10/N3-03 | p393, c1024 | 104 search lines per width (8 a page, spread over the page) | Line marked and in view, or the named block with nothing marked | p393: 63 marked (62 in view), 41 not marked (36 of them out of view). c1024: 63 marked (62 in view), 41 not marked (25 out of view). Never a table or figure. A line given its chapter's link is looked for only inside the element with that id; on 3 that is the chapter's header, not the chapter, so "The chatbot takes them all in at once." lands on the chapter header with the line below the screen. "brain" (5) opens at the top with nothing marked. | POLISH (as D4's "as designed", slightly more marked) | webkit-data/data/data-search-p393.json, data-search-c1024.json |
| D2-12 | c820, l568, i1180, p320 xxxl | Open c03 Human or Machine at the largest text | No button past the edge | The `.choices` wrap rule is in the experiment style at the larger text; the probe finds nothing past the right edge at these four sizes, and the page does not pan. The cards are mirrored in Linux WebKit (D-F02), so the buttons were not judged by eye. | OK (gone, by measure) | webkit-data-3/data/data-probe-b.json |
| D2-13 | p390 | Scroll to the end of 3 | No lone hairline at the end | Still ends on a lone rule. | POLISH (still) | evidence/webkit/D2-13_3_end_p390.jpg |
| N3-01 | i1024 | Open the Grammar Trap | Title on one line | "The Grammar Trap" is on one line. | OK (gone) | evidence/webkit/N3-01_grammar_trap_i1024.jpg |
| N3-02 | i1133, c1133 | 9's pinned cards | Card fits | Not looked at again by eye; the sweep finds no overflow or off-screen row for 9's pinned cards. | OK (by measure) | webkit-data/summary.txt ("fixed") |
| N3-04 | 12 sizes, d and xxxl | Open a book pop-up on 7 | Close clear of the bar, works | Clear of the bar on all 12 sizes (gap 3 to 9 pt on phones), stays clear while the pop-up scrolls, and a click on it closes the pop-up. It is 36 x 36 pt on phones at default text (48 at the largest). | POLISH (36 pt Close, see D-F12) | webkit-data/data/data-special-canon.json |
| N3-05 | p320, p390, c820, i1024 | The experiments' companion link | 44 pt high | 39 to 42 pt on one line (p390, c820, i1024), 58 to 76 pt on two lines. Nearly met; the line itself lost its space below (S4-webkit-01). | POLISH (still) | webkit-data/data/data-special-exp.json ("belongs") |
| D-F01 | 34 sizes | Open 6a at the top | Title clear of the bar | Cut by 23 pt at p320 and m320 (default and largest text); by 4 to 10 pt in phone landscape (l667 to l956, duoCL) at default. Clean on every other size. D4: 20 to 97 pt at 15 sizes. | FIX (still, smaller) | evidence/webkit/D-F01_6a_top_p320_vs_p390_xxxl.jpg; webkit-data/logs/verify.log |
| D-F02 | c820 | Open c03 | Cards readable | Card text mirrored, website too. Linux WebKit only. | NOT TESTED (Linux WebKit cannot show it) | evidence/webkit/D-F02_hm_c820_xxxl.jpg |
| D-F06 | p393, c1024 | Search lines | Never a whole section marked | Marked: P, LI, FIGCAPTION, TD, TH, DD, DT, H3, SPAN, and one card (A). Tallest mark 462 pt, a paragraph on 4. | OK | webkit-data/data/data-search-*.json |
| D-F07 | 34 sizes xxxl | Wide content at the largest text | No page pan, content reachable | The page never pans: in 124 probed states, scrollTo(left 400) leaves scrollX at 0 (`overflow-x: clip` on html and body, experiments too). Wide tables (8, 10) scroll in their own boxes. Left over: D2-05 and S4-webkit-04 to -06. | OK (changed) | webkit-data-3/data/data-probe-a.json, data-probe-b.json |
| D-F10 | all | Text from factor 1 to 1.35 | Text follows the reader's size | Still fixed in px on 5 (23 kinds), 7 (10, its title too), 6b (2), 4 (1). Same pages as D4. | POLISH (still, site) | webkit-data/data/data-textscale.json |
| D-F12 | all | Tap targets | 44 pt | The site's own small controls, unchanged (55 kinds), plus the book pop-up's Close at 36 pt on phones. | POLISH (still, site) | webkit-data/summary.txt ("tap-small") |
| D-F13 | none | app.json on the site | | Not re-checked. | NOT TESTED (nothing changed to check) | |
| D-P01 | p390 | 7's companion line | | Where it was in D4 (y 719 on p390). | POLISH (still) | webkit-data/data/sweep-digest.json |
| D-P02 | all | Experiments' first gap | | Unchanged (site). | POLISH (still, site) | webkit-data/sheets/top__p390.jpg |
| D-P05 | 7 | href="#" | | Still there; harmless. | OK | |
| D-P07 | 3 | SVG labels | Grow with the text | Still do not grow (Figure 9's labels are in the picture; 3's stage titles are SVG text). | POLISH (still) | |
| N4-01 | p390 | Every page offline (bundle only), scrolled to the end | Every picture loads | All 18 pages: 0 files outside the bundle, 0 broken pictures (7's hero, c09's sketch and 9's SVG drawings included). | OK (gone) | webkit-data/logs/offline.log; webkit-data/shots/offline/ |
| N4-02 | 34 sizes xxxl | Wide boxes at the largest text | No page pan | The page never pans (D-F07). What is left is cut at the screen's edge instead: 4's paper sheets lose 1 to 18 pt of their torn edge (the words inside are whole); 3's stage title (S4-webkit-06). | OK (the pan is gone) | webkit-data-3/evidence/ev_4_paper_i1024_xxxl.jpg |
| N4-03 | p393, c1024 | 2a's five experiment lines; 7's "Click for the full story" and "90%" | Not a whole section or column | 2a's lines mark the one experiment card (85 pt high on the phone, 304 on c1024); 7's lines mark a 19 to 24 pt span. No section or column is marked. | OK (gone) | webkit-data-3/data/data-search-p393-named.json, data-search-c1024-named.json |
| N4-04 | p393, c1024 | "brain" (5) and a one-word line on About (the signature) | | Open at the top with nothing marked; the About line is just below a 393 screen and in view on c1024. | POLISH (still, by design) | webkit-data/data/data-search-*.json |
| Re-confirmed | all | | | No site menu, share panel or stray arrow (the arrows found belong to the experiments' own "Back to the essay" links, as on the site). No font, script, console, missing-file or failed-request errors. Every Contents jump on the 11 essays at p390, l852, c820, c1024 and c1366 lands below the bar (10 in run 3, the rest in run 2). | OK | webkit-data/summary.txt; webkit-data/data/data-jumps.json; webkit-data-3/data/data-jumps.json |

### The two extra checks

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| NEW-fig9 | p320, p375, p390, p430, duoC, l568, l852, foldP, m320, c744, c820, c1024, i1024, i1366; d and xxxl | Open 3 (the toddler essay), scroll to Figure 9 | Whole, not clipped, no pan, labels readable, same as the website | Whole in all 28 reader states: inside the column, no clipping box around it, page width equal to the screen, picture loaded from the bundle. The same box as the website at default; at the largest text it grows on wide screens (i1366: 872 pt against 646). The labels are drawn in the picture: at 320 wide (scale 0.23) the smallest are about 6 to 7 pt tall, the same as on the website, and they do not grow with the text (D-P07). | OK | evidence/webkit/NEW-fig9_p320.jpg, NEW-fig9_ipad_xxxl.jpg |
| NEW-canon | p320, p375, p390, p430, duoC, l852, m320, c744, c820, c1024, i1024, i1366; d and xxxl; offline at p390 and i1024 | Open 7, open a book pop-up, scroll to the verdicts, then Close, Escape and a tap outside | Verdict cards with each elder's portrait, offline too; Close clear of the bar and works; Escape closes; the reader is back at the same place | Opens everywhere. The three portraits load from the bundle on every size and offline (all nine portrait files are in the bundle). Close is clear of the bar and works, and the page is at the same place after it (at m320 the test's own click scrolled the page). A tap outside closes too. But Escape also leaves the essay (S4-webkit-02), and the verdict cards break at the largest text (S4-webkit-03). Also: the pop-up runs to the screen's bottom edge, so its last card ends in the home-indicator strip (bottom 852 on an 844 screen). | FIX (see S4-webkit-02, -03) | evidence/webkit/NEW-canon_portraits_offline.jpg, S4-03_canon_verdicts_xxxl.jpg |
| NT-canon | as above | Escape, and the bundle offline | | Escape: S4-webkit-02. Portraits offline: OK. The app's own Escape key command on device could not be modelled. | FIX (S4-webkit-02) | webkit-data/data/data-special-canon.json ("msgsOnEscape") |

### New findings

| Row | Device | Steps | Expected | What happened | Verdict | Evidence |
|---|---|---|---|---|---|---|
| S4-webkit-01 | every size, both text sizes | Open any of the five experiments | The companion line "From the essay ..." has space below it (the experiment style's `.am-belongs { margin-bottom: .9em }`) | The line sits on the lede with no space (mirror search: 0 where 13 to 17 pt was meant; grammar trap at i1024: 0 where 14 was meant). Cause: in SiteWebView.swift's experiment style the text `// 44 points (sweep N3-05)` is inside the CSS string, so the CSS parser drops the next rule, which is the margin rule. Computed margin-bottom is 0, and the style sheet holds 4 rules where 5 are written. | FIX | evidence/webkit/S4-01_companion_gap_mirror_p390.jpg; webkit-data/data/data-special-exp.json ("belongs") |
| S4-webkit-02 | all 12 sizes | Open a book pop-up on 7, press Escape | The pop-up closes and nothing else happens | The pop-up closes, and reader.js also posts `key: escape` (the site's handler does not call preventDefault). SiteWebView passes that to the reader, which goes Back: the reader would leave the essay. 5's clip box calls preventDefault and posts nothing. | FIX | webkit-data/data/data-special-canon.json ("msgsOnEscape": ["key:escape"]) |
| S4-webkit-03 | p320, m320, l852, c1024 xxxl | Open a book pop-up on 7 at the largest text, scroll to the verdicts | Verdict cards whole | p320 and m320: "The Builder" is cut at its card's right edge. l852: the cards are squeezed into narrow columns and Close covers "The Builder". c1024: the row of three runs past the screen (to 862 on a 717 screen); the second card is cut and the third is off screen. At default text every size is fine. | FIX | evidence/webkit/S4-03_canon_verdicts_xxxl.jpg |
| S4-webkit-04 | p320 xxxl (the box also at m320, p375, m375, duoC xxxl) | Open 6b, scroll to "GPT-2 small, as downloaded" | Labels whole | At the largest text the "attention" box cuts its own text ("12 layers x 4 matrices of d x d" loses its last line), and at p320 the label "everything else, 0.1 million, 0.1%" starts 44 pt left of the screen and overlaps "position table". | FIX | evidence/webkit/S4-04_6b_attention_fig_p320_xxxl.jpg |
| S4-webkit-05 | foldP xxxl | Open 7, the small cards | Year whole | reader.js made each card's year a 6 pt wide scroller (`am-wide`), so the third card shows only "2" and the second's "2011" is squeezed to the edge. 14 cards. | POLISH | evidence/webkit/S4-05_7_year_cut_foldP_xxxl.jpg |
| S4-webkit-06 | c744 d, c820 d, c1024 xxxl, foldP xxxl, l852 xxxl, duoCL xxxl (18 states) | Open 3, Figure 1 ("Two learners, four stages") | Stage titles inside the figure | Stage 3's title "Who picks up something new faster?" runs past the grey card and the "?" is cut 4 to 16 pt at the screen's edge. SVG text; the website draws it the same at these widths, so likely the site's. | POLISH | evidence/webkit/S4-06_3_spine_title_c744_d.jpg |
| S4-webkit-07 | the experiments | Read the companion line | Finished wording | reader.js replaces the site's arrow line with "From the essay ..." and marks those words `/* draft words */` in its source. The words read fine; flagged only because the code calls them a draft. | POLISH | Contract/reader.js (the "From the essay" line) |

## Could not be tested, and why

- Real iOS: this is Linux WebKit. Bar heights, the turn (a viewport resize plus an insets message) and the Contents column
  are modelled. The app's own Escape key command is not exercised.
- The sweep's sideways-pan measure used the mouse wheel, which mobile WebKit does not support; run 3 measured the pan by
  scrollTo(left 400) and `overflow-x` instead.
- c03's cards and buttons are mirrored in Linux WebKit (D-F02), so D2-12 is judged by measure only.
- Search: the link is built as SearchEngine and SearchView built it at 3336efd (the kit's model); the search source on main
  was not read (blindness). The 104 lines per width are spread over each page, not D4's set; D4's named 2a and 7 lines
  were run separately in run 3.
- D-F13 was not re-checked.
- Run 1's results were lost (artifact host refused). Pictures here come from the copies the jobs committed.

## Changes to the scripts (kit `sweep-scripts/`, adapted to this workspace and to main)

- Paths come from SITE, REPO and OUT; config, measure and app.json are read beside the scripts or from the repository.
- The experiment style is taken from SiteWebView.swift as main builds it (the stray `//` text included, which is how
  S4-webkit-01 showed up); service workers are blocked.
- sweep.mjs: a pan measure; contact sheets also for duoC; largest-text pictures for p390, p320, i1024, c820.
- special.mjs: rewritten for the book pop-up (Close, verdict cards, Escape, tap outside, offline) and Figure 9.
- offline.mjs: every page, scrolled to the end. clipbox.mjs: Escape. jumps.mjs: a crash on one size no longer ends the run.
- searchland.mjs: lines spread over each page (PER), or picked by MATCH.
- rotate.mjs (run 3): main's reader.js keeps the place only after the reader's own scrolling (touch, wheel, key), and a bare
  scrollTo is not one. Run 2 used bare scrollTo and so lost the place on 63 of 65 changes; run 3 sends a wheel event with
  each scroll step, as a person's scroll would. Run 3's result is the one reported.
- New: probe.mjs (pan and cut edges), publish.py (results committed to the branch), shrink.py.
- The workflow `.github/workflows/step4-webkit.yml` runs on pushes to this branch only. At 1d7eab3 it holds the follow-up
  jobs; the whole sweep is the file at 3f3044c.
