# Retest round (12 December 2026): rules on top of COMMON.md

Read `/home/claude/blind/COMMON.md` first; everything in it holds, with these changes.
- The commit under test is FROZEN: `3336efd` on `main` (green on iPhone SE, iPad Pro 13-inch and iPhone Duo). It holds the fixes for round 1.
- You are a fresh tester taking over a device family from a tester who finished round 1. Its folder under `/home/claude/blind/<letter>/` holds its clone (`repo/`, with its XCUITest journeys and workflow on branch `blind/<letter>`), its FINDINGS file, its COVERAGE file, evidence and screenshot sets. Take the folder and the branch over: `git fetch origin`, rebase or cherry-pick the test and workflow commits onto `3336efd` (keep the branch name `blind/<letter>`, force-push is fine on that branch only), fix what the rebase breaks in the harness, and run.
- You MAY read: your family's round-1 FINDINGS and COVERAGE, and `/home/claude/blind/ROUND1.md` (all testers' round-1 findings). You may NOT read the builders' notes: `NOTES.md`, `FIX-SHELL.md`, `Submission/`, `/home/claude/review/`, `/home/claude/fix-shell/`, `/home/claude/app/`, the state files under `/home/claude/web2/`. Judge by what the app does.
- Two jobs, in this order:
  1. Regression check: for EVERY round-1 finding of your family (and the ones from other families that your devices can show), a verdict on 3336efd: gone, still there, changed (how), with a fresh screenshot for anything not gone.
  2. Fresh eyes: walk the whole app again as a first-time user would and report anything wrong, with special attention to what fixes tend to break and to what round 1 could not reach (listed in your brief).
- Budget: at most 5 runs, at most 2 device jobs per run, hard time limits on test steps so screenshots always upload. Runners are scarce and another helper's runs share them: design before you push.
- Hand in, in your family's folder: `RETEST.txt` (plain text; the tool may refuse .md): first the verdict table, then new findings (id with prefix R2-<letter>-, severity STOP/FIX/POLISH, device and settings, steps, expected, actual, evidence path, how sure), then what you could not test. Evidence crops in `evidence2/`.
- Report to the main session in at most 10 lines: counts (gone / still / changed), new findings by severity, the five worst, what you could not test. Then stop.
