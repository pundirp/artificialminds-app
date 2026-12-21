# ios-search-1221-k6

Astra / search scroll K6. QA-043. Independent retest requested.

Branch `astra/ios-search-1221-k6` at 5c1efdacd8319becfa56cae9fcb485224ccde625. Base C5 d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe, 97 ahead and zero behind main dd24f6544f494edad6345dde3408429b5d9b3de5. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. Verified K5 ancestry and SearchView equality before transferring the scope.

## Finding and change

Lead observed on SE portrait, Large, C2. Search protein, scroll one screen without expanding, clear, enter folding and submit. The list began at Check eyes for disease, hiding the title and the first chapters. Switching in reverse also reproduced it. C5 still kept the same scroller and only cleared the set of expanded groups when a query changed.

App/Search/SearchView.swift binds a ScrollPosition to the results alone. A change to the query takes that position to the top and folds the expanded groups. Same-query submission, keyboard, focus, result refresh, expansion, navigation and other body updates do not trigger that handler.

## Checks and outstanding verification

An isolated Swift replay of the query handler with a scroll stub retained an example offset of 380 before and requested 0 after both changes. Unchanged words retained 380 and the expanded group. Bundled Swift replay verified protein gives 40 results and folding 33, both led by Folding a Protein, Folding a Shirt. The Swift parser and isolated SDK type-check with bindings and the full SearchSubmissionTests file passed.

UITests/SearchSubmissionTests.swift adds testNewQueryStartsAtFirstArticle. Run independently on both revisions, especially SE in portrait. Verify both directions and a repeated submission with unchanged text. Also exercise interrupted typing, clear and paste, returning from the reader, expanding a group, changing the keyboard and rotating with a query open. Check title placement and chapter visibility visually. The stub checks requested scroll actions only. It cannot verify SwiftUI rendering or gesture timing. No runner or UI used by this writer.
