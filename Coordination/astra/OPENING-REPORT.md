# Three dots, three letters

**Use the three dots already on the television.** Keep the red housing. The eyes glance up, white opens behind the three holes and each one leaves for its own letter. The middle dot goes highest and arrives last. The original two smaller rebounds, the compression of each i and the lift to Home are unchanged in shape.

## Watch the new cut

[Motion at 60 fps](Three/motion.mp4) uses the app's Swift positions, artwork and landing curves rendered against a captured Home screen. This timing study starts at the first animated frame, with no system loading time. The drawing approximates the dot outlines and final Home placement.

In these Release simulator recordings, the previous Gloss cut is on the left and this one is on the right. Playback is at original speed, aligned by the first window growth. Capture clock resets were corrected before alignment. The SE shows the change most clearly.

| Film | First mostly white picture | Home reveal underway |
|---|---|---|
| [iPhone SE](Three/se.mp4) | 2.13 s | about 3.3 s |
| [iPhone 17 Pro Max](Three/max.mp4) | 3.27 s | about 4.3 s |
| [iPad Pro](Three/ipad.mp4) | 2.77 s | about 4.7 s |

Times above include the system launch and simulator stalls. In all three the window opens straight into red. The larger simulators paused long enough to erase the time saving on those takes. The slight change in red at handoff is still there. Test on hardware before judging launch speed. The same still can show briefly on a cold start to a link or restored article and with Reduce Motion. Those paths skip the animation.

## Clock and verification

- Starting when the app animates, white begins at 0.296 seconds and fills the window by 0.463. The dots leave at 0.533 seconds. They land at 1.01, 1.07 and 1.03 seconds from left to right. Home begins to appear at 1.54 seconds. Total motion is 1.93 seconds, previously 3.00.
- The TV takes 1280 drawing milliseconds at 2.4x. The name starts directly at 600 drawing milliseconds and continues at 1.4x. The single drop and connecting necks never render. The reference motion remains available in AMCore. The TV still consumes a touch that starts on it, including an initial drag.
- Run 53052215328 built Release and passed all three opening UI tests in Debug on SE. The unchanged 0.0003 image tolerance passed at the handoff. The screen test now checks all three positions. Unit checks follow separation and the existing response after impact. The test changes received independent review. No thresholds were relaxed.
- The separate 1.06 icon scale recommendation stands. No website change or submission.

---

## Historical comparison only

The report below describes the superseded three-second cut. Its films compare the white launch with the first Gloss implementation.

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
