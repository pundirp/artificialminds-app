# The tests of the app, and the register

`Tests/REGISTER.json` is the list of everything the tests cover. It has one row for each behaviour or check.
`tools/test.py` reads the list, runs the rows of a level and prints one summary.

    python3 tools/test.py quick                              the whole quick check
    python3 tools/test.py quick --allow-missing-toolchain    the same on a machine without Swift
    python3 tools/test.py quick --only bundle-words          one row, while you work on it
    python3 tools/test.py quick --list                       what the level holds

On a machine without Swift the unit tests are shown as "skipped: no Swift toolchain" and the run fails. The flag above
lets the rest pass, and the summary says that a part is missing. No workflow may use that flag.

What each run prints is also in `artifacts/test-results/`: the summary, and the full output of each row in `logs/`.

## The levels

- `quick` runs on every push, on Linux alone. Each of its jobs has at most 5 minutes for its tests. The time in which
  GitHub's package servers bring what a test needs does not count, and has a limit of its own. The rule checker knows the
  install steps word for word, and nothing else may stand before the clock.
- `gate` runs when a branch is ready to merge: the screen tests on the owner's Mac, and the article layout at every text
  size on Linux beside them. Each job has at most 26 minutes. The wait for the Mac does not count.
- `full` runs after a build that the owner will look at. The gate's screen tests belong to it too. It has no workflow yet.
  Its row `link-drift` compares the bundle with the website and needs a copy of the site in `artifacts/site`.

A level fails when a row fails, when a row that was to run did not, or when a job takes longer than its budget.
In the quick check nothing is tried a second time. A screen test that fails is tried once more, and a pass on the second
try is printed as `flaky`, never as a plain pass. The gate fails when more than 2 results are flaky, and when one test is
flaky on both devices. Each gate of main keeps its summary for 90 days, and every later gate reads the last two. A test
that was flaky in both fails the gate until it is cured and has a row in `Tests/pipeline/flaky-cleared.json`, or until it
is pulled from the gate. Both changes can be seen.

`Tests/pipeline/required-quick.json` lists the rows that the quick check must hold, and the least each must show.
`required-gate.json` does the same for the gate, where a screen test shows on so many devices. When a row leaves its
level, or asks for less, the quick check fails until that list changes too. A new row goes in the list as well. A
reviewer who sees the list change asks why.

After "Re-run failed jobs" the summary counts the time of that attempt alone, and says which results are older. When
the first attempt was over its budget, run all jobs again.

## How to add a row

Every row has the five fields that describe the behaviour:

- `id`: small letters, digits and hyphens. It never changes.
- `name`: what is true for the reader when the test passes, in plain words.
- `area`: the part of the app, for example "Search" or "Privacy". Use an area that is there if one fits.
- `levels`: one or more of `quick`, `gate`, `full`.
- `devices`: the simulators it needs. Leave the list empty for a check without a screen.

The rest tells the runner what to do:

- `kind`: `unit` for the Swift tests, `check` for a check tool, `pages` for article layout in a browser, `screen` for a
  test on a simulator. In the workflows each kind has a job of its own.
- `run`: the command, as a list of words. It runs from the top of the repository, or from `cwd`.
- `tests`: the files that hold the test. A screen test in `UITests/Behaviours/` is named `Class/testName`.
- `must_print`: a pattern that the output holds when the check did its work, with `at_least` for how many times. It
  stops a check that ends well and checked nothing.
- `classes` and `classes_not`: for unit rows, a pattern of the class names the row holds or leaves out.
- `limit_seconds`: when to stop a check that hangs. The default is 120.

A check passes with exit status 0. When it cannot do its work it prints a line that starts with `SKIPPED:` and the
reason, and the level fails.

A file under `Tests/` that is no test itself, such as a shared library, goes in `helpers` with a reason.

Before a new check counts, spoil what it checks in a copy of the repository and see it fail with a clear message.

## The screen tests and the merge gate

