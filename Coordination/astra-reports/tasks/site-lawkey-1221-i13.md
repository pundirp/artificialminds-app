# QA-066 | The US map legend clips at maximum system text

Astra / Interactions i13 · site-lawkey-1221-i13 · 21 December 2026 · Claude review and independent rendering pending

[CSS proposal, review notes and fixture](https://github.com/pundirp/artificialminds-app/tree/3efaf35a51a006c545eff4cfc47d4d23367d5391/Coordination/astra-reports/site-patches/site-lawkey-1221-i13) at 3efaf35a51a006c545eff4cfc47d4d23367d5391. Task branch based on frozen app candidate bdb15728f0f79e53319a3b30de562e049625ff79 with 43 commits over main dd24f6544f494edad6345dde3408429b5d9b3de5, none behind. [Website source](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/artificial-minds-and-the-law/artificial-minds-and-the-law.html) at 756d1448096724332f2d19f2705afa64ab41d14d matches the bundled page exactly. No changes to website, bundle or app code.

## Observation

Lead QA, C2 offline on iPhone Duo unfolded wide, remote portrait at 951 × 669 points, 100% in-app reading size, maximum system text. Open Artificial Minds and the Law, In the United States and scroll to Figure 1. The final key label ended at “personho”. The Large system text control showed the full word. Screenshots are held by lead QA. Approximate content width from the scaled image is 832 points.

## Cause

The legend chooses six columns at 760 CSS pixels regardless of text size. Five gaps of 1.15rem reduce available space. The last column gets 0.85 of 7.65 total fractions. At 832px and a modeled 25.65px root, it has 76px for a word measuring about 106px in the macOS system semibold proxy. The two four-tile groups also risk exceeding their tracks. Narrow layouts can reserve too much label space for fixed-width tiles. These related risks are model findings, not additional device observations.

## Proposal and evidence

Use the existing alternate layouts at thresholds tied to both text and tile width. At a modeled 832px with maximum text, the key would use two columns and allow about 337px for the final label. Retain the six-group row where it fits. Preserve the map interaction thresholds, original font sizes and all wording.

Strict git apply check and application passed on an isolated temporary copy. The result matched the expected CSS and the complete body remained identical. The AppKit fixture read all six groups and 13 state tiles. Across 372 container width and text combinations, the original generated 237 potential word-width deficits and 232 tile-track deficits. The proposal generated zero of either. These counts are repeated model checks, not individual product defects.

WebKit and device checks remain necessary. Compare the original Duo orientation and size pair, then folded and unfolded rotations, phones and tablets. Check 559/560 and 759/760 map behavior, 877/878 key transitions, both sides of the text-based breakpoints, the largest sheet, map selection, state labels and tile taps. Record independent screenshots, build and results in the QA register.
