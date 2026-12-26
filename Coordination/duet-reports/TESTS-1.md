# Tests 1, for brief 6: the new testing system, judged by the faults that readers found

**The new system catches 31 of 37 real faults, 18 of them before a build. The gate takes 13 to 15 minutes for 20 tests, each on two devices. Ready to replace the old tests: no.**

It is close. The gate does its work: it takes about half the time of the old one, and it said no to a fault that I made up, in words that anybody understands. The full run is what holds me back. It alone sees 13 of the 37 faults, somebody has to start it by hand, and as a whole it has not been green yet. With ten of the old faults in the app at once, the gate still said yes.

**Five changes, most useful first:**

1. Make the full run green once, and let no build go to TestFlight without a green one.
2. Take three tests into the gate: the grey sheet on a turned iPad, the low card on Home, and the scroll in Settings. `experiment-close-returns`, `offline-notice` and `outside-link` can make room. It adds about 40 seconds and turns three late faults into caught ones.
3. Teach `layout-widths` to see words that leave their box in a drawing or on a card (faults 3 and 4).
4. Let three tests look longer or closer: the Mirror Search to its end, a picture in its first two seconds, and a scroll that starts on a search result (faults 7, 27 and 21).
5. Let a green quick check name what it did not look at, and put the plain gate command and `npm ci` at the top of the README.

Judged: `fable/v2` at `f2f6964`. I began at `c5b0b36`, and say so where the two differ. The website is `fable/v2-site` at `3e49586`. `Tests/REGISTER.json` is gone, and `Tests/tree/` has taken its place. The steward's page is `Tests/STEWARD.md`.

Of the 37 answers 30 come from a real run, and the others from reading the test.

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
| 8 | Experiment 5: a swipe over the column places the marker | SE, folded Duo | `22e0621` | late | `ExperimentsTests/testAScrollOverTheColumn...`, full, both devices. At `c5b0b36` it was red on the SE with no fault too | **run** |
| 9 | Experiment 4 tells its result before the press | all | `a76c50c` | **missed** | No test reads what a page says too early | read |
| 10 | The Canon's ranking table opens by itself | all | `acb76c3` | late | `ReadingTests/testABook...`, full, SE, since `f2f6964`. At `c5b0b36` that test stopped too early to see it | **run** |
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

Seconds from the gate's green run 51875325402. Fault 25 breaks every test that swipes back, since the finger library starts its swipe 24 points in.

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

**The gate with ten old faults in the app at once was green:** 43 of 43, in 13 min 11 s (51898385883). The ten are 6, 8, 10, 19, 23, 26, 27, 29, 32 and 36. Three tests of the full run went red with the same ten (51900330485), so the faults were awake. This is what late means for a reader.

**Gate tests that catch nothing here and guard nothing a reader would miss:** none. Eleven of the 20 catch no fault of the list, and four more catch fault 25 alone, but a reader would miss each thing they guard. `experiment-close-returns` comes nearest: beside the other swipes back it adds that the list stands within 2 points of its old place.

**Faults that nothing catches, with the cheapest test for each:**

| Fault | Cheapest test |
|---|---|
| 3, 4 | One more rule in `layout-widths`: words in a drawing stay inside their box, and words on a card stay inside the card |
| 7 | `mirror-search-typing` scrolls on to the page's end after "File it", and asks for words at each stop |
| 9 | One line in the script check of the experiments: the sentence with the result is hidden before the press |
| 21 | `testScrollingTheResults...` starts its drags on a row, as the Menu's test does, and is then seen to fail with the guard off |
| 27 | `testAPictureIsThere...` films the first two seconds after the tap. `FlashTests` already has the camera for it |

**Pairs that fail together for every fault:** none inside the gate. One pair outside it: `ShellRulesTests` and `SearchTests/testALookAtAResult...` both go red for faults 15 and 16. The unit test takes no time that can be measured, and the screen test takes 71 to 83 seconds on each device. One device would do for it.

## 4. The README, used as a fixer would

The branch is `duet/scratch-fixer`, and it stays. The fault: "Copy link" leaves ".html" out of the address "because it reads better", so the link a reader sends to a friend is not the page's address. The change is three lines in `App/Support/SharePanel.swift`.

| Step of the README | What happened | Time |
|---|---|---|
| `test.py where "copy link copies the address"` | The right test is the first answer | 0.1 s |
| `test.py quick --allow-missing-toolchain` | FAILED, for a reason of its own (trap 1). It says nothing of the fault | 6 s |
| Push, and the quick check on GitHub | **Green, with the fault in** | 4 min 33 s |
| The gate, started by hand on the branch | **Red, and only for this fault**, on both devices | 24 min 11 s, of it 8 min 8 s waiting for the Mac |

