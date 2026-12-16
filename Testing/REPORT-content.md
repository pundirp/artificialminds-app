# Step 6, tester content: Part H, nothing missing and nothing wrong

Status: in progress

Branch `step6/test-content`, cut from `origin/main` at `a7b615f`. Devices: iPhone SE (3rd generation) and iPad Pro
13-inch (M5) simulators on the `xcode-27` runner, plus scripts on Linux.

How I read the evidence: the pictures are pushed by each job to the orphan branch `step6/shots-content`, in
`run-<n>-<run id>/<device>-<group>/`, and opened one by one with the Read tool. Timing, trace and tree evidence are
lines with the prefix `S6C` in the job logs. Linux evidence is in `Testing/evidence/content/` (L1 to L7), made by the
scripts in `.github/step6-content/`.

## Runs

| Run | Commit tested (main) | Run id | Devices | What |
|---|---|---|---|---|
| Linux | a7b615f | none | Linux | L1 to L7 below |
| 1 | e83306b (main a7b615f) | 49729954797 | iPhone SE | smoke, trees, 12 gallery pictures (too slow; harness fixed) |

## Linux checks (no runner)

- L1 `tools/sync-index-words.py --check-bundle`: OK, 195 words in `Starter/app.json` equal their sources in the bundled
  pages and the search index. Not covered by that check: the gallery page (not bundled) and `stillpoint/data.js`.
- L2 The same tool against the public site clone at site commit `aa3ec31`, `--dry-run`: 310 fields compared, 0 would
  change; the 99 pictures' title, maker and note compared with `stillpoint/data.js`: no difference.
- L3 Every one of the 530 files in `Pages/manifest.json` equals byte for byte the file at the same address in the site
  at `aa3ec31` (530 equal, 0 different, 0 missing). L3b: the site's head has moved 5 commits past `aa3ec31`; against
  the head, `about/about.html` and `privacy/privacy.html` differ (the site's newer layout of those two pages; the app
  holds the `aa3ec31` copies, as section 2 of the brief says).
- L4 Gallery data: 99 pictures in `Starter/app.json`, 99 in the site's `data.js`, same order, no duplicate id, title or
  file; title, maker, width, height and file equal for all 99. 19 pictures have no note on the site and an empty note in
  the app (the viewer must show no About for them). All 99 have a bundled small copy in `Starter/files`.
- L5 Every link in the 18 bundled pages: 1,676 links. By kind: same page 452, to an essay 307 (18 more to a chapter),
  to an experiment 25, to the gallery 19, to About 22, to Privacy 1, mail 29, outside sites 705, to the site's Home or
  site map 98. Every essay, experiment, About and Privacy link points at a bundled page; every `#fragment` on a bundled
  target exists in that page. The 98 Home and site map links sit in the site's own menu, running head and foot line
  (the app routes Home to its Home tab and the site map to its Search). The outside links include the site's share row
  (X, WhatsApp, LinkedIn, Bluesky, Email) in every page, which the reader layer must hide. Four links in Privacy go to
  About's message form (`about.html#write-h`), which the app's link table sends to Safari on the live site: these are
  not tapped in any run (brief 4.7).
- L6 Every picture, style sheet, font and script that a bundled page loads is bundled, except two harmless ones: the
  `apple-touch-icon` link (never drawn in a page) and a `url(a.png)` inside a CSS `@supports` test in "How Attention
  Works in a Transformer" (a feature test, never loaded). Each page names the counter script on `gc.zgo.at`.
- L7 Eleven phrases, one from the middle of each essay, each found in that essay alone in the search index.
- Chapter anchors: every Contents entry of every essay has its id in the page, except all 7 of "Who Killed Aldous
  Finch?" and all 3 of "The AI-Future Canon", whose headings carry no id in the page's HTML. Their Contents jumps rely
  on the reader layer and are checked in the app.

## Rows

| Row | Device | Text size | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| S6-content-01 | Linux | n/a | L1 to L4: native words, pages and gallery data against the site at aa3ec31 | all equal | 195 words, 530 files, 99 pictures equal | once (scripts are exact) | OK | APP | Testing/evidence/content/L1 to L4 |
| S6-content-02 | Linux | n/a | L5, L6: every link and resource of the 18 pages | every target bundled or routed | no missing target or anchor; 2 unbundled resources never loaded | once | OK | PAGE | L5, L6 |
| S6-content-03 | iPhone SE | default | run 1 smoke: fresh folder launch, Home | Home in a few seconds | Home shown at 25 s after launch on a cold simulator | 1 of 1 | OK | APP | run-1-49729954797/iphonese-smoke/0001 to 0003 |
| S6-content-04 | iPhone SE | default | run 1: Aldous Finch, Contents, chapter 1 (heading has no id in the HTML) | lands on chapter 1 | lands on "A clockmaker is dead..." under the bar | 1 of 1 | OK | APP | iphonese-probes/0008__testA3ReaderTree__aldous-after-chapter-1.jpg |

## Not tested, and why
