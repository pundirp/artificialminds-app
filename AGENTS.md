# For every agent that works in this repository

The Artificial Minds app for iPhone and iPad. The repository and its run logs are public. More is in Tests/README.md.

Before you push
- `python3 tools/test.py quick --allow-missing-toolchain` runs the quick check here. GitHub runs all of it on every push.
- The rules for merges are only noted on your branch: `python3 tools/test.py quick --only pipeline-rules` shows them.
- `gh workflow run gate.yml --ref <branch> -f ref=<branch>` tries the merge gate on your branch.

Into main, from a checkout of main. Merge only a commit on which a push made both checks green
- `python3 tools/ready.py prepare <branch>`, push the line it prints, wait for both checks on ready/<name>.
- `python3 tools/ready.py check <branch>`. At READY, push the line it prints: main becomes the tested commit.
- Never force a push. One exception: the line that `prepare` prints for its own scratch branch ready/<name>, as it stands.
- The owner's Mac is asleep: nothing merges until it wakes. Only the owner can lift the rule, in an emergency.

Tests
- Before you write a test: `python3 tools/test.py where "<what the reader meets>"`, and read the nearest test.
- A fix is proven by a test that fails with the fault and passes without it: the same place, the same state, the same finger.
  First choice: make the test that is there stronger, or add the state to it. A new test is the last choice, at the lowest
  level that can see the fault: unit, then a check or page check, then the screen in the full run.
- A new test, a new behaviour and the gate's list go through the testing steward (Tests/STEWARD.md). At night you may add one
  new test to the full run alone, with a line in Tests/tree/DECISIONS.md that says WAITING. Only the owner raises a budget.
- A change of the design changes the tests of the behaviours it touches, in the same branch.
- A test is never bent to pass. If the app does something wrong on the way, the test stays red and you report the app's fault.
- A test counts once it has failed on a planted fault. The author does not verify it: a second agent sees it fail.
- Anything made looser stands in your report: a check that went, a larger number, a new skip or early return, a new known
  fault. ready.py lists every changed file of the tests. A second agent reads the diff and is named in the merge commit.
- A screen test stands in UITests/Behaviours/, is built on FingerCase and acts through UITests/Finger/ alone.
- No test calls the live site or any other outside host.

The owner's Mac runs the gate. For any job on it:
- Start it by a push to your own branch or by hand, never by pull_request. Keep it under 30 minutes.
- Use no actions/checkout, no sudo and no brew. Send all that a step prints through Tests/gate/scrub.py.
- Make your own simulators, named am-ci-<run id>-<device>, and delete those alone. Touch no other simulator.
- After the run: `python3 Tests/pipeline/scan_log.py --run <id>`. If it finds a path, delete the logs as it says.

Where things are
- Tests/tree/: every behaviour that is tested, and its tests. Tests/STEWARD.md: how one gets in. Tests/plants/: the planted faults.
- Tests/pages/known-faults.json, Tests/words/words.json: what is known and waits.

When a check is red
- Read the first lines of the summary: they name the cause. Fix the cause. Do not press rerun to make it green.
- Red on main: the next merge is the repair.
- A planted fault no longer fits: the code moved, so move the fault with it.

Never commit or print a secret, a key, an email address, a person's name, a home folder path or a machine's name.
