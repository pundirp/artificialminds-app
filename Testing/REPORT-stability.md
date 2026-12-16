# Step 6 tester stability: Part F (crashes, hangs, memory, the monkey)

Status: in progress

Tester: stability. Branch: step6/test-stability. Devices: iPhone 17, iPad mini, iPad Pro 13-inch (M5).

## Runs

| Run | Commit tested (main) | Branch commit | Run id | What |
|---|---|---|---|---|
| 1 | a7b615f | dc560ae | 49748167888 | Smoke on iPhone 17 (iOS 27.2): build, launch, 3 pictures pushed and opened, host channel (memory, crash reports, faults) proven |
| 2 | a7b615f | 200fe0d | 49754188395 | iPad Pro 13-inch (M5): idle-crash hunt, 44 launches done with 30 s idle each before the job's time ran out |

## How the evidence is read

Pictures: pushed by each job to the orphan branch `step6/shots-stability`, folder `run-<n>-<run id>/<device>/`, fetched with git
and opened one by one. Text evidence: the job logs, grepped for the prefixes `S6S t=` (test steps), `S6SDIAG` (memory,
crash reports, faults from the simulator's log), `S6SRUN` (passes) and `S6SXC` (xcodebuild's pass and fail lines).

## Rows

| Row | Device | Text size | Steps | Expected | What happened | How often | Verdict | Whose | Evidence |
|---|---|---|---|---|---|---|---|---|---|

## Not tested, and why
