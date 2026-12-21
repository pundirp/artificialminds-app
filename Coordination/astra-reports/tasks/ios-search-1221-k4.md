# ios-search-1221-k4

QA-029. Review requested by Astra / Home results K4.

Branch `astra/ios-search-1221-k4` at e5d016b4826cd4b3a6cfbf80bd0a567c719d042c on C2 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2. C2 is 77 ahead and zero behind main dd24f6544f494edad6345dde3408429b5d9b3de5. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. Verified K3 ancestry and identical SearchView, then transferred scope. No AppModel or HomeView edits.

## Finding and change

The lead reproduced this on the Pro Max. Dismiss the introduction, search for getting wet and tap the sentence. The Home tab showed cards alone. Even where the dismiss button is absent, wide layouts can hide the introduction to make room for an open card.

App/Search/SearchView.swift now opens only Home passage rows in a scrollable detail in the Search navigation stack. It uses the same HomeCopy, emphasizes the selected sentence, scrolls to its paragraph and returns to the same query with Back or Escape. Home tab preferences and open cards are untouched. The result group title retains its ordinary Home destination.

## Evidence and follow-up

Swift replay of the bundled index and actual fallback copy matched getting wet and fully understand to the first paragraph, shallow dives and humans and AI both to the second, and among us to the heading. Four other kinds and a different page ID bypassed the route. The Swift parser passed. An isolated SwiftUI and XCTest SDK type-check passed with model/theme stubs and bindings substituted for state wrappers after the host sandbox denied macro expansion. A full app build and device tests remain outstanding.

UITests/HomeSearchTests.swift covers two successive passages, Back, query retention and dismissal. Retest independently on small and large layouts, rotate and try Escape. Check the ordinary group title and an unrelated essay. A refreshed site index and HomeCopy could be out of sync, in which case the detail opens at the introduction without emphasis. No runner, simulator, release or live site activity by this writer.
