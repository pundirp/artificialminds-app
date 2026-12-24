# Reader bridge, version 1

The messages between `reader.js` (in the page, in the app's own script world "am") and the app,
as the technical design's section 4 lists them, as built in sitting 1. Every message is
`{v: 1, type, ...}`; either side ignores a type or field it does not know.

Page to app: `ready` (piece, exp, headings [{id, text, level}], markers {end, siteChrome, interactive}),
`place` (key, path, quote, headingId, fraction, progress, inBack, anchor, anchorFraction, optional canonFilter and canonBook),
`restoredPosition` (headingId, progress), `bars` (dir up or down, top, end; or tap),
`far` (far: more than one screen down the page or an open Canon book; sent when it changes),
`note` (heading, items, links), `picture` (src, alt, width, height, rect), `selection` (quote up to 300
characters, fragment), `layout` (height), `error` (message, source), `key` (key: "escape", for Escape or
Command-[ pressed while the page holds the keys; the app goes back).

App to page (through `window.__amReceive`, visible only in the "am" world): `env` (text, textMax,
insets, reduceMotion, assistive, platform), `text` (factor), `insets` (top, bottom, side), `goto`
(steps: path, key, quote, anchor, heading, progress or top, in order; tint, optional canonFilter and canonBook, restore, unlessMoved), `find` (words), `pause`, `resume`, `getSelection`.

`restore` marks a saved-place jump. After resolving it, the page reports `restoredPosition` to update
Contents and progress without changing the saved place. Retries use `unlessMoved` to respect later input.

`anchor` is the id of the part of the page around the block, `anchorFraction` how far down it the reading line is. Both
are null where the page has no such part, and missing in places saved before 24 December 2026.
The steps of a saved place also say where the words stood: `heading`, `anchor`, `progress` and `depth` (the length of
`path`). A page can hold the same words many times, and these choose among them: where the `anchor` or else the `heading`
is still on the page, the same words outside it are not taken. With no `anchor`, as in
places of earlier builds, words shorter than the quote's 40 characters count in sight, at the same `depth` and within two
screens alone. `path` comes for an unchanged page alone and decides
there by itself. When the words are gone, the page goes to the `anchor`, then as far down
as `progress` says if that is still under the `heading`, else to the heading, and with no heading left to `progress`.

`canonFilter` is `fiction` or `nonfiction` for the Canon’s Next 50. All 50 and older saved places omit it.
The app sends it only on the first saved-place `goto`, before resolving the block in the filtered list.

Not built yet: `exp` (the "Try it" marker), the experiments' narrow `amPage` handler (the mock's round 9
decision gives experiments no bridge at all, which this build follows), `immersive`.

`placeKey` here and `PlaceKey.key` in AMCore must agree; `AMCore/Tests/AMCoreTests/Fixtures/place-vectors.json`
is made by running this file in node, and `PlaceTests` checks Swift against it.

An open Canon book adds `canonBook` to the shelf place on this device. It carries
the card's `id`, `title`, inner `block` key, `fraction` and fallback `progress`.
The outer place still describes the shelf. Only the first saved-place goto can
reopen a visible matching book after restoring the filter. Closing the book
sends the shelf place without this field. Older places omit it.
