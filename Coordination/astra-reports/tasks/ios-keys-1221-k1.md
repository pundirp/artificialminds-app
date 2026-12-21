# QA-004 | Escape after filing a Mirror report

Task ios-keys-1221-k1, Astra keyboard audit K1. Awaiting independent retest. [Test-only change](https://github.com/pundirp/artificialminds-app/commit/5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4) on astra/ios-keys-1221-k1, based on bdb15728f0f79e53319a3b30de562e049625ff79. The candidate includes 43 changes beyond main (dd24f6544f494edad6345dde3408429b5d9b3de5) and has no missing main commits.

## What happened

In [lead QA's walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/50827665457), iPhone 17 Pro Max and iPad Pro 13-inch portrait, the report stayed open after Escape. The iPad trace contained neither key code 41 nor an Escape handler entry. Touch Close worked. This leaves key delivery unresolved. No product defect has been established by this signal alone.

## Coverage change

The previous XCTUI test sent a synthetic Escape and could skip when it was missing. The viewer already sends Escape on the isolated Duo using AMTestKeyboard. Both tests now share the same helper. On Duo, lack of dismissal fails the test. Other devices retain the existing missing-key skip. The typed value must also appear in the report. Failure captures the open state. No changes to product code, workflow, settings, or approved copy.

## Independent check

Use both bdb1572 and 5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4 on a disposable am-ci- Duo, offline. Run Build9FixTests/testEscapeAfterFiling, testMirrorSearchOneLineTakesTyping, testViewerHardwareKeysWithoutEditing and testEscapeAfterArrows. Verify the report includes “test”, the keyboard goes away before Escape and the Experiments tab is hittable after Escape. Compare 14-4-after-file-it, 14-5-still-open on a failure and 14-5-escape on success. Check real keyboard delivery separately. Do not count simulator input loss as a pass.

Swift 6.4.4 parsed the modified source. Reviewed the changed hunks and read back the exact GitHub file. No device or simulator run by this writer. No screenshot added by this writer. Lead QA coordinates the simulator and evidence. The product behavior remains open pending reproduction and independent retest.
