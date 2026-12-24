# For every agent that works in this repository

The Artificial Minds app for iPhone and iPad. The repository and its run logs are public. More is in Tests/README.md.

Before you push
- `python3 tools/test.py quick --allow-missing-toolchain` runs the quick check here. GitHub runs all of it on every push.
- `gh workflow run gate.yml --ref <branch> -f ref=<branch>` tries the merge gate on your branch.

Into main, from a checkout of main. main takes a commit only when a push made both of its checks green
- `python3 tools/ready.py prepare <branch>`, push the line it prints, wait for both checks on ready/<name>.
- `python3 tools/ready.py check <branch>`. At READY, push the line it prints: main becomes the tested commit.
- Never force a push. One exception: the line that `prepare` prints for its own scratch branch ready/<name>, as it stands.
- The owner's Mac is asleep: nothing merges until it wakes. Only the owner can lift the rule, in an emergency.

Tests
- A change of the design and the change of its test are in the same branch.
- A fix comes with a test that stands on the fault: the same place, the same state, the same finger.
- A test is never bent to pass. If the app does something wrong on the way, the test stays red and you report the app's fault.
- A new test counts once it has failed on a planted fault. Add the fault to Tests/plants/plants.py.
- The author of a fix does not verify its test. A second agent does, and sees it fail with the fault in the app.
- Anything made looser stands in your report: a check or a row that went, a larger number, a new skip or early return, a
  new known fault. ready.py lists what a comparison of text can show, and Tests/README.md says what it cannot. A second
  agent reads the list and the diff and is named in the merge commit.
- A new screen test goes in UITests/Behaviours/, is built on FingerCase and acts through UITests/Finger/ alone.
- No test calls the live site or any other outside host.

The owner's Mac runs the gate. For any job on it:
- Start it by a push to your own branch or by hand, never by pull_request. Keep it under 30 minutes.
- Use no actions/checkout, no sudo and no brew. Send all that a step prints through Tests/gate/scrub.py.
- Make your own simulators, named am-ci-<run id>-<device>, and delete those alone. Touch no other simulator.
- After the run: `python3 Tests/pipeline/scan_log.py --run <id>`. If it finds a path, delete the logs as it says.

Where things are
- Tests/REGISTER.json: every behaviour that is tested. Tests/plants/: the planted faults.
- Tests/pages/known-faults.json, Tests/words/words.json, Tests/pipeline/known-exceptions.json: what is known and waits.

When a check is red
- Read the first lines of the summary: they name the cause. Fix the cause. Do not press rerun to make it green.
- Red on main: the next merge is the repair.
- A planted fault no longer fits: the code moved, so move the fault with it.

Never commit or print a secret, a key, an email address, a person's name, a home folder path or a machine's name.
