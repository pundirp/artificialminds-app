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

- `quick` runs on every push, on Linux alone, in at most 5 minutes.
- `gate` runs when a branch is ready to merge. So far it holds one row, `layout-text-sizes`, which runs on Linux.
- `full` runs after a build that the owner will look at. It has no rows yet.

A level fails when a row fails, when a row that was to run did not, or when the level takes longer than its budget.
Nothing is tried a second time.

`Tests/pipeline/required-quick.json` lists the rows that the quick check must hold, and the least each must show. When a
row leaves the quick check, or asks for less, the check fails until that list changes too. A new quick row goes in the
list as well. A reviewer who sees the list change asks why.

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

- `kind`: `unit` for the Swift tests, `check` for a check tool, `pages` for article layout in a browser, `site` for the website. In the
  workflow each kind has a job of its own.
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

## The unit tests

The tests in `AMCore/Tests/AMCoreTests` are split into two rows, so that two machines share the time. `unit-search`
holds the classes with "Search" in their name and `unit-logic` holds the rest. When you add unit tests, raise
`expect_tests` of their row by as many. The runner also reads the test files, and fails when a test is written there and did not run.
`not_on_linux` names the tests that need Apple's systems. `allowed_skips` names the tests that may skip. Each has a
reason.

## The article layout

`Tests/pages/` opens the bundled pages in WebKit with the app's own layer on them and measures them. Install its parts
once, then run a level or a row as above:

    cd Tests/pages && npm ci && npx playwright install webkit
    python3 tools/test.py quick --only layout-widths
    python3 tools/test.py gate --kind pages

`Tests/pages/known-faults.json` lists faults that wait for their cure, each with its date, where it was seen and its
size (`by`: points, or lines for a broken word). Every run prints them. The check fails when such a fault grows, when it
shows at another width or text size, when a second one like it comes, and when it is gone and its row is still there.

What the page checks do not see: words printed over a picture, and a part that keeps moving when it is no figure, panel,
heading or ending.

## The rules

`Tests/pipeline/check_rules.py` reads the workflows and the tests and fails on what the testing system does not allow.
Its first lines list the rules. The breaks that are known are in `Tests/pipeline/known-exceptions.json`, each with its
exact line, a reason and a date, and every run prints them. A new workflow with a job on a GitHub Mac needs an entry
there.

Tests live in `Tests/`, `UITests/Behaviours/` and `AMCore/Tests/`. In `tools/` and `Testing/` the rule checker knows a
test by its name: `check`, `check-...`, `test-...` or `test_...`.

`Tests/pipeline/old-screen-tests.txt` lists the old test classes in `UITests/`. A branch that adds one fails the quick
check: new screen tests go in `UITests/Behaviours/`. A branch that was at work before that folder is in use can add its
class with `python3 Tests/pipeline/check_rules.py --write-old-list`, and the reviewer sees the list change.

## The website

The website has tests and a command of its own, `python3 tools/test.py site --site <folder>`, and two levels of its own,
`site-quick` and `site-full`. `Tests/site/README.md` tells how to run them and how to add one.

## The bundle and the website

The quick check compares the bundled pages with themselves. The website changes on its own days, so comparing the app
with the website is a command of its own. It needs a copy of the published website:

    python3 tools/test.py link-drift --site <folder>

The quick check does not run it. The full run will.
