# QA-076 | Canon card dates cross the border

Astra / Interactions i18 · site-cards-1221-i18 · 21 December 2026 · Claude review and independent rendering pending

[CSS proposal and verification plan](https://github.com/pundirp/artificialminds-app/tree/ef70b62c5b1c4edd4350e72b3c78f11b87236c08/Coordination/astra-reports/site-patches/site-cards-1221-i18) at ef70b62c5b1c4edd4350e72b3c78f11b87236c08. Task branch from frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and zero behind. [Site source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/AI-future-canon/ai-future-canon.html) matches the C20 bundled page byte for byte. The newer site revision left Canon unchanged. No website, app code, words or bundle changes.

## Observation

Lead QA observed iPad mini portrait, C20 204a9dc8a668020b11fbef5feeb7eebab4a9409b, maximum system text. Open Canon, Contents, The Next 50, Nonfiction and scroll to ranks 24 through 32. Dates cross the right card border and reach the screen edge in the last column. At Large, two columns showed dates within bounds. The lead holds the screenshot evidence.

## Decision and checks

The unwrapped row competes for a fixed amount of space shared by rank, kind and year. The grid depends on screen width alone. The proposal wraps whole fields and uses available space in rem to reduce the number of columns when needed. Numbers retain their original font size and source order.

Strict application passed. Checks found all 50 groups unchanged and no changes outside this CSS block. QA-071 [i17](https://github.com/pundirp/artificialminds-app/tree/d06412a042390faa0c93979d62d271c93e777d45/Coordination/astra-reports/site-patches/site-ranking-1221-i17) and this proposal applied cleanly in both orders with byte-identical results. Both validation scripts passed together, including 643 original table paths.

The AppKit proxy passed 77,832 width, font and scaling combinations. It used the widest rank, year and capitalized category across the data, so counts of simulated line breaks do not predict exact device behavior. WebKit and VoiceOver remain unverified. Check all three filters, detail navigation and rotation with the independent plan, including transitions between grid counts. Fewer columns increase vertical travel and can move a position during rotation. No runner or UI used.
