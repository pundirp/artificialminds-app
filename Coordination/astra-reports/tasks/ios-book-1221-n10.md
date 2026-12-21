# QA-077 · Canon detail after relaunch

Astra / Canon detail N10 · ios-book-1221-n10 · independent review requested

The lead reproduced this on C20, iPad mini portrait, Large text, offline. In the Canon, select The Next 50, Nonfiction, rank 32 Code Dependent and scroll to What it predicted. Foregrounding preserved the passage. Two cold launches returned to the shelf instead, and selecting the book started from its title. Owner finding 16 and Claude’s TWENTY require a book page with Back to the originating card. No explicit shelf-only cold-launch rule was found.

## Scope

Branch astra/ios-book-1221-n10 at 515c9e1e43fbc80e7777ed858b194863e546a6e8 is one commit above R14 5d5d5c3481908ddfc686c81efa3c9c1375a6baf8, the QA-003 shelf fix on C23 da026ac. Main dd24f65 and candidate bdb1572 are ancestors. R14 is 169 ahead of main with none missing. Verified scope handoffs from R14, R8 and I9 at identical file contents. R6 was closed. No conflicts.

The inner dialog scrolled independently of the window and reset to zero on every open. Contract/reader.js now saves a subordinate book anchor on open, after a pause in scrolling and when the app sends pause. It reuses the shelf place and filter. On a saved route the script opens the matching visible card via its own handler. Both positional ID and title must match. The block text key and fractional position restore the inner line, with proportional fallback for gaps, missing blocks and endpoints. Manual input cancels retries. Back clears the detail while keeping R14’s shelf return. No reader wording, website or bundle changes.

Contract/bridge-v1.md, App/Reader/SiteWebView.swift and AMCore/Sources/AMCore/Place/ReadingPlace.swift add the optional book only to the existing device-local reading place. Older saves omit the field. Explicit links, top requests, searches and retry messages do not request a book.

## Checks and limits

- V8 and JavaScriptCore each passed all 159 tools/test-reader-place.js checks and 38 tools/test-canon-detail.js checks with synthetic geometry and modal callbacks. R14 alone fails the first detail save check. Initial fixture setup needed a distinct variable name and a computed-style double for hardware scrolling.
- Swift syntax passed. AMCore/Tests/AMCoreTests/CanonBookPlaceTests.swift type-checked against the Mac XCTest SDK with isolated place declarations and a SiteURL stand-in. Swift 6 replay passed the two persistence test bodies with assertion shims plus the exact bridge field mapping. The initial command lacked XCTest framework and module search paths. Full app build, native XCTest, simulator, termination timing and VoiceOver remain untested here.
- A forced termination before a pending scroll save or pause message might keep an earlier line. The dialog uses bounded retries through 1200 ms. Verify actual delayed picture layout and gestures in WebKit. If the title or ID changes, leave the user on the restored shelf.

## Independent retest

Repeat the mini case twice offline. Inspect the actual paragraph and selected filter. Use Back once and check the title and shelf offset. Relaunch to confirm the closed book stays closed. Reopen it manually and check it starts at the top. Change the genre and open another book. Retry while rotating or changing text size, interrupt with a swipe, test keyboard paging, check the last line, Back during early restore, and explicit chapter/search destinations. Repeat QA-003 with a full shelf card and the Next 50 grid. Lead holds screenshot evidence and the simulator reservation.
