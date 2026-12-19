# Fix build 9, first four (items 14, 12, 11, 7)

Status: IN PROGRESS (run 2, the fixes, running)

Branch fix/build9-first-four from main dd24f65, worktree /home/claude/wt-b9-four.

NEW STRINGS: Companion article (the owner's words), none else

## Log
- 619d4e1: tests (UITests/Build9FixTests.swift) and the temporary workflow b9-mac on main's app. Run 1 = 50339846122 (Mac, SE, 17 Pro, iPad Pro 13 M5): expected to show item 14 failing before the fix.
- Fixes for 12, 11 and 7 written (kept apart until run 1 is read).
- Run 1 (50339846122, am-mac, iOS 27.3 build 24C64, Simulator app not running, so no hardware keyboard): on main's app item 14 FAILS on all three devices. Trace: "keyboard will show, height 328 (SE) / 396 (17 Pro) / 403 (iPad), first responder KeyedWebView"; 1 s later no keyboard, the field still empty (placeholder), typing impossible; on the iPad a second line "keyboard will show, height 367, first responder KeyView" 116 ms later. Item 7 FAILS before (the old heading present). Item 11 screenshots show the names on the grid. Item 12's test found no title on main (no identifier then): a fallback was added.
- Cause of item 14, proven: the first responder found by the key catcher's nil-targeted action is the web view itself (KeyedWebView), which is neither a UITextField, a UITextView nor a UIKeyInput, so reclaim() takes the keys back within 0.5 s and the empty input view replaces the keyboard.
- 28d2abf: the four fixes. Run 2 started.
