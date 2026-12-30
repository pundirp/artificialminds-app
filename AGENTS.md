# Read this first, whatever agent you are

This is the Artificial Minds app for iPhone and iPad. The tests of the website stand here too. The repository and its run logs are public:
never commit or print a secret, a key, an email address, a person's name, a home folder path or a machine's name.

## You changed the app

1. Work on a branch of your own, cut from the newest origin/main. Never force a push, but for the line that
   `tools/ready.py` prints for its own branch ready/<name>.
2. `python3 tools/test.py where "<what the reader meets>"` names the nearest tests. Read their code: a name does not say all that a
   test checks. If one reaches your state and still says what is right, write no test. If not, Tests/STEWARD.md says how a test changes or comes in.
3. `python3 tools/test.py quick --allow-missing-toolchain` runs the quick check here. A fresh clone needs one install first:
   `cd Tests/pages && npm ci --ignore-scripts && npx playwright install webkit`. GitHub runs all of the check on every push.
4. Push your branch, and play the screen tests of step 2 that touch what you changed. Neither the quick check nor the gate plays most of them:
   `gh workflow run full.yml --ref <branch> -f only="<behaviour> <behaviour>"`. Look first with `gh run list --workflow full.yml --limit 3`:
   when a run is pending, wait, because yours would take its place.
5. When a file of the tests changed, or `ready.py prepare` prints a list, a second agent who did not write the branch reads that change. If you are alone, stop here and
   report the branch as ready to be read.
6. Tests/README.md, "Into main".

No commit goes to main but by `tools/ready.py`, with both checks green on that very commit. A pull request is not the way in, and
GitHub may let a wrong push through. When the owner's Mac is asleep, nothing merges.

## You changed the website

Its pages are in the repository pundirp/artificialminds. A push to main there is live within minutes, and the owner's next publish
undoes it. So work on a branch there, test it as Tests/site/README.md says under "Before a publish", push the branch, and give the
owner its name and the test's answer.

## Rules for tests

- A fix is proven by a test that fails with the fault and passes without it: the same place, the same state, the same finger.
- First make the test that is there stronger, or add the state to it. A new test is the last choice.
- A change of the design changes the tests of the behaviours it touches, in the same branch.
- A test is never bent to pass. If the app does something wrong on the way, the test stays red and you report the app's fault.
- Anything made looser stands in your report: a check that went, a larger number, a new skip or early return, a new known
  fault.
- No test calls the live site or any other outside host.

## A check is red

- `python3 tools/test.py full` shows the last full run: see its branch and which tests it played before you trust it.
  The first lines of a summary name the cause. Mend the cause, and do not press rerun to make it green.
- A check stopped at its time limit on your machine: run it alone with `quick --only <check>`, and never raise the limit.
- A planted fault no longer fits: the code moved, so move the fault with it (`Tests/plants/plants.py`).
- Red on main: the next merge is the repair. For the rest see "Bad days" in Tests/README.md.

## Where to look

| For | Read |
|---|---|
| What each level of tests is, and what a new feature needs | Tests/README.md |
| A new test, or a change of the gate | Tests/STEWARD.md |
| What is tested, in plain sentences | `python3 tools/test.py tree` |
| The website's tests | Tests/site/README.md |
| The Still Point widget, or a picture that came into the gallery, changed or left it | Widget/README.md |
| A job on the owner's Mac | Tests/README.md, "The owner's Mac" |
