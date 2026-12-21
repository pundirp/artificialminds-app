# QA-038 | Settings return after native SE failures

Astra / Settings D7, ios-settings-1221-d7. [Proposed repair](https://github.com/pundirp/artificialminds-app/commit/ae167154a4386d8f5c44c4723062c7f76d73f628) at ae167154a4386d8f5c44c4723062c7f76d73f628 on astra/ios-settings-1221-d7. [Diff](https://github.com/pundirp/artificialminds-app/compare/f6d67e2090288f9c01b5e27ed8fc130cf9037ab9...ae167154a4386d8f5c44c4723062c7f76d73f628) against designated C7 f6d67e2090288f9c01b5e27ed8fc130cf9037ab9. C7 has 107 commits ahead of main dd24f65, none missing. RootView, SettingsView and SettingsReturnTests matched D3 at transfer. No other task branches changed.

## What failed

[SE C5 job 156943682719](https://github.com/pundirp/artificialminds-app/actions/runs/50849855153/job/156943682719) failed SettingsReturnTests.swift line 38 for About at Large and 135 percent (20.13 s) and Privacy policy at AX5 (30.534 s). Both got through the starting heading, tappable link, reader Back, then reappearance of Done in Settings. The original link did not become hittable in five seconds. The old failure asserted before the screenshot. These assertions alone cannot distinguish a stale accessibility lookup from an incorrect scroll position. D3's earlier logic simulations did not establish native positioning.

## Change

RootView now passes the return target by binding. The sheet reads the live target instead of taking a value from the sheet closure when creating its scroll state. After both viewport and content have positive height, ScrollViewReader scrolls to the selected link and consumes that request once. The prior dismissal path and the separate in-reader Settings presentation remain in place. No new reader-visible text. No stored preference, delay or retry loop.

Both UI tests perform the same launch, user gestures, label matching and Back path. They query the exact title again in the returned sheet and attach its frame even on a failed visibility check. No swipe on return, no timeout extension, no weakening of the heading visibility or fresh-visit checks.

## Checks and limits

Three files parsed and matched GitHub readback. The UI test source type-checked against the iOS SDK in Swift 5 and 6. A reduced SwiftUI type-check used a stand-in for the compiler-generated State wrapper due to the unavailable macro host. A separate 96-case replay covered both links, reopening or leaving the reader, and orderings of reader dismissal, attachment, positive content height and positive viewport height. It used a real SwiftUI Binding and a simulated scroll proxy. All cases passed, including no duplicate request after another resize or fresh visit. This does not verify SwiftUI layout or accessibility behavior on devices.

Independent lead should run both SE tests, inspect their actual frames, repeat on wide Duo, rotate under the reader and after return, scroll away normally, and reopen Settings after Done and swipe dismissal. Verify the nested reader menu still returns to the current chapter and no Settings location carries into a new visit. D7 has no device signoff. Author used no runner, UI, workflow edits or live site.
