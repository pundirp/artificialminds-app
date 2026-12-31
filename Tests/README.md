# The tests of the app

`AGENTS.md` at the top of the repository has the steps. This page explains them.

What is tested stands in one tree, `Tests/tree/`: areas, their behaviours in plain sentences, and under each behaviour at most
one test for each level. The tools take everything they do from it. One role, the testing steward, lets tests in (`STEWARD.md`).

    python3 tools/test.py where "a result opens at its line"    the nearest behaviours, their tests, and unit tests: look here first
    python3 tools/test.py tree                                  the whole tree, with a count for each level
    python3 tools/test.py quick --allow-missing-toolchain       the quick check on a machine without Swift
    python3 tools/test.py quick --only bundle-words             one check, while you work on it
    gh workflow run gate.yml --ref <branch> -f ref=<branch>     the gate on your own branch, once it is pushed

A green quick check is not the end: its last lines name what the gate and the full run alone look at.

## What a change needs

| You added or changed | What the tests need |
|---|---|
| A size, a colour or a place in the app | `where`, then the full run for the behaviours that touch the change. No test judges how it looks: look at a picture. Change a number in a test only when the design changed it |
| Something new that a reader can do | One behaviour in the tree and one test, by way of `STEWARD.md` |
| Logic without a screen | A unit test in `AMCore/Tests/AMCoreTests/`. The runner finds it, and it needs no line in the tree |
| A fault that you mend | The nearest test made to fail first |
| An article in the app's bundle | Refresh the bundle in the order that `NOTES.md` gives under "The pages of 22 December 2026". Its page is tested without a new line. The quick check names what counts the articles, and `UITests/Behaviours/MenuTests.swift` counts them too |
| A new check without a simulator | Its line in `checks.json` and a fault in `Tests/plants/plants.py` |
| An essay or an interactive on the website | Nothing: the website's test finds it. `Tests/site/README.md` names the exception |

## The levels

| Level | When it runs | What it holds |
|---|---|---|
| quick | every push, on GitHub's Linux | unit tests, the article layout in WebKit, the bundle, the words, the rules |
| gate | a push to `ready/...`, on the owner's Mac. main tests its commit only when that gate is missing | the 20 behaviours of `GATE.txt` on an iPhone SE and an iPad, and the build that Apple would get |
| full | by hand, before a build that the owner looks at, on the Mac | every screen test at every place of the tree, the gate's among them |
| site | before each publish of the website, and after it on GitHub's Linux | `Tests/tree/site/`; how: `Tests/site/README.md` |

A level fails when a test fails, when one that was to run did not, and when one skips without leave. A screen test that fails is
tried once more, and a pass on the second try is called flaky. More than 2 flaky results, or one test flaky at two places, fail
the gate. A level over its time says so first and in bold, and stops nothing: the fixed list keeps the gate small.

Two checks are rules for merges: `pipeline-rules` and `isolated-build`. They fail on `ready/...` and on main. On other branches
the summary notes what they say. To see it at any time: `python3 tools/test.py quick --only pipeline-rules`.

## The tree

An area file, `Tests/tree/app/<area>.json`:

    { "product": "app", "area": "Search", "order": 8, "behaviours": [
      { "id": "search-result-opens-at-its-line", "says": "A search result opens the essay at the line that holds the words.",
        "tests": [ { "level": "gate", "kind": "screen", "test": "UITests/Behaviours/SearchTests/testAResultOpensAtItsLine",
                     "places": ["iPhone SE", "iPad Pro 13-inch"] },
                   { "level": "quick", "kind": "unit", "test": "AMCoreTests/SearchRankingTests" } ] } ] }

- `level` is quick, gate, full or site; `kind` is unit, check, page, screen or walk.
- `places` are the devices and states a screen test truly needs: "iPhone SE", "iPad Pro 13-inch", "iPhone Duo folded" or "iPad mini",
  each also with ", turned" or ", largest text". `"pictures": false` keeps no picture of a failure (a share sheet, a message form).
- A behaviour without a test has `"tests": []` and `"why_none"`, so that a gap can be seen.
- `"waiting": {"why": "...", "at": ["iPhone SE"], "says": "..."}` marks a test of the full run that is right and red, because the app
  waits for a mend: at these places alone, and only when its message has the words of `says`. Any other failure counts. The summary
  names it apart, and the run can still be green. When it turns green the summary asks you to take the mark out. A new mark needs
  its line in DECISIONS.md, with the word "mark", and the second reader sees it first, with its test and its reason.

