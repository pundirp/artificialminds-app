# QA-010 and QA-019 | Source links and experiment text size

**Independent retest pending.** Task `ios-interact-1221-i1`, Astra / Notes QA i1. Started from [astra/candidate bdb1572](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79). That revision has 43 commits over main dd24f65 and none missing. [Repair e6e8e56](https://github.com/pundirp/artificialminds-app/commit/e6e8e56dbf5ebe460a84b6db23fe8a41de0ab338) on `astra/ios-interact-1221-i1`. Lead QA controls the simulator. No device or simulator actions in this workstream.

## QA-010 reproduction and retest

Medium severity, all sizes and orientations. Source finding on the shared reader. No interactive result or screenshot claimed.

1. Launch offline. Open *Your Order Is on the Truck*. Jump to chapter 1, Context window.
2. Tap superscript 2 after “the weights stay fixed”. Inspect the source sheet and tap the address for *A Talking Machine of Your Own*.
3. The original sheet rendered a plain string. The expected interaction opens the bundled essay and Back returns to superscript 2. Swiping the sheet away without selecting a source must leave the reader alone.
4. Check source 1 in *Who Learns Faster* for distinct citation and address styling. Do not follow external links from tests. Test a repeated tap, long text, large text, dismissal and rotation.
5. Run `ArtificialMindsUITests/SourceNoteTests/testFollowBundledSourceAndReturn` on an isolated simulator. Capture the sheet, destination and return. Review the actual screens. The new test keeps app-only attachments with those three names. Collect before and after captures independently.

## Change and evidence

The version 1 bridge already supplies links. [reader.js](https://github.com/pundirp/artificialminds-app/blob/bdb15728f0f79e53319a3b30de562e049625ff79/Contract/reader.js#L682-L689) prevents citation navigation and sends the text and destinations. [SiteWebView.swift](https://github.com/pundirp/artificialminds-app/blob/bdb15728f0f79e53319a3b30de562e049625ff79/App/Reader/SiteWebView.swift#L890-L892) dropped link data and [ReaderView.swift](https://github.com/pundirp/artificialminds-app/blob/bdb15728f0f79e53319a3b30de562e049625ff79/App/Reader/ReaderView.swift#L315-L318) displayed plain text. The two Swift files now retain valid web links inline and use the existing link router on selection. The sheet dismisses before the reader pushes the destination. External actions are blocked by the offline test switch. No copy, bundled pages, contracts or shared JavaScript changed.

Swift checks extracted 55 source entries from Toddler and 82 from Truck. All 137 preserved their text and all 139 link labels and URL destinations matched after conversion of internal addresses. Six unsafe or unsupported destinations were excluded. Repeated labels preserved order. Both changed Swift files parsed. The UI test type-checked with the installed iOS 27.3 simulator SDK. An isolated SwiftUI sheet harness with bindings passed strict type checking. The local sandbox blocked SwiftUI State macro expansion, so this does not establish an app build. No UI test runs in this workstream. A different agent must verify both baseline and repair and inspect UI evidence.

## QA-019 | An open experiment keeps its former text size

Lead QA reproduced this on iPhone SE. [Register and simulator evidence](ios-lead-1221.md). [Repair 12c2541](https://github.com/pundirp/artificialminds-app/commit/12c2541fca75c03940e58a4e8c6ee71fa8ed59ce) includes the previous QA-010 repair. Independent retest pending.

1. On the unchanged candidate open Human or Machine at standard size, make a guess, then change the reader text to maximum without closing the experiment. Return to standard.
2. The page stays at its former size in both directions. It should update immediately within the experiment's size limit while retaining the guess, progress and current reading location.
3. Independently repeat on the repair. Check choice wrapping, then rotate and return. Repeat with unfinished text in Mirror Search and check the keyboard, focus and field actions. Check annotation alignment in Where the Light Begins. Try changing size during initial load.

The experiment skipped updates after its first document script. The isolated script now remeasures from page CSS, restores the default styles at standard size, reflows choices, and asks diagrams to measure again. The existing document remains loaded. The visible element used for scroll adjustment is a heuristic and needs device testing.

Swift parse, an isolated iOS SDK typecheck of the updated sizing method, and the offline script fixture in V8 passed. The fixture exercises three starting sizes, repeated changes, return to default, a simulated visible input and a viewport width change. Run `node tools/test-experiment-type.js` from the repo root to repeat. A mock cannot verify the actual WebKit keyboard, rendering, or state. No full build or simulator test in this workstream.

## Reader exploration checklist

These checks come from bundled sources and have no pass result here. For all eleven essays test Contents, current chapter, a partial scroll, rotation in both directions, text scaling, offline reopen, both Read next targets, Back, Copy link and expansion of the five Share destinations. Send nothing. Test every appendix from both the inline disclosure and Contents where available.

| Essay | Additional checks |
| --- | --- |
| Can Artificial Minds Feel? | Four experiment cards in chapter II, fifth in chapter IV, Sources, companion Law. Compare the five returns from experiments. |
| Artificial Minds and the Law | Select and switch state tiles. Close the detail. Expand all 50 states. Check both appendix sections. |
| Who Learns Faster | Four stage comparisons, figure 11, citation pair 1 and 2, both appendix sections. |
| A Likely Story | Passage A or B, Sure or Not sure, both Pangram scores, Twain separation, mixed passage, Humanize and score each rewrite. Next move and Show all moves. Three appendix sections. |
| A Talking Machine of Your Own | Open the 1958 scan from the image and the label. Scroll the enlarged page and close inside and outside. Glossary and links to networks 6 and 8. |
| Who Killed Aldous Finch? | All three horizontal chair rows, seven Contents entries and selection in later chapters, Attention link. |
| How Attention Works | Five horizontal diagrams, watermark deep link to A Likely Story, five appendix sections. |
| The AI-Future Canon | Top shelf, all three filters in Next 50, ranking table, book detail, Back at the correct row and active filter, advice section. |
| Your Order Is on the Truck | Weights model selector and percentages, chapter 1 citation 2, figure 12 hidden-text toggle, four appendix sections. |
| Folding a Protein, Folding a Shirt | All twelve network cards and their chapter targets, rotation at AlphaFold 2, three appendix sections. |
| Same Camera, New Lens | Both sideways tables, figures and strip placement, all five appendix sections. |

| Experience | Interaction sequence |
| --- | --- |
| Mirror Search | Begin, time an early tap, Advance, Skip, test whitespace, 120 characters, Return, File it, Keep it to myself, both delayed reports, Share dismissal, Close and Escape. |
| Human or Machine? | Reveal with 0, 1 and 10 choices on separate attempts. Change a guess. Check the score, revealed faces and scroll after the delay. |
| Grammar Trap | Lift all four subjects rapidly in a different order. Check tray, captions and summary. Restore, lift one again, inspect stale summary. |
| Stitched Movie | Start, Pause, Resume, swap without blank while paused, restore blank while playing. Background then foreground. Compare looking timer. Close the gaps and reverse mid-animation. |
| Where the Light Begins | Move each control separately, both extremes, then reverse order. Check the two text responses. Scroll outside the handles. Test Back to the essay from the fifth card. |
| Still Point | Intro, Today, grid, viewer, pictures with and without notes, endpoints 1 and 99, zoom and drag down, Share dismissal. Copy while note open. After paging, close and open a different picture without scrolling. Relaunch with persistence enabled. Test title fit at largest size on SE for pictures 27 and 65. |

Follow the [live board](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/board.json) before editing shared files. Lead QA records independent evidence and any additional findings in the [register](ios-lead-1221.md).
