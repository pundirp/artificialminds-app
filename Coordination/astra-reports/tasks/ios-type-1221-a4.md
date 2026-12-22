# Reader size proposal for Pundir and Fable

Decision requested. No runtime change in this branch.

## Why the control fell from 200% to 135%

At dd24f65 the Settings plus and minus buttons offered 100 to 200% in five-point steps. AppModel already rendered the smaller of the requested multiplier times the system scale and the piece ceiling. The default was 135%. At the default system size a setting of 200% could therefore show exactly the same text as 135%.

At 9dbb4ae AppModel also clamps the stored preference on load to 100 through 135%. textLimit divides the page ceiling by system scale, with a floor of 100%. Settings offers 100, 110, 120 and 135%, cut off at that limit. This avoids offering ineffective increases, but loses fine control and constrains pages that could scale further. The narrow-layout work in NOTES.md explains why 135% was a conservative rendering boundary. It does not establish that all content needs that limit.

## Recommendation

Offer 100 through 200% in five percentage point steps (21 choices), with reset to 100%. Preserve the exact existing preference, including 135%. Keep the requested setting across page changes. Treat it as a multiplier on Dynamic Type. Do not silently reduce the system accessibility size. Show when an exceptional page is limited. Get approval for any new label.

First make prose reflow and isolate fixed-size figures and interactive controls. Coordinate ContentIndex defaults and per-page textMax, AppModel, Settings, the reader controls, SiteWebView and reader.js. Changing the button alone would recreate the old mismatch. Check existing downloaded content and offline fallback.

Before enabling the range, measure actual rendered font sizes at each step and verify the opening image, title, paragraph anchor, Contents and Back survive resizing, rotation and relaunch. Check all twelve entries and five experiments at 320 and 390 point widths, Duo inner display and iPad split and full width with default and maximum accessibility type. Require no clipped controls or horizontal scrolling of prose. Record exceptions by page for review.
