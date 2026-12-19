# Owner findings on build 9 (main dd24f65): the facts from the code

Worktree /home/claude/wt-findings at origin/main dd24f65. Nothing changed, nothing pushed, no macOS job run, the live site not contacted. Paths are relative to the repository unless they start with /home/claude. The working notes are in owner-findings-build9.notes.md.

## 14 (first, most serious). The Mirror Search: "One Line" takes no typing (likely FAULT in the app shell)

What the field is. "The Mirror Search" is c01 (can-artificial-minds-feel/c01-mirror-search.html, bundled as Pages/0bd420830474db6b87e9.html). After the nine paced lines, the panel "Your report" shows the question "In one line: what did you come back with?" Below it sit the label "One line" and `<input id="rep" type="text" maxlength="120" autocomplete="off" spellcheck="false">`, then the buttons "File it" and Skip.

The page's own script is not the cause:
- On a phone it never takes focus itself, because it focuses the field only on a fine pointer.
- Its stage click handler does nothing at this point, because idx is -1 there.
- The field's keydown handler only catches Enter.
- It makes no network call, and it keeps the text in the tab.
- The experiment gets no bridge. Only tidyTop and a few style rules are injected: the runhead hidden, overflow-x clip, and the .am-belongs line (SiteWebView.swift 319-339). These carry no pointer-events, user-select, touch or focus rules.
- The experiment's cover is removed from the view tree once it lifts (ExperimentsView.swift 153-156).

Most likely cause: the app's hidden key catcher takes first responder back every half second. ExperimentScreen puts `KeyCatcher(escape:)` behind the screen (ExperimentsView.swift 233). Its KeyView (App/Support/KeyCatcher.swift):
- runs a repeating 0.5 s timer that calls reclaim() (lines 52-67);
- in reclaim(), steps aside only when the current first responder is a UITextField, a UITextView or a UIKeyInput, and takes first responder from any other view of the same screen (lines 73-89);
- answers inputView with an empty, zero-height view so that it never raises a keyboard (lines 40-47).

When a web text field has focus, the first responder is WebKit's own content view (WKContentView) inside the web view. It is not a UITextField or a UITextView. If WebKit on iOS 27 no longer reports UIKeyInput for it (WebKit has moved its text input to the async and BrowserEngineKit protocols), reclaim() treats it as "a plain view of this same screen" and takes first responder within 0.5 s. UIKit then puts the empty input view in place of the keyboard. So the keyboard comes up, the field takes focus, and both are gone before a letter can be typed, or after the first one.

How sure: medium, about 60 percent. The code path is certain. The unknown is whether WKContentView passes `is UIKeyInput` on iOS 27. A note at SiteWebView.swift 70-71 says the key catcher is "out of the chain" after a tap on the page. That points the other way, but it may predate the 0.5 s timer: the KeyedWebView commit faad654 is from 12 December 05:59, and the timer commit 1f7849c is from 06:06 the same day. A DEBUG hook already traces which view holds first responder when a keyboard shows (KeyCatcher.swift 145-160, "keyboard will show ... first responder X"). One simulator run that types into #rep with the hardware keyboard disconnected settles it.

