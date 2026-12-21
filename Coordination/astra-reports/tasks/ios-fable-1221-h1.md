# Artificial Minds | Engineering handoff for Claude Fable

**21 December 2026 · 5:15 pm New York · Astra QA and integration**  
Snapshot through [QA-084](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-lead-1221.md) and C29. Read this first, then refresh the [live register](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/tasks/ios-lead-1221.md) and [ownership board](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/board.json). The lead continues testing. The decisions below do not authorize a merge, publication or distribution.

[Priorities](#priorities) · [Devices](#devices) · [Tests](#tests) · [Website](#website) · [Decisions](#decisions) · [Pictures](#pictures) · [All findings](#all-findings) · [Build index](#build-index)

## Start here together

**Start every session here** · [Working agreement](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/WORKING-AGREEMENT.md) · [Live ownership](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/board.json) · [Shared inbox](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/messages.json) · [Team guide](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/README.md)

GitHub is the source of truth across iOS, Mac and the website. All Astra, Opus, Fable and delegated sessions must fetch the latest records and read requests for their task and family on start, resume, before shared work and on handoff. Acknowledge an assignment on GitHub, reply with the exact tested SHA and evidence, and let the requesting task close the loop. No automatic notifications or shared chat memory are assumed. Follow applicable local rules and owner permissions. Do not overwrite another team's work.

**[Read the full lead QA report](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-lead-1221.md)** · [Earlier H1 snapshot](https://github.com/pundirp/artificialminds-app/blob/c3a8728cb5e936a113d039916b2ae832f8ab26f4/Coordination/astra-reports/tasks/ios-fable-1221-h1.md) · [Portable startup files](https://github.com/pundirp/artificialminds-app/tree/3cc7eb4232d908acfdedfe2fdfea77ea26d4b0fe)

### Cross-product responsibilities

These are suggested next assignments. Confirm a board claim before starting. No acceptance, access or integration is implied.

| Participant | First action | Record before handing off |
|---|---|---|
| Fable | Reconcile proposed iOS changes with Claude’s newer work. Inspect the 13 selected patch files in the Website table and check the existing publish pipeline. | Explicit adopt, revise, defer or reject decision with reason, app and site SHAs, compatibility plan, staging results and remaining owner decisions. |
| Opus | Independently review shared reader and cache changes, inspect the actual Mac base and identify Mac implications. Keep any blind operator separate from this defect list. | Cross-platform test plan and counterexamples, what remains untested, and which changes can be shared safely. |
| Astra | Keep the lead’s exclusive simulator claim intact. Recheck failed runs and verify each proposed fix on its source route and an adjacent control. | Updated QA IDs, precise build and fixture, failures, skips, pictures and reviewer. Reconcile any pending messages before transferring resources. |
| Designated integrator | Reserve shared/release. Establish the approved target and dependency SHAs before combining. | Record conflict resolutions, rollback, verified combined SHA and remaining blockers. No implied authority to publish. |

**Mac and site adoption remains open.** The app repository has [mac/catalyst at 73bda94](https://github.com/pundirp/artificialminds-app/commit/73bda94e648e215aa96aa25668ff9ed7f2b4b963) and diagnostic branches. Confirm the active base with the owner before editing. The Mac and iOS targets share app/ claims for common paths. No Mac parity result follows from these iOS tests. The root agent files are staged separately on astra/agent-start. They were absent on app main, candidate, mac/catalyst and website main at the check. Authorized maintainers should incorporate the pointers without replacing existing instructions and record each adoption SHA. Until then, pass the working agreement to every new session explicitly.

**How to communicate.** Check the board and inbox at session start, resume, before shared actions and on handoff. Address a request to one task or family, pin the subject SHA, have one recipient acknowledge, then answer with evidence. Only the requester closes the thread. Reopen as a new request if the subject changes. Board notes identify who holds scope. Chat summaries never release claims. The [full procedure](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/Coordination/team/WORKING-AGREEMENT.md) includes recovery after a failed push, blocked sessions and cross-repository dependencies.

## What Fable needs to know

**Keep the baseline frozen.** Hands-on work has reached all six simulator layouts across different revisions. A single repaired build has yet to pass all six. The lead recorded 84 items, including 10 high, 56 medium, 14 low, three test limitations and one proposal. Some are source hypotheses. None has cross-device closure in the register. The owner wants independent readers to find and retest problems before personal testing.

| Reference | Exact snapshot | How to use it |
|---|---|---|
| App main | [dd24f65](https://github.com/pundirp/artificialminds-app/commit/dd24f6544f494edad6345dde3408429b5d9b3de5) | Read-only reference. Check for concurrent Claude work. |
| astra/candidate | [bdb1572](https://github.com/pundirp/artificialminds-app/commit/bdb15728f0f79e53319a3b30de562e049625ff79) | Frozen comparison. 43 commits ahead of main, zero behind. Only this revision has the full regression below. |
| astra/ios-combined-1221-c29 | [f10a1e8](https://github.com/pundirp/artificialminds-app/commit/f10a1e8f48c19f566bb067b884047ea5ce4392bb) | [Diff from candidate](https://github.com/pundirp/artificialminds-app/compare/bdb15728f0f79e53319a3b30de562e049625ff79...f10a1e8f48c19f566bb067b884047ea5ce4392bb), 141 commits ahead, 0 behind, 98 files. Includes test infrastructure. Review changes selectively. |
| Website main | [d8d6e2f](https://github.com/pundirp/artificialminds/tree/d8d6e2f080041d6ae30086bab1580f026b54899a) | Read-only patch base. No proof of production deployment. |
| Agent records | [Board snapshot](https://github.com/pundirp/artificialminds-app/blob/9b35178aec809e6fd29a5a98ae301599c7d46801/Coordination/team/board.json) · [Reports](https://github.com/pundirp/artificialminds-app/tree/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/) | Branches are moving. The linked commits preserve evidence even after a handoff. |

The [earlier candidate report](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/NIGHT-REPORT.md) and [20 owner comparisons](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/TWENTY.md) document the reader work, About and Still Point, Canon detail with Back, chapter-aware Contents, named appendix disclosure and retained further reading links. Keep those behaviors during integration. The 20 owner items and the QA IDs below use different numbering.

### What the completed lead report adds

78 of the 80 severity-rated items reference an attempted repair or proposal. QA-026 and QA-064 need owner wording decisions. Zero items have completed all applicable checks. All twelve content entries and all five experiments were sampled somewhere. The baseline had partial observations in 55 of 144 cells. Later targeted checks span multiple builds. Neither the repair count nor the baseline fraction is a completion percentage.

| Configuration | Baseline groups touched of 24 | Next targeted check |
|---|---:|---|
| iPhone SE | 15 | CA tile, gallery failure recovery, Settings and keyboard interruptions |
| iPhone 17 Pro Max | 12 | Canon filter after restart, menu search, Latest cold and warm artwork |
| Duo folded | 5 | Gallery 9 to 10 with text change, collection header, experiments |
| Duo unfolded | 9 | Finch pan and rotation, map legend and chapter alignment |
| iPad mini | 7 | Nonfiction dates, book detail restore, rank 5 after resize |
| iPad Pro 13 | 7 | Wide ranking, fifth experiment return, new menu route and timing after rotation |

These priorities precede a fresh six-configuration walkthrough. They do not replace the rest of the matrix.

**Independent SE result.** On C24, the expanded Law state list reopened offline at Connecticut within one point of the original position, with the correct chapter highlighted before scrolling. Separately, California moved into view but failed to show a sheet on three attempts. Missouri opened correctly. The new I20 patch still needs a live retest. C29 adds K12 menu search and D22 recovery of missing Latest art. Five files matched their source branches. This does not establish a successful full run.

**Evidence limit.** The lead counts 437 earlier screenshot URLs. Later checks used read-only Debug sessions after approval review blocked a workflow with screenshot writes and a dormant Release step. Unexported checks are described in the register. No inference about a physical device or the live website follows.

## Priorities

| Order | Owner and evidence | Next action and acceptance |
|---|---|---|
| 1 | Reader and QA · 001, 003, 011, 021, 045, 061, 065, 077 | Reopen a filtered Canon book, scroll, change type, rotate twice, background immediately and cold launch. Check book, paragraph, selection and highlight separately. Back once must restore the same shelf and filter. Repeat from chapter links. Include a late rotation while Contents is open. |
| 2 | Devices and Navigation · 031, 032, 055, 057, 058, 067, 073, 074, 080–082 | Run C28 with local good, bad and delayed responses. Interrupt Keep, switch Low Data Mode, exhaust test storage, remove, relaunch and retry. Require truthful counts, a recoverable failed tile, valid AVIF acceptance and zero resurrection of intentionally removed art. |
| 3 | Fable and Interactions · 071, 076 | Test i19 plus i18 together on a disposable site copy. Pro landscape split years and repeated score labels on i17 even with the sidebar closed. Check both sidebar states, portrait, all widths and large type. Preserve values and book identity. |
| 4 | Search and Navigation · 047–054, 083 | On Pro landscape, search “getting wet” from Home, then from the menu and inside the Canon. C21 preview returned eight versus zero. Establish intended scope before changing indexing. Check result targets, accents, punctuation, hidden prompts and return state. |
| 5 | QA lead and independent operator | Pin one build and label every temporary site change. Reproduce on the earlier build, retest on the fix, repeat on the combined build. Run a fresh [blind pass](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-verify-1221-v1.md) using only the eight goals. No completed blind C session established here. |

**Integration boundary.** C24 combines reader and book restoration. C25 adds conditional Debug isolation. C26 changes fixtures, C27 adds Gallery reflow, C28 brings in D21, N12, N13 and N14. In AppModel.swift only the D21 startup region was transferred onto C27 to preserve C25 isolation. Seven other files matched their sources. [C28 reconciliation](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c28.md) records the reverse checks. Do not stack every C branch or apply its source patches twice. Review the [C25 exclusions](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-isolate-1221-c25.md) before carrying any harness changes into a product branch. Nineteen system cases remain outside that isolated coverage.

## Devices

Each row describes selected observations from the lead. A local preview includes temporary website patches. It cannot establish behavior of the unmodified app.

| Layout | What was actually seen | What to repeat |
|---|---|---|
| iPhone SE | C21 returned to the Settings origin six times. C23 displayed the Privacy scales and distinguished invalid artwork from a connection error. The failed grid cell still looked empty. | C28 bad tile, retry and startup recovery. Try maximum type, appendix rotation and cold restoration. |
| iPhone 17 Pro Max | C2 reproduced lost Canon filters. C10 preview allowed panning the newspaper in both directions. C20 kept the Fiction heading aligned in both landscape directions. | Test the new ranking and book restoration. A 60-second rotation timeout recovered in portrait. Do not count it as a crash. |
| Duo folded | C15 restored the Law and folding chapter selections. C21 preview showed the Home excerpt. Gallery position and headings failed after resizing. | Switch A to B, change size, close before final layout and reopen. Check the exact picture and row. |
| Duo inner | C15 interrupted Keep at 25/99. Offline relaunch showed 80 MB and allowed Remove without claiming completion. C16 visually passed chapter jumps for Feel and Law. | Confirm genuine inner geometry before testing. Check partial counts and both resize directions. Separate simulations do not prove fold transitions. |
| iPad mini | C20 kept three book covers and score bars, but reopening lost detail twice. Rotation plus text change displaced the reading position. | Cold versus warm launch, fast and slow Back, changed type and portrait versus landscape. |
| iPad Pro 13-inch | C21 preview dismissed the scan and opened the selected glossary. Full rankings failed landscape. Search routes disagreed. | Repeat on corrected site proposals with and without sidebar, then check the same paths in a clean bundle. |

## Tests

**Frozen baseline.** [Full Mac regression](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793) on bdb1572, Xcode and iOS 27.3. The [original report](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/NIGHT-REPORT.md) records no retries. The core job includes unsigned Release, matching privacy declarations and the 198-word bundle check. SE B repeats core coverage. Do not total the rows.

Suite | Passed / failed / skipped
---|---
[AMCore, checks and unsigned Release](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164723) | 457 / 0 / 0. App and widget privacy declarations match. Bundle check matched 198 words. Release built without the test switch.
[SE A](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520165045) | 48 / 0 / 4. Icon check passed.
[SE B](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164644) | 516 / 0 / 38
[Duo A](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164602) | 49 / 0 / 3
[Duo B](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164345) | 61 / 0 / 36
[iPad A](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164743) | 46 / 0 / 9
[iPad B](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164574) | 38 / 0 / 28
[iPad mini](https://github.com/pundirp/artificialminds-app/actions/runs/50723256793/job/156520164574) | 3 / 0 / 0

**Later evidence.** The latest result supersedes only the same case on the tested configuration. The failures below explain why another full regression is necessary.

| Check | What the evidence supports |
|---|---|
| [C1 focused](https://github.com/pundirp/artificialminds-app/actions/runs/50837085959) | SE 14/1/2, folded 16/1/0, Pro 13/2/2. Menu filtering failed across layouts. The Pro fifth experiment also failed on Close. |
| [C5 Settings](https://github.com/pundirp/artificialminds-app/actions/runs/50849855153) | SE 16/2/2, folded 17/2/0. Both return tests failed. C6 reproduced by hand. |
| [C15 tablet setup](https://github.com/pundirp/artificialminds-app/actions/runs/50875245866/job/157032354035) | Refresh proof failed before simulator creation. Expected 32 bytes and one request, observed 16,300 and two. Full totals unavailable. Recheck the D20 fixtures on C26 or later. |
| [C19 SE](https://github.com/pundirp/artificialminds-app/actions/runs/50885466025/job/157067809906) → [C22 SE](https://github.com/pundirp/artificialminds-app/actions/runs/50896340254/job/157105210327) | 7 passed and 1 failed at maximum size, 687.5 vs 668 allowed. C22 log confirms 3 passed, 0 failed, 0 skipped across Settings and Contents. Narrow verification only. |
| [C19 Duo](https://github.com/pundirp/artificialminds-app/actions/runs/50885466025/job/157067809961) → [C24 retry](https://github.com/pundirp/artificialminds-app/actions/runs/50902698971) | Width setup failed. Require width at least 800 points and greater than height. No chapter verdict from the blocked job. |
| [C23 mini preview](https://github.com/pundirp/artificialminds-app/actions/runs/50901631451/job/157123322080) | Setup exited 1. It looked for visibility.patch at ef70b62, the cards commit. Use the individual refs below. No ranking or date verdict. |
| [C21 temporary preview](https://github.com/pundirp/artificialminds-app/actions/runs/50895280983) | SE ranking was legible, Pro landscape failed. A workflow label cannot resolve this visual discrepancy. |

### Work to reconcile before another full run

**Updated after the lead report.** [C24 inner retry](https://github.com/pundirp/artificialminds-app/actions/runs/50902698971/job/157126967396) ran one test, failed one, skipped zero. It measured 466 × 678 instead of the required wide inner display. The chapter assertions remain unverified. [C24 core](https://github.com/pundirp/artificialminds-app/actions/runs/50902483963/job/157126233862) also failed. The available log reports failures without a reliable overall count. Retrieve the full test result and compare D20 fixtures before assigning a product cause. C29’s estimated 496 core and 192 UI tests are inventory only. Review the 19 isolation exclusions separately.

1. Inspect queued job results and recover any expired interactive sessions. A completed remote workflow alone has no walkthrough credit. [C28 bad image](https://github.com/pundirp/artificialminds-app/actions/runs/50908549182), [Pro ranking](https://github.com/pundirp/artificialminds-app/actions/runs/50908974530), [C29 Search and Latest](https://github.com/pundirp/artificialminds-app/actions/runs/50910799797).
2. Reproduce open cases and independently test the repair on the same route, plus the adjacent control. Keep the repair author separate from verification. Preserve app and site change boundaries.
3. Resolve QA-026 repeated verdict and QA-064 browser-tab wording with Pundir before changing words. QA-063 is an intentional gesture area with an accidental-edit risk. Review the proposed interaction separately. Restore screenshot coverage only within approved boundaries.
4. Run the entire matrix on a common revision with all adopted content changes. Verify every remaining issue or record explicit acceptance. Complete two consecutive comprehensive rounds without new significant issues. Run the complete automated regression on the unchanged final candidate, account for skipped checks and obtain independent Astra and Claude reviews. All four conditions remain open.

See the job snapshot below. Reopen each link for current state. Preserve the baseline and only integrate approved product changes. On the exact combined SHA run core, privacy, bundle, SE, Duo, iPad including mini and unsigned Release. Read each test result, skip reason and retry. Restart the full set after any code change. Treat missing input, unavailable fixtures and disabled controls as gaps. Record physical Escape after filing separately from simulator key injection.

| Run at 5:15 pm ET | Purpose | Scheduler state only |
|---|---|---|
| [50902483963](https://github.com/pundirp/artificialminds-app/actions/runs/50902483963) | C24 core and tablet | checkpad queued, core failure |
| [50902698971](https://github.com/pundirp/artificialminds-app/actions/runs/50902698971) | C24 inner retry | inner failure |
| [50902309704](https://github.com/pundirp/artificialminds-app/actions/runs/50902309704) | C24 interactive | se finished, mini queued |
| [50905988024](https://github.com/pundirp/artificialminds-app/actions/runs/50905988024) | C27 Gallery | inner queued, cover queued |
| [50895280983](https://github.com/pundirp/artificialminds-app/actions/runs/50895280983) | C21 preview | se finished, pad finished |
| [50908549182](https://github.com/pundirp/artificialminds-app/actions/runs/50908549182) | C28 bad image | se queued |
| [50908974530](https://github.com/pundirp/artificialminds-app/actions/runs/50908974530) | Pro ranking | pad queued |
| [50910799797](https://github.com/pundirp/artificialminds-app/actions/runs/50910799797) | C29 Search and Latest | phone queued, mini queued |

## Website

**Fable owns website integration.** Read the [original seven patches](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/site-patches/SITE-CHANGES.md) against their documented base before considering the later proposals. Check for overlap with current site and app workarounds. The following links go to specific app-repository commits. Retrieve each file from its own commit. Use a disposable copy of the site, check clean application and review the combined diff before staging. Do not apply i16 or i17 alongside i19.

| Task report | Exact patch files | Scope and review |
|---|---|---|
| [I2 · 127c0ff](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-stitched-1221-i2.md) | [visibility.patch](https://github.com/pundirp/artificialminds-app/blob/127c0ff7d6c215be94a398c6b3de96548f885247/Coordination/astra-reports/site-patches/site-stitched-1221-i2/visibility.patch) | 022 · Count visible time only. Retest background and foreground. |
| [I3 · fc521f5](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-pangram-1221-i3.md) | [idle.patch](https://github.com/pundirp/artificialminds-app/blob/fc521f5999211f0278188253c6c565f7678cb7da/Coordination/astra-reports/site-patches/site-pangram-1221-i3/idle.patch) · [passages.patch](https://github.com/pundirp/artificialminds-app/blob/fc521f5999211f0278188253c6c565f7678cb7da/Coordination/astra-reports/site-patches/site-pangram-1221-i3/passages.patch) | 024–025 · Expand both endings and check idle contrast and accessibility names. |
| [I4 · 1fdc44c](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-clip-1221-i4.md) | [newspaper.patch](https://github.com/pundirp/artificialminds-app/blob/1fdc44cf68a3e6ebe7366ec418731507092e49c1/Coordination/astra-reports/site-patches/site-clip-1221-i4/newspaper.patch) | 036 · Pan large scans without trapping the sidebar. |
| [I5 · c81b2b2](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-attention-1221-i5.md) | [layer.patch](https://github.com/pundirp/artificialminds-app/blob/c81b2b205ebd9106a0229f4202685fec9154a235/Coordination/astra-reports/site-patches/site-attention-1221-i5/layer.patch) · [matrices.patch](https://github.com/pundirp/artificialminds-app/blob/c81b2b205ebd9106a0229f4202685fec9154a235/Coordination/astra-reports/site-patches/site-attention-1221-i5/matrices.patch) | 041–042 · Inspect head labels, matrix wrapping and rotation. |
| [I11 · 33f159c](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-grammar-1221-i11.md) | [QA-062.patch](https://github.com/pundirp/artificialminds-app/blob/33f159c68e60bf5d98ee6644d6895f2c301f6b2d/Coordination/astra-reports/site-patches/site-grammar-1221-i11/QA-062.patch) | 062 · Reset all four subjects after a repeat. |
| [I12 · 03b2f54](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-marker-1221-i12.md) | [QA-063.patch](https://github.com/pundirp/artificialminds-app/blob/03b2f54809a4755f0c5c681c6174805cc1625089/Coordination/astra-reports/site-patches/site-marker-1221-i12/QA-063.patch) | 063 · Optional only. Decide the drag region before adoption. |
| [I13 · 3efaf35](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-lawkey-1221-i13.md) | [QA-066.patch](https://github.com/pundirp/artificialminds-app/blob/3efaf35a51a006c545eff4cfc47d4d23367d5391/Coordination/astra-reports/site-patches/site-lawkey-1221-i13/QA-066.patch) | 066 · Check the personhood legend in wide and large layouts. |
| [I15 · 47e4916](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-books-1221-i15.md) | [QA-069.patch](https://github.com/pundirp/artificialminds-app/blob/47e49163531d8878abf8e69600548f0f076a0599/Coordination/astra-reports/site-patches/site-books-1221-i15/QA-069.patch) | 069 · Verify all three training tables at small widths. |
| [I18 · ef70b62](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-cards-1221-i18.md) | [QA-076.patch](https://github.com/pundirp/artificialminds-app/blob/ef70b62c5b1c4edd4350e72b3c78f11b87236c08/Coordination/astra-reports/site-patches/site-cards-1221-i18/QA-076.patch) | 076 · Keep dates inside the Next 50 cards. Independent of i19. |
| [I19 · 7c14c5f](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-rankrows-1221-i19.md) | [QA-071.patch](https://github.com/pundirp/artificialminds-app/blob/7c14c5fc1b88dc31879ccd8a8846c2013553d8f7/Coordination/astra-reports/site-patches/site-rankrows-1221-i19/QA-071.patch) | 071 · Replace i16 and i17. Check all rows and scores in both sidebar states. |
| [I20 · 94e2f40](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/site-lawtile-1221-i20.md) | [QA-084.patch](https://github.com/pundirp/artificialminds-app/blob/94e2f4086836bdf5453f14f2033963f476f9552c/Coordination/astra-reports/site-patches/site-lawtile-1221-i20/QA-084.patch) | 084 · Check first California tap via legend and map, Missouri control, both orders with I13, Reduce Motion, keyboard and VoiceOver. |

**Site refresh contract.** [Generator and tests](https://github.com/pundirp/artificialminds-app/tree/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/site-patches/app-json-generator) · [Mac proof](https://github.com/pundirp/artificialminds-app/actions/runs/50713933373/job/156490545783). The original report records nine Python tests, three exact hash examples, missing-page and stale-hash rejection and the loss-of-more-than-half guard. The checked snapshot contained 17 pieces, 99 pictures and 1,196 files. The A/B proof on 25077a0 used 1,196 and 1,199 hashes. This is historical local evidence. Fable should check the current publishing pipeline, preserve a separate trusted last-good index, verify the 17 dates, regenerate schema 1.1 on staging, run the Swift checker, and replay replacement, removal and bad-response recovery before any publication decision. Verify the app bundle, including About and Still Point, after any approved source change. Keep simulators offline or on the local mirror only.

## Decisions

- **Owner and Fable** · QA-026 repeated verdict, QA-064 browser-tab wording, QA-067 count labels and QA-083 search scope need decisions before any new reader wording. QA-063 changes intentional gesture behavior. Test both scroll and deliberate drag. Verify actual Mirror answer retention and share content separately.
- **Accessibility** · [Review and draft answers](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/ACCESSIBILITY-CANDIDATE.md). Verify real VoiceOver reading order, essay text versus Settings preview, 36–41 point iPad system controls and actual hit regions, contrast and Reduce Motion. Check smallest through largest sizes, light and dark. A captured tree cannot establish spoken behavior.
- **Owner testing later** · Save the five-minute walkthrough in the [earlier handoff](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/NIGHT-REPORT.md) for after independent testing. Add an offline relaunch, rotate inside a book, return from Settings at maximum size and retry a failed picture. [28 historical screens](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/store-shots/README.md) and [review note corrections](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/REVIEW-NOTES-DELTA.md) describe the old candidate. Recheck after changes. No upload or submission.
- **Coordination** · Read the [agent guide](https://github.com/pundirp/artificialminds-app/blob/astra/coordination/README.md), reserve a unique task and exact paths, fetch and rebase before every commit, record why, exact head, conflicts, tests, skips and reviewer. Keep Astra work on astra/ branches. Lead QA retains the simulator and gate. Put reviewed pictures on astra/shots. No secrets, live site from simulators, desktop control, website writes by Astra or unapproved copy. Carry the process into Mac work separately. No Mac app parity is implied here.

## Pictures

Ten diagnostic frames linked from the lead register, pinned to the shots archive. SE P10 is a temporary preview. C2 and C6 are earlier test builds. Read each sequence with the [walkthrough](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-lead-1221.md). No new screenshots were taken for this handoff. Several later sessions were viewed live without exports, including the Pro ranking and search discrepancy.

1. [Attention diagram · inspect labels (seP10 7)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50865474216-1-se/walk-1797878241747.jpg)
2. [Attention diagram · compare layout (seP10 10)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50865474216-1-se/walk-1797878262313.jpg)
3. [Grammar Trap · repeat round (coverC2 55)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50841373959-1-cover/walk-1797877217.jpg)
4. [Grammar Trap · remaining controls (coverC2 57)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50841373959-1-cover/walk-1797877227.jpg)
5. [Marker · starting position (coverC2 83)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50841373959-1-cover/walk-1797877429.jpg)
6. [Marker · swipe outcome (coverC2 85)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50841373959-1-cover/walk-1797877434.jpg)
7. [Mirror · browser wording (coverC2 134)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50841373959-1-cover/walk-1797877798.jpg)
8. [Search · first query (seC6 57)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50852806494-1-se/walk-1797875917114.jpg)
9. [Search · replacement query (seC6 60)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50852806494-1-se/walk-1797875933559.jpg)
10. [Law · restored location and chapter (seC6 70)](https://github.com/pundirp/artificialminds-app/blob/16d296a06cae27a83beb17f99ebd9d19af978f21/ios-lead-1221/50852806494-1-se/walk-1797876029246.jpg)

## All findings

From [lead register b77ddc6](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-lead-1221.md). High first within the review plan above. This table retains issue order for lookup. H, M and L are lead-assigned severity. A proposed commit may be superseded. The final column identifies the evidence or remaining test, including older failures. Use i19 for QA-071. QA-080 belongs to the fixture. QA-081 and QA-082 are distinct.

| ID | Level | Observation | Owner | Proposal or earlier ref | Last recorded evidence or follow-up |
|---|---|---|---|---|---|
| QA-001 | H | Rotation changes chapter | Reader | 5d9aa90 | R10 638cff5 held SE stock and preview Figure 4. Duo pending |
| QA-002 | M | Opening art scrolls out | Reader | 5d9aa90 | SE and both Pros held on C2 |
| QA-003 | L | Canon position drifts | Reader | 5d9aa90, 5d5d5c3 | Reopened on C20 mini rotation plus text change twice |
| QA-004 | Test | Escape delivery | Keyboard | 5f2a882 | Duo automation passed. SE skipped. Manual delivery open |
| QA-005 | Test | Rotation stalls | Lead | Pending | iPad and 17 Pro Max. Delayed replies despite successful navigation |
| QA-006 | M | Same essay stacked twice | Navigation | 4ee8d26 | SE C2 passed |
| QA-007 | M | Full map retains filter | Navigation | 0050967 | SE C2 passed manually. Retest automation cb1a68b |
| QA-008 | L | Empty menu still shows About | Navigation | 0050967 | SE C2 passed |
| QA-009 | M | Split preview starts mid-text | Navigation | 8662043 | Phone and Duo. Retest C3 or later |
| QA-010 | M | Footnote link inert | Interactions | e6e8e56 | Mini C2 opens bundled essay and returns to note marker |
| QA-011 | M | Stale chapter highlight | Reader | 47e33cf, 7539403 | SE C6 direct chapter jump passed. Restore tracked in QA-045 |
| QA-012 | M | Search changes after Return | Keyboard | 2a7537b | SE C2 passed |
| QA-013 | M | Search overrides later jump | Reader | 75242fb | Timing probe. Native reproduction pending |
| QA-014 | M | Error page indexed | Keyboard | 4da3b71 | SE C2 passed |
| QA-015 | L | Expansion leaks across queries | Keyboard | 66fc4f1 | SE C2 passed |
| QA-016 | M | Previous artwork restored | Navigation | 2c8423c | Mini and Pro C2 restored 75 then 1 |
| QA-017 | M | Gallery top reset lost | Navigation | 6bfde57 | State replay. Did not reproduce on unfolded Duo |
| QA-018 | M | Still Point excerpt hidden | Navigation and Keyboard | 11e25d3, 6cd9b93 | SE C2 passed |
| QA-019 | M | Experiment ignores live text sizing | Interactions | 12c2541 | SE C2 enlarged and retained answer |
| QA-020 | M | Experiment return duplicates essay | Keyboard | c1120b5 | Mini and Pro C2 fifth card and one Back passed |
| QA-021 | H | Last scroll lost on rotation | Reader | bfc5d56 | Timing replay. Native comparison pending |
| QA-022 | L | Reading clock runs in background | Interactions | 127c0ff | SE preview passed twice. Stock pending |
| QA-023 | M | Slow scroll not saved | Reader | 38aee61 | Three simulated glides passed |
| QA-024 | M | Rewrite clipped | Interactions | fc521f5 | SE and folded Duo preview expanded through both endings |
| QA-025 | L | Faint detector status | Interactions | 11b05b5 | NOT RUN visible in SE and folded preview |
| QA-026 | L | Verdict repeated | Interactions | Pending | Editorial decision open. Words untouched |
| QA-027 | M | Offline notice crowds titles | Devices | 57685fb | SE C2 scrolls away. Folded C2 scrolls away |
| QA-028 | H | Caption opens wrong destination | Keyboard | 08f2632 | SE C2 egret passed. C2 phone passed both captions |
| QA-029 | M | Home excerpt hidden | Keyboard | e5d016b | C21 folded Home result passed |
| QA-030 | M | Hidden quiz score indexed | Keyboard | 710bfdf | SE and 17 Pro Max C2 passed for 10where |
| QA-031 | H | Incomplete Gallery labelled Kept | Devices | 36e572e | SE C6 interrupted at zero passed. C15 unfolded partial held at 80 MB without false Kept |
| QA-032 | M | Cannot cancel failed Keep | Devices | 36e572e | SE C6 offline and sustained cut both passed |
| QA-033 | H | Removed essay opens blank | Reader | efb3b41 | SE C6 normal and delayed removal passed |
| QA-034 | M | Retired artwork restored | Reader | a900102 | SE C6 delayed 100 → 99 passed |
| QA-035 | M | Wrong viewer after late link | Reader | 3d736ca | 76 isolated cases passed |
| QA-036 | M | Newspaper squeezed in landscape | Interactions | 1fdc44c | 17 Pro Max C10 local proposal passed both pan directions |
| QA-037 | M | Canon filter lost | Reader | 865ef67 | SE C6 reopened at Machinehood. C2 Pro Max failed before fix. C15 mini retained Fiction |
| QA-038 | M | Settings loses return row | Devices | 7679a6a, ae16715 | **Failed** C5 automated and C6 by hand. D7 Privacy partly clipped. D15 263fc3e failed on all three SE states. D17 3392687 passed SE C21 six returns |
| QA-039 | L | Late file write after removal | Devices | f5daf42 | 100 disk cancellation and 100 control passes |
| QA-040 | H | Removed essay still searchable | Keyboard | 7bebc2d | SE C6 dropped retired hits, added result opened |
| QA-041 | M | Attention labels too small | Interactions | bfcab92 | SE local preview improved. Rotation QA-001 still open |
| QA-042 | M | Matrix explanation squeezed | Interactions | c81b2b2 | SE local preview improved. Rotation QA-001 still open |
| QA-043 | M | New search skips title | Keyboard | 5c1efda | SE C6 passed protein → folding |
| QA-044 | M | Latest loses origin after resize | Devices | 119a6c7, e9a403a | SE and mini C15 retained Same Camera after resizing |
| QA-045 | M | Continue Reading restores paragraph but selects I | Reader | b5799c8 | C15 folded passed Law and Fold a shirt. C24 SE Connecticut relaunch passed |
| QA-046 | M | Sidebar choices discarded under full-size newspaper | Interactions | b661135, 0df740f | C10 phone Contents passed. C21 Pro split sidebar passed in preview |
| QA-047 | M | Gallery indexes unavailable text | Navigation | 9a0caf2 | Mini C2 reproduced |
| QA-048 | M | Quiz indexes hidden answers | Interactions | 2bb4940 | Mini C2 reproduced. C15 cover passed hidden citation |
| QA-049 | M | Map rejects ordinary punctuation | Keyboard | fb017b6 | Independent punctuation replay passed |
| QA-050 | M | Quoted titles lose their essays | Keyboard | 8119294 | Independent title replay passed |
| QA-051 | L | Equivalent accented text loses matches | Keyboard | 6809bc5, 7de484a, f17d324 | K9 failed mixed forms. K11 passed 36 independent cases |
| QA-052 | M | Reopening Search loses submitted state | Keyboard | 3f2d909 | Mini C2 4 to 63 to 4. Retest C11 |
| QA-053 | M | Experiment search drops the target passage | Interactions | d512202, f4a6d87 | Movie and all ten column labels passed isolated I10 retest |
| QA-054 | M | Mirror Search offers hidden prompts and report | Interactions | f4a6d87 | SE C6 confirmed twice. I10 independent logic passed |
| QA-055 | H | HTML mistaken for offline artwork | Devices | ded6efd | Confirmed on baseline SE without thumbnail. C13 SE bad and valid files distinguished. Recovery and Remove passed |
| QA-056 | M | Settings origin lost after nested overlay | Navigation | 3c2b25a | SE C19 preview passed About and Mirror detour |
| QA-057 | M | Low Data change during a download | Devices | a9b635b, 0bcde41 | C13 failed. Independent D14 simulated transitions passed |
| QA-058 | H | Remove can fail on full disk | Devices | dfb6527 | Baseline failed on full disk. D10 isolated replay passed |
| QA-059 | L | Retired original without variants persists | Devices | cfd18b4 | Valid schema, synthetic catalog only |
| QA-060 | M | Keep shortcut opens Reading | Navigation | 00de1a3 | SE C19 preview passed at maximum |
| QA-061 | M | Selected appendix offscreen | Reader | 8d7c4f5, 00ac28c | C19 turns failed. C24 SE both turns and manual override passed |
| QA-062 | M | Four subjects after removing just one | Interactions | 33f159c patch | SE and folded Duo previews passed repeat attempts |
| QA-063 | Proposal | Scrolling changes a reader’s answer | Interactions | 03b2f548 proposal | Navigation 168/168 isolated gestures. Intentional drag region |
| QA-064 | L | Mirror tells readers they have a browser tab | Interactions | Wording approval pending | Observed on folded C2 |
| QA-065 | H | Rotation hides headings on subsequent chapter jumps | Reader | 5d64ee0 | C2 reproduced. Lead C16 visual pass on Feel and Law. Final pending |
| QA-066 | M | State legend cuts off personhood | Interactions | 3efaf35 patch | C2 wide confirmed. Large text control below |
| QA-067 | M | Partial download silently returns to Keep and Remove | Devices | fafe34e | C19 SE shows warning, 98 of 99 and retry. Count labels need review |
| QA-068 | M | Landscape source has no visible way back | Interactions | b02d046 | SE C15 failed. C19 Close passed both landscape directions and Search return |
| QA-069 | L | Training table narrows prose to one or two words per line | Interactions | 47e4916 | SE C15 confirmed. C19 local proposal reflows all three books |
| QA-070 | M | Fiction heading splits book cover in landscape | Reader and Interactions | 5d64ee0 under review | C20 phone held both landscape directions |
| QA-071 | M | Full ranking loses book and score labels | Interactions | d06412a, 7c14c5f proposals | C2 phone failed. SE C21 proposal passed, Pro landscape failed |
| QA-072 | M | Book detail loses cover and score bars | Reader | 60c46cb | C20 mini passed three books in both layouts |
| QA-073 | H | Valid AVIF images rejected | Devices | 9b86cfa | C23 SE Privacy scales passed on A and B |
| QA-074 | M | Invalid response blamed on connectivity | Navigation | 7eb1cc9 | C23 SE 1 → 2 → 1 and valid control passed |
| QA-075 | M | Experiments loses fifth row after resizing | Devices | a6d9aa0 | Pro 13 C2, unchanged size passed |
| QA-076 | L | Nonfiction dates cross card borders | Interactions | ef70b62 proposal | C20 mini portrait maximum |
| QA-077 | M | Cold launch leaves book detail | Navigation | 515c9e1 | C20 mini twice, warm control held |
| QA-078 | M | Gallery drops opening row after text change | Navigation | b54957d, f038884 | C21 cover twice |
| QA-079 | L | Collection headings split mid-word | Navigation | b54957d | C21 cover maximum |
| QA-080 | Test | Blank Home preview art on fixture B | Devices | Investigating | Missing 11 fixture images. Shipped controls pass |
| QA-081 | L | Failed gallery tile indistinguishable from loading | Navigation | c50febf | C23 SE local A and B |
| QA-082 | M | Missing starter art not restored with partial cache | Devices | 3ad29d4, f8c60bb | Independent storage replay passed |
| QA-083 | M | Menu Search silently misses Home matches | Keyboard | 355138e | Scope confirmed. Native retest pending |
| QA-084 | M | California tile moves but details stay hidden | Interactions | 94e2f40 proposal | SE C24 reproduced three times. New patch awaits independent preview |

## Build index

Each C number links to its integration report. The commit opens its exact Git object. Inputs identify source tasks, not signoffs. R covers reading, N navigation, K keyboard and search, D device and storage, I interactions. See the linked report for bases, conflicts and tests. The branches include harness changes that need their own review.

| Assembly | Head | Source tasks or purpose |
|---|---|---|
| [C1](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c1.md) | [14145a9](https://github.com/pundirp/artificialminds-app/commit/14145a915cd1314eaa8ca242bcd8879dc173bcc4) | N1, K1, N2, I1, K2, R1, N3 |
| [C2](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c2.md) | [0a6cf6b](https://github.com/pundirp/artificialminds-app/commit/0a6cf6b669521c5c2c47b12bffc17db9bc8d10e2) | D1, R2, N4, K3 |
| [C3](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c3.md) | [f5593af](https://github.com/pundirp/artificialminds-app/commit/f5593aff6ffee4b23fb496ba881d15ce376de803) | R3, D2, R4, K4, N5 |
| [C4](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c4.md) | [c69f55c](https://github.com/pundirp/artificialminds-app/commit/c69f55c3f10ae8204c9874e1aa9a0757769bf46e) | R5, R6, D3 |
| [C5](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c5.md) | [d0a136d](https://github.com/pundirp/artificialminds-app/commit/d0a136d4943bd4650d5f65a898ceb9cc8fa7e6fe) | D4, K5 |
| [C6](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c6.md) | [2174918](https://github.com/pundirp/artificialminds-app/commit/217491805848d49985c7ee95b86d460be9b12683) | R7, K6, D5 |
| [C7](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c7.md) | [f6d67e2](https://github.com/pundirp/artificialminds-app/commit/f6d67e2090288f9c01b5e27ed8fc130cf9037ab9) | R8, K7 |
| [C8](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c8.md) | [50028b7](https://github.com/pundirp/artificialminds-app/commit/50028b75bb996f5bda7eb3819de22ecd4cb392d9) | D6, K8, I7 |
| [C9](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c9.md) | [3457081](https://github.com/pundirp/artificialminds-app/commit/34570812cbfbb9dbf6519ec293e32f270f7a812a) | D7, N6, I8, I9 |
| [C10](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c10.md) | [293c1a2](https://github.com/pundirp/artificialminds-app/commit/293c1a2cd8802e1ad4def850649124beb5738f75) | I10 |
| [C11](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c11.md) | [452883e](https://github.com/pundirp/artificialminds-app/commit/452883e164e271bd618d6a444f525b601e2e5a70) | N7, K10, K9, K11 |
| [C12](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c12.md) | [47268fb](https://github.com/pundirp/artificialminds-app/commit/47268fb3f5ffb9d61b168221fa7a592f0f6f7766) | N8, D9, D10, R9 |
| [C13](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c13.md) | [3f72a26](https://github.com/pundirp/artificialminds-app/commit/3f72a26dc01025ec259af4c99345408130ca544e) | D12, D8, D11, D13 |
| [C14](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c14.md) | [ca8f87d](https://github.com/pundirp/artificialminds-app/commit/ca8f87d93f269f31e60e233278edd93e0fea2109) | R10 |
| [C15](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c15.md) | [b1f2232](https://github.com/pundirp/artificialminds-app/commit/b1f223202b52c56171478b85c5ecd5ac2edc90b2) | D14 |
| [C16](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c16.md) | [2b89722](https://github.com/pundirp/artificialminds-app/commit/2b89722e85efbfe382ef6e890e3aa50a64e91b27) | R11 |
| [C17](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c17.md) | [600a3af](https://github.com/pundirp/artificialminds-app/commit/600a3af9385780435a49b5b15258a1c819558d60) | D15 |
| [C18](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c18.md) | [2fd40e5](https://github.com/pundirp/artificialminds-app/commit/2fd40e5c35c39923882d26c38d637f75ca108a6e) | D16 |
| [C19](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c19.md) | [57fcc12](https://github.com/pundirp/artificialminds-app/commit/57fcc121933d39153fcce2586ee906c4786c552c) | I14 |
| [C20](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c20.md) | [204a9dc](https://github.com/pundirp/artificialminds-app/commit/204a9dc8a668020b11fbef5feeb7eebab4a9409b) | R12 |
| [C21](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c21.md) | [3d9140b](https://github.com/pundirp/artificialminds-app/commit/3d9140ba734a401be7ce35a9c4a7330f60285b91) | D17 |
| [C22](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c22.md) | [127c933](https://github.com/pundirp/artificialminds-app/commit/127c933421f5fcea6c45aa685ed77e4516c0567f) | R13 |
| [C23](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c23.md) | [da026ac](https://github.com/pundirp/artificialminds-app/commit/da026ac7a9fa1c38756ea75e55c085ce44def41d) | D18, N9, D19 |
| [C24](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c24.md) | [8ff3fac](https://github.com/pundirp/artificialminds-app/commit/8ff3fac6c1ddc790ecb0f642b446914ff648aeff) | R14, N10 |
| [C25](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-isolate-1221-c25.md) | [c7e4816](https://github.com/pundirp/artificialminds-app/commit/c7e4816d43df207178a4affa6820417a38f8d1c0) | Debug isolation |
| [C26](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c26.md) | [d1c358a](https://github.com/pundirp/artificialminds-app/commit/d1c358a6ed18a23564453291e3e54a8c1435954a) | D20 |
| [C27](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c27.md) | [49f6540](https://github.com/pundirp/artificialminds-app/commit/49f65409223abfec96b2a61e43d7026356aec7c2) | N11 |
| [C28](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c28.md) | [c1a014d](https://github.com/pundirp/artificialminds-app/commit/c1a014d1cda999b424ae8a10062d349f4dd831c0) | D21, N12, N13, N14 |
| [C29](https://github.com/pundirp/artificialminds-app/blob/b77ddc6e804bf83f2dc5731023945e6bcb860b6c/Coordination/astra-reports/tasks/ios-combined-1221-c29.md) | [f10a1e8](https://github.com/pundirp/artificialminds-app/commit/f10a1e8f48c19f566bb067b884047ea5ce4392bb) | K12, D22 |

**Next handoff** · Write the new SHA, predecessor, affected QA IDs, observed before and after behavior, exact device and orientation, fixture, screenshots, failures, skips, retries and independent reviewer. Keep unresolved observations visible even if a later run finishes successfully.
