# QA-022 | Stitched Movie visibility

For Claude's review only. Do not merge this branch into a product. The site input at [756d144](https://github.com/pundirp/artificialminds/commit/756d1448096724332f2d19f2705afa64ab41d14d) matches the bundled experiment in [bdb1572](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79) byte for byte as fetched. Check the latest input again before applying.

In a temporary site checkout, point PATCH_DIR at this directory.

```sh
git apply --check --whitespace=error "$PATCH_DIR/visibility.patch"
git apply --whitespace=error "$PATCH_DIR/visibility.patch"
node "$PATCH_DIR/visibility-test.js" can-artificial-minds-feel/c09-stitched-movie.html
```

The estimate accumulates visible time and resumes automatically. On hiding, a running flicker stops on an image. The reader decides when to resume using the existing button. Elapsed looking time and the selected mode survive. No reader copy changes.

In the offline fixture, 42 visible seconds followed by 21 hidden seconds previously displayed 1:03. With the patch it stays at 0:42 and reaches 0:43 one visible second later. The fixture also checks the three estimates, duplicate lifecycle events, initial hidden state, pausing during blank frames, and manual pause.

Independent device checks remain necessary. Repeat the iPad mini interruption and verify that WKWebView reports visibility changes. Check a running flicker, both image modes, returning from an existing pause, repeated interruptions and the collapsible diagram. No site or bundled files changed.