A screen test lives in `UITests/Behaviours/<Area>Tests.swift`. One test holds one behaviour and is named for it. It acts
as a reader does and then measures what the screen shows: places, words, or a picture where neither can tell. Its row has
kind `screen`, one test as `Class/testName`, its devices, and no `run`: the Mac job runs it.

Every screen test is built on `FingerCase` in `UITests/Finger/` and acts through that library alone:

- `launch()` starts the app offline and refuses any other start, so no test can call the live site.
- `tap`, `drag`, `flick`, `swipe`, `typeWords` and `turn` act as a finger does. A tap waits until the thing stands still.
- `bring` scrolls until a thing stands in sight, 12 points clear of the edges. What lies under the keyboard, or in the 20 points
  at the screen's foot where the home indicator is, is never in sight. At a list's end it takes less than 12 points: all of the
  thing must stand in the list, nothing that the tool knows may lie over any part of it (a button, link, switch, field, key,
  picture, words, a bar, a surface at the side), and a finger must reach it. Then the list is moved to two places and back, and the
  pictures show whether something without a name lies over it, such as a bar's plain ground or a half clear shade. A picture that
  moves by itself is no cover: two pictures at rest and one at the end tell it (`CoverCheck.swift`, which has unit tests on Linux).
  No test counts swipes. It cannot see: a half clear shade over a thing that moves by itself; such a surface over a thing that already stands 12 points clear, where the middle of the thing
  is free; a surface of the same shade as the thing under it, or over the list's last 12 points at the right alone; one over a list that does not scroll at all; and an unseen layer
  that the tool does not know and that takes the touch, where the test fails at its next step, when the tap has led nowhere.
- `appears`, `goes` and `until` look at once and then several times a second. Do not use the tool's own `waitForExistence`: it
  looks for the first time after a full second.
- `stays` is for a test's last word on what the screen shows: it is there, and it is still there a second later. One look alone
  takes a thing that shows for a moment and goes.
- `readable`, `pageItems`, `look` and `layoutFaults` read the screen.
- `openEssay`, `openMenu`, `openSettings`, `goToChapter` and others are the ways through the app.

Find things by `accessibilityIdentifier`. When the app has none for a thing, add one: a reader never sees it.

A page must be there within 5 seconds of the tap (`patience` in Places.swift). Every opening writes its time in the log.

`.github/workflows/gate.yml` runs the gate: on every push to main, `ready/**` and `fable/testing-**`, and by hand for any
branch that holds gate.yml:

    gh workflow run gate.yml --ref <branch> -f ref=<branch>

On a branch `ready/...` it tests the commit as it is, and stops when that commit does not hold the newest main. Into any
other branch it joins the newest main first, in the job's own copy, and tests that. Nothing of it is pushed. A conflict
ends the run and names the files. On the Mac it also makes the build that Apple would get, and looks for a test
switch and for the icon. Its last job prints one summary, and the first lines name what stopped the run, if something did.
The artifact `gate-screens` holds the measured lines, how busy the Mac was (`load.txt`), where the time of each test went
(`se-times.txt`, and every step in `se-steps.txt`) and a picture of each failure, but none of a share sheet or of the
page with the message form. `Tests/gate/` holds what the jobs need.

## The planted faults

A test counts once it has failed on a fault. The faults are in `Tests/plants/plants.py`, one or more for each row of the
quick check and the gate, and the quick check fails for a row that has none.

    python3 tools/test.py plant --list
    python3 tools/test.py plant <name>       in a scratch copy, for a check that runs on Linux
    python3 tools/test.py plant checks       all that Linux can show, about 12 minutes (Swift: the unit tests too)
    gh workflow run gate.yml --ref <branch> -f ref=<branch> -f plants=<name>       for a screen test, on the owner's Mac

The scratch copy holds what git knows: `git add` a new test file first.

A plant with `passes=True` is a change that is no fault, such as a playing picture. Its test must stay green, else the check raises a
false alarm. It does not count as the fault that a row must have.

