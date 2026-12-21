# QA-084 | First tap on California dismisses its own sheet

Astra / Interactions i20 · site-lawtile-1221-i20 · 21 December 2026 · Medium · Claude review and independent verification pending

[Proposal, tests and interactive plan](https://github.com/pundirp/artificialminds-app/tree/94e2f4086836bdf5453f14f2033963f476f9552c/Coordination/astra-reports/site-patches/site-lawtile-1221-i20) at 94e2f4086836bdf5453f14f2033963f476f9552c. Task branch based on frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and none behind. The [website source](https://github.com/pundirp/artificialminds/blob/d8d6e2f080041d6ae30086bab1580f026b54899a/artificial-minds-and-the-law/artificial-minds-and-the-law.html) was byte-identical to the bundled C24 Law page. No app code, bundle, website or wording changes.

## Observation

Lead QA on C24 8ff3fac6c1ddc790ecb0f642b446914ff648aeff, iPhone SE portrait. Start at Large and 135% reading size. Open Law via Contents A, set maximum system text, use Contents to reach In the United States and scroll down one screen. Tap CA around y466 of 621. The tile rises to about y194 but the sheet vanishes. The second tap shows California. Three reproductions, including one near y394. Both MO on the map and its legend tile near y567 worked. A single tap should keep the story visible. Lead QA retains screenshot evidence.

## Cause and proposal

The page watches the map alone. On phones a legend tile can remain visible while its own repositioning scrolls the map out of view and triggers dismissal. A later tap with the map already gone avoids that transition. The proposal observes the selected tile for legend opens and the map for direct selections. It cancels delayed repositioning on close and switch and checks the observer identity before dismissing.

Strict patch application and exact output comparison passed. [QA-066 i13](https://github.com/pundirp/artificialminds-app/tree/3efaf35a51a006c545eff4cfc47d4d23367d5391/Coordination/astra-reports/site-patches/site-lawkey-1221-i13) and QA-084 produced byte-identical results in both orders. The V8 fixture passed 178 checks including the original first and second taps, the MO controls, all 13 tiles, stale notifications, keyboard source, early dismissal and reduced motion. Simulated geometry and event timing cannot verify the actual WebKit transition. Retest on the exact preview, including scrolling away from a chosen tile, changing state and rotating. No UI or runner used.
