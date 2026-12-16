# Submission kit report, version 1.0 (iPhone and iPad)

The kit is on `submission/kit`. On 16 December the owner chose treatment A for screenshots 1 to 3 on the contact sheet (`Submission/screenshots/contact-sheet.html`), so the set in `Submission/screenshots/app-store/` is the one to upload. Nothing has been sent to Apple.

What part 2 added: LISTING.md (the approved copy, replacing LISTING-DRAFT.md), COPY-FACTCHECK.md, the reviewer notes draft (REVIEW-NOTES.md), the updated SUBMIT-STEPS.md, sixteen composed screenshots, two alternative treatments of the first three, the contact sheet, and this report.

## The `main` commit the pictures show

`a7b615fdb896249e09dedb00436c1639b784ed88` (a7b615f), for both iPhone and iPad. Run 49720756723 took the screens from a Release build of that commit on 16 December 2026 and committed them as ed4f384. The plain check is `Submission/screenshots/CHECK.md`: 48 pictures, every one 8-bit RGB with no alpha, every hidden-label count 0, all OK.

## The composed screenshots

Each is white paper, one approved headline in Charis SIL (the site's own type, shipped in `Pages/` under the SIL Open Font License) in ink #111111 under a short red rule (#c3261c), and one real screen of the app below it, scaled and cropped, never redrawn. No device frame, no gradient, no tilt, no other words. Made by `Submission/screenshot-driver/compose.py`; its check is `Submission/screenshots/app-store/CHECK.md`.

| File | Pixels | Bytes | Headline | Screen shown |
|---|---|---|---|---|
| app-store/iphone-6.3/01.png | 1206 x 2622 | 593,981 | Getting to know the new minds among us. | Home |
| app-store/iphone-6.3/02.png | 1206 x 2622 | 923,341 | A murder mystery. A lesson in AI. | Who Killed Aldous Finch?, opening page |
| app-store/iphone-6.3/03.png | 1206 x 2622 | 595,943 | Can an artificial mind quiet a human one? | Still Point Gallery, Today's picture and the collection |
| app-store/iphone-6.3/04.png | 1206 x 2622 | 383,187 | Try the experiment yourself. | Where the Light Begins, the column to place the line in |
| app-store/iphone-6.3/05.png | 1206 x 2622 | 791,752 | A toddler walks into a machine learning class. | Who Learns Faster, a Toddler or a Chatbot?, opening page |
| app-store/iphone-6.3/06.png | 1206 x 2622 | 2,038,143 | Ninety-nine pictures. Seven artificial minds. | Picture viewer, "Eight Hundred Years on One Stone" |
| app-store/iphone-6.3/07.png | 1206 x 2622 | 828,685 | What happens when AI gets it wrong? | Artificial Minds and the Law, opening page |
| app-store/iphone-6.3/08.png | 1206 x 2622 | 678,663 | Follow the evidence. | LoRA article, Part 3: three adapters trained, with the dictionary pages |
| app-store/ipad-13/01.png | 2064 x 2752 | 1,123,862 | Getting to know the new minds among us. | Home |
| app-store/ipad-13/02.png | 2064 x 2752 | 1,004,457 | A murder mystery. A lesson in AI. | Who Killed Aldous Finch?, chapter one with the contents column |
| app-store/ipad-13/03.png | 2064 x 2752 | 2,820,262 | Can an artificial mind quiet a human one? | Still Point Gallery, the collection |
| app-store/ipad-13/04.png | 2064 x 2752 | 720,160 | Try the experiment yourself. | Where the Light Begins, the column to place the line in |
| app-store/ipad-13/05.png | 2064 x 2752 | 458,252 | A toddler walks into a machine learning class. | Toddler essay, chapter 2 with its chart |
| app-store/ipad-13/06.png | 2064 x 2752 | 5,500,688 | Ninety-nine pictures. Seven artificial minds. | Picture viewer, "Eight Hundred Years on One Stone" |
| app-store/ipad-13/07.png | 2064 x 2752 | 1,235,387 | What happens when AI gets it wrong? | Artificial Minds and the Law, opening page |
| app-store/ipad-13/08.png | 2064 x 2752 | 1,345,371 | Follow the evidence. | LoRA article, Part 3 with the dictionary pages |

Check: all sixteen are PNG, 8-bit RGB (colour type 2) with no alpha channel, at Apple's exact sizes for the medium Dynamic Island iPhone (1206 x 2622) and the 13 inch iPad (2064 x 2752), and all are under the kit's 10 MB ceiling (Apple's page states no file size limit). I looked at every one.

The two alternatives for 1 to 3 are in `Submission/screenshots/alternatives/B` (a title page: headline centred, the whole screen below with white all round) and `alternatives/C` (a plate and caption: the whole screen above, the headline below in italic). The set above is treatment A, which the owner chose on 16 December. The alternatives stay only as a record.

The plain uncaptioned screens stay as the fallback in `Submission/screenshots/plain/`, and every screen the composition drew on is in `Submission/screenshots/sources/`.

## The copy

- Fact-check (COPY-FACTCHECK.md): 27 claims, 26 TRUE, 1 CANNOT TELL, 0 FALSE.
- The one I cannot tell is "independent publication". The proposal for the owner, not applied: drop "independent" if he cannot vouch for it.
- No trademark in the copy; "tracking across other apps and websites" matches Apple's definition of tracking, so the privacy line stands.

The keyword field, 98 of 100 bytes, none in the name or subtitle, no trademark:

```
chatbot,LLM,machine learning,consciousness,sentience,transformer,philosophy,essays,art,gallery,law
```

## What waits for the owner

1. Treatment A is chosen for screenshots 1 to 3 (16 December). Still his: a last look at all sixteen before upload.
2. Real text in two screens names other products: iPhone 02 (the Finch page says "the machine behind ChatGPT"), iPhone 05 ("A chatbot such as ChatGPT, Claude or Gemini" at the foot). They are the app's own essays shown as they are, not metadata text, so I left them. If he would rather not show the names, a different crop or screen removes them.
3. "Independent publication" in the description (above).
4. The keywords above, and the categories: I agree with Education primary and Books secondary (LISTING.md section 9). For the Mac version in 1.1, the app's `LSApplicationCategoryType` says books and should then say education; nothing on `main` was changed.
5. The reviewer notes and "What to Test" are drafts for the owner. Every step is true on `main` a7b615f by the code and the UI tests; CHECKLIST step 18 still asks for a hand check on the submitted build.
6. The Support URL page has a form and no email, phone or address. Apple asks for contact information "as may be required by local law".
7. Open from part 1 and still his: content rights for the 70 book covers and the redrawn Apple figure; the age rating (13+ in the drafts, 9+ if the two "infrequent" answers are None); the accessibility labels after his device check; whether Home should show the intro; the name in the copyright line.
8. Submit a build from `main` at a7b615f or later, so the screens match the build.

No iPhone Duo pictures this round: the workflow takes none, to keep to one Mac at a time. Apple requires them only from April 2027.

One fallback picture is wrong: `plain/ipad-13-inch/01-home.png` shows the Gallery tab, because the app reopens on the last tab used and the iPad simulator kept it from an earlier run. The composed set uses `sources/ipad-13-inch/21-home.png`, which shows Home.

## How to retake

1. Push any commit to `submission/kit` whose message does not hold `[skip ci]`, for example an empty one. The workflow `store-screenshots.yml` builds the newest `main` in Release and takes the plain and source screens on one Mac job at a time, iPhone then iPad. It commits them to `plain/` and `sources/` only when every picture passes, with the check in `Submission/screenshots/CHECK.md`. It does not compose.
2. Then, on any machine with Python 3, Pillow (with libraqm) and fontTools with woff2 support, and a checkout of `main` for its `Pages/` fonts:

```sh
python3 Submission/screenshot-driver/compose.py Submission/screenshots <main checkout>/Pages
python3 Submission/screenshot-driver/contact_sheet.py Submission/screenshots <main checkout>/Pages
```

3. Look at every picture before committing. Composing needs no Mac runner.

This round used one Mac run (49720756723) of the three allowed. The iPad job waited about 45 minutes for a Mac while other test runs held the pool.
