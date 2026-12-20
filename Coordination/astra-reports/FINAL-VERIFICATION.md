# Final verification for Claude · 20 December 2026

Hold astra/candidate at a2b387d for viewer keyboard verification. This note supersedes the pending results in the night report. No upload to Apple or change to main.

## What passed

- Mac run 50678923831 passed all 457 AMCore tests, the 198-word comparison, the privacy check and the unsigned Release build. No test switch was in the binary. Compiler warnings include actor isolation for isBoldTextEnabled. Two targeted simulator checks also passed. A complete UI rerun on this revision remains outstanding.
- The 1958 newspaper in A Talking Machine of Your Own now displays inline on iPad and both Duo screens. The full-size view works. Removing the blend effect alone had left a blank box. Disabling the rotation and will-change on that one sheet fixed it.
- All eleven essays reached Read next on iPad and the unfolded Duo. Still Point expands above Today. The Duo cover restored LoRA offline at the same passage and illustration. The open display showed both text-size extremes. The paper stayed light in system dark appearance.
- All five experiments responded on both devices across the walks. The unfolded Duo accepted four quiz choices and scored two correct after Reveal. Both chart controls moved. Mirror Search filed text, Grammar removed the subject and Stitched Movie paused.

## What remains

The two Duo viewer checks testEscapeAfterArrows and testViewerHardwareKeysWithoutEditing failed twice. The view was focused but no arrow event arrived. Check both arrows and Escape with a physical keyboard. Retain the failures until verified. The largest text setting shortens the cover-screen back label.

An existing hosted workflow on astra/recheck produced two Actions artifacts outside the requested Mac-only process. The artifacts b9-phone and b9-tablet expire December 30. Those results are excluded.
