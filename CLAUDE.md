# Artificial Minds agent instructions

Before editing, committing, running a shared simulator or publishing a handoff, read the [live team guide](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/README.md) and [current board](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/board.json). Fetch both from GitHub, even if a local copy exists. This applies to Astra, Codex, other OpenAI sessions, Claude and delegated workers across iOS, Mac and the website. Brief each worker explicitly. Read-only reviewers can work without claiming files.

1. Check new handoffs and the actual remote heads. Use one session ID, one isolated worktree and one branch per writer. Claim paths and shared resources before writing. Wait if the board is unavailable or a claim overlaps.
2. Before **each** commit, fetch and rebase private work onto the current agreed base. Verify the remote base again before push and integration. If it moved, reconcile and retest. Never force push, rewrite published history or work on another session's branch.
3. Give each commit a specific subject, owner and task ID, why it matters, and tests or the reason they were not run. Leave the exact head, changes, evidence, risks and next step on the board. Review holds the claim until integration or explicit handoff.
4. Owner instructions control permissions. Astra writes only on approved astra/ branches in the app repo. No writes to main, Claude's branches, the website or publish scripts. No release uploads, secrets, personal details, unapproved reader words, em dashes or live site visits from simulators. Freeze tested candidates. Use the approved isolated runner and screenshot process.

For the app, fetch the instructions with `git fetch origin refs/heads/astra/coordination` and `git show FETCH_HEAD:README.md`. Website contributors use the app repository links above. A task board entry never grants access.