Other suspects I checked and ruled out:
- The parked spare web views wait behind the app's own view (SiteWebView 111-125), so they take no touches.
- The step 7 "keyboard away before the reader opens" exists only in SearchView (289, 380, 433).
- The Escape patch (KeyedWebView, SiteWebView 1054-1100) only adds Escape, Command-[ and Page keys for a hardware keyboard.
- The app sets no keyboardDismissMode or inputAccessoryView on the web view.
- The content rule list blocks other hosts only. The page needs none.

Smallest fix. In KeyView.reclaim(), return when the current responder is a view inside a WKWebView: walk its superviews, or check `r is UITextInput`. Escape in the experiment still works through KeyedWebView. Prove it with a UI test that opens c01, reaches the report panel (Skip), taps #rep, types "test" with the hardware keyboard off, and asserts the value. This touches App/Support/KeyCatcher.swift only.

Other fields hit by the same cause. In the bundled pages, c01's #rep is the only visible text field. About's message form (email, country, phone, message, public checkbox) would be hit, because the reader also carries a KeyCatcher (ReaderView.swift 278-282), but the app hides that form (SiteWebView 445). The app's own search field is a UITextField (PlainSearchField), so it is safe. MessageView, which is unused while the route is .safari, uses SwiftUI TextFields, so it is safe too.

Why no test caught it. No UI test types into a web page. Every typeText call targets the app's own search field (AppListsTests 107, JourneyTests 205-212, ShellTests 527, and others). The Mirror Search tests only open it, time it, or share it (ReaderFlowUITests 300-306, JourneyTests 332-367 and 558-597, Step7ShellFixTests 222-229).

## The testing question, answered first

Five of the fourteen should have been caught by automated testing: the field that takes no typing (14), the text size that seems not to work (4), Continue reading not moving to the newest essay (6), the bar that flips at every change of direction (1), and the viewer's title and icons shifting between pictures (12). They were missed because each test in these areas checks that a control exists or that one step runs. None of them checks what the reader then sees.

- Typing (14): no test types into a page (see 14).
- Text size: JourneyTests.testLargerKeepsBars (UITests/JourneyTests.swift 452-486) presses More > Larger twice and asserts only that More is still on screen. Nothing checks that the text grew. Nothing presses Smaller or the Settings buttons, and nothing runs with the iPhone's own text size above the default.
- Continue reading: AMCore PlaceTests and DeepListsPlaceTests (523-552) check the rule on hand-made data. JourneyTests.testPlaceKeptAfterQuitInReader (488-505) reads one essay and only records whether the strip exists. No test reads a second essay, finishes one, or opens one without scrolling.
- The bar: the tests treat hide-on-scroll as intended ("the bars hide as in the mock", JourneyTests 175), and their helpers swipe down until Back is back (ReaderFixTests 61-71, Step6ShellFixTests 69, S7SBase 168). XCUITest swipes move in one clean direction. A finger reverses by a few points, and the page bounces at its ends. No test counts the flips or measures the paper band.
- Viewer: no test compares the title's centre with the picture's centre across pictures with and without a note.
- The rest (2, 3, 5, 7, 8, 9, 10, 11, 13) are design or content choices, which no test catches. Item 8 has one part a test could catch: the sheet grows before its list scrolls.

## 1. The reader's bar jumps, and nothing shows behind it (DESIGN, with mechanical causes)

- The bars hide on scroll. On an iPhone held upright this is true today, so the step 6 reviewer's correction is wrong there.
  - reader.js onScroll (Contract/reader.js 503-518) posts "bars" for every scroll event that moved more than 6 points since the last one, except inside the 700 to 900 ms after a jump, a text change or a restore.
  - SiteWebView.swift 795-802 turns "down" into hide, and turns "up" or a scroll position under 8 points into show. A tap on the page that is not a link or picture posts "tap" and shows them (reader.js 543).
  - ReaderView.swift 656-659 animates the change over 0.2 s, and line 284 sets `.toolbar(barsShown ? .visible : .hidden, for: .navigationBar)`.
  - The bars never hide in a window 440 to 999 points wide and under 760 tall, which covers a phone on its side (183-187), nor with the system bars on a side edge (164-175), nor under VoiceOver or Switch Control, nor while a page pop-up is open (reader.js 722-737).
- The bar is the system navigation bar on the iOS 26/27 SDK: Back on the left, and Contents, Share and More grouped on the right in the system's glass capsules (ReaderView 285-318, comment 290-292). These are translucent pills, like the Atlantic's.
- Nothing shows behind them because ReaderView 246-263 paints an opaque paper band (Theme.paper) over the whole top safe area: the status bar plus the bar, about 116 points on a recent iPhone. A 10-point fade sits under it once the page has scrolled. Testers A02 and A03 asked for this band. The owner now asks for the opposite.
- The site's .runhead is hidden from the first frame (Contract/reader.css 23). Its "companion" line moves under the date line (reader.js tidyTop 545-600). The site menu and share panel are hidden (SiteWebView 443-479). No second sticky element takes the bar's place.
- The page does not move when the bar hides: contentInsetAdjustmentBehavior is .never (SiteWebView 212), and --am-top is measured once (ReaderView 91-102, 166, 266-273).
- Why it jumps:
  - There is no hysteresis. Any reversal of more than 6 points between two scroll events flips the bar, including the bounce at the end of an essay, which reads as "up". The "end" flag reader.js sends is ignored.
  - The opaque band changes height with each flip, about 116 points down to about 62, so the top edge of the text moves by about 54 points each time.
  - A tap that stops a fling brings the bar back.
  - Each flip makes a round trip from the page to Swift, so the bar lags the finger.
  - On pages 7 and 9 the sticky boxes pin under the full bar height (reader.js 697-718), so the page shows through the gap above them when the bar hides.
- Smallest change: drop the band, or keep it for the status bar only. Then keep the bars shown, or hide them only after a sustained scroll down and never on the bounce. This touches ReaderView 246-263 and 656-659, and reader.js onScroll. Two decisions are his: the band, which testers asked for, and whether the bars hide at all, which the mock asked for.

## 2. About does not match the website (CONTENT plus DESIGN)

- The app shows Pages/f86e93b691ddb2127de9.html. It equals site commit aa3ec31 (15 December) about/about.html byte for byte (/home/claude/site-copy-2). Starter/app.json has no top-level "files" list, so this copy stays unless the live index lists a newer one.
- The reader layer hides the running head (reader.css 23), the site menu and share panel (SiteWebView 444), the "Send a message" section with its whole form (445), and the footer's "Artificial Minds, the main site" link (chromeJS 456-464). It keeps the text, the globe, the signature with LinkedIn, and "Privacy Policy".
- A reader sees no form, no menu and a shorter footer. Settings > "Send a message" opens the form in Safari instead (SettingsView 66-81).
- If he has changed About on the site since 15 December, the older copy alone explains the mismatch. Only he or a site session can confirm. GitHub access to the site repository is refused in this session.
- Smallest change: refresh Pages/ from the current site and list About under "files" in the live app.json. Whether the form shows in the app is his decision.

## 3. None of the website's share options (DESIGN)

- The site's "Share this article" panel (#share-panel) has Copy link, Email (with the description), WhatsApp, LinkedIn, X, Bluesky, More options (the device's own sheet) and an address field. Two buttons open it: the menu's share item, and "Share this article" at the article's end (.sp-end). Example: Pages/3ea2eabdb6a74ba6e50a.html.
- The app hides all of it (SiteWebView 444).
- The app offers a Share icon in the bar, which opens the iOS share sheet with the address and the title (ReaderView 299-306, ShareSheet.swift), and More > Copy link (313). The sheet lists only apps installed on the phone, and its email carries no description.
- The bar hides while reading, and the essay's end has nothing, so a reader who finishes an essay sees no way to share it.
- Smallest change: let the site's end-of-article "Share this article" and its panel show in the reader, or add an end-of-essay Share. This touches chromeCSS 444. Which one is his decision.

