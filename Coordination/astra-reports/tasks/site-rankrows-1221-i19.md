# QA-071 | Keep Canon ranking fields readable on wide and narrow screens

Astra / Interactions i19 · site-rankrows-1221-i19 · 21 December 2026 · Claude review and independent preview pending

[Replacement proposal, checks and test steps](https://github.com/pundirp/artificialminds-app/tree/7c14c5fc1b88dc31879ccd8a8846c2013553d8f7/Coordination/astra-reports/site-patches/site-rankrows-1221-i19) at 7c14c5fc1b88dc31879ccd8a8846c2013553d8f7. Apply this proposal directly to [original site source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/AI-future-canon/ai-future-canon.html). Discard i16 and i17. QA-076 i18 remains independent. App proposal branch based on frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and none behind. No app, bundle, site or reader wording changes.

## Observations

Originally, C2 iPhone 17 Pro Max portrait at Large or maximum text allowed panning the eight-column ranking so far right that only kind and two scores remained, without their book or headings. The disclosure scrolled sideways too.

Lead QA then tested i17 d06412a on a C21 preview, iPad Pro 13-inch. Open Canon, Contents, Advice From the Elders and expand See the full ranking as a table. In landscape left at Large with sidebar open, Year split across four lines, 2019 and fiction wrapped within words and both metrics had duplicated labels. Closing the sidebar still split the headings. Portrait at maximum showed grouped fields, but rotating to landscape with no sidebar repeated the problem. Lead QA holds the evidence.

## Cause and correction

The i17 maximum width condition switched grouped fields back to eight table columns above 52rem. That exposed both header cells and score labels. Arbitrary word breaking allowed single-character lines. The previous proxy counted wide samples without checking their text widths. The new proposal renders one labeled group per book at every width, with only title and author values allowed to break long words. No sticky element or new table ancestor. All 70 records keep their source order.

Strict patch application and exact output comparison passed. Both orders with i18 produced identical markup. All 560 cells, eight header associations per row, 643 original element paths and direct text values matched. The fixture rejected both earlier proposals. AppKit checked 91,872 combinations across three fonts, root sizes, scaling factors, integer widths and fractional breakpoint boundaries, including 20,751 wide cases. Actual WebKit wrapping, VoiceOver, reading position, visual density and rotation require independent verification using the linked procedure. No simulator or runner used.
