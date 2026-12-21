# QA-054 Mirror Search and QA-053 column labels

Astra / Interactions i10 · ios-panel-1221-i10 · 21 December 2026 · independent retest pending

[Repair f4a6d87c38a6a530137d565c394123d38aa1c0a2](https://github.com/pundirp/artificialminds-app/commit/f4a6d87c38a6a530137d565c394123d38aa1c0a2) directly over [I9 d5122023607bc259b49a78612517c6afaa30b7d3](https://github.com/pundirp/artificialminds-app/tree/d5122023607bc259b49a78612517c6afaa30b7d3). I9 had 119 commits beyond main dd24f6544f494edad6345dde3408429b5d9b3de5 and none missing. AppModel.swift handed off from I9. No candidate, website, bundle, reader copy or workflow changes.

## Evidence and decision

- QA-054. Lead QA on iPhone SE C6 tapped the sole “Your report” hit and tried “Catch the finder”. Both opened The Mirror Search at its introduction. Scrolling cannot reach those words. The page displays only p-intro initially. The index incorrectly groups the 26 timed step lines with the six visible intro lines under p-intro. The last five report lines sit under p-input. Lead register holds device evidence.
- QA-053 follow-up. Independent I9 review found that the “Stone” and “Adult” standalone label hits in Where the Light Begins matched the lowercase words in the introduction. All ten labels have the row anchor in the index but their precomputed links omit it. This was reproduced in isolation and still needs a device check.

AppModel now runs ExperimentPanelSearch on the app's global search copy. The Mirror Search keeps its title and visible introduction only. It never advances steps, opens the report or exposes unreached content. The site index does not mark the boundary between intro and timed steps, so the filter uses the last visible introduction sentence and p-intro anchor. A change to that boundary leaves the title searchable and suppresses the body until reviewed. The column labels now use row-scoped links. Existing named destinations and introduction hits stay intact.

## Checks

- Four ExperimentPanelSearchTests passed, zero failures or skips, in an isolated Swift XCTest harness. The harness used the actual Swift search logic, a JSONValue stand-in and site root constant, same-module imports and the five bundled experiment records without the full stem table. AppModel passed frontend parsing. The three changed files were read back at the published commit.
- The resulting experiment counts were 6 Mirror, 20 quiz, 52 grammar, 71 movie and 36 column. Neither hidden query returned Mirror in this subset. Other pages can still match parts of these queries. Ninety still returned Mirror and Bahiya did not surface the hidden quiz citation.
- I9's isolated finder originally chose the same intro stub for both Adult and Stone. All ten new fragments from Swift selected their respective label ranges using the bundled labels and stub layout. All ten I9 fixture cases and 71 static movie links also passed the source checks. No simulator, app build or workflow used here.

## Independent retest

1. Reproduce on C6 iPhone SE, then test on the assembly. Search “Your report” and “Catch the finder” with and without quotes. Confirm no Mirror hit for hidden material. Search “Ninety” and the experiment title The Mirror Search. Check that the visible intro is reachable and Begin, timed steps, report typing and Close still work in order.
2. On a phone and iPad search Stone and Adult. Open both the introduction and standalone label hits. Verify the correct target remains visible after layout settles. Check another label and move both sliders. Repeat with larger text.
3. Check the unrelated quiz, movie and gallery destinations. Capture the exact build, device, orientation, images and any new failures in the lead register.
