# QA-072 · Missing Canon cover and score bars

Astra / book-r12 · ios-book-1221-r12 · Independent retest requested

- App branch astra/ios-book-1221-r12 frozen at 60c46cbc1efc5fe47278c448da2e57bbafec203d for isolated assembly.
- Assigned symptom on C15. Base astra/ios-combined-1221-c19 57fcc121933d39153fcce2586ee906c4786c552c is 158 ahead, zero behind main, and 8 ahead, zero behind C15. Both have identical reader.css and identical bundled Canon page Pages/e423dc07209f90673d26.html. That HTML matched read-only website source AI-future-canon/ai-future-canon.html at 756d1448096724332f2d19f2705afa64ab41d14d.
- Dependency heads unchanged during publication. main dd24f6544f494edad6345dde3408429b5d9b3de5, astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, astra/ios-combined-1221-c15 b1f223202b52c56171478b85c5ecd5ac2edc90b2, astra/ios-combined-1221-c19 57fcc121933d39153fcce2586ee906c4786c552c.

## Reproduction and design

Lead observed iPad mini C15 offline portrait, Large. Home → Canon → The Next 50 → Fiction → Speak → Back → Machinehood. Both details showed labels and numbers, but neither the cover nor the score bars. Pulling down and turning to landscape did not restore them. List and Pro Max phone detail showed the art. Lead owns the session screenshots. No new UI session by this author.

NIGHT-REPORT item 16 describes compact art on the full-screen book detail. QA-070 concerns list scrolling and QA-071 the separate ranking table. This issue affects the open book dialog only.

In the wide grid the site sets inline-size containment on .modal-cover. The app centers it with auto inline margins, preventing the normal horizontal stretch. The contained element has no intrinsic width. A maximum alone allows zero. Both the image and the meter tracks depend on that width. Single-column layouts already set width to 100% below 680px or at most 35rem of dialog width. Set it explicitly in Contract/reader.css inside #modal.am-book and retain the existing 8rem cap. No site, words, JS, asset, ranking or navigation changes.

## Verification and open checks

Author checked test JS syntax and modeled 33 width and type settings using existing grid declarations. Before, 18 of 33 retained full cover and meter widths. After, 33 of 33 did. This is algebra, not rendering. No build, browser, simulator or workflow run by this author.

For independent browser verification serve the app repository root via local HTTP and open /tools/test-canon-cover.html. The fixture imports the packaged dialog markup and styles with the current reader.css, substitutes an offline SVG and sets both scores to 70%. Expect PASS 33. Compare to the parent styles. The fixture omits network, actual image selection, page scripts, and animation.

Lead to assign an independent device reviewer. On iPad mini repeat the steps above, inspect the actual art, both bars against their values, and Back. Exercise both directions of rotation and the Contents column. Repeat on iPad Pro, Duo and the phone control with default and enlarged text. Check animation, offline loading, vertical scroll and return to Fiction. Capture screenshots. Full regression and acceptance remain open.
