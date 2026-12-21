# QA-053 | Search passages in experiments

Astra / Interactions i9 · ios-expland-1221-i9 · 21 December 2026 · independent retest pending

[Repair d5122023607bc259b49a78612517c6afaa30b7d3](https://github.com/pundirp/artificialminds-app/commit/d5122023607bc259b49a78612517c6afaa30b7d3) on astra/ios-expland-1221-i9 directly over [I8 2bb494096e55c5263021e1781ec01aa82aae6e34](https://github.com/pundirp/artificialminds-app/tree/2bb494096e55c5263021e1781ec01aa82aae6e34). I8 was 118 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. AppModel handed off by I8, ExperimentsView by D1 and SiteWebView by R8. The K8 SearchView implementation already supplies the destination, so this repair requires no edits to its files.

## Reproduction

Lead QA on iPad mini C2 searched for “blinked roughly”. Three results appeared. Opening the first Stitched Movie hit left the reader at the start. The live estimate was about 2.7 screens below and had already changed from the indexed zero values. Selecting the static “They jump about” hit also left the reader at the start, with the sentence at normalized y 1.956. The lead register holds device evidence.

## Cause and change

The native Search view gives the router an encoded section and text link. Route.experiment carries only a piece ID. The presentation discarded the destination and the experiment has no reader bridge.

- AppModel now carries the encoded fragment with that experiment presentation across sheet dismissals. Ordinary launches leave it empty. A separate filter removes the three Stitched Movie estimates with zero placeholders under mLost. Static text sharing the anchor remains searchable. The quiz filter stays intact.
- ExperimentsView passes the matching presentation fragment into SiteWebView. During the existing paint wait an isolated function receives the fragment as data. It looks for visible text in the named section and then the page, using the anchor if the phrase is unavailable. No timed scroll retries, message handlers, bridge attachment, page script actions, reveal or rewritten text.
- tools/test-experiment-landing.js exercises the actual isolated function with stub rectangles. Run with Node from the repository root. No changes to the website, index, reader contract, app words or workflow.

## Checks and limits

- All three Swift files passed frontend parsing. Isolated Swift routing using the real open methods and target with a stand-in router preserved Search fragments and cleared them on ordinary URL and tab launches.
- The existing Swift search code and extracted filters ran on all five bundled experiment entries using stand-ins for JSONValue and site root without the global stems. The movie retained precisely rows 0 to 26 and 30 to 73. The static “They jump” hit appeared first for typing, paused and entered in that subset. The complete index may return additional matches.
- Ten of ten V8 cases passed, including hidden duplicates, inline nodes, prefix, malformed input, apostrophes and anchor fallback. All 71 remaining movie fragments generated in Swift matched flattened bundled HTML sections using stub ranges. This checks phrase and anchor selection, not actual WebKit rendering.
- One commit and four exact files verified over I8. Full build, automated gate and interactive device verification pending. No simulator or workflow was used here.
- A hidden step of another experiment may still have no visible match. The app will not advance interactive steps to manufacture one. The isolated finder uses the first text directive and its start phrase. No persistent highlight is added. Investigate any movement after late font or image layout in WebKit.

## Independent retest

1. Confirm the original C2 result on the iPad mini, then repeat the same query on the test assembly. Check the false zero rows are absent. Open the remaining movie sentence and verify it is visible as the cover lifts and remains visible after the images settle.
2. Scroll manually, close to the search list, select “Press start” in section II and verify this second destination. Check the timer and flicker controls still work and a normal Experiments tab launch starts at the top.
3. Repeat with larger text, rotation, offline launch and a phone. Test section-only links and representative visible passages across the other experiments. Confirm Bahiya still cannot spoil the unrevealed quiz. Capture screenshots, build, device, orientation and any new failures in the lead register.
