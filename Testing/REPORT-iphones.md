# Step 6 report, tester iphones (parts B, C and D on the iPhone family)

Status: in progress

- Devices: iPhone SE (3rd generation), iPhone 17, iPhone 17 Pro Max simulators on GitHub `xcode-27` runners, Debug build, unsigned.
- Branch: `step6/test-iphones`, cut from `main` at a7b615f.
- Evidence: pictures on the orphan branch `step6/shots-iphones`, folder `run-<n>-<run id>/<job>-<device>/`, opened one by one; timings and states from the job logs (lines `S6I`, frame reader lines `S6V`).

## Runs

| Run | Run id | main commit tested | What it held |
|---|---|---|---|
| 1 | 49722328127 | a7b615f | smoke: build, three iPhones, three pictures each, a screen video read frame by frame. All three passed; Home shown at launch on each (picture `run-1-49722328127/smoke-se/0003__testSmoke__launch-plus-8s.jpg`); the frame reader found the launch in each video. |
| 2 | 49730500160 | a7b615f | part B on the iPhone 17 as the owner sees it (walk, F22, F1, F18) and F21, F20; part B on the SE (F22, F2, F3, F4, F5, F14, F15, F1 traced, AX5 large text). Many passes ran past their time (element queries cost 4 to 20 s each with the Home animations running); F18 and F21 stopped on harness errors. Read: F1, F2, F3, F4, F5, F14, F15, F20, walk (part) |
| 3 | (pending) | a7b615f | F22 by whole-tree snapshots on the 17 and the SE, owner walks on the 17 and the SE, F18, F21, F9 on the 17, AX5 large text and audits on the SE |
