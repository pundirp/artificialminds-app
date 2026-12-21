# QA-083 · Search from the menu

The K12 branch starts from C28 at c1a014d1cda999b424ae8a10062d349f4dd831c0. The frozen tip is 355138e15fb439392c5ffdd7225f2e003dbab5fb.

The menu previously searched only article and chapter titles plus About. Return only cleared focus. A phrase such as “getting wet” could show zero while the magnifier found the Home introduction. The quick map stays in place while typing. When the map has no matches the existing Search label now offers a button. Return on any nonblank query and that button both submit the trimmed query using the existing character cap and entered pass. Full Search keeps its genuine no-results message.

From tabs the menu dismisses first, then opens the normal Search sheet. From a reader the same sheet changes to Search content with local bindings. Closing it leaves the reading stack and any earlier Search intact. Only the original Search hosts full-screen covers. Home introduction matches stay local. Other destinations open after menu dismissal, retaining text fragments and gallery context.

## Checks

- Swift syntax parsing passed for ReadingMenu.swift, SearchView.swift and MenuSearchTests.swift. The new XCTest source typechecked against the iOS simulator SDK.
- Ten isolated Swift probes of the extracted submission method covered tabs and reader for whitespace, trimmed phrase, 404, art and a 234-character paste.
- A SwiftUI typecheck probe hit a sandbox restriction launching the State macro plugin. Full app compilation, interactive tests and independent verification remain pending. No runner or simulator used.

## Independent retest

1. Home menu, enter getting wet, Return. Compare eight results with the magnifier. Open the Home passage and return. Confirm dismissal preference unchanged.
2. Home menu, enter 404, tap Search in the map area. Confirm the full search no-match message. Try a title and a chapter and confirm the map still works before submission.
3. Magnifier, submit protein, open Folding a Protein, Folding a Shirt. Menu, submit getting wet, Done, then Back. Confirm the original 40 protein results. Repeat directly from Canon, including a different essay result, an experiment and a picture. Verify the underlying reader on Back or Close.
4. On a small phone and a landscape iPad, check keyboard dismissal, clearing and returning to prefix searches, large text and the Home introduction. Inspect the new MenuSearchTests alongside the existing Search suites.
