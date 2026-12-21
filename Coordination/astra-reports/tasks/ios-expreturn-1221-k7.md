# ios-expreturn-1221-k7

Astra / experiment return K7. QA-020 test correction. Independent device retest pending.

Branch `astra/ios-expreturn-1221-k7` at 81e05408f5bb509dfb5f6977c2c6a5538dacffc2. Base C6 217491805848d49985c7ee95b86d460be9b12683, 103 ahead and zero behind main dd24f6544f494edad6345dde3408429b5d9b3de5. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. Only UITests/ExperimentReturnTests.swift changed.

## Diagnosis

[C1 iPad job 156899147563](https://github.com/pundirp/artificialminds-app/actions/runs/50837085959/job/156899147563) stopped this test at line 42 after 30.145 seconds. No workflow artifact was available to inspect the actual frame. C1 and C6 had identical test source. The test waited for every Close button to disappear. ReaderView opens its Contents column by default on regular iPad windows at least 700 points wide with ordinary type and chapters. ContentsSheet and ExperimentScreen each supply a Close button. The lead independently observed the experiment Close at [10,36 74x36] replaced by Contents Close at [243,102 44x44] on baseline iPad Pro. The baseline still needed two Back taps, a separate product defect addressed earlier.

## Changes and evidence

Follow the fifth experiment from Can Artificial Minds Feel? Search Me. Require the link in each web view to be hittable before tapping. After From the essay, require the experiment web view containing that link to disappear, the original essay view to reappear and the original Close count to return. Capture the returned frame even if the disappearance timed out. Keep the two-second wait for deferred navigation and require exactly one Back to dismiss the reader and reveal hittable Home. No layout exemptions or retries.

The updated test type-checked against the iOS Simulator SDK. A Swift harness ran both versions with simulated selectors for narrow and wide layouts. The old check rejected a correct wide return and could accept an unrelated page with a working Back. The new version accepted both correct returns and rejected all ten simulated failures across layouts. Cases included inert link, duplicate essay, additional Close, wrong page and immediate return to Home. This models assertions only. It does not verify WebKit or device behavior.

Independent retest requested on SE, folded and unfolded Duo, iPad mini and iPad Pro 13. Check that the essay is in place, the original column persists, and one Back reveals Home. No runner or simulator used by this writer. No product, candidate or site changes.
