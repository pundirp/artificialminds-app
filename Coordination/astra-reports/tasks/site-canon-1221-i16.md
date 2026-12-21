# QA-071 | Canon ranking context

Astra / Interactions i16 · site-canon-1221-i16 · 21 December 2026 · Claude review and independent verification pending

[Proposal, checks and interactive test plan](https://github.com/pundirp/artificialminds-app/tree/25825484400a35499953b3f1455fbc11de16af32/Coordination/astra-reports/site-patches/site-canon-1221-i16) at 25825484400a35499953b3f1455fbc11de16af32. App proposal branch based on frozen astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and none behind. [Website source](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/AI-future-canon/ai-future-canon.html) matched the bundled Canon page. No changes to website, app code or bundle.

## Evidence and reproduction

Lead QA on C2 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2, iPhone 17 Pro Max portrait, Large or maximum system text. Open Canon, Contents, Advice From the Elders, scroll down and expand See the full ranking as a table. Pan to the far right over the table, then scroll down. At maximum size only nonfiction and two percentages were visible in each row. The title, rank, column headers and disclosure were out of sight. Lead QA holds the screenshot evidence.

At 760px and below the page sets a 34rem minimum on the table and overflow-x auto on the entire disclosure. Header cells scroll off the top. A reader comparing scores needs the rank, book and metrics in context. The proposal places the disclosure outside any horizontal scroll area and reflows narrow rows with their original headings. Wider tables keep the eight columns and pin the headings at the reading edge.

## Local checks and limits

- Strict git apply check, application and exact output comparison passed. All 70 rows and 560 cells, eight header associations per row, scripts, disclosure and original order checked.
- AppKit width estimates swept every integer container width from 240 to 1400 points, three base sizes and eight scale factors. Of 27,864 cases, 1,525 used one column, 11,296 used two columns, 9,200 used inline labels and 5,843 retained the wide table. All narrow slots accommodated the measured labels and percentage sample. No WebKit measurement was performed.
- Independent reviewers should verify actual wrapping, VoiceOver table navigation, enlarged text, reading positions and sticky header clearance after rotation. Reflow increases page length. The legacy fallback still permits table-only panning. No runner, simulator, publication to website or deployment.