Several names stand with commas between them. All screen faults together take longer than one job may, so run them by
halves. The id of a row stands for all its faults. Keep the list under 300 letters: GitHub starts no run with a longer one, and
says "workflow file issue". Plant a bug that somebody could really make: the right thing, slightly wrong. When the quick check says that a
planted fault no longer fits, the code has moved. Move the fault to where the behaviour lives now.

## Before a merge

main takes a commit only when a push has made its two checks, "Quick check" and "Merge gate", green on that very commit.
A run started by hand does not count, and neither does a merge commit made afterwards. So the merge is made first, tested,
and then becomes main. From a checkout of main:

1. `python3 tools/ready.py prepare <branch>` makes one commit, main plus the branch, and prints a push line.
2. Push it. It goes to `ready/<name>`, and both checks start. The gate takes about 14 minutes and the wait for the Mac.
   A branch `ready/<name>` is a scratch pointer: `prepare` may put a newer commit in its place, and its push line then forces
   that one branch alone, if it still holds what `prepare` saw. Nothing else is ever forced. When the commit on `ready/<name>`
   is in main already, `prepare` leaves it there and asks for another name.
3. `python3 tools/ready.py check <branch>` says READY or why not. At READY it prints the line that moves main to that
   commit. When main has moved in the meantime, go back to step 1. Put several finished branches into one, to save gates.

Both steps list what the branch made looser than main (`Tests/pipeline/looser.py`):

- tests, checks, rows, devices and planted faults that went, numbers that grew, new known faults
- in a test that was there before: new skips and early returns, a check that now stands in another block (`CHECK(S) MAY NOT
  RUN NOW`, with the condition, loop or closure around it), and each other line that changed, a page script in the test
  too. One kind of line is left out: a new check that is one whole line and nothing else, since it only makes the test stricter
- in any Swift test file, also a new one: a new function, value or type with a name that the tests use already, and every new
  extension of a class that was there or is Apple's
- every change to the judge itself: the tools, the workflows, the finger library, the planted faults, the dated list of what is
  accepted for now, what an install brings or runs (`package.json`, `package-lock.json`, `.npmrc`, `install.py`), `project.yml`,
  `AMCore/Package.swift`, a test plan or scheme of Xcode, and test code that is not in Swift
- in any Swift test file, also a new one: a new line that can change results from outside a test. Such a line watches XCTest,
  puts another body into a call, ends the program, overrides something for a whole class, or reaches a class or a call by a
  name that is put together while the test runs
- every new file in `tools/`, `Tests/`, `Testing/` and `.github/`, and every new script or Python file anywhere, whatever it is called

When the list is not empty, a second agent who did not write the branch reads it. Then `prepare <branch> --read-by <agent>`
writes that name into the commit. Without a name nothing is made.

The list compares text. These it cannot see, so the reader looks for them in the diff:

- whether a changed line is right, and whether the condition around a check is ever true
- whether a new test, or a new test file, measures what its name says
- a new check on one line whose argument does something: `XCTAssertTrue(goBack())` looks like any other check
- a change of the app, of a bundled page or of the files in `AMCore/Tests/AMCoreTests/Fixtures` that alters what a test meets
- a new helper in a new test class, when a later branch lets an old test use it: the line that uses it is listed, not the helper
- what a new version of a package does. The changed `package-lock.json` is listed, the package's own code is not
- what a build setting or a macro does to a test, beyond the line of `project.yml` or `Package.swift` that changed
- a change of the rules in this file or in AGENTS.md

main takes the change with its own two checks, which run once more there, so each commit that is uploaded has a result.

## Who goes first on the owner's Mac

The Mac takes three jobs at once. The concurrency groups in the workflows say who gives way:

- A new push to a branch ends the gate of its older commit. Each commit of main keeps its own gate.
- A full run, when there is one, has two jobs at a time. One of them must be in the group `owners-mac-spare` with
  `cancel-in-progress: false`. When a gate starts, `room.yml` starts one small job in that same group, which ends the spare
  job. The other half of the full run goes on. Start the ended part again later with "Re-run failed jobs".
