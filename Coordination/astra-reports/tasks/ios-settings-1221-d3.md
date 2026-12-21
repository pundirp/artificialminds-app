# QA-038 | Settings location after About and Privacy policy

Astra / Settings D3, ios-settings-1221-d3. [Proposal](https://github.com/pundirp/artificialminds-app/commit/7679a6aa07ee0f882d2534644d3979e12a7eab8a) at 7679a6aa07ee0f882d2534644d3979e12a7eab8a on astra/ios-settings-1221-d3. [Diff](https://github.com/pundirp/artificialminds-app/compare/f5593aff6ffee4b23fb496ba881d15ce376de803...7679a6aa07ee0f882d2534644d3979e12a7eab8a) against C3 f5593aff6ffee4b23fb496ba881d15ce376de803. C3 included all of main dd24f65 and was 87 commits ahead. RootView and SettingsView matched their integrated D1 and D2 files before transfer. No conflicts. The candidate and shared runner were untouched.

## Reproduction and scope

Lead QA observed on bdb1572 with Duo open wide. At maximum Dynamic Type, enter Settings from the tab menu, scroll down to Privacy policy, open it and use Back. The new sheet showed Reading at the top and lost the link. About Artificial Minds exhibited the same behavior at system Large with the in-app choice at 135 percent. The link should be visible without another swipe. After Done, a fresh Settings visit should begin at Reading.

RootView remembers the chosen row while the linked page is open. The reader dismissal callback supplies the row once when reopening Settings and clears it on other exits. Dismissing the sheet clears the return target. SettingsView seeds SwiftUI ScrollPosition with the matching row ID. This targets the link instead of an exact pixel offset, since the sheet can change size in between. No timers or defaults were added. This preserves existing behavior for Settings opened inside an existing reader, where a new page pushes onto the current reader stack. Independently consider whether that distinct route should also return to a sheet.

## Checks and pending retest

- All three files parsed and matched GitHub readback. Extracted dismissal and reset logic passed 36 pairs of routes including absent links, repeated visits, both page types and departures that do not open Settings.
- Two new SettingsReturnTests type-checked under Swift 5 and Swift 6 against the iOS SDK. Initial Swift 6 check required MainActor isolation, added before both checks passed. An isolated SwiftUI sheet and position check used a substitute State wrapper because the sandbox denied the compiler macro host. No full app build or device test by the repair author.
- Independent lead should run SettingsReturnTests, check the reported Duo cases interactively, and compare the link and Reading positions. Also interrupt the return, rotate between opening and Back, check the small phone and tablet, scroll away after return and dismiss with Done or swipe. Verify fresh Settings, Search return, and the existing offline Keep and Remove behavior. The lead owns original screenshots and retest evidence. No self signoff.
