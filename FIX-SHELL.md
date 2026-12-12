# Fix shell: verdicts (second fixer, branch `fix-shell`, from cf22332)

Scope: the native shell and the picture viewer (findings of /home/claude/blind/ROUND1.md, sections A, B, C).
Verified means: seen in the tester's evidence (screenshot, video frame, tree or audit line) AND the cause found in the
code at cf22332 (Home, Gallery and Latest code did not change between 253ceab and cf22332, apart from the icons), or
re-seen in the green cf22332 CI run 48869488467. Proof of each fix: the UI tests in `UITests/ShellTests.swift`
(screenshots `<device>-S<id>-...`) on this branch's workflow `.github/workflows/fix-shell.yml`.

Commits: d640f03 (first engineer's shell hunks of d605c8a, taken and reviewed), f9afb0f (Home), 8f7db14 (viewer),
eec5786 (shell, lists, settings, search, AMCore), af48ba4 (tests, workflow); later fixes are listed in their rows.

| id | verified | how | verdict | commit |
|---|---|---|---|---|
| A01 | yes, on 253ceab | Tester A's video, run 4: the screen stood still from frame 329 to 357 (14 s at 2 fps) after the tap on band 3, then finished by itself. Not seen in cf22332's CI (card 3 after card 2 opens cleanly). The test switch only stops a card's motion 8 s after it opens; card 2 had been open 21 s, so its motion was already still, and the stand-still was not the switch stopping a motion. A person can reach the same steps (open a card, scroll, open another): treated as reachable. | FIXED (hardened): the scroll that follows an opening now starts after the new layout is known instead of in the same transaction as the closing and opening transitions. Test `testA01CardAfterCardAfterAScroll` repeats the tester's steps (with a scroll) and checks card 3 open and card 2 closed within 2 s. Cause not proven on a device: watch it on TestFlight. | f9afb0f |
| A04 | yes | cf22332 code: the SE turned to landscape is 667 wide, so Home swaps from bands to the list-beside-card layout, a new scroll view at its top. | FIXED: the first engineer's `homeTopCard` (scrollPosition) and open card kept in the model, reviewed and kept. Test `testA04TurnKeepsThePlace`. | d640f03 |
| A05, B-15, C-05 | yes | Titles drawn at 15 to 16 pt with 18 % extra line spacing in a band of fixed height; three lines did not fit, so SwiftUI ended them with "…". The first engineer's fix shrank the title to 72 %: on the SE that is 11 pt, smaller than the website's smallest (13 pt), and at large sizes it still cut. | FIXED my way: the title wraps as the website's `.c-title` (its size formula clamp(.77rem, 4.1vw, .94rem), tight leading, no extra spacing) and never shrinks or ends in "…"; a band whose title needs more lines grows just enough (the slice is cropped by the website's frame rule for that height). Screenshots `S A05-*` on SE, iPad, Duo. | f9afb0f |
| A10, C-17 (X) | yes | Audit: Close 18.5 x 17.5; the 44-pt frame was outside the button's label. | FIXED (first engineer's frame inside the label, kept); test asserts 44 x 44 and records the hit-area audit. Reader Back 18x36: first engineer's. | d640f03 |
| B-16, B-17 | yes | B19 and B02 evidence; same cause as A05, and the number column was 34 pt wide. | FIXED: titles wrap and bands grow; the number keeps its own width ("10" whole); at the accessibility sizes the title takes the band's width and the slice sits under it, so no word breaks. The iPad tab bar hiding Experiments behind a chevron at XXXL is the system's floating tab bar: LEFT (see "Left" below). Screenshots `S B16-xxxl-*`, `S B16-ax5-*`. | f9afb0f |
| B-12 | yes | B07; cf22332's Latest still phone rows (cf22332 iPad screenshot); Experiments already cards. | FIXED: from 700 pt Latest shows the website's cards (pale tile, 1-pt border, 13-pt corners: the Experiments tab's look) two or three to a line under each month, in a column up to 1100 pt; Experiments in the same column, its "From the essay" card no longer a bar across the screen. | eec5786 |
| B-10 | partly (not seen again on cf22332 by tester B, run 5) | B08: the sidebar's selected row grey or gone while the list scrolls. That is the system sidebar's unfocused-selection drawing; the app does not draw the sidebar. | LEFT: system behaviour, screenshot `S B10-*` for the owner. | – |
| B-11 | yes | All tab icons were template images, and the sidebar tints templates with the tab view's tint (red). | FIXED: unselected tab icons drawn in ink and not tinted; only the selected tab's icon is a template, red in the tab bar and white on the sidebar's selected row. | eec5786 |
| B-21 | yes (evidence) | B20: the system's floating tab bar at a 680-pt window scrolls; the app sets no width for it. | LEFT: system tab bar. Removing the sidebar toggle (`.tabBarOnly`) would make room but also removes the sidebar and changes the Duo's rail, which the owner chose (NOTES, sitting 7): owner's call. | – |
| B-22 | yes | B09: the serif title in the bar had no shrink and was cut. | FIXED: the title shrinks (down to 60 %) before it would ever be cut. Not reproduced in CI (no narrow window in a test). | eec5786 |
| B-06, C-12 | yes | B04 (Pro 13: 1008 to 962 px) and C's Duo pair: the note was inserted into the same column, so the picture's flexible box gave up its height. | FIXED: the viewer's boxes have heights worked out from the window alone; the note opens in the space of the arrows and the place line, which it replaces while open. Test asserts the picture's frame identical before and after. | 8f7db14 |
| B-07 | yes | No key commands, no pull gesture in the viewer. | FIXED: left and right arrow keys, Escape, pull down to close. Run 48906633311 showed SwiftUI's keyboard shortcuts and the first pull did nothing in the cover: now a UIKit key catcher answers Escape and the arrows, and the scroll view's pan waits for the pull. Tested again in the next run. | 8f7db14, 40cb5e4 |
| B-08 | yes | A SwiftUI pinch and double tap sat on a view inside the page view; the page view took the touches. | FIXED: zoom in a UIScrollView inside the picture's own box (pinch, double tap, pan while zoomed; it clips, so the picture never goes under the controls). Tested: frame grows on double tap. | 8f7db14 |
| B-09 | yes | Controls capped at 760 pt under a 1000-pt picture. | FIXED: the controls' column is the picture's width (at least 560 pt). Tested on the 13-inch. | 8f7db14 |
| C-06 | yes | The viewer asked for the 1200-px file, then the original; offline neither is kept, so the tint box stayed. | FIXED: the gallery's small copy (shipped and kept) stands in; with none, the app's own line "This needs a connection." in the box; the picture comes in by itself when the connection returns. Test offline on a first launch. | 8f7db14 |
| C-11 | yes | `save` returned silently on refusal and on success; nothing remembered a save. | FIXED: "Saved to Photos" in place of "n of 99" for 3 s (and announced); a picture saved before asks first ("Already saved to Photos." Save again / Cancel); refused: "Not saved: Photos access is off." with Settings / Cancel. NEW STRINGS. Test covers all three. | 8f7db14 |
| A08 | yes | 99 pictures in two columns left one alone. | FIXED in AMCore `GalleryGrid`: a last row of one joins the row before, which fills the width; unit test checks every row fills the width. | eec5786 |
| A09 | yes | The system's scroll to top stops short in the gallery (its list sits in a GeometryReader). | FIXED: re-tapping the tab shown scrolls Gallery, Latest and Experiments to their top. Tested. | eec5786 |
| A11 | yes | Tree: a button inside a button (an accessibility container wrapped round the Button). | FIXED (first engineer's line, kept); test asserts no button inside. | d640f03 |
| B-20 | partly | Keep: 36.5 x 18 (label only) real. A/A: the audit and the tester's own frames show 44 x 44 each: false alarm (they look small because the glyphs are 14 and 20 pt). | FIXED Keep and Remove: the pill is the label (at least 64 x 44). Tested. | eec5786 |
| C-15 | yes | `keepProgress` is also set by the app's own keeping of the newest pieces. | FIXED: the line shows only while a set the reader asked for is kept. Tested after 20 s. | eec5786 |
| C-18 | yes | 19 MB counted the whole store (pictures, Home's drawings); 1.0 MB only the newest pages' HTML. | FIXED: the app's own share is counted as the store counts it (everything when nothing is asked; the store less the kept sets otherwise). No word changed. | eec5786 |
| B-24 | yes | Return ran the search but kept the keyboard up. | FIXED: Return searches and puts the keyboard away. Tested. | eec5786 |
| B-26 | yes | B13: the iPad's shortcuts bar AutoFill chip under SwiftUI's TextField. | FIXED: the field is a UITextField with no shortcuts bar groups, no content type, no corrections. Screenshot. | eec5786 |
| C-16 | yes | Count and Clear in one run of grey small capitals. | FIXED: a hairline between them. Screenshot. | eec5786 |
| B-19 | yes | No shortcuts anywhere. | FIXED in my area: Command-F (search), Escape on Settings, search and the viewer (UIKit key commands), arrows in the viewer. Command-comma was tried and dropped: on the iPad it is the system's and opened the system's Settings app (run 48906633311). The reader's keys: a hook for the first engineer (below). | eec5786, 8f7db14 |
| B-14 | yes | Three bar styles. | FIXED in my area: Settings' and search's Done bare like the tab bars' items; the viewer already bare. For the first engineer: the experiment screen's "Close" and title should match (bare item, title in small capitals Iowan 17 as the tab screens), and the reader's round glass Back (left as the owner's sitting 8 decision unless he says otherwise). | eec5786 |
| C-07 | yes | The row's action did nothing when set back. | FIXED: an alert with the app's own words "This needs a connection." and OK; VoiceOver hint the same. Tested offline. | eec5786 |
| C-13 | yes | Tester C's screens file: the window stays 466 x 678 with orientation 3; the app allows every orientation (Info.plist). The Duo's cover display does not turn its window: system. Its clock and the tab rail stand on the cover's side edge in every posture, which is how the system lays out that display. | LEFT, deliberate (system): it already reads as a fixed layout. Nothing for the app to change. | – |
| A12, B-27 | yes | Audits. | Real and FIXED: text clipped on Home's titles (A05), hit areas (A10, B-20). FALSE ALARMS: "Contrast failed" on band titles, numbers and rows that sit under the translucent floating tab bar or beside a picture (ink #111 on white is 18.9:1; the audit samples the pixels under the glass); the model names on pictures (drawn on the picture in the website's colours by the owner's rule); `app-trace` (a Debug-only test label). "Dynamic Type partially unsupported" on the Iowan titles: they do scale (`Font.custom(_:size:relativeTo:)`, seen in the XXXL and AX5 screenshots); the model name is fixed by design. | f9afb0f |
| A15 | yes | Same cause as B-06 (the note took height from the picture), portrait and landscape. | FIXED with B-06. | 8f7db14 |
| A16 | yes | Copy link and Save to Photos changed nothing on screen. | FIXED: "Link copied" (existing words) and "Saved to Photos" (NEW) stand for 3 s where "n of 99" stands, and are announced to VoiceOver. | 8f7db14 |
| A17 | yes | No pull gesture. | FIXED with B-07: a pull down of 120 pt (or a quick flick) closes. Tested. | 8f7db14 |
| A18 | yes | Landscape on the Pro Max: title row, arrows and place line stacked under the picture took most of 440 pt. | FIXED: a phone on its side shows the picture at the full height on the left and the controls in a column at the right; nothing on the picture (test `testViewerSideways`). | 8f7db14 |
| A20 | yes | The row read the ledger ("kept") at once while the keep loop ran; the size was read only at the end. | FIXED: the kept row says "Keeping, n of m files" until the loop ends, then "Kept on this device, …"; "On this device now" is read again as the files arrive. The separate Keeping line is gone (its words now in the row). | 9ae7a92 |
| A22 | yes | "1.0 MB." broke between number and unit. | FIXED: a no-break space in `Words.megabytes`. The draft and developer-sounding strings in Settings are listed for Pundir below; no word changed. | 9ae7a92 |
| A21 | yes | The list scrolled under a field with no backdrop. | FIXED: the field and its note sit on paper above the list, which is clipped. | 9ae7a92 |
| A23 | yes | The sheet's content ran the full width. | FIXED: search's content in a column of at most 720 pt, centred. | 9ae7a92 |
| C-21 | yes | Nothing saved the tab or places across a quit. | FIXED: the tab, Home's top band and open card, and the gallery's top row come back after a quit (UserDefaults; under UI tests only with `-uiTestingRestore`). An open picture is NOT reopened (agreed with the first engineer: no reader or viewer reopens at launch): the app returns to the Gallery at the row of the picture last shown, and closing the viewer also leaves the gallery at that row. Latest and Experiments come back to their tab at the top (short lists). Tested by quit and relaunch. | 9ae7a92 |
| A24 | yes (cf22332) | Tester A's AX5/XXXL shots; my first fix let the band grow but at AX5 the slice still left too little width. | FIXED: a band's number and title follow the text size up to XXXL and stop there (a band is a compact label; the open card and the reader carry the reading); titles wrap by whole words and the band grows; more room between number and title. The stacked layout of my first commit is gone. | d9b6aa7 |
| A25 | yes | The drawing kept its 112 pt beside the title. | FIXED: at the accessibility sizes the drawing goes under the title (phone rows and wide cards). Screenshot at XXXL and AX5. | d9b6aa7 |
| A26 | no (not mine) | Contents rows wrap in tester A's screenshots; the audit's "Text clipped" is a probable false alarm (the audit flags any multi-line label whose frame it predicts would grow). First engineer's area: not changed. | LEFT, probable false alarm, for the first engineer. | – |
| A27 | yes | `Theme.serif` and `Theme.sans` ignored Bold Text. | FIXED: with Bold Text the serif takes Iowan Old Style Bold (and Bold Italic), the sans its next weight; the tabs redraw when the setting changes. No face lacks a heavier weight among the app's fonts; the model's name on pictures stays as drawn (fixed by design). Not shown in CI (no Bold Text switch in the tests). | d9b6aa7 |
| A28 | partly | The introduction scaled to AX5 without limit. The endless activity: not reproduced here (no Mac); the likeliest cause is the serif title in the navigation bar's centre growing to about 76 pt at AX5 and the bar re-measuring it; the system caps its own bar titles. | FIXED: bar titles capped at XXXL as the system's are; the introduction grows no further than AX1 (about one screen on a phone), so the cards follow it. The AX5 test records how long a step takes, to show whether the app goes idle. | d9b6aa7 |
| B-28 | yes (cf22332, tester B run 5) | Five 140-pt cards in one row at the top of the 13-inch, the rest empty. | FIXED: the Experiments tab is one column (up to 760 pt) of the website's cards laid on their side: the drawing on its pale tile at the left (up to 240 pt wide on an iPad), number, title and line beside it; the five fill the iPad's height. | 3d35d83 |
| B-29 | yes | All icons red: the unselected ones were templates tinted by the sidebar. The filled "current" drawings were used for the selected tab only, as Astra's README says ("current variant for the selected tab and default for the others"). | FIXED (with B-11): unselected icons in ink; only the selected one is a template (red in the tab bar, white on the sidebar's red row). The filled clock: judged from the sidebar screenshot of this run (see report); not redrawn. | eec5786 |
| B-30 | yes | Two columns at 375 left card 5 alone; 3 + 2 at 654; the essay card's 70-pt drawing beside a full-width row. | FIXED with B-28: one column at every width, so no row is uneven; the essay's card uses the same larger drawing. | 3d35d83 |
| A29 | yes (evidence) | The count (fixed size) and Clear took the field's line at AX5; the empty-state note had no vertical room. | FIXED: at the accessibility sizes the count and Clear stand on their own line under the field, Clear never breaks, the note wraps whole. | ff5d55e |
| A30 | yes (evidence) | The viewer's words grew without limit inside its fixed boxes. | FIXED: the viewer's words follow the text size up to XXL (the boxes stay fixed so the picture never moves; the note scrolls in its space). | ff5d55e |
| S-01 | – | Widget tap on a cold launch. | HANDED to the lead engineer (cold-start routing for every incoming address). | – |
| S-02 | yes (reading) | A picture asked for from outside while a sheet or the reader is up. | HANDED to the lead engineer with S-01 (incoming-address code); not changed here. | – |
| S-03 | yes (reading) | Every pass set the one progress, whatever it fetched. | FIXED: the pass publishes the sets its kept files belong to; only those rows say "Keeping". | ff5d55e |
| S-04 | yes (reading) | A full store left "Keeping" for ever; "Not enough space on this device." never shown. | FIXED: a full store ends the pass, clears the progress and shows the drafted line (not a new string). | ff5d55e |
| S-05 | yes (reading) | "Kept" followed the request, not the files. | FIXED: a set whose files did not all arrive reads as its size alone with Keep offered again (no new words). | ff5d55e |
| S-06 | yes | Same as A30. | FIXED with A30. | ff5d55e |
| S-07 | yes (reading) | Small-copy fallback, no guard against a second tap. | FIXED: never the small copy (offline: "This needs a connection."); a second tap while saving does nothing. No "Saving…" line (would be a new string). | ff5d55e |
| S-08 | yes (reading) | Last picture beat the last scroll; closing scrolled even for one picture; rows keyed by column count. | FIXED: a scroll clears the picture; rows noted by their first picture's id; closing scrolls only when the viewer ended on another picture. The scroll is noted, not driven. | ff5d55e |
| S-09 | yes (reading) | Band 1 noted as the place hid the introduction on return. | FIXED: band 1 at the top, or no band in view, is noted as the top itself; test `testC21…` checks the introduction after a pull and a relaunch. | ff5d55e |
| S-10 | yes (reading) | A live scrollPosition binding was a second driver of the scroll during card animations. | FIXED: the place is only noted (visibility of the bands), never driven; restore by one scroll on appear. Test `testA01RapidTaps` taps three bands within a second. | ff5d55e |
| S-11 | yes (reading) | A tap on the open column closed every card. | FIXED: only a closed column opens on a tap; the open card is kept in the model. | ff5d55e |
| S-12 | yes (reading) | Heading column at a fixed 1150. | FIXED: the heading stays only while the open card keeps 420 pt. | ff5d55e |
| S-13 | yes (reading) | Latest's sections only on appear. | FIXED: recomputed when the index changes, with "New" from the earlier visit. | ff5d55e |
| S-14 | yes | Same as A29. | FIXED with A29. | ff5d55e |
| S-15 | – | C-04, Try again on the first-launch screen: the fix is in `start()` (network and loading). | LEFT for the lead engineer (network states). | – |
| S-16 | yes | Keep for offline 30 pt. | FIXED: 44 pt. | ff5d55e |
| S-17 | yes | Reduce Motion only in bands. | FIXED in the split and columns layouts. | ff5d55e |
| S-18 | yes | Open band shown by red alone. | FIXED: selected trait. | ff5d55e |
| S-19 | yes | Experiments' labels without the line. | FIXED: the line is read too. | ff5d55e |
| S-20 | yes | No VoiceOver escape in the viewer. | FIXED: escape action. "Picture 12" names: LEFT (better names would be new words: proposal "Previous picture", "Next picture" for Pundir). | ff5d55e |
| S-21 | yes | Arrow keys gone while the note is open. | FIXED: the keys hang on hidden buttons that are always there. | ff5d55e |
| S-22 | yes | First frame showed picture 1. | FIXED: the viewer starts on the chosen picture. | ff5d55e |
| S-23 | needs a run | Command keys while another presentation is up. | LEFT: to check on the iPad (the tab screen's toolbar is under the cover, so the keys should not fire). | – |
| S-24 | yes | Sheet titles not capped. | FIXED: capped at XXXL. | ff5d55e |
| S-25 | yes | Rebuilding the tabs on Bold Text lost state. | FIXED by removing the rebuild: the app's fonts take the weight Bold Text had at launch and as each screen redraws; a full live switch would need a font helper through the environment (LEFT, small). The search field's UIKit font: LEFT. | ff5d55e |
| S-26 | – | Red "New" and red "Remove". | LEFT: owner's call ("New" in red is the mock's, approved in sitting 3; Remove is the system's destructive red). | – |
| S-27 | – | Increase Contrast. | LEFT (polish for 1.1). | – |
| S-28 | – | A/A as one adjustable control. | LEFT: needs words ("Smaller", "Larger" are drafts already listed). | – |
| S-29 | yes | Re-tapping Home did not go to its top. | FIXED: Home handles the tab's re-tap. | ff5d55e |
| S-30 | – | Today's picture across midnight. | LEFT (polish). | – |
| S-31 | yes | Stand-in tiles decoded again. | FIXED. | ff5d55e |
| S-32 | yes | Settings button under Screen Time. | FIXED: no Settings button when restricted. | ff5d55e |
| S-33 | – | Note line appearing while typing. | LEFT: owner's call (tester B saw nothing move at 253ceab). | – |
| S-34 | yes | Hygiene. | FIXED: the unused ExperimentCard removed. LEFT: WidgetPreview in Release (small), `model.index!`, cached tab bitmaps. | ff5d55e |
| S-35 | partly | The cause of A28 is not in the code; my caps may not touch it. | LEFT open until the AX5 run's timings say whether the app goes idle. | – |

## NEW STRINGS, need Pundir
- "Saved to Photos" (viewer, after a save)
- "Already saved to Photos." with buttons "Save again" and "Cancel"
- "Not saved: Photos access is off." with buttons "Settings" (existing word) and "Cancel"
- "Not saved." (a save that failed for another reason)
- "OK" (closes the alert "This needs a connection." on a set-back piece in Latest)
Reused words in new places (Pundir may want to see them there): "This needs a connection." (alert title and VoiceOver hint on a set-back piece in Latest; the viewer's line when no copy of a picture is on the device; the viewer's line when Save to Photos has no connection); "Link copied" (the viewer's Copy link); "Keeping, n of m files" (now in the kept row, draft); "Not enough space on this device." (drafted in sitting 1, shown for the first time); "Settings" (button in the Photos alert).
Proposed, not built (would be new): "Previous picture", "Next picture" (the arrows' VoiceOver names, now "Picture 12"); "Saving…" (while a large picture downloads).

## Settings: draft or developer-sounding strings (A22), for Pundir; none changed
- "On this device now: 19 MB" (marked draft in the source). Proposal: "On this iPhone: 19 MB" (the device's own name, as Settings > General > Storage says it), or remove the line and keep the per-row sizes.
- "Keeping, 15 of 29 files" (draft: counts files, not bytes). Proposal: "Keeping… 15 of 29".
- "Kept on this device, 29 MB". Proposal: keep.
- "The app also keeps the essays you open and the three newest, with small pictures for Home and the gallery: 1.0 MB." Proposal: keep (the number now agrees with the line above).
- VoiceOver names "Smaller" and "Larger" for the two A buttons (draft since sitting 1). Proposal: "Smaller text", "Larger text".
- VoiceOver hint "Opens in Safari" on Send a message. Proposal: keep.
- The Photos permission line "Saves the picture you chose to your photo library." (draft since sitting 1). Proposal: keep.

## Needed from the first engineer (one line each)
- Reader keys (B-19): a hook `ReaderView` can call: Escape and Command-[ to go back, Space / Shift-Space and down / up arrow to scroll by a screen or a line (reader.js `scrollBy`), Command-F to open search; I will not touch the reader for it.
- Bars (B-14): the experiment screen's Close and title in the tab screens' style (bare item, Iowan small capitals 17).

## Left
- B-10 (system sidebar's unfocused selection), B-21 and the tab bar part of B-16 (the system's floating tab bar runs out of room; the only change that frees it removes the sidebar and the Duo's rail: owner's call), C-13 (system).