## 4. Text size (DESIGN plus one FAULT)

- It lives in two places: the reader's More menu ("Larger" and "Smaller", draft words, ReaderView 307-312) and Settings (two "A" buttons, SettingsView 17-34).
- Each press moves textStep by 0.05, held between 1.0 and 2.0, saved in UserDefaults (AppModel 140, 634).
- The page gets min(textStep x the iPhone's text size / 17, the ceiling) (AppModel 847-848). The ceiling is 1.35, because no piece sets textMax (ContentIndex 220). So the real range is 1.00 to 1.35, which is seven presses of 5 percent.
- reader.js setRoot (51-62) scales the root font size. An open page changes at once (SiteWebView 413-416). A change made in Settings shows on the next page.
- Nothing marks the selection, and no value is shown.
- Why it seems not to work:
  - Smaller at the default does nothing.
  - One step of 5 percent is hard to see.
  - If the iPhone's own text size is above the default, the page is already at the ceiling, and Larger does nothing.
  - FAULT: the Settings "A" keeps raising textStep to 2.0 while the page stays at 1.35, so up to 13 presses of Smaller then change nothing.
- Smallest change: remove Text size from the reader's menu. In Settings, show named sizes (four or five, including one below the default) with the chosen one marked, and keep the value inside the ceiling. This needs strings, and the number of sizes is his choice. A size below the default also needs AppModel's clamp and reader.js changed.

## 5. Settings is unclear (DESIGN)

The tree (SettingsView.swift). Settings is a sheet from the gear at the top left of each tab. Its title is "Settings" in small capitals, with "Done" at the right.
- "Text size" [A] [A]. It acts in place and shows no value.
- Label "Keep for offline":
  - "All essays and experiments" / "Kept on this device, N MB", with no button.
  - "The gallery's pictures" / "N MB", with Keep, Remove, or "Keeping, n of m files".
  - "Not enough space on this device." when the device is full.
  - "On this device now: N MB" (draft words).
- "About Artificial Minds" with a chevron. It closes Settings and opens About in the reader.
- "Send a message" with an "opens outside" icon. It opens Safari.
- "Privacy policy" with a chevron. It closes Settings and opens the policy in the reader.

Every row has the same rule under it, and there is only one heading, so the last three rows look like more offline rows. The chevrons suggest a sub-screen, but those rows leave Settings.

Smallest change: a grouped list with three titled sections (Reading, Offline, About), with the right accessory on each row. This touches SettingsView only, plus headings for his approval.

## 6. Continue reading does not update (DESIGN rule that feels like a FAULT)

- The rule (ReadingPlace.swift 128-135): the newest saved place whose progress is under 0.97 and whose piece is an essay.
- A place is saved only after the reader's own scroll (reader.js 116-117, 503-518) or a chosen jump. An essay that is opened and not scrolled never counts (review R-12). A place in back matter does not replace an existing one (ReadingPlace.swift 120).
- Home reads it live (HomeView 54-87). The widget does not use it.
- The F18 and step 7 changes have no effect here, because a restore posts no place.
- Three ways it fails to move: (a) he finishes essay B, so the strip falls back to an older essay A; (b) he opens B and reads without scrolling; (c) he reads only B's appendix.
- Smallest change: save a place when an essay is opened, and decide what a finished newest essay shows. This touches AMCore PlaceBook, ReaderView .loaded and the tests. The rule is his decision.

## 7. "Also in this project" should read "Companion article" (CONTENT, app only)

- The string is AMCore Util/Words.swift 16. It is used in HomeView.swift 135 and 141 (the VoiceOver label) and listed in DeepUtilTests 526. It shows on open Home cards 2 (pointing to 2b) and 6 (pointing to 6b).
- The site already says "A companion to ..." and "Companion to ..." in its page heads.
- It is one string. Nothing on the site changes.

## 8. Contents is poorly designed and scrolls clunkily (DESIGN plus one mechanical cause)

- Contents is a sheet with the detents .medium and .large (ReaderView 319-325); on an iPad it is a column. Its rows are 17-point serif titles, at least 44 points tall, with an "Appendix" label (725-780). Lists run from 4 to 20 entries.
- What makes it clunky:
  - No presentationContentInteraction is set, so at the medium detent a swipe grows the sheet before the list scrolls.
  - A tap closes the sheet and jumps at the same moment. The jump is instant, with no animation (reader.js 277-282), and is marked by a 1.2 s tint.
  - Nothing in the list marks the current chapter.
  - The button sits in the hiding bar.
- Smallest change: set .presentationContentInteraction(.scrolls), or use one detent; mark the current chapter; and scroll with a short animation after the sheet has closed.

## 9. The Read button is too big (DESIGN)

- HomeView.swift 126-127 uses PillButtonStyle (Theme.swift 67-76): a filled black capsule, white semibold .callout text (16 pt at the default size, growing with the iPhone's text size), 22 points of padding a side, at least 96 x 44 points.
- On a card about 346 points wide, it is the only solid black shape.
- The site's open card has no button: the title and the picture are the links.
- Smallest change: remove the pill, since the title and picture already open the essay (HomeView 103, 118), or make it a quiet text link.

## 10. Search, and no site map (DESIGN)

- Before typing, Search shows the field and nothing else (status tooShort).
- While typing it runs the site's search.js, ported rule for rule (446 of 446 queries agree). Results are grouped by article and ordered by exact title, then all words named, then tier, then score (SearchEngine.swift 899-905). Five or seven lines show per group, with "Show N more". With no results: "Nothing on Artificial Minds has this word."
- No site map exists in the app. site-map.html is not bundled, and LinkRouter.swift 69-84 sends every site-map address to this sheet.
- The Latest and Experiments tabs are the only browse lists, and Search does not link to either.
- Smallest change: under the empty field, and under the results, list every piece with its number, chapters and experiments, built from app.json. This touches SearchView. Its layout is his ("The site map looks like a site map", in the handoff).

## 11. Artist names on the gallery's collection screen (DESIGN, follows the site copy)

- MakerMark draws the maker in each picture's lower right corner: 8.5 pt in the grid, 10.5 pt for Today's picture (GalleryView.swift 172-189). The colour comes from Starter/gallery-marks.json.
- The name comes from app.json pictures[].maker, which is copied from the site's data.js `artist` (NOTES.md 1072).
- The site's collection.html at aa3ec31 also shows the names on the grid (`.imgwrap::after{content:attr(data-artist)}`, lines 91-94 and 1166). So the app follows the site as it stood. The owner now wants the names on the detail only.
- Smallest change: remove the overlay in GalleryPicture, which also serves Today's picture, and keep PictureFace's overlay (PictureViewer 357-367). If the site should match, collection.html changes too.

## 12. Picture detail: the label is off centre and the icons move (FAULT in the layout)

The controls (PictureViewer.swift):
- Close: alone at the top right of a 56-point bar (120-133).
- The picture: a paged TabView of zoomable scroll views with 12 points of padding, in the height left over (52-79, 135-145, 340-352).
- The maker's name: on the picture's corner, where it zooms with the picture (360-367). The site keeps a fixed copy while zoomed (collection.html 236-244).
- The title row, 56 points tall: the title (20-point italic, up to two lines, may shrink to 70 percent) centred inside the space it gets, then "i" (44 x 44, only when the picture has a note), then More (44 x 44: Share, Copy link, Save to Photos) (151-195).
- Below: the arrows (52 x 52) at the ends, and "n of 99" with the position line. The note replaces them when it opens (205-218, 309-337).
- The column is as wide as the picture but at least min(width minus 24, 560). On an iPhone that is the full width minus 24.
- On a phone held sideways (height under 600), the controls stand in a column at the right.

Why it moves: the title is centred after the two buttons. That puts it about 52 points left of the picture's centre with a note, and about 26 points left without one. 19 of the 99 pictures have no note, so as he swipes, the "i" comes and goes, More moves by 52 points, and the title shifts. A long title also shrinks. On an iPad the column follows each picture's width, so the arrows move too.

The site centres the name between equal invisible spacers and places i and the dots absolutely at the right (collection.html 265-300).

Smallest change: put an equal spacer on the title's left, always reserve the "i" slot, and fix the column width. This touches PictureViewer.swift only.

## 13. The Still Point intro page is missing (OMISSION; no recorded decision)

- stillpoint/stillpoint.html ("Still Point", "A Catalogue of Ninety-Nine Works", the epigraph, a link into the collection) is not bundled. Neither is collection.html.
- app.json piece 1 points at stillpoint.html, and LinkRouter sends a gallery piece and the collection page to the Gallery tab (LinkRouter.swift 111, 138-142). So Home card 1, and every link to either page, open the tab. The tab starts with Today's picture, then "The Collection" (GalleryView 4-8, 45-60).
- Nothing in the app reaches the intro.
- NOTES.md 612 only observes "The gallery's story page (stillpoint.html) never shows in the reader: the app routes it to the native Gallery tab." The tab follows the mock. NOTES.md, HANDOFF.md and LATER-DECISIONS.md record no decision of the owner to drop it. It is an omission that came from the mock.
- Smallest change: bundle stillpoint.html and add an "About Still Point" entry at the top of the Gallery tab, or set its words natively above Today's picture. Which one is his decision.

## NEW STRINGS
None written. The proposals in 4, 5, 13 and the Settings headings would need strings for his approval.

## Added by the coordinator, 18 December 11:31 New York (not yet diagnosed)
15. The owner's words: "logo on top of the app is way too big. So is the settings icon and the search". Home's top row: the logo, the Settings button and the Search button are too large. To be measured in points and redrawn smaller in the design round.
16. The owner's words (11:33): "On the iPhone drilling into a book should not be a popup, it should navigate to the page and the user should be able to come out." The AI-Future Canon (page 7): a tap on a book opens the site's pop-up (.modal). On the iPhone he wants a pushed page with a way back. To be designed: a native detail screen from canon-data.json, or the site's pop-up shown as a full page with the reader's Back.
17. The owner's words (11:34): "Not every page needs contents". The reader shows the Contents control on every page. It should show only where a page has real chapters; which pages those are (a rule such as three or more headings, or a list he sets) is to be proposed in the design round.
18. The owner's words (11:36): "Keep the appendix collapsed and say something like \"show appendix\" etc button with maybe the names of the sections in it." Essays with appendices (for example How Attention Works, appendices A to D): the appendix starts collapsed behind a button that names its sections. The button's words need his approval. Decide whether this is done on the site's pages (then it also changes the website) or in the app's reader layer.
19. The owner's words (11:36): "At the end of the article should be further reading with links to other articles". The site has read-next data (read-next.json, set by the menu tool); check whether the site's pages show a read-next block and whether the app hides it. To be designed: the end of an essay in the app shows further reading with links to other essays.
20. The owner's words (11:38): "Hero Images are getting chopped off in the \"LATEST\" screen". The Latest list crops each essay's hero picture (a fixed frame with aspect fill). Likely a fault of fit: find the frame's aspect ratio and content mode, and show each picture whole or with a crop chosen per picture.
