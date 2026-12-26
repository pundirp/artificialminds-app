# Tests 1, for brief 6: the new testing system, judged by the faults that readers found

**In work. The verdict comes to the top when the last run has ended.** So far 36 faults: 5 caught, 0 caught late, 2 missed, the rest not judged yet.

Judged: `fable/v2` at `c5b0b36` for the app, `fable/v2-site` at `3e49586` for the website. `Tests/REGISTER.json` is gone there, and `Tests/tree/` has taken its place. The steward's page is `Tests/STEWARD.md`.

## 1 and 2. The faults, and whether the new system sees them

**Caught** means before a build: by the quick check on every push, or by the gate before a merge. **Late** means that the full run alone sees it. It runs by hand, so the fault can reach TestFlight first. **Missed** means that no test sees it. "Run" means that I put the fault back and ran the test. "Read" means that I read the test.


**Pages**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 1 | Figure 3 of A Likely Story loses the end of its last line, and a heading reads "WATERMAR" | iPhones, folded Duo, iPad mini | `22e0621` `81d3831` | not judged yet |  |  |
| 2 | Figure 6 of the Truck falls apart at Extra large | iPhone, iPad Pro | `81d3831` | not judged yet |  |  |
| 3 | Figure 7 of the Attention article crosses its box | iPhones, folded Duo, iPad mini | `22e0621` | not judged yet |  |  |
| 4 | At Extra large the year on a Canon card lies over the next card | iPad Pro | `acb76c3` | not judged yet |  |  |
| 5 | A drawing stands at about twice its size at Extra large | iPad | `ed25a24` | not judged yet |  |  |
| 6 | The timeline of A Likely Story has entries with no drawing | all | `acb76c3` | not judged yet |  |  |
| 7 | Experiment 1 shows a whole empty screen after "Two reports" | all | `81d3831` | not judged yet |  |  |
| 8 | Experiment 5: a swipe over the column places the marker | SE, folded Duo | `22e0621` | not judged yet |  |  |
| 9 | Experiment 4 tells its result before the press | all | `a76c50c` | **missed** | No test reads what a page says too early | read |
| 10 | The Canon's ranking table opens by itself | all | `acb76c3` | not judged yet |  |  |
| 11 | A new version of the site's pages puts the article's title behind the bar | all | `db919be` | not judged yet |  |  |
| 12 | A page moves by a point just after it has opened | all | `1aece27` | not judged yet |  |  |
| 13 | "This browser tab" stands on a page inside the app | all | `733f5da` | **caught** | `visible-words`, quick | **run** |
| 14 | Two of the site's twelve articles are missing from Home | all | `ed02b86` | **caught** | `TwelveArticleTests`, unit, quick | **run** |

**The reader's place**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 15 | Continue reading offers an article that was only glanced at | all | `1584155` | **caught** | `ShellRulesTests/testAGlanceFromSearch...`, unit, quick | **run** |
| 16 | An article that was glanced at from Search opens deep in its sources | all | `89c13b5` | **caught** | `ShellRulesTests/testALookAtTheSources...`, unit, quick | **run** |
| 17 | A place kept at a picture comes back somewhere else | Pro Max | `63d02f3` | not judged yet |  |  |
| 18 | After an update the law article opens at its top | all | `6fdf63f` | **missed** | The judged commit holds this fault, and its quick check and gate are green. main's own newer `reader-place` check finds it (18 failures) | **run** |
| 19 | Contents marks the wrong chapter while the page moves | iPads | `acb76c3` | not judged yet |  |  |

**Fingers**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 20 | A finger that rests on a row of the Menu and then scrolls opens it | all | `57eefb4` | not judged yet |  |  |
| 21 | The same in Search, Contents and Settings | all | `a477d4a` `33c894a` | not judged yet |  |  |
| 22 | A finger that slides sideways over a row opens it | iPhone | `2a37bc8` | not judged yet |  |  |
| 23 | A row stays red and underlined after a scroll over it | all | `89c13b5` | not judged yet |  |  |
| 24 | A swipe from the edge with the share panel up leaves the page | iPhone | `2a37bc8` | not judged yet |  |  |
| 25 | The swipe back works from the outer 16 points alone | iPhone | `63d02f3` | not judged yet |  |  |

**Screens**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 26 | Half of a sheet is grey on a turned iPad | iPads | `c618b57` `f6be196` | not judged yet |  |  |
| 27 | The gallery's pictures come in under a white film | all | `cb65cb7` `63d02f3` | not judged yet |  |  |
| 28 | The gallery goes to its top when the iPad is turned | iPad | `33c894a` | not judged yet |  |  |
| 29 | A card that stands low on Home opens out of sight | iPhone SE | `2a37bc8` | not judged yet |  |  |
| 30 | iPad Home: a strip with no titles, and an open card with no way in | iPads | `1584155` | not judged yet |  |  |
| 31 | At the largest system text Settings has one text size left, and its title breaks in two | iPhones, folded Duo | `1584155` | not judged yet |  |  |
| 32 | At the largest system text Experiments leaves the row of tabs | iPad | `7844141` | not judged yet |  |  |
| 33 | Search finds three results while typing and one after Search | all | `a477d4a` | not judged yet |  |  |
| 34 | "Keep for offline" stays after all is kept, and its sizes do not add up | iPhone | `1584155` | not judged yet |  |  |
| 35 | The small widget is empty | SE, iPad mini | `b72b011` | **caught** | `WidgetPictureTests`, unit, quick | **run** |
| 36 | VoiceOver hears no direction for the viewer's arrows, and no search count | all | `06a647c` | not judged yet |  |  |

## 3. What earns its place

Comes next.
