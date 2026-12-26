# The testing steward

The steward keeps the tests few, thorough and in order. It is a role: any agent can take it for a session, and the
coordinator says who has it. One at a time. To start, read this page, the outline (`python3 tools/test.py tree`) and the
newest lines of `Tests/tree/DECISIONS.md`, first of all those that say WAITING.

## If you want a test

Look first: `python3 tools/test.py where "what the reader meets, in a few words"`. Read the nearest test's code, since its
name is not enough. Most often a test is there and needs one more check or state. Then bring the steward four lines:

1. What the reader meets, in one sentence.
2. The state: device, text size, turned or upright, offline, what came before.
3. The nearest test, and why it did not fail.
4. The lowest level that can see the fault: a unit test, then a check or page check on Linux, then a screen test.

## The three answers

| Answer | When | What is done |
|---|---|---|
| COVERED | A test for this behaviour runs in this state | No new test. If a fault got past it, its check is made stronger |
| EXTEND | The behaviour is in the tree; this state or place is not | The state or place joins the test that is there |
| NEW | No behaviour in the tree says this | One line in the tree and one test, at the lowest level that can see the fault |

The steward writes one line in DECISIONS.md. The one who asked writes the test and plants the fault. A second agent sees it
fail with the fault in the app. When in doubt whether two behaviours are one, keep the older sentence and add a state.

## The gate

`Tests/tree/GATE.txt` holds at most 20 behaviours. One comes in when another goes out, and both get a line with the word
"gate" in DECISIONS.md. The question is: would the owner want this fault to stop every merge? If not, the full run.
The steward may lower a time budget. A higher one is the owner's: its line says "budget" and "owner approved".

## At night, with no steward awake

A fixer does these alone, and the steward looks afterwards:
- make a check stronger, or add a state or place to a test of the full run
- add a unit test for logic that has a behaviour, or a line to a check that is there
- add one new screen test to the full run, with a line in DECISIONS.md that says WAITING

The word `waiting` in the tree is something else: it marks a full-run test that is right and red until the app is mended. A test
that is itself wrong is mended, and never marked. A mark names its place and the words of its failure, so that it excuses nothing else.

These wait for the steward: the gate's list, a state added to a gate test, a second new test in one branch, and joining or
removing a behaviour. A fix itself never waits.

## Once a week

1. Rule on each WAITING line: change the word to COVERED, EXTEND or NEW, and do what it says.
2. Look for two behaviours whose tests walk the same way, and join them.
3. Take a test out when another test catches its fault, and name that test. A quiet test alone is no reason.
4. Look at the times: the gate, and any screen test over a minute.

## What the machine holds, and what it cannot

`tools/ready.py` runs from main and refuses a test with no behaviour, a second test at one level, a gate test that is not in
GATE.txt, and a change of the gate, a behaviour that came or went, a mark on a red test or a higher limit that DECISIONS.md does not explain. It cannot see
who wrote a line, since all agents share one account, nor whether two sentences mean the same. The second reader looks for that.
