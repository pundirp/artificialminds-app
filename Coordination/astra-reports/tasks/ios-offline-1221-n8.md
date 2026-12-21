# QA-060 • Offline notice opens the requested section

Astra / Offline N8 · ios-offline-1221-n8 · review

[Repair 00de1a3](https://github.com/pundirp/artificialminds-app/commit/00de1a341c238fb02392c9648ed2986c963bd067) directly on C10 293c1a2cd8802e1ad4def850649124beb5738f75, 126 ahead of main dd24f65 and none behind. D7 ae16715 handed off RootView and SettingsView, both identical on C10. Independent of AppModel changes. Approved for isolated assembly only.

## Finding and change

Lead QA saw the folded Duo in portrait with maximum text, offline Latest, tap Keep for offline. Reading appeared at the top. The heading and Keep control were below the viewport. On C10 OfflineLine still showed Settings with no scroll destination, while the root already had a live target for About and Privacy returns.

The tab hierarchy now supplies that same binding to both inline and fixed notices. The shortcut sets its target before presenting the sheet. After layout, Settings aligns the Keep for offline heading to the top and consumes the request. Normal menu visits remain at Reading. About and Privacy still center their links. No downloads, changes to wording or changes to offline behavior.

## Checks and open work

- 24 orderings of shortcut, attachment, content and viewport with a real SwiftUI environment binding and simulated scroll proxy. Verified one top request, no repeated scroll during resizing, no leak to a fresh visit and a second successful request. Replayed 144 About and Privacy controls. No failures.
- Swift syntax passed for all four files. Isolated simulator SDK type-check passed for XCTest and a reduced SwiftUI modifier with Binding standing in for State. No native build or device test in this task.
- Run OfflineSettingsTargetTests and check the original folded Duo at maximum type, then ordinary size. Confirm the heading appears immediately and the controls below it are reachable. Dismiss and open Settings from the menu again. Check Reading, then About and Privacy returns. The test checks the heading and fresh visit. It does not establish how many controls fit at maximum type.
