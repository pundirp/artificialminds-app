# Step 6, tester visual (Part E, the eye)

Status: in progress

Runs (commit, run id; main a7b615f under each):
- Run 1, smoke: commit 76384f5, run 49721604659. iPhone SE (3rd generation) on iOS 27.2 and iPhone Duo on iOS 27.1:
  build, launch, four labelled pictures each, frames in the log. The loop works. Found: the shots script of
  step6/test-firstrun replaced the first device's folder when a second device pushed in the same run (it staged
  deletions under the run folder); fixed in this branch's copy (`git add -A RUN/DEVICE`). HARNESS, no app row.
- Run 2: commit 97acc91, run 49754174171. iPhone SE (3rd generation) (375 x 667 pt) and iPhone 17 Pro (402 x 874 pt),
  iOS 27.2, ten walks each (S6VWalkTests), 101 and 124 pictures.

How the evidence is read: pictures are pushed by each job to the orphan branch `step6/shots-visual`
(`run-<n>-<id>/<device>/`), fetched with git and opened one by one, often tiled side by side with Pillow; measures in
points come from XCUITest element frames printed into the job log as `S6V el <picture> <type> [label] x,y wxh`, and,
where the eye was unsure, from pixel columns of the 600 px JPEGs converted with the device's width in points.

How the pictures were taken: `-uiTesting -uiTestingForgetPlace -introDismissed YES|NO -latestLastVisit ""` from a
freshly erased simulator, light appearance set, status bar fixed at 9:41, default text size, portrait unless named.
`-uiTesting` only adds invisible trace labels and stops Home's card motion after 8 s; nothing it changes is judged.

Device names below: SE = iPhone SE (3rd generation), Pro = iPhone 17 Pro, mini = iPad mini (A17 Pro),
Pro13 = iPad Pro 13-inch (M5), Duo = iPhone Duo (cover display, 466 x 678 pt). Picture paths are on
`step6/shots-visual`; `R2/se/0061` means `run-2-49754174171/se/0061__...jpg`.

## Rows

