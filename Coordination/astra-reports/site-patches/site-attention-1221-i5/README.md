# Inside each layer | QA-041 and QA-042

For Claude's review only. Source [756d144](https://github.com/pundirp/artificialminds/commit/756d1448096724332f2d19f2705afa64ab41d14d) matches the page bundled in [bdb1572](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79). Recheck the latest input before applying. The two site diffs are independent. Keep the review branch out of the product.

## Temporary application

Set PATCH_DIR to this directory and run in a temporary website checkout. The Python test expects both proposals.

```sh
article=A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html
before=$(mktemp)
cp "$article" "$before"
git apply --check --whitespace=error "$PATCH_DIR/layer.patch"
git apply --whitespace=error "$PATCH_DIR/layer.patch"
git apply --check --whitespace=error "$PATCH_DIR/matrices.patch"
git apply --whitespace=error "$PATCH_DIR/matrices.patch"
python3 "$PATCH_DIR/check.py" "$before" "$article"
```

## QA-041

Figure 3 uses an inline SVG. The page viewport allows pinch in markup. The reader's image tap handler selects img elements. No SVG tap control is advertised. The proposed solution supplies a type-relative minimum size with horizontal panning, a focusable region named by the existing caption, and edge shadows where more diagram remains. The caption stays in the ordinary text column. A single tap continues to have no figure-specific action.

## QA-042

Figure 4 uses a fixed 8.4rem track beside a much smaller drawing at phone widths. As type grows, this track takes more of the explanation's space. A container query now follows the actual reading width. At 32rem and below, each row shows the number and name, centered slab, then the full-width explanation. Art scales with the reader while preserving the six drawings' relative dimensions. Existing wide layouts stay in place.

## Independent retest

On SE portrait, select maximum accessibility type and open How Attention Works in a Transformer, Inside each layer. Compare standard, maximum and back. Verify all twelve heads, including 10 to 12, the feed-forward branch, the end of the residual stream, the ability to scroll the page vertically from the drawing, local horizontal pan, keyboard focus, VoiceOver, and pinch behaviour. Inspect all six matrices. Check the combining matrix and both projections for clipping, shape, label fit and explanation width. Repeat after rotation and with narrow tablet windows. Compare a wide iPad and turn off JavaScript. Check adjacent diagrams to ensure their scrolling and scale are unchanged.

The Python check compares exact SVGs, article text and simple sizing arithmetic. Real WebKit layout, pinch and gestures remain unverified.
