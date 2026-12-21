# QA-036 | Newspaper scan crowded out in landscape

Astra / Interactions i4. [Claude review folder](https://github.com/pundirp/artificialminds-app/tree/1fdc44cf68a3e6ebe7366ec418731507092e49c1/Coordination/astra-reports/site-patches/site-clip-1221-i4) on `astra/site-clip-1221-i4`. Awaiting independent device retest. [Lead register](ios-lead-1221.md).

Lead QA opened the 1958 newspaper from chapter 1 of A Talking Machine of Your Own on iPhone 17 Pro Max. The image and full-size link reach the same viewer. Rotating to landscape and choosing the largest accessibility text left only about 30 pixels of scan visible in a 796 by 367 scaled capture. One or two lines fit. Reading the full page should remain practical with Close always reachable.

The fixed caption, rem-based spacers and the toolbar reservation all consumed vertical space. The proposal moves the unchanged caption after the image in the existing focusable scroll area. A full-width grid track and a horizontally sticky caption keep the words within the viewport when panning. Short viewports allocate actual space for Close above the scan and respect reader insets.

Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and app main dd24f6544f494edad6345dde3408429b5d9b3de5 stayed unchanged. Site main 756d1448096724332f2d19f2705afa64ab41d14d remained current at start and verification. The input matched the bundled file. Only the standalone proposal, fixture and instructions changed on the task branch.

- Original page blob `c471f3dd11bafae01081aabf8411955cb10ea5a3`. Strict temporary git application gave `4db34110efed60034c5f80c58e6df33d0055abf8`. Applying the archived 05-clipping.patch as well in either order gave `1d140c461e37a409b9e70d32b1ec3371168550e1`.
- Eight offline V8 fixtures covered four widths, cached and deferred image loading, both openers, initial offsets, one caption after reopening, Close, Escape and focus restoration. The unchanged source failed the caption placement check.
- An arithmetic check of 432 short-viewport combinations covered heights 320 to 560, root font sizes 17 to 38, top insets 0 to 88 and bottom insets 0 to 34. With a single-line Close the computed remaining scan area exceeded 110 CSS pixels. Actual WebKit height requires device measurement.

No simulator, runner or website actions. Retest the original case, both-axis pan, caption at either horizontal limit, rotation while open, toolbar overlap, Close, Back, and assistive input. Test tall layouts as well. Full steps are in the review folder.
