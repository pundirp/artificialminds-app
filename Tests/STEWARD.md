# The testing steward

The steward keeps the tests few, thorough and in order. It is a role: any agent can take it for a session, and the
coordinator says who has it. One at a time. If nobody named one, go by "With no steward at hand". To start, read this page,
the outline (`python3 tools/test.py tree`) and the newest lines of `Tests/tree/DECISIONS.md`, first of all those that say WAITING.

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
A change of the website's walk (`Tests/site/crawl/`) goes into main after all planted faults ran on its branch: `gh workflow run site.yml --ref <branch> -f plants=yes`.

## An example

**The arrows of the picture viewer became larger.** `where "the arrows of the picture viewer are larger"` puts `gallery-note-whole` first.
Its sentence speaks of the note, but its test also reads the arrows: a finger's size, at the foot of the screen, clear of the count.
All of that is still right, and how large the arrow is drawn is for the eye. So the answer is COVERED. No new test and no line: play that behaviour in the full run and go on.

**Share gets a row that prints the essay.** `where "print an essay from Share"` finds the panel and its choices, and no sentence about
paper. The answer is NEW.

1. In `Tests/tree/app/share.json`, one behaviour: an id, what the reader meets in one sentence, and its test with level full, kind screen
   and its places. `Tests/README.md` shows the form under "The tree".
2. In `UITests/Behaviours/ShareTests.swift`, the test. Add the row's name to `choices` there too, or the older tests do not look at it.
3. In `Tests/tree/DECISIONS.md`, on top: `<date> | <who asked> | <id> | NEW | the steward: <why no test had it>`. With no steward: WAITING.
4. `python3 tools/test.py quick --only pipeline-rules` names what is missing.
5. On a scratch branch, take the row's action out and run `gh workflow run full.yml --ref <scratch> -f only="<id>"`. A second agent sees
   the test fail there, for that reason, and pass on your branch.

## The gate

`Tests/tree/GATE.txt` holds at most 20 behaviours. One comes in when another goes out, and both get a line with the word
"gate" in DECISIONS.md. The question is: would the owner want this fault to stop every merge? If not, the full run.
The steward may lower a time budget. A higher one is the owner's: its line says "budget" and "owner approved".

## With no steward at hand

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
