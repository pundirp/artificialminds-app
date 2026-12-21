# Artificial Minds | Start here

**Astra, Opus, Fable and delegated agents** · [Working agreement](Coordination/team/WORKING-AGREEMENT.md) · [Live ownership](Coordination/team/board.json) · [Shared inbox](Coordination/team/messages.json) · [Read and validate requests](Coordination/team/inbox.py) · [Fable handoff](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/tasks/ios-fable-1221-h1.md)

Start every session by fetching GitHub and checking your task and team inbox. Record decisions, exact SHAs, responsibilities and evidence here so another session can resume without private chat history. Inbox entries require explicit reading and acknowledgement. A GitHub login alone cannot distinguish multiple agents. The team.py writer commands identify Astra only. Opus and Fable use their authorized identities and the equivalent manual steps below.

This branch is the live coordination desk for the iOS app, Mac app and website. [Read the board](Coordination/team/board.json) before starting. [Read the latest app handoff](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/NIGHT-REPORT.md). Never merge this branch into the product. Its other files are an old snapshot.

**One task, one named session, one isolated checkout, one writer.** All agents use the same board, including Opus, Fable and child agents. Give each writer a unique ID such as ios-search-1221-j4. Pass this URL, task ID, scope and base SHA to every delegate. Review-only workers can read the same snapshot independently. If they need to edit, split the scope first. A shared GitHub login cannot identify a session.

## 1. Establish what is current

