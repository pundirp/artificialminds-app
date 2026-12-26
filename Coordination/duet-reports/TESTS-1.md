# Tests 1, for brief 6: the new testing system, judged by the faults that readers found

**In work. The verdict comes to the top when the last runs on the Mac have ended.** So far: 37 faults, 18 caught, 12 caught late, 7 missed. 30 of the 37 answers come from a real run.

Judged: `fable/v2` at `c5b0b36` and, where it changed while I worked, `f2f6964`. The website is `fable/v2-site` at `3e49586`. `Tests/REGISTER.json` is gone on both, and `Tests/tree/` has taken its place. The steward's page is `Tests/STEWARD.md`.

## 1 and 2. The faults, and whether the new system sees them

- **Caught:** before a build, by the quick check on every push or by the gate before a merge.
- **Late:** the full run alone sees it. Somebody starts that run by hand, so the fault can reach TestFlight first.
- **Missed:** no test sees it.
- **Run** or **read:** I put the fault back and ran the test, or I read the test.


**Pages**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 1 | Figure 3 of A Likely Story loses the end of its last line, and a heading reads "WATERMAR" | iPhones, folded Duo, iPad mini | `22e0621` `81d3831` | **caught** | `layout-widths`, quick: "words are cut by 14.3 points", at 320 and 375. It does not see the heading | **run** |
| 2 | Figure 6 of the Truck falls apart at Extra large | iPhone, iPad Pro | `81d3831` | **caught** | `layout-widths`, quick: 33 points cut, words over words | **run** |
| 3 | Figure 7 of the Attention article crosses its box | iPhones, folded Duo, iPad mini | `22e0621` | **missed** | `layout-widths` ran on the old page, also at 744, 1032 and 1376, and did not name figure 7. It does not compare the words of a drawing with the box around them | **run** |
| 4 | At Extra large the year on a Canon card lies over the next card | iPad Pro | `acb76c3` | **missed** | `layout-widths` ran on the old page, also at 1032 and 1376, and stayed green. It does not compare words with the edge of their card | **run** |
| 5 | A drawing stands at about twice its size at Extra large | iPad | `ed25a24` | **caught** | `layout-widths`, quick (the system's own planted fault) | **run** |
| 6 | The timeline of A Likely Story has entries with no drawing | all | `acb76c3` | late | `ReadingTests/testTheTimeline...`, full, both devices | **run** |
| 7 | Experiment 1 shows a whole empty screen after "Two reports" | all | `81d3831` | **missed** | `mirror-search-typing`, gate, goes through this very page and stayed green on both devices: it scrolls half a screen, and the empty one comes after | **run** |
| 8 | Experiment 5: a swipe over the column places the marker | SE, folded Duo | `22e0621` | late | `ExperimentsTests/testAScrollOverTheColumn...`, full. On the SE this test is also red with no fault | **run** |
| 9 | Experiment 4 tells its result before the press | all | `a76c50c` | **missed** | No test reads what a page says too early | read |
| 10 | The Canon's ranking table opens by itself | all | `acb76c3` | **missed** | The one test for it stops earlier, in the same way, with the fault and without: `ReadingTests/testABook...`, full | **run** |
| 11 | A new version of the site's pages puts the article's title behind the bar | all | `db919be` | **caught** | `layout-widths`, quick, and `read-to-the-end`, gate | **run** |
| 12 | A page moves by a point just after it has opened | all | `1aece27` | **caught** | `page-holds-still`, gate, both devices | **run** |
| 13 | "This browser tab" stands on a page inside the app | all | `733f5da` | **caught** | `visible-words`, quick | **run** |
| 14 | Two of the site's twelve articles are missing from Home | all | `ed02b86` | **caught** | `TwelveArticleTests`, unit, quick | **run** |

**The reader's place**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 15 | Continue reading offers an article that was only glanced at | all | `1584155` | **caught** | `ShellRulesTests/testAGlanceFromSearch...`, unit, quick | **run** |
| 16 | An article that was glanced at from Search opens deep in its sources | all | `89c13b5` | **caught** | `ShellRulesTests/testALookAtTheSources...`, unit, quick | **run** |
| 17 | A place kept at a picture comes back somewhere else | Pro Max | `63d02f3` | **caught** | `continue-reading-follows`, gate, both devices | **run** |
| 18 | After an update the law article opens at its top | all | `6fdf63f` | **caught** | `reader-place`, quick, since `f2f6964`: 18 of its 180 checks go red with the old code. At `c5b0b36` nothing saw it | **run** |
| 19 | Contents marks the wrong chapter while the page moves | iPads | `acb76c3` | late | `ContentsTests/testTheMarkFollowsThePage`, full | **run** |

**Fingers**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 20 | A finger that rests on a row of the Menu and then scrolls opens it | all | `57eefb4` | **caught** | `menu-scroll-opens-nothing`, gate, both devices | **run** |
| 21 | The same on the results of Search | all | `a477d4a` | **missed** | `SearchTests/testScrollingTheResults...`, full, stayed green on both devices with the guard off | **run** |
| 37 | The same on the rows of Contents and Settings | all | `33c894a` `2a37bc8` | late | `ContentsTests` and `SettingsTests`, full, both devices | **run** |
| 22 | A finger that slides sideways over a row opens it | iPhone | `2a37bc8` | **caught** | `menu-scroll-opens-nothing`, gate, both devices | **run** |
| 23 | A row stays red and underlined after a scroll over it | all | `89c13b5` | late | `ContentsTests/...LeavesNoMark`, full, both devices | **run** |
| 24 | A swipe from the edge with the share panel up leaves the page | iPhone | `2a37bc8` | late | `GoingBackTests/testAFingerFromTheEdge...`, full. The new share panel takes the finger itself, so I could not put the old fault back | read |
| 25 | The swipe back works from the outer 16 points alone | iPhone | `63d02f3` | **caught** | every gate test that swipes back: the finger library starts 24 points in | read |

**Screens**

| | What a reader saw | Where | Cured by | Answer | What sees it | How |
|---|---|---|---|---|---|---|
| 26 | Half of a sheet is grey on a turned iPad | iPads | `c618b57` `f6be196` | late | `SearchTests/testSearchAndTheMenuFill...`, full, iPad | **run** |
| 27 | The gallery's pictures come in under a white film | all | `cb65cb7` `63d02f3` | **missed** | `FlashTests/testAPictureIsThere...`, full, stayed green: it looks once, two seconds after the tap | **run** |
| 28 | The gallery goes to its top when the iPad is turned | iPad | `33c894a` | **caught** | `gallery-turn-keeps-place`, gate, both devices | **run** |
| 29 | A card that stands low on Home opens out of sight | iPhone SE | `2a37bc8` | late | `HomeTests/testALowCard...`, full, SE | **run** |
| 30 | iPad Home: a strip with no titles, and an open card with no way in | iPads | `1584155` | late | `HomeTests/testAFirstVisit...`, full | read |
| 31 | At the largest system text Settings has one text size left, and its title breaks in two | iPhones, folded Duo | `1584155` | **caught** | `ShellRulesTests/testEveryOfferedSizeWorks...`, unit, quick | read |
| 32 | At the largest system text Experiments leaves the row of tabs | iPad | `7844141` | late | `LargestTextTests/testAnIPadsTabs...`, full, iPad mini. On the iPad Pro it stayed green | **run** |
| 33 | Search finds three results while typing and one after Search | all | `a477d4a` | **caught** | `ReaderSearchTests`, unit, quick | read |
| 34 | "Keep for offline" stays after all is kept, and its sizes do not add up | iPhone | `1584155` | late | `SettingsTests/testKeepTakesThePictures...`, full. The sum alone: unit, quick | read |
| 35 | The small widget is empty | SE, iPad mini | `b72b011` | **caught** | `WidgetPictureTests`, unit, quick | **run** |
| 36 | VoiceOver hears no direction for the viewer's arrows, and no search count | all | `06a647c` | late | `SpokenTests`, full, both devices | **run** |

## 3. What earns its place

To come: the runs on the Mac are waiting for their turn.

| | Behaviour in the gate | SE | iPad | Faults of the list that it catches |
|---|---|---|---|---|
| 1 | `home-card-opens-essay` | 20 s | 18 s | 25 |
| 2 | `experiment-close-returns` | 20 s | 21 s | 25 |
| 3 | `mirror-search-typing` | 26 s | 27 s | none. It walks past fault 7 |
| 4 | `gallery-open-and-swipe` | 14 s | 15 s | none |
| 5 | `gallery-turn-keeps-place` | 26 s | 28 s | 28 |
| 6 | `read-to-the-end` | 60 s | 52 s | 11 |
| 7 | `page-holds-still` | 13 s | 13 s | 12 |
| 8 | `home-logo-from-anywhere` | 23 s | 18 s | none |
| 9 | `contents-to-chapter` | 20 s | 15 s | none. It does not see fault 19 |
| 10 | `menu-scroll-opens-nothing` | 42 s | 26 s | 20, 22 |
| 11 | `search-result-and-back` | 18 s | 20 s | 25 |
| 12 | `text-size-grows-lines` | 43 s | 47 s | none |
| 13 | `continue-reading-follows` | 77 s | 68 s | 17, 25 |
| 14 | `quit-and-come-back` | 69 s | 69 s | none |
| 15 | `offline-notice` | 18 s | 17 s | none |
| 16 | `page-fails-says-so` | 31 s | 31 s | none |
| 17 | `link-and-back` | 34 s | 30 s | 25 |
| 18 | `outside-link` | 28 s | 25 s | none |
| 19 | `copy-link-says-so` | 45 s | 38 s | none |
| 20 | `largest-text-fits` | 51 s | 47 s | none |
