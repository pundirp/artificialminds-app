# The opening with the television: handover

Branch `fable/gloss-opening-1231-m55`, 31 December 2026, cut from 19a8b488. The icon is on `fable/gloss-icon-1231-m54`.

## Done

- The television plays for 1.28 seconds and becomes the drop of the opening that was there. The numbers are in `LogoArrival.swift` (AMCore), the
  drawing in `App/Support/GlossArrival.swift`, the one clock in `App/Support/Opening.swift`. `NOTES.md` has the reasons at its end.
- Changed in Astra's code, because each was a fault or a cost:
  1. The window's reflection on the glass broke off in a straight line as the eyes turned. The pieces with the eyes carried its corner along. It stands still now.
  2. The red over the television's sides went in one step while a third of it was still in the window, on a wide window. It now goes outside the window.
  3. The three holes end in the drop's own shape, which is not quite a circle.
  4. The pictures are JPEG files, 0.7 MB for 4.8 MB of PNG. They are read only when an opening plays, unpacked beside the main thread, and let go at the drop.
  5. Astra's patch switched the television off in every UI test. It plays there now, and `-uiTestingOpeningAt -775` stops it 775 ms before the drop.
- Tests: `testItBeginsWithTheTelevisionOfTheIcon` is new, `testWhateverTheReaderDoesEndsItAtOnce` has a finger, a scroll and a key on the television, and
  four unit tests stand in `LogoOpeningTests`. The line in `Tests/tree/DECISIONS.md` says WAITING.
- The quick check on GitHub was green on 8f9ee106 (run 53033482214), with the unit tests.

## Open, and not claimed

- **This branch's app code was never compiled.** The quick check has no Xcode. Only Astra's own version was built, on the look branch.
- **The new screen test and the longer one were never played**, and no fault was planted for them. Play them with
  `gh workflow run full.yml --ref fable/gloss-opening-1231-m55 -f only="opening-begins-with-the-television opening-gives-way opening-plays-once"`.
- A second agent has to read the branch before it goes to main.
- Not looked at: how sharp the drawing is on an iPad (1024 points drawn up to 2322 points wide), missed pictures, memory, the time until Home can be used,
  the iPhone Duo, an iPad on its side and in a narrow window. The drawings that I saw of those windows came from a script and not from the app.
- The launch screen is white, as before. What the films show about it, and the choice, is the owner's.
- A tap on the television ends the opening and also reaches the Home under it, as a tap on the drop does. The branch `fable/gloss-opening-1231-m55-tap` has a proposal
  in which it does nothing else. It is one commit, never compiled and never played.

## How to film again

`fable/gloss-opening-1231-m55-look` is scratch and never for main. A push there that changes a file in `.github/m55/` starts the workflow `m55-look` on the owner's Mac.
Look at `gh run list` first, and give way to a merge gate.
- It builds Astra's version once and makes four copies of it: `today` (no television, the old icon), `white`, `red` (a red launch screen) and `tv` (the television in the launch screen).
- `plan.sh` says which device plays which copy and which starts: cold, article, link, still (Reduce Motion), addwidget, widget. `UITests/M55Film.swift` taps the icon.
- `gh run download <run> -n m55 -D <folder>` brings the films. The text file beside each says when it began and when each tap came.
- Release builds in that branch ask the live site for nothing.
