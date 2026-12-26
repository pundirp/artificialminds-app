# What was decided about the tests, newest first

One line for each decision: date | who asked | behaviour | COVERED, EXTEND, NEW, OUT or WAITING | why.
A change of the gate has the word "gate". A higher budget has "budget" and "owner approved".

2026-12-26 | a verifier | tab-kept-while-away | WAITING | tabs-come-back holds a quit alone; no test goes to another tab and back
2026-12-26 | main at 10ae5ad3 | changed-page-keeps-place | WAITING | it came into main's gate after the list of 20 was fixed. Here its screen test stands in the full run and its page check in the quick check; the steward rules on the gate
2026-12-26 | the full run | fields-take-a-finger | NEW | controls-named-and-sized found the Menu's field 24 points high; it waits by itself, so that the rest is still tested
2026-12-26 | the full run | contents-address-marked | NEW | split from contents-card-and-parts: an iPad fails this one claim alone, and it hid the others
2026-12-25 | the owner | gate | NEW | the gate is a fixed list of 20 behaviours, one in and one out; the other 13 screen tests of 24 December go to the full run
2026-12-25 | the owner | all | NEW | one tree says what is tested, one test for each behaviour at each level, and one steward lets tests in (Tests/STEWARD.md)
2026-12-25 | steward | apple-pictures | EXTEND | macOS already ran the cut JPEG in the same gate job, so the same test on the iPhone SE simulator goes
2026-12-25 | steward | layout-widths | EXTEND | the text sizes between 100 and 135 percent join it in the quick check, and the gate's own job for them goes
2026-12-25 | steward | drift-bundle, drift-hooks, drift-words | OUT | an older copy of the website is news and no fault, so they left the levels for the release checklist
2026-12-25 | steward | unit-logic, unit-search | OUT | 18 unit tests that a broader test repeats went; the few cases only they had moved into it
2026-12-25 | steward | all | OUT | planted faults went from 116 to 43: one for each gate test and quick check, and one for the finger library itself
