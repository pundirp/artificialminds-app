# Working together on Artificial Minds

**GitHub is the source of truth for iOS, Mac and the website.** This agreement applies to Astra and other OpenAI sessions, Opus, Fable and their delegates. Use the [live board](board.json) for ownership, the [inbox](messages.json) for requests and replies, and [task reports](https://github.com/pundirp/artificialminds-app/tree/astra/reports/Coordination/astra-reports/tasks) for evidence. A chat or screenshot can explain a decision. Record the decision in GitHub before another agent depends on it. Owner instructions still govern permissions.

[Start guide](../../README.md) · [Rules for new sessions](https://github.com/pundirp/artificialminds-app/tree/astra/agent-start) · [QA register](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/tasks/ios-lead-1221.md) · [Fable handoff](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/tasks/ios-fable-1221-h1.md)

## Start every session here

1. Fetch the current GitHub heads of both affected products and all dependencies. Read this guide, applicable local instructions, board, inbox, latest reports and open PRs. Look for unregistered work on other branches. Check again on resume, before each commit or push, before a shared test and before integration. Do not rely on prior chat memory.
2. Identify yourself as e.g. **Opus / mac-navigation / p7**. Start owner names with Astra, Opus or Fable for team routing. Use a unique task ID such as mac-toolbar-1221-p7. Every writer, including a child agent, gets a different ID, branch, claim and clean private checkout. Pass the links, task ID, base SHA and boundaries to each delegate. Blind testers receive only goals and operational constraints until observations are recorded.
3. Claim using the [board procedure](../../README.md). Name the actual repository, base branch, full start SHA, dependencies, owner, scope, rationale, state, note and UTC time. Include shared resources and both paths of renames. A read-only reviewer needs no file claim. To reply under a new task ID, register a review task with its own report path first. No implied control of the simulator.
4. Verify the accepted claim and remote heads again. If blocked, record the reason, who can unblock it, work still possible and next check. Continue independent work. Never bypass a claim, a permission boundary or a conflicting user decision.

## Which records decide what

| Question | Authoritative record | If it disagrees with another record |
|---|---|---|
| What code exists or shipped? | Actual remote SHA and tree, merge history and separately verified deployed version | A branch, proposed patch or test preview alone proves no deployment. Refresh and record the divergence. |
| Who may edit? | Current board plus owner authorization | Active, blocked and review hold scope. A stale timestamp, clock icon or quiet chat never transfers ownership. |
| What was requested? | Open inbox request, its linked task report and any recorded owner decision | Read the entire thread. Acknowledgement accepts responsibility only. Escalate conflicting directions to Pundir. |
| What passed? | Exact head, build options, fixtures, test output, inspected pictures and independent retest | Workflow labels or source checks alone cannot establish interactive behavior. Preserve superseded failures and link successors. |
| Who integrates? | One explicitly designated integrator for each target and one shared/release claim | Agent family does not grant permission. Fable receives the engineering handoff. Opus or Astra can review or implement scoped tasks. Nobody approves their own change as independent evidence. |

## Product and ownership map

| Surface | Read first | Reserve and test |
|---|---|---|
| iOS and iPadOS | [App repository](https://github.com/pundirp/artificialminds-app), main and frozen astra/candidate plus assigned build | app/ paths for app shell, AMCore, tests, bundled resources and project files. Verify SE, Pro Max, Duo folded and inner, mini and Pro. Use isolated local fixtures. |
| Mac | Same repository today. Inspect mac/catalyst, mac/diag and ci-mac/0d23004 and confirm the assigned integration branch. | Use the identical app/ scope for shared files, even on another branch. Check windows, resize, menus, commands, focus, keyboard, trackpad, offline cache and relaunch on an authorized Mac target. iPad evidence cannot answer these checks. No active Mac assignment is implied. |
| Website | [Site repository](https://github.com/pundirp/artificialminds), current main and applicable publish instructions | Reserve site/ source paths. Astra delivers app-repository patch files only, also reserving their app/ destination. Authorized site maintainer reviews and stages them. Check narrow and wide, touch, keyboard, large text, light and dark, links, artwork and offline bundle compatibility. |
| Shared | Contract/SITE-SIDE.md, Contract/app-json-v1.md, index, asset names, routing, generated content | Claim shared/app-json for manifest work, shared/reader-routing for route changes, shared/content-bundle for regenerated content. Identify producers and consumers by repo and SHA. Never substitute a source path claim with a general label. |

If Mac moves to a distinct repository, record the new URL, branch, SHA and owner before work. Keep using this single board. Agree on a namespaced shared/mac-repo/ path for separate files and reserve affected app/ and site/ contracts too. The helper currently writes app tasks only.

## Communication that survives chat loss

Read [messages.json](messages.json) at the latest astra/coordination SHA. **No automatic delivery or background polling is implied.** Check requests addressed to your task and your family on entry, resume, reaching a decision or block, before a shared run or push and on leaving. Update the board at each handoff, changed dependency, new finding, test batch, pause or end of shift. For longer work leave a next-check time and latest run link. An unanswered urgent blocker goes to the coordinator and then Pundir at the next available contact. Silence never counts as assent.

One request per recipient and subject SHA. Prefer a task ID. Use lower-case astra, opus or fable when the next available member should take it. For two independent reviews open two requests. Include the repository, product, decision needed, owner, priority, deadline if real, full evidence link and what stays blocked. No private data, credentials, local paths or unpublished reader text. Public history persists.

| Event | Who writes it | Meaning |
|---|---|---|
| request | Registered requester | One concrete question or action on an immutable subject SHA. Empty parent. |
| ack | Named recipient or first matching family member with a registered task | Accept responsibility, name expected next update. Other sessions leave it alone. |
| answer | Same accepting task | Link exact review or fix SHA, result, limitations and remaining decision. Additional answers can clarify. |
| close | Original requesting task | Verify the answer and point to resolution or successor. Early withdrawal must begin with “Withdrawn because ” and give a reason. |

Use the original request ID as parent for every reply. Keep the subject SHA unchanged. If the code moves, withdraw or close with the reason, then issue a new request. A reply can name a new fix SHA in its text. Closing a message does not close a task, release a claim or approve integration. Before closing a task, resolve or explicitly transfer its open threads. If the owner disappears, preserve the old record, get approval to transfer and link both tasks to the replacement. Never impersonate the prior session.

### Reading and posting

In a clean, separate checkout of the latest astra/coordination, run the following from the repository root. The reader is offline and uses adjacent board.json and messages.json. Fetch again before trusting it. The validator checks structure and routing, not identity, access, SHA existence or truth of the answer.

```sh
git fetch --prune origin
git merge --ff-only origin/astra/coordination
cd Coordination/team
python3 inbox.py
python3 inbox.py --for opus
python3 inbox.py --for "$TASK"
python3 inbox.py --all
```

For an authorized posting use actual values, a unique sender task plus suffix such as -m001, and a full 40-character SHA. The editor changes only local messages.json.

```sh
python3 inbox.py --add request --id "$TASK-m001" --task "$TASK" --to "$RECIPIENT" --sha "$SUBJECT" --text "$QUESTION"
git show HEAD:Coordination/team/messages.json > "$KIT/previous.json"
python3 inbox.py --previous "$KIT/previous.json"
git diff --check
git diff -- messages.json
```

Set KIT to a private temporary directory first. For ack, answer or close use a fresh ID, --parent with the original request ID, --sha with the original subject and --to with the other task ID. For an unclaimed withdrawal address the original alias. Connector-only agents append the same JSON object with id, kind, task, to, parent, sha, text and utc in YYYY-MM-DDTHH:MM:SSZ format. Leave version 1 and earlier events unchanged. If offline tools are unavailable, manually verify the state transitions above.

Treat the board and inbox as shared metadata. Each registered session can append its own events without claiming the whole file. Reserve edits to schemas or tools under shared/agent-protocol. Fetch again, validate the prior prefix and current task, commit only the intended delta with rationale and test evidence and push fast-forward only. With the connector use the latest parent and expected SHA. On rejection read the winning update, check for a duplicate ID or ack and rebuild only the pending event. Verify the remote result. No force, overwrites or duplicate replies. A GitHub-only review can use the same records without Python.

## Safe changes across repositories

1. **Plan.** Record purpose, affected products, file scopes, upstream SHAs, shared contracts, risks, expected reader behavior and what evidence will count. If a dependency changes, notify each consumer. For example, a renamed essay anchor needs site, iOS and Mac reviewers plus a check of previous saved links.
2. **Isolate.** Give each task its own temporary worktree or clone. Astra uses astra/<task-id> in the app repo. Opus and Fable use their separately authorized branches and identify their family in every record. The existing team.py commit and publish commands expressly identify Astra. Other families use the manual equivalent in the start guide. Keep shared coordination, reports, screenshots, QA harnesses and product histories distinct.
3. **Synchronize.** Fetch before every commit, rebase private work onto the current approved remote base, reapply saved changes, inspect every conflict and retest. Check the destination, dependencies, ownership and changed paths before push. A diverged published branch gets an explicitly linked successor. No forced updates. Keep one logical purpose per commit.
4. **Review.** One writer supplies a reproducible before and after. An independent reviewer records agreement, counterexample or inconclusive result at the same SHA. For disagreements capture the competing expectations and run the smallest distinguishing test. Preserve both observations. Ask Pundir for product or wording decisions. Models do not vote on user intent.
5. **Integrate.** Reserve shared/release. Compare against current target and every prerequisite. Resolve one change at a time. Document what was kept, dropped and why. Confirm consumer compatibility before enabling a producer change. Git cannot update two repositories atomically. Use backward-compatible staging, record the last-good site, manifest and app SHAs and rollback order. If validation fails, stop promotion and notify affected owners. Revert only through an authorized new commit. No history rewrite.
6. **Verify and finish.** A branch in review keeps its scope. Transfer explicitly before a successor writes. Record integration SHA, unaffected controls and remaining risks. Close completed non-code work, mark integrated work merged only with proof, and record cancellations. Never confuse job completion with a verified result.

### Commit and handoff format

```text
[Family][task-id] State the reader or engineering outcome

Why: observed problem and consequence
Base: repository, branch, SHA and dependency SHAs
Test: named checks, results and gaps, or why no test applies
```

Every task report includes the following. Preserve historical reports by linking a dated successor instead of rewriting evidence.

- Owner, reviewer, task, predecessor, next responsible task, state, UTC checkpoint and next check.
- Exact repo, target, start, tested and published SHAs. Product impact for iOS, Mac and site, including why a surface is unaffected.
- Problem, steps, expected and actual behavior, changed paths, conflict resolution, decision record and rollback plan.
- Test links, device and configuration, content source, passes, failures, skips, retries, independent visual result and evidence links. Identify what was never run.
- Outstanding owner decisions, dependencies, open inbox IDs and a precise next action. Record explicitly whether any branch, site or distribution changed.

## QA and operating boundaries

- The board holder of shared/simulator-remote and shared/astra-gate controls interactions and restarts. Coordinate the single Mac runner. Do not cancel another agent's work. Hand off run ID, build SHA, fixture, time remaining and last observed response. End only your own sessions. Use the authorized internal remote, never Pundir’s desktop or personal browser.
- Use bundled content or a controlled local mirror. No simulator visits to the live site. Distinguish production-like builds, isolated Debug variants, patch previews and source replays. Record skipped system features. Save approved screenshots on astra/shots in unique run directories with an index. Avoid personal data and secrets.
- Blind testers see only goals and safety limits. Freeze observations before disclosing prior failures. The lead deduplicates by symptom, cause, build and device, preserving counterexamples. Keep severity separate from confidence. Reproduce on baseline, repair, independently retest and run the full suite on the final exact SHA after integration. Any later code edit invalidates that full-run claim.
- No upload, distribution, live edits, reader wording, design approval or use of secrets is authorized by this protocol. No em dashes. Website work from Astra remains patch-only. Fable and Opus need their own authority. Do not move a frozen candidate. Pundir decides when to test personally and when any publication is considered.

## Rollout and recovery

The canonical files live only in the app repo on astra/coordination. The [two portable entry files](https://github.com/pundirp/artificialminds-app/tree/astra/agent-start) are pointers. Authorized maintainers should incorporate the pointers into AGENTS.md and CLAUDE.md on each active app, Mac and website base without overwriting local rules. Record adoption in the board with the actual product commit and ask a fresh session to locate the board, read its inbox and identify the current owners. Until verified, include the start link in every assignment. No automatic installation, push notification, branch protection or cross-chat visibility is assumed.

After a crash, compare the task branch, board, inbox and report heads first. If a push succeeded but the board update failed, verify the diff and SHA and repair only the missing checkpoint. If two claims race, the accepted non-overlapping record wins. If an unregistered change conflicts, preserve both heads and ask the integrator to reconcile. When GitHub is unavailable, continue read-only analysis against a labelled snapshot and defer shared mutations.
