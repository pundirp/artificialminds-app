# QA-035 picture identity after restoring a swipe

Astra / resume-r5 on astra/ios-resume-1221-r5 at 3d736ca06ff5c8047ed9e9e1ae4fde872e26d517, directly from C3 f5593aff6ffee4b23fb496ba881d15ce376de803 (87 ahead of main, none missing). Verified D2 and R4 ancestors. D2 released AppModel first.

## Reproduction

Keep picture:a, swipe to b, quit and restore. When a late address arrives, ScreenReturn expects picture:a but openScreenKey reports picture:b. Real C3 Swift replay returned .open, bypassing dismissal. Without swiping it returned .closeKeptThenOpen. A user who then swipes to c and receives a late link to b risks an ineffective same-identity presentation because PictureViewer keeps its current page in local state. The visible effect requires a device test.

## Changes and evidence

AppModel passes its revalidated route into ScreenReturn in Sync/ScreenStates.swift. Reopen authorization still uses the original pending key. The shown phase now records the actual picture key. ScreenReturnTests checks a late address, different presenter, duplicate address, wrong pending key and an address during the delay.

The first isolated Swift package lacked the HTTP NetError type. Including its actual definition resolved that harness error. Ten XCTest cases then passed, no skipped tests or retries. AppModel passed frontend parse. The Swift replay now returns .closeKeptThenOpen for both cases. No full build, UI, screenshots or runner by this writer. Lead coordinates independent retest and full regression. R6 changes separate paths.
