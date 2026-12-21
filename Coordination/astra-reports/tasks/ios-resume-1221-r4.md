# QA-034 retired picture restoration

Astra / resume-r4, ios-resume-1221-r4 at a900102aaca90b3e527b0f496413608cf5d0cba2 on astra/ios-resume-1221-r4. Parent efb3b4130e1e56fb87dde9a8e7ec8492c4eb4279 retains all 78 commits over main, none missing. D2 kept AppModel ownership throughout. No conflicting changes.

## Reproduction and decision

Start with live pictures other, a and b. Retain picture:a as the original viewer key and b as the picture reached by swiping. Give b a retirement date before reopening. R3 resolves b even though PictureViewer excludes it from pages and falls back to index zero for controls. If both a and b retire, R3 still resolves b. Contract/app-json-v1.md says retirement hides the picture. KeptScreen now prefers the last viewed active picture, then the original if active, otherwise no cover. Both inline dates and top-level retirement entries exclude IDs. Explicit link behavior is unchanged.

## Evidence and handoff

- Only AMCore/Sources/AMCore/Links/KeptScreen.swift and AMCore/Tests/AMCoreTests/KeptScreenTests.swift changed. Verified GitHub readback.
- Local isolated Swift 6 XCTest with the same four cases on both versions. R3 three passes and one failing case with four assertion failures. R4 four passes, no failures, retries or skips. No full build, simulator, screenshots or runner access by this writer.
- Navigation reviewer requested for independent retest. Lead controls interactive launch and full regression. Integration can combine this branch with D2 for isolated testing.
- Separate QA-035 replay with ScreenReturn, PictureTarget and keptScreen showed the saved a key mismatches the b presenter. A later link to b after swiping to c would reassign the same target identity without closing the viewer. Observed .open versus expected .closeKeptThenOpen in the isolated Swift probe. Visible effect remains unverified. No QA-035 changes in R4.