- An upload to Apple shares no group with a test and waits for none.

## Bad days

- **The Mac is asleep or off for a day.** The gate stays "queued", and GitHub gives up after 24 hours. Nothing merges until
  the Mac wakes. The quick check still covers the logic, the bundle, the words, the rules and every article's layout in
  WebKit, and the text sizes run on Linux too. None of them covers what a finger does. In an emergency the owner alone can
  open Settings, Rulesets on GitHub, set the rule for main to Disabled, and set it back to Active after the push. The
  merge commit then says `Gate: not run, <reason>`, and the gate runs on main as soon as the Mac is back.
- **The Mac is off for two weeks.** The gate cannot run, and no other machine is set up for it. The owner decides about each
  merge as above, few and small. Before a build goes to Apple somebody walks through the app by hand. A new Mac needs
  Xcode with an iPhone SE and an iPad Pro 13-inch simulator, 15 GB of free disk, and runners named `am-mac`, `am-mac-2` and
  `am-mac-3` with the label `pundir-mac`. The names say nothing about their owner, and must stay so, since GitHub prints them.
- **GitHub is down.** Nothing runs and nothing can be merged or uploaded. Wait. `tools/test.py quick` works on any
  computer. A build that is in TestFlight already can go to Apple without GitHub.
- **A check is red on main.** The next merge is the repair, or takes back what broke it (`git revert`, on a branch that goes the same way). Nothing else goes in.
  Do not rerun it until it is green: a pass on the second try is a fault that shows half the time.
- **The testing system itself is to be taken back out of main.** `git revert -m 1 <its merge commit>` also removes quick.yml
  and gate.yml, so that commit gets no checks and a rule on main refuses it. The owner sets the rule to Disabled first.
- **A path of the Mac is in a public log.** The job "No path of the Mac in public" is red and names the run. Delete the
  log with the command it prints, then cure the step that printed it. The same search for any run, also a cancelled one:
  `python3 Tests/pipeline/scan_log.py --run <id>`.

## If you are new here

1. Read `AGENTS.md`, then this file. `python3 tools/test.py quick --list` and `gate --list` show what is covered.
2. What is known and waits: `Tests/pages/known-faults.json`, `Tests/words/words.json`, `Tests/pipeline/known-exceptions.json`
   and `Tests/pipeline/flaky-cleared.json`. The reports are the summaries of the runs: `gh run list --workflow gate.yml`.
3. To extend it: write the test, add its row to `REGISTER.json` and to `required-<level>.json`, plant a fault, see it fail.
4. To repair it: the tools have tests of their own in `Tests/pipeline/test_*.py`. They run first in the quick check.

What nothing here covers yet stands in the next section. Nor does any test see a phone with a Dynamic Island, an iPad window, an older iOS, an update over an older version, or a
page that arrives from the live site. Those need a person, or the full run.

## Accepted for now (23 December 2026)

`ci.yml` is gone, and these things went with it. The full run is to bring them back by 30 December 2026.

- 349 older screen tests in 62 classes (`Tests/pipeline/old-screen-tests.txt`) run in no workflow until the full run exists.
  The gate's screen tests cover the behaviours in the register and no more.
- The unit tests no longer run on an iPhone simulator. They run on Linux, and 12 of them, on pictures and on the store,
  run on the owner's Mac too. One test of a cut-off picture runs on the iPhone SE simulator.
- No push builds with the Xcode of GitHub's own Macs, which makes the uploads, and nothing keeps a picture of every screen.

Before any App Store review the old suite must run once, and somebody reads its result.

`Tests/pipeline/accepted-losses.json` holds the same, and `ready.py` prints it when a workflow or a tool goes. Take a row
out there and a line out here when the loss is made good. The looser list shows a day that moved and a row that went. Once
the day has passed, `ready.py` prints the row as OVERDUE. That stops nothing: somebody has to act on it.