`checks.json` says how each check without a simulator is run. `run` is the command. `must_print`, `at_least` times, is the proof
that it did its work. `limit_seconds` stops one that hangs. `at_merge` marks a rule for merges. A unit test needs no line of its
own: the runner reads the Swift files, and fails when a test is written there and did not run. A check that cannot do its work
prints `SKIPPED:` and the reason, and the level fails.

## How a test is written

`STEWARD.md` says how it gets in, with an example.

A screen test stands in `UITests/Behaviours/`, is built on `FingerCase` and acts through `UITests/Finger/` alone: `launch` starts the
app cut off from the network, `bring` scrolls until a finger can reach a thing, `tap`, `drag`, `flick` and `typeWords` act, and
`appears`, `goes` and `until` wait. Find things by `accessibilityIdentifier`. When the app has none, add one: a reader never sees it.

A test counts once it has failed on a planted fault. `Tests/plants/plants.py` keeps one for each test of the gate and each
quick check: a bug that somebody really made, or could. A test outside the gate shows its fault once, when it comes in.

    python3 tools/test.py plant browser-words                             one fault, in a scratch copy
    gh workflow run quick.yml --ref <branch> -f plants=true               all that Linux can show
    gh workflow run gate.yml --ref <branch> -f ref=<branch> -f plants=all on the owner's Mac. Run it when UITests/Finger/ changes

## The full run

    python3 tools/test.py full                                      how to start it, and how the last one ended
    gh workflow run full.yml --ref <branch>                         everything
    gh workflow run full.yml --ref <branch> -f only="gallery-grip search-map-rows-open@se"     some behaviours, or one at one place
    python3 tools/test.py full --plan                               its jobs, without running them

One run may wait at a time, and a newer one takes its place: look first with `gh run list --workflow full.yml --limit 3`.
It stops no merge: it reports. It takes about an hour by the clock. `Tests/full/plan.py` cuts it into jobs of up to three simulators,
from the times in `seconds.json`. Two jobs run side by side, and the third runner stays free. When a merge gate starts,
`room.yml` ends one of the two; "Re-run failed jobs", or `gh run rerun <run> --failed`, makes it good.
A new test needs nothing here: it has its places in the tree, and counts as 70 seconds until it is measured. After a full run
`gh run download <run> -n summary -D <folder>` and `python3 tools/test.py full --keep-seconds <folder>` keep the new times.
`Tests/full/servers.py` serves the made-up sites that a few tests need, on the Mac itself.
When a test stands still for 25 seconds, `Tests/gate/stalls.py` keeps its last steps, the main threads of the app and of the test tool,
and two pictures: the folder `stalls-...` in the job's files. An app frozen in its own code shows there. The tool alone can also wait
for an animation that it never sees end, now and then as the keyboard comes or goes: after 15 seconds and a line in the summary the test
goes on, if nothing moves on the screen but a text field's cursor. From then on it waits by the picture, and
an endless motion over or in a web page goes by unseen until the test's end (`UITests/Finger/ToolWaits.swift`).
Known to be unsteady, each with its run. A new one is named here.
- `search-says-the-count` on an iPad, 53000864087: "Application is not running" in the middle of the test, with no report of a crash. A fault of the app is not ruled out.
- `gallery-pinch-enlarges` on an iPad, 53000864087: the picture stayed large after the closing pinch. The cause is not known.
- `appendix-folds` on an iPhone SE, 53012981513: the tap went to the row under the right one, in 21 of 60 tries (53026680103). iOS gives the row 22.9 points too low.
- `read-to-the-end` on an iPhone SE at the largest text, 53012981513: 6 points were left after its 24 flicks. The test's own limit.
- `continue-reading-follows` on an iPad, 53012981513: the tool waited 60 seconds for accessibility at a start, with the app drawn and idle.
`home-logo-from-everywhere-else` was one until 31 December 2026. It was a fault of the app: NOTES.md, "Home goes to its top by the clock".
When the app crashes on a simulator of the job, the summary has the kind of the crash, its codes and the functions of the thread that crashed (`Tests/gate/crashes.py`).

