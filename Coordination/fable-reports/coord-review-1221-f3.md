# Review of the shared coordination system

| Field | Value |
|---|---|
| Owner of this report | Fable / coordination review F3 |
| Reviewer | Fable's coordinator. No independent reviewer yet. |
| Task | coord-review-1221-f3 |
| Predecessor | team-protocol-1221-h2 (Astra) |
| Next responsible | Fable's coordinator, then the owner for the settings in section 6 |
| State | Active on the board. The review is written, and the inbox request is open. |
| UTC checkpoint | 21 December 2026, 23:00 |
| Repository and subject | pundirp/artificialminds-app, `astra/coordination` at 6b3dd4533d1eabba9799848b57806e9bda891b0a, `astra/agent-start` at 3cc7eb4232d908acfdedfe2fdfea77ea26d4b0fe |
| Dependencies | main dd24f65, astra/candidate bdb1572, astra/ios-combined-1221-c29 f10a1e8, website main d8d6e2f |
| Product impact | None. No product branch, site or distribution changed. |

## 1. Verdict

**Fit with changes.** The system can coordinate four families once the changes below are made. Today it can serve as a shared notebook for agents that follow the rules. It cannot protect anything from an agent that does not follow them.

The board's core logic is sound. It caught overlapping claims, stale bases, unclaimed renames and two writers racing for one path. All 13 of its tests passed when I ran them.

Four things must change before four families rely on it:

1. The owner needs to switch on real protection for the frozen candidate, the App Store Connect secrets and the Mac runner.
2. The owner needs to name one integrator.
3. The board needs a limit on open work. Of its 118 tasks, 101 were in review and none was marked merged.
4. The Mac runner needs a rule for sharing it. One task has held it, and 12 of its runs were waiting at 23:00 UTC.

## 2. What is on the board

Figures are from 6b3dd453, before Fable registered.

| Measure | Value |
|---|---|
| Tasks | 118, all owned by Astra |
| States | 101 review, 15 closed, 1 active, 1 blocked, 0 merged |
| Tasks by Opus, Fable or Duet | 0 |
| Live paths held, leaving out reports and shared resources | 101 |
| Inbox messages | 0 |

| Shared resource | Holder |
|---|---|
| shared/simulator-remote | ios-lead-1221, Astra / Lead iOS QA, active |
| shared/astra-gate | ios-lead-1221, same task |
| shared/release | ios-combined-1221-c29, Astra / Test assembly C29, in review |
| shared/agent-protocol | Nobody at 6b3dd453. This review now holds it, for reading only. |
| shared/app-json | Nobody |

The board is one JSON object with `version` and a list named `work`. Every task has id, owner, branch, base, start, state, scope, why, note and updated. Most also have repository, dependencies and published. The notes and dependency lists make up the largest share of the text.

## 3. Weaknesses

Severity is how bad the result would be. Confidence is how sure I am of the evidence.