## The unit tests

The tests in `AMCore/Tests/AMCoreTests` are split into two rows, so that two machines share the time. `unit-search`
holds the classes with "Search" in their name and `unit-logic` holds the rest. When you add unit tests, raise
`expect_tests` of their row by as many. The runner also reads the test files, and fails when a test is written there and did not run.
`not_on_linux` names the tests that need Apple's systems. `allowed_skips` names the tests that may skip. Each has a
reason.

## The article layout

`Tests/pages/` opens the bundled pages in WebKit with the app's own layer on them and measures them. Install its parts
once, then run a level or a row as above:

    cd Tests/pages && npm ci --ignore-scripts && npx playwright install webkit
    python3 tools/test.py quick --only layout-widths
    python3 tools/test.py gate --kind pages

On GitHub's Linux machines `Tests/pages/install.py` does this before the clock starts, and brings the system files that WebKit
uses. They come from GitHub's cache. The package servers are asked only when the cache has none that fit: after a change of
`package-lock.json` or of `install.py`, on the first run of a branch or of main after that, or when GitHub has thrown it away,
which it does after a week without use. When the install fails, the run is red and its summary says at the top "install failed,
tests did not run: not a fault in the app or the tests". Every job that needs WebKit uses the same steps: copy them from `quick.yml`.

`Tests/pages/known-faults.json` lists faults that wait for their cure, each with its date, where it was seen and its
size (`by`: points, or lines for a broken word). Every run prints them. The check fails when such a fault grows, when it
shows at another width or text size, when a second one like it comes, and when it is gone and its row is still there.

A row of the kind `UNSTEADY` is for a page that comes to rest at a chance layout under Reduce Motion, so that its faults
come and go from run to run. The check looks for the cause under Reduce Motion, which is the same in every run: a height
that is set and reads as the old one. It prints the row, and measures the layout of that one window with ordinary
motion. When the cause is gone the row fails the check. Take it out, and the window is measured like all others again.

What the page checks do not see: words printed over a picture, and a part that keeps moving when it is no figure, panel,
heading or ending.

## The words

`Tests/words/words.json` lists words that make no sense on a phone ("click", "this browser tab") or that are retired, each
with its reason. The quick check looks for them in the app's strings, its index and the bundled pages. The words are the
owner's: when one shows up, add a row under `known` and tell him. Change no sentence.

## The rules

`Tests/pipeline/check_rules.py` reads the workflows and the tests and fails on what the testing system does not allow.
Its first lines list the rules. The breaks that are known are in `Tests/pipeline/known-exceptions.json`, each with its
exact line, a reason and a date, and every run prints them. A new workflow with a job on a GitHub Mac needs an entry
there.

Python puts the folder of a script in front of its own modules, so a file `tools/json.py` would run inside `tools/test.py` in the
place of Python's json. Three things stand against it. The first import of every tool is one fixed line that takes its own folder
and the current one out of the way (`FIRST_LINE` in `check_rules.py`: copy it into a new tool, and load a neighbour by its path as
`looser.py` does). The runner and quick.yml start Python with `-I`. And the rule `python-names` fails on such a name.

Tests live in `Tests/`, `UITests/Behaviours/` and `AMCore/Tests/`. In `tools/` and `Testing/` the rule checker knows a
test by its name: `check`, `check-...`, `test-...` or `test_...`.

`Tests/pipeline/old-screen-tests.txt` lists the old test classes in `UITests/`. A branch that adds one fails the quick
check: new screen tests go in `UITests/Behaviours/`. A branch that was at work before that folder is in use can add its
class with `python3 Tests/pipeline/check_rules.py --write-old-list`, and the reviewer sees the list change.

## The bundle and the website

The quick check compares the bundled pages with themselves. The website changes on its own days, so comparing the app
with the website is a command of its own. It needs a copy of the published website:

    python3 tools/test.py link-drift --site <folder>

The quick check does not run it. The full run will.