Read owner instructions first. For app work also check [Claude's brief](https://github.com/pundirp/artificialminds-app/blob/coord/briefs/Coordination/astra/ASTRA-BRIEF.md), the latest task report and any changes to dependencies. Historical task lists are not new assignments. Fetch the full history and inspect every relevant remote head at start, resume, before each commit, before push and before integration. Branch heads in reports are evidence of tested versions, never an instruction to reset Git.

| Work | Source to fetch | Boundary |
|---|---|---|
| iOS | pundirp/artificialminds-app main and the designated integration ref | The tested astra/candidate at bdb1572 stays frozen. For follow-up work based on it, branch from its verified SHA. Compare with main for concurrent Claude work. Never silently drop either side. |
| Mac | App main, Claude's current Mac work and the confirmed Mac integration ref | mac/catalyst is an existing Claude branch. Do not assume it is the approved base or write there. If the target moves to another repo, record it before starting. |
| Website | pundirp/artificialminds main, read only for Astra | Record the site SHA. Deliver patches in the app repo under Coordination/astra-reports/site-patches/<task-id>/ on an approved task branch. Claude applies and publishes. Recheck against the latest site before delivery. |
| Shared work | Both repositories and all affected consumers | Reserve shared paths and logical dependencies, including generators, contracts, asset names and test infrastructure. |

If an integration ref differs from main, review the divergence and record why that base is being used. Stop for integration if another writer's changes conflict or the intended base is unclear. Do not move the frozen candidate to solve this.

## 2. Claim before editing

Use [team.py](Coordination/team/team.py) with Git and Python 3.9+ in a dedicated full app clone. The helper reads and writes the board through Git objects and never checks the board out over product work. It uses existing Git access. Never put credentials into commands, commits or logs. Read the helper before running it. Refresh it after a protocol change. If you only have the GitHub connector, use the equivalent steps below.

```sh
git fetch --prune origin
KIT=$(mktemp -d)
git show origin/astra/coordination:Coordination/team/team.py > "$KIT/team.py"
git show origin/astra/coordination:Coordination/team/test_team.py > "$KIT/test_team.py"
python3 "$KIT/test_team.py"
python3 "$KIT/team.py" status
```

Example for an authorized iOS follow-up. Substitute your own task, session label, base, rationale and paths. Keep using the same shell variables or restore them on resume.

```sh
TASK=ios-search-1221-j4
OWNER=astra-ios-j4
BASE=astra/candidate
python3 "$KIT/team.py" claim "$TASK" --owner "$OWNER" --base "$BASE" \
  --scope app/App/Search --scope app/UITests/SearchTests.swift \
  --why "Keep the selected search match visible after returning from an essay"
```

Only proceed after the claim push succeeds. Use the exact start SHA it prints in the separate checkout. For example, if origin still matches the claim:

```sh
git switch -c "astra/$TASK" --no-track "origin/$BASE"
python3 "$KIT/team.py" sync "$TASK" --owner "$OWNER"
```

* Use app/ and site/ followed by exact repository-relative files or directories. No wildcards. Reserve both paths for renames. Site patches need the source site scope and the app patch destination. iOS and Mac reserve identical paths for shared code. Include generated outputs.
* Use shared/app-json for the contract and generator, shared/simulator-remote for the browser session, shared/astra-gate for gate changes, shared/release for integration and shared/agent-protocol for this process. Use the same spelling for the same resource. The board detects path overlap, not semantic dependencies.
* Read the current board again after claiming. On any overlapping claim, stale reference or failed update, stop writing. Fetch and check what changed. Agree a handoff or narrow the work first. Never overwrite, silently take over or expire another session. If an owner is unavailable, the coordinator checks the remote work, records the reason and gets owner direction before reassignment.
* The initial board records known work only. Check for newer commits and active work outside the board before assuming a path is free. Ask existing writers to register their work. No agent can infer another chat's uncommitted edits.

## 3. Rebase before every commit

Start every change from a clean private branch. Before each commit run sync again. Save pending edits in your private checkout first, including new files. If using a private stash in an isolated clone, keep it until you verify reapplication. Never clear another session's stash or discard work. Sync fetches and rebases private commits. A base already in the ancestry needs no rewrite. Reapply edits, resolve conflicts deliberately, inspect the staged diff and rerun affected tests. Log what you kept from each side. If the base changes again, repeat.

```sh
git add -- App/Search/SearchView.swift
git diff --cached
python3 "$KIT/team.py" commit "$TASK" --owner "$OWNER" \
  --summary "Restore the selected match when closing the reader" \
  --why "Returning to the top made readers lose their place" \
  --test "Describe actual results and gaps here"
python3 "$KIT/team.py" publish "$TASK" --owner "$OWNER" \
  --note "Record the exact scope, checks, risks and next reviewer here"
```

One logical change per commit. State the observed problem and effect. Include task ID, rationale, base, actual tests, failures, skips and why any check was omitted. Do not paste example results. Keep commits local until ready for review. Publish checks every task commit, refuses unowned paths and foreign branch tips, and pushes without force. A published series that needs a rewrite gets a new branch and a linked successor task after explicit transfer. Never rebase a shared branch in place.

## 4. Communicate and hand off

Update on scope changes, blocks, end of a session, test results and integration. Review and blocked tasks keep ownership. Use note with active, blocked or review. Put detailed evidence in a task-specific report on astra/reports under Coordination/astra-reports/tasks/<id>.md. Read the latest branch and claim the destination first. Keep pictures on astra/shots under a unique run directory. Use a single coordinator to update shared summaries.

```sh
python3 "$KIT/team.py" note "$TASK" --owner "$OWNER" --state review \
  --note "Exact head, run links, results, limitations and next action"
```

The designated integrator checks both remote heads, diffs, tests, signoffs and overlapping work again. Integrate one change at a time. If the base or candidate changes, refresh dependent work and repeat required gates on the exact resulting head. Inspect actual tests, including skips and retries. No change after the release gate. No Astra merge to main. Only after verifying integration, cancellation or documented handoff may the owner close the claim.

```sh
python3 "$KIT/team.py" finish "$TASK" --owner "$OWNER" --state merged \
  --note "Record verified integration SHA, evidence and follow-up"
```

Use closed for completed non-code work and cancelled for abandoned work. Keep the record. If the task push succeeds and the board update races, do not push again. Re-read GitHub, verify the published SHA and reconcile only the affected record using the procedure below.

## GitHub-only sessions and Claude

The helper is for Astra task branches in the app repo. Claude uses the same board with Claude's own branch and existing approval rules. Connector-only agents use the same live record and commit standard. For each change:

1. Resolve astra/coordination to an exact SHA, read the board at that SHA and preserve all other records. Validate unique IDs and branches and reject equal or nested scopes across active, blocked and review records. Use the [example schema](Coordination/team/board.json). Include owner, ID, branch, base ref, start SHA, scope, why, state, note and UTC update time. Add repository, dependency SHAs and published head where applicable.
2. Create a tree based on that SHA changing only the board. Create a commit with that single parent. Update the branch with expected_sha set to the SHA you read and force false. On rejection, fetch again, recompute conflicts and reapply only your record. Confirm the remote result before editing. Never save an old whole-board copy.
3. Re-read the real product base and task tip before every commit. For a single change recreate the diff on the newest base and test it before publishing. For a diverged series use real Git rebase in an authorized clone or hand it to the integrator. A fresh parent on stale file contents is not a rebase. Check changed paths and use the same expected-head, non-force update. Never publish a stale whole file.
4. Metadata-only updates on a shared log use the latest head and apply only the new delta. Do not rewrite the shared log. Git cannot atomically update two repos, the product and board, or a base and a task branch. Verify again after publication. If anything moved, mark blocked and reconcile.

## Session handoff template

- Task, owner, status, branch, starting and latest dependency SHAs, exact tested head
- Problem, decision and why, files and contracts changed, conflict resolutions
- Tests and run links, pass/fail/skip/retry counts, screenshots, manual observations
- Risks, unresolved owner decisions, other sessions affected, next action and reviewer

## Adoption and limits

[Bootstrap branch](https://github.com/pundirp/artificialminds-app/tree/astra/agent-start) contains only two instruction additions over the app base. Claude should review and integrate the instructions into the app and carry the same startup rule into the website and any separate Mac repo, preserving local rules. Until then include this link in every assignment. Existing sessions need to read it explicitly. Do not merge the coordination branch. This is a cooperative protocol. The helper checks its own operations. Ordinary Git, other agents and users can bypass it. It does not install hooks, change branch protection, sign releases or authorize actions.
