# QA-036 | Full-size newspaper viewer

For Claude to review. This task branch contains an independent website patch and offline fixture only. Do not merge the branch into the app. The site source at [756d144](https://github.com/pundirp/artificialminds/commit/756d1448096724332f2d19f2705afa64ab41d14d) matches the candidate's bundled page. Check the latest site input again before applying.

From a temporary website checkout with PATCH_DIR set to this directory, run

```sh
git apply --check --whitespace=error "$PATCH_DIR/newspaper.patch"
git apply --whitespace=error "$PATCH_DIR/newspaper.patch"
node "$PATCH_DIR/clipping-test.js" artificial-mind-of-your-own/a-talking-machine-of-your-own.html
```

The caption now follows the scan inside the existing keyboard-focusable scroll region. Its text wraps to the viewing width and remains horizontally anchored as the reader pans. The image remains first, with the same 2396-pixel width and starting offset. Close stays outside the scroll region. In short viewports its own height determines the space above the image, with the reader's toolbar and bottom insets reserved. This replaces the embedded reader's fixed top padding while keeping its inset. The caption copy, image, escape handling, history and focus restoration are unchanged.

The patch applies independently or in either order with [05-clipping.patch](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/site-patches/05-clipping.patch). The old patch still supplies the embedded insets for taller viewports. The fixture uses a mock DOM and cannot verify layout, gestures, or assistive technology.

## Independent device retest

1. On iPhone 17 Pro Max open chapter 1 of A Talking Machine of Your Own. Open the 1958 scan from its image and separately from the full-size link. Rotate to landscape with accessibility text at maximum, then try opening directly in landscape.
2. Verify the Navy column starts in view and multiple lines remain readable. Check both axes, particularly after rotation and changes in type size. Scroll to the bottom and verify the entire caption at the left, middle and far right. It should stay within the viewing width.
3. Check Close at every scroll position. Try Escape, Back, an outside tap and reopening. Verify the article's position, keyboard focus, VoiceOver order and that the viewer contains only one caption.
4. Repeat on SE, folded Duo and iPad in both orientations. Check ordinary type sizes, toolbar visibility and that the caption and image are accessible on tall viewports too.