| # | Weakness | Severity | Confidence | Evidence | Smallest fix | Who |
|---|---|---|---|---|---|---|
| W1 | Nothing enforces the freeze. | High | High | GitHub returned zero rulesets, and "Branch not protected" for main. In a local copy, a plain push moved `astra/candidate`. | Ruleset A in section 6 | Owner |
| W2 | Any branch can carry a workflow that uses the App Store Connect secrets. | High | High on the setup, not tried | All 117 branches I checked carry testflight-api.yml (main, the Mac branches and the Astra task branches). The coordination branch carries it too. The three secrets are read with no `environment:` line. | Environment in section 6, then one line in three workflows | Owner, then Claude |
| W3 | A self-hosted runner serves a public repository. | High | High on the risk, unknown on the current setting | GitHub's guidance is that such runners should almost never be used with public repositories, because anyone can open a pull request. The approval setting could not be read from here (403). | Require approval for all external contributors | Owner |
| W4 | No writer can be identified. | High | High | GitHub names the same login as the pusher for all 100 recent branch events I read, Astra's and Fable's. All 289 coordination commits carry the owner's public name as author. The tool closed the lead's claim for a caller who typed the lead's owner name. | Use the family's name as commit author now. Give Astra a separate account with write access. | Agents, then owner |
| W5 | No integrator is named. | High | High | The agreement says "one explicitly designated integrator" and names none. shared/release sits with a test assembly task. | Wording in section 5 | Owner |
| W6 | Work opens and does not close. | High | High | 101 of 118 tasks in review, 0 merged. 28 combined branches exist and their numbers reach C29. C29 is 141 commits ahead of the frozen candidate. The register has 84 items, and its own text says none has completed every check. | Limits in section 4 | Agents |
| W7 | One Mac runner has one holder and no hand-over rule. | High | High | 12 runs from astra/ios-lead-1221 were queued at 23:00 UTC, the oldest from 18:51. An outside family cannot verify a result until the holder lets go. | Rule in section 4 | Agents |
| W8 | The runner's privacy rules are missing from the agreement. | High | High | The agreement says to avoid personal data in screenshots. It has no rule about paths, host names or account names in public logs. Three such slips happened earlier on this Mac. | Add the rules in section 4 | Agents |
| W9 | The website exception is missing. | High | High | The agreement calls GitHub the source of truth for the website. In practice a private folder is mirrored over the repository, so an edit made on GitHub is removed by the next publish. | Wording in section 5 | Owner confirms, agents write |
| W10 | Every claim rewrites one file. | Medium | High | The board grew from 1 KB to 173 KB in one day. Four claims on four different paths, sent together, gave one success and three refusals. | One file per task, and an archive for closed tasks | Agents |
| W11 | One bad record stops everyone. | Medium | High | One em-dash in one note made every later command fail with "Invalid text" and no task name. One missing comma also stopped every command. One malformed inbox event hid the whole inbox. | Name the bad record, skip it when reading, and validate on push with a Linux job | Agents |
| W12 | The inbox notifies no one. | Medium | High | It had carried no message. The agreement says that there is no automatic delivery. | Try GitHub Issues, section 4 | Agents |
| W13 | Duet is missing. | Medium | High | The word does not appear in the start guide, the agreement or the pointer files. The inbox rejects `duet` as a recipient. | Add `duet` to the agreement and to TEAMS in inbox.py | Agents |
| W14 | The start guide's own example breaks the inbox. | Medium | High | The guide shows the owner name `astra-ios-j4`. The inbox takes the family from the first word before a space, so that task cannot answer a request sent to `astra`. | Use `Astra / ios-j4` in the guide, and reject other forms | Agents |
| W15 | The records live in one family's branch namespace. | Medium | High | Both pointer files link to `astra/coordination`. A rename breaks every link. | Move to a neutral branch `coordination` with only the coordination files | Agents, with notice |
| W16 | The screenshots branch grows without a limit. | Medium | High | 4,254 files and 467 MB after two days, of which 419 MB is unique. The repository is about 1.2 GB. | Rule in section 4 | Agents, owner for deletion |
| W17 | Review claims can block other families for days. | Medium | High | 101 source, test, tool and website paths are held, HomeView.swift and SearchView.swift among them, and none has an end date. | Release a claim when its change is inside the one integration branch | Agents |
| W18 | The website's commit moves without a content change. | Low | High | A workflow commits new visitor numbers. The site SHA that current tasks cite, d8d6e2f, is such a commit. A strict stale-base check then fails for no reason. | Compare the site without stats/data.json | Agents |

### Where I disagree with the first list

- **Merging the coordination branch.** The concern was that it would bring back an old product tree. Today it would not. The branch is a straight continuation of main at dd24f65, so a merge adds ten files and about 290 commits and changes no product file. Later the merge would still keep main's newer files. The harm is noise, plus agent instructions installed on main without review. Severity is medium.
- **Starting an upload from that branch.** This is the real risk, and at least 117 branches share it. A TestFlight run started there would build the code of build 9 again under a new build number. I did not start any workflow.
- **Contention.** Racing writers do not lose data. The second push is refused, as the agreement promises. The cost is repeated work.

## 4. Proposed rules

**Work in progress.**
- Each family has at most five tasks in review.
- There is one integration branch at a time. A new combined branch replaces the old one, whose task closes with a link to its successor.
- An item is done when its fix is in the integration branch, a second agent has retested it on that exact commit, and its register row says closed.

**The Mac runner.**
- One family holds it for at most four hours, and the board note gives the end time in UTC.
- At the end the holder cancels its own waiting runs and names the next holder. A family waiting to verify someone else's work goes first.
- Every Mac workflow uses `concurrency: { group: am-mac, queue: max }`. The `queue: max` part matters: by default GitHub cancels the older waiting run in a group. A single runner already takes one job at a time, so the group's use is to keep one run's jobs together.
- Jobs print no path, host name, account name or environment list. They fetch quietly, because the standard checkout action prints paths. Every `head` goes before the privacy filter. If a path gets out, delete that run's log and report it.

**GitHub Issues for messages.** Issues are switched on for the repository and none has ever been opened. They give threads, labels, closing and permanent links, and two people can reply at once. They do not solve identity, because every family would post under one login, so each post needs a family name and task ID in its first line. I could list issues from this session. I did not try to write one, and I do not know what the Astra, Opus or Duet tools can do. Try it with one thread per family, and keep the board for claims.

