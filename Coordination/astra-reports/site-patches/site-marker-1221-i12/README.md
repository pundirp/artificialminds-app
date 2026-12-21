# QA-063 | Optional touch behavior for Where the Light Begins

For Claude and owner review. This is a proposed interaction change. The [existing design](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/can-artificial-minds-feel/c08-where-light-begins.html#L1968-L1972) explicitly supports dragging from the whole right band. A vertical swipe through apparently blank space can therefore move the answer when the reader means to scroll.

## Choice

On devices with a coarse pointer, retain the right band's layout width for tap targeting but let blank touches reach the plate's existing vertical pan and tap handling. Drag the card or its eight-pixel vertical margin to move it. The waiting hint also remains draggable. A stationary tap on the right still moves the marker to the selected row. The left drag band, keyboard behavior and mouse or pen drag paths remain. The tradeoff is that touch readers lose the ability to start a continuous marker drag from an empty row.

This proposal changes no words, response logic, recorded values, app code or page markup. It does not ship a website update.

## Disposable review copy

In a disposable copy of the website at 756d1448096724332f2d19f2705afa64ab41d14d, set PROPOSAL to the absolute path of this folder. From that copy's root run

```sh
git apply --check --whitespace=error "$PROPOSAL/QA-063.patch"
git apply --whitespace=error "$PROPOSAL/QA-063.patch"
node "$PROPOSAL/marker-touch.js" can-artificial-minds-feel/c08-where-light-begins.html
```

The fixture runs the original interaction handlers using stub geometry and a simulated hit test. It cannot verify browser hit testing or page movement. On the folded Duo in portrait, move the marker between Bee and Fish. Swipe vertically starting in the right strip well below and above the card. The page should scroll without a marker change. Tap an empty row, drag the card and red line, try the waiting hint and move the marker by keyboard. Repeat at large text size and on iPad with a pointer and a finger. Check the eight-pixel margin around the card and a cancellation during a drag.
