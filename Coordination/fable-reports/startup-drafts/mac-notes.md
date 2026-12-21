# Startup files for the Mac line: notes for the coordinator

Status: draft, nothing installed.

## Recommendation

Write no separate Mac files. Put AGENTS.md and CLAUDE.md on `main`. The Mac branch gets both when `main` is next merged into it, and that merge is needed before any Mac release anyway. Two copies with different text would drift apart.

Until that merge, a Mac session gets the text in its brief.

## State of the Mac line, 21 December 2026

- `mac/catalyst` is at 73bda94, last changed 15 December. It is 39 commits ahead of `main` and 105 behind, with 41 files changed since they split at 94e6b42.
- `mac/diag` is at 2a220cb. It holds temporary diagnostics.
- `ci-mac/0d23004` is a test run of the iPad and Duo suites on the owner's Mac. It is iOS work, although the working agreement lists it beside the Mac branches.
- The board has no Mac task.

## Section to add to AGENTS.md when Mac work starts

```text
## Mac work

- Base branch: <the branch the owner names>.
- Mac work stays off `main` until Apple has approved version 1 and the owner says so.
- iOS and Mac share App/, AMCore/, Contract/ and project.yml. Claim the same app/ path on the board from either line.
- A passing iPad test is no proof for the Mac. Check windows, menus, keyboard, focus and trackpad on a Mac build.
- The Mac app is built and tested on the same runner as the simulators, so the runner rules above apply.
```

## What the owner must decide

1. The base branch. Recommended: keep `mac/catalyst`, and merge `main` into it when Mac work starts again.
2. Who does the Mac work. An earlier handoff gave that branch to Duet. The new handoff suggests Opus for the Mac review and leaves Duet out.
3. Whether the rule of 14 December still stands. He said then that the Mac app is not for version 1 and should not be merged until Apple approves version 1.