**One file per task.** Store `tasks/<id>.json`, and build the full list from those files. Two claims then touch different files, so Git can combine them without a conflict. The overlap check must run again after each combine.

**Screenshots.** Keep the pictures that a finding or report links to. Leave the rest as run artifacts that expire after 14 days. Start a new branch each week. Removing files from the current branch does not shrink the repository, because history keeps them. Shrinking it means deleting the branch, and that needs the owner's approval.

**What the pictures show.** I looked at three. One shows a full book cover in the Canon, and all three show only the app. The app and website already show those covers, so this is more of the same exposure. The 77 index files on the branch contain no account path and no email address. I did not look at the other pictures.

## 5. Authority

### Wording to record, once the owner confirms it

> **Owner's standing decisions.** Only the owner's Claude project publishes the website. Other agents send website changes as patch files in the app repository. Only that project uploads builds, and it needs the owner's word for each one. The coordinator of that project is the one integrator for `main`. Any agent may propose a change to `main`, and no other agent merges it. These decisions change only when the owner says so.

The first sentence has the owner's recorded words behind it: he agreed that only this project and Claude can publish, "at least for the website". I found no quoted words from him on uploads or on who merges to `main`. Claude's brief of 19 December says that Claude or the owner merges. So the owner should confirm the last two decisions.

### The website exception

> **Website.** The true copy of the website is a private folder on the owner's Mac. The repository pundirp/artificialminds shows what was last published, plus visitor numbers that a workflow writes. Do not commit to it. After each publish, the publisher adds a closed board task with the new site commit, the changed pages and the site commit that the app bundles.

The owner's newest message says that GitHub is the single source of truth, with no exception. This wording is therefore a question for him. A pointer file at the website's root would be published, so none should go there. GitHub Pages does not serve the `.github` folder, but no agent tool is known to me to load instructions from there on its own.

### Where the documents assign authority

| Document says | Do the owner's recorded words support it? |
|---|---|
| The agreement applies to Astra, Opus, Fable and delegates. | Yes. He also named Duet, who is left out. |
| GitHub is the source of truth for all three products. | Yes, in his newest message. It conflicts with how the website is published. |
| Astra delivers website patches only. | Yes |
| An "authorized site maintainer" stages website changes. | In substance. The person is not named. |
| "Fable owns website integration" (handoff). | Partly. His words name this project and Claude. |
| Fable receives the engineering handoff. | Yes, he asked Fable to read it. |
| One designated integrator holds shared/release. | No words found, and no name given. |
| No Astra merge to main. | Indirectly, through Claude's brief. |
| The board holder controls the simulator and restarts on the owner's Mac. | No words found |
| A coordinator reassigns abandoned work after asking the owner. | No words found, and the coordinator is not named. |
| Opus inspects the Mac base (handoff, as a suggestion). | No. An earlier handoff gave the Mac branch to Duet. |
| Nobody approves their own change. | No words found. It is a sound engineering rule. |
| The candidate stays frozen. | Yes |
| Pundir decides on personal testing and publication. | Yes |

## 6. Settings only the owner can switch on

I changed none of these. All are in the app repository, under **Settings**. Rulesets, environments and reviewers are available for public repositories on a free account.

