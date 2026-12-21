# QA-075 · ios-experiments-1221-d19

Astra / Experiments D19 on astra/ios-experiments-1221-d19 a6d9aa0858b237f457685c70bbf7e70fc91e8911, direct C22 child 127c933421f5fcea6c45aa685ed77e4516c0567f. Both files matched the remote. No integrated branch edits.

## Failure and repair

The lead found a lost Experiment 5 card on C2 iPad Pro 13-inch. Large landscape offline, Close without a change preserved the card. Large to maximum type while covered returned near the first experiment. A turn from portrait to landscape followed by experiment → essay → Back also lost the card. C22 still used only remembersScroll with a raw offset. Its horizontal cards stack vertically at accessibility sizes. Even without a change in card width, rotating a 760-point capped list into a shorter viewport can hide the final row.

D19 captures the chosen card and layout before presenting either cover. Similar to Latest QA-044, it preserves the normal offset and restores by identity after reflow. This list also observes viewport height and keeps the target across the transient uncover between closing the experiment and opening the essay. After the first reflow it follows further resizes until a manual scroll, another selection, tab switch or back-to-top action. Existing cold-launch offset storage stays in place. The ExperimentScreen portion of the source remains byte-identical to C22. No reader-visible words changed.

## Checks

Both files parsed. The new XCTest and the actual list with stand-in models, State and row rendering type-checked against the iOS SDK in Swift 5 and 6. Swift replay used the extracted task body with a modeled scroll proxy. All 72 combinations passed across the essay and five experiments, width/height, height-only and type changes, with or without a transient reveal and late dimensions. Controls checked same layout, hidden state, reverse resize and cleared selection. No native run or UI.

Independent retest on iPad Pro 13-inch should repeat the two exact sequences above, then reverse maximum to Large and check an unchanged layout. Confirm manual scroll, active-tab retap, tab switch and Search still work. ExperimentsReturnTests covers same-layout Close, rotated Close and rotated Back via the first experiment-page link to the essay. The automated tests use a fixed maximum type. Mid-session Dynamic Type changes and actual card positioning need interactive verification.