| Id | Device | Text size | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| S6-visual-01 | SE, Pro | default | Search, type "t", then "oddler" (or "Aldous Finch") | Nothing in the field moves while a letter is typed (owner's rule) | When the count ("8 results", "16 results") appears, the word Clear moves right by 7.5 pt on the SE and 4.6 to 7.4 pt on the Pro (its button narrows from 58.5 to 44 pt, right edge fixed at 347 pt on the SE), and then ends 4.4 pt (SE) and 4.7 pt (Pro) from the field's rounded right edge, against 12 pt before | 4 of 4 searches with results on both phones; never with no result | FIX | APP | R2/se/0060, 0061, 0066; R2/pro/0061, 0062, 0067; log run 49754174171 `S6V el ...search-` (field and Clear frames) |
| S6-visual-02 | SE, Pro | default | Search "Aldous Finch", tap the first result | The reader opens at the line | At 2.5 s the reader shows the top of the essay (its title and picture), at 6.5 s the line with the faint red tint: the page jumps from the top to the line in front of the reader. The blank white page at 0.5 s is the known one | 2 of 2 (one landing per phone) | FIX | APP | R2/se/0067, 0068, 0069; R2/pro/0068, 0069, 0070 |
| S6-visual-03 | Pro (landscape) | default | Latest, turn the phone | No grey border, mount or card around a picture (owner's rule) | In the wide layout each Latest item becomes a card with a grey rounded border, and its picture sits on a pale pink square mount inside it. Portrait Latest has neither | 1 of 1 so far | FIX | APP | R2/pro/0123 (landscape; the file is turned) |
| S6-visual-04 | SE, Pro | default | Experiments tab | No mount around a picture; one red only | Each experiment's drawing sits on a pale pink square inside a grey-bordered card, and the drawings carry red marks (the red "I" tile, the red "?"). The owner may count these cards like Home's; the pink mount and the red are against his rules as written | every row, both phones | POLISH | APP | R2/se/0046, 0048 |
| S6-visual-05 | SE, Pro | default | Latest tab, top | One red, on the selected item, nowhere else | The label "NEW" above "Artificial Minds and the Law" is drawn in the app's red; it is not a selected item | always | FIX | APP | R2/se/0029, R2/se/0078 (offline) |
| S6-visual-06 | SE, Pro | default | First launch with a fresh folder and the first visit failing (`-uiTestingFreshFolder -uiTestingFirstLaunch`) | Nothing moves once it has appeared | The name "Artificial Minds" stands alone in the middle, then jumps up 58.8 pt (SE) and 59.0 pt (Pro) when "The first visit needs a connection." and Try again appear under it | 2 of 2 | POLISH | APP | R2/se/0088 then 0090; R2/pro first-launch-online-0.3s then -4.3s |
| S6-visual-07 | SE | default | Gallery, "The Collection" header | A label on one line | "ALL 99 AI ARTWORKS" breaks onto two lines, "ARTWORKS" alone under it. One line on the Pro | always on the SE | POLISH | APP | R2/se/0039, 0040 |
| S6-visual-08 | SE, Pro | default | Home "Continue reading" (SE); search result title (Pro) | A title not broken after a lone "A" | "Who Killed Aldous Finch? A / Transformer Explainer": the line ends on "A" | SE offline Home; Pro search | POLISH | APP | R2/se/0077; R2/pro/0067 |
| S6-visual-09 | SE, Pro | default | Every tab's top bar | Tap targets 44 pt or more | Settings and Search in the top bar measure 38 x 36 pt; Done in Settings and Search 74 x 36 pt (accessibility frames; the system may answer a little outside them) | every tab | POLISH | APP | log `S6V el`, e.g. `button [Settings] 16.0,24.0 38.0x36.0` |
| S6-visual-10 | SE, Pro | default | Search, tap the field | Only the app's own words | A system "AutoFill" button appears under the empty field while the keyboard is up | 2 of 2 | POLISH | APP | R2/se/0059; R2/pro/0060 |
| S6-visual-11 | SE, Pro | default | Reader, experiment, viewer, sheets | One way to leave a screen, unless there is a reason | Four: the reader's arrow in a glass circle, the experiment's word "Close" (no glass), the viewer's cross, the sheets' bold "Done". For the owner to judge | always | POLISH | APP | R2/se/0068; R2/pro/0079; R2/se/0072; R2/se/0056 |
| S6-visual-12 | Pro | default | Viewer | The picture's edges line up with the text under it | The picture spans 12 to 390 pt; the title, arrows and "39 of 99" start at 22 pt. On the SE both start at about 21 pt | every picture on the Pro | POLISH | APP | R2/pro/0090; log `picture next-1 ... frame (12.0, 157.0, 378.0, 476.0)` |
| S6-visual-13 | SE, Pro | default | The words the app shows | One name and one style for one thing | See "Words" below | | POLISH | APP / PAGE | pictures named there |

Rows that hold (OK), from the pictures:
- Home keeps ten cards for ten projects, numbered 1 to 10, each band opening in place (R2/se/0016 to 0025, R2/pro same labels).
- No border or mount around a picture in the Gallery grid, Today's picture or the viewer (R2/se/0039 to 0045, 0072).
- In the viewer no control sits on the picture, and the picture neither moves nor shrinks when "i" or More opens:
  frames identical before and after (SE 20.5,76.0 334x423 in all five states; Pro 12.0,155.7 378x478.7).
- Light appearance throughout, the system's sheets and menus included (R2/se/0076, R2/pro/0089). No purple, no emoji
  character on the app's own screens. The mirror on "The Mirror Search" is a picture, not an emoji, though its glossy
  drawing looks like one (R2/pro/0079).
- The offline line "No connection. What is kept still opens." with "Keep for offline" sits under the bar on Home,
  Latest and Gallery, and Keep is greyed in Settings (R2/se/0077 to 0081).
- Left edges: the text of Home's introduction, Latest, Gallery, Experiments, Settings and Search starts at 22 pt on
  both phones (log frames).
- Try again on the first-launch screen turns into a spinner in place and nothing else moves (R2/se/0085, 0086).

## Words (the app's own, essays left out)

- Two capitalisations of one name: the bar and the list say "The Mirror Search", the experiment's own heading says
  "The mirror search" (R2/pro/0079); Home's card says "Who Learns Faster, a Toddler or a Chatbot?", the essay's title
  in the reader "Who learns faster, a toddler or a chatbot?" (R2/pro/0105). The headings are the pages' (PAGE).
- Title and subtitle drawn two ways in Latest: "Same Camera, New Lens" with "LoRA Fine-Tuning" under it in grey, but
  "Who Killed Aldous Finch? A Transformer Explainer" as one title in ink (R2/se/0029, 0033).
- Small capitals with mixed capitalisation: "Clear" has a capital C, "8 results" and the bar titles ("search",
  "settings", "latest") have none (R2/se/0061).
- Search groups numbered "6a" and "6b" read as machine-made next to Home's plain 1 to 10 (R2/se/0066).
- Two type families: Settings and the offline line in the system's sans, everything else in the serif (R2/se/0056,
  0077). For the owner to judge.

## Not judged yet, and why
- Reader, Contents, the reader's More menu and text size, every Settings row's screen: the run-2 walk opened the
  gallery (band 1's button) instead of an essay and closed Settings by its own drag (HARNESS); fixed for run 3.
- iPad mini, iPad Pro 13-inch, Duo: runs 3 and 4.
- A first launch online with `-uiTestingFreshFolder -uiTestingFirstLaunch` showed "The first visit needs a connection."
  after 4 and 9 s on both phones; whether the runner reached the site is not known here. Part A's tester owns this.