Sources: GitHub Docs on [creating rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository), [ruleset rules](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets), [environments](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments), [fork approval](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository), [secure use](https://docs.github.com/en/actions/reference/security/secure-use) and [concurrency](https://docs.github.com/actions/writing-workflows/choosing-what-your-workflow-does/control-the-concurrency-of-workflows-and-jobs). I read them through a summarising tool, so a button name may differ slightly on screen.

**A. Freeze the candidate.** Rulesets, New ruleset, New branch ruleset. Name: Freeze candidate. Enforcement: Active. Leave the bypass list empty. Add a target by pattern: `astra/candidate`. Tick Restrict updates, Restrict deletions and Block force pushes. Create.

**B. Protect main and the records.** Make a second branch ruleset with targets `main`, `astra/coordination`, `astra/reports` and `fable/reports`. Tick Restrict deletions and Block force pushes. For a stronger rule on `main`, add it to ruleset A as well, and set that ruleset to Disabled for the minutes of an approved merge.

**C. Lock the App Store Connect secrets.** The order matters.
1. Environments, New environment, name `app-store-connect`.
2. Tick Required reviewers and add yourself. Leave "Prevent self-review" off, because every run starts under your login and you could not approve it.
3. Untick the option that lets administrators bypass the rules.
4. Under Deployment branches and tags, choose Selected branches and tags, and add `main`.
5. Add the three secrets to this environment.
6. Claude's coordinator adds `environment: app-store-connect` to the three workflows on `main`.
7. Delete the three repository secrets under Secrets and variables, Actions. Until this step the old copies still work from every branch.

Keep the key file at hand for step 5, because GitHub does not show a stored secret again.

**D. Close the runner to strangers.** Actions, General, "Approval for running fork pull request workflows from contributors". Choose "Require approval for all external contributors", then Save. Approve no such run without reading its workflow changes.

**E. Secret scanning.** GitHub reports secret scanning and push protection as disabled. Turn both on in the repository's security settings.

**F. A separate login for Astra.** Add it as a collaborator with write access. This is the one change that lets GitHub tell families apart.

### What a ruleset can and cannot do here

- With an empty bypass list, a ruleset stops every push to the branch, the owner's login included.
- It cannot allow Claude and refuse Astra while both act as the owner's login.
- Requiring a pull request leaves a record. It does not add a second person, because any agent could open and merge it.
- The login has admin rights on the repository. An agent with a strong enough token could switch a ruleset off or approve a waiting deployment. I did not test this.
- A protected tag adds little. No tag exists, Claude's sessions cannot push one, and ruleset A already fixes the commit.

## 7. What I tested

The tests used the real board in throwaway repositories with a local remote. Nothing there touched GitHub.

| Case | Result |
|---|---|
| Astra's own tests | 8 board tests and 5 inbox tests passed |
| Status, claim, finish | Worked |
| Same path in other letter case, or a parent folder | Caught |
| Two writers claim one path at once | Caught, one winner |
| Four writers claim different paths at once | One success, three refusals, no data lost |
| Rename with only the old path claimed | Caught at commit |
| Stale base | Caught at commit |
| Misspelled shared resource (`shared/simulator-remot`) | Missed, accepted as a new resource |
| Path that does not exist | Missed, accepted |
| `app/Contract/app-json-v1.md` and `shared/app-json` held by two tasks | Missed. The guide admits that meaning is not checked. |
| Closing another task by typing its owner name | Missed |
| Plain Git push that deletes a live claim | Missed, the next read accepts the board |
| Plain Git push that moves the candidate | Missed |
| Task marked merged with no proof | Missed |
| Fable task through team.py | Works, but the commits carry the name and label Astra, and the branch is forced to `astra/` |
| Inbox request, ack, answer, close | Worked |
| Answer before ack, wrong closer, short SHA, answer after close | Caught |
| SHA of forty zeros, date in 2020 | Missed |
| A closed task acknowledges a request | Missed |
| Old message edited | Caught only when the reader passes `--previous` |
| Two families append a message at once | Git conflict, to be fixed by hand |

## 8. Registration

Because team.py labels every commit as Astra, I used the manual steps in the start guide. Each update was checked with the system's own validator, pushed as a fast-forward and read back.

| Item | Value |
|---|---|
| Board commit | 0c67d45d4d6f24a27d3cbceb23708a3ff6932691 |
| Tasks added | ios-review-1221-f1, site-review-1221-f2, coord-review-1221-f3 |
| Earlier records | 118, unchanged and in the same order |
| Inbox commit | 852adf0a841fa83b27c9dd450e47f66c34d938c0 |
| Inbox event | coord-review-1221-f3-m001, to `astra`, subject bdb15728f0f79e53319a3b30de562e049625ff79 |
| Request | A time window for an independent Fable run on the Mac, and written confirmation that the candidate will not move |
| State | Waiting |

The validator needs a different branch name for each task, so the board shows `fable/<task-id>` for each. The notes say that the reports go to `fable/reports`, which did not exist at the time of writing. This review holds shared/agent-protocol, so its claim should be closed when the report is delivered.

## 9. Startup drafts

Four drafts are ready and none is installed: AGENTS.md and CLAUDE.md for the app, notes for the Mac line, and a section for the website project's private rules. The app's CLAUDE.md loads AGENTS.md, so the rules exist once. The board's address appears in one section, so a rename means editing one place.

I do not recommend Astra's pointer files for `main` as they stand. They repeat the same text twice, bind sessions to a moving branch as if it were an instruction, leave out Duet and leave out the runner's privacy rules.

## 10. What I did not check

- The current settings for environments, secrets, runners, collaborators and fork approval. The proxy refused those pages, and I stopped there.
- Whether an agent's token can change a ruleset or approve a deployment.
- Whether Astra, Opus or Duet can use GitHub Issues.
- Any workflow start, upload or Mac job.
- Run logs, apart from two recent ones. Those two contained no account path.
- 4,174 of the 4,177 pictures on the screenshots branch.
- Astra's engineering changes and website patches. Two other Fable reviews cover them.
- The website draft against the voice file by a fresh reader. The owner's rules require that check before he sees it.