**The message is good.** "Copy link copies the essay's address and says so" is the sentence that broke, and under it stand the address that came and the address that should have come. Nobody needs a picture to understand it. It leaves out the file and the line of the test, which stand in the log of the Mac's job.

**What a tired agent at night would get wrong:**

1. **The README's own local command fails on a healthy copy.** In a fresh clone `quick --allow-missing-toolchain` ends in FAILED, because the page check wants fonts that `npm ci` brings. The line that installs them stands near the end of the README.
2. **Green looks like the end.** The quick check says "15 ran, 15 passed". It does not say that the behaviour just changed is tested in the gate alone and has not been looked at.
3. **The way to try the gate on one's own branch is missing.** The README names `ready/...` and the runs with planted faults. The plain command stands only in a comment in `gate.yml`.
4. **A red full run means nothing yet.** The first whole one (51887664385) had 7 failures, and the repair (`f2f6964`) changed the tests alone. After it the run of those tests (51894244649) had one test red on both devices, `search-whole-map`. That one was green on the SE an hour later, at `8163491` (51898064098). I have seen no whole run since the first.

## 5. The website's tests

**They catch none of the 12 marks on my two lists for the website, and they found 13 others that I had not named.** My marks are about words and looks. Theirs are about things that break.

Seven of the marks still stand in the copy of the site that the tests hold (`ee51e6c`), and the whole run on it was green in 8 minutes (51886937541). Those seven are answered by a run, and the other five by reading.

| | What a reader saw | Answer | Why |
|---|---|---|---|
| W1 | Safari: the first entry of Contents is underlined after a tap in the menu | missed, read | The walk leaves out how a link looks after a press |
| W2 | The Canon's table is cut at 700 points | missed, read | No window between 430 and 768 |
| W3 | Two names on Home are smaller than the other ten | missed, read | Letters count as too small below 7 points alone |
| W4 | At 1440 the open menu starts 140 points left of the logo | missed, read | No window at 1440, and the test asks whether the menu fits in the window. Its place under the logo is not looked at |
| W5 | "Click any book for its full story" | missed, run | No list of words. The app has one |
| W6 | Two spellings of English | missed, run | The same |
| W7 | "Can Artificial Minds Feel?" leaves Sources out of its Contents | missed, run | No test holds Contents against the page's headings |
| W8 | The arrow on "Find on Amazon" is a blue emoji on Apple's devices | missed, run | Linux draws it plain. A search of the files would find it |
| W9 | Sixteen small pictures stop VoiceOver and say nothing | missed, run | An empty `alt` passes, and that is right by the web's rules |
| W10 | Experiment 3 reads its hidden answers to VoiceOver | missed, read | No test looks for words that are clear to the eye and open to the ear |
| W11 | Experiment 5 speaks of arrow keys on a phone | missed, run | No list of words |
| W12 | Two sentences of the privacy policy are not true yet | missed, run | A person has to read them |

The 13 rows in `Tests/site/known-faults.json` show the other side. In Safari the cards under "Continue reading" lie over each other after an iPad is turned, and on a phone the list of the minds does not close at a tap elsewhere. I had walked past both.

One small test would catch four of the twelve: a list of words and signs, like the app's `visible-words`, with "click", "arrow keys", the bare arrow and the second spelling on it.

## What I could not check, and where things are

- **Old code on today's app.** For most screen faults I put the old lines back behind a launch switch, and did not build the old commit. The new tests do not fit the old app.
- **Fault 24** could not be put back: the new share panel takes the finger itself.
- **Fonts.** The page checks run on Linux with stand-in fonts. A fault of a few points can look different there.
- **The second readers' own reports** are not in the repository. I took their faults from the commit messages.
- **Not counted,** because nobody has cured them: the nearly empty cat and mouse box on the iPad Pro and the open Duo, and the small rest of fault 16.

Branches: `duet/tests-1` (the old faults and my two workflows), `duet/scratch-fixer` (part 4). Neither goes anywhere. On the Mac: 51892356032, 51894956544, 51897568189, 51898385883, 51900330485. On Linux: 51892415354, 51894009890, 51894370280. After each run on the Mac its log was searched for paths, and none was found. The run 51894598910 I cancelled while it waited, to give its place to part 4.
