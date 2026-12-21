# QA-038 · ios-settings-1221-d17

Astra / Settings D17 on astra/ios-settings-1221-d17 339268756860cb7579b27a8e5bc8025b880ed650, direct C20 child 204a9dc8a668020b11fbef5feeb7eebab4a9409b. All two files matched the remote. No integrated branch edits.

## Evidence

Lead saw two C19 SE portrait failures at maximum type with fixture A and first launch. Gallery Keep partially completed (98 of 99), retry, flick to bottom, tap Privacy at y446–577 and return. About was y286–460, Send a message clipped and Privacy off screen. Manually returning to the bottom and repeating gave the same result.

C20 has byte-identical D15 SettingsReturnTests and D16 SettingsView. D15 only observed initial positive height, consumed Privacy once and relied on a ScrollPosition edge request tracking later changes. Both Keep rows load their kept state asynchronously. With first launch no bundled pages are carried, so the essay actions can add height too. The gallery availability check finishes in a separate task, adding the warning, count, progress bar and extra retry pill at maximum type. Those intermediate heights are inferred from source, not measured on a device.

D17 observes content and usable viewport height, excluding scroll offset. It targets Privacy on first layout, then explicitly scrolls to it again if either height changes, until the scroll view enters tracking or interaction. No fixed delay or retry timer. About and the offline shortcut retain their one-shot targets. The test still checks the full row after two returns and now scrolls up to Reading before dismissing, to check that manual motion takes over.

## Checks and limitations

Both files parsed. Swift 5 and 6 type checks passed against the iOS Simulator SDK for the complete UI test and a reduced Settings host with the extracted modifier and substitute State wrapper. The isolated Swift replay passed 192/192 combinations of four routes including no destination, two interaction phases, four synthetic height sequences and six destination delivery points. It uses a modeled proxy that clamps the final link to the bottom, not real SwiftUI layout. No UI, simulator or runner used.

Independently repeat the exact partial Keep fixture sequence twice on SE, wait through the gallery result, check Privacy remains entirely visible and swipe up the list to Reading. Repeat with ordinary shipped offline state, after successful Keep and with About and offline shortcut controls. The native test uses ordinary offline state and does not create the malformed image fixture.