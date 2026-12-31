# Gloss opening | 31 December

**Use the television itself for the first frame.** It grows out of the tapped icon. The eyes can wait while the app loads. The first white belongs to the middle hole, where the reader can see what made it.

## Watch

Today's white launch and original drop are on the left. Gloss is on the right. Both sides use the same enlarged Gloss icon to isolate the change in the opening. These are silent Release simulator recordings at real speed, aligned on the first visible expansion of the window. No time was cut out of either opening.

| iOS 27.3 simulator | White before TV | First mostly white frame after expansion | Home reveal underway |
|---|---|---|---|
| [iPhone 17 Pro Max](Films/max.mp4) | none seen | 2.37 s | about 4.1 s |
| [iPad Pro 13-inch](Films/ipad.mp4) | none seen | 2.33 s | about 4.2 s |
| [iPhone SE, 3rd generation](Films/se.mp4) | none seen | 2.17 s | about 4.0 s |

The clocks start when the window begins to grow, half a second into the films. The CSVs sample 36 by 64 pixels at 30 Hz. Mostly white means over 90% with every channel above 235. That measure includes the later white behind the dots. I checked the picture sequences as well. The 30 Hz exports cannot recover pictures the simulator failed to record.

## What changed

- Yes to 1.06 on all four icon groups. Keep the corrected front-to-back order. [Gloss-106.json](Gloss-106.json) is the exact icon.json used with the icon branch at 9a1c989e for the recordings. Apply it there when combining the two branches. The opening branch does not replace the app icon target.
- The launch storyboard and the first app picture draw the same opaque sRGB television and background. The drawing fades to that red at all four edges. The square is the smaller of 123.5536% of window width and 108.6076% of height, centred at 49% of window height. The window reflection stays on the glass.
- One clock runs the television for one second and the existing bouncing dots for two. The stems still compress on landing. Three seconds is animation time. System launch, slow drawing and waiting for Home can extend the tap-to-Home time. The timeout still uncovers Home.
- The TV catches a touch until lift. A tap on the eyes ends the opening without choosing a hidden tab. A finger drag starting there also dismisses and consumes that first contact. Wheel and trackpad scrolls, keys and VoiceOver bypass the touch shield. Links still interrupt.
- The last 48 model milliseconds (37.5 ms on screen) blend the converging ink onto the actual SwiftUI drop so Canvas rounding cannot leave a one-frame jump. The first SE check measured 0.000646 changed area at the join against a limit of 0.0003. The limit stays unchanged.

## What this costs

The system has one static launch screen. An article, widget, restored screen or Reduce Motion launch may briefly show the still television before going to its destination. The animated opening is skipped on those paths. [Apple's launch guidance](https://developer.apple.com/design/human-interface-guidelines/launching/) favours the first screen and discourages a splash logo. This proposal matches the first frame on Home only. Check those other routes on hardware before deciding.

## Evidence and limits

- Runs 53044989004 (control), 53046592285 (tablet and tests), 53047591959 (isolated phones). Tests ran on SE in Debug. All three passed on the second build, including a tap over Latest, launch eligibility and the exact join test that failed earlier. No threshold or skip changed. Quick check 53046592295 passed. Public-path scans returned zero problems on all three Mac runs.
- The white interval is gone in these captures. A smaller colour change remains. The bottom red channel on phone and tablet goes from about 202 to 185 at the handoff, even with the same sRGB asset. Do not bake a simulator-specific correction into the artwork without checking a physical device.
- The SE recorder timestamp went backwards from 12.4817 to 10.805 seconds at frame 248. The comparison offsets that and subsequent timestamps by 1.693333 seconds, placing the next frame one 60 Hz interval later. This preserves the recorded eye movement. Treat SE times as approximate. Earlier phone timestamps also reset during setup. Neither tablet recording had that issue. The recordings include holds and do not prove every frame arrived. One earlier SE take went directly to an article after the still. Its cause is unconfirmed.
- The original 1024 square is still the detail limit on a large display. No visible hard seam in the portrait comparisons. Checked first-frame geometry in seven window shapes by calculation. No claim of hardware frame rate, physical colour, VoiceOver, external keys, trackpad, landscape iPad or split-window visual verification.

The build used the handover at ac31ac32 plus these changes. The simulator harness added the separate Gloss icon, generated the test bundle plist and switched off the television and its faster clock for the control. The temporary workflows are excluded from the final tree. No submission or site changes.
