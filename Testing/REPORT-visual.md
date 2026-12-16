# Step 6, tester visual (Part E, the eye)

Status: in progress

Runs (commit, run id; main a7b615f under each):
- Run 1, smoke: commit 76384f5, run 49721604659. iPhone SE (3rd generation) on iOS 27.2 and iPhone Duo on iOS 27.1:
  build, launch, four labelled pictures each, frames in the log. The loop works. Found: the shots script of
  step6/test-firstrun replaced the first device's folder when a second device pushed in the same run (it staged
  deletions under the run folder); fixed in this branch's copy (`git add -A RUN/DEVICE`). HARNESS, no app row.

How the evidence is read: pictures are pushed by each job to the orphan branch `step6/shots-visual`, fetched with git
and opened one by one; measures in points come from XCUITest element frames printed into the job log as `S6V el` lines.

(Rows follow after the first walk.)