## Into main

A commit goes to main only when a push made "Quick check" and "Merge gate" green on that very commit. Do not count on GitHub to refuse
another: `ready.py` is what holds this rule. From a checkout of main
(`git fetch origin && git worktree add <folder> origin/main` makes one):

1. `python3 tools/ready.py prepare <branch>` makes one commit, main plus the branch, and prints a push line to `ready/<name>`.
2. Push it. Both checks start. The gate takes about 14 minutes, and the wait for the Mac.
3. `python3 tools/ready.py check <branch>` says READY and prints the line that moves main to that commit, or says why not.
   When main has moved in the meantime, start again. Put several finished branches into one, to save gates.

ready.py refuses a tree that breaks its rules and a change that DECISIONS.md does not explain. It lists every changed file of the
tests, with the tests and places that went and the limits that grew first. It does not judge the list. A second agent who did not
write the branch reads the diff of those files, and `prepare <branch> --read-by <agent>` puts the name into the commit. The reader asks:
did a check move behind a condition, did a number grow, does a new test measure what its name says, did a known fault come in?

## Before a build goes to Apple

- `python3 tools/test.py full --last <commit>` says YES: this very code had a green whole full run, and somebody has read it. On NO
  nothing is built for Apple. The upload workflows do not ask this by themselves yet.
- `python3 tools/test.py release --site <folder>`, with a copy of the published website: what in the bundle is older than the site.
  An older copy is news and no fault. Decide whether to refresh the bundle first.

## The other parts

- `Tests/pages/`: every bundled page in WebKit with the app's own layer, at six widths and each text size. `known-faults.json` holds what waits for its cure:
  the check fails when such a fault grows, spreads or is gone. A row `UNSTEADY` names a page that comes to rest by chance.
- `Tests/link/`, `Tests/words/`: the bundle is complete, and no word makes no sense on a phone. The words are the owner's: when one
  shows up, add a row under `known` in `words.json` and tell him. Change no sentence.
- `Tests/gate/`: what the Mac job (`mac.yml`, one for the gate and for the full run) needs. Everything it prints goes through `scrub.py`, since the logs are public.
- `Tests/pipeline/`: the rules (`check_rules.py` lists them) and the tools' own tests, which quick.yml runs without the runner.

## The owner's Mac

It runs the gate and the full run. `pipeline-rules` refuses a workflow that breaks most of these rules. For any job on it:
- Start it by a push to your own branch or by hand, never by pull_request. Keep it under 30 minutes.
- Use no actions/checkout, no sudo and no brew. Send all that a step prints through `Tests/gate/scrub.py`.
- Make your own simulators, named am-ci-<run id>-<device>, and delete those alone. Touch no other simulator.
- After the run: `python3 Tests/pipeline/scan_log.py --run <id>`. If it finds a path, delete the logs as it says.

## Bad days

- **The Mac is asleep or off.** The gate waits, and GitHub gives up after 24 hours. Nothing merges. In an emergency the owner
  alone can let a commit in without the gate. The merge commit then says `Gate: not run, <reason>`. A new Mac needs Xcode with both
  simulators, 15 GB free, and runners named `am-mac`, `am-mac-2` and `am-mac-3` with the label `pundir-mac`.
- **GitHub refuses a push to main.** If the owner has switched on the ruleset for main, the commit lacks a green "Quick check" or
  "Merge gate", or main has moved: take the branch through "Into main" again. In an emergency the owner sets the ruleset to Disabled, and to Active again after it.
- **A check is red on main.** The next merge is the repair, or takes back what broke it. Do not rerun it until it is green.
- **An install failed.** The summary says so at the top. It is no fault of the app or the tests, and the run may start again.
- **A path of the Mac is in a public log.** The job "No path of the Mac in public" names the run and prints the command that
  deletes the log.
- **The Mac serves three jobs at once.** A new push to a branch ends the gate of its older commit. `room.yml` ends the spare
  half of a full run when a gate starts.

## Not covered

Each `why_none` in the tree names a gap. No test sees a phone with a Dynamic Island, an iPad window (but for the arrow in a small one), an older iOS, an update over
an older version, or a page that arrives from the live site. Those need a person.
