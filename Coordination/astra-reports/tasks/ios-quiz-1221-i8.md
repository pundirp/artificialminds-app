# QA-048 | Global Search and the Human or Machine? reveal

Astra / Interactions i8 · ios-quiz-1221-i8 · 21 December 2026 · independent retest pending

[Repair 2bb494096e55c5263021e1781ec01aa82aae6e34](https://github.com/pundirp/artificialminds-app/commit/2bb494096e55c5263021e1781ec01aa82aae6e34) on astra/ios-quiz-1221-i8. Parent astra/ios-gallery-1221-n6 9a0caf2b0c58f7211af68be80f778d77b129f0d7 on C8 50028b75bb996f5bda7eb3819de22ecd4cb392d9. N6 was 117 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. N6 handed off AppModel.swift. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 untouched.

## Reproduction and cause

Lead QA saw this on iPad mini C2. Search for Bahiya and open the quiz result. The citation appeared only after Reveal anyway, around y 2667. The global result has no visible target on entry. Device evidence belongs to the lead QA register.

The bundled c03-two-reports experiment starts with its #after section hidden. The index places one heading and fourteen sentences under that section. All fourteen use the same after landing, including a transient tally and a hint which small layouts can hide. The score-only filter left the source and the other hits available.

## Repair and boundaries

AppModel applies the filter to its in-memory global search copy for bundled, kept and refreshed indexes. QuizSearch.swift removes the heading anchored at after and rows assigned to it for this experiment only, adjusts later heading indices and retains the existing score placeholder safeguard. No interaction is simulated. Global Search continues to omit the reveal material even after a reader completes a quiz. This avoids exposing answers when opening a fresh quiz.

No changes to copy, quiz code, website, downloaded files, reader Find, N6 gallery behavior, candidate or workflow. If a future site index renames the anchor or detaches the citation from that heading, the filter will need review.

## Checks

- Swift frontend parse passed on AppModel. The two QuizSearchTests passed with zero skips in a standalone XCTest harness using the actual N6 SearchIndex, SearchEngine, SearchText, SearchWords and ReaderSearch, same-module imports and stand-ins for JSONValue and the site root.
- Compared all five bundled experiment records with the same Swift code in isolation, without the global stem table. The other four records remained equal. All twenty intro and prompt rows survived unchanged. The quiz dropped from 34 rows to 20 and from one heading to none.
- Checked seven queries in typing, paused and entered passes. Each of Bahiya, Udana and Ireland dropped from one result to zero. Stumble and the quoted quiz title stayed at one each. Tally stayed at zero and blinked roughly at two. No retained hit in these checks pointed to after.
- Verified three changed files and a single commit over N6. Full package suite, app build and interactive retests were outside this assignment.

## Independent retest

1. Reproduce on C2 or C8. Open Bahiya in global Search and confirm the text is unavailable until the reader reveals the quiz.
2. On the isolated assembly test iPad mini with a fresh offline launch. Check Bahiya, Udana, Ireland and the hidden heading while typing, after a pause and on Return. Confirm no quiz result exposes the hidden section. Other pages may match.
3. Search for stumble and the quoted title. Open the quiz and check that the prompts remain visible, no selection or reveal occurred automatically and Reveal anyway still displays the source. Repeat after a partial selection, back navigation and reopening.
4. Check unrelated experiments and the N6 gallery search controls. Repeat with a kept or refreshed index where available. Record device, orientation, exact build and screenshots in the QA register.
