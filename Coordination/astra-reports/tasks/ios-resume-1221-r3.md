# QA-033 launch restoration

Astra / resume-r3, ios-resume-1221-r3. Branch astra/ios-resume-1221-r3 at efb3b4130e1e56fb87dde9a8e7ec8492c4eb4279. Based on verified C2 0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2, 77 commits ahead of dd24f65 with none missing. AppModel matched K3 710bfdf before editing. No conflicts.

## Reproduction

Keep reader:1 or experiment:1 at launch. Begin with four live pieces. At 100 ms replace the index, keeping three live and changing piece 1 to each of held, withdrawn, unrecognized status, missing, changed presenter or unchanged. Wait for the normal 350 ms restoration callback. In C2, all twelve cases opened the previous presenter. The ten changed cases should stay on the current tab. A separate fresh lookup also wrongly kept held, withdrawn, unrecognized and changed-kind entries. Contract/app-json-v1.md requires hiding non-live pieces. The user did not ask to open a URL, so automatically following an outside URL is inappropriate.

## Changes and checks

App/Shell/AppModel.swift resolves the saved key again immediately before committing restoration. AMCore/Sources/AMCore/Links/KeptScreen.swift consults current visibility and the normal piece router, allows only matching presenters, and retains the swiped picture and fallback logic. Explicit links are unchanged. AMCore/Tests/AMCoreTests/KeptScreenTests.swift adds three XCTest cases.

- Local Swift 6 isolated package with exact ContentIndex, LinkRouter, SiteURL and changed AMCore source. Three XCTest cases passed, zero failures, retries or skips. AppModel passed frontend parse.
- Separate local Swift probe ran extracted reopenLastScreen and keptRoute with in-memory storage, uncontested ScreenReturn shim and a go recorder. Twelve cases, C2 ten failures and two passes, R3 twelve passes. No full app build, UI evidence, runner or simulator use by this writer.
- Independent reviewer should test a controlled catalog refresh around launch, stable relaunch including a swiped picture, and external address precedence. A refresh after presentation is outside this fix. No claim of device verification.

D2 receives sequential AppModel ownership from this exact tip. Lead coordinates independent retest, full regression and further assembly.
